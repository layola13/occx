(* Production state for the tui support round 7 line E
   cluster (2026-12-27): markdown_render core wrap /
   table metrics, render highlight guards and theme
   registry, live_wrap row building.  Semantic 1:1
   decision surfaces transcribed from upstream
   markdown_render.rs, render/highlight.rs and
   live_wrap.rs; live loops do not yet delegate here
   (registered unwired gap, live-wired 0).
   Fail-open first: code blocks and long URL-like
   tokens are never split, non-web and code-contained
   links never gain web annotations, oversized or
   unknown-language highlight input falls back to
   plain text, invalid custom themes are excluded
   and warned about, never silently accepted. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p)
       (String.length p)
     = p

let trim = String.trim

let split_lines s =
  (* Rust str::lines: no phantom line for a trailing
     newline, CR stripped from CRLF endings. *)
  if s = "" then []
  else
    let parts = String.split_on_char '\n' s in
    let parts =
      if ends_with s "\n" then
        match List.rev parts with _ :: r -> List.rev r | [] -> []
      else parts
    in
    List.map
      (fun l ->
        if ends_with l "\r" then String.sub l 0 (String.length l - 1)
        else l)
      parts

(* ---- UTF-8 / display width ---- *)

let decode s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) ((b, String.sub s i 1) :: acc)
      else if b >= 0xF0 && i + 3 < n then
        let cp =
          ((b land 0x07) lsl 18)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
          lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
          lor (Char.code s.[i + 3] land 0x3F)
        in
        go (i + 4) ((cp, String.sub s i 4) :: acc)
      else if b >= 0xE0 && i + 2 < n then
        let cp =
          ((b land 0x0F) lsl 12)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
          lor (Char.code s.[i + 2] land 0x3F)
        in
        go (i + 3) ((cp, String.sub s i 3) :: acc)
      else if b >= 0xC0 && i + 1 < n then
        let cp =
          ((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F)
        in
        go (i + 2) ((cp, String.sub s i 2) :: acc)
      else go (i + 1) ((b, String.sub s i 1) :: acc)
  in
  go 0 []

let cp_width cp =
  if cp = 0 then 0
  else if cp < 0x20 || (cp >= 0x7F && cp < 0xA0) then 0
  else if cp >= 0x300 && cp <= 0x36F then 0 (* combining *)
  else if cp = 0x200D || cp = 0xFE0F then 0
  else if
    (cp >= 0x1100 && cp <= 0x115F)
    || (cp >= 0x2E80 && cp <= 0xA4CF)
    || (cp >= 0xAC00 && cp <= 0xD7A3)
    || (cp >= 0xF900 && cp <= 0xFAFF)
    || (cp >= 0xFE30 && cp <= 0xFE6F)
    || (cp >= 0xFF00 && cp <= 0xFF60)
    || (cp >= 0x1F300 && cp <= 0x1FAFF)
    || (cp >= 0x20000 && cp <= 0x3FFFD)
  then 2
  else 1

let display_width s =
  List.fold_left (fun a (cp, _) -> a + cp_width cp) 0 (decode s)

(* Grapheme-ish clusters: a base plus combining marks,
   ZWJ sequences and halfwidth sound marks (U+FF9E /
   U+FF9F), which stay with their grapheme. *)
let clusters s =
  let is_attach cp =
    (cp >= 0x300 && cp <= 0x36F)
    || cp = 0x200D || cp = 0xFE0F || cp = 0xFF9E || cp = 0xFF9F
  in
  let rec go prev_zwj acc = function
    | [] -> List.rev acc
    | (cp, text) :: rest ->
        if (is_attach cp || prev_zwj) && acc <> [] then
          match acc with
          | head :: tail -> go (cp = 0x200D) ((head ^ text) :: tail) rest
          | [] -> go false [ text ] rest
        else go (cp = 0x200D) (text :: acc) rest
  in
  go false [] (decode s)

(* ---- word wrap (markdown_render) ---- *)

let words s =
  String.split_on_char ' ' s |> List.filter (fun w -> w <> "")

(* Greedy wrap; a single token wider than the width is
   never split (URL-like tokens, code). *)
let wrap_words ~first_prefix ~rest_prefix ~width text =
  let avail prefix = max 1 (width - display_width prefix) in
  let rec build prefix cur cur_w = function
    | [] -> [ prefix ^ String.concat " " (List.rev cur) ]
    | w :: rest ->
        let ww = display_width w in
        if cur = [] then build prefix [ w ] ww rest
        else if cur_w + 1 + ww <= avail prefix then
          build prefix (w :: cur) (cur_w + 1 + ww) rest
        else
          (prefix ^ String.concat " " (List.rev cur))
          :: build rest_prefix [ w ] ww rest
  in
  match words text with
  | [] -> [ first_prefix ]
  | ws -> build first_prefix [] 0 ws

let strip_strong s =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      if i + 1 < String.length s && s.[i] = '*' && s.[i + 1] = '*'
      then go (i + 2)
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* Blockquote styled spans: (text, is_strong). *)
let blockquote_spans text =
  let parts = ref [] in
  let cur = Buffer.create 16 in
  let strong = ref false in
  let flush () =
    if Buffer.length cur > 0 then (
      parts := (Buffer.contents cur, !strong) :: !parts;
      Buffer.clear cur)
  in
  let rec go i =
    if i < String.length text then
      if i + 1 < String.length text && text.[i] = '*'
         && text.[i + 1] = '*'
      then (
        flush ();
        strong := not !strong;
        go (i + 2))
      else (
        Buffer.add_char cur text.[i];
        go (i + 1))
  in
  go 0;
  flush ();
  List.rev !parts

