(* Completeness deepening round 62 (appserver line, dispatch
   round 61): executable decision core for the remaining
   workspace-routing / tracing / remote-enrollment / plugin
   catalog / account-auth / provider-setup / turn-metadata /
   MCP-runtime census entries:
   message_processor_workspace_routing_tests.rs (background
   routing call sites skip config loading for signed-out and
   api-key auth; explicit account/read reloads config and
   reports the apiKey account),
   message_processor_tracing_tests.rs (thread/start and
   turn/start JSON-RPC server spans parent core children and
   keep the remote trace id),
   enroll.rs (persisted enrollment round-trips by target and
   account, clearing removes only the matching entry, parse
   failure includes status/request-ids/body/decode error),
   runtime_auth_tests.rs (actor requests share one runtime,
   pairing keeps its server token),
   websocket.rs (invalid custom CA still reaches the server
   handshake), websocket_refresh_tests.rs (pairing auth
   recovery and pairing during a pending handshake respect
   overload with the retry deadline preserved),
   stdio_tests.rs (file-read response writes the same JSON
   line directly), plugin_metadata_refresh.rs (catalog
   metadata updates preserve live MCP and plugin skills),
   plugin_manifest_cache.rs (plugin/list observes manifest
   and overlay revisions in one server),
   plugin_read.rs (app-metadata batching stops after a
   failure), installed_tests.rs (installed duration records
   one sample per success, none on failure),
   plugin_config_tests.rs (missing descendant below an
   escaping symlink is rejected), auth.rs (auth status omits
   the token after permanent/proactive refresh failure,
   returns it after recovery, api-key and personal-access-
   token shapes), account_gcp.rs (provider changes tracked
   with saved ChatGPT credentials),
   account_system_proxy_tests.rs (browser login bootstraps
   through the system proxy), account_thread_usage.rs
   (externally managed auth, active workspace and canonical
   thread ids), bedrock_gov_cloud_tests.rs (unreadable saved
   credentials preserve the current login, current provider
   checked after login without restart),
   bedrock_setup.rs (profile/environment discovery and
   setup), gcp_setup_tests.rs (policy/endpoint conflicts
   rejected before saving, overrides saved with ADC restored
   and catalog refreshed, credential command stopped on
   network revocation, auth override validated relative to
   the startup directory), rate_limit_reset_credits.rs
   (selected credit id forwarded, backend failure surfaced,
   consume timeout releases the account-auth queue),
   workspace_routing_tests.rs (guardian retry overrides
   survive routing rediscovery, project reload precedes
   shared discovery, project config reused only on cache
   hits), turn_metadata/cache_tests.rs (image facts keep
   public attachment coordinates without pixels, only
   continuous successful writes publish, reader recovers
   after cache creation and stays available during writes),
   curated_mcp_sync.rs (existing thread loads API curated MCP
   after auth-switch sync), mcp_event_stream.rs (event stream
   waits for activation, forwards events and cancels),
   mcp_protocol_default.rs (hosted-apps protocol refreshes an
   existing thread), caller_metadata.rs (RPC trace context
   forwarded, stdio caller metadata received, reserved keys
   rejected) and mcp_resource_origin.rs (widget reads survive
   history modes, compaction, restarts and app-only
   visibility) (openai/codex 52baeae).  Pure decisions,
   gates, counts and wire shapes are transcribed; live model
   turns, sockets, sqlite stores, credential commands and
   cloud fetches stay behind these decisions.  Overlap
   registered only: ococ has no app-server account/workspace
   routing, remote-control enrollment or MCP resource-origin
   surface; no ococ code linked.  Production deviations fixed
   this round: getAuthStatus/account/read always answered
   null auth even after an apiKey login persisted auth.json
   (and ignored includeToken / personal-access-token mode);
   account/rateLimitResetCredit/consume accepted empty
   idempotencyKey/creditId instead of rejecting -32600 before
   the auth gate; mcpServer/resource/read rejected
   connector_id/link_id/_codex_apps for every server while
   accepting the actually-reserved threadId /
   x-codex-turn-metadata / codex/connectionLease keys and
   non-object _meta. *)

