(* App backend registry + session collection.
   Upstream (52baeae): app/backend_registry.rs (362) +
   app/backend_sessions.rs (385).
   Transcription only (hard rule until 2026-12-24
   07:36 CST; no network/login/debug/pty).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor/draft,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape, tui_util width/grapheme.
   ococ has no multi-backend registry, cloud account
   skill catalog, fair multi-session polling, or cloud
   discovery login confirmation; new-written codex
   surface.  0 lines moved.
   Approximations: BackendId/ThreadId/Uuid strings,
   request handles as tags, async app-server/cloud
   calls and tokio polling as decision plans, catalog
   rows injected, error strings formatted at call site.
   Disconnecting a backend drops its handle, not the
   identity used to label its threads. *)

(* ---- wording / constants copied 1:1 ---- *)
let conflicting_ownership_warn =
  "ignoring conflicting thread ownership"
let cloud_preference_key = "cloud"
let cloud_display_name = "Cloud"
let local_display_name = "Local"
let connection_display_prefix = "Connection "
let selected_backend_registered_unreachable =
  "the selected backend is registered"
let cloud_login_check_limit_secs = 15
(* check_cloud_login first awaits TARGET_FRAME_INTERVAL
   (= frame_rate_limiter MIN_FRAME_INTERVAL, injected);
   only a slower read spawns the 15s background check. *)

type handle_kind = Cloud_handle | Remote_handle | Local_handle

(* ---- BackendRegistry state ---- *)
type cloud_account_skills = {
  catalog_complete : bool;
  rows : string list;
  complete : bool;
  pending : string option; (* lookup Uuid *)
  checking : string option; (* login-check Uuid *)
}

let empty_cloud_account_skills =
  { catalog_complete = false; rows = []; complete = false;
    pending = None; checking = None }

type registry = {
  owners : (string * string) list; (* thread -> backend *)
  cloud_backends : string list;
  connections : (string * handle_kind) list;
  cloud_skills : (string * cloud_account_skills) list;
  cloud_task_epoch : int; (* Arc<()> identity token *)
  cloud_task_routing : bool; (* Arc<AtomicBool> *)
}

let empty_registry =
  { owners = []; cloud_backends = []; connections = [];
    cloud_skills = []; cloud_task_epoch = 0;
    cloud_task_routing = false }

let new_registry cloud_backends =
  { empty_registry with cloud_backends }

let is_cloud registry owner = List.mem owner registry.cloud_backends

(* ThreadLabelStyle::from_is_cloud *)
let thread_label_is_cloud registry owner = is_cloud registry owner

let owner_of registry thread = List.assoc_opt thread registry.owners

(* observe: first owner wins; a conflicting later owner
   warns and returns false, same owner returns true. *)
let observe registry owner thread =
  match owner_of registry thread with
  | None ->
      ({ registry with owners = (thread, owner) :: registry.owners },
       true)
  | Some existing -> (registry, existing = owner)

let connected_cloud_owner registry =
  List.find_map
    (fun (owner, kind) ->
      if kind = Cloud_handle then Some owner else None)
    registry.connections

let connected_backends registry = List.map fst registry.connections

(* connect/disconnect replace/drop the handle and store
   routing = a cloud connection exists, Relaxed. *)
let connect registry owner kind =
  let connections =
    (owner, kind)
    :: List.filter (fun (o, _) -> o <> owner) registry.connections
  in
  let registry = { registry with connections } in
  { registry with
    cloud_task_routing = connected_cloud_owner registry <> None }

let disconnect registry owner =
  let connections =
    List.filter (fun (o, _) -> o <> owner) registry.connections
  in
  let registry = { registry with connections } in
  { registry with
    cloud_task_routing = connected_cloud_owner registry <> None }

let request_handle_kind registry owner =
  List.assoc_opt owner registry.connections

(* thread_path_convention: owner -> live handle ->
   Platform::from_platform_os(platform_os).path_convention;
   any missing step is None.  Convention injected. *)
