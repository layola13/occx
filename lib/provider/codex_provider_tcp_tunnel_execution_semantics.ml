(* Completeness deepening round 50 (2026-12-25): tcp-tunnel
   SSH gateway tunnel execution本体, semantic 1:1 at
   52baeae.  Transcribes tcp-tunnel/src whole — lib.rs
   (clap Args relations, SetupError + connect_rejection
   intermediary-block ladder, ProxyTarget::parse origin
   trust ladder and CONNECT request with sensitive bearer
   insert, native-roots TLS config, HTTP/3 peer loop with
   5s attempts and field-section cap, H3 response check and
   bridge half-close select), transport.rs (mode enum,
   QUIC config: early data off, h3 ALPN, segmentation
   offload off on Linux, idle 30s keep-alive 10s; open:
   10s bound, system proxy skips QUIC and the head start,
   WebSocket mode dials directly, QUIC 250ms head start,
   request polled only after TLS verification, admission
   race biased, ConnectBlocked WebSocket retry owned by
   the TCP HTTP/2 attempt in Auto, complete_or_try_other
   finality table, ALPN ready ladder, per-kind admit/relay
   with transport-closed races), tcp.rs (system proxy
   matcher, ALPN by mode, address race through TLS +
   readiness with InvalidCertificate outranking generic
   failure, gateway URI IPv6 bracketing, through-proxy
   scheme/ALPN-clear/basic-auth/target-TLS), http2.rs
   (handshake caps, SETTINGS-admits-stream gate before
   credentials, admit reset on rejection, bridge capacity
   split and half-close), websocket.rs (native OAuth gate,
   upgrade URL/headers/subprotocol/caps, binary-message
   relay with empty-message half-close, duplicate-EOF and
   data-after-EOF errors, ping/pong servicing, close
   finality), ssh.rs (public gateway trust list, legacy vs
   native destination, environment-id charset, oauth
   bearer charset, one-use private token file order,
   stdin detached reader, safe error surface).  Socket/
   TLS/QUIC primitives are host callbacks with the same
   ordering.  Overlap registered only: shaping from
   Codex_cloud_wire_tcp_tunnel; nothing replaced.  ococ
   overlap unchanged. *)

module T = Codex_cloud_wire_tcp_tunnel

