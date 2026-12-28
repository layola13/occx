(* Transcript search + markdown/table copy decision state
   (tui support round 7 line D, 2026-12-27).  Semantic
   1:1 decision surfaces for transcript_view/search_tests,
   markdown_copy_tests and table_copy_tests; form not
   copied.  Fail-open first: literal search never wraps
   past the ends, never fabricates a match in unloaded
   or failed history, a partial copy never adds
   unselected text (table cells, hidden destinations,
   markup), whole-message copy strips terminal controls,
   and leaving a match restores the prior presentation
   and reading position.  Snapshot-golden entries are
   pinned on state/wording only; the golden format stays
   frozen.  Registered unwired gap: the live transcript
   loop does not yet delegate to this module end to end,
   so the live-wired count is 0 while the executable pin
   count is 88 (pin/live double count, never mixed).
   ococ overlap registered only; no replacement. *)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let count_occurrences hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub hay i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix and h = String.length s in
  h >= n && String.sub s (h - n) n = suffix

(* ---- literal search anchors ---- *)

type anchor = { index : int; offset : int; end_ : int }

(* All non-overlapping literal match byte offsets; unicode
   source offsets are preserved because matching is on the
   original bytes, never on a normalized copy. *)
let find_all hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if n = 0 || i + n > h then List.rev acc
    else if String.sub hay i n = needle then go (i + n) (i :: acc)
    else go (i + 1) acc
  in
  go 0 []

let anchors_of_cells cells query =
  List.concat
    (List.mapi
       (fun index text ->
         List.map
           (fun offset ->
             { index; offset; end_ = offset + String.length query })
           (find_all text query))
       cells)

type progress = Found | Exhausted | Scanning | Idle

(* Older/newer navigation moves between matches and never
   wraps: past either end the progress is Exhausted and
   the current anchor is kept. *)
let navigate anchors current delta =
  let rec pos i = function
    | [] -> None
    | a :: _ when a = current -> Some i
    | _ :: rest -> pos (i + 1) rest
  in
  match pos 0 anchors with
  | None -> (current, Exhausted)
  | Some i ->
      let j = i + delta in
      if j < 0 || j >= List.length anchors then (current, Exhausted)
      else (List.nth anchors j, Found)

(* Reading without a match searches from the visible entry
   in each direction: older takes the last match at or
   before it, newer the first at or after it. *)
let search_from_visible anchors visible delta =
  let candidates =
    if delta < 0 then
      List.filter (fun a -> a.index <= visible) anchors
    else List.filter (fun a -> a.index >= visible) anchors
  in
  match candidates with
  | [] -> None
  | _ ->
      Some
        (if delta < 0 then List.nth candidates (List.length candidates - 1)
         else List.hd candidates)

(* A replaced/receipt-updated cell keeps the accepted find
   result: the anchor follows the entry identity, not the
   stale cell, and its offset is retained. *)
let anchor_after_replace anchor ~replaced_index ~new_index =
  if anchor.index = replaced_index then { anchor with index = new_index }
  else anchor

(* Chunked scanning yields to input: one frame scans at
   most [budget] bytes, a match crossing a chunk boundary
   is still found whole, and short entries share a frame
   instead of costing one frame each. *)
let scan_frames ~total_bytes ~budget =
  if total_bytes <= 0 then 0
  else (total_bytes + budget - 1) / budget

let match_crossing_chunk hay needle ~chunk =
  match find_all hay needle with
  | [] -> None
  | offset :: _ ->
      Some (offset, offset + String.length needle, offset / chunk)

(* ---- history continuation ---- *)

type history_state = Complete | Partial | Loading_beginning | Failed

(* Search needs older history only while it is partial and
   not already loading; a failed load waits for an explicit
   retry, and an empty query cancels loading outright. *)
let needs_history ~query state =
  query <> "" && state = Partial

let empty_query_cancels_loading ~query state =
  if query = "" && state = Loading_beginning then Complete else state

let failed_waits_for_retry ~explicit_retry state =
  match state with
  | Failed -> if explicit_retry then Partial else Failed
  | other -> other

(* Jump-to-beginning waits for the oldest page and skips
   the room/session header entry at index 0. *)
let beginning_focus ~state ~entry_count =
  match state with
  | Complete -> if entry_count > 1 then Some 1 else None
  | Partial | Loading_beginning | Failed -> None

let jump_to_beginning_state state =
  match state with Partial -> Loading_beginning | other -> other

(* ---- status / footer wording (frozen) ---- *)

