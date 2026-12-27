(* App tail / buffered-replay decision state (tui support
   round 5 line A, 2026-12-27).  Semantic 1:1 decision
   surfaces for the remaining app/tests.rs tail,
   app/tests/buffered_replay.rs and the first
   new_session lookup test; form not copied.  Fail-open
   first: foreign/child notifications never render in the
   primary thread, a failed server close keeps local side
   state, late events for abandoned sides are ignored and
   never become actionable approvals, private voice
   reasoning is suppressed even after its delegation
   marker is evicted, feedback never turns a failed local
   save into an upload and only consented logs are saved,
   remote/server-only cwd never leaks into local config,
   cyber auto-review falls back to the user reviewer when
   unavailable or forbidden by requirements, and a
   misalignment replay whose turn start was evicted
   blocks instead of continuing.  Snapshot-golden entries
   are pinned on state/wording only; the golden format
   stays frozen.  Registered unwired gap: the live app
   loop does not yet delegate to this module end to end;
   pins cover decision surfaces, not PTY frames.  ococ
   overlap registered only; no replacement. *)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let count_occurrences hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub hay i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

(* ---- MCP startup notifications / side threads ---- *)

(* A startup notification renders live only in its own
   active thread; in any other (primary) view it is
   buffered for that thread's replay, exactly once. *)
let mcp_startup_renders_live ~active ~owner = active = Some owner

let mcp_startup_replay_count ~buffered_for_owner ~already_rendered =
  if already_rendered then 0 else min buffered_for_owner 1

let restore_side_user_message = function
  | Some text -> text
  | None -> ""

(* Discard selection: only leaving the active side for a
   different thread discards it. *)
let side_to_discard_after_switch ~active ~side ~switching_to =
  if active = Some side && switching_to <> side then Some side
  else None

type side_state = {
  active : string option;
  side_threads : string list;
  agents : string list;
  channels : string list;
  abandoned : string list;
  dynamic_tasks : (string * string) list;
}

let remove x = List.filter (fun y -> y <> x)

(* Server close success removes navigation + side entry;
   failure keeps every piece of local state (fail-closed:
   never drop a side the server still has open). *)
let discard_side_thread st ~side ~server_close_ok =
  if not server_close_ok then (false, st)
  else
    ( true,
      { st with
        side_threads = remove side st.side_threads;
        agents = remove side st.agents } )

(* Background cleanup removes local state, abandons the
   side so late events are ignored, and aborts only this
   backend's dynamic-tool tasks (foreign backend tasks
   with the same request id survive). *)
let discard_side_in_background st ~side ~backend =
  { active = st.active;
    side_threads = remove side st.side_threads;
    agents = remove side st.agents;
    channels = remove side st.channels;
    abandoned = side :: st.abandoned;
    dynamic_tasks =
      List.filter (fun (b, _) -> b <> backend) st.dynamic_tasks }

let late_event_accepted st ~thread =
  not (List.mem thread st.abandoned)
  && List.mem thread st.channels

let late_approval_actionable st ~thread =
  late_event_accepted st ~thread

(* Already-closed side: local removal without server RPC;
   the active view clears. *)
let discard_closed_side st ~side =
  { st with
    active = (if st.active = Some side then None else st.active);
    side_threads = remove side st.side_threads;
    agents = remove side st.agents;
    channels = remove side st.channels }

(* Closed-agent return target: only a shutdown of the
   active non-primary thread switches back to primary,
   and never while that thread's shutdown exit is
   pending (another thread's pending exit does not
   block the switch). *)
let closed_agent_return_target ~is_shutdown ~active ~primary
    ~pending_shutdown_exit =
  match (is_shutdown, active, primary) with
  | true, Some a, Some p
    when a <> p && pending_shutdown_exit <> Some a ->
      Some (a, p)
  | _ -> None

(* ---- clear / ctrl-L / reflow ---- *)

let clear_ui_header ~transcript =
  (* Fresh header only: no story text, no replayed tip. *)
  ignore transcript;
  "OpenAI Codex"

type clear_state = {
  transcript_cells : string list;
  deferred : string list;
  emitted : bool;
  overlay : bool;
  backtrack_primed : bool;
  backtrack_preview : bool;
  backtrack_pending : bool;
  thread_id : string option;
  draft : string;
  skill_warnings_seen : string list;
}

(* Clear-only UI reset drops transcript/overlay/backtrack
   and re-arms skill warnings, but preserves the chat
   session (thread + draft). *)
