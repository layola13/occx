(* Responses-over-WebSocket, second-pass execution.
   Replaces the first-pass responses_websocket_stub.
   Upstream: codex-api/src/endpoint/responses_websocket.rs +
   responses_websocket/connector.rs + responses_websocket_probe.rs,
   websocket-client/src/{lib,dialer}.rs, websocket-auth/src/lib.rs,
   core/src/client.rs beta header.
   Reuse: ococ sqrequest --ws mode (RFC 6455 client, NDJSON frame
   contract from lib/responses_ws.ml) is the engine — no opencode
   semantics in the contract; frame shaping/headers/errors are
   codex-transcribed. ococ lib/responses_ws.ml continuation/
   checkpoint logic is opencode-pool-shaped and not carried. *)

module J = Codex_json
module T = Codex_transport

let responses_websockets_v2_beta_header_value =
  "responses_websockets=2026-02-06"

let fragment_size = 1024 * 1024
let receive_batch_size = 32
let upload_read_ahead_bytes = 1024 * 1024
let x_codex_turn_state_header = "x-codex-turn-state"

let x_codex_websocket_max_message_bytes_header =
  "x-codex-websocket-max-message-bytes"

let x_models_etag_header = "x-models-etag"
let x_reasoning_included_header = "x-reasoning-included"
let openai_model_header = "openai-model"

let websocket_connection_limit_reached_code =
  "websocket_connection_limit_reached"

let websocket_connection_limit_reached_message =
  "Responses websocket connection limit reached (60 minutes). Create a new \
   websocket connection to continue."

let previous_response_not_found_code = "previous_response_not_found"

let previous_response_not_found_message =
  "Previous response was not found. Retrying the full request."

let websocket_closed_before_completed_message =
  "websocket closed by server before response.completed"

let unexpected_binary_websocket_event_message =
  "unexpected binary websocket event"

(* Wrapped error frame (type=error with status/status_code):
   connection-limit / previous-response codes become Retryable
   with the server message or the fallback wording; otherwise a
   non-success status becomes an HTTP transport error carrying
   the original payload. Retry-After is read from error.headers
   first, then top-level headers.

   Decode is the upstream serde derive, not a lenient Value
   read (round 78): kind is a required String, status is
   Option<u16> with status_code as its alias (both present, or
   either duplicated, is a duplicate-field error; a float,
   negative, string or over-u16 status fails the whole frame
   instead of being masked to absent), error is
   Option<WrappedWebsocketError> whose code/message are
   Option<String> and headers Option<Value> (a wrong-typed
   code/message or a non-object error fails the frame), and
   top-level headers is Option<JsonMap> (a non-object fails).
   Duplicate known fields fail; unknown fields are ignored at
   every level. Only after that gate does mapping run: the
   code fallback wins over any status, then
   StatusCode::from_u16 accepts 100..=999 (600..=999 included),
   success statuses map to None, and a missing status maps to
   None. *)
type wrapped_websocket_error = {
  wrapped_code : string option;
  wrapped_message : string option;
  wrapped_error_headers : J.t option;
}

type wrapped_websocket_error_event = {
  wrapped_status : int option;
  wrapped_error : wrapped_websocket_error option;
  wrapped_headers : J.t option;
}

(* Option<String> field value: null is None, a string is Some,
   anything else fails the derive. *)
let option_string_field = function
  | J.Null -> Some None
  | J.Str s -> Some (Some s)
  | _ -> None

(* Option<u16>: canonical unsigned spelling only (the JSON
   parser already rejected leading zeros / plus / hex; a sign,
   fraction or exponent is a type error for u16). *)
let option_u16_field = function
  | J.Null -> Some None
  | J.Num n
    when n <> ""
         && String.for_all (fun c -> c >= '0' && c <= '9') n
         && (String.length n = 1 || n.[0] <> '0') -> (
      match int_of_string_opt n with
      | Some v when v <= 65535 -> Some (Some v)
      | _ -> None)
  | _ -> None

let parse_wrapped_websocket_error fields =
  let rec go (code : string option option) (message : string option option)
      (headers : J.t option option) = function
    | [] ->
        Some
          {
            wrapped_code = Option.value code ~default:None;
            wrapped_message = Option.value message ~default:None;
            wrapped_error_headers = Option.value headers ~default:None;
          }
    | (name, value) :: rest -> (
        match name with
        | "code" -> (
            match code with
            | Some _ -> None
            | None -> (
                match option_string_field value with
                | Some v -> go (Some v) message headers rest
                | None -> None))
        | "message" -> (
            match message with
            | Some _ -> None
            | None -> (
                match option_string_field value with
                | Some v -> go code (Some v) headers rest
                | None -> None))
        | "headers" -> (
            match headers with
            | Some _ -> None
            | None ->
                go code message
                  (Some (match value with J.Null -> None | v -> Some v))
                  rest)
        | _ -> go code message headers rest)
  in
  go None None None fields

let parse_wrapped_websocket_error_event payload =
  match J.of_string payload with
  | Error _ -> None
  | Ok (J.Obj fields) ->
      let rec go (kind : string option) (status : int option option)
          (error : wrapped_websocket_error option option)
          (headers : J.t option option) = function
        | [] -> (
            match kind with
            | Some "error" ->
                Some
                  {
                    wrapped_status =
                      Option.value status ~default:None;
                    wrapped_error = Option.value error ~default:None;
                    wrapped_headers =
                      Option.value headers ~default:None;
                  }
            | _ -> None)
        | (name, value) :: rest -> (
            match name with
            | "type" -> (
                match kind with
                | Some _ -> None
                | None -> (
                    match value with
                    | J.Str s -> go (Some s) status error headers rest
                    | _ -> None))
            | "status" | "status_code" -> (
                match status with
                | Some _ -> None
                | None -> (
                    match option_u16_field value with
                    | Some v -> go kind (Some v) error headers rest
                    | None -> None))
            | "error" -> (
                match error with
                | Some _ -> None
                | None -> (
                    match value with
                    | J.Null -> go kind status (Some None) headers rest
                    | J.Obj error_fields -> (
                        match parse_wrapped_websocket_error error_fields with
                        | Some e ->
                            go kind status (Some (Some e)) headers rest
                        | None -> None)
                    | _ -> None))
            | "headers" -> (
                match headers with
                | Some _ -> None
                | None -> (
                    match value with
                    | J.Null -> go kind status error (Some None) rest
                    | J.Obj _ as v ->
                        go kind status error (Some (Some v)) rest
                    | _ -> None))
            | _ -> go kind status error headers rest)
      in
      go None None None None fields
  | Ok _ -> None

