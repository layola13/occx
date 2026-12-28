(* Completeness deepening round 16: network-proxy upstream
   connector body. Semantic 1:1 transcription against upstream
   52baeae of the bodies earlier rounds only reached through
   plan projections (codex_proxy_upstream_dns_execution) and
   policy summaries (codex_proxy_upstream_policy):
   - network-proxy/src/upstream.rs (383): ToolCallAttribution,
     ProxyConfig::from_env / proxy_for_protocol /
     proxy_for_target, read_proxy_env, proxy_for_connect,
     UpstreamClient constructors / new, Service::serve,
     serve_with_jwt, upstream_proxy_connector,
     build_http_connector, build_unix_connector (macOS);
   - network-proxy/src/tcp_upstream.rs (133):
     TcpUpstreamProxy::from_str / connect;
   - network-proxy/src/system_dns.rs (62): SystemDnsResolver
     ipv4/ipv6/txt lookup, lookup_name cfg arms;
   - network-proxy/src/authorization_path.rs (64):
     is_safe_for_authorization and segment/hex helpers.
   Host effects enter as injected inputs at the upstream call
   boundary: process env, connector serve, JWT install,
   response serve, peer address, upgrade handling, OS resolver,
   clock elapsed. Live listener/TLS/stream execution and the
   macOS unix-socket / Windows lookup-name arms remain
   unverified on this Linux host (platform_verified = false).
   Approximations registered: rama ProxyAddress::try_from and
   Protocol::is_http (taken as http|https), HeaderValue
   validity, RequestContext extraction, and rama connector
   layer construction are modelled by their observable shapes;
   normalize_host / numeric_host_address / IP classification
   reused copy-style from existing occx modules. ococ overlap
   registered only: no ococ network proxy. *)

let platform_verified = false
module Dm = Codex_domain_matcher
module Sdp = Codex_seccomp_domain_policy

let tool_call_header = "x-openai-internal-tool-call-id"
let tcp_upstream_timeout_secs = 10

(* ---- small string helpers ---- *)
let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_char s c = String.contains s c
let trim = String.trim
let lower = String.lowercase_ascii

let split_once s sep =
  match String.index_opt s sep with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )

let find_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  if m = 0 then Some 0 else go 0

(* ---- rama address shapes ---- *)
type protocol = Http | Https | Other_protocol of string

let protocol_name = function
  | Http -> "http"
  | Https -> "https"
  | Other_protocol p -> p

let protocol_is_http = function Http | Https -> true | Other_protocol _ -> false
let protocol_is_secure = function Https -> true | _ -> false

type host_with_port = { host : string; port : int }
(* host is the rama Host rendering: domain, IPv4, or [IPv6]. *)

let host_with_port_to_string h =
  if contains_char h.host ':' && not (starts_with ~prefix:"[" h.host) then
    Printf.sprintf "[%s]:%d" h.host h.port
  else Printf.sprintf "%s:%d" h.host h.port

type proxy_address = {
  protocol : protocol option;
  address : host_with_port;
  credential : string option;
}

let proxy_address_to_string p =
  let scheme =
    match p.protocol with
    | Some proto -> protocol_name proto ^ "://"
    | None -> ""
  in
  let cred =
    match p.credential with Some c -> c ^ "@" | None -> ""
  in
  scheme ^ cred ^ host_with_port_to_string p.address