let registry =
  [
    "lib args proxy url default public gateway";
    "lib args environment required unless target conflicts";
    "lib args port nonzero requires environment";
    "lib args target requires token file conflicts environment";
    "lib args transport value enum default auto";
    "lib proxy connect timeout ten seconds";
    "lib max field section sixty four kib";
    "lib max token bytes sixty four kib";
    "setup error display timeout rejected upgrade";
    "connect rejection 405 501 blocked";
    "connect rejection 403 zscaler server blocked";
    "connect rejection ordinary 403 admission rejected";
    "proxy target request connect authority bearer insert";
    "proxy target parse https scheme gate";
    "proxy target parse origin shape no userinfo query fragment";
    "proxy target parse trusted origin list";
    "proxy target parse host domain ipv4 ipv6";
    "proxy target parse target credentials at rejected";
    "proxy target parse authority invalid wording";
    "proxy target parse nonzero port required";
    "proxy target port known default 443";
    "tls config native parsable roots empty fatal";
    "tls config ring safe versions no client auth";
    "h3 connect peers in order five second attempts";
    "h3 connect bind family unspecified address";
    "h3 connect field section cap sender";
    "h3 connect all peers fail wording";
    "h3 response success else connect rejection";
    "h3 bridge upload finish on eof";
    "h3 bridge download drain flush shutdown";
    "h3 bridge upload first waits download first done";
    "transport mode auto connect websocket";
    "transport quic head start 250ms";
    "transport config early data off alpn h3";
    "transport config segmentation offload not linux";
    "transport config idle thirty keep alive ten";
    "transport open whole setup ten second timeout";
    "transport open system proxy skips quic head start";
    "transport open websocket mode direct dial admit";
    "transport open request after tls verification";
    "transport admit blocked retry tcp http2 auto only";
    "transport finish setup first error admits other";
    "transport finish setup admissions race biased";
    "transport complete rejected upgrade final";
    "transport complete blocked final unless auto";
    "transport complete timeout never falls through";
    "transport complete transport error tries other";
    "connection ready h2 handshake";
    "connection ready http11 none websocket unless connect";
    "connection ready other alpn unsupported wording";
    "connection admit websocket native gate";
    "connection admit h3 send check idle race";
    "connection admit h2 admit connection race";
    "tunnel relay websocket dispatch";
    "tunnel relay h3 idle first awaits forward";
    "tunnel relay h2 bridge then connection awaited";
    "tcp system proxy matcher gateway uri";
    "tcp alpn by mode auto connect websocket";
    "tcp connect through proxy ready";
    "tcp addresses race tls readiness first wins";
    "tcp addresses nodelay set";
    "tcp addresses invalid certificate outranks generic";
    "tcp gateway uri ipv6 bracketed";
    "tcp through proxy scheme http https only";
    "tcp through proxy alpn cleared http1 basic auth";
    "tcp through proxy target tls server name";
    "http2 handshake alpn h2 required wording";
    "http2 handshake caps push off streams zero";
    "http2 handshake settings admits stream gate";
    "http2 handshake closed during setup wording";
    "http2 admit ready send response stream error";
    "http2 admit rejection cancel reset";
    "http2 bridge reserve capacity split granted";
    "http2 bridge eof empty data end stream";
    "http2 bridge download write flush release capacity";
    "http2 bridge half close select order";
    "http2 stream error hides goaway debug";
    "websocket protocol portals tcp v1 chunk caps";
    "websocket native oauth header exact";
    "websocket admit authority upgrade url headers carry";
    "websocket admit subprotocol insert caps";
    "websocket admit http rejection status kept";
    "websocket admit other handshake failure wording";
    "websocket relay upload binary empty eof";
    "websocket relay download empty shutdown writer";
    "websocket relay duplicate eof data after eof errors";
    "websocket relay ping pong serviced close kept";
    "websocket relay close normal after eof clean";
    "websocket relay text frame other close unexpected";
    "websocket relay stream end without eof error";
    "websocket relay download first upload eof error";
    "websocket relay flush close reply at end";
    "ssh public gateway only trusted origin";
    "ssh legacy target ipv4 nonzero token file";
    "ssh legacy no headers transport connect forced";
    "ssh legacy websocket refused native oauth wording";
    "ssh environment id length charset";
    "ssh native authority gateway host port default 443";
    "ssh native headers auth mode environment port 22";
    "ssh oauth bearer padding charset length sensitive";
    "ssh token file open metadata private remove read";
    "ssh token file errors missing open remove wording";
    "ssh run destination before token poll";
    "ssh stdin detached thread buffer interrupted retry";
    "ssh peer eof surfaces stdin open duplex";
    "ssh safe error status only blocked collapses";
  ]

let registry_count = List.length registry

(* ---------- shared helpers ---------- *)

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_at s =
  let rec go i =
    i < String.length s && (s.[i] = '@' || go (i + 1))
  in
  go 0

(* HeaderMap::insert position semantics (see statsig round):
   replace first in place, drop duplicates, append if absent. *)
let header_insert headers name value =
  let lower = String.lowercase_ascii in
  let rec go replaced acc = function
    | [] -> List.rev (if replaced then acc else (name, value) :: acc)
    | (n, v) :: rest ->
        if lower n = lower name then
          if replaced then go true acc rest
          else go true ((name, value) :: acc) rest
        else go replaced ((n, v) :: acc) rest
  in
  go false [] headers

(* ---------- lib.rs: Args / SetupError / ProxyTarget ---------- *)

type mode = Auto | Connect | Websocket

let mode_name = function
  | Auto -> "auto"
  | Connect -> "connect"
  | Websocket -> "websocket"

type args = {
  proxy_url : string;
  environment_id : string option;
  port : int option;
  target : (string * int * bool) option; (* host, port, is_ipv4 *)
  token_file : string option;
  transport : mode;
}

