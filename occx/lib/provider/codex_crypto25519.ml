(* Curve25519-family crypto for agent identity.
   Upstream: agent-identity/src/lib.rs (ed25519-dalek signing,
   crypto_box sealed task id), login/src/auth/agent_identity.rs.
   Reuse: field arithmetic mechanism is ococ lib/x25519.ml (16-bit
   limbs mod 2^255-19, Montgomery ladder) carried over and extended
   with twisted-Edwards point ops; Poly1305 from Codex_age.
   SHA-512/Blake2b/XSalsa20 are the standard constructions those
   crates use. Not constant-time, same caveat as ococ cores. *)

(* ---------- SHA-512 ---------- *)

let sha512_k =
  [| 0x428a2f98d728ae22L; 0x7137449123ef65cdL; 0xb5c0fbcfec4d3b2fL;
     0xe9b5dba58189dbbcL; 0x3956c25bf348b538L; 0x59f111f1b605d019L;
     0x923f82a4af194f9bL; 0xab1c5ed5da6d8118L; 0xd807aa98a3030242L;
     0x12835b0145706fbeL; 0x243185be4ee4b28cL; 0x550c7dc3d5ffb4e2L;
     0x72be5d74f27b896fL; 0x80deb1fe3b1696b1L; 0x9bdc06a725c71235L;
     0xc19bf174cf692694L; 0xe49b69c19ef14ad2L; 0xefbe4786384f25e3L;
     0xfc19dc68b8cd5b5L; 0x240ca1cc77ac9c65L; 0x2de92c6f592b0275L;
     0x4a7484aa6ea6e483L; 0x5cb0a9dcbd41fbd4L; 0x76f988da831153b5L;
     0x983e5152ee66dfabL; 0xa831c66d2db43210L; 0xb00327c898fb213fL;
     0xbf597fc7beef0ee4L; 0xc6e00bf33da88fc2L; 0xd5a79147930aa725L;
     0x6ca6351e003826fL; 0x142929670a0e6e70L; 0x27b70a8546d22ffcL;
     0x2e1b21385c26c926L; 0x4d2c6dfc5ac42aedL; 0x53380d139d95b3dfL;
     0x650a73548baf63deL; 0x766a0abb3c77b2a8L; 0x81c2c92e47edaee6L;
     0x92722c851482353bL; 0xa2bfe8a14cf10364L; 0xa81a664bbc423001L;
     0xc24b8b70d0f89791L; 0xc76c51a30654be30L; 0xd192e819d6ef5218L;
     0xd69906245565a910L; 0xf40e35855771202aL; 0x106aa07032bbd1b8L;
     0x19a4c116b8d2d0c8L; 0x1e376c085141ab53L; 0x2748774cdf8eeb99L;
     0x34b0bcb5e19b48a8L; 0x391c0cb3c5c95a63L; 0x4ed8aa4ae3418acbL;
     0x5b9cca4f7763e373L; 0x682e6ff3d6b2b8a3L; 0x748f82ee5defb2fcL;
     0x78a5636f43172f60L; 0x84c87814a1f0ab72L; 0x8cc702081a6439ecL;
     0x90befffa23631e28L; 0xa4506cebde82bde9L; 0xbef9a3f7b2c67915L;
     0xc67178f2e372532bL; 0xca273eceea26619cL; 0xd186b8c721c0c207L;
     0xeada7dd6cde0eb1eL; 0xf57d4f7fee6ed178L; 0x6f067aa72176fbaL;
     0xa637dc5a2c898a6L; 0x113f9804bef90daeL; 0x1b710b35131c471bL;
     0x28db77f523047d84L; 0x32caab7b40c72493L; 0x3c9ebe0a15c9bebcL;
     0x431d67c49c100d4cL; 0x4cc5d4becb3e42b6L; 0x597f299cfc657e2aL;
     0x5fcb6fab3ad6faecL; 0x6c44198c4a475817L |]

let sha512_h0 =
  [| 0x6a09e667f3bcc908L; 0xbb67ae8584caa73bL; 0x3c6ef372fe94f82bL;
     0xa54ff53a5f1d36f1L; 0x510e527fade682d1L; 0x9b05688c2b3e6c1fL;
     0x1f83d9abfb41bd6bL; 0x5be0cd19137e2179L |]

let rotr64 x n =
  Int64.logor (Int64.shift_right_logical x n) (Int64.shift_left x (64 - n))

