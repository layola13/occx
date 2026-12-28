(* App backend threads + polled backend events.
   Upstream (52baeae): app/backend_threads.rs (553) +
   app/backend_events.rs (369).
   Transcription only (hard rule until 2026-12-24
   07:36 CST; no network/login/debug/pty).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor/draft,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape, tui_util width/grapheme.
   ococ has no parked subscription stores, side-thread
   channels, per-backend event ownership routing, or
   cloud inventory invalidation; new-written codex
   surface.  0 lines moved.
   Approximations: BackendId/ThreadId/ThreadKey strings
   and pairs, notification kinds as tags, async store
   locks/unsubscribe as decision plans, views injected. *)

(* ---- wording copied 1:1 ---- *)
let unsubscribe_idle_warn = "failed to unsubscribe idle parked thread"
let foreign_backend_event_warn =
  "ignoring server event from a different backend"

(* ---- BackendThreads retained state ---- *)
(* Field inventory transcribed as data: overview,
   thread_event_channels, input_states (saved composer
   input), parked_stores, thread_event_listener_tasks,
   agents, pending_server_profiles (in-flight remote
   selections), rename_errors, pending_feedback,
   renames, side_threads, sidebars (per optional
   thread), abandoned_side_threads,
   pending_realtime_speech_replay,
   pending_realtime_transcript_replay,
   realtime_replay_order, background_voice_error,
   temporary_structured_requests, pending_thread_titles,
   pending_app_server_requests, dynamic_tool_tasks,
   turn_tips, dots. *)
let backend_threads_fields =
  [ "overview"; "thread_event_channels"; "input_states";
    "parked_stores"; "thread_event_listener_tasks"; "agents";
    "pending_server_profiles"; "rename_errors";
    "pending_feedback"; "renames"; "side_threads"; "sidebars";
    "abandoned_side_threads"; "pending_realtime_speech_replay";
    "pending_realtime_transcript_replay"; "realtime_replay_order";
    "background_voice_error"; "temporary_structured_requests";
    "pending_thread_titles"; "pending_app_server_requests";
    "dynamic_tool_tasks"; "turn_tips"; "dots" ]

(* ParkedSubscription: store + invalidated key.  A
   connector update can discard the editor while the
   server is still subscribed; child activity stays
   with this exact store until unsubscribe/replacement. *)
type parked_subscription = {
  store_id : string;
  invalidated : (string * string) option; (* ThreadKey *)
}

let new_parked_subscription store_id =
  { store_id; invalidated = None }

(* side_channel: channel exists, belongs to the key's
   backend, and the thread is a side thread. *)
let side_channel_plan ~has_channel ~channel_backend ~key_backend
    ~is_side_thread =
  has_channel && channel_backend = Some key_backend && is_side_thread

(* live_side_channel: attachment Live, not archived,
   history not possibly incomplete. *)
let live_side_channel_plan ~is_side_channel ~attachment_live
    ~archived ~history_may_be_incomplete =
  is_side_channel && attachment_live && not archived
  && not history_may_be_incomplete

(* retains_side_view: live channel, view receives from
   its store, view can park. *)
let retains_side_view_plan ~live_channel ~receives_from_store
    ~can_park =
  live_channel && receives_from_store && can_park

(* prune_parked_stores: not invalidated, no view owns
   the parked view for that store, and no parked turn
   (an outgoing cloud probe can settle idle without
   another notification) -> retire. *)
let prune_parked_plan ~invalidated ~view_owns ~has_parked_turn =
  (not invalidated) && (not view_owns) && not has_parked_turn

(* retire_parked_subscription: removing the store also
   removes the agent root; absent key is a no-op.
   Successful handoffs take the original store and keep
   the tree; all other releases retire both, including
   when the editor is already gone. *)
let retire_parked_plan ~present = present

(* forget_parked_stores: every key of that owner. *)
let forget_parked_keys owner keys =
  List.filter (fun (backend, _) -> backend = owner) keys

