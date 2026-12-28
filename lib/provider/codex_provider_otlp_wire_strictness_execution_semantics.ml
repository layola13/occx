(* Completeness deepening round 64 (2026-12-26):
   OTLP protobuf wire strictness execution本体, semantic 1:1
   at 52baeae.  Upstream decodes OTLP bodies with prost
   (tonic-prost / opentelemetry-proto generated messages):
   decode_varint takes at most 10 bytes and the tenth byte
   may only be 0 or 1 (a continuation form there is an
   overflow, not a truncation), decode_key rejects field 0,
   fields past 2^29-1 and wire types 6/7, unknown fields of
   every known wire type -- groups included -- are skipped
   by typed messages, a known field with the wrong wire
   type is a decode error, and string fields must be valid
   UTF-8.  Earlier rounds transcribed Codex_otlp_wire_codec
   shaping; this module executes the strictness surface
   with negative probes.  Deviations fixed this round: a
   length prefix at or past 2^63 wrapped through
   Int64.to_int into a small accepted length (same signed
   compare in the cloud tunnel protobuf skip), a tenth
   varint byte of 0x80/0x81 at end of buffer reported
   truncated instead of overflow, group fields were
   rejected instead of skipped/retained, and AnyValue
   members with the wrong wire type or invalid UTF-8
   string payloads were silently dropped.  Overlap
   registered only: shaping from Codex_otlp_wire_codec,
   Codex_cloud_wire_tcp_tunnel and Codex_encoding_utilities;
   nothing replaced.  DEMO web_search/default tool supply
   and the permissions bridge are untouched.  ococ overlap
   unchanged. *)

module O = Codex_otlp_wire_codec
module T = Codex_cloud_wire_tcp_tunnel

let registry =
  [
    "varint canonical boundaries";
    "varint overlong accepted";
    "varint ten byte max value";
    "varint tenth byte two overflow";
    "varint tenth byte continuation overflow at eof";
    "varint eleventh byte overflow";
    "varint truncated mid value";
    "varint empty truncated";
    "tag field zero rejected";
    "tag max field accepted";
    "tag past max field rejected";
    "wire type six seven rejected";
    "length delimited exact and truncated";
    "length prefix past 2^63 not wrapped";
    "length prefix 2^62 overflow";
    "fixed32 fixed64 truncated";
    "group unknown field retained round trip";
    "group nested round trip";
    "group mismatched end rejected";
    "group unterminated rejected";
    "stray end group rejected";
    "packed varints truncated and overflow";
    "packed fixed64 non multiple rejected";
    "repeated packed and unpacked mixed";
    "anyvalue wrong wire type rejected";
    "anyvalue invalid utf8 string rejected";
    "anyvalue bytes invalid utf8 accepted";
    "keyvalue invalid utf8 key rejected";
    "unknown fields survive reencode";
    "cloud tunnel length past 2^63 not wrapped";
    "grpc frame flag and incomplete";
    "grpc message percent strictness";
  ]

let registry_count = List.length registry

let bytes ints = String.of_seq (List.to_seq (List.map Char.chr ints))

(* varint spelling of an int64, canonical *)
let varint value =
  let rec go value acc =
    let low = Int64.to_int (Int64.logand value 0x7fL) in
    let rest = Int64.shift_right_logical value 7 in
    if rest = 0L then List.rev (low :: acc)
    else go rest ((low lor 0x80) :: acc)
  in
  bytes (go value [])

let tag number wire = varint (Int64.of_int ((number lsl 3) lor wire))

let is_error result = match result with Error _ -> true | Ok _ -> false

