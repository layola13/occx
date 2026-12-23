(* Thread listener lifecycle semantics (T8 appserver): the
   unloading state machine, listener startup outcomes, shutdown /
   unload ordering, listener commands, goal snapshots and evicted
   payload restoration of
   app-server/src/request_processors/thread_lifecycle.rs (1,677
   lines), which earlier rounds only registered inside the thread
   processor bodies.  Every item is an executable pure fold /
   decision function / ordered plan: nothing spawns a listener
   task, opens a socket, or runs a login/dialogue flow (12h hard
   rule to 2026-12-24 07:36 CST); live execution and differential
   execution stay deferred past the hard rule.  All 1:1 first,
   masking later (user rule): upstream constants and error
   wordings in scope are copied verbatim below; no credential
   value exists in this surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Thread_listener  request_processors/thread_lifecycle.rs
                      (ListenerTaskContext, UnloadingState,
                      attach_created_thread_listener,
                      ensure_conversation_listener,
                      ensure_listener_task_running, start_listener
                      outcomes)
   - Thread_unload    wait_for_thread_shutdown,
                      unload_thread_without_subscribers,
                      handle_thread_listener_command
   - Evicted_restore  send_thread_goal_snapshot_notification,
                      populate_thread_turns_from_history,
                      resolve_pending_server_request,
                      restore_evicted_payloads,
                      merge_turn_history_with_active_turn,
                      set_thread_status_and_interrupt_stale_turns
   - Differential_scan scan registry extension mirrored in
                      COVERAGE.md; registration only
   - Precision        constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry); Codex_appserver_thread_daemon_remote string
   helpers.  ococ has no app-server thread listener, so those
   bodies are new writes over the reused wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let dedupe_preserve = H.dedupe_preserve

(* ---------------------------------------------------------------- *)
(* Thread_listener: context, unloading, startup.                     *)
(* ---------------------------------------------------------------- *)

