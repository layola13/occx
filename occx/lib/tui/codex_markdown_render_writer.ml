(* Low-level markdown event renderer for the transcript.
   Upstream: markdown_render.rs lines 1-3055 (99 residual
   declarations; cfg(test) question_math_ranges stays
   registered) at 52baeae.  Consumes markdown events and
   emits styled lines with table layout (sibling module),
   task-list checkboxes, wrapping and local file-link
   display.  The line parser below produces the event
   stream; preferences (lists/mermaid/document links) and
   bare-link styling are host hooks.
   ococ overlap: tui_message markdown kernel shapes;
   marker, spacing and link policy are codex. *)

module Highlight = Codex_highlight_theme_surface
module Wrapping = Codex_wrapping_url_surface
module Table = Codex_markdown_table_render
module Parser = Codex_markdown_event_parser

type heading_level = Parser.heading_level
type tag = Parser.tag
type event = Parser.event

type span = Wrapping.span
type line = Wrapping.line
type hyperlink_line = Table.hyperlink_line

let span text style : span = { Wrapping.text; style }
let line_of_spans spans : line = { Wrapping.spans; line_style = "" }
let line_text line = Wrapping.line_text line

type list_spacing = After_multiline | Compact | Uniform

(* Host preferences and policies. *)
let lists_enabled = ref true
let mermaid_enabled = ref true
let document_links_cloud = ref false

let hide_web_link_destination_hook : (string -> bool) ref =
  ref (fun _ -> false)

let accent_color = "accent"

(* -- File links -- *)

type preview_target = File_target | Folder_target

type file_link = {
  link_path : string;
  link_line : int option;
  link_column : int option;
}

let file_link_target link =
  let path = link.link_path in
  if path <> "" && path.[String.length path - 1] = '/' then
    Folder_target
  else File_target

let has_scheme destination =
  match String.index_opt destination ':' with
  | Some idx ->
      idx > 0
      && String.for_all
           (fun c ->
             (c >= 'a' && c <= 'z')
             || (c >= 'A' && c <= 'Z')
             || (c >= '0' && c <= '9')
             || c = '+' || c = '-' || c = '.')
           (String.sub destination 0 idx)
  | None -> false

let is_local_path_like_link destination =
  (not (has_scheme destination))
  && destination <> ""
  && destination.[0] <> '#'

let parse_file_link destination =
  let path, line_col =
    match String.index_opt destination '#' with
    | Some idx ->
        let fragment =
          String.sub destination (idx + 1)
            (String.length destination - idx - 1)
        in
        let parse_number text =
          let digits =
            let rec take i =
              if
                i < String.length text
                && text.[i] >= '0' && text.[i] <= '9'
              then take (i + 1)
              else i
            in
            String.sub text 0 (take 0)
          in
          if digits = "" then None
          else Some (int_of_string digits)
        in
        let line_col =
          if
            String.length fragment > 1 && fragment.[0] = 'L'
          then
            parse_number
              (String.sub fragment 1 (String.length fragment - 1))
          else None
        in
        (String.sub destination 0 idx, line_col)
    | None -> (destination, None)
  in
  if path = "" then None
  else Some { link_path = path; link_line = line_col; link_column = None }

(* Sidebar navigation links delegate to the exact
   local_links.rs body in Codex_markdown_links_surface:
   length/query/host guards, percent decoding, location
   range validation, ~ and // rejection, control chars,
   and the Url::parse scheme test.  The file:// hooks
   split authority/path/fragment the way Url::parse does
   for the shapes markdown destinations carry. *)
let file_url_authority destination =
  let rest =
    String.sub destination 7 (String.length destination - 7)
  in
  match String.index_opt rest '/' with
  | Some i -> String.sub rest 0 i
  | None -> rest

let file_url_has_host destination =
  let authority = file_url_authority destination in
  authority <> "" && authority <> "localhost"

let file_url_path destination =
  let rest =
    String.sub destination 7 (String.length destination - 7)
  in
  let path =
    match String.index_opt rest '/' with
    | Some i -> String.sub rest i (String.length rest - i)
    | None -> ""
  in
  let path, fragment =
    match String.index_opt path '#' with
    | Some i ->
        ( String.sub path 0 i,
          Some
            (String.sub path (i + 1)
               (String.length path - i - 1)) )
    | None -> (path, None)
  in
  Some
    ( Codex_markdown_links_surface.percent_decode path,
      fragment )

let local_sidebar_file_link destination =
  match
    Codex_markdown_links_surface.sidebar_file_link destination
      ~file_url_path ~file_url_has_host
  with
  | None -> None
  | Some link ->
      let link_line, link_column =
        match link.Codex_markdown_links_surface.link_location with
        | Some location ->
            ( Some
                location.Codex_markdown_links_surface
                  .location_start
                  .Codex_markdown_links_surface.point_line,
              location.Codex_markdown_links_surface.location_start
                .Codex_markdown_links_surface.point_column )
        | None -> (None, None)
      in
      Some
        { link_path =
            link.Codex_markdown_links_surface.link_path;
          link_line; link_column }

(* Percent-decode that fails on a malformed escape, as
   urlencoding::decode does in the sandbox wrapper. *)
let percent_decode_opt text =
  let hex c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then
      Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then
      Char.code c - Char.code 'A' + 10
    else -1
  in
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i >= String.length text then Some (Buffer.contents buf)
    else if text.[i] = '%' then
      if
        i + 2 < String.length text
        && hex text.[i + 1] >= 0 && hex text.[i + 2] >= 0
      then begin
        Buffer.add_char buf
          (Char.chr (hex text.[i + 1] * 16 + hex text.[i + 2]));
        go (i + 3)
      end
      else None
    else begin
      Buffer.add_char buf text.[i];
      go (i + 1)
    end
  in
  go 0

let sidebar_file_link destination =
  let sandbox_prefix = "sandbox:" in
  if
    String.length destination >= String.length sandbox_prefix
    && String.sub destination 0 (String.length sandbox_prefix)
       = sandbox_prefix
  then
    let path =
      String.sub destination (String.length sandbox_prefix)
        (String.length destination - String.length sandbox_prefix)
    in
    (* Only the Cloud reader understands sandbox paths; a
       decoded backslash must not turn a POSIX filename
       into a subdirectory (markdown_render.rs wrapper). *)
    if
      (not !document_links_cloud)
      || path = "" || path.[0] <> '/'
      || String.length path > 8192
    then None
    else
      match percent_decode_opt path with
      | Some decoded when not (String.contains decoded '\\') ->
          local_sidebar_file_link path
      | _ -> None
  else local_sidebar_file_link destination

let hide_reader_link_destination destination =
  !hide_web_link_destination_hook destination
  || sidebar_file_link destination <> None

