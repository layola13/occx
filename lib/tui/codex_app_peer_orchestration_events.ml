(* Peer app orchestration: thread event store,
   app-server events/requests, reconnect, side
   conversations, working-directory change.
   Upstream (52baeae): app/thread_events.rs (1784),
   app/app_server_events.rs (1286),
   app/app_server_requests.rs (1203),
   app/reconnect.rs (885), app/side.rs (1289),
   app/working_directory.rs (864).  Decision-order
   transcription; async/app-server/fs effects injected.
   Transcription only; no pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape (unchanged), tui_util
   width/grapheme.  ococ has no parked-turn store,
   server-request correlation, reconnect overview or
   side-conversation retention; new-written codex
   surface.  0 lines moved.  Approximations:
   ThreadId/RequestId strings, notifications as tags,
   transport/fs injected, error formatting injected. *)

(* ---- wording / constants copied 1:1 ---- *)
let worktree_already_creating =
  "A worktree is already being created."
let worktree_removed root =
  "Removed worktree at " ^ root ^ ". Thread history was kept."
let worktree_remove_failed root error =
  "Could not remove worktree at " ^ root ^ ": " ^ error
let change_dir_idle_only =
  "Changing directories requires an idle primary session without queued input."
let not_a_directory cwd = "Not a directory: " ^ cwd
let cannot_access_directory cwd error =
  "Cannot access directory " ^ cwd ^ ": " ^ error
let disconnected_dynamic_tool =
  "TUI disconnected while handling a dynamic tool call"
let feedback_reconnect_hint = "Reconnect and retry /feedback."
let no_changes_detected = "No changes detected."
let organization_announcement = "Organization announcement"

(* ---- thread_events.rs: event store ---- *)
(* Replay rules: voice handoff hides private items
   after the handoff point; discarded fragments do not
   replay; cloud history repeats are deduplicated;
   session refresh keeps only surviving events and
   rebases the buffer. *)
type replay_route =
  | Replay_event
  | Skip_discarded_fragment
  | Skip_private_after_voice_handoff
  | Skip_cloud_history_repeat
  | Skip_session_refresh_casualty

let replay_route ~discarded_fragment ~private_after_handoff
    ~cloud_repeat ~survives_refresh =
  if discarded_fragment then Skip_discarded_fragment
  else if private_after_handoff then
    Skip_private_after_voice_handoff
  else if cloud_repeat then Skip_cloud_history_repeat
  else if not survives_refresh then
    Skip_session_refresh_casualty
  else Replay_event

(* Parked turn: resumable only while its history page
   is present; preloaded failure waits for its page;
   delegated turns trim to the latest per parent. *)
let can_resume_parked_turn ~parked ~history_page_present =
  parked && history_page_present

let trim_delegated_turns ~count ~keep_latest =
  max 0 (count - keep_latest)

(* MCP progress replays only the last live update after
   a thread switch; large replay-irrelevant
   notifications skip the store entirely. *)
let mcp_progress_replay ~updates =
  if updates <= 0 then 0 else 1

let skip_large_replay_irrelevant ~bytes ~threshold =
  bytes > threshold

(* Active turn tracking: turn id matches only the
   recorded active turn; clearing resets the cache;
   snapshot turns restore the active turn on rebase. *)
let turn_id_matches ~active ~candidate =
  match active with
  | Some id -> id = candidate
  | None -> false

let rebase_order =
  [ "snapshot_turns"; "restore_active_turn";
    "retain_resolved_requests"; "merge_recap_progress";
    "replay_surviving_events" ]

(* Recap progress merges monotonically: later progress
   never regresses the recorded fraction. *)
let merge_recap_progress ~old_frac ~new_frac =
  max old_frac new_frac

(* Pending approvals derive from unresolved requests in
   the store, per thread. *)
let has_pending_approvals ~unresolved = unresolved > 0

(* ---- app_server_events.rs ---- *)
(* Server notifications route by thread target;
   unsupported server requests are rejected, never
   silently dropped; cloud idle check is single-flight
   with start/finish pairing. *)
type server_event_route =
  | Route_to_thread
  | Route_untargeted_account
  | Reject_unsupported_request
  | Refresh_connector_directories

let server_event_route ~has_thread ~unsupported ~connector =
  if unsupported then Reject_unsupported_request
  else if connector then Refresh_connector_directories
  else if has_thread then Route_to_thread
  else Route_untargeted_account

let cloud_idle_check_start ~already_running = not already_running

let drain_ready_cloud_events_order =
  [ "drain_ready"; "apply_in_order"; "finish_idle_check" ]

(* ---- app_server_requests.rs ---- *)
(* Correlation: a resolution resolves only the request
   on its own thread (colliding approvals stay
   separate); exec/patch/permissions/user-input/MCP
   elicitation resolve through the app-server request
   id; ChatGPT auth refresh is never unsupported;
   permissions with unlocalizable paths reject. *)
type resolution_route =
  | Resolve_own_thread
  | Ignore_foreign_thread
  | Reject_unlocalizable_paths
  | Never_unsupported_auth_refresh

