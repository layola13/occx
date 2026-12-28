(* Completeness deepening round 34 (2026-12-25): analytics
   client + queue/delivery execution本体, semantic 1:1 at
   52baeae.  Transcribes the executing layer earlier rounds left
   as shaping helpers over supplied state: lib.rs whole
   (now_unix_seconds/millis saturation, serialize_enum_as_string,
   usize_to_u64, option_i64_to_u64, public re-export surface),
   client.rs whole (destination selection with the api-key
   header allowlist in upstream insert order, capture-file debug
   arm, queue worker generation invalidation + thread-product
   flush-then-register + eviction-candidate flush + flush
   barrier, try_send drop reporting, app/plugin dedupe clear
   ordering, every track_* admission ladder and fact
   construction, track_request/response/notification gates,
   guardian session-event conversion, collab started/completed
   pair, send_track_events auth gating + product streams +
   isolated batches, send_track_events_request capture/url/
   runtime/header/auth/client/POST ladder with coarse failure
   classification), event_transport.rs whole (selects before
   payload preparation, serialization-failure HTTP retention,
   Http/Handled), analytics_capture.rs whole (initialize,
   append_payload single-line JSON + newline, 0o600 create/
   append), and product_attribution.rs whole (register move-to-
   newest + eviction, product_event_batches 16-stream cap,
   event_thread_id projection for every variant).  The queue is
   the real bounded (256) channel with worker thread from the
   round-17 module; facts ride the JSON boundary
   ({"fact": <variant>, ...}, Custom nests {"custom": ...});
   auth managers, runtime-auth slots and host transports are
   host records where upstream holds those clients; clocks are
   injectable.  Overlap registered only: queue/delivery seams
   from Codex_provider_analytics_queue_delivery_root_semantics,
   destination/client shaping from
   Codex_provider_analytics_client_root_semantics, constants and
   admission tables from Codex_analytics_statsig_otel; nothing
   replaced.  ococ overlap unchanged. *)

module J = Codex_json
module A = Codex_provider_analytics_client_root_semantics
module Q = Codex_provider_analytics_queue_delivery_root_semantics
module S = Codex_analytics_statsig_otel
module E = Codex_analytics_events_traces

let registry_count = 56
let codex_provider_analytics_client_execution_registry_count =
  registry_count

(* ---------- lib.rs ---------- *)

let queue_size = 256
let timeout_secs = 10
let flush_timeout_secs = 25
let dedupe_max_keys = 4096
let max_thread_products = 4096
let max_product_batches = 16
let capture_file_env_var = "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE"
let events_path = "/codex/analytics-events/events"
let product_sku_header = "X-OpenAI-Product-Sku"

(* now_unix_seconds: pre-epoch clocks saturate to zero
   (unwrap_or_default), otherwise whole seconds. *)
let now_unix_seconds_of_ms now_ms =
  if now_ms < 0 then 0 else now_ms / 1000

(* now_unix_millis: pre-epoch saturates to zero; overflow past
   u64::MAX saturates (OCaml int is 63-bit, so the saturation
   point is the named bound). *)
let u64_max_as_int = max_int
let now_unix_millis_of_ms now_ms = if now_ms < 0 then 0 else now_ms

let now_unix_seconds () =
  now_unix_seconds_of_ms (int_of_float (Unix.gettimeofday () *. 1000.0))

let now_unix_millis () =
  now_unix_millis_of_ms (int_of_float (Unix.gettimeofday () *. 1000.0))

(* serialize_enum_as_string: Some only when the serialized form
   is a JSON string. *)
let serialize_enum_as_string json =
  match json with J.Str value -> Some value | _ -> None

let usize_to_u64 value = if value < 0 then u64_max_as_int else value

let option_i64_to_u64 = function
  | Some value when value >= 0 -> Some value
  | _ -> None

