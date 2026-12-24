(* Analytics summary/task panel, agent-center hints,
   cloud overview preload, archived-thread handling and
   cloud-switch waiting.  Upstream: analytics/summary.rs
   (4 residual declarations), analytics/task_panel.rs (4),
   app/agent_center/hints.rs (4),
   app/agents_overview_preload.rs (4),
   app/archived_thread.rs (4) and app/cloud_switch_wait.rs
   (4) non-test bodies at 52baeae.  Host app effects are
   explicit plans; wording and guard order follow
   upstream.  ococ overlap: tui_dialog/mini shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed: VIEWS,
   select_summary, load_summary, summary_action, METRICS,
   task_metric, task_rows, task_lines, center_list_hint,
   center_filter_hint, center_help_lines,
   center_footer_hints, PreviewKey,
   preload_cloud_overview_thread, bind_cloud_preview,
   cloud_open_preview, show_read_only_thread,
   update_archived_thread, resume_displayed_thread,
   show_cached_read_only_thread, ClipboardHandoff,
   CloudSwitchProgress, show_cloud_switch_hint,
   clear_cloud_switch_hint *)

(* ---- analytics/summary.rs ---- *)

let token_activity_views = [ "Daily"; "Weekly"; "Cumulative" ]

(* Selecting summary zooms, hides help, scrolls top, and
   sets the group from the view position (default 0). *)
let select_summary_plan view =
  ( "Summary", true, false, 0,
    Option.map
      (fun v ->
        match
          List.fold_left
            (fun acc (i, item) ->
              match acc with
              | Some _ -> acc
              | None -> if item = v then Some i else None)
            None
            (List.mapi
               (fun i item -> (i, item))
               token_activity_views)
        with
        | Some index -> index
        | None -> 0)
      view )

(* Load only with both a connection frame and a live
   client; profile identity is ensured after the request. *)
let load_summary_plan ~has_connection ~has_live =
  if has_connection && has_live then
    [ "Load::start:live.profile" ]
  else []

let summary_action_step ~viewport_height = function
  | Some "MoveUp" -> Some (-1)
  | Some "MoveDown" -> Some 1
  | Some "PageUp" -> Some (-viewport_height)
  | Some "PageDown" -> Some viewport_height
  | Some "JumpTop" -> Some 0
  | Some "JumpBottom" -> Some 0
  | Some "Cancel" -> None
  | _ -> None

let summary_action_scroll = function
  | Some "JumpTop" -> Some 0
  | Some "JumpBottom" -> Some max_int
  | Some "Cancel" -> None
  | _ -> None

(* ---- analytics/task_panel.rs ---- *)

let task_metrics = [ "Weekly %"; "5-hour %"; "Balance credits" ]

(* Metric 2 compares balance credits; 0/1 compare weekly /
   five-hour percents, missing values sort by Option
   order, NaN comparisons are Equal. *)
let task_metric_value ~metric ~weekly ~five_hour ~balance =
  match metric with
  | 2 -> balance
  | 0 -> weekly
  | _ -> five_hour

let task_metric ~available ~chat_metric =
  if List.mem chat_metric available then chat_metric
  else List.hd available

(* Rows sort descending by the active metric (compare
   arguments swapped); not-ready tasks yield no rows. *)
let task_rows_plan ~ready =
  if ready then `Sort_descending_by_metric else `Empty

(* Row width clamps 1..111, text width one less (min 1);
   not-ready wraps the status message or the fixed
   no-usage line with range 0..1. *)
let task_lines_geometry width =
  let row_width = max 1 (min 111 width) in
  (row_width, max 1 (row_width - 1))

let task_lines_not_ready message =
  ( Option.value message ~default:"No task usage reported.",
    (0, 1) )

(* ---- app/agent_center/hints.rs ---- *)

(* List hints colliding with any agent-center action
   binding are suppressed. *)
let center_hint_suppressed_actions =
  [ "next_group"; "previous_group"; "resume"; "search";
    "new_task"; "new_worktree"; "fork"; "rename"; "stop";
    "archive"; "delete"; "hide"; "toggle_pin";
    "toggle_grouping" ]

let center_list_hint ~primary_hint ~colliding =
  if colliding then None else primary_hint

(* Filter hint joins Tab / Shift-Tab labels that are not
   center shortcuts, with '/'. *)
let center_filter_hint labels =
  String.concat "/" labels

let center_help_navigate =
  [ ("MoveUp", "Up"); ("MoveDown", "Down");
    ("Accept", "Open"); ("PageUp", "Page up");
    ("PageDown", "Page down"); ("JumpTop", "First item");
    ("JumpBottom", "Last item") ]

