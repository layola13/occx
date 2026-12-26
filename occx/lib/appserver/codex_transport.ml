(* app-server transports (T8 second pass), transcribed from
   app-server-transport/src/transport/{mod,stdio,unix_socket,
   websocket}.rs + outgoing_message.rs + connection_auth.rs surface.
   - AppServerTransport::from_listen_url wording verbatim, incl.
     unix:// (CODEX_HOME control socket) and ws://IP:PORT parsing.
   - stdio: NDJSON, undecodable lines dropped
     (parse_incoming_message), CHANNEL_CAPACITY 128, overload
     -32001 "Server overloaded; retry later."
   - unix socket: WebSocket acceptance per connection
     (control socket, mode 0o600).
   - websocket: RFC6455 upgrade, Origin header -> 403, /readyz +
     /healthz -> 200, non-loopback without auth refused (wording
     verbatim), ping->pong, binary dropped, text = one JSONRPC
     message per frame.
   Reuse note: frame codec + base64 + handshake shape carried from
   ococ lib/websocket.ml (no opencode semantics, lion criterion
   passes); its Project_id.sha1_hex dependency is replaced by the
   local SHA-1 below (new write: ococ sha1 lives in the main lib,
   CONTRACT section 6 forbids the dune dependency).  sqrequest
   WebSocket is a client transport, not a listener, so not reused.
   Permissions_history round: zstd negotiation/limits/stats + connection-auth
   generation at the end of this file; ws-auth capability/
   signed-bearer validation in codex_appserver_permissions_history_account_semantics.ml (Ws_auth); zstd byte
   codec needs libzstd FFI (integrator).  Remaining: remote-
   control transport (codex_appserver_permissions_history_account_semantics.ml state machine), daemon
   control socket shutdown protocol, concurrent multi-connection
   writer queues (sequential accept here). *)

module J = Codex_json
module R = Codex_rpc

let channel_capacity = 128
let websocket_outbound_channel_capacity = 32 * 1024
let max_decompressed_message_size = 64 lsl 20
let default_listen_url = "stdio://"
let control_socket_dir_name = "app-server-control"
let control_socket_file_name = "app-server-control.sock"
let startup_lock_file_name = "app-server-startup.lock"
let daemon_recovery_file_name = "loaded-threads.json"

let daemon_recovery_file_path codex_home =
  Filename.concat
    (Filename.concat codex_home "app-server-daemon")
    daemon_recovery_file_name

let app_server_control_socket_path codex_home =
  Filename.concat
    (Filename.concat codex_home control_socket_dir_name)
    control_socket_file_name

let app_server_startup_lock_path codex_home =
  Filename.concat
    (Filename.concat codex_home control_socket_dir_name)
    startup_lock_file_name

type transport =
  | Stdio
  | Unix_socket of string
  | Web_socket of string * int (* ip, port *)
  | Off

let is_loopback ip =
  ip = "127.0.0.1" || ip = "::1" || ip = "localhost"
  || (String.length ip > 4 && String.sub ip 0 4 = "127.")

let transport_of_listen_url ~codex_home listen_url =
  if listen_url = default_listen_url then Ok Stdio
  else if listen_url = "off" then Ok Off
  else if
    String.length listen_url >= 7 && String.sub listen_url 0 7 = "unix://"
  then
    let raw = String.sub listen_url 7 (String.length listen_url - 7) in
    if raw = "" then
      match codex_home with
      | Some home -> Ok (Unix_socket (app_server_control_socket_path home))
      | None ->
          Error
            (Printf.sprintf
               "invalid unix socket --listen URL `%s`; failed to resolve \
                socket path: failed to resolve CODEX_HOME: CODEX_HOME is \
                not set"
               listen_url)
    else
      Ok
        (Unix_socket
           (if Filename.is_relative raw then
              Filename.concat (Sys.getcwd ()) raw
            else raw))
  else if
    String.length listen_url >= 5 && String.sub listen_url 0 5 = "ws://"
  then
    let addr = String.sub listen_url 5 (String.length listen_url - 5) in
    match String.rindex_opt addr ':' with
    | Some i -> (
        let ip = String.sub addr 0 i in
        let port_s =
          String.sub addr (i + 1) (String.length addr - i - 1)
        in
        match int_of_string_opt port_s with
        | Some port when ip <> "" && port >= 0 && port <= 65535 ->
            Ok (Web_socket (ip, port))
        | _ ->
            Error
              (Printf.sprintf
                 "invalid websocket --listen URL `%s`; expected \
                  `ws://IP:PORT`"
                 listen_url))
    | None ->
        Error
          (Printf.sprintf
             "invalid websocket --listen URL `%s`; expected `ws://IP:PORT`"
             listen_url)
  else
    Error
      (Printf.sprintf
         "unsupported --listen URL `%s`; expected `stdio://`, `unix://`, \
          `unix://PATH`, `ws://IP:PORT`, or `off`"
         listen_url)

type handler = R.message -> R.message list

(* parse_incoming_message: undecodable payloads are dropped. *)
let parse_incoming payload =
  match J.parse_preserving_duplicates payload with
  | Error _ -> None
  | Ok json -> R.message_of_json json

let overload_error id =
  R.Error_message
    {
      id;
      error =
        {
          R.code = R.overloaded_error_code;
          message = "Server overloaded; retry later.";
          data = None;
        };
    }

(* ServerNotificationEnvelope { method, params?, emittedAtMs }
   (common.rs): notifications on transports carry emittedAtMs. *)
let envelope_json message =
  match message with
  | R.Notification { method_; params } ->
      let fields = [ ("method", J.String method_) ] in
      let fields =
        match params with
        | Some p -> fields @ [ ("params", p) ]
        | None -> fields
      in
      J.Object
        (fields
        @ [
            ( "emittedAtMs",
              J.Number
                (Int64.to_string
                   (Int64.of_float (Unix.gettimeofday () *. 1000.0))) );
          ])
  | other -> R.message_to_json other

