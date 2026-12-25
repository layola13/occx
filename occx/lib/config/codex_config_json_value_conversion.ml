(* JSON value conversion / equality / string-wrapper bodies,
   config-adjacent utility crates earlier rounds only met
   through serde shapes in schema generation.

   Upstream correspondence (baseline 52baeae):
   - utils/json-to-toml/src/lib.rs (83 lines): json_to_toml --
     Null becomes the empty string, numbers prefer i64 then
     f64 then their Display string, arrays/objects recurse in
     wire order.
   - utils/json-equality/src/lib.rs (248 lines): equivalent()
     over validated RawValue text -- formatting and object key
     order are ignored, number comparison is exact decimal
     (sign of zero kept, no rounding, huge exponents decline),
     repeated keys are ambiguous and decline unless the common
     in-order prefix consumes them, depth is capped at 64 and
     beyond it only byte-identical text compares equal.
   - utils/redacted-string/src/lib.rs (71 lines):
     RedactedString (transparent serde, Debug "<redacted>") and
     SerdeRedactedString (serialize always "[redacted]").
   - utils/cached-str/src/lib.rs (116 lines): CodexCachedStr,
     transparent serde over string_cache::DefaultAtom -- short
     strings inline, longer strings share interned storage so
     independently decoded copies are pointer-equal; Debug and
     Display are the plain string, TS name/inline are String's.

   Hard instruction to 2026-12-24 07:36 CST: transcription
   only, minimal build sanity, no network/login/dialogue
   testing.  Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): the TOML value model
   is Codex_toml.value; JSON string unescaping follows the
   scanner shapes in Codex_config_http_transport_decisions /
   Codex_config_diagnostics_gauges.  ococ has no json-to-toml
   conversion, exact-decimal JSON equality, redacted-string
   or interned-string body; those are new, transcribed from
   upstream.  照抄登记: placeholder/debug spellings, depth
   cap and conversion arms live in code only. *)

module Toml = Codex_toml

let json_value_conversion_coverage =
  [ ("json_to_toml", "null/bool/number/string/array/object arms");
    ("json equality equivalent",
     "key order, exact decimal, repeated keys, depth cap");
    ("redacted string", "transparent serde, redacted Debug");
    ("serde redacted string", "serialize always placeholder");
    ("cached string", "interning, inline short strings, wire") ]

(* ---------- serde_json::Value model ---------- *)

(* Number keeps its wire spelling: as_i64 / as_f64 / Display
   all derive from it exactly as serde_json::Number does. *)
type json_value =
  | Json_null
  | Json_bool of bool
  | Json_number of string
  | Json_string of string
  | Json_array of json_value list
  | Json_object of (string * json_value) list

let json_number_as_i64 spelling =
  (* serde_json as_i64: only integer spellings in i64 range;
     a fraction/exponent spelling is stored as f64 upstream
     and reads back as None here. *)
  let n = String.length spelling in
  let start = if n > 0 && spelling.[0] = '-' then 1 else 0 in
  let rec digits i =
    i >= n || (spelling.[i] >= '0' && spelling.[i] <= '9' && digits (i + 1))
  in
  if start < n && digits start then Int64.of_string_opt spelling
  else None

let json_number_as_f64 spelling =
  (* arbitrary_precision off: every JSON number is f64-backed
     or i64/u64-backed, and as_f64 always succeeds on a valid
     spelling.  u64-only magnitudes above i64::MAX land here. *)
  float_of_string_opt spelling

(* ---------- json_to_toml (utils/json-to-toml) ---------- *)

let rec json_to_toml = function
  | Json_null -> Toml.String ""
  | Json_bool b -> Toml.Boolean b
  | Json_number spelling -> (
      match json_number_as_i64 spelling with
      | Some i -> Toml.Integer i
      | None -> (
          match json_number_as_f64 spelling with
          | Some f -> Toml.Float f
          | None -> Toml.String spelling))
  | Json_string s -> Toml.String s
  | Json_array items -> Toml.Array (List.map json_to_toml items)
  | Json_object entries ->
      Toml.Table
        (List.map (fun (k, v) -> (k, json_to_toml v)) entries)

