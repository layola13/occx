(* Resume picker entry points, event loop routing and
   picker state machine (pagination, search, toolbar,
   transcript overlay, background events).
   Upstream: resume_picker.rs lines 87-2611 (72 residual
   declarations; test modules excluded) at 52baeae.
   Async host work is an ordered effect list; rows are
   Codex_resume_picker_surface.thread_row.
   ococ overlap: lib/tui_dialog picker, mini session
   list; token staleness and guard order are codex. *)

module Surface = Codex_resume_picker_surface
module Page = Codex_resume_picker_pagination

(* transcript_preview submodule: preview loading lives in
   Codex_resume_picker_archive_preview. *)
let transcript_preview = "resume_picker_transcript_preview"

type sort_key = Created_at | Updated_at | Recency_at | Section_position

let sort_key_label = function
  | Created_at -> "Created"
  | Updated_at | Recency_at | Section_position -> "Updated"

let sort_key_name = function
  | Created_at -> "created_at"
  | Updated_at -> "updated_at"
  | Recency_at -> "recency_at"
  | Section_position -> "section_position"

type search_state = Search_idle | Search_active of int

let active_token = function
  | Search_idle -> None
  | Search_active token -> Some token

type transcript_preview_speaker = User | Assistant

type transcript_preview_line = {
  speaker : transcript_preview_speaker;
  text : string;
}

type transcript_preview_state =
  | Preview_loading
  | Preview_loaded of transcript_preview_line list
  | Preview_failed

type loaded_transcript = {
  cells : string list;
  unread_revision : string option;
}

type session_transcript_state =
  | Transcript_loading
  | Transcript_loaded of loaded_transcript
  | Transcript_failed

type load_trigger = Scroll | Search of int

type picker_page = {
  rows : Surface.thread_row list;
  read_states : (string * string option) list;
  history_modes : (string * string) list;
  next_cursor : Page.page_cursor option;
  num_scanned_files : int;
  reached_scan_cap : bool;
}

type seen_row_key = Seen_path of string | Seen_thread of string

let seen_key (row : Surface.thread_row) =
  match row.Surface.path with
  | Some path -> Some (Seen_path path)
  | None -> Option.map (fun id -> Seen_thread id) row.Surface.thread_id

let display_preview (row : Surface.thread_row) =
  Option.value row.Surface.thread_name ~default:row.Surface.preview

let contains_lower haystack needle =
  let haystack = String.lowercase_ascii haystack in
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub haystack i m = needle || go (i + 1))
    in
    go 0

let row_matches_query (row : Surface.thread_row) query =
  contains_lower row.Surface.preview query
  || (match row.Surface.thread_name with
      | Some name -> contains_lower name query
      | None -> false)
  || (match row.Surface.thread_id with
      | Some id -> contains_lower id query
      | None -> false)
  || (match row.Surface.git_branch with
      | Some branch -> contains_lower branch query
      | None -> false)
  || (match row.Surface.cwd with
      | Some cwd -> contains_lower cwd query
      | None -> false)

type effect =
  | Request_frame
  | Load_page of Surface.page_load_request
  | Load_preview of string * string
  | Load_transcript of string * string
  | Acknowledge of string * string * string
  | Cancel_transcript_load
  | Persist_density of Surface.session_list_density
  | Spawn_repo_filter_check of string
  | Enter_alt_screen
  | Leave_alt_screen
  | Discard_pending_input
  | Draw_picker
  | Drop_loader_task
  | Shutdown_app_server of string
  | Archive_request of string * string
  | Unarchive_request of string * string

type picker_state = {
  mutable backend_id : string;
  mutable cloud_backends : string list;
  mutable use_theme_colors : bool;
  mutable copy_on_select : bool;
  mutable mouse_scroll_speed : float;
  mutable pagination : Page.pagination_state;
  mutable all_rows : Surface.thread_row list;
  mutable filtered_rows : Surface.thread_row list;
  mutable seen_rows : seen_row_key list;
  mutable selected : int;
  mutable scroll_top : int;
  mutable pending_page_down_target : int option;
  mutable frozen_footer_percent : int option;
  mutable query : string;
  mutable search_state : search_state;
  mutable listing_token : int;
  mutable next_request_token : int;
  mutable next_search_token : int;
  mutable view_rows : int option;
  mutable view_width : int option;
  mutable provider_filter : Surface.provider_filter;
  mutable filter_mode : Surface.session_filter_mode;
  mutable status : Surface.session_status;
  mutable filter_cwd : string option;
  mutable local_filter_cwd : string option;
  mutable local_cwd_matches : (string * bool) list;
  mutable repo_filter_available : bool;
  mutable toolbar_focus : Surface.toolbar_control;
  mutable density : Surface.session_list_density;
  mutable launch_context : Surface.session_picker_launch_context;
  mutable view_persistence : Surface.session_picker_view_persistence option;
  mutable action : Surface.session_picker_action;
  mutable sort_key : sort_key;
  mutable inline_error : string option;
  mutable directory_load_failed : bool;
  mutable archive_busy : bool;
  mutable expanded_thread_id : (string * string) option;
  mutable transcript_previews :
    ((string * string) * transcript_preview_state) list;
  mutable transcript_cells :
    ((string * string) * session_transcript_state) list;
  mutable pending_transcript_open : (string * string) option;
  mutable unread : ((string * string) * string) list;
  mutable overlay_backend_id : string;
  mutable overlay_receipt : (string * string * string) option;
  mutable overlay_open : bool;
  mutable transcript_loading_frame_shown : bool;
  mutable initial_page_mode : Page.page_load_mode;
  mutable relative_time_reference : int option;
  mutable effects : effect list;
}

