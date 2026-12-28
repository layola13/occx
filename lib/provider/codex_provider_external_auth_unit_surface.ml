(* Provider unit-test surface, round twenty-one external-auth
   registry (20 cases pinned from login/src/auth/auth_tests.rs:
   refresh-failure snapshot scoping, provider credentials under
   the primary network policy, command-backed external bearer
   caching/failure/recovery, initial external auth policy
   preservation, permanent/transient reload failure retention,
   workspace-policy change and disallowed-credential rejection,
   failed storage reload identity preservation, external auth
   replacement/classification/header installation, header-auth
   workspace policy on install and refresh, and workload
   identity immutability).
   Lion four-class split: pure semantic 3 (refresh-failure
   scoping, recovery without an external provider, header
   workspace policy rows), mock IO 17 (scripted provider auth
   commands in the wiremock/script role, in-memory external
   providers, temp homes, injected network-policy controller),
   blocked 0, implementation detail 0.
   Negative rows are permanent: a disallowed workspace never
   installs or replaces cached header credentials, a transient
   failure never resurrects disallowed credentials, a failed
   storage reload never publishes a logout, provider command
   stderr never reaches the error, and workload identity auth
   cannot be replaced, cleared, or logged out.  Synthetic
   values only. *)

module A = Codex_auth
module M = Codex_auth_modes
module MG = Codex_provider_auth_manager_execution_semantics
module MS = Codex_provider_auth_manager_state_execution_semantics
module ST = Codex_provider_auth_storage_execution_semantics
module H = Codex_http_client
module PI = Codex_provider_info
module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let registry_count = 20
let blocked_count = 0

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let starts_with haystack prefix =
  String.length haystack >= String.length prefix
  && String.sub haystack 0 (String.length prefix) = prefix

let allowed_workspace = "123e4567-e89b-42d3-a456-426614174000"
let second_workspace = "123e4567-e89b-42d3-a456-426614174001"
let disallowed_workspace = "123e4567-e89b-42d3-a456-426614174002"

let fresh_home () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-external-auth-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let empty_env _ = None

let send_never (req : T.http_request) =
  Error ("unexpected request " ^ req.T.meth ^ " " ^ req.T.url)

let hydration () = MG.default_hydration ~send:send_never ~getenv:empty_env ()

let manager_of auth =
  MS.manager_from_auth_for_testing ~hydration:(hydration ()) ~send:send_never
    auth

let manager_optional auth =
  MS.manager_from_optional_auth_for_testing ~hydration:(hydration ())
    ~send:send_never auth

let api_key_of_auth auth = Option.bind auth MG.api_key_of
let cached_api_key manager = api_key_of_auth (MS.auth_cached manager)
let auth_api_key manager = api_key_of_auth (MS.manager_auth manager)

let auth_equal_opt a b = MG.auths_equal a b

(* ---------- external provider fixtures ---------- *)

let classify_transient e = MG.Refresh_transient e

let static_provider auth : MS.external_auth =
  {
    ext_resolve = (fun () -> Ok auth);
    ext_refresh = (fun ~previous_account_id:_ -> Ok auth);
    ext_classify = classify_transient;
  }

let refreshing_provider initial refreshed : MS.external_auth =
  {
    ext_resolve = (fun () -> Ok initial);
    ext_refresh = (fun ~previous_account_id:_ -> Ok refreshed);
    ext_classify = classify_transient;
  }

(* First resolve succeeds; later resolves and refreshes fail
   with a permanent classification. *)
let failing_provider auth =
  let resolve_count = ref 0 in
  let provider : MS.external_auth =
    {
      ext_resolve =
        (fun () ->
          incr resolve_count;
          if !resolve_count = 1 then Ok auth
          else Error (MG.other_error "external auth failed"));
      ext_refresh =
        (fun ~previous_account_id:_ ->
          Error (MG.other_error "external auth failed"));
      ext_classify =
        (fun e ->
          MG.Refresh_permanent
            { A.reason = A.Other; message = e.ST.message });
    }
  in
  (provider, resolve_count)

(* Resolve sequence: initial, transient timeout, recovered. *)
let recovering_provider initial recovered : MS.external_auth =
  let resolve_count = ref 0 in
  let resolve () =
    incr resolve_count;
    match !resolve_count with
    | 1 -> Ok initial
    | 2 ->
        Error
          {
            (MG.other_error "external credential exchange timed out") with
            ST.kind = "TimedOut";
          }
    | _ -> Ok recovered
  in
  {
    ext_resolve = resolve;
    ext_refresh = (fun ~previous_account_id:_ -> resolve ());
    ext_classify = classify_transient;
  }

