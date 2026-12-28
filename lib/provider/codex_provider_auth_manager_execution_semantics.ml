(* Completeness deepening round 26 (2026-12-25): auth manager
   execution本体, semantic 1:1 at baseline 52baeae.  Companion
   to Codex_provider_auth_storage_execution_semantics.
   Transcribes the executing layer round 9 left as decision
   plans over supplied state: login/src/auth/manager.rs
   CodexAuth本体 (from_auth_dot_json ladder, getters,
   partial-eq, dummy/external/api-key constructors),
   AuthConfig + config/src/auth_policy.rs ManagedAuthPolicy,
   the load_auth source ladder (CODEX_API_KEY env, ephemeral
   external tokens, CODEX_ACCESS_TOKEN PAT/agent-identity,
   persistent store) with allowed-mode/login-method/workspace
   gates, enforce_login_restrictions with forced logout,
   login_with_api_key/access_token/chatgpt_auth_tokens,
   save_auth/load_auth_dot_json/logout(+revoke) over the real
   committed storage, token refresh (endpoint/provenance
   derivation, request classification, persist_rotation through
   rotate_grant, proactive expiry/scheduled reasons), the
   AuthManager cache本体 (generation/owner/source/login
   revisions, publish/set_cached ladders, reload /
   reload_with_cached_auth / reload_if_account_id_matches,
   restrict_auth_modes, external-auth install/clear/validate/
   commit, refresh_token guarded-reload ladder, permanent
   failure scoping, unsettled-refresh tracking, logout
   ladders, account grant/login currency, agent-identity
   bootstrap cooldown), UnauthorizedRecovery state machine,
   change_state.rs same_owner/same_login and source.rs
   same_source, and revoke.rs endpoint derivation + send.
   HTTP sends ride the registered sqrequest seam with the send
   injectable where upstream injects the HttpClient (refresh,
   revoke, PAT hydration); agent-identity registration/JWKS
   verification is Codex_agent_identity's behind an injectable
   verifier.  Credential values never appear in errors or
   diagnostics.  Overlap registered only: refresh exchange
   shaping from Codex_login_flow, PAT hydration and bearer
   command from Codex_auth_modes, storage本体 from the
   companion module; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module M = Codex_auth_modes
module ST = Codex_provider_auth_storage_execution_semantics
module LF = Codex_login_flow
module T = Codex_transport

type io_error = ST.io_error

let other_error = ST.other_error
let ( let* ) = ST.( let* )

(* send seam: sqrequest by default, injectable in tests *)
type send_fn = T.http_request -> (T.http_response, string) result

let default_send : send_fn = fun req -> T.Sqrequest_transport.send req

(* ---------- CodexAuth本体 ---------- *)

type workload_identity_metadata = {
  wi_user_id : string;
  wi_api_project_id : string;
}

type chatgpt_state = { state_auth : A.auth_dot_json option ref }

type agent_identity_auth = {
  ai_record : M.agent_identity_record;
  ai_authapi_base_url : string;
}

type codex_auth =
  | Auth_api_key of {
      api_key : string;
      workload_identity : workload_identity_metadata option;
    }
  | Auth_chatgpt of {
      chatgpt_state : chatgpt_state;
      chatgpt_storage : ST.committed_storage;
    }
  | Auth_chatgpt_tokens of chatgpt_state
  | Auth_headers of (string * string) list
  | Auth_agent_identity of agent_identity_auth
  | Auth_personal_access_token of M.personal_access_token_auth
  | Auth_bedrock_api_key of A.bedrock_api_key_auth
  | Auth_bedrock_access_keys of A.bedrock_access_keys_auth

let api_auth_mode = function
  | Auth_api_key _ -> A.Api_key
  | Auth_chatgpt _ -> A.Chatgpt
  | Auth_chatgpt_tokens _ -> A.Chatgpt_auth_tokens
  | Auth_headers _ -> A.Headers
  | Auth_agent_identity _ -> A.Agent_identity
  | Auth_personal_access_token _ -> A.Personal_access_token
  | Auth_bedrock_api_key _ -> A.Bedrock_api_key
  | Auth_bedrock_access_keys _ -> A.Bedrock_access_keys

let auth_mode auth =
  match auth with
  | Auth_chatgpt_tokens _ -> A.Chatgpt
  | _ -> api_auth_mode auth

let is_api_key_auth auth = auth_mode auth = A.Api_key

let is_personal_access_token_auth auth =
  auth_mode auth = A.Personal_access_token

let is_chatgpt_auth auth = A.has_chatgpt_account (api_auth_mode auth)
let auth_uses_codex_backend auth = A.uses_codex_backend (api_auth_mode auth)

let is_external_chatgpt_tokens = function
  | Auth_chatgpt_tokens _ -> true
  | _ -> false

let supports_unauthorized_recovery = function
  | Auth_chatgpt _ | Auth_chatgpt_tokens _ | Auth_headers _ -> true
  | _ -> false

let api_key_of = function
  | Auth_api_key { api_key; _ } -> Some api_key
  | _ -> None

let api_workload_identity = function
  | Auth_api_key { workload_identity; _ } -> workload_identity
  | _ -> None

let from_api_key api_key =
  Auth_api_key { api_key; workload_identity = None }

let get_current_auth_json = function
  | Auth_chatgpt { chatgpt_state; _ } -> !(chatgpt_state.state_auth)
  | Auth_chatgpt_tokens state -> !(state.state_auth)
  | _ -> None

let selected_workspace_tokens (tokens : A.token_data) =
  if tokens.account_id <> tokens.id_token.chatgpt_account_id then
    match A.parse_chatgpt_jwt_claims tokens.access_token with
    | Ok claims
      when claims.chatgpt_account_id = tokens.account_id
           && claims.chatgpt_user_id = tokens.id_token.chatgpt_user_id ->
        {
          tokens with
          id_token =
            {
              tokens.id_token with
              chatgpt_account_id = claims.chatgpt_account_id;
              chatgpt_plan_type = claims.chatgpt_plan_type;
              chatgpt_account_is_fedramp =
                claims.chatgpt_account_is_fedramp;
            };
        }
    | _ -> tokens
  else tokens

let get_current_token_data auth =
  match get_current_auth_json auth with
  | Some json -> Option.map selected_workspace_tokens json.tokens
  | None -> None

let get_token_data auth =
  match get_current_auth_json auth with
  | Some { A.tokens = Some tokens; last_refresh = Some _; _ } ->
      Ok (selected_workspace_tokens tokens)
  | _ -> Error (other_error "Token data is not available.")

let get_token auth =
  match auth with
  | Auth_api_key { api_key; _ } -> Ok api_key
  | Auth_chatgpt _ | Auth_chatgpt_tokens _ -> (
      match get_token_data auth with
      | Ok tokens -> Ok tokens.access_token
      | Error e -> Error e)
  | Auth_agent_identity _ ->
      Error
        (other_error "agent identity auth does not expose a bearer token")
  | Auth_headers _ ->
      Error (other_error "header auth does not expose a bearer token")
  | Auth_personal_access_token pat -> Ok pat.pat_access_token
  | Auth_bedrock_api_key _ | Auth_bedrock_access_keys _ ->
      Error
        (other_error
           "Bedrock API key auth does not expose a Codex bearer token")

let chatgpt_account_id_header = "chatgpt-account-id"

let get_account_id auth =
  match auth with
  | Auth_headers headers ->
      List.find_map
        (fun (name, value) ->
          if String.lowercase_ascii name = chatgpt_account_id_header then
            if
              value <> "" && U.utf8_is_valid value && U.trim value = value
            then Some value
            else None
          else None)
        headers
  | Auth_agent_identity ai -> Some ai.ai_record.account_id
  | Auth_personal_access_token pat -> Some pat.pat_chatgpt_account_id
  | _ -> (
      match get_current_token_data auth with
      | Some tokens -> tokens.account_id
      | None -> None)

let is_fedramp_account auth =
  match auth with
  | Auth_api_key { api_key; _ } -> M.is_fedramp_api_key api_key
  | Auth_headers _ -> false
  | Auth_agent_identity ai -> ai.ai_record.chatgpt_account_is_fedramp
  | Auth_personal_access_token pat ->
      pat.pat_chatgpt_account_is_fedramp
  | _ -> (
      match get_current_token_data auth with
      | Some tokens -> tokens.id_token.chatgpt_account_is_fedramp
      | None -> false)

let get_account_email auth =
  match auth with
  | Auth_headers _ -> None
  | Auth_agent_identity ai -> ai.ai_record.email
  | Auth_personal_access_token pat -> pat.pat_email
  | _ -> (
      match get_current_token_data auth with
      | Some tokens -> tokens.id_token.email
      | None -> None)

let get_chatgpt_user_id auth =
  match auth with
  | Auth_headers _ -> None
  | Auth_agent_identity ai -> Some ai.ai_record.chatgpt_user_id
  | Auth_personal_access_token pat -> Some pat.pat_chatgpt_user_id
  | _ -> (
      match get_current_token_data auth with
      | Some tokens -> tokens.id_token.chatgpt_user_id
      | None -> None)

(* Upstream manager: parse_chatgpt_account_user_id(...).ok()
   .flatten() over the canonical strict decode (round 80). *)
let parse_chatgpt_account_user_id access_token account_id =
  match A.parse_chatgpt_account_user_id access_token account_id with
  | Ok user_id -> user_id
  | Error _ -> None

let get_chatgpt_account_user_id auth =
  match get_current_token_data auth with
  | Some tokens -> (
      match tokens.account_id with
      | Some account_id ->
          parse_chatgpt_account_user_id tokens.access_token account_id
      | None -> None)
  | None -> None

(* AccountPlanType conversion: an unrecognized raw plan is the
   Unknown variant, its spelling is not carried. *)
let account_plan_of_raw raw =
  match A.plan_type_of_raw raw with
  | A.Known _ as plan -> plan
  | A.Unknown _ -> A.Unknown "unknown"

let account_plan_type auth =
  match auth with
  | Auth_headers _ -> None
  | Auth_agent_identity ai -> Some (account_plan_of_raw ai.ai_record.plan_type)
  | Auth_personal_access_token pat ->
      Some (account_plan_of_raw pat.pat_chatgpt_plan_type)
  | _ -> (
      match get_current_token_data auth with
      | Some tokens ->
          Some
            (match tokens.id_token.chatgpt_plan_type with
            | Some (A.Known _ as plan) -> plan
            | Some (A.Unknown _) | None -> A.Unknown "unknown")
      | None -> None)

let is_workspace_account auth =
  match account_plan_type auth with
  | Some (A.Known plan) -> A.known_plan_is_workspace_account plan
  | _ -> false

(* PartialEq: value equality for headers/PAT/bedrock, mode
   equality for everything else. *)
let auth_equal a b =
  match (a, b) with
  | Auth_headers x, Auth_headers y -> x = y
  | Auth_personal_access_token x, Auth_personal_access_token y -> x = y
  | Auth_bedrock_api_key x, Auth_bedrock_api_key y -> x = y
  | Auth_bedrock_access_keys x, Auth_bedrock_access_keys y -> x = y
  | _ -> api_auth_mode a = api_auth_mode b

let auths_equal a b =
  match (a, b) with
  | None, None -> true
  | Some a, Some b -> auth_equal a b
  | _ -> false

let auths_equal_for_refresh a b =
  match (a, b) with
  | None, None -> true
  | Some a, Some b -> (
      match (api_auth_mode a, api_auth_mode b) with
      | A.Api_key, A.Api_key ->
          api_key_of a = api_key_of b
          && api_workload_identity a = api_workload_identity b
      | A.Chatgpt, A.Chatgpt -> (
          match (get_current_auth_json a, get_current_auth_json b) with
          | None, None -> true
          | Some x, Some y -> ST.auth_equal x y
          | _ -> false)
      | A.Chatgpt_auth_tokens, A.Chatgpt_auth_tokens -> (
          match (get_current_token_data a, get_current_token_data b) with
          | None, None -> true
          | Some x, Some y -> ST.token_equal x y
          | _ -> false)
      | A.Headers, A.Headers -> auth_equal a b
      | A.Agent_identity, A.Agent_identity -> (
          match (a, b) with
          | Auth_agent_identity x, Auth_agent_identity y ->
              x.ai_record = y.ai_record
          | _ -> false)
      | A.Personal_access_token, A.Personal_access_token -> auth_equal a b
      | A.Bedrock_api_key, A.Bedrock_api_key -> auth_equal a b
      | A.Bedrock_access_keys, A.Bedrock_access_keys -> auth_equal a b
      | _ -> false)
  | _ -> false

(* ---------- change_state.rs / source.rs ---------- *)

let login_owner_id_of auth =
  match auth with
  | Some auth -> (
      match get_token_data auth with
      | Ok tokens -> tokens.login_owner_id
      | Error _ -> None)
  | None -> None

let same_owner previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if api_auth_mode previous <> api_auth_mode current then false
      else
        (match api_workload_identity previous with
        | Some subject -> api_workload_identity current = Some subject
        | None -> (
            match (get_chatgpt_user_id previous, get_account_id previous) with
            | Some user, Some workspace ->
                let current_login = login_owner_id_of (Some current) in
                (current_login = None
                || login_owner_id_of (Some previous) = current_login)
                && U.trim user <> "" && U.trim workspace <> ""
                && get_chatgpt_user_id current = Some user
                && get_account_id current = Some workspace
            | _ -> false))
  | _ -> false

let same_login previous current =
  same_owner previous current
  && login_owner_id_of previous = login_owner_id_of current

type oauth_source = {
  src_iss : string;
  src_session_id : string;
  src_sub : string option;
  src_client_id : string option;
  src_azp : string option;
  src_identity : (string * J.t) list;
}

let parse_oauth_source token =
  if List.length (String.split_on_char '.' token) <> 3 then None
  else
    match A.decode_jwt_payload token with
    | Error _ -> None
    | Ok claims -> (
        match
          (J.get_string "iss" claims, J.get_string "session_id" claims)
        with
        | Some iss, Some session_id
          when U.trim iss <> "" && U.trim session_id <> "" ->
            let identity =
              match J.get "https://api.openai.com/auth" claims with
              | Some (J.Obj fields) ->
                  List.filter
                    (fun (k, _) ->
                      List.mem k
                        [
                          "user_id";
                          "chatgpt_user_id";
                          "chatgpt_account_id";
                          "chatgpt_account_user_id";
                          "chatgpt_backing_organization_id";
                          "wif_identity_provider_id";
                          "wif_federation_rule_id";
                          "wif_tenant_id";
                          "wif_external_issuer";
                          "wif_principal_kind";
                          "wif_product";
                          "wif_runtime_authorization_version";
                          "wif_provider_revision";
                          "wif_mapping_revision";
                        ])
                    fields
              | _ -> []
            in
            Some
              {
                src_iss = iss;
                src_session_id = session_id;
                src_sub = J.get_string "sub" claims;
                src_client_id = J.get_string "client_id" claims;
                src_azp = J.get_string "azp" claims;
                src_identity = identity;
              }
        | _ -> None)

let has_session_claim token = parse_oauth_source token <> None

let same_source previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if
        api_auth_mode previous <> api_auth_mode current
        || get_account_id previous <> get_account_id current
        || get_chatgpt_user_id previous <> get_chatgpt_user_id current
      then false
      else if api_workload_identity previous <> api_workload_identity current
      then false
      else
        (match (previous, current) with
        | Auth_agent_identity x, Auth_agent_identity y ->
            x.ai_record = y.ai_record
        | _ -> (
            match (get_token previous, get_token current) with
            | Ok previous_token, Ok current_token ->
                if previous_token = current_token then true
                else
                  let platform_wif =
                    api_workload_identity previous <> None
                  in
                  if
                    (not platform_wif)
                    && not
                         (match previous with
                         | Auth_chatgpt _ | Auth_chatgpt_tokens _ -> true
                         | _ -> false)
                  then false
                  else
                    (match
                       ( parse_oauth_source previous_token,
                         parse_oauth_source current_token )
                     with
                    | Some x, Some y -> x = y
                    | _ -> false)
            | _ -> false))
  | _ -> false

(* ---------- from_auth_dot_json ---------- *)

(* PAT hydration + agent-identity verification seams *)
type auth_hydration = {
  hydrate_pat :
    string -> (M.personal_access_token_auth, io_error) result;
  verify_agent_identity_jwt :
    jwt:string ->
    chatgpt_base_url:string ->
    (M.agent_identity_record, io_error) result;
  register_agent_identity :
    binding:managed_binding ->
    authapi_base_url:string ->
    (M.agent_identity_record, io_error) result;
  register_agent_task :
    record:M.agent_identity_record ->
    authapi_base_url:string ->
    (M.agent_identity_record, io_error) result;
}

and managed_binding = {
  binding_account_id : string;
  binding_chatgpt_user_id : string;
  binding_email : string option;
  binding_plan_type : A.plan_type;
  binding_is_fedramp : bool;
  binding_access_token : string;
}

let record_of_claims (claims : Codex_agent_identity.jwt_claims) :
    M.agent_identity_record =
  {
    M.agent_runtime_id = claims.agent_runtime_id;
    agent_private_key = claims.agent_private_key;
    account_id = claims.account_id;
    chatgpt_user_id = claims.chatgpt_user_id;
    email = claims.email;
    plan_type = claims.plan_type;
    chatgpt_account_is_fedramp = claims.chatgpt_account_is_fedramp;
    task_id = None;
  }

(* Retryable registration classification (agent-identity
   is_retryable_registration_error): HTTP 429 or any 5xx. The
   send seam surfaces the status in the error message. *)
let registration_error_retryable message =
  let contains needle =
    let n = String.length message and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub message i m = needle || go (i + 1))
    in
    m = 0 || go 0
  in
  contains "status 429"
  || List.exists
       (fun status -> contains (Printf.sprintf "status %d" status))
       [ 500; 501; 502; 503; 504; 505; 506; 507; 508; 510; 511 ]

