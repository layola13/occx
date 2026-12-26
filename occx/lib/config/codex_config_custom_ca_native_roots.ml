(* Round 19 T1 config: custom-CA / native-roots live
   execution body, closing the round-18 remaining long
   tail on the semantic side where upstream source exists
   locally.  Round 18 transcribed the custom_ca_probe
   binary; the library body it probes
   (http-client/src/custom_ca.rs, 836 lines incl. tests,
   and http-client/src/native_roots.rs, 113 lines, at
   upstream 52baeae) was previously carried only as the
   plan-level summary in Codex_config_ecma_regexp_json_rendering
   (configured_ca_bundle, error Display, pem_blocks,
   der_first_item_length, native_roots_plan).  That
   summary diverges from upstream in load-bearing places
   this module transcribes precisely:

   - PEM section iteration is rustls-pki-types
     PemObject for (SectionKind, Vec<u8>): labels are
     classified (CERTIFICATE, X509 CRL, PRIVATE KEY,
     RSA/EC/ENCRYPTED PRIVATE KEY, PUBLIC KEY,
     CERTIFICATE REQUEST, ...), the base64 body is
     decoded (invalid base64 is a parse error, not
     skipped text), a mismatched or missing END line is
     an error, and text outside sections is ignored.
     The effects pem_blocks kept raw base64 text, dropped
     lines containing ':', and never errored.
   - TRUSTED CERTIFICATE normalization triggers on the
     substring appearing ANYWHERE in the lossy-UTF8 text
     (even in a comment), then rewrites every
     BEGIN/END TRUSTED CERTIFICATE label; only in that
     branch is each certificate DER trimmed to its first
     DER item.  Standard bundles keep DER verbatim, even
     with trailing bytes.
   - Well-formed CRL sections are ignored with exactly
     one info log; a MALFORMED CRL section errors before
     classification can ignore it (upstream known
     limitation, transcribed as-is).  Other section kinds
     are silently skipped.  Zero certificates at the end
     is pem::Error::NoItemsFound, whose detail wording
     differs from every other parse error.
   - first_der_item/der_item_length: short and long form
     lengths, indefinite length (0x80) rejected, length-
     octet count unbounded in principle (checked
     multiply/add against usize; the effects body capped
     it at 4), declared length past the input rejected.
     Failure is the verbatim invalid-CA detail about
     extracting TRUSTED CERTIFICATE data.
   - Registration folds: reqwest Certificate::from_der
     per certificate (1-based index in errors and warn
     logs), builder.use_rustls_tls forced only when a
     bundle is configured, subprocess-tests variant adds
     no_proxy BEFORE the same fold; rustls variant starts
     from native roots and layers the bundle, maybe_
     returns None without a bundle while the always_
     variant still builds a native-roots config.
   - native_roots loader: SSL_CERT_FILE/SSL_CERT_DIR
     presence (var_os, empty counts) forces a fresh read
     per build; otherwise overlapping callers coalesce
     on one in-flight OnceLock<Arc<RootCertStore>> held
     through a Weak, a poisoned mutex recovers via
     into_inner, later callers reload (the Weak is dead
     once the load completes and holders drop), load
     errors warn with the count only, and only parsable
     certificates register (add_parsable_certificates
     returns the added count, ignored upstream).
     macOS PlatformTrust compares user/admin/system
     domains separately; errSecNoTrustSettings (-25263)
     is an empty domain, other failures are None and
     make the whole snapshot None.

   All OS/TLS facts are injected (env map, file bytes,
   register verdicts, builder verdicts, native cert
   lists); nothing here reads the real environment,
   filesystem or network.  No network, no debugging
   (hard instruction to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): env names, hint
   text, bundle selection, error type/Display and io-kind
   mapping from Codex_config_ecma_regexp_json_rendering; lossy UTF-8 from
   Codex_config_fingerprint_precision (String::from_utf8_lossy
   maximal-subpart).  ococ has no PEM section iterator,
   DER trim, custom-CA registration fold or native-roots
   coalescing loader; those bodies are new, transcribed
   from upstream.  照抄登记: env names, hint, error
   wordings, log messages, PEM labels, DER detail
   string; values live in code only. *)

module Effects = Codex_config_ecma_regexp_json_rendering
module FingerprintPrecision = Codex_config_fingerprint_precision

