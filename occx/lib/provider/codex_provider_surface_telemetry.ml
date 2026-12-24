(* Provider surface completion: upstream pub items in
   analytics, feedback, statsig whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24). *)

(* analytics/src/accepted_lines.rs: struct AcceptedLineCounts *)
type accepted_line_counts = {
  accepted_line_counts_accepted_added_lines : int64;
  accepted_line_counts_accepted_deleted_lines : int64;
}

(* analytics/src/accepted_lines.rs: struct AcceptedLineFingerprintEventInput *)
type accepted_line_fingerprint_event_input = {
  accepted_line_fingerprint_event_input_event_type : Codex_json.t;
  accepted_line_fingerprint_event_input_turn_id : string;
  accepted_line_fingerprint_event_input_thread_id : string;
  accepted_line_fingerprint_event_input_product_surface : string option;
  accepted_line_fingerprint_event_input_model_slug : string option;
  accepted_line_fingerprint_event_input_completed_at : int64;
  accepted_line_fingerprint_event_input_repo_hash : string option;
  accepted_line_fingerprint_event_input_accepted_added_lines : int64;
  accepted_line_fingerprint_event_input_accepted_deleted_lines : int64;
}

(* analytics/src/accepted_lines.rs: fn accepted_line_counts_from_unified_diff *)
let accepted_line_counts_from_unified_diff ~unified_diff:unified_diff () =
  match Codex_provider_shallow_semantics.string_of_json unified_diff with
  | Some diff ->
      let counts = Codex_provider_shallow_semantics.accepted_line_counts_from_unified_diff diff in
      Codex_json.obj
        [
          ("accepted_added_lines", Codex_json.int counts.accepted_added_lines);
          ( "accepted_deleted_lines",
            Codex_json.int counts.accepted_deleted_lines );
        ]
  | None -> Codex_json.Null

(* analytics/src/accepted_lines.rs: fn fingerprint_hash *)
let fingerprint_hash ~domain:domain ~value:value () =
  match (Codex_provider_shallow_semantics.string_of_json domain, Codex_provider_shallow_semantics.string_of_json value) with
  | Some domain, Some value ->
      Codex_json.str (Codex_provider_shallow_semantics.fingerprint_hash ~domain ~value)
  | _ -> Codex_json.Null

(* analytics/src/accepted_lines.rs: fn accepted_line_fingerprint_event_requests *)
let accepted_line_fingerprint_event_requests ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/accepted_lines.rs" ~name:"accepted_line_fingerprint_event_requests" ~params:[("input", input)] ~literals:["codex_accepted_line_fingerprints"] ~numbers:[] ~calls:["new"]

(* analytics/src/accepted_lines.rs: fn accepted_line_repo_hash_for_cwd *)
let accepted_line_repo_hash_for_cwd ~cwd:cwd () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/accepted_lines.rs" ~name:"accepted_line_repo_hash_for_cwd" ~params:[("cwd", cwd)] ~literals:["origin"; "repo"] ~numbers:[] ~calls:["get_git_remote_urls_assume_git_repo"; "get"; "or_else"; "values"; "next"; "map"; "canonicalize_git_remote_url"; "as_str"; "unwrap_or_else"; "to_string"; "fingerprint_hash"]

(* analytics/src/analytics_capture.rs: const ANALYTICS_EVENTS_CAPTURE_FILE_ENV_VAR *)
let analytics_events_capture_file_env_var = "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE"

(* analytics/src/analytics_capture.rs: fn append_payload *)
let append_payload ~path:path ~payload:payload () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/analytics_capture.rs" ~name:"append_payload" ~params:[("path", path); ("payload", payload)] ~literals:[] ~numbers:[] ~calls:["to_vec"; "map_err"; "new"; "push"; "open_capture_file"; "write_all"; "flush"]

(* analytics/src/client.rs: enum AnalyticsEventsQueueMessage *)
type analytics_events_queue_message =
  | Analytics_events_queue_message_Fact of Codex_json.t
  | Analytics_events_queue_message_ThreadProduct of Codex_json.t
  | Analytics_events_queue_message_Flush of Codex_json.t

(* analytics/src/client.rs: struct AnalyticsEventsQueue *)
type analytics_events_queue = {
  analytics_events_queue_sender : Codex_json.t;
  analytics_events_queue_product_generation : Codex_json.t;
  analytics_events_queue_app_used_emitted_keys : Codex_json.t;
  analytics_events_queue_plugin_used_emitted_keys : Codex_json.t;
}

(* analytics/src/client.rs: struct AnalyticsEventsClient *)
type analytics_events_client = {
  analytics_events_client_queue : Codex_json.t option;
}

(* analytics/src/client.rs: fn update_thread_product_sku *)
let update_thread_product_sku ~thread_id:thread_id ~update:update () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"update_thread_product_sku" ~params:[("thread_id", thread_id); ("update", update)] ~literals:["thread_product"] ~numbers:["1"] ~calls:["try_send"; "to_string"; "load"; "fetch_add"; "report_queue_drop"]

(* analytics/src/client.rs: fn new_with_event_transport *)
let new_with_event_transport ~auth_manager:auth_manager ~base_url:base_url ~analytics_enabled:analytics_enabled ~event_transport:event_transport () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"new_with_event_transport" ~params:[("auth_manager", auth_manager); ("base_url", base_url); ("analytics_enabled", analytics_enabled); ("event_transport", event_transport)] ~literals:[] ~numbers:[] ~calls:["from_base_url"; "into"; "new"; "then"]

(* analytics/src/client.rs: fn new_with_runtime *)
let new_with_runtime ~auth_manager:auth_manager ~base_url:base_url ~analytics_enabled:analytics_enabled ~runtime_auth:runtime_auth ~api_key_headers:api_key_headers () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"new_with_runtime" ~params:[("auth_manager", auth_manager); ("base_url", base_url); ("analytics_enabled", analytics_enabled); ("runtime_auth", runtime_auth); ("api_key_headers", api_key_headers)] ~literals:[] ~numbers:[] ~calls:["into"; "filter"; "classify_openai_api_url"; "from_base_url"; "then"; "new"; "clone"]

(* analytics/src/client.rs: fn track_plugin_measurements *)
let track_plugin_measurements ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_measurements" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["is_empty"; "len"; "valid_plugin_measurement_identifier"; "retain"; "record_fact"]

(* analytics/src/client.rs: fn track_skill_invocations *)
let track_skill_invocations ~tracking:tracking ~invocations:invocations () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_skill_invocations" ~params:[("tracking", tracking); ("invocations", invocations)] ~literals:[] ~numbers:[] ~calls:["is_empty"; "record_fact"]

(* analytics/src/client.rs: fn track_artifact_operation *)
let track_artifact_operation ~tracking:tracking ~operation:operation () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_artifact_operation" ~params:[("tracking", tracking); ("operation", operation)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_initialize *)
let track_initialize ~connection_id:connection_id ~params:params ~product_client_id:product_client_id ~rpc_transport:rpc_transport () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_initialize" ~params:[("connection_id", connection_id); ("params", params); ("product_client_id", product_client_id); ("rpc_transport", rpc_transport)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "current_runtime_metadata"]

(* analytics/src/client.rs: fn track_subagent_thread_started *)
let track_subagent_thread_started ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_subagent_thread_started" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_guardian_session_event *)
let track_guardian_session_event ~thread_id:thread_id ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_guardian_session_event" ~params:[("thread_id", thread_id); ("event", event)] ~literals:[] ~numbers:[] ~calls:["session_event_to_analytics_notification"; "track_notification"]

(* analytics/src/client.rs: fn track_collab_tool_call *)
let track_collab_tool_call ~turn_id:turn_id ~item:item ~started_at_ms:started_at_ms ~completed_at_ms:completed_at_ms () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_collab_tool_call" ~params:[("turn_id", turn_id); ("item", item); ("started_at_ms", started_at_ms); ("completed_at_ms", completed_at_ms)] ~literals:[] ~numbers:[] ~calls:["to_string"; "from"; "clone"; "track_notification"; "new"]

(* analytics/src/client.rs: fn track_code_mode_tool_call *)
let track_code_mode_tool_call ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_code_mode_tool_call" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_control_tool_call *)
let track_control_tool_call ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_control_tool_call" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_guardian_review *)
let track_guardian_review ~tracking:tracking ~result:result ~completed_at_ms:completed_at_ms ~elapsed:elapsed () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_guardian_review" ~params:[("tracking", tracking); ("result", result); ("completed_at_ms", completed_at_ms); ("elapsed", elapsed)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"; "event_params"]

(* analytics/src/client.rs: fn track_app_mentioned *)
let track_app_mentioned ~tracking:tracking ~mentions:mentions () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_app_mentioned" ~params:[("tracking", tracking); ("mentions", mentions)] ~literals:[] ~numbers:[] ~calls:["is_empty"; "record_fact"]

(* analytics/src/client.rs: fn track_app_used *)
let track_app_used ~tracking:tracking ~app:app ~elicitation_type:elicitation_type () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_app_used" ~params:[("tracking", tracking); ("app", app); ("elicitation_type", elicitation_type)] ~literals:[] ~numbers:[] ~calls:["as_ref"; "should_enqueue_app_used"; "record_fact"]