(* classify_bootstrap_error over io_error: a retryable
   registration failure that exhausted its attempts becomes
   BootstrapUnavailable (fallback-eligible); anything else
   passes through unchanged (hard failure). *)
let classify_bootstrap_io_error ~operation error =
  if registration_error_retryable error.ST.message then
    other_error
      (Printf.sprintf
         "agent identity bootstrap unavailable after %d attempts during           %s: %s"
         M.max_agent_identity_bootstrap_attempts operation
         error.ST.message)
  else error

let bootstrap_unavailable_of_io_error error =
  let prefix = "agent identity bootstrap unavailable after " in
  let n = String.length error.ST.message and m = String.length prefix in
  if n >= m && String.sub error.ST.message 0 m = prefix then Some error
  else None

let register_task_with_retries ~send ~record ~authapi_base_url =
  match
    Codex_agent_identity.public_key_ssh_from_private_key
      record.M.agent_private_key
  with
  | Error msg -> Error (other_error msg)
  | Ok _ ->
      if not (M.record_needs_task_registration record) then Ok record
      else
        let key : Codex_agent_identity.agent_identity_key =
          {
            agent_runtime_id = record.M.agent_runtime_id;
            private_key_pkcs8_base64 = record.M.agent_private_key;
          }
        in
        let rec attempt n =
          match
            Codex_agent_identity.register_agent_task ~send
              ~authapi_base_url key
          with
          | Ok task_id -> Ok { record with M.task_id = Some task_id }
          | Error msg
            when n < M.max_agent_identity_bootstrap_attempts
                 && registration_error_retryable msg ->
              attempt (n + 1)
          | Error msg -> Error (other_error msg)
        in
        attempt 1

