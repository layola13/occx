(* Completeness deepening round 35 (2026-12-25): codex-client
   retry/provider/sse/telemetry + rate-limit + terminal-error
   classification execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   shaping helpers: codex-client/src/retry.rs whole (RetryOn
   should_retry matrix, backoff saturating pow/mul + jitter
   range, record_retry layer/operation table, run_with_retry
   attempt ladder with make_req rebuild, retry-after
   sleep_until vs sleep(delay) split, RetryLimit exhaustion),
   provider.rs whole (azure name, RetryConfig->policy, Provider
   url_for_path query join, build_request defaults,
   websocket_url_for_path scheme arms + parse failure),
   sse.rs whole (raw data forwarding, stream-error mapping,
   closed-before-completion, idle timeout, receiver-closed
   return), telemetry.rs trait surface, http-client
   retry_after.rs (delay capture, delta-seconds vs HTTP-date,
   past-date clamp, deadline/remaining) and error.rs
   (TransportError/StreamError display + retry_after accessor),
   codex-api rate_limits.rs whole (default/all/for-limit header
   families, window has-data gate, credits, header scalar
   parses, limit-id normalization/discovery, rate-limit event
   strict decode, promo, reached type), safety_buffering.rs
   treatment, error.rs ApiError display table + audio kind +
   terminal status matrix + cyber bind, sse/responses_error.rs
   (error/failed classification, header retry advice precedence,
   plaintext delay regex arms).  Async/clock/RNG are host
   callbacks with the same ordering.  Overlap registered only:
   retry/rate-limit shaping from Codex_retry, classification
   from Codex_api_error, header conversion from Codex_sse;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module R = Codex_retry
module E = Codex_api_error
module U = Codex_encoding_utilities

let registry =
  [ "RetryOn should_retry attempt gate";
    "RetryOn http 429/5xx arms";
    "RetryOn transport arms";
    "RetryOn never-retry arms";
    "backoff attempt-zero base";
    "backoff saturating pow/mul";
    "backoff jitter range cast";
    "record_retry layer/operation table";
    "run_with_retry make_req per attempt";
    "run_with_retry retry-after sleep_until";
    "run_with_retry backoff sleep";
    "run_with_retry RetryLimit exhaustion";
    "is_azure_provider_name ci";
    "RetryConfig to_policy";
    "Provider url_for_path slash/query join";
    "Provider build_request defaults";
    "websocket_url_for_path scheme arms";
    "websocket_url_for_path parse failure";
    "sse_stream data forwarding";
    "sse_stream stream error mapping";
    "sse_stream closed before completion";
    "sse_stream idle timeout";
    "sse_stream receiver closed return";
    "RequestTelemetry on_dispatch default";
    "RequestTelemetry on_request surface";
    "RetryAfter from_delay checked add";
    "RetryAfter delta-seconds header";
    "RetryAfter HTTP-date past clamp";
    "RetryAfter deadline/remaining";
    "TransportError display table";
    "TransportError retry_after accessor";
    "StreamError display table";
    "parse_default_rate_limit";
    "parse_all_rate_limits discovery + sort";
    "parse_rate_limit_for_limit normalization";
    "rate limit window has-data gate";
    "credits snapshot required bools";
    "header f64 finite filter";
    "header i64/bool/str parses";
    "header_name_to_limit_id";
    "normalize_limit_id";
    "parse_rate_limit_event strict decode";
    "parse_promo_message trim/filter";
    "parse_rate_limit_reached_type";
    "safety treatment_from_headers";
    "ApiError display table";
    "audio_input_error_kind exact arms";
    "audio_input_error_kind measured formats";
    "parse_terminal_provider_error status matrix";
    "bind_cyber_failure ambiguity strip";
    "parse_error_event header precedence";
    "parse_failed_response malformed ladder";
    "try_parse_retry_delay unit arms";
    "RateLimitError display + From conversion" ]

let registry_count = List.length registry
let codex_provider_client_retry_rate_limit_execution_registry_count =
  registry_count

(* ---------- retry.rs executing form ---------- *)

type sleep_kind = Sleep_until_deadline of int64 | Sleep_delay_ms of int64

type retry_trace = {
  trace_attempt : int64;
  trace_delay_ms : int64;
  trace_layer : string;
  trace_operation : string;
  trace_event_name : string;
  trace_target : string;
}

let record_retry ~attempt ~delay_ms operation =
  let layer, operation_name =
    R.retry_operation_layer_operation operation
  in
  {
    trace_attempt = attempt;
    trace_delay_ms = delay_ms;
    trace_layer = layer;
    trace_operation = operation_name;
    trace_event_name = R.retry_event_name;
    trace_target = R.retry_event_target;
  }

(* run_with_retry: attempts 0..=max_attempts, make_req rebuilt
   each attempt, delay = retry-after remaining else backoff,
   sleep_until(deadline) when advice exists else sleep(delay).
   [now_ms] is sampled when the error is handled. *)
let run_with_retry policy ~make_req ~now_ms ~jitter ~sleep
    ~on_trace op =
  let rec loop attempt =
    let req = make_req () in
    match op req attempt with
    | Ok value -> Ok value
    | Error err ->
        if R.should_retry policy err ~attempt then begin
          let retry_attempt = Int64.add attempt 1L in
          let now = now_ms () in
          let delay_ms, sleep_kind =
            match err with
            | R.Http { retry_after_ms = Some deadline; _ } ->
                let remaining = Int64.sub deadline now in
                let remaining =
                  if remaining < 0L then 0L else remaining
                in
                (remaining, Sleep_until_deadline deadline)
            | _ ->
                let delay =
                  R.backoff_with_jitter
                    ~base_delay_ms:policy.R.base_delay_ms
                    ~attempt:retry_attempt ~jitter:(jitter ())
                in
                (delay, Sleep_delay_ms delay)
          in
          on_trace
            (record_retry ~attempt:retry_attempt ~delay_ms
               R.Http_request);
          sleep sleep_kind;
          loop retry_attempt
        end
        else Error err
  in
  if policy.R.max_attempts < 0L then Error R.Retry_limit else loop 0L

(* ---------- provider.rs executing form ---------- *)

type built_request = {
  req_method : string;
  req_url : string;
  req_headers : (string * string) list;
  req_body : string option;
  req_compression : string;
  req_timeout_ms : int64 option;
  req_response_body_limit_bytes : int64 option;
}

let build_request provider ~method_ path =
  {
    req_method = method_;
    req_url = R.url_for_path provider path;
    req_headers = provider.R.headers;
    req_body = None;
    req_compression = "none";
    req_timeout_ms = None;
    req_response_body_limit_bytes = None;
  }

(* Url::parse failure arm: no scheme, empty host for special
   schemes, or whitespace/control in the URL. *)
let websocket_url_result provider path =
  let url = R.url_for_path provider path in
  let has_bad_char =
    String.exists
      (fun c -> Char.code c <= 32 || Char.code c = 127)
      url
  in
  match String.index_opt url ':' with
  | Some i when i > 0 && not has_bad_char ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 i)
      in
      let rest = String.sub url (i + 1) (String.length url - i - 1) in
      let special =
        List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp"; "file" ]
      in
      if special && not (U.starts_with ~prefix:"//" rest) then
        Error "relative URL without a base"
      else if
        special
        && (String.length rest <= 2
           || rest.[2] = '/' || rest.[2] = '?' || rest.[2] = '#')
        && scheme <> "file"
      then Error "empty host"
      else Ok (R.websocket_url_for_path provider path)
  | _ -> Error "relative URL without a base"

