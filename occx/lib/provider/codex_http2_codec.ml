(* HTTP/2 frame + HPACK codec (provider partition).

   Extracted verbatim from Codex_root_wiring section 5 so the
   native engine (Codex_http2_engine, driven by
   Codex_native_http under Codex_transport) can execute the
   codec without a dependency cycle through the root wiring.
   Codex_root_wiring includes this module, so every
   Codex_root_wiring.h2_*/hpack_* name is unchanged. *)

module EU = Codex_encoding_utilities

let codec_starts_with = EU.starts_with
let codec_lowercase = String.lowercase_ascii

(* ================================================================= *)
(* 5. HTTP/2 frames and HPACK                                        *)
(* ================================================================= *)

(* Upstream delegates HTTP/2 to reqwest/h2: it is negotiated
   by ALPN (macOS rustls path advertises [h2; http/1.1]),
   forced by http2_prior_knowledge (which also forces rustls,
   because native TLS may lack ALPN; used for gRPC-shaped
   SDK traffic), and kept alive by http2_keep_alive(interval,
   timeout) PINGs while a request stream is open. sqrequest
   advertises ALPN http/1.1 only, so h2 is never negotiated
   through the engine today and prior-knowledge h2c is the
   only shape the existing workload-identity gRPC client
   speaks (Codex_workload_identity, literal-only HPACK, no
   Huffman). The frame/HPACK semantics below are the RFC 9113
   / RFC 7541 contract that stack implements, transcribed so
   the engine extension and the gRPC client share one codec;
   until ALPN offers h2, presenting these frames to a server
   that negotiated http/1.1 would be a protocol error, and
   the negotiation decision records that. *)

type h2_negotiation =
  | H2_alpn_negotiated
  | H2_prior_knowledge
  | H2_not_negotiated_http11

let h2_negotiation ~alpn_selected ~prior_knowledge =
  if prior_knowledge then H2_prior_knowledge
  else
    match alpn_selected with
    | Some "h2" -> H2_alpn_negotiated
    | _ -> H2_not_negotiated_http11

let sqrequest_alpn_offer = [ "http/1.1" ]
let upstream_macos_alpn_offer = [ "h2"; "http/1.1" ]

let h2_client_preface = "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n"

(* Frame header: 24-bit length, 8-bit type, 8-bit flags,
   31-bit stream identifier with the reserved high bit clear
   on send and ignored on receipt. *)
type h2_frame_type =
  | H2_data
  | H2_headers
  | H2_priority
  | H2_rst_stream
  | H2_settings
  | H2_push_promise
  | H2_ping
  | H2_goaway
  | H2_window_update
  | H2_continuation
  | H2_unknown of int

let h2_frame_type_of_int = function
  | 0 -> H2_data
  | 1 -> H2_headers
  | 2 -> H2_priority
  | 3 -> H2_rst_stream
  | 4 -> H2_settings
  | 5 -> H2_push_promise
  | 6 -> H2_ping
  | 7 -> H2_goaway
  | 8 -> H2_window_update
  | 9 -> H2_continuation
  | n -> H2_unknown n

let h2_frame_type_to_int = function
  | H2_data -> 0
  | H2_headers -> 1
  | H2_priority -> 2
  | H2_rst_stream -> 3
  | H2_settings -> 4
  | H2_push_promise -> 5
  | H2_ping -> 6
  | H2_goaway -> 7
  | H2_window_update -> 8
  | H2_continuation -> 9
  | H2_unknown n -> n

let h2_frame_type_to_string = function
  | H2_data -> "DATA"
  | H2_headers -> "HEADERS"
  | H2_priority -> "PRIORITY"
  | H2_rst_stream -> "RST_STREAM"
  | H2_settings -> "SETTINGS"
  | H2_push_promise -> "PUSH_PROMISE"
  | H2_ping -> "PING"
  | H2_goaway -> "GOAWAY"
  | H2_window_update -> "WINDOW_UPDATE"
  | H2_continuation -> "CONTINUATION"
  | H2_unknown n -> Printf.sprintf "UNKNOWN(%d)" n

(* Flag bits, per type. Unknown flags are ignored on receipt;
   the named bits are the only ones a sender sets. *)
let h2_flag_end_stream = 0x1
let h2_flag_end_headers = 0x4
let h2_flag_padded = 0x8
let h2_flag_priority = 0x20
let h2_flag_ack = 0x1

type h2_frame = {
  frame_type : h2_frame_type;
  frame_flags : int;
  frame_stream_id : int;
  frame_payload : string;
}

let h2_default_max_frame_size = 16_384
let h2_max_max_frame_size = 16_777_215
let h2_default_initial_window = 65_535
let h2_max_window = 2_147_483_647

let h2_encode_frame frame =
  let len = String.length frame.frame_payload in
  let header = Bytes.make 9 '\x00' in
  Bytes.set header 0 (Char.chr ((len lsr 16) land 0xff));
  Bytes.set header 1 (Char.chr ((len lsr 8) land 0xff));
  Bytes.set header 2 (Char.chr (len land 0xff));
  Bytes.set header 3 (Char.chr (h2_frame_type_to_int frame.frame_type));
  Bytes.set header 4 (Char.chr (frame.frame_flags land 0xff));
  let sid = frame.frame_stream_id land 0x7fff_ffff in
  for i = 0 to 3 do
    Bytes.set header (5 + i)
      (Char.chr ((sid lsr (24 - (8 * i))) land 0xff))
  done;
  Bytes.to_string header ^ frame.frame_payload

(* Decode one frame from the front of [data]: Ok None = more
   bytes needed, Error = connection error with the RFC error
   name. A frame larger than the receiver's advertised
   SETTINGS_MAX_FRAME_SIZE is FRAME_SIZE_ERROR; the check is
   on the header alone, before the payload arrives. *)
