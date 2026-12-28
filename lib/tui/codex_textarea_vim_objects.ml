(* Vim text objects and numeric counts for the textarea.
   Upstream: bottom_pane/textarea/vim.rs (19 residual
   declarations) and vim_counts.rs (6) at 52baeae.
   Byte ranges into the draft; atomic elements are ranges
   whose interior delimiters do not count.  Key bindings
   arrive as already-classified key names, matching the
   keymap lookup order upstream.  Instants are ms.
   ococ overlap: lib/tui_input.ml editor motions and
   lib/vim shapes; word-object/count semantics are codex. *)

type vim_mode = Normal | Insert | Replace

type vim_motion =
  | Left | Right | Up | Down | WordForward | WordBackward
  | WordEnd | LineStart | LineEnd

type vim_text_object_scope = Inner | Around

type vim_text_object =
  | Word | BigWord | Parentheses | Brackets | Braces
  | DoubleQuote | SingleQuote | Backtick

type buffer = {
  text : string;
  cursor_pos : int;
  elements : (int * int) list;
}

let is_ws c =
  c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012'

(* Word separators of textarea.rs, needed to split small
   words the way split_word_pieces does. *)
let word_separators = "`~!@#$%^&*()-=+[{]}\\|;:'\",.<>/?"
let is_word_separator c = String.contains word_separators c

(* Split a non-whitespace run into alphanumeric / separator
   pieces, keeping byte offsets.  Upstream first splits on
   Unicode word boundaries; ASCII runs (the composer common
   case) coincide, and non-ASCII bytes stay with their
   alphanumeric piece because they are not separators. *)
let split_word_pieces run =
  let n = String.length run in
  if n = 0 then []
  else
    let rec go i start in_sep acc =
      if i >= n then List.rev ((start, String.sub run start (n - start)) :: acc)
      else
        let sep = is_word_separator run.[i] in
        if sep = in_sep then go (i + 1) start in_sep acc
        else
          go (i + 1) i sep
            ((start, String.sub run start (i - start)) :: acc)
    in
    go 1 0 (is_word_separator run.[0]) []

let vim_text_object_scope_for_event ~inner_key ~around_key key =
  if key = inner_key then Some Inner
  else if key = around_key then Some Around
  else None

let vim_text_object_for_event bindings key =
  (* bindings: (key, object) in upstream lookup order
     word, big-word, parens, brackets, braces, quotes. *)
  List.find_map
    (fun (k, obj) -> if k = key then Some obj else None)
    bindings

let non_ws_runs buf =
  let n = String.length buf.text in
  let rec go i start acc =
    if i >= n then
      List.rev (match start with None -> acc | Some s -> (s, n) :: acc)
    else if is_ws buf.text.[i] then
      go (i + 1) None
        (match start with None -> acc | Some s -> (s, i) :: acc)
    else go (i + 1) (match start with Some _ -> start | None -> Some i) acc
  in
  go 0 None []

let cursor_overlaps_range buf (s, e) = s <= buf.cursor_pos && buf.cursor_pos < e
let cursor_is_at_range_end buf (s, e) = s < e && buf.cursor_pos = e

let big_word_range_at_cursor buf =
  List.find_opt
    (fun r -> cursor_overlaps_range buf r || cursor_is_at_range_end buf r)
    (non_ws_runs buf)

let small_word_range_at_cursor buf =
  let rec scan = function
    | [] -> None
    | run :: rest ->
        if not (cursor_overlaps_range buf run || cursor_is_at_range_end buf run)
        then scan rest
        else
          let pieces =
            List.map
              (fun (off, piece) ->
                (fst run + off, fst run + off + String.length piece))
              (split_word_pieces
                 (String.sub buf.text (fst run) (snd run - fst run)))
          in
          (match List.find_opt (cursor_overlaps_range buf) pieces with
           | Some _ as hit -> hit
           | None ->
               if cursor_is_at_range_end buf run then
                 match List.rev pieces with
                 | last :: _ -> Some last
                 | [] -> Some run
               else Some run)
  in
  scan (non_ws_runs buf)

