(* Completeness deepening round 9 (2026-12-24, tools line):
   pub type/const layer remaining after round 8 (264 by the
   round-8 ledger; 241 absent by substring census over the
   18 owning crates, see COVERAGE.md).  This module bodies
   89 occurrences: core/tools 67, core/unified_exec 9,
   tools 13 (upstream codex 52baeae).  Field order, serde
   tags/renames/skip rules, defaults, guard drop semantics
   and error wording are upstream-verbatim; host-owned
   effects (sessions, channels, spans, process handles) are
   type parameters or callbacks.  ococ overlap: registered
   only, no replacement. *)

module Json = Codex_json

let bodied_occurrences = 89

let json_opt_string = function
  | None -> []
  | Some value -> [ value ]

let opt_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

(* ---- core/tools approvals.rs: ApprovalResolutionSource ---- *)

type approval_resolution_source = Hook | Guardian | User

let approval_resolution_source_to_string = function
  | Hook -> "hook"
  | Guardian -> "guardian"
  | User -> "user"

(* ---- core/tools code_mode: CodeModeDispatchBroker,
   CodeModeCellDelegate, CodeModeDispatchWorker,
   CodeModeExecuteHandler, ExecContext, CodeModeToolOutput,
   CodeModeToolCallGuard, NestedToolDispatchTrace,
   CodeModeWaitHandler ---- *)

type ('dispatch_message, 'gate, 'executed) code_mode_dispatch_broker = {
  broker_thread_id : string;
  broker_dispatch_tx : 'dispatch_message -> unit;
  broker_dispatch_rx : unit -> 'dispatch_message option;
  broker_dispatch_gates : (string, 'gate) Hashtbl.t;
  broker_executed_tool_calls : 'executed;
}

type ('broker, 'step) code_mode_cell_delegate = {
  cell_delegate_broker : 'broker;
  cell_delegate_step_context : 'step;
}

(* Worker shutdown is one-shot: the first shutdown takes the
   sender, later calls are no-ops (Drop does the same). *)
type code_mode_dispatch_worker = {
  mutable worker_shutdown_tx : (unit -> unit) option;
}

let code_mode_dispatch_worker_new shutdown_tx =
  { worker_shutdown_tx = Some shutdown_tx }

let code_mode_dispatch_worker_shutdown worker =
  match worker.worker_shutdown_tx with
  | None -> ()
  | Some send ->
      worker.worker_shutdown_tx <- None;
      send ()

type ('spec, 'nested_tool) code_mode_execute_handler = {
  execute_handler_spec : 'spec;
  execute_handler_catalog_format : string;
  execute_handler_nested_tool_specs : 'nested_tool list;
  execute_handler_namespace_instructions : (string * string) list;
}

type ('session, 'turn) exec_context = {
  exec_context_session : 'session;
  exec_context_turn : 'turn;
}

type 'output code_mode_tool_output = {
  code_mode_output : 'output;
  code_mode_output_status : string;
  code_mode_output_host_duration_ms : int option;
}

type ('analytics, 'metadata, 'span, 'extensions) code_mode_tool_call_guard = {
  guard_analytics : 'analytics;
  guard_thread_id : string;
  guard_turn_id : string;
  guard_turn_metadata : 'metadata;
  guard_call_id : string;
  mutable guard_cell_id : string option;
  guard_tool_name : string;
  guard_started_at_ms : int;
  mutable guard_status : string;
  guard_handler_span : 'span;
  guard_extensions : 'extensions;
}

let code_mode_tool_call_guard_set_cell_id guard cell_id =
  guard.guard_cell_id <- Some cell_id

let code_mode_tool_call_guard_finish guard ~now_ms status =
  guard.guard_status <- status;
  max 0 (now_ms - guard.guard_started_at_ms)

type ('interruption, 'span) nested_tool_dispatch_trace = {
  trace_thread_id : string;
  trace_call_id : string;
  trace_interruption : 'interruption option;
  trace_span : 'span;
}

