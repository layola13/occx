(* App cloud rows / selection admission.
   Upstream (52baeae): app/cloud_rows.rs (633) +
   app/cloud_rows/selection.rs (387).
   Transcription only; no pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events, tui_input editor/draft,
   tui_dialog picker/retry, permission.ml hybrid
   Once/Always/Reject shape (unchanged), tui_util
   width/grapheme.  ococ has no read-only Cloud
   subscriptions, visible-thread admission or cloud
   editor handoff; new-written codex surface.
   0 lines moved.  Approximations: BackendId/ThreadId/
   ThreadKey strings/pairs, handles/stores as tags,
   async preload/selection as decision plans. *)

(* ---- wording / constants copied 1:1 ---- *)
let max_subscribed_threads = 128
let concurrent_preloads = 32
let finish_event_batch = 8
let archived_open_timeout_secs = 15
let sign_in_changed_wording =
  "Cloud sign-in changed. Sign in again and reopen Codex."
let connection_changed_wording =
  "Cloud connection changed. Reopen Codex to continue."
let attachment_changed_wording = "Cloud attachment changed"
let prepare_failed_warn = "failed to prepare visible Cloud thread"
let retry_title = "Couldn’t connect to Cloud"
let retry_item = "Try again"
let retry_submission_subtitle =
  "Your message will send when you reconnect. Press Esc twice to cancel."
let retry_draft_subtitle = "Your draft is still here."
let end_voice_wording = "End the voice call before switching."
let task_unavailable_wording =
  "The Cloud task is no longer available."
let check_sign_in_wording =
  "Check your Cloud sign-in and reopen Codex."

type progress = Progress_prepared | Progress_loaded
  | Progress_committed | Progress_selected

(* Row: work/cache/preview/listed_name/rename/selection/
   retry/retry_at.  rename Some(None) removes title;
   listed_name is last inventory title independent of
   live renames. *)
type row_state = {
  has_work : bool; has_cache : bool; has_preview : bool;
  has_selection : bool; retry_secs : int;
}

(* cancel_selection: dropping Admission revokes write
   access; work cleared only if selection existed. *)
let cancel_selection_plan row =
  if row.has_selection then { row with has_selection = false;
                                      has_work = false }
  else row

(* retry: backoff doubles clamped 1..30s, row reset to
   default except retry/retry_at=now+retry. *)
let retry_backoff_secs current =
  max 1 (min 30 (current * 2))

(* manages: owner matches and (handle present or login
   revoked).  sign_in_required: owner + revoked. *)
let manages ~owner_matches ~has_handle ~login_revoked =
  owner_matches && (has_handle || login_revoked)

let sign_in_required ~owner_matches ~login_revoked =
  owner_matches && login_revoked

(* require_sign_in: cancel revocation token, reset, then
   restore owner + same revoked token (closing subs on
   exit must still let confirmed archives finish). *)
let require_sign_in_order =
  [ "cancel_login_revoked"; "reset"; "owner=Some";
    "login_revoked=revoked" ]

(* check_access: revoked -> sign-in wording; current
   model catalog -> Ok; else reset, owner set,
   connection wording.  Caller inspect_err ->
   cloud_account_access_lost. *)
type access_plan = Access_ok | Access_sign_in_changed
  | Access_connection_changed

let check_access ~login_revoked ~catalog_current =
  if login_revoked then Access_sign_in_changed
  else if catalog_current then Access_ok
  else Access_connection_changed

let access_wording = function
  | Access_ok -> None
  | Access_sign_in_changed -> Some sign_in_changed_wording
  | Access_connection_changed -> Some connection_changed_wording

let contains ~wanted key = List.mem key wanted
let preparing ~row_keys key = List.mem key row_keys

(* needs_preview: row exists, no selection/cache/preview. *)
let needs_preview row =
  match row with
  | None -> false
  | Some r ->
      not r.has_selection && not r.has_cache && not r.has_preview

(* preview: stale catalog clears all previews first. *)
let preview_plan ~catalog_current ~has_preview =
  (not catalog_current, has_preview)

(* reset: set_visible_threads([]) on handle, then default.
   Resetting bound connection revokes every editor's
   unsent confirmation (login Arc replaced). *)
let reset_order = [ "set_visible_threads_empty"; "default" ]

(* next: poll wanted in order, first Ready work wins,
   work cleared; dropping a row cancels scoped request
   and late results ineligible even A->B->A. *)
let next_ready_plan ready_keys wanted =
  List.find_opt (fun k -> List.mem k ready_keys) wanted

(* cancel_cloud_selection: competing navigation/login
   change revokes only write access, even buffered
   success; read-only preloads/history kept. *)
let cancel_all_selections_plan = "cancel_selection_each_row"

