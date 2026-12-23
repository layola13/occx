(* Round 14 T1 config: public-key本体 for the TLS handshake
   (round-13 remaining long tail, with codex_config_r14_crypto):
   secp256r1/secp384r1 ECDHE key agreement and ECDSA verify,
   Ed25519 verify, RSA-PSS and RSA PKCS#1 v1.5 verify -- the
   signature/key-exchange verification rustls performs on the
   CertificateVerify and key-share path, as pure functions over
   injected key/share/signature bytes.  No entropy, no sockets
   (hard instruction to 2026-12-24 07:36 CST: transcription
   only, minimal build sanity).

   Reuse (iron rule, copy-style; occx config links only unix/str,
   never ocaml_opencode_lib): the base-2^30 Montgomery bignum,
   prime-field arithmetic, secp256r1/secp384r1 Jacobian point
   arithmetic, Ed25519 extended-coordinate arithmetic and the
   RSA public operation / PSS / PKCS#1 v1.5 bodies in module
   Bear_ec below are carried verbatim from ococ
   sqrequest/bear_tls_server.ml (bear ocaml-sci surface).
   New here: the ECDH shared-secret surface with peer-point
   validation, ECDSA verify (DER signature parsing, wNAF-free
   double-and-add over the carried point ops), and the
   signature-scheme dispatch tying schemes to hashes. *)

module C = Codex_config_r14_crypto

let ec_coverage =
  [ ("montgomery bignum + prime field",
     "carried: sqrequest/bear_tls_server.ml bn/mont/f_*");
    ("secp256r1/secp384r1 point arithmetic",
     "carried: bear_tls_server.ml curve_p256/curve_p384/ec_*");
    ("ed25519 verify", "carried: bear_tls_server.ml ed_verify");
    ("rsa-pss / rsa-pkcs1 verify",
     "carried: bear_tls_server.ml rsa_pss_verify/rsa_pkcs1_verify");
    ("ecdh shared secret + peer validation",
     "new over carried ec_parse_pub/ec_mul (SEC 1 3.2.2/3.3)");
    ("ecdsa verify", "new: FIPS 186-4 6.4 over carried point ops");
    ("signature scheme dispatch",
     "new: RFC 8446 4.2.3 schemes -> verify bodies") ]

module Bear_ec = struct
  (* Aliases for the carried bodies' hash dependencies, supplied
     by codex_config_r14_crypto (also carried from bear). *)
  let sha256 = C.sha256
  let sha384 = C.sha384
  let sha512 = C.sha512
  let hash_of_code = C.hash_of_code
  let hash_len_of_code = C.hash_len_of_code
  let hmac = C.hmac
  let mgf1 = C.mgf1
  let ct_equal = C.ct_equal
  let xor_bytes = C.xor_bytes
type bn = int array

let limb_mask = 0x3fffffff

let bn_of_bytes_be (bytes : string) (l : int) : bn =
  let limbs = Array.make l 0 in
  let n = String.length bytes in
  for i = 0 to n - 1 do
    let byte = Char.code bytes.[n - 1 - i] in
    let bit = i * 8 in
    let limb = bit / 30 in
    let off = bit mod 30 in
    if limb < l then begin
      limbs.(limb) <- limbs.(limb) lor ((byte lsl off) land limb_mask);
      if off > 22 && limb + 1 < l then
        limbs.(limb + 1) <- limbs.(limb + 1) lor (byte lsr (30 - off))
    end
  done;
  limbs

let bn_to_bytes_be (limbs : bn) (k : int) : string =
  String.init k (fun idx ->
      let i = k - 1 - idx in
      let bit = i * 8 in
      let limb = bit / 30 in
      let off = bit mod 30 in
      let lo = if limb < Array.length limbs then limbs.(limb) lsr off else 0 in
      let hi =
        if off > 0 && limb + 1 < Array.length limbs then
          limbs.(limb + 1) lsl (30 - off)
        else 0
      in
      Char.chr ((lo lor hi) land 0xff))

let bn_of_bytes_le (bytes : string) (l : int) : bn =
  let n = String.length bytes in
  bn_of_bytes_be (String.init n (fun i -> bytes.[n - 1 - i])) l

let bn_to_bytes_le (limbs : bn) (k : int) : string =
  let be = bn_to_bytes_be limbs k in
  String.init k (fun i -> be.[k - 1 - i])

let bn_cmp (a : bn) (b : bn) : int =
  let la = Array.length a and lb = Array.length b in
  let rec go i =
    if i < 0 then 0
    else
      let av = if i < la then a.(i) else 0 in
      let bv = if i < lb then b.(i) else 0 in
      if av <> bv then compare av bv else go (i - 1)
  in
  go (max la lb - 1)

let bn_is_zero a = Array.for_all (fun x -> x = 0) a

let bn_of_int v l =
  let a = Array.make l 0 in
  a.(0) <- v land limb_mask;
  if l > 1 then a.(1) <- (v lsr 30) land limb_mask;
  a

let bn_bit a i =
  let limb = i / 30 in
  if limb >= Array.length a then 0 else (a.(limb) lsr (i mod 30)) land 1

let bn_bitlen a =
  let rec go i =
    if i < 0 then 0
    else if a.(i) <> 0 then begin
      let v = ref a.(i) and bits = ref 0 in
      while !v > 0 do
        incr bits;
        v := !v lsr 1
      done;
      (i * 30) + !bits
    end else go (i - 1)
  in
  go (Array.length a - 1)

(* a - b in place; requires a >= b, same length *)
let bn_sub_inplace a b =
  let borrow = ref 0 in
  for i = 0 to Array.length a - 1 do
    let bv = if i < Array.length b then b.(i) else 0 in
    let v = a.(i) - bv - !borrow in
    if v < 0 then begin
      a.(i) <- v + (limb_mask + 1);
      borrow := 1
    end else begin
      a.(i) <- v;
      borrow := 0
    end
  done

(* (a + b) mod n, a,b < n *)
let bn_addmod a b n =
  let l = Array.length n in
  let out = Array.make (l + 1) 0 in
  let carry = ref 0 in
  for i = 0 to l - 1 do
    let v = a.(i) + b.(i) + !carry in
    out.(i) <- v land limb_mask;
    carry := v lsr 30
  done;
  out.(l) <- !carry;
  if bn_cmp out n >= 0 then bn_sub_inplace out n;
  Array.sub out 0 l

