(* Completeness deepening round 15 (2026-12-25): remote plugin
   bundle download + archive verification root supply, semantic
   1:1 at 52baeae.  Transcribes the本体 round 14 left as injected
   outcomes in codex_provider_plugin_store_bundle_root_semantics
   for plugin-materialization/src/remote_bundle.rs
   (download_remote_plugin_bundle_with_limit,
   read_response_body_with_limit, enforce_download_size_limit,
   allow_test_loopback_http_bundle_downloads,
   is_allowed_bundle_download_url / is_loopback_url at the
   download boundary) and the whole
   plugin-archive-verification crate (archive_verification.rs:
   RemotePluginArchiveDownload deserialization, DetachedSignature,
   verify; archive_signing_keys.rs: SigningKeyCache scope /
   single-flight refresh / fetch_signing_keys;
   install_telemetry.rs: PluginInstallTelemetry;
   cli_telemetry.rs: with_archive_verification_telemetry).

   The download is a real HTTP(S) GET over the reused native
   engine primitives (Codex_native_http channels / exchange /
   redirect shaping, Codex_http_client URL parsing and proxy
   routing): redirects are followed per reqwest policy, the
   final URL scheme is gated exactly as upstream (https, or
   loopback http under the debug test env var), non-success
   bodies are read up to 8KiB with the upstream truncation /
   read-error notes, and success bodies enforce the
   content-length and streaming size limits.  Error messages
   carry the host only, never the URL.

   Archive verification is real: signing metadata parsing with
   the upstream absent/present/malformed ladder, lowercase-hex
   digest and base64 signature bounds, SHA-256 digest check
   (Codex_encoding_utilities), authenticated signing-key fetch
   through the round-14 prepare_signing_key_request ladder
   (Codex_provider_plugin_remote_config_root_semantics) with
   the bounded scoped cache (8 scopes, header-fingerprint
   scope, single-flight refresh, TTL, purpose split between
   keys / eval_keys, response size and key-count caps), and
   RSA PKCS#1 v1.5 SHA-256 signature verification over the
   SPKI DER public key (2048..8192-bit modulus, as
   RSA_PKCS1_2048_8192_SHA256) with a Knuth-D bignum modexp
   transcribed here.  Signature and key material never cross
   the JSON boundary or appear in diagnostics; credential
   header values are used on the wire and for the cache
   fingerprint only, never returned.

   JSON boundary convention (as registered): the archive
   download object is {bundle_download_url, bundle_size_bytes,
   bundle_download_error, id, signing:{sha256, signature,
   key_id, algorithm}}; results are [{ok:true, ...}] /
   [{ok:false, error:{variant,message}}] with upstream
   RemotePluginBundleInstallError / ArchiveVerificationFailure
   variant names.  Copy complete first; literals verbatim.
   Overlap reused, not replaced: URL parsing / proxy routing /
   loopback classification from Codex_http_client, channels /
   HTTP-1.1 exchange / redirect shaping from
   Codex_native_http, SHA-256 from Codex_encoding_utilities,
   base64 from the archive-reconcile module, scope telemetry
   labels from Codex_provider_plugin_root_semantics. *)

module J = Codex_json
module H = Codex_http_client
module N = Codex_native_http
module E = Codex_encoding_utilities
module A = Codex_provider_plugin_archive_reconcile_root_semantics
module R = Codex_provider_plugin_root_semantics
module RC = Codex_provider_plugin_remote_config_root_semantics

let registry_count = 16
let codex_provider_plugin_bundle_download_verification_root_registry_count =
  registry_count

(* ---------- upstream constants, verbatim ---------- *)

let remote_plugin_bundle_download_timeout_secs = 60
let remote_plugin_bundle_max_download_bytes = 100 * 1024 * 1024
let remote_plugin_bundle_error_body_max_bytes = 8 * 1024
let test_allow_loopback_http_remote_plugin_bundles_env =
  "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS"

let archive_signing_algorithm = "RSA_PKCS1_SHA256"
let max_signature_base64_bytes = 2048
let max_key_id_bytes = 512
let archive_verification_event = "codex.plugins.archive_verification"
let archive_download_failed_event = "codex.plugins.archive_download_failed"
let marketplace_archive_purpose = "PLUGIN_RELEASE_ARCHIVE_SIGNING"
let eval_archive_purpose = "EVAL_PLUGIN_RELEASE_ARCHIVE_SIGNING"
let max_cached_scopes = 8
let max_signing_keys = 64
let max_signing_keys_response_bytes = 128 * 1024
let max_public_key_base64_bytes = 16 * 1024

(* ---------- JSON helpers ---------- *)

let field name j = J.get name j
let string_of_json = function J.Str s -> Some s | _ -> None

let headers_of_json j =
  match j with
  | J.Obj fields ->
      List.filter_map
        (fun (name, value) ->
          match value with J.Str v -> Some (name, v) | _ -> None)
        fields
  | _ -> []

let typed_error variant message =
  J.obj
    [ ("ok", J.bool false);
      ( "error",
        J.obj [ ("variant", J.str variant); ("message", J.str message) ] ) ]

let hex_encode s =
  let digits = "0123456789abcdef" in
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c ->
      let v = Char.code c in
      Buffer.add_char buf digits.[v lsr 4];
      Buffer.add_char buf digits.[v land 15])
    s;
  Buffer.contents buf

let hex_decode s =
  let value_of c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> -1
  in
  let n = String.length s in
  if n mod 2 = 1 then None
  else
    let buf = Buffer.create (n / 2) in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        let hi = value_of s.[i] and lo = value_of s.[i + 1] in
        if hi < 0 || lo < 0 then None
        else begin
          Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo));
          go (i + 2)
        end
    in
    go 0

(* Strict standard base64 (the STANDARD engine upstream):
   padded, canonical length, no whitespace. *)
let base64_decode_strict s =
  let n = String.length s in
  if n = 0 then Some ""
  else if n mod 4 <> 0 then None
  else
    let padding =
      if s.[n - 1] <> '=' then 0
      else if s.[n - 2] = '=' then 2
      else 1
    in
    let body = String.sub s 0 (n - padding) in
    if String.contains body '=' then None
    else
      match A.base64_decode s with
      | Error _ -> None
      | Ok decoded ->
          (* reject non-canonical trailing bits / spellings *)
          if A.base64_encode decoded = s then Some decoded else None

(* ---------- BundleDownloadError / verification / failure ---------- *)

type bundle_download_error =
  | Unsigned_blocked
  | Signature_rejected
  | Invalid_metadata
  | Url_unavailable

let bundle_download_error_as_str = function
  | Unsigned_blocked -> "unsigned_blocked"
  | Signature_rejected -> "signature_rejected"
  | Invalid_metadata -> "invalid_metadata"
  | Url_unavailable -> "url_unavailable"

let bundle_download_error_of_str = function
  | "unsigned_blocked" -> Some Unsigned_blocked
  | "signature_rejected" -> Some Signature_rejected
  | "invalid_metadata" -> Some Invalid_metadata
  | "url_unavailable" -> Some Url_unavailable
  | _ -> None

type plugin_archive_verification = Verified | Not_required

let plugin_archive_verification_as_str = function
  | Verified -> "verified"
  | Not_required -> "not_required"

type archive_verification_failure =
  | Malformed_metadata
  | Unsupported_archive_algorithm
  | Digest_mismatch
  | Digest_computation_failed
  | Authentication_required
  | Signing_keys_unavailable
  | Invalid_signing_keys_response
  | Unknown_signing_key
  | Unsupported_key_purpose
  | Unsupported_key_algorithm
  | Invalid_public_key
  | Signature_mismatch

