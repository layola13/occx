(* Constant-time crypto semantics, provider side.

   Upstream (openai/codex 52baeae) delegates constant-time work
   to the crates under its crypto: websocket-auth compares the
   capability-token SHA-256 with constant_time_eq_32
   (websocket-auth/src/lib.rs authorize_upgrade), ed25519-dalek
   verifies with a cofactored equation whose scalar/point
   comparisons do not branch on secret data, x25519-dalek runs
   the Montgomery ladder with conditional swaps, curve25519
   field arithmetic selects/negates conditionally, and the
   sealed-box / age / agent-identity paths compare MACs and
   wipe key material (zeroize) on drop. This module transcribes
   those semantics as branchless-mask primitives over OCaml
   ints/bytes so the provider cores can be expressed without
   secret-dependent branches, early exits, or table indices.

   Honest boundary (same caveat as ococ, now narrowed): OCaml
   gives no machine-level constant-time guarantee -- the
   compiler and GC may still introduce timing variation, and
   bignum limb counts are public-shape only. What is removed
   here is every algorithmic leak the previous cores had:
   early-exit byte compares, secret-indexed branches in
   conditional select/swap/negate, and comparison loops that
   stop at the first differing limb. Length itself is public,
   exactly as in constant_time_eq: unequal lengths are unequal
   without touching contents. *)

(* ---------- masks ---------- *)

(* All-ones mask when [bit] is 1, zero when 0. [bit] must be
   0 or 1; every producer below guarantees that. *)
let mask_of_bit bit = -bit

(* 1 when [x] is zero, 0 otherwise, for every OCaml int:
   x lor -x has the sign bit (bit 62) set iff x <> 0, so
   the logical shift extracts exactly the nonzero bit.
   (Round 63 widened this from a 31-bit mask, which aliased
   values at and above 2^31 to zero.) *)
let is_zero_bit x = 1 - (((x lor -x) lsr 62) land 1)

let is_nonzero_bit x = 1 - is_zero_bit x

(* 1 when [a < b] for a, b in [0, 2^62): the sign bit of
   a - b is exactly the borrow in that range. *)
let lt_bit a b =
  let diff = a - b in
  (diff lsr 62) land 1

let eq_bit a b = is_zero_bit (a lxor b)

(* Conditional select: [bit] 1 picks [a], 0 picks [b]. No
   branch on [bit]; both operands are always evaluated by the
   caller, as in subtle::ConditionallySelectable. *)
let select_int ~bit a b =
  let mask = mask_of_bit bit in
  b lxor (mask land (a lxor b))

let select_bool ~bit a b =
  select_int ~bit (if a then 1 else 0) (if b then 1 else 0) = 1

(* Conditional swap of a pair, the ladder primitive
   (x25519-dalek cswap): swap = 1 exchanges, 0 keeps. *)
let cswap_int ~bit a b =
  let mask = mask_of_bit bit in
  let delta = mask land (a lxor b) in
  (a lxor delta, b lxor delta)

let cswap_bytes ~bit a b =
  (* subtle cswap is over equal-length arrays; unequal
     lengths are a programming error, not a partial swap *)
  if String.length a <> String.length b then
    invalid_arg "cswap_bytes: unequal lengths";
  let mask = mask_of_bit bit land 0xff in
  let len = String.length a in
  let ba = Bytes.of_string a and bb = Bytes.of_string b in
  for i = 0 to len - 1 do
    let delta =
      mask land (Char.code (Bytes.get ba i) lxor Char.code (Bytes.get bb i))
    in
    Bytes.set ba i (Char.chr (Char.code (Bytes.get ba i) lxor delta));
    Bytes.set bb i (Char.chr (Char.code (Bytes.get bb i) lxor delta))
  done;
  (Bytes.to_string ba, Bytes.to_string bb)

(* ---------- byte-string equality ---------- *)

(* constant_time_eq: length is public; contents are folded
   whole, never early-exit. Returns the bit so callers can
   keep composing without branching, and the bool form for
   the final accept/reject decision (the one branch upstream
   also takes). *)
let eq_bytes_bit a b =
  if String.length a <> String.length b then 0
  else begin
    let acc = ref 0 in
    for i = 0 to String.length a - 1 do
      acc := !acc lor (Char.code a.[i] lxor Char.code b.[i])
    done;
    is_zero_bit !acc
  end

let eq_bytes a b = eq_bytes_bit a b = 1

(* constant_time_eq_32: the fixed 32-byte form websocket-auth
   uses for the capability-token digest. A wrong length is a
   programming error upstream (the type is [u8; 32]); here it
   is simply unequal, contents untouched. *)
let eq_32 a b =
  if String.length a <> 32 || String.length b <> 32 then false
  else eq_bytes a b

(* Capability-token authorization (websocket-auth
   authorize_upgrade, CapabilityToken arm): hash the presented
   token, compare digests in constant time, one wording for
   every failure so the response does not oracle which part
   mismatched. SHA-256 itself is Codex_encoding_utilities's; the caller
   supplies the digest so this module stays dependency-free. *)
let capability_token_authorized ~expected_sha256 ~presented_sha256 =
  eq_32 expected_sha256 presented_sha256

let capability_token_error = "invalid websocket bearer token"

(* MAC / tag verification (sealed box Poly1305 tag, age MAC,
   HMAC in signed bearer tokens): same fold, tag length
   public. *)
let mac_verify ~expected ~presented = eq_bytes expected presented

(* ---------- limb-array comparisons ---------- *)

(* Field/bignum limb arrays (Codex_crypto25519 fe = 16x16-bit,
   bn = 30-bit limbs): compare every limb, most-significant
   difference wins, no early exit. Returns -1/0/1 encoded as
   (lt_bit, eq_bit) so callers need not branch to compose;
   [compare_limbs] is the final-decision form. Limb values
   must fit 30 bits, which both cores guarantee. *)
