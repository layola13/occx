(* Completeness deepening round 26 (2026-12-25): auth manager
   state execution本体, semantic 1:1 at baseline 52baeae.
   Companion to Codex_provider_auth_manager_execution_semantics
   (CodexAuth / AuthConfig / load_auth / refresh本体) and
   Codex_provider_auth_storage_execution_semantics.  Transcribes
   login/src/auth/manager.rs AuthManager本体: cached-auth
   revisions (generation/owner/source/login), publish and
   set-cached ladders with saved-account policy clearing,
   reload / reload_with_cached_auth /
   reload_if_account_id_matches, restrict_auth_modes,
   external-auth install/clear/validate/commit (FixedApiKeyAuth
   and the command-backed bearer refresher), refresh_token
   guarded-reload ladder, refresh-from-authority with
   permanent-failure scoping and unsettled-refresh tracking,
   proactive refresh in auth(), logout / logout-with-revoke /
   logout-with-inactive-accounts, account grant and login
   currency, constructors, and the UnauthorizedRecovery state
   machine.  Credential values never appear in errors. *)

module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module M = Codex_auth_modes
module ST = Codex_provider_auth_storage_execution_semantics
module T = Codex_transport
module MG = Codex_provider_auth_manager_execution_semantics
module H = Codex_http_client

open MG

(* ---------- AuthManager本体 ---------- *)

type external_auth = {
  ext_resolve : unit -> (codex_auth, io_error) result;
  ext_refresh :
    previous_account_id:string option -> (codex_auth, io_error) result;
  ext_classify : io_error -> refresh_token_error;
}

let fixed_api_key_external_auth auth =
  {
    ext_resolve = (fun () -> Ok auth);
    ext_refresh = (fun ~previous_account_id:_ -> Ok auth);
    ext_classify = (fun e -> Refresh_transient e);
  }

type cached_auth = {
  mutable cached : codex_auth option;
  mutable permanent_failure : (codex_auth * A.refresh_failed) option;
  mutable saved_accounts : ST.saved_account_policy;
}

type auth_manager = {
  mgr_home : string;
  mgr_inner : cached_auth;
  mgr_mutex : Mutex.t;
  mgr_refresh_mutex : Mutex.t;
  mgr_change_state : ST.auth_change_state ref;
  mgr_change_revision : int ref;
  mgr_enable_codex_api_key_env : bool;
  mgr_store_mode : M.auth_credentials_store_mode;
  mgr_keyring_kind : M.auth_keyring_backend_kind;
  mgr_forced_login_method : forced_login_method option;
  mgr_forced_workspace_id : string list option ref;
  mgr_managed_policy : managed_auth_policy;
  mgr_chatgpt_base_url : string option;
  mgr_agent_identity_authapi_base_url : string option;
  mgr_external_auth : external_auth option ref;
  mgr_workload_identity_selected : bool;
  mgr_owns_network_policy : bool ref;
  mgr_network_policy : H.network_policy ref;
  mgr_allowed_auth_modes : A.auth_mode list option ref;
  mgr_unsettled_refresh : A.token_data option ref;
  mgr_bootstrap_cooldown :
    (string * string * float * io_error) option ref;
  mgr_hydration : auth_hydration;
  mgr_send : send_fn;
  mgr_getenv : string -> string option;
}

let bind_storage cached auth =
  match auth with
  | Some
      (Auth_chatgpt ({ chatgpt_storage; _ } as chatgpt)) ->
      Some
        (Auth_chatgpt
           {
             chatgpt with
             chatgpt_storage =
               {
                 chatgpt_storage with
                 ST.cs_saved_accounts = cached.saved_accounts;
               };
           })
  | other -> other

let make_manager ~hydration ~send ~getenv ~codex_home ~initial_auth
    ~external_auth ~enable_codex_api_key_env ~store_mode ~keyring_kind
    ~forced_login_method ~forced_workspace_id ~managed_policy
    ~chatgpt_base_url ~agent_identity_authapi_base_url
    ~workload_identity_selected ~owns_network_policy ~allowed_auth_modes =
  let cached =
    {
      cached = None;
      permanent_failure = None;
      saved_accounts = ST.saved_account_policy_default ();
    }
  in
  cached.cached <- bind_storage cached initial_auth;
  {
    mgr_home = codex_home;
    mgr_inner = cached;
    mgr_mutex = Mutex.create ();
    mgr_refresh_mutex = Mutex.create ();
    mgr_change_state = ref ST.auth_change_state_default;
    mgr_change_revision = ref 0;
    mgr_enable_codex_api_key_env = enable_codex_api_key_env;
    mgr_store_mode = store_mode;
    mgr_keyring_kind = keyring_kind;
    mgr_forced_login_method = forced_login_method;
    mgr_forced_workspace_id = ref forced_workspace_id;
    mgr_managed_policy = managed_policy;
    mgr_chatgpt_base_url = chatgpt_base_url;
    mgr_agent_identity_authapi_base_url = agent_identity_authapi_base_url;
    mgr_external_auth = ref external_auth;
    mgr_workload_identity_selected = workload_identity_selected;
    mgr_owns_network_policy = ref owns_network_policy;
    mgr_network_policy = ref H.network_policy_unmanaged;
    mgr_allowed_auth_modes = ref allowed_auth_modes;
    mgr_unsettled_refresh = ref None;
    mgr_bootstrap_cooldown = ref None;
    mgr_hydration = hydration;
    mgr_send = send;
    mgr_getenv = getenv;
  }

let manager_config manager =
  {
    cfg_codex_home = manager.mgr_home;
    cfg_store_mode = manager.mgr_store_mode;
    cfg_keyring_kind = manager.mgr_keyring_kind;
    cfg_forced_login_method = manager.mgr_forced_login_method;
    cfg_chatgpt_base_url = manager.mgr_chatgpt_base_url;
    cfg_forced_workspace_id = !(manager.mgr_forced_workspace_id);
    cfg_managed_policy = manager.mgr_managed_policy;
  }

let manager_allowed_login_methods manager =
  policy_allowed_login_methods manager.mgr_managed_policy
    manager.mgr_forced_login_method !(manager.mgr_forced_workspace_id)

let manager_effective_workspaces manager =
  policy_effective_workspaces manager.mgr_managed_policy
    !(manager.mgr_forced_workspace_id)

let auth_cached manager = manager.mgr_inner.cached
let has_external_auth manager = !(manager.mgr_external_auth) <> None

let manager_auth_mode manager =
  Option.map auth_mode (auth_cached manager)

let manager_api_auth_mode manager =
  Option.map api_auth_mode (auth_cached manager)

(* application_network_policy / http_client_factory: content
   clients bind the policy to the account current at factory
   creation; the route config replacement seam mirrors tests
   swapping auth_route_config before sharing the manager. *)
let application_network_policy manager = !(manager.mgr_network_policy)

let set_application_network_policy manager policy =
  manager.mgr_network_policy := policy

let http_client_factory_policy manager =
  H.policy_for_current_account (application_network_policy manager)

type auth_runtime_config = {
  runtime_codex_home : string;
  runtime_network_policy : H.network_policy;
}

let manager_runtime_config manager =
  {
    runtime_codex_home = manager.mgr_home;
    runtime_network_policy = application_network_policy manager;
  }

let auth_change_state manager = !(manager.mgr_change_state)
let auth_change_revision manager = !(manager.mgr_change_revision)

let auth_change_state_for manager expected =
  if same_source (auth_cached manager) (Some expected) then
    Some (auth_change_state manager)
  else None

type auth_owner = {
  owner_manager : auth_manager;
  owner_generation : int;
}

let auth_owner manager =
  {
    owner_manager = manager;
    owner_generation = (auth_change_state manager).ST.owner_generation;
  }

let auth_owner_for manager expected =
  Option.map
    (fun state ->
      { owner_manager = manager; owner_generation = state.ST.owner_generation })
    (auth_change_state_for manager expected)

