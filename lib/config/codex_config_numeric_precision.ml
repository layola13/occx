(* Round 17 T1 config: precision corners below the
   round-16 registrations (pending goldens: ryu/zmij
   digit choice, regex_lite error spans, ICU Unicode
   version).  Transcribed here as exact arithmetic the
   differential pass can check byte-for-byte later:
   IEEE-754 binary64 decomposition, exact decimal
   expansion, correctly-rounded decimal formatting at a
   fixed scale (half-even over the exact value, the
   Rust format!("{:.N}") semantics), ulp/nextafter,
   TOML/JSON number grammar classification, regex_lite
   error rendering v3 (multi-line patterns, tab-aware
   caret column), and ICU probe generation from the
   transcribed Unicode 15.1 Cn ranges.  Nothing here
   claims crate byte-identity; the pending goldens in
   codex_config_differential_scan register what only the real
   crates can settle.  No network, no debugging (hard
   instruction to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): Unicode tables
   from Codex_config_unicode (ococ lib/unicode_norm.ml
   table style), shortest-digit search shape from
   Codex_config_ecma_regexp_json_rendering (ococ lib/json.ml js_number_text
   lineage).  ococ has no exact decimal expansion,
   half-even fixed formatting, regex_lite renderer, or
   ICU probe generator; those bodies are new. *)

module Unicode = Codex_config_unicode
module Effects = Codex_config_ecma_regexp_json_rendering

let precision17_coverage =
  [ ("binary64 decomposition",
     "sign/exponent/mantissa classes incl. subnormal");
    ("exact decimal expansion",
     "full terminating expansion of any finite f64");
    ("fixed-scale formatting",
     "half-even over exact value, Rust {:.N} shape");
    ("ulp / nextafter",
     "spacing and neighbour steps at every magnitude");
    ("number grammar",
     "TOML float/int + JSON number classification");
    ("regex_lite render v3",
     "multi-line caret, tab columns, span clamping");
    ("ICU probe generation",
     "Cn-boundary probes from Unicode 15.1 tables") ]

(* ---------- binary64 decomposition ---------- *)

type float_class =
  | Float_zero | Float_subnormal | Float_normal
  | Float_infinite | Float_nan

type float_parts = {
  fp_sign : int;        (* +1 / -1 *)
  fp_class : float_class;
  fp_exponent_bits : int;
  fp_fraction_bits : int64;
  (* value = fp_sign * fp_mantissa * 2^fp_binary_exponent
     for finite nonzero values; mantissa is the integer
     significand (hidden bit included for normals). *)
  fp_mantissa : int64;
  fp_binary_exponent : int;
}

let float_parts value =
  let bits = Int64.bits_of_float value in
  let sign = if Int64.shift_right_logical bits 63 = 1L then -1 else 1 in
  let exponent_bits =
    Int64.to_int
      (Int64.logand (Int64.shift_right_logical bits 52) 0x7ffL)
  in
  let fraction_bits =
    Int64.logand bits 0x000f_ffff_ffff_ffffL
  in
  let klass, mantissa, binary_exponent =
    if exponent_bits = 0x7ff then
      ( (if fraction_bits = 0L then Float_infinite else Float_nan),
        0L, 0 )
    else if exponent_bits = 0 then
      if fraction_bits = 0L then (Float_zero, 0L, 0)
      else (Float_subnormal, fraction_bits, -1074)
    else
      ( Float_normal,
        Int64.logor fraction_bits 0x0010_0000_0000_0000L,
        exponent_bits - 1075 )
  in
  { fp_sign = sign; fp_class = klass;
    fp_exponent_bits = exponent_bits;
    fp_fraction_bits = fraction_bits;
    fp_mantissa = mantissa;
    fp_binary_exponent = binary_exponent }

let float_is_negative_zero value =
  let parts = float_parts value in
  parts.fp_class = Float_zero && parts.fp_sign < 0

(* ---------- exact decimal expansion ---------- *)

