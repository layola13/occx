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

type conn = {
  channel : N.channel;
  mutable buf : string;
  mutable closed : int option;
  mutable close_reason : string;
  mutable close_sent : bool;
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

let route_of url (u : H.url_parts) =
  match H.resolve_proxy_route H.Respect_system_proxy url with
  | H.Direct | H.Transport_default -> Some Direct
  | H.Proxy { url = proxy_url; no_proxy } -> (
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
        | Some
            { H.scheme = "socks4" | "socks5" | "socks5h"; host = Some _; _ } ->
            Some Unsupported_proxy
        | Some { H.scheme = "socks"; host = Some _; _ } -> Some Direct
        | _ -> None)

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
            })
  | Some status, response_headers ->
      Error
        {
          handshake_message = Printf.sprintf "HTTP error: %d" status;
          handshake_status = Some status;
          handshake_headers = response_headers;
        }
  | None, response_headers ->
      Error
        {
          handshake_message = "websocket handshake: invalid response head";
          handshake_status = None;
          handshake_headers = response_headers;
        }

let handshake conn (u : H.url_parts) ~headers =
  match handshake_detailed conn u ~headers with
  | Ok headers -> Ok headers
  | Error err -> Error err.handshake_message

let connect_detailed ~url ~headers =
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
      match route_of url u with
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
              (try
                 let channel, via_proxy =
                   match (scheme, route) with
                   | "ws", Direct ->
                       (N.socket_channel
                          (N.connect_tcp ~host ~port),
                        None)
                   | "ws", Http_proxy proxy ->
                       let proxy_host =
                         Option.value proxy.H.host ~default:""
                       in
                       let proxy_port =
                         Option.value proxy.H.port ~default:80
                       in
                       ( N.socket_channel
                           (N.connect_tcp ~host:proxy_host
                              ~port:proxy_port),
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
                           ~alpn:"http/1.1" (),
                         Some proxy )
                   | "wss", Direct ->
                       ( N.openssl_channel ~host ~port
                           ~route:N.Direct ~alpn:"http/1.1" (),
                         None )
                   | "wss", Http_proxy proxy ->
                       ( N.openssl_channel ~host ~port
                           ~route:(N.Http_proxy proxy)
                           ~alpn:"http/1.1" (),
                         None )
                   | "wss", Https_proxy proxy ->
                       ( N.openssl_channel ~host ~port
                           ~route:(N.Https_proxy proxy)
                           ~alpn:"http/1.1" (),
                         None )
                   | ("ws" | "wss"), Unsupported_proxy ->
                       (* tungstenite ProxyConfig rejects socks
                          schemes (UnsupportedProxyScheme,
                          dialer.rs ProxyEndpoint::parse) *)
                       raise N.Connect_failed
                   | _ -> raise N.Connect_failed
                 in
                 let conn =
                   { channel; buf = ""; closed = None;
                     close_reason = ""; close_sent = false }
                 in
                 let detailed_error message =
                   {
                     handshake_message = message;
                     handshake_status = None;
                     handshake_headers = [];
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
                    }
              | N.Connect_failed ->
                  Error
                    {
                      handshake_message = "error sending request";
                      handshake_status = None;
                      handshake_headers = [];
                    }
              | Eof ->
                  Error
                    {
                      handshake_message =
                        "connection closed during handshake";
                      handshake_status = None;
                      handshake_headers = [];
                    }
              | Unix.Unix_error (err, _, _) ->
                  Error
                    {
                      handshake_message = Unix.error_message err;
                      handshake_status = None;
                      handshake_headers = [];
                    }))
  | _ -> None

(* ---------- frames ---------- *)

let send_frame conn ~opcode payload =
  if not (List.mem opcode [ 0; 1; 2; 8; 9; 10 ]) then
    invalid_arg "websocket send_frame: reserved opcode";
  if opcode >= 8 && String.length payload > 125 then
    invalid_arg "websocket send_frame: control frame over 125 bytes";
  let mask = U.random_bytes 4 in
  let len = String.length payload in
  let header = Buffer.create 14 in
  Buffer.add_char header (Char.chr (0x80 lor opcode));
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
      conn.closed <- Some code;
      (* tungstenite answers a protocol failure with a
         close frame carrying the failure code *)
      send_close_frame conn
        (String.make 1 (Char.chr (code lsr 8))
        ^ String.make 1 (Char.chr (code land 0xff)));
      Closed code
  | Message_too_large ->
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