(* ---------- stdio / unix NDJSON ---------- *)

(* Client approval channel (bespoke_event_handling.rs): while a
   turn runs synchronously inside the handler, an approval ask
   writes the server request (item/commandExecution/
   requestApproval etc.) and reads lines until the matching
   response arrives; unrelated incoming lines queue for the main
   loop in order.  EOF/error = no client decision (reject). *)
type client_approval_ask =
  wire:string -> params:J.t -> (J.t, string) result

let run_ndjson ?register_client_approval handler ic oc =
  let queued = ref [] in
  let next_request_id = ref 0 in
  let ask ~wire ~params =
    let request_id = !next_request_id in
    next_request_id := request_id + 1;
    let request =
      R.Request
        {
          id = R.Integer_id (Int64.of_int request_id);
          method_ = wire;
          params = Some params;
          trace = None;
        }
    in
    output_string oc (J.to_string (envelope_json request));
    output_char oc '\n';
    flush oc;
    let rec wait () =
      match input_line ic with
      | exception End_of_file -> Error "client disconnected"
      | line -> (
          match parse_incoming line with
          | Some (R.Response { id; result })
            when R.request_id_to_string id = string_of_int request_id ->
              Ok result
          | Some (R.Error_message { id; error })
            when R.request_id_to_string id = string_of_int request_id ->
              Error error.R.message
          | _ ->
              queued := !queued @ [ line ];
              wait ())
    in
    wait ()
  in
  (match register_client_approval with
  | Some register -> register ask
  | None -> ());
  let rec loop () =
    let next_line =
      match !queued with
      | line :: rest ->
          queued := rest;
          Some line
      | [] -> (
          match input_line ic with
          | exception End_of_file -> None
          | line -> Some line)
    in
    match next_line with
    | None -> ()
    | Some line ->
        (match parse_incoming line with
        | None -> ()
        | Some message ->
            List.iter
              (fun outgoing ->
                output_string oc (J.to_string (envelope_json outgoing));
                output_char oc '\n')
              (handler message);
            flush oc);
        loop ()
  in
  loop ()

(* Stdio shutdown (connection_handling_stdio_tests.rs): SIGTERM
   (and SIGINT) are handled so the stdio server exits cleanly
   with success even while both pipes stay open, instead of
   dying by the signal before cleanup can run. *)
let install_stdio_shutdown_handlers () =
  let shutdown _ = exit 0 in
  Sys.set_signal Sys.sigterm (Sys.Signal_handle shutdown);
  Sys.set_signal Sys.sigint (Sys.Signal_handle shutdown)

let run_stdio handler =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  install_stdio_shutdown_handlers ();
  run_ndjson handler stdin stdout

(* run_unix_socket is defined after run_websocket_connection
   below: the control socket speaks WebSocket, not NDJSON
   (transport/unix_socket.rs start_control_socket_acceptor). *)

(* ---------- SHA-1 (RFC 3174) + base64, for ws handshake ---------- *)

let sha1_hex input =
  let ( &&& ) = Int32.logand in
  let ( ||| ) = Int32.logor in
  let ( ^^^ ) = Int32.logxor in
  let ( <<< ) x n =
    Int32.logor (Int32.shift_left x n) (Int32.shift_right_logical x (32 - n))
  in
  let len = String.length input in
  let bit_len = Int64.mul (Int64.of_int len) 8L in
  let padded_len = ((len + 9 + 63) / 64) * 64 in
  let buf = Bytes.make padded_len '\x00' in
  Bytes.blit_string input 0 buf 0 len;
  Bytes.set buf len '\x80';
  for i = 0 to 7 do
    Bytes.set buf
      (padded_len - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_len (8 * i)) 0xffL)))
  done;
  let h =
    [|
      0x67452301l; 0xEFCDAB89l; 0x98BADCFEl; 0x10325476l; 0xC3D2E1F0l;
    |]
  in
  let w = Array.make 80 0l in
  for block = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = (block * 64) + (i * 4) in
      w.(i) <-
        Int32.logor
          (Int32.shift_left (Int32.of_int (Char.code (Bytes.get buf o))) 24)
          (Int32.logor
             (Int32.shift_left
                (Int32.of_int (Char.code (Bytes.get buf (o + 1))))
                16)
             (Int32.logor
                (Int32.shift_left
                   (Int32.of_int (Char.code (Bytes.get buf (o + 2))))
                   8)
                (Int32.of_int (Char.code (Bytes.get buf (o + 3))))))
    done;
    for i = 16 to 79 do
      w.(i) <- (w.(i - 3) ^^^ w.(i - 8) ^^^ w.(i - 14) ^^^ w.(i - 16)) <<< 1
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) in
    let d = ref h.(3) and e = ref h.(4) in
    for i = 0 to 79 do
      let f, k =
        if i < 20 then
          (( !b &&& !c) ||| (Int32.lognot !b &&& !d), 0x5A827999l)
        else if i < 40 then (!b ^^^ !c ^^^ !d, 0x6ED9EBA1l)
        else if i < 60 then
          (( !b &&& !c) ||| (!b &&& !d) ||| (!c &&& !d), 0x8F1BBCDCl)
        else (!b ^^^ !c ^^^ !d, 0xCA62C1D6l)
      in
      let tmp =
        Int32.add
          (Int32.add (!a <<< 5) f)
          (Int32.add !e (Int32.add k w.(i)))
      in
      e := !d;
      d := !c;
      c := !b <<< 30;
      b := !a;
      a := tmp
    done;
    h.(0) <- Int32.add h.(0) !a;
    h.(1) <- Int32.add h.(1) !b;
    h.(2) <- Int32.add h.(2) !c;
    h.(3) <- Int32.add h.(3) !d;
    h.(4) <- Int32.add h.(4) !e
  done;
  let out = Buffer.create 40 in
  Array.iter (fun x -> Buffer.add_string out (Printf.sprintf "%08lx" x)) h;
  Buffer.contents out

