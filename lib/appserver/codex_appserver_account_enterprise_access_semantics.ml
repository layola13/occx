(* Completeness deepening round 53 (appserver line, dispatch
   round 52): executable decision core for the account enterprise,
   workspace-switching, rate-limit, config-requirements-login,
   cyber-access-program and daybreak-access census entries:
   account_enterprise_tests.rs (logout reloading the persisted
   workspace and its enterprise policy, enterprise login attempt
   lifecycle incl. storage refresh, login setup storage policy and
   account changes), account_workspace_switching.rs (workspace
   switch validation preserving the managed login, saved logins
   sharing a workspace staying distinct),
   rate_limits.rs (rate-limit snapshot mapping, add-credits nudge
   body/cooldown/failure, account requests sharing a runtime
   identity and rotating on restart),
   config_requirements_login.rs (effective allowedLoginMethods
   from managed/forced/workspace restrictions, running auth-policy
   snapshot, invalid login method rejection, api-only Bedrock
   without ChatGPT requests), cyber_access_program.rs (daybreak
   staging until persistence, ephemeral rejection, explicit
   program forwarding, api-key forwarding feature gate, server
   rejection without fallback, metadata persistence across
   restart/fork, personal-access-token forwarding) and
   daybreak_access.rs (entitlement metadata only for selected
   plugin provenance) and remote_control_auth.rs (relay owner
   identity across refresh/owner change, pending/queued pairing
   and client-revoke discard, revoke retry owner binding,
   logout/login/enable unauthorized-enrollment recovery, public
   client management runtime auth) (openai/codex 52baeae).  Pure decisions,
   gates, counts and wire shapes are transcribed; live OAuth
   issuers, callback servers, keyrings, accounts/check discovery,
   saved-login stores, ChatGPT usage backends, model turns and
   MCP servers stay behind these decisions.  Overlap registered
   only: ococ has provider/auth handling but no app-server
   enterprise MCP login, accountSession switching,
   configRequirements login policy or daybreak/cyber program
   surface; no ococ code linked.
   Production deviations fixed this round: configRequirements/read
   always returned requirements:null and account/login/start
   ignored the managed/forced login policy (both now share the
   effective-login-methods decision below, snapshotted when the
   processors context is created, mirroring the running auth
   manager); thread daybreakEnabled was always null and
   thread/metadata/update dropped it (now staged on the thread,
   rejected for ephemeral threads, inherited by forks and
   persisted in session_meta). *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/account_enterprise_tests.rs", 1925);
    ("app-server/tests/suite/v2/account_workspace_switching.rs", 878);
    ("app-server/tests/suite/v2/rate_limits.rs", 1526);
    ("app-server/tests/suite/v2/config_requirements_login.rs", 185);
    ("app-server/tests/suite/v2/cyber_access_program.rs", 694);
    ("app-server/tests/suite/v2/daybreak_access.rs", 230);
    ("app-server/tests/suite/v2/remote_control_auth.rs", 631);
  ]

(* ---------- config requirements login policy ---------- *)

(* ManagedAuthPolicy (config/src/auth_policy.rs): a method is
   allowed iff the forced method (if any) equals it, the managed
   allowed list (if any) contains it, and for chatgpt the
   effective workspace set (forced intersect managed, or whichever
   side is present) is not known-empty.  The effective list is
   always reported in [api; chatgpt] order, duplicates in the
   managed list normalized away. *)
type login_policy = {
  allowed_login_methods : string list option;
  allowed_chatgpt_workspaces : string list option;
  forced_login_method : string option;
  forced_chatgpt_workspaces : string list option;
}

let unrestricted_policy =
  {
    allowed_login_methods = None;
    allowed_chatgpt_workspaces = None;
    forced_login_method = None;
    forced_chatgpt_workspaces = None;
  }