let default_hydration ?(send = default_send) ?(getenv = Sys.getenv_opt) () =
  {
    hydrate_pat =
      (fun access_token ->
        let get url headers =
          match
            send { T.meth = "GET"; url; headers; body = None }
          with
          | Ok resp -> Ok (resp.T.status, resp.T.body)
          | Error msg -> Error msg
        in
        match
          M.hydrate_personal_access_token ~get
            ~endpoint:(M.whoami_endpoint (M.pat_authapi_base_url ~getenv ()))
            ~access_token
        with
        | Ok pat -> Ok pat
        | Error msg -> Error (other_error msg));
    verify_agent_identity_jwt =
      (fun ~jwt ~chatgpt_base_url ->
        (* verified_record_from_jwt: the payload decode runs
           first, the JWKS base override never bypasses ChatGPT
           environment validation, and the RS256 signature is
           verified against the fetched JWKS.  An unsigned or
           tampered JWT never yields a record. *)
        match Codex_agent_identity.decode_agent_identity_jwt jwt None with
        | Error msg ->
            Error
              (ST.with_context "failed to decode agent identity JWT"
                 (other_error msg))
        | Ok _ -> (
            match
              M.agent_identity_jwks_base_url ~getenv ~chatgpt_base_url ()
            with
            | Error msg -> Error (other_error msg)
            | Ok jwks_base_url -> (
                match
                  Codex_agent_identity.fetch_jwks ~send
                    ~jwt_base_url:jwks_base_url
                with
                | Error msg -> Error (other_error msg)
                | Ok keys -> (
                    match
                      Codex_agent_identity.decode_agent_identity_jwt jwt
                        (Some keys)
                    with
                    | Ok claims -> Ok (record_of_claims claims)
                    | Error msg -> Error (other_error msg)))));
    register_agent_identity =
      (fun ~binding ~authapi_base_url ->
        (* register_managed_chatgpt_agent_identity: fresh key
           material, registration retried on retryable failures
           and classified under "agent identity registration",
           then from_record task registration classified under
           "agent task registration". *)
        let key_material =
          Codex_agent_identity.generate_agent_key_material ()
        in
        let abom =
          Codex_agent_identity.build_abom ~version:"0.0.0"
            ~session_source:"cli"
        in
        let rec attempt n =
          match
            Codex_agent_identity.register_agent_identity ~send
              ~authapi_base_url ~access_token:binding.binding_access_token
              ~is_fedramp_account:binding.binding_is_fedramp ~key_material
              ~abom ~capabilities:M.managed_registration_capabilities
          with
          | Ok runtime_id -> Ok runtime_id
          | Error msg
            when n < M.max_agent_identity_bootstrap_attempts
                 && registration_error_retryable msg ->
              attempt (n + 1)
          | Error msg -> Error (other_error msg)
        in
        match attempt 1 with
        | Error e ->
            Error
              (classify_bootstrap_io_error
                 ~operation:M.managed_registration_operation e)
        | Ok runtime_id ->
            let record =
              M.record_of_managed_binding ~runtime_id
                ~private_key:key_material.private_key_pkcs8_base64
                ~account_id:binding.binding_account_id
                ~chatgpt_user_id:binding.binding_chatgpt_user_id
                ~email:binding.binding_email
                ~plan_type:
                  (match binding.binding_plan_type with
                  | A.Known plan -> A.known_plan_raw_value plan
                  | A.Unknown raw -> raw)
                ~chatgpt_account_is_fedramp:binding.binding_is_fedramp
            in
            (match
               register_task_with_retries ~send ~record ~authapi_base_url
             with
            | Ok record -> Ok record
            | Error e ->
                Error
                  (classify_bootstrap_io_error
                     ~operation:M.managed_task_registration_operation e)));
    register_agent_task =
      (fun ~record ~authapi_base_url ->
        register_task_with_retries ~send ~record ~authapi_base_url);
  }

(* AgentIdentityAuth::from_record / from_jwt over the hydration
   seam: a verified or stored record is only usable once its
   task registration has settled. *)
let agent_identity_auth_of_record ~hydration ~record ~authapi_base_url =
  match hydration.register_agent_task ~record ~authapi_base_url with
  | Ok record ->
      Ok
        (Auth_agent_identity
           { ai_record = record; ai_authapi_base_url = authapi_base_url })
  | Error e -> Error e

let verified_record_from_jwt ~hydration ~jwt ~chatgpt_base_url =
  hydration.verify_agent_identity_jwt ~jwt ~chatgpt_base_url

let from_agent_identity_jwt_with_authapi_base_url ~hydration ~jwt
    ~chatgpt_base_url ~authapi_base_url =
  let base_url =
    match chatgpt_base_url with
    | Some url -> url
    | None -> "https://chatgpt.com/backend-api"
  in
  let base_url =
    let n = ref (String.length base_url) in
    while !n > 0 && base_url.[!n - 1] = '/' do
      decr n
    done;
    String.sub base_url 0 !n
  in
  match verified_record_from_jwt ~hydration ~jwt ~chatgpt_base_url:base_url with
  | Error e -> Error e
  | Ok record ->
      agent_identity_auth_of_record ~hydration ~record ~authapi_base_url

let from_agent_identity_jwt ~hydration ?(getenv = Sys.getenv_opt) ~jwt
    ~chatgpt_base_url () =
  match
    M.agent_identity_authapi_base_url ~getenv ~chatgpt_base_url ()
  with
  | Error msg -> Error (other_error msg)
  | Ok authapi_base_url ->
      from_agent_identity_jwt_with_authapi_base_url ~hydration ~jwt
        ~chatgpt_base_url ~authapi_base_url

let agent_identity_record_of_auth = function
  | Auth_agent_identity ai -> Some ai.ai_record
  | _ -> None

let run_task_id = function
  | Auth_agent_identity ai -> ai.ai_record.M.task_id
  | _ -> None

let trim_end_slashes s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '/' do
    decr n
  done;
  String.sub s 0 !n

let default_chatgpt_base_url = "https://chatgpt.com/backend-api"

let record_of_agent_identity_json j =
  match j with
  | J.Str _ -> None
  | _ -> M.agent_identity_record_of_json j

let from_auth_dot_json ~hydration ~codex_home ~auth_dot_json ~store_mode
    ~chatgpt_base_url ~keyring_kind ~agent_identity_authapi_base_url
    ~cached_auth =
  let mode = ST.resolved_mode auth_dot_json in
  match mode with
  | A.Api_key -> (
      match auth_dot_json.openai_api_key with
      | None -> Error (other_error "API key auth is missing a key.")
      | Some api_key -> Ok (from_api_key api_key))
  | A.Agent_identity -> (
      match auth_dot_json.agent_identity with
      | None ->
          Error
            (other_error
               "agent identity auth is missing agent identity auth material.")
      | Some material -> (
          let base_url =
            trim_end_slashes
              (Option.value chatgpt_base_url
                 ~default:default_chatgpt_base_url)
          in
          match
            M.require_agent_identity_authapi_base_url
              agent_identity_authapi_base_url
          with
          | Error msg -> Error (other_error msg)
          | Ok authapi_base_url -> (
              match material with
              | J.Str jwt -> (
                  match
                    hydration.verify_agent_identity_jwt ~jwt
                      ~chatgpt_base_url:base_url
                  with
                  | Ok record ->
                      agent_identity_auth_of_record ~hydration ~record
                        ~authapi_base_url
                  | Error e -> Error e)
              | _ -> (
                  match record_of_agent_identity_json material with
                  | Some record ->
                      agent_identity_auth_of_record ~hydration ~record
                        ~authapi_base_url
                  | None ->
                      Error
                        (other_error
                           "agent identity auth is missing agent identity \
                            auth material.")))))
  | A.Personal_access_token -> (
      match auth_dot_json.personal_access_token with
      | None ->
          Error
            (other_error
               "personal access token auth is missing a personal access \
                token.")
      | Some token -> (
          (* load_with_cached: unchanged token reuses metadata *)
          match cached_auth with
          | Some (Auth_personal_access_token pat)
            when pat.pat_access_token = token ->
              Ok (Auth_personal_access_token pat)
          | _ -> (
              match hydration.hydrate_pat token with
              | Ok pat -> Ok (Auth_personal_access_token pat)
              | Error e -> Error e)))
  | A.Bedrock_api_key -> (
      match auth_dot_json.bedrock_api_key with
      | None ->
          Error
            (other_error "Bedrock API key auth is missing a Bedrock API key.")
      | Some auth -> Ok (Auth_bedrock_api_key auth))
  | A.Bedrock_access_keys -> (
      match auth_dot_json.bedrock_access_keys with
      | None ->
          Error
            (other_error
               "Bedrock access keys auth is missing AWS access keys.")
      | Some auth -> Ok (Auth_bedrock_access_keys auth))
  | A.Headers ->
      Error
        (other_error
           "externally provided auth cannot be loaded from auth storage.")
  | A.Chatgpt | A.Chatgpt_auth_tokens ->
      let storage_mode = ST.storage_mode auth_dot_json store_mode in
      let state = { state_auth = ref (Some auth_dot_json) } in
      if mode = A.Chatgpt then
        Ok
          (Auth_chatgpt
             {
               chatgpt_state = state;
               chatgpt_storage =
                 ST.create_auth_storage ~codex_home ~mode:storage_mode
                   ~kind:keyring_kind;
             })
      else Ok (Auth_chatgpt_tokens state)