let archive_verification_failure_as_str = function
  | Malformed_metadata -> "malformed_metadata"
  | Unsupported_archive_algorithm -> "unsupported_archive_algorithm"
  | Digest_mismatch -> "digest_mismatch"
  | Digest_computation_failed -> "digest_computation_failed"
  | Authentication_required -> "authentication_required"
  | Signing_keys_unavailable -> "signing_keys_unavailable"
  | Invalid_signing_keys_response -> "invalid_signing_keys_response"
  | Unknown_signing_key -> "unknown_signing_key"
  | Unsupported_key_purpose -> "unsupported_key_purpose"
  | Unsupported_key_algorithm -> "unsupported_key_algorithm"
  | Invalid_public_key -> "invalid_public_key"
  | Signature_mismatch -> "signature_mismatch"

let archive_verification_failure_message = function
  | Malformed_metadata -> "archive signature metadata is malformed"
  | Unsupported_archive_algorithm ->
      "archive signature algorithm is unsupported"
  | Digest_mismatch -> "archive digest does not match its signed metadata"
  | Digest_computation_failed -> "archive digest computation failed"
  | Authentication_required ->
      "authentication is required to fetch archive signing keys"
  | Signing_keys_unavailable -> "archive signing keys are unavailable"
  | Invalid_signing_keys_response ->
      "archive signing-key response is invalid"
  | Unknown_signing_key -> "archive signing key is unknown"
  | Unsupported_key_purpose ->
      "archive signing key has an unsupported purpose"
  | Unsupported_key_algorithm ->
      "archive signing key has an unsupported algorithm"
  | Invalid_public_key -> "archive signing public key is invalid"
  | Signature_mismatch -> "archive signature does not verify"

let archive_verification_failure_variant = function
  | Malformed_metadata -> "MalformedMetadata"
  | Unsupported_archive_algorithm -> "UnsupportedArchiveAlgorithm"
  | Digest_mismatch -> "DigestMismatch"
  | Digest_computation_failed -> "DigestComputationFailed"
  | Authentication_required -> "AuthenticationRequired"
  | Signing_keys_unavailable -> "SigningKeysUnavailable"
  | Invalid_signing_keys_response -> "InvalidSigningKeysResponse"
  | Unknown_signing_key -> "UnknownSigningKey"
  | Unsupported_key_purpose -> "UnsupportedKeyPurpose"
  | Unsupported_key_algorithm -> "UnsupportedKeyAlgorithm"
  | Invalid_public_key -> "InvalidPublicKey"
  | Signature_mismatch -> "SignatureMismatch"

(* ---------- RemotePluginArchiveDownload ---------- *)

type signing_metadata = {
  sha256 : string;
  signature : string;
  key_id : string;
  algorithm : string;
}

type archive_verification_state =
  | Signing_absent
  | Signing_present of signing_metadata
  | Signing_malformed

type archive_download = {
  bundle_download_url : string option;
  bundle_size_bytes : int64 option;
  bundle_download_error : bundle_download_error option;
  release_id : string option;
  signing : archive_verification_state;
}

let signing_state_of_json = function
  | None | Some J.Null -> Signing_absent
  | Some (J.Obj _ as obj) -> (
      match
        ( J.get_string "sha256" obj,
          J.get_string "signature" obj,
          J.get_string "key_id" obj,
          J.get_string "algorithm" obj )
      with
      | Some sha256, Some signature, Some key_id, Some algorithm ->
          Signing_present { sha256; signature; key_id; algorithm }
      | _ -> Signing_malformed)
  | Some _ -> Signing_malformed

(* Deserialize ladder, upstream order: bundle_size_bytes keeps
   only positive u64 values, the download-error diagnostic is
   isolated (only string codes are valid, anything else is
   dropped), the release id keeps only non-empty strings, and
   malformed signing metadata is deferred to download time. *)
let archive_download_of_json j =
  let bundle_size_bytes =
    match field "bundle_size_bytes" j with
    | Some (J.Num text) -> (
        match Int64.of_string_opt text with
        | Some size when size > 0L -> Some size
        | _ -> None)
    | _ -> None
  in
  let bundle_download_error =
    match field "bundle_download_error" j with
    | Some (J.Str code) -> bundle_download_error_of_str code
    | _ -> None
  in
  let release_id =
    match field "id" j with
    | Some (J.Str id) when id <> "" -> Some id
    | _ -> None
  in
  { bundle_download_url = J.get_string "bundle_download_url" j;
    bundle_size_bytes;
    bundle_download_error;
    release_id;
    signing = signing_state_of_json (field "signing" j) }

(* A validated-bundle JSON object may carry the download
   metadata at the top level or nested under
   ["archive_download"]; both spellings resolve here. *)
let archive_download_of_bundle_json bundle_json =
  match field "archive_download" bundle_json with
  | Some (J.Obj _ as nested) ->
      let parsed = archive_download_of_json nested in
      { parsed with
        bundle_download_url =
          (match parsed.bundle_download_url with
           | Some _ as url -> url
           | None -> J.get_string "bundle_download_url" bundle_json) }
  | _ -> archive_download_of_json bundle_json

(* Serialize: only bundle_download_url is persisted upstream;
   size, error diagnostic, release id and signing metadata are
   skip_serializing. *)
let archive_download_to_json download =
  J.obj
    [ ( "bundle_download_url",
        match download.bundle_download_url with
        | Some url -> J.str url
        | None -> J.Null ) ]

(* Debug: the download URL can contain credentials and stays
   out; signing metadata is redacted whole. *)
let archive_download_debug_json download =
  J.obj
    [ ( "release_id",
        match download.release_id with
        | Some id -> J.str id
        | None -> J.Null );
      ( "signing",
        J.str
          (match download.signing with
           | Signing_absent -> "Absent"
           | Signing_present _ -> "SigningMetadata { .. }"
           | Signing_malformed -> "Malformed") );
      ("non_exhaustive", J.bool true) ]

(* ---------- PluginInstallTelemetry ---------- *)

type plugin_install_telemetry = {
  archive_verification : string option;
  plugin_release_id : string option;
  plugin_scope : string option;
  failure_reason : bundle_download_error option;
}

let telemetry_default =
  { archive_verification = None;
    plugin_release_id = None;
    plugin_scope = None;
    failure_reason = None }

let telemetry_installed verification =
  { telemetry_default with
    archive_verification =
      Some (plugin_archive_verification_as_str verification) }

let telemetry_remote_plugin_id ~requested ~catalog =
  Option.value catalog ~default:requested

let telemetry_with_plugin_scope telemetry scope =
  { telemetry with plugin_scope = scope }

let telemetry_missing_download_url ~reason ~plugin_release_id =
  { telemetry_default with failure_reason = reason; plugin_release_id }

let telemetry_archive_failed failure ~plugin_release_id =
  ( "remote_bundle_archive_verification",
    Some (archive_verification_failure_as_str failure),
    { telemetry_default with plugin_release_id } )

let telemetry_to_json telemetry =
  let fields = [] in
  let fields =
    match telemetry.archive_verification with
    | Some value -> ("archive_verification", J.str value) :: fields
    | None -> fields
  in
  let fields =
    match telemetry.plugin_release_id with
    | Some value -> ("plugin_release_id", J.str value) :: fields
    | None -> fields
  in
  let fields =
    match telemetry.plugin_scope with
    | Some value -> ("plugin_scope", J.str value) :: fields
    | None -> fields
  in
  let fields =
    match telemetry.failure_reason with
    | Some value ->
        ("failure_reason", J.str (bundle_download_error_as_str value))
        :: fields
    | None -> fields
  in
  J.obj (List.rev fields)

(* with_archive_verification_telemetry: the install runs with
   the two archive events subscribed when a provider is
   supplied, then the provider shuts down with a 2s timeout;
   without a provider the install runs bare.  The provider /
   dispatch pair is supplied state at the JSON boundary; the
   install outcome and the shutdown decision are real. *)
