(* Markdown inline/block event parser.
   Upstream: markdown_render.rs event production
   (pulldown-cmark with strikethrough, tables and
   task lists) at 52baeae.  Produces the event stream
   consumed by codex_markdown_render_writer.
   ococ overlap: tui_message markdown kernel shapes. *)

module Table = Codex_markdown_table_render

type heading_level = H1 | H2 | H3 | H4 | H5 | H6

type tag =
  | Paragraph
  | Heading of heading_level
  | Block_quote
  | Code_block of string option
  | List_tag of int option
  | Item
  | Emphasis
  | Strong
  | Strikethrough
  | Link_tag of string
  | Image_tag of string
  | Table_tag of Table.alignment list
  | Table_head
  | Table_row
  | Table_cell_tag
  | Html_block

type event =
  | Start of tag
  | End of tag
  | Text of string
  | Code of string
  | Soft_break
  | Hard_break
  | Rule
  | Html of string
  | Inline_html of string
  | Task_list_marker of bool

(* -- Inline parsing -- *)

let find_substring_from text needle start =
  let text_len = String.length text in
  let needle_len = String.length needle in
  let rec search idx =
    if idx + needle_len > text_len then None
    else if String.sub text idx needle_len = needle then Some idx
    else search (idx + 1)
  in
  search start

let rec parse_inline text =
  let events = ref [] in
  let push event = events := !events @ [ event ] in
  let len = String.length text in
  let rec go idx buffer =
    let flush () =
      if buffer <> "" then push (Text buffer)
    in
    if idx >= len then flush ()
    else if text.[idx] = '`' then
      match String.index_from_opt text (idx + 1) '`' with
      | Some close ->
          flush ();
          push
            (Code
               (String.sub text (idx + 1) (close - idx - 1)));
          go (close + 1) ""
      | None -> go (idx + 1) (buffer ^ "`")
    else if
      idx + 1 < len && text.[idx] = '*' && text.[idx + 1] = '*'
    then
      match find_substring_from text "**" (idx + 2) with
      | Some close ->
          flush ();
          push (Start Strong);
          List.iter push
            (parse_inline
               (String.sub text (idx + 2) (close - idx - 2)));
          push (End Strong);
          go (close + 2) ""
      | None -> go (idx + 1) (buffer ^ "*")
    else if
      idx + 1 < len && text.[idx] = '~' && text.[idx + 1] = '~'
    then
      match find_substring_from text "~~" (idx + 2) with
      | Some close ->
          flush ();
          push (Start Strikethrough);
          List.iter push
            (parse_inline
               (String.sub text (idx + 2) (close - idx - 2)));
          push (End Strikethrough);
          go (close + 2) ""
      | None -> go (idx + 1) (buffer ^ "~")
    else if text.[idx] = '*' || text.[idx] = '_' then
      let marker = text.[idx] in
      match String.index_from_opt text (idx + 1) marker with
      | Some close when close > idx + 1 ->
          flush ();
          push (Start Emphasis);
          List.iter push
            (parse_inline
               (String.sub text (idx + 1) (close - idx - 1)));
          push (End Emphasis);
          go (close + 1) ""
      | _ -> go (idx + 1) (buffer ^ String.make 1 marker)
    else if
      text.[idx] = '['
      || (text.[idx] = '!' && idx + 1 < len && text.[idx + 1] = '[')
    then
      let is_image = text.[idx] = '!' in
      let label_start = if is_image then idx + 2 else idx + 1 in
      match String.index_from_opt text label_start ']' with
      | Some label_end
        when label_end + 1 < len && text.[label_end + 1] = '(' -> (
          match String.index_from_opt text (label_end + 2) ')' with
          | Some dest_end ->
              flush ();
              let label =
                String.sub text label_start
                  (label_end - label_start)
              in
              let dest =
                String.trim
                  (String.sub text (label_end + 2)
                     (dest_end - label_end - 2))
              in
              let dest =
                match String.index_opt dest ' ' with
                | Some space -> String.sub dest 0 space
                | None -> dest
              in
              let tag =
                if is_image then Image_tag dest else Link_tag dest
              in
              push (Start tag);
              List.iter push (parse_inline label);
              push (End tag);
              go (dest_end + 1) ""
          | None -> go (idx + 1) (buffer ^ String.make 1 text.[idx]))
      | _ -> go (idx + 1) (buffer ^ String.make 1 text.[idx])
    else if text.[idx] = '<' then
      match String.index_from_opt text idx '>' with
      | Some close ->
          flush ();
          push
            (Inline_html
               (String.sub text idx (close - idx + 1)));
          go (close + 1) ""
      | None -> go (idx + 1) (buffer ^ "<")
    else go (idx + 1) (buffer ^ String.make 1 text.[idx])
  in
  go 0 "";
  !events

