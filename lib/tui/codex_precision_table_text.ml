(* Precision corners, round 17: pipe-table / fence
   detection, text formatting (JSON compact, grapheme
   truncation, centre-truncated paths, proper join, RTL
   probe), styled-line truncation + document labels,
   markdown text-event merge, live-wrap row builder.

   Upstream (52baeae): table_detect.rs (501),
   text_formatting.rs (528), line_truncation.rs (177),
   markdown_text_merge.rs (50), live_wrap.rs (292).
   Earlier rounds registered these at surface level
   (width/text/streaming modules); the exact segment /
   fence / combo-order / fragmentation semantics were
   not transcribed.

   Grapheme segmentation here is the registered
   approximation shared with earlier rounds (base +
   combining marks / variation selectors / skin tones /
   ZWJ chains / regional-indicator pairs); exact UAX #29
   extended grapheme clusters are the unicode-
   segmentation crate surface, named as a deciding case
   in codex_goldens_title_table.  Widths reuse
   Codex_unicode_width.display_width (tui_util width
   engine shape, header-named; no dune dep per CONTRACT
   section 6).  ococ reuse: tui_input editor/grapheme,
   mini/mini_live scrollback+footer (row consumer),
   tui_notty paint, tui_dialog picker (labels),
   permission.ml hybrid popup.  ococ has no pipe-table
   holdback, fence tracker, centre-truncate combo search
   or fragmentation-invariant row builder; new-written
   codex surface.  Estimate: 0 lines moved. *)

let codepoints = Codex_fuzzy_match.codepoints
let encode_cp = Codex_fuzzy_match.encode_cp
let display_width = Codex_unicode_width.display_width

let string_of_cps cps =
  let buf = Buffer.create 64 in
  List.iter (encode_cp buf) cps;
  Buffer.contents buf

(* ---- grapheme approximation (registered delta) ---- *)

let is_extend_cp cp =
  (cp >= 0x0300 && cp <= 0x036F)
  || (cp >= 0x1AB0 && cp <= 0x1AFF)
  || (cp >= 0x1DC0 && cp <= 0x1DFF)
  || (cp >= 0x20D0 && cp <= 0x20FF)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || (cp >= 0xFE20 && cp <= 0xFE2F)
  || (cp >= 0x1F3FB && cp <= 0x1F3FF) (* skin tones *)
  || (cp >= 0xE0100 && cp <= 0xE01EF)
  || cp = 0xFF9E || cp = 0xFF9F

let graphemes s =
  let cps = codepoints s in
  let rec go acc cur = function
    | [] ->
        List.rev
          (match cur with
           | [] -> acc
           | _ -> string_of_cps (List.rev cur) :: acc)
    | cp :: rest ->
        let joins =
          cur <> []
          && (is_extend_cp cp || cp = 0x200D
             || (match cur with 0x200D :: _ -> true | _ -> false)
             ||
             (* regional indicators pair up *)
             cp >= 0x1F1E6 && cp <= 0x1F1FF
             &&
             match cur with
             | [ ri ] -> ri >= 0x1F1E6 && ri <= 0x1F1FF
             | _ -> false)
        in
        if joins then go acc (cp :: cur) rest
        else
          let acc =
            match cur with
            | [] -> acc
            | _ -> string_of_cps (List.rev cur) :: acc
          in
          go acc [ cp ] rest
  in
  go [] [] cps

(* ============ table_detect.rs ============ *)

