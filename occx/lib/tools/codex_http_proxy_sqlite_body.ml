(* Live HTTP/SQLite body semantics, round 15 (tools side).
   Deepens the host-wiring long tail: the outbound-proxy
   resolution body that decides how MCP streamable-HTTP and
   websocket dials reach the network, plus the SQLite
   statement bodies behind the goal tools. Executable
   machines over injected environment/platform results;
   nothing is resolved, connected or queried here (hard rule
   to 2026-12-24 07:36 CST).

   Upstream, by section:
   1. http-client/src/outbound_proxy.rs -- OutboundProxyPolicy,
      OutboundProxyRoute (redacted Debug), HttpClientFactory
      (reuse key, equality, system-proxy fallback gate),
      resolve_proxy_route / route_from_system_decision /
      resolve_env_proxy_route (per-scheme env order),
      EnvProxyKind, proxy_resolution_url ws->http rewrite,
      RequestOrigin::parse, system-proxy decision cache
      (60 s success / 5 s unavailable TTL, 256 entries,
      earliest-expiry eviction, SHA-256 cache key with
      domain prefix, single-flight miss under the cache lock,
      try_lock on the async fast path), no_proxy matching
      (wildcard host match), PAC proxy-list parsing
      (DIRECT / PROXY / key=value / socks unsupported),
      proxy_env_value upper-then-lower non-empty rule,
      reusable_default_proxy (macOS partial-override rule),
      ClientRouteClass / RouteFailureClass labels,
      BuildRouteAwareHttpClientError mapping.
   2. http-client retry/body edges beneath
      Codex_effect_execution_machines: Retry-After parsing (delta
      seconds and HTTP-date against an injected clock),
      status retryability classification, declared-length
      and chunked body cap accounting.
   3. state/src/runtime/goals.rs -- the GoalStore SQL bodies:
      statement shapes, bind order, ON CONFLICT clauses,
      the complete-only insert guard, the four update shapes
      with their CASE status transitions, accounting-mode
      status filters, RETURNING rows, rows_affected==0 ->
      None, deferral insert-or-ignore inside the snapshot
      transaction, busy-retry write paths. The in-memory
      store semantics are Codex_goals (reused unchanged);
      this module pins the SQL layer that must produce them.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_plugin_bundle.sha256_hex for the cache key,
   Codex_goals store + status vocabulary, Codex_goals_sqlite_pool busy-retry classification, Codex_effect_execution_machines
   HTTP execution machines. ococ lib/ai_http_runtime.ml /
   sqlite_store.ml are opencode shapes and not reused.
   Proxy URLs and NO_PROXY values are opaque: every
   rendering below redacts them, and no credential-shaped
   constant is transcribed. *)

module Bundle = Codex_plugin_bundle
module Goals = Codex_goals
module Pool = Codex_goals_sqlite_pool
module Effect = Codex_effect_execution_machines

(* ============================================================ *)
(* 1. outbound proxy resolution                                 *)
(* ============================================================ *)

type route_class = Route_auth | Route_api | Route_websocket | Route_other

let route_class_label = function
  | Route_auth -> "auth"
  | Route_api -> "api"
  | Route_websocket -> "wss"
  | Route_other -> "other"

type route_failure_class =
  | Fail_proxy_resolution_unavailable
  | Fail_connect_timeout
  | Fail_proxy_authentication_required
  | Fail_tls_error
  | Fail_invalid_proxy_config
  | Fail_unsupported_proxy_scheme
  | Fail_resolver_error

let route_failure_label = function
  | Fail_proxy_resolution_unavailable -> "proxy_resolution_unavailable"
  | Fail_connect_timeout -> "connect_timeout"
  | Fail_proxy_authentication_required -> "proxy_407"
  | Fail_tls_error -> "tls_error"
  | Fail_invalid_proxy_config -> "invalid_proxy_config"
  | Fail_unsupported_proxy_scheme -> "unsupported_proxy_scheme"
  | Fail_resolver_error -> "resolver_error"

type outbound_proxy_policy =
  | Policy_reqwest_default (* preserve reqwest built-in behavior *)
  | Policy_respect_system_proxy (* system/PAC, then env, then direct *)

type proxy_route =
  | Route_transport_default
  | Route_direct
  | Route_proxy of { url : string; no_proxy : string option }

let proxy_route_debug = function
  | Route_transport_default -> "TransportDefault"
  | Route_direct -> "Direct"
  | Route_proxy _ -> "Proxy { url: \"<redacted>\", no_proxy: \"<redacted>\" }"

(* macOS privacy-safe classification; PAC is never executed
   by the inspection API and no proxy URL is exposed. *)
type macos_system_proxy_configuration =
  | Macos_automatic (* PAC / auto-discovery applies *)
  | Macos_manual (* explicit HTTP/HTTPS proxy applies *)
  | Macos_direct
  | Macos_unavailable

(* ---- environment access ---- *)

(* proxy_env_value: upper-case name first, then lower-case;
   empty values count as unset in both. *)
let proxy_env_value env upper =
  let lower = String.lowercase_ascii upper in
  match env upper with
  | Some v when v <> "" -> Some v
  | _ -> (
      match env lower with
      | Some v when v <> "" -> Some v
      | _ -> None)

