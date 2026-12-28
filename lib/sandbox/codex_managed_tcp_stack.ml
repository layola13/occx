(* Transparent-TCP TUN stack: the smoltcp interface/socket-set
   drive loop and the TCP state machine it runs, transcribed as a
   pure packet-in/packet-out core plus the fd drive loop.

   Upstream: codex-rs/linux-sandbox/src/managed_tcp_stack.rs
   (Ingress device, tcp_endpoints admission, Session pump,
   transfer, interface(), run()), managed_tcp.rs (Relay
   prepare/serve readiness probe, accept_with_backoff, connect()
   SOCKS5 negotiation), tcp_namespace.rs create() (C stub
   caml_codex_tcp_namespace_create in sandbox_stubs.c),
   tcp_net_setup.rs dispatch/receive/resolver (pure decisions in
   Codex_linux_managed_proxy_routing). The TCP wire behaviour is smoltcp's
   socket::tcp (State, listen/close/abort, retransmission and
   flow control, any_ip interface) as driven by that file.
   Baseline: openai/codex HEAD 52baeae.

   The kernel still owns the native client sockets. Only the
   managed SOCKS bridge can supply an upstream stream, and only
   after it has approved the destination: a listener is allocated
   only for an opening SYN, the handshake completes against the
   stack, and the upstream connect runs off-loop under a
   MAX_FLOWS permit. No network testing this round (user hard
   rule 2026-12-23); the core is exercised only by construction.

   ococ reuse: C stub shape from ococ lib/spawn_stubs.c; ococ
   sqrequest carries opencode proxy semantics and is not reused
   (CONTRACT section 6). *)

external tcp_namespace_create_stub : unit -> int * int * int
  = "caml_codex_tcp_namespace_create"

external move_fd_above_stdio : int -> int
  = "caml_codex_move_fd_above_stdio"

external fcntl_getfl : int -> int = "caml_codex_fcntl_getfl"

let mtu = 1500
let max_flows = 128
let window = 32 * 1024
let timeout_s = 10.0
let probe_ip = "198.18.0.0"
let probe_port = 9

(* ---- endpoints ---- *)

type endpoint = { ip : string; port : int }
type endpoints = endpoint * endpoint (* (src, dst) *)

let endpoint_to_string e = Printf.sprintf "%s:%d" e.ip e.port

(* ---- IP/TCP wire codec (etherparse admission + smoltcp wire) ---- *)

type ip_version = V4 | V6

type tcp_segment = {
  version : ip_version;
  src : endpoint;
  dst : endpoint;
  seq : int32;
  ack : int32;
  flags : int; (* FIN 0x01 SYN 0x02 RST 0x04 PSH 0x08 ACK 0x10 *)
  window : int;
  payload : string;
}

let flag_fin = 0x01
let flag_syn = 0x02
let flag_rst = 0x04
let flag_psh = 0x08
let flag_ack = 0x10

let u16 s i = (Char.code s.[i] lsl 8) lor Char.code s.[i + 1]

let u32 s i =
  Int32.logor
    (Int32.shift_left (Int32.of_int (u16 s i)) 16)
    (Int32.of_int (u16 s (i + 2)))

let put_u16 b i v =
  Bytes.set b i (Char.chr ((v lsr 8) land 0xff));
  Bytes.set b (i + 1) (Char.chr (v land 0xff))

let put_u32 b i v =
  put_u16 b i (Int32.to_int (Int32.shift_right_logical v 16));
  put_u16 b (i + 2) (Int32.to_int (Int32.logand v 0xffffl))

let ipv4_bytes ip =
  match String.split_on_char '.' ip with
  | [ a; b; c; d ] -> (
      match
        ( int_of_string_opt a,
          int_of_string_opt b,
          int_of_string_opt c,
          int_of_string_opt d )
      with
      | Some a, Some b, Some c, Some d
        when List.for_all (fun x -> 0 <= x && x <= 255) [ a; b; c; d ] ->
          Some (Bytes.of_string (String.make 4 '\x00') |> fun buf ->
                Bytes.set buf 0 (Char.chr a);
                Bytes.set buf 1 (Char.chr b);
                Bytes.set buf 2 (Char.chr c);
                Bytes.set buf 3 (Char.chr d);
                Bytes.to_string buf)
      | _ -> None)
  | _ -> None

let ipv6_bytes ip =
  (* Expand "::" and parse 8 hextets; embedded v4 tail accepted. *)
  let parse_groups text =
    if text = "" then Some []
    else
      let parts = String.split_on_char ':' text in
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | [ last ] when String.contains last '.' -> (
            match ipv4_bytes last with
            | Some v4 ->
                Some
                  (List.rev acc
                  @ [ u16 v4 0; u16 v4 2 ])
            | None -> None)
        | part :: rest -> (
            match int_of_string_opt ("0x" ^ part) with
            | Some v when 0 <= v && v <= 0xffff -> go (v :: acc) rest
            | _ -> None)
      in
      go [] parts
  in
  let groups =
    match String.split_on_char ':' ip with
    | _ -> (
        (* find "::" *)
        let rec find i =
          if i + 1 >= String.length ip then None
          else if ip.[i] = ':' && ip.[i + 1] = ':' then Some i
          else find (i + 1)
        in
        match find 0 with
        | None -> parse_groups ip
        | Some i -> (
            let head = String.sub ip 0 i in
            let tail =
              String.sub ip (i + 2) (String.length ip - i - 2)
            in
            match (parse_groups head, parse_groups tail) with
            | Some h, Some t when List.length h + List.length t <= 8 ->
                Some
                  (h
                  @ List.init
                      (8 - List.length h - List.length t)
                      (fun _ -> 0)
                  @ t)
            | _ -> None))
  in
  match groups with
  | Some groups when List.length groups = 8 ->
      let buf = Bytes.make 16 '\x00' in
      List.iteri (fun i g -> put_u16 buf (2 * i) g) groups;
      Some (Bytes.to_string buf)
  | _ -> None

let ip_bytes ip =
  if String.contains ip ':' then
    Option.map (fun b -> (V6, b)) (ipv6_bytes ip)
  else Option.map (fun b -> (V4, b)) (ipv4_bytes ip)

