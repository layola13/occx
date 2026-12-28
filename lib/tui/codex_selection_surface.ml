(* Rendered text selection (fix round seven): mouse
   drag over the painted frame selects cells, release
   copies (copy-on-select Auto), highlight is reverse
   video over the selected span. Upstream:
   rendered_selection.rs + app/footer_selection.rs at
   52baeae; copy-on-select / deselect-after-copy are
   config-panel settings (codex_dispatch_surfaces).
   ococ reuse (copy-style): tui_input mouse shape. *)

type point = { row : int; col : int }

type state = {
  anchor : point;
  head : point;
  dragging : bool;
  active : bool;
}

let empty =
  { anchor = { row = 0; col = 0 };
    head = { row = 0; col = 0 };
    dragging = false;
    active = false }

let press ~row ~col =
  { anchor = { row; col }; head = { row; col };
    dragging = true; active = true }

let drag state ~row ~col =
  if state.dragging then { state with head = { row; col } } else state

let release state = { state with dragging = false }

let clear _state = empty

let ordered state =
  let a = state.anchor and b = state.head in
  if a.row < b.row || (a.row = b.row && a.col <= b.col) then (a, b)
  else (b, a)

let is_empty state =
  (not state.active) || state.anchor = state.head

(* Byte range of the display columns [first, last) in a
   UTF-8 line, using the shared width engine. *)
let byte_range line first last =
  let n = String.length line in
  let rec go byte col start stop = function
    | [] ->
        ( Option.value start ~default:n,
          Option.value stop ~default:n )
    | (cp, glyph) :: rest ->
        let width = Codex_text.codepoint_width cp in
        let start =
          match start with
          | Some _ -> start
          | None -> if col + width > first then Some byte else None
        in
        let stop =
          match stop with
          | Some _ -> stop
          | None -> if col >= last then Some byte else None
        in
        go (byte + String.length glyph) (col + width) start stop rest
  in
  go 0 0 None None (Codex_text.codepoints line)

let slice_columns line first last =
  let start, stop = byte_range line first last in
  if stop <= start then "" else String.sub line start (stop - start)

let plain_selected_text state plain_lines =
  if is_empty state then ""
  else
    let first, last = ordered state in
    plain_lines
    |> List.mapi (fun row line -> (row, line))
    |> List.filter (fun (row, _) -> row >= first.row && row <= last.row)
    |> List.map (fun (row, line) ->
           let from = if row = first.row then first.col else 0 in
           let until =
             if row = last.row then last.col
             else Codex_text.display_width line
           in
           slice_columns line from until |> String.trim)
    |> String.concat "\n"

(* Highlight: wrap the selected plain span of one styled
   row in reverse video. The styled row carries escape
   sequences, so the overlay rebuilds the row from its
   plain text when it intersects the selection; rows
   outside keep their styling untouched. *)
let plain_highlight_row state ~row ~plain ~styled =
  if is_empty state then styled
  else
    let first, last = ordered state in
    if row < first.row || row > last.row then styled
    else
      let from = if row = first.row then first.col else 0 in
      let until =
        if row = last.row then last.col
        else Codex_text.display_width plain
      in
      let start, stop = byte_range plain from until in
      if stop <= start then styled
      else
        String.sub plain 0 start
        ^ "\x1b[7m"
        ^ String.sub plain start (stop - start)
        ^ "\x1b[27m"
        ^ String.sub plain stop (String.length plain - stop)

(* ---- markdown table grid selection (entries 78-80) ----
   Upstream markdown_copy/table.rs: a drag inside a
   rendered grid table selects whole cells (padding
   hits resolve by grid column boundaries), highlights
   the cell rectangle, and copies a markdown table
   fragment (header row + delimiter + selected rows,
   unselected cells empty; a standalone single cell
   copies its text). Wrapped cells span several visual
   rows between separator rows; fragments merge with a
   single space (whitespace gap rule, table.rs render). *)

type table_grid = {
  grid_columns : (int * int) list; (* [start, stop) runs *)
  header_row : int;
  cell_rows : (int * int) list; (* screen row, table row *)
  separator_rows : int list;
}

