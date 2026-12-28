(* App sidebar orchestration, round 21:
   app/sidebar.rs (965) + sidebar_visibility.rs (258)
   + sidebar_close.rs (423) + sidebar_model_documents.rs
   (68) semantics.  Transcription only (hard rule until
   2026-12-24 07:36 CST; no network/login/debug).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor/
   selection, tui_dialog picker, permission.ml hybrid
   Once/Always/Reject confirmation shape (close/archive
   popup interaction), tui_util width/grapheme.  ococ
   has no per-parent sidebar pane/link history/model
   document queue; new-written codex surface, reusing
   codex_sidebar_chooser_tabstrip chooser/tab shapes.  Estimate: 0
   lines moved.  Approximations: ThreadId/Uuid/BackendId
   as strings, PaneMotion fraction injected, async
   app-server calls as effect plans, Style as tags. *)
module B = Codex_sidebar_chooser_tabstrip

let opt_filter f = function Some x when f x -> Some x | _ -> None
let filteri f l =
  let rec go i = function
    | [] -> [] | x :: r -> if f i x then x :: go (i+1) r else go (i+1) r
  in go 0 l


type content =
  | Chooser
  | Chat of string
  | Document of string
  | Subagents

type pane_focus = Main | Sidebar

let content_tab = function
  | Chooser -> None
  | Chat id -> Some (B.Chat id)
  | Document id -> Some (B.Document id)
  | Subagents -> Some B.Subagents

type creation_state =
  | Creation_waiting of { request : string; started_ms : int }
  | Creation_failed of { message : string; cleanup : string option }

type side_creation = {
  saved_pending : bool;
  owner : string;
  creation : creation_state;
  has_message : bool;
}

let creation_request c =
  match c.creation with
  | Creation_waiting { request; _ } -> Some request
  | Creation_failed _ -> None

type chooser_selection =
  | Sel_agent of string
  | Sel_new
  | Sel_chat of string
  | Sel_retry
  | Sel_file of int

(* LinkOrigin: closed sidebar has no focus, may still
   have a hidden tab; agent links share one tab, retain
   reader identity across replacements. *)
type link_origin = {
  origin_content : content option;
  origin_focus : pane_focus option;
  zoomed_thread : string option;
  origin_agent : string option;
  has_reading : bool;
}

type link = Link_document of string | Link_agent of string

type close_confirmation = {
  close_target : string;
  close_message : string;
  confirm : bool;
}

type opening = {
  opening_target_child : string;
  opening_target_parent : string;
  opening_backend : string;
  scrollback_origin : string option;
  opening_state : B.open_state;
}

type document_stub = {
  doc_id : string;
  doc_path : string;
  doc_is_diff : bool;
  doc_backend : string;
}

type pane = {
  content : content;
  focus : pane_focus option;
  hidden : bool;
  tabs : B.sidebar_tab list;
  visits : B.sidebar_tab list;
  choices : B.side_chat list;
  choice : int;
  chooser_scroll : B.chooser_scroll;
  showing_file_path : bool;
  file_path_scroll : int;
  tabs_revision : int;
  link_history : link_origin list;
  discovery : B.discovery;
  opening : opening option;
  creation : side_creation option;
  close : close_confirmation option;
  agents_detail : string option;
  agents_rows : B.agent_row list;
  documents : document_stub list;
  opened_files : string list;
  files_present : bool;
  files_scan : bool;
  files_cwd : string option;
  file_preview_unavailable : string option;
  latest_prompts : (string * string) list;
  focus_document_request : string option;
  desktop_click_pending : bool;
  pending_link : bool;
  closing_chats : string list;
  motion_fraction : float;
}

let pane_default =
  { content = Chooser; focus = None; hidden = false;
    tabs = []; visits = []; choices = []; choice = 0;
    chooser_scroll = B.scroll_default;
    showing_file_path = false; file_path_scroll = 0;
    tabs_revision = 0; link_history = [];
    discovery = B.Idle; opening = None; creation = None;
    close = None; agents_detail = None; agents_rows = [];
    documents = []; opened_files = [];
    files_present = false; files_scan = false;
    files_cwd = None; file_preview_unavailable = None;
    latest_prompts = []; focus_document_request = None;
    desktop_click_pending = false; pending_link = false;
    closing_chats = []; motion_fraction = 0.0 }