let following_whitespace_end buf start =
  let n = String.length buf.text in
  let rec go i = if i < n && is_ws buf.text.[i] then go (i + 1) else i in
  go start

let preceding_whitespace_start buf end_ =
  let rec go i = if i > 0 && is_ws buf.text.[i - 1] then go (i - 1) else i in
  go end_

let expand_word_around buf (s, e) =
  let following = following_whitespace_end buf e in
  if following > e then (s, following)
  else (preceding_whitespace_start buf s, e)

let word_text_object_range buf scope big_word =
  let inner =
    if big_word then big_word_range_at_cursor buf
    else small_word_range_at_cursor buf
  in
  Option.map
    (fun r -> match scope with Inner -> r | Around -> expand_word_around buf r)
    inner

let is_inside_element buf pos =
  List.exists (fun (s, e) -> pos >= s && pos < e) buf.elements

let paired_text_object_range buf scope open_c close_c =
  let n = String.length buf.text in
  let best = ref None in
  let consider cand =
    if fst cand <= snd cand then
      match !best with
      | Some cur when snd cur - fst cur <= snd cand - fst cand -> ()
      | _ -> best := Some cand
  in
  let rec go i stack =
    if i < n then
      let c = buf.text.[i] in
      if is_inside_element buf i then go (i + 1) stack
      else if c = open_c then go (i + 1) (i :: stack)
      else if c = close_c then
        match stack with
        | [] -> go (i + 1) []
        | open_idx :: rest ->
            if open_idx <= buf.cursor_pos && buf.cursor_pos <= i then
              consider
                (match scope with
                 | Inner -> (open_idx + 1, i)
                 | Around -> (open_idx, i + 1));
            go (i + 1) rest
      else go (i + 1) stack
  in
  go 0 [];
  !best

let is_escaped buf pos =
  let rec count i acc =
    if i > 0 && buf.text.[i - 1] = '\\' then count (i - 1) (acc + 1)
    else acc
  in
  count pos 0 mod 2 = 1

let idx_range open_idx close_idx _quote = (open_idx, close_idx + 1)

let line_bounds buf =
  let n = String.length buf.text in
  let rec back i =
    if i > 0 && buf.text.[i - 1] <> '\n' then back (i - 1) else i
  in
  let rec fwd i = if i < n && buf.text.[i] <> '\n' then fwd (i + 1) else i in
  (back buf.cursor_pos, fwd buf.cursor_pos)

let quoted_text_object_range buf scope quote =
  let line_start, line_end = line_bounds buf in
  let best = ref None in
  let consider cand =
    if fst cand <= snd cand then
      match !best with
      | Some cur when snd cur - fst cur <= snd cand - fst cand -> ()
      | _ -> best := Some cand
  in
  let rec go i open_ =
    if i < line_end then
      let c = buf.text.[i] in
      if is_inside_element buf i || c <> quote || is_escaped buf i then
        go (i + 1) open_
      else
        match open_ with
        | Some open_idx ->
            if open_idx <= buf.cursor_pos && buf.cursor_pos <= i then
              consider
                (match scope with
                 | Inner -> (open_idx + 1, i)
                 | Around -> idx_range open_idx i quote);
            go (i + 1) None
        | None -> go (i + 1) (Some i)
  in
  go line_start None;
  !best

let text_object_range buf object_ scope =
  match object_ with
  | Word -> word_text_object_range buf scope false
  | BigWord -> word_text_object_range buf scope true
  | Parentheses -> paired_text_object_range buf scope '(' ')'
  | Brackets -> paired_text_object_range buf scope '[' ']'
  | Braces -> paired_text_object_range buf scope '{' '}'
  | DoubleQuote -> quoted_text_object_range buf scope '"'
  | SingleQuote -> quoted_text_object_range buf scope '\''
  | Backtick -> quoted_text_object_range buf scope '`'

(* ---- vim_counts.rs ---- *)

let max_count = 999
let count_expiry_ms = 10_000

type vim_counts = {
  mutable expires : int option;
  mutable digits : int;
  mutable operator : int;
}

let vim_counts_default () = { expires = None; digits = 0; operator = 0 }

let counts_digits counts ~now_ms =
  match counts.expires with
  | Some deadline when now_ms >= deadline -> 0
  | _ -> counts.digits

