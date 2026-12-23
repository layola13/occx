(* Login flows execution: browser OAuth callback server,
   device-code polling, token exchange/refresh/revoke sending.
   Upstream: login/src/server.rs (bind 1455 fallback 1457,
   /auth/callback, /success, /cancel, cancel-previous-server,
   exchange_code_for_tokens, obtain_api_key, persist_tokens),
   login/src/success_page.rs (compose_success_url),
   login/src/device_code_auth.rs (request/poll/complete),
   login/src/oauth/{authorization,client,device,error,pkce}.rs,
   login/src/auth/{manager refresh,revoke,default_client}.rs.
   Reuse: ococ lib/oauth_exec.ml runs the same loopback flow for
   opencode (1455/1457, codex_cli_simplified_flow) — mechanism
   reference only; wording/routes/state handling transcribed
   from codex. Sending goes through Codex_transport's sqrequest
   subprocess (ococ engine, no opencode semantics). *)

module A = Codex_auth
module J = Codex_json
module U = Codex_util
module T = Codex_transport

(* ---------- shared HTTP send via sqrequest ---------- *)

let send_http req = T.Sqrequest_transport.send req

let post_form url form =
  send_http
    {
      T.meth = "POST";
      url;
      headers = [ ("content-type", "application/x-www-form-urlencoded") ];
      body = Some form;
    }

let post_json url json =
  send_http
    {
      T.meth = "POST";
      url;
      headers = [ ("content-type", "application/json") ];
      body = Some (J.to_string json);
    }

let get_with_headers url headers =
  send_http { T.meth = "GET"; url; headers; body = None }

(* ---------- oauth/error.rs surface ---------- *)

type oauth_error =
  | Rejected of { status : int; body : string }
  | Transport_error of string
  | Invalid_response

let oauth_error_to_string = function
  | Rejected { status; body } ->
      if String.trim body = "" then
        Printf.sprintf "token endpoint returned status %d" status
      else body
  | Transport_error msg -> msg
  | Invalid_response -> "token endpoint returned an invalid response"

let oauth_callback_error_message code description =
  match description with
  | Some d when String.trim d <> "" -> d
  | _ -> Printf.sprintf "OAuth callback error: %s" code

(* ---------- token exchange / obtain api key / refresh ---------- *)

type exchanged_tokens = {
  id_token : string;
  access_token : string;
  refresh_token : string;
}

let parse_exchanged_tokens body =
  match J.of_string body with
  | Ok j -> (
      match
        ( J.get_string "id_token" j,
          J.get_string "access_token" j,
          J.get_string "refresh_token" j )
      with
      | Some id_token, Some access_token, Some refresh_token ->
          Ok { id_token; access_token; refresh_token }
      | _ -> Error Invalid_response)
  | Error _ -> Error Invalid_response

let exchange_code_for_tokens ~issuer ~client_id ~redirect_uri ~pkce ~code =
  let endpoint = A.token_endpoint_of_issuer issuer in
  let form = A.token_exchange_form ~client_id ~redirect_uri ~pkce ~code in
  match post_form endpoint form with
  | Error msg -> Error (Transport_error msg)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        parse_exchanged_tokens resp.T.body
      else Error (Rejected { status = resp.T.status; body = resp.T.body })

(* obtain_api_key: RFC 8693 token exchange for an API key,
   best-effort (caller ignores failure). *)
let obtain_api_key ~issuer ~client_id ~id_token =
  let endpoint = A.token_endpoint_of_issuer issuer in
  let form =
    U.encode_query
      [
        ("grant_type", "urn:ietf:params:oauth:grant-type:token-exchange");
        ("client_id", client_id);
        ("requested_token", "openai-api-key");
        ("subject_token", id_token);
        ("subject_token_type", "urn:ietf:params:oauth:token-type:id_token");
      ]
  in
  match post_form endpoint form with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        match J.of_string resp.T.body with
        | Ok j -> (
            match J.get_string "access_token" j with
            | Some key -> Ok key
            | None -> Error "api key exchange response missing access_token")
        | Error e -> Error e
      else
        Error
          (Printf.sprintf "api key exchange failed with status %d"
             resp.T.status)

