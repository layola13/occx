(* Cli long-tail semantics, round 11 (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  Round 10 registered five remaining
   items; this module clears them on the cli side:

   1. TLS termination classification (http-client/src/client_tls.rs,
      custom_ca.rs, client_builder.rs, tls_backend_fallback.rs,
      utils/rustls-provider/src/lib.rs): which backend terminates a
      given https request, which roots/identity it uses, when the
      native->rustls fallback may fire, and how a handshake failure
      is classified.  The record layer itself stays with the
      provider track / sqrequest shape; https is never downgraded
      to plaintext here.
   2. Dynamic-Huffman DEFLATE encoding choice (flate2
      Compression::default/fast over miniz_oxide, zip deflated):
      length-limited Huffman construction, dynamic block emission,
      and the stored/fixed/dynamic choice by exact bit cost.
      Reuses round-10 LZ77 tokenisation and bit writer.
   3. Sandbox helper inner policy bodies (sandboxing/src/
      linux_policy.rs, seatbelt.rs, bwrap.rs, windows.rs): the
      policy a helper process enforces once launched -- Linux
      TMPDIR/home binding + access ceiling + root encoding,
      effective-access evaluation, seatbelt rule evaluation,
      bwrap argv construction, Windows token/job/ACL evaluation.
   4. App-server protocol execution after the helper method gate
      (app-server/src/message_processor.rs, connection_rpc_gate.rs,
      error_code.rs, turn_admission.rs): initialize gate,
      experimental gate, turn admission classes + recheck,
      serialization scopes, rpc-gate drain semantics, processor
      routing, error shapes.  Handler bodies stay with the
      appserver track behind callbacks.
   5. bin/main root wiring, cli-side dispatch plan (cli/src/main.rs
      main + dispatch_cli): the ordered step plan the root binary
      executes, per-subcommand executor/config/remote/strict
      classification, and the gap table against the current
      occx/bin/main.ml wiring.  bin/main itself is not modified
      by this track; the integrator consumes [root_plan].

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   no network, login/dialogue or oracle work; minimum compile
   sanity only.  Wording/logic is semantic transcription of the
   upstream named per section plus RFC 1951 for the encoder.

   Reuse (ococ): sqrequest/ TLS shape, lib/cli.ml, lib/platform.ml
   and lib/http_server.ml checked -- Bun/opencode semantics, no
   codex backend-selection, sandbox-policy or app-server wording;
   per the lion criterion nothing is carried verbatim.
   In-library reuse: Codex_cli_codec_hash_primitives (LZ77, bit writer,
   canonical codes, crc/adler, seatbelt policy shape, DACL
   evaluation, helper roots, URL parse), Codex_cli_dispatch
   (subcommand inventory).  New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module D = Codex_cli_dispatch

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

(* ================================================================ *)
(* 1. TLS termination classification                                 *)
(* ================================================================ *)

(* utils/rustls-provider: process-wide provider installation.
   rustls cannot auto-select when both ring and aws-lc-rs are in
   the graph, so codex installs aws-lc-rs once; an already
   installed provider (embedded host) is preserved best-effort,
   but a freshly installed one must support ECDSA P-521/SHA-512
   (enterprise TLS proxies), asserted at install time. *)
let tls_required_signature_scheme = "ECDSA_NISTP521_SHA512"

type tls_provider_state =
  | Provider_not_installed
  | Provider_installed_by_codex of { supports_p521 : bool }
  | Provider_installed_by_host

type tls_provider_outcome =
  | Provider_install_aws_lc_rs
  | Provider_already_installed_preserved
  | Provider_panic_missing (* get_default() = None after install *)
  | Provider_panic_unsupported_scheme of string

let tls_ensure_provider ~once_already_run state =
  if once_already_run then Provider_already_installed_preserved
  else
    match state with
    | Provider_installed_by_host -> Provider_already_installed_preserved
    | Provider_not_installed -> Provider_install_aws_lc_rs
    | Provider_installed_by_codex { supports_p521 = true } ->
        Provider_install_aws_lc_rs
    | Provider_installed_by_codex { supports_p521 = false } ->
        Provider_panic_unsupported_scheme
          ("installed rustls crypto provider must support "
          ^ tls_required_signature_scheme)

let tls_provider_missing_panic =
  "aws-lc-rs rustls crypto provider should be installed"

(* custom_ca.rs: CA bundle selection.  CODEX_CA_CERTIFICATE wins
   over SSL_CERT_FILE; empty values are treated as unset for both;
   has_custom_trust additionally observes SSL_CERT_DIR presence
   (even empty) because native roots honour it. *)
let tls_ca_env_codex = "CODEX_CA_CERTIFICATE"
let tls_ca_env_ssl_file = "SSL_CERT_FILE"
let tls_ca_env_ssl_dir = "SSL_CERT_DIR"

let tls_ca_cert_hint =
  "If you set CODEX_CA_CERTIFICATE or SSL_CERT_FILE, ensure it \
   points to a PEM file containing one or more CERTIFICATE blocks, \
   or unset it to use system roots."

type tls_root_source =
  | Roots_system (* platform/native roots, no env override *)
  | Roots_env_bundle of { env_name : string; path : string }
  | Roots_explicit_pem (* HttpClientTlsConfig root_certificate *)
  | Roots_platform_verifier (* macOS rustls-platform-verifier *)

let non_empty_env env name =
  match List.assoc_opt name env with
  | Some value when value <> "" -> Some value
  | _ -> None

let tls_env_root_source env =
  match non_empty_env env tls_ca_env_codex with
  | Some path -> Roots_env_bundle { env_name = tls_ca_env_codex; path }
  | None -> (
      match non_empty_env env tls_ca_env_ssl_file with
      | Some path ->
          Roots_env_bundle { env_name = tls_ca_env_ssl_file; path }
      | None -> Roots_system)

let tls_has_custom_trust env =
  non_empty_env env tls_ca_env_codex <> None
  || List.mem_assoc tls_ca_env_ssl_file env
  || List.mem_assoc tls_ca_env_ssl_dir env

(* client_tls.rs: explicit material.  An explicit root replaces
   shared environment roots (never merges); a PEM client identity
   requires HTTPS and the rustls backend.  Debug rendering exposes
   only presence booleans, never material. *)
type tls_material = {
  tm_explicit_root_pem : string option;
  tm_client_identity_pem : string option;
}

let tls_material_default =
  { tm_explicit_root_pem = None; tm_client_identity_pem = None }

let tls_material_debug material =
  Printf.sprintf
    "HttpClientTlsConfig { explicit_root: %b, client_identity: %b }"
    (material.tm_explicit_root_pem <> None)
    (material.tm_client_identity_pem <> None)

(* PEM block classification: count CERTIFICATE blocks and private
   key blocks; a root bundle needs >= 1 certificate, an identity
   needs >= 1 certificate and >= 1 key (windows_proxy_tls takes
   the last key and errors "missing private key" otherwise). *)
type pem_summary = {
  pem_certificates : int;
  pem_private_keys : int;
  pem_other_blocks : int;
  pem_malformed : bool;
}

let pem_summarize pem =
  let lines = String.split_on_char '\n' pem in
  let certs = ref 0 and keys = ref 0 and other = ref 0 in
  let open_block = ref None and malformed = ref false in
  List.iter
    (fun raw ->
      let line = String.trim raw in
      if starts_with line "-----BEGIN " then begin
        if !open_block <> None then malformed := true;
        let label =
          let rest = String.sub line 11 (String.length line - 11) in
          match String.index_opt rest '-' with
          | Some i -> String.trim (String.sub rest 0 i)
          | None -> String.trim rest
        in
        open_block := Some label
      end
      else if starts_with line "-----END " then begin
        match !open_block with
        | None -> malformed := true
        | Some label ->
            open_block := None;
            if label = "CERTIFICATE" then incr certs
            else if contains label "PRIVATE KEY" then incr keys
            else incr other
      end)
    lines;
  if !open_block <> None then malformed := true;
  {
    pem_certificates = !certs;
    pem_private_keys = !keys;
    pem_other_blocks = !other;
    pem_malformed = !malformed;
  }

type tls_material_error =
  | Tls_root_pem_no_certificate
  | Tls_identity_pem_no_certificate
  | Tls_identity_pem_missing_private_key
  | Tls_identity_requires_https
  | Tls_identity_requires_rustls
  | Tls_pem_malformed

let tls_material_error_message = function
  | Tls_root_pem_no_certificate ->
      "root certificate PEM contains no CERTIFICATE block. "
      ^ tls_ca_cert_hint
  | Tls_identity_pem_no_certificate ->
      "client identity PEM contains no CERTIFICATE block"
  | Tls_identity_pem_missing_private_key -> "missing private key"
  | Tls_identity_requires_https ->
      "client identity requires HTTPS requests"
  | Tls_identity_requires_rustls ->
      "client identity requires the rustls TLS backend"
  | Tls_pem_malformed -> "malformed PEM material"

let tls_validate_material material =
  let check_root =
    match material.tm_explicit_root_pem with
    | None -> Ok ()
    | Some pem ->
        let summary = pem_summarize pem in
        if summary.pem_malformed then Error Tls_pem_malformed
        else if summary.pem_certificates = 0 then
          Error Tls_root_pem_no_certificate
        else Ok ()
  in
  match check_root with
  | Error _ as e -> e
  | Ok () -> (
      match material.tm_client_identity_pem with
      | None -> Ok ()
      | Some pem ->
          let summary = pem_summarize pem in
          if summary.pem_malformed then Error Tls_pem_malformed
          else if summary.pem_certificates = 0 then
            Error Tls_identity_pem_no_certificate
          else if summary.pem_private_keys = 0 then
            Error Tls_identity_pem_missing_private_key
          else Ok ())

(* client_builder.rs TlsBackend: native is the default for
   delegated/route-aware traffic; rustls is selected explicitly
   (with_rustls_tls), on macOS via the platform verifier
   (build_with_macos_rustls -- already rustls, so no fallback
   retry may replace the verifier), and on Windows for the proxy
   connector when explicit material is present
   (WindowsProxyTls::Custom; Default otherwise). *)
type tls_backend =
  | Tls_native
  | Tls_rustls
  | Tls_macos_rustls_platform_verifier
  | Tls_windows_proxy_rustls_custom
  | Tls_windows_proxy_default

type tls_platform = Platform_linux | Platform_macos | Platform_windows

type tls_request_kind =
  | Tls_fixed_destination (* build_client *)
  | Tls_route_aware_delegated (* per-destination route selection *)
  | Tls_websocket (* maybe_build_rustls_client_config_with_custom_ca *)
  | Tls_windows_proxy_connect

type tls_termination = {
  tt_backend : tls_backend;
  tt_roots : tls_root_source;
  tt_client_identity : bool;
  tt_fallback_eligible : bool;
  (* native -> rustls retry may select rustls for this origin *)
  tt_alpn : string list;
  tt_sni_from_host : bool;
  tt_verify_hostname : bool;
  tt_min_version : string;
}

(* Termination decision for one https URL.  Plain http is not a
   TLS termination at all (None); an identity on http is an error,
   never a silent plaintext send. *)
let tls_termination_plan ~platform ~kind ~env ~material
    ~explicit_rustls ~url =
  match P.parse_url url with
  | Error err -> Error (P.transport_error_message err)
  | Ok parsed -> (
      if parsed.P.pu_scheme = "http" then
        if material.tm_client_identity_pem <> None then
          Error (tls_material_error_message Tls_identity_requires_https)
        else Ok None
      else if parsed.P.pu_scheme <> "https" then
        Error
          (Printf.sprintf "unsupported URL scheme for TLS: %s"
             parsed.P.pu_scheme)
      else
        match tls_validate_material material with
        | Error err -> Error (tls_material_error_message err)
        | Ok () ->
            let has_material =
              material.tm_explicit_root_pem <> None
              || material.tm_client_identity_pem <> None
            in
            let backend, roots, fallback_eligible =
              match (platform, kind) with
              | Platform_macos, Tls_fixed_destination
                when explicit_rustls ->
                  ( Tls_macos_rustls_platform_verifier,
                    Roots_platform_verifier,
                    false )
              | Platform_windows, Tls_windows_proxy_connect ->
                  if has_material then
                    ( Tls_windows_proxy_rustls_custom,
                      (if material.tm_explicit_root_pem <> None then
                         Roots_explicit_pem
                       else tls_env_root_source env),
                      false )
                  else (Tls_windows_proxy_default, Roots_system, false)
              | _, Tls_websocket ->
                  (* Websocket sibling always builds a rustls config
                     when a CA bundle is selected; without one the
                     caller may keep its default connector. *)
                  ( Tls_rustls,
                    (if material.tm_explicit_root_pem <> None then
                       Roots_explicit_pem
                     else tls_env_root_source env),
                    false )
              | _ when explicit_rustls || has_material ->
                  ( Tls_rustls,
                    (if material.tm_explicit_root_pem <> None then
                       Roots_explicit_pem
                     else tls_env_root_source env),
                    false )
              | _, Tls_route_aware_delegated ->
                  (* Native default; a recognised negotiation failure
                     may retry this origin+route over rustls. *)
                  (Tls_native, tls_env_root_source env, true)
              | _ -> (Tls_native, tls_env_root_source env, false)
            in
            Ok
              (Some
                 {
                   tt_backend = backend;
                   tt_roots = roots;
                   tt_client_identity =
                     material.tm_client_identity_pem <> None;
                   tt_fallback_eligible = fallback_eligible;
                   tt_alpn = [ "h2"; "http/1.1" ];
                   tt_sni_from_host = true;
                   tt_verify_hostname = true;
                   tt_min_version = "TLSv1.2";
                 }))

(* tls_backend_fallback.rs: retry classification.  Only a
   connect-time, non-timeout error whose source chain contains a
   recognised protocol-version negotiation failure retries, and
   any certificate/hostname marker anywhere in the chain vetoes
   the retry (a trust failure must never be masked by switching
   backends).  Markers are matched case-insensitively per error. *)
let tls_certificate_veto_markers =
  [
    "certificate";
    "unknown issuer";
    "unknown ca";
    "untrusted";
    "self signed";
    "self-signed";
    "hostname";
    "expired";
    "revoked";
  ]

let tls_schannel_protocol_version_error = -2146893054 (* 0x80090302 *)

type tls_error_chain_entry = {
  te_message : string;
  te_raw_os_error : int option;
}

let tls_chain_has_retryable_negotiation_failure chain =
  let recognised = ref false in
  let vetoed = ref false in
  List.iter
    (fun entry ->
      if not !vetoed then begin
        let message = lowercase entry.te_message in
        if
          List.exists (contains message) tls_certificate_veto_markers
        then vetoed := true
        else if
          contains message "bad protocol version"
          (* macOS Secure Transport *)
          || contains message "tlsv1 alert protocol version"
          (* Linux OpenSSL *)
          || entry.te_raw_os_error
             = Some tls_schannel_protocol_version_error
          || contains message "(os error -2146893054)"
          || contains message "0x80090302"
        then recognised := true
      end)
    chain;
  (not !vetoed) && !recognised

let tls_should_retry_with_rustls ~is_connect ~is_timeout ~chain =
  is_connect && (not is_timeout) && chain <> []
  && tls_chain_has_retryable_negotiation_failure chain

(* DestinationRoute: https only, host lowercased, port is the
   explicit or scheme-default port; the outbound route is part of
   the key, so one origin via two routes caches independently. *)
type tls_destination_route = {
  tdr_host : string;
  tdr_port : int;
  tdr_route : string;
}

let tls_destination_route ~route url =
  match P.parse_url url with
  | Error _ -> None
  | Ok parsed ->
      if parsed.P.pu_scheme <> "https" then None
      else
        Some
          {
            tdr_host = lowercase parsed.P.pu_host;
            tdr_port = parsed.P.pu_port;
            tdr_route = route;
          }

(* RustlsClientCache: at most 16 destinations; remembering a 17th
   evicts one existing destination (upstream: arbitrary HashSet
   order; modelled here as oldest-first so the plan is
   deterministic) and drops its route client when no other
   destination still uses that route.  Remembering an already
   cached destination is a no-op (first client wins per route). *)
let tls_max_cached_rustls_destinations = 16

type tls_rustls_cache = {
  trc_destinations : tls_destination_route list; (* oldest first *)
  trc_routes_with_client : string list;
}

let tls_rustls_cache_empty =
  { trc_destinations = []; trc_routes_with_client = [] }

let tls_cache_requires_rustls cache ~route url =
  match tls_destination_route ~route url with
  | None -> false
  | Some destination -> List.mem destination cache.trc_destinations

let tls_cache_remember cache ~route url =
  match tls_destination_route ~route url with
  | None -> cache
  | Some destination ->
      if List.mem destination cache.trc_destinations then cache
      else begin
        let destinations, routes =
          if
            List.length cache.trc_destinations
            >= tls_max_cached_rustls_destinations
          then
            match cache.trc_destinations with
            | evicted :: rest ->
                let routes =
                  if
                    List.exists
                      (fun d -> d.tdr_route = evicted.tdr_route)
                      rest
                  then cache.trc_routes_with_client
                  else
                    List.filter
                      (fun r -> r <> evicted.tdr_route)
                      cache.trc_routes_with_client
                in
                (rest, routes)
            | [] -> (cache.trc_destinations, cache.trc_routes_with_client)
          else (cache.trc_destinations, cache.trc_routes_with_client)
        in
        {
          trc_destinations = destinations @ [ destination ];
          trc_routes_with_client =
            (if List.mem route routes then routes else routes @ [ route ]);
        }
      end

(* Handshake failure classification for presentation: trust
   failures, negotiation failures (fallback candidates), and
   transport failures are distinct; none is ever retried as
   plaintext. *)
type tls_failure_class =
  | Tls_failure_certificate
  | Tls_failure_hostname
  | Tls_failure_protocol_version
  | Tls_failure_alert of int
  | Tls_failure_transport
  | Tls_failure_unknown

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
  | 112 -> "unrecognized_name"
  | 113 -> "bad_certificate_status_response"
  | 115 -> "unknown_psk_identity"
  | 116 -> "certificate_required"
  | 120 -> "no_application_protocol"
  | code -> Printf.sprintf "alert_%d" code

let tls_classify_alert code =
  match code with
  | 42 | 43 | 44 | 45 | 46 | 48 | 113 | 116 -> Tls_failure_certificate
  | 112 -> Tls_failure_hostname
  | 70 -> Tls_failure_protocol_version
  | _ -> Tls_failure_alert code

let tls_classify_chain chain =
  let messages = List.map (fun e -> lowercase e.te_message) chain in
  let any marker = List.exists (fun m -> contains m marker) messages in
  if any "hostname" || any "unrecognized_name" then Tls_failure_hostname
  else if
    List.exists
      (fun marker -> any marker)
      [
        "certificate";
        "unknown issuer";
        "unknown ca";
        "untrusted";
        "self signed";
        "self-signed";
        "expired";
        "revoked";
      ]
  then Tls_failure_certificate
  else if tls_chain_has_retryable_negotiation_failure chain then
    Tls_failure_protocol_version
  else if
    any "connection reset" || any "broken pipe" || any "eof"
    || any "timed out"
  then Tls_failure_transport
  else Tls_failure_unknown

let tls_failure_retryable_with_rustls ~is_connect ~is_timeout chain =
  tls_should_retry_with_rustls ~is_connect ~is_timeout ~chain
  && tls_classify_chain chain = Tls_failure_protocol_version

(* ================================================================ *)
(* 2. Dynamic-Huffman DEFLATE encoding choice                        *)
(* ================================================================ *)

(* flate2 Compression levels as used upstream: default (6) for
   rollout/plugin bundle gzip, fast (1) for feedback envelope
   gzip, deflated zip entries for the feedback archive.  Level 0
   is stored.  The encoder-internal choice modelled here is the
   one every DEFLATE encoder makes per block: emit whichever of
   stored / fixed-Huffman / dynamic-Huffman has the smallest
   exact bit cost for the token stream, dynamic only when its
   header pays for itself. *)
type deflate_level = Deflate_none | Deflate_fast | Deflate_default
  | Deflate_best

let deflate_level_number = function
  | Deflate_none -> 0
  | Deflate_fast -> 1
  | Deflate_default -> 6
  | Deflate_best -> 9

let deflate_level_of_number n =
  if n <= 0 then Deflate_none
  else if n = 1 then Deflate_fast
  else if n >= 9 then Deflate_best
  else Deflate_default

(* Length-limited Huffman code lengths (RFC 1951 limits: 15 bits
   for lit/dist, 7 for the code-length code).  Construction is
   the zlib gen_bitlen method: build the Huffman tree, then if
   any length exceeds the limit, redistribute counts downward
   (overflow handling) and reassign lengths to symbols in
   decreasing frequency order.  A single used symbol gets a
   1-bit code; no used symbol gives all-zero lengths. *)
let huffman_lengths_limited ~max_bits freq =
  let n = Array.length freq in
  let lengths = Array.make n 0 in
  let used =
    Array.to_list (Array.mapi (fun i f -> (i, f)) freq)
    |> List.filter (fun (_, f) -> f > 0)
  in
  match used with
  | [] -> lengths
  | [ (sym, _) ] ->
      lengths.(sym) <- 1;
      lengths
  | _ ->
      (* Huffman tree over (weight, depth-list) nodes; leaves carry
         their symbol so depths can be read back. *)
      let module Node = struct
        type t = Leaf of int | Inner of t * t
      end in
      let rec insert_sorted item = function
        | [] -> [ item ]
        | ((w, _) as head) :: rest ->
            if fst item <= w then item :: head :: rest
            else head :: insert_sorted item rest
      in
      let initial =
        List.sort (fun (_, a) (_, b) -> compare a b) used
        |> List.map (fun (sym, f) -> (f, Node.Leaf sym))
      in
      let rec build = function
        | [ (_, tree) ] -> tree
        | (w1, t1) :: (w2, t2) :: rest ->
            build (insert_sorted (w1 + w2, Node.Inner (t1, t2)) rest)
        | [] -> Node.Leaf 0
      in
      let tree = build initial in
      let rec assign depth = function
        | Node.Leaf sym -> lengths.(sym) <- max 1 depth
        | Node.Inner (a, b) ->
            assign (depth + 1) a;
            assign (depth + 1) b
      in
      assign 0 tree;
      if Array.for_all (fun l -> l <= max_bits) lengths then lengths
      else begin
        (* Overflow: count lengths, clamp, then repeatedly move a
           code from the longest length to the next shorter level
           with room (zlib's do-while overflow loop). *)
        let bl_count = Array.make (max_bits + 1) 0 in
        let overflow = ref 0 in
        Array.iter
          (fun l ->
            if l > 0 then begin
              let clamped = min l max_bits in
              bl_count.(clamped) <- bl_count.(clamped) + 1;
              if l > max_bits then incr overflow
            end)
          lengths;
        while !overflow > 0 do
          let bits = ref (max_bits - 1) in
          while !bits > 0 && bl_count.(!bits) = 0 do
            decr bits
          done;
          if !bits = 0 then overflow := 0
          else begin
            bl_count.(!bits) <- bl_count.(!bits) - 1;
            bl_count.(!bits + 1) <- bl_count.(!bits + 1) + 2;
            bl_count.(max_bits) <- bl_count.(max_bits) - 1;
            overflow := !overflow - 2
          end
        done;
        (* Reassign: shortest lengths to the most frequent symbols;
           ties keep symbol order for determinism. *)
        let by_freq =
          List.sort
            (fun (s1, f1) (s2, f2) ->
              if f1 <> f2 then compare f2 f1 else compare s1 s2)
            used
        in
        let slots = ref [] in
        for len = 1 to max_bits do
          for _ = 1 to bl_count.(len) do
            slots := len :: !slots
          done
        done;
        let slots = List.rev !slots in
        Array.fill lengths 0 n 0;
        List.iter2
          (fun (sym, _) len -> lengths.(sym) <- len)
          by_freq slots;
        lengths
      end

(* Frequencies of a token stream: literal/length symbols 0..285
   (256 end-of-block always counted once) and distance symbols
   0..29. *)
let deflate_token_frequencies tokens =
  let lit_freq = Array.make 286 0 in
  let dist_freq = Array.make 30 0 in
  lit_freq.(256) <- 1;
  List.iter
    (function
      | P.Literal byte -> lit_freq.(byte) <- lit_freq.(byte) + 1
      | P.Match (length, distance) ->
          let sym, _, _ = P.length_code_of length in
          lit_freq.(sym) <- lit_freq.(sym) + 1;
          let dsym, _, _ = P.dist_code_of distance in
          dist_freq.(dsym) <- dist_freq.(dsym) + 1)
    tokens;
  (lit_freq, dist_freq)

(* Trim trailing zero lengths: HLIT covers at least 257 lit codes,
   HDIST at least 1 dist code (RFC 1951 3.2.7). *)
let deflate_trim_lengths ~minimum lengths =
  let last = ref (minimum - 1) in
  Array.iteri
    (fun i l -> if l > 0 && i > !last then last := i)
    lengths;
  Array.sub lengths 0 (!last + 1)

(* Run-length encoding of the concatenated lit+dist length
   sequence with symbols 16 (repeat previous 3-6, 2 extra bits),
   17 (zero run 3-10, 3 extra), 18 (zero run 11-138, 7 extra).
   Greedy longest-run, matching zlib's scan_tree emission. *)
type cl_token = Cl_literal of int | Cl_repeat of int * int * int
(* symbol, extra value, extra bits *)

let deflate_rle_lengths lengths =
  let n = Array.length lengths in
  let tokens = ref [] in
  let i = ref 0 in
  while !i < n do
    let value = lengths.(!i) in
    let run = ref 1 in
    while !i + !run < n && lengths.(!i + !run) = value do
      incr run
    done;
    if value = 0 then begin
      let remaining = ref !run in
      while !remaining >= 11 do
        let take = min 138 !remaining in
        tokens := Cl_repeat (18, take - 11, 7) :: !tokens;
        remaining := !remaining - take
      done;
      if !remaining >= 3 then begin
        tokens := Cl_repeat (17, !remaining - 3, 3) :: !tokens;
        remaining := 0
      end;
      for _ = 1 to !remaining do
        tokens := Cl_literal 0 :: !tokens
      done
    end
    else begin
      tokens := Cl_literal value :: !tokens;
      let remaining = ref (!run - 1) in
      while !remaining >= 3 do
        let take = min 6 !remaining in
        tokens := Cl_repeat (16, take - 3, 2) :: !tokens;
        remaining := !remaining - take
      done;
      for _ = 1 to !remaining do
        tokens := Cl_literal value :: !tokens
      done
    end;
    i := !i + !run
  done;
  List.rev !tokens

type dynamic_header = {
  dh_lit_lengths : int array; (* trimmed, >= 257 *)
  dh_dist_lengths : int array; (* trimmed, >= 1 *)
  dh_cl_lengths : int array; (* 19, in symbol order *)
  dh_cl_tokens : cl_token list;
  dh_hclen : int; (* number of cl lengths transmitted, >= 4 *)
}

let deflate_dynamic_header tokens =
  let lit_freq, dist_freq = deflate_token_frequencies tokens in
  let lit_lengths =
    deflate_trim_lengths ~minimum:257
      (huffman_lengths_limited ~max_bits:15 lit_freq)
  in
  let dist_lengths_full = huffman_lengths_limited ~max_bits:15 dist_freq in
  (* No matches at all: a single 1-bit distance code keeps the
     header well-formed (decoders accept one unused dist code). *)
  if Array.for_all (fun l -> l = 0) dist_lengths_full then
    dist_lengths_full.(0) <- 1;
  let dist_lengths = deflate_trim_lengths ~minimum:1 dist_lengths_full in
  let sequence = Array.append lit_lengths dist_lengths in
  let cl_tokens = deflate_rle_lengths sequence in
  let cl_freq = Array.make 19 0 in
  List.iter
    (function
      | Cl_literal sym -> cl_freq.(sym) <- cl_freq.(sym) + 1
      | Cl_repeat (sym, _, _) -> cl_freq.(sym) <- cl_freq.(sym) + 1)
    cl_tokens;
  let cl_lengths = huffman_lengths_limited ~max_bits:7 cl_freq in
  (* HCLEN: transmit cl lengths in code_length_order, trimming
     trailing zeros but never below 4 entries. *)
  let hclen = ref 4 in
  Array.iteri
    (fun i sym -> if cl_lengths.(sym) > 0 && i + 1 > !hclen then hclen := i + 1)
    P.code_length_order;
  {
    dh_lit_lengths = lit_lengths;
    dh_dist_lengths = dist_lengths;
    dh_cl_lengths = cl_lengths;
    dh_cl_tokens = cl_tokens;
    dh_hclen = !hclen;
  }

(* Exact bit costs.  Header: 3 block bits + HLIT(5) + HDIST(5) +
   HCLEN(4) + 3*hclen + cl tokens.  Body: per token, code length
   plus extra bits, plus end-of-block. *)
let deflate_body_bits tokens lit_lengths dist_lengths =
  let bits = ref lit_lengths.(256) in
  List.iter
    (function
      | P.Literal byte -> bits := !bits + lit_lengths.(byte)
      | P.Match (length, distance) ->
          let sym, _, extra = P.length_code_of length in
          let dsym, _, dextra = P.dist_code_of distance in
          bits :=
            !bits + lit_lengths.(sym) + extra + dist_lengths.(dsym)
            + dextra)
    tokens;
  !bits

let deflate_dynamic_bits tokens header =
  let header_bits =
    3 + 5 + 5 + 4 + (3 * header.dh_hclen)
    + List.fold_left
        (fun acc token ->
          acc
          +
          match token with
          | Cl_literal sym -> header.dh_cl_lengths.(sym)
          | Cl_repeat (sym, _, extra) ->
              header.dh_cl_lengths.(sym) + extra)
        0 header.dh_cl_tokens
  in
  header_bits
  + deflate_body_bits tokens header.dh_lit_lengths
      header.dh_dist_lengths

let deflate_fixed_bits tokens =
  3 + deflate_body_bits tokens P.fixed_lit_lengths P.fixed_dist_lengths

let deflate_stored_bits data_len =
  (* Per 65535-byte stored block: 3 header bits padded to a byte
     boundary + LEN/NLEN (4 bytes) + payload. *)
  let blocks = max 1 ((data_len + 65534) / 65535) in
  (blocks * 40) + (data_len * 8)

type deflate_block_choice = Block_stored | Block_fixed | Block_dynamic

let deflate_block_choice_name = function
  | Block_stored -> "stored"
  | Block_fixed -> "fixed"
  | Block_dynamic -> "dynamic"

(* The choice: smallest exact bit cost wins; ties prefer fixed
   over dynamic (no header risk) and dynamic over stored.
   Level none forces stored; fast still evaluates all three for
   the token stream it produced (miniz fast path differs in
   match search, not in block-type validity). *)
let deflate_choose_block ~level ~data_len tokens =
  match level with
  | Deflate_none -> Block_stored
  | _ ->
      let header = deflate_dynamic_header tokens in
      let dynamic = deflate_dynamic_bits tokens header in
      let fixed = deflate_fixed_bits tokens in
      let stored = deflate_stored_bits data_len in
      if fixed <= dynamic && fixed <= stored then Block_fixed
      else if dynamic <= stored then Block_dynamic
      else Block_stored

let deflate_emit_tokens bw tokens lit_lengths dist_lengths =
  let lit_codes = P.canonical_codes lit_lengths in
  let dist_codes = P.canonical_codes dist_lengths in
  List.iter
    (function
      | P.Literal byte ->
          P.bw_put_code bw lit_codes.(byte) lit_lengths.(byte)
      | P.Match (length, distance) ->
          let sym, extra_val, extra_bits = P.length_code_of length in
          P.bw_put_code bw lit_codes.(sym) lit_lengths.(sym);
          if extra_bits > 0 then P.bw_put bw extra_val extra_bits;
          let dsym, dextra_val, dextra_bits = P.dist_code_of distance in
          P.bw_put_code bw dist_codes.(dsym) dist_lengths.(dsym);
          if dextra_bits > 0 then P.bw_put bw dextra_val dextra_bits)
    tokens;
  P.bw_put_code bw lit_codes.(256) lit_lengths.(256)

let deflate_emit_dynamic_block bw ~bfinal tokens =
  let header = deflate_dynamic_header tokens in
  P.bw_put bw (if bfinal then 1 else 0) 1;
  P.bw_put bw 2 2;
  (* BTYPE=10 dynamic Huffman *)
  P.bw_put bw (Array.length header.dh_lit_lengths - 257) 5;
  P.bw_put bw (Array.length header.dh_dist_lengths - 1) 5;
  P.bw_put bw (header.dh_hclen - 4) 4;
  for i = 0 to header.dh_hclen - 1 do
    P.bw_put bw header.dh_cl_lengths.(P.code_length_order.(i)) 3
  done;
  let cl_codes = P.canonical_codes header.dh_cl_lengths in
  List.iter
    (function
      | Cl_literal sym ->
          P.bw_put_code bw cl_codes.(sym) header.dh_cl_lengths.(sym)
      | Cl_repeat (sym, extra_val, extra_bits) ->
          P.bw_put_code bw cl_codes.(sym) header.dh_cl_lengths.(sym);
          P.bw_put bw extra_val extra_bits)
    header.dh_cl_tokens;
  (* Body codes need full-length arrays; trimmed tails are zero
     lengths for unused symbols, which tokens never reference. *)
  let lit_full = Array.make 286 0 in
  Array.blit header.dh_lit_lengths 0 lit_full 0
    (Array.length header.dh_lit_lengths);
  let dist_full = Array.make 30 0 in
  Array.blit header.dh_dist_lengths 0 dist_full 0
    (Array.length header.dh_dist_lengths);
  deflate_emit_tokens bw tokens lit_full dist_full

let deflate_emit_fixed_block bw ~bfinal tokens =
  P.bw_put bw (if bfinal then 1 else 0) 1;
  P.bw_put bw 1 2;
  deflate_emit_tokens bw tokens P.fixed_lit_lengths P.fixed_dist_lengths

(* Whole-stream encoder with the dynamic choice.  Input is split
   into blocks of at most 256 KiB so header cost amortises the
   way miniz block flushing does; each block tokenises
   independently (window reset is always valid). *)
let deflate_block_size = 262144

let deflate_dynamic data =
  let n = String.length data in
  if n = 0 then P.deflate_fixed data
  else begin
    let bw = P.bw_create () in
    let rec go off =
      let chunk_len = min deflate_block_size (n - off) in
      let chunk = String.sub data off chunk_len in
      let last = off + chunk_len >= n in
      deflate_emit_dynamic_block bw ~bfinal:last
        (P.lz77_tokenize chunk);
      if not last then go (off + chunk_len)
    in
    go 0;
    P.bw_finish bw
  end

let deflate_with_level ~level data =
  match level with
  | Deflate_none -> P.deflate_stored data
  | _ ->
      let n = String.length data in
      if n = 0 then P.deflate_fixed data
      else begin
        let bw = P.bw_create () in
        let rec go off =
          let chunk_len = min deflate_block_size (n - off) in
          let chunk = String.sub data off chunk_len in
          let tokens = P.lz77_tokenize chunk in
          let last = off + chunk_len >= n in
          (match
             deflate_choose_block ~level ~data_len:chunk_len tokens
           with
          | Block_dynamic ->
              deflate_emit_dynamic_block bw ~bfinal:last tokens
          | Block_fixed -> deflate_emit_fixed_block bw ~bfinal:last tokens
          | Block_stored ->
              (* Stored emission is whole-stream in round 10; for a
                 single-block stream reuse it, otherwise fall back
                 to fixed for this block (never larger by more
                 than the header). *)
              if off = 0 && last then
                Buffer.add_string bw.P.bw_buf (P.deflate_stored chunk)
              else deflate_emit_fixed_block bw ~bfinal:last tokens);
          if not last then go (off + chunk_len)
        in
        go 0;
        P.bw_finish bw
      end

(* gzip/zlib framing over the choosing encoder (flate2
   GzEncoder::new(w, Compression::default/fast) call sites:
   rollout_archive + plugin bundle = default, feedback envelope
   = fast).  Header/trailer bytes match round-10 framing. *)
let gzip_encode_level ~level ?(mtime = 0l) data =
  let b = Buffer.create (String.length data + 64) in
  Buffer.add_string b "\x1f\x8b\x08\x00";
  for i = 0 to 3 do
    Buffer.add_char b
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical mtime (8 * i)) 0xffl)))
  done;
  (* XFL: 2 for best, 4 for fast, 0 otherwise (RFC 1952). *)
  let xfl =
    match level with Deflate_best -> 2 | Deflate_fast -> 4 | _ -> 0
  in
  Buffer.add_char b (Char.chr xfl);
  Buffer.add_char b '\xff';
  Buffer.add_string b (deflate_with_level ~level data);
  let crc = P.crc32 data in
  for i = 0 to 3 do
    Buffer.add_char b
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical crc (8 * i)) 0xffl)))
  done;
  let isize = Int32.of_int (String.length data) in
  for i = 0 to 3 do
    Buffer.add_char b
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical isize (8 * i)) 0xffl)))
  done;
  Buffer.contents b

