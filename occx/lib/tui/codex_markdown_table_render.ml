(* Markdown table accumulation and layout.
   Upstream: markdown_render.rs table pipeline (TableCell,
   TableState, metrics, width allocation, row/separator/
   pipe rendering, spillover detection) at 52baeae.
   Cells are styled span lines; key/value record fallback
   is the host hook below with upstream decision inputs.
   ococ overlap: tui_message table shapes; column
   classification and shrink priority are codex. *)

module Wrapping = Codex_wrapping_url_surface

type span = Wrapping.span
type line = Wrapping.line

let span text style : span = { Wrapping.text; style }
let line_of_spans spans : line = { Wrapping.spans; line_style = "" }
let line_text line = Wrapping.line_text line

let table_column_gap = 2
let table_cell_padding = 1
let table_header_separator_char = "\xe2\x94\x81"
let table_body_separator_char = "\xe2\x94\x80"

type alignment = Align_none | Align_left | Align_center | Align_right

type hyperlink = {
  columns : int * int;
  destination : string;
}

type hyperlink_line = {
  hl_line : line;
  mutable hyperlinks : hyperlink list;
}

let hyperlink_line_new hl_line = { hl_line; hyperlinks = [] }
let hyperlink_line_default () = hyperlink_line_new Wrapping.empty_line

type span_columns = {
  mutable measured_spans : int;
  mutable width : int;
}

let span_columns_default () = { measured_spans = 0; width = 0 }

let spans_display_width spans =
  List.fold_left
    (fun acc (s : span) -> acc + Wrapping.display_width s.Wrapping.text)
    0 spans

let line_display_width line = spans_display_width line.Wrapping.spans

let measure_columns columns line =
  let spans = line.hl_line.Wrapping.spans in
  let fresh =
    List.filteri (fun idx _ -> idx >= columns.measured_spans) spans
  in
  columns.width <- columns.width + spans_display_width fresh;
  columns.measured_spans <- List.length spans;
  columns.width

let append_annotated columns line appended =
  (if appended.hyperlinks <> [] then
    let shift = measure_columns columns line in
    line.hyperlinks <-
      line.hyperlinks
      @ List.map
          (fun (link : hyperlink) ->
            { link with
              columns =
                (fst link.columns + shift, snd link.columns + shift) })
          appended.hyperlinks);
  { line with
    hl_line =
      line_of_spans
        (line.hl_line.Wrapping.spans
         @ appended.hl_line.Wrapping.spans) }

type table_cell = {
  mutable cell_lines : hyperlink_line list;
  mutable copies : string list;
  mutable columns : span_columns;
}

let table_cell_default () =
  { cell_lines = []; copies = []; columns = span_columns_default () }

let ensure_line cell =
  if cell.cell_lines = [] then (
    cell.cell_lines <- [ hyperlink_line_default () ];
    cell.copies <- cell.copies @ [ "" ])

let push_annotated cell appended _inline =
  ensure_line cell;
  (match List.rev cell.copies with
   | _ :: rest ->
       cell.copies <-
         List.rev
           (String.concat ""
              (List.map
                 (fun (s : span) -> s.Wrapping.text)
                 appended.hl_line.Wrapping.spans)
            :: rest)
   | [] -> ());
  match List.rev cell.cell_lines with
  | last :: rest ->
      cell.cell_lines <-
        List.rev (append_annotated cell.columns last appended :: rest)
  | [] -> ()

let cell_hard_break cell =
  cell.cell_lines <- cell.cell_lines @ [ hyperlink_line_default () ];
  cell.copies <- cell.copies @ [ "" ];
  cell.columns <- span_columns_default ()

let plain_text cell =
  String.concat " "
    (List.map (fun line -> line_text line.hl_line) cell.cell_lines)

type table_body_row = {
  row_cells : table_cell list;
  has_table_pipe_syntax : bool;
}

type table_state = {
  alignments : alignment list;
  mutable header : table_cell list option;
  mutable rows : table_body_row list;
  mutable current_row : table_cell list option;
  mutable current_row_has_table_pipe_syntax : bool;
  mutable current_cell : table_cell option;
  mutable in_header : bool;
}

let table_state_new alignments =
  { alignments;
    header = None;
    rows = [];
    current_row = None;
    current_row_has_table_pipe_syntax = false;
    current_cell = None;
    in_header = false }

