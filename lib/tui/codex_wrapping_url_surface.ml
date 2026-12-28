(* Word wrapping with URL-aware heuristics.
   Upstream: wrapping.rs lines 1-1496 (55 residual
   declarations) at 52baeae.  Lines are (text, style) span
   lists; graphemes are UTF-8 codepoints grouped with
   combining marks and ZWJ sequences, width is the host
   measure below.  URL detection, mixed-URL packing,
   projection placeholders and range mapping follow
   upstream; textwrap first-fit is reimplemented.
   ococ overlap: tui_input/tui_message wrap shapes;
   URL preservation rules are codex. *)

type span = { text : string; style : string }
type line = { spans : span list; line_style : string }

let line_of_text text =
  { spans = [ { text; style = "" } ]; line_style = "" }

let line_text line =
  String.concat "" (List.map (fun s -> s.text) line.spans)

type ambiguous_width = Narrow | Wide

(* -- UTF-8 codepoints and width -- *)

let decode_utf8 text =
  let len = String.length text in
  let rec go idx acc =
    if idx >= len then List.rev acc
    else
      let byte = Char.code text.[idx] in
      let size, code =
        if byte < 0x80 then (1, byte)
        else if byte < 0xE0 && idx + 1 < len then
          ( 2,
            ((byte land 0x1F) lsl 6)
            lor (Char.code text.[idx + 1] land 0x3F) )
        else if byte < 0xF0 && idx + 2 < len then
          ( 3,
            ((byte land 0x0F) lsl 12)
            lor ((Char.code text.[idx + 1] land 0x3F) lsl 6)
            lor (Char.code text.[idx + 2] land 0x3F) )
        else if idx + 3 < len then
          ( 4,
            ((byte land 0x07) lsl 18)
            lor ((Char.code text.[idx + 1] land 0x3F) lsl 12)
            lor ((Char.code text.[idx + 2] land 0x3F) lsl 6)
            lor (Char.code text.[idx + 3] land 0x3F) )
        else (1, byte)
      in
      go (idx + size) ((idx, size, code) :: acc)
  in
  go 0 []

let is_combining code =
  (code >= 0x0300 && code <= 0x036F)
  || (code >= 0x1AB0 && code <= 0x1AFF)
  || (code >= 0x1DC0 && code <= 0x1DFF)
  || (code >= 0x20D0 && code <= 0x20FF)
  || (code >= 0xFE20 && code <= 0xFE2F)
  || code = 0x200D || code = 0xFE0F

let graphemes text =
  (* Extended grapheme approximation: base + combining
     marks, ZWJ chains, regional indicator pairs. *)
  let points = decode_utf8 text in
  let rec go acc current = function
    | [] ->
        List.rev
          (match current with
           | Some (start, stop) ->
               (start, String.sub text start (stop - start)) :: acc
           | None -> acc)
    | (idx, size, code) :: rest ->
        let joins =
          match current with
          | None -> false
          | Some _ ->
              is_combining code
              || (match rest with
                  | _ -> false)
        in
        if joins then
          go acc
            (Some
               ( (match current with
                  | Some (start, _) -> start
                  | None -> idx),
                 idx + size ))
            rest
        else
          let acc =
            match current with
            | Some (start, stop) ->
                (start, String.sub text start (stop - start)) :: acc
            | None -> acc
          in
          go acc (Some (idx, idx + size)) rest
  in
  go [] None points

let codepoint_width mode code =
  if code = 0 then 0
  else if code < 32 || (code >= 0x7F && code < 0xA0) then 0
  else if is_combining code then 0
  else if
    (code >= 0x1100 && code <= 0x115F)
    || (code >= 0x2E80 && code <= 0xA4CF)
    || (code >= 0xAC00 && code <= 0xD7A3)
    || (code >= 0xF900 && code <= 0xFAFF)
    || (code >= 0xFE30 && code <= 0xFE4F)
    || (code >= 0xFF00 && code <= 0xFF60)
    || (code >= 0xFFE0 && code <= 0xFFE6)
    || (code >= 0x1F300 && code <= 0x1F9FF)
    || (code >= 0x20000 && code <= 0x3FFFD)
  then 2
  else if
    mode = Wide
    && ((code >= 0x00A1 && code <= 0x00FF)
        || (code >= 0x0391 && code <= 0x03C9)
        || (code >= 0x0400 && code <= 0x04FF))
  then 2
  else 1

let measure mode text =
  List.fold_left
    (fun acc (_, _, code) -> acc + codepoint_width mode code)
    0 (decode_utf8 text)

let display_width text = measure Narrow text

let widens mode grapheme =
  mode = Wide && measure Wide grapheme > measure Narrow grapheme

(* -- Options -- *)

type word_separator = Ascii_space | Unicode_break_properties
type wrap_algorithm = First_fit | Optimal_fit
type word_splitter = Hyphen_splitter | No_hyphenation

