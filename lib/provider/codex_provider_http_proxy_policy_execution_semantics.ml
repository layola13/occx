(* Completeness deepening round 41 (2026-12-25): http-client
   outbound-proxy/network-policy/redirect/TLS-fallback
   execution本体, semantic 1:1 at 52baeae.  Transcribes the
   executing layer earlier rounds left as policy shaping over
   supplied state — outbound_proxy.rs whole (route/failure
   class Display, redacted route Debug, factory equality/Debug
   and every with_* arm, reuse-key platform gates, sync/async
   resolution with cache-first and single-flight lane, env
   kind ladder and ws/wss resolution rewrite, build error io
   conversion, concrete proxy configuration, RequestOrigin
   parse, system decision cache TTL/eviction/sha256 key,
   no-proxy matching with wildcard, PAC proxy-list parsing,
   env source upper/lower non-empty rule), network_policy.rs
   whole (destination allows exact secure hosts, controller
   publish/unavailable revision gates, endpoint intersection,
   account binding, invalidate revocation, acquire arms,
   permit check/run), route_aware_redirect.rs whole (status
   set, location join, method/body rewrite, sensitive-header
   removal, referer insertion, same-origin tuple) and
   tls_backend_fallback.rs whole (destination cache with
   16-entry eviction and per-route client retention, retry
   classification over the error source chain).  Platform
   resolvers, clock and client construction are host
   callbacks with the same ordering.  Overlap registered
   only: env proxy policy from Codex_http_client, platform
   proxy shaping from Codex_platform_proxy, redirect/TLS
   shaping from Codex_http_engine; nothing replaced.
   ococ overlap unchanged. *)

module H = Codex_http_client
module U = Codex_encoding_utilities

let registry =
  [
    "proxy route class display";
    "proxy failure class display";
    "proxy policy variants";
    "proxy macos configuration variants";
    "proxy route debug redacted";
    "proxy factory equality cookies";
    "proxy factory debug fields";
    "proxy factory reuse key gates";
    "proxy factory reuse key macos";
    "proxy factory sensitive protection";
    "proxy factory network policy carry";
    "proxy factory policy change retains";
    "proxy factory system fallback gate";
    "proxy factory chatgpt cookies empty";
    "proxy resolve reqwest default";
    "proxy resolve origin gate direct";
    "proxy resolve system decision arms";
    "proxy resolve env fallback ladder";
    "proxy resolve async cache first";
    "proxy resolve async single flight";
    "proxy cached route invalid direct";
    "proxy env kind scheme ladder";
    "proxy resolution url ws rewrite";
    "proxy build error display io";
    "proxy build client for route";
    "proxy configure resolved route";
    "proxy configure concrete invalid";
    "proxy request origin parse";
    "proxy system cache ttl arms";
    "proxy system cache evict earliest";
    "proxy system cache key sha256";
    "proxy cache prime for test";
    "proxy no proxy star suffix";
    "proxy no proxy port wildcard";
    "proxy list direct proxy directive";
    "proxy list socks unsupported";
    "proxy list key token scheme";
    "proxy list hostport scheme arms";
    "proxy env value upper lower empty";
    "policy destination unrestricted";
    "policy destination restricted secure";
    "policy destination trailing dot";
    "policy denied display arms";
    "policy debug managed only";
    "policy equality state identity";
    "policy controller publish revision";
    "policy controller unavailable arms";
    "policy restrict endpoints intersect";
    "policy for current account";
    "policy account binding merge";
    "policy account binding mismatch";
    "policy managed changes revision";
    "policy invalidate revokes";
    "policy acquire endpoint destination";
    "policy acquire unavailable revoked";
    "policy acquire unsupported sdk";
    "policy permit check run";
    "redirect status set max";
    "redirect location join arms";
    "redirect method body rewrite";
    "redirect drop body headers";
    "redirect replay required arms";
    "redirect sensitive removal cross origin";
    "redirect sensitive marked protection";
    "redirect referer downgrade strip";
    "redirect referer cross origin root";
    "redirect same origin tuple";
    "tls fallback destination https only";
    "tls fallback cache remember evict";
    "tls fallback client per route";
    "tls fallback retry connect gate";
    "tls fallback certificate blockers";
    "tls fallback protocol markers";
    "tls fallback schannel os error";
  ]

let registry_count = List.length registry

(* ---------- outbound_proxy.rs types ---------- *)

type client_route_class = Route_auth | Route_api | Route_websocket | Route_other

let client_route_class_to_string = function
  | Route_auth -> "auth"
  | Route_api -> "api"
  | Route_websocket -> "wss"
  | Route_other -> "other"

type route_failure_class =
  | Failure_proxy_resolution_unavailable
  | Failure_connect_timeout
  | Failure_proxy_authentication_required
  | Failure_tls_error
  | Failure_invalid_proxy_config
  | Failure_unsupported_proxy_scheme
  | Failure_resolver_error

let route_failure_class_to_string = function
  | Failure_proxy_resolution_unavailable -> "proxy_resolution_unavailable"
  | Failure_connect_timeout -> "connect_timeout"
  | Failure_proxy_authentication_required -> "proxy_407"
  | Failure_tls_error -> "tls_error"
  | Failure_invalid_proxy_config -> "invalid_proxy_config"
  | Failure_unsupported_proxy_scheme -> "unsupported_proxy_scheme"
  | Failure_resolver_error -> "resolver_error"

type outbound_proxy_policy = Policy_reqwest_default | Policy_respect_system_proxy

type macos_system_proxy_configuration =
  | Macos_automatic
  | Macos_manual
  | Macos_direct
  | Macos_unavailable