type 'spec code_mode_wait_handler = { wait_handler_spec : 'spec }

(* ---- core/tools context.rs: SharedTurnDiffTracker,
   ToolSearchOutput ---- *)

type 'tracker shared_turn_diff_tracker = 'tracker ref

let shared_turn_diff_tracker_new tracker = ref tracker

type 'loadable tool_search_output = { tool_search_tools : 'loadable list }

(* ---- core/tools control_tool_analytics.rs:
   ControlToolCallGuard ---- *)

type 'invocation control_tool_call_guard = {
  control_invocation : 'invocation;
  control_started_at_ms : int;
  mutable control_completed_at_ms : int option;
  mutable control_status : string;
}

let control_tool_call_guard_new invocation started_at_ms =
  {
    control_invocation = invocation;
    control_started_at_ms = started_at_ms;
    control_completed_at_ms = None;
    control_status = "started";
  }

(* Completion is recorded once; a second complete keeps the
   first timestamp/status pair. *)
let control_tool_call_guard_complete guard ~now_ms status =
  match guard.control_completed_at_ms with
  | Some _ -> ()
  | None ->
      guard.control_completed_at_ms <- Some now_ms;
      guard.control_status <- status

let control_tool_call_guard_duration_ms guard =
  Option.map
    (fun completed -> max 0 (completed - guard.control_started_at_ms))
    guard.control_completed_at_ms

(* ---- core/tools executed_tool_calls.rs: ResultBodyCapture,
   PendingResultBody, DirectCallPermit ---- *)

(* Weak turn reference: [turn] is [None] once the originating
   turn is gone; holding the capture must not extend it. *)
type 'turn result_body_capture = {
  capture_turn : 'turn option;
  capture_nested_call_id : string option;
}

type 'turn pending_result_body = {
  pending_turn : 'turn option;
  pending_id : string;
  pending_accepted : bool ref;
}

let pending_result_body_new turn id =
  { pending_turn = turn; pending_id = id; pending_accepted = ref false }

let pending_result_body_accept pending = pending.pending_accepted := true

(* Drop refunds the provisional slot only when never accepted. *)
let pending_result_body_drop pending ~refund =
  if not !(pending.pending_accepted) then refund pending.pending_id

type direct_call_permit = {
  permit_recording_alive : unit -> bool;
  permit_pending_direct_calls : int ref;
}

let direct_call_permit_new recording_alive pending =
  incr pending;
  {
    permit_recording_alive = recording_alive;
    permit_pending_direct_calls = pending;
  }

let direct_call_permit_drop permit =
  if !(permit.permit_pending_direct_calls) > 0 then
    decr permit.permit_pending_direct_calls

(* ---- core/tools handlers/apply_patch.rs:
   InterceptedApplyPatch, PreparedInterceptedPatch ---- *)

type intercepted_apply_patch = {
  intercepted_content : string;
  intercepted_patch : string;
  intercepted_cwd : string;
  intercepted_hook_use_id : string;
}

type 'request prepared_intercepted_patch = {
  prepared_patch_request : 'request;
  prepared_patch_hook_use_id : string;
}

(* ---- core/tools handlers: unit/spec handlers
   CurrentTimeHandler, DynamicToolHandler,
   EnvironmentInfoHandler, ExtensionToolAdapter,
   GetContextRemainingHandler, ListAgentModelsHandler,
   ListAvailablePluginsToInstallHandler,
   ListMcpResourceTemplatesHandler, ListMcpResourcesHandler,
   ReadMcpResourceHandler, NewContextWindowHandler,
   PlanToolOutput, RequestPluginInstallHandler,
   RequestUserInputAsyncHandler,
   SendMessageToUserAsyncHandler, SleepHandler,
   TestSyncHandler ---- *)

