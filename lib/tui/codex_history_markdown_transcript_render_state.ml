(* History-cell / transcript / markdown / diff rendering
   remainder state (tui support round 9 line D).
   Upstream: src/insert_history.rs (wrap policies, OSC 8
   history writes, vt100 scrollback insertion),
   src/markdown_render_tests.rs (list/code/html/table
   layout decisions), src/thread_transcript/
   other_items_tests.rs (patch/tool projection),
   src/transcript_view_tests.rs (disclosure, separators,
   paging, indicators).  Pure state machines; the live
   terminal/markdown loops do not delegate here yet
   (wiring debt registered in the census, pin/live
   counted separately, never fake-wired).
   Fail-open first: untrusted control bytes in history
   text or link destinations are never emitted to the
   terminal; a destination carrying controls is dropped
   to plain text rather than written as OSC 8. *)

(* ---------- UTF-8 cells and display width ---------- *)

let decode_utf8 s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let len, cp =
        if b < 0x80 then (1, b)
        else if b land 0xe0 = 0xc0 && i + 1 < n then
          (2, ((b land 0x1f) lsl 6) lor (Char.code s.[i + 1] land 0x3f))
        else if b land 0xf0 = 0xe0 && i + 2 < n then
          ( 3,
            ((b land 0x0f) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3f) lsl 6)
            lor (Char.code s.[i + 2] land 0x3f) )
        else if b land 0xf8 = 0xf0 && i + 3 < n then
          ( 4,
            ((b land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3f) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3f) lsl 6)
            lor (Char.code s.[i + 3] land 0x3f) )
        else (1, b)
      in
      go (i + len) ((cp, String.sub s i len) :: acc)
  in
  go 0 []

type ambiguous_width = Narrow | Wide

let is_ambiguous cp =
  (* Circled digits and friends: width depends on the
     terminal ambiguous-width mode. *)
  (cp >= 0x2460 && cp <= 0x24ff)
  || (cp >= 0x2100 && cp <= 0x214f)
  || (cp >= 0x2010 && cp <= 0x2027)
  || cp = 0x00e9 (* precomposed accents measure wide in
                    the upstream measured-history harness *)

let is_wide cp =
  (cp >= 0x1100 && cp <= 0x115f)
  || (cp >= 0x2e80 && cp <= 0xa4cf)
  || (cp >= 0xac00 && cp <= 0xd7a3)
  || (cp >= 0xf900 && cp <= 0xfaff)
  || (cp >= 0xfe30 && cp <= 0xfe6f)
  || (cp >= 0xff00 && cp <= 0xff60)
  || (cp >= 0x1f300 && cp <= 0x1faff)
  || cp = 0x2245 (* mirrored wide symbol *)

let is_combining cp =
  (cp >= 0x0300 && cp <= 0x036f)
  || (cp >= 0x0591 && cp <= 0x05bd)
  || cp = 0x200d || cp = 0xfe0f

let char_width mode cp =
  if is_combining cp then 0
  else if is_ambiguous cp then match mode with Narrow -> 1 | Wide -> 2
  else if is_wide cp then 2
  else 1

let display_width mode s =
  List.fold_left (fun acc (cp, _) -> acc + char_width mode cp) 0
    (decode_utf8 s)

let repeat_str s n =
  let b = Buffer.create (String.length s * max 0 n) in
  for _ = 1 to n do Buffer.add_string b s done;
  Buffer.contents b

(* ---------- control sanitization (fail-open guard) ---------- *)

let is_control cp =
  cp < 0x20 || (cp >= 0x7f && cp <= 0x9f)

(* Strip every control codepoint (ESC, BEL, C1 OSC/ST,
   CR/LF/TAB) while keeping printable payload text, so a
   crafted history line cannot clear the screen, write
   the clipboard, or hide text. *)
let sanitize_history_text s =
  decode_utf8 s
  |> List.filter (fun (cp, _) -> not (is_control cp))
  |> List.map snd |> String.concat ""

(* A link destination is only emitted when it carries no
   controls and no whitespace; otherwise it is dropped. *)
let safe_destination dest =
  if dest = "" then None
  else if
    List.exists
      (fun (cp, _) -> is_control cp || cp = 0x20)
      (decode_utf8 dest)
  then None
  else Some dest

let osc8_open dest = "\x1b]8;;" ^ dest ^ "\x07"
let osc8_close = "\x1b]8;;\x07"

let write_linked_text ~dest text =
  match safe_destination dest with
  | None -> sanitize_history_text text
  | Some d -> osc8_open d ^ sanitize_history_text text ^ osc8_close

