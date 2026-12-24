(* Completeness deepening round 18 (2026-12-25): analytics
   reducer root supply, semantic 1:1 at 52baeae.
   Transcribes the reducer本体 round 17 left as a host record
   (Codex_provider_analytics_queue_delivery_root_semantics
   .reducer / default_reducer): analytics/src/reducer.rs state
   tables (AnalyticsReducer, ConnectionState,
   ThreadAnalyticsState + VoiceSessionWindow, ThreadMetadataState,
   RequestState, TurnState + TurnDictation + TurnToolCounts,
   ToolResponseState, PendingReviewState, ItemReviewSummary),
   ingest dispatch for Initialize / ClientRequest (TurnStart,
   TurnSteer) / ExplicitClientInterruptRequest / ErrorResponse
   (turn-steer rejection) / ServerRequest (the three approval
   kinds) / ServerResponse / EffectivePermissionsApprovalResponse
   / ServerRequestAborted / Realtime{SessionStarted,
   SessionUpdated,SessionClosed,HandoffRequested}, and the
   Custom arms SubAgentThreadStarted, Compaction, Goal,
   ModelFallback, ThreadHintStatus, McpRuntimeRefresh (pending
   queue), GuardianV2, GuardianReview, TurnResolvedConfig,
   TurnTokenUsage, TurnProfile, TurnCodexError,
   AcceptedUserInput, ImagePreparation, SkillInvoked,
   AppMentioned, AppUsed, McpToolCallElicitation, HookRun,
   PluginUsed, PluginInstallRequested, PluginStateChanged,
   PluginInstallFailed, PluginMeasurements,
   ExternalAgentConfigImport{Completed,Failure}; plus
   record_tool_event / flush_pending_tool_events / flush /
   flush_thread, emit_review_event / record_item_review_summary,
   emit_turn_steer_event, thread_context ladder with the
   verbatim missing-context warning, voice-session windows,
   plugin-measurement validation, skill-id hashing, and the
   events.rs metadata constructors those arms ride on
   (codex_app_metadata, codex_plugin_metadata,
   codex_plugin_used_metadata, codex_hook_run_metadata,
   codex_plugin_install_requested_metadata,
   codex_compaction_event_params, codex_goal_event_params,
   subagent_thread_started_event_request).

   The reducer is a real state machine over the JSON boundary:
   facts arrive as {"fact": <AnalyticsFact variant>, ...} (Custom
   nests {"custom": <CustomAnalyticsFact variant>}), events leave
   as wire TrackEventRequest JSON.  Bounds are upstream's:
   256 pending turns (oldest discarded with its tool/review/
   elicitation state), 256 pending tool events per (thread,turn)
   (oldest emitted on overflow), 256 pending MCP elicitation
   classifications (dedupe by key, oldest expired with the
   verbatim warning), 256 pending MCP runtime refreshes, 16
   recent voice-session windows, 100 plugin-measurement rows /
   8 dimensions / 64-byte identifiers.  Context resolution walks
   parent_thread_id ancestors exactly as upstream; a missing
   context drops the event with the verbatim warn record.
   queue_reducer adapts the state machine onto the round-17
   queue host record, so the queue worker now rides on the real
   reducer when the root hands it down; injected reducers and
   default_reducer keep precedence/unchanged behaviour.

   Still host-side (next rounds): ClientResponse /
   ingest_response, Notification / ingest_notification (turn and
   tool-item lifecycle, maybe_emit_turn_event, accepted lines),
   and the ArtifactOperation / CodeModeToolCall / ControlToolCall
   custom arms; those fact variants ingest as no-ops here rather
   than through a generic engine.  Wire spellings are reused
   from Codex_analytics_events_traces, SHA-1 from
   Codex_encoding_utilities, originator resolution from
   Codex_provider_login_root_supply_semantics, runtime metadata
   from the round-17 module.  Copy complete first; literals
   verbatim. *)

module J = Codex_json
module T = Codex_analytics_events_traces
module Q = Codex_provider_analytics_queue_delivery_root_semantics
module L = Codex_provider_login_root_supply_semantics
module E = Codex_encoding_utilities

let registry_count = 42
let codex_provider_analytics_reducer_root_registry_count = registry_count

let max_tool_response_entries = 256
let max_recent_voice_session_windows = 16
let max_plugin_measurements_per_batch = 100
let max_plugin_measurement_dimensions = 8
let max_plugin_measurement_identifier_bytes = 64
let max_pending_turns = 256
let max_pending_mcp_runtime_refreshes = 256
let sandbox_retry_approval_prefix = "sandbox-retry:"

(* ---------- JSON boundary helpers ---------- *)

let field key json = match J.get key json with Some v -> v | None -> J.null
let str_field key json = match J.get_string key json with Some s -> s | None -> ""
let opt_str_field key json = J.get_string key json
let bool_field key json = match J.get_bool key json with Some b -> b | None -> false

let int64_field key json =
  match J.get_int64 key json with Some n -> n | None -> 0L

let opt_int64_field key json = J.get_int64 key json

let list_field key json =
  match J.get_list key json with Some xs -> xs | None -> []

let opt_json = function Some v -> v | None -> J.null
let opt_str_json = function Some s -> J.str s | None -> J.null
let opt_int64_json = function Some n -> J.int64 n | None -> J.null
let opt_bool_json = function Some b -> J.bool b | None -> J.null

(* serde Option fields at this boundary: present value or null,
   except where upstream skip_serializing_if drops the key. *)
let set_field key value = function
  | J.Obj fields ->
      J.obj
        (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields
        |> fun fields ->
        if List.mem_assoc key fields then fields else fields @ [ (key, value) ])
  | other -> other

let wire table variant =
  match T.wire_spelling table variant with Some w -> w | None -> variant

let now_unix_seconds () = Int64.of_float (Unix.time ())
let now_unix_millis () = Int64.of_float (Unix.gettimeofday () *. 1000.0)

(* option_i64_to_u64: negative timestamps do not convert. *)
let option_i64_to_u64 = function
  | Some n when n >= 0L -> Some n
  | _ -> None

let observed_duration_ms started_at_ms completed_at_ms =
  if completed_at_ms >= started_at_ms then
    Some (Int64.sub completed_at_ms started_at_ms)
  else None

let user_review_id request_id = "user:" ^ request_id

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---------- plugin measurement validation ---------- *)

let valid_plugin_measurement_identifier value =
  String.length value > 0
  && value.[0] >= 'a' && value.[0] <= 'z'
  && String.length value <= max_plugin_measurement_identifier_bytes
  &&
  let ok = ref true in
  for i = 1 to String.length value - 1 do
    let c = value.[i] in
    if not ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_') then
      ok := false
  done;
  !ok

let valid_plugin_measurement_row row =
  let number_ok =
    match field "number_value" row with
    | J.Num text -> (
        match float_of_string_opt text with
        | Some f -> Float.is_finite f
        | None -> false)
    | _ -> false
  in
  let dimensions = list_field "dimensions" row in
  number_ok
  && valid_plugin_measurement_identifier (str_field "measurement_name" row)
  && List.length dimensions <= max_plugin_measurement_dimensions
  && List.for_all
       (fun pair ->
         match pair with
         | J.Arr [ J.Str name; J.Str value ] ->
             valid_plugin_measurement_identifier name
             && valid_plugin_measurement_identifier value
         | _ -> false)
       dimensions

(* ---------- state tables ---------- *)

type connection_state = {
  app_server_client : J.t;
  runtime : J.t;
}

type voice_session_window = {
  mutable session_id : string option;
  started_at : int64;
  mutable closed_at : int64 option;
}

type thread_metadata_state = {
  session_id : string;
  thread_source : J.t;
  initialization_mode : J.t;
  subagent_source : string option;
  parent_thread_id : string option;
}

type thread_state = {
  mutable connection_id : int64 option;
  mutable metadata : thread_metadata_state option;
  mutable originator : string option;
  mutable active_voice_session : voice_session_window option;
  recent_voice_sessions : voice_session_window Queue.t;
  mutable active_turn_id : string option;
  pending_voice_handoffs : string option Queue.t;
}

let default_thread_state () =
  { connection_id = None;
    metadata = None;
    originator = None;
    active_voice_session = None;
    recent_voice_sessions = Queue.create ();
    active_turn_id = None;
    pending_voice_handoffs = Queue.create () }