(* analytics/src/client.rs: fn track_mcp_tool_call_elicitation *)
let track_mcp_tool_call_elicitation ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_mcp_tool_call_elicitation" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_hook_run *)
let track_hook_run ~tracking:tracking ~hook:hook () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_hook_run" ~params:[("tracking", tracking); ("hook", hook)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_plugin_used *)
let track_plugin_used ~tracking:tracking ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_used" ~params:[("tracking", tracking); ("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["as_ref"; "should_enqueue_plugin_used"; "record_fact"]

(* analytics/src/client.rs: fn track_plugin_install_requested *)
let track_plugin_install_requested ~tracking:tracking ~request:request () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_install_requested" ~params:[("tracking", tracking); ("request", request)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_compaction *)
let track_compaction ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_compaction" ~params:[("event", event)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_realtime_session_updated *)
let track_realtime_session_updated ~thread_id:thread_id ~realtime_session_id:realtime_session_id () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_realtime_session_updated" ~params:[("thread_id", thread_id); ("realtime_session_id", realtime_session_id)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_guardian_v2_event *)
let track_guardian_v2_event ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_guardian_v2_event" ~params:[("event", event)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_goal_event *)
let track_goal_event ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_goal_event" ~params:[("event", event)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_model_fallback *)
let track_model_fallback ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_model_fallback" ~params:[("event", event)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"; "now_unix_millis"]

(* analytics/src/client.rs: fn track_thread_hint_status *)
let track_thread_hint_status ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_thread_hint_status" ~params:[("event", event)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_mcp_runtime_refresh *)
let track_mcp_runtime_refresh ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_mcp_runtime_refresh" ~params:[("event", event)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_image_preparation *)
let track_image_preparation ~fact:fact () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_image_preparation" ~params:[("fact", fact)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_turn_resolved_config *)
let track_turn_resolved_config ~fact:fact () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_turn_resolved_config" ~params:[("fact", fact)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_turn_token_usage *)
let track_turn_token_usage ~fact:fact () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_turn_token_usage" ~params:[("fact", fact)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_turn_profile *)
let track_turn_profile ~fact:fact () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_turn_profile" ~params:[("fact", fact)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_turn_codex_error *)
let track_turn_codex_error ~fact:fact () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_turn_codex_error" ~params:[("fact", fact)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_accepted_user_input *)
let track_accepted_user_input ~turn_id:turn_id ~used_dictation:used_dictation () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_accepted_user_input" ~params:[("turn_id", turn_id); ("used_dictation", used_dictation)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "to_owned"]

(* analytics/src/client.rs: fn track_plugin_installed *)
let track_plugin_installed ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_installed" ~params:[("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_plugin_install_failed *)
let track_plugin_install_failed ~plugin:plugin ~source:source ~error_type:error_type ~sub_error_type:sub_error_type () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_install_failed" ~params:[("plugin", plugin); ("source", source); ("error_type", error_type); ("sub_error_type", sub_error_type)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_external_agent_config_import_completed *)
let track_external_agent_config_import_completed ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_external_agent_config_import_completed" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_external_agent_config_import_failure *)
let track_external_agent_config_import_failure ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_external_agent_config_import_failure" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_plugin_uninstalled *)
let track_plugin_uninstalled ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_uninstalled" ~params:[("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "into"]

(* analytics/src/client.rs: fn track_plugin_enabled *)
let track_plugin_enabled ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_enabled" ~params:[("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "into"]

(* analytics/src/client.rs: fn track_plugin_disabled *)
let track_plugin_disabled ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_plugin_disabled" ~params:[("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "into"]

(* analytics/src/client.rs: fn record_fact *)
let record_fact ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"record_fact" ~params:[("input", input)] ~literals:[] ~numbers:[] ~calls:["as_ref"; "try_send"]

(* analytics/src/client.rs: fn track_response *)
let track_response ~connection_id:connection_id ~request_id:request_id ~response:response () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_response" ~params:[("connection_id", connection_id); ("request_id", request_id); ("response", response)] ~literals:[] ~numbers:[] ~calls:["track_response_inner"]

(* analytics/src/client.rs: fn track_response_with_thread_originator *)
let track_response_with_thread_originator ~connection_id:connection_id ~request_id:request_id ~response:response ~thread_originator:thread_originator () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_response_with_thread_originator" ~params:[("connection_id", connection_id); ("request_id", request_id); ("response", response); ("thread_originator", thread_originator)] ~literals:[] ~numbers:[] ~calls:["track_response_inner"]

(* analytics/src/client.rs: fn track_error_response *)
let track_error_response ~connection_id:connection_id ~request_id:request_id ~error:error ~error_type:error_type () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_error_response" ~params:[("connection_id", connection_id); ("request_id", request_id); ("error", error); ("error_type", error_type)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/client.rs: fn track_server_request *)
let track_server_request ~connection_id:connection_id ~request:request () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_server_request" ~params:[("connection_id", connection_id); ("request", request)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_server_response *)
let track_server_response ~completed_at_ms:completed_at_ms ~response:response () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_server_response" ~params:[("completed_at_ms", completed_at_ms); ("response", response)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_effective_permissions_approval_response *)
let track_effective_permissions_approval_response ~completed_at_ms:completed_at_ms ~request_id:request_id ~response:response () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_effective_permissions_approval_response" ~params:[("completed_at_ms", completed_at_ms); ("request_id", request_id); ("response", response)] ~literals:[] ~numbers:[] ~calls:["record_fact"; "new"]

(* analytics/src/client.rs: fn track_server_request_aborted *)
let track_server_request_aborted ~completed_at_ms:completed_at_ms ~request_id:request_id () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/client.rs" ~name:"track_server_request_aborted" ~params:[("completed_at_ms", completed_at_ms); ("request_id", request_id)] ~literals:[] ~numbers:[] ~calls:["record_fact"]

(* analytics/src/event_transport.rs: struct AnalyticsTransportEvent *)
type analytics_transport_event = {
  analytics_transport_event_event_type : Codex_json.t;
  analytics_transport_event_payload : Codex_json.t;
  analytics_transport_event_product_sku : string option;
}

(* analytics/src/event_transport.rs: enum AnalyticsEventDelivery *)
type analytics_event_delivery =
  | Analytics_event_delivery_Http of Codex_json.t
  | Analytics_event_delivery_Handled of Codex_json.t

(* analytics/src/event_transport.rs: trait AnalyticsEventTransport *)
let analytics_event_transport_methods = [ "selects"; "publish" ]
type analytics_event_transport = { analytics_event_transport_call : string -> Codex_json.t -> Codex_json.t }

(* analytics/src/events.rs: struct CodexArtifactOperationEventRequest *)
type codex_artifact_operation_event_request = {
  codex_artifact_operation_event_request_event_type : Codex_json.t;
  codex_artifact_operation_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: fn codex_artifact_operation_event_request *)
let events_codex_artifact_operation_event_request ~tracking:tracking ~operation:operation () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_artifact_operation_event_request" ~params:[("tracking", tracking); ("operation", operation)] ~literals:["codex_artifact_operation"] ~numbers:[] ~calls:["as_deref"; "and_then"; "current_runtime_metadata"]

(* analytics/src/events.rs: struct CodexAcceptedLineFingerprintsEventRequest *)
type codex_accepted_line_fingerprints_event_request = {
  codex_accepted_line_fingerprints_event_request_event_type : Codex_json.t;
  codex_accepted_line_fingerprints_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct SkillInvocationEventRequest *)
type skill_invocation_event_request = {
  skill_invocation_event_request_event_type : Codex_json.t;
  skill_invocation_event_request_skill_id : string;
  skill_invocation_event_request_skill_name : string;
  skill_invocation_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexAppServerClientMetadata *)
type codex_app_server_client_metadata = {
  codex_app_server_client_metadata_product_client_id : string;
  codex_app_server_client_metadata_client_name : string option;
  codex_app_server_client_metadata_client_version : string option;
  codex_app_server_client_metadata_rpc_transport : Codex_json.t;
  codex_app_server_client_metadata_experimental_api_enabled : bool option;
}

(* analytics/src/events.rs: struct CodexRuntimeMetadata *)
type codex_runtime_metadata = {
  codex_runtime_metadata_codex_rs_version : string;
  codex_runtime_metadata_runtime_os : string;
  codex_runtime_metadata_runtime_os_version : string;
  codex_runtime_metadata_runtime_arch : string;
}

(* analytics/src/events.rs: struct GuardianReviewEventRequest *)
type guardian_review_event_request = {
  guardian_review_event_request_event_type : Codex_json.t;
  guardian_review_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct GuardianReviewEventParams *)
