(* Completeness deepening round 4 (appserver line): behavioral 1:1
   transcription of generic-note Partial modules thread_status,
   thread_state, request_serialization, thread_queue_processor,
   catalog_processor, process_exec_processor (openai/codex 52baeae).
   Synchronous state machines, validation order, error wording and
   pagination/decision tables behind the async shells; live core,
   sqlite, process/pty and watcher backends stay in COVERAGE.md. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let transcribed_modules =
  [
    ("app-server/src/thread_status.rs", 897);
    ("app-server/src/thread_state.rs", 1101);
    ("app-server/src/request_serialization.rs", 959);
    ("app-server/src/request_processors/thread_queue_processor.rs", 388);
    ("app-server/src/request_processors/catalog_processor.rs", 845);
    ("app-server/src/request_processors/process_exec_processor.rs", 765);
  ]

let clamp lo hi v = max lo (min hi v)
let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let rust_debug_string s =
  (* Rust {:?} for the plain handles/ids used in these wordings. *)
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* ---------- thread_status.rs ---------- *)
(* RuntimeFacts -> ThreadStatus: not loaded wins; pending permission
   then user-input flags in that order; running or any flag is
   Active; system error only when idle otherwise; else Idle. *)

type thread_status =
  | Not_loaded
  | Idle
  | System_error
  | Active of string list (* waitingOnApproval / waitingOnUserInput *)

let thread_status_json = function
  | Not_loaded -> J.Object [ ("type", J.String "notLoaded") ]
  | Idle -> J.Object [ ("type", J.String "idle") ]
  | System_error -> J.Object [ ("type", J.String "systemError") ]
  | Active flags ->
      J.Object
        [
          ("type", J.String "active");
          ("activeFlags", J.Array (List.map (fun f -> J.String f) flags));
        ]

type runtime_facts = {
  mutable is_loaded : bool;
  mutable running : bool;
  mutable pending_permission_requests : int;
  mutable pending_user_input_requests : int;
  mutable has_system_error : bool;
}

let runtime_facts_default () =
  {
    is_loaded = false;
    running = false;
    pending_permission_requests = 0;
    pending_user_input_requests = 0;
    has_system_error = false;
  }

let loaded_thread_status runtime =
  if not runtime.is_loaded then Not_loaded
  else
    let flags =
      (if runtime.pending_permission_requests > 0 then
         [ "waitingOnApproval" ]
       else [])
      @
      if runtime.pending_user_input_requests > 0 then
        [ "waitingOnUserInput" ]
      else []
    in
    if runtime.running || flags <> [] then Active flags
    else if runtime.has_system_error then System_error
    else Idle

(* A real in-progress turn beats a stale Idle/NotLoaded observation;
   Active/SystemError pass through untouched. *)
let resolve_thread_status status ~has_in_progress_turn =
  if has_in_progress_turn then
    match status with Idle | Not_loaded -> Active [] | other -> other
  else status

type thread_watch_state = {
  runtime_by_thread_id : (string, runtime_facts) Hashtbl.t;
  mutable running_turn_count : int;
  (* watcher presence + last published status, receiver count *)
  watchers : (string, thread_status * int) Hashtbl.t;
}

let thread_watch_new () =
  {
    runtime_by_thread_id = Hashtbl.create 16;
    running_turn_count = 0;
    watchers = Hashtbl.create 16;
  }

let watch_status_for state thread_id =
  match Hashtbl.find_opt state.runtime_by_thread_id thread_id with
  | Some runtime -> Some (loaded_thread_status runtime)
  | None -> None

let watch_loaded_status state thread_id =
  Option.value (watch_status_for state thread_id) ~default:Not_loaded

let watch_loaded_statuses state thread_ids =
  List.filter_map
    (fun thread_id ->
      Option.map (fun status -> (thread_id, status))
        (watch_status_for state thread_id))
    thread_ids

let watch_notification state thread_id previous =
  match watch_status_for state thread_id with
  | None -> None
  | Some status ->
      if previous = Some status then None else Some (thread_id, status)

let watch_publish_watcher state thread_id =
  (* send_if_modified; a watcher with zero receivers is removed. *)
  match Hashtbl.find_opt state.watchers thread_id with
  | None -> ()
  | Some (_, receivers) ->
      if receivers = 0 then Hashtbl.remove state.watchers thread_id
      else
        Hashtbl.replace state.watchers thread_id
          (watch_loaded_status state thread_id, receivers)

let watch_subscribe state thread_id =
  let status = watch_loaded_status state thread_id in
  match Hashtbl.find_opt state.watchers thread_id with
  | Some (current, receivers) ->
      Hashtbl.replace state.watchers thread_id (current, receivers + 1);
      current
  | None ->
      Hashtbl.replace state.watchers thread_id (status, 1);
      status

let watch_upsert state ~emit_notification thread_id =
  let previous = watch_status_for state thread_id in
  let runtime =
    match Hashtbl.find_opt state.runtime_by_thread_id thread_id with
    | Some runtime -> runtime
    | None ->
        let runtime = runtime_facts_default () in
        Hashtbl.replace state.runtime_by_thread_id thread_id runtime;
        runtime
  in
  runtime.is_loaded <- true;
  watch_publish_watcher state thread_id;
  if emit_notification then watch_notification state thread_id previous
  else None