let resolution_route ~request_thread ~resolution_thread
    ~paths_localizable ~auth_refresh =
  if auth_refresh then Never_unsupported_auth_refresh
  else if request_thread <> resolution_thread then
    Ignore_foreign_thread
  else if not paths_localizable then
    Reject_unlocalizable_paths
  else Resolve_own_thread

let retain_replayable_requests ~resolved ~replayable =
  replayable && not resolved

let cancel_thread_verification_order =
  [ "note_cancellation"; "drop_pending"; "surface_notice" ]

(* ---- reconnect.rs ---- *)
(* Reconnect: offline overview offers retry/exit;
   rejected startup reconnects through the same inner
   path; finish rotates the event receiver before
   rebinding the backend workspace. *)
let begin_reconnect_order =
  [ "prepare_reconnect"; "rotate_event_receiver";
    "bind_backend_workspace"; "finish_reconnect" ]

type reconnect_route =
  | Reconnect_retry
  | Reconnect_exit_confirm
  | Reconnect_leave_overview
  | Reconnect_unavailable_offline

let reconnect_route ~offline ~can_retry ~exit_requested =
  if exit_requested then Reconnect_exit_confirm
  else if offline && not can_retry then
    Reconnect_unavailable_offline
  else if can_retry then Reconnect_retry
  else Reconnect_leave_overview

let recover_transport_error ~thread_unavailable =
  if thread_unavailable then `Overview_notice
  else `Retry_transport

let offline_overview_notice = feedback_reconnect_hint

(* ---- side.rs ---- *)
(* Side conversations: boundary prompt marks inherited
   history reference-only; start requires a first
   prompt (generic start wording otherwise); developer
   instructions append to existing policy; retention
   keeps the side thread only when enabled and running;
   discard falls back to keep-visible on cleanup
   failure. *)
let side_boundary_reference_only = true

type side_start_route =
  | Side_start_ok
  | Side_start_missing_first_prompt
  | Side_start_blocked of string

let side_start_route ~has_first_prompt ~blocked_reason =
  match blocked_reason with
  | Some reason -> Side_start_blocked reason
  | None ->
      if has_first_prompt then Side_start_ok
      else Side_start_missing_first_prompt

let side_retention ~enabled ~running = enabled && running

type side_discard_route =
  | Discard_side
  | Discard_side_background
  | Keep_side_visible_cleanup_failed
  | Interrupt_then_discard

let side_discard_route ~running ~cleanup_failed ~background =
  if cleanup_failed then Keep_side_visible_cleanup_failed
  else if running && background then Discard_side_background
  else if running then Interrupt_then_discard
  else Discard_side

let advance_conversation_order =
  [ "sync_side_ui"; "switch_focus"; "restore_draft";
    "refresh_hints" ]

let side_parent_status_actionable ~pending_approval
    ~pending_input =
  pending_approval || pending_input

let main_composer_shortcut_available ~side_focused
    ~overlay_open =
  (not side_focused) && not overlay_open

(* ---- working_directory.rs ---- *)
(* Directory change requires an idle primary session
   without queued input; managed worktree switch is
   single-flight; folder hooks review after attach. *)
type working_directory_route =
  | Change_directory_ok
  | Change_directory_busy of string
  | Change_directory_not_dir of string
  | Change_directory_inaccessible of string
  | Worktree_already_creating of string

let working_directory_route ~idle ~queued_input ~is_dir
    ~accessible ~cwd ~worktree_creating =
  if worktree_creating then
    Worktree_already_creating worktree_already_creating
  else if (not idle) || queued_input then
    Change_directory_busy change_dir_idle_only
  else if not is_dir then
    Change_directory_not_dir (not_a_directory cwd)
  else if not accessible then
    Change_directory_inaccessible
      (cannot_access_directory cwd "permission denied")
  else Change_directory_ok

let attach_working_directory_order =
  [ "attach_directory"; "review_folder_hooks";
    "refresh_statusline"; "finish_change" ]

let app_peer_orchestration_events_pins_hold =
  replay_route ~discarded_fragment:true
    ~private_after_handoff:false ~cloud_repeat:false
    ~survives_refresh:true
  = Skip_discarded_fragment
  && can_resume_parked_turn ~parked:true
       ~history_page_present:false
     = false
  && mcp_progress_replay ~updates:5 = 1
  && merge_recap_progress ~old_frac:0.7 ~new_frac:0.4 = 0.7
  && server_event_route ~has_thread:false ~unsupported:true
       ~connector:false
     = Reject_unsupported_request
  && resolution_route ~request_thread:"a"
       ~resolution_thread:"b" ~paths_localizable:true
       ~auth_refresh:false
     = Ignore_foreign_thread
  && resolution_route ~request_thread:"a"
       ~resolution_thread:"a" ~paths_localizable:false
       ~auth_refresh:true
     = Never_unsupported_auth_refresh
  && reconnect_route ~offline:true ~can_retry:false
       ~exit_requested:false
     = Reconnect_unavailable_offline
  && side_discard_route ~running:true ~cleanup_failed:true
       ~background:false
     = Keep_side_visible_cleanup_failed
  && working_directory_route ~idle:false ~queued_input:false
       ~is_dir:true ~accessible:true ~cwd:"/tmp"
       ~worktree_creating:false
     = Change_directory_busy change_dir_idle_only
