(* Completeness deepening round 29 (appserver round 28 dispatch):
   executable semantic transcription of the account login / logout /
   refresh decision core behind the 50 blocked
   app-server/tests/suite/v2/account.rs census entries.

   Upstream sources (openai/codex 52baeae):
   - app-server/src/request_processors/account_processor.rs
     (login_v2, login_api_key_common, login_amazon_bedrock_v2,
     login_chatgpt_common, start_browser_login,
     login_chatgpt_device_code_response, cancel_login_response,
     login_chatgpt_auth_tokens_response,
     send_account_login_notifications,
     send_chatgpt_login_completion_notifications, logout_common,
     logout_v2, refresh_token_if_requested, load_latest_config,
     logout_configured_account, clear_account_configuration)
   - app-server/src/request_processors/bedrock_auth.rs
     (prepare_bedrock_provider, clear_user_model_provider_if_bedrock)
   - app-server/src/external_auth.rs (refresh bridge decisions)
   - login/src/auth/{bedrock_api_key,bedrock_access_keys,storage}.rs
     (persisted auth.json shapes, AuthMode wire values)
   - protocol/src/auth.rs (AuthMode has_chatgpt_account /
     uses_codex_backend)

   Live login server, token endpoint, credential store/keyring,
   enterprise IdP cleanup and cloud config fetch stay behind these
   decisions; every function here is the pure decision the live
   path makes. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/account_processor.rs";
    "app-server/src/request_processors/bedrock_auth.rs";
    "app-server/src/external_auth.rs";
    "login/src/auth/bedrock_api_key.rs";
    "login/src/auth/bedrock_access_keys.rs";
    "login/src/auth/storage.rs";
    "protocol/src/auth.rs";
  ]

let trim = String.trim

(* ---- auth modes (protocol/src/auth.rs) ---------------------------- *)

type auth_mode =
  | Api_key
  | Chatgpt
  | Chatgpt_auth_tokens
  | Headers
  | Agent_identity
  | Personal_access_token
  | Bedrock_api_key
  | Bedrock_access_keys

let auth_mode_wire = function
  | Api_key -> "apikey"
  | Chatgpt -> "chatgpt"
  | Chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Headers -> "headers"
  | Agent_identity -> "agentIdentity"
  | Personal_access_token -> "personalAccessToken"
  | Bedrock_api_key -> "bedrockApiKey"
  | Bedrock_access_keys -> "bedrockAccessKeys"

(* api_auth_mode wire (v2 AuthMode) differs for api key only. *)
let api_auth_mode_wire = function
  | Api_key -> "apiKey"
  | mode -> auth_mode_wire mode

let has_chatgpt_account = function
  | Chatgpt | Chatgpt_auth_tokens | Personal_access_token -> true
  | Api_key | Headers | Agent_identity | Bedrock_api_key
  | Bedrock_access_keys ->
      false

let uses_codex_backend = function
  | Chatgpt | Chatgpt_auth_tokens | Headers | Agent_identity
  | Personal_access_token ->
      true
  | Api_key | Bedrock_api_key | Bedrock_access_keys -> false

(* ---- shared guard errors ------------------------------------------ *)

let external_auth_active_error =
  "External auth is active. Use account/login/start \
   (chatgptAuthTokens) to update it or account/logout to clear it."

let configured_auth_owned_by_host_error =
  "Configured external authentication is owned by the app-server \
   host and cannot be changed through account RPCs."

type forced_login_method = Forced_api | Forced_chatgpt | Forced_none

let login_method_allowed ~forced method_ =
  match (forced, method_) with
  | Forced_none, _ -> true
  | Forced_api, Forced_api -> true
  | Forced_chatgpt, Forced_chatgpt -> true
  | _ -> false

(* ensure_provider_login_allowed: workload identity first, then
   external chatgpt auth, then forced-method gate. *)