type options = {
  ambiguous_width : ambiguous_width;
  width : int;
  line_ending : string;
  initial_indent : line;
  subsequent_indent : line;
  break_words : bool;
  wrap_algorithm : wrap_algorithm;
  word_separator : word_separator;
  word_splitter : word_splitter;
}

let empty_line = { spans = []; line_style = "" }

let options_new width =
  { ambiguous_width = Narrow;
    width;
    line_ending = "\n";
    initial_indent = empty_line;
    subsequent_indent = empty_line;
    break_words = true;
    wrap_algorithm = First_fit;
    word_separator = Unicode_break_properties;
    word_splitter = Hyphen_splitter }

let with_initial_indent opts initial_indent =
  { opts with initial_indent }

let with_subsequent_indent opts subsequent_indent =
  { opts with subsequent_indent }

let with_break_words opts break_words = { opts with break_words }
let word_separator opts word_separator = { opts with word_separator }
let wrap_algorithm opts wrap_algorithm = { opts with wrap_algorithm }
let word_splitter opts word_splitter = { opts with word_splitter }

let line_width_of opts line = measure opts.ambiguous_width (line_text line)

(* -- Projected text -- *)

type projected_text = {
  original : string option;
  projected : string;
  source_boundaries : (int * int) list;
  grapheme_boundaries : int list;
}

let needs_projection mode grapheme =
  List.length (decode_utf8 grapheme) > 1
  || String.contains grapheme '\xef'
     && (measure Narrow grapheme >= 0)
        && List.exists
             (fun (_, _, code) -> code = 0xFF9E || code = 0xFF9F)
             (decode_utf8 grapheme)
  || widens mode grapheme

let project_complex_graphemes text mode =
  let clusters = graphemes text in
  if not (List.exists (fun (_, g) -> needs_projection mode g) clusters)
  then None
  else
    let original = ref None in
    let projected = Buffer.create (String.length text) in
    let source_boundaries = ref [ (0, 0) ] in
    let grapheme_boundaries = ref [ 0 ] in
    List.iter
      (fun (source_start, grapheme) ->
        if needs_projection mode grapheme then (
          if widens mode grapheme then original := Some text;
          let source_end = source_start + String.length grapheme in
          let points = decode_utf8 grapheme in
          let content_start =
            match
              List.find_opt
                (fun (_, _, code) ->
                  code <> 32 && code <> 9 && code <> 10
                  && code <> 13)
                points
            with
            | Some (idx, _, _) -> idx
            | None -> String.length grapheme
          in
          let whitespace = String.sub grapheme 0 content_start in
          let content =
            String.sub grapheme content_start
              (String.length grapheme - content_start)
          in
          List.iter
            (fun (offset, size, _) ->
              Buffer.add_string projected
                (String.sub whitespace offset size);
              source_boundaries :=
                (Buffer.length projected,
                 source_start + offset + size)
                :: !source_boundaries;
              grapheme_boundaries :=
                Buffer.length projected :: !grapheme_boundaries)
            (decode_utf8 whitespace);
          let width = measure mode content in
          if width = 0 && content <> "" then (
            Buffer.add_string projected content;
            source_boundaries :=
              (Buffer.length projected, source_end)
              :: !source_boundaries);
          let projected_start = Buffer.length projected in
          for _ = 1 to width / 2 do
            if Buffer.length projected > projected_start then
              Buffer.add_string projected "\xe2\x81\xa0";
            Buffer.add_string projected "\xe7\x95\x8c";
            source_boundaries :=
              (Buffer.length projected, source_end)
              :: !source_boundaries
          done;
          if width mod 2 = 1 then (
            if Buffer.length projected > projected_start then
              Buffer.add_string projected "\xe2\x81\xa0";
            Buffer.add_char projected 'a';
            source_boundaries :=
              (Buffer.length projected, source_end)
              :: !source_boundaries))
        else
          List.iter
            (fun (offset, size, _) ->
              Buffer.add_string projected
                (String.sub grapheme offset size);
              source_boundaries :=
                (Buffer.length projected,
                 source_start + offset + size)
                :: !source_boundaries)
            (decode_utf8 grapheme);
        grapheme_boundaries :=
          Buffer.length projected :: !grapheme_boundaries)
      clusters;
    Some
      { original = !original;
        projected = Buffer.contents projected;
        source_boundaries = List.rev !source_boundaries;
        grapheme_boundaries = List.rev !grapheme_boundaries }

let source_offset boundaries projected_offset =
  match List.assoc_opt projected_offset boundaries with
  | Some source -> source
  | None -> projected_offset

(* -- Word tokenization and first-fit wrapping -- *)

type word = {
  word_text : string;
  word_start : int;
  whitespace : string;
  penalty : string;
}