let live19_coverage =
  [ ("PEM section iterator",
     "SectionKind classification, base64 decode, END match");
    ("TRUSTED CERTIFICATE normalization",
     "substring trigger, label rewrite, DER trim branch");
    ("parse_certificates fold",
     "CRL once-log, malformed CRL error, NoItemsFound");
    ("der_item_length exact",
     "short/long form, indefinite reject, checked overflow");
    ("reqwest registration fold",
     "use_rustls_tls gate, 1-based index, build branches");
    ("rustls registration fold",
     "native roots + bundle, maybe/always variants");
    ("native_roots loader",
     "fresh-read gate, Weak coalescing, poison recovery");
    ("macOS PlatformTrust",
     "three domains, -25263 empty, failure = None") ]

(* ---------- log events (tracing shape) ---------- *)

type log_level = Log_info | Log_warn

type log_event = {
  le_level : log_level;
  le_message : string;
  le_fields : (string * string) list;
}

let log_event level message fields =
  { le_level = level; le_message = message; le_fields = fields }

(* ---------- base64 (PEM body decode) ---------- *)

(* rustls-pki-types decodes the section body as standard
   base64 with padding; whitespace inside the body is
   skipped by the PEM reader, any other byte outside the
   alphabet (or bad padding) is a decode error. *)
type base64_error =
  | B64_invalid_byte of char
  | B64_invalid_length
  | B64_invalid_padding

let base64_error_to_string = function
  | B64_invalid_byte c ->
      Printf.sprintf "invalid base64 byte: %c" c
  | B64_invalid_length -> "invalid base64 length"
  | B64_invalid_padding -> "invalid base64 padding"

let base64_value = function
  | 'A' .. 'Z' as c -> Some (Char.code c - Char.code 'A')
  | 'a' .. 'z' as c -> Some (Char.code c - Char.code 'a' + 26)
  | '0' .. '9' as c -> Some (Char.code c - Char.code '0' + 52)
  | '+' -> Some 62
  | '/' -> Some 63
  | _ -> None

let base64_decode text =
  let clean = Buffer.create (String.length text) in
  String.iter
    (fun c ->
      match c with
      | ' ' | '\t' | '\r' | '\n' -> ()
      | c -> Buffer.add_char clean c)
    text;
  let s = Buffer.contents clean in
  let n = String.length s in
  if n mod 4 = 1 then Error B64_invalid_length
  else
    let padding =
      if n >= 2 && s.[n - 1] = '=' && s.[n - 2] = '=' then 2
      else if n >= 1 && s.[n - 1] = '=' then 1
      else 0
    in
    let body_end = n - padding in
    let rec check i =
      if i >= body_end then Ok ()
      else if s.[i] = '=' then Error B64_invalid_padding
      else
        match base64_value s.[i] with
        | Some _ -> check (i + 1)
        | None -> Error (B64_invalid_byte s.[i])
    in
    match check 0 with
    | Error e -> Error e
    | Ok () ->
        if padding > 0 && n mod 4 <> 0 then
          Error B64_invalid_padding
        else
          let out = Buffer.create ((n / 4) * 3 + 3) in
          let value i =
            if i >= body_end then 0
            else
              match base64_value s.[i] with
              | Some v -> v
              | None -> 0
          in
          let rec groups i =
            if i + 4 <= n then begin
              let acc =
                (value i lsl 18)
                lor (value (i + 1) lsl 12)
                lor (value (i + 2) lsl 6)
                lor value (i + 3)
              in
              Buffer.add_char out (Char.chr ((acc lsr 16) land 0xff));
              if i + 4 < n || padding < 2 then
                Buffer.add_char out
                  (Char.chr ((acc lsr 8) land 0xff));
              if i + 4 < n || padding < 1 then
                Buffer.add_char out (Char.chr (acc land 0xff));
              groups (i + 4)
            end
            else if i < n then begin
              (* unpadded tail of 2 or 3 chars *)
              let rem = n - i in
              let acc =
                (value i lsl 18)
                lor (value (i + 1) lsl 12)
                lor (if rem = 3 then value (i + 2) lsl 6 else 0)
              in
              Buffer.add_char out (Char.chr ((acc lsr 16) land 0xff));
              if rem = 3 then
                Buffer.add_char out
                  (Char.chr ((acc lsr 8) land 0xff))
            end
          in
          groups 0;
          Ok (Buffer.contents out)

(* ---------- PEM sections (rustls-pki-types shape) ---------- *)

(* SectionKind as classified by rustls-pki-types from the
   BEGIN label; unknown labels are Other and skipped by
   the custom-CA fold like every non-certificate kind. *)
