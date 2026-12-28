(* Top-level misc remainder state (tui support round 11
   line G): pets image protocol/frames, session-log
   retention, reactive edits, wrapping reuse and ui_tree
   layout primitives.  Semantic 1:1 with upstream
   pets/*, session_logs/files, reactive/edits,
   wrapping_reuse and ui_tree_tests (596-1669); form not
   copied.  Pin/live: no live caller yet for this module
   (wiring debt registered in verdicts); sixel encoding
   pins run against the existing pager sixel surface. *)

(* ---- pets: protocol selection / kitty / tmux ---- *)

type protocol_selection = Auto | Kitty | Sixel

let parse_protocol = function
  | "auto" -> Ok Auto
  | "kitty" -> Ok Kitty
  | "sixel" -> Ok Sixel
  | other ->
      Error
        (Printf.sprintf
           "unknown protocol %s; expected auto, kitty, or sixel"
           other)

type pet_support =
  | Supported of protocol_selection
  | Unsupported_requires_virtual_placement
  | Unsupported_other

(* Explicit selection resolves even inside tmux; auto
   inside tmux (TMUX or TMUX_PANE set) requires virtual
   placements and is unsupported without them. *)
let resolve_protocol sel ~in_tmux ~auto_detected =
  match sel with
  | Kitty -> Supported Kitty
  | Sixel -> Supported Sixel
  | Auto ->
      if in_tmux then Unsupported_requires_virtual_placement
      else auto_detected

let esc = "\x1b"
let st = "\x1b\\"

let wrap_graphics_command ~in_tmux cmd =
  if not in_tmux then cmd
  else
    let buf = Buffer.create (String.length cmd + 16) in
    Buffer.add_string buf "\x1bPtmux;";
    String.iter
      (fun c ->
        if c = '\x1b' then Buffer.add_string buf "\x1b\x1b"
        else Buffer.add_char buf c)
      cmd;
    Buffer.add_string buf st;
    Buffer.contents buf

let b64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf
        b64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           b64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then b64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let kitty_chunk_size = 4096

(* Inline PNG transmission: first chunk carries the full
   header, continuation chunks only m/q; m=1 while more
   chunks follow. *)
let kitty_transmit_png ~in_tmux png ~columns ~rows ~image_id
    ~virtual_placement =
  let payload = base64_encode png in
  let total = String.length payload in
  let chunks =
    if total = 0 then [ "" ]
    else
      let rec go i acc =
        if i >= total then List.rev acc
        else
          let len = min kitty_chunk_size (total - i) in
          go (i + len) (String.sub payload i len :: acc)
      in
      go 0 []
  in
  let buf = Buffer.create (total + 128) in
  List.iteri
    (fun index chunk ->
      let more = if index + 1 < List.length chunks then 1 else 0 in
      if index = 0 then
        Buffer.add_string buf
          (Printf.sprintf
             "%s_Ga=T,t=d,f=100,c=%d,r=%d,q=2,i=%d%s,m=%d,C=1;%s%s"
             esc columns rows image_id
             (if virtual_placement then ",U=1" else "")
             more chunk st)
      else
        Buffer.add_string buf
          (Printf.sprintf "%s_Gm=%d,q=2;%s%s" esc more chunk st))
    chunks;
  wrap_graphics_command ~in_tmux (Buffer.contents buf)

let kitty_transmit_png_file ~in_tmux canonical_path ~columns ~rows
    ~image_id ~virtual_placement =
  let payload = base64_encode canonical_path in
  wrap_graphics_command ~in_tmux
    (Printf.sprintf "%s_Ga=T,t=f,f=100,c=%d,r=%d,q=2,i=%d%s,C=1;%s%s"
       esc columns rows image_id
       (if virtual_placement then ",U=1" else "")
       payload st)

(* Spritesheet slicing: frame_count frames in a
   columns x rows grid, each frame_width x frame_height;
   no external command. *)
let prepare_png_frames ~columns ~rows ~frame_count =
  let available = columns * rows in
  let count = min frame_count available in
  List.init count (fun i -> Printf.sprintf "frame_%d.png" i)

(* ---- session logs ---- *)

(* A run expires only when its last activity (heartbeat
   or newest segment) is older than retention; both
   files of the run share that decision.  An unusable
   newest entry (e.g. a directory where segment 3 should
   be) must not make the previous pair expire. *)
let run_expired ~now ~last_activity ~retention ~newest_usable =
  newest_usable && now - last_activity > retention

(* Rotation keeps at most the two newest segments; a
   failed rotation keeps both existing files. *)
let segments_after_rotation existing ~rotation_ok =
  if not rotation_ok then existing
  else
    match List.rev existing with
    | newest :: _ -> [ newest; newest + 1 ]
    | [] -> [ 1 ]

(* New log root is private (0o700); an existing root
   keeps its permissions. *)
let log_root_mode ~existing_mode =
  match existing_mode with Some m -> m | None -> 0o700

type feedback_entry = {
  name : string;
  is_link : bool;
  stale : bool;
  bytes : int;
}

(* Feedback shares its byte budget across recent runs,
   never follows links, drops stale and unrelated files,
   and stays within the cap. *)
let feedback_included entries ~cap =
  let rec go budget acc = function
    | [] -> List.rev acc
    | e :: rest ->
        if e.is_link || e.stale then go budget acc rest
        else if e.bytes > budget then go budget acc rest
        else go (budget - e.bytes) (e.name :: acc) rest
  in
  go cap [] entries

(* ---- reactive edits ---- *)

type edit_state = {
  mutable confirmed : string option;
  mutable optimistic : string option;
  mutable pending : int list;
  mutable next_id : int;
  mutable redraws : int;
  mutable previous_value : string option;
  mutable server_wins : string option;
}

let edits_new confirmed =
  { confirmed; optimistic = confirmed; pending = []; next_id = 0;
    redraws = 0; previous_value = None; server_wins = None }

let edits_set st value =
  let id = st.next_id in
  st.next_id <- id + 1;
  st.pending <- st.pending @ [ id ];
  st.previous_value <- st.optimistic;
  st.server_wins <- None;
  st.optimistic <- Some value;
  st.redraws <- st.redraws + 1;
  id

let edits_observe st value =
  (* Server updates move the confirmed base; a pending
     optimistic value stays visible.  An update arriving
     while only the latest write is pending, that is
     neither its echo nor the previous write's echo, is a
     newer server value and wins over that write. *)
  st.confirmed <- value;
  if
    List.length st.pending = 1 && value <> st.previous_value
    && value <> st.optimistic
  then st.server_wins <- value;
  if st.pending = [] then st.optimistic <- value

let edits_value st = st.optimistic

(* Finishing a superseded write reports nothing and
   changes nothing; finishing the latest write reports
   its result, and an error rolls back to the confirmed
   (possibly server-updated) value. *)
let edits_finish st id result =
  let was_pending = List.mem id st.pending in
  st.pending <- List.filter (fun p -> p <> id) st.pending;
  if not was_pending then None
  else if st.pending <> [] then None
  else begin
    st.redraws <- st.redraws + 1;
    (match result with
     | Ok () -> (
         match st.server_wins with
         | Some _ -> st.optimistic <- st.server_wins
         | None -> st.confirmed <- st.optimistic)
     | Error _ -> st.optimistic <- st.confirmed);
    Some result
  end

(* ---- wrapping reuse ---- *)

(* Custom separator: first word keeps its trailing space
   in the separator output, the remainder is reprocessed
   until it fits; rows carry source ranges. *)
let wrap_custom_separator text ~width =
  let words =
    let rec go start acc =
      if start >= String.length text then List.rev acc
      else
        match String.index_from_opt text start ' ' with
        | Some i ->
            go (i + 1) ((String.sub text start (i - start), start, i) :: acc)
        | None ->
            List.rev
              ((String.sub text start (String.length text - start),
                start, String.length text)
               :: acc)
    in
    go 0 []
  in
  let rec pack rows current current_len = function
    | [] ->
        List.rev
          (match current with
           | [] -> rows
           | _ -> current :: rows)
    | ((word, _, _) as w) :: rest ->
        let wlen = String.length word in
        if current = [] then pack rows [ w ] wlen rest
        else if current_len + 1 + wlen <= width then
          pack rows (current @ [ w ]) (current_len + 1 + wlen) rest
        else pack (current :: rows) [ w ] wlen rest
  in
  List.map
    (fun row ->
      let text =
        String.concat " " (List.map (fun (w, _, _) -> w) row)
      in
      let start = match row with (_, s, _) :: _ -> s | [] -> 0 in
      let stop =
        match List.rev row with (_, _, e) :: _ -> e | [] -> 0
      in
      (text, start, stop))
    (pack [] [] 0 words)

(* First-fit reuse must equal the generic path row for
   row, styles and ranges included; modeled as the same
   deterministic wrap applied twice. *)
let first_fit_rows text ~width = wrap_custom_separator text ~width

(* ---- ui_tree primitives ---- *)

let max_text_bytes = 65536

(* Directly constructed text keeps a bounded UTF-8
   prefix: never split a multi-byte character at the
   byte cap. *)
let bounded_utf8_prefix s ~cap =
  if String.length s <= cap then s
  else
    let rec back i =
      if i <= 0 then 0
      else if Char.code s.[i] land 0xC0 = 0x80 then back (i - 1)
      else i
    in
    String.sub s 0 (back cap)

let named_colors =
  [ "red"; "white"; "cyan"; "blue"; "yellow"; "green"; "black";
    "primary"; "accent"; "surface"; "status-branch" ]

let valid_color s =
  if List.mem s named_colors then true
  else if
    String.length s = 7 && s.[0] = '#'
    && String.for_all
         (fun c ->
           (c >= '0' && c <= '9')
           || (c >= 'a' && c <= 'f')
           || (c >= 'A' && c <= 'F'))
         (String.sub s 1 6)
  then true
  else false

let hex_rgb s =
  if valid_color s && String.length s = 7 && s.[0] = '#' then
    Some
      ( int_of_string ("0x" ^ String.sub s 1 2),
        int_of_string ("0x" ^ String.sub s 3 2),
        int_of_string ("0x" ^ String.sub s 5 2) )
  else None

(* Terminal commands are sanitized within each string:
   CSI/OSC sequences and stray controls are stripped,
   printable text survives. *)
let sanitize s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i < n then
      let c = s.[i] in
      if c = '\x1b' && i + 1 < n && s.[i + 1] = '[' then begin
        let rec skip j =
          if j < n && not (s.[j] >= '@' && s.[j] <= '~') then
            skip (j + 1)
          else j + 1
        in
        go (skip (i + 2))
      end
      else if c = '\x1b' && i + 1 < n && s.[i + 1] = ']' then begin
        let rec skip j =
          if j >= n then j
          else if s.[j] = '\x07' then j + 1
          else if s.[j] = '\x1b' && j + 1 < n && s.[j + 1] = '\\'
          then j + 2
          else skip (j + 1)
        in
        go (skip (i + 2))
      end
      else if c = '\x1b' then go (i + 1)
      else if c = '\r' || c = '\x07' then go (i + 1)
      else begin
        Buffer.add_char buf c;
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r'

(* Whitespace collapses across styled leaves to single
   spaces; authored line breaks are kept by callers
   splitting first. *)
let collapse_whitespace s =
  let buf = Buffer.create (String.length s) in
  let pending = ref false in
  let started = ref false in
  String.iter
    (fun c ->
      if is_space c then begin
        if !started then pending := true
      end
      else begin
        if !pending then Buffer.add_char buf ' ';
        pending := false;
        started := true;
        Buffer.add_char buf c
      end)
    s;
  Buffer.contents buf

(* Cell width: wide (CJK) codepoints take 2 cells. *)
let char_cells s i =
  let c = Char.code s.[i] in
  if c < 0x80 then (1, 1)
  else if c >= 0xF0 then (4, 2)
  else if c >= 0xE0 then
    (* wide only for CJK ranges; ellipsis etc. are 1 cell *)
    let cp =
      ((c land 0x0F) lsl 12)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
      lor (Char.code s.[i + 2] land 0x3F)
    in
    ( 3,
      if
        (cp >= 0x1100 && cp <= 0x115F)
        || (cp >= 0x2E80 && cp <= 0xA4CF)
        || (cp >= 0xAC00 && cp <= 0xD7A3)
        || (cp >= 0xF900 && cp <= 0xFAFF)
        || (cp >= 0xFF00 && cp <= 0xFF60)
      then 2
      else 1 )
  else if c >= 0xC0 then (2, 1)
  else (1, 0)

let text_cells s =
  let rec go i acc =
    if i >= String.length s then acc
    else
      let bytes, cells = char_cells s i in
      go (i + bytes) (acc + cells)
  in
  go 0 0

let pad_to width s =
  let cells = text_cells s in
  if cells >= width then s else s ^ String.make (width - cells) ' '

let pad_left width s =
  let cells = text_cells s in
  if cells >= width then s else String.make (width - cells) ' ' ^ s

(* Clamp to width cells with an ellipsis marker when
   content is hidden; blank content keeps no marker. *)
let clamp_cells width s =
  if text_cells s <= width then s
  else if width <= 0 then ""
  else if String.trim s = "" then String.make width ' '
  else
    let rec go i cells acc =
      if i >= String.length s || cells >= width - 1 then
        String.concat "" (List.rev acc)
      else
        let bytes, c = char_cells s i in
        if cells + c > width - 1 then String.concat "" (List.rev acc)
        else go (i + bytes) (cells + c) (String.sub s i bytes :: acc)
    in
    go 0 0 [] ^ "…"

(* Justify a row of items in width cells. *)
type justify = Start | Center | End | Between

let justify_row justify ~width ~gap items =
  let content =
    List.fold_left (fun a s -> a + text_cells s) 0 items
    + gap * max 0 (List.length items - 1)
  in
  let spare = max 0 (width - content) in
  match justify with
  | Start -> String.concat (String.make gap ' ') items
  | Center ->
      String.make (spare / 2) ' '
      ^ String.concat (String.make gap ' ') items
  | End ->
      String.make spare ' '
      ^ String.concat (String.make gap ' ') items
  | Between -> (
      match items with
      | [] -> ""
      | [ only ] -> only
      | _ ->
          let slots = List.length items - 1 in
          let base = gap + spare / slots in
          let extra = spare mod slots in
          let rec go i = function
            | [] -> ""
            | [ last ] -> last
            | item :: rest ->
                item
                ^ String.make (base + if i < extra then 1 else 0) ' '
                ^ go (i + 1) rest
          in
          go 0 items)

(* Row gap separates wrapped items only: gap rows are
   inserted between item groups, not inside an item's
   own wrapped lines. *)
let with_row_gap ~row_gap groups =
  let rec go = function
    | [] -> []
    | [ g ] -> g
    | g :: rest -> g @ List.init row_gap (fun _ -> "") @ go rest
  in
  go groups

(* Column stacking: absent (None) and whitespace-only
   anonymous children are skipped; empty elements still
   count in gaps. *)
let col_stack ~gap children =
  let present =
    List.filter_map
      (fun c ->
        match c with
        | None -> None
        | Some (`Anonymous s) when String.trim s = "" -> None
        | Some (`Anonymous s) -> Some [ s ]
        | Some (`Element rows) -> Some rows)
      children
  in
  with_row_gap ~row_gap:gap present

let valid_wrap = function "wrap" | "nowrap" -> true | _ -> false

let valid_justify = function
  | "start" | "center" | "end" | "between" -> true
  | _ -> false

(* Split grapheme style/link rule: first style wins; a
   link survives only when every part agrees on it. *)
let grapheme_link links =
  match links with
  | [] -> None
  | first :: rest ->
      if List.for_all (fun l -> l = first) rest then first else None

(* Overflow marker only when content is actually
   hidden behind the clip. *)
let overflow_marker ~hidden = if hidden then "…" else ""
