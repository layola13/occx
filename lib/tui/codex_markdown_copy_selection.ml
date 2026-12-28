(* Clipboard/editor semantics, round 18: markdown_copy
   selection serialization + block ancestry + table copy
   shape + clipboard_html event transform.

   Upstream (52baeae): markdown_copy.rs (804) +
   markdown_copy/{block 94, table 327}.rs,
   clipboard_html.rs (49).  Rounds 14-15 transcribed copy
   routing/worker/OSC52/editor directory; the semantic
   copy annotations (rendered-byte coordinates, balanced
   markup reconstruction) were surface-only.  Selection
   snapshots share logical-line annotations; only copying
   serializes Markdown; literal-only selections keep
   original text/format; rich selections preserve words +
   formatting, not source spelling (/copy does that).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): tui_input selection/editor shape,
   tui_message markdown kernel, tui_notty OSC emission,
   mini/mini_live handoff, permission.ml hybrid popup
   shape for copy confirmation.  ococ has no semantic
   copy annotations; new-written codex surface.
   0 lines moved. *)

let max_copy_depth = 64

(* quote_content: per split_inclusive('\n') line, strip
   leading spaces then '>' then one optional space;
   lines without '>' kept verbatim (incl. spaces). *)
let quote_content source =
  let lines =
    let rec go acc start =
      match String.index_from_opt source start '\n' with
      | None ->
          if start < String.length source then
            List.rev (String.sub source start
                        (String.length source - start) :: acc)
          else List.rev acc
      | Some i ->
          go (String.sub source start (i - start + 1) :: acc)
            (i + 1)
    in
    go [] 0
  in
  lines
  |> List.map (fun line ->
         let rec strip_spaces i =
           if i < String.length line && line.[i] = ' ' then
             strip_spaces (i + 1) else i
         in
         let i = strip_spaces 0 in
         if i < String.length line && line.[i] = '>' then
           let rest =
             String.sub line (i + 1) (String.length line - i - 1)
           in
           if String.length rest > 0 && rest.[0] = ' ' then
             String.sub rest 1 (String.length rest - 1)
           else rest
         else line)
  |> String.concat ""

type selection_output =
  | Blocks of int (* outer prefix bytes *)
  | Markdown_out
  | Plain_text_out

let dedent prefix spaces =
  (* split_inclusive("> "): remove up to [spaces] leading
     spaces per part, budget carries across parts. *)
  let rec parts acc start =
    match
      let rec find i =
        if i + 1 >= String.length prefix then None
        else if prefix.[i] = '>' && prefix.[i + 1] = ' ' then
          Some (i + 2)
        else find (i + 1)
      in
      find start
    with
    | None ->
        List.rev
          (String.sub prefix start
             (String.length prefix - start) :: acc)
    | Some e -> parts (String.sub prefix start (e - start) :: acc) e
  in
  let budget = ref spaces in
  parts [] 0
  |> List.map (fun part ->
         let rec leading i =
           if i < String.length part && part.[i] = ' ' then
             leading (i + 1) else i
         in
         let remove = min !budget (leading 0) in
         budget := !budget - remove;
         String.sub part remove (String.length part - remove))
  |> String.concat ""

(* SelectionOutput::prefix: Blocks drops outer bytes;
   checkbox marker stripped when outer>0 (extends marker,
   not continuation indent); else dedent by indentation. *)
let selection_prefix output prefix indentation =
  match output with
  | Blocks outer ->
      let p =
        if outer <= String.length prefix then
          String.sub prefix outer (String.length prefix - outer)
        else ""
      in
      if outer > 0 then
        let strip s =
          if String.length p >= String.length s
             && String.sub p 0 (String.length s) = s
          then Some (String.sub p (String.length s)
                       (String.length p - String.length s))
          else None
        in
        (match strip "[x] " with
         | Some r -> r
         | None ->
             (match strip "[ ] " with Some r -> r | None -> p))
      else p
  | Markdown_out | Plain_text_out ->
      dedent prefix (Option.value indentation ~default:0)

(* Inline marks, Ord order = fixed deduplicated style
   order: Link < Delimiter < Code < Literal <
   FormattedPath < Ignored. *)
type inline =
  | Link of string
  | Delimiter of string
  | Code
  | Literal
  | Formatted_path
  | Ignored

let inline_rank = function
  | Link _ -> 0 | Delimiter _ -> 1 | Code -> 2
  | Literal -> 3 | Formatted_path -> 4 | Ignored -> 5