(* (a - b) mod n, a,b < n *)
let bn_submod a b n =
  if bn_cmp a b >= 0 then begin
    let t = Array.copy a in
    bn_sub_inplace t b;
    t
  end else begin
    let l = Array.length n in
    let raw = Array.make l 0 in
    let carry = ref 0 in
    for i = 0 to l - 1 do
      let v = a.(i) + n.(i) + !carry in
      raw.(i) <- v land limb_mask;
      carry := v lsr 30
    done;
    bn_sub_inplace raw b;
    raw
  end

type mont = {
  mn : bn;
  ml : int;
  mnprime : int; (* -n^{-1} mod 2^30 *)
  mr2 : bn; (* R^2 mod n, R = 2^(30*l) *)
}

let mont_create (n : bn) : mont =
  (* trim to the modulus length *)
  let l = ref (Array.length n) in
  while !l > 1 && n.(!l - 1) = 0 do decr l done;
  let n = Array.sub n 0 !l in
  let l = !l in
  (* Newton iteration for the inverse of n0 modulo 2^30 *)
  let inv = ref 1L in
  let n0 = Int64.of_int n.(0) in
  for _ = 1 to 5 do
    inv :=
      Int64.logand
        (Int64.mul !inv (Int64.sub 2L (Int64.mul n0 !inv)))
        0x3fffffffL
  done;
  let nprime =
    Int64.to_int (Int64.logand (Int64.neg !inv) 0x3fffffffL)
  in
  (* R^2 mod n by repeated doubling *)
  let r2 = ref (bn_of_int 1 l) in
  for _ = 1 to 60 * l do
    r2 := bn_addmod !r2 !r2 n
  done;
  { mn = n; ml = l; mnprime = nprime; mr2 = !r2 }

let mont_of_bytes_be bytes =
  let l = (String.length bytes * 8 + 29) / 30 in
  mont_create (bn_of_bytes_be bytes (max l 1))

(* Montgomery product a*b*R^{-1} mod n, a,b < n (CIOS). *)
let mont_mul (m : mont) (a : bn) (b : bn) : bn =
  let l = m.ml in
  let t = Array.make (l + 2) 0 in
  for i = 0 to l - 1 do
    let bi = Int64.of_int b.(i) in
    let carry = ref 0L in
    for j = 0 to l - 1 do
      let cur =
        Int64.add
          (Int64.add (Int64.of_int t.(j))
             (Int64.mul (Int64.of_int a.(j)) bi))
          !carry
      in
      t.(j) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
      carry := Int64.shift_right_logical cur 30
    done;
    let cur = Int64.add (Int64.of_int t.(l)) !carry in
    t.(l) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
    t.(l + 1) <- t.(l + 1) + Int64.to_int (Int64.shift_right_logical cur 30);
    (* reduction step *)
    let mm =
      Int64.to_int
        (Int64.logand
           (Int64.mul (Int64.of_int t.(0)) (Int64.of_int m.mnprime))
           0x3fffffffL)
    in
    let mm64 = Int64.of_int mm in
    let cur =
      Int64.add (Int64.of_int t.(0))
        (Int64.mul mm64 (Int64.of_int m.mn.(0)))
    in
    let carry = ref (Int64.shift_right_logical cur 30) in
    for j = 1 to l - 1 do
      let cur =
        Int64.add
          (Int64.add (Int64.of_int t.(j))
             (Int64.mul mm64 (Int64.of_int m.mn.(j))))
          !carry
      in
      t.(j - 1) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
      carry := Int64.shift_right_logical cur 30
    done;
    let cur = Int64.add (Int64.of_int t.(l)) !carry in
    t.(l - 1) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
    t.(l) <- t.(l + 1) + Int64.to_int (Int64.shift_right_logical cur 30);
    t.(l + 1) <- 0
  done;
  let out = Array.sub t 0 (l + 1) in
  if bn_cmp out m.mn >= 0 then bn_sub_inplace out m.mn;
  Array.sub out 0 l

let mont_to (m : mont) (a : bn) : bn = mont_mul m a m.mr2
let mont_from (m : mont) (a : bn) : bn = mont_mul m a (bn_of_int 1 m.ml)

(* plain (a*b) mod n via Montgomery *)
let bn_mulmod (m : mont) (a : bn) (b : bn) : bn =
  mont_from m (mont_mul m (mont_to m a) (mont_to m b))

(* base^exp mod n; exp big-endian bytes, base < n *)
let bn_modexp (m : mont) (base : bn) (exp : string) : bn =
  let result = ref (mont_to m (bn_of_int 1 m.ml)) in
  let b = mont_to m base in
  let started = ref false in
  for i = 0 to String.length exp - 1 do
    let byte = Char.code exp.[i] in
    for bit = 7 downto 0 do
      if !started then result := mont_mul m !result !result;
      if byte lsr bit land 1 = 1 then begin
        started := true;
        result := mont_mul m !result b
      end
    done
  done;
  mont_from m !result

(* a^{-1} mod prime p via Fermat *)
let bn_inv_prime (m : mont) (a : bn) : bn =
  let p_minus_2 = Array.copy m.mn in
  bn_sub_inplace p_minus_2 (bn_of_int 2 m.ml);
  let k = (bn_bitlen m.mn + 7) / 8 in
  bn_modexp m a (bn_to_bytes_be p_minus_2 k)

(* plain a*b (no reduction), for RSA CRT recombination *)
let bn_mul_plain (a : bn) (b : bn) : bn =
  let la = Array.length a and lb = Array.length b in
  let out = Array.make (la + lb) 0 in
  for i = 0 to la - 1 do
    if a.(i) <> 0 then begin
      let carry = ref 0L in
      for j = 0 to lb - 1 do
        let cur =
          Int64.add
            (Int64.add (Int64.of_int out.(i + j))
               (Int64.mul (Int64.of_int a.(i)) (Int64.of_int b.(j))))
            !carry
        in
        out.(i + j) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
        carry := Int64.shift_right_logical cur 30
      done;
      out.(i + lb) <-
        out.(i + lb) + Int64.to_int !carry
    end
  done;
  out

let bn_add_plain (a : bn) (b : bn) : bn =
  let l = max (Array.length a) (Array.length b) + 1 in
  let out = Array.make l 0 in
  let carry = ref 0 in
  for i = 0 to l - 1 do
    let av = if i < Array.length a then a.(i) else 0 in
    let bv = if i < Array.length b then b.(i) else 0 in
    let v = av + bv + !carry in
    out.(i) <- v land limb_mask;
    carry := v lsr 30
  done;
  out

