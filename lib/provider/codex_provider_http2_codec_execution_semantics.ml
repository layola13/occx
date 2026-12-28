(* Completeness deepening round 60 (2026-12-26):
   HTTP/2 frame + HPACK codec execution本体, semantic 1:1
   at 52baeae.  Upstream delegates HTTP/2 to reqwest/h2
   (http-client ALPN / prior-knowledge / keep-alive wiring);
   earlier rounds transcribed the RFC 9113 / RFC 7541 codec
   as value-level shaping in Codex_http2_codec.  This module
   executes that codec the way the h2 stack drives it:
   frames decoded incrementally from a byte stream with
   partial-header/payload holds, SETTINGS/PING/GOAWAY/
   WINDOW_UPDATE validation in wire order, stream-state and
   flow-control state carried across events, header blocks
   reassembled across CONTINUATION fragmentation, and HPACK
   dynamic-table state evolving across successive header
   blocks -- pinned by the RFC 7541 Appendix C worked
   examples (request/response, with and without Huffman,
   dynamic table contents and sizes after every block).
   Overlap registered only: shaping from Codex_http2_codec
   and Codex_encoding_utilities; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module H = Codex_http2_codec

let registry =
  [
    "negotiation prior knowledge beats alpn";
    "negotiation alpn h2 selected";
    "negotiation http11 fallback arms";
    "client preface exact bytes";
    "frame header roundtrip all types";
    "frame reserved stream bit ignored on receipt";
    "frame partial header needs more bytes";
    "frame partial payload needs more bytes";
    "frame oversize rejected on header alone";
    "frame stream decode sequential offsets";
    "frame unknown type preserved";
    "error names table and unknown";
    "rst stream frame payload";
    "goaway parse debug tail and reserved bit";
    "goaway short payload rejected";
    "ping ack echo decision";
    "ping ack never answered";
    "ping wrong stream protocol error";
    "ping wrong length frame size error";
    "keepalive interval timeout boundary";
    "settings encode parse roundtrip";
    "settings ack empty accepted nonempty rejected";
    "settings nonzero stream protocol error";
    "settings payload not multiple of six";
    "settings enable push value validation";
    "settings initial window flow control bound";
    "settings max frame size range validation";
    "settings unknown identifier ignored shape";
    "stream idle headers transitions";
    "stream open data headers end stream";
    "stream half closed send receive errors";
    "stream reserved push transitions";
    "stream rst closes from every state";
    "stream closed and idle error names";
    "window consume and update accounting";
    "window zero data on exhausted window";
    "window update zero protocol error";
    "window update overflow flow control error";
    "window initial delta may go negative";
    "window update frame parse reserved bit";
    "padding strip exact and overflow";
    "headers priority prefix stripped";
    "push promise promised id stripped";
    "header block continuation reassembly";
    "header block interleaved frame protocol error";
    "header block continuation wrong stream";
    "hpack integer prefix boundaries";
    "hpack integer truncated continuation";
    "hpack huffman rfc string vectors";
    "hpack huffman eos and padding rejection";
    "hpack string raw versus huffman choice";
    "hpack rfc c3 request blocks dynamic table";
    "hpack rfc c4 huffman request blocks";
    "hpack rfc c5 response blocks eviction";
    "hpack rfc c6 huffman response blocks";
    "hpack encode decode stateful roundtrip";
    "hpack sensitive never indexed not inserted";
    "hpack table size update rules";
    "hpack oversize entry empties table";
    "hpack index zero and out of range rejected";
    "field list validation pseudo and connection";
    "request fields construction filtering";
  ]

let registry_count = List.length registry

(* ---------- helpers ---------- *)

let hex s =
  let digit c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> invalid_arg "hex"
  in
  String.init (String.length s / 2) (fun i ->
      Char.chr ((digit s.[2 * i] lsl 4) lor digit s.[2 * i + 1]))

let frame frame_type frame_flags frame_stream_id frame_payload =
  { H.frame_type; H.frame_flags; H.frame_stream_id; H.frame_payload }

let decode_all ~max_frame_size data =
  let rec go pos acc =
    if pos >= String.length data then Ok (List.rev acc)
    else
      match
        H.h2_decode_frame ~max_frame_size
          (String.sub data pos (String.length data - pos))
      with
      | Ok (Some (decoded, consumed)) -> go (pos + consumed) (decoded :: acc)
      | Ok None -> Error "truncated"
      | Error e -> Error e
  in
  go 0 []

let dyn_snapshot dyn = (dyn.H.dyn_entries, dyn.H.dyn_size)

(* ---------- production agreement ---------- *)

let production_agrees () =
  registry_count = 62
  (* negotiation: prior-knowledge forces h2 regardless of
     ALPN; only an exact "h2" ALPN selection negotiates. *)
  && H.h2_negotiation ~alpn_selected:(Some "http/1.1")
       ~prior_knowledge:true
     = H.H2_prior_knowledge
  && H.h2_negotiation ~alpn_selected:None ~prior_knowledge:true
     = H.H2_prior_knowledge
  && H.h2_negotiation ~alpn_selected:(Some "h2")
       ~prior_knowledge:false
     = H.H2_alpn_negotiated
  && H.h2_negotiation ~alpn_selected:(Some "http/1.1")
       ~prior_knowledge:false
     = H.H2_not_negotiated_http11
  && H.h2_negotiation ~alpn_selected:(Some "h2c")
       ~prior_knowledge:false
     = H.H2_not_negotiated_http11
  && H.h2_negotiation ~alpn_selected:None ~prior_knowledge:false
     = H.H2_not_negotiated_http11
  && H.sqrequest_alpn_offer = [ "http/1.1" ]
  && H.upstream_macos_alpn_offer = [ "h2"; "http/1.1" ]
  && H.h2_client_preface = "PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n"
  && String.length H.h2_client_preface = 24
  (* frame header roundtrip across every defined type plus
     an unknown extension type, stream ids at the 31-bit
     ceiling. *)
  && List.for_all
       (fun frame_type ->
         let original =
           frame frame_type 0x2d 0x7fff_ffff "payload!"
         in
         match
           H.h2_decode_frame ~max_frame_size:H.h2_default_max_frame_size
             (H.h2_encode_frame original)
         with
         | Ok (Some (decoded, consumed)) ->
             decoded = original && consumed = 9 + 8
         | _ -> false)
       [
         H.H2_data; H.H2_headers; H.H2_priority; H.H2_rst_stream;
         H.H2_settings; H.H2_push_promise; H.H2_ping; H.H2_goaway;
         H.H2_window_update; H.H2_continuation; H.H2_unknown 0x1f;
       ]
  && List.map H.h2_frame_type_to_string
       [
         H.H2_data; H.H2_headers; H.H2_priority; H.H2_rst_stream;
         H.H2_settings; H.H2_push_promise; H.H2_ping; H.H2_goaway;
         H.H2_window_update; H.H2_continuation; H.H2_unknown 27;
       ]
     = [
         "DATA"; "HEADERS"; "PRIORITY"; "RST_STREAM"; "SETTINGS";
         "PUSH_PROMISE"; "PING"; "GOAWAY"; "WINDOW_UPDATE";
         "CONTINUATION"; "UNKNOWN(27)";
       ]
  (* reserved high bit of the stream identifier is ignored
     on receipt and cleared on send. *)
  && (match
        H.h2_decode_frame ~max_frame_size:16_384
          "\x00\x00\x00\x06\x00\x80\x00\x00\x01"
      with
      | Ok (Some (decoded, 9)) -> decoded.H.frame_stream_id = 1
      | _ -> false)
  && String.sub
       (H.h2_encode_frame (frame H.H2_ping 0 0xffff_ffff "12345678"))
       5 4
     = "\x7f\xff\xff\xff"
  (* incremental decode: partial header and partial payload
     both ask for more bytes; an oversize length is a
     FRAME_SIZE_ERROR from the header alone, before any
     payload byte arrives. *)
  && H.h2_decode_frame ~max_frame_size:16_384 "" = Ok None
  && H.h2_decode_frame ~max_frame_size:16_384 "\x00\x00\x05\x00"
     = Ok None
  && H.h2_decode_frame ~max_frame_size:16_384
       "\x00\x00\x05\x00\x00\x00\x00\x00\x01ab"
     = Ok None
  && H.h2_decode_frame ~max_frame_size:16_384
       "\x00\x40\x01\x00\x00\x00\x00\x00\x01"
     = Error "FRAME_SIZE_ERROR"
  && H.h2_decode_frame ~max_frame_size:H.h2_max_max_frame_size
       "\xff\xff\xff\x00\x00\x00\x00\x00\x01"
     = Ok None
  (* sequential stream decode consumes exact offsets. *)
  && (let wire =
        H.h2_encode_frame H.h2_settings_ack_frame
        ^ H.h2_encode_frame (H.h2_ping_frame ~ack:false "12345678")
        ^ H.h2_encode_frame
            (frame H.H2_data H.h2_flag_end_stream 3 "hi")
      in
      match decode_all ~max_frame_size:16_384 wire with
      | Ok [ settings; ping; data ] ->
          settings.H.frame_type = H.H2_settings
          && ping.H.frame_payload = "12345678"
          && data.H.frame_stream_id = 3
          && data.H.frame_flags land H.h2_flag_end_stream <> 0
      | _ -> false)
  && List.map H.h2_error_name (List.init 15 (fun i -> i))
     = [
         "NO_ERROR"; "PROTOCOL_ERROR"; "INTERNAL_ERROR";
         "FLOW_CONTROL_ERROR"; "SETTINGS_TIMEOUT"; "STREAM_CLOSED";
         "FRAME_SIZE_ERROR"; "REFUSED_STREAM"; "CANCEL";
         "COMPRESSION_ERROR"; "CONNECT_ERROR"; "ENHANCE_YOUR_CALM";
         "INADEQUATE_SECURITY"; "HTTP_1_1_REQUIRED";
         "UNKNOWN_ERROR(14)";
       ]
  && H.h2_rst_stream_frame ~stream_id:5 ~error_code:8
     = frame H.H2_rst_stream 0 5 "\x00\x00\x00\x08"
  && H.h2_parse_goaway
       (H.h2_goaway_frame ~last_stream_id:0x8000_0007
          ~error_code:2 ~debug:"boom")
         .H.frame_payload
     = Some (7, 2, "boom")
  && H.h2_parse_goaway "\x00\x00\x00\x07\x00\x00\x00" = None
  && H.h2_parse_goaway "" = None
  && H.h2_read_u32 "\xde\xad\xbe\xef" 0 = Some 0xdead_beef
  && H.h2_read_u32 "\xde\xad" 0 = None
  && H.h2_read_u32 "abcd" (-1) = None
  (* PING decisions in wire order. *)
  && H.h2_ping_decision (H.h2_ping_frame ~ack:false "abcdefgh")
     = `Send_ack "abcdefgh"
  && H.h2_ping_decision (H.h2_ping_frame ~ack:true "abcdefgh")
     = `Ack_received
  && H.h2_ping_decision
       (frame H.H2_ping 0 1 "abcdefgh")
     = `Connection_error "PROTOCOL_ERROR"
  && H.h2_ping_decision (H.h2_ping_frame ~ack:false "short")
     = `Connection_error "FRAME_SIZE_ERROR"
  && H.h2_ping_decision (frame H.H2_data 0 0 "abcdefgh") = `Not_ping
  (* keepalive: ping at the interval boundary, dead only
     strictly past the timeout. *)
  && (let keepalive =
        { H.ping_interval_ms = 30_000; H.ping_timeout_ms = 10_000 }
      in
      H.h2_keepalive_decision ~now_ms:29_999 ~last_ack_ms:0
        ~ping_sent_ms:None keepalive
      = `Idle
      && H.h2_keepalive_decision ~now_ms:30_000 ~last_ack_ms:0
           ~ping_sent_ms:None keepalive
         = `Send_ping
      && H.h2_keepalive_decision ~now_ms:40_000 ~last_ack_ms:0
           ~ping_sent_ms:(Some 30_000) keepalive
         = `Await_ack
      && H.h2_keepalive_decision ~now_ms:40_001 ~last_ack_ms:0
           ~ping_sent_ms:(Some 30_000) keepalive
         = `Connection_dead)
  (* SETTINGS roundtrip and validation arms. *)
  && (let settings =
        [
          H.Setting_header_table_size 4096;
          H.Setting_enable_push false;
          H.Setting_max_concurrent_streams 100;
          H.Setting_initial_window_size 65_535;
          H.Setting_max_frame_size 16_384;
          H.Setting_max_header_list_size 8192;
          H.Setting_unknown (0x1f, 7);
        ]
      in
      H.h2_parse_settings (H.h2_settings_frame settings)
      = Ok settings)
  && H.h2_parse_settings H.h2_settings_ack_frame = Ok []
  && H.h2_parse_settings
       (frame H.H2_settings H.h2_flag_ack 0 "\x00")
     = Error "FRAME_SIZE_ERROR"
  && H.h2_parse_settings (frame H.H2_settings 0 1 "")
     = Error "PROTOCOL_ERROR"
  && H.h2_parse_settings (frame H.H2_settings 0 0 "\x00\x01\x00")
     = Error "FRAME_SIZE_ERROR"
  && H.h2_parse_settings
       (H.h2_settings_frame [ H.Setting_unknown (2, 2) ])
     = Error "PROTOCOL_ERROR"
  && H.h2_parse_settings
       (H.h2_settings_frame
          [ H.Setting_initial_window_size 0x8000_0000 ])
     = Error "FLOW_CONTROL_ERROR"
  && H.h2_parse_settings
       (H.h2_settings_frame
          [ H.Setting_initial_window_size H.h2_max_window ])
     = Ok [ H.Setting_initial_window_size H.h2_max_window ]
  && H.h2_parse_settings
       (H.h2_settings_frame [ H.Setting_max_frame_size 16_383 ])
     = Error "PROTOCOL_ERROR"
  && H.h2_parse_settings
       (H.h2_settings_frame
          [ H.Setting_max_frame_size H.h2_max_max_frame_size ])
     = Ok [ H.Setting_max_frame_size H.h2_max_max_frame_size ]
  && H.h2_parse_settings
       (H.h2_settings_frame [ H.Setting_unknown (0x99, 42) ])
     = Ok [ H.Setting_unknown (0x99, 42) ]
  (* stream state machine, client-observed transitions. *)
  && H.h2_stream_transition H.Stream_idle
       (H.Event_send_headers false)
     = Ok H.Stream_open
  && H.h2_stream_transition H.Stream_idle
       (H.Event_send_headers true)
     = Ok H.Stream_half_closed_local
  && H.h2_stream_transition H.Stream_idle
       (H.Event_recv_headers true)
     = Ok H.Stream_half_closed_remote
  && H.h2_stream_transition H.Stream_open
       (H.Event_recv_data false)
     = Ok H.Stream_open
  && H.h2_stream_transition H.Stream_open
       (H.Event_send_data true)
     = Ok H.Stream_half_closed_local
  && H.h2_stream_transition H.Stream_half_closed_local
       (H.Event_recv_data true)
     = Ok H.Stream_closed
  && H.h2_stream_transition H.Stream_half_closed_remote
       (H.Event_send_headers true)
     = Ok H.Stream_closed
  && H.h2_stream_transition H.Stream_idle
       H.Event_recv_push_promise
     = Ok H.Stream_reserved_remote
  && H.h2_stream_transition H.Stream_reserved_remote
       (H.Event_recv_headers false)
     = Ok H.Stream_half_closed_local
  && H.h2_stream_transition H.Stream_reserved_remote
       (H.Event_recv_headers true)
     = Ok H.Stream_closed
  && H.h2_stream_transition H.Stream_reserved_local
       (H.Event_send_headers false)
     = Ok H.Stream_half_closed_remote
  && List.for_all
       (fun state ->
         H.h2_stream_transition state H.Event_send_rst
         = Ok H.Stream_closed
         && H.h2_stream_transition state H.Event_recv_rst
            = Ok H.Stream_closed)
       [
         H.Stream_idle; H.Stream_open; H.Stream_half_closed_local;
         H.Stream_half_closed_remote; H.Stream_reserved_local;
         H.Stream_reserved_remote; H.Stream_closed;
       ]
  && H.h2_stream_transition H.Stream_closed
       (H.Event_recv_data false)
     = Error "STREAM_CLOSED"
  && H.h2_stream_transition H.Stream_idle
       (H.Event_recv_data false)
     = Error "PROTOCOL_ERROR"
  && H.h2_stream_transition H.Stream_half_closed_local
       (H.Event_send_data false)
     = Error "STREAM_CLOSED"
  && H.h2_stream_transition H.Stream_half_closed_remote
       (H.Event_recv_headers false)
     = Error "STREAM_CLOSED"
  && List.map H.h2_stream_state_to_string
       [
         H.Stream_idle; H.Stream_open; H.Stream_half_closed_local;
         H.Stream_half_closed_remote; H.Stream_reserved_local;
         H.Stream_reserved_remote; H.Stream_closed;
       ]
     = [
         "idle"; "open"; "half-closed(local)";
         "half-closed(remote)"; "reserved(local)";
         "reserved(remote)"; "closed";
       ]
  (* flow-control accounting carried across events. *)
  && (let window = H.h2_window_create () in
      window.H.window = 65_535
      && H.h2_window_consume window 65_535 = Ok ()
      && window.H.window = 0
      (* a zero-length DATA frame (END_STREAM) is legal on an
         exhausted window *)
      && H.h2_window_consume window 0 = Ok ()
      && H.h2_window_consume window 1 = Error "FLOW_CONTROL_ERROR"
      && window.H.window = 0
      && H.h2_window_update window 0 = Error "PROTOCOL_ERROR"
      && H.h2_window_update window 100 = Ok ()
      && window.H.window = 100)
  && (let window = { H.window = H.h2_max_window } in
      H.h2_window_update window 1 = Error "FLOW_CONTROL_ERROR"
      && window.H.window = H.h2_max_window)
  && (let window = H.h2_window_create () in
      H.h2_window_apply_initial_delta window ~old_initial:65_535
        ~new_initial:0;
      window.H.window = 0
      && H.h2_window_consume window 0 = Ok ()
      && (H.h2_window_apply_initial_delta window ~old_initial:0
            ~new_initial:0;
          (* delta below the consumed amount drives the
             window negative, which blocks DATA but is legal *)
          let window2 = { H.window = 10 } in
          H.h2_window_apply_initial_delta window2
            ~old_initial:65_535 ~new_initial:0;
          window2.H.window = 10 - 65_535
          && H.h2_window_consume window2 0 = Ok ()
          && H.h2_window_consume window2 1
             = Error "FLOW_CONTROL_ERROR"))
  && H.h2_parse_window_update
       (H.h2_window_update_frame ~stream_id:0 ~increment:65_535)
     = Ok 65_535
  && H.h2_parse_window_update
       (frame H.H2_window_update 0 3 "\xff\xff\xff\xff")
     = Ok 0x7fff_ffff
  && H.h2_parse_window_update
       (frame H.H2_window_update 0 3 "\x00\x00\x01")
     = Error "FRAME_SIZE_ERROR"
  (* padding: the length byte counts padding octets after
     the data; padding may consume the whole payload but
     may not exceed it. *)
  && H.h2_strip_padding ~padded:false "\x05abc" = Ok "\x05abc"
  && H.h2_strip_padding ~padded:true "\x03abc\x00\x00\x00"
     = Ok "abc"
  && H.h2_strip_padding ~padded:true "\x03\x00\x00\x00" = Ok ""
  && H.h2_strip_padding ~padded:true "\x04abc" = Error "PROTOCOL_ERROR"
  && H.h2_strip_padding ~padded:true "" = Error "PROTOCOL_ERROR"
  && H.h2_headers_block_fragment
       (frame H.H2_headers
          (H.h2_flag_padded lor H.h2_flag_priority)
          1 "\x02\x80\x00\x00\x03\xff\x82\x86\x00\x00")
     = Ok "\x82\x86"
  && H.h2_headers_block_fragment
       (frame H.H2_headers H.h2_flag_priority 1 "\x80\x00\x00")
     = Error "FRAME_SIZE_ERROR"
  (* PUSH_PROMISE: the 4-byte promised stream identifier
     precedes the header block fragment (and follows the
     pad-length byte when PADDED). *)
  && H.h2_headers_block_fragment
       (frame H.H2_push_promise H.h2_flag_end_headers 1
          "\x00\x00\x00\x02\x82\x86")
     = Ok "\x82\x86"
  && H.h2_headers_block_fragment
       (frame H.H2_push_promise
          (H.h2_flag_end_headers lor H.h2_flag_padded)
          1 "\x02\x00\x00\x00\x02\x82\x86\x00\x00")
     = Ok "\x82\x86"
  && H.h2_headers_block_fragment
       (frame H.H2_push_promise H.h2_flag_end_headers 1 "\x00\x00")
     = Error "FRAME_SIZE_ERROR"
  (* header-block reassembly across CONTINUATION. *)
  && (match
        H.h2_header_block_feed H.Block_idle
          (frame H.H2_headers 0 1 "\x82\x86")
      with
      | Ok (state, None) -> (
          match
            H.h2_header_block_feed state
              (frame H.H2_continuation 0 1 "\x84")
          with
          | Ok (state, None) -> (
              match
                H.h2_header_block_feed state
                  (frame H.H2_continuation H.h2_flag_end_headers 1
                     "\x41")
              with
              | Ok (H.Block_idle, Some block) -> block = "\x82\x86\x84\x41"
              | _ -> false)
          | _ -> false)
      | _ -> false)
  && (match
        H.h2_header_block_feed H.Block_idle
          (frame H.H2_headers H.h2_flag_end_headers 1 "\x82")
      with
      | Ok (H.Block_idle, Some "\x82") -> true
      | _ -> false)
  && (match
        H.h2_header_block_feed H.Block_idle
          (frame H.H2_headers 0 1 "\x82")
      with
      | Ok (state, None) ->
          H.h2_header_block_feed state
            (frame H.H2_ping 0 0 "12345678")
          = Error "PROTOCOL_ERROR"
          && H.h2_header_block_feed state
               (frame H.H2_continuation H.h2_flag_end_headers 3 "\x86")
             = Error "PROTOCOL_ERROR"
      | _ -> false)
  && H.h2_header_block_feed H.Block_idle
       (frame H.H2_continuation H.h2_flag_end_headers 1 "\x82")
     = Error "PROTOCOL_ERROR"
  && (match
        H.h2_header_block_feed H.Block_idle
          (frame H.H2_data 0 1 "x")
      with
      | Ok (H.Block_idle, None) -> true
      | _ -> false)
  (* HPACK integers: prefix boundary, multi-byte
     continuation (RFC 7541 5.1 worked examples: 10 with a
     5-bit prefix, 1337 with a 5-bit prefix, 42 at a byte
     boundary), truncation. *)
  && H.hpack_encode_int ~prefix_bits:5 ~prefix_value:0 10 = "\x0a"
  && H.hpack_encode_int ~prefix_bits:5 ~prefix_value:0 1337
     = hex "1f9a0a"
  && H.hpack_encode_int ~prefix_bits:8 ~prefix_value:0 42 = "\x2a"
  && H.hpack_decode_int ~prefix_bits:5 (hex "1f9a0a") 0
     = Ok (1337, 3)
  && H.hpack_decode_int ~prefix_bits:7 "\x82" 0 = Ok (2, 1)
  && H.hpack_decode_int ~prefix_bits:5 "\x1f\x9a" 0
     = Error "COMPRESSION_ERROR"
  && H.hpack_decode_int ~prefix_bits:5 "" 0
     = Error "COMPRESSION_ERROR"
  && List.for_all
       (fun value ->
         match
           H.hpack_decode_int ~prefix_bits:6
             (H.hpack_encode_int ~prefix_bits:6 ~prefix_value:0x40
                value)
             0
         with
         | Ok (decoded, _) -> decoded = value
         | Error _ -> false)
       [ 0; 1; 62; 63; 64; 127; 128; 16_384; 1_000_000 ]
  (* Huffman string vectors from RFC 7541 Appendix C. *)
  && H.hpack_huffman_encode "www.example.com"
     = hex "f1e3c2e5f23a6ba0ab90f4ff"
  && H.hpack_huffman_decode (hex "f1e3c2e5f23a6ba0ab90f4ff")
     = Ok "www.example.com"
  && H.hpack_huffman_encode "no-cache" = hex "a8eb10649cbf"
  && H.hpack_huffman_encode "custom-key" = hex "25a849e95ba97d7f"
  && H.hpack_huffman_encode "custom-value"
     = hex "25a849e95bb8e8b4bf"
  && H.hpack_huffman_encode "302" = hex "6402"
  && H.hpack_huffman_encode "private" = hex "aec3771a4b"
  && H.hpack_huffman_encode "" = ""
  && H.hpack_huffman_decode "" = Ok ""
  (* EOS inside a string, overlong padding, and non-ones
     padding are all COMPRESSION_ERROR. *)
  && H.hpack_huffman_decode (hex "ffffffff") = Error "COMPRESSION_ERROR"
  && H.hpack_huffman_decode "\xff" = Error "COMPRESSION_ERROR"
  && H.hpack_huffman_decode "\x00" = Error "COMPRESSION_ERROR"
  && List.for_all
       (fun text ->
         H.hpack_huffman_decode (H.hpack_huffman_encode text)
         = Ok text)
       [
         "a"; "hello world"; ":authority"; "\x00\x01\x02\xfe\xff";
         "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
         "The quick brown fox jumps over the lazy dog";
       ]
  (* string literal choice: Huffman only when strictly
     shorter; the H bit is honored either way on decode. *)
  && H.hpack_encode_string "www.example.com"
     = hex "8c" ^ hex "f1e3c2e5f23a6ba0ab90f4ff"
  && H.hpack_encode_string "\xff\xff" = "\x02\xff\xff"
  && H.hpack_decode_string (H.hpack_encode_string "gzip, deflate") 0
     = Ok ("gzip, deflate", String.length (H.hpack_encode_string "gzip, deflate"))
  && H.hpack_decode_string "\x05abc" 0 = Error "COMPRESSION_ERROR"
  && H.hpack_decode_string "" 0 = Error "COMPRESSION_ERROR"
  (* RFC 7541 C.3: request examples without Huffman,
     dynamic table state after each block. *)
  && (let dyn = H.hpack_dynamic_create () in
      H.hpack_decode_block dyn ~settings_max_table_size:4096
        (hex "828684410f7777772e6578616d706c652e636f6d")
      = Ok
          [
            (":method", "GET"); (":scheme", "http");
            (":path", "/"); (":authority", "www.example.com");
          ]
      && dyn_snapshot dyn = ([ (":authority", "www.example.com") ], 57)
      && H.hpack_decode_block dyn ~settings_max_table_size:4096
           (hex "828684be5886a8eb10649cbf")
         = Ok
             [
               (":method", "GET"); (":scheme", "http");
               (":path", "/"); (":authority", "www.example.com");
               ("cache-control", "no-cache");
             ]
      && dyn_snapshot dyn
         = ( [
               ("cache-control", "no-cache");
               (":authority", "www.example.com");
             ],
             110 )
      && H.hpack_decode_block dyn ~settings_max_table_size:4096
           (hex
              "828785bf400a637573746f6d2d6b65790c637573746f6d2d76616c7565")
         = Ok
             [
               (":method", "GET"); (":scheme", "https");
               (":path", "/index.html");
               (":authority", "www.example.com");
               ("custom-key", "custom-value");
             ]
      && dyn_snapshot dyn
         = ( [
               ("custom-key", "custom-value");
               ("cache-control", "no-cache");
               (":authority", "www.example.com");
             ],
             164 ))
  (* RFC 7541 C.4: the same requests Huffman-coded. *)
  && (let dyn = H.hpack_dynamic_create () in
      H.hpack_decode_block dyn ~settings_max_table_size:4096
        (hex "828684418cf1e3c2e5f23a6ba0ab90f4ff")
      = Ok
          [
            (":method", "GET"); (":scheme", "http");
            (":path", "/"); (":authority", "www.example.com");
          ]
      && dyn.H.dyn_size = 57
      && H.hpack_decode_block dyn ~settings_max_table_size:4096
           (hex "828684be5886a8eb10649cbf")
         = Ok
             [
               (":method", "GET"); (":scheme", "http");
               (":path", "/"); (":authority", "www.example.com");
               ("cache-control", "no-cache");
             ]
      && dyn.H.dyn_size = 110
      && H.hpack_decode_block dyn ~settings_max_table_size:4096
           (hex "828785bf408825a849e95ba97d7f8925a849e95bb8e8b4bf")
         = Ok
             [
               (":method", "GET"); (":scheme", "https");
               (":path", "/index.html");
               (":authority", "www.example.com");
               ("custom-key", "custom-value");
             ]
      && dyn.H.dyn_size = 164)
  (* RFC 7541 C.5: response examples, 256-byte table,
     eviction from the oldest end. *)
  && (let dyn = H.hpack_dynamic_create () in
      H.hpack_dynamic_resize dyn 256;
      H.hpack_decode_block dyn ~settings_max_table_size:256
        (hex
           "4803333032580770726976617465611d4d6f6e2c203231204f637420323031332032303a31333a323120474d546e1768747470733a2f2f7777772e6578616d706c652e636f6d")
      = Ok
          [
            (":status", "302"); ("cache-control", "private");
            ("date", "Mon, 21 Oct 2013 20:13:21 GMT");
            ("location", "https://www.example.com");
          ]
      && dyn.H.dyn_size = 222
      && H.hpack_decode_block dyn ~settings_max_table_size:256
           (hex "4803333037c1c0bf")
         = Ok
             [
               (":status", "307"); ("cache-control", "private");
               ("date", "Mon, 21 Oct 2013 20:13:21 GMT");
               ("location", "https://www.example.com");
             ]
      && dyn.H.dyn_size = 222
      && H.hpack_decode_block dyn ~settings_max_table_size:256
           (hex
              "88c1611d4d6f6e2c203231204f637420323031332032303a31333a323220474d54c05a04677a69707738666f6f3d4153444a4b48514b425a584f5157454f50495541585157454f49553b206d61782d6167653d333630303b2076657273696f6e3d31")
         = Ok
             [
               (":status", "200"); ("cache-control", "private");
               ("date", "Mon, 21 Oct 2013 20:13:22 GMT");
               ("location", "https://www.example.com");
               ("content-encoding", "gzip");
               ("set-cookie", "foo=ASDJKHQKBZXOQWEOPIUAXQWEOIU; max-age=3600; version=1");
             ]
      && dyn_snapshot dyn
         = ( [
               ("set-cookie", "foo=ASDJKHQKBZXOQWEOPIUAXQWEOIU; max-age=3600; version=1");
               ("content-encoding", "gzip");
               ("date", "Mon, 21 Oct 2013 20:13:22 GMT");
             ],
             215 ))
  (* RFC 7541 C.6: the same responses Huffman-coded. *)
  && (let dyn = H.hpack_dynamic_create () in
      H.hpack_dynamic_resize dyn 256;
      H.hpack_decode_block dyn ~settings_max_table_size:256
        (hex
           "488264025885aec3771a4b6196d07abe941054d444a8200595040b8166e082a62d1bff6e919d29ad171863c78f0b97c8e9ae82ae43d3")
      = Ok
          [
            (":status", "302"); ("cache-control", "private");
            ("date", "Mon, 21 Oct 2013 20:13:21 GMT");
            ("location", "https://www.example.com");
          ]
      && dyn.H.dyn_size = 222
      && H.hpack_decode_block dyn ~settings_max_table_size:256
           (hex "4883640effc1c0bf")
         = Ok
             [
               (":status", "307"); ("cache-control", "private");
               ("date", "Mon, 21 Oct 2013 20:13:21 GMT");
               ("location", "https://www.example.com");
             ]
      && dyn.H.dyn_size = 222
      && H.hpack_decode_block dyn ~settings_max_table_size:256
           (hex
              "88c16196d07abe941054d444a8200595040b8166e084a62d1bffc05a839bd9ab77ad94e7821dd7f2e6c7b335dfdfcd5b3960d5af27087f3672c1ab270fb5291f9587316065c003ed4ee5b1063d5007")
         = Ok
             [
               (":status", "200"); ("cache-control", "private");
               ("date", "Mon, 21 Oct 2013 20:13:22 GMT");
               ("location", "https://www.example.com");
               ("content-encoding", "gzip");
               ("set-cookie", "foo=ASDJKHQKBZXOQWEOPIUAXQWEOIU; max-age=3600; version=1");
             ]
      && dyn.H.dyn_size = 215)
  (* stateful encode -> decode roundtrip: the second block
     reuses dynamic entries the first inserted, and both
     tables evolve identically. *)
  && (let encoder = H.hpack_dynamic_create () in
      let decoder = H.hpack_dynamic_create () in
      let first =
        [
          (":method", "POST"); (":scheme", "https");
          (":path", "/v1/responses");
          (":authority", "api.openai.com");
          ("content-type", "application/json");
          ("x-custom", "value-1");
        ]
      in
      let second =
        [
          (":method", "POST"); (":scheme", "https");
          (":path", "/v1/responses");
          (":authority", "api.openai.com");
          ("content-type", "application/json");
          ("x-custom", "value-2");
        ]
      in
      H.hpack_decode_block decoder ~settings_max_table_size:4096
        (H.hpack_encode_block encoder first)
      = Ok first
      && H.hpack_decode_block decoder ~settings_max_table_size:4096
           (H.hpack_encode_block encoder second)
         = Ok second
      && encoder.H.dyn_entries = decoder.H.dyn_entries
      && encoder.H.dyn_size = decoder.H.dyn_size)
  (* sensitive fields encode never-indexed and are not
     inserted into the dynamic table. *)
  && (let dyn = H.hpack_dynamic_create () in
      let encoded =
        H.hpack_encode_field dyn ("authorization", "Bearer secret")
      in
      Char.code encoded.[0] land 0xf0 = 0x10
      && dyn.H.dyn_entries = []
      && H.hpack_decode_block (H.hpack_dynamic_create ())
           ~settings_max_table_size:4096 encoded
         = Ok [ ("authorization", "Bearer secret") ])
  && (let dyn = H.hpack_dynamic_create () in
      let encoded = H.hpack_encode_field dyn ("cookie", "a=b") in
      Char.code encoded.[0] land 0xf0 = 0x10
      && dyn.H.dyn_entries = [])
  (* dynamic table size updates must lead the block and
     stay within the SETTINGS limit. *)
  && (let dyn = H.hpack_dynamic_create () in
      H.hpack_decode_block dyn ~settings_max_table_size:4096
        (H.hpack_encode_table_size_update 128 ^ "\x82")
      = Ok [ (":method", "GET") ]
      && dyn.H.dyn_max_size = 128)
  && H.hpack_decode_block (H.hpack_dynamic_create ())
       ~settings_max_table_size:4096
       ("\x82" ^ H.hpack_encode_table_size_update 128)
     = Error "COMPRESSION_ERROR"
  && H.hpack_decode_block (H.hpack_dynamic_create ())
       ~settings_max_table_size:100
       (H.hpack_encode_table_size_update 128)
     = Error "COMPRESSION_ERROR"
  (* an entry larger than the table maximum empties the
     table and is not inserted. *)
  && (let dyn = H.hpack_dynamic_create () in
      H.hpack_dynamic_resize dyn 64;
      H.hpack_dynamic_insert dyn ("x-a", "1");
      dyn.H.dyn_size = 36
      && (H.hpack_dynamic_insert dyn
            ("x-big", String.make 100 'v');
          dyn.H.dyn_entries = [] && dyn.H.dyn_size = 0))
  && H.hpack_decode_block (H.hpack_dynamic_create ())
       ~settings_max_table_size:4096 "\x80"
     = Error "COMPRESSION_ERROR"
  && H.hpack_decode_block (H.hpack_dynamic_create ())
       ~settings_max_table_size:4096 "\xff\x00"
     = Error "COMPRESSION_ERROR"
  && H.hpack_entry (H.hpack_dynamic_create ()) 0 = None
  && H.hpack_entry (H.hpack_dynamic_create ()) 61
     = Some ("www-authenticate", "")
  && H.hpack_entry (H.hpack_dynamic_create ()) 62 = None
  (* field-list validation (RFC 9113 8.2). *)
  && H.h2_validate_field_list ~is_response:false
       [
         (":method", "GET"); (":scheme", "https");
         (":path", "/"); (":authority", "example.com");
         ("accept", "*/*");
       ]
     = Ok ()
  && H.h2_validate_field_list ~is_response:true
       [ (":status", "200"); ("content-type", "text/plain") ]
     = Ok ()
  && H.h2_validate_field_list ~is_response:false
       [ (":method", "GET"); (":scheme", "https") ]
     = Error "PROTOCOL_ERROR"
  && H.h2_validate_field_list ~is_response:true
       [ ("content-type", "text/plain") ]
     = Error "PROTOCOL_ERROR"
  && H.h2_validate_field_list ~is_response:false
       [
         (":method", "GET"); (":scheme", "https");
         (":path", "/"); ("Connection", "close");
       ]
     = Error "PROTOCOL_ERROR"
  && H.h2_validate_field_list ~is_response:false
       [
         (":method", "GET"); (":scheme", "https");
         (":path", "/"); ("connection", "close");
       ]
     = Error "PROTOCOL_ERROR"
  && H.h2_validate_field_list ~is_response:false
       [
         (":method", "GET"); (":scheme", "https");
         (":path", "/"); ("te", "gzip");
       ]
     = Error "PROTOCOL_ERROR"
  && H.h2_validate_field_list ~is_response:false
       [
         (":method", "GET"); (":scheme", "https");
         (":path", "/"); ("te", "trailers");
       ]
     = Ok ()
  && H.h2_validate_field_list ~is_response:false
       [
         ("accept", "*/*"); (":method", "GET");
         (":scheme", "https"); (":path", "/");
       ]
     = Error "PROTOCOL_ERROR"
  && H.h2_validate_field_list ~is_response:false
       [
         (":method", "GET"); (":method", "POST");
         (":scheme", "https"); (":path", "/");
       ]
     = Error "PROTOCOL_ERROR"
  && H.h2_validate_field_list ~is_response:true
       [ (":method", "GET"); (":status", "200") ]
     = Error "PROTOCOL_ERROR"
  (* request field construction: pseudo-headers first,
     host folded to :authority, connection-specific and
     pseudo headers dropped, names lowercased. *)
  && H.h2_request_fields ~meth:"POST" ~scheme:"https"
       ~authority:"api.openai.com" ~path:"/v1/responses"
       [
         ("Host", "ignored.example"); ("Content-Type", "application/json");
         ("Connection", "close"); ("Transfer-Encoding", "chunked");
         (":path", "/spoofed"); ("X-Trace", "1");
       ]
     = [
         (":method", "POST"); (":scheme", "https");
         (":authority", "api.openai.com");
         (":path", "/v1/responses");
         ("content-type", "application/json"); ("x-trace", "1");
       ]