(* Refresh: JSON body, 45s timeout upstream (sqrequest has no
   per-request timeout knob yet; registered in COVERAGE.md).
   RefreshResponse fields are all optional upstream
   (manager.rs): a partial response merges into the stored
   tokens, absent fields keep their previous values. *)
type refresh_response = {
  id_token : string option;
  access_token : string option;
  refresh_token : string option;
}

let refresh_tokens_with ~send ~provenance ~client_id ~refresh_token =
  let endpoint = A.refresh_token_endpoint provenance in
  let body = A.refresh_request_json ~client_id ~refresh_token in
  let req =
    {
      T.meth = "POST";
      url = endpoint;
      headers = [ ("content-type", "application/json") ];
      body = Some (J.to_string body);
    }
  in
  match send req with
  | Error msg -> Error (Transport_error msg)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        match J.of_string resp.T.body with
        | Ok j ->
            Ok
              {
                id_token = J.get_string "id_token" j;
                access_token = J.get_string "access_token" j;
                refresh_token = J.get_string "refresh_token" j;
              }
        | Error _ -> Error Invalid_response
      else Error (Rejected { status = resp.T.status; body = resp.T.body })

let refresh_tokens ~provenance ~client_id ~refresh_token =
  refresh_tokens_with ~send:send_http ~provenance ~client_id ~refresh_token

(* Error code of a refresh rejection body, for permanence
   classification (manager.rs rejection.detail.error_code()). *)
let refresh_rejection_code body =
  match J.of_string body with
  | Ok j -> (
      match J.get "error" j with
      | Some err -> (
          match J.get_string "code" err with
          | Some _ as code -> code
          | None -> J.get_string "error" j)
      | None -> (
          match J.get_string "code" j with
          | Some _ as code -> code
          | None -> J.get_string "error" j))
  | Error _ -> None

(* Classify a refresh rejection body (manager.rs): error code in
   {"error":{"code":...}} or {"code":...}. *)
let classify_refresh_rejection ~status ~body =
  let code = refresh_rejection_code body in
  A.classify_refresh_token_failure ~code
    ~is_invalid_grant_bad_request:
      (status = 400
      && match code with
         | Some c -> String.lowercase_ascii c = "invalid_grant"
         | None -> false)

(* Revoke (revoke.rs): best-effort, JSON body. *)
let revoke_auth_tokens auth =
  match Codex_auth_modes.revocable_token auth with
  | None -> Ok ()
  | Some (token, kind) ->
      let endpoint = Codex_auth_modes.revoke_token_endpoint () in
      let body = Codex_auth_modes.revoke_request_json ~token ~kind in
      (match post_json endpoint body with
      | Ok _ -> Ok ()
      | Error msg -> Error msg)

(* persist_tokens: Chatgpt mode, tokens + obtained api key,
   last_refresh = now. *)
let persist_tokens ~codex_home ~mode ~api_key ~(tokens : exchanged_tokens) =
  match A.parse_chatgpt_jwt_claims tokens.id_token with
  | Error e -> Error e
  | Ok id_token_info ->
      let auth =
        {
          A.empty_auth with
          auth_mode = Some A.Chatgpt;
          openai_api_key = api_key;
          tokens =
            Some
              {
                A.id_token = id_token_info;
                access_token = tokens.access_token;
                refresh_token = tokens.refresh_token;
                oauth_provenance = None;
                login_owner_id = None;
                account_id = id_token_info.chatgpt_account_id;
              };
          last_refresh = Some (Unix.gettimeofday ());
        }
      in
      Codex_auth_modes.save_auth ~codex_home ~mode auth

(* ---------- success_page.rs compose_success_url ---------- *)

let codex_open_app_url = "https://chatgpt.com/codex/open-app"

type login_success_page_brand = Codex_brand | Chatgpt_brand

let brand_to_string = function
  | Codex_brand -> "codex"
  | Chatgpt_brand -> "chatgpt"

type login_success_page =
  | Local_page
  | Hosted_page of { url : string; app_brand : login_success_page_brand }