let picker_state_new backend_id provider_filter show_all filter_cwd
    action =
  { backend_id; cloud_backends = []; use_theme_colors = true;
    copy_on_select = false; mouse_scroll_speed = 1.0;
    pagination = Page.pagination_new (); all_rows = [];
    filtered_rows = []; seen_rows = []; selected = 0; scroll_top = 0;
    pending_page_down_target = None; frozen_footer_percent = None;
    query = ""; search_state = Search_idle; listing_token = 0;
    next_request_token = 0; next_search_token = 1; view_rows = None;
    view_width = None; provider_filter;
    filter_mode = Surface.from_show_all show_all filter_cwd;
    status = Surface.Active; filter_cwd;
    local_filter_cwd = filter_cwd; local_cwd_matches = [];
    repo_filter_available = false; toolbar_focus = Surface.Filter;
    density = Surface.Comfortable; launch_context = Surface.Startup;
    view_persistence = None; action; sort_key = Updated_at;
    inline_error = None; directory_load_failed = false;
    archive_busy = false; expanded_thread_id = None;
    transcript_previews = []; transcript_cells = [];
    pending_transcript_open = None; unread = [];
    overlay_backend_id = backend_id; overlay_receipt = None;
    overlay_open = false; transcript_loading_frame_shown = false;
    initial_page_mode = Page.Store_default;
    relative_time_reference = None; effects = [] }

let record state effect = state.effects <- state.effects @ [ effect ]
let take_effects state =
  let effects = state.effects in
  state.effects <- [];
  effects

let request_frame state = record state Request_frame

let allocate_request_token state =
  let token = state.next_request_token in
  state.next_request_token <- token + 1;
  token

let allocate_search_token state =
  let token = state.next_search_token in
  state.next_search_token <- token + 1;
  token

let active_cwd_filter state =
  match state.filter_mode with
  | Surface.Cwd | Surface.Repo -> state.filter_cwd
  | Surface.All -> None

let reset_pagination state =
  Page.pagination_reset state.pagination;
  state.frozen_footer_percent <- None

let page_request state cursor request_token search_token mode =
  { Surface.filter_owner = state.backend_id; cursor; request_token;
    listing_token = state.listing_token;
    search_token = Option.value search_token ~default:0; mode;
    filter_mode = state.filter_mode;
    cwd_filter = active_cwd_filter state; status = state.status;
    provider_filter = state.provider_filter;
    sort_key = sort_key_name state.sort_key }

let start_initial_load state ~now =
  state.directory_load_failed <- false;
  state.relative_time_reference <- Some now;
  reset_pagination state;
  state.unread <- [];
  state.all_rows <- [];
  state.filtered_rows <- [];
  state.seen_rows <- [];
  state.local_cwd_matches <- [];
  state.selected <- 0;
  state.pending_page_down_target <- None;
  state.frozen_footer_percent <- None;
  let search_token =
    if state.query = "" then begin
      state.search_state <- Search_idle;
      None
    end
    else
      let token = allocate_search_token state in
      state.search_state <- Search_active token;
      Some token
  in
  let request_token = allocate_request_token state in
  state.listing_token <- request_token;
  let mode = state.initial_page_mode in
  Page.start_load state.pagination request_token
    (Option.value search_token ~default:0) mode;
  request_frame state;
  record state
    (Load_page (page_request state None request_token search_token mode))

let freeze_footer_percent state ~scroll_percent =
  let list_height = Option.value state.view_rows ~default:0 in
  state.frozen_footer_percent <- Some (scroll_percent list_height)

let load_more_if_needed state trigger ~scroll_percent =
  match Page.next_page state.pagination with
  | None -> ()
  | Some (cursor, mode) ->
      freeze_footer_percent state ~scroll_percent;
      let request_token = allocate_request_token state in
      let search_token =
        match trigger with Scroll -> None | Search token -> Some token
      in
      Page.start_load state.pagination request_token
        (Option.value search_token ~default:0) mode;
      request_frame state;
      record state
        (Load_page
           (page_request state (Some cursor) request_token search_token
              mode))

let row_matches_filter state (row : Surface.thread_row) =
  state.filter_mode = Surface.All
  || state.local_filter_cwd = None
  || (match row.Surface.cwd with
      | Some cwd ->
          Option.value (List.assoc_opt cwd state.local_cwd_matches)
            ~default:false
      | None -> false)

