(* Completeness deepening round 40 (2026-12-25): http-client
   TLS root / custom-CA execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   decision plans over supplied state — custom_ca.rs whole
   (BuildCustomCaTransportError six arms with Display wording
   and io::Error kind mapping, EnvSource precedence with
   empty-as-unset, has_custom_trust presence arms,
   ConfiguredCaBundle load/parse over the real filesystem,
   NormalizedPem TRUSTED CERTIFICATE label rewrite keyed on
   any occurrence, rustls-pki-types section iteration with
   CRL ignore-once logging, empty bundle NoItemsFound
   wording, malformed-section wording, first_der_item /
   der_item_length short+long form with indefinite-length
   rejection, build_reqwest_client_with_env rustls forcing +
   indexed registration + build arms, maybe/always rustls
   config over the native-root baseline, subprocess
   no-proxy arm), native_roots.rs whole (in-flight coalescing
   loader with poison recovery, SSL_CERT_FILE/DIR presence
   bypassing coalescing for fresh reads, load_roots error
   count warning + parsable-only registration, macOS
   PlatformTrust three domains with errSecNoTrustSettings
   empty arm), client_tls.rs whole (HttpClientTlsConfig
   default/Debug booleans, root/identity PEM replacement,
   windows_proxy_tls Default arm, explicit-root store,
   custom-CA fallback store, identity cert collection with
   last private key and missing-key InvalidData wording),
   and bin/custom_ca_probe.rs whole (env ladder, 5s timeout
   only with a target, TLS 1.3 presence arm, proxy https
   parse wording, form POST, status/body mismatch wording,
   ok/exit-code main).  Env, certificate registration and
   client construction are host callbacks with the same
   ordering; the CA file read is real.  Overlap registered
   only: CA selection/wording from Codex_http_client, PEM/DER
   shaping from Codex_provider_root_tls_semantics, probe
   shaping from Codex_provider_root_tls_login_execution_
   semantics; nothing replaced.  ococ overlap unchanged. *)

module H = Codex_http_client

let registry =
  [
    "custom ca env precedence";
    "custom ca empty as unset";
    "custom ca has custom trust";
    "custom ca error read display";
    "custom ca error invalid display";
    "custom ca error register display";
    "custom ca error build custom display";
    "custom ca error build system display";
    "custom ca error register rustls display";
    "custom ca error io kind mapping";
    "custom ca load certificates log";
    "custom ca parse standard bundle";
    "custom ca parse trusted labels";
    "custom ca parse trusted der trim";
    "custom ca parse crl ignored once";
    "custom ca parse empty no items";
    "custom ca parse malformed wording";
    "custom ca parse other sections skipped";
    "pem section kinds";
    "pem base64 strict decode";
    "der item short form";
    "der item long form";
    "der item indefinite reject";
    "der item overrun reject";
    "build reqwest custom ca ladder";
    "build reqwest register index error";
    "build reqwest build failure arm";
    "build reqwest system roots arm";
    "build reqwest subprocess no proxy";
    "maybe rustls config none arm";
    "maybe rustls config some arm";
    "always rustls config baseline";
    "rustls root store register error";
    "native roots coalesce in flight";
    "native roots later reload";
    "native roots ssl env fresh read";
    "native roots error count warning";
    "native roots parsable only";
    "platform trust domains";
    "platform trust no settings empty";
    "platform trust failure none";
    "client tls default debug";
    "client tls root pem replace";
    "client tls identity pem replace";
    "client tls windows default arm";
    "client tls windows explicit roots";
    "client tls windows identity last key";
    "client tls windows missing key";
    "probe env ladder";
    "probe proxy parse wording";
    "probe post form and mismatch";
    "probe main ok exit";
  ]

let registry_count = List.length registry

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = sub then true
    else go (i + 1)
  in
  m = 0 || go 0

let replace_all s ~from ~into =
  let n = String.length s and m = String.length from in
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

(* ---------- custom_ca.rs constants + error ---------- *)

let codex_ca_cert_env = "CODEX_CA_CERTIFICATE"
let ssl_cert_file_env = "SSL_CERT_FILE"
let ssl_cert_dir_env = "SSL_CERT_DIR"

