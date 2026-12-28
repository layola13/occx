(* Ratatui Buffer cell model + codex diff_buffers semantics.
   Upstream: codex-rs/tui/src/custom_terminal.rs
   diff_buffers/is_skip/DrawCommand (lines ~753-922 at
   52baeae) transcribed 1:1 below; the Buffer/Cell substrate
   is ratatui::buffer (Cell{symbol,fg,bg,modifier,skip,
   diff_option}, Buffer{area,content}, set_stringn wide-char
   continuation blanks, diff_iter multi-width invalidation)
   transcribed to the semantics codex relies on: Skip /
   AlwaysUpdate / ForcedWidth(w) diff options, skip flag on
   continuation cells, zero-width symbols treated as width 1
   in the clear-tail scan.
   ococ reuse: tui_notty is the paint engine at wiring
   (mini/mini_live scrollback+footer model); this module is
   the codex-surface cell/diff semantics as pure functions
   so goldens can pin them. Width via codex_unicode_width. *)

type color = Reset | Named of string | Rgb of int * int * int | Indexed of int

(* Modifier bitmask (ratatui Modifier bits, order as upstream) *)
let mod_bold = 1
let mod_dim = 2
let mod_italic = 4
let mod_underlined = 8
let mod_slow_blink = 16
let mod_rapid_blink = 32
let mod_reversed = 64
let mod_hidden = 128
let mod_crossed_out = 256

type diff_option =
  | Diff_none
  | Diff_skip
  | Diff_always_update
  | Diff_forced_width of int

type cell = {
  mutable symbol : string;
  mutable fg : color;
  mutable bg : color;
  mutable modifier : int;
  mutable skip : bool;
  mutable diff_option : diff_option;
}

let default_cell () =
  { symbol = " "; fg = Reset; bg = Reset; modifier = 0; skip = false;
    diff_option = Diff_none }

let copy_cell c = { c with symbol = c.symbol }

let cell_equal a b =
  a.symbol = b.symbol && a.fg = b.fg && a.bg = b.bg
  && a.modifier = b.modifier && a.skip = b.skip
  && a.diff_option = b.diff_option

(* cell_width: ForcedWidth overrides; else symbol width *)
let cell_width c =
  match c.diff_option with
  | Diff_forced_width w -> w
  | _ -> Codex_unicode_width.display_width c.symbol

type buffer = {
  x : int;
  y : int;
  width : int;
  height : int;
  cells : cell array;
}

let make ~x ~y ~width ~height =
  { x; y; width; height;
    cells = Array.init (width * height) (fun _ -> default_cell ()) }

let index b cx cy = ((cy - b.y) * b.width) + (cx - b.x)
let get b cx cy = b.cells.(index b cx cy)
let pos_of b i = (b.x + (i mod b.width), b.y + (i / b.width))

let reset b =
  Array.iteri (fun i _ -> b.cells.(i) <- default_cell ()) b.cells

(* set_stringn: write grapheme-ish codepoints from (cx,cy),
   at most max_width columns; wide char occupies leader +
   continuation blank cells (skip=true); stops before a wide
   char that would overflow. Returns next x. Simplified to
   codepoints (grapheme clustering is codex_textarea/
   tui_input engine territory). *)
let set_stringn b cx cy s max_width style =
  let limit = min (cx + max_width) (b.x + b.width) in
  let rec go x cps =
    match cps with
    | [] -> x
    | cp :: rest ->
        let sym =
          let buf = Buffer.create 4 in
          Codex_fuzzy_match.encode_cp buf cp;
          Buffer.contents buf
        in
        let w = Codex_unicode_width.char_width cp in
        let w = match w with Some w -> w | None -> 0 in
        if w = 0 then go x rest (* zero-width: appended upstream; dropped here *)
        else if x + w > limit then x
        else begin
          let c = get b x cy in
          c.symbol <- sym;
          (match style with
           | Some (fg, bg, modifier) ->
               c.fg <- fg; c.bg <- bg; c.modifier <- modifier
           | None -> ());
          c.skip <- false;
          for k = 1 to w - 1 do
            let cont = get b (x + k) cy in
            cont.symbol <- " ";
            cont.skip <- true;
            (match style with
             | Some (fg, bg, modifier) ->
                 cont.fg <- fg; cont.bg <- bg; cont.modifier <- modifier
             | None -> ())
          done;
          go (x + w) rest
        end
  in
  if cy < b.y || cy >= b.y + b.height then cx
  else go cx (Codex_fuzzy_match.codepoints s)