let separator_runs line =
  let glyphs = Codex_text.codepoints line in
  let rec go col runs current = function
    | [] ->
        List.rev
          (match current with
           | Some (start, stop) -> (start, stop) :: runs
           | None -> runs)
    | (cp, glyph) :: rest ->
        let width = Codex_text.codepoint_width cp in
        let is_sep = glyph = "\xe2\x94\x81" || glyph = "\xe2\x94\x80" in
        if is_sep then
          let current =
            match current with
            | Some (start, _) -> Some (start, col + width)
            | None -> Some (col, col + width)
          in
          go (col + width) runs current rest
        else if glyph = " " then
          go (col + width)
            (match current with
             | Some run -> run :: runs
             | None -> runs)
            None rest
        else []
  in
  match go 0 [] None glyphs with
  | [] -> None
  | runs ->
      if List.for_all (fun (a, b) -> b - a >= 3) runs then
        Some runs
      else None

let table_at plain_lines row =
  let lines = Array.of_list plain_lines in
  let n = Array.length lines in
  (* find a header separator (━ runs) at or above [row]
     whose grid region contains [row] *)
  let rec find_header_sep i =
    if i < 0 then None
    else
      match separator_runs lines.(i) with
      | Some runs
        when String.contains lines.(i) '\xe2'
             && i > 0 ->
          Some (i, runs)
      | _ -> find_header_sep (i - 1)
  in
  match find_header_sep (min row (n - 1)) with
  | None -> None
  | Some (sep_row, columns) ->
      let header_row = sep_row - 1 in
      (* body blocks: visual rows between separator rows
         belong to one table row (wrapped fragments); a
         blank line ends the table *)
      let rec collect i table_row cells seps =
        if i >= n then (List.rev cells, List.rev seps)
        else
          match separator_runs lines.(i) with
          | Some runs when runs = columns ->
              collect (i + 1) (table_row + 1) cells (i :: seps)
          | _ ->
              if String.trim lines.(i) = "" then
                (List.rev cells, List.rev seps)
              else
                collect (i + 1) table_row
                  ((i, table_row) :: cells) seps
      in
      let body_cells, body_seps =
        collect (sep_row + 1) 1 [] []
      in
      let cell_rows = (header_row, 0) :: body_cells in
      let last_row =
        match List.rev cell_rows with
        | (r, _) :: _ -> r
        | [] -> header_row
      in
      if row < header_row || row > last_row then None
      else
        Some
          { grid_columns = columns;
            header_row;
            cell_rows;
            separator_rows = sep_row :: body_seps }

let grid_left grid =
  match grid.grid_columns with (a, _) :: _ -> a | [] -> 0

let grid_right grid =
  match List.rev grid.grid_columns with
  | (_, b) :: _ -> b
  | [] -> 0

(* cell_at: fragment hit or grid-boundary padding hit *)
let table_cell grid point =
  let col = point.col in
  if col < grid_left grid || col > grid_right grid then None
  else
    let column =
      let rec go i = function
        | [] -> i - 1
        | (_, stop) :: rest ->
            if col < stop then i else go (i + 1) rest
      in
      go 0 grid.grid_columns
    in
    match
      List.find_opt (fun (r, _) -> r = point.row) grid.cell_rows
    with
    | Some (_, table_row) -> Some (table_row, column)
    | None ->
        (* separator row: nearest cell row above *)
        let above =
          List.filter (fun (r, _) -> r < point.row) grid.cell_rows
        in
        (match List.rev above with
         | (_, table_row) :: _ -> Some (table_row, column)
         | [] -> None)

type table_selection = {
  grid : table_grid;
  first_table_row : int;
  last_table_row : int;
  first_column : int;
  last_column : int;
}

let table_selection state plain_lines =
  if is_empty state then None
  else
    let first, last = ordered state in
    match table_at plain_lines first.row with
    | None -> None
    | Some grid -> (
        match (table_cell grid first, table_cell grid last) with
        | Some (r1, c1), Some (r2, c2)
          when last.row
               <= (match List.rev grid.cell_rows with
                   | (r, _) :: _ -> r
                   | [] -> grid.header_row) ->
            Some
              { grid;
                first_table_row = min r1 r2;
                last_table_row = max r1 r2;
                first_column = min c1 c2;
                last_column = max c1 c2 }
        | _ -> None)

let cell_text plain_lines grid table_row column =
  match List.nth_opt grid.grid_columns column with
  | None -> ""
  | Some (a, b) ->
      grid.cell_rows
      |> List.filter (fun (_, tr) -> tr = table_row)
      |> List.filter_map (fun (screen_row, _) ->
             match List.nth_opt plain_lines screen_row with
             | None -> None
             | Some line ->
                 let fragment =
                   String.trim (slice_columns line a b)
                 in
                 if fragment = "" then None else Some fragment)
      |> String.concat " "

