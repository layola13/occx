(* Completeness deepening round 28 (2026-12-25): provider OAuth
   session execution本体, semantic 1:1 at 52baeae.  Transcribes
   the executing layer round 13 left as entry-point ladders and
   codex_oauth_session_store left as persistence/decision logic:
   login/src/oauth_session.rs whole (OAuthSessionError,
   OAuthSessionManager::{new, without_interactive_login,
   interactive_login_allowed, begin_request, resolve_access_
   token, refresh_access_token, resolve_with_browser,
   resolve_credentials_with_browser, persist_pending,
   reconcile_stored_token, refresh, logout, credential_id,
   storage_id, load_token, save_token, automatic_login,
   authorize_with_browser, oauth}, RefreshPolicy::can_reuse,
   LocalSession / OAuthSessionCache / ResolvedGrant,
   set_cached_token owner invalidation, GatewayTokenProvider
   arm, token_is_usable, validate_config),
   oauth_session_login.rs whole (OAuthLoginControl::{for_host,
   for_runtime, session, require_explicit_login,
   allow_automatic_login}, subscribe_oauth_session_status,
   OAuthLoginAttempt::{login, login_with_device_code,
   replace_login}, OAuthSessionStatus/Snapshot/Change,
   try_start_login, start_login_if_missing, needs_login,
   start_reauth_if_required, authorization_id, login, config,
   shares_credentials_with, publish_status, login_required_
   error, lock_cached_token, status, status_blocking,
   snapshot_status, login_with_browser, login_with_device_
   code, authorize_with_device_code, login_with_method,
   LoginStatusGuard, open_browser),
   oauth_session_callback.rs whole (CallbackListener loopback
   thread, wait with the 10-minute browser timeout),
   oauth_session_request.rs whole (OAuthRequestCredentials,
   OAuthSessionBinding::{is_current, changed}, binding,
   resolve_bound_access_token, OAuthSessionRequest::
   {credentials, reject_credentials, is_recovering}), and the
   storage/token arms they ride on (try_lock_login,
   lock_credentials, StoredToken/TokenResponse strict serde,
   into_stored, endpoint_error).

   Execution is real: the credential file lock (60s/50ms) and
   the per-credential login lock are held across refresh,
   persistence and replace-login publication exactly where
   upstream holds them; pending rotated credentials survive a
   failed save and reconcile against the stored baseline;
   status publication is deduplicated with the NotReady
   re-notify arm; the callback listener is a real loopback
   socket thread answering 400/404/success pages; browser and
   device authorization run through injectable handoffs with
   the token exchange over the sqrequest seam (form encoding,
   20s, 8KiB error-body limit, no redirects/logging).
   Copy complete first; literals verbatim.  Credential values
   never logged; Debug shapes redact them. *)

module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module P = Codex_provider_info
module OS = Codex_oauth_session_store
module T = Codex_transport

type io_error = { kind : string; message : string }

let io_error kind message = { kind; message }
let other_error message = io_error "Other" message
let ( let* ) r f = match r with Ok v -> f v | Error e -> Error e
let map_string_error = function Ok v -> Ok v | Error m -> Error (other_error m)

let refresh_skew_seconds = 30L
let http_timeout_seconds = 20
let browser_timeout_seconds = 10 * 60
let gateway_login_failure =
  "Gateway sign-in failed; check the gateway configuration and credential store."

(* OAuthSessionError *)
type oauth_session_error =
  | Login_required
  | Device_login_required
  | Login_in_progress

let oauth_session_error_message = function
  | Login_required -> OS.oauth_session_error_to_string OS.Login_required
  | Device_login_required ->
      OS.oauth_session_error_to_string OS.Device_login_required
  | Login_in_progress -> OS.oauth_session_error_to_string OS.Login_in_progress

let session_error kind variant =
  io_error kind (oauth_session_error_message variant)

let is_login_required error =
  error.message = oauth_session_error_message Login_required

(* OAuthSessionStatus *)
type status =
  | Not_ready
  | Started
  | Succeeded
  | Failed of string

type status_snapshot = {
  snapshot_status : status;
  credential : OS.stored_token option;
}

type status_change = {
  change_config : P.oauth_session_config;
  change_status : status;
}

(* RefreshPolicy *)
type refresh_policy =
  | When_expired
  | Observe_stored
  | After_rejection of string

let token_is_usable ?now token = OS.token_is_usable ?now token

let policy_can_reuse ?now policy token =
  token_is_usable ?now token
  &&
  match policy with
  | When_expired | Observe_stored -> true
  | After_rejection rejected -> token.OS.access_token <> rejected

type refresh_outcome =
  | Credentials of OS.stored_token
  | Login_required_outcome

(* OAuthSessionCache *)
type session_cache = {
  mutable token : OS.stored_token option;
  mutable pending : OS.stored_token option;
  mutable login_required : OS.stored_token option;
}

let cache_default () = { token = None; pending = None; login_required = None }

(* LocalSession: shared by managers with the same credential id
   and store, regardless of callback port *)
type local_session = {
  cached : session_cache;
  cache_mutex : Mutex.t;
  owner_generation : int ref;
  status : status_snapshot option ref;
  status_mutex : Mutex.t;
  mutable refcount : int;
}

let local_session_create () =
  {
    cached = cache_default ();
    cache_mutex = Mutex.create ();
    owner_generation = ref 0;
    status = ref None;
    status_mutex = Mutex.create ();
    refcount = 0;
  }

(* OAuthLoginControl *)
type login_control = {
  explicit_login : bool ref;
  sessions : (string * P.oauth_credentials_store * local_session) list ref;
  sessions_mutex : Mutex.t;
  subscribers : (status_change -> unit) list ref;
  mutable control_refs : int;
}

