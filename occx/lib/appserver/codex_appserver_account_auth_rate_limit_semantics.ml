(* Completeness deepening round 11 (overall round 10, appserver
   line): behavioral 1:1 transcription of the account / auth /
   rate-limit Partial modules that earlier rounds only noted
   generically (backend/long-tail notes): account_notifications,
   gateway_oauth_notifications, bedrock_auth, account_processor
   submodules (account_switching_policy, backend_client,
   bedrock_gov_cloud, bedrock_setup, enterprise_login,
   gateway_oauth, gcp_setup, organization_messages,
   rate_limit_resets, security_setup, usage, voice_settings) and
   protocol v2/{account,bedrock,gcp} (openai/codex 52baeae).
   Wire spellings/defaults/redaction, guard order and error
   wordings, owner-generation notification gating, switching
   policy, GovCloud endpoint precedence, provider-usage and
   rate-limit snapshot mapping, reset-credit mapping, gateway
   OAuth status reduction and enterprise-login admission; live
   OAuth/backend/credential-store/filesystem backends stay in
   COVERAGE.md.  Overlap registered only: account_processor.rs,
   workspace_routing.rs and workspace_switching.rs bodies were
   deepened in
   codex_appserver_permissions_history_account_semantics.ml; no
   ococ code linked. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server/src/account_notifications.rs", 57);
    ("app-server/src/gateway_oauth_notifications.rs", 104);
    ("app-server/src/request_processors/bedrock_auth.rs", 105);
    ( "app-server/src/request_processors/account_processor/account_switching_policy.rs",
      77 );
    ( "app-server/src/request_processors/account_processor/backend_client.rs",
      43 );
    ( "app-server/src/request_processors/account_processor/bedrock_gov_cloud.rs",
      107 );
    ( "app-server/src/request_processors/account_processor/bedrock_setup.rs",
      155 );
    ( "app-server/src/request_processors/account_processor/enterprise_login.rs",
      315 );
    ( "app-server/src/request_processors/account_processor/gateway_oauth.rs",
      424 );
    ( "app-server/src/request_processors/account_processor/gcp_setup.rs",
      203 );
    ( "app-server/src/request_processors/account_processor/organization_messages.rs",
      215 );
    ( "app-server/src/request_processors/account_processor/rate_limit_resets.rs",
      169 );
    ( "app-server/src/request_processors/account_processor/security_setup.rs",
      115 );
    ("app-server/src/request_processors/account_processor/usage.rs", 61);
    ( "app-server/src/request_processors/account_processor/voice_settings.rs",
      84 );
    ("app-server-protocol/src/protocol/v2/account.rs", 1085);
    ("app-server-protocol/src/protocol/v2/bedrock.rs", 91);
    ("app-server-protocol/src/protocol/v2/gcp.rs", 27);
  ]

(* ---------- shared helpers ---------- *)

type error_kind = Invalid_request | Internal_error

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j >= !i
    && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let strip_suffix suffix s =
  if ends_with suffix s then
    Some (String.sub s 0 (String.length s - String.length suffix))
  else None

let split_once c s =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )

let contains_char s c =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

let trim_end_matches c s =
  let j = ref (String.length s - 1) in
  while !j >= 0 && s.[!j] = c do
    decr j
  done;
  if !j < 0 then "" else String.sub s 0 (!j + 1)

(* ---------- protocol v2/account wire ---------- *)

(* Account is internally tagged by "type"; every variant renames
   fields camelCase.  AmazonBedrock.usesCodexManagedCredentials
   defaults false when omitted on deserialize. *)
let account_variant_fields = function
  | "apiKey" -> Some []
  | "chatgpt" -> Some [ "email"; "planType"; "workspaceName" ]
  | "amazonBedrock" -> Some [ "usesCodexManagedCredentials" ]
  | "gcp" -> Some []
  | _ -> None

let account_of_provider = function
  | "ApiKey" -> ("apiKey", [])
  | "Chatgpt" ->
      (* workspace_name is always None from ProviderAccount *)
      ("chatgpt", [ ("workspaceName", J.Null) ])
  | "AmazonBedrock" -> ("amazonBedrock", [])
  | "Gcp" -> ("gcp", [])
  | other -> (other, [])

let bedrock_managed_credentials_default = false

(* LoginAccountParams variants: (wire type, fields, experimental
   gate or None).  chatgptAuthTokens / amazonBedrock /
   amazonBedrockAccessKeys are experimental; the rest are not. *)
let login_params_variants =
  [
    ("apiKey", [ "apiKey" ], None);
    ( "chatgpt",
      [ "codexStreamlinedLogin"; "useHostedLoginSuccessPage"; "appBrand" ],
      None );
    ("chatgptDeviceCode", [], None);
    ( "chatgptAuthTokens",
      [ "accessToken"; "chatgptAccountId"; "chatgptPlanType" ],
      Some "account/login/start.chatgptAuthTokens" );
    ( "amazonBedrock",
      [ "apiKey"; "region"; "providerId" ],
      Some "account/login/start.amazonBedrock" );
    ( "amazonBedrockAccessKeys",
      [ "accessKeyId"; "secretAccessKey"; "sessionToken"; "region";
        "providerId" ],
      Some "account/login/start.amazonBedrockAccessKeys" );
  ]

let login_params_fields wire =
  List.find_map
    (fun (w, fields, _) -> if w = wire then Some fields else None)
    login_params_variants

let login_experimental_gate wire =
  List.find_map
    (fun (w, _, gate) -> if w = wire then Some gate else None)
    login_params_variants

(* Chatgpt login booleans default false and are skipped when
   false; appBrand defaults to codex (lowercase wire) and is
   nullable-optional. *)
let login_app_brand_wire = function
  | "Codex" -> Some "codex"
  | "Chatgpt" -> Some "chatgpt"
  | _ -> None

let login_app_brand_default = "codex"

let serialize_login_chatgpt ~streamlined ~hosted_success_page ~app_brand =
  let fields = [ ("type", J.String "chatgpt") ] in
  let fields =
    if streamlined then
      fields @ [ ("codexStreamlinedLogin", J.Bool true) ]
    else fields
  in
  let fields =
    if hosted_success_page then
      fields @ [ ("useHostedLoginSuccessPage", J.Bool true) ]
    else fields
  in
  match app_brand with
  | None -> fields
  | Some brand -> fields @ [ ("appBrand", J.String brand) ]

(* providerId omitted/null defaults to Amazon Bedrock Mantle. *)
let bedrock_provider_default = "amazonBedrock"

let login_response_fields = function
  | "apiKey" -> Some []
  | "chatgpt" -> Some [ "loginId"; "authUrl" ]
  | "chatgptDeviceCode" ->
      Some [ "loginId"; "verificationUrl"; "userCode" ]
  | "chatgptAuthTokens" -> Some []
  | "amazonBedrock" -> Some []
  | _ -> None

let cancel_login_status_wire = function
  | "Canceled" -> Some "canceled"
  | "NotFound" -> Some "notFound"
  | _ -> None

