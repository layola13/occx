(* Completeness deepening round 28 (2026-12-25): login workspace
   switching / saved-accounts / workspace-routing execution本体,
   semantic 1:1 at 52baeae.  Transcribes the executing layer
   round 13 left as decision ladders over supplied state and
   codex_saved_accounts left as document/decision logic:
   login/src/auth/manager/workspace_switching.rs whole
   (WorkspaceSwitch, WorkspaceLogin::save, CodexAuth::
   workspace_login / managed_account_session_id, AuthManager::
   validate_workspace_switch / switch_workspace /
   rollback_workspace_switch / exchange_workspace_token,
   replace_if_current, selected_workspace_tokens),
   login/src/auth/manager/saved_accounts.rs whole
   (SavedAccountWorkspaceLoader, AuthDocument::accounts,
   SavedAccount::active, AccountChangeSource::check,
   AddAccountLogin::save, selected_login, saved_document,
   begin_account_change, document_for, safe_to_auto_logout,
   supports_saved_accounts, saved_accounts, add_account_login,
   refresh_inactive_credential, auth_for_saved_credential,
   inactive_accounts_for_logout, cache_saved_workspaces),
   login/src/auth/manager/workspace_routing.rs whole
   (WorkspaceRouting, WorkspaceRoutingSession/Request,
   WorkspaceRoutingResolver, set_workspace_routing_resolver
   OnceLock, workspace_routing owner-generation/account gate),
   and model-provider/src/workspace_routing.rs whole
   (ACCOUNT_ROUTING_HEADER, WorkspaceRoutingContext,
   apply_workspace_routing origin/header validation,
   ResolvedResponsesProvider, ResponsesConnectionKey).

   Execution is real: the refresh lock serializes switch and
   rollback, replace_if_current holds the committed-storage
   write lock across the grant equality check and
   compare_and_save, add-account / cache-workspaces run inside
   edit_sessions, begin_account_change holds the sidecar lock
   while tracking the browser source, and the exchange POST
   rides the injectable sqrequest seam with default headers,
   bearer auth, the 30s timeout and no-redirect/no-logging
   route class recorded on the request.  The AuthManager host
   record carries cached auth, external-auth presence, the
   effective workspace allowlist, owner generation and the
   auth()/reload() hooks the manager layer hands down;
   auth_for_saved_credential and the inactive-refresh exchange
   are injectable seams over the round-26 manager本体.
   Copy complete first; literals verbatim.  Credential values
   never logged or returned beyond the upstream records. *)

module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module T = Codex_transport
module ST = Codex_provider_auth_storage_execution_semantics
module SV = Codex_saved_accounts

type io_error = ST.io_error

let io_error kind message : io_error = ST.io_error kind message
let other_error message = io_error "Other" message
let ( let* ) r f = match r with Ok v -> f v | Error e -> Error e

let of_saved_error (e : SV.io_error) : io_error =
  (* production decision module spells kinds snake_case; the
     executing layer carries Rust ErrorKind names *)
  let kind =
    match e.SV.kind with
    | "invalid_input" -> "InvalidInput"
    | "permission_denied" -> "PermissionDenied"
    | "unsupported" -> "Unsupported"
    | "interrupted" -> "Interrupted"
    | "not_found" -> "NotFound"
    | "already_exists" -> "AlreadyExists"
    | other -> other
  in
  io_error kind e.SV.message

(* ---------- CodexAuth host shape ---------- *)

type managed_auth = {
  storage : ST.committed_storage;
  current : A.auth_dot_json option ref;
}

type codex_auth =
  | Chatgpt of managed_auth
  | Other_auth of A.auth_dot_json

let auth_tokens = function
  | Chatgpt managed -> (
      match !(managed.current) with
      | Some auth -> auth.A.tokens
      | None -> None)
  | Other_auth auth -> auth.A.tokens

let auth_account_id auth =
  Option.bind (auth_tokens auth) (fun tokens -> tokens.A.account_id)

let auth_email auth =
  Option.bind (auth_tokens auth) (fun tokens -> tokens.A.id_token.email)

let auth_chatgpt_user_id auth =
  Option.bind (auth_tokens auth) (fun tokens ->
      tokens.A.id_token.chatgpt_user_id)

(* CodexAuth::managed_account_session_id: stable across token
   rotation and workspace changes for the managed login. *)
let managed_account_session_id auth =
  match auth with
  | Other_auth _ -> None
  | Chatgpt _ -> (
      match auth_tokens auth with
      | None -> None
      | Some tokens -> ST.managed_session_id tokens)

