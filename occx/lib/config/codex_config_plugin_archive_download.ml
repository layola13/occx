(* Plugin/marketplace bundle download + archive signature
   verification semantics (semantic round 7, T1 config), plus the
   OTEL requirements merge corner.

   Upstream correspondence (baseline 52baeae):
   - RemotePluginArchiveDownload / BundleDownloadError /
     PluginReleaseId / ArchiveVerification{Absent,Present,Malformed}
     / SigningMetadata / DetachedSignature::try_from /
     PluginArchiveVerification / ArchiveVerificationFailure /
     RemotePluginArchiveDownload::verify + record_download_failure
     (types, constants, evaluation order, Display/slug wording,
     telemetry tags verbatim):
     plugin-archive-verification/src/archive_verification.rs
   - SigningKeyCache / ScopedSigningKeyCache / SigningKey /
     SigningKeysResponse / fetch_signing_keys (credential-scoped
     LRU of 8 scopes, header fingerprint, single-flight refresh
     semantics modelled sequentially, TTL, response validation
     order and bounds): plugin-archive-verification/src/
     archive_signing_keys.rs
   - PluginInstallTelemetry: plugin-archive-verification/src/
     install_telemetry.rs; with_archive_verification_telemetry
     event names + 2s shutdown: cli_telemetry.rs.
   - validate_remote_plugin_bundle / download_remote_plugin_bundle
     / download body limits / error-body capture /
     stage+install+checkout materialization preconditions /
     RemotePluginBundleInstallError (Display, download_failure_reason,
     sub_error_type): plugin-materialization/src/remote_bundle.rs
   - RemotePluginScope labels/marketplace names,
     prepare_signing_key_request, ensure_chatgpt_auth,
     same-origin authenticated request guard, catalog request
     options: plugin-materialization/src/remote.rs
   - PluginId::new/parse, validate_plugin_segment:
     core-plugin-common/src/plugin_id.rs;
     validate_plugin_version_segment, MAX_REMOTE_PLUGIN_ID_BYTES:
     core-plugin-common/src/installed.rs.
   - OtelRequirementsToml::{headers_helper_targets,is_empty,
     has_metadata}, OtelHeadersHelperTargets::merge_layer,
     merge_otel_requirements contributed flag:
     config/src/config_requirements.rs (+ OtelExporterKind:
     config/src/types.rs).

   The HTTP socket, auth session and filesystem stay behind
   injected callbacks/facts, as upstream separates them into the
   http-client/login/store crates; every decision, bound, order
   and error classification around them is transcribed here.

   Reuse (iron rule): SHA-256 and the base64 STANDARD engine are
   Codex_config_layer_stack_state's (itself following ococ
   lib/provider_bedrock.ml HMAC shape); the JSON value type/parser
   is Codex_config_cloud_bundle_delivery's (ococ lib/json.ml shape); Rust trim is
   Codex_config_path_and_shell_env.trim_ascii_ws.  The Montgomery bignum
   below is carried from ococ sqrequest/bear_tls_server.ml
   (bn_*/mont_* + rsa_public_op/rsa_pkcs1_verify shape) because
   CONTRACT.md section 6 forbids a dune dependency on the ococ
   main library or the sqrequest binary from this library; ococ
   has no SPKI parser, signing-key cache or bundle-download
   semantics (opencode plugin installs are npm/git with no
   archive signing), so those are new transcriptions. *)

module State = Codex_config_layer_stack_state
module Cloud = Codex_config_cloud_bundle_delivery
module LT = Codex_config_path_and_shell_env

let starts_with ~prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with ~suffix s =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

(* ================= archive verification types ================= *)

let archive_signing_algorithm = "RSA_PKCS1_SHA256"
let archive_max_signature_base64_bytes = 2048
let archive_max_key_id_bytes = 512
let archive_verification_event = "codex.plugins.archive_verification"
let archive_download_failed_event = "codex.plugins.archive_download_failed"
let archive_verification_duration_event =
  "codex.plugins.archive_verification.duration_ms"

let signing_keys_fetch_event = "codex.plugins.archive_signing_keys.fetch"

let signing_keys_fetch_duration_event =
  "codex.plugins.archive_signing_keys.fetch.duration_ms"

(* cli_telemetry.rs: the standalone-install telemetry provider is
   shut down with a 2 second timeout after the install future. *)
let archive_verification_telemetry_shutdown_secs = 2
let archive_verification_telemetry_events =
  [ archive_verification_event; archive_download_failed_event ]

(* BundleDownloadError: a diagnostic for a missing archive URL,
   never an input to verification.  Serde rename_all snake_case. *)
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

type signing_metadata = {
  sha256 : string;
  signature : string;
  key_id : string;
  algorithm : string;
}

(* SigningMetadata Debug never prints material. *)
let signing_metadata_debug _ = "SigningMetadata { .. }"

type archive_verification_state =
  | Signing_absent
  | Signing_present of signing_metadata
  | Signing_malformed

let archive_verification_state_debug = function
  | Signing_absent -> "Absent"
  | Signing_present _ -> "Present(SigningMetadata { .. })"
  | Signing_malformed -> "Malformed"

type remote_plugin_archive_download = {
  bundle_download_url : string option;
  bundle_size_bytes : int64 option;
  bundle_download_error : bundle_download_error option;
  release_id : string option;
  signing : archive_verification_state;
}

let empty_archive_download =
  {
    bundle_download_url = None;
    bundle_size_bytes = None;
    bundle_download_error = None;
    release_id = None;
    signing = Signing_absent;
  }

let archive_download_new bundle_download_url =
  { empty_archive_download with bundle_download_url }

(* Debug omits the (credential-bearing) URL, size and diagnostic;
   finish_non_exhaustive renders the trailing "..". *)
let archive_download_debug d =
  let release =
    match d.release_id with
    | None -> "None"
    | Some id ->
        Printf.sprintf "Some(PluginReleaseId(%s))" (Codex_toml.rust_debug_string id)
  in
  Printf.sprintf
    "RemotePluginArchiveDownload { release_id: %s, signing: %s, .. }" release
    (archive_verification_state_debug d.signing)

type plugin_archive_verification = Verified | Not_required

let plugin_archive_verification_as_str = function
  | Verified -> "verified"
  | Not_required -> "not_required"