type guardian_review_event_params = {
  guardian_review_event_params_guardian_context_mode : Codex_json.t option;
  guardian_review_event_params_thread_id : string;
  guardian_review_event_params_turn_id : string;
  guardian_review_event_params_root_turn_id : string option;
  guardian_review_event_params_review_id : string;
  guardian_review_event_params_target_item_id : string option;
  guardian_review_event_params_approval_request_source : Codex_json.t;
  guardian_review_event_params_reviewed_action : Codex_json.t;
  guardian_review_event_params_reviewed_action_truncated : bool;
  guardian_review_event_params_decision : Codex_json.t;
  guardian_review_event_params_terminal_status : Codex_json.t;
  guardian_review_event_params_failure_reason : Codex_json.t option;
  guardian_review_event_params_attempt_count : int64;
  guardian_review_event_params_risk_level : Codex_json.t option;
  guardian_review_event_params_user_authorization : Codex_json.t option;
  guardian_review_event_params_outcome : Codex_json.t option;
  guardian_review_event_params_guardian_response_id : string option;
  guardian_review_event_params_guardian_thread_id : string option;
  guardian_review_event_params_guardian_session_kind : Codex_json.t option;
  guardian_review_event_params_guardian_model : string option;
  guardian_review_event_params_guardian_reasoning_effort : string option;
  guardian_review_event_params_guardian_default_review_model_id : string option;
  guardian_review_event_params_guardian_catalog_contains_auto_review : bool option;
  guardian_review_event_params_guardian_review_model_overridden : bool option;
  guardian_review_event_params_guardian_review_model_override : string option;
  guardian_review_event_params_guardian_model_provider_id : string option;
  guardian_review_event_params_had_prior_review_context : bool option;
  guardian_review_event_params_review_timeout_ms : int64;
  guardian_review_event_params_tool_call_count : int64 option;
  guardian_review_event_params_time_to_first_token_ms : int64 option;
  guardian_review_event_params_completion_latency_ms : int64 option;
  guardian_review_event_params_started_at : int64;
  guardian_review_event_params_completed_at : int64 option;
  guardian_review_event_params_input_tokens : int64 option;
  guardian_review_event_params_cached_input_tokens : int64 option;
  guardian_review_event_params_cache_write_input_tokens : int64 option;
  guardian_review_event_params_output_tokens : int64 option;
  guardian_review_event_params_reasoning_output_tokens : int64 option;
  guardian_review_event_params_total_tokens : int64 option;
}

(* analytics/src/events.rs: struct GuardianReviewTrackContext *)
type guardian_review_track_context = {
  guardian_review_track_context_thread_id : string;
  guardian_review_track_context_turn_id : string;
  guardian_review_track_context_root_turn_id : string option;
  guardian_review_track_context_review_id : string;
  guardian_review_track_context_target_item_id : string option;
  guardian_review_track_context_approval_request_source : Codex_json.t;
  guardian_review_track_context_reviewed_action : Codex_json.t;
  guardian_review_track_context_review_timeout_ms : int64;
  guardian_review_track_context_started_at_ms : int64;
}

(* analytics/src/events.rs: struct GuardianReviewAnalyticsResult *)
type guardian_review_analytics_result = {
  guardian_review_analytics_result_guardian_context_mode : Codex_json.t option;
  guardian_review_analytics_result_verdict_validated_at : Codex_json.t option;
  guardian_review_analytics_result_decision : Codex_json.t;
  guardian_review_analytics_result_terminal_status : Codex_json.t;
  guardian_review_analytics_result_failure_reason : Codex_json.t option;
  guardian_review_analytics_result_attempt_count : int64;
  guardian_review_analytics_result_context_changed : bool;
  guardian_review_analytics_result_risk_level : Codex_json.t option;
  guardian_review_analytics_result_user_authorization : Codex_json.t option;
  guardian_review_analytics_result_outcome : Codex_json.t option;
  guardian_review_analytics_result_guardian_response_id : string option;
  guardian_review_analytics_result_guardian_thread_id : string option;
  guardian_review_analytics_result_guardian_session_kind : Codex_json.t option;
  guardian_review_analytics_result_guardian_model : string option;
  guardian_review_analytics_result_guardian_reasoning_effort : string option;
  guardian_review_analytics_result_guardian_default_review_model_id : string option;
  guardian_review_analytics_result_guardian_catalog_contains_auto_review : bool option;
  guardian_review_analytics_result_guardian_review_model_overridden : bool option;
  guardian_review_analytics_result_guardian_review_model_override : string option;
  guardian_review_analytics_result_guardian_model_provider_id : string option;
  guardian_review_analytics_result_had_prior_review_context : bool option;
  guardian_review_analytics_result_reviewed_action_truncated : bool;
  guardian_review_analytics_result_token_usage : Codex_json.t option;
  guardian_review_analytics_result_time_to_first_token_ms : int64 option;
}

(* analytics/src/events.rs: fn without_session *)
let without_session  () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"without_session" ~params:[] ~literals:[] ~numbers:["1"] ~calls:[]

(* analytics/src/events.rs: fn from_session *)
let from_session ~params:params () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"from_session" ~params:[("params", params)] ~literals:[] ~numbers:[] ~calls:["without_session"]

(* analytics/src/events.rs: struct GuardianReviewSessionAnalyticsParams *)
type guardian_review_session_analytics_params = {
  guardian_review_session_analytics_params_guardian_thread_id : string;
  guardian_review_session_analytics_params_guardian_session_kind : Codex_json.t;
  guardian_review_session_analytics_params_guardian_model : string;
  guardian_review_session_analytics_params_guardian_reasoning_effort : string option;
  guardian_review_session_analytics_params_guardian_default_review_model_id : string;
  guardian_review_session_analytics_params_guardian_catalog_contains_auto_review : bool;
  guardian_review_session_analytics_params_guardian_review_model_overridden : bool;
  guardian_review_session_analytics_params_guardian_review_model_override : string option;
  guardian_review_session_analytics_params_guardian_model_provider_id : string;
  guardian_review_session_analytics_params_had_prior_review_context : bool;
}

(* analytics/src/events.rs: struct CodexToolItemEventBase *)
type codex_tool_item_event_base = {
  codex_tool_item_event_base_turn_trigger : string option;
  codex_tool_item_event_base_thread_id : string;
  codex_tool_item_event_base_session_id : string;
  codex_tool_item_event_base_turn_id : string;
  codex_tool_item_event_base_root_turn_id : string option;
  codex_tool_item_event_base_item_id : string;
  codex_tool_item_event_base_cell_id : string option;
  codex_tool_item_event_base_parent_call_id : string option;
  codex_tool_item_event_base_originating_response_id : string option;
  codex_tool_item_event_base_subsequent_response_id : string option;
  codex_tool_item_event_base_app_server_client : Codex_json.t;
  codex_tool_item_event_base_runtime : Codex_json.t;
  codex_tool_item_event_base_thread_source : Codex_json.t option;
  codex_tool_item_event_base_subagent_source : string option;
  codex_tool_item_event_base_parent_thread_id : string option;
  codex_tool_item_event_base_tool_name : string;
  codex_tool_item_event_base_tool_event_type : Codex_json.t option;
  codex_tool_item_event_base_started_at_ms : int64;
  codex_tool_item_event_base_completed_at_ms : int64;
  codex_tool_item_event_base_duration_ms : int64 option;
  codex_tool_item_event_base_execution_duration_ms : int64 option;
  codex_tool_item_event_base_review_count : int64;
  codex_tool_item_event_base_guardian_review_count : int64;
  codex_tool_item_event_base_user_review_count : int64;
  codex_tool_item_event_base_final_approval_outcome : Codex_json.t;
  codex_tool_item_event_base_terminal_status : Codex_json.t;
  codex_tool_item_event_base_failure_kind : Codex_json.t option;
  codex_tool_item_event_base_requested_additional_permissions : bool;
  codex_tool_item_event_base_requested_network_access : bool;
}

(* analytics/src/events.rs: struct CodexCuaToolCallStartedEventRequest *)
type codex_cua_tool_call_started_event_request = {
  codex_cua_tool_call_started_event_request_event_type : Codex_json.t;
  codex_cua_tool_call_started_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexReviewEventRequest *)
type codex_review_event_request = {
  codex_review_event_request_event_type : Codex_json.t;
  codex_review_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexCommandExecutionEventRequest *)
type codex_command_execution_event_request = {
  codex_command_execution_event_request_event_type : Codex_json.t;
  codex_command_execution_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexPluginMeasurementEventRequest *)
type codex_plugin_measurement_event_request = {
  codex_plugin_measurement_event_request_event_type : Codex_json.t;
  codex_plugin_measurement_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexFileChangeEventRequest *)
type codex_file_change_event_request = {
  codex_file_change_event_request_event_type : Codex_json.t;
  codex_file_change_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexMcpToolCallEventRequest *)
type codex_mcp_tool_call_event_request = {
  codex_mcp_tool_call_event_request_event_type : Codex_json.t;
  codex_mcp_tool_call_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexDynamicToolCallEventRequest *)
type codex_dynamic_tool_call_event_request = {
  codex_dynamic_tool_call_event_request_event_type : Codex_json.t;
  codex_dynamic_tool_call_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexControlToolCallEventRequest *)
type codex_control_tool_call_event_request = {
  codex_control_tool_call_event_request_event_type : Codex_json.t;
  codex_control_tool_call_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexCollabAgentToolCallEventRequest *)
type codex_collab_agent_tool_call_event_request = {
  codex_collab_agent_tool_call_event_request_event_type : Codex_json.t;
  codex_collab_agent_tool_call_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexWebSearchEventRequest *)
type codex_web_search_event_request = {
  codex_web_search_event_request_event_type : Codex_json.t;
  codex_web_search_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexImageGenerationEventRequest *)
type codex_image_generation_event_request = {
  codex_image_generation_event_request_event_type : Codex_json.t;
  codex_image_generation_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexAppMentionedEventRequest *)
type codex_app_mentioned_event_request = {
  codex_app_mentioned_event_request_event_type : Codex_json.t;
  codex_app_mentioned_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexAppUsedEventRequest *)
type codex_app_used_event_request = {
  codex_app_used_event_request_event_type : Codex_json.t;
  codex_app_used_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexHookRunEventRequest *)
