(* Textarea mouse selection, wrapping helpers, hyperlink
   cache and vim search.
   Upstream: bottom_pane/textarea/mouse.rs (9 residual),
   wrapping.rs (6), hyperlinks.rs (2), vim_search.rs (9)
   at 52baeae.  Rects are (x, y, width, height); wrapped
   lines are source ranges including the sentinel byte.
   ococ overlap: lib/tui_input.ml selection, tui_notty
   paint; wrap/search semantics are codex. *)

type rect = { x : int; y : int; width : int; height : int }

let rect_right r = r.x + r.width
let rect_bottom r = r.y + r.height
let rect_contains r col row =
  col >= r.x && col < rect_right r && row >= r.y && row < rect_bottom r
let rect_is_empty r = r.width <= 0 || r.height <= 0

type selection_unit = Character | Word | Line

type mouse_selection = {
  mutable pending_copy : (int * (int * int)) option;
  mutable primary_owner : int option;
  mutable origin : int * int;
  unit : selection_unit;
  mutable dragging : bool;
  mutable moved : bool;
}

type mouse_state = {
  text : string;
  mutable cursor_pos : int;
  mutable selection : mouse_selection option;
  rendered_area : rect;
  lines : (int * int) list; (* wrapped ranges incl sentinel *)
}

let mouse_selection_range st =
  match st.selection with
  | None -> None
  | Some sel ->
      let s = min (fst sel.origin) st.cursor_pos in
      let e = max (snd sel.origin) st.cursor_pos in
      if s < e then Some (s, e) else None

(* Relabeling an atomic element moves only endpoints on or
   beyond its trailing edge, and drops any pending copy. *)
let shift_selection_origin st from delta =
  match st.selection with
  | None -> ()
  | Some sel ->
      let shift pos = if pos >= from then max 0 (pos + delta) else pos in
      sel.origin <- (shift (fst sel.origin), shift (snd sel.origin));
      sel.pending_copy <- None

let defer_copy st id =
  match (mouse_selection_range st, st.selection) with
  | Some range, Some sel -> sel.pending_copy <- Some (id, range)
  | _ -> ()

let retain_primary st owner =
  match st.selection with
  | Some sel -> sel.primary_owner <- owner
  | None -> ()

let contains_mouse st col row = rect_contains st.rendered_area col row

let end_mouse_drag st =
  match st.selection with
  | Some sel -> sel.dragging <- false
  | None -> ()

(* Wheel: consume at the edges too, detach from the caret
   only when the viewport actually moves.  [wheel_rows] is
   the classified delta, None when the event is no wheel
   event inside the area. *)
let scroll_mouse st ~wheel_rows ~scroll ~manual_cursor =
  match wheel_rows with
  | None -> (false, scroll, manual_cursor)
  | Some rows ->
      let height = st.rendered_area.height in
      if List.length st.lines <= height then (false, scroll, manual_cursor)
      else
        let baseline = scroll in
        let next =
          min (List.length st.lines - height) (max 0 (baseline + rows))
        in
        let manual =
          if next <> baseline then Some st.cursor_pos else manual_cursor
        in
        (true, next, manual)

let position_at_display_col _st (line_start, line_end) col =
  (* Byte columns; the caller clamps to grapheme bounds. *)
  let limit = max line_start (line_end - 1) in
  min limit (line_start + max 0 col)

let mouse_position st col row scroll =
  let area = st.rendered_area in
  let row_in =
    scroll + min (max 0 (row - area.y)) (max 0 (area.height - 1))
  in
  (* Dragging beyond the viewport advances one row/event. *)
  let row_in =
    if row < area.y then max 0 (row_in - 1)
    else if row >= rect_bottom area then row_in + 1
    else row_in
  in
  let line =
    match List.nth_opt st.lines (min row_in (List.length st.lines - 1)) with
    | Some line -> line
    | None -> (0, 1)
  in
  let col_in = min (max 0 (col - area.x)) area.width in
  (line, position_at_display_col st line col_in)

