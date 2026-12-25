(* String truncation, JSON string helpers and strict
   templating.

   Upstream sources: codex-rs/utils/string/src/lib.rs
   (take_bytes_at_char_boundary, sanitize_metric_tag_value,
   find_uuids, normalize_markdown_hash_location_suffix),
   utils/string/src/truncate.rs (TextTruncation,
   plan_token_truncation, truncate_middle_chars,
   truncate_middle_with_marker,
   truncate_middle_with_token_budget, approx_token_count,
   approx_bytes_for_tokens, approx_tokens_from_byte_count),
   utils/string/src/json.rs (serialized_json_bytes,
   to_ascii_json_string, to_json_string_bounded) and
   utils/template/src/lib.rs (Template parse/render,
   TemplateParseError, TemplateRenderError, TemplateError).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): UTF-8 boundary walking style
   from Codex_config_unicode, sorted-set ordering from
   Codex_config_merge.  ococ has no token-budget middle
   truncation, metric-tag sanitizer, UUID finder, ASCII
   JSON formatter or strict template engine; those bodies
   are new, transcribed from upstream.  Serialized JSON
   text is the injected boundary for the json.rs helpers
   (serde Serialize itself is not modelled). *)

let string_truncation_template_coverage =
  [ ("truncate.rs token/chars/marker arms",
     "split budget, floor/ceil boundaries, marker outside budget");
    ("approx token arithmetic",
     "saturating ceil division at the upstream byte ratio");
    ("metric tag / uuid / hash location",
     "sanitize+trim+cap, regex shape, #L..C.. conversion");
    ("json.rs helpers",
     "byte counter, ascii \\uXXXX fragments, bounded writer");
    ("template parse",
     "escapes, empty/nested/unmatched/unterminated positions");
    ("template render",
     "duplicate/extra/missing order, sorted placeholders") ]

(* ---------- UTF-8 boundaries ---------- *)

let utf8_width s i =
  let c = Char.code s.[i] in
  if c < 0x80 then 1
  else if c >= 0xc0 && c <= 0xdf then 2
  else if c >= 0xe0 && c <= 0xef then 3
  else if c >= 0xf0 && c <= 0xf7 then 4
  else 1

let is_continuation s i =
  i < String.length s && Char.code s.[i] land 0xc0 = 0x80

(* str::floor_char_boundary *)
let floor_char_boundary s index =
  let n = String.length s in
  let index = max 0 (min index n) in
  let rec go i = if i > 0 && is_continuation s i then go (i - 1) else i in
  go index

(* str::ceil_char_boundary *)
let ceil_char_boundary s index =
  let n = String.length s in
  if index <= 0 then 0
  else if index >= n then n
  else
    let rec go i =
      if i < n && is_continuation s i then go (i + 1) else i
    in
    go index

let char_indices s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else go (i + utf8_width s i) ((i, utf8_width s i) :: acc)
  in
  go 0 []

let decode_codepoint s i =
  let b j = Char.code s.[j] in
  match utf8_width s i with
  | 1 -> b i
  | 2 -> ((b i land 0x1f) lsl 6) lor (b (i + 1) land 0x3f)
  | 3 ->
      ((b i land 0x0f) lsl 12)
      lor ((b (i + 1) land 0x3f) lsl 6)
      lor (b (i + 2) land 0x3f)
  | _ ->
      ((b i land 0x07) lsl 18)
      lor ((b (i + 1) land 0x3f) lsl 12)
      lor ((b (i + 2) land 0x3f) lsl 6)
      lor (b (i + 3) land 0x3f)

(* ---------- lib.rs ---------- *)

let take_bytes_at_char_boundary s max_bytes =
  String.sub s 0 (floor_char_boundary s max_bytes)

(* Only ASCII alphanumeric, '.', '_', '-', '/' survive;
   other chars become '_', underscores are trimmed from
   both ends, an all-punctuation result is "unspecified",
   and the result is capped at 256 bytes (the cap can cut
   after trimming, so a trailing '_' may reappear). *)
