(* Completeness deepening round 30 (2026-12-25): model-provider
   auth/request execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as header
   shaping over supplied state: auth.rs whole (ProviderAuthContext,
   ProviderAuthScope, AgentIdentitySessionFallback,
   ResolvedProviderAuth + for_runtime/auth_owner/bind/validate,
   agent-identity/header/auth-manager/unauthenticated providers
   with refresh_after_unauthorized, auth_manager_for_provider,
   resolve_provider_auth{,_for_scope} with the bootstrap
   fallback ladder, bearer_auth_for_provider, uses_fedramp_api_key,
   auth_provider_for_request, observe_auth_selection,
   auth_provider_from_auth{,_manager}), bearer_auth_provider.rs,
   combined_auth.rs whole, gateway_auth.rs + gateway_export.rs
   whole, shared_state.rs whole (weak caches), client_auth.rs
   whole, request_preparation.rs whole, workspace_routing.rs
   whole, models_identity.rs whole, capabilities.rs
   remove_persistent_effort, chatgpt_base_url.rs whole.
   Host seams are records for the auth manager / runtime auth /
   OAuth session manager exactly where upstream holds those
   Arcs; header application, composition, caching, identity
   digest and routing mutation execute for real.  Credential
   values stay in-process.  Overlap registered only: signing
   from Codex_agent_identity, provider-info validation/delivery
   from Codex_provider_info, runtime destination classification
   from Codex_http_client/Codex_runtime_auth, credential-export
   runner from Codex_auth_modes; nothing replaced. *)

module Info = Codex_provider_info
module M = Codex_auth_modes
module A = Codex_auth
module H = Codex_http_client
module RA = Codex_runtime_auth

let registry_count = 56
let codex_provider_auth_request_execution_registry_count = registry_count

(* ---------- http::HeaderMap semantics ---------- *)

type headers = (string * string) list

let header_name_eq a b = String.lowercase_ascii a = String.lowercase_ascii b

let headers_get headers name =
  List.find_map
    (fun (k, v) -> if header_name_eq k name then Some v else None)
    headers

let headers_contains headers name = headers_get headers name <> None

(* HeaderMap::insert replaces every existing value, keeping the
   position of the first replaced entry. *)
let headers_insert headers name value =
  let rec go inserted = function
    | [] -> if inserted then [] else [ (name, value) ]
    | (k, _) :: rest when header_name_eq k name ->
        if inserted then go true rest else (name, value) :: go true rest
    | pair :: rest -> pair :: go inserted rest
  in
  go false headers

(* HeaderMap::extend appends, it does not replace: duplicate
   names coexist and get() returns the first. *)
let headers_extend headers extra = headers @ extra

let headers_remove headers name =
  let removed = headers_get headers name in
  (List.filter (fun (k, _) -> not (header_name_eq k name)) headers, removed)

(* HeaderValue::from_str: visible ASCII, space, tab and obs-text. *)
let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))
    value

let headers_insert_valid headers name value =
  if valid_header_value value then headers_insert headers name value
  else headers

(* ---------- codex-api AuthProvider / AuthError ---------- *)

type auth_error = Auth_build of string | Auth_transient of string

let auth_error_message = function
  | Auth_build m | Auth_transient m -> m

type auth_header_telemetry = {
  telemetry_agent_id : string option;
  telemetry_task_id : string option;
}

type auth_provider = {
  add_auth_headers : headers -> (headers, auth_error) result;
  apply_auth_headers : headers -> (headers, auth_error) result;
  refresh_after_unauthorized : headers -> bool;
  auth_header_telemetry : unit -> (auth_header_telemetry, auth_error) result;
}

let default_telemetry () =
  Ok { telemetry_agent_id = None; telemetry_task_id = None }

let make_auth_provider ?apply ?refresh ?telemetry add =
  {
    add_auth_headers = add;
    apply_auth_headers =
      (match apply with Some f -> f | None -> fun h -> add h);
    refresh_after_unauthorized =
      (match refresh with Some f -> f | None -> fun _ -> false);
    auth_header_telemetry =
      (match telemetry with Some f -> f | None -> default_telemetry);
  }

let to_auth_headers provider = provider.add_auth_headers []

(* ---------- CodexAuth predicates (login manager.rs) ---------- *)

let auth_is_api_key = function M.Api_key_auth _ -> true | _ -> false

let auth_is_chatgpt auth = A.has_chatgpt_account (M.codex_auth_mode auth)

let auth_uses_codex_backend auth =
  A.uses_codex_backend (M.codex_auth_mode auth)

let auth_is_fedramp = function
  | M.Api_key_auth auth -> M.is_fedramp_api_key auth.M.api_key
  | M.Headers_auth _ -> false
  | M.Agent_identity_auth record -> record.chatgpt_account_is_fedramp
  | M.Personal_access_token_auth pat -> pat.pat_chatgpt_account_is_fedramp
  | M.Chatgpt_auth tokens | M.Chatgpt_auth_tokens_auth tokens ->
      tokens.A.id_token.A.chatgpt_account_is_fedramp
  | M.Bedrock_api_key_auth _ | M.Bedrock_access_keys_auth _ -> false

let auth_account_email = function
  | M.Headers_auth _ -> None
  | M.Agent_identity_auth record -> record.email
  | M.Personal_access_token_auth pat -> pat.pat_email
  | M.Chatgpt_auth tokens | M.Chatgpt_auth_tokens_auth tokens ->
      tokens.A.id_token.A.email
  | M.Api_key_auth _ | M.Bedrock_api_key_auth _
  | M.Bedrock_access_keys_auth _ ->
      None

(* account_plan_type: token-backed ChatGPT always yields a plan
   (Unknown when the claim is absent); Headers/ApiKey/Bedrock
   yield None.  Represented by its raw spelling. *)
let auth_account_plan_type = function
  | M.Headers_auth _ | M.Api_key_auth _ | M.Bedrock_api_key_auth _
  | M.Bedrock_access_keys_auth _ ->
      None
  | M.Agent_identity_auth record -> Some record.plan_type
  | M.Personal_access_token_auth pat -> Some pat.pat_chatgpt_plan_type
  | M.Chatgpt_auth tokens | M.Chatgpt_auth_tokens_auth tokens ->
      Some
        (Option.value
           (A.id_token_plan_raw tokens.A.id_token)
           ~default:"unknown")

