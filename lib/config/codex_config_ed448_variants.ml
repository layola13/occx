(* Round 16 T1 config: Ed448ph / Ed448ctx + exact group
   order L + Ed448 signing本体 (round-15 remaining long
   tail: "Ed448ph/ctx variants", pending golden
   r15-ed448-order).  RFC 8032 section 5.2 in full: the
   three variants share one verify equation and differ only
   in dom4(F, C) and in whether the message is prehashed;
   the S range check now uses the exact prime group order
   L instead of the round-15 2^446 bound, and the signing
   side (secret expansion, prune, deterministic nonce,
   S = r + k*s mod L) is transcribed so the verify body has
   its counterpart.  TLS still negotiates pure Ed448 only
   (scheme 0x0808); ph/ctx are the ring/aws-lc registered
   shapes behind it.  No entropy, no sockets (hard
   instruction to 2026-12-24 07:36 CST: transcription
   only, minimal build sanity).

   Reuse (iron rule, copy-style; occx config links only
   unix/str, never ocaml_opencode_lib): SHAKE256, point
   decode/add/mul/equal and the Curve448 field are
   Codex_config_secp521_x448_ed448, themselves over the Montgomery
   bignum carried from ococ sqrequest/bear_tls_server.ml
   via Codex_config_tls_public_key.Bear_ec; scalar reduction mod L
   is Bear_ec.bn_reduce / bn_mul_plain / bn_add_plain
   unchanged.  New here, ococ has no counterpart: dom4
   variant shapes, exact L, prune/sign, point encode,
   small-order / cofactor checks, batch equation shape. *)

module Ec448 = Codex_config_secp521_x448_ed448
module Ec = Codex_config_tls_public_key
module B = Ec.Bear_ec

let ed448_16_coverage =
  [ ("exact group order L",
     "RFC 8032 5.2 constant; S < L replaces 2^446 bound");
    ("ed448ctx verify/sign",
     "dom4 F=0 with context C, |C| <= 255");
    ("ed448ph verify/sign",
     "dom4 F=1, PH(M) = SHAKE256(M, 64)");
    ("ed448 signing本体",
     "secret expansion + prune + deterministic nonce");
    ("point encode / small order / cofactor",
     "encode inverse of decode; [4]P and [L]P checks");
    ("batch verify shape",
     "random-linear-combination equation, coefficients injected") ]

(* ---------- exact group order (RFC 8032 5.2) ---------- *)

(* L = 2^446 - 13818066809895115352007386748515426880336692474882178609894547503885,
   the prime order of the base point; curve order is 4L
   (cofactor 4).  Hex is the big-endian spelling; the
   little-endian 57-byte form is the S encoding width. *)
let ed448_order_l_hex =
  "3fffffffffffffffffffffffffffffffffffffffffffffffffffffff\
   7cca23e9c44edb49aed63690216cc2728dc58f552378c292ab5844f3"

let ed448_order_l_be = B.bytes_of_hex ed448_order_l_hex

let ed448_cofactor = 4

(* L as plain 30-bit limbs, sized for bn_reduce (which
   wants the modulus length to cover the value). *)
let ed448_order_l_bn =
  lazy (B.bn_of_bytes_be ed448_order_l_be 16)

(* Scalar (little-endian bytes, any length) reduced mod L,
   returned as 57 little-endian bytes. *)
let scalar_mod_l bytes =
  let l = Lazy.force ed448_order_l_bn in
  (* 114-byte hash inputs need 31 limbs; 24 would truncate *)
  let limbs = ((String.length bytes * 8) + 29) / 30 + 1 in
  let plain = B.bn_of_bytes_le bytes limbs in
  B.bn_to_bytes_le (B.bn_reduce plain l) 57

let scalar_lt_l bytes =
  let l = Lazy.force ed448_order_l_bn in
  let plain = B.bn_of_bytes_le bytes 16 in
  B.bn_cmp plain l < 0

(* (a + b) mod L and (a * b) mod L over little-endian
   scalar bytes, for the signing equation. *)