let provider_login_guard ~workload_identity ~external_chatgpt_active
    ~forced ~provider_name =
  if workload_identity then Error configured_auth_owned_by_host_error
  else if external_chatgpt_active then Error external_auth_active_error
  else if not (login_method_allowed ~forced Forced_api) then
    Error
      (Printf.sprintf "%s is disabled. Use ChatGPT login instead."
         provider_name)
  else Ok ()

let api_key_login_guard ~external_chatgpt_active ~forced =
  if external_chatgpt_active then Error external_auth_active_error
  else if not (login_method_allowed ~forced Forced_api) then
    Error "API key login is disabled. Use ChatGPT login instead."
  else Ok ()

let chatgpt_login_guard ~external_chatgpt_active ~forced =
  if external_chatgpt_active then Error external_auth_active_error
  else if not (login_method_allowed ~forced Forced_chatgpt) then
    Error "ChatGPT login is disabled. Use API key login instead."
  else Ok ()

let external_tokens_login_guard ~forced =
  if not (login_method_allowed ~forced Forced_chatgpt) then
    Error "External ChatGPT auth is disabled. Use API key login instead."
  else Ok ()

(* ---- login completion / account-updated notifications ------------- *)

type login_notification = {
  login_id : string option;
  success : bool;
  error : string option;
}

(* send_account_login_notifications: a successful login whose
   post-login account read fails is downgraded to failure with the
   read error; account/updated is emitted only when the (original)
   login succeeded, after account/login/completed.  Owner-generation
   change during the read suppresses guardian/plugin refresh but
   not the notifications themselves. *)
let login_notifications ~login_id ~success ~error ~account_read_error
    ~auth_mode ~plan_type =
  let payload =
    if success then
      match account_read_error with
      | Some read_error ->
          { login_id; success = false; error = Some read_error }
      | None -> { login_id; success = true; error = None }
    else { login_id; success = false; error }
  in
  let completed =
    ( "account/login/completed",
      payload.login_id,
      payload.success,
      payload.error,
      None,
      None )
  in
  if success then
    [
      completed;
      ( "account/updated",
        None,
        true,
        None,
        Option.map api_auth_mode_wire auth_mode,
        plan_type );
    ]
  else [ completed ]

let account_updated_payload ~auth_mode ~plan_type =
  ( Option.map api_auth_mode_wire auth_mode,
    plan_type,
    (* reason *) None )

(* send_chatgpt_login_completion_notifications: after reload, an
   owner-generation change downgrades success before notifications;
   same-owner token refresh (generation unchanged in owner terms)
   preserves success. *)
let chatgpt_completion_outcome ~success ~error ~owner_changed =
  if success && owner_changed then
    (false, Some "account changed before sign-in completed")
  else (success, error)

(* Same-owner refresh stages: refresh during routing check,
   requirements load, or account-read requirements all keep the
   login successful and route with the refreshed token. *)
type refresh_stage =
  | Refresh_during_routing
  | Refresh_during_requirements
  | Refresh_during_account_read_requirements

let routing_tokens_after_same_owner_refresh ~stage ~delayed_is_routing =
  match stage with
  | Refresh_during_routing when delayed_is_routing ->
      [ "initial"; "refreshed" ]
  | Refresh_during_requirements -> [ "initial"; "refreshed" ]
  | _ -> [ "refreshed" ]

(* ---- api key login ------------------------------------------------- *)

(* login_api_key_common order: guard, cancel active login, persist,
   reload auth, clear chatgpt config loader.  Save failure is
   internal "failed to save api key: {err}" with no notifications. *)
let api_key_login_plan ~external_chatgpt_active ~forced ~save_ok =
  match api_key_login_guard ~external_chatgpt_active ~forced with
  | Error _ as e -> e
  | Ok () ->
      if save_ok then
        Ok
          [
            "cancel_active_login";
            "persist_api_key";
            "reload_auth";
            "clear_chatgpt_config_loader";
            "invalidate_model_catalog";
            "notify_login_completed";
            "notify_account_updated";
          ]
      else Error "failed to save api key"

(* ---- bedrock login ------------------------------------------------- *)

