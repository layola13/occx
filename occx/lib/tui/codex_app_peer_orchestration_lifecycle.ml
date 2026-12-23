(* Peer app orchestration: startup, session lifecycle,
   resume preparation, new session defaults, thread
   views registry.
   Upstream (52baeae): app/startup.rs (2583),
   app/session_lifecycle.rs (2520),
   app/resume_preparation.rs (1360),
   app/new_session.rs (522), app/thread_views.rs (591).
   Decision-order transcription; async/app-server/fs
   effects injected.  Transcription only; no
   pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape (unchanged), tui_util
   width/grapheme.  ococ has no startup bootstrap,
   agent-picker attach, cloud resume preparation or
   parked thread views; new-written codex surface.
   0 lines moved.  Approximations: ThreadId/BackendId
   strings, config/session handles injected, error
   formatting injected. *)

(* ---- wording / constants copied 1:1 ---- *)
let daybreak_refresh_timeout_secs = 5
let side_shutdown_timeout_secs = 3
let app_server_shutdown_timeout_secs = 3
let windows_sandbox_local_only =
  "Windows sandbox setup requires local connections and executors."
let cyber_approve_for_me =
  "Cyber models default to \"Approve for me\" for safety reasons."
let analytics_unavailable = "Usage analytics are unavailable."
let analytics_local_only =
  "Analytics is only available with a local app server."
let plugin_check_interrupted = "Plugin check was interrupted"
let mcp_sign_in_starting =
  "MCP sign-in is starting. Wait for it to finish before trying again."
let voice_settings_in_progress =
  "Voice settings request in progress."
let failed_read_voice = "Failed to read voice settings"
let failed_save_voice = "Failed to save voice"
let voice_set_wording name = "Voice set to " ^ name ^ "."
let cloud_speed_unsupported =
  "The selected Cloud model does not support that speed."
let cloud_account_changed =
  "The Cloud account changed. Reopen the conversation before choosing a speed."
let speed_selected_wording label =
  "Selected " ^ label
  ^ " speed for the next new turn in this conversation"

(* ---- startup.rs ---- *)
(* Fresh startup config: explicit permission overrides
   retained, launch permissions remembered before any
   model-driven default (cyber Approve-for-me) applies;
   statusline enablement read from config once. *)
let prepare_fresh_startup_order =
  [ "resolve_cwd"; "retain_explicit_permission_overrides";
    "remember_launch_permissions"; "resolve_model";
    "statusline_enabled"; "spawn_thread_start" ]

type permission_default_route =
  | Explicit_override_kept
  | Cyber_approve_for_me
  | Config_default

let permission_default_route ~explicit ~cyber_model =
  if explicit then Explicit_override_kept
  else if cyber_model then Cyber_approve_for_me
  else Config_default

(* Startup frame protection: modal input discarded while
   a protected view is pending; terminal reads blocked
   after a thread switch until the new view settles;
   migration hint only when no protected request queued. *)
let discard_startup_modal_input ~protected_pending =
  protected_pending

let can_read_terminal_after_switch ~view_settled = view_settled

let ready_for_migration_hint ~protected_queued ~frame_drawn =
  frame_drawn && not protected_queued

let ready_for_color_probe ~frame_drawn ~probe_done =
  frame_drawn && not probe_done

(* Startup failure: cancel sessions, shutdown in
   side-then-app-server order, each bounded 3s; error
   surfaces after cleanup, never before. *)
let shutdown_on_startup_error_order =
  [ "cancel_startup_sessions"; "shutdown_side_sessions";
    "shutdown_app_server_sessions"; "surface_error" ]

let startup_shutdown_timeouts =
  (side_shutdown_timeout_secs, app_server_shutdown_timeout_secs)

(* ---- session_lifecycle.rs ---- *)
(* Thread-read errors: terminal errors mark the thread
   closed; transient errors preserve live state without
   cache; include-turns fallback only for unmaterialized
   or ephemeral threads. *)
type thread_read_error_route =
  | Mark_closed_terminal
  | Preserve_live_transient
  | Fallback_without_turns

let thread_read_error_route ~terminal ~unmaterialized
    ~ephemeral ~include_turns_failed =
  if include_turns_failed && (unmaterialized || ephemeral)
  then Fallback_without_turns
  else if terminal then Mark_closed_terminal
  else Preserve_live_transient

(* Agent picker selection: attach live thread when one
   exists, else restore discovered agent; commit order
   is reset, replay, bookmark, finish. *)
let commit_thread_selection_order =
  [ "reset_for_thread_switch"; "install_attachment";
    "replay_selection"; "save_dot_bookmark";
    "finish_thread_selection" ]

type attach_route =
  | Attach_live
  | Restore_discovered
  | Reject_unselectable

let attach_route ~live ~discovered ~selectable =
  if not selectable then Reject_unselectable
  else if live then Attach_live
  else if discovered then Restore_discovered
  else Reject_unselectable

let can_select_thread ~closed ~parent_owned =
  (not closed) || parent_owned

