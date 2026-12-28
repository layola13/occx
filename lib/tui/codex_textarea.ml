(* Composer text editor, pure logic.
   Upstream: codex-rs/tui/src/bottom_pane/textarea.rs
   (TextArea: UTF-8 text, byte cursor_pos, kill_buffer for
   Ctrl+K/Ctrl+Y, elements that move atomically, vim state)
   + editor keymap defaults in keymap.rs (see codex_keymap
   "editor" context). First pass transcribes the editing
   operations those bindings invoke. Depth pass: grapheme
   cluster movement/deletion (combining marks, ZWJ chains,
   regional-indicator pairs, skin tones, variation
   selectors, keycap), atomic text elements (paste/image/
   mention/skill chips move and delete as one unit, ranges
   shift across edits), selection anchor, and width-aware
   visual-line wrapping with cursor row/col for rendering
   and visual up/down.
   ococ reuse: lib/tui_input.ml is the proven editor kernel
   (grapheme movement, history, paste folding); the cluster
   rules below mirror its segmentation so wiring can
   delegate without behaviour change. Width comes from
   Codex_text (width.rs transcription).
   Remaining: mouse selection — textarea.rs mouse.rs. *)

type element_kind = Paste_chip | Image_chip | Mention_chip | Skill_chip

type element = {
  el_start : int; (* byte offset *)
  el_len : int; (* byte length of the label in [text] *)
  el_kind : element_kind;
  el_label : string;
}

type t = {
  text : string;
  cursor : int; (* byte offset, always on a grapheme boundary *)
  kill_buffer : string;
  undo_stack : (string * int * element list) list;
  redo_stack : (string * int * element list) list;
  preferred_col : int option; (* codepoint column for up/down *)
  elements : element list; (* sorted by el_start, non-overlapping *)
  selection_anchor : int option; (* byte offset; cursor is the head *)
}

let empty =
  {
    text = "";
    cursor = 0;
    kill_buffer = "";
    undo_stack = [];
    redo_stack = [];
    preferred_col = None;
    elements = [];
    selection_anchor = None;
  }

let of_text text = { empty with text; cursor = String.length text }
let is_empty t = t.text = ""

(* --- UTF-8 codepoint stepping --- *)
let char_len_at s i =
  let c = Char.code s.[i] in
  if c < 0x80 then 1 else if c < 0xE0 then 2
  else if c < 0xF0 then 3 else 4

let prev_boundary s i =
  if i <= 0 then 0
  else
    let j = ref (i - 1) in
    while !j > 0 && Char.code s.[!j] land 0xC0 = 0x80 do
      decr j
    done;
    !j

let next_boundary s i =
  if i >= String.length s then String.length s
  else min (String.length s) (i + char_len_at s i)

let char_count s =
  let rec go i n =
    if i >= String.length s then n else go (next_boundary s i) (n + 1)
  in
  go 0 0

let sub s a b = String.sub s a (b - a)

(* --- grapheme clusters (UAX #29 subset upstream relies on
   via unicode-segmentation): combining marks, variation
   selectors, emoji modifiers, ZWJ sequences, regional
   indicator pairs, keycap sequences, CRLF. --- *)
let codepoint_at s i =
  if i >= String.length s then None
  else
    match Codex_text.codepoints (String.sub s i (min 4 (String.length s - i))) with
    | (cp, g) :: _ -> Some (cp, String.length g)
    | [] -> None