let sha512 msg =
  let n = String.length msg in
  let bitlen = Int64.mul (Int64.of_int n) 8L in
  let padded_len = ((n + 17 + 127) / 128) * 128 in
  let buf = Bytes.make padded_len '\x00' in
  Bytes.blit_string msg 0 buf 0 n;
  Bytes.set buf n '\x80';
  for i = 0 to 7 do
    Bytes.set buf (padded_len - 1 - i)
      (Char.chr (Int64.to_int (Int64.shift_right_logical bitlen (8 * i)) land 0xff))
  done;
  let h = Array.copy sha512_h0 in
  let w = Array.make 80 0L in
  let load64 off =
    let v = ref 0L in
    for i = 0 to 7 do
      v :=
        Int64.logor (Int64.shift_left !v 8)
          (Int64.of_int (Char.code (Bytes.get buf (off + i))))
    done;
    !v
  in
  for block = 0 to (padded_len / 128) - 1 do
    for i = 0 to 15 do w.(i) <- load64 ((block * 128) + (i * 8)) done;
    for i = 16 to 79 do
      let s0 =
        Int64.logxor (rotr64 w.(i - 15) 1)
          (Int64.logxor (rotr64 w.(i - 15) 8)
             (Int64.shift_right_logical w.(i - 15) 7))
      in
      let s1 =
        Int64.logxor (rotr64 w.(i - 2) 19)
          (Int64.logxor (rotr64 w.(i - 2) 61)
             (Int64.shift_right_logical w.(i - 2) 6))
      in
      w.(i) <-
        Int64.add w.(i - 16)
          (Int64.add s0 (Int64.add w.(i - 7) s1))
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3)
    and e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 79 do
      let s1 =
        Int64.logxor (rotr64 !e 14) (Int64.logxor (rotr64 !e 18) (rotr64 !e 41))
      in
      let ch =
        Int64.logxor (Int64.logand !e !f)
          (Int64.logand (Int64.lognot !e) !g)
      in
      let t1 =
        Int64.add !hh
          (Int64.add s1 (Int64.add ch (Int64.add sha512_k.(i) w.(i))))
      in
      let s0 =
        Int64.logxor (rotr64 !a 28) (Int64.logxor (rotr64 !a 34) (rotr64 !a 39))
      in
      let maj =
        Int64.logxor (Int64.logand !a !b)
          (Int64.logxor (Int64.logand !a !c) (Int64.logand !b !c))
      in
      let t2 = Int64.add s0 maj in
      hh := !g; g := !f; f := !e; e := Int64.add !d t1;
      d := !c; c := !b; b := !a; a := Int64.add t1 t2
    done;
    h.(0) <- Int64.add h.(0) !a; h.(1) <- Int64.add h.(1) !b;
    h.(2) <- Int64.add h.(2) !c; h.(3) <- Int64.add h.(3) !d;
    h.(4) <- Int64.add h.(4) !e; h.(5) <- Int64.add h.(5) !f;
    h.(6) <- Int64.add h.(6) !g; h.(7) <- Int64.add h.(7) !hh
  done;
  String.init 64 (fun i ->
      let v = h.(i / 8) in
      Char.chr
        (Int64.to_int (Int64.shift_right_logical v (56 - (8 * (i mod 8)))) land 0xff))

(* ---------- field mod 2^255-19 (ococ lib/x25519.ml mechanism) ---------- *)

type fe = int array

let p : fe =
  let a = Array.make 16 0xffff in
  a.(0) <- 0xffed;
  a.(15) <- 0x7fff;
  a

let fe_zero () : fe = Array.make 16 0
let fe_one () : fe = let a = fe_zero () in a.(0) <- 1; a
let fe_copy (a : fe) : fe = Array.copy a
let fe_of_int n = let a = fe_zero () in a.(0) <- n land 0xffff; a.(1) <- (n lsr 16) land 0xffff; a

let fe_compare (a : fe) (b : fe) =
  let rec loop i =
    if i < 0 then 0
    else if a.(i) <> b.(i) then compare a.(i) b.(i)
    else loop (i - 1)
  in
  loop 15

let fe_sub_raw (a : fe) (b : fe) : fe =
  let r = fe_zero () in
  let borrow = ref 0 in
  for i = 0 to 15 do
    let v = a.(i) - b.(i) - !borrow in
    if v < 0 then begin r.(i) <- v + 65536; borrow := 1 end
    else begin r.(i) <- v; borrow := 0 end
  done;
  r

let fe_add (a : fe) (b : fe) : fe =
  let r = fe_zero () in
  let carry = ref 0 in
  for i = 0 to 15 do
    let v = a.(i) + b.(i) + !carry in
    r.(i) <- v land 0xffff;
    carry := v lsr 16
  done;
  let r =
    if !carry = 0 then r
    else begin
      let r = fe_copy r in
      let carry = ref 38 in
      for i = 0 to 15 do
        let v = r.(i) + !carry in
        r.(i) <- v land 0xffff;
        carry := v lsr 16
      done;
      r
    end
  in
  if fe_compare r p >= 0 then fe_sub_raw r p else r

let fe_sub (a : fe) (b : fe) : fe =
  if fe_compare a b >= 0 then fe_sub_raw a b
  else begin
    let sum = fe_zero () in
    let carry = ref 0 in
    for i = 0 to 15 do
      let v = a.(i) + p.(i) + !carry in
      sum.(i) <- v land 0xffff;
      carry := v lsr 16
    done;
    fe_sub_raw sum b
  end

