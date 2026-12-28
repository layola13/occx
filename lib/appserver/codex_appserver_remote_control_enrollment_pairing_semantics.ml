(* Remote-control enrollment / pairing / refresh / client-management
   decision core (completeness deepening round 41; appserver round40
   dispatch).

   Semantic 1:1 transcription of the decision core behind blocked
   census entries in app-server-transport remote_control tests.rs,
   tests/pairing_tests.rs, websocket_refresh_tests.rs,
   tests/clients_tests.rs and auth.rs.  Live websocket/HTTP, sqlite
   enrollment rows, auth endpoints and real timers stay behind these
   decisions (host effects and clock readings are injected inputs);
   nothing here claims a socket, login or reconnect ran.  The two
   entries whose core assertion is concurrent handshake timing
   (pairing during / recovering against a pending handshake overload)
   stay blocked.  ococ overlap (JSON framing) registered only, no
   ococ code linked. *)

let transcribed_modules =
  [
    "app-server-transport/src/transport/remote_control/tests.rs";
    "app-server-transport/src/transport/remote_control/tests/pairing_tests.rs";
    "app-server-transport/src/transport/remote_control/websocket_refresh_tests.rs";
    "app-server-transport/src/transport/remote_control/tests/clients_tests.rs";
    "app-server-transport/src/transport/remote_control/auth.rs";
    "app-server-transport/src/transport/remote_control/mod.rs";
    "app-server-transport/src/transport/remote_control/controller.rs";
    "app-server-transport/src/transport/remote_control/desired_state.rs";
    "app-server-transport/src/transport/remote_control/persistence.rs";
    "app-server-transport/src/transport/remote_control/enroll.rs";
    "app-server-transport/src/transport/remote_control/server_api.rs";
    "app-server-transport/src/transport/remote_control/clients.rs";
  ]

(* ---- constants (upstream verbatim) ---- *)

let pairing_timeout_secs = 30
let client_management_timeout_secs = 30
let enroll_timeout_secs = 30
let response_body_max_bytes = 4096
let server_token_refresh_skew_secs = 5 * 60
let refresh_backoff_min_secs = 24
let refresh_backoff_max_secs = 36
let retry_after_jitter_max_millis = 30_000
let clients_list_limit_min = 1
let clients_list_limit_max = 100
let disabled_env_var = "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"
let unavailable_message =
  "remote control cannot be enabled because sqlite state db is unavailable"

let disabled_by_requirements_message =
  "remote control is disabled by managed requirements"

let authentication_changed_message = "remote control authentication changed"
let shutting_down_message = "remote control is shutting down"
let disabled_during_enrollment_message =
  "remote control disabled during enrollment"

let account_changed_during_enrollment_message =
  "remote control account changed during enrollment"

let pairing_disabled_message =
  "remote control pairing requires remote control to be enabled"

let pairing_unavailable_message =
  "remote control pairing is unavailable until enrollment completes"

(* ---- desired state (desired_state.rs) ---- *)

type desired_state =
  | Unknown
  | Disabled
  | Enabled of bool option (* persistence preference *)

let desired_is_enabled = function Enabled _ -> true | _ -> false

(* Persisted 1 is Enabled{Some true}; 0, NULL or no row are Disabled.
   The preference is scoped to (target, account, client name), so it
   never follows auth to an account without its own preference. *)
let desired_of_persisted ~remote_control_enabled =
  if remote_control_enabled = Some true then Enabled (Some true)
  else Disabled

type startup_mode = Resolve_persisted | Disabled_ephemeral | Enabled_ephemeral

type startup_decision =
  | Startup_desired of desired_state
  | Startup_invalid_url (* only Enabled_ephemeral validates the URL *)

(* Disabled-by-requirements or a missing state db force Disabled and
   skip URL validation; a disabled start allows an invalid URL and
   missing auth.  Enabled_ephemeral normalizes (validates) the URL. *)
let startup_decision ~policy_disabled ~has_state_db ~mode ~url_valid =
  if policy_disabled || not has_state_db then Startup_desired Disabled
  else
    match mode with
    | Resolve_persisted -> Startup_desired Unknown
    | Disabled_ephemeral -> Startup_desired Disabled
    | Enabled_ephemeral ->
        if url_valid then Startup_desired (Enabled None)
        else Startup_invalid_url

