(* Completeness deepening round 5 (2026-12-24): root-supply and
   TLS shallow surface, second layer, semantic 1:1 at 52baeae.

   Round 2 (codex_provider_root_tls_semantics) transcribed the
   warning/TLS decision bodies; the supply chain that feeds them
   was still generic-engine shallow: who constructs the factory
   and builder the root hands down, in which order the reqwest
   builder arms apply, which terminal method a root call site
   reaches, how the route-aware pool caches clients per route
   and selects the rustls fallback, and how one pooled request
   executes (redirect loop, TLS retry, Windows proxy retry,
   remaining-timeout).  Those bodies are here as typed records
   and ordered plans:

   - utils/rustls-provider/src/lib.rs: ensure_rustls_crypto_
     provider Once state machine (aws-lc-rs install, preinstalled
     provider preserved, required ECDSA P-521/SHA-512 scheme
     assertion with verbatim panic wording).
   - http-client/src/outbound_proxy.rs root supply: ClientRoute
     Class / RouteFailureClass Display, OutboundProxyPolicy,
     OutboundProxyRoute Debug redaction, HttpClientFactory
     construction/mutators/equality/Debug, reuse_key gate ladder
     (policy, custom trust, Windows env completeness, macOS
     reusable_default_proxy + platform trust), resolve_proxy_
     route / resolve_proxy_route_async / cached_proxy_route,
     EnvProxyKind + proxy_resolution_url, env proxy precedence,
     route_from_system_decision, RequestOrigin parse, system-
     proxy cache (60s/5s TTL, 256 cap, expiry eviction, sha256
     cache key), no_proxy matching incl. wildcard, proxy-list
     token grammar, proxy_env_value, BuildRouteAwareHttpClient
     Error wording + io conversion, configure_builder_for_
     resolved_route / configure_concrete_proxy /
     build_reqwest_client_for_route.
   - http-client/src/client_builder.rs: HttpClientBuilder full
     state and Default, every with_* arm, base_reqwest_builder
     arm order (reuse-key no_proxy, unix socket, windows pipe,
     pool idle, h2 prior knowledge, keepalive, TLS backend arm
     incl. identity forcing rustls, explicit root replacing
     built-in roots, identity https_only, redirect policy,
     connect timeout, cookie store), into_reqwest_parts,
     reqwest_builder proxy routing, and the terminal methods
     build_client / build_client_without_request_logging /
     build_with_tls / build_with_macos_rustls /
     build_respecting_outbound_proxy_policy /
     build_for_resolved_route / build_direct / the two
     deprecated custom-CA fallback terminals incl. reuse-key
     fallback marking and the fallback-of-fallback ladder.
   - http-client/src/route_aware_client_pool.rs: pool state,
     constructors, CustomCaFallback / SelectedTlsBackend,
     MAX_CACHED_ROUTES eviction, client_for_url selection order
     (direct/legacy-direct route pin, unix-socket identity
     eviction, rustls-cache hit, route cache hit, double-checked
     build, policy x fallback build matrix), follows_redirects_
     manually, client_builder_for_route, rustls_client_for_
     route, RouteAwareClientPoolError / RouteAwareRequestError
     wording, failure_class source-chain scan, status/timeout/
     connect/builder/body/request predicates, without_url.
   - route_aware_client_pool/execution.rs: send permit order,
     per-hop decisions (proxy-authorization removal on unix
     socket and on route change, private-body redirect
     prevention on hop 0 only, manual-redirect logging split),
     redirect loop gates (scheme, MAX_REDIRECTS, same-origin-
     only), retry_with_rustls gate ladder and remember rule
     (Windows pipe destinations never enter the route cache),
     retry_windows_proxy gate ladder, windows_proxy_client,
     set_remaining_timeout.

   Effectful construction (reqwest/rustls/platform proxy APIs)
   stays with the wiring modules; every decision those calls
   depend on is computed here, with build outcomes injected so
   the ladders are executable.  Copy complete first; literals
   and error wording verbatim. *)

module J = Codex_json