let login_control_create () =
  {
    explicit_login = ref false;
    sessions = ref [];
    sessions_mutex = Mutex.create ();
    subscribers = ref [];
    control_refs = 0;
  }

(* for_host registry: keyed by (codex_home, http factory);
   retained while managers or subscribers keep it alive *)
let controls : (string * string * login_control) list ref = ref []
let controls_mutex = Mutex.create ()

let control_for_host codex_home factory_id =
  Mutex.lock controls_mutex;
  controls :=
    List.filter
      (fun (_, _, control) ->
        control.control_refs > 1 || !(control.subscribers) <> [])
      !controls;
  let found =
    List.find_opt
      (fun (home, factory, _) -> home = codex_home && factory = factory_id)
      !controls
  in
  let control =
    match found with
    | Some (_, _, control) -> control
    | None ->
        let control = login_control_create () in
        controls := !controls @ [ (codex_home, factory_id, control) ];
        control
  in
  control.control_refs <- control.control_refs + 1;
  Mutex.unlock controls_mutex;
  control

let control_for_runtime codex_home factory_id =
  control_for_host codex_home factory_id

let control_session control id store =
  Mutex.lock control.sessions_mutex;
  control.sessions :=
    List.filter (fun (_, _, session) -> session.refcount > 0) !(control.sessions);
  let found =
    List.find_opt
      (fun (key, mode, session) -> key = id && mode = store && session.refcount > 0)
      !(control.sessions)
  in
  let session =
    match found with
    | Some (_, _, session) -> session
    | None ->
        let session = local_session_create () in
        control.sessions := !(control.sessions) @ [ (id, store, session) ];
        session
  in
  session.refcount <- session.refcount + 1;
  Mutex.unlock control.sessions_mutex;
  session

let require_explicit_login control = control.explicit_login := true
let allow_automatic_login control = control.explicit_login := false

(* subscribe_oauth_session_status *)
let subscribe_status control subscriber =
  control.subscribers := !(control.subscribers) @ [ subscriber ];
  fun () ->
    control.subscribers :=
      List.filter (fun candidate -> candidate != subscriber) !(control.subscribers)

let publish_change control change =
  List.iter
    (fun subscriber -> try subscriber change with _ -> ())
    !(control.subscribers)

(* ---------- manager ---------- *)

type send_fn = T.http_request -> (T.http_response, string) result

type device_prompt = { verification_url : string; user_code : string }

type manager = {
  control : login_control;
  session : local_session;
  config : P.oauth_session_config;
  codex_home : string;
  storage : OS.storage;
  allow_interactive_login : bool ref;
  send : send_fn;
  open_browser_hook : (string -> unit) ref;
  prefer_device_hook : (unit -> bool) ref;
  device_authorize_hook :
    (endpoint:string ->
    present:(device_prompt -> unit) ->
    (OS.token_response, io_error) result)
    ref;
  status_tx : login_control;
}

let storage_id = OS.storage_id
let credential_id manager = storage_id ~codex_home:manager.codex_home manager.config

let manager_create ~config ~codex_home ~factory_id ~send ~load_key ~save_key () =
  (* HttpClientBuilder without_redirects/without_request_logging
     respecting outbound proxy policy; construction failure
     wording verbatim *)
  match
    Codex_http_client.validate_endpoint_url config.P.token_url
      "provider OAuth token endpoint"
  with
  | Error _ -> Error (other_error "failed to create provider OAuth HTTP client")
  | Ok _ ->
      let control = control_for_host codex_home factory_id in
      let session =
        control_session control (storage_id ~codex_home config)
          config.P.credentials_store
      in
      Ok
        {
          control;
          session;
          config;
          codex_home;
          storage =
            OS.storage_new ~codex_home ~mode:config.P.credentials_store
              ~load_key ~save_key;
          allow_interactive_login = ref true;
          send;
          open_browser_hook = ref (fun _ -> ());
          prefer_device_hook =
            ref (fun () -> Codex_auth_modes.prefer_device_login ());
          device_authorize_hook =
            ref
              (fun ~endpoint:_ ~present:_ ->
                Error (io_error "Unsupported" "device authorization unavailable"));
          status_tx = control;
        }

let without_interactive_login manager =
  { manager with allow_interactive_login = ref false }

let interactive_login_allowed manager =
  !(manager.allow_interactive_login) && not !(manager.control.explicit_login)

let config_of manager = manager.config

let shares_credentials_with manager config =
  manager.config.P.credentials_store = config.P.credentials_store
  && credential_id manager = storage_id ~codex_home:manager.codex_home config

let manager_debug manager =
  Printf.sprintf "OAuthSessionManager { config: %s, .. }"
    manager.config.P.client_id

(* set_cached_token: removing/replacing the grant invalidates
   the owner generation; first load and same-grant refresh keep
   queued work valid *)
let set_cached_token manager cache token =
  (match cache.token with
   | Some previous ->
       let replaced =
         match token with
         | None -> true
         | Some next -> next.OS.authorization_id <> previous.OS.authorization_id
       in
       if replaced then
         manager.session.owner_generation :=
           !(manager.session.owner_generation) + 1
   | None -> ());
  cache.token <- token

let invalidate_owner manager =
  manager.session.owner_generation := !(manager.session.owner_generation) + 1

type binding = { binding_session : local_session; generation : int }

let binding_of manager =
  {
    binding_session = manager.session;
    generation = !(manager.session.owner_generation);
  }

let binding_is_current binding =
  !(binding.binding_session.owner_generation) = binding.generation

let binding_equal a b =
  a.binding_session == b.binding_session && a.generation = b.generation

