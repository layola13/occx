(* Provider surface completion: upstream pub items in
   backend-client, chatgpt, ollama, lmstudio, secrets, workload-identity, agent-identity, responses-api-proxy whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24). *)

(* backend-client/src/client.rs: fn from_base_url *)
let from_base_url ~base_url:base_url () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"from_base_url" ~params:[("base_url", base_url)] ~literals:["/backend-api"] ~numbers:[] ~calls:["contains"]

(* backend-client/src/client.rs: fn from_auth_with_runtime_without_redirects *)
let from_auth_with_runtime_without_redirects ~base_url:base_url ~auth:auth ~http_client_factory:http_client_factory ~runtime:runtime ~headers:headers () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"from_auth_with_runtime_without_redirects" ~params:[("base_url", base_url); ("auth", auth); ("http_client_factory", http_client_factory); ("runtime", runtime); ("headers", headers)] ~literals:[] ~numbers:[] ~calls:["into"; "runtime_auth_for_url"; "from_auth_with_selected_runtime"]

(* backend-client/src/client.rs: fn get_rate_limits_many *)
let get_rate_limits_many  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"get_rate_limits_many" ~params:[] ~literals:[] ~numbers:[] ~calls:["get_rate_limits_with_reset_credits"]

(* backend-client/src/client.rs: fn get_voice_settings *)
let get_voice_settings ~spoken_language:spoken_language () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"get_voice_settings" ~params:[("spoken_language", spoken_language)] ~literals:["voice_mode"; "wingman"; "spoken_language"; "settings/voices"] ~numbers:[] ~calls:["push"; "voice_settings_request"; "json"; "map_err"]

(* backend-client/src/client.rs: fn get_accounts_check *)
let get_accounts_check  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"get_accounts_check" ~params:[] ~literals:["Invalid accounts response."] ~numbers:[] ~calls:["let"; "exec_bootstrap_get"; "from_str"; "map_err"]

(* backend-client/src/client.rs: fn get_token_usage_profile *)
let get_token_usage_profile  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"get_token_usage_profile" ~params:[] ~literals:["GET"] ~numbers:[] ~calls:["token_usage_profile_url"; "request"; "headers"; "let"; "exec_request"; "decode_json"]

(* backend-client/src/client.rs: fn get_config_bundle *)
let get_config_bundle  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"get_config_bundle" ~params:[] ~literals:[] ~numbers:[] ~calls:["config_bundle_url"; "let"; "exec_bootstrap_get"; "map_err"]

(* backend-client/src/client.rs: fn get_user_settings *)
let get_user_settings  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"get_user_settings" ~params:[] ~literals:["no-cache, no-store"; "GET"] ~numbers:[] ~calls:["user_settings_url"; "request"; "headers"; "header"; "from_static"; "let"; "exec_request_detailed"; "map_err"]

(* backend-client/src/client.rs: fn list_workspace_messages *)
let list_workspace_messages  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client.rs" ~name:"list_workspace_messages" ~params:[] ~literals:["no-store"; "GET"] ~numbers:[] ~calls:["workspace_messages_url"; "request"; "headers"; "header"; "from_static"; "let"; "exec_request_detailed"; "map_err"]

(* backend-client/src/client/analytics.rs: fn get_account_analytics *)
let get_account_analytics ~report:report ~start_date:start_date ~end_date:end_date () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/analytics.rs" ~name:"get_account_analytics" ~params:[("report", report); ("start_date", start_date); ("end_date", end_date)] ~literals:["usage/daily-token-usage-breakdown"; "usage/credit-usage-events"; "usage/daily-workspace-user-token-usage-breakdown"; "usage/daily-workspace-user-credit-usage"; "analytics/daily-workspace-usage-counts"; "analytics/daily-plugin-usage-metrics"; "analytics/daily-skill-usage-metrics"; "api/codex"; "wham"; "start_date"; "end_date"; "breakdown"] ~numbers:[] ~calls:["parse"; "map_err"; "query_pairs_mut"; "append_pair"; "to_string"; "request"; "as_str"; "headers"; "let"; "exec_request_detailed"; "from_str"; "map"]

(* backend-client/src/client/chatgpt_turn_cost.rs: struct ChatgptThreadTurnCosts *)
type chatgpt_thread_turn_costs = {
  chatgpt_thread_turn_costs_thread_id : string;
  chatgpt_thread_turn_costs_turns : Codex_json.t list;
}

(* backend-client/src/client/chatgpt_turn_cost.rs: fn query_chatgpt_turn_costs *)
let query_chatgpt_turn_costs ~threads:threads () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/chatgpt_turn_cost.rs" ~name:"query_chatgpt_turn_costs" ~params:[("threads", threads)] ~literals:["POST"] ~numbers:[] ~calls:["request"; "headers"; "json"; "iter"; "map"; "collect"; "let"; "exec_request_detailed"; "decode_json"; "map_err"]

(* backend-client/src/client/gateway_organization_messages.rs: fn get_gateway_organization_messages *)
let get_gateway_organization_messages  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/gateway_organization_messages.rs" ~name:"get_gateway_organization_messages" ~params:[] ~literals:["A management gateway must be configured"; "no-store"; "GET"] ~numbers:[] ~calls:["as_ref"; "ok_or_else"; "trim_end_matches"; "request"; "headers"; "header"; "from_static"; "let"; "exec_request_detailed"; "decode_json"; "map_err"]

(* backend-client/src/client/plan_history.rs: fn get_plan_limit_history *)
let get_plan_limit_history  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/plan_history.rs" ~name:"get_plan_limit_history" ~params:[] ~literals:["api/codex"; "wham"; "GET"; "Invalid plan history response."] ~numbers:["7"; "404"] ~calls:["request"; "headers"; "let"; "exec_request_detailed"; "status"; "is_some_and"; "as_u16"; "from_str"; "map"; "map_err"]

(* backend-client/src/client/profile.rs: struct ProfileIdentity *)
type profile_identity = {
  profile_identity_display_name : string option;
  profile_identity_username : string option;
}

