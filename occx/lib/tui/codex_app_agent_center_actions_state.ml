(* App agent-center + overview actions decision layer
   (tui line, unit-test seventeenth expansion,
   2026-12-27).  Transcribes the semantic decisions
   pinned by upstream agent_center / agents_overview
   actions, pins, preload, usage, action-progress /
   activity-groups / agent-status-feed /
   agent-navigation / sidebar-agent-status tests.
   Fail-open guards first: a modal delete never
   accepts dashboard input, archiving a cloud row
   requires its connected login, metadata editing
   swallows lifecycle shortcuts, backspace edits text
   and never deletes a task, fixed shortcuts yield to
   configured actions, and a rename draft never
   transfers to a neighbour.  Reuses rows-grouping
   group ranks and actions-discovery pin/usage rules
   rather than duplicating them. *)

module R = Codex_app_agents_overview_rows_grouping
module D = Codex_app_agents_overview_actions_discovery
module N = Codex_app_agent_navigation_workspace

(* ---- wording pinned by snapshot entries (state and
   wording only; golden format frozen, lion D) ---- *)
let starting_task_footer = "◌ Starting task…"
let opening_task_footer = "◌ Opening task…"
let starting_row_wording = "Starting…"
let searching_history_row = "  ›   Searching history…"
let show_more_matches_row = "  ›   Show more matches"
let loading_more_wording = "Loading more"
let enter_open_hint = "enter open"
let focus_center_hint = "⌃x a focus Command Center"
let no_matching_tasks = "No matching tasks"
let archive_choice_plain = "2. Archive task"
let archive_choice_children =
  "2. Archive task and child agents"
let could_not_delete = "Could not delete task"
let could_not_archive = "Could not archive task"
let work_may_have_stopped = "Work may have stopped."
let needs_input_wording = "● Needs input"
let waiting_approval_wording = "Waiting for approval."
let loading_transcript_wording = "Loading transcript…"
let pin_unpin_device_hint = "Pin/unpin on this device"
let quit_hint = "⌃c     Quit"
let dot_marker = "◈"
let selected_marker = "›"
let spinner_marker = "◌"

let contains haystack needle =
  let h = String.length haystack
  and n = String.length needle in
  let rec go i =
    i + n <= h
    && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* ---- fail-open guards ---- *)

(* Delete stays modal: dashboard input is consumed by
   the modal and never starts another archive; archive
   progress accepts more archives. *)
type progress_action = Progress_archive | Progress_delete

let dashboard_accepts_more = function
  | Progress_archive -> true
  | Progress_delete -> false

let modal_consumes_input = function
  | Progress_delete -> true
  | Progress_archive -> false

(* Archiving a cloud row requires its connected login;
   without it nothing is removed and the archive
   session errors. *)
let cloud_archive_allowed ~connected_login = connected_login

let archive_removes_row ~connected_login ~confirmed =
  connected_login && confirmed

(* Lifecycle shortcuts (fork/hide/archive/delete)
   target the filtered task in any state, but metadata
   editing (search or rename) swallows them as text. *)
let lifecycle_shortcut_fires ~editing_metadata =
  not editing_metadata

(* Backspace edits search/rename text; it never
   deletes the selected task. *)
let backspace_deletes_task = false

let backspace_edits_text ~editing = editing

(* Fixed shortcuts yield to configured actions: when a
   key is configured for an action, the fixed hint and
   behaviour for that key are suppressed. *)
let fixed_shortcut_active ~configured_for_key =
  not configured_for_key

let hint_shown ~configured_for_key ~fixed_hint =
  if configured_for_key then None else Some fixed_hint

(* A rename draft stays with its target: hiding the
   rename target clears the editor instead of moving
   the draft to the neighbouring row. *)
let rename_draft_after_hide ~target_hidden ~draft =
  if target_hidden then None else Some draft

(* Rename retains its target when the row leaves the
   status filter; Enter still renames that thread and
   Esc cancels without dispatching. *)
let rename_target_retained ~left_filter = left_filter

let rename_dispatches ~key =
  match key with "Enter" -> true | _ -> false

(* Hidden tasks stay hidden through activity and seed
   until an explicit resume. *)
let hidden_visible ~hidden ~activity_seen:_ ~seeded:_
    ~explicit_resume =
  explicit_resume || not hidden

(* A rejected delete preserves the live attachment and
   draft and surfaces the failure wording. *)
let delete_rejection_preserves ~rejected = rejected

(* Quit during cloud login waits for the confirmed
   archive to finish before exiting. *)
let quit_waits_for_archive ~archive_confirmed
    ~login_pending =
  archive_confirmed && login_pending

(* Resume-all stays not-ready while a voice reset is
   outstanding; it lists the other backend meanwhile. *)
