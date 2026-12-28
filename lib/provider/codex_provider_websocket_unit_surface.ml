(* Provider unit-test surface, round fifteen websocket-client
   registry (16 of 18; the two subprocess wrappers are blocked,
   their in-process probe arms pin here).  See
   codex_provider_storage_unit_surface.ml for the round
   header.  Synthetic values only. *)

module A = Codex_auth
module J = Codex_json
module U = Codex_encoding_utilities
module H = Codex_http_client
module WS = Codex_websocket_client
module NP = Codex_provider_http_proxy_policy_execution_semantics
module F = Codex_engine_capability_frames

let registry_count = 16
let blocked_count = 2

let safe probe = try probe () with _ -> false

let temp_dir () =
  let dir = Filename.temp_file "occx-ut15-ws" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  dir

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let is_error = function Ok _ -> false | Error _ -> true

(* ---------- websocket-client servers ---------- *)

let listen_loopback () =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt fd Unix.SO_REUSEADDR true;
  Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen fd 16;
  let port =
    match Unix.getsockname fd with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listen"
  in
  (fd, port)

let free_port () =
  let fd, port = listen_loopback () in
  Unix.close fd;
  port

let write_all_fd fd text =
  let rec go off =
    if off < String.length text then
      go (off + Unix.write_substring fd text off (String.length text - off))
  in
  go 0

let read_head_fd fd =
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    let text = Buffer.contents buf in
    if contains text "\r\n\r\n" then text
    else
      let n = Unix.read fd chunk 0 (Bytes.length chunk) in
      if n = 0 then text
      else begin
        Buffer.add_subbytes buf chunk 0 n;
        go ()
      end
  in
  go ()

let header_of_head head name =
  String.split_on_char '\n' head
  |> List.find_map (fun line ->
         let line = String.trim line in
         match String.index_opt line ':' with
         | Some i
           when String.lowercase_ascii (String.trim (String.sub line 0 i))
                = name ->
             Some
               (String.trim
                  (String.sub line (i + 1) (String.length line - i - 1)))
         | _ -> None)