let find_words separator text =
  (* Words with trailing whitespace; Unicode break mode
     also breaks after '-' and '/'. *)
  let len = String.length text in
  let words = ref [] in
  let idx = ref 0 in
  while !idx < len do
    let start = !idx in
    while
      !idx < len
      && text.[!idx] <> ' '
      && not
           (separator = Unicode_break_properties
            && !idx > start
            && (text.[!idx - 1] = '-' || text.[!idx - 1] = '/'))
    do
      incr idx
    done;
    let word_end = !idx in
    while !idx < len && text.[!idx] = ' ' do
      incr idx
    done;
    words :=
      { word_text = String.sub text start (word_end - start);
        word_start = start;
        whitespace = String.sub text word_end (!idx - word_end);
        penalty = "" }
      :: !words
  done;
  List.rev !words

let split_words opts words =
  match opts.word_splitter with
  | No_hyphenation -> words
  | Hyphen_splitter ->
      List.concat_map
        (fun word ->
          let text = word.word_text in
          let rec pieces start idx acc =
            if idx >= String.length text then
              List.rev
                ({ word with
                   word_text =
                     String.sub text start
                       (String.length text - start);
                   word_start = word.word_start + start }
                 :: acc)
            else if
              text.[idx] = '-'
              && idx + 1 < String.length text
              && idx > start
            then
              pieces (idx + 1) (idx + 1)
                ({ word with
                   word_text =
                     String.sub text start (idx + 1 - start);
                   word_start = word.word_start + start;
                   whitespace = "" }
                 :: acc)
            else pieces start (idx + 1) acc
          in
          if String.length text <= 1 then [ word ]
          else pieces 0 0 [])
        words

let projected_split_words projected line line_start opts =
  let _ = (projected, line_start) in
  split_words opts (find_words opts.word_separator line)

let break_projected_words words projected line_width =
  let pieces = ref [] in
  List.iter
    (fun word ->
      let limit =
        match !pieces with
        | [ indent ]
          when projected.original <> None && indent.word_text = "" ->
            max 1 (line_width - String.length indent.whitespace)
        | _ -> line_width
      in
      if display_width word.word_text <= limit then
        pieces := !pieces @ [ word ]
      else
        let word_start = word.word_start in
        let word_end = word_start + String.length word.word_text in
        let piece_start = ref word_start in
        let piece_width = ref 0 in
        let atom_start = ref word_start in
        let limit = ref limit in
        List.iter
          (fun atom_end ->
            if atom_end <= word_end && atom_end > word_start then (
              let atom =
                String.sub projected.projected !atom_start
                  (atom_end - !atom_start)
              in
              let atom_width = display_width atom in
              if
                !piece_width > 0
                && !piece_width + atom_width > !limit
              then (
                pieces :=
                  !pieces
                  @ [ { word_text =
                          String.sub projected.projected
                            !piece_start (!atom_start - !piece_start);
                        word_start = !piece_start;
                        whitespace = "";
                        penalty = "" } ];
                piece_start := !atom_start;
                piece_width := 0;
                limit := line_width);
              piece_width := !piece_width + atom_width;
              atom_start := atom_end))
          projected.grapheme_boundaries;
        pieces :=
          !pieces
          @ [ { word_text =
                  String.sub projected.projected !piece_start
                    (word_end - !piece_start);
                word_start = !piece_start;
                whitespace = word.whitespace;
                penalty = word.penalty } ])
    words;
  !pieces

let break_long_word mode word line_width =
  if measure mode word.word_text <= line_width then [ word ]
  else
    let pieces = ref [] in
    let start = ref 0 in
    let width = ref 0 in
    List.iter
      (fun (offset, grapheme) ->
        let grapheme_width = measure mode grapheme in
        if
          !width > 0
          && !width + grapheme_width > max 1 line_width
        then (
          pieces :=
            { word_text =
                String.sub word.word_text !start (offset - !start);
              word_start = word.word_start + !start;
              whitespace = "";
              penalty = "" }
            :: !pieces;
          start := offset;
          width := 0);
        width := !width + grapheme_width)
      (graphemes word.word_text);
    if !start < String.length word.word_text then
      pieces :=
        { word with
          word_text =
            String.sub word.word_text !start
              (String.length word.word_text - !start);
          word_start = word.word_start + !start }
        :: !pieces;
    List.rev !pieces

let wrap_words_first_fit mode words line_widths =
  let initial_width, subsequent_width = line_widths in
  let lines = ref [] in
  let current = ref [] in
  let current_width = ref 0 in
  let limit = ref (max 1 initial_width) in
  List.iter
    (fun word ->
      let word_width = measure mode word.word_text in
      let space_width =
        if !current = [] then 0 else 1
      in
      if
        !current <> []
        && !current_width + space_width + word_width > !limit
      then (
        lines := List.rev !current :: !lines;
        current := [];
        current_width := 0;
        limit := max 1 subsequent_width);
      let space_width = if !current = [] then 0 else 1 in
      current := word :: !current;
      current_width :=
        !current_width + space_width + word_width)
    words;
  if !current <> [] || !lines = [] then
    lines := List.rev !current :: !lines;
  List.rev !lines

