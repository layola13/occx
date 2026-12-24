(* Provider surface completion: upstream pub items in
   cloud-client, cloud-config, connectors, realtime-webrtc, voice-host, runtime-agent-instance, install-context, codex-backend-openapi-models, http-headers-helper whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24). *)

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
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/discovery.rs" ~name:"discover_thread" ~params:[("thread_id", thread_id)] ~literals:[] ~numbers:["5"; "7"] ~calls:["read_thread_payload"; "decode"; "clone"; "map_err"; "is_some_and"; "is_some"; "decode_thread_response"]

(* cloud-client/src/discovery.rs: fn move_thread_to_section *)
let move_thread_to_section ~thread_id:thread_id ~section_id:section_id ~before_thread_id:before_thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/discovery.rs" ~name:"move_thread_to_section" ~params:[("thread_id", thread_id); ("section_id", section_id); ("before_thread_id", before_thread_id)] ~literals:["/oaiproto.codex_app_server_backend.ThreadService/MoveThreadToSection"] ~numbers:[] ~calls:["trim"; "is_empty"; "mutate"; "decode"; "map_err"]

(* cloud-client/src/environments.rs: struct SavedEnvironment *)
type saved_environment = {
  saved_environment_id : string;
  saved_environment_name : string;
  saved_environment_workspace_shared : bool;
}

(* cloud-client/src/environments.rs: fn read_environment_file *)
let read_environment_file ~environment_id:environment_id ~root:root ~path:path ~max_bytes:max_bytes () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/environments.rs" ~name:"read_environment_file" ~params:[("environment_id", environment_id); ("root", root); ("path", path); ("max_bytes", max_bytes)] ~literals:["."; ".."; "v1"; "environments"; "file"; "root"; "path"; "x-openai-product-sku"; "codex"] ~numbers:["30"] ~calls:["clone"; "path_segments_mut"; "map_err"; "clear"; "extend"; "query_pairs_mut"; "extend_pairs"; "current"; "get"; "headers"; "header"; "timeout"]

(* cloud-client/src/environments.rs: fn list_saved_environments *)
let list_saved_environments  () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/environments.rs" ~name:"list_saved_environments" ~params:[] ~literals:["user"; "workspace"] ~numbers:[] ~calls:["timeout"; "list_saved_environment_scope"; "extend"; "new"; "retain"; "insert"; "clone"; "map_err"]

(* cloud-client/src/fork.rs: fn fork_thread *)
let fork_thread ~thread_id:thread_id ~last_turn_id:last_turn_id () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/fork.rs" ~name:"fork_thread" ~params:[("thread_id", thread_id); ("last_turn_id", last_turn_id)] ~literals:["deferred_executor"; "/oaiproto.codex_app_server_backend.ThreadService/Fork"] ~numbers:["1"] ~calls:["trim"; "is_empty"; "as_ref"; "is_some_and"; "mutate"; "to_owned"; "into"; "map_err"; "classify_archive_error"; "decode"; "ok"; "and_then"]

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
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/history.rs" ~name:"list_turns" ~params:[("request", request)] ~literals:["/oaiproto.codex_app_server_backend.ThreadService/ListTurns"] ~numbers:[] ~calls:["read_unary"; "clone"; "order"; "access"; "decode_page"; "decode"; "try_into"; "map_err"]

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
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/lib.rs" ~name:"model_catalog_is_current" ~params:[] ~literals:[] ~numbers:[] ~calls:["network_policy"; "acquire"; "is_ok"]

(* cloud-client/src/lib.rs: fn upload_feedback_with_history *)
let upload_feedback_with_history ~thread_id:thread_id ~classification:classification ~reason:reason () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/lib.rs" ~name:"upload_feedback_with_history" ~params:[("thread_id", thread_id); ("classification", classification); ("reason", reason)] ~literals:["v1"; "/oaiproto.codex_app_server_backend.ThreadService/UploadFeedback"] ~numbers:["32"] ~calls:["trim"; "is_empty"; "mutate"; "to_owned"; "map"; "decode"; "map_err"; "len"; "bytes"; "all"; "is_ascii_hexdigit"]

(* cloud-client/src/lib.rs: fn archive_thread *)
let archive_thread ~thread_id:thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/lib.rs" ~name:"archive_thread" ~params:[("thread_id", thread_id)] ~literals:["/oaiproto.codex_app_server_backend.ThreadService/ArchiveThread"] ~numbers:[] ~calls:["trim"; "is_empty"; "mutate"; "to_owned"; "decode"; "map_err"]

