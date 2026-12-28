(* Completeness deepening round 9 (2026-12-24, tools line):
   pub type/const layer remaining after round 8.  This module
   bodies the 91 codex-mcp occurrences absent by
   word-boundary census (upstream codex 52baeae).  Field order, serde
   camelCase/renames, defaults, cache-key identity semantics
   and error wording are upstream-verbatim; host-owned
   effects (clients, configs, channels, credentials) are type
   parameters or callbacks.  ococ overlap: registered only,
   no replacement. *)

module Json = Codex_json

let bodied_occurrences = 91

let opt_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let opt_string_json = function
  | None -> Json.Null
  | Some value -> Json.String value

(* ---- auth.rs: McpAuthProvider, RuntimeMcpAuth ---- *)

type ('credentials, 'runtime) mcp_auth_provider =
  | Auth_credentials of 'credentials
  | Auth_runtime of 'runtime

let mcp_auth_provider_is_runtime = function
  | Auth_credentials _ -> false
  | Auth_runtime _ -> true

type ('slot, 'mode, 'auth, 'client_auth) runtime_mcp_auth = {
  runtime_auth_slot : 'slot;
  runtime_auth_mode : 'mode;
  runtime_auth : 'auth;
  runtime_auth_client_auth : 'client_auth option ref;
}

(* OnceCell: the first initialized client auth wins. *)
let runtime_mcp_auth_get_or_init auth init =
  match !(auth.runtime_auth_client_auth) with
  | Some client_auth -> client_auth
  | None ->
      let client_auth = init () in
      auth.runtime_auth_client_auth := Some client_auth;
      client_auth

(* ---- auth_elicitation.rs: connector auth-failure meta keys,
   CodexAppsConnectorAuthFailure, CodexAppsAuthElicitation,
   CodexAppsAuthElicitationPlan ---- *)

let connector_auth_failure_is_auth_failure_key = "is_auth_failure"
let connector_auth_failure_auth_reason_key = "auth_reason"
let connector_auth_failure_connector_id_key = "connector_id"
let connector_auth_failure_link_id_key = "link_id"
let connector_auth_failure_error_code_key = "error_code"
let connector_auth_failure_error_http_status_code_key =
  "error_http_status_code"

let connector_auth_failure_error_action_key = "error_action"

type codex_apps_connector_auth_failure = {
  failure_connector_id : string;
  failure_connector_name : string;
  failure_install_url : string;
  failure_auth_reason : string option;
  failure_link_id : string option;
  failure_error_code : string option;
  failure_error_http_status_code : int option;
  failure_error_action : string option;
}

(* Meta object carries is_auth_failure=true plus each present
   optional under its connector key; absent optionals omitted. *)
let codex_apps_connector_auth_failure_meta failure =
  let opt_string key = function
    | None -> []
    | Some value -> [ (key, Json.String value) ]
  in
  Json.Object
    ([ (connector_auth_failure_is_auth_failure_key, Json.Bool true);
       (connector_auth_failure_connector_id_key,
        Json.String failure.failure_connector_id) ]
    @ opt_string connector_auth_failure_auth_reason_key
        failure.failure_auth_reason
    @ opt_string connector_auth_failure_link_id_key failure.failure_link_id
    @ opt_string connector_auth_failure_error_code_key
        failure.failure_error_code
    @ opt_field connector_auth_failure_error_http_status_code_key
        (Option.map
           (fun code -> Json.Int code)
           failure.failure_error_http_status_code)
    @ opt_string connector_auth_failure_error_action_key
        failure.failure_error_action)

type codex_apps_auth_elicitation = {
  elicitation_meta : Json.t;
  elicitation_message : string;
  elicitation_url : string;
  elicitation_id : string;
}

type codex_apps_auth_elicitation_plan = {
  plan_auth_failure : codex_apps_connector_auth_failure;
  plan_elicitation : codex_apps_auth_elicitation;
}