let inline_compare a b =
  let c = compare (inline_rank a) (inline_rank b) in
  if c <> 0 then c
  else
    match (a, b) with
    | Link x, Link y -> compare x y
    | Delimiter x, Delimiter y -> compare x y
    | _ -> 0

(* Inline::from_event: Emphasis "_", Strong "**",
   Strikethrough "~~", Code; Link kept only when web
   destination and not visualization placeholder, or
   hidden destination whose sidebar file link has a
   ranged location; else Ignored (balances parser). *)
let inline_of_event ~kind ~dest ~web_ok ~placeholder
    ~hidden ~sidebar_ranged =
  match kind with
  | "emphasis" -> Some (Delimiter "_")
  | "strong" -> Some (Delimiter "**")
  | "strikethrough" -> Some (Delimiter "~~")
  | "code" -> Some Code
  | "link" ->
      Some
        (if (web_ok && not placeholder)
            || (hidden && sidebar_ranged)
         then Link dest else Ignored)
  | _ -> None

type copy_line = {
  mutable images : (string * (int * int)) list;
  mutable block_id : int option;
  mutable prefix : string;
  mutable continuation : string;
  mutable item_prefix : string;
  mutable code : bool;
  mutable fenced_code : bool;
  mutable code_language : string option;
  mutable code_source : string option;
  mutable quote_source : string option;
  mutable has_table : bool;
  mutable table_cell : bool;
  mutable rule : bool;
  mutable heading : int;
  mutable hard_break : bool;
  mutable omit : bool;
  mutable runs : ((int * int) * inline list) list;
  mutable literal_ranges : (int * int) list;
  mutable formatted_paths : (int * int) list;
}

let copy_line_new () =
  { images = []; block_id = None; prefix = "";
    continuation = ""; item_prefix = ""; code = false;
    fenced_code = false; code_language = None;
    code_source = None; quote_source = None;
    has_table = false; table_cell = false; rule = false;
    heading = 0; hard_break = false; omit = false;
    runs = []; literal_ranges = []; formatted_paths = [] }

let byte_len line =
  match List.rev line.runs with
  | ((_, e), _) :: _ -> e
  | [] -> 0

let has_list_marker line = line.prefix <> line.continuation

(* CopyLine::push: zero length no-op; trailing
   FormattedPath recorded then removed from marks;
   literal iff last mark Code/Literal (leaves, even
   below depth limit); marks truncated to 64, Ignored/
   Literal filtered, sorted, deduped; literal ranges
   merged when contiguous; runs merged on equal marks. *)
let copy_push line length marks =
  if length = 0 then ()
  else begin
    let start = byte_len line in
    let marks =
      match List.rev marks with
      | Formatted_path :: rest ->
          line.formatted_paths <-
            line.formatted_paths @ [ (start, start + length) ];
          List.rev rest
      | _ -> marks
    in
    let literal =
      match List.rev marks with
      | (Code | Literal) :: _ -> true
      | _ -> false
    in
    let marks =
      marks
      |> List.filteri (fun i _ -> i < max_copy_depth)
      |> List.filter (function
             | Ignored | Literal -> false | _ -> true)
      |> List.sort inline_compare
    in
    let marks =
      List.fold_right
        (fun m acc ->
          match acc with
          | x :: _ when inline_compare m x = 0 -> acc
          | _ -> m :: acc)
        marks []
    in
    if literal then
      (match List.rev line.literal_ranges with
       | (s, e) :: rest when e = start ->
           line.literal_ranges <-
             List.rev rest @ [ (s, start + length) ]
       | _ ->
           line.literal_ranges <-
             line.literal_ranges @ [ (start, start + length) ]);
    match List.rev line.runs with
    | ((s, e), prev) :: rest when prev = marks && e = start ->
        line.runs <- List.rev rest @ [ ((s, start + length), prev) ]
    | _ ->
        line.runs <- line.runs @ [ ((start, start + length), marks) ]
  end

let take_inline_from dst cell =
  dst.runs <- cell.runs;
  dst.literal_ranges <- cell.literal_ranges;
  dst.formatted_paths <- cell.formatted_paths

let is_literal line (s, e) =
  s < e
  && List.exists (fun (ls, le) -> ls <= s && e <= le)
       line.literal_ranges

let fence text minimum =
  let longest =
    String.split_on_char '`' text
    |> List.fold_left
         (fun acc part ->
           if part = "" then acc else acc)
         0
  in
  (* split by non-backtick: longest backtick run *)
  let rec go i cur best =
    if i >= String.length text then max best cur
    else if text.[i] = '`' then go (i + 1) (cur + 1) best
    else go (i + 1) 0 (max best cur)
  in
  ignore longest;
  String.make (max minimum (go 0 0 0 + 1)) '`'