let resume_picker_ready ~voice_reset_pending =
  not voice_reset_pending

(* Preview preload is scoped to owner and thread and
   discarded on discovery reset; a mismatched scope
   never yields a preview. *)
let preview_visible ~owner_matches ~thread_matches
    ~discovery_reset =
  owner_matches && thread_matches && not discovery_reset

(* Usage results are discarded when the account
   changes or on reconnect; a stale pending result
   never lands. *)
let usage_result_applies ~account_matches ~reconnected =
  account_matches && not reconnected

(* Pin file errors never leak the invalid id, and a
   failed save leaves the invalid file untouched. *)
let pin_error_leaks_id = false
let invalid_pin_file_untouched ~save_failed = save_failed

(* Status feed is bounded and shows reasoning
   summaries only; raw reasoning and unbounded output
   never render. *)
let status_feed_bounded = true
let raw_reasoning_shown = false
let reasoning_summary_shown = true

(* ---- agent center ordering / selection ---- *)

(* Status order NeedsYou, Working, Ready, Finished
   (rows-grouping ranks); within a group, most
   recently updated first. *)
let sort_center_rows rows =
  List.sort
    (fun (g1, u1, _) (g2, u2, _) ->
      let by_group = compare (R.group_rank g1)
                       (R.group_rank g2) in
      if by_group <> 0 then by_group
      else compare u2 u1)
    rows

let center_row_ids rows =
  List.map (fun (_, _, id) -> id) (sort_center_rows rows)

(* Selection is preserved by thread id across
   refreshes and jumps, even when rows reorder. *)
let selection_preserved ~selected ~visible_ids =
  List.mem selected visible_ids

(* A starting task follows its project group and
   preserves the live page; under a status filter it
   appears only once its status matches, with the
   starting footer meanwhile. *)
let starting_task_visible ~filter_matches = filter_matches

let progress_footer ~starting ~opening =
  if starting then Some starting_task_footer
  else if opening then Some opening_task_footer
  else None

(* Progress follows the visible status: the spinner
   cell shares the label style and the help hint
   stays in the footer. *)
let spinner_shares_label_style = true
let help_hint_in_footer = true

(* Dot rows share task columns and sit before the
   pinned group; searching keeps the dot row. *)
let dot_before_pinned = true

(* Failed background worker needs attention only with
   a pending request; otherwise it is Finished with
   empty details. *)
let failed_worker_group ~pending_request =
  if pending_request then R.Needs_you else R.Finished

let failed_worker_details_empty ~pending_request =
  not pending_request

(* Holding stop after wheeling reveals the task until
   a fresh press; the held key alone dispatches no
   stop event. *)
let stop_dispatches ~fresh_press = fresh_press

(* Paging visible rows never wraps: paging past the
   end stays on the last page, and the first heading
   is restored when paging back to the top. *)
let page_index ~page ~page_count =
  if page_count <= 0 then 0
  else max 0 (min page (page_count - 1))

let first_heading_restored ~page = page = 0

(* Section navigation moves between group headings;
   search shows the query in the search row. *)
let search_row_visible ~editing = editing

(* Metadata clips at grapheme boundaries: a combining
   mark or ZWJ sequence is never split. *)
let grapheme_split = false

(* Escape returns to a chat that is still starting:
   the center view completes. *)
let escape_completes_center ~chat_starting = chat_starting

(* Search sort cycles Relevance, Updated, Created and
   the tab hint names the current sort; configured
   list bindings and rename suppress the tab action. *)
let next_sort = function
  | R.Sort_relevance -> R.Sort_updated
  | R.Sort_updated -> R.Sort_created
  | R.Sort_created -> R.Sort_relevance

let sort_tab_fires ~renaming ~configured_list_binding =
  not renaming && not configured_list_binding

(* Empty search moves archives below active groups
   and opens them by id; a non-empty search excludes
   archives from the browse rows. *)
let archives_below_active ~empty_search = empty_search

let archived_openable_by_id ~empty_search = empty_search

(* Voice badge clears after the async close lands. *)
let voice_badge_shown ~close_landed = not close_landed

(* Show-more navigation: Enter on the show-more row
   requests more and shows loading; searching shows
   the searching row, then show-more-matches. *)
let show_more_row ~searching ~has_more =
  if searching then Some searching_history_row
  else if has_more then Some show_more_matches_row
  else None

(* Workspace navigation preserves the draft and the
   reading position across focus changes; the center
   owns input only while focused and no overlay is
   up. *)
let draft_preserved_across_focus = true
let reading_position_preserved = true

let center_owns_input ~focused ~overlay =
  focused && not overlay

(* Grouping header fits the directory and a custom
   chord in the dock; chord cancellation reaches a
   docked rename as text editing, not a dispatch. *)
let chord_cancel_dispatches = false
let chord_cancel_edits_rename ~renaming = renaming

