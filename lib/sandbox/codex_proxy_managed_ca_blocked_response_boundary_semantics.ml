(* Proxy managed-CA / blocked-response boundary semantics,
   completeness deepening round 81 (sandbox line).

   Upstream: network-proxy/src/certs.rs, reasons.rs,
   responses.rs and process_log_metadata.rs at 52baeae.
   Earlier rounds transcribed these into
   Codex_proxy_launch_decision_semantics (certs lifecycle),
   Codex_mitm_forwarding_engine (artifact fragments),
   Codex_proxy_attribution and Codex_http_proxy_accept_semantics
   (reasons/responses) and Codex_network_proxy (CA env keys);
   this round re-embodies the boundary algebra under upstream
   names, cross-checking the production copies.  No certificate
   is issued, no key is read from the host and no socket opens.
   platform_verified = false.

   52 bodies: certs 36, reasons/responses 12,
   process_log_metadata 4.

   Production fail-open deviations fixed this round:
   (1) The mitm-forwarding blocked_text_response body was the
   raw reason spelling ("mitm_hook_denied") instead of
   responses.rs blocked_message; it now renders the message
   table.  (2) Its read_external_ca_file_decision accepted a
   group/other-readable private key, a symlinked file and a
   non-unix private file, and worded regular-file/size errors
   wrong; it now mirrors read_external_ca_file (O_NOFOLLOW,
   regular file, exceeds 1048576 bytes, mode & 0o077 == 0,
   unverifiable mode fails closed, non-unix private refused).
   (3) Its managed_ca_artifact_name truncated the content hash
   to 16 hex chars and is_generated_artifact_name accepted any
   ca-*.pem, so prune_decision would remove a user ca-user.pem
   that upstream preserves; names carry the full sha256 and
   recognition requires exactly 64 hex digits.  (4) The
   launch-decision read_external_ca_file followed symlinks
   (no O_NOFOLLOW arm) and treated an unverifiable private-key
   mode as acceptable; both fail closed now.  (5) Its
   pem_blocks accepted any PEM block, so a PRIVATE KEY block
   in a startup bundle became a trust root re-encoded as a
   CERTIFICATE, and base64_decode silently filtered junk bytes
   into a valid root; only CERTIFICATE / TRUSTED CERTIFICATE
   blocks parse and junk is a parse error.  (6) Its
   is_ip_literal called 999.999.999.999 and example.com:443 IP
   SANs; it now uses the domain-matcher IpAddr parse.  (7)
   Both der_item_length copies wrapped on huge long-form
   lengths (and the engine copy rejected >4 length octets
   upstream accepts); checked arithmetic, overflow is None.
   (8) certificate_pem emitted a blank line for empty DER.

   Upstream allowances kept exactly, never tightened: a
   disabled/unknown reason still renders blocked-by-policy, an
   inherited generated bundle is skipped only when current, a
   startup bundle may mix TRUSTED CERTIFICATE with a private
   key block (key ignored, cert kept), child-only CA keys are
   preserved for the child but never imported as proxy roots,
   empty CA env values are dropped from startup values but
   kept by ca_env_from_process, and process-log metadata is
   correlation only, never authorization.  Registered subset:
   rcgen/rustls parsing, native root contents, lock timing and
   rama builder failure enter as host inputs.  ococ overlap
   registered only: ococ has no network-proxy CA code. *)

let platform_verified = false

module L = Codex_proxy_launch_decision_semantics
module M = Codex_mitm_forwarding_engine
module A = Codex_proxy_attribution
module H = Codex_http_proxy_accept_semantics
module N = Codex_network_proxy

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub s sub =
  let ls = String.length s and ln = String.length sub in
  let rec go i = i + ln <= ls && (String.sub s i ln = sub || go (i + 1)) in
  ln = 0 || go 0

(* ---- certs.rs constants / env keys (36 bodies) ---- *)

let max_external_ca_file_bytes = 1024 * 1024
let managed_mitm_ca_dir = "proxy"
let managed_mitm_ca_artifact_lock = ".artifacts.lock"
let managed_mitm_ca_cert_prefix = "ca"
let managed_mitm_ca_trust_bundle_prefix = "ca-bundle"
let managed_mitm_external_ca_dir = "external"
let ssl_cert_dir_env_key = "SSL_CERT_DIR"

