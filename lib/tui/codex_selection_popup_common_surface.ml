(* Selection popup common rendering: display rows, column
   width derivation, menu surface inset, row state styling,
   item-window computation, wrapped-viewport visibility,
   row rendering plans and height measurement.
   Upstream: bottom_pane/selection_popup_common.rs non-test
   residual body (28 declarations) at 52baeae.  Lines are
   styled span lists; row wrapping / full-line building /
   hyperlink retention are host hooks, while column math,
   window adjustment, clipping and counts follow upstream.
   ococ overlap: tui_dialog list picker shape; column and
   window policy are codex. *)

type span = { span_text : string; span_style : string }
type styled_line = { line_spans : span list; line_style : string }

let span text style = { span_text = text; span_style = style }
let plain_line text = { line_spans = [ span text "" ];
                        line_style = "" }
let line_text line =
  String.concat "" (List.map (fun s -> s.span_text) line.line_spans)
let line_width line = String.length (line_text line)

type generic_display_row = {
  row_name : string;
  (* Rich label already laid out at the picker width,
     including its gutter and links. *)
  row_wrapped_name : styled_line list;
  (* Optional full-width selection treatment; other rows use
     the shared text accent. *)
  row_selection_style : string option;
  row_name_prefix_spans : span list;
  row_display_shortcut : string option;
  row_match_indices : int list option;
  row_description : string option;
  (* Required result identity, retained even when the
     description column hides. *)
  row_category_tag : string option;
  row_disabled_reason : string option;
  row_is_disabled : bool;
  row_wrap_indent : int option;
}

let generic_display_row_default name =
  { row_name = name; row_wrapped_name = [];
    row_selection_style = None; row_name_prefix_spans = [];
    row_display_shortcut = None; row_match_indices = None;
    row_description = None; row_category_tag = None;
    row_disabled_reason = None; row_is_disabled = false;
    row_wrap_indent = None }

type column_width_mode =
  | Auto_visible (* derive from only the visible viewport rows *)
  | Auto_all_rows (* derive from all rows; scrolling is stable *)

type selection_description_layout =
  | Layout_columns
  | Layout_hide_when_narrow of int
  | Layout_selected_below_when_narrow of int

let layout_is_narrow layout width desc_col =
  match layout with
  | Layout_columns -> false
  | Layout_hide_when_narrow min_width
  | Layout_selected_below_when_narrow min_width ->
      let desc_col = min desc_col width in
      width - desc_col < min_width

let layout_should_hide_column layout width desc_col =
  (match layout with Layout_hide_when_narrow _ -> true | _ -> false)
  && layout_is_narrow layout width desc_col

let layout_should_show_selected_below layout width desc_col =
  (match layout with
   | Layout_selected_below_when_narrow _ -> true
   | _ -> false)
  && layout_is_narrow layout width desc_col

type column_width_config = {
  column_mode : column_width_mode;
  name_column_width : int option;
  description_layout : selection_description_layout;
}

let column_width_config_default =
  { column_mode = Auto_visible; name_column_width = None;
    description_layout = Layout_columns }

let with_description_layout config description_layout =
  { config with description_layout }

(* ---- menu surface ---- *)

type rect = { rect_x : int; rect_y : int; rect_width : int;
              rect_height : int }

let menu_surface_inset_v = 1
let menu_surface_inset_h = 2

let menu_surface_inset area =
  { rect_x = area.rect_x + menu_surface_inset_h;
    rect_y = area.rect_y + menu_surface_inset_v;
    rect_width = max 0 (area.rect_width - (2 * menu_surface_inset_h));
    rect_height =
      max 0 (area.rect_height - (2 * menu_surface_inset_v)) }

let menu_surface_padding_height = menu_surface_inset_v * 2

(* render_menu_surface paints the user-message style block
   over [area] (host effect) and returns the inset rect. *)
let render_menu_surface ~paint_block area =
  if area.rect_width <= 0 || area.rect_height <= 0 then area
  else begin
    paint_block area "user_message";
    menu_surface_inset area
  end

(* wrap_styled_line: word-wrap at max(1,width) with empty
   indents; the wrapper itself is a host hook. *)
let wrap_styled_line ~word_wrap_line line width =
  word_wrap_line line (max 1 width)

(* ---- column computation ---- *)

