(* Completeness deepening round 78 (2026-12-26): codex-api
   endpoint/responses_websocket.rs wrapped-error and
   interrupt-acknowledgement wire strictness execution本体,
   semantic 1:1 at 52baeae.  Upstream shape:
   WrappedWebsocketErrorEvent is a serde derive — kind is a
   required String, status is Option<u16> with status_code as
   alias, error is Option<WrappedWebsocketError> (code/message
   Option<String>, headers Option<Value>), top-level headers
   is Option<JsonMap>; duplicate known fields (including
   status+status_code together) fail the whole frame, unknown
   fields are ignored, and only kind="error" maps.  Mapping:
   connection-limit / previous-response codes become Retryable
   ahead of any status, otherwise StatusCode::from_u16
   (100..=999) gates a Transport Http error and success
   statuses map to None.  Retry-After candidates are
   error.headers (only when an object) then top-level headers,
   converted through json_headers_to_http_headers over a
   BTreeMap source (exact duplicates last-wins, sorted
   iteration, serde Number Display).  InterruptAcknowledgement
   requires a String response_id.  Earlier rounds left
   Codex_responses_websocket fail-open: it read the frame as a
   lenient Value (duplicate known fields last-wins, status and
   status_code both read with status preferred, wrong-typed
   code/message/error/headers masked to absent so a bad shape
   still mapped, float/negative/over-u16 status masked, and
   600..=999 statuses dropped); the header conversion read
   case-variant duplicates in wire order and printed raw
   number spellings.  All fixed in Codex_responses_websocket
   and both json_headers_to_http_headers copies; this module
   executes them with negative probes.  Upstream leniency is
   preserved where it exists: unknown fields at every level,
   null Option fields, a non-object error.headers (skipped as
   a retry candidate, not a decode failure), and an empty
   server message kept verbatim.  Overlap registered only:
   the two header-conversion copies above; nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module W = Codex_responses_websocket
module E = Codex_api_error
module S = Codex_sse
module J = Codex_json

let map payload = W.map_wrapped_websocket_error_event ~now_epoch_ms:0L payload

let retryable payload =
  match map payload with
  | Some (E.Retryable { message; retry_after_seconds }) ->
      Some (message, retry_after_seconds)
  | _ -> None

let retryable_message payload = Option.map fst (retryable payload)
let retryable_ra payload = Option.bind (retryable payload) snd

let api_status payload =
  match map payload with
  | Some (E.Transport_http { status; _ }) -> Some status
  | _ -> None

let limit_code = W.websocket_connection_limit_reached_code
let limit_msg = W.websocket_connection_limit_reached_message
let prev_code = W.previous_response_not_found_code
let prev_msg = W.previous_response_not_found_message

let with_code code extra =
  Printf.sprintf "{\"type\":\"error\",\"error\":{\"code\":\"%s\"}%s}" code
    extra

(* ---------- A: frame gate / kind ---------- *)

let gate_probes =
  [
    ("invalid json dropped", map "not json" = None);
    ("empty payload dropped", map "" = None);
    ( "trailing characters dropped",
      map "{\"type\":\"error\",\"status\":429} x" = None );
    ("array payload dropped", map "[{\"type\":\"error\"}]" = None);
    ("string payload dropped", map "\"error\"" = None);
    ("number payload dropped", map "429" = None);
    ("null payload dropped", map "null" = None);
    ("bool payload dropped", map "true" = None);
    ("missing kind dropped", map "{\"status\":429}" = None);
    ("null kind dropped", map "{\"type\":null,\"status\":429}" = None);
    ("numeric kind dropped", map "{\"type\":1,\"status\":429}" = None);
    ("bool kind dropped", map "{\"type\":true,\"status\":429}" = None);
    ("object kind dropped", map "{\"type\":{},\"status\":429}" = None);
    ("array kind dropped", map "{\"type\":[],\"status\":429}" = None);
    ( "non-error kind dropped",
      map "{\"type\":\"response.created\",\"status\":429}" = None );
    ("kind case sensitive", map "{\"type\":\"Error\",\"status\":429}" = None);
    ("kind trailing space", map "{\"type\":\"error \",\"status\":429}" = None);
    ("empty kind dropped", map "{\"type\":\"\",\"status\":429}" = None);
    ( "duplicate kind fails",
      map "{\"type\":\"error\",\"type\":\"error\",\"status\":429}" = None );
    ( "duplicate kind other first fails",
      map "{\"type\":\"x\",\"type\":\"error\",\"status\":429}" = None );
    ( "whitespace padded frame accepted",
      api_status "  {\"type\":\"error\",\"status\":429}\n" = Some 429 );
    ( "unknown top fields ignored",
      api_status "{\"type\":\"error\",\"status\":429,\"x\":{\"y\":[1,null]}}"
      = Some 429 );
    ( "duplicate unknown top fields ignored",
      api_status "{\"type\":\"error\",\"x\":1,\"x\":2,\"status\":429}"
      = Some 429 );
  ]

(* ---------- B: status Option<u16> + alias ---------- *)

let status_probes =
  [
    ("status carried", api_status "{\"type\":\"error\",\"status\":429}" = Some 429);
    ( "status_code alias carried",
      api_status "{\"type\":\"error\",\"status_code\":503}" = Some 503 );
    ( "status and alias together fail",
      map "{\"type\":\"error\",\"status\":429,\"status_code\":503}" = None );
    ( "alias and status together fail",
      map "{\"type\":\"error\",\"status_code\":503,\"status\":429}" = None );
    ( "duplicate status fails",
      map "{\"type\":\"error\",\"status\":429,\"status\":503}" = None );
    ( "duplicate alias fails",
      map "{\"type\":\"error\",\"status_code\":429,\"status_code\":503}"
      = None );
    ("status null absent", map "{\"type\":\"error\",\"status\":null}" = None);
    ( "alias null absent",
      map "{\"type\":\"error\",\"status_code\":null}" = None );
    ( "status null with code maps",
      retryable_message
        "{\"type\":\"error\",\"status\":null,\"error\":{\"code\":\"previous_response_not_found\"}}"
      = Some prev_msg );
    ( "float status fails frame",
      map
        "{\"type\":\"error\",\"status\":429.0,\"error\":{\"code\":\"previous_response_not_found\"}}"
      = None );
    ( "exponent status fails frame",
      map "{\"type\":\"error\",\"status\":4.29e2}" = None );
    ( "negative status fails frame",
      map
        "{\"type\":\"error\",\"status\":-429,\"error\":{\"code\":\"previous_response_not_found\"}}"
      = None );
    ( "string status fails frame",
      map "{\"type\":\"error\",\"status\":\"429\"}" = None );
    ( "bool status fails frame",
      map "{\"type\":\"error\",\"status\":true}" = None );
    ( "object status fails frame",
      map "{\"type\":\"error\",\"status\":{}}" = None );
    ( "array status fails frame",
      map "{\"type\":\"error\",\"status\":[429]}" = None );
    ( "over u16 status fails frame",
      map
        "{\"type\":\"error\",\"status\":65536,\"error\":{\"code\":\"previous_response_not_found\"}}"
      = None );
    ( "huge status fails frame",
      map "{\"type\":\"error\",\"status\":99999999999999999999}" = None );
    ( "u16 max parses but unmapped",
      map "{\"type\":\"error\",\"status\":65535}" = None );
    ( "leading zero status invalid json",
      map "{\"type\":\"error\",\"status\":0429}" = None );
    ( "plus status invalid json",
      map "{\"type\":\"error\",\"status\":+429}" = None );
    ( "hex status invalid json",
      map "{\"type\":\"error\",\"status\":0x1ad}" = None );
    ( "bad alias fails despite code",
      map
        "{\"type\":\"error\",\"status_code\":\"429\",\"error\":{\"code\":\"websocket_connection_limit_reached\"}}"
      = None );
  ]

(* ---------- C: error struct shapes ---------- *)

let error_probes =
  [
    ( "error null with status maps",
      api_status "{\"type\":\"error\",\"status\":429,\"error\":null}"
      = Some 429 );
    ( "error string fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":\"boom\"}" = None );
    ( "error number fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":7}" = None );
    ( "error bool fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":true}" = None );
    ( "error array fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":[]}" = None );
    ( "duplicate error fails",
      map
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\"},\"error\":{}}"
      = None );
    ( "code number fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":7}}" = None );
    ( "code bool fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":true}}"
      = None );
    ( "code object fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":{}}}" = None );
    ( "code array fails frame",
      map "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":[]}}" = None );
    ( "code null falls to status",
      api_status "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":null}}"
      = Some 429 );
    ( "message number fails frame",
      map
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"message\":7}}"
      = None );
    ( "message object fails frame",
      map
        "{\"type\":\"error\",\"status\":429,\"error\":{\"message\":{}}}"
      = None );
    ( "message null uses fallback",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"message\":null}}"
      = Some prev_msg );
    ( "empty message kept verbatim",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"message\":\"\"}}"
      = Some "" );
    ( "server message kept verbatim",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"websocket_connection_limit_reached\",\"message\":\"slow down\"}}"
      = Some "slow down" );
    ( "duplicate code fails",
      map
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"code\":\"x\"}}"
      = None );
    ( "duplicate message fails",
      map
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"message\":\"a\",\"message\":\"b\"}}"
      = None );
    ( "duplicate error headers fails",
      map
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"headers\":{},\"headers\":{}}}"
      = None );
    ( "unknown error fields ignored",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"type\":\"x\",\"resets_at\":1738888888,\"plan_type\":\"pro\"}}"
      = Some prev_msg );
    ( "duplicate unknown error fields ignored",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"x\":1,\"x\":2}}"
      = Some prev_msg );
    ( "error headers any value decodes",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"headers\":\"invalid\"}}"
      = Some prev_msg );
    ( "error headers array decodes",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"headers\":[1]}}"
      = Some prev_msg );
    ( "error headers null decodes",
      retryable_message
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"headers\":null}}"
      = Some prev_msg );
    ( "code case sensitive falls to status",
      api_status
        "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":\"Previous_Response_Not_Found\"}}"
      = Some 429 );
    ( "code trailing space falls to status",
      api_status
        "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":\"previous_response_not_found \"}}"
      = Some 429 );
    ( "unknown code falls to status",
      api_status
        "{\"type\":\"error\",\"status\":400,\"error\":{\"code\":\"context_length_exceeded\"}}"
      = Some 400 );
    ( "unknown code without status unmapped",
      map "{\"type\":\"error\",\"error\":{\"code\":\"usage_limit_reached\"}}"
      = None );
  ]

