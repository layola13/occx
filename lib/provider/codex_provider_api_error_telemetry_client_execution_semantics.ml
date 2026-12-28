(* Completeness deepening round 43 (2026-12-25): codex-api
   error/telemetry + codex-client provider/sse/telemetry
   execution本体, semantic 1:1 at 52baeae.  Transcribes the
   executing layer earlier rounds left as classification
   shaping over supplied state — error.rs whole (ApiError
   Display arms, RateLimitError/AuthError conversions, audio
   kind message formats, parse_terminal_provider_error
   code/status ladder with defaults, cyber fallback binding
   and parse_http_provider_error ambiguity arms),
   sse/responses_error.rs whole (statusless error events,
   failed-response classification, retry-delay plaintext
   regex, header precedence, strict Error decode),
   telemetry.rs whole (Sse/Websocket telemetry shapes,
   WithStatus, per-attempt request telemetry ordering),
   codex-client provider.rs whole (azure name, RetryConfig
   to_policy, url_for_path trims/query, build_request
   defaults, websocket scheme arms), sse.rs whole (data
   forward, stream error, closed-before-completion, idle
   timeout, send-failure exit), telemetry.rs whole (default
   on_dispatch), lib.rs re-export surface.  Overlap registered
   only: classification shaping from Codex_api_error, provider
   shaping from Codex_retry; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module Err = Codex_api_error
module R = Codex_retry

let registry =
  [
    "api error display transport api stream";
    "api error display websocket content filter";
    "api error display quota spend usage";
    "api error display retryable rate limit";
    "api error display policy arms";
    "api error display capacity overload";
    "api error from rate limit error";
    "api error from auth error";
    "audio kind non audio code";
    "audio kind exact messages";
    "audio kind duration format";
    "audio kind size format";
    "audio kind unknown size limit";
    "strong session constants";
    "terminal quota usage arms";
    "terminal invalid prompt default";
    "terminal misalignment decode";
    "terminal spend limit scopes";
    "terminal inference hook context";
    "terminal access program arms";
    "terminal content cyber bio policy";
    "terminal strong session access budget";
    "terminal audio flex model arms";
    "terminal status gates reject";
    "terminal message trim gate";
    "cyber fallback daybreak blue";
    "cyber fallback recovery veto";
    "cyber bind response id";
    "cyber bind ambiguous clears";
    "http provider error envelope";
    "error event terminal first";
    "error event capacity overload";
    "error event unknown none";
    "failed response terminal first";
    "failed response capacity overload";
    "failed response rate limit delay";
    "failed response retryable default";
    "failed response malformed stream";
    "failed response malformed retryable";
    "failed response strict error decode";
    "retry delay seconds ms arms";
    "retry delay regex scan arms";
    "retry after header precedence";
    "telemetry sse websocket shapes";
    "telemetry with status arms";
    "telemetry http status extraction";
    "telemetry per attempt ordering";
    "telemetry absent passthrough";
    "client azure provider name";
    "client retry config to policy";
    "client url for path trims";
    "client url query params";
    "client build request defaults";
    "client websocket url schemes";
    "client sse stream data forward";
    "client sse stream error closed";
    "client sse stream timeout send fail";
    "client telemetry default dispatch";
    "client lib reexport surface";
    "production agrees error telemetry client";
  ]

let registry_count = List.length registry

(* ---------- error.rs Display + conversions ---------- *)

let api_error_display = Err.to_string

let api_error_of_rate_limit_error message = Err.Rate_limit message

(* AuthError converts through TransportError into Transport. *)
let api_error_of_auth_error message = Err.Transport message

let audio_input_error_kind = Err.audio_input_error_kind

let strong_session_required_code = "daybreak_red_strong_session_required"

let strong_session_guidance =
  "Sign in again with a passkey or SSO, then reconnect the app and retry."

let parse_terminal_provider_error = Err.parse_terminal_provider_error

(* bind_cyber_failure: a non-blank string response_id binds;
   ambiguity, or a present-but-unbindable id, clears fallback.
   Non-cyber errors are untouched. *)
let bind_cyber_failure error ~id ~ambiguous =
  match error with
  | Err.Cyber_policy ({ context; _ } as cyber) ->
      let response_id =
        match id with
        | Some (J.Str v) when Err.unicode_trim v <> "" -> Some v
        | _ -> None
      in
      let fallback =
        if ambiguous || (id <> None && response_id = None) then None
        else context.fallback
      in
      Err.Cyber_policy
        { cyber with context = { context with response_id; fallback } }
  | other -> other

(* parse_http_provider_error: error envelope at Some(status),
   response_id binding, daybreak_recovery/response ambiguity. *)
let parse_http_provider_error body status =
  match parse_terminal_provider_error (J.get "error" body) (Some status) with
  | None -> None
  | Some error ->
      Some
        (bind_cyber_failure error ~id:(J.get "response_id" body)
           ~ambiguous:
             (J.get "daybreak_recovery" body <> None
             || J.get "response" body <> None))

(* ---------- sse/responses_error.rs ---------- *)

let parse_error_event = Err.parse_error_event_with_headers
let parse_failed_response = Err.parse_failed_response
let try_parse_retry_delay = Err.try_parse_retry_delay

(* ---------- telemetry.rs ---------- *)

type sse_poll_result =
  | Sse_event of string
  | Sse_stream_error of string
  | Sse_end_of_stream
  | Sse_elapsed

type sse_telemetry = {
  on_sse_poll : result:sse_poll_result -> duration_ms:int64 -> unit;
}

type websocket_telemetry = {
  on_ws_request :
    duration_ms:int64 -> error:Err.t option -> connection_reused:bool -> unit;
  on_ws_receive_failure : duration_ms:int64 -> unit;
  on_ws_text_event :
    text:string -> kind:string option -> duration_ms:int64 -> unit;
}

type transport_error =
  | Transport_http of { status : int; message : string }
  | Transport_other of string

let http_status = function
  | Transport_http { status; _ } -> Some status
  | Transport_other _ -> None

type with_status = { status : int }

let response_status (r : with_status) = r.status
let stream_response_status (r : with_status) = r.status

type request_telemetry = {
  on_dispatch : unit -> unit;
  on_request :
    attempt:int64 ->
    status:int option ->
    error:transport_error option ->
    duration_ms:int64 ->
    unit;
}

(* run_with_request_telemetry: the retry runner drives attempts;
   each attempt times send, then reports (attempt, status,
   error, elapsed) before returning the result unchanged.
   Ok reports the response status with no error; Err reports
   the HTTP status when the transport error carries one. *)
let run_with_request_telemetry ~telemetry ~run_with_retry ~send ~elapsed_ms =
  run_with_retry (fun attempt ->
      let result = send attempt in
      (match telemetry with
      | Some t ->
          let status, error =
            match result with
            | Ok resp -> (Some (response_status resp), None)
            | Error err -> (http_status err, Some err)
          in
          t.on_request ~attempt ~status ~error ~duration_ms:(elapsed_ms ())
      | None -> ());
      result)

(* ---------- codex-client provider.rs ---------- *)

let is_azure_provider_name name =
  String.lowercase_ascii name = "azure"

type retry_config = {
  max_attempts : int64;
  base_delay_ms : int64;
  retry_429 : bool;
  retry_5xx : bool;
  retry_transport : bool;
}

type retry_on = {
  on_retry_429 : bool;
  on_retry_5xx : bool;
  on_retry_transport : bool;
}

type retry_policy = {
  policy_max_attempts : int64;
  policy_base_delay_ms : int64;
  policy_retry_on : retry_on;
}

let retry_config_to_policy config =
  {
    policy_max_attempts = config.max_attempts;
    policy_base_delay_ms = config.base_delay_ms;
    policy_retry_on =
      {
        on_retry_429 = config.retry_429;
        on_retry_5xx = config.retry_5xx;
        on_retry_transport = config.retry_transport;
      };
  }

type provider = {
  provider_name : string;
  base_url : string;
  query_params : (string * string) list option;
  provider_headers : (string * string) list;
  provider_retry : retry_config;
  stream_idle_timeout_ms : int64;
}

let trim_end_matches c s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

let trim_start_matches c s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && s.[!i] = c do
    incr i
  done;
  String.sub s !i (n - !i)

(* Query params append verbatim k=v joined by & (HashMap
   iteration order upstream); empty/absent adds nothing. *)
let url_for_path provider path =
  let base = trim_end_matches '/' provider.base_url in
  let path = trim_start_matches '/' path in
  let url = if path = "" then base else base ^ "/" ^ path in
  match provider.query_params with
  | Some ((_ :: _) as params) ->
      url ^ "?"
      ^ String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) params)
  | _ -> url

