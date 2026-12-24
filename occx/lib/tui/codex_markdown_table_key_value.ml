(* Vertical key/value rendering for markdown tables that
   no longer scan well as grids.
   Upstream: codex-rs/tui/src/markdown_render/
   table_key_value.rs at 52baeae, whole body (19 residual
   declarations).  Cells are hyperlink lines; copy-source
   record_row tagging is carried on each output line.
   ococ overlap: lib/tui_message.ml markdown table kernel. *)

open Codex_style

let field_leading_padding = 1
let field_gap = 2
let min_value_width = 3
let min_aligned_compact_value_width = 12
let min_aligned_expansive_value_width = 24
let min_scannable_narrative_width = 12
let min_scannable_token_heavy_width = 12
let cramped_expansive_cell_lines = 4
let catastrophic_narrative_cell_lines = 7
let stacked_value_indent = 2
let table_body_separator_char = "\xe2\x94\x80"

type table_column_kind = Compact | Token_heavy | Narrative

type table_column_metrics = { kind : table_column_kind }

type hyperlink_line = {
  line : line;
  hyperlinks : (int * int) list;
  mutable record_row : int option;
}

type table_cell = { lines : hyperlink_line list }

let plain_text cell =
  String.concat " "
    (List.map (fun l -> line_text l.line) cell.lines)

let line_width l =
  Codex_effort_status_line_transition.line_width l.line

let cell_width cell =
  List.fold_left (fun acc l -> max acc (line_width l)) 0 cell.lines

let widest_line_width lines =
  List.fold_left (fun acc l -> max acc (line_width l)) 0 lines

let wrap_cell cell width =
  if cell.lines = [] then
    [ { line = []; hyperlinks = []; record_row = None } ]
  else
    let wrapped =
      List.concat_map
        (fun source_line ->
          let rendered =
            Codex_text.wrap_text
              (Codex_text.wrap_options (max 1 width))
              (line_text source_line.line)
          in
          if rendered = [] then [ source_line ]
          else
            List.map
              (fun text ->
                { line = [ span text ]; hyperlinks = [];
                  record_row = source_line.record_row })
              rendered)
        cell.lines
    in
    if wrapped = [] then
      [ { line = []; hyperlinks = []; record_row = None } ]
    else wrapped

let split_whitespace text =
  let rec go acc current i =
    if i >= String.length text then
      List.rev
        (if current = "" then acc else current :: acc)
    else
      let c = text.[i] in
      if c = ' ' || c = '\t' || c = '\n' || c = '\r' then
        go
          (if current = "" then acc else current :: acc)
          "" (i + 1)
      else go acc (current ^ String.make 1 c) (i + 1)
  in
  go [] "" 0

let zip3 a b c =
  let rec go acc = function
    | x :: xs, y :: ys, z :: zs -> go ((x, y, z) :: acc) (xs, ys, zs)
    | _ -> List.rev acc
  in
  go [] (a, b, c)

let expansive_cells_are_starved row column_widths metrics =
  let expansive_cells =
    zip3 row column_widths metrics
    |> List.filter (fun (_, _, m) -> m.kind <> Compact)
    |> List.map (fun (cell, width, m) ->
           (m.kind, width, List.length (wrap_cell cell width)))
  in
  List.length
    (List.filter
       (fun (_, _, height) ->
         height >= cramped_expansive_cell_lines)
       expansive_cells)
  >= 2
  || List.exists
       (fun (kind, width, height) ->
         kind = Narrative
         && width < min_scannable_narrative_width
         && height >= catastrophic_narrative_cell_lines)
       expansive_cells

(* Switch modes after enough records contain values the
   grid can no longer present in useful chunks or expansive
   content collapses into tall strips. *)
let should_render_records rows column_widths metrics =
  if rows = [] then false
  else
    let affected_rows =
      List.length
        (List.filter
           (fun row ->
             let contains_fragmented_value =
               List.exists
                 (fun (cell, width, m) ->
                   let has_fragmented_token =
                     List.exists
                       (fun token ->
                         Codex_text.display_width token > width)
                       (split_whitespace (plain_text cell))
                   in
                   match m.kind with
                   | Compact -> has_fragmented_token
                   | Token_heavy ->
                       width < min_scannable_token_heavy_width
                       && has_fragmented_token
                   | Narrative -> false)
                 (zip3 row column_widths metrics)
             in
             contains_fragmented_value
             || expansive_cells_are_starved row column_widths metrics)
           rows)
    in
    let threshold =
      if List.length rows = 1 then 1
      else max 2 ((List.length rows + 2) / 3)
    in
    affected_rows >= threshold