let auth_owner_is_current owner =
  (auth_change_state owner.owner_manager).ST.owner_generation
  = owner.owner_generation

let has_refreshable_external_auth manager =
  has_external_auth manager
  &&
  match auth_cached manager with
  | None -> true
  | Some auth -> is_api_key_auth auth || supports_unauthorized_recovery auth

let set_cached_auth_locked manager new_auth =
  let previous = manager.mgr_inner.cached in
  let changed = not (auths_equal previous new_auth) in
  let changed_for_refresh =
    not (auths_equal_for_refresh previous new_auth)
  in
  let owner_changed =
    changed_for_refresh && not (same_owner previous new_auth)
  in
  let source_changed =
    changed_for_refresh && not (same_source previous new_auth)
  in
  let login_changed =
    changed_for_refresh && not (same_login previous new_auth)
  in
  let managed_login_changed =
    (match previous with Some (Auth_chatgpt _) -> true | _ -> false)
    <> (match new_auth with Some (Auth_chatgpt _) -> true | _ -> false)
  in
  if
    managed_login_changed
    || (owner_changed
       && (match previous with
          | Some a -> get_chatgpt_user_id a
          | None -> None)
          <> (match new_auth with
             | Some a -> get_chatgpt_user_id a
             | None -> None))
  then begin
    ST.policy_clear manager.mgr_inner.saved_accounts;
    manager.mgr_inner.saved_accounts <-
      ST.saved_account_policy_default ()
  end;
  let new_auth = bind_storage manager.mgr_inner new_auth in
  (* The primary account owner revokes application network
     policy on owner change; auxiliary/provider managers that
     share the policy never invalidate it. *)
  if owner_changed && !(manager.mgr_owns_network_policy) then
    H.network_policy_invalidate !(manager.mgr_network_policy);
  if changed_for_refresh then manager.mgr_inner.permanent_failure <- None;
  manager.mgr_inner.cached <- new_auth;
  if changed_for_refresh then begin
    let state = !(manager.mgr_change_state) in
    manager.mgr_change_state :=
      {
        ST.generation = state.generation + 1;
        owner_generation =
          state.owner_generation + (if owner_changed then 1 else 0);
        source_generation =
          state.source_generation + (if source_changed then 1 else 0);
        login_generation =
          state.login_generation + (if login_changed then 1 else 0);
      };
    incr manager.mgr_change_revision
  end;
  changed

let set_cached_auth manager new_auth =
  Mutex.lock manager.mgr_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock manager.mgr_mutex)
    (fun () -> set_cached_auth_locked manager new_auth)

let publish_reloaded_auth manager generation auth =
  Mutex.lock manager.mgr_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock manager.mgr_mutex)
    (fun () ->
      if !(manager.mgr_change_state).generation <> generation then None
      else
        let changed_for_refresh =
          not (auths_equal_for_refresh manager.mgr_inner.cached auth)
        in
        let changed = set_cached_auth_locked manager auth in
        Some (changed, changed_for_refresh))

let invalidate_pending_auth_reads manager =
  Mutex.lock manager.mgr_mutex;
  let state = !(manager.mgr_change_state) in
  manager.mgr_change_state :=
    { state with ST.generation = state.generation + 1 };
  Mutex.unlock manager.mgr_mutex

let refresh_failure_for_auth manager auth =
  match manager.mgr_inner.permanent_failure with
  | Some (failed_auth, error)
    when auths_equal_for_refresh (Some auth) (Some failed_auth) ->
      Some error
  | _ -> None

let record_permanent_failure_if_unchanged manager attempted error =
  if auths_equal_for_refresh (Some attempted) manager.mgr_inner.cached then
    manager.mgr_inner.permanent_failure <- Some (attempted, error)

let validate_external_auth manager auth provider =
  match
    validate_auth_restrictions
      (Some (manager_allowed_login_methods manager))
      (manager_effective_workspaces manager)
      auth
  with
  | Ok () -> Ok ()
  | Error message -> Error (provider.ext_classify (other_error message))

let resolve_external_auth manager provider =
  match provider.ext_resolve () with
  | Error e -> Error (provider.ext_classify e)
  | Ok auth -> (
      match validate_external_auth manager auth provider with
      | Ok () -> Ok auth
      | Error e -> Error e)

let try_load_managed_auth manager cached_auth =
  load_auth ~hydration:manager.mgr_hydration ~getenv:manager.mgr_getenv
    ~codex_home:manager.mgr_home
    ~enable_codex_api_key_env:manager.mgr_enable_codex_api_key_env
    ~store_mode:manager.mgr_store_mode
    ~allowed_login_methods:(Some (manager_allowed_login_methods manager))
    ~forced_workspace_id:(manager_effective_workspaces manager)
    ~chatgpt_base_url:manager.mgr_chatgpt_base_url
    ~keyring_kind:manager.mgr_keyring_kind
    ~agent_identity_authapi_base_url:
      manager.mgr_agent_identity_authapi_base_url ~cached_auth
    ~allowed_auth_modes:!(manager.mgr_allowed_auth_modes) ()
  |> function
  | Error e -> Error e
  | Ok auth ->
      Ok
        (match auth with
        | Some auth
          when validate_auth_restrictions
                 (Some (manager_allowed_login_methods manager))
                 (manager_effective_workspaces manager)
                 auth
               = Ok () ->
            Some auth
        | _ -> None)

let manager_load_auth manager cached_auth =
  match !(manager.mgr_external_auth) with
  | Some provider ->
      let cached = auth_cached manager in
      if
        match cached with
        | Some auth -> refresh_failure_for_auth manager auth <> None
        | None -> false
      then Ok cached
      else
        (match resolve_external_auth manager provider with
        | Ok auth -> Ok (Some auth)
        | Error (Refresh_permanent error) ->
            (match cached with
            | Some auth ->
                record_permanent_failure_if_unchanged manager auth error
            | None -> ());
            Ok cached
        | Error (Refresh_transient _) ->
            Ok
              (match cached with
              | Some auth
                when validate_auth_restrictions
                       (Some (manager_allowed_login_methods manager))
                       (manager_effective_workspaces manager)
                       auth
                     = Ok () ->
                  Some auth
              | _ -> None)
        | Error (Refresh_policy _) -> Ok cached)
  | None -> (
      match try_load_managed_auth manager cached_auth with
      | Ok auth -> Ok auth
      | Error e -> Error (Refresh_transient e))

let reload_inner manager =
  let rec loop () =
    let generation = !(manager.mgr_change_state).generation in
    match manager_load_auth manager None with
    | Error e -> Error e
    | Ok new_auth -> (
        match publish_reloaded_auth manager generation new_auth with
        | Some (changed, _) -> Ok changed
        | None -> loop ())
  in
  loop ()

let reload manager =
  match reload_inner manager with Ok changed -> changed | Error _ -> false

type reload_outcome = Reloaded_changed | Reloaded_no_change | Reload_skipped

let reload_if_account_id_matches manager expected_account_id =
  match expected_account_id with
  | None -> Ok Reload_skipped
  | Some expected ->
      let rec loop () =
        let generation = !(manager.mgr_change_state).generation in
        match manager_load_auth manager None with
        | Error e -> Error (other_error (refresh_error_to_string e))
        | Ok new_auth ->
            let new_account_id =
              match new_auth with
              | Some auth -> get_account_id auth
              | None -> None
            in
            if new_account_id <> Some expected then Ok Reload_skipped
            else
              (match publish_reloaded_auth manager generation new_auth with
              | Some (_, true) -> Ok Reloaded_changed
              | Some (_, false) -> Ok Reloaded_no_change
              | None -> loop ())
      in
      loop ()

let restrict_auth_modes manager modes =
  let modes =
    match !(manager.mgr_allowed_auth_modes) with
    | Some previous -> List.filter (fun m -> List.mem m previous) modes
    | None -> modes
  in
  manager.mgr_allowed_auth_modes := Some modes;
  Ok ()

