(* age scrypt recipient encryption (the format secrets/src/local.rs
   produces via the Rust `age` crate: ScryptRecipient/Identity).
   Upstream: secrets/src/local.rs encrypt_with_passphrase /
   decrypt_with_passphrase; wire format is age-encryption.org/v1
   (scrypt stanza, header MAC, STREAM ChaCha20-Poly1305 payload).
   Reuse: ChaCha20-Poly1305 mechanism mirrors ococ
   sqrequest/bear_chacha.ml (bear ocaml-sci, RFC 8439) re-expressed
   here because provider lib has no sqrequest dune dependency;
   SHA-256 is Codex_encoding_utilities.sha256. Not constant-time, same caveat as
   ococ native crypto cores. *)

module U = Codex_encoding_utilities

(* ---------- base64 standard, no padding (age header encoding) ---------- *)

let b64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let b64_encode_nopad s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i + 3 <= n then begin
      let a = Char.code s.[i] and b = Char.code s.[i + 1] and c = Char.code s.[i + 2] in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf b64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
      Buffer.add_char buf b64_alphabet.[c land 63];
      go (i + 3)
    end
    else if i + 2 = n then begin
      let a = Char.code s.[i] and b = Char.code s.[i + 1] in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf b64_alphabet.[(b land 15) lsl 2]
    end
    else if i + 1 = n then begin
      let a = Char.code s.[i] in
      Buffer.add_char buf b64_alphabet.[a lsr 2];
      Buffer.add_char buf b64_alphabet.[(a land 3) lsl 4]
    end
  in
  go 0;
  Buffer.contents buf

let b64_encode_padded s =
  let e = b64_encode_nopad s in
  match String.length s mod 3 with
  | 1 -> e ^ "=="
  | 2 -> e ^ "="
  | _ -> e

let b64_value c =
  match c with
  | 'A' .. 'Z' -> Char.code c - Char.code 'A'
  | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
  | '0' .. '9' -> Char.code c - Char.code '0' + 52
  | '+' -> 62
  | '/' -> 63
  | _ -> -1

let b64_decode_nopad s =
  let n = String.length s in
  if n mod 4 = 1 then Error "invalid base64 length"
  else
    try
      let buf = Buffer.create (n * 3 / 4 + 3) in
      let v i =
        let x = b64_value s.[i] in
        if x < 0 then raise (Invalid_argument "b64") else x
      in
      let rec go i =
        if i + 4 <= n then begin
          let a = v i and b = v (i + 1) and c = v (i + 2) and d = v (i + 3) in
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
          Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
          go (i + 4)
        end
        else if i + 3 = n then begin
          let a = v i and b = v (i + 1) and c = v (i + 2) in
          (* canonical encoding: the unused low bits of the
             final character must be zero (base64ct rejects
             non-zero trailing bits) *)
          if c land 3 <> 0 then raise (Invalid_argument "b64");
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
          Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)))
        end
        else if i + 2 = n then begin
          let a = v i and b = v (i + 1) in
          if b land 15 <> 0 then raise (Invalid_argument "b64");
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)))
        end
      in
      go 0;
      Ok (Buffer.contents buf)
    with Invalid_argument _ -> Error "invalid base64 character"

(* ---------- HMAC / HKDF / PBKDF2 over SHA-256 ---------- *)

let hmac_sha256 ~key message =
  let key = if String.length key > 64 then U.sha256 key else key in
  let key = key ^ String.make (64 - String.length key) '\x00' in
  let ipad = String.map (fun c -> Char.chr (Char.code c lxor 0x36)) key in
  let opad = String.map (fun c -> Char.chr (Char.code c lxor 0x5c)) key in
  U.sha256 (opad ^ U.sha256 (ipad ^ message))

