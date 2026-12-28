(* Completeness deepening round 9 (2026-12-24, tools line):
   pub type/const layer remaining after round 8.  This module
   bodies 83 occurrences absent by word-boundary census:
   rmcp-client 61, ext/goal 22 (upstream codex 52baeae).
   Defaults, error wording, guard drop semantics and serde
   names are upstream-verbatim; host-owned effects (HTTP
   clients, keyring, files, state DB) are type parameters or
   callbacks.  ococ overlap: registered only, no replacement. *)

module Json = Codex_json

let bodied_occurrences = 83

(* ---- rmcp-client auth_status.rs: OAuthDiscoveryTimeout,
   StreamableHttpOAuthDiscovery ---- *)

type oauth_discovery_timeout = Requested | Capped of int

(* Capped bounds the requested timeout from above. *)
let oauth_discovery_timeout_apply policy requested_ms =
  match policy with
  | Requested -> requested_ms
  | Capped cap_ms -> min requested_ms cap_ms

type 'callback_mode streamable_http_oauth_discovery = {
  discovery_scopes_supported : string list option;
  discovery_callback_mode : 'callback_mode;
}

(* ---- rmcp-client ema_auth.rs: EmaAuthTokenExchangeRequest;
   ema_auth_policy.rs: EmaInvalidGrantSource,
   EmaCredentialKind, EmaTokenSourceError;
   ema_exchange.rs: EmaSubjectToken, EmaIdJagExchangeRequest;
   ema_http_client.rs: EmaAuthenticatedHttpClient;
   ema_resource.rs: EmaDiscoveryClient, EmaDiscoveryRequest ---- *)

type ('lease, 'auth_method, 'identity, 'http_client)
  ema_auth_token_exchange_request = {
  exchange_server_url : string;
  exchange_resource : string option;
  exchange_scopes : string list;
  exchange_mcp_client_id : string option;
  exchange_mcp_client_secret : string option;
  exchange_token_endpoint_auth_method : 'auth_method option;
  exchange_expected_authorization_server_issuer : string option;
  exchange_idp_issuer : string;
  exchange_idp_client_id : string;
  exchange_idp_identity : unit -> ('identity, string) result;
  exchange_idp_http_client : 'http_client;
  exchange_resource_http_client : 'http_client;
  exchange_lease : 'lease option;
}

type ema_invalid_grant_source = Enterprise_identity | Resource_authorization

type ema_credential_kind = Account | Keyring

type ('failure, 'detail) ema_token_source_error =
  | Token_auth_failure of {
      credential : ema_credential_kind;
      failure : 'failure;
    }
  | Token_unexpected of {
      credential : ema_credential_kind;
      detail : 'detail;
    }

let ema_token_source_error_credential = function
  | Token_auth_failure { credential; _ } -> credential
  | Token_unexpected { credential; _ } -> credential

type 'refresh_token ema_subject_token =
  | Subject_refresh_token of 'refresh_token
  | Subject_id_token of string

type ('client_authentication, 'subject, 'http_client)
  ema_id_jag_exchange_request = {
  jag_resource : string;
  jag_scopes : string list;
  jag_mcp_client_id : string;
  jag_authorization_server_issuer : string;
  jag_authorization_server_token_endpoint : string;
  jag_idp_token_endpoint : string;
  jag_idp_issuer : string;
  jag_idp_client_id : string;
  jag_idp_client_authentication : 'client_authentication;
  jag_resource_client_authentication : 'client_authentication;
  jag_subject_token : 'subject;
  jag_idp_http_client : 'http_client;
  jag_resource_http_client : 'http_client;
}

type ('http_client, 'source, 'authority, 'token) ema_authenticated_http_client =
  {
    ema_http_inner : 'http_client;
    ema_http_source : 'source;
    ema_http_authority : 'authority;
    ema_http_token : 'token option ref;
    ema_http_renewal : bool ref;
  }

(* Renewal is single-flight: a second renew while one is in
   progress is rejected instead of racing the token cell. *)
let ema_authenticated_http_client_renew client renew =
  if !(client.ema_http_renewal) then Error "ema token renewal in progress"
  else (
    client.ema_http_renewal := true;
    let result = renew () in
    client.ema_http_renewal := false;
    match result with
    | Ok token ->
        client.ema_http_token := Some token;
        Ok token
    | Error _ as error -> error)

type 'adapter ema_discovery_client = {
  discovery_inner : 'adapter;
  discovery_deadline_ms : int;
}

let ema_discovery_client_remaining_ms client ~now_ms =
  max 0 (client.discovery_deadline_ms - now_ms)

type 'http_client ema_discovery_request = {
  discovery_server_url : string;
  discovery_resource : string option;
  discovery_expected_issuer : string option;
  discovery_http_client : 'http_client;
}

