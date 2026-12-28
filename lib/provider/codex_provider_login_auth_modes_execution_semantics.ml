(* Completeness deepening round 38 (2026-12-25): login
   auth-modes execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   shaping helpers over supplied state — login/src/auth/mod.rs
   re-export surface, error.rs RefreshTokenFailedError/Reason,
   api_key.rs FedRAMP marker prefixes, access_token.rs
   at- classification, auth_headers.rs AuthHeaders with
   redacted Debug over a validated header map, util.rs
   try_parse_error_message arms, bedrock_api_key.rs +
   bedrock_access_keys.rs strict serde, redacted Debug,
   session-token skip-serializing and login writes containing
   only that credential, source.rs same_source whole (mode/
   account/user gates, workload subject, agent-identity record
   equality, token equality, platform-WIF vs ChatGPT arms,
   strict OAuthSource/OAuthIdentity serde with u32 version),
   personal_access_token.rs whole (metadata strict serde,
   redacted Debug, load_with_cached token match, env base-url
   trim/empty fallback, whoami endpoint, hydrate status/decode
   wording, accessors, plan conversion), account_grant.rs
   whole (revision length-prefixed SHA-256, non-exhaustive
   Debug, lease release, same_credential, owner_is_current
   ladder, current_tokens storage-error vs stale arms,
   same_account_grant/login), change_state.rs whole (AuthOwner
   with_oauth, preference key gates + digest, is_current,
   changed primary/oauth race arms, owner equality/debug,
   AuthChangeState compare_for_request, same_owner WIF and
   login-owner arms, same_login), external_bearer.rs whole
   (refresher cache interval/never arms, refresh always runs
   and failed refresh keeps the cache, command program
   component resolution, env layering, stdin/stderr null,
   timeout/start/exit/non-UTF8/empty wording, Unicode trim).
   HTTP/clock/env/process are host callbacks with the same
   ordering; the real command runner executes through
   Codex_auth_modes.  Credential values stay in-process and
   never appear in Debug output.  Overlap registered only:
   auth shapes/command runner from Codex_auth_modes, token
   shapes from Codex_auth, JWT payload from Codex_auth;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module A = Codex_auth
module M = Codex_auth_modes

let registry =
  [
    "auth mod reexport surface";
    "refresh token failed error shape";
    "refresh token failed reason arms";
    "fedramp api key markers";
    "classify codex access token";
    "auth headers validated map";
    "auth headers redacted debug";
    "try parse error message arms";
    "bedrock api key serde strict";
    "bedrock api key redacted debug";
    "login with bedrock api key only";
    "bedrock access keys serde strict";
    "bedrock access keys session skip";
    "bedrock access keys redacted debug";
    "login with bedrock access keys only";
    "same source none arms";
    "same source mode account user gates";
    "same source workload subject gate";
    "same source agent identity record";
    "same source token equality";
    "same source platform wif arm";
    "same source chatgpt oauth arm";
    "oauth source strict serde";
    "oauth identity strict typed fields";
    "has session claim";
    "pat metadata strict serde";
    "pat redacted debug";
    "pat load with cached match";
    "pat env base url fallback";
    "pat whoami endpoint";
    "pat hydrate status wording";
    "pat hydrate decode wording";
    "pat accessors plan fedramp";
    "account grant revision digest";
    "account grant debug nonexhaustive";
    "account grant lease release";
    "account grant same credential";
    "account grant owner current ladder";
    "account grant current tokens arms";
    "same account grant and login";
    "auth owner with oauth bindings";
    "auth owner preference key gates";
    "auth owner preference key digest";
    "auth owner is current";
    "auth owner changed race arms";
    "auth owner equality debug";
    "auth change state compare request";
    "same owner wif subject arm";
    "same owner login owner arms";
    "same login strict";
    "external bearer cache interval";
    "external bearer refresh keeps cache";
    "provider auth program components";
    "provider auth command wording";
  ]

let registry_count = List.length registry

(* ---------- mod.rs / error.rs ---------- *)

let reexport_surface =
  [
    "is_fedramp_api_key";
    "AuthHeaders";
    "BedrockAccessKeysAuth";
    "login_with_bedrock_access_keys";
    "BedrockApiKeyAuth";
    "login_with_bedrock_api_key";
    "AuthChangeState";
    "AuthOwner";
    "RequestAuthChange";
    "RefreshTokenFailedError";
    "RefreshTokenFailedReason";
    "is_workload_identity_selected";
  ]

type refresh_token_failed_reason = Expired | Exhausted | Revoked | Other

type refresh_token_failed_error = {
  reason : refresh_token_failed_reason;
  message : string;
}

let refresh_token_failed_error ~reason ~message = { reason; message }

let refresh_token_failed_reason_debug = function
  | Expired -> "Expired"
  | Exhausted -> "Exhausted"
  | Revoked -> "Revoked"
  | Other -> "Other"

let refresh_token_failed_error_debug error =
  Printf.sprintf "RefreshTokenFailedError { reason: %s, message: %S }"
    (refresh_token_failed_reason_debug error.reason)
    error.message

(* ---------- api_key.rs / access_token.rs ---------- *)

let is_fedramp_api_key = M.is_fedramp_api_key
let personal_access_token_prefix = M.personal_access_token_prefix
let classify_codex_access_token = M.classify_codex_access_token

(* ---------- auth_headers.rs ---------- *)

(* HeaderMap construction upstream is the caller's; the本体
   validates names/values the way http::HeaderName/HeaderValue
   do (token alphabet, visible ASCII + obs-text, no CR/LF) and
   lowercases names, preserving insertion order and duplicates. *)
type auth_headers = { headers : (string * string) list }

let header_name_ok name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let header_value_ok value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))
    value

