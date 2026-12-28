(* Cli round-16 precision corners, TLS 1.3 post-handshake
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   The cli line owns the TLS client shape codex gets from
   rustls (provider track owns the live transport); rounds
   13-15 transcribed records, handshake messages, X.509
   chains, record protection and CertificateVerify.  This
   module pins the remaining precision corners of that
   surface:

   1. Extension registry: every extension codepoint rustls
      offers or accepts by default, its direction (client
      hello / server hello / encrypted extensions /
      certificate), and the unknown-extension rules (alert
      illegal_parameter for unsolicited extensions, GREASE
      values ignored).
   2. HelloRetryRequest: magic random recognition (round
      13), cookie extension echo, key_share group selection,
      second ClientHello transcript rule (message_hash
      substitution), and the one-retry limit.
   3. Downgrade protection: the TLS 1.2 / 1.1 sentinel values
      in the ServerHello random last 8 bytes and the
      inappropriate_fallback alert decision.
   4. Middlebox compatibility: dummy ChangeCipherSpec
      emission/acceptance, legacy_session_id echo rules.
   5. Post-handshake: NewSessionTicket parse (lifetime, age
      add, nonce, ticket, early-data max), PSK binder
      computation and obfuscated ticket age, KeyUpdate
      (update_not_requested / update_requested, traffic
      secret ratchet via round-14 next_traffic_secret,
      sequence reset), EncryptedExtensions and
      CertificateRequest parse.
   6. Alert precision: fatal vs warning handling per
      description, close_notify / user_canceled as the only
      non-fatal descriptions, and the no_renegotiation /
      unsupported_extension mapping for TLS 1.3 peers.

   Goldens are hand-derived wire bytes and RFC 8446
   constants; nothing was run live (hard rule).

   Reuse: in-library only -- Codex_cli_tls_handshake_chain via
   Codex_cli_executable_backend (handshake framing, extension parse,
   HKDF labels, alert table), Codex_cli_cipher_hash_primitives
   (HKDF/HMAC per hash), Codex_cli_tls_record_protection (cipher
   suites, next_traffic_secret), Codex_cli_codec_hash_primitives
   (SHA-256, hex).  ococ lib/cli.ml, lib/platform.ml,
   lib/http_server.ml and sqrequest/ checked: opencode/Bun
   semantics, no TLS wording, nothing carried verbatim per
   lion criterion; no link to ocaml_opencode_lib.
   New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module Exec_backend = Codex_cli_executable_backend
module C = Codex_cli_cipher_hash_primitives
module Tls_record_protection = Codex_cli_tls_record_protection

(* ================================================================ *)
(* 1. Extension registry                                            *)
(* ================================================================ *)

type ext_direction =
  | Ext_client_hello
  | Ext_server_hello
  | Ext_encrypted_extensions
  | Ext_certificate
  | Ext_hello_retry_request

type extension_info = {
  ext_code : int;
  ext_name : string;
  ext_directions : ext_direction list;
  ext_offered_by_default : bool;
}

(* RFC 8446 / IANA codepoints rustls knows.  Offered-by-
   default is the rustls ClientConfig default shape codex
   inherits: SNI, supported_groups, signature_algorithms,
   ALPN (when configured), supported_versions, key_share,
   psk_key_exchange_modes; session ticket / OCSP stapling /
   SCT are accepted when the server sends them. *)
let extension_registry =
  [
    { ext_code = 0; ext_name = "server_name";
      ext_directions = [ Ext_client_hello; Ext_encrypted_extensions ];
      ext_offered_by_default = true };
    { ext_code = 5; ext_name = "status_request";
      ext_directions = [ Ext_client_hello; Ext_certificate ];
      ext_offered_by_default = false };
    { ext_code = 10; ext_name = "supported_groups";
      ext_directions = [ Ext_client_hello; Ext_encrypted_extensions ];
      ext_offered_by_default = true };
    { ext_code = 13; ext_name = "signature_algorithms";
      ext_directions = [ Ext_client_hello; Ext_certificate ];
      ext_offered_by_default = true };
    { ext_code = 16; ext_name = "application_layer_protocol_negotiation";
      ext_directions = [ Ext_client_hello; Ext_encrypted_extensions ];
      ext_offered_by_default = true };
    { ext_code = 18; ext_name = "signed_certificate_timestamp";
      ext_directions = [ Ext_client_hello; Ext_certificate ];
      ext_offered_by_default = false };
    { ext_code = 21; ext_name = "padding";
      ext_directions = [ Ext_client_hello ];
      ext_offered_by_default = false };
    { ext_code = 27; ext_name = "compress_certificate";
      ext_directions = [ Ext_client_hello ];
      ext_offered_by_default = false };
    { ext_code = 35; ext_name = "session_ticket";
      ext_directions = [ Ext_client_hello ];
      ext_offered_by_default = false };
    { ext_code = 41; ext_name = "pre_shared_key";
      ext_directions = [ Ext_client_hello; Ext_server_hello ];
      ext_offered_by_default = false };
    { ext_code = 42; ext_name = "early_data";
      ext_directions =
        [ Ext_client_hello; Ext_encrypted_extensions ];
      ext_offered_by_default = false };
    { ext_code = 43; ext_name = "supported_versions";
      ext_directions =
        [ Ext_client_hello; Ext_server_hello; Ext_hello_retry_request ];
      ext_offered_by_default = true };
    { ext_code = 44; ext_name = "cookie";
      ext_directions = [ Ext_client_hello; Ext_hello_retry_request ];
      ext_offered_by_default = false };
    { ext_code = 45; ext_name = "psk_key_exchange_modes";
      ext_directions = [ Ext_client_hello ];
      ext_offered_by_default = true };
    { ext_code = 47; ext_name = "certificate_authorities";
      ext_directions = [ Ext_client_hello; Ext_certificate ];
      ext_offered_by_default = false };
    { ext_code = 48; ext_name = "oid_filters";
      ext_directions = [ Ext_certificate ];
      ext_offered_by_default = false };
    { ext_code = 49; ext_name = "post_handshake_auth";
      ext_directions = [ Ext_client_hello ];
      ext_offered_by_default = false };
    { ext_code = 50; ext_name = "signature_algorithms_cert";
      ext_directions = [ Ext_client_hello; Ext_certificate ];
      ext_offered_by_default = false };
    { ext_code = 51; ext_name = "key_share";
      ext_directions =
        [ Ext_client_hello; Ext_server_hello; Ext_hello_retry_request ];
      ext_offered_by_default = true };
    { ext_code = 57; ext_name = "quic_transport_parameters";
      ext_directions = [ Ext_client_hello; Ext_encrypted_extensions ];
      ext_offered_by_default = false };
    { ext_code = 65281; ext_name = "renegotiation_info";
      ext_directions = [ Ext_client_hello; Ext_server_hello ];
      ext_offered_by_default = false };
  ]

let extension_by_code code =
  List.find_opt (fun ext -> ext.ext_code = code) extension_registry

(* GREASE values (RFC 8701): 0x0a0a, 0x1a1a, ..., 0xfafa.
   Peers must ignore them wherever they appear (cipher
   suites, extensions, groups, versions, ALPN). *)
let is_grease value =
  value land 0x0f0f = 0x0a0a && value lsr 8 = value land 0xff

let grease_values =
  List.init 16 (fun i -> (i * 0x10 + 0x0a) * 0x101)

(* Unsolicited-extension rule: a server extension the client
   did not offer (and that is not GREASE) is a fatal
   illegal_parameter (47); a duplicate extension is the same.
   Returns the alert description to send, if any. *)
let check_server_extensions ~offered received =
  let rec go seen = function
    | [] -> None
    | code :: rest ->
        if is_grease code then go seen rest
        else if List.mem code seen then Some 47
        else if not (List.mem code offered) then Some 47
        else go (code :: seen) rest
  in
  go [] received

(* ================================================================ *)
(* 2. HelloRetryRequest                                             *)
(* ================================================================ *)

type hello_retry = {
  hr_cookie : string option;
  hr_selected_group : int option;
  hr_supported_version : int option;
}

let parse_hello_retry_extensions extensions =
  let find code = List.assoc_opt code extensions in
  {
    hr_cookie = find 44;
    hr_selected_group =
      (match find 51 with
       | Some body -> Exec_backend.read_u16 body 0
       | None -> None);
    hr_supported_version =
      (match find 43 with
       | Some body -> Exec_backend.read_u16 body 0
       | None -> None);
  }

(* Second ClientHello rules: echo the cookie verbatim, send
   a key_share for exactly the selected group (or keep the
   original shares when only a cookie was requested), never
   change cipher suites / versions / ALPN, and at most one
   retry -- a second HRR is illegal_parameter. *)
type retry_decision =
  | Retry_with of { cookie : string option; group : int option }
  | Retry_refused of int (* alert description *)

let retry_decide ~already_retried retry =
  if already_retried then Retry_refused 47
  else
    Retry_with
      { cookie = retry.hr_cookie; group = retry.hr_selected_group }

(* Transcript rule: the first ClientHello is replaced by a
   synthetic message_hash handshake message carrying its
   hash (round-13 message_hash_wire), then HRR, then the
   second ClientHello. *)
let retry_transcript ~client_hello1_wire ~hrr_wire ~client_hello2_wire =
  Exec_backend.message_hash_wire client_hello1_wire
  ^ hrr_wire ^ client_hello2_wire

(* ================================================================ *)
(* 3. Downgrade protection + middlebox compatibility                *)
(* ================================================================ *)

(* Sentinels in the last 8 bytes of ServerHello.random when
   a TLS 1.3-capable server negotiates TLS 1.2 / 1.1 or
   below (RFC 8446 4.1.3). *)
let downgrade_sentinel_tls12 = "DOWNGRD\x01"
let downgrade_sentinel_tls11 = "DOWNGRD\x00"

type downgrade_decision =
  | Downgrade_none
  | Downgrade_refused of int (* inappropriate_fallback = 86 *)

let downgrade_check ~negotiated_version ~server_random =
  let n = String.length server_random in
  if negotiated_version >= 0x0304 || n < 8 then Downgrade_none
  else
    let tail = String.sub server_random (n - 8) 8 in
    if tail = downgrade_sentinel_tls12
       || tail = downgrade_sentinel_tls11
    then Downgrade_refused 86
    else Downgrade_none

(* Dummy ChangeCipherSpec (middlebox compat mode): the
   client sends one CCS record {20, 0x0303, len 1, 0x01}
   after its first flight; the server likewise before its
   Finished.  A received CCS with any other payload is
   unexpected_message (10); CCS is never encrypted. *)
let dummy_ccs_record = "\x14\x03\x03\x00\x01\x01"

let check_ccs_record payload =
  if payload = "\x01" then None else Some 10

(* Legacy session id: in compat mode the client sends a
   random 32-byte id and the server echoes it verbatim in
   ServerHello; a mismatch is illegal_parameter.  Outside
   compat mode the echo must be empty. *)
let session_id_echo_check ~compat_mode ~sent ~echoed =
  if compat_mode then
    if sent = echoed && String.length sent = 32 then None else Some 47
  else if echoed = "" then None
  else Some 47

(* ================================================================ *)
(* 4. Post-handshake: tickets, PSK binder, KeyUpdate                *)
(* ================================================================ *)

type new_session_ticket = {
  nst_lifetime : int32; (* seconds; > 7 days must be ignored *)
  nst_age_add : int32;
  nst_nonce : string;
  nst_ticket : string;
  nst_early_data_max : int32 option;
}

let ticket_max_lifetime_seconds = 7 * 24 * 3600

let read_u32 s off =
  if off + 4 > String.length s then None
  else
    Some
      (Int32.logor
         (Int32.shift_left (Int32.of_int (Char.code s.[off])) 24)
         (Int32.logor
            (Int32.shift_left (Int32.of_int (Char.code s.[off + 1])) 16)
            (Int32.logor
               (Int32.shift_left
                  (Int32.of_int (Char.code s.[off + 2])) 8)
               (Int32.of_int (Char.code s.[off + 3])))))

let parse_new_session_ticket body =
  let n = String.length body in
  match (read_u32 body 0, read_u32 body 4) with
  | Some lifetime, Some age_add when n >= 9 ->
      let nonce_len = Char.code body.[8] in
      if 9 + nonce_len + 2 > n then None
      else
        let nonce = String.sub body 9 nonce_len in
        let ticket_off = 9 + nonce_len in
        (match Exec_backend.read_u16 body ticket_off with
         | None -> None
         | Some ticket_len ->
             let ticket_start = ticket_off + 2 in
             if ticket_start + ticket_len + 2 > n then None
             else
               let ticket = String.sub body ticket_start ticket_len in
               let ext_off = ticket_start + ticket_len in
               (match Exec_backend.read_u16 body ext_off with
                | Some ext_len when ext_off + 2 + ext_len = n -> (
                    match
                      Exec_backend.parse_extensions
                        (String.sub body (ext_off + 2) ext_len)
                    with
                    | None -> None
                    | Some extensions ->
                        let early_data_max =
                          match List.assoc_opt 42 extensions with
                          | Some value -> read_u32 value 0
                          | None -> None
                        in
                        Some
                          {
                            nst_lifetime = lifetime;
                            nst_age_add = age_add;
                            nst_nonce = nonce;
                            nst_ticket = ticket;
                            nst_early_data_max = early_data_max;
                          })
                | _ -> None))
  | _ -> None

let ticket_usable ticket ~age_seconds =
  Int32.to_int ticket.nst_lifetime <= ticket_max_lifetime_seconds
  && age_seconds < Int32.to_int ticket.nst_lifetime

(* Obfuscated ticket age: (age in ms + age_add) mod 2^32,
   sent in the pre_shared_key extension identities. *)
let obfuscated_ticket_age ~age_ms ~age_add =
  Int32.add (Int32.of_int age_ms) age_add

(* PSK binder: binder_key = Derive-Secret(early_secret,
   "res binder", "") for resumption (or "ext binder" for
   external PSK); binder = HMAC(binder_key,
   Hash(truncated ClientHello)).  The truncated hello is the
   ClientHello up to but not including the binders vector. *)
let psk_binder_key suite ~early_secret ~resumption =
  let hash = Tls_record_protection.cipher_suite_hash suite in
  C.derive_secret hash ~secret:early_secret
    ~label:(if resumption then "res binder" else "ext binder")
    ~transcript_hash:(hash.C.ha_digest "")

let psk_binder suite ~early_secret ~resumption ~truncated_hello =
  let hash = Tls_record_protection.cipher_suite_hash suite in
  let binder_key = psk_binder_key suite ~early_secret ~resumption in
  let finished_key =
    C.hkdf_expand_label hash ~secret:binder_key ~label:"finished"
      ~context:""
      ~length:hash.C.ha_out_len
  in
  C.hmac hash ~key:finished_key (hash.C.ha_digest truncated_hello)

(* KeyUpdate: one byte, 0 = update_not_requested,
   1 = update_requested (peer must answer with its own
   KeyUpdate before further application data).  Sending or
   receiving ratchets the corresponding traffic secret and
   resets the record sequence number to 0. *)
type key_update = Update_not_requested | Update_requested

let key_update_byte = function
  | Update_not_requested -> 0
  | Update_requested -> 1

let key_update_of_byte = function
  | 0 -> Some Update_not_requested
  | 1 -> Some Update_requested
  | _ -> None

let key_update_body update =
  String.make 1 (Char.chr (key_update_byte update))

let ratchet_traffic_secret suite secret =
  Tls_record_protection.next_traffic_secret suite secret

(* ================================================================ *)
(* 5. EncryptedExtensions / CertificateRequest parse                *)
(* ================================================================ *)

let parse_encrypted_extensions body =
  match Exec_backend.read_u16 body 0 with
  | Some len when 2 + len = String.length body ->
      Exec_backend.parse_extensions (String.sub body 2 len)
  | _ -> None

type certificate_request = {
  cr_context : string;
  cr_signature_algorithms : int list;
  cr_certificate_authorities : string list;
}

let parse_certificate_request body =
  let n = String.length body in
  if n < 1 then None
  else
    let context_len = Char.code body.[0] in
    if 1 + context_len + 2 > n then None
    else
      let context = String.sub body 1 context_len in
      let ext_off = 1 + context_len in
      match Exec_backend.read_u16 body ext_off with
      | Some ext_len when ext_off + 2 + ext_len = n -> (
          match
            Exec_backend.parse_extensions (String.sub body (ext_off + 2) ext_len)
          with
          | None -> None
          | Some extensions ->
              let signature_algorithms =
                match List.assoc_opt 13 extensions with
                | Some value -> (
                    match Exec_backend.read_u16 value 0 with
                    | Some list_len when 2 + list_len <= String.length value ->
                        List.init (list_len / 2) (fun i ->
                            Option.value
                              (Exec_backend.read_u16 value (2 + (2 * i)))
                              ~default:0)
                    | _ -> [])
                | None -> []
              in
              let authorities =
                match List.assoc_opt 47 extensions with
                | Some value -> (
                    match Exec_backend.read_u16 value 0 with
                    | Some list_len when 2 + list_len <= String.length value ->
                        let rec go off acc =
                          if off >= 2 + list_len then List.rev acc
                          else
                            match Exec_backend.read_u16 value off with
                            | Some len
                              when off + 2 + len <= 2 + list_len ->
                                go (off + 2 + len)
                                  (String.sub value (off + 2) len :: acc)
                            | _ -> List.rev acc
                        in
                        go 2 []
                    | _ -> [])
                | None -> []
              in
              Some
                {
                  cr_context = context;
                  cr_signature_algorithms = signature_algorithms;
                  cr_certificate_authorities = authorities;
                })
      | _ -> None

(* ================================================================ *)
(* 6. Alert precision                                               *)
(* ================================================================ *)

(* Only close_notify (0) and user_canceled (90) may be
   warning-level in TLS 1.3; every other description is
   fatal regardless of the level byte, and receiving one
   ends the connection (no further records processed). *)
let alert_is_fatal ~level ~description =
  if description = 0 || description = 90 then level = 2 else true

let alert_ends_connection ~level ~description =
  alert_is_fatal ~level ~description || description = 0

(* Alert chosen for local failures, rustls mapping:
   unsolicited/duplicate extension and bad HRR ->
   illegal_parameter (47); downgrade sentinel ->
   inappropriate_fallback (86); bad CCS / unexpected
   post-handshake message -> unexpected_message (10);
   record overflow -> record_overflow (22); bad Finished /
   binder -> decrypt_error (51); unknown PSK identity is
   not an alert (server falls back to full handshake). *)
let alert_for_failure = function
  | `Unsolicited_extension -> Some 47
  | `Second_hello_retry -> Some 47
  | `Downgrade_sentinel -> Some 86
  | `Bad_change_cipher_spec -> Some 10
  | `Record_overflow -> Some 22
  | `Bad_finished -> Some 51
  | `Bad_psk_binder -> Some 51
  | `Unknown_psk_identity -> None

(* ================================================================ *)
(* 7. Goldens (hand-derived wire bytes / RFC constants)             *)
(* ================================================================ *)

let precision_goldens () =
  let ticket_body =
    (* lifetime 7200, age_add 0x01020304, nonce "n",
       ticket "tkt", extensions: early_data max 16384 *)
    "\x00\x00\x1c\x20\x01\x02\x03\x04\x01n\x00\x03tkt\x00\x08\x00\x2a\
     \x00\x04\x00\x00\x40\x00"
  in
  [
    ( "grease-values",
      String.concat ","
        (List.map (Printf.sprintf "%04x") grease_values),
      "0a0a,1a1a,2a2a,3a3a,4a4a,5a5a,6a6a,7a7a,8a8a,9a9a,aaaa,baba,\
       caca,dada,eaea,fafa" );
    ( "unsolicited-extension-alert",
      (match
         check_server_extensions ~offered:[ 0; 16; 43 ]
           [ 16; 0x0a0a; 51 ]
       with
       | Some alert -> string_of_int alert
       | None -> "none"),
      "47" );
    ( "duplicate-extension-alert",
      (match check_server_extensions ~offered:[ 16 ] [ 16; 16 ] with
       | Some alert -> string_of_int alert
       | None -> "none"),
      "47" );
    ( "second-hrr-refused",
      (match
         retry_decide ~already_retried:true
           { hr_cookie = None; hr_selected_group = Some 29;
             hr_supported_version = Some 0x0304 }
       with
       | Retry_refused alert -> string_of_int alert
       | Retry_with _ -> "retry"),
      "47" );
    ( "downgrade-sentinel-refused",
      (match
         downgrade_check ~negotiated_version:0x0303
           ~server_random:(String.make 24 '\x00' ^ downgrade_sentinel_tls12)
       with
       | Downgrade_refused alert -> string_of_int alert
       | Downgrade_none -> "none"),
      "86" );
    ( "downgrade-sentinel-ignored-at-13",
      (match
         downgrade_check ~negotiated_version:0x0304
           ~server_random:(String.make 24 '\x00' ^ downgrade_sentinel_tls12)
       with
       | Downgrade_refused alert -> string_of_int alert
       | Downgrade_none -> "none"),
      "none" );
    ("dummy-ccs-record", P.hex_of_bytes dummy_ccs_record, "140303000101");
    ( "ticket-parse",
      (match parse_new_session_ticket ticket_body with
       | Some ticket ->
           Printf.sprintf "%ld:%ld:%s:%s:%s" ticket.nst_lifetime
             ticket.nst_age_add ticket.nst_nonce ticket.nst_ticket
             (match ticket.nst_early_data_max with
              | Some max -> Int32.to_string max
              | None -> "none")
       | None -> "none"),
      "7200:16909060:n:tkt:16384" );
    ( "obfuscated-age-wraps",
      Int32.to_string
        (obfuscated_ticket_age ~age_ms:1000 ~age_add:(-500l)),
      "500" );
    ( "key-update-roundtrip",
      (match key_update_of_byte 1 with
       | Some update -> string_of_int (key_update_byte update)
       | None -> "none"),
      "1" );
    ( "alert-warning-close-notify",
      string_of_bool (alert_is_fatal ~level:1 ~description:0),
      "false" );
    ( "alert-warning-handshake-failure-is-fatal",
      string_of_bool (alert_is_fatal ~level:1 ~description:40),
      "true" );
    ( "registry-covers-offered-defaults",
      string_of_bool
        (List.for_all
           (fun code ->
             match extension_by_code code with
             | Some ext -> ext.ext_offered_by_default
             | None -> false)
           [ 0; 10; 13; 16; 43; 45; 51 ]),
      "true" );
    ( "binder-length-sha256-suite",
      string_of_int
        (String.length
           (psk_binder Tls_record_protection.Tls_aes_128_gcm_sha256
              ~early_secret:(String.make 32 '\x01') ~resumption:true
              ~truncated_hello:"hello")),
      "32" );
  ]

let precision_goldens_check () =
  List.map (fun (name, actual, expected) -> (name, actual = expected))
    (precision_goldens ())
