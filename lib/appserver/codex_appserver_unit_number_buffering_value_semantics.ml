(* Unit-test transcription round 18 (appserver line):
   JSON number + nesting value arms in request params,
   semantic 1:1 from upstream app-server-transport
   Cargo.toml (serde_json features = ["arbitrary_precision"];
   the full binary also unifies tui's preserve_order, so
   Value objects keep insertion order), transport/mod.rs
   (parse_incoming_message is serde_json::from_str into
   JSONRPCMessage: the 128 recursion limit drops deeper
   lines, params materializes as a Value), rpc.rs
   (params is Option<serde_json::Value>) and
   app-server-protocol protocol/common.rs
   (ClientRequest::try_from inserts that Value into a Map
   and from_value decodes the internally-tagged enum, so
   the whole params tree is Content-buffered before typed
   decode, the experimental gate or any side effect;
   common.rs test jsonrpc_request_conversion_preserves_
   serde_enum_decoding pins the omitted/null/empty-object
   arms this buffering sits behind).

   Buffering consequences, oracle-probed on the reference
   binary and transcribed here:
   - A container nesting deeper than 127 in the envelope
     (envelope + params + 125 nested) never reaches
     dispatch: the line is dropped, no response, no side
     effect (serde_json recursion limit).
   - An integer outside i64/u64 but inside i128/u128
     anywhere in params -- known field, unknown field,
     nested, free-form value -- fails buffering with
     "invalid type: integer `N` as u128, expected any
     value" (i128 arm likewise), in document order,
     before missing-field / invalid-type / gate errors.
     An unknown method still wins over it (the tag is
     read before the variant content is buffered).
   - A number serde_json cannot represent primitively
     (non-canonical float text such as 1e2, 1.50, 1e999,
     or an integer beyond u128 whose digits are not the
     shortest float digits) buffers as the private map
     {"$serde_json::private::Number": "<normalized>"}:
     in a typed position it is "invalid type: map,
     expected ...", as params itself it decodes as a
     struct with one unknown field (and executes), and
     in a free-form value it persists as that table
     (config/value/write leaks it into config.toml).
     The normalized text keeps the mantissa verbatim,
     lowercases the exponent marker and signs a positive
     exponent (1E2 and 1e+2 both become "1e+2", 1.50
     stays "1.50").
   - A canonical float (1.0, 0.1, 1e16, 0.000001) buffers
     as a float; its error wording is the canonical text
     with a signed positive exponent (floating point
     `1e+16`).  -0 buffers as integer 0.
   - The private map written literally on the wire is
     recognized while the Value is parsed: a sole
     "$serde_json::private::Number" key with a valid JSON
     number string is that number (limit:{"...":"5"}
     pages with limit 5, params:{"...":"5"} is invalid
     type integer `5`); an invalid number string, a
     non-string value or extra keys fail the whole
     message parse and the line is dropped.

   Lion four-class: pure semantic = the classify /
   canonicalize / buffer decisions below; mock IO =
   in-process dispatch probes in codex_selftest.ml
   (thread/list limit and unknown-field arms, params-as-
   number, config/value/write persistence, command/exec
   and fs/writeFile side effects after a rejection,
   deep-nesting drop); blocked = live backends behind
   those arms, the client-result (response_from_result)
   buffering arm and the 14 native census arms
   (13 windows / 1 macOS, cfg re-audited this round,
   none fake-converted); implementation detail =
   shortest-float digits come from a precision search
   over OCaml's %e formatting instead of ryu (ties may
   differ in the last digit), and the canonical-form
   test is the transcribed rule below, not serde_json's
   parser internals.  ococ overlap: lib/json.ml number
   text preservation is the shape reference only;
   registered, not linked. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-transport/Cargo.toml (serde_json arbitrary_precision)";
    "app-server-transport/src/transport/mod.rs";
    "app-server-protocol/src/rpc.rs";
    "app-server-protocol/src/protocol/common.rs";
  ]

let private_number_key = "$serde_json::private::Number"

(* serde_json::from_str recursion limit as observed on
   the envelope shape: 127 nested containers parse, the
   128th drops the line. *)
let max_container_depth = 127

let rec container_depth = function
  | J.Array items ->
      1 + List.fold_left (fun acc item -> max acc (container_depth item)) 0 items
  | J.Object fields ->
      1
      + List.fold_left
          (fun acc (_, value) -> max acc (container_depth value))
          0 fields
  | _ -> 0

(* ================= number classification ================= *)

type number_class =
  | Primitive_int
  | Primitive_float of string (* canonical JSON text *)
  | Private_map of string (* normalized number text *)
  | U128
  | I128

