(* Agent center dot rows and task filters, agents-overview
   pin/lifecycle actions, error and loading surfaces,
   thread ownership, connector mentions and file-change
   approvals.  Upstream: app/agent_center/dot_rows.rs (3
   residual declarations), app/agent_center/mod.rs (3),
   app/agents_overview_actions.rs (3),
   app/agents_overview_errors.rs (3),
   app/agents_overview_loading.rs (3),
   app/app_server_thread_ownership.rs (3),
   app/connector_mentions.rs (3) and
   app/file_change_approvals.rs (3) non-test bodies at
   52baeae.  Host app/server effects are explicit plans;
   wording and guard order follow upstream.  ococ overlap:
   tui_dialog/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed: set_dot_rows,
   dot_indices, activate_dot, TASK_FILTERS,
   selectable_indices, reconcile_command_center_selection,
   LifecycleHeader, toggle_agents_overview_pin,
   run_agents_overview_action_with_login,
   AgentsOverviewErrorHeader, add_agents_overview_error,
   show_agents_overview_error, paint_docked_task_opening,
   docked_task_opening, finish_docked_task_opening,
   read_mcp_subagent_parent_thread_id, subagent_parent,
   owns_untracked_notification, APP_READ_BATCH_SIZE,
   fetch_installed_connector_mentions (method and free
   function), thread_file_change_changes,
   handle_thread_event_now_recovering_file_changes,
   handle_file_change_request *)

(* ---- app/agent_center/dot_rows.rs ---- *)

(* Dot slots count down from usize::MAX - 1; a row keeps
   its first slot, new rows take the next free slot. *)
let dot_slot_start = max_int - 1

type dot_row = { dr_id : string; dr_name : string;
                 dr_shared : bool }

let set_dot_rows_plan ~slots rows ~previous =
  let slots = ref slots in
  let indexed =
    List.map
      (fun row ->
        let index =
          match List.assoc_opt row.dr_id !slots with
          | Some index -> index
          | None ->
              let index = dot_slot_start - List.length !slots in
              slots := !slots @ [ (row.dr_id, index) ];
              index
        in
        (index, row))
      rows
  in
  let selected =
    match previous with
    | Some index
      when List.exists (fun (i, _) -> i = index) indexed ->
        Some index
    | _ -> None
  in
  (!slots, indexed, selected, `Reconcile_selection)

(* Personal rows precede shared rows; the query is already
   lowercased by the caller, names are lowercased here. *)
let dot_indices rows query =
  let matches =
    List.filter
      (fun (_, row) ->
        let name = String.lowercase_ascii row.dr_name in
        let rec contains i =
          i + String.length query <= String.length name
          && (String.sub name i (String.length query) = query
              || contains (i + 1))
        in
        query = "" || contains 0)
      rows
  in
  let personal, shared =
    List.partition (fun (_, row) -> not row.dr_shared) matches
  in
  List.map fst (personal @ shared)

(* Docked activation keeps the command center; plain
   activation accepts the view.  Either way search and
   history clear and the dot opens. *)
let activate_dot_plan ~selected_row ~dock_id =
  match selected_row with
  | None -> `Unhandled
  | Some id ->
      let origin =
        match dock_id with
        | Some dock -> `Command_center dock
        | None -> `Conversation_accepted
      in
      `Open_dot (id, origin, `Clear_search_history)

(* ---- app/agent_center/mod.rs ---- *)

let task_filters =
  [ ("All", None); ("Needs you", Some "NeedsYou");
    ("Working", Some "Working"); ("Ready", Some "Ready");
    ("Inactive", Some "Finished") ]

(* Dot rows splice in front only under the All filter
   (status_filter 0); the show-more sentinel is MAX. *)
let selectable_indices ~visible ~status_filter ~dots
    ~more_available =
  let indices =
    if status_filter = 0 then dots @ visible else visible
  in
  if more_available then indices @ [ max_int ] else indices

let reconcile_command_center_selection ~selected ~visible =
  if List.mem selected visible then (selected, `Keep)
  else
    ( (match visible with [] -> max_int | first :: _ -> first),
      `Clear_show_more_selected )

(* ---- app/agents_overview_actions.rs ---- *)

type lifecycle_header = string list

let pin_reconnect_message =
  "Reconnect to this task before changing its pin."

(* Guards in order: a pin change already pending is a
   no-op; no owner/handle repaints and errors; a changed
   scope, sign-in requirement, archived or removed row
   repaints only.  Pinning a Cloud task retains its search
   match; the device file is used unless the target is
   Shared, and the section move is skipped for Device. *)
let toggle_agents_overview_pin_plan ~pending ~owner
    ~scope_matches ~sign_in_required ~archived ~removed
    ~pinned ~is_cloud ~target =
  if pending then `Noop
  else if not owner then `Error pin_reconnect_message
  else if (not scope_matches) || sign_in_required || archived
          || removed
  then `Repaint_only
  else
    `Spawn_pin
      ( (if pinned && is_cloud then `Retain_search_match
         else `No_retain),
        (if target = "Shared" then `No_device_file
         else `Device_file),
        (if target = "Device" then `No_section_move
         else `Thread_section_move) )

(* Cloud archive removes only the selected thread; every
   other lifecycle action (and local archive) removes the
   subtree.  Sandbox and archive blocks return first. *)