(* reduce a (any length) modulo m (plain arrays), bitwise *)
let bn_reduce (a : bn) (m : bn) : bn =
  let l = Array.length m in
  let rem = Array.make (l + 1) 0 in
  let m_ext = Array.make (l + 1) 0 in
  Array.blit m 0 m_ext 0 l;
  for bit = bn_bitlen a - 1 downto 0 do
    let carry = ref 0 in
    for i = 0 to l do
      let v = (rem.(i) lsl 1) lor !carry in
      rem.(i) <- v land limb_mask;
      carry := v lsr 30
    done;
    if bn_bit a bit = 1 then rem.(0) <- rem.(0) lor 1;
    if bn_cmp rem m_ext >= 0 then bn_sub_inplace rem m_ext
  done;
  Array.sub rem 0 l

let bytes_of_hex hex =
  let n = String.length hex / 2 in
  let digit c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> invalid_arg "bytes_of_hex"
  in
  String.init n (fun i -> Char.chr ((digit hex.[2 * i] lsl 4) lor digit hex.[2 * i + 1]))

(* field arithmetic in Montgomery form over a prime modulus *)
let f_add m a b = bn_addmod a b m.mn
let f_sub m a b = bn_submod a b m.mn
let f_mul m a b = mont_mul m a b
let f_sqr m a = mont_mul m a a
let f_one m = mont_to m (bn_of_int 1 m.ml)
let f_zero m = Array.make m.ml 0
let f_of_int m v = mont_to m (bn_of_int v m.ml)
let f_of_bytes_be m bytes = mont_to m (bn_of_bytes_be bytes m.ml)

let f_inv m a = mont_to m (bn_inv_prime m (mont_from m a))

let f_pow m a exp_bytes =
  mont_to m (bn_modexp m (mont_from m a) exp_bytes)

let p25519_bytes = bytes_of_hex
    "7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffed"

let p25519_mont = lazy (mont_of_bytes_be p25519_bytes)

(* ---- X25519 (RFC 7748) ---- *)

let x25519 ~scalar ~u =
  let m = Lazy.force p25519_mont in
  let kb = Bytes.of_string scalar in
  Bytes.set kb 0 (Char.chr (Char.code (Bytes.get kb 0) land 248));
  Bytes.set kb 31 (Char.chr ((Char.code (Bytes.get kb 31) land 127) lor 64));
  let k = Bytes.to_string kb in
  let ub = Bytes.of_string u in
  Bytes.set ub 31 (Char.chr (Char.code (Bytes.get ub 31) land 127));
  let u_plain = bn_of_bytes_le (Bytes.to_string ub) m.ml in
  let u_plain =
    if bn_cmp u_plain m.mn >= 0 then bn_submod u_plain m.mn m.mn
    else u_plain
  in
  let x1 = mont_to m u_plain in
  let a24 = f_of_int m 121665 in
  let x2 = ref (f_one m) and z2 = ref (f_zero m) in
  let x3 = ref x1 and z3 = ref (f_one m) in
  let swap = ref 0 in
  let cswap s a b = if s = 1 then (b, a) else (a, b) in
  for t = 254 downto 0 do
    let kt = (Char.code k.[t / 8] lsr (t mod 8)) land 1 in
    swap := !swap lxor kt;
    let a, b = cswap !swap !x2 !x3 in
    x2 := a; x3 := b;
    let a, b = cswap !swap !z2 !z3 in
    z2 := a; z3 := b;
    swap := kt;
    let a_ = f_add m !x2 !z2 in
    let aa = f_sqr m a_ in
    let b_ = f_sub m !x2 !z2 in
    let bb = f_sqr m b_ in
    let e = f_sub m aa bb in
    let c_ = f_add m !x3 !z3 in
    let d_ = f_sub m !x3 !z3 in
    let da = f_mul m d_ a_ in
    let cb = f_mul m c_ b_ in
    let da_cb = f_add m da cb in
    x3 := f_sqr m da_cb;
    let da_m_cb = f_sub m da cb in
    z3 := f_mul m x1 (f_sqr m da_m_cb);
    x2 := f_mul m aa bb;
    z2 := f_mul m e (f_add m aa (f_mul m a24 e))
  done;
  let a, _ = cswap !swap !x2 !x3 in
  x2 := a;
  let a, _ = cswap !swap !z2 !z3 in
  z2 := a;
  let result = f_mul m !x2 (f_inv m !z2) in
  bn_to_bytes_le (mont_from m result) 32

(* ---- elliptic curves P-256 / P-384 (Jacobian, a = -3) ---- *)

type curve = {
  cname : string;
  cp : mont;
  cb : bn; (* Montgomery form *)
  cgx : bn;
  cgy : bn;
  cn : mont; (* group order *)
  cbytes : int;
}

let make_curve cname p_hex b_hex gx_hex gy_hex n_hex cbytes =
  let cp = mont_of_bytes_be (bytes_of_hex p_hex) in
  { cname;
    cp;
    cb = f_of_bytes_be cp (bytes_of_hex b_hex);
    cgx = f_of_bytes_be cp (bytes_of_hex gx_hex);
    cgy = f_of_bytes_be cp (bytes_of_hex gy_hex);
    cn = mont_of_bytes_be (bytes_of_hex n_hex);
    cbytes }

let curve_p256 =
  lazy
    (make_curve "P-256"
       "ffffffff00000001000000000000000000000000ffffffffffffffffffffffff"
       "5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b"
       "6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296"
       "4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5"
       "ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551"
       32)

let curve_p384 =
  lazy
    (make_curve "P-384"
       "fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff"
       "b3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef"
       "aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7"
       "3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f"
       "ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973"
       48)

type ec_point = bn * bn * bn (* Jacobian, Montgomery form *)

let ec_infinity c : ec_point = (f_one c.cp, f_one c.cp, f_zero c.cp)
let ec_is_infinity (_, _, z) = bn_is_zero z

