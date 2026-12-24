(* Passive shortcut hints arranged in responsive columns
   for composer menus and floating key chord guides.
   Upstream: codex-rs/tui/src/bottom_pane/shortcut_hud.rs
   at 52baeae, whole body (13 residual declarations).
   Painting returns (area, lines) instead of writing a
   ratatui Buffer; geometry and clipping are upstream's.
   ococ overlap: lib/tui_dialog.ml hint-row shape. *)

open Codex_style
open Codex_composer_layout_rows

let column_gap = 2
let min_column_width = 32
let command_separator = "   "
let single_column_entry_limit = 5

type hud_entries =
  | Flat of line list
  | Grouped of (string * line list) list

type shortcut_hud = {
  title : string;
  mutable viewport : rect option;
  entries : hud_entries;
  commands : line list;
  accent : color;
  secondary : style;
}

let hud_new ~accent ~secondary title entries commands =
  { title; viewport = None; entries = Flat entries; commands;
    accent; secondary }

let hud_leader ~accent ~secondary title groups =
  { title; viewport = None; entries = Grouped groups;
    commands = [ [ span ~style:(dim default_style) "Esc cancel" ] ];
    accent; secondary }

let item hud key label =
  [ span ~style:(fg hud.accent default_style) key;
    span ~style:hud.secondary " \xc2\xb7 ";
    label ]

let line_width = Codex_effort_status_line_transition.line_width

let truncate_ellipsis line width =
  if line_width line <= width then line
  else if width = 0 then []
  else
    Codex_effort_status_line_transition.truncate_line_to_width
      line (width - 1)
    @ [ span "\xe2\x80\xa6" ]

let column_count width limit =
  let count = (width + column_gap) / (min_column_width + column_gap) in
  max 1 (min count (max 1 limit))

let column_lines columns width =
  let rows =
    List.fold_left
      (fun acc column -> max acc (List.length column))
      0 columns
  in
  let count = max 1 (List.length columns) in
  let cell_width =
    max 0 (width - column_gap * (count - 1)) / count
  in
  List.init rows (fun row ->
      let line = ref [] in
      List.iteri
        (fun index column ->
          let item =
            match List.nth_opt column row with
            | Some item -> item
            | None -> []
          in
          let item = truncate_ellipsis item cell_width in
          let padding =
            max 0 (cell_width - line_width item) + column_gap
          in
          line := !line @ item;
          if index + 1 < count then
            line := !line @ [ span (String.make padding ' ') ])
        columns;
      !line)

let chunks size items =
  let rec go acc = function
    | [] -> List.rev acc
    | items ->
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | rest when n = 0 -> (List.rev acc, rest)
          | item :: rest -> take (n - 1) (item :: acc) rest
        in
        let chunk, rest = take size [] items in
        go (chunk :: acc) rest
  in
  go [] items

let grid_lines items width max_columns =
  let count =
    column_count width (min max_columns (List.length items))
  in
  let rows =
    max 1 ((List.length items + count - 1) / count)
  in
  column_lines (chunks rows items) width

let grouped_lines groups width =
  let count = column_count width (List.length groups) in
  let groups_per_column =
    max 1 ((List.length groups + count - 1) / count)
  in
  let columns = Array.make count [] in
  List.iteri
    (fun index (title, entries) ->
      let column = index / groups_per_column in
      let existing = columns.(column) in
      let existing =
        if existing <> [] then existing @ [ [] ] else existing
      in
      columns.(column) <-
        existing
        @ [ [ span ~style:(dim default_style) title ] ]
        @ entries)
    groups;
  column_lines (Array.to_list columns) width

let body_lines hud width =
  [] ::
  (match hud.entries with
   | Flat entries ->
       let limit =
         if List.length entries > single_column_entry_limit then 2
         else 1
       in
       grid_lines entries width limit
   | Grouped groups -> grouped_lines groups width)

(* footer_hint::wrap_hint_rows *)
let wrap_hint_rows hints width separator_width hint_width =
  let width = max 1 width in
  let rows = ref [] in
  let row = ref [] in
  let used = ref 0 in
  List.iter
    (fun hint ->
      let hw = min (hint_width hint) width in
      let extra =
        if !row = [] then hw else separator_width + hw
      in
      if !row <> [] && !used + extra > width then (
        rows := !row :: !rows;
        row := [];
        used := 0);
      used :=
        (if !row = [] then hw else !used + separator_width + hw);
      row := !row @ [ hint ])
    hints;
  List.rev (!row :: !rows)

let command_lines hud width =
  wrap_hint_rows hud.commands width
    (String.length command_separator) line_width
  |> List.map (fun row ->
         let spans = ref [] in
         List.iteri
           (fun index command ->
             if index > 0 then
               spans := !spans @ [ span command_separator ];
             spans := !spans @ command)
           row;
         !spans)