let effective_chatgpt_workspaces policy =
  match
    (policy.forced_chatgpt_workspaces, policy.allowed_chatgpt_workspaces)
  with
  | Some forced, Some allowed ->
      Some (List.filter (fun w -> List.mem w allowed) forced)
  | Some forced, None -> Some forced
  | None, Some allowed -> Some allowed
  | None, None -> None

let login_method_allowed policy method_ =
  (match policy.forced_login_method with
   | None -> true
   | Some forced -> forced = method_)
  && (match policy.allowed_login_methods with
      | None -> true
      | Some allowed -> List.mem method_ allowed)
  && (method_ <> "chatgpt"
      || match effective_chatgpt_workspaces policy with
         | None -> true
         | Some workspaces -> workspaces <> [])

let effective_login_methods policy =
  List.filter (login_method_allowed policy) [ "api"; "chatgpt" ]

(* Login-start rejection wording (account_processor.rs): the
   disabled method names the surviving alternative. *)
let login_disabled_error = function
  | "api" -> Some "API key login is disabled. Use ChatGPT login instead."
  | "chatgpt" ->
      Some "ChatGPT login is disabled. Use API key login instead."
  | _ -> None

let login_start_gate policy method_ =
  if login_method_allowed policy method_ then Ok ()
  else
    match login_disabled_error method_ with
    | Some message -> Error (-32600, message)
    | None -> Ok ()

(* map_requirements_to_api: no requirements file plus the default
   [api; chatgpt] collapses to requirements:null; any other
   restriction (or any requirements content) materializes an
   object carrying allowedLoginMethods.  forced_chatgpt_workspace
   alone (empty or not) does not restrict api and leaves the
   default unrestricted, hence null. *)
let requirements_present ~has_requirements ~allowed_login_methods =
  has_requirements || allowed_login_methods <> [ "api"; "chatgpt" ]

let supports_independent_speed_modes = true

(* An unknown managed login method fails the requirements read
   with a message naming allowed_login_methods (fresh parse on
   every read, even though the allowed list itself comes from the
   running auth-policy snapshot). *)
let validate_managed_login_methods = function
  | None -> Ok ()
  | Some methods -> (
      match
        List.find_opt (fun m -> m <> "api" && m <> "chatgpt") methods
      with
      | None -> Ok ()
      | Some bad ->
          Error
            (Printf.sprintf
               "invalid allowed_login_methods entry %S: expected \
                \"api\" or \"chatgpt\""
               bad))

(* api-only Bedrock: forced api + amazon-bedrock provider reports
   allowedLoginMethods [api], account/read is the Bedrock shape
   with usesCodexManagedCredentials false and
   requiresOpenaiAuth false, and no ChatGPT backend request is
   made. *)
let bedrock_api_only_account =
  ( "amazonBedrock", false, false )

let bedrock_api_only_chatgpt_requests = 0

(* ---------- TOML surface parsing (production) ---------- *)

(* Minimal top-level key extraction for the login-policy keys in
   requirements.toml / config.toml: string, bool and string-array
   values on single lines before any [table] header.  This is the
   exact surface the login policy reads; full TOML layering stays
   with the config track. *)
let toml_top_level_value text key =
  let lines = String.split_on_char '\n' text in
  let rec go = function
    | [] -> None
    | line :: rest ->
        let trimmed = String.trim line in
        if String.length trimmed > 0 && trimmed.[0] = '[' then None
        else
          match String.index_opt trimmed '=' with
          | Some i
            when String.trim (String.sub trimmed 0 i) = key ->
              Some
                (String.trim
                   (String.sub trimmed (i + 1)
                      (String.length trimmed - i - 1)))
          | _ -> go rest
  in
  go lines

let toml_string_value text key =
  match toml_top_level_value text key with
  | Some value ->
      let len = String.length value in
      if
        len >= 2
        && ((value.[0] = '"' && value.[len - 1] = '"')
            || (value.[0] = '\'' && value.[len - 1] = '\''))
      then Some (String.sub value 1 (len - 2))
      else None
  | None -> None