type rendered_table_lines = {
  table_lines : hyperlink_line list;
  table_lines_prewrapped : bool;
  spillover_lines : hyperlink_line list;
}

type table_column_kind = Narrative | Token_heavy | Compact

type table_column_metrics = {
  max_width : int;
  header_token_width : int;
  body_token_width : int;
  kind : table_column_kind;
}

let cell_display_width cell =
  List.fold_left
    (fun acc line -> max acc (line_display_width line.hl_line))
    0 cell.cell_lines

(* Rust str::split_whitespace: Unicode White_Space
   separators (tabs, newlines, NBSP, ideographic space),
   not just ' '; empty pieces dropped. *)
let split_whitespace text =
  List.map
    (fun (start, stop) -> String.sub text start (stop - start))
    (Codex_bidi_masking.whitespace_tokens text)

(* Rust str::trim / trim_end: Unicode White_Space. *)
let trim_whitespace_bounds text =
  let cps = Array.of_list (Codex_fuzzy_match.codepoints text) in
  let offs = Array.make (Array.length cps + 1) 0 in
  Array.iteri
    (fun i cp ->
      offs.(i + 1) <- offs.(i) + Codex_unicode_context.utf8_len cp)
    cps;
  let lo = ref 0 and hi = ref (Array.length cps) in
  while !lo < !hi && Codex_bidi_masking.is_whitespace cps.(!lo) do
    incr lo
  done;
  while !hi > !lo && Codex_bidi_masking.is_whitespace cps.(!hi - 1) do
    decr hi
  done;
  (offs.(!lo), offs.(!hi))

let trim_whitespace text =
  let lo, hi = trim_whitespace_bounds text in
  String.sub text lo (hi - lo)

let trim_end_whitespace text =
  let _, hi = trim_whitespace_bounds text in
  String.sub text 0 hi

let longest_token_width text =
  List.fold_left
    (fun acc token -> max acc (Wrapping.display_width token))
    0 (split_whitespace text)

let normalize_row row column_count =
  let truncated =
    List.filteri (fun idx _ -> idx < column_count) row
  in
  truncated
  @ List.init
      (max 0 (column_count - List.length truncated))
      (fun _ -> table_cell_default ())

let collect_table_column_metrics header rows column_count =
  List.init column_count (fun column ->
      let header_cell = List.nth header column in
      let header_plain = plain_text header_cell in
      let header_token_width = longest_token_width header_plain in
      let max_width = ref (cell_display_width header_cell) in
      let body_token_width = ref 0 in
      let body_token_count = ref 0 in
      let long_body_token_count = ref 0 in
      let total_words = ref 0 in
      let total_cells = ref 0 in
      let total_cell_width = ref 0 in
      List.iter
        (fun row ->
          let cell = List.nth row column in
          max_width := max !max_width (cell_display_width cell);
          let plain = plain_text cell in
          let tokens = split_whitespace plain in
          List.iter
            (fun token ->
              let token_width = Wrapping.display_width token in
              body_token_width := max !body_token_width token_width;
              if token_width >= 20 then incr long_body_token_count)
            tokens;
          if tokens <> [] then (
            body_token_count := !body_token_count + List.length tokens;
            total_words := !total_words + List.length tokens;
            incr total_cells;
            total_cell_width :=
              !total_cell_width + Wrapping.display_width plain))
        rows;
      let avg_words =
        if !total_cells = 0 then
          float_of_int (List.length (split_whitespace header_plain))
        else float_of_int !total_words /. float_of_int !total_cells
      in
      let avg_width =
        if !total_cells = 0 then
          float_of_int (Wrapping.display_width header_plain)
        else
          float_of_int !total_cell_width /. float_of_int !total_cells
      in
      let kind =
        if
          !long_body_token_count > 0
          && !long_body_token_count
             >= !body_token_count - !long_body_token_count
        then Token_heavy
        else if avg_words >= 4.0 || avg_width >= 28.0 then Narrative
        else Compact
      in
      { max_width = !max_width;
        header_token_width;
        body_token_width = !body_token_width;
        kind })

let preferred_column_floor metrics min_column_width =
  let token_target =
    match metrics.kind with
    | Narrative | Token_heavy -> 16
    | Compact ->
        max metrics.header_token_width
          (min metrics.body_token_width 16)
  in
  min (max token_target min_column_width) metrics.max_width