(* Account sessions: add/list/switch booleans default false and
   skip when false; switch response is untagged (flattened
   sessions vs browser loginId+authUrl). *)
let sessions_add_serialize ~switch_to_added =
  if switch_to_added then [ ("switchToAddedAccount", J.Bool true) ]
  else []

let sessions_list_serialize ~refresh_workspace_metadata =
  if refresh_workspace_metadata then
    [ ("refreshWorkspaceMetadata", J.Bool true) ]
  else []

let sessions_switch_fields =
  [ "sessionId"; "accountId"; "allowBrowserLogin" ]

let sessions_response_defaults =
  [ ("supportsChatgptAccountSwitching", J.Bool false) ]

let session_workspace_defaults =
  [ ("isDeactivated", J.Bool false);
    ("isFedrampCompliantWorkspace", J.Bool false) ]

let session_workspace_kind_wire = function
  | "Personal" -> Some "personal"
  | "Workspace" -> Some "workspace"
  | _ -> None

let refresh_reason_wire = function
  | "Unauthorized" -> Some "unauthorized"
  | _ -> None

(* Debug redaction: refresh response hides access_token;
   gateway changed hides auth_url (and omits login_id);
   startup gateway and device prompt hide auth_url/user_code. *)
let debug_redacted_fields = function
  | "ChatgptAuthTokensRefreshResponse" -> [ "access_token" ]
  | "GatewayOAuthChangedNotification" -> [ "auth_url" ]
  | "StartupGatewayOAuthChangedNotification" -> [ "auth_url" ]
  | "GatewayOAuthPrompt" -> [ "verification_url"; "user_code" ]
  | _ -> []

let debug_shown_fields = function
  | "ChatgptAuthTokensRefreshResponse" ->
      [ "access_token"; "chatgpt_account_id"; "chatgpt_plan_type" ]
  | "GatewayOAuthChangedNotification" ->
      [ "auth_url"; "provider_id"; "status"; "error" ]
  | "StartupGatewayOAuthChangedNotification" -> [ "target"; "status" ]
  | "GatewayOAuthPrompt" -> [ "login_id" ]
  | _ -> []

(* Rate-limit read params: threadId nullable-optional; the two
   booleans default false and skip when false.  Params as a
   whole are nullable (NullableGetAccountRateLimitsParams). *)
let rate_limits_params_serialize ~thread_id ~supports_luna_reserve
    ~exclude_reset_credit_details =
  let fields =
    match thread_id with
    | None -> []
    | Some id -> [ ("threadId", J.String id) ]
  in
  let fields =
    if supports_luna_reserve then
      fields @ [ ("supportsLunaReserve", J.Bool true) ]
    else fields
  in
  if exclude_reset_credit_details then
    fields @ [ ("excludeResetCreditDetails", J.Bool true) ]
  else fields

let rate_limits_response_fields =
  [ "ordinaryUsageAllowed"; "rateLimits"; "rateLimitsByLimitId";
    "rateLimitResetCredits"; "accountId"; "rateLimitUpsell" ]

(* credits: null = only availableCount known; [] = details
   fetched, none available; list may be capped below count. *)
let reset_credits_detail_state = function
  | None -> `Count_only
  | Some [] -> `Fetched_empty
  | Some _ -> `Fetched

let reset_type_of_wire = function
  | "codexRateLimits" -> "CodexRateLimits"
  | _ -> "Unknown"

let reset_credit_status_of_wire = function
  | "available" -> "Available"
  | "redeeming" -> "Redeeming"
  | "redeemed" -> "Redeemed"
  | _ -> "Unknown"

let consume_outcome_wire = function
  | "Reset" -> Some "reset"
  | "NothingToReset" -> Some "nothingToReset"
  | "NoCredit" -> Some "noCredit"
  | "AlreadyRedeemed" -> Some "alreadyRedeemed"
  | _ -> None

let token_usage_params_serialize ~thread_id =
  match thread_id with
  | None -> []
  | Some id -> [ ("threadId", J.String id) ]

(* threadUsage defaults absent; summary fields all nullable. *)
let token_usage_summary_fields =
  [ "lifetimeTokens"; "peakDailyTokens"; "longestRunningTurnSec";
    "currentStreakDays"; "longestStreakDays" ]

let voice_read_params_serialize ~spoken_language =
  match spoken_language with
  | None -> []
  | Some lang -> [ ("spokenLanguage", J.String lang) ]

let workspace_message_type_of_wire = function
  | "headline" -> "Headline"
  | "announcement" -> "Announcement"
  | _ -> "Unknown"

let nudge_credit_type_wire = function
  | "Credits" -> Some "credits"
  | "UsageLimit" -> Some "usage_limit"
  | _ -> None

let nudge_status_wire = function
  | "Sent" -> Some "sent"
  | "CooldownActive" -> Some "cooldown_active"
  | _ -> None

(* GetAccountParams.refreshToken defaults false, skipped when
   false; GetAccountResponse.workspaceRouting is experimental
   (account/read.workspaceRouting), userId defaults absent. *)
let get_account_params_serialize ~refresh_token =
  if refresh_token then [ ("refreshToken", J.Bool true) ] else []

let workspace_routing_experimental_gate = "account/read.workspaceRouting"

let routing_override_wire = function
  | "NoConstraint" -> Some "NO_CONSTRAINT"
  | "Us" -> Some "us"
  | "UsCr" -> Some "us_cr"
  | _ -> None

let routing_override_of_wire = function
  | "NO_CONSTRAINT" -> Some "NoConstraint"
  | "us" -> Some "Us"
  | "us_cr" -> Some "UsCr"
  | _ -> None

let account_update_reason_of_wire = function
  | "workspaceRoutingReady" -> "WorkspaceRoutingReady"
  | _ -> "Unknown"

let gateway_status_wire = function
  | "NotReady" -> Some "notReady"
  | "Started" -> Some "started"
  | "Succeeded" -> Some "succeeded"
  | "Failed" -> Some "failed"
  | _ -> None

let gateway_target_wire = function
  | "ConfigServer" -> Some "configServer"
  | _ -> None

(* Gateway read: supportsDeviceAuth defaults false;
   login params deviceAuth defaults false, skipped when false;
   target mutually exclusive with modelProvider, startup only. *)
let gateway_login_serialize ~model_provider ~target ~device_auth =
  let fields =
    match model_provider with
    | None -> []
    | Some p -> [ ("modelProvider", J.String p) ]
  in
  let fields =
    match target with
    | None -> fields
    | Some t -> fields @ [ ("target", J.Object [ ("kind", J.String t) ]) ]
  in
  if device_auth then fields @ [ ("deviceAuth", J.Bool true) ] else fields

let rate_limit_reached_type_wire = function
  | "RateLimitReached" -> Some "rate_limit_reached"
  | "WorkspaceOwnerCreditsDepleted" ->
      Some "workspace_owner_credits_depleted"
  | "WorkspaceMemberCreditsDepleted" ->
      Some "workspace_member_credits_depleted"
  | "WorkspaceOwnerUsageLimitReached" ->
      Some "workspace_owner_usage_limit_reached"
  | "WorkspaceMemberUsageLimitReached" ->
      Some "workspace_member_usage_limit_reached"
  | _ -> None

(* Core window used_percent is f64; wire rounds to i32
   (half away from zero, Rust f64::round). *)
let rate_limit_window_used_percent value =
  if value >= 0.0 then int_of_float (floor (value +. 0.5))
  else -int_of_float (floor ((-.value) +. 0.5))

let rate_limit_snapshot_fields =
  [ "limitId"; "limitName"; "normalModelSlug"; "primary"; "secondary";
    "credits"; "individualLimit"; "spendControlReached"; "planType";
    "rateLimitReachedType" ]

(* SpendControl unit defaults (credits) when older servers omit
   it; limit is a decimal string or "unlimited"; unlimited cap
   reports remainingPercent 100 for compatibility. *)
let spend_control_unit_default = "credits"
let spend_control_unlimited_limit = "unlimited"
let spend_control_unlimited_remaining_percent = 100

let desktop_onboarding_entrypoint_wire = function
  | "LifeSciences" -> Some "life_sciences"
  | _ -> None

let security_setup_fields =
  [ "accountId"; "userId"; "title"; "description"; "action" ]

(* ---------- protocol v2/bedrock + v2/gcp wire ---------- *)

let aws_credential_type_wire = function
  | "AccessKeys" -> Some "accessKeys"
  | "BedrockApiKey" -> Some "bedrockApiKey"
  | _ -> None

let bedrock_setup_variant_fields = function
  | "profile" -> Some [ "profile"; "region"; "providerId" ]
  | "environment" -> Some [ "region"; "providerId" ]
  | _ -> None

let bedrock_discover_fields = [ "profiles"; "environmentCredentials" ]

let gov_cloud_response_fields = [ "isGovCloud"; "shouldWarn" ]

(* GcpSetupParams: location omission/null selects "global";
   credentialFile omission/null clears the user override (ADC). *)
let gcp_setup_fields = [ "projectId"; "location"; "credentialFile" ]
let gcp_default_location = "global"

(* ---------- account_notifications owner gating ---------- *)

(* LoginCompleted always delivered; a success whose owner
   generation moved is flipped to failure.  Updated is dropped
   entirely when the owner moved.  Envelope targets one
   connection or broadcasts. *)
type account_notification_decision =
  | Deliver_login_completed of bool * string option
  | Deliver_updated
  | Drop_updated

let account_notification_decision ~kind ~success ~error ~owner_generation
    ~current_generation =
  match kind with
  | `Login_completed ->
      if success && current_generation <> owner_generation then
        Deliver_login_completed
          (false, Some "account changed before sign-in completed")
      else Deliver_login_completed (success, error)
  | `Updated ->
      if current_generation <> owner_generation then Drop_updated
      else Deliver_updated

let account_notification_envelope = function
  | Some _connection_id -> `To_connection
  | None -> `Broadcast

(* ---------- account_switching_policy ---------- *)

type membership = {
  id : string;
  plan : [ `None
         | `Known of string
         | `Unknown_sku of string ];
  is_deactivated : bool;
  is_government : bool;
  self_serve_business_switching : bool option;
  enable_account_switching : bool option;
}

