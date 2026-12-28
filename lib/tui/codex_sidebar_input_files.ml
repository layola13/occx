(* Sidebar input/files/loading orchestration, round 21:
   app/sidebar_input.rs (242) + sidebar_input_chooser.rs
   (424) + sidebar_files.rs (518) + sidebar_loading.rs
   (434) semantics.  Transcription only (hard rule).
   ococ reuse (header-named, no dune dep): mini/mini_live
   loop+footer, tui_notty paint/events/mouse,
   tui_input editor/selection, tui_dialog picker,
   permission.ml hybrid confirmation shape, tui_util
   width/grapheme.  ococ has no sidebar pointer routing/
   chooser execution/file inventory/saved-chat flights;
   new-written codex surface reusing sidebar_chooser_tabstrip chooser
   geometry.  Estimate: 0 lines moved.  Approximations:
   ThreadId/Uuid/BackendId/PathUri strings, key/mouse
   events as tags, async page/flight calls as plans,
   markdown file-link extraction injected. *)
module B = Codex_sidebar_chooser_tabstrip
module S = Codex_sidebar_orchestration
module D = Codex_sidebar_document

let opt_filter f = function Some x when f x -> Some x | _ -> None
let filteri f l =
  let rec go i = function
    | [] -> [] | x :: r -> if f i x then x :: go (i+1) r else go (i+1) r
  in go 0 l


let link_scan_width = 100
let files_page_limit = 100
let max_valid_path_len = 4096
let max_active_flights = 2
let wheel_delta = 3

(* ---- sidebar_input.rs pointer routing ---- *)

type sidebar_target =
  | Target_tab of B.sidebar_tab B.tab_target
  | Target_row of int
  | Target_footer of B.chooser_action
  | Target_file of D.file_action
  | Target_restore

type sidebar_press = {
  press_parent : string option;
  press_revision : int;
  press_target : sidebar_target;
  press_area : B.rect;
  press_button : [ `Left | `Middle ];
}

type pointer_result =
  | Pointer_consumed
  | Pointer_unhandled
  | Pointer_continue
  | Pointer_chooser of B.chooser_action
  | Pointer_action of sidebar_action

and sidebar_action =
  | Action_file of D.file_action
  | Action_step_tab of int
  | Action_activate_tab of B.sidebar_tab
  | Action_close_tab of B.sidebar_tab
  | Action_open_chooser
  | Action_hide
  | Action_restore

let handle_input_gate ~conversation_focus ~chooser_available =
  conversation_focus && chooser_available

let input_dispatch ~visible ~chooser_focus =
  match visible with
  | Some (S.Document _) -> `Document
  | Some S.Subagents -> `Docked_agent
  | _ when chooser_focus <> None -> `Chooser
  | _ -> `Unhandled

let strip_wheel_decision ~over_strip ~scroll_up
    ~input_matches ~has_tab_target =
  if not over_strip then `Not_strip_wheel
  else if input_matches && has_tab_target then
    `Step (if scroll_up then -1 else 1)
  else `Consumed

let pointer_press_decision ~over_strip ~over_chooser
    ~over_restore ~has_pressed ~is_file ~file_modifiers
    ~input_matches ~pane_resize =
  if is_file && file_modifiers then `Consumed
  else if over_strip || over_chooser || over_restore
          || has_pressed || is_file
  then
    if input_matches && not pane_resize then `Candidate
    else `No_candidate
  else `Outside

let pointer_down_focus_chooser ~button_left ~modifiers_empty
    ~chooser_focus_main ~over_chooser ~can_press ~hit_none =
  button_left && modifiers_empty && chooser_focus_main
  && over_chooser && can_press && hit_none

let pointer_release_action ~button target =
  match button, target with
  | `Left, Target_tab (B.Close id)
  | `Middle, Target_tab (B.Tab id)
  | `Middle, Target_tab (B.Close id) ->
      Some (Action_close_tab id)
  | `Left, Target_tab B.Add -> Some Action_open_chooser
  | `Left, Target_tab (B.Tab id)
  | `Left, Target_tab (B.Overflow { tab = id; _ }) ->
      Some (Action_activate_tab id)
  | `Left, Target_tab B.Hide -> Some Action_hide
  | `Left, Target_file action -> Some (Action_file action)
  | `Left, Target_restore -> Some Action_restore
  | _ -> None

let pointer_release_chooser ~button target =
  match button, target with
  | `Left, Target_row index -> Some (B.Open index)
  | `Left, Target_footer action -> Some action
  | _ -> None

let pointer_outside_down ~down ~button_left ~chooser_focus =
  down && button_left && chooser_focus <> None

