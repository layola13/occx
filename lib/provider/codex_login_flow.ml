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
module U = Codex_encoding_utilities
module T = Codex_transport

(* ---------- shared HTTP send via sqrequest ---------- *)

let send_http req = T.Sqrequest_transport.send req

let post_form_with send url form =
  send
    {
      T.meth = "POST";
      url;
      headers = [ ("content-type", "application/x-www-form-urlencoded") ];
      body = Some form;
    }

let post_json_with send url json =
  send
    {
      T.meth = "POST";
      url;
      headers = [ ("content-type", "application/json") ];
      body = Some (J.to_string json);
    }

let get_with_headers url headers =
  send_http { T.meth = "GET"; url; headers; body = None }

let post_form url form = post_form_with send_http url form
let post_json url json = post_json_with send_http url json

(* ---------- oauth/error.rs surface ---------- *)

(* ---------- oauth/error.rs + oauth/diagnostics.rs ---------- *)

type error_body_limit = Unlimited | Bytes of int

(* TokenErrorDetail: error_code is the issuer's unmodified
   code (recovery classification); diagnostic_code /
   error_message / display_message are secret-redacted. *)
type token_error_detail = {
  detail_error_code : string option;
  detail_diagnostic_code : string option;
  detail_error_message : string option;
  detail_display_message : string;
}

(* nonempty_text: value.trim() is Rust Unicode White_Space
   trim, and the untrimmed value is kept. *)
let nonempty_text = function
  | Some (J.Str v) when U.trim v <> "" -> Some v
  | _ -> None

(* TokenErrorDetail::parse: display_code = error (string) or
   error.code; code falls back to top-level code for recovery
   only; message = error_description or error.message;
   display = message or display_code or trimmed body or
   "unknown error". Redaction runs before any display limit. *)
let parse_token_error_detail ~secrets body =
  let trimmed = U.trim body in
  let parsed = match J.of_string trimmed with Ok j -> Some j | Error _ -> None in
  let get key = Option.bind parsed (fun j -> J.get key j) in
  let nested key =
    match get "error" with Some err -> J.get key err | None -> None
  in
  let display_code =
    match nonempty_text (get "error") with
    | Some _ as v -> v
    | None -> nonempty_text (nested "code")
  in
  let code =
    match display_code with
    | Some _ as v -> v
    | None -> nonempty_text (get "code")
  in
  let message =
    match nonempty_text (get "error_description") with
    | Some _ as v -> v
    | None -> nonempty_text (nested "message")
  in
  let display =
    match message with
    | Some v -> v
    | None -> (
        match display_code with
        | Some v -> v
        | None -> if trimmed = "" then "unknown error" else trimmed)
  in
  {
    detail_error_code = code;
    detail_diagnostic_code =
      Option.map (fun v -> U.redact_request_secrets v secrets) code;
    detail_error_message =
      Option.map (fun v -> U.redact_request_secrets v secrets) message;
    detail_display_message = U.redact_request_secrets display secrets;
  }

let token_error_detail_display detail = detail.detail_display_message

let token_error_detail_debug detail =
  let opt = function None -> "None" | Some v -> Printf.sprintf "Some(%S)" v in
  Printf.sprintf "TokenErrorDetail { error_code: %s, error_message: %s, .. }"
    (opt detail.detail_diagnostic_code)
    (opt detail.detail_error_message)

type token_rejection = {
  rejection_status : int;
  rejection_request_id : string option;
  rejection_detail : token_error_detail;
  rejection_body_read_error : string option;
  rejection_body_read_policy_denied : bool;
}

(* TokenRejection Display *)
let token_rejection_to_string rejection =
  Printf.sprintf "token endpoint returned status %s: %s%s"
    (U.http_status_display rejection.rejection_status)
    (token_error_detail_display rejection.rejection_detail)
    (match rejection.rejection_request_id with
     | Some id -> Printf.sprintf " (request id: %s)" id
     | None -> "")

(* CodexHeaderMap::preferred_request_id or cf-ray; empty IDs
   are absent (request_id_value); the value is secret-redacted
   then truncated to 128 chars. *)
let rejection_request_id ~secrets headers =
  let get name =
    List.find_map
      (fun (k, v) ->
        if String.lowercase_ascii k = name && v <> "" then Some v else None)
      headers
  in
  let raw =
    match get "x-request-id" with
    | Some _ as v -> v
    | None -> (
        match get "x-oai-request-id" with
        | Some _ as v -> v
        | None -> (
            match get "x-openai-request-id" with
            | Some _ as v -> v
            | None -> (
                match get "x-ms-request-id" with
                | Some _ as v -> v
                | None -> get "cf-ray")))
  in
  Option.map
    (fun v -> U.utf8_take_chars 128 (U.redact_request_secrets v secrets))
    raw

(* ErrorBodyLimit::Bytes over response chunks: a chunk that
   would exceed the limit omits the body entirely (an echoed
   credential must not be cut into a redaction-evading
   prefix); the kept body is lossy UTF-8. *)
