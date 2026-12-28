(* Arbitrary-precision signed integers for the Starlark
   evaluator (fix round 14 / pass 15, tools partition).

   starlark 0.14 integers are arbitrary precision
   (num-bigint under the hood); rounds 13-14 kept i64
   and registered the overflow wrap as a residual
   (9223372036854775807 + 1 wrapped negative, oracle
   differential 2026-12-24).  This module is the 1:1
   replacement value type: sign + base-1e9 magnitude
   limbs, exact add/sub/mul, truncating divmod (the
   runtime layers floor semantics on top, as the crate
   does), two's-complement bit operations over the
   infinite sign extension, arithmetic shifts, radix
   parse/render, exact float conversion and exact
   int/float comparison.

   ococ overlap: none (ococ has no bigint); registered
   in the verdict file. *)

type t = { sign : int; limbs : int array }
(* sign in -1/0/1; limbs little-endian base 1e9, no
   trailing zero limbs; zero is sign 0, limbs [||] *)

let base = 1_000_000_000

let zero = { sign = 0; limbs = [||] }
let one = { sign = 1; limbs = [| 1 |] }

let normalize sign limbs =
  let n = ref (Array.length limbs) in
  while !n > 0 && limbs.(!n - 1) = 0 do
    decr n
  done;
  if !n = 0 then zero
  else
    {
      sign = (if sign < 0 then -1 else 1);
      limbs = Array.sub limbs 0 !n;
    }

let is_zero x = x.sign = 0
let sign x = x.sign
let neg x = { x with sign = -x.sign }
let abs x = if x.sign < 0 then neg x else x

let of_int value =
  if value = 0 then zero
  else
    let sign = if value < 0 then -1 else 1 in
    let rec go v acc =
      if v = 0 then acc else go (v / base) ((v mod base) :: acc)
    in
    normalize sign
      (Array.of_list (List.rev (go (Stdlib.abs value) [])))

let of_int64 value =
  if value = 0L then zero
  else
    let sign = if value < 0L then -1 else 1 in
    let magnitude =
      if value = Int64.min_int then Int64.succ Int64.max_int
      else Int64.abs value
    in
    let rec go v acc =
      if v = 0L then acc
      else
        go
          (Int64.div v (Int64.of_int base))
          (Int64.to_int (Int64.rem v (Int64.of_int base)) :: acc)
    in
    normalize sign (Array.of_list (List.rev (go magnitude [])))

let compare_abs a b =
  let la = Array.length a.limbs in
  let lb = Array.length b.limbs in
  if la <> lb then compare la lb
  else
    let rec go i =
      if i < 0 then 0
      else if a.limbs.(i) <> b.limbs.(i) then
        compare a.limbs.(i) b.limbs.(i)
      else go (i - 1)
    in
    go (la - 1)

let compare a b =
  if a.sign <> b.sign then compare a.sign b.sign
  else if a.sign = 0 then 0
  else a.sign * compare_abs a b

let equal a b = compare a b = 0

let add_abs a b =
  let la = Array.length a.limbs in
  let lb = Array.length b.limbs in
  let n = max la lb in
  let out = Array.make (n + 1) 0 in
  let carry = ref 0 in
  for i = 0 to n - 1 do
    let sum =
      (if i < la then a.limbs.(i) else 0)
      + (if i < lb then b.limbs.(i) else 0)
      + !carry
    in
    out.(i) <- sum mod base;
    carry := sum / base
  done;
  out.(n) <- !carry;
  normalize 1 out

(* requires |a| >= |b| *)
let sub_abs a b =
  let la = Array.length a.limbs in
  let lb = Array.length b.limbs in
  let out = Array.make la 0 in
  let borrow = ref 0 in
  for i = 0 to la - 1 do
    let diff =
      a.limbs.(i) - (if i < lb then b.limbs.(i) else 0) - !borrow
    in
    if diff < 0 then begin
      out.(i) <- diff + base;
      borrow := 1
    end
    else begin
      out.(i) <- diff;
      borrow := 0
    end
  done;
  normalize 1 out

