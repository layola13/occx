(* Completeness deepening round 20 (2026-12-25): root / TLS /
   login shallow surface本体化, semantic 1:1 at baseline 52baeae.
   Rounds 2/5/8 transcribed the TLS decision bodies, the factory /
   builder / pool supply chain and the http execution plans;
   rounds 6/9/13 transcribed the login root-supply selection, the
   auth-manager / storage decisions and the workspace/OAuth
   ladders over supplied state.  What still had no本体 in the
   provider line was the executing layer those decisions feed:
   the OAuthSessionManager resolve/refresh/logout state machine
   itself (login/src/oauth_session.rs: invalidate_owner,
   resolve_credentials_with_browser, persist_pending,
   reconcile_stored_token, load_token_async / save_token,
   authorize_with_browser over a real loopback callback listener,
   validate_oauth_url), the login callback server request本体
   (login/src/server.rs: process_request route ladder,
   send_response_with_disconnect raw-socket response,
   send_code_exchange_request with the system-proxy connect
   retry, build_authorize_url workspace arms), device-code
   request_user_code / deserialize_interval /
   print_device_code_prompt, revoke.rs managed_chatgpt_tokens /
   resolved_auth_mode / derive_revoke_token_endpoint /
   revoke_oauth_token, the storage serde/record本体
   (deserialize_optional_non_empty_string,
   serialize_optional_string_as_empty, read_record, remove_record,
   storage_commit inactive_grants_for_logout /
   compare_and_save_locked pending-source refresh, storage
   telemetry record_secure_failure, token_data id-token serde),
   and the TLS root execution本体 (custom_ca
   maybe_build_rustls_client_config_with_env /
   build_rustls_client_config_with_env over real CA files,
   custom_ca_probe run_probe / build_probe_client /
   post_probe_request, transport bounded_response_stream,
   route pool rustls_client_for_route / send_authorized redirect
   loop, default_client create_client_for_route_async_with_builder
   permit ladder).
   State is real typed state (manager cache, owner generation,
   status snapshot, login reservation, credential lock file);
   file and socket effects are real (auth.json record read /
   remove, gateway credential store, loopback callback listener,
   raw disconnect response); HTTP sends ride the registered
   sqrequest seam (Codex_transport) with the send function
   injectable exactly where upstream injects the HttpClient, so
   every ladder is executable in selftest without a network.
   Credential values never appear in results, errors or logs:
   tokens cross only as presence / authorization-id shape.
   Copy complete first; literals and error wording verbatim. *)
module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module AM = Codex_auth_modes
module P = Codex_provider_info
module O = Codex_oauth_session_store
module L = Codex_login_flow
module T = Codex_transport
module R = Codex_provider_root_tls_semantics
(* ---------- io error shape (io::Error kind + message) ---------- *)
type io_error = { kind : string; message : string }
let io_err kind message = { kind; message }
let io_other message = io_err "other" message
let io_error_to_string error = error.message
type 'a io_result = ('a, io_error) result
type send = T.http_request -> (T.http_response, string) result
let default_send : send = T.Sqrequest_transport.send
let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix
let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix
let trim_end_slashes s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '/' do
    decr n
  done;
  String.sub s 0 !n
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0
let read_file path =
  try
    let ic = open_in_bin path in
    let data =
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic))
    in
    Ok data
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) ->
      Error (io_err "not_found" ("No such file or directory: " ^ path))
  | Unix.Unix_error (error, _, _) ->
      Error (io_other (Unix.error_message error ^ ": " ^ path))
  | Sys_error message -> Error (io_other message)
let write_all_fd fd s =
  let rec go off =
    if off < String.length s then
      go (off + Unix.write_substring fd s off (String.length s - off))
  in
  go 0
(* ================= TLS root execution本体 ================= *)
(* custom_ca.rs build_rustls_client_config: ensure the crypto
   provider, root store = native roots baseline with the
   configured bundle layered on top, no client auth, SNI on.
   Registration is the rustls RootCertStore::add decision; the
   default register accepts exactly one well-formed DER item
   (the shape parse_ca_certificates already trimmed to). *)
type rustls_client_config = {
  enable_sni : bool;
  native_root_count : int;
  custom_certificates : string list;
  ignored_crl_count : int;
  bundle : R.configured_ca_bundle option;
}
let default_register_certificate der =
  match R.first_der_item der with
  | Some item when item = der && String.length der > 0 && der.[0] = '\x30' ->
      Ok ()
  | _ -> Error "invalid certificate"
let build_rustls_client_config ?(register = default_register_certificate)
    ?native_root_count bundle =
  let native_root_count =
    match native_root_count with
    | Some count -> count
    | None -> (
        match Codex_http_engine.load_native_roots () with
        | Some (_path, count) -> count
        | None -> 0)
  in
  match bundle with
  | None ->
      Ok
        {
          enable_sni = true;
          native_root_count;
          custom_certificates = [];
          ignored_crl_count = 0;
          bundle = None;
        }
  | Some bundle -> (
      match R.load_ca_certificates bundle with
      | Error _ as error -> error
      | Ok loaded -> (
          let rec go index = function
            | [] ->
                Ok
                  {
                    enable_sni = true;
                    native_root_count;
                    custom_certificates = loaded.R.certificates;
                    ignored_crl_count = loaded.R.ignored_crl_count;
                    bundle = Some bundle;
                  }
            | der :: rest -> (
                match register der with
                | Ok () -> go (index + 1) rest
                | Error source ->
                    Error
                      (R.Register_rustls_certificate
                         {
                           source_env = bundle.R.source_env;
                           path = bundle.R.path;
                           certificate_index = index;
                           source;
                         }))
          in
          go 1 loaded.R.certificates))
(* maybe_build_rustls_client_config_with_env: no configured
   bundle is Ok None (websocket callers keep their default
   connector); a configured bundle always builds or errors. *)
let maybe_build_rustls_client_config_with_env ?(getenv = Sys.getenv_opt)
    ?register () =
  match R.configured_ca_bundle getenv with
  | None -> Ok None
  | Some bundle -> (
      match build_rustls_client_config ?register (Some bundle) with
      | Ok config -> Ok (Some config)
      | Error _ as error -> error)
(* build_rustls_client_config_with_env: always a config, for
   callers that perform TLS themselves. *)
let build_rustls_client_config_with_env ?(getenv = Sys.getenv_opt) ?register
    () =
  build_rustls_client_config ?register (R.configured_ca_bundle getenv)
let maybe_build_rustls_client_config_with_custom_ca () =
  maybe_build_rustls_client_config_with_env ()
let build_rustls_client_config_with_custom_ca () =
  build_rustls_client_config_with_env ()