let header_auth account_id =
  let headers = [ ("authorization", "Bearer header-token") ] in
  let headers =
    match account_id with
    | Some account -> headers @ [ ("chatgpt-account-id", account) ]
    | None -> headers
  in
  MG.Auth_headers headers

(* ---------- provider auth command fixture ---------- *)

type script_fixture = { script_dir : string; script_command : string }

let script_of_tokens tokens =
  let dir = fresh_home () in
  write_file (Filename.concat dir "tokens.txt")
    (String.concat "\n" tokens ^ "\n");
  let script = Filename.concat dir "print-token.sh" in
  write_file script
    "#!/bin/sh\n\
     if [ -f fail-once ]; then\n\
     \  rm fail-once\n\
     \  exit 1\n\
     fi\n\
     first_line=$(sed -n '1p' tokens.txt)\n\
     printf '%s\\n' \"$first_line\"\n\
     tail -n +2 tokens.txt > tokens.next\n\
     mv tokens.next tokens.txt\n";
  Unix.chmod script 0o755;
  { script_dir = dir; script_command = "./print-token.sh" }

let failing_script () =
  let dir = fresh_home () in
  let script = Filename.concat dir "print-token.sh" in
  write_file script
    "#!/bin/sh\necho secret-from-stderr >&2\nexit 1\n";
  Unix.chmod script 0o755;
  { script_dir = dir; script_command = "./print-token.sh" }

let script_config ?refresh_interval_ms fixture : PI.model_provider_auth_info =
  {
    auth_command = fixture.script_command;
    auth_args = [];
    auth_timeout_ms = None;
    auth_refresh_interval_ms = refresh_interval_ms;
    auth_cwd = Some fixture.script_dir;
  }

let bearer_manager config =
  MS.manager_external_bearer ~hydration:(hydration ()) ~send:send_never
    ~config ~env:[] ~codex_home:(fresh_home ())

(* ---------- stored ChatGPT fixture ---------- *)

let fake_jwt ~plan_type ~account_id ~user_id =
  let payload =
    J.to_string
      (J.obj
         [
           ("email", J.str "user@example.com");
           ( "https://api.openai.com/auth",
             J.obj
               [
                 ("chatgpt_user_id", J.str user_id);
                 ("user_id", J.str user_id);
                 ("chatgpt_plan_type", J.str plan_type);
                 ("chatgpt_account_id", J.str account_id);
               ] );
         ])
  in
  U.base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode payload ^ "." ^ U.base64url_encode "sig"

(* ---------- probes ---------- *)

let probe_refresh_failure_scoped () =
  let home = fresh_home () in
  let jwt =
    fake_jwt ~plan_type:"pro" ~account_id:allowed_workspace
      ~user_id:"user-12345"
  in
  let doc =
    J.obj
      [
        ("OPENAI_API_KEY", J.null);
        ( "tokens",
          J.obj
            [
              ("id_token", J.str jwt);
              ("access_token", J.str "test-access-token");
              ("refresh_token", J.str "test-refresh-token");
              ("account_id", J.str allowed_workspace);
            ] );
        ("last_refresh", J.str (U.rfc3339_of_epoch (Unix.gettimeofday ())));
      ]
  in
  write_file (Filename.concat home "auth.json") (J.to_string doc);
  let hydration = hydration () in
  match
    MG.load_auth ~hydration ~getenv:empty_env ~codex_home:home
      ~enable_codex_api_key_env:false ~store_mode:M.File
      ~allowed_login_methods:None ~forced_workspace_id:None
      ~chatgpt_base_url:None ~keyring_kind:M.Direct
      ~agent_identity_authapi_base_url:None ~cached_auth:None
      ~allowed_auth_modes:None ()
  with
  | Ok (Some auth) -> (
      match MG.get_current_auth_json auth with
      | Some json -> (
          match json.A.tokens with
          | Some tokens ->
              let updated_json =
                {
                  json with
                  A.tokens =
                    Some
                      {
                        tokens with
                        A.access_token = "updated-access-token";
                        refresh_token = "updated-refresh-token";
                      };
                }
              in
              (match
                 MG.from_auth_dot_json ~hydration ~codex_home:home
                   ~auth_dot_json:updated_json ~store_mode:M.File
                   ~chatgpt_base_url:None ~keyring_kind:M.Direct
                   ~agent_identity_authapi_base_url:None ~cached_auth:None
               with
              | Ok updated_auth ->
                  let manager = manager_of auth in
                  let error : A.refresh_failed =
                    {
                      reason = A.Exhausted;
                      message = "refresh token already used";
                    }
                  in
                  MS.record_permanent_failure_if_unchanged manager auth error;
                  MS.refresh_failure_for_auth manager auth = Some error
                  && MS.refresh_failure_for_auth manager updated_auth = None
              | Error _ -> false)
          | None -> false)
      | None -> false)
  | _ -> false