let hkdf_sha256 ~salt ~ikm ~info len =
  (* RFC 5869: L <= 255 * HashLen; the counter is one octet *)
  if len < 0 || len > 255 * 32 then
    invalid_arg "hkdf_sha256: length out of range";
  let salt = if salt = "" then String.make 32 '\x00' else salt in
  let prk = hmac_sha256 ~key:salt ikm in
  let rec go prev counter acc =
    if String.length acc >= len then String.sub acc 0 len
    else
      let t =
        hmac_sha256 ~key:prk (prev ^ info ^ String.make 1 (Char.chr counter))
      in
      go t (counter + 1) (acc ^ t)
  in
  go "" 1 ""

let pbkdf2_sha256 ~password ~salt ~iterations len =
  if iterations < 1 then invalid_arg "pbkdf2_sha256: iterations";
  if len < 0 then invalid_arg "pbkdf2_sha256: length";
  let block i =
    let idx =
      String.init 4 (fun k -> Char.chr ((i lsr (24 - (8 * k))) land 0xff))
    in
    let u0 = hmac_sha256 ~key:password (salt ^ idx) in
    let rec iter n u acc =
      if n = 0 then acc
      else
        let u' = hmac_sha256 ~key:password u in
        let acc =
          String.init 32 (fun k ->
              Char.chr (Char.code acc.[k] lxor Char.code u'.[k]))
        in
        iter (n - 1) u' acc
    in
    iter (iterations - 1) u0 u0
  in
  let blocks = (len + 31) / 32 in
  let out = Buffer.create len in
  for i = 1 to blocks do
    Buffer.add_string out (block i)
  done;
  String.sub (Buffer.contents out) 0 len

(* ---------- scrypt (RFC 7914, r=8 p=1 as age uses) ---------- *)

let salsa20_8_core (b : Bytes.t) =
  (* Native-int arithmetic masked to 32 bits: values stay
     below 2^33, so no Int32 boxing in the hot loop. *)
  let x = Array.make 16 0 in
  for i = 0 to 15 do
    x.(i) <- Int32.to_int (Bytes.get_int32_le b (i * 4)) land 0xffffffff
  done;
  let orig = Array.copy x in
  let rotl v n = ((v lsl n) lor (v lsr (32 - n))) land 0xffffffff in
  let qr a b c d =
    Array.unsafe_set x b (Array.unsafe_get x b lxor rotl ((Array.unsafe_get x a + Array.unsafe_get x d) land 0xffffffff) 7);
    Array.unsafe_set x c (Array.unsafe_get x c lxor rotl ((Array.unsafe_get x b + Array.unsafe_get x a) land 0xffffffff) 9);
    Array.unsafe_set x d (Array.unsafe_get x d lxor rotl ((Array.unsafe_get x c + Array.unsafe_get x b) land 0xffffffff) 13);
    Array.unsafe_set x a (Array.unsafe_get x a lxor rotl ((Array.unsafe_get x d + Array.unsafe_get x c) land 0xffffffff) 18)
  in
  for _ = 1 to 4 do
    qr 0 4 8 12; qr 5 9 13 1; qr 10 14 2 6; qr 15 3 7 11;
    qr 0 1 2 3; qr 5 6 7 4; qr 10 11 8 9; qr 15 12 13 14
  done;
  for i = 0 to 15 do
    Bytes.set_int32_le b (i * 4)
      (Int32.of_int ((x.(i) + orig.(i)) land 0xffffffff))
  done

let block_mix (b : Bytes.t) r =
  let block_size = 128 * r in
  let x = Bytes.sub b (block_size - 64) 64 in
  let y = Bytes.create block_size in
  for i = 0 to (2 * r) - 1 do
    for k = 0 to 7 do
      Bytes.set_int64_le x (k * 8)
        (Int64.logxor (Bytes.get_int64_le x (k * 8))
           (Bytes.get_int64_le b ((i * 64) + (k * 8))))
    done;
    salsa20_8_core x;
    Bytes.blit x 0 y (i * 64) 64
  done;
  let out = Bytes.create block_size in
  for i = 0 to r - 1 do
    Bytes.blit y ((2 * i) * 64) out (i * 64) 64;
    Bytes.blit y (((2 * i) + 1) * 64) out ((r + i) * 64) 64
  done;
  out

let integerify (b : Bytes.t) r =
  let o = ((2 * r) - 1) * 64 in
  let v = ref 0L in
  for k = 7 downto 0 do
    v := Int64.logor (Int64.shift_left !v 8) (Int64.of_int (Char.code (Bytes.get b (o + k))))
  done;
  !v

let scrypt ~password ~salt ~log_n ~r ~p len =
  (* RFC 7914: N = 2^log_n > 1; r, p positive.  The upper
     bounds keep the shift and block-size products inside
     OCaml int instead of wrapping to a small allocation. *)
  if log_n < 1 || log_n > 30 then invalid_arg "scrypt: log_n";
  if r < 1 || r > 1 lsl 20 then invalid_arg "scrypt: r";
  if p < 1 || p > 1 lsl 20 then invalid_arg "scrypt: p";
  if len < 0 then invalid_arg "scrypt: length";
  let n = 1 lsl log_n in
  let block_size = 128 * r in
  let b = Bytes.of_string (pbkdf2_sha256 ~password ~salt ~iterations:1 (p * block_size)) in
  for i = 0 to p - 1 do
    let chunk = Bytes.sub b (i * block_size) block_size in
    let v = Array.make n (Bytes.create 0) in
    let x = ref chunk in
    for j = 0 to n - 1 do
      v.(j) <- Bytes.copy !x;
      x := block_mix !x r
    done;
    for _ = 0 to n - 1 do
      let j = Int64.to_int (Int64.logand (integerify !x r) (Int64.of_int (n - 1))) in
      for k = 0 to (block_size / 8) - 1 do
        Bytes.set_int64_le !x (k * 8)
          (Int64.logxor (Bytes.get_int64_le !x (k * 8))
             (Bytes.get_int64_le v.(j) (k * 8)))
      done;
      x := block_mix !x r
    done;
    Bytes.blit !x 0 b (i * block_size) block_size
  done;
  pbkdf2_sha256 ~password ~salt:(Bytes.to_string b) ~iterations:1 len

(* ---------- ChaCha20-Poly1305 (RFC 8439) ---------- *)

let chacha_block ~key ~nonce ~counter =
  if String.length key <> 32 then invalid_arg "chacha_block: key";
  if String.length nonce <> 12 then invalid_arg "chacha_block: nonce";
  let consts = "expand 32-byte k" in
  let st = Array.make 16 0l in
  let load s o =
    Int32.logor (Int32.of_int (Char.code s.[o]))
      (Int32.logor
         (Int32.shift_left (Int32.of_int (Char.code s.[o + 1])) 8)
         (Int32.logor
            (Int32.shift_left (Int32.of_int (Char.code s.[o + 2])) 16)
            (Int32.shift_left (Int32.of_int (Char.code s.[o + 3])) 24)))
  in
  for i = 0 to 3 do st.(i) <- load consts (i * 4) done;
  for i = 0 to 7 do st.(4 + i) <- load key (i * 4) done;
  st.(12) <- Int32.of_int counter;
  for i = 0 to 2 do st.(13 + i) <- load nonce (i * 4) done;
  let w = Array.copy st in
  let rotl v n = Int32.logor (Int32.shift_left v n) (Int32.shift_right_logical v (32 - n)) in
  let qr a b c d =
    w.(a) <- Int32.add w.(a) w.(b); w.(d) <- rotl (Int32.logxor w.(d) w.(a)) 16;
    w.(c) <- Int32.add w.(c) w.(d); w.(b) <- rotl (Int32.logxor w.(b) w.(c)) 12;
    w.(a) <- Int32.add w.(a) w.(b); w.(d) <- rotl (Int32.logxor w.(d) w.(a)) 8;
    w.(c) <- Int32.add w.(c) w.(d); w.(b) <- rotl (Int32.logxor w.(b) w.(c)) 7
  in
  for _ = 1 to 10 do
    qr 0 4 8 12; qr 1 5 9 13; qr 2 6 10 14; qr 3 7 11 15;
    qr 0 5 10 15; qr 1 6 11 12; qr 2 7 8 13; qr 3 4 9 14
  done;
  String.init 64 (fun i ->
      let v = Int32.add w.(i / 4) st.(i / 4) in
      Char.chr (Int32.to_int (Int32.shift_right_logical v (8 * (i mod 4))) land 0xff))

let chacha20_xor ~key ~nonce ~counter data =
  let n = String.length data in
  let out = Bytes.create n in
  let rec go off ctr =
    if off < n then begin
      let ks = chacha_block ~key ~nonce ~counter:ctr in
      let take = min 64 (n - off) in
      for i = 0 to take - 1 do
        Bytes.set out (off + i)
          (Char.chr (Char.code data.[off + i] lxor Char.code ks.[i]))
      done;
      go (off + take) (ctr + 1)
    end
  in
  go 0 counter;
  Bytes.to_string out

(* Poly1305 with 26-bit limbs via Int64 *)
let poly1305_mac ~key msg =
  if String.length key <> 32 then invalid_arg "poly1305_mac: key";
  let r_bytes = String.sub key 0 16 and s_bytes = String.sub key 16 16 in
  let load26 s off bits =
    (* little-endian integer of [bits] bits starting at bit [off] *)
    let v = ref 0L in
    for i = bits - 1 downto 0 do
      let bit = off + i in
      let byte = if bit / 8 < String.length s then Char.code s.[bit / 8] else 0 in
      let b = (byte lsr (bit mod 8)) land 1 in
      v := Int64.logor (Int64.shift_left !v 1) (Int64.of_int b)
    done;
    !v
  in
  let r = Array.init 5 (fun i -> load26 r_bytes (i * 26) 26) in
  (* clamp *)
  r.(0) <- Int64.logand r.(0) 0x3ffffffL;
  r.(1) <- Int64.logand r.(1) 0x3ffff03L;
  r.(2) <- Int64.logand r.(2) 0x3ffc0ffL;
  r.(3) <- Int64.logand r.(3) 0x3f03fffL;
  r.(4) <- Int64.logand r.(4) 0x00fffffL;
  let acc = Array.make 5 0L in
  let n = String.length msg in
  let rec blocks off =
    if off < n then begin
      let take = min 16 (n - off) in
      let chunk = String.sub msg off take in
      for i = 0 to 4 do
        acc.(i) <- Int64.add acc.(i) (load26 chunk (i * 26) 26)
      done;
      (* add 2^(8*take) *)
      let bit = 8 * take in
      acc.(bit / 26) <-
        Int64.add acc.(bit / 26) (Int64.shift_left 1L (bit mod 26));
      (* multiply acc * r mod 2^130-5 *)
      let s1 = Int64.mul r.(1) 5L and s2 = Int64.mul r.(2) 5L
      and s3 = Int64.mul r.(3) 5L and s4 = Int64.mul r.(4) 5L in
      let d =
        Array.init 5 (fun i ->
            let sum = ref 0L in
            for j = 0 to 4 do
              let k = i - j in
              (* wrap terms acc.(j) * r.(k+5) fold back with
                 factor 5 (2^130 = 5 mod p); s1..s4 are
                 5*r.(1)..5*r.(4), indexed by k+5, not j-i *)
              let term =
                if k >= 0 then Int64.mul acc.(j) r.(k)
                else
                  Int64.mul acc.(j)
                    (match k with -4 -> s1 | -3 -> s2 | -2 -> s3 | _ -> s4)
              in
              sum := Int64.add !sum term
            done;
            !sum)
      in
      (* carry *)
      let carry = ref 0L in
      for i = 0 to 4 do
        let v = Int64.add d.(i) !carry in
        acc.(i) <- Int64.logand v 0x3ffffffL;
        carry := Int64.shift_right_logical v 26
      done;
      acc.(0) <- Int64.add acc.(0) (Int64.mul !carry 5L);
      let c = Int64.shift_right_logical acc.(0) 26 in
      acc.(0) <- Int64.logand acc.(0) 0x3ffffffL;
      acc.(1) <- Int64.add acc.(1) c;
      blocks (off + take)
    end
  in
  blocks 0;
  (* full carry, iterated: one pass can leave acc.(1)
     at or above 2^26 (the acc.(0) carry lands after
     acc.(1) was already normalized), which corrupts
     the byte serialization; repeat until every limb
     is below 2^26 *)
  for _ = 1 to 3 do
    for i = 0 to 3 do
      let c = Int64.shift_right_logical acc.(i) 26 in
      acc.(i) <- Int64.logand acc.(i) 0x3ffffffL;
      acc.(i + 1) <- Int64.add acc.(i + 1) c
    done;
    let c = Int64.shift_right_logical acc.(4) 26 in
    acc.(4) <- Int64.logand acc.(4) 0x3ffffffL;
    acc.(0) <- Int64.add acc.(0) (Int64.mul c 5L)
  done;
  (* acc + -p selection: compute acc + 5 - 2^130, pick if no borrow *)
  let g = Array.copy acc in
  g.(0) <- Int64.add g.(0) 5L;
  let carry = ref (Int64.shift_right_logical g.(0) 26) in
  g.(0) <- Int64.logand g.(0) 0x3ffffffL;
  for i = 1 to 4 do
    g.(i) <- Int64.add g.(i) !carry;
    carry := Int64.shift_right_logical g.(i) 26;
    g.(i) <- Int64.logand g.(i) 0x3ffffffL
  done;
  (* if acc >= p then carry out of g.(4) addition is 1 *)
  let use_g = !carry <> 0L in
  let final = if use_g then g else acc in
  (* serialize acc + s mod 2^128 *)
  let out = Bytes.create 16 in
  let carry = ref 0L in
  for i = 0 to 15 do
    let limb_bits = load26 (String.init 17 (fun k ->
        if k < 16 then '\x00' else '\x00')) 0 0 in
    ignore limb_bits;
    (* byte i of final: bits [8i, 8i+8) *)
    let bit = 8 * i in
    let limb = bit / 26 and shift = bit mod 26 in
    let low = Int64.shift_right_logical final.(limb) shift in
    let high =
      if shift > 18 && limb < 4 then
        Int64.shift_left final.(limb + 1) (26 - shift)
      else 0L
    in
    let v =
      Int64.add
        (Int64.add (Int64.logand (Int64.logor low high) 0xffL)
           (Int64.of_int (Char.code s_bytes.[i])))
        !carry
    in
    Bytes.set out i (Char.chr (Int64.to_int (Int64.logand v 0xffL)));
    carry := Int64.shift_right_logical v 8
  done;
  Bytes.to_string out

let pad16 s =
  let rem = String.length s mod 16 in
  if rem = 0 then "" else String.make (16 - rem) '\x00'

let le64 n =
  String.init 8 (fun i -> Char.chr ((n lsr (8 * i)) land 0xff))

let aead_encrypt ~key ~nonce ~aad plaintext =
  let poly_key = String.sub (chacha_block ~key ~nonce ~counter:0) 0 32 in
  let ciphertext = chacha20_xor ~key ~nonce ~counter:1 plaintext in
  let mac_data =
    aad ^ pad16 aad ^ ciphertext ^ pad16 ciphertext
    ^ le64 (String.length aad) ^ le64 (String.length ciphertext)
  in
  (ciphertext, poly1305_mac ~key:poly_key mac_data)

let aead_decrypt ~key ~nonce ~aad ciphertext tag =
  let poly_key = String.sub (chacha_block ~key ~nonce ~counter:0) 0 32 in
  let mac_data =
    aad ^ pad16 aad ^ ciphertext ^ pad16 ciphertext
    ^ le64 (String.length aad) ^ le64 (String.length ciphertext)
  in
  if poly1305_mac ~key:poly_key mac_data <> tag then Error "decryption_failed"
  else Ok (chacha20_xor ~key ~nonce ~counter:1 ciphertext)

(* ---------- age v1 scrypt format ---------- *)

type decrypt_error =
  | Decryption_failed
  | Invalid_header
  | Invalid_mac
  | Key_decryption_failed
  | No_matching_keys
  | Excessive_work of int
  | Unknown_format

let decrypt_error_reason = function
  | Decryption_failed -> Some "decryption_failed"
  | Invalid_header | Invalid_mac -> Some "invalid_ciphertext"
  | Key_decryption_failed | No_matching_keys -> Some "key_decryption_failed"
  | Excessive_work _ -> Some "excessive_work"
  | Unknown_format -> Some "unknown_format"

let scrypt_label = "age-encryption.org/v1/scrypt"
let default_log_n = 18
let max_log_n = 22 (* age crate refuses excessive work beyond this *)

let wrap_file_key ~passphrase ~salt ~log_n file_key =
  if String.length file_key <> 16 then invalid_arg "wrap_file_key: file key";
  if log_n < 1 || log_n > max_log_n then invalid_arg "wrap_file_key: log_n";
  let derived =
    scrypt ~password:passphrase ~salt:(scrypt_label ^ salt) ~log_n ~r:8 ~p:1 32
  in
  let ct, tag =
    aead_encrypt ~key:derived ~nonce:(String.make 12 '\x00') ~aad:"" file_key
  in
  ct ^ tag

let unwrap_file_key ~passphrase ~salt ~log_n wrapped =
  if String.length wrapped <> 32 then Error Key_decryption_failed
  else
    let derived =
      scrypt ~password:passphrase ~salt:(scrypt_label ^ salt) ~log_n ~r:8 ~p:1 32
    in
    match
      aead_decrypt ~key:derived ~nonce:(String.make 12 '\x00') ~aad:""
        (String.sub wrapped 0 16) (String.sub wrapped 16 16)
    with
    | Ok fk -> Ok fk
    | Error _ -> Error Key_decryption_failed

let header_mac ~file_key header_prefix =
  let mac_key = hkdf_sha256 ~salt:"" ~ikm:file_key ~info:"header" 32 in
  hmac_sha256 ~key:mac_key header_prefix

let stream_chunk_size = 64 * 1024

let stream_nonce counter last =
  let b = Bytes.make 12 '\x00' in
  let c = ref counter in
  for i = 10 downto 0 do
    Bytes.set b i (Char.chr (!c land 0xff));
    c := !c lsr 8
  done;
  if last then Bytes.set b 11 '\x01';
  Bytes.to_string b

let encrypt_with_passphrase ?(log_n = default_log_n) ~passphrase plaintext =
  if log_n < 1 || log_n > max_log_n then
    invalid_arg "encrypt_with_passphrase: log_n";
  let file_key = U.random_bytes 16 in
  let salt = U.random_bytes 16 in
  let wrapped = wrap_file_key ~passphrase ~salt ~log_n file_key in
  (* stanza body wraps at 64 columns per age spec *)
  let body = b64_encode_nopad wrapped in
  let rec wrap_lines s =
    if String.length s <= 64 then s
    else String.sub s 0 64 ^ "\n" ^ wrap_lines (String.sub s 64 (String.length s - 64))
  in
  let header_prefix =
    Printf.sprintf "age-encryption.org/v1\n-> scrypt %s %d\n%s\n---"
      (b64_encode_nopad salt) log_n (wrap_lines body)
  in
  let mac = header_mac ~file_key header_prefix in
  let payload_nonce = U.random_bytes 16 in
  let stream_key =
    hkdf_sha256 ~salt:payload_nonce ~ikm:file_key ~info:"payload" 32
  in
  let buf = Buffer.create (String.length plaintext + 256) in
  Buffer.add_string buf header_prefix;
  Buffer.add_char buf ' ';
  Buffer.add_string buf (b64_encode_nopad mac);
  Buffer.add_char buf '\n';
  Buffer.add_string buf payload_nonce;
  let n = String.length plaintext in
  let rec chunks off counter =
    let remaining = n - off in
    let take = min stream_chunk_size remaining in
    let last = remaining <= stream_chunk_size in
    let chunk = String.sub plaintext off take in
    let ct, tag =
      aead_encrypt ~key:stream_key ~nonce:(stream_nonce counter last) ~aad:"" chunk
    in
    Buffer.add_string buf ct;
    Buffer.add_string buf tag;
    if not last then chunks (off + take) (counter + 1)
  in
  chunks 0 0;
  Buffer.contents buf

let split_header ciphertext =
  (* header ends at the line starting with "---" *)
  let n = String.length ciphertext in
  let rec find_line_start i =
    if i + 3 <= n && String.sub ciphertext i 3 = "---" then Some i
    else
      match String.index_from_opt ciphertext i '\n' with
      | Some j -> find_line_start (j + 1)
      | None -> None
  in
  match find_line_start 0 with
  | None -> Error Invalid_header
  | Some start -> (
      match String.index_from_opt ciphertext start '\n' with
      | None -> Error Invalid_header
      | Some eol ->
          let footer = String.sub ciphertext start (eol - start) in
          let prefix = String.sub ciphertext 0 (start + 3) in
          let payload = String.sub ciphertext (eol + 1) (n - eol - 1) in
          Ok (prefix, footer, payload))

(* Rust u8 FromStr grammar, as the age crate parses the scrypt
   logN argument: optional leading '+', ASCII digits, <= 255.
   No underscores, radix prefixes, spaces or sign-minus. *)
let parse_log_n text =
  let digits =
    if U.starts_with ~prefix:"+" text then
      String.sub text 1 (String.length text - 1)
    else text
  in
  if digits = "" then None
  else
    let rec go i acc =
      if i = String.length digits then Some acc
      else
        let c = digits.[i] in
        if c < '0' || c > '9' then None
        else
          let acc = (acc * 10) + (Char.code c - Char.code '0') in
          if acc > 255 then None else go (i + 1) acc
    in
    go 0 0

let decrypt_with_passphrase ~passphrase ciphertext =
  if not (U.starts_with ~prefix:"age-encryption.org/v1\n" ciphertext) then
    Error Unknown_format
  else
    match split_header ciphertext with
    | Error e -> Error e
    | Ok (prefix, footer, payload) -> (
        (* Header grammar (age v1): intro line, one or more
           stanzas ("-> tag args" then base64 body lines wrapped
           at 64 columns, the final body line shorter than 64),
           footer "--- MAC".  Parse errors are Invalid_header;
           Invalid_mac is reserved for a well-formed MAC that
           does not verify. *)
        let header_text =
          String.sub prefix 0 (String.length prefix - 3)
        in
        let lines = String.split_on_char '\n' header_text in
        let lines =
          match List.rev lines with
          | "" :: rest -> List.rev rest
          | _ -> lines
        in
        let printable_token token =
          token <> ""
          && String.for_all (fun c -> c >= '\x21' && c <= '\x7e') token
        in
        let stanza_tokens line =
          if U.starts_with ~prefix:"-> " line then
            let tokens = String.split_on_char ' ' line in
            if List.for_all printable_token tokens then Some tokens
            else None
          else None
        in
        let is_stanza_line line = U.starts_with ~prefix:"->" line in
        let rec collect_stanzas acc = function
          | [] -> Ok (List.rev acc)
          | line :: rest -> (
              match stanza_tokens line with
              | None -> Error Invalid_header
              | Some tokens ->
                  let rec body acc = function
                    | next :: _ as all when is_stanza_line next ->
                        (List.rev acc, all)
                    | next :: tail -> body (next :: acc) tail
                    | [] -> (List.rev acc, [])
                  in
                  let body_lines, rest = body [] rest in
                  let rec body_shape = function
                    | [] -> true
                    | [ last ] -> String.length last < 64
                    | line :: tail ->
                        String.length line = 64 && body_shape tail
                  in
                  if not (body_shape body_lines) then
                    Error Invalid_header
                  else
                    match
                      b64_decode_nopad (String.concat "" body_lines)
                    with
                    | Error _ -> Error Invalid_header
                    | Ok body_bytes ->
                        collect_stanzas
                          ((tokens, body_bytes) :: acc)
                          rest)
        in
        match lines with
        | _version :: stanza_lines -> (
            match collect_stanzas [] stanza_lines with
            | Error e -> Error e
            | Ok [] -> Error Invalid_header
            | Ok stanzas -> (
                let tag_of (tokens, _) =
                  match tokens with _ :: tag :: _ -> tag | _ -> ""
                in
                let scrypt_stanzas =
                  List.filter (fun s -> tag_of s = "scrypt") stanzas
                in
                match scrypt_stanzas with
                | [] -> Error No_matching_keys
                | _ :: _ :: _ -> Error Invalid_header
                | [ (tokens, wrapped) ] ->
                    if List.length stanzas <> 1 then
                      (* a scrypt stanza must be the only stanza *)
                      Error Invalid_header
                    else
                      match tokens with
                      | [ "->"; "scrypt"; salt_b64; log_n_s ] -> (
                          match
                            ( b64_decode_nopad salt_b64,
                              parse_log_n log_n_s )
                          with
                          | Ok salt, Some log_n
                            when String.length salt = 16 && log_n >= 1
                                 && String.length wrapped = 32 -> (
                              let mac =
                                if
                                  U.starts_with ~prefix:"--- " footer
                                then
                                  match
                                    b64_decode_nopad
                                      (String.sub footer 4
                                         (String.length footer - 4))
                                  with
                                  | Ok mac when String.length mac = 32 ->
                                      Some mac
                                  | _ -> None
                                else None
                              in
                              match mac with
                              | None -> Error Invalid_header
                              | Some mac ->
                                  if log_n > max_log_n then
                                    Error (Excessive_work log_n)
                                  else
                                    match
                                      unwrap_file_key ~passphrase ~salt
                                        ~log_n wrapped
                                    with
                                    (* The age crate's scrypt identity
                                       reports a wrong passphrase as
                                       DecryptionFailed, not
                                       KeyDecryptionFailed (upstream
                                       cached_reads_... pins the
                                       decryption_failed reason). *)
                                    | Error Key_decryption_failed ->
                                        Error Decryption_failed
                                    | Error e -> Error e
                                    | Ok file_key ->
                                        if
                                          mac
                                          <> header_mac ~file_key prefix
                                        then Error Invalid_mac
                                        else if
                                          String.length payload < 16
                                        then Error Decryption_failed
                                        else
                                          let payload_nonce =
                                            String.sub payload 0 16
                                          in
                                          let stream =
                                            String.sub payload 16
                                              (String.length payload - 16)
                                          in
                                          let stream_key =
                                            hkdf_sha256
                                              ~salt:payload_nonce
                                              ~ikm:file_key ~info:"payload"
                                              32
                                          in
                                          let chunk_wire =
                                            stream_chunk_size + 16
                                          in
                                          let total =
                                            String.length stream
                                          in
                                          let buf = Buffer.create total in
                                          let rec chunks off counter =
                                            let remaining = total - off in
                                            if remaining < 16 then
                                              Error Decryption_failed
                                            else
                                              let take =
                                                min chunk_wire remaining
                                              in
                                              let last =
                                                remaining <= chunk_wire
                                              in
                                              let ct_len = take - 16 in
                                              if
                                                (not last)
                                                && ct_len
                                                   <> stream_chunk_size
                                              then Error Decryption_failed
                                              else
                                                match
                                                  aead_decrypt
                                                    ~key:stream_key
                                                    ~nonce:
                                                      (stream_nonce counter
                                                         last)
                                                    ~aad:""
                                                    (String.sub stream off
                                                       ct_len)
                                                    (String.sub stream
                                                       (off + ct_len) 16)
                                                with
                                                | Error _ ->
                                                    Error Decryption_failed
                                                | Ok pt ->
                                                    Buffer.add_string buf
                                                      pt;
                                                    if last then
                                                      Ok
                                                        (Buffer.contents
                                                           buf)
                                                    else
                                                      chunks (off + take)
                                                        (counter + 1)
                                          in
                                          chunks 0 0)
                          | _ -> Error Invalid_header)
                      | _ -> Error Invalid_header))
        | _ -> Error Invalid_header)
