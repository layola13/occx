(* Completeness deepening round 2 (2026-12-24): root-supply and
   TLS shallow surface, semantic 1:1 at baseline 52baeae.

   Root supply: the provider side of differential #8/#153 was a
   one-call record (codex_exec_root_supply) carrying only the
   service-tier and synthetic-model warnings.  Upstream emits
   three more decision clusters the root renderer needs verbatim
   and that no provider module transcribed: the code-mode
   warnings of session/turn_context.rs maybe_emit_model_warnings_
   for_turn (synthetic metadata, code-mode-host unavailable once,
   unsupported code mode), the service-tier normalization and
   gating of core config mod.rs + features service_tier_enabled
   + openai_models supports/service_tier_for_request, and the
   Bedrock advertised-tier arm of amazon_bedrock/catalog.rs
   normalize_bundled_bedrock_catalog.  Those bodies are here as
   typed functions; root still only renders.

   TLS: differential #28/#53 residual is the OpenSSL-vs-rustls
   ClientHello fingerprint (environment-bound, unchanged), but
   the decision surface around it was still generic-engine
   shallow: http-client custom_ca.rs (env precedence, PEM
   normalization incl. TRUSTED CERTIFICATE DER trimming, CRL
   handling, the six BuildCustomCaTransportError shapes and
   their io::Error kinds), client_tls.rs (explicit root /
   client identity, windows_proxy_tls), client_builder.rs TLS
   arms (transport-default vs rustls vs macOS platform verifier,
   identity forcing rustls + https_only, explicit root replacing
   built-in roots, legacy custom-CA fallback), tls_backend_
   fallback.rs (destination cache with per-route clients and
   eviction, retryable-negotiation source-chain scan incl. the
   Schannel raw OS error), native_roots.rs (PlatformTrust
   domains, in-flight load coalescing, fresh-read env rule) and
   windows_tls.rs (platform verifier vs custom-CA precedence).
   Effectful registration (reqwest/rustls) stays with the
   transcribed wiring modules; every decision those calls depend
   on is computed here, with registration itself injected so the
   error-index semantics are executable.

   Copy complete first; literals and error wording verbatim.
   Embedded constants live only in this code. *)

module J = Codex_json