let ip_text version packet offset =
  match version with
  | V4 ->
      Printf.sprintf "%d.%d.%d.%d" (Char.code packet.[offset])
        (Char.code packet.[offset + 1])
        (Char.code packet.[offset + 2])
        (Char.code packet.[offset + 3])
  | V6 ->
      (* RFC 5952-ish: longest zero run compressed. *)
      let groups =
        List.init 8 (fun i -> u16 packet (offset + 2 * i))
      in
      let best_start = ref (-1) and best_len = ref 0 in
      let cur_start = ref (-1) and cur_len = ref 0 in
      List.iteri
        (fun i g ->
          if g = 0 then begin
            if !cur_start < 0 then cur_start := i;
            incr cur_len;
            if !cur_len > !best_len then begin
              best_start := !cur_start;
              best_len := !cur_len
            end
          end
          else begin
            cur_start := -1;
            cur_len := 0
          end)
        groups;
      if !best_len < 2 then
        String.concat ":"
          (List.map (Printf.sprintf "%x") groups)
      else
        let buf = Buffer.create 32 in
        let rec emit i =
          if i < 8 then
            if i = !best_start then begin
              Buffer.add_string buf "::";
              emit (i + !best_len)
            end
            else begin
              if i > 0 && Buffer.length buf > 0
                 && Buffer.nth buf (Buffer.length buf - 1) <> ':'
              then Buffer.add_char buf ':';
              Buffer.add_string buf
                (Printf.sprintf "%x" (List.nth groups i));
              emit (i + 1)
            end
        in
        emit 0;
        Buffer.contents buf

(* Internet checksum over pseudo-header + segment. *)
let checksum parts =
  let sum = ref 0 in
  let add_bytes s =
    let len = String.length s in
    let rec go i =
      if i + 1 < len then begin
        sum := !sum + u16 s i;
        go (i + 2)
      end
      else if i < len then sum := !sum + (Char.code s.[i] lsl 8)
    in
    go 0
  in
  List.iter add_bytes parts;
  while !sum lsr 16 <> 0 do
    sum := (!sum land 0xffff) + (!sum lsr 16)
  done;
  lnot !sum land 0xffff

let pseudo_header version src dst tcp_len =
  match (ip_bytes src, ip_bytes dst) with
  | Some (_, s), Some (_, d) ->
      let buf = Bytes.make (String.length s + String.length d + 4) '\x00' in
      Bytes.blit_string s 0 buf 0 (String.length s);
      Bytes.blit_string d 0 buf (String.length s) (String.length d);
      let off = String.length s + String.length d in
      Bytes.set buf (off + 1) (Char.chr 6);
      put_u16 buf (off + 2) tcp_len;
      Bytes.to_string buf
  | _ -> ignore version; ""

(* tcp_endpoints admission (managed_tcp_stack.rs): fragmenting
   payloads, non-TCP, IPv4 auth option, and IPv6 extensions other
   than hop-by-hop straight to TCP are not admitted, matching the
   extensions the stack supports. The opening-SYN predicate is
   SYN && !ACK && !RST && !FIN && dst_port != 0. *)
let parse_packet packet =
  let len = String.length packet in
  if len < 1 then None
  else
    let version = Char.code packet.[0] lsr 4 in
    let header =
      if version = 4 then
        if len < 20 then None
        else
          let ihl = (Char.code packet.[0] land 0xf) * 4 in
          let total = u16 packet 2 in
          let frag = u16 packet 6 in
          let fragmenting = frag land 0x2000 <> 0 || frag land 0x1fff <> 0 in
          let protocol = Char.code packet.[9] in
          let rec has_auth i =
            if i >= ihl || i >= len then false
            else
              let kind = Char.code packet.[i] in
              if kind = 0 then false
              else if kind = 1 then has_auth (i + 1)
              else if kind = 51 then true
              else if i + 1 < len then
                has_auth (i + max 2 (Char.code packet.[i + 1]))
              else false
          in
          if ihl < 20 || len < ihl || fragmenting || protocol <> 6
             || has_auth 20
             || (total > 0 && total < ihl)
          then None
          else
            Some
              ( V4,
                ihl,
                (if total > 0 && total <= len then total else len),
                ip_text V4 packet 12,
                ip_text V4 packet 16 )
      else if version = 6 then
        if len < 40 then None
        else
          let payload_len = u16 packet 4 in
          let total =
            if payload_len = 0 then len else min len (40 + payload_len)
          in
          let next_header = Char.code packet.[6] in
          if next_header = 6 then
            Some (V6, 40, total, ip_text V6 packet 8, ip_text V6 packet 24)
          else if next_header = 0 && len >= 48 then
            let ext_len = (Char.code packet.[41] + 1) * 8 in
            if Char.code packet.[40] = 6 && len >= 40 + ext_len then
              Some
                ( V6,
                  40 + ext_len,
                  total,
                  ip_text V6 packet 8,
                  ip_text V6 packet 24 )
            else None
          else None
      else None
    in
    match header with
    | None -> None
    | Some (version, offset, total, src_ip, dst_ip) ->
        if total < offset + 20 || len < offset + 20 then None
        else
          let data_offset = (Char.code packet.[offset + 12] lsr 4) * 4 in
          if data_offset < 20 || total < offset + data_offset then None
          else
            let segment =
              String.sub packet offset (total - offset)
            in
            (* smoltcp drops segments with a bad checksum. *)
            let expected =
              checksum
                [ pseudo_header version src_ip dst_ip
                    (String.length segment);
                  segment ]
            in
            if expected <> 0 then None
            else
              let flags = Char.code packet.[offset + 13] land 0x3f in
              Some
                { version;
                  src = { ip = src_ip; port = u16 packet offset };
                  dst = { ip = dst_ip; port = u16 packet (offset + 2) };
                  seq = u32 packet (offset + 4);
                  ack = u32 packet (offset + 8);
                  flags;
                  window = u16 packet (offset + 14);
                  payload =
                    String.sub packet (offset + data_offset)
                      (total - offset - data_offset)
                }

let is_opening_syn seg =
  seg.flags land flag_syn <> 0
  && seg.flags land flag_ack = 0
  && seg.flags land flag_rst = 0
  && seg.flags land flag_fin = 0
  && seg.dst.port <> 0

let tcp_endpoints packet =
  match parse_packet packet with
  | None -> None
  | Some seg -> Some ((seg.src, seg.dst), is_opening_syn seg)