let run_agents_overview_action_plan ~sandbox_blocks
    ~blocks_archive ~action ~cloud_mode =
  if sandbox_blocks || blocks_archive then `Return_ok
  else
    let archive = action = "Archive" in
    let removes_subtree = (not archive) || not cloud_mode in
    `Run
      (archive, removes_subtree, archive && removes_subtree)

(* ---- app/agents_overview_errors.rs ---- *)

type agents_overview_error_header = string list

let add_agents_overview_error_plan message =
  `Show (None, message)

(* With an overview selection the error also opens a
   dismissing picker; the chat error is always added,
   titled "title: message" when a title is present. *)
let show_agents_overview_error_plan ~overview_selected ~title
    ~message =
  let picker =
    if overview_selected then
      Some
        ( (match title with
           | Some title -> title
           | None -> "Unable to complete action"),
          message, "Return to command center", true )
    else None
  in
  let chat =
    match title with
    | Some title -> title ^ ": " ^ message
    | None -> message
  in
  (picker, chat)

(* ---- app/agents_overview_loading.rs ---- *)

(* Opening feedback paints synchronously only for an open
   workspace on the owned screen; a refresh error finishes
   the opening and propagates. *)
let paint_docked_task_opening_plan ~workspace_open
    ~owned_screen ~refresh_ok =
  if not (workspace_open && owned_screen) then `Ok_noop
  else if refresh_ok then `Ok_painted
  else `Finish_and_error

let docked_task_opening ~owned_screen ~opening_task =
  owned_screen && opening_task <> None

(* Input resumes unconditionally; only the matching
   opening clears and schedules a frame. *)
let finish_docked_task_opening_plan ~opening ~thread_id =
  match opening with
  | Some id when id = thread_id -> (true, `Resume_and_frame)
  | _ -> (false, `Resume_only)

(* ---- app/app_server_thread_ownership.rs ---- *)

let mcp_parent_read_timeout_secs = 1
let mcp_parent_retry_initial_ms = 50
let mcp_parent_retry_max_ms = 1_000

(* "thread not found:" / "thread not loaded:" retry with
   doubling delay capped at 1s inside the 1s timeout; any
   other error gives up at once. *)
let read_mcp_subagent_parent_retry ~message ~delay_ms =
  let starts prefix =
    String.length message >= String.length prefix
    && String.sub message 0 (String.length prefix) = prefix
  in
  if starts "thread not found:" || starts "thread not loaded:"
  then `Retry (min (delay_ms * 2) mcp_parent_retry_max_ms)
  else `Give_up

let subagent_parent = function
  | `Thread_spawn parent -> Some parent
  | `Other -> None

(* Only ThreadStarted carries the parent inline; MCP status
   updates read it back; ownership is routing ownership of
   the parent. *)
let owns_untracked_notification_plan ~notification
    ~inline_parent ~read_parent ~owns_parent =
  let parent =
    match notification with
    | "ThreadStarted" -> inline_parent
    | "McpServerStatusUpdated" -> read_parent
    | _ -> None
  in
  match parent with Some _ -> owns_parent | None -> false

(* ---- app/connector_mentions.rs ---- *)

let app_read_batch_size = 100

(* The method spawns the free fetch and reports
   InstalledConnectorMentionsLoaded with the displayed
   thread, cwd and generation, errors stringified. *)
let fetch_installed_connector_mentions_method_plan
    ~thread_id ~cwd ~generation ~force_refresh =
  `Spawn
    ("InstalledConnectorMentionsLoaded", thread_id, cwd,
     generation, force_refresh)

(* app/installed falls back to the connectors list (kept
   accessible-only) on -32601, or -32600 naming
   app/installed with unknown variant/method.  Callable
   apps read metadata in batches of 100, include_tools
   false; a failed batch warns and keeps runtime metadata.
   Connectors sort by (name, id). *)
let fetch_installed_connector_mentions_fallback ~code
    ~message =
  let contains needle =
    let rec go i =
      i + String.length needle <= String.length message
      && (String.sub message i (String.length needle) = needle
          || go (i + 1))
    in
    go 0
  in
  code = -32601
  || (code = -32600 && contains "app/installed"
      && (contains "unknown variant"
          || contains "unknown method"))

let connector_mentions_error_context =
  "app/installed failed while loading app mentions"

let sort_connectors connectors =
  List.sort
    (fun (name_a, id_a) (name_b, id_b) ->
      compare (name_a, id_a) (name_b, id_b))
    connectors

(* ---- app/file_change_approvals.rs ---- *)

let thread_file_change_changes_plan ~has_channel = has_channel

(* Recovered changes route to the file-change handler only
   while the request is still pending; everything else
   takes the ordinary thread-event path. *)
let handle_thread_event_recovering_plan ~is_file_change_request
    ~has_active_thread ~recovered ~still_pending =
  if is_file_change_request && has_active_thread && recovered
     && still_pending
  then `Handle_file_change_request
  else `Handle_thread_event_now

(* Non-approval requests return silently; approval shows
   the patch prompt and, behind the startup protected
   boundary with no modal, marks a protected request. *)
let handle_file_change_request_plan ~is_approval
    ~startup_protected ~has_active_modal =
  if not is_approval then `Return
  else
    `Show_patch_approval
      (startup_protected && not has_active_modal)