(* Decimal digit arrays, little-endian, base 10.  The
   expansion of m * 2^e for e >= 0 is m doubled e times;
   for e < 0 it is m * 5^(-e) scaled by 10^e, which
   terminates after at most -e fractional digits. *)
let digits_of_int64 n =
  if n = 0L then [| 0 |]
  else
    let rec go n acc =
      if n = 0L then acc
      else go (Int64.div n 10L)
             (Int64.to_int (Int64.rem n 10L) :: acc)
    in
    Array.of_list (List.rev (go n []))

let digits_mul_small digits factor =
  let out = Array.make (Array.length digits + 2) 0 in
  let carry = ref 0 in
  for i = 0 to Array.length digits - 1 do
    let total = digits.(i) * factor + !carry in
    out.(i) <- total mod 10;
    carry := total / 10
  done;
  let len = ref (Array.length digits) in
  while !carry > 0 do
    out.(!len) <- !carry mod 10;
    carry := !carry / 10;
    incr len
  done;
  Array.sub out 0 !len

let digits_to_string digits =
  let buf = Buffer.create (Array.length digits) in
  for i = Array.length digits - 1 downto 0 do
    Buffer.add_char buf (Char.chr (Char.code '0' + digits.(i)))
  done;
  Buffer.contents buf

(* Exact expansion as (sign, integer digits, fractional
   digits) with trailing fractional zeros trimmed.
   None for infinite/NaN. *)
let exact_decimal_expansion value =
  let parts = float_parts value in
  match parts.fp_class with
  | Float_infinite | Float_nan -> None
  | Float_zero -> Some (parts.fp_sign, "0", "")
  | Float_subnormal | Float_normal ->
      let digits = ref (digits_of_int64 parts.fp_mantissa) in
      let exponent = parts.fp_binary_exponent in
      if exponent >= 0 then begin
        for _ = 1 to exponent do
          digits := digits_mul_small !digits 2
        done;
        Some (parts.fp_sign, digits_to_string !digits, "")
      end
      else begin
        for _ = 1 to -exponent do
          digits := digits_mul_small !digits 5
        done;
        let text = digits_to_string !digits in
        let scale = -exponent in
        let padded =
          if String.length text > scale then text
          else
            String.make (scale - String.length text + 1) '0'
            ^ text
        in
        let split = String.length padded - scale in
        let integer = String.sub padded 0 split in
        let fraction =
          String.sub padded split scale
        in
        (* Trim trailing fractional zeros. *)
        let rec trim_end i =
          if i > 0 && fraction.[i - 1] = '0' then trim_end (i - 1)
          else i
        in
        Some
          ( parts.fp_sign, integer,
            String.sub fraction 0 (trim_end scale) )
      end

let exact_decimal_string value =
  match exact_decimal_expansion value with
  | None ->
      (match (float_parts value).fp_class with
       | Float_nan -> "NaN"
       | _ -> if value < 0.0 then "-inf" else "inf")
  | Some (sign, integer, fraction) ->
      (if sign < 0 then "-" else "")
      ^ integer
      ^ (if fraction = "" then "" else "." ^ fraction)

(* ---------- fixed-scale formatting, half-even ---------- *)

(* Rust format!("{:.N}", x) rounds the exact binary
   value to N fractional digits, ties to even.  Working
   from the exact expansion makes the tie case exact:
   a tie is a discarded tail of precisely "5000...0". *)
