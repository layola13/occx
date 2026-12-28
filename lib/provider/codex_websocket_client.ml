(* Native WebSocket client dial (provider partition).

   Upstream dials through websocket-client/src/dialer.rs over
   tokio-tungstenite + rustls: env/system proxy resolution,
   explicit CONNECT through an http proxy (407 surfaces as
   "HTTP CONNECT failed with status 407"; the Windows
   curl-auth retry arm is platform-out on Linux), TLS for
   wss, then the RFC 6455 upgrade with caller headers.
   sqrequest --ws reproduces Bun's dial shape instead, which
   is the registered deviation. This module dials natively:
   ws over a socket, wss through the openssl helper channel
   (Codex_native_http, ALPN http/1.1, verified), CONNECT for
   http proxies on both, and https proxies by CONNECT inside
   a TLS channel to the proxy (dialer.rs ProxyEndpoint tls
   arm), credentialled proxies included (the secret never
   reaches helper argv). Socks proxy schemes are
   unsupported as upstream (tungstenite
   UnsupportedProxyScheme); bare socks:// drops to direct.

   Frames: client masking, fragmentation reassembly,
   ping->pong, close-code reporting. Message-size policy
   stays with the caller; assembly is capped at 64 MiB so a
   hostile peer cannot grow memory without bound. *)

module H = Codex_http_client
module N = Codex_native_http
module F = Codex_engine_capability_frames
module U = Codex_encoding_utilities
module NP = Codex_provider_http_proxy_policy_execution_semantics

type conn = {
  channel : N.channel;
  mutable buf : string;
  mutable closed : int option;
  mutable close_reason : string;
  mutable close_sent : bool;
  mutable tcp_nodelay : bool;
  mutable protocol_failed : bool;
}

type message =
  | Text of string
  | Binary of string
  | Closed of int
  | Too_large

let max_message_bytes = 64 * 1024 * 1024

let lower = String.lowercase_ascii

type route =
  | Direct
  | Http_proxy of H.url_parts
  | Https_proxy of H.url_parts
  | Unsupported_proxy

let route_of_proxy (u : H.url_parts) proxy_url no_proxy =
  let bypassed =
    match no_proxy with
    | Some no_proxy ->
        Codex_platform_proxy.no_proxy_matches_origin no_proxy
          {
            Codex_platform_proxy.scheme = u.H.scheme;
            host = Option.value u.H.host ~default:"";
            port =
              Option.value u.H.port
                ~default:(if u.H.scheme = "wss" then 443 else 80);
          }
    | None -> false
  in
  if bypassed then Some Direct
  else
    match H.parse_url proxy_url with
    | Some ({ H.scheme = "http"; host = Some _; _ } as proxy) ->
        Some (Http_proxy proxy)
    | Some ({ H.scheme = "https"; host = Some _; _ } as proxy) ->
        Some (Https_proxy proxy)
    | Some { H.scheme = "socks4" | "socks5" | "socks5h"; host = Some _; _ } ->
        Some Unsupported_proxy
    | Some { H.scheme = "socks"; host = Some _; _ } -> Some Direct
    | _ -> None

let route_of_resolved (u : H.url_parts) resolved =
  match resolved with
  | H.Direct -> Some Direct
  | H.Transport_default ->
      (* tungstenite's default dialer resolves the proxy
         environment itself (dialer.rs TransportDefault arm) *)
      let url =
        Printf.sprintf "%s://%s" u.H.scheme
          (Option.value u.H.host ~default:"")
      in
      (match
         H.resolve_env_proxy_route Sys.getenv_opt
           (H.env_proxy_kind_of_url url)
       with
      | H.Direct | H.Transport_default -> Some Direct
      | H.Proxy { url = proxy_url; no_proxy } ->
          route_of_proxy u proxy_url no_proxy)
  | H.Proxy { url = proxy_url; no_proxy } ->
      route_of_proxy u proxy_url no_proxy

let route_of url (u : H.url_parts) =
  route_of_resolved u (H.resolve_proxy_route H.Respect_system_proxy url)

(* ---------- dialer.rs: loopback, proxy endpoint, TCP ---------- *)

(* is_loopback_destination: localhost (ASCII case-insensitive)
   or a loopback IP literal; a missing host never qualifies. *)
let is_loopback_destination url =
  match H.parse_url url with
  | Some { H.host = Some host; _ } -> H.is_loopback_host host
  | _ -> false

let sockaddr_is_loopback = function
  | Unix.ADDR_INET (addr, _) ->
      let text = Unix.string_of_inet_addr addr in
      text = "::1"
      || (String.length text > 4 && String.sub text 0 4 = "127.")
  | Unix.ADDR_UNIX _ -> false

(* loopback_addresses: drop non-loopback resolutions; none left
   is PermissionDenied, never a silent remote dial. *)
let loopback_addresses addresses =
  match List.filter sockaddr_is_loopback addresses with
  | [] ->
      Error
        ( "PermissionDenied",
          "direct WebSocket connections must resolve to a loopback address" )
  | loopback -> Ok loopback

type proxy_endpoint = {
  proxy_scheme : string;
  proxy_host : string;
  proxy_port : int;
  proxy_tls : bool;
  proxy_auth : (string * string option) option;
}

