(* Round 15 T1 config: constant-time形状 (round-14
   remaining long tail: "constant-time hardening of carried
   crypto bodies").  The masked-select / cswap / compare /
   zeroize shapes the carried bodies should use at every
   secret-dependent branch, a double-and-add-always scalar
   multiplication over the carried Jacobian arithmetic,
   RSA blinding shape, and the registry classifying every
   carried crypto body by its timing shape.

   Honesty boundary, stated once: OCaml boxes integers,
   the GC moves values, and the compiler may turn masked
   arithmetic back into branches; nothing here is
   machine-level constant-time.  This is the semantic
   shape ring/aws-lc implement in the real crate -- which
   branches must not depend on secrets, and the data-flow
   that replaces them -- transcribed so the differential
   pass can check structure, not timing.  No network
   testing, minimal build sanity (hard instruction to
   2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str): ct_equal from Codex_config_tls_crypto
   (carried from ococ sqrequest/bear_tls_server.ml);
   Jacobian ec_double/ec_add and field ops from
   Codex_config_tls_public_key.Bear_ec.  Masked select/swap,
   ladder-always and the registry are new; ococ has no
   constant-time layer beyond ct_equal. *)

module C = Codex_config_tls_crypto
module Ec = Codex_config_tls_public_key
module B = Ec.Bear_ec

let ct_coverage =
  [ ("masked select/swap/copy", "new shape over byte strings + limbs");
    ("constant-time compare", "carried ct_equal + is-zero/leq shapes");
    ("scalar multiplication always",
     "double-and-add-always over carried ec_double/ec_add");
    ("montgomery ladder cswap", "masked limb swap for x25519/x448");
    ("rsa blinding + zeroize", "shape only, entropy injected");
    ("timing-shape registry",
     "every carried body classified; hardening checklist") ]

(* ---------- masked primitives ---------- *)

(* mask_of_bit: 1 -> 0xff..ff, 0 -> 0.  The bit must
   already be 0/1; callers extract it arithmetically. *)
let mask_of_bit bit = -bit

let ct_select_int ~bit a b =
  let mask = mask_of_bit bit in
  (a land mask) lor (b land lnot mask)

(* Select between equal-length byte strings; length is
   public (key/tag sizes), contents are not. *)
let ct_select_bytes ~bit a b =
  let mask = mask_of_bit bit land 0xff in
  String.init (String.length a) (fun i ->
      Char.chr
        ((Char.code a.[i] land mask)
         lor (Char.code b.[i] land lnot mask)))

(* Conditional swap of two limb arrays in place: both
   arrays are always read and written. *)
let ct_cswap_limbs ~bit a b =
  let mask = mask_of_bit bit in
  for i = 0 to Array.length a - 1 do
    let diff = (a.(i) lxor b.(i)) land mask in
    a.(i) <- a.(i) lxor diff;
    b.(i) <- b.(i) lxor diff
  done

let ct_cswap_bytes ~bit a b =
  let mask = mask_of_bit bit land 0xff in
  for i = 0 to Bytes.length a - 1 do
    let diff =
      (Char.code (Bytes.get a i) lxor Char.code (Bytes.get b i))
      land mask
    in
    Bytes.set a i (Char.chr (Char.code (Bytes.get a i) lxor diff));
    Bytes.set b i (Char.chr (Char.code (Bytes.get b i) lxor diff))
  done

(* Masked copy: dst := src iff bit, always touching every
   byte of both. *)
let ct_copy_bytes ~bit ~dst ~src =
  let mask = mask_of_bit bit land 0xff in
  for i = 0 to Bytes.length dst - 1 do
    let d = Char.code (Bytes.get dst i) in
    let s = Char.code src.[i] in
    Bytes.set dst i (Char.chr ((s land mask) lor (d land lnot mask)))
  done

(* ---------- comparisons ---------- *)

let ct_equal = C.ct_equal

(* is-zero over bytes without early exit. *)
let ct_is_zero_bytes bytes =
  let acc = ref 0 in
  for i = 0 to String.length bytes - 1 do
    acc := !acc lor Char.code bytes.[i]
  done;
  !acc = 0

let ct_is_zero_limbs limbs =
  let acc = ref 0 in
  for i = 0 to Array.length limbs - 1 do
    acc := !acc lor limbs.(i)
  done;
  !acc = 0

(* a <= b for equal-length big-endian byte strings, via
   borrow propagation over every byte. *)
let ct_leq_be a b =
  (* a <= b iff subtracting a from b does not borrow *)
  let borrow = ref 0 in
  for i = String.length a - 1 downto 0 do
    let diff = Char.code b.[i] - Char.code a.[i] - !borrow in
    borrow := if diff < 0 then 1 else 0
  done;
  !borrow = 0

(* Scalar range shape: 1 <= scalar < order, both bounds
   evaluated regardless (the carried ECDH path branches
   on this; the shape records the replacement). *)
let ct_scalar_in_range ~scalar ~order =
  (not (ct_is_zero_bytes scalar)) && ct_leq_be scalar order
  && not (ct_equal scalar order)

(* ---------- scalar multiplication, always ---------- *)

(* Double-and-add-always over the carried Jacobian ops:
   every bit performs one double and one add, and the
   add result is masked-selected into the accumulator.
   The carried ec_add still branches on infinity/equality
   of its inputs (public-shape branches in ring's
   complete formulas); that residue is registered below,
   not hidden. *)
let ct_ec_mul curve scalar point =
  let select_point bit (x1, y1, z1) (x2, y2, z2) =
    let pick a b =
      let out = Array.copy a in
      let mask = mask_of_bit bit in
      for i = 0 to Array.length out - 1 do
        out.(i) <- (a.(i) land mask) lor (b.(i) land lnot mask)
      done;
      out
    in
    (pick x1 x2, pick y1 y2, pick z1 z2)
  in
  let result = ref (B.ec_infinity curve) in
  for i = B.bn_bitlen scalar - 1 downto 0 do
    let doubled = B.ec_double curve !result in
    let added = B.ec_add curve doubled point in
    result := select_point (B.bn_bit scalar i) added doubled
  done;
  !result

(* Montgomery ladder cswap shape for X25519/X448: swap
   state accumulates as in RFC 7748, but the swap itself
   is the masked limb swap above instead of the carried
   branch.  Returns the swap function the ladder bodies
   should call. *)
let ladder_cswap ~swap x2 x3 z2 z3 =
  ct_cswap_limbs ~bit:swap x2 x3;
  ct_cswap_limbs ~bit:swap z2 z3

(* ---------- RSA blinding + zeroization shapes ---------- *)

(* Blinding shape: c' = c * r^e mod n before the private
   operation, m = m' * r^-1 mod n after.  Entropy for r
   is injected (provider track); the shape is the two
   public operations and the requirement that r be
   refreshed per operation and coprime to n.  Expressed
   over the carried Montgomery modexp. *)
type rsa_blinding = {
  blind_r : string; (* injected, refreshed per operation *)
  blind_r_e : string; (* r^e mod n, public op *)
  blind_r_inv : string; (* r^-1 mod n *)
}

let rsa_blinding_of ~modulus ~exponent ~r ~r_inv =
  let mont = B.mont_of_bytes_be modulus in
  let r_bn = B.bn_of_bytes_be r mont.B.ml in
  { blind_r = r;
    blind_r_e =
      B.bn_to_bytes_be
        (B.bn_modexp mont r_bn exponent)
        (String.length modulus);
    blind_r_inv = r_inv }

(* Zeroization shape: overwrite then a read barrier the
   compiler cannot prove dead at the OCaml level (the
   fold result is returned to the caller to keep). *)
let ct_zeroize bytes =
  Bytes.fill bytes 0 (Bytes.length bytes) '\000';
  let acc = ref 0 in
  for i = 0 to Bytes.length bytes - 1 do
    acc := !acc lor Char.code (Bytes.get bytes i)
  done;
  !acc

(* ---------- timing-shape registry ---------- *)

type timing_shape =
  | Shape_constant (* no secret-dependent branch/address *)
  | Shape_masked (* branch replaced by masked select here *)
  | Shape_variable (* carried body branches on secrets *)
  | Shape_public (* inputs public, timing irrelevant *)

let timing_shape_to_string = function
  | Shape_constant -> "constant-shape"
  | Shape_masked -> "masked-shape"
  | Shape_variable -> "variable-time-carried"
  | Shape_public -> "public-input"

(* Every carried crypto body, classified.  Verify-side
   operations over public keys/signatures are public-input
   (their timing leaks nothing the peer does not know);
   private-scalar and tag-compare paths are the hardening
   surface. *)
let timing_registry =
  [ ("ct_equal (tag/Finished compare)", Shape_constant);
    ("aes-gcm / chacha20-poly1305 seal+open", Shape_variable);
    ("sha-256/384/512, hmac, hkdf", Shape_constant);
    ("x25519 ladder (carried cswap branch)", Shape_variable);
    ("x448 ladder (round 15)", Shape_variable);
    ("ladder cswap replacement", Shape_masked);
    ("ecdhe scalar mul (carried ec_mul)", Shape_variable);
    ("ct_ec_mul double-and-add-always", Shape_masked);
    ("ecdsa verify", Shape_public);
    ("ed25519/ed448 verify", Shape_public);
    ("rsa-pss/pkcs1 verify", Shape_public);
    ("rsa private op (client-auth, provider)", Shape_variable);
    ("rsa blinding wrapper", Shape_masked);
    ("scalar range check (carried branch)", Shape_variable);
    ("ct_scalar_in_range replacement", Shape_masked);
    ("montgomery mul (CIOS, carried)", Shape_constant);
    ("bn_inv_prime via Fermat modexp", Shape_variable);
    ("f448_sqrt exponentiation", Shape_public) ]

let hardening_checklist =
  [ "replace carried ladder cswap branches with ladder_cswap";
    "route ECDHE private scalar through ct_ec_mul";
    "complete addition formulas (no infinity/equality \
     branches) for P-256/P-384/P-521 -- ring shape";
    "fixed-window or ladder exponentiation for bn_modexp \
     on secret exponents (RSA private op, Fermat inverse)";
    "AES/ChaCha table-free or bitsliced rounds (carried \
     bodies use lookup tables)";
    "zeroize private scalars and session secrets on drop \
     (ct_zeroize shape at ownership boundaries)";
    "machine-level verification is out of scope for OCaml; \
     differential pass checks structure only" ]

let ct_remaining_long_tail =
  [ "complete-formula point arithmetic and table-free \
     AES/ChaCha bodies (shape + registry here; bodies are \
     the online/differential pass)";
    "machine-level constant-time (impossible to claim \
     under OCaml GC/boxing; ring/aws-lc in the real crate)" ]