let compare_limbs_bits a b =
  let len = max (Array.length a) (Array.length b) in
  let lt = ref 0 and gt = ref 0 in
  for i = len - 1 downto 0 do
    let av = if i < Array.length a then a.(i) else 0 in
    let bv = if i < Array.length b then b.(i) else 0 in
    (* Only the most significant differing limb decides: once
       lt/gt is set, lower limbs are masked out. *)
    let undecided = is_zero_bit (!lt lor !gt) in
    lt := !lt lor (undecided land lt_bit av bv);
    gt := !gt lor (undecided land lt_bit bv av)
  done;
  (!lt, is_zero_bit (!lt lor !gt))

let compare_limbs a b =
  let lt, eq = compare_limbs_bits a b in
  if eq = 1 then 0 else if lt = 1 then -1 else 1

let limbs_equal a b = snd (compare_limbs_bits a b) = 1
let limbs_lt a b = fst (compare_limbs_bits a b) = 1
let limbs_is_zero a =
  let acc = ref 0 in
  Array.iter (fun limb -> acc := !acc lor limb) a;
  is_zero_bit !acc = 1

(* Conditional select / negate over limb arrays: the fe
   conditional-negate and point-select shapes. Inputs are not
   mutated; the result is fresh, so secret operands can be
   wiped by the caller afterwards. *)
let select_limbs ~bit a b =
  let len = max (Array.length a) (Array.length b) in
  Array.init len (fun i ->
      let av = if i < Array.length a then a.(i) else 0 in
      let bv = if i < Array.length b then b.(i) else 0 in
      select_int ~bit av bv)

let cswap_limbs ~bit a b =
  (select_limbs ~bit b a, select_limbs ~bit a b)

(* Conditional negate modulo p given the already-computed
   negation: select between x and -x without branching on the
   sign bit (Ed25519 point recovery / X25519 ladder output
   conditioning). *)
let conditional_negate_limbs ~bit x neg_x = select_limbs ~bit neg_x x

(* ---------- scalar / ladder semantics ---------- *)

(* Montgomery ladder step bookkeeping (RFC 7748): the swap
   bit is the XOR of consecutive scalar bits, applied before
   and after the differential addition; the final swap uses
   the last bit. Transcribed as the bit schedule so the
   ladder in Codex_crypto25519 can be driven without a
   secret-dependent branch per bit. Bits are consumed from
   the clamped scalar exactly as x25519 does. *)
let ladder_swap_bits scalar =
  if String.length scalar <> 32 then
    invalid_arg "ladder_swap_bits: scalar must be 32 bytes";
  (* scalar: 32 bytes little-endian, already clamped *)
  let bit t =
    (Char.code scalar.[t / 8] lsr (t mod 8)) land 1
  in
  let swaps = Array.make 256 0 in
  let prev = ref 0 in
  for t = 254 downto 0 do
    let k_t = bit t in
    swaps.(t) <- !prev lxor k_t;
    prev := k_t
  done;
  (swaps, !prev)

(* Clamp is public-shape: fixed masks, no secret branch. *)
let clamp_scalar scalar =
  if String.length scalar <> 32 then
    invalid_arg "clamp_scalar: scalar must be 32 bytes";
  let b = Bytes.of_string scalar in
  Bytes.set b 0 (Char.chr (Char.code (Bytes.get b 0) land 248));
  Bytes.set b 31
    (Char.chr ((Char.code (Bytes.get b 31) land 127) lor 64));
  Bytes.to_string b

(* Ed25519 verification equation check: [S]B = R + [k]A is
   decided by comparing encoded points; the compare is the
   constant-time fold, and the S < L range check is the limb
   compare, so neither leaks where a forged signature first
   diverges. *)
let ed25519_equation_holds ~lhs_encoded ~rhs_encoded =
  eq_bytes lhs_encoded rhs_encoded

let scalar_below_order ~scalar_limbs ~order_limbs =
  limbs_lt scalar_limbs order_limbs

(* ---------- secret hygiene ---------- *)

(* zeroize: overwrite in place. OCaml strings are immutable
   and may have been copied by the GC, so this is best-effort
   for Bytes buffers the caller owns -- the same contract
   upstream documents for its own wipes of stack copies.
   The volatile-style read-back keeps the stores from being
   dead-code eliminated in spirit; OCaml does not eliminate
   them in practice. *)
let zeroize_bytes buf =
  for i = 0 to Bytes.length buf - 1 do
    Bytes.set buf i '\x00'
  done;
  if Bytes.length buf > 0 then ignore (Bytes.get buf 0)

let zeroize_limbs limbs = Array.fill limbs 0 (Array.length limbs) 0

(* Redacted debug for secret-bearing values: presence and
   length only, mirroring upstream Debug impls that print
   "[REDACTED]" / finish_non_exhaustive. *)
let secret_debug name value =
  Printf.sprintf "%s([REDACTED], %d bytes)" name (String.length value)

(* Constant-time table lookup for small public tables indexed
   by a secret byte (S-box shape): touch every entry, select
   by mask. Table size is public. *)
let ct_lookup table index =
  let acc = ref 0 in
  Array.iteri
    (fun i value ->
      acc := select_int ~bit:(eq_bit i index) value !acc)
    table;
  !acc

(* Accumulate-then-decide helper for multi-check verification
   (signature + MAC + expiry-shape): every check runs, the
   conjunction is one bit, so a failure position is not
   observable from control flow. *)
let all_bits bits =
  List.fold_left (fun acc bit -> acc land bit) 1 bits

let any_bit bits = List.fold_left (fun acc bit -> acc lor bit) 0 bits