let production_agrees () =
  registry_count = 32
  (* varint boundaries *)
  && O.decode_varint "\x00" 0 = Ok (0L, 1)
  && O.decode_varint "\x7f" 0 = Ok (127L, 1)
  && O.decode_varint "\x80\x01" 0 = Ok (128L, 2)
  && O.decode_varint (varint (-1L)) 0 = Ok (-1L, 10)
  && O.decode_varint "\x80\x80\x80\x80\x80\x80\x80\x80\x80\x00" 0
     = Ok (0L, 10)
  && O.decode_varint "\xff\xff\xff\xff\xff\xff\xff\xff\xff\x01" 0
     = Ok (-1L, 10)
  && O.decode_varint "\xff\xff\xff\xff\xff\xff\xff\xff\xff\x02" 0
     = Error O.Decode_varint_overflow
  (* tenth byte with the continuation bit set is overflow
     even when the buffer ends there (prost rejects any
     tenth byte above 1) *)
  && O.decode_varint "\x80\x80\x80\x80\x80\x80\x80\x80\x80\x80" 0
     = Error O.Decode_varint_overflow
  && O.decode_varint "\xff\xff\xff\xff\xff\xff\xff\xff\xff\x81" 0
     = Error O.Decode_varint_overflow
  && O.decode_varint
       "\x80\x80\x80\x80\x80\x80\x80\x80\x80\x80\x01" 0
     = Error O.Decode_varint_overflow
  && O.decode_varint "\x80" 0 = Error O.Decode_truncated
  && O.decode_varint "" 0 = Error O.Decode_truncated
  (* tags *)
  && O.decode_fields "\x00"
     = Error (O.Decode_invalid_field_number 0)
  && (match O.decode_fields (tag O.max_field_number 0 ^ "\x01") with
     | Ok [ field ] -> field.O.field_number = O.max_field_number
     | _ -> false)
  && is_error
       (O.decode_fields (tag (O.max_field_number + 1) 0 ^ "\x01"))
  && O.decode_fields "\x0e" = Error (O.Decode_invalid_wire_type 6)
  && O.decode_fields "\x0f" = Error (O.Decode_invalid_wire_type 7)
  (* length-delimited *)
  && (match O.decode_fields "\x12\x03abc" with
     | Ok [ { O.field_value = O.Wire_bytes "abc"; _ } ] -> true
     | _ -> false)
  && O.decode_fields "\x12\x03ab" = Error O.Decode_length_overflow
  (* a length prefix of 2^63+3 must not wrap to 3 *)
  && O.decode_fields
       ("\x12" ^ varint (Int64.add Int64.min_int 3L) ^ "abc")
     = Error O.Decode_length_overflow
  && O.decode_fields
       ("\x12" ^ varint 4611686018427387904L (* 2^62 *) ^ "abc")
     = Error O.Decode_length_overflow
  && O.decode_fields "\x09\x01\x02\x03" = Error O.Decode_truncated
  && O.decode_fields "\x0d\x01\x02" = Error O.Decode_truncated
  (* groups: unknown group fields decode and re-encode
     byte-identically; typed collectors ignore them *)
  && (let payload = tag 50 3 ^ tag 1 0 ^ "\x2a" ^ tag 50 4 in
      match O.decode_fields payload with
      | Ok [ field ] ->
          O.encode_fields [ field ] = payload
          && O.last_varint 50 [ field ] = None
      | _ -> false)
  && (let payload =
        tag 50 3 ^ tag 51 3 ^ tag 1 2 ^ "\x01x" ^ tag 51 4
        ^ tag 50 4
      in
      match O.decode_fields payload with
      | Ok [ field ] -> O.encode_fields [ field ] = payload
      | _ -> false)
  && is_error (O.decode_fields (tag 50 3 ^ tag 1 0 ^ "\x2a" ^ tag 51 4))
  && is_error (O.decode_fields (tag 50 3 ^ tag 1 0 ^ "\x2a"))
  && is_error (O.decode_fields (tag 50 4))
  (* packed repeated *)
  && O.decode_packed_varints "\x01\x80\x02" = Ok [ 1L; 256L ]
  && O.decode_packed_varints "\x01\x80" = Error O.Decode_truncated
  && O.decode_packed_varints
       "\xff\xff\xff\xff\xff\xff\xff\xff\xff\x02"
     = Error O.Decode_varint_overflow
  && O.decode_packed_fixed64 "\x01\x02\x03" = Error O.Decode_truncated
  && (match
        O.decode_fields
          (tag 7 0 ^ "\x01" ^ tag 7 2 ^ "\x02\x02\x03" ^ tag 7 0
         ^ "\x04")
      with
     | Ok fields -> O.repeated_varints 7 fields = [ 1L; 2L; 3L; 4L ]
     | Error _ -> false)
  (* AnyValue oneof strictness *)
  && is_error (O.decode_any_value (tag 1 0 ^ "\x01"))
  && is_error (O.decode_any_value (tag 2 2 ^ "\x01\x01"))
  && is_error (O.decode_any_value (tag 4 0 ^ "\x01"))
  && is_error (O.decode_any_value (tag 1 2 ^ "\x02\xff\xfe"))
  && (match O.decode_any_value (tag 7 2 ^ "\x02\xff\xfe") with
     | Ok (Codex_analytics_events_traces.Av_bytes "\xff\xfe") -> true
     | _ -> false)
  && is_error
       (O.decode_key_value (tag 1 2 ^ "\x01\xff"))
  (* unknown fields of every wire type survive re-encode *)
  && (let payload =
        tag 100 0 ^ "\x05" ^ tag 101 1 ^ "12345678" ^ tag 102 2
        ^ "\x02xy" ^ tag 103 5 ^ "abcd" ^ tag 104 3 ^ tag 1 0
        ^ "\x09" ^ tag 104 4
      in
      match O.decode_fields payload with
      | Ok fields -> O.encode_fields fields = payload
      | Error _ -> false)
  (* the cloud tunnel protobuf skip shares the length rule *)
  && is_error
       (T.pb_decode_fields
          ("\x12" ^ varint (Int64.add Int64.min_int 3L) ^ "abc"))
  (* gRPC framing around the payload *)
  && O.grpc_decode_frame "\x02\x00\x00\x00\x00"
     = O.Grpc_frame_invalid "invalid gRPC compressed flag"
  && O.grpc_decode_frame "\x00\x00\x00\x00\x05ab"
     = O.Grpc_frame_incomplete
  && O.grpc_message_decode "%41%zz%4" = "A%zz%4"
  && O.grpc_message_decode "%0a%0A" = "\n\n"