let is_integer_text text =
  not
    (String.contains text '.' || String.contains text 'e'
   || String.contains text 'E')

let split_sign text =
  if String.length text > 0 && text.[0] = '-' then
    (true, String.sub text 1 (String.length text - 1))
  else (false, text)

(* Decimal-string magnitude comparison: [digits] has no
   sign and no leading zeros (JSON grammar). *)
let magnitude_leq digits bound =
  let ld = String.length digits and lb = String.length bound in
  ld < lb || (ld = lb && digits <= bound)

let u64_max = "18446744073709551615"
let i64_min_magnitude = "9223372036854775808"
let u128_max = "340282366920938463463374607431768211455"
let i128_min_magnitude = "170141183460469231731687303715884105728"

(* Exponent normalization of the stored private text:
   mantissa verbatim, 'E' becomes 'e', a positive
   exponent gains '+', exponent digits verbatim. *)
let normalize_exponent_text text =
  let rec find i =
    if i >= String.length text then None
    else if text.[i] = 'e' || text.[i] = 'E' then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> text
  | Some i ->
      let mantissa = String.sub text 0 i in
      let exponent =
        String.sub text (i + 1) (String.length text - i - 1)
      in
      let exponent =
        if String.length exponent > 0
           && (exponent.[0] = '+' || exponent.[0] = '-')
        then exponent
        else "+" ^ exponent
      in
      mantissa ^ "e" ^ exponent

(* Shortest round-trip decimal digits of a finite nonzero
   float: (sign, digits with no trailing zero, decimal
   exponent of the first digit).  Precision search over
   %e; the first precision that round-trips wins. *)
let shortest_digits value =
  let sign = value < 0. in
  let magnitude = abs_float value in
  let rec search precision =
    if precision > 17 then None
    else
      let text = Printf.sprintf "%.*e" (precision - 1) magnitude in
      if float_of_string text = magnitude then Some text
      else search (precision + 1)
  in
  match search 1 with
  | None -> (sign, "0", 0)
  | Some text -> (
      match String.index_opt text 'e' with
      | None -> (sign, "0", 0)
      | Some epos ->
          let mantissa = String.sub text 0 epos in
          let exponent =
            int_of_string
              (String.sub text (epos + 1) (String.length text - epos - 1))
          in
          let digits =
            String.concat "" (String.split_on_char '.' mantissa)
          in
          let rec strip digits =
            let n = String.length digits in
            if n > 1 && digits.[n - 1] = '0' then
              strip (String.sub digits 0 (n - 1))
            else digits
          in
          (sign, strip digits, exponent))

let repeat char count = String.make (max 0 count) char

(* ryu pretty format as serde_json writes a finite float:
   decimal form while the first-digit exponent is in
   [-5, 15], scientific outside it; a decimal integer
   keeps its ".0". *)
let canonical_float_text value =
  if value = 0. then if Float.sign_bit value then "-0.0" else "0.0"
  else
    let sign, digits, exponent = shortest_digits value in
    let prefix = if sign then "-" else "" in
    let ndigits = String.length digits in
    if exponent >= -5 && exponent <= 15 then
      if exponent >= ndigits - 1 then
        prefix ^ digits ^ repeat '0' (exponent - ndigits + 1) ^ ".0"
      else if exponent >= 0 then
        prefix
        ^ String.sub digits 0 (exponent + 1)
        ^ "."
        ^ String.sub digits (exponent + 1) (ndigits - exponent - 1)
      else
        prefix ^ "0." ^ repeat '0' (-exponent - 1) ^ digits
    else
      let mantissa =
        if ndigits = 1 then digits
        else
          String.sub digits 0 1 ^ "." ^ String.sub digits 1 (ndigits - 1)
      in
      prefix ^ mantissa ^ "e" ^ string_of_int exponent

(* Error-wording form of a canonical float: a positive
   exponent is signed (floating point `1e+16`). *)
let wording_float_text canonical = normalize_exponent_text canonical

(* Significant digits of a decimal (non-exponent) text:
   from the first nonzero digit to the last digit,
   point removed.  Also reports the integer-part digit
   count and whether the fraction ends in zero. *)
let decimal_shape text =
  let _, unsigned = split_sign text in
  let int_part, frac_part =
    match String.index_opt unsigned '.' with
    | None -> (unsigned, "")
    | Some dot ->
        ( String.sub unsigned 0 dot,
          String.sub unsigned (dot + 1) (String.length unsigned - dot - 1) )
  in
  let all = int_part ^ frac_part in
  let rec first_nonzero i =
    if i < String.length all && all.[i] = '0' then first_nonzero (i + 1)
    else i
  in
  let start = first_nonzero 0 in
  let significant =
    if start >= String.length all then "0"
    else String.sub all start (String.length all - start)
  in
  let frac_trailing_zero =
    String.length frac_part > 0
    && frac_part.[String.length frac_part - 1] = '0'
    && significant <> "0"
    (* a lone ".0" on an integer-valued float is the
       canonical form, not a trailing-zero arm *)
    && not (frac_part = "0")
  in
  (significant, String.length int_part, frac_trailing_zero)

