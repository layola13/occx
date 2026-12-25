(* Provider cloud wire tcp tunnel semantics.
   Scope (COVERAGE.md remaining long tail, item by item):
   1. Cloud gRPC protobuf wire bodies (cloud-client/src/{wire,
      history_wire,turns_wire,item_wire,transcript_wire,
      activation_wire}.rs): prost encoding/decoding semantics
      (optional presence vs proto3 defaults, oneof last-wins,
      unknown-field preservation in raw envelopes, btree-map
      ordering, notification selection/merge two-pass rule),
      the full field-tag registry, and request builders /
      response field extraction executed over byte strings.
   2. TCP tunnel live body (tcp-tunnel/src/{lib,transport,ssh,
      tcp,websocket,http2}.rs): verified-gateway admission,
      QUIC head-start race, ConnectBlocked WebSocket retry,
      ALPN readiness, CONNECT rejection classification, token
      file / OAuth bearer gates, half-close relay state
      machines, safe error surface. Dialling itself stays an
      injected effect; decision order is upstream order.
   3. OTEL trace websocket bridge (otel-trace-websocket/src/
      lib.rs): listen-URL parse, dual bind order, Origin
      rejection, broadcast capacity/lag, frame caps, stream
      loop decisions, drop-aborts-without-drain.
   4. Attachment store + diagnostics (attachment-store/src/
      lib.rs, diagnostics/src/lib.rs): trait defaults, inline
      store, metadata serde shape + Debug redaction, gauge
      registry/snapshot ordering, Linux /proc/self/statm
      resident-memory body executed for real.
   5. Direct tool timing (direct-tool-timing/src/{lib,
      recorder,recorder/runtime}.rs): batch latest-finisher,
      duplicate call-id attribution invalidation, blocking
      precedence (user wait over auto review), identity-keyed
      guards, runtime gate dependency inheritance.
   6. bin/main root wiring semantics, provider side: adoption
      executor trace for the cloud_oauth/analytics_otel/analytics_events plans plus this
      round's surfaces, forbidden-shortcut registry; bin/main
      itself stays integrator-owned and untouched.
   7. Crate goldens registry measured at 52baeae.
   8. Precision corners, fifth table.
   Reuse (iron rule, copy-style): occx does not link
   ocaml_opencode_lib. Sending stays the sqrequest subprocess
   engine through Codex_transport / Codex_root_wiring /
   Codex_root_contract_bodies senders (ococ mechanism); JSON is Codex_json,
   protobuf primitives extend Codex_analytics_events_traces's pb_* core,
   live_interpreter-analytics_events precision surfaces are executed, not re-derived.
   Embedded upstream constants are copied 1:1 (public gateway
   origin, header names, endpoints); credential values live
   only in code where upstream embeds them and are never
   repeated in comments, logs or reports. Transcription only:
   no network, login or dialogue testing. *)
module Analytics_events = Codex_analytics_events_traces
module Statsig_boundary = Codex_statsig_native_boundary
module Analytics_otel = Codex_analytics_statsig_otel
module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter
module J = Codex_json

let starts_with = Analytics_events.starts_with
let contains_sub = Analytics_events.contains_sub
let lowercase = Analytics_events.lowercase
let trim = Analytics_events.trim

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let all_chars s f =
  let rec go i = i >= String.length s || (f s.[i] && go (i + 1)) in
  go 0

let is_digit c = c >= '0' && c <= '9'
let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_alnum c = is_alpha c || is_digit c

(* ================================================================== *)
(* 1. Cloud gRPC protobuf wire bodies (cloud-client *_wire.rs)        *)
(* ================================================================== *)

(* prost wire types. *)
let wire_varint = 0
let wire_64bit = 1
let wire_len = 2
let wire_start_group = 3
let wire_end_group = 4
let wire_32bit = 5

let wire_type_name = function
  | 0 -> "varint"
  | 1 -> "64-bit"
  | 2 -> "length-delimited"
  | 3 -> "start-group"
  | 4 -> "end-group"
  | 5 -> "32-bit"
  | _ -> "invalid"

type pb_decode_error =
  | Pb_truncated
  | Pb_varint_overflow
  | Pb_invalid_tag of int
  | Pb_invalid_wire_type of int
  | Pb_wrong_wire_type of { field : int; expected : int; actual : int }
  | Pb_invalid_utf8 of int
  | Pb_length_overflow

let pb_decode_error_to_string = function
  | Pb_truncated -> "buffer underflow"
  | Pb_varint_overflow -> "invalid varint"
  | Pb_invalid_tag tag -> Printf.sprintf "invalid tag value: %d" tag
  | Pb_invalid_wire_type wt -> Printf.sprintf "invalid wire type value: %d" wt
  | Pb_wrong_wire_type { field; expected; actual } ->
      Printf.sprintf "wrong wire type for field %d: expected %s, got %s" field
        (wire_type_name expected) (wire_type_name actual)
  | Pb_invalid_utf8 field ->
      Printf.sprintf "invalid string value: field %d is not valid UTF-8" field
  | Pb_length_overflow -> "message length overflow"

(* prost decode_varint: at most 10 bytes; the 10th byte may only
   contribute bit 63 (prost rejects values that overflow u64 via
   its byte-by-byte shift checks). Non-canonical encodings with
   leading zero groups are accepted. *)
let pb_decode_varint_at s pos =
  let n = String.length s in
  let rec go i shift acc =
    if pos + i >= n then Error Pb_truncated
    else
      let b = Char.code s.[pos + i] in
      if i = 9 then
        if b > 1 then Error Pb_varint_overflow
        else Ok (Int64.logor acc (Int64.shift_left (Int64.of_int b) shift), pos + 10)
      else
        let acc =
          Int64.logor acc
            (Int64.shift_left (Int64.of_int (b land 0x7f)) shift)
        in
        if b land 0x80 = 0 then Ok (acc, pos + i + 1)
        else go (i + 1) (shift + 7) acc
  in
  go 0 0 0L

(* prost decode_key: tag must be non-zero and fit u32 field
   numbering (field = key >> 3, wire = key & 7); wire types 6/7
   are invalid. *)
let pb_decode_key_at s pos =
  match pb_decode_varint_at s pos with
  | Error e -> Error e
  | Ok (key, next) ->
      if key = 0L || Int64.compare key 0xffff_ffffL > 0 then
        Error (Pb_invalid_tag (Int64.to_int key))
      else
        let k = Int64.to_int key in
        let field = k lsr 3 and wt = k land 7 in
        if field = 0 then Error (Pb_invalid_tag k)
        else if wt = 6 || wt = 7 then Error (Pb_invalid_wire_type wt)
        else Ok ((field, wt), next)

(* One decoded field with its raw slice preserved: raw envelopes
   (AttachResponse payloads, history rows, ThreadSnapshot) keep
   unknown protobuf fields byte-identical upstream. *)
type pb_field = {
  pf_tag : int;
  pf_wire : int;
  pf_varint : int64 option;
  pf_bytes : string option; (* length-delimited payload *)
  pf_fixed64 : string option;
  pf_fixed32 : string option;
  pf_raw : string; (* whole field incl. key, verbatim *)
  pf_offset : int;
}

let rec pb_skip_field_at s pos ~field ~wire =
  let n = String.length s in
  match wire with
  | 0 -> (
      match pb_decode_varint_at s pos with
      | Ok (_, next) -> Ok next
      | Error e -> Error e)
  | 1 -> if pos + 8 <= n then Ok (pos + 8) else Error Pb_truncated
  | 2 -> (
      match pb_decode_varint_at s pos with
      | Error e -> Error e
      | Ok (len, next) ->
          (* a length at or past 2^63 is negative as int64
             and must not wrap into a small accepted length *)
          if
            len < 0L
            || Int64.compare len (Int64.of_int (n - next)) > 0
          then Error Pb_truncated
          else Ok (next + Int64.to_int len))
  | 5 -> if pos + 4 <= n then Ok (pos + 4) else Error Pb_truncated
  | 3 ->
      (* Group: skip nested fields until the matching end-group
         tag for the same field number (prost skip_field). *)
      let rec go p depth =
        if p >= n then Error Pb_truncated
        else
          match pb_decode_key_at s p with
          | Error e -> Error e
          | Ok ((f, wt), next) ->
              if wt = wire_end_group then
                if f = field && depth = 0 then Ok next
                else if depth > 0 then go next (depth - 1)
                else Error (Pb_invalid_tag f)
              else if wt = wire_start_group then go next (depth + 1)
              else
                match pb_skip_field_at s next ~field:f ~wire:wt with
                | Ok after -> go after depth
                | Error e -> Error e
      in
      go pos 0
  | 4 -> Error (Pb_invalid_tag field)
  | wt -> Error (Pb_invalid_wire_type wt)

let pb_decode_fields s =
  let n = String.length s in
  let rec go pos acc =
    if pos >= n then Ok (List.rev acc)
    else
      match pb_decode_key_at s pos with
      | Error e -> Error e
      | Ok ((field, wire), after_key) -> (
          match pb_skip_field_at s after_key ~field ~wire with
          | Error e -> Error e
          | Ok after ->
              let varint =
                if wire = wire_varint then
                  match pb_decode_varint_at s after_key with
                  | Ok (v, _) -> Some v
                  | Error _ -> None
                else None
              in
              let bytes =
                if wire = wire_len then
                  match pb_decode_varint_at s after_key with
                  | Ok (len, start) ->
                      Some (String.sub s start (Int64.to_int len))
                  | Error _ -> None
                else None
              in
              let fixed64 =
                if wire = wire_64bit then Some (String.sub s after_key 8)
                else None
              in
              let fixed32 =
                if wire = wire_32bit then Some (String.sub s after_key 4)
                else None
              in
              go after
                ({
                   pf_tag = field;
                   pf_wire = wire;
                   pf_varint = varint;
                   pf_bytes = bytes;
                   pf_fixed64 = fixed64;
                   pf_fixed32 = fixed32;
                   pf_raw = String.sub s pos (after - pos);
                   pf_offset = pos;
                 }
                :: acc))
  in
  go 0 []

(* prost merge semantics over decoded fields: singular fields are
   last-wins, repeated fields accumulate in wire order, oneof
   members replace earlier variants (even unsupported ones when
   the tag is a known member), unknown fields are dropped by
   typed messages but preserved in raw envelopes. *)
let pb_last fields tag =
  List.fold_left
    (fun acc f -> if f.pf_tag = tag then Some f else acc)
    None fields

let pb_all fields tag = List.filter (fun f -> f.pf_tag = tag) fields

let pb_check_wire f expected =
  if f.pf_wire = expected then Ok ()
  else
    Error
      (Pb_wrong_wire_type
         { field = f.pf_tag; expected; actual = f.pf_wire })

