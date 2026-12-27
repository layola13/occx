(* Markdown rendering to styled lines.
   Upstream: codex-rs/tui/src/markdown_render.rs +
   markdown_render/ (24 files: tables TABLE_COLUMN_GAP=2,
   TABLE_CELL_PADDING=1, header sep '━', body sep '─'),
   markdown.rs, markdown_stream.rs, streaming/ (code fence
   holdback). Block/inline shapes transcribed; pulldown-cmark
   event stream reduced to a line parser.
   ococ reuse: lib/tui_message.ml is the proven markdown/diff
   kernel for opencode rendering (12,966 lines, engine
   layer) — wiring should delegate inline styling there;
   new here because codex table/heading/list presentation
   constants and span shapes differ and need goldens.
   Depth pass: code-block highlighting scanner
   (keyword/string/comment/number). Remaining: mermaid/
   math rendering, link hit-testing, HTML blocks —
   markdown_render/*.rs, inline_visualization.rs. *)

open Codex_style

let table_column_gap = 2
let table_cell_padding = 1
let table_header_separator_char = "\xe2\x94\x81" (* ━ *)
let table_body_separator_char = "\xe2\x94\x80" (* ─ *)

type table_alignment =
  | Align_none
  | Align_left
  | Align_center
  | Align_right

type block =
  | Heading of int * string
  | Paragraph of string
  | Code_block of string option * string list (* lang, lines *)
  | Bullet_list of (int * string) list (* depth, text *)
  | Ordered_list of (int * string) list (* number, text *)
  | List_items of (int * string * string) list
      (* level, marker, text: mixed nested lists, level
         from the indent stack (markdown_render list
         nesting); marker is bullet or "N." *)
  | Blockquote of string list
  | Horizontal_rule
  | Table of
      string list * table_alignment list * string list list
      (* header, alignments, rows *)

  | Blank

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let trim = String.trim

let heading_level line =
  let rec count i =
    if i < String.length line && line.[i] = '#' then count (i + 1) else i
  in
  let n = count 0 in
  if n >= 1 && n <= 6 && String.length line > n && line.[n] = ' ' then
    Some (n, trim (String.sub line (n + 1) (String.length line - n - 1)))
  else None

let is_hr line =
  let t = trim line in
  let t = String.concat "" (String.split_on_char ' ' t) in
  String.length t >= 3
  && (String.for_all (fun c -> c = '-') t
      || String.for_all (fun c -> c = '*') t
      || String.for_all (fun c -> c = '_') t)

let fence_info line =
  let t = trim line in
  if starts_with t "```" then
    let info = trim (String.sub t 3 (String.length t - 3)) in
    Some (if info = "" then None else Some info)
  else if starts_with t "~~~" then
    let info = trim (String.sub t 3 (String.length t - 3)) in
    Some (if info = "" then None else Some info)
  else None

let bullet_item line =
  let rec indent i =
    if i < String.length line && line.[i] = ' ' then indent (i + 1) else i
  in
  let i = indent 0 in
  if
    i + 1 < String.length line
    && (line.[i] = '-' || line.[i] = '*' || line.[i] = '+')
    && line.[i + 1] = ' '
  then
    Some
      ( i / 2,
        trim (String.sub line (i + 2) (String.length line - i - 2)) )
  else None

let ordered_item line =
  let t = trim line in
  let rec digits i =
    if i < String.length t && t.[i] >= '0' && t.[i] <= '9' then digits (i + 1)
    else i
  in
  let i = digits 0 in
  if
    i > 0 && i + 1 < String.length t
    && (t.[i] = '.' || t.[i] = ')') && t.[i + 1] = ' '
  then
    Some
      ( int_of_string (String.sub t 0 i),
        trim (String.sub t (i + 2) (String.length t - i - 2)) )
  else None

(* table_detect.rs parse_table_segments: split on unescaped
   pipes only (\| stays in the segment), outer pipes
   stripped, segments trimmed. *)
let split_table_row line =
  let t = trim line in
  let t =
    if starts_with t "|" then String.sub t 1 (String.length t - 1) else t
  in
  let t =
    if String.length t > 0 && t.[String.length t - 1] = '|' then
      String.sub t 0 (String.length t - 1)
    else t
  in
  let n = String.length t in
  let rec go start i acc =
    if i >= n then List.rev (String.sub t start (n - start) :: acc)
    else if t.[i] = '\\' then go start (i + 2) acc
    else if t.[i] = '|' then
      go (i + 1) (i + 1) (String.sub t start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 [] |> List.map trim

(* table_detect.rs is_table_delimiter_segment: optional
   alignment colons around at least three dashes. *)
let is_table_delimiter_segment segment =
  let c = trim segment in
  let c =
    if starts_with c ":" then String.sub c 1 (String.length c - 1)
    else c
  in
  let c =
    if String.length c > 0 && c.[String.length c - 1] = ':' then
      String.sub c 0 (String.length c - 1)
    else c
  in
  String.length c >= 3 && String.for_all (fun ch -> ch = '-') c

let is_table_separator line =
  let t = trim line in
  t <> "" && String.contains t '|'
  && List.for_all is_table_delimiter_segment (split_table_row line)

(* Inline visualization directive rewrite
   (inline_visualization.rs): a standalone
   ::codex-inline-vis{file="name.html"} line (or the
   private-use content reference) outside a code fence
   becomes an "Open <name> visualization in the browser"
   link pair when the fragment exists in this thread's
   visualizations dir, else the italic unavailable line.
   Malformed directives ending in } / the reference
   suffix also become unavailable; other lines pass
   through. Context is set by the session entry. *)
let vis_directive_prefix = "::codex-inline-vis{"
let vis_ref_prefix = "\xee\x88\x80visualize\xee\x88\x82"
let vis_ref_suffix = "\xee\x88\x81"
let vis_unavailable = "_Visualization unavailable on this device._"
let visualization_context : (string * string) option ref = ref None
let set_visualization_context ~codex_home ~session_id =
  visualization_context := Some (codex_home, session_id)

let vis_parse_file trimmed =
  if starts_with trimmed vis_directive_prefix then
    let rest =
      String.sub trimmed
        (String.length vis_directive_prefix)
        (String.length trimmed - String.length vis_directive_prefix)
    in
    if String.length rest > 0 && rest.[String.length rest - 1] = '}'
    then
      let attrs = trim (String.sub rest 0 (String.length rest - 1)) in
      if
        starts_with attrs "file=\""
        && String.length attrs >= 7
        && attrs.[String.length attrs - 1] = '"'
      then
        let value = String.sub attrs 6 (String.length attrs - 7) in
        if value <> "" && not (String.contains value '"') then
          Some value
        else None
      else None
    else None
  else if starts_with trimmed vis_ref_prefix then
    (* payload is JSON with an absolute "path" *)
    let payload =
      String.sub trimmed (String.length vis_ref_prefix)
        (String.length trimmed - String.length vis_ref_prefix)
    in
    let payload =
      if
        String.length payload >= String.length vis_ref_suffix
        && String.sub payload
             (String.length payload - String.length vis_ref_suffix)
             (String.length vis_ref_suffix)
           = vis_ref_suffix
      then
        String.sub payload 0
          (String.length payload - String.length vis_ref_suffix)
      else payload
    in
    let key = "\"path\"" in
    let rec find i =
      if i + String.length key > String.length payload then None
      else if String.sub payload i (String.length key) = key then
        Some (i + String.length key)
      else find (i + 1)
    in
    match find 0 with
    | None -> None
    | Some i ->
        let rec skip j =
          if
            j < String.length payload
            && (payload.[j] = ' ' || payload.[j] = ':' || payload.[j] = '\t')
          then skip (j + 1)
          else j
        in
        let j = skip i in
        if j < String.length payload && payload.[j] = '"' then
          match String.index_from_opt payload (j + 1) '"' with
          | Some k ->
              let path = String.sub payload (j + 1) (k - j - 1) in
              if starts_with path "/" then Some path else None
          | None -> None
        else None
  else None

(* Thread visualizations dir from a UUIDv7 session id:
   CODEX_HOME/visualizations/YYYY/MM/DD/<id> (UTC date
   from the 48-bit millisecond timestamp). *)
let vis_thread_dir codex_home session_id =
  let hex = String.concat "" (String.split_on_char '-' session_id) in
  if String.length hex < 12 then None
  else
    match Int64.of_string_opt ("0x" ^ String.sub hex 0 12) with
    | None -> None
    | Some ms ->
        let secs = Int64.to_float ms /. 1000.0 in
        let tm = Unix.gmtime secs in
        Some
          (Printf.sprintf "%s/visualizations/%04d/%02d/%02d/%s"
             codex_home (tm.Unix.tm_year + 1900) (tm.Unix.tm_mon + 1)
             tm.Unix.tm_mday session_id)

let vis_link_lines file =
  match !visualization_context with
  | None -> None
  | Some (codex_home, session_id) -> (
      match vis_thread_dir codex_home session_id with
      | None -> None
      | Some thread_dir ->
          let relative =
            if starts_with file "/" then
              if starts_with file (thread_dir ^ "/") then
                String.sub file (String.length thread_dir + 1)
                  (String.length file - String.length thread_dir - 1)
              else ""
            else file
          in
          if
            relative = "" || String.contains relative '/'
            || not (Filename.check_suffix relative ".html")
          then None
          else
            let fragment = Filename.concat thread_dir relative in
            if not (Sys.file_exists fragment) then None
            else
              (* viewer materialization is the integrator's
                 file copy; the link targets the fragment's
                 viewer path shape *)
              let viewer =
                Printf.sprintf "%s/visualization-viewers/%s/%s/%s"
                  codex_home session_id session_id relative
              in
              let stem = Filename.chop_suffix relative ".html" in
              let name = if stem = "" then "generated" else stem in
              Some
                [ Printf.sprintf
                    "Open %s visualization in the browser  " name;
                  Printf.sprintf "[file://%s](file://%s)" viewer
                    viewer ])

let rewrite_inline_visualizations text =
  if
    not
      (let rec contains sub i =
         i + String.length sub <= String.length text
         && (String.sub text i (String.length sub) = sub
             || contains sub (i + 1))
       in
       contains vis_directive_prefix 0 || contains vis_ref_prefix 0)
  then text
  else
    let lines = String.split_on_char '\n' text in
    let _, out =
      List.fold_left
        (fun (in_fence, acc) line ->
          let trimmed = trim line in
          if fence_info line <> None then
            (not in_fence, line :: acc)
          else if in_fence then (in_fence, line :: acc)
          else if
            starts_with trimmed vis_directive_prefix
            || starts_with trimmed vis_ref_prefix
          then
            match vis_parse_file trimmed with
            | Some file -> (
                match vis_link_lines file with
                | Some link_lines ->
                    (in_fence, List.rev_append link_lines acc)
                | None -> (in_fence, vis_unavailable :: acc))
            | None ->
                if
                  (starts_with trimmed vis_directive_prefix
                   && String.length trimmed > 0
                   && trimmed.[String.length trimmed - 1] = '}')
                  || (String.length trimmed
                      >= String.length vis_ref_suffix
                      && String.sub trimmed
                           (String.length trimmed
                            - String.length vis_ref_suffix)
                           (String.length vis_ref_suffix)
                         = vis_ref_suffix)
                then (in_fence, vis_unavailable :: acc)
                else (in_fence, "" :: acc)
          else (in_fence, line :: acc))
        (false, []) lines
    in
    String.concat "\n" (List.rev out)

let leading_spaces line =
  let rec go i =
    if i < String.length line && line.[i] = ' ' then go (i + 1) else i
  in
  go 0

(* One list item line: (indent, marker, text). *)
let list_item_line line =
  let indent = leading_spaces line in
  match bullet_item line with
  | Some (_, t) -> Some (indent, "\xe2\x80\xa2", t)
  | None -> (
      match ordered_item line with
      | Some (num, t) -> Some (indent, Printf.sprintf "%d." num, t)
      | None -> None)

let parse_blocks text =
  let text = rewrite_inline_visualizations text in
  let lines = String.split_on_char '\n' text in
  let rec go acc = function
    | [] -> List.rev acc
    | line :: rest -> (
        match fence_info line with
        | Some lang ->
            let rec collect body = function
              | [] -> (List.rev body, [])
              | l :: r ->
                  if fence_info l <> None then (List.rev body, r)
                  else collect (l :: body) r
            in
            let body, rest' = collect [] rest in
            go (Code_block (lang, body) :: acc) rest'
        | None -> (
            match heading_level line with
            | Some (lvl, t) -> go (Heading (lvl, t) :: acc) rest
            | None ->
                if trim line = "" then go (Blank :: acc) rest
                else if is_hr line then go (Horizontal_rule :: acc) rest
                else if starts_with (trim line) "> " || trim line = ">" then
                  let rec collect qs = function
                    | l :: r when starts_with (trim l) ">" ->
                        let t = trim l in
                        let body =
                          if String.length t > 1 then
                            trim (String.sub t 1 (String.length t - 1))
                          else ""
                        in
                        collect (body :: qs) r
                    | r -> (List.rev qs, r)
                  in
                  let qs, rest' = collect [] (line :: rest) in
                  go (Blockquote qs :: acc) rest'
                else if list_item_line line <> None then
                  (* Mixed nested lists: level from the
                     indent stack, so ordered-in-bullet and
                     bullet-in-ordered keep their depth. *)
                  let rec collect stack items = function
                    | l :: r -> (
                        match list_item_line l with
                        | Some (indent, marker, t) ->
                            let rec pop = function
                              | top :: tl when top > indent -> pop tl
                              | st -> st
                            in
                            let stack = pop stack in
                            let stack, level =
                              match stack with
                              | top :: _ when top = indent ->
                                  (stack, List.length stack - 1)
                              | _ ->
                                  (indent :: stack, List.length stack)
                            in
                            collect stack
                              ((level, marker, t) :: items) r
                        | None -> (List.rev items, l :: r))
                    | [] -> (List.rev items, [])
                  in
                  let items, rest' = collect [] [] (line :: rest) in
                  go (List_items items :: acc) rest'
                else
                  match rest with
                  | sep :: rest2
                    when String.contains line '|' && is_table_separator sep ->
                      let header = split_table_row line in
                      let alignments =
                        List.map
                          (fun c ->
                            let c = trim c in
                            let starts =
                              String.length c > 0 && c.[0] = ':'
                            in
                            let ends =
                              String.length c > 0
                              && c.[String.length c - 1] = ':'
                            in
                            if starts && ends then Align_center
                            else if ends then Align_right
                            else if starts then Align_left
                            else Align_none)
                          (split_table_row sep)
                      in
                      let rec collect rows = function
                        | l :: r when String.contains l '|' ->
                            collect (split_table_row l :: rows) r
                        | r -> (List.rev rows, r)
                      in
                      let rows, rest' = collect [] rest2 in
                      go (Table (header, alignments, rows) :: acc) rest'
                  | _ ->
                      (* paragraph: join until blank/block start *)
                      let rec collect parts = function
                        | l :: r
                          when trim l <> "" && heading_level l = None
                               && fence_info l = None
                               && bullet_item l = None
                               && ordered_item l = None && not (is_hr l) ->
                            collect (l :: parts) r
                        | r -> (List.rev parts, r)
                      in
                      let parts, rest' = collect [ line ] rest in
                      go (Paragraph (String.concat "\n" parts) :: acc) rest'))
  in
  go [] lines

(* Inline: **bold**, *italic*/_italic_, `code`, [text](url),
   ~~strike~~. Link destination hidden (markdown_render
   web_links hide_web_link_destination). *)