(* ProxyAddress::try_from: [scheme://][credential@]host[:port]
   [/path]. Default port follows the scheme (http 80, https
   443, socks5 1080); a bare address has no protocol. *)
let parse_proxy_address value =
  let value = trim value in
  if value = "" then Error "empty proxy address"
  else
    let protocol, rest =
      match find_sub value "://" with
      | Some i ->
          let scheme = lower (String.sub value 0 i) in
          let proto =
            match scheme with
            | "http" -> Http
            | "https" -> Https
            | other -> Other_protocol other
          in
          ( Some proto,
            String.sub value (i + 3) (String.length value - i - 3) )
      | None -> (None, value)
    in
    let authority =
      match String.index_opt rest '/' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    if authority = "" then Error "proxy address has no host"
    else
      let credential, hostport =
        match String.rindex_opt authority '@' with
        | Some i ->
            ( Some (String.sub authority 0 i),
              String.sub authority (i + 1)
                (String.length authority - i - 1) )
        | None -> (None, authority)
      in
      let default_port =
        match protocol with
        | Some Https -> 443
        | Some (Other_protocol "socks5") -> 1080
        | _ -> 80
      in
      let host_port =
        if starts_with ~prefix:"[" hostport then
          match String.index_opt hostport ']' with
          | None -> Error "invalid proxy address"
          | Some j ->
              let host = String.sub hostport 0 (j + 1) in
              let rest =
                String.sub hostport (j + 1)
                  (String.length hostport - j - 1)
              in
              if rest = "" then Ok (host, default_port)
              else if starts_with ~prefix:":" rest then
                match
                  int_of_string_opt
                    (String.sub rest 1 (String.length rest - 1))
                with
                | Some p when p >= 0 && p <= 65535 -> Ok (host, p)
                | _ -> Error "invalid proxy port"
              else Error "invalid proxy address"
        else
          match split_once hostport ':' with
          | None -> Ok (hostport, default_port)
          | Some (host, port_s) -> (
              if contains_char port_s ':' then
                (* unbracketed IPv6 without port *)
                Ok (hostport, default_port)
              else
                match int_of_string_opt port_s with
                | Some p when p >= 0 && p <= 65535 -> Ok (host, p)
                | _ -> Error "invalid proxy port")
      in
      match host_port with
      | Error e -> Error e
      | Ok (host, port) ->
          if host = "" then Error "proxy address has no host"
          else Ok { protocol; address = { host; port }; credential }

(* HeaderValue::from_str validity: visible ASCII / obs-text,
   no CR/LF/NUL. *)
let header_value_valid v =
  String.for_all
    (fun c ->
      let n = Char.code c in
      n = 9 || (n >= 32 && n <> 127))
    v

(* ---- ToolCallAttribution ---- *)
type tool_call_attribution = {
  endpoint : proxy_address;
  call_id : string;
}

let call_id_for attribution proxy =
  let proto p = Option.value p.protocol ~default:Http in
  if
    attribution.endpoint.address = proxy.address
    && proto attribution.endpoint = proto proxy
  then Some attribution.call_id
  else None

(* ---- ProxyConfig ---- *)
type proxy_config = {
  http : proxy_address option;
  https : proxy_address option;
  all : proxy_address option;
  proxy_private_ips_via_upstream : bool;
  attribution : tool_call_attribution option;
}

let default_proxy_config =
  { http = None; https = None; all = None;
    proxy_private_ips_via_upstream = false; attribution = None }

(* read_proxy_env: first key whose trimmed value parses to an
   http(-family) proxy wins; empty / invalid / non-http values
   warn (collected) and fall through to the next key. *)
let read_proxy_env ~env keys =
  let warnings = ref [] in
  let rec go = function
    | [] -> (None, List.rev !warnings)
    | key :: rest -> (
        match List.assoc_opt key env with
        | None -> go rest
        | Some raw ->
            let value = trim raw in
            if value = "" then go rest
            else
              match parse_proxy_address value with
              | Ok proxy ->
                  if
                    Option.map protocol_is_http proxy.protocol
                    |> Option.value ~default:true
                  then (Some proxy, List.rev !warnings)
                  else begin
                    warnings :=
                      Printf.sprintf
                        "ignoring %s: non-http proxy protocol" key
                      :: !warnings;
                    go rest
                  end
              | Error err ->
                  warnings :=
                    Printf.sprintf
                      "ignoring %s: invalid proxy address (%s)" key
                      err
                    :: !warnings;
                  go rest)
  in
  go keys

let proxy_config_from_env ~env ~proxy_private_ips_via_upstream
    ~tool_call_id =
  let http, w1 = read_proxy_env ~env [ "HTTP_PROXY"; "http_proxy" ] in
  let https, w2 =
    read_proxy_env ~env [ "HTTPS_PROXY"; "https_proxy" ]
  in
  let all, w3 = read_proxy_env ~env [ "ALL_PROXY"; "all_proxy" ] in
  let attribution, w4 =
    match tool_call_id with
    | None -> (None, [])
    | Some id -> (
        let endpoint, w =
          read_proxy_env ~env [ "CODEX_TOOL_CALL_ATTRIBUTION_PROXY" ]
        in
        match endpoint with
        | Some endpoint when header_value_valid id ->
            (Some { endpoint; call_id = id }, w)
        | _ -> (None, w))
  in
  ( { http; https; all; proxy_private_ips_via_upstream; attribution },
    w1 @ w2 @ w3 @ w4 )

let proxy_for_protocol config ~is_secure =
  if is_secure then
    match config.https with
    | Some _ as p -> p
    | None -> (
        match config.http with
        | Some _ as p -> p
        | None -> config.all)
  else
    match config.http with Some _ as p -> p | None -> config.all

(* IPv6 literal to 8 segments (:: compression, v4 tail). *)
let parse_ipv6_segments h =
  let h =
    match Dm.unscoped_ip_literal h with Some ip -> ip | None -> h
  in
  let seg s =
    if s = "" then None
    else
      match int_of_string_opt ("0x" ^ s) with
      | Some v when v >= 0 && v <= 0xffff -> Some v
      | _ -> None
  in
  let parse_side s =
    if s = "" then Some []
    else
      let parts = String.split_on_char ':' s in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] when contains_char last '.' -> (
            match Dm.parse_ipv4 last with
            | Some (a, b, c, d) ->
                Some (List.rev acc @ [ (a lsl 8) lor b; (c lsl 8) lor d ])
            | None -> None)
        | p :: rest -> (
            match seg p with
            | Some v -> go (v :: acc) rest
            | None -> None)
      in
      go [] parts
  in
  match find_sub h "::" with
  | Some i -> (
      let left = String.sub h 0 i in
      let right = String.sub h (i + 2) (String.length h - i - 2) in
      match (parse_side left, parse_side right) with
      | Some l, Some r ->
          let missing = 8 - List.length l - List.length r in
          if missing < 1 then None
          else Some (l @ List.init missing (fun _ -> 0) @ r)
      | _ -> None)
  | None -> (
      match parse_side h with
      | Some segs when List.length segs = 8 -> Some segs
      | _ -> None)