(* ---- sidebar_input_chooser.rs ---- *)

type chooser_context = {
  new_chat : B.new_chat_state;
  area : B.rect option;
  selection_visible : bool;
}

type open_target =
  | Open_agent of string
  | Open_retry
  | Open_document of string
  | Open_chat of string
  | Open_new_chat

let selection_visible_decision ~area ~wheel_scrolled
    ~choice_visible =
  match area with
  | None -> true
  | Some _ -> (not wheel_scrolled) || choice_visible

let chooser_wheel_decision ~showing_file_path ~has_file
    ~creation_none ~row_above_footer ~scroll_up =
  let delta = if scroll_up then -wheel_delta else wheel_delta in
  if showing_file_path then
    if has_file then `Scroll_file_path delta else `Consumed
  else if creation_none && row_above_footer then
    `Wheel_scroll delta
  else `Consumed

let file_path_key_decision ~list_action_none ~plain_p
    ~showing_file_path ~selection_visible ~has_file =
  list_action_none && plain_p
  && (showing_file_path || (selection_visible && has_file))

type list_action_tag =
  | Accept | Cancel | Move_left | Move_right | Navigate

let chooser_key_decision ~action ~kind_press
    ~selected_chat =
  match action, kind_press with
  | Accept, true -> `Open
  | Cancel, true -> `Back
  | (Move_left | Move_right), true when selected_chat ->
      `Back
  | _ -> `Navigate

let waiting_gate ~new_chat ~action ~creation_none
    ~files_empty ~agents_empty =
  new_chat = B.Waiting_for_main_message
  && action <> Cancel && creation_none && files_empty
  && agents_empty

let execute_file_path_decision ~action ~showing_file_path
    ~selection_visible ~has_file =
  if action = B.File_path || showing_file_path then
    Some (action = B.File_path && selection_visible && has_file)
  else None

let execute_waiting_open_block ~action_is_open ~new_chat
    ~creation_none ~file_at_none ~agent_at_none =
  action_is_open
  && new_chat = B.Waiting_for_main_message
  && creation_none && file_at_none && agent_at_none

let execute_invisible_open_block ~action_is_open
    ~creation_none ~wheel_scrolled ~area ~choice_visible
    ~preview_unavailable =
  action_is_open && creation_none
  && ((wheel_scrolled && area <> None && not choice_visible)
      || preview_unavailable)

(* Fast keyboard navigation safe until async update
   changes target: revision AND choice both differ. *)
let execute_stale_key_block ~has_activation ~open_
    ~panel_area ~creation_none ~painted_revision
    ~current_revision ~painted_choice ~current_choice =
  has_activation && open_ && panel_area && creation_none
  && painted_revision <> current_revision
  && painted_choice <> current_choice

let resolve_open_target tabs index =
  match B.agent_at tabs index with
  | Some agent -> Open_agent agent.B.agent_id
  | None ->
      if B.retry_row tabs index then Open_retry
      else
        (match B.file_at tabs index with
         | Some (B.Link path) -> Open_document path
         | _ ->
             (match B.choice_at_index tabs index with
              | Some id -> Open_chat id
              | None -> Open_new_chat))

type creation_execute =
  | Creation_waiting_open
  | Creation_waiting_hide
  | Creation_failed_cleanup of string option
  | Creation_none

let creation_execute_decision (creation : S.side_creation option) ~open_ =
  match creation with
  | None -> Creation_none
  | Some c ->
      (match c.S.creation, open_ with
       | S.Creation_waiting _, true -> Creation_waiting_open
       | S.Creation_waiting _, false -> Creation_waiting_hide
       | S.Creation_failed { cleanup; _ }, _ ->
           Creation_failed_cleanup cleanup)

let back_opening_decision ~action_is_back ~opening_state =
  action_is_back
  && (match opening_state with
      | Some (B.Failed_open _) -> false
      | Some _ -> true
      | None -> false)

let back_recent_decision ~action_is_back ~recent =
  if not action_is_back then None
  else
    match recent with
    | Some (B.Document _ as tab)
    | Some (B.Subagents as tab) -> Some tab
    | _ -> None

let execute_final_decision ~action ~target ~selected_chat
    ~has_parent ~has_chat_thread =
  let chat_target =
    match action, target with
    | B.Open _, Some (Open_chat id) -> Some id
    | B.Back, _ -> selected_chat
    | _ -> None
  in
  match chat_target with
  | Some id when has_parent -> `Open_saved_chat id
  | _ ->
      (match action with
       | B.Open _ when has_chat_thread -> `Start_side
       | B.Open _ -> `Dispatch_side_and_hide
       | _ -> `Hide)