let trim_ascii_ws s =
  (* str::trim (Unicode) approximated on ASCII + NBSP
     family via terminal_title_status's trim. *)
  Codex_terminal_title_status.trim s

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n
  && String.sub s (String.length s - n) n = suffix

(* Split on unescaped '|': a backslash skips the next
   byte entirely (so "\\|" is escaped, "\\\\|" splits --
   the second backslash is the skipped byte); the
   backslash stays in the segment. *)
let split_unescaped_pipe content =
  let n = String.length content in
  let rec go i start acc =
    if i >= n then
      List.rev (String.sub content start (n - start) :: acc)
    else if content.[i] = '\\' then go (i + 2) start acc
    else if content.[i] = '|' then
      go (i + 1) (i + 1)
        (String.sub content start (i - start) :: acc)
    else go (i + 1) start acc
  in
  go 0 0 []

(* None when empty, or no outer pipe and <= 1 segment.
   One outer pipe each side is stripped before splitting
   (so "|| A" keeps an empty first segment). *)
let parse_table_segments line =
  let trimmed = trim_ascii_ws line in
  if trimmed = "" then None
  else
    let has_outer_pipe =
      starts_with trimmed "|" || ends_with trimmed "|"
    in
    let content =
      if starts_with trimmed "|" then
        String.sub trimmed 1 (String.length trimmed - 1)
      else trimmed
    in
    let content =
      if ends_with content "|" then
        String.sub content 0 (String.length content - 1)
      else content
    in
    let raw = split_unescaped_pipe content in
    if (not has_outer_pipe) && List.length raw <= 1 then None
    else
      let segments = List.map trim_ascii_ws raw in
      if segments = [] then None else Some segments

let is_table_header_line line =
  match parse_table_segments line with
  | Some segments -> List.exists (fun s -> s <> "") segments
  | None -> false

(* ---, :---, ---:, :---: with at least three dashes;
   only ONE leading and ONE trailing colon are stripped,
   so "::---" and "---::" fail. *)
let is_table_delimiter_segment segment =
  let trimmed = trim_ascii_ws segment in
  if trimmed = "" then false
  else
    let without_leading =
      if starts_with trimmed ":" then
        String.sub trimmed 1 (String.length trimmed - 1)
      else trimmed
    in
    let without_ends =
      if ends_with without_leading ":" then
        String.sub without_leading 0
          (String.length without_leading - 1)
      else without_leading
    in
    String.length without_ends >= 3
    &&
    let ok = ref true in
    String.iter (fun c -> if c <> '-' then ok := false) without_ends;
    !ok

let is_table_delimiter_line line =
  match parse_table_segments line with
  | Some segments -> List.for_all is_table_delimiter_segment segments
  | None -> false

type fence_kind = Fence_outside | Fence_markdown | Fence_other

type fence = {
  marker : char;
  len : int;
  is_blockquoted : bool;
  kind : fence_kind;
}

(* Up to three leading spaces; a leading tab reaches at
   least column four and disqualifies the line. *)
let strip_line_indent line =
  let n = String.length line in
  let rec count i =
    if i < n && line.[i] = ' ' then count (i + 1) else i
  in
  let spaces = count 0 in
  if spaces >= 4 then None
  else
    let trimmed = String.sub line spaces (n - spaces) in
    if starts_with trimmed "\t" then None else Some trimmed

let trim_start s =
  let n = String.length s in
  let rec go i =
    if i < n
       && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n'
          || s.[i] = '\r')
    then go (i + 1)
    else i
  in
  let i = go 0 in
  String.sub s i (n - i)

(* Peel ALL leading '>' markers, each optionally followed
   by one space, re-trimming between peels. *)
let rec strip_blockquote_prefix line =
  let rest = trim_start line in
  if starts_with rest ">" then
    let stripped =
      String.sub rest 1 (String.length rest - 1)
    in
    let stripped =
      if starts_with stripped " " then
        String.sub stripped 1 (String.length stripped - 1)
      else stripped
    in
    strip_blockquote_prefix (trim_start stripped)
  else rest

let parse_fence_marker line =
  if line = "" then None
  else
    let first = line.[0] in
    if first <> '`' && first <> '~' then None
    else
      let rec count i =
        if i < String.length line && line.[i] = first then
          count (i + 1)
        else i
      in
      let len = count 0 in
      if len < 3 then None else Some (first, len)

(* First whitespace-separated info word, md/markdown
   case-insensitive. *)
let is_markdown_fence_info trimmed_line marker_len =
  let rest =
    if marker_len >= String.length trimmed_line then ""
    else
      String.sub trimmed_line marker_len
        (String.length trimmed_line - marker_len)
  in
  let info =
    match
      List.filter
        (fun w -> w <> "")
        (String.split_on_char ' '
           (String.map
              (fun c -> if c = '\t' then ' ' else c)
              rest))
    with
    | w :: _ -> w
    | [] -> ""
  in
  let lower = String.lowercase_ascii info in
  lower = "md" || lower = "markdown"

let fence_open line =
  match strip_line_indent line with
  | None -> None
  | Some line ->
      let text = strip_blockquote_prefix line in
      (match parse_fence_marker text with
       | None -> None
       | Some (marker, len) ->
           Some
             { marker;
               len;
               is_blockquoted =
                 starts_with (trim_start line) ">";
               kind =
                 (if is_markdown_fence_info text len then
                    Fence_markdown
                  else Fence_other) })

(* Close: same marker, run >= opening, nothing but
   whitespace after; a blockquoted fence only closes on
   a blockquoted line (and vice versa the prefix is not
   stripped for plain fences). *)
let fence_closes fence line =
  match strip_line_indent line with
  | None -> false
  | Some line ->
      let text_opt =
        if fence.is_blockquoted then
          if starts_with (trim_start line) ">" then
            Some (strip_blockquote_prefix line)
          else None
        else Some line
      in
      (match text_opt with
       | None -> false
       | Some text -> (
           match parse_fence_marker text with
           | Some (marker, len) ->
               marker = fence.marker && len >= fence.len
               && trim_ascii_ws
                    (String.sub text len
                       (String.length text - len))
                  = ""
           | None -> false))