(* ---- capture / restore parked agents ---- *)
(* capture_agents_for_navigation: voice owner blocks all;
   per visible agent thread except root itself, side
   threads, pending server profiles, foreign-owned, or
   unparkable views: set task_root + ParkedView::Agent
   and ensure a dispatched-requests entry (hand off the
   subscription even if the agent already finished). *)
type capture_agent_guard = {
  voice_owner_present : bool;
  is_root : bool;
  is_side_thread : bool;
  has_pending_profile : bool;
  owner_ok : bool;
  can_park_view : bool;
  has_view : bool;
}

let capture_agent_plan guard =
  (not guard.voice_owner_present) && not guard.is_root
  && not guard.is_side_thread && not guard.has_pending_profile
  && guard.owner_ok && guard.can_park_view && guard.has_view

(* restore_parked_agents: only for the current task
   root; per visible agent not closed, without a live
   channel, owner ok, view parked as Agent for this
   root, parked store present and view receives from
   it: rebuild channel from the original store (backend
   set), drop parked store, unpark.  This returns the
   original subscription to normal routing before
   replaying approvals. *)
type restore_agent_guard = {
  is_current_root : bool;
  is_closed : bool;
  has_channel : bool;
  owner_ok : bool;
  parked_as_agent : bool;
  view_task_root_matches : bool;
  has_parked_store : bool;
  receives_from_parked : bool;
}

let restore_agent_plan guard =
  guard.is_current_root && not guard.is_closed
  && not guard.has_channel && guard.owner_ok
  && guard.parked_as_agent && guard.view_task_root_matches
  && guard.has_parked_store && guard.receives_from_parked

(* ---- unsubscribe / release idle threads ---- *)
(* unsubscribe_idle_thread: Cloud handle asks
   unsubscribe_if_idle; a pending turn keeps the source
   store (pending_cloud_turn set + poll, dispatched
   entry ensured, ownership observed first) and returns
   Ok(false) -- the native worker can see a turn start
   while the TUI awaits the destination.  Non-cloud
   unsubscribes directly.  Otherwise forget the parked
   root and return Ok(true).  Errors propagate. *)
type unsubscribe_plan =
  | Keep_pending_cloud_turn (* Ok false *)
  | Forget_parked_root (* Ok true *)

let unsubscribe_plan ~is_cloud ~pending_turn =
  if is_cloud && pending_turn then Keep_pending_cloud_turn
  else Forget_parked_root

(* detach_idle_threads_for_navigation: ensure dispatched
   entries for channels that are not the local
   destination, not side threads, not being prepared as
   saved openings, not foreign-backend, with an active
   turn or pending replay requests, and ownership
   observed; then release with detach_current true. *)
type detach_channel_guard = {
  is_local_destination : bool;
  is_side_thread : bool;
  saved_opening_preparing : bool;
  foreign_backend : bool;
  has_active_turn : bool;
  has_pending_replay : bool;
  observe_ok : bool;
}

let detach_channel_plan guard =
  (not guard.is_local_destination) && not guard.is_side_thread
  && not guard.saved_opening_preparing && not guard.foreign_backend
  && (guard.has_active_turn || guard.has_pending_replay)
  && guard.observe_ok

(* release_idle_threads sweep exclusions per parked
   store: destination, cloud-row member, foreign owner,
   currently displayed, live channel present, dispatched
   requests, side pair, blank session; view present but
   not receiving / cannot park / focus updates pending /
   unsent input / user turn pending-or-running; store
   has parked turn or pending replay.  Root resolution:
   invalidated key else view task_root, else skip;
   non-root keys are agents, released after roots. *)
type release_guard = {
  is_destination : bool;
  in_cloud_rows : bool;
  foreign_owner : bool;
  is_current : bool;
  has_channel : bool;
  has_requests : bool;
  has_side_pair : bool;
  is_blank_session : bool;
  view_blocks : bool;
  store_busy : bool;
}