let is_extend cp =
  (cp >= 0x300 && cp <= 0x36f) (* combining diacritical *)
  || (cp >= 0x483 && cp <= 0x489)
  || (cp >= 0x591 && cp <= 0x5bd) || cp = 0x5bf
  || (cp >= 0x5c1 && cp <= 0x5c2) || (cp >= 0x5c4 && cp <= 0x5c7)
  || (cp >= 0x610 && cp <= 0x61a) || (cp >= 0x64b && cp <= 0x65f)
  || cp = 0x670 || (cp >= 0x6d6 && cp <= 0x6dc)
  || (cp >= 0x1ab0 && cp <= 0x1aff) || (cp >= 0x1dc0 && cp <= 0x1dff)
  || (cp >= 0x20d0 && cp <= 0x20f0) (* incl. keycap U+20E3 *)
  || (cp >= 0x3099 && cp <= 0x309a)
  || (cp >= 0xfe00 && cp <= 0xfe0f) (* variation selectors *)
  || (cp >= 0xfe20 && cp <= 0xfe2f)
  || (cp >= 0xe0100 && cp <= 0xe01ef)
  || (cp >= 0x1f3fb && cp <= 0x1f3ff) (* emoji skin tones *)
  || (cp >= 0x900 && cp <= 0x903) (* Devanagari signs *)
  || cp = 0x93a || cp = 0x93c
  || (cp >= 0x93e && cp <= 0x940)
  || (cp >= 0x941 && cp <= 0x948)
  || (cp >= 0x949 && cp <= 0x94c) || cp = 0x94d
  || (cp >= 0x951 && cp <= 0x957)
  || (cp >= 0x962 && cp <= 0x963)

let is_regional_indicator cp = cp >= 0x1f1e6 && cp <= 0x1f1ff
let zwj = 0x200d

(* Byte offset just past the grapheme cluster starting at [i]. *)
let grapheme_next s i =
  let n = String.length s in
  if i >= n then n
  else if s.[i] = '\r' && i + 1 < n && s.[i + 1] = '\n' then i + 2
  else
    match codepoint_at s i with
    | None -> n
    | Some (cp, len) ->
        let j = ref (i + len) in
        (* regional indicators pair up into one flag cluster *)
        if is_regional_indicator cp then (
          match codepoint_at s !j with
          | Some (cp2, len2) when is_regional_indicator cp2 ->
              j := !j + len2
          | _ -> ());
        let rec extend () =
          match codepoint_at s !j with
          | Some (cp, len) when is_extend cp ->
              j := !j + len;
              extend ()
          | Some (cp, len) when cp = zwj ->
              (* ZWJ joins the following codepoint + its extends *)
              j := !j + len;
              (match codepoint_at s !j with
               | Some (_, len2) -> j := !j + len2
               | None -> ());
              extend ()
          | _ -> ()
        in
        extend ();
        !j

(* Byte offset of the grapheme cluster ending at [i]:
   scan cluster boundaries from the line start. *)
let grapheme_prev s i =
  if i <= 0 then 0
  else
    let start =
      match String.rindex_from_opt s (i - 1) '\n' with
      | Some j when j < i - 1 -> j + 1
      | _ -> 0
    in
    let rec go pos prev =
      if pos >= i then prev
      else
        let nxt = grapheme_next s pos in
        if nxt >= i then pos else go nxt pos
    in
    go start start

let graphemes s =
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else
      let j = grapheme_next s i in
      go j (String.sub s i (j - i) :: acc)
  in
  go 0 []

let grapheme_count s = List.length (graphemes s)

let push_undo t =
  { t with
    undo_stack = (t.text, t.cursor, t.elements) :: t.undo_stack;
    redo_stack = [] }

(* Elements entirely before [a] keep their range, entirely
   after [b] shift by the length delta, overlapping the
   replaced range are dropped (their label text is gone or
   edited, upstream drops the element with it). *)
let shift_elements elements a b inserted_len =
  let delta = inserted_len - (b - a) in
  List.filter_map
    (fun el ->
      if el.el_start + el.el_len <= a then Some el
      else if el.el_start >= b then
        Some { el with el_start = el.el_start + delta }
      else None)
    elements

(* textarea.rs replace_range / insert_str_at: range ends
   clamp down to a char boundary; cursor before the range
   stays, inside lands after the insertion, after shifts
   by the length delta. *)
let clamp_boundary s i =
  let i = max 0 (min i (String.length s)) in
  let rec go i =
    if i <= 0 || i >= String.length s then i
    else if Char.code s.[i] land 0xC0 = 0x80 then go (i - 1)
    else i
  in
  go i

