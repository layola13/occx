(* Completeness deepening round 10 (2026-12-24, tools line):
   registry-only shallow surface, next layer.  Corrected
   word-boundary census (SCREAMING_SNAKE consts checked by
   lower-casing, acronym types by acronym-aware snake_case;
   registry/selftest text excluded) over the 18 owning
   crates: pub declarations 1 absent of 1,357
   (git-utils git_config_arg), pub-restricted 1 absent of
   1,658 (core/tools handlers extension_tools mod), and
   private non-test declarations 1,479 absent (fn 1,170,
   struct 156, enum 34, const 75, type 25, static 10,
   mod 6, macro_rules 2; test files, *_tests mods,
   test_sync and bin/test_* servers excluded).  This
   module bodies the whole private const/static/type/mod/
   macro layer (118) plus the 2 pub/pub-restricted
   leftovers = 120 occurrences.  Remaining private layer:
   struct/enum 190, fn 1,170.  Values, strings and error
   wording are upstream-verbatim (codex 52baeae); host
   effects (futures, gauges, task-locals, V8) are refs or
   callbacks; Duration consts are integer milliseconds
   under their exact upstream names.  ococ overlap: goal templates reuse the
   verified Goal_steering embedding; base64 reuses the
   fs-helper codec; no replacement. *)

module Json = Codex_json
module Fs_image = Codex_fs_helper_image_codec_body
module Goal_steering =
  Codex_dispatch_goal_agent_host_semantics.Goal_steering

let bodied_occurrences = 120

let starts_with text prefix =
  let n = String.length prefix in
  String.length text >= n && String.sub text 0 n = prefix

let ends_with text suffix =
  let n = String.length suffix in
  String.length text >= n
  && String.sub text (String.length text - n) n = suffix

let replace_all text ~pattern ~with_ =
  if pattern = "" then text
  else
    let buf = Buffer.create (String.length text) in
    let plen = String.length pattern in
    let rec go i =
      if i >= String.length text then Buffer.contents buf
      else if
        i + plen <= String.length text
        && String.sub text i plen = pattern
      then begin
        Buffer.add_string buf with_;
        go (i + plen)
      end
      else begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
    in
    go 0

(* ---- git-utils fsmonitor.rs: git_config_arg (pub fn,
   the last pub-layer absence) ---- *)

type fsmonitor_override = Fsmonitor_disabled | Fsmonitor_built_in

let git_config_arg = function
  | Fsmonitor_disabled -> "core.fsmonitor=false"
  | Fsmonitor_built_in -> "core.fsmonitor=true"

(* ---- core/tools handlers/mod.rs: extension_tools
   (pub(crate) mod, the last pub-restricted absence).
   ExtensionToolAdapter delegates name/spec/exposure/
   parallel/search to the wrapped executor; environment
   selection: explicit Arguments win, All collapses to the
   default environment only when the executor uses only
   the default, otherwise every turn environment. ---- *)

type 'env extension_tools_environment_selection =
  | Extension_arguments of 'env list
  | Extension_all

let extension_tools_select_environments selection
    ~uses_only_default_environment ~default_environment
    ~turn_environments =
  match selection with
  | Extension_arguments environments -> environments
  | Extension_all ->
      if uses_only_default_environment then
        match default_environment with
        | Some env -> [ env ]
        | None -> []
      else turn_environments

type ('name, 'spec, 'exposure, 'search) extension_tool_adapter = {
  extension_tool_name : unit -> 'name;
  extension_spec : unit -> 'spec;
  extension_exposure : unit -> 'exposure;
  extension_supports_parallel_tool_calls : unit -> bool;
  extension_search_info : unit -> 'search option;
}

(* ---- core/tools executed_tool_calls.rs ---- *)

let max_retained_direct_metadata_bytes = 1024 * 1024
let max_turn_result_body_bytes = 1024 * 1024

let retained_direct_metadata_fits bytes =
  bytes <= max_retained_direct_metadata_bytes

let turn_result_body_fits bytes = bytes <= max_turn_result_body_bytes

(* HashMap<(Discriminant<ResponseItem>, String),
   Vec<ExecutedToolCall>>: keyed by item kind + call id. *)
type ('item_kind, 'call) executed_tool_call_cache =
  ('item_kind * string, 'call list) Hashtbl.t

(* ---- core/tools parallel.rs: log_tool_call macro.
   Emits the codex.tool_call event; a missing duration
   triple logs Empty for all three duration fields. ---- *)

type log_tool_call_field =
  | Log_field of string * string
  | Log_empty_field of string

let log_tool_call ~trace_id ~conversation_id ~turn_id ~tool_name
    ~call_id ~execution_started ~dispatch_duration_ms
    ~handler_duration_ms ~total_duration_ms =
  let durations =
    match
      (dispatch_duration_ms, handler_duration_ms, total_duration_ms)
    with
    | Some dispatch, Some handler, Some total ->
        [ Log_field ("dispatch_duration_ms", string_of_int dispatch);
          Log_field ("handler_duration_ms", string_of_int handler);
          Log_field ("total_duration_ms", string_of_int total) ]
    | _ ->
        [ Log_empty_field "dispatch_duration_ms";
          Log_empty_field "handler_duration_ms";
          Log_empty_field "total_duration_ms" ]
  in
  [ Log_field ("event.name", "codex.tool_call");
    Log_field ("trace_id", trace_id);
    Log_field ("conversation.id", conversation_id);
    Log_field ("turn_id", turn_id);
    Log_field ("tool_name", tool_name);
    Log_field ("call_id", call_id);
    Log_field ("tool_source", "direct");
    Log_field
      ( "execution_started",
        if execution_started then "true" else "false" ) ]
  @ durations
  @ [ Log_field ("message", "tool call completed") ]