(* ---------- sse.rs forwarding loop ---------- *)

type byte_frame =
  | Bytes_data of string
  | Bytes_stream_error of string
  | Bytes_closed
  | Bytes_idle_timeout

type stream_error = Stream_failed of string | Stream_timeout

let stream_error_to_string = function
  | Stream_failed message -> "stream failed: " ^ message
  | Stream_timeout -> "timeout"

(* Forwards raw data: frames; errors/idle timeout are sent as
   Err before exit; a closed receiver returns silently. *)
let sse_forward ~send frames =
  let rec loop = function
    | [] ->
        let _ =
          send
            (Error
               (Stream_failed "stream closed before completion"))
        in
        ()
    | Bytes_data data :: rest ->
        if send (Ok data) then loop rest else ()
    | Bytes_stream_error message :: _ ->
        let _ = send (Error (Stream_failed message)) in
        ()
    | Bytes_closed :: _ ->
        let _ =
          send
            (Error
               (Stream_failed "stream closed before completion"))
        in
        ()
    | Bytes_idle_timeout :: _ ->
        let _ = send (Error Stream_timeout) in
        ()
  in
  loop frames

(* ---------- telemetry.rs ---------- *)

type telemetry = {
  on_dispatch : unit -> unit;
  on_request :
    attempt:int64 ->
    status:int option ->
    error:R.transport_error option ->
    duration_ms:int64 ->
    unit;
}

