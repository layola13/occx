(* rmcp OAuth login body (tools side).
   Upstream: rmcp-client/src/perform_oauth_login.rs
   (perform_oauth_login / _silent / _return_url,
   OauthLoginFlow::new/complete/finish/spawn,
   login_discovery_error sanitization, callback server,
   parse_oauth_callback, redirect/bind resolution,
   resolve/start authorization, append_query_param),
   oauth_callback.rs (mix-up defense modes, callback id),
   oauth_callback_input.rs (pasted callback URL),
   oauth_client_registration.rs (Auto/Cimd/Dcr),
   oauth_client_credentials.rs, oauth_discovery.rs,
   oauth_http_client.rs (adapter, metadata fallback,
   redirect policy, scope retry), enterprise login
   callback/url/http-client pieces are in
   Codex_rmcp_ema_auth_body.
   Decision bodies transcribed 1:1 over injected
   effects (discovery, browser, listener, exchange,
   persistence); credential values presence/shape only.
   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_plugin_bundle.sha256_hex (callback id),
   Codex_fs_helper_image_codec_body.base64_encode
   adapted to URL-safe no-pad, Codex_rmcp_oauth_store_body
   store modes/expiry. *)

module Store = Codex_rmcp_oauth_store_body

let trim = String.trim
let non_blank s = trim s <> ""
let starts prefix s = String.starts_with ~prefix s
let ends suffix s = String.ends_with ~suffix s

let default_oauth_timeout_secs = 300

type login_purpose = Purpose_mcp | Purpose_enterprise_idp

(* ---------- OAuthProviderError ---------- *)

type provider_error = {
  error : string option;
  error_description : string option;
}

let provider_error_display = function
  | { error = Some e; error_description = Some d } ->
      Printf.sprintf "OAuth provider returned `%s`: %s" e d
  | { error = Some e; error_description = None } ->
      Printf.sprintf "OAuth provider returned `%s`" e
  | { error = None; error_description = Some d } ->
      Printf.sprintf "OAuth error: %s" d
  | { error = None; error_description = None } ->
      "OAuth provider returned an error"

(* ---------- entry points ---------- *)

(* perform_oauth_login: emit browser URL, Legacy redirect.
   _silent: no emit, caller redirect mode.  Both launch
   the browser.  _return_url: no launch, returns handle
   (authorization_url + completion); wait maps a dropped
   completion to the cancelled wording.  finish = complete
   then save_oauth_tokens under the same store/backend. *)
type login_entry = Entry_interactive | Entry_silent | Entry_return_url

let login_entry_settings = function
  | Entry_interactive ->
      [ ("launch_browser", true); ("emit_browser_url", true) ]
  | Entry_silent -> [ ("launch_browser", true); ("emit_browser_url", false) ]
  | Entry_return_url ->
      [ ("launch_browser", false); ("emit_browser_url", false) ]

let login_handle_wait_error detail =
  Printf.sprintf "OAuth login task was cancelled: %s" detail

let login_spawn_failure server error =
  Printf.sprintf "Failed to complete OAuth login for '%s': %s" server error

(* ---------- login_discovery_error sanitization ---------- *)

(* URL-bearing SDK errors are replaced by fresh fixed
   diagnostics so a signed URL cannot appear as a cause
   in CLI/auth-status logs. *)
type discovery_error_kind =
  | Discovery_request_failed of string (* source detail *)
  | Protected_resource_invalid of string (* reason tag *)
  | Authorization_servers_unavailable
  | Authorization_server_mismatch
  | Authorization_server_missing_issuer
  | Discovery_other of string

let protected_resource_reason_message = function
  | "missing_resource" -> "missing resource field"
  | "resource_not_a_url" -> "invalid resource URL"
  | "resource_has_fragment" -> "resource URL contains a fragment"
  | "resource_mismatch" -> "resource mismatch"
  | _ -> "invalid document"