let custom_ca_env_keys =
  [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE"; "REQUESTS_CA_BUNDLE";
    "CURL_CA_BUNDLE"; "NODE_EXTRA_CA_CERTS"; "GIT_SSL_CAINFO";
    "CARGO_HTTP_CAINFO"; "PIP_CERT"; "BUNDLE_SSL_CA_CERT";
    "npm_config_cafile"; "NPM_CONFIG_CAFILE" ]

let child_only_ca_env_keys =
  [ "CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE"; "DENO_CERT" ]

(* ca_env_from_process: custom keys + SSL_CERT_DIR, empty kept. *)
let ca_env_from_process env =
  (custom_ca_env_keys @ [ ssl_cert_dir_env_key ])
  |> List.filter_map (fun key ->
         match List.assoc_opt key env with
         | Some value -> Some (key, value)
         | None -> None)

(* startup_ca_file_env_values: custom keys only, empty dropped. *)
let startup_ca_file_env_values env =
  custom_ca_env_keys
  |> List.filter_map (fun key ->
         match List.assoc_opt key env with
         | Some value when value <> "" -> Some (key, value)
         | _ -> None)

let startup_cert_dir env =
  match List.assoc_opt ssl_cert_dir_env_key env with
  | Some value when value <> "" -> Some value
  | _ -> None

(* load_from_files private-key line scan: trim, BEGIN prefix,
   PRIVATE KEY----- anywhere on the line. *)
let certificate_pem_contains_private_key pem =
  String.split_on_char '\n' pem
  |> List.exists (fun line ->
         let line = String.trim line in
         starts_with "-----BEGIN " line
         && contains_sub line "PRIVATE KEY-----")

let external_ca_absolute_errors =
  ( "network.mitm_ca.certificate_file must be an absolute path",
    "network.mitm_ca.private_key_file must be an absolute path" )

(* read_external_ca_file decision algebra. *)
let read_external_ca_file_decision ~is_unix ~is_symlink ~is_file
    ~size_bytes ~private_ ~mode field =
  if private_ && not is_unix then
    Error
      (field
       ^ " is not supported on this platform because private-file \
          permissions cannot be verified")
  else if is_unix && is_symlink then Error ("failed to open " ^ field)
  else if not is_file then Error (field ^ " must be a regular file")
  else if size_bytes > max_external_ca_file_bytes then
    Error
      (Printf.sprintf "%s exceeds %d bytes" field
         max_external_ca_file_bytes)
  else if
    private_
    && (match mode with Some m -> m land 0o077 <> 0 | None -> true)
  then Error (field ^ " must not be accessible by group or other users")
  else Ok ()

(* issue_host_certificate_pem SAN selection. *)
let host_san_kind host =
  if L.is_ip_literal host then `Ip_address else `Dns_name

let host_certificate_usages =
  ( [ "ServerAuth" ], [ "DigitalSignature"; "KeyEncipherment" ] )

let tls_alpn_protocols = [ "h2"; "http/1.1" ]

let generate_ca_params =
  ( "Ca(BasicConstraints::Unconstrained)",
    [ "KeyCertSign"; "DigitalSignature"; "KeyEncipherment" ],
    "network_proxy MITM CA", "PKCS_ECDSA_P256_SHA256" )

(* Artifact naming: full sha256 hex, 64-hex recognition. *)
let artifact_name prefix contents = M.managed_ca_artifact_name prefix contents

let is_generated_artifact_name ~prefix name =
  M.is_generated_artifact_name ~prefix name

let managed_ca_certificate_lock_path path =
  L.managed_ca_certificate_lock_path path

(* der_item_length / first_der_item, checked arithmetic. *)
let der_item_length der = L.der_item_length der
let first_der_item der = L.first_der_item der

(* push_certificate_pem shape via the launch copy. *)
let push_certificate_pem bundle der = L.push_certificate_pem bundle der

(* read_ca_certificates over an in-memory probe. *)
let probe_with_files files =
  { L.local_ca_probe with
    L.read_file =
      (fun path ->
        match List.assoc_opt path files with
        | Some contents -> Ok contents
        | None -> Error "not found");
    is_regular_file = (fun path -> List.mem_assoc path files);
    is_symlink = (fun _ -> false);
    file_mode = (fun _ -> Some 0o600);
    codex_home = Ok "/home/u/.codex" }