let reload_with_cached_auth manager =
  Mutex.lock manager.mgr_refresh_mutex;
  let result =
    if has_external_auth manager then Ok false
    else
      let rec loop () =
        let generation = !(manager.mgr_change_state).generation in
        let cached = auth_cached manager in
        match try_load_managed_auth manager cached with
        | Error e -> Error e
        | Ok new_auth -> (
            match publish_reloaded_auth manager generation new_auth with
            | Some (changed, _) -> Ok changed
            | None -> loop ())
      in
      loop ()
  in
  Mutex.unlock manager.mgr_refresh_mutex;
  result

let commit_external_auth manager auth =
  let persist =
    if is_external_chatgpt_tokens auth then
      match get_current_auth_json auth with
      | None ->
          Error
            (Refresh_transient
               (other_error
                  "external ChatGPT auth tokens are missing auth state"))
      | Some auth_dot_json -> (
          match
            save_auth ~codex_home:manager.mgr_home ~auth:auth_dot_json
              ~store_mode:M.Ephemeral
              ~keyring_kind:M.default_auth_keyring_backend_kind
          with
          | Ok () -> Ok ()
          | Error e -> Error (Refresh_transient e))
    else Ok ()
  in
  match persist with
  | Error e -> Error e
  | Ok () ->
      ignore (set_cached_auth manager (Some auth));
      Ok ()

let install_external_auth manager provider =
  match resolve_external_auth manager provider with
  | Error e -> Error e
  | Ok auth ->
      manager.mgr_external_auth := Some provider;
      manager.mgr_inner.permanent_failure <- None;
      commit_external_auth manager auth

let set_external_auth manager provider =
  if manager.mgr_workload_identity_selected then
    Error
      (permanent_external_auth_error
         "workload identity auth cannot be replaced at runtime")
  else install_external_auth manager provider

(* with_initial_external_auth: hydrate startup credentials
   before sharing; initial selection must not revoke policy
   composed for those credentials, so ownership is suspended
   for the install and restored afterwards. *)
let with_initial_external_auth manager provider =
  let owns = !(manager.mgr_owns_network_policy) in
  manager.mgr_owns_network_policy := false;
  let result = install_external_auth manager provider in
  manager.mgr_owns_network_policy := owns;
  result

let clear_external_auth manager =
  if manager.mgr_workload_identity_selected then ()
  else if !(manager.mgr_external_auth) <> None then begin
    manager.mgr_external_auth := None;
    ignore (set_cached_auth manager None)
  end

let set_forced_chatgpt_workspace_id manager workspace_id =
  Mutex.lock manager.mgr_mutex;
  if !(manager.mgr_forced_workspace_id) <> workspace_id then begin
    manager.mgr_forced_workspace_id := workspace_id;
    let state = !(manager.mgr_change_state) in
    manager.mgr_change_state :=
      { state with ST.generation = state.generation + 1 }
  end;
  Mutex.unlock manager.mgr_mutex

let refresh_external_auth manager =
  match !(manager.mgr_external_auth) with
  | None ->
      Error
        (Refresh_transient (other_error "external auth is not configured"))
  | Some provider ->
      let previous_account_id =
        match auth_cached manager with
        | Some auth -> get_account_id auth
        | None -> None
      in
      (match provider.ext_refresh ~previous_account_id with
      | Error e -> Error (provider.ext_classify e)
      | Ok refreshed -> (
          match validate_external_auth manager refreshed provider with
          | Error e -> Error e
          | Ok () -> commit_external_auth manager refreshed))

let refresh_and_persist_chatgpt_token manager storage tokens reason =
  let previous_unsettled = !(manager.mgr_unsettled_refresh) in
  manager.mgr_unsettled_refresh := Some tokens;
  let result =
    match
      refresh_saved_oauth ~send:manager.mgr_send
        ~getenv:manager.mgr_getenv tokens reason
    with
    | Error e -> Error e
    | Ok (response, provenance) -> (
        match persist_tokens storage tokens provenance response with
        | Ok _ -> Ok ()
        | Error e -> Error (Refresh_transient e))
  in
  manager.mgr_unsettled_refresh :=
    (match result with Ok () -> None | Error _ -> previous_unsettled);
  match result with
  | Error e -> Error e
  | Ok () ->
      ignore (reload manager);
      Ok ()

let refresh_token_from_authority_impl manager reason =
  let attempted = auth_cached manager in
  match
    match attempted with
    | Some auth -> refresh_failure_for_auth manager auth
    | None -> None
  with
  | Some error -> Error (Refresh_permanent error)
  | None ->
      let result =
        if has_external_auth manager then refresh_external_auth manager
        else
          match attempted with
          | Some (Auth_chatgpt { chatgpt_state; chatgpt_storage }) -> (
              match !(chatgpt_state.state_auth) with
              | Some { A.tokens = Some tokens; _ } ->
                  refresh_and_persist_chatgpt_token manager chatgpt_storage
                    tokens reason
              | _ ->
                  Error
                    (Refresh_transient
                       (other_error "Token data is not available.")))
          | _ -> Ok ()
      in
      (match (attempted, result) with
      | Some auth, Error (Refresh_permanent error) ->
          record_permanent_failure_if_unchanged manager auth error
      | _ -> ());
      result

(* A cancelled exchange (the send seam raising, the synchronous
   form of a dropped refresh future) must release the refresh
   lock like upstream cancellation does; the started exchange
   stays marked unsettled in refresh_and_persist_chatgpt_token. *)
let refresh_token_from_authority_with_reason manager reason =
  Mutex.lock manager.mgr_refresh_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock manager.mgr_refresh_mutex)
    (fun () -> refresh_token_from_authority_impl manager reason)

let refresh_token_from_authority manager =
  refresh_token_from_authority_with_reason manager A.Refresh_forced

let refresh_token_with_reason manager reason expected_auth =
  Mutex.lock manager.mgr_refresh_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock manager.mgr_refresh_mutex)
    (fun () ->
  let result =
    let auth_before = auth_cached manager in
    if
      match expected_auth with
      | Some expected ->
          not (auths_equal_for_refresh auth_before (Some expected))
      | None -> false
    then Ok ()
    else if has_external_auth manager then
      refresh_token_from_authority_impl manager reason
    else if
      match auth_before with
      | Some auth -> is_api_key_auth auth || is_personal_access_token_auth auth
      | None -> false
    then Ok ()
    else
      let expected_account_id =
        match auth_before with
        | Some auth -> get_account_id auth
        | None -> None
      in
      (match reload_if_account_id_matches manager expected_account_id with
      | Error e -> Error (Refresh_transient e)
      | Ok Reloaded_changed -> Ok ()
      | Ok Reloaded_no_change ->
          refresh_token_from_authority_impl manager reason
      | Ok Reload_skipped ->
          Error
            (Refresh_permanent
               {
                 A.reason = A.Other;
                 message =
                   "Your access token could not be refreshed because you \
                    have since logged out or signed in to another account. \
                    Please sign in again.";
               }))
  in
  result)

let refresh_token manager =
  refresh_token_with_reason manager A.Refresh_forced None

let refresh_token_if_unchanged manager expected =
  refresh_token_with_reason manager A.Refresh_forced (Some expected)

let needs_proactive_refresh manager =
  match auth_cached manager with
  | Some auth -> proactive_refresh_reason auth <> None
  | None -> false

let manager_auth manager =
  if has_external_auth manager then
    match reload_inner manager with
    | Ok _ -> auth_cached manager
    | Error _ -> None
  else
    match auth_cached manager with
    | None -> None
    | Some auth -> (
        match proactive_refresh_reason auth with
        | None -> auth_cached manager
        | Some reason -> (
            match refresh_token_with_reason manager reason (Some auth) with
            | Ok () -> auth_cached manager
            | Error _ -> Some auth))