(* resolve_persisted_preference: requirements denial reads false;
   a non-Unknown state is already resolved and wins; otherwise the
   persisted row decides, and a concurrent transition that landed
   first is kept (send_if_modified only from Unknown). *)
type resolve_decision =
  | Resolve_false_by_requirements
  | Resolve_current of bool
  | Resolve_from_persisted
  | Resolve_unavailable_no_state_db

let resolve_decision ~policy_disabled ~current ~has_state_db =
  if policy_disabled then Resolve_false_by_requirements
  else
    match current with
    | Unknown ->
        if has_state_db then Resolve_from_persisted
        else Resolve_unavailable_no_state_db
    | state -> Resolve_current (desired_is_enabled state)

let resolve_apply ~current ~persisted =
  match current with Unknown -> persisted | state -> state

(* Session replacement (controller.rs): an authenticated previous
   session retires to Disabled for the new owner; a signed-out
   previous session carries its desired state over so a startup or
   explicit enable can wait for first login.  No previous session
   uses the startup state. *)
let replacement_desired ~previous_authenticated ~previous_desired ~startup =
  match previous_authenticated with
  | None -> startup
  | Some true -> Disabled
  | Some false -> previous_desired

(* enable_with_preference: requirements first, then state-db
   availability, then auth-owner currency.  A runtime-only enable
   (None) over a durable Enabled{Some true} keeps Some true so new
   rows still persist 1. *)
type enable_decision =
  | Enable_disabled_by_requirements
  | Enable_unavailable
  | Enable_authentication_changed
  | Enable_ok of desired_state * bool (* next state, changed *)

let enable_decision ~policy_disabled ~has_state_db ~auth_current ~current
    ~persistence_preference =
  if policy_disabled then Enable_disabled_by_requirements
  else if not has_state_db then Enable_unavailable
  else if not auth_current then Enable_authentication_changed
  else
    let preference =
      match (persistence_preference, current) with
      | None, Enabled (Some true) -> Some true
      | preference, _ -> preference
    in
    let next = Enabled preference in
    Enable_ok (next, next <> current)

(* After enable, an already Connected/Connecting status is returned
   as-is; anything else publishes Connecting. *)
type connection_status = Connected | Connecting | Disabled_status | Errored

let enable_status_publish = function
  | Connected | Connecting -> None
  | Disabled_status | Errored -> Some Connecting

(* publish_status: Disabled clears environment_id, other statuses
   keep it; an unchanged notification is not republished. *)
let status_environment_id ~status ~environment_id =
  match status with Disabled_status -> None | _ -> environment_id

let initial_session_status desired =
  if desired_is_enabled desired then Connecting else Disabled_status

(* disable keeps the current enrollment (only the desired state and
   status flip); durable disable writes preference 0 inside the
   persistence commit before the Disabled transition is visible. *)
let disable_keeps_enrollment = true
let disable_publishes = Disabled_status

(* ---- persistence commit admission (persistence.rs) ---- *)

type commit_decision =
  | Commit_admitted (* keeps its permit even if the caller cancels *)
  | Commit_shutting_down (* Interrupted, shutting_down_message *)
  | Commit_auth_changed

(* Register before checking admission: shutdown either observes the
   token or rejects.  Auth currency is re-checked under the permit. *)
let commit_decision ~tasks_closed ~auth_current =
  if tasks_closed then Commit_shutting_down
  else if not auth_current then Commit_auth_changed
  else Commit_admitted

(* save_enrollment reads the desired state under the commit: only
   Enabled carries a preference; Disabled/Unknown reject with
   Interrupted "remote control disabled during enrollment", so a
   committed disable cannot be undone by a later enrollment save. *)
let save_enrollment_preference = function
  | Enabled preference -> Ok preference
  | Disabled | Unknown -> Error disabled_during_enrollment_message

(* set_preference: update the row; only when no row was updated and a
   fallback enrollment exists is the enrollment upserted with
   Some enabled.  Disabling publishes Disabled inside the commit. *)
type set_preference_decision =
  | Preference_row_updated
  | Preference_upsert_fallback
  | Preference_no_row_no_fallback