let zlib_encode_level ~level data =
  (* CMF=0x78; FLG FLEVEL bits: 0 none/fastest, 1 fast, 2 default,
     3 best, with check bits making (CMF*256+FLG) mod 31 = 0. *)
  let flevel =
    match level with
    | Deflate_none -> 0
    | Deflate_fast -> 1
    | Deflate_default -> 2
    | Deflate_best -> 3
  in
  let flg_base = flevel lsl 6 in
  let check = (31 - (((0x78 lsl 8) + flg_base) mod 31)) mod 31 in
  let header =
    String.make 1 (Char.chr 0x78) ^ String.make 1 (Char.chr (flg_base + check))
  in
  let adler = P.adler32 data in
  let trailer = Bytes.create 4 in
  for i = 0 to 3 do
    Bytes.set trailer i
      (Char.chr
         (Int32.to_int
            (Int32.logand
               (Int32.shift_right_logical adler (8 * (3 - i)))
               0xffl)))
  done;
  header ^ deflate_with_level ~level data ^ Bytes.to_string trailer

(* ================================================================ *)
(* 3. Sandbox helper inner policy bodies                             *)
(* ================================================================ *)

(* sandboxing/src/linux_policy.rs: freeze environment-dependent
   filesystem rules before encoding the Linux helper command.
   Entry model mirrors protocol FileSystemSandboxEntry: a path
   (concrete, special :root/:tmpdir/:home-ish, or glob) plus an
   access mode (deny < read < write). *)