let transcribed_modules =
  [
    ("app-server/src/message_processor_workspace_routing_tests.rs", 157);
    ("app-server/src/message_processor_tracing_tests.rs", 751);
    ("app-server-transport/src/transport/remote_control/enroll.rs", 761);
    ( "app-server-transport/src/transport/remote_control/runtime_auth_tests.rs",
      311 );
    ("app-server-transport/src/transport/remote_control/websocket.rs", 3722);
    ( "app-server-transport/src/transport/remote_control/websocket_refresh_tests.rs",
      768 );
    ("app-server-transport/src/transport/stdio_tests.rs", 37);
    ("app-server/tests/suite/v2/mcp_resource/plugin_metadata_refresh.rs", 425);
    ("app-server/tests/suite/v2/plugin_manifest_cache.rs", 95);
    ("app-server/tests/suite/v2/plugin_read.rs", 2405);
    ("app-server/src/request_processors/apps_processor/installed_tests.rs", 149);
    ("codex-mcp/src/plugin_config_tests.rs", 992);
    ("app-server/tests/suite/auth.rs", 592);
    ("app-server/tests/suite/v2/account_gcp.rs", 101);
    ("app-server/tests/suite/v2/account_system_proxy_tests.rs", 298);
    ("app-server/tests/suite/v2/account_thread_usage.rs", 270);
    ("app-server/tests/suite/v2/bedrock_gov_cloud_tests.rs", 224);
    ("app-server/tests/suite/v2/bedrock_setup.rs", 447);
    ("app-server/tests/suite/v2/gcp_setup_tests.rs", 366);
    ("app-server/tests/suite/v2/rate_limit_reset_credits.rs", 354);
    ( "app-server/src/request_processors/account_processor/workspace_routing_tests.rs",
      477 );
    ("app-server/src/turn_metadata/cache_tests.rs", 212);
    ("app-server/tests/suite/v2/curated_mcp_sync.rs", 364);
    ("app-server/tests/suite/v2/mcp_event_stream.rs", 246);
    ("app-server/tests/suite/v2/mcp_protocol_default.rs", 129);
    ("app-server/tests/suite/v2/mcp_resource/caller_metadata.rs", 132);
    ("app-server/tests/suite/v2/mcp_resource_origin.rs", 316);
  ]

(* ---------- workspace routing / tracing ---------- *)

(* Background routing (startup, connection initialization)
   never enters configuration loading, signed out or with an
   api key; only the explicit account/read reloads config
   (exactly one observed load) and then reports
   workspaceRouting null with the apiKey account when a key
   is stored. *)
type routing_call_site = Startup | Connection_initialized | Account_read

let routing_loads_config = function
  | Startup | Connection_initialized -> false
  | Account_read -> true

let account_read_config_loads = 1

let account_wire_type ~has_api_key ~has_chatgpt_tokens =
  if has_chatgpt_tokens then Some "chatgpt"
  else if has_api_key then Some "apiKey"
  else None

(* JSON-RPC server spans: span kind server, rpc.system
   jsonrpc, rpc.method the wire method; children (notify
   started, turn_input) keep the remote trace id and parent
   under the server span. *)
let rpc_span_kind = "server"
let rpc_span_system = "jsonrpc"
let thread_start_notify_span = "app_server.thread_start.notify_started"
let turn_input_op = "turn_input"

let span_keeps_remote_trace ~remote_trace_id ~span_trace_id =
  remote_trace_id = span_trace_id

(* ---------- remote-control enrollment / pairing ---------- *)

(* Persisted enrollments are keyed by (normalized target,
   account): two targets for one account round-trip
   independently, a missing account loads null, and clearing
   removes only the matching (target, account) entry. *)
type enrollment_key = { target : string; account_id : string }

let enrollment_matches key ~target ~account_id =
  key.target = target && key.account_id = account_id

let enrollment_after_clear entries ~target ~account_id =
  List.filter
    (fun key -> not (enrollment_matches key ~target ~account_id))
    entries

(* Enrollment parse failure names the URL, HTTP status,
   request ids (none when absent), the raw body and the
   decode error with its column. *)