let toml_bool_value text key =
  match toml_top_level_value text key with
  | Some "true" -> Some true
  | Some "false" -> Some false
  | _ -> None

let toml_string_array_value text key =
  match toml_top_level_value text key with
  | Some value ->
      let len = String.length value in
      if len >= 2 && value.[0] = '[' && value.[len - 1] = ']' then
        let inner = String.sub value 1 (len - 2) in
        Some
          (String.split_on_char ',' inner
           |> List.map String.trim
           |> List.filter (fun item -> item <> "")
           |> List.map (fun item ->
                  let n = String.length item in
                  if
                    n >= 2
                    && ((item.[0] = '"' && item.[n - 1] = '"')
                        || (item.[0] = '\'' && item.[n - 1] = '\''))
                  then String.sub item 1 (n - 2)
                  else item))
      else None
  | None -> None

(* Policy from file contents: managed lists from requirements.toml,
   forced method/workspaces from config.toml. *)
let login_policy_of_files ~requirements_text ~config_text =
  {
    allowed_login_methods =
      Option.bind requirements_text (fun text ->
          toml_string_array_value text "allowed_login_methods");
    allowed_chatgpt_workspaces =
      Option.bind requirements_text (fun text ->
          toml_string_array_value text "allowed_chatgpt_workspaces");
    forced_login_method =
      Option.bind config_text (fun text ->
          toml_string_value text "forced_login_method");
    (* an empty forced workspace list is unrestricted upstream
       (config_requirements_read_preserves_unrestricted_default) *)
    forced_chatgpt_workspaces =
      (match
         Option.bind config_text (fun text ->
             toml_string_array_value text "forced_chatgpt_workspace_id")
       with
       | Some [] -> None
       | other -> other);
  }

let read_file_opt path =
  try
    let ic = open_in_bin path in
    let data = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some data
  with _ -> None

(* Running auth-policy snapshot for a codex_home, taken once when
   the processors context is created; later requirements.toml
   edits do not move it (config_requirements_read_uses_running_
   auth_policy). *)
let login_policy_snapshot codex_home =
  login_policy_of_files
    ~requirements_text:
      (read_file_opt (Filename.concat codex_home "requirements.toml"))
    ~config_text:
      (read_file_opt (Filename.concat codex_home "config.toml"))

(* ---------- enterprise account / MCP login ---------- *)

(* Logout reloads the persisted workspace: the bundle is fetched
   per workspace (chatgpt-account-id header), revocation posts
   the persisted (next) refresh token with token_type_hint
   refresh_token, the response is {}, account/updated carries
   reason/authMode/planType all null, and auth.json is removed.
   Enterprise cleanup failure still permits revocation/removal;
   a policy load failure selects no enterprise credential for
   deletion (the mcp-oauth-locks path is untouched). *)
type logout_outcome = {
  revoke_token_hint : string;
  account_updated_nulls : bool;
  auth_json_removed : bool;
  enterprise_credential_deleted : bool;
}

let logout_outcome ~policy_load_failure ~cleanup_failure =
  ignore cleanup_failure;
  {
    revoke_token_hint = "refresh_token";
    account_updated_nulls = true;
    auth_json_removed = true;
    enterprise_credential_deleted = not policy_load_failure;
  }

let logout_bundle_requests_per_workspace = 1
let logout_revoke_requests = 1

(* Enterprise login attempt lifecycle: a disabled enterprise
   server rejects immediately; starting a replacement cancels the
   first attempt (completion success:false, exact error); cancel
   reports status canceled and the same completion; an attempt
   whose account/configuration no longer matches fails with the
   exact mismatch error; a retry then succeeds and only the
   replacement scope holds a stored credential. *)
let enterprise_disabled_login_error name =
  Printf.sprintf "mcpServer/oauth/login: MCP server '%s' is disabled."
    name