let release_candidate_plan guard =
  (not guard.is_destination) && not guard.in_cloud_rows
  && not guard.foreign_owner && not guard.is_current
  && not guard.has_channel && not guard.has_requests
  && not guard.has_side_pair && not guard.is_blank_session
  && not guard.view_blocks && not guard.store_busy

(* Root idle rule: parked_at from ParkedView::Root, or
   None when invalidated, else skip; a parked root with
   pending approvals stays; idle when no child is
   running or has requests (store tracks root turn,
   navigation tracks children).  Idle sorted by
   parked_at; only a reusable widget (Some parked_at)
   may occupy the warm slot: newest such root is kept.
   Cloud-row switching (strong_count > 0) defers the
   whole sweep.  detach_current runs first when asked. *)
let release_sweep_deferred ~cloud_switching_count =
  cloud_switching_count > 0

let root_idle_plan ~has_parked_at ~invalidated
    ~has_pending_approvals ~child_active =
  if has_parked_at && has_pending_approvals then false
  else if (not has_parked_at) && not invalidated then false
  else not child_active

(* warm slot: drop the last idle root only when it has
   Some parked_at; invalidated (None) roots all go. *)
let warm_slot_kept idle_parked_ats =
  match List.rev idle_parked_ats with
  | Some _ :: _ -> true
  | _ -> false

(* Agent release guard: skip while its root is the
   destination, the current task root, or still parked.
   Ok(true): abort listener + drop dispatched entry.
   Ok(false): leave for next sweep.  Err: warn wording
   above, subscription stays for the next sweep. *)
let agent_release_plan ~root_is_destination ~root_is_task_root
    ~root_still_parked =
  (not root_is_destination) && not root_is_task_root
  && not root_still_parked

type release_outcome =
  | Released_abort_listener
  | Kept_for_next_sweep
  | Warned_kept_for_next_sweep