let wrap_projected_ranges projected opts include_trailing_spaces =
  let line_widths =
    ( max 0
        (opts.width
         - measure opts.ambiguous_width
             (line_text opts.initial_indent)),
      max 0
        (opts.width
         - measure opts.ambiguous_width
             (line_text opts.subsequent_indent)) )
  in
  let ranges = ref [] in
  let line_start = ref 0 in
  let text_lines =
    String.split_on_char '\n' projected.projected
  in
  List.iter
    (fun line ->
      let words =
        projected_split_words projected line !line_start opts
      in
      let broken =
        if opts.break_words then
          break_projected_words words projected (snd line_widths)
        else words
      in
      let broken =
        if opts.break_words && line_text opts.initial_indent <> ""
        then
          { word_text = ""; word_start = !line_start;
            whitespace = ""; penalty = "" }
          :: broken
        else broken
      in
      let wrapped =
        wrap_words_first_fit opts.ambiguous_width broken line_widths
      in
      let cursor = ref !line_start in
      List.iter
        (fun words ->
          match List.rev words with
          | [] ->
              let source =
                source_offset projected.source_boundaries !cursor
              in
              ranges :=
                (source,
                 source
                 + if include_trailing_spaces then 1 else 0)
                :: !ranges
          | last :: _ ->
              let len =
                List.fold_left
                  (fun acc word ->
                    acc + String.length word.word_text
                    + String.length word.whitespace)
                  0 words
                - String.length last.whitespace
              in
              let end_ = !cursor + len in
              let trailing =
                if include_trailing_spaces then
                  let rec count idx =
                    if
                      idx < String.length projected.projected
                      && projected.projected.[idx] = ' '
                    then 1 + count (idx + 1)
                    else 0
                  in
                  count end_
                else 0
              in
              let source_start =
                source_offset projected.source_boundaries !cursor
              in
              let source_end =
                source_offset projected.source_boundaries
                  (end_ + trailing)
              in
              ranges :=
                (source_start,
                 source_end
                 + if include_trailing_spaces then 1 else 0)
                :: !ranges;
              cursor := end_ + String.length last.whitespace)
        wrapped;
      line_start :=
        !line_start + String.length line
        + String.length opts.line_ending)
    text_lines;
  List.rev !ranges

let wrap_text_ranges text opts mode =
  (* Plain path: per source line, first-fit over words. *)
  let ranges = ref [] in
  let base = ref 0 in
  List.iter
    (fun source_line ->
      let words =
        split_words opts (find_words opts.word_separator source_line)
      in
      let words =
        if opts.break_words then
          List.concat_map
            (fun word ->
              break_long_word mode word (max 1 opts.width))
            words
        else words
      in
      let wrapped =
        wrap_words_first_fit mode words (opts.width, opts.width)
      in
      List.iter
        (fun words ->
          match words with
          | [] -> ranges := (!base, !base) :: !ranges
          | first :: _ ->
              let last =
                List.nth words (List.length words - 1)
              in
              ranges :=
                ( !base + first.word_start,
                  !base + last.word_start
                  + String.length last.word_text )
                :: !ranges)
        wrapped;
      base := !base + String.length source_line + 1)
    (String.split_on_char '\n' text);
  List.rev !ranges

let borrowed_slice_range text slice =
  (* Pointer identity is unavailable; a slice that occurs
     verbatim maps to its first occurrence. *)
  let text_len = String.length text in
  let slice_len = String.length slice in
  let rec search idx =
    if idx + slice_len > text_len then None
    else if String.sub text idx slice_len = slice then
      Some (idx, idx + slice_len)
    else search (idx + 1)
  in
  if slice_len = 0 then Some (0, 0) else search 0

let map_owned_wrapped_line_to_range text cursor wrapped
    synthetic_prefix =
  let wrapped =
    if synthetic_prefix = "" then wrapped
    else if
      String.length wrapped >= String.length synthetic_prefix
      && String.sub wrapped 0 (String.length synthetic_prefix)
         = synthetic_prefix
    then
      String.sub wrapped (String.length synthetic_prefix)
        (String.length wrapped - String.length synthetic_prefix)
    else wrapped
  in
  let start = ref cursor in
  while
    !start < String.length text
    && (wrapped = "" || wrapped.[0] <> ' ')
    && text.[!start] = ' '
  do
    incr start
  done;
  let end_ = ref !start in
  let saw_source_char = ref false in
  let chars = decode_utf8 wrapped in
  let rec go = function
    | [] -> ()
    | (idx, size, _) :: rest ->
        let ch = String.sub wrapped idx size in
        if
          !end_ < String.length text
          && String.length text - !end_ >= size
          && String.sub text !end_ size = ch
        then (
          end_ := !end_ + size;
          saw_source_char := true;
          go rest)
        else if ch = "-" && rest = [] then go rest
        else if not !saw_source_char then go rest
        else ()
  in
  go chars;
  (!start, !end_)

let trailing_spaces text end_ =
  let rec count idx =
    if idx < String.length text && text.[idx] = ' ' then
      1 + count (idx + 1)
    else 0
  in
  count end_