(* ---- core/tools router.rs: exposure telemetry labels,
   in registry-count order ---- *)

let exposure_direct = "direct"
let exposure_direct_model_only = "direct_model_only"
let exposure_deferred = "deferred"
let exposure_deferred_model_only = "deferred_model_only"
let exposure_code_mode_only = "code_mode_only"
let exposure_hidden = "hidden"

type tool_exposure_label =
  | Exposure_direct
  | Exposure_direct_model_only
  | Exposure_deferred
  | Exposure_deferred_model_only
  | Exposure_code_mode_only
  | Exposure_hidden

let exposure_label = function
  | Exposure_direct -> exposure_direct
  | Exposure_direct_model_only -> exposure_direct_model_only
  | Exposure_deferred -> exposure_deferred
  | Exposure_deferred_model_only -> exposure_deferred_model_only
  | Exposure_code_mode_only -> exposure_code_mode_only
  | Exposure_hidden -> exposure_hidden

let exposure_counts entries =
  let count wanted =
    List.fold_left
      (fun acc exposure -> if exposure = wanted then acc + 1 else acc)
      0 entries
  in
  List.map
    (fun exposure -> (exposure_label exposure, count exposure))
    [ Exposure_direct; Exposure_direct_model_only; Exposure_deferred;
      Exposure_deferred_model_only; Exposure_code_mode_only;
      Exposure_hidden ]

(* ---- core/tools code_mode/execute_handler.rs ---- *)

(* (Arc<ToolSpec>, Option<Arc<dyn CoreToolRuntime>>) *)
type ('spec, 'runtime) code_mode_nested_tool = 'spec * 'runtime option

(* ---- core/tools handlers: apply_patch, plugin list,
   view_image, wait_for_environment, runtimes ---- *)

let apply_patch_argument_diff_buffer_interval = 500

let max_list_available_plugins_to_install_description_chars = 240

let truncate_plugin_description description =
  if
    String.length description
    <= max_list_available_plugins_to_install_description_chars
  then description
  else
    String.sub description 0
      max_list_available_plugins_to_install_description_chars

let view_image_unsupported_message =
  "view_image is not allowed because you do not support image inputs"

let default_tool_description =
  "Wait for a selected execution environment marked as `starting` to become available. Use this when the current task needs that environment's files, commands, or installed capabilities. Do not wait if the task can be completed using tools already available, such as connectors. Waiting may take several minutes and blocks other tool calls. If startup fails, continue without that environment."

let default_environment_id_description =
  "The exact environment ID marked as `starting` in `<environment_context>`."

let remote_network_policy_decision_margin = 10_000

(* Decision deadline is the request timeout extended by
   the margin so a remote policy answer can still land. *)
let remote_network_policy_deadline_ms timeout_ms =
  timeout_ms + remote_network_policy_decision_margin

(* ---- core/unified_exec ---- *)

(* Arc<Mutex<Option<PluginMetricsSidecar>>> *)
type 'sidecar shared_plugin_metrics_sidecar = 'sidecar option ref

let take_plugin_metrics_sidecar sidecar =
  let taken = !sidecar in
  sidecar := None;
  taken

let early_exit_grace_period = 150
let remote_output_drain_grace = 5_000
let late_network_denial_grace_period = 100
let post_exit_close_wait_cap = 50

(* Test-only override for deterministic process IDs. *)
let force_deterministic_process_ids = ref false

let set_deterministic_process_ids_for_tests enabled =
  force_deterministic_process_ids := enabled

(* ---- tools: tool_call.rs, json_schema/compaction.rs ---- *)

(* Box<dyn FnOnce() -> Box<[ResponseItem]>>: deferred
   history materializes exactly once. *)
type 'item history_loader = unit -> 'item list

let history_loader_once load =
  let state = ref (Some load) in
  fun () ->
    match !state with
    | Some load ->
        state := None;
        load ()
    | None -> invalid_arg "history loader already consumed"

(* fn(&mut JsonValue): one in-place compaction pass. *)
type large_schema_compaction_pass = Json.t -> Json.t

let run_large_schema_compaction_passes passes schema =
  List.fold_left (fun value pass -> pass value) schema passes

(* ---- codex-mcp agent_plugin_config.rs ---- *)

let agent_plugin_mcp_schema_uri =
  "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json"

let supported_agent_plugin_mcp_schema_uris =
  [ agent_plugin_mcp_schema_uri ]

let agent_plugin_mcp_schema_supported uri =
  List.mem uri supported_agent_plugin_mcp_schema_uris

(* ---- codex-mcp auth_changes.rs / connection_pool.rs:
   both bounded waits are five seconds ---- *)

let send_timeout = 5_000
let lease_request_timeout = 5_000

(* ---- codex-mcp client_tool_catalog.rs ---- *)

(* watch::Receiver<Option<Arc<ConnectorRuntimeSnapshot>>>:
   latest published catalog, None before first publish. *)
type 'snapshot tool_catalog_updates = 'snapshot option ref

let notification_refresh_cooldown = 5_000

let notification_refresh_allowed ~last_refresh_ms ~now_ms =
  now_ms - last_refresh_ms >= notification_refresh_cooldown

(* ---- codex-mcp connection_manager.rs: live gauge ---- *)

type gauge = { gauge_name : string; mutable gauge_value : int }

let live_connections =
  { gauge_name = "mcp.connections.live"; gauge_value = 0 }