(* changed(): wait until the owner generation moves *)
let binding_changed ?(timeout_seconds = 60.0) binding =
  let deadline = Unix.gettimeofday () +. timeout_seconds in
  while
    binding_is_current binding && Unix.gettimeofday () < deadline
  do
    Unix.sleepf 0.01
  done

type resolved_grant = {
  grant_token : OS.stored_token;
  grant_binding : binding;
}

let resolved manager token =
  { grant_token = token; grant_binding = binding_of manager }

(* publish_status: Started carries no credential; terminal
   statuses keep theirs; identical status+credential is
   deduplicated, a status change notifies subscribers *)
let publish_status manager status credential =
  let credential =
    match status with Started -> None | _ -> credential
  in
  Mutex.lock manager.session.status_mutex;
  let previous = !(manager.session.status) in
  let changed =
    match previous with
    | None -> true
    | Some snapshot -> snapshot.snapshot_status <> status
  in
  let identical =
    (not changed)
    &&
    match previous with
    | Some snapshot -> snapshot.credential = credential
    | None -> false
  in
  if not identical then begin
    manager.session.status :=
      Some { snapshot_status = status; credential };
    if changed then
      publish_change manager.status_tx
        { change_config = manager.config; change_status = status }
  end;
  Mutex.unlock manager.session.status_mutex;
  changed

(* login_required_error: re-notify NotReady even when the
   publisher deduplicates *)
let login_required_error manager credential =
  if not (publish_status manager Not_ready credential) then
    publish_change manager.status_tx
      { change_config = manager.config; change_status = Not_ready };
  session_error "PermissionDenied" Login_required

let snapshot_of manager = !(manager.session.status)

(* snapshot_status: unseen = NotReady; expired Succeeded
   downgrades to NotReady with notification, atomically *)
let snapshot_status manager =
  Mutex.lock manager.session.status_mutex;
  let result =
    match !(manager.session.status) with
    | None -> Not_ready
    | Some snapshot ->
        let expired =
          snapshot.snapshot_status = Succeeded
          &&
          match snapshot.credential with
          | Some token -> not (token_is_usable token)
          | None -> true
        in
        if expired then begin
          manager.session.status :=
            Some { snapshot with snapshot_status = Not_ready };
          publish_change manager.status_tx
            { change_config = manager.config; change_status = Not_ready };
          Not_ready
        end
        else snapshot.snapshot_status
  in
  Mutex.unlock manager.session.status_mutex;
  result

(* lock_cached_token: a Started status rejects with
   LoginInProgress instead of queueing behind the login *)
let lock_cached_token manager =
  match snapshot_of manager with
  | Some { snapshot_status = Started; _ } ->
      Error (session_error "WouldBlock" Login_in_progress)
  | _ ->
      Mutex.lock manager.session.cache_mutex;
      (match snapshot_of manager with
       | Some { snapshot_status = Started; _ } ->
           Mutex.unlock manager.session.cache_mutex;
           Error (session_error "WouldBlock" Login_in_progress)
       | _ -> Ok manager.session.cached)

let unlock_cached_token manager = Mutex.unlock manager.session.cache_mutex

let with_cached manager f =
  match lock_cached_token manager with
  | Error e -> Error e
  | Ok cache ->
      let result = try f cache with exn -> unlock_cached_token manager; raise exn in
      unlock_cached_token manager;
      result

(* storage arms *)
let load_token manager =
  map_string_error (OS.storage_load manager.storage (credential_id manager))

let save_token manager token =
  map_string_error (OS.storage_save manager.storage (credential_id manager) token)

let lock_credentials manager =
  map_string_error (OS.lock_credentials ~codex_home:manager.codex_home ())

let validate_config manager = map_string_error (OS.validate_config manager.config)

(* persist_pending: rotated credentials stay pending until the
   save succeeds; the credential lock is held by the caller *)
let persist_pending manager cache =
  match cache.pending with
  | None -> Error (other_error "provider OAuth credentials are missing")
  | Some token ->
      let* () = save_token manager token in
      let saved = cache.pending in
      cache.pending <- None;
      set_cached_token manager cache saved;
      cache.login_required <- None;
      Ok token

(* reconcile_stored_token *)
let reconcile_stored_token manager cache =
  let* stored = load_token manager in
  if stored = None || stored <> cache.token then begin
    set_cached_token manager cache stored;
    cache.pending <- None
  end;
  if cache.pending <> None then
    let* _token = persist_pending manager cache in
    Ok ()
  else Ok ()

(* oauth(): form encoding, 20s, 8KiB error-body limit *)
let oauth_endpoint manager =
  Codex_login_flow.gateway_oauth_endpoint ~url:manager.config.P.token_url
    ~client_id:manager.config.P.client_id