let render_local_link_target destination cwd =
  match parse_file_link destination with
  | None -> None
  | Some link ->
      let path = link.link_path in
      let display =
        match cwd with
        | Some cwd ->
            let prefix = cwd ^ "/" in
            if
              String.length path > String.length prefix
              && String.sub path 0 (String.length prefix) = prefix
            then
              String.sub path (String.length prefix)
                (String.length path - String.length prefix)
            else path
        | None -> path
      in
      Some
        (match link.link_line with
         | Some line -> Printf.sprintf "%s:%d" display line
         | None -> display)

let bare_file_ranges text =
  (* Bare path-like tokens with a file extension. *)
  let tokens = String.split_on_char ' ' text in
  List.filter_map
    (fun token ->
      let trimmed =
        String.trim token
      in
      if
        String.contains trimmed '/'
        && String.contains trimmed '.'
        && not (has_scheme trimmed)
      then parse_file_link trimmed
      else None)
    tokens

(* -- Styles -- *)

type markdown_styles = {
  h1 : string;
  h2 : string;
  h3 : string;
  h4 : string;
  h5 : string;
  h6 : string;
  code : string;
  emphasis : string;
  strong : string;
  strikethrough : string;
  ordered_list_marker : string;
  unordered_list_marker : string;
  link : string;
  blockquote : string;
}

let style_name_of_color = function
  | Some (Highlight.Rgb (r, g, b)) ->
      Printf.sprintf "rgb(%d,%d,%d)" r g b
  | Some (Highlight.Indexed n) -> Printf.sprintf "indexed(%d)" n
  | Some Highlight.Black -> "black"
  | Some Highlight.Red -> "red"
  | Some Highlight.Green -> "green"
  | Some Highlight.Yellow -> "yellow"
  | Some Highlight.Blue -> "blue"
  | Some Highlight.Magenta -> "magenta"
  | Some Highlight.Cyan -> "cyan"
  | Some Highlight.Gray -> "gray"
  | None -> ""

let for_theme theme =
  let foreground scopes =
    style_name_of_color
      (Highlight.foreground_color_for_scopes theme scopes)
  in
  let join parts =
    String.concat "+"
      (List.filter (fun part -> part <> "") parts)
  in
  { h1 =
      join
        [ foreground
            [ "markup.heading.1.markdown";
              "markup.heading.markdown" ];
          "bold"; "underlined" ];
    h2 =
      join
        [ foreground
            [ "markup.heading.2.markdown";
              "markup.heading.markdown" ];
          "bold" ];
    h3 =
      join
        [ foreground
            [ "markup.heading.3.markdown";
              "markup.heading.markdown" ];
          "bold"; "italic" ];
    h4 =
      join
        [ foreground
            [ "markup.heading.4.markdown";
              "markup.heading.markdown" ];
          "italic" ];
    h5 =
      join
        [ foreground
            [ "markup.heading.5.markdown";
              "markup.heading.markdown" ];
          "italic" ];
    h6 =
      join
        [ foreground
            [ "markup.heading.6.markdown";
              "markup.heading.markdown" ];
          "italic" ];
    code =
      (let color =
         foreground Highlight.inline_code_scopes
       in
       if color = "" then accent_color else color);
    emphasis =
      join [ foreground [ "markup.italic.markdown" ]; "italic" ];
    strong =
      join [ foreground [ "markup.bold.markdown" ]; "bold" ];
    strikethrough = "crossed_out";
    ordered_list_marker =
      join
        [ "light_blue";
          foreground [ "markup.list.numbered.markdown" ] ];
    unordered_list_marker =
      foreground
        [ "markup.list.unnumbered.markdown";
          "markup.list.bullet.markdown" ];
    link =
      join
        [ accent_color;
          foreground [ "markup.underline.link.markdown" ];
          "underlined" ];
    blockquote =
      join [ "green"; foreground [ "markup.quote.markdown" ] ] }

let markdown_styles_default () =
  Highlight.with_syntax_theme for_theme

(* -- Events -- *)

type indent_context = {
  mutable prefix : span list;
  mutable marker : span list option;
  mutable copy_marker : string;
  is_list : bool;
}

let indent_context_new prefix marker is_list =
  let copy_marker =
    let text =
      match marker with
      | Some spans ->
          String.concat ""
            (List.map (fun (s : span) -> s.Wrapping.text) spans)
      | None -> ""
    in
    let trimmed =
      let rec drop idx =
        if idx < String.length text && text.[idx] = ' ' then
          drop (idx + 1)
        else String.sub text idx (String.length text - idx)
      in
      drop 0
    in
    String.concat "-"
      (String.split_on_char '\xe2' trimmed
       |> List.map (fun part ->
              if
                String.length part >= 2
                && part.[0] = '\x80' && part.[1] = '\xa2'
              then String.sub part 2 (String.length part - 2)
              else part))
  in
  { prefix; marker; copy_marker; is_list }

type link_state = {
  destination : string;
  source : int;
  verbatim_destination : bool;
  style_label : bool;
  mutable has_visible_label : bool;
  mutable local_target_display : string option;
  mutable local_label : span list;
}

type list_item_prefix = { prefix_end : int; own_line : bool }

type writer = {
  input : string;
  mutable text : hyperlink_line list;
  styles : markdown_styles;
  mutable inline_styles : string list;
  mutable indent_stack : indent_context list;
  mutable list_indices : int option list;
  mutable list_needs_blank_before_next_item : bool list;
  mutable list_item_start_line_counts : int list;
  mutable list_spacing : list_spacing;
  mutable uniform_list_has_item : bool list;
  mutable uniform_list_multiline : bool list;
  mutable link : link_state option;
  mutable needs_newline : bool;
  mutable pending_marker_line : bool;
  mutable last_task_marker_end : int;
  mutable in_paragraph : bool;
  mutable in_code_block : bool;
  mutable fence_start : int option;
  mutable code_block_lang : string option;
  mutable code_block_buffer : string;
  mutable wrap_width : int option;
  cwd : string option;
  is_hidden_link_destination : string -> bool;
  mutable line_ends_with_local_link_target : bool;
  mutable pending_local_link_soft_break : bool;
  mutable current_line_content : hyperlink_line option;
  mutable display_columns : Table.span_columns;
  mutable current_initial_indent : span list;
  mutable current_subsequent_indent : span list;
  mutable current_line_style : string;
  mutable current_line_in_code_block : bool;
  mutable table_state : Table.table_state option;
  mutable image_depth : int;
}

let writer_new input wrap_width cwd is_hidden_link_destination =
  { input;
    text = [];
    styles = markdown_styles_default ();
    inline_styles = [];
    indent_stack = [];
    list_indices = [];
    list_needs_blank_before_next_item = [];
    list_item_start_line_counts = [];
    list_spacing = After_multiline;
    uniform_list_has_item = [];
    uniform_list_multiline = [];
    link = None;
    needs_newline = false;
    pending_marker_line = false;
    last_task_marker_end = 0;
    in_paragraph = false;
    in_code_block = false;
    fence_start = None;
    code_block_lang = None;
    code_block_buffer = "";
    wrap_width;
    cwd;
    is_hidden_link_destination;
    line_ends_with_local_link_target = false;
    pending_local_link_soft_break = false;
    current_line_content = None;
    display_columns = Table.span_columns_default ();
    current_initial_indent = [];
    current_subsequent_indent = [];
    current_line_style = "";
    current_line_in_code_block = false;
    table_state = None;
    image_depth = 0 }