let format_fixed_half_even value ~digits =
  if digits < 0 then invalid_arg "format_fixed_half_even";
  match exact_decimal_expansion value with
  | None -> exact_decimal_string value
  | Some (sign, integer, fraction) ->
      let kept =
        if String.length fraction >= digits then
          String.sub fraction 0 digits
        else
          fraction
          ^ String.make (digits - String.length fraction) '0'
      in
      let discarded =
        if String.length fraction > digits then
          String.sub fraction digits
            (String.length fraction - digits)
        else ""
      in
      let round_up =
        if discarded = "" then false
        else if discarded.[0] > '5' then true
        else if discarded.[0] < '5' then false
        else
          (* First discarded digit is 5: above the tie if
             any later digit is nonzero, else exact tie
             -> round to even last kept digit. *)
          let rec any_nonzero i =
            i < String.length discarded
            && (discarded.[i] <> '0' || any_nonzero (i + 1))
          in
          if any_nonzero 1 then true
          else
            let last_kept =
              if digits > 0 then kept.[digits - 1]
              else integer.[String.length integer - 1]
            in
            (Char.code last_kept - Char.code '0') mod 2 = 1
      in
      let combined = integer ^ kept in
      let combined =
        if not round_up then combined
        else
          let chars = Bytes.of_string combined in
          let rec carry i =
            if i < 0 then "1" ^ Bytes.to_string chars
            else if Bytes.get chars i = '9' then begin
              Bytes.set chars i '0';
              carry (i - 1)
            end
            else begin
              Bytes.set chars i
                (Char.chr (Char.code (Bytes.get chars i) + 1));
              Bytes.to_string chars
            end
          in
          carry (Bytes.length chars - 1)
      in
      let split = String.length combined - digits in
      let integer_part = String.sub combined 0 split in
      let fraction_part =
        if digits = 0 then ""
        else "." ^ String.sub combined split digits
      in
      (if sign < 0 then "-" else "")
      ^ integer_part ^ fraction_part

(* ---------- ulp / nextafter ---------- *)

(* Spacing between adjacent values at this magnitude;
   for zero/subnormal it is the subnormal quantum
   2^-1074.  Infinite/NaN have no ulp. *)
let float_ulp value =
  let parts = float_parts value in
  match parts.fp_class with
  | Float_infinite | Float_nan -> None
  | Float_zero | Float_subnormal ->
      Some (Int64.float_of_bits 1L)
  | Float_normal ->
      (* ulp = 2^(exponent_bits - 1075) as a float; the
         exponent field of that power is exponent_bits-52,
         clamped into the subnormal range for the smallest
         normals. *)
      let ulp_exponent_bits = parts.fp_exponent_bits - 52 in
      if ulp_exponent_bits > 0 then
        Some
          (Int64.float_of_bits
             (Int64.shift_left
                (Int64.of_int ulp_exponent_bits) 52))
      else
        Some
          (Int64.float_of_bits
             (Int64.shift_left 1L
                (parts.fp_exponent_bits - 1)))

(* Step one representable value toward +inf / -inf by
   integer arithmetic on the bit pattern (sign-magnitude
   ordering).  NaN propagates; stepping past the largest
   finite yields infinity, as IEEE nextUp requires. *)
let float_next_up value =
  let parts = float_parts value in
  match parts.fp_class with
  | Float_nan -> value
  | Float_infinite ->
      if parts.fp_sign > 0 then value else max_float
  | Float_zero -> Int64.float_of_bits 1L
  | Float_subnormal | Float_normal ->
      let bits = Int64.bits_of_float value in
      let next =
        if parts.fp_sign > 0 then Int64.add bits 1L
        else Int64.sub bits 1L
      in
      Int64.float_of_bits next

let float_next_down value = -. float_next_up (-. value)

(* Number of representable steps between two finite
   values of the same sign (None across signs/infinite),
   for digit-proof neighbour checks. *)
let float_steps_between a b =
  let pa = float_parts a and pb = float_parts b in
  match (pa.fp_class, pb.fp_class) with
  | Float_infinite, _ | _, Float_infinite
  | Float_nan, _ | _, Float_nan -> None
  | _ ->
      if pa.fp_sign <> pb.fp_sign
         && pa.fp_class <> Float_zero
         && pb.fp_class <> Float_zero then None
      else
        let ordered value =
          let bits = Int64.bits_of_float value in
          if Int64.shift_right_logical bits 63 = 1L then
            Int64.neg (Int64.logand bits 0x7fff_ffff_ffff_ffffL)
          else bits
        in
        let diff = Int64.sub (ordered b) (ordered a) in
        Some (if diff < 0L then Int64.neg diff else diff)

(* ---------- number grammar classification ---------- *)

