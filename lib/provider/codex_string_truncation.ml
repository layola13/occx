(* String truncation and text helpers semantics.
   Upstream: utils/string/src/{lib,truncate,json}.rs (52baeae),
   transcribed in full: take_bytes_at_char_boundary,
   sanitize_metric_tag_value, find_uuids,
   normalize_markdown_hash_location_suffix, TextTruncation /
   plan_token_truncation / truncate_middle_* / approx token
   counting, serialized_json_bytes, to_ascii_json_string and
   to_json_string_bounded. The sanitize and ASCII-JSON arms
   already existed inside Codex_analytics_statsig_otel and
   Codex_json for their call sites; this module is the crate
   body itself, executed over Codex_json values (serde_json
   Value shape) and Codex_encoding_utilities UTF-8 decoding,
   copy-style reuse, no ocaml_opencode_lib link. Embedded
   upstream constants (marker wording, byte-per-token ratio,
   tag length bound, error wording) copied 1:1.
   Transcription only: no network/login/dialogue verification. *)

module J = Codex_json
module U = Codex_encoding_utilities

(* ================================================================== *)
(* Char boundaries (Rust str::floor_char_boundary /                  *)
(* ceil_char_boundary / is_char_boundary)                            *)
(* ================================================================== *)

let is_char_boundary s i =
  let n = String.length s in
  if i < 0 || i > n then false
  else if i = 0 || i = n then true
  else Char.code s.[i] land 0xc0 <> 0x80

let floor_char_boundary s index =
  let n = String.length s in
  let index = if index > n then n else if index < 0 then 0 else index in
  let rec go i = if is_char_boundary s i then i else go (i - 1) in
  go index

let ceil_char_boundary s index =
  let n = String.length s in
  let index = if index > n then n else if index < 0 then 0 else index in
  let rec go i = if is_char_boundary s i then i else go (i + 1) in
  go index

(* lib.rs take_bytes_at_char_boundary: prefix within a byte budget. *)
let take_bytes_at_char_boundary s max_bytes =
  String.sub s 0 (floor_char_boundary s max_bytes)

(* ================================================================== *)
(* lib.rs sanitize_metric_tag_value                                  *)
(* ================================================================== *)

let sanitize_metric_tag_max_len = 256