let escape text =
  let buf = Buffer.create (String.length text + 8) in
  let whitespace_prefix = ref true in
  let numeric_prefix = ref false in
  let number_trailing_space = ref false in
  String.iter
    (fun ch ->
      let block_marker =
        (String.contains "=-+" ch && !whitespace_prefix)
        || ((ch = '.' || ch = ')') && !numeric_prefix)
      in
      if String.contains "\\`*_[]<>~#|&!" ch || block_marker
      then Buffer.add_char buf '\\';
      Buffer.add_char buf ch;
      if ch = ' ' || ch = '\t' || ch = '\n' || ch = '\r' then
        number_trailing_space :=
          !number_trailing_space || !numeric_prefix
      else begin
        numeric_prefix :=
          ch >= '0' && ch <= '9'
          && (!whitespace_prefix
              || (!numeric_prefix && not !number_trailing_space));
        whitespace_prefix := false
      end)
    text;
  Buffer.contents buf

(* append_inline: protect delimiter/word boundary with
   numeric entity, no spacing added.  Word char =
   non-whitespace non-ASCII-punctuation (approx: bytes
   >= 0x80 count as word, matching char semantics for
   the boundary check). *)
let is_word_byte c =
  let code = Char.code c in
  code >= 0x80
  || (not (String.contains " \t\n\r" c)
      && not (String.contains
                "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~" c))

let append_inline out text =
  (* out is a Buffer; entity-protect last word char when
     text starts with a delimiter needing protection, and
     first word char when out ends with one.  Simplified
     to byte level; multibyte last-char case is a
     registered golden. *)
  let cur = Buffer.contents out in
  let starts_delim =
    String.length text > 0
    && (text.[0] = '_'
        || ((text.[0] = '*' || text.[0] = '~')
            && (let rec skip i =
                  if i < String.length text
                     && text.[i] = text.[0]
                  then skip (i + 1) else i
                in
                let i = skip 0 in
                i < String.length text
                && not (text.[i] >= '0' && text.[i] <= '9'
                        || text.[i] >= 'a' && text.[i] <= 'z'
                        || text.[i] >= 'A' && text.[i] <= 'Z'))))
  in
  let cur =
    if starts_delim && String.length cur > 0
       && is_word_byte cur.[String.length cur - 1]
    then
      let ch = cur.[String.length cur - 1] in
      String.sub cur 0 (String.length cur - 1)
      ^ Printf.sprintf "&#%d;" (Char.code ch)
    else cur
  in
  Buffer.clear out;
  Buffer.add_string out cur;
  Buffer.add_string out text

let push_prose_fragment out text =
  let rec leading i =
    if i < String.length text
       && (text.[i] = ' ' || text.[i] = '\t')
    then leading (i + 1) else i
  in
  let n = leading 0 in
  for i = 0 to n - 1 do
    Buffer.add_string out
      (if text.[i] = '\t' then "&#9;" else "&#32;")
  done;
  Buffer.add_substring out text n (String.length text - n)

(* CopyLine::render: rule full-range -> "***"; runs
   grouped by mark at depth; Code fence+padding rules
   (all-spaces no padding, table cell escapes |);
   Delimiter/Link wrap trimmed body, whitespace outside
   preserved; link destination escaped \\ & < > | \n \r
   into [<dest>]; unmarked: heading bytes verbatim,
   rest escaped. *)