let watch_remove state thread_id =
  let previous = watch_status_for state thread_id in
  (match Hashtbl.find_opt state.runtime_by_thread_id thread_id with
   | Some runtime ->
       Hashtbl.remove state.runtime_by_thread_id thread_id;
       if runtime.running then
         state.running_turn_count <- state.running_turn_count - 1
   | None -> ());
  (match Hashtbl.find_opt state.watchers thread_id with
   | Some _ ->
       (* sender.send_replace(NotLoaded), then the entry is dropped *)
       Hashtbl.remove state.watchers thread_id
   | None -> ());
  match previous with
  | Some status when status <> Not_loaded -> Some (thread_id, Not_loaded)
  | _ -> None

let watch_update_runtime state thread_id mutate =
  let previous = watch_status_for state thread_id in
  let runtime =
    match Hashtbl.find_opt state.runtime_by_thread_id thread_id with
    | Some runtime -> runtime
    | None ->
        let runtime = runtime_facts_default () in
        Hashtbl.replace state.runtime_by_thread_id thread_id runtime;
        runtime
  in
  let was_running = runtime.running in
  runtime.is_loaded <- true;
  mutate runtime;
  (match (was_running, runtime.running) with
   | false, true -> state.running_turn_count <- state.running_turn_count + 1
   | true, false -> state.running_turn_count <- state.running_turn_count - 1
   | false, false | true, true -> ());
  watch_publish_watcher state thread_id;
  watch_notification state thread_id previous

let watch_note_turn_started state thread_id =
  watch_update_runtime state thread_id (fun runtime ->
      runtime.is_loaded <- true;
      runtime.running <- true;
      runtime.has_system_error <- false)

(* completed (failed flag ignored) and interrupted share clearing. *)
let watch_clear_active state thread_id =
  watch_update_runtime state thread_id (fun runtime ->
      runtime.running <- false;
      runtime.pending_permission_requests <- 0;
      runtime.pending_user_input_requests <- 0)

let watch_note_thread_shutdown state thread_id =
  watch_update_runtime state thread_id (fun runtime ->
      runtime.running <- false;
      runtime.pending_permission_requests <- 0;
      runtime.pending_user_input_requests <- 0;
      runtime.is_loaded <- false)

let watch_note_system_error state thread_id =
  watch_update_runtime state thread_id (fun runtime ->
      runtime.running <- false;
      runtime.pending_permission_requests <- 0;
      runtime.pending_user_input_requests <- 0;
      runtime.has_system_error <- true)

type guard_type = Permission_guard | User_input_guard

let watch_note_pending_request state thread_id guard_type =
  watch_update_runtime state thread_id (fun runtime ->
      runtime.is_loaded <- true;
      match guard_type with
      | Permission_guard ->
          runtime.pending_permission_requests <-
            runtime.pending_permission_requests + 1
      | User_input_guard ->
          runtime.pending_user_input_requests <-
            runtime.pending_user_input_requests + 1)

let watch_note_guard_released state thread_id guard_type =
  watch_update_runtime state thread_id (fun runtime ->
      match guard_type with
      | Permission_guard ->
          runtime.pending_permission_requests <-
            max 0 (runtime.pending_permission_requests - 1)
      | User_input_guard ->
          runtime.pending_user_input_requests <-
            max 0 (runtime.pending_user_input_requests - 1))

(* ---------- thread_state.rs ---------- *)

type subscription_state = Owned | Observed | Unsubscribed

let subscription_state_of subscriptions =
  (* subscriptions: owners list per connection *)
  if subscriptions = [] then Unsubscribed
  else if List.exists (fun owners -> owners <> []) subscriptions then Owned
  else Observed

type thread_subscription = {
  mutable owners : string list;
  mutable has_replay : bool;
}

type thread_entry = {
  subscriptions : (int, thread_subscription) Hashtbl.t;
  mutable subscriber_state : subscription_state;
}

type thread_state_manager = {
  live_connections : (int, bool) Hashtbl.t; (* request_attestation *)
  threads : (string, thread_entry) Hashtbl.t;
  thread_ids_by_connection : (int, string list) Hashtbl.t;
  listener_commands : (string, unit) Hashtbl.t;
}

let thread_state_manager_new () =
  {
    live_connections = Hashtbl.create 16;
    threads = Hashtbl.create 16;
    thread_ids_by_connection = Hashtbl.create 16;
    listener_commands = Hashtbl.create 16;
  }

let entry_update_subscription_state entry =
  let owners =
    Hashtbl.fold (fun _ sub acc -> sub.owners :: acc) entry.subscriptions []
  in
  let next = subscription_state_of owners in
  let changed = entry.subscriber_state <> next in
  entry.subscriber_state <- next;
  changed

let manager_entry manager thread_id =
  match Hashtbl.find_opt manager.threads thread_id with
  | Some entry -> entry
  | None ->
      let entry =
        { subscriptions = Hashtbl.create 8; subscriber_state = Unsubscribed }
      in
      Hashtbl.replace manager.threads thread_id entry;
      entry

let manager_connection_initialized manager connection_id ~request_attestation =
  Hashtbl.replace manager.live_connections connection_id request_attestation

let manager_first_attestation_connection manager thread_id =
  match Hashtbl.find_opt manager.threads thread_id with
  | None -> None
  | Some entry ->
      Hashtbl.fold
        (fun connection_id _ acc ->
          match Hashtbl.find_opt manager.live_connections connection_id with
          | Some true -> (
              match acc with
              | None -> Some connection_id
              | Some best -> Some (min best connection_id))
          | _ -> acc)
        entry.subscriptions None