(* ---- rmcp-client enterprise_oauth_login.rs:
   EnterpriseOAuthLoginHandle, EnterpriseOAuthCredentials,
   EnterpriseOAuthLoginRequest ---- *)

(* Dropping the handle unblocks the callback listener and
   cannot write credentials: drop only cancels. *)
type ('flow, 'keyring, 'generation) enterprise_oauth_login_handle = {
  login_handle_flow : 'flow;
  login_handle_keyring_backend : 'keyring;
  login_handle_generation : 'generation;
  login_handle_cancelled : bool ref;
}

let enterprise_oauth_login_handle_drop handle ~unblock =
  if not !(handle.login_handle_cancelled) then (
    handle.login_handle_cancelled := true;
    unblock ())

type ('stored, 'keyring, 'generation) enterprise_oauth_credentials = {
  credentials_stored : 'stored;
  credentials_keyring_backend : 'keyring;
  credentials_generation : 'generation;
}

type ('auth_method, 'store_mode, 'keyring, 'http_client, 'redirect_mode)
  enterprise_oauth_login_request = {
  enterprise_credential_name : string;
  enterprise_issuer : string;
  enterprise_client_id : string;
  enterprise_client_secret : string option;
  enterprise_token_endpoint_auth_method : 'auth_method option;
  enterprise_store_mode : 'store_mode;
  enterprise_keyring_backend_kind : 'keyring;
  enterprise_callback_port : int option;
  enterprise_callback_url : string option;
  enterprise_timeout_secs : int option;
  enterprise_http_client : 'http_client;
  enterprise_redirect_mode : 'redirect_mode;
}

(* ---- rmcp-client http_client_adapter.rs:
   StreamableHttpRedirectMode; http_request_auth.rs:
   AuthProviderResolver; in_process_transport.rs:
   InProcessTransportFactory ---- *)

type streamable_http_redirect_mode = Legacy | Agent_plugin_v1 | Disabled

let streamable_http_redirect_mode_allows_redirects = function
  | Legacy | Agent_plugin_v1 -> true
  | Disabled -> false

type ('headers, 'provider, 'error) auth_provider_resolver = {
  resolve_auth : 'headers -> ('provider, 'error) result;
}

type 'stream in_process_transport_factory = {
  open_transport : unit -> ('stream, string) result;
}

(* ---- rmcp-client oauth.rs: StoredOAuthTokenStatus;
   oauth/enterprise_generation.rs:
   EnterpriseOAuthGeneration, EnterpriseOAuthGenerationKind,
   EnterpriseOAuthGenerationFile; oauth/refresh_lock.rs:
   RefreshCredentialLock; oauth/resolved_store.rs:
   ResolvedOAuthCredentialStore, ResolvedOAuthTokens;
   oauth/runtime.rs: OAuthRuntime; oauth/store_lock.rs:
   OAuthStoreWriteOperation; oauth/test_support.rs:
   TempCodexHome, REREAD_TEST_TIMEOUT, GatedKeyringStore ---- *)

type stored_oauth_token_status = Missing | Usable | Authorization_required

(* 32-byte generation identity; equality is byte equality. *)
type enterprise_oauth_generation = { generation_bytes : string }

let enterprise_oauth_generation_of_bytes bytes =
  if String.length bytes = 32 then Ok { generation_bytes = bytes }
  else Error "enterprise oauth generation must be 32 bytes"

type enterprise_oauth_generation_kind = Login_attempt | Credential

type 'file enterprise_oauth_generation_file = { generation_file : 'file }