let fe_neg a = fe_sub (fe_zero ()) a

let fe_mul (a : fe) (b : fe) : fe =
  let prod = Array.make 32 0 in
  for i = 0 to 15 do
    for j = 0 to 15 do
      prod.(i + j) <- prod.(i + j) + (a.(i) * b.(j))
    done
  done;
  let normalize limbs =
    let carry = ref 0 in
    Array.iteri
      (fun i v ->
        let v = v + !carry in
        limbs.(i) <- v land 0xffff;
        carry := v lsr 16)
      limbs;
    !carry
  in
  ignore (normalize prod);
  let folded = Array.make 17 0 in
  for i = 0 to 15 do
    folded.(i) <- prod.(i) + (38 * prod.(i + 16))
  done;
  let carry = normalize folded in
  let result = Array.sub folded 0 16 in
  let extra = (folded.(16) + (carry lsl 16)) * 38 in
  let carry = ref extra in
  for i = 0 to 15 do
    let v = result.(i) + !carry in
    result.(i) <- v land 0xffff;
    carry := v lsr 16
  done;
  if !carry <> 0 then begin
    let carry = ref (!carry * 38) in
    for i = 0 to 15 do
      let v = result.(i) + !carry in
      result.(i) <- v land 0xffff;
      carry := v lsr 16
    done
  end;
  (* result < 2^256 = 2p + 38, so one conditional
     subtraction can still leave a value in [p, p+38):
     subtract again to reach the canonical representative
     (observed as [L]B encoding y = p+1 instead of 1) *)
  let result =
    if fe_compare result p >= 0 then fe_sub_raw result p else result
  in
  if fe_compare result p >= 0 then fe_sub_raw result p else result

let fe_sqr a = fe_mul a a

let fe_pow a exp_bytes =
  (* exp as little-endian bytes *)
  let result = ref (fe_one ()) in
  let acc = ref (fe_copy a) in
  let bits = String.length exp_bytes * 8 in
  for i = 0 to bits - 1 do
    let bit = (Char.code exp_bytes.[i / 8] lsr (i mod 8)) land 1 in
    if bit = 1 then result := fe_mul !result !acc;
    acc := fe_sqr !acc
  done;
  !result

let fe_inv a =
  (* p-2 = 2^255-21 *)
  let exp = Bytes.make 32 '\xff' in
  Bytes.set exp 0 '\xeb';
  Bytes.set exp 31 '\x7f';
  fe_pow a (Bytes.to_string exp)

let fe_decode s =
  if String.length s <> 32 then invalid_arg "fe_decode: must be 32 bytes";
  let a = fe_zero () in
  for i = 0 to 15 do
    a.(i) <- Char.code s.[2 * i] lor (Char.code s.[(2 * i) + 1] lsl 8)
  done;
  a.(15) <- a.(15) land 0x7fff;
  if fe_compare a p >= 0 then fe_sub_raw a p else a

let fe_encode (a : fe) : string =
  let buf = Bytes.make 32 '\x00' in
  for i = 0 to 15 do
    Bytes.set buf (2 * i) (Char.chr (a.(i) land 0xff));
    Bytes.set buf ((2 * i) + 1) (Char.chr (a.(i) lsr 8))
  done;
  Bytes.to_string buf

let fe_is_zero a = fe_compare a (fe_zero ()) = 0
let fe_equal a b = fe_compare a b = 0

(* X25519 ladder (ococ lib/x25519.ml scalar_mult) *)
let x25519 ~scalar ~u =
  if String.length scalar <> 32 || String.length u <> 32 then
    invalid_arg "x25519: scalar and u must be 32 bytes";
  let scalar_bytes = Array.init 32 (fun i -> Char.code scalar.[i]) in
  scalar_bytes.(0) <- scalar_bytes.(0) land 248;
  scalar_bytes.(31) <- (scalar_bytes.(31) land 127) lor 64;
  let x1 = fe_decode u in
  let x2 = ref (fe_one ()) and z2 = ref (fe_zero ())
  and x3 = ref (fe_copy x1) and z3 = ref (fe_one ()) in
  let swap = ref 0 in
  let a24 = fe_of_int 121665 in
  let cswap bit a b =
    if bit = 1 then begin let tmp = !a in a := !b; b := tmp end
  in
  for t = 254 downto 0 do
    let bit = (scalar_bytes.(t / 8) lsr (t mod 8)) land 1 in
    swap := !swap lxor bit;
    cswap !swap x2 x3;
    cswap !swap z2 z3;
    swap := bit;
    let a = fe_add !x2 !z2 in
    let aa = fe_sqr a in
    let b = fe_sub !x2 !z2 in
    let bb = fe_sqr b in
    let e = fe_sub aa bb in
    let c = fe_add !x3 !z3 in
    let d = fe_sub !x3 !z3 in
    let da = fe_mul d a in
    let cb = fe_mul c b in
    x3 := fe_sqr (fe_add da cb);
    z3 := fe_mul x1 (fe_sqr (fe_sub da cb));
    x2 := fe_mul aa bb;
    z2 := fe_mul e (fe_add aa (fe_mul a24 e))
  done;
  cswap !swap x2 x3;
  cswap !swap z2 z3;
  fe_encode (fe_mul !x2 (fe_inv !z2))

