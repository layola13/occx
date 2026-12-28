(* Completeness deepening round 5 (overall round 4, appserver line):
   behavioral 1:1 transcription of generic-note Partial modules
   lib.rs, in_process.rs and
   request_processors/thread_lifecycle.rs (openai/codex 52baeae).
   Startup/shutdown decision tables, in-process queue routing and
   guaranteed-delivery rules, listener attach/unload state machines
   and resume-history merge logic; live transport, core thread and
   sqlite backends stay in COVERAGE.md. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let transcribed_modules =
  [
    ("app-server/src/lib.rs", 1593);
    ("app-server/src/in_process.rs", 1662);
    ("app-server/src/request_processors/thread_lifecycle.rs", 1677);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let dedupe_preserving_order items =
  let seen = ref [] in
  List.filter
    (fun item ->
      if List.mem item !seen then false
      else (
        seen := item :: !seen;
        true))
    items

(* ---------- lib.rs ---------- *)

let sqlite_recovery_config_warning_summary =
  "Codex rebuilt its local database"

let log_format_env_var = "LOG_FORMAT"
let otel_service_name = "codex-app-server"
let test_user_config_file_env_var = "CODEX_APP_SERVER_TEST_USER_CONFIG_FILE"

(* LogFormat::from_env_value: trimmed, case-insensitive "json" only. *)
let log_format_of_env_value = function
  | Some value ->
      let value =
        String.trim value |> String.lowercase_ascii
      in
      if value = "json" then "json" else "default"
  | None -> "default"

let stderr_span_events = [ "new"; "close" ]

(* run_main defaults: stdio transport, VSCode session source,
   default websocket auth and runtime options; exit is discarded. *)
let run_main_defaults =
  ("stdio", "vscode", "defaultWebsocketAuth", "defaultRuntimeOptions")

type runtime_options = {
  log_dir_requested : bool;
  legacy_option_warnings : string list;
  cloud_skills_snapshot : string option;
  code_mode_host_transport : string; (* "local" | "grpc:<url>" *)
  plugin_startup_tasks : string; (* "start" | "skip" *)
  remote_control_startup_mode : string;
  install_shutdown_signal_handler : bool;
  managed_daemon : bool;
}

let runtime_options_default =
  {
    log_dir_requested = false;
    legacy_option_warnings = [];
    cloud_skills_snapshot = None;
    code_mode_host_transport = "local";
    plugin_startup_tasks = "start";
    remote_control_startup_mode = "resolvePersisted";
    install_shutdown_signal_handler = true;
    managed_daemon = false;
  }

(* Managed-daemon behavior requires both a unix-socket transport and
   the runtime flag. *)
let managed_daemon_active ~transport_is_unix_socket options =
  transport_is_unix_socket && options.managed_daemon

(* Startup config failure: unsupported untrusted approval policy is
   always fatal; strict config makes any failure fatal; otherwise
   defaults load with an "Invalid configuration; using defaults."
   warning. *)
let startup_config_decide ~is_untrusted_policy_error ~strict_config =
  if is_untrusted_policy_error then `Fatal
  else if strict_config then `Fatal
  else `Defaults_with_warning "Invalid configuration; using defaults."

(* Code-mode gRPC host requires the CodeModeHost feature. *)
let code_mode_host_gate ~transport ~feature_enabled =
  match transport with
  | "local" -> Ok ()
  | _ when feature_enabled -> Ok ()
  | _ ->
      Error
        "remote code-mode host requires the code_mode_host feature to be enabled"

(* Remote control explicitly requested but disabled by requirements
   is a startup error; no local transport is only viable when
   remote control is allowed and persisted enabled. *)
let remote_control_startup_decide ~policy ~explicitly_requested
    ~has_local_transport ~persisted_enabled =
  if explicitly_requested && policy = "disabledByRequirements" then
    `Fatal_disabled_by_requirements
  else if has_local_transport then `Start
  else if policy <> "allowed" then `Fatal_no_transport
  else if persisted_enabled then `Start
  else `Fatal_no_transport

let single_client_mode transport = transport = "stdio"

(* Graceful signal restart needs the handler installed and a
   non-stdio (multi-client) transport. *)
let graceful_signal_restart_enabled ~install_handler ~transport =
  install_handler && not (single_client_mode transport)

let analytics_rpc_transport = function
  | "stdio" -> "stdio"
  | "unixSocket" -> "unixSocket"
  | _ -> "websocket"

(* ShutdownState: first signal begins the drain (new turns
   rejected); a second forceable signal forces; graceful-only
   (SIGHUP) repeats never force.  Finish when forced, or when no
   turns run and no admissions remain.  Waiting is logged only when
   the running count changes. *)
type shutdown_state = {
  mutable shutdown_requested : bool;
  mutable shutdown_forced : bool;
  mutable last_logged_running : int option;
}

let shutdown_state_new () =
  {
    shutdown_requested = false;
    shutdown_forced = false;
    last_logged_running = None;
  }

let shutdown_on_signal state signal =
  if state.shutdown_requested then (
    if signal = "forceable" then state.shutdown_forced <- true;
    `Already_requested)
  else (
    state.shutdown_requested <- true;
    state.last_logged_running <- None;
    `Begin_drain)

let shutdown_update state ~running_turns ~active_admissions =
  if not state.shutdown_requested then `Noop
  else if
    state.shutdown_forced
    || (running_turns = 0 && active_admissions = 0)
  then `Finish
  else if state.last_logged_running <> Some running_turns then (
    state.last_logged_running <- Some running_turns;
    `Waiting_logged)
  else `Noop

let shutdown_signal_of = function
  | "ctrlC" | "sigterm" -> "forceable"
  | "sighup" -> "gracefulOnly"
  | other -> other

(* Exit reason: forced managed-daemon shutdown skips cleanup waits
   and reports Forced; everything else drains and is Graceful. *)
let app_server_exit ~managed_daemon ~forced =
  if managed_daemon && forced then "forced" else "graceful"

(* config_warning_from_error: summary + details always, path/range
   only when the error carries a config location. *)
let config_warning_json ~summary ~details ~path ~range =
  J.Object
    [
      ("summary", J.String summary);
      ("details", J.opt_string details);
      ("path", J.opt_string path);
      ("range", Option.value range ~default:J.Null);
    ]

let exec_policy_config_warning ~details ~path ~range =
  config_warning_json
    ~summary:"Error parsing rules; custom rules not applied."
    ~details:(Some details) ~path ~range

(* project_config_warning: disabled project folders are listed in
   layer order (low to high), numbered from 1, with reasons
   indented; no disabled folders, no warning. *)
let project_config_warning disabled_folders =
  match disabled_folders with
  | [] -> None
  | folders ->
      let buf = Buffer.create 256 in
      Buffer.add_string buf
        "Project-local config, hooks, and exec policies are disabled \
         in the following folders until the project is trusted, but \
         skills still load.\n";
      List.iteri
        (fun index (folder, reason) ->
          Buffer.add_string buf
            (Printf.sprintf "    %d. %s\n       %s\n" (index + 1) folder
               reason))
        folders;
      Some
        (config_warning_json ~summary:(Buffer.contents buf)
           ~details:None ~path:None ~range:None)

(* Sqlite recovery: only corruption errors trigger backup+rebuild,
   each database path is attempted once, a blocking file at the
   sqlite home is not corruption, and the notice lists every
   recovered database with its backup folder. *)
let sqlite_recovery_decide ~is_corruption ~already_attempted =
  if not is_corruption then `Propagate
  else if already_attempted then `Propagate_with_context
  else `Backup_and_rebuild

let sqlite_recovery_notice recovered =
  match recovered with
  | [] -> None
  | databases ->
      let details =
        String.concat "\n"
          (List.map
             (fun (path, folder) ->
               Printf.sprintf "Database path: %s\nBackup folder: %s"
                 path folder)
             databases)
      in
      Some
        (config_warning_json
           ~summary:sqlite_recovery_config_warning_summary
           ~details:
             (Some
                ("Damaged local databases were rebuilt. Saved \
                  conversations remain in rollout files and can restore \
                  the thread list and history. Some database-only \
                  metadata may be unavailable. The original database \
                  files were preserved at the backup locations below.\n\n"
                ^ details))
           ~path:None ~range:None)

(* Test user-config file override is debug-only; release builds
   ignore the env var entirely. *)
let test_user_config_override ~debug_assertions ~env_value =
  if debug_assertions then env_value else None

(* Processor-loop event routing: unknown connections and closed
   rpc gates drop messages; stdio close in single-client mode ends
   the loop; startup warnings wait for an initialized connection;
   remote-control status changes notify only on actual change;
   thread-created lag skips resync, closure stops listening. *)
let processor_message_decide ~connection_known ~rpc_gate_closed
    message_kind =
  if not connection_known then `Drop_unknown_connection
  else if rpc_gate_closed then `Drop_closed_gate
  else
    match message_kind with
    | "request" -> `Process_request
    | "response" -> `Process_response
    | "notification" -> `Process_notification
    | _ -> `Process_error

let connection_closed_decide ~single_client ~is_stdio =
  if single_client && is_stdio then `Exit_loop else `Cleanup_async

let startup_warning_ready ~any_initialized = any_initialized

let remote_control_status_notify ~previous ~current =
  previous <> current

let thread_created_recv_decide = function
  | `Created -> `Attach_listener
  | `Lagged -> `Skip_resync
  | `Closed -> `Stop_listening

(* Ready-to-exit requires the snapshot finished (or forced) and
   clients disconnected once; non-daemon shutdown messages arriving
   while ready are rejected by disconnecting their sender. *)
let shutdown_ready ~snapshot_finished ~forced ~clients_disconnected =
  (snapshot_finished || forced) && clients_disconnected

(* ---------- in_process.rs ---------- *)

let in_process_connection_id = 0
let shutdown_timeout_secs = 5
let shutdown_ack_timeout_secs = 35
let default_in_process_channel_capacity = 128
let mcp_input_slots = 2

let channel_capacity_clamped capacity = max 1 capacity

(* server_notification_requires_delivery: built-in clients
   (codex_exec, codex-tui) always keep MCP tool-call item
   boundaries; codex_exec additionally keeps goal/turn/usage
   boundaries, non-retry errors and entered-review-mode; every
   client keeps process output/exit, sample deltas, turn completed,
   queue/settings/attachment changes, import completion and async
   agent messages.  Everything else may drop when the queue fills. *)
let server_notification_requires_delivery ~client_name ~notification
    ~item_payload ~will_retry ~agent_delivery =
  let builtin = client_name = "codex_exec" || client_name = "codex-tui" in
  if
    builtin
    && (notification = "item/started" || notification = "item/completed")
    && item_payload = Some "mcpToolCall"
  then true
  else if
    client_name = "codex_exec"
    && (List.mem notification
          [
            "thread/goal/updated"; "thread/goal/cleared";
            "turn/started"; "thread/tokenUsage/updated";
          ]
       || (notification = "error" && will_retry = Some false)
       || (notification = "item/completed"
          && item_payload = Some "enteredReviewMode"))
  then true
  else
    List.mem notification
      [
        "process/outputDelta"; "process/exited";
        "thread/sample/textDelta"; "turn/completed";
        "thread/queue/changed"; "thread/settings/updated";
        "thread/attachment/updated";
        "externalAgentConfig/import/completed";
      ]
    || (notification = "item/completed"
       && item_payload = Some "agentMessage"
       && agent_delivery = Some "async")

(* McpToolCallProgress is dropped early when event capacity is at
   or below the reserved MCP input slots. *)
let mcp_progress_dropped ~notification ~event_capacity =
  notification = "item/mcpToolCall/progress"
  && event_capacity <= mcp_input_slots

(* ThreadPermissionsReader: closed runtime is BrokenPipe with the
   runtime-closed wording, unknown thread is NotFound carrying the
   lookup error, workspace roots are snapshot roots then profile
   roots, deduplicated by URI string. *)
let thread_permissions_roots ~workspace_roots ~profile_roots =
  dedupe_preserving_order (workspace_roots @ profile_roots)

let in_process_runtime_closed_error =
  ("brokenPipe", "in-process app-server runtime is closed")

let in_process_queue_full_error =
  ("wouldBlock", "in-process app-server client queue is full")

let in_process_try_send_decide = function
  | `Ok -> Ok ()
  | `Full -> Error in_process_queue_full_error
  | `Closed -> Error in_process_runtime_closed_error

let in_process_request_response_closed_error err =
  ( "brokenPipe",
    "in-process request response channel closed: " ^ err )

(* start: exec-policy warning is prepended to config warnings, the
   initialize handshake uses request id 0, a rejected initialize
   shuts the runtime down and is InvalidData, and an initialized
   ack failure also shuts down. *)
let in_process_initialize_request_id = 0

let in_process_start_decide ~initialize_result ~initialized_result =
  match initialize_result with
  | Error message ->
      `Shutdown_and_error
        ("invalidData", "in-process initialize failed: " ^ message)
  | Ok () -> (
      match initialized_result with
      | Error err -> `Shutdown_and_error err
      | Ok () -> `Ready)

let in_process_initialized_ack_closed_error err =
  ( "brokenPipe",
    "in-process initialized acknowledgment channel closed: " ^ err )

(* Client-message routing in the runtime loop: duplicate in-flight
   request ids are rejected without disturbing the original, a full
   processor queue answers Overloaded, a closed processor answers
   internal and breaks the loop; notifications drop on full and
   break on closed; shutdown records the ack and breaks. *)
let in_process_request_route ~duplicate_id ~processor_send =
  if duplicate_id then `Reject_duplicate
  else
    match processor_send with
    | `Ok -> `Forward
    | `Full -> `Answer_overloaded
    | `Closed -> `Answer_internal_and_break

let duplicate_request_id_error request_id_repr =
  E.invalid_request ("duplicate request id: " ^ request_id_repr)

let in_process_request_queue_full_error =
  E.jsonrpc_error E.overloaded_error_code
    "in-process app-server request queue is full" None

let in_process_processor_closed_error =
  E.internal_error "in-process app-server request processor is closed"

let in_process_notification_route = function
  | `Ok -> `Forward
  | `Full -> `Drop_queue_full
  | `Closed -> `Break

(* Outgoing routing: responses/errors resolve the pending request
   (unmatched ones drop with a warning), server requests that
   cannot queue are answered back as errors (Overloaded on full,
   internal on closed), guaranteed notifications park as the single
   pending event, other notifications drop on full and break on
   closed.  Process replies bypass the pending-event stall. *)
let in_process_outgoing_route ~kind ~pending_match ~queue_state
    ~requires_delivery =
  match kind with
  | "response" | "error" ->
      if pending_match then `Resolve_pending else `Drop_unmatched
  | "serverRequest" -> (
      match queue_state with
      | `Ok -> `Deliver_event
      | `Full -> `Answer_overloaded
      | `Closed -> `Answer_internal)
  | _ ->
      if requires_delivery then `Park_pending_event
      else
        match queue_state with
        | `Ok -> `Deliver_event
        | `Full -> `Drop_queue_full
        | `Closed -> `Break

let in_process_server_request_queue_full_error =
  E.jsonrpc_error E.overloaded_error_code
    "in-process server request queue is full" None

let in_process_server_request_consumer_closed_error =
  E.internal_error "in-process server request consumer is closed"

let in_process_shutting_down_error =
  E.internal_error "in-process app-server runtime is shutting down"

(* Shutdown order: drop pending event/writer/process-reply/
   processor channels, cancel server requests, answer every
   pending request with shutting-down, bounded processor drain,
   outbound router stop, bounded outbound drain, analytics flush,
   statsig finish, ack.  Handle shutdown drops the event receiver
   first so notification delivery unblocks. *)
let in_process_shutdown_steps =
  [
    "dropPendingEvent"; "dropWriter"; "dropProcessReply";
    "dropProcessor"; "cancelServerRequests"; "answerPendingRequests";
    "drainProcessorBounded"; "stopOutboundRouter";
    "drainOutboundBounded"; "flushAnalytics"; "finishStatsig"; "ack";
  ]

let in_process_handle_shutdown_steps =
  [
    "dropEventReceiver"; "sendShutdown"; "awaitAckBounded";
    "awaitRuntimeBounded";
  ]

(* Statsig surface by session source. *)
let statsig_surface = function
  | "cli" -> "cli"
  | "exec" -> "exec"
  | _ -> "appServer"

(* Processor task: startup warnings only after initialize,
   thread-created attaches only the in-process connection when
   initialized (none otherwise), lag keeps listening, closure
   stops; teardown clears runtime refs, cancels login, closes the
   connection, clears listeners, drains, shuts threads down. *)
let in_process_thread_created_connections ~initialized =
  if initialized then [ in_process_connection_id ] else []

let in_process_processor_teardown_steps =
  [
    "clearRuntimeReferences"; "cancelActiveLogin"; "connectionClosed";
    "clearAllThreadListeners"; "drainBackgroundTasks";
    "shutdownThreads";
  ]

(* ---------- thread_lifecycle.rs ---------- *)

let thread_closing_for_resume_error thread_id =
  E.invalid_request
    ("thread " ^ thread_id
   ^ " is closing; retry thread/resume after the thread is closed")

let listener_stale_error thread_id =
  E.invalid_request
    ("thread " ^ thread_id
   ^ " is closing; retry after the thread is closed")

(* ListenerStartOutcome::into_subscription mapping. *)
let listener_outcome_decide ~thread_id = function
  | `Started_attached -> Ok "attached"
  | `Started_unattached -> Ok "connectionClosed"
  | `Stale -> Error (listener_stale_error thread_id)
  | `Rejected -> Error (thread_closing_for_resume_error thread_id)

(* UnloadingState: active threads never unload; Owned never
   unloads; Observed unloads with PreserveSessionState except in
   relay-only mode; Unsubscribed unloads Standard.  The deadline is
   max(subscription-since, inactive-since) + delay. *)
let unloading_policy ~is_active ~subscription ~relay_only =
  if is_active then None
  else
    match subscription with
    | "owned" -> None
    | "observed" -> if relay_only then None else Some "preserveSessionState"
    | _ -> Some "standard"

let unloading_deadline ~since ~inactive_since ~delay =
  max since inactive_since + delay

let unloading_due ~deadline ~now = deadline <= now

(* Activity observed while inactive pushes the inactive-since mark
   forward by the 1s backoff minus the configured delay, so a zero
   delay still backs off when a live resource blocks eviction. *)
let unloading_activity_backoff ~delay_secs =
  max 0 (1 - delay_secs)

(* attach_created_thread_listener: pending unload waits and retries;
   no connections + (non-v2 runtime or ephemeral) skips attaching;
   Stale retries, Started/Rejected return.  Raw events inherit
   from the parent only when connections exist. *)
let attach_created_decide ~pending_unload ~connection_count
    ~uses_v2_runtime ~ephemeral =
  if pending_unload then `Wait_and_retry
  else if connection_count = 0 && ((not uses_v2_runtime) || ephemeral)
  then `Skip
  else `Start_listener

let attach_created_outcome = function
  | `Started | `Rejected -> `Return
  | `Stale -> `Retry

let created_raw_events_enabled ~has_parent ~connection_count
    ~parent_raw_events =
  has_parent && connection_count > 0 && parent_raw_events

(* ensure_conversation_listener: missing thread is not-found,
   shutdown-status thread is closing-for-resume, checked before
   listener start. *)
let ensure_listener_gate ~found ~has_shutdown ~thread_id =
  if not found then
    Error (E.invalid_request ("thread not found: " ^ thread_id))
  else if has_shutdown then
    Error (thread_closing_for_resume_error thread_id)
  else Ok ()

(* start_listener registration gate: Current proceeds; a captured
   runtime with a different live listener is Rejected; Absent +
   created + shutdown proceeds (cold-created race); other Absent /
   Replaced is Rejected.  Pending unload at install is Stale. *)
let listener_registration_decide ~registration ~created ~has_shutdown
    ~has_other_listener =
  match registration with
  | "current" -> `Proceed
  | "captured" -> if has_other_listener then `Rejected else `Proceed
  | "absent" ->
      if created && has_shutdown then `Proceed else `Rejected
  | _ -> `Rejected

(* Retention: created, non-ephemeral v2 children inherit
   subscriptions from ancestors (parent first, then agent-path
   ancestors nearest-first); everything else retains. *)
let listener_retention ~created ~is_v2_child ~ephemeral ~has_parent =
  if created && is_v2_child && (not ephemeral) && has_parent then
    "inheritFromAncestors"
  else "retain"

let agent_path_ancestors path =
  (* "/root/a/b" -> ["a"; "root"]-style nearest-first prefixes,
     excluding the leaf and the empty root. *)
  let rec loop acc current =
    match String.rindex_opt current '/' with
    | Some i when i > 0 ->
        let parent = String.sub current 0 i in
        let name =
          match String.rindex_opt parent '/' with
          | Some j ->
              String.sub parent (j + 1) (String.length parent - j - 1)
          | None -> parent
        in
        if name = "" then acc else loop (acc @ [ name ]) parent
    | _ -> acc
  in
  loop [] path

(* Listener event loop decisions: terminal events publish read
   state, ShutdownComplete ends the active phase, MCP result
   verification batches per turn in paginated history mode, unload
   trigger rechecks due policy and running status before evicting,
   Busy keeps listening, Evicted/NotCurrent finish, eviction
   errors warn and finish. *)
let listener_event_decide ~event =
  match event with
  | "turnComplete" | "turnAborted" -> `Terminal_publish
  | "shutdownComplete" -> `Begin_relay_phase
  | "mcpToolCallEnd" -> `Maybe_verify_mcp_batch
  | _ -> `Forward

let eviction_outcome_decide = function
  | `Busy -> `Keep_listening
  | `Evicted -> `Finish_notify_closed
  | `Not_current -> `Finish_silent
  | `Error -> `Finish_warn

(* PreserveSessionState eviction of a v2 child first needs the MCP
   request write guard and no pending responses; otherwise it
   backs off instead of evicting. *)
let preserve_eviction_gate ~policy ~pending_responses
    ~mcp_guard_available =
  if policy <> "preserveSessionState" then `Evict
  else if pending_responses || not mcp_guard_available then `Backoff
  else `Evict

(* Relay phase after shutdown: pending interrupts are errored,
   queued listener commands are drained to the relay, unload
   removes the unowned listener; a replacement listener generation
   is never cleared by the old task. *)
let pending_interrupt_error =
  E.internal_error "thread shut down before turn interruption completed"

let listener_generation_clear_decide ~current_generation
    ~task_generation =
  current_generation = task_generation

(* wait_for_thread_shutdown: 10s bound, three outcomes. *)
let thread_shutdown_timeout_secs = 10
let thread_items_max_limit = 100

let thread_shutdown_result = function
  | `Completed -> "complete"
  | `Submit_failed -> "submitFailed"
  | `Timed_out -> "timedOut"

(* unload_thread_without_subscribers: state removal precedes the
   background shutdown; slow shutdown warns at 10s but keeps
   waiting; a replaced/removed thread skips the closed
   notification; submit failure warns without notifying. *)
let unload_completion_decide ~still_current ~submit_ok =
  if not submit_ok then `Warn_submit_failed
  else if not still_current then `Skip_notification
  else `Notify_thread_closed

(* Listener commands. *)
let listener_command_decide = function
  | "resume" -> `Handle_pending_resume
  | "emitThreadGoalUpdated" -> `Notify_goal_updated
  | "emitThreadQueueChanged" -> `Notify_queue_changed_scoped
  | "emitWarning" -> `Notify_warning_scoped
  | "emitThreadGoalCleared" -> `Notify_goal_cleared
  | "emitThreadGoalSnapshot" -> `Notify_goal_snapshot
  | _ -> `Ack_only

(* Pending-resume composition: items view is Full with include_turns,
   else the page params view (default Summary), else NotLoaded;
   in-progress items are replayed unless the full active turn is
   already included; evicted payloads restore only for Full. *)
let resume_items_view ~include_turns ~page_items_view =
  if include_turns then "full"
  else
    match page_items_view with
    | Some view -> view
    | None -> "notLoaded"

let resume_includes_full_active_turn ~include_turns ~has_paginated_page
    ~items_view =
  include_turns || (has_paginated_page && items_view = "full")

(* Active page params are used only when there is no paginated page,
   or the sort is not Asc, or the page is short with no next
   cursor, or the active turn is already in the page. *)
let resume_active_page_params_used ~has_paginated_page ~sort_direction
    ~next_cursor ~page_len ~page_size ~active_in_page =
  (not has_paginated_page)
  || sort_direction <> Some "asc"
  || (next_cursor = None && page_len < page_size)
  || active_in_page

(* Live in-progress: running agent status or an in-progress active
   turn.  Token-usage turn id prefers the cold-resume capture, else
   reconstruction when turns are included.  An initial page is
   dropped when none was requested. *)
let resume_has_live_in_progress ~agent_running ~active_turn_in_progress =
  agent_running || active_turn_in_progress

let resume_token_usage_turn_id ~cold_capture ~include_turns ~restored =
  match cold_capture with
  | Some _ as captured -> captured
  | None -> if include_turns then restored else None

(* In-progress replay items already present in a Full initial page
   are not replayed; notification media is stripped when the
   omit-media feature is on. *)
let resume_replay_item_kept ~page_items_view ~item_in_page =
  page_items_view <> "full" && not item_in_page

(* Final resume gates, under the pending-unloads lock: pending
   unload or shutdown agent status is closing-for-resume; a closed
   connection silently skips.  Response precedes replay
   notifications, token usage, goal snapshot and request replay. *)
let resume_final_gate ~pending_unload ~agent_shutdown
    ~connection_added ~thread_id =
  if pending_unload || agent_shutdown then
    Error (thread_closing_for_resume_error thread_id)
  else if not connection_added then Ok `Skip_closed_connection
  else Ok `Send_response

let resume_send_order =
  [
    "beginResumeReplay"; "response"; "inProgressNotifications";
    "tokenUsageUpdate"; "goalSnapshot"; "replayPendingRequests";
    "emitIdleLifecycleIfIdle";
  ]

(* Goal snapshot: Some goal notifies updated with no turn id, None
   notifies cleared, read errors only warn. *)
let goal_snapshot_decide = function
  | `Some_goal -> `Notify_updated
  | `No_goal -> `Notify_cleared
  | `Read_error -> `Warn_only

(* populate_thread_turns_from_history / merge helpers: the active
   turn replaces any same-id history turn and lands last; in a
   page it lands first for Desc and last for Asc. *)
let merge_turn_history turns active =
  List.filter (fun (id, _) -> id <> fst active) turns @ [ active ]

let merge_active_turn_into_page ~sort_direction page active =
  let page = List.filter (fun (id, _) -> id <> fst active) page in
  match sort_direction with
  | "asc" -> page @ [ active ]
  | _ -> active :: page

(* set_thread_status_and_interrupt_stale_turns: a non-Active
   resolved status interrupts every in-progress turn; Active keeps
   them.  Resolution itself is thread_status semantics: a live
   in-progress turn upgrades Idle/NotLoaded to Active. *)
let resolve_thread_status ~status ~has_live_in_progress =
  if has_live_in_progress && (status = "idle" || status = "notLoaded")
  then "active"
  else status

let interrupt_stale_turns ~status turns =
  if status = "active" then turns
  else
    List.map
      (fun (id, turn_status) ->
        (id, if turn_status = "inProgress" then "interrupted" else turn_status))
      turns

(* Evicted payload restore: agent content fills only from non-empty
   text or present intelligent UI, stored turns must match the turn
   id, gaps are fetched in THREAD_ITEMS_MAX_LIMIT chunks, and any
   remainder is an internal error naming the turn.  MCP results
   restore only completed calls with a present result. *)
let fill_agent_content_decide ~text ~has_intelligent_ui =
  text <> "" || has_intelligent_ui

let restore_missing_error ~kind ~turn_id =
  E.internal_error
    (Printf.sprintf "saved history is missing completed %s for turn %s"
       kind turn_id)

let chunks_of limit items =
  let rec loop acc remaining =
    match remaining with
    | [] -> List.rev acc
    | _ ->
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | x :: xs ->
              if n = 0 then (List.rev acc, x :: xs)
              else take (n - 1) (x :: acc) xs
        in
        let chunk, rest = take limit [] remaining in
        loop (chunk :: acc) rest
  in
  if limit <= 0 then [ items ] else loop [] items