type current_time_handler = CurrentTimeHandler
type environment_info_handler = EnvironmentInfoHandler
type list_agent_models_handler = ListAgentModelsHandler
type plan_tool_output = PlanToolOutput
type sleep_handler = SleepHandler
type test_sync_handler = TestSyncHandler

type 'spec dynamic_tool_handler = {
  dynamic_tool_name : string;
  dynamic_tool_spec : 'spec;
  dynamic_tool_exposure : string;
}

type 'executor extension_tool_adapter = {
  extension_tool_executor : 'executor;
}

type 'spec get_context_remaining_handler = {
  context_remaining_spec : 'spec;
}

type 'entry list_available_plugins_to_install_handler = {
  plugins_handler_tools : 'entry list;
}

type ('namespace, 'spec) list_mcp_resource_templates_handler = {
  templates_handler_namespace : 'namespace;
  templates_handler_spec : 'spec;
}

type ('namespace, 'spec) list_mcp_resources_handler = {
  resources_handler_namespace : 'namespace;
  resources_handler_spec : 'spec;
}

type ('namespace, 'spec) read_mcp_resource_handler = {
  read_resource_handler_namespace : 'namespace;
  read_resource_handler_spec : 'spec;
  read_resource_handler_include_origin_call_id : bool;
}

type 'spec new_context_window_handler = { new_context_spec : 'spec }

type 'discoverable request_plugin_install_handler = {
  plugin_install_discoverable_tools : 'discoverable list;
  plugin_install_presentation : string;
}

type 'namespace request_user_input_async_handler = {
  user_input_async_namespace : 'namespace;
  user_input_async_description : string;
  user_input_async_parameters : string option;
}

type ('namespace, 'spec) send_message_to_user_async_handler = {
  send_message_async_namespace : 'namespace;
  send_message_async_spec : 'spec;
}

(* ---- core/tools multi-agent result payloads (serde field
   order verbatim): CloseAgentResult, ResumeAgentResult,
   SpawnAgentResult (v1 struct), WaitAgentResult (v1),
   InterruptAgentResult, ListAgentsResult, SendMessageArgs,
   FollowupTaskArgs, SpawnAgentResult (v2 untagged enum),
   WaitAgentResult (v2) ---- *)

type 'status close_agent_result = { close_previous_status : 'status }

let close_agent_result_to_json status_to_json result =
  Json.Object
    [ ("previous_status", status_to_json result.close_previous_status) ]

type 'status resume_agent_result = { resume_status : 'status }

let resume_agent_result_to_json status_to_json result =
  Json.Object [ ("status", status_to_json result.resume_status) ]

type spawn_agent_result_v1 = {
  spawn_v1_agent_id : string;
  spawn_v1_nickname : string option;
}

(* nickname serializes as null when absent (no skip). *)
let spawn_agent_result_v1_to_json result =
  Json.Object
    [
      ("agent_id", Json.String result.spawn_v1_agent_id);
      ( "nickname",
        match result.spawn_v1_nickname with
        | None -> Json.Null
        | Some nickname -> Json.String nickname );
    ]

type 'status wait_agent_result_v1 = {
  wait_v1_status : (string * 'status) list;
  wait_v1_timed_out : bool;
}

let wait_agent_result_v1_to_json status_to_json result =
  Json.Object
    [
      ( "status",
        Json.Object
          (List.map
             (fun (id, status) -> (id, status_to_json status))
             result.wait_v1_status) );
      ("timed_out", Json.Bool result.wait_v1_timed_out);
    ]

type 'status interrupt_agent_result = {
  interrupt_previous_status : 'status;
}

let interrupt_agent_result_to_json status_to_json result =
  Json.Object
    [
      ("previous_status", status_to_json result.interrupt_previous_status);
    ]

type 'agent list_agents_result = { list_agents_agents : 'agent list }

let list_agents_result_to_json agent_to_json result =
  Json.Object
    [ ("agents", Json.Array (List.map agent_to_json result.list_agents_agents)) ]

