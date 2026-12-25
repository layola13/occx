(* HTTP client policy surface, second-pass breadth.
   Upstream: http-client/src/{lib,openai_headers,chatgpt_hosts,
   openai_endpoints,outbound_proxy,network_policy,header_map,
   custom_ca,request,response,transport,client_builder,
   chatgpt_routing_affinity,chatgpt_cloudflare_cookies,
   native_roots,client_tls,tls_backend_fallback,
   route_aware_redirect,route_aware_client_pool}.rs.
   Reuse: the actual sending engine is ococ sqrequest (no
   opencode semantics in its frame contract, already wired in
   Codex_transport); proxy env honoring inside sqrequest matches
   fetch semantics. This module transcribes the codex policy
   layer that decides routes/hosts/headers before sending.
   Windows/macOS upstream files (outbound_proxy/{windows,
   macos}.rs, windows_proxy_auth.rs, windows_tls.rs) are
   transcribed in Codex_platform_proxy over an OS-primitive
   record; this module keeps the shared policy types. *)

(* ---------- minimal URL split (url crate surface used here) -- *)

type url_parts = {
  scheme : string;
  username : string;
  password : string option;
  host : string option;
  port : int option;
  path : string;
  query : string option;
  fragment : string option;
}

let parse_url value =
  (* url crate: strip ASCII tab/LF/CR anywhere, trim leading
     and trailing C0 control or space. *)
  let value =
    let stripped =
      String.concat ""
        (List.filter_map
           (fun c ->
             if c = '\t' || c = '\n' || c = '\r' then None
             else Some (String.make 1 c))
           (List.init (String.length value) (String.get value)))
    in
    let n = String.length stripped in
    let i = ref 0 in
    while !i < n && Char.code stripped.[!i] <= 0x20 do
      incr i
    done;
    let j = ref (n - 1) in
    while !j >= !i && Char.code stripped.[!j] <= 0x20 do
      decr j
    done;
    if !j < !i then "" else String.sub stripped !i (!j - !i + 1)
  in
  let find_sub s sub =
    let n = String.length s and m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub s i m = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_sub value "://" with
  | None -> None
  | Some i ->
      let scheme = String.lowercase_ascii (String.sub value 0 i) in
      let scheme_ok =
        scheme <> ""
        && scheme.[0] >= 'a' && scheme.[0] <= 'z'
        && List.for_all
             (fun c ->
               (c >= 'a' && c <= 'z')
               || (c >= '0' && c <= '9')
               || c = '+' || c = '-' || c = '.')
             (List.init (String.length scheme) (String.get scheme))
      in
      if not scheme_ok then None
      else
        let rest =
          String.sub value (i + 3) (String.length value - i - 3)
        in
        let rest, fragment =
          match String.index_opt rest '#' with
          | Some j ->
              ( String.sub rest 0 j,
                Some (String.sub rest (j + 1) (String.length rest - j - 1)) )
          | None -> (rest, None)
        in
        let rest, query =
          match String.index_opt rest '?' with
          | Some j ->
              ( String.sub rest 0 j,
                Some (String.sub rest (j + 1) (String.length rest - j - 1)) )
          | None -> (rest, None)
        in
        let authority, path =
          match String.index_opt rest '/' with
          | Some j ->
              ( String.sub rest 0 j,
                String.sub rest j (String.length rest - j) )
          | None -> (rest, "")
        in
        let username, password, hostport =
          match String.rindex_opt authority '@' with
          | Some j ->
              let userinfo = String.sub authority 0 j in
              let hp =
                String.sub authority (j + 1)
                  (String.length authority - j - 1)
              in
              (match String.index_opt userinfo ':' with
              | Some k ->
                  ( String.sub userinfo 0 k,
                    Some
                      (String.sub userinfo (k + 1)
                         (String.length userinfo - k - 1)),
                    hp )
              | None -> (userinfo, None, hp))
          | None -> ("", None, authority)
        in
        let host, port =
          if hostport <> "" && hostport.[0] = '[' then
            match String.index_opt hostport ']' with
            | Some j ->
                let h = String.sub hostport 1 (j - 1) in
                let rest =
                  String.sub hostport (j + 1)
                    (String.length hostport - j - 1)
                in
                if rest = "" then (Some h, None)
                else if rest.[0] = ':' then
                  ( Some h,
                    int_of_string_opt
                      (String.sub rest 1 (String.length rest - 1)) )
                else (Some h, None)
            | None -> (None, None)
          else
            match String.rindex_opt hostport ':' with
            | Some j ->
                let port_text =
                  String.sub hostport (j + 1)
                    (String.length hostport - j - 1)
                in
                ( Some (String.sub hostport 0 j),
                  if
                    port_text <> ""
                    && List.for_all
                         (fun c -> c >= '0' && c <= '9')
                         (List.init (String.length port_text)
                            (String.get port_text))
                  then int_of_string_opt port_text
                  else None )
            | None ->
                ((if hostport = "" then None else Some hostport), None)
        in
        let host =
          Option.map String.lowercase_ascii host
        in
        let host =
          match host with
          | Some "" -> None
          | Some h
            when List.exists
                   (fun c -> Char.code c <= 0x20)
                   (List.init (String.length h) (String.get h)) ->
              None
          | other -> other
        in
        let port =
          match port with Some n when n > 65535 -> None | other -> other
        in
        Some
          { scheme; username; password; host; port; path; query; fragment }