(* backend-client/src/client/profile.rs: struct ProfileMetadata *)
type profile_metadata = {
  profile_metadata_stats_as_of : string option;
  profile_metadata_stats_error : string option;
}

(* backend-client/src/client/profile.rs: struct ProfileStats *)
type profile_stats = {
  profile_stats_tokens : Codex_json.t;
  profile_stats_fast_mode_usage_percentage : Codex_json.t option;
  profile_stats_most_used_reasoning_effort : string option;
  profile_stats_most_used_reasoning_effort_percentage : Codex_json.t option;
  profile_stats_unique_skills_used : int64 option;
  profile_stats_total_skills_used : int64 option;
  profile_stats_total_threads : int64 option;
  profile_stats_top_invocations : Codex_json.t list option;
}

(* backend-client/src/client/profile.rs: fn get_account_profile *)
let get_account_profile  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/profile.rs" ~name:"get_account_profile" ~params:[] ~literals:["GET"; "Invalid account profile response."] ~numbers:[] ~calls:["token_usage_profile_url"; "request"; "headers"; "let"; "exec_request_detailed"; "from_str"; "map_err"]

(* backend-client/src/client/rate_limit_resets.rs: fn get_rate_limits_with_reset_credits *)
let get_rate_limits_with_reset_credits  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/rate_limit_resets.rs" ~name:"get_rate_limits_with_reset_credits" ~params:[] ~literals:[] ~numbers:[] ~calls:["get_rate_limits_for_usage"]

(* backend-client/src/client/rate_limit_resets.rs: fn get_rate_limits_with_luna_reserve *)
let get_rate_limits_with_luna_reserve  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/rate_limit_resets.rs" ~name:"get_rate_limits_with_luna_reserve" ~params:[] ~literals:[] ~numbers:[] ~calls:["get_rate_limits_for_usage"]

(* backend-client/src/client/rate_limit_resets.rs: fn list_rate_limit_reset_credits *)
let list_rate_limit_reset_credits  () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/rate_limit_resets.rs" ~name:"list_rate_limit_reset_credits" ~params:[] ~literals:["GET"] ~numbers:[] ~calls:["rate_limit_reset_credits_url"; "request"; "headers"; "let"; "exec_request"; "decode_json"]

(* backend-client/src/client/rate_limit_resets.rs: fn consume_rate_limit_reset_credit *)
let consume_rate_limit_reset_credit ~redeem_request_id:redeem_request_id () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/rate_limit_resets.rs" ~name:"consume_rate_limit_reset_credit" ~params:[("redeem_request_id", redeem_request_id)] ~literals:[] ~numbers:[] ~calls:["consume_rate_limit_reset_credit_request"]

(* backend-client/src/client/rate_limit_resets.rs: fn consume_rate_limit_reset_credit_by_id *)
let consume_rate_limit_reset_credit_by_id ~redeem_request_id:redeem_request_id ~credit_id:credit_id () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/rate_limit_resets.rs" ~name:"consume_rate_limit_reset_credit_by_id" ~params:[("redeem_request_id", redeem_request_id); ("credit_id", credit_id)] ~literals:[] ~numbers:[] ~calls:["consume_rate_limit_reset_credit_request"]

(* backend-client/src/client/task_usage.rs: struct TaskUsageResponse *)
type task_usage_response = {
  task_usage_response_data_as_of : string option;
  task_usage_response_threads : Codex_json.t list;
}

(* backend-client/src/client/task_usage.rs: fn get_task_usage *)
let get_task_usage ~threads:threads () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/task_usage.rs" ~name:"get_task_usage" ~params:[("threads", threads)] ~literals:["Expected at most 100 disjoint tasks and 1,000 thread IDs."; "api/codex"; "wham"; "POST"; "Invalid task usage response."] ~numbers:["100"; "512"; "1000"; "1"; "000"] ~calls:["new"; "is_empty"; "len"; "iter"; "any"; "once"; "chain"; "trim"; "insert"; "as_str"; "derive"; "request"]

(* backend-client/src/client/thread_usage.rs: struct ThreadUsageBreakdownGroup *)
type thread_usage_breakdown_group = {
  thread_usage_breakdown_group_model : string option;
  thread_usage_breakdown_group_reasoning_effort : string option;
  thread_usage_breakdown_group_speed : string option;
  thread_usage_breakdown_group_estimated_usage_credits_micros : int64;
  thread_usage_breakdown_group_native_usage_usd_micros : int64 option;
  thread_usage_breakdown_group_net_new_input_tokens : int64 option;
  thread_usage_breakdown_group_cached_input_tokens : int64 option;
  thread_usage_breakdown_group_input_tokens : int64 option;
  thread_usage_breakdown_group_output_tokens : int64 option;
  thread_usage_breakdown_group_total_tokens : int64 option;
}

(* backend-client/src/client/thread_usage.rs: fn get_threads_usage *)
let get_threads_usage ~thread_ids:thread_ids () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/thread_usage.rs" ~name:"get_threads_usage" ~params:[("thread_ids", thread_ids)] ~literals:["expected 1 100 distinct thread IDs"; "application/json"; "POST"; "Invalid thread usage response."; "thread usage returned unexpected threads"] ~numbers:["100"; "1"] ~calls:["iter"; "copied"; "collect"; "is_empty"; "len"; "from"; "thread_usage_url"; "request"; "headers"; "header"; "from_static"; "json"]

(* backend-client/src/client/turn_usage.rs: fn query_api_key_turn_costs *)
let query_api_key_turn_costs ~turn_ids:turn_ids ~provider_headers:provider_headers () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/turn_usage.rs" ~name:"query_api_key_turn_costs" ~params:[("turn_ids", turn_ids); ("provider_headers", provider_headers)] ~literals:["chatgpt.com"; "chat.openai.com"; "api.chatgpt.com"; "chatgpt-staging.com"; "api.chatgpt-staging.com"; "/v1/analytics/codex/turn-costs"] ~numbers:[] ~calls:["parse"; "map_err"; "into"; "host_str"; "set_host"; "set_path"; "set_query"; "set_fragment"; "iter"; "filter"; "any"; "as_str"]

