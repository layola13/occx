(* Completeness deepening round: behavioral 1:1 transcription of the
   small app-server modules that previously carried only the generic
   inventory note (openai/codex 52baeae, codex-rs/app-server/src/).
   Pure logic, validation, constants, wire shapes and the synchronous
   state machines behind the async shells; live core/network/file
   watcher backends stay registered in COVERAGE.md.  Sections:
   auth_mode, error_code, server_request_error, models, filters,
   app_info, dynamic_tools, connection_cleanup, connection_rpc_gate,
   turn_admission, model_catalog, skills_watcher, transport, main,
   bin/exec_server. *)

module J = Codex_json

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let field_or_null key json =
  Option.value (J.find key json) ~default:J.Null

let opt_field key json =
  match J.find key json with Some J.Null | None -> None | Some v -> Some v

(* ---------- auth_mode.rs ---------- *)
(* Domain AuthMode -> wire AuthMode is the identity on these 8 variants;
   anything else has no wire counterpart. *)

let auth_modes =
  [
    "apiKey";
    "chatgpt";
    "chatgptAuthTokens";
    "headers";
    "agentIdentity";
    "personalAccessToken";
    "bedrockApiKey";
    "bedrockAccessKeys";
  ]

let auth_mode_to_api mode =
  if List.mem mode auth_modes then Some mode else None

(* ---------- error_code.rs ---------- *)

let invalid_request_error_code = -32600
let method_not_found_error_code = -32601
let invalid_params_error_code = -32602
let internal_error_code = -32603
let overloaded_error_code = -32001
let input_too_large_error_code = "input_too_large"

let jsonrpc_error code message data =
  J.Object
    [
      ("code", J.int code);
      ("message", J.String message);
      ("data", Option.value data ~default:J.Null);
    ]

let invalid_request message =
  jsonrpc_error invalid_request_error_code message None

let method_not_found message =
  jsonrpc_error method_not_found_error_code message None

let invalid_params message =
  jsonrpc_error invalid_params_error_code message None

let internal_error message = jsonrpc_error internal_error_code message None

let server_draining_error () =
  jsonrpc_error invalid_request_error_code
    "Server is draining; retry after reconnecting"
    (Some (J.Object [ ("reason", J.String "serverShuttingDown") ]))

(* ---------- server_request_error.rs ---------- *)

let turn_transition_pending_request_error_reason = "turnTransition"

let is_turn_transition_server_request_error error =
  match opt_field "data" error with
  | Some data ->
      J.string_field "reason" data
      = Some turn_transition_pending_request_error_reason
  | None -> false

(* ---------- models.rs ---------- *)
(* supported_models: drop hidden presets unless include_hidden;
   model_from_preset field-for-field, hidden = not show_in_picker,
   supports_personality always false (deprecated), upgrade id is
   duplicated into upgrade + upgradeInfo.model, retirement_at is the
   unix timestamp.  Presets arrive as JSON in the domain field names. *)

let reasoning_efforts_from_preset efforts =
  List.map
    (fun preset ->
      J.Object
        [
          ("reasoningEffort", field_or_null "effort" preset);
          ("description", field_or_null "description" preset);
        ])
    efforts