type codex_hook_run_event_request = {
  codex_hook_run_event_request_event_type : Codex_json.t;
  codex_hook_run_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexCompactionEventRequest *)
type codex_compaction_event_request = {
  codex_compaction_event_request_event_type : Codex_json.t;
  codex_compaction_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexGoalEventRequest *)
type codex_goal_event_request = {
  codex_goal_event_request_event_type : Codex_json.t;
  codex_goal_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexTurnEventRequest *)
type codex_turn_event_request = {
  codex_turn_event_request_event_type : Codex_json.t;
  codex_turn_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexTurnSteerEventRequest *)
type codex_turn_steer_event_request = {
  codex_turn_steer_event_request_event_type : Codex_json.t;
  codex_turn_steer_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexPluginInstallRequestedPluginMetadata *)
type codex_plugin_install_requested_plugin_metadata = {
  codex_plugin_install_requested_plugin_metadata_plugin_id : string;
  codex_plugin_install_requested_plugin_metadata_remote_plugin_id : string option;
  codex_plugin_install_requested_plugin_metadata_plugin_name : string;
  codex_plugin_install_requested_plugin_metadata_connector_ids : string list;
}

(* analytics/src/events.rs: struct CodexPluginInstallRequestedEventRequest *)
type codex_plugin_install_requested_event_request = {
  codex_plugin_install_requested_event_request_event_type : Codex_json.t;
  codex_plugin_install_requested_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexPluginEventRequest *)
type codex_plugin_event_request = {
  codex_plugin_event_request_event_type : Codex_json.t;
  codex_plugin_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexPluginInstallFailedEventRequest *)
type codex_plugin_install_failed_event_request = {
  codex_plugin_install_failed_event_request_event_type : Codex_json.t;
  codex_plugin_install_failed_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexOnboardingExternalAgentImportCompleteEventRequest *)
type codex_onboarding_external_agent_import_complete_event_request = {
  codex_onboarding_external_agent_import_complete_event_request_event_type : Codex_json.t;
  codex_onboarding_external_agent_import_complete_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexOnboardingExternalAgentImportFailureEventRequest *)
type codex_onboarding_external_agent_import_failure_event_request = {
  codex_onboarding_external_agent_import_failure_event_request_event_type : Codex_json.t;
  codex_onboarding_external_agent_import_failure_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: struct CodexPluginUsedEventRequest *)
type codex_plugin_used_event_request = {
  codex_plugin_used_event_request_event_type : Codex_json.t;
  codex_plugin_used_event_request_event_params : Codex_json.t;
}

(* analytics/src/events.rs: fn codex_app_metadata *)
let codex_app_metadata ~tracking:tracking ~app:app () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_app_metadata" ~params:[("tracking", tracking); ("app", app)] ~literals:[] ~numbers:[] ~calls:["as_deref"; "and_then"; "clone"]

(* analytics/src/events.rs: fn codex_plugin_metadata *)
let codex_plugin_metadata ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_plugin_metadata" ~params:[("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["codex_plugin_metadata_with_product_client_id"; "originator"]

(* analytics/src/events.rs: fn codex_plugin_install_requested_metadata *)
let codex_plugin_install_requested_metadata ~tracking:tracking ~request:request () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_plugin_install_requested_metadata" ~params:[("tracking", tracking); ("request", request)] ~literals:[] ~numbers:[] ~calls:["into_iter"; "map"; "collect"; "clone"; "originator"]

(* analytics/src/events.rs: fn codex_compaction_event_params *)
let codex_compaction_event_params ~input:input ~session_id:session_id ~app_server_client:app_server_client ~runtime:runtime ~thread_source:thread_source ~subagent_source:subagent_source ~parent_thread_id:parent_thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_compaction_event_params" ~params:[("input", input); ("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id)] ~literals:[] ~numbers:[] ~calls:[]

(* analytics/src/events.rs: fn codex_goal_event_params *)
let codex_goal_event_params ~input:input ~session_id:session_id ~app_server_client:app_server_client ~runtime:runtime ~thread_source:thread_source ~subagent_source:subagent_source ~parent_thread_id:parent_thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_goal_event_params" ~params:[("input", input); ("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id)] ~literals:[] ~numbers:[] ~calls:[]

(* analytics/src/events.rs: fn codex_plugin_used_metadata *)
let codex_plugin_used_metadata ~tracking:tracking ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_plugin_used_metadata" ~params:[("tracking", tracking); ("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["as_ref"; "map"; "clone"; "as_deref"; "and_then"; "codex_plugin_metadata_with_product_client_id"]

(* analytics/src/events.rs: fn codex_hook_run_metadata *)
let codex_hook_run_metadata ~tracking:tracking ~hook:hook () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"codex_hook_run_metadata" ~params:[("tracking", tracking); ("hook", hook)] ~literals:[] ~numbers:[] ~calls:["as_deref"; "and_then"; "clone"; "analytics_hook_event_name"; "to_owned"; "analytics_hook_source"; "analytics_hook_status"]

(* analytics/src/events.rs: fn current_runtime_metadata *)
let current_runtime_metadata  () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"current_runtime_metadata" ~params:[] ~literals:["CARGO_PKG_VERSION"] ~numbers:[] ~calls:["new"; "to_string"; "version"]

(* analytics/src/events.rs: fn subagent_thread_started_event_request *)
let subagent_thread_started_event_request ~input:input () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"subagent_thread_started_event_request" ~params:[("input", input)] ~literals:["codex_thread_initialized"] ~numbers:[] ~calls:["current_runtime_metadata"; "subagent_source_name"]

(* analytics/src/events.rs: fn subagent_source_name *)
let subagent_source_name ~subagent_source:subagent_source () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/events.rs" ~name:"subagent_source_name" ~params:[("subagent_source", subagent_source)] ~literals:[] ~numbers:[] ~calls:["kind"; "to_string"]

(* analytics/src/facts.rs: struct TrackEventsContext *)
type track_events_context = {
  track_events_context_model_slug : string;
  track_events_context_thread_id : string;
  track_events_context_turn_id : string;
  track_events_context_product_client_id : string;
  track_events_context_turn_metadata : Codex_json.t option;
}

(* analytics/src/facts.rs: struct ControlToolCallFact *)
type control_tool_call_fact = {
  control_tool_call_fact_thread_id : string;
  control_tool_call_fact_turn_id : string;
  control_tool_call_fact_turn_metadata : Codex_json.t;
  control_tool_call_fact_call_id : string;
  control_tool_call_fact_cell_id : string option;
  control_tool_call_fact_tool_name : string;
  control_tool_call_fact_started_at_ms : int64;
  control_tool_call_fact_completed_at_ms : int64;
  control_tool_call_fact_status : Codex_json.t;
}

(* analytics/src/facts.rs: fn build_track_events_context *)
let build_track_events_context ~model_slug:model_slug ~thread_id:thread_id ~turn_id:turn_id ~product_client_id:product_client_id ~turn_metadata:turn_metadata () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/facts.rs" ~name:"build_track_events_context" ~params:[("model_slug", model_slug); ("thread_id", thread_id); ("turn_id", turn_id); ("product_client_id", product_client_id); ("turn_metadata", turn_metadata)] ~literals:[] ~numbers:[] ~calls:[]

(* analytics/src/facts.rs: struct ImagePreparationMetadata *)
type image_preparation_metadata = {
  image_preparation_metadata_message_role : string option;
  image_preparation_metadata_item_id : string option;
  image_preparation_metadata_effective_detail : Codex_json.t;
  image_preparation_metadata_source_width : int64;
  image_preparation_metadata_source_height : int64;
  image_preparation_metadata_prepared_width : int64;
  image_preparation_metadata_prepared_height : int64;
}

(* analytics/src/facts.rs: struct ImagePreparationFact *)
type image_preparation_fact = {
  image_preparation_fact_turn_id : string;
  image_preparation_fact_metadata : Codex_json.t;
}

(* analytics/src/facts.rs: struct TurnResolvedConfigFact *)
type turn_resolved_config_fact = {
  turn_resolved_config_fact_turn_id : string;
  turn_resolved_config_fact_thread_id : string;
  turn_resolved_config_fact_turn_metadata : Codex_json.t;
  turn_resolved_config_fact_active_plugin_ids_at_turn_start : string list option;
  turn_resolved_config_fact_num_input_images : int64;
  turn_resolved_config_fact_submission_type : Codex_json.t option;
  turn_resolved_config_fact_ephemeral : bool;
  turn_resolved_config_fact_session_source : Codex_json.t;
  turn_resolved_config_fact_model : string;
  turn_resolved_config_fact_model_provider : string;
  turn_resolved_config_fact_permission_profile : Codex_json.t;
  turn_resolved_config_fact_permission_profile_cwd : string;
  turn_resolved_config_fact_reasoning_effort : Codex_json.t option;
  turn_resolved_config_fact_reasoning_summary : Codex_json.t option;
  turn_resolved_config_fact_service_tier : Codex_json.t option;
  turn_resolved_config_fact_approval_policy : Codex_json.t;
  turn_resolved_config_fact_approvals_reviewer : Codex_json.t;
  turn_resolved_config_fact_guardian_v2_enabled : bool;
  turn_resolved_config_fact_multi_agent_version : Codex_json.t;
  turn_resolved_config_fact_sandbox_network_access : bool;
  turn_resolved_config_fact_windows_mxc_opt_out : bool;
  turn_resolved_config_fact_collaboration_mode : Codex_json.t;
  turn_resolved_config_fact_personality : Codex_json.t option;
  turn_resolved_config_fact_workspace_kind : string option;
  turn_resolved_config_fact_is_first_turn : bool;
}