let spans_display_width = Table.spans_display_width
let line_display_width = Table.line_display_width

let is_blockquote_active writer =
  List.exists
    (fun ctx ->
      List.exists
        (fun (s : span) -> String.contains s.Wrapping.text '>')
        ctx.prefix)
    writer.indent_stack

let copy_prefix writer pending_marker_line =
  let containers =
    if writer.in_code_block then
      List.filteri
        (fun idx _ -> idx < List.length writer.indent_stack - 1)
        writer.indent_stack
    else writer.indent_stack
  in
  let last_list =
    let rec go idx acc = function
      | [] -> acc
      | ctx :: rest ->
          go (idx + 1) (if ctx.is_list then Some idx else acc) rest
    in
    go 0 None containers
  in
  String.concat ""
    (List.mapi
       (fun index ctx ->
         if ctx.is_list then
           let marker = ctx.copy_marker in
           let width =
             match String.index_opt marker '[' with
             | Some idx -> idx
             | None -> String.length marker
           in
           if pending_marker_line && last_list = Some index then
             marker
           else String.make width ' '
         else
           String.concat ""
             (List.map
                (fun (s : span) -> s.Wrapping.text)
                ctx.prefix))
       containers)

let prefix_spans writer pending_marker_line =
  let last_marker_index =
    if pending_marker_line then
      let rec go idx acc = function
        | [] -> acc
        | ctx :: rest ->
            go (idx + 1)
              (if ctx.marker <> None then Some idx else acc)
              rest
      in
      go 0 None writer.indent_stack
    else None
  in
  let last_list_index =
    let rec go idx acc = function
      | [] -> acc
      | ctx :: rest ->
          go (idx + 1) (if ctx.is_list then Some idx else acc) rest
    in
    go 0 None writer.indent_stack
  in
  List.concat
    (List.mapi
       (fun i ctx ->
         if pending_marker_line then
           if last_marker_index = Some i then
             Option.value ctx.marker ~default:[]
           else if
             ctx.is_list
             && (match last_marker_index with
                 | Some idx -> idx > i
                 | None -> false)
           then []
           else ctx.prefix
         else if ctx.is_list && last_list_index <> Some i then []
         else ctx.prefix)
       writer.indent_stack)

let push_output_line writer line = writer.text <- writer.text @ [ line ]

let flush_current_line writer =
  match writer.current_line_content with
  | None -> ()
  | Some line ->
      writer.current_line_content <- None;
      let style = writer.current_line_style in
      if
        (not writer.current_line_in_code_block)
        && writer.wrap_width <> None
      then
        let width = Option.value writer.wrap_width ~default:0 in
        let opts =
          { (Wrapping.options_new width) with
            Wrapping.initial_indent =
              line_of_spans writer.current_initial_indent;
            subsequent_indent =
              line_of_spans writer.current_subsequent_indent }
        in
        let wrapped =
          Wrapping.adaptive_wrap_line line.Table.hl_line opts
        in
        List.iter
          (fun wrapped_line ->
            push_output_line writer
              { Table.hl_line =
                  { wrapped_line with Wrapping.line_style = style };
                hyperlinks = line.Table.hyperlinks })
          wrapped
      else
        let spans =
          writer.current_initial_indent
          @ line.Table.hl_line.Wrapping.spans
        in
        let shift =
          spans_display_width writer.current_initial_indent
        in
        push_output_line writer
          { Table.hl_line =
              { Wrapping.spans; line_style = style };
            hyperlinks =
              List.map
                (fun (link : Table.hyperlink) ->
                  { link with
                    Table.columns =
                      ( fst link.Table.columns + shift,
                        snd link.Table.columns + shift ) })
                line.Table.hyperlinks };
      writer.current_initial_indent <- [];
      writer.current_subsequent_indent <- [];
      writer.current_line_in_code_block <- false;
      writer.line_ends_with_local_link_target <- false

let push_line writer line =
  flush_current_line writer;
  let style =
    if is_blockquote_active writer then writer.styles.blockquote
    else line.Wrapping.line_style
  in
  let was_pending = writer.pending_marker_line in
  writer.current_initial_indent <- prefix_spans writer was_pending;
  writer.current_subsequent_indent <- prefix_spans writer false;
  writer.current_line_style <- style;
  writer.current_line_content <- Some (Table.hyperlink_line_new line);
  writer.display_columns <- Table.span_columns_default ();
  writer.current_line_in_code_block <- writer.in_code_block;
  writer.line_ends_with_local_link_target <- false;
  writer.pending_marker_line <- false

let push_hyperlink_line writer line =
  push_line writer line.Table.hl_line;
  match writer.current_line_content with
  | Some current ->
      writer.current_line_content <-
        Some { current with Table.hyperlinks = line.Table.hyperlinks }
  | None -> ()

let push_blank_line writer =
  flush_current_line writer;
  if List.for_all (fun ctx -> ctx.is_list) writer.indent_stack then
    push_output_line writer (Table.hyperlink_line_default ())
  else (
    push_line writer Wrapping.empty_line;
    flush_current_line writer)

let push_prewrapped_line writer line pending_marker_line =
  flush_current_line writer;
  let style =
    if is_blockquote_active writer then writer.styles.blockquote
    else line.Table.hl_line.Wrapping.line_style
  in
  let prefix = prefix_spans writer pending_marker_line in
  let shift = spans_display_width prefix in
  push_output_line writer
    { Table.hl_line =
        { Wrapping.spans =
            prefix @ line.Table.hl_line.Wrapping.spans;
          line_style = style };
      hyperlinks =
        List.map
          (fun (link : Table.hyperlink) ->
            { link with
              Table.columns =
                ( fst link.Table.columns + shift,
                  snd link.Table.columns + shift ) })
          line.Table.hyperlinks }

let push_inline_style writer style =
  let current =
    match List.rev writer.inline_styles with
    | last :: _ -> last
    | [] -> ""
  in
  let merged =
    if current = "" then style
    else if style = "" then current
    else current ^ "+" ^ style
  in
  writer.inline_styles <- writer.inline_styles @ [ merged ]

let pop_inline_style writer =
  match List.rev writer.inline_styles with
  | _ :: rest -> writer.inline_styles <- List.rev rest
  | [] -> ()

let current_inline_style writer =
  match List.rev writer.inline_styles with
  | last :: _ -> last
  | [] -> ""

let markdown_destination destination =
  if has_scheme destination || is_local_path_like_link destination
  then Some destination
  else None

let style_link_label writer (span_value : span) =
  match writer.link with
  | Some link
    when link.style_label
         || markdown_destination link.destination <> None ->
      if
        Table.trim_whitespace span_value.Wrapping.text <> ""
        && Wrapping.display_width span_value.Wrapping.text > 0
      then link.has_visible_label <- true;
      { span_value with
        Wrapping.style =
          (if span_value.Wrapping.style = "" then writer.styles.link
           else span_value.Wrapping.style ^ "+" ^ writer.styles.link) }
  | _ -> span_value