(* is_non_public_target over a rama Host rendering. *)
let host_ip host =
  let h = Dm.normalize_host host in
  match Sdp.numeric_host_address h with
  | Some ip -> Some ip
  | None ->
      if contains_char h ':' then
        match parse_ipv6_segments h with
        | Some segs -> Some (Sdp.Ipv6 segs)
        | None -> None
      else None

let is_non_public_target_host host =
  let h = Dm.normalize_host host in
  if h = "localhost" || ends_with ~suffix:".localhost" h then true
  else
    match host_ip host with
    | Some ip -> Sdp.is_non_public_ip ip
    | None -> false

let proxy_for_target config target ~is_secure =
  let proxy_private_ip =
    config.proxy_private_ips_via_upstream
    &&
    match host_ip target.host with
    | Some ip -> Sdp.is_private_network_ip ip
    | None -> false
  in
  if is_non_public_target_host target.host && not proxy_private_ip
  then None
  else proxy_for_protocol config ~is_secure

let proxy_for_connect ~env ~proxy_private_ips_via_upstream
    ~tool_call_id target =
  let config, warnings =
    proxy_config_from_env ~env ~proxy_private_ips_via_upstream
      ~tool_call_id
  in
  let proxy = proxy_for_target config target ~is_secure:true in
  let call_id =
    match (config.attribution, proxy) with
    | Some attribution, Some proxy -> call_id_for attribution proxy
    | _ -> None
  in
  (proxy, call_id, warnings)

(* ---- UpstreamClient construction ---- *)
type tls_root_store = Client_root_certs | Provided_root_store of string

type connector_kind =
  | Http_connector of {
      attribution : tool_call_attribution option;
      tls_root_store : tls_root_store;
      (* layer order, outermost first *)
      layers : string list;
    }
  | Unix_connector of { path : string }
(* macOS only upstream; modelled, not executed here *)

type upstream_client = {
  connector : connector_kind;
  proxy_config : proxy_config;
}

(* build_http_connector layer stack: HttpConnector(
     RequestVersionAdapter(default HTTP/1.1, TlsConnectorLayer
     ::auto(alpn http-auto, ALL_VERSIONS, no client auth,
     proxy service_fn(upstream_proxy_connector)))).
   ensure_rustls_crypto_provider runs first. *)