(* base64_encode carried from ococ lib/websocket.ml verbatim shape *)
let base64_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let buf = Buffer.create ((String.length s + 2) / 3 * 4) in
  let rec go i =
    if i < String.length s then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < String.length s then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < String.length s then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < String.length s then
           alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < String.length s then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let hex_to_bytes hex =
  let value c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> 0
  in
  String.init (String.length hex / 2) (fun i ->
      Char.chr ((value hex.[2 * i] lsl 4) lor value hex.[(2 * i) + 1]))

let ws_guid = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

let accept_key key = base64_encode (hex_to_bytes (sha1_hex (key ^ ws_guid)))

(* ---------- websocket frames (ococ lib/websocket.ml codec) ---------- *)

type opcode = Continuation | Text | Binary | Close | Ping | Pong | Other of int

let opcode_of_int = function
  | 0 -> Continuation
  | 1 -> Text
  | 2 -> Binary
  | 8 -> Close
  | 9 -> Ping
  | 10 -> Pong
  | n -> Other n

let int_of_opcode = function
  | Continuation -> 0
  | Text -> 1
  | Binary -> 2
  | Close -> 8
  | Ping -> 9
  | Pong -> 10
  | Other n -> n

type frame = { fin : bool; opcode : opcode; payload : string }

let encode_frame ?(fin = true) opcode payload =
  let len = String.length payload in
  let buf = Buffer.create (len + 10) in
  Buffer.add_char buf
    (Char.chr ((if fin then 0x80 else 0) lor int_of_opcode opcode));
  if len < 126 then Buffer.add_char buf (Char.chr len)
  else if len <= 0xffff then begin
    Buffer.add_char buf (Char.chr 126);
    Buffer.add_char buf (Char.chr (len lsr 8));
    Buffer.add_char buf (Char.chr (len land 0xff))
  end
  else begin
    Buffer.add_char buf (Char.chr 127);
    for i = 7 downto 0 do
      Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
    done
  end;
  Buffer.add_string buf payload;
  Buffer.contents buf

let text_frame payload = encode_frame Text payload
let pong_frame payload = encode_frame Pong payload

let close_frame ?(reason = "") code =
  let payload =
    String.make 1 (Char.chr (code lsr 8))
    ^ String.make 1 (Char.chr (code land 0xff))
    ^ reason
  in
  encode_frame Close payload

type parser = { mutable pending : string }

let make_parser () = { pending = "" }

type feed_result = Frames of frame list | Protocol_error of string

let feed parser chunk =
  let data = parser.pending ^ chunk in
  let len = String.length data in
  let rec go offset acc =
    if len - offset < 2 then begin
      parser.pending <- String.sub data offset (len - offset);
      Frames (List.rev acc)
    end
    else
      let b0 = Char.code data.[offset] in
      let b1 = Char.code data.[offset + 1] in
      let fin = b0 land 0x80 <> 0 in
      let opcode = opcode_of_int (b0 land 0x0f) in
      let masked = b1 land 0x80 <> 0 in
      let short_len = b1 land 0x7f in
      let header_len, payload_len =
        if short_len < 126 then (2, short_len)
        else if short_len = 126 then
          if len - offset < 4 then (-1, 0)
          else
            ( 4,
              (Char.code data.[offset + 2] lsl 8)
              lor Char.code data.[offset + 3] )
        else if len - offset < 10 then (-1, 0)
        else
          let value = ref 0 in
          for i = 0 to 7 do
            value := (!value lsl 8) lor Char.code data.[offset + 2 + i]
          done;
          (10, !value)
      in
      if header_len < 0 then begin
        parser.pending <- String.sub data offset (len - offset);
        Frames (List.rev acc)
      end
      else if not masked then Protocol_error "unmasked client frame"
      else if payload_len < 0 || payload_len > max_decompressed_message_size
      then Protocol_error "frame too large"
      else
        let mask_offset = offset + header_len in
        let payload_offset = mask_offset + 4 in
        if len < payload_offset + payload_len then begin
          parser.pending <- String.sub data offset (len - offset);
          Frames (List.rev acc)
        end
        else begin
          let payload =
            String.init payload_len (fun i ->
                Char.chr
                  (Char.code data.[payload_offset + i]
                  lxor Char.code data.[mask_offset + (i mod 4)]))
          in
          go (payload_offset + payload_len) ({ fin; opcode; payload } :: acc)
        end
  in
  go 0 []

(* ---------- websocket server ---------- *)

let read_http_headers ic =
  let rec go acc =
    match input_line ic with
    | exception End_of_file -> List.rev acc
    | line ->
        let line =
          if String.length line > 0 && line.[String.length line - 1] = '\r'
          then String.sub line 0 (String.length line - 1)
          else line
        in
        if line = "" then List.rev acc else go (line :: acc)
  in
  go []

let header_value headers name =
  let name = String.lowercase_ascii name in
  List.find_map
    (fun line ->
      match String.index_opt line ':' with
      | Some i
        when String.lowercase_ascii (String.sub line 0 i) = name ->
          let v =
            String.sub line (i + 1) (String.length line - i - 1)
          in
          let v = String.trim v in
          Some v
      | _ -> None)
    headers

(* Control-socket upgrade advertises the effective incoming cap
   for single-frame messages (unix_socket.rs
   MAX_UNFRAGMENTED_MESSAGE_BYTES_HEADER): the smaller of the
   tungstenite default frame (16MiB) and message (64MiB) limits,
   so clients can reject oversized requests before the socket
   closes.  The TCP websocket listener does not send it. *)