let auth_is_workspace_account auth =
  match auth_account_plan_type auth with
  | Some plan ->
      A.known_plan_is_workspace_account
        (match A.plan_type_of_raw plan with
        | A.Known known -> known
        | A.Unknown _ -> A.Free)
      && (match A.plan_type_of_raw plan with
         | A.Known _ -> true
         | A.Unknown _ -> false)
  | None -> false

let auth_mode_debug auth =
  match M.codex_auth_mode auth with
  | A.Api_key -> "ApiKey"
  | A.Chatgpt -> "Chatgpt"
  | A.Chatgpt_auth_tokens -> "ChatgptAuthTokens"
  | A.Headers -> "Headers"
  | A.Agent_identity -> "AgentIdentity"
  | A.Personal_access_token -> "PersonalAccessToken"
  | A.Bedrock_api_key -> "BedrockApiKey"
  | A.Bedrock_access_keys -> "BedrockAccessKeys"

(* ---------- bearer_auth_provider.rs ---------- *)

type bearer_auth_provider = {
  bearer_token : string option;
  bearer_account_id : string option;
  bearer_is_fedramp : bool;
}

let bearer_new token =
  {
    bearer_token = Some token;
    bearer_account_id = None;
    bearer_is_fedramp = M.is_fedramp_api_key token;
  }

let bearer_for_test token account_id =
  {
    bearer_token = token;
    bearer_account_id = account_id;
    bearer_is_fedramp = false;
  }

(* Invalid header values are silently skipped, never an error. *)
let bearer_add_headers bearer headers =
  let headers =
    match bearer.bearer_token with
    | Some token ->
        headers_insert_valid headers "authorization" ("Bearer " ^ token)
    | None -> headers
  in
  let headers =
    match bearer.bearer_account_id with
    | Some account_id ->
        headers_insert_valid headers H.chatgpt_account_id_header account_id
    | None -> headers
  in
  let headers =
    if bearer.bearer_is_fedramp then
      headers_insert headers "X-OpenAI-Fedramp" "true"
    else headers
  in
  Ok headers

let bearer_auth_provider bearer =
  make_auth_provider (bearer_add_headers bearer)

let unauthenticated_auth_provider () =
  make_auth_provider (fun headers -> Ok headers)

(* ---------- agent-identity / header providers ---------- *)

type agent_identity_telemetry = { agent_id : string; task_id : string }

let agent_identity_telemetry_of (record : M.agent_identity_record) =
  {
    agent_id = record.agent_runtime_id;
    task_id = Option.value record.task_id ~default:"";
  }

let agent_identity_auth_provider (record : M.agent_identity_record) =
  make_auth_provider
    ~telemetry:(fun () ->
      let t = agent_identity_telemetry_of record in
      Ok
        {
          telemetry_agent_id = Some t.agent_id;
          telemetry_task_id = Some t.task_id;
        })
    (fun headers ->
      let headers =
        match record.task_id with
        | Some task_id -> (
            match
              Codex_agent_identity.authorization_header_for_agent_task
                {
                  Codex_agent_identity.agent_runtime_id =
                    record.agent_runtime_id;
                  private_key_pkcs8_base64 = record.agent_private_key;
                }
                ~task_id
            with
            | Ok value -> headers_insert_valid headers "authorization" value
            | Error _ -> headers)
        | None -> headers
      in
      let headers =
        headers_insert_valid headers H.chatgpt_account_id_header
          record.account_id
      in
      let headers =
        if record.chatgpt_account_is_fedramp then
          headers_insert headers "X-OpenAI-Fedramp" "true"
        else headers
      in
      Ok headers)

let header_auth_provider auth_headers =
  (* extend: caller values stay, auth values append. *)
  make_auth_provider (fun headers -> Ok (headers_extend headers auth_headers))

let bedrock_unsupported_message =
  "Bedrock API key auth is only supported by the Amazon Bedrock model \
   provider"

(* auth_provider_from_auth: Bedrock arms are unreachable! upstream. *)
let auth_provider_from_auth auth =
  match auth with
  | M.Agent_identity_auth record -> agent_identity_auth_provider record
  | M.Headers_auth auth_headers -> header_auth_provider auth_headers
  | M.Bedrock_api_key_auth _ | M.Bedrock_access_keys_auth _ ->
      failwith bedrock_unsupported_message
  | M.Api_key_auth _ | M.Chatgpt_auth _ | M.Chatgpt_auth_tokens_auth _
  | M.Personal_access_token_auth _ ->
      let token =
        match M.codex_auth_get_token auth with Ok t -> Some t | Error _ -> None
      in
      bearer_auth_provider
        {
          bearer_token = token;
          bearer_account_id = M.codex_auth_account_id auth;
          bearer_is_fedramp = auth_is_fedramp auth;
        }

(* ---------- auth manager host record ---------- *)

(* The AuthManager Arc upstream holds: cached/auth snapshots,
   refresh-failure lookup, owner identity, unauthorized
   recovery, agent-identity bootstrap, runtime config key. *)
type auth_owner = { owner_id : string; owner_oauth : string list }

let auth_owner_with_oauth owner oauth = { owner with owner_oauth = oauth }

type refresh_outcome =
  | Refresh_ok
  | Refresh_policy_error
  | Refresh_other_error

type agent_identity_bootstrap_error =
  | Bootstrap_unavailable of {
      operation : string;
      attempts : int;
      message : string;
    }
  | Bootstrap_other of string