type bedrock_credentials =
  | Bedrock_key of string
  | Bedrock_keys of {
      access_key_id : string;
      secret_access_key : string;
      session_token : string option;
    }

let validate_bedrock_credentials = function
  | Bedrock_key api_key ->
      if trim api_key = "" then
        Error "Amazon Bedrock API key must not be empty."
      else Ok ()
  | Bedrock_keys { access_key_id; secret_access_key; _ } ->
      if trim access_key_id = "" || trim secret_access_key = "" then
        Error "AWS access key ID and secret access key must not be empty."
      else Ok ()

(* Trimmed persisted credentials; blank session token is dropped. *)
let normalized_bedrock_credentials = function
  | Bedrock_key api_key -> Bedrock_key (trim api_key)
  | Bedrock_keys { access_key_id; secret_access_key; session_token } ->
      Bedrock_keys
        {
          access_key_id = trim access_key_id;
          secret_access_key = trim secret_access_key;
          session_token =
            (match session_token with
            | Some token when trim token <> "" -> Some (trim token)
            | _ -> None);
        }

let bedrock_auth_mode = function
  | Bedrock_key _ -> Bedrock_api_key
  | Bedrock_keys _ -> Bedrock_access_keys

(* prepare_bedrock_provider settings: aws.profile always cleared;
   aws.region written only for access-keys login (api-key login
   keeps the existing region setting, region lives in auth). *)
let bedrock_provider_settings ~credentials ~region =
  ("aws.profile", None)
  ::
  (match credentials with
  | Bedrock_keys _ -> [ ("aws.region", Some (trim region)) ]
  | Bedrock_key _ -> [])

let bedrock_provider_id_wire = function
  | `Amazon_bedrock -> "amazon-bedrock"
  | `Amazon_bedrock_runtime -> "amazon-bedrock-runtime"

(* Session-flag override rejection (prepare_provider_config): an
   overridden model_provider naming a different provider, or an
   overridden aws.profile/aws.region the write would touch, fails
   before any auth/config change and with no notifications.  An
   override already naming the target bedrock provider is allowed. *)
let bedrock_override_check ~target_provider ~model_provider_override
    ~aws_overrides ~credentials =
  match model_provider_override with
  | Some overridden when overridden <> target_provider ->
      Error "Cannot configure `model_provider`: Overridden by session flags"
  | _ -> (
      let touched =
        "aws.profile"
        ::
        (match credentials with
        | Bedrock_keys _ -> [ "aws.region" ]
        | Bedrock_key _ -> [])
      in
      match
        List.find_opt (fun field -> List.mem field touched) aws_overrides
      with
      | Some field ->
          Error
            (Printf.sprintf
               "Cannot configure `model_providers.%s.%s`: Overridden \
                by session flags"
               target_provider field)
      | None -> Ok ())

let bedrock_credential_export_error =
  "Amazon Bedrock is configured to use `aws.credential_export`. \
   Please clear this setting to use another sign-in method."

(* login_amazon_bedrock_v2 order: provider guard, credential
   validation, region support, cancel active login, prepare +
   commit provider config, persist auth (replacing primary auth),
   reload, clear loader, respond, notify.  Any failure before
   commit leaves auth and config unchanged. *)