let center_help_lines_plan width =
  ("Navigate", center_help_navigate, width)

(* Footer: offscreen selection (without help) offers
   show-selection when editing allows; help suppresses. *)
let center_footer_hints_plan ~help ~selection_offscreen
    ~accept_hint ~editing_allows =
  if (not help) && selection_offscreen && editing_allows then
    match accept_hint with
    | Some label -> [ (label, "show selection") ]
    | None -> []
  else []

(* ---- app/agents_overview_preload.rs ---- *)

type preview_key = {
  pk_thread : string;
  pk_updated_at : int;
  pk_recency_at : int option;
}

(* Preload binds only for a selected thread; managed
   backends skip unless owned transcript mode needs a
   preview. *)
let preload_cloud_overview_thread_plan ~selected ~manages
    ~owned_mode ~needs_preview =
  if not selected then `Skip
  else if manages && not (owned_mode && needs_preview) then
    `Skip
  else `Bind

(* Binding needs an owner with a cloud handle and a
   current model catalog; stale catalog clears previews. *)
let bind_cloud_preview_plan ~has_owner ~is_cloud
    ~catalog_current =
  if (not has_owner) || not is_cloud then `Skip
  else if not catalog_current then `Clear_previews
  else `Bind_preview

(* Open preview requires cloud handle, current catalog,
   and the selected preview key matching the target. *)
let cloud_open_preview_plan ~is_cloud ~catalog_current
    ~key_matches =
  is_cloud && catalog_current && key_matches

(* ---- app/archived_thread.rs ---- *)

(* Archived/Unarchived set the flag and mark replay-only;
   ExternalWriter marks external writer; widget shows
   the reason either way. *)
let show_read_only_thread_plan = function
  | "Archived" -> [ "archived=true"; "mark_replay_only";
                    "widget_show_read_only" ]
  | "Unarchived" ->
      [ "archived=false"; "mark_replay_only";
        "widget_show_read_only" ]
  | _ -> [ "mark_external_writer"; "widget_show_read_only" ]

(* Notifications update only existing channels; unarchive
   applies only while archived; others return early. *)
let update_archived_thread_plan ~has_channel ~notification
    ~archived =
  if not has_channel then []
  else
    match notification with
    | "ThreadArchived" -> [ "archived=true"; "mark_replay_only" ]
    | "ThreadUnarchived" when archived -> [ "archived=false" ]
    | _ -> []

(* Non-root resume clears archived and selects the agent
   thread, reporting reopen failures; root resumes via
   its session target. *)
let resume_displayed_thread_plan ~is_root =
  if is_root then [ "resume_session_target" ]
  else
    [ "archived=false"; "select_agent_thread";
      "on_error:Failed to reopen agent: {error}" ]

(* Cached read-only reason: archived wins, then external
   writer attachment, else nothing shows. *)
let show_cached_read_only_thread_reason ~has_channel ~archived
    ~external_writer =
  if not has_channel then None
  else if archived then Some "Archived"
  else if external_writer then Some "ExternalWriter"
  else None

(* ---- app/cloud_switch_wait.rs ---- *)

type clipboard_handoff =
  | Continue_editing
  | Settle_before_next_view

type cloud_switch_progress =
  | Cloud_connecting of clipboard_handoff * string
  | Cloud_failed

(* Hint labels: pending cloud submission suppresses the
   connecting hint; forking and connecting have empty
   actions; failure keeps the draft. *)
let show_cloud_switch_hint ~progress ~submission_pending
    ~fork_in_progress =
  match progress with
  | Cloud_connecting _ when submission_pending -> None
  | Cloud_connecting _ when fork_in_progress ->
      Some ("Forking conversation\xe2\x80\xa6", "")
  | Cloud_connecting _ ->
      Some ("Connecting to Cloud\xe2\x80\xa6", "")
  | Cloud_failed ->
      Some ("Cloud conversation did not open", "draft kept")

(* Clearing cancels a pending key chord and removes the
   footer override unless submission is pending. *)
let clear_cloud_switch_hint_plan ~submission_pending =
  [ "cancel_pending_key_chord" ]
  @ if submission_pending then []
    else [ "footer_hint_override_none" ]

(* Switch events process editor/repaint only; terminal
   size inspection failure warns and continues. *)
let cloud_switch_event_plan ~size_ok =
  if size_ok then `Process_editor_repaint
  else
    `Warn_continue
      "failed to inspect terminal size during cloud switch"