let x25519_base scalar =
  let base = Bytes.make 32 '\x00' in
  Bytes.set base 0 '\x09';
  x25519 ~scalar ~u:(Bytes.to_string base)

(* ---------- generic bignum mod (16-bit limbs, for L and RSA) ---------- *)

(* little-endian limb arrays, trimmed *)
let bn_trim a =
  let n = ref (Array.length a) in
  while !n > 1 && a.(!n - 1) = 0 do decr n done;
  Array.sub a 0 !n

let bn_of_bytes_le s =
  let n = (String.length s + 1) / 2 in
  let a = Array.make n 0 in
  for i = 0 to String.length s - 1 do
    a.(i / 2) <- a.(i / 2) lor (Char.code s.[i] lsl (8 * (i mod 2)))
  done;
  bn_trim a

let bn_of_bytes_be s =
  let rev = String.init (String.length s) (fun i -> s.[String.length s - 1 - i]) in
  bn_of_bytes_le rev

let bn_to_bytes_le a len =
  String.init len (fun i ->
      let limb = if i / 2 < Array.length a then a.(i / 2) else 0 in
      Char.chr ((limb lsr (8 * (i mod 2))) land 0xff))

let bn_compare a b =
  let a = bn_trim a and b = bn_trim b in
  if Array.length a <> Array.length b then compare (Array.length a) (Array.length b)
  else
    let rec loop i =
      if i < 0 then 0
      else if a.(i) <> b.(i) then compare a.(i) b.(i)
      else loop (i - 1)
    in
    loop (Array.length a - 1)

let bn_sub a b =
  (* a >= b *)
  let r = Array.make (Array.length a) 0 in
  let borrow = ref 0 in
  for i = 0 to Array.length a - 1 do
    let bv = if i < Array.length b then b.(i) else 0 in
    let v = a.(i) - bv - !borrow in
    if v < 0 then begin r.(i) <- v + 65536; borrow := 1 end
    else begin r.(i) <- v; borrow := 0 end
  done;
  bn_trim r

let bn_add a b =
  let n = max (Array.length a) (Array.length b) + 1 in
  let r = Array.make n 0 in
  let carry = ref 0 in
  for i = 0 to n - 1 do
    let av = if i < Array.length a then a.(i) else 0 in
    let bv = if i < Array.length b then b.(i) else 0 in
    let v = av + bv + !carry in
    r.(i) <- v land 0xffff;
    carry := v lsr 16
  done;
  bn_trim r

let bn_mul a b =
  let r = Array.make (Array.length a + Array.length b) 0 in
  for i = 0 to Array.length a - 1 do
    let carry = ref 0 in
    for j = 0 to Array.length b - 1 do
      let v = r.(i + j) + (a.(i) * b.(j)) + !carry in
      r.(i + j) <- v land 0xffff;
      carry := v lsr 16
    done;
    r.(i + Array.length b) <- r.(i + Array.length b) + !carry
  done;
  bn_trim r

let bn_bit_length a =
  let a = bn_trim a in
  let top = a.(Array.length a - 1) in
  let rec bits v acc = if v = 0 then acc else bits (v lsr 1) (acc + 1) in
  ((Array.length a - 1) * 16) + bits top 0

let bn_shift_left a shift =
  let limb_shift = shift / 16 and bit_shift = shift mod 16 in
  let r = Array.make (Array.length a + limb_shift + 1) 0 in
  for i = 0 to Array.length a - 1 do
    let v = a.(i) lsl bit_shift in
    r.(i + limb_shift) <- r.(i + limb_shift) lor (v land 0xffff);
    r.(i + limb_shift + 1) <- r.(i + limb_shift + 1) lor (v lsr 16)
  done;
  bn_trim r

let bn_mod a m =
  let a = ref (bn_trim a) in
  if bn_compare !a m < 0 then !a
  else begin
    let shift = bn_bit_length !a - bn_bit_length m in
    for s = shift downto 0 do
      let shifted = bn_shift_left m s in
      if bn_compare !a shifted >= 0 then a := bn_sub !a shifted
    done;
    !a
  end

let bn_modmul a b m = bn_mod (bn_mul a b) m

let bn_modpow base exp m =
  (* exp little-endian bytes *)
  let result = ref [| 1 |] in
  let acc = ref (bn_mod base m) in
  let bits = String.length exp * 8 in
  for i = 0 to bits - 1 do
    let bit = (Char.code exp.[i / 8] lsr (i mod 8)) land 1 in
    if bit = 1 then result := bn_modmul !result !acc m;
    acc := bn_modmul !acc !acc m
  done;
  !result

