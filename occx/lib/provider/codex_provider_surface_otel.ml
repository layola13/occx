(* Provider surface completion: upstream pub items in
   otel whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24). *)

(* otel/src/additional_context.rs: struct AdditionalContextKeyEvent *)
type additional_context_key_event = {
  additional_context_key_event_turn_id : Codex_json.t;
  additional_context_key_event_slug : Codex_json.t;
  additional_context_key_event_getter_enabled : bool;
  additional_context_key_event_key : Codex_json.t;
  additional_context_key_event_listed : bool option;
  additional_context_key_event_can_defer : bool;
  additional_context_key_event_submitted_value_bytes : int64 option;
}

(* otel/src/agent_response.rs: struct AgentResponseContext *)
type agent_response_context = {
  agent_response_context_turn_id : Codex_json.t;
  agent_response_context_session_source : Codex_json.t;
  agent_response_context_parent_turn_id : string option;
  agent_response_context_root_turn_id : string option;
  agent_response_context_initiating_agent_path : Codex_json.t option;
}

(* otel/src/agent_response.rs: struct AgentResponseLogger *)
type agent_response_logger = {
  agent_response_logger_logged : Codex_json.t;
}

(* otel/src/auth_storage.rs: fn with_phase *)
let with_phase ~phase:phase () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage.rs" ~name:"with_phase" ~params:[("phase", phase)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/auth_storage.rs: fn record_secure_error *)
let record_secure_error ~error:error () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage.rs" ~name:"record_secure_error" ~params:[("error", error)] ~literals:["other"] ~numbers:[] ~calls:["secure_error_kind"; "kind"; "get_ref"; "map"; "source"]

(* otel/src/auth_storage.rs: fn record_save_failure *)
let record_save_failure ~stage:stage ~reason:reason () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage.rs" ~name:"record_save_failure" ~params:[("stage", stage); ("reason", reason)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/auth_storage.rs: fn record_load_attempt *)
let record_load_attempt ~store:store ~result:result () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage.rs" ~name:"record_load_attempt" ~params:[("store", store); ("result", result)] ~literals:[] ~numbers:[] ~calls:["record_attempt"]

(* otel/src/auth_storage.rs: fn record_save_attempt *)
let record_save_attempt ~store:store ~result:result () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage.rs" ~name:"record_save_attempt" ~params:[("store", store); ("result", result)] ~literals:[] ~numbers:[] ~calls:["record_attempt"]

(* otel/src/auth_storage.rs: fn record_delete_attempt *)
let record_delete_attempt ~store:store ~result:result () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage.rs" ~name:"record_delete_attempt" ~params:[("store", store); ("result", result)] ~literals:[] ~numbers:[] ~calls:["record_attempt"]

(* otel/src/auth_storage/originator.rs: struct AuthStorageOriginator *)
type auth_storage_originator = Codex_json.t

(* otel/src/auth_storage/originator.rs: fn from_client_name *)
let from_client_name ~name:name () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage/originator.rs" ~name:"from_client_name" ~params:[("name", name)] ~literals:["Codex Desktop"; "codex_desktop"] ~numbers:[] ~calls:["bounded_originator_tag_value"]

(* otel/src/auth_storage/originator.rs: fn sync_scope *)
let sync_scope ~operation:operation () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/auth_storage/originator.rs" ~name:"sync_scope" ~params:[("operation", operation)] ~literals:[] ~numbers:[] ~calls:["sync_scope"]

(* otel/src/config.rs: const STATSIG_OTLP_HTTP_ENDPOINT *)
let statsig_otlp_http_endpoint = "https://ab.chatgpt.com/otlp/v1/metrics"

(* otel/src/config.rs: struct OtelSettings *)
type otel_settings = {
  otel_settings_headers_helper : Codex_json.t option;
  otel_settings_http_client_factory : Codex_json.t;
  otel_settings_environment : string;
  otel_settings_service_name : string;
  otel_settings_service_version : string;
  otel_settings_exporter : Codex_json.t;
  otel_settings_trace_exporter : Codex_json.t;
  otel_settings_metrics_exporter : Codex_json.t;
  otel_settings_runtime_metrics : bool;
  otel_settings_span_attributes : Codex_json.t;
  otel_settings_resource_attributes : Codex_json.t;
  otel_settings_tracestate : Codex_json.t;
}

(* otel/src/config.rs: struct StatsigMetricsSettings *)
type statsig_metrics_settings = {
  statsig_metrics_settings_environment : string;
}

(* otel/src/config.rs: enum OtelHttpProtocol *)
type otel_http_protocol =
  | Otel_http_protocol_Binary of Codex_json.t
  | Otel_http_protocol_Json of Codex_json.t

(* otel/src/config.rs: struct OtelTlsConfig *)
type otel_tls_config = {
  otel_tls_config_ca_certificate : Codex_json.t option;
  otel_tls_config_client_certificate : Codex_json.t option;
  otel_tls_config_client_private_key : Codex_json.t option;
}

(* otel/src/events/session_telemetry.rs: struct AuthEnvTelemetryMetadata *)
type auth_env_telemetry_metadata = {
  auth_env_telemetry_metadata_openai_api_key_env_present : bool;
  auth_env_telemetry_metadata_codex_api_key_env_present : bool;
  auth_env_telemetry_metadata_codex_api_key_env_enabled : bool;
  auth_env_telemetry_metadata_provider_env_key_name : string option;
  auth_env_telemetry_metadata_provider_env_key_present : bool option;
  auth_env_telemetry_metadata_refresh_token_url_override_present : bool;
}

(* otel/src/events/session_telemetry.rs: struct SessionTelemetryMetadata *)
type session_telemetry_metadata = {
  session_telemetry_metadata_conversation_id : Codex_json.t;
  session_telemetry_metadata_agent_name : string;
  session_telemetry_metadata_auth_mode : string option;
  session_telemetry_metadata_auth_env : Codex_json.t;
  session_telemetry_metadata_account_id : string option;
  session_telemetry_metadata_user_id : string option;
  session_telemetry_metadata_account_email : string option;
  session_telemetry_metadata_originator : string;
  session_telemetry_metadata_client_name : string option;
  session_telemetry_metadata_client_version : string option;
  session_telemetry_metadata_product_sku : Codex_json.t option;
  session_telemetry_metadata_service_name : string option;
  session_telemetry_metadata_session_source : string;
  session_telemetry_metadata_model : string;
  session_telemetry_metadata_slug : string;
  session_telemetry_metadata_service_tier : string option;
  session_telemetry_metadata_model_reasoning_effort : string option;
  session_telemetry_metadata_log_user_prompts : bool;
  session_telemetry_metadata_app_version : Codex_json.t;
  session_telemetry_metadata_terminal_type : string;
}

(* otel/src/events/session_telemetry.rs: fn without_sse_delta_logs *)
let without_sse_delta_logs  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"without_sse_delta_logs" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/events/session_telemetry.rs: fn with_tool_result_log_config *)
let with_tool_result_log_config ~config:config () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_tool_result_log_config" ~params:[("config", config)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/events/session_telemetry.rs: fn with_auth_env *)
let with_auth_env ~auth_env:auth_env () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_auth_env" ~params:[("auth_env", auth_env)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/events/session_telemetry.rs: fn with_app_server_client *)
let with_app_server_client ~name:name ~version:version () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_app_server_client" ~params:[("name", name); ("version", version)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/events/session_telemetry.rs: fn with_model *)
let with_model ~model:model ~slug:slug () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_model" ~params:[("model", model); ("slug", slug)] ~literals:[] ~numbers:[] ~calls:["to_owned"]

(* otel/src/events/session_telemetry.rs: fn with_inference_request *)
let with_inference_request ~service_tier:service_tier ~model_reasoning_effort:model_reasoning_effort () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_inference_request" ~params:[("service_tier", service_tier); ("model_reasoning_effort", model_reasoning_effort)] ~literals:[] ~numbers:[] ~calls:["map"]