(* Emit one IP packet carrying [seg] (src/dst already oriented
   stack -> client). IPv4: DF, TTL 64, identification from the
   interface counter. IPv6: hop limit 64, no extensions. *)
let build_packet ~ident seg =
  let tcp_len = 20 + String.length seg.payload in
  let tcp = Bytes.make tcp_len '\x00' in
  put_u16 tcp 0 seg.src.port;
  put_u16 tcp 2 seg.dst.port;
  put_u32 tcp 4 seg.seq;
  put_u32 tcp 8 seg.ack;
  Bytes.set tcp 12 (Char.chr (5 lsl 4));
  Bytes.set tcp 13 (Char.chr seg.flags);
  put_u16 tcp 14 (min seg.window 0xffff);
  Bytes.blit_string seg.payload 0 tcp 20 (String.length seg.payload);
  let csum =
    checksum
      [ pseudo_header seg.version seg.src.ip seg.dst.ip tcp_len;
        Bytes.to_string tcp ]
  in
  put_u16 tcp 16 csum;
  match (seg.version, ip_bytes seg.src.ip, ip_bytes seg.dst.ip) with
  | V4, Some (_, src), Some (_, dst) ->
      let packet = Bytes.make (20 + tcp_len) '\x00' in
      Bytes.set packet 0 (Char.chr 0x45);
      put_u16 packet 2 (20 + tcp_len);
      put_u16 packet 4 (ident land 0xffff);
      put_u16 packet 6 0x4000;
      Bytes.set packet 8 (Char.chr 64);
      Bytes.set packet 9 (Char.chr 6);
      Bytes.blit_string src 0 packet 12 4;
      Bytes.blit_string dst 0 packet 16 4;
      put_u16 packet 10
        (checksum [ Bytes.sub_string packet 0 20 ]);
      Bytes.blit tcp 0 packet 20 tcp_len;
      Bytes.to_string packet
  | V6, Some (_, src), Some (_, dst) ->
      let packet = Bytes.make (40 + tcp_len) '\x00' in
      Bytes.set packet 0 (Char.chr 0x60);
      put_u16 packet 4 tcp_len;
      Bytes.set packet 6 (Char.chr 6);
      Bytes.set packet 7 (Char.chr 64);
      Bytes.blit_string src 0 packet 8 16;
      Bytes.blit_string dst 0 packet 24 16;
      Bytes.blit tcp 0 packet 40 tcp_len;
      Bytes.to_string packet
  | _ -> ""

(* ---- smoltcp tcp::Socket state machine ---- *)

type tcp_state =
  | Closed
  | Listen
  | Syn_received
  | Established
  | Fin_wait_1
  | Fin_wait_2
  | Closing
  | Time_wait
  | Close_wait
  | Last_ack

let tcp_state_to_string = function
  | Closed -> "CLOSED"
  | Listen -> "LISTEN"
  | Syn_received -> "SYN-RECEIVED"
  | Established -> "ESTABLISHED"
  | Fin_wait_1 -> "FIN-WAIT-1"
  | Fin_wait_2 -> "FIN-WAIT-2"
  | Closing -> "CLOSING"
  | Time_wait -> "TIME-WAIT"
  | Close_wait -> "CLOSE-WAIT"
  | Last_ack -> "LAST-ACK"

(* Sequence arithmetic in the 2^32 ring (smoltcp TcpSeqNumber). *)
let seq_add seq n = Int32.add seq (Int32.of_int n)
let seq_diff a b = Int32.to_int (Int32.sub a b)
let seq_lt a b = seq_diff a b < 0
let seq_le a b = seq_diff a b <= 0

type socket = {
  mutable state : tcp_state;
  mutable local : endpoint option;
  mutable remote : endpoint option;
  mutable version : ip_version;
  mutable iss : int32;
  mutable snd_una : int32;
  mutable snd_nxt : int32;
  mutable snd_wnd : int;
  mutable rcv_nxt : int32;
  mutable rcv_wnd : int;
  (* rx assembler: contiguous bytes ready for recv, plus
     out-of-order segments keyed by sequence offset. *)
  rx_ready : Buffer.t;
  mutable rx_pending : (int32 * string) list;
  mutable rx_fin : bool;
  tx_queue : Buffer.t;
  mutable tx_fin_queued : bool;
  mutable tx_fin_sent : bool;
  mutable ack_pending : bool;
  mutable last_activity : float;
  mutable timeout : float option;
  mutable rto : float;
  mutable retransmit_at : float option;
  mutable unacked : (int32 * int * string) list;
    (* (seq, flags, payload) awaiting ACK, for retransmission *)
}

let socket_new () =
  { state = Closed;
    local = None;
    remote = None;
    version = V4;
    iss = 0l;
    snd_una = 0l;
    snd_nxt = 0l;
    snd_wnd = 0;
    rcv_nxt = 0l;
    rcv_wnd = window;
    rx_ready = Buffer.create window;
    rx_pending = [];
    rx_fin = false;
    tx_queue = Buffer.create window;
    tx_fin_queued = false;
    tx_fin_sent = false;
    ack_pending = false;
    last_activity = 0.0;
    timeout = None;
    rto = 1.0;
    retransmit_at = None;
    unacked = []
  }

let socket_is_active s = s.state <> Closed
let socket_is_listening s = s.state = Listen
let socket_may_recv s = (not s.rx_fin) && s.state <> Closed
let socket_can_recv s = Buffer.length s.rx_ready > 0

let socket_may_send s =
  match s.state with
  | Established | Close_wait -> true
  | _ -> false

let socket_can_send s =
  socket_may_send s && Buffer.length s.tx_queue < window

let socket_set_timeout s timeout = s.timeout <- timeout

(* listen(endpoint): only from Closed. *)
let socket_listen s endpoint =
  if s.state <> Closed then Error "listen: socket is not closed"
  else begin
    s.state <- Listen;
    s.local <- Some endpoint;
    Ok ()
  end

let rx_free s =
  window - Buffer.length s.rx_ready
  - List.fold_left (fun acc (_, p) -> acc + String.length p) 0 s.rx_pending

let refresh_rcv_wnd s = s.rcv_wnd <- max 0 (rx_free s)

(* close(): graceful FIN from Established/CloseWait, immediate
   close from Listen/SynReceived (smoltcp semantics). *)