let apply_error_body_limit limit chunks =
  match limit with
  | Unlimited -> Ok (String.concat "" chunks)
  | Bytes limit ->
      let rec go kept kept_len = function
        | [] -> Ok (U.utf8_lossy (String.concat "" (List.rev kept)))
        | chunk :: rest ->
            if String.length chunk <= limit - kept_len then
              go (chunk :: kept) (kept_len + String.length chunk) rest
            else Ok ""
      in
      go [] 0 chunks

(* TokenRejection::from_response over an already-read body.
   A body-read error keeps the status, parses the empty body
   and carries the URL-redacted transport error; a policy
   denial is flagged for callers that surface it directly
   (manager.rs / server.rs body_read_error arms). *)
let token_rejection_of_response ~secrets ~limit ~status ~headers body_result =
  let request_id = rejection_request_id ~secrets headers in
  match body_result with
  | Ok body ->
      let body =
        match apply_error_body_limit limit [ body ] with
        | Ok b -> b
        | Error _ -> ""
      in
      {
        rejection_status = status;
        rejection_request_id = request_id;
        rejection_detail = parse_token_error_detail ~secrets body;
        rejection_body_read_error = None;
        rejection_body_read_policy_denied = false;
      }
  | Error (message, policy_denied) ->
      {
        rejection_status = status;
        rejection_request_id = request_id;
        rejection_detail = parse_token_error_detail ~secrets "";
        rejection_body_read_error = Some message;
        rejection_body_read_policy_denied = policy_denied;
      }

type oauth_error =
  | Rejected of { status : int; body : string }
  | Transport_error of string
  | Invalid_response

(* oauth/error.rs Display: Transport wraps the (URL-redacted)
   HTTP error, InvalidResponse is fixed wording that cannot
   leak a token through a decoder source chain, Rejected is
   the TokenRejection Display below. The legacy {status;body}
   shape is kept for existing callers; token_rejection_of_*
   builds the full upstream record. *)
let oauth_error_to_string = function
  | Rejected { status; body } ->
      Printf.sprintf "token endpoint returned status %s: %s"
        (U.http_status_display status)
        (token_error_detail_display (parse_token_error_detail ~secrets:[] body))
  | Transport_error msg -> "OAuth token request failed: " ^ msg
  | Invalid_response -> "OAuth token response is invalid"

let oauth_error_debug = function
  | Rejected { status; body } ->
      let detail = parse_token_error_detail ~secrets:[] body in
      Printf.sprintf
        "Rejected(TokenRejection { status: %s, request_id: None, detail: %s, \
         body_read_error: None })"
        (U.http_status_display status)
        (token_error_detail_debug detail)
  | Transport_error msg -> Printf.sprintf "Transport(%S)" msg
  | Invalid_response -> "InvalidResponse"

(* server.rs is_missing_codex_entitlement_error /
   oauth_callback_error_message, verbatim. *)
let is_missing_codex_entitlement_error code description =
  code = "access_denied"
  &&
  match description with
  | Some d ->
      U.contains_substring (String.lowercase_ascii d)
        "missing_codex_entitlement"
  | None -> false

let oauth_callback_error_message code description =
  if is_missing_codex_entitlement_error code description then
    "Codex is not enabled for your workspace. Contact your workspace \
     administrator to request access to Codex."
  else
    match description with
    | Some d when String.trim d <> "" -> "Sign-in failed: " ^ d
    | _ -> "Sign-in failed: " ^ code

let html_escape input =
  let buf = Buffer.create (String.length input) in
  String.iter
    (fun c ->
      match c with
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | '"' -> Buffer.add_string buf "&quot;"
      | '\'' -> Buffer.add_string buf "&#39;"
      | c -> Buffer.add_char buf c)
    input;
  Buffer.contents buf

(* render_login_error_page: LOGIN_ERROR_PAGE_TEMPLATE is
   assets/error.html with {{error_title}}/{{error_message}}/
   {{error_code}}/{{error_description}}/{{error_help}} slots;
   every dynamic field is HTML-escaped. login_error_response
   serves it as ResponseAndExit, i.e. HTTP 200 with
   Content-Type text/html; charset=utf-8. *)
let render_login_error_page ~message ~error_code ~error_description =
  let code = Option.value error_code ~default:"unknown_error" in
  let title, display_message, display_description, help_text =
    if is_missing_codex_entitlement_error code error_description then
      ( "You do not have access to Codex",
        "This account is not currently authorized to use Codex in this \
         workspace.",
        "Contact your workspace administrator to request access to Codex.",
        "Contact your workspace administrator to get access to Codex, \
         then return to Codex and try again." )
    else
      ( "Sign-in could not be completed",
        message,
        Option.value error_description ~default:message,
        "Return to Codex to retry, switch accounts, or contact your \
         workspace admin if access is restricted." )
  in
  let page = Codex_login_pages.error_html in
  let page = U.replace_all page "{{error_title}}" (html_escape title) in
  let page =
    U.replace_all page "{{error_message}}" (html_escape display_message)
  in
  let page = U.replace_all page "{{error_code}}" (html_escape code) in
  let page =
    U.replace_all page "{{error_description}}"
      (html_escape display_description)
  in
  U.replace_all page "{{error_help}}" (html_escape help_text)

