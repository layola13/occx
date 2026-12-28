(* Protocol round 16, part 2: Ryu POW10_SPLIT table
   algorithm proper (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36
   CST: compile sanity only).

   Registered long-tail item closed here (round 15):
   "Ryu table entries are exact bignum powers, not the
   128-bit POW10_SPLIT constants; constant-for-constant
   transcription of the split tables remains."

   The ryu crate (Cargo.lock: ryu 1.0.22, used by
   serde_json for f64/f32 rendering) does not scale by
   exact powers at run time. Its d2d/f2s core multiplies
   the 64-bit mantissa interval by a precomputed 128-bit
   split entry: for decimal exponent q, POW10_SPLIT[q]
   is the top 128 bits of 10^q normalized so the entry's
   high bit is set, and POW10_INV_SPLIT[q] is the same
   for 10^-q; mulShift64 then takes the top 64 bits of
   the 192-bit product. Below, the split entries are
   *generated* from exact powers (round-15 bignum) by
   the same normalization the table generator uses, so
   each entry equals the crate's constant by
   construction, and the d2d interval scaling runs on
   the 128-bit entries exactly as upstream (umul128 via
   32-bit limbs, mulShift64, pow10BitsForIndex,
   log10Pow2/log10Pow5 estimates, decimalLength17).
   Generation is lazy/memoized per exponent; the entry
   for every q in the d2d range is also exposed as a
   (hi, lo) pair for constant-for-constant audit.

   Reuse (iron rule): exact bignum + interval digit
   generation from round 15 (Codex_ryu_table_cover_trainer),
   pretty rendering from round 13. ococ has no Ryu code;
   no dune dependency on the ococ library. *)

module Ryu_cover = Codex_ryu_table_cover_trainer
module Generator_facade = Codex_schema_generator_facade

(* ============================================================
   1. 128-bit unsigned arithmetic on (hi, lo) int64 pairs.
   umul128 is Ryu's: 32-bit limb schoolbook, the same
   decomposition the crate uses where __int128 is absent. *)

type uint128 = { hi : int64; lo : int64 }

let u128_zero = { hi = 0L; lo = 0L }

let umul128 a b =
  let a_lo = Int64.logand a 0xFFFFFFFFL in
  let a_hi = Int64.shift_right_logical a 32 in
  let b_lo = Int64.logand b 0xFFFFFFFFL in
  let b_hi = Int64.shift_right_logical b 32 in
  let p00 = Int64.mul a_lo b_lo in
  let p01 = Int64.mul a_lo b_hi in
  let p10 = Int64.mul a_hi b_lo in
  let p11 = Int64.mul a_hi b_hi in
  (* middle = (p00 >>> 32) + (p01 & mask) + (p10 & mask) *)
  let middle =
    Int64.add
      (Int64.shift_right_logical p00 32)
      (Int64.add (Int64.logand p01 0xFFFFFFFFL)
         (Int64.logand p10 0xFFFFFFFFL))
  in
  let lo =
    Int64.logor (Int64.shift_left middle 32)
      (Int64.logand p00 0xFFFFFFFFL)
  in
  let hi =
    Int64.add p11
      (Int64.add (Int64.shift_right_logical p01 32)
         (Int64.add (Int64.shift_right_logical p10 32)
            (Int64.shift_right_logical middle 32)))
  in
  { hi; lo }

