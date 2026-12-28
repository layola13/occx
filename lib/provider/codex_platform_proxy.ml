(* Platform system-proxy / Windows auth / Windows storage
   semantics, fourth pass (the 6 former platform-out files).
   Upstream: http-client/src/outbound_proxy/{macos,windows}.rs,
   http-client/src/windows_proxy_auth.rs (+ pipe.rs),
   http-client/src/windows_tls.rs,
   login/src/auth/storage_file_windows.rs, plus the shared
   outbound_proxy.rs machinery those files plug into
   (SystemProxyDecision, decision cache, parse_proxy_list,
   no_proxy matching, route_from_system_decision).
   Reuse: route/failure types and URL split from
   Codex_http_client, SHA-256 from Codex_encoding_utilities (cache key),
   sqrequest remains the sending engine. The OS primitives
   themselves (CFNetwork/SCDynamicStore, WinHTTP, curl SSPI
   Negotiate/NTLM, named pipes, DACL CreateFileW, platform
   verifier) exist only on macOS/Windows; they enter here as
   the [platform] record so every decision above them is the
   transcribed upstream logic, and on Linux the record is
   [linux_platform], which yields exactly upstream's
   non-macOS/Windows behaviour (Unavailable /
   ProxyResolutionUnavailable, then env fallback). *)

module H = Codex_http_client

(* ---------- outbound_proxy.rs: RequestOrigin ---------- *)

type request_origin = { scheme : string; host : string; port : int }

let trim_brackets s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < !j && (s.[!i] = '[' || s.[!i] = ']') do
    incr i
  done;
  while !j > !i && (s.[!j - 1] = '[' || s.[!j - 1] = ']') do
    decr j
  done;
  String.sub s !i (!j - !i)

(* http::Uri parse: scheme + host required, port defaults by
   scheme (http/ws 80, https/wss 443), unknown scheme without an
   explicit port is unparseable as an origin. *)
let request_origin_parse request_url =
  match H.parse_url request_url with
  | Some u -> (
      match u.H.host with
      | None -> None
      | Some host ->
          let port =
            match u.H.port with
            | Some p -> Some p
            | None -> (
                match u.H.scheme with
                | "http" | "ws" -> Some 80
                | "https" | "wss" -> Some 443
                | _ -> None)
          in
          Option.map
            (fun port ->
              {
                scheme = u.H.scheme;
                host = String.lowercase_ascii (trim_brackets host);
                port;
              })
            port)
  | None -> None

(* proxy_resolution_url: only exact lowercase ws/wss prefixes
   are rewritten to their HTTP equivalents. *)
let proxy_resolution_url request_url =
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
      match swap "ws://" "http://" with Some u -> u | None -> request_url)

(* ---------- SystemProxyDecision + decision cache ---------- *)

type system_proxy_decision =
  | Sp_direct
  | Sp_proxy of string
  | Sp_unavailable of H.route_failure_class

let system_proxy_success_cache_ttl_seconds = 60.0
let system_proxy_unavailable_cache_ttl_seconds = 5.0
let system_proxy_cache_max_entries = 256

let hex_of_bytes s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

(* Keep URL-specific PAC decisions without retaining the raw
   routed URL: hex(SHA256("system-proxy-cache-v1\0" || url)). *)
let system_proxy_cache_key request_url =
  hex_of_bytes
    (Codex_encoding_utilities.sha256 ("system-proxy-cache-v1\000" ^ request_url))

type cached_decision = { decision : system_proxy_decision; expires_at : float }

type decision_cache = (string, cached_decision) Hashtbl.t

let create_decision_cache () : decision_cache = Hashtbl.create 64

(* cached_system_proxy_decision_from_cache: strictly-greater
   expiry wins; an expired entry is removed on lookup. *)
let cached_decision_from_cache cache ~cache_key ~now =
  match Hashtbl.find_opt cache cache_key with
  | None -> None
  | Some cached ->
      if cached.expires_at > now then Some cached.decision
      else begin
        Hashtbl.remove cache cache_key;
        None
      end

(* insert_system_proxy_cache_entry: success TTL 60s, unavailable
   5s; expired entries are retained-out first, then at capacity
   the earliest-expiring other entry is evicted. *)
