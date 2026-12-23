(* Round 16 T1 config: complete-formula point arithmetic
   + table-free AES/ChaCha bodies + ladder-always
   (round-15 remaining long tail: "complete-formula point
   arithmetic + table-free AES/ChaCha bodies and
   machine-level constant-time").  The bodies ring/aws-lc
   use so secret-dependent branches and table addresses
   disappear: Renes-Costello-Batina complete addition for
   the a=-3 prime curves (one formula for add, double,
   identity and inverses -- no infinity/equality branch),
   double-and-add-always over it with masked selection,
   Montgomery ladders whose cswap is the round-15 masked
   limb swap, Ed448 double-and-add-always over the
   already-complete Hisil formulas, and an AES whose
   S-box is computed arithmetically per byte (GF inverse
   by exponentiation + affine transform, no lookup table
   indexed by secret data).  ChaCha20 is ARX by
   construction; its quarter-round is re-expressed here
   to register that no table exists to remove.

   Honesty boundary, as round 15: OCaml boxes integers
   and the GC moves values, so this is the semantic
   shape, not a machine-level constant-time claim.  No
   network testing, minimal build sanity (hard
   instruction to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): field arithmetic
   and curve parameters from Codex_config_tls_public_key.Bear_ec
   (carried from ococ sqrequest/bear_tls_server.ml),
   masked select/cswap from Codex_config_constant_time, Ed448
   point ops from Codex_config_secp521_x448_ed448, AES round
   structure (ShiftRows/MixColumns layout) from
   Codex_config_tls_crypto with the S-box table replaced.
   ococ has no complete formulas or table-free AES. *)

module C = Codex_config_tls_crypto
module Ec = Codex_config_tls_public_key
module B = Ec.Bear_ec
module Ct = Codex_config_constant_time
module Ec448 = Codex_config_secp521_x448_ed448

let ct16_coverage =
  [ ("rcb complete addition",
     "Renes-Costello-Batina alg. 4, a=-3, b3=3b");
    ("ct scalar mul fixed-length",
     "double-and-add-always, masked select, full bit width");
    ("ladder-always x25519/x448",
     "masked cswap in the ladder body, not just registered");
    ("ed448 mul always",
     "Hisil complete formulas + masked point select");
    ("table-free aes",
     "arithmetic S-box, no secret-indexed table");
    ("chacha arx registration",
     "quarter-round re-expressed; no table by construction") ]

(* ---------- projective points and RCB addition ---------- *)

(* Projective (X, Y, Z), x = X/Z, y = Y/Z; identity is
   (0, 1, 0).  The carried Jacobian form is (X, Y, Z)
   with x = X/Z^2, y = Y/Z^3; conversions are explicit
   so callers do not mix the two. *)
type proj_point = B.bn * B.bn * B.bn

let proj_identity curve : proj_point =
  let m = curve.B.cp in
  (B.f_zero m, B.f_one m, B.f_zero m)

let proj_of_affine curve (x, y) : proj_point =
  (x, y, B.f_one curve.B.cp)

let proj_to_affine curve ((x, y, z) : proj_point) =
  if B.bn_is_zero z then None
  else begin
    let m = curve.B.cp in
    let z_inv = B.f_inv m z in
    Some (B.f_mul m x z_inv, B.f_mul m y z_inv)
  end

let proj_of_jacobian curve ((x, y, z) : B.ec_point) : proj_point =
  if B.bn_is_zero z then proj_identity curve
  else begin
    let m = curve.B.cp in
    let z_inv = B.f_inv m z in
    let z_inv2 = B.f_sqr m z_inv in
    ( B.f_mul m x z_inv2,
      B.f_mul m y (B.f_mul m z_inv2 z_inv),
      B.f_one m )
  end

(* Renes-Costello-Batina complete addition (algorithm 4
   of "Complete addition formulas for prime order
   elliptic curves"), specialised to a = -3 with
   b3 = 3b.  One straight-line formula: P+Q, P+P, P+id
   and P+(-P) all take the same path, which is the
   property the carried ec_add branches lacked. *)
let proj_add_complete curve ((x1, y1, z1) : proj_point)
    ((x2, y2, z2) : proj_point) : proj_point =
  let m = curve.B.cp in
  let add = B.f_add m and sub = B.f_sub m and mul = B.f_mul m in
  let b3 =
    let b = curve.B.cb in
    add (add b b) b
  in
  let t0 = mul x1 x2 in
  let t1 = mul y1 y2 in
  let t2 = mul z1 z2 in
  let t3 = add x1 y1 in
  let t4 = add x2 y2 in
  let t3 = sub (mul t3 t4) (add t0 t1) in
  let t4 = add x1 z1 in
  let t5 = add x2 z2 in
  let t4 = sub (mul t4 t5) (add t0 t2) in
  let t5 = add y1 z1 in
  let x3 = add y2 z2 in
  let t5 = sub (mul t5 x3) (add t1 t2) in
  (* a = -3: Z3 = b3*t2 + a*t4 = b3*t2 - 3*t4 *)
  let z3 = sub (mul b3 t2) (add (add t4 t4) t4) in
  let x3 = sub t1 z3 in
  let z3 = add t1 z3 in
  let y3 = mul x3 z3 in
  let t1 = add (add t0 t0) t0 in
  (* t2 = a*t2 = -3*t2 *)
  let t2 = sub (B.f_zero m) (add (add t2 t2) t2) in
  let t4 = mul b3 t4 in
  let t1 = add t1 t2 in
  let t2 = sub t0 t2 in
  (* t2 = a*t2 *)
  let t2 = sub (B.f_zero m) (add (add t2 t2) t2) in
  let t4 = add t4 t2 in
  let t0 = mul t1 t4 in
  let y3 = add y3 t0 in
  let t0 = mul t5 t4 in
  let x3 = sub (mul t3 x3) t0 in
  let t0 = mul t3 t1 in
  let z3 = add (mul t5 z3) t0 in
  (x3, y3, z3)

let proj_double_complete curve point =
  proj_add_complete curve point point

let proj_equal curve p q =
  match (proj_to_affine curve p, proj_to_affine curve q) with
  | None, None -> true
  | Some (x1, y1), Some (x2, y2) ->
      B.bn_cmp x1 x2 = 0 && B.bn_cmp y1 y2 = 0
  | _ -> false

(* Masked point select over limb arrays (round-15 shape,
   projective triple). *)
let ct_select_proj ~bit (x1, y1, z1) (x2, y2, z2) : proj_point =
  let pick a b =
    let out = Array.copy a in
    let mask = Ct.mask_of_bit bit in
    for i = 0 to Array.length out - 1 do
      out.(i) <- (a.(i) land mask) lor (b.(i) land lnot mask)
    done;
    out
  in
  (pick x1 x2, pick y1 y2, pick z1 z2)

(* Fixed-width double-and-add-always: the loop runs for
   exactly [bits] iterations regardless of the scalar's
   actual length (the carried ct_ec_mul stopped at the
   scalar's bit length, leaking it), every iteration
   performs one complete double and one complete add,
   and the add result is masked-selected. *)
let ct_proj_mul curve ~bits scalar point =
  let result = ref (proj_identity curve) in
  for i = bits - 1 downto 0 do
    let doubled = proj_double_complete curve !result in
    let added = proj_add_complete curve doubled point in
    result := ct_select_proj ~bit:(B.bn_bit scalar i) added doubled
  done;
  !result

(* ECDHE private-scalar path over the complete formulas:
   scalar is the big-endian private bytes, width is the
   curve size in bits. *)
let ct_ecdh_shared_secret curve ~private_scalar ~peer_affine =
  let scalar =
    B.bn_of_bytes_be private_scalar curve.B.cp.B.ml
  in
  let result =
    ct_proj_mul curve ~bits:(curve.B.cbytes * 8) scalar
      (proj_of_affine curve peer_affine)
  in
  match proj_to_affine curve result with
  | None -> None
  | Some (x, _) ->
      Some
        (B.bn_to_bytes_be (B.mont_from curve.B.cp x)
           curve.B.cbytes)

(* ---------- Montgomery ladder, masked cswap in-body ---------- *)

(* Generic RFC 7748 ladder over a Montgomery field, with
   the swap performed by Ct.ladder_cswap (masked limb
   swap, arrays mutated in place) instead of the carried
   branch.  [clamp] and [a24] and the bit width are the
   per-curve parameters; u-coordinate masking is the
   caller's, as in the carried bodies. *)
let ladder_always ~mont ~a24 ~bits ~scalar_bytes ~u_plain =
  let m = mont in
  let x1 = B.mont_to m u_plain in
  let x2 = ref (B.f_one m) and z2 = ref (B.f_zero m) in
  let x3 = ref x1 and z3 = ref (B.f_one m) in
  let swap = ref 0 in
  for t = bits - 1 downto 0 do
    let kt =
      (Char.code scalar_bytes.[t / 8] lsr (t mod 8)) land 1
    in
    swap := !swap lxor kt;
    Ct.ladder_cswap ~swap:!swap !x2 !x3 !z2 !z3;
    swap := kt;
    let a_ = B.f_add m !x2 !z2 in
    let aa = B.f_sqr m a_ in
    let b_ = B.f_sub m !x2 !z2 in
    let bb = B.f_sqr m b_ in
    let e = B.f_sub m aa bb in
    let c_ = B.f_add m !x3 !z3 in
    let d_ = B.f_sub m !x3 !z3 in
    let da = B.f_mul m d_ a_ in
    let cb = B.f_mul m c_ b_ in
    x3 := B.f_sqr m (B.f_add m da cb);
    z3 := B.f_mul m x1 (B.f_sqr m (B.f_sub m da cb));
    x2 := B.f_mul m aa bb;
    z2 := B.f_mul m e (B.f_add m aa (B.f_mul m a24 e))
  done;
  Ct.ladder_cswap ~swap:!swap !x2 !x3 !z2 !z3;
  B.f_mul m !x2 (B.f_inv m !z2)

let x25519_always ~scalar ~u =
  let m = Lazy.force B.p25519_mont in
  let kb = Bytes.of_string scalar in
  Bytes.set kb 0 (Char.chr (Char.code (Bytes.get kb 0) land 248));
  Bytes.set kb 31
    (Char.chr ((Char.code (Bytes.get kb 31) land 127) lor 64));
  let ub = Bytes.of_string u in
  Bytes.set ub 31 (Char.chr (Char.code (Bytes.get ub 31) land 127));
  let u_plain = B.bn_of_bytes_le (Bytes.to_string ub) m.B.ml in
  let u_plain =
    if B.bn_cmp u_plain m.B.mn >= 0 then
      B.bn_submod u_plain m.B.mn m.B.mn
    else u_plain
  in
  let result =
    ladder_always ~mont:m ~a24:(B.f_of_int m 121665) ~bits:255
      ~scalar_bytes:(Bytes.to_string kb) ~u_plain
  in
  B.bn_to_bytes_le (B.mont_from m result) 32

let x448_always ~scalar ~u =
  let m = Lazy.force Ec448.p448_mont in
  let kb = Bytes.of_string scalar in
  Bytes.set kb 0 (Char.chr (Char.code (Bytes.get kb 0) land 252));
  Bytes.set kb 55 (Char.chr (Char.code (Bytes.get kb 55) lor 128));
  let u_plain = B.bn_of_bytes_le u m.B.ml in
  let u_plain =
    if B.bn_cmp u_plain m.B.mn >= 0 then B.bn_reduce u_plain m.B.mn
    else u_plain
  in
  let result =
    ladder_always ~mont:m ~a24:(Ec448.f448_of_int 39081) ~bits:448
      ~scalar_bytes:(Bytes.to_string kb) ~u_plain
  in
  B.bn_to_bytes_le (B.mont_from m result) 56

(* ---------- Ed448 double-and-add-always ---------- *)

(* The Hisil a=-1 formulas are already complete for
   Ed448 (a is a non-square, d is a non-square mod p),
   so the remaining secret branch was the scalar bit;
   every bit now adds and masked-selects.  Fixed width
   456 bits (the S/scalar encoding width). *)
let ct_ed448_mul scalar point =
  let select bit (x1, y1, z1, t1) (x2, y2, z2, t2) =
    let pick a b =
      let out = Array.copy a in
      let mask = Ct.mask_of_bit bit in
      for i = 0 to Array.length out - 1 do
        out.(i) <- (a.(i) land mask) lor (b.(i) land lnot mask)
      done;
      out
    in
    (pick x1 x2, pick y1 y2, pick z1 z2, pick t1 t2)
  in
  let result = ref (Lazy.force Ec448.ed448_identity) in
  let addend = ref point in
  for i = 0 to 455 do
    let byte =
      if i / 8 < String.length scalar then
        Char.code scalar.[i / 8]
      else 0
    in
    let bit = (byte lsr (i mod 8)) land 1 in
    let added = Ec448.ed448_add !result !addend in
    result := select bit added !result;
    addend := Ec448.ed448_double !addend
  done;
  !result

(* ---------- table-free AES ---------- *)

(* GF(2^8) multiply by x with masked reduction (no
   branch on the shifted-out bit), and full multiply by
   shift-and-xor over all 8 bits unconditionally. *)
let gf_xtime_masked x =
  let shifted = (x lsl 1) land 0xff in
  let mask = -((x lsr 7) land 1) in
  shifted lxor (0x1b land mask)

let gf_mul_masked a b =
  let result = ref 0 in
  let aa = ref a in
  for i = 0 to 7 do
    let mask = -((b lsr i) land 1) in
    result := !result lxor (!aa land mask);
    aa := gf_xtime_masked !aa
  done;
  !result

(* S-box computed, not looked up: inverse by Fermat
   exponentiation x^254 (square-and-multiply over the
   fixed exponent bits, masked select on each bit),
   then the AES affine transform.  x=0 maps to 0 before
   the affine step, as FIPS 197 defines. *)
let aes_sbox_arithmetic x =
  let result = ref 1 in
  let base = ref x in
  for i = 0 to 7 do
    let bit = (254 lsr i) land 1 in
    let product = gf_mul_masked !result !base in
    let mask = -bit in
    result := (product land mask) lor (!result land lnot mask);
    base := gf_mul_masked !base !base
  done;
  let inv = if x = 0 then 0 else !result in
  let rot n = ((inv lsl n) lor (inv lsr (8 - n))) land 0xff in
  inv lxor rot 1 lxor rot 2 lxor rot 3 lxor rot 4 lxor 0x63

(* Key expansion and block encryption with the arithmetic
   S-box; round layout identical to the carried body so
   outputs agree byte-for-byte with Codex_config_tls_crypto
   (that agreement is a computed golden, r16-aes-tablefree). *)
let aes_expand_key_tablefree key =
  let nk = String.length key / 4 in
  let nr = nk + 6 in
  let w = Bytes.make (16 * (nr + 1)) '\000' in
  Bytes.blit_string key 0 w 0 (String.length key);
  let rcon = ref 1 in
  for i = nk to (4 * (nr + 1)) - 1 do
    let t =
      Array.init 4 (fun j ->
          Char.code (Bytes.get w ((4 * (i - 1)) + j)))
    in
    if i mod nk = 0 then begin
      let t0 = t.(0) in
      t.(0) <- aes_sbox_arithmetic t.(1) lxor !rcon;
      t.(1) <- aes_sbox_arithmetic t.(2);
      t.(2) <- aes_sbox_arithmetic t.(3);
      t.(3) <- aes_sbox_arithmetic t0;
      rcon := gf_xtime_masked !rcon
    end
    else if nk > 6 && i mod nk = 4 then
      for j = 0 to 3 do
        t.(j) <- aes_sbox_arithmetic t.(j)
      done;
    for j = 0 to 3 do
      Bytes.set w ((4 * i) + j)
        (Char.chr
           (Char.code (Bytes.get w ((4 * (i - nk)) + j)) lxor t.(j)))
    done
  done;
  w

let aes_encrypt_block_tablefree expanded block =
  let nr = (Bytes.length expanded / 16) - 1 in
  let s = Array.init 16 (fun i -> Char.code block.[i]) in
  let add_rk round =
    for i = 0 to 15 do
      s.(i) <-
        s.(i) lxor Char.code (Bytes.get expanded ((16 * round) + i))
    done
  in
  add_rk 0;
  for round = 1 to nr do
    for i = 0 to 15 do
      s.(i) <- aes_sbox_arithmetic s.(i)
    done;
    let t = Array.copy s in
    for row = 0 to 3 do
      for col = 0 to 3 do
        s.((col * 4) + row) <-
          t.((((col + row) mod 4) * 4) + row)
      done
    done;
    if round < nr then begin
      for col = 0 to 3 do
        let a0 = s.(col * 4) and a1 = s.((col * 4) + 1)
        and a2 = s.((col * 4) + 2) and a3 = s.((col * 4) + 3) in
        let x0 = gf_xtime_masked a0 and x1 = gf_xtime_masked a1
        and x2 = gf_xtime_masked a2 and x3 = gf_xtime_masked a3 in
        s.(col * 4) <- x0 lxor (x1 lxor a1) lxor a2 lxor a3;
        s.((col * 4) + 1) <- a0 lxor x1 lxor (x2 lxor a2) lxor a3;
        s.((col * 4) + 2) <- a0 lxor a1 lxor x2 lxor (x3 lxor a3);
        s.((col * 4) + 3) <- (x0 lxor a0) lxor a1 lxor a2 lxor x3
      done
    end;
    add_rk round
  done;
  String.init 16 (fun i -> Char.chr s.(i))

(* ---------- ChaCha ARX registration ---------- *)

(* ChaCha20 quarter-round: add-rotate-xor only, no table
   indexed by key/state bytes exists in the construction,
   so the carried body is already the table-free form.
   Re-expressed over Int32 to register the shape next to
   the AES replacement. *)
let chacha_quarter_round_arx st a b c d =
  let rotl v n =
    Int32.logor (Int32.shift_left v n)
      (Int32.shift_right_logical v (32 - n))
  in
  st.(a) <- Int32.add st.(a) st.(b);
  st.(d) <- rotl (Int32.logxor st.(d) st.(a)) 16;
  st.(c) <- Int32.add st.(c) st.(d);
  st.(b) <- rotl (Int32.logxor st.(b) st.(c)) 12;
  st.(a) <- Int32.add st.(a) st.(b);
  st.(d) <- rotl (Int32.logxor st.(d) st.(a)) 8;
  st.(c) <- Int32.add st.(c) st.(d);
  st.(b) <- rotl (Int32.logxor st.(b) st.(c)) 7

(* ---------- registry v2 ---------- *)

let timing_registry_v2 =
  [ ("rcb complete addition (p256/384/521)", Ct.Shape_masked);
    ("ct_proj_mul fixed-width always", Ct.Shape_masked);
    ("x25519/x448 ladder-always masked cswap", Ct.Shape_masked);
    ("ed448 mul always (hisil complete)", Ct.Shape_masked);
    ("aes table-free arithmetic s-box", Ct.Shape_masked);
    ("chacha20-poly1305 arx (no table)", Ct.Shape_constant);
    ("aes-gcm carried table body", Ct.Shape_variable);
    ("machine-level constant-time", Ct.Shape_variable) ]
  @ Ct.timing_registry

let ct16_remaining_long_tail =
  [ "machine-level constant-time verification (OCaml \
     GC/boxing boundary; ring/aws-lc in the real crate, \
     differential pass checks structure only)";
    "bitsliced AES (4-way parallel) -- arithmetic S-box \
     here removes the table, bitslicing is a performance \
     shape, not a semantic one" ]

let _ = C.ct_equal
