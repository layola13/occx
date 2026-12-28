(* Sidebar chooser / tab strip / file list, round 20:
   sidebar_chooser.rs (+ file_list.rs) and
   sidebar_tab_strip.rs semantics.
   Transcription only (hard rule).  ococ reuse
   (header-named, no dune dep): mini/mini_live
   loop+footer+scrollback, tui_notty paint/events/
   mouse, tui_input editor/selection, tui_dialog
   picker (list navigation shape), permission.ml
   hybrid popup, tui_util width/grapheme.  ococ has
   no sidebar chooser/tab strip; new-written codex
   surface.  Estimate: 0 lines moved.  Registered
   approximations: ratatui Style as tags, ThreadId/
   Uuid as strings, keymap hints injected as labels,
   textwrap FirstFit/NoHyphenation approximated by
   separator-preserving greedy wrap. *)

type rect = { x : int; y : int; width : int; height : int }

let rect x y width height = { x; y; width; height }
let rect_right (r : rect) = r.x + r.width
let rect_bottom (r : rect) = r.y + r.height
let rect_contains r (px, py) =
  px >= r.x && px < rect_right r && py >= r.y
  && py < rect_bottom r

(* ---- sidebar_tab_strip.rs ---- *)

type sidebar_tab =
  | Chat of string (* ThreadId *)
  | Document of string (* Uuid *)
  | Subagents

let tab_gap = 1
let close_width = 3
let min_tab_width = 12
let max_tab_width = 22

type tab_state = Absent | Active | Inactive

