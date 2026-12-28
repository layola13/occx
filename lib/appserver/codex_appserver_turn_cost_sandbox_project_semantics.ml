(* Completeness deepening round 16 (overall round 15, appserver
   line): behavioral 1:1 transcription of the turn-cost worker,
   Windows sandbox setup and project request surface.
   Backend/long-tail-note Partial modules flipped here: app-server
   turn_cost_worker (+ chatgpt adapter),
   request_processors/windows_sandbox_processor and projects,
   app-server-protocol protocol/v2/windows_sandbox and
   protocol/v2/project (openai/codex 52baeae).  Pure decisions,
   gates, error mapping and wire shapes are transcribed; the
   live backend cost query, OTLP emission, native Windows
   provisioning service and sqlite project store stay in
   COVERAGE.md.  Overlap registered only: ococ has no turn-cost,
   windows-sandbox-setup or project processor surface; no ococ
   code linked or copied. *)

let transcribed_modules =
  [
    ("app-server/src/turn_cost_worker.rs", 565);
    ("app-server/src/turn_cost_worker_chatgpt.rs", 85);
    ( "app-server/src/request_processors/windows_sandbox_processor.rs",
      427 );
    ("app-server-protocol/src/protocol/v2/windows_sandbox.rs", 72);
    ("app-server/src/request_processors/projects.rs", 397);
    ("app-server-protocol/src/protocol/v2/project.rs", 195);
  ]

let invalid_request_code = -32600
let method_not_found_code = -32601
let invalid_params_code = -32602
let internal_error_code = -32603

let contains needle s =
  let n = String.length needle and m = String.length s in
  let rec go i =
    i + n <= m && (String.sub s i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ---------- turn_cost_worker.rs ---------- *)

let turn_cost_poll_interval_secs = 150
let turn_cost_request_timeout_secs = 15
let turn_cost_observation_channel_capacity = 16_384
let turn_cost_max_tracked_turns = 4_096
let turn_cost_max_query_turns = 100
let turn_cost_max_tracked_responses_per_turn = 4_096
let turn_cost_max_stalled_poll_attempts = 5

(* Spawn only with an OTLP log or metrics exporter, and never for
   Amazon Bedrock providers.  OpenAI providers use the auth
   manager backend; every other provider is wrapped as a model
   provider backend carrying the same credentials/runtime auth. *)
let turn_cost_spawn ~log_exporter_otlp ~metrics_exporter_otlp
    ~is_amazon_bedrock =
  (log_exporter_otlp || metrics_exporter_otlp)
  && not is_amazon_bedrock

let turn_cost_backend ~is_openai =
  if is_openai then `Open_ai else `Model_provider

(* Observation admission: the thread provider must equal the
   worker provider; on the OpenAI backend only API-key or ChatGPT
   auth is observed (no cached auth drops the event).  Only turn
   started / raw response completed / turn complete / turn
   aborted map to observations; sends are try_send (dropped when
   the bounded channel is full). *)
let turn_cost_observe_admitted ~provider_matches ~backend_is_open_ai
    ~auth_kind =
  provider_matches
  && ((not backend_is_open_ai)
     || auth_kind = `Api_key || auth_kind = `Chatgpt)

let turn_cost_observation_kind = function
  | "turnStarted" -> Some `Started
  | "rawResponseCompleted" -> Some `Response_completed
  | "turnComplete" -> Some (`Finished false)
  | "turnAborted" -> Some (`Finished true)
  | _ -> None

let turn_cost_send_is_try_send = true

type backend_availability =
  | Awaiting_auth_change
  | Retry_probe
  | Ready
  | Disabled

(* Availability probe: one random untracked turn id, 15s timeout.
   A priced/empty success is Ready; a None result waits for an
   auth change on OpenAI and disables a model provider.  401/403
   on OpenAI wait for auth; 401/403/429 otherwise retry; other
   4xx disable; 5xx, transport errors and timeouts retry. *)
let turn_cost_probe_availability ~backend_is_open_ai result =
  match result with
  | `Ok_some -> Ready
  | `Ok_none ->
      if backend_is_open_ai then Awaiting_auth_change else Disabled
  | `Timeout -> Retry_probe
  | `Error_status status -> (
      match status with
      | Some (401 | 403) when backend_is_open_ai ->
          Awaiting_auth_change
      | Some (401 | 403 | 429) -> Retry_probe
      | Some code when code >= 400 && code <= 499 -> Disabled
      | _ -> Retry_probe)