let set_preference_decision ~updated_rows ~has_fallback =
  if updated_rows > 0 then Preference_row_updated
  else if has_fallback then Preference_upsert_fallback
  else Preference_no_row_no_fallback

let set_preference_publishes_disabled ~enabled = not enabled

(* ---- enrollment selection (mod.rs load_or_enroll_server) ---- *)

type enrollment = {
  account_id : string;
  server_id : string;
  environment_id : string;
  server_name : string;
  has_token : bool;
  expires_at : int option;
  next_refresh_at : int option;
}

type selection = Reuse_or_create | Replace_existing

type load_decision =
  | Reuse_in_memory of enrollment
  | Reuse_persisted of enrollment (* server_name overwritten *)
  | Enroll_new
  | Load_unavailable_no_state_db

let load_decision ~selection ~current ~persisted ~account_id ~server_name
    ~has_state_db =
  match selection with
  | Replace_existing -> Enroll_new
  | Reuse_or_create -> (
      match current with
      | Some e when e.account_id = account_id -> Reuse_in_memory e
      | _ ->
          if not has_state_db then Load_unavailable_no_state_db
          else
            match persisted with
            | Some e -> Reuse_persisted { e with server_name }
            | None -> Enroll_new)

(* Only the network enrollment is shutdown-cancellable: a durable
   enable reusing an in-memory or persisted enrollment completes
   after shutdown without network I/O; without a cached enrollment
   it is cancelled (Interrupted, shutting_down_message) and no
   enrollment is published. *)
type durable_enable_decision =
  | Durable_enable_cached
  | Durable_enable_enroll
  | Durable_enable_cancelled_by_shutdown

let durable_enable_decision ~load ~shutdown =
  match load with
  | Reuse_in_memory _ | Reuse_persisted _ -> Durable_enable_cached
  | Enroll_new ->
      if shutdown then Durable_enable_cancelled_by_shutdown
      else Durable_enable_enroll
  | Load_unavailable_no_state_db -> Durable_enable_cancelled_by_shutdown

(* A newly created enrollment is saved before publishing; a reused
   one is published without a save.  Enable re-checks the account
   after enrollment and before writing the preference. *)
let pairing_save_before_publish ~created = created

let enable_account_recheck ~enrolled_account_id ~current_account_id =
  if enrolled_account_id = current_account_id then Ok ()
  else Error account_changed_during_enrollment_message

(* same enrollment identity: account + server + environment; a
   refresh rotates only the bearer.  Replacing the current
   enrollment fails when the selected record moved on, which is
   what keeps a rotated token from being cleared by a stale
   websocket auth failure. *)
let same_enrollment a b =
  a.account_id = b.account_id && a.server_id = b.server_id
  && a.environment_id = b.environment_id

let replace_current ~current ~next =
  match current with
  | Some e when same_enrollment e next -> Some next
  | _ -> None

let clear_server_token e = { e with has_token = false; expires_at = None }

(* ---- server-token refresh requirement (enroll.rs) ---- *)

type refresh_requirement = Required | Proactive | Not_needed

let refresh_requirement ~now e =
  match (e.has_token, e.expires_at) with
  | false, _ | _, None -> Required
  | true, Some expires_at ->
      if expires_at <= now then Required
      else if
        expires_at > now + server_token_refresh_skew_secs
        || (match e.next_refresh_at with
            | Some next -> next > now
            | None -> false)
      then Not_needed
      else Proactive

let should_refresh ~now e = refresh_requirement ~now e <> Not_needed

(* Pairing/status refuse locally while a refresh is Required or the
   token is missing (pairing_unavailable_message). *)
let pairing_token_gate ~now e =
  if refresh_requirement ~now e = Required || not e.has_token then
    Error pairing_unavailable_message
  else Ok ()

(* ---- refresh outcome (server_api.rs) ---- *)

type refresh_error = {
  status : int option;
  timed_out : bool;
  retry_at : int option;
}

let refresh_error_is_transient err =
  err.timed_out
  || (match err.status with
      | None -> true
      | Some status -> status = 429 || status >= 500)

type refresh_outcome =
  | Refresh_not_needed
  | Refresh_deferred of int (* WouldBlock until next_refresh_at *)
  | Refresh_ok (* token rotated, next_refresh_at cleared *)
  | Refresh_proactive_fallback of int
      (* transient failure, still-valid token: continue, defer to int *)
  | Refresh_failed of int option
      (* error surfaces; int option is the published next_refresh_at *)