(* ---------- token exchange / obtain api key / refresh ---------- *)

(* serde derive struct decode shared by the login token wire
   shapes below: the body must be an object, a duplicated known
   field fails the whole decode (unknown fields, duplicated or
   not, are ignored), a required String must be present and a
   string, and an Option<String> is absent/null -> None but a
   present wrong-typed value fails instead of masking to None. *)
let serde_token_fields known body =
  match J.of_string body with
  | Ok (J.Obj fields) ->
      if
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          known
      then None
      else Some fields
  | _ -> None

let serde_required_string fields name =
  match List.assoc_opt name fields with Some (J.Str v) -> Some v | _ -> None

(* Outer None = decode failure; inner None = absent/null. *)
let serde_optional_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Some None
  | Some (J.Str v) -> Some (Some v)
  | Some _ -> None

type exchanged_tokens = {
  id_token : string;
  access_token : string;
  refresh_token : string;
}

(* server.rs ExchangedTokens: three required Strings. *)
let parse_exchanged_tokens body =
  match
    serde_token_fields [ "id_token"; "access_token"; "refresh_token" ] body
  with
  | Some fields -> (
      match
        ( serde_required_string fields "id_token",
          serde_required_string fields "access_token",
          serde_required_string fields "refresh_token" )
      with
      | Some id_token, Some access_token, Some refresh_token ->
          Ok { id_token; access_token; refresh_token }
      | _ -> Error Invalid_response)
  | None -> Error Invalid_response

(* server.rs obtain_api_key ExchangeResp: one required String. *)
let parse_api_key_exchange_response body =
  match J.of_string body with
  | Error e -> Error e
  | Ok _ -> (
      match serde_token_fields [ "access_token" ] body with
      | Some fields -> (
          match serde_required_string fields "access_token" with
          | Some key -> Ok key
          | None ->
              Error "api key exchange response missing access_token")
      | None -> Error "api key exchange response missing access_token")

let exchange_code_for_tokens_send ~send ~issuer ~client_id ~redirect_uri
    ~pkce ~code =
  let endpoint = A.token_endpoint_of_issuer issuer in
  let form = A.token_exchange_form ~client_id ~redirect_uri ~pkce ~code in
  match post_form_with send endpoint form with
  | Error msg -> Error (Transport_error msg)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        parse_exchanged_tokens resp.T.body
      else Error (Rejected { status = resp.T.status; body = resp.T.body })

let exchange_code_for_tokens ~issuer ~client_id ~redirect_uri ~pkce ~code =
  exchange_code_for_tokens_send ~send:send_http ~issuer ~client_id
    ~redirect_uri ~pkce ~code

(* exchange_code_for_tokens system-proxy fallback (server.rs):
   only a connect failure may retry the one-time code POST, and
   only when the route allows system-proxy fallback and no
   redirect was observed (a redirect means the original POST
   reached the server and may have consumed the code). The
   fallback attempt bounds connection establishment at 10s; a
   response timeout must never cause another token POST. The
   sqrequest engine owns proxy selection, so this is the
   decision the wiring consults. *)
let code_exchange_connect_timeout_secs = 10.0

type code_exchange_failure =
  | Exchange_connect_failed
  | Exchange_timed_out
  | Exchange_rejected
  | Exchange_invalid_response
  | Exchange_other_transport

let code_exchange_should_retry_with_system_proxy ~failure
    ~allows_system_proxy_fallback ~redirect_observed =
  failure = Exchange_connect_failed && allows_system_proxy_fallback
  && not redirect_observed

(* exchange_code_for_tokens over injectable direct/proxy send
   seams (server.rs): the one-time code POST is retried through
   the system proxy only on a connect failure with fallback
   allowed and no redirect observed; an HTTP response, a
   timeout, or a transport failure after the POST was sent
   never replays the code.  The send seam reports the typed
   failure class reqwest would expose as is_connect/is_timeout;
   redirect following and its method rewriting stay in the
   transport, which records redirect_observed. *)
let exchange_code_for_tokens_with_send ~send ~proxy_send
    ~allows_system_proxy_fallback ~redirect_observed ~issuer ~client_id
    ~redirect_uri ~pkce ~code =
  let endpoint = A.token_endpoint_of_issuer issuer in
  let form = A.token_exchange_form ~client_id ~redirect_uri ~pkce ~code in
  let attempt send =
    match
      send
        {
          T.meth = "POST";
          url = endpoint;
          headers = [ ("content-type", "application/x-www-form-urlencoded") ];
          body = Some form;
        }
    with
    | Error (failure, msg) -> Error (failure, Transport_error msg)
    | Ok resp ->
        if resp.T.status >= 200 && resp.T.status < 300 then
          match parse_exchanged_tokens resp.T.body with
          | Ok tokens -> Ok tokens
          | Error err -> Error (Exchange_invalid_response, err)
        else
          Error
            ( Exchange_rejected,
              Rejected { status = resp.T.status; body = resp.T.body } )
  in
  match attempt send with
  | Ok tokens -> Ok tokens
  | Error (failure, err) ->
      if
        code_exchange_should_retry_with_system_proxy ~failure
          ~allows_system_proxy_fallback
          ~redirect_observed:!redirect_observed
      then
        match attempt proxy_send with
        | Ok tokens -> Ok tokens
        | Error (_, err) -> Error err
      else Error err