let thread_path_convention registry thread convention_of_owner =
  match owner_of registry thread with
  | None -> None
  | Some owner ->
      if request_handle_kind registry owner = None then None
      else convention_of_owner owner

(* ---- cloud account skills ---- *)
let skills_state registry owner =
  List.assoc_opt owner registry.cloud_skills

let cloud_skills_ready registry owner =
  match skills_state registry owner with
  | Some state -> state.complete
  | None -> false

let skill_lookup registry owner =
  match skills_state registry owner with
  | Some state -> state.pending
  | None -> None

(* begin_skill_lookup: an in-flight lookup blocks a new
   one (None); otherwise mint Uuid, creating state. *)
let begin_skill_lookup registry owner new_id =
  if skill_lookup registry owner <> None then (registry, None)
  else
    let state =
      match skills_state registry owner with
      | Some state -> { state with pending = Some new_id }
      | None -> { empty_cloud_account_skills with pending = Some new_id }
    in
    let cloud_skills =
      (owner, state)
      :: List.filter (fun (o, _) -> o <> owner) registry.cloud_skills
    in
    ({ registry with cloud_skills }, Some new_id)

(* cloud_access_is_current: connection is a Cloud handle
   whose model catalog is still current. *)
let cloud_access_is_current registry owner catalog_current =
  request_handle_kind registry owner = Some Cloud_handle
  && catalog_current

(* preload: refresh only when not already complete
   (a loaded empty list still counts complete). *)
let preload_plan registry owner =
  if cloud_skills_ready registry owner then `Already_ready
  else `Refresh

(* revalidate: only a Cloud handle is checked; starts
   and manual resumes can succeed with a stale login. *)
let revalidate_plan = function
  | Cloud_handle -> `Check_preview_login
  | Remote_handle | Local_handle -> `Skip

type login_check_plan =
  | No_state (* no skills entry: return *)
  | Already_checking
  | Fast_current (* within frame interval, still current *)
  | Fast_lost (* within frame interval, access lost *)
  | Slow_spawn (* hide rows, publish, spawn 15s check *)

let login_check_plan registry owner fast_result =
  match skills_state registry owner with
  | None -> No_state
  | Some state ->
      if state.checking <> None then Already_checking
      else
        match fast_result with
        | Some true -> Fast_current
        | Some false -> Fast_lost
        | None -> Slow_spawn

(* Slow check completion: timeout counts as not current
   (unwrap_or false); event carries backend+check_id. *)
let slow_login_result = function
  | Some current -> current
  | None -> false

(* finish_cloud_login_check: only the recorded check id
   settles; current + access still current republishes,
   anything else loses access.  Stale id is a no-op. *)
type login_finish_plan =
  | Login_finish_ignored
  | Login_finish_republish
  | Login_finish_access_lost

let login_finish_plan registry owner id current access_current =
  match skills_state registry owner with
  | Some state when state.checking = Some id ->
      if current && access_current then Login_finish_republish
      else Login_finish_access_lost
  | _ -> Login_finish_ignored

(* discard_revoked: entry exists but access no longer
   current -> access lost.  bind = discard, then set
   visible rows on the chat widget. *)
let discard_revoked_plan registry owner access_current =
  skills_state registry owner <> None && not access_current

(* visible rows: hidden while a login check is pending;
   missing state is the empty list. *)
let visible_cloud_skills registry owner =
  match skills_state registry owner with
  | Some state when state.checking = None -> state.rows
  | _ -> []

(* retire_cloud_state order: (1) cloud-file documents in
   every sidebar whose backend passes retire_files get
   connection_replaced; (2) if a cloud owner is still
   connected, reset cloud_task_epoch and clear task
   search (query None, cloud true, empty) in every view
   incl. voice; (3) remove skills entry, publish if it
   existed.  cloud_connection_lost retires only that
   backend's files; cloud_account_access_lost retires
   all (local and cloud share the saved login). *)