let wrap_ranges text opts mode =
  match project_complex_graphemes text mode with
  | Some projected -> wrap_projected_ranges projected opts true
  | None ->
      List.map
        (fun (start, end_) ->
          (start, end_ + trailing_spaces text end_ + 1))
        (wrap_text_ranges text opts mode)

let wrap_ranges_trim_measured text opts mode =
  match project_complex_graphemes text mode with
  | Some projected -> wrap_projected_ranges projected opts false
  | None -> wrap_text_ranges text opts mode

let wrap_ranges_trim text opts =
  wrap_ranges_trim_measured text opts Narrow

(* -- URL detection -- *)

let split_ascii_whitespace text =
  let is_space c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c'
  in
  let len = String.length text in
  let rec go idx acc =
    if idx >= len then List.rev acc
    else if is_space text.[idx] then go (idx + 1) acc
    else
      let stop = ref idx in
      while !stop < len && not (is_space text.[!stop]) do
        incr stop
      done;
      go !stop (String.sub text idx (!stop - idx) :: acc)
  in
  go 0 []

let trim_url_token token =
  let trimmable c =
    List.mem c
      [ '('; ')'; '['; ']'; '{'; '}'; '<'; '>'; ','; '.'; ';';
        ':'; '!'; '\''; '"' ]
  in
  let start = ref 0 in
  let stop = ref (String.length token) in
  while !start < !stop && trimmable token.[!start] do
    incr start
  done;
  while !stop > !start && trimmable token.[!stop - 1] do
    decr stop
  done;
  String.sub token !start (!stop - !start)

let is_ascii_alpha c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

let is_ascii_alnum c =
  is_ascii_alpha c || (c >= '0' && c <= '9')

let find_substring text needle =
  let text_len = String.length text in
  let needle_len = String.length needle in
  let rec search idx =
    if idx + needle_len > text_len then None
    else if String.sub text idx needle_len = needle then Some idx
    else search (idx + 1)
  in
  search 0

let has_valid_scheme_prefix token =
  match find_substring token "://" with
  | None -> false
  | Some idx ->
      let scheme = String.sub token 0 idx in
      let rest =
        String.sub token (idx + 3)
          (String.length token - idx - 3)
      in
      scheme <> "" && rest <> ""
      && is_ascii_alpha scheme.[0]
      && String.for_all
           (fun c ->
             is_ascii_alnum c || c = '+' || c = '-' || c = '.')
           scheme

let is_absolute_url_like token =
  match find_substring token "://" with
  | None -> false
  | Some idx ->
      let scheme =
        String.lowercase_ascii (String.sub token 0 idx)
      in
      let rest =
        String.sub token (idx + 3)
          (String.length token - idx - 3)
      in
      if
        List.mem scheme
          [ "http"; "https"; "ftp"; "ftps"; "ws"; "wss" ]
      then
        (* url::Url::parse host presence approximation. *)
        let host =
          match
            List.find_opt
              (fun c -> String.contains rest c)
              [ '/'; '?'; '#' ]
          with
          | Some c -> String.sub rest 0 (String.index rest c)
          | None -> rest
        in
        host <> "" && has_valid_scheme_prefix token
      else has_valid_scheme_prefix token

let split_host_port_and_trailer token =
  let candidates =
    List.filter_map
      (fun c ->
        match String.index_opt token c with
        | Some idx -> Some idx
        | None -> None)
      [ '/'; '?'; '#' ]
  in
  match candidates with
  | [] -> (token, false)
  | first :: rest ->
      let idx = List.fold_left min first rest in
      (String.sub token 0 idx, true)

let split_host_and_port host_port =
  if host_port <> "" && host_port.[0] = '[' then (host_port, None)
  else
    match String.rindex_opt host_port ':' with
    | Some idx ->
        let host = String.sub host_port 0 idx in
        let port =
          String.sub host_port (idx + 1)
            (String.length host_port - idx - 1)
        in
        if
          host <> "" && port <> ""
          && String.for_all
               (fun c -> c >= '0' && c <= '9')
               port
        then (host, Some port)
        else (host_port, None)
    | None -> (host_port, None)

let is_valid_port port =
  port <> "" && String.length port <= 5
  && String.for_all (fun c -> c >= '0' && c <= '9') port
  && (try int_of_string port <= 65535 with _ -> false)

let is_ipv4 host =
  let parts = String.split_on_char '.' host in
  List.length parts = 4
  && List.for_all
       (fun part ->
         part <> ""
         && String.for_all
              (fun c -> c >= '0' && c <= '9')
              part
         && (try int_of_string part <= 255 with _ -> false))
       parts

let is_tld label =
  let len = String.length label in
  len >= 2 && len <= 63 && String.for_all is_ascii_alpha label

let is_domain_label label =
  let len = String.length label in
  len > 0 && len <= 63
  && is_ascii_alnum label.[0]
  && is_ascii_alnum label.[len - 1]
  && String.for_all
       (fun c -> is_ascii_alnum c || c = '-')
       label

let is_domain_name host =
  let host = String.lowercase_ascii host in
  if not (String.contains host '.') then false
  else
    let labels = String.split_on_char '.' host in
    match List.rev labels with
    | tld :: rest -> is_tld tld && List.for_all is_domain_label rest
    | [] -> false