let is_fence line =
  let t = trim line in
  starts_with t "```"

let fence_info line =
  let t = trim line in
  let rec drop i =
    if i < String.length t && t.[i] = '`' then drop (i + 1) else i
  in
  let i = drop 0 in
  trim (String.sub t i (String.length t - i))

(* Language is the first token of the info string,
   split on comma or whitespace (rust,no_run /
   rust title=demo both highlight as rust). *)
let fence_language line =
  let info = fence_info line in
  let stop =
    let rec go i =
      if i >= String.length info then i
      else if info.[i] = ',' || info.[i] = ' ' || info.[i] = '\t'
      then i
      else go (i + 1)
    in
    go 0
  in
  String.sub info 0 stop

let ordered_marker line =
  (* "1. text" -> Some ("1. ", "text") *)
  let n = String.length line in
  let rec digits i =
    if i < n && line.[i] >= '0' && line.[i] <= '9' then digits (i + 1)
    else i
  in
  let i = digits 0 in
  if i > 0 && i + 1 < n && line.[i] = '.' && line.[i + 1] = ' ' then
    Some
      ( String.sub line 0 (i + 2),
        String.sub line (i + 2) (n - i - 2) )
  else None

let leading_spaces s =
  let rec go i =
    if i < String.length s && s.[i] = ' ' then go (i + 1) else i
  in
  go 0

(* Render the markdown subset this cluster pins:
   paragraphs, bullet/ordered/nested lists,
   blockquotes (incl. inside lists), fenced code
   (never wrapped, CRLF-safe). *)
let render_markdown_lines ~width markdown =
  let lines = split_lines markdown in
  let rec go in_code acc = function
    | [] -> List.rev acc
    | line :: rest ->
        if is_fence line then go (not in_code) acc rest
        else if in_code then go true (line :: acc) rest
        else if trim line = "" then go false acc rest
        else
          let indent = leading_spaces line in
          let body =
            String.sub line indent (String.length line - indent)
          in
          let rendered =
            if starts_with body "> " then
              let text =
                strip_strong
                  (String.sub body 2 (String.length body - 2))
              in
              let prefix = String.make indent ' ' ^ "> " in
              wrap_words ~first_prefix:prefix ~rest_prefix:prefix
                ~width text
            else if starts_with body "- " then
              let text =
                strip_strong
                  (String.sub body 2 (String.length body - 2))
              in
              let rendered_indent = indent * 2 in
              let first = String.make rendered_indent ' ' ^ "• " in
              let rest_p = String.make (rendered_indent + 2) ' ' in
              wrap_words ~first_prefix:first ~rest_prefix:rest_p
                ~width text
            else
              match ordered_marker body with
              | Some (marker, text) ->
                  let first = String.make indent ' ' ^ marker in
                  let rest_p =
                    String.make (indent + String.length marker) ' '
                  in
                  wrap_words ~first_prefix:first ~rest_prefix:rest_p
                    ~width (strip_strong text)
              | None ->
                  wrap_words ~first_prefix:"" ~rest_prefix:"" ~width
                    (strip_strong body)
          in
          go false (List.rev_append rendered acc) rest
  in
  go false [] lines