let login_discovery_error = function
  | Protected_resource_invalid reason ->
      "Invalid OAuth protected resource metadata: "
      ^ protected_resource_reason_message reason
  | Authorization_servers_unavailable ->
      "No advertised OAuth authorization server published usable metadata"
  | Authorization_server_mismatch -> "Authorization server issuer mismatch"
  | Authorization_server_missing_issuer ->
      "Authorization server response missing required issuer"
  | Discovery_other message -> message
  | Discovery_request_failed source ->
      let reason =
        if starts "adapter:" source then
          String.sub source 8 (String.length source - 8)
        else if source = "executor_timeout" then "executor request timed out"
        else if starts "policy_denied:" source then
          String.sub source 14 (String.length source - 14)
        else if starts "unexpected HTTP status " source then
          let rest =
            String.sub source 23 (String.length source - 23)
          in
          let code =
            match String.split_on_char ' ' rest with
            | c :: _ -> c
            | [] -> ""
          in
          if code <> "" && String.for_all (fun c -> c >= '0' && c <= '9') code
          then "HTTP " ^ code
          else "HTTP transport error"
        else if
          starts "OAuth request exceeded " source && ends " redirects" source
        then "redirect limit exceeded"
        else if
          starts "OAuth discovery redirect to non-same-origin URL rejected:"
            source
        then "cross-origin redirect rejected"
        else "HTTP transport error"
      in
      "OAuth metadata discovery failed: " ^ reason

(* ---------- oauth_callback.rs ---------- *)

type callback_mode = Callback_specific | Issuer_bound

(* callback_mode: iss support advertised (bool true only)
   requires a metadata issuer; otherwise callback-specific. *)
let callback_mode ~iss_supported ~issuer =
  if not iss_supported then Ok Callback_specific
  else if issuer = None then
    Error
      "OAuth authorization server advertises issuer support without a \
       metadata issuer"
  else Ok Issuer_bound

let default_callback_url = "http://127.0.0.1/callback"

(* resolve_mcp_oauth_callback_url: IssuerBound keeps the
   stable callback (validated parse); CallbackSpecific
   appends the server-derived id. *)
let resolve_callback_url_shape ~callback_url mode =
  let callback_url = Option.value callback_url ~default:default_callback_url in
  match mode with
  | Issuer_bound -> `Stable callback_url
  | Callback_specific -> `Append_id callback_url

(* callback_id: SHA-256 of the complete MCP URL minus
   fragment, first 9 digest bytes, base64url no pad
   (12 chars).  Host required.  Distinct from Python
   connector SHAKE-256 origin ids. *)
let urlsafe_nopad_of_hex_prefix hex byte_count =
  let byte i =
    int_of_string ("0x" ^ String.sub hex (i * 2) 2)
  in
  let raw =
    String.init byte_count (fun i -> Char.chr (byte i))
  in
  let encoded = Codex_fs_helper_image_codec_body.base64_encode raw in
  let mapped =
    String.map
      (function '+' -> '-' | '/' -> '_' | c -> c)
      encoded
  in
  let rec strip s =
    if ends "=" s then strip (String.sub s 0 (String.length s - 1)) else s
  in
  strip mapped

let strip_fragment url =
  match String.index_opt url '#' with
  | Some i -> String.sub url 0 i
  | None -> url

let callback_id_from_server_url ~server_url ~has_host =
  if not has_host then
    Error
      (Printf.sprintf "MCP server URL `%s` must include a host" server_url)
  else
    let hex =
      Codex_plugin_bundle.sha256_hex (strip_fragment server_url)
    in
    Ok (urlsafe_nopad_of_hex_prefix hex 9)

let invalid_server_url_error url =
  Printf.sprintf "invalid MCP server URL `%s`" url

let invalid_redirect_uri_error uri =
  Printf.sprintf "invalid redirect URI `%s`" uri

(* append_callback_id: idempotent when the last path
   segment already is the id; slash handling exact. *)
let last_path_segment path =
  match List.rev (String.split_on_char '/' path) with
  | seg :: _ -> seg
  | [] -> ""

let append_callback_id_to_path ~path ~callback_id =
  if last_path_segment path = callback_id then path
  else if ends "/" path then path ^ callback_id
  else path ^ "/" ^ callback_id

(* validate_callback_redirect: expected id in last
   segment, or IssuerBound mode. *)
let validate_callback_redirect ~path ~callback_id mode =
  if last_path_segment path = callback_id || mode = Issuer_bound then Ok ()
  else
    Error
      "OAuth callback requires its expected callback ID or authorization \
       response issuer support"