let auth_headers_new headers =
  if
    List.for_all
      (fun (name, value) -> header_name_ok name && header_value_ok value)
      headers
  then
    Ok
      {
        headers =
          List.map
            (fun (name, value) -> (String.lowercase_ascii name, value))
            headers;
      }
  else Error "invalid header"

let auth_headers_headers headers = headers.headers
let auth_headers_debug _headers = M.auth_headers_debug

let auth_headers_get_all headers name =
  let name = String.lowercase_ascii name in
  List.filter_map
    (fun (k, v) -> if k = name then Some v else None)
    headers.headers

(* ---------- util.rs ---------- *)

let try_parse_error_message = M.try_parse_error_message

(* ---------- bedrock_api_key.rs / bedrock_access_keys.rs ---------- *)

type bedrock_api_key_auth = A.bedrock_api_key_auth = {
  api_key : string;
  region : string;
}

type bedrock_access_keys_auth = A.bedrock_access_keys_auth = {
  access_key_id : string;
  secret_access_key : string;
  session_token : string option;
}

let strict_fields j known =
  match j with
  | J.Obj fields ->
      List.for_all
        (fun name ->
          List.length (List.filter (fun (k, _) -> k = name) fields) <= 1)
        known
  | _ -> false

let bedrock_api_key_to_json (auth : bedrock_api_key_auth) =
  J.obj [ ("api_key", J.str auth.api_key); ("region", J.str auth.region) ]

let bedrock_api_key_of_json j =
  match (J.get_string "api_key" j, J.get_string "region" j) with
  | Some api_key, Some region
    when strict_fields j [ "api_key"; "region" ] ->
      Ok { api_key; region }
  | _ -> Error "failed to decode bedrock api key auth"

let bedrock_access_keys_to_json (auth : bedrock_access_keys_auth) =
  let fields =
    [
      ("access_key_id", J.str auth.access_key_id);
      ("secret_access_key", J.str auth.secret_access_key);
    ]
  in
  let fields =
    match auth.session_token with
    | Some token -> fields @ [ ("session_token", J.str token) ]
    | None -> fields
  in
  J.obj fields

let bedrock_access_keys_of_json j =
  let session_ok =
    match J.get "session_token" j with
    | None | Some J.Null | Some (J.Str _) -> true
    | Some _ -> false
  in
  match
    (J.get_string "access_key_id" j, J.get_string "secret_access_key" j)
  with
  | Some access_key_id, Some secret_access_key
    when session_ok
         && strict_fields j
              [ "access_key_id"; "secret_access_key"; "session_token" ] ->
      Ok
        {
          access_key_id;
          secret_access_key;
          session_token = J.get_string "session_token" j;
        }
  | _ -> Error "failed to decode bedrock access keys auth"

let bedrock_api_key_debug = M.bedrock_api_key_auth_debug
let bedrock_access_keys_debug = M.bedrock_access_keys_auth_debug