(* ---------- Ed25519 ---------- *)

(* L = 2^252 + 27742317777372353535851937790883648493 *)
let ed_l_bytes =
  let b = Bytes.make 32 '\x00' in
  let low =
    [ 0xed; 0xd3; 0xf5; 0x5c; 0x1a; 0x63; 0x12; 0x58; 0xd6; 0x9c; 0xf7;
      0xa2; 0xde; 0xf9; 0xde; 0x14 ]
  in
  List.iteri (fun i v -> Bytes.set b i (Char.chr v)) low;
  Bytes.set b 31 '\x10';
  Bytes.to_string b

let ed_l = bn_of_bytes_le ed_l_bytes

let ed_d =
  (* -121665/121666 mod p *)
  fe_neg (fe_mul (fe_of_int 121665) (fe_inv (fe_of_int 121666)))

let ed_i =
  (* sqrt(-1) = 2^((p-1)/4) *)
  let exp = Bytes.make 32 '\xff' in
  Bytes.set exp 0 '\xfb';
  Bytes.set exp 31 '\x1f';
  fe_pow (fe_of_int 2) (Bytes.to_string exp)

type ed_point = { x : fe; y : fe; z : fe; t : fe }

let ed_identity =
  { x = fe_zero (); y = fe_one (); z = fe_one (); t = fe_zero () }

let ed_add p1 p2 =
  let a = fe_mul (fe_sub p1.y p1.x) (fe_sub p2.y p2.x) in
  let b = fe_mul (fe_add p1.y p1.x) (fe_add p2.y p2.x) in
  let c = fe_mul (fe_mul (fe_of_int 2) ed_d) (fe_mul p1.t p2.t) in
  let d = fe_mul (fe_of_int 2) (fe_mul p1.z p2.z) in
  let e = fe_sub b a in
  let f = fe_sub d c in
  let g = fe_add d c in
  let h = fe_add b a in
  { x = fe_mul e f; y = fe_mul g h; t = fe_mul e h; z = fe_mul f g }

let ed_scalarmult point scalar_bytes =
  let result = ref ed_identity in
  let acc = ref point in
  let bits = String.length scalar_bytes * 8 in
  for i = 0 to bits - 1 do
    let bit = (Char.code scalar_bytes.[i / 8] lsr (i mod 8)) land 1 in
    if bit = 1 then result := ed_add !result !acc;
    acc := ed_add !acc !acc
  done;
  !result

let ed_recover_x y sign =
  (* x^2 = (y^2-1)/(d y^2+1) *)
  let y2 = fe_sqr y in
  let u = fe_sub y2 (fe_one ()) in
  let v = fe_add (fe_mul ed_d y2) (fe_one ()) in
  let xx = fe_mul u (fe_inv v) in
  (* x = xx^((p+3)/8) *)
  let exp = Bytes.make 32 '\xff' in
  Bytes.set exp 0 '\xfe';
  Bytes.set exp 31 '\x0f';
  let x = fe_pow xx (Bytes.to_string exp) in
  let x =
    if fe_equal (fe_sqr x) xx then x
    else if fe_equal (fe_sqr (fe_mul x ed_i)) xx then fe_mul x ed_i
    else x
  in
  if not (fe_equal (fe_sqr x) xx) then None
  else if fe_is_zero x && sign = 1 then
    (* negative zero: curve25519-dalek decompress rejects
       x = 0 with the sign bit set *)
    None
  else
    let x_sign = Char.code (fe_encode x).[0] land 1 in
    if x_sign <> sign then Some (fe_neg x) else Some x

let ed_base =
  let y = fe_mul (fe_of_int 4) (fe_inv (fe_of_int 5)) in
  match ed_recover_x y 0 with
  | Some x -> { x; y; z = fe_one (); t = fe_mul x y }
  | None -> ed_identity

let ed_encode_point point =
  let zinv = fe_inv point.z in
  let x = fe_mul point.x zinv in
  let y = fe_mul point.y zinv in
  let bytes = Bytes.of_string (fe_encode y) in
  if Char.code (fe_encode x).[0] land 1 = 1 then
    Bytes.set bytes 31 (Char.chr (Char.code (Bytes.get bytes 31) lor 0x80));
  Bytes.to_string bytes

let ed_decode_point s =
  if String.length s <> 32 then None
  else
    let sign = (Char.code s.[31] lsr 7) land 1 in
    let y = fe_decode s in
    match ed_recover_x y sign with
    | None -> None
    | Some x -> Some { x; y; z = fe_one (); t = fe_mul x y }

let ed_clamp hash_first_half =
  let b = Bytes.of_string hash_first_half in
  Bytes.set b 0 (Char.chr (Char.code (Bytes.get b 0) land 248));
  Bytes.set b 31 (Char.chr ((Char.code (Bytes.get b 31) land 63) lor 64));
  Bytes.to_string b