(* ---- sidebar_files.rs inventory ---- *)

type files_state = {
  entries : B.file_row list;
  confirmed : int;
  cwd : string option;
  inspect_local_paths : bool;
  scan_request : string option;
  next_cursor : string option;
  needs_history_cursor : bool;
  seen_cursors : string list;
  older_turn_count : int;
  review_mode : bool;
}

let files_new ~cwd ~next ~inspect_local_paths =
  { entries = []; confirmed = 0; cwd; inspect_local_paths;
    scan_request = None; next_cursor = next;
    needs_history_cursor = false; seen_cursors = [];
    older_turn_count = 0; review_mode = false }

let files_connection_replaced f =
  { f with scan_request = None;
           needs_history_cursor = true; confirmed = 0;
           seen_cursors = []; older_turn_count = 0;
           review_mode = false }

let valid_path path =
  path <> "" && String.length path <= max_valid_path_len
  && not (String.exists (fun c -> Char.code c < 0x20
                                   || Char.code c = 0x7f) path)

let resolve_link ~cwd ~path ~resolved ~has_host =
  if not (valid_path path) then None
  else
    match cwd with
    | None -> Some (B.Link path)
    | Some _ ->
        (match resolved with
         | None -> None
         | Some r ->
             if has_host then None
             else if String.length r <= max_valid_path_len
             then Some (B.Link r) else None)

let server_reader_path ~cwd_convention ~uri_convention
    ~reader_path =
  if (match cwd_convention, uri_convention with
      | Some a, Some b -> a <> b
      | _ -> false)
  then None
  else opt_filter valid_path reader_path

type item_kind =
  | Item_agent_message | Item_user_message | Item_plan
  | Item_file_change | Item_image_generation
  | Item_entered_review | Item_exited_review | Item_other

let page_item_kept = function
  | Item_agent_message | Item_user_message | Item_plan
  | Item_file_change | Item_image_generation
  | Item_entered_review | Item_exited_review -> true
  | Item_other -> false

(* finish_older_turn review/voice filtering; note pages
   walk newest-first so review flags invert. *)