(* Public re-export surface of lib.rs, in declaration order. *)
let public_exports =
  [ "fingerprint_hash"; "AnalyticsEventsClient";
    "AnalyticsEventDelivery"; "AnalyticsEventTransport";
    "AnalyticsTransportEvent"; "AppServerRpcTransport";
    "GuardianAdditionalPermissions";
    "GuardianApprovalRequestSource"; "GuardianReviewAnalyticsResult";
    "GuardianReviewDecision"; "GuardianReviewEventParams";
    "GuardianReviewFailureReason";
    "GuardianReviewSessionAnalyticsParams";
    "GuardianReviewSessionKind"; "GuardianReviewTerminalStatus";
    "GuardianReviewTrackContext"; "GuardianReviewedAction";
    "AnalyticsJsonRpcError"; "AppInvocation"; "ArtifactOperation";
    "ArtifactOperationLifecycle"; "CodeModeToolCallFact";
    "CodeModeToolCallStatus"; "CodexCompactionEvent";
    "CodexErrKind"; "CodexGoalEvent"; "CodexTurnSteerEvent";
    "CompactionImplementation"; "CompactionPhase";
    "CompactionReason"; "CompactionStatus"; "CompactionStrategy";
    "CompactionTrigger"; "ControlToolCallFact";
    "ControlToolCallStatus"; "ElicitationType";
    "ExternalAgentConfigImportCompletedInput";
    "ExternalAgentConfigImportFailureInput"; "GoalEventKind";
    "HookRunFact"; "ImageDetailSetting"; "ImagePreparationFact";
    "ImagePreparationMetadata"; "InputError"; "InvocationType";
    "McpToolCallElicitation"; "PluginEventMetadata";
    "PluginInstallRequestSource"; "PluginInstallRequested";
    "PluginInstallRequestedPlugin"; "PluginInstallSource";
    "PluginMeasurementRow"; "PluginMeasurementsInput";
    "SkillInvocation"; "SkillInvocationLocation";
    "SubAgentThreadStartedInput"; "ThreadInitializationMode";
    "TrackEventsContext"; "TurnAnalyticsMetadata";
    "TurnCodexErrorFact"; "TurnProfile"; "TurnProfileFact";
    "TurnResolvedConfigFact"; "TurnStatus";
    "TurnSteerRejectionReason"; "TurnSteerRequestError";
    "TurnSteerResult"; "TurnTokenUsageFact";
    "build_track_events_context"; "GuardianV2Event";
    "GuardianV2EventKind"; "McpRuntimeRefreshEvent";
    "CodexModelFallbackEvent"; "ModelFallbackMode";
    "ModelFallbackOutcome"; "ModelFallbackPhase";
    "ModelFallbackSkipReason"; "ThreadProductUpdate";
    "ThreadHintStatus"; "ThreadHintStatusEvent";
    "IncompleteReason"; "TurnCriticalPath";
    "TurnCriticalPathDurations"; "now_unix_seconds";
    "now_unix_millis" ]

(* ---------- JSON boundary helpers ---------- *)

let field name json = match J.get name json with Some v -> v | None -> J.Null
let field_string name json = J.get_string name json
let field_list name json = match J.get_list name json with Some xs -> xs | None -> []
let string_or_empty = function Some s -> s | None -> ""

let with_fields json extra =
  match json with
  | J.Obj fields ->
      J.obj
        (List.filter (fun (k, _) -> not (List.mem_assoc k extra)) fields
        @ extra)
  | _ -> J.obj extra

(* ---------- destination (client.rs) ---------- *)

type destination = A.analytics_destination =
  | Destination_http of {
      base_url : A.chatgpt_base_url;
      api_key_headers : (string * string) list;
    }
  | Destination_capture_file of { path : string }

type base_url = A.chatgpt_base_url =
  | Base_default
  | Base_configured of string

(* analytics_capture_file_from_env: debug builds only, empty
   values filtered. *)
let capture_file_from_env ~debug_assertions =
  if not debug_assertions then None
  else
    match Sys.getenv_opt capture_file_env_var with
    | Some value when value <> "" -> Some value
    | _ -> None