(* backend-client/src/client/turn_usage.rs: fn query_api_key_turn_costs_at *)
let query_api_key_turn_costs_at ~url:url ~turn_ids:turn_ids ~provider_headers:provider_headers () =
  Codex_provider_surface_semantics.apply ~crate:"backend-client" ~file:"backend-client/src/client/turn_usage.rs" ~name:"query_api_key_turn_costs_at" ~params:[("url", url); ("turn_ids", turn_ids); ("provider_headers", provider_headers)] ~literals:["application/json"; "POST"] ~numbers:[] ~calls:["headers_with"; "clone"; "request"; "headers"; "header"; "from_static"; "json"; "let"; "exec_request_detailed"; "decode_json"; "map_err"]

(* backend-client/src/types.rs: struct RateLimitResetCreditsSummary *)
type rate_limit_reset_credits_summary = {
  rate_limit_reset_credits_summary_available_count : int64;
}

(* backend-client/src/types.rs: struct RateLimitResetCreditsDetails *)
type rate_limit_reset_credits_details = {
  rate_limit_reset_credits_details_credits : Codex_json.t list;
  rate_limit_reset_credits_details_available_count : int64;
}

(* backend-client/src/types.rs: struct RateLimitResetCreditDetails *)
type rate_limit_reset_credit_details = {
  rate_limit_reset_credit_details_id : string;
  rate_limit_reset_credit_details_reset_type : string;
  rate_limit_reset_credit_details_status : string;
  rate_limit_reset_credit_details_granted_at : string;
  rate_limit_reset_credit_details_expires_at : string option;
  rate_limit_reset_credit_details_title : string option;
  rate_limit_reset_credit_details_description : string option;
}

(* backend-client/src/types.rs: struct RateLimitStatusWithResetCredits *)
type rate_limit_status_with_reset_credits = {
  rate_limit_status_with_reset_credits_rate_limits : Codex_json.t;
  rate_limit_status_with_reset_credits_additional_rate_limits : Codex_json.t list option;
  rate_limit_status_with_reset_credits_rate_limit_reset_credits : Codex_json.t option;
  rate_limit_status_with_reset_credits_account_id : string option;
  rate_limit_status_with_reset_credits_user_id : string option;
  rate_limit_status_with_reset_credits_rate_limit_upsell : Codex_json.t option;
}

(* backend-client/src/types.rs: struct AdditionalRateLimitWithNormalModel *)
type additional_rate_limit_with_normal_model = {
  additional_rate_limit_with_normal_model_details : Codex_json.t;
  additional_rate_limit_with_normal_model_normal_model_slug : string option;
}

(* backend-client/src/types.rs: struct CodexWorkspaceMessagesResponse *)
type codex_workspace_messages_response = {
  codex_workspace_messages_response_messages : Codex_json.t list;
}

(* backend-client/src/types.rs: struct CodexWorkspaceMessage *)
type codex_workspace_message = {
  codex_workspace_message_message_id : string;
  codex_workspace_message_message_type : Codex_json.t;
  codex_workspace_message_message_body : string;
  codex_workspace_message_created_at : string option;
  codex_workspace_message_archived_at : string option;
}

(* backend-client/src/types.rs: enum ConsumeRateLimitResetCreditCode *)
type consume_rate_limit_reset_credit_code =
  | Consume_rate_limit_reset_credit_code_Reset of Codex_json.t
  | Consume_rate_limit_reset_credit_code_NothingToReset of Codex_json.t
  | Consume_rate_limit_reset_credit_code_NoCredit of Codex_json.t
  | Consume_rate_limit_reset_credit_code_AlreadyRedeemed of Codex_json.t

(* backend-client/src/types.rs: struct ConsumeRateLimitResetCreditResponse *)
type consume_rate_limit_reset_credit_response = {
  consume_rate_limit_reset_credit_response_code : Codex_json.t;
  consume_rate_limit_reset_credit_response_windows_reset : int64;
}

(* backend-client/src/types.rs: enum CodexWorkspaceMessageType *)
type codex_workspace_message_type =
  | Codex_workspace_message_type_Headline of Codex_json.t
  | Codex_workspace_message_type_Announcement of Codex_json.t
  | Codex_workspace_message_type_Unknown of Codex_json.t

(* backend-client/src/types.rs: struct AccountsCheckResponse *)
type accounts_check_response = {
  accounts_check_response_inventory_complete : bool;
  accounts_check_response_accounts : Codex_json.t list;
  accounts_check_response_account_ordering : string list;
  accounts_check_response_default_account_id : string option;
}

(* backend-client/src/types.rs: struct TokenUsageProfileStats *)
type token_usage_profile_stats = {
  token_usage_profile_stats_lifetime_tokens : int64 option;
  token_usage_profile_stats_peak_daily_tokens : int64 option;
  token_usage_profile_stats_longest_running_turn_sec : int64 option;
  token_usage_profile_stats_current_streak_days : int64 option;
  token_usage_profile_stats_longest_streak_days : int64 option;
  token_usage_profile_stats_daily_usage_buckets : Codex_json.t list option;
}

(* backend-client/src/types.rs: struct TokenUsageProfileDailyBucket *)
type token_usage_profile_daily_bucket = {
  token_usage_profile_daily_bucket_start_date : string;
  token_usage_profile_daily_bucket_tokens : int64;
}