let max_unfragmented_message_bytes_header =
  "x-codex-websocket-max-unfragmented-message-bytes"

let max_unfragmented_message_bytes = min (16 lsl 20) (64 lsl 20)

let run_websocket_connection ?(advertise_max_unfragmented = false) handler
    ic oc =
  let headers = read_http_headers ic in
  match headers with
  | [] -> ()
  | request_line :: rest ->
      let parts = String.split_on_char ' ' request_line in
      let path = match parts with _ :: p :: _ -> p | _ -> "/" in
      if header_value rest "origin" <> None then begin
        (* reject_requests_with_origin_header -> 403 *)
        output_string oc "HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n";
        flush oc
      end
      else if path = "/readyz" || path = "/healthz" then begin
        output_string oc "HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n";
        flush oc
      end
      else
        match header_value rest "sec-websocket-key" with
        | None ->
            output_string oc
              "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n";
            flush oc
        | Some key ->
            output_string oc
              ("HTTP/1.1 101 Switching Protocols\r\nUpgrade: \
                websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: "
              ^ accept_key key
              ^ (if advertise_max_unfragmented then
                   "\r\n" ^ max_unfragmented_message_bytes_header ^ ": "
                   ^ string_of_int max_unfragmented_message_bytes
                 else "")
              ^ "\r\n\r\n");
            flush oc;
            let parser = make_parser () in
            let buf = Bytes.create 16384 in
            let fd = Unix.descr_of_in_channel ic in
            let rec loop fragment =
              match Unix.read fd buf 0 (Bytes.length buf) with
              | 0 -> ()
              | n -> (
                  match feed parser (Bytes.sub_string buf 0 n) with
                  | Protocol_error _ ->
                      output_string oc (close_frame 1002);
                      flush oc
                  | Frames frames ->
                      let rec handle fragment = function
                        | [] -> loop fragment
                        | frame :: rest -> (
                            match frame.opcode with
                            | Ping ->
                                output_string oc (pong_frame frame.payload);
                                flush oc;
                                handle fragment rest
                            | Pong -> handle fragment rest
                            | Close ->
                                output_string oc (close_frame 1000);
                                flush oc
                            | Binary ->
                                (* "dropping unsupported binary websocket
                                   message" *)
                                handle fragment rest
                            | Text | Continuation ->
                                let payload = fragment ^ frame.payload in
                                if not frame.fin then handle payload rest
                                else begin
                                  (match parse_incoming payload with
                                  | None -> ()
                                  | Some message ->
                                      List.iter
                                        (fun outgoing ->
                                          output_string oc
                                            (text_frame
                                               (J.to_string
                                                  (envelope_json outgoing))))
                                        (handler message);
                                      flush oc);
                                  handle "" rest
                                end
                            | Other _ -> handle fragment rest)
                      in
                      handle fragment frames)
              | exception Unix.Unix_error _ -> ()
            in
            loop ""

let run_websocket_with_factory make_handler ip port : (unit, string) result =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  if not (is_loopback ip) then
    Error
      (Printf.sprintf
         "refusing to start non-loopback websocket listener %s:%d without \
          auth; configure `--ws-auth capability-token` or `--ws-auth \
          signed-bearer-token`"
         ip port)
  else
    let addr =
      Unix.ADDR_INET
        ( (try Unix.inet_addr_of_string ip
           with _ -> Unix.inet_addr_loopback),
          port )
    in
    let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt sock Unix.SO_REUSEADDR true;
    Unix.bind sock addr;
    Unix.listen sock 16;
    (* print_websocket_startup_banner (transport/websocket.rs):
       plain text when stderr is not a tty (owo-colors
       if_supports_color) *)
    let bound_port =
      match Unix.getsockname sock with
      | Unix.ADDR_INET (_, p) -> p
      | _ -> port
    in
    Printf.eprintf "codex app-server (WebSockets)\n";
    Printf.eprintf "  listening on: ws://%s:%d\n" ip bound_port;
    Printf.eprintf "  readyz: http://%s:%d/readyz\n" ip bound_port;
    Printf.eprintf "  healthz: http://%s:%d/healthz\n" ip bound_port;
    Printf.eprintf
      "  note: binds localhost only (use SSH port-forwarding for \
       remote access)\n";
    flush stderr;
    let rec accept_loop () =
      let client, _ = Unix.accept sock in
      let ic = Unix.in_channel_of_descr client in
      let oc = Unix.out_channel_of_descr client in
      (try run_websocket_connection (make_handler ()) ic oc with _ -> ());
      (try close_out oc with _ -> ());
      accept_loop ()
    in
    accept_loop ()

let run_websocket handler ip port =
  run_websocket_with_factory (fun () -> handler) ip port

(* Control socket: WebSocket acceptance over the unix socket
   (transport/unix_socket.rs + codex_uds).  The advertised
   rendezvous path is a symlink to a protected physical socket
   under /tmp/codex-daemon-<euid>/<sha256 of the canonical
   rendezvous path>; the physical socket carries mode 0o600
   (CONTROL_SOCKET_MODE).  Fix round 12: this replaces the
   direct bind at the advertised path (which also unlinked a
   live daemon's socket and failed ENAMETOOLONG on long
   CODEX_HOME paths where upstream succeeds via the short
   physical path). *)

(* SHA-256 (FIPS 180-4), copy-style reuse of
   codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex
   (that module references Codex_transport, so no direct link). *)
let sha256_hex message =
  let k =
    [|
      0x428a2f98l; 0x71374491l; 0xb5c0fbcfl; 0xe9b5dba5l; 0x3956c25bl;
      0x59f111f1l; 0x923f82a4l; 0xab1c5ed5l; 0xd807aa98l; 0x12835b01l;
      0x243185bel; 0x550c7dc3l; 0x72be5d74l; 0x80deb1fel; 0x9bdc06a7l;
      0xc19bf174l; 0xe49b69c1l; 0xefbe4786l; 0x0fc19dc6l; 0x240ca1ccl;
      0x2de92c6fl; 0x4a7484aal; 0x5cb0a9dcl; 0x76f988dal; 0x983e5152l;
      0xa831c66dl; 0xb00327c8l; 0xbf597fc7l; 0xc6e00bf3l; 0xd5a79147l;
      0x06ca6351l; 0x14292967l; 0x27b70a85l; 0x2e1b2138l; 0x4d2c6dfcl;
      0x53380d13l; 0x650a7354l; 0x766a0abbl; 0x81c2c92el; 0x92722c85l;
      0xa2bfe8a1l; 0xa81a664bl; 0xc24b8b70l; 0xc76c51a3l; 0xd192e819l;
      0xd6990624l; 0xf40e3585l; 0x106aa070l; 0x19a4c116l; 0x1e376c08l;
      0x2748774cl; 0x34b0bcb5l; 0x391c0cb3l; 0x4ed8aa4al; 0x5b9cca4fl;
      0x682e6ff3l; 0x748f82eel; 0x78a5636fl; 0x84c87814l; 0x8cc70208l;
      0x90befffal; 0xa4506cebl; 0xbef9a3f7l; 0xc67178f2l;
    |]
  in
  let h =
    [|
      0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al; 0x510e527fl;
      0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l;
    |]
  in
  let len = String.length message in
  let padded_len = ((len + 9 + 63) / 64) * 64 in
  let buf = Bytes.make padded_len '\x00' in
  Bytes.blit_string message 0 buf 0 len;
  Bytes.set buf len '\x80';
  let bit_len = Int64.mul (Int64.of_int len) 8L in
  for i = 0 to 7 do
    Bytes.set buf
      (padded_len - 1 - i)
      (Char.chr
         (Int64.to_int
            (Int64.logand (Int64.shift_right_logical bit_len (8 * i)) 0xffL)))
  done;
  let rotr x n =
    Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n))
  in
  let w = Array.make 64 0l in
  for chunk = 0 to padded_len / 64 - 1 do
    for i = 0 to 15 do
      let o = (chunk * 64) + (i * 4) in
      w.(i) <-
        Int32.logor
          (Int32.shift_left (Int32.of_int (Char.code (Bytes.get buf o))) 24)
          (Int32.logor
             (Int32.shift_left
                (Int32.of_int (Char.code (Bytes.get buf (o + 1))))
                16)
             (Int32.logor
                (Int32.shift_left
                   (Int32.of_int (Char.code (Bytes.get buf (o + 2))))
                   8)
                (Int32.of_int (Char.code (Bytes.get buf (o + 3))))))
    done;
    for i = 16 to 63 do
      let s0 =
        Int32.logxor (rotr w.(i - 15) 7)
          (Int32.logxor (rotr w.(i - 15) 18)
             (Int32.shift_right_logical w.(i - 15) 3))
      in
      let s1 =
        Int32.logxor (rotr w.(i - 2) 17)
          (Int32.logxor (rotr w.(i - 2) 19)
             (Int32.shift_right_logical w.(i - 2) 10))
      in
      w.(i) <-
        Int32.add w.(i - 16)
          (Int32.add s0 (Int32.add w.(i - 7) s1))
    done;
    let a = ref h.(0) and b = ref h.(1) and c = ref h.(2) and d = ref h.(3) in
    let e = ref h.(4) and f = ref h.(5) and g = ref h.(6) and hh = ref h.(7) in
    for i = 0 to 63 do
      let s1 =
        Int32.logxor (rotr !e 6) (Int32.logxor (rotr !e 11) (rotr !e 25))
      in
      let ch =
        Int32.logxor (Int32.logand !e !f)
          (Int32.logand (Int32.lognot !e) !g)
      in
      let temp1 =
        Int32.add !hh
          (Int32.add s1 (Int32.add ch (Int32.add k.(i) w.(i))))
      in
      let s0 =
        Int32.logxor (rotr !a 2) (Int32.logxor (rotr !a 13) (rotr !a 22))
      in
      let maj =
        Int32.logxor (Int32.logand !a !b)
          (Int32.logxor (Int32.logand !a !c) (Int32.logand !b !c))
      in
      let temp2 = Int32.add s0 maj in
      hh := !g;
      g := !f;
      f := !e;
      e := Int32.add !d temp1;
      d := !c;
      c := !b;
      b := !a;
      a := Int32.add temp1 temp2
    done;
    h.(0) <- Int32.add h.(0) !a;
    h.(1) <- Int32.add h.(1) !b;
    h.(2) <- Int32.add h.(2) !c;
    h.(3) <- Int32.add h.(3) !d;
    h.(4) <- Int32.add h.(4) !e;
    h.(5) <- Int32.add h.(5) !f;
    h.(6) <- Int32.add h.(6) !g;
    h.(7) <- Int32.add h.(7) !hh
  done;
  let hex = Buffer.create 64 in
  Array.iter (fun x -> Buffer.add_string hex (Printf.sprintf "%08lx" x)) h;
  Buffer.contents hex