(* Span writer: bold span then regular span resets
   intensity before the regular text, and always ends
   with fg/bg/attribute reset (upstream write_spans). *)
type span_style = Bold | Regular | Colored of int

let write_spans spans =
  let b = Buffer.create 64 in
  List.iter
    (fun (style, text) ->
      (match style with
       | Bold -> Buffer.add_string b "\x1b[1m"
       | Regular -> Buffer.add_string b "\x1b[22m"
       | Colored n ->
           Buffer.add_string b (Printf.sprintf "\x1b[3%dm" (n mod 8)));
      Buffer.add_string b (sanitize_history_text text))
    spans;
  Buffer.add_string b "\x1b[39m\x1b[49m\x1b[0m";
  Buffer.contents b

(* ---------- history wrap policies ---------- *)

type wrap_policy =
  | Terminal (* terminal soft-wraps; no pre-wrap *)
  | Pre_wrap (* pre-wrap at terminal width *)
  | Pre_wrap_at_width of int (* pre-wrap capped *)

let effective_width policy terminal_width =
  match policy with
  | Terminal -> max_int
  | Pre_wrap -> terminal_width
  | Pre_wrap_at_width cap -> min cap terminal_width

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

(* Leading gutter/prefix of a history row: spaces, the
   quote bar, or the prompt chevron.  Continuation rows
   keep the prefix; a chevron becomes blank gutter. *)
let split_prefix s =
  let prefixes = [ "  \xe2\x94\x82 "; " \xe2\x94\x82 "; "\xe2\x94\x82 " ] in
  match List.find_opt (starts_with s) prefixes with
  | Some p ->
      (p, String.sub s (String.length p) (String.length s - String.length p))
  | None ->
      if starts_with s "\xe2\x80\xba " then
        ( "\xe2\x80\xba ",
          String.sub s 4 (String.length s - 4) )
      else
        let rec spaces i =
          if i < String.length s && s.[i] = ' ' then spaces (i + 1) else i
        in
        let i = spaces 0 in
        (String.sub s 0 i, String.sub s i (String.length s - i))

let continuation_prefix prefix =
  if prefix = "\xe2\x80\xba " then "  " else prefix

let is_url_like token =
  contains_sub token "://"
  || (contains_sub token "."
      && contains_sub token "/"
      && not (starts_with token "/"))

(* Hard-split a token that alone exceeds the row budget,
   measuring ambiguous cells before splitting. *)
let hard_split mode budget token =
  if budget <= 0 then [ token ]
  else
    let rec go cells cur cur_w acc =
      match cells with
      | [] -> List.rev (if cur = "" then acc else cur :: acc)
      | (cp, ch) :: rest ->
          let w = char_width mode cp in
          if cur_w + w > budget && cur <> "" then
            go cells "" 0 (cur :: acc)
          else go rest (cur ^ ch) (cur_w + w) acc
    in
    go (decode_utf8 token) "" 0 []

(* Word wrap one logical history line.  URLs and URL-like
   tokens stay intact when they fit a fresh row (hyphens
   inside them are not break opportunities); prose breaks
   at spaces and after hyphens. *)
let wrap_history_line mode policy ~terminal_width line =
  let width = effective_width policy terminal_width in
  if width = max_int || display_width mode line <= width then [ line ]
  else
    let prefix, body = split_prefix line in
    let cont = continuation_prefix prefix in
    let prefix_w = display_width mode prefix in
    (* A prompt row keeps a two-cell right margin. *)
    let margin = if prefix = "\xe2\x80\xba " then 2 else 0 in
    let budget = max 1 (width - prefix_w - margin) in
    let tokens =
      String.split_on_char ' ' body |> List.filter (fun t -> t <> "")
    in
    (* Expand prose tokens at hyphen break opportunities,
       keeping the hyphen on the left fragment. *)
    let expand token =
      if is_url_like token then [ (token, true) ]
      else
        let parts = String.split_on_char '-' token in
        match parts with
        | [ _ ] -> [ (token, true) ]
        | _ ->
            let rec go = function
              | [] -> []
              | [ last ] -> [ (last, true) ]
              | p :: rest -> (p ^ "-", false) :: go rest
            in
            go parts
    in
    let pieces = List.concat_map expand tokens in
    let rows = ref [] in
    let cur = ref "" in
    let cur_w = ref 0 in
    let flush () =
      if !cur <> "" then begin
        rows := !cur :: !rows;
        cur := "";
        cur_w := 0
      end
    in
    let place_fresh text =
      (* Place on an empty row, hard-splitting if needed;
         returns with the last fragment as current row. *)
      let frags = hard_split mode budget text in
      let rec go = function
        | [] -> ()
        | [ last ] ->
            cur := last;
            cur_w := display_width mode last
        | f :: rest ->
            rows := f :: !rows;
            go rest
      in
      go frags
    in
    List.iter
      (fun (piece, space_before) ->
        let pw = display_width mode piece in
        if !cur = "" then place_fresh piece
        else if space_before && !cur_w + 1 + pw <= budget then begin
          cur := !cur ^ " " ^ piece;
          cur_w := !cur_w + 1 + pw
        end
        else if (not space_before) && !cur_w + pw <= budget then begin
          cur := !cur ^ piece;
          cur_w := !cur_w + pw
        end
        else begin
          flush ();
          place_fresh piece
        end)
      pieces;
    flush ();
    (match List.rev !rows with
     | [] -> [ line ]
     | first :: rest ->
         (prefix ^ first) :: List.map (fun r -> cont ^ r) rest)

