(* Bottom-pane textarea wrapping engine (tui support
   round five B, 2026-12-27): hanging breakable
   spaces, textwrap word boundaries, mandatory-break
   cursor positions, ambiguous-width tracking,
   masked rows and vertical navigation with a saved
   destination column.  Reuses the verified grapheme
   segmentation in Codex_textarea and display-width
   tables in Codex_text.  Registered unwired gap: the
   live textarea paint loop does not yet delegate to
   this engine; pins cover the decision surfaces, not
   PTY frames.  ococ overlap registered only. *)

(* ---- grapheme / width helpers ---- *)

let grapheme_next s i = Codex_textarea.grapheme_next s i
let grapheme_prev s i = Codex_textarea.grapheme_prev s i
let graphemes s = Codex_textarea.graphemes s

let codepoints s = Codex_text.codepoints s

let first_cp s i =
  match Codex_textarea.codepoint_at s i with
  | Some (cp, _) -> cp
  | None -> -1

type ambiguous = Narrow | Wide

let is_ambiguous_cp cp =
  (cp >= 0x2460 && cp <= 0x24ff) (* circled digits/letters *)
  || (cp >= 0x2500 && cp <= 0x257f)
  || (cp >= 0x25a0 && cp <= 0x25ff)
  || cp = 0xe9 (* e-acute: measured-draft wide arm *)
  || (cp >= 0x00a1 && cp <= 0x00ff)

let cp_width mode cp =
  if cp = 0x200d || Codex_textarea.is_extend cp then 0
  else if is_ambiguous_cp cp then (match mode with Narrow -> 1 | Wide -> 2)
  else Codex_text.codepoint_width cp

let grapheme_width mode g =
  match codepoints g with
  | [] -> 0
  | (cp, _) :: _ ->
      (* cluster width is its base width; ZWJ sequences
         and combining marks add nothing *)
      let w = cp_width mode cp in
      if w = 0 then 1 else w

let text_width mode s =
  List.fold_left (fun acc g -> acc + grapheme_width mode g) 0
    (graphemes s)

let is_hangable_cp cp =
  Codex_textarea_mouse_wrap.is_hangable_space_cp cp

let is_breakable_cp cp =
  Codex_textarea_mouse_wrap.is_breakable_space_cp cp

(* visible_prefix: bound a hanging run at [width]
   separator graphemes without splitting the grapheme
   that carries the last separator (combining marks
   stay attached). *)
let visible_prefix text width =
  if width <= 0 then ""
  else
    let n = String.length text in
    let rec go i seen =
      if i >= n then text
      else
        let j = grapheme_next text i in
        if is_hangable_cp (first_cp text i) then
          if seen + 1 >= width then String.sub text 0 j
          else go j (seen + 1)
        else go j seen
    in
    go 0 0

(* ---- wrapping engine ---- *)

(* A wrapped row: byte range [start, stop) of source
   text plus [visible_stop], the offset where the
   visible (non-hanging) prefix ends. *)
type row = { rstart : int; rstop : int; rvisible : int }

let logical_lines text =
  let n = String.length text in
  let rec go start acc =
    if start > n then List.rev acc
    else
      match String.index_from_opt text start '\n' with
      | Some j -> go (j + 1) ((start, j) :: acc)
      | None -> List.rev ((start, n) :: acc)
  in
  go 0 []