type fence_tracker = { state : fence option }

let fence_tracker_new = { state = None }

(* Query kind() BEFORE advance() for each raw line. *)
let fence_tracker_kind tracker =
  match tracker.state with
  | None -> Fence_outside
  | Some fence -> fence.kind

let fence_tracker_advance tracker raw_line =
  match tracker.state with
  | None -> { state = fence_open raw_line }
  | Some fence ->
      if fence_closes fence raw_line then { state = None }
      else tracker

(* ============ text_formatting.rs ============ *)

(* BidiClass R / AL / AN.  Range approximation of the
   unicode-bidi table (registered delta): Hebrew and
   Arabic blocks, Arabic-Indic digits, presentation
   forms. *)
let contains_rtl_or_arabic_number text =
  List.exists
    (fun cp ->
      (cp >= 0x0590 && cp <= 0x05FF) (* Hebrew: R *)
      || (cp >= 0x0600 && cp <= 0x06FF) (* Arabic: AL/AN *)
      || (cp >= 0x0750 && cp <= 0x077F)
      || (cp >= 0x08A0 && cp <= 0x08FF)
      || (cp >= 0xFB1D && cp <= 0xFB4F)
      || (cp >= 0xFB50 && cp <= 0xFDFF)
      || (cp >= 0xFE70 && cp <= 0xFEFF))
    (codepoints text)

(* first.to_uppercase() may expand (ß -> SS); ASCII +
   Latin-1 + ß here, full Unicode mapping is a
   registered delta. *)
let capitalize_first input =
  match codepoints input with
  | [] -> ""
  | first :: rest ->
      let upper =
        if first >= 0x61 && first <= 0x7A then [ first - 32 ]
        else if first = 0xDF then [ 0x53; 0x53 ]
        else if first >= 0xE0 && first <= 0xFE && first <> 0xF7
        then [ first - 32 ]
        else if first = 0xFF then [ 0x178 ]
        else [ first ]
      in
      string_of_cps (upper @ rest)

(* --- format_json_compact --- *)

type json_value =
  | J_null
  | J_bool of bool
  | J_number of string (* verbatim token *)
  | J_string of string (* decoded *)
  | J_array of json_value list
  | J_object of (string * json_value) list

(* Minimal strict JSON parser standing in for
   serde_json::from_str::<Value>: the tui crate enables
   serde_json preserve_order (tui/Cargo.toml), so object
   keys keep insertion order (IndexMap); a duplicate key
   keeps its FIRST position with the LAST value.  The
   upstream text_formatting tests pin this
   ({"name": "John", "age": 30} stays in that order). *)