let ed_public_key seed =
  if String.length seed <> 32 then
    invalid_arg "ed_public_key: seed must be 32 bytes";
  let h = sha512 seed in
  let a = ed_clamp (String.sub h 0 32) in
  ed_encode_point (ed_scalarmult ed_base a)

let ed_sign seed message =
  if String.length seed <> 32 then
    invalid_arg "ed_sign: seed must be 32 bytes";
  let h = sha512 seed in
  let a_bytes = ed_clamp (String.sub h 0 32) in
  let prefix = String.sub h 32 32 in
  let public = ed_encode_point (ed_scalarmult ed_base a_bytes) in
  let r_hash = sha512 (prefix ^ message) in
  let r = bn_mod (bn_of_bytes_le r_hash) ed_l in
  let r_bytes = bn_to_bytes_le r 32 in
  let r_point = ed_scalarmult ed_base r_bytes in
  let r_encoded = ed_encode_point r_point in
  let k_hash = sha512 (r_encoded ^ public ^ message) in
  let k = bn_mod (bn_of_bytes_le k_hash) ed_l in
  let a = bn_of_bytes_le a_bytes in
  let s = bn_mod (bn_add r (bn_mul k a)) ed_l in
  r_encoded ^ bn_to_bytes_le s 32

let ed_verify public message signature =
  if String.length public <> 32 || String.length signature <> 64 then false
  else
    let r_encoded = String.sub signature 0 32 in
    let s_bytes = String.sub signature 32 32 in
    let s = bn_of_bytes_le s_bytes in
    if bn_compare s ed_l >= 0 then false
    else
      match (ed_decode_point public, ed_decode_point r_encoded) with
      | Some a_point, Some r_point ->
          let k_hash = sha512 (r_encoded ^ public ^ message) in
          let k = bn_mod (bn_of_bytes_le k_hash) ed_l in
          let left = ed_scalarmult ed_base s_bytes in
          let right = ed_add r_point (ed_scalarmult a_point (bn_to_bytes_le k 32)) in
          (* projective equality *)
          fe_equal (fe_mul left.x right.z) (fe_mul right.x left.z)
          && fe_equal (fe_mul left.y right.z) (fe_mul right.y left.z)
      | _ -> false

(* ---------- Blake2b (for crypto_box sealed-box nonce) ---------- *)

let blake2b_sigma =
  [| [| 0;1;2;3;4;5;6;7;8;9;10;11;12;13;14;15 |];
     [| 14;10;4;8;9;15;13;6;1;12;0;2;11;7;5;3 |];
     [| 11;8;12;0;5;2;15;13;10;14;3;6;7;1;9;4 |];
     [| 7;9;3;1;13;12;11;14;2;6;5;10;4;0;15;8 |];
     [| 9;0;5;7;2;4;10;15;14;1;11;12;6;8;3;13 |];
     [| 2;12;6;10;0;11;8;3;4;13;7;5;15;14;1;9 |];
     [| 12;5;1;15;14;13;4;10;0;7;6;3;9;2;8;11 |];
     [| 13;11;7;14;12;1;3;9;5;0;15;4;8;6;2;10 |];
     [| 6;15;14;9;11;3;0;8;12;2;13;7;1;4;10;5 |];
     [| 10;2;8;4;7;6;1;5;15;11;9;14;3;12;13;0 |];
     [| 0;1;2;3;4;5;6;7;8;9;10;11;12;13;14;15 |];
     [| 14;10;4;8;9;15;13;6;1;12;0;2;11;7;5;3 |] |]