let restricted_policy controller =
  let policy = H.controller_policy controller in
  let published =
    H.controller_publish controller (H.network_policy_revision policy)
      (H.Restricted { allowed_hosts = [ "allowed.example" ] })
  in
  (policy, published)

let probe_provider_credentials_network_policy () =
  let fixture = script_of_tokens [ "provider-key"; "rotated-provider-key" ] in
  let controller = H.network_policy_controller_create () in
  let policy, published = restricted_policy controller in
  let primary = manager_of (MG.from_api_key "login-key") in
  MS.set_application_network_policy primary policy;
  let provider =
    MS.manager_external_bearer_with_runtime ~hydration:(hydration ())
      ~send:send_never ~config:(script_config fixture) ~env:[]
      (MS.manager_runtime_config primary)
  in
  let transport_policy = MS.http_client_factory_policy provider in
  match H.network_policy_acquire transport_policy "https://allowed.example/" with
  | Error _ -> false
  | Ok permit ->
      let first_ok = auth_api_key provider = Some "provider-key" in
      let permit_ok = H.network_permit_check permit = Ok () in
      let first_owner = MS.auth_owner provider in
      let refreshed =
        match MS.refresh_token provider with Ok () -> true | Error _ -> false
      in
      let rotated = cached_api_key provider = Some "rotated-provider-key" in
      let owner_stale = not (MS.auth_owner_is_current first_owner) in
      let permit_still_ok = H.network_permit_check permit = Ok () in
      let allowed_still =
        match
          H.network_policy_acquire transport_policy "https://allowed.example/"
        with
        | Ok _ -> true
        | Error _ -> false
      in
      let blocked_denied =
        match
          H.network_policy_acquire transport_policy "https://blocked.example/"
        with
        | Error _ -> true
        | Ok _ -> false
      in
      ignore (MS.set_cached_auth primary (Some (MG.from_api_key "another-login-key")));
      let permit_revoked =
        match H.network_permit_check permit with Error _ -> true | Ok () -> false
      in
      let allowed_revoked =
        match
          H.network_policy_acquire transport_policy "https://allowed.example/"
        with
        | Error _ -> true
        | Ok _ -> false
      in
      published && first_ok && permit_ok && refreshed && rotated && owner_stale
      && permit_still_ok && allowed_still && blocked_denied && permit_revoked
      && allowed_revoked

let probe_external_bearer_cached () =
  let fixture = script_of_tokens [ "provider-token"; "next-token" ] in
  let manager = bearer_manager (script_config fixture) in
  auth_api_key manager = Some "provider-token"
  && auth_api_key manager = Some "provider-token"
  && MS.manager_auth_mode manager = Some A.Api_key
  && MS.manager_api_auth_mode manager = Some A.Api_key

let probe_external_bearer_zero_interval () =
  let fixture = script_of_tokens [ "provider-token"; "next-token" ] in
  let manager =
    bearer_manager (script_config ~refresh_interval_ms:0L fixture)
  in
  auth_api_key manager = Some "provider-token"
  && auth_api_key manager = Some "provider-token"

let probe_external_bearer_command_fails () =
  let fixture = failing_script () in
  let manager = bearer_manager (script_config fixture) in
  let auth_none = MS.manager_auth manager = None in
  match MS.refresh_token manager with
  | Ok () -> false
  | Error error ->
      let message = MG.refresh_error_to_string error in
      auth_none
      && starts_with message
           (Printf.sprintf "provider auth command `%s` exited with status "
              fixture.script_command)
      && not (contains message "secret-from-stderr")