(* -- Block parsing -- *)

let trim_left_spaces text =
  let rec drop idx =
    if idx < String.length text && text.[idx] = ' ' then
      drop (idx + 1)
    else idx
  in
  let start = drop 0 in
  (start, String.sub text start (String.length text - start))

let heading_of_line text =
  let rec count idx =
    if idx < String.length text && text.[idx] = '#' then
      count (idx + 1)
    else idx
  in
  let hashes = count 0 in
  if
    hashes >= 1 && hashes <= 6
    && hashes < String.length text
    && text.[hashes] = ' '
  then
    let level =
      match hashes with
      | 1 -> H1
      | 2 -> H2
      | 3 -> H3
      | 4 -> H4
      | 5 -> H5
      | _ -> H6
    in
    Some
      ( level,
        String.trim
          (String.sub text (hashes + 1)
             (String.length text - hashes - 1)) )
  else None

let list_item_of_line text =
  let indent, rest = trim_left_spaces text in
  if
    String.length rest >= 2
    && (rest.[0] = '-' || rest.[0] = '*' || rest.[0] = '+')
    && rest.[1] = ' '
  then
    Some
      ( indent,
        None,
        String.sub rest 2 (String.length rest - 2) )
  else
    let digits =
      let rec take idx =
        if
          idx < String.length rest
          && rest.[idx] >= '0' && rest.[idx] <= '9'
        then take (idx + 1)
        else idx
      in
      take 0
    in
    if
      digits > 0
      && digits + 1 < String.length rest
      && (rest.[digits] = '.' || rest.[digits] = ')')
      && rest.[digits + 1] = ' '
    then
      Some
        ( indent,
          Some (int_of_string (String.sub rest 0 digits)),
          String.sub rest (digits + 2)
            (String.length rest - digits - 2) )
    else None

let split_table_row text =
  let trimmed = String.trim text in
  let trimmed =
    if trimmed <> "" && trimmed.[0] = '|' then
      String.sub trimmed 1 (String.length trimmed - 1)
    else trimmed
  in
  let trimmed =
    if
      trimmed <> ""
      && trimmed.[String.length trimmed - 1] = '|'
    then String.sub trimmed 0 (String.length trimmed - 1)
    else trimmed
  in
  List.map String.trim (String.split_on_char '|' trimmed)

let table_delimiter text =
  let cells = split_table_row text in
  if cells = [] then None
  else
    let parse_cell cell =
      let cell = String.trim cell in
      let left = cell <> "" && cell.[0] = ':' in
      let right =
        cell <> "" && cell.[String.length cell - 1] = ':'
      in
      let dashes =
        String.for_all
          (fun c -> c = '-' || c = ':')
          cell
        && String.contains cell '-'
      in
      if not dashes then None
      else
        Some
          (match (left, right) with
           | true, true -> Table.Align_center
           | true, false -> Table.Align_left
           | false, true -> Table.Align_right
           | false, false -> Table.Align_none)
    in
    let parsed = List.map parse_cell cells in
    if List.for_all (fun cell -> cell <> None) parsed then
      Some (List.filter_map (fun cell -> cell) parsed)
    else None