let parse_inline text =
  let n = String.length text in
  let find_sub sub start =
    let m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub text i m = sub then Some i
      else go (i + 1)
    in
    go start
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else if i + 1 < n && String.sub text i 2 = "**" then
      match find_sub "**" (i + 2) with
      | Some j ->
          go (j + 2)
            (span ~style:(bold default_style)
               (String.sub text (i + 2) (j - i - 2))
             :: acc)
      | None -> go (i + 1) (span "*" :: acc)
    else if i + 1 < n && String.sub text i 2 = "~~" then
      match find_sub "~~" (i + 2) with
      | Some j ->
          go (j + 2)
            (span
               ~style:(add Crossed_out default_style)
               (String.sub text (i + 2) (j - i - 2))
             :: acc)
      | None -> go (i + 1) (span "~" :: acc)
    else if text.[i] = '`' then
      match String.index_from_opt text (i + 1) '`' with
      | Some j ->
          go (j + 1)
            (span
               ~style:
                 (fg (Rgb (102, 204, 204)) default_style)
               (String.sub text (i + 1) (j - i - 1))
             :: acc)
      | None -> go (i + 1) (span "`" :: acc)
    else if text.[i] = '*' || text.[i] = '_' then
      let delim = String.make 1 text.[i] in
      match find_sub delim (i + 1) with
      | Some j when j > i + 1 ->
          go (j + 1)
            (span ~style:(italic default_style)
               (String.sub text (i + 1) (j - i - 1))
             :: acc)
      | _ -> go (i + 1) (span delim :: acc)
    else if
      text.[i] = '!' && i + 1 < n && text.[i + 1] = '['
    then
      match
        ( String.index_from_opt text i ']',
          String.index_from_opt text i ')' )
      with
      | Some rb, Some rp
        when rb + 1 < n && text.[rb + 1] = '(' && rp > rb ->
          (* image: alt text only in the transcript
             (oracle link-turn frame); the image itself
             is a terminal-graphics surface *)
          let alt = String.sub text (i + 2) (rb - i - 2) in
          go (rp + 1) (span alt :: acc)
      | _ -> go (i + 1) (span "!" :: acc)
    else if text.[i] = '<' then
      match String.index_from_opt text i '>' with
      | Some j
        when j > i + 1
             && (let inner = String.sub text (i + 1) (j - i - 1) in
                 String.contains inner ':'
                 && not (String.contains inner ' ')) ->
          (* autolink: "url (url)" like a labelled link *)
          let url = String.sub text (i + 1) (j - i - 1) in
          let link_style =
            add Underlined (fg (Indexed 186) default_style)
          in
          go (j + 1)
            (List.rev_append
               [ span ~style:link_style ~link:url url;
                 span " (";
                 span ~style:link_style ~link:url url;
                 span ")" ]
               acc)
      | _ -> go (i + 1) (span "<" :: acc)
    else if text.[i] = '[' then
      match
        ( String.index_from_opt text i ']',
          String.index_from_opt text i ')' )
      with
      | Some rb, Some rp when rb + 1 < n && text.[rb + 1] = '(' && rp > rb ->
          (* oracle mdturn frame: label underlined 111,
             destination shown as " (url)" also underlined
             when it differs from the label *)
          let label = String.sub text (i + 1) (rb - i - 1) in
          let url = String.sub text (rb + 2) (rp - rb - 2) in
          let link_style =
            add Underlined (fg (Indexed 186) default_style)
          in
          let is_web =
            starts_with url "http://" || starts_with url "https://"
          in
          let spans =
            if url = "" || url = label then
              [ span ~style:link_style ~link:url label ]
            else if is_web then
              [ span ~style:link_style ~link:url label;
                span " (";
                span ~style:link_style ~link:url url;
                span ")" ]
            else
              (* workspace file link: label plain,
                 destination underlined, no OSC 8 *)
              [ span label; span " (";
                span ~style:link_style url; span ")" ]
          in
          go (rp + 1) (List.rev_append spans acc)
      | _ -> go (i + 1) (span "[" :: acc)
    else if
      starts_with (String.sub text i (min 8 (n - i))) "https://"
      || starts_with (String.sub text i (min 7 (n - i))) "http://"
    then
      (* bare URL: underlined + OSC 8, trailing
         punctuation excluded (hyperlink policy) *)
      let rec run j =
        if j >= n then j
        else
          match text.[j] with
          | ' ' | '\t' | '\n' | '<' | '>' | '"' | '\'' -> j
          | _ -> run (j + 1)
      in
      let stop = run i in
      let rec trim_end j =
        if j <= i then j
        else
          match text.[j - 1] with
          | '.' | ',' | ';' | ':' | '!' | '?' -> trim_end (j - 1)
          | ')' ->
              let opens =
                let c = ref 0 in
                for k = i to j - 1 do
                  if text.[k] = '(' then incr c
                  else if text.[k] = ')' then decr c
                done;
                !c
              in
              if opens < 0 then trim_end (j - 1) else j
          | _ -> j
      in
      let url_end = trim_end stop in
      let url = String.sub text i (url_end - i) in
      let link_style =
        add Underlined (fg (Indexed 186) default_style)
      in
      go url_end
        (span ~style:link_style ~link:url url :: acc)
    else
      (* plain run until next special *)
      let rec run j =
        if j >= n then j
        else if
          j > i
          && (starts_with
                (String.sub text j (min 8 (n - j)))
                "https://"
              || starts_with
                   (String.sub text j (min 7 (n - j)))
                   "http://")
        then j
        else
          match text.[j] with
          | '*' | '_' | '`' | '[' | '~' | '!' | '<' -> j
          | _ -> run (j + 1)
      in
      let j = run (i + 1) in
      go j (span (String.sub text i (j - i)) :: acc)
  in
  (* merge adjacent plain spans *)
  go 0 []
  |> List.fold_left
       (fun acc s ->
         match acc with
         | prev :: rest
           when prev.style = s.style && prev.link = s.link ->
             { prev with text = prev.text ^ s.text } :: rest
         | _ -> s :: acc)
       []
  |> List.rev

