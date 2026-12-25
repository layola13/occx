(* Completeness deepening round 51 (appserver line, dispatch
   round 50): executable decision core for the gateway OAuth,
   model-list requirements, analytics and workspace-routed web
   search census entries: gateway_oauth_tests.rs +
   message_processor_gateway_oauth_tests.rs (provider-change
   restart, credential exporter, account-change catalog reload,
   explicit catalog discovery, file credentials, logout
   reservation, device login refresh, token-exchange failure,
   passive read/cancel/retry, legacy vs explicit initialization,
   matching-provider notification, provider usage, login updating
   existing consumers, requirements before token refresh,
   provider-status aggregation, per-provider read retention),
   model_list_requirements_tests.rs (unchanged GCP requirements,
   changed selection/definition without restart, active-provider
   auth edit, local catalog reload on reconnect, reuse until
   account change, invalid startup fallback, selecting a provider
   without replacing the startup catalog, unconfigured provider),
   analytics.rs + critical_path_analytics_tests.rs (native
   content token counts without replay, usage-limit window,
   guardian turn/tool analytics, collaborator analytics, metrics
   exporter preferences, plugin measurement analytics local/
   remote/background, critical-path capture matrix) and
   web_search_routing.rs (workspace origin, redirect rejection
   with bounded error, residency/routing headers)
   (openai/codex 52baeae).  Pure decisions, gates, counts and
   wire shapes are transcribed; live OAuth issuers, credential
   stores, provider catalog endpoints, model turns, analytics
   backends, plugin execution and TLS search stay behind these
   decisions.  Overlap registered only: ococ has provider/auth
   handling but no app-server gatewayOAuth, model/list provider
   selection or analytics-event dispatch; no ococ code linked.
   Production deviations fixed this round: model/list ignored
   modelProvider (an unconfigured provider silently served the
   startup catalog; it now rejects -32600 with
   modelProviderNotConfigured data), and account/gatewayOAuth/
   login succeeded with a null prompt when no gateway OAuth is
   configured (it now rejects "The selected provider does not
   use gateway OAuth"). *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/gateway_oauth_tests.rs", 1069);
    ("app-server/src/message_processor_gateway_oauth_tests.rs", 395);
    ("app-server/tests/suite/v2/model_list_requirements_tests.rs", 616);
    ("app-server/tests/suite/v2/analytics.rs", 1338);
    ("app-server/tests/suite/v2/critical_path_analytics_tests.rs", 202);
    ("app-server/tests/suite/v2/web_search_routing.rs", 246);
  ]

(* ---------- gateway OAuth status ---------- *)

type gateway_status =
  | Started
  | Not_ready
  | Succeeded
  | Failed of string

let status_wire = function
  | Started -> "started"
  | Not_ready -> "notReady"
  | Succeeded -> "succeeded"
  | Failed _ -> "failed"

(* gateway_oauth_notifications::provider_status: keep the prompt
   visible while any sign-in is in progress, even if another
   session failed; otherwise the last failure in session order;
   if none failed, NotReady until every session has succeeded.
   The reduce arms make a later Failed replace an earlier one. *)
let provider_status statuses =
  match statuses with
  | [] -> None
  | first :: rest ->
      Some
        (List.fold_left
           (fun current next ->
             match (current, next) with
             | Started, _ | _, Started -> Started
             | _, Failed _ -> next
             | Failed _, _ -> current
             | Not_ready, _ | _, Not_ready -> Not_ready
             | Succeeded, Succeeded -> Succeeded)
           first rest)

(* Read shape by configuration kind: no gateway OAuth and a
   working credential exporter both report required=false with a
   null status (the exporter needs no OAuth session); a real
   gateway reports required=true even once signed in, with
   supportsDeviceAuth only when a device endpoint is configured.
   Read is passive: it never contacts the issuer. *)
type gateway_config_kind =
  | No_gateway
  | Credential_exporter
  | Gateway_oauth of { device_auth : bool }

let read_required = function
  | No_gateway | Credential_exporter -> false
  | Gateway_oauth _ -> true

let read_status config session_status =
  match config with
  | No_gateway | Credential_exporter -> None
  | Gateway_oauth _ -> Some session_status

let read_supports_device_auth = function
  | Gateway_oauth { device_auth } -> device_auth
  | No_gateway | Credential_exporter -> false

let read_contacts_issuer = false