type env_proxy_kind =
  | Env_http (* http, ws *)
  | Env_https (* https *)
  | Env_secure_websocket (* wss: HTTPS, then HTTP, then ALL *)
  | Env_other (* anything else / unparseable: ALL only *)

let scheme_of_url url =
  match String.index_opt url ':' with
  | None -> None
  | Some i ->
      let scheme = String.sub url 0 i in
      if
        scheme <> ""
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z')
               || (c >= 'A' && c <= 'Z')
               || (c >= '0' && c <= '9')
               || c = '+' || c = '-' || c = '.')
             scheme
      then Some (String.lowercase_ascii scheme)
      else None

let env_proxy_kind_of_url url =
  match scheme_of_url url with
  | Some ("http" | "ws") -> Env_http
  | Some "https" -> Env_https
  | Some "wss" -> Env_secure_websocket
  | _ -> Env_other

(* WebSocket schemes resolve through HTTP equivalents so PAC
   and system APIs apply identically; the rewrite is a
   literal prefix swap, case-sensitive. *)
let proxy_resolution_url url =
  let swap prefix replacement =
    if String.starts_with ~prefix url then
      Some
        (replacement
         ^ String.sub url (String.length prefix)
             (String.length url - String.length prefix))
    else None
  in
  match swap "wss://" "https://" with
  | Some u -> u
  | None -> (
      match swap "ws://" "http://" with Some u -> u | None -> url)

(* resolve_env_proxy_route: first set variable wins; a proxy
   found this way carries the NO_PROXY value along (system
   decisions never do); nothing set means Direct -- under
   RespectSystemProxy the transport must not rediscover. *)
let resolve_env_proxy_route env kind =
  let first_set names =
    List.find_map (fun name -> proxy_env_value env name) names
  in
  let proxy_url =
    match kind with
    | Env_https -> first_set [ "HTTPS_PROXY"; "ALL_PROXY" ]
    | Env_secure_websocket ->
        first_set [ "HTTPS_PROXY"; "HTTP_PROXY"; "ALL_PROXY" ]
    | Env_http -> first_set [ "HTTP_PROXY"; "ALL_PROXY" ]
    | Env_other -> first_set [ "ALL_PROXY" ]
  in
  match proxy_url with
  | Some url ->
      Route_proxy { url; no_proxy = proxy_env_value env "NO_PROXY" }
  | None -> Route_direct

(* ---- request origin ---- *)

type request_origin = { scheme : string; host : string; port : int }

(* RequestOrigin::parse: scheme and host lower-cased, host
   brackets trimmed from both ends, port explicit or the
   scheme default; unknown scheme without a port fails. *)
let parse_request_origin url =
  match Codex_spawn_socket_dial_body.split_url url with
  | None -> None
  | Some (scheme, host, port) ->
      let host =
        String.lowercase_ascii
          (Codex_spawn_socket_dial_body.strip_brackets host)
      in
      let port =
        match port with
        | Some p -> Some p
        | None -> (
            match scheme with
            | "http" | "ws" -> Some 80
            | "https" | "wss" -> Some 443
            | _ -> None)
      in
      Option.map (fun port -> { scheme; host; port }) port

(* ---- system proxy decision + cache ---- *)

type system_proxy_decision =
  | System_direct
  | System_proxy of string
  | System_unavailable of route_failure_class

let route_from_system_decision env kind = function
  | System_direct -> Route_direct
  | System_proxy url -> Route_proxy { url; no_proxy = None }
  | System_unavailable _ -> resolve_env_proxy_route env kind

(* Non-windows/macos platforms have no system resolver: the
   decision is always Unavailable(proxy_resolution_
   unavailable), so env fallback decides. *)
let platform_decision_linux =
  System_unavailable Fail_proxy_resolution_unavailable

let resolve_proxy_route env ~policy ~request_url ~system_decision =
  match policy with
  | Policy_reqwest_default -> Route_transport_default
  | Policy_respect_system_proxy ->
      let kind = env_proxy_kind_of_url request_url in
      let resolution_url = proxy_resolution_url request_url in
      (match parse_request_origin resolution_url with
       | None -> Route_direct
       | Some _origin ->
           route_from_system_decision env kind
             (system_decision resolution_url))

let system_proxy_success_ttl_s = 60
let system_proxy_unavailable_ttl_s = 5
let system_proxy_cache_max_entries = 256
let async_resolution_permits = 1 (* single-flight PAC/WinHTTP *)

(* Cache key: SHA-256 of "system-proxy-cache-v1\0" || url,
   hex -- URL-specific PAC decisions without retaining the
   raw routed URL. *)
let system_proxy_cache_key request_url =
  Bundle.sha256_hex ("system-proxy-cache-v1\000" ^ request_url)

type cache_entry = { decision : system_proxy_decision; expires_at_s : int }

type proxy_cache = (string * cache_entry) list

let cache_ttl_s = function
  | System_direct | System_proxy _ -> system_proxy_success_ttl_s
  | System_unavailable _ -> system_proxy_unavailable_ttl_s

(* Lookup: strictly-greater expiry wins; an expired entry is
   removed on sight. The async fast path uses try_lock: a
   contended cache is a miss, never a blocking wait on the
   executor. *)