type retire_plan = {
  retire_file_backends : [ `Only_owner | `All ];
  reset_epoch_and_clear_search : bool;
  remove_and_publish_skills : bool;
}

let retire_plan registry owner scope =
  { retire_file_backends = scope;
    reset_epoch_and_clear_search =
      connected_cloud_owner registry <> None;
    remove_and_publish_skills =
      skills_state registry owner <> None }

(* invalidate: reset catalog/rows/complete/pending but
   keep checking, then publish; no entry, no-op. *)
let invalidate_skills state =
  { empty_cloud_account_skills with checking = state.checking }

(* finish_cloud_account_skills order: no entry or stale
   request id -> return; access no longer current ->
   access lost (pending not cleared first); else clear
   pending, Ok merges catalog (complete = update
   complete) and publishes only if rows changed, Err
   invalidates (keeping checking) and warns the error. *)
type skills_finish_plan =
  | Skills_finish_ignored
  | Skills_finish_access_lost
  | Skills_finish_publish
  | Skills_finish_unchanged
  | Skills_finish_error_invalidate

let skills_finish_plan registry owner request_id access_current
    result rows_changed =
  match skills_state registry owner with
  | None -> Skills_finish_ignored
  | Some state ->
      if state.pending <> Some request_id then Skills_finish_ignored
      else if not access_current then Skills_finish_access_lost
      else
        match result with
        | `Error -> Skills_finish_error_invalidate
        | `Ok -> if rows_changed then Skills_finish_publish
                 else Skills_finish_unchanged

(* publish: only displayed editors whose key backend (or
   the selected backend for keyless editors) is owner. *)
let publish_targets owner selected editor_keys =
  List.filter
    (fun key ->
      (match key with None -> selected | Some backend -> backend)
      = owner)
    editor_keys

(* register_discovered_cloud: existing slot keeps thread
   ownership and local choices but retires revoked
   handles (disconnect, cancel overview refresh, reset
   cloud rows, replace session, resume events, spawn
   old shutdown); new owner joins cloud_backends, gets
   Cloud-target settings with local settings cloned,
   preference key "cloud".  Either way connect the
   registered session, announce cloud tasks available,
   and refresh the overview when it is open/present and
   a handle exists.  The active conversation and its
   draft are not replaced. *)
type discovered_cloud_plan =
  | Replace_existing_slot
  | Register_new_cloud_backend

let discovered_cloud_plan has_slot =
  if has_slot then Replace_existing_slot
  else Register_new_cloud_backend

let discovered_overview_refresh ~overview_open ~overview_present
    ~has_handle =
  (overview_open || overview_present) && has_handle

(* ---- BackendSessions collection ---- *)
(* Initial sessions usable immediately; optional cloud
   discovery polled alongside input.  Daemon recovery
   revokes the old cloud permit, so discovery must be
   repeatable.  Singleton: no others, no discovery,
   login check = preview_login_is_current spawn. *)
type initial_sessions = {
  has_others : bool;
  discover_cloud : bool;
  check_is_preview_login : bool;
}

let singleton_initial =
  { has_others = false; discover_cloud = false;
    check_is_preview_login = true }

(* next_discovered_cloud: retain candidate across input
   events; loading None ends; candidate without a Cloud
   handle is invalid; valid = login confirmed AND model
   catalog current; candidate is taken either way. *)
type discovered_candidate_plan =
  | Discovery_ended
  | Candidate_invalid_non_cloud
  | Candidate_checked of bool

let discovered_candidate_plan ~has_candidate ~loading_result
    ~is_cloud_handle ~login_confirmed ~catalog_current =
  if (not has_candidate) && not loading_result then Discovery_ended
  else if not is_cloud_handle then Candidate_invalid_non_cloud
  else Candidate_checked (login_confirmed && catalog_current)

(* confirm_cloud_login: a buffered false delivered while
   a modal owned input is discarded as false at once;
   starting yields first so queued input wins; only a
   Some true completion trusts the login.  In-flight
   reads are kept across keys. *)
