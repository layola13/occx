(* Ryu / serde_json float precision body, round 16
   (tools side): the shortest-float reimplementation
   registered after round 15 ("classification
   transcribed; reimplement if verify shows drift").
   This module makes the rendering executable now:
   shortest round-trip decimal digits for f64 and f32
   (the value ryu computes), ryu Buffer formatting,
   serde_json number rendering, Rust Display/Debug
   float rendering, arbitrary-precision number
   preservation (tools crate enables serde_json
   arbitrary_precision + raw_value), and the float/int
   conversion edges tool outputs cross. No golden is
   run here (hard rule to 2026-12-24 07:36 CST).

   Upstream: ryu 1.x via serde_json 1.0.157 (workspace
   pin), tools/Cargo.toml arbitrary_precision/raw_value
   features, std f64 Display/Debug. ococ reuse
   (copy-style): Codex_insta_goldens_settings_body float
   classification, Codex_json value model, reused
   unchanged; Codex_json's own float rendering is the
   opencode-shaped %.15g path and is superseded for
   codex surfaces by the renderers here. *)

module Goldens_precision = Codex_insta_goldens_settings_body
module Json = Codex_json

(* ============================================================ *)
(* 1. Shortest round-trip digits                                *)
(* ============================================================ *)

(* A finite nonzero float decomposes into sign, digit
   string (no leading/trailing zeros), and decimal
   exponent such that value = 0.digits * 10^exp10,
   equivalently digits[0].digits[1..] * 10^(exp10-1).
   Ryu computes the shortest such digit string that
   round-trips, choosing the closest value and breaking
   ties to even. Searching increasing precision with
   correctly-rounded formatting and exact reparse yields
   the same digits: the first precision that round-trips
   is minimal, and correct rounding picks the closest
   candidate at that precision. *)
type decimal_digits = {
  negative : bool;
  digits : string;
  exp10 : int; (* value = 0.digits * 10^exp10 *)
}

let strip_trailing_zeros digits =
  let rec go n =
    if n > 1 && digits.[n - 1] = '0' then go (n - 1) else n
  in
  String.sub digits 0 (go (String.length digits))

(* Parse "%.*e" output "d.ddddde±XX" into digits/exp10. *)
let digits_of_scientific text =
  match String.index_opt text 'e' with
  | None -> None
  | Some epos ->
      let mantissa = String.sub text 0 epos in
      let exponent =
        int_of_string
          (String.sub text (epos + 1)
             (String.length text - epos - 1))
      in
      let negative = String.starts_with ~prefix:"-" mantissa in
      let mantissa =
        if negative then
          String.sub mantissa 1 (String.length mantissa - 1)
        else mantissa
      in
      let digits =
        String.concat "" (String.split_on_char '.' mantissa)
        |> strip_trailing_zeros
      in
      Some { negative; digits; exp10 = exponent + 1 }

let shortest_digits_f64 value =
  if value = 0.0 then
    Some
      { negative = Float.sign_bit value; digits = "0"; exp10 = 0 }
  else if Float.is_nan value || Float.is_infinite value then None
  else
    let rec search precision =
      if precision > 17 then
        digits_of_scientific (Printf.sprintf "%.16e" value)
      else
        let text =
          Printf.sprintf "%.*e" (precision - 1) value
        in
        if float_of_string text = value then
          digits_of_scientific text
        else search (precision + 1)
    in
    search 1

(* f32: value arrives already rounded to f32 precision
   (callers pass the f64 widening); search to 9 digits,
   reparse must round back to the same f32. *)
let float32_of_float64 value =
  Int32.float_of_bits (Int32.bits_of_float value)

let shortest_digits_f32 value =
  let widened = float32_of_float64 value in
  if widened = 0.0 then
    Some
      { negative = Float.sign_bit widened; digits = "0"; exp10 = 0 }
  else if Float.is_nan widened || Float.is_infinite widened then None
  else
    let rec search precision =
      if precision > 9 then
        digits_of_scientific (Printf.sprintf "%.8e" widened)
      else
        let text =
          Printf.sprintf "%.*e" (precision - 1) widened
        in
        if float32_of_float64 (float_of_string text) = widened then
          digits_of_scientific text
        else search (precision + 1)
    in
    search 1

(* ============================================================ *)
(* 2. Ryu Buffer formatting                                     *)
(* ============================================================ *)

(* ryu pretty format: decimal notation when the decimal
   exponent is in [-4, 16), scientific otherwise;
   integral decimal values keep ".0"; scientific
   mantissa drops a bare ".0" and the exponent carries
   no '+' and no leading zeros. *)
let format_decimal_digits d =
  let sign = if d.negative then "-" else "" in
  let ndigits = String.length d.digits in
  if d.digits = "0" then sign ^ "0.0"
  else if d.exp10 < -3 || d.exp10 > 16 then
    (* scientific: d.dddde<exp10-1> *)
    let mantissa =
      if ndigits = 1 then d.digits
      else
        String.sub d.digits 0 1
        ^ "."
        ^ String.sub d.digits 1 (ndigits - 1)
    in
    Printf.sprintf "%s%se%d" sign mantissa (d.exp10 - 1)
  else if d.exp10 <= 0 then
    sign ^ "0." ^ String.make (-d.exp10) '0' ^ d.digits
  else if d.exp10 >= ndigits then
    sign ^ d.digits ^ String.make (d.exp10 - ndigits) '0' ^ ".0"
  else
    sign
    ^ String.sub d.digits 0 d.exp10
    ^ "."
    ^ String.sub d.digits d.exp10 (ndigits - d.exp10)

let ryu_format_f64 value =
  match shortest_digits_f64 value with
  | Some digits -> format_decimal_digits digits
  | None ->
      if Float.is_nan value then "NaN"
      else if value > 0.0 then "inf"
      else "-inf"

let ryu_format_f32 value =
  match shortest_digits_f32 value with
  | Some digits -> format_decimal_digits digits
  | None ->
      if Float.is_nan value then "NaN"
      else if value > 0.0 then "inf"
      else "-inf"

(* ============================================================ *)
(* 3. serde_json number rendering                               *)
(* ============================================================ *)

(* serde_json writes finite f64 through ryu, and
   non-finite values as null. Integers keep their exact
   decimal form; u64/i64 extremes are exact. *)
let serde_json_f64 value =
  if Float.is_nan value || Float.is_infinite value then "null"
  else ryu_format_f64 value

let serde_json_f32 value =
  if Float.is_nan value || Float.is_infinite value then "null"
  else ryu_format_f32 value

(* Number classification on parse (arbitrary_precision
   off): integers that fit i64/u64 stay integers, other
   numeric literals become f64; a literal that overflows
   f64 is an error ("number out of range"). *)
type json_number =
  | Json_i64 of int64
  | Json_u64 of string (* decimal, may exceed int64 *)
  | Json_f64 of float

let json_number_out_of_range = "number out of range"

let classify_json_number text =
  let is_integer_literal =
    let body =
      if String.starts_with ~prefix:"-" text then
        String.sub text 1 (String.length text - 1)
      else text
    in
    body <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') body
  in
  if is_integer_literal then
    match Int64.of_string_opt text with
    | Some value -> Ok (Json_i64 value)
    | None ->
        if String.starts_with ~prefix:"-" text then
          (* Below i64 min: serde_json falls back to f64. *)
          Ok (Json_f64 (float_of_string text))
        else if
          String.length text < 20
          || (String.length text = 20
             && text <= "18446744073709551615")
        then Ok (Json_u64 text)
        else Ok (Json_f64 (float_of_string text))
  else
    let value = float_of_string text in
    if Float.is_infinite value then Error json_number_out_of_range
    else Ok (Json_f64 value)

let render_json_number = function
  | Json_i64 value -> Int64.to_string value
  | Json_u64 text -> text
  | Json_f64 value -> serde_json_f64 value

(* arbitrary_precision (tools crate): the literal is
   preserved verbatim through parse/render, including
   exponent spelling and trailing zeros; as_f64/as_i64/
   as_u64 conversions parse on demand and fail when out
   of range. raw_value preserves the whole JSON slice. *)
type arbitrary_number = { literal : string }

let arbitrary_render number = number.literal

let arbitrary_as_f64 number =
  let value = float_of_string number.literal in
  if Float.is_infinite value then None else Some value

let arbitrary_as_i64 number = Int64.of_string_opt number.literal

let arbitrary_as_u64 number =
  match classify_json_number number.literal with
  | Ok (Json_u64 text) -> Some text
  | Ok (Json_i64 value) when value >= 0L ->
      Some (Int64.to_string value)
  | _ -> None

let arbitrary_is_i64 number = arbitrary_as_i64 number <> None
let arbitrary_is_u64 number = arbitrary_as_u64 number <> None

let arbitrary_is_f64 number =
  String.exists
    (fun c -> c = '.' || c = 'e' || c = 'E')
    number.literal

(* ============================================================ *)
(* 4. Rust Display / Debug for floats                           *)
(* ============================================================ *)

(* Display never uses exponent notation and drops the
   fractional part of integral values ("1", not "1.0");
   Debug matches Display except integral values keep
   ".0" and large/small magnitudes switch to exponent
   form at the ryu thresholds. Both spell NaN/inf/-inf
   the same, and negative zero keeps its sign. *)
let rust_display_f64 value =
  if Float.is_nan value then "NaN"
  else if Float.is_infinite value then
    if value > 0.0 then "inf" else "-inf"
  else
    match shortest_digits_f64 value with
    | None -> "NaN"
    | Some d ->
        let sign = if d.negative then "-" else "" in
        let ndigits = String.length d.digits in
        if d.digits = "0" then sign ^ "0"
        else if d.exp10 <= 0 then
          sign ^ "0." ^ String.make (-d.exp10) '0' ^ d.digits
        else if d.exp10 >= ndigits then
          sign ^ d.digits ^ String.make (d.exp10 - ndigits) '0'
        else
          sign
          ^ String.sub d.digits 0 d.exp10
          ^ "."
          ^ String.sub d.digits d.exp10 (ndigits - d.exp10)

let rust_debug_f64 value =
  if Float.is_nan value || Float.is_infinite value then
    rust_display_f64 value
  else ryu_format_f64 value

let rust_display_f32 value =
  if Float.is_nan value then "NaN"
  else if Float.is_infinite value then
    if value > 0.0 then "inf" else "-inf"
  else
    match shortest_digits_f32 value with
    | None -> "NaN"
    | Some d ->
        let sign = if d.negative then "-" else "" in
        let ndigits = String.length d.digits in
        if d.digits = "0" then sign ^ "0"
        else if d.exp10 <= 0 then
          sign ^ "0." ^ String.make (-d.exp10) '0' ^ d.digits
        else if d.exp10 >= ndigits then
          sign ^ d.digits ^ String.make (d.exp10 - ndigits) '0'
        else
          sign
          ^ String.sub d.digits 0 d.exp10
          ^ "."
          ^ String.sub d.digits d.exp10 (ndigits - d.exp10)

(* ============================================================ *)
(* 5. Conversion edges (Rust `as` casts + serde)                *)
(* ============================================================ *)

(* f64 as i64/u64/usize saturates at the bounds, NaN
   becomes 0, fractional parts truncate toward zero. *)
let f64_as_i64 value =
  if Float.is_nan value then 0L
  else if value >= 9223372036854775808.0 then Int64.max_int
  else if value <= -9223372036854775809.0 then Int64.min_int
  else Int64.of_float value

let f64_as_u64_saturating value =
  if Float.is_nan value || value <= 0.0 then "0"
  else if value >= 18446744073709551616.0 then
    "18446744073709551615"
  else
    (* Exact decimal of the truncated integer value. *)
    let truncated = Float.trunc value in
    match shortest_digits_f64 truncated with
    | Some d when d.exp10 >= String.length d.digits ->
        d.digits
        ^ String.make (d.exp10 - String.length d.digits) '0'
    | _ -> Printf.sprintf "%.0f" truncated

let f64_as_usize value =
  if Float.is_nan value || value <= 0.0 then 0
  else if value >= float_of_int max_int then max_int
  else int_of_float value

(* i64/u64 as f64 rounds to nearest, ties to even;
   values beyond 2^53 lose integer precision. *)
let i64_as_f64 value = Int64.to_float value

let u64_text_as_f64 text = float_of_string text

let f64_exact_integer_limit = 9007199254740992.0 (* 2^53 *)

let integer_exact_in_f64 value =
  abs_float value <= f64_exact_integer_limit

(* f32 widening is exact; f64 narrowing to f32 rounds
   to nearest even and can overflow to infinity. *)
let f32_widen value = float32_of_float64 value
let f64_narrow_f32 value = float32_of_float64 value

let f32_max = 3.4028234663852886e38
let f32_min_positive_subnormal = 1.401298464324817e-45

(* Percentage / ratio rendering in tool outputs goes
   through f64 division then ryu; division by zero
   yields inf/NaN which serde_json renders null. *)
let ratio_json numerator denominator =
  serde_json_f64 (numerator /. denominator)

(* Duration/byte precision reused from round 15. *)
let duration_debug = Goldens_precision.duration_debug
let clamp_percent = Goldens_precision.clamp_percent

(* Classification agreement check for the verify pass:
   round-15 class vs this module's rendering shape. *)
let render_shape_agrees value =
  let rendered = serde_json_f64 value in
  match Goldens_precision.float_render_class value with
  | Goldens_precision.Float_non_finite -> rendered = "null"
  | Goldens_precision.Float_exponent ->
      String.contains rendered 'e'
  | Goldens_precision.Float_integral ->
      String.ends_with ~suffix:".0" rendered
      || String.contains rendered 'e'
  | Goldens_precision.Float_decimal ->
      String.contains rendered '.'
      && not (String.contains rendered 'e')

let _ = Json.to_string