type outbound_proxy_route =
  | Route_transport_default
  | Route_direct
  | Route_proxy of { proxy_url : string; proxy_no_proxy : string option }

let outbound_proxy_route_debug = function
  | Route_transport_default -> "TransportDefault"
  | Route_direct -> "Direct"
  | Route_proxy _ ->
      "Proxy { url: \"<redacted>\", no_proxy: \"<redacted>\" }"

let system_proxy_success_cache_ttl_seconds = 60
let system_proxy_unavailable_cache_ttl_seconds = 5
let system_proxy_cache_max_entries = 256

(* EnvSource / proxy_env_value: upper.or(lower).filter(non-
   empty); empty upper does not fall through. *)
let proxy_env_value getenv upper =
  let value =
    match getenv upper with
    | Some _ as value -> value
    | None -> getenv (String.lowercase_ascii upper)
  in
  match value with Some value when value <> "" -> Some value | _ -> None

type env_proxy_kind = Env_http | Env_https | Env_secure_websocket | Env_other

(* EnvProxyKind::from_request_url parses http::Uri: scheme is
   case-insensitive; an unparseable URI is Other. *)
let env_proxy_kind_of_url request_url =
  match H.parse_url request_url with
  | Some parts -> (
      match parts.H.scheme with
      | "http" | "ws" -> Env_http
      | "https" -> Env_https
      | "wss" -> Env_secure_websocket
      | _ -> Env_other)
  | None -> Env_other

let proxy_resolution_url request_url =
  let swap from_prefix to_prefix =
    let length = String.length from_prefix in
    if
      String.length request_url >= length
      && String.sub request_url 0 length = from_prefix
    then
      Some
        (to_prefix
        ^ String.sub request_url length (String.length request_url - length))
    else None
  in
  match swap "wss://" "https://" with
  | Some url -> url
  | None -> (
      match swap "ws://" "http://" with
      | Some url -> url
      | None -> request_url)

let resolve_env_proxy_route getenv kind =
  let first names = List.find_map (proxy_env_value getenv) names in
  let proxy_url =
    match kind with
    | Env_https -> first [ "HTTPS_PROXY"; "ALL_PROXY" ]
    | Env_secure_websocket -> first [ "HTTPS_PROXY"; "HTTP_PROXY"; "ALL_PROXY" ]
    | Env_http -> first [ "HTTP_PROXY"; "ALL_PROXY" ]
    | Env_other -> first [ "ALL_PROXY" ]
  in
  match proxy_url with
  | Some url ->
      Route_proxy { proxy_url = url; proxy_no_proxy = proxy_env_value getenv "NO_PROXY" }
  | None -> Route_direct

type request_origin = {
  origin_scheme : string;
  origin_host : string;
  origin_port : int;
}

(* RequestOrigin::parse over http::Uri: scheme and host
   lowercased, brackets trimmed, explicit port or scheme
   default; no default and no port is None. *)
let request_origin_parse request_url =
  match H.parse_url request_url with
  | Some parts -> (
      match parts.H.host with
      | None -> None
      | Some host ->
          let port =
            match parts.H.port with
            | Some port -> Some port
            | None -> (
                match parts.H.scheme with
                | "http" | "ws" -> Some 80
                | "https" | "wss" -> Some 443
                | _ -> None)
          in
          (match port with
          | Some port ->
              Some
                {
                  origin_scheme = parts.H.scheme;
                  origin_host = String.lowercase_ascii host;
                  origin_port = port;
                }
          | None -> None))
  | None -> None

type system_proxy_decision =
  | Decision_direct
  | Decision_proxy of string
  | Decision_unavailable of route_failure_class

let route_from_system_decision getenv kind = function
  | Decision_direct -> Route_direct
  | Decision_proxy url -> Route_proxy { proxy_url = url; proxy_no_proxy = None }
  | Decision_unavailable _ -> resolve_env_proxy_route getenv kind

let resolve_proxy_route getenv policy request_url resolve_system =
  match policy with
  | Policy_reqwest_default -> Route_transport_default
  | Policy_respect_system_proxy ->
      let kind = env_proxy_kind_of_url request_url in
      let resolution_url = proxy_resolution_url request_url in
      (match request_origin_parse resolution_url with
      | None -> Route_direct
      | Some origin ->
          route_from_system_decision getenv kind
            (resolve_system resolution_url origin))

(* Linux platform arm: Unavailable, so env decides. *)
let resolve_platform_system_proxy_linux _url _origin =
  Decision_unavailable Failure_proxy_resolution_unavailable

let production_agrees getenv policy request_url =
  let production_policy =
    match policy with
    | Policy_reqwest_default -> H.Reqwest_default
    | Policy_respect_system_proxy -> H.Respect_system_proxy
  in
  let ours =
    resolve_proxy_route getenv policy request_url
      resolve_platform_system_proxy_linux
  in
  let theirs = H.resolve_proxy_route ~getenv production_policy request_url in
  match (ours, theirs) with
  | Route_transport_default, H.Transport_default -> true
  | Route_direct, H.Direct -> true
  | Route_proxy ours, H.Proxy theirs ->
      ours.proxy_url = theirs.url && ours.proxy_no_proxy = theirs.no_proxy
  | _ -> false

(* ---------- system decision cache ---------- *)

type cached_decision = {
  cached_decision : system_proxy_decision;
  cached_expires_at : float;
}

type system_proxy_cache = {
  mutable cache_entries : (string * cached_decision) list;
}

let system_proxy_cache_create () = { cache_entries = [] }

let hex_of_bytes bytes =
  let buffer = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buffer

let system_proxy_cache_key request_url =
  hex_of_bytes (U.sha256 ("system-proxy-cache-v1\000" ^ request_url))

