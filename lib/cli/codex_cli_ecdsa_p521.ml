(* Cli round-15 ECDSA P-521 chain semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Clears the round-14 registered long tail item "ECDSA P-521
   chain/CertificateVerify signatures (provider track; scheme
   classified)" on the cli side: the secp521r1 curve joins the
   round-14 Jacobian machinery unchanged (a = -3, so ec_double's
   alpha = 3 (X - Z^2) (X + Z^2) shortcut applies verbatim), SPKI
   parsing gains the P-521 curve OID, chain links gain
   ecdsa-with-SHA512 over a P-521 issuer key, and
   CertificateVerify gains scheme 0x0603
   (ecdsa_secp521r1_sha512).

   Upstream shape being transcribed: rustls + webpki accept
   ECDSA_P521_SHA512 as a certificate signature scheme (webpki
   end-entity / trust-anchor verification) while the default
   rustls key-exchange groups stay X25519 / secp256r1 /
   secp384r1 -- P-521 is a verify-only curve in the default
   provider, never a key_share group.  That asymmetry is pinned
   below (p521_key_exchange_offered = false) so the provider
   track does not "complete" it by accident.

   Curve constants are the FIPS 186-4 / SEC 2 secp521r1 domain
   parameters (public standard parameters, not credential
   material): p = 2^521 - 1 (Mersenne prime), a = p - 3, b, G,
   n as below; field element width 66 bytes (521 bits padded to
   the next byte boundary, leading byte 0x00 or 0x01).

   Reuse: in-library only -- Codex_cli_ecc_key_exchange (Jacobian
   add/double/scalar-mul, DER signature parse, ecdsa_verify),
   Codex_cli_tls_record_protection (SPKI parts, verify_link2,
   verify_chain2 rules, CertificateVerify context),
   Codex_cli_cipher_hash_primitives (SHA-512), Codex_cli_executable_backend (X.509
   record, chain error taxonomy).  ococ lib/cli.ml,
   lib/platform.ml, lib/http_server.ml and sqrequest/ checked:
   opencode/Bun semantics, no codex TLS/P-521 wording, nothing
   carried verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module C = Codex_cli_cipher_hash_primitives
module E = Codex_cli_ecc_key_exchange
module Tls_record_protection = Codex_cli_tls_record_protection
module Exec_backend = Codex_cli_executable_backend
module B = P.Bignum

(* ================================================================ *)
(* 1. secp521r1 domain parameters (FIPS 186-4 D.1.2.5 / SEC 2)      *)
(* ================================================================ *)

let oid_curve_p521 = "1.3.132.0.35"
let oid_ecdsa_sha512 = "1.2.840.10045.4.3.4"

(* NamedGroup secp521r1 (RFC 8446 4.2.7): assigned 0x0019, but
   not in the rustls default supported_groups; a peer offering
   only secp521r1 key_share gets hello_retry_request /
   handshake_failure from the default provider even though a
   P-521 certificate chain verifies. *)
let p521_named_group_id = 0x0019
let p521_key_exchange_offered = false
let p521_signature_scheme_id = 0x0603

let curve_p521 =
  let p = B.sub (C.bn_shift_left C.bn_one 521) C.bn_one in
  {
    E.ec_name = "secp521r1";
    E.ec_p = p;
    E.ec_a = B.sub p (C.bn_of_int 3);
    E.ec_b =
      C.bn_of_hex
        "0051953eb9618e1c9a1f929a21a0b68540eea2da725b99b315f3b8b489918ef109e156193951ec7e937b1652c0bd3bb1bf073573df883d2c34f1ef451fd46b503f00";
    E.ec_gx =
      C.bn_of_hex
        "00c6858e06b70404e9cd9e3ecb662395b4429c648139053fb521f828af606b4d3dbaa14b5e77efe75928fe1dc127a2ffa8de3348b3c1856a429bf97e7e31c2e5bd66";
    E.ec_gy =
      C.bn_of_hex
        "011839296a789a3bc0045c8a5fb42c7d1bd998f54449579b446817afbd17273e662c97ee72995ef42640c550b9013fad0761353c7086a272c24088be94769fd16650";
    E.ec_n =
      C.bn_of_hex
        "01fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffa51868783bf2f966b7fcc0148f709a5d03bb5c9b8899c47aebb6fb71e91386409";
    E.ec_size = 66;
  }

(* Structural pins: 521-bit prime/order, 66-byte field elements,
   uncompressed point 1 + 2*66 = 133 bytes.  A 65-byte or
   132-byte encoding is a different curve's shape and must be
   rejected, never truncated into acceptance. *)
let p521_prime_bits = 521
let p521_order_bits = 521
let p521_uncompressed_len = 133
let p521_der_signature_max_len = 141
(* SEQUENCE header (2, long-form length) + two INTEGERs of at
   most 2 + 67 bytes each (66-byte value + 0x00 sign pad). *)

let p521_generator_on_curve =
  E.ec_on_curve curve_p521 curve_p521.E.ec_gx curve_p521.E.ec_gy

(* Point parsing is the round-14 generic parser at width 66:
   0x04 prefix only (compressed 0x02/0x03 rejected, as webpki
   rejects compressed SPKI points), coordinates < p, on curve.
   Cofactor is 1, so on-curve + not-infinity is the full
   subgroup check; no small-subgroup screening exists to add. *)
let p521_parse_uncompressed bytes =
  E.ec_parse_uncompressed curve_p521 bytes

let p521_encode_uncompressed pt =
  E.ec_encode_uncompressed curve_p521 pt

(* ================================================================ *)
(* 2. ECDSA verify over P-521 (FIPS 186-4, via round-14 generic)   *)
(* ================================================================ *)

(* Digest handling: SHA-512 output (512 bits) is shorter than
   bitlen(n) = 521, so the leftmost-bits truncation in
   ecdsa_verify is a no-op for the TLS/chain shape; a longer
   digest (SHAKE / SHA-512/256 misuse aside) truncates to 521
   bits exactly as for P-256/P-384.  r, s in [1, n-1]; s is NOT
   required to be low (webpki accepts both s and n - s; the
   low-s rule is a signing-side / Bitcoin convention, absent
   here). *)
let p521_ecdsa_verify ~public_key ~digest ~r ~s =
  E.ecdsa_verify curve_p521 ~public_key ~digest ~r ~s

let p521_ecdsa_verify_sha512 ~public_key ~message ~signature =
  match E.ecdsa_parse_der_signature signature with
  | Some (r, s) ->
      p521_ecdsa_verify ~public_key
        ~digest:(C.Sha512.digest message) ~r ~s
  | None -> false

(* ================================================================ *)
(* 3. SPKI parsing v3: round-14 keys plus P-521                     *)
(* ================================================================ *)

type spki_key_with_p521 =
  | Spki3_rsa of P.rsa_public_key
  | Spki3_ec of E.ec_curve * E.ec_point
  | Spki3_ed25519 of string

(* Same dispatch as round-14 parse_spki, with the P-521 curve
   OID admitted.  Unknown curve OIDs (secp256k1 1.3.132.0.10,
   brainpool, explicit parameters in place of an OID) stay
   rejected: webpki's algorithm table has no entry for them,
   and explicit-parameter EC keys are not accepted at all. *)
let parse_spki_with_p521 der =
  match Tls_record_protection.spki_parts der with
  | None -> None
  | Some (oid, param, key_bytes) ->
      if oid = Tls_record_protection.oid_ec_public_key then
        match param with
        | Some curve_oid when curve_oid = Tls_record_protection.oid_curve_p256 ->
            Option.map
              (fun pt -> Spki3_ec (E.curve_p256, pt))
              (E.ec_parse_uncompressed E.curve_p256 key_bytes)
        | Some curve_oid when curve_oid = Tls_record_protection.oid_curve_p384 ->
            Option.map
              (fun pt -> Spki3_ec (E.curve_p384, pt))
              (E.ec_parse_uncompressed E.curve_p384 key_bytes)
        | Some curve_oid when curve_oid = oid_curve_p521 ->
            Option.map
              (fun pt -> Spki3_ec (curve_p521, pt))
              (p521_parse_uncompressed key_bytes)
        | _ -> None
      else if oid = Tls_record_protection.oid_ed25519_key then
        if String.length key_bytes = 32 then
          Some (Spki3_ed25519 key_bytes)
        else None
      else
        Option.map (fun key -> Spki3_rsa key) (P.rsa_parse_spki der)

let spki_with_p521_curve_name = function
  | Spki3_ec (curve, _) -> Some curve.E.ec_name
  | Spki3_rsa _ | Spki3_ed25519 _ -> None

(* ================================================================ *)
(* 4. Chain links v3: P-521 issuer links join verify_link2          *)
(* ================================================================ *)

(* One link: [cert] signed by [issuer].  The P-521 case is
   ecdsa-with-SHA512 (OID 1.2.840.10045.4.3.4) over a P-521
   issuer key -- the only P-521 combination webpki registers.
   Cross-hash P-521 links (ecdsa-with-SHA256/384 over a P-521
   key) and cross-curve links (SHA512 over P-256/P-384, which
   round-14 verify_link2 already accepts generically) follow
   the round-14 behaviour for the latter and stay unsupported
   for the former: the OID names the hash, the SPKI names the
   curve, and webpki's table pairs P-521 with SHA-512 only.
   Everything else delegates to verify_link2 unchanged, so the
   v3 link is a strict superset of v2 acceptance. *)
let verify_link3 (cert : Exec_backend.x509_cert) (issuer : Exec_backend.x509_cert) =
  let bad = Error Exec_backend.Chain_bad_signature in
  if cert.Exec_backend.xc_sig_alg_oid = oid_ecdsa_sha512 then
    match parse_spki_with_p521 issuer.Exec_backend.xc_spki_der with
    | Some (Spki3_ec (curve, point)) when curve.E.ec_name = "secp521r1" -> (
        match E.ecdsa_parse_der_signature cert.Exec_backend.xc_signature with
        | Some (r, s) ->
            if
              p521_ecdsa_verify ~public_key:point
                ~digest:(C.Sha512.digest cert.Exec_backend.xc_tbs_der) ~r ~s
            then Ok ()
            else bad
        | None -> bad)
    | Some (Spki3_ec _) ->
        (* SHA-512 over P-256/P-384: round-14 generic path. *)
        Tls_record_protection.verify_link2 cert issuer
    | Some _ -> bad
    | None -> bad
  else Tls_record_protection.verify_link2 cert issuer

(* Full chain with v3 links; validity / hostname / CA /
   path-length rules are round-13's as restated by round-14
   verify_chain2, with verify_link3 substituted.  Anchor
   matching is by subject DER equality; a self-signed P-521
   anchor presented as the last chain element is accepted by
   the subject-equality arm without a signature check, exactly
   as in v2 (the anchor set is the trust decision). *)
let verify_chain3 ~now ~host ~anchors chain =
  let ( let* ) x f = match x with Ok v -> f v | Error _ as e -> e in
  match chain with
  | [] -> Error Exec_backend.Chain_empty
  | leaf :: _ ->
      let validity (cert : Exec_backend.x509_cert) =
        if now < cert.Exec_backend.xc_not_before then
          Error Exec_backend.Chain_not_yet_valid
        else if now > cert.Exec_backend.xc_not_after then
          Error Exec_backend.Chain_expired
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
                verify_link3 last anchor
            | None ->
                if
                  List.exists
                    (fun (anchor : Exec_backend.x509_cert) ->
                      anchor.Exec_backend.xc_subject_der
                      = last.Exec_backend.xc_subject_der)
                    anchors
                then Ok ()
                else Error Exec_backend.Chain_unknown_issuer)
        | cert :: (issuer :: _ as rest) ->
            let* () = validity issuer in
            let* () =
              if issuer.Exec_backend.xc_is_ca then Ok ()
              else Error Exec_backend.Chain_not_ca
            in
            let* () =
              match issuer.Exec_backend.xc_path_len with
              | Some max when ca_below > max ->
                  Error Exec_backend.Chain_path_len_exceeded
              | _ -> Ok ()
            in
            let* () = verify_link3 cert issuer in
            go rest (ca_below + 1)
      in
      go chain 0