let sanitize_metric_tag_value value =
  let max_len = 256 in
  let sanitized =
    String.concat ""
      (List.map
         (fun (i, width) ->
           let cp = decode_codepoint value i in
           if
             cp < 0x80
             && ((cp >= 0x30 && cp <= 0x39)
                 || (cp >= 0x41 && cp <= 0x5a)
                 || (cp >= 0x61 && cp <= 0x7a)
                 || cp = 0x2e || cp = 0x5f || cp = 0x2d
                 || cp = 0x2f)
           then String.sub value i width
           else "_")
         (char_indices value))
  in
  let n = String.length sanitized in
  let lo = ref 0 and hi = ref n in
  while !lo < n && sanitized.[!lo] = '_' do incr lo done;
  while !hi > !lo && sanitized.[!hi - 1] = '_' do decr hi done;
  let trimmed = String.sub sanitized !lo (!hi - !lo) in
  let has_alnum =
    String.exists
      (fun c ->
        (c >= '0' && c <= '9')
        || (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z'))
      trimmed
  in
  if trimmed = "" || not has_alnum then "unspecified"
  else if String.length trimmed <= max_len then trimmed
  else String.sub trimmed 0 max_len

(* regex_lite [0-9A-Fa-f]{8}-...-{12}, leftmost,
   non-overlapping, no word boundaries. *)
let find_uuids s =
  let n = String.length s in
  let is_hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let matches_at i =
    i + 36 <= n
    &&
    let ok = ref true in
    for j = 0 to 35 do
      let c = s.[i + j] in
      if j = 8 || j = 13 || j = 18 || j = 23 then
        (if c <> '-' then ok := false)
      else if not (is_hex c) then ok := false
    done;
    !ok
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else if matches_at i then
      go (i + 36) (String.sub s i 36 :: acc)
    else go (i + utf8_width s i) acc
  in
  go 0 []

(* No digit validation upstream: any text after L (and C)
   is carried through. *)
let parse_markdown_hash_location_point point =
  if String.length point = 0 || point.[0] <> 'L' then None
  else
    let point = String.sub point 1 (String.length point - 1) in
    match String.index_opt point 'C' with
    | Some i ->
        Some
          ( String.sub point 0 i,
            Some
              (String.sub point (i + 1)
                 (String.length point - i - 1)) )
    | None -> Some (point, None)

let normalize_markdown_hash_location_suffix suffix =
  if String.length suffix = 0 || suffix.[0] <> '#' then None
  else
    let fragment = String.sub suffix 1 (String.length suffix - 1) in
    let start, end_ =
      match String.index_opt fragment '-' with
      | Some i ->
          ( String.sub fragment 0 i,
            Some
              (String.sub fragment (i + 1)
                 (String.length fragment - i - 1)) )
      | None -> (fragment, None)
    in
    match parse_markdown_hash_location_point start with
    | None -> None
    | Some (start_line, start_column) ->
        let buf = Buffer.create 16 in
        Buffer.add_char buf ':';
        Buffer.add_string buf start_line;
        (match start_column with
         | Some column ->
             Buffer.add_char buf ':';
             Buffer.add_string buf column
         | None -> ());
        (match end_ with
         | None -> Some (Buffer.contents buf)
         | Some end_ -> (
             match parse_markdown_hash_location_point end_ with
             | None -> None
             | Some (end_line, end_column) ->
                 Buffer.add_char buf '-';
                 Buffer.add_string buf end_line;
                 (match end_column with
                  | Some column ->
                      Buffer.add_char buf ':';
                      Buffer.add_string buf column
                  | None -> ());
                 Some (Buffer.contents buf)))

(* ---------- truncate.rs ---------- *)

let approx_bytes_per_token = 4

let saturating_add a b =
  if a > max_int - b then max_int else a + b

let saturating_mul a b =
  if a <> 0 && b > max_int / a then max_int else a * b

let approx_token_count text =
  saturating_add (String.length text)
    (approx_bytes_per_token - 1)
  / approx_bytes_per_token

let approx_bytes_for_tokens tokens =
  saturating_mul tokens approx_bytes_per_token

let approx_tokens_from_byte_count bytes =
  let bytes = Int64.of_int bytes in
  Int64.div
    (Int64.add bytes
       (Int64.of_int (approx_bytes_per_token - 1)))
    (Int64.of_int approx_bytes_per_token)

let split_budget budget =
  let left = budget / 2 in
  (left, budget - left)

let assemble_truncated_output prefix suffix marker =
  prefix ^ marker ^ suffix

type text_truncation = {
  removed_start : int;
  removed_end : int;
  marker : string;
}

let text_truncation_apply truncation original =
  assemble_truncated_output
    (String.sub original 0 truncation.removed_start)
    (String.sub original truncation.removed_end
       (String.length original - truncation.removed_end))
    truncation.marker

(* The marker is outside the retained-text budget. *)
let plan_token_truncation s max_tokens =
  let max_bytes = approx_bytes_for_tokens max_tokens in
  if String.length s <= max_bytes then None
  else
    let left_budget, right_budget = split_budget max_bytes in
    let removed_start = floor_char_boundary s left_budget in
    let removed_end =
      ceil_char_boundary s (String.length s - right_budget)
    in
    let removed_tokens =
      approx_tokens_from_byte_count
        (String.length s - max_bytes)
    in
    Some
      { removed_start;
        removed_end;
        marker =
          Printf.sprintf "\xe2\x80\xa6%Ld tokens truncated\xe2\x80\xa6"
            removed_tokens }

let split_string s beginning_bytes end_bytes =
  if s = "" then (0, "", "")
  else
    let len = String.length s in
    let tail_start_target = max 0 (len - end_bytes) in
    let prefix_end = ref 0 in
    let suffix_start = ref len in
    let removed_chars = ref 0 in
    let suffix_started = ref false in
    List.iter
      (fun (idx, width) ->
        let char_end = idx + width in
        if char_end <= beginning_bytes then prefix_end := char_end
        else if idx >= tail_start_target then (
          if not !suffix_started then (
            suffix_start := idx;
            suffix_started := true))
        else incr removed_chars)
      (char_indices s);
    if !suffix_start < !prefix_end then
      suffix_start := !prefix_end;
    ( !removed_chars,
      String.sub s 0 !prefix_end,
      String.sub s !suffix_start (len - !suffix_start) )

let truncate_middle_chars s max_bytes =
  if String.length s <= max_bytes then s
  else
    let left_budget, right_budget = split_budget max_bytes in
    let removed_chars, left, right =
      split_string s left_budget right_budget
    in
    assemble_truncated_output left right
      (Printf.sprintf "\xe2\x80\xa6%d chars truncated\xe2\x80\xa6"
         removed_chars)

(* Result including marker fits max_bytes; if the marker
   itself does not fit, the longest original prefix that
   does is returned. *)
let truncate_middle_with_marker s max_bytes marker =
  if String.length s <= max_bytes then s
  else if max_bytes < String.length marker then
    String.sub s 0 (floor_char_boundary s max_bytes)
  else
    let content_budget = max_bytes - String.length marker in
    let left_budget, right_budget = split_budget content_budget in
    let prefix_end = floor_char_boundary s left_budget in
    let suffix_start =
      ceil_char_boundary s
        (max 0 (String.length s - right_budget))
    in
    assemble_truncated_output
      (String.sub s 0 prefix_end)
      (String.sub s suffix_start
         (String.length s - suffix_start))
      marker

let truncate_middle_with_token_budget s max_tokens =
  match plan_token_truncation s max_tokens with
  | None -> (s, None)
  | Some truncation ->
      let truncated = text_truncation_apply truncation s in
      let total_tokens = Int64.of_int (approx_token_count s) in
      if truncated = s then (truncated, None)
      else (truncated, Some total_tokens)

(* ---------- json.rs ---------- *)

(* JsonByteCounter: saturating_add over writer chunks. *)
let serialized_json_bytes serialized =
  List.fold_left
    (fun acc chunk -> saturating_add acc (String.length chunk))
    0 serialized

(* AsciiJsonFormatter::write_string_fragment: non-ASCII
   chars become \uXXXX per UTF-16 code unit, lowercase hex,
   surrogate pairs for astral planes. *)
let ascii_json_escape_fragment fragment =
  let buf = Buffer.create (String.length fragment) in
  List.iter
    (fun (i, width) ->
      let cp = decode_codepoint fragment i in
      if cp < 0x80 then Buffer.add_substring buf fragment i width
      else if cp <= 0xffff then
        Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
      else
        let v = cp - 0x10000 in
        Buffer.add_string buf
          (Printf.sprintf "\\u%04x\\u%04x"
             (0xd800 + (v lsr 10))
             (0xdc00 + (v land 0x3ff))))
    (char_indices fragment);
  Buffer.contents buf

(* Apply the formatter to a serialized JSON document: only
   string fragments (keys and values) are escaped; existing
   escape sequences pass through untouched. *)
let to_ascii_json_string serialized =
  let n = String.length serialized in
  let buf = Buffer.create n in
  let rec go i in_string =
    if i < n then
      let c = serialized.[i] in
      if not in_string then (
        Buffer.add_char buf c;
        go (i + 1) (c = '"'))
      else if c = '\\' && i + 1 < n then (
        Buffer.add_substring buf serialized i 2;
        go (i + 2) true)
      else if c = '"' then (
        Buffer.add_char buf c;
        go (i + 1) false)
      else
        let width = utf8_width serialized i in
        let cp = decode_codepoint serialized i in
        if cp < 0x80 then (
          Buffer.add_substring buf serialized i width;
          go (i + width) true)
        else (
          Buffer.add_string buf
            (ascii_json_escape_fragment
               (String.sub serialized i width));
          go (i + width) true)
  in
  go 0 false;
  Buffer.contents buf

(* BoundedBuffer: a write that would exceed the bound
   fails whole with WriteZero / this wording; chunking is
   the serializer's, modelled here over the full text. *)
let to_json_string_bounded serialized max_bytes =
  if String.length serialized > max_bytes then
    Error ("WriteZero", "JSON byte limit exceeded")
  else Ok serialized

(* ---------- template lib.rs ---------- *)

type template_parse_error =
  | Empty_placeholder of int
  | Nested_placeholder of int
  | Unmatched_closing_delimiter of int
  | Unterminated_placeholder of int

let template_parse_error_to_string = function
  | Empty_placeholder start ->
      Printf.sprintf "template placeholder at byte %d is empty"
        start
  | Nested_placeholder start ->
      Printf.sprintf
        "template placeholder starting at byte %d contains a \
         nested `{{`"
        start
  | Unmatched_closing_delimiter start ->
      Printf.sprintf
        "template contains an unmatched `}}` at byte %d" start
  | Unterminated_placeholder start ->
      Printf.sprintf
        "template placeholder starting at byte %d is missing \
         `}}`"
        start

type template_render_error =
  | Duplicate_value of string
  | Extra_value of string
  | Missing_value of string

let template_render_error_to_string = function
  | Duplicate_value name ->
      Printf.sprintf
        "template value `%s` was provided more than once" name
  | Extra_value name ->
      Printf.sprintf
        "template value `%s` is not used by this template" name
  | Missing_value name ->
      Printf.sprintf
        "template placeholder `%s` is missing a value" name

type template_error =
  | Template_parse of template_parse_error
  | Template_render of template_render_error

let template_error_to_string = function
  | Template_parse e -> template_parse_error_to_string e
  | Template_render e -> template_render_error_to_string e

type template_segment =
  | Literal of string
  | Placeholder of string

type template = {
  placeholders : string list; (* BTreeSet: sorted, unique *)
  segments : template_segment list;
}

let starts_with_at s i prefix =
  let lp = String.length prefix in
  i + lp <= String.length s && String.sub s i lp = prefix

(* Rust char::is_whitespace: the Unicode White_Space
   property (U+0009-U+000D, U+0020, U+0085, U+00A0,
   U+1680, U+2000-U+200A, U+2028, U+2029, U+202F,
   U+205F, U+3000); U+200B and U+FEFF are not included. *)
let is_rust_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f
  || cp = 0x205f || cp = 0x3000

let trim_template_name s =
  (* Rust str::trim over Unicode whitespace. *)
  let indices = char_indices s in
  let rec drop_front = function
    | (i, _) :: rest when is_rust_whitespace (decode_codepoint s i) ->
        drop_front rest
    | rest -> rest
  in
  match drop_front indices with
  | [] -> ""
  | (lo, _) :: _ as kept ->
      let rec last_non_ws acc = function
        | [] -> acc
        | (i, width) :: rest ->
            if is_rust_whitespace (decode_codepoint s i) then
              last_non_ws acc rest
            else last_non_ws (i + width) rest
      in
      let hi = last_non_ws lo kept in
      String.sub s lo (hi - lo)

let parse_placeholder source start =
  let placeholder_start = start + 2 in
  let n = String.length source in
  let rec go cursor =
    if cursor >= n then Error (Unterminated_placeholder start)
    else if starts_with_at source cursor "{{" then
      Error (Nested_placeholder start)
    else if starts_with_at source cursor "}}" then
      let placeholder =
        trim_template_name
          (String.sub source placeholder_start
             (cursor - placeholder_start))
      in
      if placeholder = "" then Error (Empty_placeholder start)
      else Ok (placeholder, cursor + 2)
    else go (cursor + utf8_width source cursor)
  in
  go placeholder_start

let template_parse source =
  let n = String.length source in
  let push_literal segments literal =
    if literal = "" then segments
    else
      match segments with
      | Literal existing :: rest ->
          Literal (existing ^ literal) :: rest
      | _ -> Literal literal :: segments
  in
  let rec go cursor literal_start placeholders segments =
    if cursor >= n then
      Ok
        { placeholders = List.sort_uniq String.compare placeholders;
          segments =
            List.rev
              (push_literal segments
                 (String.sub source literal_start
                    (n - literal_start))) }
    else if starts_with_at source cursor "{{{{" then
      let segments =
        push_literal
          (push_literal segments
             (String.sub source literal_start
                (cursor - literal_start)))
          "{{"
      in
      go (cursor + 4) (cursor + 4) placeholders segments
    else if starts_with_at source cursor "}}}}" then
      let segments =
        push_literal
          (push_literal segments
             (String.sub source literal_start
                (cursor - literal_start)))
          "}}"
      in
      go (cursor + 4) (cursor + 4) placeholders segments
    else if starts_with_at source cursor "{{" then
      let segments =
        push_literal segments
          (String.sub source literal_start
             (cursor - literal_start))
      in
      (match parse_placeholder source cursor with
       | Error _ as e -> e
       | Ok (placeholder, next_cursor) ->
           go next_cursor next_cursor
             (placeholder :: placeholders)
             (Placeholder placeholder :: segments))
    else if starts_with_at source cursor "}}" then
      Error (Unmatched_closing_delimiter cursor)
    else go (cursor + utf8_width source cursor) literal_start
           placeholders segments
  in
  go 0 0 [] []

let build_variable_map variables =
  let rec go map = function
    | [] -> Ok map
    | (name, value) :: rest ->
        if List.mem_assoc name map then
          Error (Duplicate_value name)
        else go ((name, value) :: map) rest
  in
  go [] variables

(* Missing is reported (sorted placeholder order) before
   extra (sorted variable order); duplicate beats both. *)
let template_render template variables =
  match build_variable_map variables with
  | Error _ as e -> e
  | Ok map -> (
      match
        List.find_opt
          (fun p -> not (List.mem_assoc p map))
          template.placeholders
      with
      | Some missing -> Error (Missing_value missing)
      | None -> (
          let names =
            List.sort String.compare (List.map fst map)
          in
          match
            List.find_opt
              (fun name ->
                not (List.mem name template.placeholders))
              names
          with
          | Some extra -> Error (Extra_value extra)
          | None ->
              Ok
                (String.concat ""
                   (List.map
                      (function
                        | Literal literal -> literal
                        | Placeholder name -> List.assoc name map)
                      template.segments))))

let render_template source variables =
  match template_parse source with
  | Error e -> Error (Template_parse e)
  | Ok template -> (
      match template_render template variables with
      | Ok _ as ok -> ok
      | Error e -> Error (Template_render e))

(* Derived Debug / Error::source / From bodies.  String
   Debug escapes the quote, backslash and \n/\r/\t, other
   C0/C1 controls and DEL as \u{...}; printable text
   (including non-ASCII) is carried through. *)
let rust_debug_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  List.iter
    (fun (i, width) ->
      let cp = decode_codepoint s i in
      match cp with
      | 0x22 -> Buffer.add_string buf "\\\""
      | 0x5c -> Buffer.add_string buf "\\\\"
      | 0x0a -> Buffer.add_string buf "\\n"
      | 0x0d -> Buffer.add_string buf "\\r"
      | 0x09 -> Buffer.add_string buf "\\t"
      | _ when cp < 0x20 || (cp >= 0x7f && cp <= 0x9f) ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" cp)
      | _ -> Buffer.add_substring buf s i width)
    (char_indices s);
  Buffer.add_char buf '"';
  Buffer.contents buf

let template_parse_error_debug = function
  | Empty_placeholder start ->
      Printf.sprintf "EmptyPlaceholder { start: %d }" start
  | Nested_placeholder start ->
      Printf.sprintf "NestedPlaceholder { start: %d }" start
  | Unmatched_closing_delimiter start ->
      Printf.sprintf "UnmatchedClosingDelimiter { start: %d }"
        start
  | Unterminated_placeholder start ->
      Printf.sprintf "UnterminatedPlaceholder { start: %d }"
        start

let template_render_error_debug = function
  | Duplicate_value name ->
      Printf.sprintf "DuplicateValue { name: %s }"
        (rust_debug_string name)
  | Extra_value name ->
      Printf.sprintf "ExtraValue { name: %s }"
        (rust_debug_string name)
  | Missing_value name ->
      Printf.sprintf "MissingValue { name: %s }"
        (rust_debug_string name)

let template_error_debug = function
  | Template_parse e ->
      Printf.sprintf "Parse(%s)" (template_parse_error_debug e)
  | Template_render e ->
      Printf.sprintf "Render(%s)" (template_render_error_debug e)

let template_error_of_parse e = Template_parse e
let template_error_of_render e = Template_render e

(* Error::source: the wrapped error, rendered as its
   Display text (the trait object itself is not modelled). *)
let template_error_source = function
  | Template_parse e -> Some (template_parse_error_to_string e)
  | Template_render e -> Some (template_render_error_to_string e)

let template_segment_debug = function
  | Literal literal ->
      Printf.sprintf "Literal(%s)" (rust_debug_string literal)
  | Placeholder name ->
      Printf.sprintf "Placeholder(%s)" (rust_debug_string name)

let template_debug template =
  Printf.sprintf "Template { placeholders: {%s}, segments: [%s] }"
    (String.concat ", "
       (List.map rust_debug_string template.placeholders))
    (String.concat ", "
       (List.map template_segment_debug template.segments))

(* Template::placeholders: ExactSizeIterator over the
   sorted unique set. *)
let template_placeholders template = template.placeholders