let parse_json text =
  let n = String.length text in
  let pos = ref 0 in
  let fail = ref false in
  let peek () = if !pos < n then Some text.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\t'
         || text.[!pos] = '\n' || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect lit =
    let m = String.length lit in
    if !pos + m <= n && String.sub text !pos m = lit then begin
      pos := !pos + m;
      true
    end
    else begin
      fail := true;
      false
    end
  in
  let parse_string () =
    (* assumes opening quote *)
    incr pos;
    let buf = Buffer.create 16 in
    let rec go () =
      if !pos >= n then fail := true
      else
        match text.[!pos] with
        | '"' -> incr pos
        | '\\' ->
            incr pos;
            if !pos >= n then fail := true
            else begin
              (match text.[!pos] with
               | '"' -> Buffer.add_char buf '"'
               | '\\' -> Buffer.add_char buf '\\'
               | '/' -> Buffer.add_char buf '/'
               | 'b' -> Buffer.add_char buf '\b'
               | 'f' -> Buffer.add_char buf '\x0c'
               | 'n' -> Buffer.add_char buf '\n'
               | 'r' -> Buffer.add_char buf '\r'
               | 't' -> Buffer.add_char buf '\t'
               | 'u' ->
                   if !pos + 4 < n then begin
                     let hex =
                       String.sub text (!pos + 1) 4
                     in
                     (try
                        let cp = int_of_string ("0x" ^ hex) in
                        (* surrogate pair *)
                        if cp >= 0xD800 && cp <= 0xDBFF
                           && !pos + 10 < n
                           && text.[!pos + 5] = '\\'
                           && text.[!pos + 6] = 'u'
                        then begin
                          let lo =
                            int_of_string
                              ("0x"
                              ^ String.sub text (!pos + 7) 4)
                          in
                          encode_cp buf
                            (0x10000
                            + ((cp - 0xD800) lsl 10)
                            + (lo - 0xDC00));
                          pos := !pos + 6
                        end
                        else encode_cp buf cp
                      with _ -> fail := true);
                     pos := !pos + 4
                   end
                   else fail := true
               | _ -> fail := true);
              incr pos;
              go ()
            end
        | c when Char.code c < 0x20 -> fail := true
        | _ ->
            Buffer.add_char buf text.[!pos];
            incr pos;
            go ()
    in
    go ();
    Buffer.contents buf
  in
  let rec parse_value () =
    skip_ws ();
    match peek () with
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then begin
          incr pos;
          J_object []
        end
        else
          let rec members acc =
            skip_ws ();
            if peek () <> Some '"' then begin
              fail := true;
              J_object []
            end
            else
              let key = parse_string () in
              skip_ws ();
              if peek () <> Some ':' then begin
                fail := true;
                J_object []
              end
              else begin
                incr pos;
                let value = parse_value () in
                skip_ws ();
                match peek () with
                | Some ',' ->
                    incr pos;
                    members ((key, value) :: acc)
                | Some '}' ->
                    incr pos;
                    (* preserve_order IndexMap: insertion
                       order, duplicate key keeps first
                       position, last value wins *)
                    let ordered = List.rev ((key, value) :: acc) in
                    let rec dedup seen = function
                      | [] -> []
                      | (k, _) :: rest when List.mem k seen ->
                          dedup seen rest
                      | (k, _) :: rest ->
                          let last_value =
                            List.fold_left
                              (fun acc (k2, v2) ->
                                if k2 = k then v2 else acc)
                              (List.assoc k ordered)
                              ordered
                          in
                          (k, last_value)
                          :: dedup (k :: seen) rest
                    in
                    J_object (dedup [] ordered)
                | _ ->
                    fail := true;
                    J_object []
              end
          in
          members []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then begin
          incr pos;
          J_array []
        end
        else
          let rec elems acc =
            let value = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                elems (value :: acc)
            | Some ']' ->
                incr pos;
                J_array (List.rev (value :: acc))
            | _ ->
                fail := true;
                J_array []
          in
          elems []
    | Some '"' -> J_string (parse_string ())
    | Some 't' ->
        if expect "true" then J_bool true else J_null
    | Some 'f' ->
        if expect "false" then J_bool false else J_null
    | Some 'n' ->
        if expect "null" then J_null else J_null
    | Some (('-' | '0' .. '9')) ->
        let start = !pos in
        let rec scan () =
          if !pos < n then
            match text.[!pos] with
            | '0' .. '9' | '-' | '+' | '.' | 'e' | 'E' ->
                incr pos;
                scan ()
            | _ -> ()
        in
        scan ();
        let tok = String.sub text start (!pos - start) in
        (* serde number grammar, approximately: must parse
           as a float and not have leading-zero / bare
           fraction shapes *)
        let valid =
          try
            ignore (float_of_string tok);
            not (String.length tok > 1 && tok.[0] = '0'
                 && tok.[1] >= '0' && tok.[1] <= '9')
            && not (String.length tok > 2 && tok.[0] = '-'
                    && tok.[1] = '0' && tok.[2] >= '0'
                    && tok.[2] <= '9')
          with _ -> false
        in
        if not valid then fail := true;
        J_number tok
    | _ ->
        fail := true;
        J_null
  in
  let value = parse_value () in
  skip_ws ();
  if !fail || !pos <> n then None else Some value

let json_escape_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  List.iter
    (fun cp ->
      match cp with
      | 0x22 -> Buffer.add_string buf "\\\""
      | 0x5C -> Buffer.add_string buf "\\\\"
      | 0x08 -> Buffer.add_string buf "\\b"
      | 0x0C -> Buffer.add_string buf "\\f"
      | 0x0A -> Buffer.add_string buf "\\n"
      | 0x0D -> Buffer.add_string buf "\\r"
      | 0x09 -> Buffer.add_string buf "\\t"
      | cp when cp < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
      | cp -> encode_cp buf cp)
    (codepoints s);
  Buffer.add_char buf '"';
  Buffer.contents buf

(* serde_json::to_string_pretty: 2-space indent, empty
   containers stay {} / []. *)
let rec json_pretty indent = function
  | J_null -> "null"
  | J_bool b -> if b then "true" else "false"
  | J_number tok -> tok
  | J_string s -> json_escape_string s
  | J_array [] -> "[]"
  | J_object [] -> "{}"
  | J_array items ->
      let inner = indent ^ "  " in
      "[\n"
      ^ String.concat ",\n"
          (List.map
             (fun v -> inner ^ json_pretty inner v)
             items)
      ^ "\n" ^ indent ^ "]"
  | J_object members ->
      let inner = indent ^ "  " in
      "{\n"
      ^ String.concat ",\n"
          (List.map
             (fun (k, v) ->
               inner ^ json_escape_string k ^ ": "
               ^ json_pretty inner v)
             members)
      ^ "\n" ^ indent ^ "}"

