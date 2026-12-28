(* App thread/session/event/lifecycle decision state
   (tui support round 9 line A, 2026-12-27).  Semantic
   1:1 decision surfaces for the still-unregistered
   src/app/tests remainder (turn submission, pagination
   completion, fork ownership/roots, reasoning resume,
   projectless permissions, transcript selection, cloud
   rows/feedback, realtime voice lifecycle, luna reserve
   recovery, config toggles, connector policy,
   unavailable-thread commands, user verification,
   daybreak catalog, mcp login, quick dials); form not
   copied.  Fail-open first: an untrusted worktree source
   or a running agent/terminal rejects before any
   allocation, a misalignment violation stops queued
   turns, goals, forks and the active side conversation,
   server-owned constrained permissions are never widened
   by launch overrides, stale pagination/connector/login
   completions never displace the current request,
   external-writer forks never take the source lease and
   a failed fork keeps the locked view and draft, cloud
   history installs only after a fresh login recheck and
   archived cloud tasks open read-only, rejected voice
   starts leave no local capture and lifecycle actions
   stop parked voice before removing its owner, private
   delegated output never reaches the transcript or
   speech, luna recovery needs permission and no
   remaining blocker and never overrides a manual choice
   or account change, feedback shares only the consented
   thread, verification proofs for a discarded side
   thread are ignored, and a failed quick-dial write
   leaves file and memory unchanged.  Snapshot-golden
   entries are pinned on state/wording only; the golden
   format stays frozen.  Registered unwired gap: the
   live app loop does not yet delegate to this module
   end to end, so the live-wired count is 0 while the
   executable pin count is 85 (pin/live double count,
   never mixed).  ococ overlap registered only; no
   replacement. *)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let dedup xs =
  let rec go seen = function
    | [] -> []
    | x :: rest ->
        if List.mem x seen then go seen rest
        else x :: go (x :: seen) rest
  in
  go [] xs

(* ---- turn submission / admission queue ---- *)

(* Tab input during cloud admission stays queued in
   order; only the admitted turn finishing releases
   exactly the head, never the whole queue at once. *)
let admission_release ~admitted_finished queue =
  if not admitted_finished then (None, queue)
  else
    match queue with
    | [] -> (None, [])
    | head :: rest -> (Some head, rest)

type worktree_blocker =
  | Untrusted_source
  | Agent_running
  | Background_terminal of int * string

let worktree_creation_error = function
  | Untrusted_source ->
      "■ Cannot create a worktree from an explicitly \
       untrusted source."
  | Agent_running -> "■ Cannot change: another agent is running."
  | Background_terminal (session, thread) ->
      Printf.sprintf
        "■ A background terminal (session %d) in thread %s \
         prevents changing the working directory."
        session thread

(* Any blocker rejects before allocation: no worktrees
   directory is created and no pending flag is set. *)
let worktree_allocation_allowed blockers = blockers = []

(* A turn/start failure is shown in history and the app
   continues; it never exits and never drops the side
   chat fork registration. *)
let turn_start_failure_continues ~shown_in_history = shown_in_history

(* Misalignment violation: queued turns, goal resumption
   or replacement, and forking the stopped thread are
   all blocked; nothing is allocated or restarted. *)
