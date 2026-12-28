(* Exec-cell depth transcription (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/exec_cell/{mod,compact,
   live_output,model,output_line,render,transcript}.rs
   at 52baeae.
   ococ reuse: lib/mini.ml tool entry rendering is the
   opencode surface; exec labels/truncation here are codex. *)

(* ---- render.rs constants ---- *)
let tool_call_max_lines = 5
let user_shell_tool_call_max_lines = 50
let max_interaction_preview_chars = 80

(* EXEC_DISPLAY_LAYOUT prefixes *)
let command_prefix = "  │ "
let output_prefix = "  │ "

(* ---- live_output.rs ---- *)
let live_command_output_max_bytes = 1024 * 1024
let live_command_output_max_lines = 50

let live_command_output_max_line_bytes =
  live_command_output_max_bytes
  / ((2 * live_command_output_max_lines) + 2)

let live_command_output_line_head_bytes =
  live_command_output_max_line_bytes / 2

let live_command_output_line_tail_bytes =
  live_command_output_max_line_bytes
  - live_command_output_line_head_bytes

(* ---- output_line.rs: progress-row resolution ---- *)
(* CR returns to column zero; CSI K erases from the
   cursor, CSI 2K blanks the whole row without moving
   the cursor.  SGR state persists across writes, wide
   glyphs occupy two cells and overwriting half of one
   blanks the remainder.  This is the production
   command_output_line decision surface. *)

let decode_utf8_at s i =
  let b = Char.code s.[i] in
  if b < 0x80 then (b, 1)
  else if b < 0xE0 && i + 1 < String.length s then
    (((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F), 2)
  else if b < 0xF0 && i + 2 < String.length s then
    ( ((b land 0x0F) lsl 12)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
      lor (Char.code s.[i + 2] land 0x3F),
      3 )
  else if i + 3 < String.length s then
    ( ((b land 0x07) lsl 18)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
      lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
      lor (Char.code s.[i + 3] land 0x3F),
      4 )
  else (0xFFFD, 1)

let codepoint_width cp =
  if cp = 0x200D || (cp >= 0x300 && cp <= 0x36F) then 0
  else if
    (cp >= 0x1100 && cp <= 0x115F)
    || (cp >= 0x2E80 && cp <= 0x9FFF)
    || (cp >= 0xA000 && cp <= 0xA4CF)
    || (cp >= 0xAC00 && cp <= 0xD7A3)
    || (cp >= 0xF900 && cp <= 0xFAFF)
    || (cp >= 0xFE30 && cp <= 0xFE4F)
    || (cp >= 0xFF00 && cp <= 0xFF60)
    || (cp >= 0x1F300 && cp <= 0x1FAFF)
    || (cp >= 0x20000 && cp <= 0x3FFFD)
  then 2
  else 1

let display_width s =
  let rec go i acc =
    if i >= String.length s then acc
    else if s.[i] = '\t' then go (i + 1) (acc + 4)
    else
      let cp, n = decode_utf8_at s i in
      go (i + n) (acc + codepoint_width cp)
  in
  go 0 0

type sgr_style = {
  sgr_fg : string option;
  sgr_bg : string option;
  sgr_attrs : int list;
}

let sgr_default = { sgr_fg = None; sgr_bg = None; sgr_attrs = [] }

let sgr_apply style params =
  let params = if params = [] then [ 0 ] else params in
  let rec go st = function
    | [] -> st
    | 0 :: rest -> go sgr_default rest
    | 39 :: rest -> go { st with sgr_fg = None } rest
    | 49 :: rest -> go { st with sgr_bg = None } rest
    | 22 :: rest ->
        go
          { st with
            sgr_attrs =
              List.filter (fun a -> a <> 1 && a <> 2) st.sgr_attrs }
          rest
    | (38 | 48) as kind :: 5 :: n :: rest ->
        let code = Printf.sprintf "%d;5;%d" kind n in
        go
          (if kind = 38 then { st with sgr_fg = Some code }
           else { st with sgr_bg = Some code })
          rest
    | (38 | 48) as kind :: 2 :: r :: g :: b :: rest ->
        let code = Printf.sprintf "%d;2;%d;%d;%d" kind r g b in
        go
          (if kind = 38 then { st with sgr_fg = Some code }
           else { st with sgr_bg = Some code })
          rest
    | n :: rest
      when (n >= 30 && n <= 37) || (n >= 90 && n <= 97) ->
        go { st with sgr_fg = Some (string_of_int n) } rest
    | n :: rest
      when (n >= 40 && n <= 47) || (n >= 100 && n <= 107) ->
        go { st with sgr_bg = Some (string_of_int n) } rest
    | n :: rest ->
        let off =
          match n with
          | 23 -> Some 3
          | 24 -> Some 4
          | 27 -> Some 7
          | 28 -> Some 8
          | 29 -> Some 9
          | _ -> None
        in
        (match off with
         | Some a ->
             go
               { st with
                 sgr_attrs = List.filter (fun x -> x <> a) st.sgr_attrs }
               rest
         | None ->
             if List.mem n st.sgr_attrs then go st rest
             else go { st with sgr_attrs = st.sgr_attrs @ [ n ] } rest)
  in
  go style params

let sgr_codes st =
  List.map string_of_int st.sgr_attrs
  @ (match st.sgr_fg with Some c -> [ c ] | None -> [])
  @ match st.sgr_bg with Some c -> [ c ] | None -> []

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let strip_osc_sequences s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '\x1b' && i + 1 < n && s.[i + 1] = ']' then
      let rec osc j =
        if j >= n then n
        else if s.[j] = '\x07' then j + 1
        else if s.[j] = '\x1b' && j + 1 < n && s.[j + 1] = '\\'
        then j + 2
        else if s.[j] = '\x1b' then j
        else osc (j + 1)
      in
      go (osc (i + 2))
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

type row_cell = { cell_text : string; cell_style : sgr_style }

let blank_cell = { cell_text = " "; cell_style = sgr_default }

let command_output_line raw0 =
  let raw =
    let n = ref (String.length raw0) in
    while !n > 0 && raw0.[!n - 1] = '\r' do
      decr n
    done;
    String.sub raw0 0 !n
  in
  let raw =
    if
      contains_sub raw "\x1b]"
      && (contains_sub raw "\r" || contains_sub raw "\x1b\\")
    then strip_osc_sequences raw
    else raw
  in
  if not (contains_sub raw "\r" || contains_sub raw "\x1b[2K")
  then raw
  else
    let cells = ref (Array.make 64 blank_cell) in
    let len = ref 0 in
    let ensure i =
      if i >= Array.length !cells then (
        let bigger =
          Array.make (max (2 * Array.length !cells) (i + 1)) blank_cell
        in
        Array.blit !cells 0 bigger 0 !len;
        cells := bigger);
      if i >= !len then len := i + 1
    in
    let cursor = ref 0 in
    let style = ref sgr_default in
    let put text width =
      if width = 0 then (
        (* combining mark attaches to the previous cell *)
        if !cursor > 0 then (
          ensure (!cursor - 1);
          let prev = (!cells).(!cursor - 1) in
          if prev.cell_text <> "" then
            (!cells).(!cursor - 1) <-
              { prev with cell_text = prev.cell_text ^ text }))
      else (
        ensure (!cursor + width - 1);
        (* overwriting half of a wide glyph blanks its rest *)
        if
          !cursor > 0
          && !cursor < !len
          && (!cells).(!cursor).cell_text = ""
        then (!cells).(!cursor - 1) <- blank_cell;
        (!cells).(!cursor) <-
          { cell_text = text; cell_style = !style };
        for k = 1 to width - 1 do
          (!cells).(!cursor + k) <-
            { cell_text = ""; cell_style = !style }
        done;
        if
          !cursor + width < !len
          && (!cells).(!cursor + width).cell_text = ""
        then (!cells).(!cursor + width) <- blank_cell;
        cursor := !cursor + width)
    in
    let n = String.length raw in
    let rec go i =
      if i >= n then ()
      else if raw.[i] = '\r' then (
        cursor := 0;
        go (i + 1))
      else if raw.[i] = '\x1b' && i + 1 < n && raw.[i + 1] = '['
      then
        let rec fin j =
          if j >= n then n
          else if raw.[j] >= '@' && raw.[j] <= '~' then j
          else fin (j + 1)
        in
        let j = fin (i + 2) in
        if j >= n then ()
        else (
          let params_str = String.sub raw (i + 2) (j - i - 2) in
          (match raw.[j] with
           | 'm' ->
               let params =
                 if params_str = "" then []
                 else
                   List.map
                     (fun p ->
                       if p = "" then 0
                       else try int_of_string p with _ -> 0)
                     (String.split_on_char ';' params_str)
               in
               style := sgr_apply !style params
           | 'K' ->
               if params_str = "2" then
                 for k = 0 to !len - 1 do
                   (!cells).(k) <- blank_cell
                 done
               else len := min !len !cursor
           | _ -> ());
          go (j + 1))
      else if raw.[i] = '\x1b' && i + 1 < n && raw.[i + 1] = ']'
      then
        let rec osc j =
          if j >= n then n
          else if raw.[j] = '\x07' then j + 1
          else if raw.[j] = '\x1b' && j + 1 < n && raw.[j + 1] = '\\'
          then j + 2
          else osc (j + 1)
        in
        go (osc (i + 2))
      else if raw.[i] = '\x1b' then go (i + 1)
      else if raw.[i] = '\t' then (
        put "\t" 4;
        go (i + 1))
      else
        let cp, adv = decode_utf8_at raw i in
        put (String.sub raw i adv) (codepoint_width cp);
        go (i + adv)
    in
    go 0;
    (* trim trailing blank cells *)
    while
      !len > 0 && (!cells).(!len - 1).cell_text = " "
      && (!cells).(!len - 1).cell_style = sgr_default
    do
      decr len
    done;
    let buf = Buffer.create 64 in
    let current = ref sgr_default in
    for k = 0 to !len - 1 do
      let c = (!cells).(k) in
      if c.cell_text <> "" then (
        if c.cell_style <> !current then (
          Buffer.add_string buf "\x1b[0m";
          (match sgr_codes c.cell_style with
           | [] -> ()
           | codes ->
               Buffer.add_string buf
                 ("\x1b[" ^ String.concat ";" codes ^ "m"));
          current := c.cell_style);
        Buffer.add_string buf c.cell_text)
    done;
    if !current <> sgr_default then Buffer.add_string buf "\x1b[0m";
    (* restore the final cursor style: bounded previews
       reuse this row for later CR overwrites *)
    (match sgr_codes !style with
     | [] -> ()
     | codes ->
         Buffer.add_string buf
           ("\x1b[" ^ String.concat ";" codes ^ "m"));
    Buffer.contents buf

(* ---- live_output.rs ---- *)
(* One retained line: head+tail with omitted middle
   bytes; variable_width marks non-ASCII / escape / tab
   / CR content whose columns are not byte offsets. *)
type live_line = {
  head : string;
  tail : string;
  omitted_bytes : int;
  variable_width : bool;
}

let live_line_empty =
  { head = ""; tail = ""; omitted_bytes = 0; variable_width = false }

let is_char_boundary s i =
  i <= 0 || i >= String.length s
  || Char.code s.[i] land 0xC0 <> 0x80

let live_line_render l =
  if l.omitted_bytes = 0 then l.head ^ l.tail
  else
    let terminator =
      match String.rindex_opt l.head '\x1b' with
      | None -> ""
      | Some start ->
          let escape =
            String.sub l.head (start + 1)
              (String.length l.head - start - 1)
          in
          if
            String.length escape > 0 && escape.[0] = ']'
            && not (contains_sub escape "\x07")
          then "\x07"
          else if
            String.length escape > 0 && escape.[0] = '['
            && not
                 (String.exists
                    (fun c ->
                      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
                    (String.sub escape 1 (String.length escape - 1)))
          then "m"
          else ""
    in
    Printf.sprintf "%s%s\x1b[0m... %d bytes omitted ...%s" l.head
      terminator l.omitted_bytes l.tail

let live_line_push l chunk =
  let variable_width =
    l.variable_width
    || String.exists (fun c -> Char.code c >= 0x80) chunk
    || contains_sub chunk "\x1b" || contains_sub chunk "\t"
    || contains_sub chunk "\r"
  in
  let head_remaining =
    if l.tail = "" && l.omitted_bytes = 0 then
      max 0 (live_command_output_line_head_bytes - String.length l.head)
    else 0
  in
  let head_end = ref (min head_remaining (String.length chunk)) in
  while not (is_char_boundary chunk !head_end) do
    decr head_end
  done;
  let head = l.head ^ String.sub chunk 0 !head_end in
  let rest =
    String.sub chunk !head_end (String.length chunk - !head_end)
  in
  if rest = "" then { l with head; variable_width }
  else if String.length rest >= live_command_output_line_tail_bytes
  then
    let tail_start =
      ref (String.length rest - live_command_output_line_tail_bytes)
    in
    while not (is_char_boundary rest !tail_start) do
      incr tail_start
    done;
    { head;
      tail =
        String.sub rest !tail_start
          (String.length rest - !tail_start);
      omitted_bytes =
        l.omitted_bytes + String.length l.tail + !tail_start;
      variable_width }
  else
    let tail = l.tail ^ rest in
    let tail_start =
      ref
        (max 0
           (String.length tail - live_command_output_line_tail_bytes))
    in
    while not (is_char_boundary tail !tail_start) do
      incr tail_start
    done;
    { head;
      tail =
        String.sub tail !tail_start
          (String.length tail - !tail_start);
      omitted_bytes = l.omitted_bytes + !tail_start;
      variable_width }

let live_line_of_string s = live_line_push live_line_empty s

let live_line_overwrite l write =
  if write.head = "" then l
  else if (not l.variable_width) && not write.variable_width then
    let end_ =
      String.length write.head + write.omitted_bytes
      + String.length write.tail
    in
    let tail_start = String.length l.head + l.omitted_bytes in
    if end_ >= tail_start + String.length l.tail then write
    else
      let head =
        write.head
        ^ String.sub l.head (String.length write.head)
            (String.length l.head - String.length write.head)
      in
      let overlap = max 0 (end_ - tail_start) in
      let tail =
        String.sub write.tail (String.length write.tail - overlap)
          overlap
        ^ String.sub l.tail overlap (String.length l.tail - overlap)
      in
      { l with head; tail }
  else
    let raw = live_line_render l in
    let raw =
      (if raw = "" then "" else raw ^ "\r") ^ live_line_render write
    in
    let resolved = command_output_line raw in
    if resolved = live_line_render write then write
    else live_line_push live_line_empty resolved

(* PendingLine: write after the last CR kept together
   across deltas, including partial escapes. *)
type pending_line = { previous : live_line; write : live_line }

let pending_empty =
  { previous = live_line_empty; write = live_line_empty }

let pending_overwrite p text =
  { p with write = live_line_push p.write text }

let pending_render p =
  live_line_render (live_line_overwrite p.previous p.write)

let trim_end_crs s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '\r' do
    decr n
  done;
  String.sub s 0 !n

let rec pending_push_str p text =
  if text = "" then p
  else
    let room =
      if p.previous.omitted_bytes > 0 && not p.previous.variable_width
      then 0
      else
        max 0
          (live_command_output_max_line_bytes
          - (String.length p.write.head + String.length p.write.tail))
    in
    let end_ = ref (min room (String.length text)) in
    while not (is_char_boundary text !end_) do
      decr end_
    done;
    let head_part = String.sub text 0 !end_ in
    let cr =
      match String.rindex_opt head_part '\r' with
      | Some _ as some -> some
      | None -> String.index_opt text '\r'
    in
    match cr with
    | None -> { p with write = live_line_push p.write text }
    | Some cr ->
        let write =
          live_line_push p.write
            (trim_end_crs (String.sub text 0 cr))
        in
        let previous = live_line_overwrite p.previous write in
        pending_push_str
          { previous; write = live_line_empty }
          (String.sub text (cr + 1) (String.length text - cr - 1))

(* Completed rows from a chunk; the unfinished row stays. *)
let pending_push_lines p chunk =
  let parts = String.split_on_char '\n' chunk in
  match List.rev parts with
  | [] -> (p, [])
  | partial :: rev_complete ->
      let complete = List.rev rev_complete in
      let rows, _ =
        List.fold_left
          (fun (rows, first) part ->
            let row =
              if first then p else pending_empty
            in
            ( pending_render (pending_push_str row part) :: rows,
              false ))
          ([], true) complete
      in
      ( pending_push_str
          (if complete = [] then p else pending_empty)
          partial,
        List.rev rows )

type live_output = {
  full_output : string;
  truncated : bool;
  head : string list;
  tail : string list;
  current : pending_line;
  completed_lines : int;
  has_partial_line : bool;
}

let live_output_new =
  { full_output = "";
    truncated = false;
    head = [];
    tail = [];
    current = pending_empty;
    completed_lines = 0;
    has_partial_line = false }

let live_push_truncated o chunk =
  let has_partial_line =
    if chunk = "" then o.has_partial_line
    else chunk.[String.length chunk - 1] <> '\n'
  in
  let current, rows = pending_push_lines o.current chunk in
  let head, tail, completed =
    List.fold_left
      (fun (head, tail, completed) row ->
        if List.length head < live_command_output_max_lines then
          (head @ [ row ], tail, completed + 1)
        else
          let tail =
            if List.length tail = live_command_output_max_lines then
              match tail with _ :: rest -> rest | [] -> []
            else tail
          in
          (head, tail @ [ row ], completed + 1))
      (o.head, o.tail, o.completed_lines)
      rows
  in
  { o with head; tail; current; completed_lines = completed;
    has_partial_line }

(* push_str (live_output.rs): all output retained until
   the byte budget is exceeded; once truncated, the
   first and last 50 completed lines plus any
   in-progress line are retained and full_output is
   dropped, replaying the retained prefix through the
   bounded path so chunk boundaries agree. *)
let live_output_push o chunk =
  if o.truncated then live_push_truncated o chunk
  else if
    String.length o.full_output + String.length chunk
    <= live_command_output_max_bytes
  then
    { o with
      full_output = o.full_output ^ chunk;
      completed_lines =
        o.completed_lines
        + String.fold_left
            (fun acc c -> if c = '\n' then acc + 1 else acc)
            0 chunk;
      has_partial_line =
        (if chunk = "" then o.has_partial_line
         else chunk.[String.length chunk - 1] <> '\n') }
  else
    let base =
      { live_output_new with truncated = true }
    in
    live_push_truncated (live_push_truncated base o.full_output) chunk

let live_output_total_lines o =
  o.completed_lines + if o.has_partial_line then 1 else 0

let live_output_retained_lines o =
  if o.truncated then
    List.length o.head + List.length o.tail
    + if o.has_partial_line then 1 else 0
  else live_output_total_lines o

let live_output_omitted o =
  max 0 (live_output_total_lines o - live_output_retained_lines o)

let ellipsis_text omitted =
  let noun = if omitted = 1 then "line" else "lines" in
  Printf.sprintf "… +%d %s" omitted noun

let transcript_hint = "⌃t to view transcript"

let output_ellipsis_text omitted =
  Printf.sprintf "%s (%s)" (ellipsis_text omitted) transcript_hint

(* str::lines: split on LF, no trailing empty row. *)
let str_lines s =
  if s = "" then []
  else
    let parts = String.split_on_char '\n' s in
    match List.rev parts with
    | "" :: rest -> List.rev rest
    | _ -> parts

(* lines(): preview rows, long lines abbreviated even
   below the byte budget; no omission marker. *)
let live_output_lines o =
  if o.truncated then
    o.head @ o.tail
    @ if o.has_partial_line then [ pending_render o.current ] else []
  else
    List.map
      (fun line ->
        let line = command_output_line line in
        if String.length line <= live_command_output_max_line_bytes
        then line
        else live_line_render (live_line_of_string line))
      (str_lines o.full_output)

(* transcript_lines(): full lines until truncated, then
   the omission marker between head and tail. *)
let live_output_transcript_lines o =
  if o.truncated then
    o.head
    @ (let omitted = live_output_omitted o in
       if omitted > 0 then [ ellipsis_text omitted ] else [])
    @ o.tail
    @ if o.has_partial_line then [ pending_render o.current ] else []
  else List.map command_output_line (str_lines o.full_output)

(* ---- output_line.rs: ANSI stripping ---- *)
(* plain_output_text removes OSC and CSI sequences. *)
let strip_ansi s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '\x1b' && i + 1 < n && s.[i + 1] = ']' then
      (* OSC: until BEL or ST (ESC \) *)
      let rec osc j =
        if j >= n then n
        else if s.[j] = '\x07' then j + 1
        else if s.[j] = '\x1b' && j + 1 < n && s.[j + 1] = '\\' then
          j + 2
        else osc (j + 1)
      in
      go (osc (i + 2))
    else if s.[i] = '\x1b' && i + 1 < n && s.[i + 1] = '[' then
      (* CSI: params/intermediates then final @-~ *)
      let rec csi j =
        if j >= n then n
        else if s.[j] >= '@' && s.[j] <= '~' then j + 1
        else csi (j + 1)
      in
      go (csi (i + 2))
    else if s.[i] = '\x1b' then go (i + 1)
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* plain_output_text: ANSI removed, trailing whitespace
   trimmed (output_line.rs). *)
let plain_output_text line =
  let text = strip_ansi line in
  let n = ref (String.length text) in
  while
    !n > 0
    && (text.[!n - 1] = ' ' || text.[!n - 1] = '\t'
       || text.[!n - 1] = '\r' || text.[!n - 1] = '\n')
  do
    decr n
  done;
  String.sub text 0 !n

(* ---- model.rs ---- *)
type command_output = {
  exit_code : int;
  aggregated_output : string;
  live : live_output option;
}

let command_output_new exit_code aggregated_output =
  { exit_code; aggregated_output; live = None }

let output_line_counts o =
  match o.live with
  | Some live ->
      (live_output_total_lines live, live_output_retained_lines live)
  | None ->
      let total = List.length (str_lines o.aggregated_output) in
      (total, total)

type parsed_command_kind =
  | Parsed_read
  | Parsed_search
  | Parsed_list_files
  | Parsed_unknown

type parsed_command = {
  kind : parsed_command_kind;
  cmd : string;
  path : string option;
  query : string option;
}

type exec_source = Source_agent | Source_user_shell | Source_unified_exec

type exec_call = {
  call_id : string;
  command : string list;
  parsed : parsed_command list;
  output : command_output option;
  source : exec_source;
  duration_ms : int option;
  interaction_input : string option;
}

let call_is_exploring c =
  c.parsed <> []
  && List.for_all (fun p -> p.kind <> Parsed_unknown) c.parsed

let call_is_user_shell c = c.source = Source_user_shell
let call_is_unified_interaction c = c.interaction_input <> None
let call_completed c = c.output <> None

type exec_cell = {
  group : exec_call Codex_history_cell_variants.activity_group;
  animations_enabled : bool;
}

let exec_cell_new call animations_enabled =
  {
    group = Codex_history_cell_variants.group_new [ call ];
    animations_enabled;
  }

let exec_add_call cell call =
  if List.exists (fun c -> c.call_id = call.call_id) cell.group.calls
  then (cell, false)
  else
    ( {
        cell with
        group =
          {
            cell.group with
            calls = cell.group.calls @ [ call ];
          };
      },
      true )

let exec_complete_call cell call_id output =
  if List.exists (fun c -> c.call_id = call_id) cell.group.calls then
    ( {
        cell with
        group =
          {
            cell.group with
            calls =
              List.map
                (fun c ->
                  if c.call_id = call_id then
                    { c with output = Some output }
                  else c)
                cell.group.calls;
          };
      },
      true )
  else (cell, false)

let exec_append_output cell call_id chunk =
  if List.exists (fun c -> c.call_id = call_id) cell.group.calls then
    ( {
        cell with
        group =
          {
            cell.group with
            calls =
              List.map
                (fun c ->
                  if c.call_id <> call_id then c
                  else
                    let out =
                      Option.value c.output
                        ~default:(command_output_new 0 "")
                    in
                    {
                      c with
                      output =
                        Some
                          {
                            out with
                            live =
                              Some
                                (live_output_push
                                   (Option.value out.live
                                      ~default:live_output_new)
                                   chunk);
                          };
                    })
                cell.group.calls;
          };
      },
      true )
  else (cell, false)

let exec_is_active cell =
  List.exists (fun c -> not (call_completed c)) cell.group.calls

let exec_is_exploring cell =
  cell.group.calls <> []
  && List.for_all call_is_exploring cell.group.calls

let exec_should_flush cell = not (exec_is_active cell)

let exec_mark_failed cell =
  {
    cell with
    group =
      {
        cell.group with
        calls =
          List.map
            (fun c ->
              if call_completed c then c
              else { c with output = Some (command_output_new 1 "") })
            cell.group.calls;
      };
  }

let exec_prepend cell older =
  {
    cell with
    group = Codex_history_cell_variants.group_prepend cell.group older.group;
  }

(* append_completed merges only when newer is fully done. *)
let exec_append_completed cell newer =
  if exec_is_active newer then Error newer
  else
    Ok
      {
        cell with
        group =
          {
            cell.group with
            calls = cell.group.calls @ newer.group.calls;
          };
      }

(* ---- render.rs labels ---- *)
(* Exploring verbs: running vs completed tense. *)
let exploring_verb ~running = function
  | Parsed_read -> if running then "Reading" else "Read"
  | Parsed_search ->
      if running then "Searching for" else "Searched for"
  | Parsed_list_files ->
      if running then "Listing files in" else "Listed files in"
  | Parsed_unknown -> if running then "Running" else "Ran"

let exploring_title call =
  let running = not (call_completed call) in
  match call.parsed with
  | [ p ] ->
      let target =
        match (p.kind, p.query, p.path) with
        | Parsed_search, Some q, _ -> q
        | _, _, Some path -> path
        | _ -> p.cmd
      in
      exploring_verb ~running p.kind ^ " " ^ target
  | _ ->
      (if running then "Running" else "Ran")
      ^ " " ^ String.concat " " call.command

let exec_title call =
  if call_is_exploring call then exploring_title call
  else
    let verb =
      if call_completed call then "Ran" else "Running"
    in
    verb ^ " " ^ String.concat " " call.command

let nonzero_exit_label cell =
  let nonzero =
    List.length
      (List.filter
         (fun c ->
           match c.output with
           | Some o -> o.exit_code <> 0
           | None -> false)
         cell.group.calls)
  in
  if nonzero = 0 then ""
  else
    Printf.sprintf " · %d nonzero exit%s" nonzero
      (if nonzero = 1 then "" else "s")

let exec_header cell =
  match cell.group.calls with
  | [] -> "• Ran"
  | [ call ] -> "• " ^ exec_title call ^ nonzero_exit_label cell
  | calls ->
      let running = exec_is_active cell in
      Printf.sprintf "• %s %d commands%s"
        (if running then "Running" else "Ran")
        (List.length calls) (nonzero_exit_label cell)

type output_lines_params = {
  line_limit : int;
  only_err : bool;
  include_angle_pipe : bool;
  include_prefix : bool;
}

let default_output_params =
  {
    line_limit = tool_call_max_lines;
    only_err = false;
    include_angle_pipe = false;
    include_prefix = true;
  }

type output_lines_result = {
  out_lines : string list;
  omitted : int option;
}

(* output_lines (render.rs): line_limit lines are kept
   at EACH end; omitted = total - head - tail against
   the retained count, and the ellipsis row carries the
   transcript hint.  only_err suppresses output for
   exit 0.  Prefix is four spaces, angle pipe on the
   first row only when requested; the ellipsis row is
   never prefixed here. *)
let output_lines output params =
  match output with
  | None -> { out_lines = []; omitted = None }
  | Some o when params.only_err && o.exit_code = 0 ->
      { out_lines = []; omitted = None }
  | Some o ->
      let total, retained = output_line_counts o in
      let raw =
        match o.live with
        | Some live -> live_output_lines live
        | None ->
            List.map command_output_line
              (str_lines o.aggregated_output)
      in
      let head_end =
        min (min total params.line_limit) retained
      in
      let tail_len =
        min
          (min (max 0 (total - head_end)) params.line_limit)
          (max 0 (retained - head_end))
      in
      let omitted_count = max 0 (total - head_end - tail_len) in
      let omitted =
        if omitted_count > 0 then Some omitted_count else None
      in
      let head_lines =
        List.filteri (fun i _ -> i < head_end) raw
        |> List.mapi (fun i l ->
               if not params.include_prefix then l
               else if i = 0 && params.include_angle_pipe then
                 "  └ " ^ l
               else "    " ^ l)
      in
      let tail_lines =
        List.filteri
          (fun i _ -> i >= List.length raw - tail_len)
          raw
        |> List.map (fun l ->
               if params.include_prefix then "    " ^ l else l)
      in
      { out_lines =
          head_lines
          @ (match omitted with
             | Some n -> [ output_ellipsis_text n ]
             | None -> [])
          @ tail_lines;
        omitted }

let output_ellipsis_line omitted = output_ellipsis_text omitted

(* summarize_interaction_input: newlines escaped as \n,
   backticks escaped, capped at 80 chars + "...". *)
let summarize_interaction_input input =
  let escaped =
    String.concat "\\n" (String.split_on_char '\n' input)
  in
  let escaped =
    String.concat "\\`" (String.split_on_char '`' escaped)
  in
  (* cap by characters, not bytes *)
  let rec take i count =
    if i >= String.length escaped || count = 0 then i
    else
      let _, adv = decode_utf8_at escaped i in
      take (i + adv) (count - 1)
  in
  let total_chars =
    let rec count i acc =
      if i >= String.length escaped then acc
      else
        let _, adv = decode_utf8_at escaped i in
        count (i + adv) (acc + 1)
    in
    count 0 0
  in
  if total_chars <= max_interaction_preview_chars then escaped
  else
    String.sub escaped 0
      (take 0 max_interaction_preview_chars)
    ^ "..."

let format_unified_exec_interaction command input =
  let display = String.concat " " command in
  match input with
  | Some text when text <> "" ->
      Printf.sprintf "Interacted with `%s`, sent `%s`" display
        (summarize_interaction_input text)
  | _ -> Printf.sprintf "Waited for `%s`" display

(* limit_lines_from_start: keep rows, then a bare
   ellipsis WITHOUT the transcript hint (command
   continuation truncation, not output truncation). *)
let limit_lines_from_start lines keep =
  let n = List.length lines in
  if n <= keep then lines
  else if keep <= 0 then [ ellipsis_text n ]
  else
    List.filteri (fun i _ -> i < keep) lines
    @ [ ellipsis_text (n - keep) ]

(* truncate_lines_middle (render.rs): max_rows is
   viewport rows at [width] (whitespace-only lines cost
   ceil(width/width) rows, never Paragraph-collapsed);
   the ellipsis reports omitted LOGICAL lines plus any
   omitted_hint carried from upstream truncation (the
   hint row itself is not double-counted), and its own
   row cost is reserved inside the budget. *)
let line_row_cost width line =
  let width = max 1 width in
  let plain = strip_ansi line in
  let whitespace_only =
    String.for_all
      (fun c -> c = ' ' || c = '\t' || c = '\r')
      plain
  in
  if whitespace_only then
    max 1 ((display_width plain + width - 1) / width)
  else
    max 1 ((display_width plain + width - 1) / width)

let truncate_lines_middle_rows lines ~max_rows ~width
    ~omitted_hint ~ellipsis_prefix =
  let width = max 1 width in
  if max_rows <= 0 then []
  else
    let costs = List.map (line_row_cost width) lines in
    let total_rows = List.fold_left ( + ) 0 costs in
    if total_rows <= max_rows then lines
    else
      let hint = Option.value omitted_hint ~default:0 in
      let estimated =
        hint
        + max 0
            (List.length lines
            - if omitted_hint = None then 0 else 1)
      in
      let ellipsis_line omitted =
        ellipsis_prefix ^ output_ellipsis_text omitted
      in
      let ellipsis_rows =
        line_row_cost width (ellipsis_line estimated)
      in
      if ellipsis_rows >= max_rows then
        [ ellipsis_line estimated ]
      else
        let available = max_rows - ellipsis_rows in
        let head_budget = available / 2 in
        let tail_budget = available - head_budget in
        let rec take_head rows acc = function
          | [] -> (List.rev acc, [])
          | (line, cost) :: rest ->
              if rows + cost > head_budget then
                (List.rev acc, (line, cost) :: rest)
              else take_head (rows + cost) (line :: acc) rest
        in
        let paired = List.combine lines costs in
        let head_lines, rest = take_head 0 [] paired in
        let rec take_tail rows acc = function
          | [] -> List.rev acc
          | (line, cost) :: rest ->
              if rows + cost > tail_budget then List.rev acc
              else take_tail (rows + cost) (line :: acc) rest
        in
        let tail_lines = take_tail 0 [] (List.rev rest) in
        let additional =
          max 0
            (List.length lines
            - (List.length head_lines + List.length tail_lines)
            - if omitted_hint = None then 0 else 1)
        in
        head_lines @ [ ellipsis_line (hint + additional) ]
        @ tail_lines

let truncate_lines_middle lines max_rows =
  truncate_lines_middle_rows lines ~max_rows ~width:80
    ~omitted_hint:None ~ellipsis_prefix:""

(* ---- compact.rs ---- *)
let compact_command_lines cell _width =
  let header =
    match cell.group.calls with
    | [ call ] when call_completed call ->
        let code = (Option.get call.output).exit_code in
        if code = 0 then "• " ^ exec_title call
        else
          Printf.sprintf "• %s (exit %d)" (exec_title call) code
    | _ -> exec_header cell
  in
  let body =
    List.concat_map
      (fun call ->
        (output_lines call.output default_output_params).out_lines)
      cell.group.calls
  in
  header
  :: (match body with
      | [] -> [ "  └ (no output)" ]
      | lines -> lines)

let command_disclosure cell _width =
  let total =
    List.fold_left
      (fun acc call ->
        acc
        + match call.output with
          | Some o -> fst (output_line_counts o)
          | None -> 0)
      0 cell.group.calls
  in
  if total > tool_call_max_lines then
    Some
      (Codex_history_cell_variants.Output_lines (total - tool_call_max_lines))
  else None

(* ---- transcript.rs ---- *)
let transcript_lines cell =
  List.concat_map
    (fun call ->
      ("$ " ^ String.concat " " call.command)
      :: (match call.output with
          | Some o ->
              String.split_on_char '\n' o.aggregated_output
              @ (match call.duration_ms with
                 | Some ms ->
                     [
                       Printf.sprintf "  • %s"
                         (Codex_text.format_elapsed (ms / 1000));
                     ]
                 | None -> [])
          | None -> []))
    cell.group.calls