let h2_decode_frame ~max_frame_size data =
  let n = String.length data in
  if n < 9 then Ok None
  else
    let len =
      (Char.code data.[0] lsl 16)
      lor (Char.code data.[1] lsl 8)
      lor Char.code data.[2]
    in
    if len > max_frame_size then Error "FRAME_SIZE_ERROR"
    else if n < 9 + len then Ok None
    else
      let stream_id =
        ((Char.code data.[5] land 0x7f) lsl 24)
        lor (Char.code data.[6] lsl 16)
        lor (Char.code data.[7] lsl 8)
        lor Char.code data.[8]
      in
      Ok
        (Some
           ( { frame_type = h2_frame_type_of_int (Char.code data.[3]);
               frame_flags = Char.code data.[4];
               frame_stream_id = stream_id;
               frame_payload = String.sub data 9 len },
             9 + len ))

(* Error codes (RST_STREAM / GOAWAY payloads). *)
let h2_error_name = function
  | 0 -> "NO_ERROR"
  | 1 -> "PROTOCOL_ERROR"
  | 2 -> "INTERNAL_ERROR"
  | 3 -> "FLOW_CONTROL_ERROR"
  | 4 -> "SETTINGS_TIMEOUT"
  | 5 -> "STREAM_CLOSED"
  | 6 -> "FRAME_SIZE_ERROR"
  | 7 -> "REFUSED_STREAM"
  | 8 -> "CANCEL"
  | 9 -> "COMPRESSION_ERROR"
  | 10 -> "CONNECT_ERROR"
  | 11 -> "ENHANCE_YOUR_CALM"
  | 12 -> "INADEQUATE_SECURITY"
  | 13 -> "HTTP_1_1_REQUIRED"
  | n -> Printf.sprintf "UNKNOWN_ERROR(%d)" n

let h2_u32_payload value =
  String.init 4 (fun i ->
      Char.chr ((value lsr (24 - (8 * i))) land 0xff))

let h2_read_u32 payload offset =
  if offset < 0 || offset + 4 > String.length payload then None
  else
    Some
      ((Char.code payload.[offset] lsl 24)
       lor (Char.code payload.[offset + 1] lsl 16)
       lor (Char.code payload.[offset + 2] lsl 8)
       lor Char.code payload.[offset + 3])

let h2_rst_stream_frame ~stream_id ~error_code =
  { frame_type = H2_rst_stream; frame_flags = 0;
    frame_stream_id = stream_id;
    frame_payload = h2_u32_payload error_code }

let h2_goaway_frame ~last_stream_id ~error_code ~debug =
  { frame_type = H2_goaway; frame_flags = 0; frame_stream_id = 0;
    frame_payload =
      h2_u32_payload (last_stream_id land 0x7fff_ffff)
      ^ h2_u32_payload error_code ^ debug }

let h2_parse_goaway payload =
  match (h2_read_u32 payload 0, h2_read_u32 payload 4) with
  | Some last, Some code ->
      let debug =
        if String.length payload > 8 then
          String.sub payload 8 (String.length payload - 8)
        else ""
      in
      Some (last land 0x7fff_ffff, code, debug)
  | _ -> None

let h2_ping_frame ~ack payload =
  { frame_type = H2_ping;
    frame_flags = (if ack then h2_flag_ack else 0);
    frame_stream_id = 0; frame_payload = payload }

(* PING is exactly 8 opaque bytes on stream 0; a non-ACK ping
   is answered with an ACK carrying the same payload, an ACK
   is never answered. Keepalive (http2_keep_alive) sends a
   ping every interval while a stream is open and fails the
   connection if no ACK arrives within the timeout. *)
