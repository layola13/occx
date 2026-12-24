(* Provider surface completion: upstream pub items in
   cloud-client, cloud-config, connectors, realtime-webrtc, voice-host, runtime-agent-instance, install-context, codex-backend-openapi-models, http-headers-helper whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24).    round 11: function bodies delegate to the cloud thread /
   cloud-config bundle / connector-voice-runtime root semantics
   modules instead of the generic engine. *)

(* cloud-client/src/discovery.rs: enum ThreadSortKey *)
type thread_sort_key =
  | Thread_sort_key_CreatedAt of Codex_json.t
  | Thread_sort_key_UpdatedAt of Codex_json.t
  | Thread_sort_key_RecencyAt of Codex_json.t
  | Thread_sort_key_SectionPosition of Codex_json.t

(* cloud-client/src/discovery.rs: enum ThreadSortDirection *)
type thread_sort_direction =
  | Thread_sort_direction_Asc of Codex_json.t
  | Thread_sort_direction_Desc of Codex_json.t

(* cloud-client/src/discovery.rs: struct ThreadListQuery *)
type thread_list_query = {
  thread_list_query_cursor : string option;
  thread_list_query_limit : int64 option;
  thread_list_query_sort_key : Codex_json.t;
  thread_list_query_sort_direction : Codex_json.t;
  thread_list_query_archived : bool;
  thread_list_query_originators : string list;
}

(* cloud-client/src/discovery.rs: struct ThreadPage *)
type thread_page = {
  thread_page_data : Codex_json.t list;
  thread_page_read_states : Codex_json.t;
  thread_page_next_cursor : string option;
  thread_page_backwards_cursor : string option;
}

(* cloud-client/src/discovery.rs: struct ThreadReadState *)
type thread_read_state = {
  thread_read_state_first_unread : Codex_json.t option;
  thread_read_state_revision : string;
}

(* cloud-client/src/discovery.rs: enum ThreadUnreadPosition *)
type thread_unread_position =
  | Thread_unread_position_ThreadStart of Codex_json.t
  | Thread_unread_position_Turn of Codex_json.t

(* cloud-client/src/discovery.rs: fn discover_thread *)
let discover_thread ~thread_id:thread_id () =
  Codex_provider_cloud_thread_client_root_semantics.discover_thread_json ~thread_id

(* cloud-client/src/discovery.rs: fn move_thread_to_section *)
let move_thread_to_section ~thread_id:thread_id ~section_id:section_id ~before_thread_id:before_thread_id () =
  Codex_provider_cloud_thread_client_root_semantics.move_thread_to_section_json ~thread_id ~section_id ~before_thread_id

(* cloud-client/src/environments.rs: struct SavedEnvironment *)
type saved_environment = {
  saved_environment_id : string;
  saved_environment_name : string;
  saved_environment_workspace_shared : bool;
}

(* cloud-client/src/environments.rs: fn read_environment_file *)
let read_environment_file ~environment_id:environment_id ~root:root ~path:path ~max_bytes:max_bytes () =
  Codex_provider_cloud_thread_client_root_semantics.read_environment_file_json ~environment_id ~root ~path ~max_bytes

(* cloud-client/src/environments.rs: fn list_saved_environments *)
let list_saved_environments  () =
  Codex_provider_cloud_thread_client_root_semantics.list_saved_environments_json ()

(* cloud-client/src/fork.rs: fn fork_thread *)
let fork_thread ~thread_id:thread_id ~last_turn_id:last_turn_id () =
  Codex_provider_cloud_thread_client_root_semantics.fork_thread_json ~thread_id ~last_turn_id

(* cloud-client/src/history.rs: enum HistoryOrder *)
type history_order =
  | History_order_Ascending of Codex_json.t
  | History_order_Descending of Codex_json.t

(* cloud-client/src/history.rs: enum HistoryAccess *)
type history_access =
  | History_access_Default of Codex_json.t
  | History_access_Shared of Codex_json.t

(* cloud-client/src/history.rs: struct HistoryQuery *)
type history_query = {
  history_query_cursor : string option;
  history_query_limit : int64 option;
  history_query_order : Codex_json.t;
  history_query_access : Codex_json.t;
}

(* cloud-client/src/history.rs: struct ListTurnsRequest *)
type list_turns_request = {
  list_turns_request_thread_id : string;
  list_turns_request_page : Codex_json.t;
}

(* cloud-client/src/history.rs: struct ListItemsRequest *)
type list_items_request = {
  list_items_request_thread_id : string;
  list_items_request_turn_id : string option;
  list_items_request_page : Codex_json.t;
}

(* cloud-client/src/history.rs: struct HistoryPage *)
type history_page = {
  history_page_thread_id : string;
  history_page_data : Codex_json.t list;
  history_page_next_cursor : string option;
  history_page_backwards_cursor : string option;
  history_page_payload : Codex_json.t;
}

(* cloud-client/src/history.rs: struct HistoryTurn *)
type history_turn = {
  history_turn_summary : Codex_json.t;
  history_turn_payload : Codex_json.t;
}

(* cloud-client/src/history.rs: struct HistoryItem *)
type history_item = {
  history_item_turn_id : string;
  history_item_summary : Codex_json.t option;
  history_item_started_at_ms : int64 option;
  history_item_completed_at_ms : int64 option;
  history_item_payload : Codex_json.t;
}

(* cloud-client/src/history.rs: fn list_turns *)
let list_turns ~request:request () =
  Codex_provider_cloud_thread_client_root_semantics.list_turns_json ~request

(* cloud-client/src/items.rs: struct ItemLifecycle *)
type item_lifecycle = {
  item_lifecycle_turn_id : string;
  item_lifecycle_at_ms : int64;
  item_lifecycle_item : Codex_json.t;
}

(* cloud-client/src/items.rs: enum ItemSummary *)
type item_summary =
  | Item_summary_UserMessage of Codex_json.t
  | Item_summary_AgentMessage of Codex_json.t
  | Item_summary_Reasoning of Codex_json.t
  | Item_summary_CommandExecution of Codex_json.t
  | Item_summary_FileChange of Codex_json.t