let handshake_reply head status extra_headers =
  if status = 101 then
    let accept =
      F.websocket_accept_key
        (Option.value (header_of_head head "sec-websocket-key") ~default:"")
    in
    "HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: \
     Upgrade\r\nsec-websocket-accept: "
    ^ accept ^ "\r\n"
    ^ String.concat ""
        (List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") extra_headers)
    ^ "\r\n"
  else
    Printf.sprintf "HTTP/1.1 %d Forbidden\r\ncontent-length: 0\r\n" status
    ^ String.concat ""
        (List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") extra_headers)
    ^ "\r\n"

let read_exact_fd fd n =
  let data = Bytes.create n in
  let rec go off =
    if off < n then
      let read = Unix.read fd data off (n - off) in
      if read = 0 then raise End_of_file else go (off + read)
  in
  go 0;
  Bytes.to_string data

let echo_one_frame read_fd out_fd =
  let head = read_exact_fd read_fd 2 in
  let len = Char.code head.[1] land 0x7f in
  let len =
    if len = 126 then
      let ext = read_exact_fd read_fd 2 in
      (Char.code ext.[0] lsl 8) lor Char.code ext.[1]
    else len
  in
  let masked = Char.code head.[1] land 0x80 <> 0 in
  let mask = if masked then read_exact_fd read_fd 4 else "" in
  let payload = read_exact_fd read_fd len in
  let payload =
    if masked then
      String.mapi
        (fun i c -> Char.chr (Char.code c lxor Char.code mask.[i mod 4]))
        payload
    else payload
  in
  let frame =
    if String.length payload < 126 then
      String.make 1 '\x81'
      ^ String.make 1 (Char.chr (String.length payload))
      ^ payload
    else
      String.make 1 '\x81' ^ String.make 1 (Char.chr 126)
      ^ String.make 1 (Char.chr (String.length payload lsr 8))
      ^ String.make 1 (Char.chr (String.length payload land 0xff))
      ^ payload
  in
  write_all_fd out_fd frame

let echo_server listener =
  Thread.create
    (fun () ->
      try
        let fd, _ = Unix.accept listener in
        let head = read_head_fd fd in
        write_all_fd fd (handshake_reply head 101 []);
        echo_one_frame fd fd;
        (try ignore (read_exact_fd fd 2) with _ -> ());
        Unix.close fd
      with _ -> ())
    ()

let pump_fd from_fd to_fd =
  Thread.create
    (fun () ->
      try
        let chunk = Bytes.create 16384 in
        let rec go () =
          let n = Unix.read from_fd chunk 0 (Bytes.length chunk) in
          if n > 0 then begin
            ignore (Unix.write to_fd chunk 0 n);
            go ()
          end
        in
        go ()
      with _ -> ();
      try Unix.shutdown to_fd Unix.SHUTDOWN_SEND with _ -> ())
    ()

let with_env vars body =
  let saved =
    List.map (fun (name, _) -> (name, Sys.getenv_opt name)) vars
  in
  List.iter (fun (name, value) -> Unix.putenv name value) vars;
  let result = try body () with exn -> List.iter (fun (n, v) -> Unix.putenv n (Option.value v ~default:"")) saved; raise exn in
  List.iter
    (fun (name, value) -> Unix.putenv name (Option.value value ~default:""))
    saved;
  result

let clear_proxy_env =
  [
    ("HTTP_PROXY", ""); ("http_proxy", ""); ("HTTPS_PROXY", "");
    ("https_proxy", ""); ("ALL_PROXY", ""); ("all_proxy", "");
    ("NO_PROXY", ""); ("no_proxy", "");
  ]

(* Self-signed localhost/ChatGPT-host certificate via openssl. *)
let tls_material =
  lazy
    (let dir = temp_dir () in
     let cert = Filename.concat dir "cert.pem" in
     let key = Filename.concat dir "key.pem" in
     let devnull =
       Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0o600
     in
     let pid =
       Unix.create_process "openssl"
         [|
           "openssl"; "req"; "-x509"; "-newkey"; "rsa:2048"; "-nodes";
           "-keyout"; key; "-out"; cert; "-days"; "1"; "-subj";
           "/CN=localhost"; "-addext";
           "subjectAltName=DNS:localhost,DNS:websocket-cookie-test.chatgpt.com,DNS:other-websocket-cookie-test.chatgpt.com,DNS:api.openai.com";
         |]
         Unix.stdin devnull devnull
     in
     (match Unix.waitpid [] pid with
     | _, Unix.WEXITED 0 -> ()
     | _ -> failwith "openssl req");
     (cert, key))

(* openssl s_server terminating TLS; plaintext on its pipes. *)
let spawn_tls_server port =
  let cert, key = Lazy.force tls_material in
  let stdin_r, stdin_w = Unix.pipe () in
  let stdout_r, stdout_w = Unix.pipe () in
  let pid =
    Unix.create_process "openssl"
      [|
        "openssl"; "s_server"; "-accept"; string_of_int port; "-cert"; cert;
        "-key"; key; "-quiet"; "-naccept"; "1";
      |]
      stdin_r stdout_w
      (Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0o600)
  in
  Unix.close stdin_r;
  Unix.close stdout_w;
  (* Wait until the listen socket exists; a probe connection
     would consume the single accept. *)
  let hex_port = Printf.sprintf ":%04X " port in
  let listening () =
    List.exists
      (fun path ->
        try
          let ic = open_in path in
          let rec go () =
            match input_line ic with
            | line ->
                if contains line hex_port && contains line " 0A " then begin
                  close_in ic;
                  true
                end
                else go ()
            | exception End_of_file ->
                close_in ic;
                false
          in
          go ()
        with Sys_error _ -> false)
      [ "/proc/net/tcp"; "/proc/net/tcp6" ]
  in
  let deadline = Unix.gettimeofday () +. 5.0 in
  while (not (listening ())) && Unix.gettimeofday () < deadline do
    Thread.delay 0.01
  done;
  (pid, stdin_w, stdout_r)

let tls_echo_server () =
  let port = free_port () in
  let pid, stdin_w, stdout_r = spawn_tls_server port in
  let thread =
    Thread.create
      (fun () ->
        try
          let head = read_head_fd stdout_r in
          write_all_fd stdin_w (handshake_reply head 101 []);
          echo_one_frame stdout_r stdin_w;
          Thread.delay 0.2
        with _ -> ())
      ()
  in
  (port, pid, thread)

let tls_close_server () =
  let port = free_port () in
  let pid, stdin_w, stdout_r = spawn_tls_server port in
  let thread =
    Thread.create
      (fun () ->
        try
          let head = read_head_fd stdout_r in
          write_all_fd stdin_w (handshake_reply head 101 []);
          (* close frame, code 1000 *)
          write_all_fd stdin_w "\x88\x02\x03\xe8";
          Thread.delay 0.2
        with _ -> ())
      ()
  in
  (port, pid, thread)

let connector_for ?policy tls_mode =
  match
    WS.connector_new ?policy
      (H.http_client_factory H.Reqwest_default)
      tls_mode
  with
  | Ok connector -> connector
  | Error message -> failwith message

let echo_roundtrip connector url text =
  match WS.connector_connect connector ~url ~headers:[] with
  | Ok (connection, _) ->
      let sent = WS.connection_send_text connection text in
      let received = WS.connection_recv connection in
      let nodelay = WS.connection_tcp_nodelay connection in
      ignore (WS.connection_close connection);
      (sent = Ok () && received = Ok (Some (WS.Text text)), nodelay)
  | Error _ -> (false, false)

(* Proxy CONNECT tunnel to a TLS echo target; returns the
   recorded CONNECT request line.  With proxy_tls the CONNECT
   itself runs inside TLS to the proxy. *)
let proxy_tunnels_secure proxy_tls no_proxy =
  let cert, _ = Lazy.force tls_material in
  let target_port, _target_pid, _target_thread = tls_echo_server () in
  let proxy_listener, proxy_port = listen_loopback () in
  let connect_line = ref "" in
  let proxy_thread =
    Thread.create
      (fun () ->
        try
          let client, _ = Unix.accept proxy_listener in
          let read_fd, write_fd, relay_client =
            if proxy_tls then begin
              let tls_port = free_port () in
              let _pid, stdin_w, stdout_r = spawn_tls_server tls_port in
              (match
                 WS.connect_tcp_host ~host:"127.0.0.1" ~port:tls_port ()
               with
              | Ok upstream ->
                  ignore (pump_fd client upstream);
                  ignore (pump_fd upstream client)
              | Error _ -> ());
              (stdout_r, stdin_w, client)
            end
            else (client, client, client)
          in
          ignore relay_client;
          let head = read_head_fd read_fd in
          connect_line :=
            (match String.split_on_char '\n' head with
            | line :: _ -> String.trim line
            | [] -> "");
          write_all_fd write_fd "HTTP/1.1 200 Connection Established\r\n\r\n";
          (* Relay the tunnel to the TLS target. *)
          match WS.connect_tcp_host ~host:"127.0.0.1" ~port:target_port () with
          | Ok target ->
              if proxy_tls then begin
                ignore (pump_fd read_fd target);
                ignore (pump_fd target write_fd);
                Thread.delay 2.0
              end
              else begin
                ignore (pump_fd client target);
                ignore (pump_fd target client);
                Thread.delay 2.0
              end
          | Error _ -> ()
        with _ -> ())
      ()
  in
  ignore proxy_thread;
  let connector = connector_for (WS.Rustls_ca_file cert) in
  let url = Printf.sprintf "wss://localhost:%d/v1/responses" target_port in
  let proxy_url =
    Printf.sprintf "%s://localhost:%d"
      (if proxy_tls then "https" else "http")
      proxy_port
  in
  let outcome =
    match
      WS.connector_connect_with_route connector ~url ~headers:[]
        ~route:(H.Proxy { url = proxy_url; no_proxy })
        ~loopback_direct:false
    with
    | Ok (connection, _) ->
        let ok =
          WS.connection_send_text connection "probe" = Ok ()
          && WS.connection_recv connection = Ok (Some (WS.Text "probe"))
        in
        ignore (WS.connection_close connection);
        ok
    | Error _ -> false
  in
  Unix.close proxy_listener;
  (outcome, !connect_line, target_port)

let websocket_probes =
  [
    ( "public_connector_uses_factory_and_exposes_stream_and_sink",
      safe (fun () ->
          with_env clear_proxy_env (fun () ->
              let listener, port = listen_loopback () in
              let server = echo_server listener in
              let connector = connector_for WS.Explicit_codex_tls in
              let url =
                Printf.sprintf "ws://localhost:%d/v1/responses" port
              in
              let ok, nodelay = echo_roundtrip connector url "hello" in
              Thread.join server;
              Unix.close listener;
              ok && not nodelay)) );
    ( "public_connector_enables_tcp_nodelay_when_requested",
      safe (fun () ->
          with_env clear_proxy_env (fun () ->
              let listener, port = listen_loopback () in
              let server = echo_server listener in
              let connector =
                WS.connector_with_tcp_nodelay
                  (connector_for WS.Explicit_codex_tls)
              in
              let url =
                Printf.sprintf "ws://localhost:%d/v1/responses" port
              in
              let ok, nodelay =
                echo_roundtrip connector url "latency-sensitive"
              in
              Thread.join server;
              Unix.close listener;
              ok && nodelay)) );
    ( "tungstenite_default_tls_mode_subprocess_probe",
      safe (fun () ->
          with_env
            (clear_proxy_env
            @ [
                ("CODEX_CA_CERTIFICATE",
                 "/codex-websocket-client-nonexistent-custom-ca.pem");
                ("SSL_CERT_FILE", "");
              ])
            (fun () ->
              let listener, port = listen_loopback () in
              let server = echo_server listener in
              let explicit_rejected =
                is_error
                  (WS.connector_new
                     (H.http_client_factory H.Reqwest_default)
                     WS.Explicit_codex_tls)
              in
              let connector = connector_for WS.Tungstenite_default in
              let url =
                Printf.sprintf "ws://127.0.0.1:%d/v1/responses" port
              in
              let ok, _ =
                echo_roundtrip connector url "Tungstenite default TLS"
              in
              Thread.join server;
              Unix.close listener;
              explicit_rejected && ok)) );
    ( "direct_route_connects_secure_websocket",
      safe (fun () ->
          let cert, _ = Lazy.force tls_material in
          let port, _pid, _thread = tls_close_server () in
          let connector =
            WS.connector_with_tcp_nodelay
              (connector_for (WS.Rustls_ca_file cert))
          in
          let url = Printf.sprintf "wss://localhost:%d/v1/responses" port in
          match
            WS.connector_connect_with_route connector ~url ~headers:[]
              ~route:H.Direct ~loopback_direct:false
          with
          | Ok (connection, _) ->
              let received = WS.connection_recv connection in
              WS.close connection.WS.connection_conn;
              received = Ok (Some (WS.Closed 1000))
          | Error _ -> false) );
    ( "http_proxy_tunnels_secure_websocket_before_handshake",
      safe (fun () ->
          let ok, line, target_port = proxy_tunnels_secure false None in
          ok
          && line
             = Printf.sprintf "CONNECT localhost:%d HTTP/1.1" target_port) );
    ( "https_proxy_tunnels_secure_websocket_before_handshake",
      safe (fun () ->
          let ok, line, target_port = proxy_tunnels_secure true None in
          ok
          && line
             = Printf.sprintf "CONNECT localhost:%d HTTP/1.1" target_port) );
    ( "no_proxy_subprocess_probe",
      safe (fun () ->
          (* Bypass arm: NO_PROXY matches, proxy never dialed. *)
          let listener, port = listen_loopback () in
          let server = echo_server listener in
          let proxy_listener, proxy_port = listen_loopback () in
          let connector = connector_for WS.Explicit_codex_tls in
          let url = Printf.sprintf "ws://127.0.0.1:%d/v1/responses" port in
          let bypass =
            match
              WS.connector_connect_with_route connector ~url ~headers:[]
                ~route:
                  (H.Proxy
                     {
                       url = Printf.sprintf "http://127.0.0.1:%d" proxy_port;
                       no_proxy = Some "127.0.0.1";
                     })
                ~loopback_direct:false
            with
            | Ok (connection, _) ->
                let ok =
                  WS.connection_send_text connection "probe" = Ok ()
                  && WS.connection_recv connection
                     = Ok (Some (WS.Text "probe"))
                in
                ignore (WS.connection_close connection);
                ok
            | Error _ -> false
          in
          Thread.join server;
          Unix.close listener;
          Unix.close proxy_listener;
          (* Non-matching NO_PROXY over http and https proxies. *)
          let ok_http, line_http, target_http =
            proxy_tunnels_secure false (Some "unrelated.example")
          in
          let ok_https, line_https, target_https =
            proxy_tunnels_secure true (Some "unrelated.example")
          in
          bypass && ok_http && ok_https
          && line_http
             = Printf.sprintf "CONNECT localhost:%d HTTP/1.1" target_http
          && line_https
             = Printf.sprintf "CONNECT localhost:%d HTTP/1.1" target_https) );
    ( "https_proxy_defaults_to_port_443_and_preserves_explicit_port",
      safe (fun () ->
          WS.proxy_endpoint_parse "https://proxy.example"
          = Ok
              {
                WS.proxy_scheme = "http";
                WS.proxy_host = "proxy.example";
                WS.proxy_port = 443;
                WS.proxy_tls = true;
                WS.proxy_auth = None;
              }
          && WS.proxy_endpoint_parse "https://proxy.example:8443"
             = Ok
                 {
                   WS.proxy_scheme = "http";
                   WS.proxy_host = "proxy.example";
                   WS.proxy_port = 8443;
                   WS.proxy_tls = true;
                   WS.proxy_auth = None;
                 }
          (* Negative: invalid input is redacted, socks unsupported. *)
          && WS.proxy_endpoint_parse "https://user:secret@"
             = Error "invalid proxy config: <redacted>"
          && WS.proxy_endpoint_parse "socks5://proxy.example:1080"
             = Error "unsupported proxy scheme") );
    ( "happy_eyeballs_does_not_wait_for_stalled_preferred_family",
      safe (fun () ->
          let stalled =
            Unix.ADDR_INET (Unix.inet_addr_of_string "2001:db8::1", 443)
          in
          let reachable =
            Unix.ADDR_INET (Unix.inet_addr_of_string "127.0.0.1", 443)
          in
          let reachable_r, reachable_w = Unix.pipe () in
          let started = Unix.gettimeofday () in
          let outcome =
            WS.connect_happy_eyeballs [ stalled; reachable ] (fun address ->
                if address = stalled then begin
                  Thread.delay 5.0;
                  Error "stalled"
                end
                else Ok reachable_r)
          in
          let elapsed = Unix.gettimeofday () -. started in
          Unix.close reachable_w;
          outcome = Ok reachable_r && elapsed < 1.0) );
    ( "loopback_direct_drops_non_loopback_resolved_addresses",
      safe (fun () ->
          let loopback =
            Unix.ADDR_INET (Unix.inet_addr_of_string "127.0.0.1", 8080)
          in
          let remote =
            Unix.ADDR_INET (Unix.inet_addr_of_string "192.0.2.1", 8080)
          in
          WS.loopback_addresses [ remote; loopback ] = Ok [ loopback ]) );
    ( "loopback_direct_rejects_localhost_resolution_without_loopback_addresses",
      safe (fun () ->
          let remote =
            Unix.ADDR_INET (Unix.inet_addr_of_string "192.0.2.1", 8080)
          in
          match WS.loopback_addresses [ remote ] with
          | Error (kind, _) -> kind = "PermissionDenied"
          | Ok _ -> false) );
    ( "routed_tcp_connections_only_enable_nodelay_when_requested",
      safe (fun () ->
          let listener, port = listen_loopback () in
          let accept_thread =
            Thread.create
              (fun () ->
                for _ = 1 to 2 do
                  try
                    let fd, _ = Unix.accept listener in
                    Thread.delay 0.3;
                    Unix.close fd
                  with _ -> ()
                done)
              ()
          in
          let outcome =
            match
              ( WS.connect_tcp_host ~host:"127.0.0.1" ~port (),
                WS.connect_tcp_host ~nodelay:true ~host:"127.0.0.1" ~port () )
            with
            | Ok default_fd, Ok low_latency_fd ->
                let ok =
                  not (WS.tcp_nodelay_of_fd default_fd)
                  && WS.tcp_nodelay_of_fd low_latency_fd
                in
                Unix.close default_fd;
                Unix.close low_latency_fd;
                ok
            | _ -> false
          in
          Thread.join accept_thread;
          Unix.close listener;
          outcome) );
    ( "recognizes_loopback_websocket_destinations",
      safe (fun () ->
          List.for_all WS.is_loopback_destination
            [
              "ws://localhost:8080"; "ws://LOCALHOST:8080";
              "ws://127.0.0.1:8080"; "ws://[::1]:8080";
            ]) );
    ( "rejects_non_loopback_websocket_destinations",
      safe (fun () ->
          List.for_all
            (fun url -> not (WS.is_loopback_destination url))
            [
              "ws://relay.example:8080"; "ws://192.0.2.1:8080";
              "ws://[2001:db8::1]:8080"; "/missing-host";
            ]
          (* connect_loopback_direct fails closed before dialing. *)
          &&
          let connector = connector_for WS.Explicit_codex_tls in
          match
            WS.connector_connect_loopback_direct connector
              ~url:"ws://relay.example:8080/" ~headers:[]
          with
          | Error error ->
              error.WS.connect_message
              = "direct WebSocket connections require a loopback destination"
          | Ok _ -> false) );
  ]

(* ---------- cookie_tests.rs + network_policy_tests.rs ---------- *)

let cookie_probe =
  ( "websocket_handshakes_share_routing_cookies_and_respect_cookie_scope",
    safe (fun () ->
        let cert, _ = Lazy.force tls_material in
        let host = "websocket-cookie-test.chatgpt.com" in
        let other_host = "other-websocket-cookie-test.chatgpt.com" in
        let parent_url =
          Printf.sprintf "wss://%s/backend-api/codex/responses" host
        in
        let review_url =
          Printf.sprintf "wss://%s/backend-api/codex/guardian" host
        in
        let requests =
          [
            (parent_url, None);
            (review_url, None);
            (review_url, Some "explicit=keep");
            (Printf.sprintf "wss://%s/outside" host, None);
            ( Printf.sprintf "wss://%s/backend-api/codex/responses"
                other_host,
              None );
            ("wss://api.openai.com/v1/responses", None);
            ("wss://api.openai.com/v1/responses", None);
            (Printf.sprintf "ws://%s/backend-api/codex/responses" host, None);
            (review_url, None);
            (review_url, None);
            (review_url, None);
            (parent_url, None);
          ]
        in
        let responses =
          [
            ( 101,
              [
                "__oailb=west; Path=/backend-api; Secure; HttpOnly";
                "__cflb=west; Path=/backend-api; Secure; HttpOnly";
                "chatgpt_session=never-store; Path=/; Secure";
              ] );
            ( 403,
              [
                "__oailb=east; Path=/backend-api; Secure";
                "__cflb=east; Path=/backend-api; Secure";
              ] );
            (101, []);
            (101, []);
            (101, []);
            (101, [ "__oailb=untrusted; Path=/; Secure" ]);
            (101, []);
            (101, [ "__oailb=insecure; Path=/backend-api" ]);
            (101, []);
            ( 101,
              [
                "__oailb=; Path=/backend-api; Max-Age=0; Secure";
                "__cflb=; Path=/backend-api; Max-Age=0; Secure";
              ] );
            (101, []);
            (101, []);
          ]
        in
        let secure =
          List.map
            (fun (url, _) ->
              String.length url >= 4 && String.sub url 0 4 = "wss:")
            requests
        in
        let listener, proxy_port = listen_loopback () in
        let received = ref [] in
        let server =
          Thread.create
            (fun () ->
              try
                List.iter2
                  (fun (status, cookies) is_secure ->
                    let client, _ = Unix.accept listener in
                    let connect_head = read_head_fd client in
                    ignore connect_head;
                    write_all_fd client
                      "HTTP/1.1 200 Connection Established\r\n\r\n";
                    let read_fd, write_fd, cleanup =
                      if is_secure then begin
                        let tls_port = free_port () in
                        let _pid, stdin_w, stdout_r =
                          spawn_tls_server tls_port
                        in
                        (match
                           WS.connect_tcp_host ~host:"127.0.0.1"
                             ~port:tls_port ()
                         with
                        | Ok upstream ->
                            ignore (pump_fd client upstream);
                            ignore (pump_fd upstream client)
                        | Error _ -> ());
                        (stdout_r, stdin_w, fun () -> ())
                      end
                      else (client, client, fun () -> Unix.close client)
                    in
                    let head = read_head_fd read_fd in
                    received := header_of_head head "cookie" :: !received;
                    write_all_fd write_fd
                      (handshake_reply head status
                         (List.map (fun c -> ("set-cookie", c)) cookies));
                    Thread.delay 0.1;
                    cleanup ())
                  responses secure
              with _ -> ())
            ()
        in
        let proxy_url = Printf.sprintf "http://127.0.0.1:%d" proxy_port in
        let parent_affinity = ref None in
        let last = List.length requests - 1 in
        let statuses =
          List.mapi
            (fun index (url, explicit_cookie) ->
              (* Separate connector/factory instances still see
                 the shared routing cookie. *)
              let connector = connector_for (WS.Rustls_ca_file cert) in
              let headers =
                match explicit_cookie with
                | Some cookie -> [ ("cookie", cookie) ]
                | None -> []
              in
              let headers =
                if index = last then
                  match !parent_affinity with
                  | Some affinity -> (
                      match
                        WS.routing_affinity_cookie_header affinity url
                      with
                      | Some pin -> [ ("cookie", pin.H.header_value) ]
                      | None -> headers)
                  | None -> headers
                else headers
              in
              match
                WS.connector_connect_with_route connector ~url ~headers
                  ~route:(H.Proxy { url = proxy_url; no_proxy = None })
                  ~loopback_direct:false
              with
              | Ok (connection, _) ->
                  if index = 0 then
                    parent_affinity :=
                      WS.connection_routing_affinity connection
                  else if
                    WS.connection_routing_affinity connection <> None
                  then
                    failwith "later handshake captured a routing pin";
                  WS.close connection.WS.connection_conn;
                  101
              | Error error -> Option.value error.WS.connect_status ~default:0)
            requests
        in
        Thread.join server;
        Unix.close listener;
        let normalized =
          List.rev !received
          |> List.map
               (Option.map (fun value ->
                    String.split_on_char ';' value
                    |> List.map String.trim
                    |> List.sort String.compare
                    |> String.concat "; "))
        in
        statuses = List.map fst responses
        && !parent_affinity <> None
        && normalized
           = [
               None;
               Some "__cflb=west; __oailb=west";
               Some "explicit=keep";
               None;
               None;
               None;
               None;
               None;
               Some "__cflb=east; __oailb=east";
               Some "__cflb=east; __oailb=east";
               None;
               Some "__cflb=west; __oailb=west";
             ]) )

let network_policy_probe =
  ( "revocation_wakes_split_reader_and_survives_writer_observing_it_first",
    safe (fun () ->
        with_env clear_proxy_env (fun () ->
            let listener, port = listen_loopback () in
            let server =
              Thread.create
                (fun () ->
                  try
                    let fd, _ = Unix.accept listener in
                    let head = read_head_fd fd in
                    write_all_fd fd (handshake_reply head 101 []);
                    Thread.delay 2.0;
                    Unix.close fd
                  with _ -> ())
                ()
            in
            ignore server;
            let controller = NP.network_policy_controller_default () in
            let policy = NP.controller_policy controller in
            let published =
              NP.controller_publish controller
                (NP.network_policy_revision policy)
                NP.Destination_unrestricted
            in
            let connector =
              connector_for ~policy WS.Explicit_codex_tls
            in
            let url = Printf.sprintf "ws://127.0.0.1:%d/" port in
            match WS.connector_connect connector ~url ~headers:[] with
            | Error _ -> false
            | Ok (connection, _) ->
                let wake = ref false in
                WS.connection_register_read_wake connection (fun () ->
                    wake := true);
                let flushed_before =
                  WS.connection_flush connection = Ok ()
                in
                NP.network_policy_invalidate policy;
                let deadline = Unix.gettimeofday () +. 2.0 in
                while (not !wake) && Unix.gettimeofday () < deadline do
                  Thread.delay 0.01
                done;
                let writer_denied =
                  match WS.connection_flush connection with
                  | Error error -> WS.network_policy_denial error <> None
                  | Ok () -> false
                in
                let reader_denied =
                  match WS.connection_recv connection with
                  | Error error -> WS.network_policy_denial error <> None
                  | Ok _ -> false
                in
                let reader_terminated =
                  WS.connection_recv connection = Ok None
                in
                WS.close connection.WS.connection_conn;
                Unix.close listener;
                published && flushed_before && !wake && writer_denied
                && reader_denied && reader_terminated)) )

let extra_probes =
  [
    ( "extra_loopback_direct_connects_without_proxy",
      safe (fun () ->
          with_env
            (clear_proxy_env
            @ [ ("HTTP_PROXY", "http://127.0.0.1:1") ])
            (fun () ->
              let listener, port = listen_loopback () in
              let server = echo_server listener in
              let connector = connector_for WS.Explicit_codex_tls in
              let url =
                Printf.sprintf "ws://localhost:%d/v1/responses" port
              in
              let outcome =
                match
                  WS.connector_connect_loopback_direct connector ~url
                    ~headers:[]
                with
                | Ok (connection, _) ->
                    let ok =
                      WS.connection_send_text connection "direct" = Ok ()
                      && WS.connection_recv connection
                         = Ok (Some (WS.Text "direct"))
                    in
                    ignore (WS.connection_close connection);
                    ok
                | Error _ -> false
              in
              Thread.join server;
              Unix.close listener;
              outcome)) );
    ( "extra_affinity_pin_never_crosses_endpoint",
      safe (fun () ->
          match
            WS.routing_affinity_from_response
              "wss://websocket-cookie-test.chatgpt.com/backend-api/codex/responses"
              [ ("set-cookie", "__oailb=west; Path=/backend-api; Secure") ]
          with
          | None -> false
          | Some affinity ->
              WS.routing_affinity_cookie_header affinity
                "wss://websocket-cookie-test.chatgpt.com/backend-api/codex/guardian"
              = None
              && WS.routing_affinity_cookie_header affinity
                   "ws://websocket-cookie-test.chatgpt.com/backend-api/codex/responses"
                 = None
              && WS.routing_affinity_merge_cookie_header affinity
                   "wss://websocket-cookie-test.chatgpt.com/backend-api/codex/responses"
                   (Some "__oailb=stale; other=keep")
                 <> None) );
  ]

let probes = websocket_probes @ [ cookie_probe; network_policy_probe ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