type auth_manager = {
  manager_id : int;
  auth_cached : unit -> M.codex_auth option;
  auth : unit -> M.codex_auth option;
  refresh_failure_for_auth : M.codex_auth -> bool;
  auth_owner_for : M.codex_auth -> auth_owner option;
  auth_owner : unit -> auth_owner;
  unauthorized_has_next : unit -> bool;
  refresh_token_if_unchanged : M.codex_auth -> refresh_outcome;
  agent_identity_auth :
    M.agent_identity_auth_policy ->
    string ->
    (M.agent_identity_record option, agent_identity_bootstrap_error) result;
  runtime_config_key : string;
  codex_home : string;
  reload_with_cached_auth : unit -> (unit, string) result;
  auth_change_state : unit -> (int64 * int64) option;
  (* AuthManager agent-identity bootstrap failure cooldown,
     keyed by account id: (account, deadline, error).  Shared
     across sessions on the same manager. *)
  bootstrap_cooldown :
    (string * float * agent_identity_bootstrap_error) option ref;
  has_external_auth : bool;
}

let next_manager_id = ref 0

let make_auth_manager ?(auth_cached = fun () -> None)
    ?auth ?(refresh_failure_for_auth = fun _ -> false)
    ?(auth_owner_for = fun _ -> None)
    ?(auth_owner = fun () -> { owner_id = ""; owner_oauth = [] })
    ?(unauthorized_has_next = fun () -> false)
    ?(refresh_token_if_unchanged = fun _ -> Refresh_ok)
    ?(agent_identity_auth = fun _ _ -> Ok None)
    ?(runtime_config_key = "") ?(codex_home = "")
    ?(reload_with_cached_auth = fun () -> Ok ())
    ?(auth_change_state = fun () -> None) ?(has_external_auth = false) () =
  incr next_manager_id;
  {
    manager_id = !next_manager_id;
    auth_cached;
    auth = (match auth with Some f -> f | None -> auth_cached);
    refresh_failure_for_auth;
    auth_owner_for;
    auth_owner;
    unauthorized_has_next;
    refresh_token_if_unchanged;
    agent_identity_auth;
    runtime_config_key;
    codex_home;
    reload_with_cached_auth;
    auth_change_state;
    bootstrap_cooldown = ref None;
    has_external_auth;
  }

(* AuthManagerAuthProvider: headers always from the current
   snapshot, scoped to the expected identity. *)
let auth_manager_is_expected manager expected expected_api_owner auth =
  if auth_is_api_key expected then
    auth_is_api_key auth
    &&
    match expected_api_owner with
    | Some owner -> manager.auth_owner_for auth = Some owner
    | None -> false
  else
    auth_uses_codex_backend auth
    && M.codex_auth_account_id auth = M.codex_auth_account_id expected
    && M.codex_auth_chatgpt_user_id auth
       = M.codex_auth_chatgpt_user_id expected
    && auth_is_workspace_account auth = auth_is_workspace_account expected

let auth_provider_from_auth_manager manager expected =
  let expected_api_owner =
    if auth_is_api_key expected then manager.auth_owner_for expected
    else None
  in
  let current () =
    match manager.auth_cached () with
    | Some auth
      when auth_manager_is_expected manager expected expected_api_owner auth ->
        Some auth
    | _ -> None
  in
  let unavailable =
    Auth_transient "managed authentication is unavailable"
  in
  make_auth_provider
    ~apply:(fun headers ->
      match manager.auth () with
      | Some auth
        when auth_manager_is_expected manager expected expected_api_owner
               auth -> (
          match to_auth_headers (auth_provider_from_auth auth) with
          | Ok auth_headers -> Ok (headers_extend headers auth_headers)
          | Error e -> Error e)
      | _ -> Error unavailable)
    ~refresh:(fun rejected ->
      match current () with
      | None -> false
      | Some auth -> (
          match to_auth_headers (auth_provider_from_auth auth) with
          | Error _ -> false
          | Ok current_headers ->
              if current_headers = [] then false
              else if
                List.exists
                  (fun (name, value) -> headers_get rejected name <> Some value)
                  current_headers
                && not (manager.refresh_failure_for_auth auth)
              then true
              else if not (manager.unauthorized_has_next ()) then false
              else
                let result = manager.refresh_token_if_unchanged auth in
                (match current () with
                | None -> false
                | Some refreshed ->
                    if manager.refresh_failure_for_auth refreshed then false
                    else
                      (match
                         to_auth_headers (auth_provider_from_auth refreshed)
                       with
                      | Error _ -> false
                      | Ok refreshed_headers ->
                          refreshed_headers <> []
                          && refreshed_headers <> current_headers
                          && result <> Refresh_policy_error))))
    (fun headers ->
      match current () with
      | None -> Error unavailable
      | Some auth ->
          (auth_provider_from_auth auth).add_auth_headers headers)

(* ---------- ResolvedProviderAuth ---------- *)

type runtime_selection = {
  runtime_credential : M.codex_auth;
  runtime_auth_provider : auth_provider;
  runtime_owner : auth_owner;
  runtime_id : string;
  runtime_generation : int64;
  runtime_source_generation : int64;
  runtime_actor_headers : headers;
  runtime_bind_factory : string -> (string, auth_error) result;
  runtime_bind_pool : string -> (string, auth_error) result;
}

type resolved_provider_auth = {
  credential : M.codex_auth option;
  auth : auth_provider;
  agent_identity_telemetry : agent_identity_telemetry option;
  runtime : runtime_selection option;
  oauth_bindings : string list;
}

let resolved_new auth =
  {
    credential = None;
    auth;
    agent_identity_telemetry = None;
    runtime = None;
    oauth_bindings = [];
  }

let resolved_for_runtime selected =
  {
    credential = Some selected.runtime_credential;
    auth = selected.runtime_auth_provider;
    agent_identity_telemetry = None;
    runtime = Some selected;
    oauth_bindings = [];
  }

let resolved_for_agent_identity record =
  {
    credential = None;
    auth = agent_identity_auth_provider record;
    agent_identity_telemetry = Some (agent_identity_telemetry_of record);
    runtime = None;
    oauth_bindings = [];
  }

let resolved_auth_owner resolved primary =
  let owner =
    match resolved.runtime with
    | Some selected -> Some selected.runtime_owner
    | None -> primary
  in
  match owner with
  | None -> None
  | Some owner ->
      Some (auth_owner_with_oauth owner resolved.oauth_bindings)

let resolved_bind_http_client_factory resolved factory =
  match resolved.runtime with
  | Some selected -> selected.runtime_bind_factory factory
  | None -> Ok factory