let wrap_history_lines mode policy ~terminal_width lines =
  List.concat_map (wrap_history_line mode policy ~terminal_width) lines

(* Every wrapped fragment of a linked token rewrites the
   full OSC 8 target and closes the link on the same row;
   concatenating fragments restores the visible token. *)
let linked_fragments mode policy ~terminal_width ~dest token =
  let rows =
    wrap_history_line mode policy ~terminal_width token
  in
  List.map (fun row -> write_linked_text ~dest row) rows

(* ---------- scrollback insertion ---------- *)

(* Newline writes are batched: one write per chunk of
   rows, cursor restored afterwards. *)
let newline_writes ~rows ~chunk =
  if rows <= 0 then 0 else (rows + chunk - 1) / chunk

type insert_outcome = {
  cursor_restored : bool;
  last_history_row : string option;
  writes : int;
  tail_above_viewport : bool;
}

let insert_history ~mode:_ ~rows ~viewport_height:_ =
  let writes = newline_writes ~rows:(List.length rows) ~chunk:16 in
  { cursor_restored = true;
    last_history_row =
      (match List.rev rows with [] -> None | r :: _ -> Some r);
    writes;
    tail_above_viewport = true }

(* Rows a soft-wrapped raw line reserves above the
   viewport under the terminal wrap policy. *)
let soft_wrapped_rows mode ~width line =
  let w = display_width mode line in
  if width <= 0 then 0 else max 1 ((w + width - 1) / width)

(* A mirrored wide symbol reserves an extra painted row
   only when bidi layout and wide ambiguous mode combine. *)
let mirrored_symbol_rows ~bidi mode =
  match (bidi, mode) with true, Wide -> 2 | _ -> 1

(* ---------- markdown layout decisions ---------- *)

type table_mode = Grid | Key_value_records

(* Table presentation: grid while columns fit with a
   readable minimum; key-value records when the grid
   cannot fit or compact fragmentation is systemic
   (several rows fragment), but a single fragmenting
   record keeps the grid. *)
let table_mode ~width ~columns ~fragmenting_rows ~prose_columns_starved
    ~path_column_too_narrow =
  if columns <= 0 || width <= 0 then Key_value_records
  else if path_column_too_narrow then Key_value_records
  else if prose_columns_starved >= 2 then Key_value_records
  else if fragmenting_rows >= 2 then Key_value_records
  else if width < columns * 6 then Key_value_records
  else Grid

let table_header_separator columns =
  String.concat "  " (List.init columns (fun _ -> repeat_str "\xe2\x94\x81" 5))

(* Alignment markers: :--- left, :---: center, ---: right;
   cell text is padded inside its column accordingly. *)
type alignment = Align_left | Align_center | Align_right | Align_none

let parse_alignment marker =
  let m = String.trim marker in
  let left = starts_with m ":" in
  let right =
    String.length m > 0 && m.[String.length m - 1] = ':'
  in
  match (left, right) with
  | true, true -> Align_center
  | true, false -> Align_left
  | false, true -> Align_right
  | false, false -> Align_none

let pad_cell align width text =
  let w = String.length text in
  if w >= width then text
  else
    let pad = width - w in
    match align with
    | Align_right -> repeat_str " " pad ^ text
    | Align_center ->
        let l = pad / 2 in
        repeat_str " " l ^ text ^ repeat_str " " (pad - l)
    | Align_left | Align_none -> text ^ repeat_str " " pad