let next_dummy_auth_id = ref 1

let create_dummy_chatgpt_auth_for_testing () =
  let id_token =
    {
      (A.empty_id_token_info "dummy") with
      chatgpt_user_id = Some "user_id";
      chatgpt_account_id = Some "account_id";
    }
  in
  let auth_dot_json =
    {
      A.empty_auth with
      auth_mode = Some A.Chatgpt;
      tokens =
        Some
          {
            A.id_token;
            access_token = "access_token";
            refresh_token = "refresh_token";
            oauth_provenance = None;
            login_owner_id = None;
            account_id = Some "account_id";
          };
      last_refresh = Some (Unix.gettimeofday ());
    }
  in
  let dummy_id = !next_dummy_auth_id in
  incr next_dummy_auth_id;
  Auth_chatgpt
    {
      chatgpt_state = { state_auth = ref (Some auth_dot_json) };
      chatgpt_storage =
        ST.create_auth_storage
          ~codex_home:(Printf.sprintf "dummy-chatgpt-auth-%d" dummy_id)
          ~mode:M.Ephemeral ~kind:M.default_auth_keyring_backend_kind;
    }

let auth_dot_json_from_external_access_token ~access_token
    ~chatgpt_account_id ~chatgpt_plan_type =
  match A.parse_chatgpt_jwt_claims access_token with
  | Error msg -> Error (other_error msg)
  | Ok token_info ->
      let token_info =
        {
          token_info with
          chatgpt_account_id = Some chatgpt_account_id;
          chatgpt_plan_type =
            (match chatgpt_plan_type with
            | Some raw -> Some (A.plan_type_of_raw raw)
            | None -> (
                match token_info.chatgpt_plan_type with
                | Some _ as plan -> plan
                | None -> Some (A.Unknown "unknown")));
        }
      in
      Ok
        {
          A.empty_auth with
          auth_mode = Some A.Chatgpt_auth_tokens;
          tokens =
            Some
              {
                A.id_token = token_info;
                access_token;
                refresh_token = "";
                oauth_provenance = None;
                login_owner_id = None;
                account_id = Some chatgpt_account_id;
              };
          last_refresh = Some (Unix.gettimeofday ());
        }

let from_external_chatgpt_tokens ~access_token ~chatgpt_account_id
    ~chatgpt_plan_type =
  let* auth_dot_json =
    auth_dot_json_from_external_access_token ~access_token ~chatgpt_account_id
      ~chatgpt_plan_type
  in
  Ok (Auth_chatgpt_tokens { state_auth = ref (Some auth_dot_json) })

(* ---------- env readers ---------- *)

let read_non_empty_env_var getenv key =
  match getenv key with
  | Some value ->
      let value = U.trim value in
      if value = "" then None else Some value
  | None -> None

let read_openai_api_key_from_env ?(getenv = Sys.getenv_opt) () =
  read_non_empty_env_var getenv A.openai_api_key_env_var

let read_codex_api_key_from_env ?(getenv = Sys.getenv_opt) () =
  read_non_empty_env_var getenv A.codex_api_key_env_var

let read_codex_access_token_from_env ?(getenv = Sys.getenv_opt) () =
  read_non_empty_env_var getenv A.codex_access_token_env_var

(* ---------- save / load raw / logout / login ---------- *)

let save_auth_with_policy ~codex_home ~auth ~store_mode ~keyring_kind
    ~saved_accounts =
  let storage =
    ST.create_auth_storage ~codex_home ~mode:store_mode ~kind:keyring_kind
  in
  let storage =
    { storage with ST.cs_saved_accounts = saved_accounts }
  in
  ST.with_lock_for_write storage.ST.cs_inner (fun () ->
      ST.committed_save storage auth)

let save_auth ~codex_home ~auth ~store_mode ~keyring_kind =
  save_auth_with_policy ~codex_home ~auth ~store_mode ~keyring_kind
    ~saved_accounts:(ST.saved_account_policy_default ())

let load_auth_dot_json ~codex_home ~store_mode ~keyring_kind =
  let release = ST.auth_storage_commit_guard () in
  let result =
    ST.committed_load
      (ST.create_auth_storage ~codex_home ~mode:store_mode ~kind:keyring_kind)
  in
  release ();
  result

let logout_store ~codex_home ~store_mode ~keyring_kind ~grants =
  if store_mode = M.File && not (Sys.file_exists codex_home) then Ok false
  else
    let storage =
      ST.create_auth_storage ~codex_home ~mode:store_mode ~kind:keyring_kind
    in
    ST.with_lock_for_write storage.ST.cs_inner (fun () ->
        ST.committed_delete_for_logout storage grants)

let logout ~codex_home ~store_mode ~keyring_kind =
  logout_store ~codex_home ~store_mode ~keyring_kind ~grants:None

let logout_all_stores ~codex_home ~store_mode ~keyring_kind ~grants =
  if store_mode = M.Ephemeral then
    logout_store ~codex_home ~store_mode:M.Ephemeral
      ~keyring_kind:M.default_auth_keyring_backend_kind ~grants
  else
    let* removed_ephemeral =
      logout_store ~codex_home ~store_mode:M.Ephemeral
        ~keyring_kind:M.default_auth_keyring_backend_kind ~grants
    in
    let* removed_managed =
      logout_store ~codex_home ~store_mode ~keyring_kind ~grants
    in
    Ok (removed_ephemeral || removed_managed)

(* revoke.rs endpoint derivation *)
let derive_revoke_token_endpoint refresh_endpoint =
  (* url crate: parse, set path /oauth/revoke, clear query;
     fragment is retained *)
  let contains_scheme =
    match String.index_opt refresh_endpoint ':' with
    | Some i -> i > 0
    | None -> false
  in
  if not contains_scheme then None
  else
    let scheme_end = String.index refresh_endpoint ':' + 1 in
    let rest =
      String.sub refresh_endpoint scheme_end
        (String.length refresh_endpoint - scheme_end)
    in
    if String.length rest < 2 || String.sub rest 0 2 <> "//" then None
    else
      let authority_and_path = String.sub rest 2 (String.length rest - 2) in
      let authority, suffix =
        let rec find i =
          if i >= String.length authority_and_path then
            (authority_and_path, "")
          else
            match authority_and_path.[i] with
            | '/' | '?' | '#' ->
                ( String.sub authority_and_path 0 i,
                  String.sub authority_and_path i
                    (String.length authority_and_path - i) )
            | _ -> find (i + 1)
        in
        find 0
      in
      if authority = "" then None
      else
        let fragment =
          match String.index_opt suffix '#' with
          | Some i -> String.sub suffix i (String.length suffix - i)
          | None -> ""
        in
        Some
          (String.sub refresh_endpoint 0 scheme_end
          ^ "//" ^ authority ^ "/oauth/revoke" ^ fragment)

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

let revoke_oauth_token ~send ?(getenv = Sys.getenv_opt) ~endpoint ~token ~kind () =
  let fields =
    [
      ("token", J.str token);
      ("token_type_hint", J.str (ST.revoke_token_kind_name kind));
    ]
  in
  let fields =
    match kind with
    | ST.Revoke_refresh ->
        fields
        @ [
            ("client_id", J.str (A.oauth_client_id ~getenv ()));
          ]
    | ST.Revoke_access -> fields
  in
  match
    send
      {
        T.meth = "POST";
        url = endpoint;
        headers = [ ("content-type", "application/json") ];
        body = Some (J.to_string (J.obj fields));
      }
  with
  | Error msg -> Error (other_error msg)
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then Ok ()
      else
        Error
          (other_error
             (Printf.sprintf "failed to revoke %s: %s: %s"
                (ST.revoke_token_kind_name kind)
                (U.http_status_display resp.T.status)
                (M.try_parse_error_message resp.T.body)))

