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
  mgr_owns_network_policy : bool;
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
    mgr_owns_network_policy = owns_network_policy;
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
  let changed = set_cached_auth_locked manager new_auth in
  Mutex.unlock manager.mgr_mutex;
  changed

let publish_reloaded_auth manager generation auth =
  Mutex.lock manager.mgr_mutex;
  let result =
    if !(manager.mgr_change_state).generation <> generation then None
    else
      let changed_for_refresh =
        not (auths_equal_for_refresh manager.mgr_inner.cached auth)
      in
      let changed = set_cached_auth_locked manager auth in
      Some (changed, changed_for_refresh)
  in
  Mutex.unlock manager.mgr_mutex;
  result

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

let refresh_token_from_authority_with_reason manager reason =
  Mutex.lock manager.mgr_refresh_mutex;
  let result = refresh_token_from_authority_impl manager reason in
  Mutex.unlock manager.mgr_refresh_mutex;
  result

let refresh_token_from_authority manager =
  refresh_token_from_authority_with_reason manager A.Refresh_forced

let refresh_token_with_reason manager reason expected_auth =
  Mutex.lock manager.mgr_refresh_mutex;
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
  Mutex.unlock manager.mgr_refresh_mutex;
  result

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
      revoke_removed_grants ~send:manager.mgr_send !grants;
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
      revoke_removed_grants ~send:manager.mgr_send !grants;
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
         M.agent_identity_authapi_base_url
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