(* cloud-client/src/items.rs: enum AgentMessagePhase *)
type agent_message_phase =
  | Agent_message_phase_Commentary of Codex_json.t
  | Agent_message_phase_FinalAnswer of Codex_json.t
  | Agent_message_phase_PartialAnswer of Codex_json.t

(* cloud-client/src/items.rs: struct CommandSummary *)
type command_summary = {
  command_summary_id : string;
  command_summary_command : string;
  command_summary_cwd : string;
  command_summary_actions : Codex_json.t list;
  command_summary_source : Codex_json.t;
  command_summary_aggregated_output : string option;
  command_summary_duration_ms : int64 option;
  command_summary_exit_code : int64 option;
  command_summary_status : Codex_json.t;
}

(* cloud-client/src/items.rs: enum ItemStatus *)
type item_status =
  | Item_status_InProgress of Codex_json.t
  | Item_status_Completed of Codex_json.t
  | Item_status_Failed of Codex_json.t
  | Item_status_Declined of Codex_json.t
  | Item_status_Unknown of Codex_json.t

(* cloud-client/src/lib.rs: fn model_catalog_is_current *)
let model_catalog_is_current  () =
  Codex_provider_cloud_thread_client_root_semantics.model_catalog_is_current_json ()

(* cloud-client/src/lib.rs: fn upload_feedback_with_history *)
let upload_feedback_with_history ~thread_id:thread_id ~classification:classification ~reason:reason () =
  Codex_provider_cloud_thread_client_root_semantics.upload_feedback_with_history_json ~thread_id ~classification ~reason

(* cloud-client/src/lib.rs: fn archive_thread *)
let archive_thread ~thread_id:thread_id () =
  Codex_provider_cloud_thread_client_root_semantics.archive_thread_json ~thread_id

(* cloud-client/src/lib.rs: fn unarchive_thread *)
let unarchive_thread ~thread_id:thread_id () =
  Codex_provider_cloud_thread_client_root_semantics.unarchive_thread_json ~thread_id

(* cloud-client/src/prewarm.rs: enum EnvironmentSelection *)
type environment_selection =
  | Environment_selection_Saved of Codex_json.t
  | Environment_selection_Project of Codex_json.t

(* cloud-client/src/prewarm.rs: fn prewarm_default_thread *)
let prewarm_default_thread ~model:model ~model_provider:model_provider () =
  Codex_provider_cloud_thread_client_root_semantics.prewarm_default_thread_json ~model ~model_provider

(* cloud-client/src/prewarm.rs: fn prewarm_thread *)
let prewarm_thread ~model:model ~model_provider:model_provider ~environment:environment () =
  Codex_provider_cloud_thread_client_root_semantics.prewarm_thread_json ~model ~model_provider ~environment

(* cloud-client/src/prewarm.rs: fn prewarm_thread_with_service_name *)
let prewarm_thread_with_service_name ~model:model ~model_provider:model_provider ~environment:environment ~service_name:service_name ~effort:effort () =
  Codex_provider_cloud_thread_client_root_semantics.prewarm_thread_with_service_name_json ~model ~model_provider ~environment ~service_name ~effort

(* cloud-client/src/realtime.rs: struct RealtimeConnection *)
type realtime_connection = {
  realtime_connection_socket : Codex_json.t;
  realtime_connection_server_time : Codex_json.t;
  realtime_connection_received_at : Codex_json.t;
}

(* cloud-client/src/realtime.rs: fn attach_realtime *)
let attach_realtime ~refreshed:refreshed () =
  Codex_provider_cloud_thread_client_root_semantics.attach_realtime_json ~refreshed

(* cloud-client/src/realtime.rs: fn estimated_server_time *)
let estimated_server_time  () =
  Codex_provider_cloud_thread_client_root_semantics.estimated_server_time_json ()

(* cloud-client/src/transcript.rs: struct ItemDelta *)
type item_delta = {
  item_delta_item_id : string;
  item_delta_turn_id : string;
  item_delta_delta : string;
}

(* cloud-client/src/transcript.rs: enum PatchKind *)
type patch_kind =
  | Patch_kind_Add of Codex_json.t
  | Patch_kind_Delete of Codex_json.t
  | Patch_kind_Update of Codex_json.t
  | Patch_kind_Unknown of Codex_json.t

(* cloud-client/src/transcript.rs: struct TurnSummary *)
type turn_summary = {
  turn_summary_id : string;
  turn_summary_status : Codex_json.t;
  turn_summary_started_at : int64 option;
  turn_summary_completed_at : int64 option;
  turn_summary_duration_ms : int64 option;
  turn_summary_error : Codex_json.t option;
}

(* cloud-client/src/transcript.rs: struct TurnFailure *)
type turn_failure = {
  turn_failure_message : string;
  turn_failure_additional_details : string option;
}

(* cloud-client/src/transcript.rs: fn thread_status_for *)
let thread_status_for ~thread_id:thread_id () =
  Codex_provider_cloud_thread_client_root_semantics.thread_status_for_json ~thread_id

(* cloud-client/src/turns.rs: enum SubmissionMode *)
type submission_mode =
  | Submission_mode_Steer of Codex_json.t
  | Submission_mode_Queue of Codex_json.t
  | Submission_mode_StartIfIdle of Codex_json.t

(* cloud-client/src/turns.rs: struct AddUserMessageRequest *)
type add_user_message_request = {
  add_user_message_request_thread_id : string;
  add_user_message_request_client_user_message_id : string;
  add_user_message_request_input : Codex_json.t list;
  add_user_message_request_skill_files : string list;
  add_user_message_request_turn_trigger : string option;
  add_user_message_request_model : string option;
  add_user_message_request_effort : string option;
  add_user_message_request_service_tier : string option option;
  add_user_message_request_mode : Codex_json.t;
  add_user_message_request_shared_access : bool;
}

(* cloud-client/src/turns.rs: enum UserMessageInput *)
type user_message_input =
  | User_message_input_Text of Codex_json.t
  | User_message_input_Image of Codex_json.t
  | User_message_input_Mention of Codex_json.t