module Thread_listener = struct
  (* ListenerTaskContext fields, declaration order. *)
  let context_fields =
    [ "thread_manager"; "thread_store"; "thread_state_manager";
      "outgoing"; "pending_thread_unloads"; "thread_watch_manager";
      "codex_home"; "skills_watcher"; "turn_cost_worker" ]

  (* UnloadingState: the active listener watches retaining
     subscriptions; after shutdown the relay watches all
     notification recipients, including passive observers. *)
  type subscription_state = Owned | Observed | Unsubscribed
  type eviction_policy = Preserve_session_state | Standard

  let eviction_policy_wire = function
    | Preserve_session_state -> "PreserveSessionState"
    | Standard -> "Standard"

  (* unloading_target: an active thread never unloads; Owned never
     unloads; Observed unloads only from the active listener (not
     relay-only) with PreserveSessionState; Unsubscribed unloads
     with Standard.  The target instant is
     max(subscription_since, inactive_since) + delay, checked. *)
  let unloading_policy ~is_active ~relay_only state =
    if is_active then None
    else
      match state with
      | Owned -> None
      | Observed -> if relay_only then None else Some Preserve_session_state
      | Unsubscribed -> Some Standard

  let unloading_target_ms ~is_active ~relay_only ~state
      ~subscription_since_ms ~inactive_since_ms ~delay_ms =
    match unloading_policy ~is_active ~relay_only state with
    | None -> None
    | Some policy ->
        Some (max subscription_since_ms inactive_since_ms + delay_ms, policy)

  let due_policy ~target_ms ~now_ms =
    match target_ms with
    | Some (target, policy) when target <= now_ms -> Some policy
    | _ -> None

  (* Activity transitions restamp inactive_since; a due target
     yields once before firing so a zero delay cannot spin. *)
  let activity_transition ~was_active ~is_active ~now_ms =
    if was_active = is_active then None else Some (is_active, now_ms)

  (* note_thread_activity_observed: a zero delay still backs off
     one second when a live resource prevents eviction; the
     backoff is saturating_sub(1s, delay). *)
  let activity_backoff_ms ~delay_ms =
    max 0 (1000 - delay_ms)

  let note_activity_observed ~is_active ~now_ms ~delay_ms =
    if is_active then None
    else Some (false, now_ms + activity_backoff_ms ~delay_ms)

  (* wait_for_unloading_trigger: sleep until target, or wake on
     subscription/status change; a closed watch channel returns
     false (stop waiting). *)
  type wait_outcome = Trigger_due | Stop_waiting | Recompute

  let wait_step ~target_ms ~now_ms ~channel_closed =
    if channel_closed then Stop_waiting
    else
      match target_ms with
      | Some target when target <= now_ms -> Trigger_due
      | _ -> Recompute

  type shutdown_result = Complete | Submit_failed | Timed_out

  let shutdown_result_wire = function
    | Complete -> "Complete"
    | Submit_failed -> "SubmitFailed"
    | Timed_out -> "TimedOut"

  type ensure_result = Attached | Connection_closed

  (* thread_closing_for_resume wording, verbatim. *)
  let thread_closing_for_resume thread_id =
    R.invalid_request
      ("thread " ^ thread_id
       ^ " is closing; retry thread/resume after the thread is closed")

  (* ListenerStartup arms. *)
  let startup_kinds = [ "Active"; "Subscribe"; "Created" ]

  (* ListenerStartOutcome::into_subscription mapping.  Note the
     two distinct closing wordings: Stale says retry after the
     thread is closed; Rejected reuses the resume wording. *)
  type start_outcome = Started_attached | Started_detached
                     | Stale | Rejected

  let into_subscription ~thread_id = function
    | Started_attached -> Ok Attached
    | Started_detached -> Ok Connection_closed
    | Stale ->
        Error
          (R.invalid_request
             ("thread " ^ thread_id
              ^ " is closing; retry after the thread is closed"))
    | Rejected -> Error (thread_closing_for_resume thread_id)

  (* attach_created_thread_listener: raw events inherit from the
     parent only when connection ids are non-empty; pending
     unloads are awaited and the loop retries; with no connections
     a non-v2-runtime or ephemeral thread gets no listener;
     Started/Rejected return, Stale retries. *)
  let raw_events_enabled ~has_parent ~connection_count
      ~parent_raw_events_enabled =
    has_parent && connection_count > 0 && parent_raw_events_enabled

  type attach_step = Wait_pending_unload | Skip_listener
                   | Start_listener | Return | Retry_stale

  let attach_step ~has_pending_unload ~connection_count
      ~uses_v2_runtime ~ephemeral ~outcome =
    if has_pending_unload then Wait_pending_unload
    else if
      connection_count = 0 && ((not uses_v2_runtime) || ephemeral)
    then Skip_listener
    else
      match outcome with
      | Some Stale -> Retry_stale
      | Some _ -> Return
      | None -> Start_listener

  let attach_plan =
    [ "config_snapshot";
      "raw_events_enabled from parent when connections present";
      "loop: await pending unload if present";
      "skip when no connections and (not v2 runtime or ephemeral)";
      "created_listener_state";
      "start_listener(Created{connection_ids, raw_events_enabled})";
      "Started|Rejected return, Stale retry" ]

  (* ensure_conversation_listener guard order: thread lookup
     (thread not found), shutdown status (closing for resume),
     then start_listener(Subscribe). *)
  let ensure_guard ~thread_found ~has_shutdown_status ~thread_id =
    if not thread_found then
      Error (R.invalid_request ("thread not found: " ^ thread_id))
    else if has_shutdown_status then
      Error (thread_closing_for_resume thread_id)
    else Ok ()

  (* log_listener_attach_result: Attached silent, ConnectionClosed
     debug, error warn with thread kind. *)
  let attach_log_level = function
    | Ok Attached -> "silent"
    | Ok Connection_closed -> "debug"
    | Error _ -> "warn"

  let attach_closed_log =
    "skipping auto-attach for closed connection"

  let attach_error_log ~thread_kind ~thread_id ~message =
    "failed to attach listener for " ^ thread_kind ^ " " ^ thread_id
    ^ ": " ^ message

  (* ensure_listener_task_running is start_listener(Active) with
     the subscription result discarded to unit. *)
  let ensure_running_plan =
    [ "start_listener(Active)"; "into_subscription"; "map to unit" ]

  (* ListenerStarted marks the exact runtime after startup, even
     after its app-server state is removed. *)
  let listener_started_marker =
    "marks this exact runtime after listener startup, even after \
     its app-server state is removed"
end

(* ---------------------------------------------------------------- *)
(* Thread_unload: shutdown, unload, listener commands.               *)
(* ---------------------------------------------------------------- *)