(* ---- table cells / metrics / spillover ---- *)

let wrap_cell_segments ~width segments =
  List.concat_map
    (fun seg ->
      if seg = "" then [ "" ]
      else wrap_words ~first_prefix:"" ~rest_prefix:"" ~width seg)
    segments

(* Blank continuations never repeat the first cell:
   each column contributes its wrapped lines once,
   shorter columns pad with blanks. *)
let render_table_row_text ~widths cells =
  let wrapped =
    List.map2 (fun w segs -> wrap_cell_segments ~width:w segs)
      widths cells
  in
  let height =
    List.fold_left (fun a l -> max a (List.length l)) 1 wrapped
  in
  List.init height (fun row ->
      wrapped
      |> List.map (fun lines ->
             match List.nth_opt lines row with
             | Some l -> l
             | None -> "")
      |> String.concat " | ")

type column_kind = Token_heavy | Narrative | Compact

type column_metrics = {
  max_width : int;
  header_token_width : int;
  body_token_width : int;
  kind : column_kind;
}

let longest_token_width text =
  words text
  |> List.fold_left (fun a w -> max a (display_width w)) 0

let cell_display_width segments =
  List.fold_left (fun a s -> max a (display_width s)) 0 segments

let collect_column_metrics ~header ~rows =
  let column_count = List.length header in
  List.init column_count (fun col ->
      let header_plain = List.nth header col in
      let header_token_width = longest_token_width header_plain in
      let max_width = ref (display_width header_plain) in
      let body_token_width = ref 0 in
      let body_token_count = ref 0 in
      let long_count = ref 0 in
      let total_words = ref 0 in
      let total_cells = ref 0 in
      let total_cell_width = ref 0 in
      List.iter
        (fun row ->
          let plain = List.nth row col in
          max_width := max !max_width (display_width plain);
          let wc = ref 0 in
          List.iter
            (fun tok ->
              let tw = display_width tok in
              body_token_width := max !body_token_width tw;
              if tw >= 20 then incr long_count;
              incr wc)
            (words plain);
          if !wc > 0 then (
            body_token_count := !body_token_count + !wc;
            total_words := !total_words + !wc;
            incr total_cells;
            total_cell_width :=
              !total_cell_width + display_width plain))
        rows;
      let avg_words =
        if !total_cells = 0 then
          float_of_int (List.length (words header_plain))
        else float_of_int !total_words /. float_of_int !total_cells
      in
      let avg_width =
        if !total_cells = 0 then
          float_of_int (display_width header_plain)
        else
          float_of_int !total_cell_width
          /. float_of_int !total_cells
      in
      let kind =
        if
          !long_count > 0
          && !long_count >= !body_token_count - !long_count
        then Token_heavy
        else if avg_words >= 4.0 || avg_width >= 28.0 then Narrative
        else Compact
      in
      {
        max_width = !max_width;
        header_token_width;
        body_token_width = !body_token_width;
        kind;
      })

let preferred_column_floor metrics ~min_column_width =
  let token_target =
    match metrics.kind with
    | Narrative | Token_heavy -> 16
    | Compact ->
        max metrics.header_token_width
          (min metrics.body_token_width 16)
  in
  min (max token_target min_column_width) metrics.max_width

(* Bulk shrink, transcribed: priority TokenHeavy >
   Narrative > Compact; within a kind, balance slack
   above floors (same result as one cell at a time). *)