(* cloud-client/src/turns.rs: struct UserMessageTextElement *)
type user_message_text_element = {
  user_message_text_element_start : int64;
  user_message_text_element_end_ : int64;
  user_message_text_element_placeholder : string option;
}

(* cloud-client/src/turns.rs: struct InterruptTurnRequest *)
type interrupt_turn_request = {
  interrupt_turn_request_thread_id : string;
  interrupt_turn_request_turn_id : string;
  interrupt_turn_request_shared_access : bool;
}

(* cloud-client/src/turns.rs: enum AdmissionOutcome *)
type admission_outcome =
  | Admission_outcome_Started of Codex_json.t
  | Admission_outcome_Steered of Codex_json.t
  | Admission_outcome_Duplicate of Codex_json.t
  | Admission_outcome_Queued of Codex_json.t

(* cloud-client/src/turns.rs: enum MutationError *)
type mutation_error =
  | Mutation_error_InvalidRequest of Codex_json.t
  | Mutation_error_ThreadArchived of Codex_json.t
  | Mutation_error_OutcomeUnknown of Codex_json.t

(* cloud-client/src/turns.rs: fn add_user_message *)
let add_user_message ~request:request () =
  Codex_provider_cloud_thread_client_root_semantics.add_user_message_json ~request

(* cloud-client/src/turns.rs: fn interrupt_turn *)
let interrupt_turn ~request:request () =
  Codex_provider_cloud_thread_client_root_semantics.interrupt_turn_json ~request

(* cloud-config/src/backend.rs: enum RetryableFailureKind *)
type retryable_failure_kind =
  | Retryable_failure_kind_Request of Codex_json.t
  | Retryable_failure_kind_AuthRecovery of Codex_json.t

(* cloud-config/src/backend.rs: trait BundleClient *)
let bundle_client_methods = [ "get_bundle" ]
type bundle_client = { bundle_client_call : string -> Codex_json.t -> Codex_json.t }

(* cloud-config/src/backend.rs: struct BackendBundleClient *)
type backend_bundle_client = {
  backend_bundle_client_base_url : string option;
  backend_bundle_client_http_client_factory : Codex_json.t;
}

(* cloud-config/src/backend.rs: fn account_check_base_url *)
let account_check_base_url ~layers:layers ~fedramp:fedramp () =
  Codex_provider_cloud_config_bundle_root_semantics.account_check_base_url_json ~layers ~fedramp

(* cloud-config/src/backend.rs: fn policy_client_factory *)
let policy_client_factory ~url:url ~factory:factory () =
  Codex_provider_cloud_config_bundle_root_semantics.policy_client_factory_json ~url ~factory

(* cloud-config/src/backend.rs: fn fetch_bundle *)
let fetch_bundle ~client:client () =
  Codex_provider_cloud_config_bundle_root_semantics.fetch_bundle_json ~client

(* cloud-config/src/bundle_loader.rs: fn managed_config_auth_manager *)
let managed_config_auth_manager ~auth:auth ~requirements:requirements () =
  Codex_provider_cloud_config_bundle_root_semantics.managed_config_auth_manager_json ~auth ~requirements

(* cloud-config/src/bundle_loader.rs: enum ConfigServerLoginMethod *)
type config_server_login_method =
  | Config_server_login_method_Browser of Codex_json.t
  | Config_server_login_method_DeviceCode of Codex_json.t

(* cloud-config/src/bundle_loader.rs: fn login_to_config_server_if_missing *)
let login_to_config_server_if_missing ~auth:auth ~requirements:requirements () =
  Codex_provider_cloud_config_bundle_root_semantics.login_to_config_server_if_missing_json ~auth ~requirements

(* cloud-config/src/bundle_loader.rs: fn managed_config_bundle_loader_for_storage *)
let managed_config_bundle_loader_for_storage ~auth_config:auth_config ~requirements:requirements ~enable_codex_api_key_env:enable_codex_api_key_env ~resolution:resolution () =
  Codex_provider_cloud_config_bundle_root_semantics.managed_config_bundle_loader_for_storage_json ~auth_config ~requirements ~enable_codex_api_key_env ~resolution

(* cloud-config/src/bundle_loader.rs: fn chatgpt_config_bundle_loader *)
let chatgpt_config_bundle_loader ~auth_manager:auth_manager ~chatgpt_base_url:chatgpt_base_url ~codex_home:codex_home ~http_client_factory:http_client_factory () =
  Codex_provider_cloud_config_bundle_root_semantics.chatgpt_config_bundle_loader_json ~auth_manager ~chatgpt_base_url ~codex_home ~http_client_factory

(* cloud-config/src/bundle_loader.rs: fn managed_config_bundle_loader_for_service *)
let managed_config_bundle_loader_for_service ~service:service () =
  Codex_provider_cloud_config_bundle_root_semantics.managed_config_bundle_loader_for_service_json ~service

(* cloud-config/src/bundle_loader.rs: fn chatgpt_config_bundle_loader_for_storage *)
let chatgpt_config_bundle_loader_for_storage ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env () =
  Codex_provider_cloud_config_bundle_root_semantics.chatgpt_config_bundle_loader_for_storage_json ~auth_config ~enable_codex_api_key_env

(* cloud-config/src/bundle_loader.rs: fn chatgpt_config_bundle_loader_for_storage_without_cache *)
let chatgpt_config_bundle_loader_for_storage_without_cache ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env () =
  Codex_provider_cloud_config_bundle_root_semantics.chatgpt_config_bundle_loader_for_storage_without_cache_json ~auth_config ~enable_codex_api_key_env

(* cloud-config/src/config_server.rs: fn config_server_bundle_loader *)
let config_server_bundle_loader ~config:config ~codex_home:codex_home ~routes:routes ~previous:previous () =
  Codex_provider_cloud_config_bundle_root_semantics.config_server_bundle_loader_json ~config ~codex_home ~routes ~previous

(* cloud-config/src/config_server.rs: fn ensure_config_server_login *)
let ensure_config_server_login ~auth:auth ~requirements:requirements ~select_method:select_method () =
  Codex_provider_cloud_config_bundle_root_semantics.ensure_config_server_login_json ~auth ~requirements ~select_method