module Thread_unload = struct
  let shutdown_timeout_secs = 10

  (* wait_for_thread_shutdown: 10s timeout around
     shutdown_and_wait; submit error and timeout are distinct. *)
  let wait_for_shutdown ~submit_ok ~timed_out =
    if timed_out then Thread_listener.Timed_out
    else if submit_ok then Thread_listener.Complete
    else Thread_listener.Submit_failed

  (* unload_thread_without_subscribers order: cancel pending
     server requests (no error), remove thread state, spawn the
     shutdown waiter; the 10s deadline bounds only the warning,
     the same shutdown future keeps being polled. *)
  let unload_plan =
    [ "info: has no subscribers and is idle; shutting down";
      "outgoing.cancel_requests_for_thread(thread_id, None)";
      "thread_state_manager.remove_thread_state(thread_id)";
      "spawn shutdown waiter (10s warning deadline, keep polling)" ]

  let unload_idle_log thread_id =
    "thread " ^ thread_id ^ " has no subscribers and is idle; \
     shutting down"

  let shutdown_slow_event_name = "codex.app_server.thread_shutdown_slow"

  let shutdown_slow_log thread_id =
    "thread " ^ thread_id
    ^ " shutdown is taking longer than expected; continuing to wait"

  (* Teardown finalization: only the runtime that scheduled the
     unload may remove it (remove_thread_if_matches); a replaced
     runtime just drops the pending-unload entry.  Success then
     removes the watch entry, broadcasts ThreadClosed, and drops
     the pending entry; submit failure drops the entry and warns. *)
  type unload_finalize = Replaced_runtime | Closed_broadcast
                       | Submit_failed_warn

  let unload_finalize ~shutdown_ok ~removed_if_matches =
    if not shutdown_ok then Submit_failed_warn
    else if removed_if_matches then Closed_broadcast
    else Replaced_runtime

  let finalize_plan = function
    | Replaced_runtime -> [ "pending_thread_unloads.remove" ]
    | Closed_broadcast ->
        [ "thread_watch_manager.remove_thread";
          "send ThreadClosed notification";
          "pending_thread_unloads.remove" ]
    | Submit_failed_warn ->
        [ "pending_thread_unloads.remove";
          "warn: failed to submit Shutdown" ]

  let replaced_log thread_id =
    "thread " ^ thread_id
    ^ " was replaced or removed before teardown finalized"

  let submit_failed_log thread_id =
    "failed to submit Shutdown to thread " ^ thread_id

  (* handle_thread_listener_command arms.  The resume arm drops
     the completion sender (closing error) when conversation or
     replays are absent; otherwise the completion fires after the
     resume response even if its replay is later cancelled. *)
  let listener_commands =
    [ "SendThreadResumeResponse"; "EmitThreadGoalUpdated";
      "EmitThreadQueueChanged"; "EmitWarning";
      "EmitThreadGoalCleared"; "EmitThreadGoalSnapshot";
      "ResolveServerRequest" ]

  let command_plan = function
    | "SendThreadResumeResponse" ->
        [ "handle_pending_thread_resume_request";
          "completion_tx.send(())" ]
    | "EmitThreadGoalUpdated" ->
        [ "send ThreadGoalUpdated{thread_id, turn_id, goal}" ]
    | "EmitThreadQueueChanged" ->
        [ "subscribed_connection_ids";
          "thread-scoped send ThreadQueueChanged{thread_id}" ]
    | "EmitWarning" -> [ "send_thread_warning(message)" ]
    | "EmitThreadGoalCleared" ->
        [ "send ThreadGoalCleared{thread_id}" ]
    | "EmitThreadGoalSnapshot" ->
        [ "send_thread_goal_snapshot_notification(state_db)" ]
    | "ResolveServerRequest" ->
        [ "resolve_pending_server_request(request_id)";
          "completion_tx.send(())" ]
    | _ -> []

  let resume_command_without_conversation =
    "dropping the completion sender returns the closing error"

  (* Queue-changed and warning go to subscribed connections only;
     goal updated/cleared broadcast unscoped. *)
  let command_scoped_to_subscribers = function
    | "EmitThreadQueueChanged" | "EmitWarning" -> true
    | _ -> false
end