let model_from_preset preset =
  let upgrade = opt_field "upgrade" preset in
  let upgrade_info =
    Option.map
      (fun u ->
        J.Object
          [
            ("model", field_or_null "id" u);
            ("upgradeCopy", field_or_null "upgradeCopy" u);
            ("modelLink", field_or_null "modelLink" u);
            ("migrationMarkdown", field_or_null "migrationMarkdown" u);
            ("retirementAt", field_or_null "retirementAt" u);
          ])
      upgrade
  in
  let service_tiers =
    match J.find "serviceTiers" preset with
    | Some (J.Array tiers) ->
        J.Array
          (List.map
             (fun tier ->
               J.Object
                 [
                   ("id", field_or_null "id" tier);
                   ("name", field_or_null "name" tier);
                   ("description", field_or_null "description" tier);
                 ])
             tiers)
    | _ -> J.Array []
  in
  let efforts =
    match J.find "supportedReasoningEfforts" preset with
    | Some (J.Array e) -> e
    | _ -> []
  in
  J.Object
    [
      ("id", field_or_null "id" preset);
      ("model", field_or_null "model" preset);
      ( "upgrade",
        match upgrade with
        | Some u -> field_or_null "id" u
        | None -> J.Null );
      ("upgradeInfo", Option.value upgrade_info ~default:J.Null);
      ("availabilityNux", field_or_null "availabilityNux" preset);
      ("displayName", field_or_null "displayName" preset);
      ("description", field_or_null "description" preset);
      ("modelSpecialty", field_or_null "modelSpecialty" preset);
      ( "hidden",
        J.Bool (J.bool_field "showInPicker" preset <> Some true) );
      ( "supportedReasoningEfforts",
        J.Array (reasoning_efforts_from_preset efforts) );
      ("defaultReasoningEffort", field_or_null "defaultReasoningEffort" preset);
      ("inputModalities", field_or_null "inputModalities" preset);
      ("supportsPersonality", J.Bool false);
      ("multiAgentVersion", field_or_null "multiAgentVersion" preset);
      ("additionalSpeedTiers", field_or_null "additionalSpeedTiers" preset);
      ("serviceTiers", service_tiers);
      ("defaultServiceTier", field_or_null "defaultServiceTier" preset);
      ("availableAccessPrograms", field_or_null "availableAccessPrograms" preset);
      ("isDefault", field_or_null "isDefault" preset);
    ]

let supported_models presets ~include_hidden =
  presets
  |> List.filter (fun preset ->
         include_hidden || J.bool_field "showInPicker" preset = Some true)
  |> List.map model_from_preset

(* ---------- filters.rs ---------- *)
(* Core session sources are represented by their wire-ish names:
   cli, vscode, exec, mcp (app-server), subAgent:<variant>,
   custom:<name>, unknown.  INTERACTIVE_SESSION_SOURCES =
   [Cli; VSCode; Custom "atlas"; Custom "chatgpt"]. *)

let interactive_session_sources =
  [ "cli"; "vscode"; "custom:atlas"; "custom:chatgpt" ]

let source_kind_requires_post_filter = function
  | "exec" | "appServer" | "subAgent" | "subAgentReview"
  | "subAgentCompact" | "subAgentThreadSpawn" | "subAgentOther"
  | "unknown" ->
      true
  | _ -> false

(* Returns (allowed core sources, post-filter kinds option). *)
let compute_source_filters = function
  | None | Some [] -> (interactive_session_sources, None)
  | Some kinds ->
      if List.exists source_kind_requires_post_filter kinds then
        ([], Some kinds)
      else
        let interactive =
          List.filter_map
            (function
              | "cli" -> Some "cli" | "vsCode" -> Some "vscode" | _ -> None)
            kinds
        in
        (interactive, Some kinds)

let source_kind_matches source filter =
  List.exists
    (fun kind ->
      match kind with
      | "cli" -> source = "cli"
      | "vsCode" -> source = "vscode"
      | "exec" -> source = "exec"
      | "appServer" -> source = "mcp"
      | "subAgent" -> starts_with "subAgent:" source || source = "subAgent"
      | "subAgentReview" -> source = "subAgent:review"
      | "subAgentCompact" -> source = "subAgent:compact"
      | "subAgentThreadSpawn" -> source = "subAgent:threadSpawn"
      | "subAgentOther" -> starts_with "subAgent:other" source
      | "unknown" -> source = "unknown"
      | _ -> false)
    filter

(* ---------- app_info.rs ---------- *)
(* Field-for-field domain -> wire conversion; connector metadata gets
   a synthesized install URL and empty plugin_display_names so app/read
   cannot expose runtime tool state.  connector_install_url /
   connector_name_slug from codex-connectors metadata, verbatim. *)

let connector_name_slug name =
  let buf = Buffer.create (String.length name) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
      then Buffer.add_char buf (Char.lowercase_ascii c)
      else Buffer.add_char buf '-')
    name;
  let slug = Buffer.contents buf in
  let trim_dashes s =
    let n = String.length s in
    let i = ref 0 and j = ref (n - 1) in
    while !i < n && s.[!i] = '-' do
      incr i
    done;
    while !j >= !i && s.[!j] = '-' do
      decr j
    done;
    if !j < !i then "" else String.sub s !i (!j - !i + 1)
  in
  match trim_dashes slug with "" -> "app" | slug -> slug