(* ---------- oauth_client_credentials.rs ---------- *)

type client_credentials = {
  client_id : string option;
  client_secret_present : bool;
  client_secret_blank : bool;
}

(* resolve: blank client_id filtered out; secret without
   id and blank secret both bail, in that order. *)
let resolve_client_credentials ~client_id ~secret_present ~secret_blank =
  let client_id =
    match client_id with
    | Some id when non_blank id -> Some id
    | _ -> None
  in
  if secret_present && client_id = None then
    Error "MCP OAuth client_secret requires a nonempty client_id"
  else if secret_present && secret_blank then
    Error "MCP OAuth client_secret must not be empty"
  else Ok { client_id; client_secret_present = secret_present;
            client_secret_blank = secret_blank }

(* A confidential client must never reuse tokens issued
   to a different client ID (login and refresh). *)
let validate_stored_client_id credentials ~stored_client_id =
  if
    credentials.client_secret_present
    && credentials.client_id <> Some stored_client_id
  then
    Error
      "Configured MCP OAuth client ID differs from stored credentials; \
       log in again"
  else Ok ()

(* configure_for_refresh: only with a secret; redirect
   URI slot carries the server URL (refresh never sends
   it), application_type cleared. *)
let configure_for_refresh_plan credentials =
  if credentials.client_secret_present then
    [ "validate_stored_client_id";
      "OAuthClientConfig(stored_client_id, server_url) with_client_secret";
      "application_type = None"; "configure_client" ]
  else [ "validate_stored_client_id" ]

(* ---------- oauth_client_registration.rs ---------- *)

type client_registration = Registration_auto | Registration_cimd
  | Registration_dcr

(* native_redirect_supported: http, host 127.0.0.1 or
   localhost, explicit port > 0, exact expected path
   (/callback shared, /callback/<id> specific), no query,
   fragment or userinfo. *)
type redirect_shape = {
  scheme : string;
  host : string option;
  port : int option;
  path : string;
  has_query : bool;
  has_fragment : bool;
  has_userinfo : bool;
}

let expected_callback_path mode ~callback_id =
  match mode with
  | Issuer_bound -> "/callback"
  | Callback_specific -> "/callback/" ^ callback_id

let native_redirect_supported shape mode ~callback_id =
  shape.scheme = "http"
  && (shape.host = Some "127.0.0.1" || shape.host = Some "localhost")
  && (match shape.port with Some p -> p > 0 | None -> false)
  && shape.path = expected_callback_path mode ~callback_id
  && (not shape.has_query) && (not shape.has_fragment)
  && not shape.has_userinfo

(* offer_cimd: Auto needs advertised + native redirect +
   public-client auth (none); Cimd bails with the two
   wordings in order; Dcr never offers.  Pre-registered
   clients never reach this path. *)
let offer_cimd registration ~cimd_advertised ~public_client_auth_supported
    ~native_supported ~expected_path =
  match registration with
  | Registration_auto ->
      Ok (cimd_advertised && native_supported && public_client_auth_supported)
  | Registration_cimd ->
      if (not cimd_advertised) || not public_client_auth_supported then
        Error
          "MCP authorization server does not advertise CIMD with token \
           endpoint auth method `none`"
      else if not native_supported then
        Error
          (Printf.sprintf
             "MCP OAuth CIMD requires an ephemeral loopback callback at \
              `%s`"
             expected_path)
      else Ok true
  | Registration_dcr -> Ok false

let cimd_client_metadata_url mode ~callback_id =
  match mode with
  | Issuer_bound -> "https://chatgpt.com/oauth/codex/client.json"
  | Callback_specific ->
      Printf.sprintf "https://chatgpt.com/oauth/codex/%s/client.json"
        callback_id

(* start_authorization (registration): resolve manager,
   validate endpoints, callback mode, redirect append
   unless shared, validate redirect, CIMD decision,
   set_metadata, AuthorizationRequest with scopes +
   client name Codex (+ metadata URL), session. *)