let socket_close s =
  match s.state with
  | Closed | Fin_wait_1 | Fin_wait_2 | Closing | Time_wait | Last_ack ->
      ()
  | Listen | Syn_received -> s.state <- Closed
  | Established ->
      s.tx_fin_queued <- true;
      s.state <- Fin_wait_1
  | Close_wait ->
      s.tx_fin_queued <- true;
      s.state <- Last_ack

(* abort(): RST is emitted by the egress pass, then Closed. *)
let socket_abort s =
  (match s.state with
   | Closed | Listen -> ()
   | _ -> s.ack_pending <- true);
  s.state <- Closed;
  s.unacked <- [];
  s.retransmit_at <- None

(* recv: drain up to [max] contiguous bytes. *)
let socket_recv s max =
  let available = Buffer.length s.rx_ready in
  let n = min max available in
  if n = 0 then ""
  else
    let contents = Buffer.contents s.rx_ready in
    Buffer.clear s.rx_ready;
    if available > n then
      Buffer.add_string s.rx_ready
        (String.sub contents n (available - n));
    refresh_rcv_wnd s;
    (* Window reopened: tell the peer. *)
    if n > 0 then s.ack_pending <- true;
    String.sub contents 0 n

(* send: queue up to the tx buffer bound; returns bytes queued. *)
let socket_send s data =
  if not (socket_may_send s) then 0
  else
    let space = window - Buffer.length s.tx_queue in
    let n = min space (String.length data) in
    if n > 0 then Buffer.add_substring s.tx_queue data 0 n;
    n

let segment_len flags payload =
  String.length payload
  + (if flags land flag_syn <> 0 then 1 else 0)
  + (if flags land flag_fin <> 0 then 1 else 0)

(* Accept payload into the assembler at [seq]; deliver the
   contiguous prefix. Returns true when rcv_nxt advanced. *)
let assembler_insert s seq payload =
  if payload = "" then false
  else
    let offset = seq_diff seq s.rcv_nxt in
    let payload, offset =
      if offset < 0 then
        let skip = -offset in
        if skip >= String.length payload then ("", 0)
        else
          ( String.sub payload skip (String.length payload - skip),
            0 )
      else (payload, offset)
    in
    if payload = "" then false
    else if offset > rx_free s then false
    else begin
      let payload =
        let room = rx_free s - offset in
        if String.length payload > room then
          String.sub payload 0 (max 0 room)
        else payload
      in
      if payload <> "" then
        s.rx_pending <-
          (seq_add s.rcv_nxt offset, payload) :: s.rx_pending;
      let advanced = ref false in
      let rec deliver () =
        match
          List.partition
            (fun (seq, _) -> seq_diff seq s.rcv_nxt <= 0)
            s.rx_pending
        with
        | [], _ -> ()
        | ready, rest ->
            s.rx_pending <- rest;
            List.iter
              (fun (seq, data) ->
                let skip = seq_diff s.rcv_nxt seq in
                if skip < String.length data then begin
                  let chunk =
                    String.sub data skip (String.length data - skip)
                  in
                  Buffer.add_string s.rx_ready chunk;
                  s.rcv_nxt <- seq_add s.rcv_nxt (String.length chunk);
                  advanced := true
                end)
              (List.sort
                 (fun (a, _) (b, _) -> seq_diff a b)
                 ready);
            deliver ()
      in
      deliver ();
      refresh_rcv_wnd s;
      !advanced
    end

(* Process one admitted segment. [now] is interface time in
   seconds; [random_seed] supplies the ISS (smoltcp derives it
   from the interface random seed). Egress is produced by
   [socket_poll_egress]; this only mutates state and marks
   ack_pending / unacked segments. *)
let socket_process s ~now ~iss seg =
  s.last_activity <- now;
  let rst = seg.flags land flag_rst <> 0 in
  match s.state with
  | Closed -> ()
  | Listen ->
      if is_opening_syn seg then begin
        s.remote <- Some seg.src;
        s.version <- seg.version;
        s.iss <- iss;
        s.snd_una <- iss;
        s.snd_nxt <- seq_add iss 1;
        s.snd_wnd <- seg.window;
        s.rcv_nxt <- seq_add seg.seq 1;
        refresh_rcv_wnd s;
        s.state <- Syn_received;
        s.unacked <- [ (iss, flag_syn lor flag_ack, "") ];
        s.retransmit_at <- Some (now +. s.rto)
      end
  | Syn_received | Established | Fin_wait_1 | Fin_wait_2 | Closing
  | Close_wait | Last_ack | Time_wait ->
      if rst then begin
        (* Accept RST only inside the receive window. *)
        if seq_le s.rcv_nxt seg.seq
           && seq_diff seg.seq s.rcv_nxt <= max 1 s.rcv_wnd
        then begin
          s.state <- Closed;
          s.unacked <- [];
          s.retransmit_at <- None
        end
      end
      else begin
        s.snd_wnd <- seg.window;
        if seg.flags land flag_ack <> 0 then begin
          if seq_lt s.snd_una seg.ack && seq_le seg.ack s.snd_nxt
          then begin
            s.snd_una <- seg.ack;
            s.unacked <-
              List.filter
                (fun (seq, flags, payload) ->
                  seq_lt seg.ack
                    (seq_add seq (segment_len flags payload)))
                s.unacked;
            if s.unacked = [] then begin
              s.retransmit_at <- None;
              s.rto <- 1.0
            end
            else s.retransmit_at <- Some (now +. s.rto);
            (match s.state with
             | Syn_received -> s.state <- Established
             | Fin_wait_1 ->
                 if s.tx_fin_sent
                    && seq_le s.snd_nxt seg.ack
                 then s.state <- Fin_wait_2
             | Closing ->
                 if seq_le s.snd_nxt seg.ack then
                   s.state <- Time_wait
             | Last_ack ->
                 if seq_le s.snd_nxt seg.ack then s.state <- Closed
             | _ -> ())
          end
        end;
        if s.state = Established || s.state = Fin_wait_1
           || s.state = Fin_wait_2 || s.state = Close_wait
        then begin
          let data_seq =
            if seg.flags land flag_syn <> 0 then seq_add seg.seq 1
            else seg.seq
          in
          let advanced =
            assembler_insert s data_seq seg.payload
          in
          let fin_seq =
            seq_add data_seq (String.length seg.payload)
          in
          if seg.flags land flag_fin <> 0
             && seq_diff fin_seq s.rcv_nxt = 0
             && not s.rx_fin
          then begin
            s.rx_fin <- true;
            s.rcv_nxt <- seq_add s.rcv_nxt 1;
            (match s.state with
             | Established -> s.state <- Close_wait
             | Fin_wait_1 -> s.state <- Closing
             | Fin_wait_2 -> s.state <- Time_wait
             | _ -> ());
            s.ack_pending <- true
          end
          else if advanced || seg.payload <> "" then
            s.ack_pending <- true
        end
      end