(* app_server_client: the thread originator, when set, replaces
   product_client_id on the connection's client metadata. *)
let app_server_client thread connection =
  match thread.originator with
  | Some originator ->
      set_field "product_client_id" (J.str originator)
        connection.app_server_client
  | None -> connection.app_server_client

let active_voice_session_id thread =
  match thread.active_voice_session with
  | Some session -> session.session_id
  | None -> None

let voice_session_id_at thread timestamp =
  let windows =
    (match thread.active_voice_session with
     | Some session -> [ session ]
     | None -> [])
    @ List.rev (Queue.fold (fun acc s -> s :: acc) [] thread.recent_voice_sessions)
  in
  match
    List.find_opt
      (fun session ->
        session.started_at <= timestamp
        &&
        match session.closed_at with
        | None -> true
        | Some closed_at -> timestamp <= closed_at)
      windows
  with
  | Some session -> session.session_id
  | None -> None

type request_state =
  | Turn_start of { thread_id : string; num_input_images : int }
  | Turn_steer of {
      thread_id : string;
      expected_turn_id : string;
      num_input_images : int;
      created_at : int64;
    }
  | Explicit_client_interrupt of { turn_id : string; requested_at_ms : int64 }

type turn_dictation = No_user_input | Unknown | Known of bool

type turn_tool_counts = {
  mutable total : int;
  mutable shell_command : int;
  mutable file_change : int;
  mutable mcp_tool_call : int;
  mutable dynamic_tool_call : int;
  mutable subagent_tool_call : int;
  subagent_tool_call_ids : (string, unit) Hashtbl.t;
  mutable web_search : int;
  mutable image_generation : int;
}

let default_tool_counts () =
  { total = 0;
    shell_command = 0;
    file_change = 0;
    mcp_tool_call = 0;
    dynamic_tool_call = 0;
    subagent_tool_call = 0;
    subagent_tool_call_ids = Hashtbl.create 8;
    web_search = 0;
    image_generation = 0 }

(* TurnToolCounts::record over the ThreadItemPayload variant tag. *)
let record_tool_count counts item =
  let variant = str_field "type" item in
  let counted =
    match variant with
    | "commandExecution" ->
        counts.shell_command <- counts.shell_command + 1;
        true
    | "fileChange" ->
        counts.file_change <- counts.file_change + 1;
        true
    | "mcpToolCall" ->
        counts.mcp_tool_call <- counts.mcp_tool_call + 1;
        true
    | "dynamicToolCall" ->
        counts.dynamic_tool_call <- counts.dynamic_tool_call + 1;
        true
    | "subAgentActivity" when str_field "kind" item = "completed" -> false
    | "collabAgentToolCall" | "subAgentActivity" ->
        let id = str_field "id" item in
        if Hashtbl.mem counts.subagent_tool_call_ids id then false
        else begin
          Hashtbl.replace counts.subagent_tool_call_ids id ();
          counts.subagent_tool_call <- counts.subagent_tool_call + 1;
          true
        end
    | "webSearch" ->
        counts.web_search <- counts.web_search + 1;
        true
    | "imageGeneration" ->
        counts.image_generation <- counts.image_generation + 1;
        true
    | _ -> false
  in
  if counted then counts.total <- counts.total + 1

type turn_state = {
  mutable connection_id : int64 option;
  mutable initiating_connection_id : int64 option;
  mutable thread_id : string option;
  mutable voice_session_id : string option;
  mutable num_input_images : int option;
  mutable image_preparations : J.t list;
  mutable resolved_config : J.t option;
  mutable started_at : int64 option;
  mutable token_usage : J.t option;
  mutable profile : J.t option;
  mutable completed : J.t option;
  mutable explicit_client_interrupt_requested_at_ms : int64 option;
  mutable codex_error : J.t option;
  mutable latest_diff : string option;
  mutable steer_count : int;
  mutable dictation : turn_dictation;
  tool_counts : turn_tool_counts;
  completed_cua_tool_item_ids : (string, unit) Hashtbl.t;
  resource_skill_invocations : (string, unit) Hashtbl.t;
  mutable turn_event_emitted : bool;
}

let default_turn_state () =
  { connection_id = None;
    initiating_connection_id = None;
    thread_id = None;
    voice_session_id = None;
    num_input_images = None;
    image_preparations = [];
    resolved_config = None;
    started_at = None;
    token_usage = None;
    profile = None;
    completed = None;
    explicit_client_interrupt_requested_at_ms = None;
    codex_error = None;
    latest_diff = None;
    steer_count = 0;
    dictation = No_user_input;
    tool_counts = default_tool_counts ();
    completed_cua_tool_item_ids = Hashtbl.create 8;
    resource_skill_invocations = Hashtbl.create 8;
    turn_event_emitted = false }

type tool_item_key = { thread_id : string; turn_id : string; item_id : string }

type tool_response_state = {
  response_ids_by_call_id : (string, string) Hashtbl.t;
  cell_ids_by_child_call_id : (string, string) Hashtbl.t;
  pending_tool_events : J.t Queue.t;
}

let default_tool_response_state () =
  { response_ids_by_call_id = Hashtbl.create 8;
    cell_ids_by_child_call_id = Hashtbl.create 8;
    pending_tool_events = Queue.create () }

type pending_review_state = {
  thread_id : string;
  turn_id : string;
  item_id : string option;
  review_id : string;
  subject_kind : string;
  subject_name : string;
  trigger : string;
  started_at_ms : int64;
  requested_additional_permissions : bool;
  requested_network_access : bool;
}

type item_review_summary = {
  mutable review_count : int64;
  mutable guardian_review_count : int64;
  mutable user_review_count : int64;
  mutable final_approval_outcome : string option;
  mutable requested_additional_permissions : bool;
  mutable requested_network_access : bool;
}

let default_item_review_summary () =
  { review_count = 0L;
    guardian_review_count = 0L;
    user_review_count = 0L;
    final_approval_outcome = None;
    requested_additional_permissions = false;
    requested_network_access = false }

type drop_site = {
  event_name : string;
  thread_id : string;
  turn_id : string option;
  review_id : string option;
  item_id : string option;
}

let drop_site event_name thread_id turn_id review_id item_id =
  { event_name; thread_id; turn_id; review_id; item_id }

type missing_context =
  | Thread_connection
  | Turn_connection
  | Connection of int64
  | Thread_metadata

type reducer = {
  requests : (int64 * string, request_state) Hashtbl.t;
  turns : (string, turn_state) Hashtbl.t;
  turn_order : string Queue.t;
  connections : (int64, connection_state) Hashtbl.t;
  threads : (string, thread_state) Hashtbl.t;
  tool_items_started_at_ms : (tool_item_key, int64 * J.t) Hashtbl.t;
  tool_response_states : (string * string, tool_response_state) Hashtbl.t;
  code_mode_cells : (string, (string, J.t) Hashtbl.t) Hashtbl.t;
  pending_reviews : (string, pending_review_state) Hashtbl.t;
  item_review_summaries : (tool_item_key, item_review_summary) Hashtbl.t;
  pending_mcp_tool_elicitations : (tool_item_key * string) Queue.t;
  pending_mcp_runtime_refreshes : J.t Queue.t;
  sink : Q.log_sink;
  originator_value : string;
}

let create ?originator () =
  let originator_value =
    match originator with
    | Some value -> value
    | None ->
        let resolution =
          L.get_originator_value
            ~env_override:
              (Sys.getenv_opt L.codex_internal_originator_override_env_var)
            ~provided:None
        in
        resolution.L.resolved_originator.L.originator_value
  in
  { requests = Hashtbl.create 16;
    turns = Hashtbl.create 16;
    turn_order = Queue.create ();
    connections = Hashtbl.create 8;
    threads = Hashtbl.create 16;
    tool_items_started_at_ms = Hashtbl.create 16;
    tool_response_states = Hashtbl.create 16;
    code_mode_cells = Hashtbl.create 8;
    pending_reviews = Hashtbl.create 8;
    item_review_summaries = Hashtbl.create 8;
    pending_mcp_tool_elicitations = Queue.create ();
    pending_mcp_runtime_refreshes = Queue.create ();
    sink = Q.make_log_sink ();
    originator_value }

let log_lines reducer = Q.log_lines reducer.sink
let log_line reducer line = Q.log_line reducer.sink line

(* warn_missing_analytics_context: verbatim structured record. *)
let warn_missing_analytics_context reducer site missing =
  let missing_context, connection_id =
    match missing with
    | Thread_connection -> ("thread_connection", None)
    | Turn_connection -> ("turn_connection", None)
    | Connection id -> ("connection", Some id)
    | Thread_metadata -> ("thread_metadata", None)
  in
  log_line reducer
    (J.to_string
       (J.obj
          [ ("level", J.str "WARN");
            ("thread_id", J.str site.thread_id);
            ("turn_id", opt_str_json site.turn_id);
            ("review_id", opt_str_json site.review_id);
            ("item_id", opt_str_json site.item_id);
            ("missing_context", J.str missing_context);
            ("connection_id", opt_int64_json connection_id);
            ( "message",
              J.str
                (Printf.sprintf
                   "dropping %s analytics event: missing analytics context"
                   site.event_name) ) ]))

(* ---------- turn table bounds ---------- *)

let discard_turn reducer turn_id =
  Hashtbl.remove reducer.turns turn_id;
  let retain_keys table keep =
    Hashtbl.filter_map_inplace
      (fun key value -> if keep key then Some value else None)
      table
  in
  retain_keys reducer.tool_items_started_at_ms (fun (key : tool_item_key) ->
      key.turn_id <> turn_id);
  retain_keys reducer.tool_response_states (fun (_, pending_turn_id) ->
      pending_turn_id <> turn_id);
  Hashtbl.filter_map_inplace
    (fun _ (review : pending_review_state) ->
       if review.turn_id <> turn_id then Some review else None)
    reducer.pending_reviews;
  retain_keys reducer.item_review_summaries (fun (key : tool_item_key) ->
      key.turn_id <> turn_id);
  let kept = Queue.create () in
  Queue.iter
    (fun ((key : tool_item_key), kind) ->
      if key.turn_id <> turn_id then Queue.add (key, kind) kept)
    reducer.pending_mcp_tool_elicitations;
  Queue.clear reducer.pending_mcp_tool_elicitations;
  Queue.transfer kept reducer.pending_mcp_tool_elicitations

let turn_state reducer turn_id =
  match Hashtbl.find_opt reducer.turns turn_id with
  | Some state -> state
  | None ->
      (* Remove stale ordering entries before evicting the
         oldest retained turn. *)
      let kept = Queue.create () in
      Queue.iter
        (fun id ->
          if Hashtbl.mem reducer.turns id then Queue.add id kept)
        reducer.turn_order;
      Queue.clear reducer.turn_order;
      Queue.transfer kept reducer.turn_order;
      if Hashtbl.length reducer.turns >= max_pending_turns then
        (match Queue.take_opt reducer.turn_order with
         | Some oldest -> discard_turn reducer oldest
         | None -> ());
      Queue.add turn_id reducer.turn_order;
      let state = default_turn_state () in
      Hashtbl.replace reducer.turns turn_id state;
      state

let thread_entry reducer thread_id =
  match Hashtbl.find_opt reducer.threads thread_id with
  | Some thread -> thread
  | None ->
      let thread = default_thread_state () in
      Hashtbl.replace reducer.threads thread_id thread;
      thread

(* ---------- context resolution ---------- *)

(* thread_connection_id: resolve the parent connection lazily
   when a subagent fact arrives first; ancestor links cannot
   cycle upstream, the visited bound is belt-and-braces here. *)
let thread_connection_id reducer thread_id =
  let rec walk visited thread_id =
    if List.mem thread_id visited then None
    else
      match Hashtbl.find_opt reducer.threads thread_id with
      | None -> None
      | Some thread -> (
          match thread.connection_id with
          | Some _ as id -> id
          | None -> (
              match thread.metadata with
              | None -> None
              | Some metadata -> (
                  match metadata.parent_thread_id with
                  | None -> None
                  | Some parent -> walk (thread_id :: visited) parent)))
  in
  walk [] thread_id

let thread_context reducer thread_id turn_connection_id =
  let connection_id =
    match turn_connection_id with
    | Some _ as id -> id
    | None -> thread_connection_id reducer thread_id
  in
  match connection_id with
  | None -> Error Thread_connection
  | Some connection_id -> (
      match Hashtbl.find_opt reducer.connections connection_id with
      | None -> Error (Connection connection_id)
      | Some connection -> (
          match Hashtbl.find_opt reducer.threads thread_id with
          | None -> Error Thread_metadata
          | Some thread -> (
              match thread.metadata with
              | None -> Error Thread_metadata
              | Some metadata -> Ok (connection, thread, metadata))))

let context_or_warn reducer site turn_connection_id =
  match thread_context reducer site.thread_id turn_connection_id with
  | Ok context -> Some context
  | Error missing ->
      warn_missing_analytics_context reducer site missing;
      None

let thread_context_or_warn reducer site = context_or_warn reducer site None

(* Shared event_params prefix for context-bound events. *)
let context_params connection thread metadata =
  [ ("session_id", J.str metadata.session_id);
    ("app_server_client", app_server_client thread connection);
    ("runtime", connection.runtime);
    ("thread_source", metadata.thread_source);
    ("subagent_source", opt_str_json metadata.subagent_source);
    ("parent_thread_id", opt_str_json metadata.parent_thread_id) ]

let event event_type params =
  J.obj [ ("event_type", J.str event_type); ("event_params", J.obj params) ]

(* ---------- events.rs metadata constructors ---------- *)

let turn_trigger_of tracking =
  match J.get "turn_metadata" tracking with
  | Some metadata -> field "turn_trigger" metadata
  | None -> J.null

(* codex_app_metadata *)
let codex_app_metadata tracking app =
  J.obj
    [ ("turn_trigger", turn_trigger_of tracking);
      ("connector_id", field "connector_id" app);
      ("thread_id", J.str (str_field "thread_id" tracking));
      ("turn_id", J.str (str_field "turn_id" tracking));
      ("app_name", field "app_name" app);
      ("product_client_id", J.str (str_field "product_client_id" tracking));
      ("invoke_type", field "invocation_type" app);
      ("model_slug", J.str (str_field "model_slug" tracking)) ]

(* codex_plugin_metadata_with_product_client_id: PluginId::as_key
   is "plugin_name@marketplace_name" at this boundary the fact
   carries plugin_id as that key string or as the structured
   {plugin_name, marketplace_name} pair. *)
let plugin_id_parts plugin =
  match J.get "plugin_id" plugin with
  | Some (J.Str key) -> (
      match String.rindex_opt key '@' with
      | Some at ->
          ( Some key,
            Some (String.sub key 0 at),
            Some
              (String.sub key (at + 1) (String.length key - at - 1)) )
      | None -> (Some key, Some key, None))
  | Some structured ->
      let name = opt_str_field "plugin_name" structured in
      let marketplace = opt_str_field "marketplace_name" structured in
      let key =
        match (name, marketplace) with
        | Some name, Some marketplace -> Some (name ^ "@" ^ marketplace)
        | _ -> None
      in
      (key, name, marketplace)
  | None -> (None, None, None)

let codex_plugin_metadata_with_product_client_id plugin product_client_id =
  let key, plugin_name, marketplace_name = plugin_id_parts plugin in
  let summary = J.get "capability_summary" plugin in
  let summary_field name =
    match summary with Some s -> field name s | None -> J.null
  in
  J.obj
    [ ( "install_telemetry",
        match J.get "install_telemetry" plugin with
        | Some telemetry -> telemetry
        | None -> J.obj [] );
      ("plugin_id", opt_str_json key);
      ("remote_plugin_id", field "remote_plugin_id" plugin);
      ("plugin_name", opt_str_json plugin_name);
      ("marketplace_name", opt_str_json marketplace_name);
      ("has_skills", summary_field "has_skills");
      ( "mcp_server_count",
        match summary with
        | Some s -> J.int (List.length (list_field "mcp_server_names" s))
        | None -> J.null );
      ( "connector_ids",
        match summary with
        | Some s -> field "app_connector_ids" s
        | None -> J.null );
      ("product_client_id", J.str product_client_id) ]

let codex_plugin_metadata reducer plugin =
  codex_plugin_metadata_with_product_client_id plugin reducer.originator_value

(* codex_plugin_used_metadata *)
let codex_plugin_used_metadata tracking plugin =
  let mcp_server_names =
    match J.get "capability_summary" plugin with
    | Some summary -> field "mcp_server_names" summary
    | None -> J.null
  in
  J.obj
    [ ("turn_trigger", turn_trigger_of tracking);
      ( "plugin",
        codex_plugin_metadata_with_product_client_id plugin
          (str_field "product_client_id" tracking) );
      ("mcp_server_names", mcp_server_names);
      ("thread_id", J.str (str_field "thread_id" tracking));
      ("turn_id", J.str (str_field "turn_id" tracking));
      ("model_slug", J.str (str_field "model_slug" tracking)) ]

let analytics_hook_event_name = function
  | "PreToolUse" | "PermissionRequest" | "PostToolUse" | "PreCompact"
  | "PostCompact" | "PreModelRequest" | "PostModelRequest" | "SessionStart"
  | "SessionEnd" | "UserPromptSubmit" | "SubagentStart" | "SubagentStop"
  | "Stop" | "Interrupt" as name ->
      name
  | other -> other

let analytics_hook_source = function
  | "System" -> "system"
  | "User" -> "user"
  | "Project" -> "project"
  | "Mdm" -> "mdm"
  | "SessionFlags" -> "session_flags"
  | "Plugin" -> "plugin"
  | "CloudRequirements" -> "cloud_requirements"
  | "CloudManagedConfig" -> "cloud_managed_config"
  | "LegacyManagedConfigFile" -> "legacy_managed_config_file"
  | "LegacyManagedConfigMdm" -> "legacy_managed_config_mdm"
  | "Unknown" -> "unknown"
  | other -> other

(* analytics_hook_status: Running is normalized defensively. *)
let analytics_hook_status = function "Running" -> "failed" | other -> other

(* codex_hook_run_metadata *)
let codex_hook_run_metadata tracking hook =
  J.obj
    [ ("turn_trigger", turn_trigger_of tracking);
      ("thread_id", J.str (str_field "thread_id" tracking));
      ("turn_id", J.str (str_field "turn_id" tracking));
      ("product_client_id", J.str (str_field "product_client_id" tracking));
      ("model_slug", J.str (str_field "model_slug" tracking));
      ( "hook_name",
        J.str (analytics_hook_event_name (str_field "event_name" hook)) );
      ("hook_source", J.str (analytics_hook_source (str_field "hook_source" hook)));
      ("handler_type", field "handler_type" hook);
      ("execution_mode", field "execution_mode" hook);
      ("status", J.str (analytics_hook_status (str_field "status" hook))) ]

(* codex_plugin_install_requested_metadata *)
let codex_plugin_install_requested_metadata reducer tracking request =
  J.obj
    [ ("suggestion_id", field "suggestion_id" request);
      ( "plugins",
        J.arr
          (List.map
             (fun plugin ->
               J.obj
                 [ ("plugin_id", field "plugin_id" plugin);
                   ("remote_plugin_id", field "remote_plugin_id" plugin);
                   ("plugin_name", field "plugin_name" plugin);
                   ("connector_ids", field "connector_ids" plugin) ])
             (list_field "plugins" request)) );
      ("source", field "source" request);
      ("thread_id", J.str (str_field "thread_id" tracking));
      ("turn_id", J.str (str_field "turn_id" tracking));
      ("model_slug", J.str (str_field "model_slug" tracking));
      ("product_client_id", J.str reducer.originator_value) ]

(* ---------- voice sessions ---------- *)

let close_voice_session reducer thread_id closed_at =
  match Hashtbl.find_opt reducer.threads thread_id with
  | None -> ()
  | Some thread -> (
      match thread.active_voice_session with
      | None -> ()
      | Some session ->
          thread.active_voice_session <- None;
          session.closed_at <- Some closed_at;
          if session.session_id <> None then begin
            if Queue.length thread.recent_voice_sessions
               >= max_recent_voice_session_windows
            then ignore (Queue.take_opt thread.recent_voice_sessions);
            Queue.add session thread.recent_voice_sessions
          end)

let non_empty = function Some "" -> None | other -> other

let set_active_voice_session_id reducer thread_id realtime_session_id =
  let thread = thread_entry reducer thread_id in
  let realtime_session_id = non_empty realtime_session_id in
  match thread.active_voice_session with
  | None -> ()
  | Some session ->
      session.session_id <- realtime_session_id;
      (match thread.active_turn_id with
       | Some turn_id ->
           (turn_state reducer turn_id).voice_session_id <- realtime_session_id
       | None -> ())

let start_voice_session reducer thread_id realtime_session_id started_at =
  close_voice_session reducer thread_id started_at;
  let realtime_session_id = non_empty realtime_session_id in
  let thread = thread_entry reducer thread_id in
  thread.active_voice_session <-
    Some { session_id = realtime_session_id; started_at; closed_at = None };
  match thread.active_turn_id with
  | Some turn_id ->
      (turn_state reducer turn_id).voice_session_id <- realtime_session_id
  | None -> ()

(* ---------- tool-event pending queue + flush ---------- *)

type tool_event_emission = Immediate_unless_correlated | Await_response

(* tool_event_base_mut: only tool-item events carry a base; at
   this boundary that is event_params with a tool_event_type. *)
let tool_event_base event_json =
  match J.get "event_params" event_json with
  | Some params when J.get "tool_event_type" params <> None -> Some params
  | _ -> None

let record_tool_event reducer ~thread_id ~turn_id ~turn_metadata event_json
    emission =
  match tool_event_base event_json with
  | None -> [ event_json ]
  | Some _ ->
      let root_turn_id =
        match turn_metadata with
        | Some metadata -> field "root_turn_id" metadata
        | None -> J.null
      in
      let turn_trigger =
        match turn_metadata with
        | Some metadata -> field "turn_trigger" metadata
        | None -> J.null
      in
      let params = field "event_params" event_json in
      let params = set_field "root_turn_id" root_turn_id params in
      let params = set_field "turn_trigger" turn_trigger params in
      let event_json = set_field "event_params" params event_json in
      let key = (thread_id, turn_id) in
      let state =
        match Hashtbl.find_opt reducer.tool_response_states key with
        | Some state -> state
        | None ->
            let state = default_tool_response_state () in
            Hashtbl.replace reducer.tool_response_states key state;
            state
      in
      let correlated =
        J.get_string "cell_id" params <> None
        || J.get_string "originating_response_id" params <> None
      in
      if emission = Immediate_unless_correlated && not correlated then
        [ event_json ]
      else begin
        let emitted =
          if Queue.length state.pending_tool_events
             = max_tool_response_entries
          then
            match Queue.take_opt state.pending_tool_events with
            | Some oldest -> [ oldest ]
            | None -> []
          else []
        in
        Queue.add event_json state.pending_tool_events;
        emitted
      end

let flush_pending_tool_events reducer thread_id turn_id =
  let key = (thread_id, turn_id) in
  let events =
    match Hashtbl.find_opt reducer.tool_response_states key with
    | None -> []
    | Some state ->
        Hashtbl.remove reducer.tool_response_states key;
        Queue.fold (fun acc e -> e :: acc) [] state.pending_tool_events
        |> List.rev
  in
  (match Hashtbl.find_opt reducer.code_mode_cells thread_id with
   | None -> ()
   | Some cells ->
       Hashtbl.filter_map_inplace
         (fun _ cell ->
           if J.get_string "closed_in_turn_id" cell = Some turn_id then None
           else Some cell)
         cells;
       if Hashtbl.length cells = 0 then
         Hashtbl.remove reducer.code_mode_cells thread_id);
  events

let flush reducer =
  Hashtbl.fold
    (fun _ state acc ->
      let drained =
        Queue.fold (fun acc e -> e :: acc) [] state.pending_tool_events
        |> List.rev
      in
      Queue.clear state.pending_tool_events;
      acc @ drained)
    reducer.tool_response_states []

let flush_thread reducer thread_id =
  Hashtbl.fold
    (fun (pending_thread_id, _) state acc ->
      if pending_thread_id <> thread_id then acc
      else begin
        let drained =
          Queue.fold (fun acc e -> e :: acc) [] state.pending_tool_events
          |> List.rev
        in
        Queue.clear state.pending_tool_events;
        acc @ drained
      end)
    reducer.tool_response_states []

(* ---------- review emission ---------- *)

let final_approval_outcome reviewer status resolution =
  match (reviewer, status, resolution) with
  | "Guardian", "Approved", _ -> "guardian_approved"
  | "Guardian", "Denied", _ -> "guardian_denied"
  | "Guardian", _, _ -> "guardian_aborted"
  | "User", "Approved", "SessionApproval" -> "user_approved_for_session"
  | "User", "Approved", _ -> "user_approved"
  | "User", "Denied", _ -> "user_denied"
  | _ -> "user_aborted"

let record_item_review_summary reducer key reviewer status resolution
    (review : pending_review_state) =
  let summary =
    match Hashtbl.find_opt reducer.item_review_summaries key with
    | Some summary -> summary
    | None ->
        let summary = default_item_review_summary () in
        Hashtbl.replace reducer.item_review_summaries key summary;
        summary
  in
  summary.review_count <- Int64.succ summary.review_count;
  (match reviewer with
   | "Guardian" ->
       summary.guardian_review_count <-
         Int64.succ summary.guardian_review_count
   | _ -> summary.user_review_count <- Int64.succ summary.user_review_count);
  summary.final_approval_outcome <-
    Some (final_approval_outcome reviewer status resolution);
  summary.requested_additional_permissions <-
    summary.requested_additional_permissions
    || review.requested_additional_permissions;
  summary.requested_network_access <-
    summary.requested_network_access || review.requested_network_access

let emit_review_event reducer (review : pending_review_state) reviewer status
    resolution completed_at_ms =
  (* item_review_summary_key: only command/file-change/MCP
     subjects feed the per-item summary. *)
  (match review.item_id with
   | Some item_id
     when List.mem review.subject_kind
            [ "CommandExecution"; "FileChange"; "McpToolCall" ] ->
       record_item_review_summary reducer
         { thread_id = review.thread_id;
           turn_id = review.turn_id;
           item_id }
         reviewer status resolution review
   | Some _ | None -> ());
  let site =
    drop_site "review" review.thread_id (Some review.turn_id)
      (Some review.review_id) review.item_id
  in
  match thread_context_or_warn reducer site with
  | None -> []
  | Some (connection, thread, metadata) ->
      [ event "codex_review_event"
          ([ ("thread_id", J.str review.thread_id);
             ("turn_id", J.str review.turn_id);
             ("item_id", opt_str_json review.item_id);
             ("review_id", J.str review.review_id);
             ("app_server_client", app_server_client thread connection);
             ("runtime", connection.runtime);
             ("thread_source", metadata.thread_source);
             ("subagent_source", opt_str_json metadata.subagent_source);
             ("parent_thread_id", opt_str_json metadata.parent_thread_id);
             ( "subject_kind",
               J.str (wire T.review_subject_kind_wire review.subject_kind) );
             ("subject_name", J.str review.subject_name);
             ("reviewer", J.str (wire T.reviewer_wire reviewer));
             ("trigger", J.str (wire T.review_trigger_wire review.trigger));
             ("status", J.str (wire T.review_status_wire status));
             ( "resolution",
               J.str (wire T.review_resolution_wire resolution) );
             ("started_at_ms", J.int64 review.started_at_ms);
             ("completed_at_ms", J.int64 completed_at_ms);
             ( "duration_ms",
               opt_int64_json
                 (observed_duration_ms review.started_at_ms completed_at_ms) )
           ]) ]

let command_execution_review_result decision =
  match str_field "decision" decision with
  | "accept" -> ("Approved", "None")
  | "acceptForSession" -> ("Approved", "SessionApproval")
  | "acceptWithExecpolicyAmendment" -> ("Approved", "ExecPolicyAmendment")
  | "applyNetworkPolicyAmendment" -> (
      let amendment = field "networkPolicyAmendment" decision in
      match str_field "action" amendment with
      | "deny" -> ("Denied", "NetworkPolicyAmendment")
      | _ -> ("Approved", "NetworkPolicyAmendment"))
  | "decline" -> ("Denied", "None")
  | _ -> ("Aborted", "None")

let file_change_review_result decision =
  match str_field "decision" decision with
  | "accept" -> ("Approved", "None")
  | "acceptForSession" -> ("Approved", "SessionApproval")
  | "decline" -> ("Denied", "None")
  | _ -> ("Aborted", "None")

let effective_permissions_review_result response =
  let permissions = field "permissions" response in
  let empty =
    match permissions with J.Obj [] -> true | J.Null -> true | _ -> false
  in
  if empty then ("Denied", "None")
  else
    match str_field "scope" response with
    | "session" -> ("Approved", "SessionApproval")
    | _ -> ("Approved", "None")

let guardian_review_result = function
  | "inProgress" -> None
  | "approved" -> Some ("Approved", "None")
  | "denied" -> Some ("Denied", "None")
  | "timedOut" -> Some ("TimedOut", "None")
  | "aborted" -> Some ("Aborted", "None")
  | _ -> None

(* ---------- turn steer emission ---------- *)

let emit_turn_steer_event reducer connection_id pending accepted_turn_id result
    rejection_reason =
  match pending with
  | Turn_steer { thread_id; expected_turn_id; num_input_images; created_at } ->
      (match Hashtbl.find_opt reducer.connections connection_id with
       | None -> []
       | Some connection -> (
           let site = drop_site "turn steer" thread_id None None None in
           match Hashtbl.find_opt reducer.threads thread_id with
           | None ->
               warn_missing_analytics_context reducer site Thread_metadata;
               []
           | Some thread -> (
               match thread.metadata with
               | None ->
                   warn_missing_analytics_context reducer site Thread_metadata;
                   []
               | Some metadata ->
                   [ event "codex_turn_steer_event"
                       [ ("thread_id", J.str thread_id);
                         ("session_id", J.str metadata.session_id);
                         ("expected_turn_id", J.str expected_turn_id);
                         ("accepted_turn_id", opt_str_json accepted_turn_id);
                         ( "app_server_client",
                           app_server_client thread connection );
                         ("runtime", connection.runtime);
                         ("thread_source", metadata.thread_source);
                         ( "subagent_source",
                           opt_str_json metadata.subagent_source );
                         ( "parent_thread_id",
                           opt_str_json metadata.parent_thread_id );
                         ("num_input_images", J.int num_input_images);
                         ( "result",
                           J.str (wire T.turn_steer_result_wire result) );
                         ( "rejection_reason",
                           match rejection_reason with
                           | Some reason ->
                               J.str
                                 (wire T.turn_steer_rejection_reason_wire
                                    reason)
                           | None -> J.null );
                         ("created_at", J.int64 created_at) ] ])))
  | _ -> []

(* rejection_reason_from_error_type over the AnalyticsJsonRpcError
   JSON: {"kind":"TurnSteer"|"Input","error":<variant>}. *)
let rejection_reason_from_error_type error_type =
  match error_type with
  | Some error -> opt_str_field "error" error
  | None -> None

let num_input_images input =
  List.fold_left
    (fun count item ->
      match str_field "type" item with
      | "image" | "localImage" -> count + 1
      | _ -> count)
    0 input

(* ---------- initialize / subagent / mcp refresh ---------- *)

let ingest_initialize reducer fact =
  let params = field "params" fact in
  let client_info = field "clientInfo" params in
  let experimental =
    match J.get "capabilities" params with
    | Some capabilities -> field "experimentalApi" capabilities
    | None -> J.null
  in
  Hashtbl.replace reducer.connections
    (int64_field "connection_id" fact)
    { app_server_client =
        J.obj
          [ ("product_client_id", field "product_client_id" fact);
            ("client_name", field "name" client_info);
            ("client_version", field "version" client_info);
            ("rpc_transport", field "rpc_transport" fact);
            ("experimental_api_enabled", experimental) ];
      runtime = field "runtime" fact }

let mcp_runtime_refresh_request reducer input =
  match thread_context reducer (str_field "thread_id" input) None with
  | Error _ -> None
  | Ok (connection, thread, metadata) ->
      Some
        (event "codex_mcp_runtime_refresh_event"
           ([ ("thread_id", field "thread_id" input) ]
           @ context_params connection thread metadata
           @ [ ("reasons", field "reasons" input);
               ("occurred_at_ms", field "occurred_at_ms" input) ]))

let flush_pending_mcp_runtime_refreshes reducer =
  let pending =
    Queue.fold (fun acc e -> e :: acc) [] reducer.pending_mcp_runtime_refreshes
    |> List.rev
  in
  Queue.clear reducer.pending_mcp_runtime_refreshes;
  List.concat_map
    (fun input ->
      match mcp_runtime_refresh_request reducer input with
      | Some event_json -> [ event_json ]
      | None ->
          Queue.add input reducer.pending_mcp_runtime_refreshes;
          [])
    pending

let ingest_mcp_runtime_refresh reducer input =
  match mcp_runtime_refresh_request reducer input with
  | Some event_json -> [ event_json ]
  | None ->
      if Queue.length reducer.pending_mcp_runtime_refreshes
         >= max_pending_mcp_runtime_refreshes
      then ignore (Queue.take_opt reducer.pending_mcp_runtime_refreshes);
      Queue.add input reducer.pending_mcp_runtime_refreshes;
      []

(* subagent_thread_started_event_request + ingest arm: lineage is
   registered even when the initialization event is withheld for
   missing client name/version (guardian prewarm). *)
let ingest_subagent_thread_started reducer input =
  let parent_thread_id = opt_str_field "parent_thread_id" input in
  let parent_connection_id =
    match parent_thread_id with
    | Some parent -> thread_connection_id reducer parent
    | None -> None
  in
  let thread = thread_entry reducer (str_field "thread_id" input) in
  (match thread.originator with
   | None -> thread.originator <- opt_str_field "product_client_id" input
   | Some _ -> ());
  let initialization_mode = field "initialization_mode" input in
  if thread.metadata = None || initialization_mode = J.str "resumed" then
    thread.metadata <-
      Some
        { session_id = str_field "session_id" input;
          thread_source = field "thread_source" input;
          initialization_mode;
          subagent_source = opt_str_field "subagent_source" input;
          parent_thread_id };
  if thread.connection_id = None then
    thread.connection_id <- parent_connection_id;
  let events =
    if opt_str_field "client_name" input <> None
       && opt_str_field "client_version" input <> None
    then
      [ event "codex_thread_initialized"
          [ ("thread_id", field "thread_id" input);
            ("session_id", field "session_id" input);
            ( "app_server_client",
              J.obj
                [ ("product_client_id", field "product_client_id" input);
                  ("client_name", field "client_name" input);
                  ("client_version", field "client_version" input);
                  ("rpc_transport", J.str "in_process");
                  ("experimental_api_enabled", J.null) ] );
            ("runtime", Q.current_runtime_metadata ());
            ("model", field "model" input);
            ("ephemeral", field "ephemeral" input);
            ("is_worktree", J.null);
            ("thread_source", field "thread_source" input);
            ("initialization_mode", initialization_mode);
            ("subagent_source", field "subagent_source" input);
            ("parent_thread_id", field "parent_thread_id" input);
            ("forked_from_thread_id", field "forked_from_thread_id" input);
            ("created_at", field "created_at" input) ] ]
    else []
  in
  events @ flush_pending_mcp_runtime_refreshes reducer

(* ---------- context-bound custom arms ---------- *)

let ingest_compaction reducer input =
  let site =
    drop_site "compaction" (str_field "thread_id" input)
      (Some (str_field "turn_id" input)) None None
  in
  match thread_context_or_warn reducer site with
  | None -> []
  | Some (connection, thread, metadata) ->
      let voice_session_id =
        match
          voice_session_id_at thread (int64_field "started_at" input)
        with
        | Some _ as id -> id
        | None -> (
            match Hashtbl.find_opt reducer.turns (str_field "turn_id" input) with
            | Some turn -> turn.voice_session_id
            | None -> None)
      in
      [ event "codex_compaction_event"
          ([ ("thread_id", field "thread_id" input);
             ("session_id", J.str metadata.session_id);
             ("turn_id", field "turn_id" input);
             ("app_server_client", app_server_client thread connection);
             ("runtime", connection.runtime);
             ("thread_source", metadata.thread_source);
             ("subagent_source", opt_str_json metadata.subagent_source);
             ("parent_thread_id", opt_str_json metadata.parent_thread_id) ]
          @ List.map
              (fun key -> (key, field key input))
              [ "trigger"; "reason"; "implementation"; "phase"; "strategy";
                "status" ]
          @ [ ("voice_session_id", opt_str_json voice_session_id) ]
          @ List.map
              (fun key -> (key, field key input))
              [ "codex_error_kind"; "codex_error_http_status_code";
                "usage_limit_window_minutes"; "active_context_tokens_before";
                "active_context_tokens_after"; "retained_image_count";
                "compaction_summary_tokens"; "cached_input_tokens";
                "cache_write_input_tokens"; "started_at"; "completed_at";
                "duration_ms" ]) ]

let ingest_goal reducer input =
  let site =
    drop_site "goal" (str_field "thread_id" input)
      (opt_str_field "turn_id" input) None None
  in
  match thread_context_or_warn reducer site with
  | None -> []
  | Some (connection, thread, metadata) ->
      [ event "codex_goal_event"
          ([ ("thread_id", field "thread_id" input);
             ("session_id", J.str metadata.session_id);
             ("turn_id", field "turn_id" input);
             ("app_server_client", app_server_client thread connection);
             ("runtime", connection.runtime);
             ("thread_source", metadata.thread_source);
             ("subagent_source", opt_str_json metadata.subagent_source);
             ("parent_thread_id", opt_str_json metadata.parent_thread_id) ]
          @ List.map
              (fun key -> (key, field key input))
              [ "goal_id"; "event_kind"; "goal_status"; "has_token_budget";
                "cumulative_tokens_accounted";
                "cumulative_time_accounted_seconds" ]) ]

let ingest_guardian_review reducer input =
  let site =
    drop_site "guardian" (str_field "thread_id" input)
      (Some (str_field "turn_id" input))
      (Some (str_field "review_id" input)) None
  in
  match thread_context_or_warn reducer site with
  | None -> []
  | Some (connection, thread, metadata) ->
      [ event "codex_guardian_review"
          [ ("session_id", J.str metadata.session_id);
            ("app_server_client", app_server_client thread connection);
            ("runtime", connection.runtime);
            ("guardian_review", input) ] ]

let ingest_model_fallback reducer fact =
  let input = field "event" fact in
  let thread_id = str_field "thread_id" input in
  let turn_id = str_field "turn_id" input in
  let turn_connection_id =
    match Hashtbl.find_opt reducer.turns turn_id with
    | Some turn when turn.thread_id = Some thread_id ->
        turn.initiating_connection_id
    | _ -> None
  in
  let site =
    drop_site T.model_fallback_event_type thread_id (Some turn_id) None None
  in
  let phase = field "phase" input in
  let evaluated =
    match phase with
    | J.Obj fields -> List.mem_assoc "evaluated" fields
    | J.Str "evaluated" -> true
    | _ -> false
  in
  if turn_connection_id = None && not evaluated then begin
    warn_missing_analytics_context reducer site Turn_connection;
    []
  end
  else
    match context_or_warn reducer site turn_connection_id with
    | None -> []
    | Some (connection, thread, metadata) ->
        [ event T.model_fallback_event_type
            [ ("schema_version", J.int T.model_fallback_schema_version);
              ("occurred_at_ms", field "occurred_at_ms" fact);
              ("session_id", J.str metadata.session_id);
              ("app_server_client", app_server_client thread connection);
              ("runtime", connection.runtime);
              ("event", input) ] ]

let ingest_thread_hint_status reducer input =
  let site =
    drop_site "codex_thread_hint_status" (str_field "thread_id" input) None
      None None
  in
  match thread_context_or_warn reducer site with
  | None -> []
  | Some (connection, thread, metadata) ->
      [ event "codex_thread_hint_status"
          ([ ("thread_id", field "thread_id" input) ]
          @ context_params connection thread metadata
          @ [ ("status", field "status" input);
              ("occurred_at_ms", field "occurred_at_ms" input) ]) ]

let ingest_guardian_v2 reducer input =
  let kind = field "kind" input in
  let event_type =
    match kind with
    | J.Obj fields when List.mem_assoc "classification" fields ->
        "codex_guardian_v2_classification"
    | _ -> "codex_guardian_v2_fast_decision"
  in
  let site =
    drop_site event_type (str_field "thread_id" input)
      (Some (str_field "turn_id" input)) None
      (opt_str_field "item_id" input)
  in
  match thread_context_or_warn reducer site with
  | None -> []
  | Some (connection, thread, metadata) ->
      [ event event_type
          (context_params connection thread metadata
          @ [ ("guardian_v2", input) ]) ]

(* ---------- skill invocation ---------- *)

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let sha1_hex text = hex_of_bytes (E.sha1 text)

let replace_backslash s = String.map (fun c -> if c = '\\' then '/' else c) s

let canonicalize_or_self path =
  try Unix.realpath path with Unix.Unix_error _ -> path

(* normalize_path_for_skill_id + skill_id_for_local_skill.  The
   git probe (repo root / origin URL) is supplied on the fact as
   repo_root / repo_url, resolved by the root exactly as
   get_git_repo_root / get_git_origin_url hand them down. *)
let skill_id_for_local_skill ~repo_url ~repo_root ~skill_path ~skill_name =
  let resolved = canonicalize_or_self skill_path in
  let path =
    match (repo_url, repo_root) with
    | Some _, Some root ->
        let resolved_root = canonicalize_or_self root in
        let prefix = resolved_root ^ "/" in
        if starts_with resolved prefix then
          replace_backslash
            (String.sub resolved (String.length prefix)
               (String.length resolved - String.length prefix))
        else replace_backslash resolved
    | _ -> replace_backslash resolved
  in
  let prefix =
    match repo_url with Some url -> "repo_" ^ url | None -> "personal"
  in
  sha1_hex (prefix ^ "_" ^ path ^ "_" ^ skill_name)

let skill_scope_wire = function
  | "User" -> "user"
  | "Repo" -> "repo"
  | "System" -> "system"
  | "Admin" -> "admin"
  | other -> other

let ingest_skill_invoked reducer input =
  let tracking = field "tracking" input in
  List.concat_map
    (fun invocation ->
      let location = field "location" invocation in
      let resolved =
        match str_field "kind" location with
        | "resource" ->
            let id = str_field "id" location in
            let duplicate =
              if str_field "invocation_type" invocation = "implicit" then begin
                let turn =
                  turn_state reducer (str_field "turn_id" tracking)
                in
                if Hashtbl.mem turn.resource_skill_invocations id then true
                else begin
                  Hashtbl.replace turn.resource_skill_invocations id ();
                  false
                end
              end
              else false
            in
            if duplicate then None
            else
              let skill_id =
                match opt_str_field "skill_id" location with
                | Some id -> id
                | None -> sha1_hex id
              in
              let scope =
                match opt_str_field "scope" location with
                | Some scope -> Some (skill_scope_wire scope)
                | None -> None
              in
              Some (skill_id, scope)
        | _ ->
            let skill_id =
              skill_id_for_local_skill
                ~repo_url:(opt_str_field "repo_url" location)
                ~repo_root:(opt_str_field "repo_root" location)
                ~skill_path:(str_field "path" location)
                ~skill_name:(str_field "skill_name" invocation)
            in
            Some
              ( skill_id,
                Some (skill_scope_wire (str_field "scope" location)) )
      in
      match resolved with
      | None -> []
      | Some (skill_id, skill_scope) ->
          let voice_session_id =
            match
              Hashtbl.find_opt reducer.turns (str_field "turn_id" tracking)
            with
            | Some turn -> turn.voice_session_id
            | None -> None
          in
          [ J.obj
              [ ("event_type", J.str "skill_invocation");
                ("skill_id", J.str skill_id);
                ("skill_name", field "skill_name" invocation);
                ( "event_params",
                  J.obj
                    [ ("turn_trigger", turn_trigger_of tracking);
                      ("thread_id", J.str (str_field "thread_id" tracking));
                      ("turn_id", J.str (str_field "turn_id" tracking));
                      ("voice_session_id", opt_str_json voice_session_id);
                      ("invoke_type", field "invocation_type" invocation);
                      ("model_slug", J.str (str_field "model_slug" tracking));
                      ( "product_client_id",
                        J.str (str_field "product_client_id" tracking) );
                      ("skill_scope", opt_str_json skill_scope);
                      ("plugin_id", field "plugin_id" invocation);
                      ("remote_plugin_id", field "remote_plugin_id" invocation)
                    ] ) ] ])
    (list_field "invocations" input)

(* ---------- direct-emission custom arms ---------- *)

let ingest_plugin_measurements _reducer input =
  let rows = list_field "rows" input in
  if rows = [] || List.length rows > max_plugin_measurements_per_batch
     || not (valid_plugin_measurement_identifier (str_field "operation" input))
  then []
  else
    List.filter_map
      (fun row ->
        if not (valid_plugin_measurement_row row) then None
        else
          let dimensions = list_field "dimensions" row in
          Some
            (event "codex_plugin_measurement_event"
               (List.map
                  (fun key -> (key, field key input))
                  [ "thread_id"; "turn_id"; "item_id"; "originator";
                    "model_slug"; "reasoning_effort"; "plugin_id";
                    "execution_id"; "operation" ]
               @ [ ("measurement_name", field "measurement_name" row);
                   ("number_value", field "number_value" row);
                   ( "dimensions",
                     if dimensions = [] then J.null else J.arr dimensions ) ])))
      rows

let ingest_custom reducer fact =
  let input = field "input" fact in
  match str_field "custom" fact with
  | "SubAgentThreadStarted" -> ingest_subagent_thread_started reducer input
  | "Compaction" -> ingest_compaction reducer input
  | "Goal" -> ingest_goal reducer input
  | "ModelFallback" -> ingest_model_fallback reducer fact
  | "ThreadHintStatus" -> ingest_thread_hint_status reducer input
  | "McpRuntimeRefresh" -> ingest_mcp_runtime_refresh reducer input
  | "GuardianV2" -> ingest_guardian_v2 reducer input
  | "GuardianReview" -> ingest_guardian_review reducer input
  | "TurnResolvedConfig" ->
      let turn = turn_state reducer (str_field "turn_id" input) in
      turn.thread_id <- opt_str_field "thread_id" input;
      turn.num_input_images <-
        (match J.get_int "num_input_images" input with
         | Some n -> Some n
         | None -> None);
      (* Keep the first received plugin inventory, including
         unknown or empty, while the rest keeps updating. *)
      let input =
        match turn.resolved_config with
        | Some initial ->
            set_field "active_plugin_ids_at_turn_start"
              (field "active_plugin_ids_at_turn_start" initial) input
        | None -> input
      in
      turn.resolved_config <- Some input;
      []
  | "TurnTokenUsage" ->
      let turn = turn_state reducer (str_field "turn_id" input) in
      turn.thread_id <- opt_str_field "thread_id" input;
      turn.token_usage <- Some (field "token_usage" input);
      []
  | "TurnProfile" ->
      let turn = turn_state reducer (str_field "turn_id" input) in
      turn.profile <- Some (field "profile" input);
      []
  | "TurnCodexError" ->
      let turn = turn_state reducer (str_field "turn_id" input) in
      (match turn.thread_id with
       | None -> turn.thread_id <- opt_str_field "thread_id" input
       | Some _ -> ());
      turn.codex_error <- Some (field "error" input);
      []
  | "AcceptedUserInput" ->
      let turn = turn_state reducer (str_field "turn_id" fact) in
      let used = J.get_bool "used_dictation" fact in
      turn.dictation <-
        (match (turn.dictation, used) with
         | Known true, _ | _, Some true -> Known true
         | Unknown, _ | _, None -> Unknown
         | _, Some false -> Known false);
      []
  | "ImagePreparation" ->
      let turn = turn_state reducer (str_field "turn_id" input) in
      turn.image_preparations <-
        turn.image_preparations @ [ field "metadata" input ];
      []
  | "SkillInvoked" -> ingest_skill_invoked reducer input
  | "AppMentioned" ->
      let tracking = field "tracking" input in
      List.map
        (fun mention ->
          event "codex_app_mentioned"
            (match codex_app_metadata tracking mention with
             | J.Obj fields -> fields
             | _ -> []))
        (list_field "mentions" input)
  | "AppUsed" ->
      let tracking = field "tracking" input in
      let voice_session_id =
        match Hashtbl.find_opt reducer.turns (str_field "turn_id" tracking) with
        | Some turn -> turn.voice_session_id
        | None -> None
      in
      [ event "codex_app_used"
          [ ("app", codex_app_metadata tracking (field "app" input));
            ("voice_session_id", opt_str_json voice_session_id);
            ("elicitation_type", field "elicitation_type" input) ] ]
  | "McpToolCallElicitation" ->
      let key =
        { thread_id = str_field "thread_id" input;
          turn_id = str_field "turn_id" input;
          item_id = str_field "item_id" input }
      in
      let duplicate =
        Queue.fold
          (fun found (pending, _) -> found || pending = key)
          false reducer.pending_mcp_tool_elicitations
      in
      if duplicate then []
      else begin
        if Queue.length reducer.pending_mcp_tool_elicitations
           >= max_tool_response_entries
        then begin
          ignore (Queue.take_opt reducer.pending_mcp_tool_elicitations);
          log_line reducer
            "expiring oldest MCP elicitation classification: state is full"
        end;
        Queue.add
          (key, str_field "elicitation_type" input)
          reducer.pending_mcp_tool_elicitations;
        []
      end
  | "HookRun" ->
      [ event "codex_hook_run"
          (match
             codex_hook_run_metadata (field "tracking" input)
               (field "hook" input)
           with
           | J.Obj fields -> fields
           | _ -> []) ]
  | "PluginUsed" ->
      [ event "codex_plugin_used"
          (match
             codex_plugin_used_metadata (field "tracking" input)
               (field "plugin" input)
           with
           | J.Obj fields -> fields
           | _ -> []) ]
  | "PluginInstallRequested" ->
      [ event "codex_plugin_install_requested"
          (match
             codex_plugin_install_requested_metadata reducer
               (field "tracking" input) (field "request" input)
           with
           | J.Obj fields -> fields
           | _ -> []) ]
  | "PluginStateChanged" ->
      let state = str_field "state" input in
      [ event
          (match T.plugin_state_event_type state with
           | Some event_type -> event_type
           | None -> state)
          (match codex_plugin_metadata reducer (field "plugin" input) with
           | J.Obj fields -> fields
           | _ -> []) ]
  | "PluginInstallFailed" ->
      [ event "codex_plugin_install_failed"
          [ ("plugin", codex_plugin_metadata reducer (field "plugin" input));
            ("source", field "source" input);
            ("error_type", field "error_type" input);
            ("sub_error_type", field "sub_error_type" input) ] ]
  | "PluginMeasurements" -> ingest_plugin_measurements reducer input
  | "ExternalAgentConfigImportCompleted" ->
      [ event "codex_onboarding_external_agent_import_complete"
          (List.map
             (fun key -> (key, field key input))
             [ "import_id"; "source"; "provider_id"; "item_type";
               "success_count"; "failed_count" ]
          @ [ ("product_client_id", J.str reducer.originator_value) ]) ]
  | "ExternalAgentConfigImportFailure" ->
      [ event "codex_onboarding_external_agent_import_failure"
          (List.map
             (fun key -> (key, field key input))
             [ "import_id"; "source"; "provider_id"; "item_type";
               "failure_stage"; "error_type"; "sub_error_type" ]
          @ [ ("product_client_id", J.str reducer.originator_value) ]) ]
  | _ ->
      (* ArtifactOperation / CodeModeToolCall / ControlToolCall
         stay with the notification/tool-item round. *)
      []

(* ---------- server approval requests / responses ---------- *)

let network_enabled permissions =
  match J.get "network" permissions with
  | Some network -> bool_field "enabled" network
  | None -> false

let ingest_server_request reducer fact =
  let request = field "request" fact in
  let params = field "params" request in
  let request_id = str_field "requestId" request in
  let review =
    match str_field "method" request with
    | "item/commandExecution/requestApproval" ->
        let kind = str_field "kind" params in
        let is_stdin_review = kind = "writeStdin" in
        let is_network_access_review =
          J.get "networkApprovalContext" params <> Some J.null
          && J.get "networkApprovalContext" params <> None
        in
        let requested_network_access =
          is_network_access_review
          || list_field "proposedNetworkPolicyAmendments" params <> []
          ||
          match J.get "additionalPermissions" params with
          | Some permissions -> network_enabled permissions
          | None -> false
        in
        let requested_additional_permissions =
          match J.get "additionalPermissions" params with
          | Some J.Null | None -> false
          | Some _ -> true
        in
        let is_retry =
          match opt_str_field "approvalId" params with
          | Some id -> starts_with id sandbox_retry_approval_prefix
          | None -> false
        in
        let trigger =
          if is_stdin_review then "Initial"
          else if kind <> "humanCommand"
                  && opt_str_field "approvalId" params <> None
                  && not is_retry
          then "ExecveIntercept"
          else if requested_network_access then "NetworkPolicyDenial"
          else if is_retry || requested_additional_permissions then
            "SandboxDenial"
          else "Initial"
        in
        Some
          ( (if is_stdin_review then "WriteStdin"
             else if is_network_access_review then "NetworkAccess"
             else "CommandExecution"),
            (if is_stdin_review then "write_stdin"
             else if is_network_access_review then "network_access"
             else "command_execution"),
            trigger, requested_additional_permissions,
            requested_network_access )
    | "item/fileChange/requestApproval" ->
        let requested_additional_permissions =
          match J.get "grantRoot" params with
          | Some J.Null | None -> false
          | Some _ -> true
        in
        Some
          ( "FileChange", "apply_patch",
            (if requested_additional_permissions then "SandboxDenial"
             else "Initial"),
            requested_additional_permissions, false )
    | "item/permissions/requestApproval" ->
        let permissions = field "permissions" params in
        let requested_network_access = network_enabled permissions in
        let requested_additional_permissions =
          requested_network_access
          ||
          match J.get "fileSystem" permissions with
          | Some J.Null | None -> false
          | Some _ -> true
        in
        let trigger =
          if requested_network_access then "NetworkPolicyDenial"
          else if requested_additional_permissions then "SandboxDenial"
          else "Initial"
        in
        Some
          ( "Permissions", "permissions", trigger,
            requested_additional_permissions, requested_network_access )
    | _ -> None
  in
  match review with
  | None -> []
  | Some
      ( subject_kind, subject_name, trigger,
        requested_additional_permissions, requested_network_access ) -> (
      match option_i64_to_u64 (opt_int64_field "startedAtMs" params) with
      | None -> []
      | Some started_at_ms ->
          let thread_id = str_field "threadId" params in
          let turn_id = str_field "turnId" params in
          (turn_state reducer turn_id).thread_id <- Some thread_id;
          Hashtbl.replace reducer.pending_reviews request_id
            { thread_id;
              turn_id;
              item_id = Some (str_field "itemId" params);
              review_id = user_review_id request_id;
              subject_kind;
              subject_name;
              trigger;
              started_at_ms;
              requested_additional_permissions;
              requested_network_access };
          [])

let take_pending_review reducer request_id =
  match Hashtbl.find_opt reducer.pending_reviews request_id with
  | None -> None
  | Some review ->
      Hashtbl.remove reducer.pending_reviews request_id;
      Some review

let ingest_server_response reducer fact =
  let response = field "response" fact in
  let completed_at_ms = int64_field "completed_at_ms" fact in
  let result =
    match str_field "method" response with
    | "item/commandExecution/requestApproval" ->
        Some (command_execution_review_result (field "response" response))
    | "item/fileChange/requestApproval" ->
        Some (file_change_review_result (field "response" response))
    | _ -> None
  in
  match (result, take_pending_review reducer (str_field "requestId" response)) with
  | Some (status, resolution), Some review ->
      emit_review_event reducer review "User" status resolution completed_at_ms
  | _ -> []

(* ---------- ingest dispatch ---------- *)

let ingest reducer fact =
  match str_field "fact" fact with
  | "Initialize" ->
      ingest_initialize reducer fact;
      []
  | "ClientRequest" ->
      let request = field "request" fact in
      let params = field "params" request in
      let key =
        (int64_field "connection_id" fact, str_field "request_id" fact)
      in
      (match str_field "method" request with
       | "turn/start" ->
           Hashtbl.replace reducer.requests key
             (Turn_start
                { thread_id = str_field "threadId" params;
                  num_input_images =
                    num_input_images (list_field "input" params) })
       | "turn/steer" ->
           Hashtbl.replace reducer.requests key
             (Turn_steer
                { thread_id = str_field "threadId" params;
                  expected_turn_id = str_field "expectedTurnId" params;
                  num_input_images =
                    num_input_images (list_field "input" params);
                  created_at =
                    (match opt_int64_field "created_at" fact with
                     | Some created_at -> created_at
                     | None -> now_unix_seconds ()) })
       | _ -> ());
      []
  | "ExplicitClientInterruptRequest" ->
      Hashtbl.replace reducer.requests
        (int64_field "connection_id" fact, str_field "request_id" fact)
        (Explicit_client_interrupt
           { turn_id = str_field "turn_id" fact;
             requested_at_ms = int64_field "requested_at_ms" fact });
      []
  | "ErrorResponse" ->
      let connection_id = int64_field "connection_id" fact in
      let key = (connection_id, str_field "request_id" fact) in
      (match Hashtbl.find_opt reducer.requests key with
       | None -> []
       | Some request ->
           Hashtbl.remove reducer.requests key;
           (match request with
            | Turn_steer _ ->
                emit_turn_steer_event reducer connection_id request None
                  "Rejected"
                  (rejection_reason_from_error_type
                     (J.get "error_type" fact))
            | Turn_start _ | Explicit_client_interrupt _ -> []))
  | "ServerRequest" -> ingest_server_request reducer fact
  | "ServerResponse" -> ingest_server_response reducer fact
  | "EffectivePermissionsApprovalResponse" -> (
      match take_pending_review reducer (str_field "request_id" fact) with
      | None -> []
      | Some review ->
          let status, resolution =
            effective_permissions_review_result (field "response" fact)
          in
          emit_review_event reducer review "User" status resolution
            (int64_field "completed_at_ms" fact))
  | "ServerRequestAborted" -> (
      match take_pending_review reducer (str_field "request_id" fact) with
      | None -> []
      | Some review ->
          emit_review_event reducer review "User" "Aborted" "None"
            (int64_field "completed_at_ms" fact))
  | "RealtimeHandoffRequested" ->
      let thread = thread_entry reducer (str_field "thread_id" fact) in
      if thread.active_turn_id = None then
        Queue.add (active_voice_session_id thread)
          thread.pending_voice_handoffs;
      []
  | "RealtimeSessionStarted" ->
      start_voice_session reducer (str_field "thread_id" fact)
        (opt_str_field "realtime_session_id" fact)
        (int64_field "started_at" fact);
      []
  | "RealtimeSessionUpdated" ->
      set_active_voice_session_id reducer (str_field "thread_id" fact)
        (opt_str_field "realtime_session_id" fact);
      []
  | "RealtimeSessionClosed" ->
      close_voice_session reducer (str_field "thread_id" fact)
        (int64_field "closed_at" fact);
      []
  | "Custom" -> ingest_custom reducer fact
  | _ ->
      (* ClientResponse / Notification stay with the
         response/notification round. *)
      []

(* ---------- snapshots (root / selftest introspection) ---------- *)

let pending_elicitations reducer =
  Queue.fold (fun acc entry -> entry :: acc) []
    reducer.pending_mcp_tool_elicitations
  |> List.rev
  |> List.map (fun ((key : tool_item_key), kind) ->
         J.obj
           [ ("thread_id", J.str key.thread_id);
             ("turn_id", J.str key.turn_id);
             ("item_id", J.str key.item_id);
             ("elicitation_type", J.str kind) ])

let turn_snapshot reducer turn_id =
  match Hashtbl.find_opt reducer.turns turn_id with
  | None -> J.null
  | Some turn ->
      J.obj
        [ ("thread_id", opt_str_json turn.thread_id);
          ("voice_session_id", opt_str_json turn.voice_session_id);
          ( "num_input_images",
            match turn.num_input_images with
            | Some n -> J.int n
            | None -> J.null );
          ("image_preparations", J.arr turn.image_preparations);
          ("resolved_config", opt_json turn.resolved_config);
          ("token_usage", opt_json turn.token_usage);
          ("profile", opt_json turn.profile);
          ("codex_error", opt_json turn.codex_error);
          ("steer_count", J.int turn.steer_count);
          ( "dictation",
            J.str
              (match turn.dictation with
               | No_user_input -> "no_user_input"
               | Unknown -> "unknown"
               | Known true -> "known_true"
               | Known false -> "known_false") );
          ("tool_counts_total", J.int turn.tool_counts.total);
          ("turn_event_emitted", J.bool turn.turn_event_emitted) ]

let thread_snapshot reducer thread_id =
  match Hashtbl.find_opt reducer.threads thread_id with
  | None -> J.null
  | Some thread ->
      J.obj
        [ ("connection_id", opt_int64_json thread.connection_id);
          ( "session_id",
            match thread.metadata with
            | Some metadata -> J.str metadata.session_id
            | None -> J.null );
          ("originator", opt_str_json thread.originator);
          ("active_voice_session_id", opt_str_json (active_voice_session_id thread));
          ( "recent_voice_sessions",
            J.int (Queue.length thread.recent_voice_sessions) );
          ("active_turn_id", opt_str_json thread.active_turn_id);
          ( "pending_voice_handoffs",
            J.arr
              (Queue.fold (fun acc id -> opt_str_json id :: acc) []
                 thread.pending_voice_handoffs
              |> List.rev) ) ]

let item_review_summary reducer ~thread_id ~turn_id ~item_id =
  match
    Hashtbl.find_opt reducer.item_review_summaries
      { thread_id; turn_id; item_id }
  with
  | None -> J.null
  | Some summary ->
      J.obj
        [ ("review_count", J.int64 summary.review_count);
          ("guardian_review_count", J.int64 summary.guardian_review_count);
          ("user_review_count", J.int64 summary.user_review_count);
          ( "final_approval_outcome",
            opt_str_json summary.final_approval_outcome );
          ( "requested_additional_permissions",
            J.bool summary.requested_additional_permissions );
          ( "requested_network_access",
            J.bool summary.requested_network_access ) ]

let pending_counts reducer =
  J.obj
    [ ("requests", J.int (Hashtbl.length reducer.requests));
      ("turns", J.int (Hashtbl.length reducer.turns));
      ("connections", J.int (Hashtbl.length reducer.connections));
      ("threads", J.int (Hashtbl.length reducer.threads));
      ("pending_reviews", J.int (Hashtbl.length reducer.pending_reviews));
      ( "pending_mcp_runtime_refreshes",
        J.int (Queue.length reducer.pending_mcp_runtime_refreshes) ) ]

(* Adapter onto the round-17 queue host record: the worker rides
   on this real reducer when the root hands it down. *)
let queue_reducer reducer : Q.reducer =
  { Q.ingest = ingest reducer;
    Q.flush = (fun () -> flush reducer);
    Q.flush_thread = flush_thread reducer }