let bedrock_login_plan ~guard_ok ~credentials_ok ~region_supported
    ~prepare_ok ~save_ok =
  if not guard_ok then Error `Guard
  else if not credentials_ok then Error `Credentials
  else if not region_supported then Error `Region
  else if not prepare_ok then Error `Prepare
  else if not save_ok then Error `Save
  else
    Ok
      [
        "cancel_active_login";
        "commit_provider_config";
        "persist_bedrock_auth";
        "reload_auth";
        "clear_chatgpt_config_loader";
        "invalidate_model_catalog";
        "notify_login_completed";
        "notify_account_updated";
      ]

(* Persisted auth.json replaces primary auth wholesale: only the
   bedrock arm is present, OPENAI_API_KEY null, no .env written. *)
let bedrock_persisted_auth_fields = function
  | Bedrock_key _ ->
      [ "auth_mode=bedrockApiKey"; "OPENAI_API_KEY=null"; "bedrock_api_key" ]
  | Bedrock_keys _ ->
      [
        "auth_mode=bedrockAccessKeys";
        "OPENAI_API_KEY=null";
        "bedrock_access_keys";
      ]

(* Account read after bedrock login: managed credentials, no
   OpenAI auth required, regardless of legacy/runtime provider id. *)
let bedrock_account_read ~managed =
  (Some "amazonBedrock", managed, false)

(* ---- browser / device-code chatgpt login --------------------------- *)

(* login_chatgpt_common options: issuer override env wins only when
   non-blank; hosted success page brand defaults to codex. *)
let login_issuer ~override ~default =
  match override with
  | Some issuer when trim issuer <> "" -> issuer
  | _ -> default

let login_success_page ~hosted ~app_brand =
  if hosted then
    `Hosted
      ( "https://chatgpt.com/codex/open-app",
        Option.value app_brand ~default:"codex" )
  else `Local

(* Forced-workspace authorize params: one allowed_workspace_id per
   workspace, in order (single-workspace and allowlist forms). *)
let allowed_workspace_params workspaces =
  List.map (fun id -> ("allowed_workspace_id", id)) workspaces

(* Browser login outcome mapping (start_browser_login task):
   callback ok -> success (+ onboarding entrypoint), callback error
   -> "Login server error: {err}", timeout -> shutdown +
   "Login timed out".  Active login cleared only if it still
   matches this attempt. *)
type browser_login_outcome =
  | Browser_callback_ok
  | Browser_callback_error of string
  | Browser_timeout
  | Browser_cancelled

let browser_login_completion = function
  | Browser_callback_ok -> (true, None)
  | Browser_callback_error err ->
      (false, Some (Printf.sprintf "Login server error: %s" err))
  | Browser_timeout -> (false, Some "Login timed out")
  | Browser_cancelled -> (false, Some "Login was not completed")

let clear_active_login ~active_id ~attempt_id =
  active_id = Some attempt_id

(* Device-code start error: NotFound is invalid_request verbatim,
   anything else internal with prefix. *)
let device_code_start_error ~is_not_found ~message =
  if is_not_found then (`Invalid_request, message)
  else
    ( `Internal_error,
      Printf.sprintf "failed to request device code: %s" message )

(* Device-code completion: cancel -> failure "Login was not
   completed"; poll failure -> failure with the error (e.g.
   "device auth failed with status ..."); success -> success.
   Failure notifies login/completed only, never account/updated.
   A failed credential save after device success is a failure
   completion carrying the save error (originator recorded). *)
type device_login_outcome =
  | Device_ok
  | Device_poll_error of string
  | Device_cancelled
  | Device_save_error of string

let device_login_completion = function
  | Device_ok -> (true, None)
  | Device_poll_error err -> (false, Some err)
  | Device_cancelled -> (false, Some "Login was not completed")
  | Device_save_error err -> (false, Some err)

let device_verification_url issuer = issuer ^ "/codex/device"

(* cancel_login_response: unparseable id is invalid_request;
   enterprise cancel wins; matching active login -> canceled,
   otherwise notFound. *)
let cancel_login_decision ~id_parseable ~enterprise_cancelled
    ~active_matches =
  if not id_parseable then `Invalid_login_id
  else if enterprise_cancelled then `Canceled
  else if active_matches then `Canceled
  else `Not_found

let invalid_login_id_error login_id =
  Printf.sprintf "invalid login id: %s" login_id

(* Starting any login (api key, bedrock, external tokens, browser,
   device) replaces/cancels the previously active login attempt;
   set_auth_token therefore makes a later cancel return notFound. *)
let login_replaces_active = function
  | "apiKey" | "chatgpt" | "chatgptDeviceCode" | "chatgptAuthTokens"
  | "amazonBedrock" | "amazonBedrockAccessKeys" ->
      true
  | _ -> false

(* ---- external auth tokens (set_auth_token) ------------------------- *)

(* login_chatgpt_auth_tokens_response order: forced-method guard,
   cancel active login, workspace allowlist check, build external
   auth, set external auth (in-memory only; nothing persisted to
   auth.json), update managed config loader + residency. *)
let external_tokens_workspace_check ~expected ~account_id =
  match expected with
  | None -> Ok ()
  | Some workspaces ->
      if List.mem account_id workspaces then Ok ()
      else
        Error
          (Printf.sprintf
             "External auth must use one of workspace(s) [%s], but \
              received %S."
             (String.concat "; "
                (List.map (Printf.sprintf "%S") workspaces))
             account_id)

let external_tokens_login_plan ~forced ~expected ~account_id =
  match external_tokens_login_guard ~forced with
  | Error _ as e -> e
  | Ok () -> (
      match external_tokens_workspace_check ~expected ~account_id with
      | Error _ as e -> e
      | Ok () ->
          Ok
            [
              "cancel_active_login";
              "set_external_auth_in_memory";
              "update_managed_config_loader";
              "sync_residency_requirement";
              "invalidate_model_catalog";
              "notify_login_completed";
              "notify_account_updated";
            ])

(* ---- refresh -------------------------------------------------------- *)

type refresh_outcome =
  | Not_attempted_or_succeeded
  | Failed_transiently
  | Failed_permanently

(* refresh_token_if_requested: external mode never refreshes (no
   account/chatgptAuthTokens/refresh request on account read);
   refresh failure with a failed_reason is permanent, without is
   transient. *)
let refresh_token_outcome ~external_active ~do_refresh ~refresh_error =
  if external_active then Not_attempted_or_succeeded
  else if not do_refresh then Not_attempted_or_succeeded
  else
    match refresh_error with
    | None -> Not_attempted_or_succeeded
    | Some None -> Failed_transiently
    | Some (Some _) -> Failed_permanently

(* Account read omits the chatgpt account after a permanent refresh
   failure; transient failure keeps reporting it. *)
let account_read_after_refresh ~outcome ~has_chatgpt_account =
  has_chatgpt_account && outcome <> Failed_permanently

(* load_latest_config: reload failure falls back to the startup
   config for account/auth-status reads. *)
let config_for_account_read ~reload_ok =
  if reload_ok then `Latest else `Startup

(* External-auth refresh on 401: exactly one
   account/chatgptAuthTokens/refresh request with reason
   "unauthorized"; the original request is retried once with the
   refreshed token (responses path: 2 model requests; discovery
   path: refresh happens during route discovery, 1 model request).
   Refresh RPC error, workspace mismatch, or an invalid refreshed
   access token fails the turn with no further retry. *)
type external_refresh_result =
  | Refresh_ok_same_workspace
  | Refresh_rpc_error
  | Refresh_workspace_mismatch
  | Refresh_invalid_token

let external_refresh_turn_outcome = function
  | Refresh_ok_same_workspace -> `Turn_completed
  | Refresh_rpc_error | Refresh_workspace_mismatch
  | Refresh_invalid_token ->
      `Turn_failed

let external_refresh_reason = "unauthorized"

let model_requests_after_refresh ~path =
  match path with `Responses -> 2 | `Discovery -> 1

(* ---- get account ---------------------------------------------------- *)

(* get_account_with_chatgpt: email/plan from claims, user id
   reported, requires_openai_auth from provider. *)
let chatgpt_account_read ~email ~plan_type ~user_id
    ~requires_openai_auth =
  (Some "chatgpt", email, plan_type, user_id, requires_openai_auth)

(* ---- logout --------------------------------------------------------- *)

(* logout_common order: workload-identity guard, cancel active
   login, gateway logout, configured-account logout, invalidate
   MCP runtimes, clear account configuration, invalidate catalog,
   clear workspace routing, refresh guardian + plugin caches.
   Response precedes the account/updated notification, whose
   auth_mode reflects post-logout auth (None normally, plan None). *)
let logout_plan ~workload_identity =
  if workload_identity then Error configured_auth_owned_by_host_error
  else
    Ok
      [
        "cancel_active_login";
        "logout_gateway";
        "logout_configured_account";
        "invalidate_mcp_runtimes";
        "clear_account_configuration";
        "invalidate_model_catalog";
        "clear_workspace_routing";
        "refresh_guardian_policy";
        "refresh_plugin_caches";
        "respond";
        "notify_account_updated";
      ]

(* logout_configured_account: auth reload must succeed first —
   failure is internal "logout failed: {err}", stored auth is left
   untouched and nothing is revoked.  Config reload failure is
   tolerated: the fallback (startup) config is used and logout
   still succeeds. *)
let logout_reload_decision ~auth_reload_ok ~config_reload_ok =
  if not auth_reload_ok then `Fail_internal_keep_auth
  else if config_reload_ok then `Proceed_latest_config
  else `Proceed_fallback_config

let logout_failed_error err = Printf.sprintf "logout failed: %s" err

(* Enterprise cleanup: IdP grant deleted only after primary
   credential removal commits; cleanup failure is recorded in the
   outcome but does not fail logout.  Lock keys are sorted and
   deduped by credential name before locking. *)
let enterprise_cleanup_outcome ~primary_removed ~cleanup_ok =
  primary_removed && not cleanup_ok

let sort_dedupe_lock_names names =
  let sorted = List.sort String.compare names in
  let rec dedupe = function
    | a :: (b :: _ as rest) when a = b -> dedupe rest
    | a :: rest -> a :: dedupe rest
    | [] -> []
  in
  dedupe sorted

let enterprise_logout_key_present ~has_scope ~config_loaded
    ~has_profile =
  has_scope && config_loaded && has_profile

(* clear_account_configuration: chatgpt config loader always
   cleared; bedrock provider config cleared only when the active
   provider is amazon bedrock.  Clearing removes model_provider,
   model, and the provider's aws table (profile/region/
   auth_refresh), preserving other provider fields (base_url,
   http_headers), model_reasoning_effort, .env and AWS credential
   files.  A config version conflict retries exactly once with a
   reloaded config. *)