(* chatgpt/src/chatgpt_client.rs: fn chatgpt_get_request_with_timeout *)
let chatgpt_get_request_with_timeout ~config:config ~auth:auth ~runtime:runtime ~path:path ~timeout:timeout () =
  Codex_provider_surface_semantics.apply ~crate:"chatgpt" ~file:"chatgpt/src/chatgpt_client.rs" ~name:"chatgpt_get_request_with_timeout" ~params:[("config", config); ("auth", auth); ("runtime", runtime); ("path", path); ("timeout", timeout)] ~literals:["ChatGPT backend requests require Codex backend auth"; "ChatGPT account ID not available, please re-run `codex login`"; "Content-Type"; "application/json"; "Failed to send request"; "Failed to parse JSON response"; "Request failed with status {status}: {body}"] ~numbers:[] ~calls:["uses_codex_backend"; "get_account_id"; "is_some"; "trim_end_matches"; "trim_start_matches"; "let"; "prepare_client_auth"; "get"; "headers"; "default_headers"; "apply_auth_headers"; "default"]

(* chatgpt/src/chatgpt_client.rs: fn chatgpt_post_request_with_timeout *)
let chatgpt_post_request_with_timeout ~config:config ~auth:auth ~path:path ~body:body ~timeout:timeout ~product_sku:product_sku ~runtime:runtime () =
  Codex_provider_surface_semantics.apply ~crate:"chatgpt" ~file:"chatgpt/src/chatgpt_client.rs" ~name:"chatgpt_post_request_with_timeout" ~params:[("config", config); ("auth", auth); ("path", path); ("body", body); ("timeout", timeout); ("product_sku", product_sku); ("runtime", runtime)] ~literals:["ChatGPT backend requests require Codex backend auth"; "ChatGPT account ID not available, please re-run codex login"; "Content-Type"; "application/json"; "Failed to send request"; "Failed to parse JSON response"; "Request failed with status {status}: {body}"] ~numbers:[] ~calls:["uses_codex_backend"; "get_account_id"; "is_some"; "trim_end_matches"; "trim_start_matches"; "let"; "prepare_client_auth"; "post"; "headers"; "default_headers"; "apply_auth_headers"; "default"]

(* chatgpt/src/connectors.rs: struct ConnectorMetadataReadResult *)
type connector_metadata_read_result = {
  connector_metadata_read_result_apps : Codex_json.t list;
  connector_metadata_read_result_missing_app_ids : string list;
}

(* ollama/src/line_buffer.rs: fn extend_from_slice *)
let extend_from_slice ~bytes:bytes () =
  Codex_provider_surface_semantics.apply ~crate:"ollama" ~file:"ollama/src/line_buffer.rs" ~name:"extend_from_slice" ~params:[("bytes", bytes)] ~literals:[] ~numbers:[] ~calls:["extend_from_slice"]

(* ollama/src/pull.rs: trait PullProgressReporter *)
let pull_progress_reporter_methods = [ "on_event" ]
type pull_progress_reporter = { pull_progress_reporter_call : string -> Codex_json.t -> Codex_json.t }

(* lmstudio/src/client.rs: struct LMStudioClient *)
type lm_studio_client = {
  lm_studio_client_client : Codex_json.t;
  lm_studio_client_base_url : string;
}

(* secrets/src/lib.rs: struct SecretListEntry *)
type secret_list_entry = {
  secret_list_entry_scope : Codex_json.t;
  secret_list_entry_name : Codex_json.t;
}

(* secrets/src/lib.rs: struct SecretsManager *)
type secrets_manager = {
  secrets_manager_backend : Codex_json.t;
}

(* secrets/src/lib.rs: fn new_with_keyring_store *)
let new_with_keyring_store ~codex_home:codex_home ~backend_kind:backend_kind ~keyring_store:keyring_store () =
  Codex_provider_surface_semantics.apply ~crate:"secrets" ~file:"secrets/src/lib.rs" ~name:"new_with_keyring_store" ~params:[("codex_home", codex_home); ("backend_kind", backend_kind); ("keyring_store", keyring_store)] ~literals:[] ~numbers:[] ~calls:["new"]

(* secrets/src/lib.rs: fn new_with_keyring_store_and_namespace *)
let new_with_keyring_store_and_namespace ~codex_home:codex_home ~backend_kind:backend_kind ~keyring_store:keyring_store ~namespace:namespace () =
  Codex_provider_surface_semantics.apply ~crate:"secrets" ~file:"secrets/src/lib.rs" ~name:"new_with_keyring_store_and_namespace" ~params:[("codex_home", codex_home); ("backend_kind", backend_kind); ("keyring_store", keyring_store); ("namespace", namespace)] ~literals:[] ~numbers:[] ~calls:["new"; "new_with_namespace"]

(* secrets/src/sanitizer.rs: fn redact_command_history *)
let redact_command_history ~text:text () =
  Codex_provider_surface_semantics.apply ~crate:"secrets" ~file:"secrets/src/sanitizer.rs" ~name:"redact_command_history" ~params:[("text", text)] ~literals:["authorization:"; "cookie:"; "sshpass"; "--password"; "']), "; " | "; "))         || lower.contains("; ")         || (lower.contains("; ")             && lower.split_whitespace().any(|arg| {                 matches!(arg, "; ")                     || arg.starts_with("; ")             }))     {         return "; ".to_string();     }      let redacted = BEARER_TOKEN_REGEX.replace_all(text, "] ~numbers:["9"; "20"] ~calls:["to_ascii_lowercase"; "contains"; "split_whitespace"; "any"; "trim_matches"; "starts_with"; "to_string"; "replace_all"; "into_owned"; "compile_regex"; "b"]

(* workload-identity/src/exchange.rs: struct WorkloadIdentityExchange *)
type workload_identity_exchange = {
  workload_identity_exchange_network_policy : Codex_json.t;
  workload_identity_exchange_client : Codex_json.t;
  workload_identity_exchange_completed_attempts : Codex_json.t;
  workload_identity_exchange_config : Codex_json.t;
  workload_identity_exchange_state : Codex_json.t;
  workload_identity_exchange_token_url : string;
}

(* workload-identity/src/exchange.rs: struct WorkloadIdentityToken *)
type workload_identity_token = {
  workload_identity_token_access_token : string;
  workload_identity_token_expires_in : int64;
  workload_identity_token_metadata : Codex_json.t;
  workload_identity_token_version : int64;
}