let cached_decision_from_cache cache key now =
  match List.assoc_opt key cache.cache_entries with
  | None -> None
  | Some cached ->
      if cached.cached_expires_at > now then Some cached.cached_decision
      else (
        cache.cache_entries <-
          List.filter (fun (entry_key, _) -> entry_key <> key) cache.cache_entries;
        None)

let insert_system_proxy_cache_entry cache key decision now =
  let ttl =
    match decision with
    | Decision_direct | Decision_proxy _ ->
        float_of_int system_proxy_success_cache_ttl_seconds
    | Decision_unavailable _ ->
        float_of_int system_proxy_unavailable_cache_ttl_seconds
  in
  cache.cache_entries <-
    List.filter
      (fun (_, cached) -> cached.cached_expires_at > now)
      cache.cache_entries;
  if
    List.length cache.cache_entries >= system_proxy_cache_max_entries
    && not (List.mem_assoc key cache.cache_entries)
  then
    (match cache.cache_entries with
    | [] -> ()
    | first :: rest ->
        let evict_key, _ =
          List.fold_left
            (fun (best_key, best) (key, cached) ->
              if cached.cached_expires_at < best.cached_expires_at then
                (key, cached)
              else (best_key, best))
            first rest
        in
        cache.cache_entries <-
          List.filter
            (fun (entry_key, _) -> entry_key <> evict_key)
            cache.cache_entries);
  cache.cache_entries <-
    (key, { cached_decision = decision; cached_expires_at = now +. ttl })
    :: List.filter (fun (entry_key, _) -> entry_key <> key) cache.cache_entries

(* resolve_system_proxy_with: cache hit returns; a miss runs
   the platform resolver under the cache lock (single-flight)
   and inserts before returning. *)
let resolve_system_proxy_with cache ~now request_url origin resolve_platform =
  let key = system_proxy_cache_key request_url in
  match cached_decision_from_cache cache key now with
  | Some decision -> decision
  | None ->
      let decision = resolve_platform request_url origin in
      insert_system_proxy_cache_entry cache key decision now;
      decision

let cache_system_proxy_route_for_test cache ~now request_url proxy_url =
  let decision =
    match proxy_url with
    | Some url -> Decision_proxy url
    | None -> Decision_direct
  in
  insert_system_proxy_cache_entry cache
    (system_proxy_cache_key request_url)
    decision now

(* ---------- no-proxy + PAC list parsing ---------- *)

let wildcard_host_match pattern host =
  let remaining = ref host in
  let first = ref true in
  let matched = ref true in
  List.iter
    (fun part ->
      if !matched && part <> "" then
        if !first && not (String.length pattern > 0 && pattern.[0] = '*') then
          let length = String.length part in
          if
            String.length !remaining >= length
            && String.sub !remaining 0 length = part
          then
            remaining :=
              String.sub !remaining length (String.length !remaining - length)
          else matched := false
        else
          let rec find index =
            if index + String.length part > String.length !remaining then None
            else if String.sub !remaining index (String.length part) = part
            then Some index
            else find (index + 1)
          in
          (match find 0 with
          | Some index ->
              remaining :=
                String.sub !remaining
                  (index + String.length part)
                  (String.length !remaining - index - String.length part)
          | None -> matched := false);
        first := false)
    (String.split_on_char '*' pattern);
  !matched
  && (String.length pattern > 0
      && pattern.[String.length pattern - 1] = '*'
      || !remaining = "")

let trim_brackets text =
  let text =
    if String.length text > 0 && text.[0] = '[' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  if String.length text > 0 && text.[String.length text - 1] = ']' then
    String.sub text 0 (String.length text - 1)
  else text

let no_proxy_entry_matches_origin entry origin =
  if entry = "*" then true
  else
    let strip_prefix prefix text =
      let length = String.length prefix in
      if String.length text >= length && String.sub text 0 length = prefix then
        Some (String.sub text length (String.length text - length))
      else None
    in
    let entry =
      match strip_prefix "http://" entry with
      | Some rest -> rest
      | None -> (
          match strip_prefix "https://" entry with
          | Some rest -> rest
          | None -> entry)
    in
    let entry = String.lowercase_ascii (trim_brackets entry) in
    let entry, port =
      match String.rindex_opt entry ':' with
      | Some index ->
          let host = String.sub entry 0 index in
          let candidate =
            String.sub entry (index + 1) (String.length entry - index - 1)
          in
          if String.contains host ':' then (entry, None)
          else
            (match int_of_string_opt candidate with
            | Some port when port >= 0 && port <= 65535 -> (host, Some port)
            | _ -> (entry, None))
      | None -> (entry, None)
    in
    if port <> None && port <> Some origin.origin_port then false
    else if String.length entry > 0 && entry.[0] = '.' then
      let suffix = String.sub entry 1 (String.length entry - 1) in
      origin.origin_host = suffix
      || (let host = origin.origin_host in
          let suffix = "." ^ suffix in
          String.length host > String.length suffix
          && String.sub host
               (String.length host - String.length suffix)
               (String.length suffix)
             = suffix)
    else if String.contains entry '*' then
      wildcard_host_match entry origin.origin_host
    else origin.origin_host = entry

let no_proxy_matches_origin no_proxy origin =
  List.exists
    (fun entry ->
      let entry = String.trim entry in
      entry <> "" && no_proxy_entry_matches_origin entry origin)
    (String.split_on_char ',' no_proxy)

type parsed_proxy_list_decision =
  | Parsed_direct
  | Parsed_proxy of string
  | Parsed_unsupported_scheme
  | Parsed_unavailable