type request_compression = Compression_none

type client_request = {
  request_method : string;
  request_url : string;
  request_headers : (string * string) list;
  request_body : J.t option;
  request_compression : request_compression;
  request_timeout_ms : int64 option;
  request_response_body_limit_bytes : int64 option;
}

let build_request provider ~meth ~path =
  {
    request_method = meth;
    request_url = url_for_path provider path;
    request_headers = provider.provider_headers;
    request_body = None;
    request_compression = Compression_none;
    request_timeout_ms = None;
    request_response_body_limit_bytes = None;
  }

(* Url::parse first (host parser supplied): http->ws,
   https->wss, ws/wss and every other scheme return as parsed;
   a parse failure propagates. *)
let websocket_url_for_path provider path ~parse_url =
  match parse_url (url_for_path provider path) with
  | Error e -> Error e
  | Ok url -> (
      match String.index_opt url ':' with
      | Some i when i > 0 ->
          let scheme = String.lowercase_ascii (String.sub url 0 i) in
          let rest = String.sub url i (String.length url - i) in
          let scheme =
            match scheme with
            | "http" -> "ws"
            | "https" -> "wss"
            | other -> other
          in
          Ok (scheme ^ rest)
      | _ -> Ok url)

(* ---------- codex-client sse.rs ---------- *)