type confirm_login_plan =
  | Buffered_false_reject
  | Yield_then_start
  | Await_pending

let confirm_login_plan ~buffered_false ~has_pending =
  if buffered_false then Buffered_false_reject
  else if not has_pending then Yield_then_start
  else Await_pending

let confirm_login_result = function Some true -> true | _ -> false

type session_entry = {
  backend : string;
  preference_key : string option;
  listening : bool;
  pending_events : string list; (* queued event tags *)
  side_startup : string list;
  uses_remote_workspace : bool;
  remote_closed : bool;
  has_network_policy : bool;
}

type sessions = {
  entries : session_entry list; (* append-only, slot = index *)
  rediscover_cloud : bool;
  next_source : int;
}

let new_sessions first =
  { entries = [ first ]; rediscover_cloud = true; next_source = 0 }

(* insert asserts the backend is not already present;
   new entries listen with empty queues, no key. *)
let insert_plan sessions backend =
  not (List.exists (fun e -> e.backend = backend) sessions.entries)

let slot_of sessions backend =
  let rec go index = function
    | [] -> None
    | entry :: rest ->
        if entry.backend = backend then Some index
        else go (index + 1) rest
  in
  go 0 sessions.entries

let entry_at sessions slot = List.nth sessions.entries slot

(* picker_views: request views of listening entries only,
   in registration order. *)
let picker_backends sessions =
  List.filter_map
    (fun e -> if e.listening then Some e.backend else None)
    sessions.entries

(* displayed_name: silent when not listening; Cloud
   target is "Cloud", slot 0 is "Local", later slots
   are "Connection {index+1}". *)
let displayed_name sessions slot is_cloud_target =
  let entry = entry_at sessions slot in
  if not entry.listening then None
  else if is_cloud_target then Some cloud_display_name
  else if slot = 0 then Some local_display_name
  else Some (connection_display_prefix ^ string_of_int (slot + 1))

(* set_preference_key asserts: non-empty, bytes all
   ASCII alphanumeric or ._- ; unique across entries;
   slot has no key yet.  Key is a stable nonsecret name
   supplied by the registrar. *)
let preference_key_shape_ok key =
  key <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || c = '.' || c = '_'
         || c = '-')
       key

let set_preference_key_plan sessions slot key =
  preference_key_shape_ok key
  && List.for_all (fun e -> e.preference_key <> Some key)
       sessions.entries
  && (entry_at sessions slot).preference_key = None

(* preferred_listening_backend: listening entry with the
   preference key, else first listening, else None. *)
let preferred_listening_backend sessions preference =
  let listening =
    List.filter (fun e -> e.listening) sessions.entries
  in
  let preferred =
    match preference with
    | None -> None
    | Some key ->
        List.find_opt (fun e -> e.preference_key = Some key)
          listening
  in
  match preferred with
  | Some entry -> Some entry.backend
  | None ->
      (match listening with
       | entry :: _ -> Some entry.backend
       | [] -> None)

(* next_listening_backend: cycle registration order after
   current, wrapping, excluding current itself. *)
let next_listening_backend sessions current =
  match slot_of sessions current with
  | None -> None
  | Some index ->
      let count = List.length sessions.entries in
      let rec go offset =
        if offset >= count then None
        else
          let entry =
            List.nth sessions.entries ((index + offset) mod count)
          in
          if entry.listening then Some entry.backend
          else go (offset + 1)
      in
      go 1

(* local_slot: first listening non-remote-workspace. *)
let local_slot sessions =
  let rec go index = function
    | [] -> None
    | entry :: rest ->
        if entry.listening && not entry.uses_remote_workspace
        then Some index
        else go (index + 1) rest
  in
  go 0 sessions.entries

let is_listening sessions backend =
  match slot_of sessions backend with
  | Some slot -> (entry_at sessions slot).listening
  | None -> false

(* accepts_requests: listening and not a closed Remote
   handle (selection can precede the disconnect poll). *)