type fs_access = Fs_deny | Fs_read | Fs_write

let fs_access_can_read = function Fs_deny -> false | _ -> true
let fs_access_can_write = function Fs_write -> true | _ -> false

let fs_access_rank = function Fs_deny -> 0 | Fs_read -> 1 | Fs_write -> 2

type fs_entry_path =
  | Fs_concrete of string
  | Fs_special_root
  | Fs_special_tmpdir
  | Fs_glob of string

type fs_entry = { fe_path : fs_entry_path; fe_access : fs_access }

let fs_entry path access = { fe_path = path; fe_access = access }

let fs_has_full_disk_write entries =
  List.exists
    (fun e -> e.fe_path = Fs_special_root && fs_access_can_write e.fe_access)
    entries

let fs_has_full_disk_read entries =
  List.exists
    (fun e -> e.fe_path = Fs_special_root && fs_access_can_read e.fe_access)
    entries

(* home_relative_suffix (Posix convention): "~/..." and "~" forms. *)
let home_relative_suffix path =
  if path = "~" then Some ""
  else if starts_with path "~/" then
    Some (String.sub path 1 (String.length path - 1))
  else None

let strip_leading_slashes s =
  let i = ref 0 in
  while !i < String.length s && s.[!i] = '/' do
    incr i
  done;
  String.sub s !i (String.length s - !i)