let join_lines prefix line =
  let shift = line_width prefix in
  { line = prefix.line @ line.line;
    hyperlinks =
      prefix.hyperlinks
      @ List.map
          (fun (start, stop) -> (start + shift, stop + shift))
          line.hyperlinks;
    record_row =
      (match line.record_row with
       | Some _ as row -> row
       | None -> prefix.record_row) }

let prefix_line prefix line =
  join_lines
    { line = [ prefix ]; hyperlinks = []; record_row = None }
    line

let label_line header style =
  let label =
    List.fold_left
      (fun (index, label) line ->
        let label =
          if index > 0 then
            join_lines label
              { line = [ span " " ]; hyperlinks = [];
                record_row = None }
          else label
        in
        (index + 1, join_lines label line))
      (0, { line = []; hyperlinks = []; record_row = None })
      header.lines
    |> snd
  in
  (* Each record repeats the header; link identities are
     fresh per record in this representation.  Literal
     boundaries are kept; every span takes the label style. *)
  { label with
    line =
      List.map (fun span -> { span with style }) label.line }

let render_aligned_field out header value label_width
    available_width label_style =
  let value_indent = field_leading_padding + label_width + field_gap in
  let value_width =
    match available_width with
    | Some width -> max min_value_width (width - value_indent)
    | None -> max min_value_width (cell_width value)
  in
  let wrapped_value = wrap_cell value value_width in
  List.iteri
    (fun line_index value_line ->
      let prefix =
        if line_index = 0 then
          let label = label_line header label_style in
          let padding =
            max 0 (label_width - line_width label) + field_gap
          in
          let label =
            { label with
              line = label.line @ [ span (String.make padding ' ') ] }
          in
          prefix_line
            (span (String.make field_leading_padding ' '))
            label
        else
          { line = [ span (String.make value_indent ' ') ];
            hyperlinks = []; record_row = None }
      in
      out := !out @ [ join_lines prefix value_line ])
    wrapped_value

let render_stacked_field out header value available_width
    label_style =
  let label_width =
    match available_width with
    | Some width -> max 1 (width - field_leading_padding)
    | None -> max 1 (Codex_text.display_width (plain_text header))
  in
  let label = label_line header label_style in
  let wrapped_labels =
    Codex_text.wrap_text (Codex_text.wrap_options label_width)
      (line_text label.line)
    |> List.map (fun text ->
           { line =
               [ span
                   ~style:
                     (match label.line with
                      | first :: _ -> first.style
                      | [] -> label_style)
                   text ];
             hyperlinks = []; record_row = None })
  in
  List.iter
    (fun label_line ->
      out :=
        !out
        @ [ prefix_line
              (span (String.make field_leading_padding ' '))
              label_line ])
    wrapped_labels;
  let value_width =
    match available_width with
    | Some width -> max 1 (width - stacked_value_indent)
    | None -> max 1 (cell_width value)
  in
  List.iter
    (fun value_line ->
      out :=
        !out
        @ [ prefix_line
              (span (String.make stacked_value_indent ' '))
              value_line ])
    (wrap_cell value value_width)

let render_records headers rows metrics available_width label_style
    separator_style =
  let label_width =
    List.fold_left
      (fun acc header ->
        max acc (Codex_text.display_width (plain_text header)))
      0 headers
  in
  let minimum_value_width =
    if List.exists (fun m -> m.kind <> Compact) metrics then
      min_aligned_expansive_value_width
    else min_aligned_compact_value_width
  in
  let aligned_fields =
    match available_width with
    | None -> true
    | Some width ->
        field_leading_padding + label_width + field_gap
        + minimum_value_width
        <= width
  in
  let out = ref [] in
  List.iteri
    (fun row_index row ->
      let start = List.length !out in
      List.iter2
        (fun header value ->
          if aligned_fields then
            render_aligned_field out header value label_width
              available_width label_style
          else
            render_stacked_field out header value available_width
              label_style)
        headers row;
      List.iteri
        (fun i line ->
          if i >= start then line.record_row <- Some (row_index + 1))
        !out;
      if row_index + 1 < List.length rows then
        let width =
          match available_width with
          | Some width -> width
          | None -> widest_line_width !out
        in
        out :=
          !out
          @ [ { line =
                  [ span ~style:separator_style
                      (String.concat ""
                         (List.init width (fun _ ->
                              table_body_separator_char))) ];
                hyperlinks = []; record_row = None } ])
    rows;
  !out
