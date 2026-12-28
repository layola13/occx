(* Provider OTLP wire codec semantics.

   Scope (COVERAGE long tail: "OTLP/cloud protobuf byte-exact
   differential vs the external SDKs"): the decode half and the
   JSON half of the opentelemetry-otlp exporter boundary that
   Codex_analytics_events_traces section 9 left as encode-only,
   plus the metrics.proto bodies it did not carry (exemplars,
   exponential histogram, summary), the gRPC length-prefixed
   framing and trailer/status surface, the partial-success
   export responses, and the HTTP signal paths / retryable
   status table the SDK applies around the payload.

   Upstream anchors: otel/src/otlp.rs (client construction,
   timeout resolution), otel/src/provider.rs and
   otel/src/metrics/client.rs (Protocol::HttpBinary /
   HttpJson / Grpc selection), otel/src/config.rs (Json is the
   statsig metrics default). The .proto field numbers are the
   external opentelemetry-proto definitions the SDK encodes;
   they are copied 1:1 as constants, like every embedded
   upstream constant in this tree. No network is touched:
   every function is a pure codec over bytes/JSON values.

   Reuse (iron rule, copy-style): the protobuf encoders and
   record types are Codex_analytics_events_traces section 9,
   executed here rather than re-derived; JSON is Codex_json;
   base64 is Codex_encoding_utilities (url alphabet translated
   to the standard alphabet proto3 JSON requires). Sending
   stays the sqrequest subprocess engine; this module adds no
   second transport and links no ocaml_opencode_lib. *)

module J = Codex_json
module A = Codex_analytics_events_traces
module U = Codex_encoding_utilities

(* ================================================================== *)
(* 1. Generic protobuf decoder (proto3 wire, decode half)             *)
(* ================================================================== *)

(* Wire types: 0 varint, 1 fixed64, 2 length-delimited,
   3 start-group, 4 end-group, 5 fixed32. Reserved 6/7 are
   decode errors, matching prost: an unknown wire type
   fails the whole message, it is never skipped. Unknown
   fields of a known wire type are skipped by prost typed
   messages, groups included (skip_field walks to the
   matching end-group); the decoder below keeps them as
   ordinary fields so the skip is representable and
   re-encode round-trips. *)
type wire_value =
  | Wire_varint of int64
  | Wire_fixed64 of int64
  | Wire_bytes of string
  | Wire_group of wire_field list
  | Wire_fixed32 of int32

and wire_field = { field_number : int; field_value : wire_value }

let wire_type_of_value = function
  | Wire_varint _ -> 0
  | Wire_fixed64 _ -> 1
  | Wire_bytes _ -> 2
  | Wire_group _ -> 3
  | Wire_fixed32 _ -> 5

type decode_error =
  | Decode_truncated (* buffer ends inside a field *)
  | Decode_varint_overflow (* more than 10 bytes / bits past 64 *)
  | Decode_invalid_wire_type of int
  | Decode_invalid_field_number of int (* 0 or above 2^29-1 *)
  | Decode_length_overflow (* length prefix past buffer end *)
  | Decode_unexpected_end_group of int
  | Decode_wrong_wire_type of
      { field : int; expected : int; actual : int }
  | Decode_invalid_utf8 of int (* string field number *)

let decode_error_to_string = function
  | Decode_truncated -> "truncated protobuf message"
  | Decode_varint_overflow -> "protobuf varint overflow"
  | Decode_invalid_wire_type wire ->
      Printf.sprintf "invalid protobuf wire type %d" wire
  | Decode_invalid_field_number number ->
      Printf.sprintf "invalid protobuf field number %d" number
  | Decode_length_overflow -> "protobuf length-delimited field overflow"
  | Decode_unexpected_end_group number ->
      Printf.sprintf "unexpected protobuf end-group for field %d" number
  | Decode_wrong_wire_type { field; expected; actual } ->
      Printf.sprintf
        "wrong wire type for field %d: expected %s, got %s" field
        (match expected with
         | 0 -> "varint"
         | 1 -> "64-bit"
         | 2 -> "length-delimited"
         | 3 -> "start-group"
         | 5 -> "32-bit"
         | other -> string_of_int other)
        (match actual with
         | 0 -> "varint"
         | 1 -> "64-bit"
         | 2 -> "length-delimited"
         | 3 -> "start-group"
         | 5 -> "32-bit"
         | other -> string_of_int other)
  | Decode_invalid_utf8 field ->
      Printf.sprintf "invalid string value: field %d is not valid UTF-8"
        field

let max_field_number = (1 lsl 29) - 1

(* Varint decode: little-endian base-128, at most 10 bytes.
   The tenth byte may only contribute bit 63; prost accepts
   non-canonical (overlong) encodings of values that fit and
   rejects an eleventh byte. Returns value and next offset. *)
let decode_varint buffer offset =
  let length = String.length buffer in
  let rec go shift acc pos count =
    if pos >= length then Error Decode_truncated
    else if count >= 10 then Error Decode_varint_overflow
    else
      let byte = Char.code buffer.[pos] in
      let low = Int64.of_int (byte land 0x7f) in
      (* the tenth byte may only be 0 or 1: a continuation
         form (0x80/0x81) is overflow even at end of buffer,
         as prost rejects any tenth byte above 1 *)
      if shift = 63 && byte > 1 then Error Decode_varint_overflow
      else
        let acc =
          Int64.logor acc (Int64.shift_left low shift)
        in
        if byte land 0x80 = 0 then Ok (acc, pos + 1)
        else go (shift + 7) acc (pos + 1) (count + 1)
  in
  go 0 0L offset 0

let decode_fixed buffer offset width =
  if offset + width > String.length buffer then
    Error Decode_truncated
  else
    let acc = ref 0L in
    for index = width - 1 downto 0 do
      acc :=
        Int64.logor
          (Int64.shift_left !acc 8)
          (Int64.of_int (Char.code buffer.[offset + index]))
    done;
    Ok (!acc, offset + width)

let rec decode_field buffer offset =
  match decode_varint buffer offset with
  | Error _ as error -> error
  | Ok (tag, pos) ->
      let wire = Int64.to_int (Int64.logand tag 0x7L) in
      let number = Int64.to_int (Int64.shift_right_logical tag 3) in
      if number <= 0 || number > max_field_number then
        Error (Decode_invalid_field_number number)
      else
        (match wire with
         | 0 -> (
             match decode_varint buffer pos with
             | Ok (value, next) ->
                 Ok
                   ( { field_number = number;
                       field_value = Wire_varint value },
                     next )
             | Error _ as error -> error)
         | 1 -> (
             match decode_fixed buffer pos 8 with
             | Ok (value, next) ->
                 Ok
                   ( { field_number = number;
                       field_value = Wire_fixed64 value },
                     next )
             | Error _ as error -> error)
         | 2 -> (
             match decode_varint buffer pos with
             | Error _ as error -> error
             | Ok (length, start) ->
                 (* compare in int64: a length at or past 2^63
                    is negative as int64 and must not wrap
                    through Int64.to_int into a small length *)
                 if
                   length < 0L
                   || length
                      > Int64.of_int (String.length buffer - start)
                 then Error Decode_length_overflow
                 else
                   let length = Int64.to_int length in
                   Ok
                     ( { field_number = number;
                         field_value =
                           Wire_bytes (String.sub buffer start length) },
                       start + length ))
         | 3 ->
             (* group: fields until the matching end-group
                tag; a mismatched end-group or end of buffer
                is an error, as in prost skip_field *)
             let rec collect pos acc =
               if pos >= String.length buffer then
                 Error Decode_truncated
               else
                 match decode_varint buffer pos with
                 | Error _ as error -> error
                 | Ok (inner_tag, after_tag) ->
                     let inner_wire =
                       Int64.to_int (Int64.logand inner_tag 0x7L)
                     in
                     let inner_number =
                       Int64.to_int
                         (Int64.shift_right_logical inner_tag 3)
                     in
                     if inner_wire = 4 then
                       if inner_number = number then
                         Ok
                           ( { field_number = number;
                               field_value =
                                 Wire_group (List.rev acc) },
                             after_tag )
                       else
                         Error
                           (Decode_unexpected_end_group inner_number)
                     else
                       (match decode_field buffer pos with
                       | Ok (field, next) -> collect next (field :: acc)
                       | Error _ as error -> error)
             in
             collect pos []
         | 4 -> Error (Decode_unexpected_end_group number)
         | 5 -> (
             match decode_fixed buffer pos 4 with
             | Ok (value, next) ->
                 Ok
                   ( { field_number = number;
                       field_value =
                         Wire_fixed32 (Int64.to_int32 value) },
                     next )
             | Error _ as error -> error)
         | other -> Error (Decode_invalid_wire_type other))

let decode_fields buffer =
  let rec go offset acc =
    if offset = String.length buffer then Ok (List.rev acc)
    else
      match decode_field buffer offset with
      | Ok (field, next) -> go next (field :: acc)
      | Error _ as error -> error
  in
  go 0 []

(* Re-encode a decoded field set. Canonical form: varints are
   minimal, fields keep decode order, unknown fields survive.
   This is the prost unknown-field round trip. *)
let rec encode_wire_field field =
  match field.field_value with
  | Wire_varint value ->
      A.pb_bytes_of_ints
        (A.pb_tag field.field_number 0 @ A.pb_varint value)
  | Wire_fixed64 bits -> A.pb_field_fixed64 field.field_number bits
  | Wire_bytes payload -> A.pb_field_msg field.field_number payload
  | Wire_group fields ->
      A.pb_bytes_of_ints (A.pb_tag field.field_number 3)
      ^ String.concat "" (List.map encode_wire_field fields)
      ^ A.pb_bytes_of_ints (A.pb_tag field.field_number 4)
  | Wire_fixed32 bits ->
      let bytes =
        List.init 4 (fun index ->
            Int32.to_int
              (Int32.logand
                 (Int32.shift_right_logical bits (8 * index))
                 0xffl))
      in
      A.pb_bytes_of_ints (A.pb_tag field.field_number 5 @ bytes)

let encode_fields fields =
  String.concat "" (List.map encode_wire_field fields)

(* Scalar interpretations over a decoded varint. int32/int64
   negatives arrive as 10-byte two's-complement varints and
   truncate back; sint32/sint64 are zigzag; bool is any
   non-zero; enum is the int32 value, unknown numbers kept. *)
let varint_as_int32 value = Int64.to_int32 value
let varint_as_bool value = value <> 0L

let zigzag_decode value =
  Int64.logxor
    (Int64.shift_right_logical value 1)
    (Int64.neg (Int64.logand value 1L))

let zigzag_encode value =
  Int64.logxor (Int64.shift_left value 1)
    (Int64.shift_right value 63)

let fixed64_as_double bits = Int64.float_of_bits bits
let fixed32_as_float bits = Int32.float_of_bits bits

(* Packed repeated decode: a length-delimited payload of
   concatenated varints (or fixed32/fixed64 lanes). Proto3
   parsers must accept both packed and unpacked spellings of
   a repeated numeric field; the collectors below do. *)
let decode_packed_varints payload =
  let rec go offset acc =
    if offset = String.length payload then Ok (List.rev acc)
    else
      match decode_varint payload offset with
      | Ok (value, next) -> go next (value :: acc)
      | Error _ as error -> error
  in
  go 0 []

let decode_packed_fixed64 payload =
  if String.length payload mod 8 <> 0 then Error Decode_truncated
  else
    let count = String.length payload / 8 in
    Ok
      (List.init count (fun index ->
           match decode_fixed payload (index * 8) 8 with
           | Ok (value, _) -> value
           | Error _ -> 0L))

let fields_named number fields =
  List.filter (fun field -> field.field_number = number) fields

let last_varint number fields =
  List.fold_left
    (fun acc field ->
      match field.field_value with
      | Wire_varint value when field.field_number = number ->
          Some value
      | _ -> acc)
    None fields

let last_bytes number fields =
  List.fold_left
    (fun acc field ->
      match field.field_value with
      | Wire_bytes payload when field.field_number = number ->
          Some payload
      | _ -> acc)
    None fields

let all_bytes number fields =
  List.filter_map
    (fun field ->
      match field.field_value with
      | Wire_bytes payload when field.field_number = number ->
          Some payload
      | _ -> None)
    fields

let repeated_varints number fields =
  List.concat_map
    (fun field ->
      if field.field_number <> number then []
      else
        match field.field_value with
        | Wire_varint value -> [ value ]
        | Wire_bytes payload -> (
            match decode_packed_varints payload with
            | Ok values -> values
            | Error _ -> [])
        | Wire_fixed64 _ | Wire_fixed32 _ | Wire_group _ -> [])
    fields

let repeated_doubles number fields =
  List.concat_map
    (fun field ->
      if field.field_number <> number then []
      else
        match field.field_value with
        | Wire_fixed64 bits -> [ fixed64_as_double bits ]
        | Wire_bytes payload -> (
            match decode_packed_fixed64 payload with
            | Ok lanes -> List.map fixed64_as_double lanes
            | Error _ -> [])
        | Wire_varint _ | Wire_fixed32 _ | Wire_group _ -> [])
    fields

let int64_or_zero = function Some value -> value | None -> 0L
let int_or_zero option = Int64.to_int (int64_or_zero option)
let string_or_empty = function Some value -> value | None -> ""

(* ================================================================== *)
(* 2. Typed OTLP decode (common/resource/logs/trace/metrics)          *)
(* ================================================================== *)

(* common.proto AnyValue oneof: string=1 bool=2 int=3
   double=4 array=5 kvlist=6 bytes=7. A oneof keeps the last
   member on the wire; an empty AnyValue is the absent value
   and decodes to None at the KeyValue level. Bool false and
   int 0 are explicit oneof members even though proto3 scalar
   defaults are omitted elsewhere: presence is the oneof tag,
   so a present field 2 with varint 0 is Av_bool false. The
   section 9 encoder omits those two spellings (pb_field_bool
   / pb_field_varint); the decoder accepts them, and the
   asymmetry is registered for the differential loop. *)
let rec decode_any_value payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields ->
      (* prost decodes each oneof member as it arrives: a
         known member with the wrong wire type, or a string
         member that is not valid UTF-8, fails the message
         even if a later member would replace it *)
      let wrong_wire field expected =
        Error
          (Decode_wrong_wire_type
             { field = field.field_number;
               expected;
               actual = wire_type_of_value field.field_value })
      in
      let member =
        List.fold_left
          (fun acc field ->
            match acc with
            | Some (Error _) -> acc
            | _ -> (
                match (field.field_number, field.field_value) with
                | 1, Wire_bytes value ->
                    if U.utf8_is_valid value then
                      Some (Ok (A.Av_string value))
                    else Some (Error (Decode_invalid_utf8 1))
                | 1, _ -> Some (wrong_wire field 2)
                | 2, Wire_varint value ->
                    Some (Ok (A.Av_bool (varint_as_bool value)))
                | 2, _ -> Some (wrong_wire field 0)
                | 3, Wire_varint value -> Some (Ok (A.Av_int value))
                | 3, _ -> Some (wrong_wire field 0)
                | 4, Wire_fixed64 bits ->
                    Some (Ok (A.Av_double (fixed64_as_double bits)))
                | 4, _ -> Some (wrong_wire field 1)
                | 5, Wire_bytes inner ->
                    Some (decode_array_value inner)
                | 5, _ -> Some (wrong_wire field 2)
                | 6, Wire_bytes inner ->
                    Some (decode_kvlist_value inner)
                | 6, _ -> Some (wrong_wire field 2)
                | 7, Wire_bytes value -> Some (Ok (A.Av_bytes value))
                | 7, _ -> Some (wrong_wire field 2)
                | _ -> acc))
          None fields
      in
      (match member with
       | Some result -> result
       | None -> Ok (A.Av_string ""))

and decode_array_value payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields ->
      let rec collect acc = function
        | [] -> Ok (A.Av_array (List.rev acc))
        | item :: rest -> (
            match decode_any_value item with
            | Ok value -> collect (value :: acc) rest
            | Error _ as error -> error)
      in
      collect [] (all_bytes 1 fields)

and decode_kvlist_value payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields ->
      let rec collect acc = function
        | [] -> Ok (A.Av_kvlist (List.rev acc))
        | item :: rest -> (
            match decode_key_value item with
            | Ok pair -> collect (pair :: acc) rest
            | Error _ as error -> error)
      in
      collect [] (all_bytes 1 fields)

and decode_key_value payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields ->
      let wrong_wire =
        List.find_map
          (fun field ->
            if
              (field.field_number = 1 || field.field_number = 2)
              && wire_type_of_value field.field_value <> 2
            then
              Some
                (Decode_wrong_wire_type
                   { field = field.field_number;
                     expected = 2;
                     actual = wire_type_of_value field.field_value })
            else None)
          fields
      in
      (match wrong_wire with
       | Some error -> Error error
       | None ->
           let key = string_or_empty (last_bytes 1 fields) in
           if not (U.utf8_is_valid key) then
             Error (Decode_invalid_utf8 1)
           else
             (match last_bytes 2 fields with
              | None -> Ok (key, A.Av_string "")
              | Some inner -> (
                  match decode_any_value inner with
                  | Ok value -> Ok (key, value)
                  | Error _ as error -> error)))

let decode_attributes number fields =
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | item :: rest -> (
        match decode_key_value item with
        | Ok pair -> collect (pair :: acc) rest
        | Error _ as error -> error)
  in
  collect [] (all_bytes number fields)

(* resource.proto Resource attributes=1
   dropped_attributes_count=2; InstrumentationScope name=1
   version=2 attributes=3 dropped_attributes_count=4. *)
type decoded_resource = {
  resource_attributes : (string * A.any_value) list;
  resource_dropped : int;
}

let decode_resource payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields -> (
      match decode_attributes 1 fields with
      | Error _ as error -> error
      | Ok attributes ->
          Ok
            { resource_attributes = attributes;
              resource_dropped = int_or_zero (last_varint 2 fields) })

type decoded_scope = {
  scope_name : string;
  scope_version : string;
  scope_attributes : (string * A.any_value) list;
  scope_dropped : int;
}

let decode_scope payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields -> (
      match decode_attributes 3 fields with
      | Error _ as error -> error
      | Ok attributes ->
          Ok
            { scope_name = string_or_empty (last_bytes 1 fields);
              scope_version = string_or_empty (last_bytes 2 fields);
              scope_attributes = attributes;
              scope_dropped = int_or_zero (last_varint 4 fields) })

(* logs.proto LogRecord (field table in section 9). Severity
   numbers outside 1..24 are kept verbatim; the SDK maps its
   own levels into the band bases and never emits 0 with a
   severity_text, but a collector may. *)
let decode_log_record payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields -> (
      match decode_attributes 6 fields with
      | Error _ as error -> error
      | Ok attributes ->
          let body =
            match last_bytes 5 fields with
            | None -> Ok None
            | Some inner -> (
                match decode_any_value inner with
                | Ok value -> Ok (Some value)
                | Error _ as error -> error)
          in
          (match body with
           | Error _ as error -> error
           | Ok body ->
               Ok
                 { A.time_unix_nano =
                     int64_or_zero (last_varint 1 fields);
                   A.severity_number =
                     int_or_zero (last_varint 2 fields);
                   A.severity_text =
                     string_or_empty (last_bytes 3 fields);
                   A.body;
                   A.attributes;
                   A.dropped_attributes_count =
                     int_or_zero (last_varint 7 fields);
                   A.flags = int_or_zero (last_varint 8 fields);
                   A.trace_id = string_or_empty (last_bytes 9 fields);
                   A.span_id = string_or_empty (last_bytes 10 fields);
                   A.observed_time_unix_nano =
                     int64_or_zero (last_varint 11 fields) }))

let severity_text_of_number number =
  if number >= 1 && number <= 4 then "TRACE"
  else if number >= 5 && number <= 8 then "DEBUG"
  else if number >= 9 && number <= 12 then "INFO"
  else if number >= 13 && number <= 16 then "WARN"
  else if number >= 17 && number <= 20 then "ERROR"
  else if number >= 21 && number <= 24 then "FATAL"
  else ""

(* trace.proto Span (field table in section 9). Events and
   links keep wire order; status is present-but-empty when
   the field is on the wire with no message/code. *)
let decode_span payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields -> (
      match decode_attributes 9 fields with
      | Error _ as error -> error
      | Ok attributes ->
          let decode_event item =
            match decode_fields item with
            | Error _ as error -> error
            | Ok event_fields -> (
                match decode_attributes 3 event_fields with
                | Error _ as error -> error
                | Ok event_attributes ->
                    Ok
                      ( int64_or_zero (last_varint 1 event_fields),
                        string_or_empty (last_bytes 2 event_fields),
                        event_attributes,
                        int_or_zero (last_varint 4 event_fields) ))
          in
          let decode_link item =
            match decode_fields item with
            | Error _ as error -> error
            | Ok link_fields -> (
                match decode_attributes 4 link_fields with
                | Error _ as error -> error
                | Ok link_attributes ->
                    Ok
                      ( string_or_empty (last_bytes 1 link_fields),
                        string_or_empty (last_bytes 2 link_fields),
                        string_or_empty (last_bytes 3 link_fields),
                        link_attributes,
                        int_or_zero (last_varint 5 link_fields),
                        int_or_zero (last_varint 6 link_fields) ))
          in
          let rec collect decode acc = function
            | [] -> Ok (List.rev acc)
            | item :: rest -> (
                match decode item with
                | Ok value -> collect decode (value :: acc) rest
                | Error _ as error -> error)
          in
          (match
             ( collect decode_event [] (all_bytes 11 fields),
               collect decode_link [] (all_bytes 13 fields) )
           with
           | Ok events, Ok links ->
               let status =
                 match last_bytes 15 fields with
                 | None -> None
                 | Some inner -> (
                     match decode_fields inner with
                     | Ok status_fields ->
                         Some
                           ( string_or_empty
                               (last_bytes 2 status_fields),
                             int_or_zero (last_varint 3 status_fields)
                           )
                     | Error _ -> Some ("", 0))
               in
               Ok
                 { A.trace_id = string_or_empty (last_bytes 1 fields);
                   A.span_id = string_or_empty (last_bytes 2 fields);
                   A.trace_state =
                     string_or_empty (last_bytes 3 fields);
                   A.parent_span_id =
                     string_or_empty (last_bytes 4 fields);
                   A.name = string_or_empty (last_bytes 5 fields);
                   A.kind = int_or_zero (last_varint 6 fields);
                   A.start_time_unix_nano =
                     int64_or_zero (last_varint 7 fields);
                   A.end_time_unix_nano =
                     int64_or_zero (last_varint 8 fields);
                   A.attributes;
                   A.dropped_attributes_count =
                     int_or_zero (last_varint 10 fields);
                   A.events;
                   A.dropped_events_count =
                     int_or_zero (last_varint 12 fields);
                   A.links;
                   A.dropped_links_count =
                     int_or_zero (last_varint 14 fields);
                   A.status;
                   A.flags = int_or_zero (last_varint 16 fields) }
           | Error _ as error, _ -> error
           | _, (Error _ as error) -> error))

(* metrics.proto bodies section 9 did not carry. Exemplar
   filtered_attributes=7 time_unix_nano=2 as_double=3
   span_id=4 trace_id=5 as_int=6; ExponentialHistogram
   data_points=1 aggregation_temporality=2, its data point
   attributes=1 start=2 time=3 count=4 sum=5 scale=6
   zero_count=7 positive=8 negative=9 flags=10 exemplars=11
   min=12 max=13 zero_threshold=14, Buckets offset=1
   bucket_counts=2 (packed); Summary data_points=1, its data
   point attributes=1 start=2 time=3 count=4 sum=5
   quantile_values=6 flags=7, ValueAtQuantile quantile=1
   value=2. *)
type exemplar = {
  exemplar_time_unix_nano : int64;
  exemplar_value : [ `Double of float | `Int of int64 ];
  exemplar_span_id : string;
  exemplar_trace_id : string;
  exemplar_filtered_attributes : (string * A.any_value) list;
}

let pb_exemplar exemplar =
  A.pb_field_varint 2 exemplar.exemplar_time_unix_nano
  ^ (match exemplar.exemplar_value with
     | `Double value ->
         A.pb_field_fixed64 3 (Int64.bits_of_float value)
     | `Int value -> A.pb_field_varint 6 value)
  ^ A.pb_field_len 4 exemplar.exemplar_span_id
  ^ A.pb_field_len 5 exemplar.exemplar_trace_id
  ^ String.concat ""
      (List.map
         (fun pair -> A.pb_field_msg 7 (A.pb_key_value pair))
         exemplar.exemplar_filtered_attributes)

let decode_exemplar payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields -> (
      match decode_attributes 7 fields with
      | Error _ as error -> error
      | Ok filtered ->
          let value =
            match
              List.fold_left
                (fun acc field ->
                  match (field.field_number, field.field_value) with
                  | 3, Wire_fixed64 bits ->
                      Some (`Double (fixed64_as_double bits))
                  | 6, Wire_varint number -> Some (`Int number)
                  | _ -> acc)
                None fields
            with
            | Some value -> value
            | None -> `Int 0L
          in
          Ok
            { exemplar_time_unix_nano =
                int64_or_zero (last_varint 2 fields);
              exemplar_value = value;
              exemplar_span_id = string_or_empty (last_bytes 4 fields);
              exemplar_trace_id =
                string_or_empty (last_bytes 5 fields);
              exemplar_filtered_attributes = filtered })

type exponential_buckets = {
  buckets_offset : int;
  buckets_counts : int64 list;
}

let pb_exponential_buckets buckets =
  A.pb_field_varint 1
    (Int64.of_int buckets.buckets_offset)
  ^ A.pb_packed_varints 2 buckets.buckets_counts

let decode_exponential_buckets payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields ->
      Ok
        { buckets_offset = int_or_zero (last_varint 1 fields);
          buckets_counts = repeated_varints 2 fields }

type exponential_histogram_point = {
  exp_attributes : (string * A.any_value) list;
  exp_start_time_unix_nano : int64;
  exp_time_unix_nano : int64;
  exp_count : int64;
  exp_sum : float option;
  exp_scale : int;
  exp_zero_count : int64;
  exp_positive : exponential_buckets option;
  exp_negative : exponential_buckets option;
  exp_flags : int;
  exp_min : float option;
  exp_max : float option;
  exp_zero_threshold : float;
}

let pb_exponential_histogram_point point =
  String.concat ""
    (List.map
       (fun pair -> A.pb_field_msg 1 (A.pb_key_value pair))
       point.exp_attributes)
  ^ A.pb_field_varint 2 point.exp_start_time_unix_nano
  ^ A.pb_field_varint 3 point.exp_time_unix_nano
  ^ A.pb_field_varint 4 point.exp_count
  ^ (match point.exp_sum with
     | Some value -> A.pb_field_double 5 value
     | None -> "")
  ^ A.pb_field_varint 6 (Int64.of_int point.exp_scale)
  ^ A.pb_field_varint 7 point.exp_zero_count
  ^ (match point.exp_positive with
     | Some buckets ->
         A.pb_field_msg 8 (pb_exponential_buckets buckets)
     | None -> "")
  ^ (match point.exp_negative with
     | Some buckets ->
         A.pb_field_msg 9 (pb_exponential_buckets buckets)
     | None -> "")
  ^ A.pb_field_varint 10 (Int64.of_int point.exp_flags)
  ^ (match point.exp_min with
     | Some value -> A.pb_field_double 12 value
     | None -> "")
  ^ (match point.exp_max with
     | Some value -> A.pb_field_double 13 value
     | None -> "")
  ^ A.pb_field_double 14 point.exp_zero_threshold

let pb_exponential_histogram ~temporality points =
  A.pb_field_msg 10
    (String.concat ""
       (List.map
          (fun point ->
            A.pb_field_msg 1 (pb_exponential_histogram_point point))
          points)
     ^ A.pb_field_varint 2 (Int64.of_int temporality))

type summary_point = {
  summary_attributes : (string * A.any_value) list;
  summary_start_time_unix_nano : int64;
  summary_time_unix_nano : int64;
  summary_count : int64;
  summary_sum : float;
  summary_quantiles : (float * float) list;
  summary_flags : int;
}

let pb_summary_point point =
  String.concat ""
    (List.map
       (fun pair -> A.pb_field_msg 1 (A.pb_key_value pair))
       point.summary_attributes)
  ^ A.pb_field_varint 2 point.summary_start_time_unix_nano
  ^ A.pb_field_varint 3 point.summary_time_unix_nano
  ^ A.pb_field_varint 4 point.summary_count
  ^ A.pb_field_double 5 point.summary_sum
  ^ String.concat ""
      (List.map
         (fun (quantile, value) ->
           A.pb_field_msg 6
             (A.pb_field_double 1 quantile
              ^ A.pb_field_double 2 value))
         point.summary_quantiles)
  ^ A.pb_field_varint 7 (Int64.of_int point.summary_flags)

let pb_summary points =
  A.pb_field_msg 11
    (String.concat ""
       (List.map
          (fun point -> A.pb_field_msg 1 (pb_summary_point point))
          points))

(* NumberDataPoint decode (encode in section 9): the value
   oneof keeps the last of as_double=4 / as_int=6; exemplars
   ride field 5. *)
let decode_number_data_point payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields -> (
      match decode_attributes 7 fields with
      | Error _ as error -> error
      | Ok attributes ->
          let value =
            match
              List.fold_left
                (fun acc field ->
                  match (field.field_number, field.field_value) with
                  | 4, Wire_fixed64 bits ->
                      Some (`Double (fixed64_as_double bits))
                  | 6, Wire_varint number -> Some (`Int number)
                  | _ -> acc)
                None fields
            with
            | Some value -> value
            | None -> `Int 0L
          in
          Ok
            { A.start_time_unix_nano =
                int64_or_zero (last_varint 2 fields);
              A.time_unix_nano = int64_or_zero (last_varint 3 fields);
              A.value;
              A.attributes;
              A.flags = int_or_zero (last_varint 8 fields) })

(* Export request envelopes decode: resource_logs=1 /
   resource_spans=1 / resource_metrics=1, each holding
   resource=1 scope_*=2 schema_url=3. The SDK emits exactly
   one resource entry per export; the decoder keeps all. *)
type export_envelope = {
  envelope_resource : decoded_resource option;
  envelope_scope : decoded_scope option;
  envelope_schema_url : string;
  envelope_items : string list;
}

let decode_export_envelope payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields ->
      let entries = all_bytes 1 fields in
      let decode_entry entry =
        match decode_fields entry with
        | Error _ as error -> error
        | Ok entry_fields ->
            let resource =
              match last_bytes 1 entry_fields with
              | None -> Ok None
              | Some inner -> (
                  match decode_resource inner with
                  | Ok value -> Ok (Some value)
                  | Error _ as error -> error)
            in
            let scope_entry =
              match last_bytes 2 entry_fields with
              | None -> Ok (None, [], "")
              | Some inner -> (
                  match decode_fields inner with
                  | Error _ as error -> error
                  | Ok scope_fields ->
                      let scope =
                        match last_bytes 1 scope_fields with
                        | None -> Ok None
                        | Some scope_payload -> (
                            match decode_scope scope_payload with
                            | Ok value -> Ok (Some value)
                            | Error _ as error -> error)
                      in
                      (match scope with
                       | Error _ as error -> error
                       | Ok scope ->
                           Ok
                             ( scope,
                               all_bytes 2 scope_fields,
                               string_or_empty
                                 (last_bytes 3 scope_fields) )))
            in
            (match (resource, scope_entry) with
             | Ok resource, Ok (scope, items, _scope_schema) ->
                 Ok
                   { envelope_resource = resource;
                     envelope_scope = scope;
                     envelope_schema_url =
                       string_or_empty (last_bytes 3 entry_fields);
                     envelope_items = items }
             | Error _ as error, _ -> error
             | _, (Error _ as error) -> error)
      in
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | entry :: rest -> (
            match decode_entry entry with
            | Ok value -> collect (value :: acc) rest
            | Error _ as error -> error)
      in
      collect [] entries

(* ================================================================== *)
(* 3. Proto3 JSON mapping (Protocol::HttpJson)                        *)
(* ================================================================== *)

(* The JSON spelling the SDK emits for HttpJson: camelCase
   field names, int64/uint64/fixed64 as decimal strings,
   bytes as standard-alphabet base64, enums as their names
   where the proto defines them (severity/kind/status/
   temporality keep numeric spelling in OTLP JSON because the
   SDK serializes the generated structs), default scalars
   omitted, oneof members under their own names. Parsers
   accept both camelCase and the original snake_case names
   and both string and numeric int64 spellings. *)
let base64_standard_encode payload =
  let encoded = U.base64url_encode payload in
  let translated =
    String.map
      (fun char ->
        if char = '-' then '+' else if char = '_' then '/' else char)
      encoded
  in
  (* proto3 JSON emits padded standard base64; the url
     encoder omits padding, so restore it here. *)
  match String.length translated mod 4 with
  | 2 -> translated ^ "=="
  | 3 -> translated ^ "="
  | _ -> translated

let base64_standard_decode text =
  let translated =
    String.map
      (fun char ->
        if char = '+' then '-' else if char = '/' then '_' else char)
      text
  in
  U.base64url_decode translated

let rec any_value_to_json = function
  | A.Av_string value -> J.obj [ ("stringValue", J.str value) ]
  | A.Av_bool value -> J.obj [ ("boolValue", J.bool value) ]
  | A.Av_int value ->
      J.obj [ ("intValue", J.str (Int64.to_string value)) ]
  | A.Av_double value -> J.obj [ ("doubleValue", J.float value) ]
  | A.Av_array values ->
      J.obj
        [ ( "arrayValue",
            J.obj
              [ ("values", J.arr (List.map any_value_to_json values)) ]
          ) ]
  | A.Av_kvlist pairs ->
      J.obj
        [ ( "kvlistValue",
            J.obj
              [ ("values", J.arr (List.map key_value_to_json pairs)) ]
          ) ]
  | A.Av_bytes value ->
      J.obj [ ("bytesValue", J.str (base64_standard_encode value)) ]

and key_value_to_json (key, value) =
  J.obj [ ("key", J.str key); ("value", any_value_to_json value) ]

let attributes_to_json attributes =
  J.arr (List.map key_value_to_json attributes)

let resource_to_json resource dropped =
  let fields =
    (if resource = [] then []
     else [ ("attributes", attributes_to_json resource) ])
    @ (if dropped = 0 then []
       else [ ("droppedAttributesCount", J.int dropped) ])
  in
  J.obj fields

let scope_to_json ~name ~version ~attributes ~dropped =
  let fields =
    (if name = "" then [] else [ ("name", J.str name) ])
    @ (if version = "" then [] else [ ("version", J.str version) ])
    @ (if attributes = [] then []
       else [ ("attributes", attributes_to_json attributes) ])
    @ (if dropped = 0 then []
       else [ ("droppedAttributesCount", J.int dropped) ])
  in
  J.obj fields

let int64_json_field name value =
  if value = 0L then []
  else [ (name, J.str (Int64.to_string value)) ]

let int_json_field name value =
  if value = 0 then [] else [ (name, J.int value) ]

let string_json_field name value =
  if value = "" then [] else [ (name, J.str value) ]

let log_record_to_json (record : A.log_record) =
  J.obj
    (int64_json_field "timeUnixNano" record.A.time_unix_nano
     @ int_json_field "severityNumber" record.A.severity_number
     @ string_json_field "severityText" record.A.severity_text
     @ (match record.A.body with
        | None -> []
        | Some body -> [ ("body", any_value_to_json body) ])
     @ (if record.A.attributes = [] then []
        else [ ("attributes", attributes_to_json record.A.attributes) ])
     @ int_json_field "droppedAttributesCount"
         record.A.dropped_attributes_count
     @ int_json_field "flags" record.A.flags
     @ (if record.A.trace_id = "" then []
        else
          [ ("traceId", J.str (base64_standard_encode record.A.trace_id)) ])
     @ (if record.A.span_id = "" then []
        else
          [ ("spanId", J.str (base64_standard_encode record.A.span_id)) ])
     @ int64_json_field "observedTimeUnixNano"
         record.A.observed_time_unix_nano)

let span_to_json (span : A.span) =
  let event_to_json (time, name, attributes, dropped) =
    J.obj
      (int64_json_field "timeUnixNano" time
       @ string_json_field "name" name
       @ (if attributes = [] then []
          else [ ("attributes", attributes_to_json attributes) ])
       @ int_json_field "droppedAttributesCount" dropped)
  in
  let link_to_json (trace_id, span_id, state, attributes, dropped, flags)
      =
    J.obj
      ((if trace_id = "" then []
        else [ ("traceId", J.str (base64_standard_encode trace_id)) ])
       @ (if span_id = "" then []
          else [ ("spanId", J.str (base64_standard_encode span_id)) ])
       @ string_json_field "traceState" state
       @ (if attributes = [] then []
          else [ ("attributes", attributes_to_json attributes) ])
       @ int_json_field "droppedAttributesCount" dropped
       @ int_json_field "flags" flags)
  in
  J.obj
    ((if span.A.trace_id = "" then []
      else
        [ ("traceId", J.str (base64_standard_encode span.A.trace_id)) ])
     @ (if span.A.span_id = "" then []
        else [ ("spanId", J.str (base64_standard_encode span.A.span_id)) ])
     @ string_json_field "traceState" span.A.trace_state
     @ (if span.A.parent_span_id = "" then []
        else
          [ ( "parentSpanId",
              J.str (base64_standard_encode span.A.parent_span_id) ) ])
     @ string_json_field "name" span.A.name
     @ int_json_field "kind" span.A.kind
     @ int64_json_field "startTimeUnixNano" span.A.start_time_unix_nano
     @ int64_json_field "endTimeUnixNano" span.A.end_time_unix_nano
     @ (if span.A.attributes = [] then []
        else [ ("attributes", attributes_to_json span.A.attributes) ])
     @ int_json_field "droppedAttributesCount"
         span.A.dropped_attributes_count
     @ (if span.A.events = [] then []
        else [ ("events", J.arr (List.map event_to_json span.A.events)) ])
     @ int_json_field "droppedEventsCount" span.A.dropped_events_count
     @ (if span.A.links = [] then []
        else [ ("links", J.arr (List.map link_to_json span.A.links)) ])
     @ int_json_field "droppedLinksCount" span.A.dropped_links_count
     @ (match span.A.status with
        | None -> []
        | Some (message, code) ->
            [ ( "status",
                J.obj
                  (string_json_field "message" message
                   @ int_json_field "code" code) ) ])
     @ int_json_field "flags" span.A.flags)

let number_data_point_to_json (point : A.number_data_point) =
  J.obj
    (int64_json_field "startTimeUnixNano" point.A.start_time_unix_nano
     @ int64_json_field "timeUnixNano" point.A.time_unix_nano
     @ (match point.A.value with
        | `Double value -> [ ("asDouble", J.float value) ]
        | `Int value -> [ ("asInt", J.str (Int64.to_string value)) ])
     @ (if point.A.attributes = [] then []
        else [ ("attributes", attributes_to_json point.A.attributes) ])
     @ int_json_field "flags" point.A.flags)

(* Export envelopes in JSON: resourceLogs / resourceSpans /
   resourceMetrics, each entry resource + scopeLogs /
   scopeSpans / scopeMetrics. *)
let export_json ~signal ~resource ~scope ~items =
  let resource_key, scope_key, item_key =
    match signal with
    | `Logs -> ("resourceLogs", "scopeLogs", "logRecords")
    | `Traces -> ("resourceSpans", "scopeSpans", "spans")
    | `Metrics -> ("resourceMetrics", "scopeMetrics", "metrics")
  in
  J.obj
    [ ( resource_key,
        J.arr
          [ J.obj
              [ ("resource", resource);
                ( scope_key,
                  J.arr
                    [ J.obj
                        [ ("scope", scope);
                          (item_key, J.arr items) ] ] ) ] ] ) ]

(* JSON parse half: tolerant reader for collector responses
   and for the differential loop's golden JSON. *)
let json_int64 json =
  match json with
  | Some (J.Str text) -> Int64.of_string_opt text
  | Some (J.Num text) -> Int64.of_string_opt text
  | _ -> None

let json_field_int64 names json =
  List.fold_left
    (fun acc name ->
      match acc with
      | Some _ -> acc
      | None -> json_int64 (J.get name json))
    None names

let rec any_value_of_json json =
  match J.get_string "stringValue" json with
  | Some value -> Some (A.Av_string value)
  | None -> (
      match J.get_bool "boolValue" json with
      | Some value -> Some (A.Av_bool value)
      | None -> (
          match json_field_int64 [ "intValue" ] json with
          | Some value -> Some (A.Av_int value)
          | None -> (
              match J.get "doubleValue" json with
              | Some (J.Num text) ->
                  Option.map
                    (fun value -> A.Av_double value)
                    (float_of_string_opt text)
              | Some (J.Str "Infinity") ->
                  Some (A.Av_double Float.infinity)
              | Some (J.Str "-Infinity") ->
                  Some (A.Av_double Float.neg_infinity)
              | Some (J.Str "NaN") -> Some (A.Av_double Float.nan)
              | _ -> (
                  match J.get "arrayValue" json with
                  | Some array ->
                      let values =
                        match J.get_list "values" array with
                        | Some items ->
                            List.filter_map any_value_of_json items
                        | None -> []
                      in
                      Some (A.Av_array values)
                  | None -> (
                      match J.get "kvlistValue" json with
                      | Some kvlist ->
                          let pairs =
                            match J.get_list "values" kvlist with
                            | Some items ->
                                List.filter_map key_value_of_json items
                            | None -> []
                          in
                          Some (A.Av_kvlist pairs)
                      | None -> (
                          match J.get_string "bytesValue" json with
                          | Some text -> (
                              match base64_standard_decode text with
                              | Ok bytes -> Some (A.Av_bytes bytes)
                              | Error _ -> None)
                          | None -> None))))))

and key_value_of_json json =
  match J.get_string "key" json with
  | None -> None
  | Some key ->
      let value =
        match J.get "value" json with
        | Some inner -> (
            match any_value_of_json inner with
            | Some value -> value
            | None -> A.Av_string "")
        | None -> A.Av_string ""
      in
      Some (key, value)

(* Proto3 JSON enum spellings: the SDK serializes the
   generated structs, so severity/kind/status/temporality
   emit numeric; parsers accept both the numeric spelling
   and the proto enum name (proto3 JSON mapping). Tables
   are the OTLP proto definitions verbatim. *)
let severity_number_names =
  [ (0, "SEVERITY_NUMBER_UNSPECIFIED"); (1, "SEVERITY_NUMBER_TRACE");
    (2, "SEVERITY_NUMBER_TRACE2"); (3, "SEVERITY_NUMBER_TRACE3");
    (4, "SEVERITY_NUMBER_TRACE4"); (5, "SEVERITY_NUMBER_DEBUG");
    (6, "SEVERITY_NUMBER_DEBUG2"); (7, "SEVERITY_NUMBER_DEBUG3");
    (8, "SEVERITY_NUMBER_DEBUG4"); (9, "SEVERITY_NUMBER_INFO");
    (10, "SEVERITY_NUMBER_INFO2"); (11, "SEVERITY_NUMBER_INFO3");
    (12, "SEVERITY_NUMBER_INFO4"); (13, "SEVERITY_NUMBER_WARN");
    (14, "SEVERITY_NUMBER_WARN2"); (15, "SEVERITY_NUMBER_WARN3");
    (16, "SEVERITY_NUMBER_WARN4"); (17, "SEVERITY_NUMBER_ERROR");
    (18, "SEVERITY_NUMBER_ERROR2"); (19, "SEVERITY_NUMBER_ERROR3");
    (20, "SEVERITY_NUMBER_ERROR4"); (21, "SEVERITY_NUMBER_FATAL");
    (22, "SEVERITY_NUMBER_FATAL2"); (23, "SEVERITY_NUMBER_FATAL3");
    (24, "SEVERITY_NUMBER_FATAL4") ]

let span_kind_names =
  [ (0, "SPAN_KIND_UNSPECIFIED"); (1, "SPAN_KIND_INTERNAL");
    (2, "SPAN_KIND_SERVER"); (3, "SPAN_KIND_CLIENT");
    (4, "SPAN_KIND_PRODUCER"); (5, "SPAN_KIND_CONSUMER") ]

let status_code_names =
  [ (0, "STATUS_CODE_UNSET"); (1, "STATUS_CODE_OK");
    (2, "STATUS_CODE_ERROR") ]

let aggregation_temporality_names =
  [ (0, "AGGREGATION_TEMPORALITY_UNSPECIFIED");
    (1, "AGGREGATION_TEMPORALITY_DELTA");
    (2, "AGGREGATION_TEMPORALITY_CUMULATIVE") ]

let enum_name_of_value table value = List.assoc_opt value table

let enum_value_of_name table name =
  List.find_map
    (fun (value, candidate) ->
      if candidate = name then Some value else None)
    table

(* Accept numeric or name spelling; unknown names and
   non-integer numbers are rejected (None), matching the
   proto3 JSON parser's unknown-enum handling for known
   fields. *)
let enum_of_json table = function
  | Some (J.Num text) -> int_of_string_opt text
  | Some (J.Str name) -> enum_value_of_name table name
  | _ -> None

let attributes_of_json json =
  match json with
  | Some (J.Arr items) -> List.filter_map key_value_of_json items
  | _ -> []

(* ================================================================== *)
(* 4. gRPC framing, trailers, partial success                         *)
(* ================================================================== *)

(* tonic length-prefixed message: 1 compressed flag byte +
   4-byte big-endian length + payload. The flag is 0 or 1;
   anything else is a protocol error. Compression itself
   (gzip) stays in the engine/helper boundary; the codec
   carries the flag and refuses to silently treat a
   compressed payload as plain. *)
let grpc_frame ~compressed payload =
  let length = String.length payload in
  let header =
    String.init 5 (fun index ->
        if index = 0 then Char.chr (if compressed then 1 else 0)
        else
          Char.chr ((length lsr (8 * (4 - index))) land 0xff))
  in
  header ^ payload

type grpc_frame_result =
  | Grpc_frame of { compressed : bool; payload : string; rest : string }
  | Grpc_frame_incomplete
  | Grpc_frame_invalid of string

let grpc_decode_frame buffer =
  if String.length buffer < 5 then Grpc_frame_incomplete
  else
    let flag = Char.code buffer.[0] in
    if flag > 1 then
      Grpc_frame_invalid "invalid gRPC compressed flag"
    else
      let length =
        (Char.code buffer.[1] lsl 24)
        lor (Char.code buffer.[2] lsl 16)
        lor (Char.code buffer.[3] lsl 8)
        lor Char.code buffer.[4]
      in
      if String.length buffer < 5 + length then Grpc_frame_incomplete
      else
        Grpc_frame
          { compressed = flag = 1;
            payload = String.sub buffer 5 length;
            rest =
              String.sub buffer (5 + length)
                (String.length buffer - 5 - length) }

(* grpc-status codes the exporter distinguishes: OK=0,
   CANCELLED=1, UNKNOWN=2, INVALID_ARGUMENT=3,
   DEADLINE_EXCEEDED=4, NOT_FOUND=5, ALREADY_EXISTS=6,
   PERMISSION_DENIED=7, RESOURCE_EXHAUSTED=8,
   FAILED_PRECONDITION=9, ABORTED=10, OUT_OF_RANGE=11,
   UNIMPLEMENTED=12, INTERNAL=13, UNAVAILABLE=14, DATA_LOSS=15,
   UNAUTHENTICATED=16. Retryable per the OTLP specification:
   CANCELLED, DEADLINE_EXCEEDED, ABORTED, OUT_OF_RANGE,
   UNAVAILABLE, DATA_LOSS. *)
let grpc_status_name = function
  | 0 -> "OK"
  | 1 -> "CANCELLED"
  | 2 -> "UNKNOWN"
  | 3 -> "INVALID_ARGUMENT"
  | 4 -> "DEADLINE_EXCEEDED"
  | 5 -> "NOT_FOUND"
  | 6 -> "ALREADY_EXISTS"
  | 7 -> "PERMISSION_DENIED"
  | 8 -> "RESOURCE_EXHAUSTED"
  | 9 -> "FAILED_PRECONDITION"
  | 10 -> "ABORTED"
  | 11 -> "OUT_OF_RANGE"
  | 12 -> "UNIMPLEMENTED"
  | 13 -> "INTERNAL"
  | 14 -> "UNAVAILABLE"
  | 15 -> "DATA_LOSS"
  | 16 -> "UNAUTHENTICATED"
  | _ -> "UNKNOWN"

let grpc_status_retryable code =
  List.mem code [ 1; 4; 10; 11; 14; 15 ]

(* grpc-message is percent-encoded UTF-8: bytes outside
   0x20..0x7E and '%' itself travel as %XX. *)
let grpc_message_decode text =
  let buffer = Buffer.create (String.length text) in
  let rec go index =
    if index < String.length text then
      if
        text.[index] = '%' && index + 2 < String.length text
      then
        match
          int_of_string_opt
            ("0x" ^ String.sub text (index + 1) 2)
        with
        | Some byte ->
            Buffer.add_char buffer (Char.chr byte);
            go (index + 3)
        | None ->
            Buffer.add_char buffer text.[index];
            go (index + 1)
      else (
        Buffer.add_char buffer text.[index];
        go (index + 1))
  in
  go 0;
  Buffer.contents buffer

let grpc_message_encode text =
  let buffer = Buffer.create (String.length text) in
  String.iter
    (fun char ->
      let code = Char.code char in
      if code >= 0x20 && code <= 0x7e && char <> '%' then
        Buffer.add_char buffer char
      else Buffer.add_string buffer (Printf.sprintf "%%%02X" code))
    text;
  Buffer.contents buffer

(* Partial success: Export*ServiceResponse partial_success=1
   holding rejected_log_records / rejected_spans /
   rejected_data_points=1 (int64) and error_message=2. A
   rejected count with no message, and a message with zero
   rejected, are both legal and mean different things to the
   SDK logger. *)
type partial_success = {
  rejected : int64;
  error_message : string;
}

let decode_partial_success payload =
  match decode_fields payload with
  | Error _ as error -> error
  | Ok fields -> (
      match last_bytes 1 fields with
      | None -> Ok None
      | Some inner -> (
          match decode_fields inner with
          | Error _ as error -> error
          | Ok inner_fields ->
              Ok
                (Some
                   { rejected =
                       int64_or_zero (last_varint 1 inner_fields);
                     error_message =
                       string_or_empty (last_bytes 2 inner_fields) })))

let partial_success_is_full_acceptance = function
  | None -> true
  | Some partial -> partial.rejected = 0L && partial.error_message = ""

(* ================================================================== *)
(* 5. HTTP signal surface around the payload                          *)
(* ================================================================== *)

(* Default OTLP/HTTP paths appended to a base endpoint that
   has no signal path of its own; a per-signal endpoint
   variable replaces the whole URL and no path is appended. *)
let otlp_http_signal_path = function
  | `Logs -> "/v1/logs"
  | `Traces -> "/v1/traces"
  | `Metrics -> "/v1/metrics"

let otlp_endpoint_join ~base ~signal ~per_signal =
  if per_signal then base
  else
    let trimmed =
      if
        String.length base > 0
        && base.[String.length base - 1] = '/'
      then String.sub base 0 (String.length base - 1)
      else base
    in
    trimmed ^ otlp_http_signal_path signal

(* Retryable HTTP statuses per the OTLP specification:
   429, 502, 503, 504. Retry-After (seconds or HTTP-date)
   overrides the backoff when present; the SDK caps total
   retry elapsed time at the exporter timeout. *)
let otlp_http_retryable_status status =
  List.mem status [ 429; 502; 503; 504 ]

let otlp_retry_after_seconds header =
  match header with
  | None -> None
  | Some text -> (
      match int_of_string_opt (String.trim text) with
      | Some seconds when seconds >= 0 -> Some seconds
      | _ -> None)

let otlp_export_outcome ~status ~partial =
  if status >= 200 && status < 300 then
    if partial_success_is_full_acceptance partial then `Accepted
    else `Partially_rejected
  else if otlp_http_retryable_status status then `Retryable
  else `Rejected

(* Precision checks, registered not executed this round. *)
let otlp_wire_codec_checks =
  [ ( "varint round trip",
      match decode_varint (A.pb_bytes_of_ints (A.pb_varint 300L)) 0 with
      | Ok (300L, 2) -> true
      | _ -> false );
    ( "overlong varint accepted",
      match decode_varint "\x80\x00" 0 with
      | Ok (0L, 2) -> true
      | _ -> false );
    ( "invalid wire type rejected",
      decode_fields "\x0f" = Error (Decode_invalid_wire_type 7) );
    ( "field zero rejected",
      decode_fields "\x00" = Error (Decode_invalid_field_number 0) );
    ( "zigzag round trip",
      zigzag_decode (zigzag_encode (-42L)) = -42L );
    ( "any value bool false present",
      decode_any_value "\x10\x00" = Ok (A.Av_bool false) );
    ( "grpc frame round trip",
      match grpc_decode_frame (grpc_frame ~compressed:false "abc") with
      | Grpc_frame { compressed = false; payload = "abc"; rest = "" } ->
          true
      | _ -> false );
    ( "grpc message percent round trip",
      grpc_message_decode (grpc_message_encode "a%b\x01") = "a%b\x01" );
    ( "retryable statuses",
      otlp_http_retryable_status 503
      && not (otlp_http_retryable_status 400) );
    ( "endpoint join",
      otlp_endpoint_join ~base:"https://collector:4318/"
        ~signal:`Traces ~per_signal:false
      = "https://collector:4318/v1/traces" ) ]

let otlp_wire_codec_checks_pass =
  List.for_all snd otlp_wire_codec_checks
