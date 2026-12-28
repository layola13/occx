(* Completeness deepening round 37 (2026-12-25): login OAuth
   authorization/device/callback-server execution本体, semantic
   1:1 at 52baeae.  Transcribes the executing layer earlier
   rounds left as shaping helpers over supplied state —
   oauth/authorization.rs whole (build_authorization_url query
   append order with scope/resource/extra arms, generate_state
   32-byte URL_SAFE_NO_PAD, CallbackParameters::from_url
   last-wins + validate state-before-error-before-code,
   redacted Debug), oauth/pkce.rs + pkce.rs re-export
   (64-byte verifier, S256 challenge), callback_params.rs
   (life-sciences state suffix + onboarding result),
   server.rs whole (ServerOptions defaults, LoginServer
   block/cancel, ShutdownHandle claimed-callback gate,
   LoginCancellation error kinds/wording, run_login_server
   bind/actual-port/redirect/prompt=select_account/browser
   ladder, recv-thread /cancel reclaim, shutdown vs request
   select with add-account callback_result retention,
   process_request every route: callback suffix strip,
   state-mismatch 400 continue, provider/missing/workspace/
   persist/redirect/token-exchange error pages, success
   409-before-completion + streamlined/legacy bodies, cancel,
   404, bad-URL 400; send_response_with_disconnect header
   order; build_authorize_url extra-parameter order incl.
   workspace login arms; send_cancel_request 2s timeouts and
   request bytes; bind_server cancel-once/10x200ms/fallback
   1457 ladder; exchange_code_for_tokens endpoint, fallback
   gate, rejection/transport/invalid classification;
   persist_tokens_async add-account identity gates,
   provenance/owner/account-id, save dispatch;
   ensure_workspace_allowed/account wording;
   login_error_response; entitlement message + error page;
   obtain_api_key token-exchange form), success_page.rs whole
   (compose_success_url hosted/local arms, jwt_auth_claims),
   device_code_auth.rs whole (usercode request + 404 wording,
   strict UserCodeResp/interval decode, poll 403/404 retry
   with 15-minute cap and interval sleep, prompt text,
   complete exchange/workspace/persist ladder),
   oauth/device.rs whole (DeviceHttpClient bounded 64KiB
   body + status body-clearing rule, device_grant_error,
   authorize_device URL validation, permit ordering,
   user-code control check, verification URL validation,
   present-before-poll, denied/expired/basic error arms),
   device_login.rs (prefer_device_login SSH/Linux-display/
   browser probe with spawn-failure arm), credential_export.rs
   (validate, bounded 64KiB stdout, timeout/exit wording),
   and lib.rs re-export surface.  HTTP/clock/RNG/browser are
   host callbacks with the same ordering; credentials are
   never logged here.
   Overlap registered only: authorize/PKCE/callback shaping
   from Codex_auth, server/device execution from
   Codex_login_flow, credential export from Codex_auth_modes;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module A = Codex_auth
module M = Codex_auth_modes
module L = Codex_login_flow
module U = Codex_encoding_utilities
module H = Codex_http_client

let registry =
  [ "build_authorization_url parameter order";
    "build_authorization_url existing query append";
    "build_authorization_url scope/resource arms";
    "build_authorization_url extra parameters last";
    "generate_state 32-byte no-pad";
    "callback parameters from_url last wins";
    "callback validate state before error";
    "callback validate provider error arm";
    "callback validate missing/empty code";
    "callback parameters redacted debug";
    "generate_pkce 64-byte verifier s256";
    "life sciences state suffix strip";
    "server options defaults";
    "login cancellation error kinds";
    "shutdown claimed callback gate";
    "run_login_server auth url ladder";
    "add-account prompt select_account append";
    "recv thread cancel reclaim gate";
    "shutdown retains add-account result";
    "process callback state mismatch 400";
    "process callback provider error page";
    "process callback missing code page";
    "process callback workspace restriction";
    "process callback persist failure page";
    "process callback redirect failure page";
    "process callback token exchange failure";
    "process success 409 before completion";
    "process success streamlined/legacy body";
    "process cancel and not-found routes";
    "process bad url 400";
    "send_response_with_disconnect bytes";
    "build_authorize_url workspace login arms";
    "send_cancel_request bytes/timeouts";
    "bind_server cancel/retry/fallback ladder";
    "exchange fallback connect-only gate";
    "exchange rejection/transport classification";
    "persist add-account identity gates";
    "persist provenance/owner/account dispatch";
    "ensure workspace allowed wording";
    "login error response plan";
    "entitlement callback message/page";
    "obtain_api_key exchange form";
    "compose success hosted/local arms";
    "jwt auth claims object gate";
    "device usercode request/404 wording";
    "device usercode strict interval decode";
    "device poll retry/timeout ladder";
    "device prompt text";
    "device complete exchange/workspace/persist";
    "oauth device bounded body clear rule";
    "oauth device grant error kinds";
    "authorize_device validation/permit order";
    "authorize_device denied/expired arms";
    "prefer_device_login probe ladder";
    "credential export bounded execution";
    "login lib re-export surface" ]

let registry_count = List.length registry

(* ---------- oauth/authorization.rs + pkce.rs ---------- *)

(* Url::query_pairs_mut appends after any existing query and
   before any fragment; an empty existing query ("...?") takes
   the pairs directly. *)
let append_query_pairs url pairs =
  let before_fragment, fragment =
    match String.index_opt url '#' with
    | Some i ->
        (String.sub url 0 i, String.sub url i (String.length url - i))
    | None -> (url, "")
  in
  let separator =
    if not (String.contains before_fragment '?') then "?"
    else if U.ends_with ~suffix:"?" before_fragment
            || U.ends_with ~suffix:"&" before_fragment
    then ""
    else "&"
  in
  before_fragment ^ separator ^ U.encode_query pairs ^ fragment

type authorization_request = {
  endpoint : string;
  client_id : string;
  redirect_uri : string;
  scope : string option;
  resource : string option;
  pkce : A.pkce_codes;
  state : string;
  extra_parameters : (string * string) list;
}

let build_authorization_url request =
  (* Url::parse failure is the only error arm. *)
  match H.parse_url request.endpoint with
  | None -> Error "invalid authorization endpoint URL"
  | Some _ ->
      let pairs =
        [
          ("response_type", "code");
          ("client_id", request.client_id);
          ("redirect_uri", request.redirect_uri);
          ("code_challenge", request.pkce.code_challenge);
          ("code_challenge_method", "S256");
          ("state", request.state);
        ]
      in
      let pairs =
        match request.scope with
        | Some scope -> pairs @ [ ("scope", scope) ]
        | None -> pairs
      in
      let pairs =
        match request.resource with
        | Some resource -> pairs @ [ ("resource", resource) ]
        | None -> pairs
      in
      Ok
        (append_query_pairs request.endpoint
           (pairs @ request.extra_parameters))

let generate_state_with bytes =
  if String.length bytes <> 32 then Error "state requires 32 random bytes"
  else Ok (U.base64url_encode bytes)

let generate_pkce_with bytes =
  if String.length bytes <> 64 then Error "pkce requires 64 random bytes"
  else Ok (A.pkce_of_verifier (U.base64url_encode bytes))

type callback_parameters = {
  cb_code : string option;
  cb_state : string option;
  cb_error : string option;
  cb_error_description : string option;
}

let empty_callback_parameters =
  {
    cb_code = None;
    cb_state = None;
    cb_error = None;
    cb_error_description = None;
  }

(* from_url: recognized fields assign in query order. *)
let callback_parameters_of_query query =
  List.fold_left
    (fun params (name, value) ->
      match name with
      | "code" -> { params with cb_code = Some value }
      | "state" -> { params with cb_state = Some value }
      | "error" -> { params with cb_error = Some value }
      | "error_description" ->
          { params with cb_error_description = Some value }
      | _ -> params)
    empty_callback_parameters (L.parse_query query)

type callback_error =
  | Callback_state_mismatch
  | Callback_provider of { code : string; description : string option }
  | Callback_missing_code

let validate_callback_parameters params ~expected_state =
  if params.cb_state <> Some expected_state then
    Error Callback_state_mismatch
  else
    match params.cb_error with
    | Some code ->
        Error
          (Callback_provider
             { code; description = params.cb_error_description })
    | None -> (
        match params.cb_code with
        | Some code when code <> "" -> Ok code
        | _ -> Error Callback_missing_code)

(* Debug keeps code/state out: finish_non_exhaustive shape. *)
let callback_parameters_debug _params = "CallbackParameters { .. }"
let oauth_device_code_prompt_debug _prompt = "OAuthDeviceCodePrompt { .. }"
let config_server_oauth_debug _oauth = "ConfigServerOAuth { .. }"

(* ---------- callback_params.rs ---------- *)

let life_sciences_state_suffix = M.life_sciences_oauth_state_suffix

(* Strip the onboarding suffix only when the remainder is
   exactly the expected state. *)
let strip_life_sciences_suffix ~expected_state callback_state =
  let suffix = life_sciences_state_suffix in
  let n = String.length callback_state and m = String.length suffix in
  if
    n > m
    && String.sub callback_state (n - m) m = suffix
    && String.sub callback_state 0 (n - m) = expected_state
  then (expected_state, Some M.Life_sciences)
  else (callback_state, None)

(* ---------- server.rs options / shutdown ---------- *)

let default_issuer = A.default_issuer
let default_port = A.default_port
let fallback_port = A.fallback_port
let codex_open_app_url = L.codex_open_app_url

type login_cancellation = Cancel_client | Cancel_loopback

let login_cancellation_error = function
  | Cancel_client -> ("Other", "Login was not completed")
  | Cancel_loopback -> ("Interrupted", "Login cancelled")

(* ShutdownHandle::shutdown_with: swapping the add-account
   accepts_callback flag false claims the callback; only an
   unclaimed callback aborts the in-flight request. *)
let shutdown_with ~add_account_accepts ~reason =
  match add_account_accepts with
  | None -> (reason, false)
  | Some accepts ->
      let was_accepting = !accepts in
      accepts := false;
      (reason, was_accepting)

(* The recv thread reclaims /cancel only for add-account
   logins; other logins route it through process_request. *)
let recv_thread_reclaims_cancel ~add_account_login ~path =
  add_account_login && path = "/cancel"

(* On shutdown, a completed add-account callback result is
   retained; otherwise the cancellation error wins. *)
let shutdown_outcome ~add_account_login ~callback_result ~reason =
  match (add_account_login, callback_result) with
  | true, Some result -> Ok result
  | _ -> Error (login_cancellation_error reason)

let server_options_defaults ~codex_home ~client_id
    ~forced_chatgpt_workspace_id =
  {
    L.codex_home;
    client_id;
    issuer = default_issuer;
    port = default_port;
    open_browser = true;
    force_state = None;
    forced_chatgpt_workspace_id;
    codex_streamlined_login = false;
    login_success_page = L.Local_page;
    store_mode = M.File;
    add_account_login = false;
  }

(* run_login_server auth-url ladder over injected bind/browser:
   bind first (actual port), redirect URI from the actual
   port, authorize URL, prompt=select_account for add-account,
   browser open best-effort. *)
let run_login_server_plan ~options ~bind ~open_browser ~pkce ~state =
  match bind options.L.port with
  | Error e -> Error e
  | Ok actual_port ->
      let redirect_uri = A.redirect_uri_for_port actual_port in
      let auth_url =
        A.build_authorize_url ~issuer:options.L.issuer
          ~client_id:options.L.client_id ~redirect_uri ~pkce ~state
          ?forced_chatgpt_workspace_ids:
            options.L.forced_chatgpt_workspace_id ()
      in
      let auth_url =
        if options.L.add_account_login then
          append_query_pairs auth_url [ ("prompt", "select_account") ]
        else auth_url
      in
      if options.L.open_browser then ignore (open_browser auth_url);
      Ok (auth_url, actual_port, redirect_uri)

(* ---------- server.rs process_request ---------- *)

type handled_request =
  | Respond of { status : int; headers : (string * string) list; body : string }
  | Redirect_with_header of { location : string; onboarding : M.login_onboarding_entrypoint option }
  | Redirect_and_exit of { location : string; onboarding : M.login_onboarding_entrypoint option }
  | Respond_and_exit of {
      headers : (string * string) list;
      body : string;
      result : (unit, string * string) result;
    }

let login_error_response ~message ~kind ~error_code ~error_description =
  Respond_and_exit
    {
      headers = [ ("Content-Type", "text/html; charset=utf-8") ];
      body =
        L.render_login_error_page ~message ~error_code ~error_description;
      result = Error (kind, message);
    }

(* process_request over injected exchange/api-key/persist.
   [exchange] returns tokens or the user-facing error string;
   [persist] the save error string. *)
let process_request ~options ~redirect_uri ~actual_port ~state
    ~callback_completed ~exchange ~obtain_api_key ~persist ~target =
  let path, query =
    match String.index_opt target '?' with
    | Some i ->
        ( String.sub target 0 i,
          String.sub target (i + 1) (String.length target - i - 1) )
    | None -> (target, "")
  in
  match path with
  | "/auth/callback" -> (
      let params = callback_parameters_of_query query in
      let params, onboarding =
        match params.cb_state with
        | Some callback_state ->
            let stripped, onboarding =
              strip_life_sciences_suffix ~expected_state:state
                callback_state
            in
            ({ params with cb_state = Some stripped }, onboarding)
        | None -> (params, None)
      in
      match validate_callback_parameters params ~expected_state:state with
      | Error Callback_state_mismatch ->
          Respond { status = 400; headers = []; body = "State mismatch" }
      | Error (Callback_provider { code; description }) ->
          let message = L.oauth_callback_error_message code description in
          login_error_response ~message ~kind:"PermissionDenied"
            ~error_code:(Some code) ~error_description:description
      | Error Callback_missing_code ->
          login_error_response
            ~message:
              "Missing authorization code. Sign-in could not be completed."
            ~kind:"InvalidData"
            ~error_code:(Some "missing_authorization_code")
            ~error_description:None
      | Ok code -> (
          match exchange ~redirect_uri ~code with
          | Error err ->
              login_error_response
                ~message:(Printf.sprintf "Token exchange failed: %s" err)
                ~kind:"Other" ~error_code:(Some "token_exchange_failed")
                ~error_description:None
          | Ok (tokens : L.exchanged_tokens) -> (
              let workspace_check =
                match A.parse_chatgpt_jwt_claims tokens.id_token with
                | Ok info ->
                    A.ensure_workspace_allowed
                      options.L.forced_chatgpt_workspace_id info
                | Error e -> Error e
              in
              match workspace_check with
              | Error message ->
                  login_error_response ~message ~kind:"PermissionDenied"
                    ~error_code:(Some "workspace_restriction")
                    ~error_description:None
              | Ok () -> (
                  let api_key =
                    match obtain_api_key tokens.id_token with
                    | Ok key -> Some key
                    | Error _ -> None
                  in
                  match persist ~api_key ~tokens with
                  | Error err ->
                      login_error_response
                        ~message:
                          "Sign-in completed but credentials could not be \
                           saved locally."
                        ~kind:"Other"
                        ~error_code:(Some "persist_failed")
                        ~error_description:(Some err)
                  | Ok () -> (
                      match
                        L.compose_success_url ~port:actual_port
                          ~issuer:options.L.issuer
                          ~id_token:tokens.id_token
                          ~access_token:tokens.access_token
                          ~codex_streamlined_login:
                            options.L.codex_streamlined_login
                          ~login_success_page:options.L.login_success_page
                      with
                      | L.Local_redirect url ->
                          Redirect_with_header
                            { location = url; onboarding }
                      | L.Hosted_redirect url ->
                          Redirect_and_exit
                            { location = url; onboarding })))))
  | "/success" when options.L.add_account_login && not callback_completed ->
      Respond
        { status = 409; headers = []; body = "Sign-in has not completed" }
  | "/success" ->
      let params = L.parse_query query in
      let streamlined =
        List.exists
          (fun (k, v) -> k = "codex_streamlined_login" && v = "true")
          params
      in
      Respond_and_exit
        {
          headers = [ ("Content-Type", "text/html; charset=utf-8") ];
          body =
            (if streamlined then Codex_login_pages.success_html
             else Codex_login_pages.success_legacy_html);
          result = Ok ();
        }
  | "/cancel" ->
      Respond_and_exit
        {
          headers = [];
          body = "Login cancelled";
          result = Error ("Interrupted", "Login cancelled");
        }
  | _ -> Respond { status = 404; headers = []; body = "Not Found" }

let bad_request_response =
  Respond { status = 400; headers = []; body = "Bad Request" }

(* send_response_with_disconnect wire bytes: status line,
   caller headers minus Connection, Connection: close,
   Content-Length, blank line, body. *)
let disconnect_response_bytes ~status ~reason ~headers ~body =
  let headers =
    List.filter
      (fun (name, _) -> String.lowercase_ascii name <> "connection")
      headers
    @ [
        ("Connection", "close");
        ("Content-Length", string_of_int (String.length body));
      ]
  in
  Printf.sprintf "HTTP/1.1 %d %s\r\n%s\r\n%s" status reason
    (String.concat ""
       (List.map (fun (k, v) -> Printf.sprintf "%s: %s\r\n" k v) headers))
    body

let build_authorize_url = A.build_authorize_url

let cancel_request_bytes port =
  Printf.sprintf
    "GET /cancel HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nConnection: close\r\n\r\n"
    port

let cancel_timeout_seconds = 2

(* bind_server ladder as a step function: AddrInUse cancels
   the previous server once (preferred port only), sleeps
   200ms, retries to 10 attempts, then falls back to 1457
   only from the default port; other errors surface. *)
type bind_state = {
  bind_port : int;
  bind_attempts : int;
  bind_cancel_attempted : bool;
  bind_using_fallback : bool;
}

type bind_action =
  | Bind_ok
  | Bind_cancel_then_retry of bind_state
  | Bind_retry of bind_state
  | Bind_fallback of bind_state
  | Bind_addr_in_use of string
  | Bind_other_error of string

let bind_step ~preferred_port state outcome =
  match outcome with
  | `Ok -> Bind_ok
  | `Other message -> Bind_other_error message
  | `Addr_in_use ->
      let cancel =
        (not state.bind_cancel_attempted) && not state.bind_using_fallback
      in
      let state =
        {
          state with
          bind_cancel_attempted = state.bind_cancel_attempted || cancel;
          bind_attempts = state.bind_attempts + 1;
        }
      in
      if state.bind_attempts >= 10 then
        if preferred_port = default_port && not state.bind_using_fallback
        then
          Bind_fallback
            {
              bind_port = fallback_port;
              bind_attempts = 0;
              bind_cancel_attempted = state.bind_cancel_attempted;
              bind_using_fallback = true;
            }
        else
          Bind_addr_in_use
            (Printf.sprintf "Port 127.0.0.1:%d is already in use"
               state.bind_port)
      else if cancel then Bind_cancel_then_retry state
      else Bind_retry state

let bind_max_attempts = 10
let bind_retry_delay_ms = 200

(* ---------- exchange / persist / workspace / api key ---------- *)

let code_exchange_should_retry_with_system_proxy =
  L.code_exchange_should_retry_with_system_proxy

let code_exchange_connect_timeout_secs =
  L.code_exchange_connect_timeout_secs

(* exchange_code_for_tokens error classification: a rejection
   with a body-read error surfaces that error; other
   rejections their Display; transport/invalid verbatim. *)
let classify_exchange_error = function
  | L.Rejected { status; body } ->
      Printf.sprintf "rejected:%d:%s" status body
  | L.Transport_error message -> message
  | L.Invalid_response -> "invalid response"

(* persist_tokens_async add-account gates, in upstream order:
   workspace claim, then fedramp/user-id/account match. *)
let add_account_persist_gate ~id_info ~access_info =
  match id_info.A.chatgpt_account_id with
  | None -> Error ("Other", "Missing workspace in the new login")
  | Some workspace ->
      if
        id_info.A.chatgpt_account_is_fedramp
        || id_info.A.chatgpt_user_id = None
        || id_info.A.chatgpt_user_id <> access_info.A.chatgpt_user_id
        || access_info.A.chatgpt_account_id <> Some workspace
      then
        Error
          ( "PermissionDenied",
            "This login cannot be added to the saved accounts" )
      else Ok workspace

type persist_dispatch =
  | Persist_add_account
  | Persist_workspace_login
  | Persist_save_auth_with_policy

let persist_dispatch ~add_account_login ~workspace_login =
  if add_account_login then Persist_add_account
  else if workspace_login then Persist_workspace_login
  else Persist_save_auth_with_policy

(* TokenData assembled by persist: provenance from options,
   fresh login owner, account id from the id-token claims. *)
let persist_token_data ~issuer ~client_id ~login_owner_id
    (tokens : L.exchanged_tokens) =
  let account_id =
    match J.get_string "chatgpt_account_id" (L.jwt_auth_claims tokens.id_token) with
    | Some _ as id -> id
    | None -> None
  in
  {
    A.id_token =
      (match A.parse_chatgpt_jwt_claims tokens.id_token with
      | Ok info -> info
      | Error _ -> A.empty_id_token_info tokens.id_token);
    access_token = tokens.access_token;
    refresh_token = tokens.refresh_token;
    oauth_provenance =
      Some { A.issuer; client_id };
    login_owner_id = Some login_owner_id;
    account_id;
  }

let ensure_workspace_allowed = A.ensure_workspace_allowed
let ensure_workspace_account_allowed = A.ensure_workspace_account_allowed
let oauth_callback_error_message = L.oauth_callback_error_message
let is_missing_codex_entitlement_error =
  L.is_missing_codex_entitlement_error

let render_login_error_page = L.render_login_error_page
let urlencoding_encode = L.urlencoding_encode
let compose_success_url = L.compose_success_url
let jwt_auth_claims = L.jwt_auth_claims

(* ---------- device_code_auth.rs ---------- *)

let device_code_not_enabled_message = A.device_code_not_enabled_message
let device_auth_timeout_message = A.device_auth_timeout_message
let device_auth_max_wait_seconds = A.device_auth_max_wait_seconds
let parse_user_code_response = L.parse_user_code_response
let parse_device_interval = L.parse_device_interval
let device_code_prompt = A.device_code_prompt

(* request_user_code over an injected send. *)
let request_user_code_with ~send ~issuer ~client_id =
  let url = A.device_usercode_url issuer in
  match
    send ~url ~body:(J.to_string (A.device_usercode_request_json ~client_id))
  with
  | Error msg -> Error msg
  | Ok (status, _body) when status = 404 ->
      Error device_code_not_enabled_message
  | Ok (status, _body) when status < 200 || status >= 300 ->
      Error
        (Printf.sprintf "device code request failed with status %s"
           (U.http_status_display status))
  | Ok (_status, body) -> (
      match parse_user_code_response body with
      | Error e -> Error e
      | Ok (device_auth_id, user_code, interval) ->
          Ok
            {
              A.verification_url = A.device_verification_url issuer;
              user_code;
              device_auth_id;
              interval;
            })

(* poll_for_token over injected send/clock/sleep: 403/404
   retry until the 15-minute cap, sleeping
   min(interval, remaining); success decodes strictly. *)
let poll_for_token_with ~send ~now ~sleep ~issuer ~device_auth_id
    ~user_code ~interval =
  let url = A.device_token_url issuer in
  let max_wait = float_of_int device_auth_max_wait_seconds in
  let start = now () in
  let rec loop () =
    match
      send ~url
        ~body:
          (J.to_string
             (A.device_token_poll_request_json ~device_auth_id ~user_code))
    with
    | Error msg -> Error msg
    | Ok (status, body) ->
        if status >= 200 && status < 300 then
          match J.of_string body with
          | Ok j -> (
              match
                ( J.get_string "authorization_code" j,
                  J.get_string "code_challenge" j,
                  J.get_string "code_verifier" j )
              with
              | Some authorization_code, Some code_challenge, Some code_verifier ->
                  Ok
                    {
                      L.authorization_code;
                      code_challenge;
                      code_verifier;
                    }
              | _ -> Error "device auth response missing code fields")
          | Error e -> Error e
        else if status = 403 || status = 404 then
          let elapsed = now () -. start in
          if elapsed >= max_wait then Error device_auth_timeout_message
          else begin
            sleep (min (float_of_int interval) (max_wait -. elapsed));
            loop ()
          end
        else
          Error
            (Printf.sprintf "device auth failed with status %s"
               (U.http_status_display status))
  in
  loop ()

(* complete_device_code_login ladder over injected steps:
   poll, exchange with the device redirect URI, workspace
   gate (PermissionDenied), persist with no API key. *)
let complete_device_code_login_with ~poll ~exchange ~workspace_allowed
    ~persist ~issuer =
  match poll () with
  | Error e -> Error ("Other", e)
  | Ok (success : L.device_code_success) -> (
      let pkce =
        {
          A.code_verifier = success.code_verifier;
          code_challenge = success.code_challenge;
        }
      in
      match
        exchange ~redirect_uri:(A.device_redirect_uri issuer) ~pkce
          ~code:success.authorization_code
      with
      | Error err ->
          Error
            ("Other", Printf.sprintf "device code exchange failed: %s" err)
      | Ok tokens -> (
          match workspace_allowed tokens with
          | Error message -> Error ("PermissionDenied", message)
          | Ok () -> (
              match persist ~api_key:None ~tokens with
              | Ok () -> Ok ()
              | Error message -> Error ("Other", message))))

(* ---------- oauth/device.rs ---------- *)

let max_oauth_response_bytes = 64 * 1024

type device_authorization_error =
  | Device_expired
  | Device_denied
  | Device_invalid_verification_url
  | Device_invalid_user_code
  | Device_policy_denied of string

let device_authorization_error_display = function
  | Device_expired -> "Device authorization expired; start sign-in again"
  | Device_denied ->
      "Device authorization was denied; start sign-in again when ready"
  | Device_invalid_verification_url ->
      "The authorization server returned an invalid device verification URL"
  | Device_invalid_user_code ->
      "The authorization server returned an invalid user code"
  | Device_policy_denied message -> message

let device_authorization_error_kind = function
  | Device_expired -> "TimedOut"
  | Device_denied | Device_policy_denied _ -> "PermissionDenied"
  | Device_invalid_verification_url | Device_invalid_user_code ->
      "InvalidData"

(* device_grant_error: only unsupported_grant_type /
   unauthorized_client are Unsupported (browser fallback). *)
let device_grant_error_kind = function
  | "unsupported_grant_type" | "unauthorized_client" -> "Unsupported"
  | _ -> "Other"

(* DeviceHttpClient body-clearing: oauth2 drops the status,
   so a non-200/400/401/403 response whose body is not a
   recognized non-unsupported Basic error is emptied. *)
let device_http_body_cleared ~status ~error_code =
  if List.mem status [ 200; 400; 401; 403 ] then false
  else
    match error_code with
    | None -> true
    | Some code -> device_grant_error_kind code = "Unsupported"

type device_authorization_options = {
  device_url : string;
  token_url : string;
  client_id : string;
  scopes : string list;
  resource : string option;
  request_timeout_seconds : float;
}

(* authorize_device over injected permit/request/present/poll
   steps, preserving upstream ordering: URL validation,
   device permit, device request, user-code control check,
   verification URL validation, token permit, present, poll. *)
let authorize_device_with ~acquire_permit ~request_device ~present ~poll
    options =
  let valid_url url =
    match H.parse_url url with Some _ -> true | None -> false
  in
  if not (valid_url options.device_url) then
    Error ("Other", "Invalid device authorization URL")
  else if not (valid_url options.token_url) then
    Error ("Other", "Invalid OAuth token URL")
  else
    match acquire_permit options.device_url with
    | Error denial ->
        Error
          ( device_authorization_error_kind (Device_policy_denied denial),
            denial )
    | Ok () -> (
        let extra =
          match options.resource with
          | Some resource -> [ ("resource", resource) ]
          | None -> []
        in
        match
          request_device ~scopes:options.scopes ~extra
            ~timeout_seconds:options.request_timeout_seconds
        with
        | Error (`Server code) ->
            Error (device_grant_error_kind code, code)
        | Error (`Other message) ->
            Error ("Other", "Device authorization request failed: " ^ message)
        | Ok (user_code, verification_uri) ->
            if
              String.exists
                (fun c -> Char.code c < 0x20 || Char.code c = 0x7f)
                user_code
            then
              Error
                ( device_authorization_error_kind Device_invalid_user_code,
                  device_authorization_error_display
                    Device_invalid_user_code )
            else
              match
                H.validate_endpoint_url verification_uri
                  "device verification URL"
              with
              | Error _ ->
                  Error
                    ( device_authorization_error_kind
                        Device_invalid_verification_url,
                      device_authorization_error_display
                        Device_invalid_verification_url )
              | Ok _ -> (
                  match acquire_permit options.token_url with
                  | Error denial ->
                      Error
                        ( device_authorization_error_kind
                            (Device_policy_denied denial),
                          denial )
                  | Ok () -> (
                      present ~verification_uri ~user_code;
                      match poll ~extra with
                      | Ok token -> Ok token
                      | Error (`Server "access_denied") ->
                          Error
                            ( device_authorization_error_kind Device_denied,
                              device_authorization_error_display Device_denied )
                      | Error (`Server "expired_token") ->
                          Error
                            ( device_authorization_error_kind Device_expired,
                              device_authorization_error_display
                                Device_expired )
                      | Error (`Server code) ->
                          if device_grant_error_kind code = "Unsupported"
                          then Error ("Unsupported", code)
                          else
                            Error ("Other", "Device authorization failed")
                      | Error (`Other _) ->
                          Error ("Other", "Device authorization failed"))))

(* ---------- device_login.rs ---------- *)

(* prefer_device_login: SSH, or Linux without a non-empty
   DISPLAY/WAYLAND_DISPLAY, or no browser (a spawn_blocking
   failure counts as unavailable). *)
let prefer_device_login_with ~is_ssh ~os ~getenv ~browser_probe =
  if is_ssh then true
  else if
    os = "linux"
    && not
         (List.exists
            (fun name ->
              match getenv name with
              | Some value -> value <> ""
              | None -> false)
            [ "DISPLAY"; "WAYLAND_DISPLAY" ])
  then true
  else
    match browser_probe () with
    | Ok available -> not available
    | Error _ -> true

(* ---------- credential_export.rs ---------- *)

let max_credential_output_bytes = M.max_credential_output_bytes
let run_credential_export = M.run_credential_export

(* Bounded-output classification: over 64KiB is InvalidData
   before the exit status is consulted; timeout wording
   carries the configured milliseconds. *)
let credential_export_outcome ~provider ~timeout_ms ~output_len ~status =
  if output_len > max_credential_output_bytes then
    Error
      ( "InvalidData",
        Printf.sprintf "%s credential export output exceeds 64 KiB"
          provider )
  else
    match status with
    | `Timeout ->
        Error
          ( "TimedOut",
            Printf.sprintf
              "%s credential export command timed out after %Ld ms"
              provider timeout_ms )
    | `Exited 0 -> Ok ()
    | `Exited code ->
        Error
          ( "Other",
            Printf.sprintf
              "%s credential export command exited with exit status: %d"
              provider code )
    | `Signaled signal ->
        Error
          ( "Other",
            Printf.sprintf
              "%s credential export command exited with signal: %d"
              provider signal )

(* lib.rs public surface of this cluster. *)
let login_public_surface =
  [
    "DeviceCode";
    "LoginCallbackResult";
    "LoginOnboardingEntrypoint";
    "LoginServer";
    "LoginSuccessPage";
    "LoginSuccessPageBrand";
    "OAuthDeviceCodePrompt";
    "ServerOptions";
    "ShutdownHandle";
    "complete_device_code_login";
    "prefer_device_login";
    "request_device_code";
    "run_credential_export";
    "run_device_code_login";
    "run_login_server";
    "CODEX_OPEN_APP_URL";
  ]