let shrink_columns widths floors metrics amount =
  let widths = Array.of_list widths in
  let floors = Array.of_list floors in
  let metrics = Array.of_list metrics in
  let amount = ref amount in
  List.iter
    (fun kind ->
      if !amount > 0 then
        let slack idx = max 0 (widths.(idx) - floors.(idx)) in
        let indices =
          List.filter
            (fun idx -> metrics.(idx).kind = kind)
            (List.init (Array.length widths) (fun idx -> idx))
        in
        let slack_total =
          List.fold_left (fun acc idx -> acc + slack idx) 0 indices
        in
        let to_remove = min !amount slack_total in
        if to_remove > 0 then (
          let low = ref 0 in
          let high =
            ref
              (List.fold_left
                 (fun acc idx -> max acc (slack idx))
                 0 indices)
          in
          while !low < !high do
            let cap = !low + ((!high - !low) / 2) in
            let removed =
              List.fold_left
                (fun acc idx -> acc + max 0 (slack idx - cap))
                0 indices
            in
            if removed > to_remove then low := cap + 1
            else high := cap
          done;
          let cap = !low in
          let removed = ref 0 in
          List.iter
            (fun idx ->
              let reduction = max 0 (slack idx - cap) in
              widths.(idx) <- widths.(idx) - reduction;
              removed := !removed + reduction)
            indices;
          let remainder = ref (to_remove - !removed) in
          List.iter
            (fun idx ->
              if !remainder > 0 && slack idx = cap then (
                widths.(idx) <- widths.(idx) - 1;
                decr remainder))
            indices;
          amount := !amount - to_remove))
    [ Token_heavy; Narrative; Compact ];
  (Array.to_list widths, !amount)

let compute_column_widths metrics available_width =
  let min_column_width = 3 in
  let widths =
    List.map
      (fun col -> max col.max_width min_column_width)
      metrics
  in
  match available_width with
  | None -> Some widths
  | Some max_width ->
      if max_width < List.length metrics * min_column_width then
        None
      else
        let floors =
          List.map
            (fun col -> preferred_column_floor col min_column_width)
            metrics
        in
        let floor_total = List.fold_left ( + ) 0 floors in
        let floors =
          if floor_total > max_width then
            fst
              (shrink_columns floors
                 (List.map (fun _ -> min_column_width) floors)
                 metrics (floor_total - max_width))
          else floors
        in
        let total_width = List.fold_left ( + ) 0 widths in
        if total_width > max_width then
          let shrunk, remaining =
            shrink_columns widths floors metrics
              (total_width - max_width)
          in
          if remaining > 0 then None else Some shrunk
        else Some widths

let render_table_separator column_widths separator_char style =
  let gap = String.make table_column_gap ' ' in
  let text =
    String.concat gap
      (List.map
         (fun width ->
           String.concat ""
             (List.init
                (width + (table_cell_padding * 2))
                (fun _ -> separator_char)))
         column_widths)
  in
  hyperlink_line_new (line_of_spans [ span text style ])

let wrap_cell cell width =
  if cell.cell_lines = [] then [ hyperlink_line_default () ]
  else
    let wrapped =
      List.concat_map
        (fun source_line ->
          let rendered =
            Wrapping.word_wrap_line source_line.hl_line
              (Wrapping.options_new (max 1 width))
          in
          if rendered = [] then [ source_line ]
          else List.map hyperlink_line_new rendered)
        cell.cell_lines
    in
    if wrapped = [] then [ hyperlink_line_default () ] else wrapped

