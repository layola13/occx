(* Cli round-13 semantics, sections 7-9: TLS record layer +
   handshake framing, X.509 parse + chain verification, and
   HMAC/HKDF/TLS 1.3 key-schedule labels (live execution
   backend).  Split verbatim from codex_cli_executable_backend.ml
   (2026-12-23, 2000-line file rule); see that facade for the
   full upstream provenance (baseline 52baeae) and reuse note.
   The small helper prelude below is the original module's,
   repeated so this submodule is self-contained.  No semantic
   change. *)

module P = Codex_cli_codec_hash_primitives

let starts_with = P.starts_with
let lowercase = String.lowercase_ascii

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else begin
    let rec go i =
      if i + m > n then false
      else if String.sub haystack i m = needle then true
      else go (i + 1)
    in
    go 0
  end

let ( let* ) x f = match x with Ok v -> f v | Error _ as e -> e

(* ================================================================ *)
(* 7. Live backend: TLS record layer + handshake framing            *)
(* ================================================================ *)

(* RFC 8446 record layer as rustls implements it: 5-byte header
   (type, legacy version 0x0303 for TLS 1.3 / 0x0301 for the
   initial ClientHello record, u16 length), plaintext fragment
   cap 2^14, ciphertext cap 2^14+2048, empty application-data
   records tolerated, unknown content types and oversize lengths
   are fatal alerts.  Cipher protection stays provider-track;
   this is the framing/classification the cli backend owns. *)
type tls_content_type =
  | Ct_change_cipher_spec
  | Ct_alert
  | Ct_handshake
  | Ct_application_data
  | Ct_unknown of int

let tls_content_type_of_byte = function
  | 20 -> Ct_change_cipher_spec
  | 21 -> Ct_alert
  | 22 -> Ct_handshake
  | 23 -> Ct_application_data
  | n -> Ct_unknown n

let tls_content_type_byte = function
  | Ct_change_cipher_spec -> 20
  | Ct_alert -> 21
  | Ct_handshake -> 22
  | Ct_application_data -> 23
  | Ct_unknown n -> n

let tls_max_plaintext_fragment = 16384
let tls_max_ciphertext_fragment = 16384 + 2048
let tls_record_header_len = 5

type tls_record = {
  tr_type : tls_content_type;
  tr_legacy_version : int;
  tr_payload : string;
}

type tls_record_error =
  | Rec_truncated_header of int (* bytes available *)
  | Rec_truncated_payload of int * int (* wanted, available *)
  | Rec_oversize of int
  | Rec_unknown_type of int
  | Rec_bad_legacy_version of int

let tls_record_error_alert = function
  | Rec_oversize _ -> Some 22 (* record_overflow *)
  | Rec_unknown_type _ | Rec_bad_legacy_version _ -> Some 10 (* unexpected_message *)
  | Rec_truncated_header _ | Rec_truncated_payload _ -> None

let tls_record_encode ?(legacy_version = 0x0303) record_type payload =
  if String.length payload > tls_max_ciphertext_fragment then
    Error (Rec_oversize (String.length payload))
  else
    let header = Bytes.create tls_record_header_len in
    Bytes.set header 0 (Char.chr (tls_content_type_byte record_type));
    Bytes.set header 1 (Char.chr ((legacy_version lsr 8) land 0xff));
    Bytes.set header 2 (Char.chr (legacy_version land 0xff));
    Bytes.set header 3 (Char.chr ((String.length payload lsr 8) land 0xff));
    Bytes.set header 4 (Char.chr (String.length payload land 0xff));
    Ok (Bytes.to_string header ^ payload)

let tls_record_decode data =
  let n = String.length data in
  if n < tls_record_header_len then Error (Rec_truncated_header n)
  else
    let type_byte = Char.code data.[0] in
    let version = (Char.code data.[1] lsl 8) lor Char.code data.[2] in
    let len = (Char.code data.[3] lsl 8) lor Char.code data.[4] in
    if len > tls_max_ciphertext_fragment then Error (Rec_oversize len)
    else if version <> 0x0303 && version <> 0x0301 then
      Error (Rec_bad_legacy_version version)
    else
      match tls_content_type_of_byte type_byte with
      | Ct_unknown _ -> Error (Rec_unknown_type type_byte)
      | record_type ->
          if n < tls_record_header_len + len then
            Error (Rec_truncated_payload (len, n - tls_record_header_len))
          else
            Ok
              ( {
                  tr_type = record_type;
                  tr_legacy_version = version;
                  tr_payload = String.sub data tls_record_header_len len;
                },
                String.sub data (tls_record_header_len + len)
                  (n - tls_record_header_len - len) )