(* ---- binding.rs: McpCallSource, PreparedMcpCall,
   McpPermissionSource ---- *)

type ('snapshot, 'metadata) mcp_call_source = {
  call_source_snapshot : 'snapshot;
  call_source_metadata : 'metadata;
  call_source_plugin_id : string option;
  call_source_selected_plugin_server : bool;
}

type ('connections, 'client, 'config, 'snapshot, 'tool_info, 'metadata)
  prepared_mcp_call = {
  prepared_connections : 'connections;
  prepared_client : 'client;
  prepared_config : 'config;
  prepared_catalog_snapshot : 'snapshot;
  prepared_tool_info : 'tool_info;
  prepared_server_metadata : 'metadata;
  prepared_plugin_id : string option;
  prepared_selected_plugin_server : bool;
}

type ('sandbox, 'profile) mcp_permission_source =
  | Permission_environment of {
      environment_id : string;
      sandbox : 'sandbox;
    }
  | Permission_thread of { profile : 'profile; host_cwd : string }

let mcp_permission_source_is_environment = function
  | Permission_environment _ -> true
  | Permission_thread _ -> false

(* ---- binding_clients.rs: McpResourceListing,
   McpBindingClients ---- *)

type ('key, 'item) mcp_resource_listing = {
  listing_by_server : ('key * 'item list) list;
  listing_deferred_servers : 'key list;
}

type ('key, 'client) mcp_binding_clients = {
  binding_clients : ('key * 'client) list;
  binding_deferred_servers : 'key list;
}

let mcp_binding_clients_default = { binding_clients = []; binding_deferred_servers = [] }

let mcp_binding_clients_ready binding key =
  List.assoc_opt key binding.binding_clients

let mcp_binding_clients_is_deferred binding key =
  List.mem key binding.binding_deferred_servers

(* ---- catalog.rs: McpServerExposure, McpPluginAttribution,
   McpServerSource, McpEnvironmentAuthority,
   McpServerConflictAction, McpServerConflict,
   McpCatalogBuilder, ResolvedMcpServer,
   ResolvedMcpCatalog ---- *)

type mcp_server_exposure = Legacy | Environment_qualified

let mcp_server_exposure_default = Legacy

type mcp_plugin_attribution = {
  attribution_plugin_id : string;
  attribution_display_name : string;
  attribution_agent_plugin : bool;
  attribution_host_root : string option;
}

type mcp_server_source =
  | Source_plugin of mcp_plugin_attribution
  | Source_selected_plugin of mcp_plugin_attribution
  | Source_config
  | Source_compatibility of { id : string }
  | Source_extension of { id : string; host_owned_apps : bool }

let mcp_server_source_is_selected_plugin = function
  | Source_selected_plugin _ -> true
  | _ -> false

type 'policy mcp_environment_authority =
  | Authority_unrestricted
  | Authority_restricted of 'policy
  | Authority_selected_plugins_only
  | Authority_unavailable

(* Selected plugins may run without attaching the executor;
   unavailable authority admits nothing. *)
let mcp_environment_authority_admits authority ~selected_plugin =
  match authority with
  | Authority_unrestricted | Authority_restricted _ -> true
  | Authority_selected_plugins_only -> selected_plugin
  | Authority_unavailable -> false

type mcp_server_conflict_action =
  | Conflict_register of mcp_server_source
  | Conflict_remove of mcp_server_source

type 'key mcp_server_conflict = {
  conflict_server_key : 'key;
  conflict_outcome : mcp_server_conflict_action;
  conflict_contenders : mcp_server_conflict_action list;
}