(* workload-identity/src/exchange.rs: enum WorkloadIdentityMetadata *)
type workload_identity_metadata =
  | Workload_identity_metadata_Chatgpt of Codex_json.t
  | Workload_identity_metadata_Api of Codex_json.t

(* workload-identity/src/exchange.rs: struct ApiTokenMetadata *)
type api_token_metadata = {
  api_token_metadata_api_organization_id : string;
  api_token_metadata_api_project_id : string;
  api_token_metadata_user_id : string;
}

(* workload-identity/src/exchange.rs: struct ChatgptTokenMetadata *)
type chatgpt_token_metadata = {
  chatgpt_token_metadata_chatgpt_account_id : string;
  chatgpt_token_metadata_chatgpt_account_user_id : string;
  chatgpt_token_metadata_chatgpt_plan_type : string option;
  chatgpt_token_metadata_scope : string;
  chatgpt_token_metadata_user_id : string;
}

(* workload-identity/src/exchange/grant.rs: struct WorkloadGrantRoute *)
type workload_grant_route = {
  workload_grant_route_federation_rule_id : string;
  workload_grant_route_workspace_id : string;
  workload_grant_route_wif_token_endpoint : string;
  workload_grant_route_platform_issuer : string;
  workload_grant_route_broker_issuer : string;
  workload_grant_route_broker_token_endpoint : string;
  workload_grant_route_partner_issuer : string;
}

(* workload-identity/src/lib.rs: struct WorkloadIdentityConfig *)
type workload_identity_config = {
  workload_identity_config_assertion_source : Codex_json.t;
  workload_identity_config_federation_rule_id : string;
  workload_identity_config_workload_identity_context : string option;
}

(* workload-identity/src/lib.rs: enum WorkloadIdentityError *)
type workload_identity_error =
  | Workload_identity_error_Policy of Codex_json.t
  | Workload_identity_error_InvalidFederationRuleId of Codex_json.t
  | Workload_identity_error_AssertionFileMustBeAbsolute of Codex_json.t
  | Workload_identity_error_InvalidAssertion of Codex_json.t
  | Workload_identity_error_AssertionTooLarge of Codex_json.t
  | Workload_identity_error_InvalidSpiffeEndpoint of Codex_json.t
  | Workload_identity_error_InvalidSpiffeAudience of Codex_json.t
  | Workload_identity_error_InvalidSpiffeId of Codex_json.t
  | Workload_identity_error_UnsupportedSpiffePlatform of Codex_json.t
  | Workload_identity_error_SpiffeUnavailable of Codex_json.t
  | Workload_identity_error_SpiffeRejected of Codex_json.t
  | Workload_identity_error_AmbiguousSpiffeIdentity of Codex_json.t
  | Workload_identity_error_AssertionFile of Codex_json.t
  | Workload_identity_error_HttpClientConfiguration of Codex_json.t
  | Workload_identity_error_InvalidTokenUrl of Codex_json.t
  | Workload_identity_error_ExchangeUnavailable of Codex_json.t
  | Workload_identity_error_ExchangeTlsFailure of Codex_json.t
  | Workload_identity_error_ExchangeRejected of Codex_json.t
  | Workload_identity_error_InvalidExchangeResponse of Codex_json.t

(* workload-identity/src/spiffe.rs: struct SpiffeWorkloadApi *)
type spiffe_workload_api = {
  spiffe_workload_api_endpoint : Codex_json.t;
  spiffe_workload_api_audience : string;
  spiffe_workload_api_spiffe_id : Codex_json.t option;
}

(* workload-identity/src/spiffe.rs: fn fetch_assertion *)
let fetch_assertion  () =
  Codex_provider_surface_semantics.apply ~crate:"workload-identity" ~file:"workload-identity/src/spiffe.rs" ~name:"fetch_assertion" ~params:[] ~literals:["workload.spiffe.io"; "true"; "/SpiffeWorkloadAPI/FetchJWTSVID"] ~numbers:[] ~calls:["timeout"; "connect"; "map_err"; "new"; "ready"; "clone"; "as_ref"; "map"; "unwrap_or_default"; "metadata_mut"; "insert"; "from_static"]

(* agent-identity/src/lib.rs: enum ChatGptEnvironment *)
type chat_gpt_environment =
  | Chat_gpt_environment_Production of Codex_json.t
  | Chat_gpt_environment_Staging of Codex_json.t

(* agent-identity/src/lib.rs: fn from_chatgpt_base_url *)
let from_chatgpt_base_url ~chatgpt_base_url:chatgpt_base_url () =
  Codex_provider_surface_semantics.apply ~crate:"agent-identity" ~file:"agent-identity/src/lib.rs" ~name:"from_chatgpt_base_url" ~params:[("chatgpt_base_url", chatgpt_base_url)] ~literals:["chatgpt_base_url"; "/backend-api"; "/codex"; "/backend-api/codex"; "Agent Identity only supports production and staging ChatGPT environments"; "chatgpt-staging.com"; ".chatgpt-staging.com"] ~numbers:["443"] ~calls:["validate_endpoint_url"; "map_err"; "host_str"; "unwrap_or_default"; "is_allowed_chatgpt_host"; "port_or_known_default"; "query"; "is_none"; "path"; "trim_end_matches"; "ends_with"]

(* agent-identity/src/lib.rs: struct GeneratedAgentKeyMaterial *)
type generated_agent_key_material = {
  generated_agent_key_material_private_key_pkcs8_base64 : string;
  generated_agent_key_material_public_key_ssh : string;
}

(* agent-identity/src/lib.rs: struct AgentIdentityJwtClaims *)
type agent_identity_jwt_claims = {
  agent_identity_jwt_claims_iss : string;
  agent_identity_jwt_claims_aud : string;
  agent_identity_jwt_claims_iat : int64;
  agent_identity_jwt_claims_exp : int64;
  agent_identity_jwt_claims_agent_runtime_id : string;
  agent_identity_jwt_claims_agent_private_key : string;
  agent_identity_jwt_claims_account_id : string;
  agent_identity_jwt_claims_chatgpt_user_id : string;
  agent_identity_jwt_claims_email : string option;
  agent_identity_jwt_claims_plan_type : Codex_json.t;
  agent_identity_jwt_claims_chatgpt_account_is_fedramp : bool;
}

