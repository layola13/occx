(* Provider census completion (analytics, feedback, statsig, otel):
   upstream pub items (any visibility qualifier, any indent,
   non-test .rs at baseline 52baeae) that the earlier
   2,627-item census missed by name. Structs carry upstream
   fields plus a _make constructor, enums upstream variants,
   constants upstream literal values, traits upstream method
   lists, and functions delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from the
   upstream body (semantic deepening pass, 2026-12-24). *)

(* analytics/src/event_transport.rs: fn retain_http_events *)
let retain_http_events ~events:events ~product_sku:product_sku ~transport:transport () =
  Codex_provider_surface_semantics.apply ~crate:"analytics" ~file:"analytics/src/event_transport.rs" ~name:"retain_http_events" ~params:[("events", events); ("product_sku", product_sku); ("transport", transport)] ~literals:["failed to prepare event for host analytics transport"] ~numbers:[] ~calls:["with_capacity"; "len"; "event_type"; "selects"; "push"; "to_value"; "publish"; "map"]

(* analytics/src/events.rs: enum AppServerRpcTransport *)
type app_server_rpc_transport =
  | App_server_rpc_transport_Stdio of Codex_json.t
  | App_server_rpc_transport_Websocket of Codex_json.t
  | App_server_rpc_transport_InProcess of Codex_json.t
let app_server_rpc_transport_variants = ["Stdio"; "Websocket"; "InProcess"]

(* analytics/src/events.rs: struct CodexAcceptedLineFingerprintsEventParams *)
type codex_accepted_line_fingerprints_event_params = {
  codex_accepted_line_fingerprints_event_params_event_type : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_turn_id : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_thread_id : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_product_surface : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_model_slug : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_completed_at : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_repo_hash : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_accepted_added_lines : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_accepted_deleted_lines : Codex_json.t;
  codex_accepted_line_fingerprints_event_params_line_fingerprints : Codex_json.t;
}
let codex_accepted_line_fingerprints_event_params_make ~event_type ~turn_id ~thread_id ~product_surface ~model_slug ~completed_at ~repo_hash ~accepted_added_lines ~accepted_deleted_lines ~line_fingerprints () = Codex_json.Obj [("event_type", event_type); ("turn_id", turn_id); ("thread_id", thread_id); ("product_surface", product_surface); ("model_slug", model_slug); ("completed_at", completed_at); ("repo_hash", repo_hash); ("accepted_added_lines", accepted_added_lines); ("accepted_deleted_lines", accepted_deleted_lines); ("line_fingerprints", line_fingerprints)]

(* analytics/src/events.rs: struct CodexAppUsedMetadata *)
type codex_app_used_metadata = {
  codex_app_used_metadata_app : Codex_json.t;
  codex_app_used_metadata_voice_session_id : Codex_json.t;
  codex_app_used_metadata_elicitation_type : Codex_json.t;
}
let codex_app_used_metadata_make ~app ~voice_session_id ~elicitation_type () = Codex_json.Obj [("app", app); ("voice_session_id", voice_session_id); ("elicitation_type", elicitation_type)]

(* analytics/src/events.rs: struct CodexArtifactOperationEventParams *)
type codex_artifact_operation_event_params = {
  codex_artifact_operation_event_params_ption : Codex_json.t;
  codex_artifact_operation_event_params_turn_trigger : Codex_json.t;
  codex_artifact_operation_event_params_thread_id : Codex_json.t;
  codex_artifact_operation_event_params_turn_id : Codex_json.t;
  codex_artifact_operation_event_params_item_id : Codex_json.t;
  codex_artifact_operation_event_params_lifecycle : Codex_json.t;
  codex_artifact_operation_event_params_occurred_at_ms : Codex_json.t;
  codex_artifact_operation_event_params_product_client_id : Codex_json.t;
  codex_artifact_operation_event_params_runtime : Codex_json.t;
  codex_artifact_operation_event_params_model_slug : Codex_json.t;
  codex_artifact_operation_event_params_plugin_id : Codex_json.t;
  codex_artifact_operation_event_params_script_path : Codex_json.t;
  codex_artifact_operation_event_params_skill : Codex_json.t;
  codex_artifact_operation_event_params_artifact_type : Codex_json.t;
  codex_artifact_operation_event_params_operation_kind : Codex_json.t;
  codex_artifact_operation_event_params_expected_output_count : Codex_json.t;
  codex_artifact_operation_event_params_output_format : Codex_json.t;
  codex_artifact_operation_event_params_execution_backend : Codex_json.t;
}
let codex_artifact_operation_event_params_make ~ption ~turn_trigger ~thread_id ~turn_id ~item_id ~lifecycle ~occurred_at_ms ~product_client_id ~runtime ~model_slug ~plugin_id ~script_path ~skill ~artifact_type ~operation_kind ~expected_output_count ~output_format ~execution_backend () = Codex_json.Obj [("ption", ption); ("turn_trigger", turn_trigger); ("thread_id", thread_id); ("turn_id", turn_id); ("item_id", item_id); ("lifecycle", lifecycle); ("occurred_at_ms", occurred_at_ms); ("product_client_id", product_client_id); ("runtime", runtime); ("model_slug", model_slug); ("plugin_id", plugin_id); ("script_path", script_path); ("skill", skill); ("artifact_type", artifact_type); ("operation_kind", operation_kind); ("expected_output_count", expected_output_count); ("output_format", output_format); ("execution_backend", execution_backend)]

(* analytics/src/events.rs: struct CodexCollabAgentToolCallEventParams *)
type codex_collab_agent_tool_call_event_params = {
  codex_collab_agent_tool_call_event_params_base : Codex_json.t;
  codex_collab_agent_tool_call_event_params_sender_thread_id : Codex_json.t;
  codex_collab_agent_tool_call_event_params_receiver_thread_count : Codex_json.t;
  codex_collab_agent_tool_call_event_params_receiver_thread_ids : Codex_json.t;
  codex_collab_agent_tool_call_event_params_requested_model : Codex_json.t;
  codex_collab_agent_tool_call_event_params_requested_reasoning_effort : Codex_json.t;
  codex_collab_agent_tool_call_event_params_agent_state_count : Codex_json.t;
  codex_collab_agent_tool_call_event_params_completed_agent_count : Codex_json.t;
  codex_collab_agent_tool_call_event_params_failed_agent_count : Codex_json.t;
}
let codex_collab_agent_tool_call_event_params_make ~base ~sender_thread_id ~receiver_thread_count ~receiver_thread_ids ~requested_model ~requested_reasoning_effort ~agent_state_count ~completed_agent_count ~failed_agent_count () = Codex_json.Obj [("base", base); ("sender_thread_id", sender_thread_id); ("receiver_thread_count", receiver_thread_count); ("receiver_thread_ids", receiver_thread_ids); ("requested_model", requested_model); ("requested_reasoning_effort", requested_reasoning_effort); ("agent_state_count", agent_state_count); ("completed_agent_count", completed_agent_count); ("failed_agent_count", failed_agent_count)]

(* analytics/src/events.rs: struct CodexCommandExecutionEventParams *)
type codex_command_execution_event_params = {
  codex_command_execution_event_params_sandbox_backend : Codex_json.t;
  codex_command_execution_event_params_ption : Codex_json.t;
  codex_command_execution_event_params_executor_environment_id : Codex_json.t;
  codex_command_execution_event_params_model_slug : Codex_json.t;
  codex_command_execution_event_params_reasoning_effort : Codex_json.t;
  codex_command_execution_event_params_base : Codex_json.t;
  codex_command_execution_event_params_plugin_id : Codex_json.t;
  codex_command_execution_event_params_script_path : Codex_json.t;
  codex_command_execution_event_params_command_execution_source : Codex_json.t;
  codex_command_execution_event_params_exit_code : Codex_json.t;
  codex_command_execution_event_params_command_total_action_count : Codex_json.t;
  codex_command_execution_event_params_command_read_action_count : Codex_json.t;
  codex_command_execution_event_params_command_list_files_action_count : Codex_json.t;
  codex_command_execution_event_params_command_search_action_count : Codex_json.t;
  codex_command_execution_event_params_command_unknown_action_count : Codex_json.t;
}
let codex_command_execution_event_params_make ~sandbox_backend ~ption ~executor_environment_id ~model_slug ~reasoning_effort ~base ~plugin_id ~script_path ~command_execution_source ~exit_code ~command_total_action_count ~command_read_action_count ~command_list_files_action_count ~command_search_action_count ~command_unknown_action_count () = Codex_json.Obj [("sandbox_backend", sandbox_backend); ("ption", ption); ("executor_environment_id", executor_environment_id); ("model_slug", model_slug); ("reasoning_effort", reasoning_effort); ("base", base); ("plugin_id", plugin_id); ("script_path", script_path); ("command_execution_source", command_execution_source); ("exit_code", exit_code); ("command_total_action_count", command_total_action_count); ("command_read_action_count", command_read_action_count); ("command_list_files_action_count", command_list_files_action_count); ("command_search_action_count", command_search_action_count); ("command_unknown_action_count", command_unknown_action_count)]

(* analytics/src/events.rs: struct CodexControlToolCallEventParams *)
type codex_control_tool_call_event_params = {
  codex_control_tool_call_event_params_base : Codex_json.t;
  codex_control_tool_call_event_params_success : Codex_json.t;
}
let codex_control_tool_call_event_params_make ~base ~success () = Codex_json.Obj [("base", base); ("success", success)]

(* analytics/src/events.rs: struct CodexCuaToolCallStartedEventParams *)
type codex_cua_tool_call_started_event_params = {
  codex_cua_tool_call_started_event_params_ption : Codex_json.t;
  codex_cua_tool_call_started_event_params_turn_trigger : Codex_json.t;
  codex_cua_tool_call_started_event_params_thread_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_session_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_turn_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_root_turn_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_item_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_cell_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_parent_call_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_originating_response_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_app_server_client : Codex_json.t;
  codex_cua_tool_call_started_event_params_runtime : Codex_json.t;
  codex_cua_tool_call_started_event_params_thread_source : Codex_json.t;
  codex_cua_tool_call_started_event_params_subagent_source : Codex_json.t;
  codex_cua_tool_call_started_event_params_parent_thread_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_tool_event_type : Codex_json.t;
  codex_cua_tool_call_started_event_params_started_at_ms : Codex_json.t;
  codex_cua_tool_call_started_event_params_mcp_server_name : Codex_json.t;
  codex_cua_tool_call_started_event_params_mcp_tool_name : Codex_json.t;
  codex_cua_tool_call_started_event_params_plugin_id : Codex_json.t;
  codex_cua_tool_call_started_event_params_connector_id : Codex_json.t;
}
let codex_cua_tool_call_started_event_params_make ~ption ~turn_trigger ~thread_id ~session_id ~turn_id ~root_turn_id ~item_id ~cell_id ~parent_call_id ~originating_response_id ~app_server_client ~runtime ~thread_source ~subagent_source ~parent_thread_id ~tool_event_type ~started_at_ms ~mcp_server_name ~mcp_tool_name ~plugin_id ~connector_id () = Codex_json.Obj [("ption", ption); ("turn_trigger", turn_trigger); ("thread_id", thread_id); ("session_id", session_id); ("turn_id", turn_id); ("root_turn_id", root_turn_id); ("item_id", item_id); ("cell_id", cell_id); ("parent_call_id", parent_call_id); ("originating_response_id", originating_response_id); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id); ("tool_event_type", tool_event_type); ("started_at_ms", started_at_ms); ("mcp_server_name", mcp_server_name); ("mcp_tool_name", mcp_tool_name); ("plugin_id", plugin_id); ("connector_id", connector_id)]

(* analytics/src/events.rs: struct CodexDynamicToolCallEventParams *)
type codex_dynamic_tool_call_event_params = {
  codex_dynamic_tool_call_event_params_base : Codex_json.t;
  codex_dynamic_tool_call_event_params_dynamic_tool_name : Codex_json.t;
  codex_dynamic_tool_call_event_params_success : Codex_json.t;
  codex_dynamic_tool_call_event_params_output_content_item_count : Codex_json.t;
  codex_dynamic_tool_call_event_params_output_text_item_count : Codex_json.t;
  codex_dynamic_tool_call_event_params_output_image_item_count : Codex_json.t;
  codex_dynamic_tool_call_event_params_output_audio_item_count : Codex_json.t;
}
let codex_dynamic_tool_call_event_params_make ~base ~dynamic_tool_name ~success ~output_content_item_count ~output_text_item_count ~output_image_item_count ~output_audio_item_count () = Codex_json.Obj [("base", base); ("dynamic_tool_name", dynamic_tool_name); ("success", success); ("output_content_item_count", output_content_item_count); ("output_text_item_count", output_text_item_count); ("output_image_item_count", output_image_item_count); ("output_audio_item_count", output_audio_item_count)]