(* ---------- small string helpers (copy-style) ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0

let lower = String.lowercase_ascii

let trim = String.trim

let split_ws s =
  s |> String.split_on_char ' ' |> List.concat_map (String.split_on_char '\t')
  |> List.filter (fun p -> p <> "")

let hex_of_bytes s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

(* ---------- utils/rustls-provider/src/lib.rs ---------- *)

let required_signature_scheme = "ECDSA_NISTP521_SHA512"

type rustls_provider_state =
  | Provider_not_installed
  | Provider_installed_by_codex of string list (* supported schemes *)
  | Provider_preinstalled_by_host

type ensure_rustls_outcome =
  | Ensure_installed_aws_lc_rs
  | Ensure_preserved_preinstalled
  | Ensure_panic of string
  | Ensure_already_ran

(* Once::call_once body: install aws-lc-rs; on error (a provider is
   already installed by an embedded host) return silently; then the
   installed provider must exist and support the required scheme. *)
let ensure_rustls_crypto_provider_once ~install_result ~installed_schemes =
  match install_result with
  | Error () -> Ensure_preserved_preinstalled
  | Ok () -> (
      match installed_schemes with
      | None ->
          Ensure_panic
            "aws-lc-rs rustls crypto provider should be installed"
      | Some schemes ->
          if List.mem required_signature_scheme schemes then
            Ensure_installed_aws_lc_rs
          else
            Ensure_panic
              ("installed rustls crypto provider must support "
              ^ required_signature_scheme))

type rustls_provider_once = { mutable ran : bool }

let rustls_provider_once_create () = { ran = false }

let ensure_rustls_crypto_provider once ~install_result ~installed_schemes =
  if once.ran then Ensure_already_ran
  else begin
    once.ran <- true;
    ensure_rustls_crypto_provider_once ~install_result ~installed_schemes
  end

let provider_supports_required_signature_scheme schemes =
  List.mem required_signature_scheme schemes

(* ---------- outbound_proxy.rs: classes, policy, route ---------- *)

type client_route_class = Auth | Api | Web_socket | Other

let client_route_class_display = function
  | Auth -> "auth"
  | Api -> "api"
  | Web_socket -> "wss"
  | Other -> "other"

let client_route_class_debug = function
  | Auth -> "Auth"
  | Api -> "Api"
  | Web_socket -> "WebSocket"
  | Other -> "Other"

type route_failure_class =
  | Proxy_resolution_unavailable
  | Connect_timeout
  | Proxy_authentication_required
  | Tls_error
  | Invalid_proxy_config
  | Unsupported_proxy_scheme
  | Resolver_error

let route_failure_class_display = function
  | Proxy_resolution_unavailable -> "proxy_resolution_unavailable"
  | Connect_timeout -> "connect_timeout"
  | Proxy_authentication_required -> "proxy_407"
  | Tls_error -> "tls_error"
  | Invalid_proxy_config -> "invalid_proxy_config"
  | Unsupported_proxy_scheme -> "unsupported_proxy_scheme"
  | Resolver_error -> "resolver_error"

type outbound_proxy_policy = Reqwest_default | Respect_system_proxy

type macos_system_proxy_configuration =
  | Macos_automatic
  | Macos_manual
  | Macos_direct
  | Macos_unavailable

type outbound_proxy_route =
  | Route_transport_default
  | Route_direct
  | Route_proxy of { url : string; no_proxy : string option }

(* Proxy URLs and no-proxy settings are redacted from Debug. *)
let outbound_proxy_route_debug = function
  | Route_transport_default -> "TransportDefault"
  | Route_direct -> "Direct"
  | Route_proxy _ ->
      "Proxy { url: \"<redacted>\", no_proxy: \"<redacted>\" }"

type proxy_routing = Proxy_transport_default | Proxy_direct

let proxy_routing_name = function
  | Proxy_transport_default -> "transport_default"
  | Proxy_direct -> "direct"

(* ---------- outbound_proxy.rs: HttpClientFactory root supply ---------- *)

type http_client_factory = {
  factory_policy : outbound_proxy_policy;
  factory_system_proxy_fallback : bool;
  factory_protect_sensitive_headers : bool;
  (* configured cookies of the ChatGPT cookie store, if any *)
  factory_chatgpt_cookies : string list option;
  factory_network_policy : string;
}

let http_client_factory_new policy =
  {
    factory_policy = policy;
    factory_system_proxy_fallback = false;
    factory_protect_sensitive_headers = false;
    factory_chatgpt_cookies = None;
    factory_network_policy = "unmanaged";
  }

let factory_with_sensitive_header_protection f =
  { f with factory_protect_sensitive_headers = true }

let factory_protects_sensitive_headers f =
  f.factory_protect_sensitive_headers

let factory_with_network_policy f policy =
  { f with factory_network_policy = policy }

let factory_network_policy f = f.factory_network_policy

let factory_with_outbound_proxy_policy f policy =
  { f with factory_policy = policy }

let factory_with_system_proxy_fallback f =
  { f with factory_system_proxy_fallback = true }

let factory_allows_system_proxy_fallback f =
  f.factory_system_proxy_fallback && f.factory_policy = Reqwest_default

(* Empty cookie iterator leaves no store. *)
let factory_with_chatgpt_cookies f cookies =
  {
    f with
    factory_chatgpt_cookies =
      (if cookies = [] then None else Some cookies);
  }

let factory_chatgpt_cookie_store f = f.factory_chatgpt_cookies

let factory_outbound_proxy_policy f = f.factory_policy

(* PartialEq compares configured cookies, not store identity. *)
let http_client_factory_equal a b =
  a.factory_policy = b.factory_policy
  && a.factory_system_proxy_fallback = b.factory_system_proxy_fallback
  && a.factory_protect_sensitive_headers
     = b.factory_protect_sensitive_headers
  && a.factory_network_policy = b.factory_network_policy
  && a.factory_chatgpt_cookies = b.factory_chatgpt_cookies

let http_client_factory_debug_fields =
  [
    "outbound_proxy_policy";
    "system_proxy_fallback";
    "protect_sensitive_headers";
    "network_policy";
  ]

(* ---------- outbound_proxy.rs: env source ---------- *)

(* proxy_env_value: upper-case first, then lower-case, empty ignored. *)
let proxy_env_value env upper =
  let get name = List.assoc_opt name env in
  match get upper with
  | Some v when v <> "" -> Some v
  | _ -> (
      match get (lower upper) with
      | Some v when v <> "" -> Some v
      | _ -> None)

(* ---------- outbound_proxy.rs: reuse key ---------- *)

type http_client_reuse_key = {
  reuse_proxy : proxy_routing;
  reuse_trust : string option; (* macOS PlatformTrust rendering *)
  mutable reuse_fallback_set : bool;
}

(* macOS reusable_default_proxy: both HTTP(S)_PROXY configured ->
   transport default; any partial override (incl. ALL_PROXY) ->
   None; none configured -> Direct iff manual proxies disabled. *)
let reusable_default_proxy env ~manual_proxies_disabled =
  let configured name = proxy_env_value env name <> None in
  let http = configured "HTTP_PROXY" in
  let https = configured "HTTPS_PROXY" in
  if http && https then Some Proxy_transport_default
  else if http || https || configured "ALL_PROXY" then None
  else
    match manual_proxies_disabled with
    | Some true -> Some Proxy_direct
    | Some false | None -> None

type reuse_key_platform =
  | Reuse_platform_other
  | Reuse_platform_windows
  | Reuse_platform_macos of {
      manual_proxies_disabled : bool option;
      platform_trust : string option;
    }

(* reuse_key gate ladder, upstream order. *)
let factory_reuse_key factory ~has_custom_trust ~env ~platform =
  if
    factory.factory_policy <> Reqwest_default || has_custom_trust
  then None
  else
    match platform with
    | Reuse_platform_windows ->
        if
          List.exists
            (fun name -> proxy_env_value env name = None)
            [ "HTTP_PROXY"; "HTTPS_PROXY"; "NO_PROXY" ]
        then None
        else
          Some
            {
              reuse_proxy = Proxy_transport_default;
              reuse_trust = None;
              reuse_fallback_set = false;
            }
    | Reuse_platform_macos { manual_proxies_disabled; platform_trust } -> (
        match
          ( reusable_default_proxy env ~manual_proxies_disabled,
            platform_trust )
        with
        | Some proxy, Some trust ->
            Some
              {
                reuse_proxy = proxy;
                reuse_trust = Some trust;
                reuse_fallback_set = false;
              }
        | _ -> None)
    | Reuse_platform_other ->
        Some
          {
            reuse_proxy = Proxy_transport_default;
            reuse_trust = None;
            reuse_fallback_set = false;
          }

(* ---------- outbound_proxy.rs: route resolution ---------- *)

type env_proxy_kind = Env_http | Env_https | Env_secure_websocket | Env_other

let scheme_of_url url =
  match String.index_opt url ':' with
  | None -> None
  | Some i ->
      let scheme = lower (String.sub url 0 i) in
      if scheme = "" then None else Some scheme

let env_proxy_kind_of_request_url url =
  match scheme_of_url url with
  | Some ("http" | "ws") -> Env_http
  | Some "https" -> Env_https
  | Some "wss" -> Env_secure_websocket
  | Some _ | None -> Env_other

let proxy_resolution_url url =
  if starts_with "wss://" url then
    "https://" ^ String.sub url 6 (String.length url - 6)
  else if starts_with "ws://" url then
    "http://" ^ String.sub url 5 (String.length url - 5)
  else url

type request_origin = {
  origin_scheme : string;
  origin_host : string;
  origin_port : int;
}

(* RequestOrigin::parse over http::Uri: scheme and host required,
   host brackets trimmed and lowercased, default port by scheme. *)
let request_origin_parse url =
  match scheme_of_url url with
  | None -> None
  | Some scheme -> (
      let rest =
        match String.index_opt url ':' with
        | Some i -> String.sub url (i + 1) (String.length url - i - 1)
        | None -> ""
      in
      if not (starts_with "//" rest) then None
      else
        let authority =
          let s = String.sub rest 2 (String.length rest - 2) in
          let cut =
            List.fold_left
              (fun acc c ->
                match String.index_opt s c with
                | Some i -> min acc i
                | None -> acc)
              (String.length s) [ '/'; '?'; '#' ]
          in
          String.sub s 0 cut
        in
        let authority =
          match String.rindex_opt authority '@' with
          | Some i ->
              String.sub authority (i + 1)
                (String.length authority - i - 1)
          | None -> authority
        in
        let host, port =
          if starts_with "[" authority then
            match String.index_opt authority ']' with
            | Some i ->
                let host = String.sub authority 1 (i - 1) in
                let tail =
                  String.sub authority (i + 1)
                    (String.length authority - i - 1)
                in
                if starts_with ":" tail then
                  ( host,
                    int_of_string_opt
                      (String.sub tail 1 (String.length tail - 1)) )
                else (host, None)
            | None -> (authority, None)
          else
            match String.rindex_opt authority ':' with
            | Some i -> (
                match
                  int_of_string_opt
                    (String.sub authority (i + 1)
                       (String.length authority - i - 1))
                with
                | Some p -> (String.sub authority 0 i, Some p)
                | None -> (authority, None))
            | None -> (authority, None)
        in
        let host = lower host in
        if host = "" then None
        else
          let port =
            match port with
            | Some p -> Some p
            | None -> (
                match scheme with
                | "http" | "ws" -> Some 80
                | "https" | "wss" -> Some 443
                | _ -> None)
          in
          match port with
          | None -> None
          | Some port ->
              Some
                {
                  origin_scheme = scheme;
                  origin_host = host;
                  origin_port = port;
                })

type system_proxy_decision =
  | System_direct
  | System_proxy of string
  | System_unavailable of route_failure_class

let resolve_env_proxy_route env kind =
  let value name = proxy_env_value env name in
  let first_some = List.find_map (fun x -> x) in
  let proxy_url =
    match kind with
    | Env_https -> first_some [ value "HTTPS_PROXY"; value "ALL_PROXY" ]
    | Env_secure_websocket ->
        first_some
          [ value "HTTPS_PROXY"; value "HTTP_PROXY"; value "ALL_PROXY" ]
    | Env_http -> first_some [ value "HTTP_PROXY"; value "ALL_PROXY" ]
    | Env_other -> value "ALL_PROXY"
  in
  match proxy_url with
  | Some url ->
      Route_proxy { url; no_proxy = proxy_env_value env "NO_PROXY" }
  | None -> Route_direct

let route_from_system_decision env kind = function
  | System_direct -> Route_direct
  | System_proxy url -> Route_proxy { url; no_proxy = None }
  | System_unavailable _ -> resolve_env_proxy_route env kind

let resolve_proxy_route_with env ~request_url ~policy ~resolve_system =
  if policy = Reqwest_default then Route_transport_default
  else
    let kind = env_proxy_kind_of_request_url request_url in
    let url = proxy_resolution_url request_url in
    match request_origin_parse url with
    | None -> Route_direct
    | Some origin ->
        route_from_system_decision env kind (resolve_system url origin)

type resolve_proxy_route_async_plan =
  | Async_route_transport_default
  | Async_route_cached of outbound_proxy_route
  | Async_route_sync_resolve
  | Async_route_blocking_permit (* windows/macos single permit *)

let resolve_proxy_route_async_plan factory ~request_url:_ ~cached_route
    ~platform_windows_or_macos =
  if factory.factory_policy = Reqwest_default then
    Async_route_transport_default
  else
    match cached_route with
    | Some route -> Async_route_cached route
    | None ->
        if platform_windows_or_macos then Async_route_blocking_permit
        else Async_route_sync_resolve

let async_system_proxy_resolution_permit_count = 1

(* cached_proxy_route: unparseable origin caches as Direct. *)
let cached_proxy_route env ~request_url ~cached_decision =
  let kind = env_proxy_kind_of_request_url request_url in
  let url = proxy_resolution_url request_url in
  if request_origin_parse url = None then Some Route_direct
  else
    Option.map (route_from_system_decision env kind) cached_decision

(* ---------- outbound_proxy.rs: system-proxy decision cache ---------- *)

let system_proxy_success_cache_ttl_secs = 60
let system_proxy_unavailable_cache_ttl_secs = 5
let system_proxy_cache_max_entries = 256

let system_proxy_cache_key request_url =
  hex_of_bytes
    (Codex_encoding_utilities.sha256
       ("system-proxy-cache-v1\000" ^ request_url))

type cached_system_proxy_decision = {
  cached_decision : system_proxy_decision;
  cached_expires_at : float;
}

type system_proxy_cache = (string * cached_system_proxy_decision) list

let cached_system_proxy_decision_from_cache cache ~key ~now =
  match List.assoc_opt key cache with
  | Some cached when cached.cached_expires_at > now ->
      (cache, Some cached.cached_decision)
  | Some _ -> (List.remove_assoc key cache, None)
  | None -> (cache, None)

let insert_system_proxy_cache_entry cache ~key ~decision ~now =
  let ttl =
    match decision with
    | System_direct | System_proxy _ ->
        float_of_int system_proxy_success_cache_ttl_secs
    | System_unavailable _ ->
        float_of_int system_proxy_unavailable_cache_ttl_secs
  in
  let cache =
    List.filter (fun (_, c) -> c.cached_expires_at > now) cache
  in
  let cache =
    if
      List.length cache >= system_proxy_cache_max_entries
      && not (List.mem_assoc key cache)
    then
      match cache with
      | [] -> cache
      | first :: rest ->
          let evict_key, _ =
            List.fold_left
              (fun ((_, best) as acc) ((_, c) as entry) ->
                if c.cached_expires_at < best.cached_expires_at then
                  entry
                else acc)
              first rest
          in
          List.remove_assoc evict_key cache
    else cache
  in
  (key, { cached_decision = decision; cached_expires_at = now +. ttl })
  :: List.remove_assoc key cache

let cache_system_proxy_route_for_test_decision proxy_url =
  match proxy_url with
  | None -> System_direct
  | Some url -> System_proxy url

(* resolve_system_proxy_with: cache hit returns; miss resolves under
   the lock (single-flight) and inserts. *)
let resolve_system_proxy_with cache ~request_url ~now ~resolve_platform =
  let key = system_proxy_cache_key request_url in
  match cached_system_proxy_decision_from_cache cache ~key ~now with
  | cache, Some decision -> (cache, decision)
  | cache, None ->
      let decision = resolve_platform () in
      ( insert_system_proxy_cache_entry cache ~key ~decision ~now,
        decision )

(* ---------- outbound_proxy.rs: no_proxy matching ---------- *)

let wildcard_host_match pattern host =
  let parts = String.split_on_char '*' pattern in
  let rec go remaining first = function
    | [] -> true
    | "" :: rest -> go remaining first rest
    | part :: rest ->
        if first && not (starts_with "*" pattern) then
          if starts_with part remaining then
            go
              (String.sub remaining (String.length part)
                 (String.length remaining - String.length part))
              false rest
          else false
        else
          (* find part in remaining *)
          let n = String.length remaining and m = String.length part in
          let rec find i =
            if i + m > n then None
            else if String.sub remaining i m = part then Some i
            else find (i + 1)
          in
          (match find 0 with
           | None -> false
           | Some i ->
               go
                 (String.sub remaining (i + m) (n - i - m))
                 false rest)
  in
  go host true parts

let no_proxy_entry_matches_origin entry origin =
  if entry = "*" then true
  else
    let entry =
      let e =
        if starts_with "http://" entry then
          String.sub entry 7 (String.length entry - 7)
        else if starts_with "https://" entry then
          String.sub entry 8 (String.length entry - 8)
        else entry
      in
      let e =
        let n = String.length e in
        let a = if n > 0 && e.[0] = '[' then 1 else 0 in
        let b = if n > a && e.[n - 1] = ']' then n - 1 else n in
        String.sub e a (b - a)
      in
      lower e
    in
    let entry, port =
      match String.rindex_opt entry ':' with
      | Some i ->
          let host = String.sub entry 0 i in
          if contains_sub host ":" then (entry, None)
          else
            (match
               int_of_string_opt
                 (String.sub entry (i + 1)
                    (String.length entry - i - 1))
             with
             | Some p when p >= 0 && p <= 65535 -> (host, Some p)
             | _ -> (entry, None))
      | None -> (entry, None)
    in
    if Option.is_some port && port <> Some origin.origin_port then
      false
    else if starts_with "." entry then
      let suffix = String.sub entry 1 (String.length entry - 1) in
      origin.origin_host = suffix
      || ends_with ("." ^ suffix) origin.origin_host
    else if contains_sub entry "*" then
      wildcard_host_match entry origin.origin_host
    else origin.origin_host = entry

let no_proxy_matches_origin no_proxy origin =
  no_proxy |> String.split_on_char ',' |> List.map trim
  |> List.filter (fun e -> e <> "")
  |> List.exists (fun e -> no_proxy_entry_matches_origin e origin)

(* ---------- outbound_proxy.rs: proxy-list token grammar ---------- *)

type parsed_proxy_list_decision =
  | Parsed_direct
  | Parsed_proxy of string
  | Parsed_unsupported_scheme
  | Parsed_unavailable

let proxy_url_from_hostport ~proxy_scheme hostport =
  if hostport = "" then Parsed_unavailable
  else if contains_sub hostport "://" then Parsed_proxy hostport
  else Parsed_proxy (proxy_scheme ^ "://" ^ hostport)

let parse_proxy_key_token token ~target_scheme =
  match String.index_opt token '=' with
  | None -> None
  | Some i ->
      let key = String.sub token 0 i in
      let value =
        String.sub token (i + 1) (String.length token - i - 1)
      in
      if lower (trim key) = lower target_scheme then
        Some (proxy_url_from_hostport ~proxy_scheme:"http" (trim value))
      else Some Parsed_unavailable

let parse_proxy_token token ~target_scheme =
  if lower token = "direct" then Parsed_direct
  else
    match parse_proxy_key_token token ~target_scheme with
    | Some decision -> decision
    | None ->
        if contains_sub token "=" then Parsed_unavailable
        else
          match split_ws token with
          | [ directive; hostport ] -> (
              match lower directive with
              | "proxy" | "http" ->
                  proxy_url_from_hostport ~proxy_scheme:"http" hostport
              | "https" ->
                  proxy_url_from_hostport ~proxy_scheme:"https" hostport
              | "socks" | "socks4" | "socks5" ->
                  Parsed_unsupported_scheme
              | _ -> Parsed_unavailable)
          | _ -> proxy_url_from_hostport ~proxy_scheme:"http" token

let parse_proxy_list input ~target_scheme =
  let saw_unsupported = ref false in
  let process token =
    match parse_proxy_token token ~target_scheme with
    | (Parsed_direct | Parsed_proxy _) as d -> Some d
    | Parsed_unsupported_scheme ->
        saw_unsupported := true;
        None
    | Parsed_unavailable -> None
  in
  let segments =
    input |> String.split_on_char ';' |> List.map trim
    |> List.filter (fun s -> s <> "")
  in
  let rec go = function
    | [] -> None
    | segment :: rest -> (
        let parts = split_ws segment in
        let is_proxy_directive =
          match parts with
          | [ directive; _ ] ->
              List.mem (lower directive)
                [ "proxy"; "http"; "https"; "socks"; "socks4"; "socks5" ]
          | _ -> false
        in
        let found =
          if is_proxy_directive then process segment
          else List.find_map process parts
        in
        match found with Some _ as d -> d | None -> go rest)
  in
  match go segments with
  | Some d -> d
  | None ->
      if !saw_unsupported then Parsed_unsupported_scheme
      else Parsed_unavailable

(* ---------- outbound_proxy.rs: build error + route configure ---------- *)

type build_route_aware_http_client_error =
  | Build_error_custom_ca of string
  | Build_error_explicit_tls of string
  | Build_error_invalid_proxy_config of client_route_class

let build_route_aware_error_display = function
  | Build_error_custom_ca msg -> msg
  | Build_error_explicit_tls msg ->
      "Failed to build HTTP client with explicit TLS configuration: "
      ^ msg
  | Build_error_invalid_proxy_config route_class ->
      "Failed to configure outbound proxy selected for "
      ^ client_route_class_display route_class

(* io::Error conversion: CustomCa keeps its kind; the other two
   become io::Error::other. *)
let build_route_aware_error_io_kind = function
  | Build_error_custom_ca _ -> "custom_ca"
  | Build_error_invalid_proxy_config _ | Build_error_explicit_tls _ ->
      "other"

type configure_route_plan =
  | Configure_unchanged
  | Configure_no_proxy
  | Configure_concrete_proxy of {
      proxy_url : string;
      no_proxy : string option;
    }
  | Configure_invalid_proxy of client_route_class

(* reqwest::Proxy::all failure is injected as proxy_parse_ok. *)
let configure_builder_for_resolved_route ~route_class ~route
    ~proxy_parse_ok =
  match route with
  | Route_transport_default -> Ok Configure_unchanged
  | Route_direct -> Ok Configure_no_proxy
  | Route_proxy { url; no_proxy } ->
      if proxy_parse_ok then
        Ok (Configure_concrete_proxy { proxy_url = url; no_proxy })
      else Error (Build_error_invalid_proxy_config route_class)

(* build_reqwest_client_for_route = configure, then custom-CA build. *)
let build_reqwest_client_for_route_plan ~route_class ~route
    ~proxy_parse_ok =
  match
    configure_builder_for_resolved_route ~route_class ~route
      ~proxy_parse_ok
  with
  | Error e -> Error e
  | Ok plan -> Ok (plan, "build_reqwest_client_with_custom_ca")

(* ---------- client_builder.rs: builder state ---------- *)

type tls_backend =
  | Tls_transport_default
  | Tls_rustls
  | Tls_macos_rustls (* preconfigured platform-verifier config *)

type request_logging = Logging_enabled | Logging_disabled

type http_client_builder = {
  builder_http2_prior_knowledge : bool;
  builder_http2_keep_alive : (float * float) option;
  builder_disable_pool_idle_timeout : bool;
  builder_default_headers : (string * string) list option;
  builder_follow_redirects : bool;
  builder_redirect_observed : bool;
  builder_connect_timeout : float option;
  builder_chatgpt_cloudflare_cookie_store : bool;
  builder_chatgpt_cookie_store : string list option;
  builder_request_logging : request_logging;
  builder_tls_backend : tls_backend;
  builder_reuse_key : http_client_reuse_key option;
  builder_tls_root_certificate : bool;
  builder_tls_client_identity : bool;
  builder_unix_socket : string option;
  builder_windows_proxy_pipe_path : string option;
}

let http_client_builder_default =
  {
    builder_http2_prior_knowledge = false;
    builder_http2_keep_alive = None;
    builder_disable_pool_idle_timeout = false;
    builder_default_headers = None;
    builder_follow_redirects = true;
    builder_redirect_observed = false;
    builder_connect_timeout = None;
    builder_chatgpt_cloudflare_cookie_store = false;
    builder_chatgpt_cookie_store = None;
    builder_request_logging = Logging_enabled;
    builder_tls_backend = Tls_transport_default;
    builder_reuse_key = None;
    builder_tls_root_certificate = false;
    builder_tls_client_identity = false;
    builder_unix_socket = None;
    builder_windows_proxy_pipe_path = None;
  }

let http_client_builder_new = http_client_builder_default

let builder_build_with_tls b ~root_certificate ~client_identity =
  {
    b with
    builder_tls_root_certificate = root_certificate;
    builder_tls_client_identity = client_identity;
  }

let builder_http2_prior_knowledge b =
  {
    b with
    builder_tls_backend = Tls_rustls;
    builder_http2_prior_knowledge = true;
  }

let builder_without_pool_idle_timeout b =
  { b with builder_disable_pool_idle_timeout = true }

let builder_with_reuse_key b key = { b with builder_reuse_key = Some key }

let builder_default_headers b headers =
  { b with builder_default_headers = Some headers }

let builder_without_redirects b = { b with builder_follow_redirects = false }

let builder_with_redirect_tracking b =
  { b with builder_redirect_observed = true }

let builder_follows_redirects b = b.builder_follow_redirects

let builder_request_logging_enabled b =
  b.builder_request_logging = Logging_enabled

let builder_with_rustls_tls b = { b with builder_tls_backend = Tls_rustls }

let builder_http2_keep_alive b interval timeout =
  { b with builder_http2_keep_alive = Some (interval, timeout) }

let builder_connect_timeout b timeout =
  { b with builder_connect_timeout = Some timeout }

let builder_with_chatgpt_cloudflare_cookie_store b =
  { b with builder_chatgpt_cloudflare_cookie_store = true }

let builder_with_chatgpt_cookies b factory =
  {
    b with
    builder_chatgpt_cloudflare_cookie_store = true;
    builder_chatgpt_cookie_store = factory_chatgpt_cookie_store factory;
  }

let builder_without_request_logging b =
  { b with builder_request_logging = Logging_disabled }

let builder_with_windows_proxy_pipe b pipe_path =
  { b with builder_windows_proxy_pipe_path = Some pipe_path }

(* base_reqwest_builder: ordered reqwest builder arms, upstream order. *)
let base_reqwest_builder_plan b =
  let steps = ref [] in
  let push s = steps := s :: !steps in
  (match b.builder_reuse_key with
   | Some key when key.reuse_proxy = Proxy_direct -> push "no_proxy"
   | _ -> ());
  (match b.builder_unix_socket with
   | Some path -> push ("unix_socket:" ^ path)
   | None -> ());
  (match b.builder_windows_proxy_pipe_path with
   | Some path -> push ("windows_named_pipe:" ^ path)
   | None -> ());
  if b.builder_disable_pool_idle_timeout then
    push "pool_idle_timeout:none";
  if b.builder_http2_prior_knowledge then push "http2_prior_knowledge";
  (match b.builder_http2_keep_alive with
   | Some _ ->
       push "http2_keep_alive_interval";
       push "http2_keep_alive_timeout"
   | None -> ());
  (match b.builder_tls_backend with
   | Tls_macos_rustls -> push "use_preconfigured_tls"
   | Tls_transport_default when not b.builder_tls_client_identity -> ()
   | Tls_rustls | Tls_transport_default ->
       push "ensure_rustls_crypto_provider";
       push "use_rustls_tls");
  if b.builder_tls_root_certificate then begin
    push "tls_built_in_root_certs:false";
    push "add_root_certificate"
  end;
  if b.builder_tls_client_identity then begin
    push "identity";
    push "https_only:true"
  end;
  if not b.builder_follow_redirects then push "redirect:none"
  else if b.builder_redirect_observed then
    push "redirect:custom_observed_default";
  (match b.builder_connect_timeout with
   | Some _ -> push "connect_timeout"
   | None -> ());
  if b.builder_chatgpt_cloudflare_cookie_store then
    push
      (match b.builder_chatgpt_cookie_store with
       | Some _ -> "cookie_provider:factory_store"
       | None -> "cookie_provider:new_cloudflare_store");
  List.rev !steps

let into_reqwest_parts b =
  ( base_reqwest_builder_plan b,
    b.builder_request_logging,
    Option.value b.builder_default_headers ~default:[] )

let reqwest_builder_plan b routing =
  let plan = base_reqwest_builder_plan b in
  match routing with
  | Proxy_transport_default -> plan
  | Proxy_direct -> plan @ [ "no_proxy" ]

(* ---------- client_builder.rs: terminal methods ---------- *)

type terminal_plan =
  | Terminal_pool of { tls_backend_fallback : bool }
  | Terminal_pool_initial_route (* windows proxy-auth route *)
  | Terminal_direct_reqwest of configure_route_plan
  | Terminal_direct_custom_ca (* build_direct *)
  | Terminal_legacy_fallback of proxy_routing

let build_with_tls_terminal _b =
  Terminal_pool { tls_backend_fallback = true }

(* macOS: platform verifier, ALPN h2/http1.1, no fallback retry. *)
let build_with_macos_rustls_terminal b =
  ( { b with builder_tls_backend = Tls_macos_rustls },
    [ "ensure_rustls_crypto_provider"; "with_platform_verifier" ],
    [ "h2"; "http/1.1" ],
    Terminal_pool { tls_backend_fallback = false } )

let build_respecting_outbound_proxy_policy_plan factory ~request_url:_
    ~network_policy_managed ~windows_can_authenticate ~route
    ~proxy_parse_ok ~route_class =
  if
    network_policy_managed
    || factory_protects_sensitive_headers factory
  then Ok (Terminal_pool { tls_backend_fallback = false })
  else if windows_can_authenticate then Ok Terminal_pool_initial_route
  else
    match
      configure_builder_for_resolved_route ~route_class ~route
        ~proxy_parse_ok
    with
    | Ok plan -> Ok (Terminal_direct_reqwest plan)
    | Error e -> Error e

let factory_build_client_plan factory ~network_policy_managed
    ~windows_can_authenticate ~route ~proxy_parse_ok ~route_class =
  ( http_client_builder_new,
    build_respecting_outbound_proxy_policy_plan factory
      ~request_url:"" ~network_policy_managed
      ~windows_can_authenticate ~route ~proxy_parse_ok ~route_class )

let factory_build_client_without_request_logging_plan factory
    ~network_policy_managed ~windows_can_authenticate ~route
    ~proxy_parse_ok ~route_class =
  ( builder_without_request_logging http_client_builder_new,
    build_respecting_outbound_proxy_policy_plan factory
      ~request_url:"" ~network_policy_managed
      ~windows_can_authenticate ~route ~proxy_parse_ok ~route_class )

(* build_for_resolved_route: explicit roots bypass custom-CA handling
   and map build failure to ExplicitTls; otherwise the shared
   route build (custom CA) applies. *)
type resolved_route_build =
  | Resolved_explicit_tls
  | Resolved_custom_ca_route

let build_for_resolved_route_plan b =
  if b.builder_tls_root_certificate then Resolved_explicit_tls
  else Resolved_custom_ca_route

let build_direct_plan b =
  ( reqwest_builder_plan b Proxy_direct,
    b.builder_request_logging,
    Option.value b.builder_default_headers ~default:[] )

let deprecated_fallback_notes =
  [
    ( "build_with_transport_default_proxy_and_custom_ca_fallback",
      "legacy custom-CA fallback only; use \
       HttpClientFactory::build_client or \
       build_respecting_outbound_proxy_policy" );
    ( "build_direct_with_custom_ca_fallback",
      "legacy custom-CA fallback only; use build_direct and \
       propagate construction errors" );
  ]

type custom_ca_fallback_outcome =
  | Fallback_custom_ca_ok
  | Fallback_system_roots of { reuse_key_marked : bool }
  | Fallback_plain_reqwest_new of { reuse_key_marked : bool }

(* build_with_custom_ca_fallback_using ladder: custom-CA build, else
   mark reuse key + warn + system-roots build, else warn +
   reqwest::Client::new(). *)
let build_with_custom_ca_fallback_outcome b ~custom_ca_ok
    ~system_roots_ok =
  if custom_ca_ok then Fallback_custom_ca_ok
  else
    let reuse_key_marked =
      match b.builder_reuse_key with
      | Some key ->
          key.reuse_fallback_set <- true;
          true
      | None -> false
    in
    if system_roots_ok then Fallback_system_roots { reuse_key_marked }
    else Fallback_plain_reqwest_new { reuse_key_marked }

let custom_ca_fallback_log_lines =
  [
    ( "codex.http_client.custom_ca_fallback",
      "HTTP client fell back to system root certificates" );
    ("warn", "failed to build HTTP client with custom CA");
    ("warn", "failed to build fallback HTTP client");
  ]

(* ---------- route_aware_client_pool.rs ---------- *)

let max_cached_routes = 16

type custom_ca_fallback_mode =
  | Legacy_direct
  | Fallback_disabled
  | Legacy_transport_default

type selected_tls_backend = Selected_transport_default | Selected_rustls_fallback

type route_aware_client_pool = {
  pool_factory : http_client_factory;
  pool_route_class : client_route_class;
  pool_builder : http_client_builder;
  pool_default_headers : (string * string) list;
  pool_custom_ca_fallback : custom_ca_fallback_mode;
  pool_direct_proxy : bool;
  pool_clients : outbound_proxy_route list; (* cached routes *)
  pool_rustls_fallback : bool;
  pool_socket_identity : (int * int * int * int) option;
}

let pool_with_builder factory route_class builder =
  {
    pool_factory = factory;
    pool_route_class = route_class;
    pool_builder =
      { builder with builder_default_headers = None };
    pool_default_headers =
      Option.value builder.builder_default_headers ~default:[];
    pool_custom_ca_fallback = Fallback_disabled;
    pool_direct_proxy = false;
    pool_clients = [];
    pool_rustls_fallback = false;
    pool_socket_identity = None;
  }

let pool_new factory route_class =
  pool_with_builder factory route_class http_client_builder_new

let pool_new_without_redirects factory route_class =
  pool_with_builder factory route_class
    (builder_without_redirects http_client_builder_new)

let pool_new_without_redirects_or_request_logging factory route_class =
  pool_with_builder factory route_class
    (http_client_builder_new |> builder_without_redirects
   |> builder_without_request_logging)

let pool_new_without_request_logging factory route_class =
  pool_with_builder factory route_class
    (builder_without_request_logging http_client_builder_new)

let pool_with_connect_timeout factory route_class timeout =
  pool_with_builder factory route_class
    (builder_connect_timeout http_client_builder_new timeout)

let pool_with_direct_proxy pool = { pool with pool_direct_proxy = true }

let pool_for_unix_socket factory path =
  let pool =
    pool_new_without_redirects_or_request_logging factory Other
    |> pool_with_direct_proxy
  in
  {
    pool with
    pool_builder =
      { pool.pool_builder with builder_unix_socket = Some path };
  }

let pool_with_tls_backend_fallback pool =
  { pool with pool_rustls_fallback = true }

let pool_with_legacy_custom_ca_fallback pool =
  { pool with pool_custom_ca_fallback = Legacy_transport_default }

let pool_with_legacy_direct_proxy_and_custom_ca_fallback pool =
  { pool with pool_custom_ca_fallback = Legacy_direct }

let pool_with_chatgpt_cloudflare_cookies_and_default_headers factory
    route_class headers =
  pool_with_builder factory route_class
    (http_client_builder_new
    |> fun b -> builder_default_headers b headers
    |> builder_with_chatgpt_cloudflare_cookie_store)

let pool_with_chatgpt_cloudflare_cookies factory route_class =
  pool_with_chatgpt_cloudflare_cookies_and_default_headers factory
    route_class []

let pool_with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging
    factory route_class =
  pool_with_builder factory route_class
    (http_client_builder_new
   |> builder_with_chatgpt_cloudflare_cookie_store
   |> builder_without_redirects |> builder_without_request_logging)

let pool_with_chatgpt_cloudflare_cookies_without_request_logging factory
    route_class =
  pool_with_builder factory route_class
    (http_client_builder_new
   |> builder_with_chatgpt_cloudflare_cookie_store
   |> builder_without_request_logging)

let pool_request_logging_enabled pool =
  builder_request_logging_enabled pool.pool_builder

let pool_protects_sensitive_headers pool =
  factory_protects_sensitive_headers pool.pool_factory

let pool_outbound_proxy_policy pool =
  factory_outbound_proxy_policy pool.pool_factory

let pool_allows_system_proxy_fallback pool =
  factory_allows_system_proxy_fallback pool.pool_factory

let pool_with_outbound_proxy_policy pool policy =
  {
    pool with
    pool_factory =
      factory_with_outbound_proxy_policy pool.pool_factory policy;
  }

let pool_into_client_backend = "Routed"

let pool_debug_fields = [ "http_client_factory"; "route_class" ]

let pool_follows_redirects_manually pool ~network_policy_managed =
  builder_follows_redirects pool.pool_builder
  && (pool_outbound_proxy_policy pool = Respect_system_proxy
     || network_policy_managed
     || pool_protects_sensitive_headers pool
     || pool.pool_rustls_fallback)

let pool_client_builder_for_route pool ~network_policy_managed =
  if pool_follows_redirects_manually pool ~network_policy_managed then
    builder_without_redirects pool.pool_builder
  else pool.pool_builder

let pool_rustls_client_builder pool ~network_policy_managed =
  let b = builder_with_rustls_tls pool.pool_builder in
  if pool_follows_redirects_manually pool ~network_policy_managed then
    builder_without_redirects b
  else b

(* client_for_url route pin: direct_proxy or legacy-direct fallback
   never consults the resolver. *)
let pool_route_pin pool =
  if
    pool.pool_direct_proxy
    || pool.pool_custom_ca_fallback = Legacy_direct
  then Some Route_direct
  else None

(* Unix-socket identity check: missing metadata or changed identity
   clears the whole client cache. *)
let pool_socket_identity_decision ~stored ~current =
  if current = None || current <> stored then `Clear_cache
  else `Keep_cache

type pool_client_selection =
  | Select_rustls_cached
  | Select_route_cached
  | Select_build_new

let pool_client_selection pool ~route ~requires_rustls
    ~rustls_client_cached =
  if pool.pool_rustls_fallback && requires_rustls && rustls_client_cached
  then Select_rustls_cached
  else if List.mem route pool.pool_clients then Select_route_cached
  else Select_build_new

(* Build matrix inside client_for_url_with_resolver. *)
type pool_build_kind =
  | Pool_build_legacy_direct_fallback
  | Pool_build_legacy_transport_fallback
  | Pool_build_resolved_route

let pool_build_kind pool =
  match
    (pool_outbound_proxy_policy pool, pool.pool_custom_ca_fallback)
  with
  | _, Legacy_direct -> Pool_build_legacy_direct_fallback
  | Reqwest_default, Legacy_transport_default ->
      Pool_build_legacy_transport_fallback
  | (Reqwest_default, Fallback_disabled)
  | (Respect_system_proxy, Fallback_disabled)
  | (Respect_system_proxy, Legacy_transport_default) ->
      Pool_build_resolved_route

(* Insert with MAX_CACHED_ROUTES eviction of an arbitrary first key
   (HashMap iteration order upstream; list head here). *)
let pool_insert_client pool route =
  let clients =
    if
      List.length pool.pool_clients >= max_cached_routes
      && not (List.mem route pool.pool_clients)
    then
      match pool.pool_clients with
      | _ :: rest -> rest
      | [] -> []
    else pool.pool_clients
  in
  { pool with pool_clients = clients @ [ route ] }

let pool_lock_poisoned_panic =
  "route-aware client cache lock should not be poisoned"

(* ---------- pool errors ---------- *)

type route_aware_client_pool_error =
  | Pool_error_resolve of string
  | Pool_error_build of build_route_aware_http_client_error
  | Pool_error_build_task of string

let pool_error_display = function
  | Pool_error_resolve msg ->
      "failed to resolve the outbound proxy route: " ^ msg
  | Pool_error_build e -> build_route_aware_error_display e
  | Pool_error_build_task msg ->
      "HTTP transport construction task failed: " ^ msg

type route_aware_request_error =
  | Request_error_policy of string
  | Request_error_request of {
      status : int option;
      is_timeout : bool;
      is_connect : bool;
      is_builder : bool;
      is_body : bool;
      is_request : bool;
      has_url : bool;
    }
  | Request_error_route of route_aware_client_pool_error
  | Request_error_build of string
  | Request_error_unsupported_redirect_scheme of string
  | Request_error_too_many_redirects
  | Request_error_timeout

let request_error_display = function
  | Request_error_policy msg -> msg
  | Request_error_request _ -> "reqwest error"
  | Request_error_route e -> pool_error_display e
  | Request_error_build msg -> "failed to build route-aware request: " ^ msg
  | Request_error_unsupported_redirect_scheme scheme ->
      "redirect target uses unsupported URL scheme: " ^ scheme
  | Request_error_too_many_redirects -> "too many redirects"
  | Request_error_timeout -> "route-aware request timed out"

let request_error_status = function
  | Request_error_request r -> r.status
  | _ -> None

let request_error_is_timeout = function
  | Request_error_timeout -> true
  | Request_error_request r -> r.is_timeout
  | _ -> false

let request_error_is_connect = function
  | Request_error_request r -> r.is_connect
  | _ -> false

let request_error_is_builder = function
  | Request_error_request r -> r.is_builder
  | _ -> false

let request_error_is_body = function
  | Request_error_request r -> r.is_body
  | _ -> false

let request_error_is_request = function
  | Request_error_request r -> r.is_request
  | _ -> false

let request_error_without_url = function
  | Request_error_request r ->
      Request_error_request { r with has_url = false }
  | other -> other

type error_source_node = {
  source_is_rustls_error : bool;
  source_is_native_tls_error : bool;
  source_display : string;
}

(* failure_class: timeout, then 407 status, then source-chain scan
   (rustls/native-tls type, tunnel-authorization wording), then the
   route-build arm. *)
let request_error_failure_class error ~source_chain =
  if request_error_is_timeout error then Some Connect_timeout
  else if request_error_status error = Some 407 then
    Some Proxy_authentication_required
  else
    let rec scan = function
      | [] -> None
      | node :: rest ->
          if
            node.source_is_rustls_error
            || node.source_is_native_tls_error
          then Some Tls_error
          else if
            node.source_display
            = "tunnel error: proxy authorization required"
          then Some Proxy_authentication_required
          else scan rest
    in
    match scan source_chain with
    | Some _ as found -> found
    | None -> (
        match error with
        | Request_error_route
            (Pool_error_build
               (Build_error_custom_ca _ | Build_error_explicit_tls _)) ->
            Some Tls_error
        | Request_error_route
            (Pool_error_build (Build_error_invalid_proxy_config _)) ->
            Some Invalid_proxy_config
        | Request_error_route (Pool_error_resolve _) ->
            Some Proxy_resolution_unavailable
        | _ -> None)

(* ---------- execution.rs ---------- *)

let max_redirects = 10

let tls_backend_fallback_event_name =
  "codex.http_client.tls_backend_fallback"

let tls_backend_fallback_log_message =
  "HTTP client switched to rustls after a TLS protocol negotiation \
   failure"

(* set_remaining_timeout: no deadline leaves the request untouched;
   an expired/zero remaining duration is Timeout. *)
let set_remaining_timeout ~deadline ~now =
  match deadline with
  | None -> Ok None
  | Some deadline ->
      let remaining = deadline -. now in
      if remaining <= 0. then Error Request_error_timeout
      else Ok (Some remaining)

type retry_with_rustls_decision =
  | Retry_rustls_proceed of { candidate_cached : bool }
  | Retry_rustls_return_original

let retry_with_rustls_decision ~has_rustls_cache ~has_replay ~scheme
    ~selected ~should_retry ~replay_clone_ok ~candidate_cached =
  if
    (not has_rustls_cache) || (not has_replay) || scheme <> "https"
    || selected = Selected_rustls_fallback
    || not should_retry || not replay_clone_ok
  then Retry_rustls_return_original
  else Retry_rustls_proceed { candidate_cached }

(* Remember only after a successful retry, and never for a Windows
   auth-pipe destination. *)
let retry_with_rustls_remember ~windows_proxy_pipe =
  not windows_proxy_pipe

type retry_windows_proxy_decision =
  | Windows_proxy_proceed
  | Windows_proxy_return_original
  | Windows_proxy_timeout

let retry_windows_proxy_gate ~route_is_proxy ~replay_clone_ok ~scheme =
  if (not route_is_proxy) || (not replay_clone_ok) || scheme <> "https"
  then Windows_proxy_return_original
  else Windows_proxy_proceed

let retry_windows_proxy_pipe_error ~kind_is_timed_out =
  if kind_is_timed_out then Windows_proxy_timeout
  else Windows_proxy_return_original

let windows_proxy_client_builder pool ~selected =
  let b =
    pool.pool_builder |> builder_without_redirects
    |> fun b -> builder_with_windows_proxy_pipe b "<pipe>"
  in
  if selected = Selected_rustls_fallback then builder_with_rustls_tls b
  else b

(* Per-hop header decisions. *)
let hop_remove_proxy_authorization ~unix_socket ~previous_route
    ~current_route =
  unix_socket
  || (match previous_route with
      | Some prev -> prev <> current_route
      | None -> false)

let hop_private_body ~private_body ~redirects =
  private_body && redirects = 0

type redirect_loop_decision =
  | Redirect_follow
  | Redirect_unsupported_scheme of string
  | Redirect_too_many
  | Redirect_same_origin_denied
  | Redirect_done

let redirect_loop_decision ~next_scheme ~redirects
    ~same_origin_redirects_only ~same_origin =
  if next_scheme <> "http" && next_scheme <> "https" then
    Redirect_unsupported_scheme next_scheme
  else if redirects >= max_redirects then Redirect_too_many
  else if same_origin_redirects_only && not same_origin then
    Redirect_same_origin_denied
  else Redirect_follow

(* Manual-redirect logging split: log only when no next request. *)
let hop_log_decision ~follows_manually ~has_next_request =
  follows_manually && not has_next_request

(* ---------- registry + JSON boundary ---------- *)

let codex_provider_root_tls_supply_semantics_registry =
  [
    ("rustls-provider", "utils/rustls-provider/src/lib.rs",
     "ensure_rustls_crypto_provider");
    ("http-client", "http-client/src/outbound_proxy.rs", "reuse_key");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "with_sensitive_header_protection");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "protects_sensitive_headers");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "with_network_policy");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "with_outbound_proxy_policy");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "with_system_proxy_fallback");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "chatgpt_cookie_store");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "resolve_proxy_route");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "resolve_proxy_route_async");
    ("http-client", "http-client/src/outbound_proxy.rs",
     "build_reqwest_client_for_route");
    ("http-client", "http-client/src/client_builder.rs", "build_client");
    ("http-client", "http-client/src/client_builder.rs",
     "build_client_without_request_logging");
    ("http-client", "http-client/src/client_builder.rs",
     "without_pool_idle_timeout");
    ("http-client", "http-client/src/client_builder.rs", "with_reuse_key");
    ("http-client", "http-client/src/client_builder.rs",
     "with_redirect_tracking");
    ("http-client", "http-client/src/client_builder.rs",
     "follows_redirects");
    ("http-client", "http-client/src/client_builder.rs",
     "with_chatgpt_cookies");
    ("http-client", "http-client/src/client_builder.rs",
     "build_respecting_outbound_proxy_policy");
    ("http-client", "http-client/src/client_builder.rs",
     "build_for_resolved_route");
    ("http-client", "http-client/src/client_builder.rs",
     "with_windows_proxy_pipe");
    ("http-client", "http-client/src/client_builder.rs", "build_direct");
    ("http-client", "http-client/src/client_builder.rs",
     "build_with_transport_default_proxy_and_custom_ca_fallback");
    ("http-client", "http-client/src/client_builder.rs",
     "build_direct_with_custom_ca_fallback");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "is_builder");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "url_mut");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "for_unix_socket");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "new_without_redirects_or_request_logging");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_builder");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_builder_and_initial_route");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_direct_proxy");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_legacy_direct_proxy_and_custom_ca_fallback");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_chatgpt_cloudflare_cookies");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_chatgpt_cloudflare_cookies_and_default_headers");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "with_chatgpt_cloudflare_cookies_without_request_logging");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "failure_class");
    ("http-client", "http-client/src/route_aware_client_pool.rs",
     "without_url");
    ("http-client",
     "http-client/src/route_aware_client_pool/execution.rs",
     "retry_with_rustls");
    ("http-client",
     "http-client/src/route_aware_client_pool/execution.rs",
     "send_with_resolver");
  ]