type stream_error = Stream_error of string | Stream_timeout

type sse_frame =
  | Frame_data of string
  | Frame_error of string
  | Frame_closed
  | Frame_idle_timeout

(* The spawned loop, one step per poll: data forwards and
   continues unless the receiver is gone; a stream error,
   end-of-stream (closed before completion) and the idle
   timeout each send one Err and exit. *)
let sse_stream_step ~send frame =
  match frame with
  | Frame_data data -> if send (Ok data) then `Continue else `Exit
  | Frame_error message ->
      ignore (send (Error (Stream_error message)));
      `Exit
  | Frame_closed ->
      ignore (send (Error (Stream_error "stream closed before completion")));
      `Exit
  | Frame_idle_timeout ->
      ignore (send (Error Stream_timeout));
      `Exit

let sse_stream ~send frames =
  let rec loop = function
    | [] -> ()
    | frame :: rest -> (
        match sse_stream_step ~send frame with
        | `Continue -> loop rest
        | `Exit -> ())
  in
  loop frames

(* ---------- codex-client telemetry.rs + lib.rs ---------- *)

let default_on_dispatch () = ()

let client_lib_reexports =
  [
    "Provider"; "RetryConfig"; "is_azure_provider_name"; "RetryOn";
    "RetryOperation"; "RetryPolicy"; "backoff"; "run_with_retry";
    "sse_stream"; "RequestTelemetry"; "CodexHttpClient";
    "CodexRequestBuilder"; "codex_http_client::*";
  ]

let api_lib_telemetry_reexports =
  [ "SseTelemetry"; "WebsocketTelemetry"; "ApiError"; "RESPONSES_PATH" ]

let responses_path = "/responses"

let production_agrees () =
  Err.strong_session_required_code = strong_session_required_code
  && Err.strong_session_guidance = strong_session_guidance
  && R.is_azure_provider_name "AZURE" = is_azure_provider_name "AZURE"
  && (match
        parse_http_provider_error
          (J.obj
             [
               ( "error",
                 J.obj
                   [
                     ("code", J.str "cyber_policy");
                     ("message", J.str "flagged");
                     ("codex_cyber_fallback", J.str "daybreak_blue_v1");
                   ] );
               ("response_id", J.str "resp_1");
             ])
          400
      with
     | Some (Err.Cyber_policy { context; _ }) ->
         context.response_id = Some "resp_1" && context.fallback <> None
     | _ -> false)
  && (match
        parse_terminal_provider_error
          (Some
             (J.obj
                [
                  ("code", J.str "model_not_found");
                  ("subreason", J.str "model_not_in_accessible_catalog");
                ]))
          (Some 400)
      with
     | Some (Err.Model_not_found { subreason = Some Err.Model_not_in_accessible_catalog; _ }) ->
         true
     | _ -> false)