let live_connections_inc () =
  live_connections.gauge_value <- live_connections.gauge_value + 1

let live_connections_dec () =
  live_connections.gauge_value <- live_connections.gauge_value - 1

(* ---- codex-mcp elicitation.rs ---- *)

let next_elicitation_request_id = ref 0

(* AtomicU64 fetch_add(1): returns the previous value. *)
let allocate_elicitation_request_id () =
  let id = !next_elicitation_request_id in
  next_elicitation_request_id := id + 1;
  id

(* user_verification_elicitation mod: device verification
   routes directly to the app, outside automated approval
   policy, only for a host-owned Apps plugin service with
   both an event sink and an authority; every other shape
   cancels with the ApprovalUnavailable meta reason. *)
type user_verification_route =
  | Route_to_app
  | Route_cancel_approval_unavailable

let user_verification_elicitation_route ~has_events ~has_authority
    ~host_owned_apps_plugin_service =
  if has_events && has_authority && host_owned_apps_plugin_service
  then Route_to_app
  else Route_cancel_approval_unavailable

(* dyn Fn(ElicitationPolicy) -> Box<dyn Send + Sync>:
   registering returns the registration guard. *)
type ('policy, 'guard) register_elicitation = 'policy -> 'guard

(* HashMap<(String, RequestId), ElicitationResponder> *)
type ('request_id, 'responder) responder_map =
  (string * 'request_id, 'responder) Hashtbl.t

(* ---- codex-mcp pagination.rs ---- *)

let max_mcp_catalog_pages = 100
let max_mcp_pagination_cursor_bytes = 64 * 1024
let default_mcp_pagination_timeout = 30_000

let pagination_page_limit_error method_ =
  Printf.sprintf "%s exceeded the pagination limit of %d pages"
    method_ max_mcp_catalog_pages

let pagination_cursor_error method_ =
  Printf.sprintf
    "%s returned a pagination cursor exceeding %d bytes" method_
    max_mcp_pagination_cursor_bytes

let pagination_timeout_ms overall_timeout_ms =
  match overall_timeout_ms with
  | Some timeout -> timeout
  | None -> default_mcp_pagination_timeout

(* ---- codex-mcp rmcp_client.rs ---- *)

let codex_apps_reconnect_max_backoff = 30_000

let codex_apps_reconnect_backoff_ms attempt_ms =
  min attempt_ms codex_apps_reconnect_max_backoff

(* Shared<BoxFuture<Result<(), String>>>: one shutdown
   outcome observed by every waiter. *)
type startup_shutdown = (unit, string) result option ref

let startup_shutdown_resolve cell outcome =
  match !cell with
  | Some _ -> ()
  | None -> cell := Some outcome

(* ---- codex-mcp tool_catalog_cache.rs ---- *)

let tool_catalog_cache_ttl = 30 * 60 * 1000

let tool_catalog_cache_fresh ~stored_ms ~now_ms =
  now_ms - stored_ms < tool_catalog_cache_ttl

(* ---- codex-mcp trusted_access.rs ---- *)

let max_verified_access_response_bytes = 1024 * 1024
let cyber_trusted_access_entitlement = "cyber_trusted_access"
let trusted_access_timeout = 2_500

let verified_access_response_fits bytes =
  bytes <= max_verified_access_response_bytes

(* ---- codex-mcp connection_manager/tool_catalog.rs:
   model visibility from _meta.ui.visibility ---- *)

let search_model_switch_timeout = 2_000
let mcp_ui_meta_key = "ui"
let mcp_ui_visibility_meta_key = "visibility"
let mcp_ui_model_visibility = "model"

(* Tools without visibility metadata remain visible;
   tools with it are hidden unless it includes "model". *)
let tool_is_model_visible visibility =
  match visibility with
  | None -> true
  | Some values -> List.mem mcp_ui_model_visibility values

(* ---- codex-mcp mcp/mod.rs ---- *)

let mcp_tool_name_prefix = "mcp"
let codex_connectors_token_env_var = "CODEX_CONNECTORS_TOKEN"

let qualified_mcp_tool_name server tool =
  mcp_tool_name_prefix ^ "__" ^ server ^ "__" ^ tool

(* ---- rmcp-client ema_resource.rs / transports ---- *)