(* ---------- exact decimal parts (json-equality) ---------- *)

let trim_end_zeros s =
  let rec go i =
    if i > 0 && s.[i - 1] = '0' then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

let trim_start_zeros s =
  let n = String.length s in
  let rec go i = if i < n && s.[i] = '0' then go (i + 1) else i in
  let i = go 0 in
  String.sub s i (n - i)

(* Sign, significant digits, power of ten; None when the
   exponent overflows i64 (comparison declines, never rounds).
   Zero keeps its sign: -0 and 0 are not equivalent. *)
let decimal_parts number =
  let negative =
    String.length number > 0 && number.[0] = '-'
  in
  let unsigned =
    if negative then
      String.sub number 1 (String.length number - 1)
    else number
  in
  let mantissa, exponent_spelling =
    match String.index_opt unsigned 'e' with
    | Some i ->
        ( String.sub unsigned 0 i,
          String.sub unsigned (i + 1)
            (String.length unsigned - i - 1) )
    | None -> (
        match String.index_opt unsigned 'E' with
        | Some i ->
            ( String.sub unsigned 0 i,
              String.sub unsigned (i + 1)
                (String.length unsigned - i - 1) )
        | None -> (unsigned, "0"))
  in
  let integer, fraction =
    match String.index_opt mantissa '.' with
    | Some i ->
        ( String.sub mantissa 0 i,
          String.sub mantissa (i + 1)
            (String.length mantissa - i - 1) )
    | None -> (mantissa, "")
  in
  let fraction = trim_end_zeros fraction in
  if integer = "0" && fraction = "" then
    Some (negative, "0", 0L)
  else
    match Int64.of_string_opt exponent_spelling with
    | None -> None
    | Some exponent ->
        if fraction = "" then
          let digits = trim_end_zeros integer in
          let trailing =
            Int64.of_int
              (String.length integer - String.length digits)
          in
          let sum = Int64.add exponent trailing in
          (* checked_add: overflow declines *)
          if
            (trailing > 0L && sum < exponent)
            || (trailing < 0L && sum > exponent)
          then None
          else Some (negative, digits, sum)
        else
          let adjusted =
            Int64.sub exponent
              (Int64.of_int (String.length fraction))
          in
          if adjusted > exponent then None
          else
            let digits =
              if integer = "0" then trim_start_zeros fraction
              else integer ^ fraction
            in
            Some (negative, digits, adjusted)

(* ---------- equivalent() over validated JSON text ---------- *)

let json_equality_max_depth = 64

(* Minimal recursive-descent reader over text serde has
   already validated upstream; here invalid text simply
   declines (None), which equivalent() reads as not-equal
   unless the two texts are byte-identical. *)
type json_node =
  | Node_null
  | Node_bool of bool
  | Node_number of string
  | Node_string of string
  | Node_array of json_node list
  | Node_object of (string * json_node) list