let inline_plain text = line_text (parse_inline text)

(* Render blocks to styled lines at [width]. *)
let wrap_spans ~width indent spans =
    (* wrap by plain text, then map each wrapped line back
       onto the inline spans by byte offset so link/bold/
       code styling survives wrapping (oracle link frame:
       underlined OSC 8 spans split across the wrap) *)
    let plain = line_text spans in
    if Codex_text.display_width indent + Codex_text.display_width plain
       <= width
    then [ span indent :: spans ]
    else
      let wrapped =
        Codex_text.wrap_line
          { (Codex_text.wrap_options width) with
            initial_indent = indent;
            subsequent_indent =
              String.make (String.length indent) ' ' }
          plain
      in
      (* span byte ranges in [plain] *)
      let ranges =
        let _, acc =
          List.fold_left
            (fun (pos, acc) (sp : span) ->
              ( pos + String.length sp.text,
                (pos, pos + String.length sp.text, sp) :: acc ))
            (0, []) spans
        in
        List.rev acc
      in
      let slice from upto =
        ranges
        |> List.filter_map (fun (a, b, sp) ->
               let lo = max a from and hi = min b upto in
               if lo < hi then
                 Some
                   { sp with
                     text =
                       String.sub sp.text (lo - a) (hi - lo) }
               else None)
      in
      let cursor = ref 0 in
      wrapped
      |> List.map (fun line ->
             let body =
               if starts_with line indent then
                 String.sub line (String.length indent)
                   (String.length line - String.length indent)
               else line
             in
             (* skip spaces the wrapper dropped at the break *)
             while
               !cursor < String.length plain
               && plain.[!cursor] = ' '
               && (body = "" || body.[0] <> ' ')
             do
               incr cursor
             done;
             let from = !cursor in
             let upto = min (String.length plain) (from + String.length body) in
             cursor := upto;
             if body = "" then [ span line ]
             else if String.sub plain from (upto - from) = body
             then span indent :: slice from upto
             else [ span line ])