let probe_recovery_retries_provider_command () =
  let fixture = script_of_tokens [ "provider-token" ] in
  write_file (Filename.concat fixture.script_dir "fail-once") "";
  let manager = bearer_manager (script_config fixture) in
  let recovery = MS.unauthorized_recovery_new manager in
  let initial_none =
    MS.manager_auth manager = None && MS.auth_cached manager = None
  in
  let ready =
    MS.recovery_has_next recovery
    && MS.recovery_unavailable_reason recovery = "ready"
  in
  match MS.recovery_next recovery with
  | Ok (Some true) ->
      initial_none && ready
      && auth_equal_opt (MS.auth_cached manager)
           (Some (MG.from_api_key "provider-token"))
      && not (MS.recovery_has_next recovery)
      && MS.recovery_unavailable_reason recovery = "recovery_exhausted"
      && (match MS.recovery_next recovery with
         | Error _ -> true
         | Ok _ -> false)
  | _ -> false

let probe_recovery_without_external () =
  List.for_all
    (fun auth ->
      let manager = manager_optional auth in
      let recovery = MS.unauthorized_recovery_new manager in
      (not (MS.recovery_has_next recovery))
      && MS.recovery_unavailable_reason recovery = "not_chatgpt_auth")
    [ None; Some (MG.from_api_key "static-token") ]

let probe_recovery_uses_external_refresh () =
  let fixture =
    script_of_tokens [ "provider-token"; "refreshed-provider-token" ]
  in
  let manager =
    bearer_manager (script_config ~refresh_interval_ms:0L fixture)
  in
  let recovery = MS.unauthorized_recovery_new manager in
  let initial = auth_api_key manager in
  let shape =
    MS.recovery_has_next recovery
    && MS.recovery_mode_name recovery = "external"
    && MS.recovery_step_name recovery = "external_refresh"
  in
  match MS.recovery_next recovery with
  | Ok (Some true) ->
      shape && initial = Some "provider-token"
      && auth_api_key manager = Some "refreshed-provider-token"
  | _ -> false

let probe_initial_external_preserves_policy () =
  let home = fresh_home () in
  let controller = H.network_policy_controller_create () in
  let policy, published = restricted_policy controller in
  match H.network_policy_acquire policy "https://allowed.example/" with
  | Error _ -> false
  | Ok permit ->
      let config =
        {
          (MG.auth_config_default home) with
          MG.cfg_store_mode = M.Ephemeral;
        }
      in
      let manager =
        MS.manager_new ~hydration:(hydration ()) ~send:send_never
          ~getenv:empty_env config ~enable_codex_api_key_env:false
      in
      MS.set_application_network_policy manager policy;
      let installed =
        match
          MS.with_initial_external_auth manager
            (refreshing_provider (MG.from_api_key "initial-owner")
               (MG.from_api_key "another-owner"))
        with
        | Ok () -> true
        | Error _ -> false
      in
      let initial_ok =
        cached_api_key manager = Some "initial-owner"
        && H.network_permit_check permit = Ok ()
        && (match
              H.network_policy_acquire policy "https://allowed.example/"
            with
           | Ok _ -> true
           | Error _ -> false)
        && (match
              H.network_policy_acquire policy "https://blocked.example/"
            with
           | Error _ -> true
           | Ok _ -> false)
      in
      let refreshed =
        match MS.refresh_token manager with Ok () -> true | Error _ -> false
      in
      published && installed && initial_ok && refreshed
      && cached_api_key manager = Some "another-owner"
      && (match H.network_permit_check permit with
         | Error _ -> true
         | Ok () -> false)
      && (match H.network_policy_acquire policy "https://allowed.example/" with
         | Error _ -> true
         | Ok _ -> false)

let probe_keeps_cached_after_permanent_failure () =
  let manager = manager_of (MG.from_api_key "seed") in
  let auth = MG.from_api_key "configured-token" in
  let provider, resolve_count = failing_provider auth in
  let installed =
    match MS.set_external_auth manager provider with
    | Ok () -> true
    | Error _ -> false
  in
  let after_install = !resolve_count = 1 in
  let first = auth_equal_opt (MS.manager_auth manager) (Some auth) in
  let after_first = !resolve_count = 2 in
  let failure_recorded =
    match MS.refresh_failure_for_auth manager auth with
    | Some error -> error.A.message = "external auth failed"
    | None -> false
  in
  let second = auth_equal_opt (MS.manager_auth manager) (Some auth) in
  installed && after_install && first && after_first && failure_recorded
  && second && !resolve_count = 2