let registration_start_steps =
  [ "resolve_mcp_authorization_manager";
    "validate_authorization_server_endpoints"; "callback_mode";
    "append callback id unless issuer-bound"; "validate_callback_redirect";
    "offer_cimd decision"; "set_metadata";
    "AuthorizationRequest(redirect) with_scopes with_client_name Codex";
    "AuthorizationSession::new" ]

(* ---------- oauth_discovery.rs ---------- *)

(* discover_authorization_metadata: Legacy redirect
   adapter, seed scope-free Bearer challenge so metadata
   pointers are followed but base-URL scope hints are
   ignored; synthesized legacy endpoints discarded
   (not discovered -> None); NoAuthorizationSupport ->
   None; other errors propagate; scopes are the
   resource's initial scopes filtered to valid tokens,
   issuer metadata left unset (no offline_access append). *)
type metadata_discovery_outcome =
  | Metadata_discovered of string list
  | Metadata_not_discovered
  | Metadata_no_authorization_support
  | Metadata_error of string

let metadata_discovery_decision = function
  | Metadata_discovered scopes -> Ok (Some scopes)
  | Metadata_not_discovered | Metadata_no_authorization_support -> Ok None
  | Metadata_error e -> Error e

(* ---------- callback server + parse ---------- *)

type callback_result = {
  code : string;
  state : string;
  issuer : string option;
}

type callback_outcome =
  | Callback_success of callback_result
  | Callback_provider of provider_error
  | Callback_invalid

(* parse_oauth_callback: route must equal expected path
   and a query must exist; pairs without '=' skipped,
   undecodable values skipped, unknown keys ignored,
   last duplicate wins; code+state success beats error;
   error or description alone is provider error. *)
let percent_decode value =
  let buf = Buffer.create (String.length value) in
  let hex c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> -1
  in
  let rec loop i =
    if i >= String.length value then Ok (Buffer.contents buf)
    else if value.[i] = '%' then
      if i + 2 >= String.length value then Error ()
      else
        let hi = hex value.[i + 1] and lo = hex value.[i + 2] in
        if hi < 0 || lo < 0 then Error ()
        else begin
          Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo));
          loop (i + 3)
        end
    else if value.[i] = '+' then begin
      Buffer.add_char buf ' ';
      loop (i + 1)
    end
    else begin
      Buffer.add_char buf value.[i];
      loop (i + 1)
    end
  in
  loop 0

let parse_oauth_callback ~path ~expected_callback_path =
  match String.split_on_char '?' path with
  | route :: query_parts when route = expected_callback_path ->
      let query = String.concat "?" query_parts in
      let code = ref None and state = ref None in
      let error = ref None and description = ref None in
      let issuer = ref None in
      List.iter
        (fun pair ->
          match String.split_on_char '=' pair with
          | key :: value_parts -> (
              let value = String.concat "=" value_parts in
              match percent_decode value with
              | Error () -> ()
              | Ok decoded -> (
                  match key with
                  | "code" -> code := Some decoded
                  | "state" -> state := Some decoded
                  | "error" -> error := Some decoded
                  | "error_description" -> description := Some decoded
                  | "iss" -> issuer := Some decoded
                  | _ -> ()))
          | [] -> ())
        (String.split_on_char '&' query);
      (match (!code, !state) with
      | Some code, Some state ->
          Callback_success { code; state; issuer = !issuer }
      | _ ->
          if !error <> None || !description <> None then
            Callback_provider
              { error = !error; error_description = !description }
          else Callback_invalid)
  | _ -> Callback_invalid

(* Callback server loop: success/error respond (200 /
   400 with provider display), publish once, break;
   invalid responds 400 and keeps listening; respond
   failure and closed receiver only eprintln; guard drop
   unblocks; closure published even on unwind. *)
let callback_server_responses =
  [
    ("success", "Authentication complete. You may close this window.");
    ("invalid", "Invalid OAuth callback");
    ("respond_failure", "Failed to respond to OAuth callback: {err}");
    ("receiver_closed", "OAuth callback receiver closed");
  ]

(* ---------- redirect / bind resolution ---------- *)

let resolve_callback_port = function
  | Some 0 ->
      Error
        "invalid MCP OAuth callback port `0`: port must be between 1 and \
         65535"
  | other -> Ok other