let h2_ping_decision frame =
  if frame.frame_type <> H2_ping then `Not_ping
  else if frame.frame_stream_id <> 0 then `Connection_error "PROTOCOL_ERROR"
  else if String.length frame.frame_payload <> 8 then
    `Connection_error "FRAME_SIZE_ERROR"
  else if frame.frame_flags land h2_flag_ack <> 0 then `Ack_received
  else `Send_ack frame.frame_payload

type h2_keepalive = { ping_interval_ms : int; ping_timeout_ms : int }

let h2_keepalive_decision ~now_ms ~last_ack_ms ~ping_sent_ms keepalive =
  match ping_sent_ms with
  | Some sent when now_ms - sent > keepalive.ping_timeout_ms ->
      `Connection_dead
  | Some _ -> `Await_ack
  | None ->
      if now_ms - last_ack_ms >= keepalive.ping_interval_ms then
        `Send_ping
      else `Idle

(* SETTINGS: identifier/value pairs, stream 0 only, ACK has
   empty payload and is never itself acknowledged. The first
   frame from each peer must be SETTINGS. Validation: push
   0/1, initial window <= 2^31-1, max frame size in
   [2^14, 2^24-1]; unknown identifiers are ignored. *)
type h2_setting =
  | Setting_header_table_size of int
  | Setting_enable_push of bool
  | Setting_max_concurrent_streams of int
  | Setting_initial_window_size of int
  | Setting_max_frame_size of int
  | Setting_max_header_list_size of int
  | Setting_unknown of int * int

let h2_setting_id = function
  | Setting_header_table_size _ -> 1
  | Setting_enable_push _ -> 2
  | Setting_max_concurrent_streams _ -> 3
  | Setting_initial_window_size _ -> 4
  | Setting_max_frame_size _ -> 5
  | Setting_max_header_list_size _ -> 6
  | Setting_unknown (id, _) -> id

let h2_setting_value = function
  | Setting_header_table_size v
  | Setting_max_concurrent_streams v
  | Setting_initial_window_size v
  | Setting_max_frame_size v
  | Setting_max_header_list_size v ->
      v
  | Setting_enable_push b -> if b then 1 else 0
  | Setting_unknown (_, v) -> v

let h2_settings_frame settings =
  let payload =
    String.concat ""
      (List.map
         (fun setting ->
           let id = h2_setting_id setting in
           String.make 1 (Char.chr ((id lsr 8) land 0xff))
           ^ String.make 1 (Char.chr (id land 0xff))
           ^ h2_u32_payload (h2_setting_value setting))
         settings)
  in
  { frame_type = H2_settings; frame_flags = 0; frame_stream_id = 0;
    frame_payload = payload }

let h2_settings_ack_frame =
  { frame_type = H2_settings; frame_flags = h2_flag_ack;
    frame_stream_id = 0; frame_payload = "" }

let h2_parse_settings frame =
  if frame.frame_stream_id <> 0 then Error "PROTOCOL_ERROR"
  else if frame.frame_flags land h2_flag_ack <> 0 then
    if frame.frame_payload = "" then Ok []
    else Error "FRAME_SIZE_ERROR"
  else if String.length frame.frame_payload mod 6 <> 0 then
    Error "FRAME_SIZE_ERROR"
  else
    let rec go offset acc =
      if offset >= String.length frame.frame_payload then
        Ok (List.rev acc)
      else
        let id =
          (Char.code frame.frame_payload.[offset] lsl 8)
          lor Char.code frame.frame_payload.[offset + 1]
        in
        match h2_read_u32 frame.frame_payload (offset + 2) with
        | None -> Error "FRAME_SIZE_ERROR"
        | Some value ->
            let setting =
              match id with
              | 1 -> Ok (Setting_header_table_size value)
              | 2 ->
                  if value = 0 then Ok (Setting_enable_push false)
                  else if value = 1 then Ok (Setting_enable_push true)
                  else Error "PROTOCOL_ERROR"
              | 3 -> Ok (Setting_max_concurrent_streams value)
              | 4 ->
                  if value > h2_max_window then
                    Error "FLOW_CONTROL_ERROR"
                  else Ok (Setting_initial_window_size value)
              | 5 ->
                  if
                    value < h2_default_max_frame_size
                    || value > h2_max_max_frame_size
                  then Error "PROTOCOL_ERROR"
                  else Ok (Setting_max_frame_size value)
              | 6 -> Ok (Setting_max_header_list_size value)
              | other -> Ok (Setting_unknown (other, value))
            in
            (match setting with
             | Error e -> Error e
             | Ok setting -> go (offset + 6) (setting :: acc))
    in
    go 0 []

(* Stream states and the transitions a client observes.
   Client-initiated streams are odd, server-initiated even;
   stream 0 is the connection. Sending on a half-closed(local)
   or closed stream, or receiving DATA on idle, is a
   connection/stream error per the table. *)
type h2_stream_state =
  | Stream_idle
  | Stream_open
  | Stream_half_closed_local
  | Stream_half_closed_remote
  | Stream_reserved_local
  | Stream_reserved_remote
  | Stream_closed

let h2_stream_state_to_string = function
  | Stream_idle -> "idle"
  | Stream_open -> "open"
  | Stream_half_closed_local -> "half-closed(local)"
  | Stream_half_closed_remote -> "half-closed(remote)"
  | Stream_reserved_local -> "reserved(local)"
  | Stream_reserved_remote -> "reserved(remote)"
  | Stream_closed -> "closed"

type h2_stream_event =
  | Event_send_headers of bool (* end_stream *)
  | Event_recv_headers of bool
  | Event_send_data of bool
  | Event_recv_data of bool
  | Event_send_rst
  | Event_recv_rst
  | Event_recv_push_promise
  | Event_send_push_promise

let h2_stream_transition state event =
  match (state, event) with
  | Stream_idle, Event_send_headers true ->
      Ok Stream_half_closed_local
  | Stream_idle, Event_send_headers false -> Ok Stream_open
  | Stream_idle, Event_recv_headers true ->
      Ok Stream_half_closed_remote
  | Stream_idle, Event_recv_headers false -> Ok Stream_open
  | Stream_idle, Event_recv_push_promise -> Ok Stream_reserved_remote
  | Stream_idle, Event_send_push_promise -> Ok Stream_reserved_local
  | Stream_reserved_remote, Event_recv_headers true -> Ok Stream_closed
  | Stream_reserved_remote, Event_recv_headers false ->
      Ok Stream_half_closed_local
  | Stream_reserved_local, Event_send_headers true -> Ok Stream_closed
  | Stream_reserved_local, Event_send_headers false ->
      Ok Stream_half_closed_remote
  | Stream_open, Event_send_data true -> Ok Stream_half_closed_local
  | Stream_open, Event_send_headers true ->
      Ok Stream_half_closed_local
  | Stream_open, Event_recv_data true -> Ok Stream_half_closed_remote
  | Stream_open, Event_recv_headers true ->
      Ok Stream_half_closed_remote
  | Stream_open, (Event_send_data false | Event_recv_data false
                 | Event_send_headers false | Event_recv_headers false) ->
      Ok Stream_open
  | Stream_half_closed_local, Event_recv_data true -> Ok Stream_closed
  | Stream_half_closed_local, Event_recv_headers true -> Ok Stream_closed
  | Stream_half_closed_local, (Event_recv_data false
                              | Event_recv_headers false) ->
      Ok Stream_half_closed_local
  | Stream_half_closed_remote, Event_send_data true -> Ok Stream_closed
  | Stream_half_closed_remote, Event_send_headers true -> Ok Stream_closed
  | Stream_half_closed_remote, (Event_send_data false
                               | Event_send_headers false) ->
      Ok Stream_half_closed_remote
  | _, (Event_send_rst | Event_recv_rst) -> Ok Stream_closed
  | Stream_closed, _ -> Error "STREAM_CLOSED"
  | Stream_idle, _ -> Error "PROTOCOL_ERROR"
  | Stream_half_closed_local, (Event_send_data _ | Event_send_headers _) ->
      Error "STREAM_CLOSED"
  | Stream_half_closed_remote, (Event_recv_data _ | Event_recv_headers _) ->
      Error "STREAM_CLOSED"
  | _ -> Error "PROTOCOL_ERROR"

(* Flow control: connection and stream windows start at
   65,535; DATA payload (padding included) decrements both;
   WINDOW_UPDATE increments, 0 increment is PROTOCOL_ERROR on
   a stream and connection error on stream 0, overflow past
   2^31-1 is FLOW_CONTROL_ERROR. SETTINGS initial-window
   changes adjust every open stream by the delta, and may
   drive a window negative, which is legal and blocks DATA. *)
type h2_window = { mutable window : int }

let h2_window_create () = { window = h2_default_initial_window }

let h2_window_consume window bytes =
  (* Zero-length DATA (typically END_STREAM) is always
     allowed, even on an exhausted or negative window. *)
  if bytes > 0 && bytes > window.window then
    Error "FLOW_CONTROL_ERROR"
  else begin
    window.window <- window.window - bytes;
    Ok ()
  end

let h2_window_update window increment =
  if increment = 0 then Error "PROTOCOL_ERROR"
  else if window.window + increment > h2_max_window then
    Error "FLOW_CONTROL_ERROR"
  else begin
    window.window <- window.window + increment;
    Ok ()
  end

let h2_window_apply_initial_delta window ~old_initial ~new_initial =
  window.window <- window.window + (new_initial - old_initial)

let h2_window_update_frame ~stream_id ~increment =
  { frame_type = H2_window_update; frame_flags = 0;
    frame_stream_id = stream_id;
    frame_payload = h2_u32_payload (increment land 0x7fff_ffff) }

let h2_parse_window_update frame =
  if String.length frame.frame_payload <> 4 then
    Error "FRAME_SIZE_ERROR"
  else
    match h2_read_u32 frame.frame_payload 0 with
    | Some value -> Ok (value land 0x7fff_ffff)
    | None -> Error "FRAME_SIZE_ERROR"

(* DATA / HEADERS padding and priority prefixes. The
   pad-length byte counts the padding octets after the
   data; padding beyond the payload is PROTOCOL_ERROR.
   HEADERS priority prefix is 5 bytes
   (exclusive bit + 31-bit dependency + weight-1 byte). *)
let h2_strip_padding ~padded payload =
  if not padded then Ok payload
  else if payload = "" then Error "PROTOCOL_ERROR"
  else
    let pad = Char.code payload.[0] in
    if pad >= String.length payload then Error "PROTOCOL_ERROR"
    else
      Ok
        (String.sub payload 1 (String.length payload - 1 - pad))

let h2_headers_block_fragment frame =
  match
    h2_strip_padding
      ~padded:(frame.frame_flags land h2_flag_padded <> 0)
      frame.frame_payload
  with
  | Error e -> Error e
  | Ok payload ->
      if frame.frame_type = H2_push_promise then
        (* PUSH_PROMISE carries a 4-byte promised stream
           identifier (reserved bit + 31-bit id) between the
           pad-length byte and the header block fragment;
           it has no priority prefix. *)
        if String.length payload < 4 then Error "FRAME_SIZE_ERROR"
        else
          Ok (String.sub payload 4 (String.length payload - 4))
      else if frame.frame_flags land h2_flag_priority <> 0 then
        if String.length payload < 5 then Error "FRAME_SIZE_ERROR"
        else
          Ok (String.sub payload 5 (String.length payload - 5))
      else Ok payload

(* Header-block fragmentation: a HEADERS/PUSH_PROMISE without
   END_HEADERS must be followed by CONTINUATION frames on the
   same stream until END_HEADERS; any other frame interleaved
   is PROTOCOL_ERROR. *)
type h2_header_block_state =
  | Block_idle
  | Block_awaiting_continuation of int * Buffer.t

let h2_header_block_feed state frame =
  match (state, frame.frame_type) with
  | Block_idle, (H2_headers | H2_push_promise) -> (
      match h2_headers_block_fragment frame with
      | Error e -> Error e
      | Ok fragment ->
          if frame.frame_flags land h2_flag_end_headers <> 0 then
            Ok (Block_idle, Some fragment)
          else
            let buf = Buffer.create 1024 in
            Buffer.add_string buf fragment;
            Ok
              ( Block_awaiting_continuation (frame.frame_stream_id, buf),
                None ))
  | Block_awaiting_continuation (stream_id, buf), H2_continuation ->
      if frame.frame_stream_id <> stream_id then
        Error "PROTOCOL_ERROR"
      else begin
        Buffer.add_string buf frame.frame_payload;
        if frame.frame_flags land h2_flag_end_headers <> 0 then
          Ok (Block_idle, Some (Buffer.contents buf))
        else Ok (state, None)
      end
  | Block_awaiting_continuation _, _ -> Error "PROTOCOL_ERROR"
  | Block_idle, H2_continuation -> Error "PROTOCOL_ERROR"
  | Block_idle, _ -> Ok (Block_idle, None)

(* ---------- HPACK (RFC 7541) ---------- *)

(* Integer representation: N-bit prefix, all-ones escape into
   7-bit little-endian continuation. Decoding rejects
   overflow beyond 32 bits and truncated continuations as
   COMPRESSION_ERROR. *)
let hpack_encode_int ~prefix_bits ~prefix_value value =
  let mask = (1 lsl prefix_bits) - 1 in
  if value < mask then
    String.make 1 (Char.chr (prefix_value lor value))
  else
    let buf = Buffer.create 8 in
    Buffer.add_char buf (Char.chr (prefix_value lor mask));
    let rec go remaining =
      if remaining >= 128 then begin
        Buffer.add_char buf (Char.chr ((remaining land 0x7f) lor 0x80));
        go (remaining lsr 7)
      end
      else Buffer.add_char buf (Char.chr remaining)
    in
    go (value - mask);
    Buffer.contents buf

let hpack_decode_int ~prefix_bits data pos =
  let n = String.length data in
  if pos >= n then Error "COMPRESSION_ERROR"
  else
    let mask = (1 lsl prefix_bits) - 1 in
    let first = Char.code data.[pos] land mask in
    if first < mask then Ok (first, pos + 1)
    else
      let rec go pos shift acc =
        if pos >= n || shift > 28 then Error "COMPRESSION_ERROR"
        else
          let byte = Char.code data.[pos] in
          let acc = acc + ((byte land 0x7f) lsl shift) in
          if byte land 0x80 = 0 then Ok (mask + acc, pos + 1)
          else go (pos + 1) (shift + 7) acc
      in
      go (pos + 1) 0 0

(* Huffman code table, RFC 7541 Appendix B: (code, length) for
   symbols 0..255 plus EOS (256). The code is not canonical,
   so the table is explicit; encoding pads the final byte
   with the EOS prefix (all ones), decoding rejects EOS
   inside a string, padding longer than 7 bits, and padding
   that is not all ones. *)
let hpack_huffman_table =
  [|
    (0x1ff8, 13); (0x7fffd8, 23); (0xfffffe2, 28); (0xfffffe3, 28); 
    (0xfffffe4, 28); (0xfffffe5, 28); (0xfffffe6, 28); (0xfffffe7, 28); 
    (0xfffffe8, 28); (0xffffea, 24); (0x3ffffffc, 30); (0xfffffe9, 28); 
    (0xfffffea, 28); (0x3ffffffd, 30); (0xfffffeb, 28); (0xfffffec, 28); 
    (0xfffffed, 28); (0xfffffee, 28); (0xfffffef, 28); (0xffffff0, 28); 
    (0xffffff1, 28); (0xffffff2, 28); (0x3ffffffe, 30); (0xffffff3, 28); 
    (0xffffff4, 28); (0xffffff5, 28); (0xffffff6, 28); (0xffffff7, 28); 
    (0xffffff8, 28); (0xffffff9, 28); (0xffffffa, 28); (0xffffffb, 28); 
    (0x14, 6); (0x3f8, 10); (0x3f9, 10); (0xffa, 12); 
    (0x1ff9, 13); (0x15, 6); (0xf8, 8); (0x7fa, 11); 
    (0x3fa, 10); (0x3fb, 10); (0xf9, 8); (0x7fb, 11); 
    (0xfa, 8); (0x16, 6); (0x17, 6); (0x18, 6); 
    (0x0, 5); (0x1, 5); (0x2, 5); (0x19, 6); 
    (0x1a, 6); (0x1b, 6); (0x1c, 6); (0x1d, 6); 
    (0x1e, 6); (0x1f, 6); (0x5c, 7); (0xfb, 8); 
    (0x7ffc, 15); (0x20, 6); (0xffb, 12); (0x3fc, 10); 
    (0x1ffa, 13); (0x21, 6); (0x5d, 7); (0x5e, 7); 
    (0x5f, 7); (0x60, 7); (0x61, 7); (0x62, 7); 
    (0x63, 7); (0x64, 7); (0x65, 7); (0x66, 7); 
    (0x67, 7); (0x68, 7); (0x69, 7); (0x6a, 7); 
    (0x6b, 7); (0x6c, 7); (0x6d, 7); (0x6e, 7); 
    (0x6f, 7); (0x70, 7); (0x71, 7); (0x72, 7); 
    (0xfc, 8); (0x73, 7); (0xfd, 8); (0x1ffb, 13); 
    (0x7fff0, 19); (0x1ffc, 13); (0x3ffc, 14); (0x22, 6); 
    (0x7ffd, 15); (0x3, 5); (0x23, 6); (0x4, 5); 
    (0x24, 6); (0x5, 5); (0x25, 6); (0x26, 6); 
    (0x27, 6); (0x6, 5); (0x74, 7); (0x75, 7); 
    (0x28, 6); (0x29, 6); (0x2a, 6); (0x7, 5); 
    (0x2b, 6); (0x76, 7); (0x2c, 6); (0x8, 5); 
    (0x9, 5); (0x2d, 6); (0x77, 7); (0x78, 7); 
    (0x79, 7); (0x7a, 7); (0x7b, 7); (0x7ffe, 15); 
    (0x7fc, 11); (0x3ffd, 14); (0x1ffd, 13); (0xffffffc, 28); 
    (0xfffe6, 20); (0x3fffd2, 22); (0xfffe7, 20); (0xfffe8, 20); 
    (0x3fffd3, 22); (0x3fffd4, 22); (0x3fffd5, 22); (0x7fffd9, 23); 
    (0x3fffd6, 22); (0x7fffda, 23); (0x7fffdb, 23); (0x7fffdc, 23); 
    (0x7fffdd, 23); (0x7fffde, 23); (0xffffeb, 24); (0x7fffdf, 23); 
    (0xffffec, 24); (0xffffed, 24); (0x3fffd7, 22); (0x7fffe0, 23); 
    (0xffffee, 24); (0x7fffe1, 23); (0x7fffe2, 23); (0x7fffe3, 23); 
    (0x7fffe4, 23); (0x1fffdc, 21); (0x3fffd8, 22); (0x7fffe5, 23); 
    (0x3fffd9, 22); (0x7fffe6, 23); (0x7fffe7, 23); (0xffffef, 24); 
    (0x3fffda, 22); (0x1fffdd, 21); (0xfffe9, 20); (0x3fffdb, 22); 
    (0x3fffdc, 22); (0x7fffe8, 23); (0x7fffe9, 23); (0x1fffde, 21); 
    (0x7fffea, 23); (0x3fffdd, 22); (0x3fffde, 22); (0xfffff0, 24); 
    (0x1fffdf, 21); (0x3fffdf, 22); (0x7fffeb, 23); (0x7fffec, 23); 
    (0x1fffe0, 21); (0x1fffe1, 21); (0x3fffe0, 22); (0x1fffe2, 21); 
    (0x7fffed, 23); (0x3fffe1, 22); (0x7fffee, 23); (0x7fffef, 23); 
    (0xfffea, 20); (0x3fffe2, 22); (0x3fffe3, 22); (0x3fffe4, 22); 
    (0x7ffff0, 23); (0x3fffe5, 22); (0x3fffe6, 22); (0x7ffff1, 23); 
    (0x3ffffe0, 26); (0x3ffffe1, 26); (0xfffeb, 20); (0x7fff1, 19); 
    (0x3fffe7, 22); (0x7ffff2, 23); (0x3fffe8, 22); (0x1ffffec, 25); 
    (0x3ffffe2, 26); (0x3ffffe3, 26); (0x3ffffe4, 26); (0x7ffffde, 27); 
    (0x7ffffdf, 27); (0x3ffffe5, 26); (0xfffff1, 24); (0x1ffffed, 25); 
    (0x7fff2, 19); (0x1fffe3, 21); (0x3ffffe6, 26); (0x7ffffe0, 27); 
    (0x7ffffe1, 27); (0x3ffffe7, 26); (0x7ffffe2, 27); (0xfffff2, 24); 
    (0x1fffe4, 21); (0x1fffe5, 21); (0x3ffffe8, 26); (0x3ffffe9, 26); 
    (0xffffffd, 28); (0x7ffffe3, 27); (0x7ffffe4, 27); (0x7ffffe5, 27); 
    (0xfffec, 20); (0xfffff3, 24); (0xfffed, 20); (0x1fffe6, 21); 
    (0x3fffe9, 22); (0x1fffe7, 21); (0x1fffe8, 21); (0x7ffff3, 23); 
    (0x3fffea, 22); (0x3fffeb, 22); (0x1ffffee, 25); (0x1ffffef, 25); 
    (0xfffff4, 24); (0xfffff5, 24); (0x3ffffea, 26); (0x7ffff4, 23); 
    (0x3ffffeb, 26); (0x7ffffe6, 27); (0x3ffffec, 26); (0x3ffffed, 26); 
    (0x7ffffe7, 27); (0x7ffffe8, 27); (0x7ffffe9, 27); (0x7ffffea, 27); 
    (0x7ffffeb, 27); (0xffffffe, 28); (0x7ffffec, 27); (0x7ffffed, 27); 
    (0x7ffffee, 27); (0x7ffffef, 27); (0x7fffff0, 27); (0x3ffffee, 26); 
    (0x3fffffff, 30); 
  |]

let hpack_huffman_eos = 256

let hpack_huffman_encode text =
  let buf = Buffer.create (String.length text + 8) in
  let acc = ref 0 in
  let acc_bits = ref 0 in
  let emit code length =
    acc := (!acc lsl length) lor code;
    acc_bits := !acc_bits + length;
    while !acc_bits >= 8 do
      let shift = !acc_bits - 8 in
      Buffer.add_char buf (Char.chr ((!acc lsr shift) land 0xff));
      acc := !acc land ((1 lsl shift) - 1);
      acc_bits := shift
    done
  in
  String.iter
    (fun c ->
      let code, length = hpack_huffman_table.(Char.code c) in
      emit code length)
    text;
  if !acc_bits > 0 then begin
    let pad = 8 - !acc_bits in
    let byte = (!acc lsl pad) lor ((1 lsl pad) - 1) in
    Buffer.add_char buf (Char.chr (byte land 0xff))
  end;
  Buffer.contents buf

(* Decode by walking the code space bit by bit against the
   table: a symbol is recognized when the accumulated bits
   equal its code at its length. Remaining bits at the end
   must be a proper EOS prefix (all ones, at most 7). *)
let hpack_huffman_decode data =
  let out = Buffer.create (String.length data * 2) in
  let acc = ref 0 in
  let acc_bits = ref 0 in
  let error = ref None in
  let lookup () =
    let found = ref None in
    Array.iteri
      (fun symbol (code, length) ->
        if length = !acc_bits && code = !acc then found := Some symbol)
      hpack_huffman_table;
    !found
  in
  let total_bits = String.length data * 8 in
  let rec go bit =
    if !error <> None then ()
    else if bit >= total_bits then begin
      (* Leftover bits are padding: all ones, <= 7 bits, and
         not a complete symbol (that would have matched). *)
      if !acc_bits > 7 then error := Some "COMPRESSION_ERROR"
      else if !acc_bits > 0 && !acc <> (1 lsl !acc_bits) - 1 then
        error := Some "COMPRESSION_ERROR"
    end
    else begin
      let byte = Char.code data.[bit / 8] in
      let bit_value = (byte lsr (7 - (bit mod 8))) land 1 in
      acc := (!acc lsl 1) lor bit_value;
      incr acc_bits;
      if !acc_bits > 30 then error := Some "COMPRESSION_ERROR"
      else
        match lookup () with
        | Some symbol ->
            if symbol = hpack_huffman_eos then
              error := Some "COMPRESSION_ERROR"
            else begin
              Buffer.add_char out (Char.chr symbol);
              acc := 0;
              acc_bits := 0;
              go (bit + 1)
            end
        | None -> go (bit + 1)
    end
  in
  go 0;
  match !error with
  | Some e -> Error e
  | None -> Ok (Buffer.contents out)

let hpack_huffman_encoded_length text =
  String.length (hpack_huffman_encode text)

(* String literal: H bit + 7-bit length, Huffman-coded when
   shorter (the encoder choice h2 makes), raw otherwise.
   Decoding honors the H bit either way. *)
let hpack_encode_string text =
  let coded = hpack_huffman_encode text in
  if String.length coded < String.length text then
    hpack_encode_int ~prefix_bits:7 ~prefix_value:0x80
      (String.length coded)
    ^ coded
  else
    hpack_encode_int ~prefix_bits:7 ~prefix_value:0
      (String.length text)
    ^ text

let hpack_decode_string data pos =
  if pos >= String.length data then Error "COMPRESSION_ERROR"
  else
    let huffman = Char.code data.[pos] land 0x80 <> 0 in
    match hpack_decode_int ~prefix_bits:7 data pos with
    | Error e -> Error e
    | Ok (len, pos) ->
        if pos + len > String.length data then
          Error "COMPRESSION_ERROR"
        else
          let raw = String.sub data pos len in
          if huffman then
            match hpack_huffman_decode raw with
            | Ok text -> Ok (text, pos + len)
            | Error e -> Error e
          else Ok (raw, pos + len)

(* Static table (RFC 7541 Appendix A), index 1..61. The same
   table Codex_workload_identity carries for its gRPC client;
   restated here so the general codec does not depend on the
   SPIFFE module, with Huffman support that client lacks. *)
let hpack_static_table =
  [| (":authority", ""); (":method", "GET"); (":method", "POST");
     (":path", "/"); (":path", "/index.html"); (":scheme", "http");
     (":scheme", "https"); (":status", "200"); (":status", "204");
     (":status", "206"); (":status", "304"); (":status", "400");
     (":status", "404"); (":status", "500"); ("accept-charset", "");
     ("accept-encoding", "gzip, deflate"); ("accept-language", "");
     ("accept-ranges", ""); ("accept", "");
     ("access-control-allow-origin", ""); ("age", ""); ("allow", "");
     ("authorization", ""); ("cache-control", "");
     ("content-disposition", ""); ("content-encoding", "");
     ("content-language", ""); ("content-length", "");
     ("content-location", ""); ("content-range", "");
     ("content-type", ""); ("cookie", ""); ("date", ""); ("etag", "");
     ("expect", ""); ("expires", ""); ("from", ""); ("host", "");
     ("if-match", ""); ("if-modified-since", ""); ("if-none-match", "");
     ("if-range", ""); ("if-unmodified-since", ""); ("last-modified", "");
     ("link", ""); ("location", ""); ("max-forwards", "");
     ("proxy-authenticate", ""); ("proxy-authorization", "");
     ("range", ""); ("referer", ""); ("refresh", ""); ("retry-after", "");
     ("server", ""); ("set-cookie", ""); ("strict-transport-security", "");
     ("transfer-encoding", ""); ("user-agent", ""); ("vary", "");
     ("via", ""); ("www-authenticate", "") |]

(* Dynamic table: newest first at index 62, entry size =
   name + value + 32, eviction from the oldest end until the
   table fits its maximum (SETTINGS_HEADER_TABLE_SIZE,
   default 4096). An entry larger than the maximum empties
   the table and is not inserted. *)
type hpack_dynamic = {
  mutable dyn_entries : (string * string) list;
  mutable dyn_size : int;
  mutable dyn_max_size : int;
}

let hpack_dynamic_create () =
  { dyn_entries = []; dyn_size = 0; dyn_max_size = 4096 }

let hpack_entry_size (name, value) =
  String.length name + String.length value + 32

let hpack_dynamic_evict dyn =
  let rec drop_oldest entries size =
    if size <= dyn.dyn_max_size then (entries, size)
    else
      match List.rev entries with
      | [] -> ([], 0)
      | oldest :: rest_rev ->
          drop_oldest (List.rev rest_rev)
            (size - hpack_entry_size oldest)
  in
  let entries, size = drop_oldest dyn.dyn_entries dyn.dyn_size in
  dyn.dyn_entries <- entries;
  dyn.dyn_size <- size

let hpack_dynamic_insert dyn entry =
  let size = hpack_entry_size entry in
  if size > dyn.dyn_max_size then begin
    dyn.dyn_entries <- [];
    dyn.dyn_size <- 0
  end
  else begin
    dyn.dyn_entries <- entry :: dyn.dyn_entries;
    dyn.dyn_size <- dyn.dyn_size + size;
    hpack_dynamic_evict dyn
  end

let hpack_dynamic_resize dyn max_size =
  dyn.dyn_max_size <- max_size;
  hpack_dynamic_evict dyn

let hpack_entry dyn index =
  if index >= 1 && index <= Array.length hpack_static_table then
    Some hpack_static_table.(index - 1)
  else
    let dyn_index = index - Array.length hpack_static_table - 1 in
    if dyn_index >= 0 && dyn_index < List.length dyn.dyn_entries then
      Some (List.nth dyn.dyn_entries dyn_index)
    else None

let hpack_find_index dyn (name, value) =
  let rec scan_static i =
    if i > Array.length hpack_static_table then None
    else if hpack_static_table.(i - 1) = (name, value) then Some i
    else scan_static (i + 1)
  in
  match scan_static 1 with
  | Some _ as found -> found
  | None ->
      let rec scan_dyn i = function
        | [] -> None
        | entry :: rest ->
            if entry = (name, value) then
              Some (Array.length hpack_static_table + 1 + i)
            else scan_dyn (i + 1) rest
      in
      scan_dyn 0 dyn.dyn_entries

let hpack_find_name_index dyn name =
  let rec scan_static i =
    if i > Array.length hpack_static_table then None
    else if fst hpack_static_table.(i - 1) = name then Some i
    else scan_static (i + 1)
  in
  match scan_static 1 with
  | Some _ as found -> found
  | None ->
      let rec scan_dyn i = function
        | [] -> None
        | (entry_name, _) :: rest ->
            if entry_name = name then
              Some (Array.length hpack_static_table + 1 + i)
            else scan_dyn (i + 1) rest
      in
      scan_dyn 0 dyn.dyn_entries

(* Field-line representations. Encoding choice (h2 stack):
   exact index match -> indexed; name match -> literal with
   incremental indexing (sensitive values such as
   authorization use never-indexed); otherwise literal with
   incremental indexing and a literal name. The decoder
   accepts all four forms plus dynamic-table-size updates,
   which must precede any field line in the block and may
   not exceed the SETTINGS limit. *)
type hpack_literal_kind =
  | Literal_incremental
  | Literal_without_indexing
  | Literal_never_indexed

let hpack_sensitive_names = [ "authorization"; "cookie" ]

let hpack_encode_field dyn (name, value) =
  match hpack_find_index dyn (name, value) with
  | Some index ->
      hpack_encode_int ~prefix_bits:7 ~prefix_value:0x80 index
  | None ->
      let sensitive = List.mem (codec_lowercase name) hpack_sensitive_names in
      let prefix_bits, prefix_value =
        if sensitive then (4, 0x10) else (6, 0x40)
      in
      let name_part, name_index =
        match hpack_find_name_index dyn name with
        | Some index -> ("", index)
        | None -> (hpack_encode_string name, 0)
      in
      let encoded =
        hpack_encode_int ~prefix_bits ~prefix_value name_index
        ^ name_part ^ hpack_encode_string value
      in
      if not sensitive then hpack_dynamic_insert dyn (name, value);
      encoded

let hpack_encode_block dyn fields =
  String.concat "" (List.map (hpack_encode_field dyn) fields)

let hpack_encode_table_size_update size =
  hpack_encode_int ~prefix_bits:5 ~prefix_value:0x20 size

let hpack_decode_block dyn ~settings_max_table_size block =
  let n = String.length block in
  let rec go pos seen_field acc =
    if pos >= n then Ok (List.rev acc)
    else
      let byte = Char.code block.[pos] in
      if byte land 0x80 <> 0 then
        match hpack_decode_int ~prefix_bits:7 block pos with
        | Error e -> Error e
        | Ok (0, _) -> Error "COMPRESSION_ERROR"
        | Ok (index, pos) -> (
            match hpack_entry dyn index with
            | None -> Error "COMPRESSION_ERROR"
            | Some entry -> go pos true (entry :: acc))
      else if byte land 0xe0 = 0x20 then
        if seen_field then Error "COMPRESSION_ERROR"
        else
          match hpack_decode_int ~prefix_bits:5 block pos with
          | Error e -> Error e
          | Ok (size, pos) ->
              if size > settings_max_table_size then
                Error "COMPRESSION_ERROR"
              else begin
                hpack_dynamic_resize dyn size;
                go pos seen_field acc
              end
      else
        let kind, prefix_bits =
          if byte land 0xc0 = 0x40 then (Literal_incremental, 6)
          else if byte land 0xf0 = 0x10 then (Literal_never_indexed, 4)
          else (Literal_without_indexing, 4)
        in
        match hpack_decode_int ~prefix_bits block pos with
        | Error e -> Error e
        | Ok (index, pos) -> (
            let name_result =
              if index = 0 then hpack_decode_string block pos
              else
                match hpack_entry dyn index with
                | Some (name, _) -> Ok (name, pos)
                | None -> Error "COMPRESSION_ERROR"
            in
            match name_result with
            | Error e -> Error e
            | Ok (name, pos) -> (
                match hpack_decode_string block pos with
                | Error e -> Error e
                | Ok (value, pos) ->
                    if kind = Literal_incremental then
                      hpack_dynamic_insert dyn (name, value);
                    go pos true ((name, value) :: acc)))
  in
  go 0 false []

(* Header-list validation over a decoded block (RFC 9113
   8.2): field names lowercase, no connection-specific fields
   (connection, keep-alive, proxy-connection, transfer-encoding,
   upgrade; TE only as "trailers"), pseudo-headers first and
   only the defined set for the message kind, :status exactly
   once in a response, request pseudo-headers exactly once
   each. *)
let h2_connection_specific =
  [ "connection"; "keep-alive"; "proxy-connection";
    "transfer-encoding"; "upgrade" ]

let h2_validate_field_list ~is_response fields =
  let seen_pseudo = ref [] in
  let seen_regular = ref false in
  let rec go = function
    | [] ->
        if is_response && not (List.mem ":status" !seen_pseudo) then
          Error "PROTOCOL_ERROR"
        else if
          (not is_response)
          && not
               (List.for_all
                  (fun name -> List.mem name !seen_pseudo)
                  [ ":method"; ":scheme"; ":path" ])
        then Error "PROTOCOL_ERROR"
        else Ok ()
    | (name, value) :: rest ->
        if name <> codec_lowercase name then Error "PROTOCOL_ERROR"
        else if List.mem name h2_connection_specific then
          Error "PROTOCOL_ERROR"
        else if name = "te" && value <> "trailers" then
          Error "PROTOCOL_ERROR"
        else if codec_starts_with ~prefix:":" name then begin
          if !seen_regular then Error "PROTOCOL_ERROR"
          else if List.mem name !seen_pseudo then
            Error "PROTOCOL_ERROR"
          else if
            is_response && name <> ":status"
            || (not is_response)
               && not
                    (List.mem name
                       [ ":method"; ":scheme"; ":path"; ":authority";
                         ":protocol" ])
          then Error "PROTOCOL_ERROR"
          else begin
            seen_pseudo := name :: !seen_pseudo;
            go rest
          end
        end
        else begin
          seen_regular := true;
          go rest
        end
  in
  go fields

(* Request field list construction: pseudo-headers first in
   :method/:scheme/:authority/:path order, host folded into
   :authority, connection-specific and content-length handled
   by the framing layer (content-length, when present, must
   match the DATA total). *)
let h2_request_fields ~meth ~scheme ~authority ~path headers =
  [ (":method", meth); (":scheme", scheme);
    (":authority", authority); (":path", path) ]
  @ List.filter_map
      (fun (name, value) ->
        let name = codec_lowercase name in
        if
          List.mem name h2_connection_specific || name = "host"
          || codec_starts_with ~prefix:":" name
        then None
        else Some (name, value))
      headers