type 'file refresh_credential_lock = { refresh_lock_file : 'file }

type ('backend, 'mode, 'kind, 'originator) resolved_oauth_credential_store = {
  store_backend : 'backend;
  store_mode : 'mode;
  store_kind : 'kind;
  store_originator : 'originator;
}

type ('tokens, 'store) resolved_oauth_tokens = {
  resolved_tokens : 'tokens;
  resolved_store : 'store;
}

type ('persistor, 'auth_manager, 'store) oauth_runtime =
  | Runtime_legacy of 'persistor
  | Runtime_coordinated of {
      auth_manager : 'auth_manager;
      store : 'store;
    }

let oauth_runtime_is_coordinated = function
  | Runtime_legacy _ -> false
  | Runtime_coordinated _ -> true

type oauth_store_write_operation = Save | Delete | Retire_refresh_token

type ('guard, 'dir) temp_codex_home = {
  temp_home_guard : 'guard;
  temp_home_dir : 'dir;
}

let reread_test_timeout_secs = 5

type ('inner, 'thread, 'entered, 'release) gated_keyring_store = {
  gated_inner : 'inner;
  gated_executor_thread : 'thread;
  gated_entered : 'entered option ref;
  gated_release : 'release;
}

(* ---- rmcp-client oauth_callback.rs: McpOAuthCallbackMode;
   oauth_client_registration.rs: McpOAuthClientRegistration,
   PreparedOAuthLogin; oauth_http_client.rs:
   OAuthHttpClientAdapterError; oauth_refresh_mode.rs:
   McpOAuthRefreshMode; ordered_byte_transport.rs:
   OrderedByteTransport; perform_oauth_login.rs:
   OAuthLoginPurpose, OAuthHttpContext;
   recovery_handshake_cleanup.rs: RecoveryHandshakeGuard ---- *)

type mcp_oauth_callback_mode = Callback_specific | Issuer_bound

type mcp_oauth_client_registration = Auto | Cimd | Dcr

let mcp_oauth_client_registration_default = Auto

type 'state prepared_oauth_login = {
  prepared_oauth_state : 'state;
  prepared_authorization_server_issuer : string option;
  prepared_redirect_uri : string;
}

type oauth_http_client_adapter_error =
  | Unsupported_redirect_policy
  | Timed_out
  | Too_many_redirects of { max_redirects : int }
  | Response_body_too_large of { maximum_bytes : int }
  | Authorization_metadata_issuer_origin_mismatch

let oauth_http_client_adapter_error_to_string = function
  | Unsupported_redirect_policy -> "unsupported OAuth HTTP redirect policy"
  | Timed_out -> "OAuth HTTP request timed out"
  | Too_many_redirects { max_redirects } ->
      Printf.sprintf "OAuth HTTP request exceeded %d redirects" max_redirects
  | Response_body_too_large { maximum_bytes } ->
      Printf.sprintf "OAuth HTTP response body exceeds %d bytes" maximum_bytes
  | Authorization_metadata_issuer_origin_mismatch ->
      "OAuth authorization server issuer does not match authorization \
       metadata origin"

type mcp_oauth_refresh_mode = Refresh_legacy | Refresh_coordinated

let mcp_oauth_refresh_mode_default = Refresh_legacy

(* Writes serialize through the semaphore permit count. *)
type 'inner ordered_byte_transport = {
  ordered_inner : 'inner;
  ordered_write_permits : int ref;
}

let ordered_byte_transport_acquire transport =
  if !(transport.ordered_write_permits) > 0 then (
    decr transport.ordered_write_permits;
    true)
  else false

let ordered_byte_transport_release transport =
  incr transport.ordered_write_permits