(* codex_uds connect_stream (unix): a connect that fails
   InvalidInput (ENAMETOOLONG past sun_path) retries against
   the canonicalized path -- the rendezvous symlink target is
   the short physical socket -- and a canonicalize failure
   (e.g. ENOENT for a missing socket) is the reported error. *)
let connect_unix fd path : (unit, Unix.error) result =
  match Unix.connect fd (Unix.ADDR_UNIX path) with
  | () -> Ok ()
  | exception Unix.Unix_error (Unix.ENAMETOOLONG, _, _) -> (
      match Unix.realpath path with
      | exception Unix.Unix_error (err, _, _) -> Error err
      | canonical -> (
          match Unix.connect fd (Unix.ADDR_UNIX canonical) with
          | () -> Ok ()
          | exception Unix.Unix_error (err, _, _) -> Error err))
  | exception Unix.Unix_error (err, _, _) -> Error err

(* codex_uds prepare_private_socket_directory (unix): create
   0o700, keep existing, reject a non-directory, repair the
   mode to exactly 0o700. *)
let prepare_private_socket_directory dir =
  match Unix.mkdir dir 0o700 with
  | () -> Ok ()
  | exception Unix.Unix_error (Unix.EEXIST, _, _) -> (
      match Unix.lstat dir with
      | exception Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err)
      | stats ->
          if stats.Unix.st_kind <> Unix.S_DIR then
            Error
              (Printf.sprintf
                 "socket directory path exists and is not a directory: %s"
                 dir)
          else begin
            if stats.Unix.st_perm land 0o777 <> 0o700 then
              (try Unix.chmod dir 0o700
               with Unix.Unix_error _ -> ());
            Ok ()
          end)
  | exception Unix.Unix_error (err, _, _) ->
      Error (Unix.error_message err)