let rec render_block ~width = function
    | Blank -> [ [] ]
    | Heading (lvl, t) ->
        let prefix = String.make lvl '#' ^ " " in
        [ [ span
              ~style:
                (add Underlined
                   (bold (fg (Indexed 74) default_style)))
              (prefix ^ t) ] ]
    | Paragraph t ->
        (* Soft breaks render as new lines; a continuation
           line keeps its source indent (list continuation
           paragraphs, verbatim HTML block lines). *)
        String.split_on_char '\n' t
        |> List.concat_map (fun line ->
               let indent = leading_spaces line in
               let body = trim line in
               if body = "" then [ [] ]
               else
                 wrap_spans ~width
                   (String.make indent ' ')
                   (parse_inline body))
    | Code_block (lang, body) ->
        (match lang with
         | Some ("bash" | "sh" | "shell" | "zsh") ->
             Codex_bash_highlight.highlight_block body
         | _ ->
             List.map
               (fun l ->
                 [ span ~style:(dim default_style) l ])
               body)
    | List_items items ->
        let rendered =
          List.map
            (fun (level, marker, t) ->
              let marker_text, t =
                if marker = "\xe2\x80\xa2"
                   && (starts_with t "[x] " || starts_with t "[X] ")
                then
                  ( "\xe2\x98\x91",
                    String.sub t 4 (String.length t - 4) )
                else if marker = "\xe2\x80\xa2" && starts_with t "[ ] "
                then
                  ( "\xe2\x98\x90",
                    String.sub t 4 (String.length t - 4) )
                else (marker, t)
              in
              let indent = String.make (level * 4) ' ' in
              let prefix = indent ^ marker_text ^ " " in
              wrap_spans ~width prefix (parse_inline t))
            items
        in
        (* A wrapped item is separated from its next
           sibling by a blank row; simple items stay
           compact. *)
        let rec join = function
          | [] -> []
          | [ rows ] -> rows
          | rows :: rest ->
              rows
              @ (if List.length rows > 1 then [ [] ] else [])
              @ join rest
        in
        join rendered
    | Bullet_list items ->
        List.concat_map
          (fun (depth, t) ->
            (* task items: "- [x] " -> check, "- [ ] " ->
               box (oracle quote-turn frame) *)
            let marker_text, t =
              if starts_with t "[x] " || starts_with t "[X] "
              then
                ( "\xe2\x98\x91 ",
                  String.sub t 4 (String.length t - 4) )
              else if starts_with t "[ ] " then
                ( "\xe2\x98\x90 ",
                  String.sub t 4 (String.length t - 4) )
              else ("\xe2\x80\xa2 ", t)
            in
            let marker = [ span marker_text ] in
            let indent = String.make (depth * 4) ' ' in
            (match
               wrap_spans ~width (indent ^ "  ") (parse_inline t)
             with
             | [] -> []
             | first :: rest ->
                 (span indent :: marker
                  @ (match first with
                      | _ :: tl -> tl
                      | [] -> []))
                 :: rest))
          items
    | Ordered_list items ->
        List.concat_map
          (fun (num, t) ->
            wrap_spans ~width (Printf.sprintf "%d. " num) (parse_inline t))
          items
    | Blockquote qs ->
        (* oracle quote frame: green (indexed 2) quote
           body, inner markdown rendered recursively
           (list bullets, nested quote markers), each
           row prefixed "> " *)
        let inner =
          parse_blocks (String.concat "\n" qs)
          |> List.concat_map (render_block ~width:(max 10 (width - 2)))
        in
        List.map
          (fun line ->
            span ~style:(fg (Indexed 2) default_style) "> "
            :: List.map
                 (fun (sp : span) ->
                   { sp with
                     style =
                       fg (Indexed 2)
                         { sp.style with fg = None } })
                 line)
          inner
    | Horizontal_rule ->
        [ [ span ~style:(dim default_style)
              (String.concat ""
                 (List.init (max 0 width) (fun _ -> table_body_separator_char))) ] ]
    | Table (header, alignments, rows) ->
        (* markdown_render.rs render_table_lines: column
           metrics/kind, preferred floors, priority shrink
           (token-heavy, narrative, compact), wrapped cells
           across visual rows (entry 80). Available width
           subtracts gaps + cell padding; the caller width
           already excludes the history prefix. *)
        let cols = List.length header in
        let cell row i =
          match List.nth_opt row i with
          | Some c ->
              (* escaped pipe renders as a literal pipe;
                 split_table_row keeps it escaped for the
                 table_detect layer *)
              let plain = inline_plain c in
              let b = Buffer.create (String.length plain) in
              let rec un j =
                if j < String.length plain then
                  if plain.[j] = '\\' && j + 1 < String.length plain
                     && plain.[j + 1] = '|'
                  then begin Buffer.add_char b '|'; un (j + 2) end
                  else begin Buffer.add_char b plain.[j]; un (j + 1) end
              in
              un 0;
              Buffer.contents b
          | None -> ""
        in
        let tokens text =
          String.split_on_char ' ' text
          |> List.filter (fun t -> t <> "")
        in
        let longest_token text =
          List.fold_left
            (fun acc t -> max acc (Codex_text.display_width t))
            0 (tokens text)
        in
        let metrics =
          List.init cols (fun i ->
              let header_text = cell header i in
              let max_width =
                List.fold_left
                  (fun acc row ->
                    max acc (Codex_text.display_width (cell row i)))
                  (Codex_text.display_width header_text)
                  rows
              in
              let body_token_width = ref 0 in
              let body_token_count = ref 0 in
              let long_body = ref 0 in
              let total_words = ref 0 in
              let total_cells = ref 0 in
              let total_width = ref 0 in
              List.iter
                (fun row ->
                  let plain = cell row i in
                  let toks = tokens plain in
                  List.iter
                    (fun t ->
                      let w = Codex_text.display_width t in
                      body_token_width := max !body_token_width w;
                      if w >= 20 then incr long_body)
                    toks;
                  if toks <> [] then (
                    body_token_count :=
                      !body_token_count + List.length toks;
                    total_words := !total_words + List.length toks;
                    incr total_cells;
                    total_width :=
                      !total_width + Codex_text.display_width plain))
                rows;
              let avg_words =
                if !total_cells = 0 then
                  float_of_int (List.length (tokens header_text))
                else
                  float_of_int !total_words
                  /. float_of_int !total_cells
              in
              let avg_width =
                if !total_cells = 0 then
                  float_of_int
                    (Codex_text.display_width header_text)
                else
                  float_of_int !total_width
                  /. float_of_int !total_cells
              in
              let kind =
                if
                  !long_body > 0
                  && !long_body
                     >= !body_token_count - !long_body
                then `Token_heavy
                else if avg_words >= 4.0 || avg_width >= 28.0
                then `Narrative
                else `Compact
              in
              ( max_width,
                longest_token header_text,
                !body_token_width,
                kind ))
        in
        let shrink widths floors amount =
          let widths = Array.of_list widths in
          let floors = Array.of_list floors in
          let kinds =
            Array.of_list (List.map (fun (_, _, _, k) -> k) metrics)
          in
          let amount = ref amount in
          List.iter
            (fun kind ->
              if !amount > 0 then (
                let slack i = max 0 (widths.(i) - floors.(i)) in
                let slack_total =
                  Array.fold_left
                    (fun acc i ->
                      if kinds.(i) = kind then acc + slack i
                      else acc)
                    0
                    (Array.init cols Fun.id)
                in
                let to_remove = min !amount slack_total in
                if to_remove > 0 then (
                  let high =
                    Array.fold_left
                      (fun acc i ->
                        if kinds.(i) = kind then max acc (slack i)
                        else acc)
                      0
                      (Array.init cols Fun.id)
                  in
                  let low = ref 0 and high = ref high in
                  while !low < !high do
                    let cap = !low + ((!high - !low) / 2) in
                    let removed =
                      Array.fold_left
                        (fun acc i ->
                          if kinds.(i) = kind then
                            acc + max 0 (slack i - cap)
                          else acc)
                        0
                        (Array.init cols Fun.id)
                    in
                    if removed > to_remove then low := cap + 1
                    else high := cap
                  done;
                  let cap = !low in
                  let removed = ref 0 in
                  for i = 0 to cols - 1 do
                    if kinds.(i) = kind then (
                      let reduction = max 0 (slack i - cap) in
                      widths.(i) <- widths.(i) - reduction;
                      removed := !removed + reduction)
                  done;
                  let remainder = ref (to_remove - !removed) in
                  for i = 0 to cols - 1 do
                    if
                      !remainder > 0 && kinds.(i) = kind
                      && slack i = cap
                    then (
                      widths.(i) <- widths.(i) - 1;
                      decr remainder)
                  done;
                  amount := !amount - to_remove)))
            [ `Token_heavy; `Narrative; `Compact ];
          (Array.to_list widths, !amount)
        in
        let available =
          width
          - ((cols - 1) * table_column_gap)
          - (cols * table_cell_padding * 2)
        in
        let widths =
          let natural =
            List.map
              (fun (max_width, _, _, _) -> max max_width 3)
              metrics
          in
          if available < cols * 3 then None
          else
            let floors =
              List.map
                (fun (max_width, header_token, body_token, kind) ->
                  let target =
                    match kind with
                    | `Narrative | `Token_heavy -> 16
                    | `Compact ->
                        max header_token (min body_token 16)
                  in
                  max 3 (min target max_width))
                metrics
            in
            let floor_total =
              List.fold_left ( + ) 0 floors
            in
            let floors =
              if floor_total > available then
                fst
                  (shrink floors
                     (List.init cols (fun _ -> 3))
                     (floor_total - available))
              else floors
            in
            let total = List.fold_left ( + ) 0 natural in
            if total <= available then Some natural
            else
              let shrunk, remaining =
                shrink natural floors (total - available)
              in
              if remaining > 0 then None else Some shrunk
        in
        (* Live wiring (closing round G): the pinned
           table_key_value record renderer is the upstream
           fallback when the grid no longer scans
           (should_render_records) or no grid fits at all;
           header-only tables keep the pipe fallback. *)
        let kv_cell text : Codex_markdown_table_key_value.table_cell =
          { lines =
              [ { Codex_markdown_table_key_value.line =
                    [ span text ];
                  hyperlinks = []; record_row = None } ] }
        in
        let kv_headers =
          List.init cols (fun i -> kv_cell (cell header i))
        in
        let kv_rows =
          List.map
            (fun row -> List.init cols (fun i -> kv_cell (cell row i)))
            rows
        in
        let kv_metrics =
          List.map
            (fun (_, _, _, kind) ->
              { Codex_markdown_table_key_value.kind =
                  (match kind with
                   | `Compact ->
                       Codex_markdown_table_key_value.Compact
                   | `Token_heavy ->
                       Codex_markdown_table_key_value.Token_heavy
                   | `Narrative ->
                       Codex_markdown_table_key_value.Narrative) })
            metrics
        in
        let render_records () =
          Codex_markdown_table_key_value.render_records kv_headers
            kv_rows kv_metrics (Some width)
            (bold (fg (Rgb (108, 184, 230)) default_style))
            (dim default_style)
          |> List.map
               (fun (l : Codex_markdown_table_key_value.hyperlink_line) ->
                 l.line)
        in
        (match widths with
         | None when rows <> [] -> render_records ()
         | Some column_widths
           when Codex_markdown_table_key_value.should_render_records
                  kv_rows column_widths kv_metrics ->
             render_records ()
         | None ->
             (* pipe fallback (header-only / too narrow) *)
             let pipe row =
               [ [ span
                     ("| "
                      ^ String.concat " | "
                          (List.init cols (cell row))
                      ^ " |") ] ]
             in
             let delimiter =
               "|"
               ^ String.concat "|"
                   (List.init cols (fun i ->
                        match List.nth_opt alignments i with
                        | Some Align_left -> ":---"
                        | Some Align_center -> ":---:"
                        | Some Align_right -> "---:"
                        | _ -> "---"))
               ^ "|"
             in
             pipe header @ [ [ span delimiter ] ]
             @ List.concat_map pipe rows
         | Some widths ->
             let wrap_cell text w =
               if text = "" then [ "" ]
               else
                 Codex_text.wrap_line
                   (Codex_text.wrap_options (max 1 w))
                   text
             in
             let render_row row style =
               let wrapped =
                 List.mapi
                   (fun i w -> wrap_cell (cell row i) w)
                   widths
               in
               let height =
                 List.fold_left
                   (fun acc lines -> max acc (List.length lines))
                   1 wrapped
               in
               List.init height (fun line_index ->
                   let visible =
                     List.mapi
                       (fun i lines ->
                         ( i,
                           match List.nth_opt lines line_index with
                           | Some text -> text
                           | None -> "" ))
                       wrapped
                   in
                   let last_visible =
                     List.fold_left
                       (fun acc (i, text) ->
                         if text <> "" then i else acc)
                       0 visible
                   in
                   let parts =
                     visible
                     |> List.filter (fun (i, _) -> i <= last_visible)
                     |> List.map (fun (i, text) ->
                            let w = List.nth widths i in
                            let remaining =
                              max 0
                                (w - Codex_text.display_width text)
                            in
                            let left, right =
                              match List.nth_opt alignments i with
                              | Some Align_center ->
                                  ( remaining / 2,
                                    remaining - (remaining / 2) )
                              | Some Align_right -> (remaining, 0)
                              | _ -> (0, remaining)
                            in
                            String.make table_cell_padding ' '
                            ^ String.make left ' ' ^ text
                            ^ (if i = last_visible then ""
                               else
                                 String.make right ' '
                                 ^ String.make table_cell_padding
                                     ' '))
                   in
                   [ span ~style
                       (String.concat
                          (String.make table_column_gap ' ')
                          parts) ])
             in
             let sep ch =
               [ [ span ~style:(dim default_style)
                     (String.concat
                        (String.make table_column_gap ' ')
                        (List.map
                           (fun w ->
                             String.concat ""
                               (List.init
                                  (w + (2 * table_cell_padding))
                                  (fun _ -> ch)))
                           widths)) ] ]
             in
             render_row header
               (bold (fg (Rgb (108, 184, 230)) default_style))
             @ sep table_header_separator_char
             @ (rows
                |> List.mapi (fun i row ->
                       (if i = 0 then []
                        else sep table_body_separator_char)
                       @ render_row row default_style)
                |> List.concat))