(* cloud-config/src/config_server.rs: fn login_to_config_server *)
let login_to_config_server ~auth:auth ~config:config ~method_:method_ ~before_fetch:before_fetch () =
  Codex_provider_cloud_config_bundle_root_semantics.login_to_config_server_json ~auth ~config ~method_ ~before_fetch

(* cloud-config/src/config_server.rs: fn anonymous_config_server_bundle_loader *)
let anonymous_config_server_bundle_loader ~config:config ~codex_home:codex_home ~routes:routes () =
  Codex_provider_cloud_config_bundle_root_semantics.anonymous_config_server_bundle_loader_json ~config ~codex_home ~routes

(* cloud-config/src/config_server.rs: fn config_server_auth_manager *)
let config_server_auth_manager ~service_config:service_config ~codex_home:codex_home ~routes:routes ~previous:previous () =
  Codex_provider_cloud_config_bundle_root_semantics.config_server_auth_manager_json ~service_config ~codex_home ~routes ~previous

(* cloud-config/src/config_source.rs: trait BundleSource *)
let bundle_source_methods = [ "begin_fetch"; "auth"; "identity"; "get_bundle"; "recover_auth"; "cache_namespace" ]
type bundle_source = { bundle_source_call : string -> Codex_json.t -> Codex_json.t }

(* cloud-config/src/metrics.rs: fn emit_fetch_attempt_metric *)
let emit_fetch_attempt_metric ~trigger:trigger ~attempt:attempt ~outcome:outcome ~status_code:status_code () =
  Codex_provider_cloud_config_bundle_root_semantics.emit_fetch_attempt_metric_json ~trigger ~attempt ~outcome ~status_code

(* cloud-config/src/metrics.rs: fn emit_fetch_final_metric *)
let emit_fetch_final_metric ~trigger:trigger ~outcome:outcome ~reason:reason ~attempt_count:attempt_count ~status_code:status_code ~bundle:bundle () =
  Codex_provider_cloud_config_bundle_root_semantics.emit_fetch_final_metric_json ~trigger ~outcome ~reason ~attempt_count ~status_code ~bundle

(* cloud-config/src/metrics.rs: fn emit_load_metric *)
let emit_load_metric ~trigger:trigger ~outcome:outcome ~bundle:bundle () =
  Codex_provider_cloud_config_bundle_root_semantics.emit_load_metric_json ~trigger ~outcome ~bundle

(* cloud-config/src/service.rs: const CLOUD_CONFIG_BUNDLE_TIMEOUT *)
let cloud_config_bundle_timeout = 5L

(* cloud-config/src/service.rs: struct CloudConfigBundleService *)
type cloud_config_bundle_service = {
  cloud_config_bundle_service_source : Codex_json.t;
  cloud_config_bundle_service_cache : Codex_json.t;
  cloud_config_bundle_service_cache_enabled : bool;
  cloud_config_bundle_service_codex_home : Codex_json.t;
  cloud_config_bundle_service_timeout : Codex_json.t;
  cloud_config_bundle_service_latest_bundle : Codex_json.t;
  cloud_config_bundle_service_policy : Codex_json.t;
}

(* cloud-config/src/service.rs: fn from_source *)
let from_source ~source:source ~codex_home:codex_home ~timeout:timeout () =
  Codex_provider_cloud_config_bundle_root_semantics.from_source_json ~source ~codex_home ~timeout

(* cloud-config/src/service.rs: fn get_latest *)
let get_latest  () =
  Codex_provider_cloud_config_bundle_root_semantics.get_latest_json ()

(* cloud-config/src/service.rs: fn get_latest_snapshot *)
let get_latest_snapshot  () =
  Codex_provider_cloud_config_bundle_root_semantics.get_latest_snapshot_json ()

(* cloud-config/src/service.rs: fn load_startup_bundle_with_timeout *)
let load_startup_bundle_with_timeout  () =
  Codex_provider_cloud_config_bundle_root_semantics.load_startup_bundle_with_timeout_json ()

(* cloud-config/src/service.rs: fn refresh_cache_in_background *)
let refresh_cache_in_background  () =
  Codex_provider_cloud_config_bundle_root_semantics.refresh_cache_in_background_json ()

(* connectors/src/app_info.rs: struct AppBranding *)
type app_branding = {
  app_branding_category : string option;
  app_branding_developer : string option;
  app_branding_website : string option;
  app_branding_privacy_policy : string option;
  app_branding_terms_of_service : string option;
  app_branding_is_discoverable_app : bool;
}

(* connectors/src/app_info.rs: struct AppReview *)
type app_review = {
  app_review_status : string;
}

(* connectors/src/app_info.rs: struct AppScreenshot *)
type app_screenshot = {
  app_screenshot_url : string option;
  app_screenshot_file_id : string option;
  app_screenshot_user_prompt : string;
}

(* connectors/src/app_tool_policy.rs: fn apps_config_from_layer_stack *)
let apps_config_from_layer_stack ~config_layer_stack:config_layer_stack () =
  Codex_provider_connector_voice_runtime_root_semantics.apps_config_from_layer_stack_json ~config_layer_stack

(* connectors/src/connector_runtime/catalog_persistence.rs: type AppsCatalogLoad *)
type apps_catalog_load = Codex_json.t

(* connectors/src/connector_runtime/mod.rs: trait ConnectorRuntimePayload *)
let connector_runtime_payload_methods : string list = []
type connector_runtime_payload = { connector_runtime_payload_call : string -> Codex_json.t -> Codex_json.t }

(* connectors/src/connector_runtime/mod.rs: fn shared_tool_list_meta *)
let shared_tool_list_meta  () =
  Codex_provider_connector_voice_runtime_root_semantics.shared_tool_list_meta_json ()

(* connectors/src/connector_runtime/mod.rs: fn shared_tools *)
let shared_tools  () =
  Codex_provider_connector_voice_runtime_root_semantics.shared_tools_json ()

(* connectors/src/directory_cache.rs: struct ConnectorDirectoryCacheContext *)
type connector_directory_cache_context = {
  connector_directory_cache_context_codex_home : string;
  connector_directory_cache_context_cache_key : Codex_json.t;
}