(* ---------- custom_ca_probe.rs ---------- *)
let probe_tls13_env = "CODEX_CUSTOM_CA_PROBE_TLS13"
let probe_proxy_env = "CODEX_CUSTOM_CA_PROBE_PROXY"
let probe_url_env = "CODEX_CUSTOM_CA_PROBE_URL"
type probe_client = {
  proxy_url : string option;
  min_tls13 : bool;
  timeout_seconds : float option;
  no_proxy : bool;
  tls_config : rustls_client_config option;
}
(* build_probe_client: an explicit proxy goes through
   build_reqwest_client_with_custom_ca (proxy autodetection
   untouched); without one the subprocess-test builder disables
   proxy autodetection (no_proxy) so inherited proxy env cannot
   leak into the CA exercise.  Proxy parse failure wording is
   upstream's. *)
let build_probe_client ?(getenv = Sys.getenv_opt) ~proxy_url ~min_tls13
    ~timeout_seconds () =
  let proxy_ok =
    match proxy_url with
    | None -> Ok ()
    | Some url -> (
        match Codex_http_client.parse_url url with
        | Some parts
          when parts.Codex_http_client.host <> None
               && (parts.Codex_http_client.scheme = "http"
                  || parts.Codex_http_client.scheme = "https"
                  || parts.Codex_http_client.scheme = "socks5"
                  || parts.Codex_http_client.scheme = "socks5h") ->
            Ok ()
        | _ ->
            Error
              (Printf.sprintf "failed to configure probe proxy %s: %s" url
                 "builder error"))
  in
  match proxy_ok with
  | Error _ as error -> error
  | Ok () -> (
      match maybe_build_rustls_client_config_with_env ~getenv () with
      | Error error -> Error (R.build_custom_ca_transport_error_to_string error)
      | Ok tls_config ->
          Ok
            {
              proxy_url;
              min_tls13;
              timeout_seconds;
              no_proxy = proxy_url = None;
              tls_config;
            })
(* post_probe_request: form POST, success status, body exactly
   "ok"; every failure shape verbatim. *)
let post_probe_request ?(send = default_send) _client url =
  let req =
    {
      T.meth = "POST";
      url;
      headers = [ ("Content-Type", "application/x-www-form-urlencoded") ];
      body = Some "grant_type=authorization_code&code=test";
    }
  in
  match send req with
  | Error message -> Error (Printf.sprintf "probe request failed: %s" message)
  | Ok resp ->
      if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          (Printf.sprintf "probe request returned %d: %s" resp.T.status
             resp.T.body)
      else if resp.T.body <> "ok" then
        Error (Printf.sprintf "probe response body mismatch: %s" resp.T.body)
      else Ok ()
(* run_probe: proxy/url/TLS1.3 from the probe env, 5s timeout
   only when a target URL is set, build then optionally post.
   main prints "ok" / the error and exits 0/1; probe_main is
   that shell over an injected getenv/send. *)
let run_probe ?(getenv = Sys.getenv_opt) ?(send = default_send) () =
  let proxy_url = getenv probe_proxy_env in
  let target_url = getenv probe_url_env in
  let timeout_seconds = if target_url <> None then Some 5.0 else None in
  let min_tls13 = getenv probe_tls13_env <> None in
  match build_probe_client ~getenv ~proxy_url ~min_tls13 ~timeout_seconds () with
  | Error _ as error -> error
  | Ok client -> (
      match target_url with
      | None -> Ok ()
      | Some url -> post_probe_request ~send client url)
let probe_main ?getenv ?send () =
  match run_probe ?getenv ?send () with
  | Ok () -> (0, "ok")
  | Error message -> (1, message)
(* ---------- transport.rs bounded_response_stream ---------- *)
type transport_error =
  | Response_too_large of { max_bytes : int }
  | Transport_network of string
let transport_error_to_string = function
  | Response_too_large { max_bytes } ->
      Printf.sprintf "response body exceeded %d bytes" max_bytes
  | Transport_network message -> message
(* bounded_response_stream: a declared content-length over the
   budget fails before any chunk; each chunk must fit the
   remaining budget or the stream errors ResponseTooLarge;
   chunk errors map through without_url (the caller supplies
   already-redacted messages).  The stream is a pull function:
   None ends it, exactly try_unfold's shape. *)
type bounded_stream = {
  mutable remaining : int;
  max_bytes : int;
  next_chunk : unit -> (string option, string) result;
}
let bounded_response_stream ~content_length ~max_bytes next_chunk =
  match content_length with
  | Some length when length > max_bytes ->
      Error (Response_too_large { max_bytes })
  | _ -> Ok { remaining = max_bytes; max_bytes; next_chunk }
let bounded_stream_next stream =
  match stream.next_chunk () with
  | Error message -> Error (Transport_network message)
  | Ok None -> Ok None
  | Ok (Some chunk) ->
      if String.length chunk <= stream.remaining then begin
        stream.remaining <- stream.remaining - String.length chunk;
        Ok (Some chunk)
      end
      else Error (Response_too_large { max_bytes = stream.max_bytes })
let bounded_response_bytes ~content_length ~max_bytes next_chunk =
  match bounded_response_stream ~content_length ~max_bytes next_chunk with
  | Error _ as error -> error
  | Ok stream ->
      let buf = Buffer.create 1024 in
      let rec go () =
        match bounded_stream_next stream with
        | Error _ as error -> error
        | Ok None -> Ok (Buffer.contents buf)
        | Ok (Some chunk) ->
            Buffer.add_string buf chunk;
            go ()
      in
      go ()
(* ---------- route pool rustls arm + send_authorized ---------- *)
type route_client = {
  route : string;
  tls_backend : string;
  follows_redirects_manually : bool;
  request_logging : bool;
}
(* rustls_client_for_route: clone the builder, force rustls,
   drop redirects when the pool follows them manually, build
   for the resolved route. *)
let rustls_client_for_route ~route ~follows_redirects_manually
    ~request_logging =
  {
    route;
    tls_backend = "rustls";
    follows_redirects_manually;
    request_logging;
  }
type authorized_request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : string option;
  private_body : bool;
  timeout_seconds : float option;
}
let max_redirects = 10
let header_remove headers name =
  let lower = String.lowercase_ascii name in
  List.filter
    (fun (key, _) -> String.lowercase_ascii key <> lower)
    headers
let header_get headers name =
  let lower = String.lowercase_ascii name in
  List.find_map
    (fun (key, value) ->
      if String.lowercase_ascii key = lower then Some value else None)
    headers
(* send_authorized (execution.rs): per hop acquire the network
   permit, resolve the route, apply draft headers on hop 0
   only, strip proxy-authorization when the route changes,
   never replay a private body across a redirect, follow
   redirects manually only within the same origin and the
   MAX_REDIRECTS bound, and keep the original timeout deadline
   across hops.  Route resolution, permit and the wire send are
   the injected seams upstream takes from the factory/pool. *)
let send_authorized ~resolve_route ~acquire_permit ~send ~now request =
  let deadline =
    Option.map (fun timeout -> now () +. timeout) request.timeout_seconds
  in
  let rec hop ~redirects ~previous_route ~draft_headers request =
    match acquire_permit request.url with
    | Error _ as error -> error
    | Ok () -> (
        match resolve_route request.url with
        | Error _ as error -> error
        | Ok route ->
            let headers =
              match draft_headers with
              | Some draft -> request.headers @ draft
              | None -> request.headers
            in
            let headers =
              match previous_route with
              | Some previous when previous <> route ->
                  header_remove headers "proxy-authorization"
              | _ -> headers
            in
            let remaining =
              Option.map (fun limit -> limit -. now ()) deadline
            in
            match remaining with
            | Some left when left <= 0. ->
                Error (io_err "timed_out" "request timed out")
            | _ -> (
                let wire =
                  {
                    T.meth = request.meth;
                    url = request.url;
                    headers;
                    body = request.body;
                  }
                in
                match send wire with
                | Error message -> Error (io_other message)
                | Ok resp ->
                    let location = header_get resp.T.headers "location" in
                    let redirect_status =
                      List.mem resp.T.status [ 301; 302; 303; 307; 308 ]
                    in
                    if not redirect_status || location = None then Ok resp
                    else if redirects >= max_redirects then
                      Error (io_other "too many redirects")
                    else
                      let location = Option.get location in
                      let same_origin =
                        match
                          ( Codex_http_client.parse_url request.url,
                            Codex_http_client.parse_url location )
                        with
                        | Some a, Some b ->
                            a.Codex_http_client.scheme
                            = b.Codex_http_client.scheme
                            && a.Codex_http_client.host
                               = b.Codex_http_client.host
                            && a.Codex_http_client.port
                               = b.Codex_http_client.port
                        | _ -> false
                      in
                      if not same_origin then Ok resp
                      else if request.private_body && redirects = 0 then
                        Ok resp
                      else
                        let meth, body =
                          if
                            resp.T.status = 303
                            || ((resp.T.status = 301 || resp.T.status = 302)
                               && request.meth = "POST")
                          then ("GET", None)
                          else (request.meth, request.body)
                        in
                        hop ~redirects:(redirects + 1)
                          ~previous_route:(Some route) ~draft_headers:None
                          { request with meth; url = location; headers; body }))
  in
  hop ~redirects:0 ~previous_route:None ~draft_headers:(Some []) request
(* default_client create_client_for_route_async_with_builder:
   the build permit is acquired before the blocking build and
   held through it; a closed permit semaphore is Other.  The
   permit is a real counting cell here. *)
type build_permit = { mutable available : int }
let route_aware_client_build_permit = { available = 1 }
let create_client_for_route_async_with_builder ?(permit =
                                                  route_aware_client_build_permit)
    ~build () =
  if permit.available <= 0 then
    Error (io_other "route-aware client build permit closed")
  else begin
    permit.available <- permit.available - 1;
    Fun.protect
      ~finally:(fun () -> permit.available <- permit.available + 1)
      build
  end
(* ================= OAuthSessionManager本体 ================= *)
(* oauth_session.rs + oauth_session_login.rs status snapshot:
   Started carries no credential; the other arms keep the
   credential they were published with. *)
type status_snapshot = {
  snapshot_status : O.oauth_session_status;
  snapshot_credential : O.stored_token option;
  snapshot_failure : string option;
}
type oauth_session_manager = {
  config : P.oauth_session_config;
  codex_home : string;
  storage : O.storage;
  cache : O.session_cache;
  mutable owner_generation : int;
  mutable status_snapshot : status_snapshot option;
  mutable status_changes : (O.oauth_session_status * string option) list;
  mutable allow_interactive_login : bool;
  mutable explicit_login : bool;
  mutable login_attempt_lock : O.lock_handle option;
  send : send;
  open_browser : string -> unit;
  prefer_device_login : unit -> bool;
  now : unit -> int64;
}
let manager_new ~config ~codex_home ~storage ?(send = default_send)
    ?(open_browser = fun _ -> ()) ?(prefer_device_login = fun () -> false)
    ?(now = fun () -> Int64.of_float (Unix.gettimeofday ())) () =
  {
    config;
    codex_home;
    storage;
    cache = O.session_cache_create ();
    owner_generation = 0;
    status_snapshot = None;
    status_changes = [];
    allow_interactive_login = true;
    explicit_login = false;
    login_attempt_lock = None;
    send;
    open_browser;
    prefer_device_login;
    now;
  }
let without_interactive_login manager =
  { manager with allow_interactive_login = false }
let interactive_login_allowed manager =
  manager.allow_interactive_login && not manager.explicit_login
let credential_id manager =
  O.storage_id ~codex_home:manager.codex_home manager.config
let storage_id = O.storage_id
(* invalidate_owner: every queued request bound to the previous
   grant becomes stale. *)
let invalidate_owner manager =
  manager.owner_generation <- manager.owner_generation + 1;
  manager.cache.O.owner_generation <- manager.owner_generation
(* set_cached_token: removing or replacing the grant (different
   authorization_id) invalidates the owner; the first load and
   a refresh of the same grant keep queued work valid. *)
let set_cached_token manager token =
  let before = manager.cache.O.owner_generation in
  O.set_cached_token manager.cache token;
  if manager.cache.O.owner_generation <> before then
    manager.owner_generation <- manager.cache.O.owner_generation
let binding manager =
  (credential_id manager, manager.owner_generation)
type resolved_grant = {
  grant_token : O.stored_token;
  grant_binding : string * int;
}
let resolved manager token = { grant_token = token; grant_binding = binding manager }
(* publish_status: deduped snapshot publication; returns
   whether the status itself changed (a credential-only change
   republishes the snapshot without a status-change event). *)
let publish_status manager status credential =
  let credential =
    match status with O.Started -> None | _ -> credential
  in
  let failure =
    match manager.status_snapshot with
    | Some previous when previous.snapshot_status = status ->
        previous.snapshot_failure
    | _ -> None
  in
  let changed =
    match manager.status_snapshot with
    | None -> true
    | Some previous -> previous.snapshot_status <> status
  in
  let same_credential =
    match manager.status_snapshot with
    | Some previous -> previous.snapshot_credential = credential
    | None -> false
  in
  if (not changed) && same_credential then false
  else begin
    manager.status_snapshot <-
      Some
        {
          snapshot_status = status;
          snapshot_credential = credential;
          snapshot_failure = failure;
        };
    if changed then
      manager.status_changes <-
        manager.status_changes
        @ [ (status, Option.bind credential (fun t -> t.O.authorization_id)) ];
    changed
  end
let publish_failed manager message credential =
  let _ = publish_status manager O.Failed credential in
  (match manager.status_snapshot with
   | Some snapshot ->
       manager.status_snapshot <-
         Some { snapshot with snapshot_failure = Some message }
   | None -> ());
  ()
(* login_required_error: re-publish NotReady even when the
   snapshot already says so (dismissed notifications must
   re-prompt), then PermissionDenied LoginRequired. *)
let login_required_error manager credential =
  if not (publish_status manager O.Not_ready credential) then
    manager.status_changes <-
      manager.status_changes
      @ [
          ( O.Not_ready,
            Option.bind credential (fun t -> t.O.authorization_id) );
        ];
  io_err "permission_denied"
    (O.oauth_session_error_to_string O.Login_required)
let validate_oauth_url value description =
  match Codex_http_client.validate_endpoint_url value description with
  | Ok parts -> Ok parts
  | Error message -> Error (io_other message)
let validate_config manager =
  match O.validate_config manager.config with
  | Ok () -> Ok ()
  | Error message -> Error (io_other message)
(* load_token / save_token / load_token_async: the async arm is
   spawn_blocking upstream; here the blocking store call runs
   directly and a store failure keeps its wording (the task
   failure wording only fires when the blocking task itself
   dies, which has no synchronous counterpart). *)
let load_token manager =
  match O.storage_load manager.storage (credential_id manager) with
  | Ok token -> Ok token
  | Error message -> Error (io_other message)
let load_token_async manager = load_token manager
let save_token manager token =
  match O.storage_save manager.storage (credential_id manager) token with
  | Ok () -> Ok ()
  | Error message -> Error (io_other message)
let lock_credentials manager =
  match O.lock_credentials ~codex_home:manager.codex_home () with
  | Ok fd -> Ok fd
  | Error message -> Error (io_other message)
(* persist_pending: rotated credentials stay pending until the
   save succeeds under the credential lock; a missing pending
   token is the verbatim Other error.  On success the pending
   token becomes the cached token and login_required clears. *)
let persist_pending manager _credential_lock =
  match manager.cache.O.pending with
  | None -> Error (io_other "provider OAuth credentials are missing")
  | Some token -> (
      match save_token manager token with
      | Error _ as error -> error
      | Ok () ->
          let saved = manager.cache.O.pending in
          manager.cache.O.pending <- None;
          set_cached_token manager saved;
          manager.cache.O.login_required <- None;
          Ok token)
(* reconcile_stored_token: retry a failed save only while its
   previous grant still exists in the store; an empty or
   replaced store drops the pending token (another client may
   have logged out or logged in after the unsaved rotation). *)
let reconcile_stored_token manager credential_lock =
  match load_token_async manager with
  | Error _ as error -> error
  | Ok stored ->
      if stored = None || stored <> manager.cache.O.token then begin
        set_cached_token manager stored;
        manager.cache.O.pending <- None
      end;
      if manager.cache.O.pending <> None then
        match persist_pending manager credential_lock with
        | Ok _ -> Ok ()
        | Error _ as error -> error
      else Ok ()
type refresh_outcome =
  | Refresh_credentials of O.stored_token
  | Refresh_login_required
(* One refresh grant against the token endpoint (form, 20s,
   8KiB error-body limit via the gateway endpoint preset).
   Returns the rotated stored token as pending, or the
   rejection classification upstream branches on. *)
type refresh_attempt =
  | Attempt_rotated of O.stored_token
  | Attempt_rejected_grant
  | Attempt_failed of io_error
let attempt_refresh manager previous refresh_token =
  let endpoint =
    L.gateway_oauth_endpoint ~url:manager.config.P.token_url
      ~client_id:manager.config.P.client_id
  in
  let decode body =
    match J.of_string body with
    | Ok json -> (
        match O.token_response_of_json json with
        | Some response -> Ok response
        | None -> Error `Invalid)
    | Error _ -> Error `Invalid
  in
  match
    L.oauth_refresh ~send:manager.send ~endpoint ~refresh_token
      ~resource:manager.config.P.resource ~refresh_reason:None ~decode
  with
  | Ok response -> (
      match O.token_response_into_stored ~now:(manager.now ()) response previous with
      | Ok stored -> Attempt_rotated stored
      | Error message -> Attempt_failed (io_other message))
  | Error (L.Exchange_rejected rejection)
    when rejection.L.rejection_status = 400
         && List.mem
              rejection.L.rejection_detail.L.detail_error_code
              [
                Some "invalid_grant";
                Some "unauthorized_client";
                Some "unsupported_grant_type";
              ] ->
      Attempt_rejected_grant
  | Error (L.Exchange_rejected rejection) ->
      let kind, message =
        O.endpoint_error_rejected ~config:manager.config
          ~grant_type:"refresh_token" ~redirect_uri:None
          {
            O.status = rejection.L.rejection_status;
            detail = L.token_error_detail_display rejection.L.rejection_detail;
            request_id = rejection.L.rejection_request_id;
          }
      in
      Attempt_failed (io_err kind message)
  | Error (L.Exchange_transport _) ->
      Attempt_failed (io_other (O.endpoint_error_transport ~config:manager.config))
  | Error L.Exchange_invalid_response ->
      Attempt_failed (io_other O.endpoint_error_invalid_response)
(* refresh: under the cross-process credential lock, at most
   two reconcile/reuse/refresh rounds; a rejected grant
   re-reads the store once (pre-lock clients) before giving up
   to login; a final stored replacement that satisfies the
   policy is reused even after the loop. *)
let refresh manager policy =
  match lock_credentials manager with
  | Error _ as error -> error
  | Ok credential_lock ->
      Fun.protect
        ~finally:(fun () -> O.unlock_lock credential_lock)
        (fun () ->
          let rec round rounds_left =
            match reconcile_stored_token manager credential_lock with
            | Error _ as error -> error
            | Ok () -> (
                match manager.cache.O.token with
                | Some token
                  when O.refresh_policy_can_reuse ~now:(manager.now ()) policy
                         token ->
                    Ok (Refresh_credentials token)
                | _ -> (
                    match
                      Option.bind manager.cache.O.token (fun token ->
                          token.O.refresh_token)
                    with
                    | None -> Ok Refresh_login_required
                    | Some refresh_token -> (
                        match
                          attempt_refresh manager manager.cache.O.token
                            refresh_token
                        with
                        | Attempt_rotated stored ->
                            manager.cache.O.pending <- Some stored;
                            (match persist_pending manager credential_lock with
                             | Ok token -> Ok (Refresh_credentials token)
                             | Error _ as error -> error)
                        | Attempt_failed error -> Error error
                        | Attempt_rejected_grant -> (
                            match load_token_async manager with
                            | Error _ as error -> error
                            | Ok stored ->
                                if stored = manager.cache.O.token then
                                  Ok Refresh_login_required
                                else if rounds_left > 1 then
                                  round (rounds_left - 1)
                                else Ok Refresh_login_required))))
          in
          match round 2 with
          | Ok Refresh_login_required -> (
              match load_token_async manager with
              | Error _ as error -> error
              | Ok stored ->
                  if stored <> manager.cache.O.token then begin
                    set_cached_token manager stored;
                    manager.cache.O.pending <- None;
                    match manager.cache.O.token with
                    | Some token
                      when O.refresh_policy_can_reuse ~now:(manager.now ())
                             policy token ->
                        Ok (Refresh_credentials token)
                    | _ -> Ok Refresh_login_required
                  end
                  else Ok Refresh_login_required)
          | other -> other)
(* try_start_login: reserve the sign-in under the per-credential
   login lock; a held lock is LoginInProgress.  The attempt
   releases the lock when finished. *)
let try_start_login manager =
  match O.try_lock_login ~codex_home:manager.codex_home (credential_id manager) with
  | Error message -> Error (io_err "would_block" message)
  | Ok fd ->
      manager.login_attempt_lock <- Some fd;
      Ok fd
let finish_login_attempt manager =
  match manager.login_attempt_lock with
  | Some fd ->
      O.unlock_lock fd;
      manager.login_attempt_lock <- None
  | None -> ()
(* ---------- loopback callback listener本体 ---------- *)
type callback_listener = {
  listen_fd : Unix.file_descr;
  port : int;
  expected_state : string;
}
let callback_listener_new redirect_port expected_state =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt fd Unix.SO_REUSEADDR true;
  let port = Option.value redirect_port ~default:0 in
  try
    Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
    Unix.listen fd 8;
    let actual_port =
      match Unix.getsockname fd with
      | Unix.ADDR_INET (_, actual) -> actual
      | _ -> port
    in
    Ok { listen_fd = fd; port = actual_port; expected_state }
  with Unix.Unix_error _ ->
    Unix.close fd;
    Error (io_other O.callback_bind_error)
let callback_redirect_uri listener = O.callback_redirect_uri listener.port
let read_http_request_target fd =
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
          let m = String.length s in
          if
            not
              (m >= 4 && String.sub s (m - 4) 4 = "\r\n\r\n"
              || (m >= 2 && String.sub s (m - 2) 2 = "\n\n"))
          then go ()
      | exception Unix.Unix_error _ -> ()
  in
  go ();
  match String.split_on_char '\n' (Buffer.contents buf) with
  | first :: _ -> (
      match String.split_on_char ' ' (String.trim first) with
      | _meth :: target :: _ -> Some target
      | _ -> None)
  | [] -> None
let split_target target =
  match String.index_opt target '?' with
  | Some i ->
      ( String.sub target 0 i,
        String.sub target (i + 1) (String.length target - i - 1) )
  | None -> (target, "")
let write_http_response fd status content_type body =
  let reason =
    match status with
    | 200 -> "OK"
    | 302 -> "Found"
    | 400 -> "Bad Request"
    | 404 -> "Not Found"
    | 409 -> "Conflict"
    | _ -> "Status"
  in
  let headers =
    Printf.sprintf
      "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\n\
       Connection: close\r\n\r\n"
      status reason content_type (String.length body)
  in
  try write_all_fd fd (headers ^ body) with Unix.Unix_error _ -> ()
(* CallbackListener::wait: accept until the /callback route
   resolves, answering continue outcomes (404/400) on their own
   sockets; the browser timeout is 10 minutes upstream. *)
let callback_listener_wait ?(timeout_seconds = 600.0) listener =
  let deadline = Unix.gettimeofday () +. timeout_seconds in
  let rec loop () =
    let remaining = deadline -. Unix.gettimeofday () in
    if remaining <= 0. then Error (io_err "timed_out" O.callback_timeout_error)
    else
      match Unix.select [ listener.listen_fd ] [] [] remaining with
      | [], _, _ -> Error (io_err "timed_out" O.callback_timeout_error)
      | _ -> (
          let client_fd, _ = Unix.accept listener.listen_fd in
          let target = read_http_request_target client_fd in
          let path, query =
            match target with
            | Some target -> split_target target
            | None -> ("", "")
          in
          match
            O.callback_handle ~expected_state:listener.expected_state ~path
              ~query
          with
          | O.Callback_continue (status, body) ->
              write_http_response client_fd status "text/plain; charset=utf-8"
                body;
              Unix.close client_fd;
              loop ()
          | O.Callback_done (Ok code) ->
              write_http_response client_fd 200 "text/html; charset=utf-8"
                O.callback_success_body;
              Unix.close client_fd;
              Ok code
          | O.Callback_done (Error message) ->
              write_http_response client_fd 200 "text/html; charset=utf-8"
                O.callback_success_body;
              Unix.close client_fd;
              Error (io_err "permission_denied" message))
  in
  loop ()
let callback_listener_close listener = Unix.close listener.listen_fd
(* authorize_with_browser: PKCE + state, loopback listener,
   authorization URL (scope joined, empty scope omitted),
   browser open, wait for the code, then under the credential
   lock reconcile the stored baseline, exchange, persist the
   pending grant and publish Succeeded. *)
let authorize_with_browser manager open_browser =
  let pkce = A.generate_pkce () in
  let state = A.generate_state () in
  match callback_listener_new manager.config.P.redirect_port state with
  | Error _ as error -> error
  | Ok listener ->
      let redirect_uri = callback_redirect_uri listener in
      let scope = String.concat " " manager.config.P.scopes in
      let authorization_url =
        Codex_provider_login_root_supply_semantics.build_authorization_url
          ~endpoint:manager.config.P.authorization_url
          ~client_id:manager.config.P.client_id ~redirect_uri
          ~code_challenge:pkce.A.code_challenge ~state
          ~scope:(if scope = "" then None else Some scope)
          ~resource:manager.config.P.resource ~extra_parameters:[]
      in
      open_browser authorization_url;
      let code_result = callback_listener_wait listener in
      callback_listener_close listener;
      (match code_result with
       | Error _ as error -> error
       | Ok code -> (
           match lock_credentials manager with
           | Error _ as error -> error
           | Ok credential_lock ->
               Fun.protect
                 ~finally:(fun () -> O.unlock_lock credential_lock)
                 (fun () ->
                   match load_token_async manager with
                   | Error _ as error -> error
                   | Ok stored ->
                       if stored <> manager.cache.O.token then begin
                         set_cached_token manager stored;
                         manager.cache.O.pending <- None
                       end;
                       let endpoint =
                         L.gateway_oauth_endpoint
                           ~url:manager.config.P.token_url
                           ~client_id:manager.config.P.client_id
                       in
                       let decode body =
                         match J.of_string body with
                         | Ok json -> (
                             match O.token_response_of_json json with
                             | Some response -> Ok response
                             | None -> Error `Invalid)
                         | Error _ -> Error `Invalid
                       in
                       (match
                          L.oauth_exchange_code ~send:manager.send ~endpoint
                            ~code ~redirect_uri ~pkce
                            ~resource:manager.config.P.resource ~decode
                        with
                        | Ok response -> (
                            match
                              O.token_response_into_stored
                                ~now:(manager.now ()) response None
                            with
                            | Error message -> Error (io_other message)
                            | Ok stored ->
                                manager.cache.O.pending <- Some stored;
                                (match
                                   persist_pending manager credential_lock
                                 with
                                 | Error _ as error -> error
                                 | Ok token ->
                                     let _ =
                                       publish_status manager O.Succeeded
                                         (Some token)
                                     in
                                     Ok token))
                        | Error (L.Exchange_rejected rejection) ->
                            let kind, message =
                              O.endpoint_error_rejected
                                ~config:manager.config
                                ~grant_type:"authorization_code"
                                ~redirect_uri:(Some redirect_uri)
                                {
                                  O.status = rejection.L.rejection_status;
                                  detail =
                                    L.token_error_detail_display
                                      rejection.L.rejection_detail;
                                  request_id = rejection.L.rejection_request_id;
                                }
                            in
                            Error (io_err kind message)
                        | Error (L.Exchange_transport _) ->
                            Error
                              (io_other
                                 (O.endpoint_error_transport
                                    ~config:manager.config))
                        | Error L.Exchange_invalid_response ->
                            Error (io_other O.endpoint_error_invalid_response)))))
(* automatic_login: device preference is re-checked against
   interactive allowance (another client may have required
   explicit login meanwhile); device-preferred hosts get
   DeviceLoginRequired, never a browser. *)
let automatic_login manager open_browser =
  let prefer_device =
    manager.config.P.device_authorization_url <> None
    && manager.prefer_device_login ()
  in
  if not (interactive_login_allowed manager) then
    Error (login_required_error manager manager.cache.O.token)
  else if prefer_device then
    Error
      (io_err "permission_denied"
         (O.oauth_session_error_to_string O.Device_login_required))
  else
    match try_start_login manager with
    | Error _ as error -> error
    | Ok _fd ->
        Fun.protect
          ~finally:(fun () -> finish_login_attempt manager)
          (fun () -> authorize_with_browser manager open_browser)
(* lock_cached_token gate: a Started snapshot means another
   sign-in owns the credential; resolving would block. *)
let lock_cached_token_gate manager =
  match manager.status_snapshot with
  | Some snapshot when snapshot.snapshot_status = O.Started ->
      Error
        (io_err "would_block"
           (O.oauth_session_error_to_string O.Login_in_progress))
  | _ -> Ok ()
(* resolve_credentials_with_browser: the full ladder.  Validate,
   gate on an in-progress login, reload from the store when the
   cache is empty / terminal / login-required, short-circuit a
   still-rejected grant to login, fast-path a usable token
   under WhenExpired (publishing Succeeded unless the terminal
   snapshot already names this credential), otherwise refresh
   and fall into automatic login only on LoginRequired. *)
let resolve_credentials_with_browser manager policy open_browser =
  match validate_config manager with
  | Error _ as error -> error
  | Ok () -> (
      match lock_cached_token_gate manager with
      | Error _ as error -> error
      | Ok () ->
          let terminal_status =
            match manager.status_snapshot with
            | Some snapshot ->
                snapshot.snapshot_status = O.Not_ready
                || snapshot.snapshot_status = O.Failed
            | None -> false
          in
          let reload =
            if
              manager.cache.O.pending = None
              && (manager.cache.O.token = None || terminal_status
                 || manager.cache.O.login_required <> None)
            then
              match load_token_async manager with
              | Ok stored ->
                  set_cached_token manager stored;
                  Ok ()
              | Error _ as error -> error
            else Ok ()
          in
          (match reload with
           | Error _ as error -> error
           | Ok () ->
               if
                 manager.cache.O.pending = None
                 && manager.cache.O.login_required <> None
                 && manager.cache.O.token = manager.cache.O.login_required
               then
                 if interactive_login_allowed manager then
                   match automatic_login manager open_browser with
                   | Ok token -> Ok (resolved manager token)
                   | Error _ as error -> error
                 else
                   Error (login_required_error manager manager.cache.O.token)
               else if
                 manager.cache.O.pending = None
                 && policy = O.When_expired
                 &&
                 match manager.cache.O.token with
                 | Some token -> O.token_is_usable ~now:(manager.now ()) token
                 | None -> false
               then
                 let token = Option.get manager.cache.O.token in
                 let terminal_matches =
                   match manager.status_snapshot with
                   | Some snapshot ->
                       (snapshot.snapshot_status = O.Not_ready
                       || snapshot.snapshot_status = O.Failed)
                       && snapshot.snapshot_credential = Some token
                   | None -> false
                 in
                 if not terminal_matches then
                   ignore (publish_status manager O.Succeeded (Some token));
                 manager.cache.O.login_required <- None;
                 Ok (resolved manager token)
               else
                 match refresh manager policy with
                 | Error _ as error -> error
                 | Ok (Refresh_credentials token) ->
                     manager.cache.O.login_required <- None;
                     ignore (publish_status manager O.Succeeded (Some token));
                     Ok (resolved manager token)
                 | Ok Refresh_login_required ->
                     manager.cache.O.login_required <- manager.cache.O.token;
                     if interactive_login_allowed manager then
                       match automatic_login manager open_browser with
                       | Ok token -> Ok (resolved manager token)
                       | Error _ as error -> error
                     else
                       Error
                         (login_required_error manager manager.cache.O.token)))
let resolve_with_browser manager policy open_browser =
  match resolve_credentials_with_browser manager policy open_browser with
  | Ok grant -> Ok grant.grant_token.O.access_token
  | Error _ as error -> error
let resolve_access_token manager =
  resolve_with_browser manager O.When_expired manager.open_browser
let refresh_access_token manager rejected_access_token =
  resolve_with_browser manager (O.After_rejection rejected_access_token)
    manager.open_browser
(* logout: delete under the credential lock, invalidate the
   owner, clear the cache, publish NotReady. *)
let logout manager =
  match lock_credentials manager with
  | Error _ as error -> error
  | Ok credential_lock ->
      Fun.protect
        ~finally:(fun () -> O.unlock_lock credential_lock)
        (fun () ->
          match
            O.storage_delete manager.storage (credential_id manager)
          with
          | Error message -> Error (io_other message)
          | Ok removed ->
              invalidate_owner manager;
              manager.cache.O.token <- None;
              manager.cache.O.pending <- None;
              manager.cache.O.login_required <- None;
              ignore (publish_status manager O.Not_ready None);
              Ok removed)
let manager_debug manager =
  Printf.sprintf "OAuthSessionManager { config: %s, .. }"
    manager.config.P.client_id
(* ================= login server本体 ================= *)
(* server.rs HandledRequest: Response keeps the socket in the
   tiny_http machinery; the disconnect arms write raw and close
   so a later login can reclaim the callback port. *)
type handled_request =
  | Handled_response of {
      status : int;
      headers : (string * string) list;
      body : string;
    }
  | Handled_redirect_with_header of {
      location : string;
      result : AM.login_callback_result;
    }
  | Handled_redirect_and_exit of {
      location : string;
      result : AM.login_callback_result;
    }
  | Handled_response_and_exit of {
      headers : (string * string) list;
      body : string;
      result : (unit, io_error) result;
    }
let login_error_response message kind error_code error_description =
  Handled_response_and_exit
    {
      headers = [ ("Content-Type", "text/html; charset=utf-8") ];
      body =
        L.render_login_error_page ~message ~error_code
          ~error_description;
      result = Error (io_err kind message);
    }
(* build_authorize_url (server.rs): issuer/oauth/authorize,
   fixed scope, id_token_add_organizations +
   codex_cli_simplified_flow + originator extras, then
   allowed_workspace_id, then workspace-login current /
   login_hint / connection arms in that order. *)
type workspace_login = {
  workspace_id : string;
  email : string option;
  connection : string option;
}
let build_authorize_url ~issuer ~client_id ~redirect_uri ~pkce ~state
    ~forced_chatgpt_workspace_ids ~workspace_login =
  let extra =
    [
      ("id_token_add_organizations", "true");
      ("codex_cli_simplified_flow", "true");
      ("originator", A.originator ());
    ]
    @ (match forced_chatgpt_workspace_ids with
       | Some ids -> [ ("allowed_workspace_id", String.concat "," ids) ]
       | None -> [])
    @ (match workspace_login with
       | None -> []
       | Some login ->
           [ ("current_workspace_id", login.workspace_id) ]
           @ (match login.email with
              | Some email -> [ ("login_hint", email) ]
              | None -> [])
           @ (match login.connection with
              | Some connection -> [ ("connection", connection) ]
              | None -> []))
  in
  Ok
    (Codex_provider_login_root_supply_semantics.build_authorization_url
       ~endpoint:(trim_end_slashes issuer ^ "/oauth/authorize") ~client_id
       ~redirect_uri ~code_challenge:pkce.A.code_challenge ~state
       ~scope:(Some A.authorize_scope) ~resource:None ~extra_parameters:extra)
(* send_code_exchange_request: one form-encoded exchange POST
   (no timeout, unlimited error body) over the injected send;
   the connect-failure classification rides the send error
   shape the wiring layer reports. *)
type code_exchange_outcome =
  | Exchange_tokens of L.exchanged_tokens
  | Exchange_connect_failed of string
  | Exchange_failed of io_error
let send_code_exchange_request ~send ~issuer ~client_id ~redirect_uri ~pkce
    ~code =
  let endpoint = trim_end_slashes issuer ^ "/oauth/token" in
  let form = A.token_exchange_form ~client_id ~redirect_uri ~pkce ~code in
  let req =
    {
      T.meth = "POST";
      url = endpoint;
      headers = [ ("content-type", "application/x-www-form-urlencoded") ];
      body = Some form;
    }
  in
  match send req with
  | Error message ->
      if contains_sub (String.lowercase_ascii message) "connect" then
        Exchange_connect_failed message
      else Exchange_failed (io_other message)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        match L.parse_exchanged_tokens resp.T.body with
        | Ok tokens -> Exchange_tokens tokens
        | Error error -> Exchange_failed (io_other (L.oauth_error_to_string error))
      else
        Exchange_failed
          (io_other
             (L.oauth_error_to_string
                (L.Rejected { status = resp.T.status; body = resp.T.body })))
(* exchange_code_for_tokens (server.rs): retry exactly once
   with the system proxy, only on a connect failure, only when
   the route allows fallback, and never after a redirect was
   observed (the one-time code may already be consumed). *)
let exchange_code_for_tokens_with ~send ~send_system_proxy
    ~allows_system_proxy_fallback ~redirect_observed ~issuer ~client_id
    ~redirect_uri ~pkce ~code =
  match
    send_code_exchange_request ~send ~issuer ~client_id ~redirect_uri ~pkce
      ~code
  with
  | Exchange_connect_failed _ as first ->
      if
        L.code_exchange_should_retry_with_system_proxy
          ~failure:L.Exchange_connect_failed ~allows_system_proxy_fallback
          ~redirect_observed
      then
        send_code_exchange_request ~send:send_system_proxy ~issuer ~client_id
          ~redirect_uri ~pkce ~code
      else first
  | other -> other
type login_server_options = {
  options : L.server_options;
  workspace_login : workspace_login option;
  allows_system_proxy_fallback : bool;
  redirect_observed : bool;
}
(* process_request: the route ladder.  URL parse failure is a
   plain 400; /auth/callback strips the life-sciences onboarding
   suffix before validation, state mismatch is a plain 400 that
   keeps the server alive, provider/missing-code errors exit
   with the rendered error page, and a successful exchange runs
   workspace gate -> best-effort API key -> persist -> success
   redirect (local keeps serving /success, hosted exits).
   /success before an add-account callback completes is 409;
   /cancel exits Interrupted; anything else is 404. *)
let process_request ~send ~send_system_proxy ~obtain_api_key ~persist
    server_options ~redirect_uri ~pkce ~actual_port ~state
    ~callback_completed request_target =
  let opts = server_options.options in
  match request_target with
  | None ->
      Handled_response { status = 400; headers = []; body = "Bad Request" }
  | Some target -> (
      let path, query = split_target target in
      match path with
      | "/auth/callback" -> (
          let params = U.decode_query query in
          let params, onboarding =
            match List.assoc_opt "state" params with
            | Some callback_state
              when ends_with AM.life_sciences_oauth_state_suffix callback_state
                   && String.sub callback_state 0
                        (String.length callback_state
                        - String.length AM.life_sciences_oauth_state_suffix)
                      = state ->
                ( ("state", state) :: List.remove_assoc "state" params,
                  Some AM.Life_sciences )
            | _ -> (params, None)
          in
          let callback_result =
            { AM.onboarding_entrypoint = onboarding }
          in
          match A.validate_callback ~expected_state:state params with
          | Error A.State_mismatch ->
              Handled_response
                { status = 400; headers = []; body = "State mismatch" }
          | Error (A.Provider_error { code; description }) ->
              let message = L.oauth_callback_error_message code description in
              login_error_response message "permission_denied" (Some code)
                description
          | Error A.Missing_code ->
              login_error_response
                "Missing authorization code. Sign-in could not be completed."
                "invalid_data" (Some "missing_authorization_code") None
          | Ok code -> (
              match
                exchange_code_for_tokens_with ~send ~send_system_proxy
                  ~allows_system_proxy_fallback:
                    server_options.allows_system_proxy_fallback
                  ~redirect_observed:server_options.redirect_observed
                  ~issuer:opts.L.issuer ~client_id:opts.L.client_id
                  ~redirect_uri ~pkce ~code
              with
              | Exchange_connect_failed message | Exchange_failed { message; _ }
                ->
                  login_error_response
                    (Printf.sprintf "Token exchange failed: %s" message)
                    "other" (Some "token_exchange_failed") None
              | Exchange_tokens tokens -> (
                  let workspace_check =
                    match A.parse_chatgpt_jwt_claims tokens.L.id_token with
                    | Ok info ->
                        A.ensure_workspace_allowed
                          opts.L.forced_chatgpt_workspace_id info
                    | Error message -> Error message
                  in
                  match workspace_check with
                  | Error message ->
                      login_error_response message "permission_denied"
                        (Some "workspace_restriction") None
                  | Ok () -> (
                      let api_key =
                        match
                          obtain_api_key ~issuer:opts.L.issuer
                            ~client_id:opts.L.client_id
                            ~id_token:tokens.L.id_token
                        with
                        | Ok key -> Some key
                        | Error _ -> None
                      in
                      match
                        persist ~codex_home:opts.L.codex_home
                          ~mode:opts.L.store_mode ~api_key ~tokens
                      with
                      | Error message ->
                          login_error_response
                            "Sign-in completed but credentials could not be \
                             saved locally."
                            "other" (Some "persist_failed") (Some message)
                      | Ok () -> (
                          match
                            L.compose_success_url ~port:actual_port
                              ~issuer:opts.L.issuer
                              ~id_token:tokens.L.id_token
                              ~access_token:tokens.L.access_token
                              ~codex_streamlined_login:
                                opts.L.codex_streamlined_login
                              ~login_success_page:opts.L.login_success_page
                          with
                          | L.Local_redirect url ->
                              Handled_redirect_with_header
                                { location = url; result = callback_result }
                          | L.Hosted_redirect url ->
                              Handled_redirect_and_exit
                                { location = url; result = callback_result })))))
      | "/success" when opts.L.add_account_login && not callback_completed ->
          Handled_response
            { status = 409; headers = []; body = "Sign-in has not completed" }
      | "/success" ->
          let params = U.decode_query query in
          let streamlined =
            List.exists
              (fun (key, value) ->
                key = "codex_streamlined_login" && value = "true")
              params
          in
          Handled_response_and_exit
            {
              headers = [ ("Content-Type", "text/html; charset=utf-8") ];
              body =
                (if streamlined then Codex_login_pages.success_html
                 else Codex_login_pages.success_legacy_html);
              result = Ok ();
            }
      | "/cancel" ->
          Handled_response_and_exit
            {
              headers = [];
              body = "Login cancelled";
              result = Error (io_err "interrupted" "Login cancelled");
            }
      | _ ->
          Handled_response { status = 404; headers = []; body = "Not Found" })
let default_obtain_api_key ~issuer ~client_id ~id_token =
  L.obtain_api_key ~issuer ~client_id ~id_token
let default_persist ~codex_home ~mode ~api_key ~tokens =
  L.persist_tokens ~codex_home ~mode ~api_key ~tokens
(* send_response_with_disconnect: raw HTTP/1.1 response on the
   socket, caller Connection headers dropped, Connection: close
   and Content-Length always appended, then flush + shutdown
   so the keep-alive worker cannot park on this connection. *)
let status_reason_phrase = function
  | 200 -> "OK"
  | 302 -> "Found"
  | 400 -> "Bad Request"
  | 404 -> "Not Found"
  | 409 -> "Conflict"
  | _ -> "Status"
let send_response_with_disconnect fd status headers body =
  try
    let headers =
      List.filter
        (fun (name, _) -> String.lowercase_ascii name <> "connection")
        headers
      @ [ ("Connection", "close"); ("Content-Length", string_of_int (String.length body)) ]
    in
    let head =
      Printf.sprintf "HTTP/1.1 %d %s\r\n" status (status_reason_phrase status)
      ^ String.concat ""
          (List.map (fun (name, value) -> name ^ ": " ^ value ^ "\r\n") headers)
      ^ "\r\n"
    in
    write_all_fd fd head;
    write_all_fd fd body;
    (try Unix.shutdown fd Unix.SHUTDOWN_ALL with Unix.Unix_error _ -> ());
    Ok ()
  with Unix.Unix_error (error, _, _) ->
    Error (io_other (Unix.error_message error))
(* The server loop本体 over a real listening socket: accept,
   process, answer (disconnect arms raw), exit on the first
   exit arm carrying the callback result.  Add-account /cancel
   from a second login reclaims the port: it answers
   "Cancellation requested" and stops the loop Interrupted. *)
type login_server_handle = {
  listen_fd : Unix.file_descr;
  actual_port : int;
  auth_url : string;
  server_options : login_server_options;
  pkce : A.pkce_codes;
  state : string;
  redirect_uri : string;
}
let run_login_server_with server_options =
  let opts = server_options.options in
  let pkce = A.generate_pkce () in
  let state =
    Option.value opts.L.force_state ~default:(A.generate_state ())
  in
  match L.bind_server opts.L.port with
  | Error message -> Error (io_err "addr_in_use" message)
  | Ok (listen_fd, actual_port) ->
      let redirect_uri = Printf.sprintf "http://127.0.0.1:%d/auth/callback" actual_port in
      (match
         build_authorize_url ~issuer:opts.L.issuer
           ~client_id:opts.L.client_id ~redirect_uri ~pkce ~state
           ~forced_chatgpt_workspace_ids:opts.L.forced_chatgpt_workspace_id
           ~workspace_login:server_options.workspace_login
       with
       | Error _ as error ->
           Unix.close listen_fd;
           error
       | Ok auth_url ->
           let auth_url =
             if opts.L.add_account_login then
               auth_url ^ "&prompt=select_account"
             else auth_url
           in
           if opts.L.open_browser then L.open_browser_url auth_url;
           Ok
             {
               listen_fd;
               actual_port;
               auth_url;
               server_options;
               pkce;
               state;
               redirect_uri;
             })
let block_until_done_with_callback_result ?(send = default_send)
    ?(send_system_proxy = default_send)
    ?(obtain_api_key = default_obtain_api_key) ?(persist = default_persist)
    handle =
  let callback_result = ref None in
  let rec loop () =
    let client_fd, _ = Unix.accept handle.listen_fd in
    let target = read_http_request_target client_fd in
    let path =
      match target with Some target -> fst (split_target target) | None -> ""
    in
    if handle.server_options.options.L.add_account_login && path = "/cancel"
    then begin
      ignore
        (send_response_with_disconnect client_fd 200 []
           "Cancellation requested");
      Unix.close client_fd;
      Unix.close handle.listen_fd;
      match !callback_result with
      | Some result -> Ok result
      | None -> Error (io_err "interrupted" "Login cancelled")
    end
    else
      match
        process_request ~send ~send_system_proxy ~obtain_api_key ~persist
          handle.server_options ~redirect_uri:handle.redirect_uri
          ~pkce:handle.pkce ~actual_port:handle.actual_port
          ~state:handle.state
          ~callback_completed:(!callback_result <> None)
          target
      with
      | Handled_response { status; headers; body } ->
          write_http_response client_fd status
            (Option.value (header_get headers "content-type")
               ~default:"text/plain; charset=utf-8")
            body;
          Unix.close client_fd;
          loop ()
      | Handled_redirect_with_header { location; result } ->
          callback_result := Some result;
          ignore
            (send_response_with_disconnect client_fd 302
               [ ("Location", location) ] "");
          Unix.close client_fd;
          loop ()
      | Handled_redirect_and_exit { location; result } ->
          ignore
            (send_response_with_disconnect client_fd 302
               [ ("Location", location) ] "");
          Unix.close client_fd;
          Unix.close handle.listen_fd;
          Ok result
      | Handled_response_and_exit { headers; body; result } ->
          ignore (send_response_with_disconnect client_fd 200 headers body);
          Unix.close client_fd;
          Unix.close handle.listen_fd;
          (match result with
           | Ok () ->
               Ok
                 (Option.value !callback_result
                    ~default:{ AM.onboarding_entrypoint = None })
           | Error _ as error -> error)
  in
  loop ()
(* ================= device-code本体 ================= *)
(* deserialize_interval: the interval arrives as a string and
   is trimmed then parsed as u64; a non-string or unparsable
   value is a serde custom error. *)
let deserialize_interval = function
  | J.Str text -> (
      match int_of_string_opt (String.trim text) with
      | Some value when value >= 0 -> Ok value
      | _ -> Error (io_other "invalid value: string, expected u64"))
  | J.Num text -> (
      match int_of_string_opt text with
      | Some value when value >= 0 -> Ok value
      | _ -> Error (io_other "invalid type: integer, expected a string"))
  | _ -> Error (io_other "invalid type, expected a string")
type user_code_response = {
  device_auth_id : string;
  user_code : string;
  interval : int;
}
let user_code_response_of_json json =
  match
    ( J.get_string "device_auth_id" json,
      match J.get_string "user_code" json with
      | Some _ as code -> code
      | None -> J.get_string "usercode" json )
  with
  | Some device_auth_id, Some user_code -> (
      match J.get "interval" json with
      | None -> Ok { device_auth_id; user_code; interval = 0 }
      | Some interval -> (
          match deserialize_interval interval with
          | Ok interval -> Ok { device_auth_id; user_code; interval }
          | Error _ as error -> error))
  | _ -> Error (io_other "missing field device_auth_id or user_code")
(* request_user_code: POST {api}/deviceauth/usercode
   {client_id}; 404 is the verbatim NotFound wording, other
   non-success statuses carry the status. *)
let request_user_code ~send ~auth_base_url ~client_id =
  let req =
    {
      T.meth = "POST";
      url = auth_base_url ^ "/deviceauth/usercode";
      headers = [ ("Content-Type", "application/json") ];
      body = Some (J.to_string (J.obj [ ("client_id", J.str client_id) ]));
    }
  in
  match send req with
  | Error message -> Error (io_other message)
  | Ok resp ->
      if resp.T.status = 404 then
        Error
          (io_err "not_found"
             "device code login is not enabled for this Codex server. Use \
              the browser login or verify the server URL.")
      else if resp.T.status < 200 || resp.T.status >= 300 then
        Error
          (io_other
             (Printf.sprintf "device code request failed with status %d"
                resp.T.status))
      else
        match J.of_string resp.T.body with
        | Ok json -> user_code_response_of_json json
        | Error message -> Error (io_other message)
let ansi_blue = "\x1b[94m"
let ansi_gray = "\x1b[90m"
let ansi_reset = "\x1b[0m"
let device_code_prompt ~version ~verification_url ~code =
  Printf.sprintf
    "\nWelcome to Codex [v%s%s%s]\n%sOpenAI's command-line coding \
     agent%s\n\nFollow these steps to sign in with ChatGPT using device \
     code authorization:\n\n1. Open this link in your browser and sign in \
     to your account\n   %s%s%s\n\n2. Enter this one-time code %s(expires \
     in 15 minutes)%s\n   %s%s%s\n\n%sContinue only if you started this \
     login in Codex. If a website or another person gave you this code, \
     cancel.%s\n"
    ansi_gray version ansi_reset ansi_gray ansi_reset ansi_blue
    verification_url ansi_reset ansi_gray ansi_reset ansi_blue code ansi_reset
    ansi_gray ansi_reset
let print_device_code_prompt ~version ~verification_url ~code =
  print_endline (device_code_prompt ~version ~verification_url ~code)
type device_code = {
  verification_url : string;
  user_code : string;
  device_auth_id : string;
  interval : int;
}
let request_device_code_with ~send (opts : L.server_options) =
  let base_url = trim_end_slashes opts.L.issuer in
  let api_base_url = base_url ^ "/api/accounts" in
  match request_user_code ~send ~auth_base_url:api_base_url ~client_id:opts.L.client_id with
  | Error _ as error -> error
  | Ok user_code ->
      Ok
        {
          verification_url = base_url ^ "/codex/device";
          user_code = user_code.user_code;
          device_auth_id = user_code.device_auth_id;
          interval = user_code.interval;
        }
(* poll_for_token: 403/404 keep polling at the interval (capped
   by the 15-minute budget), success decodes the code triple,
   anything else fails with the status.  Sleep/now injected. *)
type code_success_response = {
  authorization_code : string;
  code_challenge : string;
  code_verifier : string;
}
let poll_for_token_with ~send ~sleep ~now ~auth_base_url ~device_auth_id
    ~user_code ~interval =
  let max_wait = 15. *. 60. in
  let start = now () in
  let rec loop () =
    let req =
      {
        T.meth = "POST";
        url = auth_base_url ^ "/deviceauth/token";
        headers = [ ("Content-Type", "application/json") ];
        body =
          Some
            (J.to_string
               (J.obj
                  [
                    ("device_auth_id", J.str device_auth_id);
                    ("user_code", J.str user_code);
                  ]));
      }
    in
    match send req with
    | Error message -> Error (io_other message)
    | Ok resp ->
        if resp.T.status >= 200 && resp.T.status < 300 then
          match J.of_string resp.T.body with
          | Ok json -> (
              match
                ( J.get_string "authorization_code" json,
                  J.get_string "code_challenge" json,
                  J.get_string "code_verifier" json )
              with
              | Some authorization_code, Some code_challenge, Some code_verifier
                ->
                  Ok { authorization_code; code_challenge; code_verifier }
              | _ -> Error (io_other "missing field in device auth response"))
          | Error message -> Error (io_other message)
        else if resp.T.status = 403 || resp.T.status = 404 then
          let elapsed = now () -. start in
          if elapsed >= max_wait then
            Error (io_other "device auth timed out after 15 minutes")
          else begin
            sleep (min (float_of_int interval) (max_wait -. elapsed));
            loop ()
          end
        else
          Error
            (io_other
               (Printf.sprintf "device auth failed with status %d" resp.T.status))
  in
  loop ()
(* ================= revoke本体 ================= *)
type revoke_token_kind = Revoke_access | Revoke_refresh
let revoke_token_kind_as_str = function
  | Revoke_access -> "access_token"
  | Revoke_refresh -> "refresh_token"
let revoke_token_kind_client_id = function
  | Revoke_access -> None
  | Revoke_refresh -> Some (A.oauth_client_id ())
let revoke_http_timeout_seconds = 10.0
(* resolved_auth_mode: explicit mode wins, an API key implies
   ApiKey, otherwise Chatgpt. *)
let resolved_auth_mode (auth : A.auth_dot_json) =
  match auth.A.auth_mode with
  | Some mode -> mode
  | None -> if auth.A.openai_api_key <> None then A.Api_key else A.Chatgpt
let managed_chatgpt_tokens (auth : A.auth_dot_json) =
  if resolved_auth_mode auth = A.Chatgpt then auth.A.tokens else None
let revocable_token auth =
  match managed_chatgpt_tokens auth with
  | None -> None
  | Some tokens ->
      if tokens.A.refresh_token <> "" then
        Some (tokens.A.refresh_token, Revoke_refresh)
      else if tokens.A.access_token <> "" then
        Some (tokens.A.access_token, Revoke_access)
      else None
let collect_logout_grant grants auth =
  match revocable_token auth with
  | None -> grants
  | Some token ->
      if List.exists (fun grant -> revocable_token grant = Some token) grants
      then grants
      else grants @ [ auth ]
(* derive_revoke_token_endpoint: same origin, path replaced
   with /oauth/revoke, query dropped. *)
let derive_revoke_token_endpoint refresh_endpoint =
  match Codex_http_client.parse_url refresh_endpoint with
  | None -> None
  | Some parts -> (
      match parts.Codex_http_client.host with
      | None -> None
      | Some host ->
          let authority =
            host
            ^
            match parts.Codex_http_client.port with
            | Some port -> ":" ^ string_of_int port
            | None -> ""
          in
          Some
            (Printf.sprintf "%s://%s/oauth/revoke"
               parts.Codex_http_client.scheme authority))
let revoke_token_endpoint ?(getenv = Sys.getenv_opt) () =
  match getenv A.revoke_token_url_override_env_var with
  | Some endpoint -> endpoint
  | None -> (
      match getenv A.refresh_token_url_override_env_var with
      | Some refresh_endpoint -> (
          match derive_revoke_token_endpoint refresh_endpoint with
          | Some endpoint -> endpoint
          | None -> A.revoke_token_url)
      | None -> A.revoke_token_url)
(* revoke_oauth_token: JSON {token, token_type_hint,
   client_id?} with the 10s timeout; non-success carries
   "failed to revoke {kind}: {status}: {parsed message}". *)
let revoke_oauth_token ~send ~endpoint ~token ~kind =
  let fields =
    [
      ("token", J.str token);
      ("token_type_hint", J.str (revoke_token_kind_as_str kind));
    ]
    @ (match revoke_token_kind_client_id kind with
       | Some client_id -> [ ("client_id", J.str client_id) ]
       | None -> [])
  in
  let req =
    {
      T.meth = "POST";
      url = endpoint;
      headers = [ ("Content-Type", "application/json") ];
      body = Some (J.to_string (J.obj fields));
    }
  in
  match send req with
  | Error message -> Error (io_other message)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then Ok ()
      else
        Error
          (io_other
             (Printf.sprintf "failed to revoke %s: %d: %s"
                (revoke_token_kind_as_str kind) resp.T.status
                (AM.try_parse_error_message resp.T.body)))
let revoke_auth_tokens_with ~send ?getenv auth =
  match Option.bind auth revocable_token with
  | None -> Ok ()
  | Some (token, kind) ->
      revoke_oauth_token ~send
        ~endpoint:(revoke_token_endpoint ?getenv ())
        ~token ~kind
(* ================= storage serde / record本体 ================= *)
(* deserialize_optional_non_empty_string: null/missing and the
   empty string all decode to None; any other string survives. *)
let deserialize_optional_non_empty_string = function
  | None | Some J.Null -> Ok None
  | Some (J.Str "") -> Ok None
  | Some (J.Str value) -> Ok (Some value)
  | Some _ -> Error (io_other "invalid type, expected an optional string")
(* serialize_optional_string_as_empty: None writes "" (the
   on-disk shape older readers expect), Some writes itself. *)
let serialize_optional_string_as_empty = function
  | None -> J.str ""
  | Some value -> J.str value
(* token_data id-token serde: the JWT string is the wire shape;
   decoding parses ChatGPT claims, encoding emits raw_jwt. *)
let deserialize_id_token = function
  | J.Str jwt -> (
      match A.parse_chatgpt_jwt_claims jwt with
      | Ok info -> Ok info
      | Error message -> Error (io_other message))
  | _ -> Error (io_other "invalid type, expected a string")
let serialize_id_token (info : A.id_token_info) = J.str info.A.raw_jwt
(* read_record: open + read + deserialize, with the verbatim
   invalid-JSON context; NotFound keeps its kind so callers can
   treat a missing auth.json as no credentials. *)
let read_record path decode =
  match read_file path with
  | Error _ as error -> error
  | Ok contents -> (
      match J.of_string contents with
      | Error message ->
          Error
            (io_err "invalid_data"
               ("failed to deserialize CLI auth from file: " ^ message))
      | Ok json -> (
          match decode json with
          | Ok value -> Ok value
          | Error message ->
              Error
                (io_err "invalid_data"
                   ("failed to deserialize CLI auth from file: " ^ message))))
let read_auth_record path = read_record path A.auth_dot_json_of_json
let get_auth_file codex_home = Filename.concat codex_home "auth.json"
let delete_file_if_exists codex_home =
  let path = get_auth_file codex_home in
  if Sys.file_exists path then begin
    Sys.remove path;
    Ok true
  end
  else Ok false
(* remove_record: collect distinct logout grants from the root
   record (ChatGPT mode only) and every other_sessions entry
   before/around the delete; a read failure only warns (the
   delete still runs), a delete failure propagates, and grants
   collect only when something was actually removed. *)
let remove_record ~grants ~read ~delete =
  match grants with
  | None -> delete ()
  | Some grants -> (
      let record =
        match read () with Ok record -> record | Error _ -> None
      in
      match delete () with
      | Error _ as error -> error
      | Ok removed ->
          if removed then
            (match record with
             | None -> ()
             | Some json ->
                 let others =
                   match J.get "other_sessions" json with
                   | Some (J.Arr items) -> items
                   | _ -> []
                 in
                 (match A.auth_dot_json_of_json json with
                  | Ok auth when resolved_auth_mode auth = A.Chatgpt ->
                      grants := collect_logout_grant !grants auth
                  | _ -> ());
                 List.iter
                   (fun item ->
                     match A.auth_dot_json_of_json item with
                     | Ok auth -> grants := collect_logout_grant !grants auth
                     | Error _ -> ())
                   others);
          Ok removed)
let remove_auth_record ~codex_home ~grants =
  remove_record ~grants
    ~read:(fun () ->
      match read_record (get_auth_file codex_home) (fun json -> Ok json) with
      | Ok json -> Ok (Some json)
      | Error error when error.kind = "not_found" -> Ok None
      | Error _ as error -> error)
    ~delete:(fun () -> delete_file_if_exists codex_home)
(* storage_commit inactive_grants_for_logout: every hidden
   session's auth, in document order. *)
let inactive_grants_for_logout (document : Codex_saved_accounts.auth_document option) =
  match document with
  | None -> []
  | Some document ->
      List.map
        (fun (login : Codex_saved_accounts.saved_login) -> login.Codex_saved_accounts.auth)
        document.Codex_saved_accounts.other_sessions
(* compare_and_save_locked preserve-sessions gate + the
   pending-source refresh-token hand-off: when the previous
   grant had no login owner and the refresh token rotated, a
   pending saved-account source still holding the old token
   adopts the new one. *)
let preserve_sessions_for_compare ~expected ~auth ~mode ~saved_accounts_decision =
  resolved_auth_mode expected = A.Chatgpt
  && resolved_auth_mode auth = A.Chatgpt
  && mode <> AM.Ephemeral
  && saved_accounts_decision <> Some false
let compare_and_save_locked ~expected ~auth ~mode ~saved_accounts_decision
    ~pending_source_refresh_token ~compare_and_save =
  let preserve =
    preserve_sessions_for_compare ~expected ~auth ~mode
      ~saved_accounts_decision
  in
  match compare_and_save ~expected ~auth ~preserve_sessions:preserve with
  | Error _ as error -> error
  | Ok () ->
      (match (expected.A.tokens, auth.A.tokens) with
       | Some previous, Some updated
         when previous.A.login_owner_id = None
              && previous.A.refresh_token <> updated.A.refresh_token -> (
           match !pending_source_refresh_token with
           | Some current when current = previous.A.refresh_token ->
               pending_source_refresh_token := Some updated.A.refresh_token
           | _ -> ())
       | _ -> ());
      Ok ()
(* storage telemetry record_secure_failure: secure-error record
   plus the save-failure (stage, reason) classification. *)
type storage_telemetry = {
  mutable secure_errors : string list;
  mutable save_failures : (string * string) list;
}
let storage_telemetry_create () = { secure_errors = []; save_failures = [] }
let save_failure_classification error stage =
  let reason =
    if contains_sub error.message "keyring" then "keyring_unavailable"
    else if error.kind = "permission_denied" then "permission_denied"
    else if error.kind = "invalid_data" then "invalid_document"
    else "io_error"
  in
  (stage, reason)
let record_secure_failure telemetry error stage =
  telemetry.secure_errors <- telemetry.secure_errors @ [ error.kind ];
  telemetry.save_failures <-
    telemetry.save_failures @ [ save_failure_classification error stage ]
let record_save_read_error telemetry error =
  record_secure_failure telemetry error "document_load"
(* ---------- registry ---------- *)
let registry = [
    "maybe_build_rustls_client_config_with_env"; "build_rustls_client_config_with_env"; "run_probe"; "build_probe_client";
    "post_probe_request"; "bounded_response_stream"; "bounded_response_bytes"; "rustls_client_for_route";
    "send_authorized"; "create_client_for_route_async_with_builder"; "invalidate_owner"; "resolve_credentials_with_browser";
    "resolve_access_token"; "refresh_access_token"; "persist_pending"; "reconcile_stored_token";
    "refresh"; "load_token_async"; "save_token"; "authorize_with_browser";
    "automatic_login"; "try_start_login"; "logout"; "validate_oauth_url";
    "validate_config"; "publish_status"; "login_required_error"; "callback_listener_wait";
    "process_request"; "send_response_with_disconnect"; "send_code_exchange_request"; "exchange_code_for_tokens_with";
    "build_authorize_url"; "run_login_server_with"; "block_until_done_with_callback_result"; "deserialize_interval";
    "request_user_code"; "print_device_code_prompt"; "poll_for_token_with"; "managed_chatgpt_tokens";
    "resolved_auth_mode"; "derive_revoke_token_endpoint"; "revoke_oauth_token"; "collect_logout_grant";
    "deserialize_optional_non_empty_string"; "serialize_optional_string_as_empty"; "deserialize_id_token"; "serialize_id_token";
    "read_record"; "remove_record"; "inactive_grants_for_logout"; "compare_and_save_locked";
    "record_secure_failure";
  ]
let registry_count = List.length registry
let codex_provider_root_tls_login_execution_registry_count = registry_count