(* Upstream classifies by parsed host kind: Domain localhost
   (ASCII case-insensitive), Ipv4 is_loopback (127.0.0.0/8),
   Ipv6 is_loopback (::1 only).  The url crate also normalizes
   IPv4 number forms (127.1, 0x7f.1, 2130706433) before the
   check, so those forms count here too; a dotted string that
   merely starts with 127. does not. *)
let is_loopback_host host =
  let host = String.lowercase_ascii host in
  if host = "localhost" || host = "::1" || host = "0:0:0:0:0:0:0:1" then
    true
  else
    let parse_number part =
      if part = "" then None
      else
        let radix, digits =
          if
            String.length part > 2
            && String.sub part 0 2 = "0x"
          then (16, String.sub part 2 (String.length part - 2))
          else if String.length part >= 2 && part.[0] = '0' then
            (8, String.sub part 1 (String.length part - 1))
          else (10, part)
        in
        if digits = "" then Some 0L
        else
          let digit_value c =
            if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
            else if c >= 'a' && c <= 'f' then
              Some (Char.code c - Char.code 'a' + 10)
            else None
          in
          let rec go i acc =
            if i = String.length digits then Some acc
            else
              match digit_value digits.[i] with
              | Some d when d < radix ->
                  let acc =
                    Int64.add
                      (Int64.mul acc (Int64.of_int radix))
                      (Int64.of_int d)
                  in
                  if acc > 0xFFFFFFFFL then None else go (i + 1) acc
              | _ -> None
          in
          go 0 0L
    in
    let parts = String.split_on_char '.' host in
    let parts =
      match List.rev parts with
      | "" :: rest when List.length parts > 1 -> List.rev rest
      | _ -> parts
    in
    let count = List.length parts in
    if count < 1 || count > 4 then false
    else
      let numbers = List.map parse_number parts in
      if List.exists (fun n -> n = None) numbers then false
      else
        let numbers = List.filter_map (fun n -> n) numbers in
        let rec prefix_ok = function
          | [] | [ _ ] -> true
          | n :: rest -> n <= 255L && prefix_ok rest
        in
        let last = List.nth numbers (count - 1) in
        prefix_ok numbers
        && last < Int64.shift_left 1L (8 * (5 - count))
        &&
        let first =
          if count = 1 then
            Int64.shift_right_logical last 24
          else List.hd numbers
        in
        first = 127L

(* ---------- lib.rs validate_endpoint_url ---------- *)