(* otel/src/events/session_telemetry.rs: fn with_metrics_service_name *)
let with_metrics_service_name ~service_name:service_name () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_metrics_service_name" ~params:[("service_name", service_name)] ~literals:[] ~numbers:[] ~calls:["sanitize_metric_tag_value"]

(* otel/src/events/session_telemetry.rs: fn with_product_sku *)
let with_product_sku ~product_sku:product_sku () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_product_sku" ~params:[("product_sku", product_sku)] ~literals:[] ~numbers:[] ~calls:["bounded_product_sku"]

(* otel/src/events/session_telemetry.rs: fn with_metrics *)
let with_metrics ~metrics:metrics () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_metrics" ~params:[("metrics", metrics)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/events/session_telemetry.rs: fn with_metrics_without_metadata_tags *)
let with_metrics_without_metadata_tags ~metrics:metrics () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_metrics_without_metadata_tags" ~params:[("metrics", metrics)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/events/session_telemetry.rs: fn with_metrics_config *)
let with_metrics_config ~config:config () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_metrics_config" ~params:[("config", config)] ~literals:[] ~numbers:[] ~calls:["new"; "with_metrics"]

(* otel/src/events/session_telemetry.rs: fn with_provider_metrics *)
let with_provider_metrics ~provider:provider () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"with_provider_metrics" ~params:[("provider", provider)] ~literals:[] ~numbers:[] ~calls:["metrics"; "with_metrics"; "clone"]

(* otel/src/events/session_telemetry.rs: fn log_tool_result_with_tags *)
let log_tool_result_with_tags ~tool_name:tool_name ~call_id:call_id ~arguments:arguments ~extra_tags:extra_tags ~extra_trace_fields:extra_trace_fields ~f:f ~log_output:log_output () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"log_tool_result_with_tags" ~params:[("tool_name", tool_name); ("call_id", call_id); ("arguments", arguments); ("extra_tags", extra_tags); ("extra_trace_fields", extra_trace_fields); ("f", f); ("log_output", log_output)] ~literals:["exec_command"; "success"; "true"; "false"; "product_sku"] ~numbers:["1"] ~calls:["now"; "f"; "elapsed"; "let"; "log_output"; "to_string"; "is_default_namespace"; "to_vec"; "push"; "as_millis"; "min"; "counter"]

(* otel/src/lib.rs: fn install_global_metrics *)
let install_global_metrics ~metrics:metrics () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/lib.rs" ~name:"install_global_metrics" ~params:[("metrics", metrics)] ~literals:[] ~numbers:[] ~calls:["install_global"]

(* otel/src/lib.rs: fn start_global_timer *)
let start_global_timer ~name:name ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/lib.rs" ~name:"start_global_timer" ~params:[("name", name); ("tags", tags)] ~literals:[] ~numbers:[] ~calls:["global"; "start_timer"]

(* otel/src/lib.rs: fn global_statsig_metrics_settings *)
let global_statsig_metrics_settings  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/lib.rs" ~name:"global_statsig_metrics_settings" ~params:[] ~literals:[] ~numbers:[] ~calls:["global_statsig_settings"]

(* otel/src/metrics/buffered.rs: struct BufferedMetrics *)
type buffered_metrics = {
  buffered_metrics_state : Codex_json.t;
}

(* otel/src/metrics/buffered.rs: fn record_global_operation *)
let record_global_operation ~count_name:count_name ~duration_name:duration_name ~duration:duration ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/buffered.rs" ~name:"record_global_operation" ~params:[("count_name", count_name); ("duration_name", duration_name); ("duration", duration); ("tags", tags)] ~literals:[] ~numbers:[] ~calls:["record"]

(* otel/src/metrics/buffered.rs: fn record_global_duration *)
let record_global_duration ~duration_name:duration_name ~duration:duration ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/buffered.rs" ~name:"record_global_duration" ~params:[("duration_name", duration_name); ("duration", duration); ("tags", tags)] ~literals:[] ~numbers:[] ~calls:["record"]

(* otel/src/metrics/catalog_lookups.rs: fn scope_with_endpoint *)
let scope_with_endpoint ~endpoint:endpoint ~future:future () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/catalog_lookups.rs" ~name:"scope_with_endpoint" ~params:[("endpoint", endpoint); ("future", future)] ~literals:[] ~numbers:[] ~calls:["scope"]

(* otel/src/metrics/config.rs: fn with_http_client_factory *)
let with_http_client_factory ~factory:factory () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/config.rs" ~name:"with_http_client_factory" ~params:[("factory", factory)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/metrics/config.rs: fn with_resource_attributes *)
let with_resource_attributes ~attributes:attributes () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/config.rs" ~name:"with_resource_attributes" ~params:[("attributes", attributes)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/metrics/config.rs: fn with_export_interval *)
let with_export_interval ~interval:interval () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/config.rs" ~name:"with_export_interval" ~params:[("interval", interval)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/metrics/config.rs: fn with_runtime_reader *)
let with_runtime_reader  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/config.rs" ~name:"with_runtime_reader" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/metrics/mod.rs: fn record_model_catalog_lookup *)
let record_model_catalog_lookup ~purpose:purpose ~outcome:outcome ~source:source () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/mod.rs" ~name:"record_model_catalog_lookup" ~params:[("purpose", purpose); ("outcome", outcome); ("source", source)] ~literals:[] ~numbers:[] ~calls:["get"; "record_catalog_lookup_on"]

(* otel/src/metrics/names.rs: const TOOL_CALL_COUNT_METRIC *)
let tool_call_count_metric = "codex.tool.call"

(* otel/src/metrics/names.rs: const TOOL_CALL_DURATION_METRIC *)
let tool_call_duration_metric = "codex.tool.call.duration_ms"

(* otel/src/metrics/names.rs: const EXEC_COMMAND_DURATION_TOTAL_METRIC *)
let exec_command_duration_total_metric = "codex.exec_command.duration_total_ms"

(* otel/src/metrics/names.rs: const EXEC_COMMAND_COUNT_METRIC *)
let exec_command_count_metric = "codex.exec_command.calls"

(* otel/src/metrics/names.rs: const EXEC_COMMAND_INITIAL_OUTPUT_COLLECTION_TOTAL_METRIC *)
let exec_command_initial_output_collection_total_metric = "codex.exec_command.initial_output_collection_total_ms"

(* otel/src/metrics/names.rs: const EXEC_COMMAND_INITIAL_OUTPUT_COLLECTION_COUNT_METRIC *)
let exec_command_initial_output_collection_count_metric = "codex.exec_command.initial_output_collection_calls"

(* otel/src/metrics/names.rs: const TOOL_CALL_UNIFIED_EXEC_METRIC *)
let tool_call_unified_exec_metric = "codex.tool.unified_exec"

(* otel/src/metrics/names.rs: const MULTI_AGENT_SPAWN_FAILURE_METRIC *)
let multi_agent_spawn_failure_metric = "codex.multi_agent.spawn.failure"

(* otel/src/metrics/names.rs: const MULTI_AGENT_SPAWN_PHASE_DURATION_METRIC *)
let multi_agent_spawn_phase_duration_metric = "codex.multi_agent.spawn.phase.duration_ms"

(* otel/src/metrics/names.rs: const MULTI_AGENT_TURN_LIFECYCLE_METRIC *)
let multi_agent_turn_lifecycle_metric = "codex.multi_agent.turn.lifecycle"

(* otel/src/metrics/names.rs: const MULTI_AGENT_SPAWNED_METRIC *)
let multi_agent_spawned_metric = "codex.multi_agent.spawned"

(* otel/src/metrics/names.rs: const MULTI_AGENT_STOP_ACCEPTED_METRIC *)
let multi_agent_stop_accepted_metric = "codex.multi_agent.stop_accepted"

(* otel/src/metrics/names.rs: const ARTIFACT_OPERATION_STARTED_METRIC *)
let artifact_operation_started_metric = "codex.artifact.operation.started"

