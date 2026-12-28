(* Completeness deepening round 9 (2026-12-24): auth-manager root
   supply shallow surface, semantic 1:1 at 52baeae.

   Rounds 6-8 transcribed the login root-supply selection, the
   backend/local root and the http/TLS execution surface.  What the
   generic engine still only pinned in codex_provider_census_login
   was the AuthManager / CodexAuth本体 itself: agent_identity
   from_jwt / retryable-registration / run_task_id, the manager
   accessors (account plan/email/mode, allowed methods and
   workspace policy, change receivers, external-auth clearing),
   every constructor the root hands down (dummy/testing/external/
   personal-access-token/storage/shared/for-local-logout), the
   load/login/logout/refresh/reload/restrict/save/set ladders,
   saved-account begin/saved-document and workspace_login.
   Effectful loads, saves, revokes and refreshes stay with the
   wiring modules; every decision those calls depend on is
   computed here over supplied state, with outcomes injected so
   the ladders are executable.  Copy complete first; literals and
   error wording verbatim, embedded constants only in code.

   JSON boundary convention (as registered): an auth value is
   {variant, account_id, chatgpt_user_id, email, plan_type,
   token_data, auth_json, ...}; a manager value carries the
   AuthManager fields by their upstream names.  No-parameter
   registry entries delegate over the default empty manager/auth,
   exactly as registered. *)

module J = Codex_json
module A = Codex_auth

(* ---------- small helpers (copy-style) ---------- *)

let trim_end_slashes s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '/' do
    decr n
  done;
  String.sub s 0 !n

let opt_string_json = function Some s -> J.str s | None -> J.Null
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""

let strings_of_json = function
  | J.Arr xs -> List.filter_map string_of_json xs
  | _ -> []

let opt_strings_of_json = function
  | J.Arr xs -> Some (List.filter_map string_of_json xs)
  | _ -> None

let bool_of_json default = function J.Bool b -> b | _ -> default

let io_error kind message =
  J.obj [ ("kind", J.str kind); ("message", J.str message) ]

let result_json ~ok_key = function
  | Ok v -> J.obj [ ("ok", J.bool true); (ok_key, v) ]
  | Error e -> J.obj [ ("ok", J.bool false); ("error", e) ]

(* ---------- auth mode / forced method / policy ---------- *)

type forced_login_method = Forced_api | Forced_chatgpt

let forced_login_method_to_string = function
  | Forced_api -> "api"
  | Forced_chatgpt -> "chatgpt"

let forced_login_method_of_string = function
  | "api" | "Api" -> Some Forced_api
  | "chatgpt" | "Chatgpt" -> Some Forced_chatgpt
  | _ -> None

(* ManagedAuthPolicy (config/src/auth_policy.rs). *)
type managed_auth_policy = {
  policy_allowed_login_methods : forced_login_method list option;
  policy_allowed_chatgpt_workspaces : string list option;
}

let managed_auth_policy_default =
  { policy_allowed_login_methods = None;
    policy_allowed_chatgpt_workspaces = None }

let effective_chatgpt_workspaces policy forced_workspaces =
  match (forced_workspaces, policy.policy_allowed_chatgpt_workspaces) with
  | Some forced, Some allowed ->
      Some (List.filter (fun w -> List.mem w allowed) forced)
  | Some forced, None -> Some forced
  | None, Some allowed -> Some allowed
  | None, None -> None

let allows_login_method policy method_ forced_login_method forced_workspaces =
  (match forced_login_method with
   | None -> true
   | Some forced -> forced = method_)
  && (match policy.policy_allowed_login_methods with
      | None -> true
      | Some allowed -> List.mem method_ allowed)
  && (method_ <> Forced_chatgpt
      || (match effective_chatgpt_workspaces policy forced_workspaces with
          | None -> true
          | Some workspaces -> workspaces <> []))

let allowed_login_methods policy forced_login_method forced_workspaces =
  List.filter
    (fun method_ ->
      allows_login_method policy method_ forced_login_method
        forced_workspaces)
    [ Forced_api; Forced_chatgpt ]

let auth_mode_is_allowed allowed_login_methods mode =
  let method_ =
    if A.uses_codex_backend mode then Forced_chatgpt else Forced_api
  in
  match allowed_login_methods with
  | None -> true
  | Some allowed -> List.mem method_ allowed

(* ---------- CodexAuth本体 over supplied state ---------- *)

type auth_variant =
  | Variant_api_key
  | Variant_chatgpt
  | Variant_chatgpt_auth_tokens
  | Variant_headers
  | Variant_agent_identity
  | Variant_personal_access_token
  | Variant_bedrock_api_key
  | Variant_bedrock_access_keys

let auth_variant_to_string = function
  | Variant_api_key -> "ApiKey"
  | Variant_chatgpt -> "Chatgpt"
  | Variant_chatgpt_auth_tokens -> "ChatgptAuthTokens"
  | Variant_headers -> "Headers"
  | Variant_agent_identity -> "AgentIdentity"
  | Variant_personal_access_token -> "PersonalAccessToken"
  | Variant_bedrock_api_key -> "BedrockApiKey"
  | Variant_bedrock_access_keys -> "BedrockAccessKeys"

let auth_variant_of_string = function
  | "ApiKey" | "api_key" | "apikey" -> Some Variant_api_key
  | "Chatgpt" | "chatgpt" -> Some Variant_chatgpt
  | "ChatgptAuthTokens" | "chatgptAuthTokens" ->
      Some Variant_chatgpt_auth_tokens
  | "Headers" | "headers" -> Some Variant_headers
  | "AgentIdentity" | "agentIdentity" -> Some Variant_agent_identity
  | "PersonalAccessToken" | "personalAccessToken" ->
      Some Variant_personal_access_token
  | "BedrockApiKey" | "bedrockApiKey" -> Some Variant_bedrock_api_key
  | "BedrockAccessKeys" | "bedrockAccessKeys" ->
      Some Variant_bedrock_access_keys
  | _ -> None

let api_auth_mode_of_variant = function
  | Variant_api_key -> A.Api_key
  | Variant_chatgpt -> A.Chatgpt
  | Variant_chatgpt_auth_tokens -> A.Chatgpt_auth_tokens
  | Variant_headers -> A.Headers
  | Variant_agent_identity -> A.Agent_identity
  | Variant_personal_access_token -> A.Personal_access_token
  | Variant_bedrock_api_key -> A.Bedrock_api_key
  | Variant_bedrock_access_keys -> A.Bedrock_access_keys

type token_data_state = {
  token_login_owner_id : string option;
  token_account_id : string option;
  token_chatgpt_user_id : string option;
  token_email : string option;
  token_plan_type : string option;
  token_raw : J.t;
}

let token_data_default =
  { token_login_owner_id = None; token_account_id = None;
    token_chatgpt_user_id = None; token_email = None;
    token_plan_type = None; token_raw = J.Null }

type auth_state = {
  auth_variant : auth_variant;
  auth_account_id : string option;
  auth_chatgpt_user_id : string option;
  auth_email : string option;
  auth_plan_type : string option;
  auth_token_data : token_data_state option;
  auth_current_auth_json : J.t option;
  auth_raw : J.t;
}

let auth_default =
  { auth_variant = Variant_chatgpt; auth_account_id = None;
    auth_chatgpt_user_id = None; auth_email = None; auth_plan_type = None;
    auth_token_data = None; auth_current_auth_json = None; auth_raw = J.Null }

let token_data_of_json j =
  let id_token = Option.value (J.get "id_token" j) ~default:J.Null in
  { token_login_owner_id = J.get_string "login_owner_id" j;
    token_account_id =
      (match J.get_string "account_id" j with
       | Some _ as v -> v
       | None -> J.get_string "chatgpt_account_id" id_token);
    token_chatgpt_user_id =
      (match J.get_string "chatgpt_user_id" j with
       | Some _ as v -> v
       | None -> J.get_string "chatgpt_user_id" id_token);
    token_email =
      (match J.get_string "email" j with
       | Some _ as v -> v
       | None -> J.get_string "email" id_token);
    token_plan_type =
      (match J.get_string "chatgpt_plan_type" j with
       | Some _ as v -> v
       | None -> J.get_string "chatgpt_plan_type" id_token);
    token_raw = j }