let label_document_path writer =
  match writer.link with
  | Some link when link.style_label ->
      sidebar_file_link link.destination
  | _ -> None

let document_label_span _writer span_value path =
  let width = Wrapping.display_width span_value.Wrapping.text in
  { Table.hl_line = line_of_spans [ span_value ];
    hyperlinks =
      [ { Table.columns = (0, width);
          destination = path.link_path } ] }

let in_table_cell writer =
  match writer.table_state with
  | Some state -> state.Table.current_cell <> None
  | None -> false

let push_annotated writer appended =
  if writer.current_line_content = None then
    push_line writer Wrapping.empty_line;
  match writer.current_line_content with
  | Some line ->
      writer.current_line_content <-
        Some
          (Table.append_annotated writer.display_columns line
             appended)
  | None -> ()

let annotate_document_target writer path _source width =
  let apply line columns =
    let end_ = Table.measure_columns columns line in
    line.Table.hyperlinks <-
      line.Table.hyperlinks
      @ [ { Table.columns = (end_ - width, end_);
            destination = path.link_path } ]
  in
  match writer.table_state with
  | Some state -> (
      match state.Table.current_cell with
      | Some cell -> (
          match List.rev cell.Table.cell_lines with
          | last :: _ -> apply last cell.Table.columns
          | [] -> ())
      | None -> (
          match writer.current_line_content with
          | Some line -> apply line writer.display_columns
          | None -> ()))
  | None -> (
      match writer.current_line_content with
      | Some line -> apply line writer.display_columns
      | None -> ())

let push_span writer span_value =
  let span_value = style_link_label writer span_value in
  if writer.current_line_content = None then
    push_line writer Wrapping.empty_line;
  match label_document_path writer with
  | Some path ->
      push_annotated writer (document_label_span writer span_value path)
  | None -> (
      match writer.current_line_content with
      | Some line ->
          let destination =
            match writer.link with
            | Some link -> markdown_destination link.destination
            | None -> None
          in
          let start =
            Table.measure_columns writer.display_columns line
          in
          let updated =
            { line with
              Table.hl_line =
                line_of_spans
                  (line.Table.hl_line.Wrapping.spans
                   @ [ span_value ]) }
          in
          writer.current_line_content <-
            Some
              (match destination with
               | Some destination ->
                   { updated with
                     Table.hyperlinks =
                       updated.Table.hyperlinks
                       @ [ { Table.columns =
                               ( start,
                                 start
                                 + Wrapping.display_width
                                     span_value.Wrapping.text );
                             destination } ] }
               | None -> updated)
      | None -> ())

let push_span_to_table_cell writer span_value =
  let span_value = style_link_label writer span_value in
  let annotated =
    match label_document_path writer with
    | Some path -> document_label_span writer span_value path
    | None ->
        { Table.hl_line = line_of_spans [ span_value ];
          hyperlinks =
            (match writer.link with
             | Some link ->
                 [ { Table.columns =
                       ( 0,
                         Wrapping.display_width
                           span_value.Wrapping.text );
                     destination = link.destination } ]
             | None -> []) }
  in
  match writer.table_state with
  | Some state -> (
      match state.Table.current_cell with
      | Some cell -> Table.push_annotated cell annotated []
      | None -> ())
  | None -> ()

let push_table_cell_hard_break writer =
  match writer.table_state with
  | Some state -> (
      match state.Table.current_cell with
      | Some cell -> Table.cell_hard_break cell
      | None -> ())
  | None -> ()

let annotate_text_span writer text style _source =
  let span_value = style_link_label writer (span text style) in
  let destination =
    match writer.link with
    | Some link -> markdown_destination link.destination
    | None -> None
  in
  match label_document_path writer with
  | Some path -> document_label_span writer span_value path
  | None -> (
      match destination with
      | Some destination ->
          { Table.hl_line = line_of_spans [ span_value ];
            hyperlinks =
              [ { Table.columns =
                    (0, Wrapping.display_width text);
                  destination } ] }
      | None ->
          (* Bare links are styled by the web-links hook
             upstream; plain span otherwise. *)
          Table.hyperlink_line_new (line_of_spans [ span_value ]))

let push_text_to_table_cell writer text source =
  let style = current_inline_style writer in
  let lines = String.split_on_char '\n' text in
  List.iteri
    (fun i line ->
      if i > 0 then push_table_cell_hard_break writer;
      let annotated =
        annotate_text_span writer line style (source + i)
      in
      match writer.table_state with
      | Some state -> (
          match state.Table.current_cell with
          | Some cell -> Table.push_annotated cell annotated []
          | None -> ())
      | None -> ())
    lines

let push_inline_span writer span_value =
  if in_table_cell writer then push_span_to_table_cell writer span_value
  else push_span writer span_value

let push_link_label writer label target_style =
  let width = ref 0 in
  List.iter
    (fun span_value ->
      let span_value =
        match target_style with
        | Some style ->
            width :=
              !width + Wrapping.display_width span_value.Wrapping.text;
            { span_value with
              Wrapping.style =
                (if span_value.Wrapping.style = "" then style
                 else span_value.Wrapping.style ^ "+" ^ style) }
        | None -> span_value
      in
      push_inline_span writer span_value)
    label;
  !width

let buffer_link_label writer text =
  match writer.link with
  | None -> false
  | Some link ->
      if link.local_target_display = None then false
      else if link.verbatim_destination then
        if String.contains text '\n' then (
          link.local_target_display <- None;
          let label = link.local_label in
          link.local_label <- [];
          ignore (push_link_label writer label None);
          false)
        else (
          writer.line_ends_with_local_link_target <- false;
          true)
      else true

let push_local_link_label_span writer span_value =
  match writer.link with
  | Some link -> link.local_label <- link.local_label @ [ span_value ]
  | None -> ()

let push_local_link_label_break writer =
  let needs_space =
    match writer.link with
    | Some link -> (
        match List.rev link.local_label with
        | last :: _ ->
            let text = last.Wrapping.text in
            text <> ""
            && text.[String.length text - 1] <> ' '
            && text.[String.length text - 1] <> '\t'
        | [] -> false)
    | None -> false
  in
  if needs_space then
    push_local_link_label_span writer (span " " "")

let start_pending_inline_line writer =
  if
    (writer.pending_marker_line || writer.needs_newline)
    && not (in_table_cell writer)
  then (
    push_line writer Wrapping.empty_line;
    writer.needs_newline <- false)