let current_auth_json managed = !(managed.current)
let current_token_data managed =
  Option.bind !(managed.current) (fun auth -> auth.A.tokens)

(* ---------- AuthManager host record ---------- *)

type workspace_routing = {
  chatgpt_account_id : string;
  backend_origin : string;
  account_routing_override : string;
}

type workspace_routing_session = {
  cwd : string;
  model_provider_id : string;
  model_provider : J.t;
  session_chatgpt_base_url : string;
  config_layer_stack : J.t;
}

type workspace_routing_request = {
  provider_base_url : string;
  request_chatgpt_base_url : string;
  previously_routed : bool;
  session : workspace_routing_session option;
}

type send_fn = T.http_request -> (T.http_response, string) result

type manager = {
  cached_auth : codex_auth option ref;
  external_auth : bool ref;
  allowed_workspaces : string list option ref;
  chatgpt_base_url : string option;
  refresh_mutex : Mutex.t;
  owner_generation : int ref;
  send : send_fn;
  auth_hook : (unit -> unit) ref;
  reload_hook : (unit -> unit) ref;
  routing_resolver :
    (workspace_routing_request -> (workspace_routing option, io_error) result)
    option
    ref;
  auth_for_saved :
    (A.auth_dot_json -> (codex_auth, io_error) result) ref;
  refresh_saved :
    (managed_auth ->
    A.token_data ->
    (A.auth_dot_json, io_error) result)
    ref;
  proactive_refresh_reason : (codex_auth -> string option) ref;
}

let manager_create ~send ?chatgpt_base_url () =
  {
    cached_auth = ref None;
    external_auth = ref false;
    allowed_workspaces = ref None;
    chatgpt_base_url;
    refresh_mutex = Mutex.create ();
    owner_generation = ref 0;
    send;
    auth_hook = ref (fun () -> ());
    reload_hook = ref (fun () -> ());
    routing_resolver = ref None;
    auth_for_saved =
      ref
        (fun auth ->
          Ok
            (Chatgpt
               {
                 storage =
                   ST.create_auth_storage ~codex_home:""
                     ~mode:Codex_auth_modes.File
                     ~kind:Codex_auth_modes.Direct;
                 current = ref (Some auth);
               }));
    refresh_saved = ref (fun _ _ -> Error (other_error "refresh unavailable"));
    proactive_refresh_reason = ref (fun _ -> None);
  }

let auth_cached manager = !(manager.cached_auth)
let has_external_auth manager = !(manager.external_auth)

let effective_chatgpt_workspaces manager = !(manager.allowed_workspaces)

let with_refresh_lock manager f =
  Mutex.lock manager.refresh_mutex;
  let result = try f () with exn -> Mutex.unlock manager.refresh_mutex; raise exn in
  Mutex.unlock manager.refresh_mutex;
  result

(* server.rs ensure_workspace_account_allowed, wrapped as
   PermissionDenied by ensure_auth_workspace_allowed. *)
let ensure_auth_workspace_allowed expected actual =
  match expected with
  | None -> Ok ()
  | Some expected ->
      if List.mem actual expected then Ok ()
      else
        Error
          (io_error "PermissionDenied"
             (Printf.sprintf "Login is restricted to workspace id(s) %s."
                (String.concat ", " expected)))

(* ---------- workspace_switching.rs ---------- *)

type saved_account = {
  id : string;
  metadata : ST.saved_session_metadata;
  user_id : string option;
  email : string option;
  workspace_id : string option;
  active : bool;
}

(* AuthDocument::accounts *)
let document_accounts (doc : ST.auth_document) =
  let rec go index = function
    | [] -> Ok []
    | (login : ST.saved_login) :: rest -> (
        match login.login_auth.A.tokens with
        | None -> Error ST.missing_login
        | Some tokens -> (
            match ST.saved_login_id login with
            | None -> Error ST.missing_login
            | Some id ->
                let* xs = go (index + 1) rest in
                Ok
                  ({
                     id;
                     metadata = ST.saved_login_metadata login;
                     user_id = tokens.A.id_token.chatgpt_user_id;
                     email = tokens.A.id_token.email;
                     workspace_id = tokens.A.account_id;
                     active = index = 0;
                   }
                  :: xs)))
  in
  go 0 (ST.document_logins doc)

(* SavedAccount::active *)
let saved_account_active auth =
  match managed_account_session_id auth with
  | None -> None
  | Some id ->
      Some
        {
          id;
          user_id = auth_chatgpt_user_id auth;
          email = auth_email auth;
          workspace_id = auth_account_id auth;
          active = true;
          metadata =
            { ST.last_used_at = Unix.gettimeofday (); workspaces = [] };
        }