let auth_of_json j =
  let variant =
    match
      Option.bind (J.get_string "variant" j) auth_variant_of_string
    with
    | Some v -> v
    | None -> (
        match Option.bind (J.get_string "auth_mode" j) auth_variant_of_string
        with
        | Some v -> v
        | None -> Variant_chatgpt)
  in
  let token_data =
    match J.get "token_data" j with
    | Some (J.Obj _ as t) -> Some (token_data_of_json t)
    | _ -> (
        match J.get "tokens" j with
        | Some (J.Obj _ as t) -> Some (token_data_of_json t)
        | _ -> None)
  in
  { auth_variant = variant;
    auth_account_id =
      (match J.get_string "account_id" j with
       | Some _ as v -> v
       | None ->
           Option.bind token_data (fun t -> t.token_account_id));
    auth_chatgpt_user_id =
      (match J.get_string "chatgpt_user_id" j with
       | Some _ as v -> v
       | None ->
           Option.bind token_data (fun t -> t.token_chatgpt_user_id));
    auth_email =
      (match J.get_string "email" j with
       | Some _ as v -> v
       | None -> Option.bind token_data (fun t -> t.token_email));
    auth_plan_type =
      (match J.get_string "plan_type" j with
       | Some _ as v -> v
       | None -> Option.bind token_data (fun t -> t.token_plan_type));
    auth_token_data = token_data;
    auth_current_auth_json =
      (match J.get "auth_json" j with
       | Some (J.Obj _ as v) -> Some v
       | _ -> (
           match J.get "current_auth_json" j with
           | Some (J.Obj _ as v) -> Some v
           | _ -> None));
    auth_raw = j }

let auth_to_json auth =
  J.obj
    [ ("variant", J.str (auth_variant_to_string auth.auth_variant));
      ("auth_mode",
       J.str (A.auth_mode_to_string (api_auth_mode_of_variant auth.auth_variant)));
      ("account_id", opt_string_json auth.auth_account_id);
      ("chatgpt_user_id", opt_string_json auth.auth_chatgpt_user_id);
      ("email", opt_string_json auth.auth_email);
      ("plan_type", opt_string_json auth.auth_plan_type) ]

(* get_token_data: tokens + last_refresh both present, then
   selected_workspace_tokens (workspace_switching.rs; the typed
   body lives in Codex_saved_accounts, registered overlap). *)
let get_token_data auth =
  match auth.auth_current_auth_json with
  | Some auth_json -> (
      match (J.get "tokens" auth_json, J.get "last_refresh" auth_json) with
      | Some (J.Obj _ as tokens), Some (J.Str _) ->
          Ok (token_data_of_json tokens)
      | Some (J.Obj _ as tokens), Some (J.Num _) ->
          Ok (token_data_of_json tokens)
      | _ -> Error (io_error "other" "Token data is not available."))
  | None -> (
      match auth.auth_token_data with
      | Some tokens -> Ok tokens
      | None -> Error (io_error "other" "Token data is not available."))

let get_current_token_data auth =
  match get_token_data auth with Ok t -> Some t | Error _ -> None

(* account_plan_type: Headers None; AgentIdentity/PAT their own
   plan; otherwise id-token plan or Unknown. *)
let account_plan_type auth =
  match auth.auth_variant with
  | Variant_headers -> None
  | Variant_agent_identity | Variant_personal_access_token ->
      auth.auth_plan_type
  | _ ->
      Option.map
        (fun t -> Option.value t.token_plan_type ~default:"unknown")
        (get_current_token_data auth)

let get_account_email auth =
  match auth.auth_variant with
  | Variant_headers -> None
  | Variant_agent_identity | Variant_personal_access_token -> auth.auth_email
  | _ ->
      Option.bind (get_current_token_data auth) (fun t -> t.token_email)

let is_external_chatgpt_tokens auth =
  auth.auth_variant = Variant_chatgpt_auth_tokens

let is_chatgpt_auth auth =
  A.has_chatgpt_account (api_auth_mode_of_variant auth.auth_variant)

(* validate_auth_restrictions (manager.rs). *)
let validate_auth_restrictions allowed_login_methods expected_workspaces auth =
  let mode = api_auth_mode_of_variant auth.auth_variant in
  if not (auth_mode_is_allowed allowed_login_methods mode) then
    Error
      (match allowed_login_methods with
       | Some methods when List.mem Forced_api methods ->
           "API key login is required"
       | Some _ -> "ChatGPT login is required"
       | None -> "unrestricted login methods accept every auth mode")
  else
    match expected_workspaces with
    | None -> Ok ()
    | Some expected -> (
        match auth.auth_variant with
        | Variant_api_key | Variant_bedrock_api_key
        | Variant_bedrock_access_keys ->
            Ok ()
        | _ ->
            let actual =
              match auth.auth_account_id with
              | Some _ as v -> v
              | None ->
                  Option.bind (get_current_token_data auth) (fun t ->
                      t.token_account_id)
            in
            if
              Option.is_some actual
              && List.mem (Option.get actual) expected
            then Ok ()
            else
              Error
                (Printf.sprintf
                   "Login is restricted to workspace(s) %s, but current \
                    credentials belong to %s"
                   (String.concat ", " expected)
                   (Option.value actual ~default:"unknown")))

(* ensure_workspace_account_allowed (server.rs) wrapped by
   ensure_auth_workspace_allowed as PermissionDenied/WorkspaceDenied. *)
let ensure_auth_workspace_allowed expected_workspace_ids account_id =
  match expected_workspace_ids with
  | None -> Ok ()
  | Some expected ->
      if List.mem account_id expected then Ok ()
      else
        Error
          (io_error "permission_denied"
             (Printf.sprintf "Login is restricted to workspace id(s) %s."
                (String.concat ", " expected)))

(* ---------- agent_identity.rs ---------- *)

(* from_jwt: verified_record_from_jwt then from_record; a verify
   failure short-circuits before from_record runs. *)
let agent_identity_from_jwt ~jwt ~chatgpt_base_url
    ~agent_identity_authapi_base_url ~auth_route_config ~verified_record
    ~from_record =
  ignore (jwt, chatgpt_base_url, auth_route_config);
  match verified_record with
  | Error _ as e -> e
  | Ok record -> from_record record agent_identity_authapi_base_url

let is_retryable_io_registration_error err =
  J.get_string "source_type" err
  = Some "RetryableAgentIdentityRegistrationError"
  || J.get_bool "retryable_agent_identity_registration" err = Some true

let run_task_id task_id =
  match task_id with
  | Some id -> Ok id
  | None ->
      Error
        (io_error "unreachable"
           "AgentIdentityAuth should only be constructed with a task_id")

(* ---------- AuthManager state ---------- *)

type manager_state = {
  mgr_codex_home : string;
  mgr_cached_auth : auth_state option;
  mgr_auth_change_generation : int64;
  mgr_auth_state_changed : bool option;
  mgr_external_auth_present : bool;
  mgr_workload_identity_selected : bool;
  mgr_enable_codex_api_key_env : bool;
  mgr_auth_credentials_store_mode : string;
  mgr_keyring_backend_kind : string;
  mgr_forced_login_method : forced_login_method option;
  mgr_forced_chatgpt_workspace_id : string list option;
  mgr_managed_auth_policy : managed_auth_policy;
  mgr_chatgpt_base_url : string option;
  mgr_agent_identity_authapi_base_url : string option;
  mgr_allowed_auth_modes : string list option;
  mgr_owns_network_policy : bool;
  mgr_inner_poisoned : bool;
  mgr_external_auth_poisoned : bool;
  mgr_forced_workspace_poisoned : bool;
  mgr_allowed_modes_poisoned : bool;
  mgr_unsettled_refresh_tokens : J.t option;
  mgr_unsettled_lock_poisoned : bool;
  mgr_permanent_refresh_failure : (auth_state * J.t) option;
  mgr_inner_read_poisoned : bool;
  mgr_managed_session_id : string option;
  mgr_raw : J.t;
}

