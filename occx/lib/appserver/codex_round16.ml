(* Semantic round 16 (T8 appserver): COVERAGE long tail item by item --
   live execution bodies behind the rounds 11-15 folds, bin/main root
   wiring semantics refreshed at e3ab8830, crate goldens re-measured,
   precision corners pinned.  Everything here is an executable pure
   fold / decision function / ordered plan: nothing spawns a process
   or thread, opens a socket, dials MCP, posts feedback, or runs a
   login/dialogue flow (12h hard rule to 2026-12-24 07:36 CST); the
   live runtime behind every fold stays deferred past the hard rule.
   All 1:1 first, masking later (user rule): upstream embedded
   constants/endpoints/env names in scope are copied verbatim into
   code below (Precision16.embedded_constants); no credential value
   was found in the transcribed app-server surface, so none is
   registered -- shapes/names only where upstream reads them from
   config/env at runtime.

   Upstream (openai/codex 52baeae):
   - Thread_live    app-server/src/thread_state.rs (1101, non-test
                    ~560): ThreadState, listener commands, turn
                    summaries, subscription manager
   - Status_live    app-server/src/thread_status.rs (897, non-test
                    ~470): ThreadWatchManager/RuntimeFacts
   - Command_live   app-server/src/command_exec.rs (1109, non-test
                    ~700) + core exec IO_DRAIN_TIMEOUT_MS +
                    utils/pty DEFAULT_OUTPUT_BYTES_CAP
   - Config_live    app-server/src/config_manager_service.rs (1148)
                    read/write/merge/override bodies
   - Workers_live   turn_cost_worker.rs (565) + thread_sample.rs
                    (561) + fs_watch.rs (377) + fuzzy_file_search.rs
                    (287)
   - Root_wiring16  cli/src/main.rs AppServerCommand (578..760) +
                    arm (1385..1680) + guards (2545..2604) vs
                    occx/bin/main.ml run_app_server at e3ab8830
                    (read-only audit; bin/main not edited)
   - Crate_goldens16 per-crate rs/lines/snap/tokio+unit counts
                    measured locally at 52baeae this round
   - Precision16    constants + ordering corners + embedded table

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_server.entry_options field names for the root-wiring audit;
   Codex_transport constants referenced, not duplicated.  ococ has
   no app-server thread-state manager, command/exec manager, config
   write service, turn-cost/sample workers or insta suite, so those
   bodies are new writes over the reused wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc

(* ---- shared helpers (pure) --------------------------------------- *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j >= !i
    && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let contains_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then true
  else
    let rec go i =
      i + nn <= hn && (String.sub hay i nn = needle || go (i + 1))
    in
    go 0

let assoc_replace key value xs =
  if List.mem_assoc key xs then
    List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) xs
  else xs @ [ (key, value) ]

let assoc_remove key xs = List.filter (fun (k, _) -> k <> key) xs

let saturating_add a b = if a >= max_int - b then max_int else a + b
let saturating_sub a b = if a <= b then 0 else a - b

(* ================================================================= *)
(* Thread_live: thread_state.rs                                      *)
(* ================================================================= *)

module Thread_live = struct
  (* ThreadListenerCommand variants, in declaration order.  Each is
     executed in the thread listener's context for serialization:
     resume response + atomic subscribe, goal updated/cleared/
     snapshot ordering vs resume, queue-changed ordering, extension
     warning ordering, server-request resolved ordering vs the
     request itself. *)
  type listener_command =
    | Send_thread_resume_response
    | Emit_thread_goal_updated of { turn_id : string option }
    | Emit_thread_queue_changed
    | Emit_warning of { message : string }
    | Emit_thread_goal_cleared
    | Emit_thread_goal_snapshot
    | Resolve_server_request of { request_id : R.request_id }

  let listener_command_names =
    [ "SendThreadResumeResponse"; "EmitThreadGoalUpdated";
      "EmitThreadQueueChanged"; "EmitWarning"; "EmitThreadGoalCleared";
      "EmitThreadGoalSnapshot"; "ResolveServerRequest" ]

  (* PendingThreadResumeRequest fields, declaration order. *)
  let pending_resume_fields =
    [ "request_id"; "history_items";
      "cold_resume_token_usage_turn_id"; "config_snapshot";
      "instruction_sources"; "thread_summary";
      "emit_thread_goal_update"; "thread_goal_state_db";
      "include_turns"; "initial_turns_page"; "paginated_turns";
      "paginated_initial_turns_page";
      "paginated_initial_turns_page_with_active_slot";
      "resume_cursor_store"; "redact_resume_payloads" ]

  type turn_summary = {
    awaiting_review_delegate : bool;
    started_at : int64 option;
    last_error : J.t option; (* TurnError wire *)
    last_agent_message : J.t option; (* ItemCompletedEvent, markup kept *)
  }

  let empty_summary =
    { awaiting_review_delegate = false; started_at = None;
      last_error = None; last_agent_message = None }

  type thread_state = {
    pending_interrupts : (string * (int * R.request_id)) list;
    network_approvals : string list; (* keys; guard retained till core resolves *)
    turn_summaries : (string * turn_summary) list;
    last_started_turn_id : string option;
    forwarded_turn_id : string option;
    last_terminal_turn_id : string option;
    has_shutdown_drain : bool;
    has_cancel_tx : bool;
    experimental_raw_events : bool;
    listener_generation : int; (* u64 wrapping_add(1) per set_listener *)
    listener_shutdown : bool;
    last_thread_settings : J.t option;
    has_listener_command_tx : bool;
    has_listener_thread : bool;
    (* CompletedAgentMessageRetention chosen at set_listener *)
    retention_keep_latest_text : bool;
  }

  let default_state =
    { pending_interrupts = []; network_approvals = [];
      turn_summaries = []; last_started_turn_id = None;
      forwarded_turn_id = None; last_terminal_turn_id = None;
      has_shutdown_drain = false; has_cancel_tx = false;
      experimental_raw_events = false; listener_generation = 0;
      listener_shutdown = false; last_thread_settings = None;
      has_listener_command_tx = false; has_listener_thread = false;
      retention_keep_latest_text = false (* LiveThreadProjection::all_items *) }

  type effect =
    | Cancel_previous_listener
    | Cancel_listener
    | Reset_live_projection
    | Return_watch_registration
    | Withdraw_prompt
    | Resolve_on_listener
    | Drop_active_guard
    | Log_error of string

  (* set_listener: previous cancel_tx is sent () first; forwarded id
     and turn summaries cleared; generation wrapping_add(1);
     listener_shutdown=false; settings baseline replaced; retention
     KeepLatestText iff history_mode=Paginated && rollout_path
     present, else KeepAll; fresh unbounded command channel;
     weak listener thread + watch registration stored.
     Returns (state, generation, effects). *)
  let set_listener st ~paginated ~has_rollout_path ~settings_baseline =
    let effects =
      if st.has_cancel_tx then [ Cancel_previous_listener ] else []
    in
    let generation = st.listener_generation + 1 in
    ( { st with
        forwarded_turn_id = None;
        turn_summaries = [];
        has_shutdown_drain = true;
        has_cancel_tx = true;
        listener_generation = generation;
        listener_shutdown = false;
        last_thread_settings = settings_baseline;
        has_listener_command_tx = true;
        has_listener_thread = true;
        retention_keep_latest_text = paginated && has_rollout_path },
      generation, effects )

  (* clear_listener: cancel, drop drain/command-tx/thread, reset
     projection, clear last_started/forwarded/summaries, take the
     watch registration (returned to caller).  Note: generation,
     listener_shutdown, settings, raw-events, pending interrupts and
     network approvals are NOT touched. *)
  let clear_listener st =
    let effects =
      (if st.has_cancel_tx then [ Cancel_listener ] else [])
      @ [ Reset_live_projection; Return_watch_registration ]
    in
    ( { st with
        has_cancel_tx = false;
        has_shutdown_drain = false;
        has_listener_command_tx = false;
        last_started_turn_id = None;
        forwarded_turn_id = None;
        turn_summaries = [];
        has_listener_thread = false },
      effects )

  (* pending_shutdown_drain: Some only when drain exists, listener
     thread still upgrades, thread has_shutdown_status, drain value
     still false, and the watch channel is not closed. *)
  let pending_shutdown_drain st ~thread_alive ~has_shutdown_status
      ~drain_value ~drain_open =
    st.has_shutdown_drain && st.has_listener_thread && thread_alive
    && has_shutdown_status && (not drain_value) && drain_open

  (* observe_server_notification: a TurnStarted whose id equals
     forwarded_turn_id is projected under last_started_turn_id
     (delegate parent), everything else plain observe. *)
  type observe_decision =
    | Start_turn_under_parent of string
    | Observe_plain

  let observe_decision st ~is_turn_started ~turn_id =
    match (is_turn_started, st.forwarded_turn_id, st.last_started_turn_id) with
    | true, Some fwd, Some parent when fwd = turn_id ->
        Start_turn_under_parent parent
    | _ -> Observe_plain

  let note_turn_started st turn_id started_at =
    { st with
      last_started_turn_id = Some turn_id;
      turn_summaries =
        assoc_replace turn_id
          { empty_summary with started_at } st.turn_summaries }

  (* track_current_turn_event, arm order:
     1. TurnStarted -> note_turn_started + forwarded = payload id
        iff it differs from the event turn id.
     2. ItemStarted(EnteredReviewMode) -> entry.or_default
        .awaiting_review_delegate = true (interruptible before the
        delegate starts; TurnStarted replaces, terminal removes).
     3. ItemCompleted(AgentMessage, phase FinalAnswer|None, some
        non-blank text content) -> summary.last_agent_message,
        only if a summary already exists (get_mut, no insert).
     4. TurnAborted|TurnComplete -> last_terminal_turn_id. *)
  type core_event =
    | Ev_turn_started of { payload_turn_id : string; started_at : int64 option }
    | Ev_item_started_entered_review
    | Ev_item_completed_agent of {
        phase_final_or_none : bool;
        has_nonblank_text : bool;
        payload : J.t;
      }
    | Ev_turn_aborted
    | Ev_turn_complete
    | Ev_other

  let track_event st event_turn_id = function
    | Ev_turn_started { payload_turn_id; started_at } ->
        let st = note_turn_started st event_turn_id started_at in
        { st with
          forwarded_turn_id =
            (if payload_turn_id <> event_turn_id then Some payload_turn_id
             else None) }
    | Ev_item_started_entered_review ->
        let cur =
          match List.assoc_opt event_turn_id st.turn_summaries with
          | Some s -> s
          | None -> empty_summary
        in
        { st with
          turn_summaries =
            assoc_replace event_turn_id
              { cur with awaiting_review_delegate = true }
              st.turn_summaries }
    | Ev_item_completed_agent { phase_final_or_none; has_nonblank_text; payload } ->
        if phase_final_or_none && has_nonblank_text then
          match List.assoc_opt event_turn_id st.turn_summaries with
          | Some cur ->
              { st with
                turn_summaries =
                  assoc_replace event_turn_id
                    { cur with last_agent_message = Some payload }
                    st.turn_summaries }
          | None -> st
        else st
    | Ev_turn_aborted | Ev_turn_complete ->
        { st with last_terminal_turn_id = Some event_turn_id }
    | Ev_other -> st

  let take_turn_summary st turn_id =
    let summary =
      match List.assoc_opt turn_id st.turn_summaries with
      | Some s -> s
      | None -> empty_summary (* unwrap_or_default *)
    in
    ({ st with turn_summaries = assoc_remove turn_id st.turn_summaries }, summary)

  (* note_thread_settings: changed iff previous <> Some new. *)
  let note_thread_settings st settings =
    let changed = st.last_thread_settings <> Some settings in
    ({ st with last_thread_settings = Some settings }, changed)

  (* finish_prompt: biased select -- withdrawn wins over a ready
     receiver; withdrawn retires replay via withdraw_prompt and
     yields None; either way resolve-on-listener runs, then the
     active guard drops, then the result returns. *)
  type prompt_outcome = Withdrawn | Replied | Receiver_closed

  let finish_prompt ~withdrawn_ready ~receiver =
    let outcome, head =
      if withdrawn_ready then (Withdrawn, [ Withdraw_prompt ])
      else
        match receiver with
        | Some `Replied -> (Replied, [])
        | Some `Closed -> (Receiver_closed, [])
        | None -> (Withdrawn, [ Withdraw_prompt ])
    in
    (outcome, head @ [ Resolve_on_listener; Drop_active_guard ])

  (* resolve_server_request_on_thread_listener error wordings. *)
  let resolve_error_no_listener =
    "failed to remove pending client request: thread listener is not running"

  let resolve_error_channel_closed =
    "failed to remove pending client request: thread listener command channel is closed"

  let resolve_error_completion err =
    "failed to remove pending client request: " ^ err

  (* ---- subscription manager (ThreadStateManagerInner) ---- *)

  type subscription_state = Owned | Observed | Unsubscribed

  let subscription_state_name = function
    | Owned -> "Owned" | Observed -> "Observed" | Unsubscribed -> "Unsubscribed"

  (* update_subscription_state: empty -> Unsubscribed; any owners
     non-empty -> Owned; else Observed.  send_if_modified: the
     (state, Instant) watch value only changes on a real transition,
     so a slow listener still sees the full grace period. *)
  let subscription_state_of owners_list =
    if owners_list = [] then Unsubscribed
    else if List.exists (fun owners -> owners <> []) owners_list then Owned
    else Observed

  type retention = Retain | Inherit_from_ancestors of string list

  (* subscribe_and_install_listener owners resolution, under the
     manager lock: only live connections; Retain -> [thread_id];
     Inherit -> ancestors where this connection's subscription on
     the ancestor actually owns that ancestor. *)
  let resolve_owners ~thread_id ~retention ~ancestor_owners =
    match retention with
    | Retain -> [ thread_id ]
    | Inherit_from_ancestors ancestors ->
        List.filter
          (fun ancestor ->
            match List.assoc_opt ancestor ancestor_owners with
            | Some owners -> List.mem ancestor owners
            | None -> false)
          ancestors

  (* Slot/candidate gate before install: occupied+same state, or
     vacant+unpublished, else Ok(None) and install never runs.
     install(attached) runs before the entry is published; a late
     creation callback never downgrades an explicit resume (owners
     replaced only when thread_id not already owned). *)
  type slot = Occupied_same | Occupied_other | Vacant
  type candidate = Existing | Unpublished

  let install_gate slot candidate =
    match (slot, candidate) with
    | Occupied_same, _ -> true
    | Vacant, Unpublished -> true
    | Occupied_other, _ | Vacant, Existing -> false

  let merge_owners ~thread_id ~existing ~resolved =
    if List.mem thread_id existing then existing else resolved

  (* try_add_connection_to_thread: dead connection -> false, no
     entry created; live -> owners overwritten with [thread_id]
     unconditionally (unlike subscribe_and_install). *)
  let try_add ~connection_live =
    if connection_live then Some [ (* owners := [thread_id] *) ] else None

  (* remove_connection: returns thread ids whose subscriptions
     became empty (candidates for listener teardown), in the
     connection's thread-set iteration order. *)
  let remove_connection_result ~thread_ids ~remaining_subscribers =
    List.filter
      (fun tid ->
        match List.assoc_opt tid remaining_subscribers with
        | Some n -> n = 0
        | None -> false)
      thread_ids

  (* remove_unowned_listener guard: generation must match, entry
     state must be the expected Arc, subscription state must not be
     Owned, and (not listener_shutdown or no subscriptions).  Any
     failure -> false, nothing removed (replacement preserved). *)
  let remove_unowned_ok ~generation_matches ~same_state ~state
      ~listener_shutdown ~subscriptions_empty =
    generation_matches && same_state && state <> Owned
    && ((not listener_shutdown) || subscriptions_empty)

  (* first_attestation_capable_connection_for_thread: min connection
     id among subscribers whose live capabilities request
     attestation; unknown thread -> None. *)
  let first_attestation candidates =
    let capable =
      List.filter_map
        (fun (id, live, attests) ->
          if live && attests then Some id else None)
        candidates
    in
    match capable with
    | [] -> None
    | x :: xs -> Some (List.fold_left min x xs)

  (* lock_goal_resume loop: re-fetch state, take its goal lock,
     verify the entry still points at the same state Arc; teardown
     replacement retries the whole loop. *)
  type goal_lock_step = Acquired | Retry_entry_replaced

  let goal_lock_step ~entry_still_same =
    if entry_still_same then Acquired else Retry_entry_replaced

  (* on_thread_start (ThreadLifecycleContributor): thread id from
     level_id parse, then parent id; first with raw events enabled
     inserts UsageAttributionPolicy::Retain and stops. *)
  let raw_event_attribution ~self_raw ~parent_raw =
    if self_raw then `Retain_self
    else if parent_raw then `Retain_parent
    else `None

  (* begin_resume_replay / unsubscribe: previous replay stop sender
     is sent () and awaited closed before returning, so the worker
     can no longer enqueue requests.  Unsubscribe of a thread the
     connection never held -> false, nothing touched; removing an
     owning subscription releases inherited owners everywhere. *)
  let stop_replay_effects has_previous =
    if has_previous then [ "send_stop"; "await_stop_closed" ] else []

  let teardown_log_messages =
    [ "clearing thread listener during thread-state teardown";
      "clearing thread listener during app-server shutdown" ]
end

(* ================================================================= *)
(* Status_live: thread_status.rs                                     *)
(* ================================================================= *)

module Status_live = struct
  type active_flag = Waiting_on_approval | Waiting_on_user_input

  let active_flag_wire = function
    | Waiting_on_approval -> "waitingOnApproval"
    | Waiting_on_user_input -> "waitingOnUserInput"

  type status =
    | Not_loaded
    | Idle
    | Active of active_flag list
    | System_error

  let status_wire = function
    | Not_loaded -> "notLoaded"
    | Idle -> "idle"
    | Active _ -> "active"
    | System_error -> "systemError"

  type runtime_facts = {
    is_loaded : bool;
    running : bool;
    pending_permission_requests : int; (* u32, saturating *)
    pending_user_input_requests : int;
    has_system_error : bool;
  }

  let default_facts =
    { is_loaded = false; running = false;
      pending_permission_requests = 0; pending_user_input_requests = 0;
      has_system_error = false }

  (* loaded_thread_status precedence: not loaded beats everything;
     flags in approval-then-user-input order; running or any flag
     -> Active; system error only when idle-ish; else Idle. *)
  let loaded_status f =
    if not f.is_loaded then Not_loaded
    else
      let flags =
        (if f.pending_permission_requests > 0 then [ Waiting_on_approval ]
         else [])
        @ (if f.pending_user_input_requests > 0 then [ Waiting_on_user_input ]
           else [])
      in
      if f.running || flags <> [] then Active flags
      else if f.has_system_error then System_error
      else Idle

  (* resolve_thread_status: an in-progress turn observed before the
     watch runtime updates upgrades Idle/NotLoaded to Active with
     no flags; Active/SystemError pass through unchanged. *)
  let resolve_status status ~has_in_progress_turn =
    if has_in_progress_turn then
      match status with Idle | Not_loaded -> Active [] | s -> s
    else status

  type manager_event =
    | Upsert of { emit_notification : bool }
    | Remove
    | Turn_started
    | Turn_completed (* failed flag ignored upstream: _failed *)
    | Turn_interrupted
    | Thread_shutdown
    | System_error_event
    | Permission_requested
    | User_input_requested
    | Guard_released_permission
    | Guard_released_user_input

  (* update_runtime: entry.or_default, was_running captured,
     is_loaded forced true BEFORE the mutation (so even shutdown /
     system-error leave the entry loaded), running-count delta from
     (was, now), watcher updated, change-only notification.
     Upsert/remove bypass update_runtime (see below). *)
  let apply_event f = function
    | Upsert _ -> { f with is_loaded = true }
    | Remove -> f (* entry deleted; watcher sent NotLoaded *)
    | Turn_started ->
        { f with is_loaded = true; running = true; has_system_error = false }
    | Turn_completed | Turn_interrupted ->
        { f with
          is_loaded = true; running = false;
          pending_permission_requests = 0; pending_user_input_requests = 0 }
    | Thread_shutdown ->
        { f with
          is_loaded = true (* forced by update_runtime, then... *);
          running = false; pending_permission_requests = 0;
          pending_user_input_requests = 0 }
        (* NB upstream sets is_loaded=false inside the mutation,
           after update_runtime forced true: net false.  Modelled
           in apply_event_exact below. *)
    | System_error_event ->
        { is_loaded = true; running = false;
          pending_permission_requests = 0; pending_user_input_requests = 0;
          has_system_error = true }
    | Permission_requested ->
        { f with
          is_loaded = true;
          pending_permission_requests =
            saturating_add f.pending_permission_requests 1 }
    | User_input_requested ->
        { f with
          is_loaded = true;
          pending_user_input_requests =
            saturating_add f.pending_user_input_requests 1 }
    | Guard_released_permission ->
        { f with
          is_loaded = true;
          pending_permission_requests =
            saturating_sub f.pending_permission_requests 1 }
    | Guard_released_user_input ->
        { f with
          is_loaded = true;
          pending_user_input_requests =
            saturating_sub f.pending_user_input_requests 1 }

  (* Exact net effect incl. shutdown's is_loaded=false winning over
     update_runtime's forced true (mutation runs second). *)
  let apply_event_exact f ev =
    match ev with
    | Thread_shutdown -> { (apply_event f ev) with is_loaded = false }
    | _ -> apply_event f ev

  let running_count_delta ~was_running ~now_running =
    match (was_running, now_running) with
    | false, true -> 1
    | true, false -> -1
    | false, false | true, true -> 0

  (* status_changed_notification: None when the thread vanished or
     status unchanged; upsert_silently suppresses even on change;
     remove notifies NotLoaded only when a previous non-NotLoaded
     status existed, and decrements running count iff the removed
     runtime was running. *)
  type notification_decision =
    | Notify of status
    | Silent
    | Notify_not_loaded

  let notification_for ~previous ~next ~emit =
    if not emit then Silent
    else if previous = Some next then Silent
    else Notify next

  let remove_notification ~previous =
    match previous with
    | Some Not_loaded | None -> Silent
    | Some _ -> Notify_not_loaded

  (* mutate_and_publish order: mutate under lock, publish running
     count via send_if_modified (change-only), drop lock, then send
     ThreadStatusChanged if notification and outgoing present.
     Guard Drop spawns the release on the captured runtime handle:
     decrement is asynchronous, never inline. *)
  let publish_order =
    [ "lock"; "mutate"; "running_count_send_if_modified"; "unlock";
      "send_thread_status_changed_if_some" ]

  let guard_release_is_async = true
  let guard_types = [ "Permission"; "UserInput" ]

  (* subscribe: watcher seeded with current loaded status (NotLoaded
     for unknown); update_status_watcher removes the watcher when
     receiver_count reaches 0 after a send_if_modified. *)
  let watcher_removed_after_update ~receiver_count = receiver_count = 0

  (* loaded_statuses_for_threads: unknown ids are omitted from the
     map (filter_map), not defaulted -- unlike the singular read. *)
  let loaded_statuses entries ids =
    List.filter_map
      (fun id ->
        match List.assoc_opt id entries with
        | Some f -> Some (id, loaded_status f)
        | None -> None)
      ids
end

(* ================================================================= *)
(* Command_live: command_exec.rs                                     *)
(* ================================================================= *)

module Command_live = struct
  let exec_timeout_exit_code = 124
  let output_chunk_size_hint = 64 * 1024
  let control_channel_capacity = 32
  let io_drain_timeout_ms = 2_000 (* core::exec, verbatim *)
  let default_output_bytes_cap = 1024 * 1024 (* utils/pty, verbatim *)
  let first_generated_process_id = 1L (* AtomicI64::new(1), Relaxed *)

  type internal_process_id = Generated of int64 | Client of string

  (* error_repr: generated bare decimal; client JSON-quoted string
     (serde_json::to_string, Debug fallback). *)
  let error_repr = function
    | Generated id -> Int64.to_string id
    | Client id -> J.to_string (J.String id)

  let notification_process_id = function
    | Generated _ -> None
    | Client id -> Some id

  type session_kind = Active | Unsupported_windows_sandbox

  (* start validation order:
     1. no processId + (tty|streamStdin|streamStdoutStderr)
        -> invalid_request, before id generation;
     2. id generated (fetch_add) or client;
     3. windows-sandbox branch: streaming rejected, then custom
        outputBytesCap (!= Some(DEFAULT)) rejected -- note None is
        also rejected -- then duplicate check only for client ids,
        session inserted as UnsupportedWindowsSandbox, spawn
        execute_env, response/error, session removed;
     4. direct_command empty -> "command must not be empty";
     5. cwd absolutize failure -> "invalid command cwd: {err}";
     6. stream flags widened by tty; duplicate check + insert
        Active BEFORE spawn; spawn failure removes the session and
        returns internal_error "failed to spawn command: {err}";
     7. run task removes the session after run_command returns.
     Spawn kind: tty -> pty (size default), else streamStdin ->
     pipe, else pipe-no-stdin. *)
  type start_input = {
    has_process_id : bool;
    tty : bool;
    stream_stdin : bool;
    stream_stdout_stderr : bool;
    windows_sandbox : bool;
    output_bytes_cap : int option;
    duplicate : bool;
    command_empty : bool;
    cwd_error : string option;
  }

  type start_decision =
    | Start_error of R.error
    | Start_windows_sandbox_detached
    | Start_spawn of { spawn_kind : string; stream_stdin : bool;
                       stream_stdout_stderr : bool }

  let start_decision inp =
    if
      (not inp.has_process_id)
      && (inp.tty || inp.stream_stdin || inp.stream_stdout_stderr)
    then
      Start_error
        (R.invalid_request
           "command/exec tty or streaming requires a client-supplied processId")
    else if inp.windows_sandbox then
      if inp.tty || inp.stream_stdin || inp.stream_stdout_stderr then
        Start_error
          (R.invalid_request
             "streaming command/exec is not supported with windows sandbox")
      else if inp.output_bytes_cap <> Some default_output_bytes_cap then
        Start_error
          (R.invalid_request
             "custom outputBytesCap is not supported with windows sandbox")
      else if inp.has_process_id && inp.duplicate then
        Start_error
          (R.invalid_request "duplicate active command/exec process id: <id>")
      else Start_windows_sandbox_detached
    else if inp.command_empty then
      Start_error (R.invalid_request "command must not be empty")
    else
      match inp.cwd_error with
      | Some err ->
          Start_error (R.invalid_request ("invalid command cwd: " ^ err))
      | None ->
          if inp.duplicate then
            Start_error
              (R.invalid_request
                 "duplicate active command/exec process id: <id>")
          else
            Start_spawn
              { spawn_kind =
                  (if inp.tty then "pty"
                   else if inp.stream_stdin then "pipe"
                   else "pipe_no_stdin");
                stream_stdin = inp.tty || inp.stream_stdin;
                stream_stdout_stderr = inp.tty || inp.stream_stdout_stderr }

  let duplicate_error pid =
    R.invalid_request
      ("duplicate active command/exec process id: " ^ error_repr pid)

  let windows_exec_failed err =
    R.internal_error ("exec failed: " ^ err)

  let spawn_failed err = R.internal_error ("failed to spawn command: " ^ err)

  (* write validation: delta/close check (invalid_params) BEFORE
     base64 decode (invalid_params "invalid deltaBase64: {err}"),
     both before session lookup.  terminate/resize go straight to
     send_control; resize validates size inside send_control's
     argument evaluation -- terminal_size_from_protocol runs before
     the session lookup too. *)
  let write_validation ~has_delta ~close_stdin ~base64_ok =
    if (not has_delta) && not close_stdin then
      Error
        (R.invalid_params
           "command/exec/write requires deltaBase64 or closeStdin")
    else if has_delta && not base64_ok then
      Error (R.invalid_params "invalid deltaBase64: <err>")
    else Ok ()

  let terminal_size ~rows ~cols =
    if rows = 0 || cols = 0 then
      Error
        (R.invalid_params
           "command/exec size rows and cols must be greater than 0")
    else Ok (rows, cols)

  (* send_control: unknown -> invalid_request "no active
     command/exec for process id {repr}"; windows session ->
     invalid_request naming all three methods; channel send or
     response recv failure -> "command/exec {repr} is no longer
     running".  Session is cloned out from under the lock first. *)
  type control_target = No_session | Windows_session | Active_session

  let send_control_error target pid =
    match target with
    | No_session ->
        Some
          (R.invalid_request
             ("no active command/exec for process id " ^ error_repr pid))
    | Windows_session ->
        Some
          (R.invalid_request
             "command/exec/write, command/exec/terminate, and command/exec/resize are not supported for windows sandbox processes")
    | Active_session -> None

  let no_longer_running pid =
    R.invalid_request
      ("command/exec " ^ error_repr pid ^ " is no longer running")

  (* connection_closed: remove all of the connection's sessions
     under lock, then Terminate (no response channel) to each
     Active one; windows sessions silently dropped. *)
  let connection_closed_effects kinds =
    List.filter_map
      (function Active -> Some "terminate_no_response" | Unsupported_windows_sandbox -> None)
      kinds

  (* run_command select loop (unbiased tokio::select): control /
     expiration / exit.  Control channel closed -> control_open=
     false + request_terminate (loop continues).  Expiration fires
     once -> outcome stored + terminate.  Exit: TimedOut outcome
     overrides with 124, else exit code or -1.  After exit: drain
     timer IO_DRAIN_TIMEOUT_MS flips stdio_timeout, stdout/stderr
     handles awaited (panic -> default ""), timer aborted, response
     sent.  Started network proxy held for the task's lifetime. *)
  type run_event =
    | Control_write of { stream_stdin : bool; delta_nonempty : bool;
                         writer_open : bool; close_stdin : bool }
    | Control_resize of { resize_error : string option }
    | Control_terminate
    | Control_channel_closed
    | Expiration_timed_out
    | Expiration_other
    | Process_exit of int option

  type run_step =
    | Reply_ok
    | Reply_error of R.error
    | Terminate_requested
    | Continue_loop
    | Finish of int (* exit code *)

  let run_step ~expiration_timed_out = function
    | Control_write { stream_stdin; delta_nonempty; writer_open; close_stdin = _ } ->
        if not stream_stdin then
          Reply_error
            (R.invalid_request
               "stdin streaming is not enabled for this command/exec")
        else if delta_nonempty && not writer_open then
          Reply_error (R.invalid_request "stdin is already closed")
        else Reply_ok
    | Control_resize { resize_error } -> (
        match resize_error with
        | Some err ->
            Reply_error
              (R.invalid_request ("failed to resize PTY: " ^ err))
        | None -> Reply_ok)
    | Control_terminate -> Terminate_requested
    | Control_channel_closed -> Terminate_requested
    | Expiration_timed_out | Expiration_other -> Terminate_requested
    | Process_exit code ->
        Finish
          (if expiration_timed_out then exec_timeout_exit_code
           else match code with Some c -> c | None -> -1)

  (* spawn_process_output fold per stream: coalesce try_recv chunks
     while chunk < 64KiB hint (individual chunks <= 8KiB, overshoot
     acceptable); cap truncates the chunk and observed grows by the
     capped length only; cap_reached = observed == cap exactly;
     streaming+processId -> outputDelta notification (base64 of the
     capped chunk, awaited) and nothing buffered; non-streaming ->
     capped chunk appended to buffer; streaming without processId
     -> neither (dropped); break after cap_reached, on channel
     close, or on stdio-timeout watch.  Final buffer decoded with
     bytes_to_string_smart. *)
  type output_chunk_result = {
    capped_len : int;
    observed_after : int;
    cap_reached : bool;
    action : [ `Notify | `Buffer | `Drop ];
    break_after : bool;
  }

  let output_chunk ~cap ~observed ~chunk_len ~stream_output ~has_process_id =
    let capped_len, observed_after =
      match cap with
      | Some cap ->
          let n = min (saturating_sub cap observed) chunk_len in
          (n, observed + n)
      | None -> (chunk_len, observed)
    in
    let cap_reached = cap = Some observed_after in
    { capped_len; observed_after; cap_reached;
      action =
        (if stream_output && has_process_id then `Notify
         else if not stream_output then `Buffer
         else `Drop);
      break_after = cap_reached }

  let coalesce_more ~chunk_len ~next_available =
    chunk_len < output_chunk_size_hint && next_available

  let output_delta_wire ~process_id ~stream ~delta_base64 ~cap_reached =
    J.obj
      [ ("processId", J.str process_id); ("stream", J.str stream);
        ("deltaBase64", J.str delta_base64);
        ("capReached", J.bool cap_reached) ]

  let response_wire ~exit_code ~stdout ~stderr =
    J.obj
      [ ("exitCode", J.int exit_code); ("stdout", J.str stdout);
        ("stderr", J.str stderr) ]
end

(* ================================================================= *)
(* Config_live: config_manager_service.rs                            *)
(* ================================================================= *)

module Config_live = struct
  (* ConfigManagerError: Write{code,message} displays bare message;
     Io/Json/Toml/Anyhow display "{context}: {source}".
     write_error_code is Some only for Write. *)
  type manager_error =
    | Write of { code : string; message : string }
    | Context of { kind : string; context : string; source : string }

  let display_error = function
    | Write { message; _ } -> message
    | Context { context; source; _ } -> context ^ ": " ^ source

  let write_error_code = function
    | Write { code; _ } -> Some code
    | Context _ -> None

  let error_codes =
    [ "configLayerReadonly"; "configVersionConflict";
      "configRequirementReadonly"; "configValidationError";
      "userLayerNotFound" ]

  (* read: cwd absolutize ("failed to resolve config cwd to an
     absolute path"), layers ("failed to read configuration
     layers"), then response shaping: effective ConfigToml
     ("invalid configuration"), apps from layer stack overwrite,
     requirements apply_exact, allow_login_shell get_or_insert(true),
     serialize ("failed to serialize configuration"), deserialize
     into ApiConfig ("failed to deserialize configuration").
     Origins: excludeOrigins=true -> empty map; else origins with
     exact-requirement paths filtered out, apps.* replaced by apps
     origins, packaged-defaults origins dropped.  Layers:
     includeLayers -> high-to-low minus packaged defaults.
     OTEL exporter headers redacted in effective config AND every
     included layer, after shaping. *)
  let read_contexts =
    [ "failed to resolve config cwd to an absolute path";
      "failed to read configuration layers"; "invalid configuration";
      "failed to serialize configuration";
      "failed to deserialize configuration" ]

  let origins_kept ~exclude_origins ~path ~exact_requirement ~packaged =
    (not exclude_origins) && (not exact_requirement) && (not packaged)
    && not (starts_with "apps." path)

  (* read_requirements: thread-agnostic layers (no cwd/project);
     empty requirements -> None. *)
  let requirements_response ~is_empty = if is_empty then None else Some ()

  (* parse_key_path exact: trim-empty rejected; quoted segment only
     when segment empty and not already quoted; backslash escapes
     only inside quotes (any escaped char literal); dot splits only
     unquoted; quote elsewhere invalid; bare segments permissive
     (sample@catalog valid); empty segment / unterminated quote /
     unterminated escape wordings verbatim. *)
  let parse_key_path path : (string list, string) result =
    if trim path = "" then Error "keyPath must not be empty"
    else
      let n = String.length path in
      let rec go i segment quoted acc =
        if i >= n then
          if quoted then Error "unterminated quoted keyPath segment"
          else if segment = "" then Error "keyPath segments must not be empty"
          else Ok (List.rev (segment :: acc))
        else
          match path.[i] with
          | '"' when segment = "" && not quoted -> go (i + 1) segment true acc
          | '"' when quoted -> go (i + 1) segment false acc
          | '\\' when quoted ->
              if i + 1 >= n then Error "unterminated escape in keyPath"
              else
                go (i + 2) (segment ^ String.make 1 path.[i + 1]) quoted acc
          | '.' when not quoted ->
              if segment = "" then Error "keyPath segments must not be empty"
              else go (i + 1) "" quoted (segment :: acc)
          | '"' -> Error "invalid quoted keyPath segment"
          | c -> go (i + 1) (segment ^ String.make 1 c) quoted acc
      in
      go 0 "" false []

  (* writable_key_path: parse error -> ConfigValidationError with
     the parse message; exact requirement -> ConfigRequirement-
     Readonly "`{field}` is managed by requirements and cannot be
     changed". *)
  let requirement_readonly field =
    Write
      { code = "configRequirementReadonly";
        message =
          "`" ^ field ^ "` is managed by requirements and cannot be changed" }

  (* apply_edits guard order: user path resolve, provided path
     absolutize (same context string), paths_match else
     ConfigLayerReadonly "Only writes to the user config are
     allowed"; strict writes set editing_user_config so a denied
     setting can be repaired; layers load ("failed to load
     configuration"); missing user layer -> create empty (symlink
     resolve, read existing / write empty atomically on NotFound);
     expected_version mismatch -> ConfigVersionConflict verbatim;
     only then persist. *)
  let version_conflict =
    Write
      { code = "configVersionConflict";
        message =
          "Configuration was modified since last read. Fetch latest version and retry." }

  let only_user_config =
    Write
      { code = "configLayerReadonly";
        message = "Only writes to the user config are allowed" }

  let create_empty_contexts =
    [ "failed to resolve user config path";
      "failed to parse existing user config.toml";
      "failed to read user config.toml";
      "config persistence task panicked";
      "failed to create empty user config.toml" ]

  (* Per-edit order in persist_user_edits:
     writable_key_path; shell-env filter pattern segment rewrite
     when value null or Upsert; non-null model_provider selection
     check / legacy profile / profiles rejection; network_proxy
     null-preserve (broker settings present in user, or absent in
     user layer but present effective -> parsed as Boolean(false)
     instead of delete); parse_value (null -> None/delete, invalid
     -> "invalid value: {err}"); shell-env Upsert validation
     ("Invalid configuration: {err}"); structured-feature toggle
     field detection; written_features collection; credential
     provider edits; toggle field appended to segments.
     After loop: credential remapping edits; hooks.state
     trusted_hash "decl/content" split into trusted_hash +
     trusted_content_hash edits; feature-policy filter (strict or
     written -> "The host does not allow `features.{key}`.");
     validate_config; deserialize candidate; feature requirements
     on explicit written subset; with_user_config; effective
     validate + remapping validate; persist edits if non-empty
     ("failed to persist config.toml"); first overridden edit ->
     status OkOverridden else Ok; version from updated user layer
     else UserLayerNotFound. *)
  let legacy_profile_error =
    "`profile` is a legacy config selector and can no longer be written; use `--profile <name>` with `<name>.config.toml` instead"

  let legacy_profiles_error =
    "`profiles` contains legacy config profile tables and can no longer be written; use `--profile <name>` with `<name>.config.toml` instead"

  let host_disallows_feature key =
    "The host does not allow `features." ^ key ^ "`."

  let validate_untrusted =
    "approval_policy = \"untrusted\" is no longer supported; remove this setting"

  let network_proxy_preserve ~value_null ~structured ~last_is_network_proxy
      ~broker_in_user ~broker_in_user_layer ~broker_in_effective =
    value_null && structured && last_is_network_proxy
    && (broker_in_user
        || ((not broker_in_user_layer) && broker_in_effective))

  let hooks_trusted_hash_split hash =
    match String.index_opt hash '/' with
    | None -> None
    | Some i ->
        Some
          ( String.sub hash 0 i,
            String.sub hash (i + 1) (String.length hash - i - 1) )

  (* apply_merge over a JSON-shaped TOML model: null -> clear_path
     (missing parent -> Ok(false), non-table parent -> Ok(false),
     remove reports presence); structured-feature preservation or
     Upsert into credential-providers / shell-env representation
     switch / table-into-table -> sparse overlay deep merge;
     otherwise parents created as tables, non-table parent replaced
     by a table, changed = existing <> value. *)
  let rec value_at_path root segments =
    match (root, segments) with
    | v, [] -> Some v
    | J.Object fields, seg :: rest -> (
        match List.assoc_opt seg fields with
        | Some v -> value_at_path v rest
        | None -> None)
    | J.Array items, seg :: rest -> (
        match int_of_string_opt seg with
        | Some idx when idx >= 0 && idx < List.length items ->
            value_at_path (List.nth items idx) rest
        | _ -> None)
    | _ -> None

  let rec sparse_overlay segments value =
    match segments with
    | [] -> value
    | seg :: rest -> J.Object [ (seg, sparse_overlay rest value) ]

  let rec deep_merge root overlay =
    match (root, overlay) with
    | J.Object a, J.Object b ->
        J.Object
          (List.fold_left
             (fun acc (k, v) ->
               match List.assoc_opt k acc with
               | Some existing -> assoc_replace k (deep_merge existing v) acc
               | None -> acc @ [ (k, v) ])
             a b)
    | _, overlay -> overlay

  let structured_feature_depth segments ~is_structured =
    let depth =
      match segments with
      | "profiles" :: _ :: _ :: _ :: _ -> Some 4
      | _ :: _ :: _ -> Some 2
      | _ -> None
    in
    match depth with
    | Some d ->
        let prefix = List.filteri (fun i _ -> i < d) segments in
        if is_structured prefix then Some d else None
    | None -> None

  let credential_providers_path = function
    | "features" :: "network_proxy" :: "credentials" :: _ -> true
    | _ -> false

  (* override_message per layer source, verbatim shapes. *)
  type layer_source =
    | Packaged_defaults of string
    | Mdm of string
    | System of string
    | Enterprise_managed of string
    | Project of string
    | Session_flags
    | User of string
    | Legacy_file of string
    | Legacy_mdm

  let config_toml_file = "config.toml" (* CONFIG_TOML_FILE *)

  let override_message = function
    | Packaged_defaults file -> "Overridden by packaged defaults: " ^ file
    | Mdm domain -> "Overridden by managed policy (MDM): " ^ domain
    | System file -> "Overridden by managed config (system): " ^ file
    | Enterprise_managed name ->
        "Overridden by enterprise-managed config: " ^ name
    | Project folder ->
        "Overridden by project config: " ^ folder ^ "/" ^ config_toml_file
    | Session_flags -> "Overridden by session flags"
    | User file -> "Overridden by user config: " ^ file
    | Legacy_file file ->
        "Overridden by legacy managed_config.toml: " ^ file
    | Legacy_mdm -> "Overridden by legacy managed configuration from MDM"

  (* compute_override_metadata: no user layer -> None; user value
     present and equal effective -> None; both absent -> None;
     overriding layer precedence <= user precedence -> None; OTEL
     paths redact the whole otel table before extracting, missing
     extraction -> Null effective_value.  first_overridden_edit
     scans edits in order, first hit wins. *)
  let override_decision ~has_user_layer ~user_value ~effective_value
      ~overriding_precedence ~user_precedence =
    if not has_user_layer then `None
    else if user_value <> None && user_value = effective_value then `None
    else if user_value = None && effective_value = None then `None
    else if overriding_precedence <= user_precedence then `None
    else `Overridden

  (* find_effective_layer: credential-provider paths merge low-to-
     high tracking origin when a layer writes the path or changes
     the merged value; other paths scan high-to-low for semantic
     presence, else shell-env representation mismatch also counts
     as the effective layer. *)
  let find_layer_strategy segments =
    if credential_providers_path segments then `Merge_low_to_high
    else `Scan_high_to_low

  (* prepare_provider_config: selection check first; required ==
     provider -> no model_provider edit; required <> provider ->
     ConfigRequirementReadonly verbatim; settings become
     model_providers.{id}.{key} Replace edits after the selection
     edit; preview against user path.  commit: batch_write with
     reload_user_config=false + expected_version; overridden ->
     ConfigLayerReadonly with the overridden message. *)
  let provider_required_error provider required =
    "Cannot select `" ^ provider
    ^ "` because requirements set `model_provider` to `" ^ required ^ "`."

  let provider_edit_keys provider settings =
    List.map (fun k -> "model_providers." ^ provider ^ "." ^ k) settings

  (* toml_value_to_item: tables become explicit (implicit=false)
     toml_edit tables recursively; nested tables inside values
     become inline tables. *)
  let toml_item_kind = function
    | J.Object _ -> "table_explicit"
    | J.Array _ -> "array"
    | _ -> "value"
end

(* ================================================================= *)
(* Workers_live: turn_cost_worker + thread_sample + fs_watch + fuzzy *)
(* ================================================================= *)

module Workers_live = struct
  (* ---- turn_cost_worker.rs ---- *)
  let poll_interval_secs = 150
  let request_timeout_secs = 15
  let observation_channel_capacity = 16_384
  let max_tracked_turns = 4_096
  let max_query_turns = 100
  let max_tracked_responses_per_turn = 4_096
  let max_stalled_poll_attempts = 5

  (* spawn gate: no OTLP log AND no OTLP metrics exporter -> None;
     amazon bedrock -> None regardless.  Backend: openai provider
     -> OpenAi(auth_manager), else ModelProvider. *)
  let turn_cost_spawn ~otel_log_otlp ~otel_metrics_otlp ~is_bedrock ~is_openai =
    if (not (otel_log_otlp || otel_metrics_otlp)) || is_bedrock then `None
    else if is_openai then `Open_ai
    else `Model_provider

  (* observe_event gates, in order: provider mismatch -> drop;
     OpenAI backend with no cached auth -> drop; auth neither
     api-key nor chatgpt -> drop; event kind TurnStarted /
     RawResponseCompleted / TurnComplete / TurnAborted only;
     try_send, full channel silently drops. *)
  type cost_event = Started | Response_completed | Finished of bool | Other

  let observe_decision ~provider_matches ~backend_openai ~auth_cached
      ~auth_api_key ~auth_chatgpt event =
    if not provider_matches then `Drop
    else if backend_openai && not auth_cached then `Drop
    else if backend_openai && not (auth_api_key || auth_chatgpt) then `Drop
    else match event with Other -> `Drop | _ -> `Try_send

  (* record_observation: Started inserts only below cap and only
     if absent (or_insert keeps first telemetry); ResponseCompleted
     only while Running, hitting the per-turn response cap removes
     the whole entry; Finished only from Running, sets status +
     next_poll=now. *)
  type cost_status = Running | Completed | Interrupted

  let record_started ~tracked ~already_present =
    tracked < max_tracked_turns && not already_present

  let record_response ~status ~expected_count =
    if status <> Running then `Ignore
    else if expected_count >= max_tracked_responses_per_turn then `Remove_entry
    else `Insert

  (* probe_backend classification: Ok(Some) Ready; Ok(None) ->
     AwaitingAuthChange (OpenAI) / Disabled (provider); 401|403
     OpenAI -> AwaitingAuthChange; 401|403|429 -> RetryProbe;
     other 4xx -> Disabled; 5xx/none/timeout -> RetryProbe.
     Probe uses one fresh UUIDv4 turn id. *)
  type availability = Awaiting_auth_change | Retry_probe | Ready | Disabled

  let probe_classify ~backend_openai ~outcome =
    match outcome with
    | `Some -> Ready
    | `None -> if backend_openai then Awaiting_auth_change else Disabled
    | `Timeout -> Retry_probe
    | `Status s ->
        if (s = 401 || s = 403) && backend_openai then Awaiting_auth_change
        else if s = 401 || s = 403 || s = 429 then Retry_probe
        else if s >= 400 && s <= 499 then Disabled
        else Retry_probe

  (* run loop biased select: shutdown > auth-change > observation >
     ticker.  Auth change clears turns + drains receiver + reprobes
     (best-effort telemetry); channel close breaks.  Observations
     recorded only in Ready|RetryProbe.  Ticker: Ready polls due,
     RetryProbe reprobes, Awaiting/Disabled idle.  First ticker
     tick consumed immediately (interval). *)
  let cost_loop_order =
    [ "shutdown"; "auth_change_clear_and_reprobe"; "observation";
      "ticker_poll_or_reprobe" ]

  (* poll_due: non-Running and next_poll <= now, take 100 in map
     iteration order.  poll_entries: timeout/error -> warn + retry
     all; Ok(None) -> return silently (no retry!); missing cost ->
     retry that entry.  process: not Priced -> retry; missing
     total_usd or response count (responses.len else event_count)
     -> retry; count < expected -> retry; else remove + record
     with model override when present.  retry: attempt+1, >=5 ->
     warn + drop, else next_poll = now + 150s. *)
  let poll_due ~status ~due = status <> Running && due

  let retry_decision ~attempt_count =
    let n = attempt_count + 1 in
    if n >= max_stalled_poll_attempts then `Drop_after_warn
    else `Retry_at_poll_interval

  let process_cost_decision ~priced ~has_total ~response_count ~expected =
    if not priced then `Retry
    else
      match (has_total, response_count) with
      | false, _ | _, None -> `Retry
      | true, Some count -> if count < expected then `Retry else `Record

  (* query gates: OpenAI chatgpt -> chatgpt path; non-api-key ->
     None; provider gateway-oauth openai-delivery -> None
     (redirect credential forwarding); requires_openai_auth with
     missing/non-api-key auth -> None; endpoint path verbatim. *)
  let turn_costs_path = "analytics/codex/turn-costs"

  (* ---- thread_sample.rs ---- *)
  let sample_timeout_secs = 30
  let sample_max_output_bytes = 64 * 1024
  let sample_delta_channel_buffer = 16

  (* THREAD_SNAPSHOT_NOTE verbatim (curly apostrophe in source). *)
  let thread_snapshot_note =
    "\nThis snapshot is a copy of the source thread\xe2\x80\x99s history taken while its turn was still running. Making the copy did not stop the source turn. A tool call that was pending at capture may appear as \"aborted\" in this copy.\n"

  (* generate_sample: nonblank expectedTurnId+prompt checked before
     spawn; delta channel only when stream; task under rpc_gate +
     originator scope; request owns delta delivery (queued before
     final reply, stops on timeout/cancel); receiver closed ->
     internal "sample task stopped"; deadline -> "sample timed
     out". *)
  let sample_admission ~expected_turn_id ~prompt =
    if trim expected_turn_id = "" || trim prompt = "" then
      Error
        (R.invalid_request
           "thread/sample requires a nonblank expectedTurnId and prompt")
    else Ok ()

  (* run guard order: running source without allow_in_progress ->
     "sample source must be idle"; ephemeral or non-root ->
     "sample source must be a persistent root thread"; flush
     rollout (internal on error); load history (invalid_request on
     error); latest-turn check by history mode (legacy scan vs
     paginated list_turns page_size=1 desc) -> wording depends on
     allow_in_progress; fork options (internal); ephemeral=true;
     in-progress disables agent_interrupt_message; ReasoningEffort-
     Override feature enable (invalid on error); InterruptOnCancel
     only when param present; AutoCompactionDisabled always;
     McpServersDisabled only disable_mcp && responses_lite &&
     AdditionalTools in history; SampleThread marker; effort kept
     only supports_reasoning_effort_updates && openai provider;
     session_source Custom("thread_sample"), thread_source param
     or Feature("thread_sample"); cancelled/deadline rechecked
     before fork; fork Interrupted snapshot, rollout_path None,
     "sample fork failed: {err}"; capture registered by fork id;
     restore settings; start_turn_if_idle must be Started else
     "sample turn was not admitted"; biased select receiver >
     next_event; TurnComplete -> error message or "sample
     completed without a response"; aborted/shutdown -> "sample
     turn stopped"; any approval/user-input/dynamic/elicitation
     request -> "sample turn requires client interaction";
     cancel/timeout biased over sample; cleanup shutdown_and_wait
     + remove_thread_if_matches + capture removal always; result
     error wins over cleanup error; source history_version change
     (non-in-progress only) -> invalid "sample source changed";
     source_turn_id stamped last. *)
  let sample_errors =
    [ "sample source must be idle";
      "sample source must be a persistent root thread";
      "sample source turn must be the latest turn";
      "sample source turn must be the latest finished turn";
      "sample canceled"; "sample timed out"; "sample task stopped";
      "sample turn was not admitted";
      "sample completed without a response"; "sample turn stopped";
      "sample turn requires client interaction";
      "sample source changed"; "sample request stopped";
      "sample output exceeds limit";
      "sample stream ended before completion" ]

  let sample_latest_error ~allow_in_progress =
    if allow_in_progress then "sample source turn must be the latest turn"
    else "sample source turn must be the latest finished turn"

  let sample_mcp_disabled ~disable_mcp ~responses_lite ~has_additional_tools =
    disable_mcp && responses_lite && has_additional_tools

  let sample_effort_kept ~supports_updates ~is_openai =
    supports_updates && is_openai

  (* collect_response fold: OutputItemAdded resets streamed_item;
     assistant non-commentary message added (streaming+text_only)
     opens streaming with its OutputText as first delta;
     OutputTextDelta only while streaming an item; commentary done
     ignored; assistant done appends OutputText (cap check per
     part, saturating), non-text part clears text_only, tail delta
     = done text minus streamed prefix when text_only; reasoning
     done ignored; other done / tool-call added clears text_only;
     Completed returns text only when text_only && non-blank, with
     usage fields; streamed bytes cap checked after each delta;
     stream end without Completed -> internal error.  Interceptor
     then pends forever (owner cleanup), single-shot sender take. *)
  type collect_state = {
    text : string;
    text_only : bool;
    streamed_item : string option;
    streamed_bytes : int;
  }

  let collect_init =
    { text = ""; text_only = true; streamed_item = None; streamed_bytes = 0 }

  let collect_append st part =
    if String.length st.text + String.length part > sample_max_output_bytes
    then Error (R.internal_error "sample output exceeds limit")
    else Ok { st with text = st.text ^ part }

  let collect_delta st delta =
    let streamed_bytes = st.streamed_bytes + String.length delta in
    if streamed_bytes > sample_max_output_bytes then
      Error (R.internal_error "sample output exceeds limit")
    else
      Ok
        { st with
          streamed_bytes;
          streamed_item =
            (match st.streamed_item with
             | Some item -> Some (item ^ delta)
             | None -> None) }

  let collect_final_text st =
    if st.text_only && trim st.text <> "" then Some st.text else None

  (* ---- fs_watch.rs ---- *)
  let fs_changed_debounce_ms = 200

  (* watch: subscriber+registration (recursive=false) created
     BEFORE duplicate check, so a duplicate error drops them;
     key = (connection, watchId); task debounces 200ms, biased
     terminate > event, paths joined onto watch root, sorted,
     empty changed set sends nothing, notification awaited.
     unwatch: missing entry still Ok; present waits for task to
     drop the done sender (no notification after response).
     connection_closed extracts that connection's entries only.
     Watcher construction failure -> noop fallback + warn. *)
  let fs_watch_duplicate watch_id =
    R.invalid_request ("watchId already exists: " ^ watch_id)

  let fs_watcher_fallback_warn err =
    "filesystem watch manager falling back to noop core watcher: " ^ err

  let fs_changed_paths ~root paths =
    paths
    |> List.map (fun p -> root ^ "/" ^ p)
    |> List.sort String.compare

  (* ---- fuzzy_file_search.rs ---- *)
  let fuzzy_match_limit = 50
  let fuzzy_max_threads = 12

  (* run: empty roots -> [] without spawning; threads =
     min(parallelism or 1, 12) max 1; grapheme index unit;
     worker pre-checks cancel/disconnect before searching;
     disconnect biased over worker, sets cancel flag, returns [];
     search error -> warn "fuzzy-file-search failed: {err}" + [];
     results lossy strings, file_name default "", sorted score
     desc then path asc.  Session: update_query no-op when
     canceled, latest_query stored before session update; Drop
     sets canceled; reporter drops canceled/stale-query snapshots,
     empty query -> files [] but notification still sent;
     completed notification unless canceled. *)
  let fuzzy_threads ~parallelism =
    let cores = match parallelism with Some n -> n | None -> 1 in
    max 1 (min cores fuzzy_max_threads)

  let fuzzy_sort results =
    List.sort
      (fun (score_a, path_a) (score_b, path_b) ->
        if score_a <> score_b then compare score_b score_a
        else String.compare path_a path_b)
      results

  let fuzzy_snapshot_decision ~canceled ~snapshot_query ~latest_query =
    if canceled then `Drop
    else if snapshot_query <> latest_query then `Drop_stale
    else if latest_query = "" then `Notify_empty_files
    else `Notify_files
end

(* ================================================================= *)
(* Root_wiring16: cli AppServer arm vs occx bin/main at e3ab8830     *)
(* ================================================================= *)

module Root_wiring16 = struct
  (* AppServerCommand fields in clap declaration order. *)
  let upstream_fields =
    [ "server_startup (flatten ServerStartupOptions)";
      "startup_config (flatten StartupConfigArgs)";
      "cloud_skills_snapshot --cloud-skills-snapshot PATH";
      "subcommand (daemon|proxy|generate-ts|generate-json-schema|generate-internal-json-schema)";
      "code_mode_host (flatten AppServerCodeModeHostArgs)";
      "strict_config --strict-config";
      "listen --listen URL (default stdio://)";
      "stdio --stdio conflicts_with listen";
      "remote_control --remote-control (hide)";
      "managed_daemon --managed-daemon (hide)";
      "plugin_mcp_launch (flatten PluginMcpLaunchArgs)";
      "analytics_default_enabled --analytics-default-enabled";
      "auth (flatten WebsocketAuthArgs)" ]

  let daemon_subcommands =
    [ "bootstrap --remote-control"; "start"; "restart";
      "update --from-cli -y/--yes(requires from_cli)";
      "enable-remote-control"; "disable-remote-control"; "stop";
      "version"; "pid-update-loop --check-package-ownership(hide) --restore-release(hide)" ]

  (* Arm guard order (1385..): destructure; log_dir_requested;
     strict = app-server || root; subcommand + non-default server
     startup -> ensure error verbatim; server_startup.apply into
     root overrides (legacy warnings collected); strict-config
     subcommand rejection; remote-mode subcommand rejection;
     startup-config modes require no subcommand, print + return;
     server_validation error only after startup-config branch.
     Direct launch: stdio flag wins over listen value (clap
     conflicts_with makes both-set a parse error upstream);
     auth try_into_settings; managed_daemon + unix transport ->
     maintain_stderr_log (result ignored); runtime_options
     assembled; run_main_with_transport_options(session_source
     VSCode); Forced -> process::exit(0). *)
  let guard_order =
    [ "destructure"; "log_dir_requested"; "strict_or_root";
      "subcommand_server_startup_ensure"; "server_startup_apply";
      "reject_strict_for_subcommand"; "reject_remote_for_subcommand";
      "startup_config_modes"; "server_validation";
      "match_subcommand" ]

  let server_startup_ensure_error =
    "server startup flags require a direct `codex app-server` launch. For a managed daemon, set these options in config.toml."

  let startup_config_ensure_error =
    "startup configuration modes cannot run a subcommand"

  let strict_reject subcommand =
    "`--strict-config` is not supported for `codex " ^ subcommand ^ "`"

  (* app_server_subcommand_name table (also the strict/remote
     rejection name); None -> "app-server". *)
  let subcommand_names =
    [ (None, "app-server");
      (Some "daemon-bootstrap", "app-server daemon bootstrap");
      (Some "daemon-start", "app-server daemon start");
      (Some "daemon-restart", "app-server daemon restart");
      (Some "daemon-update", "app-server daemon update");
      (Some "daemon-enable", "app-server daemon enable-remote-control");
      (Some "daemon-disable", "app-server daemon disable-remote-control");
      (Some "daemon-stop", "app-server daemon stop");
      (Some "daemon-version", "app-server daemon version");
      (Some "daemon-pid", "app-server daemon pid-update-loop");
      (Some "proxy", "app-server proxy");
      (Some "generate-ts", "app-server generate-ts");
      (Some "generate-json", "app-server generate-json-schema");
      (Some "generate-internal", "app-server generate-internal-json-schema") ]

  (* remote_control_startup_mode match: flag beats disabled env. *)
  let remote_startup_mode ~remote_control ~disabled_env =
    match (remote_control, disabled_env) with
    | true, _ -> "EnabledEphemeral"
    | false, true -> "DisabledEphemeral"
    | false, false -> "ResolvePersisted"

  let runtime_option_fields =
    [ "log_dir_requested"; "legacy_option_warnings";
      "cloud_skills_snapshot"; "code_mode_host_transport";
      "managed_daemon"; "plugin_mcp_launch";
      "remote_control_startup_mode"; "..Default::default()" ]

  (* Daemon start/restart feature-override extraction: parse root
     overrides, cli layer, features table into BTreeMap (sorted);
     imagegenext skipped when image_generation present (alias
     precedence); table value reads its toggle field, missing ->
     silently skipped; unknown feature -> "daemon {action}
     requires a boolean feature toggle: {name}"; non-bool ->
     "daemon {action} requires a boolean enablement for
     features.{name}"; keyed by canonical feature key.
     Update arms: from_cli -> confirm_install(yes) + telemetry
     "this_cli"; pid-update-loop check_package_ownership -> early
     Ok(None) before config load; plain update/pid loop load
     config + EmbeddedNetworkPolicy, telemetry "public_stable".
     Proxy: --sock else control socket under CODEX_HOME.
     Generate arms pass experimental through; internal has no
     experimental flag.  Daemon/remote outputs print JSON line. *)
  let feature_override_decision ~name ~has_image_generation ~is_table
      ~toggle_present ~known_feature ~is_bool =
    if name = "imagegenext" && has_image_generation then `Skip_alias
    else if is_table && not toggle_present then `Skip_silent
    else if not known_feature then `Error_unknown_toggle
    else if not is_bool then `Error_non_bool
    else `Insert_canonical_key

  let daemon_feature_errors action name =
    ( "daemon " ^ action ^ " requires a boolean feature toggle: " ^ name,
      "daemon " ^ action ^ " requires a boolean enablement for features."
      ^ name )

  let parse_socket_path_error raw err =
    "failed to resolve socket path `" ^ raw ^ "`: " ^ err

  (* occx bin/main audit at e3ab8830 (read-only): dispatch matches
     exactly ["codex";"app-server"] -> run_app_server; every
     app-server subcommand path falls into the generic
     parsed-and-config-loaded exit-1 arm.  run_app_server order:
     load_config first, CODEX_HOME, cwd flag or getcwd, MCP input
     mapping (19 fields, approval mode stringified), run_entry
     with default_entry_options overridden in 7 fields, fatal on
     Error.  Deltas vs upstream, pinned: *)
  type wiring_row = {
    field : string;
    upstream : string;
    occx : string;
    delta : bool;
  }

  let wiring_rows =
    [ { field = "dispatch"; upstream = "AppServer arm + 5 subcommands (13 leaf arms)";
        occx = "[codex;app-server] only, subcommands exit 1 generic";
        delta = true };
      { field = "config_load"; upstream = "inside run_main after guards; overrides passed raw";
        occx = "load_config before run_entry, resolved model/provider/mcp extracted";
        delta = true };
      { field = "listen_stdio"; upstream = "--stdio conflicts_with --listen (parse error)";
        occx = "stdio flag silently wins over listen value";
        delta = true };
      { field = "strict_config"; upstream = "app-server||root, subcommand rejection";
        occx = "not plumbed into run_entry";
        delta = true };
      { field = "remote_control"; upstream = "flag/env/persisted startup mode";
        occx = "absent";
        delta = true };
      { field = "managed_daemon"; upstream = "stderr-log maintenance on unix transport";
        occx = "absent";
        delta = true };
      { field = "analytics_default"; upstream = "--analytics-default-enabled";
        occx = "absent (config only)";
        delta = true };
      { field = "websocket_auth"; upstream = "WebsocketAuthArgs -> settings";
        occx = "absent";
        delta = true };
      { field = "cloud_skills_snapshot"; upstream = "runtime option path";
        occx = "absent";
        delta = true };
      { field = "code_mode_host/plugin_mcp_launch"; upstream = "flattened arg groups";
        occx = "absent";
        delta = true };
      { field = "server_startup/startup_config"; upstream = "flattened groups + print modes";
        occx = "absent";
        delta = true };
      { field = "core_hook"; upstream = "real core thread/turn submission";
        occx = "mock_core_hook echo";
        delta = true };
      { field = "resolved_config/model_catalog"; upstream = "live config + catalog";
        occx = "default_entry_options None/[] (unwired)";
        delta = true };
      { field = "approval/sandbox tail"; upstream = "from resolved config";
        occx = "defaults on-request/user/workspace-write";
        delta = true };
      { field = "forced_exit"; upstream = "AppServerExit::Forced -> exit(0)";
        occx = "Ok () return / fatal on Error";
        delta = true };
      { field = "mcp_servers"; upstream = "config mcp_servers into registry";
        occx = "mapped 19-field input, connect in make_session";
        delta = false };
      { field = "codex_home/cwd"; upstream = "find_codex_home + config cwd";
        occx = "find_codex_home + --cwd/getcwd";
        delta = false } ]

  let delta_count =
    List.length (List.filter (fun r -> r.delta) wiring_rows)

  let integrator_checklist =
    [ "route app-server subcommand paths before generic exit-1 arm";
      "enforce stdio/listen conflict at parse layer";
      "plumb strict/remote/managed/analytics/auth/startup options";
      "replace mock_core_hook with core adapter";
      "wire resolved_config + model_catalog + approval/sandbox tail";
      "map Forced exit to exit(0)"; "daemon/proxy/generate arms" ]
end

(* ================================================================= *)
(* Crate_goldens16: measured at 52baeae this round                   *)
(* ================================================================= *)

module Crate_goldens16 = struct
  (* (crate, rs files, rs lines, .snap, #[tokio::test], #[test]) *)
  let crate_table =
    [ ("app-server", 436, 243372, 5, 1668, 163);
      ("app-server-protocol", 98, 43925, 0, 0, 394);
      ("app-server-transport", 37, 19692, 0, 121, 49);
      ("app-server-daemon", 37, 13379, 0, 80, 25);
      ("app-server-client", 36, 14468, 0, 71, 34);
      ("app-server-remote-client", 6, 1923, 0, 2, 5);
      ("app-server-test-client", 9, 3939, 0, 0, 5);
      ("codex-mcp", 73, 36538, 1, 164, 145);
      ("websocket-auth", 2, 769, 0, 0, 14) ]

  let totals =
    List.fold_left
      (fun (rs, lines, snap, tokio, test) (_, r, l, s, t, u) ->
        (rs + r, lines + l, snap + s, tokio + t, test + u))
      (0, 0, 0, 0, 0) crate_table

  (* Complete .snap inventory in scope (6), CONTRACT s7 class:
     recorded-history / resume / sample snapshots are suite
     goldens (class a/c hybrid, differential vs oracle deferred);
     the codex-mcp one is a unit Display golden. *)
  let snapshots =
    [ "app-server/tests/suite/v2/snapshots/all__suite__v2__guardian_v2__v3_sync__recorded_v3_review_request_history.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_resume__account_tests__thread_resume_account_mismatch.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_resume__model_written_goal_as_untrusted_tool_output.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_sample__sample_compacted_parent_with_pending_tool_call.snap";
      "app-server/tests/suite/v2/snapshots/all__suite__v2__thread_sample__sample_inherits_parent_context.snap";
      "codex-mcp/src/snapshots/codex_mcp__connection_manager__tests__mcp_init_error_display_quotes_server_names.snap" ]

  (* insta semantics: header --- key: value --- (source/expression/
     assertion_line), body compared after redactions; INSTA_UPDATE
     modes auto/always/new/no/force; naming crate__module__test
     with suite path flattened by __.  Registered, not run. *)
  let insta_update_modes = [ "auto"; "always"; "new"; "no"; "force" ]

  let insta_header_keys = [ "source"; "expression"; "assertion_line" ]

  let parse_insta_header lines =
    match lines with
    | "---" :: rest ->
        let rec go acc = function
          | "---" :: body -> (List.rev acc, body)
          | line :: tl -> (
              match String.index_opt line ':' with
              | Some i ->
                  go
                    (( trim (String.sub line 0 i),
                       trim
                         (String.sub line (i + 1)
                            (String.length line - i - 1)) )
                     :: acc)
                    tl
              | None -> go acc tl)
          | [] -> (List.rev acc, [])
        in
        go [] rest
    | _ -> ([], lines)

  (* Schema goldens carried from rounds 9/12: 335 committed stable
     documents + 2 precomputed archives; not re-measured here. *)
  let schema_documents = 335
  let precomputed_archives = 2
end

(* ================================================================= *)
(* Precision16: constants, embedded table, ordering corners          *)
(* ================================================================= *)

module Precision16 = struct
  let constants =
    [ ("command_exec.EXEC_TIMEOUT_EXIT_CODE", "124");
      ("command_exec.OUTPUT_CHUNK_SIZE_HINT", "65536");
      ("command_exec.control_channel", "32");
      ("core.exec.IO_DRAIN_TIMEOUT_MS", "2000");
      ("pty.DEFAULT_OUTPUT_BYTES_CAP", "1048576");
      ("command_exec.first_generated_id", "1");
      ("turn_cost.POLL_INTERVAL_SECS", "150");
      ("turn_cost.REQUEST_TIMEOUT_SECS", "15");
      ("turn_cost.OBSERVATION_CHANNEL_CAPACITY", "16384");
      ("turn_cost.MAX_TRACKED_TURNS", "4096");
      ("turn_cost.MAX_QUERY_TURNS", "100");
      ("turn_cost.MAX_TRACKED_RESPONSES_PER_TURN", "4096");
      ("turn_cost.MAX_STALLED_POLL_ATTEMPTS", "5");
      ("thread_sample.SAMPLE_TIMEOUT_SECS", "30");
      ("thread_sample.MAX_OUTPUT_BYTES", "65536");
      ("thread_sample.delta_channel", "16");
      ("fs_watch.DEBOUNCE_MS", "200");
      ("fuzzy.MATCH_LIMIT", "50"); ("fuzzy.MAX_THREADS", "12");
      ("transport.CHANNEL_CAPACITY", "128");
      ("transport.WEBSOCKET_OUTBOUND_CHANNEL_CAPACITY", "32768");
      ("in_process.SHUTDOWN_TIMEOUT_SECS", "5");
      ("in_process.SHUTDOWN_ACK_TIMEOUT_SECS", "35");
      ("in_process.CONNECTION_ID", "0") ]

  (* Embedded constants/endpoints/env names in the transcribed
     scope, copied verbatim (copy-first rule).  No credential
     value exists in this surface; auth material is read from
     config/env/auth.json at runtime upstream. *)
  let embedded_constants =
    [ ("in_process_bootstrap.default_chatgpt_base_url",
       "https://chatgpt.com/backend-api/");
      ("turn_cost.provider_endpoint_path", "analytics/codex/turn-costs");
      ("thread_sample.session_source_custom", "thread_sample");
      ("thread_sample.additional_context_key", "thread_snapshot");
      ("config.CONFIG_TOML_FILE", "config.toml");
      ("cli.analytics_doc_url",
       "https://developers.openai.com/codex/config-advanced/#metrics") ]

  let env_names_in_scope =
    [ "CODEX_HOME"; "CODEX_SQLITE_HOME";
      "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED";
      "CODEX_APP_SERVER_DISABLE_MANAGED_CONFIG";
      "CODEX_APP_SERVER_MANAGED_CONFIG_PATH";
      "CODEX_APP_SERVER_LOGIN_ISSUER";
      "CODEX_APP_SERVER_DEV_OPEN_APP_URL";
      "CODEX_APP_SERVER_TEST_USER_CONFIG_FILE";
      "CODEX_CA_CERTIFICATE"; "CODEX_NON_INTERACTIVE";
      "CODEX_VOICE_BACKEND_URL"; "CODEX_DAEMON_SHUTDOWN_FILE";
      "CODEX_DAEMON_SHUTDOWN_SOCKET"; "CODEX_DAEMON_TELEMETRY_HANDOFF";
      "CODEX_DAEMON_JUNCTION_LINK"; "CODEX_DAEMON_JUNCTION_TARGET";
      "CODEX_INSTALL_DAEMON_ONLY"; "CODEX_INSTALL_IF_CURRENT";
      "CODEX_INSTALL_IF_LATEST"; "CODEX_INSTALL_DEFER_SELECTION";
      "CODEX_UPDATE_FROM_RELEASE"; "CODEX_RELEASE" ]

  let ordering_corners =
    [ "set_listener cancels previous before generation bump";
      "clear_listener keeps generation/settings/raw-events";
      "finish_prompt biased: withdrawn beats ready reply";
      "subscription Owned needs any non-empty owners";
      "subscribe install never downgrades explicit resume owners";
      "try_add overwrites owners unconditionally";
      "status: NotLoaded > Active(flags) > SystemError > Idle";
      "shutdown mutation is_loaded=false beats forced true";
      "guard release decrement is spawned, not inline";
      "command start: streaming-id check before id generation";
      "windows cap None rejected, only Some(1MiB) passes";
      "duplicate insert happens before spawn, removed on failure";
      "write delta/close check before base64 before lookup";
      "resize size validation before session lookup";
      "output cap_reached is observed==cap exactly";
      "streaming without processId drops output entirely";
      "config version conflict checked after layer creation";
      "network_proxy null becomes false only with broker settings";
      "hooks trusted_hash split on first slash only";
      "override precedence must exceed user, equal is silent";
      "turn-cost Ok(None) poll returns without retry";
      "response-cap overflow removes whole cost entry";
      "sample result error wins over cleanup error";
      "sample delta tail strips streamed prefix";
      "fs duplicate check after registration creation";
      "fuzzy empty query still notifies with empty files";
      "root strict rejection after startup apply, before startup-config";
      "remote-control flag beats disabled env";
      "imagegenext alias skip only when image_generation present" ]

  (* Pure self-check values (compile-time data; not run this round
     per hard rule, integrator may assert post-transcription). *)
  let self_checks =
    [ ("parse_key_path quoted dot",
       Config_live.parse_key_path "a.\"b.c\".d" = Ok [ "a"; "b.c"; "d" ]);
      ("parse_key_path empty segment",
       Config_live.parse_key_path "a..b"
       = Error "keyPath segments must not be empty");
      ("status precedence",
       Status_live.loaded_status
         { Status_live.default_facts with
           is_loaded = true; has_system_error = true;
           pending_permission_requests = 1 }
       = Status_live.Active [ Status_live.Waiting_on_approval ]);
      ("windows cap none rejected",
       match
         Command_live.start_decision
           { Command_live.has_process_id = true; tty = false;
             stream_stdin = false; stream_stdout_stderr = false;
             windows_sandbox = true; output_bytes_cap = None;
             duplicate = false; command_empty = false; cwd_error = None }
       with
       | Command_live.Start_error _ -> true
       | _ -> false);
      ("probe 429 retry",
       Workers_live.probe_classify ~backend_openai:true
         ~outcome:(`Status 429)
       = Workers_live.Retry_probe);
      ("golden totals snap",
       (let (_, _, snap, _, _) = Crate_goldens16.totals in snap) = 6);
      ("wiring deltas", Root_wiring16.delta_count = 15) ]
end