let cache_lookup cache ~key ~now_s =
  match List.assoc_opt key cache with
  | Some entry when entry.expires_at_s > now_s ->
      (cache, Some entry.decision)
  | Some _ -> (List.remove_assoc key cache, None)
  | None -> (cache, None)

let cache_lookup_async ~lock_contended cache ~key ~now_s =
  if lock_contended then (cache, None) else cache_lookup cache ~key ~now_s

(* Insert: expired entries are retained-out first; at
   capacity a NEW key evicts the earliest-expiring entry
   (ties: first in iteration order); re-inserting an
   existing key never evicts. *)
let cache_insert cache ~key ~decision ~now_s =
  let cache =
    List.filter (fun (_, e) -> e.expires_at_s > now_s) cache
  in
  let cache =
    if
      List.length cache >= system_proxy_cache_max_entries
      && not (List.mem_assoc key cache)
    then
      match cache with
      | [] -> cache
      | first :: rest ->
          let victim =
            List.fold_left
              (fun (best_key, best) (k, e) ->
                if e.expires_at_s < best.expires_at_s then (k, e)
                else (best_key, best))
              first rest
          in
          List.remove_assoc (fst victim) cache
    else cache
  in
  (key, { decision; expires_at_s = now_s + cache_ttl_s decision })
  :: List.remove_assoc key cache

(* Cache-miss resolution is single-flight: the platform
   lookup runs while holding the cache lock (async callers
   are on the blocking pool behind a 1-permit semaphore, and
   the permit moves into the blocking task so cancelling
   the caller cannot start a second lookup). A poisoned
   lock panics with this wording. *)
let cache_lock_poisoned_panic =
  "system proxy cache lock should not be poisoned"

let resolve_with_cache cache ~request_url ~now_s ~platform =
  let key = system_proxy_cache_key request_url in
  match cache_lookup cache ~key ~now_s with
  | cache, Some decision -> (cache, decision)
  | cache, None ->
      let decision = platform request_url in
      (cache_insert cache ~key ~decision ~now_s, decision)

(* cached_proxy_route fast path: ReqwestDefault short-
   circuits before the cache; an unparseable origin is
   Direct without consulting the cache. *)
let cached_route_fast_path env ~policy ~request_url ~cache ~now_s =
  match policy with
  | Policy_reqwest_default -> Some Route_transport_default
  | Policy_respect_system_proxy ->
      let kind = env_proxy_kind_of_url request_url in
      let resolution_url = proxy_resolution_url request_url in
      (match parse_request_origin resolution_url with
       | None -> Some Route_direct
       | Some _ ->
           let key = system_proxy_cache_key resolution_url in
           (match cache_lookup cache ~key ~now_s with
            | _, Some decision ->
                Some (route_from_system_decision env kind decision)
            | _, None -> None))

(* ---- factory semantics ---- *)

type factory = {
  policy : outbound_proxy_policy;
  system_proxy_fallback : bool;
  protect_sensitive_headers : bool;
  has_cookie_store : bool;
}

let factory_new policy =
  { policy;
    system_proxy_fallback = false;
    protect_sensitive_headers = false;
    has_cookie_store = false }

(* Bootstrap fallback is only meaningful under ReqwestDefault;
   it never changes ordinary routing. *)
let allows_system_proxy_fallback f =
  f.system_proxy_fallback && f.policy = Policy_reqwest_default

(* reuse_key: only ReqwestDefault without custom trust can
   share a pool; on windows any missing proxy env var
   disables reuse (reqwest may fill from the OS); a lazy
   build that fell back discards the pool next request. *)
let reuse_key_available f ~has_custom_trust ~windows ~env =
  if f.policy <> Policy_reqwest_default || has_custom_trust then false
  else if windows then
    List.for_all
      (fun name -> proxy_env_value env name <> None)
      [ "HTTP_PROXY"; "HTTPS_PROXY"; "NO_PROXY" ]
  else true

(* reusable_default_proxy (macOS): both HTTP and HTTPS set
   means transport default is fully determined; any partial
   override (or ALL_PROXY alone) can still pick up OS
   values, so no reuse; nothing set reuses only when manual
   proxies are known disabled, as Direct. *)
type proxy_routing = Routing_transport_default | Routing_direct

let reusable_default_proxy env ~manual_proxies_disabled =
  let configured name = proxy_env_value env name <> None in
  let http = configured "HTTP_PROXY" in
  let https = configured "HTTPS_PROXY" in
  if http && https then Some Routing_transport_default
  else if http || https || configured "ALL_PROXY" then None
  else
    match manual_proxies_disabled with
    | Some true -> Some Routing_direct
    | _ -> None

(* configure_builder_for_resolved_route: TransportDefault
   leaves the builder untouched, Direct is no_proxy(), a
   concrete proxy parses NO_PROXY leniently (an unparseable
   NO_PROXY is dropped, not an error) while an unparseable
   proxy URL is InvalidProxyConfig for the route class. *)
type builder_action =
  | Builder_unchanged
  | Builder_no_proxy
  | Builder_proxy of { no_proxy_kept : bool }
  | Builder_invalid_proxy_config of route_class