let with_archive_verification_telemetry ~provider_present install =
  let outcome = install () in
  ( outcome,
    if provider_present then
      J.obj
        [ ("events",
           J.arr
             [ J.str archive_verification_event;
               J.str archive_download_failed_event ]);
          ("shutdown_timeout_secs", J.int 2) ]
    else J.Null )

(* ---------- real HTTP(S) GET over the native engine ---------- *)

type http_fetch_result = {
  status : int;
  headers : (string * string) list;
  final_url : string;
  body : string;
  body_overflow : bool;
  body_read_error : string option;
}

exception Abort_fetch of string

let host_of_url url =
  match H.parse_url url with
  | Some parts -> Option.value parts.H.host ~default:"unknown-host"
  | None -> "unknown-host"

let scheme_of_url url =
  match H.parse_url url with Some parts -> parts.H.scheme | None -> ""

(* One hop: channel selection mirrors the native engine's
   exchange (direct / http proxy absolute-form / https proxy
   CONNECT tunnel / openssl TLS with http/1.1 ALPN). *)
let exchange_hop req (u : H.url_parts) route ~deadline ~on_head on_chunk =
  let host = Option.value u.H.host ~default:"" in
  let port = Option.value u.H.port ~default:(N.default_port u.H.scheme) in
  let idle_timeout_s =
    let remaining = deadline -. Unix.gettimeofday () in
    Some (max remaining 0.001)
  in
  let activity () = deadline -. Option.value idle_timeout_s ~default:0.0 in
  let exchange channel ~initial_buf ~head ~connect_class =
    Fun.protect ~finally:channel.N.close (fun () ->
        N.exchange_http11 ~connect_class_pre_head:connect_class channel
          ~initial_buf ~idle_timeout_s ~activity ~head ~body:req.N.body req
          ~on_head on_chunk)
  in
  match (u.H.scheme, route) with
  | "http", N.Direct ->
      let channel = N.socket_channel (N.connect_tcp ~host ~port) in
      exchange channel ~initial_buf:"" ~head:(N.build_request_head req u)
        ~connect_class:false
  | "http", N.Http_proxy proxy ->
      let proxy_host = Option.value proxy.H.host ~default:"" in
      let proxy_port = Option.value proxy.H.port ~default:80 in
      let channel =
        N.socket_channel (N.connect_tcp ~host:proxy_host ~port:proxy_port)
      in
      exchange channel ~initial_buf:""
        ~head:
          (N.build_request_head ~proxy_auth:(N.proxy_auth_value proxy)
             ~absolute_target:(Some req.N.url) req u)
        ~connect_class:false
  | "http", N.Https_proxy proxy ->
      let proxy_host = Option.value proxy.H.host ~default:"" in
      let proxy_port = Option.value proxy.H.port ~default:443 in
      let channel =
        N.openssl_channel ~host:proxy_host ~port:proxy_port ~route:N.Direct
          ~alpn:"http/1.1" ()
      in
      Fun.protect ~finally:channel.N.close (fun () ->
          match N.proxy_connect channel ~host ~port proxy with
          | Error message -> raise (N.Proxy_connect_failed message)
          | Ok leftover ->
              N.exchange_http11 channel ~initial_buf:leftover
                ~idle_timeout_s ~activity
                ~head:(N.build_request_head req u) ~body:req.N.body req
                ~on_head on_chunk)
  | "http", N.Unsupported_proxy -> raise N.Connect_failed
  | "https", _ ->
      let channel =
        N.openssl_channel ~host ~port ~route ~alpn:"http/1.1"
          ~client_identity:req.N.client_identity ()
      in
      exchange channel ~initial_buf:"" ~head:(N.build_request_head req u)
        ~connect_class:true
  | _ -> raise N.Connect_failed

(* GET with reqwest redirect policy (at most 10 hops, sensitive
   headers stripped cross-origin by the reused redirect
   shaping).  The body is collected up to [body_cap] bytes;
   receiving more sets body_overflow and stops the read.
   [on_head_check] runs at the final head and may raise
   Abort_fetch to stop before the body (content-length limit).
   Transport failures before the head are Error (message
   without URL, as without_url upstream); failures mid-body
   return the partial body with body_read_error set. *)
let http_get ~headers ~timeout_secs ~body_cap_of_status ~on_head_check url =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let deadline = Unix.gettimeofday () +. float_of_int timeout_secs in
  let rec hop req redirects_left =
    match N.parse_applicable req.N.url with
    | None -> Error "error sending request"
    | Some (u, route) ->
        let head_ref = ref None in
        let body = Buffer.create 8192 in
        let overflow = ref false in
        let will_redirect () =
          match !head_ref with
          | Some (status, response_headers) ->
              N.is_redirect status
              && N.header_get response_headers "location" <> None
              && redirects_left > 0
          | None -> false
        in
        let on_head status response_headers =
          head_ref := Some (status, response_headers);
          if not (will_redirect ()) then on_head_check status response_headers
        in
        let on_chunk chunk =
          if will_redirect () then ()
          else if Unix.gettimeofday () > deadline then
            raise (Abort_fetch "operation timed out")
          else
            let cap =
              match !head_ref with
              | Some (status, _) -> body_cap_of_status status
              | None -> 0
            in
            let remaining = cap - Buffer.length body in
            if String.length chunk > remaining then begin
              if remaining > 0 then
                Buffer.add_string body (String.sub chunk 0 remaining);
              overflow := true;
              raise (Abort_fetch "body cap reached")
            end
            else Buffer.add_string body chunk
        in
        let outcome =
          try
            Ok
              (exchange_hop req u route ~deadline ~on_head on_chunk)
          with
          | Abort_fetch _ -> (
              match !head_ref with
              | Some head -> Ok head
              | None -> Error "error sending request")
          | N.Idle -> (
              match !head_ref with
              | Some head -> Ok head
              | None -> Error "operation timed out")
          | N.Connect_failed | N.Proxy_connect_failed _ ->
              Error "error sending request"
          | N.Pre_head_eof -> Error "error sending request"
          | N.Failed message -> (
              match !head_ref with
              | Some head ->
                  (* mid-body failure: partial body plus the
                     read error, decided by the caller *)
                  let status, response_headers = head in
                  Ok
                    ( status,
                      ( "x-occx-body-read-error",
                        message )
                      :: response_headers )
              | None -> Error message)
          | Unix.Unix_error (err, _, _) -> (
              match !head_ref with
              | Some head ->
                  let status, response_headers = head in
                  Ok
                    ( status,
                      ( "x-occx-body-read-error",
                        Unix.error_message err )
                      :: response_headers )
              | None -> Error (Unix.error_message err))
        in
        (match outcome with
         | Error _ as e -> e
         | Ok (status, response_headers) ->
             let location = N.header_get response_headers "location" in
             if N.is_redirect status && location <> None then
               if redirects_left <= 0 then
                 Error "error following redirect: Too many redirects"
               else
                 match N.resolve_location u (Option.get location) with
                 | None ->
                     Ok
                       { status;
                         headers = response_headers;
                         final_url = req.N.url;
                         body = Buffer.contents body;
                         body_overflow = !overflow;
                         body_read_error =
                           N.header_get response_headers
                             "x-occx-body-read-error" }
                 | Some next_url -> (
                     match H.parse_url next_url with
                     | Some next
                       when next.H.scheme = "http"
                            || next.H.scheme = "https" ->
                         hop
                           (N.redirect_request req status next_url u next)
                           (redirects_left - 1)
                     | _ ->
                         Error
                           "error following redirect: error sending \
                            request")
             else
               Ok
                 { status;
                   headers = response_headers;
                   final_url = req.N.url;
                   body = Buffer.contents body;
                   body_overflow = !overflow;
                   body_read_error =
                     N.header_get response_headers "x-occx-body-read-error"
                 })
  in
  hop
    { N.meth = "GET"; url; headers; body = None; client_identity = None }
    N.max_redirects