let rec render_line line text (range_s, range_e) depth =
  if line.rule && range_s = 0 && range_e = String.length text
  then "***"
  else begin
    let out = Buffer.create 64 in
    let runs =
      List.filter
        (fun ((s, e), _) -> e > range_s && s < range_e)
        line.runs
    in
    let rec go = function
      | [] -> ()
      | ((s, e), marks) :: rest ->
          let start = max s range_s in
          let mark =
            if depth < List.length marks then
              Some (List.nth marks depth) else None
          in
          (* coalesce contiguous runs with same mark *)
          let rec coalesce end_ = function
            | ((ns, ne), nm) :: tl
              when ns = end_ && end_ < range_e
                   && (if depth < List.length nm then
                         Some (List.nth nm depth) else None)
                      = mark ->
                coalesce (min ne range_e) tl
            | remaining -> (end_, remaining)
          in
          let (end_, rest) = coalesce (min e range_e) rest in
          if start < end_ then begin
            match mark with
            | Some Code ->
                let content =
                  String.sub text start (end_ - start)
                in
                let content =
                  if line.table_cell then
                    String.concat "\\|"
                      (String.split_on_char '|' content)
                  else content
                in
                let f = fence content 1 in
                let padding =
                  if String.length content > 0
                     && (content.[0] = '`' || content.[0] = ' '
                         || content.[String.length content - 1]
                            = '`'
                         || content.[String.length content - 1]
                            = ' ')
                  then
                    if String.for_all (fun c -> c = ' ') content
                    then "" else " "
                  else ""
                in
                append_inline out
                  (f ^ padding ^ content ^ padding ^ f)
            | Some ((Delimiter _ | Link _) as m) ->
                let body =
                  render_line line text (start, end_) (depth + 1)
                in
                let trimmed = String.trim body in
                if trimmed = "" then Buffer.add_string out body
                else begin
                  let lead =
                    String.length body
                    - String.length
                        (let rec drop i =
                           if i < String.length body
                              && (body.[i] = ' ' || body.[i] = '\t'
                                  || body.[i] = '\n')
                           then drop (i + 1) else i
                         in
                         String.sub body (drop 0)
                           (String.length body - drop 0))
                  in
                  Buffer.add_substring out body 0 lead;
                  (match m with
                   | Delimiter d ->
                       append_inline out (d ^ trimmed ^ d)
                   | Link dest ->
                       let dest =
                         dest
                         |> String.split_on_char '\\'
                         |> String.concat "\\\\"
                         |> String.split_on_char '&'
                         |> String.concat "&amp;"
                         |> String.split_on_char '<'
                         |> String.concat "%3C"
                         |> String.split_on_char '>'
                         |> String.concat "%3E"
                         |> String.split_on_char '|'
                         |> String.concat "%7C"
                         |> String.split_on_char '\n'
                         |> String.concat "%0A"
                         |> String.split_on_char '\r'
                         |> String.concat "%0D"
                       in
                       append_inline out
                         ("[" ^ trimmed ^ "](<" ^ dest ^ ">)")
                   | _ -> ());
                  let trail_start =
                    let rec drop i =
                      if i > 0
                         && (body.[i - 1] = ' '
                             || body.[i - 1] = '\t'
                             || body.[i - 1] = '\n')
                      then drop (i - 1) else i
                    in
                    drop (String.length body)
                  in
                  Buffer.add_substring out body trail_start
                    (String.length body - trail_start)
                end
            | _ ->
                let heading_end =
                  max start (min line.heading end_)
                in
                Buffer.add_substring out text start
                  (heading_end - start);
                append_inline out
                  (escape
                     (String.sub text heading_end
                        (end_ - heading_end)))
          end;
          go rest
    in
    go runs;
    Buffer.contents out
  end

(* has_visible_markup: displayed non-whitespace differs
   from source, or any copy annotation present. *)
let has_visible_markup ~displayed ~source ~any_annotation =
  let strip s =
    String.to_seq s
    |> Seq.filter (fun c ->
           not (c = ' ' || c = '\t' || c = '\n' || c = '\r'))
    |> String.of_seq
  in
  let d = strip displayed in
  d <> "" && (d <> strip source || any_annotation)

(* ---- block.rs ancestry ---- *)

type block_kind =
  | Paragraph | Heading of int | Code_block | Quote
  | List_block | Item | Table_block

let block_label = function
  | Paragraph -> "paragraph"
  | Heading _ -> "heading"
  | Code_block -> "code block"
  | Quote -> "blockquote"
  | List_block -> "list"
  | Item -> "list item"
  | Table_block -> "table"

(* Stack: depth counts beyond cap; push records only
   depth<=64; end pops only depth<=64 then saturating
   decrement; non-block tags ignored.  Pointer identity
   distinguishes adjacent identical blocks upstream. *)
type block_stack = {
  mutable current : (block_kind * int) list;
  mutable depth : int;
}

let block_stack_new () = { current = []; depth = 0 }

let block_push st kind outer_prefix =
  st.depth <- st.depth + 1;
  if st.depth <= max_copy_depth then
    st.current <- (kind, outer_prefix) :: st.current

let block_end st is_block_tag =
  if is_block_tag then begin
    if st.depth <= max_copy_depth then
      (match st.current with
       | _ :: rest -> st.current <- rest
       | [] -> ());
    st.depth <- max 0 (st.depth - 1)
  end

(* ---- selection render decisions ---- *)

type copy_format = Format_plain | Format_markdown