let map_wrapped_websocket_error_event ~now_epoch_ms payload =
  match parse_wrapped_websocket_error_event payload with
  | None -> None
  | Some event ->
      let headers_of = function
        | Some h -> Codex_sse.json_headers_to_http_headers h
        | None -> []
      in
      let retry_after_seconds =
        let candidates =
          [
            (match event.wrapped_error with
            | Some e -> (
                match e.wrapped_error_headers with
                | Some (J.Obj _ as h) -> headers_of (Some h)
                | _ -> [])
            | None -> []);
            headers_of event.wrapped_headers;
          ]
        in
        List.find_map
          (fun headers ->
            match
              Codex_retry.retry_after_from_headers ~now_epoch_ms headers
            with
            | Some ra ->
                Some
                  (Int64.to_float
                     (Codex_retry.retry_after_remaining_delay_ms
                        ~now_epoch_ms ra)
                  /. 1000.0)
            | None -> None)
          candidates
      in
      let fallback =
        match event.wrapped_error with
        | Some { wrapped_code = Some c; _ }
          when c = websocket_connection_limit_reached_code ->
            Some websocket_connection_limit_reached_message
        | Some { wrapped_code = Some c; _ }
          when c = previous_response_not_found_code ->
            Some previous_response_not_found_message
        | _ -> None
      in
      (match fallback with
      | Some fallback_message ->
          let message =
            match event.wrapped_error with
            | Some { wrapped_message = Some m; _ } -> m
            | _ -> fallback_message
          in
          Some
            (Codex_api_error.Retryable { message; retry_after_seconds })
      | None -> (
          match event.wrapped_status with
          | Some status when status >= 100 && status <= 999 ->
              if status >= 200 && status < 300 then None
              else
                Some
                  (Codex_api_error.Transport_http
                     {
                       status;
                       headers =
                         Option.map
                           Codex_sse.json_headers_to_http_headers
                           event.wrapped_headers;
                       body = Some payload;
                       retry_after_seconds;
                     })
          | _ -> None))

(* bind_websocket_error: a 400 wrapped frame whose body is a
   cyber-policy terminal error becomes that error; on a reused
   socket only an id bound by this create can authorize
   recovery, so a stale or anonymous refusal keeps the refusal
   but loses fallback/program/usage (unit-test round 19,
   fail-open fix: the ws loop previously surfaced the raw
   payload as a generic API error and never bound or cleared
   the fallback). *)
let bind_websocket_error error ~active ~reused =
  let error =
    match error with
    | Codex_api_error.Transport_http
        { status = 400; body = Some body; _ } -> (
        match J.of_string body with
        | Ok json -> (
            match Codex_api_error.parse_http_provider_error json 400 with
            | Some (Codex_api_error.Cyber_policy _ as cyber) -> cyber
            | _ -> error)
        | Error _ -> error)
    | _ -> error
  in
  match error with
  | Codex_api_error.Cyber_policy ({ context; _ } as cyber)
    when reused
         && (active = None || context.Codex_api_error.response_id <> active)
    ->
      Codex_api_error.Cyber_policy
        {
          cyber with
          context =
            {
              context with
              Codex_api_error.fallback = None;
              resolved_program = None;
              token_usage = None;
            };
        }
  | _ -> error

(* merge_request_headers: provider first, extra replaces,
   default fills only vacant names (case-insensitive). *)
let merge_request_headers provider_headers extra_headers default_headers =
  let replace headers (name, value) =
    List.filter
      (fun (k, _) -> String.lowercase_ascii k <> String.lowercase_ascii name)
      headers
    @ [ (name, value) ]
  in
  let headers = List.fold_left replace provider_headers extra_headers in
  List.fold_left
    (fun acc ((name, _) as pair) ->
      if
        List.exists
          (fun (k, _) ->
            String.lowercase_ascii k = String.lowercase_ascii name)
          acc
      then acc
      else acc @ [ pair ])
    headers default_headers

(* InterruptAcknowledgement derive: response_id is a required
   String (missing, null, wrong-typed or duplicated fails);
   unknown fields are ignored. The stream loop's
   awaiting/identity checks sit on top of this decode. *)
let parse_interrupt_acknowledgement payload =
  match J.of_string payload with
  | Ok (J.Obj fields) ->
      let rec go response_id = function
        | [] -> response_id
        | (name, value) :: rest -> (
            match name with
            | "response_id" -> (
                match response_id with
                | Some _ -> None
                | None -> (
                    match value with
                    | J.Str s -> go (Some s) rest
                    | _ -> None))
            | _ -> go response_id rest)
      in
      go None fields
  | _ -> None

(* Interrupt acknowledgement kinds (response.interrupt kinds). *)
let is_interrupt_acknowledgement kind =
  kind = "response.interrupt.accepted"
  || kind = "response.interrupt.failed"

let responses_websocket_timing_kind = "responsesapi.websocket_timing"
let session_id_client_metadata_key = "session_id"
let thread_id_client_metadata_key = "thread_id"
let turn_id_client_metadata_key = "turn_id"

let ws_stream_request_start_ms_client_metadata_key =
  "x-codex-ws-stream-request-start-ms"

(* websocket-auth: bearer + account headers on the upgrade. *)
let websocket_auth_headers ~token ~account_id =
  let headers =
    match token with
    | Some token -> [ ("authorization", "Bearer " ^ token) ]
    | None -> []
  in
  match account_id with
  | Some id ->
      headers @ [ (Codex_http_client.chatgpt_account_id_header, id) ]
  | None -> headers

let with_openai_beta headers =
  if
    List.exists
      (fun (name, _) -> String.lowercase_ascii name = "openai-beta")
      headers
  then headers
  else headers @ [ ("openai-beta", responses_websockets_v2_beta_header_value) ]

let to_websocket_url url =
  let swap prefix replacement =
    if
      String.length url >= String.length prefix
      && String.sub url 0 (String.length prefix) = prefix
    then
      Some
        (replacement
        ^ String.sub url (String.length prefix)
            (String.length url - String.length prefix))
    else None
  in
  match swap "https://" "wss://" with
  | Some _ as v -> v
  | None -> swap "http://" "ws://"