let escape_cell text =
  let buf = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      if c = '|' || c = '\\' then Buffer.add_char buf '\\';
      Buffer.add_char buf c)
    text;
  Buffer.contents buf

let table_payload plain_lines sel =
  let columns = List.length sel.grid.grid_columns in
  if
    sel.first_table_row = sel.last_table_row
    && sel.first_column = sel.last_column
    && sel.first_table_row <> 0
  then
    cell_text plain_lines sel.grid sel.first_table_row
      sel.first_column
  else
    let row_line table_row =
      let values =
        List.init columns (fun column ->
            if
              table_row >= sel.first_table_row
              && table_row <= sel.last_table_row
              && column >= sel.first_column
              && column <= sel.last_column
            then
              escape_cell
                (cell_text plain_lines sel.grid table_row column)
            else "")
      in
      "| " ^ String.concat " | " values ^ " |"
    in
    let delimiter =
      "|" ^ String.concat "|" (List.init columns (fun _ -> "---"))
      ^ "|"
    in
    let body =
      List.init
        (max 0 (sel.last_table_row - max 1 sel.first_table_row + 1))
        (fun i -> row_line (max 1 sel.first_table_row + i))
    in
    String.concat "\n" (row_line 0 :: delimiter :: body)

(* Rectangle highlight span for one screen row. *)
let table_highlight_span state plain_lines row =
  match table_selection state plain_lines with
  | None -> None
  | Some sel ->
      let first, _last = ordered state in
      if List.mem row sel.grid.separator_rows then
        let screen_of table_row =
          Option.map fst
            (List.find_opt
               (fun (_, tr) -> tr = table_row)
               sel.grid.cell_rows)
        in
        let last_screen_of table_row =
          Option.map fst
            (List.find_opt
               (fun (_, tr) -> tr = table_row)
               (List.rev sel.grid.cell_rows))
        in
        let in_range =
          match
            ( screen_of sel.first_table_row,
              last_screen_of sel.last_table_row )
          with
          | Some first_screen, Some last_screen ->
              row > first_screen && row < last_screen
          | _ -> false
        in
        if in_range then
          Some (grid_left sel.grid, grid_right sel.grid + 1)
        else None
      else
        match
          List.find_opt (fun (r, _) -> r = row) sel.grid.cell_rows
        with
        | Some (_, table_row)
          when table_row >= sel.first_table_row
               && table_row <= sel.last_table_row ->
            let line =
              Option.value (List.nth_opt plain_lines row)
                ~default:""
            in
            let trimmed =
              let s = slice_columns line 0 (grid_right sel.grid) in
              let rec trim_end i =
                if i > 0 && s.[i - 1] = ' ' then trim_end (i - 1)
                else i
              in
              Codex_text.display_width
                (String.sub s 0 (trim_end (String.length s)))
            in
            let first_visual =
              match
                List.find_opt
                  (fun (_, tr) -> tr = sel.first_table_row)
                  sel.grid.cell_rows
              with
              | Some (r, _) -> r = row
              | None -> false
            in
            let left =
              if first_visual then
                max (grid_left sel.grid) first.col
              else grid_left sel.grid
            in
            let right =
              trimmed
              + if table_row < sel.last_table_row then 1 else 0
            in
            Some (left, max left right)
        | _ -> None

let selected_text state plain_lines =
  match table_selection state plain_lines with
  | Some sel -> table_payload plain_lines sel
  | None -> plain_selected_text state plain_lines

let highlight_row ?plain_lines ?(width = max_int) state ~row ~plain ~styled =
  match plain_lines with
  | Some lines -> (
      match table_highlight_span state lines row with
      | Some (from, until) ->
          let until = min until width in
          (* highlight extends one column past the text;
             the plain line has no trailing space *)
          let plain =
            let missing =
              until - Codex_text.display_width plain
            in
            if missing > 0 then plain ^ String.make missing ' '
            else plain
          in
          let start, stop = byte_range plain from until in
          if stop <= start then styled
          else
            String.sub plain 0 start
            ^ "\x1b[7m"
            ^ String.sub plain start (stop - start)
            ^ "\x1b[27m"
            ^ String.sub plain stop
                (String.length plain - stop)
      | None -> plain_highlight_row state ~row ~plain ~styled)
  | None -> plain_highlight_row state ~row ~plain ~styled