let is_bare_url_like token =
  let host_port, has_trailer = split_host_port_and_trailer token in
  if host_port = "" then false
  else if
    (not has_trailer)
    && not
         (let lower = String.lowercase_ascii host_port in
          String.length lower >= 4
          && String.sub lower 0 4 = "www.")
  then false
  else
    let host, port = split_host_and_port host_port in
    if host = "" then false
    else if
      match port with
      | Some port -> not (is_valid_port port)
      | None -> false
    then false
    else
      String.lowercase_ascii host = "localhost"
      || is_ipv4 host || is_domain_name host

let is_url_like_token raw_token =
  let token = trim_url_token raw_token in
  token <> ""
  && (is_absolute_url_like token || is_bare_url_like token)

let is_ordered_list_marker raw_token token =
  token <> ""
  && String.for_all (fun c -> c >= '0' && c <= '9') token
  && (let len = String.length raw_token in
      len > 0
      && (raw_token.[len - 1] = '.' || raw_token.[len - 1] = ')'))

(* Rust str::trim: Unicode White_Space, not ASCII only,
   so NBSP / ideographic-space padding around a bullet
   still reads as a decorative marker.  (Local because
   Codex_markdown_table_render.trim_whitespace sits above
   this module in the dependency order.) *)
let trim_whitespace text =
  let points = Array.of_list (decode_utf8 text) in
  let lo = ref 0 and hi = ref (Array.length points) in
  while
    !lo < !hi
    && Codex_bidi_masking.is_whitespace
         (let _, _, code = points.(!lo) in code)
  do incr lo done;
  while
    !hi > !lo
    && Codex_bidi_masking.is_whitespace
         (let _, _, code = points.(!hi - 1) in code)
  do decr hi done;
  if !lo >= !hi then ""
  else
    let start, _, _ = points.(!lo) in
    let stop, size, _ = points.(!hi - 1) in
    String.sub text start (stop + size - start)

let is_decorative_marker_token raw_token token =
  let raw = trim_whitespace raw_token in
  List.mem raw
    [ "-"; "*"; "+"; "\xe2\x80\xa2"; "\xe2\x97\xa6";
      "\xe2\x96\xaa"; ">"; "|"; "\xe2\x94\x82";
      "\xe2\x94\x86"; "\xe2\x94\x94"; "\xe2\x94\x9c";
      "\xe2\x94\x8c"; "\xe2\x94\x90"; "\xe2\x94\x98";
      "\xe2\x94\xbc" ]
  || is_ordered_list_marker raw token

let is_substantive_non_url_token raw_token =
  let token = trim_url_token raw_token in
  if token = "" || is_decorative_marker_token raw_token token then
    false
  else
    List.exists
      (fun (_, _, code) ->
        (code >= 48 && code <= 57)
        || (code >= 65 && code <= 90)
        || (code >= 97 && code <= 122)
        || code >= 128)
      (decode_utf8 token)

let text_contains_url_like text =
  List.exists is_url_like_token (split_ascii_whitespace text)

let text_has_mixed_url_and_non_url_tokens text =
  let saw_url = ref false in
  let saw_non_url = ref false in
  List.iter
    (fun raw_token ->
      if is_url_like_token raw_token then saw_url := true
      else if is_substantive_non_url_token raw_token then
        saw_non_url := true)
    (split_ascii_whitespace text);
  !saw_url && !saw_non_url

let line_contains_url_like line =
  text_contains_url_like (line_text line)

let line_has_mixed_url_and_non_url_tokens line =
  text_has_mixed_url_and_non_url_tokens (line_text line)

let url_preserving_wrap_options opts =
  { opts with
    word_separator = Ascii_space;
    word_splitter = No_hyphenation;
    break_words = false }

(* -- Line wrapping with source ranges -- *)

type wrapped_line = {
  wrapped : line;
  range : int * int;
  prefix_bytes : int;
}

let flatten_line line =
  let flat = Buffer.create 64 in
  let bounds = ref [] in
  let acc = ref 0 in
  List.iter
    (fun span ->
      let start = !acc in
      Buffer.add_string flat span.text;
      acc := !acc + String.length span.text;
      bounds := ((start, !acc), span.style) :: !bounds)
    line.spans;
  (Buffer.contents flat, List.rev !bounds)

let slice_line_spans original span_bounds range =
  let start_byte, end_byte = range in
  let acc = ref [] in
  List.iteri
    (fun i ((s, e), style) ->
      if e > start_byte && s < end_byte then
        let seg_start = max start_byte s in
        let seg_end = min end_byte e in
        if seg_end > seg_start then
          let content = (List.nth original.spans i).text in
          acc :=
            { text =
                String.sub content (seg_start - s)
                  (seg_end - seg_start);
              style }
            :: !acc)
    span_bounds;
  { spans = List.rev !acc; line_style = original.line_style }