let resolved_bind_http_client_pool resolved pool =
  match resolved.runtime with
  | Some selected -> selected.runtime_bind_pool pool
  | None -> Ok pool

let resolved_validate_headers resolved hdrs =
  match resolved.runtime with
  | None -> Ok ()
  | Some selected ->
      (* validate_runtime_selectors over the actor's selectors:
         configured selectors must match the registered runtime. *)
      let check name =
        match
          (headers_get hdrs name, headers_get selected.runtime_actor_headers name)
        with
        | Some value, expected when Some value <> expected ->
            Error
              (Printf.sprintf
                 "configured %s does not match the registered runtime" name)
        | _ -> Ok ()
      in
      let ( >>= ) = Result.bind in
      (* validate_runtime_selectors: a ChatGPT actor pins account
         and forbids organization/project selectors; a platform
         actor pins organization and forbids the account
         selector, while project access is authorized by the
         backend per request and is not pinned here. *)
      if headers_get selected.runtime_actor_headers
           H.chatgpt_account_id_header <> None
      then
        check H.chatgpt_account_id_header >>= fun () ->
        check H.openai_organization_header >>= fun () ->
        check H.openai_project_header
      else
        check H.chatgpt_account_id_header >>= fun () ->
        check H.openai_organization_header

(* ---------- scope / fallback / telemetry observation ---------- *)

type agent_identity_session_fallback = { engaged : bool ref }

let fallback_new () = { engaged = ref false }
let fallback_is_engaged fallback = !(fallback.engaged)

let fallback_engage fallback =
  let was = !(fallback.engaged) in
  fallback.engaged := true;
  not was

type provider_auth_scope = {
  agent_identity_policy : M.agent_identity_auth_policy;
  session_source : string;
  agent_identity_session_fallback : agent_identity_session_fallback;
}

type runtime_auth_mode = Dual_header | Assertion_only

let runtime_auth_mode_label = function
  | None -> "ordinary"
  | Some Dual_header -> "dual_header"
  | Some Assertion_only -> "assertion_only"

let auth_selection_records : (string * string * string) list ref = ref []

(* observe_auth_selection: bounded labels, result unchanged. *)
let observe_auth_selection mode operation selection =
  let result = selection () in
  auth_selection_records :=
    ( runtime_auth_mode_label mode,
      operation,
      if Result.is_ok result then "success" else "error" )
    :: !auth_selection_records;
  result

(* ---------- resolve_provider_auth family ---------- *)

let bearer_auth_for_provider (info : Info.t) =
  match Info.api_key info with
  | Error e -> Error e
  | Ok (Some key) -> Ok (Some (bearer_new key))
  | Ok None -> (
      match info.experimental_bearer_token with
      | Some token -> Ok (Some (bearer_new token))
      | None -> Ok None)

let resolve_provider_auth auth (info : Info.t) =
  match bearer_auth_for_provider info with
  | Error e -> Error e
  | Ok (Some bearer) -> Ok (bearer_auth_provider bearer)
  | Ok None ->
      if (not info.requires_openai_auth) && info.auth = None then
        Ok (unauthenticated_auth_provider ())
      else
        (match auth with
        | Some (M.Bedrock_api_key_auth _ | M.Bedrock_access_keys_auth _) ->
            Error bedrock_unsupported_message
        | Some auth -> Ok (auth_provider_from_auth auth)
        | None -> Ok (unauthenticated_auth_provider ()))

let should_bootstrap_chatgpt_agent_identity policy auth =
  policy = M.Chatgpt_auth_policy
  && (match auth with Some (M.Chatgpt_auth _) -> true | _ -> false)

let bootstrap_warnings : string list ref = ref []

let resolve_provider_auth_for_scope manager auth (info : Info.t) scope =
  match auth with
  | Some (M.Agent_identity_auth record) ->
      Ok (resolved_for_agent_identity record)
  | _ ->
      let plain () =
        Result.map resolved_new (resolve_provider_auth auth info)
      in
      if
        (not
           (should_bootstrap_chatgpt_agent_identity
              scope.agent_identity_policy auth))
        || fallback_is_engaged scope.agent_identity_session_fallback
      then plain ()
      else
        (match manager with
        | None -> plain ()
        | Some manager -> (
            let account_id =
              match auth with
              | Some auth -> M.codex_auth_account_id auth
              | None -> None
            in
            let cooldown_error =
              match (!(manager.bootstrap_cooldown), account_id) with
              | Some (account, deadline, error), Some current
                when account = current && Unix.gettimeofday () < deadline ->
                  Some error
              | _ -> None
            in
            let result =
              match cooldown_error with
              | Some error -> Error error
              | None ->
                  let result =
                    manager.agent_identity_auth scope.agent_identity_policy
                      scope.session_source
                  in
                  (match (result, account_id) with
                  | Error (Bootstrap_unavailable _ as error), Some account ->
                      manager.bootstrap_cooldown :=
                        Some
                          ( account,
                            Unix.gettimeofday ()
                            +. float_of_int
                                 M.agent_identity_bootstrap_failure_cooldown_seconds,
                            error )
                  | _ -> manager.bootstrap_cooldown := None);
                  result
            in
            match result with
            | Ok (Some record) -> Ok (resolved_for_agent_identity record)
            | Ok None -> plain ()
            | Error
                (Bootstrap_unavailable { operation; attempts; message }) ->
                let newly =
                  fallback_engage scope.agent_identity_session_fallback
                in
                bootstrap_warnings :=
                  Printf.sprintf
                    "agent identity bootstrap unavailable; using ChatGPT \
                     bearer for this session operation=%s attempts=%d \
                     newly_engaged=%b error=%s"
                    operation attempts newly message
                  :: !bootstrap_warnings;
                plain ()
            | Error (Bootstrap_other message) -> Error message))

(* uses_fedramp_api_key: command auth retains configured routing. *)
let uses_fedramp_api_key auth (info : Info.t) =
  if (not (Info.is_openai info)) || Info.has_command_auth info then Ok false
  else
    match bearer_auth_for_provider info with
    | Error e -> Error e
    | Ok (Some bearer) -> Ok bearer.bearer_is_fedramp
    | Ok None ->
        Ok
          (info.requires_openai_auth
          && (match auth with Some (M.Api_key_auth _) -> true | _ -> false)
          && Option.fold ~none:false ~some:auth_is_fedramp auth)

