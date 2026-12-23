(* Retry / rate-limit policy surface, second-pass breadth.
   Upstream: codex-client/src/retry.rs (RetryPolicy, RetryOn,
   backoff, RetryOperation, run_with_retry), codex-client/src/
   provider.rs (RetryConfig, Provider, is_azure_provider_name),
   codex-client/src/telemetry.rs (RequestTelemetry),
   codex-api/src/rate_limits.rs (RateLimitSnapshot parsing),
   http-client/src/retry_after.rs (RetryAfter), http-client/src/
   error.rs (TransportError classification).
   Reuse: ococ lib/provider_transport.ml has opencode retry
   semantics/names, so per lion criterion the surface is
   re-transcribed; only the mechanism idea (exponential backoff
   with jitter) is shared. No dune dependency on ococ main lib. *)

(* ---------- http-client/src/error.rs: TransportError ---------- *)

type transport_error =
  | Http of { status : int; retry_after_ms : int64 option }
  | Timeout
  | Connection of string
  | Network of string
  | Build of string
  | Retry_limit
  | Policy of string
  | Response_too_large of { limit_bytes : int64 }

let transport_error_to_string = function
  | Http { status; _ } -> Printf.sprintf "http %d: None" status
  | Timeout -> "timeout"
  | Connection msg -> "connection failed: " ^ msg
  | Network msg -> "network error: " ^ msg
  | Build msg -> "request build error: " ^ msg
  | Retry_limit -> "retry limit reached"
  | Policy msg -> msg
  | Response_too_large { limit_bytes } ->
      Printf.sprintf "response body exceeds the %Ld byte limit" limit_bytes

(* ---------- http-client/src/retry_after.rs ---------- *)

(* Retry-After: either delta-seconds or an HTTP-date. Upstream
   stores a deadline instant; here epoch milliseconds. *)
type retry_after = { deadline_epoch_ms : int64 }

let retry_after_of_delta_seconds ~now_epoch_ms seconds =
  { deadline_epoch_ms = Int64.add now_epoch_ms (Int64.mul seconds 1000L) }

let retry_after_remaining_delay_ms ~now_epoch_ms ra =
  let d = Int64.sub ra.deadline_epoch_ms now_epoch_ms in
  if d < 0L then 0L else d

(* HTTP-date parsing (httpdate crate shapes): IMF-fixdate
   "Sun, 06 Nov 1994 08:49:37 GMT", RFC 850
   "Sunday, 06-Nov-94 08:49:37 GMT", asctime
   "Sun Nov  6 08:49:37 1994". Returns epoch seconds (UTC). *)
let month_of_name = function
  | "Jan" -> Some 1
  | "Feb" -> Some 2
  | "Mar" -> Some 3
  | "Apr" -> Some 4
  | "May" -> Some 5
  | "Jun" -> Some 6
  | "Jul" -> Some 7
  | "Aug" -> Some 8
  | "Sep" -> Some 9
  | "Oct" -> Some 10
  | "Nov" -> Some 11
  | "Dec" -> Some 12
  | _ -> None

let epoch_of_utc ~year ~month ~day ~hour ~minute ~second =
  (* days-from-civil (Howard Hinnant), proleptic Gregorian *)
  let y = if month <= 2 then year - 1 else year in
  let era = if y >= 0 then y else y - 399 in
  let era = era / 400 in
  let yoe = y - (era * 400) in
  let mp = (month + 9) mod 12 in
  let doy = ((153 * mp) + 2) / 5 + day - 1 in
  let doe = (yoe * 365) + (yoe / 4) - (yoe / 100) + doy in
  let days = (era * 146097) + doe - 719468 in
  Int64.of_int (((days * 24 + hour) * 60 + minute) * 60 + second)

