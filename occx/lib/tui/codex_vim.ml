(* Composer Vim mode.
   Upstream: codex-rs/tui/src/bottom_pane/textarea.rs vim
   state + keymap.rs vim_normal/vim_operator/vim_text_object
   contexts (bindings transcribed in Codex_keymap: i/a/A/I/
   o/O/R, h/l/k/j, w/b/e, 0/$, f/t/F/T, G, x/r/./s/D/C/Y/P/X/S/p,
   d/y/c operators, u undo, ctrl-r redo, Esc cancel).
   ococ reuse: lib/tui_input.ml has no codex vim semantics;
   editor ops delegate to Codex_textarea (which itself notes
   tui_input as grapheme engine at wiring).
   STUB: text objects (iw/aw/inner-quote/around-paren, counts, registers,
   repeat-last-change recording — textarea.rs vim impl. *)

type mode = Insert | Normal | Operator_pending of char | Replace

type t = {
  editor : Codex_textarea.t;
  mode : mode;
  yank_buffer : string;
  pending_find : [ `Find_fwd | `Find_back | `Till_fwd | `Till_back ] option;
}

let create editor =
  { editor; mode = Normal; yank_buffer = ""; pending_find = None }

let mode_name = function
  | Insert -> "insert" | Normal -> "normal"
  | Operator_pending _ -> "operator" | Replace -> "replace"

(* Vim w: start of next word (unlike editor word-right,
   which lands at word end). *)
let word_forward_pos s i =
  let n = String.length s in
  let j = ref i in
  if !j < n && Codex_textarea.is_word_char s.[!j] then
    while !j < n && Codex_textarea.is_word_char s.[!j] do incr j done
  else
    while !j < n && not (Codex_textarea.is_word_char s.[!j])
          && s.[!j] <> ' ' && s.[!j] <> '\n' do incr j done;
  while !j < n && (s.[!j] = ' ' || s.[!j] = '\t') do incr j done;
  !j

let line_range editor =
  let s = editor.Codex_textarea.text in
  let start = Codex_textarea.line_start s editor.cursor in
  let stop = Codex_textarea.line_end s editor.cursor in
  (start, stop)

let delete_range t a b =
  let s = t.editor.text in
  let removed = String.sub s a (b - a) in
  let editor =
    Codex_textarea.replace_range t.editor a b ""
  in
  ({ t with editor = { editor with cursor = a }; yank_buffer = removed },
   removed)

let find_in_line t dir target =
  let s = t.editor.text in
  let start, stop = line_range t.editor in
  let rec fwd i =
    if i >= stop then None
    else if s.[i] = target then Some i
    else fwd (i + 1)
  in
  let rec back i =
    if i < start then None
    else if s.[i] = target then Some i
    else back (i - 1)
  in
  match dir with
  | `Find_fwd -> fwd (t.editor.cursor + 1)
  | `Till_fwd -> Option.map (fun i -> i - 1) (fwd (t.editor.cursor + 1))
  | `Find_back -> back (t.editor.cursor - 1)
  | `Till_back -> Option.map (fun i -> i + 1) (back (t.editor.cursor - 1))

(* One key in Normal/Operator/Replace mode. Insert mode keys
   go through Codex_textarea.handle_key; Esc leaves Insert. *)
let handle_key t (ev : Codex_key.event) =
  let open Codex_key in
  match t.mode with
  | Insert ->
      if ev.code = Esc then
        { t with mode = Normal; editor = Codex_textarea.move_left t.editor }
      else
        (match Codex_textarea.handle_key t.editor ev with
         | Some editor -> { t with editor }
         | None -> t)
  | Replace -> (
      match ev.code with
      | Char c ->
          let editor =
            if t.editor.cursor < String.length t.editor.text then
              Codex_textarea.replace_range t.editor t.editor.cursor
                (Codex_textarea.next_boundary t.editor.text t.editor.cursor)
                (String.make 1 c)
            else t.editor
          in
          { t with editor }
      | Esc -> { t with mode = Normal }
      | _ -> t)
  | Operator_pending op -> (
      let finish editor yank =
        { t with editor; yank_buffer = yank; mode = Normal }
      in
      match ev.code with
      | Esc -> { t with mode = Normal }
      | Char c when c = op ->
          (* dd / yy / cc: whole line *)
          let start, stop = line_range t.editor in
          let stop =
            if stop < String.length t.editor.text then stop + 1 else stop
          in
          let line = String.sub t.editor.text start (stop - start) in
          if op = 'y' then finish t.editor line
          else
            let t', _ = delete_range t start stop in
            { t' with mode = (if op = 'c' then Insert else Normal) }
      | Char 'w' ->
          let target = word_forward_pos t.editor.text t.editor.cursor in
          if op = 'y' then
            finish t.editor
              (String.sub t.editor.text t.editor.cursor
                 (target - t.editor.cursor))
          else
            let t', _ = delete_range t t.editor.cursor target in
            { t' with mode = (if op = 'c' then Insert else Normal) }
      | Char '$' ->
          let _, stop = line_range t.editor in
          if op = 'y' then
            finish t.editor
              (String.sub t.editor.text t.editor.cursor
                 (stop - t.editor.cursor))
          else
            let t', _ = delete_range t t.editor.cursor stop in
            { t' with mode = (if op = 'c' then Insert else Normal) }
      | Char '0' ->
          let start, _ = line_range t.editor in
          if op = 'y' then
            finish t.editor
              (String.sub t.editor.text start (t.editor.cursor - start))
          else
            let t', _ = delete_range t start t.editor.cursor in
            { t' with mode = (if op = 'c' then Insert else Normal) }
      | _ -> { t with mode = Normal })
  | Normal -> (
      match t.pending_find with
      | Some dir -> (
          match ev.code with
          | Char c ->
              let editor =
                match find_in_line t dir c with
                | Some i -> { t.editor with cursor = i }
                | None -> t.editor
              in
              { t with editor; pending_find = None }
          | _ -> { t with pending_find = None })
      | None -> (
          match ev.code with
          | Char 'i' -> { t with mode = Insert }
          | Char 'a' ->
              { t with mode = Insert;
                editor = Codex_textarea.move_right t.editor }
          | Char 'A' ->
              { t with mode = Insert;
                editor = Codex_textarea.move_line_end t.editor }
          | Char 'I' ->
              { t with mode = Insert;
                editor = Codex_textarea.move_line_start t.editor }
          | Char 'o' ->
              let editor =
                Codex_textarea.insert_newline
                  (Codex_textarea.move_line_end t.editor)
              in
              { t with mode = Insert; editor }
          | Char 'O' ->
              let editor =
                Codex_textarea.move_line_start t.editor
                |> Codex_textarea.insert_newline
                |> Codex_textarea.move_up
              in
              { t with mode = Insert; editor }
          | Char 'R' -> { t with mode = Replace }
          | Char 'h' -> { t with editor = Codex_textarea.move_left t.editor }
          | Char 'l' -> { t with editor = Codex_textarea.move_right t.editor }
          | Char 'k' -> { t with editor = Codex_textarea.move_up t.editor }
          | Char 'j' -> { t with editor = Codex_textarea.move_down t.editor }
          | Char 'w' ->
              { t with
                editor =
                  { t.editor with
                    cursor = word_forward_pos t.editor.text t.editor.cursor } }
          | Char 'b' ->
              { t with editor = Codex_textarea.move_word_left t.editor }
          | Char '0' ->
              { t with editor = Codex_textarea.move_line_start t.editor }
          | Char '$' ->
              { t with editor = Codex_textarea.move_line_end t.editor }
          | Char 'G' ->
              { t with
                editor =
                  { t.editor with cursor = String.length t.editor.text } }
          | Char 'f' -> { t with pending_find = Some `Find_fwd }
          | Char 'F' -> { t with pending_find = Some `Find_back }
          | Char 't' -> { t with pending_find = Some `Till_fwd }
          | Char 'T' -> { t with pending_find = Some `Till_back }
          | Char 'x' -> { t with editor = Codex_textarea.delete_forward t.editor }
          | Char 'X' ->
              { t with editor = Codex_textarea.delete_backward t.editor }
          | Char 'D' ->
              let _, stop = line_range t.editor in
              let t', _ = delete_range t t.editor.cursor stop in
              t'
          | Char 'C' ->
              let _, stop = line_range t.editor in
              let t', _ = delete_range t t.editor.cursor stop in
              { t' with mode = Insert }
          | Char 's' ->
              let editor = Codex_textarea.delete_forward t.editor in
              { t with editor; mode = Insert }
          | Char 'p' ->
              { t with
                editor =
                  Codex_textarea.insert
                    (Codex_textarea.move_right t.editor)
                    t.yank_buffer }
          | Char 'P' ->
              { t with editor = Codex_textarea.insert t.editor t.yank_buffer }
          | Char ('d' | 'y' | 'c' as op) ->
              { t with mode = Operator_pending op }
          | Char 'u' -> { t with editor = Codex_textarea.undo t.editor }
          | Char 'r' when ev.modifiers.ctrl ->
              { t with editor = Codex_textarea.redo t.editor }
          | _ -> t))