let insert_decision_cache_entry cache ~cache_key decision ~now =
  let ttl =
    match decision with
    | Sp_direct | Sp_proxy _ -> system_proxy_success_cache_ttl_seconds
    | Sp_unavailable _ -> system_proxy_unavailable_cache_ttl_seconds
  in
  let expired =
    Hashtbl.fold
      (fun k v acc -> if v.expires_at > now then acc else k :: acc)
      cache []
  in
  List.iter (Hashtbl.remove cache) expired;
  if Hashtbl.length cache >= system_proxy_cache_max_entries
     && not (Hashtbl.mem cache cache_key)
  then begin
    let victim =
      Hashtbl.fold
        (fun k v acc ->
          match acc with
          | None -> Some (k, v.expires_at)
          | Some (_, e) when v.expires_at < e -> Some (k, v.expires_at)
          | other -> other)
        cache None
    in
    match victim with Some (k, _) -> Hashtbl.remove cache k | None -> ()
  end;
  Hashtbl.replace cache cache_key
    { decision; expires_at = now +. ttl }

(* Process-wide cache (SYSTEM_PROXY_CACHE).  Single-flight:
   the cache mutex is held across platform resolution, so a
   concurrent waiter re-checks the cache instead of resolving
   the platform proxy again. *)
let system_proxy_cache = create_decision_cache ()
let system_proxy_cache_mutex = Mutex.create ()

let with_system_proxy_cache_lock f =
  Mutex.lock system_proxy_cache_mutex;
  match f () with
  | result ->
      Mutex.unlock system_proxy_cache_mutex;
      result
  | exception exn ->
      Mutex.unlock system_proxy_cache_mutex;
      raise exn

let cache_system_proxy_decision request_url decision =
  with_system_proxy_cache_lock (fun () ->
      insert_decision_cache_entry system_proxy_cache
        ~cache_key:(system_proxy_cache_key request_url) decision
        ~now:(Unix.gettimeofday ()))

let cache_system_proxy_route_for_test request_url proxy_url =
  let decision =
    match proxy_url with None -> Sp_direct | Some url -> Sp_proxy url
  in
  cache_system_proxy_decision request_url decision

(* route_from_system_decision: a concrete system decision is
   final (no_proxy = None); Unavailable falls through to the
   environment route. *)
let route_from_system_decision ~getenv kind decision =
  match decision with
  | Sp_direct -> H.Direct
  | Sp_proxy url -> H.Proxy { url; no_proxy = None }
  | Sp_unavailable _ -> H.resolve_env_proxy_route getenv kind

(* resolve_proxy_route (outbound_proxy.rs): ReqwestDefault
   preserves transport behaviour; otherwise ws/wss resolve as
   http/https, an unparseable origin is Direct, and the system
   decision (cached) decides before env. *)
let resolve_proxy_route_with ~getenv ~platform_resolve policy request_url =
  match policy with
  | H.Reqwest_default -> H.Transport_default
  | H.Respect_system_proxy ->
      let kind = H.env_proxy_kind_of_url request_url in
      let resolution_url = proxy_resolution_url request_url in
      (match request_origin_parse resolution_url with
      | None -> H.Direct
      | Some origin ->
          let cache_key = system_proxy_cache_key resolution_url in
          let decision =
            with_system_proxy_cache_lock (fun () ->
                match
                  cached_decision_from_cache system_proxy_cache ~cache_key
                    ~now:(Unix.gettimeofday ())
                with
                | Some decision -> decision
                | None ->
                    let decision = platform_resolve resolution_url origin in
                    insert_decision_cache_entry system_proxy_cache
                      ~cache_key decision ~now:(Unix.gettimeofday ());
                    decision)
          in
          route_from_system_decision ~getenv kind decision)

(* cached_proxy_route: cache-only probe for the async path;
   unparseable origin is Direct, a miss is None (caller then
   resolves on the blocking lane). *)
let cached_proxy_route ~getenv request_url =
  let kind = H.env_proxy_kind_of_url request_url in
  let resolution_url = proxy_resolution_url request_url in
  match request_origin_parse resolution_url with
  | None -> Some H.Direct
  | Some _ ->
      Option.map
        (route_from_system_decision ~getenv kind)
        (with_system_proxy_cache_lock (fun () ->
             cached_decision_from_cache system_proxy_cache
               ~cache_key:(system_proxy_cache_key resolution_url)
               ~now:(Unix.gettimeofday ())))

(* ---------- no_proxy matching (windows.rs helper) ---------- *)

let find_sub_from s sub start =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  go start

let wildcard_host_match pattern host =
  let remaining = ref host in
  let first = ref true in
  let ok = ref true in
  List.iter
    (fun part ->
      if !ok && part <> "" then begin
        if !first
           && not
                (String.length pattern > 0 && pattern.[0] = '*')
        then
          if
            String.length !remaining >= String.length part
            && String.sub !remaining 0 (String.length part) = part
          then
            remaining :=
              String.sub !remaining (String.length part)
                (String.length !remaining - String.length part)
          else ok := false
        else
          match find_sub_from !remaining part 0 with
          | Some index ->
              remaining :=
                String.sub !remaining (index + String.length part)
                  (String.length !remaining - index - String.length part)
          | None -> ok := false;
        first := false
      end)
    (String.split_on_char '*' pattern);
  !ok
  && ((String.length pattern > 0
       && pattern.[String.length pattern - 1] = '*')
      || !remaining = "")