(* The upstream compaction walk over the pretty text,
   transcribed state-for-state: escape_next toggles on
   backslash inside strings and is cleared by the next
   ordinary char; a space is emitted only after ':' or
   ',' when the next char is not a closing bracket. *)
let compact_pretty_json pretty =
  let n = String.length pretty in
  let buf = Buffer.create n in
  let in_string = ref false in
  let escape_next = ref false in
  let last_char () =
    let len = Buffer.length buf in
    if len = 0 then None else Some (Buffer.nth buf (len - 1))
  in
  for i = 0 to n - 1 do
    let ch = pretty.[i] in
    match ch with
    | '"' when not !escape_next ->
        in_string := not !in_string;
        Buffer.add_char buf ch
    | '\\' when !in_string ->
        escape_next := not !escape_next;
        Buffer.add_char buf ch
    | ('\n' | '\r') when not !in_string -> ()
    | (' ' | '\t') when not !in_string ->
        let next_ch =
          if i + 1 < n then Some pretty.[i + 1] else None
        in
        (match (next_ch, last_char ()) with
         | Some next, Some last
           when (last = ':' || last = ',')
                && next <> '}' && next <> ']' ->
             Buffer.add_char buf ' '
         | _ -> ())
    | _ ->
        if !escape_next && !in_string then escape_next := false;
        Buffer.add_char buf ch
  done;
  Buffer.contents buf

let format_json_compact text =
  match parse_json text with
  | None -> None
  | Some value -> Some (compact_pretty_json (json_pretty "" value))

(* truncate_text: grapheme budget; overflow with
   max >= 3 keeps max-3 graphemes + "...", below 3 keeps
   a bare prefix.  Exactly-at-limit is unchanged. *)
let truncate_text text max_graphemes =
  let gs = graphemes text in
  if List.length gs <= max_graphemes then text
  else if max_graphemes >= 3 then
    let rec take k = function
      | [] -> []
      | _ when k = 0 -> []
      | g :: rest -> g :: take (k - 1) rest
    in
    String.concat "" (take (max_graphemes - 3) gs) ^ "..."
  else
    let rec take k = function
      | [] -> []
      | _ when k = 0 -> []
      | g :: rest -> g :: take (k - 1) rest
    in
    String.concat "" (take max_graphemes gs)

(* --- center_truncate_path --- *)

(* Combo search transcribed: (left, right) segment counts
   with left >= 1, right >= 1 unless left covers all;
   combos keeping >= desired_suffix (min(2, count-1))
   right segments are tried first; each class sorted by
   left desc, then right desc, then total desc (the
   total key is unreachable given the first two).
   fit_segments front-truncates suffix segments first
   (rightmost first), then prefix segments, one change
   per loop; a segment whose original fits max_width is
   skipped when count > 2.  Front truncation is allowed
   only when an ellipsis segment is present or
   count <= 2.  Final fallback: front-truncate the whole
   path.  Separator is '/' (MAIN_SEPARATOR on Unix). *)