(* ---------- native dial, sqrequest --ws fallback ---------- *)

type sqrequest_connection = {
  pid : int;
  to_host : Unix.file_descr;
  from_host : Unix.file_descr;
  mutable buffer : string;
}

type ws_connection =
  | Native of Codex_websocket_client.conn
  | Sqrequest of sqrequest_connection

let write_line fd line =
  let s = line ^ "\n" in
  let rec go off =
    if off < String.length s then
      go (off + Unix.write_substring fd s off (String.length s - off))
  in
  go 0

let read_line conn =
  let rec go () =
    match String.index_opt conn.buffer '\n' with
    | Some i ->
        let line = String.sub conn.buffer 0 i in
        conn.buffer <-
          String.sub conn.buffer (i + 1)
            (String.length conn.buffer - i - 1);
        Some line
    | None ->
        let chunk = Bytes.create 16384 in
        (match Unix.read conn.from_host chunk 0 (Bytes.length chunk) with
        | 0 -> None
        | n ->
            conn.buffer <- conn.buffer ^ Bytes.sub_string chunk 0 n;
            go ()
        | exception Unix.Unix_error _ -> None)
  in
  go ()

let connect_sqrequest ~url ~headers =
  match T.find_sqrequest () with
  | None ->
      Error
        (Codex_api_error.Transport
           "sqrequest companion binary not found: place sqrequest \
            (or sqrequest-linux-x64) next to the codex executable, \
            put it on PATH, or set OCCX_SQREQUEST_PATH to its path")
  | Some prog -> (
      match to_websocket_url url with
      | None ->
          Error
            (Codex_api_error.Transport
               (Printf.sprintf "failed to build websocket URL: %s" url))
      | Some ws_url ->
          let stdin_r, stdin_w = Unix.pipe () in
          let stdout_r, stdout_w = Unix.pipe () in
          List.iter Unix.set_close_on_exec [ stdin_w; stdout_r ];
          let pid =
            Unix.create_process prog [| prog; "--ws" |] stdin_r stdout_w
              Unix.stderr
          in
          Unix.close stdin_r;
          Unix.close stdout_w;
          let conn =
            { pid; to_host = stdin_w; from_host = stdout_r; buffer = "" }
          in
          let init =
            J.obj
              [
                ("init", J.bool true);
                ("url", J.str ws_url);
                ( "headers",
                  J.obj
                    (List.map
                       (fun (k, v) -> (k, J.str v))
                       (with_openai_beta headers)) );
              ]
          in
          (try write_line conn.to_host (J.to_string init)
           with Unix.Unix_error _ -> ());
          match read_line conn with
          | Some line -> (
              match J.of_string line with
              | Ok j when J.get_bool "ready" j = Some true ->
                  Ok (Sqrequest conn)
              | Ok j -> (
                  match J.get_string "error" j with
                  | Some msg ->
                      Error
                        (Codex_api_error.Transport
                           ("failed to connect websocket: " ^ msg))
                  | None ->
                      Error
                        (Codex_api_error.Transport
                           "failed to connect websocket: unexpected \
                            handshake frame"))
              | Error e ->
                  Error (Codex_api_error.Transport ("websocket handshake: " ^ e)))
          | None ->
              Error
                (Codex_api_error.Transport
                   "failed to connect websocket: connection closed"))

(* Native dial first (Codex_websocket_client: tungstenite
   shape, proxy CONNECT, verified wss); sqrequest --ws only
   where the native dial is inapplicable (https/socks proxy,
   credentialled wss proxy, no openssl). *)
let connect ~url ~headers =
  match to_websocket_url url with
  | None ->
      Error
        (Codex_api_error.Transport
           (Printf.sprintf "failed to build websocket URL: %s" url))
  | Some ws_url -> (
      match
        Codex_websocket_client.connect ~url:ws_url
          ~headers:(with_openai_beta headers)
      with
      | Some (Ok conn) -> Ok (Native conn)
      | Some (Error message) ->
          Error
            (Codex_api_error.Transport
               ("failed to connect websocket: " ^ message))
      | None -> connect_sqrequest ~url ~headers)

let close = function
  | Native conn -> Codex_websocket_client.close conn
  | Sqrequest conn ->
      (try
         write_line conn.to_host
           (J.to_string (J.obj [ ("close", J.bool true) ]))
       with Unix.Unix_error _ -> ());
      (try Unix.close conn.to_host with Unix.Unix_error _ -> ());
      (try Unix.close conn.from_host with Unix.Unix_error _ -> ());
      try ignore (Unix.waitpid [] conn.pid)
      with Unix.Unix_error _ -> ()

(* Next event envelope in the sqrequest NDJSON shape
   ({frame}/{closed}/{error}), from either engine. *)
let next_envelope = function
  | Native conn -> (
      match Codex_websocket_client.recv_message conn with
      | Codex_websocket_client.Text payload ->
          Some (J.obj [ ("frame", J.str payload) ])
      | Codex_websocket_client.Binary _ ->
          Some
            (J.obj
               [
                 ( "error",
                   J.str unexpected_binary_websocket_event_message );
               ])
      | Codex_websocket_client.Closed code ->
          Some (J.obj [ ("closed", J.int code) ])
      | Codex_websocket_client.Too_large ->
          Some (J.obj [ ("closed", J.int 1009) ]))
  | Sqrequest conn -> (
      match read_line conn with
      | None -> None
      | Some line -> (
          match J.of_string line with
          | Ok envelope -> Some envelope
          | Error e ->
              Some
                (J.obj
                   [ ("error", J.str ("websocket frame: " ^ e)) ])))

(* ---------- upload pump (responses_websocket_upload) ----------
   Transcription of WsPump / run_websocket_response_stream /
   ResponsesWebsocketConnection slot semantics (unit-test
   round twenty-nine). The transport seam is the
   Stream+Sink role upstream: poll_message / poll_ready /
   start_send / poll_flush mirror poll_next / poll_ready /
   start_send / poll_flush, Pending included, so backpressure,
   read-ahead budgeting, pong queueing and error recovery are
   production behavior here, not probe models. The native and
   sqrequest adapters below wire it into stream_response. *)

type request_frame = {
  frame_opcode : int; (* 1 text, 0 continuation *)
  frame_fin : bool;
  frame_payload : string;
  frame_is_text_message : bool;
}