(* otel/src/metrics/names.rs: const ARTIFACT_OPERATION_EXPECTED_OUTPUT_COUNT_METRIC *)
let artifact_operation_expected_output_count_metric = "codex.artifact.operation.expected_output_count"

(* otel/src/metrics/names.rs: const PROCESS_START_METRIC *)
let process_start_metric = "codex.process.start"

(* otel/src/metrics/names.rs: const EXEC_SERVER_CLIENT_REQUEST_COUNT_METRIC *)
let exec_server_client_request_count_metric = "exec_server_client_requests_total"

(* otel/src/metrics/names.rs: const API_CALL_COUNT_METRIC *)
let api_call_count_metric = "codex.api_request"

(* otel/src/metrics/names.rs: const API_CALL_DURATION_METRIC *)
let api_call_duration_metric = "codex.api_request.duration_ms"

(* otel/src/metrics/names.rs: const SSE_EVENT_COUNT_METRIC *)
let sse_event_count_metric = "codex.sse_event"

(* otel/src/metrics/names.rs: const SSE_EVENT_DURATION_METRIC *)
let sse_event_duration_metric = "codex.sse_event.duration_ms"

(* otel/src/metrics/names.rs: const WEBSOCKET_CONNECT_COUNT_METRIC *)
let websocket_connect_count_metric = "codex.websocket.connect"

(* otel/src/metrics/names.rs: const WEBSOCKET_CONNECT_DURATION_METRIC *)
let websocket_connect_duration_metric = "codex.websocket.connect.duration_ms"

(* otel/src/metrics/names.rs: const WEBSOCKET_REQUEST_COUNT_METRIC *)
let websocket_request_count_metric = "codex.websocket.request"

(* otel/src/metrics/names.rs: const WEBSOCKET_CONTINUATION_COUNT_METRIC *)
let websocket_continuation_count_metric = "codex.websocket.continuation"

(* otel/src/metrics/names.rs: const WEBSOCKET_REQUEST_DURATION_METRIC *)
let websocket_request_duration_metric = "codex.websocket.request.duration_ms"

(* otel/src/metrics/names.rs: const WEBSOCKET_EVENT_COUNT_METRIC *)
let websocket_event_count_metric = "codex.websocket.event"

(* otel/src/metrics/names.rs: const WEBSOCKET_EVENT_DURATION_METRIC *)
let websocket_event_duration_metric = "codex.websocket.event.duration_ms"

(* otel/src/metrics/names.rs: const RESPONSES_API_OVERHEAD_DURATION_METRIC *)
let responses_api_overhead_duration_metric = "codex.responses_api_overhead.duration_ms"

(* otel/src/metrics/names.rs: const RESPONSES_API_INFERENCE_TIME_DURATION_METRIC *)
let responses_api_inference_time_duration_metric = "codex.responses_api_inference_time.duration_ms"

(* otel/src/metrics/names.rs: const RESPONSES_API_ENGINE_IAPI_TTFT_DURATION_METRIC *)
let responses_api_engine_iapi_ttft_duration_metric = "codex.responses_api_engine_iapi_ttft.duration_ms"

(* otel/src/metrics/names.rs: const RESPONSES_API_ENGINE_SERVICE_TTFT_DURATION_METRIC *)
let responses_api_engine_service_ttft_duration_metric = "codex.responses_api_engine_service_ttft.duration_ms"

(* otel/src/metrics/names.rs: const RESPONSES_API_ENGINE_IAPI_TBT_DURATION_METRIC *)
let responses_api_engine_iapi_tbt_duration_metric = "codex.responses_api_engine_iapi_tbt.duration_ms"

(* otel/src/metrics/names.rs: const RESPONSES_API_ENGINE_SERVICE_TBT_DURATION_METRIC *)
let responses_api_engine_service_tbt_duration_metric = "codex.responses_api_engine_service_tbt.duration_ms"

(* otel/src/metrics/names.rs: const REASONING_REPLAY_COUNT_METRIC *)
let reasoning_replay_count_metric = "codex.responses.reasoning_replay"

(* otel/src/metrics/names.rs: const REASONING_ITEMS_REMOVED_METRIC *)
let reasoning_items_removed_metric = "codex.responses.reasoning_items_removed"

(* otel/src/metrics/names.rs: const TURN_E2E_DURATION_METRIC *)
let turn_e2e_duration_metric = "codex.turn.e2e_duration_ms"

(* otel/src/metrics/names.rs: const TURN_TTFT_DURATION_METRIC *)
let turn_ttft_duration_metric = "codex.turn.ttft.duration_ms"

(* otel/src/metrics/names.rs: const TURN_TTFM_DURATION_METRIC *)
let turn_ttfm_duration_metric = "codex.turn.ttfm.duration_ms"

(* otel/src/metrics/names.rs: const TURN_PRE_SAMPLING_DURATION_METRIC *)
let turn_pre_sampling_duration_metric = "codex.turn.pre_sampling.duration_ms"

(* otel/src/metrics/names.rs: const TURN_CRITICAL_PATH_CAPTURE_METRIC *)
let turn_critical_path_capture_metric = "codex.turn.critical_path.capture"

(* otel/src/metrics/names.rs: const TURN_CRITICAL_PATH_DURATION_METRIC *)
let turn_critical_path_duration_metric = "codex.turn.critical_path.duration_ms"

(* otel/src/metrics/names.rs: const TURN_CRITICAL_PATH_COMPONENT_METRIC *)
let turn_critical_path_component_metric = "codex.turn.critical_path.component_ms"

(* otel/src/metrics/names.rs: const TURN_NETWORK_PROXY_METRIC *)
let turn_network_proxy_metric = "codex.turn.network_proxy"

(* otel/src/metrics/names.rs: const TURN_MEMORY_METRIC *)
let turn_memory_metric = "codex.turn.memory"

(* otel/src/metrics/names.rs: const TURN_TOOL_CALL_METRIC *)
let turn_tool_call_metric = "codex.turn.tool.call"

(* otel/src/metrics/names.rs: const TURN_TOKEN_USAGE_METRIC *)
let turn_token_usage_metric = "codex.turn.token_usage"

(* otel/src/metrics/names.rs: const TURN_COST_MICROUSD_METRIC *)
let turn_cost_microusd_metric = "codex.turn.cost_microusd"

(* otel/src/metrics/names.rs: const TURN_UNIFIED_EXEC_RUNNING_PROCESSES_METRIC *)
let turn_unified_exec_running_processes_metric = "codex.turn.unified_exec.running_processes"

(* otel/src/metrics/names.rs: const GUARDIAN_REVIEW_COUNT_METRIC *)
let guardian_review_count_metric = "codex.guardian.review"

(* otel/src/metrics/names.rs: const GUARDIAN_REVIEW_DURATION_METRIC *)
let guardian_review_duration_metric = "codex.guardian.review.duration_ms"

(* otel/src/metrics/names.rs: const GUARDIAN_REVIEW_TTFT_DURATION_METRIC *)
let guardian_review_ttft_duration_metric = "codex.guardian.review.ttft.duration_ms"

(* otel/src/metrics/names.rs: const GUARDIAN_REVIEW_TOKEN_USAGE_METRIC *)
let guardian_review_token_usage_metric = "codex.guardian.review.token_usage"

(* otel/src/metrics/names.rs: const GUARDIAN_REVIEW_TRUNCATION_METRIC *)
let guardian_review_truncation_metric = "codex.guardian.review.truncation"

(* otel/src/metrics/names.rs: const GUARDIAN_REVIEW_TRUNCATION_BYTES_METRIC *)
let guardian_review_truncation_bytes_metric = "codex.guardian.review.truncation.bytes"

(* otel/src/metrics/names.rs: const GOAL_CREATED_METRIC *)
let goal_created_metric = "codex.goal.created"

(* otel/src/metrics/names.rs: const GOAL_RESUMED_METRIC *)
let goal_resumed_metric = "codex.goal.resumed"