let center_truncate_path path max_width =
  if max_width = 0 then ""
  else if display_width path <= max_width then path
  else
    let sep = '/' in
    let has_leading_sep = starts_with path "/" in
    let has_trailing_sep = ends_with path "/" in
    let raw = String.split_on_char sep path in
    let raw =
      match raw with
      | "" :: rest when has_leading_sep -> rest
      | _ -> raw
    in
    let raw =
      if has_trailing_sep then
        match List.rev raw with
        | "" :: rest -> List.rev rest
        | _ -> raw
      else raw
    in
    if raw = [] then
      if has_leading_sep && display_width "/" <= max_width
      then "/"
      else "\xe2\x80\xa6"
    else
      let segment_count = List.length raw in
      let raw_arr = Array.of_list raw in
      let front_truncate original allowed_width =
        if allowed_width = 0 then ""
        else if display_width original <= allowed_width then
          original
        else if allowed_width = 1 then "\xe2\x80\xa6"
        else
          let gs = List.rev (graphemes original) in
          let rec go used kept = function
            | [] -> kept
            | g :: rest ->
                let w = display_width g in
                if used + w > allowed_width then kept
                else go (used + w) (g :: kept) rest
          in
          "\xe2\x80\xa6" ^ String.concat "" (go 1 [] gs)
      in
      (* segment record: original, text, truncatable,
         is_suffix *)
      let assemble segments =
        let buf = Buffer.create 32 in
        if has_leading_sep then Buffer.add_char buf sep;
        List.iter
          (fun (_, text, _, _) ->
            let cur = Buffer.contents buf in
            if cur <> "" && not (ends_with cur "/") then
              Buffer.add_char buf sep;
            Buffer.add_string buf text)
          segments;
        Buffer.contents buf
      in
      let combos =
        let acc = ref [] in
        for left = 1 to segment_count do
          let min_right =
            if left = segment_count then 0 else 1
          in
          for right = min_right to segment_count - left do
            acc := (left, right) :: !acc
          done
        done;
        List.rev !acc
      in
      let desired_suffix =
        if segment_count > 1 then min 2 (segment_count - 1)
        else 0
      in
      let prioritized, fallback =
        List.partition
          (fun (_, right) -> right >= desired_suffix)
          combos
      in
      let sort_combos items =
        List.sort
          (fun (la, ra) (lb, rb) ->
            let c = compare lb la in
            if c <> 0 then c
            else
              let c = compare rb ra in
              if c <> 0 then c
              else compare (lb + rb) (la + ra))
          items
      in
      let fit_segments segments allow_front_truncate =
        let segments = ref segments in
        let rec loop () =
          let candidate = assemble !segments in
          let width = display_width candidate in
          if width <= max_width then Some candidate
          else if not allow_front_truncate then None
          else
            let indexed =
              List.mapi (fun i s -> (i, s)) !segments
            in
            let suffix_indices =
              List.rev
                (List.filter_map
                   (fun (i, (_, _, truncatable, is_suffix)) ->
                     if truncatable && is_suffix then Some i
                     else None)
                   indexed)
            in
            let prefix_indices =
              List.rev
                (List.filter_map
                   (fun (i, (_, _, truncatable, is_suffix)) ->
                     if truncatable && not is_suffix then
                       Some i
                     else None)
                   indexed)
            in
            let indices = suffix_indices @ prefix_indices in
            if indices = [] then None
            else
              let rec try_indices = function
                | [] -> None
                | idx :: rest ->
                    let original, text, truncatable, is_suffix =
                      List.nth !segments idx
                    in
                    if display_width original <= max_width
                       && segment_count > 2
                    then try_indices rest
                    else
                      let seg_width = display_width text in
                      let other_width =
                        max 0 (width - seg_width)
                      in
                      let allowed_width =
                        max 1 (max_width - other_width)
                      in
                      let new_text =
                        front_truncate original allowed_width
                      in
                      if new_text <> text then begin
                        segments :=
                          List.mapi
                            (fun i s ->
                              if i = idx then
                                ( original, new_text,
                                  truncatable, is_suffix )
                              else s)
                            !segments;
                        Some ()
                      end
                      else try_indices rest
              in
              (match try_indices indices with
               | Some () -> loop ()
               | None -> None)
        in
        loop ()
      in
      let rec try_combos = function
        | [] -> front_truncate path max_width
        | (left_count, right_count) :: rest ->
            let left_segments =
              List.init left_count (fun i ->
                  (raw_arr.(i), raw_arr.(i), true, false))
            in
            let need_ellipsis =
              left_count + right_count < segment_count
            in
            let ellipsis_segment =
              if need_ellipsis then
                [ ("\xe2\x80\xa6", "\xe2\x80\xa6", false, false) ]
              else []
            in
            let right_segments =
              List.init right_count (fun i ->
                  let seg =
                    raw_arr.(segment_count - right_count + i)
                  in
                  (seg, seg, true, true))
            in
            let segments =
              left_segments @ ellipsis_segment @ right_segments
            in
            let allow_front_truncate =
              need_ellipsis || segment_count <= 2
            in
            (match fit_segments segments allow_front_truncate with
             | Some candidate -> candidate
             | None -> try_combos rest)
      in
      try_combos (sort_combos prioritized @ sort_combos fallback)

(* proper_join: no Oxford comma. *)
let proper_join items =
  match items with
  | [] -> ""
  | [ one ] -> one
  | [ a; b ] -> a ^ " and " ^ b
  | _ ->
      let rec split_last = function
        | [ last ] -> ([], last)
        | x :: rest ->
            let init, last = split_last rest in
            (x :: init, last)
        | [] -> ([], "")
      in
      let init, last = split_last items in
      String.concat ", " init ^ " and " ^ last

(* ============ line_truncation.rs ============ *)

(* Spans modelled as (text, style-tag); line style /
   alignment carried opaquely.  span_width sums
   PER-GRAPHEME cell width: a string whose whole-string
   Unicode width is narrower (Arabic lam-alef) still
   paints grapheme by grapheme. *)
type styled_span = { span_text : string; span_style : string }

type styled_line = {
  line_style : string;
  alignment : string option;
  spans : styled_span list;
}

let grapheme_cell_width g = display_width g

let span_width span =
  List.fold_left
    (fun acc g -> acc + grapheme_cell_width g)
    0 (graphemes span.span_text)

let line_width line =
  List.fold_left (fun acc s -> acc + span_width s) 0 line.spans