type effect =
  | Schedule_frame
  | Cancel_hidden_document_primary of bool
  | Clear_desktop_click
  | Clear_focus_document_request
  | Clear_pending_link
  | Cancel_files_scan
  | Refresh_visible_snapshot
  | Refresh_sidebar_files of string
  | Activate_tab of B.sidebar_tab
  | Open_sidebar_agent of string
  | Focus_parent_after_agent_replay of string * string
  | Add_error of string
  | Add_info of string
  | Start_side of string
  | Discard_side_thread of string
  | Restore_side_user_message
  | Dispatch_side_command
  | Guard_activation_key

let visible_content p =
  match p.focus with Some _ -> Some p.content | None -> None

let hidden_content p =
  if p.hidden && p.focus = None then Some p.content else None

let sidebar_is_hidden p = hidden_content p <> None
let can_hide p = p.focus <> None || p.focus_document_request <> None
let has_content p c =
  match content_tab c with
  | None -> true
  | Some tab -> List.mem tab p.tabs

let chat_tabs_of p : B.chat_tabs =
  { B.discovery = p.discovery;
    opening_child =
      Option.map (fun o -> o.opening_target_child) p.opening;
    opening_state =
      Option.map (fun o -> o.opening_state) p.opening;
    ids = p.tabs; choices = p.choices;
    agents = p.agents_rows;
    agent_title =
      Option.bind p.agents_detail (fun id ->
          Option.map (fun (a : B.agent_row) -> a.B.agent_name)
            (List.find_opt
               (fun (a : B.agent_row) -> a.B.agent_id = id)
               p.agents_rows));
    latest_prompts = p.latest_prompts;
    selected =
      (match List.rev p.visits with x :: _ -> Some x | [] -> None);
    files = [];
    files_loading = p.files_scan;
    file_preview_unavailable = p.file_preview_unavailable }

let visit p tab =
  { p with
    visits =
      List.filter (fun t -> t <> tab) p.visits @ [ tab ] }

let recent_tab p excluding =
  List.find_opt (fun t -> Some t <> excluding)
    (List.rev p.visits)

let selected_chat p =
  List.find_map
    (function B.Chat id -> Some id | _ -> None)
    (List.rev p.visits)

let adjacent_tab p step =
  match recent_tab p None with
  | None ->
      if step < 0 then
        (match List.rev p.tabs with x :: _ -> Some x | [] -> None)
      else (match p.tabs with x :: _ -> Some x | [] -> None)
  | Some selected ->
      let rec index i = function
        | [] -> None
        | t :: rest -> if t = selected then Some i else index (i + 1) rest
      in
      (match index 0 p.tabs with
       | None -> None
       | Some i ->
           let n = List.length p.tabs in
           if n = 0 then None
           else
             let next = ((i + step) mod n + n) mod n in
             List.nth_opt p.tabs next)

let reset_choice p =
  let tabs = chat_tabs_of p in
  let choice =
    match Option.bind (selected_chat p) (B.choice_index tabs) with
    | Some i -> i
    | None -> if p.choices = [] then 0 else 1
  in
  { p with showing_file_path = false;
           chooser_scroll = B.scroll_default; choice }

let restore_choice p selection =
  let tabs = chat_tabs_of p in
  let index =
    match selection with
    | Sel_new -> Some 0
    | Sel_chat id -> B.choice_index tabs id
    | Sel_agent id ->
        opt_filter
          (fun i -> not (B.agent_is_disabled tabs i))
          (B.agent_index tabs id)
    | Sel_file offset ->
        let i = B.file_start tabs + offset in
        if B.file_at tabs i <> None then Some i else None
    | Sel_retry ->
        let i = List.length p.choices + 1 in
        if B.retry_row tabs i then Some i else None
  in
  match index with
  | Some i -> { p with choice = i }
  | None -> reset_choice p

let input_choice p =
  let tabs = chat_tabs_of p in
  match B.choice_at_index tabs p.choice with
  | Some id -> Sel_chat id
  | None ->
      if B.retry_row tabs p.choice then Sel_retry
      else
        (match B.file_offset tabs p.choice with
         | Some offset -> Sel_file offset
         | None ->
             (match B.agent_at tabs p.choice with
              | Some a -> Sel_agent a.B.agent_id
              | None -> Sel_new))