(* Fragment application data at the 2^14 plaintext cap; an empty
   input still emits one empty record only when the caller asks
   (rustls suppresses empty app-data writes by default). *)
let tls_fragment_plaintext ?(emit_empty = false) data =
  let n = String.length data in
  if n = 0 then if emit_empty then [ "" ] else []
  else
    let rec go off acc =
      if off >= n then List.rev acc
      else
        let take = min tls_max_plaintext_fragment (n - off) in
        go (off + take) (String.sub data off take :: acc)
    in
    go 0 []

(* Alert decode: level (1 warning, 2 fatal) + description; the
   description table is RFC 8446 section 6 plus the TLS 1.2
   leftovers rustls still names. *)
type tls_alert = { ta_level : int; ta_description : int; ta_name : string }

let tls_alert_name = function
  | 0 -> "close_notify"
  | 10 -> "unexpected_message"
  | 20 -> "bad_record_mac"
  | 21 -> "decryption_failed"
  | 22 -> "record_overflow"
  | 30 -> "decompression_failure"
  | 40 -> "handshake_failure"
  | 42 -> "bad_certificate"
  | 43 -> "unsupported_certificate"
  | 44 -> "certificate_revoked"
  | 45 -> "certificate_expired"
  | 46 -> "certificate_unknown"
  | 47 -> "illegal_parameter"
  | 48 -> "unknown_ca"
  | 49 -> "access_denied"
  | 50 -> "decode_error"
  | 51 -> "decrypt_error"
  | 70 -> "protocol_version"
  | 71 -> "insufficient_security"
  | 80 -> "internal_error"
  | 86 -> "inappropriate_fallback"
  | 90 -> "user_canceled"
  | 109 -> "missing_extension"
  | 110 -> "unsupported_extension"
  | 111 -> "certificate_unobtainable"
  | 112 -> "unrecognized_name"
  | 113 -> "bad_certificate_status_response"
  | 114 -> "bad_certificate_hash_value"
  | 115 -> "unknown_psk_identity"
  | 116 -> "certificate_required"
  | 120 -> "no_application_protocol"
  | n -> Printf.sprintf "unknown_alert_%d" n

let tls_alert_decode payload =
  if String.length payload <> 2 then None
  else
    let level = Char.code payload.[0] in
    let description = Char.code payload.[1] in
    Some { ta_level = level; ta_description = description; ta_name = tls_alert_name description }

let tls_alert_is_fatal alert = alert.ta_level = 2 || alert.ta_description <> 0
let tls_close_notify = "\x01\x00"

