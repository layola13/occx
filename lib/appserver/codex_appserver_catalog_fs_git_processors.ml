(* Semantic round 14 (T8 appserver): COVERAGE long tail, item by
   item.  Rounds 11-13 registered the live bodies, root driver and
   crate goldens as plans/registries; this round transcribes the
   remaining request-processor inner bodies that were only named in
   codex_inventory.ml (config/catalog/mcp/apps/fs/git/environment/
   search/enrichment/token-usage/daemon-continuation), turns the
   live本体 into an executable event fold on the appserver side,
   audits the actual occx bin/main app-server wiring against the
   upstream AppServerCommand arm (appserver side only; bin/main is
   not edited here), deepens crate goldens with measured per-crate
   test/snapshot counts and an executable insta header parser, and
   pins precision corners (pagination arithmetic, cursor wording,
   ordering).  Nothing here spawns a process or thread, opens a
   socket, dials a backend, or runs a login/dialogue flow (12h hard
   rule to 2026-12-24 07:36 CST); live execution behind every plan
   stays deferred past the hard rule.

   Upstream (openai/codex 52baeae):
   - Processor_bodies app-server/src/request_processors/
     {config_processor 1660, catalog_processor 845, mcp_processor
     957, apps_processor 497 + apps_processor/{installed,read},
     fs_processor 231, git_processor 36, environment_processor
     101, search 136, diagnostics 23, memory_status 59,
     realtime_history 38, thread_enrichment 105,
     token_usage_replay 221, daemon_continuation 145,
     thread_summary 101}.rs
   - Live_body        app-server/src/{lib,message_processor,
     outgoing_message}.rs + app-server-transport task topology,
     as an executable step fold (rounds 11-12 topology/registries
     are the input, not re-registered here)
   - Root_wiring      cli/src/main.rs AppServerCommand arm vs the
     occx bin/main.ml run_app_server actually present at 85de348e
     (read-only audit; integrator owns bin/main)
   - Crate_goldens    12 crates' test/snapshot surface measured at
     52baeae + the 6 insta snapshots in app-server/codex-mcp scope
   - Precision      constants/ordering/pagination corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_transport constants + websocket codec shape (ococ
   lib/websocket.ml) for the live fold's channel capacities;
   Codex_server.entry_options/default_entry_options field names for
   the root-wiring audit; rounds 11-13 registries
   (Codex_appserver_stdio_turn_mcp_feedback_effects/Codex_appserver_task_topology_root_driver/Codex_appserver_thread_lifecycle_daemon_machinery) referenced,
   not duplicated.  ococ has no app-server request processors,
   daemon continuation, token-usage replay or insta suite, so those
   bodies are new writes over the reused wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc

(* ================================================================= *)
(* Processor_bodies: request-processor inner bodies                   *)
(* ================================================================= *)

module Processor_bodies = struct
  (* ---- config_processor.rs ------------------------------------- *)

  let background_paginated_rollout_migration_feature =
    "background_paginated_rollout_migration"

  (* SUPPORTED_EXPERIMENTAL_FEATURE_ENABLEMENT, declaration order
     verbatim (19 keys; the migration key is the const above). *)
  let supported_experimental_feature_enablement =
    [ "api_key_cyber_access_programs"; "api_key_model_discovery";
      "auth_elicitation"; background_paginated_rollout_migration_feature;
      "codex_apps_mcp_2026_07_28"; "daybreak_program_propagation";
      "mcp_2026_07_28"; "mcp_connection_sharing";
      "mcp_lazy_stdio_startup"; "mcp_shared_repl_cwd"; "memories";
      "mentions_v2"; "realtime_frames_local"; "remote_control";
      "remote_plugin"; "chatgpt_account_switching"; "tool_suggest";
      "truncate_mcp_arguments"; "windows_sandbox_service" ]

  (* read(): load_latest_config first; on error, the layer
     read/decode error is reported before the full-config validation
     error (config_manager.read re-run purely for its error), then
     the original error surfaces.  On success the response's
     config.additional["features"] object is force-created (a
     non-object value is replaced by {}) and every supported key
     whose feature_for_key resolves is inserted with the resolved
     enabled bool, overwriting any layer value. *)
  type config_read_step =
    | Load_latest_config
    | Report_layer_error_first
    | Surface_load_error
    | Build_read_response
    | Inject_supported_features

  let config_read_plan ~load_ok =
    if load_ok then
      [ Load_latest_config; Build_read_response; Inject_supported_features ]
    else [ Load_latest_config; Report_layer_error_first; Surface_load_error ]

  let inject_features (additional : (string * J.t) list)
      (enabled : (string * bool) list) : (string * J.t) list =
    let existing =
      match List.assoc_opt "features" additional with
      | Some (J.Object fields) -> fields
      | _ -> []
    in
    let merged =
      List.fold_left
        (fun fields (key, on) ->
          if List.mem key supported_experimental_feature_enablement then
            (key, J.Bool on) :: List.remove_assoc key fields
          else fields)
        existing enabled
    in
    ("features", J.Object (List.rev merged))
    :: List.remove_assoc "features" additional

  (* config_requirements_read: supports_independent_speed_modes is
     unconditionally Some(true); requirements mapping receives
     auth_manager.allowed_login_methods() as an input, not read
     from config. *)
  let requirements_supports_independent_speed_modes = Some true

  (* batch_write: session_defaults_only iff edits non-empty and
     every key_path is one of the five session-default keys; then
     neither handle_config_mutation (plugin+skills cache clear) nor
     the reload_user_config pass runs, even if reloadUserConfig was
     set.  Otherwise mutation handling runs before the optional
     reload, and both run after batch_write_inner (which itself
     emits plugin-toggle events). *)
  let session_default_key_paths =
    [ "model"; "model_reasoning_effort"; "plan_mode_reasoning_effort";
      "service_tier"; "personality" ]

  let session_defaults_only key_paths =
    key_paths <> []
    && List.for_all (fun k -> List.mem k session_default_key_paths) key_paths

  type batch_write_step =
    | Batch_write_inner
    | Emit_plugin_toggle_events
    | Handle_config_mutation
    | Reload_user_config

  let batch_write_plan ~key_paths ~reload_user_config =
    let base = [ Batch_write_inner; Emit_plugin_toggle_events ] in
    if session_defaults_only key_paths then base
    else
      base @ [ Handle_config_mutation ]
      @ if reload_user_config then [ Reload_user_config ] else []

  (* value_write/batch_write_inner: plugin-toggle candidates are
     collected from (key_path, value) pairs BEFORE the config write
     (pending_changes), events emitted only after a successful
     write; emit skips plugin ids that fail PluginId::parse and
     tracks enabled/disabled with installed-plugin telemetry
     metadata.  handle_config_mutation_result: error propagates
     with no cache clear; success clears plugins then skills. *)
  let handle_config_mutation_order = [ "plugins_manager.clear_cache";
                                       "skills_service.clear_cache" ]

  (* model_provider_config_write invalidates the catalog only if
     the written provider is current; model_provider_default_set
     invalidates unconditionally but only on WriteStatus::Ok, and
     is Box::pin'd off the shared dispatcher stack.
     model_provider_capabilities_read builds the provider with
     auth_manager=None. *)
  type catalog_invalidation =
    | Invalidate_if_current_provider
    | Invalidate_all_on_write_ok
    | No_invalidation

  let provider_write_invalidation = function
    | "config/modelProvider/write" -> Invalidate_if_current_provider
    | "config/modelProvider/default/set" -> Invalidate_all_on_write_ok
    | _ -> No_invalidation

  (* set_experimental_feature_enablement: retain only keys that
     both canonicalise (canonical_feature_for_key) and are in the
     supported list; dropped keys are warn-logged joined ", " and
     silently absent from the response.  Empty after filtering
     returns early with no config load.  Order thereafter:
     snapshot saved-account policy iff chatgpt_account_switching
     present -> load_latest_config -> compute
     should_start_background_rollout_migration (requested true and
     currently disabled) BEFORE extending runtime enablement ->
     extend (error = internal "failed to update feature
     enablement", cause dropped) -> apply to the loaded config iff
     changed -> saved-account policy set to requested &&
     resolved-enabled -> push api-key-model-discovery and
     realtime-frames-local into thread_manager unconditionally ->
     start background migration iff should_start && now enabled ->
     scope All iff changed (with handle_config_mutation) else
     Unapplied -> reload_config(scope).  Response echoes the
     filtered enablement map, not resolved values. *)
  let filter_enablement ~canonical (enablement : (string * bool) list) :
      (string * bool) list * string list =
    let kept, dropped =
      List.partition
        (fun (key, _) ->
          canonical key
          && List.mem key supported_experimental_feature_enablement)
        enablement
    in
    (kept, List.map fst dropped)

  let enablement_invalid_keys_warning dropped =
    "ignoring invalid experimental feature enablement keys: "
    ^ String.concat ", " dropped

  type enablement_step =
    | Filter_keys
    | Early_return_empty
    | Snapshot_saved_account_policy
    | Load_latest_config_e
    | Compute_migration_start
    | Extend_runtime_enablement
    | Apply_if_changed
    | Set_saved_account_policy
    | Push_thread_manager_flags
    | Start_background_migration
    | Handle_mutation_if_changed
    | Reload_with_scope

  let enablement_plan ~kept_empty ~has_account_switching ~changed
      ~should_start_migration =
    [ Filter_keys ]
    @ (if kept_empty then [ Early_return_empty ]
       else
         (if has_account_switching then [ Snapshot_saved_account_policy ]
          else [])
         @ [ Load_latest_config_e; Compute_migration_start;
             Extend_runtime_enablement; Apply_if_changed ]
         @ (if has_account_switching then [ Set_saved_account_policy ]
            else [])
         @ [ Push_thread_manager_flags ]
         @ (if should_start_migration then [ Start_background_migration ]
            else [])
         @ (if changed then [ Handle_mutation_if_changed ] else [])
         @ [ Reload_with_scope ])

  (* reload_config state machine (user_config_reload shared state):
     entering with completed=false forces scope All regardless of
     the requested scope; All increments generation; completed is
     cleared before reload_thread_configs and set true only after
     refresh_guardian_policy, so a concurrent reload observes
     completed=false and upgrades itself.  reload_thread_configs
     Unapplied fast path: if no Current-registered thread's
     user_config_generation differs from generation, return
     Unapplied untouched.  Otherwise revoke MCP EMA startups, load
     config layers; on load error warn, disable_mcp_enterprise_auth
     on every loaded thread, return All.  Per thread up to 4
     attempts; a thread already at generation with no EMA auth is
     skipped.  refresh_guardian_policy: semaphore permit or return
     silently; Unapplied with no pending flag returns; pending set
     before refresh, cleared only on Ok, error warn-logged by kind
     and pending stays set (next Unapplied retries). *)
  type reload_scope = Reload_all | Reload_unapplied

  type reload_state = {
    mutable generation : int;
    mutable completed : bool;
    mutable guardian_refresh_pending : bool;
  }

  let reload_begin state requested =
    let scope = if state.completed then requested else Reload_all in
    if scope = Reload_all then state.generation <- state.generation + 1;
    state.completed <- false;
    (state.generation, scope)

  let reload_finish state = state.completed <- true

  let guardian_refresh_decision state scope ~permit =
    if not permit then `Skip_no_permit
    else if scope = Reload_unapplied && not state.guardian_refresh_pending
    then `Skip_not_pending
    else begin
      state.guardian_refresh_pending <- true;
      `Refresh
    end

  let guardian_refresh_outcome state = function
    | Ok () -> state.guardian_refresh_pending <- false
    | Error _kind -> () (* pending stays; warn "failed to refresh Guardian policy" *)

  let reload_thread_attempts = 4

  let config_write_error_shape =
    "config_write_error: invalid_request(message) with data carrying \
     the ConfigWriteErrorCode; map_error is the identity on \
     JSONRPCErrorError, internal_error(err.to_string()) otherwise; \
     load_latest_config failure is internal \"failed to resolve \
     feature override precedence: {err}\""

  (* requirements mapping surface (map_*_to_api): computer-use,
     browser-use (+origin policy, allow/deny, access-approval
     lifetime), hooks (matcher groups/handlers/failure policy),
     sandbox-mode (Option: unmapped modes -> None), residency,
     network (domain + unix-socket permissions).  Pure enum/struct
     translation; descriptor shapes already in
     codex_responses_table. *)
  let requirements_mappers =
    [ "map_computer_use_requirements_to_api";
      "map_browser_use_requirements_to_api";
      "map_browser_use_origin_policy_to_api";
      "map_allow_deny_requirement_to_api";
      "map_browser_use_access_approval_lifetime_to_api";
      "map_hooks_requirements_to_api"; "map_hook_matcher_groups_to_api";
      "map_hook_matcher_group_to_api"; "map_hook_handler_to_api";
      "map_hook_failure_policy_to_api";
      "map_sandbox_mode_requirement_to_api";
      "map_residency_requirement_to_api";
      "map_network_requirements_to_api";
      "map_network_domain_permission_to_api";
      "map_network_unix_socket_permission_to_api" ]

  (* ---- catalog_processor.rs ------------------------------------ *)

  let skills_list_cwd_concurrency = 5

  (* Shared pagination shape across catalog/apps/mcp status: cursor
     is a decimal start offset; unparseable -> invalid_request
     "invalid cursor: {cursor}"; start > total -> invalid_request
     "cursor {start} exceeds total {noun} {total}"; start = total
     is a legal empty page.  Nouns verbatim per method. *)
  type page_error = Invalid_cursor of string | Cursor_exceeds of int * int

  let paginate ~noun ~total ~limit cursor : (int * int, R.error) result =
    let start =
      match cursor with
      | None -> Ok 0
      | Some text -> (
          match int_of_string_opt text with
          | Some n when n >= 0 -> Ok n
          | _ -> Error (R.invalid_request ("invalid cursor: " ^ text)))
    in
    match start with
    | Error _ as e -> e
    | Ok start ->
        if start > total then
          Error
            (R.invalid_request
               (Printf.sprintf "cursor %d exceeds total %s %d" start noun
                  total))
        else Ok (start, min total (start + limit))

  let pagination_nouns =
    [ ("model/list", "models");
      ("experimentalFeature/list", "feature flags");
      ("permissionProfile/list", "permission profiles");
      ("app/list", "apps"); ("mcpServerStatus/list", "MCP servers") ]

  (* list_models / experimental_feature_list / permission_profile:
     thread-scoped variants parse threadId first ("invalid thread
     id: {err}"), then require the thread loaded ("thread not
     found: {thread_id}"), then reload config ("failed to reload
     config: {err}" internal); permission profiles add "failed to
     resolve permission profiles: {err}".  skills/list fans out
     over cwds with concurrency 5, per-cwd config resolution;
     hooks/list rejects threadId+cwds together with invalid_request
     "specify either threadId or cwds" before thread parsing, hook
     discovery runs as a spawned task ("hook discovery task
     failed: {err}" internal).  skills/config/write requires
     exactly one of path/name ("skills/config/write requires
     exactly one of path or name"), write failure internal "failed
     to update skill settings: {err}". *)
  let hooks_list_guard ~has_thread_id ~has_cwds =
    if has_thread_id && has_cwds then
      Error (R.invalid_request "specify either threadId or cwds")
    else Ok ()

  let skills_config_write_guard ~has_path ~has_name =
    if has_path = has_name then
      Error
        (R.invalid_request
           "skills/config/write requires exactly one of path or name")
    else Ok ()

  (* ---- mcp_processor.rs ---------------------------------------- *)

  let mcp_thread_id_meta_key = "threadId"

  (* oauth login validation order: resolve server config (unknown
     -> invalid_request of the resolver wording) -> enterprise
     gates ("enterprise MCP authentication requires `[features].
     use_xaa = true`", "enterprise MCP authentication requires a
     signed-in Codex user and workspace", "enterprise MCP login
     requires a connected thread") -> disabled ("MCP server
     '{name}' is disabled.") -> transport support ("MCP server
     '{name}' {reason}") -> runtime resolve (internal "failed to
     resolve MCP server runtime: {err}") -> login (internal
     "failed to login to MCP server '{name}': {err}"); enterprise
     sign-in failure collapses to anyhow "Enterprise sign-in
     failed."; callback resolve internal "failed to resolve MCP
     OAuth callback: {err}".  refresh: internal "failed to refresh
     MCP servers: {err}". *)
  let mcp_oauth_login_errors =
    [ "enterprise MCP authentication requires `[features].use_xaa = true`";
      "enterprise MCP authentication requires a signed-in Codex user \
       and workspace";
      "enterprise MCP login requires a connected thread";
      "MCP server '{name}' is disabled.";
      "failed to resolve MCP server runtime: {err}";
      "failed to resolve MCP OAuth callback: {err}";
      "failed to login to MCP server '{name}': {err}";
      "Enterprise sign-in failed.";
      "failed to refresh MCP servers: {err}" ]

  (* resource read guards, in order: environmentId requires
     serverName and threadId; originCallId requires threadId;
     originCallId requires the unscoped codex_apps registration;
     target requires unscoped codex_apps, a connectorId, and a
     nonblank linkId or null; reserved resource read metadata key:
     {key}; response decode failure "failed to deserialize MCP
     resource read response: {error}".  Tool call meta injects
     threadId under MCP_THREAD_ID_META_KEY via
     with_mcp_tool_call_thread_id_meta.  mcp_operation_error:
     JSONRPCErrorError passthrough, else internal "{error:#}"
     (alternate anyhow chain).  Status list read failure internal
     "failed to read MCP server status: {error:#}". *)
  let mcp_resource_read_guards =
    [ "environmentId requires serverName and threadId";
      "originCallId requires threadId";
      "originCallId requires the unscoped codex_apps registration";
      "target requires unscoped codex_apps, a connectorId, and a \
       nonblank linkId or null";
      "reserved resource read metadata key: {key}";
      "failed to deserialize MCP resource read response: {error}" ]

  (* ---- apps_processor.rs --------------------------------------- *)

  let app_list_load_timeout_sec = 90
  let apps_installed_duration_metric = "codex.apps.installed.duration_ms"

  (* app/list: cursor pagination over merged loaded apps
     (merge_loaded_apps dedupes by connector id, installed wins);
     load bounded by 90s ("timed out waiting for app lists after
     {timeout_seconds} seconds"); failures internal "failed to
     list apps: {err}" / "failed to load accessible apps: {err}" /
     "failed to load app lists" / readiness-retry "failed to
     refresh app list after codex-apps readiness retry: {err:?}";
     uninitialised runtime auth internal "runtime authentication
     is not initialized".  app/list/updated notification sent only
     when should_send_app_list_updated_notification (content
     changed since last sent), never on the initial load that
     answered a request. *)
  let app_list_errors =
    [ "timed out waiting for app lists after {timeout_seconds} seconds";
      "failed to list apps: {err}"; "failed to load accessible apps: {err}";
      "failed to load app lists";
      "failed to refresh app list after codex-apps readiness retry: \
       {err:?}";
      "runtime authentication is not initialized" ]

  (* ---- fs / git / environment / diagnostics -------------------- *)

  (* fs_processor: writeFile base64 decode failure invalid_request
     "fs/writeFile requires valid base64 dataBase64: {err}";
     unconfigured local fs internal "local filesystem is not
     configured"; unique_directory allocates collision-free names
     under the target dir (suffix counter, never overwrites). *)
  let fs_errors =
    [ "fs/writeFile requires valid base64 dataBase64: {err}";
      "local filesystem is not configured" ]

  (* git_processor (36 lines, whole): gitDiffToRemote delegates to
     codex git_diff_to_remote(cwd); None -> invalid_request
     "failed to compute git diff to remote for cwd: {cwd:?}"
     (Debug path quoting). *)
  let git_diff_error cwd =
    R.invalid_request
      (Printf.sprintf "failed to compute git diff to remote for cwd: %S" cwd)

  (* environment_processor: add builds RemoteEnvironmentOptions --
     auth bearer becomes Authorization: Bearer {token} header
     FIRST, websocket request id becomes X-Request-ID chained
     after; connect_timeout_ms -> Duration::from_millis; skills
     required defaults []; upsert error invalid_request(err).
     info: unknown id invalid_request "unknown environment id
     `{id}`" (backticks), force_info failure internal "failed to
     get info for environment `{id}`: {err}".  status never
     errors: unknown id -> {status: unknown, error: Some(same
     wording)}. *)
  let environment_add_headers ~auth_bearer_token ~websocket_request_id =
    (match auth_bearer_token with
     | Some token -> [ ("Authorization", "Bearer " ^ token) ]
     | None -> [])
    @ (match websocket_request_id with
       | Some id -> [ ("X-Request-ID", id) ]
       | None -> [])

  let environment_unknown_error id =
    Printf.sprintf "unknown environment id `%s`" id

  type environment_status = Ready | Pending | Disconnected of string
                          | Unknown_env of string

  let environment_status_response id = function
    | Some Ready -> ("ready", None)
    | Some Pending -> ("pending", None)
    | Some (Disconnected error) -> ("disconnected", Some error)
    | Some (Unknown_env _) | None ->
        ("unknown", Some (environment_unknown_error id))

  (* diagnostics (23 lines, whole): snapshot passthrough --
     process {id, residentMemoryBytes, physicalFootprintBytes},
     gauges [{name, value}] in snapshot order, no filtering. *)
  let diagnostics_fields =
    [ "process.id"; "process.residentMemoryBytes";
      "process.physicalFootprintBytes"; "gauges[].name"; "gauges[].value" ]

  (* ---- memory_status / realtime_history ------------------------ *)

  (* memory/status: minConsolidatedThreads default 20, range
     1..=4096 else invalid_params (not invalid_request) "min
     ConsolidatedThreads must be between 1 and 4096" -- validation
     precedes the sqlite check; missing db internal "sqlite state
     db unavailable for memory status"; open failure "failed to
     open v2 memory state: {error}"; count failure "failed to
     read memory progress: {error}"; v1-workspace probe failure
     "failed to check v1 memory workspace: {error}"; summary read
     failure is swallowed (None).  ready = no v1 workspace OR
     (count >= minimum AND summary present AND valid v2 summary);
     && binds tighter than ||, so fresh V2 profiles are ready at
     count 0. *)
  let memory_status_decision ~minimum ~has_v1_workspace ~count
      ~summary_valid : (bool, R.error) result =
    if minimum < 1 || minimum > 4096 then
      Error
        (R.invalid_params
           "minConsolidatedThreads must be between 1 and 4096")
    else
      Ok
        ((not has_v1_workspace)
        || (count >= minimum && summary_valid))

  (* thread/realtime/list: threadId parse invalid_request; store
     page_size = limit.unwrap_or(100) as usize (no clamp here);
     order defaults; store errors via paginated_history_list_error
     shared with thread/turns/list.  No runtime acquired. *)
  let realtime_list_page_size = function None -> 100 | Some n -> n

  (* ---- search.rs (fuzzy file search) --------------------------- *)

  (* One-shot search: a supplied cancellationToken cancels the
     previous pending search registered under the same token
     (flag store Relaxed) before replacing it; empty query returns
     [] without running the walker but still registers/cancels;
     on completion the token entry is removed only if it still
     points at this search's flag (ptr_eq), so a superseding
     search's entry survives.  Sessions: start rejects empty
     sessionId invalid_request "sessionId must not be empty",
     start failure internal "failed to start fuzzy file search
     session: {err}", re-start with same id replaces (old session
     dropped); update unknown id invalid_request "fuzzy file
     search session not found: {session_id}"; stop of unknown id
     is Ok (idempotent remove). *)
  type fuzzy_registry = {
    mutable pending : (string * bool ref) list;
    mutable sessions : string list;
  }

  let fuzzy_new () = { pending = []; sessions = [] }

  let fuzzy_register reg token =
    (match List.assoc_opt token reg.pending with
     | Some flag -> flag := true
     | None -> ());
    let flag = ref false in
    reg.pending <- (token, flag) :: List.remove_assoc token reg.pending;
    flag

  let fuzzy_finish reg token flag =
    match List.assoc_opt token reg.pending with
    | Some current when current == flag ->
        reg.pending <- List.remove_assoc token reg.pending
    | _ -> ()

  let fuzzy_session_start reg session_id =
    if session_id = "" then
      Error (R.invalid_request "sessionId must not be empty")
    else begin
      reg.sessions <-
        session_id :: List.filter (fun s -> s <> session_id) reg.sessions;
      Ok ()
    end

  let fuzzy_session_update reg session_id =
    if List.mem session_id reg.sessions then Ok ()
    else
      Error
        (R.invalid_request
           ("fuzzy file search session not found: " ^ session_id))

  let fuzzy_session_stop reg session_id =
    reg.sessions <- List.filter (fun s -> s <> session_id) reg.sessions;
    Ok ()

  (* ---- thread_enrichment.rs ------------------------------------ *)

  (* enrich_loaded_threads: watched statuses fetched for all ids
     first, then per-thread enrichment join_all.  Per thread:
     watched status overwrites; NotLoaded watched status returns
     immediately (no view settings, no can_accept_direct_input);
     unparseable id or unloaded thread returns silently after the
     status overwrite; view settings applied; non-ThreadSpawn
     source returns after settings (status/agent mapping only for
     spawned sub-agents); agent Running -> Idle-with-in-progress
     only if no watched status; PendingInit/Interrupted/Completed
     -> Idle only if no watched status; Errored -> SystemError
     unconditionally (overwrites watched); Shutdown/NotFound ->
     NotLoaded and return BEFORE can_accept_direct_input is set;
     otherwise can_accept_direct_input from multi_agent_version +
     session_source. *)
  type agent_status =
    | Agent_running | Agent_pending_init | Agent_interrupted
    | Agent_completed | Agent_errored | Agent_shutdown | Agent_not_found

  type enrich_outcome = {
    status : string;
    view_settings_applied : bool;
    can_accept_direct_input_set : bool;
  }

  let enrich_decision ~watched_status ~is_thread_spawn ~agent =
    match watched_status with
    | Some "notLoaded" ->
        { status = "notLoaded"; view_settings_applied = false;
          can_accept_direct_input_set = false }
    | _ ->
        if not is_thread_spawn then
          { status = Option.value watched_status ~default:"idle";
            view_settings_applied = true;
            can_accept_direct_input_set = false }
        else
          let status, set_input =
            match agent with
            | Agent_running ->
                ( (match watched_status with
                   | Some s -> s
                   | None -> "active"),
                  true )
            | Agent_pending_init | Agent_interrupted | Agent_completed ->
                (Option.value watched_status ~default:"idle", true)
            | Agent_errored -> ("systemError", true)
            | Agent_shutdown | Agent_not_found -> ("notLoaded", false)
          in
          { status; view_settings_applied = true;
            can_accept_direct_input_set = set_input }

  (* ---- token_usage_replay.rs ----------------------------------- *)

  (* Replay is connection-scoped (send_server_notification_to_
     connections [connection_id]), never send_event (would
     duplicate persisted usage).  Empty turn id or missing usage
     info -> send nothing.  Attribution: latest TokenCount index
     (rposition); builder replays items strictly before it; if
     rebuilt turns non-empty: active id if present in turns, else
     turn at active position, else None.  If turns empty: explicit
     active id only (suffix-generated ids rejected), else the
     compaction-checkpoint path -- slice from active turn start
     must begin with Compacted, then latest TurnContext in the
     remainder supplies turn_id.  Fallback (no TokenCount):
     latest Completed/Failed turn scanning reverse, else last
     turn, else "".  Upstream unit tests (4): loaded-history
     attribution, rebuilt-position fallback, suffix-generated
     rejection, latest-count-ignores-tail. *)
  let token_usage_fallback (turns : (string * string) list) : string =
    let rec rev_find = function
      | [] -> None
      | (id, status) :: rest ->
          if status = "completed" || status = "failed" then Some id
          else rev_find rest
    in
    match rev_find (List.rev turns) with
    | Some id -> id
    | None -> (
        match List.rev turns with (id, _) :: _ -> id | [] -> "")

  let token_usage_attribution ~active_id ~active_position
      (turn_ids : string list) : string option =
    match active_id with
    | Some id when List.mem id turn_ids -> Some id
    | _ -> (
        match active_position with
        | Some pos -> List.nth_opt turn_ids pos
        | None -> None)

  (* ---- daemon_continuation.rs ---------------------------------- *)

  (* continue_daemon_turn guard chain, every failure a silent
     return (warn only on history read / close / continuation
     errors): parse thread id -> thread loaded -> rollout path ->
     load history -> last TurnStarted exists and its turn_id =
     saved.turn_id -> no TurnComplete(saved) and no TurnAborted
     (turn_id None or = saved) at/after that start -> previous
     TurnContext with turn_id = saved exists -> exactly one
     environment selection, id = LOCAL, config FromThread, and
     saved.local_environment equals it -> permission_profile
     unchanged vs previous context.  Then: internal-context
     fragment (source "daemon_recovery", text verbatim below),
     TurnStartOptions {turn_trigger "daemon_recovery", saved
     output_schema/service_tier/cyber_access_program, root_turn_id
     from previous context}, append TurnAborted{Interrupted,
     saved client_turn_id} to rollout BEFORE continuing (close
     old turn in history first), continue_turn_if_idle: Started ->
     thread warning "Resuming interrupted work"; NotSubmitted ->
     debug log; Steered/Accepted -> unreachable panic; Err ->
     warn.  Recovery never waits for a later idle event. *)
  let daemon_continuation_fragment =
    "The server restarted and interrupted the previous turn. Continue \
     the unfinished work from the saved conversation. Check the \
     current state before repeating actions that may already have \
     completed."

  let daemon_continuation_warning = "Resuming interrupted work"
  let daemon_continuation_trigger = "daemon_recovery"

  type continuation_guard =
    | Thread_id_parse | Thread_loaded | Rollout_path | History_load
    | Last_turn_started_matches | Not_completed_or_aborted
    | Previous_context | Single_local_environment
    | Permission_profile_unchanged

  let continuation_guard_order =
    [ Thread_id_parse; Thread_loaded; Rollout_path; History_load;
      Last_turn_started_matches; Not_completed_or_aborted;
      Previous_context; Single_local_environment;
      Permission_profile_unchanged ]

  let continuation_decision (passed : continuation_guard list) =
    if List.for_all (fun g -> List.mem g passed) continuation_guard_order
    then `Continue
    else `Discard_silently
end

(* ================================================================= *)
(* Live_body: executable event fold over the live本体 topology       *)
(* ================================================================= *)

module Live_body = struct
  (* Rounds 11-12 registered tasks/channels/select sites and the
     canonical traces.  This section is the step function those
     registries describe: a pure fold (state, event) -> (state,
     effects) mirroring message_processor + outgoing_message +
     transport routing order.  An integrator's runtime (threads/
     sockets, deferred past the hard rule) executes [effect]s in
     list order; the fold itself performs no IO.  Capacities and
     wordings are the transcribed constants: incoming channel
     backpressure answers requests with overload -32001 while
     responses/notifications wait; outgoing per-connection writer
     queue 128 with reserved slots (thread-search partial 1, MCP
     tool-call progress 2); server request ids count from 0;
     unknown method is rejected before the Not-initialized gate;
     experimental-method gate after initialize gate; turn
     admission closed beats paused, pause bound 10s; rpc drain
     30s; stdio EOF/SIGTERM watchdog 45s exit 1, clean drain
     exit 0. *)

  let outgoing_queue_capacity = 128
  let reserved_search_partial = 1
  let reserved_mcp_progress = 2
  let turn_pause_bound_sec = 10
  let rpc_drain_sec = 30
  let stdio_watchdog_sec = 45

  type connection = {
    id : int;
    mutable initialized : bool;
    mutable experimental_api : bool;
    mutable opt_out : string list;
    mutable queued : int;
    mutable closed : bool;
  }

  type state = {
    mutable connections : connection list;
    mutable next_server_request_id : int;
    mutable admission : [ `Open | `Paused | `Closed ];
    mutable shutting_down : bool;
    mutable broadcasts_open : bool;
  }

  let initial_state () =
    { connections = []; next_server_request_id = 0; admission = `Open;
      shutting_down = false; broadcasts_open = true }

  type event =
    | Connection_opened of int
    | Initialize of int * bool (* connection, experimental_api *)
    | Client_request of
        { conn : int; wire : string; known : bool;
          experimental_reason : string option; needs_turn_admission : bool }
    | Client_response of int (* connection; resolves a server request *)
    | Server_request of { conn : int; wire : string }
    | Notification_broadcast of { wire : string; experimental : bool }
    | Optional_notification of { conn : int; wire : string; reserved : int }
    | Connection_closed of int
    | Admission_changed of [ `Open | `Paused | `Closed ]
    | Shutdown_requested
    | Drain_complete

  type effect =
    | Send_error of int * R.error
    | Dispatch_handler of int * string
    | Resolve_server_request of int
    | Send_server_request of int * int * string (* conn, id, wire *)
    | Deliver_notification of int * string
    | Drop_notification of string (* wire, with reason in trace log *)
    | Disconnect_slow_connection of int
    | Begin_rpc_drain of int (* seconds *)
    | Exit_process of int

  let find_conn state id =
    List.find_opt (fun c -> c.id = id) state.connections

  (* Outgoing enqueue decision: a full queue disconnects a slow
     websocket connection but blocks stdio; optional notifications
     must leave [reserved] slots free for the response/progress
     that follows, and are dropped (not queued) when they cannot. *)
  let enqueue_optional conn ~reserved ~is_stdio =
    if conn.closed then `Drop
    else if conn.queued + reserved >= outgoing_queue_capacity then
      if is_stdio then `Block else `Drop
    else begin
      conn.queued <- conn.queued + 1;
      `Queued
    end

  let step state event : effect list =
    match event with
    | Connection_opened id ->
        state.connections <-
          { id; initialized = false; experimental_api = false;
            opt_out = []; queued = 0; closed = false }
          :: state.connections;
        []
    | Initialize (id, experimental) -> (
        match find_conn state id with
        | None -> []
        | Some conn ->
            if conn.initialized then
              [ Send_error (id, R.invalid_request "Already initialized") ]
            else begin
              conn.initialized <- true;
              conn.experimental_api <- experimental;
              []
            end)
    | Client_request req -> (
        match find_conn state req.conn with
        | None -> [ Drop_notification req.wire ]
        | Some conn ->
            if not req.known then
              (* deserialize/unknown-method precedes Not-initialized *)
              [ Send_error
                  ( req.conn,
                    R.invalid_request
                      ("Invalid request: unknown variant `" ^ req.wire
                     ^ "`") ) ]
            else if not conn.initialized then
              [ Send_error
                  (req.conn, R.invalid_request "Not initialized") ]
            else if
              req.experimental_reason <> None && not conn.experimental_api
            then
              [ Send_error
                  ( req.conn,
                    R.invalid_request
                      (R.experimental_required_message
                         (Option.value req.experimental_reason
                            ~default:"")) ) ]
            else if req.needs_turn_admission && state.admission = `Closed
            then
              [ Send_error
                  ( req.conn,
                    R.invalid_request
                      "turn admission is closed for this app-server" ) ]
            else if req.needs_turn_admission && state.admission = `Paused
            then
              (* waits up to turn_pause_bound_sec, then rechecks;
                 modelled as immediate dispatch after the bound in
                 the trace, admission re-evaluated by the runtime *)
              [ Dispatch_handler (req.conn, req.wire) ]
            else [ Dispatch_handler (req.conn, req.wire) ])
    | Client_response id -> [ Resolve_server_request id ]
    | Server_request req ->
        let id = state.next_server_request_id in
        state.next_server_request_id <- id + 1;
        [ Send_server_request (req.conn, id, req.wire) ]
    | Notification_broadcast { wire; experimental } ->
        if not state.broadcasts_open then [ Drop_notification wire ]
        else
          List.concat_map
            (fun conn ->
              if conn.closed || not conn.initialized then []
              else if experimental && not conn.experimental_api then
                (* experimental notifications dropped before opt-out *)
                []
              else if List.mem wire conn.opt_out then []
              else [ Deliver_notification (conn.id, wire) ])
            state.connections
    | Optional_notification { conn = id; wire; reserved } -> (
        match find_conn state id with
        | None -> [ Drop_notification wire ]
        | Some conn -> (
            match enqueue_optional conn ~reserved ~is_stdio:false with
            | `Queued -> [ Deliver_notification (id, wire) ]
            | `Drop -> [ Drop_notification wire ]
            | `Block -> [ Deliver_notification (id, wire) ]))
    | Connection_closed id ->
        (match find_conn state id with
         | Some conn -> conn.closed <- true
         | None -> ());
        state.connections <-
          List.filter (fun c -> c.id <> id) state.connections;
        []
    | Admission_changed admission ->
        state.admission <- admission;
        []
    | Shutdown_requested ->
        if state.shutting_down then []
        else begin
          state.shutting_down <- true;
          state.broadcasts_open <- false;
          state.admission <- `Closed;
          [ Begin_rpc_drain rpc_drain_sec ]
        end
    | Drain_complete ->
        if state.shutting_down then [ Exit_process 0 ] else []

  let run_trace events =
    let state = initial_state () in
    List.concat_map (step state) events

  (* Canonical live traces as legality checks over the fold:
     initialize-before-request, unknown-method-before-not-init,
     server ids from 0, shutdown drain then exit 0. *)
  let trace_initialize_then_request =
    [ Connection_opened 1; Initialize (1, false);
      Client_request
        { conn = 1; wire = "thread/start"; known = true;
          experimental_reason = None; needs_turn_admission = true } ]

  let trace_unknown_before_init =
    [ Connection_opened 1;
      Client_request
        { conn = 1; wire = "nope/nope"; known = false;
          experimental_reason = None; needs_turn_admission = false } ]

  let trace_shutdown =
    [ Connection_opened 1; Initialize (1, true); Shutdown_requested;
      Drain_complete ]

  let effect_is_dispatch = function Dispatch_handler _ -> true | _ -> false

  let trace_legal events =
    List.exists effect_is_dispatch (run_trace events)
end

(* ================================================================= *)
(* Root_wiring: bin/main app-server arm audit (appserver side)        *)
(* ================================================================= *)

module Root_wiring = struct
  (* Read-only audit of occx/bin/main.ml at 85de348e against the
     upstream cli/src/main.rs AppServerCommand arm (rounds 11-12
     transcribed the upstream arm; this pins the occx side as it
     actually stands, for the integrator -- bin/main is not edited
     by this track).  Present wiring: dispatch matches exactly
     ["codex"; "app-server"] -> run_app_server; load_config runs
     first, then find_codex_home (fatal on error), cwd from --cwd
     or Sys.getcwd, MCP inputs mapped field-by-field from config
     (approval mode enum -> "auto"/"prompt"/"writes"/"approve"),
     Server.run_entry with listen_url from --stdio flag winning
     over --listen (default "stdio://"), default_model/provider
     from loaded config, core_hook = mock_core_hook.  Every other
     command path falls to the generic vertical-slice stub
     (config loaded, "execution not yet implemented", exit 1),
     including app-server subcommands.  argv0 sandbox dispatch
     precedes CLI parse; parse errors exit 2 on stderr; run_entry
     Error -> fatal. *)

  type wiring_field = {
    field : string;
    occx_source : string;
    upstream_source : string;
    delta : string option;
  }

  let entry_field_audit =
    [ { field = "listen_url";
        occx_source = "--stdio flag, else --listen, else stdio://";
        upstream_source =
          "--listen default stdio://; --stdio conflicts_with --listen";
        delta =
          Some
            "occx silently prefers --stdio when both given; upstream \
             clap rejects the combination (exit 2)" };
      { field = "codex_home";
        occx_source = "find_codex_home after load_config, fatal on error";
        upstream_source = "resolved inside config load / runtime options";
        delta =
          Some "config-load placement: occx loads config before home \
                resolution, upstream resolves home as part of it" };
      { field = "cwd";
        occx_source = "--cwd or Sys.getcwd";
        upstream_source = "process cwd (no app-server --cwd flag)";
        delta = Some "occx accepts a flag upstream does not expose here" };
      { field = "default_model / default_model_provider";
        occx_source = "loaded config, provider default \"openai\"";
        upstream_source = "resolved config";
        delta = None };
      { field = "mcp_servers";
        occx_source = "field-by-field map from config mcp_servers";
        upstream_source = "config MCP registry built in-process";
        delta = None };
      { field = "core_hook";
        occx_source = "mock_core_hook (echo, bring-up only)";
        upstream_source = "real core thread manager";
        delta =
          Some "mock hook replacement is the post-hard-rule \
                integration step; turns echo instead of inferring" };
      { field = "resolved_config";
        occx_source = "default None (all-null config/read base)";
        upstream_source = "full resolved Config";
        delta = Some "config/read overlays nothing until integrator \
                      builds the camelCase Config JSON" };
      { field = "model_catalog";
        occx_source = "default []";
        upstream_source = "model catalog service";
        delta = Some "model/list serves empty until catalog wired" };
      { field = "approval_policy / approvals_reviewer / sandbox_policy";
        occx_source = "defaults on-request / user / workspace-write";
        upstream_source = "resolved config + CLI overrides";
        delta = Some "thread/start tail values are constants, not \
                      config-derived" };
      { field = "cli_version / user_agent";
        occx_source = "entry defaults";
        upstream_source = "build version + originator-derived UA";
        delta = Some "initialize userAgent not yet version-stamped" };
      { field = "connect_mcp";
        occx_source = "default true";
        upstream_source = "MCP connection manager startup";
        delta = None } ]

  (* Subcommand dispatch audit: upstream AppServerCommand carries
     daemon {bootstrap,start,restart,update,enable-remote-control,
     disable-remote-control,stop,version,pid-update-loop}, proxy,
     generate-ts, generate-json-schema, generate-internal-json-
     schema; occx dispatch has no arm for any of them, so each
     lands in the generic stub.  Appserver-side plans for all of
     them exist (rounds 9/11/12/13); only the root arm is missing. *)
  let unwired_subcommands =
    [ "daemon bootstrap"; "daemon start"; "daemon restart";
      "daemon update"; "daemon enable-remote-control";
      "daemon disable-remote-control"; "daemon stop"; "daemon version";
      "daemon pid-update-loop"; "proxy"; "generate-ts";
      "generate-json-schema"; "generate-internal-json-schema" ]

  type argv_classification =
    | App_server_arm
    | App_server_subcommand_unwired of string
    | Generic_stub of string
    | Sandbox_argv0
    | Parse_error_exit_2

  let classify_command_path = function
    | [ "codex"; "app-server" ] -> App_server_arm
    | "codex" :: "app-server" :: rest ->
        App_server_subcommand_unwired (String.concat " " rest)
    | path -> Generic_stub (String.concat " " path)

  (* Guard order on the occx side, as read: argv0 sandbox dispatch
     -> CLI parse (help/version/error exit 2) -> dispatch ->
     load_config -> find_codex_home (fatal) -> run_entry (Error ->
     fatal).  Upstream guard order (round 12) validates listen/
     remote-control/stderr-log options before config load; occx
     validates listen only inside run_entry, after config+home. *)
  let occx_guard_order =
    [ "sandbox argv0 dispatch"; "cli parse"; "dispatch match";
      "load_config"; "find_codex_home"; "run_entry listen parse";
      "make_session (mcp validate/connect)"; "serve" ]

  let integrator_checklist =
    [ "reject --stdio with --listen at parse time (clap conflicts)";
      "wire daemon/proxy/generate-* subcommand arms to rounds \
       9/11/12/13 plans";
      "replace mock_core_hook with the core turn adapter";
      "populate resolved_config, model_catalog, approval/sandbox \
       tail, cli_version/user_agent from loaded config";
      "map AppServerExit::Forced to exit(0) (round 11) once the \
       runtime distinguishes forced from clean shutdown" ]
end

(* ================================================================= *)
(* Crate_goldens: measured test/snapshot surface + insta semantics    *)
(* ================================================================= *)

module Crate_goldens = struct
  (* Measured at upstream 52baeae (find/grep over each crate tree,
     this round): (crate, .rs files, #[tokio::test], #[test],
     .snap files).  Counts include src unit tests and tests/ suite
     files; they are registration facts for differential planning,
     not execution results (suite execution deferred past the hard
     rule, CONTRACT section 7). *)
  type crate_surface = {
    crate : string;
    rs_files : int;
    tokio_tests : int;
    unit_tests : int;
    snapshots : int;
  }

  let crate_surfaces =
    [ { crate = "app-server"; rs_files = 436; tokio_tests = 1668;
        unit_tests = 163; snapshots = 5 };
      { crate = "app-server-protocol"; rs_files = 98; tokio_tests = 0;
        unit_tests = 394; snapshots = 0 };
      { crate = "app-server-transport"; rs_files = 37; tokio_tests = 121;
        unit_tests = 49; snapshots = 0 };
      { crate = "app-server-client"; rs_files = 36; tokio_tests = 71;
        unit_tests = 34; snapshots = 0 };
      { crate = "app-server-daemon"; rs_files = 37; tokio_tests = 80;
        unit_tests = 25; snapshots = 0 };
      { crate = "app-server-remote-client"; rs_files = 6; tokio_tests = 2;
        unit_tests = 5; snapshots = 0 };
      { crate = "app-server-test-client"; rs_files = 9; tokio_tests = 0;
        unit_tests = 5; snapshots = 0 };
      { crate = "codex-mcp"; rs_files = 73; tokio_tests = 164;
        unit_tests = 145; snapshots = 1 };
      { crate = "feedback"; rs_files = 16; tokio_tests = 12;
        unit_tests = 34; snapshots = 0 };
      { crate = "login"; rs_files = 88; tokio_tests = 209;
        unit_tests = 111; snapshots = 0 };
      { crate = "rmcp-client"; rs_files = 135; tokio_tests = 340;
        unit_tests = 158; snapshots = 0 };
      { crate = "cloud-client"; rs_files = 28; tokio_tests = 54;
        unit_tests = 23; snapshots = 0 } ]

  let total_tests =
    List.fold_left
      (fun acc c -> acc + c.tokio_tests + c.unit_tests)
      0 crate_surfaces

  (* The 6 insta snapshots in appserver scope (5 suite + 1 unit):
     file, source, expression class.  Suite snapshots are
     context_snapshot request-history renderings (Scenario/Window/
     Settings/request sections, prompt_cache_key redacted to
     "<PROMPT_CACHE_KEY n>", item hashes pinned); the codex-mcp
     snapshot pins MCP init error display quoting (server names
     backticked, startup_timeout_sec = XX redaction, GitHub PAT
     guidance). *)
  type snapshot = { file : string; source : string; kind : string }

  let snapshots =
    [ { file =
          "all__suite__v2__guardian_v2__v3_sync__recorded_v3_review_\
           request_history.snap";
        source = "app-server/tests/suite/v2/guardian_v2.rs";
        kind = "request-history" };
      { file =
          "all__suite__v2__thread_resume__account_tests__thread_\
           resume_account_mismatch.snap";
        source = "app-server/tests/suite/v2/thread_resume.rs";
        kind = "request-history" };
      { file =
          "all__suite__v2__thread_resume__model_written_goal_as_\
           untrusted_tool_output.snap";
        source = "app-server/tests/suite/v2/thread_resume.rs";
        kind = "request-history" };
      { file =
          "all__suite__v2__thread_sample__sample_compacted_parent_\
           with_pending_tool_call.snap";
        source = "app-server/tests/suite/v2/thread_sample.rs";
        kind = "request-history" };
      { file =
          "all__suite__v2__thread_sample__sample_inherits_parent_\
           context.snap";
        source = "app-server/tests/suite/v2/thread_sample.rs";
        kind = "request-history" };
      { file =
          "codex_mcp__connection_manager__tests__mcp_init_error_\
           display_quotes_server_names.snap";
        source = "codex-mcp/src/connection_manager_tests.rs";
        kind = "error-display" } ]

  (* insta 1.46 header: --- fence, source:, expression: (may wrap
     with escaped quotes/newlines), --- fence, body.  Naming:
     <crate>__<module path>__<test>.snap with suite files prefixed
     all__suite__v2__.  Compare is exact body text after header;
     redactions are applied by the test before assert, so the
     committed body already contains XX / <PROMPT_CACHE_KEY n>
     placeholders.  INSTA_UPDATE modes: auto (default CI: fail on
     mismatch, write .snap.new), always, new, unseen, no. *)
  type insta_header = { source : string; expression : string }

  let parse_insta_header (text : string) : (insta_header * string) option =
    let lines = String.split_on_char '\n' text in
    match lines with
    | "---" :: rest -> (
        let rec collect acc = function
          | "---" :: body -> Some (List.rev acc, body)
          | line :: tl -> collect (line :: acc) tl
          | [] -> None
        in
        match collect [] rest with
        | None -> None
        | Some (header_lines, body) ->
            let field prefix =
              List.find_map
                (fun line ->
                  let plen = String.length prefix in
                  if String.length line >= plen
                     && String.sub line 0 plen = prefix
                  then
                    Some
                      (String.trim
                         (String.sub line plen
                            (String.length line - plen)))
                  else None)
                header_lines
            in
            (match (field "source:", field "expression:") with
             | Some source, Some expression ->
                 Some
                   ( { source; expression },
                     String.concat "\n" body )
             | _ -> None))
    | _ -> None

  let insta_update_modes = [ "auto"; "always"; "new"; "unseen"; "no" ]

  let golden_classes_contract =
    [ "(a) CLI output"; "(b) config parsing";
      "(c) provider local mock SSE replay"; "(d) TUI pty capture";
      "appserver suite request-history snapshots sit in (c): mock \
       responses server + recorded request history" ]
end

(* ================================================================= *)
(* Precision: constants / ordering / pagination corners             *)
(* ================================================================= *)

module Precision = struct
  let constants =
    [ ("skills_list_cwd_concurrency", "5");
      ("app_list_load_timeout_sec", "90");
      ("apps_installed_duration_metric",
       "codex.apps.installed.duration_ms");
      ("memory_status_default_minimum", "20");
      ("memory_status_minimum_range", "1..=4096");
      ("realtime_list_default_page_size", "100");
      ("reload_thread_attempts", "4");
      ("supported_experimental_feature_enablement_len", "19");
      ("session_default_key_paths_len", "5");
      ("outgoing_queue_capacity", "128");
      ("reserved_search_partial", "1"); ("reserved_mcp_progress", "2");
      ("turn_pause_bound_sec", "10"); ("rpc_drain_sec", "30");
      ("stdio_watchdog_sec", "45");
      ("mcp_thread_id_meta_key", "threadId");
      ("daemon_continuation_trigger", "daemon_recovery");
      ("crate_goldens_total_tests",
       string_of_int Crate_goldens.total_tests) ]

  (* Ordering corners pinned this round, each a place where a
     plausible reimplementation diverges:
     1. config/read layer error reported before validation error.
     2. plugin-toggle candidates collected before the write,
        events after success only.
     3. batch session-defaults skip mutation+reload even when
        reloadUserConfig set; empty edits are NOT session-defaults.
     4. enablement migration-start computed before extend, from
        pre-change config.
     5. reload entering with completed=false upgrades to All and
        bumps generation; completed set only after guardian pass.
     6. guardian pending cleared only on Ok.
     7. hooks/list threadId+cwds guard before thread parse.
     8. memory/status range check before sqlite availability;
        invalid_params, not invalid_request.
     9. fuzzy token supersede cancels previous before registering;
        completion removes only own entry (ptr_eq).
     10. enrichment Errored overwrites watched status; Shutdown
         returns before can_accept_direct_input.
     11. token-usage replay connection-scoped, builder sees items
         strictly before the TokenCount.
     12. daemon continuation appends TurnAborted before
         continue_turn_if_idle.
     13. environment/add Authorization header precedes X-Request-ID.
     14. environment/status unknown id is a response, info is an
         error -- same wording, opposite channels.
     15. cursor start = total is a legal empty page; start > total
         errors; negative/unparseable cursor is "invalid cursor".
     16. unknown method rejected before Not-initialized; server
         request ids from 0; experimental notification drop before
         opt-out filtering. *)
  let ordering_corners =
    [ "config/read layer-error-first";
      "plugin-toggle collect-before-write";
      "batch session-defaults skip reload";
      "enablement migration computed pre-extend";
      "reload completed=false upgrades to All";
      "guardian pending cleared only on Ok";
      "hooks/list guard before thread parse";
      "memory/status range before sqlite";
      "fuzzy supersede cancels previous";
      "enrichment Errored overwrites watched";
      "token-usage builder strictly-before-count";
      "daemon TurnAborted before continue";
      "environment Authorization before X-Request-ID";
      "environment status-unknown is response not error";
      "cursor start=total legal empty page";
      "unknown-method before Not-initialized" ]

  (* Pagination arithmetic check shape: page [start, min total
     (start+limit)); next_cursor present iff end < total. *)
  let next_cursor ~total ~limit cursor =
    match Processor_bodies.paginate ~noun:"items" ~total ~limit cursor with
    | Error _ as e -> e
    | Ok (_start, end_) ->
        Ok (if end_ < total then Some (string_of_int end_) else None)

  let uncopied_long_tail =
    [ "live execution behind Processor_bodies (config layer stack, \
       catalog services, MCP runtime, apps backend, fuzzy walker)";
      "runtime executing Live_body effects (threads/sockets/select)";
      "bin/main subcommand arms + mock-hook replacement (integrator)";
      "suite/golden execution and differential traces vs oracle";
      "upstream test bodies beyond counts/snapshot registry";
      "generated TS/Python schema bodies beyond descriptor tables" ]
end
