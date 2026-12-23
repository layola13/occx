(* Live HTTP-client body semantics, round 16 (tools
   side). Rounds 10/11/15 transcribed builder step order,
   redirect hops, Retry-After and outbound-proxy
   resolution; this module transcribes the remaining
   http-client crate bodies item by item: custom_ca.rs,
   native_roots.rs, client_tls.rs, windows_tls.rs,
   tls_backend_fallback.rs, chatgpt_hosts.rs,
   chatgpt_cloudflare_cookies.rs,
   chatgpt_routing_affinity.rs, openai_endpoints.rs,
   openai_headers.rs, header_map.rs, network_policy.rs,
   route_aware_client_pool{,/execution}.rs, request.rs
   body preparation, request_draft.rs, error.rs. Nothing
   is connected, resolved or sent here (hard rule to
   2026-12-24 07:36 CST): each body is an executable
   decision/state machine over injected results, which
   the integrator drives with real sockets/TLS.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_fs_helper_image_codec_body base64 STANDARD codec for PEM
   section decoding, Codex_http_proxy_sqlite_body proxy
   route vocabulary, Codex_effect_execution_machines redirect/
   body-cap machines reused unchanged. ococ
   ai_http_runtime/http_engine/websocket carry opencode
   transport shapes and are not reused. Cookie and
   credential handling below is presence/allowlist/
   redaction only; no credential value is stored. *)

module Fs_image = Codex_fs_helper_image_codec_body
module Http_sqlite = Codex_http_proxy_sqlite_body
module Effect = Codex_effect_execution_machines

(* ============================================================ *)
(* 1. chatgpt_hosts.rs + openai_headers.rs                      *)
(* ============================================================ *)

let chatgpt_exact_hosts =
  [ "chatgpt.com"; "chat.openai.com"; "chatgpt-staging.com" ]

let chatgpt_subdomain_suffixes =
  [ ".chatgpt.com"; ".chatgpt-staging.com" ]

(* Exact string match, no case folding and no trailing-dot
   stripping at this layer: "evilchatgpt.com",
   "chatgpt.com.evil.example" and "foo.chat.openai.com"
   are all rejected (upstream tests). *)
let is_allowed_chatgpt_host host =
  List.mem host chatgpt_exact_hosts
  || List.exists
       (fun suffix -> String.ends_with ~suffix host)
       chatgpt_subdomain_suffixes

let chatgpt_account_id_header = "chatgpt-account-id"
let openai_agent_assertion_header = "x-openai-agent-assertion"
let openai_fedramp_header = "x-openai-fedramp"

(* Runtime auth owns these names even when it omits a
   header on a request. *)
let runtime_auth_headers =
  [ "authorization";
    openai_agent_assertion_header;
    chatgpt_account_id_header;
    openai_fedramp_header ]

let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

let is_runtime_auth_header name =
  List.mem (String.lowercase_ascii name) runtime_auth_headers

(* ============================================================ *)
(* 2. openai_endpoints.rs                                       *)
(* ============================================================ *)

type openai_destination = Supported | Unsupported | Other

let openai_owned_domains =
  [ "openai.com";
    "openai.org";
    "openai-staging.com";
    "chatgpt.com";
    "chatgpt-staging.com" ]

let openai_supported_hosts =
  [ "api.openai.com";
    "gov.api.openai.com";
    "us.api.openai.com";
    "eu.api.openai.com";
    "au.api.openai.com";
    "ca.api.openai.com";
    "jp.api.openai.com";
    "in.api.openai.com";
    "sg.api.openai.com";
    "kr.api.openai.com";
    "gb.api.openai.com";
    "ae.api.openai.com";
    "mtls.api.openai.com";
    "mtls-us.api.openai.com";
    "mtls-eu.api.openai.com";
    "api.openai.org";
    "api.openai-staging.com" ]

(* Minimal URL decomposition with reqwest::Url semantics
   for the fields classify reads: scheme lowercased by
   the parser, host lowercased, default port known for
   http/https/ws/wss/ftp, userinfo split at the last '@'
   in the authority. Unparseable input and host-less
   URLs classify Other, never Unsupported. *)
type parsed_url = {
  scheme : string;
  host : string option;
  port : int option;
  username : string;
  password : string option;
  path : string;
}

let known_default_port = function
  | "http" | "ws" -> Some 80
  | "https" | "wss" -> Some 443
  | "ftp" -> Some 21
  | _ -> None

let parse_url url =
  match String.index_opt url ':' with
  | None -> None
  | Some colon ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 colon)
      in
      let rest =
        String.sub url (colon + 1) (String.length url - colon - 1)
      in
      if scheme = "" then None
      else if not (String.starts_with ~prefix:"//" rest) then
        Some
          { scheme;
            host = None;
            port = None;
            username = "";
            password = None;
            path = rest }
      else
        let after = String.sub rest 2 (String.length rest - 2) in
        let authority_end =
          let rec find i =
            if i >= String.length after then String.length after
            else
              match after.[i] with
              | '/' | '?' | '#' -> i
              | _ -> find (i + 1)
          in
          find 0
        in
        let authority = String.sub after 0 authority_end in
        let path =
          if authority_end < String.length after
             && after.[authority_end] = '/'
          then
            let raw =
              String.sub after authority_end
                (String.length after - authority_end)
            in
            match String.index_opt raw '?' with
            | Some q -> String.sub raw 0 q
            | None -> (
                match String.index_opt raw '#' with
                | Some h -> String.sub raw 0 h
                | None -> raw)
          else "/"
        in
        let userinfo, hostport =
          match String.rindex_opt authority '@' with
          | Some at ->
              ( Some (String.sub authority 0 at),
                String.sub authority (at + 1)
                  (String.length authority - at - 1) )
          | None -> (None, authority)
        in
        let username, password =
          match userinfo with
          | None -> ("", None)
          | Some info -> (
              match String.index_opt info ':' with
              | Some c ->
                  ( String.sub info 0 c,
                    Some
                      (String.sub info (c + 1)
                         (String.length info - c - 1)) )
              | None -> (info, None))
        in
        let host, port =
          if String.starts_with ~prefix:"[" hostport then
            match String.index_opt hostport ']' with
            | Some close ->
                let h = String.sub hostport 1 (close - 1) in
                let tail =
                  String.sub hostport (close + 1)
                    (String.length hostport - close - 1)
                in
                if String.starts_with ~prefix:":" tail then
                  ( Some h,
                    int_of_string_opt
                      (String.sub tail 1 (String.length tail - 1)) )
                else (Some h, None)
            | None -> (None, None)
          else
            match String.rindex_opt hostport ':' with
            | Some c ->
                let p =
                  String.sub hostport (c + 1)
                    (String.length hostport - c - 1)
                in
                if p = "" then
                  (Some (String.sub hostport 0 c), None)
                else
                  ( Some (String.sub hostport 0 c),
                    int_of_string_opt p )
            | None -> (Some hostport, None)
        in
        let host =
          Option.map String.lowercase_ascii host
          |> Option.map (fun h -> if h = "" then h else h)
        in
        Some { scheme; host; port; username; password; path }