let decode_token_response body =
  match J.of_string body with
  | Ok json -> (
      match OS.token_response_of_json json with
      | Some response -> Ok response
      | None -> Error `Invalid)
  | Error _ -> Error `Invalid

let endpoint_error_of manager grant_type redirect_uri error =
  match error with
  | Codex_login_flow.Exchange_rejected rejection ->
      let kind, message =
        OS.endpoint_error_rejected ~config:manager.config ~grant_type
          ~redirect_uri
          {
            OS.status = rejection.Codex_login_flow.rejection_status;
            detail =
              Codex_login_flow.token_error_detail_display
                rejection.Codex_login_flow.rejection_detail;
            request_id = rejection.Codex_login_flow.rejection_request_id;
          }
      in
      let kind =
        match kind with
        | "permission_denied" -> "PermissionDenied"
        | _ -> "Other"
      in
      io_error kind message
  | Codex_login_flow.Exchange_transport _ ->
      other_error (OS.endpoint_error_transport ~config:manager.config)
  | Codex_login_flow.Exchange_invalid_response ->
      io_error "InvalidData" OS.endpoint_error_invalid_response

(* refresh: credential lock held across both attempts;
   reconcile before choosing a token; 400 invalid_grant /
   unauthorized_client / unsupported_grant_type requires login
   without disabling refresh *)
let refresh manager cache policy =
  let* credential_lock = lock_credentials manager in
  let finish result =
    Unix.close credential_lock;
    result
  in
  let rec attempt remaining =
    if remaining = 0 then Ok `Exhausted
    else
      match reconcile_stored_token manager cache with
      | Error e -> Error e
      | Ok () -> (
          match cache.token with
          | Some token when policy_can_reuse policy token ->
              Ok (`Credentials token)
          | _ -> (
              match
                Option.bind cache.token (fun token -> token.OS.refresh_token)
              with
              | None -> Ok `Exhausted
              | Some refresh_token -> (
                  match
                    Codex_login_flow.oauth_refresh ~send:manager.send
                      ~endpoint:(oauth_endpoint manager) ~refresh_token
                      ~resource:manager.config.P.resource ~refresh_reason:None
                      ~decode:decode_token_response
                  with
                  | Ok response -> (
                      match
                        OS.token_response_into_stored response cache.token
                      with
                      | Error message -> Error (other_error message)
                      | Ok stored ->
                          cache.pending <- Some stored;
                          (match persist_pending manager cache with
                           | Ok token -> Ok (`Credentials token)
                           | Error e -> Error e))
                  | Error (Codex_login_flow.Exchange_rejected rejection)
                    when rejection.Codex_login_flow.rejection_status = 400
                         && List.mem
                              rejection.Codex_login_flow.rejection_detail
                                .Codex_login_flow.detail_error_code
                              [
                                Some "invalid_grant";
                                Some "unauthorized_client";
                                Some "unsupported_grant_type";
                              ] -> (
                      match load_token manager with
                      | Error e -> Error e
                      | Ok stored ->
                          if stored = cache.token then Ok `Exhausted
                          else attempt (remaining - 1))
                  | Error error ->
                      Error (endpoint_error_of manager "refresh_token" None error))))
  in
  finish
    (match attempt 2 with
     | Error e -> Error e
     | Ok (`Credentials token) -> Ok (Credentials token)
     | Ok `Exhausted -> (
         match load_token manager with
         | Error e -> Error e
         | Ok stored ->
             if stored <> cache.token then begin
               set_cached_token manager cache stored;
               cache.pending <- None;
               match cache.token with
               | Some token when policy_can_reuse policy token ->
                   Ok (Credentials token)
               | _ -> Ok Login_required_outcome
             end
             else Ok Login_required_outcome))

(* ---------- callback listener ---------- *)

type callback_listener = {
  server : Unix.file_descr;
  redirect_uri : string;
  result : (string, io_error) result option ref;
  result_mutex : Mutex.t;
  mutable closed : bool;
}

let callback_respond fd status body content_type =
  let reason =
    match status with
    | 200 -> "OK"
    | 400 -> "Bad Request"
    | 404 -> "Not Found"
    | _ -> "Error"
  in
  let response =
    Printf.sprintf
      "HTTP/1.1 %d %s\r\nContent-Length: %d\r\n%sConnection: close\r\n\r\n%s"
      status reason (String.length body)
      (match content_type with
       | Some value -> "Content-Type: " ^ value ^ "\r\n"
       | None -> "")
      body
  in
  let bytes = Bytes.of_string response in
  let rec write offset =
    if offset < Bytes.length bytes then
      let written = Unix.write fd bytes offset (Bytes.length bytes - offset) in
      write (offset + written)
  in
  try write 0 with Unix.Unix_error _ -> ()

let callback_listener_create redirect_port expected_state =
  let port = Option.value redirect_port ~default:0 in
  let server = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt server Unix.SO_REUSEADDR true;
  let bind_result =
    try
      Unix.bind server (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
      Unix.listen server 16;
      Ok ()
    with Unix.Unix_error _ ->
      Error (other_error "failed to bind provider OAuth loopback callback")
  in
  match bind_result with
  | Error e ->
      Unix.close server;
      Error e
  | Ok () ->
      let bound_port =
        match Unix.getsockname server with
        | Unix.ADDR_INET (_, bound) -> bound
        | _ -> port
      in
      let listener =
        {
          server;
          redirect_uri =
            Printf.sprintf "http://127.0.0.1:%d/callback" bound_port;
          result = ref None;
          result_mutex = Mutex.create ();
          closed = false;
        }
      in
      let _thread =
        Thread.create
          (fun () ->
            let rec loop () =
              if listener.closed then ()
              else
                match
                  try Some (Unix.accept server) with Unix.Unix_error _ -> None
                with
                | None -> ()
                | Some (client, _) ->
                    let buffer = Bytes.create 8192 in
                    let received =
                      try Unix.read client buffer 0 (Bytes.length buffer)
                      with Unix.Unix_error _ -> 0
                    in
                    let request = Bytes.sub_string buffer 0 received in
                    let request_line =
                      match String.split_on_char '\n' request with
                      | line :: _ -> U.trim line
                      | [] -> ""
                    in
                    let target =
                      match String.split_on_char ' ' request_line with
                      | _ :: target :: _ -> target
                      | _ -> ""
                    in
                    let path, query =
                      match String.index_opt target '?' with
                      | Some i ->
                          ( String.sub target 0 i,
                            String.sub target (i + 1)
                              (String.length target - i - 1) )
                      | None -> (target, "")
                    in
                    if target = "" || not (U.starts_with ~prefix:"/" target)
                    then begin
                      callback_respond client 400 "Invalid OAuth callback" None;
                      Unix.close client;
                      loop ()
                    end
                    else
                      match
                        OS.callback_handle ~expected_state ~path ~query
                      with
                      | OS.Callback_continue (status, body) ->
                          callback_respond client status body None;
                          Unix.close client;
                          loop ()
                      | OS.Callback_done outcome ->
                          let result =
                            match outcome with
                            | Ok code -> Ok code
                            | Error message ->
                                if
                                  message
                                  = "provider OAuth authorization was denied"
                                then
                                  Error (io_error "PermissionDenied" message)
                                else Error (other_error message)
                          in
                          (match result with
                           | Ok _ ->
                               callback_respond client 200
                                 OS.callback_success_body
                                 (Some "text/html; charset=utf-8")
                           | Error _ ->
                               callback_respond client 400 "Sign-in failed."
                                 None);
                          Unix.close client;
                          Mutex.lock listener.result_mutex;
                          listener.result := Some result;
                          Mutex.unlock listener.result_mutex
            in
            loop ())
          ()
      in
      Ok listener

let callback_wait ?(timeout_seconds = float_of_int browser_timeout_seconds)
    listener =
  let deadline = Unix.gettimeofday () +. timeout_seconds in
  let rec poll () =
    Mutex.lock listener.result_mutex;
    let result = !(listener.result) in
    Mutex.unlock listener.result_mutex;
    match result with
    | Some result -> result
    | None ->
        if Unix.gettimeofday () >= deadline then
          Error (other_error "timed out waiting for provider OAuth sign-in")
        else begin
          Unix.sleepf 0.01;
          poll ()
        end
  in
  poll ()

let callback_close listener =
  listener.closed <- true;
  try Unix.close listener.server with Unix.Unix_error _ -> ()

(* open_browser: legacy CLI/TUI handoff *)
let open_browser url =
  Printf.eprintf "Authorize the model provider by opening this URL:\n%s\n%!" url;
  let command =
    if Sys.os_type = "Win32" then "start " ^ Filename.quote url
    else if Sys.file_exists "/usr/bin/open" then "open " ^ Filename.quote url
    else "xdg-open " ^ Filename.quote url
  in
  if Sys.command (command ^ " >/dev/null 2>&1") <> 0 then
    Printf.eprintf "Browser launch failed; open the URL above manually.\n%!"

(* authorize_with_browser *)
let authorize_with_browser manager cache open_browser_fn =
  let pkce = A.generate_pkce () in
  let state = A.generate_state () in
  let* listener =
    callback_listener_create manager.config.P.redirect_port state
  in
  let redirect_uri = listener.redirect_uri in
  let scope = String.concat " " manager.config.P.scopes in
  let session = Codex_login_flow.oauth_session_create manager.config in
  let authorization_url =
    Codex_login_flow.oauth_session_authorize_url session ~redirect_uri ~pkce
      ~state
  in
  ignore scope;
  open_browser_fn authorization_url;
  let code_result = callback_wait listener in
  callback_close listener;
  let* code = code_result in
  (* wait for user interaction without the store lock, then
     serialize issuance and persistence with refreshes *)
  let* credential_lock = lock_credentials manager in
  let finish result =
    Unix.close credential_lock;
    result
  in
  finish
    (let* stored = load_token manager in
     if stored <> cache.token then begin
       set_cached_token manager cache stored;
       cache.pending <- None
     end;
     match
       Codex_login_flow.oauth_exchange_code ~send:manager.send
         ~endpoint:(oauth_endpoint manager) ~code ~redirect_uri ~pkce
         ~resource:manager.config.P.resource ~decode:decode_token_response
     with
     | Error error ->
         Error
           (endpoint_error_of manager "authorization_code" (Some redirect_uri)
              error)
     | Ok response -> (
         match OS.token_response_into_stored response None with
         | Error message -> Error (other_error message)
         | Ok stored ->
             cache.pending <- Some stored;
             let* token = persist_pending manager cache in
             ignore (publish_status manager Succeeded (Some token));
             Ok token))

(* try_start_login / login attempt *)
type login_attempt = {
  attempt_manager : manager;
  attempt_lock : Unix.file_descr;
}

let try_start_login manager =
  match OS.try_lock_login ~codex_home:manager.codex_home (credential_id manager) with
  | Ok fd -> Ok { attempt_manager = manager; attempt_lock = fd }
  | Error message ->
      if message = oauth_session_error_message Login_in_progress then
        Error (session_error "WouldBlock" Login_in_progress)
      else Error (other_error message)

let release_attempt attempt =
  try Unix.close attempt.attempt_lock with Unix.Unix_error _ -> ()

(* automatic_login *)
let automatic_login manager cache open_browser_fn =
  let prefer_device =
    manager.config.P.device_authorization_url <> None
    && !(manager.prefer_device_hook) ()
  in
  if not (interactive_login_allowed manager) then
    Error (login_required_error manager cache.token)
  else if prefer_device then
    Error (session_error "PermissionDenied" Device_login_required)
  else
    let* attempt = try_start_login manager in
    let result = authorize_with_browser manager cache open_browser_fn in
    release_attempt attempt;
    result

(* resolve_credentials_with_browser *)
let resolve_credentials manager policy open_browser_fn =
  let* () = validate_config manager in
  with_cached manager (fun cache ->
      let terminal_status =
        match snapshot_of manager with
        | Some { snapshot_status = Not_ready | Failed _; _ } -> true
        | _ -> false
      in
      let load_if_needed () =
        if
          cache.pending = None
          && (cache.token = None || terminal_status
              || cache.login_required <> None)
        then
          match load_token manager with
          | Ok stored ->
              set_cached_token manager cache stored;
              Ok ()
          | Error e -> Error e
        else Ok ()
      in
      let* () = load_if_needed () in
      if
        cache.pending = None
        && cache.login_required <> None
        && cache.token = cache.login_required
      then
        if interactive_login_allowed manager then
          let* token = automatic_login manager cache open_browser_fn in
          Ok (resolved manager token)
        else Error (login_required_error manager cache.token)
      else if
        cache.pending = None && policy = When_expired
        &&
        match cache.token with
        | Some token -> token_is_usable token
        | None -> false
      then
        let token = Option.get cache.token in
        let terminal_matches =
          match snapshot_of manager with
          | Some snapshot ->
              (match snapshot.snapshot_status with
               | Not_ready | Failed _ -> true
               | _ -> false)
              && snapshot.credential = Some token
          | None -> false
        in
        if not terminal_matches then
          ignore (publish_status manager Succeeded (Some token));
        cache.login_required <- None;
        Ok (resolved manager token)
      else
        (* refresh/persistence/cache update stay alive across
           caller cancellation upstream (spawned task) *)
        let result =
          match refresh manager cache policy with
          | Error e -> Error e
          | Ok (Credentials token) ->
              cache.login_required <- None;
              ignore (publish_status manager Succeeded (Some token));
              Ok token
          | Ok Login_required_outcome ->
              cache.login_required <- cache.token;
              Error (login_required_error manager cache.token)
        in
        let* token =
          match result with
          | Error error
            when is_login_required error && interactive_login_allowed manager ->
              automatic_login manager cache open_browser_fn
          | other -> other
        in
        Ok (resolved manager token))

let resolve_access_token manager =
  let* grant =
    resolve_credentials manager When_expired !(manager.open_browser_hook)
  in
  Ok grant.grant_token.OS.access_token

let refresh_access_token manager rejected =
  let* grant =
    resolve_credentials manager (After_rejection rejected)
      !(manager.open_browser_hook)
  in
  Ok grant.grant_token.OS.access_token

let resolve_bound_access_token manager =
  let* grant =
    resolve_credentials manager When_expired !(manager.open_browser_hook)
  in
  Ok (grant.grant_token.OS.access_token, grant.grant_binding)

(* GatewayTokenProvider arm: never interactive *)
let gateway_access_token manager rejected =
  let session = without_interactive_login manager in
  match rejected with
  | Some token -> refresh_access_token session token
  | None -> resolve_access_token session

(* logout *)
let logout manager =
  with_cached manager (fun cache ->
      let* credential_lock = lock_credentials manager in
      let result =
        match OS.storage_delete manager.storage (credential_id manager) with
        | Error message -> Error (other_error message)
        | Ok removed ->
            invalidate_owner manager;
            cache.token <- None;
            cache.pending <- None;
            cache.login_required <- None;
            ignore (publish_status manager Not_ready None);
            Ok removed
      in
      Unix.close credential_lock;
      result)

(* ---------- login coordination ---------- *)

(* status_blocking *)
let status_blocking manager =
  (* try_lock cache; busy readers get the snapshot *)
  if not (Mutex.try_lock manager.session.cache_mutex) then
    Ok (snapshot_status manager)
  else
    let cache = manager.session.cached in
    let previous_cache =
      {
        token = cache.token;
        pending = cache.pending;
        login_required = cache.login_required;
      }
    in
    let started =
      match snapshot_of manager with
      | Some { snapshot_status = Started; _ } -> true
      | _ -> false
    in
    if started then begin
      Mutex.unlock manager.session.cache_mutex;
      Ok Started
    end
    else begin
      Mutex.unlock manager.session.cache_mutex;
      let stored = load_token manager in
      if not (Mutex.try_lock manager.session.cache_mutex) then
        Ok (snapshot_status manager)
      else
        let result =
          if
            cache.token <> previous_cache.token
            || cache.pending <> previous_cache.pending
            || cache.login_required <> previous_cache.login_required
          then Ok (snapshot_status manager)
          else
            match stored with
            | Error e -> Error e
            | Ok stored ->
                let snapshot = snapshot_of manager in
                let terminal =
                  match snapshot with
                  | Some snapshot -> (
                      match snapshot.snapshot_status with
                      | Not_ready | Failed _ -> Some snapshot
                      | _ -> None)
                  | None -> None
                in
                if
                  (match stored with
                   | Some token -> token_is_usable token
                   | None -> false)
                  && (cache.pending = None || stored <> cache.token)
                  && stored <> cache.login_required
                  &&
                  match terminal with
                  | None -> true
                  | Some snapshot -> stored <> snapshot.credential
                then begin
                  set_cached_token manager cache stored;
                  cache.pending <- None;
                  cache.login_required <- None;
                  ignore
                    (publish_status manager Succeeded cache.token);
                  Ok Succeeded
                end
                else begin
                  if stored = None && cache.token <> None then begin
                    set_cached_token manager cache None;
                    cache.pending <- None
                  end;
                  match terminal with
                  | Some snapshot -> Ok snapshot.snapshot_status
                  | None ->
                      ignore (publish_status manager Not_ready stored);
                      Ok Not_ready
                end
        in
        Mutex.unlock manager.session.cache_mutex;
        result
    end

let status manager = status_blocking manager

(* authorize_with_device_code *)
let authorize_with_device_code manager cache endpoint previous_token present
    browser_fallback =
  match !(manager.device_authorize_hook) ~endpoint ~present with
  | Error error
    when browser_fallback <> None && error.kind = "Unsupported" ->
      let open_browser_fn = Option.get browser_fallback in
      let* _token =
        authorize_with_browser manager cache (fun url -> open_browser_fn url)
      in
      Ok ()
  | Error e -> Error e
  | Ok response -> (
      match OS.token_response_into_stored response None with
      | Error message -> Error (other_error message)
      | Ok token ->
          set_cached_token manager cache previous_token;
          cache.pending <- Some token;
          let* credential_lock = lock_credentials manager in
          let result =
            match load_token manager with
            | Error e -> Error e
            | Ok stored ->
                set_cached_token manager cache stored;
                (match persist_pending manager cache with
                 | Ok _ -> Ok ()
                 | Error e -> Error e)
          in
          Unix.close credential_lock;
          result)

type login_method =
  | Browser_method of (string -> unit)
  | Device_method of {
      endpoint : string;
      present : device_prompt -> unit;
      browser_fallback : (string -> unit) option;
    }

(* login_with_method + LoginStatusGuard *)
let login_with_method manager ~cancelled method_ failure_message =
  let* () = validate_config manager in
  if cancelled () then
    Error (io_error "Interrupted" "Gateway sign-in was canceled")
  else begin
    (* cache lock is taken directly: a concurrent login holds it *)
    Mutex.lock manager.session.cache_mutex;
    let cache = manager.session.cached in
    let guard_credential = ref cache.token in
    let completed = ref false in
    ignore (publish_status manager Started None);
    let result =
      if cancelled () then
        Error (io_error "Interrupted" "Gateway sign-in was canceled")
      else
        match load_token manager with
        | Error e -> Error e
        | Ok stored ->
            guard_credential := stored;
            (match method_ with
             | Browser_method open_browser_fn ->
                 (match authorize_with_browser manager cache open_browser_fn with
                  | Ok _ -> Ok ()
                  | Error e -> Error e)
             | Device_method { endpoint; present; browser_fallback } ->
                 authorize_with_device_code manager cache endpoint
                   !guard_credential present browser_fallback)
    in
    let result =
      match result with
      | Ok () -> Ok ()
      | Error error ->
          (* issuer errors may echo credentials; only safe text
             reaches the returned error and shared status *)
          let message =
            if error.kind = "Interrupted" then "Gateway sign-in was canceled"
            else failure_message
          in
          Error (io_error error.kind message)
    in
    if result = Ok () then guard_credential := cache.token;
    (match result with
     | Ok () ->
         ignore (publish_status manager Succeeded !guard_credential)
     | Error error ->
         ignore
           (publish_status manager (Failed error.message) !guard_credential));
    completed := true;
    ignore completed;
    Mutex.unlock manager.session.cache_mutex;
    result
  end

let attempt_login attempt failure_message =
  let manager = attempt.attempt_manager in
  let result =
    login_with_method manager ~cancelled:(fun () -> false)
      (Browser_method !(manager.open_browser_hook))
      failure_message
  in
  release_attempt attempt;
  result

let attempt_login_with_device_code attempt ~cancelled present browser_fallback
    failure_message =
  let manager = attempt.attempt_manager in
  let result =
    match manager.config.P.device_authorization_url with
    | None ->
        Error
          (other_error
             "The configured gateway does not specify \
              gateway_oauth.device_authorization_url")
    | Some endpoint -> (
        match
          Codex_http_client.validate_endpoint_url endpoint
            "provider OAuth device authorization endpoint"
        with
        | Error message -> Error (other_error message)
        | Ok _ ->
            login_with_method manager ~cancelled
              (Device_method { endpoint; present; browser_fallback })
              failure_message)
  in
  release_attempt attempt;
  result

let login manager =
  let* attempt = try_start_login manager in
  attempt_login attempt gateway_login_failure

let login_with_browser manager ~cancelled open_browser_fn =
  let* attempt = try_start_login manager in
  let result =
    login_with_method manager ~cancelled (Browser_method open_browser_fn)
      gateway_login_failure
  in
  release_attempt attempt;
  result

let login_with_device_code manager ~cancelled present =
  let* attempt = try_start_login manager in
  attempt_login_with_device_code attempt ~cancelled present None
    gateway_login_failure

(* start_login_if_missing *)
let start_login_if_missing manager =
  let* credential_lock = lock_credentials manager in
  let result =
    match load_token manager with
    | Error e -> Error e
    | Ok (Some token) when token.OS.authorization_id <> None -> Ok None
    | Ok _ -> (
        match try_start_login manager with
        | Ok attempt -> Ok (Some attempt)
        | Error e -> Error e)
  in
  Unix.close credential_lock;
  result

(* needs_login *)
let needs_login manager =
  let session = without_interactive_login manager in
  match resolve_access_token session with
  | Ok _ ->
      Ok
        (match snapshot_status session with
         | Failed _ | Not_ready -> true
         | _ -> false)
  | Error error when is_login_required error -> Ok true
  | Error e -> Error e

(* start_reauth_if_required *)
let start_reauth_if_required manager =
  let session = without_interactive_login manager in
  match resolve_access_token session with
  | Ok _ -> Ok None
  | Error error ->
      with_cached manager (fun cache ->
          if not (is_login_required error) then begin
            if cache.pending <> None then
              let* credential_lock = lock_credentials manager in
              let result = reconcile_stored_token manager cache in
              Unix.close credential_lock;
              match result with Ok () -> Ok None | Error e -> Error e
            else Ok None
          end
          else
            let* credential_lock = lock_credentials manager in
            let result =
              match load_token manager with
              | Error e -> Error e
              | Ok stored ->
                  if cache.login_required = None || stored <> cache.login_required
                  then Ok None
                  else
                    (match try_start_login manager with
                     | Ok attempt -> Ok (Some attempt)
                     | Error e -> Error e)
            in
            Unix.close credential_lock;
            result)

(* authorization_id *)
let authorization_id manager =
  let* credential_lock = lock_credentials manager in
  let result =
    match load_token manager with
    | Error e -> Error e
    | Ok stored -> (
        match Option.bind stored (fun token -> token.OS.authorization_id) with
        | Some id -> Ok id
        | None -> Error (session_error "PermissionDenied" Login_required))
  in
  Unix.close credential_lock;
  result

(* replace_login: isolated candidate grant; neither token nor
   success notifications reach other consumers until validation
   succeeds and publication commits *)
let replace_login attempt validate =
  let manager = attempt.attempt_manager in
  let candidate =
    {
      manager with
      session = local_session_create ();
      storage = OS.In_memory (ref None);
      allow_interactive_login = ref false;
      control = login_control_create ();
      status_tx = login_control_create ();
    }
  in
  candidate.session.refcount <- 1;
  let candidate_attempt =
    { attempt_manager = candidate; attempt_lock = Unix.dup attempt.attempt_lock }
  in
  let* previous = load_token manager in
  let result = validate candidate candidate_attempt in
  release_attempt candidate_attempt;
  let* value = result in
  let* token =
    match load_token candidate with
    | Error e -> Error e
    | Ok None -> Error (other_error "No replacement OAuth grant")
    | Ok (Some token) -> Ok token
  in
  with_cached manager (fun cache ->
      let* credential_lock = lock_credentials manager in
      let finish result =
        Unix.close credential_lock;
        result
      in
      finish
        (let* current = load_token manager in
         let rotated_same_grant =
           match (previous, current) with
           | Some old, Some new_token ->
               old.OS.authorization_id <> None
               && old.OS.authorization_id = new_token.OS.authorization_id
           | _ -> false
         in
         if previous <> current && not rotated_same_grant then
           Error (other_error "Saved OAuth grant changed during sign-in")
         else
           let replacement =
             { token = current; pending = Some token; login_required = None }
           in
           let* _saved = persist_pending manager replacement in
           cache.token <- replacement.token;
           cache.pending <- replacement.pending;
           cache.login_required <- replacement.login_required;
           ignore (publish_status manager Succeeded cache.token);
           Ok value))

(* ---------- request credentials ---------- *)

type request_credentials = {
  credentials_access_token : string;
  credentials_authorization_id : string option;
}

let request_credentials_debug credentials =
  Printf.sprintf
    "OAuthRequestCredentials { access_token: \"<redacted>\", \
     authorization_id: %s }"
    (match credentials.credentials_authorization_id with
     | Some id -> Printf.sprintf "Some(%S)" id
     | None -> "None")

type session_request = {
  request_manager : manager;
  mutable request_policy : refresh_policy;
  mutable sent_token : OS.stored_token option;
}

let begin_request manager =
  {
    request_manager = manager;
    request_policy = Observe_stored;
    sent_token = None;
  }

let request_credentials request =
  let* grant =
    resolve_credentials request.request_manager request.request_policy
      !(request.request_manager.open_browser_hook)
  in
  request.sent_token <- Some grant.grant_token;
  Ok
    {
      credentials_access_token = grant.grant_token.OS.access_token;
      credentials_authorization_id = grant.grant_token.OS.authorization_id;
    }

let request_reject_credentials request =
  match request.sent_token with
  | None -> false
  | Some token ->
      request.sent_token <- None;
      request.request_policy <- After_rejection token.OS.access_token;
      true

let request_is_recovering request =
  match request.request_policy with After_rejection _ -> true | _ -> false

let registry =
  [
    "OAuthSessionError::LoginRequired";
    "OAuthSessionError::DeviceLoginRequired";
    "OAuthSessionError::LoginInProgress";
    "OAuthSessionManager::new";
    "without_interactive_login";
    "interactive_login_allowed";
    "begin_request";
    "resolve_access_token";
    "refresh_access_token";
    "resolve_credentials_with_browser";
    "persist_pending";
    "reconcile_stored_token";
    "refresh";
    "logout";
    "credential_id";
    "storage_id";
    "load_token";
    "save_token";
    "automatic_login";
    "authorize_with_browser";
    "oauth";
    "RefreshPolicy::can_reuse";
    "set_cached_token";
    "invalidate_owner";
    "GatewayTokenProvider::access_token";
    "token_is_usable";
    "validate_config";
    "OAuthLoginControl::for_host";
    "OAuthLoginControl::for_runtime";
    "OAuthLoginControl::session";
    "require_explicit_login";
    "allow_automatic_login";
    "subscribe_oauth_session_status";
    "OAuthLoginAttempt::login";
    "OAuthLoginAttempt::login_with_device_code";
    "OAuthLoginAttempt::replace_login";
    "try_start_login";
    "start_login_if_missing";
    "needs_login";
    "start_reauth_if_required";
    "authorization_id";
    "login";
    "config";
    "shares_credentials_with";
    "publish_status";
    "login_required_error";
    "lock_cached_token";
    "status";
    "status_blocking";
    "snapshot_status";
    "login_with_browser";
    "login_with_device_code";
    "authorize_with_device_code";
    "login_with_method";
    "LoginStatusGuard::finish";
    "open_browser";
    "CallbackListener::new";
    "CallbackListener::wait";
    "OAuthRequestCredentials";
    "OAuthSessionBinding::is_current";
    "OAuthSessionBinding::changed";
    "binding";
    "resolve_bound_access_token";
    "OAuthSessionRequest::credentials";
    "reject_credentials";
    "is_recovering";
  ]

let registry_count = List.length registry