type 'id tab_target =
  | Tab of 'id
  | Close of 'id
  | Overflow of { tab : 'id; glyph : string }
  | Add
  | Hide

let selected_index ids selected =
  let rec go i = function
    | [] -> None
    | id :: rest ->
        if Some id = selected then Some i else go (i + 1) rest
  in
  go 0 ids

(* strip_targets: reserve add/hide at right (each up to
   3), keep selected visible, 1-column noninteractive
   gap, overflow gutters of 2 when overflowing and
   available >= 7, spare space widens tabs by up to
   CLOSE_WIDTH-1 without reducing count. *)
let strip_targets ids selected (area : rect) =
  let width = max 0 (area.width - 1) in
  let hide = min width 3 in
  let plus = min (width - hide) 3 in
  let available = width - plus - hide in
  let height = min area.height 1 in
  let mk offset w = rect (area.x + offset) area.y w height in
  let ids_arr = Array.of_list ids in
  let n = Array.length ids_arr in
  let targets = ref [] in
  let push t = targets := t :: !targets in
  if available > 0 && n > 0 then begin
    let preferred =
      max min_tab_width
        (min max_tab_width (area.width / 4))
    in
    let stride = preferred + tab_gap in
    let overflow =
      n > max 1 ((available + tab_gap) / stride)
    in
    let gutter = if overflow && available >= 7 then 2 else 0 in
    let space = available - (2 * gutter) in
    let w0 = min space preferred in
    let count =
      min ((space + tab_gap) / (w0 + tab_gap)) n
    in
    let room_per_tab = ((space + tab_gap) / count) - tab_gap in
    let w = min (w0 + close_width - 1) room_per_tab in
    let start =
      match selected_index ids selected with
      | None -> 0
      | Some index -> max 0 (index + 1 - count)
    in
    let stop = start + count in
    if gutter > 0 && start > 0 then
      push (Overflow { tab = ids_arr.(start - 1); glyph = "‹" },
            mk 0 1);
    let x = ref gutter in
    for i = start to stop - 1 do
      let id = ids_arr.(i) in
      let close = if w > close_width then close_width else 0 in
      let label = w - close in
      push (Tab id, mk !x label);
      if close > 0 then push (Close id, mk (!x + label) close);
      x := !x + w + tab_gap
    done;
    if gutter > 0 && stop < n then
      push (Overflow { tab = ids_arr.(stop); glyph = "›" },
            mk (available - 1) 1)
  end;
  if plus > 0 then push (Add, mk available plus);
  if hide > 0 then push (Hide, mk (available + plus) hide);
  List.rev !targets

(* Style plan tags for render: selected Active ->
   selection not-underlined; Inactive -> quiet
   workspace; Absent -> secondary on Reset, not
   underlined/reversed; rest = Absent patched with
   user-message style, fg made readable on bg; hover
   over Absent fg Reset; selected Inactive = hover
   bold; selected Absent = rest.  Close glyph " × ",
   add "+", hide "›"; controls padded " g " at
   width >= 3 else bare glyph. *)
type style_tag =
  | Selection
  | Quiet_workspace
  | Secondary_reset
  | Rest
  | Hover
  | Hover_bold
  | Hover_of of style_tag

let tab_base_style = function
  | Active -> Selection
  | Inactive -> Quiet_workspace
  | Absent -> Secondary_reset

let selected_style = function
  | Active -> Selection
  | Inactive -> Hover_bold
  | Absent -> Rest

let tab_style ~is_selected ~selected_state ~hovered =
  match (is_selected && selected_state <> Absent, hovered) with
  | true, true -> Hover_of (selected_style selected_state)
  | true, false -> selected_style selected_state
  | false, true -> Hover
  | false, false -> Rest

let add_style ~hovered ~add_state =
  match (hovered, add_state) with
  | true, Active -> Hover_of Selection
  | true, (Inactive | Absent) -> Hover
  | false, _ -> tab_base_style add_state

let close_glyph = " × "
let control_text glyph width =
  if width >= 3 then " " ^ glyph ^ " " else glyph

(* ---- sidebar_chooser.rs ---- *)

let wide_width = 58
let first_choice_row = 4
let chooser_body_start = 1

let body_row (area : rect) y =
  rect (area.x + 1) y (max 0 (area.width - 3)) 1

let resize_hint full width display_width =
  if display_width full <= width then full
  else "←/→ resize · Enter/Esc done"

type chooser_action =
  | Open of int
  | Back
  | Hide_pane
  | File_path

type new_chat_state = Waiting_for_main_message | Available

type discovery =
  | Idle
  | Loading of {
      request : string;
      backend_id : string;
      cycle : bool;
      retry : bool;
    }
  | Failed of string

let discovery_request = function
  | Loading { request; _ } -> Some request
  | Idle | Failed _ -> None

type open_state = Waiting | Loading_open | Failed_open of string

type agent_row = {
  agent_id : string;
  agent_name : string;
  symbol : string;
  status : string;
  selectable : bool;
}

(* Unowned edit names stay distinct from links. *)
type file_row = Link of string | Unowned of string

let file_row_as_str = function Link p | Unowned p -> p

type side_chat = {
  chat_id : string;
  chat_name : string option;
  preview : string;
}

(* ChatTabs index layout: 0 = New side chat, then
   choices, optional retry row, agents, files. *)
type chat_tabs = {
  discovery : discovery;
  opening_child : string option;
  opening_state : open_state option;
  ids : sidebar_tab list;
  choices : side_chat list;
  agents : agent_row list;
  agent_title : string option;
  latest_prompts : (string * string) list;
  selected : sidebar_tab option;
  files : file_row list;
  files_loading : bool;
  file_preview_unavailable : string option;
}

let retry_row (tabs : chat_tabs) index =
  (match tabs.discovery with
   | Failed _ | Loading { retry = true; _ } -> true
   | _ -> false)
  && index = List.length tabs.choices + 1

let first_agent (tabs : chat_tabs) =
  let stop = List.length tabs.choices + 1 in
  stop + if retry_row tabs stop then 1 else 0

let file_start (tabs : chat_tabs) =
  first_agent tabs + List.length tabs.agents

let choice_count (tabs : chat_tabs) = file_start tabs + List.length tabs.files

let nth_opt list i =
  if i < 0 then None else List.nth_opt list i

let agent_at (tabs : chat_tabs) index =
  nth_opt tabs.agents (index - first_agent tabs)

let agent_index (tabs : chat_tabs) id =
  let rec go i = function
    | [] -> None
    | a :: rest ->
        if a.agent_id = id then Some (first_agent tabs + i)
        else go (i + 1) rest
  in
  go 0 tabs.agents

let agent_is_disabled (tabs : chat_tabs) index =
  match agent_at tabs index with
  | Some a -> not a.selectable
  | None -> false

let file_offset (tabs : chat_tabs) index =
  let offset = index - file_start tabs in
  if offset >= 0 && offset < List.length tabs.files then
    Some offset
  else None

let file_at (tabs : chat_tabs) index =
  match file_offset tabs index with
  | Some offset -> nth_opt tabs.files offset
  | None -> None

let preview_unavailable (tabs : chat_tabs) index =
  match file_at tabs index with
  | None -> None
  | Some (Link _) -> tabs.file_preview_unavailable
  | Some (Unowned _) -> Some "Unknown computer"

let choice_at_index (tabs : chat_tabs) index =
  match nth_opt tabs.choices (index - 1) with
  | Some chat -> Some chat.chat_id
  | None -> None

let prompt_at (tabs : chat_tabs) index =
  match choice_at_index tabs index with
  | None -> None
  | Some id -> (
      match List.assoc_opt id tabs.latest_prompts with
      | Some p when p <> "" -> Some p
      | _ -> None)

let choice_index (tabs : chat_tabs) id =
  let rec go i = function
    | [] -> None
    | c :: rest ->
        if c.chat_id = id then Some (i + 1) else go (i + 1) rest
  in
  go 0 tabs.choices

(* side_chat_label: name or preview, trimmed, first
   line, trimmed, non-empty. *)
let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\r' || c = '\n' in
  let i = ref 0 in
  while !i < n && is_ws s.[!i] do incr i done;
  let j = ref (n - 1) in
  while !j >= !i && is_ws s.[!j] do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let side_chat_label chat =
  let raw =
    match chat.chat_name with
    | Some name -> name
    | None -> chat.preview
  in
  let first =
    match String.index_opt (trim raw) '\n' with
    | Some i -> String.sub (trim raw) 0 i
    | None -> trim raw
  in
  let line = trim first in
  if line = "" then None else Some line

(* Tab titles in tab_strip paint closure. *)
let chat_tab_title (tabs : chat_tabs) id =
  match choice_index tabs id with
  | Some index -> (
      let ordinal = index - 1 in
      match nth_opt tabs.choices ordinal with
      | Some chat -> (
          match side_chat_label chat with
          | Some name -> name
          | None when List.length tabs.choices > 1 ->
              Printf.sprintf "Side %d" (ordinal + 1)
          | None -> "Side chat")
      | None -> "Side chat")
  | None -> "Side chat"

let subagents_tab_title (tabs : chat_tabs) =
  Option.value tabs.agent_title ~default:"Agent transcript"

(* ---- ChoiceRows geometry ---- *)

type chooser_scroll = { top : int; wheel_scrolled : bool }

let scroll_default = { top = 0; wheel_scrolled = false }

type choice_rows = {
  wide : bool;
  height : int;
  chats_header : int option;
  agents_header : int option;
  files_header : int option;
  choices : (int * int) list; (* start, end-exclusive *)
}

let choice_rows_new (area : rect) (tabs : chat_tabs) =
  let width = (body_row area area.y).width in
  let wide = width >= wide_width in
  let height = max 0 (area.height - 3) in
  let row = ref first_choice_row in
  let fstart = file_start tabs in
  let chats_header = ref None in
  let agents_header = ref None in
  let files_header = ref None in
  let choices =
    List.init (choice_count tabs) (fun index ->
        if index = 1 && tabs.choices <> [] then begin
          chats_header := Some (!row + 1);
          row := !row + 3
        end
        else if index = 1 && retry_row tabs index then
          row := !row + 2;
        let file = file_offset tabs index <> None in
        let agent = agent_at tabs index <> None in
        if agent && index = first_agent tabs then begin
          agents_header := Some (!row + 1);
          row := !row + 3
        end;
        if file && index = fstart then begin
          files_header := Some (!row + 1);
          row := !row + 3
        end;
        let start = !row in
        let subtitle =
          if index = 0 || file || agent then not wide
          else prompt_at tabs index <> None
        in
        row := !row + 1 + if subtitle then 1 else 0;
        (start, !row))
  in
  { wide;
    height;
    chats_header = !chats_header;
    agents_header = !agents_header;
    files_header = !files_header;
    choices }

let rows_max_top rows =
  match List.rev rows.choices with
  | [] -> 0
  | (_, stop) :: _ ->
      max 0 (stop - (chooser_body_start + rows.height))

let rows_top rows scroll choice =
  let top = min scroll.top (rows_max_top rows) in
  if scroll.wheel_scrolled || rows.height = 0 then top
  else if choice = 0 && top = 0 then 0
  else
    let start, stop = List.nth rows.choices choice in
    let latest = start - chooser_body_start in
    let earliest =
      max 0 (stop - (chooser_body_start + rows.height))
    in
    min (max (min earliest latest) (min top latest))
      (rows_max_top rows)

let visible_choices rows scroll choice =
  let start = chooser_body_start + rows_top rows scroll choice in
  let stop = start + rows.height in
  rows.choices
  |> List.mapi (fun i lines -> (i, lines))
  |> List.filter (fun (_, (s, e)) ->
         e > start && s < stop && start < stop)

let scroll_by rows from choice delta =
  { top =
      min (rows_max_top rows)
        (max 0 (rows_top rows from choice + delta));
    wheel_scrolled = true }

type list_action =
  | Move_up
  | Move_down
  | Page_up
  | Page_down
  | Jump_top
  | Jump_bottom
  | Accept
  | Cancel
  | Other_action

let navigate_rows rows scroll choice action selectable =
  let top = rows_top rows scroll choice in
  let last = List.length rows.choices - 1 in
  let sel_start, sel_end = List.nth rows.choices choice in
  let height = max 1 rows.height in
  let visible = visible_choices rows scroll choice in
  let partition_point pred =
    let rec go i = function
      | [] -> i
      | lines :: rest ->
          if pred lines then go (i + 1) rest else i
    in
    go 0 rows.choices
  in
  match action with
  | Jump_top -> (0, scroll_default)
  | Accept | Cancel | Other_action -> (choice, scroll)
  | _ ->
      let raw =
        match action with
        | Jump_bottom -> last
        | Move_up | Page_up
          when sel_start
               >= chooser_body_start + top + rows.height -> (
            match List.rev visible with
            | (index, _) :: _ -> index
            | [] -> choice)
        | Move_down | Page_down
          when sel_end <= chooser_body_start + top -> (
            match visible with
            | (index, _) :: _ -> index
            | [] -> choice)
        | Move_up -> max 0 (choice - 1)
        | Move_down -> min (choice + 1) last
        | Page_up ->
            min
              (partition_point (fun (_, e) ->
                   e <= max 0 (sel_start - height)))
              (max 0 (choice - 1))
        | Page_down ->
            max
              (max 0
                 (partition_point (fun (s, _) ->
                      s <= sel_start + height)
                 - 1))
              (min (choice + 1) last)
        | _ -> choice
      in
      let find_from lo hi step =
        let rec go i =
          if (step > 0 && i > hi) || (step < 0 && i < lo)
          then None
          else if selectable i then Some i
          else go (i + step)
        in
        go (if step > 0 then lo else hi)
      in
      let chosen =
        match action with
        | Move_down | Page_down -> (
            match find_from raw last 1 with
            | Some i -> i
            | None ->
                Option.value (find_from 0 (raw - 1) (-1))
                  ~default:0)
        | _ ->
            Option.value (find_from 0 raw (-1)) ~default:0
      in
      if chosen = 0 then (0, scroll_default)
      else
        let scroll = { top; wheel_scrolled = false } in
        (chosen, { scroll with top = rows_top rows scroll chosen })

let navigate area tabs scroll choice action =
  navigate_rows (choice_rows_new area tabs) scroll choice
    action (fun index -> not (agent_is_disabled tabs index))

let wheel_scroll area tabs scroll choice delta =
  scroll_by (choice_rows_new area tabs) scroll choice delta

let choice_is_visible area tabs scroll choice =
  visible_choices (choice_rows_new area tabs) scroll choice
  |> List.exists (fun (index, _) -> index = choice)

let visible_chat_ids area tabs scroll choice =
  visible_choices (choice_rows_new area tabs) scroll choice
  |> List.filter_map (fun (index, _) ->
         choice_at_index tabs index)

(* row_targets: visible, enabled, openable rows only;
   files need preview available; chats need new-chat
   available unless agent row. *)
let row_targets area tabs scroll choice new_chat =
  let rows = choice_rows_new area tabs in
  let top = rows_top rows scroll choice in
  let start = chooser_body_start + top in
  let stop = start + rows.height in
  rows.choices
  |> List.mapi (fun index lines -> (index, lines))
  |> List.filter_map (fun (index, (s, e)) ->
         let first = max s start in
         let last = min e stop in
         let openable =
           match file_at tabs index with
           | Some _ -> preview_unavailable tabs index = None
           | None ->
               new_chat = Available
               || agent_at tabs index <> None
         in
         if
           first < last
           && not (agent_is_disabled tabs index)
           && openable
         then
           let base =
             body_row area (area.y + (first - top))
           in
           Some (index, { base with height = last - first })
         else None)

let footer_targets (area : rect) targets =
  if area.height < 2 then []
  else
    let row = body_row area (rect_bottom area - 1) in
    List.map
      (fun ((s, e), action) ->
        (action, rect (row.x + s) row.y (e - s) 1))
      targets

(* file_path_key_available: 'p' unbound in list keymap. *)
let file_path_key_available p_bound = not p_bound

(* ---- footer hint plan ---- *)

type hint =
  | Button of {
      key : string option;
      label : string;
      action : chooser_action;
      before_focus : bool;
    }
  | Key_hint of string * string

(* footer(): showing_path -> back button + scroll key.
   Else open/retry, back/cancel-opening, path (p),
   move (up/down joined), hide pane.  can_open gates
   the open button; movement only when something can
   move.  Hint labels/keys injected from keymap. *)
let footer_plan ~area ~tabs ~scroll ~choice ~new_chat
    ~showing_path ~hint_of ~hide_key ~p_available =
  let button key label action =
    match action with
    | None -> None
    | Some action ->
        Some
          (Button
             { key;
               label;
               action;
               before_focus = action = Back })
  in
  if showing_path then
    List.filter_map
      (fun x -> x)
      [ button (hint_of Cancel) "back" (Some Back);
        (match hint_of Move_down with
         | Some key -> Some (Key_hint (key, "scroll"))
         | None -> None) ]
  else
    let selected_file = file_at tabs choice in
    let visible = choice_is_visible area tabs scroll choice in
    let movement_keys =
      if
        new_chat = Available || tabs.files <> []
        || List.exists (fun a -> a.selectable) tabs.agents
      then
        List.filter_map hint_of [ Move_up; Move_down ]
      else []
    in
    let movement = String.concat "/" movement_keys in
    let can_open =
      visible
      && not (agent_is_disabled tabs choice)
      && (new_chat = Available || selected_file <> None
         || agent_at tabs choice <> None)
      && preview_unavailable tabs choice = None
    in
    let retry_label =
      retry_row tabs choice
      || (match (tabs.opening_child, tabs.opening_state) with
          | Some child, Some (Failed_open _) ->
              Some child = choice_at_index tabs choice
          | _ -> false)
    in
    let opening_active =
      match tabs.opening_state with
      | Some (Failed_open _) | None -> false
      | Some _ -> true
    in
    List.filter_map
      (fun x -> x)
      [ button (hint_of Accept)
          (if retry_label then "retry" else "open")
          (if can_open then Some (Open choice) else None);
        button (hint_of Cancel)
          (if opening_active then "cancel opening" else "back")
          (Some Back);
        button
          (if p_available then Some "p" else None)
          "path"
          (if visible && selected_file <> None then
             Some File_path
           else None);
        (if movement <> "" then
           Some (Key_hint (movement, "move"))
         else None);
        button hide_key "hide pane" (Some Hide_pane) ]

let creation_failure_hints ~hint_of =
  List.filter_map
    (fun (action, label) ->
      match hint_of action with
      | Some key -> Some (Key_hint (key, label))
      | None -> None)
    [ (Accept, "retry"); (Cancel, "back") ]

(* ---- file path view ---- *)

let file_path_areas (area : rect) =
  let footer_height = min area.height 1 in
  let top = footer_height + if area.height > 3 then 1 else 0 in
  let body =
    { (body_row area (area.y + top)) with
      height = max 0 (area.height - (top + footer_height)) }
  in
  let footer =
    { (body_row area (rect_bottom area - footer_height)) with
      height = footer_height }
  in
  (body, footer)

(* Wrap splitting after '/' and '\\' (textwrap custom
   separator, FirstFit, NoHyphenation): greedy lines
   of width >= 1; long words overflow whole. *)
let wrap_path path width =
  let width = max 1 width in
  let words = ref [] in
  let start = ref 0 in
  for i = 0 to String.length path - 1 do
    if path.[i] = '/' || path.[i] = '\\' then begin
      words :=
        String.sub path !start (i + 1 - !start) :: !words;
      start := i + 1
    end
  done;
  if !start < String.length path then
    words :=
      String.sub path !start
        (String.length path - !start)
      :: !words;
  let words = List.rev !words in
  let lines = ref [] in
  let current = ref "" in
  List.iter
    (fun word ->
      if !current = "" then current := word
      else if String.length !current + String.length word
              <= width
      then current := !current ^ word
      else begin
        lines := !current :: !lines;
        current := word
      end)
    words;
  if !current <> "" || !lines = [] then
    lines := !current :: !lines;
  List.rev !lines

let file_path_layout (body : rect) path =
  let visible =
    max 0
      (body.height
      - if body.height > 2 then 2 else 0)
  in
  (wrap_path path (max 1 body.width), visible)

(* scroll_offset (bottom_pane): MoveUp -1, MoveDown +1,
   PageUp -height, PageDown +height, JumpTop 0,
   JumpBottom limit; clamped [0, limit]. *)
let scroll_offset top limit height = function
  | Move_up -> max 0 (min limit (top - 1))
  | Move_down -> max 0 (min limit (top + 1))
  | Page_up -> max 0 (min limit (top - height))
  | Page_down -> max 0 (min limit (top + height))
  | Jump_top -> 0
  | Jump_bottom -> limit
  | _ -> max 0 (min limit top)

let scroll_file_path body path top action =
  let path_rows, height = file_path_layout body path in
  let limit = max 0 (List.length path_rows - height) in
  scroll_offset top limit height action

let paint_file_path_lines (body : rect) path top =
  let header =
    if body.height > 2 then [ "File path"; "" ] else []
  in
  let rows, visible = file_path_layout body path in
  let top = min top (max 0 (List.length rows - visible)) in
  header
  @ (rows
    |> List.filteri (fun i _ -> i >= top && i < top + visible))

(* ---- paint plan strings (chooser body) ---- *)

let chooser_title = "Open in sidebar"

let waiting_text =
  "You can start a side chat after your first message in \
   the main chat."

let discovery_line (tabs : chat_tabs) =
  match tabs.discovery with
  | Loading _ ->
      Some
        (if tabs.choices = [] then "Loading side chats…"
         else "Refreshing side chats…")
  | Failed error -> Some error
  | Idle when tabs.files_loading ->
      Some "Loading older files…"
  | Idle -> None

let new_chat_detail = function
  | Available -> "Start from this conversation"
  | Waiting_for_main_message -> "Available after first message"

let chats_header_text (tabs : chat_tabs) =
  Printf.sprintf "Side chats  %d" (List.length tabs.choices)

let agents_header_text (tabs : chat_tabs) =
  Printf.sprintf "Subagents  %d" (List.length tabs.agents)

(* Group is "Markdown files" iff every file is markdown
   (vacuously true upstream; header only painted when
   files exist). *)
let files_header_text (tabs : chat_tabs) ~is_markdown_file =
  let group =
    if
      List.for_all
        (fun entry -> is_markdown_file (file_row_as_str entry))
        tabs.files
    then "Markdown files"
    else "Files"
  in
  Printf.sprintf "%s  %d" group (List.length tabs.files)

let retry_label (tabs : chat_tabs) =
  if discovery_request tabs.discovery <> None then "Retrying…"
  else "Retry loading side chats"

let chat_row_title (tabs : chat_tabs) index =
  let ordinal = index - 1 in
  match nth_opt tabs.choices ordinal with
  | None -> "Side chat"
  | Some chat -> (
      match side_chat_label chat with
      | Some label -> label
      | None when List.length tabs.choices = 1 -> "Side chat"
      | None -> Printf.sprintf "Side chat %d" (ordinal + 1))

let opening_status = function
  | Waiting -> "Waiting to open…"
  | Loading_open -> "Opening…"
  | Failed_open error -> "Retry · " ^ error

(* File row split: last '/' or '\\'; no separator ->
   ("Project root", path); unavailable replaces the
   directory label. *)
let file_row_split path =
  let rec find i =
    if i < 0 then None
    else if path.[i] = '/' || path.[i] = '\\' then Some i
    else find (i - 1)
  in
  match find (String.length path - 1) with
  | Some i ->
      ( String.sub path 0 i,
        String.sub path (i + 1)
          (String.length path - i - 1) )
  | None -> ("Project root", path)

(* Scroll arrows in right margin: up at area.y+1 when
   top>0, down above footer when top<max_top; only
   when height>0 and width>=3. *)
let scroll_arrows (area : rect) rows top =
  if rows.height = 0 || area.width < 3 then []
  else
    List.filter_map
      (fun (visible, y, glyph) ->
        if visible then
          Some (glyph, rect (rect_right area - 2) y 1 1)
        else None)
      [ (top > 0, area.y + 1, "↑");
        ( top < rows_max_top rows,
          rect_bottom area - 2,
          "↓" ) ]

(* ---- file_list.rs Directory ---- *)

(* row_style: selected '›' + style/not-bold subtitle;
   hovered ' ' + hover(quiet); else ' ' + default/
   secondary. *)
type row_style_kind = Selected_row | Hovered_row | Plain_row

let row_marker = function
  | Selected_row -> "›"
  | Hovered_row | Plain_row -> " "

(* DirectoryEntry = (is_file, name); folders first by
   (is_file, name) sort upstream. *)
type directory = {
  identity : int * int;
  entries : (bool * string) list;
  dir_choice : int;
  dir_scroll : chooser_scroll;
  restore_name : string option;
  loading : bool;
  rows_height : int;
}

let directory_default =
  { identity = (0, 0);
    entries = [];
    dir_choice = 0;
    dir_scroll = scroll_default;
    restore_name = None;
    loading = false;
    rows_height = 0 }

(* returning(): keep opened child visible; wheel flag
   cleared. *)
let directory_returning name choice scroll =
  { directory_default with
    restore_name = name;
    dir_choice = choice;
    dir_scroll = { scroll with wheel_scrolled = false } }

let directory_rows dir =
  { wide = false;
    height = dir.rows_height;
    chats_header = None;
    agents_header = None;
    files_header = None;
    choices =
      List.init (List.length dir.entries) (fun i ->
          (i + 1, i + 2)) }

(* replace(): restore by name (restore_name first, else
   current entry name), else clamp choice. *)
let directory_replace dir entries =
  let selected =
    match dir.restore_name with
    | Some name -> Some name
    | None -> (
        match nth_opt dir.entries dir.dir_choice with
        | Some (_, name) -> Some name
        | None -> None)
  in
  let rec position i = function
    | [] -> None
    | (_, name) :: rest ->
        if Some name = selected then Some i
        else position (i + 1) rest
  in
  let choice =
    match position 0 entries with
    | Some i -> i
    | None ->
        min dir.dir_choice
          (max 0 (List.length entries - 1))
  in
  { dir with
    loading = false;
    rows_height = 0;
    restore_name = None;
    dir_choice = choice;
    entries }

let directory_navigate dir action =
  if dir.loading || dir.entries = [] then dir
  else
    let choice, scroll =
      navigate_rows (directory_rows dir) dir.dir_scroll
        dir.dir_choice action (fun _ -> true)
    in
    { dir with dir_choice = choice; dir_scroll = scroll }

let directory_wheel dir delta =
  if dir.loading || dir.entries = [] then dir
  else
    { dir with
      dir_scroll =
        scroll_by (directory_rows dir) dir.dir_scroll
          dir.dir_choice delta }

let directory_visible_entry dir index =
  match nth_opt dir.entries index with
  | None -> None
  | Some entry ->
      let visible =
        visible_choices (directory_rows dir) dir.dir_scroll
          dir.dir_choice
      in
      if
        (not dir.loading)
        && List.exists (fun (row, _) -> row = index) visible
      then Some entry
      else None

(* Directory hints: open (visible entry), close, up/
   down (can_move = not loading && entries > 1). *)
let directory_hints dir ~hint_of ~height =
  let can_move =
    (not dir.loading) && List.length dir.entries > 1
  in
  let hint action label keep =
    if not keep then None
    else
      match hint_of action with
      | Some key -> Some (Key_hint (key, label))
      | None -> None
  in
  List.filter_map
    (fun x -> x)
    [ hint Accept "open"
        (directory_visible_entry
           { dir with rows_height = max 0 (height - 1) }
           dir.dir_choice
        <> None);
      hint Cancel "close" true;
      hint Move_up "up" can_move;
      hint Move_down "down" can_move ]

let directory_symbol is_file = if is_file then "·" else "▸"

let directory_empty_label loading =
  if loading then "Opening…" else "No entries to show"

let sidebar20_pins =
  [ ("wide 58", wide_width = 58);
    ("tab widths", min_tab_width = 12 && max_tab_width = 22);
    ("body row",
     body_row (rect 0 0 40 10) 3 = rect 1 3 37 1);
    ("resize fallback",
     resize_hint "long hint text here" 5 String.length
     = "←/→ resize · Enter/Esc done");
    ("file split",
     file_row_split "a/b.rs" = ("a", "b.rs")
     && file_row_split "b.rs" = ("Project root", "b.rs"));
    ("control pad", control_text "+" 3 = " + "
                    && control_text "+" 1 = "+") ]

let sidebar_chooser_tabstrip_pins_hold = List.for_all snd sidebar20_pins