(* deny_unknown_fields on both arg structs. *)
type send_message_args = {
  send_message_target : string;
  send_message_message : string;
}

type followup_task_args = {
  followup_target : string;
  followup_message : string;
}

let parse_target_message_args ~tool fields =
  let rec loop target message = function
    | [] -> (
        match (target, message) with
        | Some target, Some message -> Ok (target, message)
        | _ -> Error (tool ^ ": missing field target/message"))
    | ("target", Json.String value) :: rest -> loop (Some value) message rest
    | ("message", Json.String value) :: rest -> loop target (Some value) rest
    | (name, _) :: _ -> Error (tool ^ ": unknown field " ^ name)
  in
  loop None None fields

let send_message_args_of_json = function
  | Json.Object fields ->
      Result.map
        (fun (target, message) ->
          { send_message_target = target; send_message_message = message })
        (parse_target_message_args ~tool:"send_message" fields)
  | _ -> Error "send_message: expected object"

let followup_task_args_of_json = function
  | Json.Object fields ->
      Result.map
        (fun (target, message) ->
          { followup_target = target; followup_message = message })
        (parse_target_message_args ~tool:"followup_task" fields)
  | _ -> Error "followup_task: expected object"

type spawn_agent_result_v2 =
  | With_nickname of { task_name : string; nickname : string option }
  | Hidden_metadata of { task_name : string }

(* Untagged: WithNickname carries nickname (null when absent),
   HiddenMetadata omits the key entirely. *)
let spawn_agent_result_v2_to_json = function
  | With_nickname { task_name; nickname } ->
      Json.Object
        [
          ("task_name", Json.String task_name);
          ( "nickname",
            match nickname with
            | None -> Json.Null
            | Some nickname -> Json.String nickname );
        ]
  | Hidden_metadata { task_name } ->
      Json.Object [ ("task_name", Json.String task_name) ]

type wait_agent_result_v2 = {
  wait_v2_message : string;
  wait_v2_timed_out : bool;
}

let wait_agent_result_v2_to_json result =
  Json.Object
    [
      ("message", Json.String result.wait_v2_message);
      ("timed_out", Json.Bool result.wait_v2_timed_out);
    ]

(* ---- core/tools handlers/unified_exec: ResolvedCommand,
   PreparedExecCommand, ParsedExecCommand ---- *)

type 'shell resolved_command = {
  resolved_command : string list;
  resolved_shell : 'shell;
}

type ('environment, 'resolved, 'permissions) prepared_exec_command = {
  prepared_turn_environment : 'environment;
  prepared_resolved : 'resolved;
  prepared_hook_command : string;
  prepared_cwd : string;
  prepared_permissions : 'permissions;
  prepared_justification : string option;
  prepared_prefix_rule : string list option;
  prepared_tty : bool;
  prepared_yield_time_ms : int;
  prepared_max_output_tokens : int option;
  prepared_completion_timeout_ms : int option;
}

type ('session, 'step, 'environment, 'args) parsed_exec_command = {
  parsed_session : 'session;
  parsed_step : 'step;
  parsed_environment : 'environment;
  parsed_args : 'args;
  parsed_cwd : string;
  parsed_native_cwd : string option;
  parsed_sandbox_permissions : string;
}

(* ---- core/tools handlers/view_image_spec.rs:
   ViewImageToolOptions; wait_for_environment.rs:
   WaitForEnvironmentToolConfig; hosted_spec.rs:
   WebSearchToolOptions ---- *)

type view_image_tool_options = {
  can_request_original_image_detail : bool;
  unified_image_budget : bool;
  view_image_environment_id_description : string option;
}

type wait_for_environment_tool_config = {
  wait_tool_description : string;
  wait_environment_id_description : string;
}

(* Descriptions must total <= 1,024 UTF-8 bytes; oversized
   host descriptions fall back to Core defaults. *)
let wait_for_environment_descriptions_fit config =
  String.length config.wait_tool_description
  + String.length config.wait_environment_id_description
  <= 1024