(* The AuthDotJson each login writes: only that credential,
   every other slot None. *)
let bedrock_api_key_login_auth ~api_key ~region =
  {
    A.empty_auth with
    auth_mode = Some A.Bedrock_api_key;
    bedrock_api_key = Some { api_key; region };
  }

let bedrock_access_keys_login_auth ~access_key_id ~secret_access_key
    ~session_token =
  {
    A.empty_auth with
    auth_mode = Some A.Bedrock_access_keys;
    bedrock_access_keys =
      Some { access_key_id; secret_access_key; session_token };
  }

let login_with_bedrock_api_key = M.login_with_bedrock_api_key
let login_with_bedrock_access_keys = M.login_with_bedrock_access_keys

(* ---------- source.rs ---------- *)

type oauth_source = M.oauth_source = {
  iss : string;
  session_id : string;
  sub : string option;
  client_id : string option;
  azp : string option;
  identity : (string * J.t) list;
}

let parse_oauth_source = M.parse_oauth_source
let has_session_claim = M.has_session_claim

(* Full same_source descriptor: the fields upstream reads off
   CodexAuth, including the workload-identity subject the
   production CodexAuth shape does not carry yet. *)
type source_descriptor = {
  mode : string;
  account_id : string option;
  chatgpt_user_id : string option;
  workload_subject : string option;
  agent_record : M.agent_identity_record option;
  token : (string, string) result;
  is_chatgpt : bool;
}

let same_source_descriptors previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if
        previous.mode <> current.mode
        || previous.account_id <> current.account_id
        || previous.chatgpt_user_id <> current.chatgpt_user_id
      then false
      else if previous.workload_subject <> current.workload_subject then
        false
      else
        (match (previous.agent_record, current.agent_record) with
        | Some a, Some b -> a = b
        | _ -> (
            match (previous.token, current.token) with
            | Ok previous_token, Ok current_token ->
                if previous_token = current_token then true
                else if
                  previous.workload_subject = None
                  && not previous.is_chatgpt
                then false
                else
                  (match
                     ( M.parse_oauth_source previous_token,
                       M.parse_oauth_source current_token )
                   with
                  | Some a, Some b -> a = b
                  | _ -> false)
            | _ -> false))
  | _ -> false

let same_source = M.same_source

(* ---------- personal_access_token.rs ---------- *)

type pat_auth = M.personal_access_token_auth = {
  pat_access_token : string;
  pat_email : string option;
  pat_chatgpt_user_id : string;
  pat_chatgpt_account_id : string;
  pat_chatgpt_plan_type : string;
  pat_chatgpt_account_is_fedramp : bool;
}

let pat_prod_authapi_base_url = M.prod_authapi_base_url
let pat_authapi_base_url_env_var = M.codex_authapi_base_url_env_var
let whoami_path = M.whoami_path
let whoami_endpoint = M.whoami_endpoint

let pat_authapi_base_url_of_env = function
  | Some value ->
      let value = Codex_retry.trim_end_slashes (M.unicode_trim value) in
      if value = "" then M.prod_authapi_base_url else value
  | None -> M.prod_authapi_base_url

let hydrate_personal_access_token = M.hydrate_personal_access_token
let pat_load_with_cached = M.pat_load_with_cached
let pat_debug = M.pat_auth_debug
let pat_metadata_debug = M.pat_metadata_debug
let pat_access_token pat = pat.pat_access_token
let pat_account_id pat = pat.pat_chatgpt_account_id
let pat_chatgpt_user_id pat = pat.pat_chatgpt_user_id
let pat_email pat = pat.pat_email
let pat_plan_type = M.pat_plan_type
let pat_is_fedramp_account = M.pat_is_fedramp_account

(* load(): env base, whoami endpoint, client built for the
   endpoint, then hydrate — in upstream order. *)
let pat_load ~getenv ~create_client ~get ~access_token () =
  let base =
    pat_authapi_base_url_of_env (getenv M.codex_authapi_base_url_env_var)
  in
  let endpoint = M.whoami_endpoint base in
  match create_client endpoint with
  | Error e -> Error e
  | Ok () -> M.hydrate_personal_access_token ~get ~endpoint ~access_token

(* ---------- account_grant.rs ---------- *)

let grant_revision = M.account_oauth_grant_revision
let grant_revision_debug _revision = M.account_oauth_grant_revision_debug
let same_account_login = M.same_account_login
let same_account_grant = M.same_account_grant
let grant_same_credential = M.grant_same_credential