let join_path base suffix =
  if suffix = "" then base
  else if base = "/" then "/" ^ strip_leading_slashes suffix
  else base ^ "/" ^ strip_leading_slashes suffix

type linux_binding = {
  lb_command_cwd : (string * string) option;
  (* canonical cwd path + "dev:ino" identity *)
  lb_ceiling : fs_access option;
  lb_implicit_tmpdir_root : string option;
  lb_original_legacy : fs_entry list option;
}

let linux_binding_needs_encoding binding = binding.lb_ceiling <> None

(* LinuxBinding::for_policy: keep the ceiling only when the bound
   policy (after runtime grants) would exceed it -- full-disk
   write always exceeds; full-disk read exceeds a deny ceiling. *)
let linux_binding_for_policy binding entries =
  let ceiling =
    match binding.lb_ceiling with
    | None -> None
    | Some ceiling ->
        if
          fs_has_full_disk_write entries
          || ((not (fs_access_can_read ceiling))
             && fs_has_full_disk_read entries)
        then Some ceiling
        else None
  in
  { binding with lb_ceiling = ceiling }

(* bind_linux_paths: resolve :tmpdir against the command env/cwd
   and home-relative deny globs against the executor home.
   [canonical_cwd] is (canonical path, "dev:ino") for the command
   cwd, supplied by the integrator (metadata + canonicalize);
   it is only demanded when a relative TMPDIR must be frozen. *)