let render ?(width = 80) text =
  let blocks = parse_blocks text in
  (* No trailing blank rows; a blank between two simple
     list blocks does not separate compact items. *)
  let rec trim_trailing = function
    | [] -> []
    | [ Blank ] -> []
    | b :: rest -> b :: trim_trailing rest
  in
  let rec compact = function
    | List_items _ as a :: Blank :: (List_items _ as b) :: rest ->
        compact (a :: b :: rest)
    | b :: rest -> b :: compact rest
    | [] -> []
  in
  blocks |> trim_trailing |> compact
  |> List.concat_map (render_block ~width)

let render_plain ?width text = lines_text (render ?width text)

(* Block row spans in rendered coordinates (copy-mode
   navigation, transcript_view/copy_mode.rs): each parsed
   block with its [start, stop) rendered rows. *)
let block_spans ~width text =
  let _, spans =
    List.fold_left
      (fun (row, acc) block ->
        let height = List.length (render_block ~width block) in
        (row + height, (block, row, row + height) :: acc))
      (0, []) (parse_blocks text)
  in
  List.rev spans

(* --- code-block syntax highlighting (render/highlight.rs
   surface; syntect replaced by a keyword/string/comment/
   number scanner for the common languages, same span
   categories: keyword, string, comment, number, type) --- *)