let is_chatgpt_refresh_unsettled manager auth =
  match !(manager.mgr_unsettled_refresh) with
  | None -> Ok false
  | Some tokens ->
      Ok
        (match get_current_auth_json auth with
        | Some json -> (
            match json.tokens with
            | Some current -> ST.token_equal current tokens
            | None -> false)
        | None -> false)

let ensure_logout_allowed manager =
  if manager.mgr_workload_identity_selected then
    Error
      {
        (other_error
           "workload identity auth is managed by the host and cannot be \
            logged out")
        with
        ST.kind = "PermissionDenied";
      }
  else Ok ()

let manager_logout manager =
  let* () = ensure_logout_allowed manager in
  let* removed =
    logout_all_stores ~codex_home:manager.mgr_home
      ~store_mode:manager.mgr_store_mode ~keyring_kind:manager.mgr_keyring_kind
      ~grants:None
  in
  invalidate_pending_auth_reads manager;
  clear_external_auth manager;
  ignore (reload manager);
  Ok removed

let manager_logout_with_inactive manager inactive =
  let* () = ensure_logout_allowed manager in
  let cached_auth =
    match auth_cached manager with
    | Some auth -> get_current_auth_json auth
    | None -> None
  in
  let grants = ref [] in
  let result =
    logout_all_stores ~codex_home:manager.mgr_home
      ~store_mode:manager.mgr_store_mode ~keyring_kind:manager.mgr_keyring_kind
      ~grants:(Some grants)
  in
  match result with
  | Error e ->
      revoke_removed_grants ~send:manager.mgr_send ~getenv:manager.mgr_getenv !grants;
      Error e
  | Ok removed ->
      List.iter
        (fun auth ->
          match get_current_auth_json auth with
          | Some credential ->
              grants := ST.collect_logout_grant !grants credential
          | None -> ())
        inactive;
      (match cached_auth with
      | Some credential ->
          grants := ST.collect_logout_grant !grants credential
      | None -> ());
      invalidate_pending_auth_reads manager;
      clear_external_auth manager;
      ignore (reload manager);
      revoke_removed_grants ~send:manager.mgr_send ~getenv:manager.mgr_getenv !grants;
      Ok removed

let manager_logout_with_revoke manager =
  manager_logout_with_inactive manager []

(* account grant / login currency *)
let read_persisted_account_tokens manager =
  let storage =
    ST.create_auth_storage ~codex_home:manager.mgr_home
      ~mode:manager.mgr_store_mode ~kind:manager.mgr_keyring_kind
  in
  let release = ST.auth_storage_commit_guard () in
  let result = ST.committed_load_account_grant storage in
  release ();
  match result with
  | Error _ ->
      Error (other_error "Account credential storage is unavailable.")
  | Ok stored ->
      Ok
        (match stored with
        | Some auth when ST.resolved_mode auth = A.Chatgpt -> auth.tokens
        | _ -> None)

let account_login_is_current manager expected =
  match expected with
  | Auth_chatgpt _ -> (
      match get_token_data expected with
      | Error e -> Error e
      | Ok expected_tokens ->
          if
            match expected_tokens.login_owner_id with
            | None -> true
            | Some id -> id = ""
          then Ok false
          else
            let matches_owner () =
              match auth_cached manager with
              | Some (Auth_chatgpt _ as auth) -> (
                  match get_token_data auth with
                  | Ok tokens ->
                      same_account_login expected_tokens tokens
                  | Error _ -> false)
              | _ -> false
            in
            if not (matches_owner ()) then Ok false
            else
              let* stored = read_persisted_account_tokens manager in
              Ok
                (matches_owner ()
                &&
                match stored with
                | Some tokens -> same_account_login expected_tokens tokens
                | None -> false))
  | _ ->
      Ok
        (match auth_cached manager with
        | Some (Auth_chatgpt _) -> false
        | Some current ->
            get_account_id current = get_account_id expected
            && get_chatgpt_user_id current = get_chatgpt_user_id expected
        | None -> false)

let account_oauth_grant manager =
  if has_external_auth manager || manager.mgr_store_mode = M.Ephemeral then
    Ok None
  else
    match auth_cached manager with
    | Some (Auth_chatgpt _ as auth) ->
        if
          validate_auth_restrictions
            (Some (manager_allowed_login_methods manager))
            (manager_effective_workspaces manager)
            auth
          <> Ok ()
        then Ok None
        else
          let* cached = get_token_data auth in
          let* stored = read_persisted_account_tokens manager in
          Ok
            (match stored with
            | Some tokens
              when (match tokens.oauth_provenance with
                   | Some p ->
                       U.trim p.issuer <> "" && U.trim p.client_id <> ""
                   | None -> false)
                   && (match tokens.login_owner_id with
                      | Some id -> id <> ""
                      | None -> false)
                   && tokens.refresh_token <> ""
                   && (match tokens.id_token.chatgpt_user_id with
                      | Some id -> id <> ""
                      | None -> false)
                   && (match tokens.account_id with
                      | Some id -> id <> ""
                      | None -> false)
                   && same_account_grant tokens cached ->
                Some tokens
            | _ -> None)
    | _ -> Ok None

(* ---------- account grant lease (account_grant.rs) ---------- *)

type account_oauth_grant = {
  grant_manager : auth_manager;
  grant_tokens : A.token_data;
  grant_login_generation : int;
}

type account_oauth_grant_lease = {
  lease_grant : account_oauth_grant;
  lease_released : bool ref;
}

let grant_owner_is_current grant =
  (auth_change_state grant.grant_manager).ST.login_generation
  = grant.grant_login_generation
  &&
  match auth_cached grant.grant_manager with
  | Some (Auth_chatgpt _ as auth) -> (
      match get_token_data auth with
      | Ok tokens -> same_account_grant grant.grant_tokens tokens
      | Error _ -> false)
  | _ -> false

(* account_oauth_grant inspection: the login generation is
   captured before the storage read, so a login change during
   the read can never mint a grant for the new login. *)
let account_oauth_grant_handle manager =
  let login_generation = (auth_change_state manager).ST.login_generation in
  match account_oauth_grant manager with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some tokens) ->
      let grant =
        {
          grant_manager = manager;
          grant_tokens = tokens;
          grant_login_generation = login_generation;
        }
      in
      if grant_owner_is_current grant then Ok (Some grant) else Ok None

(* lease_account_oauth_grant: refresh exclusion lasts only
   through the IdP exchange; login and logout stay available
   and invalidate the grant independently of the lease.  The
   synchronous form holds the refresh mutex, so a refresh on
   another thread waits until release. *)
let lease_account_oauth_grant manager =
  Mutex.lock manager.mgr_refresh_mutex;
  match account_oauth_grant_handle manager with
  | Ok (Some grant) ->
      Ok (Some { lease_grant = grant; lease_released = ref false })
  | Ok None ->
      Mutex.unlock manager.mgr_refresh_mutex;
      Ok None
  | Error e ->
      Mutex.unlock manager.mgr_refresh_mutex;
      Error e

let lease_tokens lease = lease.lease_grant.grant_tokens
let grant_tokens grant = grant.grant_tokens

let lease_release lease =
  if not !(lease.lease_released) then begin
    lease.lease_released := true;
    Mutex.unlock lease.lease_grant.grant_manager.mgr_refresh_mutex
  end;
  lease.lease_grant

let grant_same_credential a b =
  a.grant_login_generation = b.grant_login_generation
  && M.account_oauth_grant_revision a.grant_tokens
     = M.account_oauth_grant_revision b.grant_tokens

(* current_tokens: a storage failure is an error, never proof
   the saved grant is still valid; restoring identical
   credentials after a login change cannot revive the grant
   because the login generation moved. *)
let grant_current_tokens grant =
  if not (grant_owner_is_current grant) then Ok None
  else
    match read_persisted_account_tokens grant.grant_manager with
    | Error e -> Error e
    | Ok stored ->
        Ok
          (match stored with
          | Some tokens
            when grant_owner_is_current grant
                 && M.account_oauth_grant_revision grant.grant_tokens
                    = M.account_oauth_grant_revision tokens ->
              Some tokens
          | _ -> None)