let destination_from_base_url_and_capture_file sink base capture_file
    ~debug_assertions =
  Q.destination_from_base_url_and_capture_file sink base capture_file
    ~debug_assertions

(* from_base_url: only organization/project headers cross, in
   that insert order; the capture arm ignores headers. *)
let destination_from_base_url sink base headers ~debug_assertions =
  Q.destination_from_base_url sink base headers ~debug_assertions

let destination_url_for_auth = A.destination_url_for_auth
let destination_json = A.destination_to_json

(* ---------- analytics_capture.rs (real filesystem) ---------- *)

let capture_initialize = Q.capture_initialize
let capture_append_payload = Q.capture_append_payload
let capture_track_events_request = Q.capture_track_events_request

(* ---------- queue + worker (client.rs) ---------- *)

type queue = Q.queue
type queue_message = Q.queue_message =
  | Fact of J.t
  | Thread_product of {
      thread_id : string;
      product_sku : string option;
      generation : int64;
    }
  | Flush of bool ref * Mutex.t * Condition.t

type send_error = Q.send_error = Full | Closed

let queue_drop_record ~kind ~reason =
  J.obj
    [ ("name", J.str "codex.analytics.queue_drop");
      ("target", J.str "codex_analytics::delivery");
      ("message", J.str "analytics queue dropped item");
      ("event.name", J.str "codex.analytics.queue_drop");
      ("kind", J.str kind); ("reason", J.str reason) ]

let report_queue_drop = Q.report_queue_drop
let queue_new = Q.queue_new
let queue_try_send = Q.queue_try_send
let queue_try_send_fact = Q.queue_try_send_fact
let queue_generation = Q.queue_generation
let queue_close = Q.queue_close
let should_enqueue_app_used = Q.should_enqueue_app_used
let should_enqueue_plugin_used = Q.should_enqueue_plugin_used

(* Worker step decision (production table): a generation change
   resets attribution and then the message is still handled
   under the new generation; a stale-stamped thread-product
   message drops; changed products flush before registering. *)
let worker_step = S.analytics_worker_step

(* ---------- product_attribution.rs ---------- *)

type thread_products = Q.thread_products

let make_thread_products = Q.make_thread_products
let thread_products_get = Q.thread_products_get
let thread_products_register = Q.thread_products_register
let product_event_batches = Q.product_event_batches
let event_thread_id = Q.event_thread_id

(* event_thread_id projection kind per variant (upstream match
   arms): plugin lifecycle / external-agent import carry none,
   five carry an optional id, the rest are required. *)
let event_thread_id_kind = S.analytics_event_thread_id_kind

type thread_product_update = Set of string | Clear

let product_sku_of_update = function Set product -> Some product | Clear -> None

(* ---------- event_transport.rs ---------- *)

type event_delivery = Q.analytics_event_delivery =
  | Delivery_http
  | Delivery_handled

type transport_event = Q.analytics_transport_event = {
  transport_event_type : string;
  transport_payload : J.t;
  transport_product_sku : string option;
}

type event_transport = Q.event_transport = {
  selects : string -> bool;
  publish : transport_event -> event_delivery;
}

(* retain_http_events with the serialization arm explicit:
   unselected stays HTTP without preparing a payload; a selected
   event whose payload preparation fails stays HTTP; Http
   retains, Handled drops even on uncertain canonical outcome. *)
let retain_http_events_with_prepare events product_sku transport
    ~prepare =
  List.filter
    (fun event ->
      let event_type = Q.event_type event in
      if not (transport.selects event_type) then true
      else
        match prepare event with
        | None -> true
        | Some payload ->
            transport.publish
              { transport_event_type = event_type;
                transport_payload = payload;
                transport_product_sku = product_sku }
            = Delivery_http)
    events

let retain_http_events sink events product_sku transport =
  Q.retain_http_events sink events product_sku transport

(* ---------- delivery (client.rs send path) ---------- *)