let add a b =
  if a.sign = 0 then b
  else if b.sign = 0 then a
  else if a.sign = b.sign then
    let sum = add_abs a b in
    { sum with sign = a.sign }
  else
    match compare_abs a b with
    | 0 -> zero
    | c when c > 0 ->
        let diff = sub_abs a b in
        if is_zero diff then diff else { diff with sign = a.sign }
    | _ ->
        let diff = sub_abs b a in
        if is_zero diff then diff else { diff with sign = b.sign }

let sub a b = add a (neg b)

let mul_small_abs a factor =
  if factor = 0 || is_zero a then zero
  else
    let n = Array.length a.limbs in
    let out = Array.make (n + 1) 0 in
    let carry = ref 0L in
    for i = 0 to n - 1 do
      let cur =
        Int64.add
          (Int64.mul (Int64.of_int a.limbs.(i)) (Int64.of_int factor))
          !carry
      in
      out.(i) <- Int64.to_int (Int64.rem cur (Int64.of_int base));
      carry := Int64.div cur (Int64.of_int base)
    done;
    out.(n) <- Int64.to_int !carry;
    normalize 1 out

let mul a b =
  if is_zero a || is_zero b then zero
  else
    let la = Array.length a.limbs in
    let lb = Array.length b.limbs in
    let out = Array.make (la + lb) 0 in
    for i = 0 to la - 1 do
      let carry = ref 0L in
      for j = 0 to lb - 1 do
        let cur =
          Int64.add
            (Int64.of_int out.(i + j))
            (Int64.add
               (Int64.mul (Int64.of_int a.limbs.(i))
                  (Int64.of_int b.limbs.(j)))
               !carry)
        in
        out.(i + j) <-
          Int64.to_int (Int64.rem cur (Int64.of_int base));
        carry := Int64.div cur (Int64.of_int base)
      done;
      out.(i + lb) <-
        out.(i + lb) + Int64.to_int !carry
    done;
    normalize (a.sign * b.sign) out

(* divide magnitude by a small positive int *)
let divmod_small_abs a divisor =
  let n = Array.length a.limbs in
  let out = Array.make n 0 in
  let rem = ref 0L in
  for i = n - 1 downto 0 do
    let cur =
      Int64.add
        (Int64.mul !rem (Int64.of_int base))
        (Int64.of_int a.limbs.(i))
    in
    out.(i) <- Int64.to_int (Int64.div cur (Int64.of_int divisor));
    rem := Int64.rem cur (Int64.of_int divisor)
  done;
  (normalize 1 out, Int64.to_int !rem)

(* truncating divmod, as num-bigint: quotient truncates
   toward zero, remainder takes the dividend's sign.
   Caller guarantees b <> 0. *)
let divmod a b =
  if is_zero a then (zero, zero)
  else if compare_abs a b < 0 then (zero, a)
  else if Array.length b.limbs = 1 then
    let q, r = divmod_small_abs a b.limbs.(0) in
    let q = if is_zero q then q else { q with sign = a.sign * b.sign } in
    let r =
      if r = 0 then zero else { sign = a.sign; limbs = [| r |] }
    in
    (q, r)
  else begin
    (* long division in base 1e9: each quotient limb by
       binary search against mul_small_abs *)
    let la = Array.length a.limbs in
    let lb = Array.length b.limbs in
    let quotient = Array.make (la - lb + 1) 0 in
    let remainder = ref (abs a) in
    let divisor = abs b in
    for shift = la - lb downto 0 do
      let shifted =
        if is_zero divisor then zero
        else
          normalize 1
            (Array.init (lb + shift) (fun i ->
                 if i < shift then 0 else divisor.limbs.(i - shift)))
      in
      let lo = ref 0 in
      let hi = ref (base - 1) in
      while !lo < !hi do
        let mid = (!lo + !hi + 1) / 2 in
        let product = mul_small_abs shifted mid in
        if compare_abs product !remainder <= 0 then lo := mid
        else hi := mid - 1
      done;
      quotient.(shift) <- !lo;
      if !lo > 0 then
        remainder := sub_abs !remainder (mul_small_abs shifted !lo)
    done;
    let q = normalize (a.sign * b.sign) quotient in
    let r =
      if is_zero !remainder then zero
      else { !remainder with sign = a.sign }
    in
    (q, r)
  end

