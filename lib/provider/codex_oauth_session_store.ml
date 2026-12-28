(* Provider OAuth session persistence + token lifecycle decisions.
   Upstream: login/src/oauth_session{,_storage,_token,_request,
   _callback}.rs, login/src/oauth_session_login.rs status types.
   Reuse: Codex_secrets_local (GatewayOAuth namespace age file,
   keyring passphrase) for Keyring store; Codex_backend
   redact_secrets (secrets sanitizer); Codex_auth PKCE/state/
   callback validation; Codex_http_client validate_endpoint_url.
   Browser/device login execution stays in Codex_login_flow. *)

module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module P = Codex_provider_info
module S = Codex_secrets_local

let refresh_skew_seconds = 30L
let http_timeout_seconds = 20
let browser_timeout_seconds = 10 * 60

type oauth_session_error =
  | Login_required
  | Device_login_required
  | Login_in_progress

let oauth_session_error_to_string = function
  | Login_required ->
      "Gateway sign-in required. Choose Sign in or Reconnect, then retry your request"
  | Device_login_required ->
      "Gateway sign-in required. Start a new interactive session with `codex` to \
       sign in, then retry.\n\n\
       If you use `[model_providers.<id>.gateway_oauth]` and sign-in doesn't \
       start, try `codex --no-daemon`."
  | Login_in_progress ->
      "Another sign-in for this credential is in progress. Finish or cancel it, \
       then retry."

(* oauth_session_login.rs status *)
type oauth_session_status = Not_ready | Started | Succeeded | Failed

let oauth_session_status_to_string = function
  | Not_ready -> "not_ready"
  | Started -> "started"
  | Succeeded -> "succeeded"
  | Failed -> "failed"

(* ---------- oauth_session_token.rs ---------- *)

type stored_token = {
  access_token : string;
  authorization_id : string option;
  refresh_token : string option;
  expires_at : int64 option;
}

let stored_token_to_json t =
  let fields = [ ("access_token", J.str t.access_token) ] in
  let fields =
    match t.authorization_id with
    | Some id -> fields @ [ ("authorization_id", J.str id) ]
    | None -> fields
  in
  let fields =
    match t.refresh_token with
    | Some r -> fields @ [ ("refresh_token", J.str r) ]
    | None -> fields
  in
  let fields =
    match t.expires_at with
    | Some e -> fields @ [ ("expires_at", J.int64 e) ]
    | None -> fields
  in
  J.obj fields


(* serde strictness for StoredToken / TokenResponse: known fields
   must carry their declared types, duplicates of known fields
   fail, unknown fields are ignored (no deny_unknown_fields). *)
let strict_fields j =
  match j with J.Obj fields -> Some fields | _ -> None

let strict_no_duplicate_known known fields =
  List.for_all
    (fun name ->
      List.length (List.filter (fun (k, _) -> k = name) fields) <= 1)
    known

let strict_opt_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str v) -> Ok (Some v)
  | Some _ -> Error ()

let strict_req_string fields name =
  match List.assoc_opt name fields with
  | Some (J.Str v) -> Ok v
  | _ -> Error ()

let strict_opt_int64 fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Num raw) -> (
      (* serde i64: integer spelling only, range checked *)
      match Int64.of_string_opt raw with
      | Some v
        when not
               (String.contains raw '.'
               || String.contains raw 'e'
               || String.contains raw 'E') ->
          Ok (Some v)
      | _ -> Error ())
  | Some _ -> Error ()

let strict_opt_u64 fields name =
  match strict_opt_int64 fields name with
  | Ok (Some v) when v < 0L -> Error ()
  | other -> other

let stored_token_of_json j =
  match strict_fields j with
  | None -> None
  | Some fields ->
      if
        not
          (strict_no_duplicate_known
             [ "access_token"; "authorization_id"; "refresh_token"; "expires_at" ]
             fields)
      then None
      else
        match
          ( strict_req_string fields "access_token",
            strict_opt_string fields "authorization_id",
            strict_opt_string fields "refresh_token",
            strict_opt_int64 fields "expires_at" )
        with
        | Ok access_token, Ok authorization_id, Ok refresh_token, Ok expires_at ->
            Some { access_token; authorization_id; refresh_token; expires_at }
        | _ -> None

