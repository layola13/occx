(* Composer text editor, pure logic.
   Upstream: codex-rs/tui/src/bottom_pane/textarea.rs
   (TextArea: UTF-8 text, byte cursor_pos, kill_buffer for
   Ctrl+K/Ctrl+Y, elements that move atomically, vim state)
   + editor keymap defaults in keymap.rs (see codex_keymap
   "editor" context). First pass transcribes the editing
   operations those bindings invoke; wrapping/rendering,
   mouse selection, text elements (paste/image chips as
   atomic ranges) and vim are STUBs below.
   ococ reuse: lib/tui_input.ml is the proven editor kernel
   (grapheme movement, history, paste folding) — wiring
   should delegate grapheme/width handling there; this
   module keeps codex semantics (kill buffer, word rules)
   and moves by Unicode codepoint for now.
   STUB: grapheme clusters — upstream textarea.rs uses
   unicode segmentation; ococ tui_input.ml already does. *)

type t = {
  text : string;
  cursor : int; (* byte offset, always on a char boundary *)
  kill_buffer : string;
  undo_stack : (string * int) list;
  redo_stack : (string * int) list;
  preferred_col : int option; (* codepoint column for up/down *)
}

let empty =
  {
    text = "";
    cursor = 0;
    kill_buffer = "";
    undo_stack = [];
    redo_stack = [];
    preferred_col = None;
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

let push_undo t =
  { t with undo_stack = (t.text, t.cursor) :: t.undo_stack; redo_stack = [] }

let replace_range t a b inserted =
  let t = push_undo t in
  let text =
    sub t.text 0 a ^ inserted ^ sub t.text b (String.length t.text)
  in
  { t with text; cursor = a + String.length inserted; preferred_col = None }

let insert t s = replace_range t t.cursor t.cursor s
let insert_char t c = insert t (String.make 1 c)
let insert_newline t = insert t "\n"

let delete_backward t =
  if t.cursor = 0 then t
  else replace_range t (prev_boundary t.text t.cursor) t.cursor ""

let delete_forward t =
  if t.cursor >= String.length t.text then t
  else replace_range t t.cursor (next_boundary t.text t.cursor) ""

let move_left t =
  { t with cursor = prev_boundary t.text t.cursor; preferred_col = None }

let move_right t =
  { t with cursor = next_boundary t.text t.cursor; preferred_col = None }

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
  | (text, cursor) :: rest ->
      { t with text; cursor; undo_stack = rest;
               redo_stack = (t.text, t.cursor) :: t.redo_stack;
               preferred_col = None }

let redo t =
  match t.redo_stack with
  | [] -> t
  | (text, cursor) :: rest ->
      { t with text; cursor; redo_stack = rest;
               undo_stack = (t.text, t.cursor) :: t.undo_stack;
               preferred_col = None }

let clear t = { (push_undo t) with text = ""; cursor = 0;
                                   preferred_col = None }

let set_text t text =
  { t with text; cursor = String.length text; preferred_col = None }

(* Dispatch one key event through the editor keymap.
   Returns [None] when the key is not an editor action
   (caller handles submit/queue/history/popups). Plain
   Enter is insert_newline in the editor table but the
   composer intercepts it as submit first (composer.submit),
   so it is excluded here. *)
let handle_key t (ev : Codex_key.event) =
  let open Codex_key in
  let pressed action = action_pressed "editor" action ev in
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