type account_grant = {
  grant_tokens : A.token_data;
  grant_login_generation : int64;
}

type account_grant_lease = { lease_grant : account_grant }

let grant_debug _grant = "AccountOAuthGrant { .. }"
let lease_debug _lease = "AccountOAuthGrantLease { .. }"
let lease_tokens lease = lease.lease_grant.grant_tokens
let lease_release lease = lease.lease_grant
let grant_tokens grant = grant.grant_tokens

let grant_same_credential_of a b =
  M.grant_same_credential ~login_generation_a:a.grant_login_generation
    ~login_generation_b:b.grant_login_generation a.grant_tokens
    b.grant_tokens

(* owner_is_current ladder over supplied manager state:
   cached read must succeed, login generation must match, the
   cached auth must be Chatgpt, its token data must read, and
   it must be the same account grant. *)
let grant_owner_is_current ~cached ~login_generation grant =
  match cached with
  | Error _ -> false
  | Ok cached ->
      login_generation = grant.grant_login_generation
      &&
      match cached with
      | Some (`Chatgpt (Ok tokens)) ->
          M.same_account_grant grant.grant_tokens tokens
      | _ -> false

(* current_tokens: stale owner is Ok None without storage
   traffic; a storage failure is an error; the stored grant
   must still be owner-current and revision-equal. *)
let grant_current_tokens ~owner_is_current ~read_stored grant =
  if not (owner_is_current ()) then Ok None
  else
    match read_stored () with
    | Error e -> Error e
    | Ok stored ->
        Ok
          (match stored with
          | Some tokens
            when owner_is_current ()
                 && M.account_oauth_grant_revision grant.grant_tokens
                    = M.account_oauth_grant_revision tokens ->
              Some tokens
          | _ -> None)

(* ---------- change_state.rs ---------- *)

type auth_change_state = M.auth_change_state = {
  generation : int64;
  owner_generation : int64;
  source_generation : int64;
  login_generation : int64;
}

let default_change_state =
  {
    generation = 0L;
    owner_generation = 0L;
    source_generation = 0L;
    login_generation = 0L;
  }

type request_auth_change = M.request_auth_change =
  | Current
  | Stale_owner
  | Changed

(* Upstream names: Unchanged / CredentialsChanged /
   OwnerChanged. *)
let request_auth_change_debug = function
  | Current -> "Unchanged"
  | Changed -> "CredentialsChanged"
  | Stale_owner -> "OwnerChanged"

let compare_for_request = M.compare_for_request
let same_owner = M.same_owner
let same_login = M.same_login

(* same_owner over full descriptors, incl. the WIF-subject
   early return the production shape cannot carry. *)
type owner_descriptor = {
  owner_mode : string;
  owner_workload_subject : string option;
  owner_user_id : string option;
  owner_workspace_id : string option;
  owner_login_owner_id : string option;
}

let same_owner_descriptors previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if previous.owner_mode <> current.owner_mode then false
      else
        (match previous.owner_workload_subject with
        | Some subject -> current.owner_workload_subject = Some subject
        | None -> (
            match (previous.owner_user_id, previous.owner_workspace_id) with
            | Some user, Some workspace ->
                (current.owner_login_owner_id = None
                || previous.owner_login_owner_id
                   = current.owner_login_owner_id)
                && (not (M.unicode_trim_is_empty user))
                && (not (M.unicode_trim_is_empty workspace))
                && current.owner_user_id = Some user
                && current.owner_workspace_id = Some workspace
            | _ -> false))
  | _ -> false

let same_login_descriptors previous current =
  same_owner_descriptors previous current
  &&
  match (previous, current) with
  | Some a, Some b -> a.owner_login_owner_id = b.owner_login_owner_id
  | _ -> false

type oauth_binding = { binding_id : string; binding_current : bool }

type auth_owner = {
  owner_manager_id : string;
  owner_generation : int64;
  owner_oauth : oauth_binding list;
}

let auth_owner_new ~manager_id ~generation =
  { owner_manager_id = manager_id; owner_generation = generation; owner_oauth = [] }

let auth_owner_with_oauth owner bindings =
  { owner with owner_oauth = bindings }

let auth_owner_equal a b =
  a.owner_manager_id = b.owner_manager_id
  && a.owner_generation = b.owner_generation
  && a.owner_oauth = b.owner_oauth

let auth_owner_debug owner =
  Printf.sprintf "AuthOwner { generation: %Ld, .. }" owner.owner_generation

let auth_owner_is_current ~state owner =
  state.owner_generation = owner.owner_generation
  && List.for_all (fun b -> b.binding_current) owner.owner_oauth

(* changed(): the primary watch and every OAuth binding race;
   with no bindings only the primary arm exists.  Modelled as
   the set of arms that can complete the wait. *)
let auth_owner_changed_arms owner =
  "primary"
  :: List.map (fun b -> "oauth:" ^ b.binding_id) owner.owner_oauth

let auth_owner_changed ~state owner =
  state.owner_generation <> owner.owner_generation
  || List.exists (fun b -> not b.binding_current) owner.owner_oauth

(* chatgpt_preference_key gates in upstream order, then the
   identity digest. *)
let chatgpt_preference_key ~is_chatgpt ~user ~workspace
    ~owner_generation_matches ~is_current ~api_auth_mode =
  if not is_chatgpt then None
  else
    match (user, workspace) with
    | Some user, Some workspace ->
        if
          M.unicode_trim_is_empty user
          || M.unicode_trim_is_empty workspace
          || not owner_generation_matches || not is_current
        then None
        else
          Some
            (M.chatgpt_preference_key_digest ~api_auth_mode ~user
               ~workspace)
    | _ -> None

(* ---------- external_bearer.rs ---------- *)

let resolve_provider_auth_program = M.resolve_provider_auth_program
let run_provider_auth_command = M.run_provider_auth_command
let run_provider_auth_command_with_env =
  M.run_provider_auth_command_with_env

(* BearerTokenRefresher本体 with injected command/clock: a
   cache hit inside the refresh interval (or with no interval)
   never runs the command; a miss runs it and stamps
   fetched_at at completion; refresh always runs and a failed
   refresh keeps the old token cached. *)
type bearer_refresher = {
  run_command : unit -> (string, string) result;
  now : unit -> float;
  refresh_interval_seconds : float option;
  mutable cached_token : (string * float) option;
}

let bearer_refresher_create ~run_command ~now ~refresh_interval_seconds =
  { run_command; now; refresh_interval_seconds; cached_token = None }

let bearer_refresher_resolve refresher =
  let use_cached =
    match refresher.cached_token with
    | Some (token, fetched_at) ->
        let fresh =
          match refresher.refresh_interval_seconds with
          | Some interval -> refresher.now () -. fetched_at < interval
          | None -> true
        in
        if fresh then Some token else None
    | None -> None
  in
  match use_cached with
  | Some token -> Ok token
  | None -> (
      match refresher.run_command () with
      | Ok token ->
          refresher.cached_token <- Some (token, refresher.now ());
          Ok token
      | Error e -> Error e)

let bearer_refresher_refresh refresher =
  match refresher.run_command () with
  | Ok token ->
      refresher.cached_token <- Some (token, refresher.now ());
      Ok token
  | Error e -> Error e

let bearer_refresher_debug _refresher = "BearerTokenRefresher { .. }"

(* Command outcome wording (external_bearer.rs), shared by the
   real runner in Codex_auth_modes. *)
let provider_auth_timeout_message ~command ~timeout_ms =
  Printf.sprintf "provider auth command `%s` timed out after %Ld ms"
    command timeout_ms

let provider_auth_start_message ~command ~error =
  Printf.sprintf "provider auth command `%s` failed to start: %s" command
    error

let provider_auth_exit_message ~command ~status =
  Printf.sprintf "provider auth command `%s` exited with status %s"
    command status

let provider_auth_non_utf8_message ~command =
  Printf.sprintf
    "provider auth command `%s` wrote non-UTF-8 data to stdout" command

let provider_auth_empty_message ~command =
  Printf.sprintf "provider auth command `%s` produced an empty token"
    command

(* stdout -> token: UTF-8 gate, Unicode trim, empty gate. *)
let provider_auth_token_of_stdout ~command stdout =
  if not (U.utf8_is_valid stdout) then
    Error (provider_auth_non_utf8_message ~command)
  else
    let token = M.unicode_trim stdout in
    if token = "" then Error (provider_auth_empty_message ~command)
    else Ok token