let render_table_row row column_widths alignments row_style =
  let wrapped_cells =
    List.map2 wrap_cell row column_widths
  in
  let row_height =
    List.fold_left
      (fun acc lines -> max acc (List.length lines))
      1 wrapped_cells
  in
  List.init row_height (fun row_line ->
      let last_visible =
        let rec go idx acc = function
          | [] -> acc
          | lines :: rest ->
              let visible =
                match List.nth_opt lines row_line with
                | Some line ->
                    line_display_width line.hl_line > 0
                | None -> false
              in
              go (idx + 1) (if visible then Some idx else acc) rest
        in
        go 0 None wrapped_cells
      in
      match last_visible with
      | None ->
          let line =
            match
              List.find_map
                (fun lines -> List.nth_opt lines row_line)
                wrapped_cells
            with
            | Some line -> line
            | None -> hyperlink_line_default ()
          in
          { line with
            hl_line = { line.hl_line with Wrapping.line_style = row_style } }
      | Some last_visible_column ->
          let spans = ref [] in
          let hyperlinks = ref [] in
          let column_start = ref 0 in
          List.iteri
            (fun column width ->
              if column <= last_visible_column then (
                spans :=
                  !spans
                  @ [ span (String.make table_cell_padding ' ') "" ];
                column_start :=
                  !column_start + table_cell_padding;
                let line =
                  match
                    List.nth_opt
                      (List.nth wrapped_cells column)
                      row_line
                  with
                  | Some line -> line
                  | None -> hyperlink_line_default ()
                in
                let line_width = line_display_width line.hl_line in
                let remaining = max 0 (width - line_width) in
                let left_padding, right_padding =
                  match List.nth alignments column with
                  | Align_left | Align_none -> (0, remaining)
                  | Align_center ->
                      (remaining / 2, remaining - (remaining / 2))
                  | Align_right -> (remaining, 0)
                in
                if left_padding > 0 then
                  spans :=
                    !spans
                    @ [ span (String.make left_padding ' ') "" ];
                hyperlinks :=
                  !hyperlinks
                  @ List.map
                      (fun (link : hyperlink) ->
                        { link with
                          columns =
                            ( fst link.columns + !column_start
                              + left_padding,
                              snd link.columns + !column_start
                              + left_padding ) })
                      line.hyperlinks;
                spans := !spans @ line.hl_line.Wrapping.spans;
                let is_last = column = last_visible_column in
                if right_padding > 0 && not is_last then
                  spans :=
                    !spans
                    @ [ span (String.make right_padding ' ') "" ];
                if not is_last then
                  spans :=
                    !spans
                    @ [ span
                          (String.make table_cell_padding ' ')
                          "";
                        span (String.make table_column_gap ' ') "" ];
                column_start :=
                  !column_start + width + table_cell_padding
                  + table_column_gap))
            column_widths;
          { hl_line =
              { Wrapping.spans = !spans; line_style = row_style };
            hyperlinks = !hyperlinks })

let alignments_to_pipe_delimiter alignments =
  "|"
  ^ String.concat "|"
      (List.map
         (function
           | Align_left -> ":---"
           | Align_center -> ":---:"
           | Align_right -> "---:"
           | Align_none -> "---")
         alignments)
  ^ "|"

let row_to_pipe_line row =
  let spans = ref [ span "|" "" ] in
  List.iter
    (fun cell ->
      spans := !spans @ [ span " " "" ];
      List.iteri
        (fun index line ->
          if index > 0 then spans := !spans @ [ span " " "" ];
          let text = line_text line.hl_line in
          let escaped =
            String.concat "\\|" (String.split_on_char '|' text)
          in
          spans := !spans @ [ span escaped "" ])
        cell.cell_lines;
      spans := !spans @ [ span " |" "" ])
    row;
  hyperlink_line_new (line_of_spans !spans)

let render_table_pipe_fallback header rows alignments =
  row_to_pipe_line header
  :: hyperlink_line_new
       (line_of_spans
          [ span (alignments_to_pipe_delimiter alignments) "" ])
  :: List.map row_to_pipe_line rows

let first_non_empty_only_text row =
  match row with
  | [] -> None
  | first :: rest ->
      let first_text = plain_text first in
      (* Upstream str::trim is Unicode White_Space, not
         OCaml String.trim (ASCII only). *)
      if trim_whitespace first_text = "" then None
      else if
        List.for_all
          (fun cell -> trim_whitespace (plain_text cell) = "")
          rest
      then Some first_text
      else None

let looks_like_html_content text =
  let len = String.length text in
  let rec go idx =
    if idx >= len then false
    else if text.[idx] <> '<' then go (idx + 1)
    else
      let tag_start =
        if
          idx + 1 < len
          && (text.[idx + 1] = '/' || text.[idx + 1] = '!')
        then idx + 2
        else idx + 1
      in
      if
        tag_start < len
        && ((text.[tag_start] >= 'a' && text.[tag_start] <= 'z')
            || (text.[tag_start] >= 'A' && text.[tag_start] <= 'Z'))
        && String.contains_from text tag_start '>'
      then true
      else go (idx + 1)
  in
  go 0