(* ---------- bundle download (remote_bundle.rs) ---------- *)

let allow_test_loopback_http_bundle_downloads () =
  match Sys.getenv_opt test_allow_loopback_http_remote_plugin_bundles_env with
  | Some "1" -> true
  | _ -> false

let is_loopback_url url =
  match H.parse_url url with
  | Some parts -> (
      match parts.H.host with
      | Some host -> H.is_loopback_host host
      | None -> false)
  | None -> false

let is_allowed_bundle_download_url url ~allow_loopback_http =
  match scheme_of_url url with
  | "https" -> true
  | "http" -> allow_loopback_http && is_loopback_url url
  | _ -> false

let enforce_download_size_limit ~host ~bytes ~max_bytes =
  if bytes > max_bytes then
    Error
      ( "DownloadTooLarge",
        Printf.sprintf
          "remote plugin bundle download from %s exceeded maximum size \
           of %d bytes"
          host max_bytes )
  else Ok ()

let status_text status =
  let reason =
    match status with
    | 200 -> "OK"
    | 201 -> "Created"
    | 204 -> "No Content"
    | 301 -> "Moved Permanently"
    | 302 -> "Found"
    | 303 -> "See Other"
    | 307 -> "Temporary Redirect"
    | 308 -> "Permanent Redirect"
    | 400 -> "Bad Request"
    | 401 -> "Unauthorized"
    | 403 -> "Forbidden"
    | 404 -> "Not Found"
    | 405 -> "Method Not Allowed"
    | 409 -> "Conflict"
    | 410 -> "Gone"
    | 422 -> "Unprocessable Entity"
    | 429 -> "Too Many Requests"
    | 500 -> "Internal Server Error"
    | 502 -> "Bad Gateway"
    | 503 -> "Service Unavailable"
    | 504 -> "Gateway Timeout"
    | _ -> ""
  in
  if reason = "" then string_of_int status
  else Printf.sprintf "%d %s" status reason

let lossy_utf8 s =
  (* String::from_utf8_lossy: invalid sequences become U+FFFD *)
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      let c = Char.code s.[i] in
      let width =
        if c < 0x80 then 1
        else if c >= 0xc2 && c <= 0xdf then 2
        else if c >= 0xe0 && c <= 0xef then 3
        else if c >= 0xf0 && c <= 0xf4 then 4
        else 0
      in
      let valid =
        width > 0 && i + width <= n
        &&
        let rec cont k =
          k >= width
          || (Char.code s.[i + k] land 0xc0 = 0x80 && cont (k + 1))
        in
        cont 1
      in
      if valid then begin
        Buffer.add_substring buf s i width;
        go (i + width)
      end
      else begin
        Buffer.add_string buf "\xef\xbf\xbd";
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* download_remote_plugin_bundle_with_limit: GET with the 60s
   timeout, final-URL scheme gate before the status check,
   error bodies capped at 8KiB with truncation / read-error
   notes, success bodies under the size limit (content-length
   first, then streaming). *)
let download_bundle_with_limit ~url ~max_bytes =
  let max_bytes = min max_bytes remote_plugin_bundle_max_download_bytes in
  let content_length_too_large = ref false in
  let on_head_check status response_headers =
    if status >= 200 && status < 300 then
      match N.header_get response_headers "content-length" with
      | Some text -> (
          match int_of_string_opt (String.trim text) with
          | Some length when length > max_bytes ->
              content_length_too_large := true;
              raise (Abort_fetch "content-length over limit")
          | _ -> ())
      | None -> ()
  in
  (* collect one byte past each cap so both the error-body
     truncation and the success overflow are observable *)
  let body_cap_of_status status =
    if status >= 200 && status < 300 then max_bytes + 1
    else remote_plugin_bundle_error_body_max_bytes + 1
  in
  match
    http_get ~headers:[] ~timeout_secs:remote_plugin_bundle_download_timeout_secs
      ~body_cap_of_status ~on_head_check url
  with
  | Error source ->
      Error
        ( "DownloadRequest",
          Printf.sprintf
            "failed to send remote plugin bundle download request to %s: \
             %s"
            (host_of_url url) source )
  | Ok response ->
      let host = host_of_url response.final_url in
      if
        not
          (is_allowed_bundle_download_url response.final_url
             ~allow_loopback_http:
               (allow_test_loopback_http_bundle_downloads ()))
      then
        Error
          ( "UnsupportedBundleDownloadFinalUrl",
            Printf.sprintf
              "remote plugin bundle download from %s resolved to \
               unsupported URL scheme %s"
              host (scheme_of_url response.final_url) )
      else if response.status < 200 || response.status >= 300 then
        let raw_body =
          if String.length response.body
             > remote_plugin_bundle_error_body_max_bytes
          then
            String.sub response.body 0
              remote_plugin_bundle_error_body_max_bytes
          else response.body
        in
        let body_truncated =
          response.body_overflow
          || String.length response.body
             > remote_plugin_bundle_error_body_max_bytes
        in
        let body = lossy_utf8 raw_body in
        let body =
          if body_truncated then
            body
            ^ Printf.sprintf
                "\n[response body truncated after %d bytes]"
                remote_plugin_bundle_error_body_max_bytes
          else body
        in
        let body =
          match response.body_read_error with
          | Some source ->
              body ^ Printf.sprintf "\n[failed to read response body: %s]" source
          | None -> body
        in
        Error
          ( "DownloadStatus",
            Printf.sprintf
              "remote plugin bundle download from %s failed with status \
               %s: %s"
              host (status_text response.status) body )
      else if !content_length_too_large then
        enforce_download_size_limit ~host ~bytes:(max_bytes + 1) ~max_bytes
        |> Result.map (fun () -> "")
      else
        match response.body_read_error with
        | Some source ->
            Error
              ( "DownloadBody",
                Printf.sprintf
                  "failed to read remote plugin bundle download response \
                   from %s: %s"
                  host source )
        | None -> (
            match
              enforce_download_size_limit ~host
                ~bytes:(String.length response.body) ~max_bytes
            with
            | Error _ as e -> e
            | Ok () -> Ok response.body)

(* ---------- bignum (base 2^15 limbs, Knuth Algorithm D) ---------- *)

let limb_bits = 15
let limb_base = 1 lsl limb_bits
let limb_mask = limb_base - 1

type bigint = int array (* little-endian, normalized; zero is [||] *)

let bigint_normalize a =
  let n = ref (Array.length a) in
  while !n > 0 && a.(!n - 1) = 0 do
    decr n
  done;
  if !n = Array.length a then a else Array.sub a 0 !n

let bigint_of_bytes s =
  let n = String.length s in
  let limbs = Array.make ((n * 8 + limb_bits - 1) / limb_bits) 0 in
  for i = 0 to n - 1 do
    let byte = Char.code s.[n - 1 - i] in
    let bit = i * 8 in
    let limb = bit / limb_bits and shift = bit mod limb_bits in
    limbs.(limb) <- limbs.(limb) lor ((byte lsl shift) land limb_mask);
    if shift > limb_bits - 8 && limb + 1 < Array.length limbs then
      limbs.(limb + 1) <-
        limbs.(limb + 1) lor (byte lsr (limb_bits - shift))
  done;
  bigint_normalize limbs

let bigint_to_bytes a length =
  let out = Bytes.make length '\x00' in
  Array.iteri
    (fun limb_index limb ->
      let bit = limb_index * limb_bits in
      for k = 0 to limb_bits - 1 do
        if limb land (1 lsl k) <> 0 then
          let pos = bit + k in
          let byte_index = length - 1 - (pos / 8) in
          if byte_index >= 0 then
            Bytes.set out byte_index
              (Char.chr
                 (Char.code (Bytes.get out byte_index)
                  lor (1 lsl (pos mod 8))))
      done)
    a;
  Bytes.to_string out