let wait_for_environment_tool_config_resolve ~default config =
  if wait_for_environment_descriptions_fit config then config else default

type 'config web_search_tool_options = {
  web_search_mode : string option;
  web_search_config : 'config option;
  web_search_tool_type : string;
}

(* ---- core/tools registry.rs: LiveEnvironmentResolver,
   ToolTelemetryTags, ToolArgumentDiffConsumer ---- *)

type ('invocation, 'environments) live_environment_resolver =
  'invocation -> ('environments, string) result

type tool_telemetry_tags = (string * string) list

(* Trait with default finish = Ok(None). *)
type ('step, 'event) tool_argument_diff_consumer = {
  consume_diff : 'step -> string -> string -> 'event option;
  finish_diff : unit -> ('event option, string) result;
}

let tool_argument_diff_consumer_new consume_diff =
  { consume_diff; finish_diff = (fun () -> Ok None) }

(* ---- core/tools router.rs: ToolSuggestCandidates ---- *)

type 'discoverable tool_suggest_candidates = {
  suggest_tools : 'discoverable list;
  suggest_presentation : string;
}

(* ---- core/tools runtimes: ApplyPatchApprovalKey,
   ApplyPatchRequest, ApplyPatchRuntimeOutput,
   RuntimePathPrepends, UnifiedExecRequest,
   UnifiedExecApprovalKey, UnifiedExecRuntime,
   UnifiedExecAttempt, SnapshotMetrics ---- *)

type apply_patch_approval_key = {
  apply_patch_key_environment_id : string;
  apply_patch_key_path : string;
}

let apply_patch_approval_key_to_json key =
  Json.Object
    [
      ("environment_id", Json.String key.apply_patch_key_environment_id);
      ("path", Json.String key.apply_patch_key_path);
    ]