type linux_bind_error =
  | Linux_bind_invalid_input of string
  | Linux_bind_unsupported of string

let linux_bind_error_message = function
  | Linux_bind_invalid_input msg -> msg
  | Linux_bind_unsupported msg -> msg

let bind_linux_paths ~entries ~command_env ~policy_cwd ~canonical_cwd
    ~user_home =
  let env_home =
    match List.assoc_opt "HOME" command_env with
    | Some home when home <> "" -> Some home
    | _ -> None
  in
  let home = match env_home with Some _ as h -> h | None -> user_home in
  let tmpdir =
    match List.assoc_opt "TMPDIR" command_env with
    | Some value when value <> "" -> Some value
    | _ -> None
  in
  let entries =
    if tmpdir = None then
      List.filter (fun e -> e.fe_path <> Fs_special_tmpdir) entries
    else entries
  in
  let resolved_cwd = ref None in
  let tmpdir_writes = ref 0 in
  let implicit_tmpdir_root = ref None in
  let error = ref None in
  let bound =
    List.map
      (fun entry ->
        if !error <> None then entry
        else
          match entry.fe_path with
          | Fs_special_tmpdir -> (
              match tmpdir with
              | None ->
                  error :=
                    Some
                      (Linux_bind_invalid_input
                         "TMPDIR entry without TMPDIR in environment");
                  entry
              | Some value ->
                  let path =
                    match (home_relative_suffix value, home) with
                    | Some suffix, Some home_dir ->
                        join_path home_dir (strip_leading_slashes suffix)
                    | _ -> value
                  in
                  let path =
                    if starts_with path "/" then Ok path
                    else
                      (* Relative TMPDIR belongs to the command cwd,
                         which can differ from the policy cwd; the
                         helper's getcwd follows symlinks, hence the
                         canonical form + identity. *)
                      match canonical_cwd with
                      | None ->
                          Error
                            (Linux_bind_invalid_input
                               "relative TMPDIR requires command cwd")
                      | Some (canonical, identity) ->
                          resolved_cwd := Some (canonical, identity);
                          Ok (join_path canonical path)
                  in
                  match path with
                  | Error err ->
                      error := Some err;
                      entry
                  | Ok path ->
                      if fs_access_can_write entry.fe_access then begin
                        incr tmpdir_writes;
                        implicit_tmpdir_root := Some path
                      end;
                      { entry with fe_path = Fs_concrete path })
          | Fs_glob pattern when entry.fe_access = Fs_deny -> (
              match home_relative_suffix pattern with
              | None -> entry
              | Some suffix -> (
                  match home with
                  | None ->
                      error :=
                        Some
                          (Linux_bind_invalid_input
                             (Printf.sprintf
                                "unable to resolve deny-read glob \
                                 pattern `%s` without executor home"
                                pattern));
                      entry
                  | Some home_dir ->
                      (* Upstream joins the home path onto the policy
                         cwd (a relative HOME is policy-cwd-relative)
                         and validates the glob directory. *)
                      let directory =
                        if starts_with home_dir "/" then home_dir
                        else join_path policy_cwd home_dir
                      in
                      {
                        entry with
                        fe_path =
                          Fs_glob
                            (join_path directory
                               (strip_leading_slashes suffix));
                      }))
          | _ -> entry)
      entries
  in
  match !error with
  | Some err -> Error err
  | None ->
      (* An explicit writable grant for the same path keeps its
         repository-metadata protections: the implicit tmpdir root
         survives only when every writable grant for that path is
         one of the frozen tmpdir writes (:root counts when the
         tmpdir is "/" itself). *)
      let implicit =
        match !implicit_tmpdir_root with
        | None -> None
        | Some tmpdir_path ->
            let writable_grants =
              List.filter
                (fun e ->
                  fs_access_can_write e.fe_access
                  &&
                  match e.fe_path with
                  | Fs_concrete path -> path = tmpdir_path
                  | Fs_special_root -> tmpdir_path = "/"
                  | _ -> false)
                bound
            in
            if List.length writable_grants = !tmpdir_writes then
              Some tmpdir_path
            else None
      in
      Ok (bound, !resolved_cwd, implicit)

(* bind_linux_policy_environment: decide the ceiling before
   freezing.  Freezing :tmpdir can alias an existing rule in
   either direction, so the approved confinement ceiling is kept
   even if concrete grants now look broader.  Legacy Landlock
   checking is armed when tmpdir binds or a home-relative deny
   glob exists. *)
let bind_linux_policy_environment ~entries ~command_env ~policy_cwd
    ~canonical_cwd ~user_home ~legacy_landlock =
  let binds_tmpdir =
    List.exists (fun e -> e.fe_path = Fs_special_tmpdir) entries
  in
  let ceiling =
    if (not binds_tmpdir) || fs_has_full_disk_write entries then None
    else if fs_has_full_disk_read entries then Some Fs_read
    else Some Fs_deny
  in
  let check_legacy =
    legacy_landlock
    && (binds_tmpdir
       || List.exists
            (fun e ->
              match e.fe_path with
              | Fs_glob pattern ->
                  e.fe_access = Fs_deny
                  && home_relative_suffix pattern <> None
              | _ -> false)
            entries)
  in
  let original_legacy = if check_legacy then Some entries else None in
  match
    bind_linux_paths ~entries ~command_env ~policy_cwd ~canonical_cwd
      ~user_home
  with
  | Error _ as e -> e
  | Ok (bound, command_cwd, implicit_tmpdir_root) ->
      let binding =
        if
          ceiling <> None || check_legacy || command_cwd <> None
          || implicit_tmpdir_root <> None
        then
          Some
            {
              lb_command_cwd = command_cwd;
              lb_ceiling = ceiling;
              lb_implicit_tmpdir_root = implicit_tmpdir_root;
              lb_original_legacy = original_legacy;
            }
        else None
      in
      Ok (bound, binding)

(* linux_helper_permissions: encode a real root grant as the
   literal "/" path when binding would enable the helper's
   full-disk shortcut, re-adding a symbolic :root read entry when
   full read survives under a read ceiling.  With a legacy
   original, the encoded policy must stay semantically equivalent
   at the approved cwd/TMPDIR or the launch is Unsupported. *)
let linux_helper_permissions ~entries ~binding ~legacy_equivalent =
  match binding with
  | None -> Ok None
  | Some binding ->
      if
        (not (linux_binding_needs_encoding binding))
        && binding.lb_original_legacy = None
      then Ok None
      else begin
        let encoded =
          match binding.lb_ceiling with
          | None -> entries
          | Some ceiling ->
              let full_read = fs_has_full_disk_read entries in
              let rewritten =
                List.map
                  (fun e ->
                    if
                      e.fe_path = Fs_special_root
                      && fs_access_can_read e.fe_access
                    then { e with fe_path = Fs_concrete "/" }
                    else e)
                  entries
              in
              if full_read && fs_access_can_read ceiling then
                rewritten @ [ fs_entry Fs_special_root Fs_read ]
              else rewritten
        in
        match binding.lb_original_legacy with
        | Some _ when not legacy_equivalent ->
            Error
              (Linux_bind_unsupported
                 "binding this Linux policy would change legacy \
                  Landlock grants")
        | _ ->
            Ok
              (match binding.lb_ceiling with
              | Some _ -> Some encoded
              | None -> None)
      end

(* Effective access inside the helper: the most specific matching
   entry decides (longest concrete prefix; deny globs match by
   basename pattern and win ties); :root is the least specific.
   No match is deny.  This is the decision the Landlock/bwrap
   encoding must realise. *)
let glob_basename_matches pattern path =
  (* "*.pem" / "id_*" / literal basename forms used by credential
     deny globs. *)
  let basename =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  let pat_base =
    match String.rindex_opt pattern '/' with
    | Some i ->
        String.sub pattern (i + 1) (String.length pattern - i - 1)
    | None -> pattern
  in
  if starts_with pat_base "*." then
    let suffix =
      String.sub pat_base 1 (String.length pat_base - 1)
    in
    P.ends_with basename suffix
  else if P.ends_with pat_base "*" then
    starts_with basename
      (String.sub pat_base 0 (String.length pat_base - 1))
  else basename = pat_base