(* acquire_app_server_startup_lock: prepare the parent, open
   app-server-startup.lock and flock it (blocking); the file
   remains after shutdown, the lock is held for the process
   lifetime by the caller keeping the fd open. *)
let acquire_app_server_startup_lock lock_path =
  let parent = Filename.dirname lock_path in
  match prepare_private_socket_directory parent with
  | Error _ as error -> error
  | Ok () -> (
      try
        let fd =
          Unix.openfile lock_path
            [ Unix.O_CREAT; Unix.O_RDWR ]
            0o644
        in
        Unix.lockf fd Unix.F_LOCK 0;
        Ok fd
      with Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err))

(* codex_uds daemon_directory: fixed /tmp/codex-daemon-<euid>
   rendezvous root (canonical /tmp), created 0o700 and
   rejected unless a user-owned directory with mode 0o700. *)
let shared_daemon_socket_directory () =
  let temporary_root =
    try Unix.realpath "/tmp" with _ -> "/tmp"
  in
  Filename.concat temporary_root
    (Printf.sprintf "codex-daemon-%d" (Unix.geteuid ()))

let prepare_shared_daemon_socket_directory () =
  let directory = shared_daemon_socket_directory () in
  (match Unix.mkdir directory 0o700 with
  | () -> ()
  | exception Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  | exception Unix.Unix_error (err, _, _) ->
      raise (Unix.Unix_error (err, "mkdir", directory)));
  let stats = Unix.lstat directory in
  if
    stats.Unix.st_kind <> Unix.S_DIR
    || stats.Unix.st_uid <> Unix.geteuid ()
    || stats.Unix.st_perm land 0o777 <> 0o700
  then
    failwith
      "app-server socket directory must be a user-owned directory with mode 0700";
  directory

(* protected_socket_path: sha256 hex of the canonical-parent
   rendezvous path bytes under the shared directory. *)
let protected_socket_path rendezvous_path =
  let parent = Filename.dirname rendezvous_path in
  let name = Filename.basename rendezvous_path in
  if name = "" || name = "/" then
    failwith "socket path must have a filename";
  let canonical_parent = Unix.realpath parent in
  let path = Filename.concat canonical_parent name in
  Filename.concat
    (shared_daemon_socket_directory ())
    (sha256_hex path)

let with_extension path extension =
  let dir = Filename.dirname path in
  let base = Filename.basename path in
  let stem =
    match String.rindex_opt base '.' with
    | Some dot when dot > 0 -> String.sub base 0 dot
    | _ -> base
  in
  Filename.concat dir (stem ^ "." ^ extension)

(* prepare_control_socket_path: a connectable socket is in
   use; a dangling own rendezvous symlink or a stale socket
   file is removed; a non-socket entry is an error. *)
let prepare_control_socket_path path =
  let fd = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let connected = connect_unix fd path in
  (try Unix.close fd with _ -> ());
  match connected with
  | Ok () ->
      failwith
        (Printf.sprintf
           "app-server control socket is already in use at %s"
           path)
  | Error (Unix.ENOENT | Unix.ECONNREFUSED) ->
      let own_rendezvous =
        match Unix.readlink path with
        | target -> (
            try target = protected_socket_path path
            with _ -> false)
        | exception Unix.Unix_error _ -> false
      in
      if own_rendezvous then Unix.unlink path
      else if not (Sys.file_exists path) then ()
      else
        let stats = Unix.lstat path in
        if stats.Unix.st_kind <> Unix.S_SOCK then
          failwith
            (Printf.sprintf
               "app-server control socket path exists and is not a socket: %s"
               path)
        else Unix.unlink path
  | Error err ->
      if Sys.file_exists path then
        raise (Unix.Unix_error (err, "connect", path))

(* Removable startup lock on the physical socket's .lock
   file: try-lock with 10ms retry; a lock file whose dev/ino
   no longer matches the path is a WouldBlock retry. *)
type removable_lock = { lock_fd : Unix.file_descr; lock_path : string }

let lock_file_matches_path fd path =
  let locked = Unix.fstat fd in
  match Unix.stat path with
  | stats ->
      locked.Unix.st_dev = stats.Unix.st_dev
      && locked.Unix.st_ino = stats.Unix.st_ino
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> false

let acquire_removable_startup_lock lock_path =
  let parent = Filename.dirname lock_path in
  (match prepare_private_socket_directory parent with
  | Ok () -> ()
  | Error message -> failwith message);
  let rec attempt () =
    let fd =
      Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644
    in
    match Unix.lockf fd Unix.F_TLOCK 0 with
    | () ->
        if lock_file_matches_path fd lock_path then
          { lock_fd = fd; lock_path }
        else begin
          Unix.close fd;
          Unix.sleepf 0.01;
          attempt ()
        end
    | exception Unix.Unix_error ((Unix.EAGAIN | Unix.EACCES), _, _) ->
        Unix.close fd;
        Unix.sleepf 0.01;
        attempt ()
  in
  attempt ()