let reset_ui_after_clear st =
  { st with
    transcript_cells = [];
    deferred = [];
    emitted = false;
    overlay = false;
    backtrack_primed = false;
    backtrack_preview = false;
    backtrack_pending = false;
    skill_warnings_seen = [] }

let newly_active_skill_warnings st errors =
  List.filter
    (fun e -> not (List.mem e st.skill_warnings_seen))
    errors

(* Ctrl-L clears the screen only: transcript, draft and
   older-history paging survive; the compact repaint
   shows the newest exchange, not the earlier one. *)
let ctrl_l_repaint ~exchanges =
  match List.rev exchanges with
  | newest :: _ -> [ "OpenAI Codex"; newest ]
  | [] -> [ "OpenAI Codex" ]

let take_last n xs =
  let len = List.length xs in
  List.filteri (fun i _ -> i >= len - n) xs

(* Capped reflow renders the recent suffix only; uncapped
   renders every cell (also under the row limit). *)
let reflow_rows ~row_cap rows =
  match row_cap with
  | None -> rows
  | Some cap -> take_last cap rows

let reflow_width ~width ~pet_enabled =
  if pet_enabled then min width 39 else width

(* Closing a fullscreen inline overlay restores history
   exactly once; content-height popups do not rebuild
   scrollback.  Copy-picker opening never reflows and
   preserves scrollback/deferred state. *)
let overlay_close_restores ~fullscreen ~already_restored =
  fullscreen && not already_restored

let copy_picker_open ~transcript_cells ~deferred ~emitted
    ~older_history =
  (transcript_cells, deferred, emitted, older_history, false)

(* Initial/thread-switch replay buffer: active only with
   a row cap, keeps recent rows / transcript tail, and
   retains no lines in tail mode. *)
type replay_buffer = {
  render_from_transcript_tail : bool;
  retained : string list;
}

let replay_buffer ~row_cap ~rows =
  match row_cap with
  | None -> None
  | Some cap ->
      Some
        { render_from_transcript_tail = true;
          retained = take_last cap rows }

let thread_switch_buffer ~row_cap =
  match row_cap with
  | None -> None
  | Some _ ->
      Some { render_from_transcript_tail = true; retained = [] }

(* Required stream reflow during capped initial replay
   consumes the buffer, schedules a reflow and renders
   the transcript tail (never the stale streamed tail),
   surviving a transcript overlay open/close. *)
let required_reflow_during_replay ~buffer_active ~overlay_open =
  ignore overlay_open;
  if buffer_active then (false, true) else (false, false)

let directive_only_completion lines =
  List.filter (fun l -> not (contains l "::directive")) lines

let height_shrink_schedules_reflow ~old_height ~new_height =
  new_height < old_height

let resize_same_size_schedules ~old_size ~new_size =
  old_size <> new_size

(* Empty-transcript resize still schedules a settled-size
   recheck; owned-stream reflow at allocated width does
   not report activity until unseen output arrives. *)
let empty_resize_recheck ~transcript_empty ~size_changed =
  transcript_empty && size_changed

let owned_stream_activity ~unseen_output =
  if unseen_output then "New activity" else "Back to bottom"

(* Thread replacement clears the previous transcript and
   deferred lines before replay, even if the transport
   disconnects first. *)
let replacement_transcript ~previous:_ ~next_prompts =
  next_prompts

(* ---- goals ---- *)

let goal_pause_resume_message ~has_goal ~tools_enabled
    ~check_failed =
  if check_failed then
    "\xe2\x96\xa0 Could not check whether goals are enabled. \
     Try again."
  else if not tools_enabled then
    "\xe2\x96\xa0 Goal tools are disabled in this chat. Use \
     /new to start a chat with goals."
  else if not has_goal then
    "\xe2\x96\xa0 No goal is set. Use `/goal <objective>` to \
     create one."
  else "\xe2\x80\xa2 Use /goal to enable persistent mode, then send your task."

let no_goal_currently_set = "\xe2\x96\xa0 No goal is currently set."

(* Long objectives materialize to a managed file and need
   confirmation before paste/replace; small ones stay
   inline.  A path outside the managed home is not
   managed (never cleaned up as if it were). *)
let goal_needs_materialize ~objective_len ~has_image =
  objective_len > 4000 || has_image

let goal_path_is_managed ~codex_home ~path =
  contains path (codex_home ^ "/goals/")

