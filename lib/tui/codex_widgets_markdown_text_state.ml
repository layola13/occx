(* Widgets / markdown / text semantic state (tui support
   round 3, E line, sandbox line supporting tui,
   2026-12-27).

   Production decision surfaces for the upstream cluster
   markdown.rs (18) + markdown_stream.rs (24) +
   status_indicator_widget.rs (12) + its effects (2) and
   timer (2) tests + transcript_view/text_tests.rs (23)
   + transcript_view/text_tabs_tests.rs (5) = 86 tests.
   Checked by name against every prior
   codex_unit_test_*census*.ml, the verdicts registry and
   COVERAGE.md first: none of the 86 was census
   registered before (earlier scenario transcriptions in
   checks modules were never census-registered and do
   not count, per the round 1/2 convention).

   Fail-open first: directive-only blockquotes yield no
   copy target, non-markdown and non-table fences are
   never unwrapped, the stream collector never commits
   an incomplete line, file link targets are interactive
   only inside the workspace/document view, bidi paint
   never reorders shell command boundaries, padding and
   synthetic gutters are never selectable source text,
   and a partial stream fragment never copies unseen
   source.  Snapshot-golden entries are pinned on
   state/wording only; the golden format stays frozen.

   Registered unwired gap: these decision surfaces are
   not yet called from the live TUI paint path; the
   pins cover the decision surfaces, not end-to-end PTY
   frames.  ococ overlap registered only. *)

(* ---- small string helpers ---- *)

let starts_with ~prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with ~suffix s =
  let n = String.length suffix in
  String.length s >= n
  && String.sub s (String.length s - n) n = suffix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      if i + m > n then false
      else if String.sub s i m = sub then true
      else go (i + 1)
    in
    go 0

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r'
       || s.[!i] = '\n')
  do
    incr i
  done;
  while
    !j > !i
    && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t'
       || s.[!j - 1] = '\r' || s.[!j - 1] = '\n')
  do
    decr j
  done;
  String.sub s !i (!j - !i)

let trim_start s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t') do
    incr i
  done;
  String.sub s !i (n - !i)

let split_inclusive_newline s =
  let rec go i start acc =
    if i >= String.length s then
      List.rev
        (if start < String.length s then
           String.sub s start (String.length s - start) :: acc
         else acc)
    else if s.[i] = '\n' then
      go (i + 1) (i + 1)
        (String.sub s start (i + 1 - start) :: acc)
    else go (i + 1) start acc
  in
  go 0 0 []

let lines_of s =
  (* Source lines without the trailing newline; a final
     newline does not create an extra empty line. *)
  let parts = String.split_on_char '\n' s in
  match List.rev parts with
  | "" :: rest -> List.rev rest
  | _ -> parts

let strip_cr s =
  if ends_with ~suffix:"\r" s then
    String.sub s 0 (String.length s - 1)
  else s

(* ---- UTF-8, graphemes, display width ---- *)

let decode_utf8 s i =
  let n = String.length s in
  if i >= n then (0, 0)
  else
    let b = Char.code s.[i] in
    if b < 0x80 then (b, 1)
    else if b >= 0xC2 && b < 0xE0 && i + 1 < n then
      ( ((b land 0x1F) lsl 6)
        lor (Char.code s.[i + 1] land 0x3F),
        2 )
    else if b >= 0xE0 && b < 0xF0 && i + 2 < n then
      ( ((b land 0x0F) lsl 12)
        lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
        lor (Char.code s.[i + 2] land 0x3F),
        3 )
    else if b >= 0xF0 && i + 3 < n then
      ( ((b land 0x07) lsl 18)
        lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
        lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
        lor (Char.code s.[i + 3] land 0x3F),
        4 )
    else (b, 1)

let is_combining cp =
  (cp >= 0x300 && cp <= 0x36F)
  || (cp >= 0x483 && cp <= 0x489)
  || (cp >= 0x591 && cp <= 0x5BD)
  || cp = 0x5BF
  || (cp >= 0x5C1 && cp <= 0x5C2)
  || (cp >= 0x5C4 && cp <= 0x5C7)
  || (cp >= 0x610 && cp <= 0x61A)
  || (cp >= 0x64B && cp <= 0x65F)
  || cp = 0x670
  || (cp >= 0x20D0 && cp <= 0x20F0)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || (cp >= 0xFE20 && cp <= 0xFE2F)
  || (cp >= 0x1F3FB && cp <= 0x1F3FF)

let codepoint_width cp =
  if cp = 0 then 0
  else if cp < 0x20 || (cp >= 0x7F && cp < 0xA0) then 0
  else if is_combining cp then 0
  else if cp = 0x200D || cp = 0x200C || cp = 0xFEFF then 0
  else if
    (cp >= 0x1100 && cp <= 0x115F)
    || (cp >= 0x2E80 && cp <= 0x303E)
    || (cp >= 0x3041 && cp <= 0x33FF)
    || (cp >= 0x3400 && cp <= 0x4DBF)
    || (cp >= 0x4E00 && cp <= 0x9FFF)
    || (cp >= 0xA000 && cp <= 0xA4CF)
    || (cp >= 0xAC00 && cp <= 0xD7A3)
    || (cp >= 0xF900 && cp <= 0xFAFF)
    || (cp >= 0xFE10 && cp <= 0xFE19)
    || (cp >= 0xFE30 && cp <= 0xFE6F)
    || (cp >= 0xFF00 && cp <= 0xFF60)
    || (cp >= 0xFFE0 && cp <= 0xFFE6)
    || (cp >= 0x1F300 && cp <= 0x1F64F)
    || (cp >= 0x1F900 && cp <= 0x1F9FF)
    || (cp >= 0x20000 && cp <= 0x3FFFD)
  then 2
  else 1

type grapheme = {
  g_offset : int; (* byte offset in its source string *)
  g_text : string;
  g_width : int;
}

let graphemes s =
  let n = String.length s in
  let rec cluster_end i =
    (* Extend over combining marks and ZWJ joins so a
       joined emoji stays one selectable unit. *)
    if i >= n then i
    else
      let cp, len = decode_utf8 s i in
      if is_combining cp then cluster_end (i + len)
      else if cp = 0x200D && i + len < n then
        let _, len2 = decode_utf8 s (i + len) in
        cluster_end (i + len + len2)
      else i
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let _, len = decode_utf8 s i in
      let j = cluster_end (i + len) in
      let text = String.sub s i (j - i) in
      let width =
        let rec w k acc =
          if k >= String.length text then acc
          else
            let cp, l = decode_utf8 text k in
            w (k + l) (max acc (codepoint_width cp))
        in
        w 0 0
      in
      go j
        ({ g_offset = i; g_text = text; g_width = width }
         :: acc)
  in
  go 0 []
let display_width s =
  List.fold_left
    (fun acc g ->
      if g.g_text = "\t" then acc + (8 - (acc mod 8))
      else acc + g.g_width)
    0 (graphemes s)
let truncate_with_ellipsis s width =
  if width <= 0 then ""
  else if display_width s <= width then s
  else
    let budget = width - 1 in
    let rec go acc used = function
      | [] -> acc
      | g :: rest ->
          if used + g.g_width > budget then acc
          else go (acc ^ g.g_text) (used + g.g_width) rest
    in
    go "" 0 (graphemes s) ^ "\u{2026}"