let event_type = Q.event_type
let should_send_in_isolated_request = Q.should_send_in_isolated_request
let can_send_with_api_key_auth = Q.can_send_with_api_key_auth
let track_event_request_batches = Q.track_event_request_batches
let send_track_events = Q.send_track_events
let send_track_events_request = Q.send_track_events_request
let delivery_failed_record = Q.delivery_failed_record

(* Failure classification: success returns silently; bodies and
   request errors are never logged, only the coarse reason. *)
let delivery_failure_reason = S.analytics_delivery_failure_reason
let send_decision = S.analytics_send_decision
let request_plan = S.analytics_request_plan

(* ---------- client construction ---------- *)

type client = Q.client
type auth = Q.auth
type runtime_auth = Q.runtime_auth
type reducer = Q.reducer = {
  ingest : J.t -> J.t list;
  flush : unit -> J.t list;
  flush_thread : string -> J.t list;
}

let make_log_sink = Q.make_log_sink
let log_lines = Q.log_lines
let default_reducer = Q.default_reducer
let client_new = Q.new_client
let client_new_with_runtime = Q.new_with_runtime
let client_new_with_event_transport = Q.new_with_event_transport
let client_for_auth_context = Q.for_auth_context
let client_disabled = Q.disabled
let client_is_enabled = Q.is_enabled
let client_flush = Q.flush
let client_close = Q.close_client
let client_json = Q.client_json

(* analytics_enabled: Some false is the only disabling value. *)
let enabled_of_option = S.analytics_enabled_of_option

(* Runtime auth survives only for Default or a configured
   OpenAI destination. *)
let runtime_auth_kept = S.analytics_runtime_auth_kept

let update_thread_product_sku client ~thread_id update =
  Q.update_thread_product_sku client ~thread_id
    ~product_sku:(product_sku_of_update update)

let record_fact = Q.record_fact

(* ---------- fact construction ---------- *)

let fact variant fields = J.obj (("fact", J.str variant) :: fields)
let custom_fact variant fields =
  fact "Custom" [ ("custom", J.str variant); ("input", J.obj fields) ]

let custom_fact_input variant input =
  fact "Custom" [ ("custom", J.str variant); ("input", input) ]

(* track_plugin_measurements: empty / oversized batch / invalid
   operation drop before enqueue; invalid rows retain-filtered;
   an all-invalid batch drops.  Returns whether enqueued. *)
let track_plugin_measurements client input =
  let rows = field_list "rows" input in
  let operation = string_or_empty (field_string "operation" input) in
  if
    rows = []
    || List.length rows > E.max_plugin_measurements_per_batch
    || not (E.valid_plugin_measurement_identifier operation)
  then false
  else
    let valid_rows =
      List.filter
        (fun row ->
          let dimensions =
            match field "dimensions" row with
            | J.Obj pairs ->
                List.map
                  (fun (k, v) ->
                    (k, match v with J.Str s -> s | _ -> ""))
                  pairs
            | _ -> []
          in
          let number_value =
            match field "number_value" row with
            | J.Num raw -> (
                match float_of_string_opt raw with
                | Some f -> f
                | None -> nan)
            | _ -> nan
          in
          E.valid_plugin_measurement_row
            { E.measurement_name =
                string_or_empty (field_string "measurement_name" row);
              number_value; dimensions })
        rows
    in
    if valid_rows = [] then false
    else
      record_fact client
        (custom_fact_input "PluginMeasurements"
           (with_fields input [ ("rows", J.arr valid_rows) ]))

let track_skill_invocations client tracking invocations =
  if invocations = [] then false
  else
    record_fact client
      (custom_fact "SkillInvoked"
         [ ("tracking", tracking); ("invocations", J.arr invocations) ])

let track_artifact_operation client tracking operation =
  record_fact client
    (custom_fact "ArtifactOperation"
       [ ("tracking", tracking); ("operation", operation) ])