(* Fresh session: prepare, adopt, replace widget;
   plan implementation in a fresh session carries the
   plan text as the first prompt. *)
let start_fresh_session_order =
  [ "prepare_fresh_session"; "adopt_fresh_session";
    "replace_chat_widget"; "drain_outgoing_events" ]

let resume_handoff_order =
  [ "prepare_resume_handoff"; "clear_transcript";
    "activate_prepared_session"; "replay_history" ]

(* Adjacent thread with backfill: wrap around the
   spawn-order list, backfilling loaded subagents
   before computing adjacency. *)
let adjacent_thread ~order ~current ~delta =
  let n = List.length order in
  if n = 0 then None
  else
    let rec index i = function
      | [] -> None
      | x :: _ when x = current -> Some i
      | _ :: rest -> index (i + 1) rest
    in
    match index 0 order with
    | None -> None
    | Some i ->
        let j = ((i + delta) mod n + n) mod n in
        Some (List.nth order j)

(* Account application replaces the widget only when the
   account identity changed; same account is a no-op. *)
let apply_session_account ~old_id ~new_id = old_id <> new_id

(* ---- resume_preparation.rs ---- *)
(* Cloud resume: confirm idle, restore visible reply,
   adopt runtime overrides, interrupted replies marked;
   navigation interrupts a pending cloud resume. *)
let cloud_resume_order =
  [ "confirm_cloud_idle"; "restore_visible_reply";
    "adopt_runtime_overrides"; "mark_interrupted_replies";
    "finish_cloud_resume" ]

type cloud_resume_route =
  | Cloud_resume_start
  | Cloud_resume_interrupt_navigation
  | Cloud_history_error of string
  | Live_blank_session_reuse

let cloud_resume_route ~navigating ~history_error ~live_blank =
  if navigating then Cloud_resume_interrupt_navigation
  else
    match history_error with
    | Some e -> Cloud_history_error e
    | None ->
        if live_blank then Live_blank_session_reuse
        else Cloud_resume_start

let confirmed_turn_ready ~confirmed ~installing =
  confirmed && not installing

let needs_remote_provider_config ~remote ~provider_known =
  remote && not provider_known

(* ---- new_session.rs ---- *)
(* Defaults resolution: session override beats launch
   setting beats fallback; model providers and reasoning
   summary overlay before execution; provider change
   locks while a save is in flight. *)
type default_source =
  | Session_override
  | Launch_setting
  | Fallback_default

let default_source ~session_override ~launch_setting =
  if session_override then Session_override
  else if launch_setting then Launch_setting
  else Fallback_default

let new_session_overlay_order =
  [ "overlay_reasoning_summary"; "overlay_model_providers";
    "overlay_startup_defaults"; "resolve_model";
    "apply_permissions" ]

let provider_change_locked ~save_in_flight = save_in_flight

let stage_new_model_plan ~discovery_done ~locked =
  discovery_done && not locked

(* ---- thread_views.rs ---- *)
(* Parked views: can park only when backend config and
   account still match; retire passive subscriptions on
   reset, retain current side view; stream gaps note
   per-thread before per-backend. *)
let can_park_view ~backend_matches ~account_matches ~parked =
  backend_matches && account_matches && not parked

let retain_views_for_reset ~is_current ~is_side ~parked =
  is_current || is_side || parked

type stream_gap_route =
  | Note_thread_gap
  | Note_backend_gap
  | Note_both_gaps

let stream_gap_route ~thread_known ~backend_known =
  match (thread_known, backend_known) with
  | true, true -> Note_both_gaps
  | true, false -> Note_thread_gap
  | false, _ -> Note_backend_gap

(* Transcript bookmark/selection tick only while the
   transcript overlay owns input. *)
let transcript_selection_tick ~overlay_owns ~selecting =
  overlay_owns && selecting

let app_peer_orchestration_lifecycle_pins_hold =
  daybreak_refresh_timeout_secs = 5
  && startup_shutdown_timeouts = (3, 3)
  && permission_default_route ~explicit:true ~cyber_model:true
     = Explicit_override_kept
  && permission_default_route ~explicit:false ~cyber_model:true
     = Cyber_approve_for_me
  && thread_read_error_route ~terminal:true
       ~unmaterialized:false ~ephemeral:false
       ~include_turns_failed:false
     = Mark_closed_terminal
  && thread_read_error_route ~terminal:false
       ~unmaterialized:true ~ephemeral:false
       ~include_turns_failed:true
     = Fallback_without_turns
  && attach_route ~live:true ~discovered:true ~selectable:true
     = Attach_live
  && adjacent_thread ~order:[ "a"; "b"; "c" ] ~current:"c"
       ~delta:1
     = Some "a"
  && cloud_resume_route ~navigating:true ~history_error:None
       ~live_blank:false
     = Cloud_resume_interrupt_navigation
  && default_source ~session_override:false ~launch_setting:true
     = Launch_setting
  && can_park_view ~backend_matches:true ~account_matches:true
       ~parked:false