type workspace_switch = {
  accounts : saved_account list;
  switch_storage : ST.committed_storage;
  previous : A.auth_dot_json;
  selected : A.auth_dot_json;
}

let workspace_switch_debug _switch = "WorkspaceSwitch { .. }"

type workspace_login = {
  login_storage : ST.committed_storage;
  original : A.auth_dot_json;
  workspace_id : string;
  email : string option;
  connection : string option;
}

let workspace_login_debug _login = "WorkspaceLogin { .. }"

let auth_equal = ST.auth_equal

(* replace_if_current: write lock held across the grant check
   and compare_and_save so a newer login/logout cannot be
   overwritten. *)
let replace_if_current storage expected updated =
  let* release = ST.committed_lock_for_write storage in
  let result =
    match ST.committed_load_account_grant storage with
    | Error e -> Error e
    | Ok grant ->
        let current_matches =
          match grant with
          | Some current -> auth_equal current expected
          | None -> false
        in
        if not current_matches then
          Error (io_error "Interrupted" "Account credentials changed")
        else ST.committed_compare_and_save storage expected updated
  in
  release ();
  result

(* WorkspaceLogin::save *)
let workspace_login_save login updated =
  match login.original.A.tokens with
  | None -> Error (other_error "Missing managed login")
  | Some previous -> (
      match updated.A.tokens with
      | None -> Error (other_error "Missing sign-in credentials")
      | Some tokens -> (
          match A.parse_chatgpt_jwt_claims tokens.A.access_token with
          | Error e -> Error (other_error e)
          | Ok access ->
              if
                previous.A.id_token.chatgpt_user_id = None
                || tokens.A.id_token.chatgpt_user_id
                   <> previous.A.id_token.chatgpt_user_id
                || access.A.chatgpt_user_id
                   <> previous.A.id_token.chatgpt_user_id
                || tokens.A.account_id <> Some login.workspace_id
                || access.A.chatgpt_account_id <> tokens.A.account_id
              then
                Error
                  (io_error "PermissionDenied"
                     "Sign-in returned a different user or workspace")
              else
                let tokens =
                  { tokens with A.login_owner_id = previous.A.login_owner_id }
                in
                replace_if_current login.login_storage login.original
                  { updated with A.tokens = Some tokens }))

(* CodexAuth::workspace_login *)
let workspace_login_of_auth auth session_id workspace_id connection =
  match auth with
  | Other_auth _ ->
      Error (other_error "Workspace sign-in requires a managed login")
  | Chatgpt managed -> (
      match current_auth_json managed with
      | None -> Error (other_error "Missing managed login")
      | Some original ->
          if managed_account_session_id auth <> Some session_id then
            Error (other_error "The active login changed")
          else
            Ok
              {
                login_storage = managed.storage;
                original;
                workspace_id;
                email = auth_email auth;
                connection;
              })

(* AuthManager::validate_workspace_switch *)
let validate_workspace_switch manager session_id workspace_id =
  if U.trim workspace_id = "" then
    Error (io_error "InvalidInput" "accountId must not be empty")
  else
    let* () =
      ensure_auth_workspace_allowed
        (effective_chatgpt_workspaces manager)
        workspace_id
    in
    let auth = auth_cached manager in
    let is_managed =
      match auth with Some (Chatgpt _) -> true | _ -> false
    in
    if not is_managed then
      Error
        (io_error "Unsupported"
           "Workspace switching requires a managed ChatGPT login")
    else if has_external_auth manager then
      Error
        (io_error "Unsupported"
           "Workspace switching is owned by the external authentication \
            provider")
    else if
      Option.bind auth managed_account_session_id <> Some session_id
    then
      Error
        (io_error "InvalidInput"
           "Only the active managed account session can be switched")
    else Ok ()

let default_chatgpt_base_url = "https://chatgpt.com/backend-api"

(* exchange_workspace_token: POST {base}/accounts/
   switch-workspace-token, default headers + bearer, JSON
   {workspace_id}, 30s, no redirects / no request logging,
   cloudflare cookies (route class Auth). *)
type exchange_request = {
  request : T.http_request;
  timeout_seconds : int;
  route_class : string;
  without_redirects : bool;
  without_request_logging : bool;
  cloudflare_cookies : bool;
}

