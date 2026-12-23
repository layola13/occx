(* App backend selection / session switching.
   Upstream (52baeae): app/backend_selection.rs (1023).
   Transcription only (hard rule until 2026-12-24
   07:36 CST; no network/login/debug/pty).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events, tui_input editor/draft,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape, tui_util width.
   ococ has no multi-backend session registry, cloud
   switch handoff, blank-session release, or default
   host/environment preference scope; new-written codex
   surface.  0 lines moved.
   Approximations: BackendId/ThreadId/Uuid strings,
   async app-server/cloud calls as decision plans,
   settings/config injected, error strings formatted
   at the call site. *)

(* ---- wording copied 1:1 ---- *)
let connection_unavailable_wording =
  "That connection is unavailable. Choose another and try again."
let voice_switch_wording = "End the voice call before switching."
let settings_unavailable_wording = "Connection settings are unavailable."
let resume_settings_unavailable_wording =
  "Connection settings are unavailable. Open the session picker again."
let resume_connection_unavailable_wording =
  "The connection for this conversation is unavailable. \
   Open the session picker again."
let prepare_failed_prefix = "Failed to prepare the new conversation: "
let defaults_failed_prefix = "Failed to read new session defaults: "
let start_failed_prefix = "Failed to start the new conversation: "
let open_failed_prefix = "Failed to open the new conversation: "
let save_default_failed_prefix =
  "Switched, but could not save the default for this project: "
let unsubscribe_blank_warn = "failed to unsubscribe blank thread"
let release_conflicting_warn =
  "failed to release conflicting conversation"
let unsubscribe_replaced_warn =
  "failed to unsubscribe replaced blank thread"

type new_backend_session =
  | Fresh of string option (* name *)
  | Carry_draft
  | Change_cloud_environment of
      { source_backend : string; source_thread : string;
        has_environment : bool }

(* ---- blank-session release ---- *)
type blank_release =
  | Queued
  | Released
  | Unsubscribing
  | Retry_after of string option (* task root thread *)

(* release_abandoned_startup: no task root -> nothing;
   current root removed from pending; a pending pin
   change blocks all release; unused startup thread
   (not current, not removed) is queued; ready entries
   are those on a listening backend whose release is
   Queued/Released, or RetryAfter a different root;
   Unsubscribing never ready. *)
let blank_release_ready ~listening ~current_root = function
  | Queued | Released -> listening
  | Unsubscribing -> false
  | Retry_after root -> listening && root <> Some current_root

let queue_unused_startup ~unused ~current_thread ~removed =
  match unused with
  | Some (owner, id) when id <> current_thread
                          && not (List.mem id removed) ->
      Some (owner, id)
  | _ -> None

(* release_blank_session guards, in order: removed or
   currently displayed -> keep; side thread / unsent
   input / dispatched requests / pinned / established /
   listed-with-content -> clear unused marker, keep;
   Released -> discard; no blank session -> remove
   overview row only if still unused-startup; else
   clear marker and unsubscribe (cloud: cancel inventory
   refresh first, Ok(true) discard, Ok(false) keep,
   Err warn + RetryAfter current root; non-cloud:
   Unsubscribing). *)
type blank_guard = {
  removed_or_displayed : bool;
  has_side_thread : bool;
  has_unsent_input : bool;
  has_dispatched_requests : bool;
  is_pinned : bool;
  is_established : bool;
  listed_has_content : bool;
  has_blank_session : bool;
  is_unused_startup : bool;
  is_cloud : bool;
}

type blank_release_plan =
  | Keep_blank
  | Clear_marker_keep
  | Discard_blank
  | Remove_overview_row
  | Cloud_unsubscribe_then_decide
  | Mark_unsubscribing

let blank_release_plan guard release =
  if guard.removed_or_displayed then Keep_blank
  else if guard.has_side_thread || guard.has_unsent_input
          || guard.has_dispatched_requests || guard.is_pinned
          || guard.is_established || guard.listed_has_content
  then Clear_marker_keep
  else if release = Released then Discard_blank
  else if not guard.has_blank_session then
    if guard.is_unused_startup then Remove_overview_row
    else Keep_blank
  else if guard.is_cloud then Cloud_unsubscribe_then_decide
  else Mark_unsubscribing