let classify_float_text text value =
  if not (Float.is_finite value) then
    Private_map (normalize_exponent_text text)
  else if value = 0. then
    let canonical = canonical_float_text value in
    if text = canonical then Primitive_float canonical
    else Private_map (normalize_exponent_text text)
  else
    let canonical = canonical_float_text value in
    let normalized = normalize_exponent_text text in
    if normalized = wording_float_text canonical || text = canonical then
      Primitive_float canonical
    else if is_integer_text text then
      (* integer beyond u128: primitive only when its
         digits are the shortest float digits followed by
         zeros (10^40 yes, 2^128 no) *)
      let _, digits, exponent = shortest_digits value in
      let _, unsigned = split_sign text in
      let reconstructed =
        digits ^ repeat '0' (exponent + 1 - String.length digits)
      in
      if unsigned = reconstructed then Primitive_float canonical
      else Private_map text
    else if String.contains text 'e' || String.contains text 'E' then
      Private_map normalized
    else
      (* decimal form: primitive when the significant
         digits are exactly the shortest digits, the
         fraction carries no trailing zero and the
         integer part fits the decimal-format range
         (0.0000001 and 1000000000000000.0 yes, 1.50 and
         10000000000000000.0 no) *)
      let significant, int_digits, frac_trailing_zero =
        decimal_shape text
      in
      let _, digits, _ = shortest_digits value in
      let rec strip_trailing_zeros s =
        let n = String.length s in
        if n > 1 && s.[n - 1] = '0' then
          strip_trailing_zeros (String.sub s 0 (n - 1))
        else s
      in
      if
        (not frac_trailing_zero) && int_digits <= 16
        && strip_trailing_zeros significant = digits
        && String.length significant <= 17
      then Primitive_float canonical
      else Private_map normalized

let classify_number text =
  if is_integer_text text then
    let negative, digits = split_sign text in
    if negative then
      if magnitude_leq digits i64_min_magnitude then Primitive_int
      else if magnitude_leq digits i128_min_magnitude then I128
      else classify_float_text text (float_of_string text)
    else if magnitude_leq digits u64_max then Primitive_int
    else if magnitude_leq digits u128_max then U128
    else classify_float_text text (float_of_string text)
  else classify_float_text text (float_of_string text)

(* serde Unexpected wording for a buffered number in a
   typed position.  The u128/i128 arms never reach a
   typed position: buffering itself fails (below). *)
let unexpected_number text =
  match classify_number text with
  | Primitive_int ->
      let normalized = if text = "-0" then "0" else text in
      Printf.sprintf "integer `%s`" normalized
  | Primitive_float canonical ->
      Printf.sprintf "floating point `%s`" (wording_float_text canonical)
  | Private_map _ -> "map"
  | U128 -> Printf.sprintf "integer `%s` as u128" text
  | I128 -> Printf.sprintf "integer `%s` as i128" text

(* The buffering failure: the first i128/u128-range
   integer in document order anywhere in the tree. *)
let rec buffering_error = function
  | J.Number text -> (
      match classify_number text with
      | U128 ->
          Some
            (Printf.sprintf
               "invalid type: integer `%s` as u128, expected any value"
               text)
      | I128 ->
          Some
            (Printf.sprintf
               "invalid type: integer `%s` as i128, expected any value"
               text)
      | _ -> None)
  | J.Array items ->
      List.find_map buffering_error items
  | J.Object fields ->
      List.find_map (fun (_, value) -> buffering_error value) fields
  | _ -> None

(* Materialize the buffered params value the handler
   sees: private-map numbers become the private object,
   canonical floats and -0 take their canonical text,
   everything else is structurally identical.  Callers
   check [buffering_error] first; a u128/i128 arm here
   is left untouched. *)
let rec buffer_value = function
  | J.Number text -> (
      match classify_number text with
      | Primitive_int -> J.Number (if text = "-0" then "0" else text)
      | Primitive_float canonical -> J.Number canonical
      | Private_map normalized ->
          J.Object [ (private_number_key, J.String normalized) ]
      | U128 | I128 -> J.Number text)
  | J.Array items -> J.Array (List.map buffer_value items)
  | J.Object fields ->
      J.Object (List.map (fun (key, value) -> (key, buffer_value value)) fields)
  | scalar -> scalar
