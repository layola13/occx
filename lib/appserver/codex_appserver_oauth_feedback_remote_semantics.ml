(* Live execution-backend semantics (T8 continuation round 4):
   request builders, response/error classification, validation order
   and state machines for the backends that sit behind the already
   transcribed app-server surfaces.  Semantics only: nothing here
   opens a socket, dials OAuth, uploads feedback, or runs a login /
   dialogue flow (12h hard rule to 2026-12-24 07:36 CST).  The
   integrator supplies transport; this module decides exactly what
   upstream would send, accept, retry, and say.

   Upstream (openai/codex 52baeae, codex-rs/):
   - Oauth_login   login/src/{server,device_code_auth,token_data,
                   callback_params}.rs +
                   app-server/src/request_processors/
                   account_processor.rs (login dispatch)
   - Feedback      feedback/src/{lib,upload,report_upload}.rs +
                   app-server/src/request_processors/
                   feedback_processor.rs
   - Remote_control app-server/src/request_processors/
                   remote_control_processor.rs +
                   app-server-transport/src/transport/
                   remote_control/{enroll,server_api,auth}.rs
   - Plugin_catalog app-server/src/request_processors/plugins.rs
   - Realtime      app-server/src/request_processors/
                   turn_processor.rs thread_realtime handlers
   - Guardian      core/src/guardian/{decision,reviewer_config,
                   routing}.rs + turn_processor guardianReview
   - Zstd          app-server-remote-client/src/
                   websocket_compression.rs + rollout/src/
                   compression.rs
   - Sqlite        state/src/sqlite.rs (+ sqlite/{connection,
                   busy_retry,validation,nfs,private}.rs shapes)
   - Redact        secrets/src/sanitizer.rs (exact pattern table)
   - Schema        app-server-protocol/src/export.rs (emitter)
   - Thread_turn   app-server/src/request_processors/
                   {thread_processor,turn_processor}.rs handler
                   bodies (validation + sequencing + error maps)

   Reuse (iron rule, CONTRACT section 6): Codex_json (ococ
   lib/json.ml accessor shape), Codex_rpc error constructors,
   Codex_appserver_turn_metadata_mcp_remote_semantics SHA-256/PKCE/base64url (ococ has no codex PKCE;
   longtail transcribed it), Codex_protocol_surface +
   Codex_methods tables as schema-emitter input.  ococ
   lib/sqlite_store.ml (sqlite3 CLI child, no bindings) and
   lib/ai_core.ml (zstd CLI capture) carry opencode session /
   provider semantics, so only their process shape is mirrored in
   the Sqlite/Zstd command specs; ococ lib/oauth_exec.ml /
   auth_login.ml are opencode auth surfaces and are NOT reused
   (lion criterion: rewrite surface).  No dune dependency on the
   ococ main library. *)

module J = Codex_json
module R = Codex_rpc

(* ---------- shared helpers (no upstream counterpart) ---------- *)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i = i + ln <= lh && (String.sub hay i ln = needle || go (i + 1)) in
  ln = 0 || go 0

let lowercase = String.lowercase_ascii
let trim = String.trim

let split_on c s =
  let rec go start i acc =
    if i = String.length s then List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let is_digit c = c >= '0' && c <= '9'
let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_alnum c = is_alpha c || is_digit c
let is_word c = is_alnum c || c = '_'
let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r'

(* urlencoding::encode (login/src/server.rs obtain_api_key):
   unreserved [A-Za-z0-9-_.~] pass, everything else %XX uppercase. *)
let url_encode s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if is_alnum c || c = '-' || c = '_' || c = '.' || c = '~' then
        Buffer.add_char buf c
      else Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents buf

let form_encode pairs =
  String.concat "&"
    (List.map (fun (k, v) -> url_encode k ^ "=" ^ url_encode v) pairs)

let trim_end_slashes s =
  let rec go n = if n > 0 && s.[n - 1] = '/' then go (n - 1) else n in
  String.sub s 0 (go (String.length s))

(* HTTP status classes used across the backends below
   (http::StatusCode::is_success / is_client_error /
   is_server_error). *)
let status_is_success s = s >= 200 && s < 300
let status_is_client_error s = s >= 400 && s < 500
let status_is_server_error s = s >= 500 && s < 600

(* io::ErrorKind spellings the processors branch on. *)
type io_kind =
  | Not_found
  | Permission_denied
  | Invalid_input
  | Invalid_data
  | Interrupted
  | Would_block
  | Timed_out
  | Addr_in_use
  | Other

let io_kind_name = function
  | Not_found -> "NotFound"
  | Permission_denied -> "PermissionDenied"
  | Invalid_input -> "InvalidInput"
  | Invalid_data -> "InvalidData"
  | Interrupted -> "Interrupted"
  | Would_block -> "WouldBlock"
  | Timed_out -> "TimedOut"
  | Addr_in_use -> "AddrInUse"
  | Other -> "Other"

type http_request = {
  method_ : string;
  url : string;
  headers : (string * string) list;
  body : string;
  timeout_secs : float option;
}