let validate_endpoint_url value field =
  match parse_url value with
  | None -> Error (Printf.sprintf "invalid %s URL" field)
  | Some url ->
      let loopback =
        match url.host with Some h -> is_loopback_host h | None -> false
      in
      if
        url.host = None || url.username <> "" || url.password <> None
        || url.fragment <> None
        || not
             (url.scheme = "https" || (url.scheme = "http" && loopback))
      then
        Error
          (Printf.sprintf
             "%s must use HTTPS (or loopback HTTP), without userinfo or a \
              fragment"
             field)
      else Ok url

let validate_https_endpoint_url value field =
  match validate_endpoint_url value field with
  | Ok url when url.scheme = "https" -> Ok url
  | _ ->
      Error
        (Printf.sprintf "%s URLs must use HTTPS without userinfo or fragments"
           field)

(* ---------- openai_headers.rs ---------- *)

let chatgpt_account_id_header = "chatgpt-account-id"
let openai_agent_assertion_header = "x-openai-agent-assertion"
let openai_fedramp_header = "x-openai-fedramp"

let runtime_auth_headers =
  [
    "authorization";
    openai_agent_assertion_header;
    chatgpt_account_id_header;
    openai_fedramp_header;
  ]

let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

(* ---------- chatgpt_hosts.rs ---------- *)

(* chatgpt_hosts.rs: exact hosts, or ends_with a subdomain
   suffix (the bare suffix itself also ends with it). *)
let is_allowed_chatgpt_host host =
  List.mem host [ "chatgpt.com"; "chat.openai.com"; "chatgpt-staging.com" ]
  || List.exists
       (fun suffix ->
         String.length host >= String.length suffix
         && String.sub host
              (String.length host - String.length suffix)
              (String.length suffix)
            = suffix)
       [ ".chatgpt.com"; ".chatgpt-staging.com" ]

(* ---------- openai_endpoints.rs ---------- *)

type openai_destination = Supported | Unsupported | Other

let supported_openai_hosts =
  [
    "api.openai.com";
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
    "api.openai-staging.com";
  ]

let classify_openai_api_url destination =
  match parse_url destination with
  | None -> Other
  | Some url -> (
      match url.host with
      | None -> Other
      | Some raw_host ->
          let host =
            let h = raw_host in
            if h <> "" && h.[String.length h - 1] = '.' then
              String.sub h 0 (String.length h - 1)
            else h
          in
          let openai_owned =
            (* upstream trims every trailing dot for the owned
               check, while the supported-host check above
               strips only one *)
            let trimmed =
              let rec strip s =
                if s <> "" && s.[String.length s - 1] = '.' then
                  strip (String.sub s 0 (String.length s - 1))
                else s
              in
              strip host
            in
            List.exists
              (fun domain ->
                trimmed = domain
                ||
                let n = String.length trimmed and m = String.length domain in
                n > m
                && String.sub trimmed (n - m) m = domain
                && trimmed.[n - m - 1] = '.')
              [
                "openai.com";
                "openai.org";
                "openai-staging.com";
                "chatgpt.com";
                "chatgpt-staging.com";
              ]
          in
          if not openai_owned then Other
          else
            let supported_host =
              List.mem host supported_openai_hosts
              || is_allowed_chatgpt_host host
            in
            let port = Option.value url.port ~default:443 in
            if
              supported_host && url.scheme = "https" && port = 443
              && url.username = "" && url.password = None
            then Supported
            else Unsupported)

let is_openai_api_url destination =
  classify_openai_api_url destination = Supported

(* ---------- outbound_proxy.rs ---------- *)

type client_route_class = Auth | Api | Web_socket | Other_route

let client_route_class_to_string = function
  | Auth -> "auth"
  | Api -> "api"
  | Web_socket -> "wss"
  | Other_route -> "other"

type route_failure_class =
  | Proxy_resolution_unavailable
  | Connect_timeout
  | Proxy_authentication_required
  | Tls_error
  | Invalid_proxy_config
  | Unsupported_proxy_scheme
  | Resolver_error