let empty_line =
  { line_style = ""; alignment = None; spans = [] }

(* Zero-width spans are kept even past the budget (they
   are pushed before the used >= max check); the first
   overflowing span contributes a grapheme prefix that
   fits, then truncation stops -- later spans, even
   zero-width ones, are dropped. *)
let truncate_line_to_width line max_width =
  if max_width = 0 then empty_line
  else
    let rec go used acc = function
      | [] -> List.rev acc
      | span :: rest ->
          let w = span_width span in
          if w = 0 then go used (span :: acc) rest
          else if used >= max_width then List.rev acc
          else if used + w <= max_width then
            go (used + w) (span :: acc) rest
          else
            let rec prefix used kept = function
              | [] -> (used, List.rev kept)
              | g :: grest ->
                  let gw = grapheme_cell_width g in
                  if used + gw > max_width then
                    (used, List.rev kept)
                  else prefix (used + gw) (g :: kept) grest
            in
            let _, kept = prefix used [] (graphemes span.span_text) in
            let text = String.concat "" kept in
            if text = "" then List.rev acc
            else
              List.rev
                ({ span_text = text; span_style = span.span_style }
                 :: acc)
    in
    { line with spans = go 0 [] line.spans }

(* Ellipsis takes the LAST surviving span's style
   (default when none survive); budget is max-1 for the
   line plus the ellipsis cell. *)
let truncate_line_with_ellipsis line max_width =
  (* debug_assert max_width > 0 upstream *)
  let truncated =
    truncate_line_to_width line (max 0 (max_width - 1))
  in
  let ellipsis_style =
    match List.rev truncated.spans with
    | last :: _ -> last.span_style
    | [] -> ""
  in
  { truncated with
    spans =
      truncated.spans
      @ [ { span_text = "\xe2\x80\xa6";
            span_style = ellipsis_style } ] }

let truncate_line_with_ellipsis_if_overflow line max_width =
  if max_width = 0 then empty_line
  else if line_width line <= max_width then line
  else truncate_line_with_ellipsis line max_width

(* document_label: parts ordered filename..root; full
   path is the reverse join.  Narrow: directory gets
   min(width/2, its width) via middle_label, filename
   the remainder minus the slash.  < 2 parts or
   width < 4 falls to filename_label on the whole name. *)
let rec middle_label_with_suffix text width suffix_width =
  if width = 0 then ""
  else if display_width text <= width then text
  else
    let prefix = (width - 1) / 2 in
    let prefix =
      if suffix_width < width - 1 then
        min prefix (width - 1 - suffix_width)
      else prefix
    in
    let label, rest, prefix_width =
      take_prefix_by_width text prefix
    in
    let remaining = ref (width - prefix_width - 1) in
    let gs = graphemes rest in
    let rec suffix_from_rev kept = function
      | [] -> kept
      | g :: grest ->
          let cells = display_width g in
          if cells > !remaining then kept
          else begin
            remaining := !remaining - cells;
            suffix_from_rev (g :: kept) grest
          end
    in
    let suffix = suffix_from_rev [] (List.rev gs) in
    label ^ "\xe2\x80\xa6" ^ String.concat "" suffix

and take_prefix_by_width text max_cols =
  if max_cols = 0 || text = "" then ("", text, 0)
  else
    let rec go cols kept = function
      | [] -> (cols, List.rev kept, [])
      | g :: rest ->
          let w = display_width g in
          if cols + w > max_cols then (cols, List.rev kept, g :: rest)
          else if cols + w = max_cols then
            (cols + w, List.rev (g :: kept), rest)
          else go (cols + w) (g :: kept) rest
    in
    let cols, kept, rest = go 0 [] (graphemes text) in
    (String.concat "" kept, String.concat "" rest, cols)

let middle_label text width =
  middle_label_with_suffix text width 0

(* Extension = after the LAST '.', only when it contains
   no path separator; its width + 1 is reserved. *)
let filename_label name width =
  let extension_width =
    let rec last_dot i acc =
      if i >= String.length name then acc
      else last_dot (i + 1) (if name.[i] = '.' then Some i else acc)
    in
    match last_dot 0 None with
    | Some i ->
        let ext =
          String.sub name (i + 1) (String.length name - i - 1)
        in
        if String.contains ext '/' || String.contains ext '\\'
        then 0
        else display_width ext + 1
    | None -> 0
  in
  middle_label_with_suffix name width extension_width

let document_label parts width =
  let name = String.concat "/" (List.rev parts) in
  if display_width name <= width then name
  else if List.length parts < 2 || width < 4 then
    filename_label name width
  else
    let directory = List.nth parts (List.length parts - 1) in
    let budget = min (width / 2) (display_width directory) in
    let directory = middle_label directory budget in
    let filename =
      filename_label (List.hd parts)
        (max 0 (width - (display_width directory + 1)))
    in
    directory ^ "/" ^ filename