type ('environment, 'action, 'change, 'requirement, 'permissions)
  apply_patch_request = {
  apply_patch_turn_environment : 'environment;
  apply_patch_action : 'action;
  apply_patch_file_paths : string list;
  apply_patch_changes : (string * 'change) list;
  apply_patch_exec_approval_requirement : 'requirement;
  apply_patch_additional_permissions : 'permissions option;
  apply_patch_permissions_preapproved : bool;
}

type ('exec_output, 'delta) apply_patch_runtime_output = {
  runtime_exec_output : 'exec_output;
  runtime_delta : 'delta;
}

type runtime_path_prepends = { prepend_entries : string list }

let runtime_path_prepends_default = { prepend_entries = [] }

(* Prepends replay after snapshot restore unless the user
   explicitly overrides PATH. *)
let runtime_path_prepends_apply prepends ~user_overrides_path path =
  if user_overrides_path then path
  else prepends.prepend_entries @ path

type ('prepared, 'reservation, 'env_config, 'snapshot, 'network, 'requirement)
  unified_exec_request = {
  unified_prepared : 'prepared;
  unified_reservation : 'reservation;
  unified_env : (string * string) list;
  unified_exec_server_env_config : 'env_config option;
  unified_shell_snapshot : 'snapshot option;
  unified_explicit_env_overrides : (string * string) list;
  unified_network : 'network option;
  unified_exec_approval_requirement : 'requirement;
}

type 'permissions unified_exec_approval_key = {
  unified_key_environment_id : string;
  unified_key_executable : string option;
  unified_key_command : string list;
  unified_key_cwd : string;
  unified_key_tty : bool;
  unified_key_sandbox_permissions : string;
  unified_key_additional_permissions : 'permissions option;
}

let unified_exec_approval_key_to_json permissions_to_json key =
  Json.Object
    ([
       ("environment_id", Json.String key.unified_key_environment_id);
       ( "executable",
         match key.unified_key_executable with
         | None -> Json.Null
         | Some executable -> Json.String executable );
       ( "command",
         Json.Array (List.map (fun part -> Json.String part) key.unified_key_command) );
       ("cwd", Json.String key.unified_key_cwd);
       ("tty", Json.Bool key.unified_key_tty);
       ("sandbox_permissions", Json.String key.unified_key_sandbox_permissions);
       ( "additional_permissions",
         match key.unified_key_additional_permissions with
         | None -> Json.Null
         | Some permissions -> permissions_to_json permissions );
     ])

type ('approval, 'manager) unified_exec_runtime = {
  unified_runtime_command_approval : 'approval;
  unified_runtime_manager : 'manager;
}

type ('approval, 'process, 'sidecar, 'permissions) unified_exec_attempt = {
  attempt_launch_started_at_ms : int;
  attempt_command_approval : 'approval;
  attempt_process : 'process;
  attempt_metrics_sidecar : 'sidecar option;
  attempt_permissions : 'permissions;
}

type snapshot_metrics = {
  snapshot_started_at_ms : int;
  mutable snapshot_state : string;
}

let snapshot_metrics_new started_at_ms =
  { snapshot_started_at_ms = started_at_ms; snapshot_state = "started" }

let snapshot_metrics_finish metrics ~now_ms state =
  metrics.snapshot_state <- state;
  max 0 (now_ms - metrics.snapshot_started_at_ms)

(* ---- core/tools sandboxing.rs: ToolCtx ---- *)

type ('session, 'step) tool_ctx = {
  tool_ctx_session : 'session;
  tool_ctx_step_context : 'step;
  tool_ctx_cancellation_token : unit -> bool;
  tool_ctx_call_id : string;
  tool_ctx_tool_name : string;
}

(* ---- core/unified_exec mod.rs:
   WINDOWS_INITIAL_EXEC_YIELD_TIME_FLOOR_MS,
   UnifiedExecContext, ExecCommandRequest, WriteStdinRequest,
   WriteStdinInteractionEvent, UnifiedExecProcessManager;
   process.rs: OutputBuffers ---- *)

let windows_initial_exec_yield_time_floor_ms = 10_000

(* Windows initial exec yield is floored at the constant. *)
let windows_initial_exec_yield_time_ms ~is_windows requested =
  if is_windows then max requested windows_initial_exec_yield_time_floor_ms
  else requested

type ('session, 'step) unified_exec_context = {
  unified_ctx_session : 'session;
  unified_ctx_step_context : 'step;
  unified_ctx_cancellation_token : unit -> bool;
  unified_ctx_call_id : string;
}

type ('prepared, 'reservation, 'network) exec_command_request = {
  exec_request_prepared : 'prepared;
  exec_request_reservation : 'reservation;
  exec_request_network : 'network option;
}

type ('terminal, 'session, 'turn) write_stdin_interaction_event = {
  interaction_session : 'session;
  interaction_turn : 'turn;
  interaction_terminal : 'terminal option;
}

type ('terminal, 'session, 'turn) write_stdin_request = {
  write_stdin_terminal : 'terminal;
  write_stdin_input : string;
  write_stdin_yield_time_ms : int;
  write_stdin_max_output_tokens : int option;
  write_stdin_truncation_policy : string;
  write_stdin_interaction_event :
    ('terminal, 'session, 'turn) write_stdin_interaction_event option;
}

type ('tracker, 'store) unified_exec_process_manager = {
  manager_startup_publications : 'tracker;
  manager_process_store : 'store ref;
  manager_max_write_stdin_yield_time_ms : int;
}

(* Write-stdin yield is capped by the manager ceiling. *)
let unified_exec_process_manager_clamp_yield manager requested =
  min requested manager.manager_max_write_stdin_yield_time_ms

(* Pending and transcript append under the same lock so
   cancellation cannot split an update; each side keeps a
   head/tail window of at most [max_bytes]. *)
type output_buffers = {
  output_max_bytes : int;
  mutable output_pending : string;
  mutable output_transcript : string;
}

let output_buffers_default max_bytes =
  { output_max_bytes = max_bytes; output_pending = ""; output_transcript = "" }

let head_tail_truncate max_bytes text =
  let len = String.length text in
  if len <= max_bytes then text
  else
    let head = max_bytes / 2 in
    let tail = max_bytes - head in
    String.sub text 0 head ^ String.sub text (len - tail) tail

let output_buffers_append buffers chunk =
  buffers.output_pending <-
    head_tail_truncate buffers.output_max_bytes (buffers.output_pending ^ chunk);
  buffers.output_transcript <-
    head_tail_truncate buffers.output_max_bytes
      (buffers.output_transcript ^ chunk)

let output_buffers_take_pending buffers =
  let pending = buffers.output_pending in
  buffers.output_pending <- "";
  pending

(* ---- tools json_schema/types.rs: JsonSchemaPrimitiveType;
   responses_api.rs: ResponsesApiNamespaceTool;
   tool_call.rs: TurnItemEmissionFuture, ExtensionTurnItem,
   TurnItemEmitter, NoopTurnItemEmitter;
   tool_discovery.rs: ListAvailablePluginsToInstallResult;
   tool_executor.rs: ToolExecutorFuture, BorrowedToolCall;
   tool_spec.rs: ResponsesApiWebSearchFilters,
   ResponsesApiWebSearchUserLocation ---- *)

type json_schema_primitive_type =
  | Json_string
  | Json_number
  | Json_boolean
  | Json_integer
  | Json_object
  | Json_array
  | Json_null

let json_schema_primitive_type_to_string = function
  | Json_string -> "string"
  | Json_number -> "number"
  | Json_boolean -> "boolean"
  | Json_integer -> "integer"
  | Json_object -> "object"
  | Json_array -> "array"
  | Json_null -> "null"

let json_schema_primitive_type_of_string = function
  | "string" -> Some Json_string
  | "number" -> Some Json_number
  | "boolean" -> Some Json_boolean
  | "integer" -> Some Json_integer
  | "object" -> Some Json_object
  | "array" -> Some Json_array
  | "null" -> Some Json_null
  | _ -> None

type ('function_tool, 'custom_tool) responses_api_namespace_tool =
  | Namespace_function of 'function_tool
  | Namespace_custom of 'custom_tool

(* serde tag = "type": function / custom. *)
let responses_api_namespace_tool_to_json function_to_json custom_to_json =
  function
  | Namespace_function tool ->
      Json.Object [ ("type", Json.String "function"); ("tool", function_to_json tool) ]
  | Namespace_custom tool ->
      Json.Object [ ("type", Json.String "custom"); ("tool", custom_to_json tool) ]

type turn_item_emission_future = unit -> unit

type ('item, 'event) extension_turn_item = {
  extension_item : 'item;
  extension_legacy_events : 'event list;
}

(* Canonical item first, then legacy fanout events. *)
let extension_turn_item_events item =
  item.extension_item :: item.extension_legacy_events

type ('item, 'event) turn_item_emitter = {
  emit_started : ('item, 'event) extension_turn_item -> turn_item_emission_future;
  emit_completed :
    ('item, 'event) extension_turn_item -> turn_item_emission_future;
}

type noop_turn_item_emitter = NoopTurnItemEmitter

let noop_turn_item_emitter_default = NoopTurnItemEmitter

let noop_turn_item_emitter_as_emitter () =
  {
    emit_started = (fun _ () -> ());
    emit_completed = (fun _ () -> ());
  }

type 'entry list_available_plugins_to_install_result = {
  plugins_result_tools : 'entry list;
}

let list_available_plugins_to_install_result_to_json entry_to_json result =
  Json.Object
    [
      ( "tools",
        Json.Array (List.map entry_to_json result.plugins_result_tools) );
    ]

type 'output tool_executor_future = unit -> ('output, string) result