(* urlencoding::encode: unreserved [A-Za-z0-9-_.~] literal,
   everything else %XX (space is %20, not '+'). Distinct from
   the form/query_pairs encoding in U.encode_query. *)
let urlencoding_encode s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '-' | '_' | '.' | '~' ->
          Buffer.add_char buf c
      | c -> Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    s;
  Buffer.contents buf

(* obtain_api_key: RFC 8693 token exchange for an API key,
   best-effort (caller ignores failure). *)
let obtain_api_key_with_send ~send ~issuer ~client_id ~id_token =
  let endpoint = A.token_endpoint_of_issuer issuer in
  let form =
    String.concat "&"
      (List.map
         (fun (k, v) -> k ^ "=" ^ urlencoding_encode v)
         [
           ("grant_type", "urn:ietf:params:oauth:grant-type:token-exchange");
           ("client_id", client_id);
           ("requested_token", "openai-api-key");
        ("subject_token", id_token);
           ("subject_token_type", "urn:ietf:params:oauth:token-type:id_token");
         ])
  in
  match post_form_with send endpoint form with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        parse_api_key_exchange_response resp.T.body
      else
        Error
          (Printf.sprintf "api key exchange failed with status %s"
             (U.http_status_display resp.T.status))

let obtain_api_key ~issuer ~client_id ~id_token =
  obtain_api_key_with_send ~send:send_http ~issuer ~client_id ~id_token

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

(* manager.rs RefreshResponse: three Option<String> fields;
   absent/null merge as None, a present wrong-typed or
   duplicated known field fails the whole response. *)
let parse_refresh_response body =
  match
    serde_token_fields [ "id_token"; "access_token"; "refresh_token" ] body
  with
  | Some fields -> (
      match
        ( serde_optional_string fields "id_token",
          serde_optional_string fields "access_token",
          serde_optional_string fields "refresh_token" )
      with
      | Some id_token, Some access_token, Some refresh_token ->
          Ok { id_token; access_token; refresh_token }
      | _ -> Error Invalid_response)
  | None -> Error Invalid_response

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
        parse_refresh_response resp.T.body
      else Error (Rejected { status = resp.T.status; body = resp.T.body })

let refresh_tokens ~provenance ~client_id ~refresh_token =
  refresh_tokens_with ~send:send_http ~provenance ~client_id ~refresh_token

(* Error code of a refresh rejection body, for permanence
   classification (manager.rs rejection.detail.error_code()). *)
let refresh_rejection_code body =
  (parse_token_error_detail ~secrets:[] body).detail_error_code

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

(* ---------- oauth/client.rs exchange + caller classification ---------- *)

type token_encoding = Form_encoding | Json_encoding

type token_endpoint = {
  endpoint_url : string;
  endpoint_client_id : string;
  endpoint_encoding : token_encoding;
  endpoint_timeout_seconds : int option;
  endpoint_error_body_limit : error_body_limit;
}

(* ChatGPT refresh endpoint (manager.rs): JSON, 45s, unlimited
   error body. Authorization-code exchange (server.rs): form,
   no timeout, unlimited. Gateway oauth_session: form, 20s,
   8KiB error-body limit. *)
let chatgpt_refresh_endpoint ~url ~client_id =
  {
    endpoint_url = url;
    endpoint_client_id = client_id;
    endpoint_encoding = Json_encoding;
    endpoint_timeout_seconds = Some 45;
    endpoint_error_body_limit = Unlimited;
  }

let authorization_code_endpoint ~url ~client_id =
  {
    endpoint_url = url;
    endpoint_client_id = client_id;
    endpoint_encoding = Form_encoding;
    endpoint_timeout_seconds = None;
    endpoint_error_body_limit = Unlimited;
  }

let gateway_oauth_endpoint ~url ~client_id =
  {
    endpoint_url = url;
    endpoint_client_id = client_id;
    endpoint_encoding = Form_encoding;
    endpoint_timeout_seconds = Some 20;
    endpoint_error_body_limit = Bytes (8 * 1024);
  }

type oauth_exchange_error =
  | Exchange_transport of string
  | Exchange_invalid_response
  | Exchange_rejected of token_rejection

let oauth_exchange_error_to_string = function
  | Exchange_transport msg -> "OAuth token request failed: " ^ msg
  | Exchange_invalid_response -> "OAuth token response is invalid"
  | Exchange_rejected rejection -> token_rejection_to_string rejection

(* OAuthClient::exchange over the sqrequest send seam
   (transport reuse: Codex_transport). A policy denial while
   decoding a success body stays Transport; any other decode
   failure is InvalidResponse so token values cannot leak
   through decoder errors. [decode] returns Error `Policy or
   `Invalid. *)