let route_failure_class_to_string = function
  | Proxy_resolution_unavailable -> "proxy_resolution_unavailable"
  | Connect_timeout -> "connect_timeout"
  | Proxy_authentication_required -> "proxy_407"
  | Tls_error -> "tls_error"
  | Invalid_proxy_config -> "invalid_proxy_config"
  | Unsupported_proxy_scheme -> "unsupported_proxy_scheme"
  | Resolver_error -> "resolver_error"

type outbound_proxy_policy = Reqwest_default | Respect_system_proxy

type outbound_proxy_route =
  | Transport_default
  | Direct
  | Proxy of { url : string; no_proxy : string option }

(* Debug redaction verbatim: proxy URLs may carry credentials. *)
let outbound_proxy_route_debug = function
  | Transport_default -> "TransportDefault"
  | Direct -> "Direct"
  | Proxy _ -> "Proxy { url: \"<redacted>\", no_proxy: \"<redacted>\" }"

let system_proxy_success_cache_ttl_seconds = 60
let system_proxy_unavailable_cache_ttl_seconds = 5
let system_proxy_cache_max_entries = 256

(* proxy_env_value verbatim: upper.or(lower).filter(non-empty).
   No trimming, and an empty upper value does not fall through
   to the lowercase name (the filter runs after the or). *)
let proxy_env_value getenv name =
  let value =
    match getenv name with
    | Some _ as v -> v
    | None -> getenv (String.lowercase_ascii name)
  in
  match value with Some v when v <> "" -> Some v | _ -> None

type env_proxy_kind = Env_http | Env_https | Env_secure_websocket | Env_other

let env_proxy_kind_of_url request_url =
  match parse_url request_url with
  | Some { scheme = "http"; _ } | Some { scheme = "ws"; _ } -> Env_http
  | Some { scheme = "https"; _ } -> Env_https
  | Some { scheme = "wss"; _ } -> Env_secure_websocket
  | _ -> Env_other

let resolve_env_proxy_route getenv kind =
  let first names =
    List.find_map (fun n -> proxy_env_value getenv n) names
  in
  let proxy_url =
    match kind with
    | Env_https -> first [ "HTTPS_PROXY"; "ALL_PROXY" ]
    | Env_secure_websocket ->
        first [ "HTTPS_PROXY"; "HTTP_PROXY"; "ALL_PROXY" ]
    | Env_http -> first [ "HTTP_PROXY"; "ALL_PROXY" ]
    | Env_other -> first [ "ALL_PROXY" ]
  in
  match proxy_url with
  | Some url -> Proxy { url; no_proxy = proxy_env_value getenv "NO_PROXY" }
  | None -> Direct

(* Linux-platform resolve: system discovery is Unavailable
   upstream off macOS/Windows, so the env route decides. The
   full cached system-decision path is
   Codex_platform_proxy.resolve_proxy_route. Origin gate
   verbatim: ws/wss resolve as http/https, and a scheme with
   no default port and no explicit port is Direct. *)
let resolve_proxy_route ?(getenv = Sys.getenv_opt) policy request_url =
  match policy with
  | Reqwest_default -> Transport_default
  | Respect_system_proxy ->
      let resolution_url =
        let swap from_prefix to_prefix =
          let n = String.length from_prefix in
          if String.length request_url >= n
             && String.sub request_url 0 n = from_prefix
          then
            Some
              (to_prefix
              ^ String.sub request_url n (String.length request_url - n))
          else None
        in
        match swap "wss://" "https://" with
        | Some u -> u
        | None -> (
            match swap "ws://" "http://" with
            | Some u -> u
            | None -> request_url)
      in
      (match parse_url resolution_url with
      | Some u
        when u.host <> None
             && (u.port <> None
                || List.mem u.scheme [ "http"; "ws"; "https"; "wss" ]) ->
          resolve_env_proxy_route getenv (env_proxy_kind_of_url request_url)
      | _ -> Direct)

type http_client_factory = {
  outbound_proxy_policy : outbound_proxy_policy;
  system_proxy_fallback : bool;
  protect_sensitive_headers : bool;
}