let manager_default =
  { mgr_codex_home = "non-existent"; mgr_cached_auth = None;
    mgr_auth_change_generation = 0L; mgr_auth_state_changed = None;
    mgr_external_auth_present = false; mgr_workload_identity_selected = false;
    mgr_enable_codex_api_key_env = false;
    mgr_auth_credentials_store_mode = "file";
    mgr_keyring_backend_kind = "direct"; mgr_forced_login_method = None;
    mgr_forced_chatgpt_workspace_id = None;
    mgr_managed_auth_policy = managed_auth_policy_default;
    mgr_chatgpt_base_url = None; mgr_agent_identity_authapi_base_url = None;
    mgr_allowed_auth_modes = None; mgr_owns_network_policy = true;
    mgr_inner_poisoned = false; mgr_external_auth_poisoned = false;
    mgr_forced_workspace_poisoned = false; mgr_allowed_modes_poisoned = false;
    mgr_unsettled_refresh_tokens = None; mgr_unsettled_lock_poisoned = false;
    mgr_permanent_refresh_failure = None; mgr_inner_read_poisoned = false;
    mgr_managed_session_id = None; mgr_raw = J.Null }

let policy_of_json j =
  { policy_allowed_login_methods =
      (match J.get "allowed_login_methods" j with
       | Some (J.Arr xs) ->
           Some
             (List.filter_map
                (fun x ->
                  Option.bind (string_of_json x)
                    forced_login_method_of_string)
                xs)
       | _ -> None);
    policy_allowed_chatgpt_workspaces =
      (match J.get "allowed_chatgpt_workspaces" j with
       | Some v -> opt_strings_of_json v
       | None -> None) }

let manager_of_json j =
  let cached =
    match J.get "cached_auth" j with
    | Some (J.Obj _ as a) -> Some (auth_of_json a)
    | _ -> (
        match J.get "auth" j with
        | Some (J.Obj _ as a) -> Some (auth_of_json a)
        | _ -> None)
  in
  { manager_default with
    mgr_codex_home =
      Option.value (J.get_string "codex_home" j) ~default:"non-existent";
    mgr_cached_auth = cached;
    mgr_auth_change_generation =
      Option.value (J.get_int64 "auth_change_generation" j) ~default:0L;
    mgr_auth_state_changed = J.get_bool "auth_state_changed" j;
    mgr_external_auth_present =
      bool_of_json false (Option.value (J.get "external_auth_present" j)
                           ~default:J.Null);
    mgr_workload_identity_selected =
      bool_of_json false
        (Option.value (J.get "workload_identity_selected" j) ~default:J.Null);
    mgr_enable_codex_api_key_env =
      bool_of_json false
        (Option.value (J.get "enable_codex_api_key_env" j) ~default:J.Null);
    mgr_auth_credentials_store_mode =
      Option.value (J.get_string "auth_credentials_store_mode" j)
        ~default:"file";
    mgr_keyring_backend_kind =
      Option.value (J.get_string "keyring_backend_kind" j) ~default:"direct";
    mgr_forced_login_method =
      Option.bind (J.get_string "forced_login_method" j)
        forced_login_method_of_string;
    mgr_forced_chatgpt_workspace_id =
      (match J.get "forced_chatgpt_workspace_id" j with
       | Some v -> opt_strings_of_json v
       | None -> None);
    mgr_managed_auth_policy =
      (match J.get "managed_auth_policy" j with
       | Some p -> policy_of_json p
       | None -> managed_auth_policy_default);
    mgr_chatgpt_base_url = J.get_string "chatgpt_base_url" j;
    mgr_agent_identity_authapi_base_url =
      J.get_string "agent_identity_authapi_base_url" j;
    mgr_allowed_auth_modes =
      (match J.get "allowed_auth_modes" j with
       | Some v -> opt_strings_of_json v
       | None -> None);
    mgr_owns_network_policy =
      bool_of_json true
        (Option.value (J.get "owns_network_policy" j) ~default:J.Null);
    mgr_inner_poisoned =
      bool_of_json false
        (Option.value (J.get "inner_poisoned" j) ~default:J.Null);
    mgr_external_auth_poisoned =
      bool_of_json false
        (Option.value (J.get "external_auth_poisoned" j) ~default:J.Null);
    mgr_forced_workspace_poisoned =
      bool_of_json false
        (Option.value (J.get "forced_workspace_poisoned" j) ~default:J.Null);
    mgr_allowed_modes_poisoned =
      bool_of_json false
        (Option.value (J.get "allowed_modes_poisoned" j) ~default:J.Null);
    mgr_unsettled_refresh_tokens = J.get "unsettled_refresh_tokens" j;
    mgr_unsettled_lock_poisoned =
      bool_of_json false
        (Option.value (J.get "unsettled_lock_poisoned" j) ~default:J.Null);
    mgr_inner_read_poisoned =
      bool_of_json false
        (Option.value (J.get "inner_read_poisoned" j) ~default:J.Null);
    mgr_managed_session_id = J.get_string "managed_session_id" j;
    mgr_raw = j }

let manager_to_json mgr =
  J.obj
    [ ("codex_home", J.str mgr.mgr_codex_home);
      ("cached_auth",
       match mgr.mgr_cached_auth with
       | Some a -> auth_to_json a
       | None -> J.Null);
      ("auth_change_generation", J.int64 mgr.mgr_auth_change_generation);
      ("auth_state_changed",
       match mgr.mgr_auth_state_changed with
       | Some b -> J.bool b
       | None -> J.Null);
      ("external_auth_present", J.bool mgr.mgr_external_auth_present);
      ("workload_identity_selected",
       J.bool mgr.mgr_workload_identity_selected);
      ("enable_codex_api_key_env", J.bool mgr.mgr_enable_codex_api_key_env);
      ("auth_credentials_store_mode",
       J.str mgr.mgr_auth_credentials_store_mode);
      ("keyring_backend_kind", J.str mgr.mgr_keyring_backend_kind);
      ("forced_login_method",
       match mgr.mgr_forced_login_method with
       | Some m -> J.str (forced_login_method_to_string m)
       | None -> J.Null);
      ("forced_chatgpt_workspace_id",
       match mgr.mgr_forced_chatgpt_workspace_id with
       | Some ws -> J.arr (List.map J.str ws)
       | None -> J.Null);
      ("chatgpt_base_url", opt_string_json mgr.mgr_chatgpt_base_url);
      ("agent_identity_authapi_base_url",
       opt_string_json mgr.mgr_agent_identity_authapi_base_url);
      ("allowed_auth_modes",
       match mgr.mgr_allowed_auth_modes with
       | Some ms -> J.arr (List.map J.str ms)
       | None -> J.Null);
      ("owns_network_policy", J.bool mgr.mgr_owns_network_policy);
      ("refresh_lock_permits", J.int 1);
      ("agent_identity_lock_permits", J.int 1) ]

(* ---------- manager accessors / policy ---------- *)

let manager_allowed_login_methods mgr =
  allowed_login_methods mgr.mgr_managed_auth_policy
    mgr.mgr_forced_login_method mgr.mgr_forced_chatgpt_workspace_id

let manager_effective_chatgpt_workspaces mgr =
  effective_chatgpt_workspaces mgr.mgr_managed_auth_policy
    mgr.mgr_forced_chatgpt_workspace_id

let manager_allows_auth mgr auth =
  Result.is_ok
    (validate_auth_restrictions
       (Some (manager_allowed_login_methods mgr))
       (manager_effective_chatgpt_workspaces mgr)
       auth)

let manager_is_login_method_allowed mgr method_ =
  allows_login_method mgr.mgr_managed_auth_policy method_
    mgr.mgr_forced_login_method mgr.mgr_forced_chatgpt_workspace_id

let auth_change_receiver mgr =
  J.obj
    [ ("channel", J.str "auth_change");
      ("generation", J.int64 mgr.mgr_auth_change_generation);
      ("subscribed", J.bool true) ]

let auth_change_state_receiver mgr =
  J.obj
    [ ("channel", J.str "auth_change_state");
      ("generation", J.int64 mgr.mgr_auth_change_generation);
      ("subscribed", J.bool true) ]

let auth_state_changed mgr = mgr.mgr_auth_state_changed

(* auth_with_http_client_factory: auth() first (None propagates),
   then a poisoned inner read is None, then cached clone + factory. *)
let auth_with_http_client_factory mgr ~auth_result =
  match auth_result with
  | None -> None
  | Some _ ->
      if mgr.mgr_inner_read_poisoned then None
      else
        Option.map
          (fun cached -> (cached, "http_client_factory"))
          mgr.mgr_cached_auth