let trim_suffix suffix s =
  if
    String.length s >= String.length suffix
    && String.sub s (String.length s - String.length suffix)
         (String.length suffix)
       = suffix
  then String.sub s 0 (String.length s - String.length suffix)
  else s

let connector_install_url ~base_url name connector_id =
  let origin =
    base_url |> trim_suffix "/" |> trim_suffix "/backend-api"
  in
  Printf.sprintf "%s/apps/%s/%s" origin (connector_name_slug name)
    connector_id

let copy_fields keys json =
  J.Object (List.map (fun k -> (k, field_or_null k json)) keys)

let app_branding_to_api =
  copy_fields
    [
      "category";
      "developer";
      "website";
      "privacyPolicy";
      "termsOfService";
      "isDiscoverableApp";
    ]

let app_review_to_api = copy_fields [ "status" ]
let app_screenshot_to_api = copy_fields [ "url"; "fileId"; "userPrompt" ]

let app_metadata_to_api metadata =
  let map_opt key f =
    match opt_field key metadata with
    | Some v -> f v
    | None -> J.Null
  in
  J.Object
    [
      ("review", map_opt "review" app_review_to_api);
      ("categories", field_or_null "categories" metadata);
      ("subCategories", field_or_null "subCategories" metadata);
      ("seoDescription", field_or_null "seoDescription" metadata);
      ( "screenshots",
        map_opt "screenshots" (function
          | J.Array shots -> J.Array (List.map app_screenshot_to_api shots)
          | other -> other) );
      ("developer", field_or_null "developer" metadata);
      ("version", field_or_null "version" metadata);
      ("versionId", field_or_null "versionId" metadata);
      ("versionNotes", field_or_null "versionNotes" metadata);
      ("firstPartyRequiresInstall", field_or_null "firstPartyRequiresInstall" metadata);
      ( "showInComposerWhenUnlinked",
        field_or_null "showInComposerWhenUnlinked" metadata );
    ]

let app_info_to_api app =
  let map_opt key f =
    match opt_field key app with Some v -> f v | None -> J.Null
  in
  J.Object
    [
      ("id", field_or_null "id" app);
      ("name", field_or_null "name" app);
      ("description", field_or_null "description" app);
      ("logoUrl", field_or_null "logoUrl" app);
      ("logoUrlDark", field_or_null "logoUrlDark" app);
      ("iconAssets", field_or_null "iconAssets" app);
      ("iconDarkAssets", field_or_null "iconDarkAssets" app);
      ("distributionChannel", field_or_null "distributionChannel" app);
      ("branding", map_opt "branding" app_branding_to_api);
      ("appMetadata", map_opt "appMetadata" app_metadata_to_api);
      ("labels", field_or_null "labels" app);
      ("installUrl", field_or_null "installUrl" app);
      ("isAccessible", field_or_null "isAccessible" app);
      ("isEnabled", field_or_null "isEnabled" app);
      ("pluginDisplayNames", field_or_null "pluginDisplayNames" app);
    ]

let connector_metadata_to_api ~base_url metadata =
  let name = Option.value (J.string_field "name" metadata) ~default:"" in
  let id = Option.value (J.string_field "id" metadata) ~default:"" in
  let tool_summaries =
    match opt_field "toolSummaries" metadata with
    | Some (J.Array tools) ->
        J.Array
          (List.map
             (copy_fields
                [
                  "name";
                  "title";
                  "description";
                  "isEnabled";
                  "disabledReason";
                  "isReadOnly";
                ])
             tools)
    | Some other -> other
    | None -> J.Null
  in
  J.Object
    [
      ("id", field_or_null "id" metadata);
      ("name", field_or_null "name" metadata);
      ("description", field_or_null "description" metadata);
      ("iconUrl", field_or_null "iconUrl" metadata);
      ("iconUrlDark", field_or_null "iconUrlDark" metadata);
      ("distributionChannel", field_or_null "distributionChannel" metadata);
      ( "installUrl",
        J.String (connector_install_url ~base_url name id) );
      ("pluginDisplayNames", J.Array []);
      ("toolSummaries", tool_summaries);
    ]