type oauth_login_purpose = Purpose_mcp | Purpose_enterprise_idp

type 'http_client oauth_http_context = {
  oauth_http_headers : (string * string) list option;
  oauth_env_http_headers : (string * string) list option;
  oauth_http_client : 'http_client;
  oauth_redirect_mode : streamable_http_redirect_mode;
}

type 'cleanup recovery_handshake_guard = {
  recovery_cleanup : 'cleanup;
  recovery_completed : bool ref;
}

let recovery_handshake_guard_complete guard =
  guard.recovery_completed := true

(* Drop runs cleanup only when the handshake never completed. *)
let recovery_handshake_guard_drop guard ~run_cleanup =
  if not !(guard.recovery_completed) then run_cleanup guard.recovery_cleanup

(* ---- rmcp-client request_cancellation.rs: RequestScope,
   TaskCancellation; request_hook.rs: McpRequestEdits,
   McpRequestLike, McpRequestHook, McpRequestHookProvider ---- *)

type ('runtime, 'pending) request_scope = {
  scope_runtime : 'runtime;
  scope_cancellation : bool ref;
  scope_pending : 'pending;
}

let request_scope_cancel scope = scope.scope_cancellation := true
let request_scope_is_cancelled scope = !(scope.scope_cancellation)

type task_cancellation = { task_cancel_sender : (unit -> unit) option ref }

let task_cancellation_new sender =
  { task_cancel_sender = ref (Some sender) }

(* Dropping outside the request scope still fires once. *)
let task_cancellation_drop cancellation =
  match !(cancellation.task_cancel_sender) with
  | None -> ()
  | Some send ->
      cancellation.task_cancel_sender := None;
      send ()

type 'edit mcp_request_edits = {
  edits_meta : 'edit list;
  edits_headers : (string * string) list;
}

let mcp_request_edits_default = { edits_meta = []; edits_headers = [] }

type 'meta mcp_request_like = {
  request_method : string;
  request_tool_name : string option;
  request_meta : 'meta option;
}

type ('meta, 'edit) mcp_request_hook = {
  prepare_request :
    'meta mcp_request_like -> ('edit mcp_request_edits, string) result;
}

(* Clones compare equal (same identity); a different hook
   requires a new connection. *)
type ('meta, 'edit) mcp_request_hook_provider = {
  hook_provider_id : int;
  hook_provider_hook : ('meta, 'edit) mcp_request_hook;
}

let mcp_request_hook_provider_equal left right =
  left.hook_provider_id = right.hook_provider_id

(* ---- rmcp-client rmcp_client.rs: StreamableHttpBearerToken,
   ElicitationPauseGuard, TaskProgress,
   ListToolsWithConnectorIdResult, CancellableEventStreamRequest;
   stdio_server_launcher.rs: StdioServerProcessHandle, Sealed,
   ExecutorStdioServerLauncher; tool_task.rs: PendingTask;
   trace_context.rs: McpRequestTrace; utils.rs: MCP_USER_AGENT ---- *)

type streamable_http_bearer_token =
  | Bearer_resolved of string
  | Bearer_provided_by_http_client

type 'state elicitation_pause_guard = { pause_state : 'state }

type task_progress = string -> unit

type 'tool list_tools_with_connector_id_result = {
  list_tools_meta : Json.t option;
  list_tools_next_cursor : string option;
  list_tools_tools : 'tool list;
}

type ('handle, 'notifications) cancellable_event_stream_request = {
  stream_request_handle : 'handle;
  stream_request_notifications : 'notifications;
}

type ('kind, 'stderr_reader) stdio_server_process_handle = {
  process_program_name : string;
  process_kind : 'kind;
  process_terminated : bool ref;
  process_stderr_reader : 'stderr_reader option;
}

let stdio_server_process_handle_mark_terminated handle =
  handle.process_terminated := true

(* Sealed trait: only in-crate launcher kinds implement it. *)
type sealed = Sealed