let split_line_at line prefix =
  let flat, spans = flatten_line line in
  ( slice_line_spans line spans (0, prefix),
    slice_line_spans line spans (prefix, String.length flat) )

let prefix_bytes_of indent =
  List.fold_left
    (fun acc span -> acc + String.length span.text)
    0 indent.spans

let word_wrap_flattened_line line flat span_bounds opts =
  let initial_width_available =
    max 1 (opts.width - line_width_of opts opts.initial_indent)
  in
  let initial_wrapped =
    wrap_ranges_trim_measured flat
      { opts with width = initial_width_available }
      opts.ambiguous_width
  in
  match initial_wrapped with
  | [] ->
      [ { wrapped = opts.initial_indent;
          range = (0, 0);
          prefix_bytes = prefix_bytes_of opts.initial_indent } ]
  | first_range :: _ ->
      let first_line =
        { spans =
            opts.initial_indent.spans
            @ (slice_line_spans line span_bounds first_range).spans;
          line_style = line.line_style }
      in
      let out =
        ref
          [ { wrapped = first_line;
              range = first_range;
              prefix_bytes = prefix_bytes_of opts.initial_indent } ]
      in
      let base = snd first_range in
      let skip =
        let rec count idx =
          if idx < String.length flat && flat.[idx] = ' ' then
            1 + count (idx + 1)
          else 0
        in
        count base
      in
      let base = base + skip in
      let subsequent_width_available =
        max 1
          (opts.width - line_width_of opts opts.subsequent_indent)
      in
      let remaining =
        if
          initial_width_available = subsequent_width_available
          && opts.wrap_algorithm = First_fit
          && skip > 0
          && (match initial_wrapped with
              | _ :: (start, _) :: _ -> start = base
              | _ -> base = String.length flat)
        then
          match initial_wrapped with
          | _ :: rest -> rest
          | [] -> []
        else
          let rest_text =
            String.sub flat base (String.length flat - base)
          in
          List.map
            (fun (start, end_) -> (start + base, end_ + base))
            (wrap_ranges_trim_measured rest_text
               { opts with width = subsequent_width_available }
               opts.ambiguous_width)
      in
      List.iter
        (fun range ->
          if fst range <> snd range then
            out :=
              !out
              @ [ { wrapped =
                      { spans =
                          opts.subsequent_indent.spans
                          @ (slice_line_spans line span_bounds range)
                              .spans;
                        line_style = line.line_style };
                    range;
                    prefix_bytes =
                      prefix_bytes_of opts.subsequent_indent } ])
        remaining;
      !out

let word_wrap_line_with_source line opts =
  let flat, span_bounds = flatten_line line in
  word_wrap_flattened_line line flat span_bounds opts

let word_wrap_line line opts =
  List.map
    (fun wrapped -> wrapped.wrapped)
    (word_wrap_line_with_source line opts)

(* -- Mixed URL wrapping -- *)

type mixed_url_word = { word_range : int * int; is_url : bool }

let mixed_word_width text mode word =
  let start, end_ = word.word_range in
  measure mode (String.sub text start (end_ - start))

let split_mixed_url_word text word line_limit mode =
  if word.is_url || mixed_word_width text mode word <= line_limit
  then [ word ]
  else
    let start0, end0 = word.word_range in
    let segment = String.sub text start0 (end0 - start0) in
    let pieces = ref [] in
    let start = ref start0 in
    let width = ref 0 in
    List.iter
      (fun (offset, grapheme) ->
        let grapheme_width = measure mode grapheme in
        if
          !width > 0
          && !width + grapheme_width > max 1 line_limit
        then (
          let end_ = start0 + offset in
          pieces :=
            { word_range = (!start, end_); is_url = false }
            :: !pieces;
          start := end_;
          width := 0);
        width := !width + grapheme_width)
      (graphemes segment);
    if !start < end0 then
      pieces :=
        { word_range = (!start, end0); is_url = false } :: !pieces;
    List.rev !pieces