let public_gateway = "https://codex-portals.api.openai.com"
let gateway_origins = [ public_gateway ]
let proxy_connect_timeout_s = 10
let max_field_section_size = 64 * 1024
let max_token_bytes = 64 * 1024
let quic_head_start_ms = 250

(* clap relations; NonZeroU16 rejects 0/>65535 at parse time
   regardless of the requires relation. *)
let args_validate a =
  let errors = ref [] in
  let add e = errors := e :: !errors in
  (match (a.environment_id, a.target) with
   | None, None -> add "environment_id required unless target present"
   | Some _, Some _ -> add "environment_id conflicts with target"
   | _ -> ());
  (match a.port with
   | Some p when p < 1 || p > 65_535 -> add "port must be NonZeroU16"
   | Some _ when a.environment_id = None ->
       add "port requires environment_id"
   | _ -> ());
  (match (a.target, a.token_file) with
   | Some _, None -> add "target requires token_file"
   | _ -> ());
  List.rev !errors

type setup_error =
  | Timeout
  | Rejected of int
  | Connect_blocked of int
  | Upgrade_rejected of int

let setup_error_display = function
  | Timeout -> "SSH tunnel setup timed out"
  | Upgrade_rejected status ->
      Printf.sprintf "WebSocket upgrade rejected with status %d" status
  | Rejected status | Connect_blocked status ->
      Printf.sprintf "CONNECT rejected with status %d" status

let connect_rejection ~status ~server_header =
  if
    status = 405 || status = 501
    || (status = 403
       && match server_header with
          | Some server -> starts_with server "Zscaler/"
          | None -> false)
  then Connect_blocked status
  else Rejected status

let is_success status = status >= 200 && status <= 299

(* Authority parse: host[:port], bracketed IPv6 host kept,
   host lowercased by the http crate, port digits only. *)
let parse_authority target =
  let parse_port s =
    if
      s <> ""
      && (let rec digits i =
            i >= String.length s
            || (s.[i] >= '0' && s.[i] <= '9' && digits (i + 1))
          in
          digits 0)
    then
      match int_of_string_opt s with
      | Some p when p <= 65_535 -> Some p
      | _ -> None
    else None
  in
  if starts_with target "[" then
    match String.index_opt target ']' with
    | Some close ->
        let host = String.sub target 0 (close + 1) in
        let rest =
          String.sub target (close + 1) (String.length target - close - 1)
        in
        if rest = "" then Some (host, None)
        else if starts_with rest ":" then
          match parse_port (String.sub rest 1 (String.length rest - 1)) with
          | Some p -> Some (host, Some p)
          | None -> None
        else None
    | None -> None
  else
    match String.rindex_opt target ':' with
    | None ->
        if target = "" || contains_at target then None
        else Some (String.lowercase_ascii target, None)
    | Some colon ->
        let host = String.sub target 0 colon in
        let port_s =
          String.sub target (colon + 1) (String.length target - colon - 1)
        in
        if host = "" || String.contains host ':' then None
        else
          match parse_port port_s with
          | Some p -> Some (String.lowercase_ascii host, Some p)
          | None -> None

type proxy_url_parts = {
  scheme : string;
  username_empty : bool;
  has_password : bool;
  has_query : bool;
  has_fragment : bool;
  path : string;
  origin : string;
  host : string option;
  port : int option;
}

type proxy_target = { host : string; port : int; authority : string }

(* ProxyTarget::parse ladder, executed: scheme, origin
   shape, trusted origin, host, credentials, authority
   parse, nonzero port.  Authority is the normalized
   host:port (host lowercased, IPv6 bracketed). *)