(* ---------- dynamic_tools.rs ---------- *)
(* on_call_response decision table + decode_response validation.
   Remote (http/https) image URLs and non-data: audio URLs are
   rejected with a fallback text item; a structured-but-undecodable
   response becomes an Error result, an unstructured one the same
   fallback.  Turn-transition errors submit nothing at all. *)

let remote_image_url_error =
  "remote image URLs are not supported; use an inline data URL instead"

let invalid_audio_url_error = "audio URLs must use an inline data URL"

let is_remote_image_url url =
  match String.index_opt url ':' with
  | Some i ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 i)
      in
      scheme = "http" || scheme = "https"
  | None -> false

let fallback_response message =
  J.Object
    [
      ( "contentItems",
        J.Array
          [
            J.Object
              [ ("type", J.String "inputText"); ("text", J.String message) ];
          ] );
      ("success", J.Bool false);
    ]

type dynamic_tool_outcome =
  | Submit of J.t
  | Submit_nothing (* turn transition: return without submitting *)

let decode_dynamic_tool_response value =
  let structured =
    J.find "structuredContent" value <> None
    || J.find "errorMessage" value <> None
  in
  match J.find "contentItems" value with
  | Some (J.Array items) ->
      let has_remote_image =
        List.exists
          (fun item ->
            J.string_field "type" item = Some "inputImage"
            &&
            match J.string_field "imageUrl" item with
            | Some url -> is_remote_image_url url
            | None -> false)
          items
      in
      let has_invalid_audio =
        List.exists
          (fun item ->
            J.string_field "type" item = Some "inputAudio"
            &&
            match J.string_field "audioUrl" item with
            | Some url ->
                not
                  (String.length url >= 5
                  && String.lowercase_ascii (String.sub url 0 5) = "data:")
            | None -> false)
          items
      in
      if has_remote_image then fallback_response remote_image_url_error
      else if has_invalid_audio then fallback_response invalid_audio_url_error
      else value
  | _ ->
      if structured && J.find "errorMessage" value = None then
        J.Object
          [ ("errorMessage", J.String "dynamic tool response was invalid") ]
      else if structured then value
      else fallback_response "dynamic tool response was invalid"

let dynamic_tool_on_call_response = function
  | `Ok value -> Submit (decode_dynamic_tool_response value)
  | `Client_error error when is_turn_transition_server_request_error error ->
      Submit_nothing
  | `Client_error _ | `Channel_closed ->
      Submit (fallback_response "dynamic tool request failed")

(* ---------- connection_cleanup.rs ---------- *)
(* JoinSet bookkeeping: reap_next pends forever when empty (modelled
   as [None] = would pend), drain joins all, abort cancels all;
   cancelled joins are silent, other failures warn verbatim. *)

type cleanup_task_state = Pending | Done | Cancelled | Failed of string

type connection_cleanup = { mutable tasks : cleanup_task_state list }

let connection_cleanup_new () = { tasks = [] }

let connection_cleanup_spawn cleanup =
  cleanup.tasks <- cleanup.tasks @ [ Pending ];
  List.length cleanup.tasks - 1

let connection_cleanup_complete cleanup index state =
  cleanup.tasks <-
    List.mapi (fun i s -> if i = index then state else s) cleanup.tasks

let cleanup_log_line = function
  | Failed err -> Some (Printf.sprintf "connection cleanup task failed: %s" err)
  | Done | Cancelled | Pending -> None

let connection_cleanup_reap_next cleanup =
  match cleanup.tasks with
  | [] -> None (* pending().await *)
  | first :: rest ->
      cleanup.tasks <- rest;
      Some (cleanup_log_line first)

let connection_cleanup_drain cleanup =
  let logs = List.filter_map cleanup_log_line cleanup.tasks in
  cleanup.tasks <- [];
  logs