let scalar_add_mod_l a b =
  let l = Lazy.force ed448_order_l_bn in
  let sum =
    B.bn_add_plain (B.bn_of_bytes_le a 16) (B.bn_of_bytes_le b 16)
  in
  B.bn_to_bytes_le (B.bn_reduce sum l) 57

let scalar_mul_mod_l a b =
  let l = Lazy.force ed448_order_l_bn in
  let product =
    B.bn_mul_plain (B.bn_of_bytes_le a 16) (B.bn_of_bytes_le b 16)
  in
  B.bn_to_bytes_le (B.bn_reduce product l) 57

(* ---------- dom4 and the three variants ---------- *)

type ed448_variant =
  | Ed448_pure (* F=0, C="" -- the TLS-negotiated form *)
  | Ed448_ctx of string (* F=0, C=context, |C| <= 255 *)
  | Ed448_ph of string (* F=1, C=context, message prehashed *)

let ed448_variant_name = function
  | Ed448_pure -> "Ed448"
  | Ed448_ctx _ -> "Ed448ctx"
  | Ed448_ph _ -> "Ed448ph"

(* dom4(F, C) = "SigEd448" || octet(F) || octet(OLEN(C)) || C.
   F is 0 for Ed448/Ed448ctx and 1 for Ed448ph; a context
   longer than 255 bytes has no encoding and is an error,
   never truncated (RFC 8032 5.2.1). *)
let ed448_dom4 variant =
  let flag, context =
    match variant with
    | Ed448_pure -> (0, "")
    | Ed448_ctx context -> (0, context)
    | Ed448_ph context -> (1, context)
  in
  if String.length context > 255 then
    Error "Ed448 context longer than 255 bytes"
  else
    Ok
      ("SigEd448"
       ^ String.make 1 (Char.chr flag)
       ^ String.make 1 (Char.chr (String.length context))
       ^ context)

(* The message actually hashed: M itself for pure/ctx,
   PH(M) = SHAKE256(M, 64) for ph (RFC 8032 5.2.1). *)
let ed448_effective_message variant message =
  match variant with
  | Ed448_ph _ -> Ec448.shake256 ~out_len:64 message
  | Ed448_pure | Ed448_ctx _ -> message

(* ---------- point encode (inverse of decode) ---------- *)

(* Encode (X, Y, Z, T) as 57 bytes: y = Y/Z little-endian
   in the low 456 bits, sign of x = X/Z in the top bit.
   The identity encodes as y=1, sign 0. *)
let ed448_encode_point ((x, y, z, _) : Ec448.ed448_point) =
  let m = Lazy.force Ec448.p448_mont in
  let z_inv = B.f_inv m z in
  let affine_x = B.f_mul m x z_inv in
  let affine_y = B.f_mul m y z_inv in
  let y_bytes = Ec448.f448_to_bytes_le affine_y in
  let x_plain = B.mont_from m affine_x in
  let sign = x_plain.(0) land 1 in
  y_bytes ^ String.make 1 (Char.chr (sign lsl 7))

(* Small-order check: [4]P = identity iff P lies in the
   cofactor subgroup (order dividing 4).  Verifiers that
   reject small-order A/R (the strict ZIP-215-style
   policy) use this; RFC 8032 cofactorless verification
   does not, so it is a separate predicate, not folded
   into verify below. *)
let ed448_is_small_order point =
  let doubled = Ec448.ed448_double point in
  let quadrupled = Ec448.ed448_double doubled in
  Ec448.ed448_equal quadrupled (Lazy.force Ec448.ed448_identity)

(* Cofactorless-vs-cofactored: [4]([S]B - R - [k]A) = id is
   the cofactored equation; exposed so a caller can pick
   the policy ring (cofactorless) vs some other stacks
   explicitly instead of silently. *)