(* AuthOwner::chatgpt_preference_key: bound to user+workspace,
   survives a same-owner refresh or legacy metadata drop,
   never minted for a stale owner or empty identity. *)
let auth_owner_chatgpt_preference_key owner =
  let manager = owner.owner_manager in
  if not (auth_owner_is_current owner) then None
  else
    match auth_cached manager with
    | Some auth when is_chatgpt_auth auth -> (
        match (get_chatgpt_user_id auth, get_account_id auth) with
        | Some user, Some workspace
          when U.trim user <> "" && U.trim workspace <> "" ->
            Some
              (M.chatgpt_preference_key_digest
                 ~api_auth_mode:(A.auth_mode_to_string (api_auth_mode auth))
                 ~user ~workspace)
        | _ -> None)
    | _ -> None

(* constructors *)
let manager_new ~hydration ~send ?(getenv = Sys.getenv_opt) config
    ~enable_codex_api_key_env =
  let initial =
    match
      config_load_auth_with_cached ~hydration ~getenv config
        ~enable_codex_api_key_env ~allowed_auth_modes:None ~cached_auth:None
    with
    | Ok auth -> auth
    | Error _ -> None
  in
  make_manager ~hydration ~send ~getenv ~codex_home:config.cfg_codex_home
    ~initial_auth:initial ~external_auth:None ~enable_codex_api_key_env
    ~store_mode:config.cfg_store_mode ~keyring_kind:config.cfg_keyring_kind
    ~forced_login_method:config.cfg_forced_login_method
    ~forced_workspace_id:config.cfg_forced_workspace_id
    ~managed_policy:config.cfg_managed_policy
    ~chatgpt_base_url:config.cfg_chatgpt_base_url
    ~agent_identity_authapi_base_url:
      (match
         M.agent_identity_authapi_base_url ~getenv
           ~chatgpt_base_url:config.cfg_chatgpt_base_url ()
       with
      | Ok url -> Some url
      | Error _ -> None)
    ~workload_identity_selected:false ~owns_network_policy:true
    ~allowed_auth_modes:None

let manager_from_auth_for_testing ~hydration ~send auth =
  make_manager ~hydration ~send ~getenv:Sys.getenv_opt
    ~codex_home:"non-existent" ~initial_auth:(Some auth) ~external_auth:None
    ~enable_codex_api_key_env:false ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind
    ~forced_login_method:None ~forced_workspace_id:None
    ~managed_policy:managed_auth_policy_default ~chatgpt_base_url:None
    ~agent_identity_authapi_base_url:None ~workload_identity_selected:false
    ~owns_network_policy:true ~allowed_auth_modes:None

let manager_from_api_key ~hydration ~send ~api_key ~codex_home =
  let auth = from_api_key api_key in
  make_manager ~hydration ~send ~getenv:Sys.getenv_opt ~codex_home
    ~initial_auth:(Some auth)
    ~external_auth:(Some (fixed_api_key_external_auth auth))
    ~enable_codex_api_key_env:false ~store_mode:M.Ephemeral
    ~keyring_kind:M.default_auth_keyring_backend_kind
    ~forced_login_method:None ~forced_workspace_id:None
    ~managed_policy:managed_auth_policy_default ~chatgpt_base_url:None
    ~agent_identity_authapi_base_url:None ~workload_identity_selected:false
    ~owns_network_policy:false ~allowed_auth_modes:None

let manager_external_bearer ~hydration ~send ~config ~env ~codex_home =
  let refresher = M.bearer_refresher_create ~env config in
  let provider =
    {
      ext_resolve =
        (fun () ->
          match M.bearer_refresher_resolve refresher with
          | Ok token -> Ok (from_api_key token)
          | Error msg -> Error (other_error msg));
      ext_refresh =
        (fun ~previous_account_id:_ ->
          match M.bearer_refresher_refresh refresher with
          | Ok token -> Ok (from_api_key token)
          | Error msg -> Error (other_error msg));
      ext_classify = (fun e -> Refresh_transient e);
    }
  in
  make_manager ~hydration ~send ~getenv:Sys.getenv_opt ~codex_home
    ~initial_auth:None ~external_auth:(Some provider)
    ~enable_codex_api_key_env:false ~store_mode:M.Ephemeral
    ~keyring_kind:M.default_auth_keyring_backend_kind
    ~forced_login_method:None ~forced_workspace_id:None
    ~managed_policy:managed_auth_policy_default ~chatgpt_base_url:None
    ~agent_identity_authapi_base_url:None ~workload_identity_selected:false
    ~owns_network_policy:false ~allowed_auth_modes:None

let manager_from_optional_auth_for_testing ~hydration ~send auth =
  make_manager ~hydration ~send ~getenv:Sys.getenv_opt
    ~codex_home:"non-existent" ~initial_auth:auth ~external_auth:None
    ~enable_codex_api_key_env:false ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind
    ~forced_login_method:None ~forced_workspace_id:None
    ~managed_policy:managed_auth_policy_default ~chatgpt_base_url:None
    ~agent_identity_authapi_base_url:None ~workload_identity_selected:false
    ~owns_network_policy:true ~allowed_auth_modes:None

let manager_from_auth_for_testing_with_home ~hydration ~send auth ~codex_home =
  make_manager ~hydration ~send ~getenv:Sys.getenv_opt ~codex_home
    ~initial_auth:(Some auth) ~external_auth:None
    ~enable_codex_api_key_env:false ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind
    ~forced_login_method:None ~forced_workspace_id:None
    ~managed_policy:managed_auth_policy_default ~chatgpt_base_url:None
    ~agent_identity_authapi_base_url:None ~workload_identity_selected:false
    ~owns_network_policy:true ~allowed_auth_modes:None

(* Test seam mirroring the upstream pre-share field assignment. *)
let with_workload_identity_selected manager =
  { manager with mgr_workload_identity_selected = true }

(* external_bearer_with_runtime: a command-backed credential
   source inherits the caller's home and network policy but
   never owns (invalidates) that policy. *)
let manager_external_bearer_with_runtime ~hydration ~send ~config ~env runtime =
  let manager =
    manager_external_bearer ~hydration ~send ~config ~env
      ~codex_home:runtime.runtime_codex_home
  in
  manager.mgr_network_policy := runtime.runtime_network_policy;
  manager

(* ---------- workspace switching / saved-account bridge ----------
   The workspace execution本体 carries its own host record;
   the manager hands it the live cached snapshot, the shared
   committed storage (and its saved-account policy), the
   effective workspace allowlist, the external-auth presence
   and the auth()/reload() hooks, so a switch publishes
   through set_cached_auth exactly like upstream. *)

module WS = Codex_provider_login_workspace_execution_semantics

let workspace_host manager =
  let host =
    WS.manager_create ~send:manager.mgr_send
      ?chatgpt_base_url:manager.mgr_chatgpt_base_url ()
  in
  host.WS.cached_auth :=
    (match auth_cached manager with
    | Some (Auth_chatgpt { chatgpt_state; chatgpt_storage }) ->
        Some
          (WS.Chatgpt
             {
               WS.storage = chatgpt_storage;
               current = chatgpt_state.state_auth;
             })
    | Some auth -> (
        match get_current_auth_json auth with
        | Some json -> Some (WS.Other_auth json)
        | None -> None)
    | None -> None);
  host.WS.external_auth := has_external_auth manager;
  host.WS.allowed_workspaces := manager_effective_workspaces manager;
  host.WS.auth_hook := (fun () -> ignore (manager_auth manager));
  host.WS.reload_hook := (fun () -> ignore (reload manager));
  host

let manager_managed_account_session_id manager =
  WS.managed_account_session_id
    (match !((workspace_host manager).WS.cached_auth) with
    | Some auth -> auth
    | None -> WS.Other_auth A.empty_auth)

let manager_switch_workspace manager session_id workspace_id =
  WS.switch_workspace (workspace_host manager) session_id workspace_id