let local_redirect_uri address = Printf.sprintf "http://%s/callback" address
let callback_address_error = "unable to determine callback address"

(* resolve_redirect_uri: no configured URL -> local;
   http loopback without explicit port gets the active
   listener port added to this request only (RFC 8252
   any-port); explicit port (incl :80 normalized away,
   recovered from the raw URI) is preserved verbatim. *)
type redirect_resolution =
  | Redirect_local
  | Redirect_add_listener_port
  | Redirect_verbatim of string

let resolve_redirect_decision ~callback_url ~scheme ~is_loopback_ip
    ~explicit_port =
  match callback_url with
  | None -> Redirect_local
  | Some url ->
      if scheme = "http" && is_loopback_ip && explicit_port = None then
        Redirect_add_listener_port
      else Redirect_verbatim url

let redirect_port_errors =
  [ "unable to determine OAuth callback listener port";
    "unable to set OAuth callback listener port";
    "unable to determine enterprise callback listener port";
    "invalid enterprise callback port" ]

let invalid_callback_url_error url =
  Printf.sprintf "invalid MCP OAuth callback URL `%s`" url

(* callback_bind_ip: default 127.0.0.1; unparseable ->
   local; non-loopback host other than localhost/none ->
   0.0.0.0 (forwarder); loopback IP binds itself only
   for http with no/different-matching advertised port,
   else IPv4 loopback. *)
type bind_ip = Bind_ipv4_localhost | Bind_unspecified | Bind_loopback of string

let callback_bind_ip ~callback_url ~parse_ok ~host ~loopback_ip ~scheme
    ~explicit_port ~listener_port =
  match callback_url with
  | None -> Bind_ipv4_localhost
  | Some _ ->
      if not parse_ok then Bind_ipv4_localhost
      else
        match loopback_ip with
        | None -> (
            match host with
            | Some "localhost" | None -> Bind_ipv4_localhost
            | Some _ -> Bind_unspecified)
        | Some ip ->
            if
              scheme = "http"
              && (explicit_port = None || explicit_port = listener_port)
            then Bind_loopback ip
            else Bind_ipv4_localhost

(* ---------- OauthLoginFlow::new order ---------- *)

(* Order: ensure storage; resolve client credentials;
   callback port; enterprise settings; callback id;
   configured callback parse only with a client id;
   default headers; oauth http adapter; registered
   manager resolve (client id only) + callback mode;
   legacy fallback when CallbackSpecific and configured
   callback lacks the id (global/default instead);
   bind (enterprise AddrInUse retry 10ms within 1s, fixed
   port only); redirect resolve (+ enterprise port pin);
   prepared login (registered vs registration, redirect
   id rules); callback path; auth url + resource param;
   timeout max(1, default 300); spawn callback server
   last -- no fallible work after spawning. *)
let login_flow_new_steps =
  [ "ensure_oauth_storage_enabled"; "OAuthClientCredentials::resolve";
    "resolve_callback_port"; "enterprise_callback_settings if enterprise";
    "callback_id_from_server_url";
    "parse configured callback only if client_id";
    "build_default_headers"; "OAuthHttpClientAdapter::new_with_redirect_mode";
    "resolve_authorization_manager if client_id"; "callback_mode";
    "legacy fallback decision"; "bind callback listener";
    "resolve_redirect_uri"; "prepared login";
    "callback_path_from_redirect_uri"; "append resource query param";
    "spawn_callback_server" ]

let legacy_fallback_decision ~is_enterprise ~mode ~configured_last_segment
    ~callback_id =
  (not is_enterprise)
  && mode = Some Callback_specific
  && configured_last_segment <> None
  && configured_last_segment <> Some callback_id

let enterprise_bind_retry ~is_enterprise ~fixed_port ~addr_in_use
    ~within_deadline =
  is_enterprise && fixed_port && addr_in_use && within_deadline

let enterprise_bind_retry_sleep_millis = 10
let enterprise_bind_deadline_secs = 1

(* Registered redirect choice: enterprise resolves via
   callback mode; configured non-legacy keeps redirect;
   otherwise append callback id. *)
type registered_redirect_choice =
  | Redirect_enterprise_resolve
  | Redirect_keep_configured
  | Redirect_append_id

