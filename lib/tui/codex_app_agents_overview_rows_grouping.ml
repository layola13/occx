(* App agents overview rows / view state / grouping.
   Upstream (52baeae): app/agents_overview.rs (1953) +
   app/agents_overview_view.rs (1180) +
   app/agents_overview_grouping.rs (280) +
   app/agents_overview_selection.rs (74) +
   app/agents_overview_loading.rs (107) +
   app/agents_overview_errors.rs (54).
   Transcription only; no pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor/search,
   tui_dialog picker/list, permission.ml hybrid
   Once/Always/Reject shape (unchanged), tui_util
   width/grapheme.  ococ has no Command Center task
   overview, status grouping, dot rows or docked center;
   new-written codex surface.  0 lines moved.
   Approximations: ThreadId/BackendId/Uuid strings,
   Thread/status/flags as tags, Rect as int tuples,
   async attach/refresh as decision plans, Style tags,
   repository identity injected. *)

(* ---- wording / constants copied 1:1 ---- *)
let agents_overview_view_id = "agents-overview"
let cloud_archive_login_timeout_secs = 8
let untitled_task = "Untitled task"
let loading_dots_wording = "◌ Loading Dots…"
let couldnt_load_dots_wording = "Couldn’t load Dots"
let couldnt_refresh_dots_wording = "Couldn’t refresh Dots"
let loading_task_wording = "Loading task…"
let return_to_command_center = "Return to command center"
let unable_to_complete_action = "Unable to complete action"
let grouping_config_path = [ "tui"; "agents_overview_grouping" ]
let grouping_save_error_prefix =
  "Failed to save Command Center grouping: "
let rename_target_gone_prefix =
  "The rename target disappeared. Unsubmitted title: "
let wait_permissions_session_wording =
  "Wait for permissions to update before starting a session."
let permission_profile_different_wording =
  "Permission profile has different settings."
let max_workspace_group_workers = 4
let dot_slot_start_is_max_minus_one = true

(* ---- status group (view.rs AgentsOverviewGroup) ---- *)
type overview_group = Needs_you | Working | Ready | Finished

let group_rank = function
  | Needs_you -> 0 | Working -> 1 | Ready -> 2 | Finished -> 3

let group_label = function
  | Needs_you -> "Needs input" | Working -> "Working"
  | Ready -> "Ready" | Finished -> "Inactive"

(* Status colour tags: NeedsYou red, Working green,
   Ready cyan, Finished dim (render_details/status). *)
let group_style_tag = function
  | Needs_you -> "red" | Working -> "green"
  | Ready -> "cyan" | Finished -> "dim"

type thread_status =
  | Active of string list (* active_flags tags *)
  | Idle | System_error | Not_loaded

let is_subagent ~parent_thread_id ~source_is_subagent =
  parent_thread_id <> None || source_is_subagent

(* for_thread: Active+WaitingOnApproval/UserInput ->
   NeedsYou; other Active -> Working; Idle -> Ready;
   SystemError non-subagent -> NeedsYou; SystemError
   subagent / NotLoaded -> Finished. *)
let group_for_thread status ~subagent =
  match status with
  | Active flags
    when List.mem "WaitingOnApproval" flags
         || List.mem "WaitingOnUserInput" flags ->
      Needs_you
  | Active _ -> Working
  | Idle -> Ready
  | System_error when not subagent -> Needs_you
  | System_error | Not_loaded -> Finished

let has_task_status = function
  | Active _ | System_error -> true | Idle | Not_loaded -> false

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && is_ws s.[!i] do incr i done;
  while !j >= !i && is_ws s.[!j] do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* has_task_content: non-empty trimmed preview or name,
   any turns, forked_from, section, or task status. *)
let has_task_content ~preview ~name ~turn_count ~forked_from
    ~has_section status =
  trim preview <> ""
  || trim (match name with Some n -> n | None -> "") <> ""
  || turn_count > 0 || forked_from <> None || has_section
  || has_task_status status

(* task_title: first line of trimmed title, else
   "Untitled task" (empty/whitespace-only). *)
let task_title title =
  let t = trim title in
  if t = "" then untitled_task
  else
    match String.index_opt t '\n' with
    | Some i -> trim (String.sub t 0 i)
    | None -> t

let display_title ~name ~preview =
  task_title (match name with Some n -> n | None -> preview)

let model_name = function
  | Some m when m <> "" -> m | _ -> "Unknown"