let oauth_exchange ~send ~(endpoint : token_endpoint) ~parameters ~secrets
    ~decode =
  let body, content_type =
    match endpoint.endpoint_encoding with
    | Form_encoding ->
        (U.encode_query parameters, "application/x-www-form-urlencoded")
    | Json_encoding ->
        let sorted =
          List.sort (fun (a, _) (b, _) -> String.compare a b) parameters
        in
        ( J.to_string (J.obj (List.map (fun (k, v) -> (k, J.str v)) sorted)),
          "application/json" )
  in
  let req =
    {
      T.meth = "POST";
      url = endpoint.endpoint_url;
      headers = [ ("content-type", content_type) ];
      body = Some body;
    }
  in
  match send req with
  | Error msg -> Error (Exchange_transport msg)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        match decode resp.T.body with
        | Ok value -> Ok value
        | Error `Policy msg -> Error (Exchange_transport msg)
        | Error `Invalid -> Error Exchange_invalid_response
      else
        Error
          (Exchange_rejected
             (token_rejection_of_response ~secrets
                ~limit:endpoint.endpoint_error_body_limit
                ~status:resp.T.status ~headers:resp.T.headers
                (Ok resp.T.body)))

(* exchange_code grant: secrets are the code and verifier. *)
let oauth_exchange_code ~send ~endpoint ~code ~redirect_uri ~pkce ~resource
    ~decode =
  oauth_exchange ~send ~endpoint
    ~parameters:
      (A.authorization_code_parameters ~client_id:endpoint.endpoint_client_id
         ~redirect_uri ~pkce ~code ~resource)
    ~secrets:[ code; pkce.A.code_verifier ] ~decode

(* refresh grant: the refresh token is the only secret. *)
let oauth_refresh ~send ~endpoint ~refresh_token ~resource ~refresh_reason
    ~decode =
  oauth_exchange ~send ~endpoint
    ~parameters:
      (A.refresh_parameters ~client_id:endpoint.endpoint_client_id
         ~refresh_token ~resource ~refresh_reason)
    ~secrets:[ refresh_token ] ~decode

(* request_chatgpt_token_refresh outcome classification:
   a policy body-read denial surfaces directly; 401, a known
   refresh-token failure code, or invalid_grant on 400 is
   Permanent; other rejections are Transient with
   "Failed to refresh token: {status}"; transport and
   invalid-response are Transient. No retry loop lives here:
   retrying is the unauthorized-recovery state machine's job
   (Codex_unauthorized_recovery), which re-runs refresh only
   on its OAuth-refresh step. *)
type refresh_outcome =
  | Refresh_policy_denied of string
  | Refresh_permanent of A.refresh_failed
  | Refresh_transient of string

let classify_refresh_exchange_error = function
  | Exchange_rejected rejection
    when rejection.rejection_body_read_policy_denied ->
      Refresh_policy_denied
        (Option.value rejection.rejection_body_read_error ~default:"")
  | Exchange_rejected rejection ->
      let status = rejection.rejection_status in
      let code = rejection.rejection_detail.detail_error_code in
      let permanent, failed = A.refresh_rejection_is_permanent ~status ~code in
      if permanent then Refresh_permanent failed
      else
        Refresh_transient
          (Printf.sprintf "Failed to refresh token: %s"
             (U.http_status_display status))
  | Exchange_transport msg -> Refresh_transient msg
  | Exchange_invalid_response ->
      Refresh_transient "OAuth token response is invalid"

(* server.rs exchange_code_for_tokens outcome: a policy
   body-read error surfaces directly, other rejections are
   the rejection Display, transport/invalid pass through. *)
let classify_code_exchange_error = function
  | Exchange_rejected rejection
    when rejection.rejection_body_read_error <> None ->
      Option.value rejection.rejection_body_read_error ~default:""
  | Exchange_rejected rejection -> token_rejection_to_string rejection
  | Exchange_transport msg -> msg
  | Exchange_invalid_response -> "OAuth token response is invalid"

(* Revoke (revoke.rs): best-effort, JSON body through the
   default auth client (default headers); a non-success
   status reports "failed to revoke {kind}: {status}:
   {message}" with try_parse_error_message. *)
let revoke_auth_tokens auth =
  match Codex_auth_modes.revocable_token auth with
  | None -> Ok ()
  | Some (token, kind) ->
      let endpoint = Codex_auth_modes.revoke_token_endpoint () in
      let body = Codex_auth_modes.revoke_request_json ~token ~kind in
      (match
         send_http
           {
             T.meth = "POST";
             url = endpoint;
             headers =
               ("content-type", "application/json")
               :: A.default_headers ();
             body = Some (J.to_string body);
           }
       with
      | Ok resp when resp.T.status >= 200 && resp.T.status < 300 -> Ok ()
      | Ok resp ->
          Error
            (Printf.sprintf "failed to revoke %s: %d %s: %s"
               (Codex_auth_modes.revoke_token_kind_hint kind)
               resp.T.status
               (match resp.T.status with
               | 400 -> "Bad Request"
               | 401 -> "Unauthorized"
               | 403 -> "Forbidden"
               | 404 -> "Not Found"
               | 429 -> "Too Many Requests"
               | 500 -> "Internal Server Error"
               | 502 -> "Bad Gateway"
               | 503 -> "Service Unavailable"
               | _ -> "")
               (Codex_auth_modes.try_parse_error_message resp.T.body))
      | Error msg -> Error msg)

(* persist_tokens: Chatgpt mode, tokens + obtained api key,
   last_refresh = now. *)
let persist_tokens_gen ~issuer ~client_id ~codex_home ~mode ~api_key
    ~(tokens : exchanged_tokens) =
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
                oauth_provenance =
                  (match (issuer, client_id) with
                  | Some issuer, Some client_id ->
                      Some { A.issuer; client_id }
                  | _ -> None);
                login_owner_id =
                  (match (issuer, client_id) with
                  | Some _, Some _ -> Some (A.generate_state ())
                  | _ -> None);
                account_id = id_token_info.chatgpt_account_id;
              };
          last_refresh = Some (Unix.gettimeofday ());
        }
      in
      Codex_auth_modes.save_auth ~codex_home ~mode auth