let parse_hms s =
  match String.split_on_char ':' s with
  | [ h; m; sec ] -> (
      match
        ( int_of_string_opt h,
          int_of_string_opt m,
          int_of_string_opt sec )
      with
      | Some h, Some m, Some sec
        when h >= 0 && h < 24 && m >= 0 && m < 60 && sec >= 0 && sec <= 60 ->
          Some (h, m, sec)
      | _ -> None)
  | _ -> None

let parse_http_date value =
  let v = String.trim value in
  let fields =
    String.split_on_char ' ' v |> List.filter (fun f -> f <> "")
  in
  let finish ~year ~month ~day hms =
    match (month_of_name month, int_of_string_opt day, parse_hms hms) with
    | Some month, Some day, Some (hour, minute, second)
      when day >= 1 && day <= 31 && year >= 1970 && year <= 9999 ->
        Some (epoch_of_utc ~year ~month ~day ~hour ~minute ~second)
    | _ -> None
  in
  match fields with
  (* IMF-fixdate: Sun, 06 Nov 1994 08:49:37 GMT *)
  | [ _dow; day; month; year; hms; "GMT" ] -> (
      match int_of_string_opt year with
      | Some year -> finish ~year ~month ~day hms
      | None -> None)
  (* RFC 850: Sunday, 06-Nov-94 08:49:37 GMT *)
  | [ _dow; date; hms; "GMT" ] -> (
      match String.split_on_char '-' date with
      | [ day; month; yy ] -> (
          match int_of_string_opt yy with
          | Some yy ->
              let year = if yy >= 70 then 1900 + yy else 2000 + yy in
              finish ~year ~month ~day hms
          | None -> None)
      | _ -> None)
  (* asctime: Sun Nov  6 08:49:37 1994 *)
  | [ _dow; month; day; hms; year ] -> (
      match int_of_string_opt year with
      | Some year -> finish ~year ~month ~day hms
      | None -> None)
  | _ -> None

(* Parse a Retry-After header value: nonnegative delta-seconds,
   else an HTTP-date (past dates clamp to zero delay upstream:
   duration_since(...).unwrap_or_default()). *)
let parse_retry_after_header ~now_epoch_ms value =
  let v = String.trim value in
  let all_digits =
    v <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') v
  in
  if all_digits then
    match Int64.of_string_opt v with
    | Some secs -> Some (retry_after_of_delta_seconds ~now_epoch_ms secs)
    | None -> None
  else
    match parse_http_date v with
    | Some epoch_s ->
        let deadline_ms = Int64.mul epoch_s 1000L in
        Some
          {
            deadline_epoch_ms =
              (if deadline_ms < now_epoch_ms then now_epoch_ms
               else deadline_ms);
          }
    | None -> None

(* ---------- codex-client/src/retry.rs ---------- *)

type retry_on = {
  retry_429 : bool;
  retry_5xx : bool;
  retry_transport : bool;
}

type retry_policy = {
  max_attempts : int64;
  base_delay_ms : int64;
  retry_on : retry_on;
}

let should_retry policy err ~attempt =
  if attempt >= policy.max_attempts then false
  else
    match err with
    | Http { status; _ } ->
        (policy.retry_on.retry_429 && status = 429)
        || (policy.retry_on.retry_5xx && status >= 500 && status < 600)
    | Timeout | Connection _ | Network _ -> policy.retry_on.retry_transport
    | Build _ | Retry_limit | Policy _ | Response_too_large _ -> false

(* backoff: attempt 0 -> base; else base * 2^(attempt-1) with
   jitter uniform in [0.9, 1.1). [jitter] is injected for tests;
   production passes [random_jitter]. *)
let backoff_with_jitter ~base_delay_ms ~attempt ~jitter =
  if attempt = 0L then base_delay_ms
  else
    let exp = Int64.shift_left 1L (Int64.to_int (Int64.sub attempt 1L)) in
    let raw = Int64.mul base_delay_ms exp in
    Int64.of_float (Int64.to_float raw *. jitter)

let random_jitter () = 0.9 +. Random.float 0.2