(* cloud-client/src/lib.rs: fn unarchive_thread *)
let unarchive_thread ~thread_id:thread_id () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/lib.rs" ~name:"unarchive_thread" ~params:[("thread_id", thread_id)] ~literals:["/oaiproto.codex_app_server_backend.ThreadService/UnarchiveThread"] ~numbers:[] ~calls:["trim"; "is_empty"; "mutate"; "to_owned"; "decode_thread_response"; "map_err"]

(* cloud-client/src/prewarm.rs: enum EnvironmentSelection *)
type environment_selection =
  | Environment_selection_Saved of Codex_json.t
  | Environment_selection_Project of Codex_json.t

(* cloud-client/src/prewarm.rs: fn prewarm_default_thread *)
let prewarm_default_thread ~model:model ~model_provider:model_provider () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/prewarm.rs" ~name:"prewarm_default_thread" ~params:[("model", model); ("model_provider", model_provider)] ~literals:[] ~numbers:[] ~calls:["prewarm_thread"]

(* cloud-client/src/prewarm.rs: fn prewarm_thread *)
let prewarm_thread ~model:model ~model_provider:model_provider ~environment:environment () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/prewarm.rs" ~name:"prewarm_thread" ~params:[("model", model); ("model_provider", model_provider); ("environment", environment)] ~literals:[] ~numbers:[] ~calls:["prewarm_thread_with_service_name"]

(* cloud-client/src/prewarm.rs: fn prewarm_thread_with_service_name *)
let prewarm_thread_with_service_name ~model:model ~model_provider:model_provider ~environment:environment ~service_name:service_name ~effort:effort () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/prewarm.rs" ~name:"prewarm_thread_with_service_name" ~params:[("model", model); ("model_provider", model_provider); ("environment", environment); ("service_name", service_name); ("effort", effort)] ~literals:["codex"; "/oaiproto.codex_app_server_backend.ThreadService/Prewarm"] ~numbers:["31"] ~calls:["is_some"; "then_some"; "default"; "to_owned"; "into_iter"; "map"; "collect"; "mutation_response"; "decode"; "map_err"; "new"; "encode"]

(* cloud-client/src/realtime.rs: struct RealtimeConnection *)
type realtime_connection = {
  realtime_connection_socket : Codex_json.t;
  realtime_connection_server_time : Codex_json.t;
  realtime_connection_received_at : Codex_json.t;
}

(* cloud-client/src/realtime.rs: fn attach_realtime *)
let attach_realtime ~refreshed:refreshed () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/realtime.rs" ~name:"attach_realtime" ~params:[("refreshed", refreshed)] ~literals:["http"; "ws"; "wss"; "/"; "codex-app-server"; "id"; "cloud-voice-initialize"; "method"; "initialize"; "params"; "clientInfo"; "name"] ~numbers:[] ~calls:["as_ref"; "unwrap_or"; "get"; "clone"; "scheme"; "set_scheme"; "map_err"; "set_path"; "as_str"; "into_client_request"; "headers_mut"; "extend"]

(* cloud-client/src/realtime.rs: fn estimated_server_time *)
let estimated_server_time  () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/realtime.rs" ~name:"estimated_server_time" ~params:[] ~literals:[] ~numbers:[] ~calls:["elapsed"]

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
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/transcript.rs" ~name:"thread_status_for" ~params:[("thread_id", thread_id)] ~literals:[] ~numbers:[] ~calls:["let"; "notification"; "ok"; "flatten"; "as_deref"; "parse_status"]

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
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/turns.rs" ~name:"add_user_message" ~params:[("request", request)] ~literals:["data:"; "skill_file_{index:03}"; "history mentions are rejected by submission validation"; "/oaiproto.codex_app_server_backend.ThreadService/AddUserMessage"] ~numbers:["5"; "03"; "1"; "2"; "3"; "4"] ~calls:["trim"; "is_empty"; "is_some"; "iter"; "any"; "get"; "is_none"; "split_once"; "is_none_or"; "is_some_and"; "eq_ignore_ascii_case"; "then"]

