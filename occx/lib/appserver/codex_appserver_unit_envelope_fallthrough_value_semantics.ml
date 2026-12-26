(* Unit-test transcription round 19 (appserver line):
   JSON-RPC envelope untagged fall-through + raw string
   byte arms, semantic 1:1 from upstream
   app-server-protocol/src/rpc.rs (#[serde(untagged)]
   JSONRPCMessage { Request, Notification, Response,
   Error } tried in declaration order; JSONRPCRequest
   { id: RequestId, method: String, params:
   Option<Value> default, trace: Option<W3cTraceContext>
   default }; RequestId untagged { String(String),
   Integer(i64) }; JSONRPCNotification { method, params };
   JSONRPCResponse { id, result }; JSONRPCError
   { error: { code: i64, data: Option<Value> default,
   message: String }, id }; unknown envelope fields are
   ignored by every variant), protocol/src/protocol.rs
   (W3cTraceContext { traceparent: Option<String>
   default, tracestate: Option<String> default }) and
   app-server-transport transport/mod.rs
   (parse_incoming_message is serde_json::from_str into
   JSONRPCMessage; a line failing every variant is
   dropped, and process_notification is log-only, so a
   request-shaped line that falls through to
   Notification neither executes nor answers) plus
   transport/stdio.rs (stdin lines() yields String, so
   invalid UTF-8 never reaches serde_json).

   Fall-through consequences transcribed here:
   - A malformed trace (non-object, or traceparent /
     tracestate present and neither string nor null)
     fails the Request variant only: with a string
     method the line decodes as Notification (id and
     trace ignored) and is log-only -- no execution, no
     response, no side effect.  trace null / absent /
     {} / string-or-null fields / unknown trace fields
     keep the Request.
   - An id that is neither a string nor an i64 integer
     (bool, null, float text, u64 above i64::MAX,
     array, object) likewise falls through to
     Notification when method is a string, and drops
     the line otherwise (Response/Error need the id).
     i64::MIN / i64::MAX and string ids stay Request.
   - A non-string method fails Request and
     Notification; with a valid id the line can still
     decode as Response (result present, any value
     including null) or Error (well-formed error
     object), Response winning when both are present;
     a malformed error object (code not i64, message
     not a string, error not an object) drops the line
     unless result carries it as Response.
   - Raw string bytes must be valid UTF-8 (no overlong
     forms, no UTF-8-encoded surrogates, nothing above
     U+10FFFF, no truncated or lone continuation
     bytes) in values and keys alike; valid multibyte
     text and \u escapes (including surrogate pairs)
     decode normally.  A leading BOM, lone-surrogate
     escapes, unescaped control characters, invalid
     escapes and trailing characters already failed
     the parse and stay dropped.

   Lion four-class: pure semantic = the classify /
   trace / id / error / utf8 decisions below; mock IO =
   in-process dispatch probes in codex_selftest.ml
   (fs/writeFile, command/exec and config/value/write
   side effects after a fall-through, thread/list
   response presence, initialized arms, config
   persistence of multibyte values); blocked = live
   backends behind those arms, the stdio reader
   breaking the connection on an invalid-UTF-8 line
   (here the line drops and the connection survives,
   registered not fake-fixed), the private-number
   object as a literal id, and the 14 native census
   arms (13 windows / 1 macOS, cfg re-audited this
   round, none fake-converted); implementation detail
   = duplicate envelope struct fields still collapse
   last-wins where upstream untagged struct decode
   would fall through/drop (registered round 17).
   ococ overlap: lib/json.ml accessor shape only,
   registered, not linked. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/rpc.rs";
    "protocol/src/protocol.rs (W3cTraceContext)";
    "app-server-transport/src/transport/mod.rs";
    "app-server-transport/src/transport/stdio.rs";
  ]

(* ================= field predicates ================= *)

(* RequestId: String(String) | Integer(i64).  The wire
   number text must be a plain i64 (float/exponent text
   and u64 above i64::MAX fail both arms). *)
let request_id_valid = function
  | J.String _ -> true
  | J.Number text -> (
      try
        ignore (Int64.of_string text);
        (* Int64.of_string also accepts 0x/0o/0b and
           underscores, which JSON number grammar
           already excluded from the wire text *)
        true
      with _ -> false)
  | _ -> false

(* Option<W3cTraceContext>: absent and null are None;
   an object whose traceparent/tracestate are absent,
   null or strings is Some; unknown fields ignored. *)
let trace_valid = function
  | None | Some J.Null -> true
  | Some (J.Object fields) ->
      (* duplicate known trace field fails the struct
         (unit round 20); unknown duplicates skipped *)
      let count key =
        List.fold_left
          (fun n (k, _) -> if k = key then n + 1 else n)
          0 fields
      in
      count "traceparent" <= 1 && count "tracestate" <= 1
      && List.for_all
           (fun (key, value) ->
             if key = "traceparent" || key = "tracestate" then
               match value with J.String _ | J.Null -> true | _ -> false
             else true)
           fields
  | Some _ -> false

(* JSONRPCErrorError: code i64, message String, data
   any Value or absent; unknown fields ignored. *)
let error_object_valid = function
  | J.Object fields as e ->
      (* duplicate code/data/message fails the struct
         (unit round 20); unknown duplicates skipped *)
      let count key =
        List.fold_left
          (fun n (k, _) -> if k = key then n + 1 else n)
          0 fields
      in
      count "code" <= 1 && count "data" <= 1 && count "message" <= 1
      &&
      (match J.find "code" e with
      | Some (J.Number text) -> (
          try
            ignore (Int64.of_string text);
            true
          with _ -> false)
      | _ -> false)
      && (match J.find "message" e with
         | Some (J.String _) -> true
         | _ -> false)
  | _ -> false

(* ================= untagged classification ================= *)

type envelope_class =
  | Request
  | Notification
  | Response
  | Error_message
  | Dropped

(* Variant order Request, Notification, Response,
   Error; the first variant whose required fields all
   decode wins, unknown fields never block a variant. *)
let classify_envelope json =
  match json with
  | J.Object _ ->
      let id_valid =
        match J.find "id" json with
        | Some id -> request_id_valid id
        | None -> false
      in
      let method_valid =
        match J.find "method" json with
        | Some (J.String _) -> true
        | _ -> false
      in
      (* duplicate known field fails that variant only
         (unit round 20, serde derive struct decode);
         duplicated unknown fields are skipped *)
      let count key =
        match json with
        | J.Object fields ->
            List.fold_left
              (fun n (k, _) -> if k = key then n + 1 else n)
              0 fields
        | _ -> 0
      in
      let no_dup keys = List.for_all (fun k -> count k <= 1) keys in
      if
        id_valid && method_valid && trace_valid (J.find "trace" json)
        && no_dup [ "id"; "method"; "params"; "trace" ]
      then Request
      else if method_valid && no_dup [ "method"; "params" ] then
        Notification
      else if
        id_valid && J.find "result" json <> None
        && no_dup [ "id"; "result" ]
      then Response
      else if
        id_valid && no_dup [ "error"; "id" ]
        &&
        match J.find "error" json with
        | Some e -> error_object_valid e
        | None -> false
      then Error_message
      else Dropped
  | _ -> Dropped

(* ================= strict UTF-8 ================= *)

(* Production validator lives in codex_json (the
   parser rejects the line before any decode); the
   pure arms pin it through this alias. *)
let valid_utf8 = J.valid_utf8
