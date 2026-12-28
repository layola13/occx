(* Completeness deepening round 42 (2026-12-25): http-client
   platform proxy execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   decision plans over supplied state — outbound_proxy/
   macos.rs whole (resolve ladder InvalidProxyConfig vs
   ProxyResolutionUnavailable, configuration first-classifiable
   find_map skipping SOCKS/missing types, manual_proxies_
   disabled HTTPEnable/HTTPSEnable == 1, CFNetwork failover
   array with unsupported-beats-unavailable and empty-is-
   Direct, entry arms None/HTTP/HTTPS-tunnel-to-http/SOCKS/
   PAC-URL/PAC-JS, concrete host/port with IPv6 bracketing,
   PAC run-loop execution with 5s deadline, 50ms slices,
   callback error/null, invalidate-on-timeout, cf value
   downcast arms), outbound_proxy/windows.rs whole (IE config
   FILE_NOT_FOUND WPAD fallback, empty wide string is None,
   PAC-URL then auto-detect then static ladder with only
   non-Unavailable final, bypass <local>/no-proxy split,
   WinHTTP options shapes incl. auto-logon split, proxy-info
   access-type arms, wide_null/UTF-16-lossy, error-code
   classification groups), windows_proxy_auth.rs + pipe.rs
   whole (parse/can-authenticate gates, curl loopback plan
   with resolve-override SPN identity, expected-peer gate,
   reconnect shutdown, authenticated-port selection, prefix
   drain over 8192 chunks with readiness wait, connect_to_
   proxy host/port/TLS arms, pipe id/path/options, TLS choice
   with parse-error propagation, connect timeout wording,
   prepare-next-before-serving listener), windows_tls.rs
   whole (ensure provider, then platform verifier; custom CA
   retained by caller).  CFNetwork/WinHTTP/curl/named-pipe
   primitives are host callbacks with the same ordering.
   Overlap registered only: decision shaping from
   Codex_platform_proxy, proxy-list/no-proxy from the round-41
   module; nothing replaced.  ococ overlap unchanged. *)

module H = Codex_http_client
module P = Codex_platform_proxy

let registry =
  [
    "macos resolve invalid url class";
    "macos resolve settings missing class";
    "macos resolve copy proxies null class";
    "macos configuration automatic first";
    "macos configuration manual arms";
    "macos configuration direct none";
    "macos configuration socks skipped";
    "macos configuration missing type skipped";
    "macos configuration unavailable arms";
    "macos manual proxies disabled switches";
    "macos manual proxies settings missing";
    "macos array first concrete wins";
    "macos array unsupported beats unavailable";
    "macos array empty direct";
    "macos entry none direct";
    "macos entry http concrete";
    "macos entry https tunnels http";
    "macos entry socks unsupported";
    "macos entry unknown unavailable";
    "macos entry missing type unavailable";
    "macos concrete empty host unavailable";
    "macos concrete port positive only";
    "macos concrete ipv6 bracket";
    "macos pac url missing unavailable";
    "macos pac script missing unavailable";
    "macos pac decision error collapse";
    "macos pac decision array reenter";
    "macos pac execute null source";
    "macos pac execute callback error null";
    "macos pac execute timeout invalidate";
    "macos pac execute slice stop";
    "macos cf string downcast";
    "macos cf i32 downcast";
    "macos cf url value arms";
    "windows ie file not found wpad";
    "windows ie error classify";
    "windows ie empty wide none";
    "windows resolve pac first final";
    "windows resolve detect after pac unavailable";
    "windows resolve static bypass direct";
    "windows resolve static list decision";
    "windows resolve auto configured unavailable";
    "windows resolve plain direct";
    "windows pac options autologon";
    "windows detect options dhcp dns";
    "windows proxy info access arms";
    "windows bypass local split";
    "windows wide null utf16 lossy";
    "windows error classify groups";
    "windows auth parse can authenticate";
    "windows auth curl plan identity";
    "windows auth expected peer reconnect";
    "windows auth authenticated selection prefix";
    "windows auth connect proxy tls arms";
    "windows pipe tls timeout listener";
    "windows tls platform verifier order";
  ]

let registry_count = List.length registry

(* ---------- shared decision types ---------- *)