let pb_field_string fields tag =
  match pb_last fields tag with
  | None -> Ok None
  | Some f -> (
      match pb_check_wire f wire_len with
      | Error e -> Error e
      | Ok () -> (
          match f.pf_bytes with
          | Some b ->
              if Codex_encoding_utilities.utf8_is_valid b then Ok (Some b)
              else Error (Pb_invalid_utf8 tag)
          | None -> Error Pb_truncated))

let pb_field_bytes fields tag =
  match pb_last fields tag with
  | None -> Ok None
  | Some f -> (
      match pb_check_wire f wire_len with
      | Error e -> Error e
      | Ok () -> Ok f.pf_bytes)

let pb_field_varint fields tag =
  match pb_last fields tag with
  | None -> Ok None
  | Some f -> (
      match pb_check_wire f wire_varint with
      | Error e -> Error e
      | Ok () -> Ok f.pf_varint)

let pb_field_bool fields tag =
  match pb_field_varint fields tag with
  | Ok (Some v) -> Ok (Some (v <> 0L))
  | Ok None -> Ok None
  | Error e -> Error e

let pb_field_int32 fields tag =
  match pb_field_varint fields tag with
  | Ok (Some v) -> Ok (Some (Int64.to_int32 v |> Int32.to_int))
  | Ok None -> Ok None
  | Error e -> Error e

(* Encoders. Two presence regimes, the precision split analytics_events's
   OTLP core does not need: proto3 plain fields omit defaults,
   prost `optional` fields encode Some(default) explicitly, and
   oneof members always encode (even empty bytes / zero). *)
let pb_enc_key field wire =
  Analytics_events.pb_bytes_of_ints (Analytics_events.pb_tag field wire)

let pb_enc_varint_value v = Analytics_events.pb_bytes_of_ints (Analytics_events.pb_varint v)

(* Unknown-field retention asymmetry (prost 0.14): a typed
   message decode drops unknown fields, and re-encoding emits
   only known fields, in declaration order, with canonical
   varint/length spellings. Raw envelopes (history rows,
   attach payloads, nested length-delimited events) keep the
   original bytes verbatim, unknown fields included. The two
   re-encoders below make that split executable instead of
   leaving every caller to re-derive it from raw slices. *)
let pb_unknown_fields ~known_tags fields =
  List.filter (fun f -> not (List.mem f.pf_tag known_tags)) fields

let pb_reencode_raw fields =
  String.concat "" (List.map (fun f -> f.pf_raw) fields)

let pb_reencode_field_canonical f =
  let key = pb_enc_key f.pf_tag f.pf_wire in
  match f.pf_wire with
  | 0 -> (
      match f.pf_varint with
      | Some v -> key ^ pb_enc_varint_value v
      | None -> f.pf_raw)
  | 2 -> (
      match f.pf_bytes with
      | Some payload ->
          key
          ^ pb_enc_varint_value (Int64.of_int (String.length payload))
          ^ payload
      | None -> f.pf_raw)
  | _ -> f.pf_raw

(* Typed re-encode: unknown tags dropped; known fields grouped
   in the caller's declaration order, wire order kept within a
   tag (repeated fields accumulate), spellings canonicalized. *)
let pb_reencode_typed ~known_tags fields =
  let buf = Buffer.create 256 in
  List.iter
    (fun tag ->
      List.iter
        (fun f ->
          if f.pf_tag = tag then
            Buffer.add_string buf (pb_reencode_field_canonical f))
        fields)
    known_tags;
  Buffer.contents buf

let pb_enc_plain_varint field v =
  if v = 0L then "" else pb_enc_key field wire_varint ^ pb_enc_varint_value v

let pb_enc_plain_bool field b = pb_enc_plain_varint field (if b then 1L else 0L)

let pb_enc_plain_string field s =
  if s = "" then ""
  else
    pb_enc_key field wire_len
    ^ pb_enc_varint_value (Int64.of_int (String.length s))
    ^ s

let pb_enc_plain_bytes = pb_enc_plain_string

let pb_enc_opt_varint field = function
  | None -> ""
  | Some v -> pb_enc_key field wire_varint ^ pb_enc_varint_value v

let pb_enc_opt_bool field = function
  | None -> ""
  | Some b -> pb_enc_opt_varint field (Some (if b then 1L else 0L))

let pb_enc_opt_int32 field = function
  | None -> ""
  (* prost int32: negative values sign-extend to 10-byte varint. *)
  | Some v -> pb_enc_opt_varint field (Some (Int64.of_int v))

let pb_enc_opt_len field = function
  | None -> ""
  | Some payload ->
      pb_enc_key field wire_len
      ^ pb_enc_varint_value (Int64.of_int (String.length payload))
      ^ payload

let pb_enc_opt_string = pb_enc_opt_len
let pb_enc_opt_bytes = pb_enc_opt_len
let pb_enc_opt_msg = pb_enc_opt_len

(* Oneof member: always present on the wire. *)
let pb_enc_oneof_len field payload =
  pb_enc_key field wire_len
  ^ pb_enc_varint_value (Int64.of_int (String.length payload))
  ^ payload

let pb_enc_oneof_varint field v =
  pb_enc_key field wire_varint ^ pb_enc_varint_value v

let pb_enc_repeated_len field payloads =
  String.concat "" (List.map (pb_enc_oneof_len field) payloads)

let pb_enc_repeated_string = pb_enc_repeated_len

(* prost btree_map: entries sorted by key, each entry is a
   message {1: key, 2: value}; duplicate keys last-wins before
   encoding because the source is a BTreeMap. *)