(* Egress: produce the segments smoltcp would emit now -- SYN+ACK
   retransmit, data within the peer window at MSS granularity,
   FIN once the queue drains, bare ACK when ack_pending, and
   retransmission of the oldest unacked segment when the RTO
   fires (exponential backoff, capped). *)
let socket_poll_egress s ~now =
  match (s.local, s.remote) with
  | Some local, Some remote when s.state <> Closed ->
      let mss = mtu - (match s.version with V4 -> 40 | V6 -> 60) in
      let segments = ref [] in
      let emit seq flags payload =
        segments :=
          { version = s.version;
            src = local;
            dst = remote;
            seq;
            ack = s.rcv_nxt;
            flags;
            window = s.rcv_wnd;
            payload
          }
          :: !segments
      in
      let retransmit_due =
        match s.retransmit_at with
        | Some at -> now >= at && s.unacked <> []
        | None -> false
      in
      if retransmit_due then begin
        let seq, flags, payload = List.hd (List.rev s.unacked) in
        emit seq flags payload;
        s.rto <- min 60.0 (s.rto *. 2.0);
        s.retransmit_at <- Some (now +. s.rto);
        s.ack_pending <- false
      end
      else begin
        (* Fresh data / FIN. *)
        let in_flight = seq_diff s.snd_nxt s.snd_una in
        let usable = max 0 (s.snd_wnd - in_flight) in
        let queued = Buffer.contents s.tx_queue in
        let sendable = min usable (String.length queued) in
        let rec emit_data offset remaining =
          if remaining > 0 then begin
            let n = min mss remaining in
            let chunk = String.sub queued offset n in
            let flags =
              flag_ack
              lor if offset + n = String.length queued then flag_psh
                  else 0
            in
            emit s.snd_nxt flags chunk;
            s.unacked <- s.unacked @ [ (s.snd_nxt, flags, chunk) ];
            s.snd_nxt <- seq_add s.snd_nxt n;
            emit_data (offset + n) (remaining - n)
          end
        in
        if sendable > 0
           && (s.state = Established || s.state = Close_wait
               || s.state = Fin_wait_1 || s.state = Last_ack)
        then begin
          emit_data 0 sendable;
          Buffer.clear s.tx_queue;
          if sendable < String.length queued then
            Buffer.add_string s.tx_queue
              (String.sub queued sendable
                 (String.length queued - sendable));
          if s.retransmit_at = None then
            s.retransmit_at <- Some (now +. s.rto);
          s.ack_pending <- false
        end;
        if s.tx_fin_queued && not s.tx_fin_sent
           && Buffer.length s.tx_queue = 0
           && (s.state = Fin_wait_1 || s.state = Last_ack)
        then begin
          emit s.snd_nxt (flag_fin lor flag_ack) "";
          s.unacked <-
            s.unacked @ [ (s.snd_nxt, flag_fin lor flag_ack, "") ];
          s.snd_nxt <- seq_add s.snd_nxt 1;
          s.tx_fin_sent <- true;
          if s.retransmit_at = None then
            s.retransmit_at <- Some (now +. s.rto);
          s.ack_pending <- false
        end;
        if !segments = [] && s.ack_pending then begin
          emit s.snd_nxt flag_ack "";
          s.ack_pending <- false
        end
      end;
      List.rev !segments
  | _ -> []

(* poll_maintenance for one socket: inactivity timeout (the 10s
   handshake timeout; cleared once Established upstream). *)
let socket_poll_maintenance s ~now =
  match s.timeout with
  | Some timeout
    when s.state <> Closed && now -. s.last_activity >= timeout ->
      socket_abort s
  | _ -> ()

let socket_poll_delay s ~now =
  let deadlines =
    (match s.retransmit_at with Some at -> [ at ] | None -> [])
    @ (match s.timeout with
       | Some timeout when s.state <> Closed ->
           [ s.last_activity +. timeout ]
       | _ -> [])
  in
  match deadlines with
  | [] -> None
  | _ ->
      let earliest = List.fold_left min max_float deadlines in
      Some (max 0.0 (earliest -. now))

(* ---- interface (smoltcp iface::Interface, any_ip) ---- *)

type interface = {
  addresses : (string * int) list; (* (ip, prefix_len) *)
  default_v4_route : string;
  default_v6_route : string;
  any_ip : bool;
  random_seed : int64;
  mutable ident : int;
  mutable iss_counter : int32;
}

(* interface(): HardwareAddress::Ip, random seed, 192.0.2.2/32
   and ::1/128, default routes via those addresses, any_ip so
   listeners accept every destination the TUN routes in. *)
let interface_new ~random_seed =
  let addresses = [ ("192.0.2.2", 32); ("::1", 128) ] in
  if List.length addresses > 8 then
    Error "insufficient TCP interface addresses"
  else
    Ok
      { addresses;
        default_v4_route = "192.0.2.2";
        default_v6_route = "::1";
        any_ip = true;
        random_seed;
        ident = 0;
        iss_counter =
          Int32.of_int (Int64.to_int (Int64.logand random_seed 0xffffffL))
      }

let interface_next_iss iface =
  iface.iss_counter <- Int32.add iface.iss_counter 0x10000l;
  iface.iss_counter

let interface_emit iface segments =
  List.map
    (fun seg ->
      iface.ident <- iface.ident + 1;
      build_packet ~ident:iface.ident seg)
    segments

(* ---- Session pump (managed_tcp_stack.rs Session) ---- *)

type session =
  | Handshake
  | Pending of (unit -> (int, string) result option)
      (* upstream connect running off-loop; poll for completion *)
  | Open of {
      upstream_fd : int;
      mutable write_closed : bool;
      mutable read_closed : bool;
    }
  | Done

(* transfer(): WouldBlock/Interrupted move zero bytes and retry. *)
let transfer = function
  | Ok n -> (n, Ok (Some n))
  | Error (Unix.EAGAIN | Unix.EWOULDBLOCK | Unix.EINTR) -> (0, Ok None)
  | Error e -> (0, Error (Unix.error_message e))