let replace_range t a b inserted =
  let a = clamp_boundary t.text a in
  let b = max a (clamp_boundary t.text b) in
  let t = push_undo t in
  let text =
    sub t.text 0 a ^ inserted ^ sub t.text b (String.length t.text)
  in
  let cursor =
    if t.cursor < a then t.cursor
    else if t.cursor > b then
      t.cursor + String.length inserted - (b - a)
    else a + String.length inserted
  in
  { t with
    text;
    cursor;
    preferred_col = None;
    elements = shift_elements t.elements a b (String.length inserted);
    selection_anchor = None }

let insert t s = replace_range t t.cursor t.cursor s
let insert_char t c = insert t (String.make 1 c)
let insert_newline t = insert t "\n"

(* Atomic elements: cursor never lands inside one. *)
let element_ending_at t pos =
  List.find_opt (fun el -> el.el_start + el.el_len = pos) t.elements

let element_starting_at t pos =
  List.find_opt (fun el -> el.el_start = pos) t.elements

let element_at t pos =
  List.find_opt
    (fun el -> pos >= el.el_start && pos < el.el_start + el.el_len)
    t.elements

let insert_element t kind label =
  let start = t.cursor in
  let t = insert t label in
  let el =
    { el_start = start; el_len = String.length label; el_kind = kind;
      el_label = label }
  in
  { t with
    elements =
      List.sort
        (fun a b -> compare a.el_start b.el_start)
        (el :: t.elements) }

(* set_cursor clamps to the nearest atomic boundary
   (clamp_pos_to_nearest_boundary): a cursor forced inside
   an element behaves as the nearer edge.  Backspace near
   the start edge leaves the element intact
   (image_placeholder_backspace...); near the end edge it
   deletes the whole element
   (test_partial_placeholder_deletion). *)
let element_containing t pos =
  List.find_opt
    (fun el -> el.el_start < pos && pos < el.el_start + el.el_len)
    t.elements

let delete_backward t =
  if t.cursor = 0 then t
  else
    match element_containing t t.cursor with
    | Some el ->
        if t.cursor - el.el_start <= el.el_start + el.el_len - t.cursor
        then { t with cursor = el.el_start }
        else replace_range t el.el_start (el.el_start + el.el_len) ""
    | None -> (
        match element_ending_at t t.cursor with
        | Some el -> replace_range t el.el_start t.cursor ""
        | None ->
            replace_range t (grapheme_prev t.text t.cursor) t.cursor "")

let delete_forward t =
  if t.cursor >= String.length t.text then t
  else
    match element_containing t t.cursor with
    | Some el ->
        if el.el_start + el.el_len - t.cursor <= t.cursor - el.el_start
        then { t with cursor = el.el_start + el.el_len }
        else replace_range t el.el_start (el.el_start + el.el_len) ""
    | None -> (
        match element_starting_at t t.cursor with
        | Some el -> replace_range t t.cursor (t.cursor + el.el_len) ""
        | None ->
            replace_range t t.cursor (grapheme_next t.text t.cursor) "")

let move_left t =
  let cursor =
    match element_ending_at t t.cursor with
    | Some el -> el.el_start
    | None -> grapheme_prev t.text t.cursor
  in
  { t with cursor; preferred_col = None; selection_anchor = None }

let move_right t =
  let cursor =
    match element_starting_at t t.cursor with
    | Some el -> t.cursor + el.el_len
    | None -> grapheme_next t.text t.cursor
  in
  { t with cursor; preferred_col = None; selection_anchor = None }

(* --- lines --- *)
let line_start s i =
  match String.rindex_from_opt s (i - 1) '\n' with
  | Some j -> j + 1
  | None -> 0

let line_end s i =
  match String.index_from_opt s i '\n' with
  | Some j -> j
  | None -> String.length s

let move_line_start t =
  { t with cursor = line_start t.text t.cursor; preferred_col = None }

let move_line_end t =
  { t with cursor = line_end t.text t.cursor; preferred_col = None }

let column_of t =
  char_count (sub t.text (line_start t.text t.cursor) t.cursor)

let cursor_at_column s start col =
  let e = line_end s start in
  let rec go i n =
    if i >= e || n >= col then i else go (next_boundary s i) (n + 1)
  in
  go start 0