let looks_like_html_label_line text =
  let trimmed = trim_whitespace text in
  let len = String.length trimmed in
  if len = 0 || trimmed.[len - 1] <> ':' then false
  else
    (* trim_end_matches(':') strips every trailing colon. *)
    let rec strip idx =
      if idx > 0 && trimmed.[idx - 1] = ':' then strip (idx - 1)
      else idx
    in
    let prefix =
      trim_whitespace (String.sub trimmed 0 (strip len))
    in
    List.exists
      (fun word -> String.lowercase_ascii word = "html")
      (split_whitespace prefix)

let is_spillover_row row next_row =
  match first_non_empty_only_text row.row_cells with
  | None -> false
  | Some first_text ->
      if
        List.length row.row_cells = 1
        && not row.has_table_pipe_syntax
      then true
      else if looks_like_html_content first_text then true
      else
        let trimmed_end = trim_end_whitespace first_text in
        if
          trimmed_end <> ""
          && trimmed_end.[String.length trimmed_end - 1] = ':'
        then
          let next_html =
            match next_row with
            | Some next -> (
                match first_non_empty_only_text next.row_cells with
                | Some text -> looks_like_html_content text
                | None -> false)
            | None -> false
          in
          if next_html then true
          else
            next_row = None && looks_like_html_label_line first_text
        else false

(* Key/value record fallback: host hook receives the same
   decision inputs as table_key_value upstream. *)
let should_render_records_hook :
    (table_cell list list -> int list -> table_column_metrics list
     -> bool)
    ref =
  ref (fun _rows _widths _metrics -> false)

let render_records_hook :
    (table_cell list -> table_cell list list
     -> table_column_metrics list -> int option -> string -> string
     -> hyperlink_line list)
    ref =
  ref
    (fun header rows _metrics _width _header_style _separator_style ->
      List.concat_map
        (fun row ->
          List.map2
            (fun header_cell cell ->
              hyperlink_line_new
                (line_of_spans
                   [ span
                       (plain_text header_cell ^ ": "
                        ^ plain_text cell)
                       "" ]))
            header row)
        rows)

let render_table_lines state ~available_width ~available_record_width
    ~header_style ~separator_style =
  let column_count = List.length state.alignments in
  if column_count = 0 then
    { table_lines = [];
      table_lines_prewrapped = true;
      spillover_lines = [] }
  else
    let spillover_rows = ref [] in
    let rows = ref [] in
    List.iteri
      (fun row_idx row ->
        let next_row = List.nth_opt state.rows (row_idx + 1) in
        if column_count > 1 && is_spillover_row row next_row then
          (match row.row_cells with
           | first :: _ -> spillover_rows := !spillover_rows @ [ first ]
           | [] -> ())
        else rows := !rows @ [ row.row_cells ])
      state.rows;
    let header =
      normalize_row
        (match state.header with
         | Some header -> header
         | None ->
             List.init column_count (fun _ -> table_cell_default ()))
        column_count
    in
    let rows =
      List.map (fun row -> normalize_row row column_count) !rows
    in
    List.iter
      (fun row -> List.iter ensure_line row)
      (header :: rows);
    let metrics =
      collect_table_column_metrics header rows column_count
    in
    let widths = compute_column_widths metrics available_width in
    let spillover_lines =
      List.concat_map (fun cell -> cell.cell_lines) !spillover_rows
    in
    match widths with
    | None ->
        if rows <> [] then
          { table_lines =
              !render_records_hook header rows metrics
                available_record_width header_style separator_style;
            table_lines_prewrapped = true;
            spillover_lines }
        else
          { table_lines =
              render_table_pipe_fallback header rows
                state.alignments;
            table_lines_prewrapped = false;
            spillover_lines }
    | Some column_widths ->
        if !should_render_records_hook rows column_widths metrics
        then
          { table_lines =
              !render_records_hook header rows metrics
                available_record_width header_style separator_style;
            table_lines_prewrapped = true;
            spillover_lines }
        else
          let out = ref [] in
          out :=
            render_table_row header column_widths state.alignments
              header_style;
          out :=
            !out
            @ [ render_table_separator column_widths
                  table_header_separator_char separator_style ];
          List.iteri
            (fun row_idx row ->
              out :=
                !out
                @ render_table_row row column_widths
                    state.alignments "";
              if row_idx + 1 < List.length rows then
                out :=
                  !out
                  @ [ render_table_separator column_widths
                        table_body_separator_char separator_style ])
            rows;
          { table_lines = !out;
            table_lines_prewrapped = true;
            spillover_lines }