let configure_builder ~route_class ~proxy_url_valid ~no_proxy_parses route =
  match route with
  | Route_transport_default -> Builder_unchanged
  | Route_direct -> Builder_no_proxy
  | Route_proxy { no_proxy; _ } ->
      if not proxy_url_valid then
        Builder_invalid_proxy_config route_class
      else
        Builder_proxy
          { no_proxy_kept = no_proxy <> None && no_proxy_parses }

let invalid_proxy_config_message route_class =
  Printf.sprintf "Failed to configure outbound proxy selected for %s"
    (route_class_label route_class)

let explicit_tls_build_message error =
  Printf.sprintf "Failed to build HTTP client with explicit TLS configuration: %s"
    error

(* ---- NO_PROXY matching (windows/test path) ---- *)

let wildcard_host_match pattern host =
  let parts = String.split_on_char '*' pattern in
  let rec go remaining first = function
    | [] -> String.starts_with ~prefix:"*" pattern || remaining = ""
        || pattern = ""
    | part :: rest ->
        if part = "" then go remaining first rest
        else if first && not (String.starts_with ~prefix:"*" pattern) then
          if String.starts_with ~prefix:part remaining then
            go
              (String.sub remaining (String.length part)
                 (String.length remaining - String.length part))
              false rest
          else false
        else
          (* find part in remaining *)
          let rec find i =
            if i + String.length part > String.length remaining then None
            else if String.sub remaining i (String.length part) = part
            then Some i
            else find (i + 1)
          in
          (match find 0 with
           | None -> false
           | Some i ->
               go
                 (String.sub remaining (i + String.length part)
                    (String.length remaining - i - String.length part))
                 false rest)
  in
  (* final segment must reach the end unless pattern ends in * *)
  let matched = go host true parts in
  matched
  && (String.ends_with ~suffix:"*" pattern
      ||
      match List.rev parts with
      | last :: _ -> last = "" || String.ends_with ~suffix:last host
      | [] -> true)

let no_proxy_entry_matches entry origin =
  if entry = "*" then true
  else
    let entry =
      let strip prefix s =
        if String.starts_with ~prefix s then
          String.sub s (String.length prefix)
            (String.length s - String.length prefix)
        else s
      in
      entry |> strip "http://" |> strip "https://"
      |> Codex_spawn_socket_dial_body.strip_brackets
      |> String.lowercase_ascii
    in
    let host_part, port =
      match String.rindex_opt entry ':' with
      | Some i ->
          let host = String.sub entry 0 i in
          let candidate =
            String.sub entry (i + 1) (String.length entry - i - 1)
          in
          if String.contains host ':' then (entry, None)
          else
            (match int_of_string_opt candidate with
             | Some p when p >= 0 && p <= 65535 -> (host, Some p)
             | _ -> (entry, None))
      | None -> (entry, None)
    in
    if Option.is_some port && port <> Some origin.port then false
    else if String.starts_with ~prefix:"." host_part then
      let suffix =
        String.sub host_part 1 (String.length host_part - 1)
      in
      origin.host = suffix
      || String.ends_with ~suffix:("." ^ suffix) origin.host
    else if String.contains host_part '*' then
      wildcard_host_match host_part origin.host
    else origin.host = host_part

let no_proxy_matches no_proxy origin =
  no_proxy |> String.split_on_char ','
  |> List.map String.trim
  |> List.filter (fun e -> e <> "")
  |> List.exists (fun e -> no_proxy_entry_matches e origin)

(* ---- reqwest NoProxy matching (the env-route matcher) ----
   reqwest 0.12 NoProxy::from_string: comma-separated,
   whitespace ignored; a domain entry matches the domain
   and every subdomain, with or without a leading dot;
   IPv4/IPv6 addresses and CIDR ranges match IP-literal
   hosts only; a single * matches every hostname.  This
   is the matcher configure_concrete_proxy attaches via
   Proxy::no_proxy, distinct from the windows/test
   matcher above. *)

let parse_ipv4 text =
  match String.split_on_char '.' text with
  | [ a; b; c; d ] -> (
      let octet s =
        if
          s = ""
          || not
               (String.for_all
                  (fun ch -> ch >= '0' && ch <= '9')
                  s)
        then None
        else
          match int_of_string_opt s with
          | Some n when n <= 255 -> Some n
          | _ -> None
      in
      match (octet a, octet b, octet c, octet d) with
      | Some a, Some b, Some c, Some d ->
          Some
            (Int32.logor
               (Int32.shift_left (Int32.of_int a) 24)
               (Int32.logor
                  (Int32.shift_left (Int32.of_int b) 16)
                  (Int32.logor
                     (Int32.shift_left (Int32.of_int c) 8)
                     (Int32.of_int d))))
      | _ -> None)
  | _ -> None