(* analytics/src/facts.rs: struct TurnTokenUsageFact *)
type turn_token_usage_fact = {
  turn_token_usage_fact_turn_id : string;
  turn_token_usage_fact_thread_id : string;
  turn_token_usage_fact_token_usage : Codex_json.t;
}

(* analytics/src/facts.rs: struct TurnProfileFact *)
type turn_profile_fact = {
  turn_profile_fact_turn_id : string;
  turn_profile_fact_profile : Codex_json.t;
}

(* analytics/src/facts.rs: struct TurnCodexErrorFact *)
type turn_codex_error_fact = {
  turn_codex_error_fact_turn_id : string;
  turn_codex_error_fact_thread_id : string;
  turn_codex_error_fact_error : Codex_json.t;
}

(* analytics/src/facts.rs: enum AnalyticsJsonRpcError *)
type analytics_json_rpc_error =
  | Analytics_json_rpc_error_TurnSteer of Codex_json.t
  | Analytics_json_rpc_error_Input of Codex_json.t

(* analytics/src/facts.rs: enum TurnSteerRequestError *)
type turn_steer_request_error =
  | Turn_steer_request_error_NoActiveTurn of Codex_json.t
  | Turn_steer_request_error_ExpectedTurnMismatch of Codex_json.t
  | Turn_steer_request_error_NonSteerableReview of Codex_json.t
  | Turn_steer_request_error_NonSteerableCompact of Codex_json.t

(* analytics/src/facts.rs: enum SkillInvocationLocation *)
type skill_invocation_location =
  | Skill_invocation_location_Host of Codex_json.t
  | Skill_invocation_location_Resource of Codex_json.t

(* analytics/src/facts.rs: struct AppInvocation *)
type app_invocation = {
  app_invocation_connector_id : string option;
  app_invocation_app_name : string option;
  app_invocation_invocation_type : Codex_json.t option;
}

(* analytics/src/facts.rs: struct SubAgentThreadStartedInput *)
type sub_agent_thread_started_input = {
  sub_agent_thread_started_input_session_id : string;
  sub_agent_thread_started_input_thread_id : string;
  sub_agent_thread_started_input_parent_thread_id : string option;
  sub_agent_thread_started_input_forked_from_thread_id : string option;
  sub_agent_thread_started_input_product_client_id : string;
  sub_agent_thread_started_input_client_name : string option;
  sub_agent_thread_started_input_client_version : string option;
  sub_agent_thread_started_input_model : string;
  sub_agent_thread_started_input_ephemeral : bool;
  sub_agent_thread_started_input_thread_source : Codex_json.t option;
  sub_agent_thread_started_input_subagent_source : Codex_json.t;
  sub_agent_thread_started_input_initialization_mode : Codex_json.t;
  sub_agent_thread_started_input_created_at : int64;
}

(* analytics/src/facts.rs: struct ArtifactOperationInput *)
type artifact_operation_input = {
  artifact_operation_input_tracking : Codex_json.t;
  artifact_operation_input_operation : Codex_json.t;
}

(* analytics/src/facts.rs: struct PluginMeasurementsInput *)
type plugin_measurements_input = {
  plugin_measurements_input_thread_id : string;
  plugin_measurements_input_turn_id : string;
  plugin_measurements_input_item_id : string;
  plugin_measurements_input_originator : string;
  plugin_measurements_input_model_slug : string option;
  plugin_measurements_input_reasoning_effort : string option;
  plugin_measurements_input_plugin_id : string;
  plugin_measurements_input_execution_id : string;
  plugin_measurements_input_operation : string;
  plugin_measurements_input_rows : Codex_json.t list;
}

(* analytics/src/facts.rs: struct SkillInvokedInput *)
type skill_invoked_input = {
  skill_invoked_input_tracking : Codex_json.t;
  skill_invoked_input_invocations : Codex_json.t list;
}

(* analytics/src/facts.rs: struct AppMentionedInput *)
type app_mentioned_input = {
  app_mentioned_input_tracking : Codex_json.t;
  app_mentioned_input_mentions : Codex_json.t list;
}

(* analytics/src/facts.rs: struct AppUsedInput *)
type app_used_input = {
  app_used_input_tracking : Codex_json.t;
  app_used_input_app : Codex_json.t;
  app_used_input_elicitation_type : Codex_json.t option;
}

(* analytics/src/facts.rs: struct HookRunInput *)
type hook_run_input = {
  hook_run_input_tracking : Codex_json.t;
  hook_run_input_hook : Codex_json.t;
}

(* analytics/src/facts.rs: struct HookRunFact *)
type hook_run_fact = {
  hook_run_fact_event_name : Codex_json.t;
  hook_run_fact_hook_source : Codex_json.t;
  hook_run_fact_handler_type : Codex_json.t;
  hook_run_fact_execution_mode : Codex_json.t;
  hook_run_fact_status : Codex_json.t;
}

(* analytics/src/facts.rs: struct PluginUsedInput *)
type plugin_used_input = {
  plugin_used_input_tracking : Codex_json.t;
  plugin_used_input_plugin : Codex_json.t;
}

(* analytics/src/facts.rs: struct PluginInstallRequestedPlugin *)
type plugin_install_requested_plugin = {
  plugin_install_requested_plugin_plugin_id : string;
  plugin_install_requested_plugin_remote_plugin_id : string option;
  plugin_install_requested_plugin_plugin_name : string;
  plugin_install_requested_plugin_connector_ids : string list;
}

(* analytics/src/facts.rs: struct PluginInstallRequestedInput *)
type plugin_install_requested_input = {
  plugin_install_requested_input_tracking : Codex_json.t;
  plugin_install_requested_input_request : Codex_json.t;
}

(* analytics/src/facts.rs: struct PluginEventMetadata *)
type plugin_event_metadata = {
  plugin_event_metadata_plugin : Codex_json.t;
  plugin_event_metadata_install_telemetry : Codex_json.t;
}

(* analytics/src/facts.rs: struct PluginStateChangedInput *)
type plugin_state_changed_input = {
  plugin_state_changed_input_plugin : Codex_json.t;
  plugin_state_changed_input_state : Codex_json.t;
}

(* analytics/src/facts.rs: struct PluginInstallFailedInput *)
type plugin_install_failed_input = {
  plugin_install_failed_input_plugin : Codex_json.t;
  plugin_install_failed_input_source : Codex_json.t;
  plugin_install_failed_input_error_type : string;
  plugin_install_failed_input_sub_error_type : string option;
}

(* analytics/src/facts.rs: struct ExternalAgentConfigImportCompletedInput *)
type external_agent_config_import_completed_input = {
  external_agent_config_import_completed_input_import_id : string;
  external_agent_config_import_completed_input_source : string;
  external_agent_config_import_completed_input_provider_id : string;
  external_agent_config_import_completed_input_item_type : string;
  external_agent_config_import_completed_input_success_count : int64;
  external_agent_config_import_completed_input_failed_count : int64;
}

(* analytics/src/facts.rs: struct ExternalAgentConfigImportFailureInput *)
type external_agent_config_import_failure_input = {
  external_agent_config_import_failure_input_import_id : string;
  external_agent_config_import_failure_input_source : string;
  external_agent_config_import_failure_input_provider_id : string;
  external_agent_config_import_failure_input_item_type : string;
  external_agent_config_import_failure_input_failure_stage : string;
  external_agent_config_import_failure_input_error_type : string;
  external_agent_config_import_failure_input_sub_error_type : string option;
}

(* analytics/src/guardian_v2.rs: enum GuardianV2EventKind *)
type guardian_v2_event_kind =
  | Guardian_v2_event_kind_Classification of Codex_json.t
  | Guardian_v2_event_kind_FastDecision of Codex_json.t

(* analytics/src/guardian_v2.rs: struct GuardianV2EventRequest *)
type guardian_v2_event_request = {
  guardian_v2_event_request_event_type : Codex_json.t;
  guardian_v2_event_request_event_params : Codex_json.t;
}

(* analytics/src/mcp_runtime_refresh.rs: struct McpRuntimeRefreshEventRequest *)
type mcp_runtime_refresh_event_request = {
  mcp_runtime_refresh_event_request_event_type : Codex_json.t;
  mcp_runtime_refresh_event_request_event_params : Codex_json.t;
}

(* analytics/src/model_fallback.rs: struct CodexModelFallbackEvent *)
type codex_model_fallback_event = {
  codex_model_fallback_event_thread_id : string;
  codex_model_fallback_event_turn_id : string;
  codex_model_fallback_event_recovery_id : string;
  codex_model_fallback_event_policy_version : Codex_json.t;
  codex_model_fallback_event_source_model : string;
  codex_model_fallback_event_target_model : string option;
  codex_model_fallback_event_mode : Codex_json.t;
  codex_model_fallback_event_requested_program : Codex_json.t option;
  codex_model_fallback_event_resolved_program : Codex_json.t option;
  codex_model_fallback_event_phase : Codex_json.t;
}

