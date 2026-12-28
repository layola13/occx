(* Cli round-14 TLS live body (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  Executes the round-13 registered
   long tail on the cli side: TLS 1.3 cipher record protection
   for the three rustls aws_lc_rs suites, traffic-secret key
   update, CertificateVerify signature checking, and X.509 chain
   links for ECDSA P-256/P-384, Ed25519 and RSA-PSS / RSA
   PKCS#1 v1.5 with SHA-384/512 (round-13 verified RSA-SHA256
   links and classified the rest).  Hand-derived crate goldens
   (NIST AES-GCM, RFC 8439 ChaCha20-Poly1305, RFC 7748 X25519,
   RFC 8032 Ed25519, FIPS 180-4 SHA-384/512) are checked through
   the round-12 golden comparator shape.

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   minimum compile sanity only; goldens are published test
   vectors, not crate-captured.  Reuse: Codex_cli_executable_backend
   (record framing, X.509 parse, chain rules, HKDF labels),
   Codex_cli_cipher_hash_primitives (SHA-384/512, AES-GCM,
   ChaCha20-Poly1305), Codex_cli_ecc_key_exchange (X25519, ECDSA,
   Ed25519), Codex_cli_codec_hash_primitives (RSA SPKI, DER);
   ococ checked, nothing carried verbatim per the lion
   criterion.  New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module Exec_backend = Codex_cli_executable_backend
module C = Codex_cli_cipher_hash_primitives
module E = Codex_cli_ecc_key_exchange
module B = P.Bignum

(* ================================================================ *)
(* 1. Cipher suites and traffic keys (RFC 8446 7.3, Appendix B.4)   *)
(* ================================================================ *)

type cipher_suite =
  | Tls_aes_128_gcm_sha256
  | Tls_aes_256_gcm_sha384
  | Tls_chacha20_poly1305_sha256

let cipher_suite_id = function
  | Tls_aes_128_gcm_sha256 -> 0x1301
  | Tls_aes_256_gcm_sha384 -> 0x1302
  | Tls_chacha20_poly1305_sha256 -> 0x1303

let cipher_suite_of_id = function
  | 0x1301 -> Some Tls_aes_128_gcm_sha256
  | 0x1302 -> Some Tls_aes_256_gcm_sha384
  | 0x1303 -> Some Tls_chacha20_poly1305_sha256
  | _ -> None

let cipher_suite_name = function
  | Tls_aes_128_gcm_sha256 -> "TLS_AES_128_GCM_SHA256"
  | Tls_aes_256_gcm_sha384 -> "TLS_AES_256_GCM_SHA384"
  | Tls_chacha20_poly1305_sha256 -> "TLS_CHACHA20_POLY1305_SHA256"

let cipher_suite_hash = function
  | Tls_aes_256_gcm_sha384 -> C.hash_sha384
  | Tls_aes_128_gcm_sha256 | Tls_chacha20_poly1305_sha256 -> C.hash_sha256

let cipher_suite_key_len = function
  | Tls_aes_128_gcm_sha256 -> 16
  | Tls_aes_256_gcm_sha384 | Tls_chacha20_poly1305_sha256 -> 32

let cipher_suite_iv_len _ = 12
let cipher_suite_tag_len _ = 16

type traffic_keys = { tk_key : string; tk_iv : string }

let traffic_keys_of_secret suite secret =
  let hash = cipher_suite_hash suite in
  {
    tk_key =
      C.hkdf_expand_label hash ~secret ~label:"key" ~context:""
        ~length:(cipher_suite_key_len suite);
    tk_iv =
      C.hkdf_expand_label hash ~secret ~label:"iv" ~context:"" ~length:12;
  }

(* KeyUpdate (RFC 8446 7.2): next traffic secret from the current
   one; sequence numbers reset under the new keys. *)
let next_traffic_secret suite secret =
  C.hkdf_expand_label (cipher_suite_hash suite) ~secret
    ~label:"traffic upd" ~context:""
    ~length:(cipher_suite_hash suite).C.ha_out_len

(* Per-record nonce: IV XOR the 64-bit sequence number padded to
   the IV length (RFC 8446 5.3). *)
let record_nonce iv seq =
  let out = Bytes.of_string iv in
  let v = ref seq in
  for i = 11 downto 4 do
    Bytes.set out i
      (Char.chr
         (Char.code (Bytes.get out i)
          lxor Int64.to_int (Int64.logand !v 0xffL)));
    v := Int64.shift_right_logical !v 8
  done;
  Bytes.to_string out

(* ================================================================ *)
(* 2. Record protection (RFC 8446 5.2): TLSCiphertext with outer    *)
(*    type application_data, legacy version 0x0303, inner content   *)
(*    type byte + zero padding, header as additional data.          *)
(* ================================================================ *)

type protect_error =
  | Protect_plaintext_too_long of int
  | Unprotect_bad_tag
  | Unprotect_bad_outer_type of int
  | Unprotect_bad_legacy_version of int
  | Unprotect_missing_inner_type
  | Unprotect_unknown_inner_type of int
  | Unprotect_too_short of int

let protect_error_alert = function
  | Protect_plaintext_too_long _ -> 22 (* record_overflow *)
  | Unprotect_bad_tag -> 20 (* bad_record_mac *)
  | Unprotect_bad_outer_type _ | Unprotect_bad_legacy_version _ -> 10
  | Unprotect_missing_inner_type | Unprotect_unknown_inner_type _
  | Unprotect_too_short _ ->
      50 (* decode_error *)

let aead_seal suite ~key ~nonce ~aad plaintext =
  match suite with
  | Tls_aes_128_gcm_sha256 | Tls_aes_256_gcm_sha384 ->
      C.aes_gcm_seal ~key ~nonce ~aad plaintext
  | Tls_chacha20_poly1305_sha256 ->
      C.chacha20_poly1305_seal ~key ~nonce ~aad plaintext

let aead_open suite ~key ~nonce ~aad ~ciphertext ~tag =
  match suite with
  | Tls_aes_128_gcm_sha256 | Tls_aes_256_gcm_sha384 ->
      C.aes_gcm_open ~key ~nonce ~aad ~ciphertext ~tag
  | Tls_chacha20_poly1305_sha256 ->
      C.chacha20_poly1305_open ~key ~nonce ~aad ~ciphertext ~tag

let record_header payload_len =
  "\x17\x03\x03"
  ^ String.make 1 (Char.chr ((payload_len lsr 8) land 0xff))
  ^ String.make 1 (Char.chr (payload_len land 0xff))

(* [padding] zero bytes after the inner type byte; rustls sends
   none by default but accepts any amount on receipt. *)
let protect_record suite keys ~seq ?(padding = 0) content_type plaintext =
  let inner =
    plaintext
    ^ String.make 1 (Char.chr (Exec_backend.tls_content_type_byte content_type))
    ^ String.make padding '\x00'
  in
  if String.length plaintext > Exec_backend.tls_max_plaintext_fragment then
    Error (Protect_plaintext_too_long (String.length plaintext))
  else begin
    let payload_len = String.length inner + cipher_suite_tag_len suite in
    let header = record_header payload_len in
    let nonce = record_nonce keys.tk_iv seq in
    let ciphertext, tag =
      aead_seal suite ~key:keys.tk_key ~nonce ~aad:header inner
    in
    Ok (header ^ ciphertext ^ tag)
  end

let unprotect_record suite keys ~seq wire =
  let n = String.length wire in
  if n < Exec_backend.tls_record_header_len + cipher_suite_tag_len suite + 1 then
    Error (Unprotect_too_short n)
  else if Char.code wire.[0] <> 23 then
    Error (Unprotect_bad_outer_type (Char.code wire.[0]))
  else if wire.[1] <> '\x03' || wire.[2] <> '\x03' then
    Error
      (Unprotect_bad_legacy_version
         ((Char.code wire.[1] lsl 8) lor Char.code wire.[2]))
  else begin
    let payload_len = (Char.code wire.[3] lsl 8) lor Char.code wire.[4] in
    if n < Exec_backend.tls_record_header_len + payload_len then
      Error (Unprotect_too_short n)
    else begin
      let header = String.sub wire 0 Exec_backend.tls_record_header_len in
      let body =
        String.sub wire Exec_backend.tls_record_header_len payload_len
      in
      let tag_len = cipher_suite_tag_len suite in
      let ciphertext = String.sub body 0 (payload_len - tag_len) in
      let tag = String.sub body (payload_len - tag_len) tag_len in
      let nonce = record_nonce keys.tk_iv seq in
      match aead_open suite ~key:keys.tk_key ~nonce ~aad:header ~ciphertext ~tag with
      | None -> Error Unprotect_bad_tag
      | Some inner -> (
          (* Strip zero padding; the last non-zero byte is the
             inner content type (RFC 8446 5.4). *)
          let rec strip i =
            if i < 0 then Error Unprotect_missing_inner_type
            else if inner.[i] = '\x00' then strip (i - 1)
            else
              match Exec_backend.tls_content_type_of_byte (Char.code inner.[i]) with
              | Exec_backend.Ct_unknown byte -> Error (Unprotect_unknown_inner_type byte)
              | content_type ->
                  Ok (content_type, String.sub inner 0 i)
          in
          strip (String.length inner - 1))
    end
  end

(* Stateful sender/receiver pair: sequence increments per record,
   key update swaps keys and resets the sequence (both directions
   independent, as in rustls). *)
type record_layer = {
  rl_suite : cipher_suite;
  mutable rl_send_secret : string;
  mutable rl_send_keys : traffic_keys;
  mutable rl_send_seq : int64;
  mutable rl_recv_secret : string;
  mutable rl_recv_keys : traffic_keys;
  mutable rl_recv_seq : int64;
}

let record_layer_create suite ~send_secret ~recv_secret =
  {
    rl_suite = suite;
    rl_send_secret = send_secret;
    rl_send_keys = traffic_keys_of_secret suite send_secret;
    rl_send_seq = 0L;
    rl_recv_secret = recv_secret;
    rl_recv_keys = traffic_keys_of_secret suite recv_secret;
    rl_recv_seq = 0L;
  }

let record_layer_send layer content_type plaintext =
  match
    protect_record layer.rl_suite layer.rl_send_keys ~seq:layer.rl_send_seq
      content_type plaintext
  with
  | Ok wire ->
      layer.rl_send_seq <- Int64.succ layer.rl_send_seq;
      Ok wire
  | Error _ as e -> e

let record_layer_recv layer wire =
  match
    unprotect_record layer.rl_suite layer.rl_recv_keys ~seq:layer.rl_recv_seq
      wire
  with
  | Ok _ as ok ->
      layer.rl_recv_seq <- Int64.succ layer.rl_recv_seq;
      ok
  | Error _ as e -> e

let record_layer_update_send layer =
  layer.rl_send_secret <- next_traffic_secret layer.rl_suite layer.rl_send_secret;
  layer.rl_send_keys <-
    traffic_keys_of_secret layer.rl_suite layer.rl_send_secret;
  layer.rl_send_seq <- 0L

let record_layer_update_recv layer =
  layer.rl_recv_secret <- next_traffic_secret layer.rl_suite layer.rl_recv_secret;
  layer.rl_recv_keys <-
    traffic_keys_of_secret layer.rl_suite layer.rl_recv_secret;
  layer.rl_recv_seq <- 0L

(* ================================================================ *)
(* 3. SPKI parsing for EC / Ed25519 keys (webpki shapes)            *)
(* ================================================================ *)

let oid_ec_public_key = "1.2.840.10045.2.1"
let oid_curve_p256 = "1.2.840.10045.3.1.7"
let oid_curve_p384 = "1.3.132.0.34"
let oid_ed25519_key = "1.3.101.112"

type spki_key =
  | Spki_rsa of P.rsa_public_key
  | Spki_ec of E.ec_curve * E.ec_point
  | Spki_ed25519 of string

(* Split SubjectPublicKeyInfo into (algorithm OID, parameter OID
   option, subjectPublicKey bytes without the unused-bits byte). *)
let spki_parts der =
  let ( let* ) = Option.bind in
  let* outer = P.der_read der in
  if outer.P.der_tag <> 0x30 || outer.P.der_rest <> "" then None
  else
    let* alg = P.der_read outer.P.der_contents in
    if alg.P.der_tag <> 0x30 then None
    else
      let* oid = P.der_read alg.P.der_contents in
      if oid.P.der_tag <> 0x06 then None
      else
        let param_oid =
          match P.der_read oid.P.der_rest with
          | Some param when param.P.der_tag = 0x06 ->
              Some (Exec_backend.oid_to_string param.P.der_contents)
          | _ -> None
        in
        let* bits = P.der_read alg.P.der_rest in
        if
          bits.P.der_tag <> 0x03 || bits.P.der_rest <> ""
          || String.length bits.P.der_contents = 0
          || bits.P.der_contents.[0] <> '\x00'
        then None
        else
          Some
            ( Exec_backend.oid_to_string oid.P.der_contents,
              param_oid,
              String.sub bits.P.der_contents 1
                (String.length bits.P.der_contents - 1) )

let parse_spki der =
  match spki_parts der with
  | None -> None
  | Some (oid, param, key_bytes) ->
      if oid = oid_ec_public_key then
        match param with
        | Some curve_oid when curve_oid = oid_curve_p256 ->
            Option.map
              (fun pt -> Spki_ec (E.curve_p256, pt))
              (E.ec_parse_uncompressed E.curve_p256 key_bytes)
        | Some curve_oid when curve_oid = oid_curve_p384 ->
            Option.map
              (fun pt -> Spki_ec (E.curve_p384, pt))
              (E.ec_parse_uncompressed E.curve_p384 key_bytes)
        | _ -> None
      else if oid = oid_ed25519_key then
        if String.length key_bytes = 32 then Some (Spki_ed25519 key_bytes)
        else None
      else
        Option.map (fun key -> Spki_rsa key) (P.rsa_parse_spki der)

(* ================================================================ *)
(* 4. RSA PKCS#1 v1.5 with SHA-384/512 and RSA-PSS (RFC 8017)       *)
(* ================================================================ *)

let digest_info_prefix = function
  | "sha256" -> Some P.sha256_digest_info_prefix
  | "sha384" ->
      Some
        "\x30\x41\x30\x0d\x06\x09\x60\x86\x48\x01\x65\x03\x04\x02\x02\x05\x00\x04\x30"
  | "sha512" ->
      Some
        "\x30\x51\x30\x0d\x06\x09\x60\x86\x48\x01\x65\x03\x04\x02\x03\x05\x00\x04\x40"
  | _ -> None

let hash_of_name = function
  | "sha256" -> Some C.hash_sha256
  | "sha384" -> Some C.hash_sha384
  | "sha512" -> Some C.hash_sha512
  | _ -> None

let rsa_pkcs1_verify hash_name key ~digest ~signature =
  match digest_info_prefix hash_name with
  | None -> false
  | Some prefix ->
      if String.length signature <> key.P.rsa_modulus_bytes then false
      else begin
        let s = B.of_bytes_be signature in
        if B.compare s key.P.rsa_modulus >= 0 then false
        else begin
          let em =
            B.to_bytes_be
              (B.modexp s key.P.rsa_exponent key.P.rsa_modulus)
              key.P.rsa_modulus_bytes
          in
          let t = prefix ^ digest in
          let ps_len = key.P.rsa_modulus_bytes - String.length t - 3 in
          if ps_len < 8 then false
          else
            em
            = "\x00\x01" ^ String.make ps_len '\xff' ^ "\x00" ^ t
        end
      end

let mgf1 hash ~seed ~length =
  let rec go counter acc produced =
    if produced >= length then
      String.sub (String.concat "" (List.rev acc)) 0 length
    else
      let block =
        hash.C.ha_digest
          (seed
           ^ String.init 4 (fun i ->
                 Char.chr ((counter lsr (24 - (8 * i))) land 0xff)))
      in
      go (counter + 1) (block :: acc) (produced + String.length block)
  in
  if length = 0 then "" else go 0 [] 0

(* EMSA-PSS-VERIFY with MGF1 over the same hash and salt length
   equal to the hash length (the TLS 1.3 rsa_pss_rsae_* shape). *)
let rsa_pss_verify hash_name key ~digest ~signature =
  match hash_of_name hash_name with
  | None -> false
  | Some hash ->
      let k = key.P.rsa_modulus_bytes in
      let h_len = hash.C.ha_out_len in
      if String.length signature <> k || String.length digest <> h_len then
        false
      else begin
        let s = B.of_bytes_be signature in
        if B.compare s key.P.rsa_modulus >= 0 then false
        else begin
          let em_bits = B.bit_length key.P.rsa_modulus - 1 in
          let em_len = (em_bits + 7) / 8 in
          let em_full =
            B.to_bytes_be
              (B.modexp s key.P.rsa_exponent key.P.rsa_modulus)
              k
          in
          let em = String.sub em_full (k - em_len) em_len in
          if em_len < h_len + h_len + 2 then false
          else if em.[em_len - 1] <> '\xbc' then false
          else begin
            let db = String.sub em 0 (em_len - h_len - 1) in
            let h = String.sub em (em_len - h_len - 1) h_len in
            let top_bits = (8 * em_len) - em_bits in
            let top_mask = 0xff lsl (8 - top_bits) land 0xff in
            if Char.code db.[0] land top_mask <> 0 then false
            else begin
              let mask = mgf1 hash ~seed:h ~length:(String.length db) in
              let db =
                String.init (String.length db) (fun i ->
                    Char.chr (Char.code db.[i] lxor Char.code mask.[i]))
              in
              let db =
                String.make 1
                  (Char.chr (Char.code db.[0] land (0xff lsr top_bits)))
                ^ String.sub db 1 (String.length db - 1)
              in
              let ps_len = em_len - h_len - h_len - 2 in
              let ps_ok =
                let ok = ref true in
                for i = 0 to ps_len - 1 do
                  if db.[i] <> '\x00' then ok := false
                done;
                !ok && db.[ps_len] = '\x01'
              in
              if not ps_ok then false
              else begin
                let salt =
                  String.sub db (ps_len + 1) h_len
                in
                let m' = String.make 8 '\x00' ^ digest ^ salt in
                hash.C.ha_digest m' = h
              end
            end
          end
        end
      end

(* ================================================================ *)
(* 5. Chain links v2: every webpki scheme round-13 classified       *)
(* ================================================================ *)

let oid_sha384_with_rsa = "1.2.840.113549.1.1.12"
let oid_sha512_with_rsa = "1.2.840.113549.1.1.13"
let oid_rsa_pss = "1.2.840.113549.1.1.10"
let oid_ecdsa_sha384 = "1.2.840.10045.4.3.3"
let oid_ecdsa_sha512 = "1.2.840.10045.4.3.4"

(* One link: [cert] signed by [issuer].  The signature algorithm
   OID on the certificate selects the scheme; the issuer SPKI
   must be of the matching key type (webpki rejects mismatches
   as bad signatures, never as unsupported-and-accepted). *)
let verify_link2 (cert : Exec_backend.x509_cert) (issuer : Exec_backend.x509_cert) =
  let bad = Error Exec_backend.Chain_bad_signature in
  let tbs = cert.Exec_backend.xc_tbs_der and signature = cert.Exec_backend.xc_signature in
  match parse_spki issuer.Exec_backend.xc_spki_der with
  | None -> bad
  | Some key -> (
      match (cert.Exec_backend.xc_sig_alg_oid, key) with
      | oid, Spki_rsa rsa when oid = Exec_backend.oid_sha256_with_rsa ->
          if
            P.rsa_verify_digest_sha256 rsa (P.Sha256.digest tbs) signature
          then Ok ()
          else bad
      | oid, Spki_rsa rsa when oid = oid_sha384_with_rsa ->
          if
            rsa_pkcs1_verify "sha384" rsa
              ~digest:(C.Sha512.digest384 tbs) ~signature
          then Ok ()
          else bad
      | oid, Spki_rsa rsa when oid = oid_sha512_with_rsa ->
          if
            rsa_pkcs1_verify "sha512" rsa ~digest:(C.Sha512.digest tbs)
              ~signature
          then Ok ()
          else bad
      | oid, Spki_rsa rsa when oid = oid_rsa_pss ->
          (* PSS parameters live in the AlgorithmIdentifier, which
             the round-13 cert record does not retain; the
             aws-lc-rs chain shapes are salt=hash-length with
             MGF1 over the same hash, tried in strength order. *)
          if
            rsa_pss_verify "sha256" rsa ~digest:(P.Sha256.digest tbs)
              ~signature
            || rsa_pss_verify "sha384" rsa
                 ~digest:(C.Sha512.digest384 tbs) ~signature
            || rsa_pss_verify "sha512" rsa ~digest:(C.Sha512.digest tbs)
                 ~signature
          then Ok ()
          else bad
      | oid, Spki_ec (curve, point)
        when oid = Exec_backend.oid_ecdsa_sha256 || oid = oid_ecdsa_sha384
             || oid = oid_ecdsa_sha512 -> (
          let digest =
            if oid = Exec_backend.oid_ecdsa_sha256 then P.Sha256.digest tbs
            else if oid = oid_ecdsa_sha384 then C.Sha512.digest384 tbs
            else C.Sha512.digest tbs
          in
          match E.ecdsa_parse_der_signature signature with
          | Some (r, s) ->
              if E.ecdsa_verify curve ~public_key:point ~digest ~r ~s then
                Ok ()
              else bad
          | None -> bad)
      | oid, Spki_ed25519 public_key when oid = Exec_backend.oid_ed25519 ->
          if E.ed25519_verify ~public_key ~message:tbs ~signature then
            Ok ()
          else bad
      | oid, _ -> Error (Exec_backend.Chain_unsupported_signature oid))

(* Full chain with v2 links; validity/hostname/CA/path-length
   rules are round-13's, restated over verify_link2. *)
let verify_chain2 ~now ~host ~anchors chain =
  let ( let* ) x f = match x with Ok v -> f v | Error _ as e -> e in
  match chain with
  | [] -> Error Exec_backend.Chain_empty
  | leaf :: _ ->
      let validity (cert : Exec_backend.x509_cert) =
        if now < cert.Exec_backend.xc_not_before then Error Exec_backend.Chain_not_yet_valid
        else if now > cert.Exec_backend.xc_not_after then Error Exec_backend.Chain_expired
        else Ok ()
      in
      let* () = validity leaf in
      let* () =
        if
          List.exists
            (fun pattern -> Exec_backend.dns_name_matches ~pattern ~host)
            leaf.Exec_backend.xc_san_dns
        then Ok ()
        else Error Exec_backend.Chain_hostname_mismatch
      in
      let rec go certs ca_below =
        match certs with
        | [] -> Error Exec_backend.Chain_unknown_issuer
        | [ last ] -> (
            match
              List.find_opt
                (fun (anchor : Exec_backend.x509_cert) ->
                  anchor.Exec_backend.xc_subject_der = last.Exec_backend.xc_issuer_der)
                anchors
            with
            | Some anchor ->
                let* () = validity anchor in
                verify_link2 last anchor
            | None ->
                if
                  List.exists
                    (fun (anchor : Exec_backend.x509_cert) ->
                      anchor.Exec_backend.xc_subject_der = last.Exec_backend.xc_subject_der)
                    anchors
                then Ok ()
                else Error Exec_backend.Chain_unknown_issuer)
        | cert :: (issuer :: _ as rest) ->
            let* () = validity issuer in
            let* () =
              if issuer.Exec_backend.xc_is_ca then Ok () else Error Exec_backend.Chain_not_ca
            in
            let* () =
              match issuer.Exec_backend.xc_path_len with
              | Some max when ca_below > max ->
                  Error Exec_backend.Chain_path_len_exceeded
              | _ -> Ok ()
            in
            let* () = verify_link2 cert issuer in
            go rest (ca_below + 1)
      in
      go chain 0

(* ================================================================ *)
(* 6. CertificateVerify (RFC 8446 4.4.3): signature over            *)
(*    64 spaces || context string || 0x00 || transcript hash.       *)
(* ================================================================ *)

type signature_scheme =
  | Scheme_ecdsa_secp256r1_sha256
  | Scheme_ecdsa_secp384r1_sha384
  | Scheme_ecdsa_secp521r1_sha512
  | Scheme_ed25519
  | Scheme_rsa_pss_rsae_sha256
  | Scheme_rsa_pss_rsae_sha384
  | Scheme_rsa_pss_rsae_sha512
  | Scheme_rsa_pkcs1_sha256
  | Scheme_rsa_pkcs1_sha384
  | Scheme_rsa_pkcs1_sha512

let signature_scheme_id = function
  | Scheme_ecdsa_secp256r1_sha256 -> 0x0403
  | Scheme_ecdsa_secp384r1_sha384 -> 0x0503
  | Scheme_ecdsa_secp521r1_sha512 -> 0x0603
  | Scheme_ed25519 -> 0x0807
  | Scheme_rsa_pss_rsae_sha256 -> 0x0804
  | Scheme_rsa_pss_rsae_sha384 -> 0x0805
  | Scheme_rsa_pss_rsae_sha512 -> 0x0806
  | Scheme_rsa_pkcs1_sha256 -> 0x0401
  | Scheme_rsa_pkcs1_sha384 -> 0x0501
  | Scheme_rsa_pkcs1_sha512 -> 0x0601

let signature_scheme_of_id = function
  | 0x0403 -> Some Scheme_ecdsa_secp256r1_sha256
  | 0x0503 -> Some Scheme_ecdsa_secp384r1_sha384
  | 0x0603 -> Some Scheme_ecdsa_secp521r1_sha512
  | 0x0807 -> Some Scheme_ed25519
  | 0x0804 -> Some Scheme_rsa_pss_rsae_sha256
  | 0x0805 -> Some Scheme_rsa_pss_rsae_sha384
  | 0x0806 -> Some Scheme_rsa_pss_rsae_sha512
  | 0x0401 -> Some Scheme_rsa_pkcs1_sha256
  | 0x0501 -> Some Scheme_rsa_pkcs1_sha384
  | 0x0601 -> Some Scheme_rsa_pkcs1_sha512
  | _ -> None

(* Schemes this cli body can verify; P-521 stays classified
   (provider track) exactly as round-11/12 recorded, and the
   legacy PKCS#1 schemes are TLS 1.2-only in rustls. *)
let signature_scheme_verifiable_here = function
  | Scheme_ecdsa_secp521r1_sha512 -> false
  | _ -> true

let certificate_verify_context ~is_server =
  String.make 64 ' '
  ^ (if is_server then "TLS 1.3, server CertificateVerify"
     else "TLS 1.3, client CertificateVerify")
  ^ "\x00"

let verify_certificate_verify scheme ~spki_der ~is_server
    ~transcript_hash ~signature =
  let signed = certificate_verify_context ~is_server ^ transcript_hash in
  match (scheme, parse_spki spki_der) with
  | Scheme_ecdsa_secp256r1_sha256, Some (Spki_ec (curve, point))
    when curve.E.ec_name = "secp256r1" -> (
      match E.ecdsa_parse_der_signature signature with
      | Some (r, s) ->
          E.ecdsa_verify curve ~public_key:point
            ~digest:(P.Sha256.digest signed) ~r ~s
      | None -> false)
  | Scheme_ecdsa_secp384r1_sha384, Some (Spki_ec (curve, point))
    when curve.E.ec_name = "secp384r1" -> (
      match E.ecdsa_parse_der_signature signature with
      | Some (r, s) ->
          E.ecdsa_verify curve ~public_key:point
            ~digest:(C.Sha512.digest384 signed) ~r ~s
      | None -> false)
  | Scheme_ed25519, Some (Spki_ed25519 public_key) ->
      E.ed25519_verify ~public_key ~message:signed ~signature
  | Scheme_rsa_pss_rsae_sha256, Some (Spki_rsa rsa) ->
      rsa_pss_verify "sha256" rsa ~digest:(P.Sha256.digest signed)
        ~signature
  | Scheme_rsa_pss_rsae_sha384, Some (Spki_rsa rsa) ->
      rsa_pss_verify "sha384" rsa ~digest:(C.Sha512.digest384 signed)
        ~signature
  | Scheme_rsa_pss_rsae_sha512, Some (Spki_rsa rsa) ->
      rsa_pss_verify "sha512" rsa ~digest:(C.Sha512.digest signed)
        ~signature
  | Scheme_rsa_pkcs1_sha256, Some (Spki_rsa rsa) ->
      P.rsa_verify_digest_sha256 rsa (P.Sha256.digest signed) signature
  | Scheme_rsa_pkcs1_sha384, Some (Spki_rsa rsa) ->
      rsa_pkcs1_verify "sha384" rsa ~digest:(C.Sha512.digest384 signed)
        ~signature
  | Scheme_rsa_pkcs1_sha512, Some (Spki_rsa rsa) ->
      rsa_pkcs1_verify "sha512" rsa ~digest:(C.Sha512.digest signed)
        ~signature
  | _ -> false

(* ================================================================ *)
(* 7. Published-vector goldens (hand-derived, not crate-captured)   *)
(* ================================================================ *)

type crypto_golden = {
  cg_case : string;
  cg_expected_hex : string;
  cg_actual_hex : string;
}

let hex s = P.hex_of_bytes s
let unhex s = Option.value (P.bytes_of_hex s) ~default:""

let crypto_goldens () =
  let aes128_ct, aes128_tag =
    C.aes_gcm_seal ~key:(String.make 16 '\x00')
      ~nonce:(String.make 12 '\x00') ~aad:"" ""
  in
  let chacha_ct, chacha_tag =
    C.chacha20_poly1305_seal
      ~key:
        (unhex
           "808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
      ~nonce:(unhex "070000004041424344454647")
      ~aad:(unhex "50515253c0c1c2c3c4c5c6c7")
      "Ladies and Gentlemen of the class of '99: If I could offer you \
       only one tip for the future, sunscreen would be it."
  in
  let x25519_shared =
    E.x25519
      ~scalar:
        (unhex
           "77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a")
      ~u_coordinate:
        (unhex
           "de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f")
  in
  [
    {
      cg_case = "sha512 abc (FIPS 180-4)";
      cg_expected_hex =
        "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee6";
      cg_actual_hex =
        String.sub (hex (C.Sha512.digest "abc")) 0 56;
    };
    {
      cg_case = "sha384 abc (FIPS 180-4)";
      cg_expected_hex =
        "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7";
      cg_actual_hex = hex (C.Sha512.digest384 "abc");
    };
    {
      cg_case = "aes128 block zero (FIPS 197)";
      cg_expected_hex = "66e94bd4ef8a2c3b884cfa59ca342b2e";
      cg_actual_hex =
        hex
          (C.aes_encrypt_block ~key:(String.make 16 '\x00')
             (String.make 16 '\x00'));
    };
    {
      cg_case = "aes256 block zero (FIPS 197)";
      cg_expected_hex = "dc95c078a2408989ad48a21492842087";
      cg_actual_hex =
        hex
          (C.aes_encrypt_block ~key:(String.make 32 '\x00')
             (String.make 16 '\x00'));
    };
    {
      cg_case = "aes128-gcm empty tag (SP 800-38D)";
      cg_expected_hex = "58e2fccefa7e3061367f1d57a4e7455a";
      cg_actual_hex = hex (aes128_ct ^ aes128_tag);
    };
    {
      cg_case = "chacha20-poly1305 tag (RFC 8439 A.5)";
      cg_expected_hex = "1ae10b594f09e26a7e902ecbd0600691";
      cg_actual_hex = hex chacha_tag;
    };
    {
      cg_case = "chacha20-poly1305 ciphertext head (RFC 8439 A.5)";
      cg_expected_hex = "d31a8d34648e60db7b86afbc53ef7ec2";
      cg_actual_hex = String.sub (hex chacha_ct) 0 32;
    };
    {
      cg_case = "x25519 shared secret (RFC 7748 6.1)";
      cg_expected_hex =
        "4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742";
      cg_actual_hex =
        (match x25519_shared with Some s -> hex s | None -> "");
    };
    {
      cg_case = "ed25519 verify empty message (RFC 8032 TEST 1)";
      cg_expected_hex = "01";
      cg_actual_hex =
        (if
           E.ed25519_verify
             ~public_key:
               (unhex
                  "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a")
             ~message:""
             ~signature:
               (unhex
                  "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b")
         then "01"
         else "00");
    };
    {
      cg_case = "hkdf sha256 agrees with round13 expand-label";
      cg_expected_hex =
        hex
          (Exec_backend.hkdf_expand_label ~secret:(String.make 32 '\x01')
             ~label:"key" ~context:"" ~length:16);
      cg_actual_hex =
        hex
          (C.hkdf_expand_label C.hash_sha256
             ~secret:(String.make 32 '\x01') ~label:"key" ~context:""
             ~length:16);
    };
  ]

let crypto_goldens_check () =
  List.map
    (fun g -> (g.cg_case, g.cg_expected_hex = g.cg_actual_hex))
    (crypto_goldens ())