type token_response = {
  tr_access_token : string;
  tr_token_type : string option;
  tr_refresh_token : string option;
  tr_expires_in : int64 option;
}

let token_response_of_json j =
  match strict_fields j with
  | None -> None
  | Some fields ->
      if
        not
          (strict_no_duplicate_known
             [ "access_token"; "token_type"; "refresh_token"; "expires_in" ]
             fields)
      then None
      else
        match
          ( strict_req_string fields "access_token",
            strict_opt_string fields "token_type",
            strict_opt_string fields "refresh_token",
            strict_opt_u64 fields "expires_in" )
        with
        | Ok tr_access_token, Ok tr_token_type, Ok tr_refresh_token, Ok tr_expires_in
          ->
            Some
              { tr_access_token; tr_token_type; tr_refresh_token; tr_expires_in }
        | _ -> None

let token_response_into_stored ?(now = Int64.of_float (Unix.gettimeofday ()))
    resp previous =
  if String.trim resp.tr_access_token = "" then
    Error "provider OAuth token response omitted its access token"
  else if
    match resp.tr_token_type with
    | Some v -> String.lowercase_ascii v <> "bearer"
    | None -> false
  then Error "provider OAuth token response returned an unsupported token type"
  else if resp.tr_expires_in = Some 0L then
    Error "provider OAuth token response returned a zero lifetime"
  else
    let expires_at =
      match resp.tr_expires_in with
      | None -> Ok None
      | Some e ->
          if e < 0L then Error "provider OAuth token lifetime is too large"
          else if e > Int64.sub Int64.max_int now then
            Error "provider OAuth token expiry overflows"
          else Ok (Some (Int64.add now e))
    in
    match expires_at with
    | Error e -> Error e
    | Ok expires_at ->
        Ok
          {
            access_token = resp.tr_access_token;
            authorization_id =
              (match previous with
               | Some p -> p.authorization_id
               | None -> Some (A.generate_state ()));
            refresh_token =
              (match resp.tr_refresh_token with
               | Some _ as r -> r
               | None ->
                   Option.bind previous (fun p -> p.refresh_token));
            expires_at;
          }

let token_is_usable ?(now = Int64.of_float (Unix.gettimeofday ())) token =
  match token.expires_at with
  | None -> true
  | Some expires_at -> expires_at > Int64.add now refresh_skew_seconds

(* endpoint_error diagnostics *)
(* diagnostic_url: sanitize_url_for_logging, then drop the
   query entirely (custom query keys may carry credentials
   the shared allowlist cannot know). *)
let diagnostic_url value =
  let sanitized = U.sanitize_url_for_logging value in
  match String.index_opt sanitized '?' with
  | Some i -> String.sub sanitized 0 i
  | None -> sanitized

type endpoint_rejection = {
  status : int;
  detail : string;
  request_id : string option;
}