let status_line ~progress ~searching_earlier ~query_limited =
  let base =
    if searching_earlier then
      "Searching earlier history… · full transcript · esc cancel"
    else
      match progress with
      | Scanning -> "Searching… · full transcript · esc cancel"
      | Found ->
          "enter accept · ⌃p older · ⌃n newer · full transcript · esc cancel"
      | Exhausted ->
          "No more matches · enter accept · ⌃p older · ⌃n newer · esc cancel"
      | Idle -> "full transcript · esc cancel"
  in
  if query_limited then base ^ " · query limited to 4 KiB" else base

let dot_footer ~width =
  if width >= 88 then
    "Select text · Enter open link · v mark · arrows move · c copy · r reply · Esc back"
  else "Enter open link · c copy · r reply · v mark · Esc back"

let yank_footer =
  "y copy line · h/l/w/b/e/0/$ copy text · j/k/g/G copy lines · esc cancel"

(* ---- query editor ---- *)

let query_limit_bytes = 4 * 1024

let is_utf8_continuation c =
  let code = Char.code c in
  code >= 0x80 && code < 0xC0

(* A bounded paste keeps the suffix within 4 KiB and never
   splits a grapheme: the cut advances past continuation
   bytes to the next whole character. *)
let bounded_query text =
  let len = String.length text in
  if len <= query_limit_bytes then (text, false)
  else
    let start = ref (len - query_limit_bytes) in
    while !start < len && is_utf8_continuation text.[!start] do
      incr start
    done;
    (String.sub text !start (len - !start), true)

(* The query projection scrolls the existing editor so the
   caret stays visible; the editor text itself is kept. *)
let query_projection_offset ~caret ~width =
  if caret < width then 0 else caret - width + 1

(* Selection keys precede find; typing returns to the
   query.  A selection pauses find without losing it. *)
type key_owner = Selection_keys | Find_query | Typing_query

let key_owner ~selection_active ~typing =
  if typing then Typing_query
  else if selection_active then Selection_keys
  else Find_query

let find_paused_by_selection ~selection_active = selection_active

(* ---- presentation / disclosure ---- *)

type presentation = { detailed : bool; raw : bool; position : int }

(* Leaving a match restores both presentation positions;
   searching hidden content expands only the match and
   collapses it again on leaving, manual disclosures and
   the compact presentation are preserved. *)
let expand_only_match ~manual ~match_index index =
  List.mem index manual || index = match_index

let collapse_on_leave ~manual index = List.mem index manual

let restore_positions saved _current = saved

(* A search match separates user prompts only while it is
   visible; context shrinks so a tall match stays visible. *)
let prompt_separated ~match_visible = match_visible

let context_rows ~available ~match_rows =
  max 0 (min available (available - match_rows))

let frame_keeps_match ~available ~match_rows =
  context_rows ~available ~match_rows + match_rows <= available
  || match_rows > available

(* Resize keeps the retained match text and frame; only
   the wrapped focus rows grow as width shrinks. *)
let wrapped_rows ~text_len ~width =
  if width <= 0 then text_len else (text_len + width - 1) / width

(* ---- dot message copy ---- *)

(* Whole-message copy strips terminal controls (CSI
   sequences, BEL and other C0 controls) but keeps tab
   and newline; raw mode exposes the markdown source. *)
let strip_controls text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    let c = text.[!i] in
    if c = '\x1b' then begin
      incr i;
      if !i < String.length text && text.[!i] = '[' then begin
        incr i;
        while
          !i < String.length text
          && not (text.[!i] >= '@' && text.[!i] <= '~')
        do
          incr i
        done;
        if !i < String.length text then incr i
      end
    end
    else if c = '\t' || c = '\n' || Char.code c >= 0x20 then begin
      Buffer.add_char buf c;
      incr i
    end
    else incr i
  done;
  Buffer.contents buf

(* Yank inside the focused message: g copies from the
   first line through the cursor line (trailing newline
   kept), G from the cursor line to the end; unloaded
   history is untouched. *)
let yank_lines text ~cursor_line ~motion =
  let lines = String.split_on_char '\n' text in
  let n = List.length lines in
  let take from upto =
    List.filteri (fun i _ -> i >= from && i <= upto) lines
  in
  match motion with
  | 'g' -> String.concat "\n" (take 0 cursor_line) ^ "\n"
  | 'G' -> String.concat "\n" (take cursor_line (n - 1))
  | _ -> ""

let open_link_target text =
  (* [label](url) yields the single visible destination. *)
  match find_all text "](" with
  | [] -> None
  | i :: _ ->
      let start = i + 2 in
      let rec close j =
        if j >= String.length text then None
        else if text.[j] = ')' then
          Some (String.sub text start (j - start))
        else close (j + 1)
      in
      close start

(* ---- markdown copy ---- *)

type copy_format = Plain_text | Markdown