(* cloud-client/src/turns.rs: fn interrupt_turn *)
let interrupt_turn ~request:request () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-client" ~file:"cloud-client/src/turns.rs" ~name:"interrupt_turn" ~params:[("request", request)] ~literals:["/oaiproto.codex_app_server_backend.ThreadService/InterruptTurn"] ~numbers:["1"] ~calls:["trim"; "is_empty"; "mutate"; "clone"; "then_some"; "decode"; "map_err"]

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
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/backend.rs" ~name:"account_check_base_url" ~params:[("layers", layers); ("fedramp", fedramp)] ~literals:[] ~numbers:[] ~calls:["policy_base_url"; "configured_discovery_url"]

(* cloud-config/src/backend.rs: fn policy_client_factory *)
let policy_client_factory ~url:url ~factory:factory () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/backend.rs" ~name:"policy_client_factory" ~params:[("url", url); ("factory", factory)] ~literals:[] ~numbers:[] ~calls:["new"; "clone"; "config_bundle_url"; "network_policy"; "restrict_to_endpoints"; "parse"; "into_iter"; "collect"; "with_network_policy"]

(* cloud-config/src/backend.rs: fn fetch_bundle *)
let fetch_bundle ~client:client () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/backend.rs" ~name:"fetch_bundle" ~params:[("client", client)] ~literals:[] ~numbers:[] ~calls:["get_config_bundle"; "map"; "map_err"]

(* cloud-config/src/bundle_loader.rs: fn managed_config_auth_manager *)
let managed_config_auth_manager ~auth:auth ~requirements:requirements () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"managed_config_auth_manager" ~params:[("auth", auth); ("requirements", requirements)] ~literals:[] ~numbers:[] ~calls:["as_ref"; "config_server_auth_manager"; "map"]

(* cloud-config/src/bundle_loader.rs: enum ConfigServerLoginMethod *)
type config_server_login_method =
  | Config_server_login_method_Browser of Codex_json.t
  | Config_server_login_method_DeviceCode of Codex_json.t

(* cloud-config/src/bundle_loader.rs: fn login_to_config_server_if_missing *)
let login_to_config_server_if_missing ~auth:auth ~requirements:requirements () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"login_to_config_server_if_missing" ~params:[("auth", auth); ("requirements", requirements)] ~literals:[] ~numbers:[] ~calls:["managed_config_auth_manager"; "start_login_if_missing"; "login"]

(* cloud-config/src/bundle_loader.rs: fn managed_config_bundle_loader_for_storage *)
let managed_config_bundle_loader_for_storage ~auth_config:auth_config ~requirements:requirements ~enable_codex_api_key_env:enable_codex_api_key_env ~resolution:resolution () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"managed_config_bundle_loader_for_storage" ~params:[("auth_config", auth_config); ("requirements", requirements); ("enable_codex_api_key_env", enable_codex_api_key_env); ("resolution", resolution)] ~literals:[] ~numbers:["0"] ~calls:["as_ref"; "config_server_bundle_loader"; "clone"; "chatgpt_config_bundle_service_for_storage"; "managed_config_bundle_loader_for_service"]

(* cloud-config/src/bundle_loader.rs: fn chatgpt_config_bundle_loader *)
let chatgpt_config_bundle_loader ~auth_manager:auth_manager ~chatgpt_base_url:chatgpt_base_url ~codex_home:codex_home ~http_client_factory:http_client_factory () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"chatgpt_config_bundle_loader" ~params:[("auth_manager", auth_manager); ("chatgpt_base_url", chatgpt_base_url); ("codex_home", codex_home); ("http_client_factory", http_client_factory)] ~literals:[] ~numbers:[] ~calls:["new"; "into"; "let"; "managed_config_bundle_loader_for_service"]

(* cloud-config/src/bundle_loader.rs: fn managed_config_bundle_loader_for_service *)
let managed_config_bundle_loader_for_service ~service:service () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"managed_config_bundle_loader_for_service" ~params:[("service", service)] ~literals:[] ~numbers:[] ~calls:["new"; "clone"; "spawn"; "get_latest"; "refresh_cache_in_background"; "abort_handle"; "from_getter"; "with_ema_policy_snapshots"; "get_latest_snapshot"]