(* otel/src/metrics/names.rs: const GOAL_COMPLETED_METRIC *)
let goal_completed_metric = "codex.goal.completed"

(* otel/src/metrics/names.rs: const GOAL_BUDGET_LIMITED_METRIC *)
let goal_budget_limited_metric = "codex.goal.budget_limited"

(* otel/src/metrics/names.rs: const GOAL_USAGE_LIMITED_METRIC *)
let goal_usage_limited_metric = "codex.goal.usage_limited"

(* otel/src/metrics/names.rs: const GOAL_BLOCKED_METRIC *)
let goal_blocked_metric = "codex.goal.blocked"

(* otel/src/metrics/names.rs: const GOAL_TOKEN_COUNT_METRIC *)
let goal_token_count_metric = "codex.goal.token_count"

(* otel/src/metrics/names.rs: const GOAL_DURATION_SECONDS_METRIC *)
let goal_duration_seconds_metric = "codex.goal.duration_s"

(* otel/src/metrics/names.rs: const PLUGIN_INSTALL_ELICITATION_SENT_METRIC *)
let plugin_install_elicitation_sent_metric = "codex.plugins.install_elicitation.sent"

(* otel/src/metrics/names.rs: const PLUGIN_INSTALL_SUGGESTION_METRIC *)
let plugin_install_suggestion_metric = "codex.plugins.install_suggestion"

(* otel/src/metrics/names.rs: const CURATED_PLUGINS_STARTUP_SYNC_METRIC *)
let curated_plugins_startup_sync_metric = "codex.plugins.startup_sync"

(* otel/src/metrics/names.rs: const CURATED_PLUGINS_STARTUP_SYNC_FINAL_METRIC *)
let curated_plugins_startup_sync_final_metric = "codex.plugins.startup_sync.final"

(* otel/src/metrics/names.rs: const HOOK_RUN_METRIC *)
let hook_run_metric = "codex.hooks.run"

(* otel/src/metrics/names.rs: const HOOK_RUN_DURATION_METRIC *)
let hook_run_duration_metric = "codex.hooks.run.duration_ms"

(* otel/src/metrics/names.rs: const STARTUP_PHASE_DURATION_METRIC *)
let startup_phase_duration_metric = "codex.startup.phase.duration_ms"

(* otel/src/metrics/names.rs: const STARTUP_PREWARM_DURATION_METRIC *)
let startup_prewarm_duration_metric = "codex.startup_prewarm.duration_ms"

(* otel/src/metrics/names.rs: const STARTUP_PREWARM_AGE_AT_FIRST_TURN_METRIC *)
let startup_prewarm_age_at_first_turn_metric = "codex.startup_prewarm.age_at_first_turn_ms"

(* otel/src/metrics/names.rs: const THREAD_STARTED_METRIC *)
let thread_started_metric = "codex.thread.started"

(* otel/src/metrics/names.rs: const ADDITIONAL_CONTEXT_COUNT_METRIC *)
let additional_context_count_metric = "codex.additional_context"

(* otel/src/metrics/names.rs: const ADDITIONAL_CONTEXT_VALUE_BYTES_METRIC *)
let additional_context_value_bytes_metric = "codex.additional_context.value_bytes"

(* otel/src/metrics/names.rs: static ADDITIONAL_CONTEXT_VALUE_BYTES_BUCKETS *)
let additional_context_value_bytes_buckets = "codex.thread.skills.enabled_total"

(* otel/src/metrics/names.rs: const THREAD_SKILLS_ENABLED_TOTAL_METRIC *)
let thread_skills_enabled_total_metric = "codex.thread.skills.enabled_total"

(* otel/src/metrics/names.rs: const THREAD_SKILLS_KEPT_TOTAL_METRIC *)
let thread_skills_kept_total_metric = "codex.thread.skills.kept_total"

(* otel/src/metrics/names.rs: const THREAD_SKILLS_DESCRIPTION_TRUNCATED_CHARS_METRIC *)
let thread_skills_description_truncated_chars_metric = "codex.thread.skills.description_truncated_chars"

(* otel/src/metrics/names.rs: const THREAD_SKILLS_TRUNCATED_METRIC *)
let thread_skills_truncated_metric = "codex.thread.skills.truncated"

(* otel/src/metrics/names.rs: const THREAD_TOOLS_NAMESPACES_TOTAL_METRIC *)
let thread_tools_namespaces_total_metric = "codex.thread.tools.namespaces_total"

(* otel/src/metrics/names.rs: const THREAD_TOOLS_FRAGMENT_BYTES_METRIC *)
let thread_tools_fragment_bytes_metric = "codex.thread.tools.fragment_bytes"

(* otel/src/metrics/names.rs: const TOOL_REGISTRATIONS_METRIC *)
let tool_registrations_metric = "codex.tools.registered"

(* otel/src/metrics/names.rs: const TOOL_REGISTRATIONS_METRIC_BUCKETS *)
let tool_registrations_metric_buckets = "otel/TOOL_REGISTRATIONS_METRIC_BUCKETS"

(* otel/src/metrics/names.rs: static THREAD_TOOLS_METRIC_BUCKETS *)
let thread_tools_metric_buckets = "codex.tools.incremental_updates"

(* otel/src/metrics/names.rs: const TOOL_INCREMENTAL_UPDATES_METRIC *)
let tool_incremental_updates_metric = "codex.tools.incremental_updates"

(* otel/src/metrics/names.rs: const TOOL_SPEC_DESCRIPTION_BYTES_METRIC *)
let tool_spec_description_bytes_metric = "codex.tools.spec_description_bytes"

(* otel/src/metrics/names.rs: static TOOL_SPEC_DESCRIPTION_BYTES_METRIC_BUCKETS *)
let tool_spec_description_bytes_metric_buckets = "codex.tools.exec_entry_updates"

(* otel/src/metrics/names.rs: const EXEC_TOOL_ENTRY_UPDATES_METRIC *)
let exec_tool_entry_updates_metric = "codex.tools.exec_entry_updates"

(* otel/src/metrics/names.rs: const EXEC_TOOL_UPDATE_BYTES_METRIC *)
let exec_tool_update_bytes_metric = "codex.tools.exec_update_bytes"

(* otel/src/metrics/names.rs: static THREAD_SKILLS_COUNT_METRIC_BUCKETS *)
let thread_skills_count_metric_buckets = "otel/THREAD_SKILLS_COUNT_METRIC_BUCKETS"

(* otel/src/metrics/names.rs: static THREAD_SKILLS_DESCRIPTION_TRUNCATED_CHARS_BUCKETS *)
let thread_skills_description_truncated_chars_buckets = "otel/THREAD_SKILLS_DESCRIPTION_TRUNCATED_CHARS_BUCKETS"

(* otel/src/metrics/names.rs: const THREAD_SKILLS_TRUNCATED_BUCKETS *)
let thread_skills_truncated_buckets = "otel/THREAD_SKILLS_TRUNCATED_BUCKETS"

(* otel/src/metrics/process.rs: fn record_process_start_once *)
let record_process_start_once ~metrics:metrics ~originator:originator () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/process.rs" ~name:"record_process_start_once" ~params:[("metrics", metrics); ("originator", originator)] ~literals:[] ~numbers:["1"] ~calls:["compare_exchange"; "is_err"; "counter"; "bounded_originator_tag_value"]

(* otel/src/metrics/runtime_metrics.rs: struct RuntimeMetricTotals *)
type runtime_metric_totals = {
  runtime_metric_totals_count : int64;
  runtime_metric_totals_duration_ms : int64;
}

(* otel/src/metrics/runtime_metrics.rs: fn responses_api_summary *)
let responses_api_summary  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/runtime_metrics.rs" ~name:"responses_api_summary" ~params:[] ~literals:[] ~numbers:[] ~calls:["default"]

(* otel/src/metrics/tags.rs: const APP_VERSION_TAG *)
let app_version_tag = "app.version"