type section_kind =
  | Section_certificate
  | Section_crl
  | Section_private_key
  | Section_rsa_private_key
  | Section_ec_private_key
  | Section_encrypted_private_key
  | Section_public_key
  | Section_certificate_request
  | Section_other of string

let section_kind_of_label = function
  | "CERTIFICATE" -> Section_certificate
  | "X509 CRL" -> Section_crl
  | "PRIVATE KEY" -> Section_private_key
  | "RSA PRIVATE KEY" -> Section_rsa_private_key
  | "EC PRIVATE KEY" -> Section_ec_private_key
  | "ENCRYPTED PRIVATE KEY" -> Section_encrypted_private_key
  | "PUBLIC KEY" -> Section_public_key
  | "CERTIFICATE REQUEST" -> Section_certificate_request
  | label -> Section_other label

let section_kind_to_string = function
  | Section_certificate -> "CERTIFICATE"
  | Section_crl -> "X509 CRL"
  | Section_private_key -> "PRIVATE KEY"
  | Section_rsa_private_key -> "RSA PRIVATE KEY"
  | Section_ec_private_key -> "EC PRIVATE KEY"
  | Section_encrypted_private_key -> "ENCRYPTED PRIVATE KEY"
  | Section_public_key -> "PUBLIC KEY"
  | Section_certificate_request -> "CERTIFICATE REQUEST"
  | Section_other label -> label

(* pem::Error shape.  Display wording of the non-
   NoItemsFound variants is the pinned crate's; it is
   registered pending (r19-pem-error-display) and the
   detail strings here are the semantic names, never
   presented as byte-verified. *)
type pem_error =
  | Pem_no_items_found
  | Pem_missing_section_end of string
  | Pem_illegal_section_end of string * string
  | Pem_base64 of base64_error

let pem_error_to_string = function
  | Pem_no_items_found -> "no items found"
  | Pem_missing_section_end label ->
      "missing section end: " ^ label
  | Pem_illegal_section_end (expected, found) ->
      Printf.sprintf "illegal section end: expected %s, found %s"
        expected found
  | Pem_base64 e -> base64_error_to_string e

type pem_section = { ps_kind : section_kind; ps_der : string }

let starts_with s prefix =
  let n = String.length s and m = String.length prefix in
  n >= m && String.sub s 0 m = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let trim_line s =
  let n = String.length s in
  let lo = ref 0 and hi = ref (n - 1) in
  while !lo < n && (s.[!lo] = ' ' || s.[!lo] = '\t' || s.[!lo] = '\r')
  do
    incr lo
  done;
  while !hi >= !lo && (s.[!hi] = ' ' || s.[!hi] = '\t' || s.[!hi] = '\r')
  do
    decr hi
  done;
  if !hi < !lo then "" else String.sub s !lo (!hi - !lo + 1)

let begin_label line =
  if starts_with line "-----BEGIN " && ends_with line "-----" then
    Some (String.sub line 11 (String.length line - 16))
  else None

let end_label line =
  if starts_with line "-----END " && ends_with line "-----" then
    Some (String.sub line 9 (String.length line - 14))
  else None

(* Section iterator as a fold result: sections in order,
   stopping at the first error (upstream returns the
   error from the iterator and parse_certificates bails
   with it immediately, discarding earlier sections).
   Text outside sections is ignored; header lines inside
   a section (Key: Value, RFC 1421 style) are not part of
   the rustls-pki-types grammar and fail base64 decode
   via the ':' byte, unlike the effects summary. *)
let pem_sections text =
  let lines = String.split_on_char '\n' text in
  let rec outside acc = function
    | [] -> Ok (List.rev acc)
    | raw :: rest -> (
        let line = trim_line raw in
        match begin_label line with
        | Some label -> inside acc label (Buffer.create 256) rest
        | None -> outside acc rest)
  and inside acc label body = function
    | [] -> Error (Pem_missing_section_end label)
    | raw :: rest -> (
        let line = trim_line raw in
        match end_label line with
        | Some found ->
            if found <> label then
              Error (Pem_illegal_section_end (label, found))
            else
              (match base64_decode (Buffer.contents body) with
               | Error e -> Error (Pem_base64 e)
               | Ok der ->
                   outside
                     ({ ps_kind = section_kind_of_label label;
                        ps_der = der }
                      :: acc)
                     rest)
        | None ->
            Buffer.add_string body line;
            inside acc label body rest)
  in
  outside [] lines