let manager_subscribed_connection_ids manager thread_id =
  match Hashtbl.find_opt manager.threads thread_id with
  | None -> []
  | Some entry ->
      Hashtbl.fold (fun id _ acc -> id :: acc) entry.subscriptions []

let manager_has_subscribers manager thread_id =
  match Hashtbl.find_opt manager.threads thread_id with
  | Some entry -> Hashtbl.length entry.subscriptions > 0
  | None -> false

let manager_release_inherited manager ~owner connection_id =
  match Hashtbl.find_opt manager.thread_ids_by_connection connection_id with
  | None -> ()
  | Some ids ->
      List.iter
        (fun id ->
          match Hashtbl.find_opt manager.threads id with
          | Some entry -> (
              match Hashtbl.find_opt entry.subscriptions connection_id with
              | Some sub when List.mem owner sub.owners ->
                  sub.owners <- List.filter (fun o -> o <> owner) sub.owners;
                  ignore (entry_update_subscription_state entry)
              | _ -> ())
          | None -> ())
        ids

let manager_remove_thread manager thread_id =
  match Hashtbl.find_opt manager.threads thread_id with
  | None -> false
  | Some entry ->
      Hashtbl.remove manager.threads thread_id;
      Hashtbl.iter
        (fun connection_id sub ->
          if List.mem thread_id sub.owners then
            manager_release_inherited manager ~owner:thread_id connection_id)
        entry.subscriptions;
      let empty = ref [] in
      Hashtbl.iter
        (fun connection_id ids ->
          let ids = List.filter (fun id -> id <> thread_id) ids in
          if ids = [] then empty := connection_id :: !empty
          else Hashtbl.replace manager.thread_ids_by_connection connection_id ids)
        manager.thread_ids_by_connection;
      List.iter (Hashtbl.remove manager.thread_ids_by_connection) !empty;
      true

let manager_try_add_connection manager thread_id connection_id =
  if not (Hashtbl.mem manager.live_connections connection_id) then false
  else begin
    let ids =
      Option.value
        (Hashtbl.find_opt manager.thread_ids_by_connection connection_id)
        ~default:[]
    in
    if not (List.mem thread_id ids) then
      Hashtbl.replace manager.thread_ids_by_connection connection_id
        (thread_id :: ids);
    let entry = manager_entry manager thread_id in
    let sub =
      match Hashtbl.find_opt entry.subscriptions connection_id with
      | Some sub -> sub
      | None ->
          let sub = { owners = []; has_replay = false } in
          Hashtbl.replace entry.subscriptions connection_id sub;
          sub
    in
    sub.owners <- [ thread_id ];
    ignore (entry_update_subscription_state entry);
    true
  end

(* subscribe_and_install_listener admission: only live connections;
   Retain owns itself, InheritFromAncestors keeps ancestors this
   connection explicitly owns; a late callback never downgrades an
   explicit resume (existing self-owner keeps its owners). *)
let subscription_owners ~retention ~thread_id ~ancestors ~ancestor_owned =
  match retention with
  | `Retain -> [ thread_id ]
  | `Inherit_from_ancestors -> List.filter ancestor_owned ancestors

let manager_subscribe_install_decide ~slot ~candidate =
  match (slot, candidate) with
  | `Occupied_same_state, _ -> `Install
  | `Vacant, `Unpublished -> `Install
  | _ -> `Reject_none

let manager_unsubscribe manager thread_id connection_id =
  match Hashtbl.find_opt manager.thread_ids_by_connection connection_id with
  | Some ids when List.mem thread_id ids ->
      let ids = List.filter (fun id -> id <> thread_id) ids in
      if ids = [] then
        Hashtbl.remove manager.thread_ids_by_connection connection_id
      else Hashtbl.replace manager.thread_ids_by_connection connection_id ids;
      let removed_owners =
        match Hashtbl.find_opt manager.threads thread_id with
        | Some entry ->
            let owners =
              match Hashtbl.find_opt entry.subscriptions connection_id with
              | Some sub -> sub.owners
              | None -> []
            in
            Hashtbl.remove entry.subscriptions connection_id;
            ignore (entry_update_subscription_state entry);
            owners
        | None -> []
      in
      if List.mem thread_id removed_owners then
        manager_release_inherited manager ~owner:thread_id connection_id;
      true
  | _ -> false

(* remove_connection returns threads left with zero subscriptions. *)
let manager_remove_connection manager connection_id =
  Hashtbl.remove manager.live_connections connection_id;
  let thread_ids =
    Option.value
      (Hashtbl.find_opt manager.thread_ids_by_connection connection_id)
      ~default:[]
  in
  Hashtbl.remove manager.thread_ids_by_connection connection_id;
  List.iter
    (fun thread_id ->
      match Hashtbl.find_opt manager.threads thread_id with
      | Some entry ->
          Hashtbl.remove entry.subscriptions connection_id;
          ignore (entry_update_subscription_state entry)
      | None -> ())
    thread_ids;
  List.filter
    (fun thread_id ->
      match Hashtbl.find_opt manager.threads thread_id with
      | Some entry -> Hashtbl.length entry.subscriptions = 0
      | None -> false)
    thread_ids