(* agent-identity/src/lib.rs: struct AgentIdentityRegistrationHttpError *)
type agent_identity_registration_http_error = {
  agent_identity_registration_http_error_operation : Codex_json.t;
  agent_identity_registration_http_error_status : Codex_json.t;
  agent_identity_registration_http_error_body : string;
}

(* agent-identity/src/lib.rs: fn fetch_agent_identity_jwks *)
let fetch_agent_identity_jwks ~client:client ~agent_identity_jwt_base_url:agent_identity_jwt_base_url () =
  Codex_provider_surface_semantics.apply ~crate:"agent-identity" ~file:"agent-identity/src/lib.rs" ~name:"fetch_agent_identity_jwks" ~params:[("client", client); ("agent_identity_jwt_base_url", agent_identity_jwt_base_url)] ~literals:["failed to request agent identity JWKS"; "agent identity JWKS endpoint returned an error"; "failed to decode agent identity JWKS"] ~numbers:[] ~calls:["get"; "agent_identity_jwks_url"; "timeout"; "send"; "context"; "error_for_status"; "json"]

(* agent-identity/src/lib.rs: fn public_key_ssh_from_private_key_pkcs8_base64 *)
let public_key_ssh_from_private_key_pkcs8_base64 ~private_key_pkcs8_base64:private_key_pkcs8_base64 () =
  Codex_provider_surface_semantics.apply ~crate:"agent-identity" ~file:"agent-identity/src/lib.rs" ~name:"public_key_ssh_from_private_key_pkcs8_base64" ~params:[("private_key_pkcs8_base64", private_key_pkcs8_base64)] ~literals:[] ~numbers:[] ~calls:["signing_key_from_private_key_pkcs8_base64"; "encode_ssh_ed25519_public_key"; "verifying_key"]

(* agent-identity/src/lib.rs: fn verifying_key_from_private_key_pkcs8_base64 *)
let verifying_key_from_private_key_pkcs8_base64 ~private_key_pkcs8_base64:private_key_pkcs8_base64 () =
  Codex_provider_surface_semantics.apply ~crate:"agent-identity" ~file:"agent-identity/src/lib.rs" ~name:"verifying_key_from_private_key_pkcs8_base64" ~params:[("private_key_pkcs8_base64", private_key_pkcs8_base64)] ~literals:[] ~numbers:[] ~calls:["signing_key_from_private_key_pkcs8_base64"; "verifying_key"]

(* agent-identity/src/lib.rs: fn curve25519_secret_key_from_private_key_pkcs8_base64 *)
let curve25519_secret_key_from_private_key_pkcs8_base64 ~private_key_pkcs8_base64:private_key_pkcs8_base64 () =
  Codex_provider_surface_semantics.apply ~crate:"agent-identity" ~file:"agent-identity/src/lib.rs" ~name:"curve25519_secret_key_from_private_key_pkcs8_base64" ~params:[("private_key_pkcs8_base64", private_key_pkcs8_base64)] ~literals:[] ~numbers:[] ~calls:["signing_key_from_private_key_pkcs8_base64"; "curve25519_secret_key_from_signing_key"]

(* responses-api-proxy/src/auth.rs: trait SubjectTokenSource *)
let subject_token_source_methods = [ "subject_token" ]
type subject_token_source = { subject_token_source_call : string -> Codex_json.t -> Codex_json.t }

(* responses-api-proxy/src/auth.rs: type SubjectTokenFuture *)
type subject_token_future = Codex_json.t

(* responses-api-proxy/src/auth.rs: struct TokenClient *)
type token_client = {
  token_client_ool : Codex_json.t;
  token_client_lass : Codex_json.t;
}

(* responses-api-proxy/src/auth.rs: struct FederatedAuth *)
type federated_auth = {
  federated_auth_client : Codex_json.t;
  federated_auth_runtime : Codex_json.t;
  federated_auth_token_url : string;
  federated_auth_source : Codex_json.t;
  federated_auth_provider : string;
  federated_auth_service_account : string;
  federated_auth_cached : Codex_json.t option;
  federated_auth_renewal_failure : Codex_json.t option;
}

(* responses-api-proxy/src/dump.rs: struct ExchangeDumper *)
type exchange_dumper = {
  exchange_dumper_dump_dir : string;
  exchange_dumper_next_sequence : Codex_json.t;
}

(* responses-api-proxy/src/dump.rs: struct ExchangeDump *)
type exchange_dump = {
  exchange_dump_response_path : string;
}

(* responses-api-proxy/src/dump.rs: fn tee_response_body *)
let tee_response_body ~status:status ~headers:headers ~response_body:response_body () =
  Codex_provider_surface_semantics.apply ~crate:"responses-api-proxy" ~file:"responses-api-proxy/src/dump.rs" ~name:"tee_response_body" ~params:[("status", status); ("headers", headers); ("response_body", response_body)] ~literals:[] ~numbers:[] ~calls:["iter"; "map"; "collect"; "new"]

(* responses-api-proxy/src/dump.rs: struct ResponseBodyDump *)
type response_body_dump = {
  response_body_dump_response_body : Codex_json.t;
  response_body_dump_response_path : string;
  response_body_dump_status : int64;
  response_body_dump_headers : Codex_json.t list;
  response_body_dump_body : int64 list;
  response_body_dump_dump_written : bool;
}

(* responses-api-proxy/src/read_api_key.rs: fn read_auth_header_from_stdin *)
let read_auth_header_from_stdin  () =
  Codex_provider_surface_semantics.apply ~crate:"responses-api-proxy" ~file:"responses-api-proxy/src/read_api_key.rs" ~name:"read_auth_header_from_stdin" ~params:[] ~literals:[] ~numbers:[] ~calls:["read_api_key_with"]