type ('action, 'requirement_source, 'ema_idp) mcp_catalog_builder = {
  builder_exposure : mcp_server_exposure;
  builder_actions : 'action list;
  builder_disabled_server_names : string list;
  builder_requirements_disabled_server_names :
    (string * 'requirement_source) list;
  builder_ema_idp : 'ema_idp option;
}

let mcp_catalog_builder_default =
  {
    builder_exposure = mcp_server_exposure_default;
    builder_actions = [];
    builder_disabled_server_names = [];
    builder_requirements_disabled_server_names = [];
    builder_ema_idp = None;
  }

(* Disabled names are a BTreeSet: sorted, deduplicated. *)
let mcp_catalog_builder_disable builder name =
  if List.mem name builder.builder_disabled_server_names then builder
  else
    {
      builder with
      builder_disabled_server_names =
        List.sort String.compare (name :: builder.builder_disabled_server_names);
    }

type ('key, 'config, 'credential_policy, 'protocol_mode, 'auth_provider,
      'request_hook)
  resolved_mcp_server = {
  resolved_key : 'key;
  resolved_source : mcp_server_source;
  resolved_config : 'config;
  resolved_credential_policy : 'credential_policy;
  resolved_protocol_mode : 'protocol_mode option;
  resolved_request_auth_provider : 'auth_provider option;
  resolved_request_hook : 'request_hook option;
}

type ('action, 'requirement_source, 'ema_idp, 'key, 'server, 'conflict)
  resolved_mcp_catalog = {
  catalog_exposure : mcp_server_exposure;
  catalog_actions : 'action list;
  catalog_disabled_server_names : string list;
  catalog_requirements_disabled_server_names :
    (string * 'requirement_source) list;
  catalog_ema_idp : 'ema_idp option;
  catalog_servers : ('key * 'server) list;
  catalog_conflicts : 'conflict list;
}

let resolved_mcp_catalog_default =
  {
    catalog_exposure = mcp_server_exposure_default;
    catalog_actions = [];
    catalog_disabled_server_names = [];
    catalog_requirements_disabled_server_names = [];
    catalog_ema_idp = None;
    catalog_servers = [];
    catalog_conflicts = [];
  }

let resolved_mcp_catalog_server catalog key =
  List.assoc_opt key catalog.catalog_servers

(* ---- client_tool_catalog.rs: CodexAppsToolSnapshot,
   ToolCatalogSnapshot, ClientToolCatalogRevision ---- *)

type 'tool codex_apps_tool_snapshot = {
  apps_snapshot_tools : 'tool list;
  apps_snapshot_model_visible_tool_names : string list;
}

let codex_apps_tool_snapshot_is_model_visible snapshot name =
  List.mem name snapshot.apps_snapshot_model_visible_tool_names

type 'tool tool_catalog_snapshot = {
  snapshot_revision : int;
  snapshot_tools : 'tool list;
  snapshot_meta : Json.t option;
}

type 'catalog client_tool_catalog_revision = {
  revision_catalog : 'catalog;
  revision_number : int;
}

(* Identity includes the client: equal revisions on different
   clients are different keys. *)
let client_tool_catalog_revision_equal ~same_catalog left right =
  same_catalog left.revision_catalog right.revision_catalog
  && left.revision_number = right.revision_number

(* ---- connection_manager.rs: PreviousMcpConnections;
   connection_manager/network_policy.rs:
   NetworkPolicyMetadataProvider;
   connection_manager/tool_catalog.rs: BindingCatalogRevision ---- *)

type 'connections previous_mcp_connections = {
  previous_connections : 'connections;
  previous_same_owner : bool;
}

type ('profile, 'metadata) network_policy_metadata_provider = {
  metadata_for_call : 'profile -> string -> ('metadata, string) result;
}

type 'revision binding_catalog_revision =
  | Binding_ready of 'revision
  | Binding_cached of int

(* ---- connection_pool.rs: McpConnectionPool, ConnectionKey,
   SharingNegotiation ---- *)

(* Weak entries: dead entries are pruned on access. *)
type 'entry mcp_connection_pool = { pool_entries : 'entry option list ref }

let mcp_connection_pool_default () = { pool_entries = ref [] }

let mcp_connection_pool_live pool =
  let live = List.filter_map (fun entry -> entry) !(pool.pool_entries) in
  pool.pool_entries := List.map (fun entry -> Some entry) live;
  live