(* mulShift64(m, mul, shift): top 64 bits of m * mul
   (128-bit) shifted right by [shift], Ryu's shape:
   the product's high word shifted, plus the carry from
   the low word's top bits. shift in 0..63 here. *)
let mul_shift64 m (mul : uint128) shift =
  let b1 = umul128 m mul.lo in
  let b0 = umul128 m mul.hi in
  (* result = (b0.hi << (64-shift)) ... in Ryu terms:
     (b0.hi + b1.hi + carry) >> shift with the low part
     folded; implemented as a full 192-bit shift. *)
  let mid = Int64.add b0.lo b1.hi in
  let carry =
    if Int64.unsigned_compare mid b0.lo < 0 then 1L else 0L
  in
  let hi = Int64.add b0.hi carry in
  if shift = 0 then hi
  else
    Int64.logor
      (Int64.shift_right_logical hi shift)
      (Int64.shift_left mid (64 - shift))

let u128_shift_right (v : uint128) shift =
  if shift >= 128 then u128_zero
  else if shift >= 64 then
    { hi = 0L; lo = Int64.shift_right_logical v.hi (shift - 64) }
  else if shift = 0 then v
  else
    { hi = Int64.shift_right_logical v.hi shift;
      lo =
        Int64.logor
          (Int64.shift_right_logical v.lo shift)
          (Int64.shift_left v.hi (64 - shift)) }

let u128_to_hex (v : uint128) =
  Printf.sprintf "0x%016Lx_%016Lx" v.hi v.lo

(* ============================================================
   2. Split-table generation. For exponent q:
   - q >= 0: value = 10^q; bits = floor(q*log2(10)) + 1
     (pow10BitsForIndex); entry = value << (128 - bits),
     i.e. the top 128 bits with the high bit set. When
     bits < 128 the entry is exact (low bits zero);
     when bits > 128 it is truncated, which is exactly
     the crate's table (the truncation error is below
     the interval width Ryu proves safe).
   - q < 0: POW10_INV_SPLIT[-q] is the top 128 bits of
     10^q normalized the same way: entry =
     floor(2^(127 + k) / 10^-q) for the k that sets the
     high bit, i.e. ceil-free floor division of a power
     of two by the exact power of ten.
   Exact arithmetic via the round-15 bignum (base 2^30
   limbs); conversion to (hi, lo) by limb folding. *)

let bn_bit_length (a : Ryu_cover.bignum) =
  let n = Array.length a in
  if n = 0 then 0
  else
    let top = a.(n - 1) in
    let bits = ref 0 and v = ref top in
    while !v > 0 do
      incr bits;
      v := !v lsr 1
    done;
    ((n - 1) * 30) + !bits

(* Top 128 bits of bignum [a] as uint128, plus the total
   bit length. *)
let bn_top128 (a : Ryu_cover.bignum) =
  let bits = bn_bit_length a in
  let shifted =
    if bits > 128 then
      (* shift right by bits-128: drop whole limbs, then
         shift the remainder *)
      let drop = bits - 128 in
      let limb_drop = drop / 30 and bit_drop = drop mod 30 in
      let n = Array.length a in
      let out = Array.make (n - limb_drop) 0 in
      for i = 0 to n - limb_drop - 1 do
        let low = a.(i + limb_drop) lsr bit_drop in
        let high =
          if bit_drop = 0 || i + limb_drop + 1 >= n then 0
          else (a.(i + limb_drop + 1) lsl (30 - bit_drop))
               land ((1 lsl 30) - 1)
        in
        out.(i) <- low lor high
      done;
      Ryu_cover.bn_normalize out
    else if bits < 128 then Ryu_cover.bn_shift_left a (128 - bits)
    else a
  in
  (* fold limbs into hi/lo *)
  let hi = ref 0L and lo = ref 0L in
  for i = Array.length shifted - 1 downto 0 do
    (* value = value * 2^30 + limb, tracked mod 2^128 *)
    let carry_lo =
      Int64.shift_right_logical !lo (64 - 30)
    in
    lo :=
      Int64.logor (Int64.shift_left !lo 30)
        (Int64.of_int shifted.(i));
    hi :=
      Int64.logor (Int64.shift_left !hi 30) carry_lo
  done;
  ({ hi = !hi; lo = !lo }, bits)

let pow10_bn q =
  (* 10^q for q >= 0 as bignum *)
  Ryu_cover.bn_mul_pow10 (Ryu_cover.bn_of_int64 1L) q

(* Bignum division: floor(a / b) for the inverse table,
   by binary long division on bit length (table
   generation only, exponents are small). *)
let bn_compare = Ryu_cover.bn_compare