(* ---------- NormalizedPem ---------- *)

type normalized_pem =
  | Normalized_standard of string
  | Normalized_trusted of string

let replace_all text needle replacement =
  let n = String.length text and m = String.length needle in
  if m = 0 then text
  else
    let buf = Buffer.create n in
    let rec loop i =
      if i >= n then ()
      else if i + m <= n && String.sub text i m = needle then begin
        Buffer.add_string buf replacement;
        loop (i + m)
      end
      else begin
        Buffer.add_char buf text.[i];
        loop (i + 1)
      end
    in
    loop 0;
    Buffer.contents buf

let contains_sub text needle =
  let n = String.length text and m = String.length needle in
  let rec loop i =
    if i + m > n then false
    else if String.sub text i m = needle then true
    else loop (i + 1)
  in
  m = 0 || loop 0

(* from_pem_data: lossy UTF-8 first, then the substring
   trigger.  A comment merely mentioning the trusted
   label flips the whole bundle into the trusted branch
   (and therefore into DER trimming); transcribed as-is. *)
let normalized_pem_of_data ~source_env ~path pem_data =
  let pem = FingerprintPrecision.utf8_lossy pem_data in
  if contains_sub pem "TRUSTED CERTIFICATE" then
    let rewritten =
      replace_all
        (replace_all pem "BEGIN TRUSTED CERTIFICATE"
           "BEGIN CERTIFICATE")
        "END TRUSTED CERTIFICATE" "END CERTIFICATE"
    in
    ( Normalized_trusted rewritten,
      [ log_event Log_info
          "normalizing OpenSSL TRUSTED CERTIFICATE labels in \
           custom CA bundle"
          [ ("source_env", source_env); ("ca_path", path) ] ] )
  else (Normalized_standard pem, [])

let normalized_pem_contents = function
  | Normalized_standard s | Normalized_trusted s -> s

let normalized_pem_is_trusted = function
  | Normalized_trusted _ -> true
  | Normalized_standard _ -> false

(* ---------- DER first item (exact) ---------- *)

(* der_item_length: tag byte unchecked, length octet at
   index 1.  Short form (< 0x80) is the content length;
   long form low 7 bits count the length octets, zero
   count is the indefinite form and rejected.  Content
   length accumulates with checked mul-256/add against
   usize (modelled with int64 and an explicit overflow
   gate; the effects body wrongly capped the count at
   4).  Total must fit inside the input. *)
let der_item_length der =
  let n = String.length der in
  if n < 2 then None
  else
    let length_octet = Char.code der.[1] in
    if length_octet land 0x80 = 0 then
      let total = 2 + length_octet in
      if total <= n then Some total else None
    else
      let count = length_octet land 0x7f in
      if count = 0 then None
      else if 2 + count > n then None
      else
        let rec accumulate i acc =
          if i = count then Some acc
          else
            let byte = Int64.of_int (Char.code der.[2 + i]) in
            (* checked_mul(256) then checked_add(byte) *)
            if acc > Int64.div Int64.max_int 256L then None
            else
              let shifted = Int64.mul acc 256L in
              if shifted > Int64.sub Int64.max_int byte then None
              else accumulate (i + 1) (Int64.add shifted byte)
        in
        match accumulate 0 0L with
        | None -> None
        | Some content_length ->
            let header = Int64.of_int (2 + count) in
            if content_length > Int64.sub Int64.max_int header then
              None
            else
              let total = Int64.add header content_length in
              if total <= Int64.of_int n then
                Some (Int64.to_int total)
              else None

let first_der_item der =
  match der_item_length der with
  | Some length -> Some (String.sub der 0 length)
  | None -> None

(* certificate_der: standard branch verbatim, trusted
   branch trimmed to the first DER item. *)
let certificate_der normalized der =
  match normalized with
  | Normalized_standard _ -> Some der
  | Normalized_trusted _ -> first_der_item der

(* ---------- parse_certificates fold ---------- *)

type bundle = Effects.configured_ca_bundle

let invalid_ca_file bundle detail =
  Effects.Ca_invalid_file (bundle, detail)

(* pem_parse_error: NoItemsFound gets its own detail,
   every other pem error is prefixed. *)
let pem_parse_error bundle error =
  let detail =
    match error with
    | Pem_no_items_found -> "no certificates found in PEM file"
    | other -> "failed to parse PEM file: " ^ pem_error_to_string other
  in
  invalid_ca_file bundle detail