type ('identity, 'account, 'auth_state) connection_key = {
  connection_server_name : string;
  connection_identity : 'identity;
  connection_account : 'account;
  connection_auth_state : 'auth_state option;
  connection_startup_timeout_ms : int;
  connection_catalog_item_limit : int;
}

(* Callback detaches after sharing; declining releases waiters
   through the cancellation flag. *)
type 'callback sharing_negotiation = {
  negotiation_callback : 'callback option ref;
  negotiation_sharing_declined : bool ref;
}

let sharing_negotiation_new callback =
  {
    negotiation_callback = ref (Some callback);
    negotiation_sharing_declined = ref false;
  }

let sharing_negotiation_decline negotiation =
  negotiation.negotiation_sharing_declined := true;
  negotiation.negotiation_callback := None

let sharing_negotiation_accept negotiation =
  negotiation.negotiation_callback := None

(* ---- elicitation.rs: ElicitationReviewRequest,
   ElicitationReviewer, ElicitationReviewerHandle,
   ElicitationLifecycle, ElicitationAuthority ---- *)

type ('key, 'request_id, 'elicitation) elicitation_review_request = {
  review_server_key : 'key;
  review_server_name : string;
  review_request_id : 'request_id;
  review_elicitation : 'elicitation;
  review_traceparent : string option;
}

type ('key, 'request_id, 'elicitation, 'response) elicitation_reviewer = {
  review :
    ('key, 'request_id, 'elicitation) elicitation_review_request ->
    ('response option, string) result;
}

type ('key, 'request_id, 'elicitation, 'response) elicitation_reviewer_handle =
  ('key, 'request_id, 'elicitation, 'response) elicitation_reviewer

type 'register elicitation_lifecycle = {
  lifecycle_register : 'register;
}

type ('config, 'reviewer, 'lifecycle) elicitation_authority = {
  authority_config : 'config;
  authority_reviewer : 'reviewer option;
  authority_lifecycle : 'lifecycle option;
}

(* ---- ema_auth.rs: EmaAuthContext, EmaConnectionAuth;
   ema_token_source.rs: EnterpriseTokenSource ---- *)

type ('auth, 'error) ema_auth_context = ('auth, 'error) result

type ('owner, 'authority, 'store_mode, 'snapshot) ema_connection_auth = {
  ema_owner : 'owner;
  ema_authority : 'authority;
  ema_store_mode : 'store_mode;
  ema_local_grant : 'snapshot option ref;
}

(* The original credential generation is kept across storage
   policy changes: first snapshot wins. *)
let ema_connection_auth_local_grant auth snapshot =
  match !(auth.ema_local_grant) with
  | Some existing -> existing
  | None ->
      auth.ema_local_grant := Some snapshot;
      snapshot

type ('registration, 'credentials, 'auth, 'http_client) enterprise_token_source = {
  token_source_endpoint : string;
  token_source_registration : 'registration;
  token_source_credentials : 'credentials;
  token_source_auth : 'auth;
  token_source_http_client : 'http_client;
}

(* ---- event_stream.rs: EventStreamConnectionSettings,
   McpEventStreamOpener; executor_environment_http_client.rs:
   ExecutorEnvironmentHttpClient; lib.rs:
   CodexAppsToolsCacheKey ---- *)

type ('server, 'store_mode, 'keyring, 'refresh_mode, 'context, 'environment,
      'auth_provider, 'auth_manager, 'auth, 'protocol_mode, 'extensions)
  event_stream_connection_settings = {
  stream_server : 'server;
  stream_store_mode : 'store_mode;
  stream_keyring_backend_kind : 'keyring;
  stream_oauth_refresh_mode : 'refresh_mode;
  stream_runtime_context : 'context;
  stream_resolved_environment : ('environment option, string) result;
  stream_auth_provider : 'auth_provider option;
  stream_auth_manager : 'auth_manager option;
  stream_auth : 'auth option;
  stream_protocol_mode : 'protocol_mode;
  stream_client_mcp_extensions : 'extensions;
}

type 'settings mcp_event_stream_opener = {
  opener_connection : 'settings;
  opener_cancellation_receiver : bool ref;
  opener_cancel_on_server_removal : bool ref;
}

let mcp_event_stream_opener_cancel_on_removal opener =
  opener.opener_cancel_on_server_removal := true

type 'http_client executor_environment_http_client = {
  executor_bearer_token_env_var : string;
  executor_http_client : 'http_client;
}

type 'connector_runtime_context_key codex_apps_tools_cache_key =
  'connector_runtime_context_key

(* ---- mcp/auth.rs: McpOAuthLoginConfig, McpOAuthLoginSupport,
   McpOAuthScopesSource, ResolvedMcpOAuthScopes,
   McpAuthStatusEntry ---- *)

type 'callback_mode mcp_oauth_login_config = {
  login_url : string;
  login_http_headers : (string * string) list option;
  login_env_http_headers : (string * string) list option;
  login_discovered_scopes : string list option;
  login_callback_mode : 'callback_mode;
}