type draw_command = Put of int * int * cell | Clear_to_end of int * int

let is_skip c =
  c.diff_option = Diff_skip || (c.skip && c.diff_option = Diff_none)

(* ratatui Buffer::diff_iter substrate: changed cells plus
   multi-width invalidation (a wide glyph changing forces
   its covered cells), honoring Skip/AlwaysUpdate. *)
let diff_iter a b =
  let updates = ref [] in
  let invalidated = ref 0 in
  let len = Array.length b.cells in
  for i = 0 to len - 1 do
    let current = b.cells.(i) and previous = a.cells.(i) in
    let forced = current.diff_option = Diff_always_update in
    if
      (forced || (not (cell_equal current previous)) || !invalidated > 0)
      && not (is_skip current)
    then begin
      let x, y = pos_of b i in
      updates := (x, y, current) :: !updates
    end;
    let w = max (cell_width current) (cell_width previous) in
    invalidated := max 0 (w - 1) + (if !invalidated > 0 then !invalidated - 1 else 0);
    if w > 1 then invalidated := max !invalidated (w - 1)
  done;
  List.rev !updates

let contains_vs16 s =
  (* U+FE0F encoded EF B8 8F *)
  let needle = "\xef\xb8\x8f" in
  let n = String.length s and m = String.length needle in
  let rec go i = i + m <= n && (String.sub s i m = needle || go (i + 1)) in
  go 0

(* diff_buffers a=previous b=current, 1:1 from
   custom_terminal.rs (see header). Areas assumed equal. *)
