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
   first, then top-level headers. *)
let map_wrapped_websocket_error_event ~now_epoch_ms payload =
  match J.of_string payload with
  | Error _ -> None
  | Ok j when J.get_string "type" j <> Some "error" -> None
  | Ok j ->
      let error = J.get "error" j in
      let headers_of = function
        | Some h -> Codex_sse.json_headers_to_http_headers h
        | None -> []
      in
      let retry_after_seconds =
        let candidates =
          [
            (match error with
            | Some e -> headers_of (J.get "headers" e)
            | None -> []);
            headers_of (J.get "headers" j);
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
      let code =
        match error with Some e -> J.get_string "code" e | None -> None
      in
      let fallback =
        match code with
        | Some c when c = websocket_connection_limit_reached_code ->
            Some websocket_connection_limit_reached_message
        | Some c when c = previous_response_not_found_code ->
            Some previous_response_not_found_message
        | _ -> None
      in
      (match fallback with
      | Some fallback_message ->
          let message =
            match error with
            | Some e -> (
                match J.get_string "message" e with
                | Some m -> m
                | None -> fallback_message)
            | None -> fallback_message
          in
          Some
            (Codex_api_error.Retryable { message; retry_after_seconds })
      | None -> (
          let status =
            match J.get_int "status" j with
            | Some _ as s -> s
            | None -> J.get_int "status_code" j
          in
          match status with
          | Some status when status >= 100 && status <= 599 ->
              if status >= 200 && status < 300 then None
              else
                Some
                  (Codex_api_error.Api
                     { status; message = payload })
          | _ -> None))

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

(* Send one response.create frame; deliver events until a
   terminal event. Frame JSON is Codex_responses.ws_request_to_json
   (type=response.create). Event order mirrors
   run_websocket_response_stream: codex.response.metadata hint,
   turn-state capture, codex.rate_limits snapshot (then continue),
   engine timing record, deduped ServerModel, metadata events,
   main event; Completed carries the tracked engine timing and
   is delivered last. Wrapped error frames map before generic
   parsing. [turn_state] is set at most once (OnceLock). *)
let stream_response ?turn_state conn ~request_json ~on_event =
  let frame = J.to_string request_json in
  if String.length frame > Codex_api_endpoints.max_response_message_bytes
  then Error Codex_api_error.Websocket_message_too_large
  else
    let sent =
      try
        (match conn with
        | Native native ->
            Codex_websocket_client.send_text native frame
        | Sqrequest sq ->
            write_line sq.to_host
              (J.to_string (J.obj [ ("message", J.str frame) ])));
        Ok ()
      with Unix.Unix_error (e, _, _) ->
        Error (Codex_api_error.Transport (Unix.error_message e))
    in
    match sent with
    | Error e -> Error e
    | Ok () ->
        let received_text = ref false in
        let last_server_model = ref None in
        let treatment =
          ref { Codex_sse.treatment_faster_model = None }
        in
        let tracker = Codex_sse.create_engine_timing_tracker () in
        let now_epoch_ms () =
          Int64.of_float (Unix.gettimeofday () *. 1000.0)
        in
        let rec loop () =
          match next_envelope conn with
          | None -> Error Codex_sse.stream_closed_error
          | Some envelope -> handle_envelope envelope
        and handle_envelope envelope =
          match J.get_string "error" envelope with
          | Some msg -> Error (Codex_api_error.Transport msg)
          | None -> (
              match J.get_int "closed" envelope with
              | Some code ->
                  (* Close(Size) before any text = message too
                     large; any other close before completed *)
                  if code = 1009 && not !received_text then
                    Error Codex_api_error.Websocket_message_too_large
                  else
                    Error
                      (Codex_api_error.Stream
                         websocket_closed_before_completed_message)
              | None -> (
                  match J.get_string "frame" envelope with
                  | None -> loop ()
                  | Some payload -> handle_payload payload))
        and handle_payload payload =
          received_text := true;
          if
            String.length payload
            > Codex_api_endpoints.max_response_message_bytes
          then Error Codex_api_error.Websocket_message_too_large
          else
            match J.of_string payload with
            | Error _ -> (
                (* unparseable text is skipped upstream unless it
                   is a wrapped error frame *)
                match
                  map_wrapped_websocket_error_event
                    ~now_epoch_ms:(now_epoch_ms ()) payload
                with
                | Some e -> Error e
                | None -> loop ())
            | Ok event_json -> (
                let kind = J.get_string "type" event_json in
                match
                  if kind = Some "error" || kind = None then
                    map_wrapped_websocket_error_event
                      ~now_epoch_ms:(now_epoch_ms ()) payload
                  else None
                with
                | Some e -> Error e
                | None -> (
                    match Codex_sse.stream_event_of_json event_json with
                    | None -> loop ()
                    | Some ev -> handle_event payload ev))
        and handle_event payload ev =
          (* codex.response.metadata refresh hint *)
          (if ev.Codex_sse.kind = "codex.response.metadata" then
             match ev.Codex_sse.headers with
             | Some headers -> (
                 match
                   Codex_sse.model_refresh_hint
                     (Codex_sse.json_headers_to_http_headers headers)
                 with
                 | Some hint -> on_event hint
                 | None -> ())
             | None -> ());
          (match (Codex_sse.turn_state ev, turn_state) with
          | Some value, Some cell ->
              if !cell = None then cell := Some value
          | _ -> ());
          (* safety treatment updates from event headers *)
          (match ev.Codex_sse.headers with
          | Some headers -> (
              match
                Codex_api_endpoints.safety_buffering_treatment_from_headers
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
          let safety = Codex_sse.safety_buffering_event ev !treatment in
          let metadata = Codex_sse.metadata_events ev safety in
          if ev.Codex_sse.kind = "codex.rate_limits" then begin
            (match Codex_retry.parse_rate_limit_event payload with
            | Some snapshot -> on_event (Codex_sse.Rate_limits snapshot)
            | None -> ());
            loop ()
          end
          else begin
            (match Codex_sse.engine_timing ev with
            | Some timing -> Codex_sse.tracker_record_timing tracker timing
            | None -> ());
            let model = Codex_sse.response_model ev in
            let main = Codex_sse.process_event ev in
            (match model with
            | Some model when !last_server_model <> Some model ->
                on_event (Codex_sse.Server_model model);
                last_server_model := Some model
            | _ -> ());
            List.iter on_event metadata;
            match main with
            | Error e -> Error e
            | Ok None -> loop ()
            | Ok (Some (Codex_sse.Created _ as e)) ->
                Codex_sse.tracker_record_response tracker;
                on_event e;
                loop ()
            | Ok
                (Some
                   (Codex_sse.Completed
                      ({ response_id; _ } as completed))) ->
                let engine_timing =
                  Codex_sse.tracker_take_for_response tracker response_id
                in
                on_event
                  (Codex_sse.Completed { completed with engine_timing });
                Ok ()
            | Ok (Some e) ->
                on_event e;
                loop ()
          end
        in
        loop ()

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