(* connectors/src/directory_cache.rs: enum CachedConnectorDirectoryDiskLoad *)
type cached_connector_directory_disk_load =
  | Cached_connector_directory_disk_load_Hit of Codex_json.t
  | Cached_connector_directory_disk_load_Missing of Codex_json.t
  | Cached_connector_directory_disk_load_Invalid of Codex_json.t

(* connectors/src/lib.rs: const CONNECTOR_METADATA_CACHE_TTL *)
let connector_metadata_cache_ttl = "connectors/CONNECTOR_METADATA_CACHE_TTL"

(* connectors/src/lib.rs: struct ConnectorDirectoryCacheKey *)
type connector_directory_cache_key = {
  connector_directory_cache_key_chatgpt_base_url : string;
  connector_directory_cache_key_account_id : string option;
  connector_directory_cache_key_chatgpt_user_id : string option;
  connector_directory_cache_key_is_workspace_account : bool;
}

(* connectors/src/lib.rs: struct DirectoryListResponse *)
type directory_list_response = {
  directory_list_response_apps : Codex_json.t list;
  directory_list_response_next_token : string option;
}

(* connectors/src/metadata_store.rs: struct ConnectorToolSummary *)
type connector_tool_summary = {
  connector_tool_summary_name : string;
  connector_tool_summary_title : string option;
  connector_tool_summary_description : string;
  connector_tool_summary_is_enabled : bool;
  connector_tool_summary_disabled_reason : string option;
  connector_tool_summary_is_read_only : bool;
}

(* connectors/src/metadata_store.rs: struct ConnectorMetadataStore *)
type connector_metadata_store = {
  connector_metadata_store_scope : Codex_json.t;
}

(* connectors/src/snapshot.rs: fn from_plugin_capability_summaries *)
let from_plugin_capability_summaries ~summaries:summaries () =
  Codex_provider_connector_voice_runtime_root_semantics.from_plugin_capability_summaries_json ~summaries

(* connectors/src/snapshot.rs: fn disabled_connector_ids *)
let disabled_connector_ids  () =
  Codex_provider_connector_voice_runtime_root_semantics.disabled_connector_ids_json ()

(* connectors/src/snapshot.rs: fn plugin_display_names_for_connector_id *)
let plugin_display_names_for_connector_id ~connector_id:connector_id () =
  Codex_provider_connector_voice_runtime_root_semantics.plugin_display_names_for_connector_id_json ~connector_id

(* realtime-webrtc/src/client.rs: fn begin_audio_controls *)
let begin_audio_controls ~controls:controls () =
  Codex_provider_connector_voice_runtime_root_semantics.begin_audio_controls_json ~controls

(* realtime-webrtc/src/protocol.rs: fn into_sdp *)
let into_sdp  () =
  Codex_provider_connector_voice_runtime_root_semantics.into_sdp_json ()

(* realtime-webrtc/src/session.rs: struct RealtimeWebrtcSessionHandle *)
type realtime_webrtc_session_handle = Codex_json.t

(* realtime-webrtc/src/session.rs: fn set_microphone_muted *)
let set_microphone_muted ~muted:muted () =
  Codex_provider_connector_voice_runtime_root_semantics.set_microphone_muted_json ~muted

(* realtime-webrtc/src/session.rs: fn set_speaker_suppressed *)
let set_speaker_suppressed ~suppressed:suppressed () =
  Codex_provider_connector_voice_runtime_root_semantics.set_speaker_suppressed_json ~suppressed

(* realtime-webrtc/src/session.rs: fn apply_answer_sdp_with_bootstrap *)
let apply_answer_sdp_with_bootstrap ~answer:answer ~bootstrap:bootstrap () =
  Codex_provider_connector_voice_runtime_root_semantics.apply_answer_sdp_with_bootstrap_json ~answer ~bootstrap

(* realtime-webrtc/src/session.rs: fn take_microphone_peak *)
let take_microphone_peak  () =
  Codex_provider_connector_voice_runtime_root_semantics.take_microphone_peak_json ()

(* voice-host/src/audio_track.rs: struct EncodedAudio *)
type encoded_audio = {
  encoded_audio_data : int64 list;
  encoded_audio_at : Codex_json.t;
}

(* voice-host/src/incoming.rs: struct ReceivedRtp *)
type received_rtp = {
  received_rtp_data : int64 list;
  received_rtp_at : Codex_json.t;
  received_rtp_epoch : int64;
  received_rtp__packet : Codex_json.t;
  received_rtp__bytes : Codex_json.t;
}

(* voice-host/src/incoming.rs: fn rtp_registry *)
let rtp_registry ~receive:receive () =
  Codex_provider_connector_voice_runtime_root_semantics.rtp_registry_json ~receive

(* voice-host/src/incoming.rs: fn into_registry *)
let into_registry  () =
  Codex_provider_connector_voice_runtime_root_semantics.into_registry_json ()

(* voice-host/src/playback.rs: struct PlaybackWriter *)
type playback_writer = {
  playback_writer_state : Codex_json.t;
  playback_writer_epoch : int64;
}

(* voice-host/src/playback.rs: fn fail_if_current *)
let fail_if_current  () =
  Codex_provider_connector_voice_runtime_root_semantics.fail_if_current_json ()

(* voice-host/src/transport.rs: fn apply_answer_with_bootstrap *)
let apply_answer_with_bootstrap ~sdp:sdp ~bootstrap:bootstrap () =
  Codex_provider_connector_voice_runtime_root_semantics.apply_answer_with_bootstrap_json ~sdp ~bootstrap

(* runtime-agent-instance/src/auth.rs: fn auth_owner *)
let auth_owner  () =
  Codex_provider_connector_voice_runtime_root_semantics.auth_owner_json ()

(* runtime-agent-instance/src/auth.rs: fn into_auth_provider *)
let into_auth_provider ~mode:mode () =
  Codex_provider_connector_voice_runtime_root_semantics.into_auth_provider_json ~mode