(* Before any request: Not_needed returns Ok; Required with a future
   next_refresh_at defers without touching the network. *)
let refresh_precheck ~now e =
  match refresh_requirement ~now e with
  | Not_needed -> Some Refresh_not_needed
  | Required -> (
      match e.next_refresh_at with
      | Some next when next > now -> Some (Refresh_deferred next)
      | _ -> None)
  | Proactive -> None

(* Deferral: an explicit future retry-at wins; otherwise a 24..=36s
   backoff (injected sample, clamped to the upstream range). *)
let refresh_deferral ~now ~retry_at ~backoff_sample_secs =
  match retry_at with
  | Some at when at > now -> at
  | _ ->
      let delay =
        max refresh_backoff_min_secs
          (min refresh_backoff_max_secs backoff_sample_secs)
      in
      now + delay

(* Transient failure: next_refresh_at is always published.  The
   error surfaces when the refresh was Required (expired token:
   reconnect throttles without a websocket) or an explicit future
   server deadline exists (rate limit beats valid-token fallback);
   otherwise a proactive failure continues with the valid token. *)
let refresh_failure_outcome ~now e err ~backoff_sample_secs =
  if not (refresh_error_is_transient err) then Refresh_failed None
  else
    let next =
      refresh_deferral ~now ~retry_at:err.retry_at ~backoff_sample_secs
    in
    let required = refresh_requirement ~now e = Required in
    let explicit_deadline =
      match err.retry_at with Some at -> at > now | None -> false
    in
    if required || explicit_deadline then Refresh_failed (Some next)
    else Refresh_proactive_fallback next

(* A refreshed enrollment must keep server/environment identity. *)
let refresh_identity_check ~expected_server_id ~expected_environment_id
    ~got_server_id ~got_environment_id =
  if
    expected_server_id = got_server_id
    && expected_environment_id = got_environment_id
  then Ok ()
  else
    Error
      (Printf.sprintf
         "remote control server refresh returned mismatched enrollment: \
          expected server_id=%s, environment_id=%s; got server_id=%s, \
          environment_id=%s"
         expected_server_id expected_environment_id got_server_id
         got_environment_id)

let pairing_identity_check ~expected_server_id ~expected_environment_id
    ~got_server_id ~got_environment_id =
  if
    expected_server_id = got_server_id
    && expected_environment_id = got_environment_id
  then Ok ()
  else
    Error
      (Printf.sprintf
         "remote control pairing returned mismatched enrollment: expected \
          server_id=%s, environment_id=%s; got server_id=%s, \
          environment_id=%s"
         expected_server_id expected_environment_id got_server_id
         got_environment_id)

(* ---- shared retry deadline (mod.rs enrollment state) ---- *)

(* One deadline is shared by pairing, pairing-status and websocket
   refresh: checked before queueing and again after acquiring the
   enrollment lock; recording keeps the maximum and survives
   enrollment replacement and enable transitions.  Only transient
   errors publish a deadline. *)
let retry_deadline_blocks ~now ~retry_at =
  match retry_at with Some at -> at > now | None -> false

let record_retry_deadline ~current ~incoming ~is_transient =
  if not is_transient then current
  else
    match (current, incoming) with
    | Some a, Some b -> Some (max a b)
    | None, incoming -> incoming
    | current, None -> current

let retry_deferred_message retry_at =
  Printf.sprintf "remote control retry deferred until %d" retry_at

(* ---- websocket connect sequence (tests.rs http mode) ---- *)

type connect_step =
  | Wait_for_auth (* missing auth: start succeeds, no connect *)
  | Wait_for_account_id (* auth without account id: no enroll yet *)
  | Wait_for_client_name (* stdio mode before client name arrives *)
  | Enroll_before_connect
  | Refresh_before_connect
  | Connect_with_enrollment
  | Reenroll_after_missing_server (* explicit 404 detail *)
  | Preserve_after_generic_404
  | Preserve_stale_after_failed_reenroll (* + retry deadline *)
  | Refresh_after_unauthorized
  | Reconnect_after_disconnect

(* HTTP mode enrolls (or refreshes a persisted enrollment whose
   token needs it) before connecting; stdio mode additionally waits
   for the client name that keys the persisted row. *)