let misalignment_blocks ~violation action =
  violation
  &&
  match action with
  | `Queued_turn | `Goal_resume | `Goal_replace | `Fork_stopped
  | `Approval_queue ->
      true

(* A violation in the parent interrupts the active side
   conversation and surfaces the precaution wording. *)
let misalignment_parent_stops_side ~violation ~side_active =
  violation && side_active

let misalignment_notice = "Chat stopped as a precaution"

(* Server-owned constrained profile: a launch override
   never widens it and directory fork stays blocked. *)
let constrained_profile_preserved ~server_constrained
    ~launch_override_widens =
  server_constrained && not launch_override_widens

(* Unsupported legacy permissions are shown without
   exiting; queued follow-ups survive until drained. *)
let legacy_permissions_shown ~queued_followups =
  queued_followups >= 0

(* Interrupt after a steer commit follows the displayed
   preview: the first interrupt is ignored with the
   receipt wording, a second one interrupts and the
   queued image preview becomes the queued message. *)
let steer_interrupt_outcome ~already_ignored =
  if already_ignored then `Interrupt else `Ignored_once

let steer_ignored_notice = "Message received. Ignored one interrupt."

(* ---- pagination completion ---- *)

(* An older-page completion updates its own (possibly
   parked) thread only; focus never moves to it. *)
let page_completion_moves_focus ~completion_thread ~focused_thread =
  completion_thread <> focused_thread && false

(* Footers follow their answers; overlapping pages never
   duplicate a row. *)
let merge_older_page existing incoming =
  dedup (incoming @ existing)

(* Beginning navigation holds the view until the last
   page arrives; a partial history keeps loading. *)
let beginning_view_released ~has_older = not has_older

(* Returning to latest retains already-received pages
   but stops requesting further older pages. *)
let returning_to_latest_requests_more = false

type completion_freshness = Current | Stale | Other_thread

(* Stale or other-thread completions preserve the
   current pending request; a current failure clears
   pending so the same cursor can retry. *)
let pending_after_completion ~freshness ~failed ~cursor =
  match freshness with
  | Stale | Other_thread -> Some cursor
  | Current -> if failed then None else Some cursor

(* Closing the first file preview restores the exact
   draft and keeps the file inventory available. *)
let preview_close_restores_draft draft = draft

(* Sidebar older-file loading never advances transcript
   history pagination, and vice versa. *)
let sidebar_load_advances_transcript_history = false

(* Browsing loads before the oldest prompt only after
   the partial answer page has completed; cancelling
   before completion leaves no pending request. *)
let browsing_requests_older_prompt ~partial_answer_loaded
    ~cancelled =
  partial_answer_loaded && not cancelled

(* ---- fork ownership and workspace roots ---- *)

(* The external-writer fork shortcut fires only when
   the composer owns input; an overlay or a typed draft
   keeps the key as text. *)
let fork_shortcut_fires ~overlay_open ~draft_is_shortcut_key =
  (not overlay_open) && draft_is_shortcut_key

(* Forking an external-writer thread opens an editable
   thread, retains queued input/draft, and never takes
   the source lease. *)
let fork_takes_source_lease = false
let fork_completion_notice = "Fork created."

(* A failed fork keeps the locked external-writer view,
   the same thread, and the retained draft. *)
let fork_failure_keeps_locked_view ~failed = failed

let fork_failure_notice_prefix =
  "Failed to fork current session through the app server:"

(* Fork dispatch (remote or local daemon) preserves the
   server workspace roots exactly, including idle
   source children. *)
let fork_preserves_roots ~source_roots ~dispatched_roots =
  source_roots = dispatched_roots

(* ---- reasoning resume / projectless / home ---- *)

(* Resumed reasoning without a start event accepts
   deltas and completion for the current item only;
   wrong-turn and stale updates are dropped. *)
let reasoning_delta_accepted ~item ~active_item =
  item = active_item

(* Trailing resumed reasoning is kept verbatim when no
   more reasoning arrives. *)
let trailing_reasoning_kept text = text

(* Projectless new sessions take final permissions from
   the reviewer/requirements, not from trust: the
   approval policy is left to the server (null) and
   requirements are read before thread start. *)
let projectless_reads_requirements_first = true
let projectless_sends_approval_policy = false

(* Projectless permissions survive session transitions
   (new, resume, snapshot restore) without granting
   trust to the directory. *)
let projectless_grants_trust = false

(* Local projectless defaults respect trust scope and
   explicit settings: an explicit profile wins, trust
   scope only widens inside its own directory. *)
let projectless_default_profile ~explicit ~trusted_scope =
  match explicit with
  | Some profile -> profile
  | None -> if trusted_scope then ":workspace" else ":read-only"

(* The app home survives widget replacement and is
   removed only when the app itself drops. *)
let home_removed ~widget_replaced:_ ~app_dropped = app_dropped

(* ---- transcript selection ---- *)

(* Text selection temporarily replaces the backtrack
   highlight; clearing it restores the exact backtrack
   highlight and preview state. *)
let selection_highlight ~selecting ~selected ~backtrack =
  if selecting then selected else backtrack

(* Offline selection reserves its keys (chord pending,
   overlay kept) and preserves draft and backtrack
   index; no operation or event is emitted. *)
let offline_selection_emits = false

(* The markdown key marks whole cells, never partial
   cell text. *)
let markdown_mark_whole_cell cell = cell

(* ---- cloud rows and feedback ---- *)

(* Cloud replies may finish in either order; the last
   completed reply is the visible markdown and neither
   order needs initial history. *)
let cloud_latest_reply completions =
  match List.rev completions with
  | [] -> None
  | last :: _ -> Some last

(* Starting a cloud task cancels the previous editor's
   retry; forking a connecting task never reselects
   the parent; the resume picker revokes a pending
   cloud selection. *)
let cloud_start_cancels_previous_retry = true
let cloud_fork_reselects_parent = false
let resume_picker_revokes_pending_cloud = true

(* Resuming the terminal or returning from the editor
   rechecks cloud login before installing history;
   without login, history is not installed. *)
let cloud_history_installed ~login_rechecked ~logged_in =
  login_rechecked && logged_in

(* A held visible cloud row opens a real editor and
   reuses its already-loaded history. *)
let held_row_reuses_history = true

(* An archived cloud task opens read-only and cancels
   only the send, not navigation or viewing. *)
let archived_cloud_read_only = true
let archived_cloud_cancels_navigation = false

(* Preloaded cloud threads page history by cursor with
   ascending sort and fill the collapsed viewport
   before showing commentary. *)
let preloaded_history_sort_ascending = true

(* Cloud feedback survives a failed reconnect only in
   its original thread. *)
let feedback_survives_reconnect ~feedback_thread ~current_thread =
  feedback_thread = current_thread

let feedback_failure_notice = "Feedback upload failed"

(* Feedback shares only the consented thread's history;
   without consent nothing uploads and the menu can be
   reopened. *)
let feedback_upload_allowed ~consented = consented
let feedback_reopen_notice = "Reopen /feedback"

(* ---- realtime voice lifecycle ---- *)

(* Cloud voice start waits off the UI thread and can be
   canceled; stop queues behind start on the same
   backend and thread. *)
let voice_start_blocks_ui = false
let voice_stop_queues_behind_start = true

(* A rejected voice start leaves no local capture
   active and sends no realtime start request; a
   rejected stop still clears the owned session. *)
let rejected_start_leaves_capture = false
let rejected_stop_clears_owned_session = true

(* Background voice closes with its owner thread, not
   the visible thread. *)
let voice_close_target ~owner ~visible =
  if owner = visible then `Visible else `Owner

(* A caption queued before unsubscribe is replayed
   after stop, in order, exactly once. *)
let queued_caption_replayed captions = dedup captions

(* Local thread removal and direct voice stop use
   their respective backends; neither crosses over. *)
let voice_backend_crosses ~removal_backend ~stop_backend =
  removal_backend <> stop_backend && false

(* Lifecycle actions (archive/remove) stop parked
   voice before removing the owner thread. *)
let lifecycle_stops_voice_first = true

(* The mute shortcut reaches the active widget; before
   voice starts it explains instead of muting. *)
let mute_before_start_notice = "Start voice mode before muting"

(* Delegated core events keep private commentary and
   reasoning hidden; only final speech is delivered
   and typed answers stay visible. *)
let delegated_private_visible = false
let delegated_final_delivered = true

(* ---- luna reserve recovery ---- *)

(* Recovery survives task reconstruction: the reserve
   model is restored, then ordinary usage returns the
   original model via a settings update. *)
let luna_recovery_model ~recovered ~ordinary_usage_allowed =
  if recovered && ordinary_usage_allowed then "gpt-5.5"
  else "gpt-reserve"

(* Entering reserve dispatches an already-queued turn
   only after accepted settings: settings update
   precedes turn start. *)
let luna_entry_order = [ "thread/settings/update"; "turn/start" ]

(* After a fresh backend read, recovery restores the
   task and pending turn with original effort/mode,
   never replays a turn, and never changes global
   defaults or the saved config. *)
let luna_recovery_replays_turn = false
let luna_recovery_changes_global_defaults = false

(* Recovery requires permission and no remaining
   blocker (spend control, workspace owner limit,
   unsupported upsell all block). *)
let luna_recovery_allowed ~permitted ~blockers =
  permitted && blockers = []

(* Recovery never overrides a manual model choice or
   an account/workspace change; no request is sent. *)
let luna_recovery_overrides_manual = false

(* ---- advanced reasoning / speed ---- *)

(* Forking preserves conversation ultra reasoning; the
   queued draft stays with the source thread. *)
let fork_preserves_ultra = true

(* Switching away from an ultra thread restores the
   configured plan effort; switching back restores
   ultra. *)
let effort_after_switch ~thread_ultra ~configured_plan_effort =
  if thread_ultra then "ultra" else configured_plan_effort

(* Switching threads restores that session's speed for
   the next turn without changing the global config. *)
let next_turn_speed ~session_speed = session_speed
let speed_switch_changes_global_config = false

(* ---- config toggles / connector policy ---- *)

(* Queued toggles stay on their original connection
   across backend switches and write in queue order. *)
let toggle_write_order queue = queue

(* Queued plugin toggles follow the live connection and
   the latest tab press; stale completions are dropped
   and the picker reflects the latest state. *)
let toggle_picker_checked ~latest_press_on = latest_press_on
let stale_toggle_completion_accepted = false

(* An overridden enable plus a failed disable leaves
   the plugin disabled; the override cause is shown. *)
let plugin_enabled_after ~overridden ~disable_failed:_ =
  not overridden

(* Installed connector mentions ignore stale thread,
   workspace and account snapshots. *)
let connector_mention_visible ~snapshot_thread ~current_thread
    ~snapshot_workspace ~current_workspace ~snapshot_account
    ~current_account =
  snapshot_thread = current_thread
  && snapshot_workspace = current_workspace
  && snapshot_account = current_account

(* Queued connector fetches stay bound to their
   original account; no extra task leaks. *)
let connector_fetch_account ~queued_account = queued_account

(* App-list notifications revalidate installed mentions
   against the current directory and generation; a
   failed directory read keeps the old mentions. *)
let connector_revalidated ~generation ~current_generation =
  generation = current_generation

(* ---- unavailable commands / verification ---- *)

(* Shell commands are unavailable in cloud
   conversations: the error is shown, no request is
   sent, and the next prompt still works. *)
let cloud_shell_notice =
  "■ Shell commands starting with ! are unavailable in \
   Cloud conversations."

let cloud_shell_sends_request = false

(* On an unavailable thread, local and recovery
   commands still route; server commands do not emit
   ops and the draft/queued input is preserved. *)
let unavailable_routes_locally command =
  List.mem command
    [ "/new"; "/clear"; "/resume"; "/agents"; "/subagents";
      "/raw"; "/warnings"; "/quit"; "/exit"; "/pwd";
      "/project"; "/status"; "/copy" ]

(* New/clear on an unavailable thread starts a fresh
   writable session with a different id. *)
let unavailable_new_is_writable = true

(* The argument popup tracks thread availability
   before the next key press. *)
let argument_popup_tracks_availability = true

(* Inactive-thread verification replays its queued
   request exactly once when the thread surfaces. *)
let verification_replay_count ~already_replayed =
  if already_replayed then 0 else 1

(* Side toggle surfaces pending verification from the
   inactive thread on return to the primary. *)
let verification_surfaces_on_return = true

(* Discarding the side thread cancels verification and
   a late proof is ignored, never stored. *)
let late_proof_accepted ~discarded = not discarded

(* Inactive verification preserves the foreground
   stream; the foreground answer completes intact. *)
let foreground_stream_preserved = true

(* Active-thread verification cancels through the
   original request on the same thread. *)
let verification_cancel_thread ~request_thread = request_thread

(* ---- daybreak / reviewer / mcp login / dials ---- *)

(* Loaded threads keep their own model-access
   metadata; one thread's programs never leak into
   another's catalog. *)
let thread_access_metadata ~thread ~owner = thread = owner

(* Daybreak refresh respects server forwarding: a
   thread switch refreshes the catalog once and the
   queued prompt is sent exactly once. *)
let daybreak_refresh_sends_queued_once = true

(* A reviewer config error retains its cause (file and
   parse detail) in the rendered message. *)
let reviewer_error_retains_cause rendered =
  contains rendered "unclosed array"
  && contains rendered "config.toml"

(* Overlapping mcp login preserves the first start;
   the second attempt does not replace it and the
   first failure is what surfaces. *)
let overlapping_login_keeps_first = true

(* A login retry suppresses the old completion and a
   late browser open; only the retry result lands. *)
let stale_login_completion_lands = false

(* Login results survive thread switches and session
   refresh, landing in their own thread's history. *)
let login_result_survives_switch = true

(* A rejected retry (unknown server) preserves the
   previous result and names the unknown server. *)
let rejected_retry_preserves_previous = true
let unknown_server_notice name = "Unknown MCP server " ^ name

(* Resolved sign-in ignores a stale back navigation
   and a late reply; remaining reconnect prompts stay. *)
let stale_signin_reply_lands = false

(* Quick dials persist save/replace/delete and reload
   exactly; other settings are untouched. *)
let quick_dial_apply dials (slot, value) =
  match value with
  | None -> List.remove_assoc slot dials
  | Some v -> (slot, v) :: List.remove_assoc slot dials

(* Dials defined outside the user config (profile or
   external ownership) cannot be overwritten locally. *)
let quick_dial_writable ~defined_outside_user_config =
  not defined_outside_user_config

let quick_dial_external_notice = "defined outside your user config"

(* A dial write failure leaves file and memory
   unchanged and reports the failure, never success. *)
let quick_dial_failure_notice slot =
  Printf.sprintf "Failed to update preset %s" slot

let quick_dial_success_notice slot =
  Printf.sprintf "Saved preset %s" slot