let older_turn_item_decision ~kind ~review_mode
    ~before_handoff ~private_realtime =
  match kind with
  | Item_exited_review -> `Set_review_true
  | Item_entered_review -> `Set_review_false
  | Item_user_message when review_mode -> `Skip
  | _ when before_handoff && private_realtime -> `Skip
  | _ -> `Entries

let extend_entries f new_entries ~is_absolute_dir =
  let start = List.length f.entries in
  let entries =
    List.fold_left
      (fun acc entry ->
        if List.mem entry acc then acc
        else if f.inspect_local_paths
                && (match entry with
                    | B.Link path -> is_absolute_dir path
                    | B.Unowned _ -> false)
        then acc
        else acc @ [ entry ])
      f.entries new_entries
  in
  ({ f with entries }, List.length entries <> start)

let restore_entries f rows =
  List.fold_left
    (fun acc row ->
      if List.mem row acc then acc else acc @ [ row ])
    f.entries rows

let merge_history f ~start new_entries ~is_absolute_dir =
  let previous =
    filteri (fun i _ -> i >= start) f.entries
  in
  let confirmed_rows =
    filteri
      (fun i _ -> i >= start && i < f.confirmed) f.entries
  in
  let cached_rows =
    filteri (fun i _ -> i >= f.confirmed) f.entries
  in
  let base =
    { f with entries =
        filteri (fun i _ -> i < start) f.entries }
  in
  let f, _ = extend_entries base new_entries ~is_absolute_dir in
  let f = { f with entries = restore_entries f confirmed_rows } in
  let confirmed = List.length f.entries in
  let f = { f with entries = restore_entries f cached_rows;
                   confirmed } in
  let tail =
    filteri (fun i _ -> i >= start) f.entries
  in
  (f, tail <> previous)

let extend_page f entries ~is_absolute_dir =
  if f.confirmed = List.length f.entries then
    let f, changed =
      extend_entries f entries ~is_absolute_dir in
    ({ f with confirmed = List.length f.entries }, changed)
  else merge_history f ~start:f.confirmed entries
         ~is_absolute_dir

let promote f entries ~is_absolute_dir =
  merge_history f ~start:0 entries ~is_absolute_dir

let apply_page_cursor f ~page_next =
  let seen =
    match f.next_cursor with
    | Some c -> c :: f.seen_cursors
    | None -> f.seen_cursors
  in
  { f with seen_cursors = seen;
           next_cursor =
             opt_filter
               (fun n -> not (List.mem n seen)) page_next }

type patch_kind =
  | Patch_delete
  | Patch_update_move of string * string option
  | Patch_add_or_update of string * string option

let patch_row_decision ~kind ~environment ~server_path
    ~valid_name =
  match kind with
  | Patch_delete -> None
  | _ ->
      (match environment with
       | Some "local" -> Option.map (fun p -> B.Link p) server_path
       | Some _ -> None
       | None ->
           Option.map (fun n -> B.Unowned n)
             (opt_filter valid_path valid_name))

let image_row_decision ~status ~saved_path =
  if status = "completed" then
    Option.map (fun p -> B.Link p) saved_path
  else None

let refresh_files_gate ~cloud ~pending_resets ~displayed
    ~parent ~has_channel ~has_session =
  (not cloud) && pending_resets = 0
  && displayed = Some parent && has_channel && has_session

let file_preview_unavailable_decision ~windows_host_local
    ~supports_windows_tabs ~platform_windows
    ~cfg_windows_remote ~cwd_posix =
  if not windows_host_local then
    Some "Requires workspace on server host"
  else if supports_windows_tabs then None
  else if platform_windows || cfg_windows_remote
          || not cwd_posix
  then Some "Preview unavailable on Windows"
  else None

let visible_cell_kept = function
  | "AgentMarkdownCell" | "AgentMessageCell"
  | "UserHistoryCell" | "ProposedPlanCell"
  | "ProposedPlanStreamCell" | "DeliveredPromptCell" -> true
  | _ -> false

let start_scan_decision f ~displayed ~parent
    ~chooser_focus =
  displayed = Some parent && chooser_focus <> None
  && f.scan_request = None && f.next_cursor <> None

let notice_file_item_decision ~kind =
  kind = Item_file_change || kind = Item_image_generation

(* ---- sidebar_loading.rs flights ---- *)

type close_state = Close_open | Close_reported
                 | Close_checking | Close_closed

type received_updates = {
  upd_name : string option;
  upd_settings : bool;
  upd_read_state_changed : bool;
  upd_turn_changed : bool;
  upd_close : close_state;
}

let received_default =
  { upd_name = None; upd_settings = false;
    upd_read_state_changed = false;
    upd_turn_changed = false; upd_close = Close_open }

type flight = {
  flight_request : string;
  flight_started_ms : int;
  flight_retired : bool;
  flight_incoming : bool;
  flight_created_channel : bool;
  flight_uses_channel : bool;
  flight_owns_channel : bool;
  flight_received : received_updates;
}

type target = {
  target_backend : string;
  target_parent : string;
  target_child : string;
}

let flight_key t = t.target_backend ^ "/" ^ t.target_child

let preparing flights t ~channel_backend =
  match channel_backend with
  | None -> false
  | Some owner ->
      (match List.assoc_opt (owner ^ "/" ^ t.target_child)
               flights with
       | Some f -> f.flight_incoming && f.flight_uses_channel
       | None -> false)

let created_channel flights t =
  match List.assoc_opt (flight_key t) flights with
  | Some f ->
      f.flight_incoming && f.flight_created_channel
      && f.flight_uses_channel
  | None -> false

let abandon flights =
  List.map (fun (k, f) -> (k, { f with flight_retired = true }))
    flights

type observe_notification =
  | Obs_name of string
  | Obs_settings
  | Obs_read_state
  | Obs_turn
  | Obs_thread_closed
  | Obs_thread_started
  | Obs_other

(* observe returns true only for ThreadClosed report *)
let observe_flight f notification =
  if f.flight_retired || not f.flight_incoming
     || not f.flight_owns_channel
  then (f, false)
  else
    let r = f.flight_received in
    match notification with
    | Obs_name name ->
        ({ f with flight_received =
             { r with upd_name = Some name } }, false)
    | Obs_settings ->
        ({ f with flight_received =
             { r with upd_settings = true } }, false)
    | Obs_read_state ->
        ({ f with flight_received =
             { r with upd_read_state_changed = true } }, false)
    | Obs_turn ->
        ({ f with flight_received =
             { r with upd_turn_changed = true } }, false)
    | Obs_thread_closed ->
        ({ f with flight_received =
             { r with upd_close = Close_reported } }, true)
    | Obs_thread_started ->
        ({ f with flight_received =
             { r with upd_close = Close_open } }, false)
    | Obs_other -> (f, false)

let can_cycle_scrollback ~enabled ~overlay_none
    ~completion_can_yield ~chooser_available =
  enabled && overlay_none && completion_can_yield
  && chooser_available

let scrollback_cycle_pending ~can_cycle ~discovery_cycle
    ~opening_scrollback =
  can_cycle && (discovery_cycle || opening_scrollback)

let scrollback_footer_text = "Switching chats…"
let scrollback_footer_hint = "to cancel"
let scrollback_footer_max_rows = 2

let waiting_saved_chat opening =
  match opening with
  | Some o when o.S.opening_state = B.Waiting ->
      Some o.S.opening_target_child
  | _ -> None

let wants_saved_chat ~opening ~target ~selected_backend
    ~active ~can_cycle ~offline ~chooser_focus_sidebar =
  match opening with
  | None -> false
  | Some o ->
      if o.S.opening_target_child <> target.target_child
         || selected_backend <> target.target_backend
         || (match o.S.opening_state with
             | B.Failed_open _ -> true | _ -> false)
      then false
      else
        (match o.S.scrollback_origin with
         | Some origin -> active = Some origin && can_cycle
         | None ->
             (not offline)
             && active = Some target.target_parent
             && chooser_focus_sidebar)

type open_saved_decision =
  | Open_saved_ignore
  | Open_saved_claim_error of string
  | Open_saved_still_closing
  | Open_saved_temporary_select
  | Open_saved_cached_select
  | Open_saved_loading_existing
  | Open_saved_waiting
  | Open_saved_start_flight

let still_closing_text =
  "Side chat is still closing. Try again in a moment."

let open_saved_decision ~server_backend ~target
    ~claim_error ~can_select ~scrollback_enabled
    ~overlay ~chooser_available ~closing_unfinished
    ~close_request ~temporary ~flight ~flight_count
    ~cached_live =
  if server_backend <> target.target_backend then
    Open_saved_ignore
  else if claim_error <> None then
    Open_saved_claim_error (Option.get claim_error)
  else if not can_select
          || (scrollback_enabled
              && (overlay || not chooser_available))
  then Open_saved_ignore
  else if closing_unfinished || close_request then
    Open_saved_still_closing
  else if temporary then Open_saved_temporary_select
  else
    match flight with
    | Some f when f.flight_incoming && not f.flight_retired ->
        Open_saved_loading_existing
    | Some _ -> Open_saved_waiting
    | None when flight_count >= max_active_flights ->
        Open_saved_waiting
    | None when cached_live -> Open_saved_cached_select
    | None -> Open_saved_start_flight

type finish_saved_decision =
  | Finish_ignore
  | Finish_close_check
  | Finish_install
  | Finish_discard_failed of string
  | Finish_discard_quiet

let finish_saved_decision ~wants ~flight_matches
    ~has_incoming ~retired ~owns_channel ~close_state
    ~result_live ~result_error ~close_check =
  if not flight_matches || not has_incoming then Finish_ignore
  else
    let current = wants && not retired && owns_channel in
    if current && close_state = Close_reported && result_live
    then Finish_close_check
    else
      let result_error =
        match close_state, close_check with
        | Close_checking, Some (Error e) -> Some e
        | _ -> result_error
      in
      if current && result_error = None then Finish_install
      else
        (match result_error with
         | Some e when current -> Finish_discard_failed e
         | _ -> Finish_discard_quiet)

let close_check_result ~status_not_loaded ~terminal_error
    ~error =
  match error with
  | None -> Ok status_not_loaded
  | Some _ when terminal_error -> Ok true
  | Some e -> Error e

let close_state_after_check = function
  | Ok true -> Close_closed
  | Ok false -> Close_open
  | Error _ -> Close_checking

let failed_open_message ~scrollback_origin ~message =
  if scrollback_origin then
    Some (Printf.sprintf "Failed to open side chat: %s" message)
  else None

let finish_release_decision flights t ~request
    ~waiting_exists =
  match List.assoc_opt (flight_key t) flights with
  | Some f when f.flight_request = request ->
      (List.filter (fun (k, _) -> k <> flight_key t) flights,
       waiting_exists)
  | _ -> (flights, false)

let r21_input_pins =
  [ ("link scan width", link_scan_width = 100);
    ("page limit", files_page_limit = 100);
    ("max flights", max_active_flights = 2);
    ("valid path cap",
     not (valid_path (String.make 4097 'a')));
    ("release middle close",
     pointer_release_action ~button:`Middle
       (Target_tab (B.Tab (B.Chat "a")))
     = Some (Action_close_tab (B.Chat "a"))) ]

let sidebar_input_files_pins_hold = List.for_all snd r21_input_pins