(* DaemonSocketFileGuard drop + startup-lock remove_on_drop:
   remove the rendezvous symlink only when it still points at
   the physical socket, remove the physical socket, and
   remove the lock file when it can be re-locked and still
   matches the path. *)
let daemon_socket_guard_drop ~rendezvous_path ~physical_path lock =
  (match Unix.readlink rendezvous_path with
  | target when target = physical_path ->
      (try Unix.unlink rendezvous_path with _ -> ())
  | _ -> ()
  | exception Unix.Unix_error _ -> ());
  (try Unix.unlink physical_path with _ -> ());
  (match Unix.lockf lock.lock_fd Unix.F_TLOCK 0 with
  | () ->
      if lock_file_matches_path lock.lock_fd lock.lock_path then
        (try Unix.unlink lock.lock_path with _ -> ())
  | exception Unix.Unix_error _ -> ());
  (try Unix.close lock.lock_fd with _ -> ())

(* bind_private_daemon_socket (unix): validate the advertised
   parent, bind the protected physical socket, publish the
   rendezvous symlink, unlock the startup lock.  Returns the
   listening socket and the guard cleanup. *)
let bind_private_daemon_socket socket_path =
  let socket_path =
    if Filename.is_relative socket_path then
      Filename.concat (Sys.getcwd ()) socket_path
    else socket_path
  in
  let parent = Filename.dirname socket_path in
  (match Unix.mkdir parent 0o700 with
  | () -> ()
  | exception Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  | exception Unix.Unix_error (err, _, _) ->
      raise (Unix.Unix_error (err, "mkdir", parent)));
  let parent_stats = Unix.stat parent in
  if
    parent_stats.Unix.st_kind <> Unix.S_DIR
    || (parent_stats.Unix.st_uid <> 0
       && parent_stats.Unix.st_uid <> Unix.geteuid ())
    || (parent_stats.Unix.st_perm land 0o022 <> 0
       && parent_stats.Unix.st_perm land 0o1000 = 0)
  then
    failwith
      "socket parent must be owned by the user or root and prevent other users from replacing socket entries";
  ignore (prepare_shared_daemon_socket_directory ());
  let physical_path = protected_socket_path socket_path in
  let lock =
    acquire_removable_startup_lock
      (with_extension physical_path "lock")
  in
  (* bind failure: only the startup lock file is removed
     (remove_on_drop); a live daemon's rendezvous/physical
     socket must survive a failed second bind *)
  let bound = ref false in
  let cleanup_on_error () =
    if !bound then (try Unix.unlink physical_path with _ -> ());
    (match Unix.lockf lock.lock_fd Unix.F_TLOCK 0 with
    | () ->
        if lock_file_matches_path lock.lock_fd lock.lock_path
        then (try Unix.unlink lock.lock_path with _ -> ())
    | exception Unix.Unix_error _ -> ());
    (try Unix.close lock.lock_fd with _ -> ())
  in
  try
    prepare_control_socket_path socket_path;
    prepare_control_socket_path physical_path;
    let sock = Unix.socket Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    Unix.bind sock (Unix.ADDR_UNIX physical_path);
    bound := true;
    Unix.chmod physical_path 0o600;
    Unix.listen sock 16;
    Unix.symlink physical_path socket_path;
    Unix.lockf lock.lock_fd Unix.F_ULOCK 0;
    ( sock,
      fun () ->
        daemon_socket_guard_drop ~rendezvous_path:socket_path
          ~physical_path lock )
  with exn ->
    cleanup_on_error ();
    raise exn

let run_unix_socket_with_factory make_handler path : unit =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let sock, guard_drop = bind_private_daemon_socket path in
  (* graceful SIGTERM/SIGINT shutdown: guard cleanup, exit 0
     (oracle app-server --listen unix://) *)
  let shutdown _ =
    guard_drop ();
    exit 0
  in
  Sys.set_signal Sys.sigterm (Sys.Signal_handle shutdown);
  Sys.set_signal Sys.sigint (Sys.Signal_handle shutdown);
  let rec accept_loop () =
    match Unix.accept sock with
    | client, _ ->
        let ic = Unix.in_channel_of_descr client in
        let oc = Unix.out_channel_of_descr client in
        (try
           run_websocket_connection ~advertise_max_unfragmented:true
             (make_handler ()) ic oc
         with _ -> ());
        (try close_out oc with _ -> ());
        accept_loop ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> accept_loop ()
  in
  accept_loop ()

let run_unix_socket handler path =
  run_unix_socket_with_factory (fun () -> handler) path

(* Each connection gets a fresh handler (per-connection
   initialize state upstream); stdio is a single connection. *)
let run_with_factory make_handler = function
  | Stdio ->
      run_stdio (make_handler ());
      Ok ()
  | Off -> Ok ()
  | Unix_socket path -> (
      try
        run_unix_socket_with_factory make_handler path;
        Ok ()
      with
      | Failure message -> Error message
      | Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err))
  | Web_socket (ip, port) ->
      run_websocket_with_factory make_handler ip port

let run handler = function
  | Stdio ->
      run_stdio handler;
      Ok ()
  | Off -> Ok ()
  | Unix_socket path -> (
      try
        run_unix_socket handler path;
        Ok ()
      with
      | Failure message -> Error message
      | Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err))
  | Web_socket (ip, port) -> run_websocket handler ip port