(* auth_provider_for_request: runtime selection host seam. *)
let auth_provider_for_request auth runtime hdrs ~select_runtime =
  observe_auth_selection
    (Option.map snd runtime)
    "request"
    (fun () ->
      match runtime with
      | Some (_, _mode) -> (
          match select_runtime auth hdrs with
          | Ok selected -> Ok (resolved_for_runtime selected)
          | Error e -> Error e)
      | None ->
          Ok
            {
              (resolved_new (auth_provider_from_auth auth)) with
              credential = Some auth;
            })

(* ---------- gateway_export.rs ---------- *)

type gateway_export = {
  export_command : Info.credential_export_config;
  export_cached : string option ref;
  export_mutex : Mutex.t;
  export_run : Info.credential_export_config -> (string, string) result;
  export_permit : unit -> (unit, string) result;
}

let gateway_export_new ?run ?(permit = fun () -> Ok ()) command =
  {
    export_command = command;
    export_cached = ref None;
    export_mutex = Mutex.create ();
    export_run =
      (match run with
      | Some f -> f
      | None -> fun cfg -> M.run_credential_export ~provider:"Gateway" cfg);
    export_permit = permit;
  }

let gateway_export_invalidate export =
  Mutex.lock export.export_mutex;
  export.export_cached := None;
  Mutex.unlock export.export_mutex

(* token(): single-flight under the lock; permit failure is
   Fatal, export failure InvalidRequest, output must be one
   ASCII-graphic token after trim. *)
let gateway_export_token export =
  Mutex.lock export.export_mutex;
  let finish result =
    Mutex.unlock export.export_mutex;
    result
  in
  match !(export.export_cached) with
  | Some token -> finish (Ok token)
  | None -> (
      match export.export_permit () with
      | Error e -> finish (Error ("Fatal: " ^ e))
      | Ok () -> (
          match export.export_run export.export_command with
          | Error e -> finish (Error e)
          | Ok output ->
              let token = String.trim output in
              if
                token = ""
                || not
                     (String.for_all
                        (fun c -> c > ' ' && c < '\x7f')
                        token)
                || not (M.valid_utf8 output)
              then
                finish
                  (Error
                     "Gateway credential export must print one access token")
              else begin
                export.export_cached := Some token;
                finish (Ok token)
              end))

(* ---------- gateway_auth.rs ---------- *)

type gateway_session = {
  session_resolve_bound :
    bool -> (string * (unit -> bool), string) result;
  session_id : string;
  (* session.binding(): generation-scoped identity; logout or
     revocation changes it, so queued work keyed on the owner is
     invalidated. *)
  session_binding : unit -> string;
}

type gateway_sign_in = {
  sign_in_session : gateway_session;
  sign_in_deliveries : Info.gateway_oauth_delivery list;
}

type gateway_credential_source =
  | Gateway_export_source of gateway_export * Info.gateway_oauth_delivery
  | Gateway_oauth_source of gateway_sign_in list

type gateway_auth_manager = {
  gateway_source : gateway_credential_source;
  gateway_allow_interactive : bool;
}

type gateway_headers = {
  gateway_header_list : headers;
  gateway_bindings : (unit -> bool) list;
  gateway_binding_ids : string list;
}

let gateway_headers_check_sessions resolved =
  if List.exists (fun is_current -> not (is_current ())) resolved.gateway_bindings
  then Error "Gateway sign-in changed. Please retry the request."
  else Ok ()

type provider_unauthorized_recovery = Not_configured | Recovered

let gateway_prepare_retry manager =
  match manager.gateway_source with
  | Gateway_export_source (export, _) ->
      gateway_export_invalidate export;
      Recovered
  | Gateway_oauth_source _ -> Not_configured

let gateway_oauth_sessions manager =
  match manager.gateway_source with
  | Gateway_oauth_source sign_ins ->
      List.map (fun s -> s.sign_in_session) sign_ins
  | Gateway_export_source _ -> []

let gateway_without_interactive_login manager =
  { manager with gateway_allow_interactive = false }

(* gateway_auth_error classification. *)
let gateway_auth_error message =
  let starts prefix =
    String.length message >= String.length prefix
    && String.sub message 0 (String.length prefix) = prefix
  in
  if
    message = "login required" || message = "device login required"
    || starts "Gateway sign-in required"
  then "GatewayLoginRequired: " ^ message
  else if
    message = "login in progress"
    || starts "Another sign-in for this credential is in progress"
  then message
  else
    "Gateway OAuth authentication failed; check the gateway configuration \
     and credential store."

let gateway_resolve_headers manager =
  let push_delivery acc token delivery =
    match acc with
    | Error e -> Error e
    | Ok hdrs -> (
        match Info.gateway_delivery_header delivery token with
        | Ok pair -> Ok (hdrs @ [ pair ])
        | Error e -> Error e)
  in
  let result =
    match manager.gateway_source with
    | Gateway_export_source (export, delivery) -> (
        match gateway_export_token export with
        | Error e -> Error e
        | Ok token -> (
            match push_delivery (Ok []) token delivery with
            | Ok hdrs -> Ok { gateway_header_list = hdrs; gateway_bindings = []; gateway_binding_ids = [] }
            | Error e -> Error e))
    | Gateway_oauth_source sign_ins ->
        let rec go hdrs bindings ids = function
          | [] ->
              Ok
                {
                  gateway_header_list = hdrs;
                  gateway_bindings = bindings;
                  gateway_binding_ids = ids;
                }
          | sign_in :: rest -> (
              match
                sign_in.sign_in_session.session_resolve_bound
                  manager.gateway_allow_interactive
              with
              | Error e -> Error (gateway_auth_error e)
              | Ok (token, binding) -> (
                  match
                    List.fold_left
                      (fun acc delivery -> push_delivery acc token delivery)
                      (Ok hdrs) sign_in.sign_in_deliveries
                  with
                  | Error e -> Error e
                  | Ok hdrs ->
                      go hdrs (bindings @ [ binding ])
                        (ids
                        @ [ sign_in.sign_in_session.session_binding () ])
                        rest))
        in
        go [] [] [] sign_ins
  in
  match result with
  | Error e -> Error e
  | Ok resolved -> (
      match gateway_headers_check_sessions resolved with
      | Ok () -> Ok resolved
      | Error e -> Error e)