type number_spelling =
  | Num_integer of int64
  | Num_float of float
  | Num_special of [ `Inf | `Neg_inf | `Nan ]
  | Num_invalid of string

let is_digit c = c >= '0' && c <= '9'

(* TOML v1.0 float/int spellings (config.toml values):
   underscores between digits, hex/oct/bin integers,
   inf/nan with optional sign, exponent with optional
   sign, no leading zeros in decimal integers, no
   leading + on hex/oct/bin.  Returns the classification
   only; range errors are the caller's wording. *)
let classify_toml_number text =
  let len = String.length text in
  if len = 0 then Num_invalid "empty number"
  else
    let body, sign =
      match text.[0] with
      | '+' -> (String.sub text 1 (len - 1), 1)
      | '-' -> (String.sub text 1 (len - 1), -1)
      | _ -> (text, 1)
    in
    if body = "inf" then
      Num_special (if sign < 0 then `Neg_inf else `Inf)
    else if body = "nan" then Num_special `Nan
    else if String.length body > 2 && body.[0] = '0'
            && (body.[1] = 'x' || body.[1] = 'o'
                || body.[1] = 'b') then
      if sign < 0 || text.[0] = '+' then
        Num_invalid "sign not allowed on based integer"
      else
        let digits =
          String.sub body 2 (String.length body - 2)
        in
        let valid_char =
          match body.[1] with
          | 'x' ->
              fun c ->
                is_digit c || (c >= 'a' && c <= 'f')
                || (c >= 'A' && c <= 'F')
          | 'o' -> fun c -> c >= '0' && c <= '7'
          | _ -> fun c -> c = '0' || c = '1'
        in
        let rec check i prev_underscore =
          if i >= String.length digits then
            not prev_underscore && String.length digits > 0
          else if digits.[i] = '_' then
            i > 0 && not prev_underscore
            && check (i + 1) true
          else valid_char digits.[i] && check (i + 1) false
        in
        if check 0 false then
          let cleaned =
            String.concat ""
              (String.split_on_char '_' digits)
          in
          let prefix =
            match body.[1] with
            | 'x' -> "0x" | 'o' -> "0o" | _ -> "0b"
          in
          (match Int64.of_string_opt (prefix ^ cleaned) with
           | Some n -> Num_integer n
           | None -> Num_invalid "integer out of range")
        else Num_invalid "invalid based integer digits"
    else
      (* Decimal: validate underscore placement, then let
         the float/int shape decide. *)
      let rec check_underscores i =
        if i >= len then true
        else if text.[i] = '_' then
          i > 0 && i + 1 < len && is_digit text.[i - 1]
          && is_digit text.[i + 1]
          && check_underscores (i + 1)
        else check_underscores (i + 1)
      in
      if not (check_underscores 0) then
        Num_invalid "misplaced underscore"
      else
        let cleaned =
          String.concat "" (String.split_on_char '_' text)
        in
        let has_dot_or_exp =
          String.contains cleaned '.'
          || String.contains cleaned 'e'
          || String.contains cleaned 'E'
        in
        if has_dot_or_exp then
          (match float_of_string_opt cleaned with
           | Some f -> Num_float f
           | None -> Num_invalid "invalid float")
        else
          let digits_only =
            let start =
              if cleaned.[0] = '+' || cleaned.[0] = '-'
              then 1 else 0
            in
            String.sub cleaned start
              (String.length cleaned - start)
          in
          if String.length digits_only > 1
             && digits_only.[0] = '0' then
            Num_invalid "leading zeros not allowed"
          else
            (match Int64.of_string_opt cleaned with
             | Some n -> Num_integer n
             | None -> Num_invalid "integer out of range")

(* JSON number grammar (serde_json scanner shape from
   earlier rounds, classification side): no leading +,
   no leading zeros, fraction/exponent need digits.
   Integer-valued spellings classify i64, then u64
   (returned as float only past u64), else f64. *)
type json_number_class =
  | Json_i64 of int64
  | Json_u64 of int64 (* bit pattern *)
  | Json_f64 of float
  | Json_number_invalid of string

let classify_json_number text =
  let len = String.length text in
  let rec digits_from i =
    if i < len && is_digit text.[i] then digits_from (i + 1)
    else i
  in
  let start = if len > 0 && text.[0] = '-' then 1 else 0 in
  if start >= len || not (is_digit text.[start]) then
    Json_number_invalid "invalid number"
  else
    let int_end =
      if text.[start] = '0' then start + 1
      else digits_from start
    in
    let frac_end, has_frac =
      if int_end < len && text.[int_end] = '.' then
        let after = digits_from (int_end + 1) in
        (after, after > int_end + 1)
      else (int_end, false)
    in
    if int_end < len && text.[int_end] = '.' && not has_frac
    then Json_number_invalid "invalid number"
    else
      let exp_end, has_exp, exp_valid =
        if frac_end < len
           && (text.[frac_end] = 'e' || text.[frac_end] = 'E')
        then
          let sign_end =
            if frac_end + 1 < len
               && (text.[frac_end + 1] = '+'
                   || text.[frac_end + 1] = '-')
            then frac_end + 2
            else frac_end + 1
          in
          let after = digits_from sign_end in
          (after, true, after > sign_end)
        else (frac_end, false, true)
      in
      if not exp_valid || exp_end <> len then
        Json_number_invalid "invalid number"
      else if has_frac || has_exp then
        (match float_of_string_opt text with
         | Some f ->
             if f = infinity || f = neg_infinity then
               Json_number_invalid "number out of range"
             else Json_f64 f
         | None -> Json_number_invalid "invalid number")
      else
        (match Int64.of_string_opt text with
         | Some n -> Json_i64 n
         | None ->
             (* Past i64: u64 if non-negative and fits,
                else f64 fallback (serde_json Number). *)
             if start = 1 then
               (match float_of_string_opt text with
                | Some f -> Json_f64 f
                | None -> Json_number_invalid "invalid number")
             else
               let rec accumulate i acc =
                 if i >= len then Some acc
                 else
                   let digit =
                     Int64.of_int
                       (Char.code text.[i] - Char.code '0')
                   in
                   (* acc*10+digit <= 2^64-1 check *)
                   if Int64.unsigned_compare acc
                        1844674407370955161L > 0
                      || (acc = 1844674407370955161L
                          && digit > 5L) then None
                   else
                     accumulate (i + 1)
                       (Int64.add (Int64.mul acc 10L) digit)
               in
               (match accumulate 0 0L with
                | Some bits -> Json_u64 bits
                | None ->
                    (match float_of_string_opt text with
                     | Some f -> Json_f64 f
                     | None ->
                         Json_number_invalid "invalid number")))

(* ---------- regex_lite error rendering v3 ---------- *)

(* regex-syntax Display shape:
     regex parse error:
         <pattern line>
         ^^^
     error: <message>
   Round 12 registered span widths per kind; v3 handles
   the rendering corners: patterns containing newlines
   (only the offending line is shown, caret column is
   within that line), tabs (caret column counts a tab
   as one column in the pattern but the rendered caret
   line must reproduce the tab to align), and spans
   running past the line end (clamped, at least one
   caret).  Byte-identity vs regex-lite 0.1.8 stays a
   pending golden. *)
let regex_error_render_v3 ~pattern ~offset ~width ~message =
  let len = String.length pattern in
  let offset = max 0 (min offset len) in
  (* Find the line containing [offset]. *)
  let line_start =
    let rec go i =
      if i <= 0 then 0
      else if pattern.[i - 1] = '\n' then i
      else go (i - 1)
    in
    go offset
  in
  let line_end =
    let rec go i =
      if i >= len || pattern.[i] = '\n' then i else go (i + 1)
    in
    go offset
  in
  let line = String.sub pattern line_start (line_end - line_start) in
  let column = offset - line_start in
  let caret_width =
    max 1 (min width (max 1 (line_end - offset)))
  in
  let caret_prefix =
    String.init column (fun i ->
        if line.[i] = '\t' then '\t' else ' ')
  in
  Printf.sprintf
    "regex parse error:\n    %s\n    %s%s\nerror: %s"
    line caret_prefix (String.make caret_width '^') message

(* Span width table by error kind (round 12 widths,
   restated as the v3 input contract). *)
type regex_error_kind =
  | Re_lookaround of int (* opener length: 3 or 4 *)
  | Re_unclosed_group | Re_unclosed_class
  | Re_unclosed_counted_repetition
  | Re_invalid_range | Re_invalid_escape
  | Re_invalid_unicode_class | Re_repetition_range
  | Re_unknown_capture_name | Re_trailing_backslash
  | Re_empty_alternation_branch

let regex_error_span_width kind ~offset ~pattern_length =
  let to_end = max 1 (pattern_length - offset) in
  match kind with
  | Re_lookaround opener -> opener
  | Re_unclosed_group | Re_unclosed_class
  | Re_unclosed_counted_repetition -> to_end
  | Re_invalid_range -> 3
  | Re_invalid_escape | Re_invalid_unicode_class -> 2
  | Re_repetition_range -> to_end
  | Re_unknown_capture_name -> to_end
  | Re_trailing_backslash -> 1
  | Re_empty_alternation_branch -> 1

(* ---------- ICU probe generation ---------- *)

(* Probe code points that distinguish Unicode 15.1 from
   a newer ICU: the first code point of every Cn
   (unassigned) range in the transcribed tables, plus
   the deviation/CONTEXT controls earlier rounds
   registered.  A newer Unicode assigns some of these;
   the differential pass records which.  No post-15.1
   assignment is asserted here. *)
let icu_probe_controls =
  [ 0x00DF; (* ß deviation *)
    0x03C2; (* final sigma deviation *)
    0x200C; 0x200D; (* ZWNJ/ZWJ deviation + CONTEXTJ *)
    0x00B7; (* middle dot CONTEXTO *)
    0x05F3; (* geresh CONTEXTO *)
    0x30FB; (* katakana middle dot CONTEXTO *)
    0x0660; 0x06F0; (* Arabic-Indic digit CONTEXTO *)
    0x0378; (* unassigned in 15.1, control *) ]

let icu_cn_boundary_probes ~limit =
  let ranges = Unicode.gc_cn in
  let rec go i acc =
    if i >= Array.length ranges || List.length acc >= limit
    then List.rev acc
    else
      let lo, _hi = ranges.(i) in
      (* Skip surrogates and noncharacters: they are Cn
         in every Unicode version and probe nothing. *)
      if (lo >= 0xD800 && lo <= 0xDFFF)
         || (lo land 0xFFFE) = 0xFFFE
         || (lo >= 0xFDD0 && lo <= 0xFDEF) then
        go (i + 1) acc
      else go (i + 1) (lo :: acc)
  in
  go 0 []

let icu_probe_plan ~limit =
  icu_probe_controls @ icu_cn_boundary_probes ~limit

(* A probe observation is only evidence when the
   observed category differs from the 15.1 table; equal
   observations close nothing (the code point may be
   assigned in both). *)
type icu_probe_observation = {
  ipo_codepoint : int;
  ipo_observed_category : string;
}

let icu_probe_is_evidence observation =
  Unicode.general_category observation.ipo_codepoint
  <> String.lowercase_ascii observation.ipo_observed_category

(* Shortest-digit proof obligation restated over the
   exact expansion: the ryu spelling must parse back to
   the identical bit pattern, and neither neighbour at
   the same digit count may also round-trip (minimality
   is Effects' proof; here the exact-value tie check). *)
let shortest_spelling_roundtrips value =
  let spelling = Effects.ryu_format value in
  match float_of_string_opt spelling with
  | Some parsed ->
      Int64.bits_of_float parsed = Int64.bits_of_float value
  | None -> false

let precision17_remaining_long_tail =
  [ "ryu/zmij digit choice byte-verification vs the real \
     crates (pending golden r17-ryu-zmij-bytes)";
    "regex_lite error Display span widths vs regex-lite \
     0.1.8 source (pending golden r17-regex-lite-span)";
    "upstream ICU Unicode version + post-15.1 probe \
     observations (pending golden r17-icu-unicode-version)" ]