type 'callback_mode mcp_oauth_login_support =
  | Login_supported of 'callback_mode mcp_oauth_login_config
  | Login_unsupported
  | Login_unknown of string

type mcp_oauth_scopes_source = Explicit | Configured | Discovered | Empty

type resolved_mcp_oauth_scopes = {
  resolved_scopes : string list;
  resolved_scopes_source : mcp_oauth_scopes_source;
}

(* Explicit beats configured beats discovered; an empty
   explicit list still wins over discovery. *)
let resolved_mcp_oauth_scopes_resolve ~explicit ~configured ~discovered =
  match explicit with
  | Some scopes -> { resolved_scopes = scopes; resolved_scopes_source = Explicit }
  | None -> (
      match configured with
      | Some scopes ->
          { resolved_scopes = scopes; resolved_scopes_source = Configured }
      | None -> (
          match discovered with
          | Some scopes ->
              { resolved_scopes = scopes; resolved_scopes_source = Discovered }
          | None -> { resolved_scopes = []; resolved_scopes_source = Empty }))

type ('config, 'state) mcp_auth_status_entry = {
  status_entry_config : 'config option;
  status_entry_auth_state : 'state;
}

(* ---- mcp/mod.rs: McpSnapshotDetail,
   McpPermissionPromptAutoApproveContext, McpServerPermissions,
   McpClientConfig ---- *)

type mcp_snapshot_detail = Full | Tools_and_auth_only

let mcp_snapshot_detail_default = Full

type 'approval mcp_permission_prompt_auto_approve_context = {
  auto_approve_tool_approval_mode : 'approval option;
}

let mcp_permission_prompt_auto_approve_context_default =
  { auto_approve_tool_approval_mode = None }

type 'sandbox mcp_server_permissions =
  | Permissions_thread
  | Permissions_environment of 'sandbox

type ('protocol_mode, 'capability) mcp_client_config = {
  client_chatgpt_base_url : string;
  client_requires_read_only_mcp_tools : bool;
  client_protocol_mode : 'protocol_mode;
  client_discover_local_stdio : bool;
  client_mcp_tool_list_changed : bool;
  client_elicitation_capability : 'capability;
}

(* ---- pagination.rs: MAX_CODEX_APPS_TOOL_CATALOG_ITEMS ---- *)

let max_codex_apps_tool_catalog_items = 8_192

let codex_apps_tool_catalog_within_limit count =
  count <= max_codex_apps_tool_catalog_items

(* ---- plugin_config.rs: PluginMcpServerParseError,
   PluginMcpConfigParseOutcome ---- *)

type plugin_mcp_server_parse_error = {
  parse_error_name : string;
  parse_error_message : string;
}

type 'config plugin_mcp_config_parse_outcome = {
  outcome_servers : (string * 'config) list;
  outcome_errors : plugin_mcp_server_parse_error list;
}

