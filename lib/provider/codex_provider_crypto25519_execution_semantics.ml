(* Completeness deepening round 63 (2026-12-26):
   Curve25519-family crypto execution本体, semantic 1:1.
   Upstream agent-identity signs with ed25519-dalek,
   opens crypto_box sealed task ids (X25519 +
   XSalsa20-Poly1305, Blake2b-24 nonce), and verifies
   RS256 JWKS signatures; SHA-512 underlies Ed25519.
   Earlier rounds carried Codex_crypto25519 (and the
   Poly1305 in Codex_age it shares) as shaping.  This
   module executes the whole stack against independent
   vectors: FIPS 180-4 SHA-512 incl. padding boundaries,
   field arithmetic mod 2^255-19, RFC 7748 X25519 incl.
   small-order all-zero outputs and u-coordinate masking,
   RFC 8032 Ed25519 sign/verify incl. S range,
   negative-zero and non-canonical-y decoding and the
   non-strict (dalek verify) identity-key behaviour,
   RFC 7693 Blake2b output sizes and block boundaries,
   HSalsa20/Salsa20 streams, RFC 8439 Poly1305 and
   ChaCha20-Poly1305 AEAD, a sealed box produced by an
   independent implementation, and an OpenSSL-produced
   RSA PKCS#1 v1.5 signature incl. length/exponent
   hardening.  Overlap registered only: shaping from
   Codex_crypto25519, Codex_age and
   Codex_encoding_utilities; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module C = Codex_crypto25519
module A = Codex_age

let registry =
  [
    "sha512 empty vector";
    "sha512 abc vector";
    "sha512 padding boundary 111 112";
    "sha512 block boundary 127 128 129";
    "sha512 long input 1000 bytes";
    "fe encode decode roundtrip";
    "fe add wraps mod p";
    "fe sub borrows mod p";
    "fe neg one is p minus one";
    "fe mul inverse of two";
    "fe p minus one squared is one";
    "fe decode noncanonical reduces";
    "fe decode masks top bit";
    "fe decode wrong length rejected";
    "fe of int limbs";
    "ed d constant encoding";
    "ed sqrt minus one encoding";
    "x25519 rfc7748 first vector";
    "x25519 base alice public";
    "x25519 diffie hellman agreement";
    "x25519 small order u all zero";
    "x25519 u top bit masked";
    "x25519 scalar clamp equivalence";
    "x25519 wrong lengths rejected";
    "ed base point encoding";
    "ed base point order L identity";
    "ed rfc8032 test1 public key";
    "ed rfc8032 test1 signature empty";
    "ed sign verify roundtrip message";
    "ed verify tampered message rejected";
    "ed verify tampered signature rejected";
    "ed verify wrong public key rejected";
    "ed verify S at L rejected";
    "ed verify S plus L malleation rejected";
    "ed decode identity point";
    "ed decode negative zero rejected";
    "ed decode noncanonical y reduces";
    "ed decode garbage y rejected";
    "ed decode wrong length rejected";
    "ed verify identity key nonstrict dalek";
    "ed sign seed wrong length rejected";
    "blake2b 64 empty and abc";
    "blake2b 24 32 16 output sizes";
    "blake2b block boundaries";
    "blake2b out len out of range rejected";
    "hsalsa20 vector";
    "hsalsa20 wrong lengths rejected";
    "salsa20 stream vector first block";
    "salsa20 stream crosses block counter";
    "salsa20 stream zero length";
    "salsa20 core odd rounds rejected";
    "poly1305 rfc8439 vector";
    "poly1305 empty message is s";
    "poly1305 length sweep vectors";
    "chacha poly1305 aead rfc8439 vector";
    "aead decrypt tampered tag rejected";
    "sealed box independent implementation opens";
    "sealed box tampered tag rejected";
    "sealed box tampered ciphertext rejected";
    "sealed box small order ephemeral rejected";
    "sealed box short input error wording";
    "sealed box wrong key lengths error not raise";
    "rsa openssl signature verifies";
    "rsa tampered message rejected";
    "rsa signature wrong length rejected";
    "rsa modulus leading zero accepted";
    "rsa exponent one forgery rejected";
    "rsa exponent even and zero rejected";
    "rsa signature at modulus rejected";
    "bn modpow textbook vector";
    "bn arithmetic add sub mul compare";
    "bn bytes le be roundtrip and truncation";
    "bn bit length and shift";
  ]

let registry_count = List.length registry

let hex s =
  String.init
    (String.length s / 2)
    (fun i -> Char.chr (int_of_string ("0x" ^ String.sub s (2 * i) 2)))

let tohex s =
  let b = Buffer.create (2 * String.length s) in
  String.iter
    (fun c -> Buffer.add_string b (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents b

let prefix_hex n s = tohex (String.sub s 0 n)

let raises_invalid f =
  try
    ignore (f ());
    false
  with Invalid_argument _ -> true

let production_agrees () =
  registry_count = 73
  && tohex (C.sha512 "")
     = "cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce\
        47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e"
  && tohex (C.sha512 "abc")
     = "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a\
        2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f"
  && prefix_hex 16 (C.sha512 (String.make 111 'a'))
     = "fa9121c7b32b9e01733d034cfc78cbf6"
  && prefix_hex 16 (C.sha512 (String.make 112 'a'))
     = "c01d080efd492776a1c43bd23dd99d0a"
  && prefix_hex 16 (C.sha512 (String.make 127 'a'))
     = "828613968b501dc00a97e08c73b118aa"
  && prefix_hex 16 (C.sha512 (String.make 128 'a'))
     = "b73d1929aa615934e61a871596b3f3b3"
  && prefix_hex 16 (C.sha512 (String.make 129 'a'))
     = "4f681e0bd53cda4b5a2041cc8a06f2ea"
  && tohex (C.sha512 (String.make 1000 'a'))
     = "67ba5535a46e3f86dbfbed8cbbaf0125c76ed549ff8b0b9e03e0c88cf90fa634\
        fa7b12b47d77b694de488ace8d9a65967dc96df599727d3292a8d9d447709c97"
  && (let v = hex "1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcd12" in
      C.fe_encode (C.fe_decode v) = v)
  && C.fe_encode (C.fe_add (C.fe_decode (hex "ecffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f")) (C.fe_of_int 2))
     = C.fe_encode (C.fe_one ())
  && tohex (C.fe_encode (C.fe_sub (C.fe_zero ()) (C.fe_one ())))
     = "ecffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f"
  && C.fe_equal (C.fe_neg (C.fe_one ()))
       (C.fe_sub (C.fe_zero ()) (C.fe_one ()))
  && C.fe_equal
       (C.fe_mul (C.fe_of_int 2) (C.fe_inv (C.fe_of_int 2)))
       (C.fe_one ())
  && C.fe_equal
       (C.fe_sqr (C.fe_neg (C.fe_one ())))
       (C.fe_one ())
  && (let p_enc = hex "edffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f" in
      C.fe_is_zero (C.fe_decode p_enc))
  && (let v = Bytes.make 32 '\x00' in
      Bytes.set v 0 '\x09';
      Bytes.set v 31 '\x80';
      C.fe_encode (C.fe_decode (Bytes.to_string v))
      = C.fe_encode (C.fe_of_int 9))
  && raises_invalid (fun () -> C.fe_decode "short")
  && C.fe_encode (C.fe_of_int 0x12345)
     = "\x45\x23\x01" ^ String.make 29 '\x00'
  && tohex (C.fe_encode C.ed_d)
     = "a3785913ca4deb75abd841414d0a700098e879777940c78c73fe6f2bee6c0352"
  && tohex (C.fe_encode C.ed_i)
     = "b0a00e4a271beec478e42fad0618432fa7d7fb3d99004d2b0bdfc14f8024832b"
  && tohex
       (C.x25519
          ~scalar:(hex "a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4")
          ~u:(hex "e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c"))
     = "c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552"
  && tohex
       (C.x25519_base
          (hex "77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a"))
     = "8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a"
  && (let a = String.make 32 '\x11' and b = String.make 32 '\x22' in
      let apub = C.x25519_base a and bpub = C.x25519_base b in
      tohex apub = "7b4e909bbe7ffe44c465a220037d608ee35897d31ef972f07f74892cb0f73f13"
      && tohex bpub = "0faa684ed28867b97f4a6a2dee5df8ce974e76b7018e3f22a1c4cf2678570f20"
      && tohex (C.x25519 ~scalar:a ~u:bpub)
         = "9e004098efc091d4ec2663b4e9f5cfd4d7064571690b4bea97ab146ab9f35056"
      && C.x25519 ~scalar:a ~u:bpub = C.x25519 ~scalar:b ~u:apub)
  && C.x25519 ~scalar:(String.make 32 '\x33') ~u:(String.make 32 '\x00')
     = String.make 32 '\x00'
  && C.x25519 ~scalar:(String.make 32 '\x33')
       ~u:("\x01" ^ String.make 31 '\x00')
     = String.make 32 '\x00'
  && (let u = hex "8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a" in
      let u_top = Bytes.of_string u in
      Bytes.set u_top 31
        (Char.chr (Char.code (Bytes.get u_top 31) lor 0x80));
      C.x25519 ~scalar:(String.make 32 '\x44') ~u
      = C.x25519 ~scalar:(String.make 32 '\x44') ~u:(Bytes.to_string u_top))
  && (let s1 = Bytes.make 32 '\x00' and s2 = Bytes.make 32 '\x00' in
      Bytes.set s1 31 '\x40';
      Bytes.set s2 0 '\x07';
      Bytes.set s2 31 '\xc0';
      C.x25519_base (Bytes.to_string s1)
      = C.x25519_base (Bytes.to_string s2))
  && raises_invalid (fun () ->
         C.x25519 ~scalar:"short" ~u:(String.make 32 '\x09'))
  && tohex (C.ed_encode_point C.ed_base)
     = "5866666666666666666666666666666666666666666666666666666666666666"
  && tohex (C.ed_encode_point (C.ed_scalarmult C.ed_base C.ed_l_bytes))
     = "0100000000000000000000000000000000000000000000000000000000000000"
  && (let seed = hex "9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60" in
      let pk = C.ed_public_key seed in
      tohex pk = "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"
      && tohex (C.ed_sign seed "")
         = "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155\
            5fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"
      && C.ed_verify pk "" (C.ed_sign seed ""))
  && (let seed = String.init 32 Char.chr in
      let pk = C.ed_public_key seed in
      let msg = "occx agent identity probe" in
      let sigv = C.ed_sign seed msg in
      tohex pk = "03a107bff3ce10be1d70dd18e74bc09967e4d6309ba50d5f1ddc8664125531b8"
      && tohex sigv
         = "39d0676d1216a38746b018bdf24c6946c21e8b3a20db687a6599c5a0317bb2a13\
            9a1bc655710cea6bae6dac1d894b5f13eb1d8e4130de926513f86ca7df89c02"
      && C.ed_verify pk msg sigv
      && not (C.ed_verify pk (msg ^ "!") sigv)
      && not
           (C.ed_verify pk msg
              (let b = Bytes.of_string sigv in
               Bytes.set b 10 (Char.chr (Char.code (Bytes.get b 10) lxor 1));
               Bytes.to_string b))
      && not (C.ed_verify (C.ed_public_key (String.make 32 '\x09')) msg sigv)
      && not
           (C.ed_verify pk msg
              (String.sub sigv 0 32 ^ C.ed_l_bytes))
      && not
           (C.ed_verify pk msg
              (String.sub sigv 0 32
               ^ C.bn_to_bytes_le
                   (C.bn_add
                      (C.bn_of_bytes_le (String.sub sigv 32 32))
                      C.ed_l)
                   32)))
  && (let ident = "\x01" ^ String.make 31 '\x00' in
      match C.ed_decode_point ident with
      | Some p -> C.ed_encode_point p = ident
      | None -> false)
  && (let negzero = Bytes.make 32 '\x00' in
      Bytes.set negzero 0 '\x01';
      Bytes.set negzero 31 '\x80';
      C.ed_decode_point (Bytes.to_string negzero) = None)
  && (let y = Bytes.of_string
            (hex "eeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f")
      in
      (* y = p + 1 reduces to 1: identity, canonical re-encode *)
      match C.ed_decode_point (Bytes.to_string y) with
      | Some p -> C.ed_encode_point p = "\x01" ^ String.make 31 '\x00'
      | None -> false)
  && C.ed_decode_point ("\x02" ^ String.make 31 '\x00') = None
  && C.ed_decode_point "short" = None
  && (let ident = "\x01" ^ String.make 31 '\x00' in
      let s = "\x01" ^ String.make 31 '\x00' in
      let r_enc = C.ed_encode_point (C.ed_scalarmult C.ed_base s) in
      (* dalek VerifyingKey::verify is the non-strict
         cofactored check upstream calls; a small-order
         identity key satisfies it, verify_strict would
         reject.  Registered, not silently tightened. *)
      C.ed_verify ident "msg" (r_enc ^ s))
  && raises_invalid (fun () -> C.ed_sign "short" "msg")
  && raises_invalid (fun () -> C.ed_public_key "short")
  && tohex (C.blake2b ~out_len:64 "")
     = "786a02f742015903c6c6fd852552d272912f4740e15847618a86e217f71f5419\
        d25e1031afee585313896444934eb04b903a685b1448b755d56f701afe9be2ce"
  && tohex (C.blake2b ~out_len:64 "abc")
     = "ba80a53f981c4d0d6a2797b69f12f6e94c212f14685ac4b74b12bb6fdbffa2d1\
        7d87c5392aab792dc252d5de4533cc9518d38aa8dbf1925ab92386edd4009923"
  && tohex (C.blake2b ~out_len:24 "abc")
     = "56a17e38cc371a46b12c32f18e0c61de2a84e9c2555b114e"
  && tohex (C.blake2b ~out_len:32 "")
     = "0e5751c026e543b2e8ab2eb06099daa1d1e5df47778f7787faab45cdf12fe3a8"
  && tohex (C.blake2b ~out_len:16 "abc") = "cf4ab791c62b8d2b2109c90275287816"
  && prefix_hex 16 (C.blake2b ~out_len:64 (String.make 127 'a'))
     = "94596b9d6199c807c40ae1a935f3633b"
  && prefix_hex 16 (C.blake2b ~out_len:64 (String.make 128 'a'))
     = "fc6c71f688f43ea7d60817478808f3ca"
  && prefix_hex 16 (C.blake2b ~out_len:64 (String.make 129 'a'))
     = "55e6e0eb418149a8af92fd9ddc992547"
  && prefix_hex 16 (C.blake2b ~out_len:64 (String.make 256 'a'))
     = "0eee13d0c73a2710c5015a8b4be0a161"
  && raises_invalid (fun () -> C.blake2b ~out_len:0 "abc")
  && raises_invalid (fun () -> C.blake2b ~out_len:65 "abc")
  && tohex
       (C.hsalsa20 ~key:(String.init 32 Char.chr)
          ~nonce16:(String.init 16 Char.chr))
     = "f2a52d7cea2bb6babc32b07f89e22487a063c2481084ff41b8190fb7839d501c"
  && raises_invalid (fun () ->
         C.hsalsa20 ~key:(String.make 33 'k') ~nonce16:(String.make 16 'n'))
  && tohex
       (C.salsa20_stream ~key:(String.init 32 Char.chr)
          ~nonce8:(String.init 8 Char.chr) 64)
     = "2ead0f5f185729ced672b3a928e454f72fdb44a87b9cd8d219e4ec14aef9c6bc\
        77bf057f5659d7753848f8d3fe769ca5fdd8057d46326990e5f136e2fcb7bb7c"
  && tohex
       (String.sub
          (C.salsa20_stream ~key:(String.init 32 Char.chr)
             ~nonce8:(String.init 8 Char.chr) 128)
          64 64)
     = "a13a2b59d9047b8dbeb93ec4b78ce1a59bc210641318ccce694d30ff81d2afe7\
        bdf5a3d58cb4f9a4ed5247823e14618f06dc61cfe4b8e2ba836783b280efedca"
  && C.salsa20_stream ~key:(String.make 32 'k') ~nonce8:(String.make 8 'n') 0
     = ""
  && raises_invalid (fun () ->
         C.salsa20_core ~rounds:7 (String.make 64 '\x00') true)
  && tohex
       (A.poly1305_mac
          ~key:(hex "85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b")
          "Cryptographic Forum Research Group")
     = "a8061dc1305136c6c22b8baf0c0127a9"
  && A.poly1305_mac ~key:(String.init 32 Char.chr) ""
     = String.sub (String.init 32 Char.chr) 16 16
  && tohex (A.poly1305_mac ~key:(String.init 32 Char.chr) (String.make 16 'a'))
     = "1dc91a14b5fded85c5ac3b7250d603d9"
  && tohex (A.poly1305_mac ~key:(String.init 32 Char.chr) (String.make 34 'a'))
     = "20294c0ba7d6b33b4a10044ca4be1c65"
  && tohex (A.poly1305_mac ~key:(String.init 32 Char.chr) (String.make 64 'a'))
     = "b58a63647d6a9610247f3c80bc12a824"
  && (let key = String.init 32 (fun i -> Char.chr (0x80 + i)) in
      let nonce = hex "070000004041424344454647" in
      let aad = hex "50515253c0c1c2c3c4c5c6c7" in
      let pt =
        "Ladies and Gentlemen of the class of '99: If I could offer you \
         only one tip for the future, sunscreen would be it."
      in
      let ct, tag = A.aead_encrypt ~key ~nonce ~aad pt in
      tohex ct
      = "d31a8d34648e60db7b86afbc53ef7ec2a4aded51296e08fea9e2b5a736ee62d6\
         3dbea45e8ca9671282fafb69da92728b1a71de0a9e060b2905d6a5b67ecd3b36\
         92ddbd7f2d778b8c9803aee328091b58fab324e4fad675945585808b4831d7bc\
         3ff4def08e4b7a9de576d26586cec64b6116"
      && tohex tag = "1ae10b594f09e26a7e902ecbd0600691"
      && A.aead_decrypt ~key ~nonce ~aad ct tag = Ok pt
      && (match
            A.aead_decrypt ~key ~nonce ~aad ct
              (let b = Bytes.of_string tag in
               Bytes.set b 0 (Char.chr (Char.code (Bytes.get b 0) lxor 1));
               Bytes.to_string b)
          with
        | Error _ -> true
        | Ok _ -> false))
  && (let secret =
        hex "77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a"
      in
      let public =
        hex "8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a"
      in
      let box =
        hex
          "132c442be010fbd57e72603328aa76e71fccc1503aae219327d14d9c9993f47\
           221bcbecb7566d893b963192f1a617d77106a9663490ca738691cc80a03121f\
           414286d169d2f727dc66"
      in
      C.sealed_box_open ~secret_key:secret ~public_key:public box
      = Ok "occx sealed task id probe"
      && (let tampered = Bytes.of_string box in
          Bytes.set tampered 40
            (Char.chr (Char.code (Bytes.get tampered 40) lxor 1));
          match
            C.sealed_box_open ~secret_key:secret ~public_key:public
              (Bytes.to_string tampered)
          with
          | Error _ -> true
          | Ok _ -> false)
      && (let tampered = Bytes.of_string box in
          let last = Bytes.length tampered - 1 in
          Bytes.set tampered last
            (Char.chr (Char.code (Bytes.get tampered last) lxor 1));
          match
            C.sealed_box_open ~secret_key:secret ~public_key:public
              (Bytes.to_string tampered)
          with
          | Error _ -> true
          | Ok _ -> false)
      && (match
            C.sealed_box_open ~secret_key:secret ~public_key:public
              (String.make 32 '\x00' ^ String.make 16 '\x00' ^ "ct")
          with
          | Error "failed to decrypt encrypted task id" -> true
          | _ -> false)
      && C.sealed_box_open ~secret_key:secret ~public_key:public "short"
         = Error "failed to decrypt encrypted task id"
      && C.sealed_box_open ~secret_key:"short" ~public_key:public box
         = Error "failed to decrypt encrypted task id")
  && (let modulus =
        hex
          "875bcaf037414fc1534ac160714d468dac9986e4a4b549daf0f6bf9c9619fb70\
           d7c938bc9ade02f6adb04a20c709ae866d0bcb681d085a85acfbf878d499bc85\
           868b85d1e29916f3c89d6bd59c2e231cccdaf5abc2ecc16641d67fe17ef53ac6\
           3606a553842cc6f828fcc15638bd017ea19da3e8c5635753ae89e2694170ea83\
           75d3ac82d6300a7c5e498e9de5d16db3316b2bce6ab698d8e409e2742fa41568\
           f5bed3082bf33b1219672413668ca66be64a0d00d2bc962edebc6f22a68656be5\
           c7121bef5852ffc023e00f550b0ce2728c6ff76383a05912f83b874c4ce7c0ab1\
           12c243855064fdf63f547919cf72dd5b16d03533766153744c6eab9fa0fb63"
      in
      let sigv =
        hex
          "42370b5aa43de2f1ea748a726b6a2aa32770e0a02b306c12c4bd614deeb48d07\
           bb14c6553d40cc10ddc62081b7908e08f7ae21175e22c709cd16921dfc4aa5922\
           295ddb967fe73e32050b931316acdcacc2ac88b64730e1f5f62a110e43803784\
           c562c41a72dd2308e794fdc44434d9b6211bb8071804c0e8b583aa4ea44704b9a\
           4e9b23b9b3466f1591a7037bea29cc5c1ece21377861ae679b34a6d055e3751a\
           f265de3001cf670397af4986e80ce8a06d30b9eccad257a704b25179f70b6afea\
           94588998103e4d9d0c717e1bd8e94e96eb3a5121d08d9219235b6153e8e81142\
           ed34608317c2aea27838ccd2105b34e5fbbf3eb29b70a5843691f903a8cd6"
      in
      let msg = "occx rsa probe message" in
      C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
        ~exponent_be:"\x01\x00\x01" ~message:msg ~signature:sigv
      && not
           (C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
              ~exponent_be:"\x01\x00\x01" ~message:(msg ^ "!")
              ~signature:sigv)
      && not
           (C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
              ~exponent_be:"\x01\x00\x01" ~message:msg
              ~signature:("\x00" ^ sigv))
      && not
           (C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
              ~exponent_be:"\x01\x00\x01" ~message:msg
              ~signature:(String.sub sigv 1 255))
      && C.rsa_verify_pkcs1_sha256 ~modulus_be:("\x00\x00" ^ modulus)
           ~exponent_be:"\x00\x01\x00\x01" ~message:msg ~signature:sigv
      && not
           (C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
              ~exponent_be:"\x01" ~message:msg ~signature:sigv)
      && not
           (C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
              ~exponent_be:"\x02" ~message:msg ~signature:sigv)
      && not
           (C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
              ~exponent_be:"\x00" ~message:msg ~signature:sigv)
      && not
           (C.rsa_verify_pkcs1_sha256 ~modulus_be:modulus
              ~exponent_be:"\x01\x00\x01" ~message:msg ~signature:modulus))
  && C.bn_to_bytes_le
       (C.bn_modpow (C.bn_of_bytes_le "\x04") "\x0d"
          (C.bn_of_bytes_le "\xf1\x01"))
       2
     = "\xbd\x01"
  && (let a = C.bn_of_bytes_le "\xff\xff" in
      let b = C.bn_of_bytes_le "\x01" in
      C.bn_to_bytes_le (C.bn_add a b) 3 = "\x00\x00\x01"
      && C.bn_to_bytes_le (C.bn_sub a b) 2 = "\xfe\xff"
      && C.bn_to_bytes_le (C.bn_mul a a) 4 = "\x01\x00\xfe\xff"
      && C.bn_compare a b > 0 && C.bn_compare b a < 0
      && C.bn_compare a a = 0)
  && C.bn_to_bytes_le (C.bn_of_bytes_be "\x01\x02\x03") 3 = "\x03\x02\x01"
  && C.bn_to_bytes_le (C.bn_of_bytes_le "\xff\xff") 1 = "\xff"
  && C.bn_bit_length (C.bn_of_bytes_le "\x00") = 0
  && C.bn_bit_length (C.bn_of_bytes_le "\xff\xff") = 16
  && C.bn_to_bytes_le (C.bn_shift_left (C.bn_of_bytes_le "\x01") 17) 3
     = "\x00\x00\x02"