let revoke_auth_tokens ?(send = default_send) ?(getenv = Sys.getenv_opt) auth =
  match auth with
  | None -> Ok ()
  | Some auth -> (
      match ST.revocable_token auth with
      | None -> Ok ()
      | Some (token, kind) ->
          let endpoint = revoke_token_endpoint ~getenv () in
          revoke_oauth_token ~send ~getenv ~endpoint ~token ~kind ())

let revoke_removed_grants ?(send = default_send) ?(getenv = Sys.getenv_opt) grants =
  List.iter
    (fun grant ->
      match revoke_auth_tokens ~send ~getenv (Some grant) with
      | Ok () -> ()
      | Error e ->
          ST.record_telemetry
            ("warn:failed to revoke auth tokens during logout: " ^ e.message))
    grants

let logout_with_revoke ?(send = default_send) ?(getenv = Sys.getenv_opt) ~codex_home ~store_mode
    ~keyring_kind () =
  let grants = ref [] in
  let result =
    logout_all_stores ~codex_home ~store_mode ~keyring_kind
      ~grants:(Some grants)
  in
  revoke_removed_grants ~send ~getenv !grants;
  result

let login_with_api_key ~codex_home ~api_key ~store_mode ~keyring_kind =
  save_auth ~codex_home
    ~auth:
      {
        A.empty_auth with
        auth_mode = Some A.Api_key;
        openai_api_key = Some api_key;
      }
    ~store_mode ~keyring_kind

let ensure_workspace_account_allowed expected actual =
  match expected with
  | None -> Ok ()
  | Some expected ->
      if List.mem actual expected then Ok ()
      else
        Error
          (Printf.sprintf "Login is restricted to workspace id(s) %s."
             (String.concat ", " expected))

let ensure_auth_workspace_allowed expected account_id =
  match ensure_workspace_account_allowed expected account_id with
  | Ok () -> Ok ()
  | Error message ->
      Error { (other_error message) with ST.kind = "PermissionDenied" }

let ensure_agent_identity_workspace_allowed expected material =
  match expected with
  | None -> Ok ()
  | Some _ -> (
      match material with
      | J.Str jwt -> (
          match Codex_agent_identity.decode_agent_identity_jwt jwt None with
          | Ok claims ->
              ensure_auth_workspace_allowed expected claims.account_id
          | Error msg ->
              Error
                (ST.with_context "failed to decode agent identity JWT"
                   (other_error msg)))
      | _ -> (
          match record_of_agent_identity_json material with
          | Some record ->
              ensure_auth_workspace_allowed expected record.account_id
          | None -> Ok ()))

let login_with_access_token ~hydration ~codex_home ~access_token ~store_mode
    ~forced_workspace_id ~chatgpt_base_url ~keyring_kind =
  let* auth =
    match M.classify_codex_access_token access_token with
    | M.Personal_access_token token -> (
        match hydration.hydrate_pat token with
        | Error e -> Error e
        | Ok pat ->
            let* () =
              ensure_auth_workspace_allowed forced_workspace_id
                pat.pat_chatgpt_account_id
            in
            Ok
              {
                A.empty_auth with
                auth_mode = None;
                personal_access_token = Some token;
              })
    | M.Agent_identity_jwt jwt -> (
        match Codex_agent_identity.decode_agent_identity_jwt jwt None with
        | Error msg ->
            Error
              (ST.with_context "failed to decode agent identity JWT"
                 (other_error msg))
        | Ok claims ->
            let* () =
              ensure_auth_workspace_allowed forced_workspace_id
                claims.account_id
            in
            let base_url =
              trim_end_slashes
                (Option.value chatgpt_base_url
                   ~default:default_chatgpt_base_url)
            in
            let* _record =
              hydration.verify_agent_identity_jwt ~jwt
                ~chatgpt_base_url:base_url
            in
            Ok
              {
                A.empty_auth with
                auth_mode = Some A.Agent_identity;
                agent_identity = Some (J.str jwt);
              })
  in
  save_auth ~codex_home ~auth ~store_mode ~keyring_kind

let login_with_chatgpt_auth_tokens ~codex_home ~access_token
    ~chatgpt_account_id ~chatgpt_plan_type =
  let* auth =
    auth_dot_json_from_external_access_token ~access_token ~chatgpt_account_id
      ~chatgpt_plan_type
  in
  save_auth ~codex_home ~auth ~store_mode:M.Ephemeral
    ~keyring_kind:M.default_auth_keyring_backend_kind

(* ---------- AuthConfig + ManagedAuthPolicy ---------- *)

type forced_login_method = Forced_api | Forced_chatgpt

type managed_auth_policy = {
  policy_allowed_login_methods : forced_login_method list option;
  policy_allowed_chatgpt_workspaces : string list option;
}

let managed_auth_policy_default =
  {
    policy_allowed_login_methods = None;
    policy_allowed_chatgpt_workspaces = None;
  }

let policy_effective_workspaces policy forced =
  match (forced, policy.policy_allowed_chatgpt_workspaces) with
  | Some forced, Some allowed ->
      Some (List.filter (fun w -> List.mem w allowed) forced)
  | Some forced, None -> Some forced
  | None, Some allowed -> Some allowed
  | None, None -> None

let policy_allows_login_method policy method_ forced_method forced_workspaces =
  (match forced_method with None -> true | Some f -> f = method_)
  && (match policy.policy_allowed_login_methods with
     | None -> true
     | Some allowed -> List.mem method_ allowed)
  && (method_ <> Forced_chatgpt
     || (match policy_effective_workspaces policy forced_workspaces with
        | None -> true
        | Some workspaces -> workspaces <> []))

let policy_allowed_login_methods policy forced_method forced_workspaces =
  List.filter
    (fun method_ ->
      policy_allows_login_method policy method_ forced_method
        forced_workspaces)
    [ Forced_api; Forced_chatgpt ]

type auth_config = {
  cfg_codex_home : string;
  cfg_store_mode : M.auth_credentials_store_mode;
  cfg_keyring_kind : M.auth_keyring_backend_kind;
  cfg_forced_login_method : forced_login_method option;
  cfg_chatgpt_base_url : string option;
  cfg_forced_workspace_id : string list option;
  cfg_managed_policy : managed_auth_policy;
}

let auth_config_default codex_home =
  {
    cfg_codex_home = codex_home;
    cfg_store_mode = M.File;
    cfg_keyring_kind = M.default_auth_keyring_backend_kind;
    cfg_forced_login_method = None;
    cfg_chatgpt_base_url = None;
    cfg_forced_workspace_id = None;
    cfg_managed_policy = managed_auth_policy_default;
  }

(* AuthManagerConfig view: every field carries over, the
   ChatGPT base URL becomes present. *)
type auth_manager_config_source = {
  src_codex_home : string;
  src_store_mode : M.auth_credentials_store_mode;
  src_keyring_kind : M.auth_keyring_backend_kind;
  src_forced_login_method : forced_login_method option;
  src_forced_workspace_id : string list option;
  src_managed_policy : managed_auth_policy;
  src_chatgpt_base_url : string;
}

let auth_config_from source =
  {
    cfg_codex_home = source.src_codex_home;
    cfg_store_mode = source.src_store_mode;
    cfg_keyring_kind = source.src_keyring_kind;
    cfg_forced_login_method = source.src_forced_login_method;
    cfg_chatgpt_base_url = Some source.src_chatgpt_base_url;
    cfg_forced_workspace_id = source.src_forced_workspace_id;
    cfg_managed_policy = source.src_managed_policy;
  }

let config_is_login_method_allowed config method_ =
  policy_allows_login_method config.cfg_managed_policy method_
    config.cfg_forced_login_method config.cfg_forced_workspace_id

let config_effective_workspaces config =
  policy_effective_workspaces config.cfg_managed_policy
    config.cfg_forced_workspace_id

let config_allowed_login_methods config =
  policy_allowed_login_methods config.cfg_managed_policy
    config.cfg_forced_login_method config.cfg_forced_workspace_id

let config_validate config =
  if
    config_is_login_method_allowed config Forced_api
    || config_is_login_method_allowed config Forced_chatgpt
  then Ok ()
  else
    Error
      {
        (other_error
           "authentication requirements do not permit any usable login \
            method")
        with
        ST.kind = "PermissionDenied";
      }

let auth_mode_is_allowed allowed mode =
  let method_ =
    if A.uses_codex_backend mode then Forced_chatgpt else Forced_api
  in
  match allowed with None -> true | Some allowed -> List.mem method_ allowed

let validate_auth_restrictions allowed_methods expected_workspaces auth =
  if not (auth_mode_is_allowed allowed_methods (auth_mode auth)) then
    Error
      (match allowed_methods with
      | Some methods when List.mem Forced_api methods ->
          "API key login is required"
      | Some _ -> "ChatGPT login is required"
      | None -> "ChatGPT login is required")
  else
    match expected_workspaces with
    | None -> Ok ()
    | Some expected -> (
        match auth with
        | Auth_api_key _ | Auth_bedrock_api_key _
        | Auth_bedrock_access_keys _ ->
            Ok ()
        | _ ->
            let actual =
              match get_account_id auth with
              | Some _ as id -> id
              | None -> (
                  match get_token_data auth with
                  | Ok tokens -> tokens.id_token.chatgpt_account_id
                  | Error _ -> None)
            in
            if
              match actual with
              | Some workspace -> List.mem workspace expected
              | None -> false
            then Ok ()
            else
              Error
                (Printf.sprintf
                   "Login is restricted to workspace(s) %s, but current \
                    credentials belong to %s"
                   (String.concat ", " expected)
                   (Option.value actual ~default:"unknown")))