let plugin_mcp_config_parse_outcome_default =
  { outcome_servers = []; outcome_errors = [] }

(* Servers are a BTreeMap: kept sorted by name. *)
let plugin_mcp_config_parse_outcome_add outcome name config =
  {
    outcome with
    outcome_servers =
      List.sort
        (fun (left, _) (right, _) -> String.compare left right)
        ((name, config) :: List.remove_assoc name outcome.outcome_servers);
  }

(* ---- resource_client.rs: McpResourcePage,
   McpResourceReadResult, McpEventDefinition,
   McpEventCatalogSnapshot, McpEventNotification,
   McpResourceClientCacheKey, McpResourceServerCacheKey,
   McpResourceClientAuthKey ---- *)

type 'resource mcp_resource_page = {
  page_resources : 'resource list;
  page_next_cursor : string option;
}

type 'content mcp_resource_read_result = {
  read_contents : 'content list;
}

type mcp_event_definition = {
  event_name : string;
  event_description : string;
  event_delivery : string list;
  event_input_schema : Json.t;
  event_payload_schema : Json.t;
}

(* serde rename_all = "camelCase". *)
let mcp_event_definition_to_json definition =
  Json.Object
    [
      ("name", Json.String definition.event_name);
      ("description", Json.String definition.event_description);
      ( "delivery",
        Json.Array
          (List.map (fun mode -> Json.String mode) definition.event_delivery) );
      ("inputSchema", definition.event_input_schema);
      ("payloadSchema", definition.event_payload_schema);
    ]

type 'cache_key mcp_event_catalog_snapshot = {
  event_snapshot_cache_key : 'cache_key;
  event_snapshot_events : mcp_event_definition list;
}

type mcp_event_notification = {
  notification_method : string;
  notification_params : Json.t option;
}

(* Weak connection-set identity: [None] once the set is gone,
   and the key never keeps it alive. *)
type 'connection_set mcp_resource_client_cache_key = {
  resource_client_connection_set : 'connection_set option;
}

let mcp_resource_client_cache_key_is_live key =
  Option.is_some key.resource_client_connection_set

type 'connection mcp_resource_server_cache_key = {
  resource_server_connection : 'connection option;
  resource_server_generation : int;
}

type mcp_resource_client_auth_key = {
  auth_key_generation : int;
  auth_key_server : string;
  auth_key_available : bool;
}

(* ---- rmcp_client.rs: metric consts, ManagedClientFuture ---- *)

let mcp_tools_list_duration_metric = "codex.mcp.tools.list.duration_ms"

let mcp_tools_fetch_uncached_duration_metric =
  "codex.mcp.tools.fetch_uncached.duration_ms"

(* Shared future: the result is computed once and replayed. *)
type ('client, 'error) managed_client_future = {
  managed_future : unit -> ('client, 'error) result;
  managed_cached : ('client, 'error) result option ref;
}

let managed_client_future_new future =
  { managed_future = future; managed_cached = ref None }

let managed_client_future_get future =
  match !(future.managed_cached) with
  | Some result -> result
  | None ->
      let result = future.managed_future () in
      future.managed_cached := Some result;
      result

(* ---- runtime.rs: McpStartupPolicy, McpToolStartup,
   McpToolCallResult, McpRuntimeInput, McpPublicationGate;
   runtime/status.rs: McpStatusSelection ---- *)

type mcp_startup_policy =
  | Eager
  | Eager_without_apps_reconnect
  | Defer_cached_stdio
  | Defer_cached_servers
  | Retry_failed_http

let mcp_startup_policy_defers_cached = function
  | Defer_cached_stdio | Defer_cached_servers -> true
  | Eager | Eager_without_apps_reconnect | Retry_failed_http -> false

type mcp_tool_startup = Wait | Skip_dormant_repl_cleanup

type 'result mcp_tool_call_result = {
  call_result : 'result;
  call_source_tool_namespace : string option;
}