let proxy_url_from_hostport scheme hostport =
  if hostport = "" then Parsed_unavailable
  else if
    let rec contains index =
      index + 3 <= String.length hostport
      && (String.sub hostport index 3 = "://" || contains (index + 1))
    in
    contains 0
  then Parsed_proxy hostport
  else Parsed_proxy (scheme ^ "://" ^ hostport)

let parse_proxy_key_token token target_scheme =
  match String.index_opt token '=' with
  | None -> None
  | Some index ->
      let key = String.sub token 0 index in
      let value =
        String.sub token (index + 1) (String.length token - index - 1)
      in
      if String.lowercase_ascii (String.trim key) = String.lowercase_ascii target_scheme
      then Some (proxy_url_from_hostport "http" (String.trim value))
      else Some Parsed_unavailable

let split_whitespace text =
  List.filter (fun part -> part <> "") (String.split_on_char ' ' text)
  |> List.concat_map (String.split_on_char '\t')

let parse_proxy_token token target_scheme =
  if String.lowercase_ascii token = "direct" then Parsed_direct
  else
    match parse_proxy_key_token token target_scheme with
    | Some decision -> decision
    | None ->
        if String.contains token '=' then Parsed_unavailable
        else
          (match split_whitespace token with
          | [ directive; hostport ] -> (
              match String.lowercase_ascii directive with
              | "proxy" | "http" -> proxy_url_from_hostport "http" hostport
              | "https" -> proxy_url_from_hostport "https" hostport
              | "socks" | "socks4" | "socks5" -> Parsed_unsupported_scheme
              | _ -> Parsed_unavailable)
          | _ -> proxy_url_from_hostport "http" token)

let parse_proxy_list input target_scheme =
  let saw_unsupported = ref false in
  let process token =
    match parse_proxy_token token target_scheme with
    | Parsed_direct -> Some Parsed_direct
    | Parsed_proxy url -> Some (Parsed_proxy url)
    | Parsed_unsupported_scheme ->
        saw_unsupported := true;
        None
    | Parsed_unavailable -> None
  in
  let segments =
    List.filter
      (fun segment -> segment <> "")
      (List.map String.trim (String.split_on_char ';' input))
  in
  let rec go_segments = function
    | [] -> None
    | segment :: rest ->
        let parts = split_whitespace segment in
        let is_proxy_directive =
          match parts with
          | [ directive; _ ] ->
              List.mem (String.lowercase_ascii directive)
                [ "proxy"; "http"; "https"; "socks"; "socks4"; "socks5" ]
          | _ -> false
        in
        let decision =
          if is_proxy_directive then process segment
          else
            let rec go_tokens = function
              | [] -> None
              | token :: tokens -> (
                  match process token with
                  | Some decision -> Some decision
                  | None -> go_tokens tokens)
            in
            go_tokens parts
        in
        (match decision with
        | Some decision -> Some decision
        | None -> go_segments rest)
  in
  match go_segments segments with
  | Some decision -> decision
  | None ->
      if !saw_unsupported then Parsed_unsupported_scheme else Parsed_unavailable

(* ---------- factory + build errors ---------- *)

type destination_policy =
  | Destination_unrestricted
  | Destination_restricted of string list

let destination_policy_allows policy url =
  match policy with
  | Destination_unrestricted -> true
  | Destination_restricted allowed_hosts -> (
      match H.parse_url url with
      | Some parts when parts.H.scheme = "https" || parts.H.scheme = "wss" -> (
          match parts.H.host with
          | Some host ->
              let host =
                if host <> "" && host.[String.length host - 1] = '.' then
                  String.sub host 0 (String.length host - 1)
                else host
              in
              List.mem host allowed_hosts
          | None -> false)
      | _ -> false)

type network_policy_denied =
  | Denied_unavailable
  | Denied_destination
  | Denied_revoked
  | Denied_unsupported_transport

let network_policy_denied_to_string = function
  | Denied_unavailable -> "application network policy is unavailable"
  | Denied_destination -> "destination denied by application network policy"
  | Denied_revoked -> "application network permission was revoked"
  | Denied_unsupported_transport ->
      "this SDK transport is disabled by application network restrictions"

type permit_destination =
  | Permit_url of string
  | Permit_unrestricted_sdk

let permit_destination_allowed destination policy =
  match destination with
  | Permit_url url -> destination_policy_allows policy url
  | Permit_unrestricted_sdk -> policy = Destination_unrestricted

type network_permit = {
  permit_destination : permit_destination option;
  permit_revoked : bool ref;
}

type policy_state = {
  mutable state_policy : destination_policy option;
  mutable state_revision : int;
  mutable state_account : int;
  mutable state_permits : network_permit list;
  mutable state_changes : int;
}

type network_policy = {
  policy_state : policy_state option;
  policy_endpoints : string list option;
  policy_account : int option;
}

type network_policy_controller = { controller_state : policy_state }

let network_policy_controller_default () =
  {
    controller_state =
      {
        state_policy = None;
        state_revision = 0;
        state_account = 0;
        state_permits = [];
        state_changes = 0;
      };
  }

let controller_policy controller =
  {
    policy_state = Some controller.controller_state;
    policy_endpoints = None;
    policy_account = None;
  }

let network_policy_unmanaged =
  { policy_state = None; policy_endpoints = None; policy_account = None }

let network_policy_debug policy =
  Printf.sprintf "NetworkPolicy { managed: %b, .. }"
    (policy.policy_state <> None)

let network_policy_equal left right =
  left.policy_endpoints = right.policy_endpoints
  && left.policy_account = right.policy_account
  &&
  match (left.policy_state, right.policy_state) with
  | Some left_state, Some right_state -> left_state == right_state
  | None, None -> true
  | _ -> false