type login_success_redirect = Local_redirect of string | Hosted_redirect of string

let jwt_auth_claims jwt =
  match A.decode_jwt_payload jwt with
  | Ok j -> (
      match J.get "https://api.openai.com/auth" j with
      | Some claims -> claims
      | None -> J.obj [])
  | Error _ -> J.obj []

let compose_success_url ~port ~issuer ~id_token ~access_token
    ~codex_streamlined_login ~login_success_page =
  let claims = jwt_auth_claims id_token in
  let org_id = Option.value (J.get_string "organization_id" claims) ~default:"" in
  let project_id =
    Option.value (J.get_string "project_id" claims) ~default:""
  in
  let completed_onboarding =
    Option.value (J.get_bool "completed_platform_onboarding" claims)
      ~default:false
  in
  let is_org_owner =
    Option.value (J.get_bool "is_org_owner" claims) ~default:false
  in
  let needs_setup = (not completed_onboarding) && is_org_owner in
  match login_success_page with
  | Hosted_page { url; app_brand } when not needs_setup ->
      let base =
        match String.index_opt url '?' with
        | Some i -> String.sub url 0 i
        | None -> url
      in
      Hosted_redirect
        (Printf.sprintf "%s?source=login&app_brand=%s" base
           (brand_to_string app_brand))
  | _ ->
      let access_claims = jwt_auth_claims access_token in
      let plan_type =
        Option.value (J.get_string "chatgpt_plan_type" access_claims)
          ~default:""
      in
      let platform_url =
        if issuer = A.default_issuer then "https://platform.openai.com"
        else "https://platform.api.openai.org"
      in
      let params =
        [
          ("id_token", id_token);
          ("needs_setup", string_of_bool needs_setup);
          ("org_id", org_id);
          ("project_id", project_id);
          ("plan_type", plan_type);
          ("platform_url", platform_url);
        ]
      in
      let params =
        if codex_streamlined_login then
          params @ [ ("codex_streamlined_login", "true") ]
        else params
      in
      Local_redirect
        (Printf.sprintf "http://127.0.0.1:%d/success?%s" port
           (U.encode_query params))

(* ---------- server.rs callback server ---------- *)

type server_options = {
  codex_home : string;
  client_id : string;
  issuer : string;
  port : int;
  open_browser : bool;
  force_state : string option;
  forced_chatgpt_workspace_id : string list option;
  codex_streamlined_login : bool;
  login_success_page : login_success_page;
  store_mode : Codex_auth_modes.auth_credentials_store_mode;
  add_account_login : bool;
}

let default_server_options ~codex_home =
  {
    codex_home;
    client_id = A.oauth_client_id ();
    issuer = A.default_issuer;
    port = A.default_port;
    open_browser = true;
    force_state = None;
    forced_chatgpt_workspace_id = None;
    codex_streamlined_login = false;
    login_success_page = Local_page;
    store_mode = Codex_auth_modes.File;
    add_account_login = false;
  }

let send_cancel_request port =
  try
    let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, port) in
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.connect fd addr;
    let req =
      Printf.sprintf
        "GET /cancel HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nConnection: \
         close\r\n\r\n"
        port
    in
    ignore (Unix.write_substring fd req 0 (String.length req));
    let buf = Bytes.create 64 in
    ignore (try Unix.read fd buf 0 64 with Unix.Unix_error _ -> 0);
    Unix.close fd;
    Ok ()
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* bind_server: preferred port, cancel previous server once,
   10 attempts x 200ms, then fallback 1457 for the default port. *)