type failure = H.route_failure_class

type decision = Direct | Proxy of string | Unavailable of failure

let decision_of_platform = function
  | P.Sp_direct -> Direct
  | P.Sp_proxy url -> Proxy url
  | P.Sp_unavailable failure -> Unavailable failure

let decision_to_platform = function
  | Direct -> P.Sp_direct
  | Proxy url -> P.Sp_proxy url
  | Unavailable failure -> P.Sp_unavailable failure

(* ---------- outbound_proxy/macos.rs ---------- *)

(* CF values as they arrive from a proxy dictionary: only the
   matching downcast succeeds, everything else is absent. *)
type cf_value =
  | Cf_string of string
  | Cf_number of int
  | Cf_url of string
  | Cf_other

type cf_entry = (string * cf_value) list

let cf_type_key = "kCFProxyTypeKey"
let cf_host_key = "kCFProxyHostNameKey"
let cf_port_key = "kCFProxyPortNumberKey"
let cf_pac_url_key = "kCFProxyAutoConfigurationURLKey"
let cf_pac_script_key = "kCFProxyAutoConfigurationJavaScriptKey"
let cf_type_none = "kCFProxyTypeNone"
let cf_type_http = "kCFProxyTypeHTTP"
let cf_type_https = "kCFProxyTypeHTTPS"
let cf_type_socks = "kCFProxyTypeSOCKS"
let cf_type_auto_url = "kCFProxyTypeAutoConfigurationURL"
let cf_type_auto_js = "kCFProxyTypeAutoConfigurationJavaScript"

let cf_string_value entry key =
  match List.assoc_opt key entry with
  | Some (Cf_string value) -> Some value
  | _ -> None

let cf_i32_value entry key =
  match List.assoc_opt key entry with
  | Some (Cf_number value) -> Some value
  | _ -> None

(* cf_url_value: a CFURL value is taken as-is; a CFString is
   re-parsed through CFURLCreateWithString (host [cf_url_ok]);
   any other type is absent. *)
let cf_url_value ~cf_url_ok entry key =
  match List.assoc_opt key entry with
  | Some (Cf_url url) -> Some url
  | Some (Cf_string value) -> if cf_url_ok value then Some value else None
  | _ -> None

let bracket_ipv6_host host =
  if String.contains host ':' && not (String.length host > 0 && host.[0] = '[')
  then "[" ^ host ^ "]"
  else host

type entry_decision =
  | Entry_direct
  | Entry_proxy of string
  | Entry_unsupported_scheme
  | Entry_unavailable

(* concrete_proxy_entry: missing/empty host is Unavailable; the
   port rides only when present and positive. *)
let concrete_proxy_entry entry scheme =
  match cf_string_value entry cf_host_key with
  | Some host when host <> "" ->
      let host = bracket_ipv6_host host in
      let url =
        match cf_i32_value entry cf_port_key with
        | Some port when port > 0 ->
            Printf.sprintf "%s://%s:%d" scheme host port
        | _ -> scheme ^ "://" ^ host
      in
      Entry_proxy url
  | _ -> Entry_unavailable

type pac_request = Pac_url of string | Pac_script of string

