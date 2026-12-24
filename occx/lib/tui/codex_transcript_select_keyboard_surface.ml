(* Transcript select-mode table/block marks + shortcut keyboard surface.
   Upstream: transcript_view/select_mode/table.rs (11 residual
   declarations), select_mode/blocks.rs (11) and
   bottom_pane/shortcut_overlay/keyboard.rs (11) non-test bodies at
   52baeae.  Layout queries are host inputs; mark transitions, hint
   wording and keyboard geometry/styles follow upstream.  ococ
   overlap: tui_message table/markdown shapes registered only. *)

type cell_position = {
  cell : int * int;
  padding_column : int option;
}

type table_mark_kind = Mark_cells | Mark_text

type table_mark = {
  anchor : cell_position;
  active : cell_position;
  kind : table_mark_kind;
}

type anchor = { key : string; offset : int; row_bias : int }

(* table_hit: row from offset biased by -row_bias, then column. *)
let table_hit ~row_for_offset ~column_for_offset ~cell_at cursor =
  let row = max 0 (row_for_offset cursor.offset - cursor.row_bias) in
  let column = column_for_offset row cursor.offset in
  cell_at row column cursor.offset

let table_mark_of scope =
  match scope with Some (`Table mark) -> Some mark | _ -> None

let select_cursor_is_on_table ~has_mode ~has_selection ~table_caret
    ~hit_present =
  has_mode && has_selection && (table_caret || hit_present)

type select_state = {
  mark_table : table_mark option;
  table_caret : cell_position option;
  preferred_column : int option;
  cursor : anchor;
}

(* start_select_table *)
let start_select_table state ~has_selection ~layout_present ~hit_cell =
  match state.mark_table with
  | Some mark when mark.kind = Mark_cells ->
      ({ state with mark_table = None }, [ "clear_select_mark" ], true)
  | _ ->
      if not has_selection || not layout_present then (state, [], false)
      else
        let cell =
          match state.mark_table with
          | Some mark -> Some mark.active
          | None ->
              (match state.table_caret with
               | Some _ as caret -> caret
               | None ->
                   Option.map
                     (fun cell -> { cell; padding_column = None })
                     hit_cell)
        in
        (match cell with
         | None -> (state, [], false)
         | Some cell ->
             ( { state with
                 mark_table =
                   Some { anchor = cell; active = cell; kind = Mark_cells };
                 table_caret = None; preferred_column = None },
               [ "cancel_pending_select_search"; "cancel_beginning";
                 "sync_select_range" ],
               true ))

(* start_select_cell_text *)
let start_select_cell_text state ~ranges ~active_offset =
  match state.mark_table with
  | None -> (state, [])
  | Some table when table.kind = Mark_text ->
      ({ state with mark_table = None }, [ "clear_select_mark" ])
  | Some table ->
      let offset =
        if List.exists
             (fun (start, end_) -> active_offset >= start && active_offset < end_)
             ranges
        then Some active_offset
        else
          List.find_map
            (fun (start, end_) -> if end_ > start then Some start else None)
            ranges
      in
      (match offset with
       | None -> (state, [])
       | Some offset ->
           let cell = { table.active with padding_column = None } in
           ( { state with
               mark_table =
                 Some { anchor = cell; active = cell; kind = Mark_text };
               preferred_column = None;
               cursor = { state.cursor with offset; row_bias = 0 } },
             [ "cancel_pending_select_search"; "sync_select_range";
               "reveal_select_cursor" ] ))

type cursor_motion =
  | Motion_left | Motion_right | Motion_rows of int | Motion_line_start
  | Motion_line_end | Motion_word_forward | Motion_word_backward
  | Motion_word_end | Motion_beginning | Motion_end | Motion_other_char

(* move_cell_text_cursor over grapheme offsets inside cell ranges;
   row motion is resolved by the host layout callback. *)
let move_cell_text_cursor ~ranges ~offsets ~word_offsets ~row_offset cursor
    motion preferred_column =
  match motion with
  | Motion_rows rows ->
      (match row_offset rows with
       | Some offset ->
           (Some { cursor with offset; row_bias = 0 }, preferred_column)
       | None -> (None, preferred_column))
  | _ ->
      let _ = ranges in
      let offset =
        match motion with
        | Motion_left ->
            List.fold_left
              (fun acc o -> if o < cursor.offset then Some o else acc)
              None offsets
        | Motion_right ->
            List.find_opt (fun o -> o > cursor.offset) offsets
        | Motion_line_start ->
            (match offsets with o :: _ -> Some o | [] -> None)
        | Motion_line_end ->
            (match List.rev offsets with o :: _ -> Some o | [] -> None)
        | Motion_word_forward | Motion_word_end ->
            List.find_opt (fun o -> o > cursor.offset) word_offsets
        | Motion_word_backward ->
            List.fold_left
              (fun acc o -> if o < cursor.offset then Some o else acc)
              None word_offsets
        | Motion_rows _ | Motion_beginning | Motion_end
        | Motion_other_char -> None
      in
      (Option.map (fun offset -> { cursor with offset; row_bias = 0 }) offset,
       None)

let cell_text_ranges ~layout_present ~hit_ranges =
  if layout_present then hit_ranges else None

(* move_select_table *)
let move_select_table state motion ~position_of =
  match state.mark_table with
  | None -> (state, [])
  | Some table ->
      let row, column = table.active.cell in
      let cell =
        match motion with
        | Motion_left ->
            if column > 0 then Some (row, column - 1) else None
        | Motion_right -> Some (row, column + 1)
        | Motion_rows (-1) ->
            if row > 0 then Some (row - 1, column) else None
        | Motion_rows 1 -> Some (row + 1, column)
        | _ -> None
      in
      (match cell with
       | None -> (state, [])
       | Some cell ->
           if cell = table.anchor.cell then
             ( { state with
                 mark_table = Some { table with active = table.anchor } },
               [ "sync_select_range"; "reveal_select_cursor" ] )
           else
             (match position_of cell with
              | None -> (state, [])
              | Some (offset, padding_column) ->
                  ( { state with
                      mark_table =
                        Some
                          { table with
                            active = { cell; padding_column } };
                      cursor = { state.cursor with offset; row_bias = 0 } },
                    [ "sync_select_range"; "reveal_select_cursor" ] )))

let sync_select_table ~layout_present ~anchor_hit ~active_hit table =
  if layout_present && anchor_hit && active_hit then
    [ "set_keyboard_table_range"
      ^ (if table.kind = Mark_text then ":text" else ":cells");
      "pin_layout" ]
  else []

(* ---- select_mode/blocks.rs ---- *)

type block_mark = {
  block_anchor : int;
  block_active : int;
  block_table : table_mark option;
  section_origin : (int * int) option;
}

type block_range = {
  range_start : int;
  range_end : int;
  parent : int option;
  expand_to : int option;
  heading : int option;
  label : string;
}

let block_mark_swap mark =
  { block_anchor = mark.block_active; block_active = mark.block_anchor;
    block_table =
      Option.map
        (fun t -> { t with anchor = t.active; active = t.anchor })
        mark.block_table;
    section_origin =
      Option.map (fun (a, b) -> (b, a)) mark.section_origin }

let expansion_target mark blocks =
  match (List.nth_opt blocks mark.block_active,
         List.nth_opt blocks mark.block_anchor) with
  | Some active, Some anchor ->
      if active.expand_to = anchor.expand_to then active.expand_to
      else if active.parent = anchor.parent then active.parent
      else None
  | _ -> None

let block_context ~scope_block ~pinned_layout cursor =
  match (scope_block, pinned_layout) with
  | Some block, Some layout -> Some (block, cursor, layout)
  | _ -> None

let marked_block mark blocks = List.nth_opt blocks mark.block_active

let block_mark_hints mark blocks ~cursor_offset ~block_at_cursor =
  match List.nth_opt blocks mark.block_active with
  | None -> None
  | Some current ->
      let label =
        if mark.block_anchor = mark.block_active then current.label
        else if current.heading <> None then "sections"
        else "blocks"
      in
      let expand, compact_expand =
        match expansion_target mark blocks with
        | Some parent ->
            ( Printf.sprintf " \xc2\xb7 tab expand to %s"
                (List.nth blocks parent).label,
              " \xc2\xb7 tab expand" )
        | None -> ("", "")
      in
      let can_shrink =
        mark.block_anchor = mark.block_active
        && (current.heading <> None || mark.section_origin <> None
            || mark.block_table <> None
            || block_at_cursor cursor_offset <> Some mark.block_active)
      in
      let shrink =
        if can_shrink then " \xc2\xb7 shift + tab shrink" else ""
      in
      let motion =
        "\xe2\x86\x90\xe2\x86\x92/hl move \xc2\xb7 \xe2\x86\x91\xe2\x86\x93/jk extend"
      in
      Some
        [ Printf.sprintf
            "Markdown %s \xc2\xb7 %s%s%s \xc2\xb7 v mark text \xc2\xb7 y copy \xc2\xb7 esc clear"
            label motion expand shrink;
          Printf.sprintf "%s \xc2\xb7 %s%s%s \xc2\xb7 y copy" label motion
            compact_expand shrink;
          Printf.sprintf
            "%s \xc2\xb7 \xe2\x86\x90\xe2\x86\x92 move \xc2\xb7 \xe2\x86\x91\xe2\x86\x93 extend \xc2\xb7 y copy"
            label;
          Printf.sprintf "%s \xc2\xb7 y copy" label ]

let block_hint ~on_table ~block_label =
  if on_table then Some "cell" else block_label

let install_blocks block =
  (block, [ "cancel_beginning"; "cancel_pending_select_search";
            "sync_select_range"; "reveal_select_cursor" ])

(* toggle_markdown *)
let toggle_markdown ~marked ~table_started ~block_at_cursor =
  if marked then (`Cleared, true)
  else if table_started then (`Table, true)
  else
    match block_at_cursor with
    | None -> (`None, false)
    | Some id ->
        (`Block { block_anchor = id; block_active = id; block_table = None;
                  section_origin = None }, true)

let sync_block_range mark blocks =
  match (List.nth_opt blocks mark.block_anchor,
         List.nth_opt blocks mark.block_active) with
  | Some a, Some b ->
      ( Some (min a.range_start b.range_start, max a.range_end b.range_end),
        [ "set_keyboard_block_range" ] )
  | _ -> (None, [ "clear_select_mark" ])

type level_key = Level_up_alt | Level_tab | Level_down_alt | Level_backtab
  | Level_other

(* change_block_level decision core. *)
let change_block_level ~scope ~key ~block_at_cursor blocks =
  let expand =
    match key with
    | Level_up_alt | Level_tab -> Some true
    | Level_down_alt | Level_backtab -> Some false
    | Level_other -> None
  in
  match expand with
  | None -> (`Unchanged, false)
  | Some expand ->
      (match scope with
       | `Table table when expand ->
           (match block_at_cursor with
            | Some id ->
                (`Block { block_anchor = id; block_active = id;
                          block_table = Some table; section_origin = None },
                 true)
            | None -> (`Unchanged, true))
       | `Text | `Table _ -> (`Unchanged, false)
       | `Block mark ->
           (match List.nth_opt blocks mark.block_active with
            | None -> (`Unchanged, false)
            | Some current ->
                if expand then
                  match expansion_target mark blocks with
                  | None -> (`Unchanged, true)
                  | Some parent ->
                      let section_origin =
                        if (List.nth blocks parent).heading <> None
                           || current.heading <> None
                        then
                          match mark.section_origin with
                          | Some _ as origin -> origin
                          | None -> Some (mark.block_anchor, mark.block_active)
                        else mark.section_origin
                      in
                      (`Block { mark with block_anchor = parent;
                                          block_active = parent;
                                          section_origin }, true)
                else if mark.block_active <> mark.block_anchor then
                  (`Unchanged, true)
                else
                  (match current.heading with
                   | Some heading ->
                       (`Block { mark with block_anchor = heading;
                                           block_active = heading;
                                           section_origin = None }, true)
                   | None ->
                       (match mark.block_table with
                        | Some table -> (`Table table, true)
                        | None -> (`Unchanged, true)))))