let endpoint_error_rejected ~config:(config : P.oauth_session_config) ~grant_type
    ~redirect_uri rejection =
  let endpoint = diagnostic_url config.token_url in
  let has_query =
    List.exists
      (fun v -> String.contains v '?')
      ([ config.authorization_url; config.token_url ]
       @ Option.to_list config.resource)
  in
  let detail, request_id =
    if has_query then ("provider response details omitted", "")
    else
      let redacted = Codex_backend.redact_secrets rejection.detail in
      let detail = U.utf8_take_chars 512 redacted in
      let request_id =
        match rejection.request_id with
        | Some v -> Printf.sprintf " (request id: %s)" v
        | None -> ""
      in
      (detail, request_id)
  in
  let resource =
    match config.resource with
    | Some r -> diagnostic_url r
    | None -> "<not sent>"
  in
  let redirect_uri = Option.value redirect_uri ~default:"<not sent>" in
  let scopes =
    if config.scopes = [] then "<not sent>" else String.concat " " config.scopes
  in
  let pkce = if grant_type = "authorization_code" then "S256" else "not applicable" in
  let kind =
    if (rejection.status >= 500 && rejection.status <= 599) || rejection.status = 408 || rejection.status = 429
    then "other"
    else "permission_denied"
  in
  ( kind,
    Printf.sprintf
      "provider OAuth token endpoint %s returned HTTP %d - %s%s. Request: \
       grant_type=%s, client_id=%s, client_auth=none (public client), pkce=%s, \
       redirect_uri=%s, resource=%s, authorization_scopes=%s"
      endpoint rejection.status detail request_id grant_type config.client_id pkce
      redirect_uri resource scopes )

let endpoint_error_transport ~config:(config : P.oauth_session_config) =
  Printf.sprintf "provider OAuth token exchange failed for %s"
    (diagnostic_url config.token_url)

let endpoint_error_invalid_response = "provider OAuth token response is invalid"

(* ---------- credential identity + config validation ---------- *)

let storage_id ~codex_home (config : P.oauth_session_config) =
  let buf = Buffer.create 256 in
  let add v =
    Buffer.add_string buf v;
    Buffer.add_char buf '\x00'
  in
  add codex_home;
  add config.authorization_url;
  add config.token_url;
  add config.client_id;
  add (Option.value config.resource ~default:"");
  List.iter add config.scopes;
  "provider-oauth|" ^ S.hex_of_bytes (U.sha256 (Buffer.contents buf))

let validate_config (config : P.oauth_session_config) =
  match
    Codex_http_client.validate_endpoint_url config.authorization_url
      "provider OAuth authorization endpoint"
  with
  | Error e -> Error e
  | Ok _ -> (
      let query_params =
        match String.index_opt config.authorization_url '?' with
        | None -> []
        | Some i ->
            U.decode_query
              (String.sub config.authorization_url (i + 1)
                 (String.length config.authorization_url - i - 1))
      in
      let reserved =
        [ "response_type"; "client_id"; "redirect_uri"; "state"; "scope";
          "resource"; "code_challenge"; "code_challenge_method" ]
      in
      if List.exists (fun (name, _) -> List.mem name reserved) query_params then
        Error
          "provider OAuth authorization endpoint cannot include OAuth request \
           parameters"
      else
        match
          Codex_http_client.validate_endpoint_url config.token_url
            "provider OAuth token endpoint"
        with
        | Error e -> Error e
        | Ok _ ->
            if String.trim config.client_id = "" then
              Error "provider OAuth client ID must not be empty"
            else if config.redirect_port = Some 0 then
              Error "provider OAuth redirect port must not be zero"
            else Ok ())

(* ---------- oauth_session_storage.rs ---------- *)

let secret_name credential_id =
  let prefix = "provider-oauth|" in
  if not (U.starts_with ~prefix credential_id) then
    Error "invalid provider OAuth credential account"
  else
    let digest =
      String.sub credential_id (String.length prefix)
        (String.length credential_id - String.length prefix)
    in
    Codex_backend.secret_name_create
      ("PROVIDER_OAUTH_" ^ String.uppercase_ascii digest)

type storage =
  | Keyring of S.backend
  | File of string
  | In_memory of stored_token option ref

let storage_new ~codex_home ~mode ~load_key ~save_key =
  match mode with
  | P.Keyring ->
      Keyring
        (S.make_backend ~codex_home ~namespace:S.Gateway_oauth ~load_key ~save_key)
  | P.File ->
      File (Filename.concat (Filename.concat codex_home "secrets") "gateway_oauth.json")

let invalid_credentials = "stored provider OAuth credentials are invalid"