let parse_ipv6 text =
  let group s =
    if
      s = "" || String.length s > 4
      || not
           (String.for_all
              (fun ch ->
                (ch >= '0' && ch <= '9')
                || (ch >= 'a' && ch <= 'f')
                || (ch >= 'A' && ch <= 'F'))
              s)
    then None
    else int_of_string_opt ("0x" ^ s)
  in
  let split_groups s =
    if s = "" then Some []
    else
      let parts = String.split_on_char ':' s in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | part :: rest -> (
            (* trailing embedded IPv4 *)
            match parse_ipv4 part with
            | Some v4 when rest = [] ->
                let hi =
                  Int32.to_int
                    (Int32.shift_right_logical v4 16)
                in
                let lo =
                  Int32.to_int (Int32.logand v4 0xffffl)
                in
                Some (List.rev acc @ [ hi; lo ])
            | _ -> (
                match group part with
                | Some g -> go (g :: acc) rest
                | None -> None))
      in
      go [] parts
  in
  let find_double_colon s =
    let n = String.length s in
    let rec go i =
      if i + 1 >= n then None
      else if s.[i] = ':' && s.[i + 1] = ':' then Some i
      else go (i + 1)
    in
    go 0
  in
  let groups =
    match find_double_colon text with
    | None -> (
        match split_groups text with
        | Some groups when List.length groups = 8 -> Some groups
        | _ -> None)
    | Some i -> (
        let left = String.sub text 0 i in
        let right =
          String.sub text (i + 2) (String.length text - i - 2)
        in
        match (split_groups left, split_groups right) with
        | Some left, Some right
          when List.length left + List.length right < 8 ->
            Some
              (left
              @ List.init
                  (8 - List.length left - List.length right)
                  (fun _ -> 0)
              @ right)
        | _ -> None)
  in
  Option.map
    (fun groups ->
      let bytes = Bytes.create 16 in
      List.iteri
        (fun i g ->
          Bytes.set bytes (i * 2) (Char.chr (g lsr 8));
          Bytes.set bytes ((i * 2) + 1) (Char.chr (g land 0xff)))
        groups;
      Bytes.to_string bytes)
    groups

let cidr_matches entry host =
  match String.split_on_char '/' entry with
  | [ network; prefix ] -> (
      match int_of_string_opt prefix with
      | None -> false
      | Some prefix -> (
          match (parse_ipv4 network, parse_ipv4 host) with
          | Some network, Some host ->
              prefix >= 0 && prefix <= 32
              &&
              let mask =
                if prefix = 0 then 0l
                else Int32.shift_left (-1l) (32 - prefix)
              in
              Int32.logand network mask = Int32.logand host mask
          | _ -> (
              match (parse_ipv6 network, parse_ipv6 host) with
              | Some network, Some host ->
                  prefix >= 0 && prefix <= 128
                  &&
                  let rec go byte =
                    if byte >= 16 then true
                    else
                      let bits = prefix - (byte * 8) in
                      if bits <= 0 then true
                      else if bits >= 8 then
                        network.[byte] = host.[byte]
                        && go (byte + 1)
                      else
                        let mask = 0xff lsl (8 - bits) land 0xff in
                        Char.code network.[byte] land mask
                        = Char.code host.[byte] land mask
                  in
                  go 0
              | _ -> false)))
  | _ -> false

let reqwest_no_proxy_entry_matches entry host =
  let host = String.lowercase_ascii host in
  if entry = "*" then true
  else if String.contains entry '/' then cidr_matches entry host
  else
    match (parse_ipv4 entry, parse_ipv6 entry) with
    | Some _, _ | _, Some _ ->
        (* IP entries match IP-literal hosts only *)
        String.lowercase_ascii entry = host
        || (match (parse_ipv6 entry, parse_ipv6 host) with
            | Some a, Some b -> a = b
            | _ -> false)
    | None, None ->
        let domain =
          let entry = String.lowercase_ascii entry in
          if String.starts_with ~prefix:"." entry then
            String.sub entry 1 (String.length entry - 1)
          else entry
        in
        domain <> ""
        && (host = domain
            || String.ends_with ~suffix:("." ^ domain) host)

let reqwest_no_proxy_matches no_proxy host =
  no_proxy |> String.split_on_char ','
  |> List.map String.trim
  |> List.filter (fun e -> e <> "")
  |> List.exists (fun e -> reqwest_no_proxy_entry_matches e host)

(* ---- PAC proxy-list parsing ---- *)

type proxy_list_decision =
  | List_direct
  | List_proxy of string
  | List_unsupported_scheme
  | List_unavailable

let proxy_url_from_hostport scheme hostport =
  if hostport = "" then List_unavailable
  else if
    let rec contains_sub i =
      i + 3 <= String.length hostport
      && (String.sub hostport i 3 = "://" || contains_sub (i + 1))
    in
    contains_sub 0
  then List_proxy hostport
  else List_proxy (scheme ^ "://" ^ hostport)

let parse_proxy_token ~target_scheme token =
  if String.lowercase_ascii token = "direct" then List_direct
  else
    match String.index_opt token '=' with
    | Some i ->
        let key = String.trim (String.sub token 0 i) in
        let value =
          String.trim
            (String.sub token (i + 1) (String.length token - i - 1))
        in
        if String.lowercase_ascii key = String.lowercase_ascii target_scheme
        then proxy_url_from_hostport "http" value
        else List_unavailable
    | None -> (
        match
          String.split_on_char ' ' token
          |> List.filter (fun s -> s <> "")
        with
        | [ directive; hostport ] -> (
            match String.lowercase_ascii directive with
            | "proxy" | "http" -> proxy_url_from_hostport "http" hostport
            | "https" -> proxy_url_from_hostport "https" hostport
            | "socks" | "socks4" | "socks5" -> List_unsupported_scheme
            | _ -> List_unavailable)
        | _ -> proxy_url_from_hostport "http" token)