(* cancel_archived_cloud_send: only if view has cloud
   submission pending. *)
let cancel_archived_send_plan ~has_view ~has_submission =
  has_view && has_submission

(* ---- observe_cloud_row ---- *)
type observe_plan =
  | Observe_reset_connection | Observe_reset_account
  | Observe_retry_row | Observe_manual_retry_prompt
  | Observe_rename | Observe_remove_row
  | Observe_push_notification | Observe_ignore

(* Disconnected/Lagged -> connection lost + reset;
   AccountUpdated (except WorkspaceRoutingReady) ->
   account access lost + reset.  Transport interruption
   affects own previews; login change is shared.
   Owner mismatch or revoked: return after loss hooks. *)
let observe_reset_plan event =
  match event with
  | `Disconnected | `Lagged -> Some Observe_reset_connection
  | `Account_updated_other -> Some Observe_reset_account
  | `Account_updated_workspace_routing -> None
  | _ -> None

(* ThreadStreamDisconnected: capacity_check cleared;
   will_retry or unfocused or not pending -> row.retry;
   focused pending no-retry -> manual + remove + prompt. *)
let stream_disconnected_plan ~will_retry ~focused ~pending =
  if will_retry || not focused || not pending then Observe_retry_row
  else Observe_manual_retry_prompt

(* Notification routing: ThreadArchived clears capacity
   + cancels archived send; ThreadClosed clears capacity;
   NameUpdated sets rename; Closed retries; Idle while
   busy retries; Archived/Deleted/Settings/Reverted/
   Project/Attachment removes row; other ServerNotification
   pushes to cache store unless repeats_cloud_history,
   truncated buffer removes row; inventory-changed
   notifications do not push. *)
let observe_notification_plan ~kind ~busy ~is_server_notification
    ~repeats_history ~buffer_truncated =
  match kind with
  | "ThreadNameUpdated" -> Observe_rename
  | "ThreadClosed" -> Observe_retry_row
  | "ThreadStatusChangedIdle" when busy -> Observe_retry_row
  | "ThreadArchived" | "ThreadDeleted" | "ThreadSettingsUpdated"
  | "ThreadReverted" | "ThreadProjectUpdated"
  | "ThreadAttachmentUpdated" -> Observe_remove_row
  | _ ->
      if is_server_notification && not repeats_history then
        if buffer_truncated then Observe_remove_row
        else Observe_push_notification
      else Observe_ignore

(* cloud_settings: selected backend uses live settings,
   else stored; only Cloud target survives. *)
let cloud_settings_plan ~is_selected ~has_live ~has_stored
    ~target_is_cloud =
  target_is_cloud && (if is_selected then has_live else has_stored)

(* eligible_cloud_row: owner + owner check ok, not
   archiving/archived/removed/unused-startup/side, view
   absent or not archived view. *)
let eligible_cloud_row ~owner_matches ~owner_check_ok
    ~archiving ~archived ~archived_view ~removed
    ~unused_startup ~side_thread =
  owner_matches && owner_check_ok && not archiving
  && not archived && not archived_view && not removed
  && not unused_startup && not side_thread

(* ---- update_cloud_rows ---- *)
(* Order: discard revoked skills; owner = connected cloud
   owner; owner change resets; no server/handle returns;
   first handle set_visible_threads([]) must succeed.
   Wanted: revealed eligible non-manual owner tasks up to
   128 when overview selected and no connection notice;
   editing key moved to front, truncate 128. *)
let wanted_tasks ~revealed ~manual ~eligible =
  let filtered =
    List.filter (fun k -> eligible k && not (List.mem k manual))
      revealed in
  let rec take n = function
    | [] -> [] | x :: r -> if n <= 0 then [] else x :: take (n-1) r
  in
  take max_subscribed_threads filtered

let wanted_with_editing wanted editing =
  match editing with
  | None -> wanted
  | Some key ->
      let rest = List.filter (fun k -> k <> key) wanted in
      let rec take n = function
        | [] -> [] | x :: r -> if n <= 0 then [] else x :: take (n-1) r
      in
      take max_subscribed_threads (key :: rest)

(* Wanted change or stale catalog: check access; denied
   or editing dropped -> fail_cloud_connection; denied
   returns; set_visible_threads(ids), retain rows,
   remove pending no-input no-store views dropped,
   clone wanted, capacity_check=None, schedule frame. *)
let wanted_change_plan ~wanted_changed ~wanted_empty
    ~catalog_current =
  wanted_changed || ((not wanted_empty) && not catalog_current)

let fail_editor_plan ~editing ~denied ~was_wanted ~still_wanted =
  editing && (denied || (was_wanted && not still_wanted))

(* Selecting gate: editing, no fork in progress, external
   editor closed.  Non-selecting rows cancel selection;
   loading counts work rows. *)
