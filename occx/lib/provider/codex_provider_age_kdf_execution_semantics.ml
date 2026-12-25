(* Completeness deepening round 67 (2026-12-26):
   age / KDF execution本体, semantic 1:1 at 52baeae.
   Upstream shape: secrets/src/local.rs over the age crate
   (0.12.1, ScryptRecipient/ScryptIdentity) and
   secrets/src/local_error.rs decrypt-error reasons; wire
   format age-encryption.org/v1 (scrypt stanza, header MAC,
   STREAM ChaCha20-Poly1305 payload).  Earlier rounds
   transcribed Codex_age shaping and executed the shared
   ChaCha20-Poly1305 core; this module executes the KDF
   stack against RFC 4231 / 5869 / 7914 vectors and the
   age header/payload strictness surface with negative
   probes.
   Deviations fixed this round: base64 header decoding
   accepted non-zero trailing bits in the final partial
   group; the scrypt logN argument was parsed with OCaml
   int_of_string grammar (hex/octal/binary/underscore
   spellings, unbounded range) instead of the Rust u8
   grammar the age crate uses, and logN 0 reached scrypt;
   the salt length was unchecked; stanza body line shape
   (64-column wrap, final line shorter) was unchecked and
   extra stanzas were folded into the body; a malformed
   scrypt stanza reported No_matching_keys instead of
   Invalid_header; a missing/short/malformed footer MAC
   reported Invalid_mac instead of Invalid_header;
   excessive-work was reported before header grammar
   errors; HKDF lengths past 255*32 overflowed the counter
   octet, PBKDF2 with iterations < 1 looped forever, and
   scrypt/chacha/poly1305/wrap/encrypt parameter contracts
   wrapped, raised index errors or allocated unboundedly
   instead of raising Invalid_argument.
   Overlap registered only: shaping from Codex_age and
   Codex_secrets_local; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module A = Codex_age

let registry =
  [
    "hmac rfc4231 case1";
    "hmac rfc4231 case2";
    "hmac rfc4231 case3";
    "hmac rfc4231 case6 long key";
    "hmac rfc4231 case7 long key data";
    "hmac empty key empty msg";
    "hkdf rfc5869 case1";
    "hkdf rfc5869 case2";
    "hkdf rfc5869 case3 empty salt info";
    "hkdf zero length";
    "hkdf max length 8160";
    "hkdf length 8161 rejected";
    "hkdf negative length rejected";
    "pbkdf2 iter1";
    "pbkdf2 iter2";
    "pbkdf2 iter4096";
    "pbkdf2 long password salt dk40";
    "pbkdf2 nul bytes dk16";
    "pbkdf2 multi block dk64";
    "pbkdf2 truncated dk20";
    "pbkdf2 zero length";
    "pbkdf2 iterations zero rejected";
    "pbkdf2 iterations negative rejected";
    "pbkdf2 negative length rejected";
    "scrypt rfc7914 empty logn4 r1 p1";
    "scrypt rfc7914 password nacl logn10 p16";
    "scrypt rfc7914 pleaseletmein logn14";
    "scrypt logn1";
    "scrypt logn4 age params";
    "scrypt binary password r2 p3";
    "scrypt logn zero rejected";
    "scrypt logn negative rejected";
    "scrypt logn 31 rejected";
    "scrypt r zero rejected";
    "scrypt p zero rejected";
    "scrypt negative length rejected";
    "poly1305 rfc8439";
    "poly1305 key short rejected";
    "chacha aead rfc8439 encrypt";
    "chacha aead rfc8439 decrypt";
    "chacha aead wrong tag rejected";
    "chacha aead wrong aad rejected";
    "chacha key short rejected";
    "chacha nonce short rejected";
    "b64 encode empty";
    "b64 encode one byte";
    "b64 encode two bytes";
    "b64 encode three bytes";
    "b64 encode padded forms";
    "b64 decode roundtrip sweep";
    "b64 decode padded rejected";
    "b64 decode length mod4 1 rejected";
    "b64 decode trailing bits two char rejected";
    "b64 decode trailing bits three char rejected";
    "b64 decode canonical partial accepted";
    "b64 decode urlsafe alphabet rejected";
    "b64 decode whitespace rejected";
    "wrap unwrap file key roundtrip";
    "wrap file key short rejected";
    "wrap logn zero rejected";
    "wrap logn 23 rejected";
    "unwrap wrong passphrase";
    "unwrap wrapped short";
    "unwrap wrapped long";
    "header mac deterministic";
    "stream nonce counter zero not last";
    "stream nonce counter one last";
    "stream nonce counter 256";
    "decrypt error reason decryption failed";
    "decrypt error reason invalid header";
    "decrypt error reason invalid mac";
    "decrypt error reason key decryption failed";
    "decrypt error reason no matching keys";
    "decrypt error reason excessive work";
    "decrypt error reason unknown format";
    "age roundtrip empty";
    "age roundtrip one byte";
    "age roundtrip 65535";
    "age roundtrip 65536";
    "age roundtrip 65537";
    "age roundtrip binary passphrase";
    "age encrypt logn zero rejected";
    "age encrypt logn 23 rejected";
    "age wrong passphrase";
    "age unknown version";
    "age crlf header unknown format";
    "age missing footer";
    "age tampered salt";
    "age tampered body";
    "age tampered mac";
    "age tampered logn digit";
    "age unknown stanza tag no matching";
    "age logn zero invalid header";
    "age logn 23 excessive work";
    "age logn 255 excessive work";
    "age logn 256 invalid header";
    "age logn plus spelling accepted";
    "age logn leading zero accepted";
    "age logn underscore rejected";
    "age logn hex rejected";
    "age logn negative rejected";
    "age logn extra arg rejected";
    "age logn missing arg rejected";
    "age salt 15 bytes rejected";
    "age salt 17 bytes rejected";
    "age salt padded b64 rejected";
    "age salt trailing bits rejected";
    "age body padded b64 rejected";
    "age body split short first line rejected";
    "age body empty line after rejected";
    "age body empty rejected";
    "age body missing rejected";
    "age body overlong line rejected";
    "age footer mac missing rejected";
    "age footer mac empty rejected";
    "age footer mac short rejected";
    "age footer mac padded rejected";
    "age footer double space rejected";
    "age footer four dashes rejected";
    "age extra stanza after scrypt rejected";
    "age extra stanza before scrypt rejected";
    "age two scrypt stanzas rejected";
    "age only x25519 stanza no matching";
    "age stanza double space rejected";
    "age stanza tab separator rejected";
    "age stanza nonprintable arg rejected";
    "age blank line before stanza rejected";
    "age excessive work after grammar error";
    "age payload empty rejected";
    "age payload nonce only rejected";
    "age payload short tag rejected";
    "age payload appended byte rejected";
    "age payload truncated rejected";
    "age payload tampered nonce rejected";
    "age payload tampered ciphertext rejected";
    "age payload swapped chunks rejected";
    "age payload nonfinal short chunk rejected";
    "age payload full plus empty final accepted";
    "age payload wrong chunk counter rejected";
  ]

let registry_count = List.length registry

let hex text =
  let value c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | _ -> invalid_arg "hex"
  in
  String.init (String.length text / 2) (fun i ->
      Char.chr ((value text.[2 * i] lsl 4) lor value text.[(2 * i) + 1]))

let raises_invalid f =
  try
    ignore (f ());
    false
  with Invalid_argument _ -> true

let pattern n = String.init n (fun i -> Char.chr ((i * 31 + 7) land 0xff))

let passphrase = "correct horse battery staple"
let file_key = String.make 16 '\x2a'
let salt = String.make 16 '\x01'
let payload_nonce = String.make 16 '\x03'
let log_n = 4

(* Deterministic age ciphertext built from the production
   primitives, so header/payload surgery probes reach the
   exact parser stage under test. *)
let craft ?(salt = salt) ?(log_n_s = string_of_int log_n)
    ?(body_lines = None) ?(footer = None) ?(before = "") ?(after = "")
    ?(chunks = None) plaintext =
  let wrapped = A.wrap_file_key ~passphrase ~salt ~log_n file_key in
  let body =
    match body_lines with
    | Some lines -> String.concat "\n" lines
    | None -> A.b64_encode_nopad wrapped
  in
  let header_prefix =
    "age-encryption.org/v1\n" ^ before ^ "-> scrypt "
    ^ A.b64_encode_nopad salt ^ " " ^ log_n_s ^ "\n" ^ body ^ "\n" ^ after
    ^ "---"
  in
  let footer =
    match footer with
    | Some f -> f
    | None ->
        "--- " ^ A.b64_encode_nopad (A.header_mac ~file_key header_prefix)
  in
  let stream_key =
    A.hkdf_sha256 ~salt:payload_nonce ~ikm:file_key ~info:"payload" 32
  in
  let chunk_bytes =
    match chunks with
    | Some spec ->
        String.concat ""
          (List.mapi
             (fun counter (chunk, last) ->
               let ct, tag =
                 A.aead_encrypt ~key:stream_key
                   ~nonce:(A.stream_nonce counter last) ~aad:"" chunk
               in
               ct ^ tag)
             spec)
    | None ->
        let ct, tag =
          A.aead_encrypt ~key:stream_key
            ~nonce:(A.stream_nonce 0 true) ~aad:"" plaintext
        in
        ct ^ tag
  in
  (* When the footer is overridden the MAC in it cannot cover
     a header_prefix that already ends in "---"; rebuild the
     text so the footer line replaces that terminator. *)
  let header_text =
    String.sub header_prefix 0 (String.length header_prefix - 3)
  in
  header_text ^ footer ^ "\n" ^ payload_nonce ^ chunk_bytes

let decrypt text = A.decrypt_with_passphrase ~passphrase text

let is_error expected text =
  match decrypt text with Error e -> e = expected | Ok _ -> false

let production_agrees () =
  let valid = craft "hello age" in
  (* HMAC-SHA256, RFC 4231 *)
  A.hmac_sha256 ~key:(String.make 20 '\x0b') "Hi There"
  = hex "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7"
  && A.hmac_sha256 ~key:"Jefe" "what do ya want for nothing?"
     = hex "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843"
  && A.hmac_sha256 ~key:(String.make 20 '\xaa') (String.make 50 '\xdd')
     = hex "773ea91e36800e46854db8ebd09181a72959098b3ef8c122d9635514ced565fe"
  && A.hmac_sha256 ~key:(String.make 131 '\xaa')
       "Test Using Larger Than Block-Size Key - Hash Key First"
     = hex "60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54"
  && A.hmac_sha256 ~key:(String.make 131 '\xaa')
       "This is a test using a larger than block-size key and a larger \
        than block-size data. The key needs to be hashed before being \
        used by the HMAC algorithm."
     = hex "9b09ffa71b942fcb27635fbcd5b0e944bfdc63644f0713938a7f51535c3a35e2"
  && A.hmac_sha256 ~key:"" ""
     = hex "b613679a0814d9ec772f95d778c35fc5ff1697c493715653c6c712144292c5ad"
  (* HKDF-SHA256, RFC 5869 *)
  && A.hkdf_sha256 ~salt:(hex "000102030405060708090a0b0c")
       ~ikm:(String.make 22 '\x0b') ~info:(hex "f0f1f2f3f4f5f6f7f8f9") 42
     = hex
         "3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865"
  && A.hkdf_sha256
       ~salt:(String.init 80 (fun i -> Char.chr (0x60 + i)))
       ~ikm:(String.init 80 Char.chr)
       ~info:(String.init 80 (fun i -> Char.chr (0xb0 + i)))
       82
     = hex
         "b11e398dc80327a1c8e7f78c596a49344f012eda2d4efad8a050cc4c19afa97c59045a99cac7827271cb41c65e590e09da3275600c2f09b8367793a9aca3db71cc30c58179ec3e87c14c01d5c1f3434f1d87"
  && A.hkdf_sha256 ~salt:"" ~ikm:(String.make 22 '\x0b') ~info:"" 42
     = hex
         "8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d9d201395faa4b61a96c8"
  && A.hkdf_sha256 ~salt:"s" ~ikm:"i" ~info:"x" 0 = ""
  && String.length (A.hkdf_sha256 ~salt:"s" ~ikm:"i" ~info:"x" 8160)
     = 8160
  && raises_invalid (fun () ->
         A.hkdf_sha256 ~salt:"s" ~ikm:"i" ~info:"x" 8161)
  && raises_invalid (fun () ->
         A.hkdf_sha256 ~salt:"s" ~ikm:"i" ~info:"x" (-1))
  (* PBKDF2-HMAC-SHA256 *)
  && A.pbkdf2_sha256 ~password:"password" ~salt:"salt" ~iterations:1 32
     = hex "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b"
  && A.pbkdf2_sha256 ~password:"password" ~salt:"salt" ~iterations:2 32
     = hex "ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43"
  && A.pbkdf2_sha256 ~password:"password" ~salt:"salt" ~iterations:4096 32
     = hex "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a"
  && A.pbkdf2_sha256 ~password:"passwordPASSWORDpassword"
       ~salt:"saltSALTsaltSALTsaltSALTsaltSALTsalt" ~iterations:4096 40
     = hex
         "348c89dbcbd32b2f32d814b8116e84cf2b17347ebc1800181c4e2a1fb8dd53e1c635518c7dac47e9"
  && A.pbkdf2_sha256 ~password:"pass\x00word" ~salt:"sa\x00lt"
       ~iterations:4096 16
     = hex "89b69d0516f829893c696226650a8687"
  && A.pbkdf2_sha256 ~password:"password" ~salt:"salt" ~iterations:1 64
     = hex
         "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b4dbf3a2f3dad3377264bb7b8e8330d4efc7451418617dabef683735361cdc18c"
  && A.pbkdf2_sha256 ~password:"password" ~salt:"salt" ~iterations:1 20
     = hex "120fb6cffcf8b32c43e7225256c4f837a86548c9"
  && A.pbkdf2_sha256 ~password:"p" ~salt:"s" ~iterations:1 0 = ""
  && raises_invalid (fun () ->
         A.pbkdf2_sha256 ~password:"p" ~salt:"s" ~iterations:0 32)
  && raises_invalid (fun () ->
         A.pbkdf2_sha256 ~password:"p" ~salt:"s" ~iterations:(-1) 32)
  && raises_invalid (fun () ->
         A.pbkdf2_sha256 ~password:"p" ~salt:"s" ~iterations:1 (-1))
  (* scrypt, RFC 7914 *)
  && A.scrypt ~password:"" ~salt:"" ~log_n:4 ~r:1 ~p:1 64
     = hex
         "77d6576238657b203b19ca42c18a0497f16b4844e3074ae8dfdffa3fede21442fcd0069ded0948f8326a753a0fc81f17e8d3e0fb2e0d3628cf35e20c38d18906"
  && A.scrypt ~password:"password" ~salt:"NaCl" ~log_n:10 ~r:8 ~p:16 64
     = hex
         "fdbabe1c9d3472007856e7190d01e9fe7c6ad7cbc8237830e77376634b3731622eaf30d92e22a3886ff109279d9830dac727afb94a83ee6d8360cbdfa2cc0640"
  && A.scrypt ~password:"pleaseletmein" ~salt:"SodiumChloride" ~log_n:14
       ~r:8 ~p:1 64
     = hex
         "7023bdcb3afd7348461c06cd81fd38ebfda8fbba904f8e3ea9b543f6545da1f2d5432955613f0fcf62d49705242a9af9e61e85dc0d651e40dfcf017b45575887"
  && A.scrypt ~password:"pw" ~salt:"salt" ~log_n:1 ~r:8 ~p:1 32
     = hex "4cbdb601720926082a6dd5a15313d860c799be83d7363e4ab7ba1f1d0194356b"
  && A.scrypt ~password:"pw" ~salt:"salt" ~log_n:4 ~r:8 ~p:1 32
     = hex "c5d06c368e4a07b8a98e9a06773fcf4a639bb03b909af99f94497747f828184e"
  && A.scrypt ~password:"\x00\xff" ~salt:"\x01\x02" ~log_n:5 ~r:2 ~p:3 48
     = hex
         "4cf764c4cb091a66243c6c14f71f3a5fb80ac5665f3aa5e384bee5fe65af6cf7613b2ead6a0a3ca5841a927e696b1e50"
  && raises_invalid (fun () ->
         A.scrypt ~password:"p" ~salt:"s" ~log_n:0 ~r:8 ~p:1 32)
  && raises_invalid (fun () ->
         A.scrypt ~password:"p" ~salt:"s" ~log_n:(-1) ~r:8 ~p:1 32)
  && raises_invalid (fun () ->
         A.scrypt ~password:"p" ~salt:"s" ~log_n:31 ~r:8 ~p:1 32)
  && raises_invalid (fun () ->
         A.scrypt ~password:"p" ~salt:"s" ~log_n:4 ~r:0 ~p:1 32)
  && raises_invalid (fun () ->
         A.scrypt ~password:"p" ~salt:"s" ~log_n:4 ~r:8 ~p:0 32)
  && raises_invalid (fun () ->
         A.scrypt ~password:"p" ~salt:"s" ~log_n:4 ~r:8 ~p:1 (-1))
  (* Poly1305 / ChaCha20-Poly1305, RFC 8439 *)
  && A.poly1305_mac
       ~key:
         (hex "85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b")
       "Cryptographic Forum Research Group"
     = hex "a8061dc1305136c6c22b8baf0c0127a9"
  && raises_invalid (fun () -> A.poly1305_mac ~key:"short" "msg")
  && (let key = String.init 32 (fun i -> Char.chr (0x80 + i)) in
      let nonce = hex "070000004041424344454647" in
      let aad = hex "50515253c0c1c2c3c4c5c6c7" in
      let plaintext =
        "Ladies and Gentlemen of the class of '99: If I could offer you \
         only one tip for the future, sunscreen would be it."
      in
      let ct, tag = A.aead_encrypt ~key ~nonce ~aad plaintext in
      ct
      = hex
          "d31a8d34648e60db7b86afbc53ef7ec2a4aded51296e08fea9e2b5a736ee62d63dbea45e8ca9671282fafb69da92728b1a71de0a9e060b2905d6a5b67ecd3b3692ddbd7f2d778b8c9803aee328091b58fab324e4fad675945585808b4831d7bc3ff4def08e4b7a9de576d26586cec64b6116"
      && tag = hex "1ae10b594f09e26a7e902ecbd0600691"
      && A.aead_decrypt ~key ~nonce ~aad ct tag = Ok plaintext
      && Result.is_error
           (A.aead_decrypt ~key ~nonce ~aad ct
              (String.make 16 '\x00'))
      && Result.is_error (A.aead_decrypt ~key ~nonce ~aad:"x" ct tag))
  && raises_invalid (fun () ->
         A.chacha_block ~key:"short" ~nonce:(String.make 12 '\x00')
           ~counter:0)
  && raises_invalid (fun () ->
         A.chacha_block ~key:(String.make 32 '\x00') ~nonce:"short"
           ~counter:0)
  (* base64 no-pad header encoding *)
  && A.b64_encode_nopad "" = ""
  && A.b64_encode_nopad "f" = "Zg"
  && A.b64_encode_nopad "fo" = "Zm8"
  && A.b64_encode_nopad "foo" = "Zm9v"
  && A.b64_encode_padded "f" = "Zg=="
  && A.b64_encode_padded "fo" = "Zm8="
  && A.b64_encode_padded "foo" = "Zm9v"
  && (let rec sweep n =
        n > 65
        || (let data = pattern n in
            A.b64_decode_nopad (A.b64_encode_nopad data) = Ok data
            && sweep (n + 1))
      in
      sweep 0)
  && Result.is_error (A.b64_decode_nopad "Zg==")
  && Result.is_error (A.b64_decode_nopad "Zm8=")
  && Result.is_error (A.b64_decode_nopad "Z")
  && Result.is_error (A.b64_decode_nopad "Zm9vY")
  && Result.is_error (A.b64_decode_nopad "Zh")
  && Result.is_error (A.b64_decode_nopad "Zm9")
  && A.b64_decode_nopad "Zg" = Ok "f"
  && A.b64_decode_nopad "Zm8" = Ok "fo"
  && Result.is_error (A.b64_decode_nopad "Zm9v-")
  && Result.is_error (A.b64_decode_nopad "Zm9v_")
  && Result.is_error (A.b64_decode_nopad "Zm 9v")
  && Result.is_error (A.b64_decode_nopad "Zm9v\n")
  (* file-key wrap / header MAC / STREAM nonce *)
  && (let wrapped = A.wrap_file_key ~passphrase ~salt ~log_n file_key in
      String.length wrapped = 32
      && A.unwrap_file_key ~passphrase ~salt ~log_n wrapped = Ok file_key
      && A.unwrap_file_key ~passphrase:"wrong" ~salt ~log_n wrapped
         = Error A.Key_decryption_failed
      && A.unwrap_file_key ~passphrase ~salt ~log_n
           (String.sub wrapped 0 31)
         = Error A.Key_decryption_failed
      && A.unwrap_file_key ~passphrase ~salt ~log_n (wrapped ^ "x")
         = Error A.Key_decryption_failed)
  && raises_invalid (fun () ->
         A.wrap_file_key ~passphrase ~salt ~log_n (String.make 15 'k'))
  && raises_invalid (fun () ->
         A.wrap_file_key ~passphrase ~salt ~log_n:0 file_key)
  && raises_invalid (fun () ->
         A.wrap_file_key ~passphrase ~salt ~log_n:23 file_key)
  && A.header_mac ~file_key "prefix" = A.header_mac ~file_key "prefix"
  && A.header_mac ~file_key "prefix" <> A.header_mac ~file_key "prefiy"
  && A.stream_nonce 0 false = String.make 12 '\x00'
  && A.stream_nonce 1 true
     = "\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x01\x01"
  && A.stream_nonce 256 false
     = "\x00\x00\x00\x00\x00\x00\x00\x00\x00\x01\x00\x00"
  (* decrypt error reasons (local_error.rs) *)
  && A.decrypt_error_reason A.Decryption_failed
     = Some "decryption_failed"
  && A.decrypt_error_reason A.Invalid_header = Some "invalid_ciphertext"
  && A.decrypt_error_reason A.Invalid_mac = Some "invalid_ciphertext"
  && A.decrypt_error_reason A.Key_decryption_failed
     = Some "key_decryption_failed"
  && A.decrypt_error_reason A.No_matching_keys
     = Some "key_decryption_failed"
  && A.decrypt_error_reason (A.Excessive_work 23) = Some "excessive_work"
  && A.decrypt_error_reason A.Unknown_format = Some "unknown_format"
  (* age roundtrips through the production encryptor *)
  && decrypt (A.encrypt_with_passphrase ~log_n ~passphrase "") = Ok ""
  && decrypt (A.encrypt_with_passphrase ~log_n ~passphrase "x") = Ok "x"
  && decrypt
       (A.encrypt_with_passphrase ~log_n ~passphrase (pattern 65535))
     = Ok (pattern 65535)
  && decrypt
       (A.encrypt_with_passphrase ~log_n ~passphrase (pattern 65536))
     = Ok (pattern 65536)
  && decrypt
       (A.encrypt_with_passphrase ~log_n ~passphrase (pattern 65537))
     = Ok (pattern 65537)
  && A.decrypt_with_passphrase ~passphrase:"p\x00\xff"
       (A.encrypt_with_passphrase ~log_n ~passphrase:"p\x00\xff" "data")
     = Ok "data"
  && raises_invalid (fun () ->
         A.encrypt_with_passphrase ~log_n:0 ~passphrase "x")
  && raises_invalid (fun () ->
         A.encrypt_with_passphrase ~log_n:23 ~passphrase "x")
  && A.decrypt_with_passphrase ~passphrase:"wrong" valid
     = Error A.Key_decryption_failed
  (* header grammar negative probes *)
  && decrypt valid = Ok "hello age"
  && is_error A.Unknown_format
       ("age-encryption.org/v2\n"
       ^ String.sub valid 22 (String.length valid - 22))
  && is_error A.Unknown_format
       (String.concat "\r\n" (String.split_on_char '\n' valid))
  && is_error A.Invalid_header "age-encryption.org/v1\n-> scrypt AAAA 4\n"
  && (let tamper_salt =
        craft ~salt:(String.make 16 '\x02') "hello age"
      in
      (* salt is covered by the wrap, so a different salt
         with a matching MAC still fails to unwrap *)
      is_error A.Key_decryption_failed
        (let header_end = String.index valid '\n' in
         ignore header_end;
         tamper_salt |> fun _ ->
         (* flip the first salt character of the valid text *)
         let pos = String.length "age-encryption.org/v1\n-> scrypt " in
         let bytes = Bytes.of_string valid in
         Bytes.set bytes pos (if valid.[pos] = 'A' then 'B' else 'A');
         Bytes.to_string bytes))
  && (let pos =
        match String.index_from_opt valid 0 '\n' with
        | Some i -> (
            match String.index_from_opt valid (i + 1) '\n' with
            | Some j -> j + 1
            | None -> 0)
        | None -> 0
      in
      let bytes = Bytes.of_string valid in
      Bytes.set bytes pos (if valid.[pos] = 'A' then 'B' else 'A');
      is_error A.Key_decryption_failed (Bytes.to_string bytes))
  && (let pos = String.length valid - String.length "hello age" - 16 - 16 in
      ignore pos;
      let footer_pos =
        let rec find i =
          if String.sub valid i 4 = "--- " then i else find (i + 1)
        in
        find 0
      in
      let bytes = Bytes.of_string valid in
      let p = footer_pos + 4 in
      Bytes.set bytes p (if valid.[p] = 'A' then 'B' else 'A');
      is_error A.Invalid_mac (Bytes.to_string bytes))
  && is_error A.Key_decryption_failed (craft ~log_n_s:"5" "hello age")
  && is_error A.No_matching_keys
       (let bytes = Bytes.of_string valid in
        let pos = String.length "age-encryption.org/v1\n-> " in
        Bytes.blit_string "scrypu" 0 bytes pos 6;
        Bytes.to_string bytes)
  && is_error A.Invalid_header (craft ~log_n_s:"0" "hello age")
  && is_error (A.Excessive_work 23) (craft ~log_n_s:"23" "hello age")
  && is_error (A.Excessive_work 255) (craft ~log_n_s:"255" "hello age")
  && is_error A.Invalid_header (craft ~log_n_s:"256" "hello age")
  && decrypt (craft ~log_n_s:"+4" "hello age") = Ok "hello age"
  && decrypt (craft ~log_n_s:"04" "hello age") = Ok "hello age"
  && is_error A.Invalid_header (craft ~log_n_s:"4_0" "hello age")
  && is_error A.Invalid_header (craft ~log_n_s:"0x4" "hello age")
  && is_error A.Invalid_header (craft ~log_n_s:"-4" "hello age")
  && is_error A.Invalid_header (craft ~log_n_s:"4 extra" "hello age")
  && is_error A.Invalid_header (craft ~log_n_s:"" "hello age")
  && is_error A.Invalid_header
       (craft ~salt:(String.make 15 '\x01') "hello age")
  && is_error A.Invalid_header
       (craft ~salt:(String.make 17 '\x01') "hello age")
  && is_error A.Invalid_header
       (let text = craft "hello age" in
        let pos = String.length "age-encryption.org/v1\n-> scrypt " in
        let salt_b64 = String.sub text pos 22 in
        String.sub text 0 pos ^ salt_b64 ^ "=="
        ^ String.sub text (pos + 22) (String.length text - pos - 22))
  && is_error A.Invalid_header
       (let text = craft "hello age" in
        let pos = String.length "age-encryption.org/v1\n-> scrypt " + 21 in
        let bytes = Bytes.of_string text in
        (* final salt character: set a non-zero trailing bit *)
        Bytes.set bytes pos 'B';
        Bytes.to_string bytes)
  && is_error A.Invalid_header
       (craft
          ~body_lines:
            (Some
               [ A.b64_encode_nopad
                   (A.wrap_file_key ~passphrase ~salt ~log_n file_key)
                 ^ "=" ])
          "hello age")
  && is_error A.Invalid_header
       (craft
          ~body_lines:
            (Some
               (let body =
                  A.b64_encode_nopad
                    (A.wrap_file_key ~passphrase ~salt ~log_n file_key)
                in
                [ String.sub body 0 20;
                  String.sub body 20 (String.length body - 20) ]))
          "hello age")
  && is_error A.Invalid_header
       (craft
          ~body_lines:
            (Some
               [ A.b64_encode_nopad
                   (A.wrap_file_key ~passphrase ~salt ~log_n file_key);
                 "" ])
          "hello age")
  && is_error A.Invalid_header
       (craft ~body_lines:(Some [ "" ]) "hello age")
  && is_error A.Invalid_header
       (craft ~body_lines:(Some []) "hello age")
  && is_error A.Invalid_header
       (craft ~body_lines:(Some [ String.make 65 'A' ]) "hello age")
  && is_error A.Invalid_header (craft ~footer:(Some "---") "hello age")
  && is_error A.Invalid_header (craft ~footer:(Some "--- ") "hello age")
  && is_error A.Invalid_header
       (craft ~footer:(Some "--- AAAA") "hello age")
  && is_error A.Invalid_header
       (craft
          ~footer:
            (Some
               ("--- "
               ^ A.b64_encode_padded (String.make 32 '\x00')))
          "hello age")
  && is_error A.Invalid_header
       (craft
          ~footer:
            (Some ("---  " ^ A.b64_encode_nopad (String.make 32 '\x00')))
          "hello age")
  && is_error A.Invalid_header
       (craft
          ~footer:
            (Some ("---- " ^ A.b64_encode_nopad (String.make 32 '\x00')))
          "hello age")
  && is_error A.Invalid_header
       (craft ~after:"-> grease AAAA\nAAAA\n" "hello age")
  && is_error A.Invalid_header
       (craft ~before:"-> grease AAAA\nAAAA\n" "hello age")
  && is_error A.Invalid_header
       (craft
          ~after:
            ("-> scrypt " ^ A.b64_encode_nopad salt ^ " 4\n"
            ^ A.b64_encode_nopad
                (A.wrap_file_key ~passphrase ~salt ~log_n file_key)
            ^ "\n")
          "hello age")
  && is_error A.No_matching_keys
       ("age-encryption.org/v1\n-> X25519 "
       ^ A.b64_encode_nopad (String.make 32 '\x05')
       ^ "\n" ^ A.b64_encode_nopad (String.make 32 '\x06') ^ "\n--- "
       ^ A.b64_encode_nopad (String.make 32 '\x00')
       ^ "\n" ^ payload_nonce ^ String.make 16 '\x00')
  && is_error A.Invalid_header
       (let pos = String.length "age-encryption.org/v1\n->" in
        String.sub valid 0 pos ^ " "
        ^ String.sub valid pos (String.length valid - pos))
  && is_error A.Invalid_header
       (let bytes = Bytes.of_string valid in
        let pos = String.length "age-encryption.org/v1\n->" in
        Bytes.set bytes pos '\t';
        Bytes.to_string bytes)
  && is_error A.Invalid_header
       (craft ~log_n_s:"4\x7f" "hello age")
  && is_error A.Invalid_header (craft ~before:"\n" "hello age")
  && is_error A.Invalid_header
       (craft ~log_n_s:"23" ~body_lines:(Some [ "!!!" ]) "hello age")
  (* payload / STREAM negative probes *)
  && (let header_len =
        let rec find i =
          if String.sub valid i 4 = "--- " then
            String.index_from valid i '\n' + 1
          else find (i + 1)
        in
        find 0
      in
      let header = String.sub valid 0 header_len in
      is_error A.Decryption_failed header
      && is_error A.Decryption_failed (header ^ payload_nonce)
      && is_error A.Decryption_failed
           (header ^ payload_nonce ^ String.make 15 '\x00')
      && is_error A.Decryption_failed
           (String.sub valid 0 (String.length valid - 1))
      && is_error A.Decryption_failed (valid ^ "x")
      && is_error A.Decryption_failed
           (let bytes = Bytes.of_string valid in
            Bytes.set bytes header_len '\xff';
            Bytes.to_string bytes)
      && is_error A.Decryption_failed
           (let bytes = Bytes.of_string valid in
            let p = String.length valid - 17 in
            Bytes.set bytes p
              (Char.chr (Char.code valid.[p] lxor 1));
            Bytes.to_string bytes))
  && (let two_chunks =
        craft
          ~chunks:
            (Some
               [ (pattern 65536, false); ("tail", true) ])
          ""
      in
      decrypt two_chunks = Ok (pattern 65536 ^ "tail")
      && is_error A.Decryption_failed
           (let header_len =
              let rec find i =
                if String.sub two_chunks i 4 = "--- " then
                  String.index_from two_chunks i '\n' + 1
                else find (i + 1)
              in
              find 0
            in
            let header = String.sub two_chunks 0 header_len in
            let stream =
              String.sub two_chunks (header_len + 16)
                (String.length two_chunks - header_len - 16)
            in
            let first = String.sub stream 0 (65536 + 16) in
            let second =
              String.sub stream (65536 + 16)
                (String.length stream - 65536 - 16)
            in
            header ^ payload_nonce ^ second ^ first))
  && is_error A.Decryption_failed
       (craft ~chunks:(Some [ ("short", false); ("tail", true) ]) "")
  && decrypt
       (craft ~chunks:(Some [ (pattern 65536, false); ("", true) ]) "")
     = Ok (pattern 65536)
  && is_error A.Decryption_failed
       (craft
          ~chunks:(Some [ (pattern 65536, false); ("tail", false) ])
          "")