let bind_server port =
  let try_bind p =
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt fd Unix.SO_REUSEADDR true;
    try
      Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, p));
      Unix.listen fd 16;
      Ok fd
    with Unix.Unix_error (e, _, _) ->
      Unix.close fd;
      Error e
  in
  let rec attempt p ~cancel_attempted ~using_fallback ~attempts =
    match try_bind p with
    | Ok fd -> Ok (fd, p)
    | Error Unix.EADDRINUSE ->
        let cancel_attempted =
          if (not cancel_attempted) && not using_fallback then begin
            ignore (send_cancel_request p);
            true
          end
          else cancel_attempted
        in
        Unix.sleepf 0.2;
        let attempts = attempts + 1 in
        if attempts >= 10 then
          if port = A.default_port && not using_fallback then
            attempt A.fallback_port ~cancel_attempted ~using_fallback:true
              ~attempts:0
          else
            Error
              (Printf.sprintf "Port 127.0.0.1:%d is already in use" p)
        else attempt p ~cancel_attempted ~using_fallback ~attempts
    | Error e -> Error (Unix.error_message e)
  in
  attempt port ~cancel_attempted:false ~using_fallback:false ~attempts:0

let parse_query query =
  if query = "" then []
  else
    String.split_on_char '&' query
    |> List.filter_map (fun pair ->
           match String.index_opt pair '=' with
           | Some i ->
               Some
                 ( U.percent_decode (String.sub pair 0 i),
                   U.percent_decode
                     (String.sub pair (i + 1)
                        (String.length pair - i - 1)) )
           | None -> Some (U.percent_decode pair, ""))

let write_response fd status headers body =
  let reason =
    match status with
    | 200 -> "OK"
    | 302 -> "Found"
    | 400 -> "Bad Request"
    | 404 -> "Not Found"
    | 409 -> "Conflict"
    | _ -> "OK"
  in
  let buf = Buffer.create 512 in
  Buffer.add_string buf (Printf.sprintf "HTTP/1.1 %d %s\r\n" status reason);
  List.iter
    (fun (k, v) -> Buffer.add_string buf (Printf.sprintf "%s: %s\r\n" k v))
    headers;
  Buffer.add_string buf "Connection: close\r\n";
  Buffer.add_string buf
    (Printf.sprintf "Content-Length: %d\r\n\r\n" (String.length body));
  Buffer.add_string buf body;
  let s = Buffer.contents buf in
  let rec go off =
    if off < String.length s then
      go (off + Unix.write_substring fd s off (String.length s - off))
  in
  try go 0 with Unix.Unix_error _ -> ()

let read_request_path fd =
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    if Buffer.length buf > 65536 then ()
    else
      match Unix.read fd chunk 0 (Bytes.length chunk) with
      | 0 -> ()
      | n ->
          Buffer.add_subbytes buf chunk 0 n;
          let s = Buffer.contents buf in
          if
            not
              (let m = String.length s in
               m >= 4 && String.sub s (m - 4) 4 = "\r\n\r\n"
               || (m >= 2 && String.sub s (m - 2) 2 = "\n\n"))
          then go ()
      | exception Unix.Unix_error _ -> ()
  in
  go ();
  let first_line =
    match String.split_on_char '\n' (Buffer.contents buf) with
    | line :: _ -> String.trim line
    | [] -> ""
  in
  match String.split_on_char ' ' first_line with
  | _meth :: target :: _ -> Some target
  | _ -> None

type login_server = {
  auth_url : string;
  actual_port : int;
  listen_fd : Unix.file_descr;
  options : server_options;
  pkce : A.pkce_codes;
  state : string;
  redirect_uri : string;
}

let open_browser_url url =
  (* webbrowser::open equivalent on Linux *)
  try
    let pid =
      Unix.create_process "xdg-open" [| "xdg-open"; url |] Unix.stdin
        Unix.stdout Unix.stderr
    in
    ignore (Unix.waitpid [ Unix.WNOHANG ] pid)
  with Unix.Unix_error _ -> ()

let run_login_server options =
  let pkce = A.generate_pkce () in
  let state =
    Option.value options.force_state ~default:(A.generate_state ())
  in
  match bind_server options.port with
  | Error e -> Error e
  | Ok (listen_fd, actual_port) ->
      let redirect_uri = A.redirect_uri_for_port actual_port in
      let auth_url =
        A.build_authorize_url ~issuer:options.issuer
          ~client_id:options.client_id ~redirect_uri ~pkce ~state
          ?forced_chatgpt_workspace_ids:options.forced_chatgpt_workspace_id
          ()
      in
      let auth_url =
        if options.add_account_login then
          auth_url ^ "&prompt=select_account"
        else auth_url
      in
      if options.open_browser then open_browser_url auth_url;
      Ok
        {
          auth_url;
          actual_port;
          listen_fd;
          options;
          pkce;
          state;
          redirect_uri;
        }