let shrink_columns ~widths ~floors ~kinds ~amount =
  let widths = Array.of_list widths in
  let floors = Array.of_list floors in
  let kinds = Array.of_list kinds in
  let amount = ref amount in
  List.iter
    (fun kind ->
      if !amount > 0 then (
        let slack i = max 0 (widths.(i) - floors.(i)) in
        let idxs =
          List.filter
            (fun i -> kinds.(i) = kind)
            (List.init (Array.length widths) Fun.id)
        in
        let slack_total =
          List.fold_left (fun a i -> a + slack i) 0 idxs
        in
        let to_remove = min !amount slack_total in
        if to_remove > 0 then (
          let high0 =
            List.fold_left (fun a i -> max a (slack i)) 0 idxs
          in
          let rec bisect low high =
            if low >= high then low
            else
              let cap = low + ((high - low) / 2) in
              let removed =
                List.fold_left
                  (fun a i -> a + max 0 (slack i - cap))
                  0 idxs
              in
              if removed > to_remove then bisect (cap + 1) high
              else bisect low cap
          in
          let cap = bisect 0 high0 in
          let removed = ref 0 in
          List.iter
            (fun i ->
              let reduction = max 0 (slack i - cap) in
              widths.(i) <- widths.(i) - reduction;
              removed := !removed + reduction)
            idxs;
          let remainder = ref (to_remove - !removed) in
          List.iter
            (fun i ->
              if !remainder > 0 && slack i = cap then (
                widths.(i) <- widths.(i) - 1;
                decr remainder))
            idxs;
          amount := !amount - to_remove)))
    [ Token_heavy; Narrative; Compact ];
  (Array.to_list widths, !amount)

let compute_column_widths ~metrics ~available_width =
  let min_column_width = 3 in
  let widths =
    List.map (fun m -> max m.max_width min_column_width) metrics
  in
  match available_width with
  | None -> Some widths
  | Some max_width ->
      if max_width < List.length metrics * min_column_width then None
      else
        let kinds = List.map (fun m -> m.kind) metrics in
        let floors0 =
          List.map
            (fun m -> preferred_column_floor m ~min_column_width)
            metrics
        in
        let floor_total = List.fold_left ( + ) 0 floors0 in
        let floors =
          if floor_total > max_width then
            fst
              (shrink_columns ~widths:floors0
                 ~floors:
                   (List.map (fun _ -> min_column_width) metrics)
                 ~kinds ~amount:(floor_total - max_width))
          else floors0
        in
        let total = List.fold_left ( + ) 0 widths in
        if total > max_width then
          let widths', remaining =
            shrink_columns ~widths ~floors ~kinds
              ~amount:(total - max_width)
          in
          if remaining > 0 then None else Some widths'
        else Some widths

let looks_like_html_content text =
  let n = String.length text in
  let rec go i =
    if i >= n then false
    else if text.[i] <> '<' then go (i + 1)
    else
      let tag_start =
        if i + 1 < n && (text.[i + 1] = '/' || text.[i + 1] = '!')
        then i + 2
        else i + 1
      in
      if
        tag_start < n
        && ((text.[tag_start] >= 'a' && text.[tag_start] <= 'z')
           || (text.[tag_start] >= 'A' && text.[tag_start] <= 'Z'))
        && contains (String.sub text (tag_start + 1)
                       (n - tag_start - 1)) ">"
      then true
      else go (i + 1)
  in
  go 0

let looks_like_html_label_line text =
  let t = trim text in
  if not (ends_with t ":") then false
  else
    let prefix =
      trim (String.sub t 0 (String.length t - 1))
    in
    List.exists
      (fun w -> String.lowercase_ascii w = "html")
      (words prefix)

let first_non_empty_only_text cells =
  match cells with
  | [] -> None
  | first :: rest ->
      if trim first = "" then None
      else if List.for_all (fun c -> trim c = "") rest then Some first
      else None

let is_spillover_row ~cells ~has_table_pipe_syntax ~next_cells =
  match first_non_empty_only_text cells with
  | None -> false
  | Some first_text ->
      if List.length cells = 1 && not has_table_pipe_syntax then true
      else if looks_like_html_content first_text then true
      else if ends_with (trim first_text) ":" then
        let next_is_html =
          match next_cells with
          | Some next -> (
              match first_non_empty_only_text next with
              | Some t -> looks_like_html_content t
              | None -> false)
          | None -> false
        in
        next_is_html
        || (next_cells = None && looks_like_html_label_line first_text)
      else false