type poll_interest = { fd : int; want_read : bool; want_write : bool }

(* Session::pump: Pending resolves to Open or aborts the flow;
   Open copies stack->upstream, half-closes upstream write when
   the client FIN lands, copies upstream->stack, closes the
   stack socket on upstream EOF, and reports poll interests. *)
let session_pump session socket =
  match session with
  | Handshake | Done -> Ok (session, [])
  | Pending poll -> (
      match poll () with
      | None -> Ok (session, [])
      | Some (Error _) ->
          Error (Unix.error_message Unix.ECONNABORTED)
      | Some (Ok upstream_fd) ->
          Ok
            ( Open
                { upstream_fd; write_closed = false; read_closed = false },
              [] ))
  | Open ({ upstream_fd; _ } as open_state) -> (
      let upstream = (Obj.magic upstream_fd : Unix.file_descr) in
      try
        if socket_can_recv socket then begin
          let data = socket_recv socket window in
          let rec write_all offset =
            if offset < String.length data then
              match
                transfer
                  (try
                     Ok
                       (Unix.write upstream
                          (Bytes.of_string data) offset
                          (String.length data - offset))
                   with Unix.Unix_error (e, _, _) -> Error e)
              with
              | _, Ok (Some n) -> write_all (offset + n)
              | _, Ok None ->
                  (* WouldBlock: requeue the unsent tail at the
                     head of the rx buffer. *)
                  let tail =
                    String.sub data offset (String.length data - offset)
                  in
                  let rest = Buffer.contents socket.rx_ready in
                  Buffer.clear socket.rx_ready;
                  Buffer.add_string socket.rx_ready tail;
                  Buffer.add_string socket.rx_ready rest;
                  refresh_rcv_wnd socket
              | _, Error e -> raise (Failure e)
          in
          write_all 0
        end;
        if (not (socket_may_recv socket))
           && not open_state.write_closed
        then begin
          Unix.shutdown upstream Unix.SHUTDOWN_SEND;
          open_state.write_closed <- true
        end;
        if (not open_state.read_closed) && socket_can_send socket
        then begin
          let space = window - Buffer.length socket.tx_queue in
          let buf = Bytes.create space in
          match
            transfer
              (try Ok (Unix.read upstream buf 0 space)
               with Unix.Unix_error (e, _, _) -> Error e)
          with
          | _, Ok (Some 0) ->
              socket_close socket;
              open_state.read_closed <- true
          | _, Ok (Some n) ->
              ignore (socket_send socket (Bytes.sub_string buf 0 n))
          | _, Ok None -> ()
          | _, Error e -> raise (Failure e)
        end;
        let want_read =
          (not open_state.read_closed) && socket_can_send socket
        in
        let want_write = socket_can_recv socket in
        let interests =
          if want_read || want_write then
            [ { fd = upstream_fd; want_read; want_write } ]
          else []
        in
        Ok (session, interests)
      with
      | Failure e -> Error e
      | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e))

(* ---- run(): the drive loop ---- *)

type flow = { socket : socket; mutable session : session }

(* Poll timeout policy: pending approvals cap the wait at 25ms;
   otherwise the interface poll delay, or block indefinitely. *)
let poll_timeout_ms ~pending ~poll_delay_ms =
  if pending then
    match poll_delay_ms with
    | Some delay -> min delay 25
    | None -> 25
  else match poll_delay_ms with Some delay -> delay | None -> -1

(* run(fd, proxy, names, started): set the TUN nonblocking, build
   the interface, then loop: maintenance, one ingress packet
   (empty packet is UnexpectedEof; non-admitted packets drop; an
   opening SYN allocates a listener unless MAX_FLOWS flows are
   live, in which case the kernel retries when a slot opens),
   egress, flow retain/pump (inactive sockets are removed;
   Handshake+Established/CloseWait clears the timeout and either
   answers the readiness probe -- dst must be 198.18.0.0:9 and
   the owner capture must succeed -- or starts the upstream
   connect under a permit, staying Handshake while no permit is
   free), egress until quiescent, poll with the computed timeout
   (EINTR retries). [connect] is the SOCKS bridge connect,
   [capture_owner] the pending-owner capture, [started] the
   readiness oneshot. Returns only on a fatal TUN/poll error. *)
