(* Cli round-14 ECC live bodies (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  The rustls aws_lc_rs provider
   negotiates X25519 / secp256r1 / secp384r1 key shares and
   verifies ECDSA P-256/P-384 and Ed25519 chain and
   CertificateVerify signatures (webpki signature set; round-13
   classified those links, this module executes them).

   Arithmetic is affine-free where it matters: Jacobian
   coordinates for the NIST curves and extended twisted-Edwards
   coordinates for Ed25519, over the round-14 bignum extensions
   (schoolbook multiply + long division) on the round-10 limb
   core.  Verification only -- no private-key operations, no
   signing, no randomness -- matching what a TLS client needs.

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   minimum compile sanity only.  Reuse: Codex_cli_cipher_hash_primitives
   (bignum extensions, SHA-512), Codex_cli_codec_hash_primitives
   (Bignum core, hex); ococ checked, nothing carried verbatim per
   the lion criterion.  New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module C = Codex_cli_cipher_hash_primitives
module B = P.Bignum

open C

(* ================================================================ *)
(* 1. X25519 (RFC 7748): Montgomery ladder over GF(2^255-19)        *)
(* ================================================================ *)

let x25519_p =
  B.sub (bn_shift_left bn_one 255) (bn_of_int 19)

let x25519_clamp scalar =
  let b = Bytes.of_string scalar in
  if Bytes.length b <> 32 then invalid_arg "x25519 scalar length";
  Bytes.set b 0 (Char.chr (Char.code (Bytes.get b 0) land 248));
  Bytes.set b 31
    (Char.chr ((Char.code (Bytes.get b 31) land 127) lor 64));
  Bytes.to_string b

(* Returns None for the all-zero shared secret (small-order peer
   point), which rustls/aws-lc-rs reject as a handshake failure
   rather than deriving keys from it. *)
let x25519 ~scalar ~u_coordinate =
  if String.length u_coordinate <> 32 then None
  else begin
    let p = x25519_p in
    let k = bn_of_bytes_le (x25519_clamp scalar) in
    (* Mask the top bit of the received u-coordinate (RFC 7748). *)
    let u_bytes = Bytes.of_string u_coordinate in
    Bytes.set u_bytes 31
      (Char.chr (Char.code (Bytes.get u_bytes 31) land 127));
    let x1 = bn_mod (bn_of_bytes_le (Bytes.to_string u_bytes)) p in
    let a24 = bn_of_int 121665 in
    let x2 = ref bn_one and z2 = ref bn_zero in
    let x3 = ref x1 and z3 = ref bn_one in
    let swap = ref 0 in
    let cswap bit a b = if bit = 1 then (b, a) else (a, b) in
    for t = 254 downto 0 do
      let bit = if B.test_bit k t then 1 else 0 in
      swap := !swap lxor bit;
      let x2', x3' = cswap !swap !x2 !x3 in
      let z2', z3' = cswap !swap !z2 !z3 in
      x2 := x2'; x3 := x3'; z2 := z2'; z3 := z3';
      swap := bit;
      let a = bn_addmod !x2 !z2 p in
      let aa = bn_mulmod a a p in
      let b = bn_submod !x2 !z2 p in
      let bb = bn_mulmod b b p in
      let e = bn_submod aa bb p in
      let c = bn_addmod !x3 !z3 p in
      let d = bn_submod !x3 !z3 p in
      let da = bn_mulmod d a p in
      let cb = bn_mulmod c b p in
      let da_plus_cb = bn_addmod da cb p in
      let da_minus_cb = bn_submod da cb p in
      x3 := bn_mulmod da_plus_cb da_plus_cb p;
      z3 := bn_mulmod x1 (bn_mulmod da_minus_cb da_minus_cb p) p;
      x2 := bn_mulmod aa bb p;
      z2 := bn_mulmod e (bn_addmod aa (bn_mulmod a24 e p) p) p
    done;
    let x2', _ = cswap !swap !x2 !x3 in
    let z2', _ = cswap !swap !z2 !z3 in
    let result = bn_mulmod x2' (bn_inv_prime z2' p) p in
    if bn_is_zero result then None
    else Some (bn_to_bytes_le 32 result)
  end

let x25519_basepoint = "\x09" ^ String.make 31 '\x00'

let x25519_public_key ~scalar =
  x25519 ~scalar ~u_coordinate:x25519_basepoint

(* ================================================================ *)
(* 2. NIST curves P-256 / P-384: Jacobian point arithmetic          *)
(* ================================================================ *)

type ec_curve = {
  ec_name : string;
  ec_p : B.t;
  ec_a : B.t;
  ec_b : B.t;
  ec_gx : B.t;
  ec_gy : B.t;
  ec_n : B.t;
  ec_size : int; (* field element byte width *)
}

let curve_p256 =
  let p =
    bn_of_hex
      "ffffffff00000001000000000000000000000000ffffffffffffffffffffffff"
  in
  {
    ec_name = "secp256r1";
    ec_p = p;
    ec_a = B.sub p (bn_of_int 3);
    ec_b =
      bn_of_hex
        "5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b";
    ec_gx =
      bn_of_hex
        "6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296";
    ec_gy =
      bn_of_hex
        "4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5";
    ec_n =
      bn_of_hex
        "ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551";
    ec_size = 32;
  }

let curve_p384 =
  let p =
    bn_of_hex
      "fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff"
  in
  {
    ec_name = "secp384r1";
    ec_p = p;
    ec_a = B.sub p (bn_of_int 3);
    ec_b =
      bn_of_hex
        "b3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef";
    ec_gx =
      bn_of_hex
        "aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7";
    ec_gy =
      bn_of_hex
        "3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f";
    ec_n =
      bn_of_hex
        "ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973";
    ec_size = 48;
  }

(* Jacobian point (X, Y, Z) with affine (X/Z^2, Y/Z^3); Z=0 is the
   point at infinity. *)
type ec_point = { ep_x : B.t; ep_y : B.t; ep_z : B.t }

let ec_infinity = { ep_x = bn_zero; ep_y = bn_one; ep_z = bn_zero }
let ec_is_infinity pt = bn_is_zero pt.ep_z

let ec_of_affine x y = { ep_x = x; ep_y = y; ep_z = bn_one }

let ec_to_affine curve pt =
  if ec_is_infinity pt then None
  else begin
    let p = curve.ec_p in
    let zinv = bn_inv_prime pt.ep_z p in
    let zinv2 = bn_mulmod zinv zinv p in
    let zinv3 = bn_mulmod zinv2 zinv p in
    Some (bn_mulmod pt.ep_x zinv2 p, bn_mulmod pt.ep_y zinv3 p)
  end

let ec_on_curve curve x y =
  let p = curve.ec_p in
  if B.compare x p >= 0 || B.compare y p >= 0 then false
  else
    let lhs = bn_mulmod y y p in
    let rhs =
      bn_addmod
        (bn_addmod (bn_mulmod (bn_mulmod x x p) x p)
           (bn_mulmod curve.ec_a x p) p)
        curve.ec_b p
    in
    bn_equal lhs rhs

(* Doubling for a = -3 curves (both NIST curves here). *)
let ec_double curve pt =
  let p = curve.ec_p in
  if ec_is_infinity pt || bn_is_zero pt.ep_y then ec_infinity
  else begin
    let delta = bn_mulmod pt.ep_z pt.ep_z p in
    let gamma = bn_mulmod pt.ep_y pt.ep_y p in
    let beta = bn_mulmod pt.ep_x gamma p in
    let alpha =
      bn_mulmod (bn_of_int 3)
        (bn_mulmod (bn_submod pt.ep_x delta p) (bn_addmod pt.ep_x delta p) p)
        p
    in
    let x3 =
      bn_submod (bn_mulmod alpha alpha p)
        (bn_mulmod (bn_of_int 8) beta p) p
    in
    let z3 =
      bn_submod
        (bn_mulmod (bn_addmod pt.ep_y pt.ep_z p)
           (bn_addmod pt.ep_y pt.ep_z p) p)
        (bn_addmod gamma delta p) p
    in
    let y3 =
      bn_submod
        (bn_mulmod alpha (bn_submod (bn_mulmod (bn_of_int 4) beta p) x3 p) p)
        (bn_mulmod (bn_of_int 8) (bn_mulmod gamma gamma p) p) p
    in
    { ep_x = x3; ep_y = y3; ep_z = z3 }
  end

let ec_add curve p1 p2 =
  let p = curve.ec_p in
  if ec_is_infinity p1 then p2
  else if ec_is_infinity p2 then p1
  else begin
    let z1z1 = bn_mulmod p1.ep_z p1.ep_z p in
    let z2z2 = bn_mulmod p2.ep_z p2.ep_z p in
    let u1 = bn_mulmod p1.ep_x z2z2 p in
    let u2 = bn_mulmod p2.ep_x z1z1 p in
    let s1 = bn_mulmod p1.ep_y (bn_mulmod p2.ep_z z2z2 p) p in
    let s2 = bn_mulmod p2.ep_y (bn_mulmod p1.ep_z z1z1 p) p in
    if bn_equal u1 u2 then
      if bn_equal s1 s2 then ec_double curve p1 else ec_infinity
    else begin
      let h = bn_submod u2 u1 p in
      let i = bn_mulmod (bn_mulmod (bn_of_int 2) h p) (bn_mulmod (bn_of_int 2) h p) p in
      let j = bn_mulmod h i p in
      let r = bn_mulmod (bn_of_int 2) (bn_submod s2 s1 p) p in
      let v = bn_mulmod u1 i p in
      let x3 =
        bn_submod
          (bn_submod (bn_mulmod r r p) j p)
          (bn_mulmod (bn_of_int 2) v p) p
      in
      let y3 =
        bn_submod
          (bn_mulmod r (bn_submod v x3 p) p)
          (bn_mulmod (bn_of_int 2) (bn_mulmod s1 j p) p) p
      in
      let z3 =
        bn_mulmod
          (bn_submod
             (bn_mulmod (bn_addmod p1.ep_z p2.ep_z p)
                (bn_addmod p1.ep_z p2.ep_z p) p)
             (bn_addmod z1z1 z2z2 p) p)
          h p
      in
      { ep_x = x3; ep_y = y3; ep_z = z3 }
    end
  end

let ec_scalar_mul curve scalar pt =
  let result = ref ec_infinity in
  for i = B.bit_length scalar - 1 downto 0 do
    result := ec_double curve !result;
    if B.test_bit scalar i then result := ec_add curve !result pt
  done;
  !result

let ec_generator curve = ec_of_affine curve.ec_gx curve.ec_gy

(* Uncompressed point 0x04 || X || Y (the only form webpki accepts
   in SPKI / key_share for these curves). *)
let ec_parse_uncompressed curve bytes =
  let size = curve.ec_size in
  if String.length bytes <> 1 + (2 * size) || bytes.[0] <> '\x04' then None
  else begin
    let x = B.of_bytes_be (String.sub bytes 1 size) in
    let y = B.of_bytes_be (String.sub bytes (1 + size) size) in
    if ec_on_curve curve x y then Some (ec_of_affine x y) else None
  end

let ec_encode_uncompressed curve pt =
  match ec_to_affine curve pt with
  | None -> None
  | Some (x, y) ->
      Some
        ("\x04" ^ B.to_bytes_be x curve.ec_size
         ^ B.to_bytes_be y curve.ec_size)

(* ECDSA verification (FIPS 186-4): hash truncated to the leftmost
   bitlen(n) bits, r/s in [1, n-1], check (u1 G + u2 Q).x mod n. *)
let ecdsa_verify curve ~public_key ~digest ~r ~s =
  let n = curve.ec_n in
  if
    bn_is_zero r || bn_is_zero s || B.compare r n >= 0
    || B.compare s n >= 0
  then false
  else begin
    let e_full = B.of_bytes_be digest in
    let excess = B.bit_length e_full - B.bit_length n in
    let e = if excess > 0 then bn_shift_right e_full excess else e_full in
    let w = bn_inv_prime s n in
    let u1 = bn_mulmod e w n in
    let u2 = bn_mulmod r w n in
    let point =
      ec_add curve
        (ec_scalar_mul curve u1 (ec_generator curve))
        (ec_scalar_mul curve u2 public_key)
    in
    match ec_to_affine curve point with
    | None -> false
    | Some (x, _) -> bn_equal (bn_mod x n) r
  end

(* DER ECDSA-Sig-Value ::= SEQUENCE { r INTEGER, s INTEGER };
   negative or over-long integers are rejected. *)
let ecdsa_parse_der_signature der =
  let parse_int s =
    match P.der_read s with
    | Some d when d.P.der_tag = 0x02 && String.length d.P.der_contents > 0 ->
        let contents = d.P.der_contents in
        if Char.code contents.[0] land 0x80 <> 0 then None
        else if
          String.length contents > 1 && contents.[0] = '\x00'
          && Char.code contents.[1] land 0x80 = 0
        then None (* non-minimal *)
        else Some (B.of_bytes_be contents, d.P.der_rest)
    | _ -> None
  in
  match P.der_read der with
  | Some seq when seq.P.der_tag = 0x30 && seq.P.der_rest = "" -> (
      match parse_int seq.P.der_contents with
      | Some (r, rest) -> (
          match parse_int rest with
          | Some (s, "") -> Some (r, s)
          | _ -> None)
      | None -> None)
  | _ -> None

(* ================================================================ *)
(* 3. Ed25519 verification (RFC 8032), extended coordinates         *)
(* ================================================================ *)

let ed_p = B.sub (bn_shift_left bn_one 255) (bn_of_int 19)

let ed_order =
  bn_of_hex
    "1000000000000000000000000000000014def9dea2f79cd65812631a5cf5d3ed"

(* d = -121665/121666 mod p; I = 2^((p-1)/4) mod p. *)
let ed_d =
  lazy
    (bn_negmod
       (bn_mulmod (bn_of_int 121665)
          (bn_inv_prime (bn_of_int 121666) ed_p) ed_p)
       ed_p)

let ed_i =
  lazy
    (B.modexp (bn_of_int 2)
       (fst (bn_divmod (B.sub ed_p bn_one) (bn_of_int 4)))
       ed_p)

(* Extended point (X, Y, Z, T), x = X/Z, y = Y/Z, T = XY/Z. *)
type ed_point = { ed_x : B.t; ed_y : B.t; ed_z : B.t; ed_t : B.t }

let ed_identity =
  { ed_x = bn_zero; ed_y = bn_one; ed_z = bn_one; ed_t = bn_zero }

let ed_of_affine x y =
  { ed_x = x; ed_y = y; ed_z = bn_one; ed_t = bn_mulmod x y ed_p }

(* Addition for a = -1 twisted Edwards (Hisil et al.). *)
let ed_add p1 p2 =
  let p = ed_p in
  let d = Lazy.force ed_d in
  let a = bn_mulmod (bn_submod p1.ed_y p1.ed_x p) (bn_submod p2.ed_y p2.ed_x p) p in
  let b = bn_mulmod (bn_addmod p1.ed_y p1.ed_x p) (bn_addmod p2.ed_y p2.ed_x p) p in
  let c =
    bn_mulmod (bn_mulmod (bn_of_int 2) d p) (bn_mulmod p1.ed_t p2.ed_t p) p
  in
  let dd = bn_mulmod (bn_of_int 2) (bn_mulmod p1.ed_z p2.ed_z p) p in
  let e = bn_submod b a p in
  let f = bn_submod dd c p in
  let g = bn_addmod dd c p in
  let h = bn_addmod b a p in
  {
    ed_x = bn_mulmod e f p;
    ed_y = bn_mulmod g h p;
    ed_z = bn_mulmod f g p;
    ed_t = bn_mulmod e h p;
  }

let ed_scalar_mul scalar pt =
  let result = ref ed_identity in
  for i = B.bit_length scalar - 1 downto 0 do
    result := ed_add !result !result;
    if B.test_bit scalar i then result := ed_add !result pt
  done;
  !result

(* Base point: y = 4/5, x recovered with even sign. *)
let ed_base =
  lazy
    (let p = ed_p in
     let y = bn_mulmod (bn_of_int 4) (bn_inv_prime (bn_of_int 5) p) p in
     let d = Lazy.force ed_d in
     let xx =
       bn_mulmod (bn_submod (bn_mulmod y y p) bn_one p)
         (bn_inv_prime (bn_addmod (bn_mulmod d (bn_mulmod y y p) p) bn_one p) p)
         p
     in
     let x =
       B.modexp xx
         (fst (bn_divmod (B.add p (bn_of_int 3)) (bn_of_int 8)))
         p
     in
     let x =
       if bn_equal (bn_mulmod x x p) xx then x
       else bn_mulmod x (Lazy.force ed_i) p
     in
     let x = if B.is_odd x then B.sub p x else x in
     ed_of_affine x y)

(* Decode a 32-byte compressed point: little-endian y with the
   sign of x in the top bit.  Non-canonical y >= p is rejected. *)
let ed_decode bytes =
  if String.length bytes <> 32 then None
  else begin
    let p = ed_p in
    let sign = Char.code bytes.[31] land 0x80 <> 0 in
    let y_bytes = Bytes.of_string bytes in
    Bytes.set y_bytes 31 (Char.chr (Char.code bytes.[31] land 0x7f));
    let y = bn_of_bytes_le (Bytes.to_string y_bytes) in
    if B.compare y p >= 0 then None
    else begin
      let d = Lazy.force ed_d in
      let yy = bn_mulmod y y p in
      let xx =
        bn_mulmod (bn_submod yy bn_one p)
          (bn_inv_prime (bn_addmod (bn_mulmod d yy p) bn_one p) p)
          p
      in
      let x =
        B.modexp xx
          (fst (bn_divmod (B.add p (bn_of_int 3)) (bn_of_int 8)))
          p
      in
      let x =
        if bn_equal (bn_mulmod x x p) xx then Some x
        else
          let x' = bn_mulmod x (Lazy.force ed_i) p in
          if bn_equal (bn_mulmod x' x' p) xx then Some x' else None
      in
      match x with
      | None -> None
      | Some x ->
          if bn_is_zero x && sign then None
          else
            let x =
              if B.is_odd x <> sign then B.sub p x else x
            in
            Some (ed_of_affine x y)
    end
  end

let ed_encode pt =
  let p = ed_p in
  let zinv = bn_inv_prime pt.ed_z p in
  let x = bn_mulmod pt.ed_x zinv p in
  let y = bn_mulmod pt.ed_y zinv p in
  let bytes = Bytes.of_string (bn_to_bytes_le 32 y) in
  if B.is_odd x then
    Bytes.set bytes 31 (Char.chr (Char.code (Bytes.get bytes 31) lor 0x80));
  Bytes.to_string bytes

let ed_point_equal p1 p2 =
  (* Cross-multiply to avoid inversions: x1 z2 = x2 z1, y1 z2 = y2 z1. *)
  bn_equal (bn_mulmod p1.ed_x p2.ed_z ed_p)
    (bn_mulmod p2.ed_x p1.ed_z ed_p)
  && bn_equal (bn_mulmod p1.ed_y p2.ed_z ed_p)
       (bn_mulmod p2.ed_y p1.ed_z ed_p)

(* RFC 8032 verification equation [S]B = R + [H(R||A||M)]A with
   S in [0, L); the cofactorless equation aws-lc-rs checks. *)
let ed25519_verify ~public_key ~message ~signature =
  if String.length public_key <> 32 || String.length signature <> 64 then false
  else
    match (ed_decode public_key, ed_decode (String.sub signature 0 32)) with
    | Some a_point, Some r_point ->
        let s = bn_of_bytes_le (String.sub signature 32 32) in
        if B.compare s ed_order >= 0 then false
        else begin
          let h =
            bn_mod
              (bn_of_bytes_le
                 (C.Sha512.digest
                    (String.sub signature 0 32 ^ public_key ^ message)))
              ed_order
          in
          let lhs = ed_scalar_mul s (Lazy.force ed_base) in
          let rhs = ed_add r_point (ed_scalar_mul h a_point) in
          ed_point_equal lhs rhs
        end
    | _ -> false