let release_outcome = function
  | `Ok_true -> Released_abort_listener
  | `Ok_false -> Kept_for_next_sweep
  | `Error -> Warned_kept_for_next_sweep

(* ---- observe_parked_root_event ---- *)
(* Order: observe_cloud_row first; a cloud-inventory
   ThreadClosed for a cloud-row thread whose channel is
   unowned or this owner's marks a history gap (parked
   foreground stream needs a new snapshot before
   local-only promotion); empty parked stores stop. *)
let cloud_closed_gap_plan ~is_inventory_closed ~in_cloud_rows
    ~channel_backend ~owner =
  is_inventory_closed && in_cloud_rows
  && (channel_backend = None || channel_backend = Some owner)

type parked_event_kind =
  | Parked_notification
  | Parked_inventory_notification
  | Parked_lagged_or_disconnected
  | Parked_stream_disconnected
  | Parked_stream_reconnected
  | Parked_inventory_none
  | Parked_server_request

type parked_event_plan =
  | Forget_all_parked_and_invalidate_views
  | Forget_one_parked_root
  | Ignore_parked_event
  | Route_parked_notification

let parked_event_plan = function
  | Parked_lagged_or_disconnected ->
      Forget_all_parked_and_invalidate_views
  | Parked_stream_disconnected | Parked_stream_reconnected ->
      Forget_one_parked_root
  | Parked_inventory_none | Parked_server_request ->
      Ignore_parked_event
  | Parked_notification | Parked_inventory_notification ->
      Route_parked_notification

(* Non-thread-target notifications (non-inventory only):
   AccountUpdated/AppListUpdated invalidate parked
   views; AccountRateLimitsUpdated from a non-selected
   backend pushes the rolling snapshot to parked views
   of that backend; inventory non-thread is ignored. *)
type parked_untargeted_plan =
  | Invalidate_parked_views
  | Push_rate_limit_snapshot
  | Ignore_untargeted

let parked_untargeted_plan ~inventory ~kind ~owner_is_selected =
  if inventory then Ignore_untargeted
  else
    match kind with
    | `Account_updated | `App_list_updated ->
        Invalidate_parked_views
    | `Rate_limits_updated ->
        if owner_is_selected then Ignore_untargeted
        else Push_rate_limit_snapshot
    | `Other -> Ignore_untargeted

(* Inventory ThreadClosed forgets the parked root.
   Inventory otherwise affects the stream only for
   ThreadArchived/ThreadDeleted (rows report status;
   only removals end a stream).  Discarded-fragment
   replays and repeated preloaded cloud history return
   early.  Then observe, subagent/spawn tracking,
   child lifecycle; non-stream events stop there. *)
let inventory_affects_stream kind =
  match kind with
  | `Thread_archived | `Thread_deleted -> true
  | _ -> false

let parked_stream_early_return ~replays_discarded_fragment
    ~preloaded_repeats_cloud_history =
  replays_discarded_fragment || preloaded_repeats_cloud_history

(* After routing: invalidate the parked view when not
   received, or for ThreadReverted / ThreadSettings-
   Updated / ThreadProjectUpdated / ThreadAttachment-
   Updated / ThreadStarted / TurnModerationMetadata /
   ThreadRealtimeStarted; else background delivery. *)
let parked_invalidate_kinds =
  [ "ThreadReverted"; "ThreadSettingsUpdated";
    "ThreadProjectUpdated"; "ThreadAttachmentUpdated";
    "ThreadStarted"; "TurnModerationMetadata";
    "ThreadRealtimeStarted" ]

let parked_delivery_plan ~receives ~kind =
  if (not receives) || List.mem kind parked_invalidate_kinds
  then `Invalidate_view
  else `Background_delivery

(* observe_parked_notification: no parked store -> false.
   subscribed = view owns store or invalidated.  Poll
   cloud turn, push notification.  Unexpected TurnStarted
   (no cloud probe, active turn differs or none while
   unsubscribed): subscribed marks buffer_truncated and
   returns false (missing completion invalidates replay,
   server still owns stream).  Ended (archived/closed/
   deleted), unexpected start, or unsubscribed with
   truncated buffer / no parked turn retires the
   subscription and returns false.  Else returns
   has_view.  Replay-only stores end with their turn;
   subscribed roots continue across turn boundaries. *)
type parked_observe_plan =
  | Parked_observe_absent
  | Parked_observe_truncated_keep
  | Parked_observe_retire
  | Parked_observe_received of bool

let parked_observe_plan ~has_store ~has_view ~invalidated ~ended
    ~unexpected_start ~buffer_truncated ~has_parked_turn =
  if not has_store then Parked_observe_absent
  else
    let subscribed = has_view || invalidated in
    if unexpected_start && subscribed then Parked_observe_truncated_keep
    else if ended || unexpected_start
            || ((not subscribed)
                && (buffer_truncated || not has_parked_turn))
    then Parked_observe_retire
    else Parked_observe_received has_view

let unexpected_turn_start ~has_cloud_probe ~active_turn
    ~started_turn ~subscribed =
  (not has_cloud_probe)
  &&
  match active_turn with
  | None -> not subscribed
  | Some active -> active <> started_turn

(* ---- disconnect_backend (backend_events.rs) ---- *)
(* Order: cloud_connection_lost, registry disconnect,
   drop pending toggles of owner, take pending pin
   change of owner, invalidate side subscriptions,
   clear local-file path actions in owner's sidebar
   documents, retire subscriptions of non-selected
   views of owner. *)
let disconnect_steps =
  [ "cloud_connection_lost"; "registry_disconnect";
    "retain_pending_toggles"; "take_pending_pin_change";
    "invalidate_side_subscriptions";
    "clear_sidebar_local_files"; "retire_nonselected_views" ]

(* invalidate_side_subscriptions: channels of owner that
   are side threads mark a history gap and retire the
   passive subscription; owned side channels survive
   navigation even if the editor was dropped. *)
let invalidate_side_plan ~channel_backend ~owner ~is_side_thread =
  channel_backend = Some owner && is_side_thread

(* observe_background_side_notification: resolutions
   already reached their ledger (skip); no side channel
   skip; push to store; ThreadClosed/ThreadReverted/
   ThreadSettingsUpdated note a stream gap; retained
   side view gets background handling, else retire. *)
let background_side_plan ~is_resolution ~has_side_channel ~kind
    ~retains_view =
  if is_resolution || not has_side_channel then `Skip
  else if retains_view then
    `Store_and_handle
      (List.mem kind
         [ "ThreadClosed"; "ThreadReverted";
           "ThreadSettingsUpdated" ])
  else
    `Store_and_retire
      (List.mem kind
         [ "ThreadClosed"; "ThreadReverted";
           "ThreadSettingsUpdated" ])