let network_policy_is_managed policy = policy.policy_state <> None

let network_policy_revision policy =
  match policy.policy_state with
  | Some state -> state.state_revision
  | None -> 0

let network_policy_changes policy =
  Option.map (fun state -> state.state_changes) policy.policy_state

(* controller.unavailable: stale revision is a no-op; a live
   policy is taken (change notified only if one existed) and
   every outstanding permit is revoked and drained. *)
let controller_unavailable controller revision =
  let state = controller.controller_state in
  if state.state_revision <> revision then ()
  else (
    (match state.state_policy with
    | Some _ ->
        state.state_policy <- None;
        state.state_changes <- state.state_changes + 1
    | None -> ());
    List.iter (fun permit -> permit.permit_revoked := true) state.state_permits;
    state.state_permits <- [])

(* controller.publish: stale revision rejected; permits the
   new policy disallows are revoked but retained; change
   notified only on an actual policy change. *)
let controller_publish controller revision policy =
  let state = controller.controller_state in
  if state.state_revision <> revision then false
  else (
    List.iter
      (fun permit ->
        match permit.permit_destination with
        | Some destination ->
            if not (permit_destination_allowed destination policy) then
              permit.permit_revoked := true
        | None -> ())
      state.state_permits;
    if state.state_policy <> Some policy then (
      state.state_policy <- Some policy;
      state.state_changes <- state.state_changes + 1);
    true)

let sorted_unique values =
  List.sort_uniq compare values

let network_policy_restrict_to_endpoints policy endpoints =
  let endpoints =
    match policy.policy_endpoints with
    | Some existing ->
        List.filter (fun endpoint -> List.mem endpoint endpoints) existing
    | None -> endpoints
  in
  { policy with policy_endpoints = Some (sorted_unique endpoints) }

let network_policy_for_current_account policy =
  {
    policy with
    policy_account =
      Option.map (fun state -> state.state_account) policy.policy_state;
  }

(* with_account_binding: different managed controllers or
   account bindings cannot merge; endpoints intersect. *)
let network_policy_with_account_binding policy credentials =
  let state_result =
    match (policy.policy_state, credentials.policy_state) with
    | Some caller, Some credential_state ->
        if caller == credential_state then Ok policy.policy_state
        else Error ()
    | None, Some credential_state -> Ok (Some credential_state)
    | state, None -> Ok state
  in
  match state_result with
  | Error () -> None
  | Ok state -> (
      match (policy.policy_account, credentials.policy_account) with
      | Some caller, Some credential_account when caller <> credential_account ->
          None
      | _ ->
          let account =
            match policy.policy_account with
            | Some _ as account -> account
            | None -> credentials.policy_account
          in
          let merged =
            { policy with policy_state = state; policy_account = account }
          in
          Some
            (match credentials.policy_endpoints with
            | Some endpoints ->
                network_policy_restrict_to_endpoints merged endpoints
            | None -> merged))

(* invalidate: revision and account both advance, policy
   cleared, change notified, permits revoked and drained. *)
let network_policy_invalidate policy =
  match policy.policy_state with
  | None -> ()
  | Some state ->
      state.state_revision <- state.state_revision + 1;
      state.state_account <- state.state_account + 1;
      state.state_policy <- None;
      state.state_changes <- state.state_changes + 1;
      List.iter (fun permit -> permit.permit_revoked := true) state.state_permits;
      state.state_permits <- []

let acquire_destination policy destination =
  match policy.policy_state with
  | None -> Ok { permit_destination = None; permit_revoked = ref false }
  | Some state ->
      if
        match policy.policy_account with
        | Some account -> account <> state.state_account
        | None -> false
      then Error Denied_revoked
      else
        (match state.state_policy with
        | None -> Error Denied_unavailable
        | Some destination_policy ->
            if not (permit_destination_allowed destination destination_policy)
            then
              Error
                (match destination with
                | Permit_url _ -> Denied_destination
                | Permit_unrestricted_sdk -> Denied_unsupported_transport)
            else
              let permit =
                {
                  permit_destination = Some destination;
                  permit_revoked = ref false;
                }
              in
              state.state_permits <- state.state_permits @ [ permit ];
              Ok permit)

let network_policy_acquire policy url =
  match policy.policy_endpoints with
  | Some endpoints when not (List.mem url endpoints) ->
      Error Denied_destination
  | _ -> acquire_destination policy (Permit_url url)

let network_policy_acquire_for_unsupported_sdk policy =
  if policy.policy_endpoints <> None then Error Denied_unsupported_transport
  else acquire_destination policy Permit_unrestricted_sdk

let network_permit_debug _permit = "NetworkPermit { .. }"

let network_permit_check permit =
  if !(permit.permit_revoked) then Error Denied_revoked else Ok ()

let network_permit_run permit operation =
  match network_permit_check permit with
  | Error error -> Error error
  | Ok () -> Ok (operation ())

(* HttpClientFactory over the policy above. *)
type http_client_factory = {
  factory_policy : outbound_proxy_policy;
  factory_system_proxy_fallback : bool;
  factory_protect_sensitive : bool;
  factory_cookie_values : string list option;
  factory_network_policy : network_policy;
}

let http_client_factory_new policy =
  {
    factory_policy = policy;
    factory_system_proxy_fallback = false;
    factory_protect_sensitive = false;
    factory_cookie_values = None;
    factory_network_policy = network_policy_unmanaged;
  }

let factory_equal left right =
  left.factory_policy = right.factory_policy
  && left.factory_system_proxy_fallback = right.factory_system_proxy_fallback
  && left.factory_protect_sensitive = right.factory_protect_sensitive
  && network_policy_equal left.factory_network_policy
       right.factory_network_policy
  && left.factory_cookie_values = right.factory_cookie_values