let persist_tokens ~codex_home ~mode ~api_key ~tokens =
  persist_tokens_gen ~issuer:None ~client_id:None ~codex_home ~mode
    ~api_key ~tokens

let persist_tokens_with_provenance ~issuer ~client_id ~codex_home ~mode
    ~api_key ~tokens =
  persist_tokens_gen ~issuer:(Some issuer) ~client_id:(Some client_id)
    ~codex_home ~mode ~api_key ~tokens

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
      | Some ((J.Obj _) as claims) -> claims
      | _ -> J.obj [])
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
      (* Url::set_query(None) drops the query but keeps any
         fragment; query_pairs_mut inserts before the fragment. *)
      let before_fragment, fragment =
        match String.index_opt url '#' with
        | Some i ->
            ( String.sub url 0 i,
              String.sub url i (String.length url - i) )
        | None -> (url, "")
      in
      let base =
        match String.index_opt before_fragment '?' with
        | Some i -> String.sub before_fragment 0 i
        | None -> before_fragment
      in
      Hosted_redirect
        (Printf.sprintf "%s?source=login&app_brand=%s%s" base
           (brand_to_string app_brand) fragment)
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
           (String.concat "&"
              (List.map
                 (fun (k, v) -> k ^ "=" ^ urlencoding_encode v)
                 params)))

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

(* send_cancel_request: 2s connect/read/write timeouts. *)
let send_cancel_request port =
  try
    let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, port) in
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt_float fd Unix.SO_RCVTIMEO 2.0;
    Unix.setsockopt_float fd Unix.SO_SNDTIMEO 2.0;
    Unix.set_nonblock fd;
    (try Unix.connect fd addr
     with Unix.Unix_error (Unix.EINPROGRESS, _, _) ->
       let _, writable, _ = Unix.select [] [ fd ] [] 2.0 in
       if writable = [] then
         raise (Unix.Unix_error (Unix.ETIMEDOUT, "connect", "")));
    Unix.clear_nonblock fd;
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
    | Ok fd ->
        let actual =
          match Unix.getsockname fd with
          | Unix.ADDR_INET (_, actual) -> actual
          | Unix.ADDR_UNIX _ -> p
        in
        Ok (fd, actual)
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
    |> List.filter (fun pair -> pair <> "")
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

type login_error = { login_error_kind : string; login_error_message : string }

let login_error kind message =
  { login_error_kind = kind; login_error_message = message }

(* block_until_done: accept loop with upstream route semantics.
   Returns the callback result (onboarding entrypoint). The
   typed form carries the io::ErrorKind spelling upstream
   attaches (PermissionDenied for provider/workspace denials,
   InvalidData for a missing code, Interrupted for cancel). *)