let registered_redirect_choice ~is_enterprise ~callback_url_present
    ~use_legacy_fallback =
  if is_enterprise then Redirect_enterprise_resolve
  else if callback_url_present && not use_legacy_fallback then
    Redirect_keep_configured
  else Redirect_append_id

let login_timeout_secs = function
  | None -> default_oauth_timeout_secs
  | Some secs -> max 1 secs

(* ---------- complete / finish ---------- *)

(* complete: browser launch + URL print rules, then
   timeout wait (timed out / cancelled contexts), then
   complete_callback.  Provider error, handle_callback
   with issuer context, credentials retrieval contexts,
   missing credentials wording; guard dropped on every
   exit; stored issuer is the authorization-server
   issuer, expiry computed from the response. *)
let complete_messages server auth_url =
  [
    Printf.sprintf
      "Authorize `%s` by opening this URL in your browser:\n%s\n" server
      auth_url;
    "(Browser launch failed; please copy the URL above manually.)";
    "timed out waiting for OAuth callback";
    "OAuth callback was cancelled"; "failed to handle OAuth callback";
    "failed to retrieve OAuth credentials";
    "OAuth provider did not return credentials";
  ]

let browser_url_print_decision ~launch_browser ~emit_browser_url
    ~open_failed =
  if not launch_browser then []
  else
    (if emit_browser_url then [ "print_url_stdout" ] else [])
    @
    if open_failed then
      (if emit_browser_url then [] else [ "print_url_stderr" ])
      @ [ "print_browser_launch_failed" ]
    else []

(* resolve_authorization_manager: enterprise delegates;
   MCP manager allows missing issuer, metadata resolution
   errors sanitized, endpoints validated.
   start_authorization (registered): validate redirect,
   set metadata, client config with scopes (+secret),
   auth url, enterprise URL rewrite, scope-upgrade
   session. *)
let resolve_manager_steps purpose =
  match purpose with
  | Purpose_enterprise_idp -> [ "resolve_enterprise_authorization_manager" ]
  | Purpose_mcp ->
      [ "AuthorizationManager::new_with_oauth_http_client";
        "set_allow_missing_issuer(true)"; "resolve_metadata";
        "login_discovery_error on failure";
        "validate_authorization_server_endpoints" ]

let registered_start_steps =
  [ "validate_callback_redirect"; "set_metadata";
    "OAuthClientConfig(client_id, redirect) with_scopes";
    "with_client_secret if present"; "configure_client";
    "get_authorization_url(scopes)";
    "enterprise_authorization_url if enterprise";
    "AuthorizationSession::for_scope_upgrade" ]

(* append_query_param: None/blank value unchanged; parsed
   URL appends pair (form encoding); unparseable falls
   back to manual separator + percent-encoding. *)