let exchange_workspace_token_request manager access_token workspace_id =
  let base_url =
    U.trim_end_matches '/'
      (Option.value manager.chatgpt_base_url
         ~default:default_chatgpt_base_url)
  in
  {
    request =
      {
        T.meth = "POST";
        url = base_url ^ "/accounts/switch-workspace-token";
        headers =
          A.default_headers ()
          @ [
              ("authorization", "Bearer " ^ access_token);
              ("content-type", "application/json");
            ];
        body =
          Some (J.to_string (J.obj [ ("workspace_id", J.str workspace_id) ]));
      };
    timeout_seconds = 30;
    route_class = "Auth";
    without_redirects = true;
    without_request_logging = true;
    cloudflare_cookies = true;
  }

let exchange_workspace_token manager access_token workspace_id user_id =
  let exchange = exchange_workspace_token_request manager access_token workspace_id in
  match manager.send exchange.request with
  | Error message -> Error (other_error message)
  | Ok response ->
      if response.T.status < 200 || response.T.status >= 300 then
        let kind =
          if response.T.status >= 400 && response.T.status < 500 then
            "PermissionDenied"
          else "Other"
        in
        Error
          (io_error kind
             (Printf.sprintf "Workspace switch was rejected (HTTP %s)"
                (U.http_status_display response.T.status)))
      else
        match J.of_string response.T.body with
        | Error e -> Error (other_error e)
        | Ok json -> (
            (* WorkspaceTokenResponse { access_token: String }:
               strict serde field *)
            match J.get "access_token" json with
            | Some (J.Str token) -> (
                match A.parse_chatgpt_jwt_claims token with
                | Error e -> Error (other_error e)
                | Ok claims ->
                    if
                      claims.A.chatgpt_account_id <> Some workspace_id
                      || claims.A.chatgpt_user_id <> Some user_id
                    then
                      Error
                        (other_error
                           "Workspace exchange returned a different user or \
                            workspace")
                    else Ok token)
            | _ ->
                Error
                  (other_error
                     "missing field `access_token` in workspace token response"))

(* AuthManager::switch_workspace *)
let switch_workspace manager session_id workspace_id =
  let* () = validate_workspace_switch manager session_id workspace_id in
  !(manager.auth_hook) ();
  with_refresh_lock manager (fun () ->
      let* () = validate_workspace_switch manager session_id workspace_id in
      match auth_cached manager with
      | Some (Chatgpt managed) -> (
          match current_auth_json managed with
          | None -> Error (other_error "Authentication is unavailable")
          | Some snapshot -> (
              match snapshot.A.tokens with
              | None -> Error (other_error "Authentication is unavailable")
              | Some tokens -> (
                  match tokens.A.id_token.chatgpt_user_id with
                  | None | Some "" ->
                      Error
                        (other_error
                           "Authentication is missing a user identity")
                  | Some user_id ->
                      (* reload() may replace cached auth without the
                         refresh lock; bind to the exact snapshot *)
                      if ST.managed_session_id tokens <> Some session_id then
                        Error
                          (io_error "InvalidInput"
                             "Only the active managed account session can be \
                              switched")
                      else if tokens.A.account_id = Some workspace_id then
                        let* accounts =
                          document_accounts (ST.document_single snapshot)
                        in
                        Ok
                          {
                            accounts;
                            switch_storage = managed.storage;
                            previous = snapshot;
                            selected = snapshot;
                          }
                      else
                        let* access_token =
                          exchange_workspace_token manager tokens.A.access_token
                            workspace_id user_id
                        in
                        let* () =
                          ensure_auth_workspace_allowed
                            (effective_chatgpt_workspaces manager)
                            workspace_id
                        in
                        if has_external_auth manager then
                          Error
                            (io_error "Interrupted"
                               "Authentication changed during workspace \
                                switching")
                        else
                          (* exchange does not renew the session or
                             issue refresh/ID tokens *)
                          let updated =
                            {
                              snapshot with
                              A.tokens =
                                Some
                                  {
                                    tokens with
                                    A.access_token;
                                    account_id = Some workspace_id;
                                  };
                              agent_identity = None;
                            }
                          in
                          let* accounts =
                            document_accounts (ST.document_single updated)
                          in
                          let* () =
                            replace_if_current managed.storage snapshot updated
                          in
                          !(manager.reload_hook) ();
                          Ok
                            {
                              accounts;
                              switch_storage = managed.storage;
                              previous = snapshot;
                              selected = updated;
                            })))
      | _ -> Error (other_error "Authentication is unavailable"))