(* Word wrap one plain string.  Words longer than the
   width are hard-broken at grapheme boundaries; joined
   emoji are never split. *)
let wrap_plain s width =
  let width = max 1 width in
  if s = "" then [ "" ]
  else
    let words =
      List.filter (fun w -> w <> "") (String.split_on_char ' ' s)
    in
    let hard_break word =
      let rec go rows cur cur_w = function
        | [] -> List.rev (cur :: rows)
        | g :: rest ->
            if cur <> "" && cur_w + g.g_width > width then
              go (cur :: rows) g.g_text g.g_width rest
            else
              go rows (cur ^ g.g_text)
                (cur_w + g.g_width) rest
      in
      go [] "" 0 (graphemes word)
    in
    let rec place rows cur = function
      | [] -> List.rev (cur :: rows)
      | word :: rest ->
          let w = display_width word in
          if cur = "" then
            if w <= width then place rows word rest
            else
              let chunks = hard_break word in
              let rec last = function
                | [ x ] -> x
                | _ :: xs -> last xs
                | [] -> ""
              in
              let head =
                List.filteri
                  (fun i _ -> i < List.length chunks - 1)
                  chunks
              in
              place (List.rev head @ rows) (last chunks) rest
          else if display_width cur + 1 + w <= width then
            place rows (cur ^ " " ^ word) rest
          else place (cur :: rows) "" (word :: rest)
    in
    place [] "" words
(* ---- markdown rendering (markdown.rs) ---- *)
type span_style =
  | Style_default
  | Style_quote
  | Style_accent_marker
  | Style_dim
type rendered_line = {
  r_text : string;
  r_spans : (string * span_style) list;
  r_style : span_style;
}
let plain_line ?(style = Style_default) text =
  { r_text = text; r_spans = [ (text, style) ]; r_style = style }
let blank_line = plain_line ""
(* Strip inline emphasis/code/link markup for plain
   rendering.  Citations and bare URLs stay verbatim. *)
let rec strip_inline s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i < n then
      if s.[i] = '`' then go (i + 1)
      else if
        i + 1 < n && s.[i] = '*' && s.[i + 1] = '*'
      then go (i + 2)
      else if s.[i] = '*' then go (i + 1)
      else if s.[i] = '[' then (
        match
          ( try Some (String.index_from s i ']')
            with Not_found -> None )
        with
        | Some j
          when j + 1 < n && s.[j + 1] = '(' -> (
            match
              ( try Some (String.index_from s (j + 2) ')')
                with Not_found -> None )
            with
            | Some k ->
                Buffer.add_string buf
                  (strip_inline
                     (String.sub s (i + 1) (j - i - 1)));
                go (k + 1)
            | None ->
                Buffer.add_char buf s.[i];
                go (i + 1))
        | _ ->
            Buffer.add_char buf s.[i];
            go (i + 1))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf
let fence_info line =
  (* Some info-string when [line] opens/closes a fence. *)
  let t = trim_start line in
  let indent = String.length line - String.length t in
  if indent >= 4 then None
  else if
    starts_with ~prefix:"```" t
    || starts_with ~prefix:"~~~" t
  then
    let marker = t.[0] in
    let len = ref 0 in
    while !len < String.length t && t.[!len] = marker do
      incr len
    done;
    Some
      ( marker,
        !len,
        trim
          (String.sub t !len (String.length t - !len)) )
  else None
let table_cells line =
  let t = trim line in
  if not (contains_sub t "|") then None
  else
    let t =
      Option.value (strip_prefix ~prefix:"|" t) ~default:t
    in
    let t =
      if ends_with ~suffix:"|" t && String.length t > 1 then
        String.sub t 0 (String.length t - 1)
      else t
    in
    Some (List.map trim (String.split_on_char '|' t))
let is_delimiter_cells cells =
  cells <> []
  && List.for_all
       (fun c ->
         let c =
           Option.value (strip_prefix ~prefix:":" c)
             ~default:c
         in
         let c =
           if ends_with ~suffix:":" c then
             String.sub c 0 (String.length c - 1)
           else c
         in
         String.length c >= 3
         && String.for_all (fun ch -> ch = '-') c)
       cells
let render_table header rows =
  let cols = List.length header in
  let cell row i =
    match List.nth_opt row i with
    | Some c -> strip_inline c
    | None -> ""
  in
  let widths =
    List.init cols (fun i ->
        let m =
          List.fold_left
            (fun acc row ->
              max acc (display_width (cell row i)))
            (display_width (cell header i))
            rows
        in
        max 7 (m + 4))
  in
  let render_row row =
    let parts =
      List.mapi
        (fun i _ ->
          let c = cell row i in
          if i = cols - 1 then c
          else
            c
            ^ String.make
                (max 1 (List.nth widths i - display_width c))
                ' ')
        header
    in
    plain_line (" " ^ String.concat "" parts)
  in
  let separator =
    plain_line
      (String.concat ""
         (List.map
            (fun w ->
              String.concat ""
                (List.init (w + 1) (fun _ -> "\u{2501}")))
            widths))
  in
  render_row header :: separator :: List.map render_row rows
let ordered_item line =
  let t = trim_start line in
  let indent = String.length line - String.length t in
  let n = String.length t in
  let i = ref 0 in
  while !i < n && t.[!i] >= '0' && t.[!i] <= '9' do
    incr i
  done;
  if
    !i > 0 && !i + 1 < n && t.[!i] = '.'
    && t.[!i + 1] = ' '
  then
    Some
      ( indent,
        String.sub t (!i + 2) (n - !i - 2) )
  else None
let bullet_item line =
  let t = trim_start line in
  let indent = String.length line - String.length t in
  match strip_prefix ~prefix:"- " t with
  | Some rest -> Some (indent, rest)
  | None -> None
let quote_inner line =
  let t = trim_start line in
  match strip_prefix ~prefix:">" t with
  | None -> None
  | Some rest ->
      Some
        (Option.value (strip_prefix ~prefix:" " rest)
           ~default:rest)
(* Plain markdown rendering sufficient for the entry
   points in markdown.rs: paragraphs, headings, lists
   (ordered markers renumbered across loose items,
   bullets as a middle dot), blockquotes (themed),
   fenced/indented code verbatim, tables as a grid,
   HTML and pipe text verbatim. *)