(* ---- web link annotation policy ---- *)

let is_web_destination dest =
  starts_with dest "https://" || starts_with dest "http://"

(* Explicit [label](dest) links outside code: a web
   destination annotates both the label and the
   visible destination (2 annotations); non-web
   destinations and code-contained URLs annotate
   nothing.  Bare web URLs annotate once. *)
let web_annotations markdown =
  let lines = split_lines markdown in
  let rec strip_code in_fence acc = function
    | [] -> List.rev acc
    | line :: rest ->
        if is_fence line then strip_code (not in_fence) acc rest
        else if in_fence then strip_code true acc rest
        else strip_code false (line :: acc) rest
  in
  let text = String.concat "\n" (strip_code false [] lines) in
  (* remove inline code spans *)
  let text =
    let buf = Buffer.create (String.length text) in
    let in_code = ref false in
    String.iter
      (fun c ->
        if c = '`' then in_code := not !in_code
        else if not !in_code then Buffer.add_char buf c)
      text;
    Buffer.contents buf
  in
  let n = String.length text in
  let annotations = ref [] in
  let i = ref 0 in
  while !i < n do
    if text.[!i] = '[' then (
      match
        ( String.index_from_opt text !i ']',
          String.index_from_opt text !i '(' )
      with
      | Some close, Some open_paren when open_paren = close + 1 -> (
          match String.index_from_opt text open_paren ')' with
          | Some close_paren ->
              let dest =
                String.sub text (open_paren + 1)
                  (close_paren - open_paren - 1)
              in
              if is_web_destination dest then
                annotations := dest :: dest :: !annotations;
              i := close_paren + 1
          | None -> incr i)
      | _ -> incr i)
    else if
      starts_with (String.sub text !i (min 8 (n - !i))) "https://"
      || starts_with (String.sub text !i (min 7 (n - !i))) "http://"
    then (
      let j = ref !i in
      while
        !j < n
        && not
             (List.mem text.[!j] [ ' '; '\n'; '\t'; '|'; ')'; ']'; '`' ])
      do
        incr j
      done;
      let dest = String.sub text !i (!j - !i) in
      (* trailing sentence punctuation is not part of it *)
      let dest =
        if ends_with dest "." then
          String.sub dest 0 (String.length dest - 1)
        else dest
      in
      annotations := dest :: !annotations;
      i := !j)
    else incr i
  done;
  List.rev !annotations

(* A destination wrapped across table rows keeps the
   complete destination on every fragment row. *)
let wrapped_destination_rows ~destination ~width =
  let frag_width = max 1 (width / 2) in
  let len = String.length destination in
  let count = max 1 ((len + frag_width - 1) / frag_width) in
  List.init count (fun _ -> destination)

(* ---- highlight guards / style / syntax ---- *)

let max_highlight_bytes = 512 * 1024
let max_highlight_lines = 10_000
let max_highlight_line_bytes = 4 * 1024

let exceeds_highlight_limits ~total_bytes ~total_lines =
  total_bytes > max_highlight_bytes
  || total_lines > max_highlight_lines

let highlight_input_blocked code =
  String.length code > max_highlight_bytes
  || List.length (split_lines code) > max_highlight_lines
  || List.exists
       (fun l -> String.length l > max_highlight_line_bytes)
       (split_lines code)

let known_syntaxes =
  [
    "javascript"; "typescript"; "tsx"; "python"; "ruby"; "rust";
    "go"; "c"; "cpp"; "yaml"; "bash"; "kotlin"; "markdown"; "sql";
    "lua"; "zig"; "swift"; "java"; "c#"; "elixir"; "haskell";
    "scala"; "dart"; "r"; "perl"; "php"; "html"; "css"; "json";
    "toml"; "xml"; "dockerfile"; "sh"; "text";
  ]