let pb_enc_btree_map field entries ~encode_value =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  let deduped =
    List.fold_left
      (fun acc (k, v) ->
        match acc with
        | (k', _) :: rest when k' = k -> (k, v) :: rest
        | _ -> (k, v) :: acc)
      [] sorted
    |> List.rev
  in
  String.concat ""
    (List.map
       (fun (k, v) ->
         pb_enc_oneof_len field
           (pb_enc_plain_string 1 k ^ pb_enc_opt_msg 2 (Some (encode_value v))))
       deduped)

(* Negative int64/int32 varint is always 10 bytes; u32 fields
   truncate. *)
let pb_varint_len v = List.length (Analytics_events.pb_varint v)
let pb_enc_u32 v = Int64.logand (Int64.of_int v) 0xffff_ffffL

(* Field-tag registry: (message, tag, name, kind, presence).
   kind: string/bytes/bool/int32/int64/uint32/message/oneof/map.
   presence: plain (proto3 default-omitted) / optional / repeated. *)
let cloud_wire_registry =
  [ (* wire.rs *)
    ("EmptyResponse", 0, "", "message", "plain");
    ("ThreadIdRequest", 1, "thread_id", "string", "plain");
    ("SetThreadNameRequest", 1, "thread_id", "string", "plain");
    ("SetThreadNameRequest", 2, "name", "string", "plain");
    ("UploadFeedbackRequest", 1, "thread_id", "string", "plain");
    ("UploadFeedbackRequest", 2, "classification", "string", "plain");
    ("UploadFeedbackRequest", 3, "reason", "string", "optional");
    ("UploadFeedbackRequest", 4, "include_logs", "bool", "plain");
    ("UploadFeedbackRequest", 5, "internal_safety_share_consent", "string", "plain");
    ("UploadFeedbackResponse", 1, "sentry_event_id", "string", "plain");
    ("ReadThreadResponse", 1, "thread", "message", "optional");
    ("ThreadName", 14, "id", "string", "optional");
    ("ThreadName", 17, "name", "string", "optional");
    ("ThreadSnapshotResponse", 1, "thread", "bytes", "optional");
    ("AttachResponse", 1, "notification", "bytes", "oneof");
    ("AttachResponse", 2, "server_request", "bytes", "oneof");
    (* history_wire.rs *)
    ("TurnsRequest", 1, "thread_id", "string", "plain");
    ("TurnsRequest", 2, "cursor", "string", "optional");
    ("TurnsRequest", 3, "limit", "uint32", "optional");
    ("TurnsRequest", 4, "order", "int32", "optional");
    ("TurnsRequest", 6, "access", "int32", "optional");
    ("ItemsRequest", 1, "thread_id", "string", "plain");
    ("ItemsRequest", 2, "turn_id", "string", "optional");
    ("ItemsRequest", 3, "cursor", "string", "optional");
    ("ItemsRequest", 4, "limit", "uint32", "optional");
    ("ItemsRequest", 5, "order", "int32", "optional");
    ("ItemsRequest", 6, "access", "int32", "optional");
    ("Page", 1, "data", "message", "optional");
    ("Page", 2, "next_cursor", "string", "optional");
    ("Page", 3, "backwards_cursor", "string", "optional");
    ("Rows", 1, "values", "bytes", "repeated");
    ("ItemEntry", 1, "turn_id", "string", "optional");
    ("ItemEntry", 2, "item", "message", "optional");
    ("ItemEntry", 3, "started_at_ms", "int64", "optional");
    ("ItemEntry", 4, "completed_at_ms", "int64", "optional");
    (* turns_wire.rs *)
    ("AddRequest", 1, "additional_context", "message", "optional");
    ("AddRequest", 4, "client_user_message_id", "string", "plain");
    ("AddRequest", 9, "effort", "string", "optional");
    ("AddRequest", 11, "input", "message", "optional");
    ("AddRequest", 12, "model", "string", "optional");
    ("AddRequest", 20, "service_tier", "message", "optional");
    ("AddRequest", 23, "thread_id", "string", "plain");
    ("AddRequest", 25, "turn_trigger", "string", "optional");
    ("AddRequest", 26, "access", "int32", "optional");
    ("AddRequest", 30, "mode", "int32", "optional");
    ("AdditionalContext", 1, "values", "map", "repeated");
    ("AdditionalContextEntry", 1, "kind", "int32", "optional");
    ("AdditionalContextEntry", 2, "value", "string", "optional");
    ("Input", 1, "values", "message", "repeated");
    ("UserInput", 1, "text", "message", "oneof");
    ("UserInput", 2, "image", "message", "oneof");
    ("UserInput", 3, "local_image", "bytes", "oneof");
    ("UserInput", 4, "audio", "bytes", "oneof");
    ("UserInput", 5, "local_audio", "bytes", "oneof");
    ("UserInput", 6, "skill", "bytes", "oneof");
    ("UserInput", 7, "mention", "bytes", "oneof");
    ("Mention", 1, "name", "string", "optional");
    ("Mention", 2, "path", "string", "optional");
    ("Text", 1, "text", "string", "optional");
    ("Text", 2, "text_elements", "message", "optional");
    ("TextElements", 1, "values", "message", "repeated");
    ("TextElement", 1, "byte_range", "message", "optional");
    ("TextElement", 2, "placeholder", "string", "optional");
    ("ByteRange", 1, "end", "uint64", "optional");
    ("ByteRange", 2, "start", "uint64", "optional");
    ("Image", 1, "url", "message", "oneof");
    ("Image", 2, "file_id", "message", "oneof");
    ("ImageReference", 1, "detail", "int32", "optional");
    ("ImageReference", 2, "value", "string", "optional");
    ("AddResponse", 1, "turn", "message", "optional");
    ("AddResponse", 2, "outcome", "int32", "optional");
    ("AddResponse", 3, "client_user_message_id", "string", "optional");
    ("AddResponse", 5, "queued_submission", "message", "optional");
    ("QueuedSubmission", 1, "id", "string", "optional");
    ("QueuedSubmission", 3, "client_user_message_id", "string", "optional");
    ("InterruptRequest", 1, "thread_id", "string", "plain");
    ("InterruptRequest", 2, "turn_id", "string", "plain");
    ("InterruptRequest", 3, "access", "int32", "optional");
    (* item_wire.rs *)
    ("Started", 1, "item", "message", "optional");
    ("Started", 2, "at_ms", "int64", "optional");
    ("Started", 3, "thread_id", "string", "optional");
    ("Started", 4, "turn_id", "string", "optional");
    ("Completed", 1, "at_ms", "int64", "optional");
    ("Completed", 2, "item", "message", "optional");
    ("Completed", 3, "thread_id", "string", "optional");
    ("Completed", 4, "turn_id", "string", "optional");
    ("Item", 1, "user_message", "message", "oneof");
    ("Item", 2, "hook_prompt", "bytes", "oneof");
    ("Item", 3, "agent_message", "message", "oneof");
    ("Item", 4, "function_call_output", "bytes", "oneof");
    ("Item", 5, "plan", "bytes", "oneof");
    ("Item", 6, "reasoning", "message", "oneof");
    ("Item", 7, "command", "message", "oneof");
    ("Item", 8, "file_change", "message", "oneof");
    ("Item", 9, "mcp", "bytes", "oneof");
    ("Item", 10, "dynamic_tool", "bytes", "oneof");
    ("Item", 11, "collab_agent", "bytes", "oneof");
    ("Item", 12, "sub_agent", "bytes", "oneof");
    ("Item", 13, "web_search", "bytes", "oneof");
    ("Item", 14, "image_view", "bytes", "oneof");
    ("Item", 15, "sleep", "bytes", "oneof");
    ("Item", 16, "image_generation", "bytes", "oneof");
    ("Item", 17, "enter_review", "bytes", "oneof");
    ("Item", 18, "exit_review", "bytes", "oneof");
    ("Item", 19, "compaction", "bytes", "oneof");
    ("AgentMessage", 2, "id", "string", "optional");
    ("AgentMessage", 4, "phase", "message", "optional");
    ("AgentMessage", 5, "questions", "message", "optional");
    ("AgentMessage", 6, "text", "string", "optional");
    ("AgentMessage", 9, "file_environment", "message", "optional");
    ("MessageFileEnvironment", 1, "environment_id", "string", "optional");
    ("MessageFileEnvironment", 2, "workspace_roots", "message", "optional");
    ("MessageFileEnvironment", 3, "cwd", "string", "optional");
    ("MessagePhase", 1, "commentary", "int32", "oneof");
    ("MessagePhase", 2, "final_answer", "int32", "oneof");
    ("MessagePhase", 3, "partial_answer", "int32", "oneof");
    ("AgentQuestionList", 1, "values", "message", "repeated");
    ("AgentQuestion", 1, "options", "message", "optional");
    ("AgentQuestion", 2, "title", "string", "optional");
    ("Command", 1, "output", "string", "optional");
    ("Command", 2, "command", "string", "optional");
    ("Command", 3, "actions", "message", "optional");
    ("Command", 4, "cwd", "string", "optional");
    ("Command", 5, "duration_ms", "int64", "optional");
    ("Command", 6, "exit_code", "int64", "optional");
    ("Command", 7, "id", "string", "optional");
    ("Command", 11, "source", "int32", "optional");
    ("Command", 12, "status", "int32", "optional");
    ("Reasoning", 1, "content", "message", "optional");
    ("Reasoning", 2, "id", "string", "optional");
    ("Reasoning", 3, "summary", "message", "optional");
    ("StringList", 1, "values", "string", "repeated");
    ("CommandActionList", 1, "values", "message", "repeated");
    ("CommandAction", 1, "read", "message", "oneof");
    ("CommandAction", 2, "list_files", "message", "oneof");
    ("CommandAction", 3, "search", "message", "oneof");
    ("CommandAction", 4, "unknown", "message", "oneof");
    ("ReadAction", 1, "command", "string", "optional");
    ("ReadAction", 2, "name", "string", "optional");
    ("ReadAction", 3, "path", "string", "optional");
    ("ListFilesAction", 1, "command", "string", "optional");
    ("ListFilesAction", 2, "path", "string", "optional");
    ("SearchAction", 1, "command", "string", "optional");
    ("SearchAction", 2, "path", "string", "optional");
    ("SearchAction", 3, "query", "string", "optional");
    ("UnknownAction", 1, "command", "string", "optional");
    ("FileChange", 1, "changes", "message", "optional");
    ("FileChange", 2, "id", "string", "optional");
    ("FileChange", 3, "status", "int32", "optional");
    ("UserMessage", 1, "client_id", "string", "optional");
    ("UserMessage", 2, "content", "message", "optional");
    ("UserMessage", 3, "id", "string", "optional");
    (* transcript_wire.rs *)
    ("Envelope", 1, "emitted_at_ms", "int64", "optional");
    ("Envelope", 2, "params", "message", "optional");
    ("StatusUpdate", 1, "status", "message", "optional");
    ("StatusUpdate", 2, "thread_id", "string", "optional");
    ("PatchUpdate", 1, "changes", "message", "optional");
    ("PatchUpdate", 2, "item_id", "string", "optional");
    ("PatchUpdate", 3, "thread_id", "string", "optional");
    ("PatchUpdate", 4, "turn_id", "string", "optional");
    ("Delta", 1, "delta", "string", "optional");
    ("Delta", 2, "item_id", "string", "optional");
    ("Delta", 3, "thread_id", "string", "optional");
    ("Delta", 4, "turn_id", "string", "optional");
    ("Changes", 1, "values", "message", "repeated");
    ("Change", 1, "diff", "string", "optional");
    ("Change", 2, "kind", "message", "optional");
    ("Change", 3, "path", "string", "optional");
    ("ChangeKind", 1, "add", "message", "oneof");
    ("ChangeKind", 2, "delete", "message", "oneof");
    ("ChangeKind", 3, "update", "message", "oneof");
    ("Move", 1, "move_path", "string", "optional");
    ("TurnUpdate", 1, "thread_id", "string", "optional");
    ("TurnUpdate", 2, "turn", "message", "optional");
    ("Turn", 1, "completed_at", "int64", "optional");
    ("Turn", 2, "duration_ms", "int64", "optional");
    ("Turn", 3, "error", "message", "optional");
    ("Turn", 4, "id", "string", "optional");
    ("Turn", 7, "started_at", "int64", "optional");
    ("Turn", 8, "status", "int32", "optional");
    ("TurnError", 1, "additional_details", "string", "optional");
    ("TurnError", 3, "message", "string", "optional") ]

let cloud_wire_registry_activation =
  [ ("ProtocolError", 2, "data", "message", "optional");
    ("UpdateConfigRequest", 7, "exclude_turns", "bool", "optional");
    ("UpdateConfigRequest", 18, "thread_id", "string", "optional");
    ("UpdateConfigResponse", 1, "active_permission_profile", "message", "optional");
    ("UpdateConfigResponse", 2, "approval_policy", "message", "optional");
    ("UpdateConfigResponse", 3, "approvals_reviewer", "int32", "optional");
    ("UpdateConfigResponse", 4, "collaboration_mode", "message", "optional");
    ("UpdateConfigResponse", 5, "cwd", "string", "optional");
    ("UpdateConfigResponse", 8, "instruction_sources", "message", "optional");
    ("UpdateConfigResponse", 9, "items_backwards_cursor", "string", "optional");
    ("UpdateConfigResponse", 10, "model", "string", "optional");
    ("UpdateConfigResponse", 11, "model_provider", "string", "optional");
    ("UpdateConfigResponse", 13, "reasoning_effort", "string", "optional");
    ("UpdateConfigResponse", 14, "runtime_workspace_roots", "message", "optional");
    ("UpdateConfigResponse", 15, "sandbox", "message", "optional");
    ("UpdateConfigResponse", 16, "service_tier", "message", "optional");
    ("UpdateConfigResponse", 17, "thread", "bytes", "optional");
    ("UpdateConfigResponse", 18, "turns_backwards_cursor", "string", "optional");
    ("CollaborationMode", 1, "mode", "int32", "optional");
    ("CollaborationMode", 2, "settings", "message", "optional");
    ("Settings", 1, "developer_instructions", "string", "optional");
    ("Settings", 2, "model", "string", "optional");
    ("Settings", 3, "reasoning_effort", "string", "optional");
    ("ActivePermissionProfile", 1, "extends", "string", "optional");
    ("ActivePermissionProfile", 2, "id", "string", "optional");
    ("ApprovalPolicy", 1, "simple", "int32", "oneof");
    ("ApprovalPolicy", 2, "granular", "message", "oneof");
    ("GranularApprovalWrapper", 1, "granular", "message", "optional");
    ("GranularApproval", 1, "mcp_elicitations", "bool", "optional");
    ("GranularApproval", 2, "request_permissions", "bool", "optional");
    ("GranularApproval", 3, "rules", "bool", "optional");
    ("GranularApproval", 4, "sandbox_approval", "bool", "optional");
    ("GranularApproval", 5, "skill_approval", "bool", "optional");
    ("SandboxPolicy", 1, "danger_full_access", "message", "oneof");
    ("SandboxPolicy", 2, "read_only", "message", "oneof");
    ("SandboxPolicy", 3, "external_sandbox", "message", "oneof");
    ("SandboxPolicy", 4, "workspace_write", "message", "oneof");
    ("ReadOnlySandbox", 1, "network_access", "bool", "optional");
    ("ExternalSandbox", 1, "network_access", "int32", "optional");
    ("WorkspaceWriteSandbox", 1, "exclude_slash_tmp", "bool", "optional");
    ("WorkspaceWriteSandbox", 2, "exclude_tmpdir_env_var", "bool", "optional");
    ("WorkspaceWriteSandbox", 3, "network_access", "bool", "optional");
    ("WorkspaceWriteSandbox", 4, "writable_roots", "message", "optional");
    ("NullableString", 1, "string", "string", "oneof");
    ("NullableString", 2, "null", "message", "oneof");
    ("Thread", 1, "agent_nickname", "string", "optional");
    ("Thread", 2, "agent_role", "string", "optional");
    ("Thread", 3, "can_accept_direct_input", "bool", "optional");
    ("Thread", 4, "cli_version", "string", "optional");
    ("Thread", 5, "created_at", "int64", "optional");
    ("Thread", 6, "cwd", "string", "optional");
    ("Thread", 7, "daybreak_enabled", "bool", "optional");
    ("Thread", 8, "environments", "message", "optional");
    ("Thread", 9, "ephemeral", "bool", "optional");
    ("Thread", 11, "forked_from_id", "string", "optional");
    ("Thread", 12, "git_info", "message", "optional");
    ("Thread", 13, "history_mode", "int32", "optional");
    ("Thread", 14, "id", "string", "optional");
    ("Thread", 15, "model", "string", "optional");
    ("Thread", 16, "model_provider", "string", "optional");
    ("Thread", 17, "name", "string", "optional");
    ("Thread", 18, "originator", "string", "optional");
    ("Thread", 19, "parent_thread_id", "string", "optional");
    ("Thread", 20, "path", "string", "optional");
    ("Thread", 21, "preview", "string", "optional");
    ("Thread", 22, "project_id", "string", "optional");
    ("Thread", 23, "reasoning_effort", "string", "optional");
    ("Thread", 24, "recency_at", "int64", "optional");
    ("Thread", 25, "section", "message", "optional");
    ("Thread", 26, "section_entered_at", "int64", "optional");
    ("Thread", 27, "session_id", "string", "optional");
    ("Thread", 28, "source", "message", "optional");
    ("Thread", 29, "status", "message", "optional");
    ("Thread", 30, "thread_source", "string", "optional");
    ("Thread", 32, "updated_at", "int64", "optional");
    ("Thread", 34, "listing_scope", "int32", "optional");
    ("ThreadSection", 1, "appearance", "message", "optional");
    ("ThreadSection", 2, "id", "string", "optional");
    ("ThreadSection", 3, "name", "string", "optional");
    ("ThreadSectionAppearance", 1, "color", "string", "optional");
    ("ThreadSectionAppearance", 2, "icon", "string", "optional");
    ("GitInfo", 1, "branch", "string", "optional");
    ("GitInfo", 2, "origin_url", "string", "optional");
    ("GitInfo", 3, "sha", "string", "optional");
    ("Environments", 1, "values", "message", "repeated");
    ("Environment", 1, "cwd", "string", "optional");
    ("Environment", 2, "environment_id", "string", "optional");
    ("Environment", 3, "runtime_workspace_roots", "message", "optional");
    ("SessionSource", 1, "simple", "int32", "oneof");
    ("SessionSource", 2, "custom", "message", "oneof");
    ("SessionSource", 3, "sub_agent", "message", "oneof");
    ("SubAgentSourceWrapper", 1, "sub_agent", "message", "optional");
    ("SubAgentSource", 1, "simple", "int32", "oneof");
    ("SubAgentSource", 2, "thread_spawn", "message", "oneof");
    ("SubAgentSource", 3, "other", "message", "oneof");
    ("OtherSubAgentSource", 1, "other", "string", "optional");
    ("ThreadSpawnWrapper", 1, "thread_spawn", "message", "optional");
    ("ThreadSpawnSource", 1, "agent_nickname", "string", "optional");
    ("ThreadSpawnSource", 2, "agent_path", "string", "optional");
    ("ThreadSpawnSource", 3, "agent_role", "string", "optional");
    ("ThreadSpawnSource", 4, "depth", "int64", "optional");
    ("ThreadSpawnSource", 5, "parent_thread_id", "string", "optional");
    ("CustomSource", 1, "custom", "string", "optional");
    ("ThreadStatus", 1, "not_loaded", "message", "oneof");
    ("ThreadStatus", 2, "idle", "message", "oneof");
    ("ThreadStatus", 3, "system_error", "message", "oneof");
    ("ThreadStatus", 4, "active", "message", "oneof");
    ("ActiveStatus", 1, "active_flags", "message", "optional");
    ("IntList", 1, "values", "int32", "repeated") ]

let cloud_wire_registry_all =
  cloud_wire_registry @ cloud_wire_registry_activation

let cloud_wire_lookup message tag =
  List.find_opt
    (fun (m, t, _, _, _) -> m = message && t = tag)
    cloud_wire_registry_all

let cloud_wire_message_fields message =
  List.filter (fun (m, _, _, _, _) -> m = message) cloud_wire_registry_all

(* Registry invariants: tags unique per message (EmptyResponse
   sentinel tag 0 excluded), tags in 1..=536870911 excluding the
   protobuf-reserved 19000..=19999 band. *)
let cloud_wire_registry_valid =
  let seen = Hashtbl.create 256 in
  List.for_all
    (fun (m, t, _, _, _) ->
      if t = 0 then m = "EmptyResponse"
      else
        t >= 1 && t <= 536_870_911 && not (t >= 19_000 && t <= 19_999)
        &&
        let key = m ^ "/" ^ string_of_int t in
        if Hashtbl.mem seen key then false
        else (
          Hashtbl.add seen key ();
          true))
    cloud_wire_registry_all

(* Debug redaction: skip_debug messages render name([redacted]). *)
let cloud_wire_debug_redacted =
  [ "UploadFeedbackRequest"; "ThreadName"; "ProtocolError";
    "UpdateConfigResponse"; "Settings"; "Thread"; "ThreadSection";
    "ThreadSectionAppearance"; "GitInfo"; "Envelope" ]

let cloud_wire_debug message =
  if List.mem message cloud_wire_debug_redacted then
    message ^ "([redacted])"
  else message ^ " { .. }"

(* Request builders (prost encode order = declaration order). *)
let cloud_thread_id_request thread_id = pb_enc_plain_string 1 thread_id

let cloud_set_thread_name_request ~thread_id ~name =
  pb_enc_plain_string 1 thread_id ^ pb_enc_plain_string 2 name

let cloud_upload_feedback_request ~thread_id ~classification ~reason
    ~include_logs ~internal_safety_share_consent =
  pb_enc_plain_string 1 thread_id
  ^ pb_enc_plain_string 2 classification
  ^ pb_enc_opt_string 3 reason
  ^ pb_enc_plain_bool 4 include_logs
  ^ pb_enc_plain_string 5 internal_safety_share_consent

let cloud_turns_request ~thread_id ~cursor ~limit ~order ~access =
  pb_enc_plain_string 1 thread_id
  ^ pb_enc_opt_string 2 cursor
  ^ pb_enc_opt_varint 3 (Option.map pb_enc_u32 limit)
  ^ pb_enc_opt_int32 4 order
  ^ pb_enc_opt_int32 6 access

let cloud_items_request ~thread_id ~turn_id ~cursor ~limit ~order ~access =
  pb_enc_plain_string 1 thread_id
  ^ pb_enc_opt_string 2 turn_id
  ^ pb_enc_opt_string 3 cursor
  ^ pb_enc_opt_varint 4 (Option.map pb_enc_u32 limit)
  ^ pb_enc_opt_int32 5 order
  ^ pb_enc_opt_int32 6 access

let cloud_interrupt_request ~thread_id ~turn_id ~access =
  pb_enc_plain_string 1 thread_id
  ^ pb_enc_plain_string 2 turn_id
  ^ pb_enc_opt_int32 3 access

let cloud_update_config_request ~exclude_turns ~thread_id =
  pb_enc_opt_bool 7 exclude_turns ^ pb_enc_opt_string 18 thread_id

(* AdditionalContextKind: Unspecified=0, Untrusted=1. *)
let additional_context_kind_number = function
  | "unspecified" -> Some 0
  | "untrusted" -> Some 1
  | _ -> None

let cloud_additional_context_entry ~kind ~value =
  pb_enc_opt_int32 1 kind ^ pb_enc_opt_string 2 value

let cloud_additional_context entries =
  pb_enc_btree_map 1 entries ~encode_value:(fun (kind, value) ->
      cloud_additional_context_entry ~kind ~value)

let cloud_nullable_string = function
  | Some s -> pb_enc_oneof_len 1 s
  | None -> pb_enc_oneof_len 2 ""

let cloud_text_input ~text ~text_elements =
  pb_enc_opt_string 1 text
  ^ pb_enc_opt_msg 2
      (Option.map
         (fun elements ->
           String.concat ""
             (List.map
                (fun (byte_range, placeholder) ->
                  pb_enc_oneof_len 1
                    (pb_enc_opt_msg 1
                       (Option.map
                          (fun (end_, start) ->
                            pb_enc_opt_varint 1 end_
                            ^ pb_enc_opt_varint 2 start)
                          byte_range)
                    ^ pb_enc_opt_string 2 placeholder))
                elements))
         text_elements)

type cloud_user_input =
  | Cloud_input_text of string (* encoded Text message *)
  | Cloud_input_image of string (* encoded Image message *)
  | Cloud_input_local_image of string
  | Cloud_input_audio of string
  | Cloud_input_local_audio of string
  | Cloud_input_skill of string
  | Cloud_input_mention of string

let cloud_user_input_encode = function
  | Cloud_input_text m -> pb_enc_oneof_len 1 m
  | Cloud_input_image m -> pb_enc_oneof_len 2 m
  | Cloud_input_local_image b -> pb_enc_oneof_len 3 b
  | Cloud_input_audio b -> pb_enc_oneof_len 4 b
  | Cloud_input_local_audio b -> pb_enc_oneof_len 5 b
  | Cloud_input_skill b -> pb_enc_oneof_len 6 b
  | Cloud_input_mention b -> pb_enc_oneof_len 7 b

let cloud_input_encode inputs =
  pb_enc_repeated_len 1 (List.map cloud_user_input_encode inputs)

let cloud_image_reference ~detail ~value =
  pb_enc_opt_int32 1 detail ^ pb_enc_opt_string 2 value

let cloud_image_encode = function
  | `Url reference -> pb_enc_oneof_len 1 reference
  | `File_id reference -> pb_enc_oneof_len 2 reference

(* Omitted settings inherit thread config: every AddRequest
   setting is optional except the two plain identity strings. *)
let cloud_add_request ~additional_context ~client_user_message_id ~effort
    ~input ~model ~service_tier ~thread_id ~turn_trigger ~access ~mode =
  pb_enc_opt_msg 1 additional_context
  ^ pb_enc_plain_string 4 client_user_message_id
  ^ pb_enc_opt_string 9 effort
  ^ pb_enc_opt_msg 11 input
  ^ pb_enc_opt_string 12 model
  ^ pb_enc_opt_msg 20
      (Option.map (fun tier -> cloud_nullable_string tier) service_tier)
  ^ pb_enc_plain_string 23 thread_id
  ^ pb_enc_opt_string 25 turn_trigger
  ^ pb_enc_opt_int32 26 access
  ^ pb_enc_opt_int32 30 mode

(* Response extraction. *)
let cloud_upload_feedback_response payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields -> (
      match pb_field_string fields 1 with
      | Ok (Some id) -> Ok id
      | Ok None -> Ok "" (* plain string default *)
      | Error e -> Error e)

let cloud_read_thread_name payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields -> (
      match pb_field_bytes fields 1 with
      | Error e -> Error e
      | Ok None -> Ok None
      | Ok (Some thread) -> (
          match pb_decode_fields thread with
          | Error e -> Error e
          | Ok inner -> (
              match (pb_field_string inner 14, pb_field_string inner 17) with
              | Ok id, Ok name -> Ok (Some (id, name))
              | Error e, _ -> Error e
              | _, Error e -> Error e)))

let cloud_thread_snapshot payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields -> pb_field_bytes fields 1

(* AttachResponse oneof: last variant on the wire wins; payload
   bytes stay raw (unknown inner fields intact). *)
type cloud_attach_payload =
  | Cloud_attach_notification of string
  | Cloud_attach_server_request of string

let cloud_attach_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields ->
      let selected =
        List.fold_left
          (fun acc f ->
            match (f.pf_tag, f.pf_bytes) with
            | 1, Some b -> Some (Cloud_attach_notification b)
            | 2, Some b -> Some (Cloud_attach_server_request b)
            | _ -> acc)
          None fields
      in
      Ok selected

(* History Page: rows are raw bytes; cursors optional. *)
let cloud_page_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields -> (
      let rows =
        match pb_field_bytes fields 1 with
        | Ok (Some data) -> (
            match pb_decode_fields data with
            | Ok inner ->
                Ok
                  (List.filter_map
                     (fun f -> if f.pf_tag = 1 then f.pf_bytes else None)
                     inner)
            | Error e -> Error e)
        | Ok None -> Ok []
        | Error e -> Error e
      in
      match (rows, pb_field_string fields 2, pb_field_string fields 3) with
      | Ok rows, Ok next, Ok backwards -> Ok (rows, next, backwards)
      | Error e, _, _ -> Error e
      | _, Error e, _ -> Error e
      | _, _, Error e -> Error e)

let cloud_item_entry_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields -> (
      match
        ( pb_field_string fields 1,
          pb_field_bytes fields 2,
          pb_field_varint fields 3,
          pb_field_varint fields 4 )
      with
      | Ok turn_id, Ok item, Ok started, Ok completed ->
          Ok (turn_id, item, started, completed)
      | Error e, _, _, _ -> Error e
      | _, Error e, _, _ -> Error e
      | _, _, Error e, _ -> Error e
      | _, _, _, Error e -> Error e)

(* Item oneof variant names by tag 1..19. *)
let cloud_item_variant_name = function
  | 1 -> Some "user_message"
  | 2 -> Some "hook_prompt"
  | 3 -> Some "agent_message"
  | 4 -> Some "function_call_output"
  | 5 -> Some "plan"
  | 6 -> Some "reasoning"
  | 7 -> Some "command"
  | 8 -> Some "file_change"
  | 9 -> Some "mcp"
  | 10 -> Some "dynamic_tool"
  | 11 -> Some "collab_agent"
  | 12 -> Some "sub_agent"
  | 13 -> Some "web_search"
  | 14 -> Some "image_view"
  | 15 -> Some "sleep"
  | 16 -> Some "image_generation"
  | 17 -> Some "enter_review"
  | 18 -> Some "exit_review"
  | 19 -> Some "compaction"
  | _ -> None

(* Typed item variants decode their message; byte variants stay
   raw. Last oneof member wins. *)
let cloud_item_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields ->
      Ok
        (List.fold_left
           (fun acc f ->
             match (cloud_item_variant_name f.pf_tag, f.pf_bytes) with
             | Some name, Some b -> Some (name, b)
             | _ -> acc)
           None fields)

let cloud_string_list_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields ->
      let values =
        List.filter_map
          (fun f -> if f.pf_tag = 1 then f.pf_bytes else None)
          fields
      in
      if List.for_all Codex_encoding_utilities.utf8_is_valid values then Ok values
      else Error (Pb_invalid_utf8 1)

let cloud_string_list_encode values = pb_enc_repeated_string 1 values

(* transcript_wire notification(): first pass selects the final
   known oneof variant (tags 1..=89, length-delimited enforced);
   repeated occurrences of the selected tag keep the earliest
   start offset so merge_messages folds every occurrence from
   there; fields outside the schema leave selection intact.
   Returns (tag, start_offset). *)
let cloud_notification_select input =
  match pb_decode_fields input with
  | Error e -> Error e
  | Ok fields ->
      let rec go selected = function
        | [] -> Ok selected
        | f :: rest ->
            if f.pf_tag >= 1 && f.pf_tag <= 89 then
              if f.pf_wire <> wire_len then
                Error
                  (Pb_wrong_wire_type
                     { field = f.pf_tag; expected = wire_len; actual = f.pf_wire })
              else
                let selected =
                  match selected with
                  | Some (previous, _) when previous = f.pf_tag -> selected
                  | _ -> Some (f.pf_tag, f.pf_offset)
                in
                go selected rest
            else go selected rest
      in
      go None fields

(* merge_messages: from the selected offset, merge every field
   with the selected tag (payloads concatenated in wire order
   for singular-field last-wins downstream), skip the rest. *)
let cloud_notification_merge_payloads input ~tag ~offset =
  let tail = String.sub input offset (String.length input - offset) in
  match pb_decode_fields tail with
  | Error e -> Error e
  | Ok fields ->
      Ok
        (List.filter_map
           (fun f -> if f.pf_tag = tag then f.pf_bytes else None)
           fields)

let cloud_envelope_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields -> (
      match (pb_field_varint fields 1, pb_field_bytes fields 2) with
      | Ok emitted, Ok params -> Ok (emitted, params)
      | Error e, _ -> Error e
      | _, Error e -> Error e)

let cloud_turn_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields -> (
      match
        ( pb_field_varint fields 1,
          pb_field_varint fields 2,
          pb_field_bytes fields 3,
          pb_field_string fields 4,
          pb_field_varint fields 7,
          pb_field_int32 fields 8 )
      with
      | Ok completed, Ok duration, Ok error, Ok id, Ok started, Ok status ->
          Ok (completed, duration, error, id, started, status)
      | Error e, _, _, _, _, _ -> Error e
      | _, Error e, _, _, _, _ -> Error e
      | _, _, Error e, _, _, _ -> Error e
      | _, _, _, Error e, _, _ -> Error e
      | _, _, _, _, Error e, _ -> Error e
      | _, _, _, _, _, Error e -> Error e)

(* Activation oneof classification. *)
let cloud_thread_status_name payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields ->
      Ok
        (List.fold_left
           (fun acc f ->
             match f.pf_tag with
             | 1 -> Some "not_loaded"
             | 2 -> Some "idle"
             | 3 -> Some "system_error"
             | 4 -> Some "active"
             | _ -> acc)
           None fields)

let cloud_sandbox_policy_name payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields ->
      Ok
        (List.fold_left
           (fun acc f ->
             match f.pf_tag with
             | 1 -> Some "danger_full_access"
             | 2 -> Some "read_only"
             | 3 -> Some "external_sandbox"
             | 4 -> Some "workspace_write"
             | _ -> acc)
           None fields)

let cloud_nullable_string_decode payload =
  match pb_decode_fields payload with
  | Error e -> Error e
  | Ok fields ->
      Ok
        (List.fold_left
           (fun acc f ->
             match (f.pf_tag, f.pf_bytes) with
             | 1, Some s -> Some (Some s)
             | 2, Some _ -> Some None
             | _ -> acc)
           None fields)

(* RawResponseCodec: decoder returns the whole remaining buffer
   as one item; tonic enforces bounds/trailers upstream. *)
let cloud_raw_decode buffer = Some buffer
let cloud_empty_response = ""

(* ================================================================== *)
(* 2. TCP tunnel live body (tcp-tunnel)                               *)
(* ================================================================== *)

(* Embedded constants copied 1:1 from upstream. *)
let tunnel_public_gateway = "https://codex-portals.api.openai.com"
let tunnel_gateway_origins = [ tunnel_public_gateway ]
let tunnel_proxy_connect_timeout_ms = 10_000
let tunnel_max_field_section_size = 64 * 1024
let tunnel_max_token_bytes = 64 * 1024
let tunnel_quic_head_start_ms = 250
let tunnel_quic_idle_timeout_s = 30
let tunnel_quic_keep_alive_s = 10
let tunnel_h3_peer_attempt_timeout_s = 5
let tunnel_ws_protocol = "portals-tcp-v1"
let tunnel_ws_path = "/v1/tcp-tunnel"
let tunnel_chunk_bytes = 64 * 1024
let tunnel_stdin_buffer_bytes = 16 * 1024
let tunnel_duplex_capacity = 64 * 1024
let tunnel_default_ssh_port = 22

type tunnel_mode = Tunnel_auto | Tunnel_connect | Tunnel_websocket

let tunnel_mode_name = function
  | Tunnel_auto -> "auto"
  | Tunnel_connect -> "connect"
  | Tunnel_websocket -> "websocket"

let tunnel_mode_of_name = function
  | "auto" -> Some Tunnel_auto
  | "connect" -> Some Tunnel_connect
  | "websocket" -> Some Tunnel_websocket
  | _ -> None

(* Args (clap): environment_id required_unless target, conflicts
   target; port requires environment_id; target requires
   token_file, conflicts environment_id; transport default auto;
   proxy_url default PUBLIC_GATEWAY. *)
type tunnel_args = {
  ta_proxy_url : string;
  ta_environment_id : string option;
  ta_port : int option; (* NonZeroU16 *)
  ta_target : (string * int) option; (* SocketAddr *)
  ta_token_file : string option;
  ta_transport : tunnel_mode;
}

let tunnel_args_validate args =
  let errors = ref [] in
  let add e = errors := e :: !errors in
  (match (args.ta_environment_id, args.ta_target) with
   | None, None -> add "environment_id required unless target present"
   | Some _, Some _ -> add "environment_id conflicts with target"
   | _ -> ());
  (* NonZeroU16 parse rejects 0/>65535 before relations. *)
  (match args.ta_port with
   | Some p when p < 1 || p > 65_535 -> add "port must be NonZeroU16"
   | Some _ when args.ta_environment_id = None ->
       add "port requires environment_id"
   | _ -> ());
  (match (args.ta_target, args.ta_token_file) with
   | Some _, None -> add "target requires token_file"
   | _ -> ());
  List.rev !errors

type tunnel_setup_error =
  | Tunnel_timeout
  | Tunnel_rejected of int
  | Tunnel_connect_blocked of int
  | Tunnel_upgrade_rejected of int

let tunnel_setup_error_to_string = function
  | Tunnel_timeout -> "SSH tunnel setup timed out"
  | Tunnel_upgrade_rejected status ->
      Printf.sprintf "WebSocket upgrade rejected with status %d" status
  | Tunnel_rejected status | Tunnel_connect_blocked status ->
      Printf.sprintf "CONNECT rejected with status %d" status

(* connect_rejection: 405/501, or 403 with Server: Zscaler/*, is
   an intermediary block (retryable via WebSocket in Auto); an
   ordinary 403 is an admission decision. *)
let tunnel_connect_rejection ~status ~server_header =
  if
    status = 405 || status = 501
    || (status = 403
       &&
       match server_header with
       | Some server -> starts_with server "Zscaler/"
       | None -> false)
  then Tunnel_connect_blocked status
  else Tunnel_rejected status

let tunnel_is_success_status status = status >= 200 && status <= 299

(* ProxyTarget::parse decision order: HTTPS scheme, origin shape
   (no userinfo/query/fragment, path "/"), trusted origin, host
   present, target without '@', authority parses, host non-empty
   and nonzero port. Parsed pieces supplied by caller's parser. *)
type tunnel_proxy_url_parts = {
  tp_scheme : string;
  tp_username_empty : bool;
  tp_has_password : bool;
  tp_has_query : bool;
  tp_has_fragment : bool;
  tp_path : string;
  tp_origin : string;
  tp_host : string option;
  tp_port : int option;
}

type tunnel_proxy_target = {
  pt_host : string;
  pt_port : int;
  pt_authority : string;
}

let tunnel_parse_proxy_target parts ~trusted_origins ~target
    ~target_authority =
  if parts.tp_scheme <> "https" then Error "proxy URL must use HTTPS"
  else if
    (not parts.tp_username_empty)
    || parts.tp_has_password || parts.tp_has_query || parts.tp_has_fragment
    || parts.tp_path <> "/"
  then Error "proxy URL must be an HTTPS origin"
  else if not (List.mem parts.tp_origin trusted_origins) then
    Error "proxy URL origin is not trusted"
  else
    match parts.tp_host with
    | None -> Error "proxy URL has no host"
    | Some host ->
        if contains_sub target "@" then
          Error "CONNECT target must not contain credentials"
        else
          match target_authority with
          | None -> Error "invalid CONNECT target"
          | Some (auth_host, auth_port) ->
              if auth_host = "" || auth_port = None || auth_port = Some 0
              then Error "CONNECT target must include a nonzero port"
              else
                (* Authority Display: host lowercased
                   (bracketed IPv6 kept), port verbatim. *)
                let authority =
                  Printf.sprintf "%s:%d"
                    (String.lowercase_ascii auth_host)
                    (match auth_port with Some p -> p | None -> 0)
                in
                Ok
                  {
                    pt_host = host;
                    pt_port =
                      (match parts.tp_port with Some p -> p | None -> 443);
                    pt_authority = authority;
                  }

(* CONNECT request: authority-form URI, caller headers with
   Authorization inserted (replacing any existing value). *)
let tunnel_connect_request target headers =
  (* HeaderMap::insert: replace first in place, drop later
     duplicates, append when absent. *)
  let rec insert replaced acc = function
    | [] ->
        List.rev
          (if replaced then acc
           else ("authorization", "<sensitive>") :: acc)
    | (name, value) :: rest ->
        if lowercase name = "authorization" then
          if replaced then insert true acc rest
          else insert true (("authorization", "<sensitive>") :: acc) rest
        else insert replaced ((name, value) :: acc) rest
  in
  ("CONNECT", target.pt_authority, insert false [] headers)

(* tls_config: native roots, parsable certs only, empty root
   store is fatal with the native errors named; ring provider,
   safe default protocol versions, no client auth. *)
let tunnel_tls_config_plan ~parsable_certs ~native_errors =
  if parsable_certs <= 0 then
    Error (Printf.sprintf "no native TLS roots: [%s]" (String.concat "; " native_errors))
  else
    Ok
      [ "provider=ring"; "versions=safe-default"; "roots=native-parsable";
        "client_auth=none" ]

(* transport Config::new: early data off, ALPN h3 only for QUIC;
   segmentation offload disabled on Linux only; idle 30s,
   keep-alive 10s. *)
let tunnel_quic_config_plan ~target_os =
  [ "enable_early_data=false"; "alpn=h3";
    "segmentation_offload=" ^ (if target_os = "linux" then "false" else "true");
    "max_idle_timeout=30s"; "keep_alive_interval=10s" ]

(* tcp::connect ALPN by mode. *)
let tunnel_alpn_for_mode = function
  | Tunnel_auto -> [ "h2"; "http/1.1" ]
  | Tunnel_connect -> [ "h2" ]
  | Tunnel_websocket -> [ "http/1.1" ]

(* Connection::ready: h2 -> HTTP/2 handshake; http/1.1 or no ALPN
   -> WebSocket unless mode is Connect; anything else refused. *)
type tunnel_connection_kind =
  | Tunnel_conn_http3
  | Tunnel_conn_http2
  | Tunnel_conn_websocket

let tunnel_connection_ready ~alpn ~mode =
  match alpn with
  | Some "h2" -> Ok Tunnel_conn_http2
  | (Some "http/1.1" | None) when mode <> Tunnel_connect ->
      Ok Tunnel_conn_websocket
  | _ -> Error "unsupported gateway ALPN"

(* http2::handshake: ALPN must be h2, header list cap 64KiB,
   send buffer 64KiB, initial max send streams 0, push disabled;
   usable only after peer SETTINGS admits a stream
   (max_concurrent_send_streams > 0) -- credentials are not sent
   before that. Closed during setup wording verbatim. *)
let tunnel_h2_handshake_plan =
  [ "max_header_list_size=65536"; "max_send_buffer_size=65536";
    "initial_max_send_streams=0"; "enable_push=false";
    "wait=settings_admits_stream" ]

let tunnel_h2_ready ~alpn ~connection_closed ~max_concurrent_send_streams =
  if alpn <> Some "h2" then Error "proxy did not negotiate HTTP/2"
  else if connection_closed then Error "HTTP/2 proxy closed during setup"
  else if max_concurrent_send_streams > 0 then Ok ()
  else Error "pending"

let tunnel_h2_stream_error = "HTTP/2 CONNECT stream failed"
let tunnel_h3_closed_error = "HTTP/3 proxy transport closed"
let tunnel_h2_closed_error = "HTTP/2 proxy transport closed"
let tunnel_h3_connect_failed = "HTTP/3 proxy connection failed"

(* H3 connect: try each resolved peer in order, 5s per attempt,
   bind unspecified v4/v6 matching peer family, SNI = gateway
   host, field-section cap 64KiB; first success wins. *)
let tunnel_h3_bind_for_peer ~is_ipv4 = if is_ipv4 then "0.0.0.0:0" else "[::]:0"

let tunnel_h3_connect_execute ~peers ~attempt =
  let rec go = function
    | [] -> Error tunnel_h3_connect_failed
    | peer :: rest -> (
        match attempt ~peer ~timeout_s:tunnel_h3_peer_attempt_timeout_s with
        | Ok conn -> Ok conn
        | Error _ -> go rest)
  in
  go peers

(* Race/admission decision core (transport::open + finish_setup
   + complete_or_try_other), executed over injected outcomes.
   Order: whole setup bounded by 10s; system proxy present ->
   no QUIC, TCP only (no head-start sleep); WebSocket mode ->
   TCP dial + admit directly; otherwise QUIC starts at once,
   TCP after 250ms head start; first connection to finish is
   preferred but both admissions race (biased select); a
   Rejected/UpgradeRejected verdict is final, ConnectBlocked is
   final except in Auto where the TCP attempt owns the sole
   WebSocket retry, Timeout never falls through to the other. *)
type tunnel_attempt_outcome =
  | Tunnel_admitted of tunnel_connection_kind
  | Tunnel_setup_failed of tunnel_setup_error
  | Tunnel_transport_failed of string

let tunnel_complete_or_try_other ~mode outcome =
  match outcome with
  | Tunnel_admitted _ -> `Done outcome
  | Tunnel_setup_failed (Tunnel_rejected _ | Tunnel_upgrade_rejected _) ->
      `Done outcome
  | Tunnel_setup_failed (Tunnel_connect_blocked _) ->
      if mode = Tunnel_auto then `Try_other else `Done outcome
  | Tunnel_setup_failed Tunnel_timeout -> `Done outcome
  | Tunnel_transport_failed _ -> `Try_other

let tunnel_open_plan ~mode ~system_proxy_present =
  if mode = Tunnel_websocket then
    [ "timeout=10s"; "system_proxy_lookup"; "tcp_dial"; "websocket_admit" ]
  else if system_proxy_present then
    [ "timeout=10s"; "system_proxy_lookup"; "tcp_dial_no_head_start";
      "admit_with_websocket_retry_on_connect_blocked" ]
  else
    [ "timeout=10s"; "system_proxy_lookup"; "quic_dial_immediate";
      "tcp_dial_after_250ms"; "race_admissions_biased";
      "websocket_retry_owned_by_tcp_attempt" ]

(* The request future is polled only after a gateway passed TLS
   verification: credentials never leave before verification. *)
let tunnel_request_poll_rule =
  "poll_request_only_after_gateway_tls_verified"

let tunnel_open_execute ~mode ~system_proxy_present ~dial_quic ~dial_tcp
    ~admit ~request =
  if mode = Tunnel_websocket then
    match dial_tcp Tunnel_websocket with
    | Error e -> Tunnel_transport_failed e
    | Ok conn -> admit conn (request ())
  else if system_proxy_present then
    match dial_tcp mode with
    | Error e -> Tunnel_transport_failed e
    | Ok conn -> (
        let req = request () in
        match admit conn req with
        | Tunnel_setup_failed (Tunnel_connect_blocked _)
          when mode = Tunnel_auto && conn = Tunnel_conn_http2 -> (
            match dial_tcp Tunnel_websocket with
            | Error e -> Tunnel_transport_failed e
            | Ok ws_conn -> admit ws_conn req)
        | outcome -> outcome)
  else
    (* Both dials race; injected outcomes arrive pre-ordered as
       (first, other) by the caller's scheduler.  Whichever
       side is the TCP HTTP/2 attempt owns the sole WebSocket
       retry on ConnectBlocked in Auto. *)
    let admit_wrapped conn req =
      match admit conn req with
      | Tunnel_setup_failed (Tunnel_connect_blocked _)
        when mode = Tunnel_auto && conn = Tunnel_conn_http2 -> (
          match dial_tcp Tunnel_websocket with
          | Error e -> Tunnel_transport_failed e
          | Ok ws_conn -> admit ws_conn req)
      | outcome -> outcome
    in
    let first, other =
      match (dial_quic (), dial_tcp mode) with
      | Ok q, Ok t -> (Ok q, Ok t)
      | Ok q, Error e -> (Ok q, Error e)
      | Error e, Ok t -> (Error e, Ok t)
      | Error e, Error _ -> (Error e, Error "both dials failed")
    in
    match first with
    | Error _ -> (
        match other with
        | Error e -> Tunnel_transport_failed e
        | Ok conn -> admit_wrapped conn (request ()))
    | Ok preferred -> (
        let req = request () in
        let preferred_outcome = admit_wrapped preferred req in
        match tunnel_complete_or_try_other ~mode preferred_outcome with
        | `Done outcome -> outcome
        | `Try_other -> (
            match other with
            | Error _ -> preferred_outcome
            | Ok conn -> admit_wrapped conn req))

(* tcp::connect_addresses: all addresses race through TLS +
   protocol readiness; first ready wins; if every attempt fails
   and any chain contains InvalidCertificate, that verdict
   outranks the generic failure. TCP_NODELAY on. *)
let tunnel_connect_addresses_verdict outcomes =
  if List.exists (fun o -> o = `Ready) outcomes then Ok ()
  else if List.exists (fun o -> o = `Invalid_certificate) outcomes then
    Error "proxy certificate verification failed"
  else Error "proxy connection failed"

let tunnel_gateway_uri target =
  let host =
    if contains_sub target.pt_host ":" then "[" ^ target.pt_host ^ "]"
    else target.pt_host
  in
  Printf.sprintf "https://%s:%d/" host target.pt_port

(* connect_through_proxy: proxy scheme http/https only, proxy
   TLS ALPN cleared, HTTP/1.1 to proxy, basic auth when present,
   then target TLS over the tunnel with gateway SNI. *)
let tunnel_proxy_scheme_ok = function
  | Some ("http" | "https") -> Ok ()
  | _ -> Error "unsupported HTTPS proxy scheme"

let tunnel_tls_server_name_error = "invalid proxy TLS server name"

(* websocket::admit: native OAuth header required, upgrade URL
   wss://{authority}/v1/tcp-tunnel, request headers carried,
   subprotocol inserted, message/frame caps 64KiB, handshake on
   the verified socket (no redirects/proxy/trust reselection);
   HTTP rejection keeps status, other errors collapse. *)
let tunnel_ws_native headers =
  List.exists
    (fun (name, value) -> lowercase name = "x-portals-auth-mode" && value = "oauth")
    headers

let tunnel_ws_upgrade_url authority = "wss://" ^ authority ^ tunnel_ws_path

let tunnel_ws_admit_verdict ~headers ~authority =
  if not (tunnel_ws_native headers) then Error "WebSocket requires native OAuth"
  else
    match authority with
    | None -> Error "missing gateway authority"
    | Some authority -> Ok (tunnel_ws_upgrade_url authority)

let tunnel_ws_handshake_error = function
  | `Http status -> Tunnel_setup_failed (Tunnel_upgrade_rejected status)
  | `Other -> Tunnel_transport_failed "WebSocket handshake failed"

(* Relay state machines. WebSocket: one binary message carries
   bytes, empty binary half-closes that direction; upload EOF
   sends empty binary then waits for download; download EOF
   (empty binary) shuts the writer but keeps servicing
   ping/close; duplicate EOF and data-after-EOF are errors;
   Close is clean only after EOF with Normal/absent code;
   text/frame/other close are unexpected; stream end without
   EOF errors; download finishing first errors. *)
type tunnel_ws_relay_state = {
  tws_upload_done : bool;
  tws_download_eof : bool;
  tws_writer_open : bool;
}

let tunnel_ws_relay_init =
  { tws_upload_done = false; tws_download_eof = false; tws_writer_open = true }

type tunnel_ws_event =
  | Tunnel_ws_upload_chunk of int
  | Tunnel_ws_upload_eof
  | Tunnel_ws_binary of int
  | Tunnel_ws_ping
  | Tunnel_ws_pong
  | Tunnel_ws_close of int option (* close code *)
  | Tunnel_ws_text
  | Tunnel_ws_frame
  | Tunnel_ws_stream_end

let tunnel_ws_relay_step state event =
  match event with
  | Tunnel_ws_upload_chunk _ -> Ok (state, [ "send_binary" ])
  | Tunnel_ws_upload_eof ->
      Ok ({ state with tws_upload_done = true }, [ "send_binary_empty"; "await_download" ])
  | Tunnel_ws_binary 0 ->
      if state.tws_download_eof then Error "duplicate tunnel EOF"
      else
        Ok
          ( { state with tws_download_eof = true; tws_writer_open = false },
            [ "shutdown_writer"; "keep_servicing_ping_close" ] )
  | Tunnel_ws_binary _ ->
      if state.tws_download_eof then Error "tunnel data after EOF"
      else Ok (state, [ "write_all"; "flush" ])
  | Tunnel_ws_ping -> Ok (state, [ "queue_pong_flush_on_read" ])
  | Tunnel_ws_pong -> Ok (state, [ "serviced_no_reply" ])
  | Tunnel_ws_close code ->
      if
        state.tws_download_eof
        && (code = None || code = Some 1000)
      then Ok (state, [ "flush_close_reply"; "done" ])
      else Error "unexpected tunnel message"
  | Tunnel_ws_text | Tunnel_ws_frame -> Error "unexpected tunnel message"
  | Tunnel_ws_stream_end -> Error "tunnel closed without EOF"

let tunnel_ws_download_first_error = "tunnel closed before upload EOF"

(* HTTP/2 bridge: upload reserves capacity and splits by granted
   capacity, EOF is empty DATA with END_STREAM; download writes
   + flushes then releases flow-control capacity, stream end
   half-closes local write; either direction finishing first:
   upload-first waits for download, download-first completes.
   After bridge, connection task must also finish cleanly. *)
let tunnel_h2_bridge_plan =
  [ "upload_buffer=65536"; "reserve_capacity_then_split_by_capacity";
    "eof=empty_data_end_stream"; "download_write_flush_release_capacity";
    "stream_end=half_close_local_write";
    "upload_first_waits_download"; "download_first_completes";
    "connection_task_awaited_after_bridge" ]

let tunnel_h2_capacity_split ~data_len ~capacities =
  let rec go remaining caps acc =
    if remaining <= 0 then List.rev acc
    else
      match caps with
      | [] -> List.rev acc
      | cap :: rest ->
          (* Zero capacity waits; no empty DATA mid-stream. *)
          if cap <= 0 then go remaining rest acc
          else
            let count = min cap remaining in
            go (remaining - count) rest (count :: acc)
  in
  go data_len capacities []

(* HTTP/3 bridge: 64KiB upload buffer, EOF finishes send side;
   download drains each chunk fully and flushes per chunk;
   relay also watches connection idle: idle first still awaits
   the forward result. *)
let tunnel_h3_bridge_plan =
  [ "upload_buffer=65536"; "eof=finish_send"; "download_drain_chunk_fully";
    "flush_per_chunk"; "idle_first_still_awaits_forward" ]

(* ssh::ssh_destination. Legacy target: IPv4, nonzero port,
   token file present, no extra headers, transport forced
   Connect (WebSocket refused). Native: environment id
   1..=256 of [A-Za-z0-9_-], authority = gateway host:port
   (default 443), headers x-portals-auth-mode=oauth,
   x-portals-environment-id, x-portals-port (default 22). *)
let tunnel_environment_id_valid id =
  let n = String.length id in
  n >= 1 && n <= 256 && all_chars id (fun c -> is_alnum c || c = '-' || c = '_')

let tunnel_ssh_destination args ~proxy_parts ~target_authority ~target_is_ipv4 =
  match args.ta_target with
  | Some (_, port) ->
      if (not target_is_ipv4) || port = 0 || args.ta_token_file = None then
        Error "invalid legacy CONNECT target"
      else
        (match
           tunnel_parse_proxy_target proxy_parts
             ~trusted_origins:tunnel_gateway_origins
             ~target:(match target_authority with
               | Some (h, Some p) -> Printf.sprintf "%s:%d" h p
               | _ -> "")
             ~target_authority
         with
         | Ok target -> Ok (target, [])
         | Error e -> Error e)
  | None -> (
      match args.ta_environment_id with
      | None -> Error "missing environment ID"
      | Some environment_id ->
          if not (tunnel_environment_id_valid environment_id) then
            Error "invalid environment ID"
          else
            match proxy_parts.tp_host with
            | None -> Error "missing gateway host"
            | Some host ->
                let port =
                  match proxy_parts.tp_port with Some p -> p | None -> 443
                in
                let authority = Printf.sprintf "%s:%d" host port in
                (match
                   tunnel_parse_proxy_target proxy_parts
                     ~trusted_origins:tunnel_gateway_origins ~target:authority
                     ~target_authority:(Some (host, Some port))
                 with
                 | Error e -> Error e
                 | Ok target ->
                     Ok
                       ( target,
                         [ ("x-portals-auth-mode", "oauth");
                           ("x-portals-environment-id", environment_id);
                           ( "x-portals-port",
                             string_of_int
                               (match args.ta_port with
                                | Some p -> p
                                | None -> tunnel_default_ssh_port) ) ] )))

let tunnel_mode_for_args args =
  match (args.ta_target, args.ta_transport) with
  | Some _, Tunnel_websocket -> Error "WebSocket requires native OAuth"
  | Some _, _ -> Ok Tunnel_connect
  | None, mode -> Ok mode

(* oauth_bearer: trim trailing '=' padding for the charset
   check, non-empty, total length < 64KiB, charset
   [A-Za-z0-9-._~+/]; header value sensitive. The token value
   itself is never logged or returned in errors. *)
let tunnel_oauth_bearer_valid token =
  let unpadded =
    let n = ref (String.length token) in
    while !n > 0 && token.[!n - 1] = '=' do
      decr n
    done;
    String.sub token 0 !n
  in
  unpadded <> ""
  && String.length token < tunnel_max_token_bytes
  && all_chars unpadded (fun c ->
         is_alnum c || c = '-' || c = '.' || c = '_' || c = '~' || c = '+'
         || c = '/')

let tunnel_oauth_bearer_error = "invalid access token"

(* run_ssh_proxy_from_file order: open, metadata (regular file,
   length < 64KiB), unix mode & 0o077 = 0, remove file, then
   read to string. Removal precedes reading: one-use. *)
let tunnel_token_file_plan =
  [ "open"; "metadata_is_file_and_len_lt_65536"; "unix_mode_and_0o077_eq_0";
    "remove_file"; "read_to_string" ]

let tunnel_token_file_check ~is_file ~len ~unix_mode =
  if (not is_file) || len >= tunnel_max_token_bytes then
    Error "invalid private token file"
  else
    match unix_mode with
    | Some mode when mode land 0o077 <> 0 -> Error "token file must be private"
    | _ -> Ok ()

let tunnel_token_file_errors =
  [ ("missing", "missing token file");
    ("open", "opening private token file");
    ("remove", "removing one-use token file") ]

(* run_ssh_proxy stdin: detached blocking reader thread named
   ssh-stdin, 16KiB buffer, Interrupted retried, duplex 64KiB;
   peer EOF must surface even while stdin stays open; input
   completion still awaits relay. OpenSSH owns auth/host-key/
   stdio bytes. *)
let tunnel_stdin_reader_plan =
  [ "thread_name=ssh-stdin"; "buffer=16384"; "duplex=65536";
    "interrupted_retried"; "peer_eof_surfaces_with_stdin_open";
    "input_done_still_awaits_relay" ]

(* safe_tunnel_error: only HTTP status surfaces; ConnectBlocked
   collapses to Rejected; everything else is the generic line.
   Peer close reasons never reach diagnostics. *)
let tunnel_safe_error = function
  | Tunnel_setup_failed (Tunnel_rejected status) ->
      tunnel_setup_error_to_string (Tunnel_rejected status)
  | Tunnel_setup_failed (Tunnel_connect_blocked status) ->
      tunnel_setup_error_to_string (Tunnel_rejected status)
  | Tunnel_setup_failed Tunnel_timeout ->
      tunnel_setup_error_to_string Tunnel_timeout
  | Tunnel_setup_failed (Tunnel_upgrade_rejected status) ->
      tunnel_setup_error_to_string (Tunnel_upgrade_rejected status)
  | Tunnel_transport_failed _ -> "SSH tunnel stream failed"
  | Tunnel_admitted _ -> ""

(* ================================================================== *)
(* 3. OTEL trace websocket bridge (otel-trace-websocket)              *)
(* ================================================================== *)

let trace_ws_channel_capacity = 1024
let trace_ws_max_frame_bytes = 4 * 1024 * 1024
let trace_ws_otlp_bind = "127.0.0.1:0"
let trace_ws_otlp_route = "/v1/traces"
let trace_ws_route = "/"

(* start(): strip ws://, parse SocketAddr (IP:PORT only, no
   hostname/path), bind websocket listener first, then loopback
   OTLP receiver on ephemeral port; both bound before return so
   startup reports conflicts. Exporter endpoint is the OTLP
   receiver's /v1/traces for JSON trace export. *)
let trace_ws_parse_listen_url url =
  if not (starts_with url "ws://") then
    Error (Printf.sprintf "unsupported --otel-trace-listen URL '%s'" url)
  else
    let rest = String.sub url 5 (String.length url - 5) in
    let invalid =
      Error
        (Printf.sprintf
           "invalid --otel-trace-listen URL '%s'; expected 'ws://IP:PORT'" url)
    in
    (* SocketAddr: IPv4 a.b.c.d:port or [v6]:port.  Port
       and octet parses are overflow-safe: an over-long
       digit string is the invalid wording, not a crash. *)
    let parse_port s =
      if s <> "" && all_chars s is_digit then
        match int_of_string_opt s with
        | Some p when p <= 65_535 -> Some p
        | _ -> None
      else None
    in
    (* Ipv6Addr: hex groups with at most one "::", exactly
       8 groups uncompressed, optional embedded IPv4 tail
       counting as two groups, optional zone is rejected
       by SocketAddr parsing. *)
    let ipv6_ok host =
      let hex_group g =
        g <> "" && String.length g <= 4
        && all_chars g (fun c ->
               is_digit c
               || (c >= 'a' && c <= 'f')
               || (c >= 'A' && c <= 'F'))
      in
      let ipv4_tail_ok g =
        let octets = String.split_on_char '.' g in
        List.length octets = 4
        && List.for_all
             (fun o ->
               o <> "" && all_chars o is_digit
               && (String.length o = 1 || o.[0] <> '0')
               && (match int_of_string_opt o with
                   | Some v -> v <= 255
                   | None -> false))
             octets
      in
      let side_groups side =
        if side = "" then Some 0
        else
          let groups = String.split_on_char ':' side in
          let rec go count = function
            | [] -> Some count
            | [ last ] when String.contains last '.' ->
                if ipv4_tail_ok last then Some (count + 2) else None
            | g :: rest ->
                if hex_group g then go (count + 1) rest else None
          in
          go 0 groups
      in
      let rec find_double i =
        if i + 1 >= String.length host then None
        else if host.[i] = ':' && host.[i + 1] = ':' then Some i
        else find_double (i + 1)
      in
      match find_double 0 with
      | Some i ->
          let left = String.sub host 0 i in
          let right =
            String.sub host (i + 2) (String.length host - i - 2)
          in
          if contains_sub right "::" then false
          else
            (match (side_groups left, side_groups right) with
             | Some l, Some r -> l + r <= 7
             | _ -> false)
      | None -> side_groups host = Some 8
    in
    if starts_with rest "[" then
      match String.index_opt rest ']' with
      | Some close
        when close + 1 < String.length rest && rest.[close + 1] = ':' -> (
          let host = String.sub rest 1 (close - 1) in
          let port_s =
            String.sub rest (close + 2) (String.length rest - close - 2)
          in
          match parse_port port_s with
          | Some port when ipv6_ok host -> Ok (host, port)
          | _ -> invalid)
      | _ -> invalid
    else
      match String.rindex_opt rest ':' with
      | None -> invalid
      | Some colon -> (
          let host = String.sub rest 0 colon in
          let port_s =
            String.sub rest (colon + 1) (String.length rest - colon - 1)
          in
          let octets = String.split_on_char '.' host in
          let ipv4_ok =
            List.length octets = 4
            && List.for_all
                 (fun o ->
                   o <> "" && all_chars o is_digit
                   && (String.length o = 1 || o.[0] <> '0')
                   && (match int_of_string_opt o with
                       | Some v -> v <= 255
                       | None -> false))
                 octets
          in
          match parse_port port_s with
          | Some port when ipv4_ok -> Ok (host, port)
          | _ -> invalid)

let trace_ws_start_plan =
  [ "parse_ws_socket_addr"; "bind_websocket_listener";
    "read_websocket_local_addr"; "bind_otlp_loopback_ephemeral";
    "read_otlp_local_addr"; "broadcast_channel_1024";
    "spawn_otlp_router_post_v1_traces"; "spawn_websocket_router_root_any";
    "log_both_listeners" ]

let trace_ws_bind_errors =
  [ ("websocket_bind", "failed to bind OTEL trace websocket to {addr}");
    ("websocket_addr", "failed to read OTEL trace websocket listen address");
    ("otlp_bind", "failed to bind loopback OTLP trace receiver");
    ("otlp_addr", "failed to read OTLP trace receiver listen address") ]

let trace_ws_exporter_endpoint otlp_addr =
  Printf.sprintf "http://%s/v1/traces" otlp_addr

(* Origin middleware: any Origin header -> 403 before upgrade
   (browser drive-by protection); otherwise pass through. *)
let trace_ws_origin_verdict ~has_origin =
  if has_origin then Error 403 else Ok ()

let trace_ws_origin_log = "rejecting OTEL trace websocket request with Origin header"

(* receive_otlp_trace_batch: broadcast send result ignored (no
   subscribers is fine), always 200 {} application/json. *)
let trace_ws_receive_response = (200, "application/json", "{}")

(* Broadcast ring model: capacity 1024, lagging receivers skip
   overwritten batches and learn the skipped count; senders
   never block; disconnected clients lose batches. *)
type trace_broadcast = {
  tb_capacity : int;
  mutable tb_next_seq : int;
  mutable tb_batches : (int * string) list; (* newest first *)
}

let trace_broadcast_create () =
  { tb_capacity = trace_ws_channel_capacity; tb_next_seq = 0; tb_batches = [] }

let trace_broadcast_send bus batch =
  let seq = bus.tb_next_seq in
  bus.tb_next_seq <- seq + 1;
  bus.tb_batches <- (seq, batch) :: bus.tb_batches;
  if List.length bus.tb_batches > bus.tb_capacity then
    bus.tb_batches <-
      List.filter (fun (s, _) -> s > seq - bus.tb_capacity) bus.tb_batches;
  seq

(* Receiver cursor: next seq to read. Lagged n when the cursor
   fell behind the retained window. *)
let trace_broadcast_recv bus cursor =
  let oldest_retained = bus.tb_next_seq - List.length bus.tb_batches in
  if cursor < oldest_retained then
    `Lagged (oldest_retained - cursor, oldest_retained)
  else if cursor >= bus.tb_next_seq then `Empty
  else
    match List.assoc_opt cursor bus.tb_batches with
    | Some batch -> `Batch (batch, cursor + 1)
    | None -> `Empty

(* Upgrade caps: max frame and max message both 4MiB. *)
let trace_ws_upgrade_caps = (trace_ws_max_frame_bytes, trace_ws_max_frame_bytes)

(* stream_trace_batches loop decisions: Close/None breaks;
   Ping/Pong/Binary/Text ignored; reader error breaks; batch
   sent as Binary, writer error breaks; Lagged warns and
   continues; Closed breaks. *)
type trace_ws_stream_event =
  | Trace_in_close
  | Trace_in_none
  | Trace_in_ping
  | Trace_in_pong
  | Trace_in_binary
  | Trace_in_text
  | Trace_in_error
  | Trace_out_batch
  | Trace_out_writer_error
  | Trace_out_lagged of int
  | Trace_out_closed

let trace_ws_stream_step = function
  | Trace_in_close | Trace_in_none -> `Break
  | Trace_in_ping | Trace_in_pong | Trace_in_binary | Trace_in_text ->
      `Continue
  | Trace_in_error -> `Break_warn "OTEL trace websocket reader failed"
  | Trace_out_batch -> `Send_binary
  | Trace_out_writer_error -> `Break_warn "OTEL trace websocket writer failed"
  | Trace_out_lagged _ -> `Continue_warn "OTEL trace websocket client lagged"
  | Trace_out_closed -> `Break

let trace_ws_logs =
  [ "OTLP trace receiver listening on http://{addr}";
    "OTEL trace websocket listening on ws://{addr}";
    "OTEL trace websocket client connected" ]

(* wait_for_failure: first listener task to stop decides;
   empty JoinSet and task failure have distinct contexts.
   Dropping the bridge aborts listeners without draining;
   callers flush the trace provider before dropping. *)
let trace_ws_wait_errors =
  [ ("no_tasks", "OTEL trace websocket server tasks stopped");
    ("task_failed", "OTEL trace websocket server task failed");
    ("otlp_failed", "OTLP trace receiver failed");
    ("websocket_failed", "OTEL trace websocket listener failed") ]

let trace_ws_drop_semantics =
  [ "abort_listeners"; "no_drain_queued_batches";
    "caller_flushes_provider_before_drop"; "best_effort_forwarding" ]