let rec render_markdown_lines source =
  let lines = List.map strip_cr (lines_of source) in
  let out = ref [] in
  let push l = out := l :: !out in
  let last_nonblank () =
    List.find_opt (fun l -> trim l.r_text <> "") !out
  in
  let ordered_counters = ref [] in
  let in_list_context = ref false in
  let rec go = function
    | [] -> ()
    | line :: rest -> (
        match fence_info line with
        | Some (marker, len, _info) ->
            let rec collect acc = function
              | [] -> (List.rev acc, [])
              | l :: ls -> (
                  match fence_info l with
                  | Some (m, n, info)
                    when m = marker && n >= len
                         && info = "" ->
                      (List.rev acc, ls)
                  | _ -> collect (l :: acc) ls)
            in
            let body, rest = collect [] rest in
            if body = [] then push blank_line
            else List.iter (fun l -> push (plain_line l)) body;
            in_list_context := false;
            go rest
        | None -> (
            match quote_inner line with
            | Some _ ->
                let rec collect acc = function
                  | l :: ls -> (
                      match quote_inner l with
                      | Some inner -> collect (inner :: acc) ls
                      | None -> (List.rev acc, l :: ls))
                  | [] -> (List.rev acc, [])
                in
                let inner, rest = collect [] (line :: rest) in
                let rendered =
                  render_markdown_lines
                    (String.concat "\n" inner ^ "\n")
                in
                List.iter
                  (fun l ->
                    if trim l.r_text = "" then
                      push
                        { l with
                          r_style = Style_quote }
                    else
                      push
                        { l with
                          r_style = Style_quote;
                          r_spans =
                            List.map
                              (fun (t, _) -> (t, Style_quote))
                              l.r_spans })
                  rendered;
                in_list_context := false;
                go rest
            | None -> (
                let trimmed = trim line in
                if trimmed = "" then (
                  (* A blank before a continuing ordered
                     item does not split the list; other
                     blanks are preserved once. *)
                  let next_is_ordered =
                    match rest with
                    | n :: _ ->
                        ordered_item n <> None
                        || bullet_item n <> None
                    | [] -> false
                  in
                  let prev_is_ordered =
                    match last_nonblank () with
                    | Some l ->
                        ordered_item (trim_start l.r_text)
                        <> None
                        || contains_sub l.r_text ". "
                           && !in_list_context
                    | None -> false
                  in
                  if
                    next_is_ordered && prev_is_ordered
                    && !in_list_context
                  then ()
                  else if
                    match !out with
                    | l :: _ -> trim l.r_text <> ""
                    | [] -> false
                  then push blank_line;
                  go rest)
                else
                  match
                    ( table_cells line,
                      match rest with
                      | n :: _ -> table_cells n
                      | [] -> None )
                  with
                  | Some header, Some delim
                    when is_delimiter_cells delim ->
                      let rec collect acc = function
                        | l :: ls -> (
                            match table_cells l with
                            | Some cells
                              when trim l <> "" ->
                                collect (cells :: acc) ls
                            | _ -> (List.rev acc, l :: ls))
                        | [] -> (List.rev acc, [])
                      in
                      let rows, rest =
                        collect [] (List.tl rest)
                      in
                      List.iter push
                        (render_table header rows);
                      in_list_context := false;
                      go rest
                  | _ -> (
                      match ordered_item line with
                      | Some (indent, text) ->
                          if not !in_list_context then (
                            ordered_counters := [];
                            match last_nonblank () with
                            | Some l
                              when trim l.r_text <> ""
                                   && (match !out with
                                       | h :: _ ->
                                           trim h.r_text <> ""
                                       | [] -> false) ->
                                push blank_line
                            | _ -> ());
                          let count =
                            (match
                               List.assoc_opt indent
                                 !ordered_counters
                             with
                             | Some n -> n + 1
                             | None -> 1)
                          in
                          ordered_counters :=
                            (indent, count)
                            :: List.filter
                                 (fun (i, _) -> i < indent)
                                 !ordered_counters;
                          in_list_context := true;
                          let marker =
                            String.make indent ' '
                            ^ string_of_int count ^ ". "
                          in
                          let text = strip_inline text in
                          push
                            { r_text = marker ^ text;
                              r_spans =
                                [ (marker, Style_accent_marker);
                                  (text, Style_default) ];
                              r_style = Style_default };
                          go rest
                      | None -> (
                          match bullet_item line with
                          | Some (indent, text) ->
                              if not !in_list_context then (
                                match last_nonblank () with
                                | Some _
                                  when match !out with
                                       | h :: _ ->
                                           trim h.r_text <> ""
                                       | [] -> false ->
                                    push blank_line
                                | _ -> ());
                              in_list_context := true;
                              let text = strip_inline text in
                              push
                                (plain_line
                                   (String.make (indent + 1)
                                      ' '
                                   ^ "\u{2022} " ^ text));
                              go rest
                          | None ->
                              if
                                starts_with ~prefix:"#"
                                  trimmed
                              then (
                                (match last_nonblank () with
                                 | Some _
                                   when match !out with
                                        | h :: _ ->
                                            trim h.r_text
                                            <> ""
                                        | [] -> false ->
                                     push blank_line
                                 | _ -> ());
                                in_list_context := false;
                                push (plain_line line);
                                go rest)
                              else if
                                starts_with ~prefix:"    "
                                  line
                              then (
                                push (plain_line line);
                                go rest)
                              else (
                                (* Indented paragraphs belong
                                   to the current list item;
                                   flush paragraphs end it. *)
                                if
                                  String.length line
                                  = String.length
                                      (trim_start line)
                                then
                                  in_list_context := false;
                                push
                                  (plain_line
                                     (strip_inline line));
                                go rest))))))
  in
  go lines;
  let rec drop_trailing = function
    | l :: ls when trim l.r_text = "" -> drop_trailing ls
    | ls -> ls
  in
  List.rev (drop_trailing !out)
let rendered_texts lines = List.map (fun l -> l.r_text) lines
let append_markdown existing source =
  existing @ render_markdown_lines source
(* Agent rendering unwraps md/markdown table fences
   first (reusing the verified fence surface); other
   fences and non-table markdown fences stay code. *)
let unwrap_markdown_fences source =
  Codex_markdown_links_surface.unwrap_markdown_fences
    source ~extract_code_content:(fun _ -> None)
let append_markdown_agent existing source =
  existing
  @ render_markdown_lines (unwrap_markdown_fences source)
let render_agent_texts source =
  rendered_texts (append_markdown_agent [] source)
(* ---- copy targets (markdown.rs) ---- *)
type copy_target =
  | Copy_code of string option * string
  | Copy_quote of string
let is_git_directive line =
  let t = trim line in
  starts_with ~prefix:"::git-" t && contains_sub t "{"
let fence_language info =
  let parts =
    List.filter
      (fun w -> w <> "")
      (String.split_on_char ' '
         (String.map
            (fun c -> if c = ',' || c = '\t' then ' ' else c)
            info))
  in
  match parts with [] -> None | first :: _ -> Some first