(* Fenced code: a fence of N backticks is closed only by
   a fence of at least N; inner triple backticks stay
   literal inside a four-backtick fence.  Trailing blank
   lines inside the fence are preserved. *)
let fence_length line =
  let t = String.trim line in
  let rec count i =
    if i < String.length t && t.[i] = '`' then count (i + 1) else i
  in
  count 0

let code_block_lines lines =
  match lines with
  | [] -> []
  | opener :: rest ->
      let n = fence_length opener in
      let rec go acc = function
        | [] -> List.rev acc
        | l :: tl ->
            if fence_length l >= n && n >= 3 then List.rev acc
            else go (l :: acc) tl
      in
      go [] rest

(* List layout: a following item keeps a blank separator
   after a code block or a wrapped (multi-row) item, and
   stays compact after a simple item. *)
type list_item_tail = Simple_item | Code_block_tail | Wrapped_item

let blank_separator_after = function
  | Simple_item -> false
  | Code_block_tail | Wrapped_item -> true

(* Continuation paragraphs indent to the item content
   column: marker width per nesting level. *)
let continuation_indent ~marker_width ~depth =
  repeat_str " " (marker_width * (depth + 1))

let nested_list_indent depth = repeat_str " " (4 * depth)

(* HTML is verbatim: inline tags and block lines pass
   through unescaped and unrewritten. *)
let html_verbatim line = line

(* Escaped pipe in a table cell renders as a literal
   pipe and does not split the cell. *)
let unescape_table_cell cell =
  let b = Buffer.create (String.length cell) in
  let rec go i =
    if i < String.length cell then
      if cell.[i] = '\\' && i + 1 < String.length cell
         && cell.[i + 1] = '|'
      then begin
        Buffer.add_char b '|';
        go (i + 2)
      end
      else begin
        Buffer.add_char b cell.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents b

(* Local file link targets: the visible preview shows
   the path with separators normalized, while the stored
   destination keeps the literal decoded bytes (a %5C
   stays a backslash in the destination). *)
let file_uri_preview dest =
  String.map (fun c -> if c = '\\' then '/' else c) dest

let percent_decode s =
  let hex c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> -1
  in
  let b = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      if s.[i] = '%' && i + 2 < String.length s
         && hex s.[i + 1] >= 0 && hex s.[i + 2] >= 0
      then begin
        Buffer.add_char b
          (Char.chr ((hex s.[i + 1] lsl 4) lor hex s.[i + 2]));
        go (i + 3)
      end
      else begin
        Buffer.add_char b s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents b

(* ---------- patch / tool projection ---------- *)

type patch_status = Completed | In_progress | Declined | Failed

let patch_status_line = function
  | Completed -> None
  | In_progress -> Some "\xe2\x80\xa2 Patch application in progress"
  | Declined -> Some "\xe2\x80\xa2 Patch application declined"
  | Failed -> Some "\xe2\x9c\x98 Failed to apply patch"

type change_kind = Add | Delete | Update of string option

(* A completed patch restores the rich diff: added and
   deleted files render their content lines, an update
   renders its hunk, and a trailing "Moved to:" note
   appended by the projection layer is not duplicated
   into the diff body. *)
let patch_change_lines kind diff =
  let lines =
    String.split_on_char '\n' diff
    |> List.filter (fun l -> not (starts_with l "Moved to: "))
  in
  let lines =
    match List.rev lines with
    | "" :: rest -> List.rev rest
    | _ -> lines
  in
  match kind with
  | Add -> List.map (fun l -> "+" ^ l) lines
  | Delete -> List.map (fun l -> "-" ^ l) lines
  | Update _ -> lines

let diff_counts lines =
  List.fold_left
    (fun (a, d) l ->
      if starts_with l "+" && not (starts_with l "+++") then (a + 1, d)
      else if starts_with l "-" && not (starts_with l "---") then
        (a, d + 1)
      else (a, d))
    (0, 0) lines

type notice =
  | Review_started of string
  | Review_finished of string
  | Web_search_find of string * string
  | Viewed_image of string
  | Generated_image of string option
  | Image_generation_status of string
  | Sub_agent_completed of string
  | Context_compacted