let no_proxy_entry_matches_origin entry origin =
  if entry = "*" then true
  else
    let entry =
      let stripped =
        let strip prefix =
          let n = String.length prefix in
          if String.length entry >= n && String.sub entry 0 n = prefix
          then Some (String.sub entry n (String.length entry - n))
          else None
        in
        match strip "http://" with
        | Some e -> e
        | None -> (
            match strip "https://" with Some e -> e | None -> entry)
      in
      String.lowercase_ascii (trim_brackets stripped)
    in
    (* A trailing :port splits only when the host part carries
       no further colon (bare IPv6 entries stay whole). *)
    let entry, port =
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
    if match port with Some p -> p <> origin.port | None -> false then false
    else if String.length entry > 0 && entry.[0] = '.' then
      let suffix = String.sub entry 1 (String.length entry - 1) in
      origin.host = suffix
      || (String.length origin.host > String.length suffix
          && String.sub origin.host
               (String.length origin.host - String.length suffix - 1)
               (String.length suffix + 1)
             = "." ^ suffix)
    else if String.contains entry '*' then
      wildcard_host_match entry origin.host
    else origin.host = entry

let no_proxy_matches_origin no_proxy origin =
  String.split_on_char ',' no_proxy
  |> List.map String.trim
  |> List.filter (fun entry -> entry <> "")
  |> List.exists (fun entry -> no_proxy_entry_matches_origin entry origin)

(* ---------- parse_proxy_list (WinHTTP / PAC result) ---------- *)

type parsed_proxy_list_decision =
  | Pl_direct
  | Pl_proxy of string
  | Pl_unsupported_scheme
  | Pl_unavailable

let proxy_url_from_hostport proxy_scheme hostport =
  if hostport = "" then Pl_unavailable
  else if find_sub_from hostport "://" 0 <> None then Pl_proxy hostport
  else Pl_proxy (proxy_scheme ^ "://" ^ hostport)

let parse_proxy_key_token token target_scheme =
  match String.index_opt token '=' with
  | None -> None
  | Some i ->
      let key = String.sub token 0 i in
      let value =
        String.sub token (i + 1) (String.length token - i - 1)
      in
      if String.lowercase_ascii (String.trim key)
         = String.lowercase_ascii target_scheme
      then Some (proxy_url_from_hostport "http" (String.trim value))
      else Some Pl_unavailable

let split_whitespace s =
  String.split_on_char ' ' s
  |> List.concat_map (String.split_on_char '\t')
  |> List.filter (fun t -> t <> "")

let parse_proxy_token token target_scheme =
  if String.lowercase_ascii token = "direct" then Pl_direct
  else
    match parse_proxy_key_token token target_scheme with
    | Some decision -> decision
    | None ->
        if String.contains token '=' then Pl_unavailable
        else
          (match split_whitespace token with
          | [ directive; hostport ] -> (
              match String.lowercase_ascii directive with
              | "proxy" | "http" -> proxy_url_from_hostport "http" hostport
              | "https" -> proxy_url_from_hostport "https" hostport
              | "socks" | "socks4" | "socks5" -> Pl_unsupported_scheme
              | _ -> Pl_unavailable)
          | _ -> proxy_url_from_hostport "http" token)

(* Segments split on ';'. A segment that is exactly
   "<directive> <hostport>" (proxy/http/https/socks) is one
   token; anything else is tokenized on whitespace. First
   Direct/Proxy wins; unsupported is remembered, unavailable
   is skipped. *)
let parse_proxy_list input target_scheme =
  let saw_unsupported = ref false in
  let process_token token =
    match parse_proxy_token token target_scheme with
    | (Pl_direct | Pl_proxy _) as decision -> Some decision
    | Pl_unsupported_scheme ->
        saw_unsupported := true;
        None
    | Pl_unavailable -> None
  in
  let segments =
    String.split_on_char ';' input
    |> List.map String.trim
    |> List.filter (fun segment -> segment <> "")
  in
  let rec go = function
    | [] ->
        if !saw_unsupported then Pl_unsupported_scheme else Pl_unavailable
    | segment :: rest ->
        let is_proxy_directive =
          match split_whitespace segment with
          | [ directive; _hostport ] ->
              List.mem (String.lowercase_ascii directive)
                [ "proxy"; "http"; "https"; "socks"; "socks4"; "socks5" ]
          | _ -> false
        in
        let tokens =
          if is_proxy_directive then [ segment ]
          else split_whitespace segment
        in
        (match List.find_map process_token tokens with
        | Some decision -> decision
        | None -> go rest)
  in
  go segments