let ec_double c ((x, y, z) : ec_point) : ec_point =
  if ec_is_infinity (x, y, z) || bn_is_zero y then ec_infinity c
  else begin
    let m = c.cp in
    let delta = f_sqr m z in
    let gamma = f_sqr m y in
    let beta = f_mul m x gamma in
    let alpha =
      let t = f_mul m (f_sub m x delta) (f_add m x delta) in
      f_add m (f_add m t t) t
    in
    let beta4 = f_add m (f_add m beta beta) (f_add m beta beta) in
    let beta8 = f_add m beta4 beta4 in
    let x' = f_sub m (f_sqr m alpha) beta8 in
    let z' =
      f_sub m (f_sub m (f_sqr m (f_add m y z)) gamma) delta
    in
    let gamma2 = f_sqr m gamma in
    let gamma2_8 =
      let g2 = f_add m gamma2 gamma2 in
      let g4 = f_add m g2 g2 in
      f_add m g4 g4
    in
    let y' = f_sub m (f_mul m alpha (f_sub m beta4 x')) gamma2_8 in
    (x', y', z')
  end

let ec_add c ((x1, y1, z1) : ec_point) ((x2, y2, z2) : ec_point) : ec_point =
  if ec_is_infinity (x1, y1, z1) then (x2, y2, z2)
  else if ec_is_infinity (x2, y2, z2) then (x1, y1, z1)
  else begin
    let m = c.cp in
    let z1z1 = f_sqr m z1 in
    let z2z2 = f_sqr m z2 in
    let u1 = f_mul m x1 z2z2 in
    let u2 = f_mul m x2 z1z1 in
    let s1 = f_mul m y1 (f_mul m z2 z2z2) in
    let s2 = f_mul m y2 (f_mul m z1 z1z1) in
    if bn_cmp u1 u2 = 0 then
      if bn_cmp s1 s2 <> 0 then ec_infinity c
      else ec_double c (x1, y1, z1)
    else begin
      let h = f_sub m u2 u1 in
      let h2 = f_add m h h in
      let i = f_sqr m h2 in
      let j = f_mul m h i in
      let r = f_add m (f_sub m s2 s1) (f_sub m s2 s1) in
      let v = f_mul m u1 i in
      let x3 = f_sub m (f_sub m (f_sqr m r) j) (f_add m v v) in
      let y3 =
        f_sub m (f_mul m r (f_sub m v x3))
          (f_add m (f_mul m s1 j) (f_mul m s1 j))
      in
      let z3 =
        f_mul m
          (f_sub m (f_sub m (f_sqr m (f_add m z1 z2)) z1z1) z2z2)
          h
      in
      (x3, y3, z3)
    end
  end

let ec_mul c (scalar : bn) (pt : ec_point) : ec_point =
  let result = ref (ec_infinity c) in
  for i = bn_bitlen scalar - 1 downto 0 do
    result := ec_double c !result;
    if bn_bit scalar i = 1 then result := ec_add c !result pt
  done;
  !result

let ec_to_affine c ((x, y, z) : ec_point) : (bn * bn) option =
  if ec_is_infinity (x, y, z) then None
  else begin
    let m = c.cp in
    let zinv = f_inv m z in
    let zinv2 = f_sqr m zinv in
    let ax = mont_from m (f_mul m x zinv2) in
    let ay = mont_from m (f_mul m y (f_mul m zinv2 zinv)) in
    Some (ax, ay)
  end

let ec_generator c : ec_point = (c.cgx, c.cgy, f_one c.cp)

let ec_pub_of_priv c d_bytes =
  let d = bn_of_bytes_be d_bytes c.cn.ml in
  match ec_to_affine c (ec_mul c d (ec_generator c)) with
  | None -> None
  | Some (x, y) ->
      Some
        ("\x04" ^ bn_to_bytes_be x c.cbytes ^ bn_to_bytes_be y c.cbytes)

let ec_parse_pub c point =
  if String.length point <> (2 * c.cbytes) + 1 || point.[0] <> '\x04' then
    None
  else begin
    let x_bytes = String.sub point 1 c.cbytes in
    let y_bytes = String.sub point (1 + c.cbytes) c.cbytes in
    let x_plain = bn_of_bytes_be x_bytes c.cp.ml in
    let y_plain = bn_of_bytes_be y_bytes c.cp.ml in
    if bn_cmp x_plain c.cp.mn >= 0 || bn_cmp y_plain c.cp.mn >= 0 then None
    else begin
      let m = c.cp in
      let x = mont_to m x_plain and y = mont_to m y_plain in
      let lhs = f_sqr m y in
      let rhs =
        f_add m
          (f_sub m (f_mul m (f_sqr m x) x)
             (f_add m (f_add m x x) x))
          c.cb
      in
      if bn_cmp lhs rhs <> 0 then None
      else Some (x, y, f_one m)
    end
  end

let ec_z_of_hash c hash =
  (* leftmost bitlen(n) bits of the hash *)
  let nbits = bn_bitlen c.cn.mn in
  let hbits = String.length hash * 8 in
  if hbits <= nbits then bn_of_bytes_be hash c.cn.ml
  else begin
    let nbytes = (nbits + 7) / 8 in
    let v = bn_of_bytes_be (String.sub hash 0 nbytes) c.cn.ml in
    let excess = (nbytes * 8) - nbits in
    if excess = 0 then v
    else begin
      (* shift right by excess (< 8) *)
      let out = Array.make c.cn.ml 0 in
      for i = 0 to c.cn.ml - 1 do
        let lo = v.(i) lsr excess in
        let hi =
          if i + 1 < c.cn.ml then
            (v.(i + 1) lsl (30 - excess)) land limb_mask
          else 0
        in
        out.(i) <- lo lor hi
      done;
      out
    end
  end

let der_encode_int bytes =
  let rec strip i =
    if i < String.length bytes - 1 && bytes.[i] = '\000' then strip (i + 1)
    else i
  in
  let body = String.sub bytes (strip 0) (String.length bytes - strip 0) in
  let body =
    if body <> "" && Char.code body.[0] >= 0x80 then "\000" ^ body else body
  in
  "\x02" ^ String.make 1 (Char.chr (String.length body)) ^ body

let ecdsa_sign c d_bytes hash_code msg rng =
  let hash = (hash_of_code hash_code) msg in
  let z = ec_z_of_hash c hash in
  let d = bn_of_bytes_be d_bytes c.cn.ml in
  let rec attempt tries =
    if tries <= 0 then None
    else begin
      let k_bytes = rng c.cbytes in
      let k = bn_of_bytes_be k_bytes c.cn.ml in
      if bn_is_zero k || bn_cmp k c.cn.mn >= 0 then attempt (tries - 1)
      else
        match ec_to_affine c (ec_mul c k (ec_generator c)) with
        | None -> attempt (tries - 1)
        | Some (x, _) ->
            let r = bn_reduce x c.cn.mn in
            if bn_is_zero r then attempt (tries - 1)
            else begin
              let kinv = bn_inv_prime c.cn k in
              let s =
                bn_mulmod c.cn kinv
                  (bn_addmod z (bn_mulmod c.cn r d) c.cn.mn)
              in
              if bn_is_zero s then attempt (tries - 1)
              else begin
                let half = Array.copy c.cn.mn in
                (* s > n/2  <=>  2s > n *)
                let s2 = bn_add_plain s s in
                let s =
                  if bn_cmp s2 half > 0 then bn_submod c.cn.mn s c.cn.mn
                  else s
                in
                let body =
                  der_encode_int (bn_to_bytes_be r c.cbytes)
                  ^ der_encode_int (bn_to_bytes_be s c.cbytes)
                in
                Some ("\x30" ^ String.make 1 (Char.chr (String.length body)) ^ body)
              end
            end
    end
  in
  attempt 100

(* DER parse is defined below; ecdsa_verify is after it. *)

(* ---- Ed25519 (RFC 8032), extended coordinates ---- *)

let ed_l_mont =
  lazy
    (mont_of_bytes_be
       (bytes_of_hex
          "1000000000000000000000000000000014def9dea2f79cd65812631a5cf5d3ed"))

let ed_d =
  lazy
    (let m = Lazy.force p25519_mont in
     f_of_bytes_be m
       (bytes_of_hex
          "52036cee2b6ffe738cc740797779e89800700a4d4141d8ab75eb4dca135978a3"))

let ed_i =
  lazy
    (let m = Lazy.force p25519_mont in
     f_of_bytes_be m
       (bytes_of_hex
          "2b8324804fc1df0b2b4d00993dfbd7a72f431806ad2fe478c4ee1b274a0ea0b0"))

type ed_point = bn * bn * bn * bn (* x, y, z, t in Montgomery form *)

let ed_base () : ed_point =
  let m = Lazy.force p25519_mont in
  let x =
    f_of_bytes_be m
      (bytes_of_hex
         "216936d3cd6e53fec0a4e231fdd6dc5c692cc7609525a7b2c9562d608f25d51a")
  in
  let y =
    f_of_bytes_be m
      (bytes_of_hex
         "6666666666666666666666666666666666666666666666666666666666666658")
  in
  (x, y, f_one m, f_mul m x y)

let ed_add ((x1, y1, z1, t1) : ed_point) ((x2, y2, z2, t2) : ed_point) :
    ed_point =
  let m = Lazy.force p25519_mont in
  let d = Lazy.force ed_d in
  let a_ = f_mul m (f_sub m y1 x1) (f_sub m y2 x2) in
  let b_ = f_mul m (f_add m y1 x1) (f_add m y2 x2) in
  let c_ =
    let dt = f_mul m d (f_mul m t1 t2) in
    f_add m dt dt
  in
  let d_ =
    let zz = f_mul m z1 z2 in
    f_add m zz zz
  in
  let e = f_sub m b_ a_ in
  let f = f_sub m d_ c_ in
  let g = f_add m d_ c_ in
  let h = f_add m b_ a_ in
  (f_mul m e f, f_mul m g h, f_mul m f g, f_mul m e h)

let ed_mul (scalar : bn) (pt : ed_point) : ed_point =
  let m = Lazy.force p25519_mont in
  let result =
    ref (f_zero m, f_one m, f_one m, f_zero m)
  in
  for i = 255 downto 0 do
    result := ed_add !result !result;
    if bn_bit scalar i = 1 then result := ed_add !result pt
  done;
  !result

let ed_encode ((x, y, z, _) : ed_point) : string =
  let m = Lazy.force p25519_mont in
  let zinv = f_inv m z in
  let xa = mont_from m (f_mul m x zinv) in
  let ya = mont_from m (f_mul m y zinv) in
  let b = Bytes.of_string (bn_to_bytes_le ya 32) in
  if xa.(0) land 1 = 1 then
    Bytes.set b 31 (Char.chr (Char.code (Bytes.get b 31) lor 0x80));
  Bytes.to_string b

let ed_decode (bytes : string) : ed_point option =
  if String.length bytes <> 32 then None
  else begin
    let m = Lazy.force p25519_mont in
    let sign = Char.code bytes.[31] lsr 7 in
    let yb = Bytes.of_string bytes in
    Bytes.set yb 31 (Char.chr (Char.code (Bytes.get yb 31) land 0x7f));
    let y_plain = bn_of_bytes_le (Bytes.to_string yb) m.ml in
    if bn_cmp y_plain m.mn >= 0 then None
    else begin
      let y = mont_to m y_plain in
      let d = Lazy.force ed_d in
      let y2 = f_sqr m y in
      let u = f_sub m y2 (f_one m) in
      let v = f_add m (f_mul m d y2) (f_one m) in
      let xx = f_mul m u (f_inv m v) in
      (* x = xx^((p+3)/8) *)
      let exp =
        bytes_of_hex
          "0ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe"
      in
      let x0 = f_pow m xx exp in
      let x =
        if bn_cmp (f_sqr m x0) xx = 0 then Some x0
        else begin
          let x1 = f_mul m x0 (Lazy.force ed_i) in
          if bn_cmp (f_sqr m x1) xx = 0 then Some x1 else None
        end
      in
      match x with
      | None -> None
      | Some x ->
          let x_plain = mont_from m x in
          if bn_is_zero x_plain && sign = 1 then None
          else begin
            let x =
              if x_plain.(0) land 1 <> sign then f_sub m (f_zero m) x
              else x
            in
            Some (x, y, f_one m, f_mul m x y)
          end
    end
  end

let ed_reduce512 (hash : string) : bn =
  let l = Lazy.force ed_l_mont in
  let result = ref (Array.make l.ml 0) in
  for i = 511 downto 0 do
    result := bn_addmod !result !result l.mn;
    let byte = Char.code hash.[i / 8] in
    if (byte lsr (i mod 8)) land 1 = 1 then
      result := bn_addmod !result (bn_of_int 1 l.ml) l.mn
  done;
  !result

let ed_clamp (hash : string) : bn =
  let m = Lazy.force p25519_mont in
  let b = Bytes.of_string (String.sub hash 0 32) in
  Bytes.set b 0 (Char.chr (Char.code (Bytes.get b 0) land 248));
  Bytes.set b 31 (Char.chr ((Char.code (Bytes.get b 31) land 127) lor 64));
  bn_of_bytes_le (Bytes.to_string b) m.ml

let ed_public_key seed =
  let h = sha512 seed in
  ed_encode (ed_mul (ed_clamp h) (ed_base ()))

let ed_sign seed msg =
  let h = sha512 seed in
  let a = ed_clamp h in
  let pk = ed_encode (ed_mul a (ed_base ())) in
  let r = ed_reduce512 (sha512 (String.sub h 32 32 ^ msg)) in
  let r_enc = ed_encode (ed_mul r (ed_base ())) in
  let k = ed_reduce512 (sha512 (r_enc ^ pk ^ msg)) in
  let l = Lazy.force ed_l_mont in
  let a_mod_l = bn_reduce a l.mn in
  let s = bn_addmod r (bn_mulmod l k a_mod_l) l.mn in
  r_enc ^ bn_to_bytes_le s 32

let ed_verify pk msg sig_bytes =
  if String.length sig_bytes <> 64 then false
  else
    match (ed_decode pk, ed_decode (String.sub sig_bytes 0 32)) with
    | None, _ | _, None -> false
    | Some a_pt, Some r_pt ->
        let l = Lazy.force ed_l_mont in
        let s = bn_of_bytes_le (String.sub sig_bytes 32 32) l.ml in
        if bn_cmp s l.mn >= 0 then false
        else begin
          let k =
            ed_reduce512
              (sha512 (String.sub sig_bytes 0 32 ^ pk ^ msg))
          in
          let lhs = ed_mul s (ed_base ()) in
          let rhs = ed_add r_pt (ed_mul k a_pt) in
          ed_encode lhs = ed_encode rhs
        end

(* ---- RSA: PSS signing/verification, PKCS#1 v1.5 verification ---- *)

type rsa_crt = {
  crt_p : mont;
  crt_q : mont;
  crt_dp : string;
  crt_dq : string;
  crt_qinv : bn;
  crt_q_bytes : string;
}

type rsa_key = {
  rsa_n_bytes : string;
  rsa_e_bytes : string;
  rsa_d_bytes : string;
  rsa_k : int; (* modulus length in bytes *)
  rsa_mont : mont;
  rsa_crt : rsa_crt option;
  rsa_pss_key : bool; (* SPKI algorithm id-RSASSA-PSS *)
}

let rsa_private_op key input =
  let k = key.rsa_k in
  let input =
    if String.length input < k then
      String.make (k - String.length input) '\000' ^ input
    else input
  in
  match key.rsa_crt with
  | None ->
      let base = bn_of_bytes_be input key.rsa_mont.ml in
      bn_to_bytes_be (bn_modexp key.rsa_mont base key.rsa_d_bytes) k
  | Some crt ->
      let c = bn_of_bytes_be input (max key.rsa_mont.ml crt.crt_p.ml) in
      let m1 =
        bn_modexp crt.crt_p (bn_reduce c crt.crt_p.mn) crt.crt_dp
      in
      let m2 =
        bn_modexp crt.crt_q (bn_reduce c crt.crt_q.mn) crt.crt_dq
      in
      let m2_mod_p = bn_reduce m2 crt.crt_p.mn in
      let diff = bn_submod m1 m2_mod_p crt.crt_p.mn in
      let h = bn_mulmod crt.crt_p crt.crt_qinv diff in
      let q_bn = bn_of_bytes_be crt.crt_q_bytes crt.crt_q.ml in
      let result = bn_add_plain m2 (bn_mul_plain h q_bn) in
      bn_to_bytes_be result k

let rsa_public_op n_bytes e_bytes input =
  let k = String.length n_bytes in
  let m = mont_of_bytes_be n_bytes in
  let base = bn_of_bytes_be input m.ml in
  if bn_cmp base m.mn >= 0 then None
  else Some (bn_to_bytes_be (bn_modexp m base e_bytes) k)

let rsa_pss_sign key hash_code msg rng =
  let hlen = hash_len_of_code hash_code in
  let n_bn = bn_of_bytes_be key.rsa_n_bytes key.rsa_mont.ml in
  let em_bits = bn_bitlen n_bn - 1 in
  let em_len = (em_bits + 7) / 8 in
  if em_len < (2 * hlen) + 2 then None
  else begin
    let digest = hash_of_code hash_code in
    let m_hash = digest msg in
    let salt = rng hlen in
    let h = digest (String.make 8 '\000' ^ m_hash ^ salt) in
    let ps_len = em_len - hlen - hlen - 2 in
    let db = String.make ps_len '\000' ^ "\x01" ^ salt in
    let mask = mgf1 hash_code h (em_len - hlen - 1) in
    let masked = Bytes.of_string (xor_bytes db mask) in
    let excess = (8 * em_len) - em_bits in
    if excess > 0 then
      Bytes.set masked 0
        (Char.chr
           (Char.code (Bytes.get masked 0)
            land (0xff lsr excess)));
    let em = Bytes.to_string masked ^ h ^ "\xbc" in
    Some (rsa_private_op key em)
  end

let rsa_pss_verify n_bytes e_bytes hash_code msg sig_bytes =
  let k = String.length n_bytes in
  if String.length sig_bytes <> k then false
  else
    match rsa_public_op n_bytes e_bytes sig_bytes with
    | None -> false
    | Some em_full ->
        let n_bn = bn_of_bytes_be n_bytes ((k * 8 + 29) / 30) in
        let em_bits = bn_bitlen n_bn - 1 in
        let em_len = (em_bits + 7) / 8 in
        let hlen = hash_len_of_code hash_code in
        if em_len < hlen + 2 then false
        else begin
          let lead = k - em_len in
          let lead_ok =
            let ok = ref true in
            for i = 0 to lead - 1 do
              if em_full.[i] <> '\000' then ok := false
            done;
            !ok
          in
          let em = String.sub em_full lead em_len in
          if not lead_ok || em.[em_len - 1] <> '\xbc' then false
          else begin
            let masked_db = String.sub em 0 (em_len - hlen - 1) in
            let h = String.sub em (em_len - hlen - 1) hlen in
            let excess = (8 * em_len) - em_bits in
            let top_ok =
              excess = 0
              || Char.code masked_db.[0] lsr (8 - excess) = 0
            in
            if not top_ok then false
            else begin
              let mask = mgf1 hash_code h (em_len - hlen - 1) in
              let db = Bytes.of_string (xor_bytes masked_db mask) in
              if excess > 0 then
                Bytes.set db 0
                  (Char.chr
                     (Char.code (Bytes.get db 0) land (0xff lsr excess)));
              let db = Bytes.to_string db in
              (* DB = PS(0x00..) || 0x01 || salt *)
              let rec find_one i =
                if i >= String.length db then None
                else if db.[i] = '\x01' then Some i
                else if db.[i] = '\000' then find_one (i + 1)
                else None
              in
              match find_one 0 with
              | None -> false
              | Some i ->
                  let salt =
                    String.sub db (i + 1) (String.length db - i - 1)
                  in
                  let digest = hash_of_code hash_code in
                  let h' =
                    digest (String.make 8 '\000' ^ digest msg ^ salt)
                  in
                  h' = h
            end
          end
        end

let rsa_pkcs1_verify n_bytes e_bytes hash_code msg sig_bytes =
  let k = String.length n_bytes in
  if String.length sig_bytes <> k then false
  else
    match rsa_public_op n_bytes e_bytes sig_bytes with
    | None -> false
    | Some em ->
        let prefix =
          match hash_code with
          | 0 -> bytes_of_hex "3031300d060960864801650304020105000420"
          | 1 -> bytes_of_hex "3041300d060960864801650304020205000430"
          | _ -> bytes_of_hex "3051300d060960864801650304020305000440"
        in
        let t = prefix ^ (hash_of_code hash_code) msg in
        let ps_len = k - String.length t - 3 in
        ps_len >= 8
        && em = "\x00\x01" ^ String.make ps_len '\xff' ^ "\x00" ^ t

let rsa_pkcs1_sign key hash_code msg =
  let k = key.rsa_k in
  let prefix =
    match hash_code with
    | 0 -> bytes_of_hex "3031300d060960864801650304020105000420"
    | 1 -> bytes_of_hex "3041300d060960864801650304020205000430"
    | _ -> bytes_of_hex "3051300d060960864801650304020305000440"
  in
  let t = prefix ^ (hash_of_code hash_code) msg in
  let ps_len = k - String.length t - 3 in
  if ps_len < 8 then None
  else
    Some
      (rsa_private_op key
         ("\x00\x01" ^ String.make ps_len '\xff' ^ "\x00" ^ t))

end

(* ---------- named groups (RFC 8446 4.2.7) ---------- *)

type named_group = {
  group_code : int;
  group_name : string;
  group_curve : Bear_ec.curve Lazy.t option;
  group_share_len : int;
}

let group_x25519 =
  { group_code = 0x001d; group_name = "x25519"; group_curve = None;
    group_share_len = 32 }

let group_secp256r1 =
  { group_code = 0x0017; group_name = "secp256r1";
    group_curve = Some Bear_ec.curve_p256; group_share_len = 65 }

let group_secp384r1 =
  { group_code = 0x0018; group_name = "secp384r1";
    group_curve = Some Bear_ec.curve_p384; group_share_len = 97 }

let group_secp521r1 =
  { group_code = 0x0019; group_name = "secp521r1"; group_curve = None;
    group_share_len = 133 }

let group_x448 =
  { group_code = 0x001e; group_name = "x448"; group_curve = None;
    group_share_len = 56 }

let named_groups =
  [ group_x25519; group_secp256r1; group_secp384r1; group_secp521r1;
    group_x448 ]

let named_group_of_code code =
  List.find_opt (fun group -> group.group_code = code) named_groups

(* ECDHE public share from a private scalar (injected entropy):
   uncompressed point 0x04 || X || Y for the NIST curves. *)
let ecdh_public_share group private_scalar =
  match group.group_curve with
  | None ->
      if group.group_code = group_x25519.group_code then
        Some (C.x25519_public_key private_scalar)
      else None
  | Some curve -> Bear_ec.ec_pub_of_priv (Lazy.force curve) private_scalar

(* ECDHE shared secret: x-coordinate only, fixed length
   (RFC 8446 7.4.2).  The peer share is validated on-curve and
   in-range by ec_parse_pub; the result must not be the point at
   infinity (SEC 1 3.3.2 contributory check). *)
let ecdh_shared_secret group ~private_scalar ~peer_share =
  match group.group_curve with
  | None ->
      if group.group_code = group_x25519.group_code then
        C.x25519_shared_secret ~private_key:private_scalar
          ~peer_public:peer_share
      else Error ("unsupported named group " ^ group.group_name)
  | Some curve_lazy ->
      let curve = Lazy.force curve_lazy in
      (match Bear_ec.ec_parse_pub curve peer_share with
       | None -> Error "peer EC share is not a valid curve point"
       | Some peer_point ->
           let scalar =
             Bear_ec.bn_of_bytes_be private_scalar curve.Bear_ec.cn.Bear_ec.ml
           in
           if Bear_ec.bn_is_zero scalar
              || Bear_ec.bn_cmp scalar curve.Bear_ec.cn.Bear_ec.mn >= 0
           then Error "EC private scalar out of range"
           else
             (match
                Bear_ec.ec_to_affine curve
                  (Bear_ec.ec_mul curve scalar peer_point)
              with
              | None -> Error "ECDH result is the point at infinity"
              | Some (x, _y) ->
                  Ok (Bear_ec.bn_to_bytes_be x curve.Bear_ec.cbytes)))

(* ---------- ECDSA verify (FIPS 186-4 6.4) ---------- *)

(* DER Ecdsa-Sig-Value ::= SEQUENCE { r INTEGER, s INTEGER }.
   Strict-ish: positive integers, no trailing bytes, lengths in
   short form or one-byte long form (signatures here are at most
   104 bytes of content). *)
let der_parse_ecdsa_signature signature =
  let len = String.length signature in
  let read_length pos =
    if pos >= len then None
    else
      let byte = Char.code signature.[pos] in
      if byte < 0x80 then Some (byte, pos + 1)
      else if byte = 0x81 && pos + 1 < len then
        Some (Char.code signature.[pos + 1], pos + 2)
      else None
  in
  let read_integer pos =
    if pos >= len || signature.[pos] <> '\x02' then None
    else
      match read_length (pos + 1) with
      | None -> None
      | Some (size, start) ->
          if size = 0 || start + size > len then None
          else
            let body = String.sub signature start size in
            (* reject negative and non-minimal encodings *)
            if Char.code body.[0] >= 0x80 then None
            else if
              size > 1 && body.[0] = '\000'
              && Char.code body.[1] < 0x80
            then None
            else Some (body, start + size)
  in
  if len < 2 || signature.[0] <> '\x30' then None
  else
    match read_length 1 with
    | None -> None
    | Some (size, start) ->
        if start + size <> len then None
        else
          (match read_integer start with
           | None -> None
           | Some (r, pos) ->
               (match read_integer pos with
                | None -> None
                | Some (s, pos) ->
                    if pos <> len then None else Some (r, s)))

(* Verify with the public point in uncompressed form.  [hash] is
   the already-computed message digest (the scheme's hash). *)
let ecdsa_verify group ~public_point ~hash ~signature =
  match group.group_curve with
  | None -> false
  | Some curve_lazy ->
      let curve = Lazy.force curve_lazy in
      (match
         ( Bear_ec.ec_parse_pub curve public_point,
           der_parse_ecdsa_signature signature )
       with
       | None, _ | _, None -> false
       | Some public_point, Some (r_bytes, s_bytes) ->
           let order = curve.Bear_ec.cn in
           let r = Bear_ec.bn_of_bytes_be r_bytes order.Bear_ec.ml in
           let s = Bear_ec.bn_of_bytes_be s_bytes order.Bear_ec.ml in
           if
             Bear_ec.bn_is_zero r || Bear_ec.bn_is_zero s
             || Bear_ec.bn_cmp r order.Bear_ec.mn >= 0
             || Bear_ec.bn_cmp s order.Bear_ec.mn >= 0
           then false
           else begin
             (* w = s^-1 mod n; u1 = e*w, u2 = r*w (mod n) *)
             let s_inv = Bear_ec.bn_inv_prime order s in
             let e =
               let e = ref (Bear_ec.ec_z_of_hash curve hash) in
               while Bear_ec.bn_cmp !e order.Bear_ec.mn >= 0 do
                 e :=
                   Bear_ec.bn_submod !e order.Bear_ec.mn
                     order.Bear_ec.mn
               done;
               !e
             in
             let mul_mod_n a b = Bear_ec.bn_mulmod order a b in
             let u1 = mul_mod_n e s_inv in
             let u2 = mul_mod_n r s_inv in
             let point =
               Bear_ec.ec_add curve
                 (Bear_ec.ec_mul curve u1 (Bear_ec.ec_generator curve))
                 (Bear_ec.ec_mul curve u2 public_point)
             in
             match Bear_ec.ec_to_affine curve point with
             | None -> false
             | Some (x, _y) ->
                 let v =
                   if Bear_ec.bn_cmp x order.Bear_ec.mn >= 0 then
                     Bear_ec.bn_submod x order.Bear_ec.mn order.Bear_ec.mn
                   else x
                 in
                 Bear_ec.bn_cmp v r = 0
           end)

(* ---------- scheme dispatch ---------- *)

type public_key =
  | Key_ec of named_group * string (* group, uncompressed point *)
  | Key_rsa of string * string (* modulus, exponent (big-endian) *)
  | Key_ed25519 of string

(* Verify a CertificateVerify / handshake signature: [message]
   is the signed content (see C.certificate_verify_content for
   TLS 1.3), hashed here with the scheme's hash where the scheme
   has one.  RSA-PSS salt length equals the hash length, as
   RFC 8446 4.2.3 requires for rsa_pss_rsae_*. *)
let verify_signature_scheme scheme_code ~key ~message ~signature =
  match C.signature_scheme_of_code scheme_code with
  | None -> Error "unknown signature scheme"
  | Some scheme -> (
      match (scheme.C.sig_name, key) with
      | "ecdsa_secp256r1_sha256", Key_ec (group, point)
        when group.group_code = group_secp256r1.group_code ->
          Ok
            (ecdsa_verify group ~public_point:point
               ~hash:(C.sha256 message) ~signature)
      | "ecdsa_secp384r1_sha384", Key_ec (group, point)
        when group.group_code = group_secp384r1.group_code ->
          Ok
            (ecdsa_verify group ~public_point:point
               ~hash:(C.sha384 message) ~signature)
      | "ed25519", Key_ed25519 public_key ->
          Ok (Bear_ec.ed_verify public_key message signature)
      | ( ("rsa_pss_rsae_sha256" | "rsa_pss_pss_sha256"),
          Key_rsa (modulus, exponent) ) ->
          Ok
            (Bear_ec.rsa_pss_verify modulus exponent 0 message signature)
      | ( ("rsa_pss_rsae_sha384" | "rsa_pss_pss_sha384"),
          Key_rsa (modulus, exponent) ) ->
          Ok
            (Bear_ec.rsa_pss_verify modulus exponent 1 message signature)
      | ( ("rsa_pss_rsae_sha512" | "rsa_pss_pss_sha512"),
          Key_rsa (modulus, exponent) ) ->
          Ok
            (Bear_ec.rsa_pss_verify modulus exponent 2 message signature)
      | "rsa_pkcs1_sha256", Key_rsa (modulus, exponent) ->
          Ok
            (Bear_ec.rsa_pkcs1_verify modulus exponent 0 message
               signature)
      | "rsa_pkcs1_sha384", Key_rsa (modulus, exponent) ->
          Ok
            (Bear_ec.rsa_pkcs1_verify modulus exponent 1 message
               signature)
      | "rsa_pkcs1_sha512", Key_rsa (modulus, exponent) ->
          Ok
            (Bear_ec.rsa_pkcs1_verify modulus exponent 2 message
               signature)
      | name, _ ->
          Error ("signature scheme " ^ name ^ " does not match key type"))

let ec_remaining_long_tail =
  [ "secp521r1 ECDHE/ECDSA and x448/ed448 (registered, not \
     negotiated by the rustls default provider)";
    "ECDSA signing / private-key operations (client-auth path, \
     provider track; verify side is here)";
    "constant-time scalar multiplication (carried bodies are \
     variable-time, as in sqrequest)" ]