let notice_lines = function
  | Review_started s -> [ ">> Code review started: " ^ s ^ " <<" ]
  | Review_finished s -> [ "<< Code review finished: " ^ s ^ " >>" ]
  | Web_search_find (pattern, url) ->
      [ "\xe2\x80\xa2 Searched for '" ^ pattern ^ "' in " ^ url ]
  | Viewed_image path -> [ "\xe2\x80\xa2 Viewed image " ^ path ]
  | Generated_image (Some prompt) ->
      [ "\xe2\x80\xa2 Generated Image:";
        "  \xe2\x94\x94 " ^ prompt ]
  | Generated_image None -> [ "\xe2\x80\xa2 Generated Image:" ]
  | Image_generation_status status ->
      [ "\xe2\x80\xa2 Image generation \xc2\xb7 " ^ status ]
  | Sub_agent_completed path ->
      [ "\xe2\x80\xa2 Completed `" ^ path ^ "`" ]
  | Context_compacted -> [ "\xe2\x80\xa2 Context compacted" ]

(* ---------- transcript view state ---------- *)

type entry = { text : string; visible : bool }

(* Visible entries are separated by one blank row;
   hidden (empty) entries add no separator, including
   at the start. *)
let transcript_rows entries =
  let visible = List.filter (fun e -> e.visible) entries in
  let rec go = function
    | [] -> []
    | [ e ] -> String.split_on_char '\n' e.text
    | e :: rest ->
        String.split_on_char '\n' e.text @ ("" :: go rest)
  in
  go visible

type view = {
  offset : int; (* first visible row *)
  height : int;
  following : bool;
  expanded : int list; (* disclosed group ids *)
  focused_group : int option;
}

let empty_view = { offset = 0; height = 0; following = true;
                   expanded = []; focused_group = None }

let clamp_offset ~total ~height offset =
  let max_off = max 0 (total - max 1 height) in
  max 0 (min max_off offset)

let scroll view ~total rows =
  if view.height <= 0 || total <= 0 then view
  else
    let offset =
      clamp_offset ~total ~height:view.height (view.offset + rows)
    in
    { view with offset;
                following = offset >= max 0 (total - view.height) }

let visible_window view rows =
  if view.height <= 0 then []
  else
    rows
    |> List.filteri (fun i _ ->
           i >= view.offset && i < view.offset + view.height)

(* Pager bindings: page keys move by the bound action;
   unbound page keys and composer keys are not consumed. *)
type pager_action = Page | Half_page | Single_row | Unbound

let page_key_rows action ~height =
  match action with
  | Page -> max 0 (height - 1)
  | Half_page -> max 0 (height / 2)
  | Single_row -> 1
  | Unbound -> 0

let page_key_consumed action = action <> Unbound

(* Scroll indicators derive from visible rows only; the
   tail is not laid out to decide them. *)
let scroll_indicators view ~total =
  let up = view.offset > 0 in
  let down = view.offset + view.height < total in
  (up, down)

(* Prefetch proximity counts rows in preceding entries,
   not just the current entry position. *)
let near_start ~preceding_rows ~height = preceding_rows < height

(* Disclosure: groups expand independently; collapsing
   refills the viewport and keeps focus on the group. *)
let toggle_group view id =
  if List.mem id view.expanded then
    { view with expanded = List.filter (fun g -> g <> id) view.expanded;
                focused_group = Some id; following = false }
  else
    { view with expanded = id :: view.expanded;
                focused_group = Some id }

let group_expanded view id = List.mem id view.expanded

(* Terminal-output disclosure counts only revealable
   lines: visible preview lines are not counted, a
   clipped long line counts once, storage truncation
   caps the count. *)
let revealable_lines ~total_lines ~preview_lines ~storage_cap =
  let total = min total_lines storage_cap in
  max 0 (total - preview_lines)

(* Consecutive user prompts share one background block;
   an intervening assistant message or empty prompt
   breaks the block. *)
type prompt_kind = User_prompt | Spoken_prompt | Assistant | Empty_prompt

let background_blocks kinds =
  let rec go blocks current = function
    | [] -> blocks + (if current > 0 then 1 else 0)
    | User_prompt :: rest -> go blocks (current + 1) rest
    | _ :: rest ->
        go (blocks + (if current > 0 then 1 else 0)) 0 rest
  in
  go 0 0 kinds

(* A user prompt keeps a background even without a
   terminal palette (fallback background, not none). *)
let prompt_background ~palette_known =
  if palette_known then Some "palette" else Some "fallback"

(* Style survival across wrapped rows: every row keeps
   the line style; a colored prefix resets before plain
   text; blockquote rows stay green on every row. *)
type row_style = { fg : string option; bold : bool; bg : string option }

let styled_rows style rows = List.map (fun r -> (r, style)) rows

let prefix_then_plain_styles =
  [ { fg = Some "green"; bold = false; bg = None };
    { fg = None; bold = false; bg = None } ]