let counts_active counts ~now_ms =
  counts_digits counts ~now_ms <> 0 || counts.operator <> 0

let counts_value counts ~now_ms =
  min max_count
    (max 1 (counts_digits counts ~now_ms) * max 1 counts.operator)

let start_operator counts ~now_ms =
  counts.operator <- counts_digits counts ~now_ms;
  counts.digits <- 0;
  counts.expires <- None

(* Returns true when the digit was consumed: plain digit
   keys only, and a leading zero is the line-start motion,
   not a count. *)
let push_digit counts ~now_ms ~modifiers_none ch =
  if ch < '0' || ch > '9' then false
  else
    let digits = counts_digits counts ~now_ms in
    if (not modifiers_none) || (digits = 0 && ch = '0') then false
    else begin
      counts.digits <-
        min max_count (digits * 10 + (Char.code ch - Char.code '0'));
      counts.expires <- Some (now_ms + count_expiry_ms);
      true
    end

let freeze counts ~now_ms =
  counts.digits <- counts_digits counts ~now_ms;
  counts.expires <- None

type pending_kind = Pending_none | Pending_operator | Pending_other

(* consume_vim_count: digits only in normal mode with no
   query open and no/operator pending; anything else (or an
   operator already pending) freezes the count so a command
   in progress owns it. *)
let consume_vim_count counts ~now_ms ~normal_mode ~query_open ~pending
    ~modifiers_none ch =
  let consumed =
    normal_mode && (not query_open)
    && (pending = Pending_none || pending = Pending_operator)
    && push_digit counts ~now_ms ~modifiers_none ch
  in
  if (not consumed) || pending <> Pending_none then freeze counts ~now_ms;
  consumed

let vim_normal_motion bindings key =
  (* Upstream order: left right down up word-fwd word-back
     word-end line-start line-end. *)
  List.find_map
    (fun (k, motion) -> if k = key then Some motion else None)
    bindings

let line_start_of text pos =
  let rec go i = if i > 0 && text.[i - 1] <> '\n' then go (i - 1) else i in
  go pos

let line_end_of text pos =
  let n = String.length text in
  let rec go i = if i < n && text.[i] <> '\n' then go (i + 1) else i in
  go pos

(* vim_line_end_cursor: last grapheme-ish byte before EOL;
   atomic boundaries are supplied by the caller through
   [prev_boundary]. *)
let vim_line_end_cursor buf ~prev_boundary =
  let eol = line_end_of buf.text buf.cursor_pos in
  let bol = line_start_of buf.text buf.cursor_pos in
  if eol = bol then bol else max bol (prev_boundary eol)

let vim_counted_lines buf count =
  let start = line_start_of buf.text buf.cursor_pos in
  let n = String.length buf.text in
  let rec go remaining end_ =
    if remaining <= 0 || end_ >= n then end_
    else
      let eol = line_end_of buf.text end_ in
      let next = eol + if eol < n then 1 else 0 in
      if next >= n then n else go (remaining - 1) next
  in
  (start, go (min count (n + 1)) start)

(* move_vim_counted over an abstract cursor: [step] applies
   one motion and returns the new cursor; iteration stops
   at a boundary (cursor unchanged) and is bounded by the
   text length, as upstream.  LineEnd with a count first
   drops count-1 lines, then goes to that line's end. *)
let move_vim_counted buf motion count ~step ~prev_boundary =
  if motion = LineEnd then
    let buf =
      if count > 1 then
        { buf with cursor_pos = snd (vim_counted_lines buf (count - 1)) }
      else buf
    in
    vim_line_end_cursor buf ~prev_boundary
  else
    let horizontal_boundary =
      match motion with
      | Left -> line_start_of buf.text buf.cursor_pos
      | Right -> vim_line_end_cursor buf ~prev_boundary
      | _ -> 0
    in
    let limit = min count (String.length buf.text + 1) in
    let rec go remaining cursor =
      if remaining <= 0 then cursor
      else
        let next = step motion cursor horizontal_boundary in
        if next = cursor then cursor else go (remaining - 1) next
    in
    go limit buf.cursor_pos