(* ---- overview threads store (agents_overview.rs) ---- *)
type blank_release =
  | Blank_queued | Blank_unsubscribing
  | Blank_retry_after of string option | Blank_released

(* PendingArchive.protects: target or unchecked primary,
   unless restored.  ArchiveOutcome may detach a primary
   discovered by ancestry check. *)
let archive_protects ~targets ~unchecked_primary ~restored id =
  (List.mem id targets || unchecked_primary = Some id)
  && not (List.mem id restored)

let is_archiving archives id =
  List.exists
    (fun (targets, restored) ->
      List.mem id targets && not (List.mem id restored))
    archives

(* archive_blocks_work is backend-scoped; blocks_open is
   any-backend; blocks_archive also when owner key itself
   has a pending archive. *)
let archive_blocks_work ~owner_backend ~backend archives id =
  owner_backend = backend
  && List.exists
       (fun (targets, unchecked, restored) ->
         archive_protects ~targets ~unchecked_primary:unchecked
           ~restored id)
       archives

let blocks_open archives id =
  List.exists
    (fun (targets, unchecked, restored) ->
      archive_protects ~targets ~unchecked_primary:unchecked
        ~restored id)
    archives

let blocks_archive ~has_owner_archive archives id =
  has_owner_archive || is_archiving archives id

(* should_retain: non-root always; root needs content,
   established, already listed, or blank session. *)
let should_retain ~is_root ~content ~established ~listed
    ~blank_session =
  (not is_root) || content || established || listed
  || blank_session

(* update_draft: draft only while not established;
   returns whether the set changed (insert/remove). *)
let update_draft ~drafts ~established id ~has_draft =
  if has_draft && not (List.mem id established) then
    if List.mem id drafts then (drafts, false)
    else (id :: drafts, true)
  else if List.mem id drafts then
    (List.filter (fun x -> x <> id) drafts, true)
  else (drafts, false)

(* listed: threads row wins, else search_matches row. *)
let listed ~thread_row ~search_row =
  match thread_row with Some _ -> thread_row | None -> search_row

(* retain_search_match: move search row into threads only
   if threads slot absent/empty (or_default+get_or_insert). *)
let retain_search_match_plan ~has_search_row ~threads_slot_filled =
  has_search_row && not threads_slot_filled

let is_unused_startup unused id =
  match unused with Some (_, startup) -> startup = id | None -> false

(* clear_unused_startup: false if not startup; else clear
   and report whether removed_threads had hidden it. *)
let clear_unused_startup_plan ~unused ~removed id =
  if not (is_unused_startup unused id) then (false, false)
  else (true, List.mem id removed)

(* retain_listed_startup: exact backend+id and not
   archiving clears startup cleanup. *)
let retain_listed_startup_plan ~unused ~backend ~archiving id =
  unused = Some (backend, id) && not archiving

(* wait_for_blank_release: Ok removes blank session ->
   Released; Err warns "failed to unsubscribe blank
   thread" -> RetryAfter(current).  RPC kept across
   select! calls; cancelling prevents late completion
   discarding a newly active editor. *)
let blank_release_finish ~ok ~current =
  if ok then Blank_released else Blank_retry_after current

(* ---- overview state / open ---- *)
(* cloud_refresh_pending: active recent refresh for owner,
   or discovery has cloud refresh pending. *)
let cloud_refresh_pending ~active_recent ~active_owner ~owner
    ~discovery_pending =
  (active_recent && active_owner = Some owner) || discovery_pending

(* has_more: any discovery with a live request handle and
   more pages. *)
let overview_has_more discoveries =
  List.exists (fun (has_handle, more) -> has_handle && more)
    discoveries

(* Drop aborts refresh_task. *)
let overview_drop_plan ~has_refresh_task = has_refresh_task

(* overview_selected_index: workspace index when dock open,
   else bottom-pane present view index. *)
let overview_selected_index ~workspace_open ~workspace_index
    ~pane_index =
  if workspace_open then workspace_index else pane_index

let overview_selected_thread_id visible index =
  match index with
  | Some i when i >= 0 && i < List.length visible ->
      Some (List.nth visible i)
  | _ -> None

(* archive_blocks_chat: displayed or root thread blocked. *)
let archive_blocks_chat ~displayed ~root ~blocked =
  (match displayed with Some id -> blocked id | None -> false)
  || (match root with Some id -> blocked id | None -> false)