let move_up t =
  let ls = line_start t.text t.cursor in
  if ls = 0 then { t with cursor = 0 }
  else
    let col =
      match t.preferred_col with Some c -> c | None -> column_of t
    in
    let prev_start = line_start t.text (ls - 1) in
    { t with cursor = cursor_at_column t.text prev_start col;
             preferred_col = Some col }

let move_down t =
  let le = line_end t.text t.cursor in
  if le >= String.length t.text then
    { t with cursor = String.length t.text }
  else
    let col =
      match t.preferred_col with Some c -> c | None -> column_of t
    in
    { t with cursor = cursor_at_column t.text (le + 1) col;
             preferred_col = Some col }

(* --- words: upstream skips whitespace then word chars
   (alphanumeric + '_'); punctuation is its own run. --- *)
let is_word_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let word_left_pos s i =
  let j = ref i in
  while !j > 0 && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t'
                   || s.[!j - 1] = '\n') do
    decr j
  done;
  if !j > 0 then
    if is_word_char s.[!j - 1] then
      while !j > 0 && is_word_char s.[!j - 1] do decr j done
    else
      while !j > 0 && not (is_word_char s.[!j - 1])
            && s.[!j - 1] <> ' ' && s.[!j - 1] <> '\n' do
        decr j
      done;
  !j

let word_right_pos s i =
  let n = String.length s in
  let j = ref i in
  while !j < n && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n') do
    incr j
  done;
  if !j < n then
    if is_word_char s.[!j] then
      while !j < n && is_word_char s.[!j] do incr j done
    else
      while !j < n && not (is_word_char s.[!j])
            && s.[!j] <> ' ' && s.[!j] <> '\n' do
        incr j
      done;
  !j

let move_word_left t =
  { t with cursor = word_left_pos t.text t.cursor; preferred_col = None }

let move_word_right t =
  { t with cursor = word_right_pos t.text t.cursor; preferred_col = None }

let delete_backward_word t =
  let a = word_left_pos t.text t.cursor in
  if a = t.cursor then t
  else
    let killed = sub t.text a t.cursor in
    { (replace_range t a t.cursor "") with kill_buffer = killed }

let delete_forward_word t =
  let b = word_right_pos t.text t.cursor in
  if b = t.cursor then t
  else
    let killed = sub t.text t.cursor b in
    { (replace_range t t.cursor b "") with kill_buffer = killed }

(* Ctrl+U kill_line_start, Ctrl+K kill_line_end (kills the
   newline too when at end of line, emacs-style as upstream),
   yank Ctrl+Y. *)
let kill_line_start t =
  let a = line_start t.text t.cursor in
  if a = t.cursor then t
  else
    let killed = sub t.text a t.cursor in
    { (replace_range t a t.cursor "") with kill_buffer = killed }

let kill_line_end t =
  let e = line_end t.text t.cursor in
  let b = if e = t.cursor && e < String.length t.text then e + 1 else e in
  if b = t.cursor then t
  else
    let killed = sub t.text t.cursor b in
    { (replace_range t t.cursor b "") with kill_buffer = killed }

let kill_whole_line t =
  let a = line_start t.text t.cursor in
  let e = line_end t.text t.cursor in
  let b = if e < String.length t.text then e + 1 else e in
  let killed = sub t.text a b in
  { (replace_range t a b "") with kill_buffer = killed }

let yank t = if t.kill_buffer = "" then t else insert t t.kill_buffer

let undo t =
  match t.undo_stack with
  | [] -> t
  | (text, cursor, elements) :: rest ->
      { t with text; cursor; elements; undo_stack = rest;
               redo_stack = (t.text, t.cursor, t.elements) :: t.redo_stack;
               preferred_col = None; selection_anchor = None }

let redo t =
  match t.redo_stack with
  | [] -> t
  | (text, cursor, elements) :: rest ->
      { t with text; cursor; elements; redo_stack = rest;
               undo_stack = (t.text, t.cursor, t.elements) :: t.undo_stack;
               preferred_col = None; selection_anchor = None }

let clear t =
  { (push_undo t) with
    text = ""; cursor = 0; preferred_col = None; elements = [];
    selection_anchor = None }

let set_text t text =
  { t with
    text; cursor = String.length text; preferred_col = None;
    elements = []; selection_anchor = None }