(* clear_external_auth: workload identity is never cleared; a
   poisoned lock or absent external auth leaves the cache alone. *)
let clear_external_auth mgr =
  if mgr.mgr_workload_identity_selected then (mgr, false)
  else if mgr.mgr_external_auth_poisoned then (mgr, false)
  else if not mgr.mgr_external_auth_present then (mgr, false)
  else
    ( { mgr with mgr_external_auth_present = false; mgr_cached_auth = None },
      true )

let get_api_auth_mode mgr =
  Option.map
    (fun a -> api_auth_mode_of_variant a.auth_variant)
    mgr.mgr_cached_auth

let is_external_chatgpt_auth_active mgr =
  match mgr.mgr_cached_auth with
  | Some a -> is_external_chatgpt_tokens a
  | None -> false

(* is_chatgpt_refresh_unsettled: poisoned lock wording; compares
   the stored generation tokens, not the workspace-rewritten view. *)
let is_chatgpt_refresh_unsettled mgr auth =
  if mgr.mgr_unsettled_lock_poisoned then
    Error (io_error "other" "Refresh progress is unavailable.")
  else
    Ok
      (match mgr.mgr_unsettled_refresh_tokens with
       | None | Some J.Null -> false
       | Some stored ->
           let current =
             match auth.auth_current_auth_json with
             | Some j -> J.get "tokens" j
             | None -> None
           in
           current = Some stored)

(* account_login_is_current: non-Chatgpt expected compares
   account/user of a non-Chatgpt cached auth; Chatgpt expected
   needs a non-empty login owner, a matching cached owner, and a
   matching persisted owner, re-checked after the read. *)
let same_account_login_tokens expected tokens =
  expected.token_login_owner_id = tokens.token_login_owner_id
  && expected.token_account_id = tokens.token_account_id
  && expected.token_chatgpt_user_id = tokens.token_chatgpt_user_id

let account_login_is_current mgr expected ~stored_tokens =
  if expected.auth_variant <> Variant_chatgpt then
    Ok
      (match mgr.mgr_cached_auth with
       | Some current ->
           current.auth_variant <> Variant_chatgpt
           && current.auth_account_id = expected.auth_account_id
           && current.auth_chatgpt_user_id
              = expected.auth_chatgpt_user_id
       | None -> false)
  else
    match get_token_data expected with
    | Error _ as e -> e
    | Ok expected_tokens ->
        if
          match expected_tokens.token_login_owner_id with
          | None -> true
          | Some "" -> true
          | Some _ -> false
        then Ok false
        else
          let matches_owner () =
            match mgr.mgr_cached_auth with
            | Some auth when auth.auth_variant = Variant_chatgpt -> (
                match get_token_data auth with
                | Ok tokens ->
                    same_account_login_tokens expected_tokens tokens
                | Error _ -> false)
            | _ -> false
          in
          if not (matches_owner ()) then Ok false
          else
            match stored_tokens with
            | Error _ as e -> e
            | Ok None -> Ok false
            | Ok (Some stored) ->
                Ok
                  (matches_owner ()
                  && same_account_login_tokens expected_tokens stored)

(* ---------- constructors the root hands down ---------- *)

let next_dummy_auth_id = ref 0

(* create_dummy_chatgpt_auth_for_testing: Chatgpt mode, dummy
   tokens, ephemeral storage under dummy-chatgpt-auth-{id}. *)
let create_dummy_chatgpt_auth_for_testing ~now =
  let dummy_auth_id = !next_dummy_auth_id in
  incr next_dummy_auth_id;
  J.obj
    [ ("variant", J.str "Chatgpt");
      ("auth_mode", J.str "chatgpt");
      ("openai_api_key", J.Null);
      ("tokens",
       J.obj
         [ ("id_token", J.obj []);
           ("access_token", J.str "Access Token");
           ("refresh_token", J.str "test");
           ("oauth_provenance", J.Null); ("login_owner_id", J.Null);
           ("account_id", J.str "account_id") ]);
      ("last_refresh", J.str now); ("agent_identity", J.Null);
      ("personal_access_token", J.Null); ("bedrock_api_key", J.Null);
      ("bedrock_access_keys", J.Null);
      ("client", J.str "create_client");
      ("storage",
       J.obj
         [ ("codex_home",
            J.str (Printf.sprintf "dummy-chatgpt-auth-%d" dummy_auth_id));
           ("mode", J.str "ephemeral");
           ("keyring_backend_kind", J.str "direct") ]) ]

let testing_manager auth codex_home agent_identity_authapi_base_url =
  { manager_default with
    mgr_codex_home = codex_home; mgr_cached_auth = auth;
    mgr_agent_identity_authapi_base_url = agent_identity_authapi_base_url }

let from_auth_for_testing_with_agent_identity_authapi_base_url auth base_url =
  testing_manager (Some auth) "non-existent"
    (Some (trim_end_slashes base_url))

let default_agent_identity_authapi_base_url () =
  match
    Codex_auth_modes.agent_identity_authapi_base_url ~chatgpt_base_url:None ()
  with
  | Ok url -> Some url
  | Error _ -> None

let from_auth_for_testing_with_home auth codex_home =
  testing_manager (Some auth) codex_home
    (default_agent_identity_authapi_base_url ())

let from_optional_auth_for_testing auth =
  testing_manager auth "non-existent"
    (default_agent_identity_authapi_base_url ())

let from_auth_for_testing auth = from_optional_auth_for_testing (Some auth)

(* for_local_logout: new_from_auth_config with env key disabled
   and no allowed-mode restriction. *)
let for_local_logout config =
  { config with
    mgr_enable_codex_api_key_env = false; mgr_allowed_auth_modes = None }

(* from_auth_storage: agent-identity base derived (.ok()), then
   load_auth with env key off and no restrictions. *)
let from_auth_storage_plan ~codex_home ~auth_credentials_store_mode
    ~chatgpt_base_url ~keyring_backend_kind ~auth_route_config =
  let agent_identity_base =
    match
      Codex_auth_modes.agent_identity_authapi_base_url
        ~chatgpt_base_url ()
    with
    | Ok url -> Some url
    | Error _ -> None
  in
  J.obj
    [ ("load_auth",
       J.obj
         [ ("codex_home", J.str codex_home);
           ("enable_codex_api_key_env", J.bool false);
           ("auth_credentials_store_mode",
            J.str auth_credentials_store_mode);
           ("allowed_login_methods", J.Null);
           ("forced_chatgpt_workspace_id", J.Null);
           ("chatgpt_base_url", opt_string_json chatgpt_base_url);
           ("keyring_backend_kind", J.str keyring_backend_kind);
           ("agent_identity_authapi_base_url",
            opt_string_json agent_identity_base);
           ("auth_route_config", auth_route_config);
           ("cached_auth", J.Null); ("allowed_auth_modes", J.Null) ]) ]

(* from_external_chatgpt_tokens / login_with_chatgpt_auth_tokens:
   from_external_access_token, then ChatgptAuthTokens state (or an
   ephemeral save for the login form). *)
let external_chatgpt_tokens_auth ~access_token_present ~chatgpt_account_id
    ~chatgpt_plan_type =
  if not access_token_present then
    Error (io_error "other" "external access token is required")
  else
    Ok
      { auth_default with
        auth_variant = Variant_chatgpt_auth_tokens;
        auth_account_id = Some chatgpt_account_id;
        auth_plan_type = chatgpt_plan_type }

let from_personal_access_token_plan ~access_token_present ~auth_route_config
    ~loaded =
  ignore auth_route_config;
  if not access_token_present then
    Error (io_error "other" "personal access token is required")
  else
    match loaded with
    | Error _ as e -> e
    | Ok auth -> Ok { auth with auth_variant = Variant_personal_access_token }

(* shared_* constructors: ownership and allowed-mode arms. *)
let shared_manager_plan ~auth_config ~enable_codex_api_key_env
    ~allowed_auth_modes ~ownership =
  J.obj
    [ ("auth_config", auth_config);
      ("enable_codex_api_key_env", J.bool enable_codex_api_key_env);
      ("allowed_auth_modes",
       match allowed_auth_modes with
       | Some modes -> J.arr (List.map J.str modes)
       | None -> J.Null);
      ("network_policy_ownership", J.str ownership) ]

(* ---------- enforce / load / login ladders ---------- *)