type input_state = {
  revision : int;
  selected_tab : B.sidebar_tab option;
  state_choice : chooser_selection;
  state_scroll : B.chooser_scroll;
  state_content : content;
  state_focus : pane_focus option;
  state_showing_file_path : bool;
  state_file_path_scroll : int;
  directory_state : (int * B.chooser_scroll * string) option;
}

let input_state ?directory p =
  { revision = p.tabs_revision;
    selected_tab = (chat_tabs_of p).B.selected;
    state_choice = input_choice p;
    state_scroll = p.chooser_scroll;
    state_content = p.content; state_focus = p.focus;
    state_showing_file_path = p.showing_file_path;
    state_file_path_scroll = p.file_path_scroll;
    directory_state = directory }

let add_document_tab p id =
  let tab = B.Document id in
  if List.mem tab p.tabs then p
  else { p with tabs = p.tabs @ [ tab ];
                tabs_revision = p.tabs_revision + 1 }

let add_tab p id =
  let tab = B.Chat id in
  if List.mem tab p.tabs then p
  else
    let p =
      if B.choice_index (chat_tabs_of p) id = None then
        let selection = input_choice p in
        restore_choice
          { p with choices =
              p.choices
              @ [ { B.chat_id = id; chat_name = None;
                    preview = "" } ] }
          selection
      else p
    in
    { p with tabs = p.tabs @ [ tab ];
             tabs_revision = p.tabs_revision + 1 }

let visit_chat p id =
  { (visit (add_tab p id) (B.Chat id)) with opening = None }

(* restore_content: display existing surface without
   discarding link origins.  show clears history when
   content changes (manual switch). *)
let restore_content p content focus =
  let resume_chooser = p.hidden && p.content = Chooser in
  let changed = p.content <> content in
  let effects =
    (if changed then [ Cancel_hidden_document_primary false ]
     else [])
    @ [ Clear_desktop_click; Clear_focus_document_request;
        Clear_pending_link ]
  in
  let p =
    { p with hidden = false; desktop_click_pending = false;
             focus_document_request = None;
             pending_link = false;
             showing_file_path =
               if changed then false else p.showing_file_path }
  in
  let p =
    match content with
    | Chat id -> visit_chat p id
    | Chooser
      when (not resume_chooser)
           && (p.focus = None
               || (match p.content with Chat _ -> true | _ -> false)) ->
        reset_choice p
    | Document id -> visit (add_document_tab p id) (B.Document id)
    | Subagents ->
        let p =
          if List.mem B.Subagents p.tabs then p
          else { p with tabs = p.tabs @ [ B.Subagents ];
                        tabs_revision = p.tabs_revision + 1 }
        in
        visit p B.Subagents
    | Chooser -> p
  in
  let p =
    if content <> Chooser || focus = Main then
      { p with opening = None } else p
  in
  let p, effects =
    if content <> Chooser && p.files_present then
      ({ p with files_scan = false }, effects @ [ Cancel_files_scan ])
    else (p, effects)
  in
  ({ p with content; focus = Some focus }, effects)

let show p content focus =
  let p =
    if p.content <> content then { p with link_history = [] }
    else p
  in
  restore_content p content focus

let cancel_scrollback_cycle p =
  let discovery =
    match p.discovery with
    | B.Loading r -> B.Loading { r with cycle = false }
    | d -> d
  in
  let opening =
    match p.opening with
    | Some o when o.scrollback_origin <> None -> None
    | o -> o
  in
  { p with discovery; opening }

let clear_files p =
  if not p.files_present then p
  else
    let count = B.choice_count (chat_tabs_of p) in
    { p with files_present = false; files_scan = false;
             showing_file_path = false;
             choice = min p.choice (max 0 (count - 1));
             tabs_revision = p.tabs_revision + 1 }

let sync_agent_rows p rows =
  let reordered =
    List.map (fun (a : B.agent_row) -> a.B.agent_id) p.agents_rows
    <> List.map (fun (a : B.agent_row) -> a.B.agent_id) rows
  in
  let selection = input_choice p in
  let p = { p with agents_rows = rows } in
  if reordered || B.agent_is_disabled (chat_tabs_of p) p.choice
  then
    let p = restore_choice p selection in
    { p with tabs_revision = p.tabs_revision + 1 }
  else p

let set_discovery p discovery =
  let selection = input_choice p in
  let p = { p with discovery } in
  let p =
    if p.choices = []
       && (match discovery with B.Failed _ -> true | _ -> false)
       && selection = Sel_new
    then { p with choice = 1 }
    else restore_choice p selection
  in
  { p with tabs_revision = p.tabs_revision + 1 }