(* ---- handle_polled_backend_event routing ---- *)
(* Same-backend pre-pass (before selection routing):
   ExternalAgentConfigImportCompleted refreshes parked
   plugin inventory; SkillsChanged fans out to
   non-selected views of that backend. *)
let polled_prepass_plan ~event_is_session_backend ~kind =
  if not event_is_session_backend then `None
  else
    match kind with
    | `External_agent_config_import_completed ->
        `Refresh_parked_plugins
    | `Skills_changed -> `Fan_out_nonselected_views
    | `Other -> `None

(* Selected backend: handle_backend_event (foreign
   backend there warns wording above and returns).
   Non-selected: foreign to the session also returns;
   rename observation may consume; parked-root observe;
   CloudInventoryChanged invalidates inventory and
   returns; cancel stale tools; lifecycle =
   archived/deleted/unarchived; inventory invalidated =
   AccountUpdated or Lagged; AppListUpdated refreshes
   connector directories; inventory invalidation also
   invalidates side subscriptions; lifecycle, inventory
   or Disconnected cancels overview refresh + resets
   discovery. *)
type polled_route =
  | Route_selected
  | Route_foreign_return
  | Route_background_observe

let polled_route ~selected_backend ~event_backend ~session_backend =
  if selected_backend = event_backend then Route_selected
  else if event_backend <> session_backend then Route_foreign_return
  else Route_background_observe

let lifecycle_changed kind =
  List.mem kind
    [ "ThreadArchived"; "ThreadDeleted"; "ThreadUnarchived" ]

let inventory_invalidated ~kind ~lagged =
  kind = "AccountUpdated" || lagged

let overview_reset_plan ~lifecycle ~inventory ~disconnected =
  lifecycle || inventory || disconnected

(* Thread-target background handling, owner-gated:
   ServerRequestResolved drops the dispatched request,
   resolves pending app-server request, pushes to the
   channel store, repaints overview; temporary
   structured request sender gets ItemCompleted/
   TurnCompleted and returns; side-chat observation
   drops input state; background side observe;
   establishing notifications record ownership;
   confirmed user message reconciles input client ids;
   overview refresh tracked for lifecycle/establishes/
   unused-startup/status/section/name/read-state;
   ThreadStatusChanged forwards to dynamic tools;
   ThreadSettingsUpdated invalidates search starts and
   updates retained blank settings; background voice
   delivery when owner matches or is unknown, else a
   pending realtime transcript final is retained. *)
let overview_track_plan ~lifecycle ~establishes ~unused_startup
    ~kind =
  lifecycle || establishes || unused_startup
  || List.mem kind
       [ "ThreadStatusChanged"; "ThreadSectionChanged";
         "ThreadNameUpdated"; "ThreadReadStateChanged" ]

let temporary_structured_plan ~owner_matches ~has_sender ~kind =
  owner_matches && has_sender
  && (kind = "ItemCompleted" || kind = "TurnCompleted")

let voice_delivery_plan ~voice_thread_matches ~owner =
  voice_thread_matches
  && (owner = None || owner = Some `Event_backend)