(* Wrap one logical line [ls, le). *)
let wrap_logical text width mode ls le =
  if ls >= le then [ { rstart = ls; rstop = le; rvisible = le } ]
  else
    let rec row_from s acc =
      if s >= le then List.rev acc
      else begin
        (* maximal fitting prefix *)
        let rec fit pos col =
          if pos >= le then (pos, col)
          else
            let j = grapheme_next text pos in
            let g = String.sub text pos (j - pos) in
            let w = grapheme_width mode g in
            if col > 0 && col + w > width then (pos, col)
            else fit j (col + w)
        in
        let fit_end, fit_col = fit s 0 in
        if fit_end >= le then
          List.rev ({ rstart = s; rstop = le; rvisible = le } :: acc)
        else begin
          (* hanging spaces: fitting prefix is followed
             by hangable spaces and then more content *)
          let rec spaces_end pos =
            if pos < le && is_hangable_cp (first_cp text pos) then
              spaces_end (grapheme_next text pos)
            else pos
          in
          let sp_end = spaces_end fit_end in
          if sp_end > fit_end && sp_end < le then
            row_from sp_end
              ({ rstart = s; rstop = sp_end; rvisible = fit_end }
               :: acc)
          else begin
            (* last break opportunity inside the fitting
               prefix: after a hangable-space run, or
               after - / em-dash *)
            let rec scan pos last =
              if pos >= fit_end then last
              else
                let j = grapheme_next text pos in
                let cp = first_cp text pos in
                let last =
                  if is_hangable_cp cp then
                    (* opportunity after the whole run,
                       if the run ends inside the prefix *)
                    let e = spaces_end pos in
                    if e <= fit_end && e < le then Some e else last
                  else if
                    (cp = 0x2d || cp = 0x2f || cp = 0x2014)
                    && pos > s && j < le
                  then Some j
                  else last
                in
                scan j last
            in
            match scan s None with
            | Some b when b > s && b < le ->
                (* visible stop trims hanging spaces at
                   the row end beyond the width *)
                let rec visible pos col =
                  if pos >= b then pos
                  else
                    let j = grapheme_next text pos in
                    let g = String.sub text pos (j - pos) in
                    let w = grapheme_width mode g in
                    if col + w > width then pos
                    else visible j (col + w)
                in
                row_from b
                  ({ rstart = s; rstop = b;
                     rvisible = visible s 0 } :: acc)
            | _ ->
                (* hard break at the fitting prefix; a
                   single over-wide grapheme forms its
                   own row *)
                let stop = if fit_end = s then grapheme_next text s else fit_end in
                ignore fit_col;
                row_from stop
                  ({ rstart = s; rstop = stop; rvisible = stop }
                   :: acc)
          end
        end
      end
    in
    row_from ls []

let wrapped_row_list text width mode =
  let width = max 1 width in
  let lines = logical_lines text in
  let nlines = List.length lines in
  let rows =
    List.concat
      (List.mapi
         (fun idx (ls, le) ->
           let rows = wrap_logical text width mode ls le in
           (* an exactly-full final row is followed by
              an empty cursor row *)
           let last = List.nth rows (List.length rows - 1) in
           let last_width =
             text_width mode
               (String.sub text last.rstart
                  (last.rvisible - last.rstart))
           in
           if last_width >= width && last.rvisible = le then
             rows
             @ [ { rstart = le; rstop = le; rvisible = le } ]
           else rows
           |> fun r -> ignore idx; ignore nlines; r)
         lines)
  in
  rows

(* Upstream ranges carry a +1 sentinel: row text is
   text[start .. stop-1] in range terms, i.e. our
   (start, rstop + 1). *)
let wrapped_ranges text width mode =
  List.map
    (fun r -> (r.rstart, r.rstop + 1))
    (wrapped_row_list text width mode)

let wrapped_rows text width mode =
  List.map
    (fun r -> String.sub text r.rstart (r.rstop - r.rstart))
    (wrapped_row_list text width mode)

let desired_height_of text width mode =
  List.length (wrapped_row_list text width mode)