let probe_keeps_identity_through_transient () =
  let manager = manager_optional None in
  let initial = MG.from_api_key "initial-token" in
  let recovered = MG.from_api_key "recovered-token" in
  let installed =
    match
      MS.set_external_auth manager (recovering_provider initial recovered)
    with
    | Ok () -> true
    | Error _ -> false
  in
  let initial_state = MS.auth_change_state manager in
  let initial_revision = MS.auth_change_revision manager in
  let retained = auth_api_key manager = Some "initial-token" in
  let unchanged =
    MS.auth_change_state manager = initial_state
    && MS.auth_change_revision manager = initial_revision
    && MS.refresh_failure_for_auth manager initial = None
  in
  let recovered_ok = auth_api_key manager = Some "recovered-token" in
  let cached_ok = cached_api_key manager = Some "recovered-token" in
  let advanced =
    (MS.auth_change_state manager).ST.generation > initial_state.ST.generation
    && MS.auth_change_revision manager > initial_revision
  in
  installed && retained && unchanged && recovered_ok && cached_ok && advanced

let probe_workspace_policy_change_rejects_pending () =
  let manager = manager_optional None in
  MS.set_forced_chatgpt_workspace_id manager (Some [ allowed_workspace ]);
  let installed =
    match
      MS.set_external_auth manager
        (recovering_provider (header_auth (Some allowed_workspace))
           (header_auth (Some second_workspace)))
    with
    | Ok () -> true
    | Error _ -> false
  in
  let generation = (MS.auth_change_state manager).ST.generation in
  match MS.manager_load_auth manager None with
  | Error _ -> false
  | Ok fallback ->
      let fallback_ok =
        Option.bind fallback MG.get_account_id = Some allowed_workspace
      in
      MS.set_forced_chatgpt_workspace_id manager (Some [ second_workspace ]);
      let rejected = MS.publish_reloaded_auth manager generation fallback = None in
      let recovered =
        Option.bind (MS.manager_auth manager) MG.get_account_id
        = Some second_workspace
      in
      installed && fallback_ok && rejected && recovered

let probe_no_reuse_disallowed_after_transient () =
  let manager = manager_optional None in
  MS.set_forced_chatgpt_workspace_id manager (Some [ allowed_workspace ]);
  let recovered = header_auth (Some second_workspace) in
  let installed =
    match
      MS.set_external_auth manager
        (recovering_provider (header_auth (Some allowed_workspace)) recovered)
    with
    | Ok () -> true
    | Error _ -> false
  in
  MS.set_forced_chatgpt_workspace_id manager (Some [ second_workspace ]);
  installed && MS.manager_auth manager = None
  && MS.auth_cached manager = None
  && auth_equal_opt (MS.manager_auth manager) (Some recovered)

let probe_failed_storage_reload_preserves_identity () =
  let home = fresh_home () in
  let auth = MG.from_api_key "stored-key" in
  let manager =
    MS.manager_from_auth_for_testing_with_home ~hydration:(hydration ())
      ~send:send_never auth ~codex_home:home
  in
  match MS.auth_change_state_for manager auth with
  | None -> false
  | Some initial ->
      Unix.mkdir (Filename.concat home "auth.json") 0o700;
      let reload_error =
        match MS.reload_with_cached_auth manager with
        | Error _ -> true
        | Ok _ -> false
      in
      reload_error && not (MS.reload manager)
      && auth_equal_opt (MS.auth_cached manager) (Some auth)
      && MS.auth_change_state_for manager auth = Some initial

let probe_replacing_external_clears_failure () =
  let manager = manager_of (MG.from_api_key "seed") in
  let auth = MG.from_api_key "external-token" in
  let provider, _count = failing_provider auth in
  let installed =
    match MS.set_external_auth manager provider with
    | Ok () -> true
    | Error _ -> false
  in
  let retained = auth_equal_opt (MS.manager_auth manager) (Some auth) in
  let failure = MS.refresh_failure_for_auth manager auth <> None in
  let replaced =
    match MS.set_external_auth manager (static_provider auth) with
    | Ok () -> true
    | Error _ -> false
  in
  let refreshed =
    match MS.refresh_token_from_authority manager with
    | Ok () -> true
    | Error _ -> false
  in
  installed && retained && failure && replaced && refreshed
  && auth_equal_opt (MS.auth_cached manager) (Some auth)