let block_until_done_with_send_typed ~send server =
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
            write_response client_fd 200
              [ ("content-type", "text/html; charset=utf-8") ]
              (render_login_error_page ~message ~error_code:(Some code)
                 ~error_description:description);
            finish (Error (login_error "PermissionDenied" message))
        | Error A.Missing_code ->
            let message =
              "Missing authorization code. Sign-in could not be completed."
            in
            write_response client_fd 200
              [ ("content-type", "text/html; charset=utf-8") ]
              (render_login_error_page ~message
                 ~error_code:(Some "missing_authorization_code")
                 ~error_description:None);
            finish (Error (login_error "InvalidData" message))
        | Ok code -> (
            match
              exchange_code_for_tokens_send ~send ~issuer:opts.issuer
                ~client_id:opts.client_id
                ~redirect_uri:server.redirect_uri ~pkce:server.pkce ~code
            with
            | Error err ->
                let message =
                  Printf.sprintf "Token exchange failed: %s"
                    (oauth_error_to_string err)
                in
                write_response client_fd 200
                  [ ("content-type", "text/html; charset=utf-8") ]
                  (render_login_error_page ~message
                     ~error_code:(Some "token_exchange_failed")
                     ~error_description:None);
                finish (Error (login_error "Other" message))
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
                    write_response client_fd 200
                      [ ("content-type", "text/html; charset=utf-8") ]
                      (render_login_error_page ~message
                         ~error_code:(Some "workspace_restriction")
                         ~error_description:None);
                    finish (Error (login_error "PermissionDenied" message))
                | Ok () ->
                    let api_key =
                      match
                        obtain_api_key_with_send ~send ~issuer:opts.issuer
                          ~client_id:opts.client_id
                          ~id_token:tokens.id_token
                      with
                      | Ok key -> Some key
                      | Error _ -> None
                    in
                    (match
                       persist_tokens_with_provenance ~issuer:opts.issuer
                         ~client_id:opts.client_id
                         ~codex_home:opts.codex_home ~mode:opts.store_mode
                         ~api_key ~tokens
                     with
                    | Error err ->
                        let message =
                          "Sign-in completed but credentials could not be \
                           saved locally."
                        in
                        write_response client_fd 200
                          [ ("content-type", "text/html; charset=utf-8") ]
                          (render_login_error_page ~message
                             ~error_code:(Some "persist_failed")
                             ~error_description:(Some err));
                        finish (Error (login_error "Other" message))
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
          List.exists
            (fun (k, v) -> k = "codex_streamlined_login" && v = "true")
            params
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
        finish (Error (login_error "Interrupted" "Login cancelled"))
    | _ ->
        write_response client_fd 404 [] "Not Found";
        Unix.close client_fd;
        loop ()
  in
  loop ()

let block_until_done_with_send ~send server =
  match block_until_done_with_send_typed ~send server with
  | Ok _ as ok -> ok
  | Error e -> Error e.login_error_message

let block_until_done_typed server =
  block_until_done_with_send_typed ~send:send_http server

let block_until_done server =
  block_until_done_with_send ~send:send_http server

(* ---------- device_code_auth.rs execution ---------- *)

(* deserialize_interval: a JSON string, Unicode-trimmed,
   parsed as u64 (leading '+' accepted by Rust, no
   underscores/inner spaces); a missing interval defaults to
   0, any other shape errors.  A u64 above OCaml max_int
   saturates: upstream carries it into Duration::from_secs
   and the poll sleep is capped by the remaining wait, so
   saturation preserves the observable timing. *)
let parse_device_interval = function
  | None -> Ok 0
  | Some (J.Str raw) -> (
      let trimmed = U.trim raw in
      let digits =
        if String.length trimmed > 0 && trimmed.[0] = '+' then
          String.sub trimmed 1 (String.length trimmed - 1)
        else trimmed
      in
      if
        digits = ""
        || not
             (String.for_all (fun c -> c >= '0' && c <= '9') digits)
      then Error "invalid interval"
      else
        let significant =
          let rec strip i =
            if i < String.length digits && digits.[i] = '0' then
              strip (i + 1)
            else String.sub digits i (String.length digits - i)
          in
          strip 0
        in
        if
          String.length significant > 20
          || (String.length significant = 20
              && significant > "18446744073709551615")
        then Error "interval out of range"
        else if
          String.length significant > 19
          || (String.length significant = 19
              && significant > "4611686018427387903")
        then Ok max_int
        else
          Ok
            (if significant = "" then 0
             else Int64.to_int (Int64.of_string significant)))
  | Some _ -> Error "invalid type for interval"

(* UserCodeResp serde shape: device_auth_id + user_code
   (alias usercode; both present is a duplicate-field error),
   typed strings, unknown fields ignored. *)
let parse_user_code_response body =
  match J.of_string body with
  | Error e -> Error e
  | Ok (J.Obj fields as j) -> (
      let count name =
        List.length (List.filter (fun (k, _) -> k = name) fields)
      in
      if count "device_auth_id" > 1 then
        Error "duplicate field `device_auth_id`"
      else if count "user_code" + count "usercode" > 1 then
        Error "duplicate field `user_code`"
      else if count "interval" > 1 then Error "duplicate field `interval`"
      else
        match
          ( J.get_string "device_auth_id" j,
            (match J.get_string "user_code" j with
            | Some _ as c -> c
            | None -> J.get_string "usercode" j),
            parse_device_interval (J.get "interval" j) )
        with
        | Some device_auth_id, Some user_code, Ok interval ->
            Ok (device_auth_id, user_code, interval)
        | _, _, Error e -> Error e
        | _ -> Error "device code response missing device_auth_id/user_code")
  | Ok _ -> Error "device code response is not an object"

let request_device_code_with_send ~send ~issuer ~client_id =
  let url = A.device_usercode_url issuer in
  match post_json_with send url (A.device_usercode_request_json ~client_id) with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status = 404 then Error A.device_code_not_enabled_message
      else if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          (Printf.sprintf "device code request failed with status %s"
             (U.http_status_display resp.T.status))
      else
        match parse_user_code_response resp.T.body with
        | Error e -> Error e
        | Ok (device_auth_id, user_code, interval) ->
            Ok
              {
                A.verification_url = A.device_verification_url issuer;
                user_code;
                device_auth_id;
                interval;
              }

let request_device_code ~issuer ~client_id =
  request_device_code_with_send ~send:send_http ~issuer ~client_id

type device_code_success = {
  authorization_code : string;
  code_challenge : string;
  code_verifier : string;
}

(* device_code_auth.rs CodeSuccessResp: three required
   Strings; a duplicated known field fails the decode. *)
let parse_device_code_success body =
  match J.of_string body with
  | Error e -> Error e
  | Ok _ -> (
      match
        serde_token_fields
          [ "authorization_code"; "code_challenge"; "code_verifier" ]
          body
      with
      | Some fields -> (
          match
            ( serde_required_string fields "authorization_code",
              serde_required_string fields "code_challenge",
              serde_required_string fields "code_verifier" )
          with
          | Some authorization_code, Some code_challenge, Some code_verifier
            ->
              Ok { authorization_code; code_challenge; code_verifier }
          | _ -> Error "device auth response missing code fields")
      | None -> Error "device auth response missing code fields")

let poll_for_token_with_send ~send ~issuer ~device_auth_id ~user_code
    ~interval =
  let url = A.device_token_url issuer in
  let max_wait = float_of_int A.device_auth_max_wait_seconds in
  let start = Unix.gettimeofday () in
  let rec loop () =
    match
      post_json_with send url
        (A.device_token_poll_request_json ~device_auth_id ~user_code)
    with
    | Error msg -> Error msg
    | Ok resp ->
        if resp.T.status >= 200 && resp.T.status < 300 then
          parse_device_code_success resp.T.body
        else if resp.T.status = 403 || resp.T.status = 404 then
          let elapsed = Unix.gettimeofday () -. start in
          if elapsed >= max_wait then Error A.device_auth_timeout_message
          else begin
            Unix.sleepf (min (float_of_int interval) (max_wait -. elapsed));
            loop ()
          end
        else
          Error
            (Printf.sprintf "device auth failed with status %s"
               (U.http_status_display resp.T.status))
  in
  loop ()

let poll_for_token ~issuer ~device_auth_id ~user_code ~interval =
  poll_for_token_with_send ~send:send_http ~issuer ~device_auth_id
    ~user_code ~interval

let complete_device_code_login_with_send_typed ~send ~options ~device_code =
  let issuer = options.issuer in
  match
    poll_for_token_with_send ~send ~issuer ~device_auth_id:device_code.A.device_auth_id
      ~user_code:device_code.A.user_code ~interval:device_code.A.interval
  with
  | Error e -> Error (login_error "Other" e)
  | Ok success -> (
      let pkce =
        {
          A.code_verifier = success.code_verifier;
          code_challenge = success.code_challenge;
        }
      in
      match
        exchange_code_for_tokens_send ~send ~issuer
          ~client_id:options.client_id
          ~redirect_uri:(A.device_redirect_uri issuer) ~pkce
          ~code:success.authorization_code
      with
      | Error err ->
          Error
            (login_error "Other"
               (Printf.sprintf "device code exchange failed: %s"
                  (oauth_error_to_string err)))
      | Ok tokens -> (
          match A.parse_chatgpt_jwt_claims tokens.id_token with
          | Error e -> Error (login_error "Other" e)
          | Ok info -> (
              match
                A.ensure_workspace_allowed
                  options.forced_chatgpt_workspace_id info
              with
              | Error message ->
                  Error (login_error "PermissionDenied" message)
              | Ok () -> (
                  match
                    persist_tokens_with_provenance ~issuer
                      ~client_id:options.client_id
                      ~codex_home:options.codex_home
                      ~mode:options.store_mode ~api_key:None ~tokens
                  with
                  | Ok () -> Ok ()
                  | Error e -> Error (login_error "Other" e)))))

let complete_device_code_login ~options ~device_code =
  match
    complete_device_code_login_with_send_typed ~send:send_http ~options
      ~device_code
  with
  | Ok () -> Ok ()
  | Error e -> Error e.login_error_message

let run_device_code_login_with_send_typed ~send ~options ~version =
  match
    request_device_code_with_send ~send ~issuer:options.issuer
      ~client_id:options.client_id
  with
  | Error e ->
      let kind =
        if e = A.device_code_not_enabled_message then "NotFound"
        else "Other"
      in
      Error (login_error kind e)
  | Ok device_code ->
      print_string
        (A.device_code_prompt ~version
           ~verification_url:device_code.A.verification_url
           ~code:device_code.A.user_code);
      flush stdout;
      complete_device_code_login_with_send_typed ~send ~options ~device_code

let run_device_code_login ~options ~version =
  match run_device_code_login_with_send_typed ~send:send_http ~options ~version with
  | Ok () -> Ok ()
  | Error e -> Error e.login_error_message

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
  (* Url::query_pairs_mut appends to any existing query *)
  let separator =
    if String.contains session.config.authorization_url '?' then
      if
        U.ends_with ~suffix:"?" session.config.authorization_url
        || U.ends_with ~suffix:"&" session.config.authorization_url
      then ""
      else "&"
    else "?"
  in
  session.config.authorization_url ^ separator ^ U.encode_query params

(* oauth_session persistence/lifecycle: Codex_oauth_session_store. *)

(* default_client.rs: auth HTTP client identity headers. *)
let default_auth_headers ~version ~originator_value =
  [
    ("originator", originator_value);
    ("user-agent", Printf.sprintf "codex_cli_rs/%s" version);
    ("version", version);
  ]