let bigint_bit_length a =
  let n = Array.length a in
  if n = 0 then 0
  else
    let top = ref a.(n - 1) and bits = ref 0 in
    while !top > 0 do
      incr bits;
      top := !top lsr 1
    done;
    ((n - 1) * limb_bits) + !bits

let bigint_compare a b =
  let la = Array.length a and lb = Array.length b in
  if la <> lb then compare la lb
  else
    let rec go i =
      if i < 0 then 0
      else if a.(i) <> b.(i) then compare a.(i) b.(i)
      else go (i - 1)
    in
    go (la - 1)

let bigint_is_odd a = Array.length a > 0 && a.(0) land 1 = 1

let bigint_sub a b =
  (* requires a >= b *)
  let out = Array.make (Array.length a) 0 in
  let borrow = ref 0 in
  for i = 0 to Array.length a - 1 do
    let bv = if i < Array.length b then b.(i) else 0 in
    let v = a.(i) - bv - !borrow in
    if v < 0 then begin
      out.(i) <- v + limb_base;
      borrow := 1
    end
    else begin
      out.(i) <- v;
      borrow := 0
    end
  done;
  bigint_normalize out

let bigint_mul a b =
  let la = Array.length a and lb = Array.length b in
  if la = 0 || lb = 0 then [||]
  else
    let out = Array.make (la + lb) 0 in
    for i = 0 to la - 1 do
      let carry = ref 0 in
      for j = 0 to lb - 1 do
        let v = out.(i + j) + (a.(i) * b.(j)) + !carry in
        out.(i + j) <- v land limb_mask;
        carry := v lsr limb_bits
      done;
      out.(i + lb) <- out.(i + lb) + !carry
    done;
    bigint_normalize out

let bigint_shift_left_bits a shift =
  if Array.length a = 0 || shift = 0 then a
  else
    let out = Array.make (Array.length a + 1) 0 in
    let carry = ref 0 in
    for i = 0 to Array.length a - 1 do
      let v = (a.(i) lsl shift) lor !carry in
      out.(i) <- v land limb_mask;
      carry := v lsr limb_bits
    done;
    out.(Array.length a) <- !carry;
    bigint_normalize out

let bigint_shift_right_bits a shift =
  if Array.length a = 0 || shift = 0 then bigint_normalize (Array.copy a)
  else
    let out = Array.make (Array.length a) 0 in
    let carry = ref 0 in
    for i = Array.length a - 1 downto 0 do
      let v = a.(i) lor (!carry lsl limb_bits) in
      out.(i) <- v lsr shift;
      carry := a.(i) land ((1 lsl shift) - 1)
    done;
    bigint_normalize out

(* Knuth Algorithm D: returns (quotient, remainder) for a / b,
   b nonzero. *)
let bigint_divmod a b =
  match bigint_compare a b with
  | -1 -> ([||], a)
  | 0 -> ([| 1 |], [||])
  | _ ->
      let n = Array.length b in
      if n = 1 then
        let d = b.(0) in
        let q = Array.make (Array.length a) 0 in
        let rem = ref 0 in
        for i = Array.length a - 1 downto 0 do
          let cur = (!rem lsl limb_bits) lor a.(i) in
          q.(i) <- cur / d;
          rem := cur mod d
        done;
        (bigint_normalize q, if !rem = 0 then [||] else [| !rem |])
      else
        let shift =
          let top = ref b.(n - 1) and s = ref 0 in
          while !top < limb_base / 2 do
            top := !top lsl 1;
            incr s
          done;
          !s
        in
        let v = bigint_shift_left_bits b shift in
        let u0 = bigint_shift_left_bits a shift in
        let m = Array.length a - n in
        let u = Array.make (Array.length a + 1) 0 in
        Array.blit u0 0 u 0 (Array.length u0);
        let q = Array.make (m + 1) 0 in
        for j = m downto 0 do
          let numerator =
            (u.(j + n) lsl limb_bits) lor u.(j + n - 1)
          in
          let qhat = ref (numerator / v.(n - 1)) in
          let rhat = ref (numerator mod v.(n - 1)) in
          let rec adjust () =
            if
              !qhat >= limb_base
              || !qhat * v.(n - 2)
                 > ((!rhat lsl limb_bits) lor u.(j + n - 2))
            then begin
              decr qhat;
              rhat := !rhat + v.(n - 1);
              if !rhat < limb_base then adjust ()
            end
          in
          adjust ();
          (* multiply and subtract *)
          let borrow = ref 0 in
          let carry = ref 0 in
          for i = 0 to n - 1 do
            let p = (!qhat * v.(i)) + !carry in
            carry := p lsr limb_bits;
            let sub = u.(j + i) - (p land limb_mask) - !borrow in
            if sub < 0 then begin
              u.(j + i) <- sub + limb_base;
              borrow := 1
            end
            else begin
              u.(j + i) <- sub;
              borrow := 0
            end
          done;
          let sub = u.(j + n) - !carry - !borrow in
          if sub < 0 then begin
            (* add back *)
            u.(j + n) <- sub + limb_base;
            decr qhat;
            let carry = ref 0 in
            for i = 0 to n - 1 do
              let sum = u.(j + i) + v.(i) + !carry in
              u.(j + i) <- sum land limb_mask;
              carry := sum lsr limb_bits
            done;
            u.(j + n) <- (u.(j + n) + !carry) land limb_mask
          end
          else u.(j + n) <- sub;
          q.(j) <- !qhat
        done;
        let remainder =
          bigint_shift_right_bits (Array.sub u 0 n) shift
        in
        (bigint_normalize q, remainder)

let bigint_mod a b = snd (bigint_divmod a b)

let bigint_modexp base exponent modulus =
  let result = ref [| 1 |] in
  let b = ref (bigint_mod base modulus) in
  let e = ref exponent in
  while Array.length !e > 0 do
    if bigint_is_odd !e then
      result := bigint_mod (bigint_mul !result !b) modulus;
    e := bigint_shift_right_bits !e 1;
    if Array.length !e > 0 then
      b := bigint_mod (bigint_mul !b !b) modulus
  done;
  !result

(* ---------- DER / SPKI RSA public key ---------- *)

type der_reader = { data : string; mutable pos : int; limit : int }

let der_read_byte r =
  if r.pos >= r.limit then raise Exit;
  let byte = Char.code r.data.[r.pos] in
  r.pos <- r.pos + 1;
  byte

let der_read_tlv r expected_tag =
  let tag = der_read_byte r in
  if tag <> expected_tag then raise Exit;
  let first_length = der_read_byte r in
  let length =
    if first_length < 0x80 then first_length
    else
      let count = first_length land 0x7f in
      if count = 0 || count > 4 then raise Exit;
      let rec go i acc =
        if i = count then acc
        else go (i + 1) ((acc lsl 8) lor der_read_byte r)
      in
      let length = go 0 0 in
      if length < 0x80 then raise Exit (* non-minimal long form *);
      length
  in
  if r.pos + length > r.limit then raise Exit;
  let start = r.pos in
  r.pos <- r.pos + length;
  { data = r.data; pos = start; limit = start + length }

let der_expect_end r = if r.pos <> r.limit then raise Exit

let der_read_integer_bytes r =
  let inner = der_read_tlv r 0x02 in
  let length = inner.limit - inner.pos in
  if length = 0 then raise Exit;
  let bytes = String.sub inner.data inner.pos length in
  if Char.code bytes.[0] land 0x80 <> 0 then raise Exit (* negative *);
  if length > 1 && bytes.[0] = '\x00' && Char.code bytes.[1] land 0x80 = 0
  then raise Exit (* non-minimal *);
  if length > 1 && bytes.[0] = '\x00' then String.sub bytes 1 (length - 1)
  else bytes