let cloud_unsubscribe_outcome = function
  | `Ok_true -> Discard_blank
  | `Ok_false -> Keep_blank
  | `Error -> Mark_unsubscribing (* RetryAfter current root *)

(* discard_blank_session clears, in order: input state,
   retry-read id, blank session, pending release,
   overview thread, refresh ids/notifications,
   dispatched requests, selected+requested permission
   profiles, usage, draft flag, thread-local state;
   then repaint.  Unsubscribe is not deletion. *)
let discard_blank_clears =
  [ "input_states"; "retry_reads"; "blank_sessions";
    "pending_blank_releases"; "overview_threads";
    "refresh_thread_ids"; "refresh_notifications";
    "dispatched_requests"; "selected_permission_profiles";
    "requested_permission_profiles"; "usage"; "draft_flag";
    "thread_local_state" ]

(* ---- preference lookups ---- *)
(* remember_attached_host_project only for local
   workspace on both session and target/environment. *)
let remember_host_project ~session_remote ~target_remote =
  not session_remote && not target_remote

(* new_thread_host_preference: empty defaults or missing
   scope/project/user all yield None. *)
let host_preference ~defaults_empty ~scope ~project_value =
  if defaults_empty then None
  else match scope with None -> None | Some _ -> project_value

let other_new_session_backend ~preferred ~selected =
  match preferred with
  | Some owner when owner <> selected -> Some owner
  | _ -> None

(* backend_draft: blank editor with no voice owner.
   current_blank_editor: composer may choose backend,
   displayed thread exists, its store locks, session
   present and no turn started yet. *)
let current_blank_editor ~can_choose ~displayed ~store_locked
    ~has_session ~has_turn =
  if not can_choose then None
  else
    match displayed with
    | None -> None
    | Some id ->
        if store_locked && has_session && not has_turn
        then Some id else None

let backend_draft ~blank_editor ~voice_owner =
  match voice_owner with Some _ -> None | None -> blank_editor

(* ---- switch_to_new_backend_session gates ---- *)
(* Order: listening slot (else unavailable error);
   windows-sandbox / pending-permission root switch
   silently Ok; voice owner errors; settings from
   current backend when not switching, else stored
   settings (else unavailable error). *)
type switch_gate =
  | Switch_unavailable
  | Switch_silently_blocked
  | Switch_voice_error
  | Switch_settings_unavailable
  | Switch_proceed

let switch_gate ~has_listening_slot ~sandbox_or_permission_block
    ~voice_owner ~switching_backend ~has_stored_settings =
  if not has_listening_slot then Switch_unavailable
  else if sandbox_or_permission_block then Switch_silently_blocked
  else if voice_owner then Switch_voice_error
  else if switching_backend && not has_stored_settings then
    Switch_settings_unavailable
  else Switch_proceed

(* Cloud target with an attached thread remembers the
   host project before leaving.  Host preference is
   captured only for CarryDraft with a preference key;
   environment preference only for a cloud-draft change.
   Responsive cloud switch = cloud target and not Fresh. *)
let responsive_cloud_switch ~is_cloud session =
  is_cloud
  && (match session with Fresh _ -> false | _ -> true)

let capture_host_preference session ~has_preference_key =
  match session with
  | Carry_draft -> has_preference_key
  | Fresh _ | Change_cloud_environment _ -> false

let cloud_draft_source = function
  | Change_cloud_environment { source_backend; source_thread; _ } ->
      Some (source_backend, source_thread)
  | Fresh _ | Carry_draft -> None

(* Session payload: Fresh arms the startup draft pump
   (draft command center by name), no draft snapshot, no
   saved environment.  CarryDraft keeps thread name,
   snapshots draft unless responsive cloud (snapshot
   taken after start instead), and carries the saved
   cloud environment only when non-cloud or same owner.
   ChangeCloudEnvironment keeps name, no draft, maps the
   chosen environment onto the owner. *)
type session_payload_plan = {
  arm_startup_pump : bool;
  snapshot_draft_now : bool;
  carry_saved_environment : bool;
}

let session_payload_plan session ~is_cloud ~responsive
    ~saved_env_backend ~owner =
  match session with
  | Fresh _ ->
      { arm_startup_pump = true; snapshot_draft_now = false;
        carry_saved_environment = false }
  | Carry_draft ->
      { arm_startup_pump = false;
        snapshot_draft_now = not responsive;
        carry_saved_environment =
          (match saved_env_backend with
           | Some backend -> (not is_cloud) || backend = owner
           | None -> false) }
  | Change_cloud_environment _ ->
      { arm_startup_pump = false; snapshot_draft_now = false;
        carry_saved_environment = true }

(* Clipboard handoff: explicit remote cwd may open the
   trust prompt after bootstrap, so settle before the
   next view; otherwise keep editing. *)
let clipboard_handoff ~has_remote_cwd_override =
  if has_remote_cwd_override then `Settle_before_next_view
  else `Continue_editing

(* Bootstrap: saved environment wins; else cloud target
   without a cloud draft resolves the preferred
   environment; bootstrap failure is prepare-failed;
   managed statusline is checked only when switching
   backends.  Responsive cloud waits with clipboard
   handoff, other paths pump the startup draft; a
   cancelled wait returns Ok silently. *)
let bootstrap_environment_plan ~has_saved ~is_cloud ~has_cloud_draft =
  if has_saved then `Use_saved
  else if is_cloud && not has_cloud_draft then `Resolve_preferred
  else `None