let run ~tun_fd ~connect ~capture_owner ~started =
  let tun = (Obj.magic tun_fd : Unix.file_descr) in
  Unix.set_nonblock tun;
  match interface_new ~random_seed:(Int64.of_int (Unix.getpid ())) with
  | Error e -> Error e
  | Ok iface ->
      let clock_start = Unix.gettimeofday () in
      let now () = Unix.gettimeofday () -. clock_start in
      let started = ref (Some started) in
      let flows : (endpoints, flow) Hashtbl.t = Hashtbl.create 128 in
      let permits = ref max_flows in
      let write_packet packet =
        let rec go offset =
          if offset < String.length packet then
            match
              transfer
                (try
                   Ok
                     (Unix.write tun (Bytes.of_string packet) offset
                        (String.length packet - offset))
                 with Unix.Unix_error (e, _, _) -> Error e)
            with
            | _, Ok (Some n) -> go (offset + n)
            | _, Ok None -> () (* TUN backpressure: drop *)
            | _, Error _ -> ()
        in
        go 0
      in
      let egress_all () =
        let changed = ref false in
        Hashtbl.iter
          (fun _ flow ->
            let segments = socket_poll_egress flow.socket ~now:(now ()) in
            if segments <> [] then changed := true;
            List.iter write_packet (interface_emit iface segments))
          flows;
        !changed
      in
      let rec loop () =
        let t = now () in
        Hashtbl.iter
          (fun _ flow -> socket_poll_maintenance flow.socket ~now:t)
          flows;
        (* Ingress: exactly the admitted frame is handed to the
           stack (Ingress device); transmission is the TUN's. *)
        let ingress_result =
          let buf = Bytes.create (mtu + 64) in
          match
            transfer
              (try Ok (Unix.read tun buf 0 (Bytes.length buf))
               with Unix.Unix_error (e, _, _) -> Error e)
          with
          | _, Ok (Some 0) ->
              Error (Unix.error_message Unix.EPIPE)
              (* UnexpectedEof on an empty packet *)
          | _, Ok (Some n) ->
              let packet = Bytes.sub_string buf 0 n in
              (match parse_packet packet with
               | None -> Ok ()
               | Some seg ->
                   let key = (seg.src, seg.dst) in
                   if is_opening_syn seg
                      && not (Hashtbl.mem flows key)
                   then begin
                     if Hashtbl.length flows < max_flows then begin
                       let socket = socket_new () in
                       socket_set_timeout socket (Some timeout_s);
                       socket.last_activity <- t;
                       (match socket_listen socket seg.dst with
                        | Ok () ->
                            Hashtbl.add flows key
                              { socket; session = Handshake }
                        | Error _ -> ())
                     end
                     (* else: kernel retries when a slot opens *)
                   end;
                   (match Hashtbl.find_opt flows key with
                    | Some flow ->
                        socket_process flow.socket ~now:t
                          ~iss:(interface_next_iss iface) seg
                    | None -> ());
                   Ok ())
          | _, Ok None -> Ok ()
          | _, Error e -> Error e
        in
        match ingress_result with
        | Error e -> Error e
        | Ok () ->
            ignore (egress_all ());
            let poll_fds =
              ref
                [ { fd = tun_fd; want_read = true; want_write = false } ]
            in
            let pending = ref false in
            let dead = ref [] in
            Hashtbl.iter
              (fun ((src, dst) as key) flow ->
                if not (socket_is_active flow.socket) then
                  dead := key :: !dead
                else begin
                  (match flow.session with
                   | Handshake
                     when flow.socket.state = Established
                          || flow.socket.state = Close_wait ->
                       socket_set_timeout flow.socket None;
                       (match !started with
                        | Some send_started ->
                            started := None;
                            let result =
                              if dst.ip = probe_ip
                                 && dst.port = probe_port
                              then
                                match capture_owner src dst with
                                | Ok () -> Ok src
                                | Error e -> Error e
                              else
                                Error "unexpected readiness destination"
                            in
                            send_started result;
                            socket_close flow.socket;
                            flow.session <- Done
                        | None ->
                            if !permits <= 0 then pending := true
                            else begin
                              decr permits;
                              let poll_connect =
                                connect src dst (fun () ->
                                    incr permits)
                              in
                              flow.session <- Pending poll_connect
                            end)
                   | _ -> ());
                  (match session_pump flow.session flow.socket with
                   | Ok (session, interests) ->
                       flow.session <- session;
                       poll_fds := !poll_fds @ interests
                   | Error _ ->
                       socket_abort flow.socket;
                       flow.session <- Done);
                  (match flow.session with
                   | Pending _ -> pending := true
                   | _ -> ())
                end)
              flows;
            List.iter (Hashtbl.remove flows) !dead;
            while egress_all () do
              ()
            done;
            let delay_ms =
              let delays =
                Hashtbl.fold
                  (fun _ flow acc ->
                    match socket_poll_delay flow.socket ~now:(now ()) with
                    | Some d -> d :: acc
                    | None -> acc)
                  flows []
              in
              match delays with
              | [] -> None
              | _ ->
                  Some
                    (int_of_float
                       (List.fold_left min max_float delays *. 1000.0))
            in
            let timeout_ms =
              poll_timeout_ms ~pending:!pending
                ~poll_delay_ms:delay_ms
            in
            let read_fds =
              List.filter_map
                (fun interest ->
                  if interest.want_read then
                    Some (Obj.magic interest.fd : Unix.file_descr)
                  else None)
                !poll_fds
            in
            let write_fds =
              List.filter_map
                (fun interest ->
                  if interest.want_write then
                    Some (Obj.magic interest.fd : Unix.file_descr)
                  else None)
                !poll_fds
            in
            let select_timeout =
              if timeout_ms < 0 then -1.0
              else float_of_int timeout_ms /. 1000.0
            in
            (try
               ignore
                 (Unix.select read_fds write_fds [] select_timeout)
             with Unix.Unix_error (Unix.EINTR, _, _) -> ());
            loop ()
      in
      loop ()

(* ---- tcp_namespace.rs create() binding ---- *)

(* create(): the C stub runs unshare/id-maps/TUN/ioctl/route/DNS
   bind/capability-drop; descriptors are moved above stdio here
   (proxy_lifecycle move_fd_above_stdio), in tun/udp/tcp order. *)
let tcp_namespace_create () =
  try
    let tun, udp, tcp = tcp_namespace_create_stub () in
    Ok
      ( move_fd_above_stdio tun,
        move_fd_above_stdio udp,
        move_fd_above_stdio tcp )
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* ---- managed_tcp.rs Relay + connect ---- *)

type relay = {
  tun_fd : int;
  ready_write : Unix.file_descr;
  proxy : endpoint;
  dns_udp_fd : int;
  dns_tcp_fd : int;
}

(* Relay::prepare: transparent TCP requires a managed SOCKS5
   proxy; the three namespace descriptors are received (validated
   and claimed CLOEXEC) and the readiness pipe is created. *)
let relay_prepare ~fds ~proxy =
  match proxy with
  | None -> Error "transparent TCP requires managed SOCKS5"
  | Some proxy -> (
      match Codex_linux_managed_proxy_routing.tcp_receive_validate fds with
      | Error e -> Error e
      | Ok [ tun; udp; tcp ] ->
          let reader, writer = Unix.pipe () in
          Ok
            ( { tun_fd = tun;
                ready_write = writer;
                proxy;
                dns_udp_fd = udp;
                dns_tcp_fd = tcp
              },
              reader )
      | Ok _ -> Error "invalid transparent TCP descriptors")

(* accept_with_backoff: EINTR/ECONNABORTED retry immediately,
   EMFILE/ENFILE/ENOBUFS/ENOMEM sleep 100ms, anything else fails.
   Decision table in Codex_linux_managed_proxy_routing; loop here. *)
let accept_with_backoff listener =
  let rec go () =
    try Ok (Unix.accept listener)
    with Unix.Unix_error (e, _, _) -> (
        match Codex_linux_managed_proxy_routing.accept_decision_of_errno e with
        | Codex_linux_managed_proxy_routing.Accept_retry -> go ()
        | Codex_linux_managed_proxy_routing.Accept_backoff_100ms ->
            Unix.sleepf 0.1;
            go ()
        | Codex_linux_managed_proxy_routing.Accept_fail ->
            Error (Unix.error_message e))
  in
  go ()