(* proxy_array_decision / proxy_entry_decision / pac_decision,
   mutually recursive exactly as upstream: failover order,
   first concrete wins, unsupported beats unavailable, an
   exhausted list with neither is Direct.  The HTTPS proxy
   type tunnels, so it also produces an http:// URL. *)
let rec proxy_array_decision ~cf_url_ok ~execute_pac entries =
  let saw_unsupported = ref false in
  let saw_unavailable = ref false in
  let rec go = function
    | [] ->
        if !saw_unsupported then Unavailable H.Unsupported_proxy_scheme
        else if !saw_unavailable then
          Unavailable H.Proxy_resolution_unavailable
        else Direct
    | entry :: rest -> (
        match proxy_entry_decision ~cf_url_ok ~execute_pac entry with
        | Entry_direct -> Direct
        | Entry_proxy url -> Proxy url
        | Entry_unsupported_scheme ->
            saw_unsupported := true;
            go rest
        | Entry_unavailable ->
            saw_unavailable := true;
            go rest)
  in
  go entries

and proxy_entry_decision ~cf_url_ok ~execute_pac entry =
  match cf_string_value entry cf_type_key with
  | None -> Entry_unavailable
  | Some t when t = cf_type_none -> Entry_direct
  | Some t when t = cf_type_http -> concrete_proxy_entry entry "http"
  | Some t when t = cf_type_https -> concrete_proxy_entry entry "http"
  | Some t when t = cf_type_socks -> Entry_unsupported_scheme
  | Some t when t = cf_type_auto_url -> (
      match cf_url_value ~cf_url_ok entry cf_pac_url_key with
      | None -> Entry_unavailable
      | Some pac_url ->
          pac_decision ~cf_url_ok ~execute_pac
            (execute_pac (Pac_url pac_url)))
  | Some t when t = cf_type_auto_js -> (
      match cf_string_value entry cf_pac_script_key with
      | None -> Entry_unavailable
      | Some script ->
          pac_decision ~cf_url_ok ~execute_pac
            (execute_pac (Pac_script script)))
  | Some _ -> Entry_unavailable

and pac_decision ~cf_url_ok ~execute_pac result =
  match result with
  | Error H.Unsupported_proxy_scheme -> Entry_unsupported_scheme
  | Error _ -> Entry_unavailable
  | Ok entries -> (
      match proxy_array_decision ~cf_url_ok ~execute_pac entries with
      | Direct -> Entry_direct
      | Proxy url -> Entry_proxy url
      | Unavailable H.Unsupported_proxy_scheme -> Entry_unsupported_scheme
      | Unavailable _ -> Entry_unavailable)

(* execute_pac: create the run-loop source (null is
   ProxyResolutionUnavailable), add it, then run 50ms slices
   until the callback lands or the 5s deadline passes; on
   timeout the source is invalidated before removal, and the
   result defaults to ConnectTimeout.  The host supplies the
   callback outcome per slice: [Pac_pending] keeps waiting. *)
let pac_execution_timeout_ms = 5000
let pac_run_loop_slice_ms = 50

type pac_slice = Pac_pending | Pac_callback of (cf_entry list, failure) result

type pac_execution = {
  pac_result : (cf_entry list, failure) result;
  pac_slices_run : int;
  pac_source_invalidated : bool;
  pac_source_removed : bool;
}

let execute_pac ~create_source ~run_slice =
  if not (create_source ()) then
    {
      pac_result = Error H.Proxy_resolution_unavailable;
      pac_slices_run = 0;
      pac_source_invalidated = false;
      pac_source_removed = false;
    }
  else
    let rec loop elapsed slices =
      if elapsed >= pac_execution_timeout_ms then
        {
          pac_result = Error H.Connect_timeout;
          pac_slices_run = slices;
          pac_source_invalidated = true;
          pac_source_removed = true;
        }
      else
        match run_slice () with
        | Pac_callback result ->
            {
              pac_result = result;
              pac_slices_run = slices + 1;
              pac_source_invalidated = false;
              pac_source_removed = true;
            }
        | Pac_pending ->
            loop (elapsed + pac_run_loop_slice_ms) (slices + 1)
    in
    loop 0 0

(* pac_result_callback: an error or a null proxy array is
   ProxyResolutionUnavailable; otherwise the array is kept
   under the get rule and the run loop stops. *)
let pac_callback_result ~error_present ~proxies =
  if error_present || proxies = None then
    Error H.Proxy_resolution_unavailable
  else match proxies with Some entries -> Ok entries | None -> assert false

type macos_host = {
  macos_cf_url_ok : string -> bool;
  macos_settings : unit -> (string * cf_value) list option;
  macos_copy_proxies : string -> cf_entry list option;
  macos_execute_pac : pac_request -> (cf_entry list, failure) result;
}

let macos_resolve host request_url =
  if not (host.macos_cf_url_ok request_url) then
    Unavailable H.Invalid_proxy_config
  else
    match host.macos_settings () with
    | None -> Unavailable H.Proxy_resolution_unavailable
    | Some _settings -> (
        match host.macos_copy_proxies request_url with
        | None -> Unavailable H.Proxy_resolution_unavailable
        | Some entries ->
            proxy_array_decision ~cf_url_ok:host.macos_cf_url_ok
              ~execute_pac:host.macos_execute_pac entries)

type macos_configuration =
  | Configuration_automatic
  | Configuration_manual
  | Configuration_direct
  | Configuration_unavailable

(* configuration: find_map over the candidates — PAC types are
   Automatic, HTTP/HTTPS Manual, None Direct; a missing type,
   SOCKS, or anything else yields None from the closure and
   the scan continues; exhaustion is Unavailable. *)
let macos_configuration_of_entries entries =
  let rec go = function
    | [] -> Configuration_unavailable
    | entry :: rest -> (
        match cf_string_value entry cf_type_key with
        | Some t when t = cf_type_auto_url || t = cf_type_auto_js ->
            Configuration_automatic
        | Some t when t = cf_type_http || t = cf_type_https ->
            Configuration_manual
        | Some t when t = cf_type_none -> Configuration_direct
        | _ -> go rest)
  in
  go entries

let macos_configuration host request_url =
  if not (host.macos_cf_url_ok request_url) then Configuration_unavailable
  else
    match host.macos_settings () with
    | None -> Configuration_unavailable
    | Some _settings -> (
        match host.macos_copy_proxies request_url with
        | None -> Configuration_unavailable
        | Some entries -> macos_configuration_of_entries entries)

(* manual_proxies_disabled: only the top-level HTTPEnable /
   HTTPSEnable switches, each compared to exactly 1; missing
   settings is None, not "disabled". *)
let macos_manual_proxies_disabled host =
  match host.macos_settings () with
  | None -> None
  | Some settings ->
      Some
        (List.for_all
           (fun key -> cf_i32_value settings key <> Some 1)
           [ "HTTPEnable"; "HTTPSEnable" ])

(* ---------- outbound_proxy/windows.rs ---------- *)

let error_file_not_found = 2

type ie_proxy_config = {
  ie_auto_detect : bool;
  ie_auto_config_url : string option;
  ie_static_proxy : string option;
  ie_proxy_bypass : string option;
}

let default_ie_proxy_config =
  {
    ie_auto_detect = false;
    ie_auto_config_url = None;
    ie_static_proxy = None;
    ie_proxy_bypass = None;
  }

(* GlobalWideString::into_string: null or empty reads as None. *)
let wide_string_option = function
  | None | Some "" -> None
  | Some value -> Some value

let ie_config_of_raw ~auto_detect ~auto_config_url ~static_proxy
    ~proxy_bypass =
  {
    ie_auto_detect = auto_detect;
    ie_auto_config_url = wide_string_option auto_config_url;
    ie_static_proxy = wide_string_option static_proxy;
    ie_proxy_bypass = wide_string_option proxy_bypass;
  }

(* classify_winhttp_error, verbatim groups; the default arm is
   ResolverError, same as the connect/name arms. *)
let classify_winhttp_error code =
  match code with
  | 12002 -> H.Connect_timeout
  | 12015 -> H.Proxy_authentication_required
  | 12180 | 12166 | 12167 | 12165 | 12164 ->
      H.Proxy_resolution_unavailable
  | 12038 | 12037 | 12170 | 12057 | 12179 | 12157 | 12175 | 12045 | 12169 ->
      H.Tls_error
  | 12005 | 12006 -> H.Invalid_proxy_config
  | 12029 | 12030 | 12007 -> H.Resolver_error
  | _ -> H.Resolver_error

(* current_user_ie_proxy_config: ERROR_FILE_NOT_FOUND falls
   back to WPAD auto-detect; any other failure classifies. *)
let ie_config_of_result = function
  | Ok config -> Ok config
  | Error code when code = error_file_not_found ->
      Ok { default_ie_proxy_config with ie_auto_detect = true }
  | Error code -> Error (classify_winhttp_error code)

type autoproxy_options = {
  options_flags : int;
  options_auto_detect_flags : int;
  options_auto_config_url : string option;
  options_auto_logon_if_challenged : bool;
}

let winhttp_autoproxy_config_url = 0x00000002
let winhttp_autoproxy_auto_detect = 0x00000001
let winhttp_auto_detect_type_dhcp = 0x00000001
let winhttp_auto_detect_type_dns_a = 0x00000002
let winhttp_access_type_no_proxy = 1
let winhttp_access_type_named_proxy = 3

(* PAC URL: auto-logon if challenged; WPAD: DHCP|DNS_A, no
   auto-logon, no config URL. *)
let pac_url_options pac_url =
  {
    options_flags = winhttp_autoproxy_config_url;
    options_auto_detect_flags = 0;
    options_auto_config_url = Some pac_url;
    options_auto_logon_if_challenged = true;
  }

let auto_detect_options =
  {
    options_flags = winhttp_autoproxy_auto_detect;
    options_auto_detect_flags =
      winhttp_auto_detect_type_dhcp lor winhttp_auto_detect_type_dns_a;
    options_auto_config_url = None;
    options_auto_logon_if_challenged = false;
  }

type request_origin = { origin_scheme : string; origin_host : string }

(* proxy_list_decision over the shared parse_proxy_list. *)
let proxy_list_decision proxy_list origin =
  match P.parse_proxy_list proxy_list origin.origin_scheme with
  | P.Pl_direct -> Direct
  | P.Pl_proxy url -> Proxy url
  | P.Pl_unsupported_scheme -> Unavailable H.Unsupported_proxy_scheme
  | P.Pl_unavailable -> Unavailable H.Proxy_resolution_unavailable

(* resolve_with_winhttp_options result mapping: NO_PROXY is
   Direct even with a proxy string present; a non-NAMED access
   type or a missing/empty proxy is unavailable. *)
let winhttp_proxy_info_decision ~access_type ~proxy origin =
  if access_type = winhttp_access_type_no_proxy then Direct
  else if access_type <> winhttp_access_type_named_proxy then
    Unavailable H.Proxy_resolution_unavailable
  else
    match wide_string_option proxy with
    | Some proxy -> proxy_list_decision proxy origin
    | None -> Unavailable H.Proxy_resolution_unavailable

(* proxy_bypass_matches_origin: split on ';', ',' or any
   whitespace, trim, drop empties; "<local>" (case-insensitive)
   matches a dotless host, the rest use no-proxy matching. *)
let is_bypass_separator c =
  c = ';' || c = ',' || c = ' ' || c = '\t' || c = '\n' || c = '\r'
  || c = '\011' || c = '\012'

let proxy_bypass_entries proxy_bypass =
  proxy_bypass
  |> String.map (fun c -> if is_bypass_separator c then ',' else c)
  |> String.split_on_char ','
  |> List.map String.trim
  |> List.filter (fun entry -> entry <> "")

let proxy_bypass_matches_origin proxy_bypass origin =
  let platform_origin : P.request_origin =
    { scheme = origin.origin_scheme; host = origin.origin_host; port = 443 }
  in
  List.exists
    (fun entry ->
      if String.lowercase_ascii entry = "<local>" then
        not (String.contains origin.origin_host '.')
      else P.no_proxy_matches_origin entry platform_origin)
    (proxy_bypass_entries proxy_bypass)

(* windows::resolve ladder: PAC URL, then auto-detect, each
   final only when not Unavailable; then the static proxy
   (bypass can force Direct); auto configuration that produced
   nothing is Unavailable, otherwise Direct.  [winhttp_resolve]
   is WinHttpGetProxyForUrl over the given options. *)
let windows_resolve ~ie_config ~winhttp_resolve request_url origin =
  match ie_config_of_result ie_config with
  | Error failure -> Unavailable failure
  | Ok config ->
      let try_options options =
        match winhttp_resolve request_url options origin with
        | Unavailable _ -> None
        | decision -> Some decision
      in
      let from_pac =
        match config.ie_auto_config_url with
        | Some pac_url -> try_options (pac_url_options pac_url)
        | None -> None
      in
      let from_detect =
        match from_pac with
        | Some _ as decision -> decision
        | None ->
            if config.ie_auto_detect then try_options auto_detect_options
            else None
      in
      (match from_detect with
      | Some decision -> decision
      | None -> (
          match config.ie_static_proxy with
          | Some proxy ->
              if
                match config.ie_proxy_bypass with
                | Some bypass -> proxy_bypass_matches_origin bypass origin
                | None -> false
              then Direct
              else proxy_list_decision proxy origin
          | None ->
              if config.ie_auto_config_url <> None || config.ie_auto_detect
              then Unavailable H.Proxy_resolution_unavailable
              else Direct))

(* wide_null / wide_ptr_to_string: UTF-16 units with a NUL
   terminator; decoding is lossy (unpaired surrogates become
   U+FFFD), matching String::from_utf16_lossy. *)
let wide_null value =
  let units = ref [] in
  let i = ref 0 in
  let n = String.length value in
  while !i < n do
    let byte = Char.code value.[!i] in
    if byte < 0x80 then (
      units := byte :: !units;
      incr i)
    else
      let len =
        if byte >= 0xf0 then 4 else if byte >= 0xe0 then 3 else 2
      in
      let code = ref (byte land (0x7f lsr len)) in
      for k = 1 to len - 1 do
        if !i + k < n then
          code := (!code lsl 6) lor (Char.code value.[!i + k] land 0x3f)
      done;
      i := !i + len;
      if !code >= 0x10000 then (
        let v = !code - 0x10000 in
        units := (0xdc00 + (v land 0x3ff)) :: (0xd800 + (v lsr 10)) :: !units)
      else units := !code :: !units
  done;
  List.rev (0 :: !units)

let utf8_of_codepoint code =
  let buf = Buffer.create 4 in
  if code < 0x80 then Buffer.add_char buf (Char.chr code)
  else if code < 0x800 then (
    Buffer.add_char buf (Char.chr (0xc0 lor (code lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3f))))
  else if code < 0x10000 then (
    Buffer.add_char buf (Char.chr (0xe0 lor (code lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3f))))
  else (
    Buffer.add_char buf (Char.chr (0xf0 lor (code lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 12) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor ((code lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (code land 0x3f))));
  Buffer.contents buf

let wide_units_to_string units =
  let buf = Buffer.create 16 in
  let rec go = function
    | [] -> ()
    | 0 :: _ -> ()
    | high :: low :: rest
      when high >= 0xd800 && high <= 0xdbff && low >= 0xdc00
           && low <= 0xdfff ->
        Buffer.add_string buf
          (utf8_of_codepoint
             (0x10000 + ((high - 0xd800) lsl 10) + (low - 0xdc00)));
        go rest
    | unit :: rest ->
        if unit >= 0xd800 && unit <= 0xdfff then
          Buffer.add_string buf (utf8_of_codepoint 0xfffd)
        else Buffer.add_string buf (utf8_of_codepoint unit);
        go rest
  in
  go units;
  Buffer.contents buf

(* ---------- windows_proxy_auth.rs + pipe.rs ---------- *)

let invalid_windows_proxy_message = "invalid Windows authentication proxy route"

type io_error = { io_kind : string; io_message : string }

let invalid_proxy_error =
  { io_kind = "InvalidInput"; io_message = invalid_windows_proxy_message }

(* parse_proxy_url: http/https only, no userinfo; the host is
   required by the url crate for these schemes. *)
let parse_proxy_url proxy_url =
  match H.parse_url proxy_url with
  | Some url
    when (url.H.scheme = "http" || url.H.scheme = "https")
         && url.H.username = "" && url.H.password = None
         && url.H.host <> None ->
      Ok url
  | _ -> Error invalid_proxy_error

(* can_authenticate_route: https target through a Proxy route
   whose URL parses as an auth proxy. *)
let can_authenticate_route target route_url =
  match (H.parse_url target, route_url) with
  | Some url, Some proxy when url.H.scheme = "https" ->
      Result.is_ok (parse_proxy_url proxy)
  | _ -> false

type windows_proxy_tls = Proxy_tls_default | Proxy_tls_custom of string

(* connect_windows_proxy curl plan: curl dials the loopback
   listener under the real proxy hostname (resolve override
   keeps the HTTP/<host> SPN), CONNECT tunnel, connect-only,
   empty credentials, GSS-Negotiate plus separate NTLM,
   progress tied to cancellation, no-proxy emptied. *)
type curl_auth_plan = {
  plan_proxy_url : string;
  plan_resolve_entry : string;
  plan_no_proxy : string;
  plan_url : string;
  plan_http_proxy_tunnel : bool;
  plan_connect_only : bool;
  plan_proxy_username : string;
  plan_proxy_password : string;
  plan_auth_gssnegotiate : bool;
  plan_auth_ntlm : bool;
  plan_progress_cancellation : bool;
}

let curl_auth_plan ~proxy_host ~local_port ~target_host ~target_port =
  {
    plan_proxy_url = Printf.sprintf "http://%s:%d" proxy_host local_port;
    plan_resolve_entry =
      Printf.sprintf "%s:%d:127.0.0.1" proxy_host local_port;
    plan_no_proxy = "";
    plan_url = Printf.sprintf "http://%s:%d/" target_host target_port;
    plan_http_proxy_tunnel = true;
    plan_connect_only = true;
    plan_proxy_username = "";
    plan_proxy_password = "";
    plan_auth_gssnegotiate = true;
    plan_auth_ntlm = true;
    plan_progress_cancellation = true;
  }

(* CurlSocket::open_socket: bind loopback ephemeral, keep a
   readiness duplicate, publish the local address as the
   expected peer; any failure is None.  progress continues
   only while the cancellation sender is open. *)
type curl_socket_open = {
  socket_readiness_kept : bool;
  socket_expected_peer_port : int;
}

let curl_open_socket ~bind_ok ~clone_ok ~local_port =
  if bind_ok && clone_ok then
    Some
      { socket_readiness_kept = true; socket_expected_peer_port = local_port }
  else None

let curl_progress_continues ~cancellation_closed = not cancellation_closed

(* The accept loop: only the expected peer is served (others
   are skipped, expectation kept); accepting the expected peer
   clears the expectation and shuts down earlier connection
   attempts, since curl has moved to this socket. *)
type auth_accept_state = {
  accept_expected_peer_port : int option;
  accept_live_attempts : int list;
}

let auth_accept state peer_port =
  match state.accept_expected_peer_port with
  | Some expected when expected = peer_port ->
      ( {
          accept_expected_peer_port = None;
          accept_live_attempts = [ peer_port ];
        },
        true )
  | _ -> (state, false)

(* After curl finishes, the authenticated connection is the
   attempt whose peer port equals curl's local port; the
   others end unselected.  No selected attempt is the
   "authenticated proxy connection ended" error. *)
let select_authenticated ~curl_local_port attempts =
  match List.find_opt (fun port -> port = curl_local_port) attempts with
  | Some port -> Ok port
  | None ->
      Error
        {
          io_kind = "Other";
          io_message = "authenticated proxy connection ended";
        }

(* Prefix drain: curl.recv in 8192 chunks; WouldBlock waits
   for readiness and retries; 0 ends; other errors surface.
   A missing readiness socket is its own wording. *)
let prefix_read_chunk_bytes = 8192

type prefix_read =
  | Prefix_bytes of string
  | Prefix_again
  | Prefix_eof
  | Prefix_error of io_error

let drain_prefix ~readiness_present reads =
  if not readiness_present then
    Error
      {
        io_kind = "Other";
        io_message = "curl did not open a proxy connection";
      }
  else
    let rec go acc waits = function
      | [] -> Ok (String.concat "" (List.rev acc), waits)
      | Prefix_bytes chunk :: rest -> go (chunk :: acc) waits rest
      | Prefix_again :: rest -> go acc (waits + 1) rest
      | Prefix_eof :: _ -> Ok (String.concat "" (List.rev acc), waits)
      | Prefix_error error :: _ -> Error error
    in
    go [] 0 reads

let proxy_socket_poisoned_error =
  { io_kind = "Other"; io_message = "proxy socket state is poisoned" }

(* connect_to_proxy: host by kind (IPv6 stringifies without
   brackets), port_or_known_default, TCP_NODELAY always; an
   https proxy wraps TLS with SNI = host, config Default
   (custom-CA roots) or the caller's Custom config. *)
type proxy_connect_plan = {
  connect_host : string;
  connect_port : int;
  connect_nodelay : bool;
  connect_tls_sni : string option;
  connect_tls : windows_proxy_tls option;
}

let connect_to_proxy_plan proxy proxy_tls =
  match (proxy.H.host, P.proxy_connect_port proxy) with
  | Some host, Some port ->
      let host = P.trim_brackets host in
      Ok
        {
          connect_host = host;
          connect_port = port;
          connect_nodelay = true;
          connect_tls_sni =
            (if proxy.H.scheme = "https" then Some host else None);
          connect_tls =
            (if proxy.H.scheme = "https" then Some proxy_tls else None);
        }
  | _ -> Error invalid_proxy_error

(* pipe.rs: TLS choice parses the proxy URL first — a parse
   failure propagates (io::Error::other), an https proxy takes
   the caller's config, http takes Default. *)
let pipe_proxy_tls ~caller_tls proxy_url =
  match H.parse_url proxy_url with
  | None ->
      Error { io_kind = "Other"; io_message = "relative URL without a base" }
  | Some url when url.H.scheme = "https" -> Ok (Proxy_tls_custom caller_tls)
  | Some _ -> Ok Proxy_tls_default

(* connect_with_timeout: Some bounds the whole auth connect;
   expiry is TimedOut with the fixed wording. *)
let connect_with_timeout ~timeout_ms ~elapsed_ms result =
  match timeout_ms with
  | Some timeout when elapsed_ms > timeout ->
      Error
        { io_kind = "TimedOut"; io_message = "proxy authentication timed out" }
  | _ -> result

let next_pipe_id = ref 0

let proxy_pipe_path ~pid =
  let id = !next_pipe_id in
  incr next_pipe_id;
  Printf.sprintf "\\\\.\\pipe\\codex-proxy-auth-%d-%d" pid id

type pipe_listener_options = {
  pipe_first_instance : bool;
  pipe_reject_remote_clients : bool;
  pipe_prepare_next_before_serving : bool;
  pipe_authenticate_before_listen : bool;
  pipe_first_upstream_reused : bool;
}

let pipe_listener_options =
  {
    pipe_first_instance = true;
    pipe_reject_remote_clients = true;
    pipe_prepare_next_before_serving = true;
    pipe_authenticate_before_listen = true;
    pipe_first_upstream_reused = true;
  }

(* Listener loop: each accepted connection prepares the next
   instance before serving (reqwest does not retry
   ERROR_PIPE_BUSY); a failed next-instance creation breaks
   the loop after the current accept; later connections
   re-authenticate, the first reuses the pre-authenticated
   upstream. *)
type pipe_serve_step =
  | Pipe_serve_first_reuse
  | Pipe_serve_reauthenticate
  | Pipe_break_after_accept

let pipe_listener_steps ~accepts ~next_create_ok =
  let rec go index remaining =
    if remaining <= 0 then []
    else if not (next_create_ok index) then [ Pipe_break_after_accept ]
    else
      (if index = 0 then Pipe_serve_first_reuse
       else Pipe_serve_reauthenticate)
      :: go (index + 1) (remaining - 1)
  in
  go 0 accepts

(* ---------- windows_tls.rs ---------- *)

(* build_windows_platform_tls_config: ensure the rustls
   provider first, then the platform verifier; it does not
   load custom CA settings, so a configured bundle keeps the
   caller on the custom-CA path. *)
type windows_tls_plan = {
  tls_ensure_provider_first : bool;
  tls_platform_verifier : bool;
  tls_loads_custom_ca : bool;
}

let build_windows_platform_tls_config () =
  {
    tls_ensure_provider_first = true;
    tls_platform_verifier = true;
    tls_loads_custom_ca = false;
  }

let windows_tls_selection ~custom_ca_file =
  match custom_ca_file with
  | Some path -> `Custom_ca path
  | None -> `Platform_verifier (build_windows_platform_tls_config ())

(* Production agreement spot-checks used by the selftest. *)
let rec production_agrees () =
  classify_winhttp_error 12002 = P.classify_winhttp_error 12002
  && classify_winhttp_error 12170 = P.classify_winhttp_error 12170
  && proxy_bypass_matches_origin "<local>;example.com"
       { origin_scheme = "https"; origin_host = "intranet" }
  && is_allowed_chatgpt_host_agrees ()

and is_allowed_chatgpt_host_agrees () =
  H.is_allowed_chatgpt_host ".chatgpt.com"
  && H.is_allowed_chatgpt_host "foo.chatgpt.com"
  && not (H.is_allowed_chatgpt_host "evilchatgpt.com")