(* ---------- D: top-level headers shape ---------- *)

let headers_shape_probes =
  [
    ( "headers null with status maps",
      api_status "{\"type\":\"error\",\"status\":429,\"headers\":null}"
      = Some 429 );
    ( "headers string fails frame",
      map
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\"},\"headers\":\"x\"}"
      = None );
    ( "headers array fails frame",
      map "{\"type\":\"error\",\"status\":429,\"headers\":[]}" = None );
    ( "headers number fails frame",
      map "{\"type\":\"error\",\"status\":429,\"headers\":7}" = None );
    ( "headers bool fails frame",
      map "{\"type\":\"error\",\"status\":429,\"headers\":true}" = None );
    ( "duplicate headers fails",
      map "{\"type\":\"error\",\"status\":429,\"headers\":{},\"headers\":{}}"
      = None );
    ( "headers object values any shape",
      api_status
        "{\"type\":\"error\",\"status\":429,\"headers\":{\"x-a\":{\"nested\":1},\"x-b\":[1],\"x-c\":null}}"
      = Some 429 );
    ( "duplicate keys inside headers last wins",
      retryable_ra
        "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\"},\"headers\":{\"retry-after\":\"5\",\"retry-after\":\"30\"}}"
      = Some 30.0 );
  ]

(* ---------- E: mapping precedence / status range ---------- *)