let preview_cursor_at st ~modifiers_empty col row ~clamp_boundary =
  if (not modifiers_empty) || not (contains_mouse st col row) then None
  else
    let _, pos = mouse_position st col row 0 in
    Some (clamp_boundary pos)

(* ---- wrapping.rs ---- *)

type wrapped_word = { range : int * int; width : int }

let is_breakable_space_cp cp =
  (* Unicode whitespace minus the three nonbreaking spaces. *)
  (cp = 0x20 || (cp >= 0x09 && cp <= 0x0d) || cp = 0x85 || cp = 0xa0
   || cp = 0x1680 || (cp >= 0x2000 && cp <= 0x200a) || cp = 0x2028
   || cp = 0x2029 || cp = 0x202f || cp = 0x205f || cp = 0x3000)
  && cp <> 0xa0 && cp <> 0x2007 && cp <> 0x202f

let is_hangable_space_cp cp =
  is_breakable_space_cp cp
  && not
       (List.mem cp [ 0x0a; 0x0d; 0x0b; 0x0c; 0x85; 0x2028; 0x2029 ])

let decode_cp text i =
  let c = Char.code text.[i] in
  if c < 0x80 then (c, 1)
  else if c < 0xe0 then
    (((c land 0x1f) lsl 6) lor (Char.code text.[i + 1] land 0x3f), 2)
  else if c < 0xf0 then
    ( ((c land 0x0f) lsl 12)
      lor ((Char.code text.[i + 1] land 0x3f) lsl 6)
      lor (Char.code text.[i + 2] land 0x3f),
      3 )
  else
    ( ((c land 0x07) lsl 18)
      lor ((Char.code text.[i + 1] land 0x3f) lsl 12)
      lor ((Char.code text.[i + 2] land 0x3f) lsl 6)
      lor (Char.code text.[i + 3] land 0x3f),
      4 )

(* Drops a row's hidden suffix once soft whitespace alone
   fills the viewport: keep through the width-th hangable
   separator grapheme. *)
let visible_prefix text width =
  if width = 0 then ""
  else if String.length text <= width then text
  else
    let n = String.length text in
    let rec go i seen =
      if i >= n then text
      else
        let cp, len = decode_cp text i in
        if is_hangable_space_cp cp then
          if seen + 1 >= width then String.sub text 0 (i + len)
          else go (i + len) (seen + 1)
        else go (i + len) seen
    in
    go 0 0

let double = 2

(* Reserve each newly wide glyph's trailing cell: cells are
   (symbol, forced_width option); widening shifts cells
   right-to-left once per widened cell, clipping a hanging
   wide separator to a space. *)
let expand_ambiguous_cells ~widens cells =
  let row = Array.of_list cells in
  let n = Array.length row in
  let expanded =
    List.filter (fun x -> widens (fst row.(x))) (List.init n Fun.id)
  in
  if expanded = [] then cells
  else begin
    let remaining = ref (List.rev expanded) in
    for x = n - 1 downto 0 do
      let widen =
        match !remaining with y :: _ when y = x -> true | _ -> false
      in
      if widen then remaining := List.tl !remaining;
      let target = x + List.length !remaining in
      if target <> x then begin
        let cell = row.(x) in
        if target < n then
          row.(target) <-
            (if target + 1 > n then (" ", snd cell) else cell)
      end;
      if widen then
        if target + 1 < n then begin
          row.(target) <- (fst row.(target), Some double);
          row.(target + 1) <- (" ", None)
        end
        else if target < n then row.(target) <- (" ", None)
    done;
    Array.to_list row
  end

(* ---- hyperlinks.rs ---- *)

type hyperlink = { columns : int * int; destination : string }

type hyperlink_cache = {
  hyperlinks : hyperlink list;
  source_columns : int list;
}

(* Scan once: [web_links] returns links in display columns;
   row offsets accumulate source widths between line
   starts for constant-time scrolled lookup. *)