(* analytics/src/model_fallback.rs: enum ModelFallbackPhase *)
type model_fallback_phase =
  | Model_fallback_phase_Evaluated of Codex_json.t
  | Model_fallback_phase_RetryStarted of Codex_json.t
  | Model_fallback_phase_RetryFinished of Codex_json.t

(* analytics/src/model_fallback.rs: struct ModelFallbackEventRequest *)
type model_fallback_event_request = {
  model_fallback_event_request_event_type : Codex_json.t;
  model_fallback_event_request_event_params : Codex_json.t;
}

(* analytics/src/product_attribution.rs: enum ThreadProductUpdate *)
type thread_product_update =
  | Thread_product_update_Set of Codex_json.t
  | Thread_product_update_Clear of Codex_json.t

(* analytics/src/reducer.rs: struct AnalyticsReducer *)
type analytics_reducer = {
  analytics_reducer_requests : Codex_json.t;
  analytics_reducer_turns : Codex_json.t;
  analytics_reducer_turn_order : Codex_json.t;
  analytics_reducer_connections : Codex_json.t;
  analytics_reducer_threads : Codex_json.t;
  analytics_reducer_tool_items_started_at_ms : Codex_json.t;
  analytics_reducer_tool_response_states : Codex_json.t;
  analytics_reducer_code_mode_cells : Codex_json.t;
  analytics_reducer_pending_reviews : Codex_json.t;
  analytics_reducer_item_review_summaries : Codex_json.t;
  analytics_reducer_pending_mcp_tool_elicitations : Codex_json.t;
  analytics_reducer_pending_mcp_runtime_refreshes : Codex_json.t;
}

(* analytics/src/reducer.rs: fn tracked_tool_item_id *)
let tracked_tool_item_id ~item:item () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/reducer.rs" ~name:"tracked_tool_item_id" ~params:[("item", item)] ~literals:[] ~numbers:[] ~calls:[]

(* analytics/src/reducer.rs: fn normalize_path_for_skill_id *)
let normalize_path_for_skill_id ~repo_url:repo_url ~repo_root:repo_root ~skill_path:skill_path () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/reducer.rs" ~name:"normalize_path_for_skill_id" ~params:[("repo_url", repo_url); ("repo_root", repo_root); ("skill_path", skill_path)] ~literals:["/"] ~numbers:[] ~calls:["to_abs_path"; "inferred_native_path_string"; "replace"; "canonicalize"; "as_path"; "unwrap_or_else"; "to_path_buf"; "strip_prefix"; "unwrap_or"; "to_string_lossy"]

(* analytics/src/thread_hint.rs: struct ThreadHintStatusEventRequest *)
type thread_hint_status_event_request = {
  thread_hint_status_event_request_event_type : Codex_json.t;
  thread_hint_status_event_request_event_params : Codex_json.t;
}

(* analytics/src/turn_critical_path.rs: struct TurnCriticalPathDurations *)
type turn_critical_path_durations = {
  turn_critical_path_durations_duration_ms : int64;
  turn_critical_path_durations_inference_ms : int64;
  turn_critical_path_durations_sampling_ms : int64;
  turn_critical_path_durations_sampling_engine_ttft_ms : int64 option;
  turn_critical_path_durations_sampling_engine_generation_ms : int64 option;
  turn_critical_path_durations_compaction_ms : int64;
  turn_critical_path_durations_auto_review_ms : int64;
  turn_critical_path_durations_auto_review_overhead_ms : int64 option;
  turn_critical_path_durations_user_wait_ms : int64;
  turn_critical_path_durations_tools_ms : int64;
  turn_critical_path_durations_overhead_ms : int64;
  turn_critical_path_durations_unknown_ms : int64;
}

(* analytics/src/turn_critical_path.rs: struct CriticalPathEventParams *)
type critical_path_event_params = {
  critical_path_event_params_critical_path_status : Codex_json.t;
  critical_path_event_params_critical_path_duration_ms : int64 option;
  critical_path_event_params_critical_path_inference_ms : int64 option;
  critical_path_event_params_critical_path_sampling_ms : int64 option;
  critical_path_event_params_critical_path_sampling_engine_ttft_ms : int64 option;
  critical_path_event_params_critical_path_sampling_engine_generation_ms : int64 option;
  critical_path_event_params_critical_path_compaction_ms : int64 option;
  critical_path_event_params_critical_path_auto_review_ms : int64 option;
  critical_path_event_params_critical_path_auto_review_overhead_ms : int64 option;
  critical_path_event_params_critical_path_user_wait_ms : int64 option;
  critical_path_event_params_critical_path_tools_ms : int64 option;
  critical_path_event_params_critical_path_overhead_ms : int64 option;
  critical_path_event_params_critical_path_unknown_ms : int64 option;
  critical_path_event_params_critical_path_incomplete_reasons : Codex_json.t list;
}

(* feedback/src/daemon_logs.rs: fn daemon_log_attachments *)
let daemon_log_attachments ~codex_home:codex_home () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/daemon_logs.rs" ~name:"daemon_log_attachments" ~params:[("codex_home", codex_home)] ~literals:["app-server-daemon"; ".previous"; "text/plain"; "failed to read daemon feedback log; skipping attachment"] ~numbers:[] ~calls:["join"; "new"; "opening"; "symlink_metadata"; "is_file"; "open"; "metadata"; "seek"; "len"; "saturating_sub"; "take"; "read_to_end"]

(* feedback/src/feedback_diagnostics.rs: const FEEDBACK_DIAGNOSTICS_ATTACHMENT_FILENAME *)
let feedback_diagnostics_attachment_filename = "codex-connectivity-diagnostics.txt"

(* feedback/src/feedback_diagnostics.rs: fn collect_from_env *)
let collect_from_env  () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/feedback_diagnostics.rs" ~name:"collect_from_env" ~params:[] ~literals:[] ~numbers:[] ~calls:["collect_from_pairs"; "vars"]

(* feedback/src/guardian.rs: fn record_guardian_review_failure *)
let record_guardian_review_failure ~state_db:state_db ~record:record () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/guardian.rs" ~name:"record_guardian_review_failure" ~params:[("state_db", state_db); ("record", record)] ~literals:["failed to persist Guardian feedback; retaining an in-memory fallback"] ~numbers:[] ~calls:["lock"; "unwrap_or_else"; "push"; "clone"; "timeout"; "record_guardian_review_failure"]

(* feedback/src/lib.rs: fn emit_feedback_request_tags *)
let emit_feedback_request_tags ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"emit_feedback_request_tags" ~params:[("tags", tags)] ~literals:[] ~numbers:[] ~calls:["from_tags"; "debug"]

(* feedback/src/lib.rs: fn emit_feedback_request_tags_with_auth_env *)
let emit_feedback_request_tags_with_auth_env ~tags:tags ~auth_env:auth_env () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"emit_feedback_request_tags_with_auth_env" ~params:[("tags", tags); ("auth_env", auth_env)] ~literals:[] ~numbers:[] ~calls:["from_tags"; "debug"; "as_deref"; "unwrap_or"; "map_or_else"; "to_string"]

(* feedback/src/lib.rs: fn make_writer *)
let make_writer  () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"make_writer" ~params:[] ~literals:[] ~numbers:[] ~calls:["clone"]

(* feedback/src/lib.rs: fn logger_layer *)
let logger_layer  () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"logger_layer" ~params:[] ~literals:["codex_otel.log_only"; "codex_http_client::transport"; "codex_api::sse"; "rmcp::transport::auth"; "tungstenite"; "codex_api::responses_websocket_timing"; "codex_core::post_sampling_token_estimate"] ~numbers:[] ~calls:["layer"; "with_writer"; "make_writer"; "with_timer"; "with_ansi"; "with_target"; "with_filter"; "new"; "with_default"]

(* feedback/src/lib.rs: fn metadata_layer *)
let metadata_layer  () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"metadata_layer" ~params:[] ~literals:[] ~numbers:[] ~calls:["clone"; "with_filter"; "new"; "with_target"]

(* feedback/src/lib.rs: struct FeedbackMakeWriter *)
type feedback_make_writer = {
  feedback_make_writer_inner : Codex_json.t;
}

(* feedback/src/lib.rs: struct FeedbackWriter *)
type feedback_writer = {
  feedback_writer_inner : Codex_json.t;
}

(* feedback/src/lib.rs: fn read_rollout_attachment *)
let read_rollout_attachment ~max_bytes:max_bytes () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"read_rollout_attachment" ~params:[("max_bytes", max_bytes)] ~literals:["zst"] ~numbers:[] ~calls:["read_attachment_bytes"; "extension"; "is_some_and"; "rollout_id_from_path"; "is_none"; "read_attachment"]

(* feedback/src/lib.rs: struct FeedbackUploadOptions *)
type feedback_upload_options = {
  feedback_upload_options_classification : Codex_json.t;
  feedback_upload_options_reason : Codex_json.t option;
  feedback_upload_options_tags : Codex_json.t;
  feedback_upload_options_include_logs : bool;
  feedback_upload_options_rollouts : Codex_json.t;
  feedback_upload_options_extra_attachments : Codex_json.t list;
  feedback_upload_options_extra_attachment_paths : Codex_json.t;
  feedback_upload_options_session_source : Codex_json.t option;
  feedback_upload_options_logs_override : int64 list option;
}

(* feedback/src/lib.rs: fn refresh_logs *)
let refresh_logs ~feedback:feedback () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"refresh_logs" ~params:[("feedback", feedback)] ~literals:[] ~numbers:[] ~calls:["lock"; "unwrap_or_else"; "snapshot_bytes"]