let gateway_ensure_authenticated manager =
  Result.map ignore (gateway_resolve_headers manager)

(* ---------- combined_auth.rs ---------- *)

let combined_auth_provider primary openai_header gateway =
  let check_openai hdrs =
    match openai_header with
    | Some name
      when headers_contains hdrs name || headers_contains hdrs "authorization" ->
        Error
          (Auth_build
             (Printf.sprintf
                "The request already sets Authorization or %s, which \
                 gateway_oauth.openai_delivery needs."
                name))
    | _ -> Ok ()
  in
  let insert_gateway hdrs =
    match gateway_headers_check_sessions gateway with
    | Error e -> Error (Auth_build e)
    | Ok () -> (
        let moved =
          match openai_header with
          | None -> Ok hdrs
          | Some name ->
              if headers_contains hdrs name then
                Error
                  (Auth_build
                     (Printf.sprintf "Primary auth already sets the %s header."
                        name))
              else
                let rest, credential = headers_remove hdrs "authorization" in
                (match credential with
                | None ->
                    Error
                      (Auth_build
                         "No OpenAI credential is available for \
                          gateway_oauth.openai_delivery.")
                | Some credential ->
                    Ok (headers_insert rest name credential))
        in
        match moved with
        | Error e -> Error e
        | Ok hdrs ->
            List.fold_left
              (fun acc (name, value) ->
                match acc with
                | Error e -> Error e
                | Ok hdrs ->
                    if headers_contains hdrs name then
                      Error
                        (Auth_build
                           (Printf.sprintf
                              "The request already sets the %s header. \
                               Choose a different header or cookie in \
                               gateway_oauth.delivery for the gateway token."
                              name))
                    else Ok (headers_insert hdrs name value))
              (Ok hdrs) gateway.gateway_header_list)
  in
  make_auth_provider
    ~telemetry:(fun () -> primary.auth_header_telemetry ())
    ~apply:(fun hdrs ->
      match check_openai hdrs with
      | Error e -> Error e
      | Ok () -> (
          match primary.apply_auth_headers hdrs with
          | Error e -> Error e
          | Ok hdrs -> insert_gateway hdrs))
    (fun hdrs ->
      match check_openai hdrs with
      | Error e -> Error e
      | Ok () -> (
          match primary.add_auth_headers hdrs with
          | Error e -> Error e
          | Ok hdrs -> insert_gateway hdrs))

(* compose_auth *)
let compose_auth (info : Info.t) manager resolved =
  match info.gateway_oauth with
  | None -> Ok resolved
  | Some config -> (
      match Info.validate info with
      | Error e -> Error e
      | Ok () -> (
          match manager with
          | None ->
              Error "gateway_oauth requires auth runtime configuration"
          | Some (Error e) -> Error e
          | Some (Ok manager) -> (
              match gateway_resolve_headers manager with
              | Error e -> Error e
              | Ok gateway ->
                  let openai_header =
                    match Info.gateway_config_openai_delivery config with
                    | Some (Info.Openai_header { name }) -> Some name
                    | None -> None
                  in
                  Ok
                    {
                      resolved with
                      oauth_bindings = gateway.gateway_binding_ids;
                      auth =
                        combined_auth_provider resolved.auth openai_header
                          gateway;
                    })))

(* ---------- shared_state.rs (weak caches) ---------- *)

type 'a weak_cache = { mutable weak_entries : (string * 'a Weak.t) list }

let weak_cache_new () = { weak_entries = [] }

let weak_cache_get_or_create cache key create =
  cache.weak_entries <-
    List.filter (fun (_, weak) -> Weak.check weak 0) cache.weak_entries;
  match List.assoc_opt key cache.weak_entries with
  | Some weak -> (
      match Weak.get weak 0 with
      | Some value -> value
      | None ->
          let value = create () in
          let weak = Weak.create 1 in
          Weak.set weak 0 (Some value);
          cache.weak_entries <-
            (key, weak) :: List.remove_assoc key cache.weak_entries;
          value)
  | None ->
      let value = create () in
      let weak = Weak.create 1 in
      Weak.set weak 0 (Some value);
      cache.weak_entries <- (key, weak) :: cache.weak_entries;
      value

type shared_state = {
  command_credentials_cache : auth_manager weak_cache;
  gateway_exports_cache : gateway_export weak_cache;
  oauth_sessions_cache : gateway_session weak_cache;
  aws_exports_cache : string weak_cache;
  aws_recoveries_cache : string weak_cache;
}

let shared_state_new () =
  {
    command_credentials_cache = weak_cache_new ();
    gateway_exports_cache = weak_cache_new ();
    oauth_sessions_cache = weak_cache_new ();
    aws_exports_cache = weak_cache_new ();
    aws_recoveries_cache = weak_cache_new ();
  }

let process_shared_state = shared_state_new ()

(* Keys are the full config+runtime identity, not a name: the
   caller supplies the canonical key for its config record. *)
let shared_command_credentials state ~config_key ~runtime_key create =
  weak_cache_get_or_create state.command_credentials_cache
    (config_key ^ "\x00" ^ runtime_key)
    create

let shared_gateway_oauth_session state ~config_key ~runtime_key create =
  weak_cache_get_or_create state.oauth_sessions_cache
    (config_key ^ "\x00" ^ runtime_key)
    create

let shared_gateway_export state ~owner_id ~provider_key create =
  weak_cache_get_or_create state.gateway_exports_cache
    (string_of_int owner_id ^ "\x00" ^ provider_key)
    create

let shared_aws_credential_export state ~aws_key ~has_export create =
  if not has_export then None
  else
    Some
      (weak_cache_get_or_create state.aws_exports_cache aws_key create)