let fs_effective_access entries path =
  let path = P.normalize_lexical_path path in
  let best = ref None in
  let consider specificity access =
    match !best with
    | None -> best := Some (specificity, access)
    | Some (current, current_access) ->
        if
          specificity > current
          || (specificity = current
             && fs_access_rank access < fs_access_rank current_access)
        then best := Some (specificity, access)
  in
  List.iter
    (fun entry ->
      match entry.fe_path with
      | Fs_special_root -> consider 0 entry.fe_access
      | Fs_special_tmpdir -> ()
      | Fs_concrete root ->
          if P.path_is_within ~root path then
            consider (String.length root) entry.fe_access
      | Fs_glob pattern ->
          if entry.fe_access = Fs_deny && glob_basename_matches pattern path
          then consider (String.length pattern + 100000) Fs_deny)
    entries;
  match !best with None -> Fs_deny | Some (_, access) -> access

let fs_access_allows entries ~write path =
  let access = fs_effective_access entries path in
  if write then fs_access_can_write access else fs_access_can_read access

(* bwrap.rs argv construction (inner helper command): unshare
   user/net as policy requires, ro-bind the root filesystem or
   bind writable roots, tmpfs scratch, die-with-parent, new
   session, clearenv + explicit env, chdir, seccomp fd. *)
type bwrap_plan = {
  bw_network_enabled : bool;
  bw_read_roots : string list;
  bw_write_roots : string list;
  bw_full_read : bool;
  bw_cwd : string;
  bw_env : (string * string) list;
  bw_seccomp_fd : int option;
  bw_command : string list;
}

let bwrap_argv plan =
  let args = ref [ "bwrap"; "--unshare-user"; "--die-with-parent";
                   "--new-session" ] in
  let add items = args := !args @ items in
  if not plan.bw_network_enabled then add [ "--unshare-net" ];
  add [ "--unshare-pid"; "--unshare-ipc"; "--unshare-uts" ];
  if plan.bw_full_read then add [ "--ro-bind"; "/"; "/" ]
  else begin
    List.iter (fun root -> add [ "--ro-bind"; root; root ]) plan.bw_read_roots;
    add [ "--proc"; "/proc"; "--dev"; "/dev"; "--tmpfs"; "/tmp" ]
  end;
  List.iter (fun root -> add [ "--bind"; root; root ]) plan.bw_write_roots;
  (match plan.bw_seccomp_fd with
  | Some fd -> add [ "--seccomp"; string_of_int fd ]
  | None -> ());
  add [ "--clearenv" ];
  List.iter
    (fun (name, value) -> add [ "--setenv"; name; value ])
    plan.bw_env;
  add [ "--chdir"; plan.bw_cwd; "--" ];
  !args @ plan.bw_command

(* Seatbelt inner evaluation over the round-10 policy shape:
   deny-by-default; full read/write rules; per-root subpath
   allows minus excluded subpaths; write roots deny unlinking
   the root directory itself; network only when enabled, plus
   explicit unix-socket allows. *)
type seatbelt_request =
  | Seatbelt_file_read of string
  | Seatbelt_file_write of string
  | Seatbelt_file_unlink of string
  | Seatbelt_network_outbound
  | Seatbelt_network_bind
  | Seatbelt_unix_socket of string

let seatbelt_evaluate ~profile ~roots ~full_read ~full_write
    ~network_enabled ~extra_unix_sockets request =
  let under_root access path =
    List.exists
      (fun (root : P.seatbelt_root) ->
        root.P.sb_access = access
        && P.path_is_within ~root:root.P.sb_path path
        && not
             (List.exists
                (fun excluded -> P.path_is_within ~root:excluded path)
                root.P.sb_excluded_subpaths))
      roots
  in
  match request with
  | Seatbelt_file_read path ->
      full_read || under_root P.Seatbelt_read path
      || under_root P.Seatbelt_write path
      || (profile = P.Seatbelt_filesystem_helper)
      (* file-read-metadata *)
      || (profile = P.Seatbelt_process_with_inherited_terminal
         && path = "/dev/tty")
  | Seatbelt_file_write path ->
      full_write || under_root P.Seatbelt_write path
      || (profile = P.Seatbelt_process_with_inherited_terminal
         && path = "/dev/tty")
  | Seatbelt_file_unlink path ->
      (* Root directories themselves are unlink-denied even under
         a write grant. *)
      (full_write || under_root P.Seatbelt_write path)
      && not
           (List.exists
              (fun (root : P.seatbelt_root) ->
                root.P.sb_access = P.Seatbelt_write
                && P.normalize_lexical_path root.P.sb_path
                   = P.normalize_lexical_path path)
              roots)
  | Seatbelt_network_outbound | Seatbelt_network_bind -> network_enabled
  | Seatbelt_unix_socket path ->
      network_enabled
      || List.exists
           (fun socket -> P.path_is_within ~root:socket path)
           extra_unix_sockets

(* Windows inner evaluation: restricted-token SID set + DACL
   (round-10 ace model) + job limits.  A write is allowed only
   when some token SID is granted write and none is deny-write;
   deny-read on a filesystem root is refused outright. *)