let append_query_param_decision ~value ~url_parseable ~url_has_query =
  match value with
  | None -> `Unchanged
  | Some v when trim v = "" -> `Unchanged
  | Some _ ->
      if url_parseable then `Append_pair
      else if url_has_query then `Manual_ampersand
      else `Manual_question

(* ---------- oauth_callback_input.rs ---------- *)

(* Pasted callback URL: 64 KiB cap, trim+parse, must
   match redirect origin/path, no credentials/fragment,
   redirect query params unchanged, no duplicate params,
   state required and matching, code xor error, issuer
   must match this login; races the live callback
   receiver under the same timeout. *)
let callback_input_max_bytes = 64 * 1024

let callback_input_errors =
  [ "OAuth callback URL exceeds 64 KiB"; "Invalid OAuth callback URL";
    "Invalid OAuth redirect URI";
    "OAuth callback URL must not contain credentials or a fragment";
    "OAuth callback URL does not match this login's redirect URI";
    "OAuth callback URL changes this login's redirect query parameters";
    "OAuth callback URL contains duplicate parameters";
    "OAuth callback URL is missing state";
    "OAuth callback URL contains both a code and an error";
    "OAuth callback state does not match this login";
    "OAuth callback URL is missing an authorization code";
    "OAuth callback issuer does not match this login";
    "OAuth callback was cancelled"; "timed out waiting for OAuth callback" ]

type callback_input_check = {
  byte_len : int;
  parse_ok : bool;
  has_credentials_or_fragment : bool;
  matches_redirect : bool;
  redirect_query_unchanged : bool;
  duplicate_params : bool;
  state : string option;
  expected_state : string;
  has_code : bool;
  has_error : bool;
  issuer_matches : bool;
}

let validate_callback_input check =
  if check.byte_len > callback_input_max_bytes then
    Error "OAuth callback URL exceeds 64 KiB"
  else if not check.parse_ok then Error "Invalid OAuth callback URL"
  else if check.has_credentials_or_fragment then
    Error "OAuth callback URL must not contain credentials or a fragment"
  else if not check.matches_redirect then
    Error "OAuth callback URL does not match this login's redirect URI"
  else if not check.redirect_query_unchanged then
    Error "OAuth callback URL changes this login's redirect query parameters"
  else if check.duplicate_params then
    Error "OAuth callback URL contains duplicate parameters"
  else
    match check.state with
    | None -> Error "OAuth callback URL is missing state"
    | Some state ->
        if check.has_code && check.has_error then
          Error "OAuth callback URL contains both a code and an error"
        else if state <> check.expected_state then
          Error "OAuth callback state does not match this login"
        else if (not check.has_code) && not check.has_error then
          Error "OAuth callback URL is missing an authorization code"
        else if not check.issuer_matches then
          Error "OAuth callback issuer does not match this login"
        else Ok ()

(* ---------- oauth_http_client.rs ---------- *)

let max_oauth_http_response_body_bytes = 1024 * 1024
let max_oauth_http_redirects = 10

let oauth_http_adapter_errors maximum_bytes =
  [
    "unsupported OAuth HTTP redirect policy";
    "OAuth HTTP request timed out";
    Printf.sprintf "OAuth HTTP request exceeded %d redirects"
      max_oauth_http_redirects;
    Printf.sprintf "OAuth HTTP response body exceeds %d bytes" maximum_bytes;
    "OAuth authorization server issuer does not match authorization \
     metadata origin";
  ]

(* Metadata fallback: a /.well-known/oauth-authorization-
   server[/path] miss retries openid-configuration
   candidates in order (path-suffixed, then path-prefixed
   when a path exists); issuer origin must match the
   metadata origin.  Request ids are oauth-request-<n>. *)
let metadata_fallback_candidates ~issuer_path =
  if issuer_path = "" then [ "/.well-known/openid-configuration" ]
  else
    [
      "/.well-known/openid-configuration" ^ issuer_path;
      issuer_path ^ "/.well-known/openid-configuration";
    ]

let oauth_request_id n = Printf.sprintf "oauth-request-%d" n

(* refresh_without_unsupported_scope: a refresh_token
   grant rejected for the scope parameter (exact
   case-insensitive description) retries once with the
   scope field removed. *)
let refresh_scope_retry_decision ~grant_is_refresh ~error_description
    ~has_scope_field =
  grant_is_refresh && has_scope_field
  && String.lowercase_ascii (trim error_description)
     = "scope parameter not supported"

(* Redirect policy: executor follows all or none;
   same-origin following only without resource-only
   headers; unsupported policy errors; proactive refresh
   timeout bounds the refresh request. *)
type oauth_redirect_policy =
  | Redirect_stop
  | Redirect_follow_same_origin
  | Redirect_unsupported

let oauth_redirect_policy ~has_resource_only_headers ~requested =
  match requested with
  | "stop" -> Redirect_stop
  | "same_origin" ->
      if has_resource_only_headers then Redirect_stop
      else Redirect_follow_same_origin
  | _ -> Redirect_unsupported

let proactive_refresh_timeout_name = "PROACTIVE_REFRESH_TIMEOUT"

(* Adapter construction: resource URL must parse
   (expect wording), default headers + configured-header
   flag pin sensitive-header redirect behavior, redirect
   mode and optional max timeout threaded through. *)
let oauth_adapter_expect = "OAuth resource URL should be valid"

let registered_byte_verify =
  [ "tiny_http callback response bytes"; "url crate normalization";
    "form_urlencoded pair ordering"; "RMCP session state/PKCE" ]
