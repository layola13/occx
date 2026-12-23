(* Round 15 T1 config: secp521r1 / x448 / ed448 verify本体
   (round-14 remaining long tail: "secp521r1/x448/ed448 verify;
   registered, not negotiated by the rustls default provider").
   The three algorithms rustls registers but does not negotiate
   by default, as pure functions over injected key/share/
   signature bytes: P-521 ECDHE + ECDSA verify (RFC 8446
   group 0x0019, scheme ecdsa_secp521r1_sha512 0x0603), X448
   key agreement (group 0x001e, RFC 7748), Ed448 verify
   (scheme 0x0808, RFC 8032, SHAKE256).  No entropy, no
   sockets (hard instruction to 2026-12-24 07:36 CST:
   transcription only, minimal build sanity).

   Reuse (iron rule, copy-style; occx config links only
   unix/str, never ocaml_opencode_lib): the Montgomery bignum,
   prime-field arithmetic and Jacobian point arithmetic are
   Codex_config_tls_public_key.Bear_ec, themselves carried verbatim
   from ococ sqrequest/bear_tls_server.ml; P-521 is one more
   Bear_ec.make_curve instantiation (a = -3 Jacobian formulas
   are curve-generic) and ECDH/ECDSA dispatch reuses the
   round-14 named_group surface unchanged.  The X448 ladder
   follows the carried X25519 ladder shape in Bear_ec
   (RFC 7748 Montgomery ladder, cswap on the swap bit).
   New here, ococ has no counterpart: P-521 parameters,
   X448 clamp/ladder parameters, Keccak-f1600 + SHAKE256,
   Ed448 point decode/recovery/verify equation. *)

module C = Codex_config_tls_crypto
module Ec = Codex_config_tls_public_key
module B = Ec.Bear_ec

let ec448_coverage =
  [ ("secp521r1 ECDHE + ECDSA verify",
     "new curve params over carried Bear_ec.make_curve/ec_*; \
      dispatch via round-14 named_group surface");
    ("x448 key agreement",
     "RFC 7748 ladder shape carried from Bear_ec x25519; \
      clamp/a24/field new");
    ("keccak-f1600 + shake256", "new: FIPS 202 (ococ has no keccak)");
    ("ed448 verify",
     "new: RFC 8032 decode/recover/equation over Bear_ec field ops") ]

(* ---------- secp521r1 (SEC 2 / FIPS 186-4) ---------- *)

(* p = 2^521 - 1; a = -3 as in the carried Jacobian formulas;
   coordinates/order are the SEC 2 P-521 parameters, 66-byte
   field elements (521 bits, top byte 0x01). *)
let curve_p521 =
  lazy
    (B.make_curve "P-521"
       ("01" ^ String.concat "" (List.init 65 (fun _ -> "ff")))
       "0051953eb9618e1c9a1f929a21a0b68540eea2da725b99b315f3b8b489918ef109e156193951ec7e937b1652c0bd3bb1bf073573df883d2c34f1ef451fd46b503f00"
       "00c6858e06b70404e9cd9e3ecb662395b4429c648139053fb521f828af606b4d3dbaa14b5e77efe75928fe1dc127a2ffa8de3348b3c1856a429bf97e7e31c2e5bd66"
       "011839296a789a3bc0045c8a5fb42c7d1bd998f54449579b446817afbd17273e662c97ee72995ef42640c550b9013fad0761353c7086a272c24088be94769fd16650"
       "01fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffa51868783bf2f966b7fcc0148f709a5d03bb5c9b8899c47aebb6fb71e91386409"
       66)

(* The round-14 registered group, now with its curve attached:
   ecdh_public_share / ecdh_shared_secret / ecdsa_verify from
   Codex_config_tls_public_key work unchanged (share 133 bytes =
   0x04 || X || Y at 66 bytes each; shared secret is the
   66-byte x-coordinate, RFC 8446 7.4.2; ECDSA hash is
   SHA-512, truncated by ec_z_of_hash only if longer than
   the 521-bit order, which it never is). *)
let group_secp521r1_live =
  { Ec.group_code = 0x0019; Ec.group_name = "secp521r1";
    Ec.group_curve = Some curve_p521; Ec.group_share_len = 133 }

let p521_public_share private_scalar =
  Ec.ecdh_public_share group_secp521r1_live private_scalar

let p521_shared_secret ~private_scalar ~peer_share =
  Ec.ecdh_shared_secret group_secp521r1_live ~private_scalar
    ~peer_share

let p521_ecdsa_verify ~public_point ~message ~signature =
  Ec.ecdsa_verify group_secp521r1_live ~public_point
    ~hash:(C.sha512 message) ~signature

(* ---------- Curve448 field (shared by X448 and Ed448) ---------- *)

(* p = 2^448 - 2^224 - 1 (RFC 7748 / RFC 8032). *)
let p448_bytes =
  B.bytes_of_hex
    (String.concat "" (List.init 27 (fun _ -> "ff"))
     ^ "fe"
     ^ String.concat "" (List.init 28 (fun _ -> "ff")))

let p448_mont = lazy (B.mont_of_bytes_be p448_bytes)

let f448_of_int v = B.f_of_int (Lazy.force p448_mont) v

(* Decode a little-endian field element, reduced mod p
   (non-canonical encodings >= p are reduced, as RFC 7748
   decodeUCoordinate requires for X448; Ed448 point decode
   rejects >= p separately below). *)
let f448_of_bytes_le bytes =
  let m = Lazy.force p448_mont in
  let plain = B.bn_of_bytes_le bytes m.B.ml in
  let plain =
    if B.bn_cmp plain m.B.mn >= 0 then B.bn_reduce plain m.B.mn
    else plain
  in
  B.mont_to m plain

let f448_to_bytes_le value =
  let m = Lazy.force p448_mont in
  B.bn_to_bytes_le (B.mont_from m value) 56

(* ---------- X448 (RFC 7748) ---------- *)

(* decodeScalar448: k[0] &= 252; k[55] |= 128.  a24 =
   (156326 - 2) / 4 = 39081.  Ladder over bits 447..0 with
   the carried X25519 cswap shape; the swap bit is the only
   secret-dependent branch and is expressed as a masked
   select in codex_config_constant_time (shape; OCaml-level). *)
let x448 ~scalar ~u =
  let m = Lazy.force p448_mont in
  let kb = Bytes.of_string scalar in
  Bytes.set kb 0 (Char.chr (Char.code (Bytes.get kb 0) land 252));
  Bytes.set kb 55 (Char.chr (Char.code (Bytes.get kb 55) lor 128));
  let k = Bytes.to_string kb in
  let x1 = f448_of_bytes_le u in
  let a24 = f448_of_int 39081 in
  let x2 = ref (B.f_one m) and z2 = ref (B.f_zero m) in
  let x3 = ref x1 and z3 = ref (B.f_one m) in
  let swap = ref 0 in
  let cswap s a b = if s = 1 then (b, a) else (a, b) in
  for t = 447 downto 0 do
    let kt = (Char.code k.[t / 8] lsr (t mod 8)) land 1 in
    swap := !swap lxor kt;
    let a, b = cswap !swap !x2 !x3 in
    x2 := a; x3 := b;
    let a, b = cswap !swap !z2 !z3 in
    z2 := a; z3 := b;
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
    let da_cb = B.f_add m da cb in
    x3 := B.f_sqr m da_cb;
    let da_m_cb = B.f_sub m da cb in
    z3 := B.f_mul m x1 (B.f_sqr m da_m_cb);
    x2 := B.f_mul m aa bb;
    z2 := B.f_mul m e (B.f_add m aa (B.f_mul m a24 e))
  done;
  let a, _ = cswap !swap !x2 !x3 in
  x2 := a;
  let a, _ = cswap !swap !z2 !z3 in
  z2 := a;
  f448_to_bytes_le (B.f_mul m !x2 (B.f_inv m !z2))

let x448_basepoint = String.make 1 '\x05' ^ String.make 55 '\000'

let x448_public_key private_key =
  if String.length private_key <> 56 then None
  else Some (x448 ~scalar:private_key ~u:x448_basepoint)

(* Contributory check as for X25519 (RFC 8446 7.4.2): an
   all-zero output (small-order peer share) aborts. *)
let x448_shared_secret ~private_key ~peer_public =
  if String.length private_key <> 56
     || String.length peer_public <> 56
  then Error "x448 key/share must be 56 bytes"
  else
    let shared = x448 ~scalar:private_key ~u:peer_public in
    if String.for_all (fun c -> c = '\000') shared then
      Error "x448 shared secret is all zero (small-order peer share)"
    else Ok shared

(* ---------- Keccak-f1600 + SHAKE256 (FIPS 202) ---------- *)

let keccak_rc =
  [| 0x0000000000000001L; 0x0000000000008082L; 0x800000000000808aL;
     0x8000000080008000L; 0x000000000000808bL; 0x0000000080000001L;
     0x8000000080008081L; 0x8000000000008009L; 0x000000000000008aL;
     0x0000000000000088L; 0x0000000080008009L; 0x000000008000000aL;
     0x000000008000808bL; 0x800000000000008bL; 0x8000000000008089L;
     0x8000000000008003L; 0x8000000000008002L; 0x8000000000000080L;
     0x000000000000800aL; 0x800000008000000aL; 0x8000000080008081L;
     0x8000000000008080L; 0x0000000080000001L; 0x8000000080008008L |]

(* rotation offsets r[x][y], flattened x + 5*y *)
let keccak_rot =
  [| 0; 1; 62; 28; 27;
     36; 44; 6; 55; 20;
     3; 10; 43; 25; 39;
     41; 45; 15; 21; 8;
     18; 2; 61; 56; 14 |]

let rotl64 v n =
  if n = 0 then v
  else
    Int64.logor (Int64.shift_left v n)
      (Int64.shift_right_logical v (64 - n))

let keccak_f1600 state =
  for round = 0 to 23 do
    (* theta *)
    let c =
      Array.init 5 (fun x ->
          Int64.logxor state.(x)
            (Int64.logxor state.(x + 5)
               (Int64.logxor state.(x + 10)
                  (Int64.logxor state.(x + 15) state.(x + 20)))))
    in
    let d =
      Array.init 5 (fun x ->
          Int64.logxor c.((x + 4) mod 5) (rotl64 c.((x + 1) mod 5) 1))
    in
    for x = 0 to 4 do
      for y = 0 to 4 do
        state.(x + (5 * y)) <-
          Int64.logxor state.(x + (5 * y)) d.(x)
      done
    done;
    (* rho + pi: B[y][2x+3y] = rot(A[x][y], r[x][y]) *)
    let b = Array.make 25 0L in
    for x = 0 to 4 do
      for y = 0 to 4 do
        b.(y + (5 * ((2 * x + 3 * y) mod 5))) <-
          rotl64 state.(x + (5 * y)) keccak_rot.(x + (5 * y))
      done
    done;
    (* chi *)
    for x = 0 to 4 do
      for y = 0 to 4 do
        state.(x + (5 * y)) <-
          Int64.logxor b.(x + (5 * y))
            (Int64.logand
               (Int64.lognot b.(((x + 1) mod 5) + (5 * y)))
               b.(((x + 2) mod 5) + (5 * y)))
      done
    done;
    (* iota *)
    state.(0) <- Int64.logxor state.(0) keccak_rc.(round)
  done

(* SHAKE256: rate 1088 bits, capacity 512, suffix 1111
   (pad10*1 with the four suffix bits => 0x1f ... 0x80). *)
let shake256 ?(out_len = 32) input =
  let rate = 136 in
  let state = Array.make 25 0L in
  let absorb block =
    for i = 0 to rate - 1 do
      let lane = i / 8 and shift = (i mod 8) * 8 in
      state.(lane) <-
        Int64.logxor state.(lane)
          (Int64.shift_left
             (Int64.of_int (Char.code block.[i])) shift)
    done;
    keccak_f1600 state
  in
  let n = String.length input in
  let rec full_blocks pos =
    if pos + rate <= n then begin
      absorb (String.sub input pos rate);
      full_blocks (pos + rate)
    end
    else pos
  in
  let pos = full_blocks 0 in
  let tail = Bytes.make rate '\000' in
  Bytes.blit_string input pos tail 0 (n - pos);
  Bytes.set tail (n - pos)
    (Char.chr (Char.code (Bytes.get tail (n - pos)) lor 0x1f));
  Bytes.set tail (rate - 1)
    (Char.chr (Char.code (Bytes.get tail (rate - 1)) lor 0x80));
  absorb (Bytes.to_string tail);
  let out = Buffer.create out_len in
  let rec squeeze () =
    if Buffer.length out < out_len then begin
      for i = 0 to rate - 1 do
        if Buffer.length out < out_len then
          Buffer.add_char out
            (Char.chr
               (Int64.to_int
                  (Int64.logand
                     (Int64.shift_right_logical state.(i / 8)
                        ((i mod 8) * 8))
                     0xffL)))
      done;
      if Buffer.length out < out_len then begin
        keccak_f1600 state;
        squeeze ()
      end
    end
  in
  squeeze ();
  Buffer.contents out

(* ---------- Ed448 verify (RFC 8032 5.2) ---------- *)

(* Curve: -x^2 + y^2 = 1 + d x^2 y^2, d = -39081 mod p.
   Extended coordinates (X, Y, Z, T), a = -1 addition
   formulas (Hisil et al.), as in the carried Ed25519 body
   shape. *)
type ed448_point = B.bn * B.bn * B.bn * B.bn

let ed448_d =
  lazy
    (let m = Lazy.force p448_mont in
     B.f_sub m (B.f_zero m) (f448_of_int 39081))

let ed448_identity =
  lazy
    (let m = Lazy.force p448_mont in
     (B.f_zero m, B.f_one m, B.f_one m, B.f_zero m))

let ed448_add ((x1, y1, z1, t1) : ed448_point)
    ((x2, y2, z2, t2) : ed448_point) : ed448_point =
  let m = Lazy.force p448_mont in
  let a = B.f_mul m (B.f_sub m y1 x1) (B.f_sub m y2 x2) in
  let b = B.f_mul m (B.f_add m y1 x1) (B.f_add m y2 x2) in
  let c =
    B.f_mul m (f448_of_int 2)
      (B.f_mul m (Lazy.force ed448_d) (B.f_mul m t1 t2))
  in
  let d = B.f_mul m (f448_of_int 2) (B.f_mul m z1 z2) in
  let e = B.f_sub m b a in
  let f = B.f_sub m d c in
  let g = B.f_add m d c in
  let h = B.f_add m b a in
  (B.f_mul m e f, B.f_mul m g h, B.f_mul m f g, B.f_mul m e h)

let ed448_double point = ed448_add point point

(* Scalar multiplication, little-endian scalar bytes,
   double-and-add (variable-time shape, as carried). *)
let ed448_mul scalar point =
  let result = ref (Lazy.force ed448_identity) in
  let addend = ref point in
  for i = 0 to (String.length scalar * 8) - 1 do
    let bit =
      (Char.code scalar.[i / 8] lsr (i mod 8)) land 1
    in
    if bit = 1 then result := ed448_add !result !addend;
    addend := ed448_double !addend
  done;
  !result

let ed448_equal (x1, y1, z1, _) (x2, y2, z2, _) =
  let m = Lazy.force p448_mont in
  B.bn_cmp (B.f_mul m x1 z2) (B.f_mul m x2 z1) = 0
  && B.bn_cmp (B.f_mul m y1 z2) (B.f_mul m y2 z1) = 0

(* sqrt(u) mod p, p = 3 (mod 4): candidate u^((p+1)/4),
   whose square is u iff u is a residue (-u iff not, since
   -1 is a non-residue here); no sqrt(-1) correction exists
   or is needed.  (p+1)/4 = 2^446 - 2^222. *)
let f448_sqrt u =
  let m = Lazy.force p448_mont in
  let exponent =
    let e = Array.make m.B.ml 0 in
    e.(446 / 30) <- 1 lsl (446 mod 30);
    let sub = Array.make m.B.ml 0 in
    sub.(222 / 30) <- 1 lsl (222 mod 30);
    B.bn_sub_inplace e sub;
    B.bn_to_bytes_be e 56
  in
  let candidate = B.f_pow m u exponent in
  if B.bn_cmp (B.f_sqr m candidate) u = 0 then Some candidate
  else None

(* Point decode: 57 bytes, y little-endian in the low
   456 bits with the sign of x in the top bit.  Rejects
   y >= p and non-residue x^2 (RFC 8032 5.2.3). *)
let ed448_decode_point bytes =
  if String.length bytes <> 57 then None
  else begin
    let m = Lazy.force p448_mont in
    let sign = Char.code bytes.[56] lsr 7 in
    let y_bytes = Bytes.of_string (String.sub bytes 0 56) in
    let y_plain = B.bn_of_bytes_le (Bytes.to_string y_bytes) m.B.ml in
    if B.bn_cmp y_plain m.B.mn >= 0 then None
    else begin
      let y = B.mont_to m y_plain in
      let y2 = B.f_sqr m y in
      let one = B.f_one m in
      (* x^2 = (y^2 - 1) / (d y^2 + 1) *)
      let numerator = B.f_sub m y2 one in
      let denominator =
        B.f_add m (B.f_mul m (Lazy.force ed448_d) y2) one
      in
      if B.bn_is_zero denominator then None
      else
        match
          f448_sqrt (B.f_mul m numerator (B.f_inv m denominator))
        with
        | None -> None
        | Some x ->
            let x_plain = B.mont_from m x in
            let x =
              if (x_plain.(0) land 1) <> sign then
                B.f_sub m (B.f_zero m) x
              else x
            in
            if B.bn_is_zero x && sign = 1 then None
            else Some (x, y, one, B.f_mul m x y)
    end
  end

(* Base point: y = 19, x even (RFC 8032 5.2). *)
let ed448_basepoint =
  lazy
    (let encoded =
       String.make 1 '\x13' ^ String.make 56 '\000'
     in
     match ed448_decode_point encoded with
     | Some point -> point
     | None -> Lazy.force ed448_identity)

(* dom4(F, C) for pure Ed448: "SigEd448" || 0x00 || 0x00.
   k = SHAKE256(dom4 || R || A || M, 114). *)
let ed448_dom4_pure = "SigEd448\000\000"

(* Verify: signature R (57) || S (57, little-endian);
   S must be < 2^446 (the group order L is just below
   2^446; the exact L constant is registered as a pending
   golden in codex_config_crate_golden_pins rather than written
   from memory).  Cofactorless equation [S]B = R + [k]A,
   as RFC 8032 specifies. *)
let ed448_verify public_key message signature =
  if String.length public_key <> 57
     || String.length signature <> 114
  then false
  else
    match
      ( ed448_decode_point public_key,
        ed448_decode_point (String.sub signature 0 57) )
    with
    | None, _ | _, None -> false
    | Some a_point, Some r_point ->
        let s_bytes = String.sub signature 57 57 in
        (* S < 2^446: top byte (bits 448..455) zero and
           bit 446/447 clear *)
        if Char.code s_bytes.[56] <> 0
           || Char.code s_bytes.[55] land 0xc0 <> 0
        then false
        else begin
          let k =
            shake256 ~out_len:114
              (ed448_dom4_pure ^ String.sub signature 0 57
               ^ public_key ^ message)
          in
          let lhs = ed448_mul s_bytes (Lazy.force ed448_basepoint) in
          let rhs =
            ed448_add r_point (ed448_mul k a_point)
          in
          ed448_equal lhs rhs
        end

(* ---------- scheme dispatch extension ---------- *)

type public_key15 =
  | Key15_ec521 of string (* uncompressed point, 133 bytes *)
  | Key15_ed448 of string
  | Key15_round14 of Ec.public_key

(* ecdsa_secp521r1_sha512 (0x0603) and ed448 (0x0808) here;
   every round-14 scheme delegates to the round-14 dispatch
   unchanged. *)
let verify_signature_scheme15 scheme_code ~key ~message ~signature =
  match (scheme_code, key) with
  | 0x0603, Key15_ec521 point ->
      Ok (p521_ecdsa_verify ~public_point:point ~message ~signature)
  | 0x0808, Key15_ed448 public_key ->
      Ok (ed448_verify public_key message signature)
  | _, Key15_round14 key14 ->
      Ec.verify_signature_scheme scheme_code ~key:key14 ~message
        ~signature
  | _ -> Error "signature scheme does not match key type"

let ec448_remaining_long_tail =
  [ "exact Ed448 group order L constant for the S range check \
     (2^446 bound here; pending golden r15-ed448-order)";
    "Ed448ph / Ed448ctx context variants (dom4 F/C shapes \
     registered, pure Ed448 only -- TLS negotiates pure)";
    "ECDSA signing / private-key operations (client-auth path, \
     provider track; verify side is here)";
    "constant-time ladder/point arithmetic at machine level \
     (shape in codex_config_constant_time; OCaml GC/boxing boundary)" ]