(* ---------- outbound_proxy/macos.rs ---------- *)

(* CF proxy dictionary values as the platform layer reads them:
   kCFProxyTypeKey etc. Type spellings are CFNetwork's. *)
type cf_proxy_entry = {
  cf_type : string option;
  cf_host : string option;
  cf_port : int option;
  cf_pac_url : string option;
  cf_pac_script : string option;
}

let cf_proxy_type_none = "kCFProxyTypeNone"
let cf_proxy_type_http = "kCFProxyTypeHTTP"
let cf_proxy_type_https = "kCFProxyTypeHTTPS"
let cf_proxy_type_socks = "kCFProxyTypeSOCKS"
let cf_proxy_type_auto_url = "kCFProxyTypeAutoConfigurationURL"
let cf_proxy_type_auto_js = "kCFProxyTypeAutoConfigurationJavaScript"

let pac_execution_timeout_seconds = 5.0

type proxy_entry_decision =
  | Pe_direct
  | Pe_proxy of string
  | Pe_unsupported_scheme
  | Pe_unavailable

let bracket_ipv6_host host =
  if String.contains host ':' && not (String.length host > 0 && host.[0] = '[')
  then "[" ^ host ^ "]"
  else host

(* concrete_proxy_entry: empty/missing host is Unavailable; a
   non-positive port is omitted from the URL. CFNetwork's HTTPS
   type is a tunneling proxy, so both HTTP and HTTPS entries
   produce an http:// proxy URL (no TLS-to-proxy transport). *)
let concrete_proxy_entry entry =
  match entry.cf_host with
  | Some host when host <> "" ->
      let host = bracket_ipv6_host host in
      let url =
        match entry.cf_port with
        | Some port when port > 0 -> Printf.sprintf "http://%s:%d" host port
        | _ -> "http://" ^ host
      in
      Pe_proxy url
  | _ -> Pe_unavailable

(* proxy_array_decision: CFNetwork failover order, first
   concrete decision wins; unsupported beats unavailable;
   an all-empty list is Direct. *)
let rec proxy_array_decision ~execute_pac entries =
  let saw_unsupported = ref false in
  let saw_unavailable = ref false in
  let rec go = function
    | [] ->
        if !saw_unsupported then
          Sp_unavailable H.Unsupported_proxy_scheme
        else if !saw_unavailable then
          Sp_unavailable H.Proxy_resolution_unavailable
        else Sp_direct
    | entry :: rest -> (
        match proxy_entry_decision ~execute_pac entry with
        | Pe_direct -> Sp_direct
        | Pe_proxy url -> Sp_proxy url
        | Pe_unsupported_scheme ->
            saw_unsupported := true;
            go rest
        | Pe_unavailable ->
            saw_unavailable := true;
            go rest)
  in
  go entries

and proxy_entry_decision ~execute_pac entry =
  match entry.cf_type with
  | None -> Pe_unavailable
  | Some t when t = cf_proxy_type_none -> Pe_direct
  | Some t when t = cf_proxy_type_http || t = cf_proxy_type_https ->
      concrete_proxy_entry entry
  | Some t when t = cf_proxy_type_socks -> Pe_unsupported_scheme
  | Some t when t = cf_proxy_type_auto_url -> (
      match entry.cf_pac_url with
      | None -> Pe_unavailable
      | Some pac_url ->
          pac_decision ~execute_pac (execute_pac (`Url pac_url)))
  | Some t when t = cf_proxy_type_auto_js -> (
      match entry.cf_pac_script with
      | None -> Pe_unavailable
      | Some script ->
          pac_decision ~execute_pac (execute_pac (`Script script)))
  | Some _ -> Pe_unavailable

(* pac_decision: PAC execution errors collapse to
   Unsupported/Unavailable; a successful PAC array re-enters
   proxy_array_decision. execute_pac upstream runs the
   CFNetwork callback on a run loop with a 5s deadline:
   timeout is ConnectTimeout, callback error/null is
   ProxyResolutionUnavailable (both collapse here). *)
and pac_decision ~execute_pac result =
  match result with
  | Error H.Unsupported_proxy_scheme -> Pe_unsupported_scheme
  | Error _ -> Pe_unavailable
  | Ok entries -> (
      match proxy_array_decision ~execute_pac entries with
      | Sp_direct -> Pe_direct
      | Sp_proxy url -> Pe_proxy url
      | Sp_unavailable H.Unsupported_proxy_scheme -> Pe_unsupported_scheme
      | Sp_unavailable _ -> Pe_unavailable)

(* macos::resolve over the platform primitives: unparseable
   target URL is InvalidProxyConfig; missing settings or a
   null CFNetworkCopyProxiesForURL is
   ProxyResolutionUnavailable. *)
let macos_resolve ~cf_url_ok ~settings ~copy_proxies ~execute_pac request_url =
  if not (cf_url_ok request_url) then
    Sp_unavailable H.Invalid_proxy_config
  else
    match settings () with
    | None -> Sp_unavailable H.Proxy_resolution_unavailable
    | Some settings -> (
        match copy_proxies request_url settings with
        | None -> Sp_unavailable H.Proxy_resolution_unavailable
        | Some entries -> proxy_array_decision ~execute_pac entries)

type macos_system_proxy_configuration =
  | Macos_automatic
  | Macos_manual
  | Macos_direct
  | Macos_unavailable

(* macos::configuration: first classifiable entry wins, PAC
   types are Automatic, HTTP/HTTPS Manual, None Direct;
   anything else (incl. SOCKS) is skipped, exhaustion is
   Unavailable. No PAC execution, no proxy URLs exposed. *)
let macos_configuration_of_entries entries =
  let rec go = function
    | [] -> Macos_unavailable
    | entry :: rest -> (
        match entry.cf_type with
        | Some t when t = cf_proxy_type_auto_url || t = cf_proxy_type_auto_js
          ->
            Macos_automatic
        | Some t when t = cf_proxy_type_http || t = cf_proxy_type_https ->
            Macos_manual
        | Some t when t = cf_proxy_type_none -> Macos_direct
        | _ -> go rest)
  in
  go entries

(* macos::configuration over the platform primitives: an
   unparseable destination, missing settings, or a null
   CFNetworkCopyProxiesForURL is Unavailable; no PAC script
   executes and no proxy URL is exposed. *)
let macos_system_proxy_configuration_of_url ~cf_url_ok ~settings
    ~copy_proxies request_url =
  if not (cf_url_ok request_url) then Macos_unavailable
  else
    match settings () with
    | None -> Macos_unavailable
    | Some settings -> (
        match copy_proxies request_url settings with
        | None -> Macos_unavailable
        | Some entries -> macos_configuration_of_entries entries)

(* manual_proxies_disabled: reqwest's matcher consults only
   the top-level HTTPEnable/HTTPSEnable switches (== 1). *)
let macos_manual_proxies_disabled settings =
  List.for_all
    (fun key -> List.assoc_opt key settings <> Some 1)
    [ "HTTPEnable"; "HTTPSEnable" ]

(* reusable_default_proxy (macOS reuse key): both HTTP and
   HTTPS env proxies configured shares the transport default;
   any partial env override may still pick up OS values (no
   reuse); otherwise reuse-as-Direct only when the manual
   switches are disabled. *)
type proxy_routing = Routing_transport_default | Routing_direct

let reusable_default_proxy ~getenv ~manual_disabled =
  let configured name = H.proxy_env_value getenv name <> None in
  let http = configured "HTTP_PROXY" in
  let https = configured "HTTPS_PROXY" in
  if http && https then Some Routing_transport_default
  else if http || https || configured "ALL_PROXY" then None
  else
    match manual_disabled () with
    | Some true -> Some Routing_direct
    | _ -> None

(* ---------- outbound_proxy/windows.rs ---------- *)

type ie_proxy_config = {
  auto_detect : bool;
  auto_config_url : string option;
  static_proxy : string option;
  proxy_bypass : string option;
}

let default_ie_proxy_config =
  {
    auto_detect = false;
    auto_config_url = None;
    static_proxy = None;
    proxy_bypass = None;
  }

(* ERROR_FILE_NOT_FOUND (2) from
   WinHttpGetIEProxyConfigForCurrentUser: no IE settings, so
   WinHTTP falls back to WPAD auto-detect. *)
let ie_config_of_winhttp_result = function
  | Ok config -> Ok config
  | Error 2 -> Ok { default_ie_proxy_config with auto_detect = true }
  | Error code -> Error code

(* WinHTTP error-code classification, verbatim groups. Codes
   are the WinHTTP ERROR_WINHTTP_* values (12000 range). *)
let classify_winhttp_error code =
  match code with
  | 12002 (* TIMEOUT *) -> H.Connect_timeout
  | 12015 (* LOGIN_FAILURE *) -> H.Proxy_authentication_required
  | 12180 (* AUTODETECTION_FAILED *) | 12166 (* BAD_AUTO_PROXY_SCRIPT *)
  | 12167 (* SCRIPT_EXECUTION_ERROR *) | 12165 (* UNABLE_TO_DOWNLOAD_SCRIPT *)
  | 12164 (* UNHANDLED_SCRIPT_TYPE *) ->
      H.Proxy_resolution_unavailable
  | 12038 (* SECURE_CERT_CN_INVALID *) | 12037 (* SECURE_CERT_DATE_INVALID *)
  | 12170 (* SECURE_CERT_REVOKED *) | 12057 (* SECURE_CERT_REV_FAILED *)
  | 12179 (* SECURE_CERT_WRONG_USAGE *) | 12157 (* SECURE_CHANNEL_ERROR *)
  | 12175 (* SECURE_FAILURE *) | 12045 (* SECURE_INVALID_CA *)
  | 12169 (* SECURE_INVALID_CERT *) ->
      H.Tls_error
  | 12005 (* INVALID_URL *) | 12006 (* UNRECOGNIZED_SCHEME *) ->
      H.Invalid_proxy_config
  | 12029 (* CANNOT_CONNECT *) | 12030 (* CONNECTION_ERROR *)
  | 12007 (* NAME_NOT_RESOLVED *) ->
      H.Resolver_error
  | _ -> H.Resolver_error

(* WINHTTP_AUTOPROXY_OPTIONS shapes: PAC URL logs on if
   challenged (fAutoLogonIfChallenged TRUE); WPAD auto-detect
   uses DHCP|DNS_A and does not. *)
type winhttp_autoproxy_options = {
  flags : int;
  auto_detect_flags : int;
  auto_config_url : string option;
  auto_logon_if_challenged : bool;
}

let winhttp_autoproxy_config_url = 0x00000002
let winhttp_autoproxy_auto_detect = 0x00000001
let winhttp_auto_detect_type_dhcp = 0x00000001
let winhttp_auto_detect_type_dns_a = 0x00000002
let winhttp_access_type_no_proxy = 1
let winhttp_access_type_named_proxy = 3

let pac_url_options pac_url =
  {
    flags = winhttp_autoproxy_config_url;
    auto_detect_flags = 0;
    auto_config_url = Some pac_url;
    auto_logon_if_challenged = true;
  }

let auto_detect_options =
  {
    flags = winhttp_autoproxy_auto_detect;
    auto_detect_flags =
      winhttp_auto_detect_type_dhcp lor winhttp_auto_detect_type_dns_a;
    auto_config_url = None;
    auto_logon_if_challenged = false;
  }

(* resolve_with_winhttp_options result mapping: session-open
   or GetProxyForUrl failure classifies the last error;
   NO_PROXY access is Direct; a non-NAMED access type or a
   missing proxy string is ProxyResolutionUnavailable; the
   named list goes through parse_proxy_list. Empty wide
   strings read as None upstream (GlobalWideString). *)
let winhttp_proxy_info_decision ~access_type ~proxy origin =
  if access_type = winhttp_access_type_no_proxy then Sp_direct
  else if access_type <> winhttp_access_type_named_proxy then
    Sp_unavailable H.Proxy_resolution_unavailable
  else
    match proxy with
    | Some proxy when proxy <> "" -> (
        match parse_proxy_list proxy origin.scheme with
        | Pl_direct -> Sp_direct
        | Pl_proxy url -> Sp_proxy url
        | Pl_unsupported_scheme -> Sp_unavailable H.Unsupported_proxy_scheme
        | Pl_unavailable -> Sp_unavailable H.Proxy_resolution_unavailable)
    | _ -> Sp_unavailable H.Proxy_resolution_unavailable

(* proxy_bypass_matches_origin: entries split on ';' ',' or
   whitespace; "<local>" (case-insensitive) matches a host
   with no dot; others use no_proxy matching. *)
let proxy_bypass_matches_origin proxy_bypass origin =
  let entries =
    proxy_bypass
    |> String.map (fun c ->
           if
             c = ';' || c = ',' || c = ' ' || c = '\t' || c = '\n'
             || c = '\r' || c = '\011' || c = '\012'
           then ','
           else c)
    |> String.split_on_char ','
    |> List.map String.trim
    |> List.filter (fun entry -> entry <> "")
  in
  List.exists
    (fun entry ->
      if String.lowercase_ascii entry = "<local>" then
        not (String.contains origin.host '.')
      else no_proxy_matches_origin entry origin)
    entries

(* windows::resolve: PAC URL first, then WPAD auto-detect,
   each only final when not Unavailable; then the static
   proxy (bypass list can force Direct); if auto config was
   configured but produced nothing, Unavailable; otherwise
   Direct. [winhttp_resolve] is WinHttpGetProxyForUrl. *)
let windows_resolve ~(ie_config : (ie_proxy_config, int) result) ~winhttp_resolve
    request_url origin =
  (* ERROR_FILE_NOT_FOUND is the WPAD fallback, not a failure:
     upstream current_user_ie_proxy_config already converted
     it before resolve sees the config. *)
  match ie_config_of_winhttp_result ie_config with
  | Error code -> Sp_unavailable (classify_winhttp_error code)
  | Ok config ->
      let try_options options =
        match winhttp_resolve request_url options origin with
        | Sp_unavailable _ -> None
        | decision -> Some decision
      in
      let from_pac =
        match config.auto_config_url with
        | Some pac_url -> try_options (pac_url_options pac_url)
        | None -> None
      in
      let from_detect =
        match from_pac with
        | Some _ as d -> d
        | None ->
            if config.auto_detect then try_options auto_detect_options
            else None
      in
      (match from_detect with
      | Some decision -> decision
      | None -> (
          match config.static_proxy with
          | Some proxy ->
              if
                match config.proxy_bypass with
                | Some bypass -> proxy_bypass_matches_origin bypass origin
                | None -> false
              then Sp_direct
              else
                (match parse_proxy_list proxy origin.scheme with
                | Pl_direct -> Sp_direct
                | Pl_proxy url -> Sp_proxy url
                | Pl_unsupported_scheme ->
                    Sp_unavailable H.Unsupported_proxy_scheme
                | Pl_unavailable ->
                    Sp_unavailable H.Proxy_resolution_unavailable)
          | None ->
              if config.auto_config_url <> None || config.auto_detect then
                Sp_unavailable H.Proxy_resolution_unavailable
              else Sp_direct))

(* ---------- windows_tls.rs ---------- *)

(* build_windows_platform_tls_config: platform verifier
   (on-demand trusted-root retrieval), and it does NOT load
   Codex custom CA settings: callers with a configured bundle
   must retain the custom-CA path. Selection transcribed;
   the rustls config itself is the platform layer's. *)
type windows_tls_selection =
  | Windows_platform_verifier
  | Custom_ca_bundle of string

let windows_tls_selection ~custom_ca_file =
  match custom_ca_file with
  | Some path -> Custom_ca_bundle path
  | None -> Windows_platform_verifier

(* ---------- windows_proxy_auth.rs + pipe.rs ---------- *)

let invalid_windows_proxy_message = "invalid Windows authentication proxy route"

(* parse_proxy_url: http/https only, no userinfo. *)
let parse_windows_proxy_url proxy_url =
  match H.parse_url proxy_url with
  | Some u
    when (u.H.scheme = "http" || u.H.scheme = "https")
         && u.H.username = "" && u.H.password = None && u.H.host <> None ->
      Ok u
  | _ -> Error invalid_windows_proxy_message

(* can_authenticate_route: only https targets through a
   parseable proxy route can take the 407 auth path. *)
let can_authenticate_route target route =
  match route with
  | H.Proxy { url; _ } -> (
      match H.parse_url target with
      | Some t when t.H.scheme = "https" ->
          Result.is_ok (parse_windows_proxy_url url)
      | _ -> false)
  | H.Transport_default | H.Direct -> false

type windows_proxy_tls = Proxy_tls_default | Proxy_tls_custom

(* pipe_for TLS choice: the proxy URL parses first and a
   parse failure propagates; an https proxy reuses the
   caller's TLS config, anything else uses Default. *)
let pipe_proxy_tls proxy_url =
  match H.parse_url proxy_url with
  | None -> Error "relative URL without a base"
  | Some u when u.H.scheme = "https" -> Ok Proxy_tls_custom
  | Some _ -> Ok Proxy_tls_default

(* connect_windows_proxy plan: curl is pointed at a loopback
   listener under the real proxy hostname (resolve override
   "host:port:127.0.0.1" keeps the HTTP/<host> SPN identity),
   CONNECT tunnel, connect-only, empty proxy credentials,
   GSS-Negotiate + separately advertised NTLM (signed-in
   user). Codex owns the real proxy connection; curl's
   authenticated connection is the one kept, earlier attempts
   are shut down, and buffered prefix bytes (8192 chunks)
   precede the proxy stream. HTTPS proxies needing
   TLS-bound tokens are unsupported (curl does not own that
   connection). *)
type curl_proxy_auth_plan = {
  curl_proxy_url : string;
  curl_resolve_entry : string;
  curl_no_proxy : string;
  curl_url : string;
  curl_http_proxy_tunnel : bool;
  curl_connect_only : bool;
  curl_proxy_username : string;
  curl_proxy_password : string;
  curl_auth_gssnegotiate : bool;
  curl_auth_ntlm : bool;
  curl_progress_cancellation : bool;
  prefix_read_chunk_bytes : int;
}

let curl_proxy_auth_plan ~proxy_host ~local_port ~target_host ~target_port =
  {
    curl_proxy_url = Printf.sprintf "http://%s:%d" proxy_host local_port;
    curl_resolve_entry =
      Printf.sprintf "%s:%d:127.0.0.1" proxy_host local_port;
    curl_no_proxy = "";
    curl_url = Printf.sprintf "http://%s:%d/" target_host target_port;
    curl_http_proxy_tunnel = true;
    curl_connect_only = true;
    curl_proxy_username = "";
    curl_proxy_password = "";
    curl_auth_gssnegotiate = true;
    curl_auth_ntlm = true;
    curl_progress_cancellation = true;
    prefix_read_chunk_bytes = 8192;
  }

let authenticated_connection_ended_message =
  "authenticated proxy connection ended"

let curl_did_not_open_message = "curl did not open a proxy connection"
let proxy_socket_poisoned_message = "proxy socket state is poisoned"
let proxy_auth_timeout_message = "proxy authentication timed out"

(* pipe.rs: one pipe per proxy+destination, first instance
   exclusive, remote clients rejected, next instance prepared
   before serving (reqwest does not retry ERROR_PIPE_BUSY);
   auth failure surfaces before reqwest starts TLS. *)
let next_pipe_id = ref 0

let proxy_pipe_path ~pid =
  let id = !next_pipe_id in
  incr next_pipe_id;
  Printf.sprintf "\\\\.\\pipe\\codex-proxy-auth-%d-%d" pid id

type proxy_pipe_options = {
  first_pipe_instance : bool;
  reject_remote_clients : bool;
  prepare_next_before_serving : bool;
  authenticate_before_listen : bool;
}

let proxy_pipe_options =
  {
    first_pipe_instance = true;
    reject_remote_clients = true;
    prepare_next_before_serving = true;
    authenticate_before_listen = true;
  }

(* connect_to_proxy: TCP_NODELAY always; https proxies wrap
   TLS with SNI = proxy host (IP hosts stringify first). *)
let proxy_connect_port (u : H.url_parts) =
  match u.H.port with
  | Some p -> Some p
  | None -> (
      match u.H.scheme with
      | "http" -> Some 80
      | "https" -> Some 443
      | _ -> None)

(* ---------- login storage_file_windows.rs ---------- *)

(* replacement(): capture the destination DACL before any
   secret is written, protect it from parent inheritance
   (SE_DACL_PROTECTED), then CREATE_NEW a ".auth-" temp in
   the canonicalized parent with that descriptor, share
   read/write/delete, non-inheritable handle. A missing
   destination means no descriptor (parent inheritance);
   hard-linked destinations are refused. *)
type windows_replacement_plan = {
  temp_prefix : string;
  create_new : bool;
  share_read : bool;
  share_write : bool;
  share_delete : bool;
  inheritable_handle : bool;
  dacl_protected : bool;
  descriptor_from_destination : bool;
  canonicalize_parent : bool;
}

type windows_replacement_error =
  | Hard_linked_destination
  | No_parent
  | Os_error of int

let windows_replacement_error_to_string = function
  | Hard_linked_destination ->
      "atomic credential replacement does not support hard-linked files"
  | No_parent -> "credential file has no parent"
  | Os_error code -> Printf.sprintf "os error %d" code

let windows_replacement_plan ~destination_exists ~number_of_links ~has_parent =
  if not has_parent then Error No_parent
  else if destination_exists && number_of_links > 1 then
    Error Hard_linked_destination
  else
    Ok
      {
        temp_prefix = ".auth-";
        create_new = true;
        share_read = true;
        share_write = true;
        share_delete = true;
        inheritable_handle = false;
        dacl_protected = destination_exists;
        descriptor_from_destination = destination_exists;
        canonicalize_parent = true;
      }

(* ---------- platform dispatch ---------- *)

(* The OS-primitive record. macOS/Windows builds fill these
   from CFNetwork/WinHTTP; Linux is [linux_platform]. *)
type platform = {
  resolve_system_proxy : string -> request_origin -> system_proxy_decision;
  macos_configuration : string -> macos_system_proxy_configuration;
}

let linux_platform =
  {
    resolve_system_proxy =
      (fun _request_url _origin ->
        Sp_unavailable H.Proxy_resolution_unavailable);
    macos_configuration = (fun _ -> Macos_unavailable);
  }

(* HttpClientFactory::resolve_proxy_route on this platform. *)
let resolve_proxy_route ?(getenv = Sys.getenv_opt) ?(platform = linux_platform)
    policy request_url =
  resolve_proxy_route_with ~getenv
    ~platform_resolve:platform.resolve_system_proxy policy request_url