(* feedback/src/lib.rs: fn with_feedback_diagnostics *)
let with_feedback_diagnostics ~feedback_diagnostics:feedback_diagnostics () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/lib.rs" ~name:"with_feedback_diagnostics" ~params:[("feedback_diagnostics", feedback_diagnostics)] ~literals:[] ~numbers:[] ~calls:[]

let codex_provider_surface_telemetry_registry = [
  ("analytics", "analytics/src/accepted_lines.rs", "struct", "AcceptedLineCounts", "accepted_line_counts");
  ("analytics", "analytics/src/accepted_lines.rs", "struct", "AcceptedLineFingerprintEventInput", "accepted_line_fingerprint_event_input");
  ("analytics", "analytics/src/accepted_lines.rs", "fn", "accepted_line_counts_from_unified_diff", "accepted_line_counts_from_unified_diff");
  ("analytics", "analytics/src/accepted_lines.rs", "fn", "fingerprint_hash", "fingerprint_hash");
  ("analytics", "analytics/src/accepted_lines.rs", "fn", "accepted_line_fingerprint_event_requests", "accepted_line_fingerprint_event_requests");
  ("analytics", "analytics/src/accepted_lines.rs", "fn", "accepted_line_repo_hash_for_cwd", "accepted_line_repo_hash_for_cwd");
  ("analytics", "analytics/src/analytics_capture.rs", "const", "ANALYTICS_EVENTS_CAPTURE_FILE_ENV_VAR", "analytics_events_capture_file_env_var");
  ("analytics", "analytics/src/analytics_capture.rs", "fn", "append_payload", "append_payload");
  ("analytics", "analytics/src/client.rs", "enum", "AnalyticsEventsQueueMessage", "analytics_events_queue_message");
  ("analytics", "analytics/src/client.rs", "struct", "AnalyticsEventsQueue", "analytics_events_queue");
  ("analytics", "analytics/src/client.rs", "struct", "AnalyticsEventsClient", "analytics_events_client");
  ("analytics", "analytics/src/client.rs", "fn", "update_thread_product_sku", "update_thread_product_sku");
  ("analytics", "analytics/src/client.rs", "fn", "new_with_event_transport", "new_with_event_transport");
  ("analytics", "analytics/src/client.rs", "fn", "new_with_runtime", "new_with_runtime");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_measurements", "track_plugin_measurements");
  ("analytics", "analytics/src/client.rs", "fn", "track_skill_invocations", "track_skill_invocations");
  ("analytics", "analytics/src/client.rs", "fn", "track_artifact_operation", "track_artifact_operation");
  ("analytics", "analytics/src/client.rs", "fn", "track_initialize", "track_initialize");
  ("analytics", "analytics/src/client.rs", "fn", "track_subagent_thread_started", "track_subagent_thread_started");
  ("analytics", "analytics/src/client.rs", "fn", "track_guardian_session_event", "track_guardian_session_event");
  ("analytics", "analytics/src/client.rs", "fn", "track_collab_tool_call", "track_collab_tool_call");
  ("analytics", "analytics/src/client.rs", "fn", "track_code_mode_tool_call", "track_code_mode_tool_call");
  ("analytics", "analytics/src/client.rs", "fn", "track_control_tool_call", "track_control_tool_call");
  ("analytics", "analytics/src/client.rs", "fn", "track_guardian_review", "track_guardian_review");
  ("analytics", "analytics/src/client.rs", "fn", "track_app_mentioned", "track_app_mentioned");
  ("analytics", "analytics/src/client.rs", "fn", "track_app_used", "track_app_used");
  ("analytics", "analytics/src/client.rs", "fn", "track_mcp_tool_call_elicitation", "track_mcp_tool_call_elicitation");
  ("analytics", "analytics/src/client.rs", "fn", "track_hook_run", "track_hook_run");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_used", "track_plugin_used");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_install_requested", "track_plugin_install_requested");
  ("analytics", "analytics/src/client.rs", "fn", "track_compaction", "track_compaction");
  ("analytics", "analytics/src/client.rs", "fn", "track_realtime_session_updated", "track_realtime_session_updated");
  ("analytics", "analytics/src/client.rs", "fn", "track_guardian_v2_event", "track_guardian_v2_event");
  ("analytics", "analytics/src/client.rs", "fn", "track_goal_event", "track_goal_event");
  ("analytics", "analytics/src/client.rs", "fn", "track_model_fallback", "track_model_fallback");
  ("analytics", "analytics/src/client.rs", "fn", "track_thread_hint_status", "track_thread_hint_status");
  ("analytics", "analytics/src/client.rs", "fn", "track_mcp_runtime_refresh", "track_mcp_runtime_refresh");
  ("analytics", "analytics/src/client.rs", "fn", "track_image_preparation", "track_image_preparation");
  ("analytics", "analytics/src/client.rs", "fn", "track_turn_resolved_config", "track_turn_resolved_config");
  ("analytics", "analytics/src/client.rs", "fn", "track_turn_token_usage", "track_turn_token_usage");
  ("analytics", "analytics/src/client.rs", "fn", "track_turn_profile", "track_turn_profile");
  ("analytics", "analytics/src/client.rs", "fn", "track_turn_codex_error", "track_turn_codex_error");
  ("analytics", "analytics/src/client.rs", "fn", "track_accepted_user_input", "track_accepted_user_input");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_installed", "track_plugin_installed");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_install_failed", "track_plugin_install_failed");
  ("analytics", "analytics/src/client.rs", "fn", "track_external_agent_config_import_completed", "track_external_agent_config_import_completed");
  ("analytics", "analytics/src/client.rs", "fn", "track_external_agent_config_import_failure", "track_external_agent_config_import_failure");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_uninstalled", "track_plugin_uninstalled");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_enabled", "track_plugin_enabled");
  ("analytics", "analytics/src/client.rs", "fn", "track_plugin_disabled", "track_plugin_disabled");
  ("analytics", "analytics/src/client.rs", "fn", "record_fact", "record_fact");
  ("analytics", "analytics/src/client.rs", "fn", "track_response", "track_response");
  ("analytics", "analytics/src/client.rs", "fn", "track_response_with_thread_originator", "track_response_with_thread_originator");
  ("analytics", "analytics/src/client.rs", "fn", "track_error_response", "track_error_response");
  ("analytics", "analytics/src/client.rs", "fn", "track_server_request", "track_server_request");
  ("analytics", "analytics/src/client.rs", "fn", "track_server_response", "track_server_response");
  ("analytics", "analytics/src/client.rs", "fn", "track_effective_permissions_approval_response", "track_effective_permissions_approval_response");
  ("analytics", "analytics/src/client.rs", "fn", "track_server_request_aborted", "track_server_request_aborted");
  ("analytics", "analytics/src/event_transport.rs", "struct", "AnalyticsTransportEvent", "analytics_transport_event");
  ("analytics", "analytics/src/event_transport.rs", "enum", "AnalyticsEventDelivery", "analytics_event_delivery");
  ("analytics", "analytics/src/event_transport.rs", "trait", "AnalyticsEventTransport", "analytics_event_transport");
  ("analytics", "analytics/src/events.rs", "struct", "CodexArtifactOperationEventRequest", "codex_artifact_operation_event_request");
  ("analytics", "analytics/src/events.rs", "fn", "codex_artifact_operation_event_request", "events_codex_artifact_operation_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexAcceptedLineFingerprintsEventRequest", "codex_accepted_line_fingerprints_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "SkillInvocationEventRequest", "skill_invocation_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexAppServerClientMetadata", "codex_app_server_client_metadata");
  ("analytics", "analytics/src/events.rs", "struct", "CodexRuntimeMetadata", "codex_runtime_metadata");
  ("analytics", "analytics/src/events.rs", "struct", "GuardianReviewEventRequest", "guardian_review_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "GuardianReviewEventParams", "guardian_review_event_params");
  ("analytics", "analytics/src/events.rs", "struct", "GuardianReviewTrackContext", "guardian_review_track_context");
  ("analytics", "analytics/src/events.rs", "struct", "GuardianReviewAnalyticsResult", "guardian_review_analytics_result");
  ("analytics", "analytics/src/events.rs", "fn", "without_session", "without_session");
  ("analytics", "analytics/src/events.rs", "fn", "from_session", "from_session");
  ("analytics", "analytics/src/events.rs", "struct", "GuardianReviewSessionAnalyticsParams", "guardian_review_session_analytics_params");
  ("analytics", "analytics/src/events.rs", "struct", "CodexToolItemEventBase", "codex_tool_item_event_base");
  ("analytics", "analytics/src/events.rs", "struct", "CodexCuaToolCallStartedEventRequest", "codex_cua_tool_call_started_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexReviewEventRequest", "codex_review_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexCommandExecutionEventRequest", "codex_command_execution_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexPluginMeasurementEventRequest", "codex_plugin_measurement_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexFileChangeEventRequest", "codex_file_change_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexMcpToolCallEventRequest", "codex_mcp_tool_call_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexDynamicToolCallEventRequest", "codex_dynamic_tool_call_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexControlToolCallEventRequest", "codex_control_tool_call_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexCollabAgentToolCallEventRequest", "codex_collab_agent_tool_call_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexWebSearchEventRequest", "codex_web_search_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexImageGenerationEventRequest", "codex_image_generation_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexAppMentionedEventRequest", "codex_app_mentioned_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexAppUsedEventRequest", "codex_app_used_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexHookRunEventRequest", "codex_hook_run_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexCompactionEventRequest", "codex_compaction_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexGoalEventRequest", "codex_goal_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexTurnEventRequest", "codex_turn_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexTurnSteerEventRequest", "codex_turn_steer_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexPluginInstallRequestedPluginMetadata", "codex_plugin_install_requested_plugin_metadata");
  ("analytics", "analytics/src/events.rs", "struct", "CodexPluginInstallRequestedEventRequest", "codex_plugin_install_requested_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexPluginEventRequest", "codex_plugin_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexPluginInstallFailedEventRequest", "codex_plugin_install_failed_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexOnboardingExternalAgentImportCompleteEventRequest", "codex_onboarding_external_agent_import_complete_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexOnboardingExternalAgentImportFailureEventRequest", "codex_onboarding_external_agent_import_failure_event_request");
  ("analytics", "analytics/src/events.rs", "struct", "CodexPluginUsedEventRequest", "codex_plugin_used_event_request");
  ("analytics", "analytics/src/events.rs", "fn", "codex_app_metadata", "codex_app_metadata");
  ("analytics", "analytics/src/events.rs", "fn", "codex_plugin_metadata", "codex_plugin_metadata");
  ("analytics", "analytics/src/events.rs", "fn", "codex_plugin_install_requested_metadata", "codex_plugin_install_requested_metadata");
  ("analytics", "analytics/src/events.rs", "fn", "codex_compaction_event_params", "codex_compaction_event_params");
  ("analytics", "analytics/src/events.rs", "fn", "codex_goal_event_params", "codex_goal_event_params");
  ("analytics", "analytics/src/events.rs", "fn", "codex_plugin_used_metadata", "codex_plugin_used_metadata");
  ("analytics", "analytics/src/events.rs", "fn", "codex_hook_run_metadata", "codex_hook_run_metadata");
  ("analytics", "analytics/src/events.rs", "fn", "current_runtime_metadata", "current_runtime_metadata");
  ("analytics", "analytics/src/events.rs", "fn", "subagent_thread_started_event_request", "subagent_thread_started_event_request");
  ("analytics", "analytics/src/events.rs", "fn", "subagent_source_name", "subagent_source_name");
  ("analytics", "analytics/src/facts.rs", "struct", "TrackEventsContext", "track_events_context");
  ("analytics", "analytics/src/facts.rs", "struct", "ControlToolCallFact", "control_tool_call_fact");
  ("analytics", "analytics/src/facts.rs", "fn", "build_track_events_context", "build_track_events_context");
  ("analytics", "analytics/src/facts.rs", "struct", "ImagePreparationMetadata", "image_preparation_metadata");
  ("analytics", "analytics/src/facts.rs", "struct", "ImagePreparationFact", "image_preparation_fact");
  ("analytics", "analytics/src/facts.rs", "struct", "TurnResolvedConfigFact", "turn_resolved_config_fact");
  ("analytics", "analytics/src/facts.rs", "struct", "TurnTokenUsageFact", "turn_token_usage_fact");
  ("analytics", "analytics/src/facts.rs", "struct", "TurnProfileFact", "turn_profile_fact");
  ("analytics", "analytics/src/facts.rs", "struct", "TurnCodexErrorFact", "turn_codex_error_fact");
  ("analytics", "analytics/src/facts.rs", "enum", "AnalyticsJsonRpcError", "analytics_json_rpc_error");
  ("analytics", "analytics/src/facts.rs", "enum", "TurnSteerRequestError", "turn_steer_request_error");
  ("analytics", "analytics/src/facts.rs", "enum", "SkillInvocationLocation", "skill_invocation_location");
  ("analytics", "analytics/src/facts.rs", "struct", "AppInvocation", "app_invocation");
  ("analytics", "analytics/src/facts.rs", "struct", "SubAgentThreadStartedInput", "sub_agent_thread_started_input");
  ("analytics", "analytics/src/facts.rs", "struct", "ArtifactOperationInput", "artifact_operation_input");
  ("analytics", "analytics/src/facts.rs", "struct", "PluginMeasurementsInput", "plugin_measurements_input");
  ("analytics", "analytics/src/facts.rs", "struct", "SkillInvokedInput", "skill_invoked_input");
  ("analytics", "analytics/src/facts.rs", "struct", "AppMentionedInput", "app_mentioned_input");
  ("analytics", "analytics/src/facts.rs", "struct", "AppUsedInput", "app_used_input");
  ("analytics", "analytics/src/facts.rs", "struct", "HookRunInput", "hook_run_input");
  ("analytics", "analytics/src/facts.rs", "struct", "HookRunFact", "hook_run_fact");
  ("analytics", "analytics/src/facts.rs", "struct", "PluginUsedInput", "plugin_used_input");
  ("analytics", "analytics/src/facts.rs", "struct", "PluginInstallRequestedPlugin", "plugin_install_requested_plugin");
  ("analytics", "analytics/src/facts.rs", "struct", "PluginInstallRequestedInput", "plugin_install_requested_input");
  ("analytics", "analytics/src/facts.rs", "struct", "PluginEventMetadata", "plugin_event_metadata");
  ("analytics", "analytics/src/facts.rs", "struct", "PluginStateChangedInput", "plugin_state_changed_input");
  ("analytics", "analytics/src/facts.rs", "struct", "PluginInstallFailedInput", "plugin_install_failed_input");
  ("analytics", "analytics/src/facts.rs", "struct", "ExternalAgentConfigImportCompletedInput", "external_agent_config_import_completed_input");
  ("analytics", "analytics/src/facts.rs", "struct", "ExternalAgentConfigImportFailureInput", "external_agent_config_import_failure_input");
  ("analytics", "analytics/src/guardian_v2.rs", "enum", "GuardianV2EventKind", "guardian_v2_event_kind");
  ("analytics", "analytics/src/guardian_v2.rs", "struct", "GuardianV2EventRequest", "guardian_v2_event_request");
  ("analytics", "analytics/src/mcp_runtime_refresh.rs", "struct", "McpRuntimeRefreshEventRequest", "mcp_runtime_refresh_event_request");
  ("analytics", "analytics/src/model_fallback.rs", "struct", "CodexModelFallbackEvent", "codex_model_fallback_event");
  ("analytics", "analytics/src/model_fallback.rs", "enum", "ModelFallbackPhase", "model_fallback_phase");
  ("analytics", "analytics/src/model_fallback.rs", "struct", "ModelFallbackEventRequest", "model_fallback_event_request");
  ("analytics", "analytics/src/product_attribution.rs", "enum", "ThreadProductUpdate", "thread_product_update");
  ("analytics", "analytics/src/reducer.rs", "struct", "AnalyticsReducer", "analytics_reducer");
  ("analytics", "analytics/src/reducer.rs", "fn", "tracked_tool_item_id", "tracked_tool_item_id");
  ("analytics", "analytics/src/reducer.rs", "fn", "normalize_path_for_skill_id", "normalize_path_for_skill_id");
  ("analytics", "analytics/src/thread_hint.rs", "struct", "ThreadHintStatusEventRequest", "thread_hint_status_event_request");
  ("analytics", "analytics/src/turn_critical_path.rs", "struct", "TurnCriticalPathDurations", "turn_critical_path_durations");
  ("analytics", "analytics/src/turn_critical_path.rs", "struct", "CriticalPathEventParams", "critical_path_event_params");
  ("feedback", "feedback/src/daemon_logs.rs", "fn", "daemon_log_attachments", "daemon_log_attachments");
  ("feedback", "feedback/src/feedback_diagnostics.rs", "const", "FEEDBACK_DIAGNOSTICS_ATTACHMENT_FILENAME", "feedback_diagnostics_attachment_filename");
  ("feedback", "feedback/src/feedback_diagnostics.rs", "fn", "collect_from_env", "collect_from_env");
  ("feedback", "feedback/src/guardian.rs", "fn", "record_guardian_review_failure", "record_guardian_review_failure");
  ("feedback", "feedback/src/lib.rs", "fn", "emit_feedback_request_tags", "emit_feedback_request_tags");
  ("feedback", "feedback/src/lib.rs", "fn", "emit_feedback_request_tags_with_auth_env", "emit_feedback_request_tags_with_auth_env");
  ("feedback", "feedback/src/lib.rs", "fn", "make_writer", "make_writer");
  ("feedback", "feedback/src/lib.rs", "fn", "logger_layer", "logger_layer");
  ("feedback", "feedback/src/lib.rs", "fn", "metadata_layer", "metadata_layer");
  ("feedback", "feedback/src/lib.rs", "struct", "FeedbackMakeWriter", "feedback_make_writer");
  ("feedback", "feedback/src/lib.rs", "struct", "FeedbackWriter", "feedback_writer");
  ("feedback", "feedback/src/lib.rs", "fn", "read_rollout_attachment", "read_rollout_attachment");
  ("feedback", "feedback/src/lib.rs", "struct", "FeedbackUploadOptions", "feedback_upload_options");
  ("feedback", "feedback/src/lib.rs", "fn", "refresh_logs", "refresh_logs");
  ("feedback", "feedback/src/lib.rs", "fn", "with_feedback_diagnostics", "with_feedback_diagnostics");
]
let codex_provider_surface_telemetry_registry_count = 167