let ed448_in_prime_subgroup point =
  (* ed448_mul reads little-endian; L reversed is the
     little-endian spelling of the same scalar. *)
  let l_le =
    String.init (String.length ed448_order_l_be) (fun i ->
        ed448_order_l_be.[String.length ed448_order_l_be - 1 - i])
  in
  Ec448.ed448_equal
    (Ec448.ed448_mul l_le point)
    (Lazy.force Ec448.ed448_identity)

(* ---------- verify, all variants, exact L ---------- *)

(* k = SHAKE256(dom4 || R || A || M', 114) as an integer;
   the equation is [S]B = R + [k]A with S < L exactly.
   Returns Error only for unencodable context / bad
   lengths; a well-formed but wrong signature is Ok false,
   matching the round-15 boolean shape. *)
let ed448_verify_variant variant public_key message signature =
  if String.length public_key <> 57 then
    Error "Ed448 public key must be 57 bytes"
  else if String.length signature <> 114 then
    Error "Ed448 signature must be 114 bytes"
  else
    match ed448_dom4 variant with
    | Error e -> Error e
    | Ok dom4 -> (
        match
          ( Ec448.ed448_decode_point public_key,
            Ec448.ed448_decode_point (String.sub signature 0 57) )
        with
        | None, _ | _, None -> Ok false
        | Some a_point, Some r_point ->
            let s_bytes = String.sub signature 57 57 in
            if not (scalar_lt_l s_bytes) then Ok false
            else begin
              let effective =
                ed448_effective_message variant message
              in
              let k =
                Ec448.shake256 ~out_len:114
                  (dom4 ^ String.sub signature 0 57 ^ public_key
                   ^ effective)
              in
              let lhs =
                Ec448.ed448_mul s_bytes
                  (Lazy.force Ec448.ed448_basepoint)
              in
              let rhs =
                Ec448.ed448_add r_point (Ec448.ed448_mul k a_point)
              in
              Ok (Ec448.ed448_equal lhs rhs)
            end)

(* Pure Ed448 through the exact-L path; supersedes the
   round-15 2^446-bound ed448_verify for new callers. *)
let ed448_verify_exact public_key message signature =
  match ed448_verify_variant Ed448_pure public_key message signature with
  | Ok verdict -> verdict
  | Error _ -> false

(* ---------- signing本体 (RFC 8032 5.2.2) ---------- *)

(* Secret expansion: h = SHAKE256(sk, 114); prune the
   first 57 bytes (h[0] &= 252, h[55] |= 128, h[56] = 0)
   to form s; the second 57 bytes are the nonce prefix. *)
let ed448_expand_secret secret_key =
  if String.length secret_key <> 57 then
    Error "Ed448 secret key must be 57 bytes"
  else begin
    let h = Ec448.shake256 ~out_len:114 secret_key in
    let s = Bytes.of_string (String.sub h 0 57) in
    Bytes.set s 0 (Char.chr (Char.code (Bytes.get s 0) land 252));
    Bytes.set s 55 (Char.chr (Char.code (Bytes.get s 55) lor 128));
    Bytes.set s 56 '\000';
    Ok (Bytes.to_string s, String.sub h 57 57)
  end

let ed448_public_key_of_secret secret_key =
  match ed448_expand_secret secret_key with
  | Error e -> Error e
  | Ok (s, _) ->
      Ok
        (ed448_encode_point
           (Ec448.ed448_mul s (Lazy.force Ec448.ed448_basepoint)))

(* Sign: r = SHAKE256(dom4 || prefix || M', 114) mod L,
   R = [r]B, k = SHAKE256(dom4 || R || A || M', 114) mod L,
   S = (r + k*s) mod L; signature is R || S (114 bytes).
   Deterministic: no entropy is consumed, exactly as
   RFC 8032 specifies. *)
let ed448_sign_variant variant secret_key message =
  match (ed448_dom4 variant, ed448_expand_secret secret_key) with
  | Error e, _ | _, Error e -> Error e
  | Ok dom4, Ok (s, prefix) -> (
      match ed448_public_key_of_secret secret_key with
      | Error e -> Error e
      | Ok public_key ->
          let effective = ed448_effective_message variant message in
          let r =
            scalar_mod_l
              (Ec448.shake256 ~out_len:114
                 (dom4 ^ prefix ^ effective))
          in
          let r_encoded =
            ed448_encode_point
              (Ec448.ed448_mul r (Lazy.force Ec448.ed448_basepoint))
          in
          let k =
            scalar_mod_l
              (Ec448.shake256 ~out_len:114
                 (dom4 ^ r_encoded ^ public_key ^ effective))
          in
          let s_value =
            scalar_add_mod_l r (scalar_mul_mod_l k s)
          in
          Ok (r_encoded ^ s_value))

let ed448_sign secret_key message =
  ed448_sign_variant Ed448_pure secret_key message

(* ---------- batch verification shape ---------- *)

(* Batch equation over injected 128-bit coefficients z_i
   (entropy is the caller's; the shape is what is
   transcribed): [sum z_i S_i]B = sum z_i R_i +
   sum z_i k_i A_i, all scalars mod L.  A coefficient of
   zero, a bad length, or S_i >= L fails the batch closed
   before any point arithmetic, as in ring's batch API. *)
type ed448_batch_entry = {
  be_variant : ed448_variant;
  be_public_key : string;
  be_message : string;
  be_signature : string;
  be_coefficient : string; (* 16 bytes, little-endian, nonzero *)
}

let ed448_batch_verify entries =
  let rec prepare acc = function
    | [] -> Ok (List.rev acc)
    | entry :: rest ->
        if String.length entry.be_coefficient <> 16
           || entry.be_coefficient = String.make 16 '\000'
        then Error "batch coefficient must be 16 nonzero bytes"
        else if String.length entry.be_public_key <> 57
                || String.length entry.be_signature <> 114
        then Error "batch entry key/signature length"
        else
          let s_bytes = String.sub entry.be_signature 57 57 in
          if not (scalar_lt_l s_bytes) then
            Error "batch entry S out of range"
          else
            match
              ( ed448_dom4 entry.be_variant,
                Ec448.ed448_decode_point entry.be_public_key,
                Ec448.ed448_decode_point
                  (String.sub entry.be_signature 0 57) )
            with
            | Error e, _, _ -> Error e
            | _, None, _ | _, _, None ->
                Error "batch entry point decode"
            | Ok dom4, Some a_point, Some r_point ->
                let effective =
                  ed448_effective_message entry.be_variant
                    entry.be_message
                in
                let k =
                  scalar_mod_l
                    (Ec448.shake256 ~out_len:114
                       (dom4
                        ^ String.sub entry.be_signature 0 57
                        ^ entry.be_public_key ^ effective))
                in
                prepare
                  ((entry, s_bytes, k, a_point, r_point) :: acc)
                  rest
  in
  match prepare [] entries with
  | Error e -> Error e
  | Ok prepared ->
      let lhs_scalar =
        List.fold_left
          (fun acc (entry, s_bytes, _, _, _) ->
            scalar_add_mod_l acc
              (scalar_mul_mod_l entry.be_coefficient s_bytes))
          (String.make 57 '\000') prepared
      in
      let lhs =
        Ec448.ed448_mul lhs_scalar
          (Lazy.force Ec448.ed448_basepoint)
      in
      let rhs =
        List.fold_left
          (fun acc (entry, _, k, a_point, r_point) ->
            let z = entry.be_coefficient in
            Ec448.ed448_add acc
              (Ec448.ed448_add
                 (Ec448.ed448_mul z r_point)
                 (Ec448.ed448_mul
                    (scalar_mul_mod_l z k) a_point)))
          (Lazy.force Ec448.ed448_identity) prepared
      in
      Ok (Ec448.ed448_equal lhs rhs)

let ed448_16_remaining_long_tail =
  [ "RFC 8032 test-vector byte verification (empty-message \
     Ed448/Ed448ph/Ed448ctx vectors; pending golden \
     r16-ed448-vectors, differential pass)";
    "constant-time scalar multiplication for signing \
     (shape in codex_config_complete_formula_ct; machine level is the \
     differential pass)" ]