let push_link writer dest_url source =
  start_pending_inline_line writer;
  let style_label = writer.is_hidden_link_destination dest_url in
  if style_label then push_inline_style writer writer.styles.link;
  let verbatim_destination =
    (not style_label) && not (is_local_path_like_link dest_url)
  in
  writer.link <-
    Some
      { destination = dest_url;
        source;
        verbatim_destination;
        style_label;
        has_visible_label = false;
        local_target_display =
          (if (not style_label) && not verbatim_destination then
             Some
               (Option.value
                  (render_local_link_target dest_url writer.cwd)
                  ~default:dest_url)
           else if
             verbatim_destination
             && sidebar_file_link dest_url <> None
           then Some dest_url
           else None);
        local_label = [] }

let push_link_target writer span_value destination source =
  match sidebar_file_link destination with
  | Some link ->
      let width = Wrapping.display_width span_value.Wrapping.text in
      push_inline_span writer span_value;
      annotate_document_target writer link source width
  | None ->
      let target =
        { Table.hl_line = line_of_spans [ span_value ];
          hyperlinks =
            [ { Table.columns =
                  ( 0,
                    Wrapping.display_width span_value.Wrapping.text );
                destination } ] }
      in
      if in_table_cell writer then
        match writer.table_state with
        | Some state -> (
            match state.Table.current_cell with
            | Some cell -> Table.push_annotated cell target []
            | None -> ())
        | None -> ()
      else push_annotated writer target

let pop_link writer =
  match writer.link with
  | None -> ()
  | Some link ->
      writer.link <- None;
      if
        link.style_label && not link.has_visible_label
        && sidebar_file_link link.destination <> None
      then
        link.local_target_display <-
          Some
            (Option.value
               (render_local_link_target link.destination writer.cwd)
               ~default:link.destination);
      if link.style_label then pop_inline_style writer;
      let formatted_path =
        link.local_target_display <> None
        && not link.verbatim_destination
      in
      let has_label =
        List.exists
          (fun (s : span) ->
            Table.trim_whitespace s.Wrapping.text <> "")
          link.local_label
      in
      let label_is_target =
        has_label
        &&
        match link.local_target_display with
        | Some display ->
            String.concat ""
              (List.map
                 (fun (s : span) -> s.Wrapping.text)
                 link.local_label)
            = display
        | None -> false
      in
      let target_style =
        if formatted_path then writer.styles.code
        else writer.styles.link
      in
      (* Restore link for label styling helpers. *)
      writer.link <- Some link;
      let target_width =
        if has_label || link.verbatim_destination then
          push_link_label writer link.local_label
            (if label_is_target then Some target_style else None)
        else 0
      in
      writer.link <- None;
      if label_is_target then
        (match sidebar_file_link link.destination with
         | Some path ->
             annotate_document_target writer path link.source
               target_width
         | None -> ())
      else if
        link.verbatim_destination
        || ((not link.has_visible_label)
            && markdown_destination link.destination <> None)
      then (
        push_inline_span writer (span " (" "");
        push_link_target writer
          (span link.destination writer.styles.link)
          link.destination link.source;
        push_inline_span writer (span ")" ""))
      else
        (match link.local_target_display with
         | Some display ->
             if has_label then
               push_inline_span writer (span " (" "");
             let style =
               let current = current_inline_style writer in
               if current = "" then writer.styles.code
               else current ^ "+" ^ writer.styles.code
             in
             push_link_target writer (span display style)
               link.destination link.source;
             if has_label then
               push_inline_span writer (span ")" "")
         | None -> ());
      if formatted_path && not (in_table_cell writer) then
        writer.line_ends_with_local_link_target <- true

(* -- Block handlers -- *)

let start_paragraph writer =
  if not (in_table_cell writer) then (
    if writer.needs_newline then push_blank_line writer;
    push_line writer Wrapping.empty_line;
    writer.needs_newline <- false;
    writer.in_paragraph <- true)

let end_paragraph writer =
  if not (in_table_cell writer) then (
    writer.needs_newline <- true;
    writer.in_paragraph <- false;
    writer.pending_marker_line <- false)

let heading_level_number = function
  | Parser.H1 -> 1
  | Parser.H2 -> 2
  | Parser.H3 -> 3
  | Parser.H4 -> 4
  | Parser.H5 -> 5
  | Parser.H6 -> 6

let start_heading writer level =
  if not (in_table_cell writer) then (
    if writer.needs_newline then (
      push_line writer Wrapping.empty_line;
      writer.needs_newline <- false);
    let heading_style =
      match level with
      | Parser.H1 -> writer.styles.h1
      | Parser.H2 -> writer.styles.h2
      | Parser.H3 -> writer.styles.h3
      | Parser.H4 -> writer.styles.h4
      | Parser.H5 -> writer.styles.h5
      | Parser.H6 -> writer.styles.h6
    in
    let content =
      String.make (heading_level_number level) '#' ^ " "
    in
    push_line writer
      (line_of_spans [ span content heading_style ]);
    push_inline_style writer heading_style;
    writer.needs_newline <- false)

let end_heading writer =
  if not (in_table_cell writer) then (
    writer.needs_newline <- true;
    pop_inline_style writer)

let start_blockquote writer =
  if not (in_table_cell writer) then (
    if writer.needs_newline then (
      push_blank_line writer;
      writer.needs_newline <- false);
    writer.indent_stack <-
      writer.indent_stack
      @ [ indent_context_new [ span "> " "" ] None false ])

let end_blockquote writer =
  if not (in_table_cell writer) then (
    (match List.rev writer.indent_stack with
     | _ :: rest -> writer.indent_stack <- List.rev rest
     | [] -> ());
    writer.needs_newline <- true)

let soft_break writer =
  if buffer_link_label writer "\n" then
    push_local_link_label_break writer
  else if in_table_cell writer then
    push_span_to_table_cell writer
      (span " " (current_inline_style writer))
  else if writer.line_ends_with_local_link_target then (
    writer.pending_local_link_soft_break <- true;
    writer.line_ends_with_local_link_target <- false)
  else (
    writer.line_ends_with_local_link_target <- false;
    push_line writer Wrapping.empty_line)

let hard_break writer =
  if buffer_link_label writer "\n" then
    push_local_link_label_break writer
  else (
    writer.line_ends_with_local_link_target <- false;
    if in_table_cell writer then push_table_cell_hard_break writer
    else push_line writer Wrapping.empty_line)

let start_list writer index =
  if writer.list_indices = [] && writer.needs_newline then
    push_line writer Wrapping.empty_line;
  writer.list_indices <- writer.list_indices @ [ index ];
  writer.list_needs_blank_before_next_item <-
    writer.list_needs_blank_before_next_item @ [ false ];
  if writer.list_spacing = Uniform then (
    writer.uniform_list_has_item <-
      writer.uniform_list_has_item @ [ false ];
    writer.uniform_list_multiline <-
      writer.uniform_list_multiline @ [ false ])

let end_list writer =
  flush_current_line writer;
  (match List.rev writer.uniform_list_has_item with
   | _ :: rest -> writer.uniform_list_has_item <- List.rev rest
   | [] -> ());
  (match List.rev writer.uniform_list_multiline with
   | _ :: rest -> writer.uniform_list_multiline <- List.rev rest
   | [] -> ());
  (match List.rev writer.list_indices with
   | _ :: rest -> writer.list_indices <- List.rev rest
   | [] -> ());
  (match List.rev writer.list_needs_blank_before_next_item with
   | _ :: rest ->
       writer.list_needs_blank_before_next_item <- List.rev rest
   | [] -> ());
  writer.needs_newline <- true