(* otel/src/metrics/tags.rs: const AUTH_MODE_TAG *)
let auth_mode_tag = "auth_mode"

(* otel/src/metrics/tags.rs: const MODEL_TAG *)
let model_tag = "model"

(* otel/src/metrics/tags.rs: const ORIGINATOR_TAG *)
let originator_tag = "originator"

(* otel/src/metrics/tags.rs: const SERVICE_NAME_TAG *)
let service_name_tag = "service_name"

(* otel/src/metrics/tags.rs: const SESSION_SOURCE_TAG *)
let session_source_tag = "session_source"

(* otel/src/metrics/tags.rs: fn bounded_originator_tag_value *)
let bounded_originator_tag_value ~originator:originator () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/tags.rs" ~name:"bounded_originator_tag_value" ~params:[("originator", originator)] ~literals:[] ~numbers:[] ~calls:["sanitize_metric_tag_value"; "iter"; "copied"; "find"; "as_str"; "unwrap_or"]

(* otel/src/metrics/tags.rs: struct SessionMetricTagValues *)
type session_metric_tag_values = {
  session_metric_tag_values_auth_mode : Codex_json.t option;
  session_metric_tag_values_session_source : Codex_json.t;
  session_metric_tag_values_originator : Codex_json.t;
  session_metric_tag_values_service_name : Codex_json.t option;
  session_metric_tag_values_model : Codex_json.t;
  session_metric_tag_values_app_version : Codex_json.t;
}

(* otel/src/metrics/tags.rs: fn into_tags *)
let into_tags  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/tags.rs" ~name:"into_tags" ~params:[] ~literals:[] ~numbers:["6"] ~calls:["with_capacity"; "push_optional_tag"]

(* otel/src/network_policy.rs: trait GatewayTokenProvider *)
let gateway_token_provider_methods = [ "access_token" ]
type gateway_token_provider = { gateway_token_provider_call : string -> Codex_json.t -> Codex_json.t }

(* otel/src/otlp.rs: fn build_grpc_tls_config *)
let build_grpc_tls_config ~endpoint:endpoint ~tls_config:tls_config ~tls:tls () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/otlp.rs" ~name:"build_grpc_tls_config" ~params:[("endpoint", endpoint); ("tls_config", tls_config); ("tls", tls)] ~literals:["OTLP gRPC endpoint {endpoint} does not include a host"; "client_certificate and client_private_key must both be provided for mTLS"] ~numbers:[] ~calls:["parse"; "host"; "ok_or_else"; "config_error"; "domain_name"; "to_owned"; "as_ref"; "let"; "read_bytes"; "ca_certificate"; "from_pem"; "identity"]

(* otel/src/otlp.rs: fn current_tokio_runtime_is_multi_thread *)
let current_tokio_runtime_is_multi_thread  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/otlp.rs" ~name:"current_tokio_runtime_is_multi_thread" ~params:[] ~literals:[] ~numbers:[] ~calls:["try_current"; "runtime_flavor"]

(* otel/src/provider.rs: struct OtelProvider *)
type otel_provider = {
  otel_provider_logger : Codex_json.t option;
  otel_provider_tracer_provider : Codex_json.t option;
  otel_provider_tracer : Codex_json.t option;
  otel_provider_metrics : Codex_json.t option;
  otel_provider_headers_helper : Codex_json.t option;
  otel_provider_shutdown_started : Codex_json.t;
  otel_provider_shutdown_worker : Codex_json.t option;
}

(* otel/src/provider.rs: fn try_new_http_traces *)
let try_new_http_traces ~settings:settings () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"try_new_http_traces" ~params:[("settings", settings)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/provider.rs: fn try_new_http_metrics *)
let try_new_http_metrics ~settings:settings () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"try_new_http_metrics" ~params:[("settings", settings)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/provider.rs: fn logger_layer *)
let logger_layer  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"logger_layer" ~params:[] ~literals:[] ~numbers:[] ~calls:["logger_export_layer"; "map"; "with_filter"; "filter_fn"]

(* otel/src/provider.rs: fn logger_export_layer *)
let logger_export_layer  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"logger_export_layer" ~params:[] ~literals:[] ~numbers:[] ~calls:["as_ref"; "map"]

(* otel/src/provider.rs: fn tracing_layer *)
let tracing_layer  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"tracing_layer" ~params:[] ~literals:[] ~numbers:[] ~calls:["as_ref"; "map"; "layer"; "with_tracer"; "clone"; "with_filter"; "filter_fn"]

(* otel/src/provider.rs: fn reloadable_tracing_layer *)
let reloadable_tracing_layer ~service_name:service_name () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"reloadable_tracing_layer" ~params:[("service_name", service_name)] ~literals:[] ~numbers:[] ~calls:["layer"; "with_tracer"; "with_filter"; "filter_fn"]

(* otel/src/provider.rs: fn codex_export_filter *)
let codex_export_filter ~meta:meta () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"codex_export_filter" ~params:[("meta", meta)] ~literals:[] ~numbers:[] ~calls:["log_export_filter"]

(* otel/src/provider.rs: fn log_export_filter *)
let log_export_filter ~meta:meta () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/provider.rs" ~name:"log_export_filter" ~params:[("meta", meta)] ~literals:[] ~numbers:[] ~calls:["is_log_export_target"; "target"]

(* otel/src/provider/exporters.rs: enum BlockingMetricsDestination *)
type blocking_metrics_destination =
  | Blocking_metrics_destination_Statsig of Codex_json.t
  | Blocking_metrics_destination_OtlpJson of Codex_json.t

(* otel/src/skill_invocation.rs: enum SkillInvocationType *)
type skill_invocation_type =
  | Skill_invocation_type_Explicit of Codex_json.t
  | Skill_invocation_type_Implicit of Codex_json.t

(* otel/src/skill_invocation.rs: fn with_user_id *)
let with_user_id ~user_id:user_id () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/skill_invocation.rs" ~name:"with_user_id" ~params:[("user_id", user_id)] ~literals:[] ~numbers:[] ~calls:[]

(* otel/src/subagent.rs: enum SubagentTurnStatus *)
type subagent_turn_status =
  | Subagent_turn_status_Started of Codex_json.t
  | Subagent_turn_status_Completed of Codex_json.t
  | Subagent_turn_status_Failed of Codex_json.t
  | Subagent_turn_status_Interrupted of Codex_json.t
  | Subagent_turn_status_Suspended of Codex_json.t

(* otel/src/subagent.rs: enum SubagentStopAction *)
type subagent_stop_action =
  | Subagent_stop_action_Close of Codex_json.t
  | Subagent_stop_action_Interrupt of Codex_json.t
  | Subagent_stop_action_Stop of Codex_json.t

(* otel/src/subagent.rs: fn record_multi_agent_spawned *)
let record_multi_agent_spawned ~root_thread_id:root_thread_id ~parent_turn_id:parent_turn_id ~child_thread_id:child_thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/subagent.rs" ~name:"record_multi_agent_spawned" ~params:[("root_thread_id", root_thread_id); ("parent_turn_id", parent_turn_id); ("child_thread_id", child_thread_id)] ~literals:["unknown"] ~numbers:[] ~calls:["unwrap_or"; "subagent_counter"]

(* otel/src/subagent.rs: fn record_multi_agent_turn_lifecycle *)
let record_multi_agent_turn_lifecycle ~turn_id:turn_id ~turn_kind:turn_kind ~status:status () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/subagent.rs" ~name:"record_multi_agent_turn_lifecycle" ~params:[("turn_id", turn_id); ("turn_kind", turn_kind); ("status", status)] ~literals:["unknown"; "turn_kind"; "status"; "error_kind"; "abort_reason"] ~numbers:[] ~calls:["let"; "from"; "map"; "into"; "unwrap_or"; "subagent_counter"]