let codex_provider_root_tls_supply_semantics_registry_count =
  List.length codex_provider_root_tls_supply_semantics_registry

let string_of_json = function J.Str s -> Some s | _ -> None

let bool_of_json = function J.Bool b -> Some b | _ -> None

let route_of_json = function
  | J.Str "direct" -> Route_direct
  | J.Str "transport_default" -> Route_transport_default
  | J.Obj _ as j ->
      Route_proxy
        {
          url = Option.value (J.get_string "url" j) ~default:"";
          no_proxy = J.get_string "no_proxy" j;
        }
  | _ -> Route_transport_default

let route_class_of_json = function
  | J.Str "auth" -> Auth
  | J.Str "api" -> Api
  | J.Str "wss" -> Web_socket
  | _ -> Other

let builder_plan_json b =
  J.obj
    [
      ( "steps",
        J.arr (List.map J.str (base_reqwest_builder_plan b)) );
      ("follow_redirects", J.bool b.builder_follow_redirects);
      ( "request_logging",
        J.bool (builder_request_logging_enabled b) );
      ( "disable_pool_idle_timeout",
        J.bool b.builder_disable_pool_idle_timeout );
      ("redirect_observed", J.bool b.builder_redirect_observed);
      ( "chatgpt_cloudflare_cookie_store",
        J.bool b.builder_chatgpt_cloudflare_cookie_store );
    ]

let pool_plan_json pool =
  J.obj
    [
      ("route_class", J.str (client_route_class_display pool.pool_route_class));
      ( "custom_ca_fallback",
        J.str
          (match pool.pool_custom_ca_fallback with
           | Legacy_direct -> "legacy_direct"
           | Fallback_disabled -> "disabled"
           | Legacy_transport_default -> "legacy_transport_default") );
      ("direct_proxy", J.bool pool.pool_direct_proxy);
      ("rustls_fallback", J.bool pool.pool_rustls_fallback);
      ("max_cached_routes", J.int max_cached_routes);
      ("builder", builder_plan_json pool.pool_builder);
    ]

let factory_plan_json factory =
  J.obj
    [
      ( "outbound_proxy_policy",
        J.str
          (match factory.factory_policy with
           | Reqwest_default -> "reqwest_default"
           | Respect_system_proxy -> "respect_system_proxy") );
      ( "protects_sensitive_headers",
        J.bool (factory_protects_sensitive_headers factory) );
      ( "allows_system_proxy_fallback",
        J.bool (factory_allows_system_proxy_fallback factory) );
      ( "chatgpt_cookie_store",
        J.bool (factory_chatgpt_cookie_store factory <> None) );
    ]