let parse_json_node text =
  let n = String.length text in
  let pos = ref 0 in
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
  let expect literal =
    let m = String.length literal in
    if !pos + m <= n && String.sub text !pos m = literal then (
      pos := !pos + m;
      true)
    else false
  in
  let parse_string () =
    (* at opening quote; returns decoded string *)
    incr pos;
    let buf = Buffer.create 16 in
    let rec go () =
      if !pos >= n then None
      else
        match text.[!pos] with
        | '"' ->
            incr pos;
            Some (Buffer.contents buf)
        | '\\' ->
            if !pos + 1 >= n then None
            else (
              (match text.[!pos + 1] with
               | '"' -> Buffer.add_char buf '"'
               | '\\' -> Buffer.add_char buf '\\'
               | '/' -> Buffer.add_char buf '/'
               | 'b' -> Buffer.add_char buf '\b'
               | 'f' -> Buffer.add_char buf '\012'
               | 'n' -> Buffer.add_char buf '\n'
               | 'r' -> Buffer.add_char buf '\r'
               | 't' -> Buffer.add_char buf '\t'
               | 'u' ->
                   (* \uXXXX with surrogate pairing; lone
                      surrogates decline, as serde_json does *)
                   let hex_at i =
                     if i + 4 > n then None
                     else
                       int_of_string_opt
                         ("0x" ^ String.sub text i 4)
                   in
                   (match hex_at (!pos + 2) with
                    | None -> raise Exit
                    | Some cp ->
                        if cp >= 0xD800 && cp <= 0xDBFF then (
                          if
                            !pos + 12 <= n
                            && text.[!pos + 6] = '\\'
                            && text.[!pos + 7] = 'u'
                          then
                            match hex_at (!pos + 8) with
                            | Some lo
                              when lo >= 0xDC00 && lo <= 0xDFFF ->
                                let scalar =
                                  0x10000
                                  + ((cp - 0xD800) lsl 10)
                                  + (lo - 0xDC00)
                                in
                                Buffer.add_utf_8_uchar buf
                                  (Uchar.of_int scalar);
                                pos := !pos + 6
                            | _ -> raise Exit
                          else raise Exit)
                        else if cp >= 0xDC00 && cp <= 0xDFFF then
                          raise Exit
                        else
                          Buffer.add_utf_8_uchar buf
                            (Uchar.of_int cp);
                        pos := !pos + 4)
               | _ -> raise Exit);
              pos := !pos + 2;
              go ())
        | c ->
            Buffer.add_char buf c;
            incr pos;
            go ()
    in
    try go () with Exit -> None
  in
  let rec parse_value () =
    skip_ws ();
    match peek () with
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then (
          incr pos;
          Some (Node_object []))
        else
          let rec members acc =
            skip_ws ();
            match peek () with
            | Some '"' -> (
                match parse_string () with
                | None -> None
                | Some key ->
                    skip_ws ();
                    if peek () <> Some ':' then None
                    else (
                      incr pos;
                      match parse_value () with
                      | None -> None
                      | Some value ->
                          skip_ws ();
                          (match peek () with
                           | Some ',' ->
                               incr pos;
                               members ((key, value) :: acc)
                           | Some '}' ->
                               incr pos;
                               Some
                                 (Node_object
                                    (List.rev
                                       ((key, value) :: acc)))
                           | _ -> None)))
            | _ -> None
          in
          members []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then (
          incr pos;
          Some (Node_array []))
        else
          let rec items acc =
            match parse_value () with
            | None -> None
            | Some value ->
                skip_ws ();
                (match peek () with
                 | Some ',' ->
                     incr pos;
                     items (value :: acc)
                 | Some ']' ->
                     incr pos;
                     Some (Node_array (List.rev (value :: acc)))
                 | _ -> None)
          in
          items []
    | Some '"' -> (
        match parse_string () with
        | Some s -> Some (Node_string s)
        | None -> None)
    | Some 't' ->
        if expect "true" then Some (Node_bool true) else None
    | Some 'f' ->
        if expect "false" then Some (Node_bool false) else None
    | Some 'n' -> if expect "null" then Some Node_null else None
    | Some (('-' | '0' .. '9')) ->
        let start = !pos in
        while
          !pos < n
          &&
          (let c = text.[!pos] in
           (c >= '0' && c <= '9')
           || c = '-' || c = '+' || c = '.' || c = 'e' || c = 'E')
        do
          incr pos
        done;
        Some (Node_number (String.sub text start (!pos - start)))
    | _ -> None
  in
  match parse_value () with
  | Some node ->
      skip_ws ();
      if !pos = n then Some node else None
  | None -> None

(* compare_fields semantics: common in-order prefix compares
   pairwise (repeated keys there are fine); once keys diverge
   the remaining right fields are indexed by name and a
   repeated remaining key, a missing key, or leftovers decline. *)
let rec json_nodes_equivalent depth left right =
  if depth < 0 then false
  else
    match (left, right) with
    | Node_null, Node_null -> true
    | Node_bool a, Node_bool b -> a = b
    | Node_string a, Node_string b -> a = b
    | Node_number a, Node_number b -> (
        match (decimal_parts a, decimal_parts b) with
        | Some x, Some y -> x = y
        | _ -> false)
    | Node_array xs, Node_array ys ->
        List.length xs = List.length ys
        && List.for_all2
             (json_nodes_equivalent (depth - 1))
             xs ys
    | Node_object xs, Node_object ys ->
        json_fields_equivalent depth xs ys
    | _ -> false