let track_initialize client ~connection_id ~params ~product_client_id
    ~rpc_transport ~runtime =
  record_fact client
    (fact "Initialize"
       [ ("connection_id", J.int connection_id); ("params", params);
         ("product_client_id", J.str product_client_id);
         ("runtime", runtime); ("rpc_transport", J.str rpc_transport) ])

let track_subagent_thread_started client input =
  record_fact client (custom_fact_input "SubAgentThreadStarted" input)

let track_code_mode_tool_call client input =
  record_fact client (custom_fact_input "CodeModeToolCall" input)

let track_control_tool_call client input =
  record_fact client (custom_fact_input "ControlToolCall" input)

(* track_guardian_review: event_params computed by the track
   context (events module), boxed as a Custom fact. *)
let track_guardian_review client event_params =
  record_fact client (custom_fact_input "GuardianReview" event_params)

let track_app_mentioned client tracking mentions =
  if mentions = [] then false
  else
    record_fact client
      (custom_fact "AppMentioned"
         [ ("tracking", tracking); ("mentions", J.arr mentions) ])

(* track_request: TurnInterrupt needs a non-empty turn id and
   records an explicit interrupt with the request timestamp;
   only TurnStart/TurnSteer otherwise enter the queue. *)
let track_request client ~connection_id ~request_id ~request
    ~now_ms =
  let kind = string_or_empty (field_string "kind" request) in
  if kind = "TurnInterrupt" then
    let turn_id =
      string_or_empty
        (field_string "turn_id" (field "params" request))
    in
    if turn_id = "" then false
    else
      record_fact client
        (fact "ExplicitClientInterruptRequest"
           [ ("connection_id", J.int connection_id);
             ("request_id", request_id);
             ("turn_id", J.str turn_id);
             ("requested_at_ms", J.int now_ms) ])
  else if kind = "TurnStart" || kind = "TurnSteer" then
    record_fact client
      (fact "ClientRequest"
         [ ("connection_id", J.int connection_id);
           ("request_id", request_id); ("request", request) ])
  else false

(* track_app_used / track_plugin_used: dedupe gate runs on the
   queue before enqueue; a disabled client returns first. *)
let track_app_used client tracking app elicitation_type =
  match client.Q.queue with
  | None -> false
  | Some queue ->
      let turn_id =
        string_or_empty (field_string "turn_id" tracking)
      in
      if
        not
          (should_enqueue_app_used queue ~turn_id
             ~connector_id:(field_string "connector_id" app))
      then false
      else
        record_fact client
          (custom_fact "AppUsed"
             [ ("tracking", tracking); ("app", app);
               ( "elicitation_type",
                 match elicitation_type with
                 | Some value -> J.str value
                 | None -> J.Null ) ])

let track_plugin_used client tracking plugin =
  match client.Q.queue with
  | None -> false
  | Some queue ->
      let turn_id =
        string_or_empty (field_string "turn_id" tracking)
      in
      if
        not
          (should_enqueue_plugin_used queue ~turn_id
             ~plugin_id:(field_string "plugin_id" plugin)
             ~remote_plugin_id:
               (field_string "remote_plugin_id" plugin))
      then false
      else
        record_fact client
          (custom_fact "PluginUsed"
             [ ("tracking", tracking); ("plugin", plugin) ])

let track_mcp_tool_call_elicitation client input =
  record_fact client
    (custom_fact_input "McpToolCallElicitation" input)

let track_hook_run client tracking hook =
  record_fact client
    (custom_fact "HookRun"
       [ ("tracking", tracking); ("hook", hook) ])

let track_plugin_install_requested client tracking request =
  record_fact client
    (custom_fact "PluginInstallRequested"
       [ ("tracking", tracking); ("request", request) ])

let track_compaction client event =
  record_fact client (custom_fact_input "Compaction" event)

let track_realtime_session_updated client ~thread_id
    ~realtime_session_id =
  record_fact client
    (fact "RealtimeSessionUpdated"
       [ ("thread_id", J.str thread_id);
         ("realtime_session_id", J.str realtime_session_id) ])