let mapping_probes =
  [
    ( "limit code fallback message",
      retryable_message (with_code limit_code "") = Some limit_msg );
    ( "previous code fallback message",
      retryable_message (with_code prev_code "") = Some prev_msg );
    ( "code wins over success status",
      retryable_message
        "{\"type\":\"error\",\"status\":200,\"error\":{\"code\":\"previous_response_not_found\"}}"
      = Some prev_msg );
    ( "code wins over low status",
      retryable_message
        "{\"type\":\"error\",\"status\":99,\"error\":{\"code\":\"previous_response_not_found\"}}"
      = Some prev_msg );
    ( "code wins over unmapped status",
      retryable_message
        "{\"type\":\"error\",\"status\":1000,\"error\":{\"code\":\"websocket_connection_limit_reached\"}}"
      = Some limit_msg );
    ("status 100 maps", api_status "{\"type\":\"error\",\"status\":100}" = Some 100);
    ("status 199 maps", api_status "{\"type\":\"error\",\"status\":199}" = Some 199);
    ("status 200 success unmapped", map "{\"type\":\"error\",\"status\":200}" = None);
    ("status 204 success unmapped", map "{\"type\":\"error\",\"status\":204}" = None);
    ("status 299 success unmapped", map "{\"type\":\"error\",\"status\":299}" = None);
    ("status 300 maps", api_status "{\"type\":\"error\",\"status\":300}" = Some 300);
    ("status 599 maps", api_status "{\"type\":\"error\",\"status\":599}" = Some 599);
    ("status 600 maps", api_status "{\"type\":\"error\",\"status\":600}" = Some 600);
    ("status 999 maps", api_status "{\"type\":\"error\",\"status\":999}" = Some 999);
    ("status 1000 unmapped", map "{\"type\":\"error\",\"status\":1000}" = None);
    ("status 99 unmapped", map "{\"type\":\"error\",\"status\":99}" = None);
    ("status 0 unmapped", map "{\"type\":\"error\",\"status\":0}" = None);
    ( "api message is original payload",
      let payload = "{\"type\":\"error\",\"status\":429,\"error\":{\"code\":\"x\"}}"
      in
      match map payload with
      | Some (E.Transport_http { status = 429; body; _ }) ->
          body = Some payload
      | _ -> false );
    ( "no status no code unmapped",
      map "{\"type\":\"error\",\"error\":{\"message\":\"boom\"}}" = None );
    ( "parse event carries status",
      match
        W.parse_wrapped_websocket_error_event
          "{\"type\":\"error\",\"status_code\":503,\"error\":{\"code\":\"x\"}}"
      with
      | Some e -> e.W.wrapped_status = Some 503
      | None -> false );
    ( "parse event non-error none",
      W.parse_wrapped_websocket_error_event "{\"type\":\"x\",\"status\":429}"
      = None );
  ]