let probe_runtime_classification () =
  let manager = manager_of (MG.from_api_key "seed") in
  let provider, _count = failing_provider (MG.from_api_key "runtime-token") in
  let installed =
    match MS.set_external_auth manager provider with
    | Ok () -> true
    | Error _ -> false
  in
  installed
  &&
  match MS.refresh_token_from_authority manager with
  | Error (MG.Refresh_permanent _) -> true
  | _ -> false

let probe_external_provider_installs_headers () =
  let auth =
    MG.Auth_headers
      [ ("authorization", "Bearer header-token"); ("x-external-auth", "enabled") ]
  in
  let home = fresh_home () in
  let logged_in =
    match
      MG.login_with_api_key ~codex_home:home ~api_key:"stored-key"
        ~store_mode:M.Ephemeral
        ~keyring_kind:M.default_auth_keyring_backend_kind
    with
    | Ok () -> true
    | Error _ -> false
  in
  let config =
    { (MG.auth_config_default home) with MG.cfg_store_mode = M.Ephemeral }
  in
  let manager =
    MS.manager_new ~hydration:(hydration ()) ~send:send_never
      ~getenv:empty_env config ~enable_codex_api_key_env:false
  in
  let installed =
    match MS.set_external_auth manager (static_provider auth) with
    | Ok () -> true
    | Error _ -> false
  in
  ST.policy_set_enabled (MS.manager_saved_account_policy manager) true;
  let single_login_only =
    (not (MS.supports_saved_accounts manager))
    &&
    match MS.saved_accounts manager with Error _ -> true | Ok _ -> false
  in
  let reload_no_change =
    match MS.reload_with_cached_auth manager with
    | Ok false -> true
    | _ -> false
  in
  logged_in && installed && single_login_only && reload_no_change
  && auth_equal_opt (MS.auth_cached manager) (Some auth)
  && (match MS.auth_cached manager with
     | Some cached ->
         MG.auth_uses_codex_backend cached && not (MG.is_chatgpt_auth cached)
     | None -> false)

let probe_header_obeys_workspace_policy () =
  List.for_all
    (fun (account_id, should_succeed) ->
      let auth = header_auth account_id in
      let manager = manager_optional None in
      MS.set_forced_chatgpt_workspace_id manager (Some [ allowed_workspace ]);
      let result = MS.set_external_auth manager (static_provider auth) in
      let succeeded =
        match result with Ok () -> true | Error _ -> false
      in
      let expected = if should_succeed then Some auth else None in
      succeeded = should_succeed
      && auth_equal_opt (MS.auth_cached manager) expected)
    [
      (Some allowed_workspace, true);
      (Some disallowed_workspace, false);
      (None, false);
    ]

let probe_header_rejects_disallowed_on_refresh () =
  let allowed_auth = header_auth (Some allowed_workspace) in
  let manager = manager_optional None in
  MS.set_forced_chatgpt_workspace_id manager (Some [ allowed_workspace ]);
  let installed =
    match
      MS.set_external_auth manager
        (refreshing_provider allowed_auth
           (header_auth (Some disallowed_workspace)))
    with
    | Ok () -> true
    | Error _ -> false
  in
  let rejected =
    match MS.refresh_token_from_authority manager with
    | Error _ -> true
    | Ok () -> false
  in
  installed && rejected
  && auth_equal_opt (MS.auth_cached manager) (Some allowed_auth)

let probe_workload_identity_immutable () =
  let home = fresh_home () in
  let manager =
    MS.manager_from_auth_for_testing_with_home ~hydration:(hydration ())
      ~send:send_never (MG.from_api_key "seed") ~codex_home:home
    |> MS.with_workload_identity_selected
  in
  let access_token =
    fake_jwt ~plan_type:"enterprise" ~account_id:"workspace-one"
      ~user_id:"user-12345"
  in
  match
    MG.from_external_chatgpt_tokens ~access_token
      ~chatgpt_account_id:"workspace-one"
      ~chatgpt_plan_type:(Some "enterprise")
  with
  | Error _ -> false
  | Ok auth ->
      let installed =
        match MS.install_external_auth manager (static_provider auth) with
        | Ok () -> true
        | Error _ -> false
      in
      MS.clear_external_auth manager;
      let retained =
        MS.has_external_auth manager
        && auth_equal_opt (MS.manager_auth manager) (Some auth)
      in
      let replace_rejected =
        match MS.set_external_auth manager (static_provider auth) with
        | Error (MG.Refresh_permanent _) -> true
        | _ -> false
      in
      let logout_rejected =
        match MS.manager_logout manager with
        | Error e -> e.ST.kind = "PermissionDenied"
        | Ok _ -> false
      in
      let ephemeral_storage =
        ST.create_auth_storage ~codex_home:home ~mode:M.Ephemeral
          ~kind:M.default_auth_keyring_backend_kind
      in
      let ephemeral_present =
        match ST.committed_load ephemeral_storage with
        | Ok (Some _) -> true
        | _ -> false
      in
      installed && retained && replace_rejected && logout_rejected
      && MS.has_external_auth manager
      && auth_equal_opt (MS.auth_cached manager) (Some auth)
      && not (Sys.file_exists (Filename.concat home "auth.json"))
      && ephemeral_present