let track_guardian_v2_event client event =
  record_fact client (custom_fact_input "GuardianV2" event)

let track_goal_event client event =
  record_fact client (custom_fact_input "Goal" event)

(* track_model_fallback stamps occurred_at_ms at record time. *)
let track_model_fallback client event ~now_ms =
  record_fact client
    (fact "Custom"
       [ ("custom", J.str "ModelFallback"); ("event", event);
         ("occurred_at_ms", J.int now_ms) ])

let track_thread_hint_status client event =
  record_fact client (custom_fact_input "ThreadHintStatus" event)

let track_mcp_runtime_refresh client event =
  record_fact client (custom_fact_input "McpRuntimeRefresh" event)

let track_image_preparation client fact_input =
  record_fact client (custom_fact_input "ImagePreparation" fact_input)

let track_turn_resolved_config client fact_input =
  record_fact client
    (custom_fact_input "TurnResolvedConfig" fact_input)

let track_turn_token_usage client fact_input =
  record_fact client (custom_fact_input "TurnTokenUsage" fact_input)

let track_turn_profile client fact_input =
  record_fact client (custom_fact_input "TurnProfile" fact_input)

let track_turn_codex_error client fact_input =
  record_fact client (custom_fact_input "TurnCodexError" fact_input)

let track_accepted_user_input client ~turn_id ~used_dictation =
  record_fact client
    (fact "Custom"
       [ ("custom", J.str "AcceptedUserInput");
         ("turn_id", J.str turn_id);
         ( "used_dictation",
           match used_dictation with
           | Some value -> J.bool value
           | None -> J.Null ) ])

let plugin_state_fact plugin state =
  custom_fact "PluginStateChanged"
    [ ("plugin", plugin); ("state", J.str state) ]

let track_plugin_installed client plugin =
  record_fact client (plugin_state_fact plugin "Installed")

let track_plugin_uninstalled client plugin =
  record_fact client (plugin_state_fact plugin "Uninstalled")

let track_plugin_enabled client plugin =
  record_fact client (plugin_state_fact plugin "Enabled")

let track_plugin_disabled client plugin =
  record_fact client (plugin_state_fact plugin "Disabled")

let track_plugin_install_failed client ~plugin ~source ~error_type
    ~sub_error_type =
  record_fact client
    (custom_fact "PluginInstallFailed"
       [ ("plugin", plugin); ("source", J.str source);
         ("error_type", J.str error_type);
         ( "sub_error_type",
           match sub_error_type with
           | Some value -> J.str value
           | None -> J.Null ) ])

let track_external_agent_config_import_completed client input =
  record_fact client
    (custom_fact_input "ExternalAgentConfigImportCompleted" input)

let track_external_agent_config_import_failure client input =
  record_fact client
    (custom_fact_input "ExternalAgentConfigImportFailure" input)

(* track_response: six payload variants only, and the payload
   must serialize (checked against a sink upstream). *)
let response_variants =
  [ "ThreadStart"; "ThreadResume"; "ThreadFork"; "TurnStart";
    "TurnSteer"; "TurnInterrupt" ]

let track_response_inner client ~connection_id ~request_id ~response
    ~thread_originator ~serializable =
  let kind = string_or_empty (field_string "kind" response) in
  if not (List.mem kind response_variants) then false
  else if not serializable then false
  else
    record_fact client
      (fact "ClientResponse"
         [ ("connection_id", J.int connection_id);
           ("request_id", request_id); ("response", response);
           ( "thread_originator",
             match thread_originator with
             | Some value -> J.str value
             | None -> J.Null ) ])

let track_response client ~connection_id ~request_id ~response =
  track_response_inner client ~connection_id ~request_id ~response
    ~thread_originator:None ~serializable:true

let track_response_with_thread_originator client ~connection_id
    ~request_id ~response ~thread_originator =
  track_response_inner client ~connection_id ~request_id ~response
    ~thread_originator:(Some thread_originator) ~serializable:true