let selecting_plan ~editing ~fork_in_progress ~external_editor_closed =
  editing && not fork_in_progress && external_editor_closed

(* Per wanted key: warm parked or unfocused attached ->
   dispatched_requests entry + remove row; manual skip;
   rename sync from listed name (only if work/cache);
   unfocused preview cleared; work or loading>=32
   unfocused skip (explicit opens bypass); retry_at
   future schedules frame; resident/cache + selecting
   starts admission -> Selected (attachment changed
   error if not current); capacity full unfocused
   unreserved -> one capacity_check Loaded probe;
   else reserve + prepare (RestoreFromThread,
   VisibleCloud scope, bootstrap try_join when settings
   present), store preloaded, Prepared; focused begins
   cloud connection. *)
let preload_skip_plan ~has_work ~loading ~focused =
  has_work || (loading >= concurrent_preloads && not focused)

let warm_row_plan ~warm ~focused ~attached =
  warm || ((not focused) && attached)

let capacity_probe_plan ~reserved_count ~focused ~reserved
    ~capacity_check_taken =
  reserved_count >= max_subscribed_threads && not focused
  && not reserved && not capacity_check_taken

let rename_sync_plan ~name_changed ~has_work ~has_cache =
  name_changed && (has_work || has_cache)

(* ---- finish_cloud_row ---- *)
(* Editing+Selected: drain up to BATCH=8 backend events
   now_or_never first; hitting batch returns to UI and
   rechecks login next selection.  Not preparing: return.
   Transport sign-in-changed -> require_sign_in (shared
   pinned credentials); Unsupported -> manual+remove.
   Access error: cancel refresh if sign-in required,
   cancel submission + footer hint reason, return.
   Editing manual -> prompt retry. *)
let finish_drain_plan ~editing ~selected =
  if editing && selected then finish_event_batch else 0

type finish_plan =
  | Finish_loaded_stale | Finish_loaded_capacity
  | Finish_prepared_commit | Finish_selected_install
  | Finish_reset_retry | Finish_archived_error
  | Finish_retry_row

let finish_plan ~progress ~capacity_matches ~editing
    ~selecting ~archived_error ~is_error =
  if is_error && archived_error then Finish_archived_error
  else if is_error then Finish_retry_row
  else
    match progress with
    | Progress_loaded ->
        if capacity_matches then Finish_loaded_capacity
        else Finish_loaded_stale
    | Progress_prepared -> Finish_prepared_commit
    | Progress_selected ->
        if editing && selecting then Finish_selected_install
        else Finish_reset_retry
    | Progress_committed -> Finish_reset_retry

(* Loaded capacity: reserved retains wanted or loaded ids.
   Prepared: dispatched entry, cache set, commit task ->
   Committed (live replies may precede commit ack).
   Selected install: rename applied to session, install
   row, preload skills, pause input handoff, finish
   connection, drain outgoing, replay requests, warn
   unconfirmed (fresh=had cache), maybe send queued,
   schedule frame.  Archived error: cancel send, archive
   thread, repaint.  Other error: capacity cleared,
   selecting marks history gap, warn prepare_failed,
   retry + schedule, editing non-selecting -> manual +
   remove + prompt. *)
let selected_install_order =
  [ "apply_rename"; "install_cloud_row";
    "preload_cloud_account_skills"; "pause_input_handoff";
    "finish_cloud_connection"; "drain_outgoing";
    "replay_requests"; "warn_unconfirmed_input";
    "maybe_send_next_queued"; "schedule_frame" ]

(* ---- selection admission ---- *)
(* Admission holds reply future; Drop takes it (revokes).
   start: select_visible_thread RPC; one poll of local
   channels, never hold lock across wait; taken reply ->
   Ready Ok(false).  Sending enabled only after Cloud
   confirms ownership; editor focused immediately. *)