let extract_copy_targets source =
  let raw_lines = split_inclusive_newline source in
  let targets = ref [] in
  let add t = targets := t :: !targets in
  let rec process_quote_group group =
    (* group: inner lines with their raw text *)
    let content =
      String.concat ""
        (List.map
           (fun raw ->
             let line = strip_cr (trim_end_newline raw) in
             let t = trim_start line in
             match strip_prefix ~prefix:">" t with
             | Some rest ->
                 Option.value
                   (strip_prefix ~prefix:" " rest)
                   ~default:rest
                 ^ "\n"
             | None -> raw)
           group)
    in
    let inner_lines = lines_of content in
    let rec scan in_fence prose = function
      | [] -> prose
      | l :: ls -> (
          match fence_info l with
          | Some _ -> scan (not in_fence) prose ls
          | None ->
              if in_fence then scan in_fence prose ls
              else
                let t = trim l in
                let t =
                  match quote_inner t with
                  | Some inner -> trim inner
                  | None -> t
                in
                if t = "" || is_git_directive t then
                  scan in_fence prose ls
                else scan in_fence true ls)
    in
    let has_prose = scan false false inner_lines in
    if has_prose then add (Copy_quote content);
    (* Code fences inside the quote, in source order
       after the quote target itself. *)
    let rec codes = function
      | [] -> ()
      | l :: ls -> (
          match fence_info l with
          | Some (marker, len, info) ->
              let rec collect acc = function
                | [] -> (List.rev acc, [])
                | x :: xs -> (
                    match fence_info x with
                    | Some (m, n, i)
                      when m = marker && n >= len && i = "" ->
                        (List.rev acc, xs)
                    | _ -> collect (x :: acc) xs)
              in
              let body, rest = collect [] ls in
              add
                (Copy_code
                   ( fence_language info,
                     String.concat ""
                       (List.map (fun b -> b ^ "\n") body) ));
              codes rest
          | None -> codes ls)
    in
    codes inner_lines
  and trim_end_newline s =
    if ends_with ~suffix:"\n" s then
      String.sub s 0 (String.length s - 1)
    else s
  in
  let rec go = function
    | [] -> ()
    | raw :: rest ->
        let line = strip_cr (trim_end_newline raw) in
        if quote_inner line <> None then
          let rec collect acc = function
            | r :: rs
              when quote_inner
                     (strip_cr (trim_end_newline r))
                   <> None ->
                collect (r :: acc) rs
            | rs -> (List.rev acc, rs)
          in
          let group, rest = collect [] (raw :: rest) in
          process_quote_group group;
          go rest
        else
          match fence_info line with
          | Some (marker, len, info) ->
              let rec collect acc = function
                | [] -> (List.rev acc, [])
                | r :: rs -> (
                    let l =
                      strip_cr (trim_end_newline r)
                    in
                    match fence_info l with
                    | Some (m, n, i)
                      when m = marker && n >= len && i = "" ->
                        (List.rev acc, rs)
                    | _ -> collect (r :: acc) rs)
              in
              let body, rest = collect [] rest in
              (* Exact content: CRLF line endings inside
                 the fence are preserved. *)
              let content =
                String.concat ""
                  (List.map
                     (fun r ->
                       if ends_with ~suffix:"\r\n" r then r
                       else r)
                     body)
              in
              add (Copy_code (fence_language info, content));
              go rest
          | None -> go rest
  in
  go raw_lines;
  List.rev !targets
(* ---- stream collector (markdown_stream.rs) ---- *)
type collector = {
  mutable c_buffer : string;
  mutable c_committed_len : int;
  mutable c_committed_lines : int;
  mutable c_width : int option;
}
let collector_new width =
  { c_buffer = ""; c_committed_len = 0;
    c_committed_lines = 0; c_width = width }
let collector_push c delta = c.c_buffer <- c.c_buffer ^ delta
let collector_clear c =
  c.c_buffer <- "";
  c.c_committed_len <- 0;
  c.c_committed_lines <- 0
let collector_set_width c width = c.c_width <- width
let last_newline_end s =
  let rec go i =
    if i < 0 then None
    else if s.[i] = '\n' then Some (i + 1)
    else go (i - 1)
  in
  go (String.length s - 1)
let collector_commit_source c =
  match last_newline_end c.c_buffer with
  | None -> None
  | Some commit_end ->
      if commit_end <= c.c_committed_len then None
      else
        let start = c.c_committed_len in
        c.c_committed_len <- commit_end;
        Some (start, commit_end)
let collector_committed_source c =
  String.sub c.c_buffer 0 c.c_committed_len
let collector_pending_source c =
  String.sub c.c_buffer c.c_committed_len
    (String.length c.c_buffer - c.c_committed_len)
let collector_finalize_take_source c =
  let out = c.c_buffer in
  let out =
    if out <> "" && not (ends_with ~suffix:"\n" out) then
      out ^ "\n"
    else out
  in
  collector_clear c;
  out
let drop_trailing_blank_count lines =
  let n = List.length lines in
  if n > 0 && trim (List.nth lines (n - 1)).r_text = "" then
    n - 1
  else n
let collector_commit_lines c =
  match last_newline_end c.c_buffer with
  | None -> []
  | Some commit_end ->
      if commit_end <= c.c_committed_len then []
      else
        let source = String.sub c.c_buffer 0 commit_end in
        let rendered = render_markdown_lines source in
        let complete = drop_trailing_blank_count rendered in
        if c.c_committed_lines >= complete then (
          (* Still advance the source boundary so a later
             commit does not re-emit this prefix. *)
          c.c_committed_len <- commit_end;
          [])
        else
          let out =
            List.filteri
              (fun i _ ->
                i >= c.c_committed_lines && i < complete)
              rendered
          in
          c.c_committed_len <- commit_end;
          c.c_committed_lines <- complete;
          out
let collector_finalize_drain c =
  if c.c_buffer = "" then (
    collector_clear c;
    [])
  else
    let source =
      if ends_with ~suffix:"\n" c.c_buffer then c.c_buffer
      else c.c_buffer ^ "\n"
    in
    let rendered = render_markdown_lines source in
    let out =
      if c.c_committed_lines >= List.length rendered then []
      else
        List.filteri
          (fun i _ -> i >= c.c_committed_lines)
          rendered
    in
    collector_clear c;
    out
let simulate_stream deltas finalize =
  let c = collector_new None in
  let out = ref [] in
  List.iter
    (fun d ->
      collector_push c d;
      if contains_sub d "\n" then
        out := !out @ collector_commit_lines c)
    deltas;
  if finalize then out := !out @ collector_finalize_drain c;
  !out
let wrap_rendered lines width =
  List.concat_map
    (fun l ->
      List.map
        (fun t ->
          { r_text = t;
            r_spans = [ (t, l.r_style) ];
            r_style = l.r_style })
        (wrap_plain l.r_text width))
    lines
(* ---- status indicator widget ---- *)
let fmt_elapsed_compact secs =
  if secs < 60 then Printf.sprintf "%ds" secs
  else if secs < 3600 then
    Printf.sprintf "%dm %02ds" (secs / 60) (secs mod 60)
  else
    Printf.sprintf "%dh %02dm %02ds" (secs / 3600)
      (secs mod 3600 / 60) (secs mod 60)
(* Pause-aware timer; times are milliseconds on a
   caller-owned clock so pins are deterministic. *)
type status_timer = {
  mutable t_display_started_at : int option;
  mutable t_elapsed_running_ms : int;
  mutable t_last_resume_at : int;
  mutable t_paused : bool;
}
let timer_new now =
  { t_display_started_at = None; t_elapsed_running_ms = 0;
    t_last_resume_at = now; t_paused = false }
let timer_elapsed_ms t now =
  t.t_elapsed_running_ms
  + if t.t_paused then 0 else max 0 (now - t.t_last_resume_at)
let timer_display_elapsed_ms t now =
  match t.t_display_started_at with
  | Some started -> max 0 (now - started)
  | None -> timer_elapsed_ms t now
let timer_next_tick_delay_ms t now =
  if t.t_paused && t.t_display_started_at = None then None
  else
    let elapsed = timer_display_elapsed_ms t now in
    Some (1000 - (elapsed mod 1000))
let timer_pause_at t now =
  if not t.t_paused then (
    t.t_elapsed_running_ms <-
      t.t_elapsed_running_ms
      + max 0 (now - t.t_last_resume_at);
    t.t_paused <- true)
let timer_resume_at t now =
  if t.t_paused then (
    t.t_last_resume_at <- now;
    t.t_paused <- false)
let timer_reset t now elapsed_ms =
  t.t_elapsed_running_ms <- elapsed_ms;
  t.t_last_resume_at <- now