(* Plan category predicates mirror PlanType helpers; the caller
   supplies the category of a known plan. *)
let plan_is_team_like = function
  | "team" | "business" | "enterprise" | "enterprise_cbp_usage_based"
  | "enterprise_cbp_automation" ->
      true
  | _ -> false

let plan_is_workspace_account = function
  | "free" | "go" | "plus" | "pro" | "prolite" | "unknown" -> false
  | _ -> true

let plan_is_education_like = function
  | "edu" | "edu_plus" | "edu_pro" | "education" -> true
  | _ -> false

let allows_account_switching (m : membership) =
  match m.plan with
  | `None -> false
  | `Known plan ->
      if plan_is_team_like plan then
        match m.self_serve_business_switching with
        | Some v -> v
        | None -> true
      else
        (not (plan_is_workspace_account plan))
        || plan_is_education_like plan
        || plan = "sci" || plan = "sci_plus"
        || m.enable_account_switching = Some true
  | `Unknown_sku sku ->
      sku <> ""
      && (List.mem sku
            [ "free_workspace"; "rosalind_academic";
              "rosalind_academic_prolite"; "quorum"; "deprecated_edu";
              "k12" ]
          || m.enable_account_switching = Some true)

let selected_commercial_workspace ~memberships ~selected =
  let matches =
    List.filter
      (fun (m : membership) -> m.id <> "" && Some m.id = selected)
      memberships
  in
  match matches with
  | [] -> Error (Invalid_request, "The selected workspace is unavailable")
  | [ m ] ->
      if m.is_deactivated then
        Error (Invalid_request, "The selected workspace is unavailable")
      else if m.is_government then
        Error (Invalid_request, "Sign in to switch government workspaces")
      else Ok m.id
  | _ -> Error (Invalid_request, "The selected workspace is unavailable")

(* Restricted membership (or incomplete inventory) blocks adding
   or switching even when a personal workspace is selected;
   checked before the selected-workspace validation. *)
let check_account_switch_policy ~inventory_complete ~memberships ~selected =
  if
    (not inventory_complete)
    || not (List.for_all allows_account_switching memberships)
  then
    Error
      ( Invalid_request,
        "Your workspace does not allow adding or switching accounts" )
  else selected_commercial_workspace ~memberships ~selected

(* ---------- backend_client ---------- *)

(* Latest config is loaded per call; runtime-auth and client
   construction failures both map to internal_error(message);
   no extra headers are sent. *)
let backend_client_error message = (Internal_error, message)
let backend_client_headers = []
let backend_client_config_source = `Latest_config

(* ---------- usage (provider spend -> rate limits) ---------- *)

let usage_unavailable provider_id =
  ( Invalid_request,
    Printf.sprintf "usage is unavailable for model provider `%s`"
      provider_id,
    Some "usageUnavailable" )

(* Missing spend: gateway-enrolled gateway provider reports
   usageUnavailable; anything else is the historical 404
   internal error. *)
let usage_missing_spend ~gateway_enrolled ~provider_id =
  if gateway_enrolled && provider_id = "gateway" then
    let kind, message, _ = usage_unavailable provider_id in
    Error (kind, message)
  else Error (Internal_error, "Gateway usage request failed (HTTP 404)")

type provider_spend = {
  limit_usd : string option;
  used_usd : string;
  used_percent : int option;
  resets_at : int;
  reached : bool;
}

(* Snapshot: limitId = provider id, limitName = provider name,
   windows/credits/plan/reached-type absent, individualLimit in
   USD with remaining = 100 - usedPercent (default 0); the
   by-limit-id map holds exactly this snapshot and
   ordinaryUsageAllowed/reset credits/account/upsell are null. *)