let build_http_connector ~tls_root_store ~attribution =
  Http_connector
    { attribution; tls_root_store;
      layers =
        [ "ensure_rustls_crypto_provider"; "HttpConnector";
          "RequestVersionAdapter(default=HTTP/1.1)";
          "TlsConnectorLayer::auto(alpn=http-auto,versions=ALL,no-client-auth)";
          "proxy service_fn(upstream_proxy_connector)" ] }

let upstream_client_new ~proxy_config ~tls_root_store =
  { connector =
      build_http_connector ~tls_root_store
        ~attribution:proxy_config.attribution;
    proxy_config }

let upstream_client_direct () =
  upstream_client_new ~proxy_config:default_proxy_config
    ~tls_root_store:Client_root_certs

let upstream_client_from_env_proxy ~env
    ~proxy_private_ips_via_upstream ~tool_call_id =
  let config, warnings =
    proxy_config_from_env ~env ~proxy_private_ips_via_upstream
      ~tool_call_id
  in
  ( upstream_client_new ~proxy_config:config
      ~tls_root_store:Client_root_certs,
    warnings )

let upstream_client_direct_with_tls_root_store store =
  upstream_client_new ~proxy_config:default_proxy_config
    ~tls_root_store:(Provided_root_store store)

let upstream_client_from_env_proxy_with_tls_root_store ~env
    ~proxy_private_ips_via_upstream ~tool_call_id store =
  let config, warnings =
    proxy_config_from_env ~env ~proxy_private_ips_via_upstream
      ~tool_call_id
  in
  ( upstream_client_new ~proxy_config:config
      ~tls_root_store:(Provided_root_store store),
    warnings )

(* macOS arm, platform_verified = false *)
let build_unix_connector path = Unix_connector { path }

let upstream_client_unix_socket path =
  { connector = build_unix_connector path;
    proxy_config = default_proxy_config }

(* upstream_proxy_connector: optional HttpProxyConnector over
   the target-checked transport; custom header only when a
   connect call id is present (rama sends it on CONNECT). *)
type proxy_connector = {
  optional : bool;
  custom_header : (string * string) option;
}

let upstream_proxy_connector connect_call_id =
  { optional = true;
    custom_header =
      Option.map (fun id -> (tool_call_header, id)) connect_call_id }

(* ---- serve / serve_with_jwt ---- *)
type request = {
  method_ : string;
  uri : string;
  headers : (string * string) list;
  extensions_proxy : proxy_address option;
  extensions : string list;
}

type request_context = {
  ctx_target : host_with_port;
  ctx_protocol : protocol;
}

type serve_ops = {
  request_context_of : request -> request_context option;
  (* connector.serve: established connection extensions or error *)
  connect : request -> (string list, string) result;
  (* PendingJwt::install: Ok, or denied response status/body *)
  jwt_install : request -> (unit, int * string) result;
  serve_response : request -> (int * string, string) result;
  elapsed_ms : unit -> int;
}

type serve_outcome =
  | Served of int * string
  | Jwt_denied of int * string
  | Connect_failed of string (* OpaqueError, no context *)
  | Response_failed of string (* context "HTTP upstream request failed" *)

let remove_header headers name =
  List.filter
    (fun (k, _) -> lower k <> lower name)
    headers

let insert_header headers name value =
  (name, value) :: remove_header headers name