type ('network_policy, 'config, 'root, 'key, 'server, 'event_sender, 'context,
      'apps_cache, 'catalog_cache, 'cache_key, 'extensions, 'auth,
      'auth_manager, 'runtime_auth, 'reviewer, 'lifecycle)
  mcp_runtime_input = {
  input_network_policy_metadata : 'network_policy option;
  input_startup_policy : mcp_startup_policy;
  input_config : 'config;
  input_plugins_available : bool;
  input_ready_selected_capability_roots : 'root list;
  input_mcp_servers : ('key * 'server) list;
  input_submit_id : string;
  input_tx_event : 'event_sender option;
  input_startup_cancellation_token : unit -> bool;
  input_runtime_context : 'context;
  input_codex_apps_tools_cache : 'apps_cache;
  input_tool_catalog_cache : 'catalog_cache;
  input_codex_apps_tools_cache_key : 'cache_key;
  input_client_mcp_extensions : 'extensions;
  input_auth : 'auth option;
  input_auth_manager : 'auth_manager option;
  input_runtime_auth : 'runtime_auth option;
  input_elicitation_reviewer : 'reviewer option;
  input_elicitation_lifecycle : 'lifecycle option;
}

(* [None] before first publication; once published the gate
   stays open. *)
type mcp_publication_gate = { gate_published : bool option ref }

let mcp_publication_gate_new () = { gate_published = ref None }

let mcp_publication_gate_publish gate = gate.gate_published := Some true

let mcp_publication_gate_is_published gate =
  match !(gate.gate_published) with Some true -> true | _ -> false

type ('runtime, 'config, 'key, 'server, 'context) mcp_status_selection = {
  selection_runtime : 'runtime;
  selection_config : 'config;
  selection_servers : ('key * 'server) list;
  selection_context : 'context;
}

(* ---- server.rs: McpCredentialPolicy, McpServerMetadata ---- *)

type mcp_credential_policy = Host_fallback_allowed | Executor_only

(* Executor-discovered names must never resolve in the host
   environment. *)
let mcp_credential_policy_allows_host_lookup = function
  | Host_fallback_allowed -> true
  | Executor_only -> false

type ('key, 'origin, 'approval) mcp_server_metadata = {
  metadata_server_key : 'key;
  metadata_environment_id : string;
  metadata_pollutes_memory : bool;
  metadata_origin : 'origin option;
  metadata_supports_parallel_tool_calls : bool;
  metadata_default_tools_approval_mode : 'approval option;
  metadata_tool_approval_modes : (string * 'approval) list;
}

let mcp_server_metadata_approval_mode metadata tool_name =
  match List.assoc_opt tool_name metadata.metadata_tool_approval_modes with
  | Some mode -> Some mode
  | None -> metadata.metadata_default_tools_approval_mode

(* ---- tool_catalog_cache.rs: McpToolCatalogFetchTicket;
   tool_request_meta.rs: McpToolRequestMetaProvider,
   McpToolRequestMetaHook ---- *)

type 'revision mcp_tool_catalog_fetch_ticket = {
  ticket_tool_list_revision : 'revision option;
  ticket_generation : int;
}

type mcp_tool_request_meta_provider = {
  meta_value : string -> string -> string -> Json.t -> (Json.t, string) result;
}

type 'transport mcp_tool_request_meta_hook = {
  hook_server_name : string;
  hook_source : mcp_server_source;
  hook_transport : 'transport;
  hook_tool_name : string;
  hook_key : string;
  hook_provider : mcp_tool_request_meta_provider;
}

(* Existing metadata cannot be overwritten. *)
let mcp_tool_request_meta_hook_apply hook meta value =
  if List.mem_assoc hook.hook_key meta then
    Error ("metadata key already present: " ^ hook.hook_key)
  else Ok ((hook.hook_key, value) :: meta)