(* cloud-config/src/bundle_loader.rs: fn chatgpt_config_bundle_loader_for_storage *)
let chatgpt_config_bundle_loader_for_storage ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"chatgpt_config_bundle_loader_for_storage" ~params:[("auth_config", auth_config); ("enable_codex_api_key_env", enable_codex_api_key_env)] ~literals:[] ~numbers:[] ~calls:["chatgpt_config_bundle_service_for_storage"; "let"; "managed_config_bundle_loader_for_service"]

(* cloud-config/src/bundle_loader.rs: fn chatgpt_config_bundle_loader_for_storage_without_cache *)
let chatgpt_config_bundle_loader_for_storage_without_cache ~auth_config:auth_config ~enable_codex_api_key_env:enable_codex_api_key_env () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/bundle_loader.rs" ~name:"chatgpt_config_bundle_loader_for_storage_without_cache" ~params:[("auth_config", auth_config); ("enable_codex_api_key_env", enable_codex_api_key_env)] ~literals:[] ~numbers:[] ~calls:["new"; "chatgpt_config_bundle_service_for_storage"; "without_cache"; "from_getter"; "clone"; "load_startup_bundle_with_timeout"]

(* cloud-config/src/config_server.rs: fn config_server_bundle_loader *)
let config_server_bundle_loader ~config:config ~codex_home:codex_home ~routes:routes ~previous:previous () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/config_server.rs" ~name:"config_server_bundle_loader" ~params:[("config", config); ("codex_home", codex_home); ("routes", routes); ("previous", previous)] ~literals:[] ~numbers:[] ~calls:["create_config_server_service"; "let"; "managed_config_bundle_loader_for_service"; "with_config_server_resolution"; "config_server_loader_after_failure"; "clone"; "with_config_server"]

(* cloud-config/src/config_server.rs: fn ensure_config_server_login *)
let ensure_config_server_login ~auth:auth ~requirements:requirements ~select_method:select_method () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/config_server.rs" ~name:"ensure_config_server_login" ~params:[("auth", auth); ("requirements", requirements); ("select_method", select_method)] ~literals:[] ~numbers:[] ~calls:["let"; "create_config_server_service"; "map_err"; "ensure_login"]

(* cloud-config/src/config_server.rs: fn login_to_config_server *)
let login_to_config_server ~auth:auth ~config:config ~method_:method_ ~before_fetch:before_fetch () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/config_server.rs" ~name:"login_to_config_server" ~params:[("auth", auth); ("config", config); ("method_", method_); ("before_fetch", before_fetch)] ~literals:[] ~numbers:[] ~calls:["let"; "create_config_server_service"; "map_err"; "clone"; "login"; "before_fetch"; "apply_policy"; "with_config_server_resolution"]

(* cloud-config/src/config_server.rs: fn anonymous_config_server_bundle_loader *)
let anonymous_config_server_bundle_loader ~config:config ~codex_home:codex_home ~routes:routes () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/config_server.rs" ~name:"anonymous_config_server_bundle_loader" ~params:[("config", config); ("codex_home", codex_home); ("routes", routes)] ~literals:["Git cannot verify Codex workspace policy using a protected login"] ~numbers:[] ~calls:["resolve_config_server"; "is_some"; "other"; "config_server_service"; "map_err"; "let"; "managed_config_bundle_loader_for_service"; "with_config_server"; "clone"]

(* cloud-config/src/config_server.rs: fn config_server_auth_manager *)
let config_server_auth_manager ~service_config:service_config ~codex_home:codex_home ~routes:routes ~previous:previous () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/config_server.rs" ~name:"config_server_auth_manager" ~params:[("service_config", service_config); ("codex_home", codex_home); ("routes", routes); ("previous", previous)] ~literals:[] ~numbers:[] ~calls:["resolve_config_server"; "config_server_http_client_factory"; "oauth_session_manager"; "explicit_oauth"]

(* cloud-config/src/config_source.rs: trait BundleSource *)
let bundle_source_methods = [ "begin_fetch"; "auth"; "identity"; "get_bundle"; "recover_auth"; "cache_namespace" ]
type bundle_source = { bundle_source_call : string -> Codex_json.t -> Codex_json.t }

(* cloud-config/src/metrics.rs: fn emit_fetch_attempt_metric *)
let emit_fetch_attempt_metric ~trigger:trigger ~attempt:attempt ~outcome:outcome ~status_code:status_code () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/metrics.rs" ~name:"emit_fetch_attempt_metric" ~params:[("trigger", trigger); ("attempt", attempt); ("outcome", outcome); ("status_code", status_code)] ~literals:["trigger"; "attempt"; "outcome"; "status_code"] ~numbers:[] ~calls:["to_string"; "status_code_tag"; "emit_metric"]