(* Handshake framing: type byte + u24 length.  Messages may span
   records and several may share one record; the reassembler is
   the state machine rustls' handshake joiner implements. *)
type tls_handshake_type =
  | Hs_client_hello
  | Hs_server_hello
  | Hs_new_session_ticket
  | Hs_end_of_early_data
  | Hs_encrypted_extensions
  | Hs_certificate
  | Hs_certificate_request
  | Hs_certificate_verify
  | Hs_finished
  | Hs_key_update
  | Hs_message_hash
  | Hs_unknown of int

let tls_handshake_type_of_byte = function
  | 1 -> Hs_client_hello
  | 2 -> Hs_server_hello
  | 4 -> Hs_new_session_ticket
  | 5 -> Hs_end_of_early_data
  | 8 -> Hs_encrypted_extensions
  | 11 -> Hs_certificate
  | 13 -> Hs_certificate_request
  | 15 -> Hs_certificate_verify
  | 20 -> Hs_finished
  | 24 -> Hs_key_update
  | 254 -> Hs_message_hash
  | n -> Hs_unknown n

let tls_handshake_type_byte = function
  | Hs_client_hello -> 1
  | Hs_server_hello -> 2
  | Hs_new_session_ticket -> 4
  | Hs_end_of_early_data -> 5
  | Hs_encrypted_extensions -> 8
  | Hs_certificate -> 11
  | Hs_certificate_request -> 13
  | Hs_certificate_verify -> 15
  | Hs_finished -> 20
  | Hs_key_update -> 24
  | Hs_message_hash -> 254
  | Hs_unknown n -> n

let tls_handshake_encode hs_type body =
  let len = String.length body in
  let header = Bytes.create 4 in
  Bytes.set header 0 (Char.chr (tls_handshake_type_byte hs_type));
  Bytes.set header 1 (Char.chr ((len lsr 16) land 0xff));
  Bytes.set header 2 (Char.chr ((len lsr 8) land 0xff));
  Bytes.set header 3 (Char.chr (len land 0xff));
  Bytes.to_string header ^ body

type tls_handshake_message = { th_type : tls_handshake_type; th_body : string; th_wire : string }

type hs_reassembler = { mutable hs_buf : string }

let hs_reassembler_create () = { hs_buf = "" }

let hs_reassembler_feed state chunk =
  state.hs_buf <- state.hs_buf ^ chunk;
  let messages = ref [] in
  let rec drain () =
    let buf = state.hs_buf in
    if String.length buf < 4 then ()
    else
      let len =
        (Char.code buf.[1] lsl 16) lor (Char.code buf.[2] lsl 8)
        lor Char.code buf.[3]
      in
      if String.length buf < 4 + len then ()
      else begin
        let wire = String.sub buf 0 (4 + len) in
        messages :=
          {
            th_type = tls_handshake_type_of_byte (Char.code buf.[0]);
            th_body = String.sub buf 4 len;
            th_wire = wire;
          }
          :: !messages;
        state.hs_buf <-
          String.sub buf (4 + len) (String.length buf - 4 - len);
        drain ()
      end
  in
  drain ();
  List.rev !messages

(* ClientHello construction (rustls client shape): legacy version
   0x0303, 32-byte random, legacy session id (32 random bytes in
   TLS 1.3 middlebox-compat mode, empty otherwise), cipher suites,
   null compression, extensions in rustls order: server_name,
   supported_groups, signature_algorithms, ALPN, supported_versions,
   key_share, psk_key_exchange_modes.  Key material itself is
   provider-supplied bytes. *)
let u16be n =
  String.make 1 (Char.chr ((n lsr 8) land 0xff))
  ^ String.make 1 (Char.chr (n land 0xff))

let vec8 s = String.make 1 (Char.chr (String.length s)) ^ s
let vec16 s = u16be (String.length s) ^ s

let tls_ext_server_name host =
  if host = "" then ""
  else
    let entry = "\x00" ^ vec16 host in
    u16be 0 ^ vec16 (vec16 entry)

let tls_ext_alpn protocols =
  if protocols = [] then ""
  else
    let list = String.concat "" (List.map vec8 protocols) in
    u16be 16 ^ vec16 (vec16 list)

let tls_ext_supported_versions versions =
  let list = String.concat "" (List.map u16be versions) in
  u16be 43 ^ vec16 (vec8 list)

let tls_ext_supported_groups groups =
  let list = String.concat "" (List.map u16be groups) in
  u16be 10 ^ vec16 (vec16 list)

let tls_ext_signature_algorithms schemes =
  let list = String.concat "" (List.map u16be schemes) in
  u16be 13 ^ vec16 (vec16 list)

let tls_ext_key_share shares =
  let list =
    String.concat ""
      (List.map (fun (group, key) -> u16be group ^ vec16 key) shares)
  in
  u16be 51 ^ vec16 (vec16 list)

let tls_ext_psk_modes modes =
  let list = String.concat "" (List.map (fun m -> String.make 1 (Char.chr m)) modes) in
  u16be 45 ^ vec16 (vec8 list)

type client_hello_inputs = {
  ch_random : string;
  ch_session_id : string;
  ch_cipher_suites : int list;
  ch_server_name : string;
  ch_alpn : string list;
  ch_supported_versions : int list;
  ch_groups : int list;
  ch_signature_schemes : int list;
  ch_key_shares : (int * string) list;
}

let tls13_cipher_suites = [ 0x1301; 0x1302; 0x1303 ]
let tls12_cipher_suites_rustls = [ 0xc02b; 0xc02f; 0xcca9; 0xcca8; 0xc02c; 0xc030 ]

let client_hello_body inputs =
  let extensions =
    tls_ext_server_name inputs.ch_server_name
    ^ tls_ext_supported_groups inputs.ch_groups
    ^ tls_ext_signature_algorithms inputs.ch_signature_schemes
    ^ tls_ext_alpn inputs.ch_alpn
    ^ tls_ext_supported_versions inputs.ch_supported_versions
    ^ tls_ext_key_share inputs.ch_key_shares
    ^ tls_ext_psk_modes [ 1 ]
  in
  u16be 0x0303 ^ inputs.ch_random ^ vec8 inputs.ch_session_id
  ^ vec16 (String.concat "" (List.map u16be inputs.ch_cipher_suites))
  ^ vec8 "\x00" ^ vec16 extensions

(* ServerHello parse: legacy version, random (HelloRetryRequest
   magic random recognised), session id echo, cipher suite,
   compression, extensions; supported_versions / key_share /
   ALPN extracted. *)
let hello_retry_request_random =
  "\xcf\x21\xad\x74\xe5\x9a\x61\x11\xbe\x1d\x8c\x02\x1e\x65\xb8\x91\
   \xc2\xa2\x11\x16\x7a\xbb\x8c\x5e\x07\x9e\x09\xe2\xc8\xa8\x33\x9c"

type server_hello = {
  sh_is_retry : bool;
  sh_cipher_suite : int;
  sh_session_id_echo : string;
  sh_supported_version : int option;
  sh_key_share_group : int option;
  sh_alpn : string option;
}

let read_u16 s off =
  if off + 2 > String.length s then None
  else Some ((Char.code s.[off] lsl 8) lor Char.code s.[off + 1])

let parse_extensions data =
  let rec go off acc =
    if off = String.length data then Some (List.rev acc)
    else
      match (read_u16 data off, read_u16 data (off + 2)) with
      | Some ext_type, Some len ->
          if off + 4 + len > String.length data then None
          else
            go (off + 4 + len)
              ((ext_type, String.sub data (off + 4) len) :: acc)
      | _ -> None
  in
  go 0 []

let parse_server_hello body =
  let n = String.length body in
  if n < 2 + 32 + 1 + 2 + 1 then None
  else
    let random = String.sub body 2 32 in
    let sid_len = Char.code body.[34] in
    if 35 + sid_len + 3 > n then None
    else
      let sid = String.sub body 35 sid_len in
      let suite_off = 35 + sid_len in
      match read_u16 body suite_off with
      | None -> None
      | Some suite ->
          let ext_off = suite_off + 3 in
          let extensions =
            if ext_off = n then Some []
            else
              match read_u16 body ext_off with
              | Some len when ext_off + 2 + len = n ->
                  parse_extensions (String.sub body (ext_off + 2) len)
              | _ -> None
          in
          (match extensions with
          | None -> None
          | Some exts ->
              let find t = List.assoc_opt t exts in
              let supported_version =
                match find 43 with Some v -> read_u16 v 0 | None -> None
              in
              let key_share_group =
                match find 51 with Some v -> read_u16 v 0 | None -> None
              in
              let alpn =
                match find 16 with
                | Some v when String.length v >= 3 ->
                    let proto_len = Char.code v.[2] in
                    if 3 + proto_len <= String.length v then
                      Some (String.sub v 3 proto_len)
                    else None
                | _ -> None
              in
              Some
                {
                  sh_is_retry = random = hello_retry_request_random;
                  sh_cipher_suite = suite;
                  sh_session_id_echo = sid;
                  sh_supported_version = supported_version;
                  sh_key_share_group = key_share_group;
                  sh_alpn = alpn;
                })

(* Certificate message (TLS 1.3): context vec8, then entries of
   cert_data vec24 + extensions vec16. *)
let parse_certificate_message body =
  let n = String.length body in
  if n < 1 then None
  else
    let ctx_len = Char.code body.[0] in
    if 1 + ctx_len + 3 > n then None
    else
      let list_off = 1 + ctx_len in
      let list_len =
        (Char.code body.[list_off] lsl 16)
        lor (Char.code body.[list_off + 1] lsl 8)
        lor Char.code body.[list_off + 2]
      in
      if list_off + 3 + list_len <> n then None
      else
        let rec go off acc =
          if off = n then Some (List.rev acc)
          else if off + 3 > n then None
          else
            let cert_len =
              (Char.code body.[off] lsl 16)
              lor (Char.code body.[off + 1] lsl 8)
              lor Char.code body.[off + 2]
            in
            if off + 3 + cert_len + 2 > n then None
            else
              match read_u16 body (off + 3 + cert_len) with
              | Some ext_len ->
                  let next = off + 3 + cert_len + 2 + ext_len in
                  if next > n then None
                  else
                    go next (String.sub body (off + 3) cert_len :: acc)
              | None -> None
        in
        go (list_off + 3) []

(* ================================================================ *)
(* 8. Live backend: X.509 parse + chain verification semantics      *)
(* ================================================================ *)

(* webpki/rustls verification shape: end-entity validity window,
   SAN dNSName (CN ignored), chain built issuer-by-issuer to a
   trust anchor, CA basicConstraints + path-length on
   intermediates, signature check per link.  Signature schemes
   beyond RSA PKCS#1 v1.5 SHA-256 are classified for the provider
   track; the RSA link check runs over the round-10 primitive. *)
type x509_cert = {
  xc_tbs_der : string;
  xc_issuer_der : string;
  xc_subject_der : string;
  xc_subject_cn : string option;
  xc_not_before : string; (* normalised YYYYMMDDHHMMSSZ *)
  xc_not_after : string;
  xc_san_dns : string list;
  xc_is_ca : bool;
  xc_path_len : int option;
  xc_spki_der : string;
  xc_sig_alg_oid : string;
  xc_signature : string;
}

let oid_to_string contents =
  let n = String.length contents in
  if n = 0 then ""
  else
    let first = Char.code contents.[0] in
    let arcs = ref [ first / 40; first mod 40 ] in
    let acc = ref 0 in
    for i = 1 to n - 1 do
      let b = Char.code contents.[i] in
      acc := (!acc lsl 7) lor (b land 0x7f);
      if b land 0x80 = 0 then begin
        arcs := !arcs @ [ !acc ];
        acc := 0
      end
    done;
    String.concat "." (List.map string_of_int !arcs)

let der_children contents =
  let rec go s acc =
    if s = "" then Some (List.rev acc)
    else
      match P.der_read s with
      | Some d -> go d.P.der_rest (d :: acc)
      | None -> None
  in
  go contents []

let der_full d =
  (* reconstruct header+contents length from rest difference is not
     available; callers keep the original slice instead *)
  d.P.der_contents

(* Split a DER SEQUENCE into (full_tlv, parsed) children. *)
let der_split s =
  let rec go rest acc =
    if rest = "" then Some (List.rev acc)
    else
      match P.der_read rest with
      | Some d ->
          let consumed = String.length rest - String.length d.P.der_rest in
          go d.P.der_rest ((String.sub rest 0 consumed, d) :: acc)
      | None -> None
  in
  go s []

let oid_cn = "2.5.4.3"
let oid_san = "2.5.29.17"
let oid_basic_constraints = "2.5.29.19"
let oid_sha256_with_rsa = "1.2.840.113549.1.1.11"
let oid_ecdsa_sha256 = "1.2.840.10045.4.3.2"
let oid_ed25519 = "1.3.101.112"

let dn_cn name_der =
  match P.der_read name_der with
  | Some seq when seq.P.der_tag = 0x30 -> (
      match der_children seq.P.der_contents with
      | Some rdns ->
          List.find_map
            (fun rdn ->
              match der_children rdn.P.der_contents with
              | Some atvs ->
                  List.find_map
                    (fun atv ->
                      match der_children atv.P.der_contents with
                      | Some [ oid; value ]
                        when oid.P.der_tag = 0x06
                             && oid_to_string oid.P.der_contents = oid_cn ->
                          Some value.P.der_contents
                      | _ -> None)
                    atvs
              | None -> None)
            rdns
      | None -> None)
  | _ -> None

(* UTCTime YYMMDDHHMMSSZ (years 50-99 = 19xx, 00-49 = 20xx) and
   GeneralizedTime YYYYMMDDHHMMSSZ, normalised for lexicographic
   comparison.  Offsets other than Z are rejected (webpki). *)
let normalise_time tag contents =
  let digits s =
    let ok = ref true in
    String.iter (fun c -> if c < '0' || c > '9' then ok := false) s;
    !ok
  in
  if tag = 0x17 && String.length contents = 13 && contents.[12] = 'Z' then
    let yy = String.sub contents 0 2 in
    if digits (String.sub contents 0 12) then
      Some ((if yy >= "50" then "19" else "20") ^ contents)
    else None
  else if tag = 0x18 && String.length contents = 15 && contents.[14] = 'Z' then
    if digits (String.sub contents 0 14) then Some contents else None
  else None

let parse_extensions_der contents =
  match der_children contents with
  | None -> ([], false, None)
  | Some exts ->
      let san = ref [] in
      let is_ca = ref false in
      let path_len = ref None in
      List.iter
        (fun ext ->
          match der_children ext.P.der_contents with
          | Some (oid :: rest) when oid.P.der_tag = 0x06 -> (
              let value =
                match List.rev rest with
                | v :: _ when v.P.der_tag = 0x04 -> Some v.P.der_contents
                | _ -> None
              in
              match (oid_to_string oid.P.der_contents, value) with
              | o, Some v when o = oid_san -> (
                  match P.der_read v with
                  | Some seq -> (
                      match der_children seq.P.der_contents with
                      | Some names ->
                          san :=
                            List.filter_map
                              (fun gn ->
                                if gn.P.der_tag = 0x82 then
                                  Some gn.P.der_contents
                                else None)
                              names
                      | None -> ())
                  | None -> ())
              | o, Some v when o = oid_basic_constraints -> (
                  match P.der_read v with
                  | Some seq -> (
                      match der_children seq.P.der_contents with
                      | Some fields ->
                          List.iter
                            (fun f ->
                              if f.P.der_tag = 0x01 then
                                is_ca := f.P.der_contents <> "\x00"
                              else if f.P.der_tag = 0x02 then
                                path_len :=
                                  Some
                                    (String.fold_left
                                       (fun a c -> (a lsl 8) lor Char.code c)
                                       0 f.P.der_contents))
                            fields
                      | None -> ())
                  | None -> ())
              | _ -> ())
          | _ -> ())
        exts;
      (!san, !is_ca, !path_len)

let parse_x509 der =
  let ( let* ) = Option.bind in
  let* outer = P.der_read der in
  if outer.P.der_tag <> 0x30 || outer.P.der_rest <> "" then None
  else
    let* parts = der_split outer.P.der_contents in
    match parts with
    | [ (tbs_full, tbs); (_alg_full, alg); (_sig_full, sig_bits) ] ->
        let* tbs_parts = der_split tbs.P.der_contents in
        (* optional [0] version, then serial, signature, issuer,
           validity, subject, spki, ... *)
        let fields =
          match tbs_parts with
          | (_, v) :: rest when v.P.der_tag = 0xa0 -> rest
          | other -> other
        in
        (match fields with
        | _serial :: _sig :: (issuer_full, _issuer) :: (_val_full, validity)
          :: (subject_full, _subject) :: (spki_full, _spki) :: rest -> (
            let* times = der_children validity.P.der_contents in
            match times with
            | [ nb; na ] -> (
                match
                  ( normalise_time nb.P.der_tag nb.P.der_contents,
                    normalise_time na.P.der_tag na.P.der_contents )
                with
                | Some not_before, Some not_after ->
                    let extensions =
                      List.find_map
                        (fun (_, d) ->
                          if d.P.der_tag = 0xa3 then
                            match P.der_read d.P.der_contents with
                            | Some seq -> Some seq.P.der_contents
                            | None -> None
                          else None)
                        rest
                    in
                    let san, is_ca, path_len =
                      match extensions with
                      | Some contents -> parse_extensions_der contents
                      | None -> ([], false, None)
                    in
                    let sig_alg_oid =
                      match der_children alg.P.der_contents with
                      | Some (oid :: _) -> oid_to_string oid.P.der_contents
                      | _ -> ""
                    in
                    let signature =
                      if
                        sig_bits.P.der_tag = 0x03
                        && String.length sig_bits.P.der_contents > 0
                        && sig_bits.P.der_contents.[0] = '\x00'
                      then
                        String.sub sig_bits.P.der_contents 1
                          (String.length sig_bits.P.der_contents - 1)
                      else ""
                    in
                    Some
                      {
                        xc_tbs_der = tbs_full;
                        xc_issuer_der = issuer_full;
                        xc_subject_der = subject_full;
                        xc_subject_cn = dn_cn subject_full;
                        xc_not_before = not_before;
                        xc_not_after = not_after;
                        xc_san_dns = san;
                        xc_is_ca = is_ca;
                        xc_path_len = path_len;
                        xc_spki_der = spki_full;
                        xc_sig_alg_oid = sig_alg_oid;
                        xc_signature = signature;
                      }
                | _ -> None)
            | _ -> None)
        | _ -> None)
    | _ -> None

(* Hostname verification (webpki): SAN dNSName only, ASCII
   case-insensitive, a single left-most wildcard label matches
   exactly one label, partial wildcards and IP literals in dNSName
   do not match. *)
let dns_name_matches ~pattern ~host =
  let pattern = lowercase pattern and host = lowercase host in
  if starts_with pattern "*." then
    let suffix = String.sub pattern 1 (String.length pattern - 1) in
    let host_len = String.length host and suffix_len = String.length suffix in
    host_len > suffix_len
    && String.sub host (host_len - suffix_len) suffix_len = suffix
    &&
    let left = String.sub host 0 (host_len - suffix_len) in
    left <> "" && not (contains left ".")
  else pattern = host && not (contains pattern "*")

type chain_error =
  | Chain_expired
  | Chain_not_yet_valid
  | Chain_hostname_mismatch
  | Chain_unknown_issuer
  | Chain_not_ca
  | Chain_path_len_exceeded
  | Chain_bad_signature
  | Chain_unsupported_signature of string
  | Chain_empty

let chain_error_alert = function
  | Chain_expired | Chain_not_yet_valid -> 45 (* certificate_expired *)
  | Chain_unknown_issuer -> 48 (* unknown_ca *)
  | Chain_hostname_mismatch -> 42 (* bad_certificate *)
  | Chain_not_ca | Chain_path_len_exceeded | Chain_bad_signature
  | Chain_unsupported_signature _ | Chain_empty ->
      42

let chain_error_message = function
  | Chain_expired -> "certificate expired"
  | Chain_not_yet_valid -> "certificate not yet valid"
  | Chain_hostname_mismatch -> "certificate not valid for name"
  | Chain_unknown_issuer -> "unknown issuer"
  | Chain_not_ca -> "intermediate is not a CA"
  | Chain_path_len_exceeded -> "path length constraint exceeded"
  | Chain_bad_signature -> "bad signature"
  | Chain_unsupported_signature oid -> "unsupported signature algorithm: " ^ oid
  | Chain_empty -> "empty certificate chain"

(* One link: [cert] signed by [issuer].  RSA PKCS#1 v1.5 SHA-256
   verifies here; other schemes classify for the provider track
   (never silently accepted). *)
let verify_link cert issuer =
  if cert.xc_sig_alg_oid = oid_sha256_with_rsa then
    match P.rsa_parse_spki issuer.xc_spki_der with
    | None -> Error Chain_bad_signature
    | Some key ->
        let digest = P.Sha256.digest cert.xc_tbs_der in
        if P.rsa_verify_digest_sha256 key digest cert.xc_signature then Ok ()
        else Error Chain_bad_signature
  else Error (Chain_unsupported_signature cert.xc_sig_alg_oid)

(* Full chain: leaf first, intermediates in presented order, trust
   anchors by subject DER.  Validity is checked for every cert,
   hostname only on the leaf, CA/path-len on issuers below the
   anchor.  [now] is normalised YYYYMMDDHHMMSSZ. *)
let verify_chain ~now ~host ~anchors chain =
  match chain with
  | [] -> Error Chain_empty
  | leaf :: _ ->
      let validity cert =
        if now < cert.xc_not_before then Error Chain_not_yet_valid
        else if now > cert.xc_not_after then Error Chain_expired
        else Ok ()
      in
      let* () = validity leaf in
      let* () =
        if
          List.exists
            (fun pattern -> dns_name_matches ~pattern ~host)
            leaf.xc_san_dns
        then Ok ()
        else Error Chain_hostname_mismatch
      in
      let rec go certs ca_below =
        match certs with
        | [] -> Error Chain_unknown_issuer
        | [ last ] -> (
            (* last presented cert must be issued by an anchor, or
               be the anchor itself *)
            match
              List.find_opt
                (fun anchor -> anchor.xc_subject_der = last.xc_issuer_der)
                anchors
            with
            | Some anchor ->
                let* () = validity anchor in
                verify_link last anchor
            | None ->
                if
                  List.exists
                    (fun anchor -> anchor.xc_subject_der = last.xc_subject_der)
                    anchors
                then Ok ()
                else Error Chain_unknown_issuer)
        | cert :: (issuer :: _ as rest) ->
            let* () = validity issuer in
            let* () = if issuer.xc_is_ca then Ok () else Error Chain_not_ca in
            let* () =
              match issuer.xc_path_len with
              | Some max when ca_below > max -> Error Chain_path_len_exceeded
              | _ -> Ok ()
            in
            let* () = verify_link cert issuer in
            go rest (ca_below + 1)
      in
      go chain 0

(* ================================================================ *)
(* 9. Live backend: HMAC / HKDF / TLS 1.3 key schedule labels       *)
(* ================================================================ *)

let hmac_sha256 ~key message =
  let block = 64 in
  let key =
    if String.length key > block then P.Sha256.digest key else key
  in
  let key = key ^ String.make (block - String.length key) '\x00' in
  let xor_with byte =
    String.map (fun c -> Char.chr (Char.code c lxor byte)) key
  in
  P.Sha256.digest (xor_with 0x5c ^ P.Sha256.digest (xor_with 0x36 ^ message))

let hkdf_extract ~salt ~ikm =
  let salt = if salt = "" then String.make 32 '\x00' else salt in
  hmac_sha256 ~key:salt ikm

let hkdf_expand ~prk ~info ~length =
  let rec go counter prev acc produced =
    if produced >= length then String.sub (String.concat "" (List.rev acc)) 0 length
    else
      let block =
        hmac_sha256 ~key:prk (prev ^ info ^ String.make 1 (Char.chr counter))
      in
      go (counter + 1) block (block :: acc) (produced + String.length block)
  in
  if length = 0 then "" else go 1 "" [] 0

(* HKDF-Expand-Label (RFC 8446 7.1): u16 length, vec8 "tls13 " +
   label, vec8 context. *)
let hkdf_expand_label ~secret ~label ~context ~length =
  let info =
    u16be length ^ vec8 ("tls13 " ^ label) ^ vec8 context
  in
  hkdf_expand ~prk:secret ~info ~length

let derive_secret ~secret ~label ~transcript_hash =
  hkdf_expand_label ~secret ~label ~context:transcript_hash ~length:32

(* Transcript hash: SHA-256 over concatenated handshake wires;
   HelloRetryRequest replaces the ClientHello with a synthetic
   message_hash message. *)
let transcript_hash wires = P.Sha256.digest (String.concat "" wires)

let message_hash_wire client_hello_wire =
  tls_handshake_encode Hs_message_hash (P.Sha256.digest client_hello_wire)

(* Key schedule label table (RFC 8446 7.1) in derivation order. *)
let tls13_key_schedule_labels =
  [
    "derived"; "c e traffic"; "e exp master"; "c hs traffic";
    "s hs traffic"; "c ap traffic"; "s ap traffic"; "exp master";
    "res master"; "finished"; "key"; "iv"; "traffic upd";
  ]

let early_secret ~psk = hkdf_extract ~salt:"" ~ikm:(if psk = "" then String.make 32 '\x00' else psk)

let handshake_secret ~early ~shared =
  let derived =
    derive_secret ~secret:early ~label:"derived"
      ~transcript_hash:(P.Sha256.digest "")
  in
  hkdf_extract ~salt:derived ~ikm:shared

let master_secret ~handshake =
  let derived =
    derive_secret ~secret:handshake ~label:"derived"
      ~transcript_hash:(P.Sha256.digest "")
  in
  hkdf_extract ~salt:derived ~ikm:(String.make 32 '\x00')

(* Finished verify_data: HMAC over the transcript hash with the
   finished key derived from the traffic secret. *)
let finished_verify_data ~traffic_secret ~transcript =
  let finished_key =
    hkdf_expand_label ~secret:traffic_secret ~label:"finished" ~context:""
      ~length:32
  in
  hmac_sha256 ~key:finished_key transcript

let constant_time_equal a b =
  if String.length a <> String.length b then false
  else begin
    let diff = ref 0 in
    for i = 0 to String.length a - 1 do
      diff := !diff lor (Char.code a.[i] lxor Char.code b.[i])
    done;
    !diff = 0
  end