let serve_with_jwt client ops req ~has_jwt =
  let logs = ref [] in
  let log s = logs := s :: !logs in
  let context = ops.request_context_of req in
  let authority =
    match context with
    | Some ctx -> host_with_port_to_string ctx.ctx_target
    | None -> "<unknown>"
  in
  let proxy =
    match context with
    | None -> proxy_for_protocol client.proxy_config ~is_secure:false
    | Some ctx ->
        proxy_for_target client.proxy_config ctx.ctx_target
          ~is_secure:(protocol_is_secure ctx.ctx_protocol)
  in
  (match proxy with
   | Some p ->
       log
         (Printf.sprintf
            "HTTP upstream route selected (target=%s, \
             route=upstream_proxy, proxy=%s)"
            authority
            (host_with_port_to_string p.address))
   | None ->
       log
         (Printf.sprintf
            "HTTP upstream route selected (target=%s, route=direct)"
            authority));
  let req = { req with headers = remove_header req.headers tool_call_header } in
  let req =
    match proxy with
    | None -> req
    | Some proxy ->
        let req =
          if
            Option.map (fun c -> c.ctx_protocol) context = Some Http
          then
            match client.proxy_config.attribution with
            | Some attribution -> (
                match call_id_for attribution proxy with
                | Some id ->
                    { req with
                      headers =
                        insert_header req.headers tool_call_header id }
                | None -> req)
            | None -> req
          else req
        in
        { req with extensions_proxy = Some proxy }
  in
  match ops.connect req with
  | Error err ->
      log
        (Printf.sprintf
           "HTTP upstream connection failed (target=%s, elapsed_ms=%d)"
           authority (ops.elapsed_ms ()));
      (Connect_failed err, req, List.rev !logs)
  | Ok conn_extensions ->
      log
        (Printf.sprintf
           "HTTP upstream connection established (target=%s, \
            elapsed_ms=%d)"
           authority (ops.elapsed_ms ()));
      let req =
        { req with extensions = req.extensions @ conn_extensions }
      in
      let jwt_result =
        if has_jwt then ops.jwt_install req else Ok ()
      in
      (match jwt_result with
       | Error (st, body) -> (Jwt_denied (st, body), req, List.rev !logs)
       | Ok () -> (
           match ops.serve_response req with
           | Ok (st, body) ->
               log
                 (Printf.sprintf
                    "HTTP upstream response headers received \
                     (target=%s, elapsed_ms=%d)"
                    authority (ops.elapsed_ms ()));
               (Served (st, body), req, List.rev !logs)
           | Error err ->
               log
                 (Printf.sprintf
                    "HTTP upstream response headers failed \
                     (target=%s, elapsed_ms=%d)"
                    authority (ops.elapsed_ms ()));
               ( Response_failed
                   (err ^ ": HTTP upstream request failed"),
                 req, List.rev !logs )))

let serve client ops req = serve_with_jwt client ops req ~has_jwt:false

(* ---- tcp_upstream.rs ---- *)
type tcp_upstream_proxy = { endpoint : host_with_port }

(* HostWithPort parse: host:port, [v6]:port; port required.
   Rama rejects surrounding whitespace, userinfo and junk
   hosts, and its u16 port admits decimal digits only -- the
   earlier copy trimmed, let int_of_string read hex/signed/
   underscored ports, and admitted "[]:80" / "[name]:80" /
   "user@host:80" spellings as the trusted next hop. *)
let parse_decimal_port port_s =
  let n = String.length port_s in
  if n = 0 then None
  else
    let rec go i acc =
      if i >= n then Some acc
      else if port_s.[i] >= '0' && port_s.[i] <= '9' then
        let acc = (acc * 10) + (Char.code port_s.[i] - 48) in
        if acc > 65535 then None else go (i + 1) acc
      else None
    in
    go 0 0

let host_spelling_admissible host =
  host <> ""
  &&
  let rec go i =
    i >= String.length host
    || (let c = host.[i] in
        c > ' ' && c < '\127'
        && not (contains_char "@/?#[]\\" c)
        && go (i + 1))
  in
  go 0

let parse_host_with_port raw =
  if starts_with ~prefix:"[" raw then
    match String.index_opt raw ']' with
    | Some j when j + 1 < String.length raw && raw.[j + 1] = ':' -> (
        let host = String.sub raw 1 (j - 1) in
        let port_s =
          String.sub raw (j + 2) (String.length raw - j - 2)
        in
        match
          (Sdp.numeric_host_address host, parse_decimal_port port_s)
        with
        | Some (Sdp.Ipv6 _), Some p -> Ok { host; port = p }
        | Some (Sdp.Ipv6 _), None -> Error "invalid port"
        | _ -> Error "invalid host with port")
    | _ -> Error "invalid host with port"
  else
    match String.rindex_opt raw ':' with
    | None -> Error "missing port"
    | Some i -> (
        let host = String.sub raw 0 i in
        let port_s =
          String.sub raw (i + 1) (String.length raw - i - 1)
        in
        if not (host_spelling_admissible host)
           || contains_char host ':'
        then Error "invalid host with port"
        else
          match parse_decimal_port port_s with
          | Some p -> Ok { host; port = p }
          | None -> Error "invalid port")