let parse_proxy_target parts ~trusted_origins ~target =
  if parts.scheme <> "https" then Error "proxy URL must use HTTPS"
  else if
    (not parts.username_empty)
    || parts.has_password || parts.has_query || parts.has_fragment
    || parts.path <> "/"
  then Error "proxy URL must be an HTTPS origin"
  else if not (List.mem parts.origin trusted_origins) then
    Error "proxy URL origin is not trusted"
  else
    match parts.host with
    | None -> Error "proxy URL has no host"
    | Some host ->
        if contains_at target then
          Error "CONNECT target must not contain credentials"
        else
          match parse_authority target with
          | None -> Error "invalid CONNECT target"
          | Some (auth_host, auth_port) ->
              if auth_host = "" || auth_port = None || auth_port = Some 0
              then Error "CONNECT target must include a nonzero port"
              else
                let port = match auth_port with Some p -> p | None -> 0 in
                Ok
                  { host;
                    port =
                      (match parts.port with Some p -> p | None -> 443);
                    authority =
                      Printf.sprintf "%s:%d" auth_host port }

(* CONNECT request: authority-form, bearer inserted
   (sensitive) over caller headers. *)
let connect_request target headers bearer =
  ("CONNECT", target.authority, header_insert headers "authorization" bearer)

let tls_config_plan ~parsable_certs ~native_errors =
  if parsable_certs <= 0 then
    Error
      (Printf.sprintf "no native TLS roots: [%s]"
         (String.concat "; " native_errors))
  else
    Ok
      [ "provider=ring"; "versions=safe-default";
        "roots=native-parsable"; "client_auth=none" ]

(* H3 peer loop: in order, 5s each, first success; bind
   family matches peer. *)
let h3_bind_for_peer ~is_ipv4 =
  if is_ipv4 then "0.0.0.0:0" else "[::]:0"

let h3_connect ~peers ~attempt =
  let rec go = function
    | [] -> Error "HTTP/3 proxy connection failed"
    | peer :: rest -> (
        match attempt ~peer ~timeout_s:5 with
        | Ok conn -> Ok conn
        | Error _ -> go rest)
  in
  go peers

let h3_check_response ~status ~server_header =
  if is_success status then Ok ()
  else Error (connect_rejection ~status ~server_header)

(* Bridge select: upload-first waits for download;
   download-first completes without awaiting upload. *)
type bridge_outcome = Bridge_ok | Bridge_error of string