type rsa_public_key = { modulus : bigint; exponent : bigint; key_bytes : int }

let rsa_encryption_oid = "\x2a\x86\x48\x86\xf7\x0d\x01\x01\x01"

(* ParsedPublicKey::new(&RSA_PKCS1_2048_8192_SHA256, spki_der):
   SubjectPublicKeyInfo with the rsaEncryption algorithm and a
   2048..8192-bit odd modulus, odd exponent in [3, 2^33). *)
let parse_rsa_spki_der der =
  try
    let top = { data = der; pos = 0; limit = String.length der } in
    let spki = der_read_tlv top 0x30 in
    der_expect_end top;
    let algorithm = der_read_tlv spki 0x30 in
    let oid = der_read_tlv algorithm 0x06 in
    if String.sub oid.data oid.pos (oid.limit - oid.pos)
       <> rsa_encryption_oid
    then raise Exit;
    let parameters = der_read_tlv algorithm 0x05 in
    if parameters.limit <> parameters.pos then raise Exit;
    der_expect_end algorithm;
    let bit_string = der_read_tlv spki 0x03 in
    der_expect_end spki;
    if bit_string.limit - bit_string.pos < 1 then raise Exit;
    if bit_string.data.[bit_string.pos] <> '\x00' then raise Exit;
    bit_string.pos <- bit_string.pos + 1;
    let key_sequence = der_read_tlv bit_string 0x30 in
    der_expect_end bit_string;
    let modulus_bytes = der_read_integer_bytes key_sequence in
    let exponent_bytes = der_read_integer_bytes key_sequence in
    der_expect_end key_sequence;
    let modulus = bigint_of_bytes modulus_bytes in
    let exponent = bigint_of_bytes exponent_bytes in
    let modulus_bits = bigint_bit_length modulus in
    if modulus_bits < 2048 || modulus_bits > 8192 then raise Exit;
    if not (bigint_is_odd modulus) then raise Exit;
    if not (bigint_is_odd exponent) then raise Exit;
    if bigint_compare exponent [| 3 |] < 0 then raise Exit;
    (* exponent < 2^33 *)
    if bigint_bit_length exponent > 33 then raise Exit;
    Some
      { modulus;
        exponent;
        key_bytes = (modulus_bits + 7) / 8 }
  with Exit -> None

(* EMSA-PKCS1-v1_5 with the SHA-256 DigestInfo prefix. *)
let sha256_digest_info_prefix =
  "\x30\x31\x30\x0d\x06\x09\x60\x86\x48\x01\x65\x03\x04\x02\x01\x05\x00\x04\x20"

let rsa_pkcs1_sha256_verify ~public_key ~digest ~signature =
  if String.length signature <> public_key.key_bytes then false
  else
    let signature_int = bigint_of_bytes signature in
    if bigint_compare signature_int public_key.modulus >= 0 then false
    else
      let recovered =
        bigint_to_bytes
          (bigint_modexp signature_int public_key.exponent
             public_key.modulus)
          public_key.key_bytes
      in
      let tail = sha256_digest_info_prefix ^ digest in
      let padding_length = public_key.key_bytes - String.length tail - 3 in
      if padding_length < 8 then false
      else
        let expected =
          "\x00\x01" ^ String.make padding_length '\xff' ^ "\x00" ^ tail
        in
        (* constant-time comparison over the whole block *)
        let diff = ref 0 in
        for i = 0 to public_key.key_bytes - 1 do
          diff :=
            !diff lor (Char.code recovered.[i] lxor Char.code expected.[i])
        done;
        !diff = 0

(* ---------- signing keys (archive_signing_keys.rs) ---------- *)

type signing_key = {
  key_id : string;
  purpose : string;
  algorithm : string;
  public_key_spki_der_base64 : string;
}

let signing_key_archive_kind key =
  match key.purpose with
  | purpose when purpose = marketplace_archive_purpose -> "release"
  | purpose when purpose = eval_archive_purpose -> "eval"
  | _ -> "unknown"

type cached_signing_keys = {
  keys : (string * (signing_key, archive_verification_failure) result) list;
  expires_at : float;
}

let cached_fresh_key cached key_id =
  if cached.expires_at <= Unix.gettimeofday () then None
  else List.assoc_opt key_id cached.keys

let cached_key cached key_id =
  match List.assoc_opt key_id cached.keys with
  | Some result -> result
  | None -> Error Unknown_signing_key

type scoped_signing_key_cache = {
  mutex : Mutex.t;
  condition : Condition.t;
  mutable completed_fetches : int;
  mutable last_fetch :
    (cached_signing_keys, archive_verification_failure) result option;
  mutable refreshing : bool;
}

let fresh_scoped_cache () =
  { mutex = Mutex.create ();
    condition = Condition.create ();
    completed_fetches = 0;
    last_fetch = None;
    refreshing = false }

(* SigningKeyCache: at most 8 scopes, most-recently-used first;
   a scope is (endpoint, SHA-256 fingerprint of the sorted
   outgoing auth headers).  Without a non-empty Authorization
   header every lookup fetches in a fresh scope. *)
let signing_key_scopes :
    ((string * string) * scoped_signing_key_cache) list ref =
  ref []

let signing_key_scopes_mutex = Mutex.create ()

let signing_key_scope ~endpoint ~headers =
  let authorization =
    List.find_map
      (fun (name, value) ->
        if String.lowercase_ascii name = "authorization" then Some value
        else None)
      headers
  in
  match authorization with
  | None | Some "" -> fresh_scoped_cache ()
  | Some _ ->
      let fields =
        List.sort
          (fun (a, _) (b, _) ->
            compare (String.lowercase_ascii a) (String.lowercase_ascii b))
          headers
      in
      let fingerprint_input =
        String.concat ""
          (List.map
             (fun (name, value) ->
               String.lowercase_ascii name ^ ":" ^ value ^ "\n")
             fields)
      in
      let fingerprint = E.sha256 fingerprint_input in
      Mutex.lock signing_key_scopes_mutex;
      let existing, rest =
        match
          List.partition
            (fun ((url, hash), _) -> url = endpoint && hash = fingerprint)
            !signing_key_scopes
        with
        | entry :: _, rest -> (Some entry, rest)
        | [], rest -> (None, rest)
      in
      let entry =
        match existing with
        | Some entry -> entry
        | None -> ((endpoint, fingerprint), fresh_scoped_cache ())
      in
      let scopes = entry :: rest in
      signing_key_scopes :=
        (let rec take n = function
           | [] -> []
           | _ when n = 0 -> []
           | x :: xs -> x :: take (n - 1) xs
         in
         take max_cached_scopes scopes);
      Mutex.unlock signing_key_scopes_mutex;
      snd entry