let row_matches_local_cwd state (row : Surface.thread_row)
    ~repository_identity =
  match state.local_filter_cwd with
  | None -> true
  | Some filter_cwd -> (
      match row.Surface.cwd with
      | None -> false
      | Some row_cwd ->
          Surface.paths_match row_cwd filter_cwd
          || (state.filter_mode = Surface.Repo
              && (match
                    ( repository_identity row_cwd,
                      repository_identity filter_cwd )
                  with
                  | Some (row_common, row_rel), Some (filter_common, filter_rel) ->
                      row_common = filter_common && row_rel = filter_rel
                  | _ -> false)))

let row_separator_height state =
  match state.density with
  | Surface.Comfortable -> 1
  | Surface.Dense -> 0

let has_more_above state = state.scroll_top > 0

let available_content_rows state viewport_height =
  max 1
    (viewport_height
     - (if has_more_above state then 1 else 0)
     - (if
          state.pagination.Page.next_cursor <> None
          || state.selected + 1 < List.length state.filtered_rows
        then 1
        else 0))

let rendered_height_between state start end_inclusive ~row_height =
  let rows =
    state.filtered_rows
    |> List.filteri (fun i _ -> start <= i && i <= end_inclusive)
  in
  List.fold_left
    (fun acc (offset, row) ->
      let row_idx = start + offset in
      let is_selected = row_idx = state.selected in
      let is_expanded =
        is_selected
        && (match row.Surface.thread_id with
            | Some id ->
                state.expanded_thread_id
                = Some
                    ( Option.value row.Surface.backend_id
                        ~default:state.backend_id,
                      id )
            | None -> false)
      in
      acc + row_height row is_selected is_expanded)
    0
    (List.mapi (fun i row -> (i, row)) rows)
  + row_separator_height state * max 0 (end_inclusive - start)

let has_more_below state viewport_height ~row_height =
  if state.filtered_rows = [] then false
  else if state.pagination.Page.next_cursor <> None then true
  else
    let capacity = available_content_rows state viewport_height in
    let rec go offset used = function
      | [] -> false
      | row :: rest ->
          let row_idx = state.scroll_top + offset in
          let is_selected = row_idx = state.selected in
          let is_expanded =
            is_selected
            && (match row.Surface.thread_id with
                | Some id ->
                    state.expanded_thread_id
                    = Some
                        ( Option.value row.Surface.backend_id
                            ~default:state.backend_id,
                          id )
                | None -> false)
          in
          let height = row_height row is_selected is_expanded in
          let separator =
            if offset > 0 then row_separator_height state else 0
          in
          if used + separator + height > capacity then true
          else go (offset + 1) (used + separator + height) rest
    in
    go 0 0
      (List.filteri
         (fun i _ -> i >= state.scroll_top)
         state.filtered_rows)

let ensure_selected_visible state ~row_height =
  if state.filtered_rows = [] then state.scroll_top <- 0
  else begin
    let viewport_rows =
      max 1 (Option.value state.view_rows ~default:max_int)
    in
    if state.selected < state.scroll_top then
      state.scroll_top <- state.selected;
    while
      rendered_height_between state state.scroll_top state.selected
        ~row_height
      > available_content_rows state viewport_rows
      && state.scroll_top < state.selected
    do
      state.scroll_top <- state.scroll_top + 1
    done
  end

let apply_filter state ~row_height =
  let base =
    List.filter (row_matches_filter state) state.all_rows
  in
  state.filtered_rows <-
    (if state.query = "" then base
     else
       let q = String.lowercase_ascii state.query in
       List.filter (fun row -> row_matches_query row q) base);
  if state.selected >= List.length state.filtered_rows then
    state.selected <- max 0 (List.length state.filtered_rows - 1);
  if state.filtered_rows = [] then state.scroll_top <- 0;
  ensure_selected_visible state ~row_height;
  request_frame state

let update_unread state key revision =
  state.unread <- List.remove_assoc key state.unread;
  match revision with
  | Some revision -> state.unread <- (key, revision) :: state.unread
  | None -> ()