let port_or_known_default parsed =
  match parsed.port with
  | Some _ as p -> p
  | None -> known_default_port parsed.scheme

let strip_one_trailing_dot host =
  if String.ends_with ~suffix:"." host && String.length host > 0
  then String.sub host 0 (String.length host - 1)
  else host

let trim_end_dots host =
  let rec go n =
    if n > 0 && host.[n - 1] = '.' then go (n - 1) else n
  in
  String.sub host 0 (go (String.length host))

(* classify_openai_api_url verbatim: one trailing dot is
   stripped for the supported-host check, but ownership
   trims ALL trailing dots inside the domain test, so
   "api.openai.com.." is owned yet unsupported. *)
let classify_openai_api_url destination =
  match parse_url destination with
  | None -> Other
  | Some parsed -> (
      match parsed.host with
      | None -> Other
      | Some raw_host ->
          let host = strip_one_trailing_dot raw_host in
          let openai_owned =
            List.exists
              (fun domain ->
                let trimmed = trim_end_dots host in
                trimmed = domain
                || (String.ends_with ~suffix:domain trimmed
                    &&
                    let prefix =
                      String.sub trimmed 0
                        (String.length trimmed
                        - String.length domain)
                    in
                    String.ends_with ~suffix:"." prefix))
              openai_owned_domains
          in
          if not openai_owned then Other
          else
            let supported_host =
              List.mem host openai_supported_hosts
              || is_allowed_chatgpt_host host
            in
            if
              supported_host && parsed.scheme = "https"
              && port_or_known_default parsed = Some 443
              && parsed.username = "" && parsed.password = None
            then Supported
            else Unsupported)

let is_openai_api_url destination =
  classify_openai_api_url destination = Supported

(* ============================================================ *)
(* 3. header_map.rs                                             *)
(* ============================================================ *)

(* A header value carries bytes plus the sensitive flag;
   text access is to_str (visible ASCII / obs-text is
   rejected by http::HeaderValue::to_str outside
   32..=126 plus tab). *)
type header_value = { bytes : string; sensitive : bool }

let header_value ?(sensitive = false) bytes = { bytes; sensitive }

let header_value_to_str value =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <= 126)) then
        ok := false)
    value.bytes;
  if !ok then Some value.bytes else None

type header_map = (string * header_value) list

let header_get_all headers name =
  let wanted = String.lowercase_ascii name in
  List.filter_map
    (fun (n, v) ->
      if String.lowercase_ascii n = wanted then Some v else None)
    headers

let header_get headers name =
  match header_get_all headers name with
  | first :: _ -> Some first
  | [] -> None

let request_id_fields =
  [ ("request_id", "x-request-id");
    ("oai_request_id", "x-oai-request-id");
    ("openai_request_id", "x-openai-request-id");
    ("ms_request_id", "x-ms-request-id");
    ("cf_ray", "cf-ray") ]

(* request_id_value: readable and non-empty, else absent. *)
let request_id_value value =
  match header_value_to_str value with
  | Some text when text <> "" -> Some text
  | _ -> None

let header_text headers name =
  match header_get headers name with
  | Some value -> header_value_to_str value
  | None -> None

let authorization_error headers =
  header_text headers "x-openai-authorization-error"

let encoded_error_json headers = header_text headers "x-error-json"
let active_limit headers = header_text headers "x-codex-active-limit"

let imagegen_request_id headers =
  match header_get headers "x-codex-imagegen-request-id" with
  | Some value -> request_id_value value
  | None -> None

let preferred_request_id headers =
  let by_name name =
    match header_get headers name with
    | Some value -> request_id_value value
    | None -> None
  in
  match by_name "x-request-id" with
  | Some _ as found -> found
  | None -> (
      match by_name "x-oai-request-id" with
      | Some _ as found -> found
      | None -> (
          match by_name "x-openai-request-id" with
          | Some _ as found -> found
          | None -> by_name "x-ms-request-id"))

(* copy_request_id_headers retains ALL occurrences, in
   REQUEST_IDS table order, not wire order. *)
let copy_request_id_headers headers =
  List.concat_map
    (fun (_, name) ->
      List.map (fun v -> (name, v)) (header_get_all headers name))
    request_id_fields

(* RequestIdSummary entries skip sensitive values even
   when readable; Display is "none" or "name: value"
   joined with ", "; Debug is the map shape. *)
let request_id_summary_entries headers =
  List.filter_map
    (fun (field, name) ->
      match header_get headers name with
      | Some value when not value.sensitive -> (
          match request_id_value value with
          | Some text -> Some (field, name, text)
          | None -> None)
      | _ -> None)
    request_id_fields

let request_id_summary_display headers =
  match request_id_summary_entries headers with
  | [] -> "none"
  | entries ->
      String.concat ", "
        (List.map (fun (_, name, text) -> name ^ ": " ^ text) entries)

let request_id_summary_debug headers =
  let entries =
    List.map
      (fun (_, name, text) -> Printf.sprintf "%S: %S" name text)
      (request_id_summary_entries headers)
  in
  "{" ^ String.concat ", " entries ^ "}"

(* ============================================================ *)
(* 4. error.rs                                                  *)
(* ============================================================ *)

type transport_error =
  | Transport_policy of string
  | Transport_http of {
      status : int;
      url : string option;
      body : string option;
      retry_after_ms : int option;
    }
  | Transport_retry_limit
  | Transport_timeout
  | Transport_connection of string
  | Transport_network of string
  | Transport_build of string
  | Transport_response_too_large of { max_bytes : int }

let transport_error_display = function
  | Transport_policy message -> message
  | Transport_http { status; body; _ } ->
      Printf.sprintf "http %d: %s" status
        (match body with
        | None -> "None"
        | Some text -> Printf.sprintf "Some(%S)" text)
  | Transport_retry_limit -> "retry limit reached"
  | Transport_timeout -> "timeout"
  | Transport_connection message -> "connection failed: " ^ message
  | Transport_network message -> "network error: " ^ message
  | Transport_build message -> "request build error: " ^ message
  | Transport_response_too_large { max_bytes } ->
      Printf.sprintf "response body exceeds the %d byte limit"
        max_bytes

(* retry_after() is Some only on the Http variant. *)
let transport_error_retry_after_ms = function
  | Transport_http { retry_after_ms; _ } -> retry_after_ms
  | _ -> None

type stream_error = Stream_failed of string | Stream_timeout