let bedrock_config_paths_to_clear ~provider_is_bedrock ~provider_id =
  if not provider_is_bedrock then []
  else
    [
      "model_provider";
      "model";
      Printf.sprintf "model_providers.%s.aws" provider_id;
    ]

let clear_bedrock_retry ~first_error_is_version_conflict ~already_retried
    =
  first_error_is_version_conflict && not already_retried

(* Logout when the provider was changed away from bedrock after
   login (even without experimental API): credentials are removed
   but the changed provider config is preserved verbatim. *)
let logout_preserves_changed_provider ~current_provider_is_bedrock =
  not current_provider_is_bedrock

(* ---- startup requirements stage ------------------------------------- *)

(* startup_enforces_requirements_at_the_correct_load_stage:
   local requirements are enforced before any cloud bundle fetch
   when they already disallow the stored login (account read
   reports none, no cloud request); a local mxc requirement is
   only enforceable after cloud selection supplies prefer_mxc;
   cloud mxc requirement without local recovery fails startup on
   windows.  Cloud bundle is fetched iff local or cloud mxc is in
   play. *)
type startup_stage =
  | Local_auth_before_cloud
  | Local_mxc_after_cloud_selection
  | Cloud_mxc_without_default_recovery

let startup_fetches_cloud = function
  | Local_auth_before_cloud -> false
  | Local_mxc_after_cloud_selection | Cloud_mxc_without_default_recovery
    ->
      true

let startup_outcome ~stage ~on_windows ~mxc_available =
  match stage with
  | Local_auth_before_cloud -> `Initialize_account_none
  | Local_mxc_after_cloud_selection ->
      if on_windows && not mxc_available then `Exit_failure
      else `Initialize
  | Cloud_mxc_without_default_recovery ->
      if on_windows then `Exit_failure else `Initialize