(* request_frames: at or under the fragment size one text
   message; above it, byte chunks (a UTF-8 sequence may split
   across fragments), first Text then Continue, fin only on
   the last. *)
let request_frames text =
  let len = String.length text in
  if len <= fragment_size then
    [
      {
        frame_opcode = 1;
        frame_fin = true;
        frame_payload = text;
        frame_is_text_message = true;
      };
    ]
  else
    let rec go off opcode acc =
      if off >= len then List.rev acc
      else
        let n = min fragment_size (len - off) in
        go (off + n) 0
          ({
             frame_opcode = opcode;
             frame_fin = off + n >= len;
             frame_payload = String.sub text off n;
             frame_is_text_message = false;
           }
          :: acc)
    in
    go 0 1 []

type ws_inbound =
  | Ws_text of string
  | Ws_binary of string
  | Ws_ping of string
  | Ws_pong of string
  | Ws_close of int option

type ws_transport_error =
  | Ws_connection_closed
  | Ws_io_error of string
  | Ws_policy_denied of Codex_api_error.network_policy_denied

let ws_error_is_policy = function
  | Ws_policy_denied _ -> true
  | _ -> false

(* map_ws_stream_error *)
let map_ws_stream_error = function
  | Ws_policy_denied denied -> Codex_api_error.Transport_policy denied
  | Ws_connection_closed ->
      Codex_api_error.Stream "Connection closed normally"
  | Ws_io_error message -> Codex_api_error.Stream message

type 'a ws_poll = Ws_ready of 'a | Ws_pending

type pump_transport = {
  poll_message :
    unit -> (ws_inbound, ws_transport_error) result option ws_poll;
  poll_ready : unit -> (unit, ws_transport_error) result ws_poll;
  start_send : request_frame -> (unit, ws_transport_error) result;
  poll_flush : unit -> (unit, ws_transport_error) result ws_poll;
  queue_pong : string -> unit;
  wait_wake : unit -> unit;
  receiver_alive : unit -> bool;
}

type ws_pump = {
  pump_transport : pump_transport;
  mutable pump_read_budget : int option;
  mutable pump_queued_pongs : int;
  mutable pump_finished : bool;
  pump_messages :
    (ws_inbound, ws_transport_error) result Queue.t;
}

let make_pump transport =
  {
    pump_transport = transport;
    pump_read_budget = None;
    pump_queued_pongs = 0;
    pump_finished = false;
    pump_messages = Queue.create ();
  }

let take_queued_message pump =
  if Queue.is_empty pump.pump_messages then None
  else Some (Queue.take pump.pump_messages)

let has_queued_message pump =
  not (Queue.is_empty pump.pump_messages)

let queued_message_count pump = Queue.length pump.pump_messages

let ws_inbound_len = function
  | Ws_text s | Ws_binary s | Ws_ping s | Ws_pong s -> String.length s
  | Ws_close _ -> 2

type incoming_poll =
  | Incoming_ready of (unit, ws_transport_error) result
  | Incoming_pending_batch
  | Incoming_pending_wait

(* poll_incoming: at most RECEIVE_BATCH_SIZE reads per poll so
   ready messages cannot starve a pending write; read-ahead
   budget charged per queued message (ping/pong exempt outside
   recovery); a ping queues its pong and flushes before the
   next data frame, queueing at most a batch of pongs. *)
let pump_poll_incoming pump ~recovering =
  let t = pump.pump_transport in
  let flush_queued () =
    if pump.pump_queued_pongs <> 0 && not recovering then
      match t.poll_flush () with
      | Ws_ready (Ok ()) ->
          pump.pump_queued_pongs <- 0;
          Ok ()
      | Ws_ready (Error e) -> Error e
      | Ws_pending -> Ok ()
    else Ok ()
  in
  match flush_queued () with
  | Error e -> Incoming_ready (Error e)
  | Ok () ->
      let rec loop reads =
        if reads >= receive_batch_size then Incoming_pending_batch
        else if pump.pump_read_budget = Some 0 then
          Incoming_ready (Ok ())
        else if
          (not recovering)
          && pump.pump_queued_pongs >= receive_batch_size
        then Incoming_pending_wait
        else
          match t.poll_message () with
          | Ws_pending ->
              if recovering then Incoming_ready (Ok ())
              else Incoming_pending_wait
          | Ws_ready None ->
              Incoming_ready (Error Ws_connection_closed)
          | Ws_ready (Some (Error e)) -> Incoming_ready (Error e)
          | Ws_ready (Some (Ok message)) -> (
              (match pump.pump_read_budget with
              | Some budget
                when recovering
                     || not
                          (match message with
                          | Ws_ping _ | Ws_pong _ -> true
                          | _ -> false) ->
                  pump.pump_read_budget <-
                    Some
                      (max 0
                         (budget - ws_inbound_len message - 32))
              | _ -> ());
              match message with
              | Ws_ping payload -> (
                  t.queue_pong payload;
                  match t.poll_flush () with
                  | Ws_ready (Ok ()) ->
                      pump.pump_queued_pongs <- 0;
                      loop (reads + 1)
                  | Ws_ready (Error e)
                    when (not recovering) || ws_error_is_policy e ->
                      Incoming_ready (Error e)
                  | Ws_pending | Ws_ready (Error _) ->
                      pump.pump_queued_pongs <-
                        pump.pump_queued_pongs + 1;
                      loop (reads + 1))
              | Ws_pong _ -> loop (reads + 1)
              | Ws_text _ | Ws_binary _ | Ws_close _ ->
                  let closed =
                    match message with Ws_close _ -> true | _ -> false
                  in
                  Queue.add (Ok message) pump.pump_messages;
                  if (not (t.receiver_alive ())) || closed then
                    Incoming_ready (Error Ws_connection_closed)
                  else loop (reads + 1))
      in
      loop 0

(* drive: read before starting a frame while a read budget is
   armed; once blocked, the write gets first use of each wake. *)