let stream_error_display = function
  | Stream_failed message -> "stream failed: " ^ message
  | Stream_timeout -> "timeout"

(* ============================================================ *)
(* 5. custom_ca.rs                                              *)
(* ============================================================ *)

let codex_ca_cert_env = "CODEX_CA_CERTIFICATE"
let ssl_cert_file_env = "SSL_CERT_FILE"
let ssl_cert_dir_env = "SSL_CERT_DIR"

let ca_cert_hint =
  "If you set CODEX_CA_CERTIFICATE or SSL_CERT_FILE, ensure it \
   points to a PEM file containing one or more CERTIFICATE \
   blocks, or unset it to use system roots."

type ca_error =
  | Read_ca_file of {
      source_env : string;
      path : string;
      source : string;
      source_kind : string;
    }
  | Invalid_ca_file of {
      source_env : string;
      path : string;
      detail : string;
    }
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

let ca_error_display = function
  | Read_ca_file { source_env; path; source; _ } ->
      Printf.sprintf
        "Failed to read CA certificate file %s selected by %s: %s. \
         %s"
        path source_env source ca_cert_hint
  | Invalid_ca_file { source_env; path; detail } ->
      Printf.sprintf
        "Failed to load CA certificates from %s selected by %s: \
         %s. %s"
        path source_env detail ca_cert_hint
  | Register_certificate
      { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to parse certificate #%d from %s selected by %s: \
         %s. %s"
        certificate_index path source_env source ca_cert_hint
  | Build_client_with_custom_ca { source_env; path; source } ->
      Printf.sprintf
        "Failed to build HTTP client while using CA bundle from %s \
         (%s): %s"
        source_env path source
  | Build_client_with_system_roots source ->
      "Failed to build HTTP client while using system root \
       certificates: " ^ source
  | Register_rustls_certificate
      { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to register certificate #%d from %s selected by %s \
         in rustls root store: %s. %s"
        certificate_index path source_env source ca_cert_hint

(* io::Error conversion keeps the read error's kind,
   maps parse/register failures to InvalidData, and
   builder failures to Other. *)
let ca_error_io_kind = function
  | Read_ca_file { source_kind; _ } -> source_kind
  | Invalid_ca_file _ | Register_certificate _
  | Register_rustls_certificate _ ->
      "InvalidData"
  | Build_client_with_custom_ca _ | Build_client_with_system_roots _
    ->
      "Other"

(* EnvSource: non-empty path, CODEX_CA_CERTIFICATE wins
   over SSL_CERT_FILE, values are never trimmed. *)
let configured_ca_bundle env =
  let non_empty key =
    match List.assoc_opt key env with
    | Some value when value <> "" -> Some value
    | _ -> None
  in
  match non_empty codex_ca_cert_env with
  | Some path -> Some (codex_ca_cert_env, path)
  | None -> (
      match non_empty ssl_cert_file_env with
      | Some path -> Some (ssl_cert_file_env, path)
      | None -> None)

(* has_custom_trust deliberately differs: empty
   CODEX_CA_CERTIFICATE is ignored, but mere PRESENCE of
   SSL_CERT_FILE / SSL_CERT_DIR (even empty) counts,
   because native root loaders consult them. *)
let has_custom_trust env =
  (match List.assoc_opt codex_ca_cert_env env with
  | Some value -> value <> ""
  | None -> false)
  || List.mem_assoc ssl_cert_file_env env
  || List.mem_assoc ssl_cert_dir_env env

(* NormalizedPem: lossy UTF-8, TRUSTED CERTIFICATE label
   rewrite only when the substring appears anywhere. *)
type normalized_pem = Standard_pem of string | Trusted_pem of string

let replace_all ~pattern ~replacement text =
  let plen = String.length pattern in
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i >= String.length text then ()
    else if
      i + plen <= String.length text
      && String.sub text i plen = pattern
    then (
      Buffer.add_string buf replacement;
      go (i + plen))
    else (
      Buffer.add_char buf text.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

let normalized_pem_of_data pem_data =
  if
    let needle = "TRUSTED CERTIFICATE" in
    let rec find i =
      i + String.length needle <= String.length pem_data
      && (String.sub pem_data i (String.length needle) = needle
         || find (i + 1))
    in
    find 0
  then
    Trusted_pem
      (replace_all ~pattern:"BEGIN TRUSTED CERTIFICATE"
         ~replacement:"BEGIN CERTIFICATE" pem_data
      |> replace_all ~pattern:"END TRUSTED CERTIFICATE"
           ~replacement:"END CERTIFICATE")
  else Standard_pem pem_data

let normalized_pem_contents = function
  | Standard_pem text | Trusted_pem text -> text

(* der_item_length: outer tag+length only, indefinite
   length rejected, declared length must fit. *)
let der_item_length der =
  if String.length der < 2 then None
  else
    let length_octet = Char.code der.[1] in
    if length_octet land 0x80 = 0 then
      let total = 2 + length_octet in
      if total <= String.length der then Some total else None
    else
      let length_octets = length_octet land 0x7f in
      if length_octets = 0 then None
      else if 2 + length_octets > String.length der then None
      else
        let content = ref 0 in
        let overflow = ref false in
        for i = 0 to length_octets - 1 do
          if !content > (max_int - 255) / 256 then overflow := true
          else
            content :=
              (!content * 256) + Char.code der.[2 + i]
        done;
        if !overflow then None
        else
          let total = 2 + length_octets + !content in
          if total <= String.length der then Some total else None

let first_der_item der =
  match der_item_length der with
  | Some length -> Some (String.sub der 0 length)
  | None -> None

(* PEM section iteration over the normalized text:
   recognized labels classify; a malformed section
   errors before classification (the registered CRL
   limitation), well-formed X509 CRL sections are
   ignored with one log line, other kinds skipped. *)
type pem_section_kind =
  | Section_certificate
  | Section_crl
  | Section_other of string

let pem_section_kind_of_label = function
  | "CERTIFICATE" -> Section_certificate
  | "X509 CRL" -> Section_crl
  | label -> Section_other label

type pem_parse_outcome =
  | Pem_certificates of { ders : string list; crl_ignored : bool }
  | Pem_error of string

let parse_pem_sections text =
  let lines = String.split_on_char '\n' text in
  let rec scan ders crl_ignored = function
    | [] -> Pem_certificates { ders = List.rev ders; crl_ignored }
    | line :: rest ->
        let line = String.trim line in
        if String.starts_with ~prefix:"-----BEGIN " line
           && String.ends_with ~suffix:"-----" line
        then
          let label =
            String.sub line 11 (String.length line - 11 - 5)
            |> String.trim
          in
          let rec collect acc = function
            | [] -> None
            | l :: ls ->
                let trimmed = String.trim l in
                if
                  String.starts_with ~prefix:"-----END " trimmed
                then Some (List.rev acc, ls)
                else collect (trimmed :: acc) ls
          in
          match collect [] rest with
          | None -> Pem_error "missing end line"
          | Some (body_lines, remaining) -> (
              let encoded = String.concat "" body_lines in
              match Fs_image.base64_decode encoded with
              | Error _ -> Pem_error "invalid base64"
              | Ok der -> (
                  match pem_section_kind_of_label label with
                  | Section_certificate ->
                      scan (der :: ders) crl_ignored remaining
                  | Section_crl ->
                      scan ders true remaining
                  | Section_other _ ->
                      scan ders crl_ignored remaining))
        else scan ders crl_ignored rest
  in
  scan [] false lines

(* parse_certificates: trusted bundles trim each DER to
   its first item; empty certificate list is
   NoItemsFound wording. *)
let parse_ca_certificates ~source_env ~path pem_data =
  let normalized = normalized_pem_of_data pem_data in
  match parse_pem_sections (normalized_pem_contents normalized) with
  | Pem_error detail ->
      Error
        (Invalid_ca_file
           { source_env;
             path;
             detail = "failed to parse PEM file: " ^ detail })
  | Pem_certificates { ders; _ } -> (
      let trimmed =
        List.fold_left
          (fun acc der ->
            match acc with
            | Error _ as e -> e
            | Ok kept -> (
                match normalized with
                | Standard_pem _ -> Ok (der :: kept)
                | Trusted_pem _ -> (
                    match first_der_item der with
                    | Some item -> Ok (item :: kept)
                    | None ->
                        Error
                          (Invalid_ca_file
                             { source_env;
                               path;
                               detail =
                                 "failed to extract certificate \
                                  data from TRUSTED CERTIFICATE: \
                                  invalid DER length" }))))
          (Ok []) ders
      in
      match trimmed with
      | Error _ as e -> e
      | Ok [] ->
          Error
            (Invalid_ca_file
               { source_env;
                 path;
                 detail = "no certificates found in PEM file" })
      | Ok kept -> Ok (List.rev kept))

(* Build order: custom CA forces rustls, registers each
   certificate in order (1-based index in errors), then
   builds; no bundle builds against system roots. The
   rustls-store path starts from native roots and layers
   the bundle on top; maybe_build returns None without
   a bundle so websocket callers keep their default. *)
type ca_build_step =
  | Ca_ensure_crypto_provider
  | Ca_use_rustls_tls
  | Ca_load_bundle of { source_env : string; path : string }
  | Ca_register_certificate of int
  | Ca_build_client
  | Ca_build_system_roots
  | Ca_clone_native_roots
  | Ca_no_custom_config

let ca_reqwest_build_plan env certificate_count =
  match configured_ca_bundle env with
  | None -> [ Ca_build_system_roots ]
  | Some (source_env, path) ->
      [ Ca_ensure_crypto_provider; Ca_use_rustls_tls;
        Ca_load_bundle { source_env; path } ]
      @ List.init certificate_count (fun i ->
            Ca_register_certificate (i + 1))
      @ [ Ca_build_client ]

let ca_rustls_build_plan ~maybe env certificate_count =
  match configured_ca_bundle env with
  | None -> if maybe then [ Ca_no_custom_config ]
      else [ Ca_ensure_crypto_provider; Ca_clone_native_roots ]
  | Some (source_env, path) ->
      [ Ca_ensure_crypto_provider; Ca_clone_native_roots;
        Ca_load_bundle { source_env; path } ]
      @ List.init certificate_count (fun i ->
            Ca_register_certificate (i + 1))

(* ============================================================ *)
(* 6. native_roots.rs + windows_tls.rs + client_tls.rs          *)
(* ============================================================ *)

(* Overlapping native-root reads coalesce onto one
   in-flight load; a completed load is never reused by
   later callers (they reload). SSL_CERT_FILE/DIR
   presence bypasses coalescing entirely so fresh file
   reads are preserved. *)
type native_roots_loader = {
  in_flight : int option; (* load generation, if pending *)
  completed_generation : int option;
}

let native_roots_decide ~ssl_override loader =
  if ssl_override then `Load_fresh
  else
    match loader.in_flight with
    | Some _ -> `Join_in_flight
    | None -> `Start_load

let native_roots_finish _loader generation =
  { in_flight = None; completed_generation = Some generation }

(* macOS platform trust: three SecTrustSettings domains
   compared separately; -25263 (errSecNoTrustSettings)
   is empty bytes, any other failure is None overall. *)
let macos_trust_domains = [ (0, "user"); (1, "admin"); (2, "system") ]

let macos_trust_settings_result ~status ~has_data =
  match status with
  | 0 when has_data -> `Bytes
  | -25263 -> `Empty
  | _ -> `Unavailable

(* load_roots: errors only warn (count), parsable
   certificates are added, unparsable silently dropped
   by add_parsable_certificates. *)
let native_roots_load_outcome ~certs ~errors ~parsable =
  ( (if errors > 0 then Some errors else None),
    parsable,
    certs - parsable )

(* windows_tls: platform verifier config, no custom CA
   loading; callers check custom CA first. *)
let windows_platform_tls_plan ~has_custom_ca =
  if has_custom_ca then `Use_custom_ca_path
  else `Build_platform_verifier

(* client_tls: explicit root replaces environment roots;
   identity PEM requires HTTPS + rustls. Debug shows
   only presence booleans. Windows proxy material keeps
   the PEM bytes reqwest does not expose; the identity
   key is the LAST private-key section, missing key is
   InvalidData "missing private key". *)
type tls_config = {
  explicit_root : bool;
  client_identity : bool;
}

let tls_config_debug config =
  Printf.sprintf
    "HttpClientTlsConfig { explicit_root: %b, client_identity: %b }"
    config.explicit_root config.client_identity

type windows_proxy_tls = Proxy_tls_default | Proxy_tls_custom

let windows_proxy_tls_decide config =
  if (not config.explicit_root) && not config.client_identity then
    Proxy_tls_default
  else Proxy_tls_custom

let windows_proxy_roots_source config =
  if config.explicit_root then `Explicit_root_store
  else `Custom_ca_root_store

let identity_key_selection key_sections =
  match List.rev key_sections with
  | last :: _ -> Ok last
  | [] -> Error "missing private key"

(* ============================================================ *)
(* 7. tls_backend_fallback.rs                                   *)
(* ============================================================ *)

let max_cached_rustls_destinations = 16
let schannel_protocol_version_error = -2146893054

type destination_route = {
  host : string;
  port : int;
  route : string; (* outbound route identity *)
}

(* DestinationRoute exists only for https with a host;
   host is ASCII-lowercased, port is port_or_known. *)
let destination_route_of_url url route =
  match parse_url url with
  | Some parsed when parsed.scheme = "https" -> (
      match (parsed.host, port_or_known_default parsed) with
      | Some host, Some port ->
          Some
            { host = String.lowercase_ascii host; port; route }
      | _ -> None)
  | _ -> None

type rustls_client_cache = {
  destinations : destination_route list; (* insertion order *)
  client_routes : string list;
}

let rustls_cache_empty = { destinations = []; client_routes = [] }

let rustls_cache_requires cache url route =
  match destination_route_of_url url route with
  | None -> false
  | Some destination -> List.mem destination cache.destinations

(* remember: already-known destination is a no-op; at
   capacity ONE arbitrary (HashSet iteration) destination
   is evicted and its route client dropped only when no
   other destination uses that route; the route client
   is or_insert (first client wins). *)
let rustls_cache_remember cache url route =
  match destination_route_of_url url route with
  | None -> cache
  | Some destination ->
      if List.mem destination cache.destinations then cache
      else
        let destinations, client_routes =
          if
            List.length cache.destinations
            >= max_cached_rustls_destinations
          then
            match cache.destinations with
            | evicted :: rest ->
                let routes =
                  if
                    List.exists
                      (fun d -> d.route = evicted.route)
                      rest
                  then cache.client_routes
                  else
                    List.filter
                      (fun r -> r <> evicted.route)
                      cache.client_routes
                in
                (rest, routes)
            | [] -> (cache.destinations, cache.client_routes)
          else (cache.destinations, cache.client_routes)
        in
        { destinations = destinations @ [ destination ];
          client_routes =
            (if List.mem route client_routes then client_routes
             else client_routes @ [ route ]) }

let tls_certificate_markers =
  [ "certificate";
    "unknown issuer";
    "unknown ca";
    "untrusted";
    "self signed";
    "self-signed";
    "hostname";
    "expired";
    "revoked" ]

let contains_substring ~needle text =
  let nlen = String.length needle in
  let rec find i =
    i + nlen <= String.length text
    && (String.sub text i nlen = needle || find (i + 1))
  in
  nlen = 0 || find 0

(* has_retryable_tls_error walks the whole source chain:
   any certificate-ish marker anywhere vetoes, even if a
   protocol-version marker was already seen. *)
type error_chain_link = {
  message : string;
  raw_os_error : int option;
}

let has_retryable_tls_error chain =
  let rec walk recognized = function
    | [] -> recognized
    | link :: rest ->
        let message = String.lowercase_ascii link.message in
        if
          List.exists
            (fun marker -> contains_substring ~needle:marker message)
            tls_certificate_markers
        then false
        else
          let recognized =
            recognized
            || contains_substring ~needle:"bad protocol version"
                 message
            || contains_substring
                 ~needle:"tlsv1 alert protocol version" message
            || link.raw_os_error
               = Some schannel_protocol_version_error
            || contains_substring
                 ~needle:"(os error -2146893054)" message
            || contains_substring ~needle:"0x80090302" message
          in
          walk recognized rest
  in
  walk false chain

(* should_retry_with_rustls: connect error, not timeout,
   with a source chain. *)
let should_retry_with_rustls ~is_connect ~is_timeout chain =
  is_connect && (not is_timeout) && chain <> []
  && has_retryable_tls_error chain

(* ============================================================ *)
(* 8. chatgpt_cloudflare_cookies.rs                             *)
(* ============================================================ *)

let allowed_cloudflare_cookie_names =
  [ "__cf_bm";
    "__cflb";
    "__cfruid";
    "__cfseq";
    "__cfwaitingroom";
    "__oailb";
    "_cfuvid";
    "cf_clearance";
    "cf_ob_info";
    "cf_use_ob" ]

let is_allowed_cloudflare_cookie_name name =
  List.mem name allowed_cloudflare_cookie_names
  || String.starts_with ~prefix:"cf_chl_" name

let set_cookie_name header =
  match String.index_opt header '=' with
  | None -> None
  | Some eq ->
      let name = String.trim (String.sub header 0 eq) in
      if name = "" then None else Some name

let is_allowed_cloudflare_set_cookie_header header =
  match header_value_to_str header with
  | Some text -> (
      match set_cookie_name text with
      | Some name -> is_allowed_cloudflare_cookie_name name
      | None -> false)
  | None -> false

(* chatgpt_cookie_url: wss rewrites to https (same
   cookie scope), then https + allowed ChatGPT host. *)
let chatgpt_cookie_url uri =
  match parse_url uri with
  | None -> None
  | Some parsed ->
      let scheme =
        if parsed.scheme = "wss" then "https" else parsed.scheme
      in
      if scheme <> "https" then None
      else
        match parsed.host with
        | Some host when is_allowed_chatgpt_host host ->
            Some { parsed with scheme }
        | _ -> None

let is_chatgpt_cookie_url url =
  match parse_url url with
  | Some parsed ->
      parsed.scheme = "https"
      &&
      (match parsed.host with
      | Some host -> is_allowed_chatgpt_host host
      | None -> false)
  | None -> false

(* only_cloudflare_cookies re-filters the jar's joined
   header; unreadable or empty result is None. *)
let only_cloudflare_cookies header =
  match header_value_to_str header with
  | None -> None
  | Some text ->
      let kept =
        String.split_on_char ';' text
        |> List.filter_map (fun cookie ->
               let cookie = String.trim cookie in
               match String.index_opt cookie '=' with
               | None -> None
               | Some eq ->
                   let name =
                     String.trim (String.sub cookie 0 eq)
                   in
                   if is_allowed_cloudflare_cookie_name name then
                     Some cookie
                   else None)
      in
      if kept = [] then None
      else Some (header_value (String.concat "; " kept))

(* ChatGptCookieStore::cookies: non-ChatGPT URLs get the
   cloudflare view only; ChatGPT URLs append configured
   cookies after cloudflare ones, sensitivity is the OR
   of every contributing value. *)
let chatgpt_cookie_store_header ~url ~cloudflare ~configured =
  if not (is_chatgpt_cookie_url url) then cloudflare
  else
    let sensitive =
      (match cloudflare with
      | Some v -> v.sensitive
      | None -> false)
      || List.exists (fun v -> v.sensitive) configured
    in
    let parts =
      (match cloudflare with
      | Some v -> [ v.bytes ]
      | None -> [])
      @ List.map (fun v -> v.bytes) configured
    in
    if parts = [] then None
    else
      Some
        { bytes = String.concat "; " parts; sensitive }

(* Factory header/store: explicit request Cookie headers
   take precedence (caller rule); returned header is
   always marked sensitive. *)
let factory_cookie_header store_header =
  Option.map
    (fun v -> { v with sensitive = true })
    store_header

(* ============================================================ *)
(* 9. chatgpt_routing_affinity.rs                               *)
(* ============================================================ *)

let routing_cookie_names = [ "__oailb"; "__cflb" ]
let routing_cookie_max_bytes = 8192

(* from_response: per routing name, at most one matching
   Set-Cookie, each at most 8192 bytes, else no pin;
   the private jar must then yield a cookie for the URL
   (scope/expiry owned by the jar). Equality is jar
   identity, not cookie content or expiry. *)
type routing_affinity_capture =
  | Affinity_rejected_oversized
  | Affinity_rejected_ambiguous
  | Affinity_rejected_url
  | Affinity_captured of string list (* cookie names kept *)

let routing_affinity_capture ~uri ~set_cookie_headers
    ~jar_yields_cookie =
  match chatgpt_cookie_url uri with
  | None -> Affinity_rejected_url
  | Some _ ->
      let rec per_name kept = function
        | [] ->
            if jar_yields_cookie then
              Affinity_captured (List.rev kept)
            else Affinity_rejected_url
        | name :: rest ->
            let matches =
              List.filter
                (fun header ->
                  match header_value_to_str header with
                  | Some text -> (
                      match String.index_opt text '=' with
                      | Some eq ->
                          String.trim (String.sub text 0 eq) = name
                      | None -> false)
                  | None -> false)
                set_cookie_headers
            in
            (match matches with
            | [] -> per_name kept rest
            | [ single ] ->
                if String.length single.bytes
                   > routing_cookie_max_bytes
                then Affinity_rejected_oversized
                else per_name (name :: kept) rest
            | _ -> Affinity_rejected_ambiguous)
      in
      per_name [] routing_cookie_names

(* cookie_header: same origin AND same path as captured,
   pin marked sensitive. merge replaces routing cookies
   in the existing header, preserving unrelated parts in
   order, pin appended last. *)
let routing_affinity_applies ~captured ~request =
  match (chatgpt_cookie_url captured, chatgpt_cookie_url request) with
  | Some a, Some b ->
      a.scheme = b.scheme && a.host = b.host
      && port_or_known_default a = port_or_known_default b
      && a.path = b.path
  | _ -> false

let merge_routing_cookie_header ~existing ~pin =
  let parts =
    match existing with
    | None -> []
    | Some value -> (
        match header_value_to_str value with
        | None -> []
        | Some text ->
            String.split_on_char ';' text
            |> List.map String.trim
            |> List.filter (fun part ->
                   part <> ""
                   &&
                   match String.index_opt part '=' with
                   | Some eq ->
                       not
                         (List.mem
                            (String.trim (String.sub part 0 eq))
                            routing_cookie_names)
                   | None -> true))
  in
  match header_value_to_str pin with
  | None -> None
  | Some pin_text ->
      Some
        { bytes = String.concat "; " (parts @ [ pin_text ]);
          sensitive = true }

(* ============================================================ *)
(* 10. network_policy.rs                                        *)
(* ============================================================ *)

type destination_policy =
  | Destination_unrestricted
  | Destination_restricted of string list (* sorted host set *)

let destination_policy_allows policy url =
  match policy with
  | Destination_unrestricted -> true
  | Destination_restricted hosts -> (
      match parse_url url with
      | Some parsed
        when parsed.scheme = "https" || parsed.scheme = "wss" -> (
          match parsed.host with
          | Some host ->
              List.mem (strip_one_trailing_dot host) hosts
          | None -> false)
      | _ -> false)

type network_policy_denied =
  | Denied_unavailable
  | Denied_destination
  | Denied_revoked
  | Denied_unsupported_transport

let network_policy_denied_display = function
  | Denied_unavailable -> "application network policy is unavailable"
  | Denied_destination ->
      "destination denied by application network policy"
  | Denied_revoked -> "application network permission was revoked"
  | Denied_unsupported_transport ->
      "this SDK transport is disabled by application network \
       restrictions"

(* Controller state machine. Permits are tracked by id;
   publish revokes permits the new policy disallows but
   keeps them registered; unavailable/invalidate drain
   and revoke all. Revision gates publication;
   invalidate bumps revision AND account and always
   notifies; unavailable notifies only when a policy was
   present; publish notifies only on policy change. *)
type permit_destination =
  | Permit_url of string
  | Permit_unrestricted_sdk

let permit_allowed_by destination policy =
  match destination with
  | Permit_url url -> destination_policy_allows policy url
  | Permit_unrestricted_sdk -> policy = Destination_unrestricted

type policy_state = {
  policy : destination_policy option;
  revision : int;
  account : int;
  permits : (int * permit_destination * bool) list;
    (* id, destination, revoked *)
  notifications : int;
}

let policy_state_default =
  { policy = None;
    revision = 0;
    account = 0;
    permits = [];
    notifications = 0 }

let policy_unavailable state revision =
  if state.revision <> revision then state
  else
    { state with
      policy = None;
      notifications =
        state.notifications
        + (if state.policy <> None then 1 else 0);
      permits =
        List.map (fun (id, dest, _) -> (id, dest, true))
          state.permits
        |> fun revoked -> revoked;
      (* drain: registry emptied after revoking *) }
    |> fun s -> { s with permits = [] }

let policy_publish state revision policy =
  if state.revision <> revision then (state, false)
  else
    let permits =
      List.map
        (fun (id, dest, revoked) ->
          ( id,
            dest,
            revoked || not (permit_allowed_by dest policy) ))
        state.permits
    in
    let changed = state.policy <> Some policy in
    ( { state with
        policy = Some policy;
        permits;
        notifications =
          state.notifications + if changed then 1 else 0 },
      true )

let policy_invalidate state =
  { policy = None;
    revision = state.revision + 1;
    account = state.account + 1;
    permits = [];
    notifications = state.notifications + 1 }

(* Read-side policy: managed state identity, endpoint
   restriction (intersection on re-restrict), account
   binding. with_account_binding never widens: foreign
   controller or mismatched accounts reject. *)
type network_policy = {
  managed : bool;
  endpoints : string list option;
  account : int option;
}

let network_policy_unmanaged =
  { managed = false; endpoints = None; account = None }

let restrict_to_endpoints policy endpoints =
  let narrowed =
    match policy.endpoints with
    | Some existing ->
        List.filter (fun e -> List.mem e endpoints) existing
    | None -> endpoints
  in
  { policy with endpoints = Some narrowed }

let with_account_binding ~caller ~credentials ~same_controller =
  if credentials.managed && caller.managed && not same_controller
  then None
  else
    match (caller.account, credentials.account) with
    | Some a, Some b when a <> b -> None
    | _ ->
        let merged =
          { managed = caller.managed || credentials.managed;
            endpoints = caller.endpoints;
            account =
              (match caller.account with
              | Some _ as a -> a
              | None -> credentials.account) }
        in
        Some
          (match credentials.endpoints with
          | Some endpoints -> restrict_to_endpoints merged endpoints
          | None -> merged)

(* acquire order: endpoint restriction first (Destination
   even when unmanaged), then account mismatch (Revoked),
   then missing policy (Unavailable), then destination
   check. Unsupported-SDK acquire rejects endpoint
   restriction as UnsupportedTransport before state. *)
let policy_acquire ~state ~policy ~next_permit_id url =
  match policy.endpoints with
  | Some endpoints when not (List.mem url endpoints) ->
      (state, Error Denied_destination)
  | _ ->
      if not policy.managed then (state, Ok None)
      else
        (match policy.account with
        | Some account when account <> (state : policy_state).account ->
            (state, Error Denied_revoked)
        | _ -> (
            match state.policy with
            | None -> (state, Error Denied_unavailable)
            | Some effective ->
                if destination_policy_allows effective url then
                  ( { state with
                      permits =
                        state.permits
                        @ [ (next_permit_id, Permit_url url, false) ]
                    },
                    Ok (Some next_permit_id) )
                else (state, Error Denied_destination)))

let policy_acquire_unsupported_sdk ~state ~policy ~next_permit_id =
  match policy.endpoints with
  | Some _ -> (state, Error Denied_unsupported_transport)
  | None ->
      if not policy.managed then (state, Ok None)
      else
        (match policy.account with
        | Some account when account <> (state : policy_state).account ->
            (state, Error Denied_revoked)
        | _ -> (
            match state.policy with
            | None -> (state, Error Denied_unavailable)
            | Some Destination_unrestricted ->
                ( { state with
                    permits =
                      state.permits
                      @ [ (next_permit_id, Permit_unrestricted_sdk,
                           false) ] },
                  Ok (Some next_permit_id) )
            | Some (Destination_restricted _) ->
                (state, Error Denied_unsupported_transport)))

(* Permit::run is biased select: revocation wins ties. *)
let permit_run_outcome ~revoked ~operation_completed =
  if revoked then Error Denied_revoked
  else if operation_completed then Ok ()
  else Error Denied_revoked

(* ============================================================ *)
(* 11. route_aware_client_pool{,/execution}.rs                  *)
(* ============================================================ *)

let max_cached_routes = 16

type custom_ca_fallback =
  | Ca_fallback_legacy_direct
  | Ca_fallback_disabled
  | Ca_fallback_legacy_transport_default

type selected_tls_backend =
  | Backend_transport_default
  | Backend_rustls_fallback

type route_failure_class =
  | Failure_connect_timeout
  | Failure_proxy_authentication_required
  | Failure_tls_error
  | Failure_invalid_proxy_config
  | Failure_proxy_resolution_unavailable

(* failure_class order: timeout, then 407 status, then
   source-chain scan (rustls/native-tls downcast or the
   exact tunnel wording; io inner errors are unwrapped
   because io::Error::source skips them), then build
   error mapping. *)
type request_error_shape = {
  is_timeout : bool;
  status : int option;
  chain_has_tls_error : bool;
  chain_has_tunnel_proxy_auth : bool;
  build_error : [ `Custom_ca | `Explicit_tls | `Invalid_proxy
                | `Resolve | `Other ] option;
}

let route_failure_class shape =
  if shape.is_timeout then Some Failure_connect_timeout
  else if shape.status = Some 407 then
    Some Failure_proxy_authentication_required
  else if shape.chain_has_tls_error then Some Failure_tls_error
  else if shape.chain_has_tunnel_proxy_auth then
    Some Failure_proxy_authentication_required
  else
    match shape.build_error with
    | Some (`Custom_ca | `Explicit_tls) -> Some Failure_tls_error
    | Some `Invalid_proxy -> Some Failure_invalid_proxy_config
    | Some `Resolve -> Some Failure_proxy_resolution_unavailable
    | Some `Other | None -> None

let tunnel_proxy_auth_message =
  "tunnel error: proxy authorization required"

type route_pool_error =
  | Pool_resolve of string
  | Pool_build of string
  | Pool_build_task of string

let route_pool_error_display = function
  | Pool_resolve message ->
      "failed to resolve the outbound proxy route: " ^ message
  | Pool_build message -> message
  | Pool_build_task message ->
      "HTTP transport construction task failed: " ^ message

type route_request_error =
  | Route_policy of network_policy_denied
  | Route_request of string
  | Route_route of route_pool_error
  | Route_build of string
  | Route_unsupported_redirect_scheme of string
  | Route_too_many_redirects
  | Route_timeout

let route_request_error_display = function
  | Route_policy denied -> network_policy_denied_display denied
  | Route_request message -> message
  | Route_route error -> route_pool_error_display error
  | Route_build message -> "failed to build route-aware request: " ^ message
  | Route_unsupported_redirect_scheme scheme ->
      "redirect target uses unsupported URL scheme: " ^ scheme
  | Route_too_many_redirects -> "too many redirects"
  | Route_timeout -> "route-aware request timed out"

(* Pool construction variants: unix socket pools are
   direct-proxy, no redirects, no request logging, route
   class Other; legacy fallbacks pair direct/transport-
   default proxying with the matching custom-CA fallback. *)
type pool_config = {
  follows_redirects : bool;
  request_logging : bool;
  direct_proxy : bool;
  ca_fallback : custom_ca_fallback;
  tls_fallback : bool;
  unix_socket : string option;
}

let pool_default =
  { follows_redirects = true;
    request_logging = true;
    direct_proxy = false;
    ca_fallback = Ca_fallback_disabled;
    tls_fallback = false;
    unix_socket = None }

let pool_for_unix_socket path =
  { follows_redirects = false;
    request_logging = false;
    direct_proxy = true;
    ca_fallback = Ca_fallback_disabled;
    tls_fallback = false;
    unix_socket = Some path }

let pool_legacy_direct config =
  { config with
    direct_proxy = true;
    ca_fallback = Ca_fallback_legacy_direct }

let pool_legacy_transport_default config =
  { config with ca_fallback = Ca_fallback_legacy_transport_default }

(* Execution loop decision table (execution.rs): permit
   acquired before route resolution and re-acquired per
   hop; whole send runs under the first permit; per-hop
   permit wraps route+execute; deadline is one absolute
   instant from the original timeout; draft headers and
   default headers apply on the first hop only;
   Proxy-Authorization is stripped for unix sockets and
   whenever the route changes between hops; private
   bodies prevent redirects and are private on hop 0
   only; manual redirect mode logs error summary /
   final response, automatic mode logs inside execute. *)
type hop_step =
  | Hop_acquire_permit
  | Hop_resolve_route
  | Hop_client_for_route
  | Hop_apply_draft_headers
  | Hop_apply_default_headers
  | Hop_strip_proxy_authorization
  | Hop_set_remaining_timeout
  | Hop_prevent_body_redirects
  | Hop_execute
  | Hop_retry_windows_proxy
  | Hop_retry_rustls
  | Hop_log_error_summary
  | Hop_log_response
  | Hop_build_redirect

let hop_plan ~first_hop ~route_changed ~unix_socket ~private_body
    ~manual_redirects ~is_redirect_response =
  [ Hop_acquire_permit; Hop_resolve_route; Hop_client_for_route ]
  @ (if first_hop then
       [ Hop_apply_draft_headers; Hop_apply_default_headers ]
     else [])
  @ (if unix_socket || route_changed then
       [ Hop_strip_proxy_authorization ]
     else [])
  @ [ Hop_set_remaining_timeout ]
  @ (if private_body && first_hop then [ Hop_prevent_body_redirects ]
     else [])
  @ [ Hop_execute ]
  @ (if manual_redirects && is_redirect_response then
       [ Hop_build_redirect ]
     else if manual_redirects then [ Hop_log_response ]
     else [])

(* Redirect continuation checks, in order: scheme
   http/https, redirect budget (MAX_REDIRECTS from
   route_aware_redirect), same-origin restriction,
   sensitive-header strip, Referer insert. The observed
   flag is set before any of these checks. *)
let max_redirects = 10

type redirect_decision =
  | Redirect_follow
  | Redirect_unsupported_scheme of string
  | Redirect_too_many
  | Redirect_same_origin_denied

let redirect_decision ~next_scheme ~redirects ~same_origin_only
    ~same_origin =
  if next_scheme <> "http" && next_scheme <> "https" then
    Redirect_unsupported_scheme next_scheme
  else if redirects >= max_redirects then Redirect_too_many
  else if same_origin_only && not same_origin then
    Redirect_same_origin_denied
  else Redirect_follow

(* set_remaining_timeout: expired or zero remaining is
   Timeout, never a zero timeout on the request. *)
let remaining_timeout_ms ~deadline_ms ~now_ms =
  match deadline_ms with
  | None -> Ok None
  | Some deadline ->
      let remaining = deadline - now_ms in
      if remaining <= 0 then Error Route_timeout
      else Ok (Some remaining)

(* retry_with_rustls gates, in order: cache configured,
   replay clone exists, https, backend not already
   rustls, error recognized, second clone succeeds.
   Success remembers destination+client (except windows
   proxy-pipe clients, which are single-destination). *)
let rustls_retry_decision ~cache_configured ~replay_available
    ~scheme ~backend ~error_recognized ~clone_available =
  cache_configured && replay_available && scheme = "https"
  && backend <> Backend_rustls_fallback && error_recognized
  && clone_available

(* Windows proxy retry gates: proxy route, replay clone,
   https; pipe timeout maps to Timeout, other pipe
   errors return the original error; the pipe listener
   stays alive through a nested rustls retry. *)
let windows_proxy_retry_decision ~is_proxy_route ~replay_available
    ~scheme =
  is_proxy_route && replay_available && scheme = "https"

(* ============================================================ *)
(* 12. request.rs / request_draft.rs bodies                     *)
(* ============================================================ *)

(* EncodedJsonBody: private JSON replaces the trace view;
   omit_from_logs clears trace bytes; Debug never shows
   body bytes. *)
type encoded_json_body = {
  bytes : string;
  private_json : string option;
  omit_from_logs : bool;
}

let encoded_json_trace_bytes body =
  if body.omit_from_logs then ""
  else
    match body.private_json with
    | Some private_ -> private_
    | None -> body.bytes

type request_compression = Compression_none | Compression_zstd

(* prepare_wire_body decisions: JSON bodies get
   content-type application/json; zstd compression sets
   content-encoding zstd; private bodies are never
   compressed for replay safety in draft handling.
   Exact header insertion order is content-type then
   content-encoding. *)
let wire_body_headers ~is_json ~compression =
  (if is_json then [ ("content-type", "application/json") ] else [])
  @
  match compression with
  | Compression_none -> []
  | Compression_zstd -> [ ("content-encoding", "zstd") ]

(* RequestDraft: header updates are deferred until build
   against the selected client; extend_headers appends
   updates in order; prevent_body_redirects marks the
   request so redirect handling drops the body. *)
type header_update =
  | Header_set of string * header_value
  | Header_append of string * header_value
  | Header_remove of string

let apply_header_updates headers updates =
  List.fold_left
    (fun acc update ->
      match update with
      | Header_set (name, value) ->
          List.filter
            (fun (n, _) ->
              String.lowercase_ascii n
              <> String.lowercase_ascii name)
            acc
          @ [ (name, value) ]
      | Header_append (name, value) -> acc @ [ (name, value) ]
      | Header_remove name ->
          List.filter
            (fun (n, _) ->
              String.lowercase_ascii n
              <> String.lowercase_ascii name)
            acc)
    headers updates

(* apply_default_headers: defaults fill only absent
   names (client.rs). *)
let apply_default_headers headers defaults =
  let present =
    List.map (fun (n, _) -> String.lowercase_ascii n) headers
  in
  headers
  @ List.filter
      (fun (n, _) ->
        not (List.mem (String.lowercase_ascii n) present))
      defaults

(* Bearer auth header construction (request_builder.rs):
   value is marked sensitive. *)
let bearer_auth_header token =
  ("authorization", { bytes = "Bearer " ^ token; sensitive = true })

(* ============================================================ *)
(* 13. windows_proxy_auth.rs decisions                          *)
(* ============================================================ *)

(* can_authenticate_route + connect_windows_proxy shape:
   only https targets through an http proxy route can
   use SSPI pipe authentication; the pipe is a loopback
   listener the reqwest client dials as its proxy. *)
type windows_proxy_tls_kind = Win_proxy_tls_default | Win_proxy_tls_custom

let can_authenticate_route ~target_scheme ~route_is_proxy
    ~proxy_scheme =
  target_scheme = "https" && route_is_proxy
  && proxy_scheme = "http"

let windows_proxy_connect_steps =
  [ "resolve proxy host";
    "tcp connect to proxy";
    "CONNECT target authority";
    "read 407 challenge";
    "SSPI negotiate token exchange";
    "open loopback pipe listener";
    "hand pipe address to client builder" ]

(* Registration for the verify pass: surfaces whose
   byte-identity needs a live transport post-hard-rule. *)
let live_verify_surfaces =
  [ "custom CA bundle registration against reqwest/rustls";
    "native root load coalescing under concurrency";
    "route pool client reuse by resolved route";
    "tls backend fallback remember/evict";
    "chatgpt cookie jar scope and expiry";
    "network policy permit revocation during streaming" ]