let shared_aws_auth_recovery state ~aws_key ~has_refresh create =
  if not has_refresh then None
  else
    Some
      (weak_cache_get_or_create state.aws_recoveries_cache aws_key create)

(* auth_manager_for_provider *)
let auth_manager_for_provider manager (info : Info.t) ~shared ~create_command
    ~create_gcp =
  match info.auth with
  | None -> manager
  | Some _config ->
      if Info.is_gcp info then Some (create_gcp info)
      else
        Some
          (match manager with
          | Some manager ->
              shared_command_credentials shared
                ~config_key:info.name
                ~runtime_key:manager.runtime_config_key (fun () ->
                  create_command info manager)
          | None -> create_command info (make_auth_manager ()))

(* ---------- client_auth.rs ---------- *)

type client_auth_source =
  | Client_provider of auth_provider
  | Client_runtime of {
      client_manager : runtime_selection;
      client_mode : runtime_auth_mode;
      client_source_generation : int64;
      client_reselect :
        int64 -> headers -> (runtime_selection, auth_error) result;
    }

type client_auth = { mutable client_source : client_auth_source }

let client_auth_new provider = { client_source = Client_provider provider }

let client_auth_for_auth auth runtime factory hdrs ~select_runtime =
  match auth_provider_for_request auth runtime hdrs ~select_runtime with
  | Error e -> Error e
  | Ok resolved -> (
      match resolved_bind_http_client_factory resolved factory with
      | Error e -> Error e
      | Ok factory ->
          let source =
            match (runtime, resolved.runtime) with
            | Some (_, mode), Some selected ->
                Client_runtime
                  {
                    client_manager = selected;
                    client_mode = mode;
                    client_source_generation =
                      selected.runtime_source_generation;
                    client_reselect =
                      (fun _generation hdrs -> select_runtime auth hdrs);
                  }
            | _ -> Client_provider resolved.auth
          in
          Ok ({ client_source = source }, factory))

let client_auth_set_provider client provider =
  match client.client_source with
  | Client_provider _ ->
      client.client_source <- Client_provider provider;
      Ok ()
  | Client_runtime _ ->
      Error
        (Auth_build "cannot replace credentials on a runtime-bound client")

let client_auth_resolve client hdrs =
  let mode =
    match client.client_source with
    | Client_provider _ -> None
    | Client_runtime { client_mode; _ } -> Some client_mode
  in
  observe_auth_selection mode "client_request" (fun () ->
      match client.client_source with
      | Client_provider provider -> Ok (resolved_new provider)
      | Client_runtime { client_reselect; client_source_generation; _ } -> (
          match client_reselect client_source_generation hdrs with
          | Ok selected -> Ok (resolved_for_runtime selected)
          | Error e -> Error e))

let client_auth_validate_destination client ~base_url ~url =
  match client.client_source with
  | Client_provider _ -> Ok ()
  | Client_runtime _ -> (
      match RA.validate_runtime_destination (Some url) with
      | Error e -> Error e
      | Ok () ->
          if H.is_openai_api_url url then Ok ()
          else
            let origin value =
              match H.parse_url value with
              | Some parsed ->
                  let port =
                    match parsed.H.port with
                    | Some p -> p
                    | None -> if parsed.H.scheme = "https" then 443 else 80
                  in
                  Some (parsed.H.scheme, parsed.H.host, port)
              | None -> None
            in
            (match (origin url, origin base_url) with
            | Some a, Some b when a = b -> Ok ()
            | Some _, Some _ ->
                Error
                  "runtime-authenticated clients cannot send requests to \
                   another provider"
            | _ -> Error "invalid url"))

(* ---------- request_preparation.rs ---------- *)

type auth_change_state = { owner_generation : int64; generation : int64 }

type request_auth_change = Unchanged | Credentials_changed | Owner_changed

let compare_for_request before after =
  if after.owner_generation <> before.owner_generation then Owner_changed
  else if after.generation <> before.generation then Credentials_changed
  else Unchanged

let prepare_provider_request ~check_auth ~auth_state ~prepare =
  let before = ref (auth_state ()) in
  let rec loop () =
    match prepare !before with
    | Error e -> Error e
    | Ok prepared ->
        if not check_auth then Ok prepared
        else
          let after = auth_state () in
          let change =
            match (!before, after) with
            | Some b, Some a -> compare_for_request b a
            | None, None -> Unchanged
            | _ -> Owner_changed
          in
          (match change with
          | Unchanged -> Ok prepared
          | Credentials_changed ->
              before := after;
              loop ()
          | Owner_changed ->
              Error "account changed while preparing model request")
  in
  loop ()

(* ---------- workspace_routing.rs ---------- *)

let account_routing_header = "x-openai-account-routing-override"

type workspace_routing_context = {
  routing_chatgpt_base_url : string;
  routing_previously_routed : bool ref;
  routing_session : string option;
  routing_mutex : Mutex.t;
}

let workspace_routing_context_new chatgpt_base_url =
  {
    routing_chatgpt_base_url = chatgpt_base_url;
    routing_previously_routed = ref false;
    routing_session = None;
    routing_mutex = Mutex.create ();
  }

let workspace_routing_context_with_session context session =
  { context with routing_session = Some session }

type workspace_routing = {
  chatgpt_account_id : string;
  backend_origin : string;
  account_routing_override : string;
}

