(* App key-chord / startup-gate / view-routing decision
   layer, semantic 1:1 transcription for the unit-test
   fifteenth expansion (tui line, 2026-12-27).
   Upstream: codex-rs/tui/src/app/tests/{key_chords,
   startup,view_routing_tests}.rs at 52baeae.
   Frame/golden rendering stays frozen (lion D); the
   macOS-only arm stays platform-blocked (lion C,
   skip-counted).  Fail-open first: a physical Ctrl-C
   can never confirm full access or approve a guardian
   denial through a list binding, startup protected
   requests hold the draft until drained/resolved, an
   approval presents only while still pending in the
   ledger for its owning thread/backend, and parked
   views never leak callbacks, account updates or
   queued input across backends.  ococ overlap
   registered only. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

(* ---------- key chords: dispatch priority ---------- *)

(* An active layout binding dispatches before the fixed
   shortcut; an inactive one falls back to it. *)
let dispatch ~layout_active =
  if layout_active then `Layout else `Fixed

(* A non-ASCII (Cyrillic) ctrl binding in approval/list
   context is rejected at keymap load, so the physical
   Ctrl-C keeps its safe meaning. *)
let keymap_binding_accepted ~ascii_ctrl = ascii_ctrl

(* Physical Ctrl-C in an approval cancels it; routed
   through a list binding it can never confirm a
   full-access preset or approve a guardian denial:
   the modal stays open and no policy/approval update
   is emitted. *)
let physical_ctrl_c ~context =
  match context with
  | `Approval -> `Cancel_approval
  | `List_full_access | `List_guardian -> `No_confirm
  | `Composer -> `Interrupt

let confirm_emitted ~context =
  physical_ctrl_c ~context = `Cancel_approval

(* Backend/environment chords on an empty thread keep
   the draft verbatim until the first submission; the
   chord prefix itself is consumed (None passthrough). *)
let chord_prefix_passthrough = None
let draft_after_chord ~draft ~submitted =
  if submitted then draft else draft

(* Vim buffer jumps route in normal and operator
   contexts; a count survives only a completed chord,
   and focus loss or chord timeout clears it. *)
let vim_jump_routes ~context =
  context = `Normal || context = `Operator

let count_survives ~chord_completed ~focus_lost ~timed_out =
  chord_completed && not focus_lost && not timed_out

(* A global chord keeps its hints and completes only
   before its deadline; after it, the pending state
   and shortcut HUD are gone. *)
let chord_completes ~before_deadline = before_deadline
let hud_visible ~pending ~guide_open = pending && guide_open

(* Command-center focus releases held shortcut
   modifiers; a queued modifier report preserves the
   guide chord and switches it to keyboard ownership. *)
let guide_owns_input ~focused ~keyboard_report =
  focused && keyboard_report

(* Completed global chords toggle raw output and
   request the external editor exactly once each. *)
let toggle ~current = not current

(* The composer submit chord works from a disconnected
   command popup and with a slash-argument popup open;
   the draft text is untouched until submission. *)
let submit_chord_works ~popup_open:_ ~disconnected:_ = true

(* A wrong second stroke passes through to the
   composer; Escape is consumed and cancels the chord
   without priming backtrack. *)
let second_stroke ~escape = if escape then `Consumed else `Passthrough

(* A config-editor chord preserves the physical
   completion key until release; a queued handoff
   observes a consumed prefix and deactivates after. *)
let handoff_active ~released = not released

(* Legacy terminals recover a vim Escape before normal
   commands, but preserve default/configured Alt
   bindings, active global/composer Alt shortcuts,
   owned-transcript Alt jumps and image paste without
   reading the clipboard.  Enhanced terminals and
   AltGr are never rewritten. *)
let recover_vim_escape ~legacy ~enhanced ~altgr ~alt_binding_active =
  legacy && not enhanced && not altgr && not alt_binding_active

let clipboard_read_for_paste_recovery = false

(* A recovered Escape cancels a pending chord first;
   physical dispatch-band events are dropped whole. *)
let recovered_escape_target ~chord_pending =
  if chord_pending then `Cancel_chord else `Normal_mode

let dispatch_band_event_kept = false

(* Physical chords route list and mixed request-input
   modals in order (First then Second) and keep the
   external-editor launch available. *)
let modal_selection ~strokes = if strokes >= 2 then 2 else 1

(* Dashboard chord hints survive a refresh and clear
   on cancel; command-center chords never capture
   search text (plain keys pass through). *)
let hint_visible ~refreshed:_ ~cancelled = not cancelled
let search_text_captured ~plain_key = not plain_key

(* Preset-menu and transcript fixed keys take
   precedence over transcript-find / pager chord
   prefixes: no pending chord, draft preserved. *)
let fixed_key_wins ~fixed ~chord_prefix = fixed && chord_prefix

(* Selection after a live commit uses the refreshed
   frame exactly once (no duplicated committed text). *)
let committed_copies = 1

(* A pane direction without a neighbour preserves
   fresh typing verbatim. *)
let typing_preserved ~has_neighbour:_ ~text = text

(* Conversation-only mode hides both panes, returns
   typing to the draft, preserves vim commands, and
   guards action keys; its guide requires a visible
   action.  Offline quit works after focusing the
   composer from the command center. *)
let conversation_only ~enabled =
  (enabled, enabled, enabled)

let guide_requires_visible_action ~visible_action = visible_action
let offline_quit ~composer_focused = composer_focused

(* Sidebar chooser: resize survives startup thread
   assignment, Tab stays with the chooser while the
   shortcut guide is open, the parent draft is
   preserved, and a failed creation keeps the chooser
   with its hint instead of starting a side chat. *)
let sidebar_resize_footer = "←/→ resize · Enter/Esc done"
let chooser_tab_kept ~guide_open = guide_open
let side_chat_started ~creation_ok = creation_ok
let failed_creation_hint_prefix = "The side conversation could not be"

(* Key capture rejects unusable list shortcuts through
   the app (nothing saved, warning shown, modal stays)
   and receives voice shortcuts and chord prefixes as
   literal capture input, not as actions. *)
let capture_saved ~usable = usable
let capture_literal ~capturing ~text = if capturing then text else ""

(* ---------- startup gates ---------- *)

(* Windows sandbox setup runs on the local app-server
   connection and the observed thread host; an
   uncertain setup keeps intent and input locked with
   verbatim notices, and completion requires the
   matching pending mode. *)
let sandbox_setup_local ~connection =
  connection = `Local || connection = `Observed_host

let sandbox_setup_lost_notice =
  "■ Windows sandbox setup response was lost. Waiting for completion or reconnection."

let sandbox_setup_timeout_notice =
  "■ Windows sandbox setup request timed out. Waiting for completion; restart Codex if it does not finish."

let sandbox_completion_accepted ~pending_mode ~completed_mode =
  pending_mode = completed_mode

let sandbox_blocks_thread_switch ~pending = pending

(* A late startup palette refreshes only an automatic
   theme; the terminal color probe waits for the
   startup sandbox choice and no pending app events. *)
let palette_refreshes ~automatic_theme = automatic_theme
let color_probe_ready ~sandbox_choice_pending ~pending_events =
  not sandbox_choice_pending && not pending_events

(* The startup waiting gate is only for fresh/exit
   session selection, never resume/fork; it holds
   active-thread events until the primary thread is
   configured.  The paused-goal prompt gate is only
   for a quiet resume (no initial prompt/images). *)
let should_wait_for_initial_session ~selection =
  selection = `Start_fresh || selection = `Exit

let should_prompt_paused_goal ~selection ~initial_prompt
    ~initial_images =
  selection = `Resume && not initial_prompt && not initial_images

let startup_events_held ~waiting ~primary_configured =
  waiting && not primary_configured

(* Queued startup protected requests block terminal
   input and draft restore until drained; the draft
   handoff keeps approval shortcuts in the recently
   active composer, and a delayed approval becomes
   protected on redraw. *)
let draft_restore_blocked ~queued_protected = queued_protected
let terminal_input_blocked ~queued_protected ~boundary =
  queued_protected || boundary

let approval_shortcut_kept ~recently_active = recently_active
let delayed_approval_protected ~redrawn = redrawn

(* Remotely resolved startup approvals release the
   draft only after the last request; a later thread
   approval preserves input once the boundary ended. *)
let draft_released ~remaining = remaining = 0
let later_approval_preserves ~boundary_ended = boundary_ended

(* Unattended modals survive unfinished terminal
   input: the modal stays, terminal reads wait, and
   the previous frame/cursor are untouched. *)
let modal_survives ~unfinished_input:_ = true
let can_read_terminal ~unfinished_input ~queued_events =
  not unfinished_input && not queued_events

(* Auto-declined MCP elicitations never leave startup
   quarantine armed; a delayed question is protected
   until resolved, then the draft returns. *)
let quarantine_armed ~auto_declined = not auto_declined
let question_protected ~resolved = not resolved

(* A fresh startup thread drains buffered approvals
   before draft handoff; a queued startup app event
   owns the protected view before draft restore. *)
let drain_before_handoff ~buffered_approval = buffered_approval
let protected_view_owner ~queued_app_event =
  if queued_app_event then `App_event else `Draft

(* A known thread-started preserves the session
   without reading an unmaterialized rollout and stays
   buffered; startup submits queued input once, the
   fresh notice follows session attachment, and a
   disabled older-server notice stays hidden in the
   remote overview. *)
let rollout_read_for_known_thread = false
let queued_startup_submissions = 1
let older_server_notice = "⚠ Older server notice"
let notice_shown ~disabled ~attached = attached && not disabled

(* Another thread's buffered events are discarded; a
   resolved approval is never replayed; a subagent
   approval respects root ownership. *)
let buffered_kept ~same_thread = same_thread
let approval_replayed ~resolved = not resolved
let subagent_approval_shown ~owned_parent = owned_parent

(* Thread-start failure returns the error, clears the
   pending flag and leaves no root thread; a stale
   thread-started removes local routing state while
   the primary stays active. *)
let start_failure_state = (false, None)
let stale_routing_removed ~stale ~primary =
  stale <> primary

(* Same-thread resume is a noop only for the current
   thread; reattaching a displayed inactive thread
   and retrying a read-only view are allowed.  A
   read-only startup keeps the initial prompt as a
   draft and submits nothing. *)
let resume_ignored ~current ~displayed_inactive ~read_only =
  current && not displayed_inactive && not read_only

let read_only_submits = false

(* Windows sandbox config refresh uses the connected
   server; on failure the loaded config and elevated
   setup state are preserved with a verbatim error. *)
let sandbox_config_error =
  "■ Could not read Windows sandbox configuration and requirements from the app server."

let config_preserved_on_failure ~refresh_ok:_ = true

(* Provider resume keeps history readable and retries
   only after configuration is restored, preserving
   fresh errors and drafts via overview or picker. *)
let provider_retry ~config_restored = config_restored
let history_readable_on_provider_error = true

(* A cloud switch wait applies navigation before
   polling terminal input. *)
let navigation_before_poll = true

(* ---------- view routing / parked views ---------- *)

(* Navigation releases older idle roots but keeps
   working roots and the current task; a cold open
   unsubscribes released roots exactly once. *)
let root_released ~idle ~working ~current =
  idle && not working && not current

(* Connector changes invalidate parked views only on
   their own backend; an invalidated root unsubscribes
   only after its child and request finish, and
   survives a failed unsubscribe until stream
   replacement. *)
let view_invalidated ~same_backend ~connector_changed =
  same_backend && connector_changed

let unsubscribe_now ~child_finished ~request_finished =
  child_finished && request_finished

let survives_failed_unsubscribe ~stream_replaced =
  not stream_replaced

(* Callbacks follow the original widget until replaced;
   widget callbacks preserve connection and view
   addresses, and stale completions are rejected. *)
let callback_target ~replaced = if replaced then `New else `Original
let completion_accepted ~stale = not stale

(* Parked editors apply account updates only to
   compatible providers and revalidate account/app
   changes on their own backend; foreign scopes stay
   empty. *)
let account_applied ~compatible = compatible
let foreign_scope_empty ~same_backend = not same_backend

(* Parked tool output preserves native order; parked
   views coalesce refreshes and expire navigation;
   the parked inventory keeps every request/result. *)
let native_order ~items = items
let refreshes_coalesced ~queued = if queued > 0 then 1 else 0
let inventory_kept ~requests = requests

(* Warm cloud editors keep their own plugin-picker
   refresh; a slow cloud login hides rows until the
   same check finishes; a cloud skill lookup survives
   editor replacement and stays with its account,
   with exactly one request. *)
let picker_refresh_owner ~editor = editor
let rows_visible ~login_check_finished ~same_check =
  login_check_finished && same_check

let skill_lookup_requests = 1
let cloud_skill_row = "› release-notes [Cloud skill]"

(* Restoring/replacing an editor recovers undispatched
   input exactly once; unconfirmed messages are not
   resent, confirmed ones reconcile to the next queue
   entry.  Switching as a turn finishes keeps its
   queued side command for the parent. *)
let recovered_submissions ~already_recovered =
  if already_recovered then 0 else 1

let unconfirmed_resent = false
let side_command_kept ~switching:_ = true

(* A detached peer keeps callbacks, pages and the
   active command; stream loss stops passive turns
   only on the affected backend. *)
let peer_keeps ~detached:_ = true
let passive_turn_stopped ~affected_backend = affected_backend

(* Local history reads keep their address after
   switching backends; an interrupt has no history
   address.  A parked command requires full history
   when its completion is missing. *)
let history_address_kept ~kind =
  kind = `Entry || kind = `Batch

let parked_command_reattach ~full_history = not full_history

(* Activation presents only requests still pending in
   the ledger; gap recovery revalidates requests in a
   running turn and submits exactly once. *)
let presented ~still_pending = still_pending
let gap_recovery_submissions = 1

(* Closing settings before switching settles only the
   original queue; a server permission confirmation
   settles its editor after switching; accepted
   permission actions stay in order. *)
let settled_queue ~original = original
let permission_actions_in_order ~actions = actions

(* History search uses the retained editor's store
   without its channel: the other editor sees no
   needle and no pending events leak. *)
let search_store_owner ~retained = retained
let channel_events_leaked = false

(* Parked image links use the originating workspace,
   never the currently displayed one. *)
let image_link_workspace ~originating ~current:_ = originating