(* Reset deliberately keeps the pause state: a turn can
   start while a modal is still open. *)
type details_capitalization = Capitalize_first | Preserve_case
type status_widget = {
  mutable w_header : string;
  mutable w_header_started_at : int;
  mutable w_prepared_at : int option;
  mutable w_pending_header : (string * int) option;
  mutable w_details : string option;
  mutable w_details_max_lines : int;
  mutable w_inline_message : string option;
  mutable w_hook_message : string option;
  mutable w_show_interrupt : bool;
  mutable w_interrupt_binding : string option;
  mutable w_animations : bool;
  mutable w_effect_shimmer : bool;
  mutable w_effect_progress : bool;
}
let status_details_default_max_lines = 3
let details_prefix = "  \u{2514} "
let status_new ~animations ~shimmer ~progress now =
  { w_header = "Working"; w_header_started_at = now;
    w_prepared_at = None; w_pending_header = None;
    w_details = None;
    w_details_max_lines = status_details_default_max_lines;
    w_inline_message = None; w_hook_message = None;
    w_show_interrupt = true;
    w_interrupt_binding = Some "esc";
    w_animations = animations;
    w_effect_shimmer = shimmer;
    w_effect_progress = progress }
let capitalize_first s =
  if s = "" then s
  else
    let c = s.[0] in
    if c >= 'a' && c <= 'z' then
      String.make 1 (Char.uppercase_ascii c)
      ^ String.sub s 1 (String.length s - 1)
    else s
let status_update_header w now header =
  (* A repeated summary keeps the shimmer phase; a
     changed summary restarts it. *)
  if w.w_header <> header then w.w_header_started_at <- now;
  w.w_header <- header
let status_update_summary_header w now header =
  (* Reasoning summaries transition at the prepared
     frame: the outgoing heading holds until the fade
     boundary, then the new heading takes over and the
     hook status reflows around it. *)
  w.w_pending_header <- Some (header, now + 100)
let status_prepare_frame w now = w.w_prepared_at <- Some now
let status_effective_header w now =
  match w.w_pending_header with
  | Some (header, due) when now >= due -> header
  | _ -> w.w_header
let status_update_details w details capitalization max_lines =
  w.w_details_max_lines <- max 1 max_lines;
  w.w_details <-
    (match details with
     | None -> None
     | Some d ->
         if d = "" then None
         else
           let trimmed = trim_start d in
           Some
             (match capitalization with
              | Capitalize_first -> capitalize_first trimmed
              | Preserve_case -> trimmed))
let status_update_inline w message =
  w.w_inline_message <-
    (match message with
     | None -> None
     | Some m ->
         let m = trim m in
         if m = "" then None else Some m)
let status_update_hook w message = w.w_hook_message <- message
let contains_rtl_or_arabic_number s =
  List.exists
    (fun g ->
      let cp, _ = decode_utf8 g.g_text 0 in
      (cp >= 0x590 && cp <= 0x5FF)
      || (cp >= 0x600 && cp <= 0x6FF)
      || (cp >= 0x660 && cp <= 0x669)
      || (cp >= 0x6F0 && cp <= 0x6F9))
    (graphemes s)
(* Redraw scheduling: animations off means no timer-only
   redraw; progress or shimmer (on a non-RTL header)
   ticks at 32ms; otherwise the displayed second. *)
let status_redraw_delay_ms w timer now =
  if not w.w_animations then None
  else if
    w.w_effect_progress
    || (w.w_effect_shimmer
        && not (contains_rtl_or_arabic_number w.w_header))
  then Some 32
  else timer_next_tick_delay_ms timer now
let status_shimmer_active w =
  w.w_animations && w.w_effect_shimmer
let status_progress_active w =
  w.w_animations && w.w_effect_progress
(* Header spans: shimmer colours each grapheme; the
   master animations switch disables both effects, and
   shimmer/progress are independent of each other. *)
let status_header_spans w now =
  let header = status_effective_header w now in
  if status_shimmer_active w then
    List.map
      (fun g -> (g.g_text, "rgb(128,128,128)"))
      (graphemes header)
  else [ (header, "default") ]
let wrapped_details_lines w width =
  match w.w_details with
  | None -> []
  | Some details ->
      if width <= 0 then []
      else
        let prefix_w = display_width details_prefix in
        let avail = max 1 (width - prefix_w) in
        let wrapped =
          List.concat_map
            (fun line -> wrap_plain line avail)
            (lines_of details)
        in
        let lines =
          List.mapi
            (fun i l ->
              (if i = 0 then details_prefix
               else String.make prefix_w ' ')
              ^ l)
            wrapped
        in
        if List.length lines > w.w_details_max_lines then
          let kept =
            List.filteri
              (fun i _ -> i < w.w_details_max_lines)
              lines
          in
          List.mapi
            (fun i l ->
              if i = List.length kept - 1 then
                (* Overflow was already established by the
                   dropped lines, so the ellipsis is forced
                   even when this row itself fits. *)
                if display_width l >= width then
                  truncate_with_ellipsis (l ^ "x") width
                else l ^ "\u{2026}"
              else l)
            kept
        else lines
(* Status lines at [width]: heading, elapsed/interrupt
   segment (dropping the timer first, then compacting
   the hint, keeping the whole heading when it just
   fits), inline context, hook activity (inline when it
   fits in full, otherwise its own line so it never
   displaces controls or details), then details. *)
let status_lines w timer now width =
  let elapsed =
    fmt_elapsed_compact
      (timer_display_elapsed_ms timer now / 1000)
  in
  let bullet =
    if status_progress_active w then "\u{2022} " else ""
  in
  let header = status_effective_header w now in
  let label = bullet ^ header in
  let binding =
    if w.w_show_interrupt then w.w_interrupt_binding
    else None
  in
  let head =
    match binding with
    | None -> label ^ " (" ^ elapsed ^ ")"
    | Some key ->
        let prefix = "(" ^ elapsed ^ " \u{2022} " in
        let full =
          prefix ^ key ^ " to interrupt)"
        in
        let label_w = display_width label + 1 in
        let key_w = display_width key in
        let short_w = key_w + display_width "(: stop)" in
        if
          label_w + display_width full <= width
          || width < short_w
        then label ^ " " ^ full
        else
          let compact_w =
            key_w + display_width "( to stop)"
          in
          let suffix, hint_w =
            if
              compact_w > width
              || (label_w + compact_w > width
                  && label_w + short_w <= width)
            then (": stop)", short_w)
            else (" to stop)", compact_w)
          in
          let kept =
            truncate_with_ellipsis label
              (max 0 (width - hint_w - 1))
          in
          if kept = "" then "(" ^ key ^ suffix
          else kept ^ " (" ^ key ^ suffix
  in
  let head =
    match w.w_inline_message with
    | Some message when display_width head < width ->
        head ^ " \u{00b7} " ^ message
    | _ -> head
  in
  let head, hook_overflow =
    match w.w_hook_message with
    | None -> (head, [])
    | Some message ->
        if
          display_width head + display_width " \u{00b7} "
          + display_width message
          <= width
        then (head ^ " \u{00b7} " ^ message, [])
        else
          ( head,
            [ truncate_with_ellipsis
                (details_prefix ^ message) width ] )
  in
  truncate_with_ellipsis head width
  :: hook_overflow
  @ wrapped_details_lines w width