(* analytics/src/events.rs: struct CodexFileChangeEventParams *)
type codex_file_change_event_params = {
  codex_file_change_event_params_base : Codex_json.t;
  codex_file_change_event_params_file_change_count : Codex_json.t;
  codex_file_change_event_params_file_add_count : Codex_json.t;
  codex_file_change_event_params_file_update_count : Codex_json.t;
  codex_file_change_event_params_file_delete_count : Codex_json.t;
  codex_file_change_event_params_file_move_count : Codex_json.t;
}
let codex_file_change_event_params_make ~base ~file_change_count ~file_add_count ~file_update_count ~file_delete_count ~file_move_count () = Codex_json.Obj [("base", base); ("file_change_count", file_change_count); ("file_add_count", file_add_count); ("file_update_count", file_update_count); ("file_delete_count", file_delete_count); ("file_move_count", file_move_count)]

(* analytics/src/events.rs: struct CodexImageGenerationEventParams *)
type codex_image_generation_event_params = {
  codex_image_generation_event_params_base : Codex_json.t;
  codex_image_generation_event_params_revised_prompt_present : Codex_json.t;
  codex_image_generation_event_params_saved_path_present : Codex_json.t;
  codex_image_generation_event_params_transparent_background : Codex_json.t;
  codex_image_generation_event_params_imagegen_request_id : Codex_json.t;
  codex_image_generation_event_params_generation_id : Codex_json.t;
}
let codex_image_generation_event_params_make ~base ~revised_prompt_present ~saved_path_present ~transparent_background ~imagegen_request_id ~generation_id () = Codex_json.Obj [("base", base); ("revised_prompt_present", revised_prompt_present); ("saved_path_present", saved_path_present); ("transparent_background", transparent_background); ("imagegen_request_id", imagegen_request_id); ("generation_id", generation_id)]

(* analytics/src/events.rs: struct CodexMcpToolCallEventParams *)
type codex_mcp_tool_call_event_params = {
  codex_mcp_tool_call_event_params_base : Codex_json.t;
  codex_mcp_tool_call_event_params_mcp_server_name : Codex_json.t;
  codex_mcp_tool_call_event_params_mcp_tool_name : Codex_json.t;
  codex_mcp_tool_call_event_params_mcp_error_present : Codex_json.t;
  codex_mcp_tool_call_event_params_plugin_id : Codex_json.t;
  codex_mcp_tool_call_event_params_connector_id : Codex_json.t;
  codex_mcp_tool_call_event_params_voice_session_id : Codex_json.t;
  codex_mcp_tool_call_event_params_elicitation_type : Codex_json.t;
}
let codex_mcp_tool_call_event_params_make ~base ~mcp_server_name ~mcp_tool_name ~mcp_error_present ~plugin_id ~connector_id ~voice_session_id ~elicitation_type () = Codex_json.Obj [("base", base); ("mcp_server_name", mcp_server_name); ("mcp_tool_name", mcp_tool_name); ("mcp_error_present", mcp_error_present); ("plugin_id", plugin_id); ("connector_id", connector_id); ("voice_session_id", voice_session_id); ("elicitation_type", elicitation_type)]

(* analytics/src/events.rs: struct CodexOnboardingExternalAgentImportCompleteMetadata *)
type codex_onboarding_external_agent_import_complete_metadata = {
  codex_onboarding_external_agent_import_complete_metadata_import_id : Codex_json.t;
  codex_onboarding_external_agent_import_complete_metadata_source : Codex_json.t;
  codex_onboarding_external_agent_import_complete_metadata_provider_id : Codex_json.t;
  codex_onboarding_external_agent_import_complete_metadata_item_type : Codex_json.t;
  codex_onboarding_external_agent_import_complete_metadata_success_count : Codex_json.t;
  codex_onboarding_external_agent_import_complete_metadata_failed_count : Codex_json.t;
  codex_onboarding_external_agent_import_complete_metadata_product_client_id : Codex_json.t;
}
let codex_onboarding_external_agent_import_complete_metadata_make ~import_id ~source ~provider_id ~item_type ~success_count ~failed_count ~product_client_id () = Codex_json.Obj [("import_id", import_id); ("source", source); ("provider_id", provider_id); ("item_type", item_type); ("success_count", success_count); ("failed_count", failed_count); ("product_client_id", product_client_id)]

(* analytics/src/events.rs: struct CodexOnboardingExternalAgentImportFailureMetadata *)
type codex_onboarding_external_agent_import_failure_metadata = {
  codex_onboarding_external_agent_import_failure_metadata_import_id : Codex_json.t;
  codex_onboarding_external_agent_import_failure_metadata_source : Codex_json.t;
  codex_onboarding_external_agent_import_failure_metadata_provider_id : Codex_json.t;
  codex_onboarding_external_agent_import_failure_metadata_item_type : Codex_json.t;
  codex_onboarding_external_agent_import_failure_metadata_failure_stage : Codex_json.t;
  codex_onboarding_external_agent_import_failure_metadata_error_type : Codex_json.t;
  codex_onboarding_external_agent_import_failure_metadata_sub_error_type : Codex_json.t;
  codex_onboarding_external_agent_import_failure_metadata_product_client_id : Codex_json.t;
}
let codex_onboarding_external_agent_import_failure_metadata_make ~import_id ~source ~provider_id ~item_type ~failure_stage ~error_type ~sub_error_type ~product_client_id () = Codex_json.Obj [("import_id", import_id); ("source", source); ("provider_id", provider_id); ("item_type", item_type); ("failure_stage", failure_stage); ("error_type", error_type); ("sub_error_type", sub_error_type); ("product_client_id", product_client_id)]

(* analytics/src/events.rs: struct CodexPluginInstallFailedMetadata *)
type codex_plugin_install_failed_metadata = {
  codex_plugin_install_failed_metadata_plugin : Codex_json.t;
  codex_plugin_install_failed_metadata_source : Codex_json.t;
  codex_plugin_install_failed_metadata_error_type : Codex_json.t;
  codex_plugin_install_failed_metadata_sub_error_type : Codex_json.t;
}
let codex_plugin_install_failed_metadata_make ~plugin ~source ~error_type ~sub_error_type () = Codex_json.Obj [("plugin", plugin); ("source", source); ("error_type", error_type); ("sub_error_type", sub_error_type)]

(* analytics/src/events.rs: struct CodexPluginMeasurementEventParams *)
type codex_plugin_measurement_event_params = {
  codex_plugin_measurement_event_params_thread_id : Codex_json.t;
  codex_plugin_measurement_event_params_turn_id : Codex_json.t;
  codex_plugin_measurement_event_params_item_id : Codex_json.t;
  codex_plugin_measurement_event_params_originator : Codex_json.t;
  codex_plugin_measurement_event_params_model_slug : Codex_json.t;
  codex_plugin_measurement_event_params_reasoning_effort : Codex_json.t;
  codex_plugin_measurement_event_params_plugin_id : Codex_json.t;
  codex_plugin_measurement_event_params_execution_id : Codex_json.t;
  codex_plugin_measurement_event_params_operation : Codex_json.t;
  codex_plugin_measurement_event_params_measurement_name : Codex_json.t;
  codex_plugin_measurement_event_params_number_value : Codex_json.t;
  codex_plugin_measurement_event_params_dimensions : Codex_json.t;
}
let codex_plugin_measurement_event_params_make ~thread_id ~turn_id ~item_id ~originator ~model_slug ~reasoning_effort ~plugin_id ~execution_id ~operation ~measurement_name ~number_value ~dimensions () = Codex_json.Obj [("thread_id", thread_id); ("turn_id", turn_id); ("item_id", item_id); ("originator", originator); ("model_slug", model_slug); ("reasoning_effort", reasoning_effort); ("plugin_id", plugin_id); ("execution_id", execution_id); ("operation", operation); ("measurement_name", measurement_name); ("number_value", number_value); ("dimensions", dimensions)]

(* analytics/src/events.rs: struct CodexReviewEventParams *)
type codex_review_event_params = {
  codex_review_event_params_thread_id : Codex_json.t;
  codex_review_event_params_turn_id : Codex_json.t;
  codex_review_event_params_item_id : Codex_json.t;
  codex_review_event_params_review_id : Codex_json.t;
  codex_review_event_params_app_server_client : Codex_json.t;
  codex_review_event_params_runtime : Codex_json.t;
  codex_review_event_params_thread_source : Codex_json.t;
  codex_review_event_params_subagent_source : Codex_json.t;
  codex_review_event_params_parent_thread_id : Codex_json.t;
  codex_review_event_params_subject_kind : Codex_json.t;
  codex_review_event_params_subject_name : Codex_json.t;
  codex_review_event_params_reviewer : Codex_json.t;
  codex_review_event_params_trigger : Codex_json.t;
  codex_review_event_params_status : Codex_json.t;
  codex_review_event_params_resolution : Codex_json.t;
  codex_review_event_params_started_at_ms : Codex_json.t;
  codex_review_event_params_completed_at_ms : Codex_json.t;
  codex_review_event_params_duration_ms : Codex_json.t;
}
let codex_review_event_params_make ~thread_id ~turn_id ~item_id ~review_id ~app_server_client ~runtime ~thread_source ~subagent_source ~parent_thread_id ~subject_kind ~subject_name ~reviewer ~trigger ~status ~resolution ~started_at_ms ~completed_at_ms ~duration_ms () = Codex_json.Obj [("thread_id", thread_id); ("turn_id", turn_id); ("item_id", item_id); ("review_id", review_id); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id); ("subject_kind", subject_kind); ("subject_name", subject_name); ("reviewer", reviewer); ("trigger", trigger); ("status", status); ("resolution", resolution); ("started_at_ms", started_at_ms); ("completed_at_ms", completed_at_ms); ("duration_ms", duration_ms)]

(* analytics/src/events.rs: struct CodexTurnEventParams *)
type codex_turn_event_params = {
  codex_turn_event_params_critical_path : Codex_json.t;
  codex_turn_event_params_thread_id : Codex_json.t;
  codex_turn_event_params_session_id : Codex_json.t;
  codex_turn_event_params_turn_id : Codex_json.t;
  codex_turn_event_params_active_plugin_ids_at_turn_start : Codex_json.t;
  codex_turn_event_params_voice_session_id : Codex_json.t;
  codex_turn_event_params_root_turn_id : Codex_json.t;
  codex_turn_event_params_turn_trigger : Codex_json.t;
  codex_turn_event_params_codex_turn_source : Codex_json.t;
  codex_turn_event_params_submission_type : Codex_json.t;
  codex_turn_event_params_app_server_client : Codex_json.t;
  codex_turn_event_params_runtime : Codex_json.t;
  codex_turn_event_params_ephemeral : Codex_json.t;
  codex_turn_event_params_thread_source : Codex_json.t;
  codex_turn_event_params_initialization_mode : Codex_json.t;
  codex_turn_event_params_subagent_source : Codex_json.t;
  codex_turn_event_params_parent_thread_id : Codex_json.t;
  codex_turn_event_params_model : Codex_json.t;
  codex_turn_event_params_model_provider : Codex_json.t;
  codex_turn_event_params_sandbox_policy : Codex_json.t;
  codex_turn_event_params_reasoning_effort : Codex_json.t;
  codex_turn_event_params_reasoning_summary : Codex_json.t;
  codex_turn_event_params_service_tier : Codex_json.t;
  codex_turn_event_params_approval_policy : Codex_json.t;
  codex_turn_event_params_ption : Codex_json.t;
  codex_turn_event_params_granular_approval_config : Codex_json.t;
  codex_turn_event_params_approvals_reviewer : Codex_json.t;
  codex_turn_event_params_guardian_v2_enabled : Codex_json.t;
  codex_turn_event_params_multi_agent_version : Codex_json.t;
  codex_turn_event_params_sandbox_network_access : Codex_json.t;
  codex_turn_event_params_windows_mxc_opt_out : Codex_json.t;
  codex_turn_event_params_collaboration_mode : Codex_json.t;
  codex_turn_event_params_personality : Codex_json.t;
  codex_turn_event_params_workspace_kind : Codex_json.t;
  codex_turn_event_params_num_input_images : Codex_json.t;
  codex_turn_event_params_image_preparations : Codex_json.t;
  codex_turn_event_params_is_first_turn : Codex_json.t;
  codex_turn_event_params_status : Codex_json.t;
  codex_turn_event_params_explicit_client_interrupt_requested_at_ms : Codex_json.t;
  codex_turn_event_params_turn_error : Codex_json.t;
}
let codex_turn_event_params_make ~critical_path ~thread_id ~session_id ~turn_id ~active_plugin_ids_at_turn_start ~voice_session_id ~root_turn_id ~turn_trigger ~codex_turn_source ~submission_type ~app_server_client ~runtime ~ephemeral ~thread_source ~initialization_mode ~subagent_source ~parent_thread_id ~model ~model_provider ~sandbox_policy ~reasoning_effort ~reasoning_summary ~service_tier ~approval_policy ~ption ~granular_approval_config ~approvals_reviewer ~guardian_v2_enabled ~multi_agent_version ~sandbox_network_access ~windows_mxc_opt_out ~collaboration_mode ~personality ~workspace_kind ~num_input_images ~image_preparations ~is_first_turn ~status ~explicit_client_interrupt_requested_at_ms ~turn_error () = Codex_json.Obj [("critical_path", critical_path); ("thread_id", thread_id); ("session_id", session_id); ("turn_id", turn_id); ("active_plugin_ids_at_turn_start", active_plugin_ids_at_turn_start); ("voice_session_id", voice_session_id); ("root_turn_id", root_turn_id); ("turn_trigger", turn_trigger); ("codex_turn_source", codex_turn_source); ("submission_type", submission_type); ("app_server_client", app_server_client); ("runtime", runtime); ("ephemeral", ephemeral); ("thread_source", thread_source); ("initialization_mode", initialization_mode); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id); ("model", model); ("model_provider", model_provider); ("sandbox_policy", sandbox_policy); ("reasoning_effort", reasoning_effort); ("reasoning_summary", reasoning_summary); ("service_tier", service_tier); ("approval_policy", approval_policy); ("ption", ption); ("granular_approval_config", granular_approval_config); ("approvals_reviewer", approvals_reviewer); ("guardian_v2_enabled", guardian_v2_enabled); ("multi_agent_version", multi_agent_version); ("sandbox_network_access", sandbox_network_access); ("windows_mxc_opt_out", windows_mxc_opt_out); ("collaboration_mode", collaboration_mode); ("personality", personality); ("workspace_kind", workspace_kind); ("num_input_images", num_input_images); ("image_preparations", image_preparations); ("is_first_turn", is_first_turn); ("status", status); ("explicit_client_interrupt_requested_at_ms", explicit_client_interrupt_requested_at_ms); ("turn_error", turn_error)]