let hyperlink_cache_new ~web_links ~source_width text lines =
  let display = Codex_textarea_core_state.text_for_display text in
  let hyperlinks = web_links display in
  if hyperlinks = [] then { hyperlinks = []; source_columns = [] }
  else
    let rec go prev_start column acc = function
      | [] -> List.rev acc
      | (line_start, _) :: rest ->
          let column =
            column
            + source_width
                (String.sub display prev_start (line_start - prev_start))
          in
          go line_start column (column :: acc) rest
    in
    { hyperlinks; source_columns = go 0 0 [] lines }

let touches_link cache ~source_width text row row_start cursor =
  if cache.hyperlinks = [] then false
  else
    match List.nth_opt cache.source_columns row with
    | None -> false
    | Some row_column ->
        let prefix =
          Codex_textarea_core_state.text_for_display
            (String.sub text row_start (cursor - row_start))
        in
        let column = row_column + source_width prefix in
        let before =
          let rec back i =
            if i > 0 && not (List.mem text.[i - 1] [ ' '; '\t'; '\n' ])
            then back (i - 1)
            else i
          in
          let s = back cursor in
          String.sub text s (cursor - s)
        in
        let after =
          let n = String.length text in
          let rec fwd i =
            if i < n && not (List.mem text.[i] [ ' '; '\t'; '\n' ]) then
              fwd (i + 1)
            else i
          in
          let e = fwd cursor in
          String.sub text cursor (e - cursor)
        in
        let start = max 0 (column - source_width before) in
        let end_ = column + source_width after in
        (match
           List.find_opt
             (fun link -> snd link.columns > start)
             cache.hyperlinks
         with
         | Some link -> fst link.columns < end_
         | None -> false)

(* ---- vim_search.rs ---- *)

type search_direction = Forward | Backward

let reversed = function Forward -> Backward | Backward -> Forward

type search_query = { text : string; direction : search_direction }

type search_input = {
  mutable editor_text : string;
  mutable editor_cursor : int;
  direction : search_direction;
}

type vim_search = {
  mutable input : search_input option;
  mutable last : search_query;
}

let query_area area =
  { area with x = area.x + 1; width = max 0 (area.width - 1) }

let search_input_prefix input =
  match input.direction with Forward -> "/" | Backward -> "?"

type search_command =
  | Start of search_direction
  | Next
  | Previous

type search_host = {
  mutable enabled : bool;
  mutable normal_mode : bool;
  mutable pending_operator : string option; (* delete/change/yank *)
  mutable pending_other : bool;
  search : vim_search;
  mutable counts_cleared : bool;
}

let enable_vim_search host = host.enabled <- true
let vim_query host = host.search.input
let vim_query_mut host = host.search.input

let cancel_vim_search host =
  match host.search.input with
  | None -> false
  | Some _ ->
      host.search.input <- None;
      host.counts_cleared <- true;
      host.pending_operator <- None;
      host.pending_other <- false;
      true

(* Command classification from keymap bindings, in upstream
   order forward, backward, next, previous; only in normal
   mode with no/operator pending. *)
let vim_search_command host bindings key =
  if
    (not host.enabled) || (not host.normal_mode)
    || host.pending_other
  then None
  else
    List.find_map
      (fun (k, cmd) -> if k = key then Some cmd else None)
      bindings

let wants_vim_search_key host bindings key =
  host.search.input <> None || vim_search_command host bindings key <> None

(* Matching ranges of a literal query (the shared vim
   search matcher is literal text, non-overlapping). *)
let matching_ranges text query =
  if query = "" then []
  else
    let n = String.length text and m = String.length query in
    let rec go i acc =
      if i + m > n then List.rev acc
      else if String.sub text i m = query then go (i + m) ((i, i + m) :: acc)
      else go (i + 1) acc
    in
    go 0 []