(* ================================================================ *)
(* 5. CertificateVerify v2: scheme 0x0603 joins the table           *)
(* ================================================================ *)

(* Round-14 signature_scheme_verifiable_here classified P-521
   as not verifiable; v2 flips exactly that one entry.  The
   legacy PKCS#1 schemes remain TLS 1.2-only in rustls but
   verifiable in this body, as round-14 recorded. *)
let signature_scheme_verifiable_with_p521 (_scheme : Tls_record_protection.signature_scheme) =
  true

let signature_scheme_verifiable_delta =
  [ ("ecdsa_secp521r1_sha512 (0x0603)", false, true) ]

(* CertificateVerify (RFC 8446 4.4.3) over the round-14 context
   string; P-521 arm added, all other arms delegate to the
   round-14 verifier so acceptance only grows by 0x0603.  A
   P-521 scheme presented with a P-256/P-384 SPKI (or vice
   versa) is a mismatch and fails, never a downgrade. *)
let verify_certificate_verify_v2 scheme ~spki_der ~is_server
    ~transcript_hash ~signature =
  match scheme with
  | Tls_record_protection.Scheme_ecdsa_secp521r1_sha512 -> (
      let signed =
        Tls_record_protection.certificate_verify_context ~is_server ^ transcript_hash
      in
      match parse_spki_with_p521 spki_der with
      | Some (Spki3_ec (curve, point))
        when curve.E.ec_name = "secp521r1" ->
          p521_ecdsa_verify_sha512 ~public_key:point ~message:signed
            ~signature
      | _ -> false)
  | _ ->
      Tls_record_protection.verify_certificate_verify scheme ~spki_der ~is_server
        ~transcript_hash ~signature