let connect_step ~has_auth ~has_account_id ~requires_client_name
    ~has_client_name ~has_enrollment ~needs_refresh =
  if not has_auth then Wait_for_auth
  else if not has_account_id then Wait_for_account_id
  else if requires_client_name && not has_client_name then
    Wait_for_client_name
  else if not has_enrollment then Enroll_before_connect
  else if needs_refresh then Refresh_before_connect
  else Connect_with_enrollment

(* A refresh reporting the enrollment stale (NotFound) re-enrolls;
   if that re-enrollment fails the stale enrollment is preserved
   and a retry deadline is set.  An explicit missing-server 404 on
   connect re-enrolls; a generic 404 preserves the enrollment. *)
let connect_failure_step ~explicit_missing_server ~generic_404
    ~refresh_not_found ~reenroll_failed ~unauthorized ~disconnected =
  if disconnected then Reconnect_after_disconnect
  else if unauthorized then Refresh_after_unauthorized
  else if explicit_missing_server then
    if reenroll_failed then Preserve_stale_after_failed_reenroll
    else Reenroll_after_missing_server
  else if refresh_not_found then
    if reenroll_failed then Preserve_stale_after_failed_reenroll
    else Reenroll_after_missing_server
  else if generic_404 then Preserve_after_generic_404
  else Connect_with_enrollment

(* Enable/disable handle: disable closes the websocket and stops
   reconnects; enable restarts connections.  Virtual clients route
   by (client, stream); a backend ack clears the retained outgoing
   buffer up to the acked cursor (see websocket_retry round). *)
type handle_transition = Stop_connections | Restart_connections | No_change

let handle_transition ~was_enabled ~now_enabled =
  match (was_enabled, now_enabled) with
  | true, false -> Stop_connections
  | false, true -> Restart_connections
  | _ -> No_change

let route_virtual_client ~known_clients ~client_id =
  List.mem client_id known_clients

(* ---- pairing flow (mod.rs start_pairing / pairing_status) ---- *)

type pairing_gate =
  | Pairing_allowed
  | Pairing_disabled_by_requirements
  | Pairing_not_enabled
  | Pairing_auth_unavailable

let pairing_gate ~policy_disabled ~desired ~auth_loaded =
  if policy_disabled then Pairing_disabled_by_requirements
  else if not (desired_is_enabled desired) then Pairing_not_enabled
  else if not auth_loaded then Pairing_auth_unavailable
  else Pairing_allowed

(* Pairing runs off the shared current enrollment, so it can start
   before the websocket connects; a missing or other-account
   enrollment is unavailable for status, while start load-or-enrolls. *)
let pairing_status_enrollment ~current ~account_id =
  match current with
  | Some e when e.account_id = account_id -> Ok e
  | _ -> Error pairing_unavailable_message

type pairing_attempt =
  | Pairing_succeeded
  | Pairing_retry_after_refresh (* auth error: clear, refresh, retry once *)
  | Pairing_replace_and_retry (* NotFound: replace enrollment, retry once *)
  | Pairing_replace_then_unavailable
      (* second NotFound: replace for next time, report unavailable *)
  | Pairing_clear_then_unavailable
      (* second auth error: clear token, report unavailable *)
  | Pairing_record_retry_after (* overload: publish deadline, surface error *)
  | Pairing_surface_error

(* First attempt only: auth errors and NotFound each get exactly one
   recovery retry; overloads record the shared deadline. *)
let pairing_first_attempt ~auth_error ~not_found ~retry_at_present =
  if auth_error then Pairing_retry_after_refresh
  else if not_found then Pairing_replace_and_retry
  else if retry_at_present then Pairing_record_retry_after
  else Pairing_surface_error

let pairing_second_attempt ~auth_error ~not_found ~retry_at_present =
  if retry_at_present then Pairing_record_retry_after
  else if not_found then Pairing_replace_then_unavailable
  else if auth_error then Pairing_clear_then_unavailable
  else Pairing_surface_error

(* A refresh-before-pairing NotFound replaces the enrollment and
   retries pairing; for pairing-status it replaces and reports
   unavailable (the code was issued against the old server). *)
type pre_refresh_not_found = Replace_and_continue | Replace_then_unavailable