let accepts_requests sessions slot =
  let entry = entry_at sessions slot in
  entry.listening && not entry.remote_closed

(* replay_ready_side_startup: selected backend's deferred
   side-startup events that no longer defer move, in
   order, onto pending_events. *)
let replay_ready ~deferred ~still_deferred =
  List.filter (fun e -> not (List.mem e still_deferred)) deferred

(* defer_side_startup: unknown backend drops the event. *)
let defer_side_startup_plan sessions backend =
  slot_of sessions backend <> None

(* resume_events: unknown owner no-op; network policy
   re-arms cloud rediscovery (daemon recovery revokes
   the old permit); listening again, both queues clear. *)
let resume_events_plan sessions backend =
  match slot_of sessions backend with
  | None -> None
  | Some slot ->
      Some
        { sessions with
          rediscover_cloud =
            sessions.rediscover_cloud
            || (entry_at sessions slot).has_network_policy }

(* next_event fair poll, in order per entry starting at
   next_source (round-robin): skip non-listening or the
   paused backend; request owner drains pending_events
   first, others poll the session (cancellation-safe
   queues); a non-owner ServerRequest that is not a
   DynamicToolCall is queued to pending, wakes, and the
   scan continues; ServerRequestResolved purges matching
   pending requests; None/Disconnected clears pending;
   listening := event present; next_source advances past
   the served entry.  All pending -> Poll::Pending. *)
type polled_event_kind =
  | Polled_none
  | Polled_disconnected
  | Polled_server_request of bool (* is dynamic tool call *)
  | Polled_request_resolved
  | Polled_other

type next_event_plan =
  | Skip_entry
  | Queue_foreign_request_and_continue
  | Serve_event of { clear_pending : bool; keep_listening : bool }

let next_event_plan ~listening ~paused ~is_request_owner kind =
  if (not listening) || paused then Skip_entry
  else
    match kind with
    | Polled_server_request false when not is_request_owner ->
        Queue_foreign_request_and_continue
    | Polled_none | Polled_disconnected ->
        Serve_event { clear_pending = true; keep_listening = false }
    | Polled_server_request _ | Polled_request_resolved
    | Polled_other ->
        Serve_event { clear_pending = false; keep_listening = true }

let next_source_after ~index ~count = (index + 1) mod count

let poll_order ~next_source ~count =
  List.init count (fun offset -> (next_source + offset) mod count)

(* next_update: ready background reconnects win over
   session events; a panicked reconnect task becomes
   Err; the attempt is removed once delivered.  Losing
   a select race only drops the poll. *)
type backend_update_kind = Update_event | Update_reconnected

let next_update_plan ~reconnect_ready =
  if reconnect_ready then Update_reconnected else Update_event

(* shutdown: every entry in order; first error wins,
   later errors are dropped. *)
let shutdown_result errors =
  match List.filter_map (fun e -> e) errors with
  | [] -> Ok ()
  | first :: _ -> Error first

let app_backend_registry_sessions_pins_hold =
  let registry = new_registry [ "cloud" ] in
  let registry, first = observe registry "cloud" "t1" in
  let _, conflict = observe registry "local" "t1" in
  let registry = connect registry "cloud" Cloud_handle in
  let registry, lookup = begin_skill_lookup registry "cloud" "u1" in
  let _, second_lookup = begin_skill_lookup registry "cloud" "u2" in
  first && not conflict && registry.cloud_task_routing
  && lookup = Some "u1" && second_lookup = None
  && visible_cloud_skills registry "cloud" = []
  && preference_key_shape_ok "cloud-1.x_y"
  && not (preference_key_shape_ok "cloud key")
  && next_source_after ~index:2 ~count:3 = 0
  && poll_order ~next_source:1 ~count:3 = [ 1; 2; 0 ]
  && confirm_login_result (Some true)
  && not (confirm_login_result None)
  && shutdown_result [ None; Some "e1"; Some "e2" ] = Error "e1"