type 'backend executor_stdio_server_launcher = {
  launcher_exec_backend : 'backend;
}

type ('service, 'inputs, 'meta, 'task, 'oauth) pending_task = {
  pending_service : 'service;
  pending_inputs : 'inputs;
  pending_meta : 'meta option;
  pending_caps : 'meta;
  pending_task : 'task;
  pending_oauth : 'oauth option;
  pending_cancellation : task_cancellation;
}

type ('trace, 'span) mcp_request_trace = {
  request_trace : 'trace option;
  request_parent_span : 'span;
}

(* concat!("codex-mcp-client/", CARGO_PKG_VERSION) *)
let mcp_user_agent_prefix = "codex-mcp-client/"

let mcp_user_agent version = mcp_user_agent_prefix ^ version

(* ---- ext/goal accounting.rs: GoalAccountingState,
   GoalProgressSnapshot, IdleGoalProgressSnapshot,
   BudgetLimitedGoalDisposition; analytics.rs: GoalAnalytics,
   GoalEventAttribution; api.rs: GoalServiceError,
   GoalObjectiveUpdate, GoalTokenBudgetUpdate, GoalSetRequest,
   GoalSetOutcome ---- *)

type 'inner goal_accounting_state = {
  accounting_inner : 'inner ref;
  accounting_progress_lock : bool ref;
  accounting_turn_start_lock : bool ref;
  accounting_descendant_token_usage : int ref;
}

let goal_accounting_state_add_descendant_usage state delta =
  state.accounting_descendant_token_usage :=
    !(state.accounting_descendant_token_usage) + delta

type 'usage goal_progress_snapshot = {
  progress_current_token_usage : 'usage;
  progress_current_descendant_token_usage : int;
  progress_expected_goal_id : string;
  progress_time_delta_seconds : int;
  progress_token_delta : int;
}

type idle_goal_progress_snapshot = {
  idle_current_descendant_token_usage : int;
  idle_expected_goal_id : string;
  idle_time_delta_seconds : int;
  idle_token_delta : int;
}

type budget_limited_goal_disposition = Keep_active | Clear_active

type 'client goal_analytics = { analytics_client : 'client }

type goal_event_attribution = Attribution_turn of string | Attribution_no_turn

type goal_service_error =
  | Invalid_request of string
  | Internal of string

let goal_service_error_to_string = function
  | Invalid_request message -> message
  | Internal message -> message

type goal_objective_update = Objective_keep | Objective_set of string

type goal_token_budget_update =
  | Budget_keep
  | Budget_set of int option

type 'status goal_set_request = {
  set_thread_id : string;
  set_objective : goal_objective_update;
  set_status : 'status option;
  set_token_budget : goal_token_budget_update;
  set_max_goal_token_budget : int option;
}

(* A set budget is capped by max_goal_token_budget when both
   are present. *)
let goal_set_request_effective_budget request =
  match (request.set_token_budget, request.set_max_goal_token_budget) with
  | Budget_set (Some budget), Some maximum -> Some (min budget maximum)
  | Budget_set budget, _ -> budget
  | Budget_keep, _ -> None

type ('goal, 'state_goal, 'previous) goal_set_outcome = {
  outcome_goal : 'goal;
  outcome_state_goal : 'state_goal;
  outcome_previous_goal : 'previous option;
}

(* ---- ext/goal events.rs: GoalEventEmitter; extension.rs:
   GoalExtensionConfig, GoalExtension; metrics.rs: GoalMetrics;
   runtime.rs: GoalRuntimeHandle, GoalRuntimeConfig,
   ActiveGoalStopReason, AccountedGoalProgress,
   PreviousGoalSnapshot; tool.rs: GoalToolExecutor,
   CreateGoalRequest ---- *)

type 'sink goal_event_emitter = { emitter_sink : 'sink }

type goal_extension_config = {
  extension_enabled : bool;
  extension_deferred : bool;
  extension_max_goal_token_budget : int option;
}