let cancel_login_server server =
  ignore (send_cancel_request server.actual_port)

(* block_until_done: accept loop with upstream route semantics.
   Returns the callback result (onboarding entrypoint). *)
let block_until_done server =
  let opts = server.options in
  let callback_result = ref None in
  let rec loop () =
    let client_fd, _ = Unix.accept server.listen_fd in
    let target = read_request_path client_fd in
    let path, query =
      match target with
      | None -> ("", "")
      | Some t -> (
          match String.index_opt t '?' with
          | Some i ->
              ( String.sub t 0 i,
                String.sub t (i + 1) (String.length t - i - 1) )
          | None -> (t, ""))
    in
    let finish result =
      Unix.close client_fd;
      Unix.close server.listen_fd;
      result
    in
    match path with
    | "/auth/callback" -> (
        let params = parse_query query in
        let params, onboarding =
          match List.assoc_opt "state" params with
          | Some s
            when String.length s
                 > String.length
                     Codex_auth_modes.life_sciences_oauth_state_suffix
                 && String.sub s
                      (String.length s
                      - String.length
                          Codex_auth_modes.life_sciences_oauth_state_suffix)
                      (String.length
                         Codex_auth_modes.life_sciences_oauth_state_suffix)
                    = Codex_auth_modes.life_sciences_oauth_state_suffix
                 && String.sub s 0
                      (String.length s
                      - String.length
                          Codex_auth_modes.life_sciences_oauth_state_suffix)
                    = server.state ->
              ( ("state", server.state)
                :: List.remove_assoc "state" params,
                Some Codex_auth_modes.Life_sciences )
          | _ -> (params, None)
        in
        match A.validate_callback ~expected_state:server.state params with
        | Error A.State_mismatch ->
            write_response client_fd 400 [] "State mismatch";
            Unix.close client_fd;
            loop ()
        | Error (A.Provider_error { code; description }) ->
            let message = oauth_callback_error_message code description in
            write_response client_fd 400
              [ ("content-type", "text/html; charset=utf-8") ]
              Codex_login_pages.error_html;
            finish (Error message)
        | Error A.Missing_code ->
            write_response client_fd 400
              [ ("content-type", "text/html; charset=utf-8") ]
              Codex_login_pages.error_html;
            finish
              (Error
                 "Missing authorization code. Sign-in could not be \
                  completed.")
        | Ok code -> (
            match
              exchange_code_for_tokens ~issuer:opts.issuer
                ~client_id:opts.client_id
                ~redirect_uri:server.redirect_uri ~pkce:server.pkce ~code
            with
            | Error err ->
                write_response client_fd 400
                  [ ("content-type", "text/html; charset=utf-8") ]
                  Codex_login_pages.error_html;
                finish
                  (Error
                     (Printf.sprintf "Token exchange failed: %s"
                        (oauth_error_to_string err)))
            | Ok tokens -> (
                let id_info = A.parse_chatgpt_jwt_claims tokens.id_token in
                let workspace_check =
                  match id_info with
                  | Ok info ->
                      A.ensure_workspace_allowed
                        opts.forced_chatgpt_workspace_id info
                  | Error e -> Error e
                in
                match workspace_check with
                | Error message ->
                    write_response client_fd 400
                      [ ("content-type", "text/html; charset=utf-8") ]
                      Codex_login_pages.error_html;
                    finish (Error message)
                | Ok () ->
                    let api_key =
                      match
                        obtain_api_key ~issuer:opts.issuer
                          ~client_id:opts.client_id
                          ~id_token:tokens.id_token
                      with
                      | Ok key -> Some key
                      | Error _ -> None
                    in
                    (match
                       persist_tokens ~codex_home:opts.codex_home
                         ~mode:opts.store_mode ~api_key ~tokens
                     with
                    | Error err ->
                        write_response client_fd 400
                          [ ("content-type", "text/html; charset=utf-8") ]
                          Codex_login_pages.error_html;
                        finish
                          (Error
                             ("Sign-in completed but credentials could \
                               not be saved locally.: " ^ err))
                    | Ok () ->
                        callback_result :=
                          Some
                            {
                              Codex_auth_modes.onboarding_entrypoint =
                                onboarding;
                            };
                        let redirect =
                          compose_success_url ~port:server.actual_port
                            ~issuer:opts.issuer ~id_token:tokens.id_token
                            ~access_token:tokens.access_token
                            ~codex_streamlined_login:
                              opts.codex_streamlined_login
                            ~login_success_page:opts.login_success_page
                        in
                        (match redirect with
                        | Local_redirect url ->
                            write_response client_fd 302
                              [ ("Location", url) ] "";
                            Unix.close client_fd;
                            loop ()
                        | Hosted_redirect url ->
                            write_response client_fd 302
                              [ ("Location", url) ] "";
                            finish
                              (Ok
                                 (Option.value !callback_result
                                    ~default:
                                      {
                                        Codex_auth_modes
                                        .onboarding_entrypoint = None;
                                      })))))))
    | "/success" when opts.add_account_login && !callback_result = None ->
        write_response client_fd 409 [] "Sign-in has not completed";
        Unix.close client_fd;
        loop ()
    | "/success" ->
        let params = parse_query query in
        let streamlined =
          List.assoc_opt "codex_streamlined_login" params = Some "true"
        in
        let body =
          if streamlined then Codex_login_pages.success_html
          else Codex_login_pages.success_legacy_html
        in
        write_response client_fd 200
          [ ("content-type", "text/html; charset=utf-8") ]
          body;
        finish
          (Ok
             (Option.value !callback_result
                ~default:
                  { Codex_auth_modes.onboarding_entrypoint = None }))
    | "/cancel" ->
        write_response client_fd 200 [] "Login cancelled";
        finish (Error "Login cancelled")
    | _ ->
        write_response client_fd 404 [] "Not Found";
        Unix.close client_fd;
        loop ()
  in
  loop ()