let ema_discovery_timeout = 30_000
let max_mcp_stdout_line_bytes = 8 * 1024 * 1024
(* Stderr is diagnostic only and does not need the
   protocol stream's allowance. *)
let max_mcp_stderr_line_bytes = 1024 * 1024

let mcp_stdout_line_fits bytes = bytes <= max_mcp_stdout_line_bytes
let mcp_stderr_line_fits bytes = bytes <= max_mcp_stderr_line_bytes

(* ---- rmcp-client http_client_adapter.rs ---- *)

let event_stream_response_timeout = 30_000
(* A coordinated OAuth refresh can hold the manager
   through a 60s credential-lock wait and a 45s provider
   request; leave time for persistence before DELETE. *)
let recovery_cleanup_auth_timeout = 120_000
let recovery_handshake_cleanup_timeout = 5_000

(* ---- rmcp-client http_headers.rs ---- *)

(* Shared<BoxFuture<Result<Arc<HeaderMap>, Arc<str>>>> *)
type 'headers cached_headers =
  ('headers, string) result option ref

let cached_headers_get cell compute =
  match !cell with
  | Some outcome -> outcome
  | None ->
      let outcome = compute () in
      cell := Some outcome;
      outcome

(* ---- rmcp-client lib.rs mods: program_resolver,
   tool_list_changes ---- *)

(* Unix: program unchanged (shebang/PATH handled by the
   OS).  Windows: which-style resolution including script
   extensions; failure falls back to the original path. *)
let program_resolver_resolve ~windows ~which program =
  if not windows then Ok program
  else
    match which program with
    | Ok resolved -> Ok resolved
    | Error _ -> Ok program

(* Catalog invalidations are recorded in transport order:
   a ToolListChanged notification bumps the revision
   before the message is handed to the SDK. *)
type tool_list_revision = int ref

let tool_list_changes_observe revision is_tool_list_changed =
  if is_tool_list_changed then incr revision;
  !revision

(* ---- rmcp-client oauth.rs / oauth_http_client.rs ---- *)

(* BTreeMap<String, FallbackTokenEntry>: sorted by key. *)
type 'entry fallback_file = (string * 'entry) list

let fallback_file_lookup file key = List.assoc_opt key file

let next_oauth_request_id = ref 0

let allocate_oauth_request_id () =
  let id = !next_oauth_request_id in
  next_oauth_request_id := id + 1;
  id

(* ---- rmcp-client perform_oauth_login.rs:
   callback_input mod.  A pasted redirect is accepted
   without navigating to it; the prepared callback
   address is checked before state/issuer validation and
   code exchange. ---- *)

type callback_input_check =
  | Callback_address_matches
  | Callback_address_mismatch

let callback_input_check_address ~prepared ~pasted =
  if prepared = pasted then Callback_address_matches
  else Callback_address_mismatch

(* ---- rmcp-client recovery_handshake_cleanup.rs /
   stdio_server_launcher.rs ---- *)

(* Result<(), StreamableHttpError<...>> *)
type 'error cleanup_result = (unit, 'error) result