(* ProxyEndpoint::parse: an https proxy keeps its TLS arm and
   its 443 default (or explicit port) while the CONNECT config
   is spelled http; invalid input is redacted, socks schemes
   keep their unsupported classification. *)
let proxy_endpoint_parse url =
  match H.parse_url url with
  | Some ({ H.host = Some host; _ } as u) when host <> "" -> (
      let auth =
        if u.H.username = "" then None
        else Some (u.H.username, u.H.password)
      in
      match u.H.scheme with
      | "https" ->
          Ok
            {
              proxy_scheme = "http";
              proxy_host = host;
              proxy_port = Option.value u.H.port ~default:443;
              proxy_tls = true;
              proxy_auth = auth;
            }
      | "http" ->
          Ok
            {
              proxy_scheme = "http";
              proxy_host = host;
              proxy_port = Option.value u.H.port ~default:80;
              proxy_tls = false;
              proxy_auth = auth;
            }
      | "socks4" | "socks5" | "socks5h" | "socks" ->
          Error "unsupported proxy scheme"
      | _ -> Error "invalid proxy config: <redacted>")
  | _ -> Error "invalid proxy config: <redacted>"

let happy_eyeballs_delay_seconds = 0.25

(* connect_happy_eyeballs: the first address starts at once,
   alternate-family addresses are interleaved ahead of the
   preferred family, and each further attempt starts after the
   stagger delay or immediately on failure.  The first success
   wins; losing sockets are closed. *)
let connect_happy_eyeballs ?(delay = happy_eyeballs_delay_seconds)
    ?(close = fun fd -> try Unix.close fd with Unix.Unix_error _ -> ())
    addresses connect =
  match addresses with
  | [] -> Error "could not resolve to any address"
  | first :: rest ->
      let is_ipv4 = function
        | Unix.ADDR_INET (addr, _) ->
            not (String.contains (Unix.string_of_inet_addr addr) ':')
        | Unix.ADDR_UNIX _ -> true
      in
      let first_ipv4 = is_ipv4 first in
      let preferred, alternate =
        List.partition (fun a -> is_ipv4 a = first_ipv4) rest
      in
      let rec interleave alt pref acc =
        match (alt, pref) with
        | [], [] -> List.rev acc
        | a :: alt, [] -> interleave alt [] (a :: acc)
        | [], p :: pref -> interleave [] pref (p :: acc)
        | a :: alt, p :: pref -> interleave alt pref (p :: a :: acc)
      in
      let queue = ref (interleave alternate preferred []) in
      let mutex = Mutex.create () in
      let condition = Condition.create () in
      let result = ref None in
      let failures = ref 0 in
      let launched = ref 0 in
      let launch address =
        incr launched;
        ignore
          (Thread.create
             (fun () ->
               let outcome =
                 try connect address
                 with _ -> Error "connection attempt failed"
               in
               Mutex.lock mutex;
               (match outcome with
               | Ok fd -> (
                   match !result with
                   | None -> result := Some (Ok fd)
                   | Some _ -> close fd)
               | Error message ->
                   incr failures;
                   if
                     !result = None && !queue = []
                     && !failures >= !launched
                   then result := Some (Error message));
               Condition.broadcast condition;
               Mutex.unlock mutex)
             ())
      in
      launch first;
      let deadline = ref (Unix.gettimeofday () +. delay) in
      let rec wait () =
        Mutex.lock mutex;
        match !result with
        | Some outcome ->
            Mutex.unlock mutex;
            outcome
        | None ->
            let now = Unix.gettimeofday () in
            if !queue <> [] && (now >= !deadline || !failures >= !launched)
            then begin
              let next = List.hd !queue in
              queue := List.tl !queue;
              Mutex.unlock mutex;
              launch next;
              deadline := Unix.gettimeofday () +. delay;
              wait ()
            end
            else begin
              Mutex.unlock mutex;
              Thread.delay 0.005;
              wait ()
            end
      in
      wait ()

let resolve_addresses ~host ~port =
  try
    Unix.getaddrinfo host (string_of_int port)
      [ Unix.AI_SOCKTYPE Unix.SOCK_STREAM ]
    |> List.map (fun info -> info.Unix.ai_addr)
    |> List.sort_uniq compare
  with Unix.Unix_error _ -> []

let connect_one address =
  let fd =
    Unix.socket (Unix.domain_of_sockaddr address) Unix.SOCK_STREAM 0
  in
  try
    Unix.connect fd address;
    Ok fd
  with Unix.Unix_error (err, _, _) ->
    (try Unix.close fd with Unix.Unix_error _ -> ());
    Error (Unix.error_message err)

(* connect_tcp / connect_loopback_tcp with the TcpNodelay arm:
   Nagle is disabled only when requested. *)
let connect_resolved_tcp ?(nodelay = false) addresses =
  match connect_happy_eyeballs addresses connect_one with
  | Error message -> Error message
  | Ok fd ->
      if nodelay then
        (try Unix.setsockopt fd Unix.TCP_NODELAY true
         with Unix.Unix_error _ -> ());
      Ok fd

let connect_tcp_host ?(nodelay = false) ?(loopback_direct = false) ~host
    ~port () =
  let addresses = resolve_addresses ~host ~port in
  if addresses = [] then Error "could not resolve to any address"
  else
    let addresses =
      if loopback_direct then
        match loopback_addresses addresses with
        | Ok loopback -> loopback
        | Error (_, message) -> raise (Failure message)
      else addresses
    in
    connect_resolved_tcp ~nodelay addresses