(* Bounded failure categories safe for install diagnostics/metrics.
   Declaration order is upstream's. *)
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

let archive_verification_failure_display = function
  | Malformed_metadata -> "archive signature metadata is malformed"
  | Unsupported_archive_algorithm ->
      "archive signature algorithm is unsupported"
  | Digest_mismatch -> "archive digest does not match its signed metadata"
  | Digest_computation_failed -> "archive digest computation failed"
  | Authentication_required ->
      "authentication is required to fetch archive signing keys"
  | Signing_keys_unavailable -> "archive signing keys are unavailable"
  | Invalid_signing_keys_response -> "archive signing-key response is invalid"
  | Unknown_signing_key -> "archive signing key is unknown"
  | Unsupported_key_purpose -> "archive signing key has an unsupported purpose"
  | Unsupported_key_algorithm ->
      "archive signing key has an unsupported algorithm"
  | Invalid_public_key -> "archive signing public key is invalid"
  | Signature_mismatch -> "archive signature does not verify"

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

(* ---------- serde shape of RemotePluginArchiveDownload ---------- *)

(* serde_json::Value::as_u64: only a non-negative integer literal
   (no fraction/exponent, no sign) within u64; deserialize_bundle_size
   then filters to > 0.  Any other JSON value yields None, never an
   error. *)
let json_as_u64 = function
  | Cloud.Json_number text ->
      let n = String.length text in
      let digits =
        n > 0
        && String.for_all (fun c -> c >= '0' && c <= '9') text
      in
      if not digits then None
      else
        (* u64 range check on the decimal spelling *)
        let stripped =
          let i = ref 0 in
          while !i < n - 1 && text.[!i] = '0' do
            incr i
          done;
          String.sub text !i (n - !i)
        in
        if
          String.length stripped > 20
          || (String.length stripped = 20
             && stripped > "18446744073709551615")
        then None
        else
          (* int64 holds the value modulo 2^64 for the > 2^63 tail;
             bundle sizes that large only feed the > 0 filter and
             the download limit min(), both order-safe here. *)
          Int64.of_string_opt text
  | _ -> None

let bundle_size_of_json value =
  match json_as_u64 value with
  | Some size when size > 0L -> Some size
  | _ -> None

(* deserialize_release_id: Some only for a non-empty string. *)
let release_id_of_json = function
  | Cloud.Json_string id when id <> "" -> Some id
  | _ -> None

(* SigningMetadata derive: the four fields are required strings,
   unknown fields are ignored (duplicates of unknown fields too),
   a duplicate known field is an error.
   ArchiveVerification's manual Deserialize defers every failure
   to Malformed (checked at download, so unchanged cached versions
   stay reusable); null/absent is Absent (legacy unsigned). *)
let signing_metadata_of_json = function
  | Cloud.Json_object fields ->
      let duplicates name =
        List.length (List.filter (fun (k, _) -> k = name) fields) > 1
      in
      let duplicate =
        List.exists duplicates
          [ "sha256"; "signature"; "key_id"; "algorithm" ]
      in
      let string_field name =
        match List.assoc_opt name fields with
        | Some (Cloud.Json_string v) -> Some v
        | _ -> None
      in
      if duplicate then None
      else (
        match
          ( string_field "sha256",
            string_field "signature",
            string_field "key_id",
            string_field "algorithm" )
        with
        | Some sha256, Some signature, Some key_id, Some algorithm ->
            Some { sha256; signature; key_id; algorithm }
        | _ -> None)
  | _ -> None

let archive_verification_of_json = function
  | Cloud.Json_null -> Signing_absent
  | Cloud.Json_object _ as value -> (
      match signing_metadata_of_json value with
      | Some metadata -> Signing_present metadata
      | None -> Signing_malformed)
  | Cloud.Json_bool _ | Cloud.Json_number _ | Cloud.Json_string _
  | Cloud.Json_array _ ->
      Signing_malformed

(* deserialize_download_error: the flattened diagnostic is isolated
   -- a duplicate bundle_download_error field, a non-string value
   or an unknown code all yield None and never fail the catalog. *)
let bundle_download_error_of_json fields =
  let values =
    List.filter_map
      (fun (k, v) -> if k = "bundle_download_error" then Some v else None)
      fields
  in
  match values with
  | [ Cloud.Json_string code ] -> bundle_download_error_of_str code
  | _ -> None

(* Full derive over a catalog release object.  Unknown fields are
   ignored (the release object carries name/version/interface/...);
   a duplicate known field or a mistyped bundle_download_url is a
   serde error (returned as the message), everything else is
   absorbed by the custom deserializers above.  A non-object input
   is the serde "invalid type" error at this boundary. *)
let archive_download_of_json = function
  | Cloud.Json_object fields ->
      let duplicates name =
        List.length (List.filter (fun (k, _) -> k = name) fields) > 1
      in
      let known =
        [ "bundle_download_url"; "bundle_size_bytes"; "id"; "signing" ]
      in
      (match List.find_opt duplicates known with
      | Some name -> Error (Printf.sprintf "duplicate field `%s`" name)
      | None -> (
          let url =
            match List.assoc_opt "bundle_download_url" fields with
            | None | Some Cloud.Json_null -> Ok None
            | Some (Cloud.Json_string url) -> Ok (Some url)
            | Some value ->
                Error
                  (Printf.sprintf
                     "invalid type: %s, expected a string for \
                      bundle_download_url"
                     (Cloud.json_unexpected value))
          in
          (match url with
          | Error e -> Error e
          | Ok bundle_download_url ->
              Ok
                {
                  bundle_download_url;
                  bundle_size_bytes =
                    (match List.assoc_opt "bundle_size_bytes" fields with
                    | None -> None
                    | Some value -> bundle_size_of_json value);
                  bundle_download_error =
                    bundle_download_error_of_json fields;
                  release_id =
                    (match List.assoc_opt "id" fields with
                    | None -> None
                    | Some value -> release_id_of_json value);
                  signing =
                    (match List.assoc_opt "signing" fields with
                    | None -> Signing_absent
                    | Some value -> archive_verification_of_json value);
                })))
  | value ->
      Error
        (Printf.sprintf
           "invalid type: %s, expected struct RemotePluginArchiveDownload"
           (Cloud.json_unexpected value))

(* Serialize: only bundle_download_url is emitted (null when None);
   size, diagnostic, release id and signing are skip_serializing,
   so persisted catalogs deliberately drop verification metadata. *)
let archive_download_to_json d =
  Cloud.Json_object
    [
      ( "bundle_download_url",
        match d.bundle_download_url with
        | None -> Cloud.Json_null
        | Some url -> Cloud.Json_string url );
    ]

(* ================= RSA PKCS#1 v1.5 over SHA-256 digest =================

   aws-lc-rs RSA_PKCS1_2048_8192_SHA256 + ParsedPublicKey::
   verify_digest_sig: the signature is RSA PKCS#1 v1.5 over the
   DigestInfo prefix for SHA-256 wrapping the already-computed
   archive digest (not a re-hash of the archive).  Montgomery
   bignum carried from ococ sqrequest/bear_tls_server.ml (see
   header); only the public-operation path is needed here. *)

type bn = int array

let limb_mask = 0x3fffffff

let bn_of_bytes_be (bytes : string) (l : int) : bn =
  let limbs = Array.make l 0 in
  let n = String.length bytes in
  for i = 0 to n - 1 do
    let byte = Char.code bytes.[n - 1 - i] in
    let bit = i * 8 in
    let limb = bit / 30 in
    let off = bit mod 30 in
    if limb < l then begin
      limbs.(limb) <- limbs.(limb) lor ((byte lsl off) land limb_mask);
      if off > 22 && limb + 1 < l then
        limbs.(limb + 1) <- limbs.(limb + 1) lor (byte lsr (30 - off))
    end
  done;
  limbs

let bn_to_bytes_be (limbs : bn) (k : int) : string =
  String.init k (fun idx ->
      let i = k - 1 - idx in
      let bit = i * 8 in
      let limb = bit / 30 in
      let off = bit mod 30 in
      let lo = if limb < Array.length limbs then limbs.(limb) lsr off else 0 in
      let hi =
        if off > 0 && limb + 1 < Array.length limbs then
          limbs.(limb + 1) lsl (30 - off)
        else 0
      in
      Char.chr ((lo lor hi) land 0xff))

let bn_cmp (a : bn) (b : bn) : int =
  let la = Array.length a and lb = Array.length b in
  let rec go i =
    if i < 0 then 0
    else
      let av = if i < la then a.(i) else 0 in
      let bv = if i < lb then b.(i) else 0 in
      if av <> bv then compare av bv else go (i - 1)
  in
  go (max la lb - 1)

let bn_of_int v l =
  let a = Array.make l 0 in
  a.(0) <- v land limb_mask;
  if l > 1 then a.(1) <- (v lsr 30) land limb_mask;
  a

let bn_bitlen a =
  let rec go i =
    if i < 0 then 0
    else if a.(i) <> 0 then begin
      let v = ref a.(i) and bits = ref 0 in
      while !v > 0 do
        incr bits;
        v := !v lsr 1
      done;
      (i * 30) + !bits
    end
    else go (i - 1)
  in
  go (Array.length a - 1)

(* a - b in place; requires a >= b *)
let bn_sub_inplace a b =
  let borrow = ref 0 in
  for i = 0 to Array.length a - 1 do
    let bv = if i < Array.length b then b.(i) else 0 in
    let v = a.(i) - bv - !borrow in
    if v < 0 then begin
      a.(i) <- v + (limb_mask + 1);
      borrow := 1
    end
    else begin
      a.(i) <- v;
      borrow := 0
    end
  done

(* (a + b) mod n, a,b < n *)
let bn_addmod a b n =
  let l = Array.length n in
  let out = Array.make (l + 1) 0 in
  let carry = ref 0 in
  for i = 0 to l - 1 do
    let v = a.(i) + b.(i) + !carry in
    out.(i) <- v land limb_mask;
    carry := v lsr 30
  done;
  out.(l) <- !carry;
  if bn_cmp out n >= 0 then bn_sub_inplace out n;
  Array.sub out 0 l

type mont = {
  mn : bn;
  ml : int;
  mnprime : int; (* -n^{-1} mod 2^30 *)
  mr2 : bn; (* R^2 mod n, R = 2^(30*l) *)
}

let mont_create (n : bn) : mont =
  let l = ref (Array.length n) in
  while !l > 1 && n.(!l - 1) = 0 do
    decr l
  done;
  let n = Array.sub n 0 !l in
  let l = !l in
  let inv = ref 1L in
  let n0 = Int64.of_int n.(0) in
  for _ = 1 to 5 do
    inv :=
      Int64.logand
        (Int64.mul !inv (Int64.sub 2L (Int64.mul n0 !inv)))
        0x3fffffffL
  done;
  let nprime = Int64.to_int (Int64.logand (Int64.neg !inv) 0x3fffffffL) in
  let r2 = ref (bn_of_int 1 l) in
  for _ = 1 to 60 * l do
    r2 := bn_addmod !r2 !r2 n
  done;
  { mn = n; ml = l; mnprime = nprime; mr2 = !r2 }

let mont_of_bytes_be bytes =
  let l = (String.length bytes * 8 + 29) / 30 in
  mont_create (bn_of_bytes_be bytes (max l 1))

(* Montgomery product a*b*R^{-1} mod n, a,b < n (CIOS). *)
let mont_mul (m : mont) (a : bn) (b : bn) : bn =
  let l = m.ml in
  let t = Array.make (l + 2) 0 in
  for i = 0 to l - 1 do
    let bi = Int64.of_int b.(i) in
    let carry = ref 0L in
    for j = 0 to l - 1 do
      let cur =
        Int64.add
          (Int64.add (Int64.of_int t.(j)) (Int64.mul (Int64.of_int a.(j)) bi))
          !carry
      in
      t.(j) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
      carry := Int64.shift_right_logical cur 30
    done;
    let cur = Int64.add (Int64.of_int t.(l)) !carry in
    t.(l) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
    t.(l + 1) <- t.(l + 1) + Int64.to_int (Int64.shift_right_logical cur 30);
    let mm =
      Int64.to_int
        (Int64.logand
           (Int64.mul (Int64.of_int t.(0)) (Int64.of_int m.mnprime))
           0x3fffffffL)
    in
    let mm64 = Int64.of_int mm in
    let cur =
      Int64.add (Int64.of_int t.(0)) (Int64.mul mm64 (Int64.of_int m.mn.(0)))
    in
    let carry = ref (Int64.shift_right_logical cur 30) in
    for j = 1 to l - 1 do
      let cur =
        Int64.add
          (Int64.add (Int64.of_int t.(j))
             (Int64.mul mm64 (Int64.of_int m.mn.(j))))
          !carry
      in
      t.(j - 1) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
      carry := Int64.shift_right_logical cur 30
    done;
    let cur = Int64.add (Int64.of_int t.(l)) !carry in
    t.(l - 1) <- Int64.to_int (Int64.logand cur 0x3fffffffL);
    t.(l) <- t.(l + 1) + Int64.to_int (Int64.shift_right_logical cur 30);
    t.(l + 1) <- 0
  done;
  let out = Array.sub t 0 (l + 1) in
  if bn_cmp out m.mn >= 0 then bn_sub_inplace out m.mn;
  Array.sub out 0 l

let mont_to (m : mont) (a : bn) : bn = mont_mul m a m.mr2
let mont_from (m : mont) (a : bn) : bn = mont_mul m a (bn_of_int 1 m.ml)

(* base^exp mod n; exp big-endian bytes, base < n *)
let bn_modexp (m : mont) (base : bn) (exp : string) : bn =
  let result = ref (mont_to m (bn_of_int 1 m.ml)) in
  let b = mont_to m base in
  let started = ref false in
  for i = 0 to String.length exp - 1 do
    let byte = Char.code exp.[i] in
    for bit = 7 downto 0 do
      if !started then result := mont_mul m !result !result;
      if byte lsr bit land 1 = 1 then begin
        started := true;
        result := mont_mul m !result b
      end
    done
  done;
  mont_from m !result

let rsa_public_op n_bytes e_bytes input =
  let k = String.length n_bytes in
  let m = mont_of_bytes_be n_bytes in
  let base = bn_of_bytes_be input m.ml in
  if bn_cmp base m.mn >= 0 then None
  else Some (bn_to_bytes_be (bn_modexp m base e_bytes) k)

(* DigestInfo prefix for SHA-256 (RFC 8017): SEQUENCE { SEQUENCE {
   OID sha256, NULL }, OCTET STRING } header, 19 bytes, then the
   32-byte digest.  Same constant sqrequest's rsa_pkcs1_verify
   uses for hash_code 0. *)
let sha256_digest_info_prefix =
  "\x30\x31\x30\x0d\x06\x09\x60\x86\x48\x01\x65\x03\x04\x02\x01\x05\x00\x04\x20"

(* EM = 0x00 || 0x01 || PS (0xff..., at least 8) || 0x00 || T.
   Signature length must equal the modulus length k exactly;
   s >= n is a mismatch, not a key error. *)
let rsa_pkcs1_sha256_digest_verify ~n_bytes ~e_bytes ~digest ~signature =
  let k = String.length n_bytes in
  if String.length signature <> k || String.length digest <> 32 then false
  else
    match rsa_public_op n_bytes e_bytes signature with
    | None -> false
    | Some em ->
        let t = sha256_digest_info_prefix ^ digest in
        let ps_len = k - String.length t - 3 in
        ps_len >= 8
        && em = "\x00\x01" ^ String.make ps_len '\xff' ^ "\x00" ^ t

(* ---------- SPKI DER parsing (ParsedPublicKey boundary) ---------- *)

(* Minimal DER reader: definite lengths only (short form and
   0x81..0x84 long form, minimal encoding), single-byte tags.
   Indefinite length, non-minimal length and trailing bytes are
   rejected, matching the aws-lc/BoringSSL SPKI parser boundary. *)
type der_reader = { der : string; mutable der_pos : int }

let der_read_tlv r =
  let n = String.length r.der in
  if r.der_pos + 2 > n then None
  else
    let tag = Char.code r.der.[r.der_pos] in
    let first_len = Char.code r.der.[r.der_pos + 1] in
    if tag land 0x1f = 0x1f then None (* multi-byte tag: not SPKI *)
    else if first_len < 0x80 then
      let len = first_len in
      if r.der_pos + 2 + len > n then None
      else begin
        let body = String.sub r.der (r.der_pos + 2) len in
        r.der_pos <- r.der_pos + 2 + len;
        Some (tag, body)
      end
    else
      let len_bytes = first_len land 0x7f in
      if len_bytes = 0 || len_bytes > 4 || r.der_pos + 2 + len_bytes > n then
        None
      else
        let len =
          let acc = ref 0 in
          for i = 0 to len_bytes - 1 do
            acc := (!acc lsl 8) lor Char.code r.der.[r.der_pos + 2 + i]
          done;
          !acc
        in
        (* minimal encoding: long form only for len >= 128, no
           leading zero length byte *)
        if
          len < 0x80
          || Char.code r.der.[r.der_pos + 2] = 0
          || r.der_pos + 2 + len_bytes + len > n
        then None
        else begin
          let body = String.sub r.der (r.der_pos + 2 + len_bytes) len in
          r.der_pos <- r.der_pos + 2 + len_bytes + len;
          Some (tag, body)
        end

let der_expect r tag =
  match der_read_tlv r with
  | Some (t, body) when t = tag -> Some body
  | _ -> None

let der_at_end r = r.der_pos = String.length r.der

(* OID 1.2.840.113549.1.1.1 (rsaEncryption) content bytes. *)
let rsa_encryption_oid = "\x2a\x86\x48\x86\xf7\x0d\x01\x01\x01"

type rsa_public_key = { n_bytes : string; e_bytes : string; k : int }

(* DER INTEGER to unsigned big-endian magnitude: a leading 0x00 is
   required when the top bit is set, redundant leading zeroes and
   negative values are rejected. *)
let der_integer_magnitude body =
  let n = String.length body in
  if n = 0 then None
  else if Char.code body.[0] land 0x80 <> 0 then None (* negative *)
  else if n > 1 && body.[0] = '\x00' && Char.code body.[1] land 0x80 = 0 then
    None (* non-minimal *)
  else if n > 1 && body.[0] = '\x00' then Some (String.sub body 1 (n - 1))
  else Some body

(* SubjectPublicKeyInfo ::= SEQUENCE { algorithm AlgorithmIdentifier,
   subjectPublicKey BIT STRING }; AlgorithmIdentifier for RSA is
   SEQUENCE { OID rsaEncryption, NULL } (parameters absent is also
   accepted by the BoringSSL parser; any other parameters value is
   not).  The BIT STRING wraps RSAPublicKey ::= SEQUENCE {
   modulus INTEGER, publicExponent INTEGER } with zero unused
   bits.  Key constraints from RSA_PKCS1_2048_8192_SHA256 /
   BoringSSL: modulus bit length in [2048, 8192], modulus odd,
   exponent odd, 3 <= e < 2^33.  Every failure here is
   InvalidPublicKey upstream. *)
let parse_rsa_spki_der der =
  let top = { der; der_pos = 0 } in
  match der_expect top 0x30 with
  | None -> None
  | Some spki_body ->
      if not (der_at_end top) then None
      else
        let r = { der = spki_body; der_pos = 0 } in
        match der_expect r 0x30 with
        | None -> None
        | Some alg_body -> (
            let alg = { der = alg_body; der_pos = 0 } in
            match der_expect alg 0x06 with
            | Some oid when oid = rsa_encryption_oid -> (
                let params_ok =
                  if der_at_end alg then true
                  else
                    match der_read_tlv alg with
                    | Some (0x05, "") -> der_at_end alg
                    | _ -> false
                in
                if not params_ok then None
                else
                  match der_expect r 0x03 with
                  | None -> None
                  | Some bit_string ->
                      if
                        not (der_at_end r)
                        || String.length bit_string = 0
                        || bit_string.[0] <> '\x00'
                      then None
                      else
                        let key_der =
                          String.sub bit_string 1
                            (String.length bit_string - 1)
                        in
                        let kr = { der = key_der; der_pos = 0 } in
                        match der_expect kr 0x30 with
                        | None -> None
                        | Some key_body ->
                            if not (der_at_end kr) then None
                            else
                              let fields =
                                { der = key_body; der_pos = 0 }
                              in
                              match
                                ( der_expect fields 0x02,
                                  der_expect fields 0x02 )
                              with
                              | Some n_raw, Some e_raw
                                when der_at_end fields -> (
                                  match
                                    ( der_integer_magnitude n_raw,
                                      der_integer_magnitude e_raw )
                                  with
                                  | Some n_bytes, Some e_bytes ->
                                      let l =
                                        (String.length n_bytes * 8 + 29) / 30
                                      in
                                      let n_bn =
                                        bn_of_bytes_be n_bytes (max l 1)
                                      in
                                      let bitlen = bn_bitlen n_bn in
                                      let e_len = String.length e_bytes in
                                      let e_ok =
                                        e_len >= 1 && e_len <= 5
                                        && Char.code e_bytes.[e_len - 1]
                                           land 1 = 1
                                        && not
                                             (e_len = 1
                                             && Char.code e_bytes.[0] < 3)
                                        && not
                                             (e_len = 5
                                             && Char.code e_bytes.[0] >= 2)
                                      in
                                      if
                                        bitlen < 2048 || bitlen > 8192
                                        || Char.code
                                             n_bytes.[String.length n_bytes - 1]
                                           land 1 = 0
                                        || not e_ok
                                      then None
                                      else
                                        Some
                                          {
                                            n_bytes;
                                            e_bytes;
                                            k = String.length n_bytes;
                                          }
                                  | _ -> None)
                              | _ -> None)
            | _ -> None)

(* ---------- detached signature metadata ---------- *)

type detached_signature = {
  expected_digest : string; (* 32 bytes *)
  signature_bytes : string;
  key_id : string;
}

let hex_decode s =
  let digit c =
    match c with
    | '0' .. '9' -> Some (Char.code c - Char.code '0')
    | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
    | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
    | _ -> None
  in
  let n = String.length s in
  if n mod 2 = 1 then None
  else
    let out = Bytes.create (n / 2) in
    let rec go i =
      if i >= n then Some (Bytes.to_string out)
      else
        match (digit s.[i], digit s.[i + 1]) with
        | Some hi, Some lo ->
            Bytes.set out (i / 2) (Char.chr ((hi lsl 4) lor lo));
            go (i + 2)
        | _ -> None
    in
    go 0

let hex_encode s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

(* Rust base64 STANDARD decode strictness at this boundary:
   canonical padded form only -- length a multiple of 4, padding
   only as the final one/two bytes, alphabet characters elsewhere.
   (State.base64_decode is the lenient engine; the shape check is
   what STANDARD adds.) *)
let base64_standard_decode s =
  let n = String.length s in
  if n mod 4 <> 0 then None
  else
    let padding =
      if n >= 2 && s.[n - 1] = '=' && s.[n - 2] = '=' then 2
      else if n >= 1 && s.[n - 1] = '=' then 1
      else 0
    in
    let body_ok =
      let ok = ref true in
      for i = 0 to n - padding - 1 do
        if not (String.contains State.base64_alphabet s.[i]) then ok := false
      done;
      !ok
    in
    (* STANDARD also rejects non-canonical trailing bits in the
       final symbol (decode_allow_trailing_bits is off): with two
       pad bytes the second symbol's low 4 bits must be zero, with
       one pad byte the third symbol's low 2 bits must be zero. *)
    let trailing_bits_ok =
      let symbol_index c = String.index_opt State.base64_alphabet c in
      match padding with
      | 2 -> (
          match symbol_index s.[n - 3] with
          | Some index -> index land 0x0f = 0
          | None -> false)
      | 1 -> (
          match symbol_index s.[n - 2] with
          | Some index -> index land 0x03 = 0
          | None -> false)
      | _ -> true
    in
    if not (body_ok && trailing_bits_ok) then None
    else
      match State.base64_decode s with
      | Ok bytes -> Some bytes
      | Error _ -> None

(* DetachedSignature::try_from, in upstream order: algorithm first
   (UnsupportedArchiveAlgorithm wins over every shape failure);
   then the sha256 must hex-decode to exactly 32 bytes AND be the
   lowercase spelling (the hex decoder accepts uppercase, release
   digests must not), signature base64 at most 2048 bytes, key_id
   1..=512 bytes -- all MalformedMetadata; then the signature must
   base64-decode and be non-empty. *)
let detached_signature_of_metadata (m : signing_metadata) =
  if m.algorithm <> archive_signing_algorithm then
    Error Unsupported_archive_algorithm
  else
    match hex_decode m.sha256 with
    | Some digest
      when String.length digest = 32 && hex_encode digest = m.sha256
           && String.length m.signature
              <= archive_max_signature_base64_bytes
           && m.key_id <> ""
           && String.length m.key_id <= archive_max_key_id_bytes -> (
        match base64_standard_decode m.signature with
        | Some signature_bytes when signature_bytes <> "" ->
            Ok
              {
                expected_digest = digest;
                signature_bytes;
                key_id = m.key_id;
              }
        | _ -> Error Malformed_metadata)
    | _ -> Error Malformed_metadata

(* ================= signing keys ================= *)

let marketplace_archive_purpose = "PLUGIN_RELEASE_ARCHIVE_SIGNING"
let eval_archive_purpose = "EVAL_PLUGIN_RELEASE_ARCHIVE_SIGNING"
let max_cached_signing_key_scopes = 8
let max_signing_keys = 64
let max_signing_keys_response_bytes = 128 * 1024
let max_public_key_base64_bytes = 16 * 1024
let signing_keys_path = "/ps/plugins/signing-keys"

type signing_key = {
  key_id : string;
  purpose : string;
  algorithm : string;
  public_key_spki_der_base64 : string;
}

(* SigningKey Debug redacts all material. *)
let signing_key_debug _ = "SigningKey { material: redacted }"

(* The authenticated key list determines the telemetry kind. *)
let signing_key_archive_kind key =
  if key.purpose = marketplace_archive_purpose then "release"
  else if key.purpose = eval_archive_purpose then "eval"
  else "unknown"

type cached_signing_keys = {
  keys : (string * (signing_key, archive_verification_failure) result) list;
  expires_at : float;
}

(* fresh_key: an expired entry (expires_at <= now) is invisible to
   the fast path even for a cached per-key error. *)
let cached_fresh_key ~now cached key_id =
  if cached.expires_at <= now then None else List.assoc_opt key_id cached.keys

(* key: lookup in a just-fetched (possibly already expired) list;
   absence is UnknownSigningKey, a stored purpose error replays. *)
let cached_key cached key_id =
  match List.assoc_opt key_id cached.keys with
  | Some result -> result
  | None -> Error Unknown_signing_key

(* One HTTP response as facts: the transport (redirect following,
   chunking) is the http-client track's; the classification of
   status/final-URL/length/chunks is transcribed here.  A chunk
   error carries no detail upstream (mapped and dropped). *)
type signing_keys_response_facts = {
  status_success : bool;
  final_url : string;
  content_length : int64 option;
  chunks : (string, unit) result list;
}

type signing_keys_fetch_outcome = {
  fetch_result : (cached_signing_keys, archive_verification_failure) result;
  fetch_telemetry_outcome : string; (* "success" or failure slug *)
}

let signing_key_of_json = function
  | Cloud.Json_object fields ->
      let duplicates name =
        List.length (List.filter (fun (k, _) -> k = name) fields) > 1
      in
      let string_field name =
        match List.assoc_opt name fields with
        | Some (Cloud.Json_string v) -> Some v
        | _ -> None
      in
      if
        List.exists duplicates
          [ "key_id"; "purpose"; "algorithm"; "public_key_spki_der_base64" ]
      then None
      else (
        match
          ( string_field "key_id",
            string_field "purpose",
            string_field "algorithm",
            string_field "public_key_spki_der_base64" )
        with
        | Some key_id, Some purpose, Some algorithm, Some pub ->
            Some
              {
                key_id;
                purpose;
                algorithm;
                public_key_spki_der_base64 = pub;
              }
        | _ -> None)
  | _ -> None

(* SigningKeysResponse derive: keys and cache_ttl_seconds required,
   eval_keys defaults to [], unknown fields ignored, duplicates
   are errors.  cache_ttl_seconds is a u64. *)
let signing_keys_response_of_json value =
  match value with
  | Cloud.Json_object fields ->
      let duplicates name =
        List.length (List.filter (fun (k, _) -> k = name) fields) > 1
      in
      let key_list name required =
        match List.assoc_opt name fields with
        | None -> if required then None else Some []
        | Some (Cloud.Json_array items) ->
            let rec go acc = function
              | [] -> Some (List.rev acc)
              | item :: rest -> (
                  match signing_key_of_json item with
                  | Some key -> go (key :: acc) rest
                  | None -> None)
            in
            go [] items
        | Some _ -> None
      in
      if List.exists duplicates [ "keys"; "eval_keys"; "cache_ttl_seconds" ]
      then None
      else (
        match
          ( key_list "keys" true,
            key_list "eval_keys" false,
            match List.assoc_opt "cache_ttl_seconds" fields with
            | Some v -> json_as_u64 v
            | None -> None )
        with
        | Some keys, Some eval_keys, Some ttl -> Some (keys, eval_keys, ttl)
        | _ -> None)
  | _ -> None

(* fetch_signing_keys validation order:
   1. send failure -> SigningKeysUnavailable (modelled by the
      caller passing Error to signing_keys_fetch_of_facts)
   2. non-success status OR final URL != requested key URL (the
      client followed a redirect after dropping credentials)
      -> SigningKeysUnavailable
   3. declared content-length over 128 KiB
      -> InvalidSigningKeysResponse, before reading the body
   4. chunk read failure -> SigningKeysUnavailable; cumulative
      body over 128 KiB (saturating add) -> InvalidSigningKeysResponse
   5. JSON/shape failure -> InvalidSigningKeysResponse
   6. total key count 0 or > 64 -> InvalidSigningKeysResponse
   7. per key, keys list first (expected marketplace purpose)
      then eval_keys (expected eval purpose): empty key_id,
      public-key base64 over 16 KiB, or a duplicate key_id across
      either list -> whole response invalid; a purpose mismatch
      is stored as that key's UnsupportedKeyPurpose error, so
      other keys in the same response stay usable (older servers
      published eval keys in `keys` to all callers; only
      `eval_keys` is scoped).
   8. expires_at = now + cache_ttl_seconds, checked: overflow
      collapses to now (immediately stale). *)
let signing_keys_fetch_of_facts ~now ~key_url facts =
  let finish result =
    {
      fetch_result = result;
      fetch_telemetry_outcome =
        (match result with
        | Ok _ -> "success"
        | Error failure -> archive_verification_failure_as_str failure);
    }
  in
  if (not facts.status_success) || facts.final_url <> key_url then
    finish (Error Signing_keys_unavailable)
  else if
    match facts.content_length with
    | Some len -> len > Int64.of_int max_signing_keys_response_bytes
    | None -> false
  then finish (Error Invalid_signing_keys_response)
  else
    let rec read_body acc_len acc = function
      | [] -> Ok (String.concat "" (List.rev acc))
      | Error () :: _ -> Error Signing_keys_unavailable
      | Ok chunk :: rest ->
          let next = acc_len + String.length chunk in
          if next > max_signing_keys_response_bytes then
            Error Invalid_signing_keys_response
          else read_body next (chunk :: acc) rest
    in
    match read_body 0 [] facts.chunks with
    | Error failure -> finish (Error failure)
    | Ok body -> (
        match Cloud.json_parse body with
        | Error _ -> finish (Error Invalid_signing_keys_response)
        | Ok json -> (
            match signing_keys_response_of_json json with
            | None -> finish (Error Invalid_signing_keys_response)
            | Some (keys, eval_keys, ttl) ->
                let key_count = List.length keys + List.length eval_keys in
                if key_count = 0 || key_count > max_signing_keys then
                  finish (Error Invalid_signing_keys_response)
                else
                  let rec insert acc = function
                    | [] -> Ok (List.rev acc)
                    | (expected_purpose, key) :: rest ->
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
                  let ordered =
                    List.map
                      (fun k -> (marketplace_archive_purpose, k))
                      keys
                    @ List.map (fun k -> (eval_archive_purpose, k)) eval_keys
                  in
                  match insert [] ordered with
                  | Error failure -> finish (Error failure)
                  | Ok entries ->
                      let expires_at =
                        (* Duration::from_secs(ttl) checked_add on
                           Instant; a ttl that overflows the clock
                           collapses to now.  Modelled on float
                           seconds: beyond ~2^53 the addition is
                           not representable, treat as overflow. *)
                        let ttl_f = Int64.to_float ttl in
                        if ttl_f > 9.007199254740992e15 then now
                        else now +. ttl_f
                      in
                      finish (Ok { keys = entries; expires_at })))

(* ---------- credential-scoped cache ---------- *)

(* Headers as (lowercase name, value) pairs in wire order.
   Scope identity: endpoint + SHA-256 fingerprint over the headers
   sorted (stably) by name, each rendered "name:value\n" -- the
   exact outgoing auth, including account/provider identity
   headers, so a fresh runtime proof selects a fresh scope. *)
let signing_key_scope_fingerprint headers =
  let sorted =
    List.stable_sort (fun (a, _) (b, _) -> String.compare a b) headers
  in
  let buf = Buffer.create 128 in
  List.iter
    (fun (name, value) ->
      Buffer.add_string buf name;
      Buffer.add_char buf ':';
      Buffer.add_string buf value;
      Buffer.add_char buf '\n')
    sorted;
  State.sha256_bytes (Buffer.contents buf)

type scoped_signing_key_cache = {
  mutable completed_fetches : int64; (* wrapping u64 upstream *)
  mutable last_fetch :
    (cached_signing_keys, archive_verification_failure) result option;
}

let new_scoped_cache () = { completed_fetches = 0L; last_fetch = None }

type signing_key_cache = {
  mutable scopes : ((string * string) * scoped_signing_key_cache) list;
  (* most-recently-used first, at most 8 *)
}

let new_signing_key_cache () = { scopes = [] }

let signing_key_cache_debug _ = "SigningKeyCache { .. }"

(* scope(): a missing or empty Authorization header means an
   external provider authenticating with custom headers -- always
   fetch, never share (a fresh uncached scope per lookup).
   Otherwise move-or-insert the (endpoint, fingerprint) scope at
   the front and truncate to 8 (LRU eviction of the tail). *)
let signing_key_cache_scope cache ~endpoint ~headers =
  let authorization =
    List.assoc_opt "authorization" headers
  in
  match authorization with
  | None | Some "" -> new_scoped_cache ()
  | Some _ ->
      let fingerprint = signing_key_scope_fingerprint headers in
      let existing, rest =
        List.partition
          (fun ((url, hash), _) -> url = endpoint && hash = fingerprint)
          cache.scopes
      in
      let entry =
        match existing with
        | entry :: _ -> entry
        | [] -> ((endpoint, fingerprint), new_scoped_cache ())
      in
      let scopes = entry :: rest in
      let rec take n = function
        | [] -> []
        | _ :: _ when n = 0 -> []
        | x :: xs -> x :: take (n - 1) xs
      in
      cache.scopes <- take max_cached_signing_key_scopes scopes;
      snd entry

(* ScopedSigningKeyCache::key, sequential model of the async
   single-flight: a fresh cached entry answers without fetching;
   otherwise exactly one fetch per lookup, the previous result is
   cleared before fetching (a failed refresh can mean lost access
   to the published keys), and the fetch outcome -- success or
   failure -- is stored with completed_fetches wrapping-incremented.
   Concurrent lookups overlapping a refresh share its result even
   if already expired or the key is absent, and a cancelled
   refresh leaves waiters free to fetch; those interleavings are
   the caller's concurrency, the state transitions are these. *)
let scoped_signing_key_lookup scoped ~now ~key_id ~fetch =
  let fresh =
    match scoped.last_fetch with
    | Some (Ok keys) -> cached_fresh_key ~now keys key_id
    | _ -> None
  in
  match fresh with
  | Some result -> result
  | None ->
      scoped.last_fetch <- None;
      let result = fetch () in
      let key =
        match result with
        | Ok keys -> cached_key keys key_id
        | Error failure -> Error failure
      in
      scoped.last_fetch <- Some result;
      scoped.completed_fetches <- Int64.add scoped.completed_fetches 1L;
      key

(* SigningKeyCache::key: endpoint is the service base URL with all
   trailing '/' trimmed; the key request is prepared by the caller
   (prepare_signing_key_request below) and its resolved headers
   select the scope.  A key-request preparation failure
   (AuthenticationRequired) propagates before any scope is chosen
   or fetch attempted. *)
let signing_keys_url service_base_url =
  let endpoint =
    let n = ref (String.length service_base_url) in
    while !n > 0 && service_base_url.[!n - 1] = '/' do
      decr n
    done;
    String.sub service_base_url 0 !n
  in
  (endpoint, endpoint ^ signing_keys_path)

let signing_key_cache_key cache ~now ~service_base_url ~key_id ~prepare_request
    ~fetch =
  let endpoint, key_url = signing_keys_url service_base_url in
  match prepare_request key_url with
  | Error failure -> Error failure
  | Ok headers ->
      let scoped = signing_key_cache_scope cache ~endpoint ~headers in
      scoped_signing_key_lookup scoped ~now ~key_id ~fetch:(fun () ->
          fetch key_url)

(* ================= verify ================= *)

type archive_verification_telemetry = {
  outcome : string; (* verified / not_required / failure slug *)
  archive_kind : string; (* unknown until the key list resolves *)
  plugin_scope : string;
  plugin_release_id : string option;
  warn_reason : string option; (* set on failure *)
}

let archive_verification_warn_message = "plugin archive verification failed"

(* RemotePluginArchiveDownload::verify evaluation order:
   1. Absent signing -> NotRequired, bytes untouched, no key fetch
      (legacy unsigned releases keep working).
   2. Malformed -> MalformedMetadata at the download boundary.
   3. DetachedSignature shape (algorithm, digest spelling, bounds,
      signature base64).
   4. SHA-256 of the archive (blocking-task failure is
      DigestComputationFailed, modelled by compute_digest).
   5. Digest comparison BEFORE any key fetch: tampered bytes are
      DigestMismatch and never reach the key service.
   6. Signing-key lookup by key_id (auth / unavailable / invalid
      response / unknown / purpose failures from the cache); the
      resolved key's purpose sets the telemetry archive_kind even
      when a later check fails.
   7. Key algorithm must be RSA_PKCS1_SHA256.
   8. Public key base64, then SPKI parse (InvalidPublicKey).
   9. RSA PKCS#1 v1.5 signature over the digest
      (SignatureMismatch).
   The catalog scope label tags telemetry only; it never selects
   trusted keys.  Returns the bytes bound to the outcome plus the
   telemetry record the caller emits (counter + duration on
   archive_verification_event, log-only event with release id). *)
let verify_archive_download download ~archive_bytes ~plugin_scope
    ~compute_digest ~lookup_key =
  let finish result archive_kind =
    let outcome, warn_reason =
      match result with
      | Ok (_, outcome) -> (plugin_archive_verification_as_str outcome, None)
      | Error failure ->
          let slug = archive_verification_failure_as_str failure in
          (slug, Some slug)
    in
    ( result,
      {
        outcome;
        archive_kind;
        plugin_scope;
        plugin_release_id = download.release_id;
        warn_reason;
      } )
  in
  match download.signing with
  | Signing_absent -> finish (Ok (archive_bytes, Not_required)) "unknown"
  | Signing_malformed -> finish (Error Malformed_metadata) "unknown"
  | Signing_present metadata -> (
      match detached_signature_of_metadata metadata with
      | Error failure -> finish (Error failure) "unknown"
      | Ok signature -> (
          match compute_digest archive_bytes with
          | Error () -> finish (Error Digest_computation_failed) "unknown"
          | Ok archive_digest ->
              if archive_digest <> signature.expected_digest then
                finish (Error Digest_mismatch) "unknown"
              else
                match lookup_key signature.key_id with
                | Error failure -> finish (Error failure) "unknown"
                | Ok key ->
                    let archive_kind = signing_key_archive_kind key in
                    if key.algorithm <> archive_signing_algorithm then
                      finish (Error Unsupported_key_algorithm) archive_kind
                    else
                      match
                        base64_standard_decode
                          key.public_key_spki_der_base64
                      with
                      | None -> finish (Error Invalid_public_key) archive_kind
                      | Some der -> (
                          match parse_rsa_spki_der der with
                          | None ->
                              finish (Error Invalid_public_key) archive_kind
                          | Some rsa ->
                              if
                                rsa_pkcs1_sha256_digest_verify
                                  ~n_bytes:rsa.n_bytes ~e_bytes:rsa.e_bytes
                                  ~digest:archive_digest
                                  ~signature:signature.signature_bytes
                              then
                                finish
                                  (Ok (archive_bytes, Verified))
                                  archive_kind
                              else
                                finish (Error Signature_mismatch) archive_kind)))

(* Default digest computation: Codex_config_layer_stack_state SHA-256. *)
let compute_archive_digest bytes = Ok (State.sha256_bytes bytes)

(* record_download_failure: installs that stop before verification
   have no verifier outcome; the counter/log carry plugin_scope,
   failure_reason and the release id on the download-failed event. *)
type archive_download_failure_telemetry = {
  failure_plugin_scope : string;
  failure_reason : string;
  failure_release_id : string option;
}

let record_download_failure download ~plugin_scope ~failure_reason =
  {
    failure_plugin_scope = plugin_scope;
    failure_reason;
    failure_release_id = download.release_id;
  }

(* ---------- PluginInstallTelemetry ---------- *)

type plugin_install_telemetry = {
  telemetry_archive_verification : string option;
  telemetry_plugin_release_id : string option;
  telemetry_plugin_scope : string option;
  telemetry_failure_reason : bundle_download_error option;
}

let empty_install_telemetry =
  {
    telemetry_archive_verification = None;
    telemetry_plugin_release_id = None;
    telemetry_plugin_scope = None;
    telemetry_failure_reason = None;
  }

let install_telemetry_installed verification =
  {
    empty_install_telemetry with
    telemetry_archive_verification =
      Some (plugin_archive_verification_as_str verification);
  }

(* Catalog id wins over the requested id for attribution. *)
let install_telemetry_remote_plugin_id ~requested ~catalog =
  match catalog with Some id -> id | None -> requested

let install_telemetry_with_plugin_scope telemetry scope =
  { telemetry with telemetry_plugin_scope = scope }

let install_telemetry_missing_download_url ~reason ~plugin_release_id =
  {
    empty_install_telemetry with
    telemetry_failure_reason = reason;
    telemetry_plugin_release_id = plugin_release_id;
  }

(* Returns (error_type, sub_error_type, telemetry). *)
let install_telemetry_archive_failed failure ~plugin_release_id =
  ( "remote_bundle_archive_verification",
    Some (archive_verification_failure_as_str failure),
    {
      empty_install_telemetry with
      telemetry_plugin_release_id = plugin_release_id;
    } )

(* Flattened serialization: every field skip_serializing_if none;
   failure_reason serializes as its snake_case code. *)
let install_telemetry_to_json t =
  let fields = ref [] in
  let add name value = fields := (name, value) :: !fields in
  (match t.telemetry_archive_verification with
  | Some v -> add "archive_verification" (Cloud.Json_string v)
  | None -> ());
  (match t.telemetry_plugin_release_id with
  | Some v -> add "plugin_release_id" (Cloud.Json_string v)
  | None -> ());
  (match t.telemetry_plugin_scope with
  | Some v -> add "plugin_scope" (Cloud.Json_string v)
  | None -> ());
  (match t.telemetry_failure_reason with
  | Some v ->
      add "failure_reason"
        (Cloud.Json_string (bundle_download_error_as_str v))
  | None -> ());
  Cloud.Json_object (List.rev !fields)

(* ================= remote scope / service config ================= *)

let remote_global_marketplace_name = "openai-curated-remote"
let remote_created_by_me_marketplace_name = "created-by-me-remote"
let remote_workspace_marketplace_name = "workspace-directory"

let remote_workspace_shared_with_me_marketplace_name =
  "workspace-shared-with-me"

let remote_workspace_shared_with_me_private_marketplace_name =
  "workspace-shared-with-me-private"

let remote_workspace_shared_with_me_unlisted_marketplace_name =
  "workspace-shared-with-me-unlisted"

let remote_global_marketplace_display_name = "OpenAI Curated Remote"
let remote_created_by_me_marketplace_display_name = "Created by me"
let remote_workspace_marketplace_display_name = "Workspace Directory"

let remote_workspace_shared_with_me_private_marketplace_display_name =
  "Shared with me"

let remote_workspace_shared_with_me_unlisted_marketplace_display_name =
  "Shared with me (unlisted)"

let oai_product_sku_header = "OAI-Product-Sku"
let codex_product_sku = "codex"
let remote_plugin_catalog_timeout_secs = 30

type remote_plugin_scope = Scope_global | Scope_user | Scope_workspace

let remote_plugin_scope_telemetry_label = function
  | Scope_global -> "marketplace"
  | Scope_workspace -> "workspace"
  | Scope_user -> "user"

let remote_plugin_scope_api_value = function
  | Scope_global -> "GLOBAL"
  | Scope_user -> "USER"
  | Scope_workspace -> "WORKSPACE"

let remote_plugin_scope_marketplace_name = function
  | Scope_global -> remote_global_marketplace_name
  | Scope_user -> remote_created_by_me_marketplace_name
  | Scope_workspace -> remote_workspace_marketplace_name

let remote_plugin_scope_marketplace_display_name = function
  | Scope_global -> remote_global_marketplace_display_name
  | Scope_user -> remote_created_by_me_marketplace_display_name
  | Scope_workspace -> remote_workspace_marketplace_display_name

let remote_plugin_scope_of_marketplace_name name =
  if name = remote_global_marketplace_name then Some Scope_global
  else if name = remote_created_by_me_marketplace_name then Some Scope_user
  else if name = remote_workspace_marketplace_name then Some Scope_workspace
  else None

(* ensure_chatgpt_auth: no auth -> AuthRequired, non-ChatGPT
   (API-key) auth -> UnsupportedAuthMode; both collapse to
   AuthenticationRequired at the signing-key boundary
   (prepare_signing_key_request maps every preparation failure,
   including the same-origin guard below, to that one category). *)
type chatgpt_auth_presence = Auth_absent | Auth_api_key | Auth_chatgpt

let ensure_chatgpt_auth = function
  | Auth_absent -> Error "chatgpt authentication required for remote plugin catalog"
  | Auth_api_key ->
      Error
        "chatgpt authentication required for remote plugin catalog; api key \
         auth is not supported"
  | Auth_chatgpt -> Ok ()

(* prepare_authenticated_request destination guard, checked before
   resolving credentials or registering a runtime: the target must
   share scheme (http/https) and origin with the configured
   service base URL.  Origin = scheme + host + effective port. *)
type url_parts = {
  scheme : string;
  host : string option; (* lowercased domain / IP spelling *)
  port : int option;
  host_is_ipv6 : bool;
}

let url_default_port = function "https" -> Some 443 | "http" -> Some 80 | _ -> None

let url_origin parts =
  match parts.host with
  | None -> None
  | Some host ->
      let port =
        match parts.port with
        | Some p -> Some p
        | None -> url_default_port parts.scheme
      in
      Some (parts.scheme, host, port)

let authenticated_request_same_origin ~base ~target =
  (base.scheme = "http" || base.scheme = "https")
  && target.scheme = base.scheme
  && url_origin base = url_origin target
  && url_origin base <> None

let authenticated_request_origin_error =
  "authenticated plugin request must use the configured service origin"

let runtime_auth_not_initialized_error =
  "runtime authentication has not been initialized"

let plugin_credentials_policy_mismatch_error =
  "plugin credentials and transport must share the application network policy"

(* with_catalog_request_options: 30s timeout + product SKU header,
   applied to the signing-key request as to catalog requests. *)
let catalog_request_options ~product_sku =
  (remote_plugin_catalog_timeout_secs, [ (oai_product_sku_header, product_sku) ])

let prepare_signing_key_request ~auth ~same_origin =
  match ensure_chatgpt_auth auth with
  | Error _ -> Error Authentication_required
  | Ok () ->
      if same_origin then Ok () else Error Authentication_required

(* ================= plugin identity ================= *)

let max_remote_plugin_id_bytes = 1024

let is_ascii_alphanumeric c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')

(* validate_plugin_segment: plugin names allow dots between
   non-empty segments; marketplace names allow no dots at all. *)
let validate_plugin_segment segment kind =
  if segment = "" then
    Error (Printf.sprintf "invalid %s: must not be empty" kind)
  else
    let allow_dots = kind = "plugin name" in
    if allow_dots && (segment = "." || segment = "..") then
      Error (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
    else if
      allow_dots
      && (starts_with ~prefix:"." segment
         || ends_with ~suffix:"." segment
         || contains_sub segment "..")
    then
      Error
        (Printf.sprintf
           "invalid %s: dots must separate non-empty name segments" kind)
    else if
      not
        (String.for_all
           (fun ch ->
             is_ascii_alphanumeric ch || ch = '-' || ch = '_'
             || (allow_dots && ch = '.'))
           segment)
    then
      let allowed =
        if allow_dots then "ASCII letters, digits, `.`, `_`, and `-`"
        else "ASCII letters, digits, `_`, and `-`"
      in
      Error (Printf.sprintf "invalid %s: only %s are allowed" kind allowed)
    else Ok ()

type plugin_id = { plugin_name : string; marketplace_name : string }

let plugin_id_new plugin_name marketplace_name =
  match validate_plugin_segment plugin_name "plugin name" with
  | Error e -> Error e
  | Ok () -> (
      match validate_plugin_segment marketplace_name "marketplace name" with
      | Error e -> Error e
      | Ok () -> Ok { plugin_name; marketplace_name })

let plugin_id_as_key id = id.plugin_name ^ "@" ^ id.marketplace_name

(* PluginId::parse splits at the LAST '@'. *)
let plugin_id_parse plugin_key =
  match String.rindex_opt plugin_key '@' with
  | None ->
      Error
        (Printf.sprintf
           "invalid plugin key `%s`; expected <plugin>@<marketplace>"
           plugin_key)
  | Some at ->
      let plugin_name = String.sub plugin_key 0 at in
      let marketplace_name =
        String.sub plugin_key (at + 1) (String.length plugin_key - at - 1)
      in
      if plugin_name = "" || marketplace_name = "" then
        Error
          (Printf.sprintf
             "invalid plugin key `%s`; expected <plugin>@<marketplace>"
             plugin_key)
      else
        match plugin_id_new plugin_name marketplace_name with
        | Ok id -> Ok id
        | Error message ->
            Error (Printf.sprintf "%s in `%s`" message plugin_key)

let validate_plugin_version_segment plugin_version =
  if plugin_version = "" then
    Error "invalid plugin version: must not be empty"
  else if plugin_version = "." || plugin_version = ".." then
    Error "invalid plugin version: path traversal is not allowed"
  else if
    not
      (String.for_all
         (fun ch ->
           is_ascii_alphanumeric ch || ch = '-' || ch = '_' || ch = '.'
           || ch = '+')
         plugin_version)
  then
    Error
      "invalid plugin version: only ASCII letters, digits, `.`, `+`, `_`, and \
       `-` are allowed"
  else Ok ()

(* ================= bundle validation ================= *)

let remote_bundle_download_timeout_secs = 60
let remote_bundle_max_download_bytes = 100 * 1024 * 1024
let remote_bundle_error_body_max_bytes = 8 * 1024
let remote_bundle_max_extracted_bytes = 512 * 1024 * 1024

let test_allow_loopback_http_env =
  "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS"

(* RemotePluginBundleInstallError, in upstream declaration order.
   Store errors are carried as their message + sub-error slug
   (store.rs is the tools track's surface; the classification
   here only forwards it). *)
type remote_bundle_install_error =
  | Missing_release_version of { remote_plugin_id : string }
  | Invalid_release_version of { remote_plugin_id : string; message : string }
  | Missing_bundle_download_url of {
      remote_plugin_id : string;
      reason : bundle_download_error option;
      plugin_release_id : string option;
    }
  | Invalid_bundle_download_url of { remote_plugin_id : string; source : string }
  | Unsupported_bundle_download_url_scheme of {
      remote_plugin_id : string;
      scheme : string;
    }
  | Invalid_plugin_id of { remote_plugin_id : string; source : string }
  | Download_request of { host : string; source : string }
  | Download_status of { host : string; status : int; body : string }
  | Download_body of { host : string; source : string }
  | Download_too_large of { host : string; max_bytes : int }
  | Unsupported_bundle_download_final_url of { host : string; scheme : string }
  | Archive_verification of {
      plugin_id : string;
      plugin_version : string;
      plugin_release_id : string option;
      source : archive_verification_failure;
    }
  | Extracted_bundle_too_large of { bytes : int64; max_bytes : int64 }
  | Bundle_io of { context : string; source : string }
  | Invalid_bundle of string
  | Bundle_store of { message : string; sub_error_type : string option }

let remote_bundle_install_error_display = function
  | Missing_release_version { remote_plugin_id } ->
      Printf.sprintf
        "backend did not return a release version for remote plugin `%s`"
        remote_plugin_id
  | Invalid_release_version { remote_plugin_id; message } ->
      Printf.sprintf
        "backend returned an invalid release version for remote plugin `%s`: \
         %s"
        remote_plugin_id message
  | Missing_bundle_download_url { remote_plugin_id; _ } ->
      Printf.sprintf
        "backend did not return a download URL for remote plugin `%s`"
        remote_plugin_id
  | Invalid_bundle_download_url { remote_plugin_id; source } ->
      Printf.sprintf
        "backend returned an invalid download URL for remote plugin `%s`: %s"
        remote_plugin_id source
  | Unsupported_bundle_download_url_scheme { remote_plugin_id; scheme } ->
      Printf.sprintf
        "backend returned an unsupported download URL scheme for remote \
         plugin `%s`: %s"
        remote_plugin_id scheme
  | Invalid_plugin_id { remote_plugin_id; source } ->
      Printf.sprintf
        "backend returned an invalid local plugin id for remote plugin `%s`: \
         %s"
        remote_plugin_id source
  | Download_request { host; source } ->
      Printf.sprintf
        "failed to send remote plugin bundle download request to %s: %s" host
        source
  | Download_status { host; status; body } ->
      Printf.sprintf
        "remote plugin bundle download from %s failed with status %d: %s"
        host status body
  | Download_body { host; source } ->
      Printf.sprintf
        "failed to read remote plugin bundle download response from %s: %s"
        host source
  | Download_too_large { host; max_bytes } ->
      Printf.sprintf
        "remote plugin bundle download from %s exceeded maximum size of %d \
         bytes"
        host max_bytes
  | Unsupported_bundle_download_final_url { host; scheme } ->
      Printf.sprintf
        "remote plugin bundle download from %s resolved to unsupported URL \
         scheme %s"
        host scheme
  | Archive_verification { plugin_id; plugin_version; source; _ } ->
      Printf.sprintf "plugin `%s` version `%s` failed archive verification: %s"
        plugin_id plugin_version
        (archive_verification_failure_display source)
  | Extracted_bundle_too_large { bytes; max_bytes } ->
      Printf.sprintf
        "remote plugin bundle extracted size would be %Ld bytes, exceeding \
         the maximum total size of %Ld bytes"
        bytes max_bytes
  | Bundle_io { context; source } -> Printf.sprintf "%s: %s" context source
  | Invalid_bundle message -> message
  | Bundle_store { message; _ } -> message

(* Only failures before verification count as archive download
   failures (record_download_failure reasons). *)
let bundle_download_failure_reason = function
  | Missing_bundle_download_url { reason; _ } ->
      Some
        (match reason with
        | None -> "unknown"
        | Some reason -> bundle_download_error_as_str reason)
  | Invalid_bundle_download_url _ | Unsupported_bundle_download_url_scheme _
  | Download_request _ | Download_status _ | Download_body _
  | Download_too_large _ | Unsupported_bundle_download_final_url _ ->
      Some "download_error"
  | Missing_release_version _ | Invalid_release_version _
  | Invalid_plugin_id _ | Archive_verification _
  | Extracted_bundle_too_large _ | Bundle_io _ | Invalid_bundle _
  | Bundle_store _ ->
      None

(* error_subtype.rs http_status_sub_error_type. *)
let http_status_sub_error_type status =
  match status with
  | 401 -> "http_401"
  | 403 -> "http_403"
  | 404 -> "http_404"
  | 409 -> "http_409"
  | 429 -> "http_429"
  | _ when status >= 500 && status < 600 -> "http_5xx"
  | _ -> "http_other"

(* store.rs error_context_sub_error_type: lowercase, spaces to
   underscores. *)
let error_context_sub_error_type context =
  String.map
    (fun c -> if c = ' ' then '_' else Char.lowercase_ascii c)
    context

let bundle_sub_error_type = function
  | Archive_verification { source; _ } ->
      Some (archive_verification_failure_as_str source)
  | Bundle_io { context; _ } -> Some (error_context_sub_error_type context)
  | Bundle_store { sub_error_type; _ } -> sub_error_type
  | Download_status { status; _ } -> Some (http_status_sub_error_type status)
  | Missing_release_version _ | Invalid_release_version _
  | Missing_bundle_download_url _ | Invalid_bundle_download_url _
  | Unsupported_bundle_download_url_scheme _ | Invalid_plugin_id _
  | Download_request _ | Download_body _ | Download_too_large _
  | Unsupported_bundle_download_final_url _ | Extracted_bundle_too_large _
  | Invalid_bundle _ ->
      None

(* ---------- URL parsing at the bundle boundary ---------- *)

(* url::Url::parse subset the bundle path observes: scheme, host,
   port, and the ParseError Display for the failure classes a
   backend-issued URL can hit.  Scheme and domain host are
   lowercased by the url crate; userinfo/path/query/fragment do
   not affect any bundle decision and are not retained (the URL
   may carry credentials and never prints). *)
let parse_bundle_url url =
  let n = String.length url in
  let is_scheme_char c =
    is_ascii_alphanumeric c || c = '+' || c = '-' || c = '.'
  in
  let scheme_end =
    let rec go i =
      if i >= n then None
      else if url.[i] = ':' then Some i
      else if is_scheme_char url.[i] then go (i + 1)
      else None
    in
    if n > 0 && ((url.[0] >= 'a' && url.[0] <= 'z') || (url.[0] >= 'A' && url.[0] <= 'Z'))
    then go 1
    else None
  in
  match scheme_end with
  | None -> Error "relative URL without a base"
  | Some colon ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 colon)
      in
      let rest = String.sub url (colon + 1) (n - colon - 1) in
      if scheme = "http" || scheme = "https" || scheme = "ws" || scheme = "wss"
         || scheme = "ftp" || scheme = "file"
      then
        if not (starts_with ~prefix:"//" rest) then
          (* special schemes require an authority; the url crate
             repairs a missing "//" for special schemes, so
             "https:example.com" parses with host example.com *)
          let authority =
            let stop =
              let rec find i =
                if i >= String.length rest then String.length rest
                else if rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#'
                then i
                else find (i + 1)
              in
              find 0
            in
            String.sub rest 0 stop
          in
          if authority = "" && scheme <> "file" then Error "empty host"
          else
            Ok
              {
                scheme;
                host =
                  (if authority = "" then None
                   else Some (String.lowercase_ascii authority));
                port = None;
                host_is_ipv6 = false;
              }
        else
          let after = String.sub rest 2 (String.length rest - 2) in
          let authority =
            let stop =
              let rec find i =
                if i >= String.length after then String.length after
                else if
                  after.[i] = '/' || after.[i] = '?' || after.[i] = '#'
                  || after.[i] = '\\'
                then i
                else find (i + 1)
              in
              find 0
            in
            String.sub after 0 stop
          in
          (* strip userinfo *)
          let host_port =
            match String.rindex_opt authority '@' with
            | Some at ->
                String.sub authority (at + 1)
                  (String.length authority - at - 1)
            | None -> authority
          in
          if host_port = "" && scheme <> "file" then Error "empty host"
          else if starts_with ~prefix:"[" host_port then
            match String.index_opt host_port ']' with
            | None -> Error "invalid IPv6 address"
            | Some close ->
                let host =
                  String.lowercase_ascii (String.sub host_port 1 (close - 1))
                in
                let tail =
                  String.sub host_port (close + 1)
                    (String.length host_port - close - 1)
                in
                if tail = "" then
                  Ok { scheme; host = Some host; port = None; host_is_ipv6 = true }
                else if starts_with ~prefix:":" tail then
                  let port_text =
                    String.sub tail 1 (String.length tail - 1)
                  in
                  match int_of_string_opt port_text with
                  | Some port when port >= 0 && port <= 65535 ->
                      Ok
                        {
                          scheme;
                          host = Some host;
                          port = Some port;
                          host_is_ipv6 = true;
                        }
                  | _ -> Error "invalid port number"
                else Error "invalid IPv6 address"
          else
            let host, port =
              match String.rindex_opt host_port ':' with
              | Some c ->
                  let port_text =
                    String.sub host_port (c + 1)
                      (String.length host_port - c - 1)
                  in
                  if port_text = "" then
                    (String.sub host_port 0 c, Ok None)
                  else
                    ( String.sub host_port 0 c,
                      match int_of_string_opt port_text with
                      | Some port when port >= 0 && port <= 65535 ->
                          Ok (Some port)
                      | _ -> Error "invalid port number" )
              | None -> (host_port, Ok None)
            in
            match port with
            | Error e -> Error e
            | Ok port ->
                if host = "" && scheme <> "file" then Error "empty host"
                else if
                  String.exists
                    (fun c ->
                      c = ' ' || c = '\t' || c = '\n' || c = '\r'
                      || Char.code c < 0x20)
                    host
                then Error "invalid domain character"
                else
                  Ok
                    {
                      scheme;
                      host =
                        (if host = "" then None
                         else Some (String.lowercase_ascii host));
                      port;
                      host_is_ipv6 = false;
                    }
      else
        (* non-special scheme: opaque or authority form; only the
           scheme matters for the bundle allowlist *)
        Ok { scheme; host = None; port = None; host_is_ipv6 = false }

let url_host_str parts = parts.host

let is_loopback_url parts =
  match parts.host with
  | None -> false
  | Some host ->
      if parts.host_is_ipv6 then host = "::1" || host = "0:0:0:0:0:0:0:1"
      else if host = "localhost" then true
      else
        (* IPv4 loopback is 127.0.0.0/8 *)
        match String.split_on_char '.' host with
        | [ "127"; _; _; _ ] ->
            String.for_all
              (fun c -> (c >= '0' && c <= '9') || c = '.')
              host
        | _ -> false

(* is_allowed_bundle_download_url: https always; http only for
   loopback when the debug-only test env opt-in is set (release
   builds never allow it -- modelled by the caller passing
   allow_loopback_http=false outside debug+env). *)
let is_allowed_bundle_download_url parts ~allow_loopback_http =
  match parts.scheme with
  | "https" -> true
  | "http" -> allow_loopback_http && is_loopback_url parts
  | _ -> false

let allow_test_loopback_http ~debug_assertions ~env_value =
  debug_assertions && env_value = Some "1"

type validated_remote_plugin_bundle = {
  bundle_plugin_id : plugin_id;
  bundle_plugin_version : string;
  bundle_scope : remote_plugin_scope;
  bundle_remote_plugin_id : string;
  bundle_app_manifest : Cloud.json_value option;
  bundle_download_url : string;
  bundle_archive_download : remote_plugin_archive_download;
}

(* ValidatedRemotePluginBundle Debug: id/version/remote id only. *)
let validated_bundle_debug b =
  Printf.sprintf
    "ValidatedRemotePluginBundle { plugin_id: PluginId { plugin_name: %s, \
     marketplace_name: %s }, plugin_version: %s, remote_plugin_id: %s, .. }"
    (Codex_toml.rust_debug_string b.bundle_plugin_id.plugin_name)
    (Codex_toml.rust_debug_string b.bundle_plugin_id.marketplace_name)
    (Codex_toml.rust_debug_string b.bundle_plugin_version) (Codex_toml.rust_debug_string b.bundle_remote_plugin_id)

(* validate_remote_plugin_bundle guard order:
   1. trimmed remote id over 1024 bytes -> store-invalid error
      (PluginStoreError::Invalid, not a bundle variant)
   2. PluginId::new(plugin_name, marketplace) -> InvalidPluginId
      (the untrimmed remote id is carried in every error)
   3. release version trimmed, non-empty -> MissingReleaseVersion
   4. version segment valid -> InvalidReleaseVersion
   5. download URL trimmed, non-empty -> MissingBundleDownloadUrl
      carrying the backend reason + release id for telemetry
   6. URL parses -> InvalidBundleDownloadUrl
   7. scheme allowed -> UnsupportedBundleDownloadUrlScheme *)
let validate_remote_plugin_bundle ~remote_plugin_id ~remote_marketplace_name
    ~scope ~plugin_name ~release_version ~archive_download ~app_manifest
    ~allow_loopback_http =
  if String.length (LT.trim_ascii_ws remote_plugin_id)
     > max_remote_plugin_id_bytes
  then
    Error
      (Bundle_store
         {
           message = "remote plugin ID exceeds its byte limit";
           sub_error_type = None;
         })
  else
    match plugin_id_new plugin_name remote_marketplace_name with
    | Error source -> Error (Invalid_plugin_id { remote_plugin_id; source })
    | Ok bundle_plugin_id -> (
        let version =
          match release_version with
          | None -> None
          | Some v ->
              let v = LT.trim_ascii_ws v in
              if v = "" then None else Some v
        in
        match version with
        | None -> Error (Missing_release_version { remote_plugin_id })
        | Some bundle_plugin_version -> (
            match validate_plugin_version_segment bundle_plugin_version with
            | Error message ->
                Error
                  (Invalid_release_version { remote_plugin_id; message })
            | Ok () -> (
                let url =
                  match (archive_download : remote_plugin_archive_download).bundle_download_url with
                  | None -> None
                  | Some u ->
                      let u = LT.trim_ascii_ws u in
                      if u = "" then None else Some u
                in
                match url with
                | None ->
                    Error
                      (Missing_bundle_download_url
                         {
                           remote_plugin_id;
                           reason = archive_download.bundle_download_error;
                           plugin_release_id = archive_download.release_id;
                         })
                | Some bundle_download_url -> (
                    match parse_bundle_url bundle_download_url with
                    | Error source ->
                        Error
                          (Invalid_bundle_download_url
                             { remote_plugin_id; source })
                    | Ok parts ->
                        if
                          not
                            (is_allowed_bundle_download_url parts
                               ~allow_loopback_http)
                        then
                          Error
                            (Unsupported_bundle_download_url_scheme
                               { remote_plugin_id; scheme = parts.scheme })
                        else
                          Ok
                            {
                              bundle_plugin_id;
                              bundle_plugin_version;
                              bundle_scope = scope;
                              bundle_remote_plugin_id = remote_plugin_id;
                              bundle_app_manifest = app_manifest;
                              bundle_download_url;
                              bundle_archive_download = archive_download;
                            }))))

(* ================= download ================= *)

(* Caller limit is min(limit, 100 MiB); no limit means 100 MiB. *)
let bundle_download_effective_limit limit =
  min
    (Option.value limit ~default:remote_bundle_max_download_bytes)
    remote_bundle_max_download_bytes

(* String::from_utf8_lossy: valid UTF-8 passes through; each
   maximal invalid subsequence becomes one U+FFFD. *)
let utf8_lossy s =
  let n = String.length s in
  let buf = Buffer.create n in
  let replacement = "\xef\xbf\xbd" in
  let cont i = i < n && Char.code s.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i < n then
      let c = Char.code s.[i] in
      if c < 0x80 then begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
      else if c >= 0xc2 && c <= 0xdf && cont (i + 1) then begin
        Buffer.add_substring buf s i 2;
        go (i + 2)
      end
      else if
        c >= 0xe0 && c <= 0xef && cont (i + 1) && cont (i + 2)
        && not (c = 0xe0 && Char.code s.[i + 1] < 0xa0)
        && not (c = 0xed && Char.code s.[i + 1] > 0x9f)
      then begin
        Buffer.add_substring buf s i 3;
        go (i + 3)
      end
      else if
        c >= 0xf0 && c <= 0xf4 && cont (i + 1) && cont (i + 2)
        && cont (i + 3)
        && not (c = 0xf0 && Char.code s.[i + 1] < 0x90)
        && not (c = 0xf4 && Char.code s.[i + 1] > 0x8f)
      then begin
        Buffer.add_substring buf s i 4;
        go (i + 4)
      end
      else begin
        Buffer.add_string buf replacement;
        (* skip the maximal subpart of the ill-formed sequence *)
        let skip =
          if c >= 0xe0 && c <= 0xef && cont (i + 1) then 2
          else if c >= 0xf0 && c <= 0xf4 && cont (i + 1) && cont (i + 2)
          then 3
          else if c >= 0xf0 && c <= 0xf4 && cont (i + 1) then 2
          else 1
        in
        go (i + skip)
      end
  in
  go 0;
  Buffer.contents buf

type bundle_response_facts = {
  final_url : string;
  status : int;
  content_length : int64 option;
  body_chunks : (string, string) result list;
  (* chunk error source, already URL-stripped upstream
     (without_url) so credentials never reach diagnostics *)
}

let bundle_unknown_host = "unknown-host"

let bundle_host_of_url url =
  match parse_bundle_url url with
  | Ok parts -> Option.value parts.host ~default:bundle_unknown_host
  | Error _ -> bundle_unknown_host

(* download_remote_plugin_bundle_with_limit over response facts.
   Order: the shared client has already followed redirects, so
   the FINAL url's scheme is re-checked before status or body
   (a redirect to http/file is UnsupportedBundleDownloadFinalUrl
   even on an error status); only the host is kept in URL error
   fields.  Non-success: body captured up to 8 KiB, lossy UTF-8,
   truncation/read-error suffixes appended verbatim -- a chunk
   that exactly fills the cap does not truncate unless a further
   non-empty chunk arrives.  Success: declared content-length
   over the limit fails before reading; each chunk re-checks the
   running total before appending (DownloadTooLarge carries the
   limit, not the observed size). *)
let download_bundle_of_facts ~allow_loopback_http ~max_bytes facts =
  match parse_bundle_url facts.final_url with
  | Error _ ->
      (* response.url() is always a parsed Url upstream; an
         unparseable final URL cannot occur there *)
      Error
        (Unsupported_bundle_download_final_url
           { host = bundle_unknown_host; scheme = "" })
  | Ok final_parts ->
      let host =
        Option.value final_parts.host ~default:bundle_unknown_host
      in
      if not (is_allowed_bundle_download_url final_parts ~allow_loopback_http)
      then
        Error
          (Unsupported_bundle_download_final_url
             { host; scheme = final_parts.scheme })
      else if facts.status < 200 || facts.status >= 300 then
        let rec capture body truncated read_error = function
          | [] -> (body, truncated, read_error)
          | Error source :: _ -> (body, truncated, Some source)
          | Ok chunk :: rest ->
              let remaining =
                remote_bundle_error_body_max_bytes - String.length body
              in
              if String.length chunk > remaining then
                (body ^ String.sub chunk 0 remaining, true, read_error)
              else capture (body ^ chunk) truncated read_error rest
        in
        let body, truncated, read_error = capture "" false None facts.body_chunks in
        let body = utf8_lossy body in
        let body =
          if truncated then
            body
            ^ Printf.sprintf "\n[response body truncated after %d bytes]"
                remote_bundle_error_body_max_bytes
          else body
        in
        let body =
          match read_error with
          | Some source ->
              body ^ Printf.sprintf "\n[failed to read response body: %s]" source
          | None -> body
        in
        Error (Download_status { host; status = facts.status; body })
      else
        let enforce bytes =
          if bytes > max_bytes then
            Error (Download_too_large { host; max_bytes })
          else Ok ()
        in
        match
          match facts.content_length with
          | Some len -> enforce (Int64.to_int len)
          | None -> Ok ()
        with
        | Error e -> Error e
        | Ok () ->
            let rec read_body total acc = function
              | [] -> Ok (String.concat "" (List.rev acc))
              | Error source :: _ -> Error (Download_body { host; source })
              | Ok chunk :: rest -> (
                  let next = total + String.length chunk in
                  match enforce next with
                  | Error e -> Error e
                  | Ok () -> read_body next (chunk :: acc) rest)
            in
            read_body 0 [] facts.body_chunks

(* Request-send failure: host parsed from the original URL (or
   unknown-host), source URL-stripped. *)
let download_request_error ~bundle_download_url ~source =
  Download_request { host = bundle_host_of_url bundle_download_url; source }

(* Downloaded bytes stay bound to the metadata that verified them:
   download -> verify -> install is one pipeline, and the
   verification outcome travels with the install result.  A
   download failure returns the validated bundle alongside the
   error (UnverifiedBundle is never exposed unverified). *)
type downloaded_remote_plugin_bundle = {
  downloaded_bundle : validated_remote_plugin_bundle;
  downloaded_bytes : string;
  downloaded_verification : plugin_archive_verification;
  downloaded_telemetry : archive_verification_telemetry;
}

let download_and_verify_bundle bundle ~limit ~download ~compute_digest
    ~lookup_key =
  let max_bytes = bundle_download_effective_limit limit in
  match download ~url:bundle.bundle_download_url ~max_bytes with
  | Error error -> Error (bundle, error)
  | Ok bytes ->
      let result, telemetry =
        verify_archive_download bundle.bundle_archive_download
          ~archive_bytes:bytes
          ~plugin_scope:
            (remote_plugin_scope_telemetry_label bundle.bundle_scope)
          ~compute_digest ~lookup_key
      in
      (match result with
      | Error source ->
          Error
            ( bundle,
              Archive_verification
                {
                  plugin_id = plugin_id_as_key bundle.bundle_plugin_id;
                  plugin_version = bundle.bundle_plugin_version;
                  plugin_release_id =
                    bundle.bundle_archive_download.release_id;
                  source;
                } )
      | Ok (bytes, verification) ->
          Ok
            {
              downloaded_bundle = bundle;
              downloaded_bytes = bytes;
              downloaded_verification = verification;
              downloaded_telemetry = telemetry;
            })

(* Join failures of the blocking install/extract tasks surface as
   InvalidBundle with these wordings. *)
let bundle_install_join_error err =
  Invalid_bundle
    (Printf.sprintf "failed to join remote plugin bundle install task: %s" err)

let bundle_extract_join_error err =
  Invalid_bundle
    (Printf.sprintf "failed to join remote plugin bundle extraction task: %s"
       err)

(* ================= materialization preconditions ================= *)

(* stage_remote_plugin_bundle order (each step's failure class):
   1. staging tempdir ".plugin-install-*" beside the live root
      -> Io "failed to stage plugin entry"
   2. extract tar.gz into entry/<version>, 512 MiB extracted cap
      -> ExtractedBundleTooLarge (remapped wording) / Io context /
         InvalidBundle from the unpacker
   3. extracted root must itself be a standard plugin root
      (manifest findable at the extraction root, no nested search)
      -> InvalidBundle bundle_no_standard_root_message
   4. global-marketplace manifest overwrites (only
      openai-curated-remote; every other scope installs as-is):
      version overwrite, then app-manifest overwrite
   5. validated install manifest (name must match the plugin id)
   6. command migration (infallible, best-effort)
   7. workspace-hook detection (see bundle_has_workspace_hooks)
   8. install metadata write (remote plugin id)
   9. hook root absolutised when workspace hooks exist
      -> Io "invalid staged hook root" *)
let stage_temp_prefix = ".plugin-install-"
let stage_entry_dir = "entry"
let stage_failed_context = "failed to stage plugin entry"
let stage_invalid_hook_root_context = "invalid staged hook root"

let bundle_no_standard_root_message =
  "remote plugin bundle did not contain a standard plugin root with \
   plugin.json"

let bundle_no_valid_manifest_message =
  "remote plugin bundle did not contain a valid plugin.json"

let bundle_manifest_read_context = "failed to read remote plugin manifest"
let bundle_manifest_write_context = "failed to write remote plugin manifest"
let bundle_app_manifest_write_context =
  "failed to write remote plugin app manifest"

let bundle_manifest_not_object_message =
  "remote plugin manifest must be a JSON object"

let bundle_default_app_manifest_name = ".app.json"

let bundle_manifest_parse_message err =
  Printf.sprintf "failed to parse remote plugin manifest: %s" err

let bundle_json_serialize_message err =
  Printf.sprintf "failed to serialize remote plugin JSON override: %s" err

let bundle_output_no_parent_message path =
  Printf.sprintf "remote plugin output path has no parent: %s" path

(* prepare_extracted_remote_plugin_root gate. *)
let bundle_manifest_overwrites_apply marketplace_name =
  marketplace_name = remote_global_marketplace_name

(* overwrite_plugin_manifest_version decision: manifest must be
   findable, readable, and (unless a supported Agent Plugin
   manifest, left untouched) a JSON object whose "version" is
   replaced with the release version.  Writes are pretty JSON +
   trailing newline with parents created (write_json_file). *)
type manifest_overwrite_decision =
  | Overwrite_skip_agent_plugin
  | Overwrite_version of Cloud.json_value
  | Overwrite_error of remote_bundle_install_error

let decide_manifest_version_overwrite ~manifest_found ~read_result
    ~is_agent_plugin_path ~agent_schema_supported ~release_version =
  if not manifest_found then
    Overwrite_error (Invalid_bundle bundle_no_valid_manifest_message)
  else
    match read_result with
    | Error source ->
        Overwrite_error
          (Bundle_io { context = bundle_manifest_read_context; source })
    | Ok contents ->
        if is_agent_plugin_path && agent_schema_supported then
          Overwrite_skip_agent_plugin
        else
          match Cloud.json_parse contents with
          | Error err ->
              Overwrite_error
                (Invalid_bundle (bundle_manifest_parse_message err))
          | Ok (Cloud.Json_object fields) ->
              let fields =
                ("version", Cloud.Json_string release_version)
                :: List.remove_assoc "version" fields
              in
              Overwrite_version (Cloud.Json_object fields)
          | Ok _ ->
              Overwrite_error
                (Invalid_bundle bundle_manifest_not_object_message)

(* App manifest target: the manifest-declared apps path when the
   loaded manifest declares one, else .app.json at the root. *)
let bundle_app_manifest_target ~plugin_root ~declared_apps_path =
  match declared_apps_path with
  | Some path -> path
  | None -> plugin_root ^ "/" ^ bundle_default_app_manifest_name

(* Workspace hooks: workspace marketplace AND (manifest declares
   hooks OR legacy format with hooks/hooks.json present).  Only
   then is a hook root recorded for trust. *)
let bundle_has_workspace_hooks ~marketplace_name ~manifest_declares_hooks
    ~legacy_format ~hooks_file_present =
  marketplace_name = remote_workspace_marketplace_name
  && (manifest_declares_hooks || (legacy_format && hooks_file_present))

(* install: stage, then replace against the pre-install entry
   state; Applied(Some backup) cleans the backup up, Applied(None)
   and SameReleaseInstalled are no-ops.  installed_path is
   store.plugin_root(id, version). *)
type remote_replacement =
  | Replacement_applied_backup
  | Replacement_applied_no_backup
  | Replacement_same_release

let replacement_cleanup_backup = function
  | Replacement_applied_backup -> true
  | Replacement_applied_no_backup | Replacement_same_release -> false

(* Checkout-to-path preconditions, in order: destination must not
   exist, must have a parent, parent created, tempdir
   "remote-plugin-checkout-*" in the parent, extract, standard
   root, manifest loadable, manifest name equals the remote
   plugin name, keep tempdir and rename onto the destination. *)
let checkout_temp_prefix = "remote-plugin-checkout-"
let checkout_create_dir_context = "failed to create plugin checkout directory"

let checkout_create_extract_context =
  "failed to create remote plugin bundle extraction directory"

let checkout_activate_context = "failed to activate checked out plugin directory"

let checkout_destination_exists_message path =
  Printf.sprintf "plugin checkout destination already exists: %s" path

let checkout_destination_no_parent_message path =
  Printf.sprintf "plugin checkout destination has no parent: %s" path

let checkout_name_mismatch_message ~manifest_name ~remote_name =
  Printf.sprintf "plugin.json name `%s` does not match remote plugin name `%s`"
    manifest_name remote_name

type checkout_facts = {
  destination : string;
  destination_exists : bool;
  destination_parent : string option;
  create_parent : (unit, string) result;
  create_extract_dir : (unit, string) result;
  extract : (unit, remote_bundle_install_error) result;
  standard_root : bool;
  manifest_name : string option;
  remote_plugin_name : string;
  rename : (unit, string) result;
}

let checkout_preconditions facts =
  if facts.destination_exists then
    Error
      (Invalid_bundle (checkout_destination_exists_message facts.destination))
  else
    match facts.destination_parent with
    | None ->
        Error
          (Invalid_bundle
             (checkout_destination_no_parent_message facts.destination))
    | Some _parent -> (
        match facts.create_parent with
        | Error source ->
            Error
              (Bundle_io { context = checkout_create_dir_context; source })
        | Ok () -> (
            match facts.create_extract_dir with
            | Error source ->
                Error
                  (Bundle_io
                     { context = checkout_create_extract_context; source })
            | Ok () -> (
                match facts.extract with
                | Error e -> Error e
                | Ok () ->
                    if not facts.standard_root then
                      Error (Invalid_bundle bundle_no_standard_root_message)
                    else
                      match facts.manifest_name with
                      | None ->
                          Error
                            (Invalid_bundle bundle_no_valid_manifest_message)
                      | Some manifest_name ->
                          if manifest_name <> facts.remote_plugin_name then
                            Error
                              (Invalid_bundle
                                 (checkout_name_mismatch_message
                                    ~manifest_name
                                    ~remote_name:facts.remote_plugin_name))
                          else
                            match facts.rename with
                            | Error source ->
                                Error
                                  (Bundle_io
                                     {
                                       context = checkout_activate_context;
                                       source;
                                     })
                            | Ok () -> Ok facts.destination)))

(* Cache/materialization precondition shared by install paths:
   an unchanged cached version stays reusable without download
   (and without re-verifying deferred malformed signing metadata)
   exactly when the materialized package exists for the catalog
   identity; a missing download URL forces that reuse, and a
   download is attempted only for a version change or a cache
   miss.  (manager reconciliation + loader TODO boundary.) *)
type bundle_cache_decision =
  | Reuse_cached_version
  | Download_bundle
  | Missing_download_url_error

let bundle_cache_decision ~cached_version ~catalog_version ~has_download_url =
  match cached_version with
  | Some cached when cached = catalog_version -> Reuse_cached_version
  | _ -> if has_download_url then Download_bundle else Missing_download_url_error

(* ================= OTEL requirements corner ================= *)

(* OtelExporterKind (config/src/types.rs), reduced to what the
   headers-helper binding observes: the variant and, for
   OtlpHttp, whether the endpoint is empty. *)
type otel_exporter_kind =
  | Otel_exporter_none
  | Otel_exporter_gateway
  | Otel_exporter_statsig
  | Otel_exporter_otlp_http of { endpoint : string }
  | Otel_exporter_otlp_grpc of { endpoint : string }

let otel_exporter_is_explicit_otlp = function
  | Otel_exporter_gateway | Otel_exporter_otlp_http _
  | Otel_exporter_otlp_grpc _ ->
      true
  | Otel_exporter_none | Otel_exporter_statsig -> false

type otel_headers_helper_targets = {
  logs : bool;
  traces : bool;
  metrics : bool;
}

let otel_targets_default = { logs = false; traces = false; metrics = false }

type otel_requirements_layer = {
  headers_helper : string option;
  headers_helper_refresh_interval_ms : int64 option; (* NonZeroU64 *)
  tool_result_present : bool;
  log_sse_deltas : bool option;
  log_user_prompt : bool option;
  log_agent_responses : bool option;
  log_guardian_assessments : bool option;
  environment : string option;
  exporter : otel_exporter_kind option;
  trace_exporter : otel_exporter_kind option;
  metrics_exporter : otel_exporter_kind option;
  span_attributes : (string * string) list option;
  resource_attributes : (string * string) list option;
  tracestate : (string * (string * string) list) list option;
}

let otel_requirements_layer_empty =
  {
    headers_helper = None;
    headers_helper_refresh_interval_ms = None;
    tool_result_present = false;
    log_sse_deltas = None;
    log_user_prompt = None;
    log_agent_responses = None;
    log_guardian_assessments = None;
    environment = None;
    exporter = None;
    trace_exporter = None;
    metrics_exporter = None;
    span_attributes = None;
    resource_attributes = None;
    tracestate = None;
  }

(* has_metadata: any non-empty attribute map, or a tracestate
   member with non-empty fields. *)
let otel_has_metadata layer =
  let non_empty = function Some (_ :: _) -> true | _ -> false in
  non_empty layer.resource_attributes
  || non_empty layer.span_attributes
  ||
  match layer.tracestate with
  | Some members -> List.exists (fun (_, fields) -> fields <> []) members
  | None -> false

let otel_requirements_is_empty layer =
  layer.headers_helper = None
  && layer.headers_helper_refresh_interval_ms = None
  && not layer.tool_result_present
  && layer.log_sse_deltas = None
  && layer.log_user_prompt = None
  && layer.log_agent_responses = None
  && layer.log_guardian_assessments = None
  && layer.environment = None
  && layer.exporter = None
  && layer.trace_exporter = None
  && layer.metrics_exporter = None
  && not (otel_has_metadata layer)

(* OtelHeadersHelperTargets::merge_layer: a policy cannot grant a
   helper access to another layer's collector.  For each signal,
   if the layer sets a helper or that signal's exporter, the
   grant is recomputed from THIS layer alone: helper present AND
   exporter is OtlpHttp with a non-empty endpoint (an empty HTTP
   endpoint falls back to the process environment in the OTLP
   SDK, so it never receives helper credentials).  Replacing
   either side of the binding revokes the previous grant; a layer
   setting neither leaves the grant untouched. *)
let otel_targets_merge_layer targets layer =
  let has_helper = layer.headers_helper <> None in
  let update target exporter =
    if has_helper || exporter <> None then
      has_helper
      &&
      match exporter with
      | Some (Otel_exporter_otlp_http { endpoint }) -> endpoint <> ""
      | _ -> false
    else target
  in
  {
    logs = update targets.logs layer.exporter;
    traces = update targets.traces layer.trace_exporter;
    metrics = update targets.metrics layer.metrics_exporter;
  }

(* headers_helper_targets: a managed helper serves its own
   layer's exporters (the merged grant); a user helper serves
   unmanaged exporters (signals with no managed exporter). *)
let otel_headers_helper_targets layer managed_targets =
  if layer.headers_helper <> None then managed_targets
  else
    {
      logs = layer.exporter = None;
      traces = layer.trace_exporter = None;
      metrics = layer.metrics_exporter = None;
    }

(* merge_otel_requirements: higher-priority fields replace,
   metadata maps merge key-wise, managed_helper_targets folds the
   layer in even when nothing else contributed (the target record
   is created if absent); returns whether the layer contributed
   any requirement field or metadata. *)
type otel_requirements_merged = {
  merged_layer : otel_requirements_layer;
  merged_managed_targets : otel_headers_helper_targets;
}

let merge_otel_metadata_maps target source =
  match source with
  | None | Some [] -> target
  | Some entries ->
      let base = Option.value target ~default:[] in
      Some
        (List.fold_left
           (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
           base entries)

let merge_otel_tracestate target source =
  match source with
  | None -> target
  | Some members ->
      let members = List.filter (fun (_, fields) -> fields <> []) members in
      if members = [] then target
      else
        let base = Option.value target ~default:[] in
        Some
          (List.fold_left
             (fun acc (member, fields) ->
               let existing =
                 Option.value (List.assoc_opt member acc) ~default:[]
               in
               let merged =
                 List.fold_left
                   (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
                   existing fields
               in
               (member, merged) :: List.remove_assoc member acc)
             base members)

let merge_otel_requirements merged_input higher =
  let contributed = ref false in
  let pick current next =
    match next with
    | Some _ ->
        contributed := true;
        next
    | None -> current
  in
  let base =
    match merged_input with
    | Some m -> m
    | None ->
        {
          merged_layer = otel_requirements_layer_empty;
          merged_managed_targets = otel_targets_default;
        }
  in
  let l = base.merged_layer and h = higher in
  let layer =
    {
      headers_helper = pick l.headers_helper h.headers_helper;
      headers_helper_refresh_interval_ms =
        pick l.headers_helper_refresh_interval_ms
          h.headers_helper_refresh_interval_ms;
      tool_result_present =
        (if h.tool_result_present then contributed := true;
         l.tool_result_present || h.tool_result_present);
      log_sse_deltas = pick l.log_sse_deltas h.log_sse_deltas;
      log_user_prompt = pick l.log_user_prompt h.log_user_prompt;
      log_agent_responses =
        pick l.log_agent_responses h.log_agent_responses;
      log_guardian_assessments =
        pick l.log_guardian_assessments h.log_guardian_assessments;
      environment = pick l.environment h.environment;
      exporter = pick l.exporter h.exporter;
      trace_exporter = pick l.trace_exporter h.trace_exporter;
      metrics_exporter = pick l.metrics_exporter h.metrics_exporter;
      span_attributes = l.span_attributes;
      resource_attributes = l.resource_attributes;
      tracestate = l.tracestate;
    }
  in
  let layer =
    if otel_has_metadata h then begin
      contributed := true;
      {
        layer with
        span_attributes =
          merge_otel_metadata_maps layer.span_attributes h.span_attributes;
        resource_attributes =
          merge_otel_metadata_maps layer.resource_attributes
            h.resource_attributes;
        tracestate = merge_otel_tracestate layer.tracestate h.tracestate;
      }
    end
    else layer
  in
  let merged =
    {
      merged_layer = layer;
      merged_managed_targets =
        otel_targets_merge_layer base.merged_managed_targets h;
    }
  in
  (* upstream creates the record only when a field/metadata
     contributed or it already existed -- but merge_layer still
     runs on it in that case; with no contribution and no prior
     record the result stays None *)
  let result =
    if merged_input = None && not !contributed then None else Some merged
  in
  (result, !contributed)

(* Decode one [otel] requirements table into the layer record
   (round 6): exporter spellings are the OtelExporterKind serde
   forms -- "none"/"gateway"/"statsig" strings or single-key
   { otlp-http = { endpoint, .. } } / { otlp-grpc = { .. } }
   tables.  Unknown exporter shapes decode to None here; strict
   validation lives in the requirements decoder. *)
let otel_exporter_of_toml value =
  let module T = Codex_toml in
  match value with
  | T.String "none" -> Some Otel_exporter_none
  | T.String "gateway" -> Some Otel_exporter_gateway
  | T.String "statsig" -> Some Otel_exporter_statsig
  | T.Table entries -> (
      let endpoint_of table =
        match T.get "endpoint" table with
        | Some (T.String endpoint) -> endpoint
        | _ -> ""
      in
      match entries with
      | [ ("otlp-http", table) ] ->
          Some (Otel_exporter_otlp_http { endpoint = endpoint_of table })
      | [ ("otlp-grpc", table) ] ->
          Some (Otel_exporter_otlp_grpc { endpoint = endpoint_of table })
      | _ -> None)
  | _ -> None

let otel_requirements_layer_of_toml otel =
  let module T = Codex_toml in
  let string_field key =
    match T.get key otel with Some (T.String s) -> Some s | _ -> None
  in
  let bool_field key =
    match T.get key otel with Some (T.Boolean b) -> Some b | _ -> None
  in
  let exporter_field key =
    Option.bind (T.get key otel) otel_exporter_of_toml
  in
  let string_map_field key =
    match T.get key otel with
    | Some (T.Table entries) ->
        Some
          (List.filter_map
             (fun (k, v) ->
               match v with T.String s -> Some (k, s) | _ -> None)
             entries)
    | _ -> None
  in
  {
    headers_helper = string_field "headers_helper";
    headers_helper_refresh_interval_ms =
      (match T.get "headers_helper_refresh_interval_ms" otel with
      | Some (T.Integer i) -> Some i
      | _ -> None);
    tool_result_present = T.get "tool_result" otel <> None;
    log_sse_deltas = bool_field "log_sse_deltas";
    log_user_prompt = bool_field "log_user_prompt";
    log_agent_responses = bool_field "log_agent_responses";
    log_guardian_assessments = bool_field "log_guardian_assessments";
    environment = string_field "environment";
    exporter = exporter_field "exporter";
    trace_exporter = exporter_field "trace_exporter";
    metrics_exporter = exporter_field "metrics_exporter";
    span_attributes = string_map_field "span_attributes";
    resource_attributes = string_map_field "resource_attributes";
    tracestate =
      (match T.get "tracestate" otel with
      | Some (T.Table members) ->
          Some
            (List.map
               (fun (member, fields) ->
                 ( member,
                   match fields with
                   | T.Table entries ->
                       List.filter_map
                         (fun (k, v) ->
                           match v with
                           | T.String s -> Some (k, s)
                           | _ -> None)
                         entries
                   | _ -> [] ))
               members)
      | _ -> None);
  }

(* Fold [otel] tables low-to-high through merge_otel_requirements,
   returning the merged layer and its managed helper targets. *)
let otel_compose_layers otel_tables =
  List.fold_left
    (fun merged otel ->
      fst (merge_otel_requirements merged (otel_requirements_layer_of_toml otel)))
    None otel_tables