let read_tokens path =
  let read_all () =
    let ic = open_in_bin path in
    let buf = Buffer.create 1024 in
    (try
       while true do
         Buffer.add_channel buf ic 8192
       done
     with End_of_file -> ());
    close_in ic;
    Buffer.contents buf
  in
  match (try Ok (read_all ()) with Sys_error msg -> Error msg) with
  | Error msg ->
      (* upstream: only NotFound yields the empty map; other IO
         errors propagate verbatim *)
      if Sys.file_exists path then Error msg else Ok []
  | Ok body -> (
      match J.of_string body with
      | Ok (J.Obj fields) ->
          (* BTreeMap<String, StoredToken>: duplicate ids keep the
             last value, every value must decode strictly *)
          let rec go acc = function
            | [] -> Ok acc
            | (k, v) :: rest -> (
                match stored_token_of_json v with
                | Some t -> go ((k, t) :: List.remove_assoc k acc) rest
                | None -> Error invalid_credentials)
          in
          go [] fields
      | _ -> Error invalid_credentials)

let write_tokens_atomically path tokens =
  let dir = Filename.dirname path in
  let rec mkdir_all d =
    if d <> "" && d <> "." && not (Sys.file_exists d) then begin
      mkdir_all (Filename.dirname d);
      try Unix.mkdir d 0o700 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_all dir;
  let sorted = List.sort (fun (a, _) (b, _) -> String.compare a b) tokens in
  let json =
    J.to_string
      (J.obj (List.map (fun (k, t) -> (k, stored_token_to_json t)) sorted))
  in
  match S.write_file_atomically path json with
  | Ok () -> Ok ()
  | Error e -> Error e.S.message

let storage_load storage credential_id =
  match storage with
  | Keyring backend -> (
      match secret_name credential_id with
      | Error e -> Error e
      | Ok name -> (
          match S.get backend Codex_backend.Global name with
          | Error _ -> Error "failed to load provider OAuth credentials"
          | Ok None -> Ok None
          | Ok (Some value) -> (
              match J.of_string value with
              | Ok j -> (
                  match stored_token_of_json j with
                  | Some t -> Ok (Some t)
                  | None -> Error invalid_credentials)
              | Error _ -> Error invalid_credentials)))
  | File path -> (
      match read_tokens path with
      | Ok tokens -> Ok (List.assoc_opt credential_id tokens)
      | Error e -> Error e)
  | In_memory token -> Ok !token

let storage_save storage credential_id token =
  match storage with
  | Keyring backend -> (
      match secret_name credential_id with
      | Error e -> Error e
      | Ok name -> (
          let value = J.to_string (stored_token_to_json token) in
          match S.set backend Codex_backend.Global name value with
          | Ok () -> Ok ()
          | Error _ -> Error "failed to save provider OAuth credentials"))
  | File path -> (
      match read_tokens path with
      | Error e -> Error e
      | Ok tokens ->
          write_tokens_atomically path
            ((credential_id, token) :: List.remove_assoc credential_id tokens))
  | In_memory saved ->
      saved := Some token;
      Ok ()

let storage_delete storage credential_id =
  match storage with
  | Keyring backend -> (
      match secret_name credential_id with
      | Error e -> Error e
      | Ok name -> (
          match S.delete backend Codex_backend.Global name with
          | Ok removed -> Ok removed
          | Error _ -> Error "failed to remove provider OAuth credentials"))
  | File path -> (
      match read_tokens path with
      | Error e -> Error e
      | Ok tokens ->
          let removed = List.mem_assoc credential_id tokens in
          if not removed then Ok false
          else
            match
              write_tokens_atomically path (List.remove_assoc credential_id tokens)
            with
            | Ok () -> Ok true
            | Error e -> Error e)
  | In_memory token ->
      let existed = !token <> None in
      token := None;
      Ok existed