let manager_rollback_workspace_switch manager switched =
  WS.rollback_workspace_switch (workspace_host manager) switched

let manager_workspace_login manager session_id workspace_id connection =
  match !((workspace_host manager).WS.cached_auth) with
  | Some auth -> WS.workspace_login_of_auth auth session_id workspace_id connection
  | None -> Error (other_error "Workspace sign-in requires a managed login")

let manager_saved_document manager =
  WS.saved_document (workspace_host manager)

let manager_add_account_login manager =
  WS.add_account_login (workspace_host manager)
    (fun ~access_token:_ ~workspace:_ -> Ok [])

(* ---------- saved accounts (single-login gate) ---------- *)

let manager_saved_account_policy manager = manager.mgr_inner.saved_accounts

let supports_saved_accounts manager =
  (not (has_external_auth manager))
  &&
  match auth_cached manager with
  | Some (Auth_chatgpt { chatgpt_storage; _ }) ->
      ST.committed_saved_accounts_enabled chatgpt_storage
  | _ -> false

let saved_accounts manager =
  match auth_cached manager with
  | Some (Auth_chatgpt { chatgpt_storage; _ })
    when not (has_external_auth manager) -> (
      match ST.committed_sessions chatgpt_storage with
      | Ok (Some doc) -> Ok (ST.document_logins doc)
      | Ok None ->
          Error (other_error "No saved ChatGPT login is available")
      | Error e -> Error e)
  | _ -> Error (other_error "Saved accounts are disabled")

(* ---------- workload identity process config ---------- *)

module W = Codex_workload_identity

let workload_invalid message = Error (other_error message)

let workload_required_unicode getenv name =
  match getenv name with
  | None ->
      workload_invalid
        (Printf.sprintf "workload identity requires %s" name)
  | Some value ->
      let value = M.unicode_trim value in
      if value = "" || not (U.utf8_is_valid value) then
        workload_invalid
          (Printf.sprintf "workload identity variable %s is invalid" name)
      else Ok value

let workload_optional_unicode getenv name =
  match getenv name with
  | None -> Ok None
  | Some value ->
      if U.utf8_is_valid value then Ok (Some value)
      else
        workload_invalid
          (Printf.sprintf "workload identity variable %s is invalid" name)

let workload_classify_environment chatgpt_base_url =
  let trimmed = M.unicode_trim chatgpt_base_url in
  let rec strip_slashes value =
    let n = String.length value in
    if n > 0 && value.[n - 1] = '/' then strip_slashes (String.sub value 0 (n - 1))
    else value
  in
  match strip_slashes trimmed with
  | "https://chatgpt.com" | "https://chatgpt.com/backend-api"
  | "https://chatgpt.com/codex" | "https://chatgpt.com/backend-api/codex"
  | "https://chat.openai.com" | "https://chat.openai.com/backend-api"
  | "https://chat.openai.com/codex"
  | "https://chat.openai.com/backend-api/codex" ->
      Ok M.Production
  | "https://chatgpt-staging.com" | "https://chatgpt-staging.com/backend-api"
  | "https://chatgpt-staging.com/codex"
  | "https://chatgpt-staging.com/backend-api/codex" ->
      Ok M.Staging
  | _ ->
      workload_invalid
        "Workload identity requires a supported production or staging \
         ChatGPT URL. Check `chatgpt_base_url` in your Codex configuration."

(* resolve_config: markers select workload identity and partial
   configuration fails closed; it never falls back to an explicit
   access token or stored credentials. *)
let workload_resolve_config ~getenv ~chatgpt_base_url =
  if not (M.is_workload_identity_selected ~getenv ()) then Ok None
  else
    let ( let* ) = Result.bind in
    let* federation_rule_id =
      workload_required_unicode getenv M.openai_federation_rule_id_env_var
    in
    let* source =
      workload_optional_unicode getenv M.openai_identity_token_source_env_var
    in
    let* assertion_source =
      match source with
      | None | Some "file" ->
          if
            getenv M.openai_spiffe_audience_env_var <> None
            || getenv M.openai_spiffe_id_env_var <> None
          then
            workload_invalid
              "SPIFFE settings require OPENAI_IDENTITY_TOKEN_SOURCE=spiffe"
          else
            let* path =
              match getenv M.openai_identity_token_file_env_var with
              | None ->
                  workload_invalid
                    (Printf.sprintf "workload identity requires %s"
                       M.openai_identity_token_file_env_var)
              | Some path -> Ok path
            in
            if Filename.is_relative path then
              workload_invalid
                (Printf.sprintf "%s must be an absolute path"
                   M.openai_identity_token_file_env_var)
            else Ok (W.File path)
      | Some "spiffe" ->
          if getenv M.openai_identity_token_file_env_var <> None then
            workload_invalid
              "SPIFFE authentication cannot also set \
               OPENAI_IDENTITY_TOKEN_FILE"
          else
            let* endpoint =
              workload_required_unicode getenv M.spiffe_endpoint_socket_env_var
            in
            let* audience =
              workload_required_unicode getenv M.openai_spiffe_audience_env_var
            in
            let* spiffe_id =
              workload_optional_unicode getenv M.openai_spiffe_id_env_var
            in
            (match W.spiffe_api_create ~endpoint ~audience ~spiffe_id with
            | Ok api -> Ok (W.Spiffe api)
            | Error e -> workload_invalid (W.workload_error_to_string e))
      | Some _ ->
          workload_invalid
            "OPENAI_IDENTITY_TOKEN_SOURCE must be file or spiffe"
    in
    let* workload_identity_context =
      workload_optional_unicode getenv
        M.openai_workload_identity_context_env_var
    in
    let* environment = workload_classify_environment chatgpt_base_url in
    match
      W.config_create ~federation_rule_id ~assertion_source
        ~workload_identity_context
    with
    | Ok config -> Ok (Some (config, environment))
    | Error e -> workload_invalid (W.workload_error_to_string e)

(* WorkloadIdentitySessionConfig / fingerprint / session registry
   (login/src/auth/workload_identity.rs): one process session per
   fingerprint; the route (proxy policy) is not part of the
   fingerprint, so a route change reuses the active session while
   any source/environment/rule/token-url/context change conflicts.
   The registry holds the session weakly, as upstream. *)
type workload_session_config = {
  ws_config : W.config;
  ws_environment : M.workload_identity_environment;
  ws_token_url : string;
  ws_route : string;
}

let workload_session_config_create ~config ~environment ~token_url
    ?(route = "reqwest_default") () =
  { ws_config = config; ws_environment = environment; ws_token_url = token_url;
    ws_route = route }

let workload_resolve_session_config ~getenv ~chatgpt_base_url =
  match workload_resolve_config ~getenv ~chatgpt_base_url with
  | Ok None -> Ok None
  | Ok (Some (config, environment)) ->
      Ok
        (Some
           (workload_session_config_create ~config ~environment
              ~token_url:(M.workload_token_url environment) ()))
  | Error e -> Error e

(* Debug shape: the workload identity context value is redacted. *)
let workload_session_config_debug session_config =
  let source =
    match session_config.ws_config.W.assertion_source with
    | W.File path -> Printf.sprintf "File(%S)" path
    | W.Spiffe api ->
        Printf.sprintf "Spiffe(socket_path: %S, audience: %S)" api.W.socket_path
          api.W.audience
  in
  let environment =
    match session_config.ws_environment with
    | M.Production -> "Production"
    | M.Staging -> "Staging"
  in
  let context =
    match session_config.ws_config.W.workload_identity_context with
    | Some _ -> "Some(\"[redacted]\")"
    | None -> "None"
  in
  Printf.sprintf
    "WorkloadIdentitySessionConfig { assertion_source: %s, environment: %s, \
     federation_rule_id: %S, token_url: %S, workload_identity_context: %s }"
    source environment
    session_config.ws_config.W.federation_rule_id
    session_config.ws_token_url context