let backoff ~base_delay_ms ~attempt =
  backoff_with_jitter ~base_delay_ms ~attempt ~jitter:(random_jitter ())

type retry_operation =
  | Http_request
  | Sampling
  | Local_compaction
  | Remote_compaction_v2

(* record_retry! telemetry layer/operation spellings, verbatim. *)
let retry_operation_layer_operation = function
  | Http_request -> ("http", "request")
  | Sampling -> ("stream", "sampling")
  | Local_compaction -> ("stream", "local_compaction")
  | Remote_compaction_v2 -> ("stream", "remote_compaction_v2")

let retry_event_name = "codex.retry"
let retry_event_target = "codex_otel.trace_safe"

(* run_with_retry, synchronous form: [op attempt] returns Ok or a
   transport_error; [sleep_ms] is injected (Unix.sleepf in prod).
   Delay prefers the error's Retry-After over backoff, exactly as
   upstream. Attempts run 0..=max_attempts inclusive. *)
let run_with_retry policy ~sleep_ms ~on_retry op =
  let rec loop attempt =
    match op attempt with
    | Ok v -> Ok v
    | Error err ->
        if should_retry policy err ~attempt then begin
          let retry_attempt = Int64.add attempt 1L in
          let delay_ms =
            match err with
            | Http { retry_after_ms = Some d; _ } -> d
            | _ ->
                backoff ~base_delay_ms:policy.base_delay_ms
                  ~attempt:retry_attempt
          in
          on_retry ~attempt:retry_attempt ~delay_ms;
          sleep_ms delay_ms;
          loop retry_attempt
        end
        else Error err
  in
  if policy.max_attempts < 0L then Error Retry_limit else loop 0L

(* ---------- codex-client/src/provider.rs ---------- *)

let is_azure_provider_name name =
  String.lowercase_ascii name = "azure"

type retry_config = {
  cfg_max_attempts : int64;
  cfg_base_delay_ms : int64;
  cfg_retry_429 : bool;
  cfg_retry_5xx : bool;
  cfg_retry_transport : bool;
}

let retry_config_to_policy c =
  {
    max_attempts = c.cfg_max_attempts;
    base_delay_ms = c.cfg_base_delay_ms;
    retry_on =
      {
        retry_429 = c.cfg_retry_429;
        retry_5xx = c.cfg_retry_5xx;
        retry_transport = c.cfg_retry_transport;
      };
  }

type api_provider = {
  name : string;
  base_url : string;
  query_params : (string * string) list option;
  headers : (string * string) list;
  retry : retry_config;
  stream_idle_timeout_ms : int64;
}

let trim_end_slashes s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '/' do
    decr n
  done;
  String.sub s 0 !n

let trim_start_slashes s =
  let i = ref 0 in
  while !i < String.length s && s.[!i] = '/' do
    incr i
  done;
  String.sub s !i (String.length s - !i)

let url_for_path provider path =
  let base = trim_end_slashes provider.base_url in
  let path = trim_start_slashes path in
  let url = if path = "" then base else base ^ "/" ^ path in
  match provider.query_params with
  | Some ((_ :: _) as params) ->
      url ^ "?"
      ^ String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) params)
  | _ -> url

(* websocket_url_for_path: http->ws, https->wss, ws/wss and other
   schemes unchanged (upstream returns the URL as-is). *)
let websocket_url_for_path provider path =
  let url = url_for_path provider path in
  let swap from_prefix to_prefix =
    let n = String.length from_prefix in
    if String.length url >= n && String.sub url 0 n = from_prefix then
      Some (to_prefix ^ String.sub url n (String.length url - n))
    else None
  in
  match swap "https://" "wss://" with
  | Some u -> u
  | None -> (
      match swap "http://" "ws://" with Some u -> u | None -> url)

(* ---------- codex-client/src/telemetry.rs ---------- *)