let ingest_page state (page : picker_page) ~row_height
    ~repository_identity ~unread_revision_of =
  let selected_key =
    match List.nth_opt state.filtered_rows state.selected with
    | Some row -> seen_key row
    | None -> None
  in
  let pending_distance =
    Option.map
      (fun target -> max 0 (target - state.selected))
      state.pending_page_down_target
  in
  Page.complete_page state.pagination page.next_cursor
    page.num_scanned_files page.reached_scan_cap;
  List.iter
    (fun (row : Surface.thread_row) ->
      let row =
        match row.Surface.thread_id with
        | Some thread_id ->
            update_unread state
              ( Option.value row.Surface.backend_id
                  ~default:state.backend_id,
                thread_id )
              (unread_revision_of thread_id page);
            { row with
              Surface.history_mode =
                List.assoc_opt thread_id page.history_modes }
        | None -> row
      in
      (if
         state.filter_mode <> Surface.All
         && (match row.Surface.cwd with
             | Some cwd ->
                 not (List.mem_assoc cwd state.local_cwd_matches)
             | None -> false)
       then
         match row.Surface.cwd with
         | Some cwd ->
             state.local_cwd_matches <-
               ( cwd,
                 row_matches_local_cwd state row ~repository_identity )
               :: state.local_cwd_matches
         | None -> ());
      match seen_key row with
      | Some key ->
          if not (List.mem key state.seen_rows) then begin
            state.seen_rows <- key :: state.seen_rows;
            state.all_rows <- state.all_rows @ [ row ]
          end
          else
            (* Later page metadata wins for duplicates. *)
            state.all_rows <-
              List.map
                (fun existing ->
                  if
                    seen_key existing = Some key
                    && existing.Surface.backend_id
                       = row.Surface.backend_id
                    && existing.Surface.thread_id
                       = row.Surface.thread_id
                  then
                    { existing with
                      Surface.history_mode = row.Surface.history_mode }
                  else existing)
                state.all_rows
      | None -> state.all_rows <- state.all_rows @ [ row ])
    page.rows;
  let key_of (row : Surface.thread_row) =
    match state.sort_key with
    | Created_at -> row.Surface.created_at
    | Updated_at | Recency_at | Section_position -> (
        match row.Surface.updated_at with
        | Some _ as updated -> updated
        | None -> row.Surface.created_at)
  in
  state.all_rows <-
    List.stable_sort
      (fun a b -> compare (key_of b) (key_of a))
      state.all_rows;
  apply_filter state ~row_height;
  match selected_key with
  | Some key -> (
      let rec find i = function
        | [] -> None
        | row :: rest ->
            if seen_key row = Some key then Some i
            else find (i + 1) rest
      in
      match find 0 state.filtered_rows with
      | Some index ->
          state.selected <- index;
          (match pending_distance with
           | Some distance ->
               state.pending_page_down_target <- Some (index + distance)
           | None -> ());
          ensure_selected_visible state ~row_height;
          request_frame state
      | None -> ())
  | None -> ()

let maybe_load_more_for_scroll state ~scroll_percent =
  if
    Page.is_loading state.pagination
    || state.pagination.Page.next_cursor = None
    || state.filtered_rows = []
  then ()
  else
    let remaining =
      List.length state.filtered_rows - (state.selected + 1)
    in
    if remaining <= Surface.load_near_threshold then
      load_more_if_needed state Scroll ~scroll_percent

let complete_pending_page_down state ~row_height ~scroll_percent =
  match state.pending_page_down_target with
  | None -> ()
  | Some target ->
      if state.filtered_rows = [] then ()
      else
        let max_index = List.length state.filtered_rows - 1 in
        if target > max_index
           && state.pagination.Page.next_cursor <> None
        then load_more_if_needed state Scroll ~scroll_percent
        else begin
          state.pending_page_down_target <- None;
          state.selected <- min target max_index;
          ensure_selected_visible state ~row_height;
          maybe_load_more_for_scroll state ~scroll_percent;
          request_frame state
        end

let continue_search_if_needed state ~scroll_percent =
  match active_token state.search_state with
  | None -> ()
  | Some token ->
      if state.filtered_rows <> [] then state.search_state <- Search_idle
      else if
        state.pagination.Page.reached_scan_cap
        || state.pagination.Page.next_cursor = None
      then state.search_state <- Search_idle
      else load_more_if_needed state (Search token) ~scroll_percent

let continue_search_if_token_matches state completed_token
    ~scroll_percent =
  match active_token state.search_state with
  | None -> ()
  | Some active ->
      (match completed_token with
       | Some token when token <> active -> ()
       | _ -> continue_search_if_needed state ~scroll_percent)

let clear_query_preserving_selection state ~row_height =
  let selected_key =
    match List.nth_opt state.filtered_rows state.selected with
    | Some row -> seen_key row
    | None -> None
  in
  state.query <- "";
  state.search_state <- Search_idle;
  apply_filter state ~row_height;
  match selected_key with
  | Some key -> (
      let rec find i = function
        | [] -> None
        | row :: rest ->
            if seen_key row = Some key then Some i
            else find (i + 1) rest
      in
      match find 0 state.filtered_rows with
      | Some index ->
          state.selected <- index;
          ensure_selected_visible state ~row_height;
          request_frame state
      | None -> ())
  | None -> ()

let ensure_minimum_rows_for_view state minimum_rows ~row_height
    ~scroll_percent =
  if minimum_rows = 0 then ()
  else if
    Page.is_loading state.pagination
    || state.pagination.Page.next_cursor = None
  then ()
  else
    let rendered =
      if state.filtered_rows = [] then 0
      else
        rendered_height_between state 0
          (List.length state.filtered_rows - 1)
          ~row_height
    in
    if rendered >= available_content_rows state minimum_rows then ()
    else
      match active_token state.search_state with
      | Some token ->
          load_more_if_needed state (Search token) ~scroll_percent
      | None -> load_more_if_needed state Scroll ~scroll_percent

let update_viewport state rows width ~row_height =
  state.view_rows <- (if rows = 0 then None else Some rows);
  state.view_width <- Some width;
  ensure_selected_visible state ~row_height

(* ---- toolbar / density / expansion ---- *)

let toggle_sort_key state ~now =
  state.sort_key <-
    (match state.sort_key with
     | Created_at -> Updated_at
     | Updated_at | Recency_at | Section_position -> Created_at);
  start_initial_load state ~now