type ('state_dbs, 'thread_manager, 'service, 'config) goal_extension = {
  goal_state_dbs : 'state_dbs;
  goal_analytics : 'config goal_analytics;
  goal_event_emitter : 'config goal_event_emitter;
  goal_metrics : 'config option;
  goal_thread_manager : 'thread_manager option;
  goal_service : 'service;
  goal_config : 'config -> goal_extension_config;
}

type 'client goal_metrics = { metrics_client : 'client option }

let goal_metrics_default = { metrics_client = None }

type 'inner goal_runtime_handle = { runtime_inner : 'inner }

type ('analytics, 'accounting) goal_runtime_config = {
  runtime_analytics : 'analytics;
  runtime_enabled : bool;
  runtime_tools_available_for_thread : bool;
  runtime_tools_visible_for_thread : bool;
  runtime_root_accounting_state : 'accounting option;
}

type active_goal_stop_reason =
  | Stop_turn_error
  | Stop_usage_limit
  | Stop_execution_unavailable of { expected_goal_id : string }
  | Stop_empty_response

type 'goal accounted_goal_progress = {
  accounted_goal : 'goal;
  accounted_goal_id : string;
}

type 'status previous_goal_snapshot = {
  previous_goal_id : string;
  previous_status : 'status;
  previous_objective : string;
}

type ('kind, 'state_db, 'accounting, 'analytics, 'emitter, 'metrics)
  goal_tool_executor = {
  executor_execution_allowed : bool;
  executor_exposure : string;
  executor_kind : 'kind;
  executor_thread_id : string;
  executor_state_db : 'state_db;
  executor_accounting_state : 'accounting;
  executor_analytics : 'analytics;
  executor_event_emitter : 'emitter;
  executor_metrics : 'metrics;
  executor_max_goal_token_budget : int option;
}

type create_goal_request = {
  create_objective : string;
  create_token_budget : int option;
}

(* serde snake_case; token_budget may be absent or null. *)
let create_goal_request_of_json = function
  | Json.Object fields -> (
      match List.assoc_opt "objective" fields with
      | Some (Json.String objective) ->
          let token_budget =
            match List.assoc_opt "token_budget" fields with
            | Some (Json.Int value) -> Some value
            | _ -> None
          in
          Ok
            {
              create_objective = objective;
              create_token_budget = token_budget;
            }
      | _ -> Error "create_goal: missing field objective")
  | _ -> Error "create_goal: expected object"

let create_goal_request_to_json request =
  Json.Object
    [
      ("objective", Json.String request.create_objective);
      ( "token_budget",
        match request.create_token_budget with
        | None -> Json.Null
        | Some budget -> Json.Int budget );
    ]

(* ---- word-boundary recount additions:
   REFRESH_REQUEST_TIMEOUT, OAuthStore, OAuthStoreLock,
   ByteStream, SendElicitation, TaskError ---- *)

let refresh_request_timeout_secs = 45

type oauth_store = Store_file | Store_secrets

let oauth_store_lock_filename = function
  | Store_file -> "file-store.lock"
  | Store_secrets -> "secrets-store.lock"

let oauth_store_to_string = function
  | Store_file -> "fallback file"
  | Store_secrets -> "encrypted secrets"

(* Fields drop in declaration order: file closes before hold
   telemetry is recorded. *)
type ('file, 'hold) oauth_store_lock = {
  store_lock_file : 'file;
  store_lock_hold : 'hold option;
}

let oauth_store_lock_drop lock ~close_file ~record_hold =
  close_file lock.store_lock_file;
  Option.iter record_hold lock.store_lock_hold

type ('read, 'write) byte_stream = {
  byte_stream_read : 'read;
  byte_stream_write : 'write;
}

type ('request_id, 'elicitation, 'response) send_elicitation =
  'request_id -> 'elicitation -> ('response, string) result

(* Debug shows only the error code, never private task
   details. *)
type 'error_data task_error = { task_error_data : 'error_data }

let task_error_debug code_of error = string_of_int (code_of error.task_error_data)