(* Segments split on ';'; a segment that is exactly a proxy
   directive with one hostport is processed whole, otherwise
   token by token. First decisive token wins; unsupported
   schemes are remembered but do not stop the scan; the
   final fallback is UnsupportedScheme if any was seen. *)
let parse_proxy_list ~target_scheme input =
  let saw_unsupported = ref false in
  let process token =
    match parse_proxy_token ~target_scheme token with
    | (List_direct | List_proxy _) as d -> Some d
    | List_unsupported_scheme ->
        saw_unsupported := true;
        None
    | List_unavailable -> None
  in
  let segments =
    String.split_on_char ';' input |> List.map String.trim
    |> List.filter (fun s -> s <> "")
  in
  let rec scan_segments = function
    | [] ->
        if !saw_unsupported then List_unsupported_scheme
        else List_unavailable
    | segment :: rest ->
        let words =
          String.split_on_char ' ' segment
          |> List.filter (fun s -> s <> "")
        in
        let is_directive =
          match words with
          | [ directive; _hostport ] ->
              List.mem (String.lowercase_ascii directive)
                [ "proxy"; "http"; "https"; "socks"; "socks4"; "socks5" ]
          | _ -> false
        in
        let result =
          if is_directive then process segment
          else List.find_map process words
        in
        (match result with Some d -> d | None -> scan_segments rest)
  in
  scan_segments segments

(* ============================================================ *)
(* 2. retry / body-cap edges                                    *)
(* ============================================================ *)

(* Retry-After: delta-seconds (non-negative integer) or an
   HTTP-date; a date in the past clamps to zero; anything
   else is ignored (None), never an error. *)
let parse_retry_after_delta value =
  let value = String.trim value in
  if
    value <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') value
  then int_of_string_opt value
  else None

let retry_after_from_date ~now_epoch_s ~date_epoch_s =
  max 0 (date_epoch_s - now_epoch_s)

(* Status retryability for idempotent replay: 408, 429 and
   5xx except 501; 407 is proxy-auth (route failure class),
   never a plain retry. *)
let status_retryable status =
  status = 408 || status = 429
  || (status >= 500 && status <= 599 && status <> 501)

let status_failure_class status =
  if status = 407 then Some Fail_proxy_authentication_required
  else None

(* Body cap accounting: a declared Content-Length over the
   cap fails before any byte is read; chunked bodies charge
   whole chunks and fail on the chunk that crosses. *)
type body_cap_state = { cap : int; received : int }

let body_cap_start ~cap ~declared_length =
  match declared_length with
  | Some len when len > cap -> Error "declared length exceeds cap"
  | _ -> Ok { cap; received = 0 }

let body_cap_charge state chunk_len =
  let received = state.received + chunk_len in
  if received > state.cap then Error "body exceeds cap"
  else Ok { state with received }

let reused_effect_owner = Effect.ws_ping_missed_tick_behavior

(* ============================================================ *)
(* 3. goals SQLite statement bodies                             *)
(* ============================================================ *)

(* Column order is fixed everywhere: SELECT, INSERT,
   RETURNING all use this list, and row decoding is by
   name through ThreadGoalRow. *)
let goal_columns =
  [ "thread_id"; "goal_id"; "objective"; "status"; "token_budget";
    "tokens_used"; "time_used_seconds"; "created_at_ms";
    "updated_at_ms" ]

type sql_statement = {
  name : string;
  sql : string;
  binds : string list; (* bind order, by meaning *)
  write_path : [ `Pool_fetch | `Busy_retry | `Fetch_one_write
               | `Fetch_optional_write | `Transaction ];
  returns : [ `No_rows | `Optional_row | `One_row | `Rows_affected
            | `Scalar_bool ];
}

let select_goal_statement =
  { name = "get_thread_goal";
    sql =
      "SELECT thread_id, goal_id, objective, status, token_budget, \
       tokens_used, time_used_seconds, created_at_ms, updated_at_ms \
       FROM thread_goals WHERE thread_id = ?";
    binds = [ "thread_id" ];
    write_path = `Pool_fetch;
    returns = `Optional_row }

let replace_snapshot_statement =
  { name = "replace_thread_goal_snapshot";
    sql =
      "INSERT INTO thread_goals (thread_id, goal_id, objective, \
       status, token_budget, tokens_used, time_used_seconds, \
       created_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) \
       ON CONFLICT(thread_id) DO UPDATE SET goal_id = \
       excluded.goal_id, objective = excluded.objective, status = \
       excluded.status, token_budget = excluded.token_budget, \
       tokens_used = excluded.tokens_used, time_used_seconds = \
       excluded.time_used_seconds, created_at_ms = \
       excluded.created_at_ms, updated_at_ms = excluded.updated_at_ms";
    binds =
      [ "thread_id"; "goal_id"; "objective"; "status"; "token_budget";
        "tokens_used"; "time_used_seconds"; "created_at_ms";
        "updated_at_ms" ];
    write_path = `Transaction;
    returns = `No_rows }