let http_client_factory policy =
  {
    outbound_proxy_policy = policy;
    system_proxy_fallback = false;
    protect_sensitive_headers = false;
  }

(* ---------- network_policy.rs ---------- *)

type destination_policy =
  | Unrestricted
  | Restricted of { allowed_hosts : string list }

type network_policy_denied =
  | Unavailable
  | Destination_denied
  | Revoked
  | Unsupported_transport

let network_policy_denied_to_string = function
  | Unavailable -> "application network policy is unavailable"
  | Destination_denied -> "destination denied by application network policy"
  | Revoked -> "application network permission was revoked"
  | Unsupported_transport ->
      "this SDK transport is disabled by application network restrictions"

let destination_policy_allows policy url =
  match policy with
  | Unrestricted -> true
  | Restricted { allowed_hosts } -> (
      match parse_url url with
      | Some u when u.scheme = "https" || u.scheme = "wss" -> (
          match u.host with
          | Some host ->
              let host =
                if host <> "" && host.[String.length host - 1] = '.' then
                  String.sub host 0 (String.length host - 1)
                else host
              in
              List.mem host allowed_hosts
          | None -> false)
      | _ -> false)

(* ---------- header_map.rs ---------- *)

let request_id_headers =
  [
    ("request_id", "x-request-id");
    ("oai_request_id", "x-oai-request-id");
    ("openai_request_id", "x-openai-request-id");
    ("ms_request_id", "x-ms-request-id");
    ("cf_ray", "cf-ray");
  ]

(* HeaderValue::to_str: only visible ASCII is readable; an
   unreadable first value is absent, not skipped for a later
   occurrence (header_map.rs text()). *)
let header_text headers name =
  match
    List.find_map
      (fun (k, v) ->
        if String.lowercase_ascii k = name then Some v else None)
      headers
  with
  | Some v
    when String.for_all
           (fun c -> let code = Char.code c in code >= 33 && code <= 126)
           v ->
      Some v
  | _ -> None

let request_id_value headers name =
  match header_text headers name with
  | Some v when v <> "" -> Some v
  | _ -> None

let authorization_error headers =
  header_text headers "x-openai-authorization-error"

let encoded_error_json headers = header_text headers "x-error-json"
let active_limit headers = header_text headers "x-codex-active-limit"

let imagegen_request_id headers =
  request_id_value headers "x-codex-imagegen-request-id"

let preferred_request_id headers =
  List.find_map
    (fun name -> request_id_value headers name)
    [ "x-request-id"; "x-oai-request-id"; "x-openai-request-id";
      "x-ms-request-id" ]

let request_id_summary headers =
  let entries =
    List.filter_map
      (fun (_, name) ->
        match request_id_value headers name with
        | Some v -> Some (name ^ ": " ^ v)
        | None -> None)
      request_id_headers
  in
  match entries with [] -> "none" | _ -> String.concat ", " entries

(* copy_request_id_headers: all occurrences retained, grouped
   in REQUEST_IDS order under the canonical name. *)
let copy_request_id_headers headers =
  List.concat_map
    (fun (_, name) ->
      List.filter_map
        (fun (k, v) ->
          if String.lowercase_ascii k = name then Some (name, v) else None)
        headers)
    request_id_headers

(* ---------- custom_ca.rs ---------- *)

let codex_ca_cert_env = "CODEX_CA_CERTIFICATE"
let ssl_cert_file_env = "SSL_CERT_FILE"

let ca_cert_hint =
  "If you set CODEX_CA_CERTIFICATE or SSL_CERT_FILE, ensure it points to a \
   PEM file containing one or more CERTIFICATE blocks, or unset it to use \
   system roots."

(* Selected CA file: CODEX_CA_CERTIFICATE wins over SSL_CERT_FILE.
   sqrequest honours SQREQUEST_CA_FILE/SSL_CERT_FILE; the
   integrator maps the selection onto the subprocess env. *)