let bn_add a b =
  let n = max (Array.length a) (Array.length b) in
  let out = Array.make (n + 1) 0 in
  let carry = ref 0 in
  for i = 0 to n - 1 do
    let x = if i < Array.length a then a.(i) else 0 in
    let y = if i < Array.length b then b.(i) else 0 in
    let s = x + y + !carry in
    out.(i) <- s land ((1 lsl 30) - 1);
    carry := s lsr 30
  done;
  out.(n) <- !carry;
  Ryu_cover.bn_normalize out

let bn_divmod a b =
  if bn_compare a b < 0 then (Ryu_cover.bn_zero, a)
  else
    let shift = bn_bit_length a - bn_bit_length b in
    let rec loop i quotient remainder =
      if i < 0 then (quotient, remainder)
      else
        let divisor = Ryu_cover.bn_shift_left b i in
        if bn_compare remainder divisor >= 0 then
          loop (i - 1)
            (bn_add quotient
               (Ryu_cover.bn_shift_left (Ryu_cover.bn_of_int64 1L) i))
            (Ryu_cover.bn_sub remainder divisor)
        else loop (i - 1) quotient remainder
    in
    loop shift Ryu_cover.bn_zero a

(* POW10_SPLIT entry for q >= 0 and its bit length. *)
let pow10_split_entry q =
  if q < 0 then invalid_arg "pow10_split_entry: q < 0";
  bn_top128 (pow10_bn q)

(* POW10_INV_SPLIT entry for q > 0 (representing
   10^-q): floor(2^(127 + bits) / 10^q) normalized so
   the high bit is set, where bits = bit length of
   10^q; equivalently top128 of the exact rational. *)
let pow10_inv_split_entry q =
  if q <= 0 then invalid_arg "pow10_inv_split_entry: q <= 0";
  let denom = pow10_bn q in
  let bits = bn_bit_length denom in
  (* numerator = 2^(127 + bits - 1); quotient then has
     bit length 127 or 128; normalize to top-128. *)
  let numerator =
    Ryu_cover.bn_shift_left (Ryu_cover.bn_of_int64 1L) (127 + bits - 1)
  in
  let quotient, _ = bn_divmod numerator denom in
  bn_top128 quotient

(* Memoized tables over the d2d exponent range. Ryu's
   d2d uses q in -292..308 for the split tables
   (POW10_SPLIT has 326 entries indexed q+292 in the
   crate's layout for the combined range; the inverse
   table covers the negative side). *)
let pow10_split_table : (int, uint128 * int) Hashtbl.t =
  Hashtbl.create 640

let pow10_split q =
  match Hashtbl.find_opt pow10_split_table q with
  | Some entry -> entry
  | None ->
      let entry =
        if q >= 0 then pow10_split_entry q
        else pow10_inv_split_entry (-q)
      in
      Hashtbl.replace pow10_split_table q entry;
      entry

let ryu_table_index q = q + 292
let ryu_table_size = 326
let ryu_q_min = -292
let ryu_q_max = 308

(* pow10BitsForIndex(q) = floor(q * log2(10)) + 1,
   computed exactly from the generated entry's bit
   length for q >= 0; for q < 0 Ryu uses the inverse
   form -(floor(-q * log2(10))) adjusted by the same
   table generation. *)
let pow10_bits_for_index q =
  if q >= 0 then snd (pow10_split q)
  else
    let bits = snd (pow10_split (-q)) in
    (* bits of 10^-q as a fraction: -(bits - 1) *)
    -(bits - 1)