(* AuthManager::rollback_workspace_switch *)
let rollback_workspace_switch manager switched =
  with_refresh_lock manager (fun () ->
      let grant = ST.committed_load_account_grant switched.switch_storage in
      let grant_matches =
        match grant with
        | Ok (Some current) -> auth_equal current switched.selected
        | _ -> false
      in
      if has_external_auth manager || not grant_matches then
        Error (io_error "Interrupted" "Account credentials changed")
      else
        match switched.selected.A.tokens with
        | None -> Error (other_error "Missing selected credentials")
        | Some selected -> (
            match
              Option.bind switched.previous.A.tokens (fun tokens ->
                  tokens.A.account_id)
            with
            | None -> Error (other_error "Missing previous workspace")
            | Some previous_workspace -> (
                match selected.A.id_token.chatgpt_user_id with
                | None -> Error (other_error "Missing selected user")
                | Some user ->
                    (* the exchange also selects the workspace used
                       by the server on the next refresh *)
                    let* _token =
                      exchange_workspace_token manager selected.A.access_token
                        previous_workspace user
                    in
                    let result =
                      replace_if_current switched.switch_storage
                        switched.selected switched.previous
                    in
                    !(manager.reload_hook) ();
                    result)))

(* selected_workspace_tokens: retained ID token can still
   describe the previous workspace until refresh *)
let selected_workspace_tokens = SV.selected_workspace_tokens

(* ---------- saved_accounts.rs ---------- *)

type workspace_loader =
  access_token:string ->
  workspace:string ->
  (ST.saved_workspace list, io_error) result

type account_change_source = {
  source_auth : codex_auth;
  grant : A.token_data ref;
}

(* AccountChangeSource::check *)
let account_change_check source (doc : ST.auth_document) =
  let expected = !(source.grant) in
  match ST.managed_session_id expected with
  | None -> Error ST.missing_login
  | Some id ->
      let* () = ST.document_check_source doc id in
      (match doc.active.login_auth.A.tokens with
       | None -> Error ST.missing_login
       | Some current ->
           if
             (not (SV.same_account_grant expected current))
             || (current.A.login_owner_id = None
                 && current.A.refresh_token <> expected.A.refresh_token)
           then
             Error
               (io_error "Interrupted"
                  "The login that requested this account changed")
           else Ok ())

type add_account_login = {
  add_storage : ST.committed_storage;
  source : account_change_source;
  accepts_callback : bool ref;
  memberships : workspace_loader;
}

let add_account_login_debug _login = "AddAccountLogin { .. }"
let add_account_source_auth login = login.source.source_auth

(* AddAccountLogin::save: one-shot callback gate inside
   edit_sessions; shutdown and persistence compete for it. *)
let add_account_save login auth workspaces =
  ST.committed_edit_sessions login.add_storage (fun document ->
      match document with
      | None -> Error ST.missing_login
      | Some doc ->
          let* () = account_change_check login.source doc in
          if not !(login.accepts_callback) then
            Error (io_error "Interrupted" "Account sign-in was cancelled")
          else begin
            login.accepts_callback := false;
            match ST.document_add doc auth workspaces with
            | Ok doc -> Ok (Some doc)
            | Error e -> Error e
          end)

(* selected_login *)
let selected_login manager =
  match auth_cached manager with
  | Some (Chatgpt managed) when not (has_external_auth manager) -> (
      match current_token_data managed with
      | None -> Error ST.missing_login
      | Some cached -> Ok (managed.storage, cached))
  | _ ->
      Error
        (io_error "Unsupported" "Saved accounts require a managed ChatGPT login")

(* document_for *)
let document_for storage cached =
  let* sessions = ST.committed_sessions storage in
  match sessions with
  | None -> Error ST.missing_login
  | Some document -> (
      match document.ST.active.login_auth.A.tokens with
      | None -> Error ST.missing_login
      | Some stored ->
          if not (SV.same_login_for_persistence cached stored) then
            Error (io_error "Interrupted" "The active account changed")
          else Ok document)

(* saved_document *)
let saved_document manager =
  let* storage, cached = selected_login manager in
  let* document = document_for storage cached in
  Ok (storage, document)

(* auth_for_saved_credential (injectable seam) *)
let auth_for_saved_credential manager credential =
  !(manager.auth_for_saved) credential

(* begin_account_change *)
let begin_account_change manager =
  let* storage, cached = selected_login manager in
  let* release = ST.committed_lock storage in
  let prepared =
    match document_for storage cached with
    | Error e -> Error e
    | Ok document -> (
        match ST.saved_login_id document.ST.active with
        | None -> Error ST.missing_login
        | Some _ -> (
            match document.ST.active.login_auth.A.tokens with
            | None -> Error ST.missing_login
            | Some tokens ->
                let grant = ST.committed_track_browser_source storage tokens in
                Ok (document, grant)))
  in
  release ();
  let* document, grant = prepared in
  let* auth = auth_for_saved_credential manager document.ST.active.login_auth in
  Ok (storage, document, { source_auth = auth; grant })