and json_fields_equivalent depth left right =
  match (left, right) with
  | [], [] -> true
  | (key, value) :: left_rest, (name, other) :: right_rest
    when key = name ->
      json_nodes_equivalent (depth - 1) value other
      && json_fields_equivalent depth left_rest right_rest
  | _ :: _, _ :: _ ->
      (* keys diverged: index all remaining right fields *)
      let rec index acc = function
        | [] -> Some acc
        | (k, v) :: rest ->
            if List.mem_assoc k acc then None
            else index ((k, v) :: acc) rest
      in
      (match index [] right with
       | None -> false
       | Some fields ->
           let rec consume fields = function
             | [] -> fields = []
             | (k, v) :: rest -> (
                 match List.assoc_opt k fields with
                 | None -> false
                 | Some other ->
                     json_nodes_equivalent (depth - 1) v other
                     && consume
                          (List.remove_assoc k fields)
                          rest)
           in
           consume fields left)
  | _ -> false

let json_equivalent left_text right_text =
  if left_text = right_text then true
  else
    match (parse_json_node left_text, parse_json_node right_text) with
    | Some left, Some right ->
        json_nodes_equivalent json_equality_max_depth left right
    | _ -> false

(* ---------- redacted strings (utils/redacted-string) ---------- *)

type redacted_string = Redacted of string

let redacted_of_string s = Redacted s
let redacted_into_inner (Redacted s) = s
let redacted_as_str (Redacted s) = s
let redacted_debug _ = "<redacted>"
let redacted_serialize (Redacted s) = s
let redacted_deserialize s = Redacted s
let redacted_equal a b = redacted_into_inner a = redacted_into_inner b

type serde_redacted_string = Serde_redacted of redacted_string

let serde_redacted_placeholder = "[redacted]"
let serde_redacted_of_redacted r = Serde_redacted r
let serde_redacted_serialize _ = serde_redacted_placeholder
let serde_redacted_deserialize s =
  Serde_redacted (Redacted s)
let serde_redacted_debug (Serde_redacted r) =
  (* derived Debug over the inner RedactedString *)
  "SerdeRedactedString(" ^ redacted_debug r ^ ")"

(* ---------- cached strings (utils/cached-str) ---------- *)

(* string_cache DefaultAtom: inline storage for short strings,
   shared interned storage beyond it.  The exact inline byte
   capacity is a crate golden; the sharing semantics (equal
   long strings are the same storage) are modelled with an
   intern table so physical equality holds as upstream. *)
let cached_str_inline_capacity = 7

let cached_str_intern_table : (string, string) Hashtbl.t =
  Hashtbl.create 64

type cached_str = Cached of string

let cached_str_of_string s =
  if String.length s <= cached_str_inline_capacity then
    Cached s
  else
    match Hashtbl.find_opt cached_str_intern_table s with
    | Some shared -> Cached shared
    | None ->
        Hashtbl.replace cached_str_intern_table s s;
        Cached s

let cached_str_as_str (Cached s) = s
let cached_str_is_inline (Cached s) =
  String.length s <= cached_str_inline_capacity
let cached_str_equal a b =
  cached_str_as_str a = cached_str_as_str b
let cached_str_compare a b =
  String.compare (cached_str_as_str a) (cached_str_as_str b)
let cached_str_debug (Cached s) = Codex_toml.rust_debug_string s
let cached_str_display (Cached s) = s
let cached_str_serialize (Cached s) = s
let cached_str_deserialize s = cached_str_of_string s
let cached_str_ts_name = "string"
let cached_str_ts_inline = "string"

let json_value_conversion_remaining_long_tail =
  [ "string_cache DefaultAtom exact inline capacity and \
     static-atom set are crate goldens";
    "serde_json Number u64 Display / f64 rendering at the \
     json_to_toml fallback arm is a crate golden";
    "json-equality span-index performance shape is not \
     observable; depth-64 boundary byte behaviour is a \
     crate golden" ]