(* Login gates, in order: a provider without gateway OAuth
   rejects before any issuer traffic; requires_openai_auth
   without a primary sign-in rejects likewise; a second login
   while one is in flight is already-in-progress; cancel belongs
   to the owning connection only, and disconnect cancels only
   the owner's login. *)
let no_gateway_login_error =
  "The selected provider does not use gateway OAuth"

let primary_account_required_error =
  "Sign in to your primary account before signing in to the gateway"

let login_already_in_progress_error =
  "Gateway sign-in is already in progress"

let login_belongs_to_another_connection_error =
  "Gateway sign-in belongs to another connection"

let login_canceled_error = "Gateway sign-in was canceled"

type login_gate =
  | Login_allowed
  | Login_rejected of string

let login_gate ~config ~requires_openai_auth ~primary_signed_in
    ~login_in_flight =
  match config with
  | No_gateway | Credential_exporter ->
      Login_rejected no_gateway_login_error
  | Gateway_oauth _ ->
      if requires_openai_auth && not primary_signed_in then
        Login_rejected primary_account_required_error
      else if login_in_flight then
        Login_rejected login_already_in_progress_error
      else Login_allowed

(* Cancel acknowledgment frees the reservation at once: an
   immediate retry starts a fresh prompt, both the original and
   the retried login then fail canceled, no issuer request was
   made, and the retained read state is Failed with the canceled
   message.  Logout likewise waits for an in-flight login to
   release its reservation and lands on NotReady. *)
let cancel_retry_immediate = true
let canceled_login_issuer_requests = 0
let status_after_cancel = Failed login_canceled_error
let logout_waits_for_login_reservation = true
let status_after_logout_during_login = Not_ready

(* File credentials: secrets/gateway_oauth.json under the codex
   home, mode 0600 on unix; a restart reuses the login
   (Succeeded) until account logout, after which the required
   NotReady state persists across another restart. *)
let file_credentials_relative_path = "secrets/gateway_oauth.json"
let file_credentials_mode = 0o600
let restart_reuses_file_login = true
let logout_clears_file_login = true

(* Device login: the prompt carries verification URL and user
   code, completion notifies account/gatewayOAuth/changed with
   the prompt login id and succeeded; a token already due for
   refresh is refreshed on the next login without another device
   grant (prompt null) and read reports supportsDeviceAuth. *)
let device_prompt_verification_url = "https://login.example/device"
let device_prompt_user_code = "ABCD-EFGH"
let device_grants_for_refresh_reuse = 1
let refresh_reuse_prompt_is_none = true

(* Token-exchange failure completes the login with one sanitized
   message everywhere (login error, changed notification with
   loginId/authUrl null, retained read error); issuer secrets in
   headers, descriptions or the authorization URL never leak. *)
let token_exchange_failure_message =
  "Gateway sign-in failed; check the gateway configuration and \
   credential store."

let failure_notification_login_id = None
let failure_notification_auth_url = None
let failure_leaks_issuer_secret = false

(* A selected-provider read notifies every provider sharing the
   grant: an alias differing only by redirect port gets no grant
   or status of its own, so alias and gateway both receive the
   NotReady change and no issuer request is made.  Checking a
   second provider retains the first provider's status without
   recreating it (no repeat change event on re-read). *)
let matching_providers_notified = [ "alias"; "gateway" ]
let alias_redirect_port_splits_grant = false
let reread_recreates_provider_status = false

(* Initialization selects legacy or explicit gateway login: an
   explicitGatewayOauth connection never auto-starts sign-in and
   the turn fails asking the user to sign in; a legacy connection
   with device auth fails with the device-login-required text;
   legacy browser auth fails with the generic authentication
   failure.  None of the four combinations contacts the issuer
   before the turn. *)
let explicit_login_required_message =
  "Gateway sign-in required. Choose Sign in or Reconnect, then \
   retry your request"

let device_login_required_message =
  "Gateway sign-in required. Start a new interactive session \
   with `codex` to sign in, then retry.\n\n\
   If you use `[model_providers.<id>.gateway_oauth]` and \
   sign-in doesn't start, try `codex --no-daemon`."

let legacy_gateway_auth_failure_message =
  "Gateway OAuth authentication failed; check the gateway \
   configuration and credential store."

let turn_failure_message ~explicit ~device_auth =
  if explicit then explicit_login_required_message
  else if device_auth then device_login_required_message
  else legacy_gateway_auth_failure_message

(* Login updates existing consumers: the auth-url notification
   goes only to the requesting connection, the login response
   prompt is null, read reports Succeeded with device support,
   and pre-existing request consumers (default or explicitly
   selected non-default provider alike) resolve the new token
   and send it in the configured delivery header. *)
let login_auth_url_only_to_requester = true
let login_response_prompt_is_none = true
let existing_consumers_see_new_token = true
let gateway_delivery_header = "x-gateway-authorization"

(* Provider usage rides the existing OAuth session: before
   sign-in rateLimits/read fails "Sign in to the gateway" with
   no authorize/token/usage request; after sign-in the usage
   snapshot is the sole limit (limitId/provider name), the raw
   response carries no usage field, and a thread-scoped read
   equals the unscoped one.  With requires_openai_auth the
   ChatGPT bearer plus account id ride Authorization/
   chatgpt-account-id and the gateway bearer moves to the
   delivery header; otherwise the gateway bearer is the
   Authorization header. *)
let usage_before_login_error_contains = "Sign in to the gateway"
let usage_before_login_requests = 0
let usage_raw_response_has_usage_field = false
let usage_thread_scoped_equals_unscoped = true

let usage_headers ~requires_openai_auth =
  if requires_openai_auth then
    [
      "authorization";
      "chatgpt-account-id";
      "x-gateway-authorization";
    ]
  else [ "authorization" ]

(* Spend-control snapshot arithmetic: remaining percent is the
   floored share of the limit not yet used (8.95 of 10.00 USD
   leaves 10), resets_at is the period end. *)
let spend_remaining_percent ~limit ~used =
  if limit <= 0.0 then 0
  else int_of_float ((limit -. used) /. limit *. 100.0)

(* ---------- gateway model/list gates ---------- *)

(* Changing the gateway provider definition (or switching to the
   default provider) after startup makes model/list demand a
   restart, verbatim, with no error data. *)
let provider_changed_restart_error =
  ( -32600,
    "Model provider settings changed. Restart Codex to apply \
     them, then retry fetching the model list" )

(* Requirements are checked before any token refresh: a required
   provider conflicting with the gateway selection rejects with
   the policy-conflict data and zero issuer requests. *)
let policy_conflict_data ~model_provider ~required_model_provider =
  [
    ("type", "modelProviderPolicyConflict");
    ("modelProvider", model_provider);
    ("requiredModelProvider", required_model_provider);
  ]

let requirements_checked_before_token_refresh = true

(* A working credential exporter allows model/list with no OAuth
   session, but a local list still requires credentials: an
   empty export fails, a printed token is cached so the next
   preflight succeeds even if the file is emptied again, and no
   authorize/token endpoint is ever hit.  Without an API key an
   explicit catalog URL is discovered by default after login. *)
let exporter_empty_token_error_contains =
  "Gateway credential export must print one access token"

let exporter_token_cached_for_next_preflight = true
let exporter_hits_oauth_endpoints = false
let explicit_catalog_discovered_by_default = true

(* An account change reloads the catalog before validating a
   retained OAuth gateway: after login under requirements
   pinning openai, model/list serves the default catalog and the
   gateway sees no requests. *)
let account_change_leaves_oauth_gateway = true
let account_change_gateway_requests = 0

(* ---------- model/list requirements ---------- *)

(* Unchanged managed GCP requirements are accepted and repeat
   lists are identical. *)
let unchanged_gcp_requirements_accepted = true

(* Changed managed selection or definition refreshes the catalog
   in the same server after sign-in; a modelProvider selector
   cannot override a required selection (even before its catalog
   is cached) and sends nothing to the other provider; invalid
   requirements block even a warm catalog with a configuration
   load failure and no provider traffic; removing the
   requirement restores the user-configured provider. *)
let selector_overrides_required_selection = false
let invalid_requirements_error_code = -32600
let invalid_requirements_error_contains =
  "failed to load configuration"

let invalid_requirements_provider_requests = 0
let removing_requirement_restores_user_provider = true

(* Active-provider auth edits apply only through a saved
   modelProvider/config/write for that provider: an unrelated
   save or a rejected edit does not pick up a manual config
   change, the saved env key switches the catalog, and naming
   the provider after the default moves elsewhere retains it. *)
type catalog_refresh_trigger =
  | Unrelated_config_save
  | Rejected_config_edit
  | Saved_active_provider_edit
  | Account_login
  | Account_logout
  | Reconnect
  | Manual_file_change

let catalog_refreshes = function
  | Saved_active_provider_edit | Account_login | Account_logout
  | Reconnect ->
      true
  | Unrelated_config_save | Rejected_config_edit
  | Manual_file_change ->
      false

(* Warm lists reuse their configuration (a corrupted or changed
   catalog file is ignored, named and unnamed alike) until a
   completed login or logout reloads once; a fresh connection
   reloads the local catalog.  Malformed user config keeps its
   non-strict startup fallback across account transitions. *)
let warm_list_reuses_catalog = true
let invalid_startup_fallback_preserved = true

(* Selecting an approved provider serves its catalog without
   replacing the startup catalog or the on-disk cache; saving it
   as default switches unnamed lists, a dotted missing id is
   readonly-rejected, switching back restores the startup list,
   and the named catalog stays usable after policy revokes the
   saved default. *)
let selection_replaces_startup_catalog = false
let selection_rewrites_disk_cache = false
let missing_dotted_default_error_code = "configRequirementReadonly"
let revoked_default_named_catalog_usable = true

(* An unconfigured provider is rejected in both places:
   modelProvider/default/set with configValidationError data,
   model/list with -32600 and modelProviderNotConfigured data
   naming the provider. *)
let unconfigured_default_error_code = "configValidationError"

let unconfigured_model_list_error provider =
  ( -32600,
    Printf.sprintf
      "This chat uses model provider \xe2\x80\x9c%s\xe2\x80\x9d, \
       which is no longer configured. Restore this provider\xe2\
       \x80\x99s configuration to continue."
      provider,
    [ ("type", "modelProviderNotConfigured");
      ("modelProvider", provider) ] )

(* ---------- analytics ---------- *)

(* Native content token counts follow completed messages in
   both collaboration modes: partial_answer 0, final_answer 23;
   the next request replays the assistant texts without the
   internal count metadata, in exactly two requests. *)
let native_content_token_counts =
  [ ("partial", "partial_answer", 0); ("final", "final_answer", 23) ]

let replay_strips_content_token_count = true
let native_counts_request_count = 2

(* A usage-limit 429 reaches the turn event verbatim. *)
let usage_limit_turn_event =
  [
    ("status", "failed");
    ("turn_error", "usageLimitExceeded");
    ("codex_error_kind", "usage_limit_reached");
    ("usage_limit_window_minutes", "300");
  ]

(* Guardian review turns and tools reach analytics without
   private content: the denied parent command carries model and
   effort, every guardian child event carries the guardian
   thread/session/parent/source identity, the three review turns
   are completed/failed-other/interrupted with tool and web
   search counts, guardian_v2_enabled is false, and the single
   web-search tool event duration is completed minus started. *)
let analytics_leaks_private_content = false
let guardian_child_thread_source = "guardian_review"
let guardian_v2_enabled_in_analytics = false

let guardian_turn_events =
  [
    ("completed", None, 1, 1);
    ("failed", Some "other", 0, 0);
    ("interrupted", None, 0, 0);
  ]

let guardian_web_search_event_count = 1

(* Collaborator analytics: all ten multi-agent calls emit an
   event (sender, receivers, count, turn, originating response,
   duration equal to execution duration, no private payload);
   the first five complete, the rest fail as tool_error;
   receivers are the child for spawn/send/followup/interrupt,
   the parent for root-targeted followup/interrupt, and empty
   otherwise; only the four successful activities stay as
   public items and no CollabAgentToolCall item remains; the
   turn counts total=subagent=10, dynamic=0. *)
let collaborator_tools =
  [
    "spawn_agent";
    "send_message";
    "followup_task";
    "interrupt_agent";
    "list_agents";
    "send_message";
    "followup_task";
    "interrupt_agent";
    "list_agents";
    "send_message";
  ]

type receiver_kind = Child_receiver | Parent_receiver | No_receiver

let collaborator_receiver index =
  if index <= 3 then Child_receiver
  else if index = 6 || index = 7 then Parent_receiver
  else No_receiver

let collaborator_status index =
  if index < 5 then ("completed", None)
  else ("failed", Some "tool_error")

let collaborator_activity_ids =
  [ "call-0"; "call-1"; "call-2"; "call-3" ]

let collaborator_turn_counts = (10, 10, 0)

(* Metrics exporters respect analytics preferences: none never
   exports; the built-in statsig exporter needs consent (the
   explicit preference, else the default) and is disabled in
   debug builds; gateway and OTLP exporters always export. *)
type metrics_exporter =
  | Exporter_none
  | Exporter_statsig
  | Exporter_gateway
  | Exporter_otlp_http
  | Exporter_otlp_grpc

let metrics_enabled exporter ~analytics_enabled
    ~default_analytics_enabled ~debug_build =
  match exporter with
  | Exporter_none -> false
  | Exporter_statsig ->
      (not debug_build)
      && Option.value analytics_enabled
           ~default:default_analytics_enabled
  | Exporter_gateway | Exporter_otlp_http | Exporter_otlp_grpc ->
      true

(* Plugin measurement analytics, local/remote and foreground/
   background alike: exactly two measurement events sharing one
   nonempty execution id, the invoking model/effort/originator
   even when a background script finishes after the turn (and
   after the model switches back), and a fixed twelve-field
   event shape.  The command event carries the invoking model,
   high effort, plugin id, relative script path, exit code 0
   and the platform sandbox backend. *)
let measurement_events =
  [
    ("files_scanned", 17.0, None);
    ("findings", 3.0, Some "high");
  ]

let measurement_operation = "scan"
let measurement_shared_execution_id = true
let background_measurements_after_turn_completion = true

let measurement_event_fields =
  [
    "dimensions";
    "execution_id";
    "item_id";
    "measurement_name";
    "model_slug";
    "number_value";
    "operation";
    "originator";
    "plugin_id";
    "reasoning_effort";
    "thread_id";
    "turn_id";
  ]

let measurement_model_slug = "invoking-model"
let measurement_reasoning_effort = "high"
let measurement_originator = "codex_work_desktop"
let command_event_script_path = "scripts/run.sh"
let command_event_exit_code = 0

let sandbox_backend ~macos =
  if macos then "seatbelt" else "seccomp"

(* Critical-path capture reaches the turn event on terminal
   turns: only an explicitly enabled capture reports complete
   (auto-review overhead 0, inference covering sampling plus
   compaction within 1ms, total equal to duration_ms, category
   sum within 6ms of the total, user-wait/tools/auto-review/
   unknown all 0); default and disabled report disabled with
   every critical-path field null.  Completion and interrupt
   both emit, with their own turn status. *)
type critical_path_capture = Capture_default | Capture_enabled
  | Capture_disabled

let critical_path_status = function
  | Capture_enabled -> "complete"
  | Capture_default | Capture_disabled -> "disabled"

let critical_path_fields =
  [
    "critical_path_duration_ms";
    "critical_path_sampling_ms";
    "critical_path_compaction_ms";
    "critical_path_auto_review_ms";
    "critical_path_user_wait_ms";
    "critical_path_tools_ms";
    "critical_path_auto_review_overhead_ms";
    "critical_path_unknown_ms";
    "critical_path_inference_ms";
  ]

let critical_path_zero_categories =
  [
    "critical_path_user_wait_ms";
    "critical_path_tools_ms";
    "critical_path_auto_review_ms";
    "critical_path_unknown_ms";
  ]

let critical_path_inference_tolerance_ms = 1
let critical_path_category_tolerance_ms = 6

(* ---------- workspace-routed web search ---------- *)

(* Standalone search uses the discovered workspace origin and
   cannot follow redirects: accounts/check runs once on the
   bootstrap origin, the search POST goes to the routed origin
   only, a 307 is rejected (never followed) with an error
   bounded to 1024 bytes that still names the status and the
   diagnostic, the thread memory mode becomes polluted, and the
   started/completed items share the call id.  Headers carry
   the ChatGPT bearer, the selected account, residency us, and
   the routing override only when one is set. *)
let search_path = "/backend-api/codex/alpha/search"
let accounts_check_calls = 1
let bootstrap_search_calls = 0
let routed_search_calls = 1
let redirect_followed = false
let search_error_max_bytes = 1024
let redirect_error_contains = "http 307 Temporary Redirect"
let memory_mode_after_redirect_error = "polluted"
let search_residency_header = "us"

let routing_override_header = function
  | Some override -> Some override
  | None -> None

let bounded_search_error error =
  if String.length error <= search_error_max_bytes then error
  else String.sub error 0 search_error_max_bytes