let start_item writer =
  let after_multiline =
    match List.rev writer.list_needs_blank_before_next_item with
    | last :: rest ->
        writer.list_needs_blank_before_next_item <-
          List.rev (false :: rest);
        last
    | [] -> false
  in
  flush_current_line writer;
  let separate =
    match writer.list_spacing with
    | After_multiline -> after_multiline
    | Compact -> false
    | Uniform -> (
        match List.rev writer.uniform_list_has_item with
        | last :: _ -> last
        | [] -> false)
  in
  if separate then push_blank_line writer;
  (match List.rev writer.uniform_list_has_item with
   | _ :: rest ->
       writer.uniform_list_has_item <- List.rev (true :: rest)
   | [] -> ());
  writer.list_item_start_line_counts <-
    writer.list_item_start_line_counts @ [ List.length writer.text ];
  writer.pending_marker_line <- true;
  let depth = List.length writer.list_indices in
  let is_ordered =
    match List.rev writer.list_indices with
    | Some _ :: _ -> true
    | _ -> false
  in
  let width = (depth * 4) - 3 in
  let marker =
    match List.rev writer.list_indices with
    | None :: _ ->
        Some
          [ span
              (String.make (max 0 (width - 1)) ' '
               ^ if !lists_enabled then "\xe2\x80\xa2 "
                 else "- ")
              writer.styles.unordered_list_marker ]
    | Some index :: rest ->
        writer.list_indices <-
          List.rev (Some (index + 1) :: rest);
        let number = string_of_int index in
        Some
          [ span
              (String.make
                 (max 0 (width - String.length number))
                 ' '
               ^ number ^ ". ")
              writer.styles.ordered_list_marker ]
    | [] -> None
  in
  let indent_prefix =
    if depth = 0 then []
    else
      let indent_len = if is_ordered then width + 2 else width + 1 in
      [ span (String.make indent_len ' ') "" ]
  in
  writer.indent_stack <-
    writer.indent_stack
    @ [ indent_context_new indent_prefix marker true ];
  writer.needs_newline <- false

let task_list_marker writer checked =
  let rec find_list = function
    | [] -> None
    | ctx :: rest ->
        if ctx.is_list then Some ctx else find_list rest
  in
  match find_list (List.rev writer.indent_stack) with
  | None -> ()
  | Some context -> (
      match context.marker with
      | Some spans -> (
          match List.rev spans with
          | last :: rest ->
              let text = last.Wrapping.text in
              let bullet = "\xe2\x80\xa2 " in
              let prefix =
                if
                  String.length text >= String.length bullet
                  && String.sub text
                       (String.length text - String.length bullet)
                       (String.length bullet)
                     = bullet
                then
                  String.sub text 0
                    (String.length text - String.length bullet)
                else text
              in
              let checkbox =
                if checked then "\xe2\x98\x91" else "\xe2\x98\x90"
              in
              let marker =
                List.rev
                  ({ last with
                     Wrapping.text = prefix ^ checkbox ^ " " }
                   :: rest)
              in
              context.marker <- Some marker;
              context.prefix <-
                [ span
                    (String.make (spans_display_width marker) ' ')
                    "" ];
              context.copy_marker <-
                context.copy_marker
                ^ (if checked then "[x] " else "[ ] ")
          | [] -> ())
      | None -> ())

let start_codeblock writer lang indent =
  flush_current_line writer;
  let first_item_block =
    writer.pending_marker_line
    &&
    match List.rev writer.indent_stack with
    | ctx :: _ -> ctx.is_list
    | [] -> false
  in
  if
    writer.text <> []
    && (writer.list_spacing = After_multiline
        || not first_item_block)
  then push_blank_line writer;
  writer.in_code_block <- true;
  let lang =
    match lang with
    | Some info ->
        let token =
          match
            List.find_opt
              (fun part -> part <> "")
              (String.split_on_char ' '
                 (String.concat " "
                    (String.split_on_char ','
                       (String.concat " "
                          (String.split_on_char '\t' info)))))
          with
          | Some token -> token
          | None -> ""
        in
        if token = "" then None else Some token
    | None -> None
  in
  writer.code_block_lang <- lang;
  writer.code_block_buffer <- "";
  writer.indent_stack <-
    writer.indent_stack
    @ [ indent_context_new
          [ Option.value indent ~default:(span "" "") ]
          None false ];
  writer.needs_newline <- true

let end_codeblock writer _range =
  (match writer.code_block_lang with
   | Some lang ->
       writer.code_block_lang <- None;
       let code = writer.code_block_buffer in
       writer.code_block_buffer <- "";
       if code <> "" then
         let highlighted =
           Highlight.highlight_code_to_lines code lang
         in
         List.iter
           (fun hl_line ->
             push_line writer Wrapping.empty_line;
             List.iter
               (fun (s : Highlight.span) ->
                 push_span writer
                   (span s.Highlight.text
                      (style_name_of_color
                         s.Highlight.span_style.Highlight.fg)))
               hl_line)
           highlighted
   | None -> ());
  writer.needs_newline <- true;
  writer.in_code_block <- false;
  writer.fence_start <- None;
  match List.rev writer.indent_stack with
  | _ :: rest -> writer.indent_stack <- List.rev rest
  | [] -> ()

let available_table_width writer column_count =
  Option.map
    (fun wrap_width ->
      let prefix_width =
        spans_display_width
          (prefix_spans writer writer.pending_marker_line)
      in
      let reserved =
        prefix_width
        + (max 0 (column_count - 1) * Table.table_column_gap)
        + (column_count * Table.table_cell_padding * 2)
      in
      max 0 (wrap_width - reserved))
    writer.wrap_width

let available_record_width writer =
  Option.map
    (fun wrap_width ->
      let prefix_width =
        spans_display_width
          (prefix_spans writer writer.pending_marker_line)
      in
      max 0 (wrap_width - prefix_width))
    writer.wrap_width

let start_table writer alignments =
  flush_current_line writer;
  if writer.needs_newline then (
    push_blank_line writer;
    writer.needs_newline <- false);
  writer.table_state <- Some (Table.table_state_new alignments)

let end_table writer =
  match writer.table_state with
  | None -> ()
  | Some state ->
      writer.table_state <- None;
      let header_style =
        let from_scopes =
          Highlight.foreground_style_for_scopes
            [ "entity.name.type"; "support.type"; "variable" ]
        in
        match from_scopes with
        | Some style ->
            style_name_of_color style.Highlight.fg ^ "+bold"
        | None -> writer.styles.strong
      in
      let rendered =
        Table.render_table_lines state
          ~available_width:
            (available_table_width writer
               (List.length state.Table.alignments))
          ~available_record_width:(available_record_width writer)
          ~header_style ~separator_style:"table_separator"
      in
      let pending = ref writer.pending_marker_line in
      List.iter
        (fun line ->
          if rendered.Table.table_lines_prewrapped then
            push_prewrapped_line writer line !pending
          else (
            push_hyperlink_line writer line;
            flush_current_line writer);
          pending := false)
        rendered.Table.table_lines;
      writer.pending_marker_line <- false;
      List.iter
        (fun line ->
          push_hyperlink_line writer line;
          flush_current_line writer)
        rendered.Table.spillover_lines;
      writer.needs_newline <- true