let replace_goal_confirmation ~new_objective =
  [ "Replace goal?"; "New objective: " ^ new_objective;
    "1. Replace current goal  Set the new objective and \
     start it now";
    "2. Cancel                Keep the current goal";
    "enter select \xc2\xb7 esc back" ]

(* ---- feedback ---- *)

type feedback_outcome = {
  uploaded : bool;
  saved_path : string option;
  staged_cleaned : bool;
  history_cell : string;
  extra_logs : string list option;
  model_request_share : string option;
}

(* Submission stages only consented logs, cleans the
   staging dir even on error, and emits an error history
   cell; omitted client logs are disclosed, never
   silently dropped. *)
let feedback_submit ~invalid_thread ~include_logs ~consented_logs
    ~staged_logs =
  let kept =
    if include_logs then
      List.filter (fun l -> List.mem l consented_logs) staged_logs
    else []
  in
  { uploaded = not invalid_thread;
    saved_path = None;
    staged_cleaned = true;
    history_cell =
      (if invalid_thread then
         "invalid thread id\n\nTUI client logs were omitted \
          because they could not be staged on the app-server."
       else "Feedback uploaded.");
    extra_logs = (if kept = [] then None else Some kept);
    model_request_share = None }

(* Local save: ZIP under <home>/feedback with an 8-char
   suffix, only consented logs, and never an upload --
   not even when the destination cannot be written, and
   not on a non-local server. *)
let feedback_local_save ~is_local ~writable ~include_logs
    ~consented_logs =
  if not is_local then
    Error "Saving a feedback ZIP requires a local app server."
  else if not writable then
    Error "fs/createDirectory failed"
  else
    Ok
      { uploaded = false;
        saved_path = Some "feedback/codex-diagnostics-a1b2c3d4.zip";
        staged_cleaned = true;
        history_cell = "Feedback ZIP saved";
        extra_logs =
          (if include_logs then Some consented_logs else None);
        model_request_share = None }

let feedback_saved_receipt path =
  "\xe2\x80\xa2 Feedback ZIP saved to " ^ path

(* Feedback for an inactive thread replays into its
   origin thread only. *)
let feedback_replay_target ~origin ~active =
  ignore active;
  origin

(* ---- backtrack / prompt edit ---- *)

let backtrack_selection ~prompts ~selected =
  if List.mem selected prompts then Some selected else None

let backtrack_branch ~selection ~branch_ok ~transcript =
  if branch_ok then (true, transcript, selection)
  else (false, transcript, selection)

let prompt_edit_revert ~prompts ~target =
  List.filter (fun p -> p <= target) prompts

(* Backtrack Esc never steals vim insert escape; side
   conversations reject it (without stealing vim escape
   either) and report the unavailable wording. *)
let should_handle_backtrack_esc ~side ~vim_insert ~composer_empty =
  ignore composer_empty;
  (not side) && not vim_insert

let should_reject_side_backtrack_esc ~side ~vim_insert =
  side && not vim_insert

let side_backtrack_rejection =
  "\xe2\x96\xa0 Editing previous prompts is unavailable in \
   side conversations."

(* ---- resume cwd ---- *)

let remote_resume_current_cwd_rejection =
  "\xe2\x96\xa0 `tui.resume_cwd = \"current\"` requires \
   `--cd` when using a remote workspace"

(* Remote/exec resume with resume_cwd=current and no
   explicit --cd is rejected and the session continues;
   missing session metadata is non-fatal. *)
let resume_current_cwd_allowed ~remote ~explicit_cd =
  (not remote) || explicit_cd

let resume_without_metadata ~active =
  (true, active)

(* Server-only cwd stays out of local config/workspace
   roots and runtime overrides; configured or explicit
   cwd wins in-app, and the remembered current cwd stays
   at the launch cwd across resumes. *)
type resume_cwd = {
  effective : string;
  local_workspace_roots : string list;
  runtime_override : string option;
}

let remote_resume_cwd ~server_cwd ~local_roots =
  { effective = server_cwd;
    local_workspace_roots = local_roots;
    runtime_override = None }

let in_app_resume_cwd ~configured ~explicit ~session_cwd =
  match explicit with
  | Some c -> c
  | None -> ( match configured with Some c -> c | None -> session_cwd)

let remembered_current_cwd ~launch ~resumed:_ = launch

(* ---- replay / session ---- *)

let replay_turn_history turns = turns

let replace_widget_collab_metadata ~agents =
  List.map (fun (name, role) -> name ^ " [" ^ role ^ "]") agents