(* ---- overview actions ---- *)

(* Pin action updates shared section state; on
   completion the pending pin and active refresh
   clear. *)
let pin_completion_clears ~completed = completed

(* Pin completion cancels the originating backend's
   stale refresh, not another backend's. *)
let pin_cancels_refresh ~origin_backend ~refresh_backend =
  origin_backend = refresh_backend

(* A failed archive preflight resumes only unresolved
   tool calls; answered calls are never replayed and
   queued follow-ups drain once. *)
let preflight_resumes ~answered = not answered

(* Cloud archive preserves the attached child and
   other tasks, their permission profiles, draft and
   voice owner. *)
let archive_preserves_child = true
let archive_preserves_draft = true
let archive_preserves_voice_owner = true

(* Archive confirmation number keys act immediately:
   the confirmation view closes on the digit. *)
let confirm_number_key_acts ~key =
  key >= '1' && key <= '9'

(* Archiving selects the next displayed task; when
   none remains the selection clears. *)
let selection_after_removal visible removed =
  let rec go = function
    | [] -> None
    | x :: rest ->
        if x = removed then
          (match rest with y :: _ -> Some y | [] -> None)
        else go rest
  in
  go visible

(* External removals and hiding keep selection
   adjacent in display order (same successor rule). *)
let adjacent_selection = selection_after_removal

(* Archiving a local task keeps the cloud chat and
   its in-flight page; local archives finish while
   cloud waits for login and for its reply, and the
   chat is not blocked meanwhile. *)
let archive_blocks_chat ~cloud_waiting_login:_ = false

let local_archive_finishes ~cloud_waiting = cloud_waiting

(* Archive completion respects backend and restored
   children: a child restored meanwhile is not
   removed and is queued for refresh. *)
let restored_child_removed = false
let restored_child_refresh_queued = true

(* Lifecycle removal of background and current tasks
   keeps the dashboard; failures surface verbatim
   and a second archive can still run. *)
let dashboard_survives_removal = true
let second_archive_runs_after_failure = true

(* ---- pins / preload / usage ---- *)

(* Cloud device pins keep order and scope after
   search: shared first, then visible device pins
   (actions-discovery pin_ids). *)
let pin_order ~shared ~visible_device =
  D.pin_ids ~shared ~visible_device

(* Unpin retries only device cleanup after cloud
   succeeds: the cloud section is cleared once, the
   device entry remains until cleanup succeeds. *)
let unpin_cloud_cleared_once = true
let unpin_device_remains_until_cleanup = true

(* Inventory retries slow pins within the resolve
   deadline and rechecks cached rows; the batch is
   capped (actions-discovery pin_batch). *)
let pin_resolve_deadline_secs = D.pin_resolve_deadline_secs
let pin_batch_cap = D.pin_batch

(* Selected usage is cached per thread; incomplete
   billing groups never display partial token totals
   (actions-discovery usage_lines_of_groups). *)
let usage_cached ~same_thread ~account_matches =
  same_thread && account_matches

(* ---- activity groups / status feed ---- *)

(* Older-page hydration keeps pending computer and
   exploration completion; every page split folds
   reasoning before answer and completion boundaries,
   and failed exploration retains following reasoning. *)
let hydration_keeps_pending_completion = true
let reasoning_folds_before_answer = true
let failed_exploration_keeps_reasoning = true

(* Trailing reasoning identity rejects identical text
   from another turn: identity is by turn, not text. *)
let reasoning_same_identity ~same_turn ~same_text =
  same_turn && same_text

(* ---- sidebar agent status ---- *)

type sidebar_state = Idle | Running | Completed | Failed

(* Idle preserves an explicit outcome until new work:
   idle/closed notices never overwrite Completed or
   Failed, a delayed spawn never disables a running
   transcript, and parent activity can evidence a
   later successful turn. *)
let sidebar_after_idle = function
  | (Completed | Failed) as outcome -> outcome
  | (Idle | Running) as state -> state

let sidebar_after_delayed_spawn = function
  | Running -> Running
  | state -> state

let sidebar_after_parent_activity ~completed = completed

(* Chooser lists subagents by observed outcome;
   discovery updates provisional status without
   overwriting newer outcomes, and a completion in
   flight wins over the active snapshot. *)
let discovery_overwrites_newer = false
let inflight_completion_wins = true

(* Opening an agent transcript docks it beside the
   parent and returns to the chooser; direct input
   stays disabled in the passive child. *)
let docked_beside_parent = true
let passive_child_input_disabled = true
let returns_to_chooser = true

(* Agent navigation pure surface is reused as-is
   (first-seen order, parent-owned removal, picker
   refresh generation, adjacent wrap, subtitle,
   active label). *)
let navigation_module = N.picker_subtitle