(* cloud-config/src/metrics.rs: fn emit_fetch_final_metric *)
let emit_fetch_final_metric ~trigger:trigger ~outcome:outcome ~reason:reason ~attempt_count:attempt_count ~status_code:status_code ~bundle:bundle () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/metrics.rs" ~name:"emit_fetch_final_metric" ~params:[("trigger", trigger); ("outcome", outcome); ("reason", reason); ("attempt_count", attempt_count); ("status_code", status_code); ("bundle", bundle)] ~literals:["trigger"; "outcome"; "reason"; "attempt_count"; "status_code"; "bundle_shape"] ~numbers:[] ~calls:["to_string"; "status_code_tag"; "emit_metric"; "bundle_shape_tag"]

(* cloud-config/src/metrics.rs: fn emit_load_metric *)
let emit_load_metric ~trigger:trigger ~outcome:outcome ~bundle:bundle () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/metrics.rs" ~name:"emit_load_metric" ~params:[("trigger", trigger); ("outcome", outcome); ("bundle", bundle)] ~literals:["trigger"; "outcome"; "bundle_shape"] ~numbers:[] ~calls:["emit_metric"; "to_string"; "bundle_shape_tag"]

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
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/service.rs" ~name:"from_source" ~params:[("source", source); ("codex_home", codex_home); ("timeout", timeout)] ~literals:["/"] ~numbers:[] ~calls:["resolve_path_against_base"; "cache_namespace"; "for_source"; "clone"; "new"; "default"]

(* cloud-config/src/service.rs: fn get_latest *)
let get_latest  () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/service.rs" ~name:"get_latest" ~params:[] ~literals:[] ~numbers:[] ~calls:["get_latest_snapshot"]

(* cloud-config/src/service.rs: fn get_latest_snapshot *)
let get_latest_snapshot  () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/service.rs" ~name:"get_latest_snapshot" ~params:[] ~literals:[] ~numbers:[] ~calls:["latest_snapshot"; "lock"; "clone"]

(* cloud-config/src/service.rs: fn load_startup_bundle_with_timeout *)
let load_startup_bundle_with_timeout  () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/service.rs" ~name:"load_startup_bundle_with_timeout" ~params:[] ~literals:["codex.cloud_config_bundle.fetch.duration_ms"; "Timed out waiting for cloud config bundle after {}s"; "startup"; "error"; "timed out waiting for cloud config bundle after {}s"; "Cloud config bundle load completed"; "success"; "Cloud config bundle load completed (none)"] ~numbers:[] ~calls:["start_global_timer"; "now"; "timeout"; "load_startup_bundle"; "inspect_err"; "as_secs"; "emit_load_metric"; "map_err"; "new"; "as_ref"; "elapsed"; "as_millis"]

(* cloud-config/src/service.rs: fn refresh_cache_in_background *)
let refresh_cache_in_background  () =
  Codex_provider_surface_semantics.apply ~crate:"cloud-config" ~file:"cloud-config/src/service.rs" ~name:"refresh_cache_in_background" ~params:[] ~literals:["Timed out refreshing cloud config bundle cache from remote; keeping existing cache"; "refresh"; "error"; "timed out refreshing cloud config bundle"] ~numbers:[] ~calls:["get"; "lock"; "code"; "sleep"; "timeout"; "refresh_cache_once"; "emit_load_metric"; "publish_refresh_result"; "new"]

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
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/app_tool_policy.rs" ~name:"apps_config_from_layer_stack" ~params:[("config_layer_stack", config_layer_stack)] ~literals:["apps"; "_default"; "enabled"] ~numbers:[] ~calls:["effective_config"; "apps_config_overlays"; "is_empty"; "default"; "for"; "merge_toml_values"; "get"; "and_then"; "as_table_mut"; "is_none"; "entry"; "or_insert"]

(* connectors/src/connector_runtime/catalog_persistence.rs: type AppsCatalogLoad *)
type apps_catalog_load = Codex_json.t

(* connectors/src/connector_runtime/mod.rs: trait ConnectorRuntimePayload *)
let connector_runtime_payload_methods : string list = []
type connector_runtime_payload = { connector_runtime_payload_call : string -> Codex_json.t -> Codex_json.t }

