(* Completeness deepening round 64 (2026-12-26):
   WebSocket frame strictness execution本体, semantic 1:1
   at 52baeae.  Upstream dials through tokio-tungstenite
   (websocket-client/src/dialer.rs): the handshake reply
   must carry Connection: Upgrade, Upgrade: websocket and
   the matching Sec-WebSocket-Accept; server frames are
   unmasked, carry no RSV bits and no reserved opcodes,
   control frames are unfragmented and at most 125 bytes,
   the 64-bit length form has its top bit clear, text
   messages and close reasons are valid UTF-8, close codes
   are from the registered ranges, and a protocol failure
   or a received close is answered with a close frame
   carrying the failure / echoed code.  Earlier rounds
   transcribed Codex_websocket_client shaping; this module
   executes the framing layer over a socketpair with
   negative probes.  Deviations fixed this round: the
   64-bit length was accumulated into a 63-bit OCaml int,
   so a length at or past 2^63 wrapped to a small or
   negative payload size and raised out of recv_message;
   a single frame past the 64 MiB cap reported Closed
   1006 where a fragmented message reported Too_large
   (1009 at the envelope); the handshake accepted a 101
   with a correct accept key but no Upgrade/Connection
   headers; protocol failures and received closes sent no
   close frame back; close_with could emit a control
   frame past 125 bytes.  Overlap registered only:
   shaping from Codex_websocket_client and
   Codex_engine_capability_frames; nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module W = Codex_websocket_client
module F = Codex_engine_capability_frames
module N = Codex_native_http

let registry =
  [
    "handshake accept rfc6455 vector";
    "handshake missing upgrade header rejected";
    "handshake missing connection header rejected";
    "handshake token lists case insensitive";
    "handshake wrong accept rejected";
    "text and binary messages";
    "fragmented text split multibyte";
    "ping interleaved answered pong";
    "pong skipped";
    "rsv bits protocol error close sent";
    "masked server frame protocol error";
    "reserved opcodes protocol error";
    "fragmented control protocol error";
    "control frame over 125 protocol error";
    "continuation without fragment protocol error";
    "data frame interrupting fragment protocol error";
    "text invalid utf8 close 1007";
    "binary invalid utf8 accepted";
    "close no payload 1005 echoed";
    "close code reason echoed";
    "close one byte payload protocol error";
    "close invalid codes protocol error";
    "close valid application code";
    "close invalid utf8 reason 1007";
    "length 126 form";
    "length 127 form past cap too large";
    "length 127 top bit protocol error";
    "length 127 wrapped small not accepted";
    "send text masked minimal length forms";
    "send frame guards opcode and control size";
    "close with long reason truncated utf8 boundary";
    "eof without close 1006";
  ]

let registry_count = List.length registry

let frame ?(fin = true) ?(rsv = 0) ?(masked = false) opcode payload =
  let len = String.length payload in
  let head = Buffer.create 14 in
  Buffer.add_char head
    (Char.chr ((if fin then 0x80 else 0) lor rsv lor opcode));
  let mask_bit = if masked then 0x80 else 0 in
  if len < 126 then
    Buffer.add_char head (Char.chr (mask_bit lor len))
  else if len <= 0xffff then begin
    Buffer.add_char head (Char.chr (mask_bit lor 126));
    Buffer.add_char head (Char.chr ((len lsr 8) land 0xff));
    Buffer.add_char head (Char.chr (len land 0xff))
  end
  else begin
    Buffer.add_char head (Char.chr (mask_bit lor 127));
    for i = 7 downto 0 do
      Buffer.add_char head (Char.chr ((len lsr (8 * i)) land 0xff))
    done
  end;
  if masked then begin
    let mask = "\x01\x02\x03\x04" in
    Buffer.add_string head mask;
    Buffer.add_string head
      (String.mapi
         (fun i c ->
           Char.chr (Char.code c lxor Char.code mask.[i mod 4]))
         payload)
  end
  else Buffer.add_string head payload;
  Buffer.contents head

(* raw header with an explicit 64-bit length, no payload *)
let header127 opcode length_bytes =
  String.make 1 (Char.chr (0x80 lor opcode))
  ^ "\x7f" ^ length_bytes

let write_all fd data =
  let rec go off =
    if off < String.length data then
      go (off + Unix.write_substring fd data off (String.length data - off))
  in
  go 0

(* Feed [wire] to a fresh connection and return the first
   message plus whatever the client wrote back (unmasked). *)
let exchange wire =
  let client_fd, peer_fd =
    Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0
  in
  let conn =
    {
      W.channel =
        {
          N.read_fd = client_fd;
          write_fd = client_fd;
          close = (fun () -> try Unix.close client_fd with _ -> ());
          tls_failure = ref None;
        };
      W.buf = "";
      W.closed = None;
      W.close_reason = "";
      W.close_sent = false;
      W.tcp_nodelay = false;
      W.protocol_failed = false;
    }
  in
  write_all peer_fd wire;
  let message = W.recv_message conn in
  let written =
    let ready, _, _ = Unix.select [ peer_fd ] [] [] 0.2 in
    if ready = [] then ""
    else begin
      Unix.set_nonblock peer_fd;
      let buf = Bytes.create 65536 in
      let rec drain acc =
        match Unix.read peer_fd buf 0 (Bytes.length buf) with
        | 0 -> acc
        | n -> drain (acc ^ Bytes.sub_string buf 0 n)
        | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> acc
      in
      drain ""
    end
  in
  (try Unix.close peer_fd with _ -> ());
  conn.W.channel.N.close ();
  (message, written)

(* Parse one client (masked) frame from [wire]. *)
let parse_client_frame wire =
  if String.length wire < 2 then None
  else
    let opcode = Char.code wire.[0] land 0x0f in
    let masked = Char.code wire.[1] land 0x80 <> 0 in
    let len0 = Char.code wire.[1] land 0x7f in
    let header_len, len =
      if len0 < 126 then (2, len0)
      else if len0 = 126 && String.length wire >= 4 then
        (4, (Char.code wire.[2] lsl 8) lor Char.code wire.[3])
      else if String.length wire >= 10 then
        ( 10,
          List.fold_left
            (fun acc i -> (acc lsl 8) lor Char.code wire.[2 + i])
            0
            [ 0; 1; 2; 3; 4; 5; 6; 7 ] )
      else (String.length wire, -1)
    in
    if not masked || len < 0
       || String.length wire < header_len + 4 + len
    then None
    else
      let mask = String.sub wire header_len 4 in
      let payload =
        String.mapi
          (fun i c ->
            Char.chr (Char.code c lxor Char.code mask.[i mod 4]))
          (String.sub wire (header_len + 4) len)
      in
      Some (opcode, len0, payload)

let close_payload code reason =
  String.make 1 (Char.chr (code lsr 8))
  ^ String.make 1 (Char.chr (code land 0xff))
  ^ reason

let closed_with wire code =
  match exchange wire with
  | W.Closed actual, written ->
      actual = code
      && (match parse_client_frame written with
         | Some (8, _, payload) ->
             String.length payload >= 2
             && (Char.code payload.[0] lsl 8) lor Char.code payload.[1]
                = code
         | _ -> false)
  | _ -> false

let production_agrees () =
  registry_count = 32
  (* handshake head validation *)
  && F.websocket_accept_key "dGhlIHNhbXBsZSBub25jZQ=="
     = "s3pPLMBiTxaQ9kYGzzhZRbK+xOo="
  && F.validate_accept_head
       ~client_key:"dGhlIHNhbXBsZSBub25jZQ==" ~status:(Some 101)
       ~headers:
         [
           ("connection", "Upgrade");
           ("upgrade", "websocket");
           ("sec-websocket-accept", "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=");
         ]
     = F.Head_accepted
  && F.validate_accept_head
       ~client_key:"dGhlIHNhbXBsZSBub25jZQ==" ~status:(Some 101)
       ~headers:
         [
           ("connection", "Upgrade");
           ("sec-websocket-accept", "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=");
         ]
     <> F.Head_accepted
  && F.validate_accept_head
       ~client_key:"dGhlIHNhbXBsZSBub25jZQ==" ~status:(Some 101)
       ~headers:
         [
           ("upgrade", "websocket");
           ("sec-websocket-accept", "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=");
         ]
     <> F.Head_accepted
  && F.validate_accept_head
       ~client_key:"dGhlIHNhbXBsZSBub25jZQ==" ~status:(Some 101)
       ~headers:
         [
           ("Connection", "keep-alive, Upgrade");
           ("Upgrade", "WebSocket");
           ("Sec-WebSocket-Accept", "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=");
         ]
     = F.Head_accepted
  && F.validate_accept_head
       ~client_key:"dGhlIHNhbXBsZSBub25jZQ==" ~status:(Some 101)
       ~headers:
         [
           ("connection", "Upgrade");
           ("upgrade", "websocket");
           ("sec-websocket-accept", "AAAAAAAAAAAAAAAAAAAAAAAAAAA=");
         ]
     = F.Head_invalid_accept
  (* plain messages and fragmentation *)
  && fst (exchange (frame 1 "hello")) = W.Text "hello"
  && fst (exchange (frame 2 "\xff\xfe")) = W.Binary "\xff\xfe"
  && fst
       (exchange
          (frame ~fin:false 1 "caf\xc3" ^ frame 0 "\xa9"))
     = W.Text "caf\xc3\xa9"
  && (match
        exchange
          (frame ~fin:false 1 "a" ^ frame 9 "pingdata" ^ frame 0 "b")
      with
     | W.Text "ab", written ->
         parse_client_frame written = Some (10, 8, "pingdata")
     | _ -> false)
  && fst (exchange (frame 10 "x" ^ frame 1 "after")) = W.Text "after"
  (* protocol failures answer with a close frame *)
  && closed_with (frame ~rsv:0x40 1 "x") 1002
  && closed_with (frame ~rsv:0x10 1 "x") 1002
  && closed_with (frame ~masked:true 1 "x") 1002
  && closed_with (frame 3 "x") 1002
  && closed_with (frame 11 "x") 1002
  && closed_with (frame ~fin:false 9 "x") 1002
  && closed_with (frame 9 (String.make 126 'p')) 1002
  && closed_with (frame 0 "orphan") 1002
  && closed_with (frame ~fin:false 1 "a" ^ frame 1 "b") 1002
  && closed_with (frame 1 "\xff") 1007
  (* close handshake *)
  && (match exchange (frame 8 "") with
     | W.Closed 1005, written ->
         parse_client_frame written = Some (8, 0, "")
     | _ -> false)
  && (match exchange (frame 8 (close_payload 1001 "going away")) with
     | W.Closed 1001, written ->
         parse_client_frame written
         = Some (8, 12, close_payload 1001 "going away")
     | _ -> false)
  && closed_with (frame 8 "\x03") 1002
  && List.for_all
       (fun code -> closed_with (frame 8 (close_payload code "")) 1002)
       [ 999; 1004; 1005; 1006; 1015; 2999; 5000 ]
  && (match exchange (frame 8 (close_payload 3000 "")) with
     | W.Closed 3000, _ -> true
     | _ -> false)
  && closed_with (frame 8 (close_payload 1000 "\xff")) 1007
  (* length forms *)
  && fst (exchange (frame 2 (String.make 1000 'x')))
     = W.Binary (String.make 1000 'x')
  && (match
        exchange
          (header127 2 "\x00\x00\x00\x00\x04\x00\x00\x01")
      with
     | W.Too_large, written ->
         (match parse_client_frame written with
         | Some (8, _, payload) ->
             String.length payload >= 2
             && (Char.code payload.[0] lsl 8)
                lor Char.code payload.[1]
                = 1009
         | _ -> false)
     | _ -> false)
  && closed_with (header127 1 "\x80\x00\x00\x00\x00\x00\x00\x05") 1002
  && closed_with (header127 1 "\xff\xff\xff\xff\xff\xff\xff\xff") 1002
  (* sending: masked, minimal length form, guards *)
  && (let client_fd, peer_fd =
        Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0
      in
      let conn =
        {
          W.channel =
            {
              N.read_fd = client_fd;
              write_fd = client_fd;
              close = (fun () -> try Unix.close client_fd with _ -> ());
              tls_failure = ref None;
            };
          W.buf = "";
          W.closed = None;
          W.close_reason = "";
          W.close_sent = false;
          W.tcp_nodelay = false;
          W.protocol_failed = false;
        }
      in
      W.send_text conn (String.make 126 'y');
      let buf = Bytes.create 4096 in
      let n = Unix.read peer_fd buf 0 (Bytes.length buf) in
      let wire = Bytes.sub_string buf 0 n in
      let guards =
        (try
           W.send_frame conn ~opcode:3 "x";
           false
         with Invalid_argument _ -> true)
        && (try
              W.send_frame conn ~opcode:9 (String.make 126 'p');
              false
            with Invalid_argument _ -> true)
        && (try
              W.send_text conn "\xff";
              false
            with Invalid_argument _ -> true)
      in
      W.close_with conn ~code:1000
        ~reason:(String.make 122 'r' ^ "\xc3\xa9" ^ String.make 50 'r');
      let n = Unix.read peer_fd buf 0 (Bytes.length buf) in
      let close_wire = Bytes.sub_string buf 0 n in
      (try Unix.close peer_fd with _ -> ());
      conn.W.channel.N.close ();
      parse_client_frame wire = Some (1, 126, String.make 126 'y')
      && guards
      && (match parse_client_frame close_wire with
         | Some (8, 124, payload) ->
             payload = close_payload 1000 (String.make 122 'r')
         | _ -> false))
  (* peer vanishing without a close frame is 1006 *)
  && (let client_fd, peer_fd =
        Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0
      in
      let conn =
        {
          W.channel =
            {
              N.read_fd = client_fd;
              write_fd = client_fd;
              close = (fun () -> try Unix.close client_fd with _ -> ());
              tls_failure = ref None;
            };
          W.buf = "";
          W.closed = None;
          W.close_reason = "";
          W.close_sent = false;
          W.tcp_nodelay = false;
          W.protocol_failed = false;
        }
      in
      Unix.close peer_fd;
      let message = W.recv_message conn in
      conn.W.channel.N.close ();
      message = W.Closed 1006)