(* The run loop is biased: shutdown first, then auth changes,
   then observations, then the 150s ticker (whose first tick is
   consumed immediately).  An auth change clears tracked turns
   and drains queued observations before re-probing; a closed
   auth-change channel or observation channel ends the loop.
   Observations are recorded only while Ready or RetryProbe;
   the ticker polls while Ready, re-probes while RetryProbe and
   idles while AwaitingAuthChange/Disabled. *)
let turn_cost_select_order =
  [ "shutdown"; "auth_change"; "observation"; "ticker" ]

let turn_cost_first_tick_consumed = true
let turn_cost_auth_change_clears_turns = true
let turn_cost_auth_change_drains_queue = true

let turn_cost_records_observation = function
  | Ready | Retry_probe -> true
  | Awaiting_auth_change | Disabled -> false

let turn_cost_ticker_action = function
  | Ready -> `Poll_due
  | Retry_probe -> `Reprobe
  | Awaiting_auth_change | Disabled -> `Idle

type turn_cost_status = Running | Completed | Interrupted

(* Record: Started inserts only below the tracked-turn cap and
   never replaces an existing entry.  ResponseCompleted only
   counts while Running; reaching the per-turn response cap
   removes the whole turn instead of inserting.  Finished only
   transitions out of Running and makes the turn due at once. *)
let turn_cost_record_started ~tracked_count ~already_tracked =
  if tracked_count < turn_cost_max_tracked_turns
     && not already_tracked
  then `Insert_running
  else `Ignore

let turn_cost_record_response ~status ~expected_count =
  match status with
  | None -> `Ignore
  | Some Running ->
      if expected_count >= turn_cost_max_tracked_responses_per_turn
      then `Remove_turn
      else `Insert_response
  | Some (Completed | Interrupted) -> `Ignore

let turn_cost_record_finished ~status ~interrupted =
  match status with
  | Some Running ->
      Some (if interrupted then Interrupted else Completed)
  | _ -> None

let turn_cost_finished_due_immediately = true

(* Poll: finished turns whose next poll time has arrived, at
   most 100 per query; an empty due set issues no query. *)
let turn_cost_due_turns entries ~now =
  entries
  |> List.filter (fun (_, status, next_poll_at) ->
         status <> Running && next_poll_at <= now)
  |> List.filteri (fun i _ -> i < turn_cost_max_query_turns)
  |> List.map (fun (turn_id, _, _) -> turn_id)

(* Poll outcomes: a None query result leaves entries untouched
   (no retry accounting); errors and timeouts retry every
   queried turn; a turn missing from the response retries. *)
let turn_cost_poll_outcome = function
  | `Ok_none -> `Leave_untouched
  | `Error | `Timeout -> `Retry_all
  | `Ok_some -> `Process_each

let turn_cost_missing_cost_action = `Retry_entry

(* Process: only Priced costs with a total and a response count
   (responses length preferred over event_count) covering every
   locally expected response are emitted; anything else
   retries.  Emission removes the entry, overrides the telemetry
   model when the cost carries one, and flags interrupted
   turns. *)
let turn_cost_response_count ~responses_len ~event_count =
  match responses_len with
  | Some n -> Some n
  | None -> event_count

let turn_cost_process_decision ~priced ~has_total ~response_count
    ~expected_count =
  if not priced then `Retry
  else
    match (has_total, response_count) with
    | true, Some count when count >= expected_count -> `Emit
    | _ -> `Retry

let turn_cost_emit_interrupted status = status = Interrupted
let turn_cost_emit_model_override = function
  | Some model -> Some (model, model)
  | None -> None

(* Retry: the attempt counter saturates; the fifth unsuccessful
   poll drops the turn with a warning, earlier retries wait one
   poll interval. *)
let turn_cost_retry ~attempt_count =
  let attempt_count = attempt_count + 1 in
  if attempt_count >= turn_cost_max_stalled_poll_attempts then
    `Drop_turn
  else `Retry_after turn_cost_poll_interval_secs

let turn_cost_drop_warning =
  "dropping turn cost event after repeated unsuccessful polls"

let turn_cost_query_failure_warning = "failed to query turn costs"
let turn_cost_query_timeout_warning = "timed out querying turn costs"

(* Query routing.  OpenAI: no auth is None; ChatGPT auth takes
   the SiWC path; API-key auth queries with provider headers;
   other auth is None.  Model provider: a gateway OAuth
   OpenAI-delivery configuration is skipped entirely (redirect
   credential policy); requires-openai-auth providers need
   API-key auth; the endpoint is analytics/codex/turn-costs
   under the provider base URL. *)