let enrollment_parse_error ~url ~status ~request_ids ~body ~decode_error =
  Printf.sprintf
    "failed to parse remote control server enrollment response from \
     `%s`: HTTP %s, request IDs: %s, body: %s, decode error: %s"
    url status
    (match request_ids with [] -> "none" | ids -> String.concat ", " ids)
    body decode_error

(* Actor requests share one runtime auth manager; pairing
   keeps its own server token across that sharing.  An
   invalid custom CA does not stop the websocket handshake
   from reaching the server. *)
let actor_requests_share_runtime = true
let pairing_keeps_server_token = true
let invalid_custom_ca_reaches_server = true

(* Pairing auth recovery (401 refresh / 404 enroll) and
   pairing started during a pending handshake both respect
   a later overload response: pairing stays responsive and
   succeeds before overload is observed, the handshake then
   reports overload and preserves its retry deadline, and a
   new pairing attempt is admitted afterwards. *)
type pairing_phase =
  | Handshake_pending
  | Pairing_succeeded
  | Overload_observed
  | Retry_deadline_preserved

let pairing_responsive = function
  | Handshake_pending | Pairing_succeeded -> true
  | Overload_observed | Retry_deadline_preserved -> false

let overload_preserves_retry_deadline = true
let pairing_auth_recovery_statuses = [ (401, "refresh"); (404, "enroll") ]

(* Stdio file-read responses are written as the same single
   JSON line (serialized payload plus newline), not
   re-encoded through the generic message path. *)
let stdio_file_read_line payload = payload ^ "\n"
let stdio_file_read_reencodes = false

(* ---------- plugin catalog / apps installed ---------- *)

(* Catalog metadata refresh (renewed/changed logo URLs)
   preserves the live MCP session and the plugin skills;
   plugin/list in one server observes each manifest version
   and overlay revision: overlay display name wins, removing
   the overlay falls back to the manifest name, and repeated
   lists agree. *)
let metadata_refresh_preserves_live_mcp = true
let metadata_refresh_preserves_plugin_skills = true

let plugin_display_name ~manifest_name ~overlay_name =
  match overlay_name with Some name -> name | None -> manifest_name

let plugin_list_repeats_agree = true
let plugin_list_marketplace_errors = []

(* App-metadata batching for plugin/read stops after the
   first failed chunk: with 101 apps the warmed first/last
   apps stay cached, exactly one failing refresh is issued
   and the remaining chunk is not requested. *)
let app_metadata_batch_size = 100

let app_metadata_chunks ~app_count =
  (app_count + app_metadata_batch_size - 1) / app_metadata_batch_size

let app_metadata_requests_after_failure = 1
let app_metadata_skips_remaining_chunks = true

(* Installed-duration metric: failed requests record no
   sample; each success records exactly one histogram sample
   carrying the legacy comparison dimensions. *)
let installed_duration_metric = "codex.apps.installed.duration"

let installed_duration_samples ~successes ~failures =
  ignore failures;
  successes

let installed_duration_dimensions =
  [ "force_refresh"; "retained_previous_snapshot"; "outcome" ]

(* Agent-plugin MCP config: a missing descendant below a
   symlink escaping the plugin root is rejected with a
   must-remain-within error and yields no servers; contained
   paths still parse. *)
let plugin_path_contained ~root ~resolved =
  let root = if root = "/" then root else root ^ "/" in
  String.length resolved >= String.length root
  && String.sub resolved 0 (String.length root) = root

let escaping_symlink_error = "must remain within"

(* ---------- auth status ---------- *)

(* getAuthStatus (account_processor.rs): a provider that
   does not require OpenAI auth reports null/null/false.
   Otherwise the stored credential decides: apiKey and
   chatgpt tokens export the token only when includeToken
   is set; host-owned modes (headers, agentIdentity,
   personalAccessToken, workload identity) never export;
   a permanent refresh failure with includeToken keeps the
   method but omits the token; an empty token collapses to
   null method and null token.  Proactive refresh failure
   omits the token the same way, recovery returns it. *)