let render_clipped lines area =
  if area.width = 0 || area.height = 0 then []
  else if List.length lines > area.height then
    let kept =
      List.filteri (fun i _ -> i < area.height) lines
    in
    List.mapi
      (fun i line ->
        if i = area.height - 1 then
          [ span ~style:(dim default_style)
              "\xe2\x80\xa6 more shortcuts" ]
        else line)
      kept
  else lines

let render_lines lines commands content =
  let command_height = min (List.length commands) content.height in
  let gap = min 1 (max 0 (content.height - command_height)) in
  let body =
    { content with
      height = max 0 (content.height - command_height - gap) }
  in
  render_clipped lines body
  @ List.filteri (fun i _ -> i < command_height) commands

let inset area ~top ~left ~bottom ~right =
  { x = area.x + left; y = area.y + top;
    width = max 0 (area.width - left - right);
    height = max 0 (area.height - top - bottom) }

let render_overlay hud viewport =
  (* Inline composers can allocate just a few rows.  Put
     caller commands in the title when they fit; otherwise
     reserve rows for them below the completions. *)
  match hud.entries with
  | Flat entries when viewport.height < 7 ->
      let title =
        [ span ~style:(bold default_style) hud.title ]
      in
      let commands = command_lines hud viewport.width in
      let title, commands =
        match commands with
        | [ command ]
          when line_width title
               + String.length command_separator
               + line_width command
               <= viewport.width ->
            (title @ [ span command_separator ] @ command, [])
        | _ -> (title, commands)
      in
      let body =
        inset viewport ~top:1 ~left:0 ~bottom:0 ~right:0
      in
      let lines = grid_lines entries body.width 2 in
      let body_lines =
        if commands = [] then render_clipped lines body
        else render_lines lines commands body
      in
      (viewport, title :: body_lines)
  | _ ->
      let bounds =
        inset viewport ~top:0 ~left:0 ~bottom:1 ~right:2
      in
      let width =
        min bounds.width (max 32 ((viewport.width + 1) / 2))
      in
      let inner_width = max 0 (width - 4) in
      let body = body_lines hud inner_width in
      let commands = command_lines hud inner_width in
      (* Reserve a row for the title and a gap above the
         commands. *)
      let height =
        min bounds.height (List.length body + 2 + List.length commands)
      in
      let area =
        { x = bounds.x + bounds.width - width;
          y = bounds.y + bounds.height - height; width; height }
      in
      let title =
        [ span ~style:(dim default_style) "\xe2\x94\x80 ";
          span ~style:(bold default_style) hud.title;
          span " ";
          span ~style:(dim default_style)
            (String.concat ""
               (List.init width (fun _ -> "\xe2\x94\x80"))) ]
      in
      let content =
        inset area ~top:1 ~left:2 ~bottom:0 ~right:2
      in
      (area, title :: render_lines body commands content)

let paint hud frame_area ~cursor ~image_areas =
  let viewport =
    match hud.viewport with
    | None -> frame_area
    | Some area ->
        let x = max area.x frame_area.x in
        let y = max area.y frame_area.y in
        { x; y;
          width =
            max 0
              (min (area.x + area.width)
                 (frame_area.x + frame_area.width)
               - x);
          height =
            max 0
              (min (area.y + area.height)
                 (frame_area.y + frame_area.height)
               - y) }
  in
  let area, lines = render_overlay hud viewport in
  let contains (cx, cy) =
    cx >= area.x && cx < area.x + area.width && cy >= area.y
    && cy < area.y + area.height
  in
  let cursor =
    match cursor with
    | Some pos when contains pos -> None
    | other -> other
  in
  let intersects other =
    other.x < area.x + area.width
    && area.x < other.x + other.width
    && other.y < area.y + area.height
    && area.y < other.y + other.height
  in
  let image_areas =
    List.filter (fun image -> not (intersects image)) image_areas
  in
  (area, lines, cursor, image_areas)

(* Renderable: menu surface inset (1 vertical, 2 horizontal). *)
let menu_surface_inset area =
  inset area ~top:1 ~left:2 ~bottom:1 ~right:2

let menu_surface_padding_height = 2

let render hud area =
  let content = menu_surface_inset area in
  let commands = command_lines hud content.width in
  let lines =
    [ span ~style:(bold default_style) hud.title ]
    :: body_lines hud content.width
  in
  render_lines lines commands content

let desired_height hud width =
  let content_width =
    (menu_surface_inset { x = 0; y = 0; width; height = 65535 }).width
  in
  let body_height = 1 + List.length (body_lines hud content_width) in
  let command_height =
    List.length (command_lines hud content_width)
  in
  body_height + 1 + command_height + menu_surface_padding_height