(* apply_workspace_routing: origin-only rewrite, verbatim errors. *)
let apply_workspace_routing ~base_url ~headers routing =
  match (H.parse_url base_url, H.parse_url routing.backend_origin) with
  | None, _ -> Error "relative URL without a base"
  | _, None -> Error "relative URL without a base"
  | Some url, Some backend ->
      if
        backend.H.scheme <> "https" || backend.H.host = None
        || backend.H.username <> "" || backend.H.password <> None
        || (backend.H.path <> "/" && backend.H.path <> "") || backend.H.query <> None
        || backend.H.fragment <> None
      then Error "invalid workspace backend origin"
      else
        let header =
          match routing.account_routing_override with
          | "NO_CONSTRAINT" -> Ok None
          | "us" | "us_cr" -> Ok (Some routing.account_routing_override)
          | _ -> Error "invalid workspace routing override"
        in
        (match header with
        | Error e -> Error e
        | Ok header ->
            let host = Option.value backend.H.host ~default:"" in
            let port_part =
              match backend.H.port with
              | Some port -> ":" ^ string_of_int port
              | None -> ""
            in
            let path = if url.H.path = "" then "/" else url.H.path in
            let query_part =
              match url.H.query with Some q -> "?" ^ q | None -> ""
            in
            let fragment_part =
              match url.H.fragment with Some f -> "#" ^ f | None -> ""
            in
            let new_base_url =
              "https://" ^ host ^ port_part ^ path ^ query_part ^ fragment_part
            in
            let headers, _ = headers_remove headers account_routing_header in
            let headers =
              match header with
              | Some value -> headers_insert headers account_routing_header value
              | None -> headers
            in
            Ok (new_base_url, headers))

type redirect_policy = Default_redirect | Reject_redirect

type resolved_responses_provider = {
  responses_base_url : string;
  responses_headers : headers;
  responses_redirect_policy : redirect_policy;
}

type responses_connection_key = {
  key_base_url : string;
  key_routing_header : string option;
  key_auth_revision : int64 option;
}

let responses_connection_key ~base_url ~headers ~auth_revision =
  {
    key_base_url = base_url;
    key_routing_header = headers_get headers account_routing_header;
    key_auth_revision = auth_revision;
  }

(* ---------- capabilities.rs / chatgpt_base_url.rs ---------- *)

type model_reasoning_level = { effort : string }

let remove_persistent_effort levels default_level =
  ( List.filter (fun level -> level.effort <> "persistent") levels,
    match default_level with
    | Some "persistent" -> None
    | other -> other )

let default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
let fedramp_chatgpt_base_url = "https://gov.chatgpt.com/backend-api/"

type chatgpt_base_url = Default_base | Configured_base of string

let chatgpt_base_url_resolve base auth =
  match base with
  | Configured_base url -> url
  | Default_base ->
      if auth_is_api_key auth && auth_is_fedramp auth then
        fedramp_chatgpt_base_url
      else default_chatgpt_base_url

(* ---------- models_identity.rs ---------- *)

let debug_option_string = function
  | None -> "None"
  | Some value -> Printf.sprintf "Some(%S)" value

let debug_option_plan = function
  | None -> "None"
  | Some plan -> Printf.sprintf "Some(%s)" plan

(* identity(): length-prefixed SHA-256 over routing + effective
   auth; ChatGPT access tokens excluded, stable-account header
   auth uses account identity instead of opaque headers. *)
let models_cache_identity (info : Info.t) auth ~api_provider_name
    ~api_base_url ~api_query_params ~api_headers ~gateway_oauth_json =
  let auth =
    if info.env_key <> None || info.experimental_bearer_token <> None then
      None
    else auth
  in
  let buf = Buffer.create 512 in
  let field value =
    let len = String.length value in
    for i = 0 to 7 do
      Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
    done;
    Buffer.add_string buf value
  in
  let count_field count =
    let bytes = Bytes.create 8 in
    for i = 0 to 7 do
      Bytes.set bytes i (Char.chr ((count lsr (8 * i)) land 0xff))
    done;
    field (Bytes.to_string bytes)
  in
  field "models-cache-v1";
  field api_provider_name;
  field api_base_url;
  (match info.model_catalog_url with
  | Some url ->
      field "model_catalog_url";
      field url
  | None -> ());
  let query = List.sort compare api_query_params in
  count_field (List.length query);
  List.iter (fun (k, v) -> field k; field v) query;
  field (if info.requires_openai_auth then "\001" else "\000");
  field (if Info.has_command_auth info then "\001" else "\000");
  field
    (match auth with
    | None -> "None"
    | Some auth -> Printf.sprintf "Some(%s)" (auth_mode_debug auth));
  (match auth with
  | Some auth ->
      field (debug_option_string (M.codex_auth_account_id auth));
      field (debug_option_string (M.codex_auth_chatgpt_user_id auth));
      field (debug_option_string (auth_account_email auth));
      field (debug_option_plan (auth_account_plan_type auth));
      field
        (debug_option_string
           (match auth with
           | M.Chatgpt_auth tokens | M.Chatgpt_auth_tokens_auth tokens ->
               A.id_token_plan_raw tokens.A.id_token
           | _ -> None));
      field (if auth_is_fedramp auth then "\001" else "\000")
  | None -> ());
  let has_stable_account =
    match auth with
    | Some auth ->
        M.codex_auth_account_id auth <> None
        &&
        (match auth with
        | M.Headers_auth _ -> not (Info.has_command_auth info)
        | M.Chatgpt_auth _ | M.Chatgpt_auth_tokens_auth _
        | M.Agent_identity_auth _ ->
            M.codex_auth_chatgpt_user_id auth <> None
            || auth_account_email auth <> None
        | _ -> false)
    | None -> false
  in
  let explicit_bearer =
    match Info.api_key info with
    | Ok (Some _) -> true
    | _ -> info.experimental_bearer_token <> None
  in
  let headers_result =
    if (not has_stable_account) || explicit_bearer then
      match resolve_provider_auth auth info with
      | Error e -> Error e
      | Ok provider -> (
          match to_auth_headers provider with
          | Ok auth_headers -> Ok (headers_extend api_headers auth_headers)
          | Error e -> Error (auth_error_message e))
    else Ok api_headers
  in
  match headers_result with
  | Error e -> Error e
  | Ok hdrs ->
      let sorted =
        List.sort
          (fun (a, av) (b, bv) ->
            match String.compare (String.lowercase_ascii a)
                    (String.lowercase_ascii b)
            with
            | 0 -> String.compare av bv
            | c -> c)
          hdrs
      in
      count_field (List.length sorted);
      List.iter
        (fun (k, v) -> field (String.lowercase_ascii k); field v)
        sorted;
      (match (info.gateway_oauth, gateway_oauth_json) with
      | Some _, Some json -> field json
      | _ -> ());
      Ok (Codex_bedrock.sha256_hex (Buffer.contents buf))