type request_telemetry = {
  on_dispatch : unit -> unit;
  on_request :
    attempt:int64 ->
    status:int option ->
    error:transport_error option ->
    duration_ms:int64 ->
    unit;
}

let noop_telemetry =
  { on_dispatch = (fun () -> ()); on_request = (fun ~attempt:_ ~status:_ ~error:_ ~duration_ms:_ -> ()) }

(* ---------- codex-api/src/rate_limits.rs ---------- *)

module J = Codex_json

type rate_limit_window = {
  used_percent : float;
  window_minutes : int64 option;
  resets_at : int64 option;
}

type credits_snapshot = {
  has_credits : bool;
  unlimited : bool;
  balance : string option;
}

type rate_limit_snapshot = {
  limit_id : string option;
  limit_name : string option;
  normal_model_slug : string option;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : credits_snapshot option;
  individual_limit : J.t option;
  spend_control_reached : bool option;
  plan_type : string option;
  rate_limit_reached_type : string option;
}

type rate_limit_error = { message : string }

let header_get headers name =
  let name = String.lowercase_ascii name in
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

let parse_header_f64 headers name =
  match header_get headers name with
  | Some v -> (
      match float_of_string_opt (String.trim v) with
      | Some f when Float.is_finite f -> Some f
      | _ -> None)
  | None -> None

let parse_header_i64 headers name =
  match header_get headers name with
  | Some v -> Int64.of_string_opt (String.trim v)
  | None -> None

let parse_header_bool headers name =
  match header_get headers name with
  | Some v ->
      let v = String.trim v in
      if String.lowercase_ascii v = "true" || v = "1" then Some true
      else if String.lowercase_ascii v = "false" || v = "0" then Some false
      else None
  | None -> None

let normalize_limit_id name =
  String.map
    (fun c -> if c = '-' then '_' else Char.lowercase_ascii c)
    (String.trim name)

let parse_rate_limit_window headers used_h minutes_h reset_h =
  match parse_header_f64 headers used_h with
  | None -> None
  | Some used_percent ->
      let window_minutes = parse_header_i64 headers minutes_h in
      let resets_at = parse_header_i64 headers reset_h in
      let has_data =
        used_percent <> 0.0
        || (match window_minutes with Some m -> m <> 0L | None -> false)
        || resets_at <> None
      in
      if has_data then Some { used_percent; window_minutes; resets_at }
      else None

let parse_credits_snapshot headers =
  match
    ( parse_header_bool headers "x-codex-credits-has-credits",
      parse_header_bool headers "x-codex-credits-unlimited" )
  with
  | Some has_credits, Some unlimited ->
      let balance =
        match header_get headers "x-codex-credits-balance" with
        | Some v ->
            let v = String.trim v in
            if v = "" then None else Some v
        | None -> None
      in
      Some { has_credits; unlimited; balance }
  | _ -> None

let parse_rate_limit_for_limit headers limit_id =
  let normalized_limit =
    let raw =
      match limit_id with
      | Some s when String.trim s <> "" -> String.trim s
      | _ -> "codex"
    in
    String.map
      (fun c -> if c = '_' then '-' else Char.lowercase_ascii c)
      raw
  in
  let prefix = "x-" ^ normalized_limit in
  let primary =
    parse_rate_limit_window headers
      (prefix ^ "-primary-used-percent")
      (prefix ^ "-primary-window-minutes")
      (prefix ^ "-primary-reset-at")
  in
  let secondary =
    parse_rate_limit_window headers
      (prefix ^ "-secondary-used-percent")
      (prefix ^ "-secondary-window-minutes")
      (prefix ^ "-secondary-reset-at")
  in
  let limit_name =
    match header_get headers (prefix ^ "-limit-name") with
    | Some v ->
        let v = String.trim v in
        if v = "" then None else Some v
    | None -> None
  in
  Some
    {
      limit_id = Some (normalize_limit_id normalized_limit);
      limit_name;
      normal_model_slug = None;
      primary;
      secondary;
      credits = parse_credits_snapshot headers;
      individual_limit = None;
      spend_control_reached = None;
      plan_type = None;
      rate_limit_reached_type = None;
    }