let turn_cost_query_route ~backend_is_open_ai ~auth_kind
    ~gateway_openai_delivery ~requires_openai_auth =
  if backend_is_open_ai then
    match auth_kind with
    | `None -> `No_query
    | `Chatgpt -> `Chatgpt_costs
    | `Api_key -> `Api_key_costs
    | `Other -> `No_query
  else if gateway_openai_delivery then `No_query
  else if requires_openai_auth && auth_kind <> `Api_key then
    `No_query
  else `Provider_api_key_costs

let turn_cost_provider_endpoint_path = "analytics/codex/turn-costs"

(* ---------- turn_cost_worker_chatgpt.rs ---------- *)

(* Turns group by their tracked thread id; untracked probe turns
   group under the empty thread id.  Responses for unrequested
   threads/turns or untracked turns are skipped. *)
let chatgpt_cost_thread_key = function
  | Some thread_id -> thread_id
  | None -> ""

(* Visible total: converted estimate plus native USD; a missing
   converted amount hides dollars, an explicit null native
   amount is unavailable, a legacy missing native field defaults
   to zero, negatives are unavailable, and the sum is checked. *)
let chatgpt_legacy_native_usd_micros = Some 0L

let chatgpt_visible_total_usd_micros ~converted ~native =
  match (converted, native) with
  | Some converted, Some native
    when converted >= 0L && native >= 0L ->
      let sum = Int64.add converted native in
      if sum < converted then None else Some sum
  | _ -> None

(* Admission: a visible amount and settlement data must both be
   present, the locally expected response set must be non-empty
   and fully settled; missing/hidden dollars are never zero. *)
let chatgpt_cost_admitted ~requested ~tracked ~visible_micros
    ~settled_ids ~expected_ids =
  requested && tracked && visible_micros <> None
  && settled_ids <> None && expected_ids <> []
  &&
  match settled_ids with
  | Some settled ->
      List.for_all (fun id -> List.mem id settled) expected_ids
  | None -> false

(* Emission reuses the API-key path without float conversion:
   total formatted as dollars with exactly six fractional
   digits, event_count is the settled count, responses/speed/
   reasoning effort are absent, status is Priced. *)
let chatgpt_cost_total_usd micros =
  Printf.sprintf "%Ld.%06Ld"
    (Int64.div micros 1_000_000L)
    (Int64.rem micros 1_000_000L)

let chatgpt_cost_event_count settled_ids = List.length settled_ids
let chatgpt_cost_status = "priced"
let chatgpt_cost_responses_present = false
let chatgpt_cost_speed_present = false
let chatgpt_cost_reasoning_effort_present = false

(* ---------- protocol/v2/windows_sandbox.rs ---------- *)

let windows_world_writable_warning_fields =
  [ "samplePaths"; "extraCount"; "failedScan" ]

let windows_sandbox_setup_mode_wire = function
  | `Elevated -> "elevated"
  | `Unelevated -> "unelevated"

let windows_sandbox_implementation_wire = function
  | `Elevated -> "elevated"
  | `Unelevated -> "unelevated"
  | `Mxc -> "mxc"

let windows_sandbox_readiness_wire = function
  | `Ready -> "ready"
  | `Not_configured -> "notConfigured"
  | `Update_required -> "updateRequired"

let windows_sandbox_setup_start_params_fields = [ "mode"; "cwd" ]
let windows_sandbox_setup_start_cwd_optional_nullable = true
let windows_sandbox_setup_start_response_fields = [ "started" ]
let windows_sandbox_readiness_response_fields = [ "status" ]

let windows_sandbox_setup_completed_fields =
  [ "mode"; "success"; "error" ]

(* ---------- windows_sandbox_processor.rs ---------- *)

(* Readiness: non-Windows hosts report notConfigured; the MXC
   sandbox type is always ready; otherwise Disabled is
   notConfigured, RestrictedToken (unelevated) is ready, and
   Elevated is ready only when setup is complete, else
   updateRequired. *)