let track_error_response client ~connection_id ~request_id ~error
    ~error_type =
  record_fact client
    (fact "ErrorResponse"
       [ ("connection_id", J.int connection_id);
         ("request_id", request_id); ("error", error);
         ("error_type", error_type) ])

let track_server_request client ~connection_id ~request =
  record_fact client
    (fact "ServerRequest"
       [ ("connection_id", J.int connection_id);
         ("request", request) ])

let track_server_response client ~completed_at_ms ~response =
  record_fact client
    (fact "ServerResponse"
       [ ("completed_at_ms", J.int completed_at_ms);
         ("response", response) ])

let track_effective_permissions_approval_response client
    ~completed_at_ms ~request_id ~response =
  record_fact client
    (fact "EffectivePermissionsApprovalResponse"
       [ ("completed_at_ms", J.int completed_at_ms);
         ("request_id", request_id); ("response", response) ])

let track_server_request_aborted client ~completed_at_ms ~request_id =
  record_fact client
    (fact "ServerRequestAborted"
       [ ("completed_at_ms", J.int completed_at_ms);
         ("request_id", request_id) ])

(* track_notification: realtime started/closed and handoff
   items special-case first (handoff returns either way); ten
   kinds queue as Notification facts; the rest drop without
   cloning. *)
let notification_queued_kinds =
  [ "ThreadArchived"; "ThreadClosed"; "ThreadUnarchived";
    "TurnStarted"; "TurnCompleted"; "TurnDiffUpdated";
    "ItemStarted"; "ItemCompleted";
    "ItemGuardianApprovalReviewStarted";
    "ItemGuardianApprovalReviewCompleted" ]

let track_notification client notification ~now_seconds =
  let kind = string_or_empty (field_string "kind" notification) in
  match kind with
  | "ThreadRealtimeStarted" ->
      record_fact client
        (fact "RealtimeSessionStarted"
           [ ( "thread_id",
               field "thread_id" notification );
             ( "realtime_session_id",
               field "realtime_session_id" notification );
             ("started_at", J.int now_seconds) ])
  | "ThreadRealtimeClosed" ->
      record_fact client
        (fact "RealtimeSessionClosed"
           [ ("thread_id", field "thread_id" notification);
             ("closed_at", J.int now_seconds) ])
  | "ThreadRealtimeItemAdded" ->
      let item_type =
        field_string "type" (field "item" notification)
      in
      if item_type = Some "handoff_request" then
        record_fact client
          (fact "RealtimeHandoffRequested"
             [ ("thread_id", field "thread_id" notification) ])
      else false
  | _ ->
      if List.mem kind notification_queued_kinds then
        record_fact client
          (fact "Notification"
             [ ("notification", notification) ])
      else false

(* ---------- guardian session events / collab ---------- *)

(* analytics_turn: the synthetic Turn shell session events ride
   on (items not loaded, no timestamps unless overridden). *)
let analytics_turn ~turn_id ~status =
  J.obj
    [ ("id", J.str turn_id); ("clientTurnId", J.Null);
      ("rootTurnId", J.Null); ("items", J.arr []);
      ("itemsView", J.str "notLoaded"); ("status", J.str status);
      ("error", J.Null); ("startedAt", J.Null);
      ("completedAt", J.Null); ("durationMs", J.Null) ]

(* session_event_to_analytics_notification: ItemStarted/
   Completed convert through the protocol item conversion and
   must carry a tracked tool item id; TurnStarted/TurnComplete/
   TurnAborted synthesize Turn notifications (error message
   blanked, status Failed iff error present, aborted falls back
   to the event id); everything else is None so messages,
   reasoning and review content never enter the queue. *)