let manager_begin_resume_replay manager thread_id connection_id =
  match Hashtbl.find_opt manager.threads thread_id with
  | None -> None
  | Some entry -> (
      match Hashtbl.find_opt entry.subscriptions connection_id with
      | None -> None
      | Some sub ->
          let previous = sub.has_replay in
          sub.has_replay <- true;
          Some previous)

(* remove_unowned_listener gate, verbatim conjunction. *)
let remove_unowned_listener_allowed ~generation_matches ~entry_matches
    ~subscriber_state ~listener_shutdown ~subscriptions_empty =
  generation_matches && entry_matches
  && subscriber_state <> Owned
  && ((not listener_shutdown) || subscriptions_empty)

(* Per-thread listener state (ThreadState). *)
type turn_summary = {
  mutable awaiting_review_delegate : bool;
  mutable started_at : int option;
  mutable last_error : J.t option;
  mutable has_last_agent_message : bool;
}

let turn_summary_default () =
  {
    awaiting_review_delegate = false;
    started_at = None;
    last_error = None;
    has_last_agent_message = false;
  }

type listener_state = {
  mutable listener_generation : int;
  mutable listener_shutdown : bool;
  mutable experimental_raw_events : bool;
  mutable last_started_turn_id : string option;
  mutable forwarded_turn_id : string option;
  mutable last_terminal_turn_id : string option;
  turn_summaries : (string, turn_summary) Hashtbl.t;
  mutable last_thread_settings : J.t option;
  mutable has_listener : bool;
  mutable pending_interrupts : (string * string) list;
  mutable network_approval_ids : string list;
}

let listener_state_default () =
  {
    listener_generation = 0;
    listener_shutdown = false;
    experimental_raw_events = false;
    last_started_turn_id = None;
    forwarded_turn_id = None;
    last_terminal_turn_id = None;
    turn_summaries = Hashtbl.create 8;
    last_thread_settings = None;
    has_listener = false;
    pending_interrupts = [];
    network_approval_ids = [];
  }

(* Completed-agent-message retention: paginated + rollout path keeps
   only the latest text, everything else keeps all. *)
let completed_agent_message_retention ~history_mode ~has_rollout_path =
  if history_mode = "paginated" && has_rollout_path then "keepLatestText"
  else "keepAll"

(* set_listener: cancels the previous listener, clears summaries and
   forwarded id, bumps generation (wrapping), clears shutdown. *)
let listener_set state =
  let cancelled_previous = state.has_listener in
  state.has_listener <- true;
  state.forwarded_turn_id <- None;
  Hashtbl.clear state.turn_summaries;
  state.listener_generation <- state.listener_generation + 1;
  state.listener_shutdown <- false;
  (cancelled_previous, state.listener_generation)

let listener_clear state =
  let cancelled = state.has_listener in
  state.has_listener <- false;
  state.last_started_turn_id <- None;
  state.forwarded_turn_id <- None;
  Hashtbl.clear state.turn_summaries;
  cancelled

let listener_note_turn_started state turn_id started_at =
  state.last_started_turn_id <- Some turn_id;
  let summary = turn_summary_default () in
  summary.started_at <- started_at;
  Hashtbl.replace state.turn_summaries turn_id summary

let listener_take_turn_summary state turn_id =
  match Hashtbl.find_opt state.turn_summaries turn_id with
  | Some summary ->
      Hashtbl.remove state.turn_summaries turn_id;
      summary
  | None -> turn_summary_default ()

(* track_current_turn_event decision table. *)
let listener_track_event state ~event_turn_id event =
  match event with
  | `Turn_started (payload_turn_id, started_at) ->
      listener_note_turn_started state event_turn_id started_at;
      state.forwarded_turn_id <-
        (if payload_turn_id <> event_turn_id then Some payload_turn_id
         else None)
  | `Entered_review_mode ->
      let summary =
        match Hashtbl.find_opt state.turn_summaries event_turn_id with
        | Some summary -> summary
        | None ->
            let summary = turn_summary_default () in
            Hashtbl.replace state.turn_summaries event_turn_id summary;
            summary
      in
      summary.awaiting_review_delegate <- true
  | `Agent_message_completed (phase, has_nonblank_text) ->
      if
        (phase = Some "finalAnswer" || phase = None) && has_nonblank_text
      then begin
        match Hashtbl.find_opt state.turn_summaries event_turn_id with
        | Some summary -> summary.has_last_agent_message <- true
        | None -> ()
      end
  | `Turn_aborted | `Turn_complete ->
      state.last_terminal_turn_id <- Some event_turn_id
  | `Other -> ()

(* observe_server_notification: a forwarded TurnStarted is observed
   under the parent (last started) id, everything else as-is. *)
let observe_turn_started_parent state turn_id =
  if state.forwarded_turn_id = Some turn_id then state.last_started_turn_id
  else None

let listener_note_thread_settings state settings =
  let changed = state.last_thread_settings <> Some settings in
  state.last_thread_settings <- Some settings;
  changed

let pending_shutdown_drain ~has_drain ~has_listener_thread
    ~thread_has_shutdown_status ~drain_value ~drain_has_changed_ok =
  has_drain && has_listener_thread && thread_has_shutdown_status
  && (not drain_value) && drain_has_changed_ok

(* finish_prompt: biased select, withdrawal wins over a ready reply;
   either way the resolved notification is ordered on the listener
   and the active guard drops after. *)