let parse_default_rate_limit headers =
  parse_rate_limit_for_limit headers None

let has_rate_limit_data s =
  s.primary <> None || s.secondary <> None || s.credits <> None

let header_name_to_limit_id header_name =
  let suffix = "-primary-used-percent" in
  let n = String.length header_name and m = String.length suffix in
  if n > m && String.sub header_name (n - m) m = suffix then
    let prefix = String.sub header_name 0 (n - m) in
    if String.length prefix > 2 && String.sub prefix 0 2 = "x-" then
      Some (normalize_limit_id (String.sub prefix 2 (String.length prefix - 2)))
    else None
  else None

let parse_all_rate_limits headers =
  let snapshots =
    match parse_default_rate_limit headers with
    | Some s -> [ s ]
    | None -> []
  in
  let ids =
    headers
    |> List.filter_map (fun (k, _) ->
           header_name_to_limit_id (String.lowercase_ascii k))
    |> List.filter (fun id -> id <> "codex")
    |> List.sort_uniq String.compare
  in
  snapshots
  @ List.filter_map
      (fun id ->
        match parse_rate_limit_for_limit headers (Some id) with
        | Some s when has_rate_limit_data s -> Some s
        | _ -> None)
      ids

(* codex.rate_limits stream event payload. *)
let parse_rate_limit_event payload =
  match J.of_string payload with
  | Error _ -> None
  | Ok j -> (
      match J.get "type" j with
      | Some (J.Str "codex.rate_limits") ->
          let window key =
            match J.get "rate_limits" j with
            | Some details -> (
                match J.get key details with
                | Some w -> (
                    match J.get "used_percent" w with
                    | Some (J.Num n) ->
                        Some
                          {
                            used_percent =
                              (try float_of_string n with _ -> 0.0);
                            window_minutes =
                              (match J.get "window_minutes" w with
                              | Some (J.Num m) -> Int64.of_string_opt m
                              | _ -> None);
                            resets_at =
                              (match J.get "reset_at" w with
                              | Some (J.Num m) -> Int64.of_string_opt m
                              | _ -> None);
                          }
                    | _ -> None)
                | None -> None)
            | None -> None
          in
          let credits =
            match J.get "credits" j with
            | Some c -> (
                match (J.get "has_credits" c, J.get "unlimited" c) with
                | Some (J.Bool has_credits), Some (J.Bool unlimited) ->
                    Some
                      {
                        has_credits;
                        unlimited;
                        balance =
                          (match J.get "balance" c with
                          | Some (J.Str s) -> Some s
                          | _ -> None);
                      }
                | _ -> None)
            | None -> None
          in
          let limit_id =
            match
              (J.get "metered_limit_name" j, J.get "limit_name" j)
            with
            | Some (J.Str s), _ -> normalize_limit_id s
            | _, Some (J.Str s) -> normalize_limit_id s
            | _ -> "codex"
          in
          Some
            {
              limit_id = Some limit_id;
              limit_name = None;
              normal_model_slug = None;
              primary = window "primary";
              secondary = window "secondary";
              credits;
              individual_limit = None;
              spend_control_reached = None;
              plan_type =
                (match J.get "plan_type" j with
                | Some (J.Str s) -> Some s
                | _ -> None);
              rate_limit_reached_type = None;
            }
      | _ -> None)

let parse_promo_message headers =
  match header_get headers "x-codex-promo-message" with
  | Some v ->
      let v = String.trim v in
      if v = "" then None else Some v
  | None -> None

let parse_rate_limit_reached_type headers =
  match header_get headers "x-codex-rate-limit-reached-type" with
  | Some v ->
      let v = String.trim v in
      if v = "" then None else Some v
  | None -> None
