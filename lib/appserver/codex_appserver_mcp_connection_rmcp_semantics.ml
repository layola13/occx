(* Completeness deepening round 6 (overall round 5, appserver line):
   behavioral 1:1 transcription of generic-note Partial modules
   codex-mcp/src/connection_manager.rs and codex-mcp/src/rmcp_client.rs
   (openai/codex 52baeae).  Startup/reuse/retry decision tables,
   catalog acceptance, tool-call validation, reconnect backoff and
   tool preparation rules; live MCP transport, OAuth and executor
   backends stay in COVERAGE.md. *)

module J = Codex_json

let transcribed_modules =
  [
    ("codex-mcp/src/connection_manager.rs", 1793);
    ("codex-mcp/src/rmcp_client.rs", 2109);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let contains_substring needle haystack =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    i + n <= m && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let live_connections_gauge = "mcp.connections.live"
let codex_apps_mcp_server_name = "codex_apps"

(* ---------- rmcp_client.rs: constants ---------- *)

let mcp_network_policy_meta_capability = "codex/network-policy-meta"
let mcp_tool_catalog_cache_capability = "codex/tool-catalog-cache"
let mcp_tool_catalog_cacheable_property = "cacheable"
let max_plugin_provenance_bytes = 1024
let mcp_tools_list_duration_metric = "codex.mcp.tools.list.duration_ms"

let mcp_tools_fetch_uncached_duration_metric =
  "codex.mcp.tools.fetch_uncached.duration_ms"

let codex_apps_refresh_duration_metric = "codex.apps.refresh.duration_ms"
let default_startup_timeout_secs = 30
let default_tool_timeout_secs = 300
let codex_apps_reconnect_initial_backoff_secs = 1
let codex_apps_reconnect_max_backoff_secs = 30

let untrusted_connector_meta_keys =
  [
    "connector_id";
    "connector_name";
    "connector_display_name";
    "connector_description";
    "connectorDescription";
  ]

let is_untrusted_connector_meta_key key =
  List.mem key untrusted_connector_meta_keys

let strip_untrusted_connector_meta meta =
  List.filter (fun (key, _) -> not (is_untrusted_connector_meta_key key)) meta

(* reconnect_backoff: 1s doubling, exponent capped at 5, 30s cap. *)
let reconnect_backoff_secs consecutive_failures =
  let exponent = min 5 (max 0 (consecutive_failures - 1)) in
  min codex_apps_reconnect_max_backoff_secs
    (codex_apps_reconnect_initial_backoff_secs lsl exponent)

(* StartupMeasurement: a duration is reported only when the timed
   outcome matches the published status. *)
let startup_duration_ms_for ~succeeded ~duration_ms status =
  match status with
  | "ready" -> if succeeded then Some duration_ms else None
  | "failed" -> if succeeded then None else Some duration_ms
  | _ -> None

(* ---------- rmcp_client.rs: startup outcome error ---------- *)

type startup_outcome =
  | Startup_cancelled
  | Startup_failed of {
      error : string;
      http_status : int option;
      retryable : bool;
      authentication_required : bool;
      ema_authentication_required : bool;
      has_shutdown : bool;
    }

let startup_outcome_display = function
  | Startup_cancelled -> "MCP startup cancelled"
  | Startup_failed { error; _ } ->
      Printf.sprintf "MCP startup failed: %s" error

let startup_is_authentication_required = function
  | Startup_cancelled -> false
  | Startup_failed { error; authentication_required; _ } ->
      authentication_required || contains_substring "Auth required" error

(* From<anyhow>: EMA flag only when authentication is required and
   the source is an EMA error; retryable only for transient HTTP
   initialize errors. *)
let startup_outcome_of_error ~error ~http_status ~transient_http
    ~authentication_required ~ema_source =
  Startup_failed
    {
      error;
      http_status;
      retryable = transient_http;
      authentication_required;
      ema_authentication_required = authentication_required && ema_source;
      has_shutdown = false;
    }

(* Startup warning reason classification (HTTP path, once only). *)
let startup_warning_reason ~authentication_required ~http_status ~detail =
  if authentication_required then
    "authentication required; sign in to the MCP server"
  else if http_status = Some 403 then "HTTP 403 Forbidden"
  else if http_status = Some 404 then "HTTP 404 Not Found"
  else if Option.is_some http_status then "HTTP response error"
  else if contains_substring "certificate" detail then
    "TLS certificate error"
  else if contains_substring "dns error" detail then "DNS lookup failed"
  else if contains_substring "Connection refused" detail then
    "connection refused"
  else if contains_substring "http/request failed" detail then
    "HTTP request failed"
  else if contains_substring "timed out" detail then "startup timed out"
  else "initialization failed"

(* ---------- rmcp_client.rs: Apps startup reconnect ---------- *)

type reconnect_state = {
  mutable current_client : bool;
  mutable consecutive_failures : int;
  mutable retry_not_before : int option; (* logical clock *)
  mutable in_flight : bool;
  mutable last_error : string option;
}

let reconnect_state_new () =
  {
    current_client = false;
    consecutive_failures = 0;
    retry_not_before = None;
    in_flight = false;
    last_error = None;
  }

type reconnect_decision =
  | Reconnect_join_in_flight
  | Reconnect_start
  | Reconnect_none

let reconnect_decision state ~now =
  if state.in_flight then Reconnect_join_in_flight
  else if state.current_client then Reconnect_none
  else if
    Option.fold ~none:false ~some:(fun deadline -> now < deadline)
      state.retry_not_before
  then Reconnect_none
  else Reconnect_start

(* Recovery clears failure state and emits Ready; failure bumps the
   count and schedules the backoff deadline. *)
let reconnect_finish state ~now ~succeeded ~error =
  state.in_flight <- false;
  if succeeded then (
    state.current_client <- true;
    state.last_error <- None;
    state.consecutive_failures <- 0;
    state.retry_not_before <- None;
    true)
  else (
    state.last_error <- error;
    state.consecutive_failures <- state.consecutive_failures + 1;
    state.retry_not_before <-
      Some (now + reconnect_backoff_secs state.consecutive_failures);
    false)

(* ---------- rmcp_client.rs: async managed client ---------- *)

(* Advertised catalog: dormant chats may advertise the full cache;
   pooled chats only the pool catalog, and never for local-stdio
   discovery. *)
let advertised_catalog_kind ~defer_startup ~protocol_mode ~has_cache =
  if not has_cache then None
  else if defer_startup then Some "toolCatalogCache"
  else if protocol_mode = "discoverLocalStdio" then None
  else Some "poolCatalog"

(* Startup warning gate exists only for streamable HTTP. *)
let startup_warning_gate_applies transport = transport = "streamableHttp"

(* Reconnect machinery exists only for the Codex Apps server. *)
let startup_reconnect_applies server_name =
  server_name = codex_apps_mcp_server_name

(* client(): a recovered Apps client wins over the original future. *)
let client_source ~has_recovered_client =
  if has_recovered_client then "recovered" else "startupFuture"

(* listed_catalog: pending startup serves cache; a failed Apps
   startup falls back to cache, other failures propagate. *)
let listed_catalog_source ~startup_complete ~has_cached ~client_ok
    ~is_codex_apps =
  if (not startup_complete) && has_cached then "cached"
  else if client_ok then "live"
  else if is_codex_apps && has_cached then "cachedAfterFailure"
  else "error"

(* reconnect_failed_startup gates. *)
let reconnect_failed_startup_applies ~has_reconnect ~startup_complete
    ~client_failed =
  has_reconnect && startup_complete && client_failed

(* shutdown by connection sharing kind. *)
let shutdown_action ~sharing ~lease_released_slot =
  match sharing with
  | "owned" | "shared" ->
      if lease_released_slot then "waitSlotShutdown"
      else if sharing = "owned" then "clientShutdown"
      else "none"
  | "private" | "negotiated" -> "clientShutdown"
  | "cancelled" -> "none"
  | _ -> "waitFailedShutdown"

(* wait_for_failed_predecessor only wraps a failed startup that
   still has a shutdown future; its failure replays the old error. *)
let predecessor_wrap_applies ~previous_failed ~has_shutdown =
  previous_failed && has_shutdown

(* ---------- rmcp_client.rs: tool listing / preparation ---------- *)

(* First page alone contributes response meta; the Apps path injects
   the model into turn-metadata meta. *)
let tools_list_meta_source ~is_codex_apps ~has_model =
  if is_codex_apps && has_model then "connectorIdsWithModelMeta"
  else if is_codex_apps then "connectorIds"
  else "plain"

type prepared_tool = {
  name : string;
  connector_id : string option;
  mutable description : string option;
  mutable plugin_display_names : string list;
}

(* add_plugin_provenance_to_tool: bounded model-visible note, whole
   names only, aggregate fallback when even one name cannot fit. *)
let plugin_provenance_note plugin_names =
  match plugin_names with
  | [] -> None
  | _ ->
      let plural = if List.length plugin_names = 1 then "" else "s" in
      let note = ref (Printf.sprintf "This tool is part of plugin%s " plural) in
      let shown = ref 0 in
      List.iteri
        (fun index name ->
          if !shown = index then (
            let separator = if index = 0 then "" else ", " in
            let remaining = List.length plugin_names - index - 1 in
            let ending =
              if remaining = 0 then "."
              else Printf.sprintf ", and %d more." remaining
            in
            if
              String.length !note + String.length separator
              + String.length name + 2 + String.length ending
              <= max_plugin_provenance_bytes
            then (
              note := !note ^ separator ^ "`" ^ name ^ "`";
              incr shown)))
        plugin_names;
      if !shown = 0 then
        Some
          (Printf.sprintf "This tool is part of %d plugin%s."
             (List.length plugin_names) plural)
      else if !shown < List.length plugin_names then
        Some
          (!note
          ^ Printf.sprintf ", and %d more."
              (List.length plugin_names - !shown))
      else Some (!note ^ ".")

let add_plugin_provenance_to_tool tool plugin_names =
  tool.plugin_display_names <- plugin_names;
  match plugin_provenance_note plugin_names with
  | None -> ()
  | Some note ->
      let description =
        Option.fold ~none:"" ~some:String.trim tool.description
      in
      tool.description <-
        Some
          (if description = "" then note
           else
             let last = description.[String.length description - 1] in
             if last = '.' || last = '!' || last = '?' then
               description ^ " " ^ note
             else description ^ ". " ^ note)

(* prepare_codex_apps_tools_for_model drops disabled connectors
   before provenance; regular tools keep schemas untouched. *)
let prepare_apps_tools tools ~allows_connector ~plugin_names_for =
  tools
  |> List.filter (fun tool -> allows_connector tool.connector_id)
  |> List.map (fun tool ->
         add_plugin_provenance_to_tool tool (plugin_names_for tool);
         tool)

let prepare_regular_tools tools ~plugin_names_for =
  List.map
    (fun tool ->
      add_plugin_provenance_to_tool tool (plugin_names_for tool);
      tool)
    tools

(* Tool-info conversion: Apps tools use connector description as
   namespace description when any connector metadata exists, else
   server instructions; regular tools strip connector meta and use
   the raw name/server namespace. *)
let apps_namespace_description ~has_connector_metadata
    ~connector_description ~server_instructions =
  if has_connector_metadata then connector_description
  else server_instructions

let regular_tool_namespace server_name = server_name

(* ---------- rmcp_client.rs: credentials and names ---------- *)

type bearer_token_lookup =
  | Bearer_none
  | Bearer_value of string
  | Bearer_error of string

(* resolve_bearer_token never returns the value to logs; error
   wordings are pinned.  (Value itself is caller-owned.) *)
let resolve_bearer_token ~server_name ~env_var ~executor_only ~env_value =
  match env_var with
  | None -> Bearer_none
  | Some var ->
      if executor_only then
        Bearer_error
          (Printf.sprintf
             "MCP server '%s' requires executor-side environment \
              credential resolution; update the executor to a version \
              that supports it (host fallback is disabled)"
             server_name)
      else
        match env_value with
        | Some "" ->
            Bearer_error
              (Printf.sprintf
                 "Environment variable %s for MCP server '%s' is empty" var
                 server_name)
        | Some value -> Bearer_value value
        | None ->
            Bearer_error
              (Printf.sprintf
                 "Environment variable %s for MCP server '%s' is not set"
                 var server_name)

let bearer_not_unicode_error ~server_name ~env_var =
  Printf.sprintf
    "Environment variable %s for MCP server '%s' contains invalid Unicode"
    env_var server_name

let mcp_server_name_pattern = "^[a-zA-Z0-9_:@/.-]+$"

let validate_mcp_server_name name =
  let valid_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || List.mem c [ '_'; ':'; '@'; '/'; '.'; '-' ]
  in
  if name <> "" && String.for_all valid_char name then Ok ()
  else
    Error
      (Printf.sprintf "Invalid MCP server name '%s': must match pattern %s"
         name mcp_server_name_pattern)

(* ---------- rmcp_client.rs: discovery / initialize ---------- *)

(* discovery_tags follow the session default, not the negotiated
   mode. *)
let discovery_tags ~default_mode ~transport =
  [
    ( "protocol_flag_enabled",
      if default_mode = "v20260728" then "true" else "false" );
    ("transport", if transport = "streamableHttp" then "http" else "stdio");
  ]

let discovery_metric_mode = function
  | "legacy" -> "legacy"
  | _ -> "auto"

let discovery_metric_outcome ~ok ~modern =
  if not ok then "failure" else if modern then "modern" else "legacy"

(* mcp_initialize_request_params: elicitation always advertised;
   network-policy goes to experimental, other object-valued
   extensions to extensions (lease capability excluded). *)
let initialize_capabilities ~extensions =
  let experimental =
    if List.mem_assoc mcp_network_policy_meta_capability extensions then
      [ mcp_network_policy_meta_capability ]
    else []
  in
  let extension_ids =
    extensions
    |> List.filter (fun (id, settings) ->
           id <> mcp_network_policy_meta_capability
           && id <> "codex/connection-lease"
           && Option.is_some (J.as_object settings))
    |> List.map fst
  in
  (experimental, extension_ids)

let initialize_client_name = "codex-mcp-client"
let initialize_client_title = "Codex"
let initialize_protocol_version = "2025-06-18"

(* Missing server implementation falls back to the configured name
   with an empty version; advertised identity wins. *)
let server_info_identity ~configured_name ~advertised =
  match advertised with
  | Some (name, version) -> (name, version)
  | None -> (configured_name, "")

(* Server capability gates read from initialize result. *)
let server_disables_tool_catalog_cache experimental =
  match List.assoc_opt mcp_tool_catalog_cache_capability experimental with
  | Some capability ->
      J.bool_field mcp_tool_catalog_cacheable_property capability = Some false
  | None -> false

let server_supports_sandbox_state_meta experimental =
  List.mem_assoc "codex/sandbox-state" experimental
  || List.mem_assoc "codex/sandbox-state-meta" experimental

(* ---------- rmcp_client.rs: make_rmcp_client gates ---------- *)

(* Gate order: executor-only transport, request hook, request auth
   provider, EMA, hosted ChatGPT auth, environment resolution,
   then transport construction. *)
type make_client_gate =
  | Make_proceed of string (* "stdio" | "streamableHttp" | "ema" *)
  | Make_rejected of string

let make_client_gate ~server_name ~executor_only ~local_environment
    ~transport ~has_env_headers_or_helper ~has_hook ~environment_remote
    ~has_auth_provider ~authorized_transport ~auth_kind ~has_oauth_config
    ~has_runtime_auth ~has_ema_auth ~has_explicit_authorization =
  if
    executor_only
    && (local_environment || transport <> "streamableHttp"
       || has_env_headers_or_helper)
  then
    Make_rejected
      (Printf.sprintf
         "executor-discovered MCP server '%s' requires a remote HTTP \
          transport without host environment headers or helpers"
         server_name)
  else if
    has_hook
    && (transport <> "streamableHttp" || not local_environment
       || environment_remote)
  then Make_rejected "MCP request preparation requires host-local HTTP"
  else if
    has_auth_provider
    && ((not authorized_transport) || not local_environment
       || environment_remote || auth_kind <> "oauth" || has_oauth_config
       || not has_runtime_auth)
  then
    Make_rejected
      (Printf.sprintf
         "in-process authentication for MCP server `%s` requires \
          host-local HTTP and no other credentials"
         server_name)
  else if auth_kind = "ema" then
    if has_ema_auth then Make_proceed "ema"
    else
      Make_rejected "enterprise MCP requires a thread with an account owner"
  else if
    auth_kind = "chatgpt" && not local_environment
    && not has_explicit_authorization
  then
    Make_rejected
      (Printf.sprintf
         "executor-owned MCP server `%s` cannot use hosted ChatGPT \
          authentication; configure executor-owned credentials instead"
         server_name)
  else Make_proceed transport

(* Redirect mode: auth provider or hook disables, agent plugins use
   their mode, everything else legacy. *)
let redirect_mode ~has_auth_provider ~has_hook ~is_agent_plugin =
  if has_auth_provider || has_hook then "disabled"
  else if is_agent_plugin then "agentPluginV1"
  else "legacy"

(* Desktop URL gate. *)
let desktop_mcp_gate ~server_name ~local_environment
    ~has_explicit_authorization =
  if
    server_name = "codex_app" && local_environment
    && has_explicit_authorization
  then Ok "http://127.0.0.1:0/mcp"
  else Error "Desktop MCP requires a local, authenticated codex_app server"

let parent_socket_mode_error = "invalid parent socket protocol mode"

let executor_bearer_environment_error server_name =
  Printf.sprintf
    "non-local HTTP MCP server `%s` did not resolve an execution environment"
    server_name

(* ---------- connection_manager.rs: server connection ---------- *)

(* may_use_legacy_fallback: retained fallback, or no client outcome
   yet. *)
let may_use_legacy_fallback ~has_retained ~client_peeked =
  has_retained || not client_peeked

(* retain_on_failed_discovery: only non-auth failures with a live,
   open previous client and no cancellation retain the legacy
   connection. *)
let retain_legacy_decision ~outcome_failed ~authentication_required
    ~previous_ready ~previous_closed ~cancelled =
  if not outcome_failed then "keepOutcome"
  else if authentication_required then "keepOutcome"
  else if not previous_ready then "keepOutcome"
  else if previous_closed then "keepOutcome"
  else if cancelled then "cancelled"
  else "retainPrevious"

(* reusable_client decision table. *)
let reusable_client_decision ~same_connection_config ~startup_complete
    ~client_ok ~client_closed ~identity_equal ~desired_credentials_known
    ~live_credentials_present ~credentials_match =
  if not same_connection_config then false
  else if not startup_complete then false
  else if not client_ok then false
  else if client_closed then false
  else if identity_equal then
    (* A live managed credential appearing under an identity that
       expects none makes the client unreusable. *)
    not (desired_credentials_known && live_credentials_present)
  else if not desired_credentials_known then true
  else credentials_match

(* client_for_call: a failed Apps startup joins/starts background
   reconnect unless cancelled. *)
let client_for_call_action ~failed ~cancelled ~has_reconnect
    ~reconnect_started =
  if failed && not cancelled && has_reconnect then
    if reconnect_started then "awaitReconnect" else "rereadClient"
  else "returnResult"

(* cancel_startup never cancels a dormant or completed startup. *)
let cancel_startup_applies ~dormant ~startup_complete =
  (not dormant) && not startup_complete

let startup_is_dormant ~has_trigger ~trigger_value =
  has_trigger && not trigger_value

let is_dormant_and_private ~dormant ~cancelled ~has_connection_slot
    ~has_legacy_fallback =
  dormant && not cancelled && not has_connection_slot
  && not has_legacy_fallback

(* ---------- connection_manager.rs: server view ---------- *)

(* retry_due: no reconnect/EMA machinery, not cancelled, retryable
   failure past its backoff (first retry is immediate). *)
let retry_due ~has_reconnect ~has_ema ~cancelled ~retryable_failed
    ~retries ~elapsed_secs =
  (not has_reconnect) && not has_ema && not cancelled && retryable_failed
  && (retries = 0 || elapsed_secs >= reconnect_backoff_secs retries)

let allows_cached_startup ~readiness ~dormant =
  readiness = "catalog" || dormant

(* accepts_cached_tools: Apps always; connection readiness needs a
   non-empty catalog; catalog readiness needs an allowed tool that
   is model-visible (or any allowed tool while dormant). *)
let accepts_cached_tools ~is_codex_apps ~readiness ~tools ~dormant =
  if is_codex_apps then true
  else
    match readiness with
    | "connection" -> tools <> []
    | _ ->
        List.exists
          (fun (allowed, model_visible) ->
            allowed && (dormant || model_visible))
          tools

(* refresh_notified_catalog skips disabled refresh and Apps. *)
let refresh_catalog_applies ~refresh_tool_list ~is_codex_apps =
  refresh_tool_list && not is_codex_apps

(* prepare_tools_for_model namespace owner note. *)
let environment_owner_note environment_id description =
  let owner = Printf.sprintf "Runs in environment %s." environment_id in
  match description with
  | Some description -> owner ^ "\n" ^ description
  | None -> owner

(* ---------- connection_manager.rs: construction ---------- *)

(* Disabled servers are recorded; required = enabled + required,
   sorted. *)
let partition_servers servers =
  let disabled =
    List.filter_map
      (fun (name, enabled, _) -> if enabled then None else Some name)
      servers
  in
  let required =
    servers
    |> List.filter_map (fun (name, enabled, required) ->
           if enabled && required then Some name else None)
    |> List.sort String.compare
  in
  (disabled, required)

(* Retry-only construction clones the previous set and only
   restarts due retries, bumping their retry count. *)
let construction_server_action ~retry_only ~previous_retry_due =
  if previous_retry_due then "retryWithIncrement"
  else if retry_only then "skipKeepPrevious"
  else "startFresh"

(* Protocol mode selection: HTTP uses registration/host/default;
   stdio uses the session default; EMA forces the modern mode;
   local-stdio discovery overrides last. *)
let protocol_mode_selection ~transport ~registration_mode ~is_host_owned_apps
    ~host_mode ~default_mode ~uses_ema ~discover_local_stdio =
  let base =
    if transport = "streamableHttp" then
      match registration_mode with
      | Some mode -> mode
      | None -> if is_host_owned_apps then host_mode else default_mode
    else default_mode
  in
  let base = if uses_ema then "v20260728" else base in
  if discover_local_stdio then "discoverLocalStdio" else base

let uses_ema_auth ~xaa_enabled ~auth_kind =
  xaa_enabled && auth_kind = "ema"

let catalog_item_limit ~is_host_owned_apps ~apps_limit ~default_limit =
  if is_host_owned_apps then apps_limit else default_limit

(* Apps cache eligibility: host-owned, no hook/auth provider, not
   read-only, shared-cache policy allows. *)
let eligible_for_apps_cache ~is_host_owned_apps ~has_hook
    ~has_auth_provider ~read_only ~share_allowed =
  is_host_owned_apps && not has_hook && not has_auth_provider
  && not read_only && share_allowed

(* Tool-catalog cache exclusions. *)
let tool_catalog_cache_excluded ~has_hook ~has_auth_provider ~server_name
    ~read_only ~auth_kind ~retry_only ~fixed_credentials =
  has_hook || has_auth_provider
  || server_name = codex_apps_mcp_server_name
  || read_only || auth_kind = "ema"
  || (retry_only && not fixed_credentials)

let catalog_cache_mode = function
  | "v20260728" -> Some "v20260728"
  | "legacy" | "discoverLocalStdio" -> Some "legacy"
  | _ -> None

(* Deferred startup: policy allows, a previous set exists, the
   server is not a selected plugin server, and a cached catalog
   with an allowed tool is current. *)
let defer_startup_decision ~policy ~can_defer_stdio ~has_previous
    ~selected_plugin ~has_current_cached_catalog =
  let allowed =
    match policy with
    | "deferCachedStdio" -> can_defer_stdio
    | "deferCachedServers" -> true
    | _ -> false
  in
  has_previous && allowed && not selected_plugin
  && has_current_cached_catalog

(* Connection pool sharing needs local-stdio discovery, a
   non-legacy mode, and account-change tracking. *)
let connection_pool_applies ~discover_local_stdio ~protocol_mode ~has_auth
    ~has_auth_manager =
  discover_local_stdio && protocol_mode <> "legacy"
  && ((not has_auth) || has_auth_manager)

(* EMA refresh admission: existing registration, same identity/
   limits/mode, authority still valid. *)
let ema_refresh_admitted ~has_previous_view ~has_ema_auth
    ~elicitation_reused ~identity_equal ~limit_equal ~mode_equal
    ~authority_ok =
  has_previous_view && has_ema_auth && elicitation_reused && identity_equal
  && limit_equal && mode_equal && authority_ok

(* Previous-connection reuse: pending startup, unchanged auth
   failure, or a ready client in the expected mode. *)
let previous_reuse_decision ~can_reuse ~reusable_pending
    ~unchanged_auth_failure ~ready_mode_matches =
  can_reuse
  && (reusable_pending || unchanged_auth_failure || ready_mode_matches)

(* Legacy upgrade candidate: same owner, discovery expected, legacy
   ready private client, identity unchanged, not cancelled. *)
let legacy_upgrade_candidate ~same_owner ~expected_discovery
    ~previous_legacy ~identity_equal ~cancelled ~ready_legacy_private =
  same_owner && expected_discovery && previous_legacy && identity_equal
  && not cancelled && ready_legacy_private

(* Startup status publication: deferred servers announce Starting
   on first trigger; eager batches announce before workers run;
   retry-only runs publish no summary. *)
let startup_announce_action ~defer_startup ~report_startup ~retry_only =
  if defer_startup then "announceOnTrigger"
  else if report_startup && not retry_only then "announceInBatch"
  else "silent"

let startup_status_of_outcome = function
  | "ok" -> "ready"
  | "cancelled" -> "cancelled"
  | _ -> "failed"

(* Auth-state lookup for failure reasons only for auth-required
   HTTP failures without runtime/EMA auth. *)
let auth_state_lookup_applies ~authentication_required ~has_runtime_auth
    ~auth_kind ~transport =
  authentication_required && not has_runtime_auth && auth_kind <> "ema"
  && transport = "streamableHttp"

(* Failed startup reconnects except under the no-Apps-reconnect
   policy. *)
let failed_startup_reconnect_applies ~policy ~failed =
  policy <> "eagerWithoutAppsReconnect" && failed

(* ---------- connection_manager.rs: set operations ---------- *)

let resolve_server_name ~catalog_match ~has_unscoped =
  match catalog_match with
  | Some _ as found -> found
  | None -> if has_unscoped then Some "unscoped" else None

(* authentication_failed_servers: included, startup complete, and
   the outcome is authentication-required. *)
let authentication_failed ~included ~startup_complete ~auth_required =
  included && startup_complete && auth_required

(* wait_for_server_startup short-circuits on a ready transport. *)
let wait_for_server_startup ~has_server ~ready_transport ~client_ok =
  has_server && (ready_transport || client_ok)

let wait_for_server_ready ~has_server ~timed_out ~client_ok =
  has_server && not timed_out && client_ok

(* Shutdown sets: all connections, or only pooled leases. *)
let shutdown_set_kind = function
  | "shared" -> "pooledOnly"
  | _ -> "all"

(* revoke_retired_ema: EMA connections not carried into the next
   set by identity are revoked. *)
let revoke_retired_ema_applies ~has_ema ~carried_by_identity =
  has_ema && not carried_by_identity

(* resolve_tool_call_server: environment-scoped key first with an
   unscoped fallback; name-only uses the catalog winner; the
   environment must then match before tool validation. *)
let resolve_tool_call_server ~server ~tool ~environment_id ~scoped_found
    ~unscoped_found ~catalog_found ~actual_environment ~tool_allowed =
  let found =
    match environment_id with
    | Some _ -> scoped_found || unscoped_found
    | None -> catalog_found
  in
  if not found then
    Error (Printf.sprintf "unknown MCP server '%s'" server)
  else
    match environment_id with
    | Some expected when actual_environment <> expected ->
        Error
          (Printf.sprintf
             "MCP server `%s` is running in environment `%s`, expected `%s`"
             server actual_environment expected)
    | _ ->
        if tool_allowed then Ok server
        else
          Error
            (Printf.sprintf "tool '%s' is disabled for MCP server '%s'" tool
               server)

let validate_tool_call ~server ~tool ~found ~tool_allowed =
  if not found then Error (Printf.sprintf "unknown MCP server '%s'" server)
  else if not tool_allowed then
    Error
      (Printf.sprintf "tool '%s' is disabled for MCP server '%s'" tool server)
  else Ok ()

(* is_dormant_private_stdio: dormant private legacy connection to a
   config-sourced local stdio server. *)
let is_dormant_private_stdio ~dormant_private ~protocol_mode ~source_config
    ~local_environment ~transport =
  dormant_private && protocol_mode = "legacy" && source_config
  && local_environment && transport = "stdio"

(* call_tool client acquisition and timeout combination. *)
let call_tool_client_action ~wait_for_server ~ready_client ~client_closed =
  if wait_for_server then "awaitClient"
  else if not ready_client then "notConnected"
  else if client_closed then "notConnected"
  else "readyClient"

let call_tool_not_connected_error server =
  Printf.sprintf "MCP server '%s' is not connected" server

let effective_tool_timeout server_timeout requested_timeout =
  match (server_timeout, requested_timeout) with
  | Some server, Some requested -> Some (min server requested)
  | Some _ as server, None -> server
  | None, requested -> requested

(* Caller meta cannot set host-owned authority keys. *)
let host_owned_meta_keys =
  [
    "openai/entitlementContext";
    "codex/sandbox-state";
    "codex/sandbox-state-meta";
    "codex/sandbox-launcher";
  ]

let strip_host_owned_meta meta =
  List.filter (fun (key, _) -> not (List.mem key host_owned_meta_keys)) meta

let call_tool_failure_context server tool =
  Printf.sprintf "tool call failed for `%s/%s`" server tool

(* Server infos: cached info serves pending/failed clients. *)
let server_info_source ~startup_complete ~has_cached ~client_ok =
  if (not startup_complete) && has_cached then "cached"
  else if client_ok then "live"
  else if has_cached then "cachedAfterFailure"
  else "omitted"

(* Capabilities come from the retained legacy connection when one
   exists, never from a shared catalog. *)
let capabilities_source ~has_retained_legacy =
  if has_retained_legacy then "retainedLegacy" else "current"

(* ToolFilter (tools.rs, used by every view): an enabled list
   restricts, the disabled list then removes. *)
type tool_filter = {
  enabled_tools : string list option;
  disabled_tools : string list;
}

let tool_filter_allows filter tool_name =
  (match filter.enabled_tools with
  | Some enabled -> List.mem tool_name enabled
  | None -> true)
  && not (List.mem tool_name filter.disabled_tools)

let filter_tool_names filter names =
  List.filter (tool_filter_allows filter) names