(* The deferral row rides in the same BEGIN IMMEDIATE
   transaction as the snapshot upsert; conflict is ignored,
   so an existing deferral is preserved, never refreshed. *)
let insert_deferral_statement =
  { name = "insert_continuation_deferral";
    sql =
      "INSERT INTO thread_goal_continuation_deferrals (thread_id) \
       VALUES (?) ON CONFLICT(thread_id) DO NOTHING";
    binds = [ "thread_id" ];
    write_path = `Transaction;
    returns = `No_rows }

let snapshot_transaction_mode = Pool.goal_store_transaction_mode

let has_deferral_statement =
  { name = "has_thread_goal_continuation_deferral";
    sql =
      "SELECT EXISTS(SELECT 1 FROM \
       thread_goal_continuation_deferrals WHERE thread_id = ?)";
    binds = [ "thread_id" ];
    write_path = `Pool_fetch;
    returns = `Scalar_bool }

let clear_deferral_statement =
  { name = "clear_thread_goal_continuation_deferral";
    sql =
      "DELETE FROM thread_goal_continuation_deferrals WHERE thread_id = ?";
    binds = [ "thread_id" ];
    write_path = `Busy_retry;
    returns = `Rows_affected }

(* replace_thread_goal: fresh UUIDv4 goal_id and one now_ms
   for both timestamps; counters reset to 0 on conflict;
   status passes through status_after_budget_limit with
   tokens_used = 0 before binding. RETURNING + fetch_one:
   exactly one row or an error. *)
let replace_goal_statement =
  { name = "replace_thread_goal";
    sql =
      "INSERT INTO thread_goals (thread_id, goal_id, objective, \
       status, token_budget, tokens_used, time_used_seconds, \
       created_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, 0, 0, \
       ?, ?) ON CONFLICT(thread_id) DO UPDATE SET goal_id = \
       excluded.goal_id, objective = excluded.objective, status = \
       excluded.status, token_budget = excluded.token_budget, \
       tokens_used = 0, time_used_seconds = 0, created_at_ms = \
       excluded.created_at_ms, updated_at_ms = excluded.updated_at_ms \
       RETURNING thread_id, goal_id, objective, status, \
       token_budget, tokens_used, time_used_seconds, created_at_ms, \
       updated_at_ms";
    binds =
      [ "thread_id"; "goal_id(uuid_v4)"; "objective";
        "status_after_budget_limit"; "token_budget"; "now_ms"; "now_ms" ];
    write_path = `Fetch_one_write;
    returns = `One_row }

(* insert_thread_goal differs by exactly one clause: the
   conflict update is guarded WHERE status = 'complete', so
   a live goal makes the statement return no row (None)
   instead of replacing it. *)
let insert_goal_statement =
  { replace_goal_statement with
    name = "insert_thread_goal";
    sql =
      "INSERT INTO thread_goals (thread_id, goal_id, objective, \
       status, token_budget, tokens_used, time_used_seconds, \
       created_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, 0, 0, \
       ?, ?) ON CONFLICT(thread_id) DO UPDATE SET goal_id = \
       excluded.goal_id, objective = excluded.objective, status = \
       excluded.status, token_budget = excluded.token_budget, \
       tokens_used = 0, time_used_seconds = 0, created_at_ms = \
       excluded.created_at_ms, updated_at_ms = excluded.updated_at_ms \
       WHERE thread_goals.status = 'complete' RETURNING thread_id, \
       goal_id, objective, status, token_budget, tokens_used, \
       time_used_seconds, created_at_ms, updated_at_ms";
    write_path = `Fetch_optional_write;
    returns = `Optional_row }

(* update_thread_goal: four statement shapes selected by
   (status, token_budget) presence. Shared rules: objective
   is COALESCE(?, objective); expected_goal_id guards with
   (? IS NULL OR goal_id = ?) bound twice; a budget_limited
   goal asked to become paused/blocked KEEPS budget_limited;
   becoming active at/over budget lands in budget_limited;
   rows_affected = 0 is None, otherwise the goal is
   re-read. The (None, None) shape with no objective runs
   no UPDATE at all and answers from a plain read with the
   expected-id check in Rust. *)
type goal_update_shape =
  | Update_status_and_budget
  | Update_status_only
  | Update_budget_only
  | Update_objective_only
  | Update_noop_read

let goal_update_shape ~has_status ~has_budget ~has_objective =
  match (has_status, has_budget, has_objective) with
  | true, true, _ -> Update_status_and_budget
  | true, false, _ -> Update_status_only
  | false, true, _ -> Update_budget_only
  | false, false, true -> Update_objective_only
  | false, false, false -> Update_noop_read