let trusted_extract_detail =
  "failed to extract certificate data from TRUSTED \
   CERTIFICATE: invalid DER length"

type parse_outcome = {
  po_certificates : string list; (* DER bytes, in order *)
  po_logs : log_event list;
}

(* The fold over sections with injected file content:
   [file] is Error io-message for the read failure
   (ReadCaFile, kind preserved) or Ok bytes.  CRL
   sections log once; other kinds skip silently; the
   first section error bails the whole load, including
   a malformed CRL (known upstream limitation). *)
let parse_certificates bundle file =
  match file with
  | Error io_message ->
      Error (Effects.Ca_read_file (bundle, io_message), [])
  | Ok pem_data -> (
      let normalized, logs =
        normalized_pem_of_data
          ~source_env:bundle.Effects.cab_source_env
          ~path:bundle.Effects.cab_path pem_data
      in
      match pem_sections (normalized_pem_contents normalized) with
      | Error e -> Error (pem_parse_error bundle e, logs)
      | Ok sections ->
          let rec fold certificates logged_crl logs = function
            | [] ->
                if certificates = [] then
                  Error
                    ( pem_parse_error bundle Pem_no_items_found,
                      logs )
                else
                  Ok
                    { po_certificates = List.rev certificates;
                      po_logs = logs }
            | section :: rest -> (
                match section.ps_kind with
                | Section_certificate -> (
                    match certificate_der normalized section.ps_der with
                    | Some der ->
                        fold (der :: certificates) logged_crl logs
                          rest
                    | None ->
                        Error
                          ( invalid_ca_file bundle
                              trusted_extract_detail,
                            logs ))
                | Section_crl when not logged_crl ->
                    let event =
                      log_event Log_info
                        "ignoring X509 CRL entries found in custom \
                         CA bundle"
                        [ ("source_env",
                           bundle.Effects.cab_source_env);
                          ("ca_path", bundle.Effects.cab_path) ]
                    in
                    fold certificates true (logs @ [ event ]) rest
                | _ -> fold certificates logged_crl logs rest)
          in
          fold [] false logs sections)

(* load_certificates: success/failure info/warn logs wrap
   the parse; the error itself propagates unchanged. *)
let load_certificates bundle file =
  match parse_certificates bundle file with
  | Ok outcome ->
      let event =
        log_event Log_info "loaded certificates from custom CA bundle"
          [ ("source_env", bundle.Effects.cab_source_env);
            ("ca_path", bundle.Effects.cab_path);
            ( "certificate_count",
              string_of_int (List.length outcome.po_certificates) ) ]
      in
      Ok { outcome with po_logs = outcome.po_logs @ [ event ] }
  | Error (error, logs) ->
      let event =
        log_event Log_warn "failed to load custom CA bundle"
          [ ("source_env", bundle.Effects.cab_source_env);
            ("ca_path", bundle.Effects.cab_path);
            ("error", Effects.custom_ca_error_display error) ]
      in
      Error (error, logs @ [ event ])

(* ---------- reqwest registration fold ---------- *)

type builder_facts = {
  bf_register : int -> string -> (unit, string) result;
  (* 1-based index, DER -> reqwest Certificate::from_der *)
  bf_build : (unit, string) result;
  bf_no_proxy : bool; (* subprocess-tests variant *)
}

type client_outcome = {
  co_force_rustls : bool;
  co_no_proxy : bool;
  co_registered : int;
  co_logs : log_event list;
}

(* build_reqwest_client_with_env: bundle configured ->
   ensure provider, info log, use_rustls_tls, load, fold
   registrations (first failure = RegisterCertificate
   with 1-based index, warn log), build (failure =
   BuildClientWithCustomCa, warn log).  No bundle ->
   system-roots info log with both configured flags
   false, build as-is (failure =
   BuildClientWithSystemRoots).  The subprocess-tests
   entry point is this same fold with no_proxy applied
   to the builder first; it does not change CA logic. *)