let windows_sandbox_readiness ~is_windows ~is_mxc ~level
    ~setup_complete =
  if not is_windows then `Not_configured
  else if is_mxc then `Ready
  else
    match level with
    | `Disabled -> `Not_configured
    | `Restricted_token -> `Ready
    | `Elevated ->
        if setup_complete then `Ready else `Update_required

(* On Windows, a registered-Core elevated readiness request
   (non-MXC, no workload identity) is answered asynchronously
   after a coalesced registration refresh so deployment does not
   hold up the serial dispatcher; a failed refresh leaves
   manual setup available and readiness is still reported. *)
let windows_sandbox_readiness_async_refresh ~is_windows
    ~registered_core_requested ~is_mxc ~level_elevated
    ~workload_identity =
  is_windows && registered_core_requested && not is_mxc
  && level_elevated && not workload_identity

let windows_sandbox_refresh_coalesced = true
let windows_sandbox_refresh_failure_still_reports = true

let windows_sandbox_refresh_warning_prefix =
  "Registered Core startup refresh requires manual setup: "

(* Setup start validates the managed-requirements mode and the
   native workspace roots before acknowledging started=true;
   completion is notified only to the requesting connection. *)
let windows_sandbox_setup_mode_allowed ~allowed_modes ~requested =
  List.mem requested allowed_modes

let windows_sandbox_setup_mode_error detail =
  ( invalid_request_code,
    "invalid Windows sandbox setup mode: " ^ detail )

let windows_sandbox_non_native_roots_error detail =
  ( invalid_request_code,
    "workspace roots are not native to this host: " ^ detail )

let windows_sandbox_started_ack_after_validation = true
let windows_sandbox_completion_target = `Requesting_connection_only

let windows_sandbox_completion ~mode ~result =
  match result with
  | Ok () -> (mode, true, None)
  | Error message -> (mode, false, Some message)

(* Setup config: an omitted cwd loads with explicitly empty
   workspace roots (setup without a project must not grant
   writes to the app install directory) at the server cwd; an
   explicit cwd remains the setup workspace. *)
let windows_sandbox_setup_config ~requested_cwd ~fallback_cwd =
  match requested_cwd with
  | None -> (fallback_cwd, Some [])
  | Some cwd -> (cwd, None)

(* Service provisioning runs only for elevated setup when the
   registered Core or the WindowsSandboxService feature asks
   for it and workload identity is not selected.  Incompatible
   proxy listeners are fatal for registered Core and a warned
   fallback otherwise. *)
let windows_sandbox_service_provisioning ~mode_elevated
    ~registered_core_requested ~service_feature ~workload_identity =
  mode_elevated
  && (registered_core_requested || service_feature)
  && not workload_identity

let windows_sandbox_proxy_error_action ~registered_core_requested =
  if registered_core_requested then
    `Fail "registered Core requires service-compatible proxy settings"
  else `Warn_and_fall_back

let windows_sandbox_proxy_fallback_warning =
  "Windows sandbox service does not support the configured proxy \
   listeners; falling back to elevated setup: "

(* Disabled (full-access) profiles provision via the service
   only for registered Core; legacy setup skips the service.
   Unresolvable restricted permissions fail registered Core
   before the service and otherwise defer to the shared setup
   path.  The shared setup always runs after provisioning. *)
let windows_sandbox_disabled_profile_action
    ~registered_core_requested =
  if registered_core_requested then `Provision_via_service
  else `Skip_service

let windows_sandbox_unresolved_permissions_action
    ~registered_core_requested =
  if registered_core_requested then
    `Fail "registered Core requires a service-compatible sandbox policy"
  else `Skip_service

let windows_sandbox_service_task_failure detail =
  "Windows sandbox service provisioning task failed: " ^ detail

let windows_sandbox_shared_setup_always_runs = true

(* ---------- protocol/v2/project.rs ---------- *)

let project_root_fields = [ "path" ]

let project_fields =
  [
    "id";
    "name";
    "roots";
    "metadata";
    "createdAt";
    "updatedAt";
    "recencyAt";
  ]

let project_sort_key_wire = function
  | `Position -> "position"
  | `Recency_at -> "recencyAt"

let project_list_params_fields =
  [ "cursor"; "limit"; "sortKey"; "sortDirection" ]

let project_list_params_experimental = true
let project_list_response_fields = [ "data"; "nextCursor" ]
let project_read_params_fields = [ "projectId" ]
let project_read_response_fields = [ "project" ]

let project_create_params_fields =
  [ "name"; "roots"; "metadata"; "idempotencyKey" ]

let project_import_params_fields =
  [ "name"; "roots"; "metadata"; "threads"; "idempotencyKey" ]

let project_update_params_fields =
  [ "projectId"; "name"; "roots"; "metadata" ]

let project_move_params_fields = [ "projectId"; "beforeProjectId" ]
let project_move_response_fields = []
let project_delete_params_fields = [ "projectId" ]
let project_delete_response_fields = []