let parse_signing_keys_response body =
  match J.of_string body with
  | Error _ -> Error Invalid_signing_keys_response
  | Ok json -> (
      let parse_key_list name =
        match field name json with
        | None when name = "eval_keys" -> Some []
        | Some (J.Arr items) ->
            let rec go acc = function
              | [] -> Some (List.rev acc)
              | item :: rest -> (
                  match
                    ( J.get_string "key_id" item,
                      J.get_string "purpose" item,
                      J.get_string "algorithm" item,
                      J.get_string "public_key_spki_der_base64" item )
                  with
                  | Some key_id, Some purpose, Some algorithm, Some public_key
                    ->
                      go
                        ({ key_id;
                           purpose;
                           algorithm;
                           public_key_spki_der_base64 = public_key }
                         :: acc)
                        rest
                  | _ -> None)
            in
            go [] items
        | _ -> None
      in
      match
        ( parse_key_list "keys",
          parse_key_list "eval_keys",
          J.get_int64 "cache_ttl_seconds" json )
      with
      | Some keys, Some eval_keys, Some cache_ttl_seconds
        when cache_ttl_seconds >= 0L ->
          let key_count = List.length keys + List.length eval_keys in
          if key_count = 0 || key_count > max_signing_keys then
            Error Invalid_signing_keys_response
          else
            let rec insert acc = function
              | [] -> Ok acc
              | (key, expected_purpose) :: rest ->
                  if
                    key.key_id = ""
                    || String.length key.public_key_spki_der_base64
                       > max_public_key_base64_bytes
                    || List.mem_assoc key.key_id acc
                  then Error Invalid_signing_keys_response
                  else
                    let entry =
                      if key.purpose = expected_purpose then Ok key
                      else Error Unsupported_key_purpose
                    in
                    insert ((key.key_id, entry) :: acc) rest
            in
            (match
               insert []
                 (List.map
                    (fun key -> (key, marketplace_archive_purpose))
                    keys
                  @ List.map
                      (fun key -> (key, eval_archive_purpose))
                      eval_keys)
             with
             | Error _ as e -> e
             | Ok entries ->
                 let now = Unix.gettimeofday () in
                 let expires_at =
                   now +. Int64.to_float cache_ttl_seconds
                 in
                 Ok { keys = entries; expires_at })
      | _ -> Error Invalid_signing_keys_response)

(* fetch_signing_keys: the response must be success at exactly
   the requested URL (a redirect may have dropped credentials),
   within the response size cap, and parse as the bounded key
   list. *)
let fetch_signing_keys ~headers ~timeout_secs ~key_url =
  match
    http_get ~headers ~timeout_secs
      ~body_cap_of_status:(fun _ -> max_signing_keys_response_bytes + 1)
      ~on_head_check:(fun _ _ -> ()) key_url
  with
  | Error _ -> Error Signing_keys_unavailable
  | Ok response ->
      if
        response.status < 200 || response.status >= 300
        || response.final_url <> key_url
      then Error Signing_keys_unavailable
      else
        let content_length_over =
          match N.header_get response.headers "content-length" with
          | Some text -> (
              match int_of_string_opt (String.trim text) with
              | Some length -> length > max_signing_keys_response_bytes
              | None -> false)
          | None -> false
        in
        if content_length_over || response.body_overflow then
          Error Invalid_signing_keys_response
        else if response.body_read_error <> None then
          Error Signing_keys_unavailable
        else parse_signing_keys_response response.body

(* Scoped lookup: a fresh cached key returns directly; lookups
   overlapping a completed refresh share its result even if it
   has already expired or the key is absent; a failed refresh
   clears the previous fetch before retrying.  Each lookup
   fetches at most once. *)
let scoped_signing_key scoped ~fetch ~key_id =
  let rec attempt () =
    Mutex.lock scoped.mutex;
    let fresh =
      match scoped.last_fetch with
      | Some (Ok cached) -> cached_fresh_key cached key_id
      | _ -> None
    in
    match fresh with
    | Some result ->
        Mutex.unlock scoped.mutex;
        result
    | None ->
        let observed = scoped.completed_fetches in
        if scoped.refreshing then begin
          while scoped.refreshing && scoped.completed_fetches = observed do
            Condition.wait scoped.condition scoped.mutex
          done;
          if scoped.completed_fetches <> observed then
            let shared =
              match scoped.last_fetch with
              | Some (Ok cached) -> Some (cached_key cached key_id)
              | Some (Error failure) -> Some (Error failure)
              | None -> None
            in
            Mutex.unlock scoped.mutex;
            match shared with Some result -> result | None -> attempt ()
          else begin
            Mutex.unlock scoped.mutex;
            attempt ()
          end
        end
        else begin
          scoped.refreshing <- true;
          scoped.last_fetch <- None;
          Mutex.unlock scoped.mutex;
          let result =
            try fetch ()
            with _ -> Error Signing_keys_unavailable
          in
          let key =
            match result with
            | Ok cached -> cached_key cached key_id
            | Error failure -> Error failure
          in
          Mutex.lock scoped.mutex;
          scoped.last_fetch <- Some result;
          scoped.completed_fetches <- scoped.completed_fetches + 1;
          scoped.refreshing <- false;
          Condition.broadcast scoped.condition;
          Mutex.unlock scoped.mutex;
          key
        end
  in
  attempt ()

(* The authenticated key request: the round-14 ladder decides
   (ensure-auth, same-origin before credentials, runtime gates,
   catalog timeout + product SKU); the wire headers are the
   config default headers plus SKU, replaced by name with the
   resolved auth headers.  Credential values stay on the wire
   and in the cache fingerprint only. *)
let signing_key_request config auth key_url =
  match RC.prepare_signing_key_request config key_url auth with
  | Error _ -> Error Authentication_required
  | Ok (request, _redacted_auth_headers) ->
      let timeout_secs =
        Option.value (J.get_int "timeout_secs" request)
          ~default:RC.remote_plugin_catalog_timeout_secs
      in
      let default_headers =
        headers_of_json
          (Option.value (field "default_headers" config) ~default:(J.obj []))
      in
      let product_sku =
        Option.value (J.get_string "product_sku" config)
          ~default:R.codex_product_sku
      in
      let auth_headers =
        headers_of_json
          (match auth with
           | J.Obj _ ->
               Option.value
                 (match field "auth_headers" auth with
                  | Some _ as headers -> headers
                  | None -> field "headers" auth)
                 ~default:(J.obj [])
           | _ -> J.obj [])
      in
      let merge base overlay =
        List.fold_left
          (fun acc (name, value) ->
            (name, value)
            :: List.filter
                 (fun (existing, _) ->
                   String.lowercase_ascii existing
                   <> String.lowercase_ascii name)
                 acc)
          base overlay
      in
      let request_headers =
        merge
          (merge default_headers [ (R.oai_product_sku_header, product_sku) ])
          auth_headers
      in
      Ok (request_headers, auth_headers, timeout_secs)

let signing_key_lookup ~config ~auth ~service_base_url ~key_id =
  let endpoint =
    let rec trim s =
      if s <> "" && s.[String.length s - 1] = '/' then
        trim (String.sub s 0 (String.length s - 1))
      else s
    in
    trim service_base_url
  in
  let key_url = endpoint ^ "/ps/plugins/signing-keys" in
  match signing_key_request config auth key_url with
  | Error _ as e -> e
  | Ok (request_headers, auth_headers, timeout_secs) ->
      let scoped = signing_key_scope ~endpoint ~headers:auth_headers in
      scoped_signing_key scoped
        ~fetch:(fun () ->
          fetch_signing_keys ~headers:request_headers ~timeout_secs ~key_url)
        ~key_id

(* ---------- DetachedSignature + verify ---------- *)

type detached_signature = {
  expected_digest : string;
  signature_bytes : string;
  signature_key_id : string;
}

let detached_signature_of_metadata (metadata : signing_metadata) =
  if metadata.algorithm <> archive_signing_algorithm then
    Error Unsupported_archive_algorithm
  else
    match hex_decode metadata.sha256 with
    | Some expected_digest
      when String.length expected_digest = 32
           && hex_encode expected_digest = metadata.sha256
           && String.length metadata.signature <= max_signature_base64_bytes
           && metadata.key_id <> ""
           && String.length metadata.key_id <= max_key_id_bytes -> (
        match base64_decode_strict metadata.signature with
        | Some signature_bytes when signature_bytes <> "" ->
            Ok
              { expected_digest;
                signature_bytes;
                signature_key_id = metadata.key_id }
        | _ -> Error Malformed_metadata)
    | _ -> Error Malformed_metadata

