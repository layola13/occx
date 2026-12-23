(* Process-wide rustls crypto provider installation: the
   utils/rustls-provider crate body, which earlier config
   rounds only met through custom-CA and TLS client facts.

   Upstream correspondence (baseline 52baeae):
   - utils/rustls-provider/src/lib.rs (39 lines):
     ensure_rustls_crypto_provider over a std::sync::Once,
     installing the aws-lc-rs default provider and asserting
     ECDSA P-521/SHA-512 verification support.
   - tests/provider.rs and tests/preinstalled.rs: the two
     process-global arms (fresh install, preinstalled
     provider preserved) pinned as decision checks in the
     scan module.

   The rustls global itself is injected as facts; the Once
   semantics, install/preserve decision, panic and assert
   wordings below are the transcribed body.  Nothing here
   installs a real provider (transcription only).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): signature-scheme vocabulary
   follows Codex_config_tls_crypto.  ococ has no rustls
   provider installation body; that is new, transcribed
   from upstream.  照抄登记: required scheme name and the
   panic/assert wordings live in code only. *)

let rustls_provider_coverage =
  [ ("ensure_rustls_crypto_provider",
     "Once-guarded aws-lc-rs default installation");
    ("preinstalled arm",
     "install error preserves the host provider, no assert");
    ("installed arm",
     "default must exist and support the required scheme");
    ("provider_supports_required_signature_scheme",
     "supported_schemes membership check") ]

(* rustls::SignatureScheme::ECDSA_NISTP521_SHA512, the scheme
   some enterprise TLS proxies require and ring lacks. *)
let required_signature_scheme = "ECDSA_NISTP521_SHA512"

let required_signature_scheme_debug = required_signature_scheme

type crypto_provider = {
  provider_name : string;
  provider_supported_schemes : string list;
}

let aws_lc_rs_default_provider =
  { provider_name = "aws-lc-rs";
    provider_supported_schemes =
      [ "ECDSA_NISTP256_SHA256"; "ECDSA_NISTP384_SHA384";
        required_signature_scheme; "ED25519";
        "RSA_PSS_SHA256"; "RSA_PSS_SHA384"; "RSA_PSS_SHA512";
        "RSA_PKCS1_SHA256"; "RSA_PKCS1_SHA384";
        "RSA_PKCS1_SHA512" ] }

let provider_supports_required_signature_scheme provider =
  List.mem required_signature_scheme
    provider.provider_supported_schemes

(* The injected rustls process global. *)
type rustls_global = {
  mutable global_default_provider : crypto_provider option;
}

let rustls_global_new () = { global_default_provider = None }

(* CryptoProvider::install_default: installs only when no
   default exists; an existing default is an error and is
   preserved untouched. *)
let install_default global provider =
  match global.global_default_provider with
  | Some _ -> Error provider
  | None ->
      global.global_default_provider <- Some provider;
      Ok ()

let get_default global = global.global_default_provider

(* std::sync::Once: the closure runs at most once; a panic
   inside poisons the Once and later call_once calls panic
   without re-running. *)
type once_state =
  | Once_not_started
  | Once_completed
  | Once_poisoned

type rustls_provider_init = { mutable init_once : once_state }

let rustls_provider_init_new () = { init_once = Once_not_started }

exception Rustls_provider_panic of string

let installed_provider_missing_panic =
  "aws-lc-rs rustls crypto provider should be installed"

let required_scheme_assert_message =
  "installed rustls crypto provider must support "
  ^ required_signature_scheme_debug

(* Ensures a process-wide rustls crypto provider is
   installed.  rustls cannot auto-select a provider when
   both ring and aws-lc-rs features are enabled in the
   dependency graph.  aws-lc-rs supports a broader WebPKI
   signature set than ring, including ECDSA P-521/SHA-512
   certs used by some enterprise TLS proxies.

   Guard order verbatim: inside the Once, install the
   aws-lc-rs default; on error return immediately,
   preserving the previous best-effort behavior for embedded
   hosts that install a process-global provider first (no
   scheme assert on that arm).  On success the default must
   be readable (panic otherwise) and must support the
   required scheme (assert otherwise). *)
let ensure_rustls_crypto_provider init global =
  match init.init_once with
  | Once_completed -> ()
  | Once_poisoned ->
      raise (Rustls_provider_panic "Once instance has previously been poisoned")
  | Once_not_started -> (
      try
        (match install_default global aws_lc_rs_default_provider with
         | Error _ -> ()
         | Ok () -> (
             match get_default global with
             | None ->
                 raise
                   (Rustls_provider_panic
                      installed_provider_missing_panic)
             | Some provider ->
                 if
                   not
                     (provider_supports_required_signature_scheme
                        provider)
                 then
                   raise
                     (Rustls_provider_panic
                        required_scheme_assert_message)));
        init.init_once <- Once_completed
      with Rustls_provider_panic _ as panic ->
        init.init_once <- Once_poisoned;
        raise panic)

let rustls_provider_remaining_long_tail =
  [ "real rustls/aws-lc-rs provider registration and \
     WebPkiSupportedAlgorithms contents (crate golden)";
    "Once poisoning panic wording from std (crate golden)" ]