let agents_overview_has_focus ~workspace_center_owns_input
    ~active_view_is_overview =
  workspace_center_owns_input || active_view_is_overview

(* open_from_key: Left/Esc keep legacy behaviour (no
   activation guard); any other key (incl. vim motion
   that is also a task action) installs the guard. *)
let open_from_key_guard_plan key =
  key <> "Left" && key <> "Esc"

type open_plan = Open_docked | Open_bottom_pane

(* open_agents_overview order: discover dots, refresh
   workspace groups, snapshot threads, selection =
   selection_after_removal else workspace index thread,
   build view, publish visible ids, dock focus+redraw or
   bottom pane; offline -> presentation Overview,
   finish_loading, connection notice; then connected
   backends refresh/discovery (injected). *)
let open_plan ~workspace_enabled = 
  if workspace_enabled then Open_docked else Open_bottom_pane

let open_selection_plan ~after_removal ~workspace_thread =
  match after_removal with
  | Some _ -> after_removal | None -> workspace_thread

let offline_open_plan ~offline =
  if offline then
    [ "presentation=Overview"; "finish_loading";
      "connection_notice=offline_overview_notice" ]
  else []

(* ---- view state ---- *)
type history_sort = Sort_relevance | Sort_created | Sort_updated

let history_sort_label = function
  | Sort_relevance -> "Relevance" | Sort_created -> "Created"
  | Sort_updated -> "Updated"

(* effective_search_sort: empty search + Relevance falls
   back to Updated. *)
let effective_search_sort ~search sort =
  if search = "" && sort = Sort_relevance then Sort_updated
  else sort

(* restart_history_search: only while searching and no
   connection notice; fresh id/scan_id, target carried
   (default 10). *)
let restart_history_search_plan ~searching ~connection_notice
    ~previous_target =
  if searching && not connection_notice then
    Some (match previous_target with Some t -> t | None -> 10)
  else None

let finish_loading_plan = [ "loading=false";
  "initial_discovery_started_at=None" ]

let finish_search_plan =
  [ "history=None"; "selected_search_thread=None";
    "search.clear"; "searching=false" ]

(* includes_status: filter None includes all groups. *)
let includes_status ~filter group =
  match filter with None -> true | Some f -> f = group

(* includes_row: non-search row, current search id, or
   rename target. *)
let includes_row ~row_search_id ~history_id ~rename_target
    ~thread_id =
  row_search_id = None || row_search_id = history_id
  || rename_target = Some thread_id

(* more_available: history cursor if searching-history,
   else has_more and not searching. *)
let more_available ~has_history ~cursor_has_more ~has_more
    ~searching =
  if has_history then cursor_has_more
  else has_more && not searching

(* task_actions_blocked: creating worktree, removal in
   flight, or foreground-needed with connection notice. *)
let task_actions_blocked ~creating_worktree ~removal
    ~needs_foreground ~connection_notice =
  creating_worktree || removal
  || (needs_foreground && connection_notice)

let editing_metadata ~searching ~rename_target =
  searching || rename_target <> None

(* set_rename_input: single-line, keymap+vim carried,
   text clearing elements, cursor at end, vim insert. *)
let rename_input_plan =
  [ "single_line"; "keymap_bindings"; "vim_enabled";
    "set_text_clearing_elements"; "cursor=end";
    "enter_vim_insert_mode" ]

(* RowTarget identity across refreshes; Dot slots start at
   usize::MAX-1 so dot rows sort after threads. *)
type row_target = Row_thread of string | Row_dot of int
  | Row_show_more

(* selected row helpers: active row excludes archived;
   pin target only from selected row. *)
let selected_active_row_plan ~has_row ~archived =
  has_row && not archived

(* move_selection wraps within visible indices incl.
   ShowMore/dot rows (injected list); empty is no-op. *)
let move_selection ~count ~selected ~forward =
  if count <= 0 then selected
  else if forward then (selected + 1) mod count
  else (selected + count - 1) mod count

(* edit_input returns whether text changed; search edits
   restart history search, rename edits stay local. *)
let edit_input_plan ~changed ~searching =
  if not changed then []
  else if searching then [ "restart_history_search" ]
  else [ "redraw" ]

(* details pane labels copied 1:1 (render_details). *)
let detail_labels =
  [ "Task details"; "Model: "; "Reasoning: "; "Unknown";
    "Project"; "Branch"; "Prompt"; "Last message" ]