let pump_drive pump ~deadline operation =
  let first = ref (pump.pump_read_budget <> None) in
  let rec loop () =
    if Unix.gettimeofday () >= deadline then `Timeout
    else
      let read_first = !first in
      first := false;
      let incoming =
        if read_first then
          Some (pump_poll_incoming pump ~recovering:false)
        else None
      in
      match incoming with
      | Some (Incoming_ready (Error e)) -> `Error e
      | _ -> (
          match operation () with
          | Ws_ready result -> `Done result
          | Ws_pending ->
              if read_first then begin
                pump.pump_transport.wait_wake ();
                loop ()
              end
              else
                match pump_poll_incoming pump ~recovering:false with
                | Incoming_ready (Error e) -> `Error e
                | Incoming_ready (Ok ()) ->
                    pump.pump_transport.wait_wake ();
                    loop ()
                | Incoming_pending_batch -> loop ()
                | Incoming_pending_wait ->
                    pump.pump_transport.wait_wake ();
                    loop ())
  in
  loop ()

(* recover: drain immediately readable replies; only a policy
   revocation replaces the original send error. *)
let pump_recover pump error ~deadline =
  if error = Ws_connection_closed || ws_error_is_policy error then error
  else
    let rec drain () =
      if Unix.gettimeofday () >= deadline then error
      else
        match pump_poll_incoming pump ~recovering:true with
        | Incoming_ready (Error e) when ws_error_is_policy e -> e
        | Incoming_ready _ -> error
        | Incoming_pending_batch -> drain ()
        | Incoming_pending_wait -> error
    in
    drain ()

type ws_send_outcome =
  | Send_flushed
  | Send_not_started of Codex_api_error.t
  | Send_interrupted of Codex_api_error.t

(* send_frames: read-ahead budget armed for the upload; a
   frame counts as started once start_send succeeds or fails
   with an I/O (incl. policy) error, since a partial header
   may already be on the wire. *)