let build_reqwest_client ~env ~file facts =
  match Effects.configured_ca_bundle env with
  | None -> (
      let event =
        log_event Log_info
          "using system root certificates because no CA override \
           environment variable was selected"
          [ ("codex_ca_certificate_configured", "false");
            ("ssl_cert_file_configured", "false") ]
      in
      match facts.bf_build with
      | Ok () ->
          Ok
            { co_force_rustls = false;
              co_no_proxy = facts.bf_no_proxy; co_registered = 0;
              co_logs = [ event ] }
      | Error source ->
          let warn =
            log_event Log_warn
              "failed to build client while using system root \
               certificates"
              [ ("error", source) ]
          in
          Error
            ( Effects.Ca_build_client_with_system_roots source,
              [ event; warn ] ))
  | Some bundle -> (
      let event =
        log_event Log_info
          "building HTTP client with rustls backend for custom CA \
           bundle"
          [ ("source_env", bundle.Effects.cab_source_env);
            ("ca_path", bundle.Effects.cab_path) ]
      in
      match load_certificates bundle file with
      | Error (error, logs) -> Error (error, event :: logs)
      | Ok outcome ->
          let rec register index logs = function
            | [] -> Ok (index - 1, logs)
            | der :: rest -> (
                match facts.bf_register index der with
                | Ok () -> register (index + 1) logs rest
                | Error source ->
                    let warn =
                      log_event Log_warn
                        "failed to register CA certificate"
                        [ ("source_env",
                           bundle.Effects.cab_source_env);
                          ("ca_path", bundle.Effects.cab_path);
                          ("certificate_index", string_of_int index);
                          ("error", source) ]
                    in
                    Error
                      ( Effects.Ca_register_certificate
                          (bundle, index, source),
                        logs @ [ warn ] ))
          in
          match register 1 (event :: outcome.po_logs) outcome.po_certificates with
          | Error e -> Error e
          | Ok (registered, logs) -> (
              match facts.bf_build with
              | Ok () ->
                  Ok
                    { co_force_rustls = true;
                      co_no_proxy = facts.bf_no_proxy;
                      co_registered = registered; co_logs = logs }
              | Error source ->
                  let warn =
                    log_event Log_warn
                      "failed to build client after loading custom \
                       CA bundle"
                      [ ("source_env",
                         bundle.Effects.cab_source_env);
                        ("ca_path", bundle.Effects.cab_path);
                        ("error", source) ]
                  in
                  Error
                    ( Effects.Ca_build_client_with_custom_ca
                        (bundle, source),
                      logs @ [ warn ] )))

(* ---------- rustls registration fold ---------- *)

type root_store = { rs_native : int; rs_added : int }
(* counts only: native roots cloned, bundle certs added *)

(* build_rustls_root_store: clone native roots, then add
   each bundle certificate; first refusal =
   RegisterRustlsCertificate (1-based), warn log. *)
let build_rustls_root_store_ders ~native_count ~bundle ~file ~add =
  match bundle with
  | None -> Ok (({ rs_native = native_count; rs_added = 0 }, []), [])
  | Some bundle -> (
      match load_certificates bundle file with
      | Error e -> Error e
      | Ok outcome ->
          let rec fold index logs = function
            | [] ->
                Ok
                  ( ( { rs_native = native_count;
                        rs_added = index - 1 },
                      outcome.po_certificates ),
                    logs )
            | der :: rest -> (
                match add index der with
                | Ok () -> fold (index + 1) logs rest
                | Error source ->
                    let warn =
                      log_event Log_warn
                        "failed to register CA certificate in rustls \
                         root store"
                        [ ("source_env",
                           bundle.Effects.cab_source_env);
                          ("ca_path", bundle.Effects.cab_path);
                          ("certificate_index", string_of_int index);
                          ("error", source) ]
                    in
                    Error
                      ( Effects.Ca_register_rustls_certificate
                          (bundle, index, source),
                        logs @ [ warn ] ))
          in
          fold 1 outcome.po_logs outcome.po_certificates)

let build_rustls_root_store ~native_count ~bundle ~file ~add =
  match build_rustls_root_store_ders ~native_count ~bundle ~file ~add with
  | Ok ((store, _ders), logs) -> Ok (store, logs)
  | Error e -> Error e

(* maybe_ vs always_: without a bundle maybe_ returns
   None (websocket callers keep the default connector)
   and never touches native roots; always_ builds the
   native-roots config regardless.  With a bundle both
   build native+bundle and report enable_sni true (the
   ClientConfig builder default the upstream test
   asserts). *)
type rustls_config = {
  rc_store : root_store;
  rc_bundle_ders : string list;
  rc_enable_sni : bool;
  rc_no_client_auth : bool;
}