type auth_mode =
  | Api_key
  | Chatgpt
  | Chatgpt_auth_tokens
  | Headers
  | Agent_identity
  | Personal_access_token
  | Bedrock_api_key
  | Bedrock_access_keys

let auth_mode_wire = function
  | Api_key -> "apiKey"
  | Chatgpt -> "chatgpt"
  | Chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Headers -> "headers"
  | Agent_identity -> "agentIdentity"
  | Personal_access_token -> "personalAccessToken"
  | Bedrock_api_key -> "bedrockApiKey"
  | Bedrock_access_keys -> "bedrockAccessKeys"

let auth_mode_exports_token = function
  | Headers | Agent_identity | Personal_access_token -> false
  | Api_key | Chatgpt | Chatgpt_auth_tokens | Bedrock_api_key
  | Bedrock_access_keys ->
      true

type auth_status = {
  method_wire : string option;
  token : string option;
  requires_openai_auth : bool;
}

let auth_status ~requires_openai_auth ~mode ~token ~include_token
    ~permanent_refresh_failure =
  if not requires_openai_auth then
    { method_wire = None; token = None; requires_openai_auth = false }
  else
    match (mode, token) with
    | None, _ | _, None | _, Some "" ->
        { method_wire = None; token = None; requires_openai_auth = true }
    | Some mode, Some token ->
        let exported =
          if
            include_token && auth_mode_exports_token mode
            && not permanent_refresh_failure
          then Some token
          else None
        in
        {
          method_wire = Some (auth_mode_wire mode);
          token = exported;
          requires_openai_auth = true;
        }

(* Personal access token without email: auth status reports
   personalAccessToken with no token, account/read reports
   a chatgpt account whose email is null and whose planType
   is the whoami plan (enterprise_cbp_automation in the
   fixture); userId is the whoami user id. *)
let pat_account_email = None
let pat_plan_type_field = "planType"

(* Browser login bootstraps through the system proxy when
   cloud config enables it: the authorization-code exchange
   (grant_type=authorization_code) goes through the proxy
   route, not direct. *)
let browser_login_uses_system_proxy ~cloud_enables_proxy =
  cloud_enables_proxy

let authorization_code_grant = "grant_type=authorization_code"

(* Account thread usage: externally managed authentication
   (chatgptAuthTokens login) is supported; usage reads use
   the active workspace and canonical thread ids. *)
let thread_usage_supports_external_auth = true
let thread_usage_uses_active_workspace = true
let thread_usage_canonical_thread_ids = true

(* ---------- bedrock / gcp provider setup ---------- *)

(* GCP account tracking: switching the model provider away
   and back is observed with saved ChatGPT credentials kept.
   Bedrock gov-cloud check: unreadable saved credentials
   preserve the current login; after login the current
   provider is checked without restart. *)
let gcp_tracks_provider_changes = true
let gcp_preserves_saved_chatgpt_credentials = true
let bedrock_unreadable_credentials_preserve_login = true
let bedrock_checks_current_provider_without_restart = true

(* Bedrock discovery lists AWS profiles and environment
   credentials without writing a .env; setup by profile or
   environment answers the empty response, preserves an
   existing .env byte-for-byte, and the default model is a
   global.openai.* model on amazon-bedrock-runtime. *)
let bedrock_discover_writes_dotenv = false
let bedrock_setup_preserves_dotenv = true
let bedrock_runtime_provider = "amazon-bedrock-runtime"
let bedrock_default_model_prefix = "global.openai."

(* GCP setup: policy/endpoint conflicts reject before any
   save (config untouched, credential command never run);
   success saves project/location/credential overrides,
   restores ADC, refreshes the catalog (custom model kept,
   fast tier preserved); revoking network permission stops
   the credential command and leaves the config unchanged;
   a relative auth override validates against the startup
   directory and failure carries reason authCommandFailed. *)
let gcp_conflict_rejects_before_save = true
let gcp_setup_restores_adc = true
let gcp_setup_refreshes_catalog = true
let gcp_revocation_stops_credential_command = true
let gcp_auth_override_relative_to_startup_dir = true
let gcp_auth_failure_reason = "authCommandFailed"
let gcp_default_location = "global"