(* ============================================================ *)
(* Oauth_login: login/src/server.rs + device_code_auth.rs +     *)
(* token_data.rs.  Exchange classification and wording verbatim; *)
(* the POST itself is the integrator's transport.               *)
(* ============================================================ *)

module Oauth_login = struct
  (* server.rs constants *)
  let default_issuer = "https://auth.openai.com"
  let default_port = 1455
  let fallback_port = 1457
  let authorize_scope =
    "openid profile email offline_access api.connectors.read \
     api.connectors.invoke"

  let redirect_uri port =
    Printf.sprintf "http://127.0.0.1:%d/auth/callback" port

  let token_endpoint issuer = trim_end_slashes issuer ^ "/oauth/token"
  let authorize_endpoint issuer = issuer ^ "/oauth/authorize"

  (* build_authorize_url: extra_parameters order is verbatim --
     id_token_add_organizations, codex_cli_simplified_flow,
     originator, then allowed_workspace_id (forced ids joined ","),
     then workspace-login current_workspace_id / login_hint /
     connection.  AuthorizationRequest parameter order:
     response_type, client_id, redirect_uri, scope, code_challenge,
     code_challenge_method, state, then extras. *)
  let build_authorize_url ~issuer ~client_id ~redirect_uri ~pkce_challenge
      ~state ~originator ~forced_workspace_ids ~workspace_id ~login_hint
      ~connection =
    let extras =
      [ ("id_token_add_organizations", "true");
        ("codex_cli_simplified_flow", "true");
        ("originator", originator) ]
      @ (match forced_workspace_ids with
         | Some ids -> [ ("allowed_workspace_id", String.concat "," ids) ]
         | None -> [])
      @ (match workspace_id with
         | Some id -> [ ("current_workspace_id", id) ]
         | None -> [])
      @ (match login_hint with
         | Some email -> [ ("login_hint", email) ]
         | None -> [])
      @ (match connection with
         | Some c -> [ ("connection", c) ]
         | None -> [])
    in
    let params =
      [ ("response_type", "code"); ("client_id", client_id);
        ("redirect_uri", redirect_uri); ("scope", authorize_scope);
        ("code_challenge", pkce_challenge);
        ("code_challenge_method", "S256"); ("state", state) ]
      @ extras
    in
    authorize_endpoint issuer ^ "?" ^ form_encode params

  (* run_login_server: prompt=select_account is appended to the
     authorize URL for the browser flow. *)
  let with_select_account_prompt url = url ^ "&prompt=select_account"

  (* callback_params.rs *)
  let life_sciences_state_suffix = ".onboarding_entrypoint=life_sciences"
  type onboarding_entrypoint = Life_sciences

  (* CallbackParameters::validate order: state mismatch first,
     then provider error, then missing code.  The life-sciences
     suffix is stripped (and recorded) before validation when the
     remainder equals the expected state exactly. *)
  type callback_params = {
    code : string option;
    state : string option;
    error : string option;
    error_description : string option;
  }

  type callback_error =
    | State_mismatch
    | Provider of { code : string; description : string option }
    | Missing_code

  let normalize_callback_state ~expected params =
    match params.state with
    | Some st
      when ends_with life_sciences_state_suffix st
           && String.sub st 0
                (String.length st - String.length life_sciences_state_suffix)
              = expected ->
        ( { params with state = Some expected }, Some Life_sciences )
    | _ -> (params, None)

  let validate_callback ~expected params =
    let params, onboarding = normalize_callback_state ~expected params in
    match params.state with
    | Some st when st = expected -> (
        match params.error with
        | Some code when code <> "" ->
            Error (Provider { code; description = params.error_description })
        | _ -> (
            match params.code with
            | Some code when code <> "" -> Ok (code, onboarding)
            | _ -> Error Missing_code))
    | _ -> Error State_mismatch

  (* process_request routing table (/auth/callback, /success,
     /cancel, everything else 404 "Not Found"; unparsable URL 400
     "Bad Request"; state mismatch 400 "State mismatch";
     /success before callback completion in add-account flow 409
     "Sign-in has not completed"; /cancel body "Login cancelled"
     with Interrupted). *)
  type callback_route =
    | Route_callback
    | Route_success of { streamlined : bool }
    | Route_success_too_early
    | Route_cancel
    | Route_not_found
    | Route_bad_request

  let route_callback_request ~path ~query ~add_account_login
      ~callback_completed =
    match path with
    | "/auth/callback" -> Route_callback
    | "/success" when add_account_login && not callback_completed ->
        Route_success_too_early
    | "/success" ->
        Route_success
          { streamlined = contains_sub query "codex_streamlined_login=true" }
    | "/cancel" -> Route_cancel
    | _ -> Route_not_found

  let route_status_body = function
    | Route_bad_request -> (400, "Bad Request")
    | Route_not_found -> (404, "Not Found")
    | Route_success_too_early -> (409, "Sign-in has not completed")
    | Route_cancel -> (200, "Login cancelled")
    | Route_callback | Route_success _ -> (200, "")

  (* is_missing_codex_entitlement_error +
     oauth_callback_error_message, verbatim. *)
  let is_missing_codex_entitlement_error code description =
    code = "access_denied"
    && (match description with
        | Some d -> contains_sub (lowercase d) "missing_codex_entitlement"
        | None -> false)

  let oauth_callback_error_message code description =
    if is_missing_codex_entitlement_error code description then
      "Codex is not enabled for your workspace. Contact your workspace \
       administrator to request access to Codex."
    else
      match description with
      | Some d when trim d <> "" -> "Sign-in failed: " ^ d
      | _ -> "Sign-in failed: " ^ code

  (* render_login_error_page field selection (template itself is
     assets/error.html, integrator-owned). *)
  type error_page_fields = {
    title : string;
    message : string;
    code : string;
    description : string;
    help : string;
  }

  let html_escape s =
    let buf = Buffer.create (String.length s) in
    String.iter
      (fun c ->
        match c with
        | '&' -> Buffer.add_string buf "&amp;"
        | '<' -> Buffer.add_string buf "&lt;"
        | '>' -> Buffer.add_string buf "&gt;"
        | '"' -> Buffer.add_string buf "&quot;"
        | '\'' -> Buffer.add_string buf "&#39;"
        | c -> Buffer.add_char buf c)
      s;
    Buffer.contents buf

  let error_page_fields ~message ~error_code ~error_description =
    let code = Option.value error_code ~default:"unknown_error" in
    let fields =
      if is_missing_codex_entitlement_error code error_description then
        { title = "You do not have access to Codex";
          message =
            "This account is not currently authorized to use Codex in \
             this workspace.";
          code;
          description =
            "Contact your workspace administrator to request access to \
             Codex.";
          help =
            "Contact your workspace administrator to get access to \
             Codex, then return to Codex and try again." }
      else
        { title = "Sign-in could not be completed";
          message;
          code;
          description = Option.value error_description ~default:message;
          help =
            "Return to Codex to retry, switch accounts, or contact your \
             workspace admin if access is restricted." }
    in
    { title = html_escape fields.title;
      message = html_escape fields.message;
      code = html_escape fields.code;
      description = html_escape fields.description;
      help = html_escape fields.help }

  (* Terminal callback failures: (message, io kind, error code)
     triples from process_request, verbatim. *)
  type login_failure = {
    message : string;
    kind : io_kind;
    error_code : string option;
    error_description : string option;
  }

  let failure_missing_code =
    { message = "Missing authorization code. Sign-in could not be completed.";
      kind = Invalid_data;
      error_code = Some "missing_authorization_code";
      error_description = None }

  let failure_provider code description =
    { message = oauth_callback_error_message code description;
      kind = Permission_denied;
      error_code = Some code;
      error_description = description }

  let failure_workspace_restriction message =
    { message;
      kind = Permission_denied;
      error_code = Some "workspace_restriction";
      error_description = None }

  let failure_persist err =
    { message = "Sign-in completed but credentials could not be saved locally.";
      kind = Other;
      error_code = Some "persist_failed";
      error_description = Some err }

  let failure_redirect =
    { message = "Sign-in completed but redirecting back to Codex failed.";
      kind = Other;
      error_code = Some "redirect_failed";
      error_description = None }

  let failure_token_exchange err =
    { message = "Token exchange failed: " ^ err;
      kind = Other;
      error_code = Some "token_exchange_failed";
      error_description = None }

  (* exchange_code_for_tokens request: form-encoded authorization
     code grant (TokenEncoding::Form, ErrorBodyLimit::Unlimited,
     no timeout; connect timeout 10s only when system-proxy
     fallback is allowed, so a consumed one-time code is never
     re-POSTed after a response timeout). *)
  let exchange_request ~issuer ~client_id ~redirect_uri ~code_verifier ~code
      ~allows_proxy_fallback =
    { method_ = "POST";
      url = token_endpoint issuer;
      headers = [ ("Content-Type", "application/x-www-form-urlencoded") ];
      body =
        form_encode
          [ ("grant_type", "authorization_code"); ("client_id", client_id);
            ("code", code); ("redirect_uri", redirect_uri);
            ("code_verifier", code_verifier) ];
      timeout_secs = (if allows_proxy_fallback then Some 10.0 else None) }

  (* OAuthError classification: Rejected (non-success status, body
     preserved for user surfaces; a body-read error wins over the
     status text), Transport, InvalidResponse (success status but
     undecodable / missing token fields). *)
  type exchange_outcome =
    | Exchange_ok of { has_id_token : bool; has_access : bool;
                       has_refresh : bool }
    | Exchange_rejected of { status : int; body : string;
                             body_read_error : string option }
    | Exchange_transport of { is_connect : bool; is_timeout : bool;
                              is_request : bool; message : string }
    | Exchange_invalid_response of string

  let classify_exchange_response ~status ~body =
    if not (status_is_success status) then
      Exchange_rejected { status; body; body_read_error = None }
    else
      match J.parse body with
      | Error e -> Exchange_invalid_response e.J.message
      | Ok json -> (
          match
            ( J.string_field "id_token" json,
              J.string_field "access_token" json,
              J.string_field "refresh_token" json )
          with
          | Some _, Some _, Some _ ->
              Exchange_ok
                { has_id_token = true; has_access = true; has_refresh = true }
          | _ ->
              Exchange_invalid_response
                "token response missing required token fields")

  (* The single retry: transport connect failure + fallback
     allowed + no redirect observed (a redirect means the POST
     reached the server and may have consumed the code). *)
  let should_retry_with_system_proxy ~allows_fallback ~redirect_observed
      outcome =
    match outcome with
    | Exchange_transport { is_connect = true; _ } ->
        allows_fallback && not redirect_observed
    | _ -> false

  let exchange_error_message = function
    | Exchange_ok _ -> None
    | Exchange_rejected { body_read_error = Some e; _ } -> Some e
    | Exchange_rejected { status; body; _ } ->
        Some
          (if trim body = "" then
             Printf.sprintf "token exchange failed with status %d" status
           else body)
    | Exchange_transport { message; _ } -> Some message
    | Exchange_invalid_response message -> Some message

  (* obtain_api_key: token-exchange grant, verbatim body shape;
     failure is non-fatal upstream (.ok() at the call site). *)
  let obtain_api_key_request ~issuer ~client_id ~id_token =
    { method_ = "POST";
      url = token_endpoint issuer;
      headers = [ ("Content-Type", "application/x-www-form-urlencoded") ];
      body =
        form_encode
          [ ("grant_type", "urn:ietf:params:oauth:grant-type:token-exchange");
            ("client_id", client_id);
            ("requested_token", "openai-api-key");
            ("subject_token", id_token);
            ("subject_token_type", "urn:ietf:params:oauth:token-type:id_token") ];
      timeout_secs = None }

  let classify_api_key_response ~status ~body =
    if not (status_is_success status) then
      Error (Printf.sprintf "api key exchange failed with status %d" status)
    else
      match J.parse body with
      | Ok json -> (
          match J.string_field "access_token" json with
          | Some key -> Ok key
          | None -> Error "api key exchange response missing access_token")
      | Error e -> Error e.J.message

  (* ensure_workspace_allowed / ensure_workspace_account_allowed,
     verbatim (note upstream "an chatgpt_account_id"). *)
  let ensure_workspace_account_allowed expected actual =
    match expected with
    | None -> Ok ()
    | Some ids ->
        if List.mem actual ids then Ok ()
        else
          Error
            (Printf.sprintf "Login is restricted to workspace id(s) %s."
               (String.concat ", " ids))

  let ensure_workspace_allowed expected account_id_claim =
    match expected with
    | None -> Ok ()
    | Some _ -> (
        match account_id_claim with
        | None ->
            Error
              "Login is restricted to a specific workspace, but the \
               token did not include an chatgpt_account_id claim."
        | Some actual -> ensure_workspace_account_allowed expected actual)

  (* persist_tokens_async add-account gate, verbatim order:
     missing workspace, then fedramp / user-id mismatch /
     account mismatch. *)
  let add_account_gate ~id_account ~id_user ~id_fedramp ~access_account
      ~access_user =
    match id_account with
    | None -> Error (Other, "Missing workspace in the new login")
    | Some workspace ->
        if
          id_fedramp || id_user = None || id_user <> access_user
          || access_account <> Some workspace
        then
          Error
            (Permission_denied, "This login cannot be added to the saved accounts")
        else Ok workspace

  let persist_task_failed err = Printf.sprintf "persist task failed: %s" err
  let login_server_thread_panicked err =
    Printf.sprintf "login server thread panicked: %s" err

  (* bind_server state machine: AddrInUse -> cancel previous
     server once (preferred port only), sleep 200ms, 10 attempts,
     then fall back 1455 -> 1457 once (attempts reset), else
     AddrInUse "Port {addr} is already in use".  Non-AddrInUse
     errors abort immediately. *)
  type bind_state = {
    port : int;
    attempts : int;
    cancel_attempted : bool;
    using_fallback : bool;
  }

  type bind_action =
    | Bind_retry of bind_state * string list
    | Bind_fallback of bind_state
    | Bind_fail of io_kind * string

  let bind_initial port =
    { port; attempts = 0; cancel_attempted = false; using_fallback = false }

  let bind_max_attempts = 10
  let bind_retry_delay_ms = 200

  let bind_on_error state kind =
    if kind <> Addr_in_use then Bind_fail (Other, io_kind_name kind)
    else
      let attempts = state.attempts + 1 in
      let actions, cancel_attempted =
        if (not state.cancel_attempted) && not state.using_fallback then
          ([ "send_cancel_request"; "sleep_200ms" ], true)
        else ([ "sleep_200ms" ], state.cancel_attempted)
      in
      if attempts >= bind_max_attempts then
        if state.port = default_port && not state.using_fallback then
          Bind_fallback
            { port = fallback_port; attempts = 0; cancel_attempted;
              using_fallback = true }
        else
          Bind_fail
            ( Addr_in_use,
              Printf.sprintf "Port 127.0.0.1:%d is already in use" state.port )
      else Bind_retry ({ state with attempts; cancel_attempted }, actions)

  (* send_cancel_request wire bytes, verbatim. *)
  let cancel_request_bytes port =
    Printf.sprintf
      "GET /cancel HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nConnection: \
       close\r\n\r\n"
      port

  let cancel_timeout_secs = 2.0

  (* send_response_with_disconnect: manual HTTP/1.1 response,
     Connection header filtered then "Connection: close" appended,
     Content-Length appended last. *)
  let manual_response ~status ~reason ~headers ~body =
    let headers =
      List.filter
        (fun (k, _) -> lowercase k <> "connection")
        headers
      @ [ ("Connection", "close");
          ("Content-Length", string_of_int (String.length body)) ]
    in
    Printf.sprintf "HTTP/1.1 %d %s\r\n%s\r\n%s" status reason
      (String.concat ""
         (List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") headers))
      body

  (* ---- device_code_auth.rs ---- *)

  let device_usercode_url base = base ^ "/deviceauth/usercode"
  let device_token_url base = base ^ "/deviceauth/token"
  let device_verification_url base = base ^ "/codex/device"
  let device_max_wait_secs = 15 * 60

  let device_usercode_request ~base ~client_id =
    { method_ = "POST";
      url = device_usercode_url base;
      headers = [ ("Content-Type", "application/json") ];
      body = J.to_string (J.obj [ ("client_id", J.str client_id) ]);
      timeout_secs = None }

  (* UserCodeResp: user_code accepts aliases user_code/usercode;
     interval is a string parsed as u64 after trim. *)
  let parse_device_usercode body =
    match J.parse body with
    | Error e -> Error e.J.message
    | Ok json -> (
        let user_code =
          match J.string_field "user_code" json with
          | Some _ as v -> v
          | None -> J.string_field "usercode" json
        in
        match (J.string_field "device_auth_id" json, user_code) with
        | Some device_auth_id, Some user_code ->
            let interval =
              match J.find "interval" json with
              | Some (J.String s) -> (
                  try Ok (int_of_string (trim s))
                  with _ -> Error ("invalid interval: " ^ s))
              | Some (J.Number n) -> (
                  try Ok (int_of_string n) with _ -> Error "invalid interval")
              | _ -> Ok 0
            in
            Result.map
              (fun interval -> (device_auth_id, user_code, interval))
              interval
        | _ -> Error "device code response missing device_auth_id/user_code")

  let classify_device_usercode_status status =
    if status_is_success status then Ok ()
    else if status = 404 then
      Error
        ( Not_found,
          "device code login is not enabled for this Codex server. Use \
           the browser login or verify the server URL." )
    else
      Error
        (Other, Printf.sprintf "device code request failed with status %d" status)

  let device_poll_request ~base ~device_auth_id ~user_code =
    { method_ = "POST";
      url = device_token_url base;
      headers = [ ("Content-Type", "application/json") ];
      body =
        J.to_string
          (J.obj
             [ ("device_auth_id", J.str device_auth_id);
               ("user_code", J.str user_code) ]);
      timeout_secs = None }

  (* poll_for_token: success -> CodeSuccessResp; 403/404 -> keep
     polling every interval (clamped to remaining wait) until the
     15-minute deadline, then "device auth timed out after 15
     minutes"; anything else fails immediately. *)
  type device_poll =
    | Device_poll_success
    | Device_poll_wait of float
    | Device_poll_timeout
    | Device_poll_failed of string

  let classify_device_poll ~status ~elapsed_secs ~interval_secs =
    if status_is_success status then Device_poll_success
    else if status = 403 || status = 404 then
      if elapsed_secs >= float_of_int device_max_wait_secs then
        Device_poll_timeout
      else
        Device_poll_wait
          (min (float_of_int interval_secs)
             (float_of_int device_max_wait_secs -. elapsed_secs))
    else
      Device_poll_failed
        (Printf.sprintf "device auth failed with status %d" status)

  let device_timeout_message = "device auth timed out after 15 minutes"

  (* ---- token_data.rs claims ---- *)

  (* decode_jwt_payload: middle segment, base64url, no signature
     verification (claims are display/gating only upstream). *)
  let base64url_decode s =
    let value c =
      if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
      else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 26
      else if is_digit c then Char.code c - Char.code '0' + 52
      else if c = '-' then 62
      else if c = '_' then 63
      else -1
    in
    let buf = Buffer.create (String.length s * 3 / 4 + 3) in
    let acc = ref 0 and bits = ref 0 and ok = ref true in
    String.iter
      (fun c ->
        if c = '=' then ()
        else
          let v = value c in
          if v < 0 then ok := false
          else begin
            acc := (!acc lsl 6) lor v;
            bits := !bits + 6;
            if !bits >= 8 then begin
              bits := !bits - 8;
              Buffer.add_char buf (Char.chr ((!acc lsr !bits) land 0xff))
            end
          end)
      s;
    if !ok then Some (Buffer.contents buf) else None

  let jwt_payload jwt =
    match split_on '.' jwt with
    | [ _; payload; _ ] -> (
        match base64url_decode payload with
        | Some text -> (
            match J.parse text with Ok json -> Some json | Error _ -> None)
        | None -> None)
    | _ -> None

  type id_token_info = {
    email : string option;
    plan_type_raw : string option;
    chatgpt_user_id : string option;
    chatgpt_account_id : string option;
    chatgpt_account_is_fedramp : bool;
  }

  (* IdClaims: profile/auth claim namespaces verbatim. *)
  let profile_claims_key = "https://api.openai.com/profile"
  let auth_claims_key = "https://api.openai.com/auth"

  let parse_id_token_info jwt =
    match jwt_payload jwt with
    | None -> Error "failed to decode JWT payload"
    | Some claims ->
        let profile =
          Option.value (J.find profile_claims_key claims) ~default:J.Null
        in
        let auth =
          Option.value (J.find auth_claims_key claims) ~default:J.Null
        in
        Ok
          { email =
              (match J.string_field "email" profile with
               | Some _ as v -> v
               | None -> J.string_field "email" claims);
            plan_type_raw = J.string_field "chatgpt_plan_type" auth;
            chatgpt_user_id = J.string_field "chatgpt_user_id" auth;
            chatgpt_account_id = J.string_field "chatgpt_account_id" auth;
            chatgpt_account_is_fedramp =
              Option.value (J.bool_field "chatgpt_account_is_fedramp" auth)
                ~default:false }

  (* is_workspace_account: plan types that are not personal. *)
  let is_workspace_plan = function
    | Some ("team" | "business" | "enterprise" | "edu" | "education") -> true
    | _ -> false

  let parse_jwt_expiration jwt =
    match jwt_payload jwt with
    | Some claims -> (
        match J.find "exp" claims with
        | Some (J.Number n) -> (
            try Some (float_of_string n) with _ -> None)
        | _ -> None)
    | None -> None

  (* account/login/start dispatch order (account_processor.rs):
     method shape validation, then per-kind gating; chatgpt and
     chatgptDeviceCode register an ActiveLogin so cancel resolves
     canceled/notFound.  Kinds verbatim. *)
  type login_kind =
    | Login_api_key
    | Login_chatgpt
    | Login_chatgpt_device_code
    | Login_chatgpt_auth_tokens
    | Login_amazon_bedrock
    | Login_amazon_bedrock_access_keys

  let login_kind_wire = function
    | Login_api_key -> "apiKey"
    | Login_chatgpt -> "chatgpt"
    | Login_chatgpt_device_code -> "chatgptDeviceCode"
    | Login_chatgpt_auth_tokens -> "chatgptAuthTokens"
    | Login_amazon_bedrock -> "amazonBedrock"
    | Login_amazon_bedrock_access_keys -> "amazonBedrockAccessKeys"

  let login_kind_of_wire = function
    | "apiKey" -> Some Login_api_key
    | "chatgpt" -> Some Login_chatgpt
    | "chatgptDeviceCode" -> Some Login_chatgpt_device_code
    | "chatgptAuthTokens" -> Some Login_chatgpt_auth_tokens
    | "amazonBedrock" -> Some Login_amazon_bedrock
    | "amazonBedrockAccessKeys" -> Some Login_amazon_bedrock_access_keys
    | _ -> None

  let login_is_interactive = function
    | Login_chatgpt | Login_chatgpt_device_code -> true
    | _ -> false
end

(* ============================================================ *)
(* Feedback: feedback/src/{lib,upload,report_upload}.rs +       *)
(* feedback_processor.rs.  Envelope/retry/classification only;   *)
(* the Sentry DSN value is not copied (credential hygiene) --   *)
(* integrator injects it, "invalid DSN: {error}" wording kept.  *)
(* ============================================================ *)

module Feedback = struct
  (* lib.rs constants, verbatim *)
  let doctor_report_attachment_filename = "codex-doctor-report.json"
  let codex_apps_tools_cache_attachment_filename = "codex-apps-tools-cache.json"
  let codex_app_directory_cache_attachment_filename =
    "codex-app-directory-cache.json"

  let guardian_message_board_attachment_filename = "guardian-message-board.json"
  let windows_sandbox_log_attachment_filename = "windows-sandbox.log"
  let rollout_content_type = "application/jsonl"
  let rollout_image_omissions_filename = "omitted-rollout-images.txt"
  let default_max_bytes = 4 * 1024 * 1024
  let upload_timeout_secs = 300.0
  let report_part_upload_timeout_secs = 300.0
  let max_attachment_bytes = 64 * 1024 * 1024
  let max_attachments_bytes = 126 * 1024 * 1024
  let max_decoded_upload_bytes = 200 * 1024 * 1024
  let max_event_bytes = 1024 * 1024
  let feedback_tags_target = "feedback_tags"
  let max_feedback_tags = 512
  let default_rate_limit_secs = 60.0
  let max_concurrent_uploads = 3

  (* feedback_processor.rs gates, verbatim + order: disabled
     config first (upload), absolute savePath first (save), then
     the 3-permit semaphore overload -32001, then thread-id parse. *)
  let disabled_error = "sending feedback is disabled by configuration"
  let save_path_not_absolute_error =
    "feedback savePath must be an absolute host path"

  let overload_message =
    "Three feedback uploads are already in progress; try again after one \
     finishes"

  let upload_gate ~feedback_enabled ~in_flight =
    if not feedback_enabled then Error (R.invalid_request disabled_error)
    else if in_flight >= max_concurrent_uploads then
      Error
        { R.code = R.overloaded_error_code; message = overload_message;
          data = None }
    else Ok ()

  let save_gate ~save_path ~in_flight =
    if not (starts_with "/" save_path) then
      Error (R.invalid_request save_path_not_absolute_error)
    else if in_flight >= max_concurrent_uploads then
      Error
        { R.code = R.overloaded_error_code; message = overload_message;
          data = None }
    else Ok ()

  let invalid_thread_id_error err = "invalid thread id: " ^ err

  let operation_failed_error ~operation err =
    Printf.sprintf "failed to %s feedback: %s" operation err

  (* display_classification + feedback_event level/title rules *)
  let display_classification = function
    | "bug" -> "Bug"
    | "bad_result" -> "Bad result"
    | "safety_check" -> "Safety check"
    | "good_result" -> "Good result"
    | other -> other

  let event_level classification =
    match classification with
    | "bug" | "bad_result" | "safety_check" -> "error"
    | _ -> "info"

  let event_title ~classification ~thread_id ~custom_title =
    match custom_title with
    | Some title when trim title <> "" -> (trim title, true)
    | _ ->
        ( Printf.sprintf "[%s]: Codex session %s"
            (display_classification classification) thread_id,
          false )

  (* upload_tags: base tags, reason preview capped at 200 chars
     with CR/LF flattened (full reason stays in the exception
     body), reserved keys cannot be overridden by client tags. *)
  let reason_tag_preview reason =
    let buf = Buffer.create 200 in
    let count = ref 0 in
    String.iter
      (fun c ->
        if !count < 200 then begin
          Buffer.add_char buf (if c = '\r' || c = '\n' then ' ' else c);
          incr count
        end)
      reason;
    Buffer.contents buf

  let reserved_tag_keys =
    [ "thread_id"; "classification"; "cli_version"; "session_source";
      "reason" ]

  let merge_upload_tags ~base ~client =
    let kept =
      List.filter (fun (k, _) -> not (List.mem k reserved_tag_keys)) client
    in
    let merged = base @ kept in
    if List.length merged <= max_feedback_tags then merged
    else List.filteri (fun i _ -> i < max_feedback_tags) merged

  (* prepare_report_event: auth tags from an earlier account are
     dropped unless this report's caller supplied them. *)
  let retain_report_auth_tags ~caller_tags tags =
    List.filter
      (fun (k, _) ->
        (k <> "account_id" && k <> "chatgpt_user_id")
        || List.mem_assoc k caller_tags)
      tags

  let invalid_report_id_error = "invalid feedback report ID"
  let invalid_feedback_dsn_error = "invalid feedback DSN"
  let invalid_dsn_error err = "invalid DSN: " ^ err

  (* Envelope wire shape (sentry Envelope::to_writer): header JSON
     line, then per item an item-header JSON line + payload.
     encode_envelope gzips (Compression::fast) and falls back to
     raw when gzip does not shrink; envelope_request adds
     Content-Encoding: gzip iff the body starts with 1f 8b. *)
  let envelope_header_line ~event_id =
    J.to_string (J.obj [ ("event_id", J.str event_id) ])

  let envelope_item_header_line ~item_type ~length ~filename ~content_type =
    let fields =
      [ ("type", J.str item_type); ("length", J.int length) ]
      @ (match filename with
         | Some f -> [ ("filename", J.str f) ]
         | None -> [])
      @ (match content_type with
         | Some c -> [ ("content_type", J.str c) ]
         | None -> [])
    in
    J.to_string (J.obj fields)

  let encode_envelope_decision ~decoded_bytes ~gzipped_bytes =
    if gzipped_bytes >= decoded_bytes then `Raw else `Gzip

  let body_is_gzip body =
    String.length body >= 2 && body.[0] = '\x1f' && body.[1] = '\x8b'

  let envelope_request ~envelope_url ~sentry_auth ~body ~timeout_secs =
    { method_ = "POST";
      url = envelope_url;
      headers =
        [ ("X-Sentry-Auth", sentry_auth) ]
        @ (if body_is_gzip body then [ ("Content-Encoding", "gzip") ]
           else []);
      body;
      timeout_secs = Some timeout_secs }

  (* Size gates, verbatim wording. *)
  let check_event_size decoded =
    if decoded <= max_event_bytes then Ok ()
    else Error "feedback event exceeds the size limit"

  let check_attachment_size len =
    if len <= max_decoded_upload_bytes then Ok ()
    else Error "feedback attachment exceeds the size limit"

  let check_attachment_envelope_size decoded =
    if decoded <= max_decoded_upload_bytes then Ok ()
    else Error "feedback attachment envelope exceeds the size limit"

  let check_prepared_envelope_size ~max_decoded decoded =
    if decoded <= max_decoded then Ok ()
    else Error "feedback envelope exceeds the size limit"

  let serialize_event_error = "failed to serialize feedback event"
  let serialize_envelope_error = "failed to serialize feedback envelope"
  let deadline_exceeded_error = "feedback upload deadline exceeded"
  let upload_context_error = "failed to upload feedback to Sentry"

  let rejected_upload_error status =
    Printf.sprintf "Sentry rejected feedback upload with HTTP status %d" status

  let rejected_attachment_error = "Sentry rejected attachment"

  let partial_failure_error =
    "feedback report was accepted, but some attachments failed to upload"

  (* parse_retry_after: u64 seconds, else HTTP-date delta clamped
     at zero; unparsable is None (callers decide the fallback --
     never permission to send immediately). *)
  let parse_retry_after value =
    let v = trim value in
    if v <> "" && String.for_all is_digit v then
      try Some (float_of_string v) with _ -> None
    else None

  (* sentry_rate_limit_delay: X-Sentry-Rate-Limits quotas
     "seconds:categories;..."; empty categories match all, else
     only error/attachment categories count; unparsable seconds
     default to 60s; result is the max over matching quotas,
     seconds rounded up. *)
  let sentry_rate_limit_delay header_values =
    let best = ref None in
    List.iter
      (fun value ->
        List.iter
          (fun quota ->
            match split_on ':' (trim quota) with
            | seconds :: categories :: _ ->
                let cats = split_on ';' categories in
                if
                  categories = ""
                  || List.exists (fun c -> c = "error" || c = "attachment") cats
                then begin
                  let delay =
                    try ceil (float_of_string (trim seconds))
                    with _ -> default_rate_limit_secs
                  in
                  best :=
                    Some
                      (match !best with
                       | None -> delay
                       | Some b -> max b delay)
                end
            | _ -> ())
          (split_on ',' value))
      header_values;
    !best

  type envelope_kind = Event | Attachment

  (* send_envelope decision core.  Inputs are one attempt's
     outcome; output is the upstream control flow: rate-limited
     short-circuit (even on success), retryable classification,
     event envelopes never retry, attachment retries at most
     twice (250ms then 500ms, raised to Retry-After), 429 without
     Retry-After or with retries exhausted marks rate_limited,
     a delay reaching the deadline marks rate_limited and stops. *)
  type send_outcome =
    | Send_response of { status : int; retry_after : string option;
                         sentry_rate_limit : float option }
    | Send_transport of { is_timeout : bool; is_connect : bool;
                          is_request : bool; is_body : bool;
                          has_failure_class : bool }

  type send_decision =
    | Send_done of { rate_limited : bool }
    | Send_retry of { delay_secs : float }
    | Send_deadline_exceeded

  let retry_delays_ms = [ 250; 500 ]

  let send_decision ~kind ~retries_used ~deadline_remaining_secs outcome =
    if deadline_remaining_secs <= 0.0 then Send_deadline_exceeded
    else
      let rate_limit_signal =
        match outcome with
        | Send_response { status; retry_after; sentry_rate_limit } ->
            (match sentry_rate_limit with
             | Some d when d > 0.0 -> true
             | _ ->
                 status_is_success status
                 &&
                 match retry_after with
                 | None -> false
                 | Some v -> (
                     match parse_retry_after v with
                     | None -> true
                     | Some d -> d > 0.0))
        | Send_transport _ -> false
      in
      if rate_limit_signal then Send_done { rate_limited = true }
      else
        let retryable =
          match outcome with
          | Send_response { status; _ } ->
              status = 408 || status = 429 || status_is_server_error status
          | Send_transport t ->
              t.is_timeout
              || ((not t.has_failure_class)
                  && (t.is_connect || t.is_request || t.is_body))
        in
        if kind = Event || not retryable then
          Send_done { rate_limited = false }
        else
          let retry_delay =
            List.nth_opt retry_delays_ms retries_used
            |> Option.map (fun ms -> float_of_int ms /. 1000.0)
          in
          match outcome with
          | Send_response { status = 429; retry_after; _ }
            when retry_delay = None || retry_after = None ->
              Send_done { rate_limited = true }
          | _ -> (
              match retry_delay with
              | None -> Send_done { rate_limited = false }
              | Some base ->
                  let retry_after_secs =
                    match outcome with
                    | Send_response { retry_after = Some v; _ } ->
                        Some
                          (Option.value (parse_retry_after v)
                             ~default:deadline_remaining_secs)
                    | _ -> None
                  in
                  let delay =
                    max base (Option.value retry_after_secs ~default:0.0)
                  in
                  if delay >= deadline_remaining_secs then
                    Send_done { rate_limited = true }
                  else Send_retry { delay_secs = delay })

  (* report_upload.rs FeedbackDelivery classification: one
     attempt, no retries; Retry-After max over all headers
     (unparsable -> 60s), raised by Sentry quota delay; bare 429
     defaults to 60s; transport failure is Unconfirmed (upstream
     may still have accepted). *)
  type delivery =
    | Accepted of float option
    | Rejected of { status : int; retry_after : float option }
    | Unconfirmed

  let classify_delivery ~status ~retry_after_values ~sentry_rate_limit =
    match status with
    | None -> Unconfirmed
    | Some status ->
        let from_headers =
          List.fold_left
            (fun acc v ->
              let d =
                Option.value (parse_retry_after v)
                  ~default:default_rate_limit_secs
              in
              Some (match acc with None -> d | Some a -> max a d))
            None retry_after_values
        in
        let retry_after =
          match (from_headers, sentry_rate_limit) with
          | Some a, Some b -> Some (max a b)
          | (Some _ as v), None -> v
          | None, v -> v
        in
        let retry_after =
          if status = 429 && retry_after = None then
            Some default_rate_limit_secs
          else retry_after
        in
        if status_is_success status then Accepted retry_after
        else Rejected { status; retry_after }

  (* upload_feedback_with_dsn sequencing: event first (accepted
     callback fires before attachments), attachments one envelope
     each, failures accumulate but later attachments still try,
     rate-limit/deadline skips the rest, final partial-failure
     error.  Transport errors are scrubbed to class flags because
     error strings can contain credential-bearing URLs. *)
  let transport_scrubbed_error ~failure_class ~is_timeout ~is_connect
      ~is_request ~is_body =
    Printf.sprintf
      "feedback transport failed: class=%s, timeout=%b, connect=%b, \
       request=%b, body=%b"
      failure_class is_timeout is_connect is_request is_body

  type upload_step =
    | Upload_event
    | On_accepted
    | Upload_attachment of int
    | Skip_remaining_attachments of string
    | Upload_done
    | Upload_partial_failure

  let upload_plan ~attachment_count ~event_accepted ~rate_limited
      ~deadline_reached ~attachment_results =
    if not event_accepted then [ Upload_event ]
    else
      let rec go i acc =
        if i >= attachment_count then List.rev acc
        else if rate_limited then
          List.rev (Skip_remaining_attachments "rate limit" :: acc)
        else if deadline_reached then
          List.rev (Skip_remaining_attachments "upload deadline" :: acc)
        else go (i + 1) (Upload_attachment i :: acc)
      in
      let steps = Upload_event :: On_accepted :: go 0 [] in
      let any_failed = List.exists (fun ok -> not ok) attachment_results in
      let skipped =
        List.exists
          (function Skip_remaining_attachments _ -> true | _ -> false)
          steps
      in
      steps
      @ [ if any_failed || skipped then Upload_partial_failure else Upload_done ]

  (* Ring buffer snapshot bound (CodexFeedback::with_capacity). *)
  let ring_snapshot_len ~capacity ~written = min capacity written
end

(* ============================================================ *)
(* Remote_control: remote_control_processor.rs error mapping +  *)
(* transport/remote_control/{enroll,server_api,auth}.rs         *)
(* backend semantics.  Dial/enroll POSTs are integrator         *)
(* transport; decisions and wording verbatim.                   *)
(* ============================================================ *)

module Remote_control = struct
  let unavailable_message = "remote control is unavailable for this app-server"
  let pairing_timeout_secs = 30.0
  let enroll_timeout_secs = 30.0
  let response_body_max_bytes = 4096
  let server_token_refresh_skew_secs = 5 * 60
  let retry_after_jitter_max_millis = 30_000
  let server_token_refresh_backoff_min_secs = 24
  let server_token_refresh_backoff_max_secs = 36
  let installation_id_header = "x-codex-installation-id"

  (* processor error maps: kind -> invalid_request vs internal *)
  let map_update_error kind message =
    match kind with
    | Not_found | Permission_denied -> R.invalid_request message
    | _ -> R.internal_error message

  let map_pairing_start_error kind message =
    match kind with
    | Invalid_input -> R.invalid_request message
    | _ -> R.internal_error message

  let map_client_management_error kind message =
    match kind with
    | Invalid_input | Not_found | Permission_denied | Would_block ->
        R.invalid_request message
    | _ -> R.internal_error message

  type enable_error =
    | Enable_unavailable of string
    | Enable_disabled_by_requirements of string
    | Enable_authentication_changed

  let map_enable_error = function
    | Enable_unavailable message -> R.invalid_request message
    | Enable_disabled_by_requirements message -> R.invalid_request message
    | Enable_authentication_changed ->
        R.internal_error "remote control authentication changed"

  let handle_gate ~has_handle ~allowed_error =
    if not has_handle then Error (R.internal_error unavailable_message)
    else
      match allowed_error with
      | Some message -> Error (R.invalid_request message)
      | None -> Ok ()

  (* validate_pairing_status_params, verbatim *)
  let validate_pairing_status_params ~pairing_code ~manual_pairing_code =
    match (pairing_code, manual_pairing_code) with
    | Some _, None | None, Some _ -> Ok ()
    | Some _, Some _ ->
        Error
          (R.invalid_request
             "remoteControl/pairing/status accepts either pairingCode or \
              manualPairingCode, not both")
    | None, None ->
        Error
          (R.invalid_request
             "remoteControl/pairing/status requires pairingCode or \
              manualPairingCode")

  (* enable/disable sequencing: ephemeral skips daemon-preference
     persistence; non-ephemeral persists after the handle call,
     and a persist failure surfaces even though state changed. *)
  type enable_step = Handle_enable | Handle_disable | Persist_preference of bool

  let enable_plan ~ephemeral ~enabled =
    [ (if enabled then Handle_enable else Handle_disable) ]
    @ if ephemeral then [] else [ Persist_preference enabled ]

  (* persist_daemon_preference: daemon.lock try-lock, WouldBlock
     silently wins (concurrent lifecycle operation), settings JSON
     merged with remoteControlEnabled, pretty-printed, atomic. *)
  let daemon_lock_filename = "daemon.lock"
  let daemon_preference_key = "remoteControlEnabled"

  let merge_daemon_preference settings enabled =
    let settings =
      List.filter (fun (k, _) -> k <> daemon_preference_key) settings
    in
    settings @ [ (daemon_preference_key, J.bool enabled) ]

  type persist_outcome = Persist_written | Persist_skipped_locked
                         | Persist_failed of string

  let persist_decision ~lock_would_block ~read_error =
    if lock_would_block then Persist_skipped_locked
    else
      match read_error with
      | None -> Persist_written
      | Some err -> Persist_failed err

  (* enroll.rs refresh requirement: no expiry -> NotNeeded;
     expired/within 5-minute skew -> Required once past expiry,
     Proactive inside the skew window. *)
  type refresh_requirement = Required | Proactive | Not_needed

  let server_token_refresh_requirement ~now ~expires_at =
    match expires_at with
    | None -> Not_needed
    | Some expiry ->
        if now >= expiry then Required
        else if expiry -. now <= float_of_int server_token_refresh_skew_secs
        then Proactive
        else Not_needed

  let pairing_unavailable_kind = Would_block

  (* start_pairing / pairing_status preconditions: Required
     refresh or missing server token -> pairing unavailable. *)
  let pairing_precondition ~requirement ~has_server_token =
    if requirement = Required || not has_server_token then
      Error pairing_unavailable_kind
    else Ok ()

  (* server_api.rs request error classification *)
  let server_request_error_kind ~status ~timed_out =
    match status with
    | Some (401 | 403) -> Permission_denied
    | Some 404 -> Not_found
    | Some s when timed_out && not (status_is_client_error s) -> Timed_out
    | None when timed_out -> Timed_out
    | _ -> Other

  let server_request_is_transient ~kind ~status =
    kind = Timed_out || status = None
    || (match status with
        | Some s -> s = 429 || status_is_server_error s
        | None -> false)

  let retry_deferred_message retry_at =
    Printf.sprintf "remote control retry deferred until %s" retry_at

  (* refresh_remote_control_server decision tree *)
  type refresh_decision =
    | Refresh_skip
    | Refresh_deferred of float
    | Refresh_attempt
    | Refresh_keep_token_defer of float
    | Refresh_fail

  let refresh_pre_decision ~requirement ~next_refresh_at ~now =
    match requirement with
    | Not_needed -> Refresh_skip
    | Required -> (
        match next_refresh_at with
        | Some t when t > now -> Refresh_deferred t
        | _ -> Refresh_attempt)
    | Proactive -> Refresh_attempt

  (* On transient refresh failure: deferral is recorded; the
     error surfaces only when refresh was Required or the server
     gave an explicit future retry deadline, otherwise the still
     valid token keeps serving. *)
  let refresh_failure_decision ~is_transient ~requirement ~retry_at ~now
      ~next_refresh_at =
    if not is_transient then Refresh_fail
    else if
      requirement = Required
      || (match retry_at with Some t -> t > now | None -> false)
    then Refresh_deferred next_refresh_at
    else Refresh_keep_token_defer next_refresh_at

  (* Backoff bounds: refresh backoff is uniform in [24s, 36s];
     Retry-After jitter adds [0, 30s].  Pure bound checks; the
     integrator draws randomness. *)
  let refresh_backoff_in_bounds secs =
    secs >= float_of_int server_token_refresh_backoff_min_secs
    && secs <= float_of_int server_token_refresh_backoff_max_secs

  let retry_after_jitter_in_bounds millis =
    millis >= 0 && millis <= retry_after_jitter_max_millis

  (* Enroll/refresh request bodies (protocol.rs shapes) *)
  let enroll_request ~enroll_url ~name ~os ~arch ~app_server_version
      ~installation_id =
    { method_ = "POST";
      url = enroll_url;
      headers = [ (installation_id_header, installation_id) ];
      body =
        J.to_string
          (J.obj
             [ ("name", J.str name); ("os", J.str os); ("arch", J.str arch);
               ("app_server_version", J.str app_server_version);
               ("installation_id", J.str installation_id) ]);
      timeout_secs = Some enroll_timeout_secs }

  let refresh_request ~refresh_url ~server_id ~installation_id =
    { method_ = "POST";
      url = refresh_url;
      headers = [ (installation_id_header, installation_id) ];
      body =
        J.to_string
          (J.obj
             [ ("server_id", J.str server_id);
               ("installation_id", J.str installation_id) ]);
      timeout_secs = Some enroll_timeout_secs }

  (* Pairing response classification + wording, verbatim shapes.
     Body preview is capped and server-token redacted before it
     can reach an error string. *)
  let preview_response_body body =
    let capped =
      if String.length body > response_body_max_bytes then
        String.sub body 0 response_body_max_bytes
      else body
    in
    capped

  let redact_response_body body =
    (* redact_remote_control_response_body: the server token field
       never survives into previews/logs. *)
    match J.parse body with
    | Ok (J.Object fields) ->
        J.to_string
          (J.obj
             (List.map
                (fun (k, v) ->
                  if k = "remote_control_token" || k = "server_token" then
                    (k, J.str "[REDACTED]")
                  else (k, v))
                fields))
    | _ -> body

  let pairing_failed_message ~url ~status ~request_ids ~body_preview =
    Printf.sprintf
      "remote control pairing failed at `%s`: HTTP %d, request IDs: %s, \
       body: %s"
      url status request_ids body_preview

  let pairing_parse_message ~url ~status ~request_ids ~body_preview ~err =
    Printf.sprintf
      "failed to parse remote control pairing response from `%s`: HTTP \
       %d, request IDs: %s, body: %s, decode error: %s"
      url status request_ids body_preview err

  let pairing_read_message ~url ~err =
    Printf.sprintf
      "failed to read remote control pairing response from `%s`: %s" url err

  let pairing_mismatch_message ~expected_server ~expected_env ~got_server
      ~got_env =
    Printf.sprintf
      "remote control pairing returned mismatched enrollment: expected \
       server_id=%s, environment_id=%s; got server_id=%s, \
       environment_id=%s"
      expected_server expected_env got_server got_env

  let pairing_status_error_kind status =
    match status with 401 | 403 -> Permission_denied | 404 -> Not_found
    | _ -> Other

  (* Policy-denial body-read errors still surface as request
     errors unless a 429/503 retry deadline was supplied. *)
  let pairing_body_read_is_policy ~is_policy ~retry_at_present ~status =
    is_policy && not (retry_at_present && (status = 429 || status = 503))

  (* auth.rs: account header is forced to the registered account;
     provider-supplied account headers are replaced, others kept;
     unsupported OpenAI origins and foreign accounts are rejected
     before any request is built. *)
  let account_header_name = "chatgpt-account-id"

  let force_account_header headers account_id =
    List.filter
      (fun (k, _) -> lowercase k <> account_header_name)
      headers
    @ [ (account_header_name, account_id) ]

  type auth_gate =
    | Auth_ok
    | Auth_unsupported_origin
    | Auth_foreign_account
    | Auth_invalid_account_header

  let auth_gate ~origin_supported ~registered_account ~request_account
      ~account_header_valid =
    if not origin_supported then Auth_unsupported_origin
    else if request_account <> registered_account then Auth_foreign_account
    else if not account_header_valid then Auth_invalid_account_header
    else Auth_ok

  let is_auth_status status = status = 401 || status = 403
end

(* ============================================================ *)
(* Plugin_catalog: plugins.rs remote catalog / share semantics. *)
(* Fetching is integrator transport; source selection, error    *)
(* swallowing vs surfacing, validation order and wording are    *)
(* transcribed.                                                 *)
(* ============================================================ *)

module Plugin_catalog = struct
  type marketplace_kind =
    | Local
    | Openai_curated_remote
    | Created_by_me_remote
    | Workspace_directory
    | Shared_with_me

  type remote_source =
    | Source_curated
    | Source_created_by_me
    | Source_workspace_directory
    | Source_shared_with_me

  (* plugin_list_response source assembly order: catalog remote
     source, created-by-me, workspace directory (only when
     plugins enabled + kind requested), shared-with-me (only
     when requested + PluginSharing feature). *)
  let remote_sources ~catalog_remote ~include_created_by_me ~plugins_enabled
      ~kinds ~include_shared_with_me ~sharing_feature =
    (if catalog_remote then [ Source_curated ] else [])
    @ (if include_created_by_me then [ Source_created_by_me ] else [])
    @ (if plugins_enabled && List.mem Workspace_directory kinds then
         [ Source_workspace_directory ]
       else [])
    @ if include_shared_with_me && sharing_feature then
        [ Source_shared_with_me ]
      else []

  (* Remote catalog error classes (RemotePluginCatalogError) and
     the plugin/list swallow table: AuthRequired is always
     swallowed (local marketplaces only); UnsupportedAuthMode is
     swallowed for the general remote fetch; other errors surface
     only when the caller explicitly named marketplace kinds,
     otherwise they degrade to local-only with a warning.  The
     curated collection fetch surfaces non-auth errors only when
     explicitly requested as well. *)
  type catalog_error =
    | Catalog_auth_required
    | Catalog_unsupported_auth_mode
    | Catalog_other of string

  type catalog_outcome = Catalog_surface_error | Catalog_local_only

  let curated_fetch_outcome ~explicit_kinds = function
    | Catalog_auth_required -> Catalog_local_only
    | Catalog_unsupported_auth_mode | Catalog_other _ ->
        if explicit_kinds then Catalog_surface_error else Catalog_local_only

  let remote_fetch_outcome ~explicit_kinds = function
    | Catalog_auth_required | Catalog_unsupported_auth_mode ->
        Catalog_local_only
    | Catalog_other _ ->
        if explicit_kinds then Catalog_surface_error else Catalog_local_only

  let installed_fetch_outcome = function
    | Catalog_auth_required | Catalog_unsupported_auth_mode
    | Catalog_other _ ->
        Catalog_local_only

  (* Degradation warning lines, verbatim. *)
  let warn_curated_fetch_failed =
    "plugin/list openai-curated-remote collection fetch failed; returning \
     local marketplaces only"

  let warn_remote_fetch_failed =
    "plugin/list remote plugin catalog fetch failed; returning local \
     marketplaces only"

  let warn_featured_fetch_failed =
    "plugin/list featured plugin fetch failed; returning empty featured ids"

  let warn_installed_fetch_failed =
    "plugin/installed remote installed plugin fetch failed; returning \
     local marketplaces only"

  (* Action labels passed to remote_plugin_catalog_error_to_jsonrpc *)
  let action_list_curated = "list OpenAI Curated remote plugin catalog"
  let action_list_remote = "list remote plugin catalog"
  let action_read_remote = "read remote plugin details"
  let action_read_remote_skill = "read remote plugin skill details"
  let action_save_share = "save remote plugin share"
  let action_update_share_targets = "update remote plugin share targets"
  let action_list_shares = "list remote plugin shares"
  let action_checkout_share = "checkout plugin share"
  let action_delete_share = "delete remote plugin share"
  let action_uninstall_remote = "uninstall remote plugin"

  let catalog_error_message ~action err =
    Printf.sprintf "failed to %s: %s" action err

  (* Exactly-one-of marketplace selectors, verbatim. *)
  let exactly_one_marketplace_error ~method_ =
    Printf.sprintf
      "%s requires exactly one of marketplacePath or remoteMarketplaceName"
      method_

  let check_exactly_one_marketplace ~method_ ~marketplace_path
      ~remote_marketplace_name =
    match (marketplace_path, remote_marketplace_name) with
    | Some _, None | None, Some _ -> Ok ()
    | _ -> Error (R.invalid_request (exactly_one_marketplace_error ~method_))

  let remote_read_not_enabled_error name =
    Printf.sprintf "remote plugin read is not enabled for marketplace %s" name

  let remote_skill_read_not_enabled_error name =
    Printf.sprintf
      "remote plugin skill read is not enabled for marketplace %s" name

  let invalid_remote_skill_name_error =
    "invalid remote plugin skill name: cannot be empty"

  (* Share validation order (plugin_share_*_response):
     sharing disabled -> invalid remote plugin id -> create-only
     fields on save -> LISTED discoverability on save -> target
     validation.  Delete skips the disabled check (id first). *)
  let sharing_disabled_error = "plugin sharing is disabled"
  let sharing_not_enabled_error = "plugin sharing is not enabled"
  let invalid_remote_plugin_id_error = "invalid remote plugin id"

  let share_save_create_only_error =
    "discoverability and shareTargets are only supported when creating a \
     plugin share; use plugin/share/updateTargets to update share settings"

  let share_save_listed_error =
    "discoverability LISTED is not supported for plugin/share/save; use \
     UNLISTED or PRIVATE"

  type discoverability = Listed | Unlisted | Private

  let share_save_gate ~sharing_enabled ~remote_plugin_id_valid ~is_create
      ~discoverability ~has_share_targets =
    if not sharing_enabled then
      Error (R.invalid_request sharing_disabled_error)
    else if not remote_plugin_id_valid then
      Error (R.invalid_request invalid_remote_plugin_id_error)
    else if (not is_create) && (discoverability <> None || has_share_targets)
    then Error (R.invalid_request share_save_create_only_error)
    else if discoverability = Some Listed then
      Error (R.invalid_request share_save_listed_error)
    else Ok ()

  let share_mutation_gate ~sharing_enabled ~remote_plugin_id_valid =
    if not sharing_enabled then
      Error (R.invalid_request sharing_disabled_error)
    else if not remote_plugin_id_valid then
      Error (R.invalid_request invalid_remote_plugin_id_error)
    else Ok ()

  let share_delete_gate ~remote_plugin_id_valid =
    if not remote_plugin_id_valid then
      Error (R.invalid_request invalid_remote_plugin_id_error)
    else Ok ()

  (* validate_client_plugin_share_targets: workspace principals
     are rejected; UNLISTED is the workspace-link mechanism. *)
  type share_principal_kind = Principal_user | Principal_group
                              | Principal_workspace

  let workspace_principal_error =
    "shareTargets cannot include workspace principals; use discoverability \
     UNLISTED for workspace link access"

  let validate_share_targets principals =
    if List.mem Principal_workspace principals then
      Error (R.invalid_request workspace_principal_error)
    else Ok ()

  type share_role = Role_viewer | Role_editor | Role_owner

  let share_role_wire = function
    | Role_viewer -> "VIEWER"
    | Role_editor -> "EDITOR"
    | Role_owner -> "OWNER"

  (* MarketplaceError -> JSON-RPC mapping (marketplace_error) *)
  type marketplace_error =
    | Marketplace_not_found of string
    | Invalid_marketplace_file of string
    | Plugin_not_found of string
    | Plugin_not_available of string
    | Plugins_disabled
    | Invalid_plugin of string
    | Marketplace_io of string

  let marketplace_error_to_rpc ~action = function
    | Marketplace_not_found m | Invalid_marketplace_file m
    | Plugin_not_found m | Plugin_not_available m | Invalid_plugin m ->
        R.invalid_request m
    | Plugins_disabled -> R.invalid_request "plugins are disabled"
    | Marketplace_io m ->
        R.internal_error (Printf.sprintf "failed to %s: %s" action m)

  (* plugin_install_error / plugin_uninstall_error mapping *)
  type install_error =
    | Install_marketplace of marketplace_error
    | Install_persist_config of string
    | Install_enable_remote of string
    | Install_other of string

  let install_error_to_rpc = function
    | Install_marketplace e -> marketplace_error_to_rpc ~action:"install plugin" e
    | Install_persist_config m ->
        R.internal_error
          (Printf.sprintf "failed to persist installed plugin config: %s" m)
    | Install_enable_remote m ->
        R.internal_error (Printf.sprintf "failed to enable remote plugin: %s" m)
    | Install_other m ->
        R.internal_error (Printf.sprintf "failed to install plugin: %s" m)

  type uninstall_error =
    | Uninstall_clear_config of string
    | Uninstall_remote of string
    | Uninstall_join of string
    | Uninstall_store of string

  let uninstall_error_to_rpc = function
    | Uninstall_clear_config m ->
        R.internal_error (Printf.sprintf "failed to clear plugin config: %s" m)
    | Uninstall_remote m ->
        R.internal_error (Printf.sprintf "failed to uninstall remote plugin: %s" m)
    | Uninstall_join m | Uninstall_store m ->
        R.internal_error (Printf.sprintf "failed to uninstall plugin: %s" m)

  (* Remote install availability gate wording/codes *)
  let remote_not_available_code = "remote_plugin_not_available"
  let reason_disabled_by_admin = "disabled_by_admin"
  let reason_install_policy_not_available = "install_policy_not_available"

  (* Summary conversion: enabled is summary.enabled AND local
     policy allows; local_version only for installed plugins;
     installed_at is unix seconds. *)
  let summary_enabled ~summary_enabled ~policy_allows =
    summary_enabled && policy_allows

  let summary_local_version ~installed ~local_version =
    if installed then local_version else None

  (* Installed-name conflict filtering: curated remote entries
     whose name is already installed locally are dropped. *)
  let filter_curated_conflicts ~installed_names entries =
    List.filter (fun name -> not (List.mem name installed_names)) entries

  (* Post-install sequencing notes (warnings verbatim): config
     reload failure keeps current config; apps-needing-auth is
     best-effort; MCP OAuth logins start per owned environment. *)
  let warn_reload_after_install =
    "failed to reload config after plugin install, using current config"

  let warn_reload_after_remote_install =
    "failed to reload config after remote plugin install, skipping auth setup"

  let warn_reload_after_uninstall =
    "failed to reload config after plugin uninstall, clearing \
     plugin-related caches only"

  let warn_apps_auth_load_failed =
    "failed to load accessible apps after plugin install"

  let warn_apps_mcp_not_ready =
    "codex_apps MCP not ready after plugin install; skipping \
     appsNeedingAuth check"

  let warn_mcp_oauth_unowned_env =
    "skipping plugin MCP OAuth for an unowned environment"

  (* Effective-plugins-changed reasons that invalidate caches /
     trigger MCP refresh. *)
  type effective_change_reason =
    | Remote_plugin_installed
    | Remote_plugin_uninstalled
    | Local_plugin_changed
    | Config_reloaded

  let change_clears_caches = function
    | Remote_plugin_installed | Remote_plugin_uninstalled
    | Local_plugin_changed | Config_reloaded ->
        true
end

(* ============================================================ *)
(* Realtime: turn_processor.rs thread_realtime_* handler        *)
(* bodies.  Voice transport is core/integrator; validation,     *)
(* defaults mapping and error wording transcribed.              *)
(* ============================================================ *)

module Realtime = struct
  type transport =
    | Transport_websocket
    | Transport_webrtc of { sdp : string }
    | Transport_existing_call of { call_id : string }

  let transport_wire = function
    | Transport_websocket -> "websocket"
    | Transport_webrtc _ -> "webrtc"
    | Transport_existing_call _ -> "existingCall"

  (* existingCall unsupported-option check order:                  *)
  (* includeStartupContext, prompt, initialItems (with the live_ *)
  (* sideband exception), model, delegationAckFiller.            *)
  let existing_call_unsupported_option ~transport ~sideband_base_url
      ~include_startup_context ~prompt ~initial_items_nonempty ~model
      ~delegation_ack_filler =
    match transport with
    | Some (Transport_existing_call { call_id }) ->
        if include_startup_context = Some true then
          Some "includeStartupContext"
        else if prompt <> None then Some "prompt"
        else if
          initial_items_nonempty
          && not
               (sideband_base_url <> None && starts_with "live_" call_id)
        then Some "initialItems"
        else if model <> None then Some "model"
        else if delegation_ack_filler <> None then Some "delegationAckFiller"
        else None
    | _ -> None

  let existing_call_unsupported_error option =
    R.invalid_request
      (Printf.sprintf "existingCall transport does not support %s" option)

  (* ConversationStartParams defaults mapping, verbatim:
     booleans default false except include_startup_context which
     defaults to (not attaches_existing_call); handoff mode
     defaults to the enum default; initial_items default empty. *)
  type start_params = {
    client_managed_handoffs : bool option;
    flush_transcript_tail_on_session_end : bool option;
    codex_responses_as_items : bool option;
    include_startup_context : bool option;
    transport : transport option;
  }

  type core_start_params = {
    client_managed_handoffs : bool;
    flush_transcript_tail_on_session_end : bool;
    codex_responses_as_items : bool;
    include_startup_context : bool;
    attaches_existing_call : bool;
  }

  let core_start_params (p : start_params) : core_start_params =
    let attaches =
      match p.transport with
      | Some (Transport_existing_call _) -> true
      | _ -> false
    in
    { client_managed_handoffs =
        Option.value p.client_managed_handoffs ~default:false;
      flush_transcript_tail_on_session_end =
        Option.value p.flush_transcript_tail_on_session_end ~default:false;
      codex_responses_as_items =
        Option.value p.codex_responses_as_items ~default:false;
      include_startup_context =
        Option.value p.include_startup_context ~default:(not attaches);
      attaches_existing_call = attaches }

  (* prepare_realtime_conversation_thread: load thread, direct
     input gate, attach listener; a closed connection yields
     Ok(None) -- the handler returns no response at all. *)
  type prepare_outcome = Prepared | Connection_closed_no_response
                         | Prepare_failed of R.error

  let prepare_decision ~load_error ~direct_input_error ~listener =
    match load_error with
    | Some e -> Prepare_failed e
    | None -> (
        match direct_input_error with
        | Some e -> Prepare_failed e
        | None -> (
            match listener with
            | `Attached -> Prepared
            | `Connection_closed -> Connection_closed_no_response
            | `Failed e -> Prepare_failed e))

  (* Core-op failure wording per handler, verbatim. *)
  let start_failed_error err =
    R.internal_error
      (Printf.sprintf "failed to start realtime conversation: %s" err)

  let append_audio_failed_error err =
    R.internal_error
      (Printf.sprintf "failed to append realtime conversation audio: %s" err)

  let append_text_failed_error err =
    R.internal_error
      (Printf.sprintf "failed to append realtime conversation text: %s" err)

  let append_speech_failed_error err =
    R.internal_error
      (Printf.sprintf "failed to append realtime conversation speech: %s" err)

  let stop_failed_error err =
    R.internal_error
      (Printf.sprintf "failed to stop realtime conversation: %s" err)

  (* Session state machine as the handlers drive it: start is
     idempotent only through core; appends/stop before start are
     forwarded to core and surface its error wording above (no
     app-server-side session registry gate upstream). *)
  type session_state = Idle | Starting | Active | Closing | Closed

  let session_transition state event =
    match (state, event) with
    | Idle, `Start -> Starting
    | Starting, `Started -> Active
    | Starting, `Start_failed -> Idle
    | Active, `Stop -> Closing
    | Closing, `Stopped -> Closed
    | Closed, `Start -> Starting
    | s, _ -> s

  let append_allowed = function Active -> true | _ -> false
end

(* ============================================================ *)
(* Guardian: core/src/guardian/{decision,reviewer_config,       *)
(* routing}.rs wiring semantics + thread/guardianReview map.    *)
(* The reviewer model call itself is core/integrator.           *)
(* ============================================================ *)

module Guardian = struct
  let reviewer_websocket_connect_timeout_ms = 5_000
  let approval_worker_thread_name = "codex-approval-review"
  let spawn_failure_log = "failed to spawn automatic approval review worker"

  type approval_request_kind =
    | Exec_command
    | Write_stdin
    | Apply_patch
    | Mcp_tool_call
    | Native_tool_call
    | Request_permissions
    | Network_access

  (* Timing correlation id: network reviews key on the trigger
     call id, everything else on the tool call id. *)
  let timing_call_id ~kind ~trigger_call_id ~tool_call_id =
    match kind with
    | Network_access -> trigger_call_id
    | _ -> tool_call_id

  (* decide_approval gating computation, verbatim structure:
     require_guardian = explicit option OR model requires review
     OR requirements forbid the user reviewer; full_access is
     suppressed when an encrypted MCP call requires guardian;
     attached reviewer exists only without full access;
     synchronous review is forced by option, hook-rewritten
     input, attached reviewer, or a stale serving assessment. *)
  type gating_inputs = {
    option_require_guardian : bool;
    model_requires_review : bool;
    requirements_forbid_user_reviewer : bool;
    has_full_access : bool;
    encrypted_mcp_call : bool;
    attached_reviewer_present : bool;
    option_require_synchronous : bool;
    hook_rewrote_input : bool;
    serving_assessment_stale : bool;
  }

  type gating = {
    require_guardian : bool;
    requires_encrypted_review : bool;
    full_access : bool;
    use_attached_reviewer : bool;
    require_synchronous_review : bool;
    capture_actor_history : bool;
  }

  let compute_gating ~shadow_replays_actor_history (i : gating_inputs) =
    let require_guardian =
      i.option_require_guardian || i.model_requires_review
      || i.requirements_forbid_user_reviewer
    in
    let requires_encrypted_review = require_guardian && i.encrypted_mcp_call in
    let full_access = i.has_full_access && not requires_encrypted_review in
    let use_attached_reviewer =
      (not full_access) && i.attached_reviewer_present
    in
    { require_guardian;
      requires_encrypted_review;
      full_access;
      use_attached_reviewer;
      require_synchronous_review =
        i.option_require_synchronous || i.hook_rewrote_input
        || use_attached_reviewer || i.serving_assessment_stale;
      capture_actor_history =
        use_attached_reviewer || shadow_replays_actor_history }

  (* Serving-assessment staleness: incomplete retained context,
     permission drift, authorization drift, or (MCP) owner
     permission drift each force synchronous review. *)
  let assessment_stale ~retained_context_complete ~permissions_match
      ~authorization_match ~mcp_owner_permissions_match =
    (not retained_context_complete) || not permissions_match
    || not authorization_match || not mcp_owner_permissions_match

  (* MCP requirements are consulted for MCP calls and for
     unparseable requests in Mcp/ComputerUse scope. *)
  type guardian_scope = Scope_mcp | Scope_computer_use | Scope_other

  let consult_mcp_requirements ~kind ~request_parse_failed ~scope =
    kind = Some Mcp_tool_call
    || (request_parse_failed
        && (scope = Scope_mcp || scope = Scope_computer_use))

  (* ReviewDecision outcomes: None means "existing user flow"
     (no contributor is never an implicit allow); cancellation
     after extension callbacks overrides even cached decisions
     with Abort. *)
  type review_decision =
    | Approved
    | Approved_for_session
    | Approved_execpolicy_amendment
    | Approved_network_policy_amendment
    | Denied
    | Timed_out
    | Abort
    | No_decision_user_flow

  let enforce_cancellation ~history_reset_cancelled ~cancelled decision =
    if history_reset_cancelled || cancelled then Abort else decision

  (* reviewer_config.rs: websocket connect timeout is only
     inserted (get_or_insert) when the provider supports
     websockets; policy template selection order; output contract
     selection by retrieval kind. *)
  let reviewer_ws_timeout ~supports_websockets ~configured_ms =
    if not supports_websockets then configured_ms
    else
      match configured_ms with
      | Some _ as v -> v
      | None -> Some reviewer_websocket_connect_timeout_ms

  type policy_template_source =
    | Template_configured
    | Template_managed_reviewer
    | Template_bundled_trusted
    | Template_model_messages

  let policy_template_source ~configured ~managed_has_tenant_slot
      ~requires_trusted_template =
    if configured then Template_configured
    else if managed_has_tenant_slot then Template_managed_reviewer
    else if requires_trusted_template then Template_bundled_trusted
    else Template_model_messages

  let tenant_policy_slot = "{{ tenant_policy_config }}"

  type retrieval = Conversation_history | Extension_prompt
                   | Persistent_shadow

  type output_contract = Guardian_output_contract | Tool_assessment

  let output_contract_for = function
    | Persistent_shadow -> Tool_assessment
    | Conversation_history | Extension_prompt -> Guardian_output_contract

  (* Retrieval guidance is only rendered for conversation history
     when both guardian-history-tools and Apps features are on;
     extension/shadow prompts pass through. *)
  let retrieval_guidance_source ~retrieval ~history_tools_feature
      ~apps_feature =
    match retrieval with
    | Conversation_history ->
        if history_tools_feature && apps_feature then `Rendered_history
        else `None
    | Extension_prompt | Persistent_shadow -> `Passthrough_prompt

  (* thread/guardianReview + prepareApprovedPlan + review/start
     error mapping (turn_processor.rs): InvalidRequest details
     pass through as invalid_request, everything else is internal
     with the verbatim prefix. *)
  type core_error = Core_invalid_request of string | Core_other of string

  let map_guardian_review_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error (Printf.sprintf "Guardian review failed: %s" m)

  let map_prepare_plan_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error
          (Printf.sprintf "failed to prepare the approved plan: %s" m)

  let map_review_start_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error (Printf.sprintf "failed to start review: %s" m)

  let map_attach_environment_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error (Printf.sprintf "failed to attach environment: %s" m)

  let missing_resolved_environment_error =
    R.internal_error "missing resolved environment for attach"

  (* routing.rs pending-review routing shape *)
  type pending_review_routing = {
    parent_turn_id : string option;
    review_id : string;
    synchronous : bool;
  }
end

(* ============================================================ *)
(* Zstd: app-server-remote-client/src/websocket_compression.rs  *)
(* + rollout/src/compression.rs codec semantics.  Byte codec is *)
(* libzstd FFI / zstd CLI at integration (ococ lib/ai_core.ml   *)
(* run_capture "zstd" shape mirrored in command specs; its      *)
(* provider semantics are not reused).  Stream rules, bounds,   *)
(* stats and error wording transcribed.                        *)
(* ============================================================ *)

module Zstd = struct
  let websocket_compression_header = "x-codex-app-server-compression"
  let zstd_stream_protocol = "zstd-stream-v1"
  let websocket_compression_level = -7
  let window_log = 20
  let buffer_size = 32 * 1024
  let stats_interval_secs = 60.0
  let max_decompressed_message_size = 64 lsl 20
  let websocket_outbound_channel_capacity = 32 * 1024

  type compression = Plain | Zstd_stream

  (* Negotiation: both upgrade request and response must carry
     the header; a missing echo selects plain text (older peers),
     an unknown value is InvalidData with verbatim wording. *)
  let from_response_header = function
    | None -> Ok Plain
    | Some v when v = zstd_stream_protocol -> Ok Zstd_stream
    | Some _ ->
        Error
          ( Invalid_data,
            "unsupported app-server WebSocket compression protocol" )

  let negotiate ~request_header ~response_header =
    match (request_header, response_header) with
    | Some req, Some resp
      when req = zstd_stream_protocol && resp = zstd_stream_protocol ->
        Ok Zstd_stream
    | _, Some resp when resp <> zstd_stream_protocol ->
        Error
          ( Invalid_data,
            "unsupported app-server WebSocket compression protocol" )
    | _ -> Ok Plain

  (* Stream invariants (module doc, verbatim rules): one
     persistent stream per direction, fresh on reconnect, each
     binary message is one JSON message flushed with ZSTD_e_flush,
     the frame is never finished between messages, history is
     retained across messages. *)
  type stream_state = {
    direction : [ `Tx | `Rx ];
    messages : int;
    uncompressed_bytes : int;
    compressed_bytes : int;
    poisoned : bool;
  }

  let stream_init direction =
    { direction; messages = 0; uncompressed_bytes = 0;
      compressed_bytes = 0; poisoned = false }

  (* Any decode error invalidates the stream; caller must close. *)
  let stream_record state ~uncompressed ~compressed =
    { state with
      messages = state.messages + 1;
      uncompressed_bytes = state.uncompressed_bytes + uncompressed;
      compressed_bytes = state.compressed_bytes + compressed }

  let stream_poison state = { state with poisoned = true }

  let saved_percent state =
    if state.uncompressed_bytes = 0 then None
    else
      Some
        (100.0
        *. (1.0
           -. float_of_int state.compressed_bytes
              /. float_of_int state.uncompressed_bytes))

  let stats_report_due ~elapsed_since_report =
    elapsed_since_report >= stats_interval_secs

  type stats_report_kind = Periodic | Final

  let stats_report_tag = function Periodic -> "periodic" | Final -> "final"
  let stats_log_message = "app-server WebSocket compression payload totals"

  type connection_kind = Listener | Native_client

  let connection_kind_tag = function
    | Listener -> "listener"
    | Native_client -> "native_client"

  (* Decoder bounds: decoded size is checked incrementally
     against max_message_size; a stalled decoder with leftover
     input is invalid; output must be UTF-8. *)
  let decode_size_error =
    ( Invalid_data,
      "decompressed app-server WebSocket message exceeds size limit" )

  let decode_invalid_error =
    (Invalid_data, "invalid app-server WebSocket compressed message")

  let decode_chunk_decision ~decoded_so_far ~chunk_written ~max_message_size
      ~bytes_read ~input_remaining =
    if chunk_written > max_message_size - decoded_so_far then
      Error decode_size_error
    else if bytes_read = 0 && chunk_written = 0 && input_remaining > 0 then
      Error decode_invalid_error
    else if bytes_read = 0 && chunk_written = 0 then Ok `Done
    else Ok `Continue

  (* Encoder flush loop: keep flushing until remaining == 0;
     stats record only on completed encode, TX counts payloads
     even if the socket write later fails. *)
  let encode_flush_decision ~remaining =
    if remaining = 0 then `Done else `Flush_again

  (* CLI command specs mirroring ococ lib/ai_core.ml capture
     shape ("zstd" ["-q"; "-c"] / ["-q"; "-dc"]); level/window
     flags added for the websocket stream parameters. *)
  let cli_encode_args ~level = [ "-q"; "-c"; Printf.sprintf "-%d" level ]
  let cli_decode_args = [ "-q"; "-dc" ]

  (* ---- rollout/src/compression.rs ---- *)

  let compressed_suffix = ".zst"
  let max_not_found_retries = 3
  let open_line_reader_retry_delay_ms = 50
  let rollout_compression_level = 3
  let min_rollout_age_secs = 7 * 24 * 60 * 60
  let run_marker_stale_after_secs = 6 * 60 * 60
  let temp_file_stale_after_secs = 6 * 60 * 60
  let worker_max_runtime_secs = 5 * 60 * 60
  let max_concurrent_compression_jobs = 2
  let max_metadata_warnings_per_run = 5
  let run_marker_file_name = ".rollout-compression-run"

  type compression_trigger = Startup | Rpc

  let trigger_tag = function Startup -> "startup" | Rpc -> "rpc"

  let is_compressed_rollout_path path =
    ends_with (".jsonl" ^ compressed_suffix) path

  let compressed_rollout_path path =
    if is_compressed_rollout_path path then path else path ^ compressed_suffix

  let plain_rollout_path path =
    if ends_with compressed_suffix path then
      String.sub path 0 (String.length path - String.length compressed_suffix)
    else path

  (* Cold-file decision: plain .jsonl, age >= 7 days, unchanged
     size/mtime across the scan, no compressed sibling already
     authoritative. *)
  let is_cold ~age_secs ~size_stable ~mtime_stable ~has_compressed_sibling =
    age_secs >= float_of_int min_rollout_age_secs && size_stable
    && mtime_stable && not has_compressed_sibling

  type compression_outcome =
    | Compressed
    | Skipped_not_cold
    | Skipped_sibling
    | Failed of string

  let outcome_tag = function
    | Compressed -> "compressed"
    | Skipped_not_cold -> "skipped_not_cold"
    | Skipped_sibling -> "skipped_sibling"
    | Failed _ -> "failed"

  (* Worker pass bounds: runtime cap, job concurrency cap,
     metadata warning cap, stale temp/run-marker cleanup. *)
  let worker_should_stop ~elapsed_secs =
    elapsed_secs >= float_of_int worker_max_runtime_secs

  let worker_can_start_job ~running =
    running < max_concurrent_compression_jobs

  let metadata_warning_emitted ~warnings_so_far =
    warnings_so_far <= max_metadata_warnings_per_run

  let temp_is_stale ~age_secs =
    age_secs >= float_of_int temp_file_stale_after_secs

  (* open_line_reader retry: NotFound retries up to 3 times with
     50ms delay (representation transition), other errors abort. *)
  let open_reader_decision ~attempt ~kind =
    match kind with
    | Not_found when attempt < max_not_found_retries -> `Retry_after_50ms
    | _ -> `Fail

  (* Bounded reader: decoded bytes including delimiters are
     capped; oversized rollouts error even without a trailing
     newline. *)
  let bounded_read_decision ~decoded_bytes ~max_bytes =
    match max_bytes with
    | None -> Ok ()
    | Some cap ->
        if decoded_bytes <= cap then Ok ()
        else Error (Invalid_data, "rollout exceeds bounded read limit")
end

(* ============================================================ *)
(* Sqlite: state/src/sqlite.rs projection wiring semantics.     *)
(* CONTRACT section 5: projections error explicitly (OCCX-009),  *)
(* never silently drop.  Process shape mirrors ococ             *)
(* lib/sqlite_store.ml (system sqlite3 CLI child, no bindings;  *)
(* its opencode schema is not reused).                          *)
(* ============================================================ *)

module Sqlite = struct
  let default_busy_timeout_secs = 5.0

  type db_kind = State | Logs | Goals | Memories | Queue | Thread_history

  type recovery_mode = Backup_and_rebuild | Unavailable

  type runtime_db_spec = {
    label : string;
    filename : string;
    kind : db_kind;
    open_phase : string;
    migrate_phase : string;
    background_reclamation : bool;
    recovery : recovery_mode;
  }

  (* RUNTIME_DBS table, verbatim (memories_v2 inherits memories
     spec with its own label/filename). *)
  let runtime_dbs =
    [ { label = "state DB"; filename = "state_5.sqlite"; kind = State;
        open_phase = "open_state"; migrate_phase = "migrate_state";
        background_reclamation = false; recovery = Backup_and_rebuild };
      { label = "log DB"; filename = "logs_2.sqlite"; kind = Logs;
        open_phase = "open_logs"; migrate_phase = "migrate_logs";
        background_reclamation = true; recovery = Backup_and_rebuild };
      { label = "goals DB"; filename = "goals_1.sqlite"; kind = Goals;
        open_phase = "open_goals"; migrate_phase = "migrate_goals";
        background_reclamation = false; recovery = Backup_and_rebuild };
      { label = "memories DB"; filename = "memories_1.sqlite"; kind = Memories;
        open_phase = "open_memories"; migrate_phase = "migrate_memories";
        background_reclamation = false; recovery = Backup_and_rebuild };
      { label = "memories v2 DB"; filename = "memories_v2_1.sqlite";
        kind = Memories; open_phase = "open_memories";
        migrate_phase = "migrate_memories"; background_reclamation = false;
        recovery = Backup_and_rebuild };
      { label = "queue DB"; filename = "queue_1.sqlite"; kind = Queue;
        open_phase = "open_queue"; migrate_phase = "migrate_queue";
        background_reclamation = false; recovery = Backup_and_rebuild };
      { label = "thread history DB"; filename = "thread_history_1.sqlite";
        kind = Thread_history; open_phase = "open_thread_history";
        migrate_phase = "migrate_thread_history";
        background_reclamation = false; recovery = Backup_and_rebuild } ]

  (* Logs live under the local logs home when configured, every
     other DB under sqlite_home. *)
  let db_path ~sqlite_home ~logs_home spec =
    let home =
      match spec.kind with
      | Logs -> Option.value logs_home ~default:sqlite_home
      | _ -> sqlite_home
    in
    home ^ "/" ^ spec.filename

  let legacy_logs_filename = "logs_1.sqlite"

  (* Journal policy (module doc): new DBs use DELETE on NFS and
     WAL elsewhere; writable pools preserve existing settings
     unless managed policy requires DELETE on NFS; private DBs
     require DELETE on NFS and never auto-backup. *)
  type journal_mode = Wal | Delete | Preserve_existing

  let journal_mode_policy ~is_nfs ~is_new ~enforce_delete_on_nfs ~is_private =
    if is_nfs && (is_new || enforce_delete_on_nfs || is_private) then Delete
    else if is_new then Wal
    else Preserve_existing

  let prefers_rollback_journal ~is_nfs ~enforce_delete_on_nfs =
    is_nfs && enforce_delete_on_nfs

  (* Busy handling: startup retries SQLITE_BUSY; busy_timeout
     5s; other errors report to callers.  Corruption classes
     trigger BackupAndRebuild recovery. *)
  let is_busy_error message =
    let m = lowercase message in
    contains_sub m "sqlite_busy" || contains_sub m "database is locked"
    || contains_sub m "database table is locked"

  let is_corruption_error message =
    let m = lowercase message in
    contains_sub m "sqlite_corrupt" || contains_sub m "sqlite_notadb"
    || contains_sub m "database disk image is malformed"
    || contains_sub m "file is not a database"

  type open_decision =
    | Open_retry_busy
    | Open_recover_backup_rebuild
    | Open_fail of string

  let open_decision spec message =
    if is_busy_error message then Open_retry_busy
    else if is_corruption_error message then
      match spec.recovery with
      | Backup_and_rebuild -> Open_recover_backup_rebuild
      | Unavailable -> Open_fail message
    else Open_fail message

  (* Migration: version check + changes in one transaction,
     retrying from a fresh snapshot on contention; a current
     schema needs only a read lock (incl. on NFS). *)
  let migration_script ~current_version ~target_version statements =
    if current_version >= target_version then []
    else
      [ "BEGIN IMMEDIATE;" ] @ statements
      @ [ Printf.sprintf "PRAGMA user_version = %d;" target_version; "COMMIT;" ]

  let migration_retry_on_busy message = is_busy_error message

  (* Connection pragmas applied by the centralized shim. *)
  let connection_pragmas ~journal =
    [ Printf.sprintf "PRAGMA journal_mode = %s;"
        (match journal with Wal -> "WAL" | Delete -> "DELETE"
         | Preserve_existing -> "WAL");
      Printf.sprintf "PRAGMA busy_timeout = %d;"
        (int_of_float (default_busy_timeout_secs *. 1000.0));
      "PRAGMA foreign_keys = ON;" ]

  (* sqlite3 CLI child spec (ococ sqlite_store shape): batch,
     no header, list mode; relative paths starting with '-' get a
     ./ prefix because old sqlite3 rejects a -- separator. *)
  let cli_path path =
    if path = ":memory:" || path = "" || path.[0] <> '-' then path
    else "./" ^ path

  let cli_args path = [ "-batch"; "-noheader"; "-list"; cli_path path ]

  (* Projection wiring: rollout JSONL is canonical; SQLite rows
     are projections keyed by thread id.  Until the integrator
     wires a backend, every projection write/read returns the
     explicit OCCX-009 error -- never a silent drop. *)
  let projection_unavailable_error db_label =
    Printf.sprintf
      "sqlite projection unavailable (OCCX-009): %s is not wired; rollout \
       JSONL remains canonical"
      db_label

  type projection_event =
    | Thread_upsert of { thread_id : string; title : string option;
                         updated_at : int }
    | Thread_delete of { thread_id : string }
    | Turn_upsert of { thread_id : string; turn_id : string;
                       status : string }
    | Goal_upsert of { thread_id : string; objective : string;
                       status : string }
    | Queue_push of { thread_id : string; payload_json : string }

  let sql_quote s =
    "'" ^ String.concat "''" (split_on '\'' s) ^ "'"

  let projection_sql = function
    | Thread_upsert { thread_id; title; updated_at } ->
        Printf.sprintf
          "INSERT INTO threads (id, title, updated_at) VALUES (%s, %s, %d) \
           ON CONFLICT(id) DO UPDATE SET title = excluded.title, \
           updated_at = excluded.updated_at;"
          (sql_quote thread_id)
          (match title with None -> "NULL" | Some t -> sql_quote t)
          updated_at
    | Thread_delete { thread_id } ->
        Printf.sprintf "DELETE FROM threads WHERE id = %s;"
          (sql_quote thread_id)
    | Turn_upsert { thread_id; turn_id; status } ->
        Printf.sprintf
          "INSERT INTO turns (thread_id, id, status) VALUES (%s, %s, %s) \
           ON CONFLICT(thread_id, id) DO UPDATE SET status = \
           excluded.status;"
          (sql_quote thread_id) (sql_quote turn_id) (sql_quote status)
    | Goal_upsert { thread_id; objective; status } ->
        Printf.sprintf
          "INSERT INTO goals (thread_id, objective, status) VALUES (%s, \
           %s, %s) ON CONFLICT(thread_id) DO UPDATE SET objective = \
           excluded.objective, status = excluded.status;"
          (sql_quote thread_id) (sql_quote objective) (sql_quote status)
    | Queue_push { thread_id; payload_json } ->
        Printf.sprintf
          "INSERT INTO queue (thread_id, payload) VALUES (%s, %s);"
          (sql_quote thread_id) (sql_quote payload_json)

  let projection_target_db = function
    | Thread_upsert _ | Thread_delete _ | Turn_upsert _ -> Thread_history
    | Goal_upsert _ -> Goals
    | Queue_push _ -> Queue

  let apply_projection ~backend_wired event =
    if backend_wired then Ok (projection_sql event)
    else
      let kind = projection_target_db event in
      let spec = List.find (fun s -> s.kind = kind) runtime_dbs in
      Error (projection_unavailable_error spec.label)

  (* SqliteConfig equality ignores operational state (locks,
     probes, quick-check history). *)
  type config = {
    sqlite_home : string;
    local_logs_dir : string option;
    enforce_delete_on_nfs : bool;
  }

  let config_equal a b =
    a.sqlite_home = b.sqlite_home
    && a.enforce_delete_on_nfs = b.enforce_delete_on_nfs
    && a.local_logs_dir = b.local_logs_dir

  let memory_reset_unavailable_error =
    R.internal_error "sqlite state db unavailable for memory reset"

  let memory_reset_failed_error err =
    R.internal_error
      (Printf.sprintf "failed to clear memory rows in memories db: %s" err)
end

(* ============================================================ *)
(* Redact: secrets/src/sanitizer.rs exact pattern table.        *)
(* Regexes transcribed as hand scanners (no regex dependency in *)
(* this library; ococ has no equivalent table -- its redaction  *)
(* is opencode-shaped).  Pattern order is upstream order.       *)
(* ============================================================ *)

module Redact = struct
  let redacted = "[REDACTED_SECRET]"

  (* Verbatim upstream patterns, kept as data for audit. *)
  let openai_key_pattern = "sk-[A-Za-z0-9]{20,}"
  let aws_access_key_id_pattern = "\\bAKIA[0-9A-Z]{16}\\b"
  let bearer_token_pattern = "(?i:\\bBearer)[ \\t]+[A-Za-z0-9._~+/-]{16,}=*"

  let secret_assignment_pattern =
    "(?i)\\b(api[_-]?key|token|secret|password)\\b(\\s*[:=]\\s*)([\"']?)[^\\s\"']{8,}"

  let command_secret_pattern =
    "[\\w+.-]+://[^\\s/?#]*@\\S*|(?<escape>\\\\[nrt]|\\b)(?:sk-|github_pat_|gh[pousr]_)[A-Za-z0-9_-]{20,}|(?i)\\b(?<assignment>(?:[a-z0-9]+[_-])*(?:api[_-]?key|secret[_-]?access[_-]?key|(?:_?auth)?token|_auth|secret|(?:pg)?password)\\b[\"']?[ \\t]*[:=]\\s*)[^\\r\\n]*"

  (* Generic leftmost replace-all: [match_at s i] returns
     (consumed, replacement) for a match starting exactly at i. *)
  let replace_all match_at s =
    let n = String.length s in
    let buf = Buffer.create n in
    let rec go i =
      if i >= n then Buffer.contents buf
      else
        match match_at s i with
        | Some (len, replacement) when len > 0 ->
            Buffer.add_string buf replacement;
            go (i + len)
        | _ ->
            Buffer.add_char buf s.[i];
            go (i + 1)
    in
    go 0

  let word_boundary_before s i = i = 0 || not (is_word s.[i - 1])
  let word_boundary_after s i = i >= String.length s || not (is_word s.[i])

  let match_literal_ci s i lit =
    let ln = String.length lit in
    i + ln <= String.length s
    && lowercase (String.sub s i ln) = lowercase lit

  let count_while s i pred =
    let rec go j =
      if j < String.length s && pred s.[j] then go (j + 1) else j - i
    in
    go i

  (* BEARER_TOKEN_REGEX *)
  let bearer_char c =
    is_alnum c || c = '.' || c = '_' || c = '~' || c = '+' || c = '/'
    || c = '-'

  let match_bearer s i =
    if word_boundary_before s i && match_literal_ci s i "bearer" then
      let j = i + 6 in
      let spaces = count_while s j (fun c -> c = ' ' || c = '\t') in
      if spaces = 0 then None
      else
        let k = j + spaces in
        let token_len = count_while s k bearer_char in
        if token_len < 16 then None
        else
          let pads = count_while s (k + token_len) (fun c -> c = '=') in
          Some (k + token_len + pads - i, "Bearer " ^ redacted)
    else None

  (* OPENAI_KEY_REGEX *)
  let match_openai_key s i =
    if starts_with "sk-" (String.sub s i (min 3 (String.length s - i))) then
      let rest = count_while s (i + 3) is_alnum in
      if rest >= 20 then Some (3 + rest, redacted) else None
    else None

  (* AWS_ACCESS_KEY_ID_REGEX *)
  let match_aws_key s i =
    if
      word_boundary_before s i
      && i + 20 <= String.length s
      && String.sub s i 4 = "AKIA"
      && count_while s (i + 4) (fun c ->
             is_digit c || (c >= 'A' && c <= 'Z'))
         >= 16
      && word_boundary_after s (i + 20)
    then Some (20, redacted)
    else None

  let assignment_keywords = [ "api_key"; "api-key"; "apikey"; "token";
                              "secret"; "password" ]

  (* SECRET_ASSIGNMENT_REGEX: keyword matched case-insensitively
     with api[_-]?key spellings; capture groups $1 keyword as
     written, $2 separator, $3 optional quote. *)
  let match_secret_assignment s i =
    if not (word_boundary_before s i) then None
    else
      let keyword =
        List.find_opt
          (fun kw ->
            match_literal_ci s i kw
            && word_boundary_after s (i + String.length kw))
          assignment_keywords
      in
      match keyword with
      | None -> None
      | Some kw ->
          let j = i + String.length kw in
          let sep_start = j in
          let j = j + count_while s j is_space in
          if j >= String.length s || (s.[j] <> ':' && s.[j] <> '=') then None
          else
            let j = j + 1 in
            let j = j + count_while s j is_space in
            let separator = String.sub s sep_start (j - sep_start) in
            let quote, j =
              if j < String.length s && (s.[j] = '"' || s.[j] = '\'') then
                (String.make 1 s.[j], j + 1)
              else ("", j)
            in
            let value_len =
              count_while s j (fun c ->
                  not (is_space c) && c <> '"' && c <> '\'')
            in
            if value_len < 8 then None
            else
              Some
                ( j + value_len - i,
                  String.sub s i (String.length kw) ^ separator ^ quote
                  ^ redacted )

  (* redact_secrets: bearer, openai, aws, assignment -- in that
     order, each over the previous output. *)
  let redact_secrets input =
    input
    |> replace_all match_bearer
    |> replace_all match_openai_key
    |> replace_all match_aws_key
    |> replace_all match_secret_assignment

  (* redact_command_history whole-text triggers, verbatim. *)
  let command_history_fully_redacted text =
    let lower = lowercase text in
    let args = List.filter (fun a -> a <> "") (split_on ' ' lower) in
    let trimmed_args =
      List.map
        (fun a ->
          let a = if starts_with "'" a || starts_with "\"" a then
              String.sub a 1 (String.length a - 1) else a in
          if ends_with "'" a || ends_with "\"" a then
            String.sub a 0 (String.length a - 1)
          else a)
        args
    in
    contains_sub lower "authorization:"
    || contains_sub lower "cookie:"
    || contains_sub lower "sshpass"
    || contains_sub lower "--password"
    || List.exists (fun a -> a = "--token" || a = "--api-key") trimmed_args
    || contains_sub lower "--user="
    || (contains_sub lower "curl"
        && List.exists
             (fun a ->
               a = "--user" || a = "--cookie" || starts_with "--cookie=" a
               || starts_with "-u" a || starts_with "-b" a)
             args)

  (* Command matcher alternatives, in upstream alternation order:
     credential URL, prefixed token (escape preserved), env-style
     assignment through end of line (assignment preserved). *)
  let match_credential_url s i =
    let scheme_len = count_while s i (fun c -> is_word c || c = '+' || c = '.' || c = '-') in
    if scheme_len = 0 || not (starts_with "://" (String.sub s (i + scheme_len) (min 3 (String.length s - i - scheme_len)))) then
      None
    else
      let auth_start = i + scheme_len + 3 in
      let auth_len =
        count_while s auth_start (fun c ->
            not (is_space c) && c <> '/' && c <> '?' && c <> '#')
      in
      let auth = String.sub s auth_start auth_len in
      if not (contains_sub auth "@") then None
      else
        let rest = count_while s (auth_start + auth_len) (fun c -> not (is_space c)) in
        Some (auth_start + auth_len + rest - i, redacted)

  let token_prefixes = [ "sk-"; "github_pat_"; "ghp_"; "gho_"; "ghu_";
                         "ghs_"; "ghr_" ]

  let match_prefixed_token s i =
    (* escape group: \\[nrt] literal backslash escape, or word
       boundary (zero width). *)
    let escape, j =
      if
        i + 1 < String.length s && s.[i] = '\\'
        && (s.[i + 1] = 'n' || s.[i + 1] = 'r' || s.[i + 1] = 't')
      then (String.sub s i 2, i + 2)
      else if word_boundary_before s i then ("", i)
      else ("", -1)
    in
    if j < 0 then None
    else
      match
        List.find_opt
          (fun p ->
            j + String.length p <= String.length s
            && String.sub s j (String.length p) = p)
          token_prefixes
      with
      | None -> None
      | Some prefix ->
          let body =
            count_while s (j + String.length prefix) (fun c ->
                is_alnum c || c = '_' || c = '-')
          in
          if body < 20 then None
          else Some (j + String.length prefix + body - i, escape ^ redacted)

  let env_assignment_keywords =
    [ "api_key"; "api-key"; "apikey"; "secret_access_key";
      "secret-access-key"; "secretaccesskey"; "auth_token"; "authtoken";
      "token"; "_auth"; "secret"; "pgpassword"; "password" ]

  (* (?:[a-z0-9]+[_-])* prefix segments before the keyword *)
  let match_env_assignment s i =
    if not (word_boundary_before s i) then None
    else
      let rec try_at pos =
        match
          List.find_opt
            (fun kw ->
              match_literal_ci s pos kw
              && word_boundary_after s (pos + String.length kw))
            env_assignment_keywords
        with
        | Some kw -> Some (pos + String.length kw)
        | None ->
            let seg = count_while s pos (fun c -> is_alnum c) in
            if
              seg > 0 && pos + seg < String.length s
              && (s.[pos + seg] = '_' || s.[pos + seg] = '-')
            then try_at (pos + seg + 1)
            else None
      in
      match try_at i with
      | None -> None
      | Some j ->
          let j =
            if j < String.length s && (s.[j] = '"' || s.[j] = '\'') then j + 1
            else j
          in
          let j = j + count_while s j (fun c -> c = ' ' || c = '\t') in
          if j >= String.length s || (s.[j] <> ':' && s.[j] <> '=') then None
          else
            let j = j + 1 in
            let j = j + count_while s j is_space in
            let assignment = String.sub s i (j - i) in
            let value_len =
              count_while s j (fun c -> c <> '\r' && c <> '\n')
            in
            Some (j + value_len - i, assignment ^ redacted)

  let match_command_secret s i =
    match match_credential_url s i with
    | Some _ as v -> v
    | None -> (
        match match_prefixed_token s i with
        | Some _ as v -> v
        | None -> match_env_assignment s i)

  (* redact_command_history: full-redact triggers, then bearer +
     aws, then the command matcher only when the text contains
     one of = : _ or "sk-" (ordinary paths stay untouched). *)
  let redact_command_history text =
    if command_history_fully_redacted text then redacted
    else
      let step = text |> replace_all match_bearer |> replace_all match_aws_key in
      if
        (not (contains_sub step "="))
        && (not (contains_sub step ":"))
        && (not (contains_sub step "_"))
        && not (contains_sub step "sk-")
      then step
      else replace_all match_command_secret step
end

(* ============================================================ *)
(* Schema: app-server-protocol/src/export.rs emitter semantics *)
(* over the transcribed surface (Codex_protocol_surface) and   *)
(* method registry (Codex_methods).  TS/JSON generation rules, *)
(* constant tables and filtering transcribed; file writing is  *)
(* integrator-owned.                                           *)
(* ============================================================ *)

module Schema = struct
  let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
  let ignored_definitions = [ "Option<()>" ]
  let json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]

  let experimental_client_method_dependency_types =
    [ "AwsCredentialType"; "BedrockAwsProfile"; "BedrockEnvironmentCredential";
      "EnvironmentShellInfo"; "EnvironmentStatusKind";
      "FeedbackModelRequestShare"; "GuardianAssessmentOutcome";
      "GuardianRootEvidenceMessage"; "GuardianRootEvidence";
      "RemoteControlClient"; "RemoteControlClientsListOrder";
      "ThreadBackgroundTerminal"; "ThreadGuardianAssessment";
      "ThreadSearchOccurrence"; "ThreadSearchTextRange";
      "TurnSettingsUpdateStatus"; "UserVerificationBiometricType";
      "UserVerificationProof"; "UserVerificationCancellationReason";
      "UserVerificationErrorDetails"; "UserVerificationFailureReason";
      "UserVerificationInvalidRequestReason"; "UserVerificationRpcError";
      "UserVerificationUnavailableReason" ]

  let special_definitions =
    [ "ClientNotification"; "ClientRequest"; "ServerNotification";
      "ServerRequest" ]

  let flat_v2_shared_definitions = [ "ClientRequest"; "ServerNotification" ]

  let v1_client_request_methods =
    [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

  let excluded_server_notification_methods_for_json =
    [ "rawResponseItem/completed"; "rawResponse/completed" ]

  type generate_ts_options = {
    generate_indices : bool;
    ensure_headers : bool;
    run_prettier : bool;
    experimental_api : bool;
  }

  let default_ts_options =
    { generate_indices = true; ensure_headers = true; run_prettier = true;
      experimental_api = false }

  (* generate_ts_with_options sequencing: v2 dir, root exports,
     experimental filtering unless enabled, indices, headers
     (parallel chunks), prettier last. *)
  type ts_step =
    | Ts_ensure_dirs
    | Ts_export_root
    | Ts_export_v2
    | Ts_filter_experimental
    | Ts_generate_indices
    | Ts_ensure_headers
    | Ts_run_prettier

  let ts_plan (o : generate_ts_options) ~prettier_available =
    [ Ts_ensure_dirs; Ts_export_root; Ts_export_v2 ]
    @ (if o.experimental_api then [] else [ Ts_filter_experimental ])
    @ (if o.generate_indices then [ Ts_generate_indices ] else [])
    @ (if o.ensure_headers then [ Ts_ensure_headers ] else [])
    @ if o.run_prettier && prettier_available then [ Ts_run_prettier ] else []

  let header_worker_chunk_size ~file_count ~parallelism =
    let workers = max 1 (min parallelism (max 1 file_count)) in
    (file_count + workers - 1) / workers

  let prepend_header_if_missing contents =
    if starts_with generated_ts_header contents then contents
    else generated_ts_header ^ contents

  (* trim_trailing_line_whitespace *)
  let trim_trailing_line_whitespace text =
    String.concat "\n"
      (List.map
         (fun line ->
           let rec go n =
             if n > 0 && (line.[n - 1] = ' ' || line.[n - 1] = '\t') then
               go (n - 1)
             else n
           in
           String.sub line 0 (go (String.length line)))
         (split_on '\n' text))

  (* generate_index_ts: sorted export lines, header first. *)
  let index_ts_contents module_names =
    generated_ts_header
    ^ String.concat ""
        (List.map
           (fun name -> Printf.sprintf "export * from \"./%s\";\n" name)
           (List.sort String.compare module_names))

  (* Namespace handling: "v2::ThreadStartParams" splits into
     namespace v2 + logical name; refs rewrite to
     #/definitions/{namespace}/{name} or flat #/definitions/{name}
     for shared definitions. *)
  let split_namespace name =
    match split_on ':' name with
    | [ ns; ""; logical ] -> (Some ns, logical)
    | _ -> (None, name)

  let definition_ref ~flat name =
    let ns, logical = split_namespace name in
    if flat || List.mem logical flat_v2_shared_definitions then
      "#/definitions/" ^ logical
    else
      match ns with
      | Some ns -> "#/definitions/" ^ ns ^ "/" ^ logical
      | None -> "#/definitions/" ^ logical

  let rewrite_ref_prefix ~from_prefix ~to_prefix ref_ =
    if starts_with from_prefix ref_ then
      to_prefix
      ^ String.sub ref_ (String.length from_prefix)
          (String.length ref_ - String.length from_prefix)
    else ref_

  (* to_pascal_case for discriminator titles *)
  let to_pascal_case s =
    let buf = Buffer.create (String.length s) in
    let capitalize = ref true in
    String.iter
      (fun c ->
        if c = '_' || c = '-' || c = ' ' || c = '/' then capitalize := true
        else if !capitalize then begin
          Buffer.add_char buf (Char.uppercase_ascii c);
          capitalize := false
        end
        else Buffer.add_char buf c)
      s;
    Buffer.contents buf

  let discriminator_keys = [ "type"; "method"; "kind" ]

  (* keep_enum_open_ended: string enums gain a catch-all so older
     clients tolerate new variants. *)
  let keep_enum_open_ended variants =
    J.obj
      [ ("anyOf",
         J.Array
           [ J.obj [ ("enum", J.Array (List.map J.str variants)) ];
             J.obj [ ("type", J.str "string") ] ]) ]

  (* Emitted definition for one surface entry: structs become
     object schemas over camelCase field names, enums become
     open-ended string enums over variant names. *)
  let camel_case snake =
    let buf = Buffer.create (String.length snake) in
    let upper = ref false in
    String.iter
      (fun c ->
        if c = '_' then upper := true
        else if !upper then begin
          Buffer.add_char buf (Char.uppercase_ascii c);
          upper := false
        end
        else Buffer.add_char buf c)
      snake;
    Buffer.contents buf

  let definition_of_entry (e : Codex_protocol_surface.entry) =
    match e.Codex_protocol_surface.kind with
    | Codex_protocol_surface.Struct ->
        J.obj
          [ ("title", J.str e.Codex_protocol_surface.name);
            ("type", J.str "object");
            ( "properties",
              J.obj
                (List.map
                   (fun f -> (camel_case f, J.obj []))
                   e.Codex_protocol_surface.fields) ) ]
    | Codex_protocol_surface.Enum ->
        let base = keep_enum_open_ended e.Codex_protocol_surface.fields in
        (match base with
         | J.Object fields ->
             J.obj (("title", J.str e.Codex_protocol_surface.name) :: fields)
         | _ -> base)

  (* build_schema_bundle / build_flat_v2_schema over the surface:
     ignored definitions dropped, v1 types only via allowlist,
     experimental dependency types dropped unless experimental. *)
  let bundle_definitions ~experimental_api ~flat =
    Codex_protocol_surface.entries
    |> List.filter (fun e ->
           not (List.mem e.Codex_protocol_surface.name ignored_definitions))
    |> List.filter (fun e ->
           experimental_api
           || not
                (List.mem e.Codex_protocol_surface.name
                   experimental_client_method_dependency_types))
    |> List.map (fun e ->
           ( definition_ref ~flat e.Codex_protocol_surface.name,
             definition_of_entry e ))

  (* Method variant pruning for JSON: v1 client methods and
     excluded server notifications are stripped; experimental
     methods are pruned unless experimental_api. *)
  let json_client_methods ~experimental_api =
    Codex_methods.client_requests
    |> List.filter (fun (m : Codex_methods.client_request) ->
           not (List.mem m.Codex_methods.wire v1_client_request_methods))
    |> List.filter (fun (m : Codex_methods.client_request) ->
           experimental_api || m.Codex_methods.experimental = None)
    |> List.map (fun (m : Codex_methods.client_request) ->
           m.Codex_methods.wire)

  let json_server_notification_methods ~experimental_api =
    Codex_methods.server_notifications
    |> List.filter (fun (m : Codex_methods.server_notification) ->
           not
             (List.mem m.Codex_methods.wire
                excluded_server_notification_methods_for_json))
    |> List.filter (fun (m : Codex_methods.server_notification) ->
           experimental_api || m.Codex_methods.experimental = None)
    |> List.map (fun (m : Codex_methods.server_notification) ->
           m.Codex_methods.wire)

  (* add_server_notification_emitted_at_to_json_schema *)
  let emitted_at_property =
    ("emittedAtMs", J.obj [ ("type", J.str "integer") ])

  let annotate_server_notification schema =
    match schema with
    | J.Object fields -> (
        match List.assoc_opt "properties" fields with
        | Some (J.Object props) ->
            J.obj
              (List.map
                 (fun (k, v) ->
                   if k = "properties" then
                     (k, J.obj (props @ [ emitted_at_property ]))
                   else (k, v))
                 fields)
        | _ -> J.obj (fields @ [ ("properties", J.obj [ emitted_at_property ]) ]))
    | _ -> schema

  (* write_pretty_json: 2-space indent, trailing newline.  Local
     pretty printer over Codex_json (serde_json::to_string_pretty
     shape). *)
  let rec pretty_json indent = function
    | J.Object [] -> "{}"
    | J.Array [] -> "[]"
    | J.Object fields ->
        let pad = String.make (indent + 2) ' ' in
        let close_pad = String.make indent ' ' in
        "{\n"
        ^ String.concat ",\n"
            (List.map
               (fun (k, v) ->
                 pad ^ J.to_string (J.str k) ^ ": "
                 ^ pretty_json (indent + 2) v)
               fields)
        ^ "\n" ^ close_pad ^ "}"
    | J.Array items ->
        let pad = String.make (indent + 2) ' ' in
        let close_pad = String.make indent ' ' in
        "[\n"
        ^ String.concat ",\n"
            (List.map (fun v -> pad ^ pretty_json (indent + 2) v) items)
        ^ "\n" ^ close_pad ^ "]"
    | scalar -> J.to_string scalar

  let write_pretty_json value = pretty_json 0 value ^ "\n"

  (* Numbered-definition collision detection: "Foo1"/"Foo2"
     siblings from schemars disambiguation. *)
  let numbered_collision names =
    let base name =
      let rec strip n =
        if n > 0 && is_digit name.[n - 1] then strip (n - 1) else n
      in
      String.sub name 0 (strip (String.length name))
    in
    let rec go = function
      | [] -> []
      | name :: rest ->
          if List.exists (fun other -> base other = base name && other <> name) rest
          then name :: go rest
          else go rest
    in
    go names
end

(* ============================================================ *)
(* Thread_turn: thread_processor.rs + turn_processor.rs handler *)
(* body depth -- validation order, limits, error maps and       *)
(* sequencing for the core thread/turn methods.  Core execution *)
(* stays behind the integrator hook (codex_thread_store).       *)
(* ============================================================ *)

module Thread_turn = struct
  let thread_list_default_limit = 25
  let thread_list_max_limit = 100
  let thread_list_max_filter_ids = 100
  let thread_items_max_limit = 100

  let clamp_list_limit requested =
    match requested with
    | None -> thread_list_default_limit
    | Some n -> max 1 (min thread_list_max_limit n)

  let check_filter_ids ids =
    if List.length ids <= thread_list_max_filter_ids then Ok ()
    else
      Error
        (R.invalid_request
           (Printf.sprintf "thread/list accepts at most %d filter ids"
              thread_list_max_filter_ids))

  (* load_thread errors, verbatim (both processors). *)
  let invalid_thread_id_error err =
    R.invalid_request (Printf.sprintf "invalid thread id: %s" err)

  let thread_not_found_error thread_id =
    R.invalid_request (Printf.sprintf "thread not found: %s" thread_id)

  let invalid_session_id_error err =
    R.invalid_request (Printf.sprintf "invalid session id: %s" err)

  (* image_url.rs remote-image gate *)
  let remote_image_url_error =
    "remote image URLs are not supported; use an inline data URL instead"

  (* split_once(':') scheme check, case-insensitive *)
  let is_remote_image_url url =
    match split_on ':' url with
    | scheme :: _ :: _ ->
        let scheme = lowercase scheme in
        scheme = "http" || scheme = "https"
    | _ -> false

  let validate_image_urls urls =
    if List.exists is_remote_image_url urls then
      Error (R.invalid_request remote_image_url_error)
    else Ok ()

  (* parse_injected_items per-item wording *)
  let injected_item_error ~index err =
    R.invalid_request
      (Printf.sprintf "items[%d] is not a valid response item: %s" index err)

  (* validate_v2_input_limit / input_too_large_error *)
  let max_input_chars = 1 lsl 20

  let input_too_large_error actual_chars =
    { R.code = R.invalid_params_error_code;
      message =
        Printf.sprintf "Input exceeds the maximum length of %d characters."
          max_input_chars;
      data =
        Some
          (J.obj
             [ ("input_error_code", J.str R.input_too_large_error_code);
               ("max_chars", J.int max_input_chars);
               ("actual_chars", J.int actual_chars) ]) }

  let validate_input_limit total_chars =
    if total_chars <= max_input_chars then Ok ()
    else Error (input_too_large_error total_chars)

  (* turn_start_inner validation order: toolOutput name, image
     urls, input limit, then settings overrides. *)
  let tool_output_name_error =
    R.invalid_request "`toolOutput.name` must not be empty"

  let turn_start_validation ~tool_output_name ~image_urls ~input_chars =
    match tool_output_name with
    | Some "" -> Error tool_output_name_error
    | _ -> (
        match validate_image_urls image_urls with
        | Error _ as e -> e
        | Ok () -> validate_input_limit input_chars)

  (* review_request_from_target validation, verbatim *)
  type review_target =
    | Review_uncommitted
    | Review_base_branch of string
    | Review_commit of string
    | Review_custom of string

  let validate_review_target = function
    | Review_uncommitted -> Ok ()
    | Review_base_branch branch ->
        if trim branch = "" then
          Error (R.invalid_request "branch must not be empty")
        else Ok ()
    | Review_commit sha ->
        if trim sha = "" then Error (R.invalid_request "sha must not be empty")
        else Ok ()
    | Review_custom instructions ->
        if trim instructions = "" then
          Error (R.invalid_request "instructions must not be empty")
        else Ok ()

  (* build_review_turn shape: userMessage item id == turn id,
     items_view NotLoaded, status InProgress. *)
  let review_turn_json ~turn_id ~display_text =
    J.obj
      [ ("id", J.str turn_id);
        ( "items",
          J.Array
            [ J.obj
                [ ("type", J.str "userMessage"); ("id", J.str turn_id);
                  ( "content",
                    J.Array
                      [ J.obj
                          [ ("type", J.str "text");
                            ("text", J.str display_text);
                            ("textElements", J.Array []) ] ] ) ] ] );
        ("itemsView", J.str "notLoaded"); ("status", J.str "inProgress") ]

  (* Settings-override conflicts (build_thread_settings_overrides) *)
  let sandbox_writable_roots_error =
    R.invalid_request
      "sandboxPolicy.writableRoots requires one selected environment"

  let invalid_sandbox_policy_error err =
    R.invalid_request (Printf.sprintf "invalid sandboxPolicy: %s" err)

  let invalid_thread_settings_override_error err =
    R.invalid_request
      (Printf.sprintf "invalid thread settings override: %s" err)

  (* Core-submit error maps, verbatim prefixes. *)
  type core_error = Core_invalid_request of string | Core_other of string

  let map_submit_turn_input_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error (Printf.sprintf "failed to submit turn input: %s" m)

  let map_update_thread_settings_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error
          (Printf.sprintf "failed to update thread settings: %s" m)

  let thread_settings_no_reply_error =
    R.internal_error "thread settings operation ended before replying"

  let map_inject_items_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error
          (Printf.sprintf "failed to inject response items: %s" m)

  let map_submit_turn_settings_error err =
    R.internal_error (Printf.sprintf "failed to submit turn settings: %s" err)

  let turn_settings_no_reply_error =
    R.internal_error "turn settings operation ended before replying"

  (* thread_processor handler validations, verbatim *)
  let thread_name_empty_error =
    R.invalid_request "thread name must not be empty"

  let validate_thread_name name =
    if trim name = "" then Error thread_name_empty_error else Ok ()

  let section_id_empty_error = R.invalid_request "sectionId must not be empty"

  let validate_section_move ~section_id =
    if trim section_id = "" then Error section_id_empty_error else Ok ()

  let invalid_before_thread_id_error err =
    R.invalid_request (Printf.sprintf "invalid before thread id: %s" err)

  let project_id_empty_error = R.invalid_request "projectId must not be empty"

  let project_not_found_error project_id =
    R.invalid_request (Printf.sprintf "project not found: %s" project_id)

  let read_project_failed_error err =
    R.internal_error (Printf.sprintf "failed to read project: %s" err)

  let git_info_empty_error =
    R.invalid_request "gitInfo must include at least one field"

  let git_info_origin_error =
    R.invalid_request "gitInfo.originUrl must be a valid Git remote"

  let field_must_not_be_empty_error name =
    R.invalid_request (Printf.sprintf "%s must not be empty" name)

  let sample_requires_loaded_source_error =
    R.invalid_request "thread/sample requires a loaded source"

  let image_unavailable_error = R.invalid_request "image is unavailable"

  let image_read_worker_failed_error =
    R.internal_error "image read worker failed"

  let image_reference_worker_failed_error =
    R.internal_error "image reference worker failed"

  let thread_startup_no_reply_error =
    R.internal_error "thread startup task stopped before completing"

  let create_thread_failed_error = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error (Printf.sprintf "error creating thread: %s" m)

  let stage_metadata_failed_error ~operation = function
    | Core_invalid_request m -> R.invalid_request m
    | Core_other m ->
        R.internal_error
          (Printf.sprintf "failed to stage %s metadata: %s" operation m)

  (* Handler sequencing plans (order upstream bodies run):
     turn/start validates, resolves settings, submits core op,
     records recency in background; steer validates the active
     turn before submit; interrupt registers before the listener
     can consume the terminal event. *)
  type turn_step =
    | Validate_input
    | Resolve_settings_overrides
    | Submit_core_op
    | Record_recency_background
    | Register_interrupt
    | Await_terminal_event

  let turn_start_plan =
    [ Validate_input; Resolve_settings_overrides; Submit_core_op;
      Record_recency_background ]

  let turn_steer_plan =
    [ Validate_input; Submit_core_op; Record_recency_background ]

  let turn_interrupt_plan = [ Register_interrupt; Await_terminal_event ]

  type thread_step =
    | Load_thread
    | Ensure_listener
    | Apply_settings
    | Persist_rollout
    | Notify_thread_started
    | Drain_background_tasks
    | Clear_listeners
    | Shutdown_threads

  let thread_start_plan =
    [ Load_thread; Ensure_listener; Apply_settings; Persist_rollout;
      Notify_thread_started ]

  let thread_shutdown_plan =
    [ Drain_background_tasks; Clear_listeners; Shutdown_threads ]

  (* normalize_thread_turns_status / items view application *)
  let normalize_turn_status = function
    | "inProgress" | "completed" | "interrupted" | "failed" as s -> s
    | _ -> "completed"

  type items_view = Not_loaded | Summary | Full

  let apply_items_view view items =
    match view with
    | Not_loaded -> []
    | Summary | Full -> items

  (* Resume initial turns page sizing *)
  let thread_turns_page_size ~requested =
    match requested with
    | None -> thread_list_default_limit
    | Some n -> max 1 (min thread_items_max_limit n)
end