let change_filter_mode state direction ~now =
  let next =
    Surface.filter_mode_change state.filter_mode direction
      ~filter_cwd:state.filter_cwd
      ~repo_filter_available:state.repo_filter_available
  in
  if state.filter_mode <> next then begin
    state.filter_mode <- next;
    start_initial_load state ~now
  end

let toggle_status state ~now =
  state.status <-
    (match state.status with
     | Surface.Active -> Surface.Archived
     | Surface.Archived -> Surface.Active);
  start_initial_load state ~now

let focus_previous_toolbar_control state =
  state.toolbar_focus <-
    Surface.toolbar_previous state.toolbar_focus state.action

let focus_next_toolbar_control state =
  state.toolbar_focus <-
    Surface.toolbar_next state.toolbar_focus state.action

let change_focused_toolbar_value state direction ~now =
  match state.toolbar_focus with
  | Surface.Sort -> toggle_sort_key state ~now
  | Surface.Filter -> change_filter_mode state direction ~now
  | Surface.Status -> toggle_status state ~now

let persist_density state =
  match state.view_persistence with
  | None -> Ok ()
  | Some _ ->
      record state (Persist_density state.density);
      Ok ()

let toggle_density state ~row_height ~persist_result =
  state.density <- Surface.density_toggle state.density;
  ensure_selected_visible state ~row_height;
  (match persist_result () with
   | Ok () -> ignore (persist_density state)
   | Error err ->
       state.inline_error <-
         Some ("Failed to save view mode: " ^ err));
  request_frame state

let toggle_selected_expansion state =
  match List.nth_opt state.filtered_rows state.selected with
  | None -> ()
  | Some row -> (
      match row.Surface.thread_id with
      | None -> ()
      | Some thread_id ->
          let backend_id =
            Option.value row.Surface.backend_id
              ~default:state.backend_id
          in
          if state.expanded_thread_id = Some (backend_id, thread_id)
          then begin
            state.expanded_thread_id <- None;
            request_frame state
          end
          else begin
            state.expanded_thread_id <- Some (backend_id, thread_id);
            if
              not
                (List.mem_assoc (backend_id, thread_id)
                   state.transcript_previews)
            then begin
              state.transcript_previews <-
                ((backend_id, thread_id), Preview_loading)
                :: state.transcript_previews;
              record state (Load_preview (backend_id, thread_id))
            end;
            request_frame state
          end)

let set_repo_filter_available state available =
  state.repo_filter_available <- available;
  request_frame state

(* ---- transcript overlay ---- *)

let is_transcript_loading state = state.pending_transcript_open <> None

let note_transcript_loading_frame_drawn state =
  if state.pending_transcript_open <> None then begin
    state.transcript_loading_frame_shown <- true;
    true
  end
  else false

let open_pending_transcript_if_ready state =
  if not state.transcript_loading_frame_shown then ()
  else
    match state.pending_transcript_open with
    | None -> ()
    | Some ((backend_id, thread_id) as key) -> (
        match List.assoc_opt key state.transcript_cells with
        | Some (Transcript_loaded cells) ->
            state.overlay_receipt <-
              Option.map
                (fun revision -> (backend_id, thread_id, revision))
                cells.unread_revision;
            state.overlay_backend_id <- backend_id;
            state.overlay_open <- true;
            state.pending_transcript_open <- None;
            state.transcript_loading_frame_shown <- false;
            request_frame state
        | _ -> ())

let open_thread_transcript state backend_id thread_id =
  let key = (backend_id, thread_id) in
  state.pending_transcript_open <- Some key;
  state.transcript_loading_frame_shown <- false;
  request_frame state;
  match List.assoc_opt key state.transcript_cells with
  | Some (Transcript_loaded transcript)
    when List.assoc_opt key state.unread = transcript.unread_revision ->
      ()
  | Some Transcript_loading -> ()
  | _ ->
      state.transcript_cells <-
        (key, Transcript_loading)
        :: List.remove_assoc key state.transcript_cells;
      record state (Load_transcript (backend_id, thread_id))

let open_selected_transcript state =
  match List.nth_opt state.filtered_rows state.selected with
  | None -> ()
  | Some row -> (
      match row.Surface.thread_id with
      | None ->
          state.inline_error <-
            Some "No transcript available for this session";
          request_frame state
      | Some thread_id ->
          open_thread_transcript state
            (Option.value row.Surface.backend_id
               ~default:state.backend_id)
            thread_id)

let handle_transcript_loading_key state ~ctrl_c ~cancel_pressed =
  if ctrl_c then Some Surface.Exit
  else if cancel_pressed then begin
    (match state.pending_transcript_open with
     | Some key ->
         state.pending_transcript_open <- None;
         (match List.assoc_opt key state.transcript_cells with
          | Some Transcript_loading ->
              state.transcript_cells <-
                List.remove_assoc key state.transcript_cells
          | _ -> ())
     | None -> ());
    record state Cancel_transcript_load;
    state.transcript_loading_frame_shown <- false;
    request_frame state;
    None
  end
  else None