let ca_cert_hint =
  "If you set CODEX_CA_CERTIFICATE or SSL_CERT_FILE, ensure it points to a \
   PEM file containing one or more CERTIFICATE blocks, or unset it to use \
   system roots."

type io_error_kind =
  | Io_not_found
  | Io_permission_denied
  | Io_invalid_data
  | Io_other

type build_custom_ca_error =
  | Read_ca_file of {
      source_env : string;
      path : string;
      source : string;
      source_kind : io_error_kind;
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
  | Build_client_with_system_roots of string
  | Register_rustls_certificate of {
      source_env : string;
      path : string;
      certificate_index : int;
      source : string;
    }

let build_custom_ca_error_to_string = function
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
  | Build_client_with_system_roots source ->
      Printf.sprintf
        "Failed to build HTTP client while using system root certificates: %s"
        source
  | Register_rustls_certificate { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to register certificate #%d from %s selected by %s in rustls \
         root store: %s. %s"
        certificate_index path source_env source ca_cert_hint

(* From<BuildCustomCaTransportError> for io::Error *)
let build_custom_ca_error_io_kind = function
  | Read_ca_file { source_kind; _ } -> source_kind
  | Invalid_ca_file _ | Register_certificate _
  | Register_rustls_certificate _ ->
      Io_invalid_data
  | Build_client_with_custom_ca _ | Build_client_with_system_roots _ -> Io_other

(* ---------- EnvSource ---------- *)

type env_source = { var : string -> string option }

let process_env = { var = Sys.getenv_opt }

let non_empty_path env key =
  match env.var key with Some value when value <> "" -> Some value | _ -> None

type configured_ca_bundle = { bundle_source_env : string; bundle_path : string }

let configured_ca_bundle env =
  match non_empty_path env codex_ca_cert_env with
  | Some path ->
      Some { bundle_source_env = codex_ca_cert_env; bundle_path = path }
  | None -> (
      match non_empty_path env ssl_cert_file_env with
      | Some path ->
          Some { bundle_source_env = ssl_cert_file_env; bundle_path = path }
      | None -> None)

(* Codex ignores empty overrides.  Native root loaders can
   independently consult both SSL variables, so preserve
   their presence checks (var_os, empty counts). *)
let has_custom_trust env ~var_os =
  non_empty_path env codex_ca_cert_env <> None
  || var_os ssl_cert_file_env <> None
  || var_os ssl_cert_dir_env <> None

(* ---------- PEM sections (rustls-pki-types) ---------- *)

type section_kind =
  | Section_certificate
  | Section_crl
  | Section_certificate_request
  | Section_private_key
  | Section_other of string

let section_kind_of_label = function
  | "CERTIFICATE" -> Section_certificate
  | "X509 CRL" -> Section_crl
  | "CERTIFICATE REQUEST" | "NEW CERTIFICATE REQUEST" ->
      Section_certificate_request
  | "PRIVATE KEY" | "RSA PRIVATE KEY" | "EC PRIVATE KEY"
  | "ENCRYPTED PRIVATE KEY" ->
      Section_private_key
  | label -> Section_other label

let base64_decode_strict s =
  let value c =
    if c >= 'A' && c <= 'Z' then Some (Char.code c - Char.code 'A')
    else if c >= 'a' && c <= 'z' then Some (Char.code c - Char.code 'a' + 26)
    else if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0' + 52)
    else if c = '+' then Some 62
    else if c = '/' then Some 63
    else None
  in
  let n = String.length s in
  if n mod 4 <> 0 then None
  else
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        let quad = String.sub s i 4 in
        let pad =
          if quad.[3] = '=' then if quad.[2] = '=' then 2 else 1 else 0
        in
        if pad > 0 && i + 4 <> n then None
        else
          match
            ( value quad.[0],
              value quad.[1],
              (if pad = 2 then Some 0 else value quad.[2]),
              (if pad >= 1 then Some 0 else value quad.[3]) )
          with
          | Some a, Some b, Some c, Some d ->
              Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
              if pad < 2 then
                Buffer.add_char buf
                  (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
              if pad < 1 then
                Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
              go (i + 4)
          | _ -> None
    in
    go 0

type pem_error = Pem_no_items_found | Pem_malformed of string

let pem_error_to_string = function
  | Pem_no_items_found -> "no items found"
  | Pem_malformed detail -> detail

(* Section iterator: text outside BEGIN/END blocks is skipped;
   a block whose base64 does not decode, or whose END label
   mismatches, is a parse error at that position. *)
let pem_sections contents =
  let lines = String.split_on_char '\n' contents in
  let trim s =
    let n = String.length s in
    let i = ref 0 in
    while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r') do
      incr i
    done;
    let j = ref (n - 1) in
    while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\r') do
      decr j
    done;
    if !j < !i then "" else String.sub s !i (!j - !i + 1)
  in
  let begin_label line =
    if starts_with "-----BEGIN " line && contains_sub line "-----" then
      let rest = String.sub line 11 (String.length line - 11) in
      match
        let rec find i =
          if i + 5 > String.length rest then None
          else if String.sub rest i 5 = "-----" then Some i
          else find (i + 1)
        in
        find 0
      with
      | Some i -> Some (trim (String.sub rest 0 i))
      | None -> None
    else None
  in
  let rec collect label acc = function
    | [] -> ([ Error (Pem_malformed "missing END line") ], [])
    | line :: rest ->
        let line = trim line in
        if starts_with "-----END " line then
          let end_label =
            let rest = String.sub line 9 (String.length line - 9) in
            match
              let rec find i =
                if i + 5 > String.length rest then None
                else if String.sub rest i 5 = "-----" then Some i
                else find (i + 1)
              in
              find 0
            with
            | Some i -> trim (String.sub rest 0 i)
            | None -> ""
          in
          if end_label <> label then
            ([ Error (Pem_malformed "mismatched END label") ], rest)
          else
            let encoded = String.concat "" (List.rev acc) in
            (match base64_decode_strict encoded with
            | Some der -> ([ Ok (section_kind_of_label label, der) ], rest)
            | None -> ([ Error (Pem_malformed "invalid base64") ], rest))
        else if contains_sub line ":" then
          (* PEM header line inside a block *)
          collect label acc rest
        else collect label (line :: acc) rest
  in
  let rec go acc = function
    | [] -> List.rev acc
    | line :: rest -> (
        match begin_label (trim line) with
        | None -> go acc rest
        | Some label ->
            let sections, rest = collect label [] rest in
            go (List.rev_append sections acc) rest)
  in
  go [] lines

(* ---------- NormalizedPem + DER trim ---------- *)

type normalized_pem =
  | Standard_pem of string
  | Trusted_certificate_pem of string

let normalized_pem_from_pem_data ~log pem_data =
  let pem = Codex_encoding_utilities.utf8_lossy pem_data in
  if contains_sub pem "TRUSTED CERTIFICATE" then begin
    log "normalizing OpenSSL TRUSTED CERTIFICATE labels in custom CA bundle";
    Trusted_certificate_pem
      (replace_all
         (replace_all pem ~from:"BEGIN TRUSTED CERTIFICATE"
            ~into:"BEGIN CERTIFICATE")
         ~from:"END TRUSTED CERTIFICATE" ~into:"END CERTIFICATE")
  end
  else Standard_pem pem

let normalized_pem_contents = function
  | Standard_pem contents | Trusted_certificate_pem contents -> contents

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
      else if 2 + length_octets > n then None
      else
        let rec go i acc =
          if i = length_octets then Some acc
          else
            let acc = (acc * 256) + Char.code der.[2 + i] in
            if acc > n then None else go (i + 1) acc
        in
        (match go 0 0 with
        | Some content_length ->
            let length = 2 + length_octets + content_length in
            if length <= n then Some length else None
        | None -> None)

let first_der_item der =
  match der_item_length der with
  | Some length -> Some (String.sub der 0 length)
  | None -> None

let normalized_pem_certificate_der normalized der =
  match normalized with
  | Standard_pem _ -> Some der
  | Trusted_certificate_pem _ -> first_der_item der

(* ---------- ConfiguredCaBundle load/parse ---------- *)

let read_file_bytes path =
  try
    let channel = open_in_bin path in
    let length = in_channel_length channel in
    let bytes = really_input_string channel length in
    close_in channel;
    Ok bytes
  with Sys_error message -> Error message

let invalid_ca_file bundle detail =
  Invalid_ca_file
    {
      source_env = bundle.bundle_source_env;
      path = bundle.bundle_path;
      detail;
    }

let pem_parse_error bundle error =
  let detail =
    match error with
    | Pem_no_items_found -> "no certificates found in PEM file"
    | _ ->
        Printf.sprintf "failed to parse PEM file: %s"
          (pem_error_to_string error)
  in
  invalid_ca_file bundle detail

let parse_certificates ~log bundle =
  match read_file_bytes bundle.bundle_path with
  | Error source ->
      let kind =
        if contains_sub source "No such file" then Io_not_found
        else if contains_sub source "Permission denied" then
          Io_permission_denied
        else Io_other
      in
      Error
        (Read_ca_file
           {
             source_env = bundle.bundle_source_env;
             path = bundle.bundle_path;
             source;
             source_kind = kind;
           })
  | Ok pem_data ->
      let normalized = normalized_pem_from_pem_data ~log pem_data in
      let sections = pem_sections (normalized_pem_contents normalized) in
      let rec go certificates logged_crl = function
        | [] ->
            if certificates = [] then
              Error (pem_parse_error bundle Pem_no_items_found)
            else Ok (List.rev certificates)
        | Error error :: _ -> Error (pem_parse_error bundle error)
        | Ok (Section_certificate, der) :: rest -> (
            match normalized_pem_certificate_der normalized der with
            | Some cert_der -> go (cert_der :: certificates) logged_crl rest
            | None ->
                Error
                  (invalid_ca_file bundle
                     "failed to extract certificate data from TRUSTED \
                      CERTIFICATE: invalid DER length"))
        | Ok (Section_crl, _) :: rest ->
            if not logged_crl then
              log "ignoring X509 CRL entries found in custom CA bundle";
            go certificates true rest
        | Ok _ :: rest -> go certificates logged_crl rest
      in
      go [] false sections

let load_certificates ~log bundle =
  match parse_certificates ~log bundle with
  | Ok certificates ->
      log
        (Printf.sprintf "loaded certificates from custom CA bundle count=%d"
           (List.length certificates));
      Ok certificates
  | Error error ->
      log
        (Printf.sprintf "failed to load custom CA bundle: %s"
           (build_custom_ca_error_to_string error));
      Error error

(* ---------- native_roots.rs ---------- *)

type root_store = { root_certificates : string list }

let root_store_empty = { root_certificates = [] }

(* add_parsable_certificates: unparsable entries are skipped,
   the count of added certificates is returned upstream. *)
let root_store_add_parsable store ~parsable certificates =
  let added = List.filter parsable certificates in
  ( { root_certificates = store.root_certificates @ added },
    List.length added )

let root_store_add store ~register certificate =
  match register certificate with
  | Ok () ->
      Ok { root_certificates = store.root_certificates @ [ certificate ] }
  | Error _ as error -> error

type platform_trust = {
  trust_user : string;
  trust_admin : string;
  trust_system : string;
}

(* SecTrustSettingsDomain values from Security.framework. *)
let platform_trust_domain_user = 0
let platform_trust_domain_admin = 1
let platform_trust_domain_system = 2
let err_sec_no_trust_settings = -25263

let trust_settings ~call domain =
  match call domain with
  | 0, Some data -> Some data
  | status, _ when status = err_sec_no_trust_settings -> Some ""
  | _ -> None

let platform_trust ~call =
  match
    ( trust_settings ~call platform_trust_domain_user,
      trust_settings ~call platform_trust_domain_admin,
      trust_settings ~call platform_trust_domain_system )
  with
  | Some user, Some admin, Some system ->
      Some { trust_user = user; trust_admin = admin; trust_system = system }
  | _ -> None

(* Coalesce overlapping reads: a caller that arrives while a
   load is in flight shares its result; later callers always
   reload.  The pending cell models Weak<OnceLock<..>>: it is
   reusable only while unset. *)
type native_roots_loader = {
  mutable loader_pending : root_store option ref option;
}

let native_roots_loader_create () = { loader_pending = None }

let native_roots_loader_load loader load =
  let pending =
    match loader.loader_pending with
    | Some cell when !cell = None -> cell
    | _ ->
        let cell = ref None in
        loader.loader_pending <- Some cell;
        cell
  in
  match !pending with
  | Some store -> store
  | None ->
      let store = load () in
      (* a re-entrant caller during [load] shares this cell *)
      (match !pending with
      | Some shared -> shared
      | None ->
          pending := Some store;
          store)

let load_roots ~log ~load_native_certs ~parsable =
  let certificates, errors = load_native_certs () in
  if errors <> [] then
    log
      (Printf.sprintf
         "encountered errors while loading native root certificates \
          native_root_error_count=%d"
         (List.length errors));
  fst (root_store_add_parsable root_store_empty ~parsable certificates)

(* rustls-native-certs treats SSL_CERT_FILE/DIR as overrides of
   the platform store: preserve fresh file reads even when
   several callers construct clients together. *)
let native_roots_load ~var_os ~loader ~load =
  if var_os ssl_cert_file_env <> None || var_os ssl_cert_dir_env <> None then
    load ()
  else native_roots_loader_load loader load

(* ---------- build ladders (custom_ca.rs) ---------- *)

type client_builder_plan = {
  plan_use_rustls : bool;
  plan_no_proxy : bool;
  plan_root_certificates : string list;
}

let builder_plan_default =
  { plan_use_rustls = false; plan_no_proxy = false; plan_root_certificates = [] }

type build_host = {
  ensure_crypto_provider : unit -> unit;
  register_certificate : string -> (unit, string) result;
  build_client : client_builder_plan -> (string, string) result;
  native_roots : unit -> root_store;
  register_rustls : string -> (unit, string) result;
}

let build_rustls_root_store ~log host bundle =
  let root_store = host.native_roots () in
  match bundle with
  | None -> Ok root_store
  | Some bundle -> (
      match load_certificates ~log bundle with
      | Error _ as error -> error
      | Ok certificates ->
          let rec go store index = function
            | [] -> Ok store
            | cert :: rest -> (
                match
                  root_store_add store ~register:host.register_rustls cert
                with
                | Ok store -> go store (index + 1) rest
                | Error source ->
                    log "failed to register CA certificate in rustls root store";
                    Error
                      (Register_rustls_certificate
                         {
                           source_env = bundle.bundle_source_env;
                           path = bundle.bundle_path;
                           certificate_index = index + 1;
                           source;
                         }))
          in
          go root_store 0 certificates)

type rustls_client_config = {
  config_roots : root_store;
  config_client_auth : bool;
}

let build_rustls_client_config ~log host bundle =
  host.ensure_crypto_provider ();
  match build_rustls_root_store ~log host bundle with
  | Ok roots -> Ok { config_roots = roots; config_client_auth = false }
  | Error _ as error -> error

let maybe_build_rustls_client_config_with_env ~log host env =
  match configured_ca_bundle env with
  | None -> Ok None
  | Some bundle -> (
      match build_rustls_client_config ~log host (Some bundle) with
      | Ok config -> Ok (Some config)
      | Error _ as error -> error)

let build_rustls_client_config_with_env ~log host env =
  build_rustls_client_config ~log host (configured_ca_bundle env)

let build_reqwest_client_with_env ~log host env builder =
  match configured_ca_bundle env with
  | Some bundle -> (
      host.ensure_crypto_provider ();
      log "building HTTP client with rustls backend for custom CA bundle";
      let builder = { builder with plan_use_rustls = true } in
      match load_certificates ~log bundle with
      | Error _ as error -> error
      | Ok certificates ->
          let rec register builder index = function
            | [] -> Ok builder
            | cert :: rest -> (
                match host.register_certificate cert with
                | Ok () ->
                    register
                      {
                        builder with
                        plan_root_certificates =
                          builder.plan_root_certificates @ [ cert ];
                      }
                      (index + 1) rest
                | Error source ->
                    log "failed to register CA certificate";
                    Error
                      (Register_certificate
                         {
                           source_env = bundle.bundle_source_env;
                           path = bundle.bundle_path;
                           certificate_index = index + 1;
                           source;
                         }))
          in
          (match register builder 0 certificates with
          | Error _ as error -> error
          | Ok builder -> (
              match host.build_client builder with
              | Ok client -> Ok client
              | Error source ->
                  log "failed to build client after loading custom CA bundle";
                  Error
                    (Build_client_with_custom_ca
                       {
                         source_env = bundle.bundle_source_env;
                         path = bundle.bundle_path;
                         source;
                       }))))
  | None -> (
      log
        "using system root certificates because no CA override environment \
         variable was selected";
      match host.build_client builder with
      | Ok client -> Ok client
      | Error source ->
          log "failed to build client while using system root certificates";
          Error (Build_client_with_system_roots source))

let build_reqwest_client_with_custom_ca ~log host builder =
  build_reqwest_client_with_env ~log host process_env builder

let maybe_build_rustls_client_config_with_custom_ca ~log host =
  maybe_build_rustls_client_config_with_env ~log host process_env

let build_rustls_client_config_with_custom_ca ~log host =
  build_rustls_client_config_with_env ~log host process_env

(* Test-only: disables reqwest proxy autodetection. *)
let build_reqwest_client_for_subprocess_tests ~log host builder =
  build_reqwest_client_with_env ~log host process_env
    { builder with plan_no_proxy = true }

(* ---------- client_tls.rs ---------- *)

type tls_material = { material_pem : string }

type http_client_tls_config = {
  tls_root_certificate : tls_material option;
  tls_client_identity : tls_material option;
}

let http_client_tls_config_default =
  { tls_root_certificate = None; tls_client_identity = None }

let http_client_tls_config_debug config =
  Printf.sprintf
    "HttpClientTlsConfig { explicit_root: %b, client_identity: %b }"
    (config.tls_root_certificate <> None)
    (config.tls_client_identity <> None)

let tls_material_from_pem ~parse pem =
  match parse pem with
  | Ok () -> Ok { material_pem = pem }
  | Error _ as error -> error

let with_root_certificate_pem ~parse config pem =
  match tls_material_from_pem ~parse pem with
  | Ok material -> Ok { config with tls_root_certificate = Some material }
  | Error _ as error -> error

let with_client_identity_pem ~parse config pem =
  match tls_material_from_pem ~parse pem with
  | Ok material -> Ok { config with tls_client_identity = Some material }
  | Error _ as error -> error

type windows_proxy_tls =
  | Windows_proxy_tls_default
  | Windows_proxy_tls_custom of rustls_client_config

(* PEM slice iteration for identity/root material. *)
let pem_certificates pem =
  List.filter_map
    (function
      | Ok (Section_certificate, der) -> Some (Ok der)
      | Error error -> Some (Error (pem_error_to_string error))
      | Ok _ -> None)
    (pem_sections pem)

let pem_private_keys pem =
  List.filter_map
    (function
      | Ok (Section_private_key, der) -> Some (Ok der)
      | Error error -> Some (Error (pem_error_to_string error))
      | Ok _ -> None)
    (pem_sections pem)

let windows_proxy_tls ~log host env config =
  if config.tls_root_certificate = None && config.tls_client_identity = None
  then Ok Windows_proxy_tls_default
  else
    let roots =
      match config.tls_root_certificate with
      | Some root ->
          let rec go store = function
            | [] -> Ok store
            | Error source :: _ -> Error (Io_other, source)
            | Ok der :: rest -> (
                match root_store_add store ~register:host.register_rustls der with
                | Ok store -> go store rest
                | Error source -> Error (Io_other, source))
          in
          go root_store_empty (pem_certificates root.material_pem)
      | None -> (
          match
            build_rustls_root_store ~log host (configured_ca_bundle env)
          with
          | Ok store -> Ok store
          | Error error ->
              Error (Io_other, build_custom_ca_error_to_string error))
    in
    match roots with
    | Error _ as error -> error
    | Ok roots -> (
        host.ensure_crypto_provider ();
        match config.tls_client_identity with
        | None ->
            Ok
              (Windows_proxy_tls_custom
                 { config_roots = roots; config_client_auth = false })
        | Some identity -> (
            let certificates = pem_certificates identity.material_pem in
            match
              List.find_map
                (function Error source -> Some source | Ok _ -> None)
                certificates
            with
            | Some source -> Error (Io_other, source)
            | None -> (
                match List.rev (pem_private_keys identity.material_pem) with
                | [] -> Error (Io_invalid_data, "missing private key")
                | Error source :: _ -> Error (Io_other, source)
                | Ok _key :: _ ->
                    Ok
                      (Windows_proxy_tls_custom
                         { config_roots = roots; config_client_auth = true }))))

(* ---------- bin/custom_ca_probe.rs ---------- *)

let probe_tls13_env = "CODEX_CUSTOM_CA_PROBE_TLS13"
let probe_proxy_env = "CODEX_CUSTOM_CA_PROBE_PROXY"
let probe_url_env = "CODEX_CUSTOM_CA_PROBE_URL"

type probe_builder = {
  probe_timeout_seconds : int option;
  probe_min_tls13 : bool;
  probe_proxy_url : string option;
  probe_no_proxy : bool;
}

type probe_host = {
  probe_var : string -> string option;
  probe_var_os : string -> string option;
  probe_build_client : probe_builder -> (string, string) result;
  probe_post : string -> (int * string, string) result;
}

let probe_build_client host builder proxy_url =
  match proxy_url with
  | Some proxy_url ->
      if
        starts_with "https://" proxy_url || starts_with "http://" proxy_url
      then
        host.probe_build_client { builder with probe_proxy_url = Some proxy_url }
      else
        Error
          (Printf.sprintf "failed to configure probe proxy %s: invalid proxy"
             proxy_url)
  | None -> host.probe_build_client { builder with probe_no_proxy = true }

let probe_post_request host url =
  match host.probe_post url with
  | Error source -> Error (Printf.sprintf "probe request failed: %s" source)
  | Ok (status, body) ->
      if status < 200 || status >= 300 then
        Error
          (Printf.sprintf "probe request returned %s: %s"
             (Codex_encoding_utilities.http_status_display status)
             body)
      else if body <> "ok" then
        Error (Printf.sprintf "probe response body mismatch: %s" body)
      else Ok ()

let probe_form_content_type = "application/x-www-form-urlencoded"
let probe_form_body = "grant_type=authorization_code&code=test"

let run_probe host =
  let proxy_url = host.probe_var probe_proxy_env in
  let target_url = host.probe_var probe_url_env in
  let builder =
    {
      probe_timeout_seconds =
        (if target_url <> None then Some 5 else None);
      probe_min_tls13 = host.probe_var_os probe_tls13_env <> None;
      probe_proxy_url = None;
      probe_no_proxy = false;
    }
  in
  match probe_build_client host builder proxy_url with
  | Error _ as error -> error
  | Ok _client -> (
      match target_url with
      | None -> Ok ()
      | Some url -> probe_post_request host url)

(* main: ok on stdout + exit 0; error on stderr + exit 1; a
   runtime build failure is its own wording. *)
let probe_main ~runtime_ok host =
  if not runtime_ok then (1, "", "failed to create probe runtime")
  else
    match run_probe host with
    | Ok () -> (0, "ok", "")
    | Error error -> (1, "", error)

(* Cross-check surface against the production policy module. *)
let production_selection_agrees env =
  let getenv name = env.var name in
  match (configured_ca_bundle env, H.selected_ca_file ~getenv ()) with
  | None, None -> true
  | Some bundle, Some (path, source_env) ->
      bundle.bundle_path = path && bundle.bundle_source_env = source_env
  | _ -> false