let compute_desc_col rows_all start_idx visible_items content_width
    column_width =
  if content_width <= 1 then 0
  else
    (* Leave at least 30% of the content width available for
       descriptions. *)
    let max_desc_col = max 0 (content_width - 1) in
    let max_auto_desc_col =
      min max_desc_col (max 1 (content_width * 70 / 100))
    in
    let start, count =
      match column_width.column_mode with
      | Auto_visible -> (start_idx, visible_items)
      | Auto_all_rows -> (0, List.length rows_all)
    in
    let max_name_width =
      rows_all
      |> List.filteri (fun i _ -> i >= start && i < start + count)
      |> List.map (fun row ->
             let spans =
               row.row_name_prefix_spans
               @ [ span row.row_name "" ]
               @ (if row.row_disabled_reason <> None then
                    [ span " (disabled)" "dim" ]
                  else [])
             in
             line_width { line_spans = spans; line_style = "" })
      |> List.fold_left max 0
    in
    let desc_col =
      min
        ((match column_width.name_column_width with
          | Some width -> max width max_name_width
          | None -> max_name_width)
         + 2)
        max_auto_desc_col
    in
    if
      layout_should_hide_column column_width.description_layout
        content_width desc_col
    then 0
    else desc_col

type scroll_state = {
  scroll_top : int;
  selected_idx : int option;
}

let compute_item_window_start rows_all state max_items =
  let len = List.length rows_all in
  if len = 0 || max_items = 0 then 0
  else
    let start_idx = min state.scroll_top (len - 1) in
    match state.selected_idx with
    | None -> start_idx
    | Some sel ->
        if sel < start_idx then sel
        else
          let bottom = start_idx + max 0 (max_items - 1) in
          if sel > bottom then sel + 1 - max_items else start_idx

let should_show_selected_description_below rows_all state
    max_results width column_width =
  if rows_all = [] then false
  else
    let visible_items = min max_results (List.length rows_all) in
    let start_idx =
      compute_item_window_start rows_all state visible_items
    in
    let desc_col =
      compute_desc_col rows_all start_idx visible_items width
        column_width
    in
    layout_should_show_selected_below
      column_width.description_layout width desc_col

let wrap_indent row desc_col max_width =
  let max_indent = max 0 (max_width - 1) in
  let indent =
    match row.row_wrap_indent with
    | Some indent -> indent
    | None ->
        if desc_col = 0 then
          line_width
            { line_spans = row.row_name_prefix_spans;
              line_style = "" }
        else if row.row_description <> None
                || row.row_disabled_reason <> None
        then desc_col
        else 0
  in
  min indent max_indent

let should_wrap_name_in_column row =
  (* Plain option rows that opt into wrapped labels;
     styled/fuzzy-matched rows use the combined-line path. *)
  row.row_wrap_indent <> None
  && row.row_description <> None
  && row.row_disabled_reason = None
  && row.row_match_indices = None
  && row.row_display_shortcut = None
  && row.row_category_tag = None
  && row.row_name_prefix_spans = []

(* apply_row_state_style: selected rows take the accent (or
   the row selection style with readable foreground);
   disabled rows dim.  Style tags encode modifiers. *)
let apply_row_state_style lines selected is_disabled
    selection_style =
  let lines =
    if not selected then lines
    else
      List.map
        (fun line ->
          let line =
            match selection_style with
            | Some style -> { line with line_style = style }
            | None -> line
          in
          { line with
            line_spans =
              List.map
                (fun s ->
                  match selection_style with
                  | None -> { s with span_style = "accent" }
                  | Some style ->
                      let secondary =
                        String.length s.span_style >= 3
                        && String.sub s.span_style
                             (String.length s.span_style - 3) 3
                           = "dim"
                      in
                      { s with
                        span_style =
                          style
                          ^ (if secondary then "|not_bold"
                             else "") })
                line.line_spans })
        lines
  in
  if not is_disabled then lines
  else
    List.map
      (fun line ->
        { line with
          line_spans =
            List.map
              (fun s ->
                { s with
                  span_style =
                    (if s.span_style = "" then "dim"
                     else s.span_style ^ "|dim") })
              line.line_spans })
      lines

(* ---- wrapped viewport ---- *)

type wrapped_viewport = {
  viewport_width : int;
  viewport_height : int;
  viewport_description_layout : selection_description_layout;
}