let maybe_build_rustls_config ~env ~native_count ~file ~add =
  match Effects.configured_ca_bundle env with
  | None -> Ok (None, [])
  | Some bundle -> (
      match
        build_rustls_root_store_ders ~native_count
          ~bundle:(Some bundle) ~file ~add
      with
      | Error e -> Error e
      | Ok ((store, ders), logs) ->
          Ok
            ( Some
                { rc_store = store; rc_bundle_ders = ders;
                  rc_enable_sni = true; rc_no_client_auth = true },
              logs ))

let build_rustls_config_always ~env ~native_count ~file ~add =
  let bundle = Effects.configured_ca_bundle env in
  match
    build_rustls_root_store_ders ~native_count ~bundle ~file ~add
  with
  | Error e -> Error e
  | Ok ((store, ders), logs) ->
      Ok
        ( { rc_store = store; rc_bundle_ders = ders;
            rc_enable_sni = true; rc_no_client_auth = true },
          logs )

(* has_custom_trust re-issued over presence facts: empty
   CODEX_CA_CERTIFICATE does not count, mere presence
   (var_os, empty counts) of either SSL variable does.
   The env map here carries presence as Some "". *)
let has_custom_trust19 env = Effects.has_custom_trust env

(* ---------- native_roots loader ---------- *)

(* load(): SSL presence forces a fresh load_roots per
   call (rustls-native-certs treats them as overrides);
   otherwise the coalescing loader runs. *)
let native_roots_fresh_read env =
  List.mem_assoc Effects.ssl_cert_file_env env
  || List.mem_assoc Effects.ssl_cert_dir_env env

type loader_state =
  | Loader_idle
  | Loader_in_flight of int (* load generation *)
  | Loader_poisoned of int option
(* poisoned mutex: into_inner recovers the inner Weak *)

type loader_decision =
  | Join_in_flight of int
  | Start_load of int
  | Fresh_load (* SSL override: bypass the loader *)

(* One load() call against the loader state.  Joining
   requires the in-flight OnceLock to still be empty
   (filter get().is_none()); a completed-but-not-yet-
   dropped cell starts a new load, which is why later
   callers always reload.  Poison recovers the same
   inner value and then decides identically. *)
let loader_decide ~env ~state ~in_flight_empty ~next_generation =
  if native_roots_fresh_read env then (Fresh_load, state)
  else
    let inner =
      match state with
      | Loader_idle -> None
      | Loader_in_flight generation -> Some generation
      | Loader_poisoned inner -> inner
    in
    match inner with
    | Some generation when in_flight_empty ->
        (Join_in_flight generation, Loader_in_flight generation)
    | _ ->
        ( Start_load next_generation,
          Loader_in_flight next_generation )

(* load_roots: errors warn with count only; parsable
   certificates register, unparsable are dropped by
   add_parsable_certificates whose added count upstream
   ignores. *)
type native_load_facts = {
  nlf_certs : string list;
  nlf_errors : string list;
  nlf_parsable : string -> bool;
}

let load_roots facts =
  let logs =
    if facts.nlf_errors = [] then []
    else
      [ log_event Log_warn
          "encountered errors while loading native root \
           certificates"
          [ ( "native_root_error_count",
              string_of_int (List.length facts.nlf_errors) ) ] ]
  in
  let added =
    List.length (List.filter facts.nlf_parsable facts.nlf_certs)
  in
  ({ rs_native = added; rs_added = 0 }, logs)

(* ---------- macOS PlatformTrust ---------- *)

let trust_domain_user = 0
let trust_domain_admin = 1
let trust_domain_system = 2
let err_sec_no_trust_settings = -25263

type trust_domain_fact = {
  tdf_status : int;
  tdf_data : string option;
}

(* trust_settings: status 0 with data = the bytes;
   -25263 = empty domain; anything else (including 0
   with null data) = None. *)
let trust_settings fact =
  match (fact.tdf_status, fact.tdf_data) with
  | 0, Some data -> Some data
  | status, _ when status = err_sec_no_trust_settings -> Some ""
  | _ -> None

type platform_trust = {
  pt_user : string;
  pt_admin : string;
  pt_system : string;
}

(* platform_trust: all three domains or None; equality
   compares each domain separately (pool reuse key). *)
let platform_trust ~user ~admin ~system =
  match (trust_settings user, trust_settings admin, trust_settings system) with
  | Some u, Some a, Some s ->
      Some { pt_user = u; pt_admin = a; pt_system = s }
  | _ -> None

let platform_trust_equal a b =
  a.pt_user = b.pt_user && a.pt_admin = b.pt_admin
  && a.pt_system = b.pt_system