let session_event_to_analytics_notification ~thread_id ~event
    ~tracked_tool_item_id =
  let msg = field "msg" event in
  let kind = string_or_empty (field_string "kind" msg) in
  let notification =
    match kind with
    | "ItemStarted" | "ItemCompleted" ->
        let notif_kind =
          if kind = "ItemStarted" then "ItemStarted"
          else "ItemCompleted"
        in
        Some
          (J.obj
             [ ("kind", J.str notif_kind);
               ("threadId", field "thread_id" msg);
               ("turnId", field "turn_id" msg);
               ("item", field "item" msg) ])
    | "TurnStarted" ->
        let turn =
          with_fields
            (analytics_turn
               ~turn_id:
                 (string_or_empty (field_string "turn_id" msg))
               ~status:"inProgress")
            [ ("startedAt", field "started_at" msg);
              ("rootTurnId", field "root_turn_id" msg) ]
        in
        Some
          (J.obj
             [ ("kind", J.str "TurnStarted");
               ("threadId", J.str thread_id); ("turn", turn) ])
    | "TurnComplete" ->
        let error =
          match field "error" msg with
          | J.Null -> J.Null
          | err ->
              J.obj
                [ ("message", J.str "");
                  ("codexErrorInfo", field "codex_error_info" err);
                  ("additionalDetails", J.Null);
                  ("misalignment", J.Null) ]
        in
        let status =
          if error = J.Null then "completed" else "failed"
        in
        let turn =
          with_fields
            (analytics_turn
               ~turn_id:
                 (string_or_empty (field_string "turn_id" msg))
               ~status)
            [ ("error", error);
              ("startedAt", field "started_at" msg);
              ("completedAt", field "completed_at" msg);
              ("durationMs", field "duration_ms" msg) ]
        in
        Some
          (J.obj
             [ ("kind", J.str "TurnCompleted");
               ("threadId", J.str thread_id); ("turn", turn) ])
    | "TurnAborted" ->
        let turn_id =
          match field_string "turn_id" msg with
          | Some id -> id
          | None -> string_or_empty (field_string "id" event)
        in
        let turn =
          with_fields
            (analytics_turn ~turn_id ~status:"interrupted")
            [ ("startedAt", field "started_at" msg);
              ("completedAt", field "completed_at" msg);
              ("durationMs", field "duration_ms" msg) ]
        in
        Some
          (J.obj
             [ ("kind", J.str "TurnCompleted");
               ("threadId", J.str thread_id); ("turn", turn) ])
    | _ -> None
  in
  match notification with
  | None -> None
  | Some notif -> (
      let notif_kind =
        string_or_empty (field_string "kind" notif)
      in
      if notif_kind = "ItemStarted" || notif_kind = "ItemCompleted"
      then
        match tracked_tool_item_id (field "item" notif) with
        | Some _ -> Some notif
        | None -> None
      else Some notif)

let track_guardian_session_event client ~thread_id ~event
    ~tracked_tool_item_id ~now_seconds =
  match
    session_event_to_analytics_notification ~thread_id ~event
      ~tracked_tool_item_id
  with
  | None -> false
  | Some notification ->
      (* Notifications ride the camelCase protocol shape; the
         admission gate keys on [kind]. *)
      track_notification client notification ~now_seconds

(* track_collab_tool_call: completed item captured first, then
   a started (InProgress) / completed notification pair. *)
let track_collab_tool_call client ~turn_id ~item ~started_at_ms
    ~completed_at_ms ~now_seconds =
  let thread_id =
    string_or_empty (field_string "sender_thread_id" item)
  in
  let started_item =
    with_fields item [ ("status", J.str "inProgress") ]
  in
  let started =
    J.obj
      [ ("kind", J.str "ItemStarted");
        ("threadId", J.str thread_id); ("turnId", J.str turn_id);
        ("item", started_item);
        ("startedAtMs", J.int started_at_ms) ]
  in
  let completed =
    J.obj
      [ ("kind", J.str "ItemCompleted");
        ("threadId", J.str thread_id); ("turnId", J.str turn_id);
        ("item", item); ("startedAtMs", J.int started_at_ms);
        ("completedAtMs", J.int completed_at_ms) ]
  in
  let first = track_notification client started ~now_seconds in
  let second = track_notification client completed ~now_seconds in
  (first, second)