(* move_block: sibling motion (same parent, same heading-ness). *)
let move_block mark blocks motion =
  match List.nth_opt blocks mark.block_active with
  | None -> (mark, [])
  | Some current ->
      let siblings =
        List.filteri
          (fun _ b ->
            b.parent = current.parent
            && (b.heading <> None) = (current.heading <> None))
          blocks
        |> List.mapi (fun _ b -> b)
      in
      let indexed =
        List.filter_map
          (fun (id, b) ->
            if b.parent = current.parent
               && (b.heading <> None) = (current.heading <> None)
            then Some (id, b) else None)
          (List.mapi (fun i b -> (i, b)) blocks)
      in
      let _ = siblings in
      let next =
        match motion with
        | Motion_left ->
            List.fold_left
              (fun acc (id, _) ->
                if id < mark.block_active then Some id else acc)
              None indexed
        | Motion_right ->
            List.find_map
              (fun (id, _) ->
                if id > mark.block_active then Some id else None)
              indexed
        | Motion_rows n when n < 0 ->
            let before =
              List.filter (fun (id, _) -> id < mark.block_active) indexed
            in
            let rec take_last k = function
              | [] -> None
              | [ (id, _) ] -> Some id
              | _ :: t when List.length t >= k -> take_last k t
              | (id, _) :: _ -> Some id
            in
            take_last (abs n) before
        | Motion_rows n ->
            let after =
              List.filter (fun (id, _) -> id > mark.block_active) indexed
            in
            (match List.nth_opt after (abs n - 1) with
             | Some (id, _) -> Some id
             | None ->
                 (match List.rev after with
                  | (id, _) :: _ -> Some id | [] -> None))
        | Motion_beginning | Motion_line_start ->
            (match indexed with (id, _) :: _ -> Some id | [] -> None)
        | Motion_end | Motion_line_end ->
            (match List.rev indexed with (id, _) :: _ -> Some id | [] -> None)
        | Motion_word_forward | Motion_word_backward | Motion_word_end
        | Motion_other_char -> None
      in
      (match next with
       | Some id when id <> mark.block_active
                      && List.nth_opt blocks mark.block_anchor <> None ->
           let anchor =
             match motion with
             | Motion_left | Motion_right | Motion_other_char -> id
             | _ -> mark.block_anchor
           in
           ( { block_anchor = anchor; block_active = id; block_table = None;
               section_origin = None },
             [ "install_blocks" ] )
       | _ -> (mark, []))