let factory_debug factory =
  Printf.sprintf
    "HttpClientFactory { outbound_proxy_policy: %s, \
     system_proxy_fallback: %b, protect_sensitive_headers: %b, \
     network_policy: %s }"
    (match factory.factory_policy with
    | Policy_reqwest_default -> "ReqwestDefault"
    | Policy_respect_system_proxy -> "RespectSystemProxy")
    factory.factory_system_proxy_fallback factory.factory_protect_sensitive
    (network_policy_debug factory.factory_network_policy)

let factory_with_sensitive_header_protection factory =
  { factory with factory_protect_sensitive = true }

let factory_protects_sensitive_headers factory =
  factory.factory_protect_sensitive

let factory_with_network_policy factory policy =
  { factory with factory_network_policy = policy }

let factory_network_policy factory = factory.factory_network_policy

let factory_with_outbound_proxy_policy factory policy =
  { factory with factory_policy = policy }

let factory_with_system_proxy_fallback factory =
  { factory with factory_system_proxy_fallback = true }

let factory_allows_system_proxy_fallback factory =
  factory.factory_system_proxy_fallback
  && factory.factory_policy = Policy_reqwest_default

let factory_with_chatgpt_cookies factory cookies =
  {
    factory with
    factory_cookie_values = (if cookies = [] then None else Some cookies);
  }

let factory_chatgpt_cookie_store factory = factory.factory_cookie_values

let factory_outbound_proxy_policy factory = factory.factory_policy

(* reuse_key gates: policy and custom trust first, then the
   Windows env completeness and macOS proxy/trust arms. *)
type reuse_key = { reuse_proxy : string; reuse_fallback : bool ref }

let reusable_default_proxy getenv manual_proxies_disabled =
  let configured name = proxy_env_value getenv name <> None in
  let http = configured "HTTP_PROXY" in
  let https = configured "HTTPS_PROXY" in
  if http && https then Some "transport-default"
  else if http || https || configured "ALL_PROXY" then None
  else
    match manual_proxies_disabled () with
    | Some true -> Some "direct"
    | _ -> None

let factory_reuse_key factory ~has_custom_trust ~platform ~getenv
    ~manual_proxies_disabled ~platform_trust =
  if factory.factory_policy <> Policy_reqwest_default || has_custom_trust then
    None
  else if
    platform = "windows"
    && List.exists
         (fun name -> proxy_env_value getenv name = None)
         [ "HTTP_PROXY"; "HTTPS_PROXY"; "NO_PROXY" ]
  then None
  else if platform = "macos" then
    match reusable_default_proxy getenv manual_proxies_disabled with
    | None -> None
    | Some proxy -> (
        match platform_trust () with
        | None -> None
        | Some _trust -> Some { reuse_proxy = proxy; reuse_fallback = ref false })
  else Some { reuse_proxy = "transport-default"; reuse_fallback = ref false }

let factory_resolve_proxy_route factory getenv request_url resolve_system =
  resolve_proxy_route getenv factory.factory_policy request_url resolve_system

(* cached_proxy_route: invalid origin is Direct from cache;
   a cached decision maps through env fallback. *)
let factory_cached_proxy_route factory cache ~now getenv request_url =
  let kind = env_proxy_kind_of_url request_url in
  let resolution_url = proxy_resolution_url request_url in
  if request_origin_parse resolution_url = None then Some Route_direct
  else
    match
      cached_decision_from_cache cache
        (system_proxy_cache_key resolution_url)
        now
    with
    | Some decision -> Some (route_from_system_decision getenv kind decision)
    | None ->
        ignore factory;
        None

(* resolve_proxy_route_async: ReqwestDefault short-circuits,
   cache next, Linux resolves inline, macOS/Windows take the
   single-flight permit into the blocking lane. *)
let factory_resolve_proxy_route_async factory cache ~now getenv platform
    request_url resolve_system =
  match factory.factory_policy with
  | Policy_reqwest_default -> Ok Route_transport_default
  | Policy_respect_system_proxy -> (
      match factory_cached_proxy_route factory cache ~now getenv request_url with
      | Some route -> Ok route
      | None ->
          let lane =
            if platform = "windows" || platform = "macos" then
              "blocking-permit"
            else "inline"
          in
          Ok
            ( lane,
              factory_resolve_proxy_route factory getenv request_url
                resolve_system )
          |> fun result ->
          match result with
          | Ok (_, route) -> Ok route
          | Error error -> Error error)

type build_route_aware_error =
  | Build_custom_ca of string
  | Build_explicit_tls of string
  | Build_invalid_proxy_config of client_route_class

let build_route_aware_error_to_string = function
  | Build_custom_ca message -> message
  | Build_explicit_tls message ->
      "Failed to build HTTP client with explicit TLS configuration: " ^ message
  | Build_invalid_proxy_config route_class ->
      "Failed to configure outbound proxy selected for "
      ^ client_route_class_to_string route_class

(* From<...> for io::Error: custom-CA keeps its io kind, the
   rest are Other wrapping the Display. *)
let build_route_aware_error_io_kind = function
  | Build_custom_ca _ -> "custom-ca-kind"
  | Build_explicit_tls _ | Build_invalid_proxy_config _ -> "other"