let connection_cleanup_abort cleanup =
  cleanup.tasks <-
    List.map
      (function Pending -> Cancelled | other -> other)
      cleanup.tasks

(* ---------- connection_rpc_gate.rs ---------- *)
(* accepting flag + TaskTracker: run drops the future unpolled when
   closed/not accepting; close returns while started runs continue;
   shutdown = close + wait for inflight 0; auth owner change closes. *)

type connection_rpc_gate = {
  mutable accepting : bool;
  mutable tracker_closed : bool;
  mutable inflight : int;
  mutable auth_current : bool option;
}

let connection_rpc_gate_new () =
  { accepting = true; tracker_closed = false; inflight = 0; auth_current = None }

let connection_rpc_gate_is_closed gate =
  gate.tracker_closed || gate.auth_current = Some false

(* [Some token] = handler may start (token counted before body runs). *)
let connection_rpc_gate_try_run gate =
  if (not gate.accepting) || connection_rpc_gate_is_closed gate then None
  else begin
    gate.inflight <- gate.inflight + 1;
    Some gate.inflight
  end

let connection_rpc_gate_finish gate =
  gate.inflight <- max 0 (gate.inflight - 1)

let connection_rpc_gate_close gate =
  gate.accepting <- false;
  gate.tracker_closed <- true

let connection_rpc_gate_shutdown_complete gate =
  connection_rpc_gate_close gate;
  gate.inflight = 0

(* ---------- turn_admission.rs ---------- *)
(* closed/paused/active state machine.  pause errors when already
   closed or paused, waits (10s) for active=0; admit prefers the
   draining error over the paused error; dropping the pause reopens
   and wakes waiters only when not closed; permit drop decrements. *)

let turn_admission_pause_timeout_secs = 10

type turn_admission = {
  mutable closed : bool;
  mutable paused : bool;
  mutable active : int;
  mutable resumed_notifications : int;
}

let turn_admission_new () =
  { closed = false; paused = false; active = 0; resumed_notifications = 0 }

let turn_admission_pause admission =
  if admission.closed || admission.paused then
    Error (invalid_request "Runtime changes are already paused")
  else begin
    admission.paused <- true;
    if admission.active = 0 then Ok ()
    else
      (* timeout / channel-closed arms, selected by the caller clock *)
      Error
        (invalid_request "Work is still starting; retry the workspace switch")
  end

let turn_admission_pause_unavailable () =
  invalid_request "Turn admission is unavailable"

let turn_admission_begin_drain admission = admission.closed <- true

let turn_admission_admit admission =
  if admission.closed then Error (server_draining_error ())
  else if admission.paused then
    Error
      (invalid_request
         "Workspace change in progress; retry when it completes")
  else begin
    admission.active <- admission.active + 1;
    Ok ()
  end

let turn_admission_drop_pause admission =
  admission.paused <- false;
  if not admission.closed then
    admission.resumed_notifications <- admission.resumed_notifications + 1

let turn_admission_drop_permit admission =
  admission.active <- admission.active - 1

(* admit_turn_start: errors collapse to None. *)
let turn_admission_admit_turn_start admission =
  match turn_admission_admit admission with Ok () -> Some () | Error _ -> None

(* ---------- model_catalog.rs ---------- *)
(* needs_reload flag, provider-scoped invalidation, reload decision:
   manager is rebuilt iff provider id / provider config / catalog /
   RuntimeAgentInstances / runtime auth mode changed; needs_reload
   afterwards = used_defaults (fallback must not pin the provider);
   catalog order is used only for the OpenAI provider with backend
   routes or a catalog URL and all-Provider origins. *)

let openai_provider_id = "openai"

type model_catalog_state = {
  mutable needs_reload : bool;
  mutable provider_id : string;
}

let model_catalog_new provider_id = { needs_reload = false; provider_id }

let model_catalog_invalidate state = state.needs_reload <- true

let model_catalog_invalidate_if_current_provider state provider_id =
  if state.provider_id = provider_id then state.needs_reload <- true

(* current_for_provider fast path: no reload needed and provider match. *)
let model_catalog_current_for_provider_fast state provider_id =
  (not state.needs_reload) && state.provider_id = provider_id

