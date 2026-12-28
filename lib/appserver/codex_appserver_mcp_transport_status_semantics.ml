(* Completeness deepening round 18 (appserver line): behavioral
   1:1 transcription of the last twenty backend/long-tail-note
   Partial modules on the codex-mcp/transport side: auth-change
   forwarding, Codex Apps naming, event-stream opening, executor
   and docs HTTP wrappers, sandbox probe, server keys, tool
   request metadata, required/status/startup connection logic,
   binding clients, network-policy metadata, managed-client
   leases, runtime status selection, the codex-mcp crate surface,
   and transport daemon recovery/shutdown/lib (openai/codex
   52baeae).  Pure decisions, gates, error mapping and wire
   shapes are transcribed; live MCP connections, OAuth and daemon
   processes stay in COVERAGE.md.  Overlap registered only; no
   ococ code linked. *)

let transcribed_modules =
  [
    ("codex-mcp/src/auth_changes.rs", 62);
    ("codex-mcp/src/codex_apps.rs", 70);
    ("codex-mcp/src/event_stream.rs", 160);
    ("codex-mcp/src/executor_environment_http_client.rs", 45);
    ("codex-mcp/src/openai_docs_source_attribution.rs", 56);
    ("codex-mcp/src/sandbox_executable.rs", 50);
    ("codex-mcp/src/server_key.rs", 55);
    ("codex-mcp/src/tool_request_meta.rs", 75);
    ("codex-mcp/src/connection_manager/required.rs", 71);
    ("codex-mcp/src/connection_manager/status.rs", 73);
    ("codex-mcp/src/rmcp_client/status.rs", 46);
    ("app-server-transport/src/daemon_recovery.rs", 85);
    ("app-server-transport/src/daemon_shutdown.rs", 53);
    ("app-server-transport/src/lib.rs", 54);
    ("codex-mcp/src/binding_clients.rs", 186);
    ("codex-mcp/src/lib.rs", 167);
    ("codex-mcp/src/connection_manager/network_policy.rs", 85);
    ("codex-mcp/src/connection_manager/startup.rs", 144);
    ("codex-mcp/src/rmcp_client/managed_client.rs", 178);
    ("codex-mcp/src/runtime/status.rs", 179);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let contains_substring needle s =
  let n = String.length needle and m = String.length s in
  let rec loop i =
    i + n <= m && (String.sub s i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let lowercase = String.lowercase_ascii

(* ---------- auth_changes.rs ---------- *)

(* Auth invalidations forward without credentials, only to
   servers advertising the experimental capability; the initial
   state sends immediately, later changes send on watch updates,
   and a failed delivery closes the connection. *)
let auth_change_capability = "codex/auth-change"
let auth_change_notification = "notifications/codex/authChanged"
let auth_change_send_timeout_secs = 5
let auth_change_payload_fields = [ "generation"; "ownerGeneration" ]
let auth_change_carries_credentials = false

let auth_change_watcher_started ~has_changes ~capability_advertised =
  has_changes && capability_advertised

let auth_change_delivery_failure =
  "MCP auth invalidation delivery failed; closing connection"

(* ---------- codex_apps.rs ---------- *)

(* sanitize_name (codex-utils-plugins): lowercase slug with every
   non-alphanumeric char as '-', edge dashes trimmed, empty
   falling back to "app", then dashes become underscores. *)
let sanitize_name name =
  let slug =
    String.map
      (fun c ->
        if
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9')
        then Char.lowercase_ascii c
        else '-')
      name
  in
  let n = String.length slug in
  let lo = ref 0 and hi = ref (n - 1) in
  while !lo < n && slug.[!lo] = '-' do
    incr lo
  done;
  while !hi >= !lo && slug.[!hi] = '-' do
    decr hi
  done;
  let slug =
    if !hi < !lo then "app" else String.sub slug !lo (!hi - !lo + 1)
  in
  String.map (fun c -> if c = '-' then '_' else c) slug

let trimmed_non_empty = function
  | Some value ->
      let value = String.trim value in
      if value = "" then None else Some value
  | None -> None

(* Title: strip a "<connector>_" prefix when something remains. *)
let normalize_codex_apps_tool_title ~connector_name value =
  match trimmed_non_empty connector_name with
  | None -> value
  | Some connector ->
      let prefix = connector ^ "_" in
      if starts_with prefix value && String.length value > String.length prefix
      then
        String.sub value (String.length prefix)
          (String.length value - String.length prefix)
      else value

(* Callable name: sanitize, then strip a sanitized connector name
   prefix, else a sanitized connector id prefix, each only when
   something remains. *)
let strip_non_empty_prefix prefix value =
  if
    prefix <> "" && starts_with prefix value
    && String.length value > String.length prefix
  then
    Some
      (String.sub value (String.length prefix)
         (String.length value - String.length prefix))
  else None

let normalize_codex_apps_callable_name ~tool_name ~connector_id
    ~connector_name =
  let tool_name = sanitize_name tool_name in
  let by_name =
    Option.bind (trimmed_non_empty connector_name) (fun name ->
        strip_non_empty_prefix (sanitize_name name) tool_name)
  in
  match by_name with
  | Some stripped -> stripped
  | None -> (
      match
        Option.bind (trimmed_non_empty connector_id) (fun id ->
            strip_non_empty_prefix (sanitize_name id) tool_name)
      with
      | Some stripped -> stripped
      | None -> tool_name)

(* Namespace: "<server>__<sanitized connector>" when a connector
   name is present (even blank), else the server name alone. *)
let normalize_codex_apps_callable_namespace ~server_name ~connector_name =
  match connector_name with
  | Some connector -> server_name ^ "__" ^ sanitize_name connector
  | None -> server_name

(* ---------- event_stream.rs ---------- *)

let event_stream_access_changed_error = "event subscription access changed"
let event_stream_account_changed_error = "event subscription account changed"
let codex_apps_mcp_server_name = "codex_apps"
let default_mcp_startup_timeout_secs = 30

(* Each stream opens its own client under the startup timeout
   (config value or the 30s default), unscoped codex_apps key,
   elicitation declined; access change races the open biased
   first. *)
let event_stream_startup_timeout ~configured =
  match configured with
  | Some secs -> secs
  | None -> default_mcp_startup_timeout_secs

let event_stream_elicitation_action = "decline"
let event_stream_access_change_wins_race = true

(* Auth match: agent-identity records must equal exactly and
   never match other kinds; otherwise account/user/workspace/
   fedramp must match, and without an account id the whole auth
   must equal.  Both absent matches. *)
let event_stream_auth_matches ~expected ~current =
  match (expected, current) with
  | `Agent_identity expected_record, `Agent_identity current_record ->
      expected_record = current_record
  | `Agent_identity _, _ | _, `Agent_identity _ -> false
  | `Absent, `Absent -> true
  | `Present expected, `Present current ->
      let account, user, workspace, fedramp, whole_equal = expected in
      let account', user', workspace', fedramp', _ = current in
      account = account' && user = user' && workspace = workspace'
      && fedramp = fedramp' && (account <> None || whole_equal)
  | _ -> false

(* wait_for_access_change: cancellation or an auth mismatch /
   closed change channel ends the wait; no auth manager waits
   forever on that arm. *)
let event_stream_wait_ends ~cancelled ~has_auth_manager ~auth_matches
    ~change_channel_closed =
  cancelled
  || (has_auth_manager && ((not auth_matches) || change_channel_closed))

(* ---------- executor_environment_http_client.rs ---------- *)

(* Every request (streaming or not) drops any existing
   authorization header case-insensitively and appends one whose
   value is "Bearer " plus the named env var at send time. *)
let executor_authorization_header_name = "authorization"
let executor_authorization_value_prefix = "Bearer "

let executor_headers_after_attach headers ~env_var =
  List.filter_map
    (fun (name, value) ->
      if lowercase name = executor_authorization_header_name then None
      else Some (name, value, None))
    headers
  @ [
      ( executor_authorization_header_name,
        executor_authorization_value_prefix,
        Some env_var );
    ]

(* ---------- openai_docs_source_attribution.rs ---------- *)

let openai_developer_docs_mcp_url = "https://developers.openai.com/mcp"

let openai_developer_docs_mcp_codex_url =
  "https://developers.openai.com/mcp?source=codex"

(* The wrapper installs only for the exact docs URL, and rewrites
   only exact-URL requests; everything else passes through. *)
let docs_attribution_wrapped url = url = openai_developer_docs_mcp_url

let docs_attributed_url url =
  if url = openai_developer_docs_mcp_url then
    openai_developer_docs_mcp_codex_url
  else url

(* ---------- sandbox_executable.rs ---------- *)

(* Probe per absolute path, cached once; capability is never
   inferred from name or PATH.  "--sandbox-state-json {}" before
   "--help" so unrelated parsers reject it; only exit status
   matters, stdio is null, 5s timeout, kill on drop. *)
let sandbox_probe_timeout_secs = 5
let sandbox_probe_args = [ "sandbox"; "--sandbox-state-json"; "{}"; "--help" ]
let sandbox_probe_cache_key = "absolute_executable_path"

let sandbox_probe_supported ~timed_out ~exit_success =
  (not timed_out) && exit_success

(* ---------- server_key.rs ---------- *)

type server_key = { name : string; scoped_environment_id : string option }

let server_key_unscoped name = { name; scoped_environment_id = None }

let server_key_in_environment ~environment name =
  { name; scoped_environment_id = Some environment }

(* Display is diagnostics only, never serialization or lookup;
   wire form renames name to server_name and skips absent scope. *)
let server_key_display key =
  match key.scoped_environment_id with
  | Some environment ->
      Printf.sprintf "%s (environment %s)" key.name environment
  | None -> key.name

let server_key_wire_fields key =
  "server_name"
  :: (match key.scoped_environment_id with
      | Some _ -> [ "scoped_environment_id" ]
      | None -> [])

let server_key_is_model_facing_name = false

(* ---------- tool_request_meta.rs ---------- *)

(* The hook fires only on the exact selected local registration:
   server name, tool name, default environment, catalog entry
   local with equal source and full transport.  Existing
   metadata cannot be overwritten; a provider error fails the
   call before dispatch. *)
let tool_request_meta_applies ~server_matches ~tool_matches
    ~default_environment ~catalog_present ~local_environment
    ~source_matches ~transport_matches =
  server_matches && tool_matches && default_environment
  && catalog_present && local_environment && source_matches
  && transport_matches

let tool_request_meta_missing_object_error =
  "missing MCP request metadata object"

let tool_request_meta_duplicate_error key =
  "MCP request metadata already contains " ^ key

let tool_request_meta_insert ~meta_is_object ~key_present key =
  if not meta_is_object then Error tool_request_meta_missing_object_error
  else if key_present then Error (tool_request_meta_duplicate_error key)
  else Ok ()

(* ---------- connection_manager/required.rs ---------- *)

let required_mcp_wait_span = "session_init.required_mcp_wait"
let required_mcp_readiness_phase = "required_startup"

(* A required server passes when its cached catalog is allowed
   and present, or its client starts; a missing registration and
   a startup failure each record one failure. *)
let required_server_outcome ~registered ~allows_cached ~cached_present
    ~client_ok ~client_error =
  if not registered then `Failure_not_initialized
  else if allows_cached && cached_present then `Pass
  else if client_ok then `Pass
  else `Failure client_error

let required_server_not_initialized_error server_display =
  Printf.sprintf "required MCP server `%s` was not initialized"
    server_display

let startup_outcome_error_message = function
  | `Cancelled -> "MCP startup cancelled"
  | `Failed error -> error

(* Failures join as "server: error" with "; " under one prefix. *)
let required_servers_error failures =
  "required MCP servers failed to initialize: "
  ^ String.concat "; "
      (List.map (fun (server, error) -> server ^ ": " ^ error) failures)

(* ---------- connection_manager/status.rs + rmcp_client/status.rs ---------- *)

(* Observing never starts a server: dormant and not cancelled is
   notStarted, otherwise the client status decides.  Disabled
   servers seed the map and live servers overwrite. *)
let connection_status_of ~dormant ~cancelled ~client_status =
  if dormant && not cancelled then "notStarted" else client_status

let connection_statuses ~disabled ~live =
  let without_live =
    List.filter (fun (name, _) -> not (List.mem_assoc name live)) disabled
  in
  without_live @ live

(* Retry only for a failed startup that is not authentication,
   not cancelled, and not managed by apps reconnect. *)
let has_failed_startup_for_retry servers =
  List.exists
    (fun (reconnect_managed, cancelled, outcome) ->
      (not reconnect_managed) && (not cancelled)
      &&
      match outcome with
      | `Failed_not_auth -> true
      | _ -> false)
    servers

(* A reusable status catalog needs fixed status credentials for
   the requested store and a connected/starting status. *)
let has_reusable_status_catalog ~registered ~fixed_credentials ~status =
  registered && fixed_credentials
  && (status = "connected" || status = "starting")

(* Client status: cancellation wins; an in-flight reconnect is
   starting; reconnect outcome beats the peeked outcome; a
   closed client is failed; auth-required, failed and cancelled
   map across; nothing yet is starting. *)
let rmcp_connection_status ~cancelled ~reconnect_in_flight
    ~reconnect_outcome ~peeked_outcome ~client_closed =
  if cancelled then "cancelled"
  else if reconnect_in_flight then "starting"
  else
    let outcome =
      match reconnect_outcome with
      | Some _ as present -> present
      | None -> peeked_outcome
    in
    match outcome with
    | Some `Ok -> if client_closed then "failed" else "connected"
    | Some `Auth_required -> "authenticationRequired"
    | Some `Failed -> "failed"
    | Some `Cancelled -> "cancelled"
    | None -> "starting"

(* ---------- daemon_recovery.rs ---------- *)

(* The candidate file is a JSON string set; interruption metadata
   rides inside it under the prefix so old servers skip the
   non-thread entry and no sidecar can go stale.  A missing file
   is the empty snapshot; interrupted entries survive only for
   loaded threads; writes are atomic and omit the metadata entry
   when nothing is interrupted. *)
let daemon_interruption_prefix = "codex-interrupted-v1:"
let daemon_recovery_missing_file_is_empty = true
let daemon_recovery_write_is_atomic = true

let daemon_recovery_partition entries =
  List.partition
    (fun entry -> starts_with daemon_interruption_prefix entry)
    entries

let daemon_recovery_interrupted_kept ~loaded thread_id =
  List.mem thread_id loaded

let daemon_recovery_saved_entries ~loaded ~interrupted_count
    ~snapshot_json =
  if interrupted_count = 0 then loaded
  else (daemon_interruption_prefix ^ snapshot_json) :: loaded

let daemon_interrupted_turn_fields =
  [
    "turn_id";
    "client_turn_id";
    "output_schema";
    "service_tier";
    "cyber_access_program";
    "local_environment";
  ]

(* Only local execution with thread-owned configuration continues
   automatically; older snapshots reload without continuation. *)
let daemon_interrupted_continues ~has_local_environment =
  has_local_environment

(* ---------- daemon_shutdown.rs + transport lib.rs ---------- *)

let daemon_shutdown_file_env = "CODEX_DAEMON_SHUTDOWN_FILE"
let daemon_shutdown_socket_env = "CODEX_DAEMON_SHUTDOWN_SOCKET"
let daemon_shutdown_poll_ms = 50
let daemon_shutdown_read_limit_bytes = 11

(* Only the intended pid consumes a request: contents must equal
   the pid text exactly (bounded read), consumption removes the
   file synchronously, and a vanished file is not an error.
   Without the env var the signal pends forever; the socket form
   is only for managed launches. *)
let daemon_shutdown_request_consumed ~file_present ~contents ~pid
    ~remove_outcome =
  if not file_present then false
  else if contents <> string_of_int pid then false
  else remove_outcome = `Removed

let daemon_shutdown_signal_pends_without_env = true
let daemon_shutdown_socket_managed_only = true

let transport_lib_reexports =
  [
    "ConnectionAuth";
    "ConnectionId";
    "OutgoingError";
    "OutgoingMessage";
    "OutgoingResponse";
    "QueuedOutgoingMessage";
    "AppServerStartupLock";
    "AppServerTransport";
    "AppServerTransportParseError";
    "CHANNEL_CAPACITY";
    "ConnectionOrigin";
    "DaemonShutdownAccess";
    "DaemonSocketFileGuard";
    "REMOTE_CONTROL_DISABLED_ENV_VAR";
    "RemoteControlDisabledByRequirements";
    "RemoteControlEnableError";
    "RemoteControlHandle";
    "RemoteControlPolicy";
    "RemoteControlStartConfig";
    "RemoteControlStartupMode";
    "RemoteControlUnavailable";
    "TransportEvent";
    "acquire_app_server_startup_lock";
    "app_server_control_socket_path";
    "app_server_startup_lock_path";
    "bind_private_daemon_socket";
    "daemon_recovery_file_path";
    "start_control_socket_acceptor";
    "start_remote_control";
    "start_stdio_connection";
    "start_websocket_acceptor";
    "take_remote_control_disabled_env";
    "verified_local_daemon_socket";
    "CompressionConnection";
    "WEBSOCKET_COMPRESSION_HEADER";
    "WebSocketCompression";
    "ZSTD_STREAM_PROTOCOL";
    "ZstdDecoder";
    "ZstdEncoder";
    "zstd_codec_pair";
  ]

(* ---------- binding_clients.rs ---------- *)

(* Deferred servers sort once at capture and filter per listing;
   ready clients list concurrently, failures and panics warn and
   drop that server, and single-server calls on a non-ready
   server error before dispatch. *)
let binding_deferred_servers_sorted = true

let binding_not_ready_error server_display =
  Printf.sprintf "MCP server '%s' was not ready for this step"
    server_display

let binding_list_context ~kind server_display =
  match kind with
  | `Resources -> Printf.sprintf "resources/list failed for `%s`" server_display
  | `Templates ->
      Printf.sprintf "resources/templates/list failed for `%s`"
        server_display
  | `Read uri ->
      Printf.sprintf "resources/read failed for `%s` (%s)" server_display
        uri

let binding_collect_keeps = function
  | `Ok _ -> true
  | `Server_error _ | `Task_panic _ -> false

let binding_list_failure_warning ~kind ~server_display ~error =
  Printf.sprintf "Failed to list %s for MCP server '%s': %s" kind
    server_display error

let binding_list_panic_warning ~kind ~error =
  Printf.sprintf "Task panic when listing %s for MCP server: %s" kind error

(* ---------- codex-mcp lib.rs ---------- *)

let mcp_lib_type_aliases =
  [ "CodexAppsToolsCache"; "CodexAppsToolsCacheKey" ]

let mcp_lib_modules =
  [
    "auth";
    "auth_changes";
    "auth_elicitation";
    "binding";
    "binding_clients";
    "catalog";
    "client_capabilities";
    "client_tool_catalog";
    "codex_apps";
    "connection_manager";
    "connection_pool";
    "elicitation";
    "ema_account";
    "ema_auth";
    "ema_token_source";
    "event_stream";
    "executor_environment_http_client";
    "mcp";
    "openai_docs_source_attribution";
    "pagination";
    "parent_socket";
    "plugin_config";
    "resource_client";
    "resource_origin";
    "rmcp_client";
    "runtime";
    "sandbox_executable";
    "sandbox_metadata";
    "server";
    "server_key";
    "tool_catalog_cache";
    "tool_request_meta";
    "tools";
    "trusted_access";
  ]

(* ---------- connection_manager/network_policy.rs ---------- *)

let network_policy_meta_capability = "codex/network-policy-meta"

let network_policy_metadata_fields =
  [
    "enabled";
    "mode";
    "allowedDomains";
    "deniedDomains";
    "hardDenyAllowlistMisses";
  ]

(* Caller-supplied policy metadata is stripped up front; the
   negotiated value inserts only when client and server both
   support the capability, is captured once per call (mutable
   grants frozen through recovery), and carries no proxy
   endpoints or credentials. *)
let network_policy_meta_inserted ~client_supports ~server_supports =
  client_supports && server_supports

let network_policy_caller_value_stripped = true
let network_policy_captured_once_per_call = true
let network_policy_carries_credentials = false

let network_policy_source_unavailable_error =
  "MCP network policy metadata source is unavailable"

let network_policy_no_authority_error =
  "MCP server has no captured permission authority"

let network_policy_meta_not_object_error =
  "MCP request metadata must be an object"

(* ---------- connection_manager/startup.rs ---------- *)

(* ChatGPT auth flows only to local servers that opt in; the
   Codex Apps tools cache is shared only for codex_apps without
   an env bearer token. *)
let chatgpt_auth_provider_shared ~auth_is_chatgpt ~local_environment
    ~has_provider =
  auth_is_chatgpt && local_environment && has_provider

let share_codex_apps_tools_cache ~server_name ~uses_env_bearer_token =
  server_name = codex_apps_mcp_server_name && not uses_env_bearer_token

(* Failure reason: only auth-required failures classify; EMA and
   reauthentication/OAuth states need reauthentication, the rest
   carry no reason. *)
let mcp_startup_failure_reason ~auth_required ~ema_auth_required
    ~auth_state =
  if not auth_required then None
  else if ema_auth_required then Some "reauthenticationRequired"
  else
    match auth_state with
    | `Logged_out_reauthentication | `OAuth ->
        Some "reauthenticationRequired"
    | `Unsupported | `Unknown | `Logged_out_login | `Bearer_token
    | `Absent ->
        None

(* Server keys in config snippets stay bare when [A-Za-z0-9_-]+,
   else JSON-quoted. *)
let mcp_config_server_key server_name =
  let bare =
    server_name <> ""
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '_' || c = '-')
         server_name
  in
  if bare then server_name
  else
    "\""
    ^ String.concat "\\\""
        (String.split_on_char '"' server_name)
    ^ "\""

let github_mcp_url = "https://api.githubcopilot.com/mcp/"

(* Init error display precedence: GitHub OAuth guidance, then
   auth recovery, then timeout guidance, then generic failure. *)
let mcp_init_error_kind ~is_github_http_without_token_or_headers
    ~auth_required ~error =
  if is_github_http_without_token_or_headers then `Github_oauth_guidance
  else if auth_required then `Auth_recovery
  else if
    contains_substring "request timed out" error
    || contains_substring "timed out handshaking with MCP server" error
    || contains_substring "MCP client startup timed out" error
  then `Timeout_guidance
  else `Generic_failure

let mcp_auth_recovery_hint ~ema_auth ~local_environment ~server_name =
  if ema_auth then
    "Sign in to your enterprise provider in Codex, then start a new thread."
  else if not local_environment then
    "Use your client's MCP OAuth sign-in flow."
  else Printf.sprintf "Run `codex mcp login %s`." server_name

let mcp_auth_status_text = function
  | Some "reauthenticationRequired" -> "requires OAuth reauthentication"
  | _ -> "is not logged in"

let mcp_init_error_display ~server_name ~kind ~auth_status ~recovery_hint
    ~startup_timeout_secs ~error =
  match kind with
  | `Github_oauth_guidance ->
      Printf.sprintf
        "GitHub MCP does not support OAuth. Log in by adding a personal \
         access token (https://github.com/settings/personal-access-tokens) \
         to your environment and config.toml:\n[mcp_servers.%s]\n\
         bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN"
        (mcp_config_server_key server_name)
  | `Auth_recovery ->
      Printf.sprintf "The %s MCP server %s. %s" server_name auth_status
        recovery_hint
  | `Timeout_guidance ->
      Printf.sprintf
        "MCP client for `%s` timed out after %d seconds. Add or adjust \
         `startup_timeout_sec` in your config.toml:\n[mcp_servers.%s]\n\
         startup_timeout_sec = XX"
        server_name startup_timeout_secs
        (mcp_config_server_key server_name)
  | `Generic_failure ->
      Printf.sprintf "MCP client for `%s` failed to start: %s" server_name
        error

(* ---------- rmcp_client/managed_client.rs ---------- *)

let mcp_lease_meta_key = "codex/connectionLease"
let mcp_tools_list_duration_metric = "codex.mcp.tools.list.duration_ms"
let mcp_lease_released_error = "MCP connection lease has been released"
let mcp_tool_metadata_not_object_error = "MCP tool metadata must be an object"

(* Only shared connections race the lease (biased: cancellation
   wins); private/negotiated/owned run to completion.  Tool calls
   and resource reads stamp the lease id into metadata, creating
   the object when absent and rejecting a non-object. *)
let managed_lease_raced = function
  | `Shared -> true
  | `Private | `Negotiated | `Owned -> false

let managed_lease_cancellation_wins = true

let managed_lease_meta_insert ~has_lease ~meta_is_object =
  if not has_lease then Ok ()
  else if meta_is_object then Ok ()
  else Error mcp_tool_metadata_not_object_error

(* Catalog: revision 0 may serve the shared Codex Apps cache
   (hit/miss metric tagged); otherwise the client's own catalog
   and meta answer. *)
let managed_catalog_source ~revision ~has_cache_context ~cache_hit =
  if revision = 0 && has_cache_context && cache_hit then `Shared_cache
  else `Own_catalog

let managed_catalog_cache_tag ~cache_hit =
  if cache_hit then "hit" else "miss"

(* ---------- runtime/status.rs ---------- *)

let mcp_runtime_not_configured_error = "MCP runtime is not configured"

(* One server snapshot: unconfigured runtime errors; an unknown
   or changed registration yields the default snapshot; EMA
   servers finish selected startup before auth is read. *)
let runtime_status_snapshot_outcome ~configured ~registration_found
    ~expected_matches ~effective_server =
  if not configured then `Error_not_configured
  else if registration_found && expected_matches && effective_server then
    `Snapshot
  else `Default_snapshot

let runtime_status_ema_prefinish ~xaa_enabled ~ema_auth =
  xaa_enabled && ema_auth

(* Selection reuse requires the same auth, environments, client,
   exposure, host cwd, mxc flag, environment cwds and
   requirements; codex_apps, changed registrations and changed
   permission profiles are skipped, as are servers without a
   reusable catalog; an empty selection is None. *)
let runtime_selection_reusable ~auth_matches ~environments_match
    ~client_matches ~exposure_matches ~host_cwd_matches ~mxc_matches
    ~environment_cwds_match ~requirements_match =
  auth_matches && environments_match && client_matches && exposure_matches
  && host_cwd_matches && mxc_matches && environment_cwds_match
  && requirements_match

let runtime_selection_server_kept ~is_codex_apps ~registration_unchanged
    ~permission_profile_unchanged ~reusable_catalog ~effective_server =
  (not is_codex_apps) && registration_unchanged
  && permission_profile_unchanged && reusable_catalog && effective_server

let runtime_selection_empty_is_none = true