(* connect(source, target, proxy, names): resolve the synthetic
   name (domain form when assigned, socket-address form
   otherwise), capture the pending owner, connect to the proxy
   with the 10s timeout on framing/negotiation, SOCKS5
   no-auth greeting, CONNECT, wait for the approval reply
   without the handshake timeout (the trusted proxy owns the
   approval deadline; an abort sets linger 0 so both bridge
   copies wake), validate the success reply, set nonblocking.
   [lookup_name], [capture_owner] and [wait_for_reply] are the
   DNS-table / pending-owner bindings. *)
let socks_connect ~source ~target ~proxy ~lookup_name ~capture_owner
    ~wait_for_reply =
  match lookup_name target.ip with
  | Error e -> Error e
  | Ok host -> (
      match capture_owner source target with
      | Error e -> Error e
      | Ok owner -> (
          let upstream_ref = ref None in
          try
            let addr =
              Unix.ADDR_INET
                (Unix.inet_addr_of_string proxy.ip, proxy.port)
            in
            let upstream = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
            upstream_ref := Some upstream;
            Unix.setsockopt_float upstream Unix.SO_RCVTIMEO timeout_s;
            Unix.setsockopt_float upstream Unix.SO_SNDTIMEO timeout_s;
            Unix.connect upstream addr;
            let write_all data =
              let rec go offset =
                if offset < String.length data then
                  go
                    (offset
                    + Unix.write upstream (Bytes.of_string data) offset
                        (String.length data - offset))
              in
              go 0
            in
            let read_exact n =
              let buf = Bytes.create n in
              let rec go offset =
                if offset < n then begin
                  let read = Unix.read upstream buf offset (n - offset) in
                  if read = 0 then raise End_of_file;
                  go (offset + read)
                end
              in
              go 0;
              Bytes.to_string buf
            in
            write_all Codex_linux_managed_proxy_routing.socks5_greeting;
            let selection = read_exact 2 in
            if selection
               <> Codex_linux_managed_proxy_routing.socks5_noauth_selection
            then begin
              Unix.close upstream;
              Error "managed SOCKS5 handshake failed"
            end
            else begin
              let request =
                match host with
                | Some host ->
                    Codex_linux_managed_proxy_routing.socks5_connect_request_domain
                      host target.port
                | None -> (
                    match ipv4_bytes target.ip with
                    | Some bytes ->
                        Codex_linux_managed_proxy_routing
                        .socks5_connect_request_ipv4
                          ( Char.code bytes.[0],
                            Char.code bytes.[1],
                            Char.code bytes.[2],
                            Char.code bytes.[3] )
                          target.port
                    | None ->
                        (* IPv6 literal form: ATYP 4. *)
                        let buf = Bytes.make 22 '\x00' in
                        Bytes.set buf 0 '\x05';
                        Bytes.set buf 1 '\x01';
                        Bytes.set buf 3 '\x04';
                        (match ipv6_bytes target.ip with
                         | Some bytes ->
                             Bytes.blit_string bytes 0 buf 4 16
                         | None -> ());
                        put_u16 buf 20 target.port;
                        Bytes.to_string buf)
              in
              write_all request;
              match wait_for_reply owner upstream with
              | Error e ->
                  (try
                     Unix.setsockopt_optint upstream Unix.SO_LINGER
                       (Some 0)
                   with Unix.Unix_error _ -> ());
                  Unix.close upstream;
                  Error e
              | Ok () ->
                  Unix.setsockopt_float upstream Unix.SO_RCVTIMEO
                    timeout_s;
                  (* CommandResponse::read_from consumes the whole
                     frame (bound address by ATYP) before the reply
                     check, so a denied CONNECT closes cleanly with
                     no unread bytes forcing a reset. *)
                  let head = read_exact 4 in
                  let rest =
                    match head.[3] with
                    | '\x01' -> read_exact 6
                    | '\x03' ->
                        let name_len = read_exact 1 in
                        name_len
                        ^ read_exact (Char.code name_len.[0] + 2)
                    | '\x04' -> read_exact 18
                    | _ ->
                        raise
                          (Failure "invalid managed SOCKS5 success reply")
                  in
                  (match
                     Codex_linux_managed_proxy_routing.socks5_validate_reply
                       (head ^ rest)
                   with
                   | Ok _ -> ()
                   | Error e -> raise (Failure e));
                  Unix.set_nonblock upstream;
                  Ok (Obj.magic upstream : int)
            end
          with
          | Failure e ->
              (* Denied/failed CONNECT never yields or leaks an
                 upstream stream (managed_tcp_relay_tests). *)
              (match !upstream_ref with
               | Some upstream -> (try Unix.close upstream with _ -> ())
               | None -> ());
              Error e
          | End_of_file ->
              (match !upstream_ref with
               | Some upstream -> (try Unix.close upstream with _ -> ())
               | None -> ());
              Error "managed SOCKS5 handshake failed"
          | Unix.Unix_error (e, _, _) ->
              (match !upstream_ref with
               | Some upstream -> (try Unix.close upstream with _ -> ())
               | None -> ());
              Error (Unix.error_message e)))

(* Relay::serve sequence: synthetic DNS first, stack thread
   (exit(1) on stack exit so workload cleanup triggers), native
   readiness probe through the TUN to 198.18.0.0:9 (never issued
   by DNS or forwarded upstream), source check, then release the
   workload with one byte on the ready pipe. The thread/fork and
   probe socket are executor wiring supplied by the caller;
   [serve_dns] and [spawn_stack] carry them. *)
let relay_serve relay ~serve_dns ~spawn_stack ~probe =
  match serve_dns relay.dns_udp_fd relay.dns_tcp_fd with
  | Error e -> Error e
  | Ok () -> (
      match spawn_stack relay.tun_fd relay.proxy with
      | Error e -> Error e
      | Ok readiness -> (
          match probe { ip = probe_ip; port = probe_port } with
          | Error e -> Error e
          | Ok local_source -> (
              match readiness () with
              | Error e -> Error e
              | Ok source ->
                  if source <> local_source then
                    Error "unexpected readiness source"
                  else begin
                    ignore
                      (Unix.write relay.ready_write
                         (Bytes.of_string "\x01") 0 1);
                    Ok ()
                  end)))