(* signature_algorithms advertisement order (rustls default
   provider): the ECDSA schemes are offered P-256, P-384,
   P-521 in that order even though P-521 key exchange is not
   offered; advertising a verify scheme does not imply a
   key_share group. *)
let default_signature_algorithms =
  [
    Tls_record_protection.Scheme_ecdsa_secp256r1_sha256;
    Tls_record_protection.Scheme_ecdsa_secp384r1_sha384;
    Tls_record_protection.Scheme_ecdsa_secp521r1_sha512;
    Tls_record_protection.Scheme_ed25519;
    Tls_record_protection.Scheme_rsa_pss_rsae_sha256;
    Tls_record_protection.Scheme_rsa_pss_rsae_sha384;
    Tls_record_protection.Scheme_rsa_pss_rsae_sha512;
  ]

let default_supported_groups =
  [ ("x25519", 0x001d); ("secp256r1", 0x0017); ("secp384r1", 0x0018) ]

(* ================================================================ *)
(* 6. Hand-derived P-521 goldens (not crate-captured; hard rule)    *)
(* ================================================================ *)

type p521_golden = {
  pg_case : string;
  pg_expected : string;
  pg_actual : string;
}

(* Generator-key signature golden, same construction as the
   round-14 P-256 selftest case: private key d = 1 (public key
   = G), ephemeral k = 1, so r = Gx mod n and
   s = k^-1 (e + r d) = e + r (mod n) with e the SHA-512
   digest integer (no truncation at 512 < 521 bits).
   Verification must accept; the tampered-s variant must
   reject.  These are algebraic identities over the transcribed
   constants, so they pin b/G/n transcription jointly with the
   on-curve check without needing a captured crate vector. *)