let sanitize_metric_tag_value value =
  let buf = Buffer.create (String.length value) in
  let n = String.length value in
  let rec go i =
    if i < n then begin
      match U.utf8_decode_at value i with
      | Some cp, used ->
          let allowed =
            (cp >= 0x30 && cp <= 0x39)
            || (cp >= 0x41 && cp <= 0x5a)
            || (cp >= 0x61 && cp <= 0x7a)
            || cp = 0x2e || cp = 0x5f || cp = 0x2d || cp = 0x2f
          in
          Buffer.add_char buf (if allowed then Char.chr cp else '_');
          go (i + used)
      | None, used ->
          Buffer.add_char buf '_';
          go (i + max 1 used)
    end
  in
  go 0;
  let sanitized = Buffer.contents buf in
  (* trim_matches('_') on both ends *)
  let len = String.length sanitized in
  let lo = ref 0 and hi = ref len in
  while !lo < !hi && sanitized.[!lo] = '_' do
    incr lo
  done;
  while !hi > !lo && sanitized.[!hi - 1] = '_' do
    decr hi
  done;
  let trimmed = String.sub sanitized !lo (!hi - !lo) in
  let has_alnum = ref false in
  String.iter
    (fun c ->
      if
        (c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z')
      then has_alnum := true)
    trimmed;
  if trimmed = "" || not !has_alnum then "unspecified"
  else if String.length trimmed <= sanitize_metric_tag_max_len then trimmed
  else String.sub trimmed 0 sanitize_metric_tag_max_len

(* ================================================================== *)
(* lib.rs find_uuids: regex_lite pattern                             *)
(* [0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-      *)
(* [0-9A-Fa-f]{12}, leftmost non-overlapping matches.                *)
(* ================================================================== *)

let uuid_pattern = "[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}"
let uuid_text_len = 36

let is_hex_digit c =
  (c >= '0' && c <= '9') || (c >= 'A' && c <= 'F') || (c >= 'a' && c <= 'f')

let uuid_match_at s i =
  let n = String.length s in
  if i + uuid_text_len > n then false
  else begin
    let ok = ref true in
    for k = 0 to uuid_text_len - 1 do
      let c = s.[i + k] in
      if k = 8 || k = 13 || k = 18 || k = 23 then begin
        if c <> '-' then ok := false
      end
      else if not (is_hex_digit c) then ok := false
    done;
    !ok
  end

let find_uuids s =
  let n = String.length s in
  let rec go i acc =
    if i + uuid_text_len > n then List.rev acc
    else if uuid_match_at s i then
      go (i + uuid_text_len) (String.sub s i uuid_text_len :: acc)
    else go (i + 1) acc
  in
  go 0 []

(* ================================================================== *)
(* lib.rs normalize_markdown_hash_location_suffix                    *)
(* ================================================================== *)

let split_once_char c s =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )

let parse_markdown_hash_location_point point =
  if String.length point = 0 || point.[0] <> 'L' then None
  else begin
    let rest = String.sub point 1 (String.length point - 1) in
    match split_once_char 'C' rest with
    | Some (line, column) -> Some (line, Some column)
    | None -> Some (rest, None)
  end

let normalize_markdown_hash_location_suffix suffix =
  if String.length suffix = 0 || suffix.[0] <> '#' then None
  else begin
    let fragment = String.sub suffix 1 (String.length suffix - 1) in
    let start, finish =
      match split_once_char '-' fragment with
      | Some (a, b) -> (a, Some b)
      | None -> (fragment, None)
    in
    match parse_markdown_hash_location_point start with
    | None -> None
    | Some (start_line, start_column) -> begin
        let buf = Buffer.create 16 in
        Buffer.add_char buf ':';
        Buffer.add_string buf start_line;
        (match start_column with
         | Some column ->
             Buffer.add_char buf ':';
             Buffer.add_string buf column
         | None -> ());
        match finish with
        | None -> Some (Buffer.contents buf)
        | Some end_point -> begin
            match parse_markdown_hash_location_point end_point with
            | None -> None
            | Some (end_line, end_column) ->
                Buffer.add_char buf '-';
                Buffer.add_string buf end_line;
                (match end_column with
                 | Some column ->
                     Buffer.add_char buf ':';
                     Buffer.add_string buf column
                 | None -> ());
                Some (Buffer.contents buf)
          end
      end
  end

(* ================================================================== *)
(* truncate.rs                                                       *)
(* ================================================================== *)

let approx_bytes_per_token = 4

(* Rust usize saturating arithmetic; budgets and counts are
   unsigned upstream, so negative OCaml inputs clamp to 0 at
   the entry points below instead of wrapping. *)
let saturating_add_int a b =
  if b > 0 && a > max_int - b then max_int
  else if b < 0 && a < min_int - b then min_int
  else a + b

let saturating_mul_int a b =
  if a = 0 || b = 0 then 0
  else if a > 0 && b > 0 && b > max_int / a then max_int
  else if a < 0 && b < 0 && a < max_int / b then max_int
  else if a > 0 && b < 0 && b < min_int / a then min_int
  else if a < 0 && b > 0 && a < min_int / b then min_int
  else a * b

let clamp_budget n = if n < 0 then 0 else n

type text_truncation = {
  removed_start : int;
  removed_end : int;
  marker : string;
}

let assemble_truncated_output prefix suffix marker =
  prefix ^ marker ^ suffix

let text_truncation_apply truncation original =
  assemble_truncated_output
    (String.sub original 0 truncation.removed_start)
    (String.sub original truncation.removed_end
       (String.length original - truncation.removed_end))
    truncation.marker

let approx_bytes_for_tokens tokens =
  saturating_mul_int (clamp_budget tokens) approx_bytes_per_token

let approx_token_count text =
  saturating_add_int (String.length text) (approx_bytes_per_token - 1)
  / approx_bytes_per_token

let approx_tokens_from_byte_count bytes =
  (* saturating_add((ratio - 1)) over the u64 byte count *)
  let bytes64 = Int64.of_int (clamp_budget bytes) in
  let bump = Int64.of_int (approx_bytes_per_token - 1) in
  let bumped =
    if bytes64 > Int64.sub Int64.max_int bump then Int64.max_int
    else Int64.add bytes64 bump
  in
  Int64.div bumped (Int64.of_int approx_bytes_per_token)

let split_budget budget =
  let budget = clamp_budget budget in
  let left = budget / 2 in
  (left, budget - left)

let plan_token_truncation s max_tokens =
  let max_bytes = approx_bytes_for_tokens max_tokens in
  if String.length s <= max_bytes then None
  else begin
    let left_budget, right_budget = split_budget max_bytes in
    let removed_start = floor_char_boundary s left_budget in
    let removed_end =
      ceil_char_boundary s (String.length s - right_budget)
    in
    let removed_tokens =
      approx_tokens_from_byte_count (String.length s - max_bytes)
    in
    Some
      {
        removed_start;
        removed_end;
        marker =
          Printf.sprintf "\xe2\x80\xa6%Ld tokens truncated\xe2\x80\xa6"
            removed_tokens;
      }
  end

(* split_string: char walk, prefix chars fully inside the head
   budget, suffix from the first char starting at/after the tail
   target, everything between counted as removed. *)
let split_string s beginning_bytes end_bytes =
  let beginning_bytes = clamp_budget beginning_bytes in
  let end_bytes = clamp_budget end_bytes in
  if s = "" then (0, "", "")
  else begin
    let len = String.length s in
    let tail_start_target = max 0 (len - end_bytes) in
    let prefix_end = ref 0 in
    let suffix_start = ref len in
    let removed_chars = ref 0 in
    let suffix_started = ref false in
    let rec go idx =
      if idx < len then begin
        let _, used = U.utf8_decode_at s idx in
        let used = max 1 used in
        let char_end = idx + used in
        if char_end <= beginning_bytes then prefix_end := char_end
        else if idx >= tail_start_target then begin
          if not !suffix_started then begin
            suffix_start := idx;
            suffix_started := true
          end
        end
        else removed_chars := saturating_add_int !removed_chars 1;
        go char_end
      end
    in
    go 0;
    if !suffix_start < !prefix_end then suffix_start := !prefix_end;
    ( !removed_chars,
      String.sub s 0 !prefix_end,
      String.sub s !suffix_start (len - !suffix_start) )
  end

let truncate_middle_chars s max_bytes =
  let max_bytes = clamp_budget max_bytes in
  if String.length s <= max_bytes then s
  else begin
    let left_budget, right_budget = split_budget max_bytes in
    let removed_chars, left, right =
      split_string s left_budget right_budget
    in
    assemble_truncated_output left right
      (Printf.sprintf "\xe2\x80\xa6%d chars truncated\xe2\x80\xa6"
         removed_chars)
  end

let truncate_middle_with_marker s max_bytes marker =
  let max_bytes = clamp_budget max_bytes in
  if String.length s <= max_bytes then s
  else if max_bytes < String.length marker then
    take_bytes_at_char_boundary s max_bytes
  else begin
    let content_budget = max_bytes - String.length marker in
    let left_budget, right_budget = split_budget content_budget in
    let prefix_end = floor_char_boundary s left_budget in
    let suffix_start =
      ceil_char_boundary s (max 0 (String.length s - right_budget))
    in
    assemble_truncated_output
      (String.sub s 0 prefix_end)
      (String.sub s suffix_start (String.length s - suffix_start))
      marker
  end

let truncate_middle_with_token_budget s max_tokens =
  match plan_token_truncation s max_tokens with
  | None -> (s, None)
  | Some truncation ->
      let truncated = text_truncation_apply truncation s in
      let total_tokens = Int64.of_int (approx_token_count s) in
      if truncated = s then (truncated, None)
      else (truncated, Some total_tokens)

(* ================================================================== *)
(* json.rs over Codex_json values (serde_json::Value shape)          *)
(* ================================================================== *)

(* A serde_json::Value stores numbers as i64/u64/f64, so
   serialization respells float forms through ryu (1e2 ->
   100.0, 1.50 -> 1.5) and the integer -0 as i64 0; integer
   spellings in u64 range pass through verbatim.  Normalize
   before printing so the byte count and both string forms
   match the Value serializer, not the raw spelling. *)
let integer_in_value_range raw =
  (* serde_json::Number holds i64, u64 or f64: an integer
     spelling outside i64..u64 range is stored as f64. *)
  let digits =
    if String.length raw > 0 && raw.[0] = '-' then
      String.sub raw 1 (String.length raw - 1)
    else raw
  in
  let bound =
    if String.length raw > 0 && raw.[0] = '-' then "9223372036854775808"
    else "18446744073709551615"
  in
  String.length digits < String.length bound
  || (String.length digits = String.length bound && digits <= bound)

let rec normalize_value_numbers = function
  | J.Num raw -> begin
      if raw = "-0" then J.Num "0"
      else if
        String.contains raw '.' || String.contains raw 'e'
        || String.contains raw 'E'
      then
        match float_of_string_opt raw with
        | Some f when Float.is_finite f -> J.float f
        (* a non-finite f64 has no Number form; Value holds
           Null for it (serde_json::Number::from_f64) *)
        | _ -> J.Null
      else if integer_in_value_range raw then J.Num raw
      else
        match float_of_string_opt raw with
        | Some f when Float.is_finite f -> J.float f
        | _ -> J.Null
    end
  | J.Arr items -> J.Arr (List.map normalize_value_numbers items)
  | J.Obj fields ->
      (* Field order is the serializer's order: struct fields
         in declaration order, Value map entries as built.
         Only number storage is normalized here. *)
      J.Obj
        (List.map
           (fun (k, v) -> (k, normalize_value_numbers v))
           fields)
  | scalar -> scalar

(* JsonByteCounter: saturating byte count of the serialized form,
   output itself not retained. *)
let serialized_json_bytes value =
  String.length (J.to_string (normalize_value_numbers value))

(* AsciiJsonFormatter arm already executed by Codex_json. *)
let to_ascii_json_string value =
  J.to_ascii_string (normalize_value_numbers value)

(* BoundedBuffer: a write that would exceed max_bytes fails with
   WriteZero / "JSON byte limit exceeded" and nothing is retained;
   over a Value the observable result is the same all-or-nothing
   bound on the serialized byte length. *)
let json_byte_limit_error = "JSON byte limit exceeded"

let to_json_string_bounded value max_bytes =
  let serialized = J.to_string (normalize_value_numbers value) in
  if String.length serialized > max_bytes then
    Error json_byte_limit_error
  else Ok serialized

(* Upstream test vectors (lib.rs / truncate/tests.rs / json.rs
   tests), registered as checks; not executed this round. *)
let string_truncation_checks =
  [
    ("find_uuids multiple",
     find_uuids
       "x 00112233-4455-6677-8899-aabbccddeeff-k y \
        12345678-90ab-cdef-0123-456789abcdef"
     = [
         "00112233-4455-6677-8899-aabbccddeeff";
         "12345678-90ab-cdef-0123-456789abcdef";
       ]);
    ("find_uuids invalid",
     find_uuids "not-a-uuid-1234-5678-9abc-def0-123456789abc" = []);
    ("sanitize unspecified", sanitize_metric_tag_value "///" = "unspecified");
    ("sanitize replaces", sanitize_metric_tag_value "bad value!" = "bad_value");
    ( "markdown single",
      normalize_markdown_hash_location_suffix "#L74C3" = Some ":74:3" );
    ( "markdown range",
      normalize_markdown_hash_location_suffix "#L74C3-L76C9"
      = Some ":74:3-76:9" );
    ("split hello", split_string "hello world" 5 5 = (1, "hello", "world"));
    ("split zero", split_string "abc" 0 0 = (3, "", ""));
    ("split overlap", split_string "abcdef" 4 4 = (0, "abcd", "ef"));
    ( "token budget zero",
      truncate_middle_with_token_budget "abcdef" 0
      = ("\xe2\x80\xa62 tokens truncated\xe2\x80\xa6", Some 2L) );
    ( "marker total limit",
      truncate_middle_with_marker
        ("head" ^ String.make 100 'x' ^ "tail")
        32 "<truncated>"
      = "headxxxxxx<truncated>xxxxxxxtail" );
    ( "marker prefix fallback",
      String.length
        (truncate_middle_with_marker "\xf0\x9f\xa6\x80abc" 4 "marker")
      = 4 );
    ("bounded json fits", to_json_string_bounded (J.str "\xc3\xa9") 4 = Ok "\"\xc3\xa9\"");
    ("bounded json exceeds", to_json_string_bounded (J.str "\xc3\xa9") 3 = Error json_byte_limit_error);
    ("approx tokens", approx_token_count "12345" = 2);
    ("approx bytes", approx_bytes_for_tokens 3 = 12);
  ]

let string_truncation_checks_pass =
  List.for_all snd string_truncation_checks