(* enforce_login_restrictions: derive the agent-identity base
   (.ok()), then the with-base ladder.  Managed-only restrictions
   (neither forced method nor workspace) pass without a load; a
   missing stored auth passes; method/workspace violations log
   out with the verbatim messages. *)
type enforce_outcome =
  | Enforce_ok
  | Enforce_logout of string
  | Enforce_error of J.t

let enforce_login_restrictions config ~loaded_auth =
  if
    config.mgr_forced_login_method = None
    && config.mgr_forced_chatgpt_workspace_id = None
  then Enforce_ok
  else
    match loaded_auth with
    | Error e -> Enforce_error e
    | Ok None -> Enforce_ok
    | Ok (Some auth) -> (
        let mode = api_auth_mode_of_variant auth.auth_variant in
        let method_violation =
          match (config.mgr_forced_login_method, mode) with
          | Some Forced_api, (A.Api_key | A.Bedrock_api_key
                             | A.Bedrock_access_keys) ->
              None
          | Some Forced_chatgpt, (A.Chatgpt | A.Chatgpt_auth_tokens
                                 | A.Headers | A.Agent_identity
                                 | A.Personal_access_token) ->
              None
          | Some Forced_api, _ ->
              Some
                "API key login is required, but ChatGPT is currently \
                 being used. Logging out."
          | Some Forced_chatgpt, _ ->
              Some
                "ChatGPT login is required, but an API key is currently \
                 being used. Logging out."
          | None, _ -> None
        in
        match method_violation with
        | Some message -> Enforce_logout message
        | None -> (
            match config.mgr_forced_chatgpt_workspace_id with
            | None -> Enforce_ok
            | Some expected -> (
                match auth.auth_variant with
                | Variant_api_key | Variant_bedrock_api_key
                | Variant_bedrock_access_keys ->
                    Enforce_ok
                | Variant_headers | Variant_agent_identity
                | Variant_personal_access_token ->
                    if
                      Option.is_some auth.auth_account_id
                      && List.mem (Option.get auth.auth_account_id) expected
                    then Enforce_ok
                    else
                      Enforce_logout
                        (match auth.auth_account_id with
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
                               (String.concat ", " expected))
                | Variant_chatgpt | Variant_chatgpt_auth_tokens -> (
                    match get_token_data auth with
                    | Error e ->
                        Enforce_logout
                          (Printf.sprintf
                             "Failed to load ChatGPT credentials while \
                              enforcing workspace restrictions: %s. \
                              Logging out."
                             (Option.value (J.get_string "message" e)
                                ~default:""))
                    | Ok tokens ->
                        if
                          Option.is_some tokens.token_account_id
                          && List.mem
                               (Option.get tokens.token_account_id)
                               expected
                        then Enforce_ok
                        else
                          Enforce_logout
                            (match tokens.token_account_id with
                             | Some actual ->
                                 Printf.sprintf
                                   "Login is restricted to workspace(s) \
                                    %s, but current credentials belong \
                                    to %s. Logging out."
                                   (String.concat ", " expected) actual
                             | None ->
                                 Printf.sprintf
                                   "Login is restricted to workspace(s) \
                                    %s, but current credentials lack a \
                                    workspace identifier. Logging out."
                                   (String.concat ", " expected))))))

(* load_auth_dot_json: commit guard, storage, load. *)
let load_auth_dot_json_plan ~codex_home ~auth_credentials_store_mode
    ~keyring_backend_kind ~guard ~loaded =
  match guard with
  | Error _ as e -> e
  | Ok () ->
      ignore (codex_home, auth_credentials_store_mode, keyring_backend_kind);
      loaded

(* load_auth_with_cached_auth: a WorkspaceDenied error with a
   cached auth present degrades to None; otherwise the loaded
   auth is filtered through allows_auth. *)
let load_auth_with_cached_auth mgr ~cached_auth_present ~loaded =
  match loaded with
  | Error e ->
      if
        cached_auth_present
        && J.get_string "source_type" e = Some "WorkspaceDenied"
      then Ok None
      else Error e
  | Ok None -> Ok None
  | Ok (Some auth) ->
      if manager_allows_auth mgr auth then Ok (Some auth) else Ok None

let load_auth_with_modes_plan ~enable_codex_api_key_env ~allowed_auth_modes =
  J.obj
    [ ("load_auth_with_cached_auth",
       J.obj
         [ ("enable_codex_api_key_env", J.bool enable_codex_api_key_env);
           ("allowed_auth_modes",
            match allowed_auth_modes with
            | Some modes -> J.arr (List.map J.str modes)
            | None -> J.Null);
           ("cached_auth", J.Null) ]) ]

(* login_with_access_token: classify, per-arm workspace gate and
   AuthDotJson shape, then save_auth.  Credential values never
   leave this module: only their presence/shape is reported. *)
let login_with_access_token_plan ~token_kind ~forced_chatgpt_workspace_id
    ~account_id ~chatgpt_base_url ~verified =
  match ensure_auth_workspace_allowed forced_chatgpt_workspace_id account_id
  with
  | Error _ as e -> e
  | Ok () -> (
      match token_kind with
      | `Personal_access_token ->
          Ok
            (J.obj
               [ ("auth_mode", J.Null);
                 ("tokens", J.Null); ("last_refresh", J.Null);
                 ("agent_identity", J.Null);
                 ("personal_access_token_present", J.bool true);
                 ("bedrock_api_key", J.Null);
                 ("bedrock_access_keys", J.Null);
                 ("save_auth", J.bool true) ])
      | `Agent_identity_jwt -> (
          match verified with
          | Error _ as e -> e
          | Ok () ->
              let base_url =
                trim_end_slashes
                  (Option.value chatgpt_base_url
                     ~default:"https://chatgpt.com/backend-api")
              in
              Ok
                (J.obj
                   [ ("auth_mode", J.str "agentIdentity");
                     ("tokens", J.Null); ("last_refresh", J.Null);
                     ("agent_identity", J.str "jwt");
                     ("personal_access_token", J.Null);
                     ("bedrock_api_key", J.Null);
                     ("bedrock_access_keys", J.Null);
                     ("verified_base_url", J.str base_url);
                     ("save_auth", J.bool true) ])))

let login_with_chatgpt_auth_tokens_plan ~from_external ~saved =
  match from_external with
  | Error _ as e -> e
  | Ok () ->
      ignore saved;
      Ok
        (J.obj
           [ ("save_auth",
              J.obj
                [ ("mode", J.str "ephemeral");
                  ("keyring_backend_kind", J.str "direct") ]) ])

(* ---------- logout / refresh / reload / restrict / save / set ---------- *)

let ensure_logout_allowed mgr =
  if mgr.mgr_workload_identity_selected then
    Error
      (io_error "permission_denied"
         "workload identity auth is managed by the host and cannot be \
          logged out")
  else Ok ()

(* logout_with_inactive_accounts step order. *)
let logout_with_inactive_accounts_plan mgr ~inactive_count ~logout_result =
  match ensure_logout_allowed mgr with
  | Error _ as e -> e
  | Ok () ->
      Ok
        (J.obj
           [ ("steps",
              J.arr
                (List.map J.str
                   ([ "collect_cached_grant"; "logout_all_stores" ]
                    @ (match logout_result with
                       | Error _ -> [ "revoke_removed_grants"; "return_error" ]
                       | Ok _ ->
                           [ Printf.sprintf "collect_inactive_grants:%d"
                               inactive_count;
                             "collect_cached_grant";
                             "invalidate_pending_auth_reads";
                             "clear_external_auth"; "reload";
                             "revoke_removed_grants" ]))));
             ("result",
              match logout_result with
              | Ok removed -> J.bool removed
              | Error e -> e) ])

let logout_with_revoke_plan ~logout_result =
  J.obj
    [ ("steps",
       J.arr
         (List.map J.str [ "logout_all_stores"; "revoke_removed_grants" ]));
      ("result",
       match logout_result with Ok removed -> J.bool removed | Error e -> e) ]

let codex_api_key_env_var = "CODEX_API_KEY"

let read_codex_api_key_from_env ?(getenv = Sys.getenv_opt) () =
  match getenv codex_api_key_env_var with
  | Some v when String.trim v <> "" -> Some (String.trim v)
  | _ -> None