(* Shared<BoxFuture<Result<(), Arc<io::Error>>>> *)
type 'error local_process_cleanup_result =
  (unit, 'error) result option ref

let process_group_term_grace_period = 2_000
let restart_drain_grace_period = 250
let stderr_reader_drain_grace_period = 250

(* ---- rmcp-client request_hook.rs: protected headers.
   A hook header must start with x-, must not already
   exist, and must not match a reserved name, prefix or
   suffix (header names are lower-case by construction). ---- *)

let reserved_names =
  [ "x-codex-agent-scope"; "x-openai-product-sku";
    "x-openai-internal-caller";
    "x-openai-connectors-authorization-schema"; "x-api-key";
    "x-real-ip"; "x-original-forwarded-for"; "x-original-url";
    "x-original-uri"; "x-rewrite-url"; "x-http-method";
    "x-http-method-override"; "x-method-override" ]

let reserved_prefixes = [ "x-openai-trusted-"; "x-forwarded-"; "x-envoy-" ]
let reserved_suffixes = [ "-authorization"; "-token" ]

let request_hook_header_protected name =
  List.mem name reserved_names
  || List.exists (starts_with name) reserved_prefixes
  || List.exists (ends_with name) reserved_suffixes

let request_hook_header_allowed ~already_present name =
  (not already_present)
  && starts_with name "x-"
  && not (request_hook_header_protected name)

let protected_http_header_error =
  "MCP request hook supplied a protected HTTP header"

(* ---- rmcp-client trace_context.rs: task-local ---- *)

(* tokio::task_local CURRENT_REQUEST_TRACE: scoped value,
   restored on exit, absent outside the scope. *)
let current_request_trace : string option ref = ref None

let with_current_request_trace trace run =
  let previous = !current_request_trace in
  current_request_trace := Some trace;
  match run () with
  | value ->
      current_request_trace := previous;
      value
  | exception exn ->
      current_request_trace := previous;
      raise exn

(* ---- rmcp-client www_authenticate.rs ---- *)

(* (&str, Option<String>) and (&str, Option<AuthParameter>) *)
type auth_parameter = string * string option
type challenge_start = string * auth_parameter option

(* ---- rmcp-client oauth lock files: both locks share
   the 60s acquire / 50ms retry shape; the contention
   event target distinguishes the two locks. ---- *)

let refresh_lock_acquire_timeout = 60_000
let refresh_lock_retry_sleep = 50
let store_lock_acquire_timeout = 60_000
let store_lock_retry_sleep = 50

module Refresh_lock = struct
  let lock_contention_event_target =
    "codex_rmcp_client::oauth::refresh_lock::contention"
end

module Store_lock = struct
  let lock_contention_event_target =
    "codex_rmcp_client::oauth::store_lock::contention"
end

let lock_retry_attempts ~acquire_timeout_ms ~retry_sleep_ms =
  acquire_timeout_ms / retry_sleep_ms

(* ---- apply-patch parser.rs ---- *)

let parse_in_strict_mode = false

(* ---- file-system find_up.rs / metadata_batch.rs ---- *)

module Find_up = struct
  let max_concurrent_probes = 256
end

module Metadata_batch = struct
  let max_concurrent_probes = 256
end

let probe_batch_size pending =
  min pending Find_up.max_concurrent_probes

(* ---- exec-server-protocol protocol.rs:
   impl_wire_filesystem_request macro + base64_bytes mod.
   Destructuring both types makes adding a request field
   require updating the wire conversion; the sandbox is
   the only field whose representation changes. ---- *)

let impl_wire_filesystem_request_table =
  [ ("WireFsReadFileParams", "FsReadFileParams",
     [ "path"; "follow_symlinks" ]);
    ("WireFsOpenParams", "FsOpenParams",
     [ "handle_id"; "path"; "mode" ]);
    ("WireFsWriteFileParams", "FsWriteFileParams",
     [ "path"; "data_base64"; "follow_symlinks" ]);
    ("WireFsCreateDirectoryParams", "FsCreateDirectoryParams",
     [ "path"; "recursive"; "follow_symlinks" ]);
    ("WireFsGetMetadataParams", "FsGetMetadataParams",
     [ "path"; "follow_symlinks" ]);
    ("WireFsCanonicalizeParams", "FsCanonicalizeParams", [ "path" ]);
    ("WireFsReadDirectoryParams", "FsReadDirectoryParams", [ "path" ]);
    ("WireFsWalkParams", "FsWalkParams", [ "path"; "options" ]);
    ("WireFsRemoveParams", "FsRemoveParams",
     [ "path"; "recursive"; "force"; "follow_symlinks" ]);
    ("WireFsCopyParams", "FsCopyParams",
     [ "source_path"; "destination_path"; "recursive" ]) ]

(* From<request> for wire: fields pass through, sandbox
   maps into its wire form. *)
let impl_wire_filesystem_request_convert ~fields ~sandbox ~into_wire =
  (fields, Option.map into_wire sandbox)

(* try_into_request: resolve optional wire sandbox intent
   before it reaches an executor handler. *)
let impl_wire_filesystem_request_try_into ~fields ~sandbox ~resolve =
  match sandbox with
  | None -> Ok (fields, None)
  | Some wire -> (
      match resolve wire with
      | Ok resolved -> Ok (fields, Some resolved)
      | Error error -> Error error)

(* base64_bytes: serde as a standard-base64 string;
   decode failure is a custom serde error. *)
let base64_bytes_serialize bytes = Fs_image.base64_encode bytes

let base64_bytes_deserialize encoded =
  Fs_image.base64_decode encoded

(* ---- exec-server-protocol rpc.rs: serde_json presents
   arbitrary-precision numbers / raw values to visitors
   as a synthetic one-entry map keyed by these tokens. ---- *)

let serde_json_number_token = "$serde_json::private::Number"
let serde_json_raw_value_token = "$serde_json::private::RawValue"

type serde_json_synthetic =
  | Synthetic_number
  | Synthetic_raw_value
  | Synthetic_plain

let serde_json_synthetic_of_first_key = function
  | key when key = serde_json_number_token -> Synthetic_number
  | key when key = serde_json_raw_value_token -> Synthetic_raw_value
  | _ -> Synthetic_plain

(* ---- code-mode grpc_session ---- *)

let transport_timeout = 60_000

(* CodeModeHostClient<GrpcTransport> *)
type 'transport grpc_client = 'transport

(* watch::Receiver<Option<Result<(), String>>> *)
type shutdown_result_receiver = (unit, string) result option ref

let shutdown_result_wait cell =
  match !cell with Some outcome -> Some outcome | None -> None

(* ---- code-mode-host ---- *)

let otel_shutdown_timeout = 5_000

(* Pin<Box<dyn Stream<Item = Result<T, Status>>>> and
   Pin<Box<dyn Future<Output = Result<Response<T>, Status>>>> *)
type ('item, 'status) grpc_stream = ('item, 'status) result list
type ('response, 'status) grpc_future = unit -> ('response, 'status) result

type ('event, 'status) open_session_stream =
  ('event, 'status) grpc_stream

type ('tool_call, 'status) subscribe_to_tool_calls_stream =
  ('tool_call, 'status) grpc_stream

type ('event, 'status) execute_stream = ('event, 'status) grpc_stream

let max_subscriptions = 128

let subscription_admitted current = current < max_subscriptions

(* ---- code-mode-protocol description.rs ---- *)

let image_helper_placeholder = "{{ image_helper }}"

let render_exec_description template ~default_exec_yield_time_ms
    ~image_helper =
  template
  |> replace_all
       ~pattern:"{{ default_exec_yield_time_ms }}"
       ~with_:(string_of_int default_exec_yield_time_ms)
  |> replace_all ~pattern:image_helper_placeholder ~with_:image_helper

(* ---- code-mode-runtime service.rs: yield grace.  A
   yield at or above the floor gets the grace added
   (saturating) before the max-yield cap applies. ---- *)

let yield_grace_period = 1_000
let min_yield_time_for_grace = 10_000

let resolve_yield_timeout_ms yield_time_ms =
  if yield_time_ms >= min_yield_time_for_grace then
    yield_time_ms + yield_grace_period
  else yield_time_ms

(* ---- code-mode-runtime v8_init.rs: OnceLock ---- *)

(* OnceLock<Result<V8Initialization, String>>: the first
   initialization outcome is retained for the process. *)
type 'init v8_initialization_cell =
  ('init, string) result option ref

let v8_initialization : unit v8_initialization_cell = ref None

let v8_initialization_get_or_init cell initialize =
  match !cell with
  | Some outcome -> outcome
  | None ->
      let outcome = initialize () in
      cell := Some outcome;
      outcome

(* ---- code-mode-runtime runtime/value.rs ---- *)

let content_helper_expects_message =
  "content expects one MCP ContentBlock"

let image_helper_expects_message =
  "image expects a non-empty image URL string, an object with image_url and optional detail, or a raw MCP image block"

let audio_helper_expects_message =
  "audio expects a non-empty audio URL string, an object with audio_url, or a raw MCP audio block"

(* ---- code-mode-runtime session_runtime/mod.rs ---- *)

(* Pin<Box<dyn Future<Output = Result<CellEvent, Error>>>> *)
type ('event, 'error) runtime_event_future =
  unit -> ('event, 'error) result

(* ---- shell-command bash.rs: word-only command
   sequence node kinds and punctuation ---- *)

let allowed_kinds =
  [ "program"; "list"; "pipeline"; "command"; "command_name"; "word";
    "string"; "string_content"; "raw_string"; "number";
    "concatenation" ]

let allowed_punct_tokens = [ "&&"; "||"; ";"; "|"; "\""; "'" ]

let bash_node_allowed ~named kind =
  if named then List.mem kind allowed_kinds
  else List.mem kind allowed_punct_tokens

(* ---- shell-command powershell_parser.rs: the embedded
   long-lived AST parser script (include_str), verbatim.
   One child per executable variant; newline-delimited
   JSON requests, one compact JSON line per request. ---- *)

let powershell_parser_script = "$ErrorActionPreference = 'Stop'\n$ProgressPreference = 'SilentlyContinue'\n\n# Long-lived "
  ^ "PowerShell AST parser used by the Rust command-safety layer on Windows.\n# The caller star"
  ^ "ts one child process per PowerShell executable variant and then sends\n# newline-delimited"
  ^ " JSON requests over stdin:\n#   { \"id\": <u64>, \"payload\": \"<base64-encoded UTF-16LE s"
  ^ "cript>\" }\n# We answer with one compact JSON line per request:\n#   { \"id\": <same>, \"s"
  ^ "tatus\": \"ok\", \"commands\": [[\"Get-Content\", \"foo.txt\"]] }\n# or:\n#   { \"id\": <s"
  ^ "ame>, \"status\": \"parse_failed\" | \"parse_errors\" | \"unsupported\" }\n#\n# \"unsuppor"
  ^ "ted\" is intentional: it means the script parsed successfully, but the AST\n# included con"
  ^ "structs that we conservatively refuse to lower into argv-like command words.\n# The Rust s"
  ^ "ide treats that the same way as an unsafe command.\n\n# Use BOM-free UTF-8 on the protocol"
  ^ " stream so Rust sees clean JSON lines with no\n# leading BOM bytes on the first response.\n$utf8 = [System.Text.UTF8Encoding]::new($false)\n$stdin = [System.IO.StreamReader]::new(["
  ^ "Console]::OpenStandardInput(), $utf8, $false)\n$stdout = [System.IO.StreamWriter]::new([Co"
  ^ "nsole]::OpenStandardOutput(), $utf8)\n$stdout.AutoFlush = $true\n\nfunction Invoke-ParseRe"
  ^ "quest {\n    param($RequestId, $Source)\n\n    $tokens = $null\n    $errors = $null\n\n   "
  ^ " $ast = $null\n    try {\n        $ast = [System.Management.Automation.Language.Parser]::P"
  ^ "arseInput(\n            $Source,\n            [ref]$tokens,\n            [ref]$errors\n   "
  ^ "     )\n    } catch {\n        return @{ id = $RequestId; status = 'parse_failed' }\n    }"
  ^ "\n\n    if ($errors.Count -gt 0) {\n        return @{ id = $RequestId; status = 'parse_err"
  ^ "ors' }\n    }\n\n    # Top-level AST regions and collections outside the end-block stateme"
  ^ "nt list\n    # can execute code that the command lowering below does not inspect.\n    $cl"
  ^ "eanBlock = $ast.PSObject.Properties['CleanBlock']\n    if (\n        $ast.ParamBlock -ne $"
  ^ "null -or\n        $ast.DynamicParamBlock -ne $null -or\n        $ast.BeginBlock -ne $null "
  ^ "-or\n        $ast.ProcessBlock -ne $null -or\n        ($cleanBlock -ne $null -and $cleanBl"
  ^ "ock.Value -ne $null) -or\n        $ast.UsingStatements.Count -gt 0 -or\n        $ast.EndBl"
  ^ "ock.Traps.Count -gt 0\n    ) {\n        return @{ id = $RequestId; status = 'unsupported' "
  ^ "}\n    }\n\n    # PowerShell's stop-parsing marker hands the remaining source text to nati"
  ^ "ve\n    # commands with runtime argument handling that does not match the AST shape we\n  "
  ^ "  # flatten below. Keep that form out of the argv-like lowering path entirely.\n    foreac"
  ^ "h ($token in $tokens) {\n        if ($token.Text -eq '--%') {\n            return @{ id = "
  ^ "$RequestId; status = 'unsupported' }\n        }\n    }\n\n    # Only accept AST shapes we "
  ^ "can flatten into a list of argv-like command words.\n    # Anything more dynamic than that"
  ^ " becomes \"unsupported\" instead of being guessed at.\n    $commands = [System.Collections"
  ^ ".ArrayList]::new()\n\n    foreach ($statement in $ast.EndBlock.Statements) {\n        if ("
  ^ "-not (Add-CommandsFromPipelineBase $statement $commands)) {\n            $commands = $null"
  ^ "\n            break\n        }\n    }\n\n    if ($commands -ne $null) {\n        $normaliz"
  ^ "ed = [System.Collections.ArrayList]::new()\n        foreach ($cmd in $commands) {\n       "
  ^ "     # Convert every successful parse result to an array-of-arrays shape so the Rust\n    "
  ^ "        # side can deserialize one uniform representation.\n            if ($cmd -is [stri"
  ^ "ng]) {\n                $null = $normalized.Add(@($cmd))\n                continue\n      "
  ^ "      }\n\n            if ($cmd -is [System.Array] -or $cmd -is [System.Collections.IEnume"
  ^ "rable]) {\n                $null = $normalized.Add(@($cmd))\n                continue\n   "
  ^ "         }\n\n            $normalized = $null\n            break\n        }\n\n        $co"
  ^ "mmands = $normalized\n    }\n\n    if ($commands -eq $null) {\n        return @{ id = $Req"
  ^ "uestId; status = 'unsupported' }\n    }\n\n    return @{ id = $RequestId; status = 'ok'; c"
  ^ "ommands = $commands }\n}\n\nfunction Write-Response {\n    param($Response)\n\n    $stdout"
  ^ ".WriteLine(($Response | ConvertTo-Json -Compress -Depth 3))\n}\n\nfunction Convert-Command"
  ^ "Element {\n    param($element)\n\n    # Accept only literal-ish command elements. Variable"
  ^ " expansion, subexpressions, splats,\n    # and other dynamic forms return $null so the who"
  ^ "le request becomes unsupported.\n    if ($element -is [System.Management.Automation.Langua"
  ^ "ge.StringConstantExpressionAst]) {\n        return @($element.Value)\n    }\n\n    if ($el"
  ^ "ement -is [System.Management.Automation.Language.ExpandableStringExpressionAst]) {\n      "
  ^ "  if ($element.NestedExpressions.Count -gt 0) {\n            return $null\n        }\n    "
  ^ "    return @($element.Value)\n    }\n\n    if ($element -is [System.Management.Automation."
  ^ "Language.ConstantExpressionAst]) {\n        return @($element.Value.ToString())\n    }\n\n"
  ^ "    if ($element -is [System.Management.Automation.Language.CommandParameterAst]) {\n     "
  ^ "   if ($element.Argument -eq $null) {\n            return @('-' + $element.ParameterName)\n        }\n\n        if ($element.Argument -is [System.Management.Automation.Language.Str"
  ^ "ingConstantExpressionAst]) {\n            return @('-' + $element.ParameterName, $element."
  ^ "Argument.Value)\n        }\n\n        if ($element.Argument -is [System.Management.Automat"
  ^ "ion.Language.ConstantExpressionAst]) {\n            return @('-' + $element.ParameterName,"
  ^ " $element.Argument.Value.ToString())\n        }\n\n        return $null\n    }\n\n    retu"
  ^ "rn $null\n}\n\nfunction Convert-PipelineElement {\n    param($element)\n\n    if ($element"
  ^ " -is [System.Management.Automation.Language.CommandAst]) {\n        # Redirections and inv"
  ^ "ocation operators make the command harder to classify safely,\n        # so reject them ra"
  ^ "ther than trying to normalize them.\n        if ($element.Redirections.Count -gt 0) {\n   "
  ^ "         return $null\n        }\n\n        if (\n            $element.InvocationOperator "
  ^ "-ne $null -and\n            $element.InvocationOperator -ne [System.Management.Automation."
  ^ "Language.TokenKind]::Unknown\n        ) {\n            return $null\n        }\n\n        "
  ^ "$parts = @()\n        foreach ($commandElement in $element.CommandElements) {\n           "
  ^ " $converted = Convert-CommandElement $commandElement\n            if ($converted -eq $null"
  ^ ") {\n                return $null\n            }\n            $parts += $converted\n      "
  ^ "  }\n        return $parts\n    }\n\n    if ($element -is [System.Management.Automation.La"
  ^ "nguage.CommandExpressionAst]) {\n        if ($element.Redirections.Count -gt 0) {\n       "
  ^ "     return $null\n        }\n\n        # Allow a parenthesized single pipeline element li"
  ^ "ke \"(Get-Content foo.rs -Raw)\" so\n        # the caller still sees the inner command wor"
  ^ "ds. More complex expressions stay unsupported.\n        if ($element.Expression -is [Syste"
  ^ "m.Management.Automation.Language.ParenExpressionAst]) {\n            $innerPipeline = $ele"
  ^ "ment.Expression.Pipeline\n            if ($innerPipeline -and $innerPipeline.PipelineEleme"
  ^ "nts.Count -eq 1) {\n                return Convert-PipelineElement $innerPipeline.Pipeline"
  ^ "Elements[0]\n            }\n        }\n\n        return $null\n    }\n\n    return $null\n"
  ^ "}\n\nfunction Add-CommandsFromPipelineAst {\n    param($pipeline, $commands)\n\n    if ($p"
  ^ "ipeline.PipelineElements.Count -eq 0) {\n        return $false\n    }\n\n    foreach ($ele"
  ^ "ment in $pipeline.PipelineElements) {\n        $words = Convert-PipelineElement $element\n"
  ^ "        if ($words -eq $null -or $words.Count -eq 0) {\n            return $false\n       "
  ^ " }\n        $null = $commands.Add($words)\n    }\n\n    return $true\n}\n\nfunction Add-Co"
  ^ "mmandsFromPipelineChain {\n    param($chain, $commands)\n\n    if (-not (Add-CommandsFromP"
  ^ "ipelineBase $chain.LhsPipelineChain $commands)) {\n        return $false\n    }\n\n    if "
  ^ "(-not (Add-CommandsFromPipelineAst $chain.RhsPipeline $commands)) {\n        return $false"
  ^ "\n    }\n\n    return $true\n}\n\nfunction Add-CommandsFromPipelineBase {\n    param($pipe"
  ^ "line, $commands)\n\n    if ($pipeline -is [System.Management.Automation.Language.PipelineA"
  ^ "st]) {\n        return Add-CommandsFromPipelineAst $pipeline $commands\n    }\n\n    # Win"
  ^ "dows PowerShell 5.1 does not define PipelineChainAst, so avoid a direct type\n    # refere"
  ^ "nce here and instead check the runtime type name.\n    if ($pipeline.GetType().FullName -e"
  ^ "q 'System.Management.Automation.Language.PipelineChainAst') {\n        return Add-Commands"
  ^ "FromPipelineChain $pipeline $commands\n    }\n\n    return $false\n}\n\n# This script stay"
  ^ "s alive so the Rust caller can amortize PowerShell startup across\n# many parse requests. "
  ^ "Each request and response is one compact JSON line.\nwhile (($requestLine = $stdin.ReadLin"
  ^ "e()) -ne $null) {\n    $request = $null\n    try {\n        $request = $requestLine | Conv"
  ^ "ertFrom-Json\n    } catch {\n        Write-Response @{ id = $null; status = 'parse_failed'"
  ^ " }\n        continue\n    }\n\n    # We process requests serially, but still echo the id b"
  ^ "ack so the Rust side can\n    # detect protocol desyncs instead of silently trusting mixed"
  ^ " stdout.\n    $requestId = $request.id\n    $payload = $request.payload\n    if ([string]:"
  ^ ":IsNullOrEmpty($payload)) {\n        Write-Response @{ id = $requestId; status = 'parse_fa"
  ^ "iled' }\n        continue\n    }\n\n    try {\n        $source =\n            [System.Text"
  ^ ".Encoding]::Unicode.GetString(\n                [System.Convert]::FromBase64String($payloa"
  ^ "d)\n            )\n    } catch {\n        Write-Response @{ id = $requestId; status = 'par"
  ^ "se_failed' }\n        continue\n    }\n\n    Write-Response (Invoke-ParseRequest -RequestI"
  ^ "d $requestId -Source $source)\n}\n"

(* ---- shell-command windows_dangerous_commands.rs ---- *)

let cmd_separators = [ "&"; "&&"; "|"; "||" ]

let cmd_segments tokens =
  let rec go current acc = function
    | [] -> List.rev (List.rev current :: acc)
    | token :: rest ->
        if List.mem token cmd_separators then
          go [] (List.rev current :: acc) rest
        else go (token :: current) acc rest
  in
  go [] [] tokens

let seg_seps = [ ';'; '|'; '&'; '\n'; '\r'; '\t' ]
(* Soft separators: punctuation that can stick to tokens
   (blocks, parens, brackets, commas, etc.). *)
let soft_seps = [ '{'; '}'; '('; ')'; '['; ']'; ','; ';' ]

let split_on_separators separators text =
  let buf = Buffer.create 16 in
  let parts = ref [] in
  String.iter
    (fun c ->
      if List.mem c separators then begin
        if Buffer.length buf > 0 then begin
          parts := Buffer.contents buf :: !parts;
          Buffer.clear buf
        end
      end
      else Buffer.add_char buf c)
    text;
  if Buffer.length buf > 0 then parts := Buffer.contents buf :: !parts;
  List.rev !parts

(* ---- git-utils info.rs / status.rs ---- *)

let git_command_timeout = 5_000

(* BoxFuture<'static, Option<GitWorktreeStatus>> *)
type 'status git_status_future = unit -> 'status option

(* Mutex<HashMap<PathBuf, WeakShared<GitStatusFuture>>>:
   concurrent probes of one worktree share one run. *)
type 'status git_status_runs =
  (string, 'status git_status_future option ref) Hashtbl.t

let git_status_run_shared runs path start =
  match Hashtbl.find_opt runs path with
  | Some cell -> (
      match !cell with
      | Some future -> future
      | None ->
          let future = start () in
          cell := Some future;
          future)
  | None ->
      let future = start () in
      Hashtbl.replace runs path (ref (Some future));
      future

(* ---- ext/goal steering.rs: LazyLock<Template> statics.
   Templates are the verified Goal_steering embeddings;
   parsing is lazy and an invalid embedded template
   panics with the upstream wording. ---- *)

type goal_prompt_template = {
  template_name : string;
  template_source : string;
  mutable template_parsed : string list option;
}

let parse_embedded_template source template_name =
  let placeholders = ref [] in
  let rec scan i =
    if i + 1 < String.length source then
      if source.[i] = '{' && source.[i + 1] = '{' then
        match
          let rec find j =
            if j + 1 >= String.length source then None
            else if source.[j] = '}' && source.[j + 1] = '}' then
              Some j
            else find (j + 1)
          in
          find (i + 2)
        with
        | Some close ->
            placeholders :=
              String.trim (String.sub source (i + 2) (close - i - 2))
              :: !placeholders;
            scan (close + 2)
        | None ->
            failwith
              (Printf.sprintf "embedded template %s is invalid: %s"
                 template_name "unclosed placeholder")
      else scan (i + 1)
  in
  scan 0;
  List.rev !placeholders

let goal_template_placeholders template =
  match template.template_parsed with
  | Some placeholders -> placeholders
  | None ->
      let placeholders =
        parse_embedded_template template.template_source
          template.template_name
      in
      template.template_parsed <- Some placeholders;
      placeholders

let continuation_prompt_template =
  { template_name = "goals/continuation.md";
    template_source = Goal_steering.continuation_template;
    template_parsed = None }

let continuation_prompt_without_update_plan =
  { template_name = "goals/continuation.md";
    template_source =
      Goal_steering.without_update_plan_instructions
        Goal_steering.continuation_template;
    template_parsed = None }

let budget_limit_prompt_template =
  { template_name = "goals/budget_limit.md";
    template_source = Goal_steering.budget_limit_template;
    template_parsed = None }

let objective_updated_prompt_template =
  { template_name = "goals/objective_updated.md";
    template_source = Goal_steering.objective_updated_template;
    template_parsed = None }