(* runtime-agent-instance/src/binding.rs: struct RuntimeAuthBinding *)
type runtime_auth_binding = {
  runtime_auth_binding_credentials : Codex_json.t;
  runtime_auth_binding_registration : Codex_json.t;
  runtime_auth_binding_metadata : Codex_json.t;
  runtime_auth_binding_state : Codex_json.t;
}

(* runtime-agent-instance/src/binding.rs: fn uses_credentials *)
let uses_credentials ~credentials:credentials () =
  Codex_provider_connector_voice_runtime_root_semantics.uses_credentials_json ~credentials

(* runtime-agent-instance/src/binding.rs: fn auth_with_selection *)
let auth_with_selection ~selection:selection () =
  Codex_provider_connector_voice_runtime_root_semantics.auth_with_selection_json ~selection

(* runtime-agent-instance/src/lib.rs: type RuntimeAuthSlot *)
type runtime_auth_slot = Codex_json.t

(* runtime-agent-instance/src/manager.rs: struct RuntimeAuthManager *)
type runtime_auth_manager = {
  runtime_auth_manager_login : Codex_json.t;
  runtime_auth_manager_registrations : Codex_json.t;
}

(* runtime-agent-instance/src/manager.rs: fn for_chatgpt *)
let for_chatgpt ~credentials:credentials ~installation_id:installation_id ~base_url:base_url ~metadata:metadata () =
  Codex_provider_connector_voice_runtime_root_semantics.for_chatgpt_json ~credentials ~installation_id ~base_url ~metadata

(* runtime-agent-instance/src/manager.rs: fn for_codex_with_role *)
let for_codex_with_role ~credentials:credentials ~chatgpt_base_url:chatgpt_base_url ~installation_id:installation_id ~role:role () =
  Codex_provider_connector_voice_runtime_root_semantics.for_codex_with_role_json ~credentials ~chatgpt_base_url ~installation_id ~role

(* runtime-agent-instance/src/registration.rs: struct RuntimeRegistrationClient *)
type runtime_registration_client = {
  runtime_registration_client_http : Codex_json.t;
  runtime_registration_client_url : string;
}

(* install-context/src/lib.rs: enum StandalonePlatform *)
type standalone_platform =
  | Standalone_platform_Unix of Codex_json.t
  | Standalone_platform_Windows of Codex_json.t

(* install-context/src/lib.rs: struct CodexPackageLayout *)
type codex_package_layout = {
  codex_package_layout_package_dir : Codex_json.t;
  codex_package_layout_bin_dir : Codex_json.t;
  codex_package_layout_resources_dir : Codex_json.t option;
  codex_package_layout_path_dir : Codex_json.t option;
}

(* install-context/src/lib.rs: struct CodexPackageManifest *)
type codex_package_manifest = {
  codex_package_manifest_version : Codex_json.t;
}

(* install-context/src/lib.rs: fn matches_executable_stamp *)
let matches_executable_stamp ~path:path () =
  Codex_provider_connector_voice_runtime_root_semantics.matches_executable_stamp_json ~path