let pre_refresh_not_found ~is_status =
  if is_status then Replace_then_unavailable else Replace_and_continue

(* Auth recovery before a pairing refresh: recovery must land on the
   enrollment's account; a different account (or a failed reload)
   clears the server token and reports unavailable, and the cleared
   enrollment is published.  A still-failing auth error after
   recovery also clears the token. *)
type pairing_refresh_recovery =
  | Recovery_retry_refresh
  | Recovery_clear_token_unavailable
  | Recovery_clear_token_surface_error

let pairing_refresh_recovery ~recovered ~recovered_account_id
    ~enrollment_account_id =
  if not recovered then Recovery_clear_token_surface_error
  else if recovered_account_id = Some enrollment_account_id then
    Recovery_retry_refresh
  else Recovery_clear_token_unavailable

(* Final pairing gates, after the backend answer: an account change
   or a disable during the request discards the response. *)
let pairing_response_accepted ~request_account_id ~current_account_id ~desired
    =
  request_account_id = current_account_id && desired_is_enabled desired

(* Pairing status code selection (exactly one of the two). *)
let pairing_status_code ~pairing_code ~manual_pairing_code =
  match (pairing_code, manual_pairing_code) with
  | Some code, None -> Ok (`Pairing_code code)
  | None, Some code -> Ok (`Manual_pairing_code code)
  | Some _, Some _ ->
      Error
        "remote control pairing status accepts either pairingCode or \
         manualPairingCode, not both"
  | None, None ->
      Error
        "remote control pairing status requires pairingCode or \
         manualPairingCode"

(* Error kinds by status: pairing 401/403 PermissionDenied, 404
   NotFound; status additionally maps 410 to InvalidInput; 429/503
   carry the retry deadline as a transient server-request error. *)
type error_kind =
  | Permission_denied
  | Not_found
  | Invalid_input
  | Would_block
  | Other_kind

let pairing_error_kind ~is_status status =
  match status with
  | 401 | 403 -> Permission_denied
  | 404 -> if is_status then Invalid_input else Not_found
  | 410 when is_status -> Invalid_input
  | _ -> Other_kind

let pairing_error_carries_retry status = status = 429 || status = 503

let is_auth_error ~kind ~policy_denied =
  kind = Permission_denied && not policy_denied

(* Response error context formats (enroll.rs / clients.rs). *)
let pairing_backend_error ~is_status ~url ~status_text ~request_ids ~body =
  Printf.sprintf "remote control pairing%s failed at `%s`: HTTP %s, request \
                  IDs: %s, body: %s"
    (if is_status then " status" else "")
    url status_text request_ids body

let pairing_decode_error ~is_status ~url ~status_text ~request_ids ~body
    ~decode_error =
  Printf.sprintf
    "failed to parse remote control pairing%s response from `%s`: HTTP %s, \
     request IDs: %s, body: %s, decode error: %s"
    (if is_status then " status" else "")
    url status_text request_ids body decode_error

let pairing_expiry_error ~url ~status_text ~request_ids ~body ~parse_error =
  Printf.sprintf
    "failed to parse remote control pairing response from `%s`: HTTP %s, \
     request IDs: %s, body: %s, expires_at parse error: %s"
    url status_text request_ids body parse_error

let body_preview body =
  if String.length body <= response_body_max_bytes then body
  else String.sub body 0 response_body_max_bytes

(* ---- client management (clients.rs) ---- *)

let clients_list_validation ~environment_id ~limit =
  if environment_id = "" then
    Error "remote control client list requires environmentId"
  else
    match limit with
    | Some n when n < clients_list_limit_min || n > clients_list_limit_max ->
        Error "remote control client list limit must be between 1 and 100"
    | _ -> Ok ()

let clients_revoke_validation ~environment_id ~client_id =
  if environment_id = "" then
    Error "remote control client revoke requires environmentId"
  else if client_id = "" then
    Error "remote control client revoke requires clientId"
  else Ok ()

(* Query pairs in cursor, limit, order sequence; order wire asc/desc. *)
let clients_list_query ~cursor ~limit ~order =
  (match cursor with Some c -> [ ("cursor", c) ] | None -> [])
  @ (match limit with Some n -> [ ("limit", string_of_int n) ] | None -> [])
  @ (match order with
     | Some `Asc -> [ ("order", "asc") ]
     | Some `Desc -> [ ("order", "desc") ]
     | None -> [])

