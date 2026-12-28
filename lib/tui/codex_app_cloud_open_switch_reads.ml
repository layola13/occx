(* App cloud environments / open / switch wait / reads.
   Upstream (52baeae): app/cloud_environments.rs (74) +
   app/cloud_open.rs (289) + app/cloud_switch_wait.rs
   (328) + app/cloud_task_reads.rs (383).
   Transcription only (hard rule until 2026-12-24
   07:36 CST; no network/login/debug/pty).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse/image, tui_input
   editor/draft/selection, tui_dialog picker,
   permission.ml hybrid Once/Always/Reject shape,
   tui_util width/grapheme.  ococ has no saved cloud
   environments, read-only cloud preview reader,
   restricted-input cloud handoff, or cloud mention
   receipts; new-written codex surface.  0 lines moved.
   Approximations: ThreadId/ThreadKey strings, picker
   rows and transcript cells injected, async waits and
   filesystem receipts as decision plans, SHA-256 hex
   injected (never recomputed here). *)

(* ---- wording / constants copied 1:1 ---- *)
let loading_view_id = "cloud_environment_loading"
let cloud_environment_title = "Cloud environment"
let loading_environments_subtitle = "Loading saved environments…"
let default_environment_name = "Default"
let default_environment_description =
  "Use the default environment with the current GitHub project, \
   if available"
let workspace_environment_description = "Workspace environment"
let personal_environment_description = "Personal environment"
let environment_error_suffix = ". You can still use Default."
let search_environments_placeholder = "Search environments"
let canceled_error_wording = "Returned to Command Center"
let cloud_thread_fallback_title = "Cloud thread"
let reconnect_cloud_read_wording = "Reconnect to Cloud to read this chat."
let receipts_dir_name = "tui-thread-reference-capabilities"
let receipts_file_prefix = "cloud-"
let receipt_save_warn = "failed to save a Cloud mention receipt"
let cloud_switch_size_warn =
  "failed to inspect terminal size during cloud switch"
let cloud_switch_render_warn = "failed to render during cloud switch"
let committing_draw_warn = "failed to draw committing Cloud attachment"

(* ---- cloud_environments picker ---- *)
(* Loading view: picker params, view id above, title,
   loading subtitle, no items yet. *)
type picker_view = {
  view_id : string option;
  title : string;
  subtitle : string option;
  searchable : bool;
  search_placeholder : string option;
}

let loading_view =
  { view_id = Some loading_view_id;
    title = cloud_environment_title;
    subtitle = Some loading_environments_subtitle;
    searchable = false; search_placeholder = None }

type environment_choice = {
  name : string;
  description : string;
  saved : string option; (* saved environment id *)
  search_value : string;
  dismiss_on_select : bool;
}

(* Picker: Default always first (saved None); saved
   environments follow with workspace/personal
   description; an error empties the saved list and
   subtitles "{error}. You can still use Default." so
   Default remains usable.  Every item searches by its
   name, dismisses on select, and sends
   StartCloudConversation { source, saved_environment }.
   Picker is searchable with the placeholder above. *)
let environment_picker result environments =
  let saved, subtitle =
    match result with
    | `Ok -> (environments, None)
    | `Error error -> ([], Some (error ^ environment_error_suffix))
  in
  let default_choice =
    { name = default_environment_name;
      description = default_environment_description;
      saved = None; search_value = default_environment_name;
      dismiss_on_select = true }
  in
  let saved_choices =
    List.map
      (fun (name, workspace_shared, id) ->
        { name;
          description =
            (if workspace_shared then workspace_environment_description
             else personal_environment_description);
          saved = Some id; search_value = name;
          dismiss_on_select = true })
      saved
  in
  ( { view_id = None; title = cloud_environment_title; subtitle;
      searchable = true;
      search_placeholder = Some search_environments_placeholder },
    default_choice :: saved_choices )

(* ---- cloud_open preview reader ---- *)
type cloud_open_phase = Preparing | Committing | Canceled

(* preview_reader: only while the current view awaits a
   cloud connection with no transcript cells, a preview
   exists for the current key, its snapshot exists, and
   the reader has dot cells after updating history. *)
let preview_reader_plan ~cloud_pending ~transcript_empty
    ~has_preview ~has_snapshot ~reader_has_cells =
  cloud_pending && transcript_empty && has_preview && has_snapshot
  && reader_has_cells

