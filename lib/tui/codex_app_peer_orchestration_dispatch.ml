(* Peer app orchestration: event dispatch, thread
   routing, key input routing, view routing.
   Upstream (52baeae): app/event_dispatch.rs (2981),
   app/thread_routing.rs (2651), app/input.rs (1111),
   app/view_routing.rs (462).  Decision-order
   transcription: dispatch arms are represented as
   ordered plans; async/app-server effects injected.
   Transcription only; no pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape (unchanged), tui_util
   width/grapheme.  ococ has no AppEvent dispatch table,
   multi-thread channel routing or view-event deferral;
   new-written codex surface.  0 lines moved.
   Approximations: ThreadId/BackendId strings, AppEvent
   as tags, channels/handles injected, error formatting
   injected. *)

(* ---- wording / constants copied 1:1 ---- *)
let shutdown_first_exit_timeout_secs = 2
let realtime_stop_timeout_secs = 1
let max_pending_per_thread = 8
let thread_id_unavailable = "Thread ID unavailable."
let thread_id_label id = "Thread ID " ^ id
let open_task_before_action =
  "Open this task before using that action."
let nothing_to_copy = "Nothing to copy"
let no_active_thread = "No active thread is available."
let read_only_unavailable =
  "This conversation is read-only or unavailable; no operation was sent."
let not_available_yet thread_id =
  "Not available in TUI yet for thread " ^ thread_id ^ "."
let already_viewing label = "Already viewing " ^ label ^ "."
let main_default_label = "Main [default]"
let archive_needs_thread =
  "A thread must start before it can be archived."
let delete_needs_thread =
  "A thread must start before it can be deleted."
let archiving_hint = "Archiving…"
let voice_stop_request_prefix = "voice-stop-"
let mcp_login_request_prefix = "mcp-login-"
let plugins_request_prefix thread_id =
  "tui-plugins-" ^ thread_id
let dot_separate_dispatch =
  "Dot events have a separate dispatch path"
let picker_event_unwrapped = "picker event unwrapped"
let backend_selection_session_manager =
  "backend selection is handled by the session manager"

(* ---- event_dispatch.rs: handle_event order ---- *)
(* Normalization runs before the main match: scoped
   picker events unwrap, fork-ready normalizes, Dot
   events leave through their separate path, backend
   selection is owned by the session manager. *)
type dispatch_route =
  | Normalize_then_dispatch
  | Dot_separate_path
  | Session_manager_owned
  | Unreachable_picker_unwrapped