let mixed_url_wrap_ranges text initial_width subsequent_width mode =
  let leading_space_width =
    let rec count idx =
      if idx < String.length text && text.[idx] = ' ' then
        1 + count (idx + 1)
      else 0
    in
    count 0
  in
  let words =
    List.filter_map
      (fun word ->
        if word.word_text = "" then None
        else
          Some
            { word_range =
                ( word.word_start,
                  word.word_start + String.length word.word_text );
              is_url = is_url_like_token word.word_text })
      (find_words Ascii_space text)
  in
  let lines = ref [] in
  let line_start = ref None in
  let line_end = ref 0 in
  let line_width = ref 0 in
  let line_limit = ref (max 1 initial_width) in
  List.iter
    (fun word ->
      let pending =
        ref (split_mixed_url_word text word !line_limit mode)
      in
      let pending_idx = ref 0 in
      while !pending_idx < List.length !pending do
        let piece = List.nth !pending !pending_idx in
        let empty_line_prefix_width =
          if !line_start = None && !lines = [] then
            leading_space_width
          else 0
        in
        let empty_line_piece_limit =
          max 1 (!line_limit - empty_line_prefix_width)
        in
        let piece_width = mixed_word_width text mode piece in
        let indivisible = ref false in
        let resplit = ref false in
        if
          !line_start = None && not piece.is_url
          && piece_width > empty_line_piece_limit
        then
          let split =
            split_mixed_url_word text piece
              empty_line_piece_limit mode
          in
          if List.length split > 1 then (
            pending :=
              List.filteri
                (fun idx _ -> idx < !pending_idx)
                !pending
              @ split
              @ List.filteri
                  (fun idx _ -> idx > !pending_idx)
                  !pending;
            resplit := true)
          else indivisible := true;
        if not !resplit then
          let inter_word_space =
            match !line_start with
            | Some _ -> fst piece.word_range - !line_end
            | None -> 0
          in
          let fits =
            match !line_start with
            | None ->
                piece.is_url || !indivisible
                || empty_line_prefix_width + piece_width
                   <= !line_limit
                || empty_line_prefix_width >= !line_limit
            | Some _ ->
                !line_width + inter_word_space + piece_width
                <= !line_limit
          in
          if fits then (
            (match !line_start with
             | None ->
                 let is_first = !lines = [] in
                 line_start :=
                   Some (if is_first then 0 else fst piece.word_range);
                 line_width :=
                   if is_first then
                     leading_space_width + piece_width
                   else piece_width
             | Some _ ->
                 line_width :=
                   !line_width + inter_word_space + piece_width);
            line_end := snd piece.word_range;
            incr pending_idx)
          else (
            (match !line_start with
             | Some start -> lines := (start, !line_end) :: !lines
             | None -> ());
            line_start := None;
            line_end := 0;
            line_width := 0;
            line_limit := max 1 subsequent_width)
      done)
    words;
  (match !line_start with
   | Some start -> lines := (start, !line_end) :: !lines
   | None -> ());
  List.rev !lines

let mixed_url_wrap_line line flat span_bounds opts =
  let initial_width_available =
    max 1 (opts.width - line_width_of opts opts.initial_indent)
  in
  let subsequent_width_available =
    max 1 (opts.width - line_width_of opts opts.subsequent_indent)
  in
  let ranges =
    mixed_url_wrap_ranges flat initial_width_available
      subsequent_width_available opts.ambiguous_width
  in
  let out =
    List.mapi
      (fun idx range ->
        let indent =
          if idx = 0 then opts.initial_indent
          else opts.subsequent_indent
        in
        { wrapped =
            { spans =
                indent.spans
                @ (slice_line_spans line span_bounds range).spans;
              line_style = line.line_style };
          range;
          prefix_bytes = prefix_bytes_of indent })
      ranges
  in
  if out = [] then
    [ { wrapped = opts.initial_indent;
        range = (0, 0);
        prefix_bytes = prefix_bytes_of opts.initial_indent } ]
  else out

let adaptive_wrap_line_with_source line opts =
  let flat, span_bounds = flatten_line line in
  let saw_url = ref false in
  let saw_non_url = ref false in
  List.iter
    (fun token ->
      if not (!saw_url && !saw_non_url) then
        if is_url_like_token token then saw_url := true
        else if is_substantive_non_url_token token then
          saw_non_url := true)
    (split_ascii_whitespace flat);
  if not !saw_url then
    word_wrap_flattened_line line flat span_bounds opts
  else if !saw_non_url then
    mixed_url_wrap_line line flat span_bounds opts
  else
    word_wrap_flattened_line line flat span_bounds
      (url_preserving_wrap_options opts)

let adaptive_wrap_line line opts =
  List.map
    (fun wrapped -> wrapped.wrapped)
    (adaptive_wrap_line_with_source line opts)

let adaptive_wrap_line_to_width line opts =
  let wrapped = adaptive_wrap_line_with_source line opts in
  if
    List.exists
      (fun row -> line_width_of opts row.wrapped > opts.width)
      wrapped
  then
    word_wrap_line_with_source line
      { (url_preserving_wrap_options opts) with break_words = true }
  else wrapped

type line_input = Borrowed of line | Owned of line

let into_line_input input = input
let line_input_ref = function Borrowed line | Owned line -> line
let into_line_input_of_string text = Owned (line_of_text text)
let into_line_input_of_span span = Owned { spans = [ span ]; line_style = "" }

let into_line_input_of_spans spans =
  Owned { spans; line_style = "" }

let adaptive_wrap_lines lines opts =
  List.concat
    (List.mapi
       (fun idx line ->
         let line_opts =
           if idx = 0 then opts
           else { opts with initial_indent = opts.subsequent_indent }
         in
         adaptive_wrap_line (line_input_ref line) line_opts)
       lines)

let word_wrap_lines lines opts =
  List.concat
    (List.mapi
       (fun idx line ->
         let line_opts =
           if idx = 0 then opts
           else { opts with initial_indent = opts.subsequent_indent }
         in
         word_wrap_line (line_input_ref line) line_opts)
       lines)