(* Empty enum: uninhabited. *)
type borrowed_tool_call = |

let borrowed_tool_call_eliminate (call : borrowed_tool_call) : 'a =
  match call with _ -> .

type responses_api_web_search_filters = {
  allowed_domains : string list option;
}

let responses_api_web_search_filters_to_json filters =
  Json.Object
    (opt_field "allowed_domains"
       (Option.map
          (fun domains ->
            Json.Array (List.map (fun domain -> Json.String domain) domains))
          filters.allowed_domains))

type responses_api_web_search_user_location = {
  user_location_type : string;
  user_location_country : string option;
  user_location_region : string option;
  user_location_city : string option;
  user_location_timezone : string option;
}

(* "type" first; absent optionals are skipped, not null. *)
let responses_api_web_search_user_location_to_json location =
  let opt name value =
    opt_field name (Option.map (fun value -> Json.String value) value)
  in
  Json.Object
    ([ ("type", Json.String location.user_location_type) ]
    @ opt "country" location.user_location_country
    @ opt "region" location.user_location_region
    @ opt "city" location.user_location_city
    @ opt "timezone" location.user_location_timezone)

(* ---- word-boundary recount additions: ToolInvocation,
   PlanHandler, TRAILING_OUTPUT_GRACE, ProcessIdReservation,
   JsonSchemaType, ToolEnvironment ---- *)