let bridge_select ~upload ~download =
  match upload with
  | `First (Ok ()) -> download
  | `First (Error e) -> Bridge_error e
  | `Second -> (
      match download with
      | Bridge_ok -> Bridge_ok
      | Bridge_error e -> Bridge_error e)

(* ---------- transport.rs ---------- *)

let quic_config_plan ~target_os =
  [ "enable_early_data=false"; "alpn=h3";
    "segmentation_offload="
    ^ (if target_os = "linux" then "false" else "true");
    "max_idle_timeout=30s"; "keep_alive_interval=10s" ]

type connection_kind = Http3 | Http2 | Web_socket

type attempt_outcome =
  | Admitted of connection_kind
  | Setup_failed of setup_error
  | Transport_failed of string

(* complete_or_try_other finality table. *)
let complete_or_try_other ~mode outcome =
  match outcome with
  | Admitted _ -> `Done outcome
  | Setup_failed (Rejected _ | Upgrade_rejected _) -> `Done outcome
  | Setup_failed (Connect_blocked _) ->
      if mode = Auto then `Try_other else `Done outcome
  | Setup_failed Timeout -> `Done outcome
  | Transport_failed _ -> `Try_other

(* Admission wrapper: the TCP HTTP/2 attempt owns the sole
   WebSocket retry on ConnectBlocked, in Auto only.  The
   request value is reused for the retry. *)
let admit_with_retry ~mode ~dial_websocket ~admit conn request =
  let retry =
    mode = Auto && conn = Http2
  in
  match admit conn request with
  | Setup_failed (Connect_blocked _) when retry -> (
      match dial_websocket () with
      | Error e -> Transport_failed e
      | Ok ws_conn -> admit ws_conn request)
  | outcome -> outcome

(* open executed over injected dials/admissions.  WebSocket
   mode: direct TCP.  System proxy: TCP only, no head
   start.  Otherwise QUIC/TCP race — outcomes arrive
   pre-ordered (first, other) from the caller's scheduler;
   the request is polled only once a connection exists
   (TLS verified), and both admissions race with the
   blocked-retry wrapper on whichever side is TCP HTTP/2. *)
let open_tunnel ~mode ~system_proxy_present ~dial_quic ~dial_tcp
    ~admit ~request =
  let admit_wrapped conn req =
    admit_with_retry ~mode
      ~dial_websocket:(fun () -> dial_tcp Websocket)
      ~admit conn req
  in
  if mode = Websocket then
    match dial_tcp Websocket with
    | Error e -> Transport_failed e
    | Ok conn -> admit conn (request ())
  else if system_proxy_present then
    match dial_tcp mode with
    | Error e -> Transport_failed e
    | Ok conn -> admit_wrapped conn (request ())
  else
    let first, other =
      match (dial_quic (), dial_tcp mode) with
      | Ok q, Ok t -> (Ok q, Ok t)
      | Ok q, Error e -> (Ok q, Error e)
      | Error e, Ok t -> (Error e, Ok t)
      | Error e, Error _ -> (Error e, Error "both dials failed")
    in
    match first with
    | Error _ -> (
        match other with
        | Error e -> Transport_failed e
        | Ok conn -> admit_wrapped conn (request ()))
    | Ok preferred -> (
        let req = request () in
        let preferred_outcome = admit_wrapped preferred req in
        match complete_or_try_other ~mode preferred_outcome with
        | `Done outcome -> outcome
        | `Try_other -> (
            match other with
            | Error _ -> preferred_outcome
            | Ok conn -> admit_wrapped conn req))

let connection_ready ~alpn ~mode =
  match alpn with
  | Some "h2" -> Ok Http2
  | (Some "http/1.1" | None) when mode <> Connect -> Ok Web_socket
  | _ -> Error "unsupported gateway ALPN"

let alpn_for_mode = function
  | Auto -> [ "h2"; "http/1.1" ]
  | Connect -> [ "h2" ]
  | Websocket -> [ "http/1.1" ]

(* ---------- tcp.rs ---------- *)

let gateway_uri target =
  let host =
    if String.contains target.host ':' then "[" ^ target.host ^ "]"
    else target.host
  in
  Printf.sprintf "https://%s:%d/" host target.port

let connect_addresses_verdict outcomes =
  if List.exists (fun o -> o = `Ready) outcomes then Ok ()
  else if List.exists (fun o -> o = `Invalid_certificate) outcomes then
    Error "proxy certificate verification failed"
  else Error "proxy connection failed"

let proxy_scheme_ok = function
  | Some ("http" | "https") -> Ok ()
  | _ -> Error "unsupported HTTPS proxy scheme"

let through_proxy_plan ~basic_auth =
  [ "proxy_tls_alpn_cleared"; "https_or_http_http1" ]
  @ (if basic_auth then [ "basic_auth" ] else [])
  @ [ "target_tls_gateway_server_name" ]

(* ---------- http2.rs ---------- *)

let h2_handshake_plan =
  [ "max_header_list_size=65536"; "max_send_buffer_size=65536";
    "initial_max_send_streams=0"; "enable_push=false";
    "wait=settings_admits_stream" ]

let h2_ready ~alpn ~connection_closed ~max_concurrent_send_streams =
  if alpn <> Some "h2" then Error "proxy did not negotiate HTTP/2"
  else if connection_closed then
    Error "HTTP/2 proxy closed during setup"
  else if max_concurrent_send_streams > 0 then Ok ()
  else Error "pending"

let h2_stream_error = "HTTP/2 CONNECT stream failed"

let h2_admit ~status ~server_header =
  if is_success status then Ok ()
  else Error (connect_rejection ~status ~server_header)

(* Upload split by granted capacity: zero capacity waits,
   never emits an empty DATA frame mid-stream. *)
let h2_capacity_split ~data_len ~capacities =
  let rec go remaining caps acc =
    if remaining <= 0 then List.rev acc
    else
      match caps with
      | [] -> List.rev acc
      | cap :: rest ->
          if cap <= 0 then go remaining rest acc
          else
            let count = min cap remaining in
            go (remaining - count) rest (count :: acc)
  in
  go data_len capacities []

(* ---------- websocket.rs ---------- *)

let ws_protocol = "portals-tcp-v1"
let ws_chunk = 64 * 1024

let ws_native headers =
  List.exists
    (fun (n, v) ->
      String.lowercase_ascii n = "x-portals-auth-mode" && v = "oauth")
    headers

let ws_admit ~headers ~authority =
  if not (ws_native headers) then
    Error "WebSocket requires native OAuth"
  else
    match authority with
    | None -> Error "missing gateway authority"
    | Some authority ->
        Ok
          ( "wss://" ^ authority ^ "/v1/tcp-tunnel",
            header_insert headers "sec-websocket-protocol" ws_protocol,
            (ws_chunk, ws_chunk) )

let ws_handshake_error = function
  | `Http status -> Setup_failed (Upgrade_rejected status)
  | `Other -> Transport_failed "WebSocket handshake failed"

(* Relay executed over the download message list.  Empty
   binary half-closes (writer shutdown, ping/close still
   serviced); duplicate EOF / data after EOF error; Close
   is clean only after EOF with Normal/absent code;
   text/frame/other close unexpected; stream end without
   EOF errors.  Upload EOF is the caller's empty binary. *)
type ws_message =
  | Binary of string
  | Ping
  | Pong
  | Close of int option
  | Text
  | Frame

let ws_relay_download messages =
  let rec go eof written = function
    | [] -> Error "tunnel closed without EOF"
    | Binary "" :: rest ->
        if eof then Error "duplicate tunnel EOF"
        else go true written rest
    | Binary data :: rest ->
        if eof then Error "tunnel data after EOF"
        else go eof (written @ [ data ]) rest
    | (Ping | Pong) :: rest -> go eof written rest
    | Close code :: _ ->
        if eof && (code = None || code = Some 1000) then Ok written
        else Error "unexpected tunnel message"
    | (Text | Frame) :: _ -> Error "unexpected tunnel message"
  in
  go false [] messages

let ws_download_first_error = "tunnel closed before upload EOF"

(* ---------- ssh.rs ---------- *)

let environment_id_valid id =
  let n = String.length id in
  n >= 1 && n <= 256
  && (let rec go i =
        i >= n
        || (let c = id.[i] in
            ((c >= 'a' && c <= 'z')
            || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9')
            || c = '-' || c = '_')
            && go (i + 1))
      in
      go 0)

let mode_for_args a =
  match (a.target, a.transport) with
  | Some _, Websocket -> Error "WebSocket requires native OAuth"
  | Some _, _ -> Ok Connect
  | None, mode -> Ok mode

(* ssh_destination: legacy IPv4 target with token file and
   no extra headers; native environment headers with port
   defaulting to 22 and authority host:gateway-port. *)
let ssh_destination a parts =
  match a.target with
  | Some (host, port, is_ipv4) ->
      if (not is_ipv4) || port = 0 || a.token_file = None then
        Error "invalid legacy CONNECT target"
      else
        (match
           parse_proxy_target parts ~trusted_origins:gateway_origins
             ~target:(Printf.sprintf "%s:%d" host port)
         with
         | Ok target -> Ok (target, [])
         | Error e -> Error e)
  | None -> (
      match a.environment_id with
      | None -> Error "missing environment ID"
      | Some environment_id ->
          if not (environment_id_valid environment_id) then
            Error "invalid environment ID"
          else
            match parts.host with
            | None -> Error "missing gateway host"
            | Some host ->
                let gateway_port =
                  match parts.port with Some p -> p | None -> 443
                in
                let authority =
                  Printf.sprintf "%s:%d" host gateway_port
                in
                (match
                   parse_proxy_target parts
                     ~trusted_origins:gateway_origins ~target:authority
                 with
                 | Error e -> Error e
                 | Ok target ->
                     Ok
                       ( target,
                         [ ("x-portals-auth-mode", "oauth");
                           ("x-portals-environment-id", environment_id);
                           ( "x-portals-port",
                             string_of_int
                               (match a.port with
                                | Some p -> p
                                | None -> 22) ) ] )))

(* oauth_bearer: trailing '=' padding trimmed for the
   charset check only; the header carries the full token,
   marked sensitive. *)
let oauth_bearer token =
  let n = ref (String.length token) in
  while !n > 0 && token.[!n - 1] = '=' do
    decr n
  done;
  let unpadded = String.sub token 0 !n in
  let charset_ok =
    let rec go i =
      i >= String.length unpadded
      || (let c = unpadded.[i] in
          ((c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9')
          || c = '-' || c = '.' || c = '_' || c = '~' || c = '+'
          || c = '/')
          && go (i + 1))
    in
    go 0
  in
  if
    unpadded = "" || String.length token >= max_token_bytes
    || not charset_ok
  then Error "invalid access token"
  else Ok ("Bearer " ^ token)

(* One-use token file, executed over fs callbacks in
   upstream order: open, metadata, private-mode gate,
   remove, then read. *)
let token_file_read ~open_file ~metadata ~remove ~read =
  match open_file () with
  | Error _ -> Error "opening private token file"
  | Ok handle -> (
      let is_file, len, unix_mode = metadata handle in
      if (not is_file) || len >= max_token_bytes then
        Error "invalid private token file"
      else if
        match unix_mode with
        | Some m -> m land 0o077 <> 0
        | None -> false
      then Error "token file must be private"
      else
        match remove () with
        | Error _ -> Error "removing one-use token file"
        | Ok () -> read handle)

let stdin_reader_plan =
  [ "thread_name=ssh-stdin"; "buffer=16384"; "duplex=65536";
    "interrupted_retried"; "peer_eof_surfaces_with_stdin_open";
    "input_done_still_awaits_relay" ]

(* safe_tunnel_error: only the HTTP status surfaces;
   ConnectBlocked collapses to Rejected. *)
let safe_error = function
  | Setup_failed (Rejected status) ->
      setup_error_display (Rejected status)
  | Setup_failed (Connect_blocked status) ->
      setup_error_display (Rejected status)
  | Setup_failed Timeout -> setup_error_display Timeout
  | Setup_failed (Upgrade_rejected status) ->
      setup_error_display (Upgrade_rejected status)
  | Transport_failed _ -> "SSH tunnel stream failed"
  | Admitted _ -> ""

let production_agrees () =
  T.tunnel_ws_relay_step T.tunnel_ws_relay_init T.Tunnel_ws_pong
  = Ok (T.tunnel_ws_relay_init, [ "serviced_no_reply" ])
  && T.tunnel_ws_relay_step T.tunnel_ws_relay_init T.Tunnel_ws_ping
     = Ok (T.tunnel_ws_relay_init, [ "queue_pong_flush_on_read" ])
  && (let target =
        { T.pt_host = "codex-portals.api.openai.com";
          pt_port = 443;
          pt_authority = "codex-portals.api.openai.com:443" }
      in
      T.tunnel_connect_request target
        [ ("x-a", "1"); ("authorization", "old"); ("x-b", "2") ]
      = ( "CONNECT",
          "codex-portals.api.openai.com:443",
          [ ("x-a", "1"); ("authorization", "<sensitive>");
            ("x-b", "2") ] ))
  && T.tunnel_h2_capacity_split ~data_len:10
       ~capacities:[ 0; 4; 0; 10 ]
     = [ 4; 6 ]
  && ws_relay_download
       [ Binary "ab"; Ping; Pong; Binary ""; Close (Some 1000) ]
     = Ok [ "ab" ]
  && ws_relay_download [ Binary ""; Binary "x" ]
     = Error "tunnel data after EOF"
  && parse_authority "EXAMPLE.com:22" = Some ("example.com", Some 22)
  && parse_authority "[::1]:22" = Some ("[::1]", Some 22)
  && connect_rejection ~status:403
       ~server_header:(Some "Zscaler/1.0")
     = Connect_blocked 403
  && connect_rejection ~status:403 ~server_header:(Some "nginx")
     = Rejected 403
  && (match oauth_bearer "abc-._~+/==" with
      | Ok _ -> true
      | Error _ -> false)
  && oauth_bearer "a b" = Error "invalid access token"
  && environment_id_valid "env-1_x"
  && not (environment_id_valid "env.1")