let finish_prompt_decide ~withdrawn_ready ~receiver_ready =
  if withdrawn_ready then `Withdrawn_none
  else if receiver_ready then `Receiver_result
  else `Pending

let resolve_on_listener_error = function
  | `No_listener ->
      "failed to remove pending client request: thread listener is not \
       running"
  | `Channel_closed ->
      "failed to remove pending client request: thread listener command \
       channel is closed"
  | `Completion_error err ->
      "failed to remove pending client request: " ^ err

let listener_command_names =
  [
    "sendThreadResumeResponse";
    "emitThreadGoalUpdated";
    "emitThreadQueueChanged";
    "emitWarning";
    "emitThreadGoalCleared";
    "emitThreadGoalSnapshot";
    "resolveServerRequest";
  ]

(* Raw-event attribution restore: thread id first, then parent. *)
let raw_events_attribution ~thread_enabled ~parent_enabled =
  thread_enabled || parent_enabled

(* ---------- request_serialization.rs ---------- *)

type serialization_key =
  | Global of string
  | Thread_key of string
  | Thread_path of string
  | Command_exec_process of int * string
  | Process_key of int * string
  | Fuzzy_file_search_session of string
  | Fs_watch of int * string
  | Mcp_oauth of string

type serialization_access = Exclusive | Shared_read