(* --- selection (anchor + cursor head) --- *)
let selection_range t =
  match t.selection_anchor with
  | None -> None
  | Some a when a = t.cursor -> None
  | Some a -> Some (min a t.cursor, max a t.cursor)

let selected_text t =
  match selection_range t with
  | None -> ""
  | Some (a, b) -> sub t.text a b

let extend_selection t move =
  let anchor =
    match t.selection_anchor with Some a -> a | None -> t.cursor
  in
  let t' = move t in
  { t' with selection_anchor = Some anchor }

let delete_selection t =
  match selection_range t with
  | None -> t
  | Some (a, b) -> replace_range t a b ""

let select_all t =
  { t with selection_anchor = Some 0; cursor = String.length t.text }

(* --- visual lines: wrap logical lines at [width] display
   columns (textarea.rs wrapping; element labels wrap as
   ordinary text but cursor positions snap out of elements
   via move_left/right). Each visual line is
   (start_byte, text). --- *)
let visual_lines t ~width =
  let width = max 1 width in
  let lines = String.split_on_char '\n' t.text in
  let rec logical acc offset = function
    | [] -> List.rev acc
    | line :: rest ->
        (* word wrap (oracle resize frame): break at the
           last space when one exists in the segment, else
           hard-break (paste burst) *)
        let rec wrap acc pos col cur_start last_space =
          if pos >= String.length line then
            ((offset + cur_start,
              String.sub line cur_start (pos - cur_start))
             :: acc, offset + String.length line + 1)
          else
            let nxt = grapheme_next line pos in
            let g = String.sub line pos (nxt - pos) in
            let w = max 1 (Codex_text.display_width g) in
            if col > 0 && col + w > width then
              if last_space > cur_start then
                let seg =
                  String.sub line (last_space + 1)
                    (pos - last_space - 1)
                in
                wrap
                  ((offset + cur_start,
                    String.sub line cur_start
                      (last_space - cur_start))
                   :: acc)
                  pos (Codex_text.display_width seg)
                  (last_space + 1) (-1)
              else
                wrap
                  ((offset + cur_start,
                    String.sub line cur_start (pos - cur_start))
                   :: acc)
                  pos 0 pos (-1)
            else
              wrap acc nxt (col + w) cur_start
                (if g = " " then pos else last_space)
        in
        let acc, next_offset = wrap acc 0 0 0 (-1) in
        logical acc next_offset rest
  in
  logical [] 0 lines

(* (row, col) of the cursor within visual_lines ~width. *)
let cursor_visual t ~width =
  let lines = visual_lines t ~width in
  let rec go row = function
    | [] -> (max 0 (List.length lines - 1), 0)
    | (start, text) :: rest ->
        let stop = start + String.length text in
        (* cursor at a wrap point belongs to the next row,
           except at the very end of the buffer *)
        if t.cursor < stop || (t.cursor = stop && rest = []) then
          ( row,
            Codex_text.display_width
              (String.sub t.text start (t.cursor - start)) )
        else if t.cursor = stop then
          (* may be the newline itself: end of this row *)
          if stop < String.length t.text && t.text.[stop] = '\n' then
            (row, Codex_text.display_width text)
          else go (row + 1) rest
        else go (row + 1) rest
  in
  go 0 lines

let move_visual t ~width delta =
  let lines = visual_lines t ~width in
  let row, col = cursor_visual t ~width in
  let target = row + delta in
  if target < 0 then { t with cursor = 0; selection_anchor = None }
  else if target >= List.length lines then
    { t with cursor = String.length t.text; selection_anchor = None }
  else
    let start, text = List.nth lines target in
    let rec walk pos used =
      if pos >= String.length text then start + pos
      else
        let nxt = grapheme_next text pos in
        let w =
          max 1
            (Codex_text.display_width (String.sub text pos (nxt - pos)))
        in
        if used + w > col then start + pos else walk nxt (used + w)
    in
    { t with cursor = walk 0 0; selection_anchor = None }

(* Dispatch one key event through the editor keymap.
   Returns [None] when the key is not an editor action
   (caller handles submit/queue/history/popups). Plain
   Enter is insert_newline in the editor table but the
   composer intercepts it as submit first (composer.submit),
   so it is excluded here. *)
let handle_key t (ev : Codex_key.event) =
  let open Codex_key in
  let pressed action = action_pressed "editor" action ev in
  (* shift+arrows/home/end extend the selection *)
  if ev.modifiers = shift then
    match ev.code with
    | Left -> Some (extend_selection t move_left)
    | Right -> Some (extend_selection t move_right)
    | Up -> Some (extend_selection t move_up)
    | Down -> Some (extend_selection t move_down)
    | Home -> Some (extend_selection t move_line_start)
    | End -> Some (extend_selection t move_line_end)
    (* shifted printable chars are text input (uppercase
       letters arrive with the shift modifier from the
       terminal reader; dropping them ate "$HOME") *)
    | Char c -> Some (insert_char t c)
    | Text s -> Some (insert t s)
    | _ -> None
  else
  (* typing/deleting over a selection replaces it *)
  if selection_range t <> None
     && (ev.code = Backspace || ev.code = Delete)
  then Some (delete_selection t)
  else
  let t =
    match (selection_range t, ev.code) with
    | Some _, (Char _ | Text _) when ev.modifiers = no_mods ->
        delete_selection t
    | _ -> t
  in
  if pressed "insert_newline" && ev.code <> Enter then
    Some (insert_newline t)
  else if pressed "move_left" then Some (move_left t)
  else if pressed "move_right" then Some (move_right t)
  else if pressed "move_up" then Some (move_up t)
  else if pressed "move_down" then Some (move_down t)
  else if pressed "move_word_left" then Some (move_word_left t)
  else if pressed "move_word_right" then Some (move_word_right t)
  else if pressed "move_line_start" then Some (move_line_start t)
  else if pressed "move_line_end" then Some (move_line_end t)
  else if pressed "delete_backward" then Some (delete_backward t)
  else if pressed "delete_forward" then Some (delete_forward t)
  else if pressed "delete_backward_word" then
    Some (delete_backward_word t)
  else if pressed "delete_forward_word" then Some (delete_forward_word t)
  else if pressed "kill_line_start" then Some (kill_line_start t)
  else if pressed "kill_whole_line" then Some (kill_whole_line t)
  else if pressed "kill_line_end" then Some (kill_line_end t)
  else if pressed "yank" then Some (yank t)
  else
    match ev.code with
    | Text s when ev.modifiers = no_mods -> Some (insert t s)
    | Char c when ev.modifiers = no_mods || ev.modifiers = shift ->
        Some (insert_char t c)
    | _ -> None

(* set_text_clearing_elements (textarea.rs): replace text,
   clear atomic elements, clamp the cursor into the new
   text on a char boundary (it does not jump to the end;
   that is set_text).  Kill buffer persists. *)
let set_text_clearing_elements t text =
  { t with
    text;
    cursor = clamp_boundary text t.cursor;
    preferred_col = None;
    elements = [];
    selection_anchor = None }

let insert_str_at t pos inserted = replace_range t pos pos inserted

let set_cursor t pos =
  { t with cursor = clamp_boundary t.text pos; preferred_col = None }

(* move_cursor_to_beginning_of_line(move_up_at_bol):
   Ctrl-A at beginning of line goes to the beginning of
   the previous line. *)
let move_line_start_or_up t move_up_at_bol =
  let ls = line_start t.text t.cursor in
  if move_up_at_bol && t.cursor = ls && ls > 0 then
    { t with
      cursor = line_start t.text (ls - 1);
      preferred_col = None }
  else { t with cursor = ls; preferred_col = None }

(* move_cursor_to_end_of_line(move_down_at_eol): Ctrl-E
   at end of line goes to the end of the next line. *)
let move_line_end_or_down t move_down_at_eol =
  let le = line_end t.text t.cursor in
  if move_down_at_eol && t.cursor = le && le < String.length t.text
  then
    { t with
      cursor = line_end t.text (le + 1);
      preferred_col = None }
  else { t with cursor = le; preferred_col = None }

let beginning_of_previous_word t = word_left_pos t.text t.cursor
let end_of_next_word t = word_right_pos t.text t.cursor
