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

let selected_text state plain_lines =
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
let highlight_row state ~row ~plain ~styled =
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