(* safe_to_auto_logout *)
let safe_to_auto_logout manager =
  match auth_cached manager with
  | Some (Chatgpt managed) when not (has_external_auth manager) ->
      ST.committed_safe_to_auto_logout managed.storage
  | _ -> Ok true

(* supports_saved_accounts *)
let supports_saved_accounts manager =
  (not (has_external_auth manager))
  &&
  match auth_cached manager with
  | Some (Chatgpt managed) ->
      ST.committed_saved_accounts_enabled managed.storage
  | _ -> false

(* saved_accounts *)
let saved_accounts manager =
  let* _storage, doc = saved_document manager in
  document_accounts doc

(* add_account_login *)
let add_account_login manager memberships =
  let* storage, doc, source = begin_account_change manager in
  if not (ST.committed_saved_accounts_enabled storage) then
    Error (other_error "Saved accounts are disabled")
  else
    let* () = ST.document_can_add doc in
    Ok
      {
        add_storage = storage;
        source;
        accepts_callback = ref true;
        memberships;
      }

(* refresh_inactive_credential: callers hold refresh_lock and
   select a persisted inactive credential; a failed refresh
   still yields the unrefreshed auth so the membership endpoint
   can identify a revoked session. *)
let refresh_inactive_credential manager storage original =
  let* auth = auth_for_saved_credential manager original in
  match !(manager.proactive_refresh_reason) auth with
  | None -> Ok auth
  | Some _reason -> (
      match auth with
      | Other_auth _ -> Error ST.missing_login
      | Chatgpt managed -> (
          match original.A.tokens with
          | None -> Error ST.missing_login
          | Some tokens -> (
              match !(manager.refresh_saved) managed tokens with
              | Error _ -> Ok auth
              | Ok updated ->
                  ignore storage;
                  auth_for_saved_credential manager updated)))

(* inactive_accounts_for_logout *)
let inactive_accounts_for_logout manager =
  with_refresh_lock manager (fun () ->
      match auth_cached manager with
      | Some (Chatgpt managed) -> (
          match ST.committed_inactive_grants_for_logout managed.storage with
          | Error _ -> []
          | Ok grants ->
              List.filter_map
                (fun grant ->
                  if ST.resolved_mode grant <> A.Chatgpt then None
                  else
                    match
                      refresh_inactive_credential manager managed.storage grant
                    with
                    | Ok auth -> Some auth
                    | Error _ -> None)
                grants)
      | _ -> [])

(* cache_saved_workspaces *)
let cache_saved_workspaces manager id expected_workspace workspaces =
  let* storage, doc = saved_document manager in
  match ST.saved_login_id doc.ST.active with
  | None -> Error ST.missing_login
  | Some source -> (
      match ST.document_login doc id with
      | Error e -> Error e
      | Ok login ->
          let unchanged =
            match login.login_session with
            | Some metadata -> metadata.ST.workspaces = workspaces
            | None -> false
          in
          if doc.other_sessions = [] || unchanged then Ok ()
          else
            ST.committed_edit_sessions storage (fun document ->
                match document with
                | None -> Error ST.missing_login
                | Some doc ->
                    let* () = ST.document_check_source doc source in
                    (match ST.document_login doc id with
                     | Error e -> Error e
                     | Ok login ->
                         let current_workspace =
                           Option.bind login.login_auth.A.tokens (fun tokens ->
                               tokens.A.account_id)
                         in
                         if current_workspace <> expected_workspace then
                           Error
                             (io_error "Interrupted"
                                "The selected workspace changed")
                         else
                           let metadata = ST.saved_login_metadata login in
                           let updated =
                             {
                               login with
                               ST.login_session =
                                 Some { metadata with ST.workspaces };
                             }
                           in
                           let replace (candidate : ST.saved_login) =
                             if ST.saved_login_id candidate = Some id then
                               updated
                             else candidate
                           in
                           Ok
                             (Some
                                {
                                  ST.active = replace doc.active;
                                  other_sessions =
                                    List.map replace doc.other_sessions;
                                }))))

(* ---------- workspace_routing.rs (login) ---------- *)

(* set_workspace_routing_resolver: OnceLock, second install
   asserts *)