let tcp_nodelay_of_fd fd =
  try Unix.getsockopt fd Unix.TCP_NODELAY with Unix.Unix_error _ -> false

let applicable url =
  match H.parse_url url with
  | Some
      ({
         H.scheme = ("ws" | "wss") as scheme;
         username = "";
         password = None;
         host = Some host;
         _;
       } as u)
    when host <> "" -> (
      match route_of url u with
      | None -> false
      | Some route ->
          let needs_openssl =
            scheme = "wss"
            || match route with Https_proxy _ -> true | _ -> false
          in
          not (needs_openssl && Lazy.force N.openssl_path = None))
  | _ -> false

(* ---------- buffered reads ---------- *)

exception Eof

let rec fill conn =
  let chunk = Bytes.create 16384 in
  match
    Unix.read conn.channel.N.read_fd chunk 0 (Bytes.length chunk)
  with
  | 0 -> raise Eof
  | n -> conn.buf <- conn.buf ^ Bytes.sub_string chunk 0 n
  | exception Unix.Unix_error (Unix.EINTR, _, _) -> fill conn
  | exception Unix.Unix_error _ -> raise Eof

let rec read_exact conn n =
  if String.length conn.buf >= n then begin
    let data = String.sub conn.buf 0 n in
    conn.buf <-
      String.sub conn.buf n (String.length conn.buf - n);
    data
  end
  else begin
    fill conn;
    read_exact conn n
  end

let rec read_line conn =
  match String.index_opt conn.buf '\n' with
  | Some i ->
      let line = String.sub conn.buf 0 i in
      conn.buf <-
        String.sub conn.buf (i + 1) (String.length conn.buf - i - 1);
      if line <> "" && line.[String.length line - 1] = '\r' then
        String.sub line 0 (String.length line - 1)
      else line
  | None ->
      fill conn;
      read_line conn

let read_head conn =
  let status_line = read_line conn in
  let status =
    match String.split_on_char ' ' status_line with
    | _ :: code :: _ -> int_of_string_opt code
    | _ -> None
  in
  let rec headers acc =
    match read_line conn with
    | "" -> List.rev acc
    | line -> (
        match String.index_opt line ':' with
        | Some i ->
            headers
              ( ( String.sub line 0 i,
                  String.trim
                    (String.sub line (i + 1)
                       (String.length line - i - 1)) )
              :: acc )
        | None -> headers acc)
  in
  (status, headers [])

let write_all conn data = N.write_all conn.channel.N.write_fd data

(* ---------- proxy CONNECT (ws) ---------- *)

(* Shared CONNECT (Codex_native_http.proxy_connect): oracle
   head shape, Proxy-Authorization for credentialled proxies,
   leftover tunnel bytes seed the connection buffer. The
   upstream wording for a refused tunnel is tungstenite's
   "HTTP CONNECT failed with status {status}" (dialer.rs
   407 arm); the Windows curl-auth retry is platform-out. *)
let proxy_connect conn ~host ~port (proxy : H.url_parts) =
  match N.proxy_connect conn.channel ~host ~port proxy with
  | Ok leftover ->
      conn.buf <- leftover ^ conn.buf;
      Ok ()
  | Error message -> Error message

(* ---------- handshake ---------- *)

let client_key () = Codex_age.b64_encode_padded (U.random_bytes 16)

type handshake_error = {
  handshake_message : string;
  handshake_status : int option;
  handshake_headers : (string * string) list;
  handshake_body : string option;
}

let handshake_detailed conn (u : H.url_parts) ~headers =
  let key = client_key () in
  let buf = Buffer.create 1024 in
  Buffer.add_string buf "GET ";
  Buffer.add_string buf (N.target_of u);
  Buffer.add_string buf " HTTP/1.1\r\n";
  Buffer.add_string buf "host: ";
  Buffer.add_string buf (N.host_header_of u);
  Buffer.add_string buf "\r\nconnection: Upgrade\r\n";
  Buffer.add_string buf "upgrade: websocket\r\n";
  Buffer.add_string buf "sec-websocket-version: 13\r\n";
  Buffer.add_string buf "sec-websocket-key: ";
  Buffer.add_string buf key;
  Buffer.add_string buf "\r\n";
  List.iter
    (fun (name, value) ->
      if
        String.exists
          (fun c -> c = '\r' || c = '\n' || (c < '\x20' && c <> '\t'))
          (name ^ value)
      then raise Eof;
      let lname = lower name in
      if
        not
          (List.mem lname
             [
               "host";
               "connection";
               "upgrade";
               "sec-websocket-version";
               "sec-websocket-key";
               "sec-websocket-accept";
             ])
      then begin
        Buffer.add_string buf name;
        Buffer.add_string buf ": ";
        Buffer.add_string buf value;
        Buffer.add_string buf "\r\n"
      end)
    headers;
  Buffer.add_string buf "\r\n";
  write_all conn (Buffer.contents buf);
  match read_head conn with
  | Some 101, response_headers -> (
      match
        F.validate_accept_head ~client_key:key ~status:(Some 101)
          ~headers:response_headers
      with
      | F.Head_accepted -> Ok response_headers
      | _ ->
          Error
            {
              handshake_message =
                "websocket handshake: invalid Sec-WebSocket-Accept";
              handshake_status = Some 101;
              handshake_headers = response_headers;
              handshake_body = None;
            })
  | Some status, response_headers ->
      (* A rejected upgrade retains its response body as
         evidence (tungstenite Http response); read exactly
         the declared content-length, bounded. *)
      let body =
        match
          List.find_map
            (fun (name, value) ->
              if lower name = "content-length" then
                int_of_string_opt (String.trim value)
              else None)
            response_headers
        with
        | Some length when length >= 0 && length <= 1024 * 1024 -> (
            try Some (read_exact conn length) with Eof -> None)
        | _ -> None
      in
      Error
        {
          handshake_message = Printf.sprintf "HTTP error: %d" status;
          handshake_status = Some status;
          handshake_headers = response_headers;
          handshake_body = body;
        }
  | None, response_headers ->
      Error
        {
          handshake_message = "websocket handshake: invalid response head";
          handshake_status = None;
          handshake_headers = response_headers;
              handshake_body = None;
        }