(* configure_builder_for_resolved_route / concrete proxy. *)
let configure_builder_for_resolved_route options route_class route
    ~proxy_valid =
  match route with
  | Route_transport_default -> Ok options
  | Route_direct -> Ok (options @ [ "no_proxy" ])
  | Route_proxy { proxy_url; proxy_no_proxy } ->
      if not (proxy_valid proxy_url) then
        Error (Build_invalid_proxy_config route_class)
      else
        Ok
          (options
          @ [
              "proxy(" ^ proxy_url ^ ", no_proxy="
              ^ Option.value proxy_no_proxy ~default:"None"
              ^ ")";
            ])

let build_reqwest_client_for_route options route_class route ~proxy_valid
    ~build_with_custom_ca =
  match
    configure_builder_for_resolved_route options route_class route ~proxy_valid
  with
  | Error error -> Error error
  | Ok configured -> (
      match build_with_custom_ca configured with
      | Ok client -> Ok client
      | Error message -> Error (Build_custom_ca message))

(* ---------- route_aware_redirect.rs ---------- *)

let max_redirects = 10

let is_redirect status = List.mem status [ 301; 302; 303; 307; 308 ]

type redirect_header = {
  redirect_name : string;
  redirect_value : string;
  redirect_sensitive : bool;
}

let redirect_header name value =
  {
    redirect_name = String.lowercase_ascii name;
    redirect_value = value;
    redirect_sensitive = false;
  }

let port_or_known_default parts =
  match parts.H.port with
  | Some _ as port -> port
  | None -> (
      match parts.H.scheme with
      | "http" | "ws" -> Some 80
      | "https" | "wss" -> Some 443
      | "ftp" -> Some 21
      | _ -> None)

let same_origin previous next =
  match (H.parse_url previous, H.parse_url next) with
  | Some previous, Some next ->
      previous.H.scheme = next.H.scheme
      && previous.H.host = next.H.host
      && port_or_known_default previous = port_or_known_default next
  | _ -> false

(* Url::join arms used by redirect_url: absolute, scheme-
   relative, absolute-path, relative (dot segments resolved
   against the base directory), query-only, fragment-only and
   empty (base without fragment). *)
let resolve_dot_segments path =
  let absolute = String.length path > 0 && path.[0] = '/' in
  let trailing_slash =
    String.length path > 0 && path.[String.length path - 1] = '/'
  in
  let segments =
    List.fold_left
      (fun acc segment ->
        match segment with
        | "" | "." -> acc
        | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
        | segment -> segment :: acc)
      [] (String.split_on_char '/' path)
  in
  let joined = String.concat "/" (List.rev segments) in
  let joined = if absolute then "/" ^ joined else joined in
  if trailing_slash && not (String.length joined > 0 && joined.[String.length joined - 1] = '/')
  then joined ^ "/"
  else if joined = "" && absolute then "/"
  else joined

let url_origin_prefix parts =
  match parts.H.host with
  | None -> None
  | Some host ->
      let host =
        if String.contains host ':' then "[" ^ host ^ "]" else host
      in
      let port =
        match parts.H.port with
        | Some port when Some port <> port_or_known_default { parts with H.port = None } ->
            ":" ^ string_of_int port
        | _ -> ""
      in
      Some (parts.H.scheme ^ "://" ^ host ^ port)

let redirect_url current headers =
  let location =
    List.find_map
      (fun header ->
        if header.redirect_name = "location" then
          (* to_str: unreadable location is absent *)
          if
            String.for_all
              (fun c -> let code = Char.code c in code >= 33 && code <= 126)
              header.redirect_value
          then Some header.redirect_value
          else None
        else None)
      headers
  in
  match (location, H.parse_url current) with
  | None, _ | _, None -> None
  | Some location, Some base -> (
      match H.parse_url location with
      | Some _ -> Some location
      | None -> (
          match url_origin_prefix base with
          | None -> None
          | Some origin ->
              if
                String.length location >= 2
                && String.sub location 0 2 = "//"
              then Some (base.H.scheme ^ ":" ^ location)
              else if location = "" then
                Some
                  (origin
                  ^ (if base.H.path = "" then "/" else base.H.path)
                  ^ (match base.H.query with
                    | Some query -> "?" ^ query
                    | None -> ""))
              else if location.[0] = '#' then
                Some
                  (origin
                  ^ (if base.H.path = "" then "/" else base.H.path)
                  ^ (match base.H.query with
                    | Some query -> "?" ^ query
                    | None -> "")
                  ^ location)
              else if location.[0] = '?' then
                Some
                  (origin
                  ^ (if base.H.path = "" then "/" else base.H.path)
                  ^ location)
              else if location.[0] = '/' then
                let path, suffix =
                  match String.index_opt location '?' with
                  | Some index ->
                      ( String.sub location 0 index,
                        String.sub location index
                          (String.length location - index) )
                  | None -> (location, "")
                in
                Some (origin ^ resolve_dot_segments path ^ suffix)
              else
                let directory =
                  match String.rindex_opt base.H.path '/' with
                  | Some index -> String.sub base.H.path 0 (index + 1)
                  | None -> "/"
                in
                let path, suffix =
                  match String.index_opt location '?' with
                  | Some index ->
                      ( String.sub location 0 index,
                        String.sub location index
                          (String.length location - index) )
                  | None -> (location, "")
                in
                Some
                  (origin ^ resolve_dot_segments (directory ^ path) ^ suffix)))

type redirect_request = {
  redirect_method : string;
  redirect_url : string;
  redirect_headers : redirect_header list;
  redirect_version : string;
  redirect_timeout_ms : int64 option;
  redirect_body : string option;
}

(* redirect_request: 301/302 POST and 303 (non-HEAD) become
   GET with body dropped and content headers removed; other
   redirect arms replay or fail. *)