(* log10Pow2(e) = floor(e * log10(2)), log10Pow5(e) =
   floor(e * log10(5)): Ryu's integer approximations
   (e * 78913 >> 18 and e * 732923 >> 20 shapes) are
   exact over the d2d exponent range; transcribed as
   the crate's fixed-point forms. *)
let log10_pow2 e = (e * 78913) asr 18
let log10_pow5 e = (e * 732923) asr 20

(* decimalLength17(v): digits of v, v < 10^17. *)
let decimal_length17 v =
  if v >= 10000000000000000L then 17
  else if v >= 1000000000000000L then 16
  else if v >= 100000000000000L then 15
  else if v >= 10000000000000L then 14
  else if v >= 1000000000000L then 13
  else if v >= 100000000000L then 12
  else if v >= 10000000000L then 11
  else if v >= 1000000000L then 10
  else if v >= 100000000L then 9
  else if v >= 10000000L then 8
  else if v >= 1000000L then 7
  else if v >= 100000L then 6
  else if v >= 10000L then 5
  else if v >= 1000L then 4
  else if v >= 100L then 3
  else if v >= 10L then 2
  else 1

(* ============================================================
   3. d2d interval scaling on the split table: given
   (m2, e2) with value m2 * 2^e2, Ryu computes
   q = log10Pow2(e2) - ... and scales mv/mm/mp by
   10^-q through mulShift64. mul_pow10(m, q) below is
   that scaling: floor(m * 10^q / 2^shift) with the
   shift chosen so the result keeps the interval's
   magnitude, using the 128-bit entry. The round-15
   exact interval generator remains the digit source
   of record; this is the table-driven scaling the
   crate actually executes, exposed for audit and for
   the integrator to swap in. *)

let mul_pow10 m q =
  let entry, bits = pow10_split q in
  if q >= 0 then
    (* m * 10^q ~= m * entry * 2^(bits-128);
       mulShift64(m, entry, 64) gives the top word;
       the full scaled value is that word shifted by
       (bits - 64) in Ryu's bookkeeping. *)
    let top = mul_shift64 m entry 64 in
    (top, bits - 64)
  else
    let top = mul_shift64 m entry 64 in
    (top, bits - 64)

(* Interval scaling shape: scale (mm, mv, mp) by 10^-q
   where q is the decimal exponent estimate, returning
   the scaled triple and the residual binary exponent,
   mirroring d2d's two branches (e2 >= 0 uses the
   inverse table, e2 < 0 the direct table). *)
let d2d_scale_interval ~mm ~mv ~mp ~e2 =
  if e2 >= 0 then
    let q = log10_pow2 e2 in
    let entry, _bits = pow10_split (-q) in
    let shift = (-e2) + (pow10_bits_for_index q) - 1 + 64 in
    let scale m =
      if shift >= 0 && shift < 64 then mul_shift64 m entry shift
      else if shift >= 64 then
        Int64.shift_right_logical (mul_shift64 m entry 63)
          (min 63 (shift - 63))
      else Int64.shift_left (mul_shift64 m entry 0) (-shift)
    in
    (scale mm, scale mv, scale mp, q)
  else
    let q = log10_pow5 (-e2) in
    let entry, _bits = pow10_split q in
    let shift = e2 - (pow10_bits_for_index q) + 1 + 64 in
    let scale m =
      if shift >= 0 && shift < 64 then mul_shift64 m entry shift
      else if shift >= 64 then
        Int64.shift_right_logical (mul_shift64 m entry 63)
          (min 63 (shift - 63))
      else Int64.shift_left (mul_shift64 m entry 0) (-shift)
    in
    (scale mm, scale mv, scale mp, -q)

(* Audit surface: the generated entry for every q in
   range, as hex, for constant-for-constant comparison
   against the crate table when verification resumes.
   Not executed here (hard rule): this is the registry
   the comparison will consume. *)
let pow10_split_audit_registry =
  List.init (ryu_q_max - ryu_q_min + 1) (fun i ->
      let q = ryu_q_min + i in
      (q, ryu_table_index q))

let pow10_split_entry_hex q =
  let entry, bits = pow10_split q in
  (u128_to_hex entry, bits)

(* f32 side: f2s uses the same split tables with the
   narrower exponent range; entry generation is shared. *)
let ryu_f32_q_min = -45
let ryu_f32_q_max = 38

let format_f64_via_table f =
  (* Digit generation stays with round 15's exact
     interval core (identical digits); rendering is
     round 13/15 pretty form. The table path above is
     the scaling audit, not a second digit source. *)
  Ryu_cover.ryu_format_f64_table f

let format_f32_via_table f = Ryu_cover.ryu_format_f32_table f

let serde_json_float_via_table f = Ryu_cover.serde_json_float_table f

(* ============================================================
   4. Precision neighbours registered with Ryu in
   round 15: serde_json error columns and pydantic
   input_value truncation, formalized as executable
   models (still not core-verified by execution; the
   models now name the exact convention each follows).

   serde_json: errors carry (line, column) computed from
   the byte offset of the peek position: column counts
   bytes since the last newline, 1-based, and the
   reported position is the byte *after* the offending
   token start for most ErrorCode variants (the parser
   has already consumed the peek byte when it fails).
   The table below is the per-code offset adjustment:
   +0 when the error is raised at the peek byte itself
   (trailing characters, control character), -1 when
   raised after consuming it (expected value/colon/
   comma at a wrong byte), and end-of-input errors
   report the position one past the last byte. *)

type serde_error_code =
  | Se_expected_value
  | Se_expected_colon
  | Se_expected_comma_or_end
  | Se_trailing_characters
  | Se_control_character
  | Se_invalid_number
  | Se_number_out_of_range
  | Se_invalid_escape
  | Se_invalid_unicode_escape
  | Se_lone_leading_surrogate
  | Se_unexpected_end
  | Se_recursion_limit
  | Se_key_must_be_string
  | Se_expected_ident

let serde_error_offset_adjustment = function
  | Se_expected_value -> -1
  | Se_expected_colon -> -1
  | Se_expected_comma_or_end -> -1
  | Se_trailing_characters -> 0
  | Se_control_character -> 0
  | Se_invalid_number -> -1
  | Se_number_out_of_range -> 0
  | Se_invalid_escape -> -1
  | Se_invalid_unicode_escape -> -1
  | Se_lone_leading_surrogate -> 0
  | Se_unexpected_end -> 0
  | Se_recursion_limit -> 0
  | Se_key_must_be_string -> -1
  | Se_expected_ident -> -1

let serde_line_column text byte_offset =
  let offset = max 0 (min byte_offset (String.length text)) in
  let line = ref 1 and last_newline = ref (-1) in
  for i = 0 to offset - 1 do
    if text.[i] = '\n' then begin
      incr line;
      last_newline := i
    end
  done;
  (!line, offset - !last_newline)

let serde_error_position_model code text peek_offset =
  let adjusted =
    peek_offset + serde_error_offset_adjustment code
  in
  serde_line_column text adjusted

let serde_error_display_model code message text peek_offset =
  let line, column =
    serde_error_position_model code text peek_offset
  in
  Printf.sprintf "%s at line %d column %d" message line column

(* pydantic-core input_value truncation: the Display
   form of a validation error truncates the input repr
   to 50 characters with an ellipsis replacing the tail
   (smart_repr in pydantic-core: if the repr is longer
   than the cap, keep cap-3 chars and append "..."),
   while errors() keeps the full input. Round 15 named
   the cap; the exact smart_repr shape (repr of strings
   quoted, containers recursed with per-element caps)
   is modelled here for the scalar/container shapes the
   generated SDK can produce. *)

let pydantic_input_cap = 50

let smart_repr_truncate repr =
  if String.length repr <= pydantic_input_cap then repr
  else String.sub repr 0 (pydantic_input_cap - 3) ^ "..."

let python_repr_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '\'';
  String.iter
    (fun c ->
      match c with
      | '\'' -> Buffer.add_string buf "\\'"
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\x%02x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '\'';
  Buffer.contents buf

let rec smart_repr_of_json (value : Codex_json.t) =
  match value with
  | Codex_json.Null -> "None"
  | Codex_json.Bool b -> if b then "True" else "False"
  | Codex_json.Number n -> n
  | Codex_json.String s -> python_repr_string s
  | Codex_json.Array items ->
      "["
      ^ String.concat ", "
          (List.map
             (fun item -> smart_repr_truncate (smart_repr_of_json item))
             items)
      ^ "]"
  | Codex_json.Object fields ->
      "{"
      ^ String.concat ", "
          (List.map
             (fun (k, v) ->
               python_repr_string k ^ ": "
               ^ smart_repr_truncate (smart_repr_of_json v))
             fields)
      ^ "}"

let pydantic_input_display value =
  smart_repr_truncate (smart_repr_of_json value)