let dispatch_route = function
  | `Dot -> Dot_separate_path
  | `Backend_selection -> Session_manager_owned
  | `Scoped_model_picker | `Astra_selected ->
      Unreachable_picker_unwrapped
  | `Other -> Normalize_then_dispatch

(* Exit mode: first Ctrl-C arms shutdown with the 2s
   window; a second inside the window exits now. *)
type exit_plan =
  | Arm_shutdown of int (* timeout secs *)
  | Exit_now
  | Ignore_exit

let exit_plan ~armed ~within_window =
  if armed && within_window then Exit_now
  else if armed then Arm_shutdown shutdown_first_exit_timeout_secs
  else Arm_shutdown shutdown_first_exit_timeout_secs

let exit_plan_idle = Ignore_exit

(* Archive/delete guards: thread must have started;
   archive sets the footer hint before the request and
   restores on failure; delete has no progress hint. *)
type archive_plan =
  | Archive_reject of string
  | Archive_start of string (* footer hint *)
  | Archive_failed of string
  | Archive_done

let archive_plan ~thread_started ~error =
  match (thread_started, error) with
  | false, _ -> Archive_reject archive_needs_thread
  | true, Some e -> Archive_failed ("Failed to archive current thread: " ^ e)
  | true, None -> Archive_start archiving_hint

let delete_guard ~thread_started =
  if thread_started then None else Some delete_needs_thread

(* Leaving a thread resets transient state in order:
   voice, pending approvals surface, composer draft
   stash, overlay close, status refresh. *)
let reset_after_leaving_thread_order =
  [ "stop_voice"; "clear_pending_surface"; "stash_draft";
    "close_overlay"; "refresh_status" ]

let finish_thread_input_drain_order =
  [ "drain_queued_keys"; "flush_paste_burst";
    "dispatch_deferred_view_events" ]

(* Keymap capture/clear: capture consumes the next key
   (Esc cancels), clear removes one binding and persists
   under tui.keymap.<context>.<action>. *)
let keymap_config_key ~context ~action =
  "tui.keymap." ^ context ^ "." ^ action

type keymap_capture_plan =
  | Capture_cancelled
  | Capture_persist of string (* config key *)
  | Capture_conflict of string

let keymap_capture_plan ~context ~action ~key ~conflict =
  if key = "esc" then Capture_cancelled
  else if conflict then Capture_conflict key
  else Capture_persist (keymap_config_key ~context ~action)

let keymap_removed_wording ~context ~action =
  "Removed custom shortcut for `" ^ context ^ "." ^ action ^ "`."

(* ---- thread_routing.rs: ownership + channels ---- *)
(* Ownership is first-claim wins per thread; a foreign
   owner blocks ops with the read-only wording; unknown
   owner claims on first outbound op. *)
type owner_check =
  | Owner_self
  | Owner_foreign
  | Owner_unclaimed

let check_thread_owner ~claimed_by ~self_id =
  match claimed_by with
  | None -> Owner_unclaimed
  | Some id -> if id = self_id then Owner_self else Owner_foreign

let claim_thread_owner ~claimed_by ~self_id =
  match check_thread_owner ~claimed_by ~self_id with
  | Owner_foreign -> Error read_only_unavailable
  | Owner_self | Owner_unclaimed -> Ok self_id

(* Channel activation: save outgoing state, swap
   channel, replay snapshot, drain queued events,
   surface pending interactive requests, sync label. *)
let activate_thread_channel_order =
  [ "save_active_thread_state"; "swap_channel";
    "replay_snapshot"; "drain_queued_events";
    "surface_pending_requests"; "sync_active_agent_label" ]

let shutdown_thread_order =
  [ "stop_voice"; "abort_event_listener";
    "unsubscribe"; "retire_view" ]

(* Queued-event drain is bounded per pass so input stays
   responsive; ready events pop FIFO. *)
let drain_budget = max_pending_per_thread

let drain_plan ~queued =
  let take = min queued drain_budget in
  (take, queued - take)

(* Same-thread resume is ignored (already viewing);
   different thread goes through selection commit. *)
type resume_route =
  | Resume_ignore_same of string
  | Resume_switch
  | Resume_no_active of string

let resume_route ~active_label ~target_label ~has_active =
  if not has_active then Resume_no_active no_active_thread
  else if active_label = target_label then
    Resume_ignore_same (already_viewing target_label)
  else Resume_switch

(* Interactive requests for inactive threads queue up
   to the per-thread cap; overflow stays parked in the
   store and surfaces on activation. *)
let push_interactive_request ~queued =
  if queued < max_pending_per_thread then `Surface_later
  else `Park_in_store

(* Outbound op gating: read-only/unavailable threads
   reject before send; app-server path preferred when
   the thread is app-server backed. *)
type op_route =
  | Op_reject_read_only of string
  | Op_via_app_server
  | Op_via_legacy_channel
  | Op_not_available of string

let op_route ~available ~read_only ~app_server_backed ~thread_id
    ~supported =
  if not supported then Op_not_available (not_available_yet thread_id)
  else if read_only || not available then
    Op_reject_read_only read_only_unavailable
  else if app_server_backed then Op_via_app_server
  else Op_via_legacy_channel

(* Turn permission override: active profile wins when
   available; server snapshot preserved without a local
   override; legacy sandbox sent only for local
   override.  Hybrid gate wording unchanged. *)
type turn_permissions_route =
  | Use_active_profile
  | Preserve_server_snapshot
  | Send_legacy_sandbox

let turn_permissions_route ~profile_available ~local_override =
  if local_override then Send_legacy_sandbox
  else if profile_available then Use_active_profile
  else Preserve_server_snapshot

(* Voice stop: 1s timeout, request id voice-stop-<uuid>;
   timeout/disconnect are warnings, never block switch. *)
let voice_stop_plan ~connected =
  if connected then
    (voice_stop_request_prefix, realtime_stop_timeout_secs)
  else ("", 0)

(* Skills list result: failure surfaces once per thread
   switch, success refreshes mentions. *)
let skills_list_wording ~startup =
  if startup then "failed to load skills on startup"
  else "failed to refresh skills"

(* Initial-session waiting: stop waiting when the
   session arrives, the thread closes, or a protected
   view request preempts; paused-goal prompt only after
   startup resume, never on fresh start. *)
let should_stop_waiting ~session_arrived ~thread_closed
    ~protected_view =
  session_arrived || thread_closed || protected_view

let should_prompt_paused_goal ~startup_resume ~goal_paused =
  startup_resume && goal_paused

(* Upstream closed_agent_return_target: only a
   ThreadClosed notification for a non-root active
   thread returns (active, root); a pending shutdown
   exit for that same active thread suppresses the
   return (the user-requested shutdown must exit). *)
let closed_agent_return_target ~is_thread_closed ~active
    ~root ~pending_shutdown_exit =
  if not is_thread_closed then None
  else
    match (active, root) with
    | Some active_id, Some root_id
      when pending_shutdown_exit <> Some active_id
           && active_id <> root_id ->
        Some (active_id, root_id)
    | _ -> None

(* ---- input.rs: key routing order ---- *)
(* Overlay owns input first; then key chords (pending
   chord expiry), voice toggle, side toggle, app keymap
   shortcuts (disabled while keymap view is open), then
   composer.  Backtrack Esc rejected in side panes. *)
let key_route_order =
  [ "overlay"; "pending_chord"; "voice_toggle";
    "side_toggle"; "app_keymap"; "composer" ]

type key_route =
  | Route_overlay
  | Route_chord_pending
  | Route_voice_toggle
  | Route_side_toggle
  | Route_app_keymap
  | Route_composer
  | Route_reject_side_backtrack

let key_route ~overlay ~chord_pending ~voice_key ~side_key
    ~app_shortcut ~keymap_view_open ~side_pane ~backtrack_esc =
  if overlay then Route_overlay
  else if side_pane && backtrack_esc then
    Route_reject_side_backtrack
  else if chord_pending then Route_chord_pending
  else if voice_key then Route_voice_toggle
  else if side_key then Route_side_toggle
  else if app_shortcut && not keymap_view_open then
    Route_app_keymap
  else Route_composer

(* Vim insert Esc recovery and count cancel precede
   chord expiry; external editor defers input until the
   editor exits, then resets editor state. *)
let editor_defer_order =
  [ "defer_input"; "launch_editor"; "await_exit";
    "reset_editor_state"; "redraw" ]

let raw_output_mode_wording ~enabled =
  if enabled then "Raw output on" else "Raw output off"

(* ---- view_routing.rs ---- *)
(* Background notifications apply to their view store
   without stealing focus; deferred view events pop in
   order on resume; independent destinations bypass the
   active view entirely. *)
type view_event_route =
  | Deliver_active
  | Apply_background_store
  | Defer_until_resume
  | Independent_destination

let view_event_route ~is_active ~independent ~view_resumed =
  if independent then Independent_destination
  else if is_active then Deliver_active
  else if view_resumed then Apply_background_store
  else Defer_until_resume

let follow_transcript_plan ~request_follow ~is_active =
  request_follow && is_active

let app_peer_orchestration_dispatch_pins_hold =
  shutdown_first_exit_timeout_secs = 2
  && realtime_stop_timeout_secs = 1
  && max_pending_per_thread = 8
  && dispatch_route `Dot = Dot_separate_path
  && exit_plan ~armed:true ~within_window:true = Exit_now
  && archive_plan ~thread_started:false ~error:None
     = Archive_reject archive_needs_thread
  && claim_thread_owner ~claimed_by:(Some "b") ~self_id:"a"
     = Error read_only_unavailable
  && drain_plan ~queued:20 = (8, 12)
  && resume_route ~active_label:"Main" ~target_label:"Main"
       ~has_active:true
     = Resume_ignore_same "Already viewing Main."
  && turn_permissions_route ~profile_available:true
       ~local_override:false
     = Use_active_profile
  && key_route ~overlay:false ~chord_pending:false
       ~voice_key:false ~side_key:false ~app_shortcut:true
       ~keymap_view_open:true ~side_pane:false
       ~backtrack_esc:false
     = Route_composer
  && view_event_route ~is_active:false ~independent:false
       ~view_resumed:false
     = Defer_until_resume