let is_selected_visible_in_wrapped_viewport ~wrap_row_lines
    rows_all start_idx max_items selected_idx desc_col viewport =
  if viewport.viewport_height = 0 then false
  else
    let rec go used_lines idx rows =
      match rows with
      | [] -> false
      | row :: rest ->
          if idx >= start_idx + max_items then false
          else
            let row_lines =
              max 1
                (List.length
                   (wrap_row_lines row desc_col
                      viewport.viewport_width
                      viewport.viewport_description_layout))
            in
            (* Always show the first row, even if it overflows
               the viewport. *)
            if used_lines > 0
               && used_lines + row_lines > viewport.viewport_height
            then false
            else if idx = selected_idx then true
            else
              let used_lines = used_lines + row_lines in
              if used_lines >= viewport.viewport_height then false
              else go used_lines (idx + 1) rest
    in
    go 0 start_idx
      (List.filteri (fun i _ -> i >= start_idx) rows_all)

let adjust_start_for_wrapped_selection_visibility ~wrap_row_lines
    rows_all state max_items desc_measure_items width
    viewport_height column_width =
  let start_idx =
    compute_item_window_start rows_all state max_items
  in
  match state.selected_idx with
  | None -> start_idx
  | Some sel ->
      if viewport_height = 0 then start_idx
      else
        (* If wrapped row heights push the selected item out
           of view, advance the item window until visible. *)
        let rec go start_idx =
          if start_idx >= sel then start_idx
          else
            let desc_col =
              compute_desc_col rows_all start_idx
                desc_measure_items width column_width
            in
            if
              is_selected_visible_in_wrapped_viewport
                ~wrap_row_lines rows_all start_idx max_items sel
                desc_col
                { viewport_width = width;
                  viewport_height;
                  viewport_description_layout =
                    column_width.description_layout }
            then start_idx
            else go (start_idx + 1)
        in
        go start_idx

(* ---- rendering plans ---- *)

type rendered_rows = {
  rendered_lines : int;
  rendered_items : int;
  has_above : bool;
  (* Includes a description whose final wrapped lines were
     clipped. *)
  has_below : bool;
  rendered_plan : styled_line list;
}

let rendered_rows_default =
  { rendered_lines = 0; rendered_items = 0; has_above = false;
    has_below = false; rendered_plan = [] }

let styled_row_lines ~wrap_row_lines row selected desc_col width
    description_layout =
  let lines = wrap_row_lines row desc_col width description_layout in
  List.concat_map
    (fun line ->
      apply_row_state_style [ line ]
        (selected && not row.row_is_disabled)
        row.row_is_disabled row.row_selection_style)
    lines

let render_rows_inner ~wrap_row_lines area rows_all state
    max_results empty_message column_width =
  if rows_all = [] then
    (* Count the placeholder line only when there is vertical
       space to draw it. *)
    { rendered_rows_default with
      rendered_lines = (if area.rect_height > 0 then 1 else 0);
      rendered_plan =
        (if area.rect_height > 0 then
           [ { line_spans = [ span empty_message "dim|italic" ];
               line_style = "" } ]
         else []) }
  else
    let max_items = min max_results (List.length rows_all) in
    if max_items = 0 then rendered_rows_default
    else
      let desc_measure_items =
        min max_items (max 1 area.rect_height)
      in
      let start_idx =
        adjust_start_for_wrapped_selection_visibility
          ~wrap_row_lines rows_all state max_items
          desc_measure_items area.rect_width area.rect_height
          column_width
      in
      let desc_col =
        compute_desc_col rows_all start_idx desc_measure_items
          area.rect_width column_width
      in
      let bottom = area.rect_y + area.rect_height in
      let rec go cur_y rendered plan clipped items idx rows =
        match rows with
        | [] -> (rendered, plan, clipped, items)
        | _ when idx >= start_idx + max_items ->
            (rendered, plan, clipped, items)
        | _ when cur_y >= bottom -> (rendered, plan, clipped, items)
        | row :: rest ->
            let wrapped =
              styled_row_lines ~wrap_row_lines row
                (state.selected_idx = Some idx)
                desc_col area.rect_width
                column_width.description_layout
            in
            let clipped =
              clipped
              || List.length wrapped > max 0 (bottom - cur_y)
            in
            let take = min (List.length wrapped) (bottom - cur_y) in
            let taken =
              List.filteri (fun i _ -> i < take) wrapped
            in
            go (cur_y + take) (rendered + take) (plan @ taken)
              clipped
              (items + (if take > 0 then 1 else 0))
              (idx + 1) rest
      in
      let rendered, plan, clipped, items =
        go area.rect_y 0 [] false 0 start_idx
          (List.filteri (fun i _ -> i >= start_idx) rows_all)
      in
      { rendered_lines = rendered; rendered_items = items;
        has_above = start_idx > 0;
        has_below =
          clipped || start_idx + items < List.length rows_all;
        rendered_plan = plan }