let live19_remaining_long_tail =
  [ "pem::Error Display wording at the pinned \
     rustls-pki-types: crate golden, cfg-75";
    "real reqwest/rustls certificate registration \
     verdicts (DER validity): platform/crate capture, \
     cfg-76";
    "native root store contents per platform + macOS \
     SecTrustSettings bytes: platform capture, cfg-77";
    "integrator swap of Codex_config_ecma_regexp_json_rendering pem_blocks \
     / der_first_item_length call sites to this body" ]

(* ---------- fresh file reads (custom_ca.rs entry points) ---------- *)

(* Every build re-reads the bundle file: a replaced bundle
   takes effect on the next build, an emptied one is
   InvalidCaFile, a removed one is ReadCaFile.  Nothing
   is cached between builds. *)
let read_bundle_file bundle =
  try
    let ic = open_in_bin bundle.Effects.cab_path in
    let contents =
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic))
    in
    Ok contents
  with Sys_error message -> Error message

let build_reqwest_client_from_env_files ~env ~register ~build ~no_proxy =
  let file =
    match Effects.configured_ca_bundle env with
    | Some bundle -> read_bundle_file bundle
    | None -> Ok ""
  in
  build_reqwest_client ~env ~file
    { bf_register = register; bf_build = build; bf_no_proxy = no_proxy }

let maybe_build_rustls_config_from_env_files ~env ~native_count ~add =
  let file =
    match Effects.configured_ca_bundle env with
    | Some bundle -> read_bundle_file bundle
    | None -> Ok ""
  in
  maybe_build_rustls_config ~env ~native_count ~file ~add

let build_rustls_client_config_from_bundle ~native_count ~bundle ~add =
  match
    build_rustls_root_store_ders ~native_count ~bundle:(Some bundle)
      ~file:(read_bundle_file bundle) ~add
  with
  | Error e -> Error e
  | Ok ((store, ders), logs) ->
      Ok
        ( { rc_store = store; rc_bundle_ders = ders;
            rc_enable_sni = true; rc_no_client_auth = true },
          logs )

(* ---------- native_roots coalescing loader本体 ---------- *)

(* NativeRootsLoader::load: overlapping callers share one
   in-flight load (the Weak<OnceLock> upgrade filtered on
   still-empty); a completed load is never reused, even
   while its result is alive; a panicking load leaves the
   cell empty so later callers retry instead of reading a
   poisoned store.  SSL_CERT_FILE/SSL_CERT_DIR presence
   bypasses coalescing with a fresh load per call. *)
type native_roots_cell = {
  mutable nrc_state :
    [ `Loading | `Done of root_store | `Failed ];
}

type native_roots_loader = {
  nrl_mutex : Mutex.t;
  nrl_cond : Condition.t;
  mutable nrl_in_flight : native_roots_cell option;
}

let native_roots_loader_new () =
  { nrl_mutex = Mutex.create (); nrl_cond = Condition.create ();
    nrl_in_flight = None }

let native_roots_load loader ~env load =
  if native_roots_fresh_read env then load ()
  else
    let rec attempt () =
      Mutex.lock loader.nrl_mutex;
      match loader.nrl_in_flight with
      | Some cell -> (
          while cell.nrc_state = `Loading do
            Condition.wait loader.nrl_cond loader.nrl_mutex
          done;
          match cell.nrc_state with
          | `Done store ->
              Mutex.unlock loader.nrl_mutex;
              store
          | `Failed | `Loading ->
              (* The leader panicked: this caller retries as
                 a fresh load rather than inheriting it. *)
              Mutex.unlock loader.nrl_mutex;
              attempt ())
      | None ->
          let cell = { nrc_state = `Loading } in
          loader.nrl_in_flight <- Some cell;
          Mutex.unlock loader.nrl_mutex;
          (match load () with
           | store ->
               Mutex.lock loader.nrl_mutex;
               cell.nrc_state <- `Done store;
               loader.nrl_in_flight <- None;
               Condition.broadcast loader.nrl_cond;
               Mutex.unlock loader.nrl_mutex;
               store
           | exception exn ->
               Mutex.lock loader.nrl_mutex;
               cell.nrc_state <- `Failed;
               loader.nrl_in_flight <- None;
               Condition.broadcast loader.nrl_cond;
               Mutex.unlock loader.nrl_mutex;
               raise exn)
    in
    attempt ()