let config_allows_auth config auth =
  validate_auth_restrictions
    (Some (config_allowed_login_methods config))
    (config_effective_workspaces config)
    auth
  = Ok ()

(* ---------- load_auth source ladder ---------- *)

let load_stored_auth storage = ST.committed_load storage

let load_auth ~hydration ?(getenv = Sys.getenv_opt) ~codex_home
    ~enable_codex_api_key_env ~store_mode ~allowed_login_methods
    ~forced_workspace_id ~chatgpt_base_url ~keyring_kind
    ~agent_identity_authapi_base_url ~cached_auth ~allowed_auth_modes () =
  let mode_allowed mode =
    match allowed_auth_modes with
    | None -> true
    | Some modes -> List.mem mode modes
  in
  let from_json auth_dot_json effective_store_mode =
    let* auth =
      from_auth_dot_json ~hydration ~codex_home ~auth_dot_json
        ~store_mode:effective_store_mode ~chatgpt_base_url ~keyring_kind
        ~agent_identity_authapi_base_url ~cached_auth
    in
    (match auth with
    | Auth_personal_access_token pat ->
        let* () =
          ensure_auth_workspace_allowed forced_workspace_id
            pat.pat_chatgpt_account_id
        in
        Ok (Some auth)
    | _ -> Ok (Some auth))
  in
  let env_api_key =
    if
      enable_codex_api_key_env && mode_allowed A.Api_key
      && auth_mode_is_allowed allowed_login_methods A.Api_key
    then read_codex_api_key_from_env ~getenv ()
    else None
  in
  match env_api_key with
  | Some api_key -> Ok (Some (from_api_key api_key))
  | None -> (
        let ephemeral =
          ST.create_auth_storage ~codex_home ~mode:M.Ephemeral
            ~kind:M.default_auth_keyring_backend_kind
        in
        match load_stored_auth ephemeral with
        | Error e -> Error e
        | Ok (Some auth_dot_json)
          when auth_mode_is_allowed allowed_login_methods
                 (ST.resolved_mode auth_dot_json) ->
            if not (mode_allowed (ST.resolved_mode auth_dot_json)) then
              Ok None
            else
              let* () =
                match auth_dot_json.agent_identity with
                | Some material ->
                    ensure_agent_identity_workspace_allowed
                      forced_workspace_id material
                | None -> Ok ()
              in
              from_json auth_dot_json M.Ephemeral
        | Ok _ -> (
            if
              auth_mode_is_allowed allowed_login_methods A.Agent_identity
            then
              match read_codex_access_token_from_env ~getenv () with
              | Some access_token -> (
                  match M.classify_codex_access_token access_token with
                  | M.Personal_access_token token ->
                      if not (mode_allowed A.Personal_access_token) then
                        Ok None
                      else
                        let* pat =
                          match cached_auth with
                          | Some (Auth_personal_access_token pat)
                            when pat.pat_access_token = token ->
                              Ok pat
                          | _ -> hydration.hydrate_pat token
                        in
                        let* () =
                          ensure_auth_workspace_allowed forced_workspace_id
                            pat.pat_chatgpt_account_id
                        in
                        Ok (Some (Auth_personal_access_token pat))
                  | M.Agent_identity_jwt jwt ->
                      if not (mode_allowed A.Agent_identity) then Ok None
                      else
                        let* record =
                          match
                            Codex_agent_identity.decode_agent_identity_jwt
                              jwt None
                          with
                          | Ok claims ->
                              Ok
                                {
                                  M.agent_runtime_id =
                                    claims.agent_runtime_id;
                                  agent_private_key =
                                    claims.agent_private_key;
                                  account_id = claims.account_id;
                                  chatgpt_user_id = claims.chatgpt_user_id;
                                  email = claims.email;
                                  plan_type = claims.plan_type;
                                  chatgpt_account_is_fedramp =
                                    claims.chatgpt_account_is_fedramp;
                                  task_id = None;
                                }
                          | Error msg ->
                              Error
                                (ST.with_context
                                   "failed to decode agent identity JWT"
                                   (other_error msg))
                        in
                        let* () =
                          ensure_auth_workspace_allowed forced_workspace_id
                            record.account_id
                        in
                        let* authapi_base_url =
                          match
                            M.require_agent_identity_authapi_base_url
                              agent_identity_authapi_base_url
                          with
                          | Ok url -> Ok url
                          | Error msg -> Error (other_error msg)
                        in
                        let base_url =
                          trim_end_slashes
                            (Option.value chatgpt_base_url
                               ~default:default_chatgpt_base_url)
                        in
                        let* verified =
                          hydration.verify_agent_identity_jwt ~jwt
                            ~chatgpt_base_url:base_url
                        in
                        let* auth =
                          agent_identity_auth_of_record ~hydration
                            ~record:verified ~authapi_base_url
                        in
                        Ok (Some auth))
              | None -> (
                  if store_mode = M.Ephemeral then Ok None
                  else
                    let storage =
                      ST.create_auth_storage ~codex_home ~mode:store_mode
                        ~kind:keyring_kind
                    in
                    match load_stored_auth storage with
                    | Error e -> Error e
                    | Ok None -> Ok None
                    | Ok (Some auth_dot_json) ->
                        if
                          (not (mode_allowed (ST.resolved_mode auth_dot_json)))
                          || not
                               (auth_mode_is_allowed allowed_login_methods
                                  (ST.resolved_mode auth_dot_json))
                        then Ok None
                        else
                          let* () =
                            match auth_dot_json.agent_identity with
                            | Some material ->
                                ensure_agent_identity_workspace_allowed
                                  forced_workspace_id material
                            | None -> Ok ()
                          in
                          from_json auth_dot_json store_mode)
            else if store_mode = M.Ephemeral then Ok None
            else
              let storage =
                ST.create_auth_storage ~codex_home ~mode:store_mode
                  ~kind:keyring_kind
              in
              match load_stored_auth storage with
              | Error e -> Error e
              | Ok None -> Ok None
              | Ok (Some auth_dot_json) ->
                  if
                    (not (mode_allowed (ST.resolved_mode auth_dot_json)))
                    || not
                         (auth_mode_is_allowed allowed_login_methods
                            (ST.resolved_mode auth_dot_json))
                  then Ok None
                  else
                    let* () =
                      match auth_dot_json.agent_identity with
                      | Some material ->
                          ensure_agent_identity_workspace_allowed
                            forced_workspace_id material
                      | None -> Ok ()
                    in
                    from_json auth_dot_json store_mode))
let config_load_auth_with_cached ~hydration ?(getenv = Sys.getenv_opt) config
    ~enable_codex_api_key_env ~allowed_auth_modes ~cached_auth =
  let allowed = config_allowed_login_methods config in
  let workspaces = config_effective_workspaces config in
  let agent_identity_authapi_base_url =
    match
      M.agent_identity_authapi_base_url ~getenv
        ~chatgpt_base_url:config.cfg_chatgpt_base_url ()
    with
    | Ok url -> Some url
    | Error _ -> None
  in
  let result =
    load_auth ~hydration ~getenv ~codex_home:config.cfg_codex_home
      ~enable_codex_api_key_env ~store_mode:config.cfg_store_mode
      ~allowed_login_methods:(Some allowed) ~forced_workspace_id:workspaces
      ~chatgpt_base_url:config.cfg_chatgpt_base_url
      ~keyring_kind:config.cfg_keyring_kind
      ~agent_identity_authapi_base_url ~cached_auth ~allowed_auth_modes ()
  in
  match result with
  | Error e
    when cached_auth <> None && e.ST.kind = "PermissionDenied" ->
      (* WorkspaceDenied with a cached auth reloads as None *)
      Ok None
  | Error e -> Error e
  | Ok auth ->
      Ok
        (match auth with
        | Some auth when config_allows_auth config auth -> Some auth
        | _ -> None)

let config_load_auth ~hydration ?getenv config ~enable_codex_api_key_env =
  config_load_auth_with_cached ~hydration ?getenv config
    ~enable_codex_api_key_env ~allowed_auth_modes:None ~cached_auth:None

(* ---------- enforce_login_restrictions ---------- *)

let logout_with_message ~codex_home ~message ~store_mode ~keyring_kind =
  let removal =
    logout_all_stores ~codex_home ~store_mode ~keyring_kind ~grants:None
  in
  let error_message =
    match removal with
    | Ok _ -> message
    | Error e ->
        message ^ ". Failed to remove stored credentials: " ^ e.message
  in
  Error (other_error error_message)