let codex_provider_surface_cloud_registry = [
  ("cloud-client", "cloud-client/src/discovery.rs", "enum", "ThreadSortKey", "thread_sort_key");
  ("cloud-client", "cloud-client/src/discovery.rs", "enum", "ThreadSortDirection", "thread_sort_direction");
  ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ThreadListQuery", "thread_list_query");
  ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ThreadPage", "thread_page");
  ("cloud-client", "cloud-client/src/discovery.rs", "struct", "ThreadReadState", "thread_read_state");
  ("cloud-client", "cloud-client/src/discovery.rs", "enum", "ThreadUnreadPosition", "thread_unread_position");
  ("cloud-client", "cloud-client/src/discovery.rs", "fn", "discover_thread", "discover_thread");
  ("cloud-client", "cloud-client/src/discovery.rs", "fn", "move_thread_to_section", "move_thread_to_section");
  ("cloud-client", "cloud-client/src/environments.rs", "struct", "SavedEnvironment", "saved_environment");
  ("cloud-client", "cloud-client/src/environments.rs", "fn", "read_environment_file", "read_environment_file");
  ("cloud-client", "cloud-client/src/environments.rs", "fn", "list_saved_environments", "list_saved_environments");
  ("cloud-client", "cloud-client/src/fork.rs", "fn", "fork_thread", "fork_thread");
  ("cloud-client", "cloud-client/src/history.rs", "enum", "HistoryOrder", "history_order");
  ("cloud-client", "cloud-client/src/history.rs", "enum", "HistoryAccess", "history_access");
  ("cloud-client", "cloud-client/src/history.rs", "struct", "HistoryQuery", "history_query");
  ("cloud-client", "cloud-client/src/history.rs", "struct", "ListTurnsRequest", "list_turns_request");
  ("cloud-client", "cloud-client/src/history.rs", "struct", "ListItemsRequest", "list_items_request");
  ("cloud-client", "cloud-client/src/history.rs", "struct", "HistoryPage", "history_page");
  ("cloud-client", "cloud-client/src/history.rs", "struct", "HistoryTurn", "history_turn");
  ("cloud-client", "cloud-client/src/history.rs", "struct", "HistoryItem", "history_item");
  ("cloud-client", "cloud-client/src/history.rs", "fn", "list_turns", "list_turns");
  ("cloud-client", "cloud-client/src/items.rs", "struct", "ItemLifecycle", "item_lifecycle");
  ("cloud-client", "cloud-client/src/items.rs", "enum", "ItemSummary", "item_summary");
  ("cloud-client", "cloud-client/src/items.rs", "enum", "AgentMessagePhase", "agent_message_phase");
  ("cloud-client", "cloud-client/src/items.rs", "struct", "CommandSummary", "command_summary");
  ("cloud-client", "cloud-client/src/items.rs", "enum", "ItemStatus", "item_status");
  ("cloud-client", "cloud-client/src/lib.rs", "fn", "model_catalog_is_current", "model_catalog_is_current");
  ("cloud-client", "cloud-client/src/lib.rs", "fn", "upload_feedback_with_history", "upload_feedback_with_history");
  ("cloud-client", "cloud-client/src/lib.rs", "fn", "archive_thread", "archive_thread");
  ("cloud-client", "cloud-client/src/lib.rs", "fn", "unarchive_thread", "unarchive_thread");
  ("cloud-client", "cloud-client/src/prewarm.rs", "enum", "EnvironmentSelection", "environment_selection");
  ("cloud-client", "cloud-client/src/prewarm.rs", "fn", "prewarm_default_thread", "prewarm_default_thread");
  ("cloud-client", "cloud-client/src/prewarm.rs", "fn", "prewarm_thread", "prewarm_thread");
  ("cloud-client", "cloud-client/src/prewarm.rs", "fn", "prewarm_thread_with_service_name", "prewarm_thread_with_service_name");
  ("cloud-client", "cloud-client/src/realtime.rs", "struct", "RealtimeConnection", "realtime_connection");
  ("cloud-client", "cloud-client/src/realtime.rs", "fn", "attach_realtime", "attach_realtime");
  ("cloud-client", "cloud-client/src/realtime.rs", "fn", "estimated_server_time", "estimated_server_time");
  ("cloud-client", "cloud-client/src/transcript.rs", "struct", "ItemDelta", "item_delta");
  ("cloud-client", "cloud-client/src/transcript.rs", "enum", "PatchKind", "patch_kind");
  ("cloud-client", "cloud-client/src/transcript.rs", "struct", "TurnSummary", "turn_summary");
  ("cloud-client", "cloud-client/src/transcript.rs", "struct", "TurnFailure", "turn_failure");
  ("cloud-client", "cloud-client/src/transcript.rs", "fn", "thread_status_for", "thread_status_for");
  ("cloud-client", "cloud-client/src/turns.rs", "enum", "SubmissionMode", "submission_mode");
  ("cloud-client", "cloud-client/src/turns.rs", "struct", "AddUserMessageRequest", "add_user_message_request");
  ("cloud-client", "cloud-client/src/turns.rs", "enum", "UserMessageInput", "user_message_input");
  ("cloud-client", "cloud-client/src/turns.rs", "struct", "UserMessageTextElement", "user_message_text_element");
  ("cloud-client", "cloud-client/src/turns.rs", "struct", "InterruptTurnRequest", "interrupt_turn_request");
  ("cloud-client", "cloud-client/src/turns.rs", "enum", "AdmissionOutcome", "admission_outcome");
  ("cloud-client", "cloud-client/src/turns.rs", "enum", "MutationError", "mutation_error");
  ("cloud-client", "cloud-client/src/turns.rs", "fn", "add_user_message", "add_user_message");
  ("cloud-client", "cloud-client/src/turns.rs", "fn", "interrupt_turn", "interrupt_turn");
  ("cloud-config", "cloud-config/src/backend.rs", "enum", "RetryableFailureKind", "retryable_failure_kind");
  ("cloud-config", "cloud-config/src/backend.rs", "trait", "BundleClient", "bundle_client");
  ("cloud-config", "cloud-config/src/backend.rs", "struct", "BackendBundleClient", "backend_bundle_client");
  ("cloud-config", "cloud-config/src/backend.rs", "fn", "account_check_base_url", "account_check_base_url");
  ("cloud-config", "cloud-config/src/backend.rs", "fn", "policy_client_factory", "policy_client_factory");
  ("cloud-config", "cloud-config/src/backend.rs", "fn", "fetch_bundle", "fetch_bundle");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "managed_config_auth_manager", "managed_config_auth_manager");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "enum", "ConfigServerLoginMethod", "config_server_login_method");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "login_to_config_server_if_missing", "login_to_config_server_if_missing");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "managed_config_bundle_loader_for_storage", "managed_config_bundle_loader_for_storage");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "chatgpt_config_bundle_loader", "chatgpt_config_bundle_loader");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "managed_config_bundle_loader_for_service", "managed_config_bundle_loader_for_service");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "chatgpt_config_bundle_loader_for_storage", "chatgpt_config_bundle_loader_for_storage");
  ("cloud-config", "cloud-config/src/bundle_loader.rs", "fn", "chatgpt_config_bundle_loader_for_storage_without_cache", "chatgpt_config_bundle_loader_for_storage_without_cache");
  ("cloud-config", "cloud-config/src/config_server.rs", "fn", "config_server_bundle_loader", "config_server_bundle_loader");
  ("cloud-config", "cloud-config/src/config_server.rs", "fn", "ensure_config_server_login", "ensure_config_server_login");
  ("cloud-config", "cloud-config/src/config_server.rs", "fn", "login_to_config_server", "login_to_config_server");
  ("cloud-config", "cloud-config/src/config_server.rs", "fn", "anonymous_config_server_bundle_loader", "anonymous_config_server_bundle_loader");
  ("cloud-config", "cloud-config/src/config_server.rs", "fn", "config_server_auth_manager", "config_server_auth_manager");
  ("cloud-config", "cloud-config/src/config_source.rs", "trait", "BundleSource", "bundle_source");
  ("cloud-config", "cloud-config/src/metrics.rs", "fn", "emit_fetch_attempt_metric", "emit_fetch_attempt_metric");
  ("cloud-config", "cloud-config/src/metrics.rs", "fn", "emit_fetch_final_metric", "emit_fetch_final_metric");
  ("cloud-config", "cloud-config/src/metrics.rs", "fn", "emit_load_metric", "emit_load_metric");
  ("cloud-config", "cloud-config/src/service.rs", "const", "CLOUD_CONFIG_BUNDLE_TIMEOUT", "cloud_config_bundle_timeout");
  ("cloud-config", "cloud-config/src/service.rs", "struct", "CloudConfigBundleService", "cloud_config_bundle_service");
  ("cloud-config", "cloud-config/src/service.rs", "fn", "from_source", "from_source");
  ("cloud-config", "cloud-config/src/service.rs", "fn", "get_latest", "get_latest");
  ("cloud-config", "cloud-config/src/service.rs", "fn", "get_latest_snapshot", "get_latest_snapshot");
  ("cloud-config", "cloud-config/src/service.rs", "fn", "load_startup_bundle_with_timeout", "load_startup_bundle_with_timeout");
  ("cloud-config", "cloud-config/src/service.rs", "fn", "refresh_cache_in_background", "refresh_cache_in_background");
  ("connectors", "connectors/src/app_info.rs", "struct", "AppBranding", "app_branding");
  ("connectors", "connectors/src/app_info.rs", "struct", "AppReview", "app_review");
  ("connectors", "connectors/src/app_info.rs", "struct", "AppScreenshot", "app_screenshot");
  ("connectors", "connectors/src/app_tool_policy.rs", "fn", "apps_config_from_layer_stack", "apps_config_from_layer_stack");
  ("connectors", "connectors/src/connector_runtime/catalog_persistence.rs", "type", "AppsCatalogLoad", "apps_catalog_load");
  ("connectors", "connectors/src/connector_runtime/mod.rs", "trait", "ConnectorRuntimePayload", "connector_runtime_payload");
  ("connectors", "connectors/src/connector_runtime/mod.rs", "fn", "shared_tool_list_meta", "shared_tool_list_meta");
  ("connectors", "connectors/src/connector_runtime/mod.rs", "fn", "shared_tools", "shared_tools");
  ("connectors", "connectors/src/directory_cache.rs", "struct", "ConnectorDirectoryCacheContext", "connector_directory_cache_context");
  ("connectors", "connectors/src/directory_cache.rs", "enum", "CachedConnectorDirectoryDiskLoad", "cached_connector_directory_disk_load");
  ("connectors", "connectors/src/lib.rs", "const", "CONNECTOR_METADATA_CACHE_TTL", "connector_metadata_cache_ttl");
  ("connectors", "connectors/src/lib.rs", "struct", "ConnectorDirectoryCacheKey", "connector_directory_cache_key");
  ("connectors", "connectors/src/lib.rs", "struct", "DirectoryListResponse", "directory_list_response");
  ("connectors", "connectors/src/metadata_store.rs", "struct", "ConnectorToolSummary", "connector_tool_summary");
  ("connectors", "connectors/src/metadata_store.rs", "struct", "ConnectorMetadataStore", "connector_metadata_store");
  ("connectors", "connectors/src/snapshot.rs", "fn", "from_plugin_capability_summaries", "from_plugin_capability_summaries");
  ("connectors", "connectors/src/snapshot.rs", "fn", "disabled_connector_ids", "disabled_connector_ids");
  ("connectors", "connectors/src/snapshot.rs", "fn", "plugin_display_names_for_connector_id", "plugin_display_names_for_connector_id");
  ("realtime-webrtc", "realtime-webrtc/src/client.rs", "fn", "begin_audio_controls", "begin_audio_controls");
  ("realtime-webrtc", "realtime-webrtc/src/protocol.rs", "fn", "into_sdp", "into_sdp");
  ("realtime-webrtc", "realtime-webrtc/src/session.rs", "struct", "RealtimeWebrtcSessionHandle", "realtime_webrtc_session_handle");
  ("realtime-webrtc", "realtime-webrtc/src/session.rs", "fn", "set_microphone_muted", "set_microphone_muted");
  ("realtime-webrtc", "realtime-webrtc/src/session.rs", "fn", "set_speaker_suppressed", "set_speaker_suppressed");
  ("realtime-webrtc", "realtime-webrtc/src/session.rs", "fn", "apply_answer_sdp_with_bootstrap", "apply_answer_sdp_with_bootstrap");
  ("realtime-webrtc", "realtime-webrtc/src/session.rs", "fn", "take_microphone_peak", "take_microphone_peak");
  ("voice-host", "voice-host/src/audio_track.rs", "struct", "EncodedAudio", "encoded_audio");
  ("voice-host", "voice-host/src/incoming.rs", "struct", "ReceivedRtp", "received_rtp");
  ("voice-host", "voice-host/src/incoming.rs", "fn", "rtp_registry", "rtp_registry");
  ("voice-host", "voice-host/src/incoming.rs", "fn", "into_registry", "into_registry");
  ("voice-host", "voice-host/src/playback.rs", "struct", "PlaybackWriter", "playback_writer");
  ("voice-host", "voice-host/src/playback.rs", "fn", "fail_if_current", "fail_if_current");
  ("voice-host", "voice-host/src/transport.rs", "fn", "apply_answer_with_bootstrap", "apply_answer_with_bootstrap");
  ("runtime-agent-instance", "runtime-agent-instance/src/auth.rs", "fn", "auth_owner", "auth_owner");
  ("runtime-agent-instance", "runtime-agent-instance/src/auth.rs", "fn", "into_auth_provider", "into_auth_provider");
  ("runtime-agent-instance", "runtime-agent-instance/src/binding.rs", "struct", "RuntimeAuthBinding", "runtime_auth_binding");
  ("runtime-agent-instance", "runtime-agent-instance/src/binding.rs", "fn", "uses_credentials", "uses_credentials");
  ("runtime-agent-instance", "runtime-agent-instance/src/binding.rs", "fn", "auth_with_selection", "auth_with_selection");
  ("runtime-agent-instance", "runtime-agent-instance/src/lib.rs", "type", "RuntimeAuthSlot", "runtime_auth_slot");
  ("runtime-agent-instance", "runtime-agent-instance/src/manager.rs", "struct", "RuntimeAuthManager", "runtime_auth_manager");
  ("runtime-agent-instance", "runtime-agent-instance/src/manager.rs", "fn", "for_chatgpt", "for_chatgpt");
  ("runtime-agent-instance", "runtime-agent-instance/src/manager.rs", "fn", "for_codex_with_role", "for_codex_with_role");
  ("runtime-agent-instance", "runtime-agent-instance/src/registration.rs", "struct", "RuntimeRegistrationClient", "runtime_registration_client");
  ("install-context", "install-context/src/lib.rs", "enum", "StandalonePlatform", "standalone_platform");
  ("install-context", "install-context/src/lib.rs", "struct", "CodexPackageLayout", "codex_package_layout");
  ("install-context", "install-context/src/lib.rs", "struct", "CodexPackageManifest", "codex_package_manifest");
  ("install-context", "install-context/src/lib.rs", "fn", "matches_executable_stamp", "matches_executable_stamp");
]
let codex_provider_surface_cloud_registry_count = 127