let highlight_keywords = function
  | Some ("rust" | "rs") ->
      [ "fn"; "let"; "mut"; "pub"; "struct"; "enum"; "impl"; "trait";
        "match"; "if"; "else"; "for"; "while"; "loop"; "return";
        "use"; "mod"; "const"; "static"; "ref"; "move"; "async";
        "await"; "dyn"; "where"; "type"; "in"; "break"; "continue" ]
  | Some ("ocaml" | "ml") ->
      [ "let"; "in"; "fun"; "function"; "match"; "with"; "module";
        "type"; "if"; "then"; "else"; "begin"; "end"; "rec"; "and";
        "open"; "exception"; "try"; "raise"; "mutable"; "ref" ]
  | Some ("python" | "py") ->
      [ "def"; "class"; "import"; "from"; "return"; "if"; "elif";
        "else"; "for"; "while"; "with"; "as"; "try"; "except";
        "finally"; "raise"; "lambda"; "yield"; "async"; "await";
        "pass"; "None"; "True"; "False"; "and"; "or"; "not"; "in" ]
  | Some ("javascript" | "js" | "typescript" | "ts" | "tsx" | "jsx") ->
      [ "const"; "let"; "var"; "function"; "return"; "if"; "else";
        "for"; "while"; "class"; "extends"; "import"; "export";
        "from"; "new"; "async"; "await"; "typeof"; "instanceof";
        "switch"; "case"; "break"; "continue"; "try"; "catch";
        "throw"; "interface"; "type"; "enum" ]
  | Some ("go") ->
      [ "func"; "var"; "const"; "type"; "struct"; "interface"; "map";
        "chan"; "go"; "defer"; "return"; "if"; "else"; "for";
        "range"; "switch"; "case"; "package"; "import"; "select" ]
  | Some ("sh" | "bash" | "shell" | "zsh") ->
      [ "if"; "then"; "else"; "elif"; "fi"; "for"; "while"; "do";
        "done"; "case"; "esac"; "function"; "return"; "local";
        "export"; "echo" ]
  | _ -> []