let enforce_login_restrictions_with_agent_identity_authapi_base_url ~hydration
    ?(getenv = Sys.getenv_opt) config ~agent_identity_authapi_base_url =
  if
    config.cfg_forced_login_method = None
    && config.cfg_forced_workspace_id = None
  then Ok ()
  else
    match
      load_auth ~hydration ~getenv ~codex_home:config.cfg_codex_home
        ~enable_codex_api_key_env:true ~store_mode:config.cfg_store_mode
        ~allowed_login_methods:None ~forced_workspace_id:None
        ~chatgpt_base_url:config.cfg_chatgpt_base_url
        ~keyring_kind:config.cfg_keyring_kind
        ~agent_identity_authapi_base_url ~cached_auth:None
        ~allowed_auth_modes:None ()
    with
    | Error e -> Error e
    | Ok None -> Ok ()
    | Ok (Some auth) -> (
        let method_violation =
          match config.cfg_forced_login_method with
          | None -> None
          | Some required -> (
              match (required, auth_mode auth) with
              | Forced_api, (A.Api_key | A.Bedrock_api_key | A.Bedrock_access_keys)
              | Forced_chatgpt, (A.Chatgpt | A.Chatgpt_auth_tokens | A.Headers
                                | A.Agent_identity | A.Personal_access_token) ->
                  None
              | Forced_api, _ ->
                  Some
                    "API key login is required, but ChatGPT is currently \
                     being used. Logging out."
              | Forced_chatgpt, _ ->
                  Some
                    "ChatGPT login is required, but an API key is currently \
                     being used. Logging out.")
        in
        match method_violation with
        | Some message ->
            logout_with_message ~codex_home:config.cfg_codex_home ~message
              ~store_mode:config.cfg_store_mode
              ~keyring_kind:config.cfg_keyring_kind
        | None -> (
            match config.cfg_forced_workspace_id with
            | None -> Ok ()
            | Some expected -> (
                match auth with
                | Auth_api_key _ | Auth_bedrock_api_key _
                | Auth_bedrock_access_keys _ ->
                    Ok ()
                | _ ->
                    let account_id_result =
                      match auth with
                      | Auth_chatgpt _ | Auth_chatgpt_tokens _ -> (
                          match get_token_data auth with
                          | Ok tokens ->
                              Ok tokens.id_token.chatgpt_account_id
                          | Error e -> Error e)
                      | _ -> Ok (get_account_id auth)
                    in
                    (match account_id_result with
                    | Error e ->
                        logout_with_message
                          ~codex_home:config.cfg_codex_home
                          ~message:
                            (Printf.sprintf
                               "Failed to load ChatGPT credentials while \
                                enforcing workspace restrictions: %s. Logging \
                                out."
                               e.message)
                          ~store_mode:config.cfg_store_mode
                          ~keyring_kind:config.cfg_keyring_kind
                    | Ok account_id ->
                        if
                          match account_id with
                          | Some actual -> List.mem actual expected
                          | None -> false
                        then Ok ()
                        else
                          let message =
                            match account_id with
                            | Some actual ->
                                Printf.sprintf
                                  "Login is restricted to workspace(s) %s, \
                                   but current credentials belong to %s. \
                                   Logging out."
                                  (String.concat ", " expected) actual
                            | None ->
                                Printf.sprintf
                                  "Login is restricted to workspace(s) %s, \
                                   but current credentials lack a workspace \
                                   identifier. Logging out."
                                  (String.concat ", " expected)
                          in
                          logout_with_message
                            ~codex_home:config.cfg_codex_home ~message
                            ~store_mode:config.cfg_store_mode
                            ~keyring_kind:config.cfg_keyring_kind))))

let enforce_login_restrictions ~hydration ?(getenv = Sys.getenv_opt) config =
  let agent_identity_authapi_base_url =
    match
      M.agent_identity_authapi_base_url ~getenv
        ~chatgpt_base_url:config.cfg_chatgpt_base_url ()
    with
    | Ok url -> Some url
    | Error _ -> None
  in
  enforce_login_restrictions_with_agent_identity_authapi_base_url ~hydration
    ~getenv config ~agent_identity_authapi_base_url

(* ---------- token refresh ---------- *)

type refresh_token_error =
  | Refresh_permanent of A.refresh_failed
  | Refresh_transient of io_error
  | Refresh_policy of string

let refresh_error_to_string = function
  | Refresh_permanent failed -> failed.message
  | Refresh_transient e -> e.message
  | Refresh_policy msg -> msg

let refresh_failed_reason = function
  | Refresh_permanent failed -> Some failed.reason
  | Refresh_transient _ | Refresh_policy _ -> None

let permanent_external_auth_error message =
  Refresh_permanent { A.reason = A.Other; message }

let refresh_token_endpoint ?(getenv = Sys.getenv_opt) provenance =
  match getenv A.refresh_token_url_override_env_var with
  | Some url -> url
  | None -> (
      match provenance with
      | Some p -> trim_end_slashes p.A.issuer ^ "/oauth/token"
      | None -> A.refresh_token_url)

let same_account_login (a : A.token_data) (b : A.token_data) =
  a.login_owner_id = b.login_owner_id && a.account_id = b.account_id
  && a.id_token.chatgpt_user_id = b.id_token.chatgpt_user_id

let same_account_grant a b =
  a.A.oauth_provenance = b.A.oauth_provenance && same_account_login a b

let same_login_for_persistence (expected : A.token_data)
    (stored : A.token_data) =
  same_account_login expected stored
  || (expected.login_owner_id <> None && stored.login_owner_id = None
     && stored.account_id = expected.account_id
     && stored.id_token.chatgpt_user_id
        = expected.id_token.chatgpt_user_id
     && stored.refresh_token <> ""
     && stored.refresh_token = expected.refresh_token)

(* persist_managed_chatgpt_agent_identity_record: identity
   metadata may only land on the login that registered it; a
   workspace switch or account change in between fails closed
   instead of attaching the record to the new account, and
   publishing credentials stays the manager's job (the cached
   snapshot only gains the identity field). *)
let persist_managed_chatgpt_agent_identity_record auth record =
  match auth with
  | Auth_chatgpt { chatgpt_state; chatgpt_storage } ->
      ST.with_lock_for_write chatgpt_storage.ST.cs_inner (fun () ->
          match ST.committed_load chatgpt_storage with
          | Error e -> Error e
          | Ok stored -> (
              let previous_tokens =
                match !(chatgpt_state.state_auth) with
                | Some json -> json.A.tokens
                | None -> None
              in
              let stored_tokens =
                match stored with
                | Some json -> json.A.tokens
                | None -> None
              in
              match previous_tokens with
              | Some previous
                when not
                       (match stored_tokens with
                       | Some current ->
                           same_login_for_persistence previous current
                       | None -> false) ->
                  Error
                    (other_error
                       "Account changed during agent identity registration.")
              | _ -> (
                  match stored with
                  | None -> Error (other_error "auth data is not available")
                  | Some stored ->
                      let updated =
                        {
                          stored with
                          A.agent_identity =
                            Some (M.agent_identity_record_to_json record);
                        }
                      in
                      (match
                         ST.committed_compare_and_save chatgpt_storage stored
                           updated
                       with
                      | Error e -> Error e
                      | Ok () ->
                          (match !(chatgpt_state.state_auth) with
                          | Some cached ->
                              chatgpt_state.state_auth :=
                                Some
                                  {
                                    cached with
                                    A.agent_identity = updated.A.agent_identity;
                                  }
                          | None -> ());
                          Ok ()))))
  | _ -> Ok ()

(* ---------- CodexAuth::agent_identity_auth ---------- *)

let stored_managed_chatgpt_agent_identity_record auth account_id =
  match get_current_auth_json auth with
  | Some json -> (
      match json.A.agent_identity with
      | Some material -> (
          match record_of_agent_identity_json material with
          | Some record when record.M.account_id = account_id ->
              Some record
          | _ -> None)
      | None -> None)
  | None -> None

let managed_binding_of_auth auth forced_workspace_id =
  if not (is_chatgpt_auth auth) then None
  else
    match get_token_data auth with
    | Error _ -> None
    | Ok token_data ->
        let forced =
          match forced_workspace_id with
          | Some [ workspace_id ] when workspace_id <> "" ->
              Some workspace_id
          | _ -> None
        in
        let account_id =
          match forced with
          | Some _ as f -> f
          | None -> (
              match token_data.account_id with
              | Some account when account <> "" -> Some account
              | _ -> token_data.id_token.chatgpt_account_id)
        in
        let chatgpt_user_id =
          match token_data.id_token.chatgpt_user_id with
          | Some user when user <> "" -> Some user
          | _ -> None
        in
        (match (account_id, chatgpt_user_id) with
        | Some account_id, Some chatgpt_user_id ->
            Some
              {
                binding_account_id = account_id;
                binding_chatgpt_user_id = chatgpt_user_id;
                binding_email = token_data.id_token.email;
                binding_plan_type =
                  Option.value (account_plan_type auth)
                    ~default:(A.Unknown "unknown");
                binding_is_fedramp = is_fedramp_account auth;
                binding_access_token = token_data.access_token;
              }
        | _ -> None)