let serialization_from_scope ~connection_id scope =
  match scope with
  | `Global name -> (Global name, Exclusive)
  | `Global_shared_read name -> (Global name, Shared_read)
  | `Thread thread_id -> (Thread_key thread_id, Exclusive)
  | `Thread_path path -> (Thread_path path, Exclusive)
  | `Command_exec_process process_id ->
      (Command_exec_process (connection_id, process_id), Exclusive)
  | `Process process_handle ->
      (Process_key (connection_id, process_handle), Exclusive)
  | `Fuzzy_file_search_session session_id ->
      (Fuzzy_file_search_session session_id, Exclusive)
  | `Fs_watch watch_id -> (Fs_watch (connection_id, watch_id), Exclusive)
  | `Mcp_oauth server_name -> (Mcp_oauth server_name, Exclusive)

type queued_request = {
  access : serialization_access;
  gate_closed : bool option; (* None = background, no gate *)
  label : string;
}

type serialization_queues = {
  queues : (serialization_key, queued_request list ref) Hashtbl.t;
  mutable queued_gauge : int;
}

let serialization_queues_new () =
  { queues = Hashtbl.create 16; queued_gauge = 0 }

(* enqueue: first request for a key spawns the drain task; later
   requests append and notify. *)
let serialization_enqueue queues key request =
  queues.queued_gauge <- queues.queued_gauge + 1;
  match Hashtbl.find_opt queues.queues key with
  | Some queue ->
      queue := !queue @ [ request ];
      `Notify_existing
  | None ->
      Hashtbl.replace queues.queues key (ref [ request ]);
      `Spawn_drain

(* drain batch: exclusive runs alone; shared-read takes the whole
   consecutive shared-read prefix and runs it concurrently. *)
let serialization_drain_batch queues key =
  match Hashtbl.find_opt queues.queues key with
  | None -> `No_queue
  | Some queue -> (
      match !queue with
      | [] ->
          Hashtbl.remove queues.queues key;
          `Queue_removed
      | first :: rest ->
          if first.access = Exclusive then begin
            queue := rest;
            queues.queued_gauge <- queues.queued_gauge - 1;
            `Exclusive_batch [ first ]
          end
          else
            let rec take acc = function
              | ({ access = Shared_read; _ } as request) :: tail ->
                  take (request :: acc) tail
              | remaining -> (List.rev acc, remaining)
            in
            let batch, remaining = take [] (first :: rest) in
            queue := remaining;
            queues.queued_gauge <-
              queues.queued_gauge - List.length batch;
            `Shared_batch batch)

(* While shared reads run, newly queued shared reads join the same
   batch; an exclusive head blocks joining. *)
let serialization_join_shared queues key =
  match Hashtbl.find_opt queues.queues key with
  | None -> []
  | Some queue ->
      let rec take acc = function
        | ({ access = Shared_read; _ } as request) :: tail ->
            take (request :: acc) tail
        | remaining -> (List.rev acc, remaining)
      in
      let batch, remaining = take [] !queue in
      queue := remaining;
      queues.queued_gauge <- queues.queued_gauge - List.length batch;
      batch

(* discard_closed: drop gate-closed waiters (background requests
   have no gate and survive); notify only queues that shrank. *)
let serialization_discard_closed queues =
  let notified = ref 0 in
  Hashtbl.iter
    (fun _ queue ->
      let before = List.length !queue in
      queue :=
        List.filter
          (fun request -> request.gate_closed <> Some true)
          !queue;
      let dropped = before - List.length !queue in
      if dropped > 0 then begin
        queues.queued_gauge <- queues.queued_gauge - dropped;
        incr notified
      end)
    queues.queues;
  !notified

let queued_requests_gauge_name = "app.requests.queued"

(* ---------- thread_queue_processor.rs ---------- *)

let direct_input_to_unloaded_subagent_error =
  "direct app-server input is not allowed for unloaded spawned sub-agents"

let direct_input_to_multi_agent_v2_subagent_error =
  "direct app-server input is not allowed for multi-agent v2 sub-agents"

let thread_list_default_limit = 25
let thread_list_max_limit = 100
let max_user_input_text_chars = 1 lsl 20

let queue_service_unavailable =
  E.invalid_request "user message queue is unavailable"

(* require_thread error mapping. *)
let queue_require_thread_error = function
  | `Invalid_id err -> E.invalid_request ("invalid thread id: " ^ err)
  | `Ephemeral thread_id ->
      E.invalid_request
        ("ephemeral thread does not support queued submissions: " ^ thread_id)
  | `Not_found thread_id ->
      E.invalid_request ("thread not found: " ^ thread_id)
  | `Read_failed err -> E.internal_error ("failed to read thread: " ^ err)
  | `Archived thread_id ->
      E.invalid_request
        (Printf.sprintf
           "session %s is archived. Run `codex unarchive %s` to unarchive \
            it first."
           thread_id thread_id)

(* ensure_direct_input_allowed: loaded multi-agent-v2 sub-agent and
   unloaded spawned sub-agent are rejected, in that order. *)
let queue_direct_input_allowed ~loaded ~can_accept ~source_is_thread_spawn =
  match loaded with
  | true when not can_accept ->
      Error (E.invalid_request direct_input_to_multi_agent_v2_subagent_error)
  | false when source_is_thread_spawn ->
      Error (E.invalid_request direct_input_to_unloaded_subagent_error)
  | _ -> Ok ()

let parse_usize_cursor cursor =
  (* Rust str::parse::<usize>: optional leading +, digits only. *)
  let s =
    if starts_with "+" cursor then
      String.sub cursor 1 (String.length cursor - 1)
    else cursor
  in
  if s = "" || not (String.for_all (fun c -> c >= '0' && c <= '9') s) then
    Error "invalid digit found in string"
  else
    match int_of_string_opt s with
    | Some value -> Ok value
    | None -> Error "number too large to fit in target type"

let queue_list_page ~cursor ~limit ~item_count =
  match cursor with
  | Some cursor -> (
      match parse_usize_cursor cursor with
      | Error err ->
          Error
            (E.invalid_request ("invalid queue pagination cursor: " ^ err))
      | Ok offset -> Ok (offset, clamp 1 thread_list_max_limit
                                   (Option.value limit
                                      ~default:thread_list_default_limit),
                          item_count))
  | None ->
      Ok
        ( 0,
          clamp 1 thread_list_max_limit
            (Option.value limit ~default:thread_list_default_limit),
          item_count )

(* list fetches limit+1; the extra item becomes next_cursor. *)
let queue_list_next_cursor ~offset ~limit ~fetched =
  if fetched > limit then Some (string_of_int (offset + limit)) else None

let queue_update_not_found queued_submission_id =
  E.invalid_request ("queued submission not found: " ^ queued_submission_id)

let queue_start_outcome = function
  | `Started (turn_id, root_turn_id) -> Ok (turn_id, root_turn_id)
  | `Server_draining -> Error (E.server_draining_error ())
  | `Not_idle | `Pending_trigger_turn ->
      Error (E.invalid_request "thread already has an active or pending turn")
  | `Other_reason reason ->
      Error
        (E.internal_error
           ("Core declined to start queued user message: " ^ reason))

let queue_start_unloaded =
  E.invalid_request "resume the thread before starting a queued message"

let queue_start_turn_json ~turn_id ~root_turn_id =
  J.Object
    [
      ("id", J.String turn_id);
      ("clientTurnId", J.Null);
      ("rootTurnId", J.String root_turn_id);
      ("items", J.Array []);
      ("itemsView", J.String "notLoaded");
      ("error", J.Null);
      ("status", J.String "inProgress");
      ("startedAt", J.Null);
      ("completedAt", J.Null);
      ("durationMs", J.Null);
    ]

(* submission_into_turn_input: relative local image/audio paths join
   the thread cwd; a still-relative result is rejected. *)
let queue_resolve_attachment_path ~cwd ~path =
  if starts_with "/" path then Ok path
  else
    let resolved =
      if cwd = "" then path
      else if cwd.[String.length cwd - 1] = '/' then cwd ^ path
      else cwd ^ "/" ^ path
    in
    if starts_with "/" resolved then Ok resolved
    else
      Error
        (E.invalid_request
           "local queued attachment path cannot be resolved against the \
            thread working directory")

let input_too_large_error actual_chars =
  let message =
    Printf.sprintf "Input exceeds the maximum length of %d characters."
      max_user_input_text_chars
  in
  J.Object
    [
      ("code", J.int E.invalid_params_error_code);
      ("message", J.String message);
      ( "data",
        J.Object
          [
            ("input_error_code", J.String E.input_too_large_error_code);
            ("max_chars", J.int max_user_input_text_chars);
            ("actual_chars", J.int actual_chars);
          ] );
    ]

let queue_error = function
  | `Input_too_large actual_chars -> input_too_large_error actual_chars
  | `Invalid_input message | `Invalid_attachment message ->
      E.invalid_request message
  | `Storage_invalid_request message -> E.invalid_request message
  | `Other message ->
      E.internal_error ("queued submission operation failed: " ^ message)

let api_queued_submission_error = function
  | `Not_user_input ->
      E.internal_error "queued submission does not contain user input"
  | `Missing_client_id ->
      E.internal_error "queued submission is missing its client message id"

(* add/update validate image URLs before require_thread; list,
   delete and reorder go straight to require_thread. *)
let queue_validation_order method_name =
  match method_name with
  | "thread/queue/add" | "thread/queue/update" ->
      [ "validateUserInputImageUrls"; "requireThread";
        "ensureDirectInputAllowed"; "service" ]
  | "thread/queue/start" ->
      [ "requireThread"; "ensureDirectInputAllowed"; "loadedThread";
        "checkThreadModelProvider"; "service" ]
  | _ -> [ "requireThread"; "service" ]

(* ---------- catalog_processor.rs ---------- *)

let skills_list_cwd_concurrency = 5
let settings_skill_name = "settings"

type skill_info_input = {
  skill_name : string;
  skill_path : string;
  skill_scope : string;
  skill_plugin_id : string option;
}

(* skills_to_info: enabled = path not in disabled set; interface
   icon URLs are always None on this surface. *)
let skill_enabled ~disabled_paths path = not (List.mem path disabled_paths)

let skills_retain_settings ~config_tools_enabled skills =
  if config_tools_enabled then skills
  else
    List.filter
      (fun skill ->
        not (skill.skill_scope = "system"
             && skill.skill_name = settings_skill_name))
      skills

type hook_info_input = {
  hook_key : string;
  hook_builtin : bool;
  hook_plugin_id : string option;
  hook_trust_status : string; (* trusted|untrusted|modified|... *)
  hook_source_path : string;
}

(* hooks_to_info: builtin hooks dropped; untrusted/modified plugin
   hooks under the pending-trust root are deferred (dropped). *)
let hooks_visible ~pending_root hooks =
  List.filter
    (fun hook ->
      if hook.hook_builtin then false
      else
        match hook.hook_plugin_id with
        | None -> true
        | Some plugin_id ->
            if
              hook.hook_trust_status <> "untrusted"
              && hook.hook_trust_status <> "modified"
            then true
            else
              match pending_root plugin_id with
              | None -> true
              | Some root -> not (starts_with root hook.hook_source_path))
    hooks

let hooks_discovery_error err =
  E.internal_error ("hook discovery task failed: " ^ err)

(* Shared catalog pagination (model/feature/permission-profile):
   limit defaults to total, clamps to at least 1 and at most total;
   cursor is a decimal offset; start == total is an empty page. *)
let catalog_page ~noun ~total ~limit ~cursor =
  if total = 0 then Ok (0, 0, None)
  else
    let effective_limit =
      min total (max 1 (Option.value limit ~default:total))
    in
    match cursor with
    | Some cursor -> (
        match parse_usize_cursor cursor with
        | Error _ -> Error (E.invalid_request ("invalid cursor: " ^ cursor))
        | Ok start ->
            if start > total then
              Error
                (E.invalid_request
                   (Printf.sprintf "cursor %d exceeds total %s %d" start noun
                      total))
            else
              let end_ = min total (start + effective_limit) in
              Ok
                ( start,
                  end_,
                  if end_ < total then Some (string_of_int end_) else None ))
    | None ->
        let end_ = min total effective_limit in
        Ok (0, end_, if end_ < total then Some (string_of_int end_) else None)

let experimental_stage_api = function
  | `Experimental (name, menu_description, announcement) ->
      ("beta", Some name, Some menu_description, Some announcement)
  | `Under_development -> ("underDevelopment", None, None, None)
  | `Stable -> ("stable", None, None, None)
  | `Deprecated -> ("deprecated", None, None, None)
  | `Removed -> ("removed", None, None, None)

(* compact feature list: full entry only when display metadata
   exists, otherwise the bare state tuple; data stays empty. *)
let experimental_compact_is_full ~display_name ~description ~announcement =
  display_name <> None || description <> None || announcement <> None

let catalog_cwds_or_default ~default_cwd cwds =
  if cwds = [] then [ default_cwd ] else cwds

let hooks_list_gate ~thread_id ~cwds =
  match thread_id with
  | Some _ when cwds <> [] ->
      Error (E.invalid_request "specify either threadId or cwds")
  | Some id -> Ok (`Thread id)
  | None -> Ok `Cwds

(* Plugin hooks load only when both hooks and plugins are enabled. *)
let catalog_plugin_hooks_enabled ~hooks_enabled ~plugins_enabled =
  hooks_enabled && plugins_enabled

let skills_config_write_edit ~path ~name =
  match (path, name) with
  | Some path, None -> Ok (`By_path path)
  | None, Some name when String.trim name <> "" -> Ok (`By_name name)
  | _ ->
      Error
        (E.invalid_params
           "skills/config/write requires exactly one of path or name")

let skills_config_write_error err =
  E.internal_error ("failed to update skill settings: " ^ err)

let catalog_reload_config_error err =
  E.internal_error ("failed to reload config: " ^ err)

let permission_profiles_error err =
  E.internal_error ("failed to resolve permission profiles: " ^ err)

let model_provider_changed_error =
  E.invalid_request
    "Model provider settings changed. Restart Codex to apply them, then \
     retry fetching the model list"

(* connection_initialized invalidates the model catalog only when a
   model_catalog_json was configured at startup. *)
let catalog_connection_initialized ~has_model_catalog = has_model_catalog

let mock_experimental_echo value = J.Object [ ("echoed", value) ]

(* ---------- process_exec_processor.rs ---------- *)

let exec_timeout_exit_code = 124
let output_chunk_size_hint = 64 * 1024
let default_output_bytes_cap = 1024 * 1024
let process_control_channel_capacity = 32

let process_require_local_environment ~configured =
  if configured then Ok ()
  else Error (E.internal_error "local environment is not configured")

type process_spawn_input = {
  command : string list;
  process_handle : string;
  tty : bool;
  stream_stdin : bool;
  stream_stdout_stderr : bool;
  has_size : bool;
  output_bytes_cap : int option option;
  timeout_ms : int option option;
}

(* process_spawn validation order: local env, command, handle,
   size-requires-tty, then env merge, then timeout sign. *)
let process_spawn_validate ~local_configured input =
  match process_require_local_environment ~configured:local_configured with
  | Error _ as err -> err
  | Ok () ->
      if input.command = [] then
        Error (E.invalid_request "command must not be empty")
      else if input.process_handle = "" then
        Error (E.invalid_request "processHandle must not be empty")
      else if input.has_size && not input.tty then
        Error (E.invalid_params "process/spawn size requires tty: true")
      else
        match input.timeout_ms with
        | Some (Some timeout) when timeout < 0 ->
            Error
              (E.invalid_params
                 (Printf.sprintf
                    "process/spawn timeoutMs must be non-negative, got %d"
                    timeout))
        | _ -> Ok ()

let process_expiration = function
  | Some (Some timeout_ms) -> `Timeout_ms timeout_ms
  | Some None -> `Cancellation
  | None -> `Default_timeout

let process_output_cap = function
  | None -> Some default_output_bytes_cap
  | Some cap -> cap

(* tty implies both streams. *)
let process_effective_streams input =
  (input.tty || input.stream_stdin, input.tty || input.stream_stdout_stderr)

let process_spawn_kind input =
  let stream_stdin, _ = process_effective_streams input in
  if input.tty then `Pty
  else if stream_stdin then `Pipe
  else `Pipe_no_stdin

(* env overrides merge over the server environment, None unsets,
   then non-inheritable names are stripped. *)
let process_env ~base ~overrides ~is_non_inheritable =
  let env = ref base in
  List.iter
    (fun (key, value) ->
      env := List.filter (fun (k, _) -> k <> key) !env;
      match value with Some v -> env := (key, v) :: !env | None -> ())
    overrides;
  List.filter (fun (name, _) -> not (is_non_inheritable name)) !env

let process_duplicate_handle_error process_handle =
  E.invalid_request
    ("duplicate active process handle: " ^ rust_debug_string process_handle)

let process_spawn_failed_error err =
  E.internal_error ("failed to spawn process: " ^ err)

let no_active_process_error process_handle =
  E.invalid_request
    ("no active process for process handle "
    ^ rust_debug_string process_handle)

let process_no_longer_running_error process_handle =
  E.invalid_request
    ("process " ^ rust_debug_string process_handle ^ " is no longer running")

let process_write_stdin_validate ~has_delta ~close_stdin =
  if (not has_delta) && not close_stdin then
    Error
      (E.invalid_params "process/writeStdin requires deltaBase64 or closeStdin")
  else Ok ()

let process_invalid_delta_error err =
  E.invalid_params ("invalid deltaBase64: " ^ err)

let terminal_size_from_protocol ~rows ~cols =
  if rows = 0 || cols = 0 then
    Error
      (E.invalid_params "process size rows and cols must be greater than 0")
  else Ok (rows, cols)

let process_write_decide ~stream_stdin ~delta_empty ~writer_open =
  if not stream_stdin then
    Error (E.invalid_request "stdin streaming is not enabled for this process")
  else if (not delta_empty) && not writer_open then
    Error (E.invalid_request "stdin is already closed")
  else Ok ()

let process_resize_error err =
  E.invalid_request ("failed to resize PTY: " ^ err)

(* run_process exit code: a timed-out expiration forces 124,
   otherwise the child exit code or -1 when unknown. *)
let process_exit_code ~timed_out ~exit =
  if timed_out then exec_timeout_exit_code
  else Option.value exit ~default:(-1)

(* Output capture: cap limits delivery (bytes past the cap are
   drained and dropped); cap_reached once observed == cap;
   output_incomplete only when the drain timed out before the cap
   was reached. *)
type output_capture = {
  mutable observed : int;
  mutable cap_reached : bool;
  mutable buffered : string;
}

let output_capture_new () = { observed = 0; cap_reached = false; buffered = "" }

let output_capture_chunk capture ~cap ~stream_output chunk =
  if capture.cap_reached then `Dropped_after_cap
  else
    let capped =
      match cap with
      | Some cap ->
          let len = min (String.length chunk) (max 0 (cap - capture.observed)) in
          capture.observed <- capture.observed + len;
          String.sub chunk 0 len
      | None -> chunk
    in
    capture.cap_reached <- cap = Some capture.observed;
    if stream_output then `Delta (capped, capture.cap_reached)
    else begin
      capture.buffered <- capture.buffered ^ capped;
      `Buffered (capped, capture.cap_reached)
    end

let output_incomplete ~drain_timed_out ~cap ~observed =
  drain_timed_out && cap <> Some observed

(* connection_closed kills only that connection's sessions. *)
let process_connection_closed_handles sessions connection_id =
  List.filter_map
    (fun (conn, handle) -> if conn = connection_id then Some handle else None)
    sessions