(* update_history: both absent is a no-op; identical
   snapshot (same Arc or equal items) only replaces the
   stored Arc; otherwise rebuild cells (target thread,
   target cwd else config cwd, raw reasoning visible
   iff config shows it, config passed), replace the
   reader wholesale (a scrolled reader can pin its own
   copy; discard it on revocation), store snapshot,
   reapply phase footer. *)
type history_update_plan =
  | History_noop
  | History_keep_reader
  | History_rebuild_reader

let history_update_plan ~old_present ~new_present ~identical =
  match (old_present, new_present) with
  | false, false -> History_noop
  | true, true when identical -> History_keep_reader
  | _ -> History_rebuild_reader

let raw_reasoning_visibility ~show_raw_agent_reasoning =
  if show_raw_agent_reasoning then `Visible else `Hidden

(* set_phase footer: title is the task title once items
   exist (an unnamed task's title can be its first
   message), else "Cloud thread"; Preparing shows
   "Esc back · Opening {title}…", Committing shows
   "Connecting to {title}…" (dim), Canceled leaves the
   footer untouched. *)
let phase_footer phase ~has_items ~title =
  let title = if has_items then title else cloud_thread_fallback_title in
  match phase with
  | Preparing -> Some ("Esc back · Opening " ^ title ^ "…")
  | Committing -> Some ("Connecting to " ^ title ^ "…")
  | Canceled -> None

(* finish_cloud_open: take the opening; unless canceled,
   drain thread input discarding typeahead (even an
   attached blank task can restore a writable draft);
   schedule a frame either way.  No opening, no-op. *)