let ensure_managed_chatgpt_agent_identity ~hydration auth
    ~authapi_base_url ~forced_workspace_id =
  match managed_binding_of_auth auth forced_workspace_id with
  | None -> Error (other_error "ChatGPT auth is unavailable")
  | Some binding -> (
      let stored =
        match
          stored_managed_chatgpt_agent_identity_record auth
            binding.binding_account_id
        with
        | Some record
          when M.record_matches_managed_chatgpt_binding record
                 ~account_id:binding.binding_account_id
                 ~chatgpt_user_id:binding.binding_chatgpt_user_id ->
            Some record
        | _ -> None
      in
      match stored with
      | Some record -> (
          let should_persist = M.record_needs_task_registration record in
          match
            hydration.register_agent_task ~record ~authapi_base_url
          with
          | Error e ->
              Error
                (classify_bootstrap_io_error
                   ~operation:M.managed_task_registration_operation e)
          | Ok record ->
              if should_persist then
                match
                  persist_managed_chatgpt_agent_identity_record auth record
                with
                | Error e -> Error e
                | Ok () ->
                    Ok
                      (Auth_agent_identity
                         { ai_record = record; ai_authapi_base_url = authapi_base_url })
              else
                Ok
                  (Auth_agent_identity
                     { ai_record = record; ai_authapi_base_url = authapi_base_url }))
      | None -> (
          match
            hydration.register_agent_identity ~binding ~authapi_base_url
          with
          | Error e -> Error e
          | Ok record -> (
              match
                persist_managed_chatgpt_agent_identity_record auth record
              with
              | Error e -> Error e
              | Ok () ->
                  Ok
                    (Auth_agent_identity
                       {
                         ai_record = record;
                         ai_authapi_base_url = authapi_base_url;
                       }))))

(* AgentIdentityAuthPolicy: JwtOnly never registers managed
   identity for ChatGPT auth; non-ChatGPT modes yield None;
   an existing agent-identity auth is itself. *)
let agent_identity_auth ~hydration auth ~policy
    ~agent_identity_authapi_base_url ~forced_workspace_id =
  match auth with
  | Auth_agent_identity _ -> Ok (Some auth)
  | Auth_chatgpt _ ->
      if policy = M.Jwt_only then Ok None
      else
        (match
           M.require_agent_identity_authapi_base_url
             agent_identity_authapi_base_url
         with
        | Error msg -> Error (other_error msg)
        | Ok authapi_base_url -> (
            match
              ensure_managed_chatgpt_agent_identity ~hydration auth
                ~authapi_base_url ~forced_workspace_id
            with
            | Ok agent_auth -> Ok (Some agent_auth)
            | Error e -> Error e))
  | Auth_api_key _ | Auth_chatgpt_tokens _ | Auth_headers _
  | Auth_personal_access_token _ | Auth_bedrock_api_key _
  | Auth_bedrock_access_keys _ ->
      Ok None

type refresh_response = {
  rr_id_token : string option;
  rr_access_token : string option;
  rr_refresh_token : string option;
}

let persist_rotation storage expected provenance response =
  let matches auth =
    ST.resolved_mode auth = A.Chatgpt
    &&
    match auth.A.tokens with
    | Some tokens ->
        same_login_for_persistence expected tokens
        && tokens.refresh_token = expected.refresh_token
        && tokens.access_token = expected.access_token
    | None -> false
  in
  ST.committed_rotate_grant storage matches (fun auth ->
      match auth.A.tokens with
      | None -> Error (other_error "Token data is not available.")
      | Some tokens ->
          let tokens = { tokens with oauth_provenance = provenance } in
          let* tokens =
            match response.rr_id_token with
            | None -> Ok tokens
            | Some id_jwt -> (
                match A.parse_chatgpt_jwt_claims id_jwt with
                | Ok id_token -> Ok { tokens with id_token }
                | Error msg -> Error (other_error msg))
          in
          let tokens =
            match response.rr_access_token with
            | Some access_token -> { tokens with access_token }
            | None -> tokens
          in
          let tokens =
            match response.rr_refresh_token with
            | Some refresh_token -> { tokens with refresh_token }
            | None -> tokens
          in
          Ok
            {
              auth with
              A.tokens = Some tokens;
              last_refresh = Some (Unix.gettimeofday ());
            })

let persist_tokens storage expected provenance response =
  match persist_rotation storage expected provenance response with
  | Error e -> Error e
  | Ok (updated, true) -> Ok updated
  | Ok (_, false) ->
      Error (other_error "Account credentials changed during refresh.")

let request_chatgpt_token_refresh ~send ~refresh_token ~endpoint ~client_id
    ~reason =
  let decode body =
    (* RefreshResponse is a serde struct: a non-object body or a
       duplicated known field fails the whole response instead
       of merging as an empty rotation *)
    match J.of_string body with
    | Error _ -> Error `Invalid
    | Ok (J.Obj fields)
      when List.exists
             (fun name ->
               List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
             [ "id_token"; "access_token"; "refresh_token" ] ->
        Error `Invalid
    | Ok (J.Obj _ as j) ->
        let opt_string name =
          match J.get name j with
          | None | Some J.Null -> Ok None
          | Some (J.Str s) -> Ok (Some s)
          | Some _ -> Error `Invalid
        in
        (match
           ( opt_string "id_token",
             opt_string "access_token",
             opt_string "refresh_token" )
         with
        | Ok id_token, Ok access_token, Ok refresh_token ->
            Ok
              {
                rr_id_token = id_token;
                rr_access_token = access_token;
                rr_refresh_token = refresh_token;
              }
        | _ -> Error `Invalid)
    | Ok _ -> Error `Invalid
  in
  match
    LF.oauth_refresh ~send
      ~endpoint:(LF.chatgpt_refresh_endpoint ~url:endpoint ~client_id)
      ~refresh_token ~resource:None ~refresh_reason:(Some reason) ~decode
  with
  | Ok response -> Ok response
  | Error exchange_error -> (
      match LF.classify_refresh_exchange_error exchange_error with
      | LF.Refresh_policy_denied msg -> Error (Refresh_policy msg)
      | LF.Refresh_permanent failed -> Error (Refresh_permanent failed)
      | LF.Refresh_transient msg ->
          Error (Refresh_transient (other_error msg)))

let refresh_saved_oauth ~send ?getenv (tokens : A.token_data) reason =
  let endpoint =
    match getenv with
    | Some getenv -> refresh_token_endpoint ~getenv tokens.oauth_provenance
    | None -> refresh_token_endpoint tokens.oauth_provenance
  in
  let client_id =
    match tokens.oauth_provenance with
    | Some p -> p.client_id
    | None -> (
        (* the client-id override rides the injected environment,
           like the endpoint override above; reading the process
           environment here would refresh against a staging
           endpoint with the production client id *)
        match getenv with
        | Some getenv -> A.oauth_client_id ~getenv ()
        | None -> A.oauth_client_id ())
  in
  match
    request_chatgpt_token_refresh ~send ~refresh_token:tokens.refresh_token
      ~endpoint ~client_id ~reason
  with
  | Error e -> Error e
  | Ok response ->
      let provenance =
        match tokens.oauth_provenance with
        | Some p
          when endpoint = trim_end_slashes p.issuer ^ "/oauth/token" ->
            Some p
        | _ -> None
      in
      Ok (response, provenance)

let proactive_refresh_reason auth =
  match auth with
  | Auth_chatgpt { chatgpt_state; _ } -> (
      match !(chatgpt_state.state_auth) with
      | None -> None
      | Some json -> (
          (* a parseable expiry decides alone: a fresh access
             token never falls through to the scheduled arm,
             however stale last_refresh is *)
          let expiry_decision =
            match json.tokens with
            | Some tokens -> (
                match A.parse_jwt_expiration tokens.access_token with
                | Ok (Some expires_at) ->
                    Some
                      (if
                         Int64.to_float expires_at
                         <= Unix.gettimeofday ()
                            +. float_of_int
                                 (A.chatgpt_access_token_refresh_window_minutes
                                 * 60)
                       then Some A.Refresh_proactive_expiry
                       else None)
                | _ -> None)
            | None -> None
          in
          match expiry_decision with
          | Some reason -> reason
          | None -> (
              match json.last_refresh with
              | Some last_refresh
                when last_refresh
                     < Unix.gettimeofday ()
                       -. float_of_int (A.token_refresh_interval_days * 86400)
                ->
                  Some A.Refresh_scheduled
              | _ -> None)))
  | _ -> None

let registry =
  [
    "from_auth_dot_json";
    "from_agent_identity_jwt";
    "from_personal_access_token";
    "is_external_chatgpt_tokens";
    "get_token_data";
    "get_token";
    "get_account_id";
    "is_fedramp_account";
    "get_chatgpt_account_user_id";
    "create_dummy_chatgpt_auth_for_testing";
    "from_external_chatgpt_tokens";
    "from_api_key";
    "read_openai_api_key_from_env";
    "read_codex_api_key_from_env";
    "read_codex_access_token_from_env";
    "logout";
    "logout_with_revoke";
    "login_with_api_key";
    "login_with_access_token";
    "login_with_chatgpt_auth_tokens";
    "save_auth";
    "load_auth_dot_json";
    "is_login_method_allowed";
    "effective_chatgpt_workspaces";
    "validate";
    "allows_auth";
    "load_auth";
    "load_auth_with_modes";
    "load_auth_with_cached_auth";
    "allowed_login_methods";
    "enforce_login_restrictions";
    "persist_tokens";
    "persist_rotation";
    "refresh_saved_oauth";
    "request_chatgpt_token_refresh";
    "classify_refresh_token_failure";
    "refresh_token_endpoint";
    "from_external_access_token";
    "resolved_mode";
    "has_next";
  ]

let registry_count = List.length registry