let provider_usage_snapshot ~provider_id ~provider_name spend =
  [ ("limitId", J.String provider_id);
    ("limitName", J.String provider_name);
    ("normalModelSlug", J.Null); ("primary", J.Null);
    ("secondary", J.Null); ("credits", J.Null);
    ( "individualLimit",
      J.Object
        [ ("unit", J.String "usd");
          ( "limit",
            J.String
              (match spend.limit_usd with
               | Some v -> v
               | None -> "unlimited") );
          ("used", J.String spend.used_usd);
          ( "remainingPercent",
            J.int
              (100
              - (match spend.used_percent with
                 | Some v -> v
                 | None -> 0)) );
          ("resetsAt", J.int spend.resets_at) ] );
    ("spendControlReached", J.Bool spend.reached);
    ("planType", J.Null); ("rateLimitReachedType", J.Null) ]

let provider_usage_response_extras =
  [ ("ordinaryUsageAllowed", J.Null);
    ("rateLimitResetCredits", J.Null); ("accountId", J.Null);
    ("rateLimitUpsell", J.Null) ]

(* ---------- rate_limit_resets ---------- *)

let reset_consume_timeout_seconds = 10
let reset_details_timeout_seconds = 5
let reset_timeout_env_var = "CODEX_TEST_RATE_LIMIT_RESET_REQUEST_TIMEOUT_MS"

(* Guard order: empty idempotencyKey, then empty creditId, then
   auth presence, then codex-backend (ChatGPT) auth. *)
let reset_consume_guard ~idempotency_key ~credit_id ~has_auth
    ~uses_codex_backend =
  if idempotency_key = "" then
    Error (Invalid_request, "idempotencyKey must not be empty")
  else if credit_id = Some "" then
    Error (Invalid_request, "creditId must not be empty")
  else if not has_auth then
    Error
      ( Invalid_request,
        "codex account authentication required for rate limit reset credits"
      )
  else if not uses_codex_backend then
    Error
      ( Invalid_request,
        "chatgpt authentication required for rate limit reset credits" )
  else Ok ()

let reset_consume_route = function
  | Some _credit_id -> `By_id
  | None -> `Next_available

let reset_consume_timeout_error =
  (Internal_error, "rate limit reset consume timed out")

let reset_consume_failure_error message =
  (Internal_error, "failed to consume rate limit reset: " ^ message)

(* Detail lookup never fails the read: backend error, timeout
   and parse failure all fall back to the usage summary. *)
let reset_details_fallback = function
  | `Ok summary -> Some summary
  | `Backend_error _ | `Timeout | `Parse_error _ -> None

let reset_type_of_backend = function
  | "codex_rate_limits" -> "CodexRateLimits"
  | _ -> "Unknown"

let reset_status_of_backend = function
  | "available" -> "Available"
  | "redeeming" -> "Redeeming"
  | "redeemed" -> "Redeemed"
  | _ -> "Unknown"

(* RFC3339 -> unix seconds for the shapes the backend returns
   (YYYY-MM-DDTHH:MM:SS[.frac](Z|+HH:MM|-HH:MM)). *)
let days_from_civil y m d =
  let y = if m <= 2 then y - 1 else y in
  let era = if y >= 0 then y else y - 399 in
  let era = era / 400 in
  let yoe = y - era * 400 in
  let mp = if m > 2 then m - 3 else m + 9 in
  let doy = (153 * mp + 2) / 5 + d - 1 in
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy in
  era * 146097 + doe - 719468

let parse_rfc3339_seconds s =
  let int_at i len =
    try Some (int_of_string (String.sub s i len)) with _ -> None
  in
  if String.length s < 20 then None
  else
    match
      ( int_at 0 4, int_at 5 2, int_at 8 2, int_at 11 2, int_at 14 2,
        int_at 17 2 )
    with
    | Some y, Some mo, Some d, Some h, Some mi, Some sec
      when s.[4] = '-' && s.[7] = '-' && (s.[10] = 'T' || s.[10] = 't')
           && s.[13] = ':' && s.[16] = ':' ->
        let rest = String.sub s 19 (String.length s - 19) in
        let rest =
          if starts_with "." rest then
            match
              List.find_map
                (fun c -> String.index_opt rest c)
                [ 'Z'; 'z'; '+'; '-' ]
            with
            | Some i -> String.sub rest i (String.length rest - i)
            | None -> rest
          else rest
        in
        let offset =
          if rest = "Z" || rest = "z" then Some 0
          else if String.length rest = 6 && rest.[3] = ':' then
            match
              ( int_of_string_opt (String.sub rest 1 2),
                int_of_string_opt (String.sub rest 4 2) )
            with
            | Some oh, Some om ->
                let v = oh * 3600 + om * 60 in
                if rest.[0] = '+' then Some v
                else if rest.[0] = '-' then Some (-v)
                else None
            | _ -> None
          else None
        in
        (match offset with
         | None -> None
         | Some off ->
             Some
               (days_from_civil y mo d * 86400 + h * 3600 + mi * 60 + sec
              - off))
    | _ -> None

let reset_credit_timestamp ~credit_id ~field value =
  match parse_rfc3339_seconds value with
  | Some ts -> Ok ts
  | None ->
      Error
        (Printf.sprintf "invalid %s for credit `%s`: failed to parse \
                         timestamp `%s`"
           field credit_id value)

(* ---------- security_setup ---------- *)

let security_setup_timeout_seconds = 3

(* Every failure collapses to notice=None (never an RPC error):
   saved login must be ChatGPT, non-FedRAMP, token-identical to
   the active ChatGPT auth, with account+user ids present; the
   runtime binding only applies to OpenAI API urls; after the
   fetch the login mode/account/user/FedRAMP/source generation
   are rechecked before the notice is exposed. *)
let security_setup_precheck ~saved_is_chatgpt ~saved_is_fedramp
    ~active_is_chatgpt ~tokens_match ~has_account_id ~has_user_id =
  saved_is_chatgpt && not saved_is_fedramp && active_is_chatgpt
  && tokens_match && has_account_id && has_user_id

let security_setup_url base_url =
  trim_end_matches '/' base_url ^ "/wham/security-setup"

let security_setup_recheck ~generation_matches ~active_is_chatgpt
    ~account_matches ~user_matches ~is_fedramp =
  generation_matches && active_is_chatgpt && account_matches && user_matches
  && not is_fedramp

let security_setup_header = "chatgpt-account-id"

(* ---------- voice_settings ---------- *)

let voice_settings_auth_error =
  (Invalid_request, "ChatGPT authentication required for voice settings")

(* Backend root: resolve, strip trailing '/', strip one
   trailing "/backend-api", then re-append "/backend-api";
   client is built without redirects. *)
let voice_settings_backend_url resolved =
  let root = trim_end_matches '/' resolved in
  let root =
    match strip_suffix "/backend-api" root with
    | Some r -> r
    | None -> root
  in
  root ^ "/backend-api"

(* Option name falls back to the voice id; empty preview urls
   are dropped to null. *)