let finish_cloud_open_plan = function
  | None -> `No_opening
  | Some Canceled -> `Schedule_frame_only
  | Some (Preparing | Committing) -> `Drain_discard_typeahead_and_frame

(* begin_cloud_open: bind preview first (Enter can
   precede the draw for a newly highlighted row), build
   reader in Preparing, install it; a parked root keeps
   Command Center visible during preflight (first
   serviced wait draws the footer); otherwise service a
   Draw now and clear the opening on error. *)
let begin_cloud_open_plan ~parked =
  if parked then `Keep_center_visible else `Service_draw_now

(* handle_cloud_open_event order: release key consumed
   by view transition returns; no opening returns;
   snapshot only through a current cloud handle;
   Canceled phase errors Canceled; key layout/chords
   resolve in Global+Pager contexts except Esc/ctrl-c
   bypass chords, Pending/Cancelled/Ignored swallow the
   key, Completed dispatches; ctrl-c sends Exit
   ShutdownFirst; ctrl-c, Esc press, or open-agents key
   cancels unless Committing (then swallowed Ok);
   update history; owned screen syncs presentation +
   collapse setting; screen size checked; only reader
   navigation is fed (pager keys schedule a frame,
   scroll mouse, Draw/Resize/FocusGained/Resume draw;
   Enter/paste/live actions have no destination). *)
type cloud_open_key_plan =
  | Open_key_swallowed_by_chord
  | Open_key_cancel
  | Open_key_committing_swallowed
  | Open_key_reader_navigation
  | Open_key_ignored

let cloud_open_key_plan ~phase ~is_ctrl_c ~is_esc_press
    ~is_open_agents ~chord_pending_or_cancelled ~reader_navigates =
  if chord_pending_or_cancelled then Open_key_swallowed_by_chord
  else if is_ctrl_c || is_esc_press || is_open_agents then
    if phase = Committing then Open_key_committing_swallowed
    else Open_key_cancel
  else if reader_navigates then Open_key_reader_navigation
  else Open_key_ignored

let cloud_open_snapshot_plan ~handle_is_cloud ~catalog_current
    ~has_preview =
  handle_is_cloud && catalog_current && has_preview

type cloud_open_event_plan =
  | Open_event_draw_reader
  | Open_event_scroll_reader
  | Open_event_ignore

let cloud_open_event_plan = function
  | `Draw | `Resize | `Focus_gained | `Resume -> Open_event_draw_reader
  | `Mouse_scroll_up | `Mouse_scroll_down -> Open_event_scroll_reader
  | `Key | `Paste | `Mouse_other | `Focus_lost -> Open_event_ignore

(* wait_for_cloud_open: already Canceled errors at once;
   biased select services events before the request;
   an event error while Committing warns (wording
   above) and awaits the request anyway, otherwise the
   error (incl. Canceled) returns. *)
let wait_cloud_open_error_plan ~phase_at_entry =
  if phase_at_entry = Some Committing then `Warn_and_await_request
  else `Return_error

(* ---- cloud_switch_wait restricted input ---- *)
type clipboard_handoff = Continue_editing | Settle_before_next_view
type restricted_mode = Cloud_handoff_mode | Draft_handoff_mode

type switch_progress =
  | Connecting of clipboard_handoff * restricted_mode
  | Failed

(* Mode: same-backend cloud environment change (target
   already Cloud) is edit-only DraftHandoff; switching
   from another backend is CloudHandoff, where Enter
   confirms only the draft.  Failed progress also uses
   DraftHandoff. *)
let switch_mode ~target_is_cloud =
  if target_is_cloud then Draft_handoff_mode else Cloud_handoff_mode

let progress_mode = function
  | Connecting (_, mode) -> mode
  | Failed -> Draft_handoff_mode

(* handle_cloud_switch_event order: screen size error
   warns (wording above) and continues; right-click
   paste invalidated except cloud-handoff keys (chord
   prefix is not an edit; resolved submit checked
   before canceling a pending paste); finish image
   paste with overlay gate; FocusLost/Resume cancels
   hidden document primaries; clipboard poll retains
   copy feedback for the ordinary loop; pending
   right-click paste: Draw cancels hidden primary +
   advances clipboard, Resize schedules a frame. *)
let invalidate_paste_plan ~mode ~is_key =
  not (mode = Cloud_handoff_mode && is_key)

(* ctrl-c press: clear pending paste + chord; if the
   handoff input does not handle cancellation and no
   modal/popup is active, Exit ShutdownFirst, clear
   hint, Break; else show hint and Continue. *)
let switch_ctrl_c_plan ~cancel_handled ~modal_or_popup_active =
  if (not cancel_handled) && not modal_or_popup_active
  then `Exit_break
  else `Show_hint_continue

(* Vim insert escape recovery strips ALT and prepends a
   plain Esc, unless owned-screen jump target matches.
   Per key: pending cloud submission keys first
   (cancel chord), else chord routing; cloud handoff
   guards pending paste submission and invalidates
   right-click paste before restricted handling. *)
let vim_escape_plan ~should_recover ~owned_screen_jump =
  should_recover && not owned_screen_jump

(* Paste normalizes CRLF and CR to LF, cancels chord,
   shows hint.  Draw/Resize/Resume/FocusGained: handoff
   paste tick defers screen size and returns, else
   pre-draw tick + draw.  FocusLost cancels chord +
   hint.  Mouse starts right-click paste (DraftHandoff
   context) only when no cloud submission is pending. *)
let normalize_paste text =
  let buffer = Buffer.create (String.length text) in
  let index = ref 0 in
  while !index < String.length text do
    (match text.[!index] with
     | '\r' ->
         Buffer.add_char buffer '\n';
         if !index + 1 < String.length text
            && text.[!index + 1] = '\n'
         then incr index
     | c -> Buffer.add_char buffer c);
    incr index
  done;
  Buffer.contents buffer

let switch_mouse_plan ~cloud_submission_pending =
  not cloud_submission_pending

(* Footer hint: connecting with a pending submission
   shows nothing; forking shows "Forking
   conversation…"; connecting shows "Connecting to
   Cloud…"; failed shows "Cloud conversation did not
   open" / "draft kept".  Clearing cancels the chord
   and clears the override unless submission pending. *)
let switch_hint progress ~submission_pending ~fork_in_progress =
  match progress with
  | Connecting _ when submission_pending -> None
  | Connecting _ when fork_in_progress ->
      Some ("Forking conversation…", "")
  | Connecting _ -> Some ("Connecting to Cloud…", "")
  | Failed -> Some ("Cloud conversation did not open", "draft kept")

let clear_hint_plan ~submission_pending = not submission_pending

(* draw_cloud_switch: prepare size, pre-render, render
   frame; any error warns wording above. *)
let draw_switch_steps =
  [ "prepare_draw_size"; "handle_draw_pre_render";
    "render_chat_widget_frame" ]

(* finish_failed_cloud_switch: take handoff
   confirmation, Failed hint, draw, then drain so input
   stays restricted through the failure frame and any
   input that arrived during its paint. *)
let failed_switch_steps =
  [ "take_handoff_confirmation"; "show_failed_hint"; "draw";
    "drain_events" ]

(* drain_cloud_switch_events: settling clipboard with a
   pending paste or image deadline schedules a frame;
   deadline is max(composer paste deadline, clipboard
   deadline when settling) else now; timeout/end with a
   clipboard deadline services a synthetic Draw and
   clears the pending paste; Break propagates; hint
   cleared at the end. *)
let drain_deadline_plan ~settle_clipboard ~has_composer_deadline
    ~has_clipboard_deadline =
  if has_composer_deadline
     || (settle_clipboard && has_clipboard_deadline)
  then `Max_deadline
  else `Now

let drain_timeout_plan ~clipboard_deadline_present =
  if clipboard_deadline_present then `Synthetic_draw_and_clear
  else `Break_out

(* wait_for_fork: non-cloud mode just awaits; cloud
   mode waits with SettleBeforeNextView and transposes
   exit-None.  wait_for_cloud_switch: cancel chord,
   hint, draw, schedule frame if paste/image pending
   (completion frame can arrive between phases), biased
   select operation before events, Break (exit) returns
   Ok None dropping the operation; error drains through
   the failed path, success drains connecting; Break
   there also Ok None; else Ok Some result.  Other app
   actions wait, so no competing navigation installs a
   cloud stream. *)
let fork_wait_plan ~is_cloud_mode =
  if is_cloud_mode then `Restricted_wait else `Await_directly

type switch_wait_outcome =
  | Switch_exit_none
  | Switch_failed_drain
  | Switch_success_drain

let switch_wait_outcome ~event_break ~operation_error =
  if event_break then Switch_exit_none
  else if operation_error then Switch_failed_drain
  else Switch_success_drain

(* finish_cloud_handoff: drain with SettleBeforeNextView
   + CloudHandoff; only on Continue bind the cloud
   submission destination (settle input incl.
   cancellation before arming the send). *)
let finish_handoff_plan ~drain_continue = drain_continue

(* ---- cloud_task_reads authority ---- *)
(* Only the TUI records a selection; app-server messages
   may confirm it but cannot add targets.  State:
   submitted by client id, admitted targets, receipts,
   revision token.  Debug prints CloudTaskReads(..). *)
type cloud_reads = {
  submitted : (string * (string option * string list)) list;
  admitted : string list;
  receipts : string option; (* receipts root path *)
  revision : int;
}

let empty_cloud_reads =
  { submitted = []; admitted = []; receipts = None; revision = 0 }

(* record: changed receipts reset everything first; a
   turn id admits all targets and saves receipts; the
   submitted selection always overwrites by client. *)
let record_reads state ~client ~targets ~turn_id ~receipts =
  let state =
    if state.receipts <> receipts then
      { empty_cloud_reads with receipts; revision = state.revision }
    else state
  in
  let admitted =
    match turn_id with
    | None -> state.admitted
    | Some _ ->
        List.fold_left
          (fun acc target ->
            if List.mem target acc then acc else target :: acc)
          state.admitted targets
  in
  let submitted =
    (client, (turn_id, targets))
    :: List.filter (fun (c, _) -> c <> client) state.submitted
  in
  ({ state with admitted; submitted },
   turn_id <> None && receipts <> None)

(* confirm: user message with client id, known
   selection, turn matches or unset; confirmed targets
   are mentioned ids intersected with the selection;
   first confirmation stamps the turn and saves
   receipts for confirmed only; admitted extends. *)
let confirm_targets ~selection_targets ~mentioned =
  List.filter (fun target -> List.mem target selection_targets)
    mentioned

let confirm_plan ~has_client_id ~has_selection ~selection_turn
    ~turn =
  has_client_id && has_selection
  && (selection_turn = None || selection_turn = Some turn)

(* First confirmation stamps the turn + saves receipts
   only when at least one target confirmed. *)
let confirm_stamp_plan ~selection_turn ~confirmed_nonempty =
  selection_turn = None && confirmed_nonempty

(* observe: ThreadReverted resets all; ItemCompleted
   confirms; anything else ignored.  refresh: new
   revision, admitted cleared, then every turn item
   reconfirms (skipped when nothing submitted). *)
let observe_reads_plan = function
  | `Thread_reverted -> `Reset_all
  | `Item_completed -> `Confirm
  | `Other -> `Ignore

let refresh_reads_plan ~submitted_empty = not submitted_empty

(* Receipts: root = home/tui-thread-reference-
   capabilities/cloud-{sha256 hex of JSON [viewer,
   caller]}; stores a turn locator per admission, never
   prompts or cloud credentials; the app server can
   confirm a selection but cannot create this record. *)
let receipts_root ~home ~digest_hex =
  home ^ "/" ^ receipts_dir_name ^ "/" ^ receipts_file_prefix
  ^ digest_hex

(* save: only a UUID client id becomes a file name;
   paths root/{target}/{client}, content is the turn
   id, written atomically on a blocking task; failure
   warns wording above. *)
let receipt_path ~root ~target ~client =
  root ^ "/" ^ target ^ "/" ^ client

let receipt_save_plan ~client_is_uuid = client_is_uuid

(* retained: unreadable target dir false; only a local
   hit warrants reading transcript; caller thread must
   read, be non-ephemeral, OpenAI provider; legacy
   history reads turns once, paginated reads only the
   selected turns (first page limit 1, then
   HISTORY_ITEM_PAGE_LIMIT, ascending, images deferred,
   command/mcp output deferred, cursor must be fresh
   non-empty); file names must be UUIDs; match is a
   user message with that client id mentioning target
   in the recorded turn. *)
let retained_gate_plan ~dir_readable ~thread_readable ~ephemeral
    ~is_openai_provider =
  dir_readable && thread_readable && not ephemeral
  && is_openai_provider

let retained_page_limit ~first_page ~history_item_page_limit =
  if first_page then 1 else history_item_page_limit

let retained_cursor_plan ~next_cursor ~seen =
  match next_cursor with
  | Some cursor when cursor <> "" && not (List.mem cursor seen) ->
      Some cursor
  | _ -> None

(* cloud_task_receipts: ephemeral config, no connected
   cloud owner, non-cloud handle, or no viewer -> None. *)
let receipts_available_plan ~ephemeral ~has_cloud_owner
    ~handle_is_cloud ~has_viewer =
  (not ephemeral) && has_cloud_owner && handle_is_cloud && has_viewer

(* resolve_cloud_task_read order: closed reply returns;
   foreign caller backend, self target, or non-Embedded
   mode replies Ok None; epoch defaults to registry
   cloud-task epoch; store from channel (backend unset
   or caller's) else parked store, else Ok None;
   contended lock respawns off the input loop (biased:
   reply closed wins) and re-sends the event; session
   must be caller's thread on the OpenAI provider (the
   daemon default login can differ) else Ok None;
   route needs a live epoch and cloud handle else the
   reconnect wording; admitted + same receipts replies
   route now; receipts spawn retained proof (refresh/
   revert revision or reply close cancels; found +
   live revision routes, else Ok None); no receipts
   replies Ok None.  The tool owns the timeout. *)
type resolve_read_plan =
  | Resolve_reply_closed
  | Resolve_none
  | Resolve_requeue_after_lock
  | Resolve_route_now
  | Resolve_spawn_receipt_proof

let resolve_read_plan ~reply_closed ~caller_backend_matches
    ~self_target ~embedded_mode ~has_store ~lock_contended
    ~session_matches ~admitted_same_receipts ~has_receipts =
  if reply_closed then Resolve_reply_closed
  else if (not caller_backend_matches) || self_target
          || not embedded_mode
  then Resolve_none
  else if not has_store then Resolve_none
  else if lock_contended then Resolve_requeue_after_lock
  else if not session_matches then Resolve_none
  else if admitted_same_receipts then Resolve_route_now
  else if has_receipts then Resolve_spawn_receipt_proof
  else Resolve_none

let read_route_plan ~epoch_alive ~has_cloud_handle =
  if epoch_alive && has_cloud_handle then `Route
  else `Error reconnect_cloud_read_wording

let app_cloud_open_switch_reads_pins_hold =
  let view, choices =
    environment_picker (`Error "boom") [ ("Env", true, "e1") ]
  in
  view.subtitle = Some "boom. You can still use Default."
  && List.length choices = 1
  && (List.hd choices).saved = None
  && phase_footer Preparing ~has_items:false ~title:"T"
     = Some "Esc back · Opening Cloud thread…"
  && phase_footer Canceled ~has_items:true ~title:"T" = None
  && normalize_paste "a\r\nb\rc" = "a\nb\nc"
  && switch_hint Failed ~submission_pending:false
       ~fork_in_progress:false
     = Some ("Cloud conversation did not open", "draft kept")
  && confirm_targets ~selection_targets:[ "a"; "b" ]
       ~mentioned:[ "b"; "c" ] = [ "b" ]
  && retained_page_limit ~first_page:true
       ~history_item_page_limit:50 = 1
  && resolve_read_plan ~reply_closed:false
       ~caller_backend_matches:true ~self_target:true
       ~embedded_mode:true ~has_store:true ~lock_contended:false
       ~session_matches:true ~admitted_same_receipts:true
       ~has_receipts:true = Resolve_none