(* view trait surface: view_id, keymap contexts,
   completion, prefer_esc, ctrl-c cancellation, paste,
   key handling, browse_while_blocked. *)
let view_id = Some agents_overview_view_id
let prefer_esc_to_handle_key_event = true

(* browse_while_blocked: list navigation allowed while
   removal/lifecycle blocks actions; activation not. *)
let browse_while_blocked_plan ~list_action ~blocked =
  blocked && list_action <> None

(* ---- grouping ---- *)
type grouping = Group_project | Group_directory
  | Group_status | Group_model

let grouping_default = Group_project

(* From config: Project/Status/Model only; Directory is
   view-local and never persisted (older clients would
   reject it). *)
let grouping_persisted = function
  | Group_project -> Some "project" | Group_directory -> None
  | Group_status -> Some "status" | Group_model -> Some "model"

let grouping_of_config = function
  | "status" -> Group_status | "model" -> Group_model
  | _ -> Group_project

(* project group: worktrees+repository identity ->
   key (common_dir, relative_cwd), heading
   primary_root/relative_cwd; else key (cwd, ""), heading
   cwd.  Directory key: canonicalize when worktrees on. *)
let project_group_plan ~worktrees_enabled ~has_identity
    ~cwd ~common_dir ~relative_cwd ~primary_root =
  if worktrees_enabled && has_identity then
    ((common_dir, relative_cwd), primary_root ^ "/" ^ relative_cwd)
  else ((cwd, ""), cwd)

let directory_group_key_plan ~worktrees_enabled ~canonical ~cwd =
  if worktrees_enabled then
    match canonical with Some c -> c | None -> cwd
  else cwd

(* WorkspaceGroups.for_rows: cloud rows and worktrees-off
   resolve synchronously; other cwds queue once per
   opening, snapshot uses unresolved (false) group;
   at most MAX_WORKERS=4 detached workers (off Tokio
   blocking pool), changed group repaints once via
   AgentsOverviewGroupsUpdated. *)
let workspace_group_queue_plan ~worktrees_enabled ~is_cloud
    ~already_known =
  worktrees_enabled && not is_cloud && not already_known

let workspace_workers_to_spawn ~queue_len ~workers =
  min queue_len (max 0 (max_workspace_group_workers - workers))

let workspace_group_repaint_plan ~changed ~repaint_pending =
  changed && not repaint_pending

(* refresh_workspace_groups on reopen: retain only
   unresolved (None) entries; resolved retry. *)
let refresh_workspace_groups_plan entries =
  List.filter (fun (_, resolved) -> not resolved) entries

(* visible_indices: rename target always visible; else
   includes_row + query match + status filter.  Pinned
   partition first sorted by pin rank.  Sort key by
   grouping; Status stable-sorts pinned+visible by
   (archived, archived&&unpinned, group); searching
   finally stable-sorts by archived. *)
type visible_row = {
  v_index : int; v_thread_id : string; v_archived : bool;
  v_group : overview_group; v_pinned_rank : int option;
  v_project_key : string; v_directory_key : string;
  v_model : string; v_order_key : int;
}

let visible_indices ~grouping ~searching rows =
  let pinned, visible =
    List.partition (fun r -> r.v_pinned_rank <> None) rows in
  let pinned =
    List.sort
      (fun a b -> compare a.v_pinned_rank b.v_pinned_rank)
      pinned in
  let by_order a b = compare a.v_order_key b.v_order_key in
  let visible =
    match grouping with
    | Group_project ->
        List.sort
          (fun a b ->
            match compare a.v_project_key b.v_project_key with
            | 0 -> by_order a b | c -> c) visible
    | Group_directory ->
        List.sort
          (fun a b ->
            match compare a.v_directory_key b.v_directory_key with
            | 0 -> by_order a b | c -> c) visible
    | Group_model ->
        List.sort
          (fun a b ->
            match compare a.v_model b.v_model with
            | 0 -> by_order a b | c -> c) visible
    | Group_status ->
        if searching then List.sort by_order visible else visible
  in
  let combined = pinned @ visible in
  let combined =
    match grouping with
    | Group_status ->
        List.stable_sort
          (fun a b ->
            compare
              (a.v_archived,
               a.v_archived && a.v_pinned_rank = None,
               group_rank a.v_group)
              (b.v_archived,
               b.v_archived && b.v_pinned_rank = None,
               group_rank b.v_group))
          combined
    | _ -> combined
  in
  let combined =
    if searching && grouping <> Group_status then
      List.stable_sort
        (fun a b -> compare a.v_archived b.v_archived) combined
    else combined
  in
  List.map (fun r -> r.v_index) combined