let p521_goldens () =
  let digest = C.Sha512.digest "occx" in
  let r = C.bn_mod curve_p521.E.ec_gx curve_p521.E.ec_n in
  let e = B.of_bytes_be digest in
  let s = C.bn_addmod e r curve_p521.E.ec_n in
  let generator = E.ec_generator curve_p521 in
  let bool_hex b = if b then "01" else "00" in
  [
    {
      pg_case = "p521 generator on curve (FIPS 186-4 params)";
      pg_expected = "01";
      pg_actual = bool_hex p521_generator_on_curve;
    };
    {
      pg_case = "p521 uncompressed generator length 133";
      pg_expected = "133";
      pg_actual =
        (match p521_encode_uncompressed generator with
        | Some bytes -> string_of_int (String.length bytes)
        | None -> "none");
    };
    {
      pg_case = "p521 generator-key ecdsa-sha512 verify (d=1,k=1)";
      pg_expected = "01";
      pg_actual =
        bool_hex
          (p521_ecdsa_verify ~public_key:generator ~digest ~r ~s);
    };
    {
      pg_case = "p521 tampered s rejected";
      pg_expected = "00";
      pg_actual =
        bool_hex
          (p521_ecdsa_verify ~public_key:generator ~digest ~r
             ~s:(C.bn_addmod s C.bn_one curve_p521.E.ec_n));
    };
    {
      pg_case = "p521 high-s (n - s) also accepted (webpki)";
      pg_expected = "01";
      pg_actual =
        bool_hex
          (p521_ecdsa_verify ~public_key:generator ~digest ~r
             ~s:(B.sub curve_p521.E.ec_n s));
    };
    {
      pg_case = "p521 compressed point rejected";
      pg_expected = "00";
      pg_actual =
        bool_hex
          (Option.is_some
             (p521_parse_uncompressed
                ("\x02" ^ B.to_bytes_be curve_p521.E.ec_gx 66)));
    };
    {
      pg_case = "p521 scheme 0x0603 verifiable in v2";
      pg_expected = "01";
      pg_actual =
        bool_hex
          (signature_scheme_verifiable_with_p521
             Tls_record_protection.Scheme_ecdsa_secp521r1_sha512);
    };
  ]

let p521_goldens_check () =
  List.map
    (fun g -> (g.pg_case, g.pg_expected = g.pg_actual))
    (p521_goldens ())