let diff_buffers a b =
  let updates = ref [] in
  let cell_updates = ref [] in
  let last_nonblank_columns = Array.make a.height 0 in
  for row = 0 to a.height - 1 do
    let row_start = row * a.width in
    let previous_row = Array.sub a.cells row_start a.width in
    let next_row = Array.sub b.cells row_start a.width in
    (* Only erase a tail of blanks with the default
       background (Apple Terminal erase-bg quirk). *)
    let last_nonblank_column = ref 0 in
    let column = ref 0 in
    while !column < a.width do
      let cell = next_row.(!column) in
      let width = cell_width cell in
      (* VS16 emoji pair repaint *)
      if width = 2 && !column + 1 < a.width && contains_vs16 cell.symbol
      then begin
        let pair1 = next_row.(!column + 1) in
        let old0 = previous_row.(!column) in
        let old1 = previous_row.(!column + 1) in
        if
          (not (cell_equal cell old0 && cell_equal pair1 old1))
          && (pair1.symbol <> " " || old1.symbol <> " ")
          && (not (is_skip cell)) && cell.diff_option = Diff_none
          && (not (is_skip pair1)) && pair1.diff_option = Diff_none
        then begin
          let x, y = pos_of a (row_start + !column) in
          cell_updates := (x + 1, y, pair1) :: (x, y, cell) :: !cell_updates
        end
      end;
      if
        cell.symbol <> " " || cell.bg <> Reset || cell.modifier <> 0
        || cell.diff_option = Diff_always_update
        || cell.diff_option = Diff_skip
      then last_nonblank_column := !column + max 0 (width - 1);
      column := !column + max 1 width
    done;
    let clear_start = !last_nonblank_column + 1 in
    if clear_start < a.width then begin
      let tail_changed =
        let rec go i =
          i < a.width
          && ((not (cell_equal previous_row.(i) next_row.(i))) || go (i + 1))
        in
        go clear_start
      in
      let wide_char_overlaps_tail =
        let rec find i =
          if i < 0 then false
          else
            let cell = previous_row.(i) in
            if cell.symbol <> " " || cell_width cell > 1 then
              i + cell_width cell > clear_start
            else find (i - 1)
        in
        find (clear_start - 1)
      in
      if tail_changed || wide_char_overlaps_tail then begin
        let x, y = pos_of a (row_start + clear_start) in
        updates := Clear_to_end (x, y) :: !updates
      end
    end;
    last_nonblank_columns.(row) <- !last_nonblank_column
  done;
  let visible_on_blank =
    mod_reversed lor mod_underlined lor mod_slow_blink lor mod_rapid_blink
    lor mod_crossed_out
  in
  let has_visible_style c =
    c.bg <> Reset || c.modifier land visible_on_blank <> 0
  in
  (* Preserve ratatui Skip/AlwaysUpdate/multi-width diff *)
  List.iter
    (fun (x, y, cell) ->
      cell_updates := (x, y, cell) :: !cell_updates;
      let width = cell_width cell in
      let end_x = x + width in
      if width >= 2 && end_x < b.x + b.width then begin
        let previous_end = ref end_x in
        for col = x to end_x - 1 do
          previous_end :=
            max !previous_end (col + cell_width (get a col y))
        done;
        let previous_end = min !previous_end (b.x + b.width) in
        let col = ref end_x in
        while !col < previous_end do
          let exposed = get b !col y in
          if
            exposed.symbol = " " && has_visible_style exposed
            && not (is_skip exposed)
          then cell_updates := (!col, y, exposed) :: !cell_updates;
          col := !col + max 1 (cell_width exposed)
        done
      end)
    (diff_iter a b);
  (* ForcedWidth shrink invalidation *)
  Array.iteri
    (fun i current ->
      match current.diff_option with
      | Diff_forced_width current_width ->
          let previous = a.cells.(i) in
          let previous_width = cell_width previous in
          if previous_width > current_width && has_visible_style previous
          then
            for k = 0 to previous_width - current_width - 1 do
              let idx = i + current_width + k in
              if idx < Array.length b.cells then begin
                let cell = b.cells.(idx) in
                if not (is_skip cell) then begin
                  let x, y = pos_of a idx in
                  cell_updates := (x, y, cell) :: !cell_updates
                end
              end
            done
      | _ -> ())
    b.cells;
  let sorted =
    List.sort
      (fun (x1, y1, _) (x2, y2, _) -> compare (y1, x1) (y2, x2))
      !cell_updates
  in
  let deduped =
    let rec go = function
      | (x1, y1, _) :: ((x2, y2, _) :: _ as rest) when x1 = x2 && y1 = y2 ->
          go rest
      | hd :: rest -> hd :: go rest
      | [] -> []
    in
    go sorted
  in
  (* Paint covered spaces before their glyph; bullet • may
     draw across two columns on some terminals. *)
  let arr = Array.of_list deduped in
  for i = 1 to Array.length arr - 1 do
    let x, y, cell = arr.(i - 1) in
    let next_x, next_y, next = arr.(i) in
    if
      y = next_y && next.symbol = " "
      && (next_x - x < cell_width cell
          || (cell.symbol = "\xe2\x80\xa2" && next_x = x + 1))
    then begin
      arr.(i - 1) <- (next_x, next_y, next);
      arr.(i) <- (x, y, cell)
    end
  done;
  let puts =
    Array.to_list arr
    |> List.filter_map (fun (x, y, cell) ->
           let row = y - a.y in
           if x - a.x <= last_nonblank_columns.(row) then
             Some (Put (x, y, copy_cell cell))
           else None)
  in
  List.rev !updates @ puts