(* ---- word-boundary recount additions: McpRequestAuth,
   McpBindingCatalog, TestServer, CodexAppsToolsCache,
   DEFAULT_OPTIONAL_MCP_STARTUP_GRACE, DEFAULT_STARTUP_TIMEOUT,
   DEFAULT_TOOL_TIMEOUT, CODEX_APPS_RECONNECT_INITIAL_BACKOFF,
   McpToolCatalogCache, TrustedAccessContext ---- *)

type 'error mcp_request_auth = {
  auth_owner_key : unit -> (string, 'error) result;
  auth_add_headers :
    (string * string) list -> ((string * string) list * string, 'error) result;
}

type ('tool, 'key, 'prepared) mcp_binding_catalog = {
  binding_catalog_tools : 'tool list;
  binding_catalog_calls : ('key * (string * 'prepared) list) list;
}

let mcp_binding_catalog_default =
  { binding_catalog_tools = []; binding_catalog_calls = [] }

let mcp_binding_catalog_call catalog key tool_name =
  match List.assoc_opt key catalog.binding_catalog_calls with
  | None -> None
  | Some calls -> List.assoc_opt tool_name calls

(* connection_pool_tests fixture: one "test" tool by default,
   listing gates start closed (0 permits). *)
type 'tool test_server = {
  test_server_tools : 'tool list ref;
  test_server_block_listing : bool ref;
  test_server_started_listings : int ref;
  test_server_cancelled_listings : int ref;
}

let test_server_default test_tool =
  {
    test_server_tools = ref [ test_tool ];
    test_server_block_listing = ref false;
    test_server_started_listings = ref 0;
    test_server_cancelled_listings = ref 0;
  }

type 'manager codex_apps_tools_cache = 'manager

let default_optional_mcp_startup_grace_secs = 1
let default_startup_timeout_secs = 30
let default_tool_timeout_secs = 300
let codex_apps_reconnect_initial_backoff_secs = 1
let codex_apps_reconnect_max_backoff_secs = 30

(* Exponential reconnect backoff capped at the max. *)
let codex_apps_reconnect_backoff_secs consecutive_failures =
  let shift = min consecutive_failures 5 in
  min codex_apps_reconnect_max_backoff_secs
    (codex_apps_reconnect_initial_backoff_secs lsl shift)

(* LRU entries, most-recent first; capacity at least 1. *)
type ('identity, 'entry) mcp_tool_catalog_cache = {
  catalog_cache_capacity : int;
  catalog_cache_entries : ('identity * 'entry) list ref;
}

let mcp_tool_catalog_cache_new capacity =
  {
    catalog_cache_capacity = max 1 capacity;
    catalog_cache_entries = ref [];
  }

let mcp_tool_catalog_cache_put cache identity entry =
  let rest =
    List.filter (fun (key, _) -> key <> identity) !(cache.catalog_cache_entries)
  in
  let entries = (identity, entry) :: rest in
  let rec take count = function
    | [] -> []
    | _ when count <= 0 -> []
    | head :: tail -> head :: take (count - 1) tail
  in
  cache.catalog_cache_entries := take cache.catalog_cache_capacity entries

let mcp_tool_catalog_cache_get cache identity =
  List.assoc_opt identity !(cache.catalog_cache_entries)

type ('auth, 'auth_manager, 'http_client, 'runtime_auth) trusted_access_context =
  {
    trusted_auth : 'auth;
    trusted_auth_manager : 'auth_manager;
    trusted_chatgpt_base_url : string;
    trusted_http_client : 'http_client;
    trusted_runtime_auth : 'runtime_auth option;
  }

(* from_runtime: only ChatGPT auth modes qualify, and an
   auth manager must be present. *)
let trusted_access_context_from_runtime ~auth_mode ~auth ~auth_manager make =
  match (auth_mode, auth, auth_manager) with
  | ("chatgpt" | "chatgpt_auth_tokens"), Some auth, Some auth_manager ->
      Some (make auth auth_manager)
  | _ -> None