let start_table_head writer =
  match writer.table_state with
  | Some state ->
      state.Table.in_header <- true;
      state.Table.current_row <- Some []
  | None -> ()

let flush_current_cell state =
  match state.Table.current_cell with
  | Some cell ->
      state.Table.current_cell <- None;
      state.Table.current_row <-
        Some
          (Option.value state.Table.current_row ~default:[]
           @ [ cell ])
  | None -> ()

let end_table_head writer =
  match writer.table_state with
  | None -> ()
  | Some state ->
      flush_current_cell state;
      (match state.Table.current_row with
       | Some row ->
           state.Table.current_row <- None;
           state.Table.header <- Some row
       | None -> ());
      state.Table.in_header <- false

let has_table_row_boundary_pipe writer range =
  let start, end_ = range in
  if start < 0 || end_ > String.length writer.input then false
  else
    let source =
      String.trim
        (String.sub writer.input start (end_ - start))
    in
    source <> ""
    && (source.[0] = '|' || source.[String.length source - 1] = '|')

let start_table_row writer source_range =
  let has_pipe = has_table_row_boundary_pipe writer source_range in
  match writer.table_state with
  | Some state ->
      state.Table.current_row <- Some [];
      state.Table.current_row_has_table_pipe_syntax <- has_pipe
  | None -> ()

let end_table_row writer =
  match writer.table_state with
  | None -> ()
  | Some state ->
      flush_current_cell state;
      (match state.Table.current_row with
       | Some row ->
           state.Table.current_row <- None;
           if state.Table.in_header then
             state.Table.header <- Some row
           else
             state.Table.rows <-
               state.Table.rows
               @ [ { Table.row_cells = row;
                     has_table_pipe_syntax =
                       state.Table.current_row_has_table_pipe_syntax } ]
       | None -> ());
      state.Table.current_row_has_table_pipe_syntax <- false

let start_table_cell writer =
  match writer.table_state with
  | Some state ->
      state.Table.current_cell <- Some (Table.table_cell_default ())
  | None -> ()

let end_table_cell writer =
  match writer.table_state with
  | Some state -> flush_current_cell state
  | None -> ()

(* -- Inline/text handlers -- *)

let text_event writer text source =
  if buffer_link_label writer text then
    let style = current_inline_style writer in
    List.iteri
      (fun index line ->
        if index > 0 then push_local_link_label_break writer;
        push_local_link_label_span writer (span line style))
      (String.split_on_char '\n' text)
  else (
    writer.line_ends_with_local_link_target <- false;
    if in_table_cell writer then
      push_text_to_table_cell writer text source
    else (
      if writer.pending_marker_line then
        push_line writer Wrapping.empty_line;
      writer.pending_marker_line <- false;
      if writer.in_code_block && writer.code_block_lang <> None then
        writer.code_block_buffer <-
          writer.code_block_buffer ^ text
      else (
        (if writer.in_code_block && not writer.needs_newline then
          let has_content =
            match writer.current_line_content with
            | Some line ->
                line.Table.hl_line.Wrapping.spans <> []
            | None -> (
                match List.rev writer.text with
                | last :: _ ->
                    last.Table.hl_line.Wrapping.spans <> []
                | [] -> false)
          in
          if has_content then push_line writer Wrapping.empty_line);
        List.iteri
          (fun i line ->
            if writer.needs_newline then (
              push_line writer Wrapping.empty_line;
              writer.needs_newline <- false);
            if i > 0 then push_line writer Wrapping.empty_line;
            let style = current_inline_style writer in
            push_annotated writer
              (annotate_text_span writer line style
                 (source + i)))
          (String.split_on_char '\n' text);
        writer.needs_newline <- false)))

let code_event writer code =
  if buffer_link_label writer code then
    push_local_link_label_span writer
      (span code writer.styles.code)
  else (
    writer.line_ends_with_local_link_target <- false;
    if in_table_cell writer then
      push_span_to_table_cell writer (span code writer.styles.code)
    else (
      start_pending_inline_line writer;
      push_span writer (span code writer.styles.code)))

let html_event writer html inline =
  if buffer_link_label writer html then
    let style = current_inline_style writer in
    List.iteri
      (fun index line ->
        if index > 0 then push_local_link_label_break writer;
        push_local_link_label_span writer (span line style))
      (String.split_on_char '\n' html);
    if not inline then push_local_link_label_break writer
  else (
    writer.line_ends_with_local_link_target <- false;
    if in_table_cell writer then (
      let style = current_inline_style writer in
      List.iteri
        (fun i line ->
          if i > 0 then push_table_cell_hard_break writer;
          push_span_to_table_cell writer (span line style))
        (String.split_on_char '\n' html);
      if not inline then push_table_cell_hard_break writer)
    else (
      writer.pending_marker_line <- false;
      List.iteri
        (fun i line ->
          if writer.needs_newline then (
            push_line writer Wrapping.empty_line;
            writer.needs_newline <- false);
          if i > 0 then push_line writer Wrapping.empty_line;
          push_span writer
            (span line (current_inline_style writer)))
        (String.split_on_char '\n' html);
      writer.needs_newline <- not inline))

let prepare_for_event writer event =
  if writer.pending_local_link_soft_break then
    let stays_inline =
      match event with
      | Parser.Text text ->
          let trimmed =
            let rec drop idx =
              if
                idx < String.length text
                && (text.[idx] = ' ' || text.[idx] = '\t')
              then drop (idx + 1)
              else
                String.sub text idx (String.length text - idx)
            in
            drop 0
          in
          trimmed <> "" && trimmed.[0] = ':'
      | _ -> false
    in
    writer.pending_local_link_soft_break <- false;
    if not stays_inline then push_line writer Wrapping.empty_line