(* Tail: lifecycle or tracked refresh refreshes changed
   overview threads; else inventory invalidation with
   an overview selection and a live handle starts a
   refresh for that backend. *)
type polled_tail_plan =
  | Refresh_changed_threads
  | Start_backend_refresh
  | No_tail_action

let polled_tail_plan ~lifecycle ~refresh_overview ~inventory
    ~overview_selected ~has_handle =
  if lifecycle || refresh_overview then Refresh_changed_threads
  else if inventory && overview_selected && has_handle
  then Start_backend_refresh
  else No_tail_action

(* ---- cloud inventory invalidation / polling ---- *)
(* invalidate_cloud_inventory: non-cloud thread-params
   mode or ThreadClosed lifecycle returns (native
   release hints consumed by parked-root observe);
   no lifecycle invalidates search starts; archived/
   unarchived/status lifecycle with observed ownership
   tracks + repaints, and a status change for a known
   overview thread returns early; refresh pending marks
   dirty and returns; else clear dirty, mark
   refresh-recent, refresh now if this owner is the
   visible cloud inventory owner. *)
type cloud_inventory_plan =
  | Cloud_inventory_ignored
  | Cloud_inventory_status_known_return
  | Cloud_inventory_mark_dirty
  | Cloud_inventory_refresh_recent of bool

let cloud_inventory_plan ~is_cloud_mode ~lifecycle_kind
    ~status_known_thread ~refresh_pending ~visible_owner =
  if (not is_cloud_mode) || lifecycle_kind = Some "ThreadClosed"
  then Cloud_inventory_ignored
  else if lifecycle_kind = Some "ThreadStatusChanged"
          && status_known_thread
  then Cloud_inventory_status_known_return
  else if refresh_pending then Cloud_inventory_mark_dirty
  else Cloud_inventory_refresh_recent visible_owner

(* visible_cloud_inventory_owner: connected cloud owner
   when (not selected, or not offline) and overview has
   a selection. *)
let visible_cloud_owner_plan ~has_cloud_owner ~selected_is_owner
    ~offline ~overview_selected =
  has_cloud_owner
  && ((not selected_is_owner) || not offline)
  && overview_selected

(* poll_cloud_inventory: active refresh or not the
   visible owner returns; otherwise refresh unless
   nothing pending/dirty/recent, initialized, attached,
   and no pin check due. *)
let poll_cloud_inventory_plan ~active_refresh ~is_visible_owner
    ~refresh_pending ~dirty ~refresh_recent ~initialized ~attached
    ~pin_check_due =
  if active_refresh || not is_visible_owner then false
  else
    not
      ((not refresh_pending) && (not dirty)
       && not refresh_recent && initialized && attached
       && not pin_check_due)

let app_backend_threads_events_pins_hold =
  List.length backend_threads_fields = 23
  && capture_agent_plan
       { voice_owner_present = false; is_root = false;
         is_side_thread = false; has_pending_profile = false;
         owner_ok = true; can_park_view = true; has_view = true }
  && unsubscribe_plan ~is_cloud:true ~pending_turn:true
     = Keep_pending_cloud_turn
  && unsubscribe_plan ~is_cloud:false ~pending_turn:true
     = Forget_parked_root
  && warm_slot_kept [ None; Some 3 ] && not (warm_slot_kept [ None ])
  && parked_event_plan Parked_lagged_or_disconnected
     = Forget_all_parked_and_invalidate_views
  && inventory_affects_stream `Thread_deleted
  && not (inventory_affects_stream `Thread_status_changed)
  && polled_route ~selected_backend:"a" ~event_backend:"b"
       ~session_backend:"b" = Route_background_observe
  && poll_cloud_inventory_plan ~active_refresh:false
       ~is_visible_owner:true ~refresh_pending:false ~dirty:true
       ~refresh_recent:false ~initialized:true ~attached:true
       ~pin_check_due:false
