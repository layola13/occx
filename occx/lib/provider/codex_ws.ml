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

(* ---------- sqrequest --ws NDJSON driver ---------- *)

type ws_connection = {
  pid : int;
  to_host : Unix.file_descr;
  from_host : Unix.file_descr;
  mutable buffer : string;
}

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

let connect ~url ~headers =
  match T.find_sqrequest () with
  | None ->
      Error
        (Codex_api_error.Transport
           "sqrequest companion binary not found (looked next to the codex \
            executable, OCCX_SQREQUEST_PATH, PATH)")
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
              | Ok j when J.get_bool "ready" j = Some true -> Ok conn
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

let close conn =
  (try write_line conn.to_host (J.to_string (J.obj [ ("close", J.bool true) ]))
   with Unix.Unix_error _ -> ());
  (try Unix.close conn.to_host with Unix.Unix_error _ -> ());
  (try Unix.close conn.from_host with Unix.Unix_error _ -> ());
  try ignore (Unix.waitpid [] conn.pid) with Unix.Unix_error _ -> ()

(* Send one response.create frame; deliver events until a
   terminal event. Frame JSON is Codex_responses.ws_request_to_json
   (type=response.create). *)
let stream_response conn ~request_json ~on_event =
  let frame = J.to_string request_json in
  if String.length frame > Codex_api_endpoints.max_response_message_bytes
  then Error Codex_api_error.Websocket_message_too_large
  else
    let sent =
      try
        write_line conn.to_host
          (J.to_string (J.obj [ ("message", J.str frame) ]));
        Ok ()
      with Unix.Unix_error (e, _, _) ->
        Error (Codex_api_error.Transport (Unix.error_message e))
    in
    match sent with
    | Error e -> Error e
    | Ok () ->
        let rec loop () =
          match read_line conn with
          | None -> Error Codex_sse.stream_closed_error
          | Some line -> (
              match J.of_string line with
              | Error e ->
                  Error (Codex_api_error.Stream ("websocket frame: " ^ e))
              | Ok envelope -> handle_envelope envelope)
        and handle_envelope envelope =
          match J.get_string "error" envelope with
          | Some msg -> Error (Codex_api_error.Transport msg)
          | None -> (
              match J.get_int "closed" envelope with
              | Some _code -> Error Codex_sse.stream_closed_error
              | None -> (
                  match J.get_string "frame" envelope with
                  | None -> loop ()
                  | Some payload -> handle_payload payload))
        and handle_payload payload =
          if
            String.length payload
            > Codex_api_endpoints.max_response_message_bytes
          then Error Codex_api_error.Websocket_message_too_large
          else
            match J.of_string payload with
            | Error e ->
                Error (Codex_api_error.Stream ("websocket event: " ^ e))
            | Ok event_json -> (
                match Codex_sse.stream_event_of_json event_json with
                | None -> loop ()
                | Some stream_event -> (
                    match Codex_sse.process_event stream_event with
                    | Error e -> Error e
                    | Ok None -> loop ()
                    | Ok (Some event) ->
                        on_event event;
                        (match event with
                        | Codex_sse.Completed _ -> Ok ()
                        | _ -> loop ())))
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