(* auths_equal_for_refresh arm table. *)
let auths_equal_for_refresh a b =
  match (a, b) with
  | None, None -> true
  | Some a, Some b ->
      let mode_a = api_auth_mode_of_variant a.auth_variant in
      let mode_b = api_auth_mode_of_variant b.auth_variant in
      if mode_a <> mode_b then false
      else
        (match mode_a with
         | A.Chatgpt -> a.auth_current_auth_json = b.auth_current_auth_json
         | A.Chatgpt_auth_tokens ->
             get_current_token_data a = get_current_token_data b
         | _ -> a.auth_raw = b.auth_raw)
  | _ -> false

let refresh_failure_for_auth mgr auth =
  if mgr.mgr_inner_read_poisoned then None
  else
    match mgr.mgr_permanent_refresh_failure with
    | Some (failure_auth, error)
      when auths_equal_for_refresh (Some auth) (Some failure_auth) ->
        Some error
    | _ -> None

let refresh_token_if_unchanged_plan expected_auth =
  J.obj
    [ ("refresh_token_with_reason",
       J.obj
         [ ("reason", J.str "forced");
           ("expected_auth", auth_to_json expected_auth) ]) ]

type refresh_token_error =
  | Refresh_permanent of string * string (* reason, message *)
  | Refresh_transient of string
  | Refresh_policy of string

let failed_reason = function
  | Refresh_permanent (reason, _) -> Some reason
  | Refresh_transient _ | Refresh_policy _ -> None

let permanent_external_auth_error message =
  Refresh_permanent ("other", message)

(* reload_with_cached_auth loop decision for one iteration. *)
type reload_step =
  | Reload_external_present
  | Reload_published of bool
  | Reload_poisoned
  | Reload_retry
  | Reload_error of J.t

let reload_step mgr ~generation ~has_external_auth ~loaded ~publication =
  ignore generation;
  if has_external_auth then Reload_external_present
  else
    match loaded with
    | Error e -> Reload_error e
    | Ok _ -> (
        match publication with
        | Some changed -> Reload_published changed
        | None ->
            if mgr.mgr_inner_poisoned then Reload_poisoned else Reload_retry)

let reload_poisoned_error =
  io_error "other" "credential cache is unavailable"

(* restrict_auth_modes: poisoned policy wording; the new set is
   intersected with any previous restriction, order preserved. *)
let restrict_auth_modes mgr modes =
  if mgr.mgr_allowed_modes_poisoned then
    Error (io_error "other" "credential policy is unavailable")
  else
    let modes =
      match mgr.mgr_allowed_auth_modes with
      | Some previous -> List.filter (fun m -> List.mem m previous) modes
      | None -> modes
    in
    Ok { mgr with mgr_allowed_auth_modes = Some modes }

(* save_auth_with_policy: storage, saved-accounts policy stamp,
   write lock, save. *)
let save_auth_with_policy_plan ~codex_home ~auth_credentials_store_mode
    ~keyring_backend_kind ~saved_accounts ~lock_result ~save_result =
  match lock_result with
  | Error _ as e -> e
  | Ok () ->
      ignore (codex_home, auth_credentials_store_mode, keyring_backend_kind);
      (match save_result with
       | Error _ as e -> e
       | Ok () ->
           Ok
             (J.obj
                [ ("saved_accounts_policy", saved_accounts);
                  ("saved", J.bool true) ]))

let set_external_auth mgr ~install_result =
  if mgr.mgr_workload_identity_selected then
    Error
      (permanent_external_auth_error
         "workload identity auth cannot be replaced at runtime")
  else install_result

(* set_forced_chatgpt_workspace_id: inner write fence first; a
   poisoned fence or workspace lock, or an unchanged value, is a
   silent no-op; a change bumps the generation. *)
let set_forced_chatgpt_workspace_id mgr workspace_id =
  if mgr.mgr_inner_poisoned || mgr.mgr_forced_workspace_poisoned then
    (mgr, false)
  else if mgr.mgr_forced_chatgpt_workspace_id = workspace_id then
    (mgr, false)
  else
    ( { mgr with
        mgr_forced_chatgpt_workspace_id = workspace_id;
        mgr_auth_change_generation =
          Int64.succ mgr.mgr_auth_change_generation },
      true )

(* workload_identity_account: Api arm from workload metadata,
   else Chatgpt arm needing user + workspace ids. *)
let workload_identity_account mgr =
  if not mgr.mgr_workload_identity_selected then None
  else
    match mgr.mgr_cached_auth with
    | None -> None
    | Some auth -> (
        match J.get "api_workload_identity" auth.auth_raw with
        | Some (J.Obj _ as meta) ->
            Some
              (J.obj
                 [ ("kind", J.str "api");
                   ("service_account_id",
                    opt_string_json (J.get_string "user_id" meta));
                   ("project_id",
                    opt_string_json (J.get_string "api_project_id" meta)) ])
        | _ -> (
            match (auth.auth_chatgpt_user_id, auth.auth_account_id) with
            | Some user_id, Some workspace_id ->
                Some
                  (J.obj
                     [ ("kind", J.str "chatgpt");
                       ("principal_id", J.str user_id);
                       ("workspace_id", J.str workspace_id);
                       ("email", opt_string_json (get_account_email auth)) ])
            | _ -> None))

(* ---------- saved accounts / workspace switching ---------- *)

let missing_login_error =
  io_error "not_found" "This account is no longer signed in"

(* begin_account_change ladder over supplied document state. *)
let begin_account_change_plan ~selected ~document ~active_id ~active_tokens
    ~auth_for_saved =
  match selected with
  | Error _ as e -> e
  | Ok () -> (
      match document with
      | Error _ as e -> e
      | Ok () ->
          if active_id = None || active_tokens = None then
            Error missing_login_error
          else
            match auth_for_saved with
            | Error _ as e -> e
            | Ok () ->
                Ok
                  (J.obj
                     [ ("track_browser_source", J.bool true);
                       ("account_change_source", J.bool true) ]))

let saved_document_plan ~selected ~document =
  match selected with
  | Error _ as e -> e
  | Ok () -> document

(* workspace_login gate ladder, verbatim wordings. *)
let workspace_login mgr ~session_id ~workspace_id ~connection =
  match mgr.mgr_cached_auth with
  | Some auth when auth.auth_variant = Variant_chatgpt -> (
      match auth.auth_current_auth_json with
      | None -> Error (io_error "other" "Missing managed login")
      | Some original ->
          if mgr.mgr_managed_session_id <> Some session_id then
            Error (io_error "other" "The active login changed")
          else
            Ok
              (J.obj
                 [ ("storage", J.str "chatgpt_storage");
                   ("original_present", J.bool (original <> J.Null));
                   ("workspace_id", J.str workspace_id);
                   ("email", opt_string_json (get_account_email auth));
                   ("connection", opt_string_json connection) ]))
  | _ ->
      Error
        (io_error "other" "Workspace sign-in requires a managed login")

(* ---------- JSON adapters for the registered census entries ---------- *)

let from_jwt_json ~jwt ~chatgpt_base_url ~agent_identity_authapi_base_url
    ~auth_route_config =
  let verified =
    if string_or_empty jwt = "" then
      Error (io_error "other" "agent identity jwt is required")
    else Ok (J.obj [ ("record", J.bool true) ])
  in
  result_json ~ok_key:"auth"
    (agent_identity_from_jwt ~jwt:(string_or_empty jwt)
       ~chatgpt_base_url:(string_or_empty chatgpt_base_url)
       ~agent_identity_authapi_base_url:
         (string_or_empty agent_identity_authapi_base_url)
       ~auth_route_config ~verified_record:verified
       ~from_record:(fun record base ->
         Ok
           (J.obj
              [ ("variant", J.str "AgentIdentity"); ("record", record);
                ("agent_identity_authapi_base_url", J.str base) ])))

let is_retryable_io_registration_error_json ~err =
  J.obj [ ("retryable", J.bool (is_retryable_io_registration_error err)) ]

let run_task_id_json () =
  result_json ~ok_key:"task_id"
    (Result.map J.str (run_task_id None))