let gcp_location location =
  match location with
  | Some location when String.trim location <> "" -> String.trim location
  | _ -> gcp_default_location

(* ---------- rate-limit reset credits ---------- *)

(* Consume forwards the selected creditId with the
   idempotency key; empty idempotencyKey / creditId reject
   -32600 naming the field before any backend call; backend
   failure surfaces -32603 failed to consume rate limit
   reset; a consume timeout releases the account-auth queue
   so the next account request proceeds. *)
let consume_invalid_code = -32600
let consume_internal_code = -32603
let consume_backend_failure_prefix = "failed to consume rate limit reset"
let consume_timeout_releases_auth_queue = true

let consume_validation_error ~idempotency_key ~credit_id =
  if idempotency_key = Some "" then
    Some "idempotencyKey must not be empty"
  else if credit_id = Some "" then Some "creditId must not be empty"
  else None

(* ---------- workspace routing cache ---------- *)

(* Guardian retry overrides survive routing rediscovery
   after refresh (two backend requests, same routing);
   project reload precedes waiting for shared discovery;
   project config is reused only on cache hits, a miss
   re-reads and still returns the cached routing. *)
let guardian_overrides_survive_rediscovery = true
let routing_rediscovery_backend_requests = 2
let project_reload_precedes_shared_discovery = true

let project_config_reused ~cache_hit = cache_hit

(* ---------- turn-metadata cache ---------- *)

(* Image facts keep public attachment coordinates
   (steerInlineImage records, imageRef null) without pixel
   bytes; only continuous successful writes can publish
   (a late/failed write errors and the good key stays);
   the reader is absent before cache creation (no file is
   created by reading), recovers after creation and stays
   available during writes. *)
let image_fact_record_type = "steerInlineImage"
let image_fact_image_ref = None
let image_facts_contain_pixels = false

let cache_publishes ~continuous ~successful = continuous && successful

let cache_reader_available ~cache_created ~write_in_flight =
  ignore write_in_flight;
  cache_created

let cache_read_creates_file = false

(* ---------- MCP runtime ---------- *)

(* Curated MCP sync after an auth switch loads into the
   existing thread and reports mcpServer/startupStatus/
   updated for the curated server; the event stream waits
   for activation before forwarding and cancels cleanly;
   enabling the hosted-apps protocol refreshes an existing
   thread against /api/codex/ps/mcp. *)
let curated_sync_loads_existing_thread = true
let curated_sync_status_notification = "mcpServer/startupStatus/updated"
let event_stream_waits_for_activation = true
let event_stream_cancels = true
let hosted_apps_mcp_path = "/api/codex/ps/mcp"
let hosted_apps_refreshes_existing_thread = true

(* Resource-read caller metadata (mcp_processor.rs):
   traceparent/tracestate and ordinary caller keys forward
   to the server; reserved keys reject -32600 naming the
   key: x-codex-turn-metadata, threadId and
   codex/connectionLease always; connector_id/link_id only
   for the codex_apps server; _codex_apps only there when it
   carries resource_uri.  Non-object _meta rejects naming
   the map expectation. *)
let codex_apps_server = "codex_apps"
let always_reserved_meta_keys =
  [ "x-codex-turn-metadata"; "threadId"; "codex/connectionLease" ]

let reserved_meta_key ~server ~keys ~codex_apps_has_resource_uri =
  let is_apps = server = codex_apps_server in
  List.find_opt
    (fun key ->
      List.mem key always_reserved_meta_keys
      || (is_apps && (key = "connector_id" || key = "link_id"))
      || (is_apps && key = "_codex_apps" && codex_apps_has_resource_uri))
    keys

let reserved_meta_error key =
  Printf.sprintf "reserved resource read metadata key: %s" key

let meta_must_be_map_error = "_meta must be a map"
let trace_context_meta_keys = [ "traceparent"; "tracestate" ]

(* Widget resource reads survive history modes, compaction,
   restarts and app-only visibility: the origin call keeps
   resolving the same widget resource. *)
let widget_read_survives_compaction = true
let widget_read_survives_restart = true
let widget_read_app_only_visibility = true