let status_desired_height w timer now width =
  List.length (status_lines w timer now width)
(* ---- transcript text layout ---- *)
type link_kind = Web_link | File_link
type logical_line = {
  ll_source : string;
  ll_gutter : int;
  ll_subsequent_gutter : int;
  ll_right_aligned : bool;
  ll_hard_wrap : bool;
  ll_links : (int * int * string * link_kind) list;
  ll_styles : (int * int * string) list;
}
let logical_line ?(gutter = 0) ?subsequent_gutter
    ?(right_aligned = false) ?(hard_wrap = false)
    ?(links = []) ?(styles = []) source =
  { ll_source = source; ll_gutter = gutter;
    ll_subsequent_gutter =
      Option.value subsequent_gutter ~default:gutter;
    ll_right_aligned = right_aligned;
    ll_hard_wrap = hard_wrap; ll_links = links;
    ll_styles = styles }
type layout_cell = {
  cell_offset : int;
  cell_text : string;
  cell_width : int;
  cell_col : int;
}
type layout_row = {
  row_line : int;
  row_segment_start : int;
  row_segment_end : int;
  row_cells : layout_cell list;
  row_gutter : int;
  row_synthetic : bool;
}
type text_layout = {
  layout_width : int;
  layout_lines : logical_line list;
  layout_rows : layout_row list;
  layout_text : string;
  layout_line_starts : int list;
  layout_synthetic_rows : int;
}
let wrap_logical_line width line_index line =
  if line.ll_source = "" then
    [ { row_line = line_index; row_segment_start = 0;
        row_segment_end = 0; row_cells = [];
        row_gutter = line.ll_gutter; row_synthetic = false } ]
  else if line.ll_right_aligned then
    let gutter =
      max 0 (width - display_width line.ll_source)
    in
    let cells =
      let col = ref gutter in
      List.map
        (fun g ->
          let c =
            { cell_offset = g.g_offset; cell_text = g.g_text;
              cell_width = g.g_width; cell_col = !col }
          in
          col := !col + g.g_width;
          c)
        (graphemes line.ll_source)
    in
    [ { row_line = line_index; row_segment_start = 0;
        row_segment_end = String.length line.ll_source;
        row_cells = cells; row_gutter = gutter;
        row_synthetic = false } ]
  else
    let gs = graphemes line.ll_source in
    let gutter_of row_idx =
      if row_idx = 0 then line.ll_gutter
      else line.ll_subsequent_gutter
    in
    let word_width_from gs =
      let rec go acc = function
        | g :: rest
          when g.g_text <> " " && g.g_text <> "\t" ->
            go (acc + g.g_width) rest
        | _ -> acc
      in
      go 0 gs
    in
    let rec build rows row_idx cells_rev col = function
      | [] ->
          let row =
            make_row row_idx (List.rev cells_rev)
          in
          List.rev (row :: rows)
      | g :: rest ->
          let remaining = width - col in
          if g.g_text = "\t" then
            let tab_w = 8 - (col mod 8) in
            if tab_w > remaining then
              (* The tab fills the rest of the row and
                 stays selectable there. *)
              let cell =
                { cell_offset = g.g_offset;
                  cell_text = g.g_text;
                  cell_width = max 1 remaining;
                  cell_col = col }
              in
              let row =
                make_row row_idx
                  (List.rev (cell :: cells_rev))
              in
              if rest = [] then List.rev (row :: rows)
              else
                build (row :: rows) (row_idx + 1) []
                  (gutter_of (row_idx + 1)) rest
            else
              let cell =
                { cell_offset = g.g_offset;
                  cell_text = g.g_text; cell_width = tab_w;
                  cell_col = col }
              in
              build rows row_idx (cell :: cells_rev)
                (col + tab_w) rest
          else if g.g_text = " " then
            if remaining <= 0 then
              (* Wrap space: not painted, not copied as a
                 hard newline. *)
              let row =
                make_row row_idx (List.rev cells_rev)
              in
              build (row :: rows) (row_idx + 1) []
                (gutter_of (row_idx + 1)) rest
            else
              let cell =
                { cell_offset = g.g_offset;
                  cell_text = g.g_text; cell_width = 1;
                  cell_col = col }
              in
              build rows row_idx (cell :: cells_rev)
                (col + 1) rest
          else
            let at_word_start =
              match cells_rev with
              | [] -> true
              | prev :: _ ->
                  prev.cell_text = " "
                  || prev.cell_text = "\t"
            in
            if
              (not line.ll_hard_wrap) && at_word_start
              && cells_rev <> []
              && List.exists
                   (fun c ->
                     c.cell_text <> " "
                     && c.cell_text <> "\t")
                   cells_rev
              && word_width_from (g :: rest) > remaining
            then
              let row =
                make_row row_idx (List.rev cells_rev)
              in
              build (row :: rows) (row_idx + 1) []
                (gutter_of (row_idx + 1)) (g :: rest)
            else if
              g.g_width > remaining && cells_rev <> []
            then
              let row =
                make_row row_idx (List.rev cells_rev)
              in
              build (row :: rows) (row_idx + 1) []
                (gutter_of (row_idx + 1)) (g :: rest)
            else
              let w =
                if g.g_width > remaining then
                  max 1 remaining
                else g.g_width
              in
              let cell =
                { cell_offset = g.g_offset;
                  cell_text = g.g_text; cell_width = w;
                  cell_col = col }
              in
              build rows row_idx (cell :: cells_rev)
                (col + w) rest
    and make_row row_idx cells =
      let segment_start, segment_end =
        match cells with
        | [] -> (0, 0)
        | first :: _ ->
            let last =
              List.nth cells (List.length cells - 1)
            in
            ( first.cell_offset,
              last.cell_offset
              + String.length last.cell_text )
      in
      { row_line = row_idx_line row_idx;
        row_segment_start = segment_start;
        row_segment_end = segment_end; row_cells = cells;
        row_gutter = gutter_of row_idx;
        row_synthetic = false }
    and row_idx_line _ = line_index in
    build [] 0 [] line.ll_gutter gs
let make_layout ?(synthetic_rows = 0) lines width =
  let width = max 1 width in
  let rows =
    List.concat
      (List.mapi
         (fun i line -> wrap_logical_line width i line)
         lines)
  in
  let synthetic =
    List.init synthetic_rows (fun _ ->
        { row_line = 0; row_segment_start = 0;
          row_segment_end = 0; row_cells = [];
          row_gutter = 0; row_synthetic = true })
  in
  let text =
    String.concat "\n"
      (List.map (fun l -> l.ll_source) lines)
  in
  let starts =
    let rec go acc pos = function
      | [] -> List.rev acc
      | l :: ls ->
          go (pos :: acc)
            (pos + String.length l.ll_source + 1)
            ls
    in
    go [] 0 lines
  in
  { layout_width = width; layout_lines = lines;
    layout_rows = synthetic @ rows; layout_text = text;
    layout_line_starts = starts;
    layout_synthetic_rows = synthetic_rows }
let layout_text l = l.layout_text
let layout_row_count l = List.length l.layout_rows
let line_start l i =
  match List.nth_opt l.layout_line_starts i with
  | Some s -> s
  | None -> String.length l.layout_text