let pump_send_frames pump text ~deadline =
  pump.pump_read_budget <- Some upload_read_ahead_bytes;
  let started = ref false in
  let rec send_all = function
    | [] ->
        pump.pump_read_budget <- None;
        Send_flushed
    | frame :: rest ->
        let stage = ref `Ready in
        let rec operation () =
          match !stage with
          | `Ready -> (
              match pump.pump_transport.poll_ready () with
              | Ws_pending -> Ws_pending
              | Ws_ready (Error e) -> Ws_ready (Error e)
              | Ws_ready (Ok ()) ->
                  stage := `Flush;
                  let result = pump.pump_transport.start_send frame in
                  (match result with
                  | Ok () -> started := true
                  | Error (Ws_io_error _ | Ws_policy_denied _) ->
                      started := true
                  | Error Ws_connection_closed -> ());
                  (match result with
                  | Error e -> Ws_ready (Error e)
                  | Ok () -> operation ()))
          | `Flush -> pump.pump_transport.poll_flush ()
        in
        let outcome_error =
          match pump_drive pump ~deadline operation with
          | `Done (Ok ()) -> None
          | `Done (Error e) ->
              Some
                (map_ws_stream_error
                   (if !started then pump_recover pump e ~deadline
                    else e))
          | `Error e ->
              Some
                (map_ws_stream_error
                   (if !started then pump_recover pump e ~deadline
                    else e))
          | `Timeout ->
              Some
                (Codex_api_error.Stream
                   "idle timeout sending websocket request")
        in
        (match outcome_error with
        | None -> send_all rest
        | Some error ->
            pump.pump_read_budget <- None;
            pump.pump_finished <- true;
            if !started then Send_interrupted error
            else Send_not_started error)
  in
  send_all (request_frames text)

type response_interrupt =
  | Interrupt_drain
  | Interrupt_cancel of float (* deadline *)

(* run_websocket_response_stream over the pump: send outcome
   policy errors surface immediately; a not-started send
   drains stale replies (an idle transport error replaces the
   send error); an interrupted send processes buffered
   replies until the queue runs dry, so a peer error or a
   size close is never masked by the local write failure.
   Completion is preserved in [completion] even when a later
   close/interrupt ends the stream with an error. *)
let run_upload_response_stream pump ~text ~idle_timeout ~reused
    ~interrupt ~abandoned ~on_event ~on_send_error ~completion
    ?turn_state () =
  let deadline = Unix.gettimeofday () +. idle_timeout in
  let send_outcome = pump_send_frames pump text ~deadline in
  (match send_outcome with
  | Send_flushed -> on_send_error None
  | Send_not_started e | Send_interrupted e -> on_send_error (Some e));
  match send_outcome with
  | Send_not_started (Codex_api_error.Transport_policy _ as e)
  | Send_interrupted (Codex_api_error.Transport_policy _ as e) ->
      Error e
  | _ ->
      let received_text = ref false in
      let response_id = ref None in
      let last_server_model = ref None in
      let treatment = ref { Codex_sse.treatment_faster_model = None } in
      let tracker = Codex_sse.create_engine_timing_tracker () in
      let refusal = Codex_sse.create_cyber_refusal () in
      let interruption = ref None in
      let awaiting_ack = ref false in
      let send_outcome = ref send_outcome in
      let now_epoch_ms () =
        Int64.of_float (Unix.gettimeofday () *. 1000.0)
      in
      let deliver_event ev = on_event ev in
      let rec process_payload payload =
        received_text := true;
        if
          String.length payload
          > Codex_api_endpoints.max_response_message_bytes
        then Error Codex_api_error.Websocket_message_too_large
        else
          match J.of_string payload with
          | Error _ -> (
              match
                map_wrapped_websocket_error_event
                  ~now_epoch_ms:(now_epoch_ms ()) payload
              with
              | Some e -> (
                  match
                    Codex_sse.refusal_handle_error refusal ~advisory:true
                      (bind_websocket_error e ~active:!response_id
                         ~reused)
                  with
                  | Some e -> Error e
                  | None -> Ok `Continue)
              | None -> Ok `Continue)
          | Ok event_json -> (
              let kind = J.get_string "type" event_json in
              match
                if kind = Some "error" || kind = None then
                  map_wrapped_websocket_error_event
                    ~now_epoch_ms:(now_epoch_ms ()) payload
                else None
              with
              | Some e -> (
                  match
                    Codex_sse.refusal_handle_error refusal ~advisory:true
                      (bind_websocket_error e ~active:!response_id
                         ~reused)
                  with
                  | Some e -> Error e
                  | None -> Ok `Continue)
              | None -> (
                  match Codex_sse.stream_event_of_json event_json with
                  | None -> Ok `Continue
                  | Some ev -> process_event payload ev))
      and process_event payload ev =
        match Codex_sse.refusal_observe refusal (Some ev) with
        | Some pending -> Error pending
        | None ->
            if
              (match !interruption with
              | Some (Interrupt_cancel _) -> true
              | _ -> false)
              && (ev.Codex_sse.kind = "response.interrupt.accepted"
                 || ev.Codex_sse.kind = "response.interrupt.failed")
            then
              match parse_interrupt_acknowledgement payload with
              | None ->
                  Error
                    (Codex_api_error.Stream
                       "invalid interruption acknowledgement")
              | Some ack_id ->
                  if (not !awaiting_ack) || !response_id <> Some ack_id
                  then
                    Error
                      (Codex_api_error.Stream
                         "unexpected interruption acknowledgement")
                  else if ev.Codex_sse.kind = "response.interrupt.failed"
                  then
                    Error
                      (Codex_api_error.Stream
                         "response interruption was rejected")
                  else begin
                    awaiting_ack := false;
                    if !completion <> None then Ok `Done
                    else Ok `Continue
                  end
            else begin
              (if ev.Codex_sse.kind = "codex.response.metadata" then
                 match ev.Codex_sse.headers with
                 | Some headers -> (
                     match
                       Codex_sse.model_refresh_hint
                         (Codex_sse.json_headers_to_http_headers headers)
                     with
                     | Some hint -> deliver_event hint
                     | None -> ())
                 | None -> ());
              (match (Codex_sse.turn_state ev, turn_state) with
              | Some value, Some cell ->
                  if !cell = None then cell := Some value
              | _ -> ());
              (match ev.Codex_sse.headers with
              | Some headers -> (
                  match
                    Codex_api_endpoints
                    .safety_buffering_treatment_from_headers
                      (Codex_sse.json_headers_to_http_headers headers)
                  with
                  | Some updated ->
                      treatment :=
                        {
                          Codex_sse.treatment_faster_model =
                            updated.Codex_api_endpoints.faster_model;
                        }
                  | None -> ())
              | None -> ());
              let safety =
                Codex_sse.safety_buffering_event ev !treatment
              in
              let metadata = Codex_sse.metadata_events ev safety in
              if ev.Codex_sse.kind = "codex.rate_limits" then begin
                (match Codex_retry.parse_rate_limit_event payload with
                | Some snapshot ->
                    deliver_event (Codex_sse.Rate_limits snapshot)
                | None -> ());
                Ok `Continue
              end
              else begin
                (match Codex_sse.engine_timing ev with
                | Some timing ->
                    Codex_sse.tracker_record_timing tracker timing
                | None -> ());
                let model = Codex_sse.response_model ev in
                let main = Codex_sse.process_event ev in
                let main =
                  match main with
                  | Ok
                      (Some
                         (Codex_sse.Completed
                            ({ response_id = rid; _ } as completed))) ->
                      let engine_timing =
                        Codex_sse.tracker_take_for_response tracker rid
                      in
                      completion :=
                        Some
                          (Codex_sse.Completed
                             { completed with engine_timing });
                      Ok None
                  | other -> other
                in
                (match model with
                | Some model when !last_server_model <> Some model ->
                    deliver_event (Codex_sse.Server_model model);
                    last_server_model := Some model
                | _ -> ());
                List.iter deliver_event metadata;
                match main with
                | Error e -> (
                    match
                      Codex_sse.refusal_handle_error refusal
                        ~advisory:(ev.Codex_sse.kind = "error")
                        (bind_websocket_error e ~active:!response_id
                           ~reused)
                    with
                    | Some e -> Error e
                    | None -> Ok `Continue)
                | Ok None ->
                    if !completion <> None && not !awaiting_ack then
                      Ok `Done
                    else Ok `Continue
                | Ok (Some (Codex_sse.Created { response_id = id; _ } as e))
                  ->
                    response_id := id;
                    Codex_sse.tracker_record_response tracker;
                    deliver_event e;
                    Ok `Continue
                | Ok (Some e) ->
                    deliver_event e;
                    Ok `Continue
              end
            end
      in
      let process_message = function
        | Error e -> Error (map_ws_stream_error e)
        | Ok (Ws_text payload) -> process_payload payload
        | Ok (Ws_binary _) ->
            Error
              (Codex_api_error.Stream unexpected_binary_websocket_event_message)
        | Ok (Ws_close (Some 1009)) when not !received_text ->
            Error Codex_api_error.Websocket_message_too_large
        | Ok (Ws_close _) ->
            Error
              (Codex_api_error.Stream
                 websocket_closed_before_completed_message)
        | Ok (Ws_ping _ | Ws_pong _) -> Ok `Continue
      in
      let idle_deadline = ref (Unix.gettimeofday () +. idle_timeout) in
      let rec loop () =
        if abandoned () then
          Error (Codex_api_error.Stream "websocket connection is closed")
        else
          match take_queued_message pump with
        | Some message -> (
            idle_deadline := Unix.gettimeofday () +. idle_timeout;
            match !send_outcome with
            | Send_not_started error -> (
                (* stale replies: only an idle transport error
                   replaces the send error *)
                match message with
                | Error e -> Error (map_ws_stream_error e)
                | Ok _ ->
                    send_outcome := Send_not_started error;
                    loop ())
            | _ -> (
                match process_message message with
                | Error e -> Error e
                | Ok `Done -> finish ()
                | Ok `Continue -> maybe_interrupt ()))
        | None -> (
            match !send_outcome with
            | Send_not_started error | Send_interrupted error ->
                if pump.pump_finished then Error error else wait_more ()
            | Send_flushed -> wait_more ())
      and maybe_interrupt () =
        match interrupt () with
        | Some request
          when !response_id <> None
               && !send_outcome = Send_flushed
               && !interruption = None ->
            let command =
              J.to_string
                (J.obj
                   [
                     ("type", J.str "response.interrupt");
                     ( "response_id",
                       J.str (Option.value !response_id ~default:"") );
                     ("mode", J.str "discard_partial_items");
                   ])
            in
            let outcome =
              pump_send_frames pump command
                ~deadline:(Unix.gettimeofday () +. idle_timeout)
            in
            (match outcome with
            | Send_not_started
                (Codex_api_error.Transport_policy _ as e)
            | Send_interrupted
                (Codex_api_error.Transport_policy _ as e) ->
                Error e
            | Send_not_started _ -> loop ()
            | Send_flushed | Send_interrupted _ ->
                send_outcome := outcome;
                interruption := Some request;
                awaiting_ack :=
                  (match request with
                  | Interrupt_cancel _ -> true
                  | Interrupt_drain -> false);
                loop ())
        | _ -> loop ()
      and wait_more () =
        if Unix.gettimeofday () >= !idle_deadline then
          match Codex_sse.refusal_take_pending refusal with
          | Some pending -> Error pending
          | None ->
              Error
                (Codex_api_error.Stream
                   "idle timeout waiting for websocket")
        else
          match pump_poll_incoming pump ~recovering:false with
          | Incoming_ready (Error e) ->
              (* queue dry check first: buffered replies win *)
              if has_queued_message pump then loop ()
              else
                (match !send_outcome with
                | Send_not_started error
                  when e <> Ws_connection_closed ->
                    ignore error;
                    Error (map_ws_stream_error e)
                | Send_not_started error | Send_interrupted error ->
                    Error error
                | Send_flushed -> (
                    match Codex_sse.refusal_take_pending refusal with
                    | Some pending -> Error pending
                    | None -> Error (map_ws_stream_error e)))
          | Incoming_ready (Ok ()) | Incoming_pending_batch -> loop ()
          | Incoming_pending_wait ->
              if abandoned () then
                Error
                  (Codex_api_error.Stream "websocket connection is closed")
              else begin
                pump.pump_transport.wait_wake ();
                (* interrupt can fire while idle *)
                match interrupt () with
                | Some _ when !response_id <> None -> maybe_interrupt ()
                | _ -> loop ()
              end
      and finish () =
        match !send_outcome with
        | Send_flushed -> Ok ()
        | Send_not_started e | Send_interrupted e -> Error e
      in
      loop ()


(* Idle pump drive: while no command is available, incoming
   messages are driven (ping answered, pong flush retried
   after write backpressure) until a command arrives or the
   socket closes/errors. *)
let pump_run_idle pump ~command_available ~deadline =
  let rec loop () =
    if command_available () then Ok `Command
    else if Unix.gettimeofday () >= deadline then Ok `Timeout
    else
      match
        pump_drive pump ~deadline:(Unix.gettimeofday () +. 0.05)
          (fun () ->
            if command_available () then Ws_ready (Ok ())
            else Ws_pending)
      with
      | `Done (Ok ()) -> Ok `Command
      | `Done (Error e) -> Error e
      | `Error e ->
          pump.pump_finished <- true;
          Error e
      | `Timeout -> loop ()
  in
  loop ()

(* ---------- connection slot (waiters / retirement) ----------
   One turn at a time; the mutex only moves the idle pump in
   and out. A queued request whose cancel deadline passes
   times out without retiring the active socket; an abandoned
   in-flight request retires the socket before its cleanup
   deadline; completion is delivered even on retirement. *)

type upload_connection = {
  slot_mutex : Mutex.t;
  slot_cond : Condition.t;
  mutable slot_idle : ws_pump option;
  mutable slot_turn_taken : bool;
}

let make_upload_connection pump =
  {
    slot_mutex = Mutex.create ();
    slot_cond = Condition.create ();
    slot_idle = Some pump;
    slot_turn_taken = false;
  }

type upload_handle = {
  handle_events :
    (Codex_sse.response_event, Codex_api_error.t) result Queue.t;
  handle_mutex : Mutex.t;
  handle_interrupt : response_interrupt option ref;
  handle_abandoned : bool ref;
  mutable handle_done : bool;
}

let handle_push handle event =
  Mutex.lock handle.handle_mutex;
  Queue.add event handle.handle_events;
  Mutex.unlock handle.handle_mutex

let handle_next handle ~timeout =
  let deadline = Unix.gettimeofday () +. timeout in
  let rec loop () =
    Mutex.lock handle.handle_mutex;
    let result =
      if Queue.is_empty handle.handle_events then None
      else Some (Queue.take handle.handle_events)
    in
    let done_ = handle.handle_done in
    Mutex.unlock handle.handle_mutex;
    match result with
    | Some _ as r -> r
    | None ->
        if done_ || Unix.gettimeofday () >= deadline then None
        else begin
          Thread.delay 0.002;
          loop ()
        end
  in
  loop ()

let handle_cancel handle deadline =
  handle.handle_interrupt := Some (Interrupt_cancel deadline)

let handle_abandon handle = handle.handle_abandoned := true

let connection_stream_request conn ~text ~idle_timeout ~reused =
  let handle =
    {
      handle_events = Queue.create ();
      handle_mutex = Mutex.create ();
      handle_interrupt = ref None;
      handle_abandoned = ref false;
      handle_done = false;
    }
  in
  let run () =
    (* acquire the turn, honoring a queued cancel deadline *)
    let rec acquire () =
      Mutex.lock conn.slot_mutex;
      if not conn.slot_turn_taken then begin
        conn.slot_turn_taken <- true;
        let pump = conn.slot_idle in
        conn.slot_idle <- None;
        Mutex.unlock conn.slot_mutex;
        `Acquired pump
      end
      else begin
        Mutex.unlock conn.slot_mutex;
        match !(handle.handle_interrupt) with
        | Some (Interrupt_cancel deadline)
          when Unix.gettimeofday () >= deadline ->
            `Queued_timeout
        | _ ->
            if !(handle.handle_abandoned) then `Abandoned
            else begin
              Thread.delay 0.002;
              acquire ()
            end
      end
    in
    (match acquire () with
    | `Queued_timeout ->
        handle_push handle
          (Error
             (Codex_api_error.Stream
                "timed out draining interrupted response"))
    | `Abandoned -> ()
    | `Acquired None ->
        Mutex.lock conn.slot_mutex;
        conn.slot_turn_taken <- false;
        Condition.broadcast conn.slot_cond;
        Mutex.unlock conn.slot_mutex;
        handle_push handle
          (Error
             (Codex_api_error.Stream "websocket connection is closed"))
    | `Acquired (Some pump) ->
        let completion = ref None in
        let result =
          run_upload_response_stream pump ~text ~idle_timeout ~reused
            ~interrupt:(fun () -> !(handle.handle_interrupt))
            ~abandoned:(fun () -> !(handle.handle_abandoned))
            ~on_event:(fun ev -> handle_push handle (Ok ev))
            ~on_send_error:(fun _ -> ())
            ~completion ()
        in
        Mutex.lock conn.slot_mutex;
        (match result with
        | Ok () when not pump.pump_finished ->
            conn.slot_idle <- Some pump
        | _ -> conn.slot_idle <- None);
        conn.slot_turn_taken <- false;
        Condition.broadcast conn.slot_cond;
        Mutex.unlock conn.slot_mutex;
        (match (result, !completion) with
        | Ok (), Some completed -> handle_push handle (Ok completed)
        | Ok (), None -> ()
        | Error _, Some completed -> handle_push handle (Ok completed)
        | Error e, None -> handle_push handle (Error e)));
    Mutex.lock handle.handle_mutex;
    handle.handle_done <- true;
    Mutex.unlock handle.handle_mutex
  in
  ignore (Thread.create run ());
  handle

(* is_closed waits for the current turn, then reports whether
   the idle socket is gone or its pump has finished. *)
let connection_is_closed conn =
  let rec wait_turn () =
    Mutex.lock conn.slot_mutex;
    if conn.slot_turn_taken then begin
      Mutex.unlock conn.slot_mutex;
      Thread.delay 0.002;
      wait_turn ()
    end
    else begin
      let closed =
        match conn.slot_idle with
        | None -> true
        | Some pump -> pump.pump_finished
      in
      Mutex.unlock conn.slot_mutex;
      closed
    end
  in
  wait_turn ()


(* Native adapter: fragmented frames on the wire; ping is
   answered inside recv_message, so queue_pong is a no-op and
   poll_message only surfaces complete messages. *)
let native_pump conn =
  make_pump
    {
      poll_message =
        (fun () ->
          if not (Codex_websocket_client.poll_readable conn) then
            Ws_pending
          else
            Ws_ready
              (Some
                 (Ok
                    (match Codex_websocket_client.recv_message conn with
                    | Codex_websocket_client.Text payload ->
                        Ws_text payload
                    | Codex_websocket_client.Binary payload ->
                        Ws_binary payload
                    | Codex_websocket_client.Closed code ->
                        Ws_close (Some code)
                    | Codex_websocket_client.Too_large ->
                        Ws_close (Some 1009)))));
      poll_ready = (fun () -> Ws_ready (Ok ()));
      start_send =
        (fun frame ->
          try
            Codex_websocket_client.send_frame_fin conn
              ~opcode:frame.frame_opcode ~fin:frame.frame_fin
              frame.frame_payload;
            Ok ()
          with Unix.Unix_error (e, _, _) ->
            Error (Ws_io_error (Unix.error_message e)));
      poll_flush = (fun () -> Ws_ready (Ok ()));
      queue_pong = (fun _ -> ());
      wait_wake = (fun () -> Thread.delay 0.002);
      receiver_alive = (fun () -> true);
    }

(* sqrequest adapter: NDJSON carries whole messages, so
   fragments accumulate and send on the final frame. *)
let sqrequest_pump conn =
  let pending = Buffer.create 1024 in
  make_pump
    {
      poll_message =
        (fun () ->
          let readable =
            conn.buffer <> ""
            ||
            match Unix.select [ conn.from_host ] [] [] 0.0 with
            | _ :: _, _, _ -> true
            | _ -> false
            | exception Unix.Unix_error _ -> true
          in
          if not readable then Ws_pending
          else
            match read_line conn with
            | None -> Ws_ready None
            | Some line -> (
                match J.of_string line with
                | Error e ->
                    Ws_ready
                      (Some (Error (Ws_io_error ("websocket frame: " ^ e))))
                | Ok envelope -> (
                    match J.get_string "error" envelope with
                    | Some msg ->
                        Ws_ready (Some (Error (Ws_io_error msg)))
                    | None -> (
                        match J.get_int "closed" envelope with
                        | Some code ->
                            Ws_ready (Some (Ok (Ws_close (Some code))))
                        | None -> (
                            match J.get_string "frame" envelope with
                            | Some payload ->
                                Ws_ready (Some (Ok (Ws_text payload)))
                            | None -> Ws_pending)))));
      poll_ready = (fun () -> Ws_ready (Ok ()));
      start_send =
        (fun frame ->
          try
            Buffer.add_string pending frame.frame_payload;
            if frame.frame_fin then begin
              let text = Buffer.contents pending in
              Buffer.clear pending;
              write_line conn.to_host
                (J.to_string (J.obj [ ("message", J.str text) ]))
            end;
            Ok ()
          with Unix.Unix_error (e, _, _) ->
            Error (Ws_io_error (Unix.error_message e)));
      poll_flush = (fun () -> Ws_ready (Ok ()));
      queue_pong = (fun _ -> ());
      wait_wake = (fun () -> Thread.delay 0.002);
      receiver_alive = (fun () -> true);
    }

(* Send one response.create frame; deliver events until a
   terminal event, through the upload pump above. Completion
   is delivered last on success. *)
let stream_response ?turn_state ?(reused = false)
    ?(idle_timeout = 3600.0) conn ~request_json ~on_event =
  let frame = J.to_string request_json in
  if String.length frame > Codex_api_endpoints.max_response_message_bytes
  then Error Codex_api_error.Websocket_message_too_large
  else
    let pump =
      match conn with
      | Native native -> native_pump native
      | Sqrequest sq -> sqrequest_pump sq
    in
    let completion = ref None in
    let result =
      run_upload_response_stream pump ~text:frame ~idle_timeout ~reused
        ~interrupt:(fun () -> None)
        ~abandoned:(fun () -> false)
        ~on_event ~on_send_error:(fun _ -> ()) ~completion ?turn_state ()
    in
    (match (result, !completion) with
    | Ok (), Some completed -> on_event completed
    | _ -> ());
    result

(* One-shot: connect, stream, close. *)
let responses_websocket_stream ~base_url ~headers ~request ~on_event =
  let url = Codex_responses.responses_url ~base_url () in
  match connect ~url ~headers with
  | Error e -> Error e
  | Ok conn ->
      let result =
        stream_response conn
          ~request_json:(Codex_responses.ws_request_to_json request)
          ~on_event
      in
      close conn;
      result

(* Probe (responses_websocket_probe.rs): connect + immediate
   close, reporting the failure stage. *)
type probe_failure_stage = Probe_connect | Probe_handshake

let probe ~base_url ~headers =
  let url = Codex_responses.responses_url ~base_url () in
  match connect ~url ~headers with
  | Ok conn ->
      close conn;
      Ok ()
  | Error e -> Error (Probe_connect, e)