type windows_token = {
  wt_sids : string list;
  wt_integrity : [ `Low | `Medium | `High ];
  wt_restricted : bool;
}

let windows_evaluate_access ~token ~aces ~write path =
  if (not write) && P.windows_is_filesystem_root path then
    Error (P.windows_deny_read_root_error path)
  else begin
    let mask =
      if write then P.file_generic_write else P.file_generic_read
    in
    let denied =
      List.exists
        (fun sid ->
          if write then P.dacl_has_write_deny aces sid
          else P.dacl_has_read_deny aces sid)
        token.wt_sids
    in
    let granted =
      List.exists (fun sid -> P.dacl_grants aces sid mask) token.wt_sids
    in
    Ok (granted && not denied)
  end

let windows_job_allows_spawn ~limits ~active_processes =
  match limits.P.wj_active_process_limit with
  | None -> true
  | Some limit -> active_processes < limit

(* ================================================================ *)
(* 4. App-server protocol execution after the method gate            *)
(* ================================================================ *)

(* error_code.rs constants and shapes. *)
let rpc_invalid_request_code = -32600
let rpc_method_not_found_code = -32601
let rpc_invalid_params_code = -32602
let rpc_internal_error_code = -32603
let rpc_overloaded_code = -32001
let rpc_input_too_large_code = "input_too_large"

type rpc_error = {
  re_code : int;
  re_message : string;
  re_data_reason : string option;
}

let rpc_error code message =
  { re_code = code; re_message = message; re_data_reason = None }

let rpc_invalid_request message = rpc_error rpc_invalid_request_code message

let rpc_method_not_found message =
  rpc_error rpc_method_not_found_code message

let rpc_invalid_params message = rpc_error rpc_invalid_params_code message
let rpc_internal_error message = rpc_error rpc_internal_error_code message

(* turn_admission draining: admitted work finishes, new turn work
   is rejected with the serverShuttingDown reason payload. *)
let rpc_server_draining_error =
  {
    re_code = rpc_invalid_request_code;
    re_message = "Server is draining; retry after reconnecting";
    re_data_reason = Some "serverShuttingDown";
  }

let rpc_not_initialized_error = rpc_invalid_request "Not initialized"

(* ClientRequest::try_from failure wrapping in handle_client_request:
   a malformed/unknown request never reaches dispatch. *)
let rpc_invalid_request_of_parse_error err =
  rpc_invalid_request ("Invalid request: " ^ err)

let rpc_method_not_implemented method_ =
  rpc_method_not_found (method_ ^ " is not implemented yet")

(* experimental_required_message (app-server-protocol): an
   experimental method/field without the initialize opt-in. *)
let rpc_experimental_required_message reason =
  Printf.sprintf
    "%s is experimental and requires experimentalApi capability" reason

(* Connection session state: initialize is the only request
   admitted before initialization, it succeeds at most once
   (OnceLock), and only a successful initialize activates the
   connection (registration/attestation follow activation). *)
type rpc_session = {
  rs_initialized : bool;
  rs_experimental_api : bool;
  rs_client_name : string option;
  rs_client_version : string option;
  rs_auth_current : bool;
  rs_gate_accepting : bool;
  rs_gate_closed : bool;
  rs_inflight : int;
}

let rpc_session_new =
  {
    rs_initialized = false;
    rs_experimental_api = false;
    rs_client_name = None;
    rs_client_version = None;
    rs_auth_current = true;
    rs_gate_accepting = true;
    rs_gate_closed = false;
    rs_inflight = 0;
  }

let rpc_session_initialize session ~experimental_api ~client_name
    ~client_version =
  if session.rs_initialized then
    Error (rpc_invalid_request "Already initialized")
  else
    Ok
      {
        session with
        rs_initialized = true;
        rs_experimental_api = experimental_api;
        rs_client_name = client_name;
        rs_client_version = client_version;
      }

(* Originator scope for handler execution: client name or "none". *)
let rpc_originator session =
  Option.value session.rs_client_name ~default:"none"

(* Turn admission classes from dispatch_initialized_client_request:
   runtime-changing requests admit once (already-admitted work
   finishes normally across a drain); turn work admits and is
   rechecked when it leaves the serialization queue (queued turn
   work must observe a newly closed gate); everything else needs
   no permit. *)
type rpc_admission_class =
  | Admission_none
  | Admission_runtime (* admit, no recheck *)
  | Admission_turn (* admit + recheck at execution *)

let rpc_runtime_methods =
  [
    "thread/start";
    "thread/fork";
    "thread/resume";
    "thread/revert";
    "thread/settings/update";
    "thread/environment/attach";
    "turn/settings/update";
    "thread/delete";
    "thread/archive";
  ]

let rpc_turn_methods =
  [
    "thread/sample";
    "thread/guardianReview";
    "turn/start";
    "turn/steer";
    "review/start";
    "thread/compact/start";
    "thread/shellCommand";
    "thread/queue/start";
    "thread/realtime/start";
  ]

let rpc_admission_class method_ =
  if List.mem method_ rpc_runtime_methods then Admission_runtime
  else if List.mem method_ rpc_turn_methods then Admission_turn
  else Admission_none

let rpc_admission_recheck = function
  | Admission_turn -> true
  | Admission_runtime | Admission_none -> false

(* Processor routing after the gate (handle_initialized_client_
   request match arms, grouped by owning processor).  Unknown
   methods are method-not-found; "initialize" reaching this layer
   is an upstream panic, modelled as internal error here. *)
type rpc_processor =
  | Proc_initialize
  | Proc_thread
  | Proc_turn
  | Proc_config
  | Proc_account
  | Proc_fs
  | Proc_mcp
  | Proc_plugin_marketplace
  | Proc_remote_control
  | Proc_environment
  | Proc_feedback
  | Proc_command_exec
  | Proc_model
  | Proc_diagnostics
  | Proc_user_verification
  | Proc_external_agent
  | Proc_unknown

let rpc_processor_name = function
  | Proc_initialize -> "initialize"
  | Proc_thread -> "thread"
  | Proc_turn -> "turn"
  | Proc_config -> "config"
  | Proc_account -> "account"
  | Proc_fs -> "fs"
  | Proc_mcp -> "mcp"
  | Proc_plugin_marketplace -> "plugin/marketplace"
  | Proc_remote_control -> "remote-control"
  | Proc_environment -> "environment"
  | Proc_feedback -> "feedback"
  | Proc_command_exec -> "command/exec"
  | Proc_model -> "model"
  | Proc_diagnostics -> "diagnostics"
  | Proc_user_verification -> "user-verification"
  | Proc_external_agent -> "external-agent"
  | Proc_unknown -> "unknown"

let rpc_processor_of_method method_ =
  let prefix p = starts_with method_ p in
  if method_ = "initialize" then Proc_initialize
  else if prefix "thread/" || prefix "thread" && contains method_ "/" then
    if
      List.mem method_
        [ "turn/start"; "turn/steer"; "turn/interrupt" ]
    then Proc_turn
    else Proc_thread
  else if prefix "turn/" || method_ = "review/start" then Proc_turn
  else if prefix "config" then Proc_config
  else if prefix "account" then Proc_account
  else if prefix "fs/" || prefix "fuzzyFileSearch/" then Proc_fs
  else if prefix "mcp" then Proc_mcp
  else if prefix "plugin" || prefix "marketplace" || prefix "app/" then
    Proc_plugin_marketplace
  else if prefix "remoteControl" then Proc_remote_control
  else if prefix "environment/" then Proc_environment
  else if prefix "feedback/" then Proc_feedback
  else if prefix "command/" then Proc_command_exec
  else if prefix "model" || prefix "collaborationMode/" then Proc_model
  else if prefix "serverDiagnostics" || prefix "windowsSandbox" then
    Proc_diagnostics
  else if prefix "userVerification" then Proc_user_verification
  else if prefix "externalAgentConfig" then Proc_external_agent
  else Proc_unknown

(* Serialization scopes (protocol common.rs): global keys
   serialise across the connection, shared-read globals allow
   concurrent readers, thread scopes serialise per thread id
   (thread-or-path falls back to the path when the id is empty);
   unscoped requests spawn immediately. *)
type rpc_serialization_scope =
  | Scope_none
  | Scope_global of string
  | Scope_global_shared_read of string
  | Scope_thread of string
  | Scope_thread_path of string

let rpc_scope_key ~connection_id = function
  | Scope_none -> None
  | Scope_global key ->
      Some (Printf.sprintf "%d:global:%s" connection_id key)
  | Scope_global_shared_read key ->
      Some (Printf.sprintf "%d:global-shared-read:%s" connection_id key)
  | Scope_thread thread_id ->
      Some (Printf.sprintf "%d:thread:%s" connection_id thread_id)
  | Scope_thread_path path ->
      Some (Printf.sprintf "%d:thread-path:%s" connection_id path)

let rpc_thread_or_path_scope ~thread_id ~path =
  if thread_id <> "" then Scope_thread thread_id
  else
    match path with
    | Some path -> Scope_thread_path path
    | None -> Scope_none

(* Default scope classification by method family: config writes
   and account mutations are global, config/account reads are
   shared-read, thread/turn work is per-thread when an id is
   known, the rest is unscoped. *)
let rpc_default_scope ~method_ ~thread_id =
  let is_write =
    P.ends_with method_ "/write" || P.ends_with method_ "batchWrite"
    || P.ends_with method_ "/set" || P.ends_with method_ "/start"
       && starts_with method_ "account/"
  in
  if starts_with method_ "config" || starts_with method_ "account" then
    if is_write then Scope_global "config-account"
    else Scope_global_shared_read "config-account"
  else
    match thread_id with
    | Some id
      when starts_with method_ "thread/" || starts_with method_ "turn/" ->
        Scope_thread id
    | _ -> Scope_none

(* connection_rpc_gate.rs: closing prevents queued handlers from
   starting while started handlers finish; auth ownership loss
   also closes the gate; shutdown = close + wait for inflight. *)
let rpc_gate_is_closed session =
  session.rs_gate_closed || not session.rs_auth_current

let rpc_gate_run_admitted session =
  session.rs_gate_accepting && not (rpc_gate_is_closed session)

let rpc_gate_close session =
  { session with rs_gate_accepting = false; rs_gate_closed = true }

let rpc_gate_shutdown_complete session =
  (not session.rs_gate_accepting) && session.rs_inflight = 0

(* One dispatched request, post-gate. *)
type rpc_request = {
  rq_id : string;
  rq_method : string;
  rq_experimental_reason : string option;
  rq_thread_id : string option;
}

type rpc_outcome =
  | Rpc_responded of string (* handler payload tag *)
  | Rpc_error_sent of rpc_error
  | Rpc_dropped_by_gate (* queued handler never started *)
  | Rpc_activated (* initialize success: connection activation *)

(* dispatch_initialized_client_request + queued execution, as a
   driver over integrator callbacks:
   - not initialized -> invalid request, handler never runs;
   - experimental without opt-in -> invalid request;
   - admission (draining -> server-draining error) before queueing;
   - mcp event-stream / thread-search cancel targets resolve
     before queueing (modelled as pre-queue steps in the trace);
   - execution rechecks turn admission, runs the handler inside
     the originator scope, sends any handler error;
   - a closed rpc gate drops the queued handler unpolled.
   The returned trace is the step order for differential checks. *)
let rpc_dispatch session ~draining ~request ~handle =
  let trace = ref [] in
  let step name = trace := name :: !trace in
  let finish outcome = (outcome, List.rev !trace) in
  if request.rq_method = "initialize" then begin
    step "initialize";
    match
      rpc_session_initialize session
        ~experimental_api:session.rs_experimental_api
        ~client_name:session.rs_client_name
        ~client_version:session.rs_client_version
    with
    | Ok _ ->
        step "activate";
        finish Rpc_activated
    | Error err -> finish (Rpc_error_sent err)
  end
  else if not session.rs_initialized then begin
    step "reject-not-initialized";
    finish (Rpc_error_sent rpc_not_initialized_error)
  end
  else
    match request.rq_experimental_reason with
    | Some reason when not session.rs_experimental_api ->
        step "reject-experimental";
        finish
          (Rpc_error_sent
             (rpc_invalid_request
                (rpc_experimental_required_message reason)))
    | _ -> begin
        step "track-initialized-request";
        let admission = rpc_admission_class request.rq_method in
        let admitted =
          match admission with
          | Admission_none -> true
          | Admission_runtime | Admission_turn ->
              step "turn-admission-admit";
              not draining
        in
        if not admitted then
          finish (Rpc_error_sent rpc_server_draining_error)
        else begin
          if request.rq_method = "mcpServer/eventStream/start" then
            step "mcp-event-stream-start";
          if
            request.rq_method = "thread/search/cancel"
            || request.rq_method = "thread/search/stream/cancel"
          then step "search-cancellation-target";
          let scope =
            rpc_default_scope ~method_:request.rq_method
              ~thread_id:request.rq_thread_id
          in
          step
            (match scope with
            | Scope_none -> "spawn-unscoped"
            | _ -> "enqueue-serialized");
          if not (rpc_gate_run_admitted session) then begin
            step "gate-dropped";
            finish Rpc_dropped_by_gate
          end
          else if rpc_admission_recheck admission && draining then begin
            step "turn-admission-recheck";
            finish (Rpc_error_sent rpc_server_draining_error)
          end
          else begin
            if rpc_admission_recheck admission then
              step "turn-admission-recheck";
            step ("originator:" ^ rpc_originator session);
            step
              ("handle:"
              ^ rpc_processor_name
                  (rpc_processor_of_method request.rq_method));
            match handle request with
            | Ok payload -> finish (Rpc_responded payload)
            | Error err ->
                step "send-error";
                finish (Rpc_error_sent err)
          end
        end
      end

(* Peer responses/errors route to the outgoing notifier by
   connection + request id; they never enter request dispatch. *)
type rpc_peer_message =
  | Peer_response of { pm_id : string; pm_result : string }
  | Peer_error of { pm_id : string; pm_error : rpc_error }

let rpc_peer_route = function
  | Peer_response { pm_id; _ } -> ("notify-client-response", pm_id)
  | Peer_error { pm_id; _ } -> ("notify-client-error", pm_id)

(* In-process overload: bounded request queue full ->
   OVERLOADED (-32001), distinct from draining. *)
let rpc_overloaded_error =
  rpc_error rpc_overloaded_code "Server overloaded; retry later"

let rpc_admit_in_process ~queued ~capacity =
  if queued >= capacity then Error rpc_overloaded_error else Ok ()

(* ================================================================ *)
(* 5. bin/main root wiring: cli-side dispatch plan                   *)
(* ================================================================ *)

(* cli/src/main.rs main(): build-info init, resume-token strip
   before helpers/threads, remote-control env take, arg0 dispatch
   (helper roles pre-runtime), sandbox-launcher argv1 check
   (linux/macos, exactly one arg), then dispatch_cli; a returned
   TUI future is awaited after the dispatcher finishes polling.
   This is the plan occx/bin/main.ml consumes; bin/main is not
   modified by this track. *)
type root_step =
  | Root_build_info_init
  | Root_strip_resume_token
  | Root_take_remote_control_env
  | Root_arg0_dispatch
  | Root_sandbox_launcher_check
  | Root_parse_argv
  | Root_pre_dispatch_guards
  | Root_load_config
  | Root_execute_subcommand of string
  | Root_await_tui
  | Root_exit of int

let root_step_name = function
  | Root_build_info_init -> "build-info-init"
  | Root_strip_resume_token -> "strip-resume-token"
  | Root_take_remote_control_env -> "take-remote-control-env"
  | Root_arg0_dispatch -> "arg0-dispatch"
  | Root_sandbox_launcher_check -> "sandbox-launcher-check"
  | Root_parse_argv -> "parse-argv"
  | Root_pre_dispatch_guards -> "pre-dispatch-guards"
  | Root_load_config -> "load-config"
  | Root_execute_subcommand name -> "execute:" ^ name
  | Root_await_tui -> "await-tui"
  | Root_exit code -> Printf.sprintf "exit:%d" code

let root_sandbox_launcher_arg = "--codex-run-as-sandbox-launcher"

let root_sandbox_launcher_error =
  "--codex-run-as-sandbox-launcher does not accept additional arguments"

(* Sandbox-launcher pre-check: only linux/macos, argv1 exactly
   the marker, argc exactly 2 (program + marker). *)
type root_launcher_decision =
  | Launcher_not_requested
  | Launcher_run
  | Launcher_error of string

let root_launcher_decision ~platform argv =
  match (platform, argv) with
  | (Platform_linux | Platform_macos), marker :: rest
    when marker = root_sandbox_launcher_arg ->
      if rest = [] then Launcher_run
      else Launcher_error root_sandbox_launcher_error
  | _ -> Launcher_not_requested

(* Per-subcommand root classification: executor family, whether
   layered config loads before execution, whether --remote /
   --strict-config are rejected, and whether execution returns a
   deferred TUI future.  Derived from dispatch_cli arms +
   reject_* tables (round-3 dispatch module owns the wording). *)
type root_executor =
  | Exec_tui_interactive
  | Exec_exec_turn
  | Exec_app_server
  | Exec_daemon_lifecycle
  | Exec_local_command (* in-process, no turn *)
  | Exec_helper_process (* sandbox/exec-server/proxy style *)
  | Exec_print_and_exit (* completion/features/update banner *)

type root_subcommand_plan = {
  rsp_name : string;
  rsp_executor : root_executor;
  rsp_loads_config : bool;
  rsp_rejects_remote : bool;
  rsp_rejects_strict_config : bool;
  rsp_defers_tui : bool;
  rsp_wired_in_bin_main : bool;
  (* current occx/bin/main.ml: completion, app-server, exec and
     exec resume execute; everything else parses + loads config
     and exits 1 with the vertical-slice message *)
}

let root_plan_of_subcommand (sub : D.subcommand option) =
  let plan name executor loads_config rejects_remote rejects_strict
      defers_tui wired =
    {
      rsp_name = name;
      rsp_executor = executor;
      rsp_loads_config = loads_config;
      rsp_rejects_remote = rejects_remote;
      rsp_rejects_strict_config = rejects_strict;
      rsp_defers_tui = defers_tui;
      rsp_wired_in_bin_main = wired;
    }
  in
  match sub with
  | None ->
      plan "interactive" Exec_tui_interactive true false false true false
  | Some sub -> (
      let name = D.subcommand_name sub in
      match sub with
      | D.Agents | D.Resume | D.Fork ->
          plan name Exec_tui_interactive true false false true false
      | D.Exec -> plan name Exec_exec_turn true false false false true
      | D.Review -> plan name Exec_exec_turn true false false false false
      | D.App_server ->
          plan name Exec_app_server true false false false true
      | D.Completion ->
          plan name Exec_print_and_exit false true true false true
      | D.Features | D.Update ->
          plan name Exec_print_and_exit true true true false false
      | D.Doctor | D.Debug | D.Login | D.Logout | D.Mcp | D.Plugin
      | D.Archive | D.Queue | D.Delete | D.Unarchive
      | D.Migrate_rollouts | D.Migrate_nfs_db | D.Remote_control
      | D.App ->
          plan name Exec_local_command true true false false false
      | D.Tcp_tunnel | D.Sandbox | D.Execpolicy | D.Responses_api_proxy
      | D.Exec_server | D.Git_credential ->
          plan name Exec_helper_process true true true false false)

(* Full ordered plan for one invocation.  Parse outcomes short-
   circuit: help/version exit 0, clap error exit 2, before any
   config load.  Guards run before config load for the rejecting
   families; the TUI future, when returned, is awaited last. *)
type root_parse_outcome =
  | Root_help
  | Root_version
  | Root_clap_error
  | Root_parsed of D.subcommand option

let root_plan ~platform ~argv ~outcome =
  let prefix =
    [
      Root_build_info_init;
      Root_strip_resume_token;
      Root_take_remote_control_env;
      Root_arg0_dispatch;
      Root_sandbox_launcher_check;
    ]
  in
  match root_launcher_decision ~platform argv with
  | Launcher_run -> prefix @ [ Root_execute_subcommand "sandbox-launcher" ]
  | Launcher_error _ -> prefix @ [ Root_exit 1 ]
  | Launcher_not_requested -> (
      match outcome with
      | Root_help | Root_version ->
          prefix @ [ Root_parse_argv; Root_exit 0 ]
      | Root_clap_error -> prefix @ [ Root_parse_argv; Root_exit 2 ]
      | Root_parsed sub ->
          let plan = root_plan_of_subcommand sub in
          prefix
          @ [ Root_parse_argv; Root_pre_dispatch_guards ]
          @ (if plan.rsp_loads_config then [ Root_load_config ] else [])
          @ [ Root_execute_subcommand plan.rsp_name ]
          @ (if plan.rsp_defers_tui then [ Root_await_tui ] else [])
          @ [ Root_exit 0 ])

(* Gap table against current bin/main wiring, for the integrator:
   wired paths and the exit-1 vertical-slice fallback. *)
let root_bin_main_wired_paths =
  [
    [ "codex"; "completion" ];
    [ "codex"; "app-server" ];
    [ "codex"; "exec" ];
    [ "codex"; "exec"; "resume" ];
  ]

let root_bin_main_is_wired command_path =
  List.mem command_path root_bin_main_wired_paths

let root_vertical_slice_message ~what ~layers ~baseline =
  Printf.sprintf
    "occx vertical slice: %s parsed and config loaded (%d layers), \
     execution not yet implemented (upstream baseline %s)."
    what layers baseline

(* Root driver over integrator callbacks, in plan order, stopping
   at the first fatal step.  Each callback returns the process
   exit code to continue with (0) or a fatal message; help/version/
   clap-error presentation stays with the parse layer. *)
type root_callbacks = {
  rc_arg0_dispatch : unit -> (unit, string) result;
  rc_parse : unit -> (root_parse_outcome, string) result;
  rc_guards : D.subcommand option -> (unit, string) result;
  rc_load_config : D.subcommand option -> (unit, string) result;
  rc_execute : root_subcommand_plan -> (bool, string) result;
  (* returns true when a deferred TUI future was produced *)
  rc_await_tui : unit -> (unit, string) result;
}

let root_run ~platform ~argv callbacks =
  let trace = ref [] in
  let step s = trace := root_step_name s :: !trace in
  let finish result = (result, List.rev !trace) in
  step Root_build_info_init;
  step Root_strip_resume_token;
  step Root_take_remote_control_env;
  step Root_arg0_dispatch;
  match callbacks.rc_arg0_dispatch () with
  | Error msg -> finish (Error msg)
  | Ok () -> begin
      step Root_sandbox_launcher_check;
      match root_launcher_decision ~platform argv with
      | Launcher_error msg -> finish (Error msg)
      | Launcher_run ->
          step (Root_execute_subcommand "sandbox-launcher");
          let plan = root_plan_of_subcommand (Some D.Sandbox) in
          (match callbacks.rc_execute plan with
          | Ok _ -> finish (Ok 0)
          | Error msg -> finish (Error msg))
      | Launcher_not_requested -> begin
          step Root_parse_argv;
          match callbacks.rc_parse () with
          | Error msg -> finish (Error msg)
          | Ok Root_help | Ok Root_version -> finish (Ok 0)
          | Ok Root_clap_error -> finish (Ok 2)
          | Ok (Root_parsed sub) -> begin
              step Root_pre_dispatch_guards;
              match callbacks.rc_guards sub with
              | Error msg -> finish (Error msg)
              | Ok () -> begin
                  let plan = root_plan_of_subcommand sub in
                  let loaded =
                    if plan.rsp_loads_config then begin
                      step Root_load_config;
                      callbacks.rc_load_config sub
                    end
                    else Ok ()
                  in
                  match loaded with
                  | Error msg -> finish (Error msg)
                  | Ok () -> begin
                      step (Root_execute_subcommand plan.rsp_name);
                      match callbacks.rc_execute plan with
                      | Error msg -> finish (Error msg)
                      | Ok deferred_tui ->
                          if deferred_tui && plan.rsp_defers_tui then begin
                            step Root_await_tui;
                            match callbacks.rc_await_tui () with
                            | Ok () -> finish (Ok 0)
                            | Error msg -> finish (Error msg)
                          end
                          else finish (Ok 0)
                    end
                end
            end
        end
    end

(* Exit-code summary at the root (anyhow main Err = 1 with the
   Error line; clap = 2; help/version = 0; silent guard exits
   are 1 without the Error line -- round-5 table in cli_logic). *)
let root_exit_code_of_outcome = function
  | Root_help | Root_version -> 0
  | Root_clap_error -> 2
  | Root_parsed _ -> 0

let root_fatal_exit_code = 1