let telemetry_of_request_telemetry (t : R.request_telemetry) =
  { on_dispatch = t.R.on_dispatch; on_request = t.R.on_request }

(* ---------- retry_after.rs / error.rs ---------- *)

let retry_after_from_delay ~now_ms delay_ms =
  R.retry_after_of_delay_ms ~now_epoch_ms:now_ms delay_ms

let retry_after_from_header ~now_ms value =
  R.parse_retry_after_header ~now_epoch_ms:now_ms value

let transport_retry_after_ms = function
  | R.Http { retry_after_ms; _ } -> retry_after_ms
  | R.Timeout | R.Connection _ | R.Network _ | R.Build _
  | R.Retry_limit | R.Policy _ | R.Response_too_large _ ->
      None

(* ---------- rate_limits.rs executing form ---------- *)

let rate_limit_event_strict payload =
  match J.of_string payload with
  | Error _ -> None
  | Ok json ->
      if J.get_string "type" json <> Some "codex.rate_limits" then
        None
      else
        (* Strict RateLimitEvent decode: wrong-typed optional
           fields fail the whole event upstream. *)
        let bad_string name =
          match J.get name json with
          | None | Some J.Null | Some (J.Str _) -> false
          | Some _ -> true
        in
        let bad_window name =
          match J.get "rate_limits" json with
          | Some (J.Obj _ as details) -> (
              match J.get name details with
              | None | Some J.Null -> false
              | Some (J.Obj _ as window) ->
                  (match J.get "used_percent" window with
                  | Some (J.Num _) -> false
                  | _ -> true)
                  ||
                  (match J.get "window_minutes" window with
                  | None | Some J.Null -> false
                  | Some (J.Num n) -> Int64.of_string_opt n = None
                  | Some _ -> true)
                  ||
                  (match J.get "reset_at" window with
                  | None | Some J.Null -> false
                  | Some (J.Num n) -> Int64.of_string_opt n = None
                  | Some _ -> true)
              | Some _ -> true)
          | None | Some J.Null -> false
          | Some _ -> true
        in
        let bad_credits =
          match J.get "credits" json with
          | None | Some J.Null -> false
          | Some (J.Obj _ as credits) ->
              (match J.get "has_credits" credits with
              | Some (J.Bool _) -> false
              | _ -> true)
              || (match J.get "unlimited" credits with
                 | Some (J.Bool _) -> false
                 | _ -> true)
              ||
              (match J.get "balance" credits with
              | None | Some J.Null | Some (J.Str _) -> false
              | Some _ -> true)
          | Some _ -> true
        in
        if
          bad_string "plan_type" || bad_string "metered_limit_name"
          || bad_string "limit_name" || bad_window "primary"
          || bad_window "secondary" || bad_credits
        then None
        else R.parse_rate_limit_event payload

(* ---------- error.rs / responses_error.rs ---------- *)

let api_error_display = E.to_string

let terminal_error error status =
  E.parse_terminal_provider_error error status

let error_event error headers =
  E.parse_error_event_with_headers error headers

let failed_response response = E.parse_failed_response response

let rate_limit_error_to_api message = E.Rate_limit message

(* Status matrix probe: which (code, status) pairs classify. *)
let terminal_matrix codes statuses =
  List.concat_map
    (fun code ->
      List.filter_map
        (fun status ->
          let error =
            J.obj [ ("code", J.str code); ("message", J.str "m") ]
          in
          match E.parse_terminal_provider_error (Some error) status with
          | Some classified -> Some (code, status, classified)
          | None -> None)
        statuses)
    codes