let account_login_is_current_json ~expected =
  let expected = auth_of_json expected in
  let mgr =
    match J.get "manager" expected.auth_raw with
    | Some m -> manager_of_json m
    | None -> manager_default
  in
  let stored =
    match J.get "stored_tokens" expected.auth_raw with
    | Some (J.Obj _ as t) -> Ok (Some (token_data_of_json t))
    | _ -> Ok None
  in
  result_json ~ok_key:"current"
    (Result.map J.bool
       (account_login_is_current mgr expected ~stored_tokens:stored))

let account_plan_type_json () =
  J.obj
    [ ("plan_type",
       opt_string_json (account_plan_type auth_default)) ]

let allowed_login_methods_json () =
  J.obj
    [ ("allowed_login_methods",
       J.arr
         (List.map
            (fun m -> J.str (forced_login_method_to_string m))
            (manager_allowed_login_methods manager_default))) ]

let allows_auth_json ~auth =
  J.obj
    [ ("allows_auth",
       J.bool (manager_allows_auth manager_default (auth_of_json auth))) ]

let auth_change_receiver_json () = auth_change_receiver manager_default
let auth_change_state_receiver_json () =
  auth_change_state_receiver manager_default

let auth_state_changed_json () =
  J.obj
    [ ("auth_state_changed",
       match auth_state_changed manager_default with
       | Some b -> J.bool b
       | None -> J.Null) ]

let auth_with_http_client_factory_json () =
  J.obj
    [ ("auth_with_factory",
       match
         auth_with_http_client_factory manager_default ~auth_result:None
       with
       | Some (auth, factory) ->
           J.obj [ ("auth", auth_to_json auth); ("factory", J.str factory) ]
       | None -> J.Null) ]

let clear_external_auth_json () =
  let mgr, cleared = clear_external_auth manager_default in
  J.obj
    [ ("cleared", J.bool cleared); ("manager", manager_to_json mgr) ]

let create_dummy_chatgpt_auth_for_testing_json () =
  create_dummy_chatgpt_auth_for_testing ~now:"1970-01-01T00:00:00Z"

let effective_chatgpt_workspaces_json () =
  J.obj
    [ ("effective_chatgpt_workspaces",
       match manager_effective_chatgpt_workspaces manager_default with
       | Some ws -> J.arr (List.map J.str ws)
       | None -> J.Null) ]

let enforce_login_restrictions_json ~config =
  let config = manager_of_json config in
  let loaded =
    match config.mgr_cached_auth with
    | Some auth -> Ok (Some auth)
    | None -> Ok None
  in
  match enforce_login_restrictions config ~loaded_auth:loaded with
  | Enforce_ok -> J.obj [ ("ok", J.bool true) ]
  | Enforce_logout message ->
      J.obj [ ("ok", J.bool false); ("logout_message", J.str message) ]
  | Enforce_error e -> J.obj [ ("ok", J.bool false); ("error", e) ]

let failed_reason_json () =
  J.obj
    [ ("failed_reason",
       opt_string_json (failed_reason (Refresh_transient ""))) ]

let for_local_logout_json ~config =
  manager_to_json (for_local_logout (manager_of_json config))

let from_auth_for_testing_json ~auth =
  manager_to_json (from_auth_for_testing (auth_of_json auth))

let from_auth_for_testing_with_agent_identity_authapi_base_url_json ~auth
    ~agent_identity_authapi_base_url =
  manager_to_json
    (from_auth_for_testing_with_agent_identity_authapi_base_url
       (auth_of_json auth)
       (string_or_empty agent_identity_authapi_base_url))

let from_auth_for_testing_with_home_json ~auth ~codex_home =
  manager_to_json
    (from_auth_for_testing_with_home (auth_of_json auth)
       (string_or_empty codex_home))

let from_auth_storage_json ~codex_home ~auth_credentials_store_mode
    ~chatgpt_base_url ~keyring_backend_kind ~auth_route_config =
  from_auth_storage_plan ~codex_home:(string_or_empty codex_home)
    ~auth_credentials_store_mode:(string_or_empty auth_credentials_store_mode)
    ~chatgpt_base_url:(string_of_json chatgpt_base_url)
    ~keyring_backend_kind:(string_or_empty keyring_backend_kind)
    ~auth_route_config

let from_external_chatgpt_tokens_json ~access_token ~chatgpt_account_id
    ~chatgpt_plan_type =
  result_json ~ok_key:"auth"
    (Result.map auth_to_json
       (external_chatgpt_tokens_auth
          ~access_token_present:(string_or_empty access_token <> "")
          ~chatgpt_account_id:(string_or_empty chatgpt_account_id)
          ~chatgpt_plan_type:(string_of_json chatgpt_plan_type)))

let from_optional_auth_for_testing_json ~auth =
  let auth =
    match auth with J.Obj _ -> Some (auth_of_json auth) | _ -> None
  in
  manager_to_json (from_optional_auth_for_testing auth)

let from_personal_access_token_json ~access_token ~auth_route_config =
  result_json ~ok_key:"auth"
    (Result.map auth_to_json
       (from_personal_access_token_plan
          ~access_token_present:(string_or_empty access_token <> "")
          ~auth_route_config ~loaded:(Ok auth_default)))

let get_account_email_json () =
  J.obj [ ("email", opt_string_json (get_account_email auth_default)) ]

let get_api_auth_mode_json () =
  J.obj
    [ ("api_auth_mode",
       match get_api_auth_mode manager_default with
       | Some mode -> J.str (A.auth_mode_to_string mode)
       | None -> J.Null) ]

let get_token_data_json () =
  result_json ~ok_key:"token_data"
    (Result.map (fun t -> t.token_raw) (get_token_data auth_default))

let is_chatgpt_auth_json () =
  J.obj [ ("is_chatgpt_auth", J.bool (is_chatgpt_auth auth_default)) ]

let is_chatgpt_refresh_unsettled_json ~auth =
  result_json ~ok_key:"unsettled"
    (Result.map J.bool
       (is_chatgpt_refresh_unsettled manager_default (auth_of_json auth)))

let is_external_chatgpt_auth_active_json () =
  J.obj
    [ ("active", J.bool (is_external_chatgpt_auth_active manager_default)) ]

let is_external_chatgpt_tokens_json () =
  J.obj
    [ ("is_external_chatgpt_tokens",
       J.bool (is_external_chatgpt_tokens auth_default)) ]

let is_login_method_allowed_json ~method_ =
  let method_ =
    Option.value
      (Option.bind (string_of_json method_) forced_login_method_of_string)
      ~default:Forced_chatgpt
  in
  J.obj
    [ ("allowed",
       J.bool (manager_is_login_method_allowed manager_default method_)) ]

let load_auth_dot_json_json ~codex_home ~auth_credentials_store_mode
    ~keyring_backend_kind =
  result_json ~ok_key:"auth_dot_json"
    (load_auth_dot_json_plan ~codex_home:(string_or_empty codex_home)
       ~auth_credentials_store_mode:
         (string_or_empty auth_credentials_store_mode)
       ~keyring_backend_kind:(string_or_empty keyring_backend_kind)
       ~guard:(Ok ()) ~loaded:(Ok J.Null))

let load_auth_with_cached_auth_json ~enable_codex_api_key_env
    ~allowed_auth_modes ~cached_auth =
  ignore (enable_codex_api_key_env, allowed_auth_modes);
  result_json ~ok_key:"auth"
    (Result.map
       (function Some a -> auth_to_json a | None -> J.Null)
       (load_auth_with_cached_auth manager_default
          ~cached_auth_present:(cached_auth <> J.Null)
          ~loaded:(Ok None)))

let load_auth_with_modes_json ~enable_codex_api_key_env ~allowed_auth_modes =
  load_auth_with_modes_plan
    ~enable_codex_api_key_env:
      (bool_of_json false enable_codex_api_key_env)
    ~allowed_auth_modes:(opt_strings_of_json allowed_auth_modes)

let login_with_access_token_json ~codex_home ~access_token
    ~auth_credentials_store_mode ~forced_chatgpt_workspace_id
    ~chatgpt_base_url ~keyring_backend_kind ~auth_route_config =
  ignore
    ( codex_home, auth_credentials_store_mode, keyring_backend_kind,
      auth_route_config );
  let token = string_or_empty access_token in
  let token_kind =
    match Codex_auth_modes.classify_codex_access_token token with
    | Codex_auth_modes.Personal_access_token _ -> `Personal_access_token
    | Codex_auth_modes.Agent_identity_jwt _ -> `Agent_identity_jwt
  in
  result_json ~ok_key:"auth_dot_json"
    (login_with_access_token_plan ~token_kind
       ~forced_chatgpt_workspace_id:
         (opt_strings_of_json forced_chatgpt_workspace_id)
       ~account_id:"" ~chatgpt_base_url:(string_of_json chatgpt_base_url)
       ~verified:(Ok ()))