let probes =
  [
    ("refresh_failure_is_scoped_to_the_matching_auth_snapshot", safe probe_refresh_failure_scoped);
    ("provider_credentials_follow_the_primary_network_policy", safe probe_provider_credentials_network_policy);
    ("external_bearer_only_auth_manager_uses_cached_provider_token", safe probe_external_bearer_cached);
    ("external_bearer_only_auth_manager_disables_auto_refresh_when_interval_is_zero", safe probe_external_bearer_zero_interval);
    ("external_bearer_only_auth_manager_returns_none_when_command_fails", safe probe_external_bearer_command_fails);
    ("unauthorized_recovery_retries_provider_command_after_initial_failure", safe probe_recovery_retries_provider_command);
    ("unauthorized_recovery_without_an_external_provider_still_requires_refreshable_auth", safe probe_recovery_without_external);
    ("unauthorized_recovery_uses_external_refresh_for_bearer_manager", safe probe_recovery_uses_external_refresh);
    ("initial_external_auth_preserves_policy_until_owner_changes", safe probe_initial_external_preserves_policy);
    ("external_auth_keeps_cached_credentials_after_permanent_reload_failure", safe probe_keeps_cached_after_permanent_failure);
    ("external_auth_keeps_its_identity_through_a_transient_reload_failure", safe probe_keeps_identity_through_transient);
    ("workspace_policy_change_rejects_pending_transient_auth_fallback", safe probe_workspace_policy_change_rejects_pending);
    ("external_auth_does_not_reuse_disallowed_credentials_after_a_transient_failure", safe probe_no_reuse_disallowed_after_transient);
    ("failed_storage_reload_preserves_cached_identity", safe probe_failed_storage_reload_preserves_identity);
    ("replacing_external_auth_clears_permanent_failure", safe probe_replacing_external_clears_failure);
    ("runtime_external_auth_uses_provider_error_classification", safe probe_runtime_classification);
    ("external_auth_provider_can_install_headers", safe probe_external_provider_installs_headers);
    ("external_header_auth_obeys_workspace_policy", safe probe_header_obeys_workspace_policy);
    ("external_header_auth_rejects_a_disallowed_workspace_on_refresh", safe probe_header_rejects_disallowed_on_refresh);
    ("workload_identity_auth_is_immutable_and_process_local", safe probe_workload_identity_immutable);
  ]

let extra_probes =
  [
    ( "extra_disallowed_header_never_installs",
      safe (fun () ->
          let manager = manager_optional None in
          MS.set_forced_chatgpt_workspace_id manager
            (Some [ allowed_workspace ]);
          (match
             MS.set_external_auth manager
               (static_provider (header_auth (Some disallowed_workspace)))
           with
          | Error _ -> true
          | Ok () -> false)
          && MS.auth_cached manager = None
          && not (MS.has_external_auth manager)) );
    ( "extra_auxiliary_manager_never_invalidates_policy",
      safe (fun () ->
          let controller = H.network_policy_controller_create () in
          let policy, published = restricted_policy controller in
          let primary = manager_of (MG.from_api_key "login-key") in
          MS.set_application_network_policy primary policy;
          let auxiliary =
            MS.manager_external_bearer_with_runtime ~hydration:(hydration ())
              ~send:send_never
              ~config:
                (script_config (script_of_tokens [ "aux-key"; "aux-key-2" ]))
              ~env:[] (MS.manager_runtime_config primary)
          in
          let _ = auth_api_key auxiliary in
          let _ = MS.refresh_token auxiliary in
          published
          &&
          match
            H.network_policy_acquire policy "https://allowed.example/"
          with
          | Ok permit -> H.network_permit_check permit = Ok ()
          | Error _ -> false) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