let layout_position_at l row col =
  match List.nth_opt l.layout_rows row with
  | None -> String.length l.layout_text
  | Some r ->
      if r.row_synthetic then line_start l r.row_line
      else if col < r.row_gutter then
        line_start l r.row_line + r.row_segment_start
      else
        let rec find = function
          | [] ->
              line_start l r.row_line + r.row_segment_end
          | c :: rest ->
              if col < c.cell_col + c.cell_width then
                line_start l r.row_line + c.cell_offset
              else find rest
        in
        find r.row_cells
let layout_row_for_offset l offset =
  let rec find idx = function
    | [] -> max 0 (List.length l.layout_rows - 1)
    | r :: rest ->
        let start = line_start l r.row_line in
        if
          (not r.row_synthetic)
          && offset >= start + r.row_segment_start
          && offset < start + r.row_segment_end
        then idx
        else if
          (not r.row_synthetic)
          && offset = start + r.row_segment_end
          && (match rest with
              | next :: _ ->
                  next.row_line <> r.row_line
                  || offset
                     < line_start l next.row_line
                       + next.row_segment_start
              | [] -> true)
        then idx
        else find (idx + 1) rest
  in
  find 0 l.layout_rows
let layout_column_for_offset l offset =
  let row_idx = layout_row_for_offset l offset in
  match List.nth_opt l.layout_rows row_idx with
  | None -> 0
  | Some r ->
      let local = offset - line_start l r.row_line in
      let rec find = function
        | [] ->
            (match List.rev r.row_cells with
             | last :: _ -> last.cell_col + last.cell_width
             | [] -> r.row_gutter)
        | c :: rest ->
            if local = c.cell_offset then c.cell_col
            else if
              local > c.cell_offset
              && local
                 < c.cell_offset + String.length c.cell_text
            then c.cell_col
            else find rest
      in
      find r.row_cells
let layout_painted_width r =
  List.fold_left
    (fun acc c -> max acc (c.cell_col + c.cell_width))
    r.row_gutter r.row_cells
let layout_link_at l row col ~documents =
  match List.nth_opt l.layout_rows row with
  | None -> None
  | Some r ->
      if
        r.row_synthetic || col < r.row_gutter
        || col >= layout_painted_width r
      then None
      else
        let local =
          layout_position_at l row col
          - line_start l r.row_line
        in
        let cell_end =
          match
            List.find_opt
              (fun c ->
                col >= c.cell_col
                && col < c.cell_col + c.cell_width)
              r.row_cells
          with
          | Some c ->
              c.cell_offset + String.length c.cell_text
          | None -> local + 1
        in
        let line = List.nth l.layout_lines r.row_line in
        List.find_map
          (fun (s, e, dest, kind) ->
            if local < e && cell_end > s then
              match kind with
              | Web_link -> Some dest
              | File_link ->
                  if documents then Some dest else None
            else None)
          line.ll_links
let layout_document_links l =
  List.concat
    (List.mapi
       (fun i line ->
         List.map
           (fun (s, e, dest, _kind) ->
             ((line_start l i + s, line_start l i + e), dest))
           line.ll_links)
       l.layout_lines)
let layout_rewrap l width =
  make_layout ~synthetic_rows:l.layout_synthetic_rows
    l.layout_lines width
let layout_visible_plaintext l start height =
  let visible =
    List.filteri
      (fun i r ->
        i >= start && i < start + height
        && not r.row_synthetic)
      l.layout_rows
  in
  (* Group visible row segments by logical line; a wrap
     gap becomes one space, hard lines stay separate.
     Unseen source beyond the visible rows is excluded. *)
  let groups =
    List.fold_left
      (fun acc r ->
        match acc with
        | (line_idx, segs) :: rest when line_idx = r.row_line ->
            (line_idx, segs @ [ r ]) :: rest
        | _ -> (r.row_line, [ r ]) :: acc)
      [] visible
    |> List.rev
  in
  let lines =
    List.map
      (fun (line_idx, segs) ->
        let source_line =
          List.nth l.layout_lines line_idx
        in
        let text =
          let rec join acc prev_end = function
            | [] -> acc
            | r :: rs ->
                let seg =
                  let raw =
                    String.sub source_line.ll_source
                      r.row_segment_start
                      (r.row_segment_end
                       - r.row_segment_start)
                  in
                  let rec rstrip i =
                    if i > 0 && raw.[i - 1] = ' ' then
                      rstrip (i - 1)
                    else String.sub raw 0 i
                  in
                  rstrip (String.length raw)
                in
                let sep =
                  match prev_end with
                  | Some e when r.row_segment_start > e ->
                      " "
                  | _ -> ""
                in
                join (acc ^ sep ^ seg)
                  (Some r.row_segment_end) rs
          in
          join "" None segs
        in
        let gutter =
          match segs with r :: _ -> r.row_gutter | [] -> 0
        in
        logical_line ~gutter text)
      groups
  in
  make_layout lines l.layout_width
let layout_highlight_columns l (range_start, range_end) =
  List.concat
    (List.mapi
       (fun row_idx r ->
         List.concat_map
           (fun c ->
             let offset =
               line_start l r.row_line + c.cell_offset
             in
             if offset >= range_start && offset < range_end
             then
               List.init c.cell_width (fun k ->
                   (c.cell_col + k, row_idx))
             else [])
           r.row_cells)
       l.layout_rows)
let layout_highlight_selection_newlines l ranges =
  List.concat_map
    (fun (range_start, range_end) ->
      List.concat
        (List.mapi
           (fun line_idx line ->
             let newline_offset =
               line_start l line_idx
               + String.length line.ll_source
             in
             if
               line.ll_source = ""
               || newline_offset < range_start
               || newline_offset >= range_end
             then []
             else
               let rows =
                 List.filteri
                   (fun _ r ->
                     r.row_line = line_idx
                     && not r.row_synthetic)
                   l.layout_rows
               in
               match List.rev rows with
               | [] -> []
               | last :: _ ->
                   let seg =
                     String.sub line.ll_source
                       last.row_segment_start
                       (last.row_segment_end
                        - last.row_segment_start)
                   in
                   let has_text =
                     List.exists
                       (fun c ->
                         c.cell_text <> " "
                         && c.cell_text <> "\t")
                       last.row_cells
                   in
                   if
                     has_text
                     && ends_with ~suffix:" " seg
                     && layout_painted_width last
                        < l.layout_width
                   then
                     let trimmed_col =
                       List.fold_left
                         (fun acc c ->
                           if c.cell_text = " " then acc
                           else
                             max acc
                               (c.cell_col + c.cell_width))
                         last.row_gutter last.row_cells
                     in
                     let row_idx =
                       layout_row_for_offset l
                         (line_start l line_idx
                          + last.row_segment_start)
                     in
                     [ (trimmed_col, row_idx) ]
                   else [])
           l.layout_lines))
    ranges
let layout_cell_symbol l row col =
  match List.nth_opt l.layout_rows row with
  | None -> " "
  | Some r -> (
      match
        List.find_opt
          (fun c ->
            col >= c.cell_col
            && col < c.cell_col + c.cell_width)
          r.row_cells
      with
      | None -> " "
      | Some c ->
          if col > c.cell_col then " "
          else if c.cell_text = "\t" then " "
          else
            let line =
              List.nth l.layout_lines r.row_line
            in
            let dest =
              List.find_map
                (fun (s, e, dest, kind) ->
                  if
                    c.cell_offset >= s && c.cell_offset < e
                    && kind = Web_link
                  then Some dest
                  else None)
                line.ll_links
            in
            (match dest with
             | Some d ->
                 "\027]8;;" ^ d ^ "\007" ^ c.cell_text
                 ^ "\027]8;;\007"
             | None -> c.cell_text))