(* same_group: archived mismatch or archived pin mismatch
   splits; Status by group; pinned pair together under
   other groupings; else project/directory/model key. *)
let same_group ~grouping a b =
  if a.v_archived <> b.v_archived
     || (a.v_archived
         && (a.v_pinned_rank = None) <> (b.v_pinned_rank = None))
  then false
  else
    match grouping with
    | Group_status -> a.v_group = b.v_group
    | _ when a.v_pinned_rank <> None || b.v_pinned_rank <> None ->
        a.v_pinned_rank <> None && b.v_pinned_rank <> None
    | Group_project -> a.v_project_key = b.v_project_key
    | Group_directory -> a.v_directory_key = b.v_directory_key
    | Group_model -> a.v_model = b.v_model

(* persist grouping: local settings first, SetPath edit
   tui.agents_overview_grouping; error surfaces as
   overview error wording above.  Directory never calls
   this (persisted=None). *)
let persist_grouping_plan grouping =
  match grouping_persisted grouping with
  | None -> []
  | Some value ->
      [ "local_settings.tui.agents_overview_grouping=" ^ value;
        "config_edit_set_path:tui.agents_overview_grouping" ]

(* ---- selection / loading / errors ---- *)
(* docked_selection/finish: selection identity carried by
   thread id across dock open/close; removal successor
   precomputed before rows invalidate. *)
let selection_after_removal visible removed_id =
  let rec go = function
    | [] -> None
    | x :: rest ->
        if x = removed_id then
          (match rest with y :: _ -> Some y | [] -> None)
        else go rest
  in
  go visible

(* loading: docked opening paints Loading task…,
   wait_for_opening_task polls attach, finish clears;
   progress update failure warns verbatim. *)
let loading_progress_warn =
  "failed to update task opening progress"

(* errors: header height = lines, desired_height wraps;
   add/show routes to overview error surface with
   "{title}: {message}" and Return to command center. *)
let overview_error_line ~title ~message = title ^ ": " ^ message

(* attach/select wording copied 1:1. *)
let session_unavailable_wording id =
  "Agent session " ^ id
  ^ " is unavailable. Refresh Command Center and try again."
let load_task_settings_prefix = "Failed to load task settings: "
let load_history_wording =
  "Failed to load read-only conversation history"
let couldnt_load_conversation_wording =
  "Couldn't load this conversation. Please try again."
let attach_failed_prefix = "Failed to attach to task: "
let unsubscribe_previous_warn =
  "failed to unsubscribe previous agent thread"
let load_project_settings_prefix =
  "Failed to load project settings: "
let load_new_session_settings_prefix =
  "Failed to load new session settings: "
let stop_background_task_prefix =
  "Failed to stop background task: "
let refresh_overview_warn = "failed to refresh agents overview"

(* attach order (attach_agents_overview_thread):
   redraw during attach, session config for cwd, replay
   buffered requests, restore draft, unsubscribe previous
   (warn only), stop replaced thread on failure. *)
let attach_order =
  [ "redraw_during_task_attach"; "agents_overview_session_config";
    "replay_agents_overview_requests"; "restore_session_draft";
    "unsubscribe_previous_warn_only" ]

let app_agents_overview_rows_grouping_pins_hold =
  group_label Needs_you = "Needs input"
  && group_for_thread (Active [ "WaitingOnApproval" ])
       ~subagent:false = Needs_you
  && group_for_thread System_error ~subagent:true = Finished
  && group_for_thread Idle ~subagent:false = Ready
  && task_title "  \n x" = untitled_task
  && task_title "Hello\nworld" = "Hello"
  && model_name (Some "") = "Unknown"
  && grouping_persisted Group_directory = None
  && workspace_workers_to_spawn ~queue_len:9 ~workers:3 = 1
  && move_selection ~count:3 ~selected:2 ~forward:true = 0
  && selection_after_removal [ "a"; "b"; "c" ] "b" = Some "c"
  && effective_search_sort ~search:"" Sort_relevance
     = Sort_updated
  && archive_protects ~targets:[ "a" ] ~unchecked_primary:None
       ~restored:[ "a" ] "a" = false