let voice_option_map ~voice ~name ~description ~accent ~preview_url =
  [ ("voice", J.String voice);
    ( "name",
      J.String (match name with Some n -> n | None -> voice) );
    ( "description",
      match description with Some d -> J.String d | None -> J.Null );
    ("accent", match accent with Some a -> J.String a | None -> J.Null);
    ( "previewUrl",
      match preview_url with
      | Some url when url <> "" -> J.String url
      | _ -> J.Null ) ]

(* ---------- bedrock_gov_cloud ---------- *)

(* Official endpoint hostnames take precedence over credential
   and configured regions.  Only bedrock-mantle.*.api.aws and
   bedrock-runtime[-fips].*.amazonaws.com carry a region, and
   it must be a single label (lookalike proxies do not). *)
let bedrock_endpoint_region host =
  let host = trim_end_matches '.' host in
  match split_once '.' host with
  | None -> None
  | Some (service, rest) ->
      let region =
        match service with
        | "bedrock-mantle" -> strip_suffix ".api.aws" rest
        | "bedrock-runtime" | "bedrock-runtime-fips" ->
            strip_suffix ".amazonaws.com" rest
        | _ -> None
      in
      (match region with
       | Some r when r <> "" && not (contains_char r '.') -> Some r
       | _ -> None)

let bedrock_endpoint_hostname_error =
  (Internal_error, "Amazon Bedrock endpoint has no valid hostname")

let bedrock_region_resolve_error message =
  ( Internal_error,
    "failed to resolve Amazon Bedrock region: " ^ message )

let bedrock_config_load_error message =
  (Internal_error, "failed to load configuration: " ^ message)

(* Non-Bedrock provider: both false.  GovCloud warning needs
   api-only login methods AND an enabled application network
   policy allowing the exact endpoint domain. *)
let gov_cloud_should_warn ~is_gov_cloud ~allowed_login_methods
    ~network_enabled ~domain_permission =
  if not is_gov_cloud then false
  else
    let api_only =
      match allowed_login_methods with
      | Some methods ->
          methods <> [] && List.for_all (fun m -> m = "api") methods
      | None -> false
    in
    let network_allowed =
      network_enabled && domain_permission = Some "allow"
    in
    not api_only || not network_allowed

let gov_cloud_domain ~endpoint_domain ~is_runtime ~region =
  match endpoint_domain with
  | Some domain -> domain
  | None ->
      if is_runtime then
        Printf.sprintf "bedrock-runtime.%s.amazonaws.com" region
      else Printf.sprintf "bedrock-mantle.%s.api.aws" region

(* ---------- bedrock_setup + bedrock_auth ---------- *)

let aws_env_names =
  [ "AWS_ACCESS_KEY_ID"; "AWS_SECRET_ACCESS_KEY";
    "AWS_BEARER_TOKEN_BEDROCK"; "AWS_REGION" ]

(* Env values are trimmed; empty-after-trim counts as absent. *)
let non_empty_env_value = function
  | None -> None
  | Some value ->
      let value = trim value in
      if value = "" then None else Some value

(* Discover order: accessKeys first, then bedrockApiKey; each
   carries the (trimmed, optional) AWS_REGION. *)
let bedrock_environment_credentials ~access_key_id ~secret_access_key
    ~bearer_token ~region =
  let region = non_empty_env_value region in
  let available =
    [ ( "accessKeys",
        non_empty_env_value access_key_id <> None
        && non_empty_env_value secret_access_key <> None );
      ("bedrockApiKey", non_empty_env_value bearer_token <> None) ]
  in
  List.filter_map
    (fun (kind, ok) -> if ok then Some (kind, region) else None)
    available

let bedrock_discover_error message =
  (Internal_error, "failed to discover AWS profiles: " ^ message)

(* Setup guard order: provider-login gate, prepare provider
   write, managed-credential conflict (environment only),
   supported region, then profile/env credential checks; the
   active login is cancelled before committing, and the model
   catalog is invalidated after. *)
let bedrock_setup_managed_conflict ~is_environment ~has_managed_credentials =
  if is_environment && has_managed_credentials then
    Error
      ( Invalid_request,
        "Codex-managed Bedrock credentials are already configured and \
         take priority over AWS environment credentials. Run `codex \
         logout` and try again." )
  else Ok ()

let bedrock_region_error region =
  ( Invalid_request,
    Printf.sprintf "Amazon Bedrock does not support region `%s`" region )

let bedrock_profile_empty_error =
  (Invalid_request, "AWS profile name must not be empty.")

let bedrock_profile_load_error ~profile ~message =
  ( Invalid_request,
    Printf.sprintf "failed to load credentials for AWS profile `%s`: %s"
      profile message )

let bedrock_env_credentials_missing_error =
  ( Invalid_request,
    "No AWS credentials found. Please Configure AWS credentials or \
     complete AWS sign-in, then try again." )

let bedrock_setup_trim ~profile ~region =
  ( (match profile with Some p -> Some (trim p) | None -> None),
    trim region )

(* prepare_bedrock_provider settings: aws.profile always set
   (null clears), aws.region only when supplied (access-keys
   login and setup supply it; api-key login does not). *)
let bedrock_provider_settings ~profile ~region =
  let settings = [ ("aws.profile", profile) ] in
  match region with
  | Some region -> settings @ [ ("aws.region", Some region) ]
  | None -> settings

let bedrock_provider_id_wire = function
  | "AmazonBedrock" -> "amazon-bedrock"
  | "AmazonBedrockRuntime" -> "amazon-bedrock-runtime"
  | other -> other

let bedrock_credential_export_error =
  ( Invalid_request,
    "Amazon Bedrock is configured to use `aws.credential_export`. \
     Please clear this setting to use another sign-in method." )

let bedrock_layers_load_error message =
  ( Internal_error,
    "failed to load configuration layers: " ^ message )

(* Clearing managed Bedrock provider config: null Replace edits,
   no user-config reload, one retry after reloading on a
   config-version conflict only. *)
