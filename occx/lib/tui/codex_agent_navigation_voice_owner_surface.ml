(* Agent-center navigation + background voice owner.
   Upstream: app/agent_center/navigation.rs (13 residual
   declarations) and app/voice_owner.rs (13) non-test bodies at
   52baeae.  View/widget effects are explicit state plus ordered
   effect lists; row layout, clamping, page/section jumps and
   voice-owner routing follow upstream.
   ococ overlap: tui_dialog list shape registered only. *)

(* ---- app/agent_center/navigation.rs ---- *)

let status_columns_min_width = 57
let show_more_index = max_int

type task_list_row =
  | Row_archived
  | Row_group of int
  | Row_starting_group
  | Row_starting
  | Row_starting_context
  | Row_task of int
  | Row_context of int
  | Row_gap
  | Row_show_more
  | Row_dot of int
  | Row_dot_notice of string

type section_direction = Section_next | Section_previous

let selection_index = function
  | Row_task i | Row_dot i -> Some i
  | Row_show_more -> Some show_more_index
  | Row_archived | Row_group _ | Row_context _ | Row_gap
  | Row_dot_notice _ | Row_starting_group | Row_starting
  | Row_starting_context -> None

type overview_state = {
  scroll : int;
  scroll_height : int;
  list_width : int;
  wheel_scrolled : bool;
  status_filter : int;
  connection_notice : bool;
  grouping : [ `Project | `Directory | `Other ];
  rename_target : bool;
  help_top : int option;
  scroll_limit : int;
  short_page_starts : int list;
  show_more_selected : bool;
  removal : bool;
  creating_worktree : bool;
  editing_metadata : bool;
}

let sat_sub a b = max 0 (a - b)

let visible_page entries selected_index state =
  let selected =
    let rec find i = function
      | [] -> 0
      | row :: rest ->
          if selection_index row = Some selected_index then i
          else find (i + 1) rest
    in
    find 0 entries
  in
  let height = max state.scroll_height 1 in
  let limit = sat_sub (List.length entries) height in
  let start = min state.scroll limit in
  if state.wheel_scrolled then begin
    let rec skip s =
      match List.nth_opt entries s with
      | Some (Row_context _ | Row_gap) -> skip (s + 1)
      | _ -> s
    in
    let start = skip start in
    ( { state with scroll = min start limit }, selected,
      (start, min (start + height) (List.length entries)) )
  end else begin
    let start =
      if selected <= start then begin
        let start = selected in
        if height > 1 && selected > 0
           && (match List.nth_opt entries (selected - 1) with
               | Some (Row_group _ | Row_archived) -> true
               | _ -> false)
        then begin
          let start = start - 1 in
          if height > 2 && start > 0
             && List.nth_opt entries (start - 1) = Some Row_archived
          then start - 1
          else start
        end else start
      end else start
    in
    let context =
      height > 1
      && (match List.nth_opt entries (selected + 1) with
          | Some (Row_context _) -> true
          | _ -> false)
    in
    let start =
      max start (sat_sub (selected + 1 + if context then 1 else 0) height)
    in
    ( { state with scroll = start }, selected,
      (start, min (start + height) (List.length entries)) )
  end

let insert_at entries at row =
  List.filteri (fun i _ -> i < at) entries
  @ [ row ]
  @ List.filteri (fun i _ -> i >= at) entries

(* insert_starting_task: display rows only, never moves live
   selection/scroll; grouped placement by sibling key order. *)
let insert_starting_task entries page state ~group_order =
  (* group_order: per Group(i) row, comparison vs starting task
     key when unpinned, else None. *)
  let height = state.scroll_height in
  let at = ref 0 and grouped = ref false in
  let entries = ref entries in
  if height > 1
     && (state.grouping = `Project || state.grouping = `Directory) then begin
    at := List.length !entries;
    let rec scan pos = function
      | [] -> ()
      | Row_group i :: rest ->
          (match group_order i with
           | Some order when order < 0 -> scan (pos + 1) rest
           | Some order ->
               grouped := order = 0;
               at := pos + if !grouped then 1 else 0
           | None -> scan (pos + 1) rest)
      | (Row_archived | Row_show_more) :: _ -> at := pos
      | _ :: rest -> scan (pos + 1) rest
    in
    scan 0 !entries;
    if not !grouped then begin
      if !at > 0 && List.nth_opt !entries (!at - 1) <> Some Row_gap then begin
        entries := insert_at !entries !at Row_gap;
        incr at
      end;
      entries := insert_at !entries !at Row_starting_group;
      incr at
    end
  end;
  let heading = sat_sub !at 1 in
  let context =
    state.list_width < status_columns_min_width
    && height > 1 + (!at - heading)
  in
  if not !grouped && !at < List.length !entries then
    entries := insert_at !entries !at Row_gap;
  entries := insert_at !entries !at Row_starting;
  if context then
    entries := insert_at !entries (!at + 1) Row_starting_context;
  let end_ = !at + 1 + if context then 1 else 0 in
  let page_start = max (min (fst page) heading) (sat_sub end_ height) in
  ( !entries,
    (page_start, min (page_start + height) (List.length !entries)) )

(* grouped_rows over host row facts. *)
type row_fact = {
  archived : bool;
  dot_shared : bool;
  is_dot : bool;
}

let grouped_rows indices state ~dot_notice ~row_fact ~same_group =
  let entries = ref [] in
  let push row = entries := !entries @ [ row ] in
  if state.status_filter = 0 && not state.connection_notice then
    (match dot_notice with
     | Some notice -> push (Row_dot_notice notice)
     | None -> ());
  let previous = ref None in
  let shared_heading = ref false in
  List.iter
    (fun index ->
      let fact = row_fact index in
      if fact.is_dot then begin
        if not !shared_heading && fact.dot_shared then begin
          push (Row_group index);
          shared_heading := true
        end;
        push (Row_dot index)
      end else if index = show_more_index then begin
        push Row_gap;
        push Row_show_more
      end else begin
        let new_group =
          match !previous with
          | None -> true
          | Some prev -> not (same_group prev index)
        in
        if new_group then begin
          if !entries <> [] then push Row_gap;
          if fact.archived
             && (match !previous with
                 | None -> true
                 | Some prev -> not (row_fact prev).archived)
          then push Row_archived;
          push (Row_group index)
        end;
        push (Row_task index);
        if state.list_width < status_columns_min_width
           && state.scroll_height > 1 then push (Row_context index);
        previous := Some index
      end)
    indices;
  !entries

let center_rows indices state ~dot_notice ~row_fact ~same_group =
  let rows = grouped_rows indices state ~dot_notice ~row_fact ~same_group in
  if state.scroll_height = 1 then
    List.filter
      (function Row_archived | Row_group _ | Row_gap -> false | _ -> true)
      rows
  else if state.scroll_height = 2 then begin
    let rec find i = function
      | [] -> None
      | Row_archived :: _ -> Some i
      | _ :: rest -> find (i + 1) rest
    in
    match find 0 rows with
    | Some start ->
        List.filteri (fun i _ -> i <> start + 1) rows
    | None -> rows
  end else rows

type list_action = Action_jump_top | Action_jump_bottom
                 | Action_page_down | Action_page_up | Action_other

let jump_selection indices action =
  let selected =
    match action with
    | Action_jump_top -> List.nth_opt indices 0
    | Action_jump_bottom ->
        List.nth_opt indices (List.length indices - 1)
    | _ -> None
  in
  match action with
  | Action_jump_top | Action_jump_bottom ->
      let selected = Option.value selected ~default:show_more_index in
      Some (selected, selected = show_more_index)
  | _ -> None

let select_section entries indices selected direction ~rename_target =
  if rename_target then None
  else begin
    let current =
      let rec find i = function
        | [] -> None
        | row :: rest ->
            if selection_index row = Some selected then Some i
            else find (i + 1) rest
      in
      find 0 entries
    in
    match current with
    | None -> None
    | Some current ->
        let group_start = function
          | Row_group index when index <> selected -> Some index
          | _ -> None
        in
        let target =
          match direction with
          | Section_next ->
              let after =
                List.filteri (fun i _ -> i > current) entries
              in
              (match List.find_map group_start after with
               | Some _ as t -> t
               | None ->
                   List.nth_opt indices (List.length indices - 1))
          | Section_previous ->
              let before =
                List.filteri (fun i _ -> i < current) entries
                |> List.rev
              in
              (match List.find_map group_start before with
               | Some _ as t -> t
               | None -> List.nth_opt indices 0)
        in
        Option.map (fun index -> (index, index = show_more_index)) target
  end

let follow_keyboard_selection state = { state with wheel_scrolled = false }

let scroll_mouse state ~wheel_rows =
  match wheel_rows with
  | None -> (state, false)
  | Some rows ->
      if state.rename_target || state.scroll_limit = 0 then (state, false)
      else begin
        let top = Option.value state.help_top ~default:state.scroll in
        let next =
          if state.help_top = None && state.short_page_starts <> [] then
            let found =
              if rows > 0 then
                List.find_opt (fun s -> s > top) state.short_page_starts
              else
                List.rev state.short_page_starts
                |> List.find_opt (fun s -> s < top)
            in
            Option.value found ~default:top
          else begin
            let step = state.scroll_height in
            let delta = max (-step) (min step rows) in
            min (max 0 (top + delta)) state.scroll_limit
          end
        in
        if next = top then (state, false)
        else if state.help_top <> None then
          ({ state with help_top = Some next }, true)
        else
          ({ state with wheel_scrolled = true; scroll = next }, true)
      end

let select_filter state filter =
  { state with status_filter = filter; scroll = 0; wheel_scrolled = false }

type row_target = Target_thread of string | Target_show_more
                | Target_dot of int

let click_row state ~filter_hit ~row_hit ~visible_thread_index
    ~more_available ~selectable_contains ~connection_notice =
  if state.rename_target || state.help_top <> None || state.removal
     || state.creating_worktree then `Ignored
  else if not state.editing_metadata && filter_hit <> None then
    `Select_filter (Option.get filter_hit)
  else
    let index =
      match row_hit with
      | Some (Target_thread id) -> visible_thread_index id
      | Some Target_show_more ->
          if more_available then Some show_more_index else None
      | Some (Target_dot i) ->
          if selectable_contains i then Some i else None
      | None -> None
    in
    match index with
    | None -> `Ignored
    | Some index ->
        `Select (index, index = show_more_index, not connection_notice)

let page_selection entries indices selected state action =
  if state.rename_target || indices = [] then None
  else begin
    let state, selected_pos, page =
      visible_page entries selected state
    in
    let page_rows =
      List.filteri (fun i _ -> i >= fst page && i < snd page) entries
    in
    let page_size =
      max 1
        (List.length (List.filter_map selection_index page_rows))
    in
    let take_last n list =
      let rec go acc = function
        | [] -> acc
        | x :: rest ->
            if List.length acc >= n then acc else go (x :: acc) rest
      in
      match go [] list with last :: _ -> Some last | [] -> None
    in
    let next =
      if action = Action_page_down then begin
        let end_ = min (snd page + (snd page - fst page))
                     (List.length entries) in
        let end_ =
          end_
          - (match List.nth_opt entries end_ with
             | Some (Row_context _) -> 1
             | _ -> 0)
        in
        let slice =
          List.filteri
            (fun i _ -> i > selected_pos && i < end_) entries
          |> List.filter_map selection_index
        in
        match take_last page_size slice with
        | Some _ as t -> t
        | None ->
            List.filteri (fun i _ -> i >= end_) entries
            |> List.find_map selection_index
      end else begin
        let start =
          sat_sub (fst page) (sat_sub state.scroll_height 1)
        in
        let slice =
          List.filteri
            (fun i _ -> i >= start && i < selected_pos) entries
          |> List.rev |> List.filter_map selection_index
        in
        match take_last page_size slice with
        | Some _ as t -> t
        | None ->
            List.filteri (fun i _ -> i < start) entries
            |> List.rev |> List.find_map selection_index
      end
    in
    Option.map
      (fun next ->
        let state, _, _ = visible_page entries next state in
        (next, { state with show_more_selected = next = show_more_index }))
      next
  end

(* ---- app/voice_owner.rs ---- *)

(* BackgroundVoice: boxed thread view, derefs to chat widget. *)
type background_voice = {
  parked_key : string option;
  thread_id : string option;
  realtime_running : bool;
}

let iter_including_voice_mut view_keys voice =
  let voice_entry =
    match voice with
    | Some v ->
        (match v.parked_key with
         | Some key when not (List.mem key view_keys) -> [ Some key ]
         | _ -> [])
    | None -> []
  in
  List.map Option.some view_keys @ voice_entry

let get_including_voice view_keys key voice =
  if List.mem key view_keys then Some `View
  else
    match voice with
    | Some v when v.parked_key = Some key -> Some `Voice
    | _ -> None

let get_including_voice_mut = get_including_voice

(* dispatch_cloud_voice_request: poll once, spawn if pending. *)
let dispatch_cloud_voice_request ~poll_ready ~event =
  if poll_ready then
    match event with Some e -> `Send e | None -> `Nothing
  else `Spawn

let recover_voice_transport_error ~owner_backend ~selected_backend
    ~recover =
  owner_backend = Some selected_backend && recover

let handle_realtime_start_result result ~recovered ~has_owner =
  match result with
  | Ok () -> []
  | Error error ->
      if recovered || not has_owner then []
      else
        [ "Voice conversation failed: " ^ error ]

type voice_event =
  | Event_realtime_start of string
  | Event_realtime_stop of string
  | Event_realtime_speech of string
  | Event_stop_realtime of string
  | Event_realtime_call_created of string
  | Event_other

let voice_backend_for_event event ~owner_of =
  let thread =
    match event with
    | Event_realtime_start t | Event_realtime_stop t
    | Event_realtime_speech t | Event_stop_realtime t
    | Event_realtime_call_created t -> Some t
    | Event_other -> None
  in
  Option.bind thread owner_of

let voice_owner_thread_id background foreground_running foreground_thread =
  match background with
  | Some v when v.realtime_running -> v.thread_id
  | _ -> if foreground_running then foreground_thread else None

let stop_voice_for_removed_thread ~owner ~owner_backend ~app_backend
    ~removed_thread ~owner_session_id =
  match owner with
  | None -> false
  | Some owner ->
      (match owner_backend with
       | None -> true
       | Some backend -> backend = app_backend)
      && (owner = removed_thread || owner_session_id = Some removed_thread)

let submission_widget ~background ~voice_thread =
  match background with
  | Some v when voice_thread <> None && v.thread_id = voice_thread ->
      `Background
  | _ -> `Current

let voice_widget_for_thread ~background ~current_thread thread_id =
  let widget =
    submission_widget ~background ~voice_thread:(Some thread_id)
  in
  let widget_thread =
    match widget with
    | `Background ->
        (match background with Some v -> v.thread_id | None -> None)
    | `Current -> current_thread
  in
  if widget_thread = Some thread_id then Some widget else None

type voice_control = Control_toggle | Control_stop | Control_mute

let control_voice_plan ~owner ~offline ~archive_blocks ~account_ok
    control =
  match owner with
  | Some _ ->
      (match control with
       | Control_toggle -> `Owner_toggle
       | Control_stop -> `Owner_stop
       | Control_mute -> `Owner_mute)
  | None ->
      if control = Control_toggle && not offline && not archive_blocks
         && account_ok then `Retire_then_foreground_toggle
      else if control = Control_mute then `Foreground_mute
      else `Nothing

let retire_background_voice_plan ~has_voice ~peer_key ~side_pair
    ~peer_in_views =
  if not has_voice then `Nothing
  else
    match peer_key with
    | Some key when side_pair && not peer_in_views ->
        `Retain_replay_and_insert_peer key
    | _ -> `Retain_replay_only

let restore_voice_owner_after_replay ~background_thread ~current_thread
    ~background_error =
  let resume = background_thread = current_thread
               && background_thread <> None in
  let error =
    match background_error with
    | Some (thread, message) when Some thread = current_thread ->
        Some message
    | _ -> None
  in
  (resume, error)

type voice_notification =
  | Notif_thread_closed | Notif_thread_archived | Notif_thread_deleted
  | Notif_realtime_error | Notif_realtime_closed | Notif_other

let deliver_background_voice_notification_plan notification ~owner_thread
    ~thread_id ~background_thread ~background_running =
  let is_owner = owner_thread = Some thread_id in
  let reset =
    is_owner
    && List.mem notification
         [ Notif_thread_closed; Notif_thread_archived;
           Notif_thread_deleted ]
  in
  let observe_terminal =
    is_owner
    && List.mem notification [ Notif_realtime_error; Notif_realtime_closed ]
  in
  let deliver_to_background = background_thread = Some thread_id in
  let retire =
    background_thread <> None && not background_running
  in
  (reset, observe_terminal, deliver_to_background, retire)

(* detach_current_thread_for_navigation skip predicate. *)
let detach_skip ~voice_owner ~thread_id ~destination_is_thread
    ~is_side_thread ~dispatched ~blank_session =
  voice_owner = Some thread_id || destination_is_thread || is_side_thread
  || dispatched || blank_session

let cloud_resume_cleared ~resume_backend ~app_backend
    ~resume_destination_matches =
  resume_backend = Some app_backend && not resume_destination_matches