(* render_selection gates, in upstream order:
   1. single literal line (non-blocks, no rectangle)
      -> plain.
   2. quote-only: all non-empty lines prefix contains
      "> "; without table/task metadata -> plain; else
      strip "> " from prefix/continuation/item_prefix.
   3. rich = any selected non-code non-omit line (empty
      first line counts under rectangle); not rich and
      not blocks -> plain.
   4. table groups by table identity; plain table result
      returns immediately, control chars stripped except
      \n \t.
   5. code groups merge contiguous same-continuation
      code lines; fenced with min-3 fence, language only
      in Blocks mode, task marker on own line.
   6. final control strip except \n \t, Markdown format. *)
type selection_gate =
  | Gate_literal_plain
  | Gate_quote_plain
  | Gate_quote_unquoted
  | Gate_not_rich_plain
  | Gate_render_markdown

let selection_gate ~blocks ~rectangle ~single_literal
    ~quote_only ~quote_has_table_or_task ~rich =
  if (not blocks) && not rectangle && single_literal then
    Gate_literal_plain
  else if quote_only && not quote_has_table_or_task then
    Gate_quote_plain
  else if (not rich) && not blocks then Gate_not_rich_plain
  else if quote_only then Gate_quote_unquoted
  else Gate_render_markdown

(* SelectedLine::append: labelled body splits label/body
   (label copy_as_prose, separator consumed by label);
   same logical text coalesces range; hard-break/prose
   previous line + newline separator gains two spaces
   (stripped again for PlainText output). *)
let separator_for ~output ~separator =
  if output = Plain_text_out
     && String.length separator >= 3
     && String.sub separator 0 3 = "  \n"
  then String.sub separator 2 (String.length separator - 2)
  else separator

let append_separator ~prev_at_end ~prev_prose_or_hard_break
    ~separator =
  if String.length separator > 0 && separator.[0] = '\n'
     && prev_at_end && prev_prose_or_hard_break
  then "  " ^ separator else separator

(* Indentation: min over selected lines of leading spaces
   summed across "> " parts of chosen prefix; first line
   uses item_prefix when more lines follow. *)
let prefix_indentation prefix =
  String.split_on_char '>' prefix
  |> List.fold_left
       (fun acc part ->
         let rec leading i =
           if i < String.length part && part.[i] = ' ' then
             leading (i + 1) else i
         in
         acc + leading 0)
       0

(* ---- table.rs shape ---- *)

(* TableLine: cell_at/cell_range map byte offset+column
   to grid cell; has_separate_label; source_fragments;
   grid_cell_column; annotate_cell/attach/append build
   annotations; render(selected, table, entire, rect,
   output) reconstructs Markdown table or plain.  Exact
   grid geometry is a registered golden; the decision
   surface: rectangle scoped to table at selection start,
   entire-selection vs fragment, output mode. *)
type table_render_plan = {
  entire_selection : bool;
  rectangle_scoped : bool;
  output : selection_output;
}

let table_plan ~first ~no_more_lines ~rectangle ~output =
  { entire_selection = first && no_more_lines;
    rectangle_scoped = rectangle && first; output }

(* ---- clipboard_html.rs ---- *)

(* render_markdown: unwrap fences, strikethrough+tables;
   raw HTML escaped as text; images drop tags (alt text
   remains, no remote fetch); link dest via web policy:
   kept dest rewritten, rejected dest drops link tags
   and appends " (dest)" text at end; nested link stack
   LIFO.  Plain Markdown stays clipboard text format. *)
type html_event =
  | Html_raw of string
  | Image_start | Image_end
  | Link_start of string
  | Link_end
  | Other of string

let html_transform events ~web_destination =
  let stack = ref [] in
  List.filter_map
    (fun ev ->
      match ev with
      | Html_raw t -> Some (Other ("text:" ^ t))
      | Image_start | Image_end -> None
      | Link_start dest ->
          (match web_destination dest with
           | Some safe ->
               stack := None :: !stack;
               Some (Link_start safe)
           | None ->
               stack := Some dest :: !stack;
               None)
      | Link_end ->
          (match !stack with
           | Some dest :: rest ->
               stack := rest;
               Some (Other ("text: (" ^ dest ^ ")"))
           | None :: rest ->
               stack := rest; Some Link_end
           | [] -> Some Link_end)
      | Other _ as o -> Some o)
    events

(* Editor precision carried from round 14, restated as
   gate: VISUAL before EDITOR, shlex/winsplit, empty ->
   EmptyCommand, unset -> MissingEditor, parse ->
   ParseFailed (non-Windows). *)
type editor_error =
  | Missing_editor | Parse_failed | Empty_command

let editor_error_message = function
  | Missing_editor -> "neither VISUAL nor EDITOR is set"
  | Parse_failed -> "failed to parse editor command"
  | Empty_command -> "editor command is empty"