(* ---------- device_code_auth.rs execution ---------- *)

let request_device_code ~issuer ~client_id =
  let url = A.device_usercode_url issuer in
  match post_json url (A.device_usercode_request_json ~client_id) with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status = 404 then Error A.device_code_not_enabled_message
      else if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          (Printf.sprintf "device code request failed with status %d"
             resp.T.status)
      else
        match J.of_string resp.T.body with
        | Error e -> Error e
        | Ok j -> (
            let user_code =
              match J.get_string "user_code" j with
              | Some _ as c -> c
              | None -> J.get_string "usercode" j
            in
            match (J.get_string "device_auth_id" j, user_code) with
            | Some device_auth_id, Some user_code ->
                let interval =
                  match J.get "interval" j with
                  | Some (J.Str s) ->
                      Option.value (int_of_string_opt (String.trim s))
                        ~default:5
                  | Some (J.Num n) ->
                      Option.value (int_of_string_opt n) ~default:5
                  | _ -> 5
                in
                Ok
                  {
                    A.verification_url = A.device_verification_url issuer;
                    user_code;
                    device_auth_id;
                    interval;
                  }
            | _ -> Error "device code response missing device_auth_id/user_code")

type device_code_success = {
  authorization_code : string;
  code_challenge : string;
  code_verifier : string;
}

let poll_for_token ~issuer ~device_auth_id ~user_code ~interval =
  let url = A.device_token_url issuer in
  let max_wait = float_of_int A.device_auth_max_wait_seconds in
  let start = Unix.gettimeofday () in
  let rec loop () =
    match
      post_json url
        (A.device_token_poll_request_json ~device_auth_id ~user_code)
    with
    | Error msg -> Error msg
    | Ok resp ->
        if resp.T.status >= 200 && resp.T.status < 300 then
          match J.of_string resp.T.body with
          | Ok j -> (
              match
                ( J.get_string "authorization_code" j,
                  J.get_string "code_challenge" j,
                  J.get_string "code_verifier" j )
              with
              | Some authorization_code, Some code_challenge, Some code_verifier
                ->
                  Ok { authorization_code; code_challenge; code_verifier }
              | _ -> Error "device auth response missing code fields")
          | Error e -> Error e
        else if resp.T.status = 403 || resp.T.status = 404 then
          let elapsed = Unix.gettimeofday () -. start in
          if elapsed >= max_wait then Error A.device_auth_timeout_message
          else begin
            Unix.sleepf (min (float_of_int interval) (max_wait -. elapsed));
            loop ()
          end
        else
          Error
            (Printf.sprintf "device auth failed with status %d" resp.T.status)
  in
  loop ()