let bedrock_clear_decision ~has_paths ~attempt ~write_error_code =
  if not has_paths then `Nothing_to_clear
  else if attempt = 0 && write_error_code = Some "configVersionConflict"
  then `Reload_and_retry_once
  else `Done

let bedrock_clear_edit key_path = (key_path, J.Null, "replace")
let bedrock_clear_reload_user_config = false

let bedrock_clear_reload_error message =
  ( Internal_error,
    "failed to reload Amazon Bedrock configuration: " ^ message )

(* ---------- gcp_setup ---------- *)

(* Provider write settings in order; project/location trimmed,
   location defaults "global", credential_file passed through
   (null clears the override).  Verification runs under the
   network permit before commit; login cancel and catalog
   invalidation happen after commit. *)
let gcp_provider_settings ~project_id ~location ~credential_file =
  [ ("base_url", None); ("project_id", Some (trim project_id));
    ( "location",
      Some
        (trim
           (match location with Some l -> l | None -> gcp_default_location))
    );
    ("credential_file", credential_file) ]

let gcp_auth_error_reason_wire = function
  | "GcloudNotInstalled" -> "gcloudNotInstalled"
  | "CredentialFileInvalid" -> "credentialFileInvalid"
  | "AuthCommandFailed" -> "authCommandFailed"
  | other -> other

(* ADC file must be a JSON object (not a positional array) with
   a nonempty string "type"; contents are streamed, not kept. *)
let gcp_adc_decision ~is_object ~kind =
  if not is_object then
    Error "expected a Google Cloud credential object"
  else
    match kind with
    | Some k when trim k <> "" -> Ok ()
    | _ -> Error "expected a nonempty credential type"

let gcp_credential_file_read_error message =
  ( Invalid_request,
    "Cannot read the Google Cloud credential file: " ^ message )

let gcp_adc_invalid_error =
  ( Invalid_request,
    "Expected a Google Cloud credential file containing a JSON object \
     with a nonempty string type." )

let gcp_not_installed_error =
  ( Invalid_request,
    "Cannot find gcloud on the app-server host. Check its installation \
     and PATH." )

let gcp_auth_command_failed_error =
  ( Invalid_request,
    "The Google Cloud auth command could not obtain an access token." )

(* gcloud-missing is distinguished only for the default-gcloud
   path, a transient NotFound refresh error, and a live cwd. *)
let gcp_refresh_error_decision ~default_gcloud ~transient_not_found
    ~cwd_is_dir =
  if default_gcloud && transient_not_found && cwd_is_dir then
    `Gcloud_not_installed
  else `Auth_command_failed

let gcp_missing_auth_manager_error =
  (Internal_error, "Missing GCP auth manager.")

let gcp_credential_env_var = "GOOGLE_APPLICATION_CREDENTIALS"

(* ---------- organization_messages ---------- *)

let org_messages_load_timeout_seconds = 10
let org_messages_state_file = "organization-message-dismissals.json"
let org_messages_lock_file = "organization-message-dismissals.lock"

(* Gateway path only when a config server is configured AND
   the gateway is enrolled; otherwise the caller falls through
   to the backend workspace-messages read. *)
let org_messages_gateway_gate ~has_config_server ~gateway_enrolled =
  has_config_server && gateway_enrolled

let org_messages_load_failed_reason = "organizationMessageLoadFailed"

(* Archived messages are filtered before validation; invalid =
   empty scope, more than one live message, or an empty
   id / blank body. *)
let org_messages_invalid ~scope_id ~live_messages =
  scope_id = "" || List.length live_messages > 1
  || List.exists
       (fun (id, body) -> id = "" || trim body = "")
       live_messages

let org_messages_invalid_error = "The gateway returned invalid announcements"
let org_messages_sign_in_error =
  "Sign in to the management gateway to read announcements"

let org_messages_required_error = "Management gateway sign-in is required"
let org_messages_credentials_invalid_error =
  "Management gateway credentials are invalid"

let org_messages_load_error = "Could not load gateway announcements."
let org_messages_timeout_error = "Loading gateway announcements timed out."

(* One retry, only on the first unauthorized response whose
   credentials can be rejected. *)
let org_messages_retry_decision ~attempt ~is_unauthorized
    ~reject_credentials =
  attempt = 0 && is_unauthorized && reject_credentials

(* Scope identity hashes (base_url without trailing '/', scope)
   so dismissals never leak across gateways/scopes; a stored
   dismissal is reported only while its message is still live. *)
let org_messages_scope_identity ~base_url ~scope_id =
  (trim_end_matches '/' base_url, scope_id)

let org_messages_dismissed ~dismissal ~live_ids =
  match dismissal with
  | Some id when List.mem id live_ids -> Some id
  | _ -> None

let org_messages_dismiss_lock_error =
  "Another Codex window is saving dismissal. Try again."

(* Corrupt dismissal state reads as empty; only NotFound is
   also empty, other IO errors propagate. *)
let org_messages_read_dismissals = function
  | `Ok entries -> Ok entries
  | `Corrupt -> Ok []
  | `Not_found -> Ok []
  | `Io_error message -> Error message

(* Gateway messages are always Announcement type, created_at
   always present. *)
let org_message_map ~message_id ~message_body ~created_at ~archived_at =
  [ ("messageId", J.String message_id);
    ("messageType", J.String "announcement");
    ("messageBody", J.String message_body);
    ("createdAt", J.int created_at);
    ( "archivedAt",
      match archived_at with Some ts -> J.int ts | None -> J.Null ) ]

(* ---------- enterprise_login ---------- *)

let enterprise_completion_is_complete = function
  | "Succeeded" -> true
  | "Failed" -> true
  | _ -> false

let enterprise_cancel_timeout_seconds = 10
let enterprise_previous_close_timeout_seconds = 10

(* Cancel: no id also resets the setup epoch; an id mismatch or
   no active attempt returns false; a timed-out attempt stays
   installed so a replacement still waits for port cleanup. *)
let enterprise_cancel_decision ~login_id ~active_id =
  match (login_id, active_id) with
  | _, None -> `Not_found
  | Some id, Some active when id <> active -> `Not_found
  | _ -> `Cancel_active

let enterprise_clear_decision ~login_id ~active_id =
  active_id = Some login_id

let enterprise_cancelled_error =
  (Internal_error, "enterprise sign-in was cancelled")

let enterprise_previous_not_closed_error =
  (Internal_error, "previous enterprise sign-in did not close")

let enterprise_account_changed_error =
  (Internal_error, "Codex account changed during enterprise sign-in")

(* Configuration stays current only while xaa is enabled, the
   credential store is not disabled, the keyring backend is
   unchanged, and the target server is enabled with the same
   EMA registration. *)
let enterprise_configuration_current ~xaa_enabled ~store_disabled
    ~keyring_matches ~server_enabled ~registration_matches =
  xaa_enabled && not store_disabled && keyring_matches && server_enabled
  && registration_matches

(* Commit admission rechecks, in order: account still current,
   configuration still current, persisted authority reread,
   then under the active lock: same attempt, not cancelled,
   same login generation, same EMA scope.  Cached bearers are
   revoked before the grant is replaced. *)
let enterprise_commit_admission ~account_current ~configuration_current
    ~attempt_current ~not_cancelled ~generation_matches ~scope_matches =
  account_current && configuration_current && attempt_current
  && not_cancelled && generation_matches && scope_matches

let enterprise_error_details =
  [ "failed to start enterprise sign-in";
    "Enterprise sign-in was cancelled.";
    "Enterprise sign-in authorization failed.";
    "Enterprise sign-in credential commit failed." ]

(* ---------- gateway_oauth + notifications ---------- *)

type gateway_auth_status =
  | Gw_not_ready
  | Gw_started
  | Gw_succeeded
  | Gw_failed of string

(* Provider status reduction, left to right: Started wins over
   everything; otherwise the last failure in session order;
   otherwise NotReady until every session succeeded; no
   sessions means no status. *)