let tcp_upstream_proxy_of_string raw =
  match parse_host_with_port raw with
  | Error e -> Error e
  | Ok endpoint ->
      if endpoint.port = 0 then
        Error "TCP upstream proxy port must be nonzero"
      else Ok { endpoint }

type tcp_connect_ops = {
  allow_upstream_proxy : (bool, string) result;
  resolved_target_blocked : string -> Sdp.ip_addr -> (bool, string) result;
  permits_remote_tcp_dns : (bool, string) result;
  proxy_private_ips_via_upstream : bool;
  (* connector + response + upgrade, inside the 10s timeout;
     receives the CONNECT request shape *)
  dial_connect :
    request -> (int * string option * string, string) result;
  (* (status, peer ip rendering, buffered stream tag) *)
}

let ip_to_string = function
  | Sdp.Ipv4 (a, b, c, d) -> Printf.sprintf "%d.%d.%d.%d" a b c d
  | Sdp.Ipv6 segs ->
      String.concat ":" (List.map (Printf.sprintf "%x") segs)

let tcp_upstream_connect proxy ops target =
  match ops.allow_upstream_proxy with
  | Error e -> Error e
  | Ok false ->
      Error "upstream proxies are disabled by network policy"
  | Ok true -> (
      let host = Dm.normalize_host target.host in
      let target_ip = Sdp.numeric_host_address host in
      let same_port = target.port = proxy.endpoint.port in
      if
        same_port
        && host = Dm.normalize_host proxy.endpoint.host
      then Error "cannot tunnel back into the TCP upstream proxy"
      else
        let authority =
          match target_ip with
          | Some ip -> (
              match ops.resolved_target_blocked host ip with
              | Error e -> Error e
              | Ok blocked ->
                  if
                    blocked
                    || (Sdp.is_non_public_ip ip
                       && not
                            (ops.proxy_private_ips_via_upstream
                            && Sdp.is_private_network_ip ip))
                  then
                    Error
                      "IP destination cannot use the TCP upstream \
                       proxy"
                  else
                    Ok
                      (host_with_port_to_string
                         { host = ip_to_string ip; port = target.port }))
          | None ->
              if
                host = "localhost"
                || ends_with ~suffix:".localhost" host
              then
                Error "destination requires local address enforcement"
              else
                match ops.permits_remote_tcp_dns with
                | Error e -> Error e
                | Ok false ->
                    Error
                      "destination requires local address enforcement"
                | Ok true -> Ok (host_with_port_to_string target)
        in
        match authority with
        | Error e -> Error e
        | Ok authority -> (
            let request =
              { method_ = "CONNECT"; uri = authority;
                headers = [ ("host", authority) ];
                extensions_proxy =
                  Some
                    { protocol = Some Http;
                      address = proxy.endpoint; credential = None };
                extensions = [] }
            in
            match ops.dial_connect request with
            | Error e -> Error e
            | Ok (status, peer_ip, stream) ->
                (* peer-IP loopback-into-proxy check precedes the
                   response status check upstream *)
                (* ip.to_canonical() == peer.ip().to_canonical():
                   v4-mapped spellings collapse to the v4 peer;
                   a string compare let ::ffff:127.0.0.1 tunnel
                   back into a 127.0.0.1 proxy peer. *)
                let to_canonical = function
                  | Sdp.Ipv6 [ 0; 0; 0; 0; 0; 0xFFFF; hi; lo ] ->
                      Sdp.Ipv4
                        (hi lsr 8, hi land 0xFF, lo lsr 8,
                         lo land 0xFF)
                  | ip -> ip
                in
                let peer_blocked =
                  if same_port then
                    match (target_ip, peer_ip) with
                    | Some ip, Some peer -> (
                        match Sdp.numeric_host_address peer with
                        | Some peer_ip ->
                            to_canonical ip = to_canonical peer_ip
                        | None -> false)
                    | Some _, None -> true (* missing peer address *)
                    | None, _ -> false
                  else false
                in
                if peer_blocked then
                  if peer_ip = None && target_ip <> None then
                    Error "missing TCP upstream peer address"
                  else
                    Error
                      "cannot tunnel back into the TCP upstream proxy"
                else if status < 200 || status >= 300 then
                  Error
                    (Printf.sprintf
                       "TCP upstream refused CONNECT (%d)" status)
                else Ok stream))