type ('session, 'step, 'tracker, 'source, 'payload, 'native, 'environments)
  tool_invocation = {
  invocation_session : 'session;
  invocation_step_context : 'step;
  invocation_cancellation_token : unit -> bool;
  invocation_tracker : 'tracker;
  invocation_call_id : string;
  invocation_tool_name : string;
  invocation_source : 'source;
  invocation_payload : 'payload;
  invocation_native_call : 'native option;
  invocation_environments : 'environments;
}

type plan_handler = PlanHandler

let plan_updated_message = "Plan updated"
let plan_tool_output_log_output PlanToolOutput = plan_updated_message
let plan_tool_output_success_for_logging PlanToolOutput = true

let trailing_output_grace_ms = 100

type process_id_reservation = {
  reservation_id : int;
  reservation_launch_ids : int list ref;
}

let process_id_reservation_id reservation = reservation.reservation_id

(* Drop releases the reserved id even if terminal cleanup
   ran first. *)
let process_id_reservation_drop reservation =
  reservation.reservation_launch_ids :=
    List.filter
      (fun id -> id <> reservation.reservation_id)
      !(reservation.reservation_launch_ids)

type json_schema_type =
  | Schema_single of json_schema_primitive_type
  | Schema_multiple of json_schema_primitive_type list

(* Untagged: single name or array of names. *)
let json_schema_type_to_json = function
  | Schema_single primitive ->
      Json.String (json_schema_primitive_type_to_string primitive)
  | Schema_multiple primitives ->
      Json.Array
        (List.map
           (fun primitive ->
             Json.String (json_schema_primitive_type_to_string primitive))
           primitives)

let json_schema_type_of_json = function
  | Json.String name ->
      Option.map
        (fun primitive -> Schema_single primitive)
        (json_schema_primitive_type_of_string name)
  | Json.Array items ->
      let rec loop acc = function
        | [] -> Some (Schema_multiple (List.rev acc))
        | Json.String name :: rest -> (
            match json_schema_primitive_type_of_string name with
            | Some primitive -> loop (primitive :: acc) rest
            | None -> None)
        | _ -> None
      in
      loop [] items
  | _ -> None

type 'file_system tool_environment = {
  environment_id : string;
  environment_cwd : string;
  environment_is_default : bool;
  environment_file_system : 'file_system;
}

(* new() defaults is_default to false. *)
let tool_environment_new environment_id cwd file_system =
  {
    environment_id;
    environment_cwd = cwd;
    environment_is_default = false;
    environment_file_system = file_system;
  }

let tool_environment_fs environment = environment.environment_file_system