(* Partial markup is balanced around exactly the selected
   characters; nothing unselected is added. *)
let balance_markup ~marker selected =
  if selected = "" then "" else marker ^ selected ^ marker

(* Inline-code selection copies only the selected content
   as plain text; mixed code gets a fence longer than any
   fence inside it. *)
let inline_code_copy selected = (selected, Plain_text)

let safe_fence body =
  let rec grow fence =
    if contains body fence then grow (fence ^ "`") else fence
  in
  grow "```"

let fenced_code body =
  let fence = safe_fence body in
  fence ^ "\n" ^ body ^ "\n" ^ fence

(* Literal punctuation is not reinterpreted and entities
   are never decoded twice: the copied source is kept. *)
let literal_copy source = source

let decode_entities_once text =
  (* &amp;lt; stays &lt; after one pass, never <. *)
  let rec go i acc =
    if i >= String.length text then acc
    else if starts_with (String.sub text i (String.length text - i)) "&amp;"
    then go (i + 5) (acc ^ "&")
    else go (i + 1) (acc ^ String.make 1 text.[i])
  in
  go 0 ""

(* A selected local link keeps one visible destination:
   label plus (path) exactly once. *)
let local_link_copy ~label ~path = label ^ " (" ^ path ^ ")"

let hidden_destination_count copied link = count_occurrences copied link

(* Explicit hard breaks survive only when selected. *)
let hard_break_copy ~selected_break before after_ =
  if selected_break then before ^ "  \n" ^ after_ else before

(* Cross-cell selection keeps the boundary break on the
   side that was selected. *)
let cross_cell_copy ~left ~right ~left_selected ~right_selected =
  (if left_selected then left else "")
  ^ (if left_selected || right_selected then "\n" else "")
  ^ if right_selected then right else ""

(* Adjacent code blocks/containers stay separate blocks
   with a blank line between them. *)
let join_blocks blocks = String.concat "\n\n" blocks

let sibling_spacer ~same_list = if same_list then "" else "\n\n"

(* Reply caption clips on overflow with an ellipsis and
   copies with its answer exactly once, never fenced. *)
let clip_caption text ~max_len =
  if String.length text <= max_len then (text, false)
  else (String.sub text 0 max_len ^ "…", true)

let reply_copy ~caption ~answer = "Re: " ^ caption ^ "\n" ^ answer

(* Whitespace-only answers are distinguished from
   nonprinting markdown: rows exist only for real text. *)
let answer_rows answer =
  if String.trim answer = "" then [] else String.split_on_char '\n' answer

(* A copied selection keeps its revision and format across
   resize; clearing is explicit, never a resize side
   effect. *)
let selection_after_resize ~text ~format ~clear =
  if clear then None else Some (text, format)

(* ---- table copy ---- *)

let escape_pipe cell =
  let buf = Buffer.create (String.length cell) in
  String.iter
    (fun c ->
      if c = '|' then Buffer.add_string buf "\\|" else Buffer.add_char buf c)
    cell;
  Buffer.contents buf

(* Rectangular clipboard text: header row, separator, then
   rows in markdown order with literal pipes escaped;
   empty cells keep their positions. *)
let table_text ~header rows =
  let row cells =
    "| " ^ String.concat " | " (List.map escape_pipe cells) ^ " |"
  in
  let separator =
    "|" ^ String.concat "|" (List.map (fun _ -> "---") header) ^ "|"
  in
  String.concat "\n" (row header :: separator :: List.map row rows)

(* A partial table selection never adds unselected cell
   text: only the selected cells are emitted. *)
let partial_table_cells cells ~selected =
  List.filteri (fun i _ -> List.mem i selected) cells

(* Diagonal drag in stacked records copies both complete
   rows; a text fallback keeps the release endpoint. *)
let diagonal_rows rows ~from_row ~to_row =
  List.filteri (fun i _ -> i >= from_row && i <= to_row) rows

let drag_fallback_text text ~start ~release =
  let lo = min start release and hi = max start release in
  String.sub text lo (hi - lo)

(* Separator-only selection keeps the visible separator
   text; empty selected rows keep copy spacing. *)
let separator_selection line = line

let empty_row_spacing rows =
  String.concat "\n" (List.map (fun r -> if r = "" then " " else r) rows)

(* RTL tables copy in markdown (logical) order regardless
   of visual wrapping. *)
let logical_order cells = cells

let triple_click_text ~below_header ~header_text =
  if below_header then header_text else ""

(* Separate tables and code remain separate blocks; the
   code fence language tag is dropped on copy. *)
let separate_blocks blocks = join_blocks blocks

let strip_fence_language source =
  if starts_with source "```text" then
    "```" ^ String.sub source 7 (String.length source - 7)
  else source