(* Returns cycle flag when a Loading discovery owned by
   [owner] (or any owner) was invalidated to Idle. *)
let invalidate_discovery p owner =
  match p.discovery with
  | B.Loading { backend_id; cycle; _ }
    when owner = None || owner = Some backend_id ->
      (set_discovery p B.Idle, Some cycle)
  | _ -> (p, None)

(* update_saved_chats: attached chats keep chooser order;
   a saved row swapped in place, missing attached chat
   re-inserted as bare id row. *)
let update_saved_chats p chats =
  let selection = input_choice p in
  let was_empty = p.choices = [] in
  let remaining = ref chats in
  let take id =
    match List.find_opt (fun c -> c.B.chat_id = id) !remaining with
    | Some c ->
        remaining :=
          List.filter (fun x -> x.B.chat_id <> id) !remaining;
        Some c
    | None -> None
  in
  let swapped =
    List.map
      (fun chat ->
        if not (List.mem (B.Chat chat.B.chat_id) p.tabs) then chat
        else
          match take chat.B.chat_id with
          | Some saved -> saved
          | None ->
              remaining := !remaining @ [ chat ];
              { B.chat_id = chat.B.chat_id; chat_name = None;
                preview = "" })
      p.choices
  in
  let chats' =
    (* upstream: chats vec after swaps, order of new vec *)
    let ids = List.map (fun c -> c.B.chat_id) chats in
    List.filter_map
      (fun id ->
        (match List.find_opt (fun c -> c.B.chat_id = id) swapped with
         | Some _ as x -> x
         | None -> List.find_opt (fun c -> c.B.chat_id = id) !remaining))
      ids
    @ List.filter
        (fun c -> not (List.mem c.B.chat_id ids)) !remaining
  in
  let reordered =
    List.map (fun c -> c.B.chat_id) p.choices
    <> List.map (fun c -> c.B.chat_id) chats'
  in
  let p = { p with choices = chats' } in
  if not reordered then p
  else
    let p = { p with tabs_revision = p.tabs_revision + 1 } in
    if selection = Sel_new && was_empty then reset_choice p
    else restore_choice p selection

let diff_tab p =
  List.find_map
    (fun d -> if d.doc_is_diff then Some d.doc_id else None)
    p.documents

let split_path_parts path =
  let parts = ref [] and cur = Buffer.create 16 in
  String.iter
    (fun c ->
      if c = '/' || c = '\\' then begin
        parts := Buffer.contents cur :: !parts;
        Buffer.clear cur
      end else Buffer.add_char cur c)
    path;
  parts := Buffer.contents cur :: !parts;
  !parts (* reversed: basename first, as rsplit *)

let take n l =
  let rec go n = function
    | [] -> [] | x :: r -> if n <= 0 then [] else x :: go (n - 1) r
  in go n l

(* document_label approximation: join reversed parts
   back with '/', truncate to width (ellipsis engine
   injected upstream via line_truncation). *)
let document_label parts width =
  let label = String.concat "/" (List.rev parts) in
  if String.length label <= width then label
  else if width <= 0 then ""
  else String.sub label 0 width

let document_title p id width =
  match List.find_opt (fun d -> d.doc_id = id) p.documents with
  | None -> ""
  | Some doc ->
      if doc.doc_is_diff then "Diff"
      else if doc.doc_path = "/" then "/"
      else
        let parts = split_path_parts doc.doc_path in
        let depth =
          List.fold_left
            (fun acc other ->
              if other.doc_is_diff || other.doc_path = doc.doc_path
              then acc
              else
                let oparts = split_path_parts other.doc_path in
                let rec common n = function
                  | x :: xs, y :: ys when x = y ->
                      common (n + 1) (xs, ys)
                  | _ -> n
                in
                max acc (common 0 (parts, oparts) + 1))
            1 p.documents
          |> min (List.length parts)
        in
        let label = document_label (take depth parts) width in
        let position did =
          let rec go i = function
            | [] -> None
            | B.Document x :: _ when x = did -> Some i
            | _ :: r -> go (i + 1) r
          in go 0 p.tabs
        in
        let index = ref 1 and collision = ref false in
        List.iter
          (fun other ->
            if other.doc_id <> id && not other.doc_is_diff then
              let oparts = take depth (split_path_parts other.doc_path) in
              if document_label oparts width = label then begin
                collision := true;
                if other.doc_path < doc.doc_path
                   || (other.doc_path = doc.doc_path
                       && position other.doc_id < position id)
                then incr index
              end)
          p.documents;
        if not !collision then label
        else
          let prefix = Printf.sprintf "%d:" !index in
          if String.length prefix > width then label
          else prefix
               ^ document_label (take depth parts)
                   (width - String.length prefix)

let hide p =
  ({ p with link_history = [];
            hidden = p.hidden || p.focus <> None;
            desktop_click_pending = false;
            focus_document_request = None;
            pending_link = false; opening = None;
            showing_file_path = false; files_scan = false;
            focus = None },
   [ Cancel_hidden_document_primary false ])

let dismiss p hidden_content_opt =
  let p, effects = hide p in
  ({ p with content = Option.value hidden_content_opt
                          ~default:Chooser;
            hidden = hidden_content_opt <> None;
            motion_fraction = 0.0 }, effects)

let remove_document p id =
  let is_diff =
    List.exists (fun d -> d.doc_id = id && d.doc_is_diff)
      p.documents
  in
  let tab = B.Document id in
  let p =
    { p with documents =
        List.filter (fun d -> d.doc_id <> id) p.documents;
             tabs = List.filter (fun t -> t <> tab) p.tabs;
             visits = List.filter (fun t -> t <> tab) p.visits;
             tabs_revision = p.tabs_revision + 1 }
  in
  if is_diff && p.content = Document id then dismiss p None
  else (p, [])

let close_agents p =
  let p =
    { p with agents_detail = None;
             tabs = List.filter (fun t -> t <> B.Subagents) p.tabs;
             visits =
               List.filter (fun t -> t <> B.Subagents) p.visits;
             tabs_revision = p.tabs_revision + 1 }
  in
  (p, visible_content p = Some Subagents)

let select_chat p id fullscreen =
  if fullscreen then fst (show p (Chat id) Sidebar)
  else visit_chat p id

let chat_ready p child =
  let p = { p with creation = None } in
  let p =
    if List.mem (B.Chat child) p.tabs then p
    else
      let p = add_tab p child in
      (* background fork must not replace selection *)
      { p with visits =
          B.Chat child
          :: List.filter (fun t -> t <> B.Chat child) p.visits }
  in
  if p.content = Chooser then
    match selected_chat p with
    | Some selected -> { p with content = Chat selected }
    | None -> p
  else p

type storage = Temporary | Attached

let remove_choice p id =
  let p =
    match p.opening with
    | Some o when o.opening_target_child = id ->
        { p with opening = None }
    | _ -> p
  in
  match B.choice_index (chat_tabs_of p) id with
  | None -> p
  | Some index ->
      let selection = input_choice p in
      let choices =
        filteri (fun i _ -> i <> index - 1) p.choices
      in
      let p = { p with choices } in
      let p =
        if selection = Sel_chat id then
          { p with choice =
              min index
                (max 0 (B.choice_count (chat_tabs_of p) - 1)) }
        else restore_choice p selection
      in
      { p with tabs_revision = p.tabs_revision + 1 }

let remove_chat p id storage =
  if not (List.mem (B.Chat id) p.tabs) then (p, [])
  else
    let p =
      { p with close =
          (match p.close with
           | Some c when c.close_target = id -> None
           | c -> c);
               tabs =
                 List.filter (fun t -> t <> B.Chat id) p.tabs;
               tabs_revision = p.tabs_revision + 1;
               visits =
                 List.filter (fun t -> t <> B.Chat id) p.visits }
    in
    let p =
      if storage = Temporary then remove_choice p id else p
    in
    if p.content <> Chat id then (p, [])
    else
      match recent_tab p None with
      | Some (B.Chat child) -> ({ p with content = Chat child }, [])
      | Some B.Subagents -> ({ p with content = Subagents }, [])
      | Some (B.Document doc) ->
          ({ p with content = Document doc }, [])
      | None ->
          let p, effects = hide p in
          ({ p with content = Chooser; motion_fraction = 0.0 },
           effects)

(* ---- App-level focus / parent decisions ---- *)

let sidebar_parent ~active_side_parent ~docked_parent
    ~displayed =
  match active_side_parent with
  | Some _ as x -> x
  | None ->
      (match docked_parent with
       | Some _ as x -> x
       | None -> displayed)

let chooser_focus p =
  opt_filter (fun _ -> p.content = Chooser) p.focus

let panel_focus p =
  opt_filter
    (fun _ ->
      not
        ((match p.content with Chat _ -> true | _ -> false)
         || (p.content = Subagents && p.agents_detail <> None)))
    p.focus

let sidebar_has_focus ~active_side_parent ~docked_agent
    ~displayed p =
  active_side_parent <> None
  || (match docked_agent with
      | Some (_, agent) -> displayed = Some agent
      | None -> false)
  || panel_focus p = Some Sidebar

let focused_pane ~has_focus =
  if has_focus then Sidebar else Main

let min_split_width = 100 (* side_pane::MIN_SPLIT_WIDTH *)
let pane_gap = 1 (* side_pane::GAP *)

let chooser_area ~has_chooser_focus ~panel_area ~split_sidebar
    ~screen =
  if not has_chooser_focus then None
  else
    match panel_area with
    | Some _ as a -> a
    | None ->
        (match split_sidebar with
         | Some _ as a -> a
         | None ->
             let (w, _) = screen in
             if w < min_split_width then Some screen else None)

type layout =
  | Panel of { main : B.rect; sidebar : B.rect; layout_focus : pane_focus }
  | Chat_layout of { divider : int; focused : B.rect;
                     tab_strip : B.rect }

let divider_area = function
  | Panel { main; _ } ->
      if main.B.width = 0 || main.B.height = 0 then None
      else Some (B.rect (B.rect_right main) main.B.y pane_gap
                   main.B.height)
  | Chat_layout { divider; focused; tab_strip } ->
      let y = min focused.B.y tab_strip.B.y in
      let bottom =
        max (B.rect_bottom focused) (B.rect_bottom tab_strip)
      in
      let width =
        max (B.rect_right focused) (B.rect_right tab_strip)
        - min focused.B.x tab_strip.B.x
      in
      if width = 0 || bottom - y = 0 then None
      else Some (B.rect divider y pane_gap (bottom - y))

(* paint_layout gate: zoomed only document panel allowed;
   motion stepped once/frame by caller (fraction here). *)
let paint_layout_allowed ~zoomed ~zoomed_document
    ~side_retention ~caller_inset =
  ((not zoomed) || zoomed_document) && side_retention
  && not caller_inset

let paint_animate ~allowed ~width ~animations ~pane_resize
    ~divider_drag =
  allowed && width >= min_split_width && animations
  && not pane_resize && not divider_drag

let paint_layout_decision ~allowed ~open_ ~fraction =
  if (not allowed) || ((not open_) && fraction = 0.0)
  then `No_layout else `Layout

let content_layout_kind ~content ~docked ~chooser_available
    ~focus ~completion_can_yield =
  match content with
  | Subagents when docked -> `Chat_pair
  | Chooser | Document _ | Subagents ->
      if chooser_available
         && (focus = Main || completion_can_yield)
      then `Panel else `None
  | Chat _ -> `Chat_pair

(* ---- visibility: follow / return link ---- *)

let follow_origin p ~visible ~agent ~zoomed ~link =
  let content =
    match visible with
    | Some _ as c -> c
    | None -> hidden_content p
  in
  { origin_content = content;
    origin_focus =
      Option.map (fun _ -> focused_pane ~has_focus:true) visible;
    zoomed_thread = zoomed;
    origin_agent =
      opt_filter
        (fun id ->
          content = Some Subagents
          && not (match link with
                  | Link_agent next -> next = id
                  | Link_document _ -> false))
        agent;
    has_reading = false }

let link_destination = function
  | Link_document id -> Document id
  | Link_agent _ -> Subagents

(* After destination activation: success + visible +
   changed retains history minus duplicate return points;
   failure pops origin, restoring pending reading. *)
let follow_link_settle ~history ~result_ok ~visible_after
    ~destination ~visible_before ~agent_after ~agent_before
    ~link ~has_content =
  if result_ok && visible_after = Some destination
     && (visible_before <> Some destination
         || agent_after <> agent_before)
  then
    (List.filter
       (fun entry ->
         match entry.origin_agent with
         | Some agent ->
             not (match link with
                  | Link_agent id -> id = agent
                  | Link_document _ -> false)
         | None ->
             entry.origin_focus = None
             || (match entry.origin_content with
                 | Some c -> c <> destination && has_content c
                 | None -> false))
       history,
     `Kept)
  else
    match List.rev history with
    | entry :: rest_rev ->
        (List.rev rest_rev,
         if entry.has_reading then `Restore_pending_reading
         else `Popped)
    | [] -> ([], `Popped)

type return_step =
  | Return_skip
  | Return_dismiss of content option
  | Return_restore of content * pane_focus
  | Return_exhausted

let return_link_step p origin ~closing_focus
    ~agent_confirmed =
  match origin.origin_agent with
  | Some _ when not agent_confirmed -> Return_skip
  | _ ->
      let content =
        opt_filter (has_content p) origin.origin_content
      in
      (match origin.origin_focus with
       | None -> Return_dismiss content
       | Some focus ->
           (match content with
            | None -> Return_skip
            | Some c ->
                let focus =
                  match focus with
                  | Main -> Main
                  | Sidebar -> closing_focus
                in
                Return_restore (c, focus)))

let return_zoomed origin focus =
  opt_filter (fun _ -> origin.origin_focus = Some focus)
    origin.zoomed_thread

(* hide_sidebar / restore_sidebar decisions *)
let hide_sidebar_decision p ~panel_focus_v ~has_focus =
  if panel_focus_v = None && has_focus then `Hide_focused_side_pane
  else if can_hide p then `Hide_pane
  else `Noop

let restore_sidebar_decision p =
  let content =
    match hidden_content p with
    | Some _ as c -> c
    | None -> visible_content p
  in
  match Option.bind content content_tab with
  | Some tab when List.mem tab p.tabs ->
      if tab = B.Subagents && p.agents_detail = None
      then `Show_subagents_sidebar
      else `Activate tab
  | _ -> `Open_tabs

let restore_agent_mismatch ~tab ~detail ~displayed ~hidden =
  tab = B.Subagents
  && (match detail with
      | Some agent -> displayed <> Some agent
      | None -> false)
  && hidden

(* ---- model documents queue gate ---- *)

type model_gate = {
  displayed : string option;
  chat_thread : string option;
  zoomed : string option;
  width : int;
  supports_previews : bool;
  preview_available : bool;
  has_active_view : bool;
  divider_drag : bool;
  pane_resize : bool;
  panel_is_sidebar : bool;
  close_pending : bool;
  focus_doc_pending : bool;
  pending_link : bool;
}

let model_document_can_start g =
  match g.displayed with
  | None -> false
  | Some source ->
      g.chat_thread = Some source
      && g.zoomed <> Some source
      && g.width >= min_split_width
      && g.supports_previews && g.preview_available
      && not g.has_active_view && not g.divider_drag
      && not g.pane_resize && not g.panel_is_sidebar
      && not g.close_pending && not g.focus_doc_pending
      && not g.pending_link

let model_document_show ~parent_is_source ~visible
    ~docked_agent =
  parent_is_source
  && (match visible with Some (Chat _) -> false | _ -> true)
  && docked_agent = None

(* ---- close / archive ---- *)

type removal_action = Close_tab | Archive

let removal_losses ~running_turn ~unsent_input ~storage
    ~action =
  (if running_turn then [ "stop the running turn" ] else [])
  @ (if unsent_input then [ "discard unsent input" ] else [])
  @ (match storage, action with
     | Temporary, _ -> [ "lose this temporary chat’s history" ]
     | Attached, Archive -> [ "remove it from Side chats" ]
     | Attached, Close_tab -> [])

let archive_message losses =
  Printf.sprintf "This will %s." (String.concat " and " losses)

let close_message losses title_truncated =
  Printf.sprintf "This will %s. Close “%s”?"
    (String.concat " and " losses) title_truncated

let close_title ~label ~ordinal =
  match label with
  | Some s -> s
  | None -> Printf.sprintf "Side chat %d" (ordinal + 1)

let close_title_max_width = 24
let close_accept_label = " Close "
let close_cancel_label = " Cancel "
let close_resize_label = "Resize to review · Esc to cancel"
let close_footer_hints =
  [ ("←/→", "choose"); ("Enter", "select"); ("Esc", "cancel") ]

(* Confirmation paint geometry: Clear, margin x=1,
   buttons 8 wide cancel at body.x, accept at +10,
   footer at offset+2. *)
let confirmation_geometry ~area:(area : B.rect) ~message_lines =
  if area.B.width < 3 || area.B.height < 3 then `Too_small
  else
    let body_width = area.B.width - 2 in
    let offset = message_lines + 2 in
    if body_width < 10 + String.length close_accept_label
       || offset >= area.B.height
    then `Resize
    else
      let y = area.B.y + offset in
      `Buttons
        (B.rect (area.B.x + 1) y 8 1,
         B.rect (area.B.x + 1 + 10) y
           (String.length close_accept_label) 1,
         offset + 2)

type close_event =
  | Close_toggle
  | Close_cancel
  | Close_accept of bool
  | Close_consumed
  | Close_unhandled

let close_key_decision ~confirm ~code ~buttons_empty =
  match code with
  | "Tab" | "Left" | "Right" -> Close_toggle
  | "Esc" -> Close_cancel
  | "Enter" when buttons_empty -> Close_consumed
  | "Enter" -> Close_accept confirm
  | _ -> Close_consumed

let close_execute_destination ~action ~recent ~parent
    ~agents_detail =
  let next =
    match action with
    | Close_tab ->
        Option.value recent ~default:(B.Chat parent)
    | Archive -> B.Chat parent
  in
  let destination_thread =
    match next with
    | B.Chat id -> Some id
    | B.Document _ -> Some parent
    | B.Subagents -> agents_detail
  in
  (next, destination_thread)

let close_action_effective ~storage ~action =
  if storage = Temporary then Close_tab else action

let close_error_message ~action ~target ~error =
  match action with
  | Archive ->
      Printf.sprintf "Failed to archive side conversation %s: %s"
        target error
  | Close_tab ->
      Printf.sprintf "Failed to close side conversation %s: %s"
        target error

let interrupt_error_message ~target ~error =
  Printf.sprintf "Failed to interrupt side conversation %s: %s"
    target error

type side_notification =
  | Thread_archived | Thread_deleted | Thread_unarchived
  | Thread_name_updated | Other_notification

let observe_notification_decision ~notification ~has_side
    ~displayed ~owner_matches =
  match notification with
  | Thread_name_updated ->
      if has_side && (displayed || owner_matches)
      then `Cancel_title_generation else `Ignore
  | Thread_archived | Thread_deleted -> `Removed
  | Thread_unarchived -> `Unremoved
  | Other_notification -> `Ignore

(* ---- discovery invalidation / prompts / titles ---- *)

let invalidate_discovery_restart ~cycle_opt ~is_displayed_parent
    ~visible =
  match cycle_opt with
  | Some cycle
    when is_displayed_parent
         && (cycle || visible = Some Chooser) -> Some cycle
  | _ -> None

let side_creation_pending panes owner =
  List.exists
    (fun p ->
      match p.creation with
      | Some c -> c.owner = owner && creation_request c <> None
      | None -> false)
    panes

type defer_kind =
  | Ephemeral_thread_started of string
  | Mcp_status of string option
  | Defer_other

let defer_side_startup ~kind ~backend_is_selected
    ~owns_thread ~creation_pending =
  let id =
    match kind with
    | Ephemeral_thread_started id -> Some id
    | Mcp_status id -> id
    | Defer_other -> None
  in
  id <> None
  && ((not backend_is_selected) || not owns_thread)
  && creation_pending

let track_title_decision ~name ~preview_empty ~prompt_preview =
  match name with
  | Some _ -> `Set_name
  | None ->
      if preview_empty && prompt_preview <> None
      then `Set_preview else `Ignore

let r21_sidebar_pins =
  [ ("content tab chooser", content_tab Chooser = None);
    ("min split", min_split_width = 100);
    ("gap", pane_gap = 1);
    ("losses archive",
     removal_losses ~running_turn:true ~unsent_input:false
       ~storage:Attached ~action:Archive
     = [ "stop the running turn"; "remove it from Side chats" ]);
    ("adjacent wrap",
     adjacent_tab
       { pane_default with tabs = [ B.Chat "a"; B.Subagents ];
                           visits = [ B.Subagents ] } 1
     = Some (B.Chat "a"));
    ("document title diff",
     document_title
       { pane_default with documents =
           [ { doc_id = "d"; doc_path = "/x"; doc_is_diff = true;
               doc_backend = "b" } ] } "d" 20 = "Diff") ]

let sidebar_orchestration_pins_hold =
  List.for_all snd r21_sidebar_pins