let model_catalog_manager_rebuild_needed ~old ~new_ =
  let get key json = field_or_null key json in
  get "modelProviderId" old <> get "modelProviderId" new_
  || get "modelProvider" old <> get "modelProvider" new_
  || get "modelCatalog" old <> get "modelCatalog" new_
  || get "runtimeAgentInstances" old <> get "runtimeAgentInstances" new_
  || get "runtimeAuthMode" old <> get "runtimeAuthMode" new_

let model_catalog_after_reload state ~provider_id ~used_defaults =
  state.provider_id <- provider_id;
  state.needs_reload <- used_defaults

let model_catalog_use_catalog_order ~provider_id ~supports_backend_routes
    ~has_catalog_url ~origins =
  provider_id = openai_provider_id
  && (supports_backend_routes || has_catalog_url)
  && List.for_all (fun origin -> origin = "provider") origins

(* list_models: originator catalogs refresh only on Online strategy. *)
let model_catalog_refresh_originators = function
  | "online" -> true
  | _ -> false

(* Sort presets by catalog position of their model slug (stable). *)
let model_catalog_sort_by_positions positions presets =
  let position preset =
    match J.string_field "model" preset with
    | Some slug -> (
        match List.assoc_opt slug positions with
        | Some i -> i
        | None -> max_int)
    | None -> max_int
  in
  List.stable_sort
    (fun a b -> compare (position a) (position b))
    presets

(* ---------- skills_watcher.rs ---------- *)
(* 10s throttle (50ms in tests); events entirely under the system
   skills root are ignored (empty path list also counts as all-under);
   register_thread_config only for exactly one local known
   environment; watcher init failure falls back to a noop watcher. *)

let skills_watcher_throttle_secs = 10
let skills_watcher_throttle_test_ms = 50

let skills_watcher_event_ignored ~system_skills_root paths =
  List.for_all (fun path -> starts_with system_skills_root path) paths

type skills_watcher_registration_decision =
  | Register_roots
  | Default_registration of string

let skills_watcher_register_thread_config ~environment_count
    ~environment_known ~environment_remote =
  if environment_count <> 1 then
    Default_registration "not exactly one environment"
  else if not environment_known then
    Default_registration "unknown environment"
  else if environment_remote then Default_registration "remote environment"
  else Register_roots

let skills_watcher_init_fallback = function
  | Ok () -> `Real
  | Error _ -> `Noop (* warn: failed to initialize skills file watcher *)

(* ---------- transport.rs (app-server) ---------- *)
(* DeliveryPolicy / ConnectionRouting / route_outgoing_envelope
   selection semantics: broadcasts need published+opened policy,
   targeted messages pass pre-publication with stable defaults
   (experimental_api=false), experimental notifications and opted-out
   methods are filtered, reserved queue slots for progress/search
   notifications, slow-connection disconnect policy. *)

let mcp_input_slots = 2

type delivery_policy = {
  experimental_api : bool;
  opted_out : string list;
  mutable broadcasts_open : bool;
}

let delivery_policy_new ~experimental_api ~opted_out =
  { experimental_api; opted_out; broadcasts_open = false }

type connection_routing = { mutable policy : delivery_policy option }

let connection_routing_new () = { policy = None }

(* publish succeeds once; the returned capability opens broadcasts. *)
let connection_routing_publish routing policy =
  match routing.policy with
  | Some _ -> None
  | None ->
      routing.policy <- Some policy;
      Some (fun () -> policy.broadcasts_open <- true)

type outbound_audience = Targeted | Broadcast

(* [notification] = (method, experimental_reason option) for
   AppServerNotification messages, [None] otherwise.
   Returns Some experimental_api when selected. *)
let outbound_select routing ~audience ~notification =
  let policy = routing.policy in
  let broadcast_blocked =
    audience = Broadcast
    && not
         (match policy with
          | Some p -> p.broadcasts_open
          | None -> false)
  in
  if broadcast_blocked then None
  else
    let experimental_api =
      match policy with Some p -> p.experimental_api | None -> false
    in
    match notification with
    | Some (method_, experimental_reason) ->
        if (not experimental_api) && experimental_reason <> None then None
        else if
          match policy with
          | Some p -> p.opted_out <> [] && List.mem method_ p.opted_out
          | None -> false
        then None
        else Some experimental_api
    | None -> Some experimental_api