let blake2b ~out_len msg =
  if out_len < 1 || out_len > 64 then
    invalid_arg "blake2b: out_len must be in 1..64";
  let h = Array.copy sha512_h0 in
  h.(0) <- Int64.logxor h.(0) (Int64.of_int (0x01010000 lor out_len));
  let n = String.length msg in
  let load_le s off =
    let v = ref 0L in
    for i = 7 downto 0 do
      let byte = if off + i < String.length s then Char.code s.[off + i] else 0 in
      v := Int64.logor (Int64.shift_left !v 8) (Int64.of_int byte)
    done;
    !v
  in
  let compress block counter last =
    let m = Array.init 16 (fun i -> load_le block (i * 8)) in
    let v = Array.make 16 0L in
    Array.blit h 0 v 0 8;
    Array.blit sha512_h0 0 v 8 8;
    v.(12) <- Int64.logxor v.(12) counter;
    if last then v.(14) <- Int64.lognot v.(14);
    let g a b c d x y =
      v.(a) <- Int64.add v.(a) (Int64.add v.(b) x);
      v.(d) <- rotr64 (Int64.logxor v.(d) v.(a)) 32;
      v.(c) <- Int64.add v.(c) v.(d);
      v.(b) <- rotr64 (Int64.logxor v.(b) v.(c)) 24;
      v.(a) <- Int64.add v.(a) (Int64.add v.(b) y);
      v.(d) <- rotr64 (Int64.logxor v.(d) v.(a)) 16;
      v.(c) <- Int64.add v.(c) v.(d);
      v.(b) <- rotr64 (Int64.logxor v.(b) v.(c)) 63
    in
    for round = 0 to 11 do
      let s = blake2b_sigma.(round) in
      g 0 4 8 12 m.(s.(0)) m.(s.(1));
      g 1 5 9 13 m.(s.(2)) m.(s.(3));
      g 2 6 10 14 m.(s.(4)) m.(s.(5));
      g 3 7 11 15 m.(s.(6)) m.(s.(7));
      g 0 5 10 15 m.(s.(8)) m.(s.(9));
      g 1 6 11 12 m.(s.(10)) m.(s.(11));
      g 2 7 8 13 m.(s.(12)) m.(s.(13));
      g 3 4 9 14 m.(s.(14)) m.(s.(15))
    done;
    for i = 0 to 7 do
      h.(i) <- Int64.logxor h.(i) (Int64.logxor v.(i) v.(i + 8))
    done
  in
  let rec go off =
    let remaining = n - off in
    if remaining > 128 then begin
      compress (String.sub msg off 128) (Int64.of_int (off + 128)) false;
      go (off + 128)
    end
    else begin
      let block = Bytes.make 128 '\x00' in
      Bytes.blit_string msg off block 0 remaining;
      compress (Bytes.to_string block) (Int64.of_int n) true
    end
  in
  go 0;
  String.init out_len (fun i ->
      Char.chr
        (Int64.to_int (Int64.shift_right_logical h.(i / 8) (8 * (i mod 8))) land 0xff))

(* ---------- XSalsa20-Poly1305 (crypto_box) ---------- *)

let salsa20_core ~rounds input add_input =
  if String.length input <> 64 then
    invalid_arg "salsa20_core: input must be 64 bytes";
  if rounds <= 0 || rounds mod 2 <> 0 then
    invalid_arg "salsa20_core: rounds must be a positive even number";
  let x = Array.make 16 0l in
  let load i =
    let o = i * 4 in
    Int32.logor (Int32.of_int (Char.code input.[o]))
      (Int32.logor
         (Int32.shift_left (Int32.of_int (Char.code input.[o + 1])) 8)
         (Int32.logor
            (Int32.shift_left (Int32.of_int (Char.code input.[o + 2])) 16)
            (Int32.shift_left (Int32.of_int (Char.code input.[o + 3])) 24)))
  in
  for i = 0 to 15 do x.(i) <- load i done;
  let orig = Array.copy x in
  let rotl v n =
    Int32.logor (Int32.shift_left v n) (Int32.shift_right_logical v (32 - n))
  in
  let qr a b c d =
    x.(b) <- Int32.logxor x.(b) (rotl (Int32.add x.(a) x.(d)) 7);
    x.(c) <- Int32.logxor x.(c) (rotl (Int32.add x.(b) x.(a)) 9);
    x.(d) <- Int32.logxor x.(d) (rotl (Int32.add x.(c) x.(b)) 13);
    x.(a) <- Int32.logxor x.(a) (rotl (Int32.add x.(d) x.(c)) 18)
  in
  for _ = 1 to rounds / 2 do
    qr 0 4 8 12; qr 5 9 13 1; qr 10 14 2 6; qr 15 3 7 11;
    qr 0 1 2 3; qr 5 6 7 4; qr 10 11 8 9; qr 15 12 13 14
  done;
  String.init 64 (fun i ->
      let v = if add_input then Int32.add x.(i / 4) orig.(i / 4) else x.(i / 4) in
      Char.chr (Int32.to_int (Int32.shift_right_logical v (8 * (i mod 4))) land 0xff))

let hsalsa20 ~key ~nonce16 =
  if String.length key <> 32 || String.length nonce16 <> 16 then
    invalid_arg "hsalsa20: key must be 32 bytes, nonce 16 bytes";
  let consts = "expand 32-byte k" in
  let input = Bytes.make 64 '\x00' in
  Bytes.blit_string consts 0 input 0 4;
  Bytes.blit_string key 0 input 4 16;
  Bytes.blit_string consts 4 input 20 4;
  Bytes.blit_string nonce16 0 input 24 16;
  Bytes.blit_string consts 8 input 40 4;
  Bytes.blit_string key 16 input 44 16;
  Bytes.blit_string consts 12 input 60 4;
  let out = salsa20_core ~rounds:20 (Bytes.to_string input) false in
  (* words 0,5,10,15,6,7,8,9 *)
  let buf = Buffer.create 32 in
  List.iter
    (fun word -> Buffer.add_string buf (String.sub out (word * 4) 4))
    [ 0; 5; 10; 15; 6; 7; 8; 9 ];
  Buffer.contents buf