(* analytics/src/events.rs: struct CodexTurnSteerEventParams *)
type codex_turn_steer_event_params = {
  codex_turn_steer_event_params_thread_id : Codex_json.t;
  codex_turn_steer_event_params_session_id : Codex_json.t;
  codex_turn_steer_event_params_expected_turn_id : Codex_json.t;
  codex_turn_steer_event_params_accepted_turn_id : Codex_json.t;
  codex_turn_steer_event_params_app_server_client : Codex_json.t;
  codex_turn_steer_event_params_runtime : Codex_json.t;
  codex_turn_steer_event_params_thread_source : Codex_json.t;
  codex_turn_steer_event_params_subagent_source : Codex_json.t;
  codex_turn_steer_event_params_parent_thread_id : Codex_json.t;
  codex_turn_steer_event_params_num_input_images : Codex_json.t;
  codex_turn_steer_event_params_result : Codex_json.t;
  codex_turn_steer_event_params_rejection_reason : Codex_json.t;
  codex_turn_steer_event_params_created_at : Codex_json.t;
}
let codex_turn_steer_event_params_make ~thread_id ~session_id ~expected_turn_id ~accepted_turn_id ~app_server_client ~runtime ~thread_source ~subagent_source ~parent_thread_id ~num_input_images ~result ~rejection_reason ~created_at () = Codex_json.Obj [("thread_id", thread_id); ("session_id", session_id); ("expected_turn_id", expected_turn_id); ("accepted_turn_id", accepted_turn_id); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id); ("num_input_images", num_input_images); ("result", result); ("rejection_reason", rejection_reason); ("created_at", created_at)]

(* analytics/src/events.rs: struct CodexWebSearchEventParams *)
type codex_web_search_event_params = {
  codex_web_search_event_params_base : Codex_json.t;
  codex_web_search_event_params_web_search_action : Codex_json.t;
  codex_web_search_event_params_query_present : Codex_json.t;
  codex_web_search_event_params_query_count : Codex_json.t;
}
let codex_web_search_event_params_make ~base ~web_search_action ~query_present ~query_count () = Codex_json.Obj [("base", base); ("web_search_action", web_search_action); ("query_present", query_present); ("query_count", query_count)]

(* analytics/src/events.rs: struct GuardianAdditionalPermissions *)
type guardian_additional_permissions = {
  guardian_additional_permissions_network : Codex_json.t;
}
let guardian_additional_permissions_make ~network () = Codex_json.Obj [("network", network)]

(* analytics/src/events.rs: enum GuardianApprovalRequestSource *)
type guardian_approval_request_source =
  | Guardian_approval_request_source_MainTurn of Codex_json.t
  | Guardian_approval_request_source_DelegatedSubagent of Codex_json.t
let guardian_approval_request_source_variants = ["MainTurn"; "DelegatedSubagent"]

(* analytics/src/events.rs: enum GuardianReviewDecision *)
type guardian_review_decision =
  | Guardian_review_decision_Approved of Codex_json.t
  | Guardian_review_decision_Denied of Codex_json.t
  | Guardian_review_decision_Aborted of Codex_json.t
let guardian_review_decision_variants = ["Approved"; "Denied"; "Aborted"]