(* Reserved slots: thread/search/partial 1, mcp tool progress 2. *)
let outbound_reserved_slots = function
  | Some "thread/search/partial" -> Some 1
  | Some "item/mcpToolCall/progress" -> Some mcp_input_slots
  | _ -> None

type outbound_send_decision =
  | Drop_reserved_full (* capacity <= slots: silently drop *)
  | Try_send_disconnect_on_full
  | Try_send_reserved
  | Await_send

let outbound_send_decision ~reserved_slots ~capacity ~disconnect_on_full =
  match reserved_slots with
  | Some slots ->
      if capacity <= slots then Drop_reserved_full else Try_send_reserved
  | None ->
      if disconnect_on_full then Try_send_disconnect_on_full else Await_send

(* Non-experimental connections get experimental approval fields
   stripped from command-execution approval requests. *)
let outbound_strip_experimental_approval ~experimental_api ~is_command_approval
    =
  (not experimental_api) && is_command_approval

(* ---------- main.rs ---------- *)
(* CLI defaults + debug env hooks + remote-control startup mode
   resolution + forced-exit process exit. *)

let managed_config_path_env_var = "CODEX_APP_SERVER_MANAGED_CONFIG_PATH"
let disable_managed_config_env_var = "CODEX_APP_SERVER_DISABLE_MANAGED_CONFIG"
let main_default_listen_url = "stdio://"
let main_default_session_source = "vscode"

let disable_managed_config_from_debug_env ~debug_assertions value =
  debug_assertions
  &&
  match value with
  | Some ("1" | "true" | "TRUE" | "yes" | "YES") -> true
  | _ -> false

let managed_config_path_from_debug_env ~debug_assertions value =
  if not debug_assertions then None
  else match value with Some "" | None -> None | Some path -> Some path

type remote_control_startup_mode =
  | Enabled_ephemeral
  | Disabled_ephemeral
  | Resolve_persisted

let remote_control_startup_mode ~remote_control ~remote_control_disabled =
  match (remote_control, remote_control_disabled) with
  | true, _ -> Enabled_ephemeral
  | false, true -> Disabled_ephemeral
  | false, false -> Resolve_persisted

(* AppServerExit::Forced -> process::exit(0) immediately. *)
let main_exit_action = function `Forced -> `Exit_process 0 | `Clean -> `Return

(* ---------- bin/exec_server.rs ---------- *)
(* Helper argv dispatch before the fixture server starts; listen URL
   is an ephemeral loopback websocket. *)

let codex_linux_sandbox_exe_env_var = "CODEX_TEST_LINUX_SANDBOX_EXE"
let exec_server_listen_url = "ws://127.0.0.1:0"

type exec_server_argv_action =
  | Arg0_exec_helper
  | Fs_helper
  | Run_fixture_server

let exec_server_argv_action ~argv1 ~arg0_helper_arg1 ~fs_helper_arg1 =
  match argv1 with
  | Some arg when arg = arg0_helper_arg1 -> Arg0_exec_helper
  | Some arg when arg = fs_helper_arg1 -> Fs_helper
  | _ -> Run_fixture_server

let transcribed_modules =
  [
    ("app-server/src/auth_mode.rs", 21);
    ("app-server/src/error_code.rs", 38);
    ("app-server/src/server_request_error.rs", 42);
    ("app-server/src/models.rs", 69);
    ("app-server/src/filters.rs", 158);
    ("app-server/src/app_info.rs", 175);
    ("app-server/src/dynamic_tools.rs", 108);
    ("app-server/src/connection_cleanup.rs", 49);
    ("app-server/src/connection_rpc_gate.rs", 249);
    ("app-server/src/turn_admission.rs", 136);
    ("app-server/src/model_catalog.rs", 196);
    ("app-server/src/skills_watcher.rs", 172);
    ("app-server/src/transport.rs", 268);
    ("app-server/src/main.rs", 187);
    ("app-server/src/bin/exec_server.rs", 42);
  ]