let gateway_provider_status statuses =
  let combine current next =
    match (current, next) with
    | Gw_started, _ | _, Gw_started -> Gw_started
    | _, Gw_failed _ -> next
    | Gw_failed _, _ -> current
    | Gw_not_ready, _ | _, Gw_not_ready -> Gw_not_ready
    | Gw_succeeded, Gw_succeeded -> Gw_succeeded
  in
  match statuses with
  | [] -> None
  | first :: rest -> Some (List.fold_left combine first rest)

let gateway_status_fields = function
  | Gw_not_ready -> ("notReady", None)
  | Gw_started -> ("started", None)
  | Gw_succeeded -> ("succeeded", None)
  | Gw_failed message -> ("failed", Some message)

let gateway_all_signed_in statuses =
  gateway_provider_status statuses = Some Gw_succeeded

(* Device login: some session must advertise device auth;
   zero pending is already-done, exactly one pending must
   support it, multiple pending need browser sign-in. *)
let gateway_device_decision ~any_supports_device ~pending_supports =
  if not any_supports_device then
    Error
      (Invalid_request, "The gateway does not support device authorization")
  else
    match pending_supports with
    | [] -> Ok `Already_signed_in
    | [ true ] -> Ok `Prompt_device
    | [ false ] ->
        Error
          ( Invalid_request,
            "The gateway does not support device authorization" )
    | _ ->
        Error
          ( Invalid_request,
            "Use browser sign-in to authorize multiple gateway credentials"
          )

(* Earlier credentials can expire while a later sign-in is
   approved: multi-session login rechecks all-signed-in. *)
let gateway_finish_login ~session_count ~all_signed_in =
  if session_count > 1 && not all_signed_in then
    Error
      ( Internal_error,
        "Another gateway sign-in is required. Sign in again." )
  else Ok ()

(* Read: device support is reported for a single session even
   after login, else only when exactly one session is pending. *)
let gateway_read_supports_device ~session_supports ~pending_supports =
  match (session_supports, pending_supports) with
  | [ only ], _ -> only
  | _, [ only ] -> only
  | _ -> false

let gateway_login_guard ~has_target ~connection_closed ~already_active
    ~session_count ~primary_account_required ~has_primary_account =
  if has_target then
    Error
      ( Invalid_request,
        "Explicit gateway OAuth targets are available only during startup"
      )
  else if connection_closed then
    Error (Invalid_request, "The connection is closed")
  else if already_active then
    Error (Invalid_request, "Gateway sign-in is already in progress")
  else if session_count = 0 then
    Error
      (Invalid_request, "The selected provider does not use gateway OAuth")
  else if primary_account_required && not has_primary_account then
    Error
      ( Invalid_request,
        "Sign in to your primary account before signing in to the gateway"
      )
  else Ok ()

(* Browser pending selection: one session always prompts
   (sign-in-again), all-signed-in prompts for each, otherwise
   only sessions still needing login. *)
let gateway_browser_pending ~session_count ~all_signed_in =
  if session_count = 1 || all_signed_in then `All_sessions
  else `Needing_login

let gateway_cancel_decision ~active_owner ~owner =
  match active_owner with
  | None -> Ok `No_active_login
  | Some active when active <> owner ->
      Error
        (Invalid_request, "Gateway sign-in belongs to another connection")
  | Some _ -> Ok `Cancel_and_wait

let gateway_connection_closed_cancels ~active_owner ~owner =
  active_owner = Some owner

let gateway_pending_check_error =
  (Internal_error, "Could not check saved Gateway sign-in")

let gateway_sign_in_cancelled_error =
  (Invalid_request, "Gateway sign-in cancelled")

(* Logout reserves every distinct credential store before
   deleting; a broken config only skips gateway logout when
   the startup provider has no gateway OAuth and no gateway
   client was ever created. *)
let gateway_logout_reservations credential_ids =
  let rec go seen = function
    | [] -> []
    | id :: rest ->
        if List.mem id seen then go seen rest
        else id :: go (id :: seen) rest
  in
  go [] credential_ids

let gateway_logout_broken_config_decision ~startup_has_gateway_oauth
    ~has_gateway_clients =
  if (not startup_has_gateway_oauth) && not has_gateway_clients then
    `Skip_gateway_logout
  else `Propagate_error

let gateway_logout_failure_error message =
  (Internal_error, "gateway logout failed: " ^ message)

(* Status-change forwarding: lagged receivers continue, closed
   receivers stop; only providers sharing the changed grant
   are notified, with the changed status substituted for
   sharing sessions and snapshots for the rest. *)
let gateway_event_stream_decision = function
  | `Lagged -> `Continue
  | `Closed -> `Stop
  | `Change -> `Forward

(* ---------- account processor guards (overlap surface) ---------- *)

let host_owned_auth_error =
  ( Invalid_request,
    "Configured external authentication is owned by the app-server host \
     and cannot be changed through account RPCs." )

let external_auth_active_error =
  ( Invalid_request,
    "External auth is active. Use account/login/start \
     (chatgptAuthTokens) to update it or account/logout to clear it." )

(* Provider login gate order: workload identity, external
   ChatGPT auth, then forced-login-method (API) allowance. *)
let provider_login_gate ~workload_identity ~external_chatgpt_active
    ~api_login_allowed ~provider =
  if workload_identity then Error host_owned_auth_error
  else if external_chatgpt_active then Error external_auth_active_error
  else if not api_login_allowed then
    let operation =
      match provider with
      | `Amazon_bedrock -> "Amazon Bedrock login"
      | `Gcp -> "Google Cloud setup"
    in
    Error
      ( Invalid_request,
        operation ^ " is disabled. Use ChatGPT login instead." )
  else Ok ()

let api_key_login_gate ~external_chatgpt_active ~api_login_allowed =
  if external_chatgpt_active then Error external_auth_active_error
  else if not api_login_allowed then
    Error
      (Invalid_request, "API key login is disabled. Use ChatGPT login instead.")
  else Ok ()

let chatgpt_login_gate ~external_chatgpt_active ~chatgpt_login_allowed =
  if external_chatgpt_active then Error external_auth_active_error
  else if not chatgpt_login_allowed then
    Error
      ( Invalid_request,
        "ChatGPT login is disabled. Use API key login instead." )
  else Ok ()

let external_tokens_login_gate ~chatgpt_login_allowed =
  if not chatgpt_login_allowed then
    Error
      ( Invalid_request,
        "External ChatGPT auth is disabled. Use API key login instead." )
  else Ok ()

let bedrock_api_key_empty_error =
  (Invalid_request, "Amazon Bedrock API key must not be empty.")

let bedrock_access_keys_empty_error =
  ( Invalid_request,
    "AWS access key ID and secret access key must not be empty." )

let bedrock_login_credentials_gate ~kind ~api_key ~access_key_id
    ~secret_access_key =
  match kind with
  | `Api_key ->
      if trim api_key = "" then Error bedrock_api_key_empty_error
      else Ok ()
  | `Access_keys ->
      if trim access_key_id = "" || trim secret_access_key = "" then
        Error bedrock_access_keys_empty_error
      else Ok ()