let render_rows ~wrap_row_lines area rows_all state max_results
    empty_message =
  (render_rows_inner ~wrap_row_lines area rows_all state
     max_results empty_message column_width_config_default)
    .rendered_lines

let render_rows_with_col_width_mode ~wrap_row_lines area rows_all
    state max_results empty_message column_width =
  render_rows_inner ~wrap_row_lines area rows_all state max_results
    empty_message column_width

let render_rows_single_line_with_col_width_mode ~build_full_line
    ~truncate_line area rows_all state max_results empty_message
    column_width =
  if rows_all = [] then
    { rendered_rows_default with
      rendered_lines = (if area.rect_height > 0 then 1 else 0);
      rendered_plan =
        (if area.rect_height > 0 then
           [ { line_spans = [ span empty_message "dim|italic" ];
               line_style = "" } ]
         else []) }
  else
    let visible_items =
      min max_results
        (min (List.length rows_all) (max 1 area.rect_height))
    in
    let start_idx =
      compute_item_window_start rows_all state visible_items
    in
    let desc_col =
      compute_desc_col rows_all start_idx visible_items
        area.rect_width column_width
    in
    let bottom = area.rect_y + area.rect_height in
    let rec go cur_y rendered plan idx rows =
      match rows with
      | [] -> (rendered, plan)
      | _ when idx >= start_idx + visible_items -> (rendered, plan)
      | _ when cur_y >= bottom -> (rendered, plan)
      | row :: rest ->
          let full_line =
            build_full_line row desc_col area.rect_width
              column_width.description_layout
          in
          let styled =
            match
              apply_row_state_style [ full_line ]
                (state.selected_idx = Some idx
                 && not row.row_is_disabled)
                row.row_is_disabled row.row_selection_style
            with
            | line :: _ -> line
            | [] -> full_line
          in
          let truncated =
            truncate_line styled area.rect_width
          in
          go (cur_y + 1) (rendered + 1) (plan @ [ truncated ])
            (idx + 1) rest
    in
    let rendered, plan =
      go area.rect_y 0 [] start_idx
        (List.filteri (fun i _ -> i >= start_idx) rows_all)
    in
    { rendered_lines = rendered; rendered_items = rendered;
      has_above = start_idx > 0;
      has_below = start_idx + rendered < List.length rows_all;
      rendered_plan = plan }

(* ---- height measurement ---- *)

let measure_rows_height_inner ~wrap_row_lines rows_all state
    max_results width column_width =
  if rows_all = [] then 1 (* placeholder "no matches" line *)
  else
    (* Match the renderer's full row width so exact-fit
       descriptions do not reserve an extra line. *)
    let content_width = max 1 width in
    let visible_items = min max_results (List.length rows_all) in
    let start_idx =
      compute_item_window_start rows_all state visible_items
    in
    let desc_col =
      compute_desc_col rows_all start_idx visible_items
        content_width column_width
    in
    let total =
      rows_all
      |> List.filteri (fun i _ ->
             i >= start_idx && i < start_idx + visible_items)
      |> List.fold_left
           (fun acc row ->
             acc
             + List.length
                 (wrap_row_lines row desc_col content_width
                    column_width.description_layout))
           0
    in
    max 1 total

let measure_rows_height ~wrap_row_lines rows_all state max_results
    width =
  measure_rows_height_inner ~wrap_row_lines rows_all state
    max_results width column_width_config_default

let measure_rows_height_with_col_width_mode ~wrap_row_lines
    rows_all state max_results width column_width =
  measure_rows_height_inner ~wrap_row_lines rows_all state
    max_results width column_width
