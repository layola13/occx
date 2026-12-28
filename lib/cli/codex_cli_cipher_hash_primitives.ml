(* Cli round-14 crypto primitives (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  Clears the round-13 registered long
   tail item "TLS cipher record protection + ECDSA/Ed25519 chain
   signatures (provider track / sqrequest shape)": rustls 0.23.46
   with the aws_lc_rs provider (codex-rs/Cargo.toml) negotiates
   TLS_AES_128_GCM_SHA256, TLS_AES_256_GCM_SHA384 and
   TLS_CHACHA20_POLY1305_SHA256, so the cli-side live body needs
   SHA-384/512, AES-GCM and ChaCha20-Poly1305 as executable
   semantics, plus the bignum operations the ECC file builds on.

   SHA-512 round/initial constants are derived, not transcribed:
   K[i] is the fractional part of the cube root of the i-th prime
   scaled by 2^64 and H[i] the fractional part of the square root
   of the i-th prime scaled by 2^64 (FIPS 180-4 4.2.3/5.3.5;
   SHA-384 uses the square roots of primes 9..16).  Integer roots
   over the round-10 bignum give the exact constants with no
   hand-copied table to mistype.  AES S-boxes are likewise
   generated from the GF(2^8) inverse + affine transform
   (FIPS 197 5.1.1).

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   minimum compile sanity only.  Reuse: Codex_cli_codec_hash_primitives
   (Bignum, Sha256, hex); ococ lib/cli.ml, lib/platform.ml,
   lib/http_server.ml and sqrequest/ checked -- opencode/Bun
   shapes, no codex TLS/AEAD wording, nothing carried verbatim per
   the lion criterion.  New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module B = P.Bignum

(* ================================================================ *)
(* 1. Bignum extensions over the round-10 30-bit-limb core          *)
(* ================================================================ *)

let bn_zero : B.t = [||]
let bn_one : B.t = [| 1 |]
let bn_of_int n =
  if n = 0 then bn_zero
  else B.normalize [| n land B.limb_mask; n lsr 30 |]
let bn_of_hex s = B.of_bytes_be (Option.value (P.bytes_of_hex s) ~default:"")
let bn_to_hex width a = P.hex_of_bytes (B.to_bytes_be a width)
let bn_is_zero a = Array.length a = 0
let bn_equal a b = B.compare a b = 0

(* Schoolbook multiply; limb products fit in Int64 with carry. *)
let bn_mul a b =
  if bn_is_zero a || bn_is_zero b then bn_zero
  else begin
    let la = Array.length a and lb = Array.length b in
    let out = Array.make (la + lb) 0 in
    for i = 0 to la - 1 do
      let carry = ref 0L in
      for j = 0 to lb - 1 do
        let cur =
          Int64.add
            (Int64.of_int out.(i + j))
            (Int64.add
               (Int64.mul (Int64.of_int a.(i)) (Int64.of_int b.(j)))
               !carry)
        in
        out.(i + j) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
        carry := Int64.shift_right_logical cur 30
      done;
      out.(i + lb) <- Int64.to_int !carry
    done;
    B.normalize out
  end

let bn_shift_left a bits =
  if bn_is_zero a then bn_zero
  else begin
    let limbs = bits / 30 and shift = bits mod 30 in
    let n = Array.length a in
    let out = Array.make (n + limbs + 1) 0 in
    for i = 0 to n - 1 do
      let v = a.(i) lsl shift in
      out.(i + limbs) <- out.(i + limbs) lor (v land B.limb_mask);
      out.(i + limbs + 1) <- out.(i + limbs + 1) lor (v lsr 30)
    done;
    B.normalize out
  end

let bn_shift_right a bits =
  let limbs = bits / 30 and shift = bits mod 30 in
  let n = Array.length a in
  if limbs >= n then bn_zero
  else begin
    let out = Array.make (n - limbs) 0 in
    for i = limbs to n - 1 do
      let low = a.(i) lsr shift in
      let high =
        if shift > 0 && i + 1 < n then (a.(i + 1) lsl (30 - shift)) land B.limb_mask
        else 0
      in
      out.(i - limbs) <- low lor high
    done;
    B.normalize out
  end

(* Bit-by-bit long division: adequate for the operand sizes here
   (<= 512 bits in key derivation, <= 1024 in Poly1305/GHASH-free
   paths) and obviously correct. *)
let bn_divmod a m =
  if bn_is_zero m then invalid_arg "bn_divmod: zero modulus";
  if B.compare a m < 0 then (bn_zero, a)
  else begin
    let q = ref bn_zero and r = ref bn_zero in
    for i = B.bit_length a - 1 downto 0 do
      r := bn_shift_left !r 1;
      if B.test_bit a i then r := B.add !r bn_one;
      q := bn_shift_left !q 1;
      if B.compare !r m >= 0 then begin
        r := B.sub !r m;
        q := B.add !q bn_one
      end
    done;
    (!q, !r)
  end

let bn_mod a m = snd (bn_divmod a m)
let bn_mulmod a b m = bn_mod (bn_mul a b) m

let bn_addmod a b m =
  let s = B.add a b in
  if B.compare s m >= 0 then B.sub s m else s

let bn_submod a b m =
  if B.compare a b >= 0 then B.sub a b else B.sub (B.add a m) b

let bn_negmod a m = if bn_is_zero a then a else B.sub m a

(* Inverse modulo a prime (Fermat); every modulus used below is
   prime (curve fields, group orders, 2^255-19). *)
let bn_inv_prime a m =
  B.modexp a (B.sub m (bn_of_int 2)) m

(* Integer k-th root by Newton iteration from a power-of-two seed
   above the root; converges downward to floor(root). *)
let bn_iroot k a =
  if bn_is_zero a then bn_zero
  else begin
    let bits = B.bit_length a in
    let seed_bits = (bits + k - 1) / k + 1 in
    let x = ref (bn_shift_left bn_one seed_bits) in
    let rec pow_int base e =
      if e = 0 then bn_one
      else if e mod 2 = 0 then
        let h = pow_int base (e / 2) in
        bn_mul h h
      else bn_mul base (pow_int base (e - 1))
    in
    let rec step () =
      let xkm1 = pow_int !x (k - 1) in
      let q = fst (bn_divmod a xkm1) in
      let next =
        fst
          (bn_divmod
             (B.add (bn_mul (bn_of_int (k - 1)) !x) q)
             (bn_of_int k))
      in
      if B.compare next !x >= 0 then !x
      else begin
        x := next;
        step ()
      end
    in
    let r = step () in
    (* Newton may stop one above/below; settle exactly. *)
    let r = ref r in
    while B.compare (pow_int (B.add !r bn_one) k) a <= 0 do
      r := B.add !r bn_one
    done;
    while B.compare (pow_int !r k) a > 0 do
      r := B.sub !r bn_one
    done;
    !r
  end

let first_primes n =
  let rec is_prime d x = d * d > x || (x mod d <> 0 && is_prime (d + 1) x) in
  let rec go acc candidate =
    if List.length acc >= n then List.rev acc
    else if candidate < 2 || is_prime 2 candidate then
      go (candidate :: acc) (candidate + 1)
    else go acc (candidate + 1)
  in
  go [] 2

(* Fractional part of root(p) scaled by 2^64, as Int64 bits:
   floor(root(p * 2^(64k))) mod 2^64. *)
let frac_root64 k prime =
  let scaled = bn_shift_left (bn_of_int prime) (64 * k) in
  let root = bn_iroot k scaled in
  let low = bn_mod root (bn_shift_left bn_one 64) in
  let bytes = B.to_bytes_be low 8 in
  let acc = ref 0L in
  String.iter
    (fun c ->
      acc := Int64.logor (Int64.shift_left !acc 8) (Int64.of_int (Char.code c)))
    bytes;
  !acc

(* ================================================================ *)
(* 2. SHA-512 / SHA-384 (FIPS 180-4)                                *)
(* ================================================================ *)

module Sha512 = struct
  let k_table =
    lazy (Array.of_list (List.map (frac_root64 3) (first_primes 80)))

  let h512 =
    lazy (Array.of_list (List.map (frac_root64 2) (first_primes 8)))

  let h384 =
    lazy
      (Array.of_list
         (List.map (frac_root64 2)
            (List.filteri (fun i _ -> i >= 8 && i < 16) (first_primes 16))))

  let rotr x n =
    Int64.logor (Int64.shift_right_logical x n) (Int64.shift_left x (64 - n))

  let digest_with h0 out_len message =
    let k = Lazy.force k_table in
    let h = Array.copy h0 in
    let len = String.length message in
    let padded_len =
      let total = len + 1 + 16 in
      ((total + 127) / 128) * 128
    in
    let buf = Bytes.make padded_len '\x00' in
    Bytes.blit_string message 0 buf 0 len;
    Bytes.set buf len '\x80';
    (* 128-bit big-endian bit length; high half zero here. *)
    let bit_len = Int64.mul (Int64.of_int len) 8L in
    for i = 0 to 7 do
      Bytes.set buf
        (padded_len - 1 - i)
        (Char.chr
           (Int64.to_int
              (Int64.logand (Int64.shift_right_logical bit_len (8 * i)) 0xffL)))
    done;
    let w = Array.make 80 0L in
    let get64 off =
      let acc = ref 0L in
      for i = 0 to 7 do
        acc :=
          Int64.logor (Int64.shift_left !acc 8)
            (Int64.of_int (Char.code (Bytes.get buf (off + i))))
      done;
      !acc
    in
    let block = ref 0 in
    while !block < padded_len do
      for t = 0 to 15 do
        w.(t) <- get64 (!block + (t * 8))
      done;
      for t = 16 to 79 do
        let s0 =
          Int64.logxor (rotr w.(t - 15) 1)
            (Int64.logxor (rotr w.(t - 15) 8)
               (Int64.shift_right_logical w.(t - 15) 7))
        in
        let s1 =
          Int64.logxor (rotr w.(t - 2) 19)
            (Int64.logxor (rotr w.(t - 2) 61)
               (Int64.shift_right_logical w.(t - 2) 6))
        in
        w.(t) <-
          Int64.add w.(t - 16)
            (Int64.add s0 (Int64.add w.(t - 7) s1))
      done;
      let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
      let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
      for t = 0 to 79 do
        let s1 =
          Int64.logxor (rotr !e 14) (Int64.logxor (rotr !e 18) (rotr !e 41))
        in
        let ch =
          Int64.logxor (Int64.logand !e !f)
            (Int64.logand (Int64.lognot !e) !g)
        in
        let temp1 =
          Int64.add !hh
            (Int64.add s1 (Int64.add ch (Int64.add k.(t) w.(t))))
        in
        let s0 =
          Int64.logxor (rotr !a 28) (Int64.logxor (rotr !a 34) (rotr !a 39))
        in
        let maj =
          Int64.logxor (Int64.logand !a !b)
            (Int64.logxor (Int64.logand !a !c) (Int64.logand !b !c))
        in
        let temp2 = Int64.add s0 maj in
        hh := !g;
        g := !f;
        f := !e;
        e := Int64.add !d temp1;
        d := !c;
        c := !b;
        b := !a;
        a := Int64.add temp1 temp2
      done;
      h.(0) <- Int64.add h.(0) !a;
      h.(1) <- Int64.add h.(1) !b;
      h.(2) <- Int64.add h.(2) !c;
      h.(3) <- Int64.add h.(3) !d;
      h.(4) <- Int64.add h.(4) !e;
      h.(5) <- Int64.add h.(5) !f;
      h.(6) <- Int64.add h.(6) !g;
      h.(7) <- Int64.add h.(7) !hh;
      block := !block + 128
    done;
    let out = Bytes.make 64 '\x00' in
    for i = 0 to 7 do
      for j = 0 to 7 do
        Bytes.set out
          ((i * 8) + j)
          (Char.chr
             (Int64.to_int
                (Int64.logand
                   (Int64.shift_right_logical h.(i) (56 - (8 * j)))
                   0xffL)))
      done
    done;
    String.sub (Bytes.to_string out) 0 out_len

  let digest message = digest_with (Lazy.force h512) 64 message
  let digest384 message = digest_with (Lazy.force h384) 48 message
end

(* Generic HMAC/HKDF over a hash with its block/output sizes; the
   SHA-256 instance must agree with round-13's hmac_sha256. *)
type hash_alg = {
  ha_name : string;
  ha_digest : string -> string;
  ha_block_len : int;
  ha_out_len : int;
}

let hash_sha256 =
  { ha_name = "sha256"; ha_digest = P.Sha256.digest; ha_block_len = 64; ha_out_len = 32 }

let hash_sha384 =
  { ha_name = "sha384"; ha_digest = Sha512.digest384; ha_block_len = 128; ha_out_len = 48 }

let hash_sha512 =
  { ha_name = "sha512"; ha_digest = Sha512.digest; ha_block_len = 128; ha_out_len = 64 }

let hmac hash ~key message =
  let key =
    if String.length key > hash.ha_block_len then hash.ha_digest key else key
  in
  let key = key ^ String.make (hash.ha_block_len - String.length key) '\x00' in
  let xor_with byte =
    String.map (fun c -> Char.chr (Char.code c lxor byte)) key
  in
  hash.ha_digest (xor_with 0x5c ^ hash.ha_digest (xor_with 0x36 ^ message))

let hkdf_extract hash ~salt ~ikm =
  let salt =
    if salt = "" then String.make hash.ha_out_len '\x00' else salt
  in
  hmac hash ~key:salt ikm

let hkdf_expand hash ~prk ~info ~length =
  let rec go counter prev acc produced =
    if produced >= length then
      String.sub (String.concat "" (List.rev acc)) 0 length
    else
      let block =
        hmac hash ~key:prk (prev ^ info ^ String.make 1 (Char.chr counter))
      in
      go (counter + 1) block (block :: acc) (produced + String.length block)
  in
  if length = 0 then "" else go 1 "" [] 0

let hkdf_expand_label hash ~secret ~label ~context ~length =
  let u16be n =
    String.make 1 (Char.chr ((n lsr 8) land 0xff))
    ^ String.make 1 (Char.chr (n land 0xff))
  in
  let vec8 s = String.make 1 (Char.chr (String.length s)) ^ s in
  let info = u16be length ^ vec8 ("tls13 " ^ label) ^ vec8 context in
  hkdf_expand hash ~prk:secret ~info ~length

let derive_secret hash ~secret ~label ~transcript_hash =
  hkdf_expand_label hash ~secret ~label ~context:transcript_hash
    ~length:hash.ha_out_len

(* ================================================================ *)
(* 3. AES block encryption (FIPS 197), encrypt direction only:      *)
(*    GCM counter mode never needs the inverse cipher.              *)
(* ================================================================ *)

let gf_mul a b =
  let rec go a b acc =
    if b = 0 then acc
    else
      let acc = if b land 1 <> 0 then acc lxor a else acc in
      let a =
        let shifted = a lsl 1 in
        if a land 0x80 <> 0 then (shifted lxor 0x11b) land 0xff
        else shifted land 0xff
      in
      go a (b lsr 1) acc
  in
  go a b 0

let gf_pow a e =
  let rec go base e acc =
    if e = 0 then acc
    else if e mod 2 = 0 then go (gf_mul base base) (e / 2) acc
    else go base (e - 1) (gf_mul acc base)
  in
  go a e 1

let aes_sbox =
  lazy
    (Array.init 256 (fun x ->
         let inv = if x = 0 then 0 else gf_pow x 254 in
         let rotl v n = ((v lsl n) lor (v lsr (8 - n))) land 0xff in
         inv lxor rotl inv 1 lxor rotl inv 2 lxor rotl inv 3
         lxor rotl inv 4 lxor 0x63))

(* Key expansion for Nk = 4/6/8; returns Nr+1 round keys of 16. *)
let aes_expand_key key =
  let sbox = Lazy.force aes_sbox in
  let nk = String.length key / 4 in
  if not (List.mem nk [ 4; 6; 8 ]) then invalid_arg "aes key length";
  let nr = nk + 6 in
  let w = Array.make (4 * (nr + 1)) 0l in
  let byte i = Int32.of_int (Char.code key.[i]) in
  for i = 0 to nk - 1 do
    w.(i) <-
      Int32.logor (Int32.shift_left (byte (4 * i)) 24)
        (Int32.logor (Int32.shift_left (byte ((4 * i) + 1)) 16)
           (Int32.logor (Int32.shift_left (byte ((4 * i) + 2)) 8)
              (byte ((4 * i) + 3))))
  done;
  let sub_word word =
    let sub shift =
      Int32.shift_left
        (Int32.of_int
           sbox.(Int32.to_int
                   (Int32.logand (Int32.shift_right_logical word shift) 0xffl)))
        shift
    in
    Int32.logor (sub 24) (Int32.logor (sub 16) (Int32.logor (sub 8) (sub 0)))
  in
  let rcon = ref 1 in
  for i = nk to (4 * (nr + 1)) - 1 do
    let temp = ref w.(i - 1) in
    if i mod nk = 0 then begin
      let rotated =
        Int32.logor (Int32.shift_left !temp 8)
          (Int32.shift_right_logical !temp 24)
      in
      temp :=
        Int32.logxor (sub_word rotated)
          (Int32.shift_left (Int32.of_int !rcon) 24);
      rcon := gf_mul !rcon 2
    end
    else if nk > 6 && i mod nk = 4 then temp := sub_word !temp;
    w.(i) <- Int32.logxor w.(i - nk) !temp
  done;
  (nr, w)

let aes_encrypt_block ~key block =
  if String.length block <> 16 then invalid_arg "aes block length";
  let sbox = Lazy.force aes_sbox in
  let nr, w = aes_expand_key key in
  (* state column-major: state.(r + 4c) *)
  let state = Array.init 16 (fun i -> Char.code block.[i]) in
  let add_round_key round =
    for c = 0 to 3 do
      let word = w.((round * 4) + c) in
      for r = 0 to 3 do
        state.(r + (4 * c)) <-
          state.(r + (4 * c))
          lxor Int32.to_int
                 (Int32.logand
                    (Int32.shift_right_logical word (24 - (8 * r)))
                    0xffl)
      done
    done
  in
  let sub_bytes () =
    for i = 0 to 15 do
      state.(i) <- sbox.(state.(i))
    done
  in
  let shift_rows () =
    let old = Array.copy state in
    for r = 0 to 3 do
      for c = 0 to 3 do
        state.(r + (4 * c)) <- old.(r + (4 * ((c + r) mod 4)))
      done
    done
  in
  let mix_columns () =
    for c = 0 to 3 do
      let a0 = state.(4 * c) and a1 = state.(1 + (4 * c)) in
      let a2 = state.(2 + (4 * c)) and a3 = state.(3 + (4 * c)) in
      state.(4 * c) <-
        gf_mul a0 2 lxor gf_mul a1 3 lxor a2 lxor a3;
      state.(1 + (4 * c)) <-
        a0 lxor gf_mul a1 2 lxor gf_mul a2 3 lxor a3;
      state.(2 + (4 * c)) <-
        a0 lxor a1 lxor gf_mul a2 2 lxor gf_mul a3 3;
      state.(3 + (4 * c)) <-
        gf_mul a0 3 lxor a1 lxor a2 lxor gf_mul a3 2
    done
  in
  add_round_key 0;
  for round = 1 to nr - 1 do
    sub_bytes ();
    shift_rows ();
    mix_columns ();
    add_round_key round
  done;
  sub_bytes ();
  shift_rows ();
  add_round_key nr;
  String.init 16 (fun i -> Char.chr state.(i))

(* ================================================================ *)
(* 4. AES-GCM AEAD (NIST SP 800-38D), 96-bit nonce, 128-bit tag     *)
(* ================================================================ *)

(* GHASH multiplication in GF(2^128) with the GCM polynomial;
   operands are 16-byte big-endian strings, bit order per spec. *)
let ghash_mul x y =
  let get_bit s i =
    (Char.code s.[i / 8] lsr (7 - (i mod 8))) land 1
  in
  let z = Bytes.make 16 '\x00' in
  let v = Bytes.of_string y in
  for i = 0 to 127 do
    if get_bit x i = 1 then
      for j = 0 to 15 do
        Bytes.set z j
          (Char.chr (Char.code (Bytes.get z j) lxor Char.code (Bytes.get v j)))
      done;
    let lsb = Char.code (Bytes.get v 15) land 1 in
    for j = 15 downto 1 do
      Bytes.set v j
        (Char.chr
           ((Char.code (Bytes.get v j) lsr 1)
            lor ((Char.code (Bytes.get v (j - 1)) land 1) lsl 7)))
    done;
    Bytes.set v 0 (Char.chr (Char.code (Bytes.get v 0) lsr 1));
    if lsb = 1 then
      Bytes.set v 0 (Char.chr (Char.code (Bytes.get v 0) lxor 0xe1))
  done;
  Bytes.to_string z

let xor_strings a b =
  String.init (String.length a) (fun i ->
      Char.chr (Char.code a.[i] lxor Char.code b.[i]))

let ghash ~h ~aad ~ciphertext =
  let pad16 s =
    let rem = String.length s mod 16 in
    if rem = 0 then s else s ^ String.make (16 - rem) '\x00'
  in
  let len_block =
    let u64be n =
      let out = Bytes.make 8 '\x00' in
      let v = ref (Int64.of_int n) in
      for i = 7 downto 0 do
        Bytes.set out i (Char.chr (Int64.to_int (Int64.logand !v 0xffL)));
        v := Int64.shift_right_logical !v 8
      done;
      Bytes.to_string out
    in
    u64be (String.length aad * 8) ^ u64be (String.length ciphertext * 8)
  in
  let data = pad16 aad ^ pad16 ciphertext ^ len_block in
  let acc = ref (String.make 16 '\x00') in
  for off = 0 to String.length data / 16 - 1 do
    acc :=
      ghash_mul (xor_strings !acc (String.sub data (off * 16) 16)) h
  done;
  !acc

let aes_gcm_crypt ~key ~nonce data =
  if String.length nonce <> 12 then invalid_arg "gcm nonce length";
  let out = Bytes.of_string data in
  let counter = ref 2 in
  let off = ref 0 in
  while !off < String.length data do
    let ctr_block =
      nonce
      ^ String.init 4 (fun i ->
            Char.chr ((!counter lsr (24 - (8 * i))) land 0xff))
    in
    let keystream = aes_encrypt_block ~key ctr_block in
    let take = min 16 (String.length data - !off) in
    for i = 0 to take - 1 do
      Bytes.set out (!off + i)
        (Char.chr
           (Char.code data.[!off + i] lxor Char.code keystream.[i]))
    done;
    incr counter;
    off := !off + take
  done;
  Bytes.to_string out

let aes_gcm_seal ~key ~nonce ~aad plaintext =
  let h = aes_encrypt_block ~key (String.make 16 '\x00') in
  let ciphertext = aes_gcm_crypt ~key ~nonce plaintext in
  let s = ghash ~h ~aad ~ciphertext in
  let j0 = nonce ^ "\x00\x00\x00\x01" in
  let tag = xor_strings s (aes_encrypt_block ~key j0) in
  (ciphertext, tag)

let aes_gcm_open ~key ~nonce ~aad ~ciphertext ~tag =
  let h = aes_encrypt_block ~key (String.make 16 '\x00') in
  let s = ghash ~h ~aad ~ciphertext in
  let j0 = nonce ^ "\x00\x00\x00\x01" in
  let expected = xor_strings s (aes_encrypt_block ~key j0) in
  if String.length tag <> 16 then None
  else
    let diff = ref 0 in
    for i = 0 to 15 do
      diff := !diff lor (Char.code expected.[i] lxor Char.code tag.[i])
    done;
    if !diff <> 0 then None
    else Some (aes_gcm_crypt ~key ~nonce ciphertext)

(* ================================================================ *)
(* 5. ChaCha20 + Poly1305 AEAD (RFC 8439)                           *)
(* ================================================================ *)

let load32_le s off =
  let acc = ref 0l in
  for i = 3 downto 0 do
    acc :=
      Int32.logor (Int32.shift_left !acc 8)
        (Int32.of_int (Char.code s.[off + i]))
  done;
  !acc

let store32_le v =
  String.init 4 (fun i ->
      Char.chr
        (Int32.to_int
           (Int32.logand (Int32.shift_right_logical v (8 * i)) 0xffl)))

let chacha20_block ~key ~nonce ~counter =
  if String.length key <> 32 || String.length nonce <> 12 then
    invalid_arg "chacha20 key/nonce length";
  let constants = "expand 32-byte k" in
  let state = Array.make 16 0l in
  for i = 0 to 3 do
    state.(i) <- load32_le constants (4 * i)
  done;
  for i = 0 to 7 do
    state.(4 + i) <- load32_le key (4 * i)
  done;
  state.(12) <- Int32.of_int counter;
  for i = 0 to 2 do
    state.(13 + i) <- load32_le nonce (4 * i)
  done;
  let working = Array.copy state in
  let rotl v n =
    Int32.logor (Int32.shift_left v n) (Int32.shift_right_logical v (32 - n))
  in
  let quarter a b c d =
    working.(a) <- Int32.add working.(a) working.(b);
    working.(d) <- rotl (Int32.logxor working.(d) working.(a)) 16;
    working.(c) <- Int32.add working.(c) working.(d);
    working.(b) <- rotl (Int32.logxor working.(b) working.(c)) 12;
    working.(a) <- Int32.add working.(a) working.(b);
    working.(d) <- rotl (Int32.logxor working.(d) working.(a)) 8;
    working.(c) <- Int32.add working.(c) working.(d);
    working.(b) <- rotl (Int32.logxor working.(b) working.(c)) 7
  in
  for _ = 1 to 10 do
    quarter 0 4 8 12;
    quarter 1 5 9 13;
    quarter 2 6 10 14;
    quarter 3 7 11 15;
    quarter 0 5 10 15;
    quarter 1 6 11 12;
    quarter 2 7 8 13;
    quarter 3 4 9 14
  done;
  String.concat ""
    (List.init 16 (fun i -> store32_le (Int32.add working.(i) state.(i))))

let chacha20_crypt ~key ~nonce ~initial_counter data =
  let out = Bytes.of_string data in
  let counter = ref initial_counter and off = ref 0 in
  while !off < String.length data do
    let keystream = chacha20_block ~key ~nonce ~counter:!counter in
    let take = min 64 (String.length data - !off) in
    for i = 0 to take - 1 do
      Bytes.set out (!off + i)
        (Char.chr (Char.code data.[!off + i] lxor Char.code keystream.[i]))
    done;
    incr counter;
    off := !off + take
  done;
  Bytes.to_string out

let bn_of_bytes_le s =
  let n = String.length s in
  B.of_bytes_be (String.init n (fun i -> s.[n - 1 - i]))

let bn_to_bytes_le width a =
  let be = B.to_bytes_be a width in
  String.init width (fun i -> be.[width - 1 - i])

(* Poly1305 (RFC 8439 2.5): clamp r, accumulate modulo 2^130-5. *)
let poly1305_mac ~key message =
  if String.length key <> 32 then invalid_arg "poly1305 key length";
  let r_bytes = Bytes.of_string (String.sub key 0 16) in
  List.iter
    (fun i ->
      Bytes.set r_bytes i (Char.chr (Char.code (Bytes.get r_bytes i) land 0x0f)))
    [ 3; 7; 11; 15 ];
  List.iter
    (fun i ->
      Bytes.set r_bytes i (Char.chr (Char.code (Bytes.get r_bytes i) land 0xfc)))
    [ 4; 8; 12 ];
  let r = bn_of_bytes_le (Bytes.to_string r_bytes) in
  let s = bn_of_bytes_le (String.sub key 16 16) in
  let p = B.sub (bn_shift_left bn_one 130) (bn_of_int 5) in
  let acc = ref bn_zero in
  let off = ref 0 in
  while !off < String.length message do
    let take = min 16 (String.length message - !off) in
    let block = String.sub message !off take ^ "\x01" in
    let n = bn_of_bytes_le block in
    acc := bn_mulmod (bn_addmod !acc n p) r p;
    off := !off + take
  done;
  let tag = bn_mod (B.add !acc s) (bn_shift_left bn_one 128) in
  bn_to_bytes_le 16 tag

let pad16_len n = if n mod 16 = 0 then 0 else 16 - (n mod 16)

let chacha20_poly1305_seal ~key ~nonce ~aad plaintext =
  let poly_key =
    String.sub (chacha20_block ~key ~nonce ~counter:0) 0 32
  in
  let ciphertext =
    chacha20_crypt ~key ~nonce ~initial_counter:1 plaintext
  in
  let u64le n =
    String.init 8 (fun i -> Char.chr ((n lsr (8 * i)) land 0xff))
  in
  let mac_data =
    aad
    ^ String.make (pad16_len (String.length aad)) '\x00'
    ^ ciphertext
    ^ String.make (pad16_len (String.length ciphertext)) '\x00'
    ^ u64le (String.length aad)
    ^ u64le (String.length ciphertext)
  in
  (ciphertext, poly1305_mac ~key:poly_key mac_data)

let chacha20_poly1305_open ~key ~nonce ~aad ~ciphertext ~tag =
  let poly_key =
    String.sub (chacha20_block ~key ~nonce ~counter:0) 0 32
  in
  let u64le n =
    String.init 8 (fun i -> Char.chr ((n lsr (8 * i)) land 0xff))
  in
  let mac_data =
    aad
    ^ String.make (pad16_len (String.length aad)) '\x00'
    ^ ciphertext
    ^ String.make (pad16_len (String.length ciphertext)) '\x00'
    ^ u64le (String.length aad)
    ^ u64le (String.length ciphertext)
  in
  let expected = poly1305_mac ~key:poly_key mac_data in
  if String.length tag <> 16 then None
  else
    let diff = ref 0 in
    for i = 0 to 15 do
      diff := !diff lor (Char.code expected.[i] lxor Char.code tag.[i])
    done;
    if !diff <> 0 then None
    else
      Some (chacha20_crypt ~key ~nonce ~initial_counter:1 ciphertext)