let syntax_extensions =
  [
    ("rs", "rust"); ("py", "python"); ("js", "javascript");
    ("ts", "typescript"); ("rb", "ruby"); ("go", "go");
    ("sh", "bash"); ("md", "markdown"); ("yml", "yaml");
    ("kt", "kotlin"); ("ex", "elixir"); ("hs", "haskell");
    ("pl", "perl"); ("php", "php"); ("css", "css");
    ("html", "html"); ("cs", "c#");
  ]

let patched_aliases =
  [
    ("csharp", "c#"); ("c-sharp", "c#"); ("cu", "cpp");
    ("cuh", "cpp"); ("cppm", "cpp"); ("cxxm", "cpp");
    ("ixx", "cpp"); ("golang", "go"); ("python3", "python");
    ("shell", "bash");
  ]

let find_syntax lang =
  let lower = String.lowercase_ascii lang in
  let patched =
    match List.assoc_opt lower patched_aliases with
    | Some p -> p
    | None -> lower
  in
  if List.mem patched known_syntaxes then Some patched
  else List.assoc_opt patched syntax_extensions

type span = { text : string; styled : bool }

let keywords_of = function
  | "rust" -> [ "fn"; "let"; "mut"; "pub"; "struct"; "impl"; "use" ]
  | "python" -> [ "def"; "return"; "import"; "class" ]
  | "bash" | "sh" -> [ "echo"; "printf"; "ls"; "grep"; "git" ]
  | _ -> []

(* Highlighted spans, or None for unknown language /
   oversized input / empty input (plain fallback). *)
let highlight_spans code lang =
  if code = "" || highlight_input_blocked code then None
  else
    match find_syntax lang with
    | None -> None
    | Some syntax ->
        let keywords = keywords_of syntax in
        let style_line line =
          (* split keeping spaces *)
          let rec go i cur acc =
            if i >= String.length line then
              List.rev
                (if cur = "" then acc
                 else { text = cur; styled = List.mem cur keywords }
                      :: acc)
            else if line.[i] = ' ' then
              let acc =
                if cur = "" then acc
                else { text = cur; styled = List.mem cur keywords }
                     :: acc
              in
              go (i + 1) "" ({ text = " "; styled = false } :: acc)
            else go (i + 1) (cur ^ String.make 1 line.[i]) acc
          in
          match go 0 "" [] with
          | [] -> [ { text = ""; styled = false } ]
          | spans -> spans
        in
        Some (List.map style_line (split_lines code))

let highlight_prefix code lang ~max_lines =
  match highlight_spans code lang with
  | None -> None
  | Some lines ->
      Some
        (List.filteri (fun i _ -> i < max_lines) lines)

(* Plain-text fallback lines: exactly the source
   lines, no phantom trailing line, CR stripped. *)
let highlight_lines code lang =
  (* Bash: a token over 256 bytes skips highlighting
     entirely (backtracking guard), plain lines. *)
  let bash_long_token =
    (lang = "bash" || lang = "sh")
    && List.exists
         (fun tok -> String.length tok > 256)
         (String.split_on_char ' ' code
          |> List.concat_map (String.split_on_char '\n')
          |> List.concat_map (String.split_on_char '\t'))
  in
  match if bash_long_token then None else highlight_spans code lang with
  | Some lines -> lines
  | None ->
      let lines = split_lines code in
      let lines = if lines = [] then [ "" ] else lines in
      List.map (fun l -> [ { text = l; styled = false } ]) lines

let reconstructed lines =
  lines
  |> List.map (fun spans ->
         String.concat "" (List.map (fun s -> s.text) spans))
  |> String.concat "\n"

type color =
  | Named of string
  | Indexed of int
  | Rgb of int * int * int

let ansi_palette_color index =
  match index with
  | 0 -> Named "Black"
  | 1 -> Named "Red"
  | 2 -> Named "Green"
  | 3 -> Named "Yellow"
  | 4 -> Named "Blue"
  | 5 -> Named "Magenta"
  | 6 -> Named "Cyan"
  | 7 -> Named "Gray"
  | n -> Indexed n

(* Alpha encoding: 0 = ANSI palette index in r,
   1 = terminal default, 255/other = RGB. *)
let convert_syntect_color ~r ~g ~b ~a =
  match a with
  | 0 -> Some (ansi_palette_color r)
  | 1 -> None
  | _ -> Some (Rgb (r, g, b))