(* ---- bottom_pane/shortcut_overlay/keyboard.rs ---- *)

let rows = 6
let nav_start_const = 52
let inner_width_const = nav_start_const + 16
let width_const = inner_width_const + 4
let roomy_width = 92

type geometry = Compact | Roomy

let for_width width = if width >= roomy_width then Roomy else Compact

let geometry_inner_width = function
  | Compact -> inner_width_const
  | Roomy -> roomy_width - 4

let nav_start = function Compact -> nav_start_const | Roomy -> 69

let unshifted = "`1234567890-=[]\\;',./"
let shifted = "~!@#$%^&*()_+{}|:\"<>?"

let unshift ch =
  match String.index_opt shifted ch with
  | Some index -> Some unshifted.[index]
  | None -> None

type keyboard_style = { bg : string; fg : string option; bold : bool }

let blend (r1, g1, b1) (r2, g2, b2) alpha =
  let mix a b =
    int_of_float
      (float_of_int a *. alpha +. float_of_int b *. (1.0 -. alpha) +. 0.5)
  in
  (mix r1 r2, mix g1 g2, mix b1 b2)

let rgb_name (r, g, b) = Printf.sprintf "rgb(%d,%d,%d)" r g b

(* keyboard_styles: [panel; border; cap; bound].  [best_color] maps an
   RGB triple to a terminal color name ("reset"/"indexed"/rgb). *)