(* Cross-process locks: secrets/<name>.login.lock (try) and
   secrets/gateway_oauth.lock (60s, 50ms poll).  Upstream holds
   std File locks, which are flock(2): they exclude other open
   descriptions in the same process as well as other processes.
   OCaml stdlib only exposes POSIX fcntl locks (Unix.lockf),
   which live in a different domain and never conflict within
   one process, so a second sign-in or a second configuration's
   refresh in this runtime would not be excluded at all (and a
   flock(1) helper process deadlocks under the runtime's own
   threads: a contender forking its helper inherits the
   holder's release pipe, so the holder can never observe EOF).
   The lock is therefore a per-path in-process mutex, which
   restores same-process exclusion, plus lockf on the lock
   file, which excludes other occx processes.  Residual: an
   external flock(2) holder (upstream codex) is not excluded,
   because the two lock domains do not interact. *)

type lock_handle = {
  lock_path : string;
  lock_fd : Unix.file_descr;
  lock_mutex : Mutex.t;
  lock_refs : int ref;
}

let lock_mutexes : (string, Mutex.t) Hashtbl.t = Hashtbl.create 16
let lock_mutexes_guard = Mutex.create ()

let lock_mutex_for path =
  Mutex.lock lock_mutexes_guard;
  let mutex =
    match Hashtbl.find_opt lock_mutexes path with
    | Some mutex -> mutex
    | None ->
        let mutex = Mutex.create () in
        Hashtbl.replace lock_mutexes path mutex;
        mutex
  in
  Mutex.unlock lock_mutexes_guard;
  mutex

let dup_lock handle =
  incr handle.lock_refs;
  handle

let unlock_lock handle =
  (* only the 1 -> 0 transition releases; a surplus release
     (existing callers release a cloned attempt and then the
     original) must not unlock a mutex this handle no longer
     owns *)
  let before = !(handle.lock_refs) in
  handle.lock_refs := before - 1;
  if before = 1 then begin
    (try Unix.lockf handle.lock_fd Unix.F_ULOCK 0
     with Unix.Unix_error _ -> ());
    (try Unix.close handle.lock_fd with Unix.Unix_error _ -> ());
    try Mutex.unlock handle.lock_mutex with Sys_error _ -> ()
  end

let lock_file_path ~codex_home name =
  let directory = Filename.concat codex_home "secrets" in
  let rec mkdir_all d =
    if d <> "" && d <> "." && not (Sys.file_exists d) then begin
      mkdir_all (Filename.dirname d);
      try Unix.mkdir d 0o700 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_all directory;
  Filename.concat directory name

(* One non-blocking attempt: in-process mutex first (so a
   second thread or manager in this runtime is excluded even
   though fcntl locks would not conflict), then lockf for
   other processes. *)
let try_acquire_lock path =
  let mutex = lock_mutex_for path in
  if not (Mutex.try_lock mutex) then `Contended
  else
    let fd = Unix.openfile path [ Unix.O_RDWR; Unix.O_CREAT ] 0o600 in
    try
      Unix.lockf fd Unix.F_TLOCK 0;
      `Acquired
        {
          lock_path = path;
          lock_fd = fd;
          lock_mutex = mutex;
          lock_refs = ref 1;
        }
    with Unix.Unix_error (Unix.EAGAIN, _, _) ->
      Unix.close fd;
      Mutex.unlock mutex;
      `Contended

let try_lock_login ~codex_home credential_id =
  match secret_name credential_id with
  | Error e -> Error e
  | Ok name -> (
      let path = lock_file_path ~codex_home (name ^ ".login.lock") in
      match try_acquire_lock path with
      | `Acquired handle -> Ok handle
      | `Contended ->
          Error (oauth_session_error_to_string Login_in_progress))

let lock_credentials ?(timeout_seconds = 60.0) ~codex_home () =
  let path = lock_file_path ~codex_home "gateway_oauth.lock" in
  let deadline = Unix.gettimeofday () +. timeout_seconds in
  let rec loop () =
    match try_acquire_lock path with
    | `Acquired handle -> Ok handle
    | `Contended ->
        if Unix.gettimeofday () >= deadline then
          Error "timed out waiting for provider OAuth credentials"
        else begin
          Unix.sleepf 0.05;
          loop ()
        end
  in
  loop ()

(* ---------- refresh policy / cache (oauth_session.rs) ---------- *)

type refresh_policy =
  | When_expired
  | Observe_stored
  | After_rejection of string

let refresh_policy_can_reuse ?now policy token =
  token_is_usable ?now token
  &&
  match policy with
  | When_expired | Observe_stored -> true
  | After_rejection rejected -> token.access_token <> rejected

type session_cache = {
  mutable token : stored_token option;
  mutable pending : stored_token option;
  mutable login_required : stored_token option;
  mutable owner_generation : int;
}

let session_cache_create () =
  { token = None; pending = None; login_required = None; owner_generation = 0 }

(* set_cached_token: removing/replacing a grant invalidates owner *)
let set_cached_token cache token =
  (match cache.token with
   | Some previous ->
       let replaced =
         match token with
         | None -> true
         | Some next -> next.authorization_id <> previous.authorization_id
       in
       if replaced then cache.owner_generation <- cache.owner_generation + 1
   | None -> ());
  cache.token <- token

(* oauth_session_request.rs *)
type request_state = {
  mutable policy : refresh_policy;
  mutable sent_token : stored_token option;
}

let request_create () = { policy = Observe_stored; sent_token = None }

let request_credentials state token =
  state.sent_token <- Some token;
  (token.access_token, token.authorization_id)

let request_reject_credentials state =
  match state.sent_token with
  | None -> false
  | Some token ->
      state.sent_token <- None;
      state.policy <- After_rejection token.access_token;
      true

let request_is_recovering state =
  match state.policy with After_rejection _ -> true | _ -> false

(* ---------- oauth_session_callback.rs decision core ---------- *)

type callback_outcome =
  | Callback_continue of int * string (* status, body *)
  | Callback_done of (string, string) result

let callback_success_body =
  "<!doctype html><html><body><p>Sign-in complete. You may close this \
   window.</p><script>window.close()</script></body></html>"

let callback_handle ~expected_state ~path ~query =
  if path <> "/callback" then Callback_continue (404, "Not found")
  else
    let params = U.decode_query query in
    match A.validate_callback ~expected_state params with
    | Ok code -> Callback_done (Ok code)
    | Error A.State_mismatch ->
        Callback_continue (400, "OAuth callback state did not match")
    | Error (A.Provider_error _) ->
        Callback_done (Error "provider OAuth authorization was denied")
    | Error A.Missing_code ->
        Callback_done (Error "provider OAuth callback omitted its code")

let callback_redirect_uri port =
  Printf.sprintf "http://127.0.0.1:%d/callback" port

let callback_bind_error = "failed to bind provider OAuth loopback callback"
let callback_timeout_error = "timed out waiting for provider OAuth sign-in"
let callback_cancelled_error = "provider OAuth sign-in was cancelled"

(* ---------- token endpoint effect (oauth_session.rs refresh) ---------- *)

type refresh_outcome =
  | Refreshed of stored_token
  | Login_required_outcome
  | Refresh_failed of string

(* One refresh attempt against the gateway token endpoint
   (form encoding, 20s endpoint preset, 8KiB error-body limit
   via Codex_login_flow.oauth_refresh over the sqrequest send
   seam), then persist. A 400 invalid_grant /
   unauthorized_client / unsupported_grant_type rejection
   means the stored grant cannot refresh: browser login is
   required, without disabling future refresh. Other
   rejections surface the endpoint diagnostic (secrets
   redacted by the exchange layer); transport failure surfaces
   the sanitized endpoint wording. Credential values never
   appear in errors or logs. *)
let refresh_stored_token_with ~send ~storage ~credential_id
    ~(config : P.oauth_session_config) previous =
  match Option.bind previous (fun token -> token.refresh_token) with
  | None -> Login_required_outcome
  | Some refresh_token -> (
      let endpoint =
        Codex_login_flow.gateway_oauth_endpoint ~url:config.token_url
          ~client_id:config.client_id
      in
      let decode body =
        match J.of_string body with
        | Ok json -> (
            match token_response_of_json json with
            | Some response -> Ok response
            | None -> Error `Invalid)
        | Error _ -> Error `Invalid
      in
      match
        Codex_login_flow.oauth_refresh ~send ~endpoint ~refresh_token
          ~resource:config.resource ~refresh_reason:None ~decode
      with
      | Ok response -> (
          match token_response_into_stored response previous with
          | Error message -> Refresh_failed message
          | Ok stored -> (
              match storage_save storage credential_id stored with
              | Ok () -> Refreshed stored
              | Error message -> Refresh_failed message))
      | Error
          (Codex_login_flow.Exchange_rejected rejection)
        when rejection.Codex_login_flow.rejection_status = 400
             && List.mem
                  rejection.Codex_login_flow.rejection_detail
                    .Codex_login_flow.detail_error_code
                  [
                    Some "invalid_grant";
                    Some "unauthorized_client";
                    Some "unsupported_grant_type";
                  ] ->
          Login_required_outcome
      | Error (Codex_login_flow.Exchange_rejected rejection) ->
          let _kind, message =
            endpoint_error_rejected ~config ~grant_type:"refresh_token"
              ~redirect_uri:None
              {
                status = rejection.Codex_login_flow.rejection_status;
                detail =
                  Codex_login_flow.token_error_detail_display
                    rejection.Codex_login_flow.rejection_detail;
                request_id = rejection.Codex_login_flow.rejection_request_id;
              }
          in
          Refresh_failed message
      | Error (Codex_login_flow.Exchange_transport _msg) ->
          Refresh_failed (endpoint_error_transport ~config)
      | Error Codex_login_flow.Exchange_invalid_response ->
          Refresh_failed endpoint_error_invalid_response)

let refresh_stored_token ~storage ~credential_id ~config previous =
  refresh_stored_token_with
    ~send:Codex_transport.Sqrequest_transport.send ~storage ~credential_id
    ~config previous

(* Authorization-code exchange effect with the same endpoint
   preset and persistence; used after the loopback callback. *)
let exchange_code_and_store_with ~send ~storage ~credential_id
    ~(config : P.oauth_session_config) ~code ~redirect_uri ~pkce previous =
  let endpoint =
    Codex_login_flow.gateway_oauth_endpoint ~url:config.token_url
      ~client_id:config.client_id
  in
  let decode body =
    match J.of_string body with
    | Ok json -> (
        match token_response_of_json json with
        | Some response -> Ok response
        | None -> Error `Invalid)
    | Error _ -> Error `Invalid
  in
  match
    Codex_login_flow.oauth_exchange_code ~send ~endpoint ~code ~redirect_uri
      ~pkce ~resource:config.resource ~decode
  with
  | Ok response -> (
      match token_response_into_stored response previous with
      | Error message -> Refresh_failed message
      | Ok stored -> (
          match storage_save storage credential_id stored with
          | Ok () -> Refreshed stored
          | Error message -> Refresh_failed message))
  | Error (Codex_login_flow.Exchange_rejected rejection) ->
      let _kind, message =
        endpoint_error_rejected ~config ~grant_type:"authorization_code"
          ~redirect_uri:(Some redirect_uri)
          {
            status = rejection.Codex_login_flow.rejection_status;
            detail =
              Codex_login_flow.token_error_detail_display
                rejection.Codex_login_flow.rejection_detail;
            request_id = rejection.Codex_login_flow.rejection_request_id;
          }
      in
      Refresh_failed message
  | Error (Codex_login_flow.Exchange_transport _msg) ->
      Refresh_failed (endpoint_error_transport ~config)
  | Error Codex_login_flow.Exchange_invalid_response ->
      Refresh_failed endpoint_error_invalid_response