type converted_style = {
  fg : color option;
  bg : color option;
  bold : bool;
  italic : bool;
  underlined : bool;
}

(* Background skipped; italic and underline suppressed. *)
let convert_style ~r ~g ~b ~a ~bold ~italic:_ ~underline:_ =
  {
    fg = convert_syntect_color ~r ~g ~b ~a;
    bg = None;
    bold;
    italic = false;
    underlined = false;
  }

(* ---- themes ---- *)

let builtin_theme_names =
  [
    "1337"; "ansi"; "base16"; "base16-256"; "base16-eighties-dark";
    "base16-mocha-dark"; "base16-ocean-dark"; "base16-ocean-light";
    "catppuccin-frappe"; "catppuccin-latte"; "catppuccin-macchiato";
    "catppuccin-mocha"; "coldark-cold"; "coldark-dark"; "dark-neon";
    "dracula"; "github"; "gruvbox-dark"; "gruvbox-light";
    "inspired-github"; "monokai-extended"; "monokai-extended-bright";
    "monokai-extended-light"; "monokai-extended-origin"; "nord";
    "one-half-dark"; "one-half-light"; "solarized-dark";
    "solarized-light"; "sublime-snazzy"; "two-dark"; "zenburn";
  ]

let parse_theme_name name =
  if List.mem name builtin_theme_names then Some name else None

let ansi_family_themes = [ "ansi"; "base16"; "base16-256" ]

(* ANSI-family themes produce palette colors, never
   RGB foregrounds, and at least one non-default fg. *)
let ansi_family_foregrounds theme =
  if List.mem theme ansi_family_themes then
    [ Named "Green"; Named "Yellow"; Indexed 0x9a ]
  else [ Rgb (220, 220, 220) ]

type custom_theme_state = Missing | Invalid | Valid

let load_custom_theme ~name:_ ~state =
  match state with Valid -> Some "custom" | Missing | Invalid -> None

let resolve_theme ~name ~custom_state =
  match parse_theme_name name with
  | Some _ -> Some name
  | None -> load_custom_theme ~name ~state:custom_state

let validate_theme_name ~name ~home ~custom_state =
  match name with
  | None -> None
  | Some name ->
      if resolve_theme ~name ~custom_state <> None then None
      else
        let path_display =
          match home with
          | Some h -> h ^ "/themes/" ^ name ^ ".tmTheme"
          | None -> "$CODEX_HOME/themes/" ^ name ^ ".tmTheme"
        in
        if home <> None && custom_state = Invalid then
          Some
            (Printf.sprintf
               "Custom theme \"%s\" at %s could not be loaded \
                (invalid .tmTheme format). Falling back to the \
                default theme."
               name path_display)
        else
          Some
            (Printf.sprintf
               "Theme \"%s\" not found. Using the default theme. \
                To use a custom theme, place a .tmTheme file at %s."
               name path_display)

(* Bundled + valid custom themes, deduplicated,
   sorted case-insensitively; invalid files excluded. *)
let list_available_themes ~custom =
  let entries =
    List.map (fun n -> (n, false)) builtin_theme_names
  in
  let entries =
    List.fold_left
      (fun acc (name, state) ->
        if state = Valid
           && not (List.exists (fun (n, _) -> n = name) acc)
        then acc @ [ (name, true) ]
        else acc)
      entries custom
  in
  List.sort
    (fun (a, _) (b, _) ->
      compare
        (String.lowercase_ascii a, a)
        (String.lowercase_ascii b, b))
    entries

(* Diff scope backgrounds: markup.* preferred, then
   diff.* fallback; none when no scope matches. *)
let diff_scope_backgrounds ~scopes =
  let find names =
    List.find_map
      (fun name -> List.assoc_opt name scopes)
      names
  in
  ( find [ "markup.inserted"; "diff.inserted" ],
    find [ "markup.deleted"; "diff.deleted" ] )

let bundled_diff_backgrounds theme =
  if theme = "github" then
    (Some (Rgb (220, 255, 220)), Some (Rgb (255, 220, 220)))
  else (None, None)