let keyboard_styles ~background ~foreground ~best_color ~selection_style
    ~readable_on =
  let terminal_default = { bg = "reset"; fg = None; bold = false } in
  let fallback =
    [ terminal_default; terminal_default; terminal_default; selection_style ]
  in
  match (background, foreground) with
  | None, _ | _, None -> fallback
  | Some background, Some foreground ->
      let panel_rgb = blend foreground background 0.07 in
      let panel_color = best_color panel_rgb in
      if panel_color = "reset" then fallback
      else
        let is_light =
          let r, g, b = background in
          (77 * r + 150 * g + 29 * b) / 256 > 127
        in
        let panel_fill, cap_fill, bound_fill =
          if panel_color = "indexed" then
            let panel, alternate, cap, bound =
              if is_light then
                ((228, 228, 228), (218, 218, 218), (198, 198, 198),
                 (175, 215, 255))
              else
                ((48, 48, 48), (58, 58, 58), (78, 78, 78), (0, 95, 135))
            in
            let panel =
              if best_color panel = best_color background then
                best_color alternate
              else best_color panel
            in
            (panel, best_color cap, best_color bound)
          else
            ( panel_color,
              best_color (blend foreground background 0.22),
              best_color (blend (35, 100, 140) panel_rgb 0.63) )
        in
        let panel = { bg = panel_fill; fg = None; bold = false } in
        let border =
          { panel with
            fg =
              Some
                (readable_on
                   (rgb_name (blend foreground background 0.60))
                   (Some panel_fill)) }
        in
        let cap =
          { bg = cap_fill;
            fg = Some (readable_on (rgb_name foreground) (Some cap_fill));
            bold = false }
        in
        let bound =
          if bound_fill = panel_fill || bound_fill = cap_fill then
            selection_style
          else
            { bg = bound_fill;
              fg =
                Some
                  (readable_on (rgb_name (190, 228, 255))
                     (Some bound_fill));
              bold = true }
        in
        [ panel; border; cap; bound ]