let parse_markdown input =
  let lines = String.split_on_char '\n' input in
  let events = ref [] in
  let push event range = events := !events @ [ (event, range) ] in
  let push_inline text range =
    List.iter (fun event -> push event range) (parse_inline text)
  in
  let offset = ref 0 in
  let rec go = function
    | [] -> ()
    | line :: rest ->
        let range = (!offset, !offset + String.length line) in
        offset := !offset + String.length line + 1;
        let trimmed = String.trim line in
        if trimmed = "" then go rest
        else if
          String.length trimmed >= 3
          && String.sub trimmed 0 3 = "```"
        then
          let lang =
            String.trim
              (String.sub trimmed 3 (String.length trimmed - 3))
          in
          push
            (Start
               (Code_block (if lang = "" then None else Some lang)))
            range;
          let rec code_lines = function
            | [] -> []
            | code_line :: rest ->
                let code_range =
                  (!offset, !offset + String.length code_line)
                in
                offset :=
                  !offset + String.length code_line + 1;
                if String.trim code_line = "```" then rest
                else (
                  push (Text (code_line ^ "\n")) code_range;
                  code_lines rest)
          in
          let rest = code_lines rest in
          push (End (Code_block None)) range;
          go rest
        else if
          trimmed = "---" || trimmed = "***" || trimmed = "___"
        then (
          push Rule range;
          go rest)
        else
          match heading_of_line trimmed with
          | Some (level, content) ->
              push (Start (Heading level)) range;
              push_inline content range;
              push (End (Heading level)) range;
              go rest
          | None -> (
              match rest with
              | next :: _
                when String.contains line '|'
                     && table_delimiter next <> None ->
                  let alignments =
                    Option.value (table_delimiter next) ~default:[]
                  in
                  push (Start (Table_tag alignments)) range;
                  push (Start Table_head) range;
                  List.iter
                    (fun cell ->
                      push (Start Table_cell_tag) range;
                      push_inline cell range;
                      push (End Table_cell_tag) range)
                    (split_table_row line);
                  push (End Table_head) range;
                  offset := !offset + String.length next + 1;
                  let rec rows = function
                    | row :: rest when String.contains row '|' ->
                        let row_range =
                          (!offset, !offset + String.length row)
                        in
                        offset :=
                          !offset + String.length row + 1;
                        push (Start Table_row) row_range;
                        List.iter
                          (fun cell ->
                            push (Start Table_cell_tag) row_range;
                            push_inline cell row_range;
                            push (End Table_cell_tag) row_range)
                          (split_table_row row);
                        push (End Table_row) row_range;
                        rows rest
                    | remaining -> remaining
                  in
                  let rest =
                    rows (match rest with _ :: tail -> tail | [] -> [])
                  in
                  push (End (Table_tag alignments)) range;
                  go rest
              | _ -> (
                  match list_item_of_line line with
                  | Some _ ->
                      let rec items current_indent ordered = function
                        | item_line :: rest -> (
                            match list_item_of_line item_line with
                            | Some (indent, _number, content)
                              when indent = current_indent ->
                                let item_range =
                                  ( !offset,
                                    !offset
                                    + String.length item_line )
                                in
                                offset :=
                                  !offset
                                  + String.length item_line + 1;
                                push (Start Item) item_range;
                                let content, checked =
                                  if
                                    String.length content >= 4
                                    && String.sub content 0 4
                                       = "[ ] "
                                  then
                                    ( String.sub content 4
                                        (String.length content - 4),
                                      Some false )
                                  else if
                                    String.length content >= 4
                                    && (String.sub content 0 4
                                        = "[x] "
                                        || String.sub content 0 4
                                           = "[X] ")
                                  then
                                    ( String.sub content 4
                                        (String.length content - 4),
                                      Some true )
                                  else (content, None)
                                in
                                (match checked with
                                 | Some checked ->
                                     push
                                       (Task_list_marker checked)
                                       item_range
                                 | None -> ());
                                push_inline content item_range;
                                push (End Item) item_range;
                                items current_indent ordered rest
                            | Some (indent, number, _)
                              when indent > current_indent ->
                                push
                                  (Start (List_tag number))
                                  (!offset, !offset);
                                let rest =
                                  items indent
                                    (number <> None)
                                    (item_line :: rest)
                                in
                                push (End (List_tag number))
                                  (!offset, !offset);
                                items current_indent ordered rest
                            | _ -> item_line :: rest)
                        | [] -> []
                      in
                      let indent, number, _ =
                        Option.value (list_item_of_line line)
                          ~default:(0, None, "")
                      in
                      (* Rewind: first line not yet consumed by
                         items loop offset accounting. *)
                      offset := fst range;
                      push (Start (List_tag number)) range;
                      let rest =
                        items indent (number <> None) (line :: rest)
                      in
                      push (End (List_tag number)) range;
                      go rest
                  | None ->
                      if
                        String.length trimmed >= 2
                        && trimmed.[0] = '>'
                      then (
                        push (Start Block_quote) range;
                        let content =
                          String.trim
                            (String.sub trimmed 1
                               (String.length trimmed - 1))
                        in
                        push (Start Paragraph) range;
                        push_inline content range;
                        push (End Paragraph) range;
                        push (End Block_quote) range;
                        go rest)
                      else if
                        trimmed <> "" && trimmed.[0] = '<'
                      then (
                        push (Html line) range;
                        go rest)
                      else (
                        push (Start Paragraph) range;
                        let rec paragraph first = function
                          | next :: rest
                            when String.trim next <> ""
                                 && heading_of_line
                                      (String.trim next)
                                    = None
                                 && list_item_of_line next = None ->
                              if not first then
                                push Soft_break range;
                              let next_range =
                                ( !offset,
                                  !offset + String.length next )
                              in
                              offset :=
                                !offset + String.length next + 1;
                              push_inline
                                (String.trim next) next_range;
                              paragraph false rest
                          | remaining -> remaining
                        in
                        push_inline trimmed range;
                        let rest = paragraph false rest in
                        push (End Paragraph) range;
                        go rest)))
  in
  go lines;
  !events