(* otel/src/subagent.rs: fn record_multi_agent_stop_accepted *)
let record_multi_agent_stop_accepted ~root_thread_id:root_thread_id ~child_thread_id:child_thread_id ~call_id:call_id ~action:action ~previous_status:previous_status () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/subagent.rs" ~name:"record_multi_agent_stop_accepted" ~params:[("root_thread_id", root_thread_id); ("child_thread_id", child_thread_id); ("call_id", call_id); ("action", action); ("previous_status", previous_status)] ~literals:["root"; "subagent"; "unknown"; "caller"; "action"; "previous_status"] ~numbers:[] ~calls:["from"; "into"; "map_or"; "unwrap_or"; "subagent_counter"]

(* otel/src/tool_result.rs: struct ToolResultEvent *)
type tool_result_event = {
  tool_result_event_tool_name : Codex_json.t;
  tool_result_event_call_id : Codex_json.t;
  tool_result_event_arguments : Codex_json.t;
  tool_result_event_mcp_server : Codex_json.t;
  tool_result_event_mcp_server_origin : Codex_json.t;
  tool_result_event_duration : Codex_json.t;
  tool_result_event_success : bool;
  tool_result_event_output : Codex_json.t;
}

(* otel/src/tool_result.rs: fn emit_tool_result *)
let emit_tool_result ~telemetry:telemetry ~limits:limits ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/tool_result.rs" ~name:"emit_tool_result" ~params:[("telemetry", telemetry); ("limits", limits); ("event", event)] ~literals:["codex.tool_result"; "builtin"; "mcp"] ~numbers:[] ~calls:["tool_namespace"; "telemetry_preview"; "next_tool_result_seq"; "as_millis"; "len"; "lines"; "count"; "is_empty"]

(* otel/src/tool_result.rs: struct ToolResultPreview *)
type tool_result_preview = {
  tool_result_preview_text : Codex_json.t;
  tool_result_preview_truncated : bool;
}

(* otel/src/tool_result.rs: fn telemetry_preview *)
let telemetry_preview ~content:content ~limits:limits () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/tool_result.rs" ~name:"telemetry_preview" ~params:[("content", content); ("limits", limits)] ~literals:["\\n"] ~numbers:[] ~calls:["take_bytes_at_char_boundary"; "len"; "is_empty"; "ends_with"]

(* otel/src/trace_context.rs: fn current_span_w3c_trace_context *)
let current_span_w3c_trace_context  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"current_span_w3c_trace_context" ~params:[] ~literals:[] ~numbers:[] ~calls:["span_w3c_trace_context"; "current"]

(* otel/src/trace_context.rs: fn span_w3c_trace_context *)
let span_w3c_trace_context ~span:span () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"span_w3c_trace_context" ~params:[("span", span)] ~literals:[] ~numbers:[] ~calls:["w3c_trace_context_from_context"; "context"]

(* otel/src/trace_context.rs: fn w3c_trace_context_from_context *)
let w3c_trace_context_from_context ~context:context () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"w3c_trace_context_from_context" ~params:[("context", context)] ~literals:["tracestate"; "traceparent"] ~numbers:[] ~calls:["span"; "span_context"; "is_valid"; "new"; "inject_context"; "remove"; "tracestate_entries"; "read"; "unwrap_or_else"; "merge_tracestate_entries"; "as_deref"]

(* otel/src/trace_context.rs: fn set_tracestate_entries *)
let set_tracestate_entries ~entries:entries () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"set_tracestate_entries" ~params:[("entries", entries)] ~literals:[] ~numbers:[] ~calls:["validate_tracestate_entries"; "tracestate_entries"; "write"; "unwrap_or_else"]

(* otel/src/trace_context.rs: fn context_from_w3c_trace_context *)
let context_from_w3c_trace_context ~trace:trace () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"context_from_w3c_trace_context" ~params:[("trace", trace)] ~literals:[] ~numbers:[] ~calls:["context_from_trace_headers"; "as_deref"]

(* otel/src/trace_context.rs: fn set_parent_from_w3c_trace_context *)
let set_parent_from_w3c_trace_context ~span:span ~trace:trace () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"set_parent_from_w3c_trace_context" ~params:[("span", span); ("trace", trace)] ~literals:[] ~numbers:[] ~calls:["context_from_w3c_trace_context"; "set_parent_from_context"]

(* otel/src/trace_context.rs: fn set_parent_from_context *)
let set_parent_from_context ~span:span ~context:context () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"set_parent_from_context" ~params:[("span", span); ("context", context)] ~literals:[] ~numbers:[] ~calls:["set_parent"]

(* otel/src/trace_context.rs: fn traceparent_context_from_env *)
let traceparent_context_from_env  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"traceparent_context_from_env" ~params:[] ~literals:[] ~numbers:[] ~calls:["get_or_init"; "clone"]

(* otel/src/trace_context.rs: fn validate_tracestate_entries *)
let validate_tracestate_entries ~entries:entries () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/trace_context.rs" ~name:"validate_tracestate_entries" ~params:[("entries", entries)] ~literals:["invalid configured tracestate: {err}"] ~numbers:[] ~calls:["iter"; "map"; "encode_tracestate_member_fields"; "from_key_value"; "as_str"; "map_err"; "new"]