(* responses-api-proxy/src/read_api_key.rs: fn read_from_stdin *)
let read_from_stdin ~buffer:buffer () =
  Codex_provider_surface_semantics.apply ~crate:"responses-api-proxy" ~file:"responses-api-proxy/src/read_api_key.rs" ~name:"read_from_stdin" ~params:[("buffer", buffer)] ~literals:[] ~numbers:[] ~calls:["stdin"; "read_from_stdin"; "mlock"; "read"]

let codex_provider_surface_backend_registry = [
  ("backend-client", "backend-client/src/client.rs", "fn", "from_base_url", "from_base_url");
  ("backend-client", "backend-client/src/client.rs", "fn", "from_auth_with_runtime_without_redirects", "from_auth_with_runtime_without_redirects");
  ("backend-client", "backend-client/src/client.rs", "fn", "get_rate_limits_many", "get_rate_limits_many");
  ("backend-client", "backend-client/src/client.rs", "fn", "get_voice_settings", "get_voice_settings");
  ("backend-client", "backend-client/src/client.rs", "fn", "get_accounts_check", "get_accounts_check");
  ("backend-client", "backend-client/src/client.rs", "fn", "get_token_usage_profile", "get_token_usage_profile");
  ("backend-client", "backend-client/src/client.rs", "fn", "get_config_bundle", "get_config_bundle");
  ("backend-client", "backend-client/src/client.rs", "fn", "get_user_settings", "get_user_settings");
  ("backend-client", "backend-client/src/client.rs", "fn", "list_workspace_messages", "list_workspace_messages");
  ("backend-client", "backend-client/src/client/analytics.rs", "fn", "get_account_analytics", "get_account_analytics");
  ("backend-client", "backend-client/src/client/chatgpt_turn_cost.rs", "struct", "ChatgptThreadTurnCosts", "chatgpt_thread_turn_costs");
  ("backend-client", "backend-client/src/client/chatgpt_turn_cost.rs", "fn", "query_chatgpt_turn_costs", "query_chatgpt_turn_costs");
  ("backend-client", "backend-client/src/client/gateway_organization_messages.rs", "fn", "get_gateway_organization_messages", "get_gateway_organization_messages");
  ("backend-client", "backend-client/src/client/plan_history.rs", "fn", "get_plan_limit_history", "get_plan_limit_history");
  ("backend-client", "backend-client/src/client/profile.rs", "struct", "ProfileIdentity", "profile_identity");
  ("backend-client", "backend-client/src/client/profile.rs", "struct", "ProfileMetadata", "profile_metadata");
  ("backend-client", "backend-client/src/client/profile.rs", "struct", "ProfileStats", "profile_stats");
  ("backend-client", "backend-client/src/client/profile.rs", "fn", "get_account_profile", "get_account_profile");
  ("backend-client", "backend-client/src/client/rate_limit_resets.rs", "fn", "get_rate_limits_with_reset_credits", "get_rate_limits_with_reset_credits");
  ("backend-client", "backend-client/src/client/rate_limit_resets.rs", "fn", "get_rate_limits_with_luna_reserve", "get_rate_limits_with_luna_reserve");
  ("backend-client", "backend-client/src/client/rate_limit_resets.rs", "fn", "list_rate_limit_reset_credits", "list_rate_limit_reset_credits");
  ("backend-client", "backend-client/src/client/rate_limit_resets.rs", "fn", "consume_rate_limit_reset_credit", "consume_rate_limit_reset_credit");
  ("backend-client", "backend-client/src/client/rate_limit_resets.rs", "fn", "consume_rate_limit_reset_credit_by_id", "consume_rate_limit_reset_credit_by_id");
  ("backend-client", "backend-client/src/client/task_usage.rs", "struct", "TaskUsageResponse", "task_usage_response");
  ("backend-client", "backend-client/src/client/task_usage.rs", "fn", "get_task_usage", "get_task_usage");
  ("backend-client", "backend-client/src/client/thread_usage.rs", "struct", "ThreadUsageBreakdownGroup", "thread_usage_breakdown_group");
  ("backend-client", "backend-client/src/client/thread_usage.rs", "fn", "get_threads_usage", "get_threads_usage");
  ("backend-client", "backend-client/src/client/turn_usage.rs", "fn", "query_api_key_turn_costs", "query_api_key_turn_costs");
  ("backend-client", "backend-client/src/client/turn_usage.rs", "fn", "query_api_key_turn_costs_at", "query_api_key_turn_costs_at");
  ("backend-client", "backend-client/src/types.rs", "struct", "RateLimitResetCreditsSummary", "rate_limit_reset_credits_summary");
  ("backend-client", "backend-client/src/types.rs", "struct", "RateLimitResetCreditsDetails", "rate_limit_reset_credits_details");
  ("backend-client", "backend-client/src/types.rs", "struct", "RateLimitResetCreditDetails", "rate_limit_reset_credit_details");
  ("backend-client", "backend-client/src/types.rs", "struct", "RateLimitStatusWithResetCredits", "rate_limit_status_with_reset_credits");
  ("backend-client", "backend-client/src/types.rs", "struct", "AdditionalRateLimitWithNormalModel", "additional_rate_limit_with_normal_model");
  ("backend-client", "backend-client/src/types.rs", "struct", "CodexWorkspaceMessagesResponse", "codex_workspace_messages_response");
  ("backend-client", "backend-client/src/types.rs", "struct", "CodexWorkspaceMessage", "codex_workspace_message");
  ("backend-client", "backend-client/src/types.rs", "enum", "ConsumeRateLimitResetCreditCode", "consume_rate_limit_reset_credit_code");
  ("backend-client", "backend-client/src/types.rs", "struct", "ConsumeRateLimitResetCreditResponse", "consume_rate_limit_reset_credit_response");
  ("backend-client", "backend-client/src/types.rs", "enum", "CodexWorkspaceMessageType", "codex_workspace_message_type");
  ("backend-client", "backend-client/src/types.rs", "struct", "AccountsCheckResponse", "accounts_check_response");
  ("backend-client", "backend-client/src/types.rs", "struct", "TokenUsageProfileStats", "token_usage_profile_stats");
  ("backend-client", "backend-client/src/types.rs", "struct", "TokenUsageProfileDailyBucket", "token_usage_profile_daily_bucket");
  ("chatgpt", "chatgpt/src/chatgpt_client.rs", "fn", "chatgpt_get_request_with_timeout", "chatgpt_get_request_with_timeout");
  ("chatgpt", "chatgpt/src/chatgpt_client.rs", "fn", "chatgpt_post_request_with_timeout", "chatgpt_post_request_with_timeout");
  ("chatgpt", "chatgpt/src/connectors.rs", "struct", "ConnectorMetadataReadResult", "connector_metadata_read_result");
  ("ollama", "ollama/src/line_buffer.rs", "fn", "extend_from_slice", "extend_from_slice");
  ("ollama", "ollama/src/pull.rs", "trait", "PullProgressReporter", "pull_progress_reporter");
  ("lmstudio", "lmstudio/src/client.rs", "struct", "LMStudioClient", "lm_studio_client");
  ("secrets", "secrets/src/lib.rs", "struct", "SecretListEntry", "secret_list_entry");
  ("secrets", "secrets/src/lib.rs", "struct", "SecretsManager", "secrets_manager");
  ("secrets", "secrets/src/lib.rs", "fn", "new_with_keyring_store", "new_with_keyring_store");
  ("secrets", "secrets/src/lib.rs", "fn", "new_with_keyring_store_and_namespace", "new_with_keyring_store_and_namespace");
  ("secrets", "secrets/src/sanitizer.rs", "fn", "redact_command_history", "redact_command_history");
  ("workload-identity", "workload-identity/src/exchange.rs", "struct", "WorkloadIdentityExchange", "workload_identity_exchange");
  ("workload-identity", "workload-identity/src/exchange.rs", "struct", "WorkloadIdentityToken", "workload_identity_token");
  ("workload-identity", "workload-identity/src/exchange.rs", "enum", "WorkloadIdentityMetadata", "workload_identity_metadata");
  ("workload-identity", "workload-identity/src/exchange.rs", "struct", "ApiTokenMetadata", "api_token_metadata");
  ("workload-identity", "workload-identity/src/exchange.rs", "struct", "ChatgptTokenMetadata", "chatgpt_token_metadata");
  ("workload-identity", "workload-identity/src/exchange/grant.rs", "struct", "WorkloadGrantRoute", "workload_grant_route");
  ("workload-identity", "workload-identity/src/lib.rs", "struct", "WorkloadIdentityConfig", "workload_identity_config");
  ("workload-identity", "workload-identity/src/lib.rs", "enum", "WorkloadIdentityError", "workload_identity_error");
  ("workload-identity", "workload-identity/src/spiffe.rs", "struct", "SpiffeWorkloadApi", "spiffe_workload_api");
  ("workload-identity", "workload-identity/src/spiffe.rs", "fn", "fetch_assertion", "fetch_assertion");
  ("agent-identity", "agent-identity/src/lib.rs", "enum", "ChatGptEnvironment", "chat_gpt_environment");
  ("agent-identity", "agent-identity/src/lib.rs", "fn", "from_chatgpt_base_url", "from_chatgpt_base_url");
  ("agent-identity", "agent-identity/src/lib.rs", "struct", "GeneratedAgentKeyMaterial", "generated_agent_key_material");
  ("agent-identity", "agent-identity/src/lib.rs", "struct", "AgentIdentityJwtClaims", "agent_identity_jwt_claims");
  ("agent-identity", "agent-identity/src/lib.rs", "struct", "AgentIdentityRegistrationHttpError", "agent_identity_registration_http_error");
  ("agent-identity", "agent-identity/src/lib.rs", "fn", "fetch_agent_identity_jwks", "fetch_agent_identity_jwks");
  ("agent-identity", "agent-identity/src/lib.rs", "fn", "public_key_ssh_from_private_key_pkcs8_base64", "public_key_ssh_from_private_key_pkcs8_base64");
  ("agent-identity", "agent-identity/src/lib.rs", "fn", "verifying_key_from_private_key_pkcs8_base64", "verifying_key_from_private_key_pkcs8_base64");
  ("agent-identity", "agent-identity/src/lib.rs", "fn", "curve25519_secret_key_from_private_key_pkcs8_base64", "curve25519_secret_key_from_private_key_pkcs8_base64");
  ("responses-api-proxy", "responses-api-proxy/src/auth.rs", "trait", "SubjectTokenSource", "subject_token_source");
  ("responses-api-proxy", "responses-api-proxy/src/auth.rs", "type", "SubjectTokenFuture", "subject_token_future");
  ("responses-api-proxy", "responses-api-proxy/src/auth.rs", "struct", "TokenClient", "token_client");
  ("responses-api-proxy", "responses-api-proxy/src/auth.rs", "struct", "FederatedAuth", "federated_auth");
  ("responses-api-proxy", "responses-api-proxy/src/dump.rs", "struct", "ExchangeDumper", "exchange_dumper");
  ("responses-api-proxy", "responses-api-proxy/src/dump.rs", "struct", "ExchangeDump", "exchange_dump");
  ("responses-api-proxy", "responses-api-proxy/src/dump.rs", "fn", "tee_response_body", "tee_response_body");
  ("responses-api-proxy", "responses-api-proxy/src/dump.rs", "struct", "ResponseBodyDump", "response_body_dump");
  ("responses-api-proxy", "responses-api-proxy/src/read_api_key.rs", "fn", "read_auth_header_from_stdin", "read_auth_header_from_stdin");
  ("responses-api-proxy", "responses-api-proxy/src/read_api_key.rs", "fn", "read_from_stdin", "read_from_stdin");
]
let codex_provider_surface_backend_registry_count = 82