(* custom_ca.rs non_empty_path: exact name only (no lowercase
   variant), empty ignored, no trimming. *)
let selected_ca_file ?(getenv = Sys.getenv_opt) () =
  let non_empty_path name =
    match getenv name with Some v when v <> "" -> Some v | _ -> None
  in
  match non_empty_path codex_ca_cert_env with
  | Some path -> Some (path, codex_ca_cert_env)
  | None -> (
      match non_empty_path ssl_cert_file_env with
      | Some path -> Some (path, ssl_cert_file_env)
      | None -> None)

(* has_custom_trust: CODEX_CA_CERTIFICATE non-empty, or either
   SSL variable merely present (native loaders consult them). *)
let has_custom_trust ?(getenv = Sys.getenv_opt) () =
  (match getenv codex_ca_cert_env with
  | Some v -> v <> ""
  | None -> false)
  || getenv ssl_cert_file_env <> None
  || getenv "SSL_CERT_DIR" <> None

let ca_read_error path env_name source =
  Printf.sprintf "Failed to read CA certificate file %s selected by %s: %s. %s"
    path env_name source ca_cert_hint

let ca_load_error path env_name detail =
  Printf.sprintf
    "Failed to load CA certificates from %s selected by %s: %s. %s" path
    env_name detail ca_cert_hint

(* ---------- request.rs / response.rs / transport.rs ---------- *)

type request_compression = No_compression | Zstd

type request_body =
  | Json_body of Codex_json.t
  | Raw_body of string
  | No_body

type request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : request_body;
  compression : request_compression;
  timeout_ms : int64 option;
  response_body_limit_bytes : int64 option;
}

let request_new meth url =
  {
    meth;
    url;
    headers = [];
    body = No_body;
    compression = No_compression;
    timeout_ms = None;
    response_body_limit_bytes = None;
  }

(* zstd request compression: Codex_http_engine.prepare_body_for_send. *)

type http_response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

(* transport.rs bounded_response_bytes limit error wording is in
   Codex_retry.transport_error_to_string (ResponseTooLarge). *)

(* ---------- chatgpt_routing_affinity.rs ---------- *)

let routing_cookie_names = [ "__oailb"; "__cflb" ]
let routing_cookie_max_bytes = 8192

(* Capture routing cookies from Set-Cookie response headers:
   upstream from_response rejects the whole pin when either
   name is ambiguous (more than one occurrence) or oversized
   (>8192 bytes); the name is the trimmed text before the
   first '=' of the whole header value. *)
let capture_routing_cookies headers =
  let set_cookies =
    List.filter_map
      (fun (k, v) ->
        if String.lowercase_ascii k = "set-cookie" then Some v else None)
      headers
  in
  let rec collect names acc =
    match names with
    | [] -> List.rev acc
    | name :: rest ->
        let matches =
          List.filter
            (fun cookie ->
              match String.index_opt cookie '=' with
              | Some i -> String.trim (String.sub cookie 0 i) = name
              | None -> false)
            set_cookies
        in
        (match matches with
        | [] -> collect rest acc
        | [ cookie ] ->
            if String.length cookie > routing_cookie_max_bytes then []
            else collect rest (cookie :: acc)
        | _ :: _ :: _ -> [])
  in
  collect routing_cookie_names []

(* ---------- client_builder.rs defaults ---------- *)

type http_client_builder = {
  default_headers : (string * string) list;
  follow_redirects : bool;
  connect_timeout_ms : int64 option;
  http2_prior_knowledge : bool;
  pool_idle_timeout : bool;
  request_logging : bool;
  chatgpt_cloudflare_cookie_store : bool;
}

let default_http_client_builder =
  {
    default_headers = [];
    follow_redirects = true;
    connect_timeout_ms = None;
    http2_prior_knowledge = false;
    pool_idle_timeout = true;
    request_logging = true;
    chatgpt_cloudflare_cookie_store = false;
  }

(* Redirect/TLS-fallback/route pool/native roots: Codex_http_engine. *)