(* ---------- F: retry-after candidates / header conversion ---------- *)

let retry_probes =
  let code_ra error_headers top_headers =
    retryable_ra
      (Printf.sprintf
         "{\"type\":\"error\",\"error\":{\"code\":\"previous_response_not_found\",\"headers\":%s},\"headers\":%s}"
         error_headers top_headers)
  in
  [
    ("error headers retry-after wins", code_ra "{\"retry-after\":\"5\"}" "{\"retry-after\":\"12\"}" = Some 5.0);
    ("top headers retry-after fallback", code_ra "{}" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("non-object error headers skipped", code_ra "\"invalid\"" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("array error headers skipped", code_ra "[1]" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("null error headers skipped", code_ra "null" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("invalid error retry-after falls through", code_ra "{\"retry-after\":\"abc\"}" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("newline retry-after dropped", code_ra "{\"retry-after\":\"\\n5\\n\"}" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("tab padded retry-after trimmed", code_ra "{\"retry-after\":\"\\t5\\t\"}" "{\"retry-after\":\"12\"}" = Some 5.0);
    ("space padded retry-after trimmed", code_ra "{\"retry-after\":\" 5 \"}" "{}" = Some 5.0);
    ( "case variant duplicates sorted order",
      code_ra "{\"Retry-After\":\"5\",\"retry-after\":\"30\"}" "{}"
      = Some 30.0 );
    ( "case variant duplicates wire order irrelevant",
      code_ra "{\"retry-after\":\"30\",\"Retry-After\":\"5\"}" "{}"
      = Some 30.0 );
    ("numeric retry-after", code_ra "{\"retry-after\":5}" "{}" = Some 5.0);
    ("float retry-after rejected", code_ra "{\"retry-after\":5.0}" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("exponent retry-after rejected", code_ra "{\"retry-after\":5e0}" "{\"retry-after\":\"12\"}" = Some 12.0);
    ("bool retry-after rejected", code_ra "{\"retry-after\":true}" "{}" = None);
    ("null retry-after dropped", code_ra "{\"retry-after\":null}" "{}" = None);
    ("object retry-after dropped", code_ra "{\"retry-after\":{}}" "{}" = None);
    ("zero retry-after", code_ra "{\"retry-after\":\"0\"}" "{}" = Some 0.0);
    ("negative retry-after rejected", code_ra "{\"retry-after\":\"-5\"}" "{}" = None);
    ("huge retry-after rejected", code_ra "{\"retry-after\":\"99999999999999999999999\"}" "{\"retry-after\":\"12\"}" = Some 12.0);
    ( "http date retry-after",
      code_ra "{\"retry-after\":\"Thu, 01 Jan 1970 00:00:10 GMT\"}" "{}"
      = Some 10.0 );
    ("no retry-after anywhere", code_ra "{}" "{}" = None);
    ( "header number respelled",
      S.json_headers_to_http_headers
        (J.obj [ ("x-count", J.Num "1e2") ])
      = [ ("x-count", "100.0") ] );
    ( "header float respelled",
      S.json_headers_to_http_headers
        (J.obj [ ("x-count", J.Num "1.50") ])
      = [ ("x-count", "1.5") ] );
    ( "header minus zero respelled",
      S.json_headers_to_http_headers (J.obj [ ("x-count", J.Num "-0") ])
      = [ ("x-count", "0") ] );
    ( "header bad name and shapes dropped",
      S.json_headers_to_http_headers
        (J.obj
           [
             ("bad name", J.str "v");
             ("x-obj", J.obj []);
             ("x-arr", J.arr []);
             ("x-null", J.null);
             ("x-flag", J.bool false);
           ])
      = [ ("x-flag", "false") ] );
    ( "header newline value dropped",
      S.json_headers_to_http_headers
        (J.obj [ ("x-a", J.str "a\nb"); ("x-b", J.str "ok") ])
      = [ ("x-b", "ok") ] );
    ( "header exact duplicate last wins",
      S.json_headers_to_http_headers
        (J.obj [ ("x-a", J.str "1"); ("x-a", J.str "2") ])
      = [ ("x-a", "2") ] );
  ]

(* ---------- G: interrupt acknowledgement ---------- *)

let interrupt_probes =
  [
    ( "ack valid",
      W.parse_interrupt_acknowledgement
        "{\"type\":\"response.interrupt.accepted\",\"response_id\":\"r1\"}"
      = Some "r1" );
    ( "ack empty id accepted",
      W.parse_interrupt_acknowledgement "{\"response_id\":\"\"}" = Some "" );
    ( "ack unknown fields ignored",
      W.parse_interrupt_acknowledgement
        "{\"response_id\":\"r1\",\"x\":{\"y\":1},\"x\":2}"
      = Some "r1" );
    ("ack missing id fails", W.parse_interrupt_acknowledgement "{}" = None);
    ( "ack null id fails",
      W.parse_interrupt_acknowledgement "{\"response_id\":null}" = None );
    ( "ack numeric id fails",
      W.parse_interrupt_acknowledgement "{\"response_id\":7}" = None );
    ( "ack bool id fails",
      W.parse_interrupt_acknowledgement "{\"response_id\":true}" = None );
    ( "ack object id fails",
      W.parse_interrupt_acknowledgement "{\"response_id\":{}}" = None );
    ( "ack array id fails",
      W.parse_interrupt_acknowledgement "{\"response_id\":[]}" = None );
    ( "ack duplicate id fails",
      W.parse_interrupt_acknowledgement
        "{\"response_id\":\"r1\",\"response_id\":\"r1\"}"
      = None );
    ( "ack duplicate id differing fails",
      W.parse_interrupt_acknowledgement
        "{\"response_id\":\"r1\",\"response_id\":\"r2\"}"
      = None );
    ( "ack array payload fails",
      W.parse_interrupt_acknowledgement "[\"r1\"]" = None );
    ( "ack string payload fails",
      W.parse_interrupt_acknowledgement "\"r1\"" = None );
    ("ack null payload fails", W.parse_interrupt_acknowledgement "null" = None);
    ( "ack trailing characters fail",
      W.parse_interrupt_acknowledgement "{\"response_id\":\"r1\"} x" = None );
    ("ack invalid json fails", W.parse_interrupt_acknowledgement "nope" = None);
    ( "accepted kind recognized",
      W.is_interrupt_acknowledgement "response.interrupt.accepted" );
    ( "failed kind recognized",
      W.is_interrupt_acknowledgement "response.interrupt.failed" );
    ( "other kind not acknowledgement",
      not (W.is_interrupt_acknowledgement "response.interrupt") );
  ]

let probes =
  gate_probes @ status_probes @ error_probes @ headers_shape_probes
  @ mapping_probes @ retry_probes @ interrupt_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