let codex_provider_surface_otel_registry = [
  ("otel", "otel/src/additional_context.rs", "struct", "AdditionalContextKeyEvent", "additional_context_key_event");
  ("otel", "otel/src/agent_response.rs", "struct", "AgentResponseContext", "agent_response_context");
  ("otel", "otel/src/agent_response.rs", "struct", "AgentResponseLogger", "agent_response_logger");
  ("otel", "otel/src/auth_storage.rs", "fn", "with_phase", "with_phase");
  ("otel", "otel/src/auth_storage.rs", "fn", "record_secure_error", "record_secure_error");
  ("otel", "otel/src/auth_storage.rs", "fn", "record_save_failure", "record_save_failure");
  ("otel", "otel/src/auth_storage.rs", "fn", "record_load_attempt", "record_load_attempt");
  ("otel", "otel/src/auth_storage.rs", "fn", "record_save_attempt", "record_save_attempt");
  ("otel", "otel/src/auth_storage.rs", "fn", "record_delete_attempt", "record_delete_attempt");
  ("otel", "otel/src/auth_storage/originator.rs", "struct", "AuthStorageOriginator", "auth_storage_originator");
  ("otel", "otel/src/auth_storage/originator.rs", "fn", "from_client_name", "from_client_name");
  ("otel", "otel/src/auth_storage/originator.rs", "fn", "sync_scope", "sync_scope");
  ("otel", "otel/src/config.rs", "const", "STATSIG_OTLP_HTTP_ENDPOINT", "statsig_otlp_http_endpoint");
  ("otel", "otel/src/config.rs", "struct", "OtelSettings", "otel_settings");
  ("otel", "otel/src/config.rs", "struct", "StatsigMetricsSettings", "statsig_metrics_settings");
  ("otel", "otel/src/config.rs", "enum", "OtelHttpProtocol", "otel_http_protocol");
  ("otel", "otel/src/config.rs", "struct", "OtelTlsConfig", "otel_tls_config");
  ("otel", "otel/src/events/session_telemetry.rs", "struct", "AuthEnvTelemetryMetadata", "auth_env_telemetry_metadata");
  ("otel", "otel/src/events/session_telemetry.rs", "struct", "SessionTelemetryMetadata", "session_telemetry_metadata");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "without_sse_delta_logs", "without_sse_delta_logs");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_tool_result_log_config", "with_tool_result_log_config");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_auth_env", "with_auth_env");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_app_server_client", "with_app_server_client");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_model", "with_model");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_inference_request", "with_inference_request");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics_service_name", "with_metrics_service_name");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_product_sku", "with_product_sku");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics", "with_metrics");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics_without_metadata_tags", "with_metrics_without_metadata_tags");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_metrics_config", "with_metrics_config");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "with_provider_metrics", "with_provider_metrics");
  ("otel", "otel/src/events/session_telemetry.rs", "fn", "log_tool_result_with_tags", "log_tool_result_with_tags");
  ("otel", "otel/src/lib.rs", "fn", "install_global_metrics", "install_global_metrics");
  ("otel", "otel/src/lib.rs", "fn", "start_global_timer", "start_global_timer");
  ("otel", "otel/src/lib.rs", "fn", "global_statsig_metrics_settings", "global_statsig_metrics_settings");
  ("otel", "otel/src/metrics/buffered.rs", "struct", "BufferedMetrics", "buffered_metrics");
  ("otel", "otel/src/metrics/buffered.rs", "fn", "record_global_operation", "record_global_operation");
  ("otel", "otel/src/metrics/buffered.rs", "fn", "record_global_duration", "record_global_duration");
  ("otel", "otel/src/metrics/catalog_lookups.rs", "fn", "scope_with_endpoint", "scope_with_endpoint");
  ("otel", "otel/src/metrics/config.rs", "fn", "with_http_client_factory", "with_http_client_factory");
  ("otel", "otel/src/metrics/config.rs", "fn", "with_resource_attributes", "with_resource_attributes");
  ("otel", "otel/src/metrics/config.rs", "fn", "with_export_interval", "with_export_interval");
  ("otel", "otel/src/metrics/config.rs", "fn", "with_runtime_reader", "with_runtime_reader");
  ("otel", "otel/src/metrics/mod.rs", "fn", "record_model_catalog_lookup", "record_model_catalog_lookup");
  ("otel", "otel/src/metrics/names.rs", "const", "TOOL_CALL_COUNT_METRIC", "tool_call_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TOOL_CALL_DURATION_METRIC", "tool_call_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "EXEC_COMMAND_DURATION_TOTAL_METRIC", "exec_command_duration_total_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "EXEC_COMMAND_COUNT_METRIC", "exec_command_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "EXEC_COMMAND_INITIAL_OUTPUT_COLLECTION_TOTAL_METRIC", "exec_command_initial_output_collection_total_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "EXEC_COMMAND_INITIAL_OUTPUT_COLLECTION_COUNT_METRIC", "exec_command_initial_output_collection_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TOOL_CALL_UNIFIED_EXEC_METRIC", "tool_call_unified_exec_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "MULTI_AGENT_SPAWN_FAILURE_METRIC", "multi_agent_spawn_failure_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "MULTI_AGENT_SPAWN_PHASE_DURATION_METRIC", "multi_agent_spawn_phase_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "MULTI_AGENT_TURN_LIFECYCLE_METRIC", "multi_agent_turn_lifecycle_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "MULTI_AGENT_SPAWNED_METRIC", "multi_agent_spawned_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "MULTI_AGENT_STOP_ACCEPTED_METRIC", "multi_agent_stop_accepted_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "ARTIFACT_OPERATION_STARTED_METRIC", "artifact_operation_started_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "ARTIFACT_OPERATION_EXPECTED_OUTPUT_COUNT_METRIC", "artifact_operation_expected_output_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "PROCESS_START_METRIC", "process_start_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "EXEC_SERVER_CLIENT_REQUEST_COUNT_METRIC", "exec_server_client_request_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "API_CALL_COUNT_METRIC", "api_call_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "API_CALL_DURATION_METRIC", "api_call_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "SSE_EVENT_COUNT_METRIC", "sse_event_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "SSE_EVENT_DURATION_METRIC", "sse_event_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "WEBSOCKET_CONNECT_COUNT_METRIC", "websocket_connect_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "WEBSOCKET_CONNECT_DURATION_METRIC", "websocket_connect_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "WEBSOCKET_REQUEST_COUNT_METRIC", "websocket_request_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "WEBSOCKET_CONTINUATION_COUNT_METRIC", "websocket_continuation_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "WEBSOCKET_REQUEST_DURATION_METRIC", "websocket_request_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "WEBSOCKET_EVENT_COUNT_METRIC", "websocket_event_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "WEBSOCKET_EVENT_DURATION_METRIC", "websocket_event_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "RESPONSES_API_OVERHEAD_DURATION_METRIC", "responses_api_overhead_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "RESPONSES_API_INFERENCE_TIME_DURATION_METRIC", "responses_api_inference_time_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "RESPONSES_API_ENGINE_IAPI_TTFT_DURATION_METRIC", "responses_api_engine_iapi_ttft_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "RESPONSES_API_ENGINE_SERVICE_TTFT_DURATION_METRIC", "responses_api_engine_service_ttft_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "RESPONSES_API_ENGINE_IAPI_TBT_DURATION_METRIC", "responses_api_engine_iapi_tbt_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "RESPONSES_API_ENGINE_SERVICE_TBT_DURATION_METRIC", "responses_api_engine_service_tbt_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "REASONING_REPLAY_COUNT_METRIC", "reasoning_replay_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "REASONING_ITEMS_REMOVED_METRIC", "reasoning_items_removed_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_E2E_DURATION_METRIC", "turn_e2e_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_TTFT_DURATION_METRIC", "turn_ttft_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_TTFM_DURATION_METRIC", "turn_ttfm_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_PRE_SAMPLING_DURATION_METRIC", "turn_pre_sampling_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_CRITICAL_PATH_CAPTURE_METRIC", "turn_critical_path_capture_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_CRITICAL_PATH_DURATION_METRIC", "turn_critical_path_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_CRITICAL_PATH_COMPONENT_METRIC", "turn_critical_path_component_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_NETWORK_PROXY_METRIC", "turn_network_proxy_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_MEMORY_METRIC", "turn_memory_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_TOOL_CALL_METRIC", "turn_tool_call_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_TOKEN_USAGE_METRIC", "turn_token_usage_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_COST_MICROUSD_METRIC", "turn_cost_microusd_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TURN_UNIFIED_EXEC_RUNNING_PROCESSES_METRIC", "turn_unified_exec_running_processes_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GUARDIAN_REVIEW_COUNT_METRIC", "guardian_review_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GUARDIAN_REVIEW_DURATION_METRIC", "guardian_review_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GUARDIAN_REVIEW_TTFT_DURATION_METRIC", "guardian_review_ttft_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GUARDIAN_REVIEW_TOKEN_USAGE_METRIC", "guardian_review_token_usage_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GUARDIAN_REVIEW_TRUNCATION_METRIC", "guardian_review_truncation_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GUARDIAN_REVIEW_TRUNCATION_BYTES_METRIC", "guardian_review_truncation_bytes_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_CREATED_METRIC", "goal_created_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_RESUMED_METRIC", "goal_resumed_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_COMPLETED_METRIC", "goal_completed_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_BUDGET_LIMITED_METRIC", "goal_budget_limited_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_USAGE_LIMITED_METRIC", "goal_usage_limited_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_BLOCKED_METRIC", "goal_blocked_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_TOKEN_COUNT_METRIC", "goal_token_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "GOAL_DURATION_SECONDS_METRIC", "goal_duration_seconds_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "PLUGIN_INSTALL_ELICITATION_SENT_METRIC", "plugin_install_elicitation_sent_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "PLUGIN_INSTALL_SUGGESTION_METRIC", "plugin_install_suggestion_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "CURATED_PLUGINS_STARTUP_SYNC_METRIC", "curated_plugins_startup_sync_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "CURATED_PLUGINS_STARTUP_SYNC_FINAL_METRIC", "curated_plugins_startup_sync_final_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "HOOK_RUN_METRIC", "hook_run_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "HOOK_RUN_DURATION_METRIC", "hook_run_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "STARTUP_PHASE_DURATION_METRIC", "startup_phase_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "STARTUP_PREWARM_DURATION_METRIC", "startup_prewarm_duration_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "STARTUP_PREWARM_AGE_AT_FIRST_TURN_METRIC", "startup_prewarm_age_at_first_turn_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_STARTED_METRIC", "thread_started_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "ADDITIONAL_CONTEXT_COUNT_METRIC", "additional_context_count_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "ADDITIONAL_CONTEXT_VALUE_BYTES_METRIC", "additional_context_value_bytes_metric");
  ("otel", "otel/src/metrics/names.rs", "static", "ADDITIONAL_CONTEXT_VALUE_BYTES_BUCKETS", "additional_context_value_bytes_buckets");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_SKILLS_ENABLED_TOTAL_METRIC", "thread_skills_enabled_total_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_SKILLS_KEPT_TOTAL_METRIC", "thread_skills_kept_total_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_SKILLS_DESCRIPTION_TRUNCATED_CHARS_METRIC", "thread_skills_description_truncated_chars_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_SKILLS_TRUNCATED_METRIC", "thread_skills_truncated_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_TOOLS_NAMESPACES_TOTAL_METRIC", "thread_tools_namespaces_total_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_TOOLS_FRAGMENT_BYTES_METRIC", "thread_tools_fragment_bytes_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TOOL_REGISTRATIONS_METRIC", "tool_registrations_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TOOL_REGISTRATIONS_METRIC_BUCKETS", "tool_registrations_metric_buckets");
  ("otel", "otel/src/metrics/names.rs", "static", "THREAD_TOOLS_METRIC_BUCKETS", "thread_tools_metric_buckets");
  ("otel", "otel/src/metrics/names.rs", "const", "TOOL_INCREMENTAL_UPDATES_METRIC", "tool_incremental_updates_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "TOOL_SPEC_DESCRIPTION_BYTES_METRIC", "tool_spec_description_bytes_metric");
  ("otel", "otel/src/metrics/names.rs", "static", "TOOL_SPEC_DESCRIPTION_BYTES_METRIC_BUCKETS", "tool_spec_description_bytes_metric_buckets");
  ("otel", "otel/src/metrics/names.rs", "const", "EXEC_TOOL_ENTRY_UPDATES_METRIC", "exec_tool_entry_updates_metric");
  ("otel", "otel/src/metrics/names.rs", "const", "EXEC_TOOL_UPDATE_BYTES_METRIC", "exec_tool_update_bytes_metric");
  ("otel", "otel/src/metrics/names.rs", "static", "THREAD_SKILLS_COUNT_METRIC_BUCKETS", "thread_skills_count_metric_buckets");
  ("otel", "otel/src/metrics/names.rs", "static", "THREAD_SKILLS_DESCRIPTION_TRUNCATED_CHARS_BUCKETS", "thread_skills_description_truncated_chars_buckets");
  ("otel", "otel/src/metrics/names.rs", "const", "THREAD_SKILLS_TRUNCATED_BUCKETS", "thread_skills_truncated_buckets");
  ("otel", "otel/src/metrics/process.rs", "fn", "record_process_start_once", "record_process_start_once");
  ("otel", "otel/src/metrics/runtime_metrics.rs", "struct", "RuntimeMetricTotals", "runtime_metric_totals");
  ("otel", "otel/src/metrics/runtime_metrics.rs", "fn", "responses_api_summary", "responses_api_summary");
  ("otel", "otel/src/metrics/tags.rs", "const", "APP_VERSION_TAG", "app_version_tag");
  ("otel", "otel/src/metrics/tags.rs", "const", "AUTH_MODE_TAG", "auth_mode_tag");
  ("otel", "otel/src/metrics/tags.rs", "const", "MODEL_TAG", "model_tag");
  ("otel", "otel/src/metrics/tags.rs", "const", "ORIGINATOR_TAG", "originator_tag");
  ("otel", "otel/src/metrics/tags.rs", "const", "SERVICE_NAME_TAG", "service_name_tag");
  ("otel", "otel/src/metrics/tags.rs", "const", "SESSION_SOURCE_TAG", "session_source_tag");
  ("otel", "otel/src/metrics/tags.rs", "fn", "bounded_originator_tag_value", "bounded_originator_tag_value");
  ("otel", "otel/src/metrics/tags.rs", "struct", "SessionMetricTagValues", "session_metric_tag_values");
  ("otel", "otel/src/metrics/tags.rs", "fn", "into_tags", "into_tags");
  ("otel", "otel/src/network_policy.rs", "trait", "GatewayTokenProvider", "gateway_token_provider");
  ("otel", "otel/src/otlp.rs", "fn", "build_grpc_tls_config", "build_grpc_tls_config");
  ("otel", "otel/src/otlp.rs", "fn", "current_tokio_runtime_is_multi_thread", "current_tokio_runtime_is_multi_thread");
  ("otel", "otel/src/provider.rs", "struct", "OtelProvider", "otel_provider");
  ("otel", "otel/src/provider.rs", "fn", "try_new_http_traces", "try_new_http_traces");
  ("otel", "otel/src/provider.rs", "fn", "try_new_http_metrics", "try_new_http_metrics");
  ("otel", "otel/src/provider.rs", "fn", "logger_layer", "logger_layer");
  ("otel", "otel/src/provider.rs", "fn", "logger_export_layer", "logger_export_layer");
  ("otel", "otel/src/provider.rs", "fn", "tracing_layer", "tracing_layer");
  ("otel", "otel/src/provider.rs", "fn", "reloadable_tracing_layer", "reloadable_tracing_layer");
  ("otel", "otel/src/provider.rs", "fn", "codex_export_filter", "codex_export_filter");
  ("otel", "otel/src/provider.rs", "fn", "log_export_filter", "log_export_filter");
  ("otel", "otel/src/provider/exporters.rs", "enum", "BlockingMetricsDestination", "blocking_metrics_destination");
  ("otel", "otel/src/skill_invocation.rs", "enum", "SkillInvocationType", "skill_invocation_type");
  ("otel", "otel/src/skill_invocation.rs", "fn", "with_user_id", "with_user_id");
  ("otel", "otel/src/subagent.rs", "enum", "SubagentTurnStatus", "subagent_turn_status");
  ("otel", "otel/src/subagent.rs", "enum", "SubagentStopAction", "subagent_stop_action");
  ("otel", "otel/src/subagent.rs", "fn", "record_multi_agent_spawned", "record_multi_agent_spawned");
  ("otel", "otel/src/subagent.rs", "fn", "record_multi_agent_turn_lifecycle", "record_multi_agent_turn_lifecycle");
  ("otel", "otel/src/subagent.rs", "fn", "record_multi_agent_stop_accepted", "record_multi_agent_stop_accepted");
  ("otel", "otel/src/tool_result.rs", "struct", "ToolResultEvent", "tool_result_event");
  ("otel", "otel/src/tool_result.rs", "fn", "emit_tool_result", "emit_tool_result");
  ("otel", "otel/src/tool_result.rs", "struct", "ToolResultPreview", "tool_result_preview");
  ("otel", "otel/src/tool_result.rs", "fn", "telemetry_preview", "telemetry_preview");
  ("otel", "otel/src/trace_context.rs", "fn", "current_span_w3c_trace_context", "current_span_w3c_trace_context");
  ("otel", "otel/src/trace_context.rs", "fn", "span_w3c_trace_context", "span_w3c_trace_context");
  ("otel", "otel/src/trace_context.rs", "fn", "w3c_trace_context_from_context", "w3c_trace_context_from_context");
  ("otel", "otel/src/trace_context.rs", "fn", "set_tracestate_entries", "set_tracestate_entries");
  ("otel", "otel/src/trace_context.rs", "fn", "context_from_w3c_trace_context", "context_from_w3c_trace_context");
  ("otel", "otel/src/trace_context.rs", "fn", "set_parent_from_w3c_trace_context", "set_parent_from_w3c_trace_context");
  ("otel", "otel/src/trace_context.rs", "fn", "set_parent_from_context", "set_parent_from_context");
  ("otel", "otel/src/trace_context.rs", "fn", "traceparent_context_from_env", "traceparent_context_from_env");
  ("otel", "otel/src/trace_context.rs", "fn", "validate_tracestate_entries", "validate_tracestate_entries");
]
let codex_provider_surface_otel_registry_count = 181