(* analytics/src/events.rs: struct GuardianReviewEventPayload *)
type guardian_review_event_payload = {
  guardian_review_event_payload_session_id : Codex_json.t;
  guardian_review_event_payload_app_server_client : Codex_json.t;
  guardian_review_event_payload_runtime : Codex_json.t;
  guardian_review_event_payload_guardian_review : Codex_json.t;
}
let guardian_review_event_payload_make ~session_id ~app_server_client ~runtime ~guardian_review () = Codex_json.Obj [("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("guardian_review", guardian_review)]

(* analytics/src/events.rs: enum GuardianReviewFailureReason *)
type guardian_review_failure_reason =
  | Guardian_review_failure_reason_StaleAuthorization of Codex_json.t
  | Guardian_review_failure_reason_Timeout of Codex_json.t
  | Guardian_review_failure_reason_Cancelled of Codex_json.t
  | Guardian_review_failure_reason_PromptBuildError of Codex_json.t
  | Guardian_review_failure_reason_SessionError of Codex_json.t
  | Guardian_review_failure_reason_ParseError of Codex_json.t
let guardian_review_failure_reason_variants = ["StaleAuthorization"; "Timeout"; "Cancelled"; "PromptBuildError"; "SessionError"; "ParseError"]

(* analytics/src/events.rs: enum GuardianReviewSessionKind *)
type guardian_review_session_kind =
  | Guardian_review_session_kind_TrunkNew of Codex_json.t
  | Guardian_review_session_kind_TrunkReused of Codex_json.t
  | Guardian_review_session_kind_EphemeralForked of Codex_json.t
let guardian_review_session_kind_variants = ["TrunkNew"; "TrunkReused"; "EphemeralForked"]

(* analytics/src/events.rs: enum GuardianReviewTerminalStatus *)
type guardian_review_terminal_status =
  | Guardian_review_terminal_status_Approved of Codex_json.t
  | Guardian_review_terminal_status_Denied of Codex_json.t
  | Guardian_review_terminal_status_Aborted of Codex_json.t
  | Guardian_review_terminal_status_TimedOut of Codex_json.t
  | Guardian_review_terminal_status_FailedClosed of Codex_json.t
let guardian_review_terminal_status_variants = ["Approved"; "Denied"; "Aborted"; "TimedOut"; "FailedClosed"]

(* analytics/src/events.rs: enum GuardianReviewedAction *)
type guardian_reviewed_action =
  | Guardian_reviewed_action_NativeToolCall of Codex_json.t
  | Guardian_reviewed_action_Shell of Codex_json.t
  | Guardian_reviewed_action_UnifiedExec of Codex_json.t
  | Guardian_reviewed_action_WriteStdin of Codex_json.t
  | Guardian_reviewed_action_Execve of Codex_json.t
  | Guardian_reviewed_action_ApplyPatch of Codex_json.t
  | Guardian_reviewed_action_NetworkAccess of Codex_json.t
  | Guardian_reviewed_action_McpToolCall of Codex_json.t
  | Guardian_reviewed_action_RequestPermissions of Codex_json.t
let guardian_reviewed_action_variants = ["NativeToolCall"; "Shell"; "UnifiedExec"; "WriteStdin"; "Execve"; "ApplyPatch"; "NetworkAccess"; "McpToolCall"; "RequestPermissions"]

(* analytics/src/events.rs: enum ReviewResolution *)
type review_resolution =
  | Review_resolution_None of Codex_json.t
  | Review_resolution_SessionApproval of Codex_json.t
  | Review_resolution_ExecPolicyAmendment of Codex_json.t
  | Review_resolution_NetworkPolicyAmendment of Codex_json.t
let review_resolution_variants = ["None"; "SessionApproval"; "ExecPolicyAmendment"; "NetworkPolicyAmendment"]

(* analytics/src/events.rs: enum ReviewStatus *)
type review_status =
  | Review_status_Approved of Codex_json.t
  | Review_status_Denied of Codex_json.t
  | Review_status_Aborted of Codex_json.t
  | Review_status_TimedOut of Codex_json.t
let review_status_variants = ["Approved"; "Denied"; "Aborted"; "TimedOut"]

(* analytics/src/events.rs: enum ReviewSubjectKind *)
type review_subject_kind =
  | Review_subject_kind_CommandExecution of Codex_json.t
  | Review_subject_kind_WriteStdin of Codex_json.t
  | Review_subject_kind_FileChange of Codex_json.t
  | Review_subject_kind_McpToolCall of Codex_json.t
  | Review_subject_kind_Permissions of Codex_json.t
  | Review_subject_kind_NetworkAccess of Codex_json.t
let review_subject_kind_variants = ["CommandExecution"; "WriteStdin"; "FileChange"; "McpToolCall"; "Permissions"; "NetworkAccess"]

(* analytics/src/events.rs: enum ReviewTrigger *)
type review_trigger =
  | Review_trigger_Initial of Codex_json.t
  | Review_trigger_SandboxDenial of Codex_json.t
  | Review_trigger_NetworkPolicyDenial of Codex_json.t
  | Review_trigger_ExecveIntercept of Codex_json.t
let review_trigger_variants = ["Initial"; "SandboxDenial"; "NetworkPolicyDenial"; "ExecveIntercept"]

(* analytics/src/events.rs: struct SkillInvocationEventParams *)
type skill_invocation_event_params = {
  skill_invocation_event_params_ption : Codex_json.t;
  skill_invocation_event_params_turn_trigger : Codex_json.t;
  skill_invocation_event_params_product_client_id : Codex_json.t;
  skill_invocation_event_params_skill_scope : Codex_json.t;
  skill_invocation_event_params_plugin_id : Codex_json.t;
  skill_invocation_event_params_remote_plugin_id : Codex_json.t;
  skill_invocation_event_params_thread_id : Codex_json.t;
  skill_invocation_event_params_turn_id : Codex_json.t;
  skill_invocation_event_params_voice_session_id : Codex_json.t;
  skill_invocation_event_params_invoke_type : Codex_json.t;
  skill_invocation_event_params_model_slug : Codex_json.t;
}
let skill_invocation_event_params_make ~ption ~turn_trigger ~product_client_id ~skill_scope ~plugin_id ~remote_plugin_id ~thread_id ~turn_id ~voice_session_id ~invoke_type ~model_slug () = Codex_json.Obj [("ption", ption); ("turn_trigger", turn_trigger); ("product_client_id", product_client_id); ("skill_scope", skill_scope); ("plugin_id", plugin_id); ("remote_plugin_id", remote_plugin_id); ("thread_id", thread_id); ("turn_id", turn_id); ("voice_session_id", voice_session_id); ("invoke_type", invoke_type); ("model_slug", model_slug)]

(* analytics/src/events.rs: enum ThreadArchiveAction *)
type thread_archive_action =
  | Thread_archive_action_Archived of Codex_json.t
  | Thread_archive_action_Unarchived of Codex_json.t
let thread_archive_action_variants = ["Archived"; "Unarchived"]

(* analytics/src/events.rs: struct ThreadArchiveEvent *)
type thread_archive_event = {
  thread_archive_event_event_type : Codex_json.t;
  thread_archive_event_event_params : Codex_json.t;
}
let thread_archive_event_make ~event_type ~event_params () = Codex_json.Obj [("event_type", event_type); ("event_params", event_params)]

(* analytics/src/events.rs: struct ThreadArchiveEventParams *)
type thread_archive_event_params = {
  thread_archive_event_params_thread_id : Codex_json.t;
  thread_archive_event_params_action : Codex_json.t;
  thread_archive_event_params_occurred_at_ms : Codex_json.t;
  thread_archive_event_params_ption : Codex_json.t;
  thread_archive_event_params_app_server_client : Codex_json.t;
  thread_archive_event_params_runtime : Codex_json.t;
  thread_archive_event_params_thread_source : Codex_json.t;
  thread_archive_event_params_parent_thread_id : Codex_json.t;
}
let thread_archive_event_params_make ~thread_id ~action ~occurred_at_ms ~ption ~app_server_client ~runtime ~thread_source ~parent_thread_id () = Codex_json.Obj [("thread_id", thread_id); ("action", action); ("occurred_at_ms", occurred_at_ms); ("ption", ption); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("parent_thread_id", parent_thread_id)]

(* analytics/src/events.rs: struct ThreadInitializedEvent *)
type thread_initialized_event = {
  thread_initialized_event_event_type : Codex_json.t;
  thread_initialized_event_event_params : Codex_json.t;
}
let thread_initialized_event_make ~event_type ~event_params () = Codex_json.Obj [("event_type", event_type); ("event_params", event_params)]

(* analytics/src/events.rs: struct ThreadInitializedEventParams *)
type thread_initialized_event_params = {
  thread_initialized_event_params_thread_id : Codex_json.t;
  thread_initialized_event_params_session_id : Codex_json.t;
  thread_initialized_event_params_app_server_client : Codex_json.t;
  thread_initialized_event_params_runtime : Codex_json.t;
  thread_initialized_event_params_model : Codex_json.t;
  thread_initialized_event_params_ephemeral : Codex_json.t;
  thread_initialized_event_params_is_worktree : Codex_json.t;
  thread_initialized_event_params_thread_source : Codex_json.t;
  thread_initialized_event_params_initialization_mode : Codex_json.t;
  thread_initialized_event_params_subagent_source : Codex_json.t;
  thread_initialized_event_params_parent_thread_id : Codex_json.t;
  thread_initialized_event_params_forked_from_thread_id : Codex_json.t;
  thread_initialized_event_params_created_at : Codex_json.t;
}
let thread_initialized_event_params_make ~thread_id ~session_id ~app_server_client ~runtime ~model ~ephemeral ~is_worktree ~thread_source ~initialization_mode ~subagent_source ~parent_thread_id ~forked_from_thread_id ~created_at () = Codex_json.Obj [("thread_id", thread_id); ("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("model", model); ("ephemeral", ephemeral); ("is_worktree", is_worktree); ("thread_source", thread_source); ("initialization_mode", initialization_mode); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id); ("forked_from_thread_id", forked_from_thread_id); ("created_at", created_at)]

(* analytics/src/events.rs: enum ToolItemFailureKind *)
type tool_item_failure_kind =
  | Tool_item_failure_kind_ToolError of Codex_json.t
  | Tool_item_failure_kind_ApprovalDenied of Codex_json.t
  | Tool_item_failure_kind_ApprovalAborted of Codex_json.t
  | Tool_item_failure_kind_SandboxDenied of Codex_json.t
  | Tool_item_failure_kind_PolicyForbidden of Codex_json.t
let tool_item_failure_kind_variants = ["ToolError"; "ApprovalDenied"; "ApprovalAborted"; "SandboxDenied"; "PolicyForbidden"]

(* analytics/src/events.rs: enum ToolItemTerminalStatus *)
type tool_item_terminal_status =
  | Tool_item_terminal_status_Completed of Codex_json.t
  | Tool_item_terminal_status_Failed of Codex_json.t
  | Tool_item_terminal_status_Rejected of Codex_json.t
  | Tool_item_terminal_status_Interrupted of Codex_json.t
let tool_item_terminal_status_variants = ["Completed"; "Failed"; "Rejected"; "Interrupted"]

(* analytics/src/events.rs: enum TrackEventRequest *)
type track_event_request =
  | Track_event_request_SkillInvocation of Codex_json.t
  | Track_event_request_ThreadInitialized of Codex_json.t
  | Track_event_request_ThreadArchive of Codex_json.t
  | Track_event_request_GuardianReview of Codex_json.t
  | Track_event_request_GuardianV2 of Codex_json.t
  | Track_event_request_AppMentioned of Codex_json.t
  | Track_event_request_AppUsed of Codex_json.t
  | Track_event_request_HookRun of Codex_json.t
  | Track_event_request_Compaction of Codex_json.t
  | Track_event_request_Goal of Codex_json.t
  | Track_event_request_ModelFallback of Codex_json.t
  | Track_event_request_ThreadHintStatus of Codex_json.t
  | Track_event_request_McpRuntimeRefresh of Codex_json.t
  | Track_event_request_TurnEvent of Codex_json.t
  | Track_event_request_TurnSteer of Codex_json.t
  | Track_event_request_ArtifactOperation of Codex_json.t
  | Track_event_request_CommandExecution of Codex_json.t
  | Track_event_request_PluginMeasurement of Codex_json.t
  | Track_event_request_FileChange of Codex_json.t
  | Track_event_request_CuaToolCallStarted of Codex_json.t
  | Track_event_request_McpToolCall of Codex_json.t
  | Track_event_request_DynamicToolCall of Codex_json.t
  | Track_event_request_ControlToolCall of Codex_json.t
  | Track_event_request_CollabAgentToolCall of Codex_json.t
  | Track_event_request_WebSearch of Codex_json.t
  | Track_event_request_ImageGeneration of Codex_json.t
  | Track_event_request_AcceptedLineFingerprints of Codex_json.t
  | Track_event_request_ReviewEvent of Codex_json.t
  | Track_event_request_PluginUsed of Codex_json.t
  | Track_event_request_PluginInstallRequested of Codex_json.t
  | Track_event_request_PluginInstalled of Codex_json.t
  | Track_event_request_PluginUninstalled of Codex_json.t
  | Track_event_request_PluginEnabled of Codex_json.t
  | Track_event_request_PluginDisabled of Codex_json.t
  | Track_event_request_PluginInstallFailed of Codex_json.t
  | Track_event_request_ExternalAgentConfigImportCompleted of Codex_json.t
  | Track_event_request_ExternalAgentConfigImportFailure of Codex_json.t
let track_event_request_variants = ["SkillInvocation"; "ThreadInitialized"; "ThreadArchive"; "GuardianReview"; "GuardianV2"; "AppMentioned"; "AppUsed"; "HookRun"; "Compaction"; "Goal"; "ModelFallback"; "ThreadHintStatus"; "McpRuntimeRefresh"; "TurnEvent"; "TurnSteer"; "ArtifactOperation"; "CommandExecution"; "PluginMeasurement"; "FileChange"; "CuaToolCallStarted"; "McpToolCall"; "DynamicToolCall"; "ControlToolCall"; "CollabAgentToolCall"; "WebSearch"; "ImageGeneration"; "AcceptedLineFingerprints"; "ReviewEvent"; "PluginUsed"; "PluginInstallRequested"; "PluginInstalled"; "PluginUninstalled"; "PluginEnabled"; "PluginDisabled"; "PluginInstallFailed"; "ExternalAgentConfigImportCompleted"; "ExternalAgentConfigImportFailure"]

(* analytics/src/events.rs: struct TrackEventsRequest *)
type track_events_request = {
  track_events_request_events : Codex_json.t;
}
let track_events_request_make ~events () = Codex_json.Obj [("events", events)]

(* analytics/src/events.rs: enum WebSearchActionKind *)
type web_search_action_kind =
  | Web_search_action_kind_Search of Codex_json.t
  | Web_search_action_kind_OpenPage of Codex_json.t
  | Web_search_action_kind_FindInPage of Codex_json.t
  | Web_search_action_kind_Other of Codex_json.t
let web_search_action_kind_variants = ["Search"; "OpenPage"; "FindInPage"; "Other"]

(* analytics/src/facts.rs: enum AnalyticsFact *)
type analytics_fact =
  | Analytics_fact_Initialize of Codex_json.t
  | Analytics_fact_ClientRequest of Codex_json.t
  | Analytics_fact_ExplicitClientInterruptRequest of Codex_json.t
  | Analytics_fact_ClientResponse of Codex_json.t
  | Analytics_fact_ErrorResponse of Codex_json.t
  | Analytics_fact_ServerRequest of Codex_json.t
  | Analytics_fact_ServerResponse of Codex_json.t
  | Analytics_fact_EffectivePermissionsApprovalResponse of Codex_json.t
  | Analytics_fact_ServerRequestAborted of Codex_json.t
  | Analytics_fact_RealtimeHandoffRequested of Codex_json.t
  | Analytics_fact_RealtimeSessionStarted of Codex_json.t
  | Analytics_fact_RealtimeSessionUpdated of Codex_json.t
  | Analytics_fact_RealtimeSessionClosed of Codex_json.t
  | Analytics_fact_Notification of Codex_json.t
  | Analytics_fact_Custom of Codex_json.t
let analytics_fact_variants = ["Initialize"; "ClientRequest"; "ExplicitClientInterruptRequest"; "ClientResponse"; "ErrorResponse"; "ServerRequest"; "ServerResponse"; "EffectivePermissionsApprovalResponse"; "ServerRequestAborted"; "RealtimeHandoffRequested"; "RealtimeSessionStarted"; "RealtimeSessionUpdated"; "RealtimeSessionClosed"; "Notification"; "Custom"]

(* analytics/src/facts.rs: struct ArtifactOperation *)
type artifact_operation = {
  artifact_operation_item_id : Codex_json.t;
  artifact_operation_lifecycle : Codex_json.t;
  artifact_operation_occurred_at_ms : Codex_json.t;
  artifact_operation_plugin_id : Codex_json.t;
  artifact_operation_script_path : Codex_json.t;
  artifact_operation_skill : Codex_json.t;
  artifact_operation_artifact_type : Codex_json.t;
  artifact_operation_operation_kind : Codex_json.t;
  artifact_operation_expected_output_count : Codex_json.t;
  artifact_operation_output_format : Codex_json.t;
  artifact_operation_execution_backend : Codex_json.t;
}
let artifact_operation_make ~item_id ~lifecycle ~occurred_at_ms ~plugin_id ~script_path ~skill ~artifact_type ~operation_kind ~expected_output_count ~output_format ~execution_backend () = Codex_json.Obj [("item_id", item_id); ("lifecycle", lifecycle); ("occurred_at_ms", occurred_at_ms); ("plugin_id", plugin_id); ("script_path", script_path); ("skill", skill); ("artifact_type", artifact_type); ("operation_kind", operation_kind); ("expected_output_count", expected_output_count); ("output_format", output_format); ("execution_backend", execution_backend)]

(* analytics/src/facts.rs: enum ArtifactOperationLifecycle *)
type artifact_operation_lifecycle =
  | Artifact_operation_lifecycle_Started of Codex_json.t
let artifact_operation_lifecycle_variants = ["Started"]

(* analytics/src/facts.rs: enum CodeModeToolCallFact *)
type code_mode_tool_call_fact =
  | Code_mode_tool_call_fact_CellStarted of Codex_json.t
  | Code_mode_tool_call_fact_ChildStarted of Codex_json.t
  | Code_mode_tool_call_fact_CellClosed of Codex_json.t
  | Code_mode_tool_call_fact_SamplingResponseCompleted of Codex_json.t
  | Code_mode_tool_call_fact_Completed of Codex_json.t
let code_mode_tool_call_fact_variants = ["CellStarted"; "ChildStarted"; "CellClosed"; "SamplingResponseCompleted"; "Completed"]

(* analytics/src/facts.rs: enum CompactionStatus *)
type compaction_status =
  | Compaction_status_Completed of Codex_json.t
  | Compaction_status_Failed of Codex_json.t
  | Compaction_status_Interrupted of Codex_json.t
let compaction_status_variants = ["Completed"; "Failed"; "Interrupted"]

(* analytics/src/facts.rs: enum CustomAnalyticsFact *)
type custom_analytics_fact =
  | Custom_analytics_fact_ArtifactOperation of Codex_json.t
  | Custom_analytics_fact_CodeModeToolCall of Codex_json.t
  | Custom_analytics_fact_ControlToolCall of Codex_json.t
  | Custom_analytics_fact_SubAgentThreadStarted of Codex_json.t
  | Custom_analytics_fact_Compaction of Codex_json.t
  | Custom_analytics_fact_Goal of Codex_json.t
  | Custom_analytics_fact_ModelFallback of Codex_json.t
  | Custom_analytics_fact_ThreadHintStatus of Codex_json.t
  | Custom_analytics_fact_McpRuntimeRefresh of Codex_json.t
  | Custom_analytics_fact_GuardianReview of Codex_json.t
  | Custom_analytics_fact_GuardianV2 of Codex_json.t
  | Custom_analytics_fact_TurnResolvedConfig of Codex_json.t
  | Custom_analytics_fact_TurnTokenUsage of Codex_json.t
  | Custom_analytics_fact_TurnProfile of Codex_json.t
  | Custom_analytics_fact_TurnCodexError of Codex_json.t
  | Custom_analytics_fact_AcceptedUserInput of Codex_json.t
  | Custom_analytics_fact_ImagePreparation of Codex_json.t
  | Custom_analytics_fact_SkillInvoked of Codex_json.t
  | Custom_analytics_fact_AppMentioned of Codex_json.t
  | Custom_analytics_fact_AppUsed of Codex_json.t
  | Custom_analytics_fact_McpToolCallElicitation of Codex_json.t
  | Custom_analytics_fact_HookRun of Codex_json.t
  | Custom_analytics_fact_PluginUsed of Codex_json.t
  | Custom_analytics_fact_PluginInstallRequested of Codex_json.t
  | Custom_analytics_fact_PluginStateChanged of Codex_json.t
  | Custom_analytics_fact_PluginInstallFailed of Codex_json.t
  | Custom_analytics_fact_PluginMeasurements of Codex_json.t
  | Custom_analytics_fact_ExternalAgentConfigImportCompleted of Codex_json.t
  | Custom_analytics_fact_ExternalAgentConfigImportFailure of Codex_json.t
let custom_analytics_fact_variants = ["ArtifactOperation"; "CodeModeToolCall"; "ControlToolCall"; "SubAgentThreadStarted"; "Compaction"; "Goal"; "ModelFallback"; "ThreadHintStatus"; "McpRuntimeRefresh"; "GuardianReview"; "GuardianV2"; "TurnResolvedConfig"; "TurnTokenUsage"; "TurnProfile"; "TurnCodexError"; "AcceptedUserInput"; "ImagePreparation"; "SkillInvoked"; "AppMentioned"; "AppUsed"; "McpToolCallElicitation"; "HookRun"; "PluginUsed"; "PluginInstallRequested"; "PluginStateChanged"; "PluginInstallFailed"; "PluginMeasurements"; "ExternalAgentConfigImportCompleted"; "ExternalAgentConfigImportFailure"]

(* analytics/src/facts.rs: enum GoalEventKind *)
type goal_event_kind =
  | Goal_event_kind_Created of Codex_json.t
  | Goal_event_kind_UsageAccounted of Codex_json.t
  | Goal_event_kind_StatusChanged of Codex_json.t
  | Goal_event_kind_Cleared of Codex_json.t
let goal_event_kind_variants = ["Created"; "UsageAccounted"; "StatusChanged"; "Cleared"]

(* analytics/src/facts.rs: enum ImageDetailSetting *)
type image_detail_setting =
  | Image_detail_setting_High of Codex_json.t
  | Image_detail_setting_Original of Codex_json.t
let image_detail_setting_variants = ["High"; "Original"]

(* analytics/src/facts.rs: enum InputError *)
type input_error =
  | Input_error_Empty of Codex_json.t
  | Input_error_TooLarge of Codex_json.t
let input_error_variants = ["Empty"; "TooLarge"]

(* analytics/src/facts.rs: enum InvocationType *)
type invocation_type =
  | Invocation_type_Explicit of Codex_json.t
  | Invocation_type_Implicit of Codex_json.t
let invocation_type_variants = ["Explicit"; "Implicit"]

(* analytics/src/facts.rs: struct McpToolCallElicitation *)
type mcp_tool_call_elicitation = {
  mcp_tool_call_elicitation_thread_id : Codex_json.t;
  mcp_tool_call_elicitation_turn_id : Codex_json.t;
  mcp_tool_call_elicitation_item_id : Codex_json.t;
  mcp_tool_call_elicitation_elicitation_type : Codex_json.t;
}
let mcp_tool_call_elicitation_make ~thread_id ~turn_id ~item_id ~elicitation_type () = Codex_json.Obj [("thread_id", thread_id); ("turn_id", turn_id); ("item_id", item_id); ("elicitation_type", elicitation_type)]

(* analytics/src/facts.rs: enum PluginInstallRequestSource *)
type plugin_install_request_source =
  | Plugin_install_request_source_EndpointRecommendation of Codex_json.t
  | Plugin_install_request_source_LegacyDiscovery of Codex_json.t
let plugin_install_request_source_variants = ["EndpointRecommendation"; "LegacyDiscovery"]

(* analytics/src/facts.rs: struct PluginInstallRequested *)
type plugin_install_requested = {
  plugin_install_requested_suggestion_id : Codex_json.t;
  plugin_install_requested_plugins : Codex_json.t;
  plugin_install_requested_source : Codex_json.t;
}
let plugin_install_requested_make ~suggestion_id ~plugins ~source () = Codex_json.Obj [("suggestion_id", suggestion_id); ("plugins", plugins); ("source", source)]

(* analytics/src/facts.rs: enum PluginInstallSource *)
type plugin_install_source =
  | Plugin_install_source_Manual of Codex_json.t
  | Plugin_install_source_ExternalAgentMigration of Codex_json.t
let plugin_install_source_variants = ["Manual"; "ExternalAgentMigration"]

(* analytics/src/facts.rs: enum PluginState *)
type plugin_state =
  | Plugin_state_Installed of Codex_json.t
  | Plugin_state_Uninstalled of Codex_json.t
  | Plugin_state_Enabled of Codex_json.t
  | Plugin_state_Disabled of Codex_json.t
let plugin_state_variants = ["Installed"; "Uninstalled"; "Enabled"; "Disabled"]

(* analytics/src/facts.rs: enum ThreadInitializationMode *)
type thread_initialization_mode =
  | Thread_initialization_mode_New of Codex_json.t
  | Thread_initialization_mode_Forked of Codex_json.t
  | Thread_initialization_mode_Resumed of Codex_json.t
let thread_initialization_mode_variants = ["New"; "Forked"; "Resumed"]

(* analytics/src/facts.rs: enum TurnStatus *)
type turn_status =
  | Turn_status_Completed of Codex_json.t
  | Turn_status_Failed of Codex_json.t
  | Turn_status_Interrupted of Codex_json.t
let turn_status_variants = ["Completed"; "Failed"; "Interrupted"]

(* analytics/src/facts.rs: enum TurnSteerRejectionReason *)
type turn_steer_rejection_reason =
  | Turn_steer_rejection_reason_NoActiveTurn of Codex_json.t
  | Turn_steer_rejection_reason_ExpectedTurnMismatch of Codex_json.t
  | Turn_steer_rejection_reason_NonSteerableReview of Codex_json.t
  | Turn_steer_rejection_reason_NonSteerableCompact of Codex_json.t
  | Turn_steer_rejection_reason_EmptyInput of Codex_json.t
  | Turn_steer_rejection_reason_InputTooLarge of Codex_json.t
let turn_steer_rejection_reason_variants = ["NoActiveTurn"; "ExpectedTurnMismatch"; "NonSteerableReview"; "NonSteerableCompact"; "EmptyInput"; "InputTooLarge"]

(* analytics/src/facts.rs: enum TurnSteerResult *)
type turn_steer_result =
  | Turn_steer_result_Accepted of Codex_json.t
  | Turn_steer_result_Rejected of Codex_json.t
let turn_steer_result_variants = ["Accepted"; "Rejected"]

(* analytics/src/facts.rs: enum TurnSubmissionType *)
type turn_submission_type =
  | Turn_submission_type_Default of Codex_json.t
  | Turn_submission_type_Queued of Codex_json.t
let turn_submission_type_variants = ["Default"; "Queued"]

(* analytics/src/guardian_v2.rs: struct GuardianV2Event *)
type guardian_v2_event = {
  guardian_v2_event_thread_id : Codex_json.t;
  guardian_v2_event_turn_id : Codex_json.t;
  guardian_v2_event_item_id : Codex_json.t;
  guardian_v2_event_model : Codex_json.t;
  guardian_v2_event_occurred_at_ms : Codex_json.t;
  guardian_v2_event_kind : Codex_json.t;
}
let guardian_v2_event_make ~thread_id ~turn_id ~item_id ~model ~occurred_at_ms ~kind () = Codex_json.Obj [("thread_id", thread_id); ("turn_id", turn_id); ("item_id", item_id); ("model", model); ("occurred_at_ms", occurred_at_ms); ("kind", kind)]

(* analytics/src/guardian_v2.rs: struct GuardianV2EventParams *)
type guardian_v2_event_params = {
  guardian_v2_event_params_session_id : Codex_json.t;
  guardian_v2_event_params_app_server_client : Codex_json.t;
  guardian_v2_event_params_runtime : Codex_json.t;
  guardian_v2_event_params_thread_source : Codex_json.t;
  guardian_v2_event_params_subagent_source : Codex_json.t;
  guardian_v2_event_params_parent_thread_id : Codex_json.t;
  guardian_v2_event_params_guardian_v2 : Codex_json.t;
}
let guardian_v2_event_params_make ~session_id ~app_server_client ~runtime ~thread_source ~subagent_source ~parent_thread_id ~guardian_v2 () = Codex_json.Obj [("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id); ("guardian_v2", guardian_v2)]

(* analytics/src/mcp_runtime_refresh.rs: struct McpRuntimeRefreshEvent *)
type mcp_runtime_refresh_event = {
  mcp_runtime_refresh_event_thread_id : Codex_json.t;
  mcp_runtime_refresh_event_reasons : Codex_json.t;
  mcp_runtime_refresh_event_occurred_at_ms : Codex_json.t;
}
let mcp_runtime_refresh_event_make ~thread_id ~reasons ~occurred_at_ms () = Codex_json.Obj [("thread_id", thread_id); ("reasons", reasons); ("occurred_at_ms", occurred_at_ms)]

(* analytics/src/mcp_runtime_refresh.rs: struct McpRuntimeRefreshEventParams *)
type mcp_runtime_refresh_event_params = {
  mcp_runtime_refresh_event_params_thread_id : Codex_json.t;
  mcp_runtime_refresh_event_params_session_id : Codex_json.t;
  mcp_runtime_refresh_event_params_app_server_client : Codex_json.t;
  mcp_runtime_refresh_event_params_runtime : Codex_json.t;
  mcp_runtime_refresh_event_params_reasons : Codex_json.t;
  mcp_runtime_refresh_event_params_occurred_at_ms : Codex_json.t;
  mcp_runtime_refresh_event_params_thread_source : Codex_json.t;
  mcp_runtime_refresh_event_params_subagent_source : Codex_json.t;
  mcp_runtime_refresh_event_params_parent_thread_id : Codex_json.t;
}
let mcp_runtime_refresh_event_params_make ~thread_id ~session_id ~app_server_client ~runtime ~reasons ~occurred_at_ms ~thread_source ~subagent_source ~parent_thread_id () = Codex_json.Obj [("thread_id", thread_id); ("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("reasons", reasons); ("occurred_at_ms", occurred_at_ms); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id)]

(* analytics/src/model_fallback.rs: struct ModelFallbackEventParams *)
type model_fallback_event_params = {
  model_fallback_event_params_schema_version : Codex_json.t;
  model_fallback_event_params_occurred_at_ms : Codex_json.t;
  model_fallback_event_params_session_id : Codex_json.t;
  model_fallback_event_params_app_server_client : Codex_json.t;
  model_fallback_event_params_runtime : Codex_json.t;
  model_fallback_event_params_event : Codex_json.t;
}
let model_fallback_event_params_make ~schema_version ~occurred_at_ms ~session_id ~app_server_client ~runtime ~event () = Codex_json.Obj [("schema_version", schema_version); ("occurred_at_ms", occurred_at_ms); ("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("event", event)]

(* analytics/src/model_fallback.rs: enum ModelFallbackMode *)
type model_fallback_mode =
  | Model_fallback_mode_Offer of Codex_json.t
  | Model_fallback_mode_Auto of Codex_json.t
let model_fallback_mode_variants = ["Offer"; "Auto"]

(* analytics/src/model_fallback.rs: enum ModelFallbackOutcome *)
type model_fallback_outcome =
  | Model_fallback_outcome_Answered of Codex_json.t
  | Model_fallback_outcome_CyberRefusal of Codex_json.t
  | Model_fallback_outcome_OtherRefusal of Codex_json.t
  | Model_fallback_outcome_AccessDenied of Codex_json.t
  | Model_fallback_outcome_UsageLimit of Codex_json.t
  | Model_fallback_outcome_Cancelled of Codex_json.t
  | Model_fallback_outcome_Failed of Codex_json.t
  | Model_fallback_outcome_NoAnswer of Codex_json.t
let model_fallback_outcome_variants = ["Answered"; "CyberRefusal"; "OtherRefusal"; "AccessDenied"; "UsageLimit"; "Cancelled"; "Failed"; "NoAnswer"]

(* analytics/src/model_fallback.rs: enum ModelFallbackSkipReason *)
type model_fallback_skip_reason =
  | Model_fallback_skip_reason_GateDisabled of Codex_json.t
  | Model_fallback_skip_reason_UnsupportedHost of Codex_json.t
  | Model_fallback_skip_reason_UnsupportedTurn of Codex_json.t
  | Model_fallback_skip_reason_AccessUnknown of Codex_json.t
  | Model_fallback_skip_reason_DaybreakOff of Codex_json.t
  | Model_fallback_skip_reason_SourceIneligible of Codex_json.t
  | Model_fallback_skip_reason_NoEligibleTarget of Codex_json.t
  | Model_fallback_skip_reason_ModelLocked of Codex_json.t
  | Model_fallback_skip_reason_IncompatibleSettings of Codex_json.t
  | Model_fallback_skip_reason_ContextLimit of Codex_json.t
  | Model_fallback_skip_reason_BudgetExhausted of Codex_json.t
  | Model_fallback_skip_reason_AttemptUnsafe of Codex_json.t
  | Model_fallback_skip_reason_ListenerUnavailable of Codex_json.t
let model_fallback_skip_reason_variants = ["GateDisabled"; "UnsupportedHost"; "UnsupportedTurn"; "AccessUnknown"; "DaybreakOff"; "SourceIneligible"; "NoEligibleTarget"; "ModelLocked"; "IncompatibleSettings"; "ContextLimit"; "BudgetExhausted"; "AttemptUnsafe"; "ListenerUnavailable"]

(* analytics/src/product_attribution.rs: const MAX_THREAD_PRODUCTS *)
let max_thread_products = 4096L

(* analytics/src/product_attribution.rs: struct ThreadProducts *)
type thread_products = {
  thread_products_products : Codex_json.t;
  thread_products_registered_threads : Codex_json.t;
}
let thread_products_make ~products ~registered_threads () = Codex_json.Obj [("products", products); ("registered_threads", registered_threads)]

(* analytics/src/thread_hint.rs: enum ThreadHintStatus *)
type thread_hint_status =
  | Thread_hint_status_Succeeded of Codex_json.t
  | Thread_hint_status_Failed of Codex_json.t
let thread_hint_status_variants = ["Succeeded"; "Failed"]

(* analytics/src/thread_hint.rs: struct ThreadHintStatusEvent *)
type thread_hint_status_event = {
  thread_hint_status_event_thread_id : Codex_json.t;
  thread_hint_status_event_status : Codex_json.t;
  thread_hint_status_event_occurred_at_ms : Codex_json.t;
}
let thread_hint_status_event_make ~thread_id ~status ~occurred_at_ms () = Codex_json.Obj [("thread_id", thread_id); ("status", status); ("occurred_at_ms", occurred_at_ms)]

(* analytics/src/thread_hint.rs: struct ThreadHintStatusEventParams *)
type thread_hint_status_event_params = {
  thread_hint_status_event_params_thread_id : Codex_json.t;
  thread_hint_status_event_params_session_id : Codex_json.t;
  thread_hint_status_event_params_app_server_client : Codex_json.t;
  thread_hint_status_event_params_runtime : Codex_json.t;
  thread_hint_status_event_params_thread_source : Codex_json.t;
  thread_hint_status_event_params_subagent_source : Codex_json.t;
  thread_hint_status_event_params_parent_thread_id : Codex_json.t;
  thread_hint_status_event_params_status : Codex_json.t;
  thread_hint_status_event_params_occurred_at_ms : Codex_json.t;
}
let thread_hint_status_event_params_make ~thread_id ~session_id ~app_server_client ~runtime ~thread_source ~subagent_source ~parent_thread_id ~status ~occurred_at_ms () = Codex_json.Obj [("thread_id", thread_id); ("session_id", session_id); ("app_server_client", app_server_client); ("runtime", runtime); ("thread_source", thread_source); ("subagent_source", subagent_source); ("parent_thread_id", parent_thread_id); ("status", status); ("occurred_at_ms", occurred_at_ms)]

(* analytics/src/turn_critical_path.rs: enum IncompleteReason *)
type incomplete_reason =
  | Incomplete_reason_CodeModeUnsupported of Codex_json.t
  | Incomplete_reason_UnsupportedOperation of Codex_json.t
  | Incomplete_reason_MissingTurnStart of Codex_json.t
  | Incomplete_reason_UnattributedReview of Codex_json.t
  | Incomplete_reason_UnattributedUserWait of Codex_json.t
  | Incomplete_reason_ForcedTeardown of Codex_json.t
  | Incomplete_reason_Unclassified of Codex_json.t
let incomplete_reason_variants = ["CodeModeUnsupported"; "UnsupportedOperation"; "MissingTurnStart"; "UnattributedReview"; "UnattributedUserWait"; "ForcedTeardown"; "Unclassified"]

(* feedback/src/archive.rs: struct BudgetWriter *)
type budget_writer = {
  budget_writer_inner : Codex_json.t;
  budget_writer_remaining : Codex_json.t;
  budget_writer_limit_error : Codex_json.t;
}
let budget_writer_make ~inner ~remaining ~limit_error () = Codex_json.Obj [("inner", inner); ("remaining", remaining); ("limit_error", limit_error)]

(* feedback/src/feedback_diagnostics.rs: fn attachment_text *)
let attachment_text  () =
  Codex_provider_surface_semantics.apply ~crate:"feedback" ~file:"feedback/src/feedback_diagnostics.rs" ~name:"attachment_text" ~params:[] ~literals:["Connectivity diagnostics"; "- {}"; "  - {detail}"; "\\n"] ~numbers:[] ~calls:["is_empty"; "to_string"; "new"; "push"; "extend"; "iter"; "map"; "join"]

(* feedback/src/lib.rs: struct CodexFeedback *)
type codex_feedback = {
  codex_feedback_inner : Codex_json.t;
}
let codex_feedback_make ~inner () = Codex_json.Obj [("inner", inner)]

(* feedback/src/lib.rs: struct FeedbackAttachment *)
type feedback_attachment = {
  feedback_attachment_filename : Codex_json.t;
  feedback_attachment_content_type : Codex_json.t;
  feedback_attachment_buffer : Codex_json.t;
}
let feedback_attachment_make ~filename ~content_type ~buffer () = Codex_json.Obj [("filename", filename); ("content_type", content_type); ("buffer", buffer)]

(* feedback/src/lib.rs: struct FeedbackAttachmentPath *)
type feedback_attachment_path = {
  feedback_attachment_path_path : Codex_json.t;
  feedback_attachment_path_attachment_filename_override : Codex_json.t;
}
let feedback_attachment_path_make ~path ~attachment_filename_override () = Codex_json.Obj [("path", path); ("attachment_filename_override", attachment_filename_override)]

(* feedback/src/lib.rs: struct FeedbackSnapshot *)
type feedback_snapshot = {
  feedback_snapshot_bytes : Codex_json.t;
  feedback_snapshot_tags : Codex_json.t;
  feedback_snapshot_feedback_diagnostics : Codex_json.t;
  feedback_snapshot_thread_id : Codex_json.t;
}
let feedback_snapshot_make ~bytes ~tags ~feedback_diagnostics ~thread_id () = Codex_json.Obj [("bytes", bytes); ("tags", tags); ("feedback_diagnostics", feedback_diagnostics); ("thread_id", thread_id)]

(* feedback/src/report_upload.rs: struct FeedbackTransport *)
type feedback_transport = {
  feedback_transport_client_pool : Codex_json.t;
  feedback_transport_dsn : Codex_json.t;
}
let feedback_transport_make ~client_pool ~dsn () = Codex_json.Obj [("client_pool", client_pool); ("dsn", dsn)]

(* feedback/src/upload.rs: const DEFAULT_RATE_LIMIT *)
let default_rate_limit = "feedback/DEFAULT_RATE_LIMIT"

(* otel/src/additional_context.rs: fn additional_context_key *)
let additional_context_key ~event:event () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/additional_context.rs" ~name:"additional_context_key" ~params:[("event", event)] ~literals:["listed"; "unlisted"; "missing_list"; "additional_context"; "world_state"; "codex.additional_context_key"] ~numbers:[] ~calls:["is_some"; "timestamp"; "as_deref"]

(* otel/src/config.rs: struct OtelHeadersHelper *)
type otel_headers_helper = {
  otel_headers_helper_command : Codex_json.t;
  otel_headers_helper_codex_home : Codex_json.t;
  otel_headers_helper_managed : Codex_json.t;
  otel_headers_helper_refresh_interval : Codex_json.t;
  otel_headers_helper_apply_to_logs : Codex_json.t;
  otel_headers_helper_apply_to_traces : Codex_json.t;
  otel_headers_helper_apply_to_metrics : Codex_json.t;
}
let otel_headers_helper_make ~command ~codex_home ~managed ~refresh_interval ~apply_to_logs ~apply_to_traces ~apply_to_metrics () = Codex_json.Obj [("command", command); ("codex_home", codex_home); ("managed", managed); ("refresh_interval", refresh_interval); ("apply_to_logs", apply_to_logs); ("apply_to_traces", apply_to_traces); ("apply_to_metrics", apply_to_metrics)]

(* otel/src/config.rs: const STATSIG_API_KEY *)
let statsig_api_key = "client-MkRuleRQBd6qakfnDYqJVR9JuXcY57Ljly3vi5JVUIO"

(* otel/src/config.rs: const STATSIG_API_KEY_HEADER *)
let statsig_api_key_header = "statsig-api-key"

(* otel/src/config.rs: fn validate_span_attributes *)
let validate_span_attributes ~attributes:attributes () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/config.rs" ~name:"validate_span_attributes" ~params:[("attributes", attributes)] ~literals:["configured span attribute key must not be empty"] ~numbers:[] ~calls:["keys"; "any"; "new"]

(* otel/src/events/session_telemetry.rs: fn log_request *)
let log_request ~attempt:attempt ~f:f () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/events/session_telemetry.rs" ~name:"log_request" ~params:[("attempt", attempt); ("f", f)] ~literals:["unknown"] ~numbers:[] ~calls:["now"; "f"; "elapsed"; "let"; "status"; "as_u16"; "map"; "to_string"; "record_api_request"; "as_deref"]

(* otel/src/lib.rs: enum TelemetryAuthMode *)
type telemetry_auth_mode =
  | Telemetry_auth_mode_ApiKey of Codex_json.t
  | Telemetry_auth_mode_Chatgpt of Codex_json.t
let telemetry_auth_mode_variants = ["ApiKey"; "Chatgpt"]

(* otel/src/lib.rs: enum ToolDecisionSource *)
type tool_decision_source =
  | Tool_decision_source_AutomatedReviewer of Codex_json.t
  | Tool_decision_source_Config of Codex_json.t
  | Tool_decision_source_User of Codex_json.t
let tool_decision_source_variants = ["AutomatedReviewer"; "Config"; "User"]

(* otel/src/metrics/catalog_lookups.rs: fn dispatch_target *)
let dispatch_target ~matches_endpoint:matches_endpoint () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/catalog_lookups.rs" ~name:"dispatch_target" ~params:[("matches_endpoint", matches_endpoint)] ~literals:["configured"; "other"; "unclassified"] ~numbers:[] ~calls:["try_with"; "matches_endpoint"]

(* otel/src/metrics/client.rs: struct MetricsClient *)
type metrics_client = {
  metrics_client_inner : Codex_json.t;
  metrics_client_active : Codex_json.t;
}
let metrics_client_make ~inner ~active () = Codex_json.Obj [("inner", inner); ("active", active)]

(* otel/src/metrics/client.rs: struct MetricsClientInner *)
type metrics_client_inner = {
  metrics_client_inner_catalog_lookups : Codex_json.t;
  metrics_client_inner_network_policy : Codex_json.t;
  metrics_client_inner_meter_provider : Codex_json.t;
  metrics_client_inner_meter : Codex_json.t;
  metrics_client_inner_v2_meter : Codex_json.t;
  metrics_client_inner_counters : Codex_json.t;
  metrics_client_inner_gauges : Codex_json.t;
  metrics_client_inner_histograms : Codex_json.t;
  metrics_client_inner_duration_histograms : Codex_json.t;
  metrics_client_inner_runtime_reader : Codex_json.t;
  metrics_client_inner_statsig_settings : Codex_json.t;
  metrics_client_inner_statsig_disabled_metrics : Codex_json.t;
  metrics_client_inner_default_tags : Codex_json.t;
}
let metrics_client_inner_make ~catalog_lookups ~network_policy ~meter_provider ~meter ~v2_meter ~counters ~gauges ~histograms ~duration_histograms ~runtime_reader ~statsig_settings ~statsig_disabled_metrics ~default_tags () = Codex_json.Obj [("catalog_lookups", catalog_lookups); ("network_policy", network_policy); ("meter_provider", meter_provider); ("meter", meter); ("v2_meter", v2_meter); ("counters", counters); ("gauges", gauges); ("histograms", histograms); ("duration_histograms", duration_histograms); ("runtime_reader", runtime_reader); ("statsig_settings", statsig_settings); ("statsig_disabled_metrics", statsig_disabled_metrics); ("default_tags", default_tags)]

(* otel/src/metrics/client.rs: fn counter_with_analytics_consent *)
let counter_with_analytics_consent ~name:name ~inc:inc ~tags:tags ~analytics_enabled:analytics_enabled () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"counter_with_analytics_consent" ~params:[("name", name); ("inc", inc); ("tags", tags); ("analytics_enabled", analytics_enabled)] ~literals:[] ~numbers:[] ~calls:["active_inner"; "is_some"; "counter"]

(* otel/src/metrics/client.rs: fn counter_with_description *)
let counter_with_description ~name:name ~description:description ~inc:inc ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"counter_with_description" ~params:[("name", name); ("description", description); ("inc", inc); ("tags", tags)] ~literals:[] ~numbers:[] ~calls:["record_if_active"; "counter"]

(* otel/src/metrics/client.rs: fn disable_global_recording *)
let disable_global_recording  () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"disable_global_recording" ~params:[] ~literals:[] ~numbers:[] ~calls:["disable"]

(* otel/src/metrics/client.rs: fn gauge_with_description *)
let gauge_with_description ~name:name ~description:description ~value:value ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"gauge_with_description" ~params:[("name", name); ("description", description); ("value", value); ("tags", tags)] ~literals:[] ~numbers:[] ~calls:["record_if_active"; "gauge"]

(* otel/src/metrics/client.rs: fn new_with_exporters *)
let new_with_exporters ~config:config () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"new_with_exporters" ~params:[("config", config)] ~literals:["OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE"; "macos"] ~numbers:["4"; "1.2"] ~calls:["validate_tags"; "validate_resource_attributes"; "map_err"; "to_string"; "is_some"; "with_capacity"; "push"; "new"; "extend"; "os_resource_attributes"; "merge_resource_attributes"; "builder"]

(* otel/src/metrics/client.rs: fn record_duration_ms_f64 *)
let record_duration_ms_f64 ~name:name ~duration_ms:duration_ms ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"record_duration_ms_f64" ~params:[("name", name); ("duration_ms", duration_ms); ("tags", tags)] ~literals:[] ~numbers:[] ~calls:["record_if_active"; "duration_histogram"]

(* otel/src/metrics/client.rs: fn record_duration_seconds_with_description *)
let record_duration_seconds_with_description ~name:name ~description:description ~duration:duration ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"record_duration_seconds_with_description" ~params:[("name", name); ("description", description); ("duration", duration); ("tags", tags)] ~literals:[] ~numbers:[] ~calls:["record_if_active"; "duration_histogram"; "as_secs_f64"]

(* otel/src/metrics/client.rs: fn register_observable_gauge_with_description *)
let register_observable_gauge_with_description ~name:name ~description:description ~observe:observe () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client.rs" ~name:"register_observable_gauge_with_description" ~params:[("name", name); ("description", description); ("observe", observe)] ~literals:[] ~numbers:[] ~calls:["record_if_active"; "register_observable_gauge"]

(* otel/src/metrics/client/histograms.rs: enum HistogramExporter *)
type histogram_exporter =
  | Histogram_exporter_Original of Codex_json.t
  | Histogram_exporter_V2 of Codex_json.t
let histogram_exporter_variants = ["Original"; "V2"]

(* otel/src/metrics/client/histograms.rs: struct VersionedHistogram *)
type versioned_histogram = {
  versioned_histogram_original : Codex_json.t;
  versioned_histogram_v2 : Codex_json.t;
}
let versioned_histogram_make ~original ~v2 () = Codex_json.Obj [("original", original); ("v2", v2)]

(* otel/src/metrics/client/histograms.rs: fn with_v2_reader *)
let with_v2_reader ~exporter:exporter ~resource:resource ~interval:interval () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/client/histograms.rs" ~name:"with_v2_reader" ~params:[("exporter", exporter); ("resource", resource); ("interval", interval)] ~literals:[] ~numbers:["160"; "20"] ~calls:["new"; "periodic_reader"; "clone"; "builder"; "with_resource"; "with_reader"; "with_view"; "with_aggregation"; "build"; "ok"; "meter"]

(* otel/src/metrics/config.rs: struct MetricsConfig *)
type metrics_config = {
  metrics_config_headers_helper : Codex_json.t;
  metrics_config_http_client_factory : Codex_json.t;
  metrics_config_environment : Codex_json.t;
  metrics_config_service_name : Codex_json.t;
  metrics_config_service_version : Codex_json.t;
  metrics_config_exporter : Codex_json.t;
  metrics_config_export_interval : Codex_json.t;
  metrics_config_runtime_reader : Codex_json.t;
  metrics_config_statsig_settings : Codex_json.t;
  metrics_config_default_tags : Codex_json.t;
  metrics_config_resource_attributes : Codex_json.t;
}
let metrics_config_make ~headers_helper ~http_client_factory ~environment ~service_name ~service_version ~exporter ~export_interval ~runtime_reader ~statsig_settings ~default_tags ~resource_attributes () = Codex_json.Obj [("headers_helper", headers_helper); ("http_client_factory", http_client_factory); ("environment", environment); ("service_name", service_name); ("service_version", service_version); ("exporter", exporter); ("export_interval", export_interval); ("runtime_reader", runtime_reader); ("statsig_settings", statsig_settings); ("default_tags", default_tags); ("resource_attributes", resource_attributes)]

(* otel/src/metrics/config.rs: enum MetricsExporter *)
type metrics_exporter =
  | Metrics_exporter_Otlp of Codex_json.t
  | Metrics_exporter_InMemory of Codex_json.t
let metrics_exporter_variants = ["Otlp"; "InMemory"]

(* otel/src/metrics/config.rs: const STATSIG_DISABLED_METRICS *)
let statsig_disabled_metrics = "otel/STATSIG_DISABLED_METRICS"

(* otel/src/metrics/error.rs: enum MetricsError *)
type metrics_error =
  | Metrics_error_OperationMetadataTooLarge of Codex_json.t
  | Metrics_error_EmptyMetricName of Codex_json.t
  | Metrics_error_InvalidMetricName of Codex_json.t
  | Metrics_error_EmptyTagComponent of Codex_json.t
  | Metrics_error_InvalidTagComponent of Codex_json.t
  | Metrics_error_ExporterDisabled of Codex_json.t
  | Metrics_error_NegativeCounterIncrement of Codex_json.t
  | Metrics_error_ExporterBuild of Codex_json.t
  | Metrics_error_InvalidConfig of Codex_json.t
  | Metrics_error_ProviderShutdown of Codex_json.t
  | Metrics_error_RuntimeSnapshotUnavailable of Codex_json.t
  | Metrics_error_RuntimeSnapshotCollect of Codex_json.t
let metrics_error_variants = ["OperationMetadataTooLarge"; "EmptyMetricName"; "InvalidMetricName"; "EmptyTagComponent"; "InvalidTagComponent"; "ExporterDisabled"; "NegativeCounterIncrement"; "ExporterBuild"; "InvalidConfig"; "ProviderShutdown"; "RuntimeSnapshotUnavailable"; "RuntimeSnapshotCollect"]

(* otel/src/metrics/runtime_metrics.rs: fn from_snapshot *)
let from_snapshot ~snapshot:snapshot () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/runtime_metrics.rs" ~name:"from_snapshot" ~params:[("snapshot", snapshot)] ~literals:[] ~numbers:[] ~calls:["sum_counter"; "sum_histogram_ms"; "sum_histogram_f64"]

(* otel/src/metrics/validation.rs: fn validate_metric_name *)
let validate_metric_name ~name:name () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/validation.rs" ~name:"validate_metric_name" ~params:[("name", name)] ~literals:[] ~numbers:[] ~calls:["is_empty"; "chars"; "all"; "to_string"]

(* otel/src/metrics/validation.rs: fn validate_tag_key *)
let validate_tag_key ~key:key () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/validation.rs" ~name:"validate_tag_key" ~params:[("key", key)] ~literals:["tag key"] ~numbers:[] ~calls:["validate_tag_component"]

(* otel/src/metrics/validation.rs: fn validate_tag_value *)
let validate_tag_value ~value:value () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/validation.rs" ~name:"validate_tag_value" ~params:[("value", value)] ~literals:["tag value"] ~numbers:[] ~calls:["validate_tag_component"; "is_tag_key_char"]

(* otel/src/metrics/validation.rs: fn validate_tags *)
let validate_tags ~tags:tags () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/metrics/validation.rs" ~name:"validate_tags" ~params:[("tags", tags)] ~literals:[] ~numbers:[] ~calls:["for"; "validate_tag_key"; "validate_tag_value"]

(* otel/src/network_policy.rs: struct PolicyExporter *)
type policy_exporter = {
  policy_exporter_exporter : Codex_json.t;
  policy_exporter_unsupported_sdk_policy : Codex_json.t;
}
let policy_exporter_make ~exporter ~unsupported_sdk_policy () = Codex_json.Obj [("exporter", exporter); ("unsupported_sdk_policy", unsupported_sdk_policy)]

(* otel/src/network_policy.rs: struct RuntimeHttpClient *)
type runtime_http_client = {
  runtime_http_client_auth : Codex_json.t;
  runtime_http_client_headers_helper : Codex_json.t;
  runtime_http_client_client : Codex_json.t;
  runtime_http_client_statsig_tls_warning : Codex_json.t;
  runtime_http_client_timeout : Codex_json.t;
  runtime_http_client_runtime : Codex_json.t;
}
let runtime_http_client_make ~auth ~headers_helper ~client ~statsig_tls_warning ~timeout ~runtime () = Codex_json.Obj [("auth", auth); ("headers_helper", headers_helper); ("client", client); ("statsig_tls_warning", statsig_tls_warning); ("timeout", timeout); ("runtime", runtime)]

(* otel/src/otlp.rs: enum HttpExporterTransport *)
type http_exporter_transport =
  | Http_exporter_transport_PreferBlocking of Codex_json.t
  | Http_exporter_transport_Async of Codex_json.t
  | Http_exporter_transport_MacosRustls of Codex_json.t
let http_exporter_transport_variants = ["PreferBlocking"; "Async"; "MacosRustls"]

(* otel/src/provider/exporters.rs: struct AllExporters *)
type all_exporters = Codex_json.t
let all_exporters_make ~value () = value

(* otel/src/provider/exporters.rs: struct BlockingHttpService *)
type blocking_http_service = {
  blocking_http_service_environment : Codex_json.t;
  blocking_http_service_name : Codex_json.t;
  blocking_http_service_version : Codex_json.t;
}
let blocking_http_service_make ~environment ~name ~version () = Codex_json.Obj [("environment", environment); ("name", name); ("version", version)]

(* otel/src/provider/exporters.rs: struct HttpMetrics *)
type http_metrics = Codex_json.t
let http_metrics_make ~value () = value

(* otel/src/provider/exporters.rs: struct HttpTraces *)
type http_traces = Codex_json.t
let http_traces_make ~value () = value

(* otel/src/resource_attributes.rs: fn merge_resource_attributes *)
let merge_resource_attributes ~builtins:builtins ~configured:configured () =
  Codex_provider_surface_semantics.apply ~crate:"otel" ~file:"otel/src/resource_attributes.rs" ~name:"merge_resource_attributes" ~params:[("builtins", builtins); ("configured", configured)] ~literals:["service.name"; "service.version"; "env"; "host.name"] ~numbers:[] ~calls:["them"; "iter"; "filter"; "as_str"; "any"; "map"; "new"; "clone"; "extend"]

(* otel/src/skill_invocation.rs: struct SkillInvocationEvent *)
type skill_invocation_event = {
  skill_invocation_event_turn_id : Codex_json.t;
  skill_invocation_event_skill_name : Codex_json.t;
  skill_invocation_event_scope : Codex_json.t;
  skill_invocation_event_plugin_id : Codex_json.t;
  skill_invocation_event_invocation_type : Codex_json.t;
}
let skill_invocation_event_make ~turn_id ~skill_name ~scope ~plugin_id ~invocation_type () = Codex_json.Obj [("turn_id", turn_id); ("skill_name", skill_name); ("scope", scope); ("plugin_id", plugin_id); ("invocation_type", invocation_type)]

(* otel/src/trace_context.rs: struct SpanLink *)
type span_link = Codex_json.t
let span_link_make ~value () = value

(* statsig/src/evaluations.rs: struct DynamicConfig *)
type dynamic_config = Codex_json.t
let dynamic_config_make ~value () = value

(* statsig/src/evaluations.rs: enum StatsigIdentity *)
type statsig_identity =
  | Statsig_identity_Account of Codex_json.t
  | Statsig_identity_Installation of Codex_json.t
let statsig_identity_variants = ["Account"; "Installation"]

(* statsig/src/evaluations.rs: struct StatsigRuntime *)
type statsig_runtime = {
  statsig_runtime_evaluations : Codex_json.t;
  statsig_runtime_worker : Codex_json.t;
}
let statsig_runtime_make ~evaluations ~worker () = Codex_json.Obj [("evaluations", evaluations); ("worker", worker)]

(* statsig/src/lib.rs: struct StatsigHttpClient *)
type statsig_http_client = {
  statsig_http_client_client : Codex_json.t;
}
let statsig_http_client_make ~client () = Codex_json.Obj [("client", client)]

let codex_provider_census_analytics_registry =
  [
    ("analytics", "analytics/src/event_transport.rs", "fn", "retain_http_events", "retain_http_events");
    ("analytics", "analytics/src/events.rs", "enum", "AppServerRpcTransport", "app_server_rpc_transport");
    ("analytics", "analytics/src/events.rs", "struct", "CodexAcceptedLineFingerprintsEventParams", "codex_accepted_line_fingerprints_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexAppUsedMetadata", "codex_app_used_metadata");
    ("analytics", "analytics/src/events.rs", "struct", "CodexArtifactOperationEventParams", "codex_artifact_operation_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexCollabAgentToolCallEventParams", "codex_collab_agent_tool_call_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexCommandExecutionEventParams", "codex_command_execution_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexControlToolCallEventParams", "codex_control_tool_call_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexCuaToolCallStartedEventParams", "codex_cua_tool_call_started_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexDynamicToolCallEventParams", "codex_dynamic_tool_call_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexFileChangeEventParams", "codex_file_change_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexImageGenerationEventParams", "codex_image_generation_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexMcpToolCallEventParams", "codex_mcp_tool_call_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexOnboardingExternalAgentImportCompleteMetadata", "codex_onboarding_external_agent_import_complete_metadata");
    ("analytics", "analytics/src/events.rs", "struct", "CodexOnboardingExternalAgentImportFailureMetadata", "codex_onboarding_external_agent_import_failure_metadata");
    ("analytics", "analytics/src/events.rs", "struct", "CodexPluginInstallFailedMetadata", "codex_plugin_install_failed_metadata");
    ("analytics", "analytics/src/events.rs", "struct", "CodexPluginMeasurementEventParams", "codex_plugin_measurement_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexReviewEventParams", "codex_review_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexTurnEventParams", "codex_turn_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexTurnSteerEventParams", "codex_turn_steer_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "CodexWebSearchEventParams", "codex_web_search_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "GuardianAdditionalPermissions", "guardian_additional_permissions");
    ("analytics", "analytics/src/events.rs", "enum", "GuardianApprovalRequestSource", "guardian_approval_request_source");
    ("analytics", "analytics/src/events.rs", "enum", "GuardianReviewDecision", "guardian_review_decision");
    ("analytics", "analytics/src/events.rs", "struct", "GuardianReviewEventPayload", "guardian_review_event_payload");
    ("analytics", "analytics/src/events.rs", "enum", "GuardianReviewFailureReason", "guardian_review_failure_reason");
    ("analytics", "analytics/src/events.rs", "enum", "GuardianReviewSessionKind", "guardian_review_session_kind");
    ("analytics", "analytics/src/events.rs", "enum", "GuardianReviewTerminalStatus", "guardian_review_terminal_status");
    ("analytics", "analytics/src/events.rs", "enum", "GuardianReviewedAction", "guardian_reviewed_action");
    ("analytics", "analytics/src/events.rs", "enum", "ReviewResolution", "review_resolution");
    ("analytics", "analytics/src/events.rs", "enum", "ReviewStatus", "review_status");
    ("analytics", "analytics/src/events.rs", "enum", "ReviewSubjectKind", "review_subject_kind");
    ("analytics", "analytics/src/events.rs", "enum", "ReviewTrigger", "review_trigger");
    ("analytics", "analytics/src/events.rs", "struct", "SkillInvocationEventParams", "skill_invocation_event_params");
    ("analytics", "analytics/src/events.rs", "enum", "ThreadArchiveAction", "thread_archive_action");
    ("analytics", "analytics/src/events.rs", "struct", "ThreadArchiveEvent", "thread_archive_event");
    ("analytics", "analytics/src/events.rs", "struct", "ThreadArchiveEventParams", "thread_archive_event_params");
    ("analytics", "analytics/src/events.rs", "struct", "ThreadInitializedEvent", "thread_initialized_event");
    ("analytics", "analytics/src/events.rs", "struct", "ThreadInitializedEventParams", "thread_initialized_event_params");
    ("analytics", "analytics/src/events.rs", "enum", "ToolItemFailureKind", "tool_item_failure_kind");
    ("analytics", "analytics/src/events.rs", "enum", "ToolItemTerminalStatus", "tool_item_terminal_status");
    ("analytics", "analytics/src/events.rs", "enum", "TrackEventRequest", "track_event_request");
    ("analytics", "analytics/src/events.rs", "struct", "TrackEventsRequest", "track_events_request");
    ("analytics", "analytics/src/events.rs", "enum", "WebSearchActionKind", "web_search_action_kind");
    ("analytics", "analytics/src/facts.rs", "enum", "AnalyticsFact", "analytics_fact");
    ("analytics", "analytics/src/facts.rs", "struct", "ArtifactOperation", "artifact_operation");
    ("analytics", "analytics/src/facts.rs", "enum", "ArtifactOperationLifecycle", "artifact_operation_lifecycle");
    ("analytics", "analytics/src/facts.rs", "enum", "CodeModeToolCallFact", "code_mode_tool_call_fact");
    ("analytics", "analytics/src/facts.rs", "enum", "CompactionStatus", "compaction_status");
    ("analytics", "analytics/src/facts.rs", "enum", "CustomAnalyticsFact", "custom_analytics_fact");
    ("analytics", "analytics/src/facts.rs", "enum", "GoalEventKind", "goal_event_kind");
    ("analytics", "analytics/src/facts.rs", "enum", "ImageDetailSetting", "image_detail_setting");
    ("analytics", "analytics/src/facts.rs", "enum", "InputError", "input_error");
    ("analytics", "analytics/src/facts.rs", "enum", "InvocationType", "invocation_type");
    ("analytics", "analytics/src/facts.rs", "struct", "McpToolCallElicitation", "mcp_tool_call_elicitation");
    ("analytics", "analytics/src/facts.rs", "enum", "PluginInstallRequestSource", "plugin_install_request_source");
    ("analytics", "analytics/src/facts.rs", "struct", "PluginInstallRequested", "plugin_install_requested");
    ("analytics", "analytics/src/facts.rs", "enum", "PluginInstallSource", "plugin_install_source");
    ("analytics", "analytics/src/facts.rs", "enum", "PluginState", "plugin_state");
    ("analytics", "analytics/src/facts.rs", "enum", "ThreadInitializationMode", "thread_initialization_mode");
    ("analytics", "analytics/src/facts.rs", "enum", "TurnStatus", "turn_status");
    ("analytics", "analytics/src/facts.rs", "enum", "TurnSteerRejectionReason", "turn_steer_rejection_reason");
    ("analytics", "analytics/src/facts.rs", "enum", "TurnSteerResult", "turn_steer_result");
    ("analytics", "analytics/src/facts.rs", "enum", "TurnSubmissionType", "turn_submission_type");
    ("analytics", "analytics/src/guardian_v2.rs", "struct", "GuardianV2Event", "guardian_v2_event");
    ("analytics", "analytics/src/guardian_v2.rs", "struct", "GuardianV2EventParams", "guardian_v2_event_params");
    ("analytics", "analytics/src/mcp_runtime_refresh.rs", "struct", "McpRuntimeRefreshEvent", "mcp_runtime_refresh_event");
    ("analytics", "analytics/src/mcp_runtime_refresh.rs", "struct", "McpRuntimeRefreshEventParams", "mcp_runtime_refresh_event_params");
    ("analytics", "analytics/src/model_fallback.rs", "struct", "ModelFallbackEventParams", "model_fallback_event_params");
    ("analytics", "analytics/src/model_fallback.rs", "enum", "ModelFallbackMode", "model_fallback_mode");
    ("analytics", "analytics/src/model_fallback.rs", "enum", "ModelFallbackOutcome", "model_fallback_outcome");
    ("analytics", "analytics/src/model_fallback.rs", "enum", "ModelFallbackSkipReason", "model_fallback_skip_reason");
    ("analytics", "analytics/src/product_attribution.rs", "const", "MAX_THREAD_PRODUCTS", "max_thread_products");
    ("analytics", "analytics/src/product_attribution.rs", "struct", "ThreadProducts", "thread_products");
    ("analytics", "analytics/src/thread_hint.rs", "enum", "ThreadHintStatus", "thread_hint_status");
    ("analytics", "analytics/src/thread_hint.rs", "struct", "ThreadHintStatusEvent", "thread_hint_status_event");
    ("analytics", "analytics/src/thread_hint.rs", "struct", "ThreadHintStatusEventParams", "thread_hint_status_event_params");
    ("analytics", "analytics/src/turn_critical_path.rs", "enum", "IncompleteReason", "incomplete_reason");
    ("feedback", "feedback/src/archive.rs", "struct", "BudgetWriter", "budget_writer");
    ("feedback", "feedback/src/feedback_diagnostics.rs", "fn", "attachment_text", "attachment_text");
    ("feedback", "feedback/src/lib.rs", "struct", "CodexFeedback", "codex_feedback");
    ("feedback", "feedback/src/lib.rs", "struct", "FeedbackAttachment", "feedback_attachment");
    ("feedback", "feedback/src/lib.rs", "struct", "FeedbackAttachmentPath", "feedback_attachment_path");
    ("feedback", "feedback/src/lib.rs", "struct", "FeedbackSnapshot", "feedback_snapshot");
    ("feedback", "feedback/src/report_upload.rs", "struct", "FeedbackTransport", "feedback_transport");
    ("feedback", "feedback/src/upload.rs", "const", "DEFAULT_RATE_LIMIT", "default_rate_limit");
    ("otel", "otel/src/additional_context.rs", "fn", "additional_context_key", "additional_context_key");
    ("otel", "otel/src/config.rs", "struct", "OtelHeadersHelper", "otel_headers_helper");
    ("otel", "otel/src/config.rs", "const", "STATSIG_API_KEY", "statsig_api_key");
    ("otel", "otel/src/config.rs", "const", "STATSIG_API_KEY_HEADER", "statsig_api_key_header");
    ("otel", "otel/src/config.rs", "fn", "validate_span_attributes", "validate_span_attributes");
    ("otel", "otel/src/events/session_telemetry.rs", "fn", "log_request", "log_request");
    ("otel", "otel/src/lib.rs", "enum", "TelemetryAuthMode", "telemetry_auth_mode");
    ("otel", "otel/src/lib.rs", "enum", "ToolDecisionSource", "tool_decision_source");
    ("otel", "otel/src/metrics/catalog_lookups.rs", "fn", "dispatch_target", "dispatch_target");
    ("otel", "otel/src/metrics/client.rs", "struct", "MetricsClient", "metrics_client");
    ("otel", "otel/src/metrics/client.rs", "struct", "MetricsClientInner", "metrics_client_inner");
    ("otel", "otel/src/metrics/client.rs", "fn", "counter_with_analytics_consent", "counter_with_analytics_consent");
    ("otel", "otel/src/metrics/client.rs", "fn", "counter_with_description", "counter_with_description");
    ("otel", "otel/src/metrics/client.rs", "fn", "disable_global_recording", "disable_global_recording");
    ("otel", "otel/src/metrics/client.rs", "fn", "gauge_with_description", "gauge_with_description");
    ("otel", "otel/src/metrics/client.rs", "fn", "new_with_exporters", "new_with_exporters");
    ("otel", "otel/src/metrics/client.rs", "fn", "record_duration_ms_f64", "record_duration_ms_f64");
    ("otel", "otel/src/metrics/client.rs", "fn", "record_duration_seconds_with_description", "record_duration_seconds_with_description");
    ("otel", "otel/src/metrics/client.rs", "fn", "register_observable_gauge_with_description", "register_observable_gauge_with_description");
    ("otel", "otel/src/metrics/client/histograms.rs", "enum", "HistogramExporter", "histogram_exporter");
    ("otel", "otel/src/metrics/client/histograms.rs", "struct", "VersionedHistogram", "versioned_histogram");
    ("otel", "otel/src/metrics/client/histograms.rs", "fn", "with_v2_reader", "with_v2_reader");
    ("otel", "otel/src/metrics/config.rs", "struct", "MetricsConfig", "metrics_config");
    ("otel", "otel/src/metrics/config.rs", "enum", "MetricsExporter", "metrics_exporter");
    ("otel", "otel/src/metrics/config.rs", "const", "STATSIG_DISABLED_METRICS", "statsig_disabled_metrics");
    ("otel", "otel/src/metrics/error.rs", "enum", "MetricsError", "metrics_error");
    ("otel", "otel/src/metrics/runtime_metrics.rs", "fn", "from_snapshot", "from_snapshot");
    ("otel", "otel/src/metrics/validation.rs", "fn", "validate_metric_name", "validate_metric_name");
    ("otel", "otel/src/metrics/validation.rs", "fn", "validate_tag_key", "validate_tag_key");
    ("otel", "otel/src/metrics/validation.rs", "fn", "validate_tag_value", "validate_tag_value");
    ("otel", "otel/src/metrics/validation.rs", "fn", "validate_tags", "validate_tags");
    ("otel", "otel/src/network_policy.rs", "struct", "PolicyExporter", "policy_exporter");
    ("otel", "otel/src/network_policy.rs", "struct", "RuntimeHttpClient", "runtime_http_client");
    ("otel", "otel/src/otlp.rs", "enum", "HttpExporterTransport", "http_exporter_transport");
    ("otel", "otel/src/provider/exporters.rs", "struct", "AllExporters", "all_exporters");
    ("otel", "otel/src/provider/exporters.rs", "struct", "BlockingHttpService", "blocking_http_service");
    ("otel", "otel/src/provider/exporters.rs", "struct", "HttpMetrics", "http_metrics");
    ("otel", "otel/src/provider/exporters.rs", "struct", "HttpTraces", "http_traces");
    ("otel", "otel/src/resource_attributes.rs", "fn", "merge_resource_attributes", "merge_resource_attributes");
    ("otel", "otel/src/skill_invocation.rs", "struct", "SkillInvocationEvent", "skill_invocation_event");
    ("otel", "otel/src/trace_context.rs", "struct", "SpanLink", "span_link");
    ("statsig", "statsig/src/evaluations.rs", "struct", "DynamicConfig", "dynamic_config");
    ("statsig", "statsig/src/evaluations.rs", "enum", "StatsigIdentity", "statsig_identity");
    ("statsig", "statsig/src/evaluations.rs", "struct", "StatsigRuntime", "statsig_runtime");
    ("statsig", "statsig/src/lib.rs", "struct", "StatsigHttpClient", "statsig_http_client");
  ]
let codex_provider_census_analytics_registry_count = 131
