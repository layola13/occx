(* Browser stream tunnel wire codec: a 1:1 semantic port of opencode
   v2.6.6 packages/plugin-browser/src/stream-wire.ts.

   One frame per binary WebSocket message: version(1) type(1)
   streamID(4, BE) payloadLength(4, BE) payload. *)

let stream_protocol_version = 1
let frame_header_bytes = 10

(* Target payload size for outbound DATA frames. *)
let frame_data_chunk_bytes = 16 * 1024

(* Maximum payload accepted in any single frame. *)
let max_frame_payload_bytes = 64 * 1024

(* Hard WebSocket maxPayload cap including header overhead. *)
let max_ws_frame_bytes = max_frame_payload_bytes + frame_header_bytes + 1024

(* Default server-side per-stream receive window for uploads (1.5 MiB). *)
let default_stream_window_bytes = 1536 * 1024

(* Default desktop-side per-stream receive window (512 KiB). *)
let default_client_stream_window_bytes = 512 * 1024

(* Hard upper bound on any stream window. *)
let max_stream_window_bytes = 4 * 1024 * 1024

(* Bound WebSocket write buffer so control frames are never buried. *)
let max_ws_buffered_bytes = 256 * 1024

(* Hard cap on total buffered bytes across one attachment's streams. *)
let max_attachment_buffered_bytes = 8 * 1024 * 1024

(* Hard cap on concurrent streams per attachment. *)
let max_streams_per_attachment = 128

(* Hard cap on concurrent in-flight TCP connects per attachment. *)
let max_pending_connects_per_attachment = 32

let max_host_bytes = 253
let max_reason_bytes = 256

module Frame_type = struct
  let open_ = 0x01
  let opened = 0x02
  let data = 0x03
  let window_update = 0x04
  let fin = 0x05
  let reset = 0x06
  let ping = 0x07
  let pong = 0x08
  let goaway = 0x09
end

module Reset_code = struct
  let cancelled = 0x0000
  let connect_failed = 0x0001
  let policy_denied = 0x0002
  let limit_exceeded = 0x0003
  let protocol_error = 0x0004
  let attachment_closed = 0x0005
  let internal_error = 0x0006
end

type frame =
  | Open of {
      stream_id : int;
      host : string;
      port : int;
      initial_window : int;
    }
  | Opened of { stream_id : int; initial_window : int }
  | Data of { stream_id : int; data : string }
  | Window_update of { stream_id : int; delta : int }
  | Fin of { stream_id : int }
  | Reset of { stream_id : int; code : int; reason : string }
  | Ping of { token : string }
  | Pong of { token : string }
  | Goaway of { code : int; reason : string }

exception Wire_protocol_error of string

let fail message = raise (Wire_protocol_error message)

let host_pattern_ok host =
  String.for_all
    (fun c ->
      (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || c = '.' || c = '_' || c = ':' || c = '%' || c = '-')
    host

let assert_stream_id stream_id =
  if stream_id < 1 || stream_id > 0xffffffff then
    fail (Printf.sprintf "Invalid streamID: %d." stream_id)

let assert_port port =
  if port < 1 || port > 65_535 then
    fail (Printf.sprintf "Invalid port: %d." port)

let assert_window bytes =
  if bytes < 1 || bytes > max_stream_window_bytes then
    fail (Printf.sprintf "Invalid window/credit size: %d." bytes)

let set_u16 buffer offset value =
  Bytes.set buffer offset (Char.chr ((value lsr 8) land 0xff));
  Bytes.set buffer (offset + 1) (Char.chr (value land 0xff))

let set_u32 buffer offset value =
  Bytes.set buffer offset (Char.chr ((value lsr 24) land 0xff));
  Bytes.set buffer (offset + 1) (Char.chr ((value lsr 16) land 0xff));
  Bytes.set buffer (offset + 2) (Char.chr ((value lsr 8) land 0xff));
  Bytes.set buffer (offset + 3) (Char.chr (value land 0xff))

let get_u16 text offset =
  (Char.code text.[offset] lsl 8) lor Char.code text.[offset + 1]

let get_u32 text offset =
  (Char.code text.[offset] lsl 24)
  lor (Char.code text.[offset + 1] lsl 16)
  lor (Char.code text.[offset + 2] lsl 8)
  lor Char.code text.[offset + 3]

let alloc_header type_ stream_id payload_length =
  let out = Bytes.create (frame_header_bytes + payload_length) in
  Bytes.set out 0 (Char.chr stream_protocol_version);
  Bytes.set out 1 (Char.chr type_);
  set_u32 out 2 stream_id;
  set_u32 out 6 payload_length;
  out

(* reason.slice(0, 256) then encode then subarray(0, 256): the JS
   slice is by UTF-16 code units; reasons we send are ASCII, and a
   byte cap of 256 matches the wire limit either way. *)
let reason_bytes reason =
  if String.length reason > max_reason_bytes then
    String.sub reason 0 max_reason_bytes
  else reason

let encode_frame = function
  | Open { stream_id; host; port; initial_window } ->
      assert_stream_id stream_id;
      assert_port port;
      assert_window initial_window;
      if
        String.length host < 1
        || String.length host > max_host_bytes
        || not (host_pattern_ok host)
      then fail (Printf.sprintf "Invalid OPEN host: %s" host);
      let out =
        alloc_header Frame_type.open_ stream_id (6 + String.length host)
      in
      set_u16 out frame_header_bytes port;
      set_u32 out (frame_header_bytes + 2) initial_window;
      Bytes.blit_string host 0 out (frame_header_bytes + 6)
        (String.length host);
      Bytes.to_string out
  | Opened { stream_id; initial_window } ->
      assert_stream_id stream_id;
      assert_window initial_window;
      let out = alloc_header Frame_type.opened stream_id 4 in
      set_u32 out frame_header_bytes initial_window;
      Bytes.to_string out
  | Data { stream_id; data } ->
      assert_stream_id stream_id;
      if String.length data < 1 || String.length data > max_frame_payload_bytes
      then
        fail
          (Printf.sprintf "Invalid DATA length: %d" (String.length data));
      let out = alloc_header Frame_type.data stream_id (String.length data) in
      Bytes.blit_string data 0 out frame_header_bytes (String.length data);
      Bytes.to_string out
  | Window_update { stream_id; delta } ->
      assert_stream_id stream_id;
      assert_window delta;
      let out = alloc_header Frame_type.window_update stream_id 4 in
      set_u32 out frame_header_bytes delta;
      Bytes.to_string out
  | Fin { stream_id } ->
      assert_stream_id stream_id;
      Bytes.to_string (alloc_header Frame_type.fin stream_id 0)
  | Reset { stream_id; code; reason } ->
      assert_stream_id stream_id;
      let reason = reason_bytes reason in
      let out =
        alloc_header Frame_type.reset stream_id (2 + String.length reason)
      in
      set_u16 out frame_header_bytes code;
      Bytes.blit_string reason 0 out (frame_header_bytes + 2)
        (String.length reason);
      Bytes.to_string out
  | Ping { token } ->
      if String.length token <> 8 then
        fail "PING/PONG token must be 8 bytes.";
      let out = alloc_header Frame_type.ping 0 8 in
      Bytes.blit_string token 0 out frame_header_bytes 8;
      Bytes.to_string out
  | Pong { token } ->
      if String.length token <> 8 then
        fail "PING/PONG token must be 8 bytes.";
      let out = alloc_header Frame_type.pong 0 8 in
      Bytes.blit_string token 0 out frame_header_bytes 8;
      Bytes.to_string out
  | Goaway { code; reason } ->
      let reason = reason_bytes reason in
      let out =
        alloc_header Frame_type.goaway 0 (2 + String.length reason)
      in
      set_u16 out frame_header_bytes code;
      Bytes.blit_string reason 0 out (frame_header_bytes + 2)
        (String.length reason);
      Bytes.to_string out

let normalize_reset_code = function
  | 0x0000 | 0x0001 | 0x0002 | 0x0003 | 0x0004 | 0x0005 | 0x0006 as code ->
      code
  | _ -> Reset_code.internal_error

(* TextDecoder("utf-8", {fatal:true}) *)
let decode_utf8 text =
  let length = String.length text in
  let rec loop index =
    if index >= length then text
    else
      let byte = Char.code text.[index] in
      let width, minimum =
        if byte < 0x80 then (1, 0)
        else if byte >= 0xc2 && byte <= 0xdf then (2, 0x80)
        else if byte >= 0xe0 && byte <= 0xef then (3, 0x800)
        else if byte >= 0xf0 && byte <= 0xf4 then (4, 0x10000)
        else fail "Frame contains invalid UTF-8."
      in
      if index + width > length then fail "Frame contains invalid UTF-8.";
      let codepoint = ref (byte land (0x7f lsr width)) in
      for offset = 1 to width - 1 do
        let continuation = Char.code text.[index + offset] in
        if continuation land 0xc0 <> 0x80 then
          fail "Frame contains invalid UTF-8.";
        codepoint := (!codepoint lsl 6) lor (continuation land 0x3f)
      done;
      if
        !codepoint < minimum || !codepoint > 0x10ffff
        || (!codepoint >= 0xd800 && !codepoint <= 0xdfff)
      then fail "Frame contains invalid UTF-8.";
      loop (index + width)
  in
  loop 0

let decode_frame raw =
  if String.length raw < frame_header_bytes then
    fail (Printf.sprintf "Frame too short: %d bytes." (String.length raw));
  let version = Char.code raw.[0] in
  if version <> stream_protocol_version then
    fail (Printf.sprintf "Unsupported stream protocol version: %d." version);
  let type_ = Char.code raw.[1] in
  let stream_id = get_u32 raw 2 in
  let length = get_u32 raw 6 in
  if length > max_frame_payload_bytes then
    fail (Printf.sprintf "Frame payload exceeds limit: %d bytes." length);
  if String.length raw <> frame_header_bytes + length then
    fail
      (Printf.sprintf "Frame length mismatch: header declares %d, actual %d."
         length
         (String.length raw - frame_header_bytes));
  let payload = String.sub raw frame_header_bytes length in
  match type_ with
  | 0x01 ->
      assert_stream_id stream_id;
      if length < 7 || length > 6 + max_host_bytes then
        fail (Printf.sprintf "Invalid OPEN payload length: %d." length);
      let port = get_u16 raw frame_header_bytes in
      assert_port port;
      let initial_window = get_u32 raw (frame_header_bytes + 2) in
      assert_window initial_window;
      let host = decode_utf8 (String.sub payload 6 (length - 6)) in
      if
        String.length host < 1
        || String.length host > max_host_bytes
        || not (host_pattern_ok host)
      then fail "Invalid OPEN target host.";
      Open { stream_id; host; port; initial_window }
  | 0x02 ->
      assert_stream_id stream_id;
      if length <> 4 then
        fail (Printf.sprintf "Invalid OPENED payload length: %d." length);
      let initial_window = get_u32 raw frame_header_bytes in
      assert_window initial_window;
      Opened { stream_id; initial_window }
  | 0x03 ->
      assert_stream_id stream_id;
      if length < 1 then fail "DATA frame must carry at least 1 byte.";
      Data { stream_id; data = payload }
  | 0x04 ->
      assert_stream_id stream_id;
      if length <> 4 then
        fail
          (Printf.sprintf "Invalid WINDOW_UPDATE payload length: %d." length);
      let delta = get_u32 raw frame_header_bytes in
      assert_window delta;
      Window_update { stream_id; delta }
  | 0x05 ->
      assert_stream_id stream_id;
      if length <> 0 then
        fail (Printf.sprintf "Invalid FIN payload length: %d." length);
      Fin { stream_id }
  | 0x06 ->
      assert_stream_id stream_id;
      if length < 2 || length > 2 + max_reason_bytes then
        fail (Printf.sprintf "Invalid RESET payload length: %d." length);
      let code = normalize_reset_code (get_u16 raw frame_header_bytes) in
      let reason =
        if length > 2 then decode_utf8 (String.sub payload 2 (length - 2))
        else ""
      in
      Reset { stream_id; code; reason }
  | 0x07 | 0x08 ->
      if stream_id <> 0 then fail "PING/PONG must use streamID 0.";
      if length <> 8 then
        fail (Printf.sprintf "Invalid PING/PONG payload length: %d." length);
      if type_ = 0x07 then Ping { token = payload } else Pong { token = payload }
  | 0x09 ->
      if stream_id <> 0 then fail "GOAWAY must use streamID 0.";
      if length < 2 || length > 2 + max_reason_bytes then
        fail (Printf.sprintf "Invalid GOAWAY payload length: %d." length);
      let code = normalize_reset_code (get_u16 raw frame_header_bytes) in
      let reason =
        if length > 2 then decode_utf8 (String.sub payload 2 (length - 2))
        else ""
      in
      Goaway { code; reason }
  | _ -> fail (Printf.sprintf "Unknown stream frame type: %d." type_)