let div a b = fst (divmod a b)
let rem a b = snd (divmod a b)

(* floor divmod (Python/Starlark // and %) *)
let floor_divmod a b =
  let q, r = divmod a b in
  if (not (is_zero r)) && r.sign <> b.sign then
    (sub q one, add r b)
  else (q, r)

(* ---- radix parse / render ---- *)

let digit_value c =
  if c >= '0' && c <= '9' then Char.code c - 48
  else if c >= 'a' && c <= 'z' then Char.code c - 87
  else if c >= 'A' && c <= 'Z' then Char.code c - 55
  else 99

(* unsigned digits in [radix]; None on empty/invalid *)
let of_digits_radix ~radix digits =
  if digits = "" then None
  else
    let acc = ref zero in
    let ok = ref true in
    String.iter
      (fun c ->
        let digit = digit_value c in
        if digit >= radix then ok := false
        else
          acc :=
            add (mul_small_abs !acc radix) (of_int digit))
      digits;
    if !ok then Some !acc else None

let to_string a =
  if is_zero a then "0"
  else
    let n = Array.length a.limbs in
    let buf = Buffer.create (n * 9 + 1) in
    if a.sign < 0 then Buffer.add_char buf '-';
    Buffer.add_string buf (string_of_int a.limbs.(n - 1));
    for i = n - 2 downto 0 do
      Printf.bprintf buf "%09d" a.limbs.(i)
    done;
    Buffer.contents buf

let digit_char digit =
  if digit < 10 then Char.chr (48 + digit)
  else Char.chr (87 + digit)

(* magnitude rendered in [radix] (2/8/16 for format
   specs), lowercase digits, no sign *)
let to_string_radix_abs ~radix a =
  if is_zero a then "0"
  else
    let digits = ref [] in
    let current = ref (abs a) in
    while not (is_zero !current) do
      let q, r = divmod_small_abs !current radix in
      digits := digit_char r :: !digits;
      current := q
    done;
    String.of_seq (List.to_seq !digits)

(* ---- bounded conversions ---- *)

let to_int64_opt a =
  let limit =
    if a.sign < 0 then "9223372036854775808"
    else "9223372036854775807"
  in
  let text = to_string (abs a) in
  if
    String.length text > String.length limit
    || (String.length text = String.length limit && text > limit)
  then None
  else
    match Int64.of_string_opt (to_string a) with
    | Some value -> Some value
    | None ->
        (* -9223372036854775808 parses, so this is only
           the defensive path *)
        if a.sign < 0 then Some Int64.min_int else None

let fits_i32 a =
  compare a (of_int 2147483647) <= 0
  && compare a (of_int (-2147483648)) >= 0

let to_int_opt a =
  match to_int64_opt a with
  | Some value
    when value >= Int64.of_int min_int
         && value <= Int64.of_int max_int ->
      Some (Int64.to_int value)
  | _ -> None

(* i32 truncation for hash: value mod 2^32 *)
let to_int32_trunc a =
  let modulus = 4294967296L in
  let acc = ref 0L in
  for i = Array.length a.limbs - 1 downto 0 do
    acc :=
      Int64.rem
        (Int64.add
           (Int64.mul !acc (Int64.of_int base))
           (Int64.of_int a.limbs.(i)))
        modulus
  done;
  let value = if a.sign < 0 then Int64.neg !acc else !acc in
  Int64.to_int32 value

(* ---- float conversion / comparison ---- *)

(* correctly rounded via the exact decimal string *)
let to_float a = float_of_string (to_string a)

(* exact integer value of a finite float, truncated
   toward zero (int(f) in the crate) *)
let of_float_trunc f =
  if Float.is_nan f || Float.is_infinite f then None
  else
    let text = Printf.sprintf "%.0f" (Float.trunc f) in
    let sign, digits =
      if String.starts_with ~prefix:"-" text then
        (-1, String.sub text 1 (String.length text - 1))
      else (1, text)
    in
    match of_digits_radix ~radix:10 digits with
    | Some value ->
        Some (if sign < 0 then neg value else value)
    | None -> None

(* exact comparison against a float; None for NaN *)
let compare_float a f =
  if Float.is_nan f then None
  else if Float.is_infinite f then Some (if f > 0.0 then -1 else 1)
  else if Float.is_integer f then
    match of_float_trunc f with
    | Some other -> Some (compare a other)
    | None -> None
  else
    match of_float_trunc (Float.floor f) with
    | Some floor_value ->
        (* a <= floor(f) < f, or a >= floor(f)+1 > f *)
        Some (if compare a floor_value <= 0 then -1 else 1)
    | None -> None

let equal_float a f =
  Float.is_integer f
  &&
  match of_float_trunc f with
  | Some other -> equal a other
  | None -> false

(* ---- bit operations (infinite two's complement) ---- *)

(* little-endian bits of the magnitude *)
let magnitude_bits a =
  let bits = ref [] in
  let current = ref (abs a) in
  while not (is_zero !current) do
    let q, r = divmod_small_abs !current 2 in
    bits := (r = 1) :: !bits;
    current := q
  done;
  Array.of_list (List.rev !bits)

let of_magnitude_bits bits =
  let acc = ref zero in
  for i = Array.length bits - 1 downto 0 do
    acc := mul_small_abs !acc 2;
    if bits.(i) then acc := add !acc one
  done;
  !acc

(* two's-complement bit accessor (sign-extended) *)
let bit_accessor a =
  if a.sign >= 0 then
    let bits = magnitude_bits a in
    fun i -> i < Array.length bits && bits.(i)
  else begin
    (* negative: bits of (~|a| + 1) are the complement
       of |a|-1's bits *)
    let bits = magnitude_bits (sub (abs a) one) in
    fun i -> not (i < Array.length bits && bits.(i))
  end

let bit_length_hint a =
  Array.length (magnitude_bits a) + 2

let of_twos_complement bits sign_bit =
  if not sign_bit then of_magnitude_bits bits
  else begin
    (* value = -(~bits + 1) over the represented width *)
    let inverted = Array.map not bits in
    neg (add (of_magnitude_bits inverted) one)
  end

let bit_op op a b =
  let width = max (bit_length_hint a) (bit_length_hint b) in
  let abit = bit_accessor a in
  let bbit = bit_accessor b in
  let out = Array.init width (fun i -> op (abit i) (bbit i)) in
  let sign_bit = op (a.sign < 0) (b.sign < 0) in
  of_twos_complement out sign_bit

let logand a b = bit_op ( && ) a b
let logor a b = bit_op ( || ) a b
let logxor a b = bit_op ( <> ) a b
let lognot a = sub (neg a) one

let shift_left a count =
  if is_zero a || count = 0 then a
  else begin
    let bits = magnitude_bits a in
    let out = Array.make (Array.length bits + count) false in
    Array.blit bits 0 out count (Array.length bits);
    let magnitude = of_magnitude_bits out in
    if a.sign < 0 then neg magnitude else magnitude
  end

(* arithmetic shift right: floor division by 2^count *)
let shift_right a count =
  if is_zero a || count = 0 then a
  else if count > Array.length (magnitude_bits a) + 1 then
    if a.sign < 0 then neg one else zero
  else
    let divisor = shift_left one count in
    fst (floor_divmod a divisor)