(* Session token is trimmed and dropped when empty. *)
let bedrock_session_token_normalize = function
  | None -> None
  | Some token ->
      let token = trim token in
      if token = "" then None else Some token

(* Device-code start: NotFound is an invalid request (device
   code disabled), anything else is internal. *)
let device_code_start_error ~is_not_found ~message =
  if is_not_found then (Invalid_request, message)
  else (Internal_error, "failed to request device code: " ^ message)

let cancel_login_id_error login_id =
  (Invalid_request, "invalid login id: " ^ login_id)

(* Cancel checks the enterprise login first, then the ChatGPT
   browser/device login; unknown ids report notFound. *)
let cancel_login_decision ~enterprise_canceled ~chatgpt_found =
  if enterprise_canceled then "canceled"
  else if chatgpt_found then "canceled"
  else "notFound"

let external_workspace_allowlist_error ~expected ~received =
  ( Invalid_request,
    Printf.sprintf
      "External auth must use one of workspace(s) [%s], but received %S."
      (String.concat "; " (List.map (Printf.sprintf "%S") expected))
      received )

(* Refresh-on-read: external auth is a no-op; a permanent
   failure reason marks FailedPermanently, otherwise transient. *)
let refresh_token_outcome ~external_active ~requested ~failure =
  if external_active || not requested then `Not_attempted_or_succeeded
  else
    match failure with
    | None -> `Not_attempted_or_succeeded
    | Some `Permanent -> `Failed_permanently
    | Some `Transient -> `Failed_transiently

(* Auth status: providers not requiring OpenAI auth report
   method/token null and requiresOpenaiAuth=false without
   touching auth.  Workload identity and header/agent-identity/
   personal-access-token auth never expose a token; a permanent
   refresh failure omits it when requested; an empty or
   unreadable token reports no auth method at all. *)
let auth_status_decision ~requires_openai_auth ~has_auth ~auth_mode
    ~token_hidden_kind ~include_token ~permanent_refresh_failure ~token =
  if not requires_openai_auth then (None, None, Some false)
  else if not has_auth then (None, None, Some true)
  else if
    token_hidden_kind || (include_token && permanent_refresh_failure)
  then (Some auth_mode, None, Some true)
  else
    match token with
    | Some token when token <> "" ->
        (Some auth_mode, (if include_token then Some token else None),
         Some true)
    | _ -> (None, None, Some true)

(* Logout order: workload gate, cancel active login, gateway
   logout, configured-account logout, MCP invalidation, clear
   account configuration, catalog invalidation, clear routing. *)
let logout_steps =
  [ "workload_gate"; "cancel_active_login"; "logout_gateway";
    "logout_configured_account"; "invalidate_mcp_runtimes";
    "clear_account_configuration"; "invalidate_model_catalog";
    "clear_workspace_routing"; "refresh_guardian_policy";
    "maybe_refresh_plugin_caches" ]

(* A login whose account read then fails reports
   success=false with the read error, and no account update. *)
let login_completion_after_read ~success ~read_error =
  if success then
    match read_error with
    | Some message -> (false, Some message)
    | None -> (true, None)
  else (false, read_error)

(* ---------- rate limits / token usage / nudge mapping ---------- *)

let rate_limits_auth_errors =
  [ ( Invalid_request,
      "codex account authentication required to read rate limits" );
    ( Invalid_request,
      "chatgpt authentication required to read rate limits" ) ]

let rate_limits_thread_errors ~thread_id =
  [ (Invalid_request, "thread not found: " ^ thread_id) ]

(* Provider routing: a thread selects its provider; usage_url
   providers answer from provider usage, non-first-party
   providers without one are unavailable, and thread overrides
   never redirect ChatGPT credentials (latest config decides
   the account read). *)
let rate_limits_route ~has_thread ~thread_usage_url
    ~thread_first_party_auth ~latest_usage_url =
  if has_thread && thread_usage_url then `Provider_usage
  else if has_thread && not thread_first_party_auth then `Unavailable
  else if (not has_thread) && latest_usage_url then `Provider_usage
  else `Chatgpt_backend

(* Luna Reserve exposure only for ChatGPT auth, non-FedRAMP,
   when the client declares support. *)
let rate_limits_luna_route ~supports_luna_reserve ~is_chatgpt ~is_fedramp =
  supports_luna_reserve && is_chatgpt && not is_fedramp

let rate_limits_empty_error =
  ( Internal_error,
    "failed to fetch codex rate limits: no snapshots returned" )

let rate_limits_fetch_error message =
  (Internal_error, "failed to fetch codex rate limits: " ^ message)

(* By-limit-id keys default a missing limit_id to "codex"; the
   legacy snapshot is the "codex" bucket or the first one. *)
let rate_limits_bucket_key = function
  | Some id -> id
  | None -> "codex"

let rate_limits_legacy_index limit_ids =
  let rec go i = function
    | [] -> 0
    | Some "codex" :: _ -> i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 limit_ids

(* Detailed reset credits win; otherwise the usage summary is
   exposed with credits=null.  Exclude-details skips the
   detail lookup entirely (concurrent with the usage read). *)
let reset_credits_summary_choice ~detailed ~usage_summary =
  match detailed with
  | Some _ -> `Detailed
  | None -> (
      match usage_summary with
      | Some _ -> `Usage_count_only
      | None -> `Absent)

(* Identity-bound fields (upsell banner, ordinaryUsageAllowed)
   survive only when the response account+user still match the
   active non-FedRAMP auth; plain snapshots stay available. *)
let rate_limits_identity_matches ~is_fedramp ~response_account_id
    ~active_account_id ~response_user_id ~active_user_id =
  (not is_fedramp)
  && response_account_id <> None
  && response_account_id = active_account_id
  && response_user_id <> None
  && response_user_id = active_user_id

let token_usage_timeouts =
  [ ("thread", "thread usage fetch timed out");
    ("profile", "token usage profile fetch timed out") ]

let token_usage_profile_error message =
  (Internal_error, "failed to fetch token usage profile: " ^ message)

(* Workspace messages: gateway state first, else backend;
   feature disabled only on backend 404. *)
let workspace_messages_feature_disabled status = status = Some 404

let workspace_message_timestamp_error ~timestamp ~message =
  ( Internal_error,
    Printf.sprintf "failed to parse workspace message timestamp `%s`: %s"
      timestamp message )

let nudge_auth_errors =
  [ ( Invalid_request,
      "codex account authentication required to notify workspace owner" );
    ( Invalid_request,
      "chatgpt authentication required to notify workspace owner" ) ]

(* Nudge: success is sent, backend 429 is cooldown, anything
   else is an internal error. *)
let nudge_outcome = function
  | `Ok -> Ok "sent"
  | `Status 429 -> Ok "cooldown_active"
  | `Status _ -> Error `Internal
  | `Failure _ -> Error `Internal

let nudge_failure_error message =
  (Internal_error, "failed to notify workspace owner: " ^ message)