type workload_fingerprint = {
  wf_assertion_source : W.assertion_source;
  wf_environment : M.workload_identity_environment;
  wf_federation_rule_id : string;
  wf_token_url : string;
  wf_context : string option;
}

let workload_fingerprint session_config =
  {
    wf_assertion_source = session_config.ws_config.W.assertion_source;
    wf_environment = session_config.ws_environment;
    wf_federation_rule_id =
      M.unicode_trim session_config.ws_config.W.federation_rule_id;
    wf_token_url = session_config.ws_token_url;
    wf_context = session_config.ws_config.W.workload_identity_context;
  }

type workload_session = {
  wsession_config : workload_session_config;
  wsession_send : send_fn;
  wsession_state : W.cache_state;
  wsession_subject : string option ref;
}

type workload_session_registry = {
  mutable wregistry_entry :
    (workload_fingerprint * workload_session Weak.t) option;
  wregistry_mutex : Mutex.t;
}

let workload_session_registry_create () =
  { wregistry_entry = None; wregistry_mutex = Mutex.create () }

let workload_process_registry = workload_session_registry_create ()

let workload_conflicting_error =
  {
    (other_error
       "a different workload identity configuration is already active in \
        this process")
    with
    ST.stage = Some "workload_identity";
    ST.reason = Some "conflicting_configuration";
  }

let workload_registry_session ~send ~registry session_config =
  let fingerprint = workload_fingerprint session_config in
  Mutex.lock registry.wregistry_mutex;
  let active =
    match registry.wregistry_entry with
    | Some (active_fingerprint, weak) -> (
        match Weak.get weak 0 with
        | Some session -> Some (active_fingerprint, session)
        | None -> None)
    | None -> None
  in
  let result =
    match active with
    | Some (active_fingerprint, session) ->
        if active_fingerprint = fingerprint then Ok session
        else Error workload_conflicting_error
    | None ->
        let session =
          {
            wsession_config = session_config;
            wsession_send = send;
            wsession_state = W.cache_create ();
            wsession_subject = ref None;
          }
        in
        let weak = Weak.create 1 in
        Weak.set weak 0 (Some session);
        registry.wregistry_entry <- Some (fingerprint, weak);
        Ok session
  in
  Mutex.unlock registry.wregistry_mutex;
  result

(* Typed workload errors ride the io_error stage/reason fields so
   classify_error can downcast exactly as upstream instead of
   guessing from the message text. *)
let workload_error_tag = function
  | W.Invalid_federation_rule_id -> "invalid_federation_rule_id"
  | W.Assertion_file_must_be_absolute -> "assertion_file_must_be_absolute"
  | W.Invalid_assertion -> "invalid_assertion"
  | W.Assertion_too_large -> "assertion_too_large"
  | W.Invalid_spiffe_endpoint -> "invalid_spiffe_endpoint"
  | W.Invalid_spiffe_audience -> "invalid_spiffe_audience"
  | W.Invalid_spiffe_id -> "invalid_spiffe_id"
  | W.Unsupported_spiffe_platform -> "unsupported_spiffe_platform"
  | W.Spiffe_unavailable -> "spiffe_unavailable"
  | W.Spiffe_rejected code -> "spiffe_rejected:" ^ code
  | W.Ambiguous_spiffe_identity -> "ambiguous_spiffe_identity"
  | W.Assertion_file { kind; _ } -> "assertion_file:" ^ kind
  | W.Http_client_configuration -> "http_client_configuration"
  | W.Invalid_token_url -> "invalid_token_url"
  | W.Exchange_unavailable -> "exchange_unavailable"
  | W.Exchange_tls_failure -> "exchange_tls_failure"
  | W.Exchange_rejected status -> Printf.sprintf "exchange_rejected:%d" status
  | W.Invalid_exchange_response -> "invalid_exchange_response"
  | W.Policy_denied _ -> "policy_denied"

let workload_io_error error =
  {
    (other_error (W.workload_error_to_string error)) with
    ST.stage = Some "workload_identity";
    ST.reason = Some (workload_error_tag error);
  }

let workload_error_of_tag tag =
  let prefix name =
    let n = String.length name in
    if String.length tag > n && String.sub tag 0 n = name then
      Some (String.sub tag n (String.length tag - n))
    else None
  in
  match tag with
  | "invalid_federation_rule_id" -> Some W.Invalid_federation_rule_id
  | "assertion_file_must_be_absolute" ->
      Some W.Assertion_file_must_be_absolute
  | "invalid_assertion" -> Some W.Invalid_assertion
  | "assertion_too_large" -> Some W.Assertion_too_large
  | "invalid_spiffe_endpoint" -> Some W.Invalid_spiffe_endpoint
  | "invalid_spiffe_audience" -> Some W.Invalid_spiffe_audience
  | "invalid_spiffe_id" -> Some W.Invalid_spiffe_id
  | "unsupported_spiffe_platform" -> Some W.Unsupported_spiffe_platform
  | "spiffe_unavailable" -> Some W.Spiffe_unavailable
  | "ambiguous_spiffe_identity" -> Some W.Ambiguous_spiffe_identity
  | "http_client_configuration" -> Some W.Http_client_configuration
  | "invalid_token_url" -> Some W.Invalid_token_url
  | "exchange_unavailable" -> Some W.Exchange_unavailable
  | "exchange_tls_failure" -> Some W.Exchange_tls_failure
  | "invalid_exchange_response" -> Some W.Invalid_exchange_response
  | "policy_denied" -> Some (W.Policy_denied "")
  | _ -> (
      match prefix "spiffe_rejected:" with
      | Some code -> Some (W.Spiffe_rejected code)
      | None -> (
          match prefix "assertion_file:" with
          | Some kind -> Some (W.Assertion_file { path = ""; kind })
          | None -> (
              match prefix "exchange_rejected:" with
              | Some status ->
                  Option.map
                    (fun status -> W.Exchange_rejected status)
                    (int_of_string_opt status)
              | None -> None)))

(* classify_error: policy denial first, then transient workload
   errors, everything else (including foreign errors) permanent. *)
let workload_classify_error (error : io_error) =
  let typed =
    if error.ST.stage = Some "workload_identity" then
      Option.bind error.ST.reason workload_error_of_tag
    else None
  in
  match typed with
  | Some (W.Policy_denied _) -> Refresh_policy error.ST.message
  | Some workload_error when W.workload_error_is_transient workload_error ->
      Refresh_transient error
  | _ -> permanent_external_auth_error error.ST.message

type workload_adapter = {
  wif_external_auth : external_auth;
  wif_session : workload_session;
}