let handshake conn (u : H.url_parts) ~headers =
  match handshake_detailed conn u ~headers with
  | Ok headers -> Ok headers
  | Error err -> Error err.handshake_message

let connect_detailed_with ~url ~headers ?route_override
    ?(nodelay = false) ?(trust = `Env) ?proxy_trust
    ?(loopback_direct = false) () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  match H.parse_url url with
  | Some
      ({
         H.scheme = ("ws" | "wss") as scheme;
         username = "";
         password = None;
         host = Some host;
         _;
       } as u)
    when host <> "" -> (
      match
        match route_override with
        | Some resolved -> route_of_resolved u resolved
        | None -> route_of url u
      with
      | None -> None
      | Some route ->
          if scheme = "wss" && Lazy.force N.openssl_path = None
          then None
          else
            let port =
              Option.value u.H.port
                ~default:(if scheme = "wss" then 443 else 80)
            in
            Some
              (let channel_tls_failure = ref (ref None) in
               try
                 let channel, via_proxy =
                   match (scheme, route) with
                   | "ws", Direct -> (
                       match
                         connect_tcp_host ~nodelay ~loopback_direct
                           ~host ~port ()
                       with
                       | Ok fd -> (N.socket_channel fd, None)
                       | Error _ -> raise N.Connect_failed)
                   | "ws", Http_proxy proxy ->
                       let proxy_host =
                         Option.value proxy.H.host ~default:""
                       in
                       let proxy_port =
                         Option.value proxy.H.port ~default:80
                       in
                       ( (match
                            connect_tcp_host ~nodelay ~host:proxy_host
                              ~port:proxy_port ()
                          with
                         | Ok fd -> N.socket_channel fd
                         | Error _ -> raise N.Connect_failed),
                         Some proxy )
                   | "ws", Https_proxy proxy ->
                       (* TLS to the proxy, CONNECT inside it,
                          plain ws in the tunnel *)
                       let proxy_host =
                         Option.value proxy.H.host ~default:""
                       in
                       let proxy_port =
                         Option.value proxy.H.port ~default:443
                       in
                       ( N.openssl_channel ~host:proxy_host
                           ~port:proxy_port ~route:N.Direct
                           ~alpn:"http/1.1"
                           ~trust:
                             (Option.value proxy_trust ~default:trust)
                           (),
                         Some proxy )
                   | "wss", Direct ->
                       ( N.openssl_channel ~host ~port
                           ~route:N.Direct ~alpn:"http/1.1" ~trust (),
                         None )
                   | "wss", Http_proxy proxy ->
                       ( N.openssl_channel ~host ~port
                           ~route:(N.Http_proxy proxy)
                           ~alpn:"http/1.1" ~trust (),
                         None )
                   | "wss", Https_proxy proxy ->
                       ( N.openssl_channel ~host ~port
                           ~route:(N.Https_proxy proxy)
                           ~alpn:"http/1.1" ~trust ?proxy_trust (),
                         None )
                   | ("ws" | "wss"), Unsupported_proxy ->
                       (* tungstenite ProxyConfig rejects socks
                          schemes (UnsupportedProxyScheme,
                          dialer.rs ProxyEndpoint::parse) *)
                       raise N.Connect_failed
                   | _ -> raise N.Connect_failed
                 in
                 channel_tls_failure := channel.N.tls_failure;
                 let conn =
                   { channel; buf = ""; closed = None;
                     close_reason = ""; close_sent = false;
                     tcp_nodelay = nodelay; protocol_failed = false }
                 in
                 let detailed_error message =
                   {
                     handshake_message = message;
                     handshake_status = None;
                     handshake_headers = [];
              handshake_body = None;
                   }
                 in
                 let result =
                   match via_proxy with
                   | Some proxy -> (
                       match proxy_connect conn ~host ~port proxy with
                       | Ok () -> handshake_detailed conn u ~headers
                       | Error message -> Error (detailed_error message))
                   | None -> handshake_detailed conn u ~headers
                 in
                 match result with
                 | Ok response_headers -> Ok (conn, response_headers)
                 | Error err ->
                     channel.N.close ();
                     Error err
               with
              | N.Proxy_connect_failed message ->
                  Error
                    {
                      handshake_message = message;
                      handshake_status = None;
                      handshake_headers = [];
              handshake_body = None;
                    }
              | N.Connect_failed ->
                  Error
                    {
                      handshake_message = "error sending request";
                      handshake_status = None;
                      handshake_headers = [];
              handshake_body = None;
                    }
              | Eof ->
                  (* A wss handshake that dies in the TLS layer
                     keeps its certificate evidence instead of
                     collapsing to a bare EOF; the stderr drain
                     may lag stdout EOF briefly. *)
                  let tls_text =
                    let deadline = Unix.gettimeofday () +. 0.3 in
                    let rec wait () =
                      match !(!channel_tls_failure) with
                      | Some text when text <> "" -> Some text
                      | _ when Unix.gettimeofday () < deadline ->
                          Unix.sleepf 0.005;
                          wait ()
                      | _ -> None
                    in
                    if scheme = "wss" then wait () else None
                  in
                  let message =
                    match tls_text with
                    | Some text
                      when List.exists
                             (fun needle ->
                               let lower_text = lower text in
                               let rec go i =
                                 i + String.length needle
                                 <= String.length lower_text
                                 && (String.sub lower_text i
                                       (String.length needle)
                                     = needle
                                     || go (i + 1))
                               in
                               go 0)
                             [
                               "certificate verify"; "verify error";
                               "unable to get local issuer";
                               "self-signed"; "self signed";
                               "hostname mismatch"; "alert unknown ca";
                             ] ->
                        "TLS certificate verification failed during \
                         websocket handshake"
                    | _ -> "connection closed during handshake"
                  in
                  Error
                    {
                      handshake_message = message;
                      handshake_status = None;
                      handshake_headers = [];
                      handshake_body = None;
                    }
              | Unix.Unix_error (err, _, _) ->
                  Error
                    {
                      handshake_message = Unix.error_message err;
                      handshake_status = None;
                      handshake_headers = [];
              handshake_body = None;
                    }))
  | _ -> None

let connect_detailed ~url ~headers =
  connect_detailed_with ~url ~headers ()

(* ---------- frames ---------- *)

let send_frame_fin conn ~opcode ~fin payload =
  if not (List.mem opcode [ 0; 1; 2; 8; 9; 10 ]) then
    invalid_arg "websocket send_frame: reserved opcode";
  if opcode >= 8 && String.length payload > 125 then
    invalid_arg "websocket send_frame: control frame over 125 bytes";
  if opcode >= 8 && not fin then
    invalid_arg "websocket send_frame: fragmented control frame";
  let mask = U.random_bytes 4 in
  let len = String.length payload in
  let header = Buffer.create 14 in
  Buffer.add_char header
    (Char.chr ((if fin then 0x80 else 0) lor opcode));
  let mask_bit = 0x80 in
  if len < 126 then
    Buffer.add_char header (Char.chr (mask_bit lor len))
  else if len <= 0xffff then begin
    Buffer.add_char header (Char.chr (mask_bit lor 126));
    Buffer.add_char header (Char.chr ((len lsr 8) land 0xff));
    Buffer.add_char header (Char.chr (len land 0xff))
  end
  else begin
    Buffer.add_char header (Char.chr (mask_bit lor 127));
    for i = 7 downto 0 do
      Buffer.add_char header
        (Char.chr ((len lsr (8 * i)) land 0xff))
    done
  end;
  Buffer.add_string header mask;
  let masked =
    String.mapi
      (fun i c ->
        Char.chr (Char.code c lxor Char.code mask.[i mod 4]))
      payload
  in
  write_all conn (Buffer.contents header ^ masked)

let send_frame conn ~opcode payload =
  send_frame_fin conn ~opcode ~fin:true payload

(* Non-blocking readability for the upload pump: buffered
   handshake leftovers count as readable. *)
let poll_readable conn =
  conn.buf <> ""
  ||
  match Unix.select [ conn.channel.N.read_fd ] [] [] 0.0 with
  | _ :: _, _, _ -> true
  | _ -> false
  | exception Unix.Unix_error _ -> true

let send_text conn text =
  if not (U.utf8_is_valid text) then
    invalid_arg "websocket send_text: invalid UTF-8";
  send_frame conn ~opcode:1 text

(* Send a close frame once; a received close is echoed by
   recv_message, so close() afterwards only drops the
   channel. *)
let send_close_frame conn payload =
  if not conn.close_sent then begin
    conn.close_sent <- true;
    try send_frame conn ~opcode:8 payload
    with Unix.Unix_error _ | Eof -> ()
  end

let close conn =
  (match conn.closed with
  | None ->
      send_close_frame conn
        (String.make 1 (Char.chr (1000 lsr 8))
        ^ String.make 1 (Char.chr (1000 land 0xff)))
  | Some _ -> ());
  conn.channel.N.close ()

type frame = { fin : bool; opcode : int; payload : string }

exception Protocol_error of int

exception Message_too_large

let read_frame conn =
  let head = read_exact conn 2 in
  let fin = Char.code head.[0] land 0x80 <> 0 in
  let rsv = Char.code head.[0] land 0x70 in
  let opcode = Char.code head.[0] land 0x0f in
  let masked = Char.code head.[1] land 0x80 <> 0 in
  (* tungstenite protocol checks: no RSV bits without an
     extension, server frames are never masked, control frames
     are never fragmented and carry at most 125 bytes, and
     reserved opcodes are protocol errors *)
  if rsv <> 0 then raise (Protocol_error 1002);
  if masked then raise (Protocol_error 1002);
  if not (List.mem opcode [ 0; 1; 2; 8; 9; 10 ]) then
    raise (Protocol_error 1002);
  if opcode >= 8 && not fin then raise (Protocol_error 1002);
  let len0 = Char.code head.[1] land 0x7f in
  (* the 64-bit length form must have its top bit clear
     (RFC 6455); accumulate in int64 so a length at or past
     2^63 cannot wrap into a small or negative payload size *)
  let len =
    if len0 < 126 then Int64.of_int len0
    else if len0 = 126 then
      let ext = read_exact conn 2 in
      Int64.of_int ((Char.code ext.[0] lsl 8) lor Char.code ext.[1])
    else
      let ext = read_exact conn 8 in
      if Char.code ext.[0] land 0x80 <> 0 then
        raise (Protocol_error 1002);
      let value = ref 0L in
      String.iter
        (fun c ->
          value :=
            Int64.logor (Int64.shift_left !value 8)
              (Int64.of_int (Char.code c)))
        ext;
      !value
  in
  if opcode >= 8 && len > 125L then raise (Protocol_error 1002);
  if len > Int64.of_int max_message_bytes then
    raise Message_too_large;
  let payload = read_exact conn (Int64.to_int len) in
  { fin; opcode; payload }

(* Next complete message; ping is answered, pong skipped,
   close reported with its code (1005 when absent). *)
let recv_message conn =
  let valid_close_code code =
    (code >= 1000 && code <= 1014
     && not (List.mem code [ 1004; 1005; 1006 ]))
    || (code >= 3000 && code <= 4999)
  in
  let rec assemble opcode acc size =
    let frame = read_frame conn in
    match frame.opcode with
    | 9 ->
        (try send_frame conn ~opcode:10 frame.payload
         with Unix.Unix_error _ -> ());
        assemble opcode acc size
    | 10 -> assemble opcode acc size
    | 8 ->
        let payload_len = String.length frame.payload in
        if payload_len = 1 then raise (Protocol_error 1002);
        let code =
          if payload_len >= 2 then
            (Char.code frame.payload.[0] lsl 8)
            lor Char.code frame.payload.[1]
          else 1005
        in
        if payload_len >= 2 && not (valid_close_code code) then
          raise (Protocol_error 1002);
        if
          payload_len > 2
          && not
               (U.utf8_is_valid
                  (String.sub frame.payload 2 (payload_len - 2)))
        then raise (Protocol_error 1007);
        conn.closed <- Some code;
        conn.close_reason <-
          (if payload_len > 2 then
             String.sub frame.payload 2 (payload_len - 2)
           else "");
        (* echo the close frame, as tungstenite does *)
        send_close_frame conn frame.payload;
        Closed code
    | 0 | 1 | 2 ->
        (* a continuation needs an open fragment; a new data
           frame may not interrupt one *)
        if frame.opcode = 0 && opcode = 0 then
          raise (Protocol_error 1002);
        if frame.opcode <> 0 && opcode <> 0 then
          raise (Protocol_error 1002);
        let opcode = if frame.opcode = 0 then opcode else frame.opcode in
        let size = size + String.length frame.payload in
        if size > max_message_bytes then raise Message_too_large
        else if frame.fin then
          let payload =
            String.concat "" (List.rev (frame.payload :: acc))
          in
          if opcode = 2 then Binary payload
          else if U.utf8_is_valid payload then Text payload
          else raise (Protocol_error 1007)
        else assemble opcode (frame.payload :: acc) size
    | _ -> raise (Protocol_error 1002)
  in
  try assemble 0 [] 0
  with
  | Protocol_error code ->
      conn.protocol_failed <- true;
      conn.closed <- Some code;
      (* tungstenite answers a protocol failure with a
         close frame carrying the failure code *)
      send_close_frame conn
        (String.make 1 (Char.chr (code lsr 8))
        ^ String.make 1 (Char.chr (code land 0xff)));
      Closed code
  | Message_too_large ->
      conn.protocol_failed <- true;
      conn.closed <- Some 1009;
      send_close_frame conn
        (String.make 1 (Char.chr (1009 lsr 8))
        ^ String.make 1 (Char.chr (1009 land 0xff)));
      Too_large
  | Eof ->
      let code = Option.value conn.closed ~default:1006 in
      conn.closed <- Some code;
      Closed code

let connect ~url ~headers =
  match connect_detailed ~url ~headers with
  | None -> None
  | Some (Ok (conn, _response_headers)) -> Some (Ok conn)
  | Some (Error err) -> Some (Error err.handshake_message)

let close_with conn ~code ~reason =
  (match conn.closed with
   | None ->
       (* a close frame carries at most 125 bytes: truncate
          the reason to 123 bytes on a UTF-8 boundary *)
       let reason =
         if String.length reason <= 123 then reason
         else
           let cut = ref 123 in
           while
             !cut > 0
             && Char.code reason.[!cut] land 0xc0 = 0x80
           do
             decr cut
           done;
           String.sub reason 0 !cut
       in
       send_close_frame conn
         (String.make 1 (Char.chr (code lsr 8))
         ^ String.make 1 (Char.chr (code land 0xff))
         ^ reason)
   | Some _ -> ());
  conn.channel.N.close ()

(* ---------- lib.rs: WebSocketConnector / WebSocketConnection ---------- *)

type tls_mode =
  | Explicit_codex_tls
  | Rustls_ca_file of string
  | Tungstenite_default

type connector = {
  connector_factory : H.http_client_factory;
  connector_tls_mode : tls_mode;
  connector_tcp_nodelay : bool;
  connector_network_policy : NP.network_policy;
}

type connect_error = {
  connect_message : string;
  connect_status : int option;
  connect_headers : (string * string) list;
  connect_policy_denied : NP.network_policy_denied option;
}

let policy_connect_error denied =
  {
    connect_message =
      NP.network_policy_denied_to_string denied;
    connect_status = None;
    connect_headers = [];
    connect_policy_denied = Some denied;
  }

(* network_policy_denial: recover the typed denial from the
   transport error boundary; callers must not retry it. *)
let network_policy_denial error = error.connect_policy_denied

let ca_file_valid path =
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 4096 in
    (try
       while true do
         Buffer.add_channel buf ic 8192
       done
     with End_of_file -> ());
    close_in ic;
    let contents = Buffer.contents buf in
    let needle = "-----BEGIN CERTIFICATE-----" in
    let rec search i =
      i + String.length needle <= String.length contents
      && (String.sub contents i (String.length needle) = needle
         || search (i + 1))
    in
    search 0
  with Sys_error _ -> false

(* WebSocketConnector::new / new_with_tls_mode: explicit Codex
   TLS builds (and validates) the custom-CA configuration up
   front; tungstenite-default ignores it entirely. *)
let connector_new ?(policy = NP.network_policy_unmanaged) factory tls_mode =
  let validate path env_name =
    if ca_file_valid path then Ok ()
    else if Sys.file_exists path then
      Error (H.ca_load_error path env_name "no CERTIFICATE blocks found")
    else
      Error
        (H.ca_read_error path env_name "No such file or directory (os error 2)")
  in
  let checked =
    match tls_mode with
    | Tungstenite_default -> Ok ()
    | Rustls_ca_file path -> validate path "CODEX_CA_CERTIFICATE"
    | Explicit_codex_tls -> (
        match H.selected_ca_file () with
        | Some (path, env_name) -> validate path env_name
        | None -> Ok ())
  in
  match checked with
  | Error message -> Error message
  | Ok () ->
      Ok
        {
          connector_factory = factory;
          connector_tls_mode = tls_mode;
          connector_tcp_nodelay = false;
          connector_network_policy = policy;
        }

let connector_with_tcp_nodelay connector =
  { connector with connector_tcp_nodelay = true }

let connector_with_network_policy connector policy =
  { connector with connector_network_policy = policy }

(* with_account_binding: merge the captured credential's
   account policy; incompatible bindings yield None. *)
let connector_with_account_binding connector policy =
  match
    NP.network_policy_with_account_binding
      connector.connector_network_policy policy
  with
  | None -> None
  | Some merged ->
      Some { connector with connector_network_policy = merged }

(* ChatGptRoutingAffinity: a connection-owned pin from the
   handshake's routing cookies, scoped to the same secure
   ChatGPT origin and endpoint path, expiry retained in its
   private jar. *)
type routing_affinity = {
  affinity_url : string;
  affinity_store : H.cloudflare_cookie_store;
}

let routing_affinity_from_response url headers =
  match H.chatgpt_cookie_url url with
  | None -> None
  | Some cookie_url ->
      let captured = H.capture_routing_cookies headers in
      if captured = [] then None
      else
        let store = H.cloudflare_cookie_store_new () in
        H.cloudflare_set_cookies store cookie_url captured;
        (match H.cloudflare_cookies store cookie_url with
        | None -> None
        | Some _ -> Some { affinity_url = cookie_url; affinity_store = store })

let routing_affinity_cookie_header affinity url =
  match H.chatgpt_cookie_url url with
  | None -> None
  | Some cookie_url -> (
      match (H.parse_url affinity.affinity_url, H.parse_url cookie_url) with
      | Some origin, Some target
        when origin.H.scheme = target.H.scheme
             && origin.H.host = target.H.host
             && origin.H.port = target.H.port
             && origin.H.path = target.H.path ->
          Option.map
            (fun value -> { value with H.header_sensitive = true })
            (H.cloudflare_cookies affinity.affinity_store cookie_url)
      | _ -> None)

let routing_affinity_merge_cookie_header affinity url existing =
  match routing_affinity_cookie_header affinity url with
  | None -> None
  | Some pin ->
      let parts =
        match existing with
        | None -> []
        | Some value ->
            String.split_on_char ';' value
            |> List.map String.trim
            |> List.filter (fun part ->
                   part <> ""
                   &&
                   match String.index_opt part '=' with
                   | Some i ->
                       not
                         (List.mem
                            (String.trim (String.sub part 0 i))
                            H.routing_cookie_names)
                   | None -> true)
      in
      Some
        {
          H.header_value =
            String.concat "; " (parts @ [ pin.H.header_value ]);
          H.header_sensitive = true;
        }

type connection = {
  connection_conn : conn;
  connection_permit : NP.network_permit;
  mutable connection_read_terminated : bool;
  connection_routing_affinity : routing_affinity option;
}

let connection_routing_affinity connection =
  connection.connection_routing_affinity

let connection_tcp_nodelay connection =
  connection.connection_conn.tcp_nodelay

let permit_denied permit =
  match NP.network_permit_check permit with
  | Ok () -> None
  | Error denied -> Some denied

(* Stream/Sink policy gate: revocation is observed by both
   directions independently; a revoked reader reports the
   denial once and then terminates. *)
let connection_recv connection =
  if connection.connection_read_terminated then Ok None
  else
    match permit_denied connection.connection_permit with
    | Some denied ->
        connection.connection_read_terminated <- true;
        Error (policy_connect_error denied)
    | None ->
        let message = recv_message connection.connection_conn in
        (match permit_denied connection.connection_permit with
        | Some denied ->
            connection.connection_read_terminated <- true;
            Error (policy_connect_error denied)
        | None -> Ok (Some message))

let connection_send_text connection text =
  match permit_denied connection.connection_permit with
  | Some denied -> Error (policy_connect_error denied)
  | None -> (
      try
        send_text connection.connection_conn text;
        Ok ()
      with Unix.Unix_error (err, _, _) ->
        Error
          {
            connect_message = Unix.error_message err;
            connect_status = None;
            connect_headers = [];
            connect_policy_denied = None;
          })

let connection_flush connection =
  match permit_denied connection.connection_permit with
  | Some denied -> Error (policy_connect_error denied)
  | None -> Ok ()

let connection_close connection =
  match permit_denied connection.connection_permit with
  | Some denied -> Error (policy_connect_error denied)
  | None ->
      close connection.connection_conn;
      Ok ()

(* Register a reader wakeup fired when the permit is revoked,
   independent of any writer observing it first. *)
let connection_register_read_wake connection wake =
  ignore
    (Thread.create
       (fun () ->
         let rec poll () =
           match permit_denied connection.connection_permit with
           | Some _ -> wake ()
           | None ->
               Thread.delay 0.005;
               poll ()
         in
         poll ())
       ())

let connector_trust connector =
  match connector.connector_tls_mode with
  | Explicit_codex_tls -> `Env
  | Rustls_ca_file path -> `Ca_file path
  | Tungstenite_default -> `System

(* An https proxy tunnel still builds Codex TLS under
   tungstenite-default mode (lib.rs new_with_tls_mode). *)
let connector_proxy_trust connector =
  match connector.connector_tls_mode with
  | Tungstenite_default -> `Env
  | _ -> connector_trust connector

let connector_connect_with_route connector ~url ~headers ~route
    ~loopback_direct =
  match H.parse_url url with
  | Some { H.scheme = "ws" | "wss"; host = Some _; _ } -> (
      match NP.network_policy_acquire connector.connector_network_policy url with
      | Error denied -> Error (policy_connect_error denied)
      | Ok permit ->
          let has_cookie =
            List.exists
              (fun (name, _) -> lower name = "cookie")
              headers
          in
          let headers =
            if has_cookie then headers
            else
              match
                H.factory_chatgpt_cookie_header connector.connector_factory
                  url
              with
              | Some cookies -> headers @ [ ("cookie", cookies.H.header_value) ]
              | None -> headers
          in
          (match
             connect_detailed_with ~url ~headers ~route_override:route
               ~nodelay:connector.connector_tcp_nodelay
               ~trust:(connector_trust connector)
               ~proxy_trust:(connector_proxy_trust connector)
               ~loopback_direct ()
           with
          | None ->
              Error
                {
                  connect_message = "invalid WebSocket URL";
                  connect_status = None;
                  connect_headers = [];
                  connect_policy_denied = None;
                }
          | Some (Ok (conn, response_headers)) -> (
              H.factory_store_chatgpt_response_cookies
                connector.connector_factory url response_headers;
              match permit_denied permit with
              | Some denied ->
                  conn.channel.N.close ();
                  Error (policy_connect_error denied)
              | None ->
                  Ok
                    ( {
                        connection_conn = conn;
                        connection_permit = permit;
                        connection_read_terminated = false;
                        connection_routing_affinity =
                          routing_affinity_from_response url
                            response_headers;
                      },
                      response_headers ))
          | Some (Error err) ->
              (* Rejected upgrades can refresh infrastructure
                 cookies too. *)
              if err.handshake_status <> None then
                H.factory_store_chatgpt_response_cookies
                  connector.connector_factory url err.handshake_headers;
              Error
                {
                  connect_message = err.handshake_message;
                  connect_status = err.handshake_status;
                  connect_headers = err.handshake_headers;
                  connect_policy_denied = None;
                }))
  | _ ->
      Error
        {
          connect_message = "invalid WebSocket URL";
          connect_status = None;
          connect_headers = [];
          connect_policy_denied = None;
        }

let connector_connect connector ~url ~headers =
  let route =
    H.resolve_proxy_route
      connector.connector_factory.H.outbound_proxy_policy url
  in
  connector_connect_with_route connector ~url ~headers ~route
    ~loopback_direct:false

(* connect_loopback_direct: validated loopback only, proxy
   settings never consulted, destination policy still applies. *)
let connector_connect_loopback_direct connector ~url ~headers =
  if not (is_loopback_destination url) then
    Error
      {
        connect_message =
          "direct WebSocket connections require a loopback destination";
        connect_status = None;
        connect_headers = [];
        connect_policy_denied = None;
      }
  else
    connector_connect_with_route connector ~url ~headers ~route:H.Direct
      ~loopback_direct:true