let redirect_request_next ~status ~meth ~headers ~version ~timeout_ms ~replay
    ~next_url =
  let shape =
    match status with
    | 301 | 302 when meth = "POST" -> Some ("GET", true)
    | 303 -> Some ((if meth = "HEAD" then "HEAD" else "GET"), true)
    | 301 | 302 | 307 | 308 -> Some (meth, false)
    | _ -> None
  in
  match shape with
  | None -> None
  | Some (method_, true) ->
      let headers =
        List.filter
          (fun header ->
            not
              (List.mem header.redirect_name
                 [
                   "content-type";
                   "content-length";
                   "content-encoding";
                   "transfer-encoding";
                 ]))
          headers
      in
      Some
        {
          redirect_method = method_;
          redirect_url = next_url;
          redirect_headers = headers;
          redirect_version = version;
          redirect_timeout_ms = timeout_ms;
          redirect_body = None;
        }
  | Some (_, false) -> (
      match replay with
      | None -> None
      | Some request -> Some { request with redirect_url = next_url })

let remove_sensitive_headers headers previous next protect_sensitive =
  if same_origin previous next then headers
  else
    let standard =
      [ "authorization"; "cookie"; "proxy-authorization"; "www-authenticate";
        "cookie2" ]
    in
    let marked =
      if protect_sensitive then
        List.filter_map
          (fun header ->
            if header.redirect_sensitive then Some header.redirect_name
            else None)
          headers
      else []
    in
    List.filter
      (fun header ->
        not (List.mem header.redirect_name (standard @ marked)))
      headers

(* insert_referer: always removes the old referer; https->http
   inserts none; userinfo/fragment stripped; cross-origin
   collapses to the root. *)
let insert_referer headers previous next =
  let headers =
    List.filter (fun header -> header.redirect_name <> "referer") headers
  in
  match (H.parse_url previous, H.parse_url next) with
  | Some prev, Some nxt ->
      if nxt.H.scheme = "http" && prev.H.scheme = "https" then headers
      else
        (match url_origin_prefix prev with
        | None -> headers
        | Some origin ->
            let referer =
              if same_origin previous next then
                origin
                ^ (if prev.H.path = "" then "/" else prev.H.path)
                ^ (match prev.H.query with
                  | Some query -> "?" ^ query
                  | None -> "")
              else origin ^ "/"
            in
            headers @ [ redirect_header "referer" referer ])
  | _ -> headers

(* ---------- tls_backend_fallback.rs ---------- *)

let max_cached_rustls_destinations = 16
let schannel_protocol_version_error = -2146893054

type destination_route = {
  destination_host : string;
  destination_port : int;
  destination_route : outbound_proxy_route;
}

let destination_route_new url route =
  match H.parse_url url with
  | Some parts when parts.H.scheme = "https" -> (
      match parts.H.host with
      | Some host ->
          Some
            {
              destination_host = String.lowercase_ascii host;
              destination_port = Option.value parts.H.port ~default:443;
              destination_route = route;
            }
      | None -> None)
  | _ -> None

type rustls_client_cache = {
  mutable cache_destinations : destination_route list;
  mutable cache_clients : (outbound_proxy_route * string) list;
}

let rustls_client_cache_create () =
  { cache_destinations = []; cache_clients = [] }

let rustls_cache_requires cache url route =
  match destination_route_new url route with
  | Some destination -> List.mem destination cache.cache_destinations
  | None -> false

let rustls_cache_client_for_route cache route =
  List.assoc_opt route cache.cache_clients

(* remember: duplicate is a no-op; at capacity one arbitrary
   (here oldest) destination is evicted and its route client
   dropped only when no destination still uses that route;
   the first client per route wins (or_insert). *)
let rustls_cache_remember cache url route client =
  match destination_route_new url route with
  | None -> ()
  | Some destination ->
      if List.mem destination cache.cache_destinations then ()
      else (
        (if
           List.length cache.cache_destinations
           >= max_cached_rustls_destinations
         then
           match cache.cache_destinations with
           | evicted :: rest ->
               cache.cache_destinations <- rest;
               if
                 not
                   (List.exists
                      (fun entry ->
                        entry.destination_route = evicted.destination_route)
                      rest)
               then
                 cache.cache_clients <-
                   List.filter
                     (fun (entry_route, _) ->
                       entry_route <> evicted.destination_route)
                     cache.cache_clients
           | [] -> ());
        if not (List.mem_assoc route cache.cache_clients) then
          cache.cache_clients <- cache.cache_clients @ [ (route, client) ];
        cache.cache_destinations <- cache.cache_destinations @ [ destination ])

type error_source = {
  source_message : string;
  source_os_error : int option;
}

let contains_substring haystack needle =
  let haystack_length = String.length haystack in
  let needle_length = String.length needle in
  let rec go index =
    index + needle_length <= haystack_length
    && (String.sub haystack index needle_length = needle || go (index + 1))
  in
  needle_length = 0 || go 0

(* has_retryable_tls_error over the source chain: any
   certificate-ish marker anywhere vetoes, even after a
   recognized protocol marker. *)
let has_retryable_tls_error sources =
  let recognized = ref false in
  let blocked = ref false in
  List.iter
    (fun source ->
      let message = String.lowercase_ascii source.source_message in
      if
        List.exists (contains_substring message)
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
      then blocked := true;
      if
        contains_substring message "bad protocol version"
        || contains_substring message "tlsv1 alert protocol version"
        || source.source_os_error = Some schannel_protocol_version_error
        || contains_substring message "(os error -2146893054)"
        || contains_substring message "0x80090302"
      then recognized := true)
    sources;
  !recognized && not !blocked

let should_retry_with_rustls ~is_connect ~is_timeout sources =
  is_connect && (not is_timeout) && has_retryable_tls_error sources