let workload_adapter_of_session session =
  let config = session.wsession_config.ws_config in
  let token_url = session.wsession_config.ws_token_url in
  let send = session.wsession_send in
  let state = session.wsession_state in
  let subject = session.wsession_subject in
  let observed_version = ref 0 in
  let invalid () = Error (workload_io_error W.Invalid_exchange_response) in
  let validate (token : W.workload_token) previous_account_id =
    let account_id =
      match token.metadata with
      | W.Chatgpt_meta meta -> Some meta.chatgpt_account_id
      | W.Api_meta _ -> None
    in
    if previous_account_id <> None && previous_account_id <> account_id then
      invalid ()
    else
      let subject_key =
        match token.metadata with
        | W.Chatgpt_meta meta ->
            Printf.sprintf "chatgpt:%s:%s:%s" meta.chatgpt_account_id
              meta.chatgpt_account_user_id meta.user_id
        | W.Api_meta meta ->
            Printf.sprintf "api:%s:%s:%s" meta.api_organization_id
              meta.api_project_id meta.api_user_id
      in
      match !subject with
      | Some current when current <> subject_key -> invalid ()
      | _ -> (
          let auth =
            match token.metadata with
            | W.Api_meta meta ->
                if not (has_session_claim token.access_token) then invalid ()
                else
                  Ok
                    (Auth_api_key
                       {
                         api_key = token.access_token;
                         workload_identity =
                           Some
                             {
                               wi_user_id = meta.api_user_id;
                               wi_api_project_id = meta.api_project_id;
                             };
                       })
            | W.Chatgpt_meta meta -> (
                match
                  from_external_chatgpt_tokens
                    ~access_token:token.access_token
                    ~chatgpt_account_id:meta.chatgpt_account_id
                    ~chatgpt_plan_type:meta.chatgpt_plan_type
                with
                | Ok auth when get_chatgpt_user_id auth = Some meta.user_id ->
                    Ok auth
                | _ -> invalid ())
          in
          match auth with
          | Ok auth ->
              subject := Some subject_key;
              observed_version := token.version;
              Ok auth
          | Error e ->
              W.invalidate_if_current state
                ~observed_token_version:token.version;
              Error e)
  in
  {
    wif_session = session;
    wif_external_auth =
      {
        ext_resolve =
          (fun () ->
            match W.resolve ~send ~config ~token_url state with
            | Ok token -> (
                match validate token None with
                | Ok auth -> Ok auth
                | Error e ->
                    W.invalidate_if_current state
                      ~observed_token_version:token.version;
                    Error e)
            | Error e -> Error (workload_io_error e));
        ext_refresh =
          (fun ~previous_account_id ->
            match
              W.refresh ~send ~config ~token_url state
                ~observed_token_version:!observed_version
            with
            | Ok token -> (
                match validate token previous_account_id with
                | Ok auth -> Ok auth
                | Error e ->
                    W.invalidate_if_current state
                      ~observed_token_version:token.version;
                    Error e)
            | Error e -> Error (workload_io_error e));
        ext_classify = workload_classify_error;
      };
  }

let workload_adapter_from_registry ~send ~registry session_config =
  match workload_registry_session ~send ~registry session_config with
  | Ok session -> Ok (workload_adapter_of_session session)
  | Error e -> Error e

let workload_external_auth ~send ~config ~environment =
  let session_config =
    workload_session_config_create ~config ~environment
      ~token_url:(M.workload_token_url environment) ()
  in
  let session =
    {
      wsession_config = session_config;
      wsession_send = send;
      wsession_state = W.cache_create ();
      wsession_subject = ref None;
    }
  in
  (workload_adapter_of_session session).wif_external_auth

(* shared_from_auth_config: workload identity, when selected,
   is resolved before any explicit or stored credential and a
   partial configuration is an initialization error. *)
let shared_from_auth_config ~hydration ~send ?(getenv = Sys.getenv_opt) config
    ~enable_codex_api_key_env =
  let chatgpt_base_url =
    Option.value config.cfg_chatgpt_base_url
      ~default:"https://chatgpt.com/backend-api"
  in
  match workload_resolve_session_config ~getenv ~chatgpt_base_url with
  | Error e -> Error e
  | Ok None ->
      Ok (manager_new ~hydration ~send ~getenv config ~enable_codex_api_key_env)
  | Ok (Some session_config) -> (
      match
        workload_adapter_from_registry ~send
          ~registry:workload_process_registry session_config
      with
      | Error e -> Error e
      | Ok adapter ->
          let manager =
            manager_new ~hydration ~send ~getenv config
              ~enable_codex_api_key_env
          in
          let manager =
            { manager with mgr_workload_identity_selected = true }
          in
          (match
             with_initial_external_auth manager adapter.wif_external_auth
           with
          | Ok () -> Ok manager
          | Error e -> Error (other_error (refresh_error_to_string e))))

let shared_from_config ~hydration ~send ?(getenv = Sys.getenv_opt) source
    ~enable_codex_api_key_env =
  shared_from_auth_config ~hydration ~send ~getenv (auth_config_from source)
    ~enable_codex_api_key_env

(* ---------- UnauthorizedRecovery ---------- *)

type recovery_step =
  | Step_reload
  | Step_refresh_token
  | Step_external_refresh
  | Step_done

type unauthorized_recovery = {
  rec_manager : auth_manager;
  mutable rec_step : recovery_step;
  rec_expected_account_id : string option;
  rec_external_mode : bool;
}

let unauthorized_recovery_new manager =
  let external_mode = has_external_auth manager in
  {
    rec_manager = manager;
    rec_step = (if external_mode then Step_external_refresh else Step_reload);
    rec_expected_account_id =
      (match auth_cached manager with
      | Some auth -> get_account_id auth
      | None -> None);
    rec_external_mode = external_mode;
  }

let recovery_has_next recovery =
  let manager = recovery.rec_manager in
  if has_refreshable_external_auth manager then
    recovery.rec_step <> Step_done
  else if
    not
      (match auth_cached manager with
      | Some auth -> supports_unauthorized_recovery auth
      | None -> false)
  then false
  else if recovery.rec_external_mode && not (has_external_auth manager) then
    false
  else recovery.rec_step <> Step_done

let recovery_unavailable_reason recovery =
  let manager = recovery.rec_manager in
  if has_refreshable_external_auth manager then
    if recovery.rec_step = Step_done then "recovery_exhausted" else "ready"
  else if
    match auth_cached manager with
    | Some auth -> is_personal_access_token_auth auth
    | None -> false
  then "not_refreshable_auth"
  else if
    not
      (match auth_cached manager with
      | Some auth -> supports_unauthorized_recovery auth
      | None -> false)
  then "not_chatgpt_auth"
  else if recovery.rec_external_mode && not (has_external_auth manager) then
    "no_external_auth"
  else if recovery.rec_step = Step_done then "recovery_exhausted"
  else "ready"

let recovery_mode_name recovery =
  if recovery.rec_external_mode then "external" else "managed"

let recovery_step_name recovery =
  match recovery.rec_step with
  | Step_reload -> "reload"
  | Step_refresh_token -> "refresh_token"
  | Step_external_refresh -> "external_refresh"
  | Step_done -> "done"

let recovery_next recovery =
  if not (recovery_has_next recovery) then
    Error
      (Refresh_permanent
         { A.reason = A.Other; message = "No more recovery steps available." })
  else
    match recovery.rec_step with
    | Step_reload -> (
        match
          reload_if_account_id_matches recovery.rec_manager
            recovery.rec_expected_account_id
        with
        | Error e -> Error (Refresh_transient e)
        | Ok Reloaded_changed ->
            recovery.rec_step <- Step_refresh_token;
            Ok (Some true)
        | Ok Reloaded_no_change ->
            recovery.rec_step <- Step_refresh_token;
            Ok (Some false)
        | Ok Reload_skipped ->
            recovery.rec_step <- Step_done;
            Error
              (Refresh_permanent
                 {
                   A.reason = A.Other;
                   message =
                     "Your access token could not be refreshed because you \
                      have since logged out or signed in to another account. \
                      Please sign in again.";
                 }))
    | Step_refresh_token | Step_external_refresh -> (
        match
          refresh_token_from_authority_with_reason recovery.rec_manager
            A.Refresh_unauthorized_recovery
        with
        | Error e -> Error e
        | Ok () ->
            recovery.rec_step <- Step_done;
            Ok (Some true))
    | Step_done -> Ok None

let registry =
  [
    "unavailable_reason";
    "mode_name";
    "step_name";
    "next";
    "auth_cached";
    "refresh_failure_for_auth";
    "is_chatgpt_refresh_unsettled";
    "needs_proactive_refresh";
    "auth";
    "account_oauth_grant";
    "account_login_is_current";
    "reload";
    "restrict_auth_modes";
    "reload_with_cached_auth";
    "set_external_auth";
    "clear_external_auth";
    "set_forced_chatgpt_workspace_id";
    "refresh_token";
    "refresh_token_if_unchanged";
    "refresh_token_from_authority";
    "logout_manager";
    "logout_with_inactive_accounts";
    "same_owner";
    "same_login";
    "same_source";
    "has_session_claim";
    "revoke_auth_tokens";
    "collect_logout_grant";
  ]

let registry_count = List.length registry