let refreshed_snapshot_persists ~session ~turns = (session, turns)

let new_session_shutdown_previous ~previous =
  match previous with Some _ -> [ "shutdown-previous" ] | None -> []

(* Shutdown-first exit: immediate exit whether the
   shutdown submit fails or goes through the app server;
   no Op is submitted and no pending exit remains. *)
let shutdown_first_exit ~submit_ok:_ = ("exit", None, [])

let interrupt_without_active_turn ~has_active =
  if has_active then (true, true) else (true, false)

(* Override turn context sends a thread-settings update;
   the session model/effort stay until the notification
   confirms, collaboration mode/service tier sync from
   the notification. *)
type turn_context = {
  model : string;
  effort : string;
  mode : string;
  service_tier : string option;
  approval_policy : string;
}

let override_turn_context ctx ~notified_mode ~notified_tier =
  ( [ "thread/settings/update" ],
    { ctx with mode = notified_mode; service_tier = notified_tier } )

(* Inactive-thread settings notifications update only the
   cached collaboration mode, never the active widget. *)
let inactive_settings_notification ~active_model ~cached_mode
    ~notified_mode =
  (active_model, if cached_mode = "" then notified_mode else notified_mode)

(* ---- cyber / thread settings ---- *)

(* Cyber selection defaults to auto-review only when the
   guardian feature and requirements allow it; otherwise
   the user reviewer with on-request policy.  A pending
   permission selection blocks the model change, and no
   further selection is offered until permissions are
   confirmed.  Changing reasoning preserves the selected
   permissions. *)
let cyber_reviewer ~guardian_enabled ~auto_review_allowed
    ~on_request_allowed =
  if not on_request_allowed then None
  else if guardian_enabled && auto_review_allowed then
    Some "auto-review"
  else Some "user"

let cyber_model_change ~pending_permission ~confirmed =
  if pending_permission then (false, false)
  else (true, confirmed)

let cyber_reasoning_change ~permissions ~effort =
  (permissions, effort)

let thread_setting_params ~thread_id ~model ~effort ~mode =
  (thread_id, model, effort, mode)

(* ---- buffered replay / voice ---- *)

type replay_item = {
  kind : string; (* reasoning | typed | marker | delta | request *)
  text : string;
  private_ : bool;
  completed : bool;
}

(* Refreshed active reasoning accepts later deltas and
   the complete summary; the stale heading never shows. *)
let refreshed_reasoning ~stale_heading:_ ~later_deltas ~summary =
  later_deltas @ [ summary ]

(* Buffered replay keeps unfinished and unrelated deltas
   in arrival order. *)
let buffered_delta_order events = events

(* Voice delegation suppression: private reasoning of a
   delegated (voice) turn is hidden even after the
   marker is evicted from the buffer (delegated turn ids
   are retained), while typed reasoning/output before
   and after the handoff stays visible. *)
let visible_replay_items ~delegated_turns ~turn items =
  if List.mem turn delegated_turns then
    List.filter (fun it -> not it.private_) items
  else items

let voice_handoff_summaries items =
  List.filter_map
    (fun it ->
      if it.private_ then None else Some ("\xe2\x80\xa2 " ^ it.text))
    items

let switching_back_steering ~running ~draft =
  if running then draft else ""

(* Completed buffered text renders once, without
   streaming again; text before an interactive request
   is preserved verbatim. *)
let completed_replay_renders items =
  List.filter (fun it -> it.completed) items

let preserve_before_request events = events

(* Misalignment: replay after a continuation preserves
   the draft and does not flag a violation; if the turn
   start was evicted, replay blocks (Chat stopped). *)
let misalignment_replay ~turn_start_evicted ~draft =
  if turn_start_evicted then (true, "Chat stopped", draft)
  else (false, "", draft)

(* Foreground events keep arrival order beyond replay
   capacity; an active history batch is delivered
   directly without replay buffering. *)
let foreground_order ~capacity events =
  ignore capacity;
  events

let history_batch_delivery ~active batch =
  if active then (batch, []) else ([], batch)

(* Session lookup: missing rollout is None; an unreadable
   (empty) rollout is an error that keeps the current
   thread active and continues. *)
let session_lookup = function
  | `Missing -> Ok None
  | `Unreadable path ->
      Error
        ("thread/read failed: failed to read thread: \
          thread-store internal error: failed to read \
          session metadata " ^ path ^ ": rollout at " ^ path
         ^ " is empty (code -32603)")
  | `Found path -> Ok (Some path)