(* ---------- zstd compression negotiation (deep round) ----------
   Upstream: app-server-remote-client/src/websocket_compression.rs
   (re-exported by app-server-transport lib.rs) +
   transport/websocket.rs upgrade handler and
   transport/unix_socket.rs negotiation.  Semantics: the upgrade
   request AND response must both carry
   `x-codex-app-server-compression: zstd-stream-v1`; without the
   acknowledgment messages remain JSON text.  Each binary message
   is one UTF-8 JSON message flushed with ZSTD_e_flush on a
   persistent per-direction stream (level -7, window log 20,
   32KiB buffers); the frame is never finished between messages
   and streams start fresh on reconnect.  The codec itself needs
   libzstd (not in the apt OCaml toolchain); negotiation, limits,
   error wording, and stats accounting are transcribed here and
   the byte codec is the integrator's FFI step.
   Reuse note: ococ lib/websocket.ml has no compression; frame
   codec reuse is noted in the header. *)

let websocket_compression_header = "x-codex-app-server-compression"
let zstd_stream_protocol = "zstd-stream-v1"
let zstd_compression_level = -7
let zstd_window_log = 20
let zstd_buffer_size = 32 * 1024
let zstd_stats_interval_seconds = 60

type websocket_compression = Plain | Zstd

(* WebSocketCompression::from_response_header: missing echo is
   Plain (older peers), exact protocol string is Zstd, anything
   else is InvalidData with this wording. *)
let compression_of_response_header = function
  | None -> Ok Plain
  | Some value when value = zstd_stream_protocol -> Ok Zstd
  | Some _ ->
      Error "unsupported app-server WebSocket compression protocol"

(* Server side (websocket.rs): Zstd only when the listener is
   configured for it AND the request header equals the protocol;
   the response echoes the header only in that case. *)
let negotiate_compression ~configured ~request_header =
  if configured = Zstd && request_header = Some zstd_stream_protocol
  then Zstd
  else Plain

let compression_response_header = function
  | Zstd -> Some (websocket_compression_header, zstd_stream_protocol)
  | Plain -> None

(* Decoder bounds (ZstdDecoder::decode): decoded size is capped
   at max_decompressed_message_size (64MiB); overflow and
   no-progress-with-input-remaining are InvalidData with these
   wordings; any error invalidates the stream, caller closes. *)
let zstd_decompressed_too_large_message =
  "decompressed app-server WebSocket message exceeds size limit"

let zstd_invalid_message =
  "invalid app-server WebSocket compressed message"

let zstd_decode_step ~max_message_size ~decoded_so_far ~bytes_read
    ~bytes_written ~input_remaining =
  if bytes_written > max_message_size - decoded_so_far then
    Error zstd_decompressed_too_large_message
  else if bytes_read = 0 && bytes_written = 0 && input_remaining > 0
  then Error zstd_invalid_message
  else Ok ()

(* CompressionStats: cumulative per connection+direction, report
   every 60s and on drop ("periodic"/"final"), saved_percent is
   None until something uncompressed was recorded. *)
type compression_stats = {
  connection_id : int;
  connection_kind : string; (* "listener" | "native_client" *)
  direction : string; (* "tx" | "rx" *)
  mutable uncompressed_bytes : int;
  mutable compressed_bytes : int;
  mutable messages : int;
  mutable last_report : float;
}

let next_native_connection_id = ref 1

let compression_stats_pair ~connection_id ~connection_kind =
  let make direction =
    {
      connection_id;
      connection_kind;
      direction;
      uncompressed_bytes = 0;
      compressed_bytes = 0;
      messages = 0;
      last_report = Unix.time ();
    }
  in
  (make "tx", make "rx")

let native_compression_stats_pair () =
  let id = !next_native_connection_id in
  incr next_native_connection_id;
  compression_stats_pair ~connection_id:id
    ~connection_kind:"native_client"

let compression_record stats ~uncompressed ~compressed =
  stats.uncompressed_bytes <- stats.uncompressed_bytes + uncompressed;
  stats.compressed_bytes <- stats.compressed_bytes + compressed;
  stats.messages <- stats.messages + 1;
  if Unix.time () -. stats.last_report
     >= float_of_int zstd_stats_interval_seconds
  then begin
    stats.last_report <- Unix.time ();
    Some "periodic"
  end
  else None

let compression_saved_percent stats =
  if stats.uncompressed_bytes = 0 then None
  else
    Some
      (100.0
      *. (1.0
         -. (float_of_int stats.compressed_bytes
            /. float_of_int stats.uncompressed_bytes)))

(* ---------- connection auth generation (deep round) ----------
   Upstream: app-server-transport/src/connection_auth.rs.
   A connection is bound to the auth owner generation that
   established it; owner revisions invalidate queued work even
   before transport closure is delivered.  ensure_current error
   is Interrupted/"remote control authentication changed". *)

type connection_auth = {
  owner_generation : int;
  current_generation : unit -> int option;
  (* None = watch channel closed (has_changed is Err upstream) *)
}

let connection_auth_capture ~current_generation =
  {
    owner_generation =
      Option.value (current_generation ()) ~default:0;
    current_generation;
  }

let connection_auth_is_current auth =
  match auth.current_generation () with
  | Some generation -> generation = auth.owner_generation
  | None -> false

let connection_auth_ensure_current auth =
  if connection_auth_is_current auth then Ok ()
  else Error "remote control authentication changed"

(* ---------- ws-auth policy surface (deep round) ----------
   Full capability-token / signed-bearer-token validation
   (websocket-auth/src/lib.rs) is transcribed in codex_appserver_permissions_history_account_semantics.ml
   (Ws_auth section, needs SHA-256/HMAC from codex_appserver_turn_metadata_mcp_remote_semantics);
   the listener refusal wording is already verbatim in
   run_websocket above.  Mode spellings for --ws-auth: *)
let ws_auth_modes = [ "capability-token"; "signed-bearer-token" ]

let ws_auth_refusal_message bind_address =
  Printf.sprintf
    "refusing to start non-loopback websocket listener %s without \
     auth; configure `--ws-auth capability-token` or `--ws-auth \
     signed-bearer-token`"
    bind_address
