(* Unit-test transcription round 20 (appserver line):
   duplicate envelope struct fields, semantic 1:1 from
   upstream app-server-protocol/src/rpc.rs (the four
   JSONRPCMessage variant structs and their known fields:
   Request { id, method, params, trace }, Notification
   { method, params }, Response { id, result }, Error
   { error, id }, JSONRPCErrorError { code, data,
   message }), protocol/src/protocol.rs (W3cTraceContext
   { traceparent, tracestate }) and serde derive
   Deserialize for structs (a duplicated known field is
   a duplicate-field error for that struct; unknown
   fields are skipped, so duplicated unknown fields
   never block a variant), with the untagged variant
   order Request, Notification, Response, Error from
   round 19.  This closes the envelope arm registered
   as implementation detail in round 17.

   Fall-through consequences transcribed here:
   - Duplicate id or trace: Request fails, a
     string-method line decodes as the log-only
     Notification (id/trace unknown there) -- no
     execution, no response, no side effect.
   - Duplicate method or params: Request and
     Notification both fail; the line can still decode
     as Response (id + result, method/params unknown)
     or Error (id + well-formed error), else it drops.
   - Duplicate result or error with id + method: both
     are unknown to Request, so the request executes;
     without a method, duplicate result fails Response
     (Error may still carry it) and duplicate error
     fails Error (the line drops).
   - Duplicate traceparent/tracestate inside trace
     fails W3cTraceContext, hence Request, hence
     Notification; duplicated unknown trace fields are
     skipped and keep the Request.  Duplicate
     code/data/message inside error fails Error;
     duplicated unknown error fields are skipped.
   - Duplicated unknown envelope fields never block
     any variant, and an escaped spelling of a known
     key ("i\u0064") is the same field after decoding.
   - Duplicates inside params/result/data values stay
     serde_json::Value map inserts: last value wins
     (round 17), normalized before typed decode,
     guards and side effects.

   Lion four-class: pure semantic = the known-field
   tables, duplicate predicate and classify decision
   below (production classify lives in the round-19
   envelope module, extended with these arms); mock
   IO = in-process dispatch probes in codex_selftest.ml
   through the production transport parse entry
   (fs/writeFile, command/exec and config/value/write
   side effects after a fall-through, thread/list
   response presence, initialized arms, params-inner
   last-wins persistence); blocked = live backends
   behind those arms and the 14 native census arms
   (13 windows / 1 macOS, cfg re-audited this round,
   none fake-converted); implementation detail =
   none new (the round-17 envelope registration is
   closed by this round).  ococ overlap: lib/json.ml
   accessor shape only, registered, not linked. *)

module J = Codex_json
module EF = Codex_appserver_unit_envelope_fallthrough_value_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/rpc.rs";
    "protocol/src/protocol.rs (W3cTraceContext)";
    "serde derive Deserialize (duplicate known field)";
    "app-server-transport/src/transport/mod.rs";
  ]

(* Known fields per variant struct, declaration order. *)
let request_known_fields = [ "id"; "method"; "params"; "trace" ]
let notification_known_fields = [ "method"; "params" ]
let response_known_fields = [ "id"; "result" ]
let error_known_fields = [ "error"; "id" ]
let error_object_known_fields = [ "code"; "data"; "message" ]
let trace_known_fields = [ "traceparent"; "tracestate" ]

let field_count key = function
  | J.Object fields ->
      List.fold_left
        (fun n (k, _) -> if k = key then n + 1 else n)
        0 fields
  | _ -> 0

(* A duplicated known field fails that struct's decode;
   duplicated unknown fields are skipped by derive. *)
let has_duplicate_known_field known_fields json =
  List.exists (fun key -> field_count key json > 1) known_fields

(* Production classify decision (round-19 envelope
   module, duplicate arms included). *)
let classify_envelope = EF.classify_envelope