let handle_overlay_event state ~is_draw ~terminal_focused
    ~overlay_done ~pending_thread_link ~handle_event =
  if not state.overlay_open then Ok ()
  else begin
    handle_event ();
    if is_draw && terminal_focused then
      (match state.overlay_receipt with
       | Some (backend_id, thread_id, revision) ->
           state.overlay_receipt <- None;
           record state (Acknowledge (backend_id, thread_id, revision))
       | None -> ());
    match pending_thread_link () with
    | Some thread_id ->
        state.overlay_open <- false;
        open_thread_transcript state state.overlay_backend_id thread_id;
        Ok ()
    | None ->
        if overlay_done () then begin
          state.overlay_open <- false;
          request_frame state
        end;
        Ok ()
  end

(* Chord routing: context is editor while searching in a
   transcript, pager in an overlay, list otherwise;
   transcript-owned keys pass through except a markdown
   chord while selecting. *)
let route_key_chord state key ~searching ~selecting
    ~transcript_owns_key ~markdown_chord ~advance_chord
    ~cancel_chord ~chord_pending =
  let context =
    if searching then "editor"
    else if state.overlay_open then "pager"
    else "list"
  in
  let context =
    if selecting then context ^ "+transcript_select" else context
  in
  if transcript_owns_key key && not (markdown_chord key) then begin
    if cancel_chord () then request_frame state;
    Some key
  end
  else
    let was_pending = chord_pending () in
    let result = advance_chord context key in
    if was_pending && not (chord_pending ()) then request_frame state;
    match result with
    | `Pass_through -> Some key
    | `Completed dispatch -> Some dispatch
    | `Pending | `Cancelled ->
        request_frame state;
        None
    | `Ignored -> None

(* ---- background events ---- *)

type background_event =
  | Partial_page of int * picker_page
  | Source_error of int * Page.page_cursor option
  | Page_event of
      int * int option * Page.page_load_mode
      * (picker_page, string) result
  | Preview_event of
      string * string
      * (transcript_preview_line list, string) result
  | Acknowledged_event of string * string * string option
  | Transcript_event of
      string * string * (loaded_transcript, string) result
  | Archive_event of string * string * (unit, string) result
  | Unarchive_event of
      string * (Surface.session_target, string) result

let handle_background_event state event ~now ~row_height
    ~scroll_percent ~repository_identity ~unread_revision_of
    ~handle_archive_result ~handle_unarchive_result =
  match event with
  | Partial_page (listing_token, page) ->
      if listing_token <> state.listing_token then Ok None
      else begin
        ingest_page state page ~row_height ~repository_identity
          ~unread_revision_of;
        continue_search_if_needed state ~scroll_percent;
        Ok None
      end
  | Source_error (listing_token, next_cursor) ->
      if listing_token <> state.listing_token then Ok None
      else begin
        state.pagination.Page.next_cursor <- next_cursor;
        continue_search_if_needed state ~scroll_percent;
        if state.filter_mode <> Surface.All then
          state.directory_load_failed <- true
        else
          state.inline_error <-
            Some "Could not load one backend. Reopen the picker to retry.";
        request_frame state;
        Ok None
      end
  | Page_event (request_token, search_token, mode, page) -> (
      match Page.finish_load state.pagination request_token with
      | None -> Ok None
      | Some _pending ->
          state.pagination.Page.next_page_mode <- mode;
          let page_has_rows =
            match page with
            | Ok page -> page.rows <> []
            | Error _ -> false
          in
          (* Fall back only when the initial DB listing is
             unusable. *)
          if
            mode = Page.State_db_only && state.all_rows = []
            && not page_has_rows
          then begin
            let request_token = allocate_request_token state in
            let search_token =
              if state.query = "" then None
              else Some (allocate_search_token state)
            in
            Page.pagination_reset state.pagination;
            Page.start_load state.pagination request_token
              (Option.value search_token ~default:0)
              Page.Store_default;
            record state
              (Load_page
                 (page_request state None request_token search_token
                    Page.Store_default));
            Ok None
          end
          else
            match page with
            | Error _ when state.all_rows <> [] ->
                state.pagination.Page.next_cursor <- None;
                state.pending_page_down_target <- None;
                state.frozen_footer_percent <- None;
                state.search_state <- Search_idle;
                state.inline_error <-
                  Some "Could not load more sessions";
                request_frame state;
                Ok None
            | Error err -> Error err
            | Ok page ->
                ingest_page state page ~row_height ~repository_identity
                  ~unread_revision_of;
                complete_pending_page_down state ~row_height
                  ~scroll_percent;
                continue_search_if_token_matches state search_token
                  ~scroll_percent;
                ignore now;
                Ok None)
  | Preview_event (backend_id, thread_id, preview) ->
      (match
         List.assoc_opt (backend_id, thread_id)
           state.transcript_previews
       with
       | Some Preview_loading ->
           state.transcript_previews <-
             ( (backend_id, thread_id),
               match preview with
               | Ok lines -> Preview_loaded lines
               | Error _ -> Preview_failed )
             :: List.remove_assoc (backend_id, thread_id)
                  state.transcript_previews;
           request_frame state
       | _ -> ());
      Ok None
  | Acknowledged_event (backend_id, thread_id, revision) ->
      update_unread state (backend_id, thread_id) revision;
      request_frame state;
      Ok None
  | Transcript_event (backend_id, thread_id, transcript) ->
      let key = (backend_id, thread_id) in
      if
        state.pending_transcript_open <> Some key
        || List.assoc_opt key state.transcript_cells
           <> Some Transcript_loading
      then Ok None
      else begin
        (match transcript with
         | Ok cells ->
             update_unread state key cells.unread_revision;
             state.transcript_cells <-
               (key, Transcript_loaded cells)
               :: List.remove_assoc key state.transcript_cells;
             open_pending_transcript_if_ready state
         | Error _ ->
             state.transcript_cells <-
               (key, Transcript_failed)
               :: List.remove_assoc key state.transcript_cells;
             state.pending_transcript_open <- None;
             state.transcript_loading_frame_shown <- false;
             state.inline_error <-
               Some "Could not load transcript preview");
        request_frame state;
        Ok None
      end
  | Archive_event (backend_id, thread_id, result) ->
      handle_archive_result backend_id thread_id result;
      Ok None
  | Unarchive_event (thread_id, result) ->
      Ok (handle_unarchive_result thread_id result)

(* ---- entry points ---- *)

let local_picker_cwd_filter cwd_filter uses_remote_filesystem =
  if uses_remote_filesystem then None else cwd_filter

let picker_cwd_filter config_cwd show_all uses_remote_workspace
    remote_cwd_override =
  if show_all then None
  else if uses_remote_workspace then remote_cwd_override
  else Some config_cwd

let picker_provider_filter ~history_model_provider =
  match history_model_provider with
  | Some provider -> Surface.Match_default provider
  | None -> Surface.Any

let picker_runtime_keymap ~from_config =
  match from_config () with
  | Ok keymap -> Ok keymap
  | Error err -> Error ("invalid keymap configuration: " ^ err)

type backend_info = {
  info_backend_id : string;
  info_uses_remote_filesystem : bool;
  info_uses_remote_workspace : bool;
  info_remote_cwd_override : string option;
  info_is_cloud : bool;
  info_include_non_interactive : bool;
}

type launch_settings = {
  use_theme_colors : bool;
  copy_on_select : bool;
  copy_on_select_clear_selection : bool;
  mouse_scroll_speed : float;
  initial_density : Surface.session_list_density;
  codex_home : string;
}

let run_options_of backend cloud_backends settings show_all cwd_filter
    local_filter_cwd action launch_context provider_filter
    initial_page_mode =
  { Surface.backend_id = backend.info_backend_id; cloud_backends;
    use_theme_colors = settings.use_theme_colors;
    copy_on_select = settings.copy_on_select;
    copy_on_select_clear_selection =
      settings.copy_on_select_clear_selection;
    mouse_scroll_speed = settings.mouse_scroll_speed; show_all;
    filter_cwd = cwd_filter; local_filter_cwd; action; launch_context;
    provider_filter; initial_density = settings.initial_density;
    view_persistence = Some { Surface.codex_home = settings.codex_home };
    initial_page_mode }

let spawn_app_server_source backend ~pending_archives =
  let initial_mode =
    if backend.info_uses_remote_workspace then Page.Store_default
    else Page.State_db_only
  in
  (backend.info_backend_id, initial_mode, pending_archives)

let spawn_app_server_page_loaders backends =
  List.map
    (fun backend -> spawn_app_server_source backend ~pending_archives:0)
    backends

let spawn_app_server_page_loader backend =
  spawn_app_server_page_loaders [ backend ]

(* One source task: pending archives first (biased), then
   page/acknowledge/preview/transcript/archive/unarchive
   requests in order; shutdown at the end. *)
type source_request =
  | Source_page of Surface.page_load_request
  | Source_acknowledge of string * string
  | Source_preview of string
  | Source_transcript of string
  | Source_archive of string
  | Source_unarchive of string

let source_request_effect backend_id = function
  | Source_page request -> Load_page request
  | Source_acknowledge (thread_id, revision) ->
      Acknowledge (backend_id, thread_id, revision)
  | Source_preview thread_id -> Load_preview (backend_id, thread_id)
  | Source_transcript thread_id ->
      Load_transcript (backend_id, thread_id)
  | Source_archive thread_id -> Archive_request (backend_id, thread_id)
  | Source_unarchive thread_id ->
      Unarchive_request (backend_id, thread_id)

let load_app_server_page ~discover_threads ~row_of_thread =
  match discover_threads () with
  | Error err -> Error err
  | Ok (threads, read_states, next_cursor) ->
      let num_scanned_files = List.length threads in
      let rows, history_modes =
        List.fold_left
          (fun (rows, modes) thread ->
            match row_of_thread thread with
            | Some (row, thread_id, history_mode) ->
                (rows @ [ row ], modes @ [ (thread_id, history_mode) ])
            | None -> (rows, modes))
          ([], []) threads
      in
      Ok
        { rows; read_states; history_modes;
          next_cursor =
            Option.map (fun cursor -> Page.App_server cursor)
              next_cursor;
          num_scanned_files; reached_scan_cap = false }

let run_session_picker_with_loader options ~run_event_loop =
  let result = run_event_loop options in
  (result, [ Drop_loader_task ])

let run_session_picker_event_loop state options ~now ~screen_size
    ~list_height ~list_width ~row_height ~events =
  let effects = ref [] in
  (match options.Surface.local_filter_cwd with
   | Some cwd -> effects := Spawn_repo_filter_check cwd :: !effects
   | None -> ());
  effects := Enter_alt_screen :: !effects;
  state.cloud_backends <- options.Surface.cloud_backends;
  state.filter_mode <-
    Surface.from_show_all options.Surface.show_all
      options.Surface.filter_cwd;
  state.filter_cwd <- options.Surface.filter_cwd;
  state.local_filter_cwd <- options.Surface.local_filter_cwd;
  state.use_theme_colors <- options.Surface.use_theme_colors;
  state.copy_on_select <- options.Surface.copy_on_select;
  state.mouse_scroll_speed <- options.Surface.mouse_scroll_speed;
  state.density <- options.Surface.initial_density;
  state.view_persistence <- options.Surface.view_persistence;
  state.launch_context <- options.Surface.launch_context;
  state.initial_page_mode <- options.Surface.initial_page_mode;
  state.action <- options.Surface.action;
  start_initial_load state ~now;
  request_frame state;
  (match screen_size with
   | Some _ ->
       update_viewport state list_height list_width ~row_height;
       ensure_minimum_rows_for_view state list_height ~row_height
         ~scroll_percent:(fun _ -> 0)
   | None -> ());
  effects := !effects @ [ Draw_picker ];
  if options.Surface.launch_context = Surface.Startup then
    effects := !effects @ [ Discard_pending_input ];
  (* Event stream: tui / background / repo-filter arms;
     exhaustion falls back to StartFresh. *)
  let rec loop = function
    | [] -> Surface.Start_fresh
    | event :: rest -> (
        match event state with
        | Some selection -> selection
        | None -> loop rest)
  in
  let selection = loop events in
  (selection, !effects @ [ Leave_alt_screen ])

let run_resume_picker_with_launch_context backends filter_owner cwd
    show_all settings launch_context ~run_with_loader =
  let has_multiple_backends = List.length backends > 1 in
  match
    List.find_opt
      (fun backend -> backend.info_backend_id = filter_owner)
      backends
  with
  | None ->
      Error
        "filter owner must belong to the resume picker's nonempty \
         backend set"
  | Some backend ->
      let cwd_filter =
        picker_cwd_filter cwd false backend.info_uses_remote_workspace
          backend.info_remote_cwd_override
      in
      let local_filter_cwd =
        local_picker_cwd_filter cwd_filter
          backend.info_uses_remote_filesystem
      in
      let cloud_backends =
        backends
        |> List.filter (fun b -> b.info_is_cloud)
        |> List.map (fun b -> b.info_backend_id)
      in
      let options =
        run_options_of backend cloud_backends settings show_all
          cwd_filter local_filter_cwd Surface.Resume_action
          launch_context Surface.All_providers
          (if backend.info_uses_remote_workspace || has_multiple_backends
           then Page.Store_default
           else Page.State_db_only)
      in
      Ok (run_with_loader options (spawn_app_server_page_loaders backends))

let run_resume_picker_with_app_servers backends displayed_owner cwd
    show_all settings ~run_with_loader =
  run_resume_picker_with_launch_context backends displayed_owner cwd
    show_all settings Surface.Startup ~run_with_loader

let run_resume_picker_from_existing_session_with_app_servers backends
    displayed_owner config_cwd host_cwd current_thread_id settings
    ~run_with_loader =
  (* Directory filters use the host project even when the
     displayed thread belongs to Cloud. *)
  let filter_owner, cwd =
    match host_cwd with
    | Some cwd -> (
        match
          List.find_opt
            (fun backend -> not backend.info_uses_remote_filesystem)
            backends
        with
        | Some local -> (local.info_backend_id, cwd)
        | None -> (displayed_owner, config_cwd))
    | None -> (displayed_owner, config_cwd)
  in
  run_resume_picker_with_launch_context backends filter_owner cwd false
    settings
    (Surface.Existing_session
       (Option.map (fun id -> (displayed_owner, id)) current_thread_id))
    ~run_with_loader

let run_fork_picker_with_app_server backend cwd show_all settings
    ~provider_filter ~run_with_loader =
  let cwd_filter =
    picker_cwd_filter cwd false backend.info_uses_remote_workspace
      backend.info_remote_cwd_override
  in
  let local_filter_cwd =
    local_picker_cwd_filter cwd_filter
      backend.info_uses_remote_filesystem
  in
  let cloud_backends =
    if backend.info_is_cloud then [ backend.info_backend_id ] else []
  in
  let options =
    run_options_of backend cloud_backends settings show_all cwd_filter
      local_filter_cwd Surface.Fork_action Surface.Startup
      provider_filter
      (if backend.info_uses_remote_workspace then Page.Store_default
       else Page.State_db_only)
  in
  run_with_loader options (spawn_app_server_page_loader backend)