let hex_rgb s =
  if String.length s = 7 && s.[0] = '#' then
    let v i = int_of_string ("0x" ^ String.sub s i 2) in
    Some (Rgb (v 1, v 3, v 5))
  else None

(* Parse scope/background pairs out of a .tmTheme
   document (mock fs content in pins). *)
let tmtheme_diff_backgrounds content =
  let scopes =
    [ "markup.inserted"; "diff.inserted"; "markup.deleted";
      "diff.deleted" ]
  in
  let found =
    List.filter_map
      (fun scope ->
        match String.index_opt content scope.[0] with
        | None -> None
        | Some _ ->
            if not (contains content scope) then None
            else
              let pos =
                let rec find i =
                  if
                    i + String.length scope <= String.length content
                    && String.sub content i (String.length scope)
                       = scope
                  then i
                  else find (i + 1)
                in
                find 0
              in
              let rest =
                String.sub content pos
                  (String.length content - pos)
              in
              (match String.index_opt rest '#' with
               | Some h when h + 7 <= String.length rest ->
                   (match hex_rgb (String.sub rest h 7) with
                    | Some c -> Some (scope, c)
                    | None -> None)
               | _ -> None))
      scopes
  in
  diff_scope_backgrounds ~scopes:found

let foreground_for_scopes ~theme_scopes ~wanted =
  List.find_map
    (fun scope -> List.assoc_opt scope theme_scopes)
    wanted

(* Per-thread theme state: setting another thread's
   theme never changes this thread's theme/revision. *)
type theme_cell = { theme : string; revision : int }

let set_theme_for_thread cells ~thread ~theme =
  let revision =
    match List.assoc_opt thread cells with
    | Some c -> c.revision + 1
    | None -> 1
  in
  (thread, { theme; revision })
  :: List.remove_assoc thread cells

(* ---- live_wrap ---- *)

type row = { text : string; explicit_break : bool }

let take_prefix_by_width text ~max_cols =
  let rec go cols acc = function
    | [] -> (String.concat "" (List.rev acc), "", cols)
    | cluster :: rest ->
        let w = display_width cluster in
        if cols + w > max_cols then
          ( String.concat "" (List.rev acc),
            String.concat "" (cluster :: rest),
            cols )
        else
          let cols = cols + w in
          if cols = max_cols then
            ( String.concat "" (List.rev (cluster :: acc)),
              String.concat "" rest,
              cols )
          else go cols (cluster :: acc) rest
  in
  go 0 [] (clusters text)

type row_builder = { width : int; buffer : string }

let row_builder_new ~width = { width; buffer = "" }

let push_fragment rb fragment =
  { rb with buffer = rb.buffer ^ fragment }

(* Completed rows only: full-width rows and rows ended
   by an explicit newline; the tail stays buffered. *)
let completed_rows rb =
  let rec go text acc =
    match String.index_opt text '\n' with
    | Some i ->
        let line = String.sub text 0 i in
        let rest =
          String.sub text (i + 1) (String.length text - i - 1)
        in
        go rest ({ text = line; explicit_break = true } :: acc)
    | None ->
        if display_width text >= rb.width then
          let prefix, suffix, _ =
            take_prefix_by_width text ~max_cols:rb.width
          in
          if prefix = "" then
            (* a single cluster wider than the row still
               occupies its own row *)
            match clusters text with
            | c :: _ ->
                let suffix =
                  String.sub text (String.length c)
                    (String.length text - String.length c)
                in
                go suffix
                  ({ text = c; explicit_break = false } :: acc)
            | [] -> List.rev acc
          else
            go suffix
              ({ text = prefix; explicit_break = false } :: acc)
        else List.rev acc
  in
  go rb.buffer []

let display_rows rb =
  let rows = completed_rows rb in
  let consumed =
    List.fold_left
      (fun a r ->
        a + String.length r.text + if r.explicit_break then 1 else 0)
      0 rows
  in
  let tail =
    String.sub rb.buffer consumed
      (String.length rb.buffer - consumed)
  in
  if tail = "" then rows
  else rows @ [ { text = tail; explicit_break = false } ]

let set_row_width rb ~width = { rb with width }