(* RemotePluginArchiveDownload::verify.  Absent signing
   metadata preserves legacy behavior (NotRequired); malformed
   metadata fails at the download boundary.  Digest and key
   lookup failures precede the archive-kind determination;
   telemetry outcome/archive_kind/scope/release-id are
   returned for the caller's metrics, with no signature or
   key material in any diagnostic. *)
let verify_archive ~config ~auth ~download ~scope_label ~bytes =
  let finish result archive_kind =
    let outcome =
      match result with
      | Ok verification -> plugin_archive_verification_as_str verification
      | Error failure -> archive_verification_failure_as_str failure
    in
    ( result,
      J.obj
        [ ("event", J.str archive_verification_event);
          ("outcome", J.str outcome);
          ("archive_kind", J.str archive_kind);
          ("plugin_scope", J.str scope_label);
          ( "plugin_release_id",
            match download.release_id with
            | Some id -> J.str id
            | None -> J.Null ) ] )
  in
  match download.signing with
  | Signing_absent -> finish (Ok Not_required) "unknown"
  | Signing_malformed -> finish (Error Malformed_metadata) "unknown"
  | Signing_present metadata -> (
      match detached_signature_of_metadata metadata with
      | Error failure -> finish (Error failure) "unknown"
      | Ok signature ->
          let archive_digest = E.sha256 bytes in
          if archive_digest <> signature.expected_digest then
            finish (Error Digest_mismatch) "unknown"
          else
            let service_base_url =
              Option.value (J.get_string "chatgpt_base_url" config)
                ~default:""
            in
            (match
               signing_key_lookup ~config ~auth ~service_base_url
                 ~key_id:signature.signature_key_id
             with
             | Error failure -> finish (Error failure) "unknown"
             | Ok key ->
                 let archive_kind = signing_key_archive_kind key in
                 if key.algorithm <> archive_signing_algorithm then
                   finish (Error Unsupported_key_algorithm) archive_kind
                 else
                   (match
                      base64_decode_strict key.public_key_spki_der_base64
                    with
                    | None -> finish (Error Invalid_public_key) archive_kind
                    | Some key_bytes -> (
                        match parse_rsa_spki_der key_bytes with
                        | None ->
                            finish (Error Invalid_public_key) archive_kind
                        | Some public_key ->
                            if
                              rsa_pkcs1_sha256_verify ~public_key
                                ~digest:archive_digest
                                ~signature:signature.signature_bytes
                            then finish (Ok Verified) archive_kind
                            else
                              finish (Error Signature_mismatch)
                                archive_kind))))

(* record_download_failure telemetry shape. *)
let record_download_failure ~download ~scope_label ~failure_reason =
  J.obj
    [ ("event", J.str archive_download_failed_event);
      ("plugin_scope", J.str scope_label);
      ("failure_reason", J.str failure_reason);
      ( "plugin_release_id",
        match download.release_id with
        | Some id -> J.str id
        | None -> J.Null ) ]

let verification_json verification ~scope_label =
  J.obj
    [ ("verification", J.str (plugin_archive_verification_as_str verification));
      ("verified", J.bool (verification = Verified));
      ("scope", J.str scope_label) ]

(* ---------- JSON adapters (registry entries) ---------- *)

let string_param names j =
  match j with
  | J.Str s -> s
  | J.Obj _ ->
      let rec go = function
        | [] -> Option.value (J.get_string "value" j) ~default:""
        | name :: rest -> (
            match J.get_string name j with
            | Some value -> value
            | None -> go rest)
      in
      go names
  | _ -> ""

let download_bundle_json ~url ~max_bytes =
  let max_bytes =
    match max_bytes with
    | J.Num text -> Option.value (int_of_string_opt text) ~default:remote_plugin_bundle_max_download_bytes
    | J.Obj _ ->
        Option.value (J.get_int "max_bytes" max_bytes)
          ~default:remote_plugin_bundle_max_download_bytes
    | _ -> remote_plugin_bundle_max_download_bytes
  in
  match
    download_bundle_with_limit
      ~url:(string_param [ "url"; "bundle_download_url" ] url)
      ~max_bytes
  with
  | Ok bytes ->
      J.obj [ ("ok", J.bool true); ("bytes", A.bytes_json bytes) ]
  | Error (variant, message) -> typed_error variant message

let verify_archive_json ~config ~auth ~bundle ~bytes =
  let download = archive_download_of_bundle_json bundle in
  let scope_label =
    match J.get_string "scope" bundle with
    | Some ("Global" | "GLOBAL") -> "marketplace"
    | Some ("User" | "USER") -> "user"
    | Some ("Workspace" | "WORKSPACE") -> "workspace"
    | Some label -> label
    | None -> "marketplace"
  in
  let result, telemetry =
    verify_archive ~config ~auth ~download ~scope_label
      ~bytes:(A.bytes_of_json bytes)
  in
  match result with
  | Ok verification ->
      J.obj
        [ ("ok", J.bool true);
          ("verification", verification_json verification ~scope_label);
          ("telemetry", telemetry) ]
  | Error failure ->
      J.obj
        [ ("ok", J.bool false);
          ( "error",
            J.obj
              [ ( "variant",
                  J.str (archive_verification_failure_variant failure) );
                ( "message",
                  J.str (archive_verification_failure_message failure) );
                ("as_str", J.str (archive_verification_failure_as_str failure))
              ] );
          ("telemetry", telemetry) ]

let archive_download_parse_json ~download =
  let parsed = archive_download_of_json download in
  J.obj
    [ ("serialized", archive_download_to_json parsed);
      ("debug", archive_download_debug_json parsed);
      ( "bundle_size_bytes",
        match parsed.bundle_size_bytes with
        | Some size -> J.int64 size
        | None -> J.Null );
      ( "bundle_download_error",
        match parsed.bundle_download_error with
        | Some error -> J.str (bundle_download_error_as_str error)
        | None -> J.Null );
      ( "release_id",
        match parsed.release_id with
        | Some id -> J.str id
        | None -> J.Null ) ]

let telemetry_json ~kind ~value ~plugin_release_id =
  let release_id =
    match plugin_release_id with
    | J.Str id when id <> "" -> Some id
    | J.Obj _ -> J.get_string "plugin_release_id" plugin_release_id
    | _ -> None
  in
  match string_param [ "kind" ] kind with
  | "installed" ->
      let verification =
        match string_param [ "verification" ] value with
        | "verified" -> Verified
        | _ -> Not_required
      in
      telemetry_to_json (telemetry_installed verification)
  | "missing_download_url" ->
      telemetry_to_json
        (telemetry_missing_download_url
           ~reason:
             (bundle_download_error_of_str
                (string_param [ "reason"; "failure_reason" ] value))
           ~plugin_release_id:release_id)
  | "archive_failed" ->
      let failure =
        List.find_opt
          (fun candidate ->
            archive_verification_failure_as_str candidate
            = string_param [ "failure"; "as_str" ] value)
          [ Malformed_metadata; Unsupported_archive_algorithm;
            Digest_mismatch; Digest_computation_failed;
            Authentication_required; Signing_keys_unavailable;
            Invalid_signing_keys_response; Unknown_signing_key;
            Unsupported_key_purpose; Unsupported_key_algorithm;
            Invalid_public_key; Signature_mismatch ]
      in
      (match failure with
       | Some failure ->
           let error_type, sub_error_type, telemetry =
             telemetry_archive_failed failure ~plugin_release_id:release_id
           in
           J.obj
             [ ("error_type", J.str error_type);
               ( "sub_error_type",
                 match sub_error_type with
                 | Some value -> J.str value
                 | None -> J.Null );
               ("telemetry", telemetry_to_json telemetry) ]
       | None -> J.obj [])
  | _ -> J.obj []