(* connectors/src/connector_runtime/mod.rs: fn shared_tool_list_meta *)
let shared_tool_list_meta  () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/mod.rs" ~name:"shared_tool_list_meta" ~params:[] ~literals:[] ~numbers:[] ~calls:["as_ref"; "map"]

(* connectors/src/connector_runtime/mod.rs: fn shared_tools *)
let shared_tools  () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/connector_runtime/mod.rs" ~name:"shared_tools" ~params:[] ~literals:[] ~numbers:[] ~calls:["clone"]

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
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/snapshot.rs" ~name:"from_plugin_capability_summaries" ~params:[("summaries", summaries)] ~literals:[] ~numbers:[] ~calls:["from_plugin_sources"; "iter"; "map"; "new"]

(* connectors/src/snapshot.rs: fn disabled_connector_ids *)
let disabled_connector_ids  () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/snapshot.rs" ~name:"disabled_connector_ids" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* connectors/src/snapshot.rs: fn plugin_display_names_for_connector_id *)
let plugin_display_names_for_connector_id ~connector_id:connector_id () =
  Codex_provider_surface_semantics.apply ~crate:"connectors" ~file:"connectors/src/snapshot.rs" ~name:"plugin_display_names_for_connector_id" ~params:[("connector_id", connector_id)] ~literals:[] ~numbers:[] ~calls:["get"; "map"; "unwrap_or_default"]

(* realtime-webrtc/src/client.rs: fn begin_audio_controls *)
let begin_audio_controls ~controls:controls () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/client.rs" ~name:"begin_audio_controls" ~params:[("controls", controls)] ~literals:["voice helper input unavailable"; "unexpected voice helper response"] ~numbers:[] ~calls:["writer_sender"; "try_send"; "encode_frame"; "map_err"; "now"; "timeout_at"; "next_response"]

(* realtime-webrtc/src/protocol.rs: fn into_sdp *)
let into_sdp  () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/protocol.rs" ~name:"into_sdp" ~params:[] ~literals:[] ~numbers:["0"] ~calls:[]

(* realtime-webrtc/src/session.rs: struct RealtimeWebrtcSessionHandle *)
type realtime_webrtc_session_handle = Codex_json.t

(* realtime-webrtc/src/session.rs: fn set_microphone_muted *)
let set_microphone_muted ~muted:muted () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/session.rs" ~name:"set_microphone_muted" ~params:[("muted", muted)] ~literals:[] ~numbers:["0"] ~calls:["lock"; "unwrap_or_else"; "send"]

(* realtime-webrtc/src/session.rs: fn set_speaker_suppressed *)
let set_speaker_suppressed ~suppressed:suppressed () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/session.rs" ~name:"set_speaker_suppressed" ~params:[("suppressed", suppressed)] ~literals:[] ~numbers:["0"] ~calls:["lock"; "unwrap_or_else"; "send"]

(* realtime-webrtc/src/session.rs: fn apply_answer_sdp_with_bootstrap *)
let apply_answer_sdp_with_bootstrap ~answer:answer ~bootstrap:bootstrap () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/session.rs" ~name:"apply_answer_sdp_with_bootstrap" ~params:[("answer", answer); ("bootstrap", bootstrap)] ~literals:[] ~numbers:[] ~calls:["try_from"; "map_err"; "submit_answer"]

(* realtime-webrtc/src/session.rs: fn take_microphone_peak *)
let take_microphone_peak  () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/session.rs" ~name:"take_microphone_peak" ~params:[] ~literals:[] ~numbers:["0"] ~calls:["swap"]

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
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/incoming.rs" ~name:"rtp_registry" ~params:[("receive", receive)] ~literals:[] ~numbers:[] ~calls:["new"; "with"]

(* voice-host/src/incoming.rs: fn into_registry *)
let into_registry  () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/incoming.rs" ~name:"into_registry" ~params:[] ~literals:[] ~numbers:[] ~calls:["rtp_registry"; "receive"]

(* voice-host/src/playback.rs: struct PlaybackWriter *)
type playback_writer = {
  playback_writer_state : Codex_json.t;
  playback_writer_epoch : int64;
}