let enterprise_cancelled_error = "Enterprise sign-in was cancelled."

let enterprise_mismatch_error =
  "enterprise sign-in no longer matches the active account or \
   configuration"

let enterprise_cancel_status = "canceled"
let enterprise_replacement_login_id_differs = true
let enterprise_credential_scopes_present = [ false; true ]

(* Saved grant use: a rejected operation is not replayed, the
   next explicit call renews its bearer and matches the ordinary
   server result; revert replaces the runtime without revoking
   the replacement's EMA access; bulk status equals the selected
   status, authStatus oAuth with the catalog toolListMeta;
   authenticated EMA negotiates modern MCP 2026-07-28 with the
   enterprise extension while ordinary MCP keeps initialize
   2025-06-18 without it; login and both renewals use the
   dedicated IdP registration (client_secret) even when the
   primary account is a different client at the same issuer. *)
let enterprise_rejected_operation_replayed = false
let enterprise_revert_revokes_ema = false
let enterprise_auth_status = "oAuth"
let enterprise_modern_protocol_version = "2026-07-28"
let enterprise_ordinary_protocol_version = "2025-06-18"
let enterprise_resource_exchanges_after_renewals = 3

(* Changed enterprise configuration: the stale registration is
   not queried, tools {} / resources [] / resourceTemplates []
   with the remaining fields null, ordinary status unchanged. *)
let enterprise_changed_tools_empty = true
let enterprise_changed_resources_empty = true
let enterprise_changed_ordinary_unchanged = true

(* Replacing the grant fences old threads incl. cached bearers
   (next enterprise call isError, ordinary still fine); a
   same-account login replacement refuses EMA without adopting
   the new owner and without a resource exchange; an EMA account
   read stays inside that server's startup, ordinary MCP and
   thread/archive proceed. *)
let enterprise_relogin_fences_old_threads = true
let enterprise_same_account_replacement_adopted = false
let enterprise_account_read_blocks_ordinary = false