let complete_device_code_login ~options ~device_code =
  let issuer = options.issuer in
  match
    poll_for_token ~issuer ~device_auth_id:device_code.A.device_auth_id
      ~user_code:device_code.A.user_code ~interval:device_code.A.interval
  with
  | Error e -> Error e
  | Ok success -> (
      let pkce =
        {
          A.code_verifier = success.code_verifier;
          code_challenge = success.code_challenge;
        }
      in
      match
        exchange_code_for_tokens ~issuer ~client_id:options.client_id
          ~redirect_uri:(A.device_redirect_uri issuer) ~pkce
          ~code:success.authorization_code
      with
      | Error err ->
          Error
            (Printf.sprintf "device code exchange failed: %s"
               (oauth_error_to_string err))
      | Ok tokens -> (
          match A.parse_chatgpt_jwt_claims tokens.id_token with
          | Error e -> Error e
          | Ok info -> (
              match
                A.ensure_workspace_allowed
                  options.forced_chatgpt_workspace_id info
              with
              | Error message -> Error message
              | Ok () ->
                  persist_tokens ~codex_home:options.codex_home
                    ~mode:options.store_mode ~api_key:None ~tokens)))

let run_device_code_login ~options ~version =
  match
    request_device_code ~issuer:options.issuer ~client_id:options.client_id
  with
  | Error e -> Error e
  | Ok device_code ->
      print_string
        (A.device_code_prompt ~version
           ~verification_url:device_code.A.verification_url
           ~code:device_code.A.user_code);
      flush stdout;
      complete_device_code_login ~options ~device_code

(* ---------- oauth_session surface (gateway/managed OAuth) ---- *)

(* oauth_session.rs: generic OAuth session for gateway providers:
   authorization/device/token endpoints from OAuthSessionConfig,
   credentials persisted via gateway_oauth storage. The flow
   mechanics reuse the PKCE/callback/device code above. *)
type oauth_session = {
  config : Codex_provider_info.oauth_session_config;
  mutable access_token : string option;
  mutable refresh_token : string option;
  mutable expires_at : float option;
}

let oauth_session_create config =
  { config; access_token = None; refresh_token = None; expires_at = None }

let oauth_session_authorize_url session ~redirect_uri ~pkce ~state =
  let params =
    [
      ("response_type", "code");
      ("client_id", session.config.client_id);
      ("redirect_uri", redirect_uri);
      ("code_challenge", pkce.A.code_challenge);
      ("code_challenge_method", "S256");
      ("state", state);
    ]
  in
  let params =
    if session.config.scopes = [] then params
    else params @ [ ("scope", String.concat " " session.config.scopes) ]
  in
  let params =
    match session.config.resource with
    | Some resource -> params @ [ ("resource", resource) ]
    | None -> params
  in
  session.config.authorization_url ^ "?" ^ U.encode_query params

(* STUB: oauth_session credential persistence (keyring-encrypted
   gateway_oauth.json / plaintext file store) and managed
   config-server OAuth session lifecycle.
   Upstream: login/src/oauth_session{,_storage,_login,_token,
   _callback,_request}.rs. Reason: storage format couples to the
   secrets crate (see Codex_keyring STUB); flow surface above is
   real. Registered in COVERAGE.md. *)

(* default_client.rs: auth HTTP client identity headers. *)
let default_auth_headers ~version ~originator_value =
  [
    ("originator", originator_value);
    ("user-agent", Printf.sprintf "codex_cli_rs/%s" version);
    ("version", version);
  ]