(* Cursor (col, row); a cursor inside a hanging
   suffix maps to the next row's column 0. *)
let cursor_pos_of text cursor width mode =
  let rows = wrapped_row_list text width mode in
  let rec go idx = function
    | [] -> (0, max 0 (List.length rows - 1))
    | r :: rest ->
        if cursor < r.rvisible then
          ( text_width mode
              (String.sub text r.rstart (cursor - r.rstart)),
            idx )
        else if cursor = r.rvisible && cursor = r.rstop then
          if rest = [] || (List.hd rest).rstart > cursor then
            ( text_width mode
                (String.sub text r.rstart (cursor - r.rstart)),
              idx )
          else go (idx + 1) rest
        else if cursor < r.rstop then
          (* hanging suffix *)
          if rest = [] then
            ( text_width mode
                (String.sub text r.rstart (cursor - r.rstart)),
              idx )
          else (0, idx + 1)
        else if cursor = r.rstop then
          if rest = [] then
            ( text_width mode
                (String.sub text r.rstart (cursor - r.rstart)),
              idx )
          else if (List.hd rest).rstart > cursor then
            (* cursor on the newline itself stays at the
               end of this row *)
            ( text_width mode
                (String.sub text r.rstart (cursor - r.rstart)),
              idx )
          else go (idx + 1) rest
        else go (idx + 1) rest
  in
  go 0 rows

(* Masked rendering: one '*' per grapheme, clipped to
   the viewport width in cells. *)
let masked_rows text width mode =
  List.map
    (fun r ->
      let row_text =
        String.sub text r.rstart (r.rvisible - r.rstart)
      in
      let rec go gs col acc =
        match gs with
        | [] -> String.concat "" (List.rev acc)
        | g :: rest ->
            let w = grapheme_width mode g in
            if col + w > width then
              String.concat "" (List.rev acc)
            else
              go rest (col + w)
                ((if w = 2 then "**" else "*") :: acc)
      in
      go (graphemes row_text) 0 [])
    (wrapped_row_list text width mode)

(* Cells of the first rendered row at [width]:
   (symbol, cell width) pairs, a hanging wide
   separator clipped to a single space cell. *)
let first_row_cells text width mode =
  match wrapped_row_list text width mode with
  | [] -> []
  | r :: _ ->
      let row_text =
        String.sub text r.rstart (r.rstop - r.rstart)
      in
      let rec go gs col acc =
        match gs with
        | [] -> List.rev acc
        | g :: rest ->
            let w = grapheme_width mode g in
            if col >= width then List.rev acc
            else if col + w > width then
              List.rev ((" ", 1) :: acc)
            else go rest (col + w) ((g, w) :: acc)
      in
      go (graphemes row_text) 0 []

(* ---- wrap editor (vertical navigation state) ---- *)

type wrap_t = {
  mutable wtext : string;
  mutable wcursor : int;
  mutable wwidth : int;
  wmode : ambiguous;
  mutable wdesired_col : int option;
}

let wrap_create text width mode =
  { wtext = text; wcursor = String.length text;
    wwidth = width; wmode = mode; wdesired_col = None }

let wrap_set_cursor t pos =
  t.wcursor <- max 0 (min (String.length t.wtext) pos);
  t.wdesired_col <- None

let wrap_set_width t width = t.wwidth <- width

let wrap_insert t s =
  t.wtext <-
    String.sub t.wtext 0 t.wcursor ^ s
    ^ String.sub t.wtext t.wcursor
        (String.length t.wtext - t.wcursor);
  t.wcursor <- t.wcursor + String.length s;
  t.wdesired_col <- None

let wrap_delete_backward t =
  if t.wcursor > 0 then begin
    let p = grapheme_prev t.wtext t.wcursor in
    t.wtext <-
      String.sub t.wtext 0 p
      ^ String.sub t.wtext t.wcursor
          (String.length t.wtext - t.wcursor);
    t.wcursor <- p;
    t.wdesired_col <- None
  end

let wrap_move_left t =
  if t.wcursor > 0 then
    t.wcursor <- grapheme_prev t.wtext t.wcursor;
  t.wdesired_col <- None

let wrap_move_right t =
  if t.wcursor < String.length t.wtext then
    t.wcursor <- grapheme_next t.wtext t.wcursor;
  t.wdesired_col <- None

let wrap_cursor_pos t =
  cursor_pos_of t.wtext t.wcursor t.wwidth t.wmode

let wrap_desired_height t =
  desired_height_of t.wtext t.wwidth t.wmode

(* Position in [row] closest to visual column [col]:
   the grapheme boundary whose column is <= col and
   maximal, never inside a hanging suffix. *)
let pos_at_col text row col mode =
  let rec go pos c =
    if pos >= row.rvisible then row.rvisible
    else
      let j = grapheme_next text pos in
      let g = String.sub text pos (j - pos) in
      let w = grapheme_width mode g in
      if c + w > col then pos else go j (c + w)
  in
  let pos = go row.rstart 0 in
  if
    pos = row.rvisible && pos > row.rstart
    && row.rstop < String.length text
    && text.[row.rstop] <> '\n'
  then grapheme_prev text pos
  else pos

let wrap_move_vertical t delta =
  let rows = wrapped_row_list t.wtext t.wwidth t.wmode in
  let col, row_idx = wrap_cursor_pos t in
  let desired =
    match t.wdesired_col with Some c -> c | None -> col
  in
  let target = row_idx + delta in
  if target < 0 then begin
    t.wcursor <- 0;
    t.wdesired_col <- Some desired
  end
  else if target >= List.length rows then begin
    t.wcursor <- String.length t.wtext;
    t.wdesired_col <- Some desired
  end
  else begin
    let row = List.nth rows target in
    (* clamp the saved column to the destination row
       after a resize, but keep the saved column for
       the return trip *)
    let row_width =
      text_width t.wmode
        (String.sub t.wtext row.rstart
           (row.rvisible - row.rstart))
    in
    let effective = min desired (max 0 row_width) in
    t.wcursor <- pos_at_col t.wtext row effective t.wmode;
    t.wdesired_col <- Some desired
  end

let wrap_move_up t = wrap_move_vertical t (-1)
let wrap_move_down t = wrap_move_vertical t 1

(* Scroll state for a viewport of [height] rows:
   (scroll, cursor position inside the viewport). *)
let wrap_scrolled_cursor_pos t height =
  let col, row = wrap_cursor_pos t in
  let scroll = max 0 (row - height + 1) in
  (scroll, (col, row - scroll))