let layout_cell_style l row col =
  match List.nth_opt l.layout_rows row with
  | None -> "default"
  | Some r -> (
      match
        List.find_opt
          (fun c ->
            col >= c.cell_col
            && col < c.cell_col + c.cell_width)
          r.row_cells
      with
      | None -> "default"
      | Some c ->
          let line = List.nth l.layout_lines r.row_line in
          Option.value
            (List.find_map
               (fun (s, e, style) ->
                 if c.cell_offset >= s && c.cell_offset < e
                 then Some style
                 else None)
               line.ll_styles)
            ~default:"default")
let layout_row_text l row =
  match List.nth_opt l.layout_rows row with
  | None -> ""
  | Some r ->
      let buf = Buffer.create l.layout_width in
      Buffer.add_string buf (String.make r.row_gutter ' ');
      List.iter
        (fun c ->
          if c.cell_text = "\t" then
            Buffer.add_string buf
              (String.make c.cell_width ' ')
          else Buffer.add_string buf c.cell_text)
        r.row_cells;
      Buffer.contents buf
(* Selection units over layout text. *)
let selection_line_range text offset =
  let n = String.length text in
  let offset = max 0 (min offset n) in
  let rec back i =
    if i <= 0 then 0
    else if text.[i - 1] = '\n' then i
    else back (i - 1)
  in
  let rec fwd i =
    if i >= n then n
    else if text.[i] = '\n' then i + 1
    else fwd (i + 1)
  in
  (back offset, fwd offset)
let selection_word_range text offset =
  let gs = graphemes text in
  match
    List.find_opt
      (fun g ->
        offset >= g.g_offset
        && offset < g.g_offset + String.length g.g_text)
      gs
  with
  | None -> (offset, offset)
  | Some g ->
      (g.g_offset, g.g_offset + String.length g.g_text)
(* ---- markdown links, find cues, RTL paint ---- *)
let parse_markdown_links source =
  let n = String.length source in
  let rec go i acc =
    if i >= n then List.rev acc
    else if source.[i] = '[' then
      match
        ( try Some (String.index_from source i ']')
          with Not_found -> None )
      with
      | Some j when j + 1 < n && source.[j + 1] = '(' -> (
          match
            ( try Some (String.index_from source (j + 2) ')')
              with Not_found -> None )
          with
          | Some k ->
              let label =
                strip_inline
                  (String.sub source (i + 1) (j - i - 1))
              in
              let dest =
                String.sub source (j + 2) (k - j - 2)
              in
              let kind =
                if
                  starts_with ~prefix:"http://" dest
                  || starts_with ~prefix:"https://" dest
                then Web_link
                else File_link
              in
              go (k + 1) ((label, dest, kind) :: acc)
          | None -> go (i + 1) acc)
      | _ -> go (i + 1) acc
    else go (i + 1) acc
  in
  go 0 []

(* Layout of rendered markdown with link ranges located
   in the rendered text, in occurrence order. *)
let markdown_document_layout source width =
  let rendered = render_markdown_lines source in
  let texts = rendered_texts rendered in
  let joined = String.concat "\n" texts in
  let links = parse_markdown_links source in
  let ranges =
    let search_from = ref 0 in
    List.filter_map
      (fun (label, dest, kind) ->
        let rec find i =
          if i + String.length label > String.length joined
          then None
          else if
            String.sub joined i (String.length label) = label
          then Some i
          else find (i + 1)
        in
        match find !search_from with
        | None -> None
        | Some i ->
            search_from := i + String.length label;
            Some (i, i + String.length label, dest, kind))
      links
  in
  let starts =
    let rec go acc pos = function
      | [] -> List.rev acc
      | t :: ts -> go (pos :: acc) (pos + String.length t + 1) ts
    in
    go [] 0 texts
  in
  let lines =
    List.mapi
      (fun i text ->
        let start = List.nth starts i in
        let local =
          List.filter_map
            (fun (s, e, dest, kind) ->
              if s >= start && e <= start + String.length text
              then Some (s - start, e - start, dest, kind)
              else None)
            ranges
        in
        logical_line ~links:local text)
      texts
  in
  make_layout lines width

(* File targets are terminal-interactive only with a
   workspace cwd and a destination inside it. *)
let terminal_destination dest cwd =
  match cwd with
  | None -> None
  | Some _ ->
      if
        starts_with ~prefix:"../" dest
        || contains_sub dest "/../"
      then None
      else Some dest

let wrap_prefixed text width first_prefix later_prefix =
  let avail_first = width - display_width first_prefix in
  let avail_later = width - display_width later_prefix in
  let words =
    List.filter (fun w -> w <> "") (String.split_on_char ' ' text)
  in
  let rec go rows cur avail = function
    | [] -> List.rev (cur :: rows)
    | word :: rest ->
        if cur = "" then go rows word avail rest
        else if
          display_width cur + 1 + display_width word <= avail
        then go rows (cur ^ " " ^ word) avail rest
        else go (cur :: rows) "" avail_later (word :: rest)
  in
  let bodies = go [] "" avail_first words in
  List.mapi
    (fun i body ->
      (if i = 0 then first_prefix else later_prefix) ^ body)
    bodies

(* Find highlight over an all-emphasis heading: the
   original cue is reversed+underlined, the find hit is
   reversed only, and the next cell is untouched. *)
let find_cues () = ("reversed+underlined", "reversed")

let is_rtl_codepoint cp =
  (cp >= 0x590 && cp <= 0x5FF)
  || (cp >= 0x600 && cp <= 0x6FF)
  || (cp >= 0xFB1D && cp <= 0xFDFF)
  || (cp >= 0xFE70 && cp <= 0xFEFF)

let token_has_rtl token =
  List.exists
    (fun g ->
      let cp, _ = decode_utf8 g.g_text 0 in
      is_rtl_codepoint cp)
    (graphemes token)

let reverse_graphemes s =
  String.concat ""
    (List.rev_map (fun g -> g.g_text) (graphemes s))

(* Bidi paint must never reorder shell command
   boundaries: bidi controls, shell operators and
   expansions keep the logical order verbatim. *)
let rtl_paint_command command =
  let dangerous =
    List.exists
      (fun g ->
        let cp, _ = decode_utf8 g.g_text 0 in
        (cp >= 0x2066 && cp <= 0x2069)
        || cp = 0x200F || cp = 0x200E || cp = 0x70F)
      (graphemes command)
    || contains_sub command ";"
    || contains_sub command "$"
    || contains_sub command " #"
    || contains_sub command " & "
    || starts_with ~prefix:"#" (trim command)
  in
  if dangerous then command
  else
    String.concat " "
      (List.map
         (fun token ->
           if
             token_has_rtl token
             && not (contains_sub token "://")
           then reverse_graphemes token
           else token)
         (String.split_on_char ' ' command))

let rtl_markdown_rows source width =
  (* Inline code (notably hex colours) keeps logical
     order; only the backticks are removed. *)
  wrap_plain (strip_inline source) width