let salsa20_stream ~key ~nonce8 len =
  if String.length key <> 32 || String.length nonce8 <> 8 then
    invalid_arg "salsa20_stream: key must be 32 bytes, nonce 8 bytes";
  if len < 0 then invalid_arg "salsa20_stream: negative length";
  let consts = "expand 32-byte k" in
  let buf = Buffer.create len in
  let counter = ref 0L in
  while Buffer.length buf < len do
    let input = Bytes.make 64 '\x00' in
    Bytes.blit_string consts 0 input 0 4;
    Bytes.blit_string key 0 input 4 16;
    Bytes.blit_string consts 4 input 20 4;
    Bytes.blit_string nonce8 0 input 24 8;
    for i = 0 to 7 do
      Bytes.set input (32 + i)
        (Char.chr (Int64.to_int (Int64.shift_right_logical !counter (8 * i)) land 0xff))
    done;
    Bytes.blit_string consts 8 input 40 4;
    Bytes.blit_string key 16 input 44 16;
    Bytes.blit_string consts 12 input 60 4;
    Buffer.add_string buf (salsa20_core ~rounds:20 (Bytes.to_string input) true);
    counter := Int64.succ !counter
  done;
  String.sub (Buffer.contents buf) 0 len

(* crypto_box sealed box open: ephemeral_pk(32) || tag(16) || ct,
   nonce = Blake2b-24(ephemeral_pk || recipient_pk),
   shared = HSalsa20(X25519(secret, ephemeral_pk), zeros) *)
let sealed_box_open ~secret_key ~public_key ciphertext =
  if
    String.length ciphertext < 48
    || String.length secret_key <> 32
    || String.length public_key <> 32
  then Error "failed to decrypt encrypted task id"
  else
    let ephemeral_pk = String.sub ciphertext 0 32 in
    let tag = String.sub ciphertext 32 16 in
    let ct =
      String.sub ciphertext 48 (String.length ciphertext - 48)
    in
    let nonce = blake2b ~out_len:24 (ephemeral_pk ^ public_key) in
    let shared_raw = x25519 ~scalar:secret_key ~u:ephemeral_pk in
    if shared_raw = String.make 32 '\x00' then
      Error "failed to decrypt encrypted task id"
    else
      let shared = hsalsa20 ~key:shared_raw ~nonce16:(String.make 16 '\x00') in
      let subkey = hsalsa20 ~key:shared ~nonce16:(String.sub nonce 0 16) in
      let stream =
        salsa20_stream ~key:subkey ~nonce8:(String.sub nonce 16 8)
          (32 + String.length ct)
      in
      let poly_key = String.sub stream 0 32 in
      if Codex_age.poly1305_mac ~key:poly_key ct <> tag then
        Error "failed to decrypt encrypted task id"
      else
        Ok
          (String.init (String.length ct) (fun i ->
               Char.chr (Char.code ct.[i] lxor Char.code stream.[32 + i])))

(* ---------- RSA PKCS#1 v1.5 verify (JWKS RS256) ---------- *)

let rsa_verify_pkcs1_sha256 ~modulus_be ~exponent_be ~message ~signature =
  (* JWK integers may carry leading zero bytes; the modulus
     size k is the stripped length (rsa crate key size),
     the signature must be exactly k bytes, and the public
     exponent must be odd and at least 3 (RsaPublicKey::new
     rejects e < 3, which would make EM itself a signature) *)
  let strip_zeros s =
    let i = ref 0 in
    while !i < String.length s && s.[!i] = '\x00' do incr i done;
    String.sub s !i (String.length s - !i)
  in
  let modulus_be = strip_zeros modulus_be in
  let exponent_be = strip_zeros exponent_be in
  let exponent_ok =
    String.length exponent_be > 0
    && Char.code exponent_be.[String.length exponent_be - 1] land 1 = 1
    && not (String.length exponent_be = 1 && Char.code exponent_be.[0] < 3)
  in
  if
    String.length modulus_be = 0 || not exponent_ok
    || String.length signature <> String.length modulus_be
  then false
  else
  let n = bn_of_bytes_be modulus_be in
  let e_bytes_le =
    String.init (String.length exponent_be) (fun i ->
        exponent_be.[String.length exponent_be - 1 - i])
  in
  let s = bn_of_bytes_be signature in
  if bn_compare s n >= 0 then false
  else
    let m = bn_modpow s e_bytes_le n in
    let k = String.length modulus_be in
    let em_le = bn_to_bytes_le m k in
    let em = String.init k (fun i -> em_le.[k - 1 - i]) in
    (* DigestInfo prefix for SHA-256 *)
    let prefix =
      "\x30\x31\x30\x0d\x06\x09\x60\x86\x48\x01\x65\x03\x04\x02\x01\x05\x00\x04\x20"
    in
    let digest = Codex_encoding_utilities.sha256 message in
    let t = prefix ^ digest in
    if k < String.length t + 11 then false
    else
      let ps_len = k - String.length t - 3 in
      let expected =
        "\x00\x01" ^ String.make ps_len '\xff' ^ "\x00" ^ t
      in
      em = expected