let set_workspace_routing_resolver manager resolver =
  match !(manager.routing_resolver) with
  | Some _ -> invalid_arg "workspace routing resolver already set"
  | None -> manager.routing_resolver := Some resolver

let workspace_routing_session_debug _session =
  "WorkspaceRoutingSession { .. }"

(* AuthManager::workspace_routing *)
let workspace_routing manager auth request =
  match !(manager.routing_resolver) with
  | None -> Ok None
  | Some resolver ->
      let owner_generation = !(manager.owner_generation) in
      let* routing = resolver request in
      (* discovery may recover expired credentials for the same
         owner; an owner change or a routing for another account
         rejects *)
      if
        !(manager.owner_generation) <> owner_generation
        ||
        match routing with
        | Some routing ->
            auth_account_id auth <> Some routing.chatgpt_account_id
        | None -> false
      then
        Error
          (other_error "account changed during workspace routing discovery")
      else Ok routing

(* ---------- workspace_routing.rs (model-provider) ---------- *)

let account_routing_header = "x-openai-account-routing-override"

type workspace_routing_context = {
  context_chatgpt_base_url : string;
  previously_routed : bool ref;
  context_session : workspace_routing_session option;
}

let routing_context_new chatgpt_base_url =
  {
    context_chatgpt_base_url = chatgpt_base_url;
    previously_routed = ref false;
    context_session = None;
  }

let routing_context_with_session context session =
  { context with context_session = Some session }

(* minimal URL split for origin replacement: scheme, authority
   (userinfo/host/port), path, query, fragment *)
type parsed_url = {
  scheme : string;
  username : string;
  password : string option;
  host : string option;
  port : int option;
  path : string;
  query : string option;
  fragment : string option;
}

let parse_url value =
  match String.index_opt value ':' with
  | None -> Error (other_error "relative URL without a base")
  | Some colon ->
      let scheme = String.sub value 0 colon in
      let rest =
        String.sub value (colon + 1) (String.length value - colon - 1)
      in
      if not (U.starts_with ~prefix:"//" rest) then
        Ok
          {
            scheme;
            username = "";
            password = None;
            host = None;
            port = None;
            path = rest;
            query = None;
            fragment = None;
          }
      else
        let rest = String.sub rest 2 (String.length rest - 2) in
        let authority_end =
          let rec find i =
            if i >= String.length rest then String.length rest
            else if rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#' then i
            else find (i + 1)
          in
          find 0
        in
        let authority = String.sub rest 0 authority_end in
        let tail =
          String.sub rest authority_end (String.length rest - authority_end)
        in
        let username, password, host_port =
          match String.rindex_opt authority '@' with
          | None -> ("", None, authority)
          | Some at ->
              let userinfo = String.sub authority 0 at in
              let host_port =
                String.sub authority (at + 1)
                  (String.length authority - at - 1)
              in
              (match String.index_opt userinfo ':' with
               | None -> (userinfo, None, host_port)
               | Some c ->
                   ( String.sub userinfo 0 c,
                     Some
                       (String.sub userinfo (c + 1)
                          (String.length userinfo - c - 1)),
                     host_port ))
        in
        let host, port =
          if U.starts_with ~prefix:"[" host_port then
            match String.index_opt host_port ']' with
            | Some close ->
                let host = String.sub host_port 0 (close + 1) in
                let rest =
                  String.sub host_port (close + 1)
                    (String.length host_port - close - 1)
                in
                if U.starts_with ~prefix:":" rest then
                  ( Some host,
                    int_of_string_opt
                      (String.sub rest 1 (String.length rest - 1)) )
                else (Some host, None)
            | None -> (Some host_port, None)
          else
            match String.rindex_opt host_port ':' with
            | Some c ->
                ( Some (String.sub host_port 0 c),
                  int_of_string_opt
                    (String.sub host_port (c + 1)
                       (String.length host_port - c - 1)) )
            | None ->
                ((if host_port = "" then None else Some host_port), None)
        in
        let path, query, fragment =
          let path_end =
            let rec find i =
              if i >= String.length tail then String.length tail
              else if tail.[i] = '?' || tail.[i] = '#' then i
              else find (i + 1)
            in
            find 0
          in
          let path = String.sub tail 0 path_end in
          let rest =
            String.sub tail path_end (String.length tail - path_end)
          in
          if U.starts_with ~prefix:"?" rest then
            match String.index_opt rest '#' with
            | Some hash ->
                ( path,
                  Some (String.sub rest 1 (hash - 1)),
                  Some
                    (String.sub rest (hash + 1)
                       (String.length rest - hash - 1)) )
            | None ->
                (path, Some (String.sub rest 1 (String.length rest - 1)), None)
          else if U.starts_with ~prefix:"#" rest then
            (path, None, Some (String.sub rest 1 (String.length rest - 1)))
          else (path, None, None)
        in
        Ok
          {
            scheme;
            username;
            password;
            host;
            port;
            path = (if path = "" then "/" else path);
            query;
            fragment;
          }