(* Grant rejection classification: invalid_client / invalid_scope
   are administrator configuration errors (no failure reason;
   invalid_scope surfaces "IdentityProvider: HTTP 400:
   invalid_scope"), insufficient_user_authentication /
   invalid_grant / missing grant need reauthentication
   (authStatus notLoggedIn).  Recovery login then succeeds.
   Resource-AS step-up (insufficient_user_authentication at the
   resource) is an administrator error: authStatus bearerToken,
   tool call error contains "contact your administrator"; after
   account refresh the recovered call succeeds with the refresh
   subject; the identity-provider variant names the IdP. *)
type grant_rejection =
  | Admin_config_error
  | Reauthentication_required

let grant_rejection_class = function
  | Some ("invalid_client" | "invalid_scope") -> Admin_config_error
  | Some ("insufficient_user_authentication" | "invalid_grant") | None ->
      Reauthentication_required
  | Some _ -> Admin_config_error

let invalid_scope_error_fragment =
  "IdentityProvider: HTTP 400: invalid_scope"

let step_up_auth_status = "bearerToken"
let step_up_error_fragment = "contact your administrator"

(* Logout during a stalled enterprise login: an unfinished
   callback body must not prevent primary logout (15s bound);
   the stalled attempt completes cancelled, resource exchanges
   total 8, enterprise calls then error, ordinary still works,
   auth.json gone and the stored credential removed. *)
let enterprise_logout_bound_seconds = 15
let enterprise_total_resource_exchanges = 8

(* Storage refresh: with storage disabled the call errors and
   neither MCP entries are built nor resource exchanges happen,
   across both transitions (admitted-disabled and
   cached-bearer-disabled); re-enabling auto recovers (first call
   may isError on the rejected bearer, next succeeds); replacing
   a grant while disabled cannot give the thread a new identity
   (call still errors, no exchange). *)
type storage_transition = Admitted_disabled | Cached_bearer_disabled

let storage_disabled_call_errors = true
let storage_disabled_entries_built = 0
let storage_disabled_exchanges = 0
let storage_reenabled_recovers = true
let storage_grant_replaced_while_disabled_adopted = false

(* Login setup storage policy: store disabled reports
   notLoggedIn, login rejects with the exact storage error, no
   auth.json, zero MCP entries built and no mcp-oauth-locks
   directory; otherwise an account change during stalled IdP
   discovery does not wait for discovery (15s bound), cancels
   the pending setup with the exact error and stores no
   credential. *)
let enterprise_storage_disabled_error =
  "mcpServer/oauth/login: local MCP OAuth credential storage is \
   disabled by `mcp_oauth_credentials_store`"

let enterprise_setup_cancelled_error =
  "mcpServer/oauth/login: enterprise sign-in was cancelled"

let enterprise_setup_account_change_bound_seconds = 15
let enterprise_setup_disabled_entries_built = 0

(* ---------- workspace switching / saved logins ---------- *)

(* Switch validation: the active managed session is the user id,
   one session listed with the initial workspace selected; a
   switch naming another session rejects mentioning the active
   managed account session and leaves the thread loaded and auth
   untouched.  Rejected-before-exchange scenarios (pending
   login, requires sign-in, browser sign-in, government
   workspace) never call switch-workspace-token; validation
   failures (missing/duplicate workspace, invalid routing,
   unauthorized) exchange then roll back to the original
   workspace token.  Every failure preserves the original auth
   file exactly. *)
type switch_scenario =
  | Switch_success
  | Switch_missing_workspace
  | Switch_duplicate_workspace
  | Switch_invalid_routing
  | Switch_unauthorized
  | Switch_pending_login
  | Switch_requires_sign_in
  | Switch_browser_sign_in
  | Switch_government_workspace

let switch_rejected_before_exchange = function
  | Switch_pending_login | Switch_requires_sign_in
  | Switch_browser_sign_in | Switch_government_workspace ->
      true
  | Switch_success | Switch_missing_workspace
  | Switch_duplicate_workspace | Switch_invalid_routing
  | Switch_unauthorized ->
      false

let switch_rollback_exchange = function
  | Switch_success -> false
  | scenario -> not (switch_rejected_before_exchange scenario)

let switch_error_fragment = function
  | Switch_pending_login -> Some "current login"
  | Switch_requires_sign_in -> Some "requires a new sign-in"
  | Switch_government_workspace -> Some "government workspaces"
  | Switch_missing_workspace | Switch_duplicate_workspace
  | Switch_invalid_routing | Switch_unauthorized ->
      Some "Workspace validation failed"
  | Switch_success | Switch_browser_sign_in -> None

let switch_wrong_session_fragment = "active managed account session"
let switch_failure_preserves_auth = true

(* Browser SSO: authorize query carries current/allowed workspace
   id, login_hint email and connection, without prompt/reauth;
   cancel preserves the original auth. *)
let sso_query_keys =
  [ "current_workspace_id"; "allowed_workspace_id"; "login_hint";
    "connection" ]

let sso_query_absent_keys = [ "prompt"; "reauth" ]

(* Success: thread/closed then turn/completed interrupted, the
   switched listing selects the second workspace,
   account/updated is chatgpt/business, account/read shows the
   business plan, auth tokens carry the new account id and
   access token (refresh rotates on refreshToken read), resume
   works, re-switching to the same workspace is a no-op keeping
   the thread loaded, and the next turn completes with the new
   chatgpt-account-id and no x-codex-turn-state header (2
   inference requests total). *)
let switch_success_turn_status = "interrupted"
let switch_success_plan_type = "business"
let switch_success_inference_requests = 2
let switch_same_workspace_noop = true
let switch_next_turn_turn_state_header = None

(* Without a managed ChatGPT login (none, api-key, external
   tokens) the session list is empty with switching unsupported
   and add/switch reject -32600 without touching auth. *)
let unmanaged_sessions_empty = true
let unmanaged_switching_supported = false
let unmanaged_add_switch_error_code = -32600

(* Saved logins sharing a workspace stay distinct: a disabled
   switcher still lists the active login while storage is
   unavailable; a self-serve Business owner blocks add with the
   exact message until switching is enabled; cancelling an add
   whose membership request is outstanding returns 200
   "Cancellation requested", completes success:false, the
   callback is not a redirect and the listing/auth are
   unchanged; a declined add completes with the exact
   access_denied error; a rejected secondary bearer completes
   with the exact could-not-be-saved error and auth.json bytes
   unchanged; a stale /success is 409, the real callback 302s
   with the inactive grant committed before /success and the
   root credential unchanged, cancel after success still
   completes success:true; the final listing has 2 distinct
   sessions in the same workspace, switching unsupported, add
   then rejects mentioning two accounts and switch rejects
   -32600.  No revoke request is ever made. *)
let saved_add_blocked_error =
  "Your workspace does not allow adding or switching accounts"

let saved_cancel_status = 200
let saved_cancel_body = "Cancellation requested"
let saved_declined_error =
  "Login server error: Sign-in failed: access_denied"

let saved_rejected_error =
  "Login server error: Sign-in completed but credentials could \
   not be saved locally."

let saved_stale_success_status = 409
let saved_callback_redirect_status = 302
let saved_final_session_count = 2
let saved_add_limit_fragment = "two accounts"
let saved_switch_error_code = -32600
let saved_revoke_requests = 0

(* ---------- rate limits / add-credits nudge ---------- *)

(* Snapshot mapping: GET /api/codex/usage and
   /api/codex/rate-limit-reset-credits with bearer +
   chatgpt-account-id; primary/secondary windows map
   limit_window_seconds to minutes, the spend-control individual
   limit keeps limit/used strings and remaining_percent (unit
   usd only for ent26, else credit), additional limits key
   rate_limits_by_limit_id beside the main "codex" snapshot,
   reset credits map known reset_type/status and unknown future
   values to unknown, available_count comes from the credits
   endpoint (2, not the usage body's 3), ordinary_usage_allowed
   and the upsell banner pass through, and a config reload to a
   custom endpoint keeps the original auth (no agent assertion
   header on either request). *)
let rate_limit_usage_path = "/api/codex/usage"
let rate_limit_reset_credits_path = "/api/codex/rate-limit-reset-credits"
let rate_limit_window_minutes seconds = seconds / 60
let spend_control_unit plan = if plan = "ent26" then "usd" else "credit"
let reset_credit_known = function
  | "codex_rate_limits" -> "codexRateLimits"
  | "available" -> "available"
  | _ -> "unknown"

let rate_limit_available_count_source = "reset_credits_endpoint"
let rate_limit_agent_assertion_header = false

(* Add-credits nudge: POST
   /api/codex/accounts/send_add_credits_nudge_email with body
   {credit_type: "usage_limit"} maps 200 to sent, 429 to
   cooldownActive, and a 500 to an internal error containing
   "failed to notify workspace owner" with no data. *)
let nudge_path = "/api/codex/accounts/send_add_credits_nudge_email"
let nudge_body_credit_type = "usage_limit"

let nudge_status_of_http = function
  | 200 -> Ok "sent"
  | 429 -> Ok "cooldownActive"
  | _ -> Error (-32603, "failed to notify workspace owner")

(* Account requests share a runtime identity and rotate on
   restart: disabled mode sends plain bearer with no assertion
   and no registration; dual_header sends bearer plus a fresh
   x-openai-agent-assertion per request; assertion_only sends
   the assertion as the bearer with no assertion header.
   Registration (/agent/register) carries no auth headers, the
   same agent_host_auth across restarts but a fresh public key
   and idempotency key, auth.json bytes unchanged, at least 4
   distinct proofs, every account request carrying
   chatgpt-account-id. *)
type runtime_auth_mode = Runtime_disabled | Dual_header | Assertion_only

let runtime_registration_auth_headers = false
let runtime_host_auth_stable_across_restart = true
let runtime_public_key_rotates = true
let runtime_idempotency_key_rotates = true
let runtime_min_distinct_proofs = 4

let runtime_headers mode =
  match mode with
  | Runtime_disabled -> (true, false)
  | Dual_header -> (true, true)
  | Assertion_only -> (false, false)

(* ---------- cyber access program / daybreak thread metadata ---------- *)

(* thread/start stages daybreakEnabled (true/false/absent) on the
   started notification and thread/read, and it survives restart
   for all three; ephemeral threads reject any daybreakEnabled
   with the exact -32600. *)
let daybreak_ephemeral_error =
  (-32600, "daybreakEnabled is not supported for ephemeral threads")

let daybreak_start_gate ~ephemeral ~daybreak_enabled =
  if ephemeral && daybreak_enabled <> None then
    Error daybreak_ephemeral_error
  else Ok daybreak_enabled

(* Explicit per-turn program forwarding: the request body carries
   access_programs {cyber: daybreak_blue|daybreak_red|standard}
   exactly on turns that name a program, absent otherwise,
   independent of the thread's daybreakEnabled. *)
let cyber_program_wire = function
  | "daybreakBlue" -> Some "daybreak_blue"
  | "daybreakRed" -> Some "daybreak_red"
  | "standard" -> Some "standard"
  | _ -> None

let access_programs_body = function
  | None -> None
  | Some program ->
      Option.map (fun wire -> ("cyber", wire)) (cyber_program_wire program)

(* Api-key sessions: forwarding requires only the
   api_key_cyber_access_programs feature (model discovery is
   irrelevant); with it off a named program fails the turn with
   the exact message and other error info and no request is
   sent for that turn, with it on every program forwards under
   the api-key bearer. *)
let api_key_cyber_disabled_error =
  "Cyber access programs are disabled for this API-key session."

let api_key_cyber_gate ~forwarding_enabled ~discovery_enabled program =
  ignore discovery_enabled;
  match program with
  | None -> Ok None
  | Some _ when not forwarding_enabled ->
      Error (api_key_cyber_disabled_error, "other")
  | Some program -> Ok (access_programs_body (Some program))

(* Server rejection does not fall back: a 403
   access_program_not_enabled fails the turn with
   httpConnectionFailed 403 and the server message, and every
   (retried) request keeps the program and bearer. *)
let cyber_rejection_status = 403
let cyber_rejection_code = "access_program_not_enabled"
let cyber_rejection_falls_back = false

(* Metadata independence: two threads hold opposite values,
   metadata/update flips each, the empty thread's value is
   durable without a rollout, restart/read/resume/fork preserve
   it, updating the source after fork does not move the fork,
   and a turn's explicit program (standard) or absence (null in
   the recorded body list) never rewrites thread metadata. *)
let daybreak_metadata_independent = true
let daybreak_fork_inherits = true
let daybreak_turn_program_rewrites_metadata = false

(* Personal access token: whoami + bundle carry the token and
   the turn forwards daybreak_blue in access_programs. *)
let pat_whoami_path = "/v1/user-auth-credential/whoami"
let pat_forwards_program = Some ("cyber", "daybreak_blue")

(* ---------- daybreak access provenance ---------- *)

(* Entitlement metadata (openai/entitlementContext) is attached
   only for a selected capability root's model call: installed,
   unowned, api-key and unlisted direct calls get none, and even
   the selected root's direct call gets none (caller-supplied
   entitlementContext in meta is stripped).  The verified-access
   endpoint is queried exactly once for selected, never
   otherwise; the granted shape maps source individual to user,
   stale false; threadId is stamped and the token never appears
   in metadata. *)
type daybreak_provenance =
  | Installed_plugin
  | Selected_root
  | Unowned_server
  | Api_key_direct
  | Unlisted_server

let daybreak_verified_access_path = "/accounts/verified_access"

let daybreak_verified_access_queries ~provenance ~model_call =
  match (provenance, model_call) with
  | Selected_root, true -> 1
  | _ -> 0

let daybreak_entitlement_attached ~provenance ~model_call =
  provenance = Selected_root && model_call

let daybreak_entitlement_shape =
  ( 1, "cyber_trusted_access", 1, "granted", "tac1", "user", false )

let daybreak_caller_entitlement_stripped = true
let daybreak_token_in_metadata = false

(* ---------- remote control auth owner identity ---------- *)

(* Relay open: enroll or refresh, no x-codex-subscribe-cursor on
   the websocket upgrade, a replacement relay does not retain the
   old logical client or replay unacknowledged results (ping for
   the old client pongs status unknown, never a server_message),
   and account/read over the relay equals the local result. *)
let relay_enroll_or_refresh = true
let relay_subscribe_cursor_header = false
let relay_replacement_replays_unacked = false
let relay_old_client_pong_status = "unknown"

(* Owner identity is (user, account): a same-owner token refresh
   preserves the live relay; changing either user or account
   retires it (socket closed, status disabled) and a fresh relay
   serves the new owner. *)
type relay_owner = { user : string; account : string }

let relay_preserved_on_login ~before ~after = before = after
let relay_status_after_owner_change = "disabled"

(* Owner change discards pending and queued pairing: the held
   /server/pair response for the old owner is obsolete, the next
   pair request is the new owner's sentinel with its manual_code
   body, the pending pairing RPC errors, and the old relay
   closes while the fresh one serves account/read. *)
let pairing_discarded_on_owner_change = true
let pairing_next_request_is_sentinel = true

(* Client revoke retry stays with the original owner: DELETE
   .../environments/{env}/clients/{client}, a 401 triggers the
   external-token refresh request; if the refreshed user is the
   same, the retry revokes the old client and returns {}; if the
   user changed, the old revoke errors and only a new revoke for
   the new client proceeds. *)
let client_revoke_path env client =
  Printf.sprintf
    "/backend-api/wham/remote/control/environments/%s/clients/%s" env
    client

let revoke_retry_client ~refreshed_same_user =
  if refreshed_same_user then Some "old-client" else None

(* Owner change rejects a queued client revoke: the queued
   obsolete revoke never reaches the backend, the next DELETE is
   the current sentinel (client management works while disabled,
   so disablement cannot mask the gate), the pending revoke
   errors and the relay closes. *)
let queued_revoke_discarded_on_owner_change = true
let client_management_works_while_disabled = true

(* Logout/login/enable recovers the first unauthorized
   enrollment: logout revokes once, status goes disabled and the
   websocket closes; the new owner's first enroll 401 triggers
   the token refresh and the retried enroll (POST
   /backend-api/wham/remote/control/server/enroll) succeeds and
   connects. *)
let remote_logout_revoke_requests = 1
let enroll_path = "/backend-api/wham/remote/control/server/enroll"
let first_unauthorized_enroll_recovers = true

(* Public client management uses runtime auth in both modes:
   2 registrations, 4 list + 2 revoke requests to
   /wham/remote/control/, host chatgpt.com with
   chatgpt-account-id, dual_header keeps the bearer plus
   assertion (3 dual of 6), assertion_only sends AgentAssertion,
   every proof fresh and bound to the runtime instance. *)
let public_client_registrations = 2
let public_client_list_requests = 4
let public_client_revoke_requests = 2
let public_client_dual_header_requests = 3
let public_client_distinct_proofs = 6
let public_client_host = "chatgpt.com"