let read_ca_certificates files path =
  L.read_ca_certificates (probe_with_files files) path

(* load_platform_and_startup retain algebra: managed cert and
   duplicates removed, first occurrence kept. *)
let retain_root_certificates ~managed_der certs =
  let seen = ref [] in
  List.filter
    (fun cert ->
      cert <> managed_der && not (List.mem cert !seen)
      && (seen := cert :: !seen; true))
    certs

(* split_paths: colon-separated, empty entries carry no certs. *)
let split_paths value = L.split_paths value

(* managed_mitm_ca_from_env key order: custom then child-only. *)
let managed_ca_env_key_order = custom_ca_env_keys @ child_only_ca_env_keys

(* prune algebra: only generated names are removable, active
   leases and user files are kept. *)
let prune_decision ~active_names name =
  M.prune_decision ~active_names name

(* write_atomic_create_new_or_reuse decision algebra. *)
let reuse_decision ~is_symlink ~existing ~contents =
  if is_symlink then `Refuse_symlink
  else
    match existing with
    | Some bytes when bytes = contents -> `Reuse
    | Some _ -> `Refuse_mismatched
    | None -> `Create_new

let persist_modes = (0o644, 0o600) (* artifacts, lock files *)

(* ---- reasons.rs / responses.rs (12 bodies) ---- *)

let reason_denied = "denied"
let reason_method_not_allowed = "method_not_allowed"
let reason_mitm_hook_denied = "mitm_hook_denied"
let reason_mitm_required = "mitm_required"
let reason_not_allowed = "not_allowed"
let reason_not_allowed_local = "not_allowed_local"
let reason_policy_denied = "policy_denied"
let reason_proxy_disabled = "proxy_disabled"
let reason_unix_socket_unsupported = "unix_socket_unsupported"

let all_reasons =
  [ reason_denied; reason_method_not_allowed; reason_mitm_hook_denied;
    reason_mitm_required; reason_not_allowed; reason_not_allowed_local;
    reason_policy_denied; reason_proxy_disabled;
    reason_unix_socket_unsupported ]

let blocked_header_value reason = A.blocked_header_value reason
let blocked_message reason = A.blocked_message reason

type blocked_response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

let blocked_text_response reason =
  { status = 403;
    headers =
      [ ("content-type", "text/plain");
        ("x-proxy-error", blocked_header_value reason) ];
    body = blocked_message reason }

(* blocked_message_with_policy ignores details reason/host. *)
let blocked_message_with_policy reason _details_reason _details_host =
  blocked_message reason

let blocked_text_response_with_policy reason details_reason details_host =
  { (blocked_text_response reason) with
    body = blocked_message_with_policy reason details_reason details_host }

let text_response status body =
  { status; headers = [ ("content-type", "text/plain") ]; body }

let json_response ~serialize_ok body =
  if serialize_ok then
    { status = 200;
      headers = [ ("content-type", "application/json") ];
      body }
  else
    { status = 200;
      headers = [ ("content-type", "application/json") ];
      body = "{}" }

let blocked_fallback_body = "blocked"

(* ---- process_log_metadata.rs (4 bodies) ---- *)

type executor_log_identity = {
  environment_id : string;
  registration_id : string;
}

type process_log_metadata = {
  thread_id : string option;
  tool_call_id : string option;
  executor_identity : executor_log_identity option;
}

let default_process_log_metadata =
  { thread_id = None; tool_call_id = None; executor_identity = None }

let clone_process_log_metadata m = { m with thread_id = m.thread_id }

(* Correlation only: metadata never authorizes a request. *)
let metadata_authorizes _m = false

let executor_identity_of ~environment_id ~registration_id =
  { environment_id; registration_id }

(* ---- negative / constraint probes (52) ---- *)

type probe = { probe_name : string; probe_passed : bool }

let cert_pem der_b64 =
  "-----BEGIN CERTIFICATE-----\n" ^ der_b64
  ^ "\n-----END CERTIFICATE-----\n"

let key_pem =
  "-----BEGIN PRIVATE KEY-----\nAAEC\n-----END PRIVATE KEY-----\n"