let login_with_chatgpt_auth_tokens_json ~codex_home ~access_token
    ~chatgpt_account_id ~chatgpt_plan_type =
  ignore (codex_home, chatgpt_account_id, chatgpt_plan_type);
  result_json ~ok_key:"saved"
    (login_with_chatgpt_auth_tokens_plan
       ~from_external:
         (if string_or_empty access_token = "" then
            Error (io_error "other" "external access token is required")
          else Ok ())
       ~saved:(Ok ()))

let logout_with_inactive_accounts_json ~inactive =
  let inactive_count =
    match inactive with J.Arr xs -> List.length xs | _ -> 0
  in
  result_json ~ok_key:"logout"
    (logout_with_inactive_accounts_plan manager_default ~inactive_count
       ~logout_result:(Ok false))

let logout_with_revoke_json ~codex_home ~auth_credentials_store_mode
    ~keyring_backend_kind ~auth_route_config =
  ignore
    ( codex_home, auth_credentials_store_mode, keyring_backend_kind,
      auth_route_config );
  logout_with_revoke_plan ~logout_result:(Ok false)

let read_codex_api_key_from_env_json () =
  J.obj
    [ ("env_var", J.str codex_api_key_env_var);
      ("present", J.bool (read_codex_api_key_from_env () <> None)) ]

let refresh_failure_for_auth_json ~auth =
  J.obj
    [ ("refresh_failure",
       match refresh_failure_for_auth manager_default (auth_of_json auth) with
       | Some e -> e
       | None -> J.Null) ]

let refresh_token_if_unchanged_json ~expected_auth =
  refresh_token_if_unchanged_plan (auth_of_json expected_auth)

let reload_with_cached_auth_json () =
  match
    reload_step manager_default ~generation:0L ~has_external_auth:false
      ~loaded:(Ok None) ~publication:(Some false)
  with
  | Reload_published changed ->
      J.obj [ ("ok", J.bool true); ("changed", J.bool changed) ]
  | Reload_external_present ->
      J.obj [ ("ok", J.bool true); ("changed", J.bool false) ]
  | Reload_poisoned ->
      J.obj [ ("ok", J.bool false); ("error", reload_poisoned_error) ]
  | Reload_retry -> J.obj [ ("retry", J.bool true) ]
  | Reload_error e -> J.obj [ ("ok", J.bool false); ("error", e) ]

let restrict_auth_modes_json ~modes =
  result_json ~ok_key:"manager"
    (Result.map manager_to_json
       (restrict_auth_modes manager_default (strings_of_json modes)))

let save_auth_with_policy_json ~codex_home ~auth
    ~auth_credentials_store_mode ~keyring_backend_kind ~saved_accounts =
  ignore auth;
  result_json ~ok_key:"saved"
    (save_auth_with_policy_plan ~codex_home:(string_or_empty codex_home)
       ~auth_credentials_store_mode:
         (string_or_empty auth_credentials_store_mode)
       ~keyring_backend_kind:(string_or_empty keyring_backend_kind)
       ~saved_accounts ~lock_result:(Ok ()) ~save_result:(Ok ()))

let set_external_auth_json ~external_auth =
  ignore external_auth;
  match set_external_auth manager_default ~install_result:(Ok ()) with
  | Ok () -> J.obj [ ("ok", J.bool true) ]
  | Error (Refresh_permanent (reason, message)) ->
      J.obj
        [ ("ok", J.bool false); ("reason", J.str reason);
          ("message", J.str message) ]
  | Error _ -> J.obj [ ("ok", J.bool false) ]

let set_forced_chatgpt_workspace_id_json ~workspace_id =
  let mgr, changed =
    set_forced_chatgpt_workspace_id manager_default
      (opt_strings_of_json workspace_id)
  in
  J.obj
    [ ("changed", J.bool changed); ("manager", manager_to_json mgr) ]

let shared_for_auxiliary_client_json ~auth_config =
  shared_manager_plan ~auth_config ~enable_codex_api_key_env:false
    ~allowed_auth_modes:None ~ownership:"shared"

let shared_from_auth_config_json ~auth_config ~enable_codex_api_key_env =
  shared_manager_plan ~auth_config
    ~enable_codex_api_key_env:
      (bool_of_json false enable_codex_api_key_env)
    ~allowed_auth_modes:None ~ownership:"primary"

let shared_from_auth_config_with_auth_modes_json ~auth_config
    ~enable_codex_api_key_env ~allowed_auth_modes =
  shared_manager_plan ~auth_config
    ~enable_codex_api_key_env:
      (bool_of_json false enable_codex_api_key_env)
    ~allowed_auth_modes:(Some (strings_of_json allowed_auth_modes))
    ~ownership:"primary"

let shared_from_config_with_auth_modes_json ~config
    ~enable_codex_api_key_env ~allowed_auth_modes =
  shared_manager_plan ~auth_config:config
    ~enable_codex_api_key_env:
      (bool_of_json false enable_codex_api_key_env)
    ~allowed_auth_modes:(Some (strings_of_json allowed_auth_modes))
    ~ownership:"primary"

let workload_identity_account_json () =
  J.obj
    [ ("workload_identity_account",
       match workload_identity_account manager_default with
       | Some v -> v
       | None -> J.Null) ]

let begin_account_change_json () =
  result_json ~ok_key:"account_change"
    (begin_account_change_plan ~selected:(Ok ()) ~document:(Ok ())
       ~active_id:None ~active_tokens:None ~auth_for_saved:(Ok ()))

let saved_document_json () =
  result_json ~ok_key:"document"
    (saved_document_plan ~selected:(Ok ()) ~document:(Ok J.Null))

let workspace_login_json ~session_id ~workspace_id ~connection =
  result_json ~ok_key:"workspace_login"
    (workspace_login manager_default
       ~session_id:(string_or_empty session_id)
       ~workspace_id:(string_or_empty workspace_id)
       ~connection:(string_of_json connection))

let codex_provider_auth_manager_root_registry =
  [ "from_jwt"; "is_retryable_io_registration_error"; "run_task_id";
    "account_login_is_current"; "account_plan_type";
    "allowed_login_methods"; "allows_auth"; "auth_change_receiver";
    "auth_change_state_receiver"; "auth_state_changed";
    "auth_with_http_client_factory"; "clear_external_auth";
    "create_dummy_chatgpt_auth_for_testing";
    "effective_chatgpt_workspaces"; "enforce_login_restrictions";
    "failed_reason"; "for_local_logout"; "from_auth_for_testing";
    "from_auth_for_testing_with_agent_identity_authapi_base_url";
    "from_auth_for_testing_with_home"; "from_auth_storage";
    "from_external_chatgpt_tokens"; "from_optional_auth_for_testing";
    "from_personal_access_token"; "get_account_email";
    "get_api_auth_mode"; "get_token_data"; "is_chatgpt_auth";
    "is_chatgpt_refresh_unsettled"; "is_external_chatgpt_auth_active";
    "is_external_chatgpt_tokens"; "is_login_method_allowed";
    "load_auth_dot_json"; "load_auth_with_cached_auth";
    "load_auth_with_modes"; "login_with_access_token";
    "login_with_chatgpt_auth_tokens"; "logout_with_inactive_accounts";
    "logout_with_revoke"; "read_codex_api_key_from_env";
    "refresh_failure_for_auth"; "refresh_token_if_unchanged";
    "reload_with_cached_auth"; "restrict_auth_modes";
    "save_auth_with_policy"; "set_external_auth";
    "set_forced_chatgpt_workspace_id"; "shared_for_auxiliary_client";
    "shared_from_auth_config";
    "shared_from_auth_config_with_auth_modes";
    "shared_from_config_with_auth_modes"; "workload_identity_account";
    "begin_account_change"; "saved_document"; "workspace_login" ]

let codex_provider_auth_manager_root_registry_count =
  List.length codex_provider_auth_manager_root_registry