let start_tag writer tag range item_prefix =
  match tag with
  | Parser.Paragraph -> start_paragraph writer
  | Parser.Heading level -> start_heading writer level
  | Parser.Block_quote -> start_blockquote writer
  | Parser.Code_block lang ->
      let indent =
        if lang = None then Some (span "    " "") else None
      in
      start_codeblock writer lang indent;
      writer.fence_start <-
        (match lang with Some _ -> Some (fst range) | None -> None)
  | Parser.List_tag start -> start_list writer start
  | Parser.Item ->
      start_item writer;
      (match item_prefix with
       | Some prefix when !lists_enabled ->
           let start, _ = range in
           if prefix.prefix_end > start then
             let source =
               String.sub writer.input start
                 (min (prefix.prefix_end - start)
                    (String.length writer.input - start))
             in
             let first_line =
               match String.split_on_char '\n' source with
               | first :: _ -> String.trim first
               | [] -> ""
             in
             let marker =
               match String.index_opt first_line ' ' with
               | Some idx ->
                   String.trim
                     (String.sub first_line (idx + 1)
                        (String.length first_line - idx - 1))
               | None -> ""
             in
             (match marker with
              | "[ ]" ->
                  writer.last_task_marker_end <- prefix.prefix_end;
                  task_list_marker writer false;
                  if prefix.own_line then
                    push_line writer Wrapping.empty_line
              | "[x]" | "[X]" ->
                  writer.last_task_marker_end <- prefix.prefix_end;
                  task_list_marker writer true;
                  if prefix.own_line then
                    push_line writer Wrapping.empty_line
              | _ -> ())
       | _ -> ())
  | Parser.Emphasis -> push_inline_style writer writer.styles.emphasis
  | Parser.Strong -> push_inline_style writer writer.styles.strong
  | Parser.Strikethrough ->
      push_inline_style writer writer.styles.strikethrough
  | Parser.Link_tag dest_url -> push_link writer dest_url (fst range)
  | Parser.Image_tag _ -> writer.image_depth <- writer.image_depth + 1
  | Parser.Table_tag alignments -> start_table writer alignments
  | Parser.Table_head -> start_table_head writer
  | Parser.Table_row -> start_table_row writer range
  | Parser.Table_cell_tag -> start_table_cell writer
  | Parser.Html_block -> ()

let end_tag writer tag range =
  match tag with
  | Parser.Paragraph -> end_paragraph writer
  | Parser.Heading _ -> end_heading writer
  | Parser.Block_quote ->
      flush_current_line writer;
      end_blockquote writer
  | Parser.Code_block _ -> end_codeblock writer range
  | Parser.List_tag _ -> end_list writer
  | Parser.Item ->
      if writer.pending_marker_line then
        push_line writer Wrapping.empty_line;
      flush_current_line writer;
      let start_line_count =
        match List.rev writer.list_item_start_line_counts with
        | last :: rest ->
            writer.list_item_start_line_counts <- List.rev rest;
            last
        | [] -> 0
      in
      if List.length writer.text - start_line_count > 1 then
        (match List.rev writer.list_needs_blank_before_next_item with
         | _ :: rest ->
             writer.list_needs_blank_before_next_item <-
               List.rev (true :: rest)
         | [] -> ());
      (match List.rev writer.indent_stack with
       | _ :: rest -> writer.indent_stack <- List.rev rest
       | [] -> ());
      writer.pending_marker_line <- false
  | Parser.Emphasis | Parser.Strong | Parser.Strikethrough -> pop_inline_style writer
  | Parser.Link_tag _ -> pop_link writer
  | Parser.Image_tag _ ->
      writer.image_depth <- max 0 (writer.image_depth - 1)
  | Parser.Table_tag _ -> end_table writer
  | Parser.Table_head -> end_table_head writer
  | Parser.Table_row -> end_table_row writer
  | Parser.Table_cell_tag -> end_table_cell writer
  | Parser.Html_block -> ()

let handle_event writer event range item_prefix =
  prepare_for_event writer event;
  match event with
  | Parser.Start tag -> start_tag writer tag range item_prefix
  | Parser.End tag -> end_tag writer tag range
  | Parser.Text text -> text_event writer text (fst range)
  | Parser.Code code -> code_event writer code
  | Parser.Soft_break -> soft_break writer
  | Parser.Hard_break -> hard_break writer
  | Parser.Rule ->
      flush_current_line writer;
      if writer.text <> [] then push_blank_line writer;
      push_line writer
        (line_of_spans
           [ span "\xe2\x80\x94\xe2\x80\x94\xe2\x80\x94" "" ]);
      writer.needs_newline <- true
  | Parser.Html html -> html_event writer html false
  | Parser.Inline_html html -> html_event writer html true
  | Parser.Task_list_marker checked ->
      if fst range >= writer.last_task_marker_end then (
        writer.last_task_marker_end <- snd range;
        task_list_marker writer checked;
        if writer.current_line_content = None then
          push_line writer Wrapping.empty_line)

let run writer events =
  List.iter
    (fun (event, range) -> handle_event writer event range None)
    events;
  flush_current_line writer

let file_links input _cwd =
  let events = Parser.parse_markdown input in
  let literal_depth = ref 0 in
  let links = ref [] in
  List.iter
    (fun (event, _) ->
      match event with
      | Parser.Start (Parser.Link_tag dest) | Parser.Start (Parser.Image_tag dest) ->
          (match sidebar_file_link dest with
           | Some link -> links := !links @ [ link ]
           | None -> ());
          incr literal_depth
      | Parser.Start (Parser.Code_block _) -> incr literal_depth
      | Parser.End (Parser.Link_tag _) | Parser.End (Parser.Image_tag _)
      | Parser.End (Parser.Code_block _) ->
          literal_depth := max 0 (!literal_depth - 1)
      | Parser.Text text when !literal_depth = 0 ->
          links := !links @ bare_file_ranges text
      | _ -> ())
    events;
  List.filter
    (fun link -> file_link_target link <> Folder_target)
    !links

let literal_ranges input on_container =
  let events = Parser.parse_markdown input in
  let literals = ref [] in
  List.iter
    (fun (event, range) ->
      match event with
      | Parser.Code _ | Parser.Html _ | Parser.Inline_html _
      | Parser.Start (Parser.Code_block _ | Parser.Link_tag _ | Parser.Image_tag _) ->
          literals := !literals @ [ range ]
      | Parser.Start tag -> on_container tag range
      | _ -> ())
    events;
  List.sort (fun a b -> compare (fst a) (fst b)) !literals

(* -- Render entries -- *)

let never_hide_link_destination _destination = false

let render_markdown_lines_with_list_spacing input width cwd
    is_hidden_link_destination list_spacing =
  let writer =
    writer_new input width cwd is_hidden_link_destination
  in
  writer.list_spacing <- list_spacing;
  run writer (Parser.parse_markdown input);
  writer.text

let render_markdown_lines_with_width_cwd_and_hidden_link_destinations
    input width cwd is_hidden_link_destination =
  render_markdown_lines_with_list_spacing input width cwd
    is_hidden_link_destination After_multiline

let render_markdown_lines_with_width_and_cwd input width cwd =
  render_markdown_lines_with_width_cwd_and_hidden_link_destinations
    input width cwd never_hide_link_destination

let render_markdown_text_with_width_and_cwd input width cwd =
  List.map
    (fun line -> line.Table.hl_line)
    (render_markdown_lines_with_width_and_cwd input width cwd)

let render_markdown_text_with_width input width =
  render_markdown_text_with_width_and_cwd input width
    (try Some (Sys.getcwd ()) with _ -> None)

let render_markdown_text input =
  render_markdown_text_with_width input None