let render_url url =
  let authority =
    match url.host with
    | None -> ""
    | Some host ->
        "//"
        ^ (if url.username = "" && url.password = None then ""
           else
             url.username
             ^ (match url.password with
                | Some password -> ":" ^ password
                | None -> "")
             ^ "@")
        ^ host
        ^ (match url.port with
           | Some port -> ":" ^ string_of_int port
           | None -> "")
  in
  url.scheme ^ ":" ^ authority ^ url.path
  ^ (match url.query with Some query -> "?" ^ query | None -> "")
  ^ (match url.fragment with Some fragment -> "#" ^ fragment | None -> "")

type provider = {
  mutable base_url : string;
  mutable headers : (string * string) list;
}

(* apply_workspace_routing: changes only the origin of requests
   to the selected ChatGPT backend *)
let apply_workspace_routing provider routing =
  let* url = parse_url provider.base_url in
  let* backend = parse_url routing.backend_origin in
  if
    backend.scheme <> "https"
    || backend.host = None
    || backend.username <> ""
    || backend.password <> None
    || backend.path <> "/"
    || backend.query <> None
    || backend.fragment <> None
  then Error (other_error "invalid workspace backend origin")
  else
    let header =
      match routing.account_routing_override with
      | "NO_CONSTRAINT" -> Ok None
      | "us" | "us_cr" -> Ok (Some routing.account_routing_override)
      | _ -> Error (other_error "invalid workspace routing override")
    in
    let* header = header in
    (* set_scheme / set_host / set_port on an https URL with a
       host cannot fail for a validated backend origin *)
    let url =
      {
        url with
        scheme = backend.scheme;
        host = backend.host;
        port = backend.port;
      }
    in
    provider.base_url <- render_url url;
    provider.headers <-
      List.filter
        (fun (name, _) ->
          String.lowercase_ascii name <> account_routing_header)
        provider.headers;
    (match header with
     | Some value ->
         provider.headers <-
           provider.headers @ [ (account_routing_header, value) ]
     | None -> ());
    Ok ()

type redirect_policy = Follow_redirects | Reject_redirects

type resolved_responses_provider = {
  resolved_provider : provider;
  redirect_policy : redirect_policy;
}

(* ResponsesConnectionKey *)
type responses_connection_key = {
  key_base_url : string;
  key_routing_header : string option;
  key_auth_revision : int option;
}

let responses_connection_key_new provider auth_revision =
  {
    key_base_url = provider.base_url;
    key_routing_header =
      List.find_map
        (fun (name, value) ->
          if String.lowercase_ascii name = account_routing_header then
            Some value
          else None)
        provider.headers;
    key_auth_revision = auth_revision;
  }

let registry =
  [
    "WorkspaceSwitch";
    "WorkspaceLogin::save";
    "CodexAuth::workspace_login";
    "managed_account_session_id";
    "validate_workspace_switch";
    "switch_workspace";
    "rollback_workspace_switch";
    "exchange_workspace_token";
    "replace_if_current";
    "selected_workspace_tokens";
    "SavedAccountWorkspaceLoader";
    "AuthDocument::accounts";
    "SavedAccount::active";
    "AccountChangeSource::check";
    "AddAccountLogin::save";
    "selected_login";
    "saved_document";
    "begin_account_change";
    "document_for";
    "safe_to_auto_logout";
    "supports_saved_accounts";
    "saved_accounts";
    "add_account_login";
    "refresh_inactive_credential";
    "auth_for_saved_credential";
    "inactive_accounts_for_logout";
    "cache_saved_workspaces";
    "WorkspaceRouting";
    "WorkspaceRoutingSession";
    "WorkspaceRoutingRequest";
    "WorkspaceRoutingResolver";
    "set_workspace_routing_resolver";
    "workspace_routing";
    "ACCOUNT_ROUTING_HEADER";
    "WorkspaceRoutingContext::new";
    "WorkspaceRoutingContext::with_session";
    "apply_workspace_routing";
    "ResolvedResponsesProvider";
    "ResponsesConnectionKey::new";
  ]

let registry_count = List.length registry