(* ============ markdown_text_merge.rs ============ *)

type md_event =
  | Md_text of string
  | Md_other of string (* tag *)

(* Adjacent Text events merge into one, contents
   concatenated verbatim (parser-decoded, never
   reconstructed from source), range start from the
   first, end from the last merged.  A lone text event
   passes through untouched; non-text breaks the run. *)
let decoded_text_merge events =
  let rec go acc = function
    | [] -> List.rev acc
    | (Md_text text, (start, end_)) :: rest ->
        let rec absorb merged end_ = function
          | (Md_text next, (_, next_end)) :: rest ->
              absorb (merged ^ next) next_end rest
          | rest -> (merged, end_, rest)
        in
        let merged, end_, rest = absorb text end_ rest in
        go ((Md_text merged, (start, end_)) :: acc) rest
    | event :: rest -> go (event :: acc) rest
  in
  go [] events

(* ============ live_wrap.rs ============ *)

type wrap_row = { row_text : string; explicit_break : bool }

let wrap_row_width row = display_width row.row_text

type row_builder = {
  target_width : int;
  current_line : string;
  rows : wrap_row list;
}

let row_builder_new target_width =
  { target_width = max 1 target_width;
    current_line = "";
    rows = [] }

(* wrap_current_line: emit full prefixes as non-explicit
   rows; a line that fits stays buffered for appends; an
   indivisible grapheme wider than the target is emitted
   whole (taken = 0 escape) instead of looping. *)
let rec wrap_current_line rb =
  if rb.current_line = "" then rb
  else
    let prefix, suffix, taken =
      take_prefix_by_width rb.current_line rb.target_width
    in
    if taken = 0 then
      match graphemes rb.current_line with
      | [] -> rb
      | g :: rest ->
          wrap_current_line
            { rb with
              rows =
                rb.rows
                @ [ { row_text = g; explicit_break = false } ];
              current_line = String.concat "" rest }
    else if suffix = "" then rb
    else
      wrap_current_line
        { rb with
          rows =
            rb.rows
            @ [ { row_text = prefix; explicit_break = false } ];
          current_line = suffix }

(* flush on explicit break: after wrapping, an empty
   current line (ended exactly on a boundary, or an
   empty logical line) becomes an empty explicit row so
   fragmentation invariance holds; leftover becomes the
   explicit row. *)
let flush_current_line rb explicit_break =
  let rb = wrap_current_line rb in
  if not explicit_break then { rb with current_line = "" }
  else if rb.current_line = "" then
    { rb with
      rows = rb.rows @ [ { row_text = ""; explicit_break = true } ];
      current_line = "" }
  else
    { rb with
      rows =
        rb.rows
        @ [ { row_text = rb.current_line; explicit_break = true } ];
      current_line = "" }

let row_builder_push_fragment rb fragment =
  if fragment = "" then rb
  else
    let parts = String.split_on_char '\n' fragment in
    let rec go rb = function
      | [] -> rb
      | [ last ] ->
          if last = "" then rb
          else
            wrap_current_line
              { rb with current_line = rb.current_line ^ last }
      | part :: rest ->
          let rb =
            { rb with current_line = rb.current_line ^ part }
          in
          go (flush_current_line rb true) rest
    in
    go rb parts

(* set_width rewraps everything: rows re-joined with
   '\n' after explicit rows, plus the current line,
   pushed as one fragment at the new width. *)
let row_builder_set_width rb width =
  let all =
    String.concat ""
      (List.map
         (fun row ->
           row.row_text ^ if row.explicit_break then "\n" else "")
         rb.rows)
    ^ rb.current_line
  in
  row_builder_push_fragment
    { target_width = max 1 width; current_line = ""; rows = [] }
    all

let row_builder_rows rb = rb.rows

let row_builder_display_rows rb =
  if rb.current_line = "" then rb.rows
  else
    rb.rows
    @ [ { row_text = rb.current_line; explicit_break = false } ]

(* Drain oldest rows beyond max_keep display rows
   (current partial line counts); only committed rows
   drain, never the partial line. *)
let row_builder_drain_commit_ready rb max_keep =
  let display_count =
    List.length rb.rows
    + if rb.current_line = "" then 0 else 1
  in
  if display_count <= max_keep then (rb, [])
  else
    let to_commit = display_count - max_keep in
    let commit_count = min to_commit (List.length rb.rows) in
    let rec split k acc = function
      | rest when k = 0 -> (List.rev acc, rest)
      | x :: rest -> split (k - 1) (x :: acc) rest
      | [] -> (List.rev acc, [])
    in
    let drained, kept = split commit_count [] rb.rows in
    ({ rb with rows = kept }, drained)