(* voice-host/src/playback.rs: fn fail_if_current *)
let fail_if_current  () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/playback.rs" ~name:"fail_if_current" ~params:[] ~literals:[] ~numbers:[] ~calls:["lock"; "unwrap_or_else"; "load"; "store"]

(* voice-host/src/transport.rs: fn apply_answer_with_bootstrap *)
let apply_answer_with_bootstrap ~sdp:sdp ~bootstrap:bootstrap () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/transport.rs" ~name:"apply_answer_with_bootstrap" ~params:[("sdp", sdp); ("bootstrap", bootstrap)] ~literals:[] ~numbers:[] ~calls:["apply_answer"; "send_call_bootstrap"]

(* runtime-agent-instance/src/auth.rs: fn auth_owner *)
let auth_owner  () =
  Codex_provider_surface_semantics.apply ~crate:"runtime-agent-instance" ~file:"runtime-agent-instance/src/auth.rs" ~name:"auth_owner" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* runtime-agent-instance/src/auth.rs: fn into_auth_provider *)
let into_auth_provider ~mode:mode () =
  Codex_provider_surface_semantics.apply ~crate:"runtime-agent-instance" ~file:"runtime-agent-instance/src/auth.rs" ~name:"into_auth_provider" ~params:[("mode", mode)] ~literals:[] ~numbers:[] ~calls:["new"]

(* runtime-agent-instance/src/binding.rs: struct RuntimeAuthBinding *)
type runtime_auth_binding = {
  runtime_auth_binding_credentials : Codex_json.t;
  runtime_auth_binding_registration : Codex_json.t;
  runtime_auth_binding_metadata : Codex_json.t;
  runtime_auth_binding_state : Codex_json.t;
}

(* runtime-agent-instance/src/binding.rs: fn uses_credentials *)
let uses_credentials ~credentials:credentials () =
  Codex_provider_surface_semantics.apply ~crate:"runtime-agent-instance" ~file:"runtime-agent-instance/src/binding.rs" ~name:"uses_credentials" ~params:[("credentials", credentials)] ~literals:[] ~numbers:[] ~calls:["ptr_eq"]

(* runtime-agent-instance/src/binding.rs: fn auth_with_selection *)
let auth_with_selection ~selection:selection () =
  Codex_provider_surface_semantics.apply ~crate:"runtime-agent-instance" ~file:"runtime-agent-instance/src/binding.rs" ~name:"auth_with_selection" ~params:[("selection", selection)] ~literals:[] ~numbers:[] ~calls:["select_auth"]

(* runtime-agent-instance/src/lib.rs: type RuntimeAuthSlot *)
type runtime_auth_slot = Codex_json.t

(* runtime-agent-instance/src/manager.rs: struct RuntimeAuthManager *)
type runtime_auth_manager = {
  runtime_auth_manager_login : Codex_json.t;
  runtime_auth_manager_registrations : Codex_json.t;
}

(* runtime-agent-instance/src/manager.rs: fn for_chatgpt *)
let for_chatgpt ~credentials:credentials ~installation_id:installation_id ~base_url:base_url ~metadata:metadata () =
  Codex_provider_surface_semantics.apply ~crate:"runtime-agent-instance" ~file:"runtime-agent-instance/src/manager.rs" ~name:"for_chatgpt" ~params:[("credentials", credentials); ("installation_id", installation_id); ("base_url", base_url); ("metadata", metadata)] ~literals:[] ~numbers:[] ~calls:["from_registration"]

(* runtime-agent-instance/src/manager.rs: fn for_codex_with_role *)
let for_codex_with_role ~credentials:credentials ~chatgpt_base_url:chatgpt_base_url ~installation_id:installation_id ~role:role () =
  Codex_provider_surface_semantics.apply ~crate:"runtime-agent-instance" ~file:"runtime-agent-instance/src/manager.rs" ~name:"for_codex_with_role" ~params:[("credentials", credentials); ("chatgpt_base_url", chatgpt_base_url); ("installation_id", installation_id); ("role", role)] ~literals:["codex"; "CARGO_PKG_VERSION"] ~numbers:[] ~calls:["for_chatgpt"; "to_owned"; "to_string"]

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
  Codex_provider_surface_semantics.apply ~crate:"install-context" ~file:"install-context/src/lib.rs" ~name:"matches_executable_stamp" ~params:[("path", path)] ~literals:[] ~numbers:[] ~calls:["executable_stamp"]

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