type search_effect =
  | Move_cursor of int
  | Operator_range of string * (int * int) * bool (* op, range, linewise *)
  | Start_edit of string * search_query (* delete/change *)
  | No_match

(* apply_vim_search: prefer matches before wrapping, skip
   non-targets (atomic interiors), exclusive operator
   ranges ending at column zero may become linewise. *)
let apply_vim_search ~text ~cursor ~is_target query operator =
  let origin = cursor in
  let candidates =
    matching_ranges text query.text
    |> List.filter (fun (s, _) -> is_target s)
    |> List.map fst
  in
  let key pos =
    match query.direction with
    | Forward -> (pos <= origin, pos)
    | Backward -> (pos >= origin, max_int - pos)
  in
  match
    List.fold_left
      (fun best pos ->
        match best with
        | None -> Some pos
        | Some cur -> if key pos < key cur then Some pos else best)
      None candidates
  with
  | None -> No_match
  | Some target -> (
      match operator with
      | None -> Move_cursor target
      | Some op ->
          if origin = target then No_match
          else
            let s = min origin target and e = max origin target in
            let line_start =
              Codex_textarea_vim_objects.line_start_of text s
            in
            let ends_at_line_start =
              e = Codex_textarea_vim_objects.line_start_of text e
            in
            let prefix =
              String.sub text line_start (s - line_start)
            in
            let blank_prefix =
              String.for_all
                (fun c -> c = ' ' || c = '\t' || c = '\r')
                prefix
            in
            let linewise = ends_at_line_start && blank_prefix in
            let range =
              if linewise then (line_start, e)
              else if ends_at_line_start then (s, e - 1)
              else (s, e)
            in
            Operator_range (op, range, linewise))

(* handle_vim_search_key over classified keys.  Returns
   (handled, effect option).  Query entry never edits the
   draft; Esc/Ctrl-C and Backspace-on-empty cancel; Enter
   accepts (empty reuses the last query). *)
let handle_vim_search_key host bindings key ~text ~cursor ~is_target =
  match host.search.input with
  | Some input -> (
      match key with
      | "esc" | "ctrl-c" ->
          host.search.input <- None;
          host.pending_operator <- None;
          (true, None)
      | "backspace" when input.editor_text = "" ->
          host.search.input <- None;
          host.pending_operator <- None;
          (true, None)
      | "enter" ->
          host.search.input <- None;
          let query_text =
            if input.editor_text = "" then host.search.last.text
            else input.editor_text
          in
          let query = { text = query_text; direction = input.direction } in
          host.search.last <- query;
          let effect =
            match host.pending_operator with
            | Some ("delete" | "change" as op) -> Start_edit (op, query)
            | Some "yank" ->
                apply_vim_search ~text ~cursor ~is_target query (Some "yank")
            | _ -> apply_vim_search ~text ~cursor ~is_target query None
          in
          host.pending_operator <- None;
          (true, Some effect)
      | _ ->
          if String.length key = 1 then begin
            input.editor_text <- input.editor_text ^ key;
            input.editor_cursor <- String.length input.editor_text
          end
          else if key = "backspace" then begin
            let n = String.length input.editor_text in
            if n > 0 then
              input.editor_text <- String.sub input.editor_text 0 (n - 1)
          end;
          (true, None))
  | None -> (
      match vim_search_command host bindings key with
      | None -> (false, None)
      | Some (Start direction) ->
          host.search.input <-
            Some { editor_text = ""; editor_cursor = 0; direction };
          (true, None)
      | Some command ->
          let query =
            if command = Previous then
              { host.search.last with
                direction = reversed host.search.last.direction }
            else host.search.last
          in
          let effect =
            match host.pending_operator with
            | Some ("delete" | "change" as op) -> Start_edit (op, query)
            | Some "yank" ->
                apply_vim_search ~text ~cursor ~is_target query (Some "yank")
            | _ -> apply_vim_search ~text ~cursor ~is_target query None
          in
          host.pending_operator <- None;
          (true, Some effect))