(* ---- system_dns.rs ---- *)
type dns_platform = Windows_dns | Macos_dns | Other_dns

let lookup_name platform domain =
  match platform with
  | Windows_dns ->
      (* absolute name: strip trailing dots, add one *)
      let rec strip s =
        if ends_with ~suffix:"." s then
          strip (String.sub s 0 (String.length s - 1))
        else s
      in
      strip domain ^ "."
  | Macos_dns | Other_dns -> domain

let system_dns_ipv4_lookup ~lookup platform domain =
  match lookup (lookup_name platform domain) with
  | Error e -> Error e
  | Ok addrs ->
      Ok
        (List.filter_map
           (function Sdp.Ipv4 _ as ip -> Some ip | Sdp.Ipv6 _ -> None)
           addrs)

let system_dns_ipv6_lookup ~lookup platform domain =
  match lookup (lookup_name platform domain) with
  | Error e -> Error e
  | Ok addrs ->
      Ok
        (List.filter_map
           (function Sdp.Ipv6 _ as ip -> Some ip | Sdp.Ipv4 _ -> None)
           addrs)

let system_dns_txt_lookup _domain =
  Error
    ( "Unsupported",
      "the system address resolver does not support TXT lookups" )

(* ---- authorization_path.rs ---- *)
let decode_hex_digit c =
  match c with
  | '0' .. '9' -> Some (Char.code c - Char.code '0')
  | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
  | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
  | _ -> None

let is_safe_segment_for_authorization segment =
  let n = String.length segment in
  let rec go i decoded_dots has_non_dot =
    if i >= n then has_non_dot || not (decoded_dots = 1 || decoded_dots = 2)
    else
      match segment.[i] with
      | '.' -> go (i + 1) (decoded_dots + 1) has_non_dot
      | '\\' | ';' -> false
      | '%' -> (
          let hex_at j =
            if j < n then decode_hex_digit segment.[j] else None
          in
          match (hex_at (i + 1), hex_at (i + 2)) with
          | Some hi, Some lo ->
              let decoded = Char.chr ((hi lsl 4) lor lo) in
              (match decoded with
               | '%' | '/' | '\\' | ';' -> false
               | '.' -> go (i + 3) (decoded_dots + 1) has_non_dot
               | _ -> go (i + 3) decoded_dots true)
          | _ -> false)
      | _ -> go (i + 1) decoded_dots true
  in
  go 0 0 false

let is_safe_for_authorization path =
  List.for_all is_safe_segment_for_authorization
    (String.split_on_char '/' path)

let deepened_bodies =
  [ "upstream::call_id_for"; "upstream::ProxyConfig::from_env";
    "upstream::proxy_for_protocol"; "upstream::proxy_for_target";
    "upstream::read_proxy_env"; "upstream::proxy_for_connect";
    "upstream::UpstreamClient::direct";
    "upstream::UpstreamClient::from_env_proxy";
    "upstream::UpstreamClient::direct_with_tls_root_store";
    "upstream::UpstreamClient::from_env_proxy_with_tls_root_store";
    "upstream::UpstreamClient::unix_socket";
    "upstream::UpstreamClient::new"; "upstream::Service::serve";
    "upstream::serve_with_jwt";
    "upstream::upstream_proxy_connector";
    "upstream::build_http_connector";
    "upstream::build_unix_connector";
    "tcp_upstream::TcpUpstreamProxy::from_str";
    "tcp_upstream::TcpUpstreamProxy::connect";
    "system_dns::ipv4_lookup"; "system_dns::ipv6_lookup";
    "system_dns::txt_lookup"; "system_dns::lookup_name";
    "authorization_path::is_safe_for_authorization";
    "authorization_path::is_safe_segment_for_authorization";
    "authorization_path::decode_hex_digit" ]

let deepened_count = List.length deepened_bodies