(* ---------------------------------------------------------------- *)
(* Evicted_restore: snapshots, history merge, evicted payloads.      *)
(* ---------------------------------------------------------------- *)

module Evicted_restore = struct
  (* send_thread_goal_snapshot_notification: Some goal sends
     ThreadGoalUpdated with turn_id None; None sends
     ThreadGoalCleared; a read error only warns. *)
  type goal_snapshot = Goal_updated | Goal_cleared | Warn_only

  let goal_snapshot ~read_ok ~has_goal =
    if not read_ok then Warn_only
    else if has_goal then Goal_updated
    else Goal_cleared

  let goal_snapshot_warning ~thread_id ~error =
    "failed to read thread goal for resume snapshot: " ^ error
    ^ " (thread " ^ thread_id ^ ")"

  (* populate_thread_turns_from_history: legacy turns from rollout
     items, then the active turn merged in when present. *)
  let populate_plan ~has_active_turn =
    [ "build_legacy_api_turns_from_rollout_items" ]
    @ (if has_active_turn then [ "merge_turn_history_with_active_turn" ]
       else [])
    @ [ "thread.turns = turns" ]

  (* merge_turn_history_with_active_turn: drop any same-id turn,
     push the active turn last. *)
  let merge_turns turn_ids active_id =
    List.filter (fun id -> id <> active_id) turn_ids @ [ active_id ]

  (* merge_active_turn_into_page: items view applied first
     (default Summary), same-id retained out, Asc pushes last,
     Desc inserts first (default Desc). *)
  let merge_into_page ~sort_direction page_ids active_id =
    let retained = List.filter (fun id -> id <> active_id) page_ids in
    match sort_direction with
    | Some "Asc" -> retained @ [ active_id ]
    | _ -> active_id :: retained

  let default_items_view = "Summary"
  let default_sort_direction = "Desc"

  (* set_thread_status_and_interrupt_stale_turns: when the
     resolved status is not Active, every InProgress turn becomes
     Interrupted before the status is stored. *)
  let interrupt_stale_turns ~resolved_active turn_statuses =
    if resolved_active then turn_statuses
    else
      List.map
        (fun status ->
          if status = "InProgress" then "Interrupted" else status)
        turn_statuses

  (* restore_evicted_payloads order: MCP results first, then agent
     content. *)
  let restore_plan =
    [ "restore_evicted_mcp_results"; "restore_evicted_agent_content" ]

  let thread_items_max_limit = 100

  (* Agent content: empty evicted set or empty missing set is Ok;
     stored turns with the same turn id fill first; remaining ids
     are read in chunks of THREAD_ITEMS_MAX_LIMIT; anything still
     missing is an internal error naming the turn.  Only
     non-empty text or a present intelligent UI fills a slot. *)
  let agent_fill_accepted ~text ~has_intelligent_ui =
    text <> "" || has_intelligent_ui

  let agent_missing_error turn_id =
    R.internal_error
      ("saved history is missing completed assistant items for turn "
       ^ turn_id)

  let mcp_missing_error turn_id =
    R.internal_error
      ("saved history is missing completed MCP results for turn "
       ^ turn_id)

  (* MCP results: only Completed calls with result None are
     missing; ids are always read from the store in chunks (a
     prepared page may hold a stale result); only Completed
     entries with Some result fill slots. *)
  let mcp_missing ~status ~has_result =
    status = "Completed" && not has_result

  let mcp_fill_accepted ~status ~has_result =
    status = "Completed" && has_result

  (* read_evicted_items params: defer_images false, defer_output
     None, ids verbatim. *)
  let read_evicted_params ~thread_id ~turn_id ~item_ids =
    J.Object
      [ ("threadId", J.String thread_id);
        ("turnId", J.String turn_id);
        ("itemIds", J.Array (List.map (fun id -> J.String id) item_ids));
        ("deferImages", J.Bool false) ]

  let rec chunks_of size = function
    | [] -> []
    | items ->
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | x :: rest ->
              if n = 0 then (List.rev acc, x :: rest)
              else take (n - 1) (x :: acc) rest
        in
        let chunk, rest = take size [] items in
        chunk :: chunks_of size rest

  (* resolve_pending_server_request goes through the subscribed
     connection set, thread-scoped. *)
  let resolve_plan =
    [ "subscribed_connection_ids";
      "thread-scoped outgoing.resolve_server_request(request_id)" ]

  let dedupe_ids ids = dedupe_preserve ids
  let trim_sample = trim "  thread/listener  "
  let starts_sample = starts_with "thread/" "thread/listener"
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension, registration only.         *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "thread unloading policy|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|owned never observed relay split";
      "thread unloading target|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|max since plus delay checked";
      "thread unloading backoff|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|zero delay still one second backoff";
      "thread listener startup outcome|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|jsonrpc-bytes|stale and rejected wordings differ";
      "thread attach created listener|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|notification-order|pending unload awaited stale retries";
      "thread attach raw events inherit|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|parent only with connections";
      "thread ensure listener guards|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|jsonrpc-bytes|not found before closing";
      "thread shutdown wait|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|state-compare|ten second timeout submit split";
      "thread unload without subscribers|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|notification-order|cancel requests before state removal";
      "thread unload replaced runtime|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|state-compare|only scheduling runtime removes";
      "thread unload closed broadcast|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|notification-order|watch removal before thread closed";
      "thread listener commands|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|notification-order|seven arms scoped split pinned";
      "thread resume command completion|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|notification-order|completion after response replay may cancel";
      "thread goal snapshot|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|notification-order|none clears error warns only";
      "thread populate turns history|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|state-compare|active turn merged last";
      "thread merge active into page|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|jsonrpc-bytes|desc inserts first asc pushes";
      "thread stale turn interrupt|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|state-compare|non active interrupts in progress";
      "thread evicted restore order|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|state-compare|mcp results before agent content";
      "thread evicted agent fill|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|jsonrpc-bytes|empty text without ui never fills";
      "thread evicted mcp fill|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|jsonrpc-bytes|completed with result only";
      "thread evicted read chunks|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|jsonrpc-bytes|chunks of one hundred defer images false";
      "thread evicted missing errors|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|jsonrpc-bytes|assistant and mcp wordings split";
      "filename norm scan lifecycle|occx/lib/appserver|codex_appserver_thread_listener_lifecycle Differential_scan|file-compare|standing item zero residue";
      "thread listener context fields|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|nine fields declaration order";
      "thread attach log levels|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|attached silent closed debug";
      "thread ensure running active|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|active startup result discarded";
      "thread unloading wait trigger|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|closed watch stops waiting";
      "thread shutdown slow warning|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|notification-order|deadline bounds warning not cleanup";
      "thread queue changed scoping|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|notification-order|subscribers only goal broadcast";
      "thread resolve server request|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|notification-order|thread scoped subscribed set";
      "thread goal snapshot turn id|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|notification-order|snapshot turn id always none";
      "thread merge same id retain|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|state-compare|same id dropped before push";
      "thread listener started marker|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|state-compare|exact runtime marked after startup";
      "thread closing resume wording|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_listener|jsonrpc-bytes|retry thread resume pinned";
      "thread unload submit failure|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Thread_unload|state-compare|pending entry dropped warn only";
      "thread evicted stored turn match|app-server/src/request_processors/thread_lifecycle.rs|codex_appserver_thread_listener_lifecycle Evicted_restore|state-compare|stored turns filtered by turn id" ]

  let entry_count = List.length entries
  let first_index = 223
  let last_index = first_index + entry_count - 1
end

(* ---------------------------------------------------------------- *)
(* Precision: constants + ordering corners.                          *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("shutdown_timeout_secs", "10");
      ("activity_backoff_secs", "1");
      ("THREAD_ITEMS_MAX_LIMIT", "100");
      ("listener_command_count", "7");
      ("context_field_count", "9") ]

  let ordering_corners =
    [ "ensure listener checks existence before shutdown status";
      "attach awaits pending unload before the skip check";
      "unload cancels server requests before removing state";
      "goal snapshot error warns and sends nothing";
      "evicted MCP restore runs before agent content restore";
      "merge drops same-id turn before pushing active turn";
      "stale turns interrupt before status is stored";
      "resume completion fires after response, before replay end";
      "observed eviction preserves session state, unsubscribed \
       is standard";
      "stale startup wording differs from rejected wording" ]

  let self_check_values =
    [ Thread_unload.shutdown_timeout_secs;
      Evicted_restore.thread_items_max_limit;
      List.length Thread_unload.listener_commands;
      Differential_scan.entry_count ]
end