(* ---------- small string helpers (copy-style) ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0

let replace_all s ~from ~into =
  let n = String.length s and m = String.length from in
  if m = 0 then s
  else
    let buf = Buffer.create n in
    let rec go i =
      if i >= n then ()
      else if i + m <= n && String.sub s i m = from then begin
        Buffer.add_string buf into;
        go (i + m)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

let split_lines s =
  let parts = String.split_on_char '\n' s in
  let parts =
    match List.rev parts with "" :: rest -> List.rev rest | _ -> parts
  in
  List.map
    (fun line ->
      let len = String.length line in
      if len > 0 && line.[len - 1] = '\r' then String.sub line 0 (len - 1)
      else line)
    parts

let trim_ascii s =
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let n = String.length s in
  let rec first i = if i < n && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last n in
  if b <= a then "" else String.sub s a (b - a)

(* ================================================================= *)
(* Root supply: service tier (config mod.rs, features, openai_models) *)
(* ================================================================= *)

(* protocol config_types.rs SERVICE_TIER_DEFAULT_REQUEST_VALUE:
   explicit standard routing sentinel, not a catalog tier id. *)
let service_tier_default_request_value = "default"

type service_tier_kind = Service_tier_fast | Service_tier_flex

(* ServiceTier::request_value *)
let service_tier_request_value = function
  | Service_tier_fast -> "priority"
  | Service_tier_flex -> "flex"

(* ServiceTier::from_request_value *)
let service_tier_from_request_value = function
  | "fast" | "priority" -> Some Service_tier_fast
  | "flex" -> Some Service_tier_flex
  | _ -> None

(* features lib.rs service_tier_enabled: flex always, ultrafast
   behind UltrafastMode, everything else behind FastMode. *)
let service_tier_enabled ~fast_mode ~ultrafast_mode service_tier =
  match service_tier with
  | "flex" -> true
  | "ultrafast" -> ultrafast_mode
  | _ -> fast_mode

(* core config mod.rs: the override is tri-state
   (Option<Option<String>>): absent inherits cfg.service_tier,
   Some None pins the default sentinel, Some (Some tier) sets it.
   The selected value is then normalized: fast/priority collapse
   to "priority" only when FastMode is on (else dropped), flex
   passes, ultrafast passes only when UltrafastMode is on, any
   other spelling passes verbatim. *)
type service_tier_override =
  | Inherit_configured_tier
  | Clear_to_default_tier
  | Set_service_tier of string

let normalize_configured_service_tier ~fast_mode ~ultrafast_mode
    ~configured override =
  let selected =
    match override with
    | Set_service_tier tier -> Some tier
    | Clear_to_default_tier -> Some service_tier_default_request_value
    | Inherit_configured_tier -> configured
  in
  match selected with
  | None -> None
  | Some tier -> (
      match service_tier_from_request_value tier with
      | Some Service_tier_fast ->
          if fast_mode then Some (service_tier_request_value Service_tier_fast)
          else None
      | Some Service_tier_flex ->
          Some (service_tier_request_value Service_tier_flex)
      | None when tier = "ultrafast" ->
          if ultrafast_mode then Some tier else None
      | None -> Some tier)

(* openai_models supports_service_tier: flex is an API request
   option even when the catalog does not advertise it. *)
let supports_service_tier ~advertised_tier_ids service_tier =
  service_tier = service_tier_request_value Service_tier_flex
  || List.mem service_tier advertised_tier_ids

(* openai_models service_tier_for_request *)
let service_tier_for_request ~advertised_tier_ids = function
  | Some tier
    when tier <> service_tier_default_request_value
         && supports_service_tier ~advertised_tier_ids tier ->
      Some tier
  | _ -> None

(* session/mod.rs unsupported_service_tier_warning: the initial
   warning sent at session init.  [configured] is the already
   normalized config.service_tier; the feature gate is applied
   again here upstream, so a tier normalized in under one gate
   state still warns only while enabled. *)
let unsupported_service_tier_warning ~fast_mode ~ultrafast_mode ~configured
    ~model ~advertised_tier_ids =
  match configured with
  | Some tier
    when service_tier_enabled ~fast_mode ~ultrafast_mode tier
         && tier <> service_tier_default_request_value
         && not (supports_service_tier ~advertised_tier_ids tier) ->
      Some
        (Printf.sprintf
           "Configured service tier `%s` is not advertised as supported \
            for model `%s` and will be omitted from requests."
           tier model)
  | _ -> None

(* ================================================================= *)
(* Root supply: Bedrock advertised-tier arm                          *)
(* (model-provider amazon_bedrock/catalog.rs)                        *)
(* ================================================================= *)

type bedrock_endpoint = Bedrock_mantle | Bedrock_runtime

type bedrock_catalog_model_tiers = {
  slug : string;
  additional_speed_tiers : string list;
  service_tiers : (string * string * string) list;
  (* (id, name, description) *)
  default_service_tier : string option;
}

(* normalize_bundled_bedrock_catalog tier arm: bundled defaults
   must not inherit OpenAI-only tiers or opt into a premium
   tier; only the endpoint/slug pairs upstream enumerates gain
   the advertised ultrafast tier, and default_service_tier is
   always cleared.  The remaining catalog normalization
   (persistent effort, modalities) is
   codex_provider_shallow_semantics.normalize_bedrock_catalog. *)
let bedrock_ultrafast_advertised endpoint slug =
  match endpoint with
  | Bedrock_mantle ->
      List.mem slug
        [ "openai.gpt-6-astra"; "openai.gpt-6.1-sol"; "openai.gpt-6.2-astra" ]
  | Bedrock_runtime ->
      List.mem slug
        [
          "global.openai.gpt-6-astra";
          "us.openai.gpt-6-astra";
          "global.openai.gpt-6.1-sol";
          "us.openai.gpt-6.1-sol";
          "global.openai.gpt-6.2-astra";
          "us.openai.gpt-6.2-astra";
        ]

let normalize_bundled_bedrock_model_tiers endpoint model =
  {
    model with
    additional_speed_tiers = [];
    service_tiers =
      (if bedrock_ultrafast_advertised endpoint model.slug then
         [ ("ultrafast", "Ultrafast", "The fastest available responses for latency-sensitive work.") ]
       else []);
    default_service_tier = None;
  }

(* The advertised ids a Bedrock model contributes to
   supports_service_tier after bundled normalization: this is
   the arm codex_responses.resolved_service_tier registered as
   root supply, resolved provider-side. *)
let bedrock_advertised_tier_ids endpoint slug =
  (normalize_bundled_bedrock_model_tiers endpoint
     {
       slug;
       additional_speed_tiers = [];
       service_tiers = [];
       default_service_tier = None;
     })
    .service_tiers
  |> List.map (fun (id, _, _) -> id)

(* ================================================================= *)
(* Root supply: code-mode warnings                                   *)
(* (tools/mod.rs, tools/code_mode/mod.rs,                            *)
(*  session/code_mode_warning.rs, session/turn_context.rs)           *)
(* ================================================================= *)

type tool_mode = Codex_models.tool_mode =
  | Direct
  | Code_mode
  | Code_mode_only

(* tools/mod.rs requested_tool_mode: the model's advertised
   tool_mode wins; otherwise CodeModeOnly, then CodeMode, then
   Direct by feature. *)
let requested_tool_mode ~model_tool_mode ~code_mode_only ~code_mode =
  match model_tool_mode with
  | Some mode -> mode
  | None ->
      if code_mode_only then Code_mode_only
      else if code_mode then Code_mode
      else Direct

(* tools/mod.rs effective_tool_mode: unavailable code mode
   degrades CodeMode (not CodeModeOnly) to Direct unless the
   in-process fallback is disabled. *)
let effective_tool_mode ~code_mode_available ~disable_in_process_fallback
    ~model_tool_mode ~code_mode_only ~code_mode =
  let requested =
    requested_tool_mode ~model_tool_mode ~code_mode_only ~code_mode
  in
  if
    (not code_mode_available) && requested = Code_mode
    && not disable_in_process_fallback
  then Direct
  else requested

(* tools/code_mode/mod.rs CodeModeService availability +
   take_unavailable_warning: the warning is taken at most once
   (atomic swap), and only when availability is an error.  The
   behavior clause follows the effective tool mode. *)
type code_mode_service = {
  availability : (unit, string) result;
  mutable unavailable_warning_emitted : bool;
}

let code_mode_service_create availability =
  { availability; unavailable_warning_emitted = false }

let code_mode_is_available service =
  match service.availability with Ok () -> true | Error _ -> false

let take_unavailable_warning service tool_mode =
  match service.availability with
  | Ok () -> None
  | Error error ->
      let behavior =
        match tool_mode with
        | Direct -> "Falling back to direct tools"
        | Code_mode | Code_mode_only -> "Code mode will fail closed"
      in
      if service.unavailable_warning_emitted then None
      else begin
        service.unavailable_warning_emitted <- true;
        Some
          (Printf.sprintf
             "Code Mode is unavailable because %s. %s; enable \
              `features.code_mode_host` and install `codex-code-mode-host`."
             error behavior)
      end

(* session/code_mode_warning.rs unsupported_code_mode_warning:
   silent when code mode is off, when the model advertises a
   tool_mode, or for synthetic-origin metadata. *)
let unsupported_code_mode_warning ~model ~model_tool_mode ~synthetic_origin
    ~code_mode ~code_mode_only =
  let code_mode_enabled = code_mode || code_mode_only in
  if
    (not code_mode_enabled) || model_tool_mode <> None || synthetic_origin
  then None
  else
    Some
      (Printf.sprintf
         "Code Mode is enabled in configuration, but model `%s` does not \
          advertise Code Mode support. This may degrade model \
          performance. Disable `features.code_mode` and \
          `features.code_mode_only`, or select a model whose metadata \
          enables Code Mode."
         model)

(* session/turn_context.rs maybe_emit_model_warnings_for_turn,
   in emission order: synthetic-metadata warning, then the
   code-mode-host unavailable warning (only when code mode is
   unavailable and was requested), then unsupported code mode.
   The unavailable warning is taken from [service], so a second
   turn does not repeat it. *)
let model_warnings_for_turn ~model ~synthetic_origin ~model_tool_mode
    ~code_mode ~code_mode_only ~code_mode_available
    ~disable_in_process_fallback ~service =
  let warnings = ref [] in
  let emit = function Some message -> warnings := !warnings @ [ message ] | None -> () in
  if synthetic_origin then
    emit
      (Some
         (Printf.sprintf
            "Model metadata for `%s` not found. Defaulting to fallback \
             metadata; this can degrade performance and cause issues."
            model));
  let requested =
    requested_tool_mode ~model_tool_mode ~code_mode_only ~code_mode
  in
  if
    (not code_mode_available)
    && (requested = Code_mode || requested = Code_mode_only)
  then
    emit
      (take_unavailable_warning service
         (effective_tool_mode ~code_mode_available
            ~disable_in_process_fallback ~model_tool_mode ~code_mode_only
            ~code_mode));
  emit
    (unsupported_code_mode_warning ~model ~model_tool_mode ~synthetic_origin
       ~code_mode ~code_mode_only);
  !warnings

(* Full root warning sequence for one exec turn: the initial
   service-tier warning (session init, INITIAL_SUBMIT_ID) ahead
   of the per-turn model warnings -- the oracle item_0/item_1
   order codex_exec_root_supply renders, now with the code-mode
   warnings in their upstream positions. *)
let root_warning_messages ~fast_mode ~ultrafast_mode ~configured_tier ~model
    ~advertised_tier_ids ~synthetic_origin ~model_tool_mode ~code_mode
    ~code_mode_only ~code_mode_available ~disable_in_process_fallback
    ~service =
  let initial =
    unsupported_service_tier_warning ~fast_mode ~ultrafast_mode
      ~configured:configured_tier ~model ~advertised_tier_ids
  in
  let turn =
    model_warnings_for_turn ~model ~synthetic_origin ~model_tool_mode
      ~code_mode ~code_mode_only ~code_mode_available
      ~disable_in_process_fallback ~service
  in
  (match initial with Some message -> [ message ] | None -> []) @ turn

(* ================================================================= *)
(* TLS: custom_ca.rs                                                 *)
(* ================================================================= *)

let codex_ca_cert_env = "CODEX_CA_CERTIFICATE"
let ssl_cert_file_env = "SSL_CERT_FILE"
let ssl_cert_dir_env = "SSL_CERT_DIR"

let ca_cert_hint =
  "If you set CODEX_CA_CERTIFICATE or SSL_CERT_FILE, ensure it points to \
   a PEM file containing one or more CERTIFICATE blocks, or unset it to \
   use system roots."

(* EnvSource::non_empty_path: empty is unset, no trimming. *)
let non_empty_path getenv key =
  match getenv key with Some value when value <> "" -> Some value | _ -> None

type configured_ca_bundle = { source_env : string; path : string }

(* EnvSource::configured_ca_bundle: CODEX_CA_CERTIFICATE wins
   over SSL_CERT_FILE; the winning variable name rides along
   for logging and error wording. *)
let configured_ca_bundle getenv =
  match non_empty_path getenv codex_ca_cert_env with
  | Some path -> Some { source_env = codex_ca_cert_env; path }
  | None -> (
      match non_empty_path getenv ssl_cert_file_env with
      | Some path -> Some { source_env = ssl_cert_file_env; path }
      | None -> None)

(* has_custom_trust: Codex ignores empty CODEX_CA_CERTIFICATE,
   but the native root loaders consult both SSL variables by
   mere presence, so their checks are presence-only. *)
let has_custom_trust getenv =
  non_empty_path getenv codex_ca_cert_env <> None
  || getenv ssl_cert_file_env <> None
  || getenv ssl_cert_dir_env <> None

(* BuildCustomCaTransportError, variant for variant.  [source]
   carries the underlying error's Display text; ReadCaFile also
   carries its io kind because the io::Error conversion
   preserves it. *)
type build_custom_ca_transport_error =
  | Read_ca_file of {
      source_env : string;
      path : string;
      source : string;
      source_kind : string;
    }
  | Invalid_ca_file of { source_env : string; path : string; detail : string }
  | Register_certificate of {
      source_env : string;
      path : string;
      certificate_index : int;
      source : string;
    }
  | Build_client_with_custom_ca of {
      source_env : string;
      path : string;
      source : string;
    }
  | Build_client_with_system_roots of { source : string }
  | Register_rustls_certificate of {
      source_env : string;
      path : string;
      certificate_index : int;
      source : string;
    }

let build_custom_ca_transport_error_to_string = function
  | Read_ca_file { source_env; path; source; _ } ->
      Printf.sprintf "Failed to read CA certificate file %s selected by %s: %s. %s"
        path source_env source ca_cert_hint
  | Invalid_ca_file { source_env; path; detail } ->
      Printf.sprintf "Failed to load CA certificates from %s selected by %s: %s. %s"
        path source_env detail ca_cert_hint
  | Register_certificate { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to parse certificate #%d from %s selected by %s: %s. %s"
        certificate_index path source_env source ca_cert_hint
  | Build_client_with_custom_ca { source_env; path; source } ->
      Printf.sprintf "Failed to build HTTP client while using CA bundle from %s (%s): %s"
        source_env path source
  | Build_client_with_system_roots { source } ->
      Printf.sprintf "Failed to build HTTP client while using system root certificates: %s"
        source
  | Register_rustls_certificate { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to register certificate #%d from %s selected by %s in rustls root store: %s. %s"
        certificate_index path source_env source ca_cert_hint

(* From<BuildCustomCaTransportError> for io::Error kinds:
   ReadCaFile preserves the source kind, the parse/register
   shapes are InvalidData, the client-build shapes are Other. *)
let build_custom_ca_transport_error_io_kind = function
  | Read_ca_file { source_kind; _ } -> source_kind
  | Invalid_ca_file _ | Register_certificate _
  | Register_rustls_certificate _ ->
      "InvalidData"
  | Build_client_with_custom_ca _ | Build_client_with_system_roots _ -> "Other"

(* ---------- DER trimming (first_der_item / der_item_length) ---------- *)

(* Outer DER length only: short form in the second byte, long
   form counted by its low seven bits, indefinite (zero length
   octets) rejected, declared length past the input rejected.
   Overflow of the length accumulation is rejected the same
   way checked_mul/checked_add reject it upstream. *)
let der_item_length der =
  let n = String.length der in
  if n < 2 then None
  else
    let length_octet = Char.code der.[1] in
    if length_octet land 0x80 = 0 then
      let length = 2 + length_octet in
      if length <= n then Some length else None
    else
      let length_octets = length_octet land 0x7f in
      if length_octets = 0 then None
      else
        let length_start = 2 in
        let length_end = length_start + length_octets in
        if length_end > n then None
        else
          let rec accumulate i acc =
            if i >= length_end then Some acc
            else if acc > (max_int - 255) / 256 then None
            else accumulate (i + 1) ((acc * 256) + Char.code der.[i])
          in
          match accumulate length_start 0 with
          | None -> None
          | Some content_length ->
              if content_length > max_int - length_end then None
              else
                let length = length_end + content_length in
                if length <= n then Some length else None

let first_der_item der =
  match der_item_length der with
  | Some length -> Some (String.sub der 0 length)
  | None -> None

(* ---------- NormalizedPem ---------- *)

type normalized_pem = Standard_pem of string | Trusted_certificate_pem of string

(* NormalizedPem::from_pem_data: any TRUSTED CERTIFICATE
   mention (even in a comment) selects the trusted shape and
   rewrites both labels; the source_env/path only feed the
   upstream log line. *)
let normalized_pem_from_pem_data pem_data =
  if contains_sub pem_data "TRUSTED CERTIFICATE" then
    Trusted_certificate_pem
      (replace_all
         (replace_all pem_data ~from:"BEGIN TRUSTED CERTIFICATE"
            ~into:"BEGIN CERTIFICATE")
         ~from:"END TRUSTED CERTIFICATE" ~into:"END CERTIFICATE")
  else Standard_pem pem_data

let normalized_pem_contents = function
  | Standard_pem contents | Trusted_certificate_pem contents -> contents

let normalized_pem_is_trusted = function
  | Trusted_certificate_pem _ -> true
  | Standard_pem _ -> false

(* NormalizedPem::certificate_der: standard sections already
   hold exact DER; trusted sections trim trailing X509_AUX. *)
let normalized_pem_certificate_der normalized der =
  match normalized with
  | Standard_pem _ -> Some der
  | Trusted_certificate_pem _ -> first_der_item der

(* ---------- PEM section parsing ---------- *)

(* SectionKind as custom_ca consumes it: Certificate and Crl
   are acted on, every other recognized section is ignored,
   and a section the parser cannot decode fails the load
   before classification (the malformed-CRL limitation). *)
type pem_section_kind =
  | Pem_certificate
  | Pem_crl
  | Pem_private_key
  | Pem_other of string

let pem_section_kind_of_label = function
  | "CERTIFICATE" -> Pem_certificate
  | "X509 CRL" -> Pem_crl
  | "PRIVATE KEY" | "RSA PRIVATE KEY" | "EC PRIVATE KEY"
  | "OPENSSH PRIVATE KEY" | "ENCRYPTED PRIVATE KEY" ->
      Pem_private_key
  | label -> Pem_other label

let base64_decode_strict text =
  let value_of c =
    if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
    else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 26
    else if c >= '0' && c <= '9' then Char.code c - Char.code '0' + 52
    else if c = '+' then 62
    else if c = '/' then 63
    else -1
  in
  let cleaned =
    let buf = Buffer.create (String.length text) in
    String.iter
      (fun c ->
        if c <> ' ' && c <> '\t' && c <> '\n' && c <> '\r' then
          Buffer.add_char buf c)
      text;
    Buffer.contents buf
  in
  let n = String.length cleaned in
  if n mod 4 <> 0 then None
  else
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        let quad = String.sub cleaned i 4 in
        let pad =
          if quad.[3] = '=' then if quad.[2] = '=' then 2 else 1 else 0
        in
        if pad > 0 && i + 4 <> n then None
        else
          let values =
            List.map
              (fun c -> if c = '=' then 0 else value_of c)
              [ quad.[0]; quad.[1]; quad.[2]; quad.[3] ]
          in
          if List.exists (fun v -> v < 0) values then None
          else
            match values with
            | [ a; b; c; d ] ->
                Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
                if pad < 2 then
                  Buffer.add_char buf
                    (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
                if pad < 1 then
                  Buffer.add_char buf
                    (Char.chr (((c land 3) lsl 6) lor d));
                go (i + 4)
            | _ -> None
    in
    go 0

type pem_section = { kind : pem_section_kind; label : string; der : string }

(* Mixed-section iteration over the normalized text: leading
   comments and inter-section text are skipped, BEGIN/END
   labels must match, a header line (Key: Value) before the
   base64 body is skipped, and undecodable base64 or an
   unterminated section is a parse error for the whole load. *)
let pem_sections contents =
  let lines = split_lines contents in
  let begin_label line =
    let line = trim_ascii line in
    if starts_with "-----BEGIN " line
       && String.length line > 16
       && String.sub line (String.length line - 5) 5 = "-----"
    then
      Some (String.sub line 11 (String.length line - 16))
    else None
  in
  let rec collect label body = function
    | [] -> Error "unterminated PEM section"
    | line :: rest ->
        let trimmed = trim_ascii line in
        if trimmed = "-----END " ^ label ^ "-----" then
          match base64_decode_strict (String.concat "" (List.rev body)) with
          | Some der ->
              Ok
                ( { kind = pem_section_kind_of_label label; label; der },
                  rest )
          | None -> Error "invalid base64 in PEM section"
        else if starts_with "-----END " trimmed then
          Error "mismatched PEM section labels"
        else if body = [] && contains_sub trimmed ": " then
          collect label body rest
        else collect label (trimmed :: body) rest
  in
  let rec scan acc = function
    | [] -> Ok (List.rev acc)
    | line :: rest -> (
        match begin_label line with
        | None -> scan acc rest
        | Some label -> (
            match collect label [] rest with
            | Error _ as error -> error
            | Ok (section, rest) -> scan (section :: acc) rest))
  in
  scan [] lines

(* ConfiguredCaBundle::pem_parse_error / invalid_ca_file *)
let ca_pem_parse_error bundle detail =
  let detail =
    if detail = "no_items_found" then "no certificates found in PEM file"
    else "failed to parse PEM file: " ^ detail
  in
  Invalid_ca_file
    { source_env = bundle.source_env; path = bundle.path; detail }

type loaded_ca_certificates = {
  certificates : string list;
  ignored_crl_count : int;
}

(* ConfiguredCaBundle::parse_certificates over already-read
   bytes: certificate sections in file order (trusted sections
   DER-trimmed, trim failure is the verbatim invalid-file
   detail), well-formed CRLs ignored and counted (upstream
   logs once), other sections ignored, zero certificates is
   the NoItemsFound shape. *)
let parse_ca_certificates bundle pem_data =
  let normalized = normalized_pem_from_pem_data pem_data in
  match pem_sections (normalized_pem_contents normalized) with
  | Error detail -> Error (ca_pem_parse_error bundle detail)
  | Ok sections ->
      let rec go certificates crls = function
        | [] ->
            if certificates = [] then
              Error (ca_pem_parse_error bundle "no_items_found")
            else
              Ok
                {
                  certificates = List.rev certificates;
                  ignored_crl_count = crls;
                }
        | section :: rest -> (
            match section.kind with
            | Pem_certificate -> (
                match normalized_pem_certificate_der normalized section.der with
                | Some der -> go (der :: certificates) crls rest
                | None ->
                    Error
                      (Invalid_ca_file
                         {
                           source_env = bundle.source_env;
                           path = bundle.path;
                           detail =
                             "failed to extract certificate data from \
                              TRUSTED CERTIFICATE: invalid DER length";
                         }))
            | Pem_crl -> go certificates (crls + 1) rest
            | Pem_private_key | Pem_other _ -> go certificates crls rest)
      in
      go [] 0 sections

let io_kind_of_unix_error = function
  | Unix.ENOENT -> "NotFound"
  | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
  | Unix.EISDIR -> "IsADirectory"
  | Unix.ENOTDIR -> "NotADirectory"
  | _ -> "Other"

(* ConfiguredCaBundle::read_pem_data + load_certificates *)
let load_ca_certificates bundle =
  let read_result =
    try
      let ic = open_in_bin bundle.path in
      let data =
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      Ok data
    with
    | Unix.Unix_error (error, _, _) ->
        Error
          (Read_ca_file
             {
               source_env = bundle.source_env;
               path = bundle.path;
               source =
                 Printf.sprintf "%s (os error %d)" (Unix.error_message error)
                   (match error with Unix.ENOENT -> 2 | Unix.EACCES -> 13 | _ -> 1);
               source_kind = io_kind_of_unix_error error;
             })
    | Sys_error message ->
        Error
          (Read_ca_file
             {
               source_env = bundle.source_env;
               path = bundle.path;
               source = message;
               source_kind = "Other";
             })
  in
  match read_result with
  | Error _ as error -> error
  | Ok pem_data -> parse_ca_certificates bundle pem_data

(* build_rustls_root_store: native roots are the baseline, the
   configured bundle layers on top, registration failure is
   1-based indexed.  [register] is the rustls RootCertStore::add
   decision injected by the wiring layer. *)
type rustls_root_store_plan = {
  native_root_count : int;
  custom_certificates : string list;
}

let build_rustls_root_store_plan ~native_root_count ~register bundle =
  match bundle with
  | None -> Ok { native_root_count; custom_certificates = [] }
  | Some bundle -> (
      match load_ca_certificates bundle with
      | Error _ as error -> error
      | Ok loaded ->
          let rec go index = function
            | [] ->
                Ok
                  {
                    native_root_count;
                    custom_certificates = loaded.certificates;
                  }
            | der :: rest -> (
                match register der with
                | Ok () -> go (index + 1) rest
                | Error source ->
                    Error
                      (Register_rustls_certificate
                         {
                           source_env = bundle.source_env;
                           path = bundle.path;
                           certificate_index = index;
                           source;
                         }))
          in
          go 1 loaded.certificates)

(* maybe_build_rustls_client_config_with_custom_ca: no bundle
   is Ok None (websocket callers keep their default connector);
   build_rustls_client_config_with_custom_ca always builds. *)
let maybe_build_rustls_client_config_plan ~getenv ~native_root_count
    ~register () =
  match configured_ca_bundle getenv with
  | None -> Ok None
  | Some bundle -> (
      match
        build_rustls_root_store_plan ~native_root_count ~register (Some bundle)
      with
      | Ok plan -> Ok (Some plan)
      | Error _ as error -> error)

let build_rustls_client_config_plan ~getenv ~native_root_count ~register () =
  build_rustls_root_store_plan ~native_root_count ~register
    (configured_ca_bundle getenv)

(* build_reqwest_client_with_env decision: a configured bundle
   forces the rustls backend and registers each certificate
   (1-based RegisterCertificate on failure, then
   BuildClientWithCustomCa); no bundle builds on system roots
   (BuildClientWithSystemRoots).  [register] is
   reqwest::Certificate::from_der, [build] the final builder. *)
type reqwest_client_plan =
  | Reqwest_system_roots
  | Reqwest_custom_ca_rustls of configured_ca_bundle * string list

let build_reqwest_client_plan ~getenv ~register ~build () =
  match configured_ca_bundle getenv with
  | None -> (
      match build Reqwest_system_roots with
      | Ok () -> Ok Reqwest_system_roots
      | Error source -> Error (Build_client_with_system_roots { source }))
  | Some bundle -> (
      match load_ca_certificates bundle with
      | Error _ as error -> error
      | Ok loaded ->
          let rec go index = function
            | [] ->
                let plan =
                  Reqwest_custom_ca_rustls (bundle, loaded.certificates)
                in
                (match build plan with
                 | Ok () -> Ok plan
                 | Error source ->
                     Error
                       (Build_client_with_custom_ca
                          {
                            source_env = bundle.source_env;
                            path = bundle.path;
                            source;
                          }))
            | der :: rest -> (
                match register der with
                | Ok () -> go (index + 1) rest
                | Error source ->
                    Error
                      (Register_certificate
                         {
                           source_env = bundle.source_env;
                           path = bundle.path;
                           certificate_index = index;
                           source;
                         }))
          in
          go 1 loaded.certificates)

(* ================================================================= *)
(* TLS: client_tls.rs                                                *)
(* ================================================================= *)

(* HttpClientTlsConfig: explicit roots replace shared
   environment roots; a PEM identity requires HTTPS and
   rustls (enforced in the builder decision below).  The PEM
   bytes ride along because reqwest does not expose its TLS
   material to the Windows proxy connector. *)
type http_client_tls_config = {
  root_certificate_pem : string option;
  client_identity_pem : string option;
}

let http_client_tls_config_default =
  { root_certificate_pem = None; client_identity_pem = None }

(* with_root_certificate_pem / with_client_identity_pem:
   TlsMaterial::from_pem parses first and only then replaces,
   so a parse failure leaves the config untouched.  [parse] is
   reqwest::Certificate::from_pem / Identity::from_pem. *)
let with_root_certificate_pem config ~parse pem =
  match parse pem with
  | Ok () -> Ok { config with root_certificate_pem = Some pem }
  | Error _ as error -> error

let with_client_identity_pem config ~parse pem =
  match parse pem with
  | Ok () -> Ok { config with client_identity_pem = Some pem }
  | Error _ as error -> error

(* Debug for HttpClientTlsConfig: presence only, never bytes. *)
let http_client_tls_config_debug config =
  Printf.sprintf "HttpClientTlsConfig { explicit_root: %b, client_identity: %b }"
    (config.root_certificate_pem <> None)
    (config.client_identity_pem <> None)

(* windows_proxy_tls: Default when neither material is set;
   otherwise a custom config whose roots are the explicit PEM
   certificates alone, or the custom-CA root store when only
   an identity is set; the identity contributes its certificate
   chain and its LAST private key, missing key is InvalidData
   "missing private key". *)
type windows_proxy_tls_plan =
  | Windows_proxy_tls_default
  | Windows_proxy_tls_custom of {
      explicit_root_certificates : string list option;
      (* None = fall back to build_rustls_root_store_with_custom_ca *)
      client_certificates : string list;
      client_private_key : string option;
    }

let pem_certificates_of pem =
  match pem_sections pem with
  | Error _ as error -> error
  | Ok sections ->
      Ok
        (List.filter_map
           (fun section ->
             if section.kind = Pem_certificate then Some section.der else None)
           sections)

let pem_private_keys_of pem =
  match pem_sections pem with
  | Error _ as error -> error
  | Ok sections ->
      Ok
        (List.filter_map
           (fun section ->
             if section.kind = Pem_private_key then Some section.der else None)
           sections)

let windows_proxy_tls_plan config =
  match (config.root_certificate_pem, config.client_identity_pem) with
  | None, None -> Ok Windows_proxy_tls_default
  | root_pem, identity_pem ->
      let roots_result =
        match root_pem with
        | None -> Ok None
        | Some pem -> (
            match pem_certificates_of pem with
            | Ok certificates -> Ok (Some certificates)
            | Error _ as error -> error)
      in
      (match roots_result with
       | Error _ as error -> error
       | Ok explicit_root_certificates -> (
           match identity_pem with
           | None ->
               Ok
                 (Windows_proxy_tls_custom
                    {
                      explicit_root_certificates;
                      client_certificates = [];
                      client_private_key = None;
                    })
           | Some pem -> (
               match (pem_certificates_of pem, pem_private_keys_of pem) with
               | Error detail, _ | _, Error detail -> Error detail
               | Ok client_certificates, Ok keys -> (
                   match List.rev keys with
                   | [] -> Error "missing private key"
                   | key :: _ ->
                       Ok
                         (Windows_proxy_tls_custom
                            {
                              explicit_root_certificates;
                              client_certificates;
                              client_private_key = Some key;
                            })))))

(* ================================================================= *)
(* TLS: client_builder.rs arms                                       *)
(* ================================================================= *)

type tls_backend =
  | Tls_transport_default
  | Tls_rustls
  | Tls_macos_rustls
(* MacosRustls carries the platform-verifier ClientConfig *)

type http_client_builder_tls = {
  tls_backend : tls_backend;
  tls : http_client_tls_config;
  http2_prior_knowledge : bool;
}

let http_client_builder_tls_default =
  {
    tls_backend = Tls_transport_default;
    tls = http_client_tls_config_default;
    http2_prior_knowledge = false;
  }

(* with_rustls_tls *)
let with_rustls_tls builder = { builder with tls_backend = Tls_rustls }

(* http2_prior_knowledge: native TLS may lack ALPN support, so
   HTTPS HTTP/2 forces rustls as a side effect. *)
let http2_prior_knowledge builder =
  { builder with tls_backend = Tls_rustls; http2_prior_knowledge = true }

(* build_with_tls: strict pooled client, explicit TLS replaces
   any builder TLS, route-aware pool WITH tls backend fallback. *)
type pooled_client_plan = {
  pooled_tls : http_client_tls_config;
  tls_backend_fallback : bool;
  alpn_protocols : string list;
}

let build_with_tls_plan tls =
  { pooled_tls = tls; tls_backend_fallback = true; alpn_protocols = [] }

(* build_with_macos_rustls: TLS 1.3 with Keychain validation,
   ALPN h2 then http/1.1, and NO fallback retry -- already on
   rustls, a fallback would replace the platform verifier.
   Configured CA bundles still take precedence when the shared
   client resolves the route. *)
let build_with_macos_rustls_plan () =
  {
    pooled_tls = http_client_tls_config_default;
    tls_backend_fallback = false;
    alpn_protocols = [ "h2"; "http/1.1" ];
  }

(* base_reqwest_builder TLS match, arm for arm:
   - MacosRustls: preconfigured platform-verifier config;
   - TransportDefault with no client identity: untouched
     (native TLS);
   - Rustls, or TransportDefault WITH an identity: rustls.
   Then explicit root disables built-in roots and adds the
   certificate; identity installs and pins https_only. *)
type reqwest_tls_decision = {
  use_preconfigured_tls : bool;
  use_rustls_tls : bool;
  tls_built_in_root_certs : bool;
  add_root_certificate : bool;
  install_identity : bool;
  https_only : bool;
}

let reqwest_tls_decision builder =
  let use_preconfigured_tls, use_rustls_tls =
    match builder.tls_backend with
    | Tls_macos_rustls -> (true, false)
    | Tls_transport_default when builder.tls.client_identity_pem = None ->
        (false, false)
    | Tls_rustls | Tls_transport_default -> (false, true)
  in
  let explicit_root = builder.tls.root_certificate_pem <> None in
  let identity = builder.tls.client_identity_pem <> None in
  {
    use_preconfigured_tls;
    use_rustls_tls;
    tls_built_in_root_certs = not explicit_root;
    add_root_certificate = explicit_root;
    install_identity = identity;
    https_only = identity;
  }

(* build_for_resolved_route: explicit roots bypass the
   custom-CA route builder entirely (configure + build, errors
   are ExplicitTls); otherwise the custom-CA route path. *)
type resolved_route_tls_path =
  | Explicit_tls_route
  | Custom_ca_route

let resolved_route_tls_path builder =
  if builder.tls.root_certificate_pem <> None then Explicit_tls_route
  else Custom_ca_route

type proxy_routing = Proxy_transport_default | Proxy_direct

(* build_with_custom_ca_fallback_using: success passes through;
   failure sets the reuse-key fallback flag, emits the
   codex.http_client.custom_ca_fallback warn event, retries on
   system roots, and a fallback build failure degrades to a
   plain reqwest::Client::new. *)
type custom_ca_fallback_outcome =
  | Custom_ca_client
  | System_roots_fallback_client
  | Plain_client_fallback

let custom_ca_fallback_event_name = "codex.http_client.custom_ca_fallback"

let custom_ca_fallback_message =
  "HTTP client fell back to system root certificates"

let build_with_custom_ca_fallback_outcome ~build_custom_ca ~build_fallback =
  match build_custom_ca () with
  | Ok () -> (Custom_ca_client, false)
  | Error _error -> (
      (* reuse_key.fallback.set(()) when a reuse key is present;
         the boolean reports that the flag was set. *)
      match build_fallback () with
      | Ok () -> (System_roots_fallback_client, true)
      | Error _fallback_error -> (Plain_client_fallback, true))

(* ================================================================= *)
(* TLS: tls_backend_fallback.rs                                      *)
(* ================================================================= *)

let max_cached_rustls_destinations = 16

(* Schannel maps TLS alert 70 (protocol_version) to
   SEC_E_UNSUPPORTED_FUNCTION, as a signed i32. *)
let schannel_protocol_version_error = -2146893054

type destination_route = { host : string; port : int; route : string }

(* DestinationRoute::new: HTTPS only, host lowercased, port
   is the explicit port or the scheme default. *)
let destination_route_new ~url ~route =
  match Codex_http_client.parse_url url with
  | Some parsed when parsed.Codex_http_client.scheme = "https" -> (
      match parsed.Codex_http_client.host with
      | Some host ->
          Some
            {
              host = String.lowercase_ascii host;
              port = Option.value parsed.Codex_http_client.port ~default:443;
              route;
            }
      | None -> None)
  | _ -> None

(* RustlsClientCache: destinations that require rustls plus one
   client per outbound route.  remember() is a no-op for an
   unparseable/non-HTTPS destination or a known destination;
   at capacity it evicts one destination (upstream: arbitrary
   HashSet order; here the oldest, the deterministic reading)
   and drops that route's client only when no remaining
   destination uses the route; the route client is or_insert,
   so the first client for a route sticks. *)
type rustls_client_cache = {
  mutable destinations : destination_route list;
  mutable clients : (string * string) list;
}

let rustls_client_cache_create () = { destinations = []; clients = [] }

let rustls_cache_requires_rustls cache ~url ~route =
  match destination_route_new ~url ~route with
  | Some destination -> List.mem destination cache.destinations
  | None -> false

let rustls_cache_client_for_route cache ~route =
  List.assoc_opt route cache.clients

let rustls_cache_remember cache ~url ~route ~client =
  match destination_route_new ~url ~route with
  | None -> ()
  | Some destination ->
      if List.mem destination cache.destinations then ()
      else begin
        (if
           List.length cache.destinations >= max_cached_rustls_destinations
         then
           match cache.destinations with
           | evicted :: rest ->
               cache.destinations <- rest;
               if
                 not
                   (List.exists
                      (fun remaining -> remaining.route = evicted.route)
                      rest)
               then
                 cache.clients <-
                   List.filter
                     (fun (client_route, _) -> client_route <> evicted.route)
                     cache.clients
           | [] -> ());
        if not (List.mem_assoc route cache.clients) then
          cache.clients <- cache.clients @ [ (route, client) ];
        cache.destinations <- cache.destinations @ [ destination ]
      end

(* has_retryable_tls_error over the error source chain, in
   chain order: a certificate-validation marker anywhere
   returns false immediately; a recognized protocol-version
   negotiation failure (macOS Secure Transport wording, Linux
   OpenSSL wording, Schannel raw/formatted OS error) anywhere
   in the chain makes it retryable. *)
type tls_error_source = { message : string; raw_os_error : int option }

let tls_certificate_error_markers =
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

let has_retryable_tls_error sources =
  let rec go recognized = function
    | [] -> recognized
    | source :: rest ->
        let message = String.lowercase_ascii source.message in
        if
          List.exists (contains_sub message) tls_certificate_error_markers
        then false
        else
          let recognized_here =
            contains_sub message "bad protocol version"
            || contains_sub message "tlsv1 alert protocol version"
            || source.raw_os_error = Some schannel_protocol_version_error
            || contains_sub message "(os error -2146893054)"
            || contains_sub message "0x80090302"
          in
          go (recognized || recognized_here) rest
  in
  go false sources

(* should_retry_with_rustls: connect errors only, never
   timeouts, and a recognized negotiation failure in the
   source chain. *)
let should_retry_with_rustls ~is_connect ~is_timeout ~sources =
  is_connect && (not is_timeout) && has_retryable_tls_error sources

(* ================================================================= *)
(* TLS: native_roots.rs + windows_tls.rs                             *)
(* ================================================================= *)

(* PlatformTrust: serialized macOS trust settings, each domain
   compared separately on reuse.  SecTrustSettingsDomain
   values from Security.framework. *)
type platform_trust = {
  user_trust : string;
  admin_trust : string;
  system_trust : string;
}

let trust_settings_domain_user = 0
let trust_settings_domain_admin = 1
let trust_settings_domain_system = 2

let platform_trust_equal a b =
  a.user_trust = b.user_trust && a.admin_trust = b.admin_trust
  && a.system_trust = b.system_trust

(* trust_settings status mapping: 0 with data is the settings,
   -25263 (errSecNoTrustSettings) is empty settings, anything
   else (including 0 without data) is None, which makes the
   whole platform_trust() None. *)
let trust_settings_of_status ~status ~data =
  match (status, data) with
  | 0, Some bytes -> Some bytes
  | -25263, _ -> Some ""
  | _ -> None

let platform_trust_of_statuses ~user ~admin ~system =
  match (user, admin, system) with
  | Some user_trust, Some admin_trust, Some system_trust ->
      Some { user_trust; admin_trust; system_trust }
  | _ -> None

(* NativeRootsLoader: overlapping reads coalesce onto one
   in-flight load; later callers always reload.  SSL_CERT_FILE
   / SSL_CERT_DIR presence (even empty) bypasses coalescing
   entirely because rustls-native-certs treats them as
   overrides and fresh file reads must be preserved. *)
let native_roots_fresh_read getenv =
  getenv ssl_cert_file_env <> None || getenv ssl_cert_dir_env <> None

type native_roots_load_decision =
  | Fresh_native_roots_read
  | Coalesce_in_flight_load of int
  | Start_native_roots_load of int

type native_roots_loader = {
  mutable in_flight : (int * string list option) option;
  mutable next_load_id : int;
}

let native_roots_loader_create () = { in_flight = None; next_load_id = 0 }

let native_roots_begin_load loader ~getenv =
  if native_roots_fresh_read getenv then Fresh_native_roots_read
  else
    match loader.in_flight with
    | Some (id, None) -> Coalesce_in_flight_load id
    | _ ->
        let id = loader.next_load_id in
        loader.next_load_id <- id + 1;
        loader.in_flight <- Some (id, None);
        Start_native_roots_load id

let native_roots_complete_load loader ~id ~roots =
  match loader.in_flight with
  | Some (in_flight_id, None) when in_flight_id = id ->
      loader.in_flight <- Some (id, Some roots)
  | _ -> ()

(* load_roots: native certs that parse are added, errors only
   warn with their count. *)
type native_roots_result = {
  parsable_root_count : int;
  native_root_error_count : int;
  warning : string option;
}

let load_native_roots_result ~certificates ~errors ~parsable =
  {
    parsable_root_count = parsable certificates;
    native_root_error_count = List.length errors;
    warning =
      (if errors = [] then None
       else
         Some "encountered errors while loading native root certificates");
  }

(* windows_tls.rs build_windows_platform_tls_config: Windows
   trust policy with on-demand root retrieval, but it does NOT
   load custom CA settings -- callers must retain the custom-CA
   path whenever a bundle (or any custom trust) is configured. *)
type windows_tls_path =
  | Windows_platform_verifier
  | Windows_custom_ca_path

let windows_tls_path getenv =
  if has_custom_trust getenv then Windows_custom_ca_path
  else Windows_platform_verifier

(* ================================================================= *)
(* Registry + JSON adapters for the registered surface functions     *)
(* ================================================================= *)

let codex_provider_root_tls_semantics_registry =
  [
    ("core", "core/src/session/mod.rs", "unsupported_service_tier_warning");
    ("core", "core/src/session/turn_context.rs", "maybe_emit_model_warnings_for_turn");
    ("core", "core/src/session/code_mode_warning.rs", "unsupported_code_mode_warning");
    ("core", "core/src/tools/mod.rs", "requested_tool_mode");
    ("core", "core/src/tools/mod.rs", "effective_tool_mode");
    ("core", "core/src/tools/code_mode/mod.rs", "take_unavailable_warning");
    ("features", "features/src/lib.rs", "service_tier_enabled");
    ("protocol", "protocol/src/openai_models.rs", "supports_service_tier");
    ("protocol", "protocol/src/openai_models.rs", "service_tier_for_request");
    ("model-provider", "model-provider/src/amazon_bedrock/catalog.rs", "normalize_bundled_bedrock_catalog");
    ("http-client", "http-client/src/custom_ca.rs", "build_reqwest_client_with_custom_ca");
    ("http-client", "http-client/src/custom_ca.rs", "maybe_build_rustls_client_config_with_custom_ca");
    ("http-client", "http-client/src/custom_ca.rs", "build_rustls_client_config_with_custom_ca");
    ("http-client", "http-client/src/custom_ca.rs", "build_rustls_root_store_with_custom_ca");
    ("http-client", "http-client/src/custom_ca.rs", "has_custom_trust");
    ("http-client", "http-client/src/client_tls.rs", "with_root_certificate_pem");
    ("http-client", "http-client/src/client_tls.rs", "with_client_identity_pem");
    ("http-client", "http-client/src/client_tls.rs", "windows_proxy_tls");
    ("http-client", "http-client/src/client_builder.rs", "build_with_tls");
    ("http-client", "http-client/src/client_builder.rs", "build_with_macos_rustls");
    ("http-client", "http-client/src/client_builder.rs", "with_rustls_tls");
    ("http-client", "http-client/src/client_builder.rs", "http2_prior_knowledge");
    ("http-client", "http-client/src/client_builder.rs", "build_for_resolved_route");
    ("http-client", "http-client/src/client_builder.rs", "build_with_custom_ca_fallback");
    ("http-client", "http-client/src/tls_backend_fallback.rs", "requires_rustls");
    ("http-client", "http-client/src/tls_backend_fallback.rs", "client_for_route");
    ("http-client", "http-client/src/tls_backend_fallback.rs", "remember");
    ("http-client", "http-client/src/tls_backend_fallback.rs", "should_retry_with_rustls");
    ("http-client", "http-client/src/native_roots.rs", "platform_trust");
    ("http-client", "http-client/src/native_roots.rs", "load");
    ("http-client", "http-client/src/windows_tls.rs", "build_windows_platform_tls_config");
  ]

let codex_provider_root_tls_semantics_registry_count =
  List.length codex_provider_root_tls_semantics_registry

let string_of_json = function J.Str s -> Some s | _ -> None
let bool_of_json = function J.Bool b -> Some b | _ -> None

let getenv_of_json : J.t -> string -> string option = function
  | J.Obj fields ->
      fun key ->
        (match List.assoc_opt key fields with
         | Some (J.Str value) -> Some value
         | _ -> None)
  | _ -> fun _ -> None

(* JSON-boundary adapters: registered surface functions whose
   arguments arrive as JSON delegate here instead of the
   generic naming-contract engine.  Env-shaped arguments are
   objects of variable name to value; absent means the process
   environment. *)
let configured_ca_bundle_json env =
  let getenv =
    match env with J.Null -> Sys.getenv_opt | _ -> getenv_of_json env
  in
  match configured_ca_bundle getenv with
  | None -> J.Null
  | Some bundle ->
      J.obj
        [ ("source_env", J.str bundle.source_env); ("path", J.str bundle.path) ]

let has_custom_trust_json env =
  let getenv =
    match env with J.Null -> Sys.getenv_opt | _ -> getenv_of_json env
  in
  J.bool (has_custom_trust getenv)

let windows_tls_path_json env =
  let getenv =
    match env with J.Null -> Sys.getenv_opt | _ -> getenv_of_json env
  in
  J.str
    (match windows_tls_path getenv with
     | Windows_platform_verifier -> "platform_verifier"
     | Windows_custom_ca_path -> "custom_ca")

let reqwest_tls_decision_json builder_json =
  let backend =
    match J.get_string "tls_backend" builder_json with
    | Some "rustls" -> Tls_rustls
    | Some "macos_rustls" -> Tls_macos_rustls
    | _ -> Tls_transport_default
  in
  let present key =
    match J.get_string key builder_json with
    | Some pem -> Some pem
    | None -> (
        match bool_of_json (Option.value (J.get key builder_json) ~default:J.Null) with
        | Some true -> Some ""
        | _ -> None)
  in
  let decision =
    reqwest_tls_decision
      {
        tls_backend = backend;
        tls =
          {
            root_certificate_pem = present "root_certificate";
            client_identity_pem = present "client_identity";
          };
        http2_prior_knowledge =
          Option.value (J.get_bool "http2_prior_knowledge" builder_json)
            ~default:false;
      }
  in
  J.obj
    [
      ("use_preconfigured_tls", J.bool decision.use_preconfigured_tls);
      ("use_rustls_tls", J.bool decision.use_rustls_tls);
      ("tls_built_in_root_certs", J.bool decision.tls_built_in_root_certs);
      ("add_root_certificate", J.bool decision.add_root_certificate);
      ("install_identity", J.bool decision.install_identity);
      ("https_only", J.bool decision.https_only);
    ]

let should_retry_with_rustls_json ~is_connect ~is_timeout ~messages =
  let sources =
    List.map (fun message -> { message; raw_os_error = None }) messages
  in
  J.bool (should_retry_with_rustls ~is_connect ~is_timeout ~sources)

(* Shared fallback cache behind the registered surface
   functions (upstream: one RustlsClientCache per pool; the
   JSON boundary carries no pool handle, so the surface
   delegation shares this instance). *)
let shared_rustls_client_cache = rustls_client_cache_create ()

let requires_rustls_json ~url ~route =
  match (string_of_json url, string_of_json route) with
  | Some url, Some route ->
      J.bool (rustls_cache_requires_rustls shared_rustls_client_cache ~url ~route)
  | _ -> J.bool false

let client_for_route_json ~route =
  match string_of_json route with
  | Some route -> (
      match rustls_cache_client_for_route shared_rustls_client_cache ~route with
      | Some client -> J.str client
      | None -> J.Null)
  | None -> J.Null

let remember_rustls_destination_json ~url ~route ~client =
  match (string_of_json url, string_of_json route, string_of_json client) with
  | Some url, Some route, Some client ->
      rustls_cache_remember shared_rustls_client_cache ~url ~route ~client;
      J.bool true
  | _ -> J.bool false