let highlight_line lang line =
  let keywords = highlight_keywords lang in
  let n = String.length line in
  let is_word c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '_'
  in
  let kw_style = fg Magenta default_style in
  let str_style = fg Green default_style in
  let com_style = dim (italic default_style) in
  let num_style = fg Yellow default_style in
  let rec go i acc =
    if i >= n then List.rev acc
    else if
      (i + 1 < n && line.[i] = '/' && line.[i + 1] = '/')
      || (match lang with
          | Some ("python" | "py" | "sh" | "bash" | "shell" | "zsh") ->
              line.[i] = '#'
          | _ -> false)
    then List.rev (span ~style:com_style (String.sub line i (n - i)) :: acc)
    else if line.[i] = '"' || line.[i] = '\'' || line.[i] = '`' then
      let q = line.[i] in
      let j = ref (i + 1) in
      while !j < n && line.[!j] <> q do
        if line.[!j] = '\\' then incr j;
        if !j < n then incr j
      done;
      let stop = min n (!j + 1) in
      go stop (span ~style:str_style (String.sub line i (stop - i)) :: acc)
    else if line.[i] >= '0' && line.[i] <= '9' then
      let j = ref i in
      while
        !j < n
        && (is_word line.[!j] || line.[!j] = '.')
      do
        incr j
      done;
      go !j (span ~style:num_style (String.sub line i (!j - i)) :: acc)
    else if is_word line.[i] then
      let j = ref i in
      while !j < n && is_word line.[!j] do incr j done;
      let word = String.sub line i (!j - i) in
      let style =
        if List.mem word keywords then kw_style else default_style
      in
      go !j (span ~style word :: acc)
    else
      let j = ref i in
      while
        !j < n && (not (is_word line.[!j]))
        && line.[!j] <> '"' && line.[!j] <> '\''
      do
        incr j
      done;
      let stop = max (i + 1) !j in
      go stop (span (String.sub line i (stop - i)) :: acc)
  in
  go 0 []

let highlight_block lang lines = List.map (highlight_line lang) lines