let project_change_type_wire = function
  | `Created -> "created"
  | `Updated -> "updated"
  | `Deleted -> "deleted"

let project_changed_notification_fields = [ "projectId"; "changeType" ]

let thread_project_updated_notification_fields =
  [ "threadId"; "projectId" ]

let thread_project_updated_project_id_required_nullable = true

(* ---------- projects.rs ---------- *)

let project_list_default_limit = 25
let project_list_max_limit = 100

(* List: sortDirection without sortKey is invalid params; the
   sort key defaults to position; direction defaults to asc for
   position and desc for recencyAt; the limit defaults to 25
   and clamps into 1..100. *)
let project_list_sort ~sort_key ~sort_direction =
  match (sort_key, sort_direction) with
  | None, Some _ ->
      Error (invalid_params_code, "sortDirection requires sortKey")
  | _ ->
      let key = Option.value sort_key ~default:`Position in
      let direction =
        match sort_direction with
        | Some direction -> direction
        | None -> (
            match key with `Position -> `Asc | `Recency_at -> `Desc)
      in
      Ok (key, direction)

let project_list_limit = function
  | None -> project_list_default_limit
  | Some limit -> max 1 (min project_list_max_limit limit)

let project_not_found_error project_id =
  (invalid_params_code, "project not found: " ^ project_id)

(* Notifications: create/import notify Created only when the
   project was actually created (idempotent replays stay
   silent); import also notifies each assigned thread after
   commit; update notifies only on change; move only when
   moved; delete always notifies Deleted plus each affected
   active thread with a null project.  Import and delete hold
   the exclusive thread-list-state permit. *)
let project_create_notifies ~created = created
let project_import_notifies_threads ~created = created
let project_update_notifies ~changed = changed
let project_move_notifies outcome = outcome = `Moved
let project_delete_notifies = true
let project_import_holds_exclusive_permit = true
let project_delete_holds_exclusive_permit = true
let project_create_thread_ids = []

(* Validation: names are trimmed and must be non-empty; the
   idempotency key must be non-blank and at most 512 bytes and
   is stored untrimmed; roots reject duplicates both logically
   and after canonical resolution; imported thread ids reject
   duplicates. *)
let project_validate_name name =
  let trimmed = String.trim name in
  if trimmed = "" then
    Error (invalid_params_code, "project name must not be empty")
  else Ok trimmed

let project_validate_idempotency_key key =
  if String.trim key = "" then
    Error (invalid_params_code, "idempotencyKey must not be empty")
  else if String.length key > 512 then
    Error
      ( invalid_params_code,
        "idempotencyKey must be at most 512 bytes" )
  else Ok key

let project_validate_roots ~logical_paths ~resolved_paths =
  let rec dup seen = function
    | [] -> None
    | path :: rest ->
        if List.mem path seen then Some path
        else dup (path :: seen) rest
  in
  match dup [] logical_paths with
  | Some path ->
      Error (invalid_params_code, "duplicate project root: " ^ path)
  | None -> (
      (* Resolved duplicates report the logical path that
         resolved onto an earlier root. *)
      let rec go seen = function
        | [] -> Ok logical_paths
        | (logical, resolved) :: rest -> (
            match resolved with
            | Some resolved when List.mem resolved seen ->
                Error
                  ( invalid_params_code,
                    "duplicate resolved project root: " ^ logical )
            | Some resolved -> go (resolved :: seen) rest
            | None -> go seen rest)
      in
      go [] (List.combine logical_paths resolved_paths))

let project_invalid_root_error detail =
  (invalid_params_code, "invalid project root: " ^ detail)

let project_validate_thread_ids thread_ids =
  let rec go seen = function
    | [] -> Ok thread_ids
    | thread_id :: rest ->
        if List.mem thread_id seen then
          Error
            (invalid_params_code, "duplicate thread id: " ^ thread_id)
        else go (thread_id :: seen) rest
  in
  go [] thread_ids

(* Stored timestamps are milliseconds; created/updated divide
   truncating toward zero, recency uses Euclidean division, and
   a stored non-absolute root is an internal error. *)
let project_timestamp_secs ms = ms / 1000

let project_recency_secs ms =
  let q = ms / 1000 in
  if ms mod 1000 <> 0 && ms < 0 then q - 1 else q

let project_stored_root_error detail =
  ( internal_error_code,
    "stored project root is not absolute: " ^ detail )

(* Store error mapping: unsupported stores are method-not-found
   ("unavailable without sqlite state"), invalid requests pass
   through as invalid params, internal not-found messages are
   invalid params, everything else is internal. *)
let project_store_error ~operation = function
  | `Unsupported ->
      ( method_not_found_code,
        operation ^ " is unavailable without sqlite state" )
  | `Invalid_request message -> (invalid_params_code, message)
  | `Internal message
    when contains "thread not found" message
         || contains "project not found" message ->
      (invalid_params_code, message)
  | `Internal message ->
      ( internal_error_code,
        "failed to run " ^ operation ^ ": " ^ message )
