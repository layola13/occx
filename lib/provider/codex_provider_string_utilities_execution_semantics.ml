(* Completeness deepening round 58 (2026-12-25): utils/string
   execution本体, semantic 1:1 at 52baeae.  Earlier rounds
   transcribed string/src/{lib,truncate,json}.rs as value-level
   helpers over Codex_json (Codex_string_truncation: bounded
   output collapsed to a length check, ASCII output delegated
   to Codex_json, byte counting to String.length); this module
   executes the layer that shaping left out — the io::Write
   state machines (JsonByteCounter saturating count,
   BoundedBuffer write-that-would-exceed failure retaining
   prior bytes, AsciiJsonFormatter fragment writes), the
   serde compact serializer driving them piece by piece over
   a Value (float/-0 respelling included), and the
   truncate/lib algorithms driven as executing state
   (split_string char walk, plan/apply, regex scan).
   Overlap registered only: shaping from
   Codex_string_truncation and Codex_json; nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module J = Codex_json
module U = Codex_encoding_utilities
module S = Codex_string_truncation

let registry =
  [
    "string take bytes floor char boundary";
    "string take bytes budget beyond length and zero";
    "string sanitize allowed charset kept";
    "string sanitize invalid chars underscore";
    "string sanitize trims underscores both ends";
    "string sanitize empty and all punctuation unspecified";
    "string sanitize non ascii underscore per char";
    "string sanitize cap 256 after trim";
    "string find uuids multiple leftmost";
    "string find uuids invalid none";
    "string find uuids non ascii prefix no overlap";
    "string find uuids trailing hex consumed once";
    "string find uuids uppercase hex kept verbatim";
    "string markdown single line column";
    "string markdown range both columns";
    "string markdown missing hash none";
    "string markdown unvalidated point text verbatim";
    "string markdown second dash inside end point";
    "string approx bytes per token ratio";
    "string approx token count ceil";
    "string approx bytes for tokens saturating";
    "string approx tokens from bytes saturating u64";
    "string split budget left floor right ceil";
    "string plan truncation none when fits";
    "string plan truncation removed range and marker";
    "string plan truncation utf8 boundaries both ends";
    "string text truncation apply assembles marker";
    "string truncate middle chars removed count marker";
    "string truncate middle chars fits unchanged";
    "string truncate middle marker total limit";
    "string truncate middle marker does not fit prefix";
    "string truncate middle marker fits unchanged";
    "string truncate token budget zero limit";
    "string truncate token budget under limit none";
    "string truncate token budget utf8 partial chars out";
    "string split string prefix suffix removed";
    "string split string zero budgets";
    "string split string overlapping budgets";
    "string split string utf8 boundaries";
    "string json byte counter saturating add";
    "string json byte counter flush ok";
    "string serialized bytes counts writer pieces";
    "string serialized bytes float respelling";
    "string serialized bytes negative zero integer";
    "string ascii formatter fragment ascii runs";
    "string ascii formatter escapes bmp lowercase hex";
    "string ascii formatter surrogate pair astral";
    "string ascii formatter writer error propagates";
    "string ascii json string keys and values";
    "string ascii json control escapes serde spelling";
    "string bounded buffer exact fit ok";
    "string bounded buffer exceeding write fails writezero";
    "string bounded buffer retains prior bytes on failure";
    "string bounded json utf8 byte count";
    "string bounded json error kind and message";
  ]

let registry_count = List.length registry

(* ---------- io::Write execution ---------- *)

type io_error = { io_kind : string; io_message : string }

type writer = {
  write : string -> (int, io_error) result;
  flush : unit -> (unit, io_error) result;
}

let write_all writer bytes =
  match writer.write bytes with
  | Ok _ -> Ok ()
  | Error e -> Error e

(* JsonByteCounter: saturating_add of every write length,
   output not retained, flush is Ok. *)
type byte_counter = { mutable counter_bytes : int }

let byte_counter_new () = { counter_bytes = 0 }

let byte_counter_writer counter =
  {
    write =
      (fun bytes ->
        counter.counter_bytes <-
          S.saturating_add_int counter.counter_bytes (String.length bytes);
        Ok (String.length bytes));
    flush = (fun () -> Ok ());
  }

(* BoundedBuffer: a write longer than the remaining budget
   fails whole (WriteZero, "JSON byte limit exceeded") and
   retains nothing of that write; earlier writes stay. *)
type bounded_buffer = {
  bounded_bytes : Buffer.t;
  bounded_max : int;
}

let bounded_buffer_new max_bytes =
  { bounded_bytes = Buffer.create 64; bounded_max = max_bytes }

let bounded_buffer_contents buffer = Buffer.contents buffer.bounded_bytes

let bounded_buffer_writer buffer =
  {
    write =
      (fun bytes ->
        let remaining =
          max 0 (buffer.bounded_max - Buffer.length buffer.bounded_bytes)
        in
        if String.length bytes > remaining then
          Error
            {
              io_kind = "write_zero";
              io_message = S.json_byte_limit_error;
            }
        else begin
          Buffer.add_string buffer.bounded_bytes bytes;
          Ok (String.length bytes)
        end);
    flush = (fun () -> Ok ());
  }

(* Vec<u8> writer behind to_ascii_json_string. *)
let vec_writer buffer =
  {
    write =
      (fun bytes ->
        Buffer.add_string buffer bytes;
        Ok (String.length bytes));
    flush = (fun () -> Ok ());
  }

(* AsciiJsonFormatter::write_string_fragment: ASCII runs are
   written as single writes; each non-ASCII char is written
   as \uXXXX per UTF-16 code unit (lowercase hex, surrogate
   pair for astral chars).  A writer error stops the
   fragment at that write. *)
let write_ascii_string_fragment writer fragment =
  let n = String.length fragment in
  let rec go start i =
    if i >= n then
      if start < n then
        write_all writer (String.sub fragment start (n - start))
      else Ok ()
    else
      match U.utf8_decode_at fragment i with
      | Some cp, used when cp >= 0x80 -> (
          let flush_run =
            if start < i then
              write_all writer (String.sub fragment start (i - start))
            else Ok ()
          in
          match flush_run with
          | Error e -> Error e
          | Ok () ->
              let units =
                if cp < 0x10000 then [ cp ]
                else
                  let v = cp - 0x10000 in
                  [ 0xd800 lor (v lsr 10); 0xdc00 lor (v land 0x3ff) ]
              in
              let rec write_units = function
                | [] -> go (i + used) (i + used)
                | unit :: rest -> (
                    match
                      write_all writer (Printf.sprintf "\\u%04x" unit)
                    with
                    | Ok () -> write_units rest
                    | Error e -> Error e)
              in
              write_units units)
      | _, used -> go start (i + max 1 used)
  in
  go 0 0

(* ---------- serde compact serializer over a Value ---------- *)

(* A Value number is stored as i64/u64/f64: float spellings
   respell through ryu (1e2 -> 100.0, 1.50 -> 1.5) and the
   integer -0 is i64 0.  Integer spellings in u64 range pass
   through verbatim. *)
let value_number_spelling raw =
  if raw = "-0" then "0"
  else if
    String.contains raw '.' || String.contains raw 'e'
    || String.contains raw 'E'
  then
    match float_of_string_opt raw with
    | Some f when Float.is_finite f -> J.float_to_string f
    | _ -> raw
  else raw

(* String serialization piece by piece: opening quote, one
   fragment per unescaped run (through the formatter when
   ASCII), one write per escape, closing quote. *)
let serialize_string writer ~ascii text =
  let write_fragment fragment =
    if ascii then write_ascii_string_fragment writer fragment
    else write_all writer fragment
  in
  match write_all writer "\"" with
  | Error e -> Error e
  | Ok () ->
      let n = String.length text in
      let rec go start i =
        if i >= n then
          match
            if start < n then
              write_fragment (String.sub text start (n - start))
            else Ok ()
          with
          | Error e -> Error e
          | Ok () -> write_all writer "\""
        else
          let escape =
            match text.[i] with
            | '"' -> Some "\\\""
            | '\\' -> Some "\\\\"
            | '\n' -> Some "\\n"
            | '\r' -> Some "\\r"
            | '\t' -> Some "\\t"
            | '\b' -> Some "\\b"
            | '\012' -> Some "\\f"
            | c when Char.code c < 0x20 ->
                Some (Printf.sprintf "\\u%04x" (Char.code c))
            | _ -> None
          in
          match escape with
          | None -> go start (i + 1)
          | Some escape -> (
              match
                if start < i then
                  write_fragment (String.sub text start (i - start))
                else Ok ()
              with
              | Error e -> Error e
              | Ok () -> (
                  match write_all writer escape with
                  | Error e -> Error e
                  | Ok () -> go (i + 1) (i + 1)))
      in
      go 0 0

let rec serialize_value writer ~ascii = function
  | J.Null -> write_all writer "null"
  | J.Bool b -> write_all writer (if b then "true" else "false")
  | J.Num raw -> write_all writer (value_number_spelling raw)
  | J.Str text -> serialize_string writer ~ascii text
  | J.Arr items -> (
      match write_all writer "[" with
      | Error e -> Error e
      | Ok () ->
          let rec go first = function
            | [] -> write_all writer "]"
            | item :: rest -> (
                match
                  if first then Ok () else write_all writer ","
                with
                | Error e -> Error e
                | Ok () -> (
                    match serialize_value writer ~ascii item with
                    | Error e -> Error e
                    | Ok () -> go false rest))
          in
          go true items)
  | J.Obj fields -> (
      match write_all writer "{" with
      | Error e -> Error e
      | Ok () ->
          let rec go first = function
            | [] -> write_all writer "}"
            | (key, value) :: rest -> (
                match
                  if first then Ok () else write_all writer ","
                with
                | Error e -> Error e
                | Ok () -> (
                    match serialize_string writer ~ascii key with
                    | Error e -> Error e
                    | Ok () -> (
                        match write_all writer ":" with
                        | Error e -> Error e
                        | Ok () -> (
                            match serialize_value writer ~ascii value with
                            | Error e -> Error e
                            | Ok () -> go false rest))))
          in
          go true fields)

(* json.rs serialized_json_bytes: to_writer into the counter. *)
let serialized_json_bytes_exec value =
  let counter = byte_counter_new () in
  match serialize_value (byte_counter_writer counter) ~ascii:false value with
  | Ok () -> Ok counter.counter_bytes
  | Error e -> Error e

(* json.rs to_ascii_json_string: serializer with the ASCII
   formatter into a Vec, then String::from_utf8 (InvalidData
   on failure; unreachable for Value inputs). *)
let to_ascii_json_string_exec value =
  let buffer = Buffer.create 64 in
  match serialize_value (vec_writer buffer) ~ascii:true value with
  | Ok () -> Ok (Buffer.contents buffer)
  | Error e -> Error e

(* json.rs to_json_string_bounded: serializer into the
   bounded buffer; the retained prefix stays observable in
   the buffer even when serialization fails. *)
let to_json_string_bounded_exec value max_bytes =
  let buffer = bounded_buffer_new max_bytes in
  match
    serialize_value (bounded_buffer_writer buffer) ~ascii:false value
  with
  | Ok () -> Ok (bounded_buffer_contents buffer)
  | Error e -> Error e

(* ---------- truncate.rs / lib.rs execution ---------- *)

(* approx_tokens_from_byte_count over a full u64 byte count:
   saturating_add of (ratio - 1) before dividing. *)
let approx_tokens_from_byte_count_u64 bytes =
  (* (bytes saturating_add (ratio - 1)) / ratio over u64;
     ratio is 4, so the unsigned division is a logical
     shift of the saturated sum *)
  if bytes >= -3L && bytes < 0L then 4611686018427387903L
  else Int64.shift_right_logical (Int64.add bytes 3L) 2

let production_agrees () =
  registry_count = 55
  && S.take_bytes_at_char_boundary "a\xc3\xa9b" 2 = "a"
  && S.take_bytes_at_char_boundary "abc" 99 = "abc"
  && S.take_bytes_at_char_boundary "abc" 0 = ""
  && S.sanitize_metric_tag_value "a.b_c-d/e9" = "a.b_c-d/e9"
  && S.sanitize_metric_tag_value "bad value!" = "bad_value"
  && S.sanitize_metric_tag_value "__a__" = "a"
  && S.sanitize_metric_tag_value "///" = "unspecified"
  && S.sanitize_metric_tag_value "" = "unspecified"
  && S.sanitize_metric_tag_value "caf\xc3\xa9" = "caf"
  && S.sanitize_metric_tag_value (String.make 300 'a')
     = String.make 256 'a'
  && S.find_uuids
       "x 00112233-4455-6677-8899-aabbccddeeff-k y \
        12345678-90ab-cdef-0123-456789abcdef"
     = [
         "00112233-4455-6677-8899-aabbccddeeff";
         "12345678-90ab-cdef-0123-456789abcdef";
       ]
  && S.find_uuids "not-a-uuid-1234-5678-9abc-def0-123456789abc" = []
  && S.find_uuids
       "\xf0\x9f\x99\x82 55e5d6f7-8a7f-4d2a-8d88-123456789012abc"
     = [ "55e5d6f7-8a7f-4d2a-8d88-123456789012" ]
  && S.find_uuids "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE"
     = [ "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE" ]
  && S.normalize_markdown_hash_location_suffix "#L74C3" = Some ":74:3"
  && S.normalize_markdown_hash_location_suffix "#L74C3-L76C9"
     = Some ":74:3-76:9"
  && S.normalize_markdown_hash_location_suffix "L74" = None
  && S.normalize_markdown_hash_location_suffix "#74" = None
  && S.normalize_markdown_hash_location_suffix "#Labc" = Some ":abc"
  && S.normalize_markdown_hash_location_suffix "#L1-L2-L3"
     = Some ":1-2-L3"
  && S.approx_bytes_per_token = 4
  && S.approx_token_count "" = 0 && S.approx_token_count "12345" = 2
  && S.approx_bytes_for_tokens 3 = 12
  && S.approx_bytes_for_tokens max_int = max_int
  && approx_tokens_from_byte_count_u64 9L = 3L
  && approx_tokens_from_byte_count_u64 (-1L) = 4611686018427387903L
  && S.split_budget 7 = (3, 4) && S.split_budget 8 = (4, 4)
  && S.plan_token_truncation "short" 100 = None
  && (match S.plan_token_truncation "abcdef" 0 with
      | Some t ->
          t.S.removed_start = 0 && t.S.removed_end = 6
          && S.text_truncation_apply t "abcdef"
             = "\xe2\x80\xa62 tokens truncated\xe2\x80\xa6"
      | None -> false)
  && S.truncate_middle_with_token_budget
       "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80" 1
     = ("\xe2\x80\xa62 tokens truncated\xe2\x80\xa6", Some 3L)
  && S.truncate_middle_chars
       ("\xf0\x9f\x98\x80" ^ "\xf0\x9f\x98\x80" ^ "\xf0\x9f\x98\x80"
      ^ "\xf0\x9f\x98\x80" ^ "\xf0\x9f\x98\x80" ^ "\xf0\x9f\x98\x80"
      ^ "\xf0\x9f\x98\x80" ^ "\xf0\x9f\x98\x80" ^ "\xf0\x9f\x98\x80"
      ^ "\xf0\x9f\x98\x80" ^ "\nsecond line with text\n")
       20
     = "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xe2\x80\xa621 chars \
        truncated\xe2\x80\xa6with text\n"
  && S.truncate_middle_chars "abc" 3 = "abc"
  && S.truncate_middle_with_marker
       ("head" ^ String.make 100 'x' ^ "tail")
       32 "<truncated>"
     = "headxxxxxx<truncated>xxxxxxxtail"
  && S.truncate_middle_with_marker "\xf0\x9f\xa6\x80abc" 4 "marker"
     = "\xf0\x9f\xa6\x80"
  && S.truncate_middle_with_marker "short" 5 "..." = "short"
  && S.truncate_middle_with_token_budget "short output" 100
     = ("short output", None)
  && S.split_string "hello world" 5 5 = (1, "hello", "world")
  && S.split_string "abc" 0 0 = (3, "", "")
  && S.split_string "abcdef" 4 4 = (0, "abcd", "ef")
  && S.split_string
       ("\xf0\x9f\x98\x80abc" ^ "\xf0\x9f\x98\x80")
       5 5
     = (1, "\xf0\x9f\x98\x80a", "c\xf0\x9f\x98\x80")
  (* writer execution *)
  && (let counter = byte_counter_new () in
      counter.counter_bytes <- max_int - 2;
      let writer = byte_counter_writer counter in
      writer.write "abcd" = Ok 4
      && counter.counter_bytes = max_int
      && writer.flush () = Ok ())
  && serialized_json_bytes_exec (J.obj [ ("a", J.int 1) ]) = Ok 7
  && serialized_json_bytes_exec (J.Num "1e2") = Ok 5
  && serialized_json_bytes_exec (J.Num "-0") = Ok 1
  && serialized_json_bytes_exec (J.Num "18446744073709551615") = Ok 20
  && S.serialized_json_bytes (J.Num "1e2") = 5
  && S.serialized_json_bytes (J.Num "-0") = 1
  && (let writes = ref [] in
      let writer =
        {
          write =
            (fun bytes ->
              writes := bytes :: !writes;
              Ok (String.length bytes));
          flush = (fun () -> Ok ());
        }
      in
      write_ascii_string_fragment writer "ab\xe6\x9d\xb1cd" = Ok ()
      && List.rev !writes = [ "ab"; "\\u6771"; "cd" ])
  && to_ascii_json_string_exec
       (J.obj
          [
            ( "/tmp/\xe6\x9d\xb1\xe4\xba\xac",
              J.obj
                [
                  ("label", J.str "Agentlar\xc4\xb1m");
                  ("emoji", J.str "\xf0\x9f\x9a\x80");
                ] );
          ])
     = Ok
         "{\"/tmp/\\u6771\\u4eac\":{\"label\":\"Agentlar\\u0131m\",\"emoji\":\"\\ud83d\\ude80\"}}"
  && S.to_ascii_json_string (J.Num "1.50") = "1.5"
  && to_ascii_json_string_exec (J.str "a\x01b\x7fc")
     = Ok "\"a\\u0001b\x7fc\""
  && (let buffer = bounded_buffer_new 4 in
      let writer = bounded_buffer_writer buffer in
      writer.write "ab" = Ok 2
      && writer.write "cde"
         = Error
             { io_kind = "write_zero"; io_message = "JSON byte limit exceeded" }
      && bounded_buffer_contents buffer = "ab"
      && writer.write "cd" = Ok 2
      && bounded_buffer_contents buffer = "abcd")
  && to_json_string_bounded_exec (J.str "\xc3\xa9") 4
     = Ok "\"\xc3\xa9\""
  && (match to_json_string_bounded_exec (J.str "\xc3\xa9") 3 with
      | Error e ->
          e.io_kind = "write_zero"
          && e.io_message = "JSON byte limit exceeded"
      | Ok _ -> false)
  && S.to_json_string_bounded (J.Num "1e2") 5 = Ok "100.0"
  && S.to_json_string_bounded (J.Num "1e2") 4
     = Error S.json_byte_limit_error