let negative_probes =
  let dec = read_external_ca_file_decision in
  let field = "network.mitm_ca.private_key_file" in
  [ { probe_name = "ca-env-keys-exact";
      probe_passed =
        custom_ca_env_keys = L.custom_ca_env_keys
        && custom_ca_env_keys = N.custom_ca_env_keys
        && child_only_ca_env_keys = L.child_only_ca_env_keys
        && List.length custom_ca_env_keys = 11 };
    { probe_name = "ca-env-from-process-keeps-empty";
      probe_passed =
        ca_env_from_process
          [ ("SSL_CERT_FILE", ""); ("SSL_CERT_DIR", "/certs");
            ("DENO_CERT", "/deno.pem") ]
        = [ ("SSL_CERT_FILE", ""); ("SSL_CERT_DIR", "/certs") ]
        && ca_env_from_process [ ("SSL_CERT_FILE", "") ]
           = L.ca_env_from_process [ ("SSL_CERT_FILE", "") ] };
    { probe_name = "startup-values-drop-empty-and-child-only";
      probe_passed =
        startup_ca_file_env_values
          [ ("SSL_CERT_FILE", ""); ("DENO_CERT", "/d.pem");
            ("CURL_CA_BUNDLE", "/c.pem") ]
        = [ ("CURL_CA_BUNDLE", "/c.pem") ]
        && startup_cert_dir [ ("SSL_CERT_DIR", "") ] = None
        && startup_cert_dir [ ("SSL_CERT_DIR", "/a:/b") ]
           = Some "/a:/b" };
    { probe_name = "cert-pem-private-key-line-detected";
      probe_passed =
        certificate_pem_contains_private_key
          (cert_pem "AAEC" ^ key_pem)
        && certificate_pem_contains_private_key
             "  -----BEGIN EC PRIVATE KEY-----  \nAAEC\n"
        && not (certificate_pem_contains_private_key (cert_pem "AAEC")) };
    { probe_name = "external-ca-absolute-path-errors";
      probe_passed =
        (match
           L.load_from_files (probe_with_files [])
             { L.certificate_file = "rel.pem";
               L.private_key_file = "/k.pem" }
         with
         | Error e -> e = fst external_ca_absolute_errors
         | Ok _ -> false) };
    { probe_name = "external-private-nonunix-refused";
      probe_passed =
        dec ~is_unix:false ~is_symlink:false ~is_file:true
          ~size_bytes:10 ~private_:true ~mode:(Some 0o600) field
        = Error
            (field
             ^ " is not supported on this platform because \
                private-file permissions cannot be verified") };
    { probe_name = "external-symlink-fails-open";
      probe_passed =
        dec ~is_unix:true ~is_symlink:true ~is_file:true ~size_bytes:10
          ~private_:true ~mode:(Some 0o600) field
        = Error ("failed to open " ^ field)
        && M.read_external_ca_file_decision ~private_:true
             ~is_symlink:true ~mode:0o600 ~field ~size_bytes:10
             ~is_file:true ()
           = Error ("failed to open " ^ field) };
    { probe_name = "external-regular-file-required";
      probe_passed =
        dec ~is_unix:true ~is_symlink:false ~is_file:false
          ~size_bytes:10 ~private_:false ~mode:None field
        = Error (field ^ " must be a regular file") };
    { probe_name = "external-size-bound-exact";
      probe_passed =
        dec ~is_unix:true ~is_symlink:false ~is_file:true
          ~size_bytes:max_external_ca_file_bytes ~private_:false
          ~mode:None field
        = Ok ()
        && dec ~is_unix:true ~is_symlink:false ~is_file:true
             ~size_bytes:(max_external_ca_file_bytes + 1)
             ~private_:false ~mode:None field
           = Error (field ^ " exceeds 1048576 bytes") };
    { probe_name = "external-private-mode-group-other-refused";
      probe_passed =
        dec ~is_unix:true ~is_symlink:false ~is_file:true
          ~size_bytes:10 ~private_:true ~mode:(Some 0o640) field
        = Error
            (field ^ " must not be accessible by group or other users")
        && dec ~is_unix:true ~is_symlink:false ~is_file:true
             ~size_bytes:10 ~private_:true ~mode:(Some 0o600) field
           = Ok ()
        && dec ~is_unix:true ~is_symlink:false ~is_file:true
             ~size_bytes:10 ~private_:false ~mode:(Some 0o644) field
           = Ok () };
    { probe_name = "external-private-mode-unverifiable-fails-closed";
      probe_passed =
        dec ~is_unix:true ~is_symlink:false ~is_file:true
          ~size_bytes:10 ~private_:true ~mode:None field
        <> Ok ()
        && M.read_external_ca_file_decision ~private_:true ~field
             ~size_bytes:10 ~is_file:true ()
           <> Ok () };
    { probe_name = "launch-read-external-symlink-refused";
      probe_passed =
        (let probe =
           { (probe_with_files [ ("/k.pem", key_pem) ]) with
             L.is_symlink = (fun _ -> true) }
         in
         L.read_external_ca_file probe "/k.pem" field true
         = Error ("failed to open " ^ field)) };
    { probe_name = "launch-read-external-mode-none-refused";
      probe_passed =
        (let probe =
           { (probe_with_files [ ("/k.pem", key_pem) ]) with
             L.file_mode = (fun _ -> None) }
         in
         match L.read_external_ca_file probe "/k.pem" field true with
         | Error _ -> true
         | Ok _ -> false) };
    { probe_name = "host-san-ip-vs-dns";
      probe_passed =
        host_san_kind "127.0.0.1" = `Ip_address
        && host_san_kind "::1" = `Ip_address
        && host_san_kind "example.com" = `Dns_name };
    { probe_name = "host-san-junk-not-ip";
      probe_passed =
        host_san_kind "999.999.999.999" = `Dns_name
        && host_san_kind "example.com:443" = `Dns_name
        && host_san_kind "1.2.3" = `Dns_name };
    { probe_name = "host-cert-usages-and-alpn";
      probe_passed =
        host_certificate_usages
        = ([ "ServerAuth" ], [ "DigitalSignature"; "KeyEncipherment" ])
        && tls_alpn_protocols = [ "h2"; "http/1.1" ] };
    { probe_name = "generate-ca-params-exact";
      probe_passed =
        generate_ca_params
        = ( "Ca(BasicConstraints::Unconstrained)",
            [ "KeyCertSign"; "DigitalSignature"; "KeyEncipherment" ],
            "network_proxy MITM CA", "PKCS_ECDSA_P256_SHA256" )
        && contains_sub L.generate_ca_params "network_proxy MITM CA" };
    { probe_name = "artifact-name-full-hash";
      probe_passed =
        (let name = artifact_name "ca" "certificate\n" in
         starts_with "ca-" name && ends_with ".pem" name
         && String.length name = 3 + 64 + 4
         && is_generated_artifact_name ~prefix:"ca" name) };
    { probe_name = "artifact-name-user-file-not-generated";
      probe_passed =
        not (is_generated_artifact_name ~prefix:"ca" "ca-user.pem")
        && not
             (is_generated_artifact_name ~prefix:"ca-bundle"
                "ca-bundle-parent.pem")
        && not
             (is_generated_artifact_name ~prefix:"ca"
                ("ca-" ^ String.make 63 'a' ^ ".pem"))
        && not
             (is_generated_artifact_name ~prefix:"ca"
                ("ca-" ^ String.make 64 'g' ^ ".pem")) };
    { probe_name = "prune-keeps-user-and-active";
      probe_passed =
        prune_decision ~active_names:[] "ca-user.pem" = `Keep
        && prune_decision
             ~active_names:[ artifact_name "ca" "x" ]
             (artifact_name "ca" "x")
           = `Keep
        && prune_decision ~active_names:[] (artifact_name "ca" "x")
           = `Remove };
    { probe_name = "lock-path-shape";
      probe_passed =
        managed_ca_certificate_lock_path "/p/ca-abc.pem"
        = Some "/p/.ca-abc.pem.lock"
        && managed_ca_certificate_lock_path "" = None
        && managed_mitm_ca_artifact_lock = ".artifacts.lock" };
    { probe_name = "der-item-short-and-long-form";
      probe_passed =
        der_item_length "\x30\x03\x02\x01\x05" = Some 5
        && der_item_length "\x30\x82\x01\x00" = None
        && der_item_length "\x30\x81\x03\x02\x01\x05" = Some 6
        && M.der_item_length "\x30\x81\x03\x02\x01\x05" = Some 6 };
    { probe_name = "der-item-indefinite-and-overflow-rejected";
      probe_passed =
        der_item_length "\x30\x80\x02\x01\x05" = None
        && der_item_length
             ("\x30\x8a" ^ String.make 10 '\xff' ^ "\x02\x01\x05")
           = None
        && M.der_item_length
             ("\x30\x8a" ^ String.make 10 '\xff' ^ "\x02\x01\x05")
           = None
        && first_der_item "\x30\x00\x30\x00" = Some "\x30\x00" };
    { probe_name = "push-certificate-pem-shape";
      probe_passed =
        push_certificate_pem "" "\x30\x00"
        = "-----BEGIN CERTIFICATE-----\nMAA=\n\
           -----END CERTIFICATE-----\n"
        && M.certificate_pem "" = "-----BEGIN CERTIFICATE-----\n\
                                   -----END CERTIFICATE-----\n" };
    { probe_name = "read-ca-certificates-cert-only";
      probe_passed =
        (match
           read_ca_certificates
             [ ("/b.pem", cert_pem "MAA=" ^ key_pem) ]
             "/b.pem"
         with
         | Ok [ der ] -> der = "\x30\x00"
         | _ -> false) };
    { probe_name = "read-ca-certificates-key-only-empty-error";
      probe_passed =
        (match read_ca_certificates [ ("/b.pem", key_pem) ] "/b.pem" with
         | Error e ->
             e = "startup CA bundle contained no certificates: /b.pem"
         | Ok _ -> false) };
    { probe_name = "read-ca-certificates-junk-base64-error";
      probe_passed =
        (match
           read_ca_certificates
             [ ("/b.pem", cert_pem "MAA=!junk!") ]
             "/b.pem"
         with
         | Error e -> e = "failed to parse startup CA bundle: /b.pem"
         | Ok _ -> false) };
    { probe_name = "read-ca-certificates-trusted-first-item";
      probe_passed =
        (let trusted =
           "-----BEGIN TRUSTED CERTIFICATE-----\nMAA=\n\
            -----END TRUSTED CERTIFICATE-----\n"
         in
         match read_ca_certificates [ ("/b.pem", trusted) ] "/b.pem" with
         | Ok [ der ] -> der = "\x30\x00"
         | _ -> false) };
    { probe_name = "retain-roots-dedup-managed-removed";
      probe_passed =
        retain_root_certificates ~managed_der:"M"
          [ "A"; "M"; "B"; "A"; "M" ]
        = [ "A"; "B" ] };
    { probe_name = "split-paths-colon";
      probe_passed =
        split_paths "/a:/b" = [ "/a"; "/b" ] && split_paths "" = [] };
    { probe_name = "managed-from-env-key-order";
      probe_passed =
        List.length managed_ca_env_key_order = 13
        && List.nth managed_ca_env_key_order 11
           = "CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE"
        && List.nth managed_ca_env_key_order 12 = "DENO_CERT" };
    { probe_name = "reuse-decision-algebra";
      probe_passed =
        reuse_decision ~is_symlink:true ~existing:(Some "x")
          ~contents:"x"
        = `Refuse_symlink
        && reuse_decision ~is_symlink:false ~existing:(Some "x")
             ~contents:"x"
           = `Reuse
        && reuse_decision ~is_symlink:false ~existing:(Some "y")
             ~contents:"x"
           = `Refuse_mismatched
        && reuse_decision ~is_symlink:false ~existing:None
             ~contents:"x"
           = `Create_new
        && persist_modes = (0o644, 0o600) };
    { probe_name = "managed-ca-dir-constants";
      probe_passed =
        managed_mitm_ca_dir = L.managed_mitm_ca_dir
        && managed_mitm_external_ca_dir = "external"
        && ssl_cert_dir_env_key = L.ssl_cert_dir_env_key
        && max_external_ca_file_bytes = L.max_external_ca_file_bytes };
    { probe_name = "current-bundle-stale-rejected";
      probe_passed =
        (let probe =
           probe_with_files
             [ ("/p/ca.pem", "managed ca\n");
               ("/p/ca-bundle-123.pem", "stale bundle\n") ]
         in
         not
           (L.is_current_generated_trust_bundle_path probe
              "/p/ca-bundle-123.pem" "/p/ca.pem" "/p")) };
    { probe_name = "generated-bundle-hash-must-match";
      probe_passed =
        (let contents = "trusted roots" in
         let name = artifact_name "ca-bundle" contents in
         let path = "/p/" ^ name in
         L.is_generated_trust_bundle_path
           (probe_with_files [ (path, contents) ])
           path "/p"
         && not
              (L.is_generated_trust_bundle_path
                 (probe_with_files [ (path, "tampered roots") ])
                 path "/p")) };
    { probe_name = "load-from-files-combined-key-rejected";
      probe_passed =
        (let probe =
           probe_with_files
             [ ("/c.pem", cert_pem "MAA=" ^ key_pem);
               ("/k.pem", key_pem) ]
         in
         match
           L.load_from_files probe
             { L.certificate_file = "/c.pem";
               L.private_key_file = "/k.pem" }
         with
         | Error e ->
             e
             = "network.mitm_ca.certificate_file must not contain a \
                private key"
         | Ok _ -> false) };
    { probe_name = "reasons-nine-exact";
      probe_passed =
        all_reasons
        = [ A.reason_denied; A.reason_method_not_allowed;
            A.reason_mitm_hook_denied; A.reason_mitm_required;
            A.reason_not_allowed; A.reason_not_allowed_local;
            A.reason_policy_denied; A.reason_proxy_disabled;
            A.reason_unix_socket_unsupported ] };
    { probe_name = "blocked-header-table";
      probe_passed =
        blocked_header_value reason_not_allowed
        = "blocked-by-allowlist"
        && blocked_header_value reason_not_allowed_local
           = "blocked-by-allowlist"
        && blocked_header_value reason_denied = "blocked-by-denylist"
        && blocked_header_value reason_method_not_allowed
           = "blocked-by-method-policy"
        && blocked_header_value reason_mitm_hook_denied
           = "blocked-by-mitm-hook"
        && blocked_header_value reason_mitm_required
           = "blocked-by-mitm-required"
        && blocked_header_value reason_policy_denied
           = "blocked-by-policy"
        && blocked_header_value reason_unix_socket_unsupported
           = "blocked-by-policy"
        && blocked_header_value "junk" = "blocked-by-policy" };
    { probe_name = "blocked-message-table";
      probe_passed =
        blocked_message reason_not_allowed
        = "Domain not in allowlist."
        && blocked_message reason_not_allowed_local
           = "Sandbox policy blocks local/private network addresses."
        && blocked_message reason_denied
           = "Domain denied by the sandbox policy."
        && blocked_message reason_method_not_allowed
           = "Method not allowed in limited mode."
        && blocked_message reason_mitm_hook_denied
           = "HTTPS request denied by MITM hook policy."
        && blocked_message reason_mitm_required
           = "MITM required for limited HTTPS."
        && blocked_message reason_proxy_disabled
           = "network proxy is disabled"
        && blocked_message reason_policy_denied
           = "Request blocked by network policy." };
    { probe_name = "blocked-text-response-shape";
      probe_passed =
        (let r = blocked_text_response reason_mitm_hook_denied in
         r.status = 403
         && r.headers
            = [ ("content-type", "text/plain");
                ("x-proxy-error", "blocked-by-mitm-hook") ]
         && r.body = "HTTPS request denied by MITM hook policy.") };
    { probe_name = "mitm-engine-blocked-body-is-message";
      probe_passed =
        (M.blocked_text_response reason_mitm_hook_denied).M.resp_body
        = "HTTPS request denied by MITM hook policy."
        && (M.blocked_text_response reason_method_not_allowed)
             .M.resp_body
           = "Method not allowed in limited mode."
        && (M.blocked_text_response reason_policy_denied).M.resp_body
           = "Request blocked by network policy." };
    { probe_name = "blocked-with-policy-ignores-details";
      probe_passed =
        blocked_message_with_policy reason_not_allowed reason_denied
          "evil.example"
        = "Domain not in allowlist."
        && (blocked_text_response_with_policy reason_not_allowed
              reason_denied "evil.example")
             .body
           = "Domain not in allowlist." };
    { probe_name = "http-accept-blocked-copies-agree";
      probe_passed =
        List.for_all
          (fun reason ->
            H.blocked_header_value reason = blocked_header_value reason
            && H.blocked_message reason = blocked_message reason)
          (all_reasons @ [ "junk"; "" ]) };
    { probe_name = "text-response-shape";
      probe_passed =
        text_response 502 "mitm upstream error"
        = { status = 502;
            headers = [ ("content-type", "text/plain") ];
            body = "mitm upstream error" } };
    { probe_name = "json-response-fallback";
      probe_passed =
        (json_response ~serialize_ok:false "ignored").body = "{}"
        && (json_response ~serialize_ok:true "{\"a\":1}").status = 200
        && blocked_fallback_body = "blocked" };
    { probe_name = "blocked-builder-fallback-body";
      probe_passed =
        (H.blocked_text_response ~builder_ok:false reason_denied).body
        = "blocked" };
    { probe_name = "process-log-default-empty";
      probe_passed =
        default_process_log_metadata.thread_id = None
        && default_process_log_metadata.tool_call_id = None
        && default_process_log_metadata.executor_identity = None
        && A.empty_process_log_metadata.A.log_thread_id = None };
    { probe_name = "process-log-clone-preserves";
      probe_passed =
        (let m =
           { thread_id = Some "t1";
             tool_call_id = Some "c1";
             executor_identity =
               Some
                 (executor_identity_of ~environment_id:"env1"
                    ~registration_id:"reg1") }
         in
         clone_process_log_metadata m = m) };
    { probe_name = "process-log-never-authorizes";
      probe_passed =
        not
          (metadata_authorizes
             { thread_id = Some "t";
               tool_call_id = Some "c";
               executor_identity =
                 Some
                   (executor_identity_of ~environment_id:"e"
                      ~registration_id:"r") }) };
    { probe_name = "executor-identity-fields";
      probe_passed =
        (let id =
           executor_identity_of ~environment_id:"env"
             ~registration_id:"reg"
         in
         id.environment_id = "env" && id.registration_id = "reg") };
    { probe_name = "trust-bundle-parent-missing-error";
      probe_passed =
        (match
           L.managed_ca_trust_bundle_for_cert_path
             (probe_with_files []) "ca.pem" []
         with
         | Error e ->
             e = "managed MITM CA cert path is missing a parent"
         | Ok _ -> false) };
    { probe_name = "platform-verified-false";
      probe_passed =
        not platform_verified && not L.platform_verified } ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes

let deepened_bodies =
  List.map
    (fun name -> ("network-proxy/src/certs.rs", name))
    [ "ManagedMitmCa::load_or_create"; "ManagedMitmCa::create";
      "ManagedMitmCa::load_from_files";
      "ManagedMitmCa::certificate_path";
      "ManagedMitmCa::tls_acceptor_data_for_host";
      "read_external_ca_file"; "issue_host_certificate_pem";
      "ca_env_from_process"; "managed_ca_dir";
      "managed_ca_trust_bundle";
      "managed_ca_trust_bundle_for_cert_path";
      "managed_ca_trust_bundle_for_external_cert_path";
      "managed_ca_trust_bundle_for_cert_path_in_dir";
      "upstream_tls_root_store_for_cert_path";
      "startup_ca_file_env_values";
      "build_managed_ca_trust_bundle"; "load_platform_roots";
      "load_platform_and_startup_root_certificates";
      "read_ca_certificates"; "load_ca_directory_certificates";
      "first_der_item"; "der_item_length";
      "is_current_generated_trust_bundle_path";
      "is_generated_trust_bundle_path";
      "is_generated_managed_ca_artifact_path";
      "managed_mitm_ca_from_env";
      "is_managed_mitm_ca_trust_bundle_path";
      "persist_managed_ca_trust_bundle"; "push_certificate_pem";
      "persist_managed_ca_certificate";
      "lock_managed_ca_certificate"; "lock_managed_ca_artifacts";
      "managed_ca_certificate_lock_path"; "open_managed_ca_lock";
      "prune_managed_ca_artifacts"; "generate_ca" ]
  @ List.map
      (fun name -> ("network-proxy/src/responses.rs", name))
      [ "REASON_* constants"; "PolicyDecisionDetails"; "text_response";
        "json_response"; "blocked_header_value"; "blocked_message";
        "blocked_text_response"; "blocked_message_with_policy";
        "blocked_text_response_with_policy"; "blocked_fallback_body";
        "blocked_status_forbidden"; "blocked_content_type" ]
  @ List.map
      (fun name -> ("network-proxy/src/process_log_metadata.rs", name))
      [ "ExecutorLogIdentity"; "NetworkProxyProcessLogMetadata";
        "default_metadata"; "clone_metadata" ]

let deepened_count = List.length deepened_bodies