(* A 401 recovers auth once and retries; any other status (or a
   failed recovery) returns the first response. *)
let clients_retry_after_unauthorized ~status ~recovered =
  status = 401 && recovered

let clients_success_error_kind status =
  match status with
  | 400 -> Invalid_input
  | 401 | 403 -> Permission_denied
  | 404 -> Not_found
  | _ -> Other_kind

let clients_backend_error ~kind_name ~url ~status_text ~request_ids ~body =
  Printf.sprintf "remote control %s failed at `%s`: HTTP %s, request IDs: \
                  %s, body: %s"
    kind_name url status_text request_ids body

let clients_decode_error ~url ~status_text ~request_ids ~body ~decode_error =
  Printf.sprintf
    "failed to parse remote control client list response from `%s`: HTTP \
     %s, request IDs: %s, body: %s, decode error: %s"
    url status_text request_ids body decode_error

(* last_seen_at RFC3339 parses to unix seconds; failure is
   InvalidData naming the raw value. *)
let clients_last_seen_error ~value ~parse_error =
  Printf.sprintf "failed to parse remote control client last_seen_at `%s`: %s"
    value parse_error

(* ---- runtime auth request context (auth.rs) ---- *)

(* With runtime auth configured the destination is validated first:
   unsupported OpenAI origins (non-https or non-default port on an
   OpenAI host) reject instead of falling back to bearer auth; a
   non-OpenAI endpoint uses the plain bearer + account header and
   carries no agent assertion. *)
type runtime_request_decision =
  | Runtime_reject_unsupported_origin
  | Runtime_use_registered (* OpenAI endpoint, runtime slot ready *)
  | Runtime_not_initialized (* WouldBlock *)
  | Runtime_bearer_fallback (* non-OpenAI endpoint *)
  | Plain_bearer (* no runtime auth configured *)

let runtime_request_decision ~runtime_configured ~endpoint_is_openai
    ~origin_supported ~slot_ready =
  if not runtime_configured then Plain_bearer
  else if endpoint_is_openai && not origin_supported then
    Runtime_reject_unsupported_origin
  else if not endpoint_is_openai then Runtime_bearer_fallback
  else if slot_ready then Runtime_use_registered
  else Runtime_not_initialized

let runtime_not_initialized_message = "runtime authentication is not initialized"

(* A registered runtime actor for a different account cannot
   authorize the request. *)
let runtime_account_check ~registered_account_id ~account_id =
  if registered_account_id = account_id then Ok ()
  else Error "chatgpt-account-id does not match"

(* Request headers: the selected account header replaces any
   provider-supplied values (exactly one survives); other provider
   headers are preserved; an invalid header value is InvalidInput. *)
let account_header_values ~selected ~provider_values =
  ignore provider_values;
  [ selected ]

let account_header_error detail =
  Printf.sprintf "invalid remote control account id header: %s" detail

let account_id_header = "ChatGPT-Account-ID"

(* Auth loading: one reload is attempted for missing auth or a
   missing account id; API-key auth and still-missing auth are
   PermissionDenied, a still-missing account id is WouldBlock
   (enrollment waits for the account id). *)
type auth_load_decision =
  | Auth_reload_once
  | Auth_ready
  | Auth_requires_chatgpt
  | Auth_api_key_unsupported
  | Auth_waiting_for_account_id

let auth_load_decision ~has_auth ~uses_codex_backend ~has_account_id ~reloaded
    =
  if not has_auth then
    if reloaded then Auth_requires_chatgpt else Auth_reload_once
  else if not uses_codex_backend then Auth_api_key_unsupported
  else if not has_account_id then
    if reloaded then Auth_waiting_for_account_id else Auth_reload_once
  else Auth_ready

let auth_load_message = function
  | Auth_requires_chatgpt -> Some "remote control requires ChatGPT authentication"
  | Auth_api_key_unsupported ->
      Some
        "remote control requires ChatGPT authentication; API key auth is \
         not supported"
  | Auth_waiting_for_account_id ->
      Some "remote control enrollment is waiting for a ChatGPT account id"
  | Auth_reload_once | Auth_ready -> None