let goal_update_binds = function
  | Update_status_and_budget ->
      [ "objective"; "budget_limited"; "status"; "paused"; "blocked";
        "status"; "token_budget"; "token_budget"; "budget_limited";
        "status"; "token_budget"; "now_ms"; "thread_id";
        "expected_goal_id"; "expected_goal_id" ]
  | Update_status_only ->
      [ "objective"; "budget_limited"; "status"; "paused"; "blocked";
        "status"; "budget_limited"; "status"; "now_ms"; "thread_id";
        "expected_goal_id"; "expected_goal_id" ]
  | Update_budget_only ->
      [ "objective"; "token_budget"; "token_budget"; "token_budget";
        "budget_limited"; "now_ms"; "thread_id"; "expected_goal_id";
        "expected_goal_id" ]
  | Update_objective_only ->
      [ "objective"; "now_ms"; "thread_id"; "expected_goal_id";
        "expected_goal_id" ]
  | Update_noop_read -> [ "thread_id" ]

(* The CASE transition, executable: current status, the
   requested status/budget and tokens_used decide. *)
let goal_status_transition ~current ~requested_status ~new_budget
    ~current_budget ~tokens_used =
  let open Goals in
  match requested_status with
  | Some requested ->
      if
        current = Budget_limited
        && (requested = Paused || requested = Blocked)
      then Budget_limited
      else
        let budget =
          match new_budget with Some b -> b | None -> current_budget
        in
        if
          requested = Active
          && Option.is_some budget
          && tokens_used >= Option.get budget
        then Budget_limited
        else requested
  | None -> (
      match new_budget with
      | Some (Some budget)
        when current = Active && tokens_used >= budget ->
          Budget_limited
      | _ -> current)

(* pause / usage-limit share one statement: only an active
   goal transitions, except usage_limited may also take a
   budget_limited goal. *)
let update_active_status_statement =
  { name = "update_active_thread_goal_status";
    sql =
      "UPDATE thread_goals SET status = ?, updated_at_ms = ? WHERE \
       thread_id = ? AND (status = 'active' OR (? = 'usage_limited' \
       AND status = 'budget_limited'))";
    binds = [ "status"; "now_ms"; "thread_id"; "status" ];
    write_path = `Busy_retry;
    returns = `Rows_affected }

let active_status_transition_allowed ~current ~target =
  let open Goals in
  current = Active || (target = Usage_limited && current = Budget_limited)

let delete_goal_statement =
  { name = "delete_thread_goal";
    sql =
      "DELETE FROM thread_goals WHERE thread_id = ? RETURNING \
       thread_id, goal_id, objective, status, token_budget, \
       tokens_used, time_used_seconds, created_at_ms, updated_at_ms";
    binds = [ "thread_id" ];
    write_path = `Fetch_optional_write;
    returns = `Optional_row }

(* account_thread_goal_usage: deltas clamp at 0; both zero
   short-circuits to Unchanged(read) with no UPDATE; the
   statement is QueryBuilder-assembled with the mode's
   status filter inlined as a literal (never bound) and
   expected_goal_id appended only when present; no row back
   is Unchanged(read), a row is Updated. Budget promotion
   compares tokens_used + delta >= token_budget inside the
   same UPDATE, under the mode's promotion filter. *)
let accounting_status_filter_sql = function
  | Goals.Active_status_only -> "status = 'active'"
  | Goals.Active_only -> "status IN ('active', 'budget_limited')"
  | Goals.Active_or_complete ->
      "status IN ('active', 'budget_limited', 'complete')"
  | Goals.Active_or_stopped ->
      "status IN ('active', 'paused', 'blocked', 'usage_limited', \
       'budget_limited')"

let accounting_promotion_filter_sql = function
  | Goals.Active_or_stopped -> accounting_status_filter_sql Goals.Active_or_stopped
  | _ -> "status = 'active'"

let accounting_binds ~has_expected_goal_id =
  [ "time_delta_seconds"; "token_delta"; "token_delta";
    "budget_limited"; "now_ms"; "thread_id" ]
  @ if has_expected_goal_id then [ "expected_goal_id" ] else []

let accounting_short_circuits ~time_delta ~token_delta =
  max 0 time_delta = 0 && max 0 token_delta = 0

(* Write-path classification: busy-retry writes retry on
   SQLITE_BUSY/LOCKED extended codes (Pool.is_busy_code)
   with the 100/200 ms ladder; fetch_one/optional_write go
   through the same retrying executor; plain pool fetches
   (reads) do not retry. *)
let statement_retries_on_busy stmt =
  match stmt.write_path with
  | `Busy_retry | `Fetch_one_write | `Fetch_optional_write -> true
  | `Pool_fetch | `Transaction -> false

let busy_retry_delays_ms = Pool.busy_retry_delays_ms

let all_goal_statements =
  [ select_goal_statement; replace_snapshot_statement;
    insert_deferral_statement; has_deferral_statement;
    clear_deferral_statement; replace_goal_statement;
    insert_goal_statement; update_active_status_statement;
    delete_goal_statement ]

(* SQL-layer execution trace over the reused in-memory
   store: each operation reports the statement it would run
   and the rows_affected / returning shape, so the
   integrator's driver can be diffed against Codex_goals. *)
type sql_trace_entry = {
  statement : string;
  rows_affected : int;
  returned_row : bool;
}

let trace_update ~rows_affected =
  { statement = "update_thread_goal";
    rows_affected;
    returned_row = rows_affected > 0 }

let update_result_of_rows_affected ~rows_affected ~reread =
  if rows_affected = 0 then None else reread