(* Directory trust: cancel returns to current task when
   a thread is displayed; responsive-cloud failure runs
   the failed-switch finish (break = silent Ok); Exit
   control sends immediate exit; otherwise silent Ok. *)
let trust_failure_plan ~responsive ~finish_breaks ~is_exit =
  if responsive && finish_breaks then `Silent_ok
  else if is_exit then `Send_immediate_exit
  else `Silent_ok

(* Cloud start: saved environment for this owner starts
   by id, otherwise by host project cwd. *)
let cloud_start_plan ~saved_backend ~owner =
  match saved_backend with
  | Some backend when backend = owner -> `Saved_environment
  | _ -> `Host_project

(* Prepare: claim started thread first; same-backend
   needs no handoff; switching pauses input and prepares
   the resume handoff.  Failure on responsive cloud
   finishes the failed switch (break = silent Ok), else
   open-failed error. *)
let prepare_plan ~switching_backend =
  if switching_backend then `Claim_then_handoff else `Claim_only

(* Adopt presentation: FreshAfterClear when switching
   backends, FreshWithDraft otherwise.  Staged cloud
   settings move only when source backend matches the
   destination and the destination is displayed; folder
   hooks review only for local workspace + displayed. *)
let adopt_presentation ~switching_backend =
  if switching_backend then `Fresh_after_clear else `Fresh_with_draft

let move_staged_cloud_settings ~source_backend ~destination_backend
    ~destination_displayed =
  source_backend = destination_backend && destination_displayed

(* Draft restore: responsive cloud restores the cloud
   draft, requires adoption + current key = target
   (else failed-switch finish + silent Ok), then
   confirms any handoff confirmation; other paths
   restore the startup draft. *)
let draft_restore_plan ~responsive ~adopted ~current_is_target
    ~has_confirmation =
  if not responsive then `Restore_startup_draft
  else if (not adopted) || not current_is_target then
    `Finish_failed_switch
  else if has_confirmation then `Restore_and_confirm
  else `Restore_cloud_draft

(* Replaced blank source is discarded only when: draft
   restored, no cloud draft, no queued follow-ups,
   destination displayed, source still a blank session.
   Cloud-row reveal is dropped + rows updated when the
   source was revealed; inventory refresh cancelled;
   unsubscribe Ok(true) also cancels a same-owner
   overview refresh before discarding. *)
let discard_replaced_blank ~has_cloud_draft ~outgoing_has_queue
    ~destination_displayed ~source_is_blank =
  (not has_cloud_draft) && not outgoing_has_queue
  && destination_displayed && source_is_blank

(* Preference persistence after a displayed switch:
   default host edit path tui.default_hosts.<project>.
   <user> = key; default cloud environment edit path
   tui.default_cloud_environments.<project>.<user> set
   to the environment id or cleared when none.  Success
   mirrors the value into every settings copy; clearing
   prunes empty user maps.  Failure only warns with the
   save-default wording (switch already happened). *)
let default_host_edit_path project user =
  [ "tui"; "default_hosts"; project; user ]

let default_cloud_environment_edit_path project user =
  [ "tui"; "default_cloud_environments"; project; user ]

let cloud_environment_edit ~has_environment =
  if has_environment then `Set_path else `Clear_path

(* finish_cloud_handoff only for responsive cloud switch
   that actually switched backends; frame always
   scheduled on success. *)
let finish_handoff_plan ~responsive ~switching_backend =
  responsive && switching_backend

(* start_new_session_on_other_backend wrapper: a taken
   cloud-handoff confirmation plus an error finishes the
   failed switch (late Enter kept off the source); a
   fresh draft hands off after navigation with whether
   a new session actually opened. *)
let wrapper_finish_failed ~confirmation_taken ~is_error =
  confirmation_taken && is_error

let fresh_draft_opened_new ~previous ~current = current <> previous

(* ---- claim / accept ---- *)
(* claim_started_thread: success revalidates cloud
   account skills; failure unsubscribes the conflicting
   thread, warning (not masking) on unsubscribe error. *)
let claim_plan = function
  | `Ok -> `Revalidate_skills
  | `Error -> `Unsubscribe_conflicting

(* ---- switch_backend_context ---- *)
(* Ordered effects: abandon saved openings, capture root
   + session inputs, stamp outgoing backend on channels
   lacking one, store outgoing settings, abort pending
   cloud idle probe + unsubscribe-if-idle, detach idle
   threads, save active state; with bootstrap: parked/
   side view reset inserts a staging widget + selects
   it, clear active thread, bind pending backend when
   selection differs; clear search matches, reset usage
   state, new event scope, adopt target/runtime, refresh
   document links, reset reconnect + connection notice,
   restart history search, bump rate-limit generation
   (wrapping), invalidate refresh recovery, clear
   account-email request, clear file search; without
   bootstrap stop there, else bind workspace + account. *)
let switch_context_effects =
  [ "abandon_saved_openings"; "capture_root_for_navigation";
    "capture_session_inputs"; "stamp_outgoing_backend";
    "store_outgoing_settings"; "abort_cloud_idle_probe";
    "detach_idle_threads"; "save_active_thread_state";
    "clear_search_matches"; "reset_usage";
    "new_event_scope"; "adopt_target_and_runtime";
    "refresh_document_links"; "reset_reconnect";
    "restart_history_search"; "bump_rate_limit_generation";
    "invalidate_rate_limit_recovery";
    "clear_account_email_request"; "clear_file_search" ]

let staging_widget_plan ~has_bootstrap ~parked_or_side
    ~reset_done =
  has_bootstrap && parked_or_side && reset_done

let bind_pending_plan ~has_bootstrap ~selected_is_destination =
  has_bootstrap && not selected_is_destination

(* bind_account: statusline blocked iff policy explicitly
   false; catalog rebuilt per backend with collaboration
   modes; feedback audience, openai-auth requirement,
   security-setup invalidation, quota-provider forget,
   account display/plan/chatgpt/chatgpt-auth update. *)
let statusline_blocked_by_policy = function
  | Some false -> true
  | Some true | None -> false

(* cancel_cloud_inventory_refresh: only when a refresh
   for this owner is active or pending, the handle is
   cloud, and cancellation yields a task to await. *)
let cancel_inventory_plan ~active_or_pending ~is_cloud
    ~has_task =
  active_or_pending && is_cloud && has_task

(* ---- resume_backend_session ---- *)
(* Docked selection is finished only when the opening
   task matches the target, the center owns input, the
   resume continued, the selected backend is the owner,
   and its session still exists.  Cloud open begins only
   with an overview selection, a cloud handle, and a
   listed thread (title from the row). *)
let begin_cloud_open_plan ~has_overview_selection ~is_cloud
    ~is_listed =
  has_overview_selection && is_cloud && is_listed

let finish_docked_selection_plan ~opening_matches
    ~center_owns_input ~continued ~selected_is_owner
    ~has_session =
  opening_matches && center_owns_input && continued
  && selected_is_owner && has_session

(* Inner resume order: release history-search worker
   (new scan id, loading cleared) retaining matches;
   owner check error -> picker error, continue; same
   owner -> apply picker selection; sandbox/permission
   block -> silent continue; voice -> picker error;
   missing settings/slot -> picker errors above; cancel
   cloud selection + inventory refresh; warm loaded root
   when requests accepted (prepare error -> its control;
   handoff present -> switch context without bootstrap,
   activate, bind workspace, continue); else bootstrap
   (cancelled -> silent continue, other error -> picker
   error), prepare target, pause+prepare handoff, switch
   context with bootstrap, activate after clear
   (BackendSwitch origin), schedule frame. *)
type resume_gate =
  | Resume_owner_error
  | Resume_same_owner
  | Resume_silently_blocked
  | Resume_voice_error
  | Resume_settings_unavailable
  | Resume_connection_unavailable
  | Resume_proceed

let resume_gate ~owner_ok ~same_owner
    ~sandbox_or_permission_block ~voice_owner ~has_settings
    ~has_slot =
  if not owner_ok then Resume_owner_error
  else if same_owner then Resume_same_owner
  else if sandbox_or_permission_block then Resume_silently_blocked
  else if voice_owner then Resume_voice_error
  else if not has_settings then Resume_settings_unavailable
  else if not has_slot then Resume_connection_unavailable
  else Resume_proceed

let warm_root_plan ~accepts_requests ~prepared ~has_handoff =
  accepts_requests && prepared && has_handoff

let bootstrap_error_plan = function
  | `Canceled -> `Silent_continue
  | `Other -> `Picker_error

let app_backend_selection_switch_pins_hold =
  blank_release_ready ~listening:true ~current_root:"r"
    (Retry_after (Some "x"))
  && not (blank_release_ready ~listening:true ~current_root:"r"
            Unsubscribing)
  && responsive_cloud_switch ~is_cloud:true Carry_draft
  && not (responsive_cloud_switch ~is_cloud:true (Fresh None))
  && switch_gate ~has_listening_slot:true
       ~sandbox_or_permission_block:false ~voice_owner:true
       ~switching_backend:true ~has_stored_settings:true
     = Switch_voice_error
  && default_host_edit_path "p" "u"
     = [ "tui"; "default_hosts"; "p"; "u" ]
  && statusline_blocked_by_policy (Some false)
  && List.length discard_blank_clears = 13