let admission_poll_plan ~reply_present ~rpc_ready =
  if not reply_present then `Ready_false
  else if rpc_ready then `Ready_rpc else `Pending

(* prompt_cloud_retry: submission pending subtitle vs
   fail connection + draft subtitle; picker Try again
   dismiss-on-select, allow_input_when_disconnected. *)
let retry_subtitle ~submission_pending =
  if submission_pending then retry_submission_subtitle
  else retry_draft_subtitle

let retry_fail_plan ~submission_pending = not submission_pending

(* retry_cloud_task: selected + pending + access ok ->
   accept (manual removed, retry_at cleared, finish
   selected search). *)
let retry_task_plan ~selected ~pending ~access_ok =
  selected && pending && access_ok

(* focus_cloud: close dock only if center owns input,
   target not current, dock id still matches and current
   became target after editor focus (blocked switch also
   Ok, so displayed key decides). *)
let close_dock_plan ~center_owns ~was_current ~dock_matches
    ~now_current ~has_server =
  center_owns && not was_current && dock_matches && now_current
  && has_server

(* focus_cloud_editor gates in order: windows sandbox /
   pending permission root switch / fork -> Ok blocked;
   voice owner -> end-voice error; managed+slot+settings
   +eligible else unavailable; access error reason;
   preview borrow only needs_preview + owned screen;
   cancel selection + inventory refresh, prepare loaded
   root, resume config if not resident, drain outgoing;
   saved state verify(handle) else revoke+reset+access
   lost+check-sign-in; login weak ptr mismatch cancels
   submission; accept row. *)
type focus_gate = Focus_blocked_ok | Focus_voice_error
  | Focus_unavailable | Focus_access_error | Focus_proceed

let focus_gate ~sandbox_blocks ~permission_blocks ~fork
    ~voice_owner ~managed_eligible ~access_ok =
  if sandbox_blocks || permission_blocks || fork then Focus_blocked_ok
  else if voice_owner then Focus_voice_error
  else if not managed_eligible then Focus_unavailable
  else if not access_ok then Focus_access_error
  else Focus_proceed

(* Current target: begin connection if unavailable/pending
   and not external writer, completion Accepted when no
   workspace, focus composer.  Same backend: abandon
   openings, capture root/inputs, save state, retain
   subs, cancel task search, clear cloud_resume.  Other
   backend: switching weak token + switch context.
   Resident: begin + activate (+bind workspace if cross).
   Fresh: forget parked, reset event state, adopt
   settings/config/notifications, clear overlay/chord,
   retained pending view renamed else new widget with
   previous-host account/catalog/runner/model cleared
   when cross-backend or catalog mismatch, reconnect
   input held pending, switch view, bind workspace,
   statusline/recap/metrics/frame. *)
let cross_backend_clear_plan ~same_backend ~catalog_owner_matches =
  (not same_backend) || not catalog_owner_matches

let focus_current_completion_plan ~workspace_open =
  not workspace_open

(* archived_cloud_selection: current + pending + archived
   + cloud_rows contains.  open_archived: 15s timeout,
   verify before+after history read, root session skips
   read; success prepare/install/archive connection;
   failure access lost, login cleared (no unarchive
   against unverified account), fail + check-sign-in;
   always finish input drain DiscardTypeahead. *)
let archived_selection_plan ~pending ~archived ~contains =
  pending && archived && contains

let open_archived_plan ~timed_out ~verified =
  if (not timed_out) && verified then `Install_read_only
  else `Fail_unverified

(* install_cloud_row order: bind bootstrap account +
   catalog, preserve reading anchor/reset transcript/
   detach/defer clear if root channel or cells, install
   metadata observed, sync session permissions,
   dispatched entry, latest turn clears blank/draft env,
   input state removed, agent picker upsert+sync, channel
   insert+activate, blocks_direct_input parent-owned,
   older-history flag, recap seed, clear runtime
   overrides, replay snapshot, queue replay finished,
   adopt permissions, reconcile local, statusline,
   repaint. *)
let install_order =
  [ "bind_bootstrap"; "preserve_reading_anchor";
    "install_attachment_metadata"; "sync_session_permissions";
    "dispatched_entry"; "clear_blank_if_latest_turn";
    "agent_picker_upsert_sync"; "channel_insert_activate";
    "recap_seed"; "clear_runtime_permission_overrides";
    "replay_snapshot"; "adopt_attached_permissions";
    "reconcile_local_permissions"; "refresh_status_line";
    "repaint_overview" ]

let app_cloud_rows_selection_pins_hold =
  retry_backoff_secs 0 = 1 && retry_backoff_secs 20 = 30
  && retry_backoff_secs 4 = 8
  && check_access ~login_revoked:true ~catalog_current:true
     = Access_sign_in_changed
  && check_access ~login_revoked:false ~catalog_current:false
     = Access_connection_changed
  && wanted_with_editing [ "a"; "b" ] (Some "b") = [ "b"; "a" ]
  && preload_skip_plan ~has_work:false ~loading:32 ~focused:false
  && not (preload_skip_plan ~has_work:false ~loading:32
            ~focused:true)
  && capacity_probe_plan ~reserved_count:128 ~focused:false
       ~reserved:false ~capacity_check_taken:false
  && finish_plan ~progress:Progress_selected
       ~capacity_matches:false ~editing:true ~selecting:true
       ~archived_error:false ~is_error:false
     = Finish_selected_install
  && retry_subtitle ~submission_pending:false
     = retry_draft_subtitle
  && focus_gate ~sandbox_blocks:false ~permission_blocks:false
       ~fork:false ~voice_owner:true ~managed_eligible:true
       ~access_ok:true = Focus_voice_error
