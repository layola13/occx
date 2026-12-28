(* Completeness deepening round 55 (2026-12-25): direct-tool
   timing + critical-path + turn-milestones/tool-call-id +
   response-debug-context execution本体, semantic 1:1 at
   52baeae.  Earlier rounds transcribed these as shaping over
   supplied segments (Codex_attachment_diagnostics_timing
   section 6, Codex_agent_registration_verification section 6,
   Codex_statsig_cloud_config_webrtc / Codex_analytics_
   statsig_otel debug sections); this module executes
   utils/critical-path whole (append clipping and empty-segment
   drop, depth-limit collapse to Unknown from the origin,
   latest tie, join selecting the releasing branch and resuming
   as Tools, exclusive durations with Overhead gaps, sampling-
   engine intact-only timing, review-overhead union and its
   incompleteness rules), review/sampling execution state
   machines (observe/attempt/started/completed/mark-unknown/
   seal), direct-tool-timing recorder + runtime gate whole
   (batch latest tie, duplicate call-id attribution
   invalidation, identity-keyed guards after reuse, user-wait
   precedence over auto-review, snapshot cutoff, finish-once,
   owner-for-turn weak upgrade, parallel/exclusive gate
   dependency and drop order), turn-milestones watches
   (take-once registration, pending filter, one-shot claim,
   deliver), tool-call-id transparent identity, and
   response-debug-context whole (first header value, visible-
   ASCII readability, empty IDs absent but empty auth error
   kept, preferred request-id order, standard-base64
   x-error-json error.code chain, transport/api gates, and
   every telemetry message spelling with bodies omitted).
   Clock readings are injected integers with upstream ordering;
   no credential values appear in fields or errors.  Overlap
   registered only: shaping from the modules above; nothing
   replaced.  DEMO web_search/default tool supply and the
   permissions bridge are untouched.  ococ overlap unchanged. *)

module J = Codex_json
module A = Codex_attachment_diagnostics_timing
module S = Codex_statsig_cloud_config_webrtc
module O = Codex_analytics_statsig_otel

let registry =
  [
    "critical append clips overlap to previous end";
    "critical append empty reversed segment ignored";
    "critical append depth limit collapses unknown origin";
    "critical latest later wins tie keeps self";
    "critical join releasing branch resumes tools";
    "critical join dependency earlier keeps self branch";
    "critical durations gaps overhead exclusive";
    "critical durations window clips segments";
    "critical durations unknown voids subcomponents";
    "critical durations empty window zero";
    "critical sampling engine intact interval only";
    "critical sampling engine clipped or overlong none";
    "critical review overhead union clipped";
    "critical review overhead unobserved unknown pending none";
    "review observe after seal ignored";
    "review attempt finish known unknown underflow";
    "review started duplicate instant unknown";
    "review completed reversed unknown repeated harmless";
    "review mark unknown seal freezes callbacks";
    "sampling complete once first timing wins";
    "direct batch pending latest tie earlier";
    "direct start prefix tools segment from prefix end";
    "direct duplicate call id invalidates all paths";
    "direct join unique only missing history unknown";
    "direct join dependency path selected";
    "direct snapshot cutoff before segment none";
    "direct user wait precedence over review";
    "direct blocking record until before register";
    "direct blocking drop seal record unregister";
    "direct blocking drop after finish harmless";
    "direct finish once seals reviews batch records";
    "direct owner for turn match weak alive";
    "direct review for turn owner gate";
    "gate parallel depends writer exclusive latest";
    "gate admit only dependency ended after start";
    "gate drop finishes then writer latest update";
    "milestone registration take once";
    "milestone pending filter after claim";
    "milestone claim once predicate candidate";
    "milestone deliver observation observer";
    "tool call id transparent display ordering";
    "debug first header value wins unreadable absent";
    "debug visible ascii readability nonascii absent";
    "debug empty ids absent empty auth error kept";
    "debug preferred request id order azure fallback";
    "debug cf ray auth error fields";
    "debug error json standard base64 code chain";
    "debug error json urlsafe unpadded rejected";
    "debug error json nonstring code absent";
    "debug transport http headers gate only";
    "debug api transport wrapper gate only";
    "telemetry transport http status body omitted";
    "telemetry transport fixed phrases detail passthrough";
    "telemetry api fixed phrases bodies omitted";
    "telemetry api websocket too large display wording";
    "telemetry api stream detail passthrough";
  ]

let registry_count = List.length registry

(* ---------- critical path execution ---------- *)

type work_kind = A.work_kind =
  | Work_sampling
  | Work_compaction
  | Work_auto_review
  | Work_user_wait
  | Work_tools
  | Work_overhead
  | Work_unknown

type segment = A.path_segment = {
  seg_start : int;
  seg_end : int;
  seg_kind : work_kind;
  seg_reviews : int list;
}

type path = segment list

let path_end = A.path_end
let path_work = A.path_work
let path_auto_review = A.path_auto_review
let path_latest = A.path_latest
let path_join = A.path_join
let path_durations = A.path_durations

(* Sampling execution: complete() freezes once; timing() only
   for the exact unclipped interval whose engine total fits. *)
type sampling_execution = {
  sampling_start : int;
  mutable sampling_completed : (int * (int * int) option) option;
}

let sampling_create start =
  { sampling_start = start; sampling_completed = None }

let sampling_complete execution finish timing =
  match execution.sampling_completed with
  | Some _ -> ()
  | None -> execution.sampling_completed <- Some (finish, timing)

let sampling_timing execution start finish =
  match execution.sampling_completed with
  | Some (completed, Some (ttft, generation))
    when start = execution.sampling_start && finish = completed
         && ttft + generation <= finish - start ->
      Some (ttft, generation)
  | _ -> None

(* Review execution state machine. *)
type review_execution = {
  mutable observed : bool;
  mutable sealed : bool;
  mutable unknown : bool;
  mutable pending : int list;
  mutable pending_attempts : int;
  mutable intervals : (int * int) list;
}

let review_create () =
  { observed = false;
    sealed = false;
    unknown = false;
    pending = [];
    pending_attempts = 0;
    intervals = [] }

let review_observe review =
  if not review.sealed then review.observed <- true

let review_start_attempt review =
  if not review.sealed then
    review.pending_attempts <- review.pending_attempts + 1

let review_attempt_finished review known =
  if not review.sealed then begin
    if review.pending_attempts > 0 then
      review.pending_attempts <- review.pending_attempts - 1
    else review.unknown <- true;
    if not known then review.unknown <- true
  end

let review_started review started_at =
  if not review.sealed then begin
    if List.mem started_at review.pending then review.unknown <- true
    else review.pending <- started_at :: review.pending
  end

let review_completed review started_at completed_at =
  if not review.sealed then begin
    review.pending <- List.filter (fun at -> at <> started_at) review.pending;
    if completed_at < started_at then review.unknown <- true
    else review.intervals <- (started_at, completed_at) :: review.intervals
  end

let review_mark_unknown review =
  if not review.sealed then review.unknown <- true

let review_seal review = review.sealed <- true

let review_overhead reviews start finish =
  if reviews = [] then None
  else if
    List.exists
      (fun review ->
        (not review.observed) || review.unknown || review.pending <> []
        || review.pending_attempts > 0)
      reviews
  then None
  else
    let intervals =
      List.concat_map
        (fun review ->
          List.filter_map
            (fun (left, right) ->
              let left = max left start and right = min right finish in
              if left < right then Some (left, right) else None)
            review.intervals)
        reviews
      |> List.sort compare
    in
    let execution = ref 0 and covered_until = ref start in
    List.iter
      (fun (left, right) ->
        if right > !covered_until then begin
          execution := !execution + (right - max left !covered_until);
          covered_until := right
        end)
      intervals;
    Some (max 0 (finish - start - !execution))

(* Durations with subcomponents: Unknown in the window voids
   both sampling-engine and auto-review-overhead. *)
type durations = {
  totals : A.path_durations;
  sampling_engine : (int * int) option;
  auto_review_overhead : int option;
}

let durations_with_subcomponents path start finish ~sampling ~reviews =
  let totals = path_durations path start finish in
  let voided = totals.A.pd_unknown > 0 in
  let sampling_engine =
    if voided then None
    else
      match sampling with
      | None -> Some (0, 0)
      | Some (execution, seg_start, seg_end) ->
          let clipped_start = max start seg_start in
          let clipped_end = min finish seg_end in
          if clipped_start < clipped_end then
            sampling_timing execution clipped_start clipped_end
          else Some (0, 0)
  in
  let auto_review_overhead =
    if voided then None
    else if totals.A.pd_auto_review = 0 then Some 0
    else review_overhead reviews start finish
  in
  { totals; sampling_engine; auto_review_overhead }

(* ---------- direct tool timing execution ---------- *)

(* The recorder itself is the production state machine; this
   layer drives it with guard lifetimes (drop = finish/drop
   calls) in upstream order. *)
type guard = { call_id : string; identity : int; mutable dropped : bool }

let start_call timings ~call_id ~batch ~started_at ~prefix =
  let identity =
    A.start_direct_call timings ~call_id ~batch ~started_at ~prefix
  in
  { call_id; identity; dropped = false }

let guard_finish timings guard ~now =
  if guard.dropped then None
  else begin
    guard.dropped <- true;
    A.direct_tool_finish timings ~call_id:guard.call_id
      ~identity:guard.identity ~now
  end

let guard_drop timings guard ~now = ignore (guard_finish timings guard ~now)

type blocking_guard = {
  blocking_call_id : string;
  blocking_identity : int;
  blocking : A.blocking_kind * int option;
  mutable blocking_dropped : bool;
}

let start_blocking_guard timings guard ~kind ~now =
  match
    A.start_blocking timings ~call_id:guard.call_id ~identity:guard.identity
      ~kind ~now
  with
  | None -> None
  | Some blocking ->
      Some
        { blocking_call_id = guard.call_id;
          blocking_identity = guard.identity;
          blocking;
          blocking_dropped = false }

let blocking_drop timings guard ~now =
  if not guard.blocking_dropped then begin
    guard.blocking_dropped <- true;
    A.blocking_guard_drop timings ~call_id:guard.blocking_call_id
      ~identity:guard.blocking_identity ~guard:guard.blocking ~now
  end

(* ---------- turn milestones execution ---------- *)

type candidate = {
  text : string;
  response_id : string option;
  item_id : string;
}

type 'a watch = { predicate : 'a -> bool; mutable pending : bool }

let watch_create predicate = { predicate; pending = true }
let watch_is_pending watch = watch.pending

let watch_try_claim watch =
  let was = watch.pending in
  watch.pending <- false;
  was

let watch_matches watch value = watch.predicate value

type 'a observation = {
  thread_id : string;
  turn_id : string;
  source : [ `Assistant_text of string option * string
           | `Direct_tool_start of string * string ];
  cutoff : int;
  elapsed : int;
  critical_path : 'a;
}

type 'a active_watches = {
  assistant_text : candidate watch option;
  direct_apps_tool_start : string watch option;
  observer : 'a observation -> unit;
}

type 'a registration = { mutable active : 'a active_watches option }

let registration_create ~assistant_text ~direct_apps_tool_start ~observer =
  { active =
      Some
        { assistant_text = Option.map watch_create assistant_text;
          direct_apps_tool_start =
            Option.map watch_create direct_apps_tool_start;
          observer } }

let registration_take registration =
  let active = registration.active in
  registration.active <- None;
  active

let active_assistant_text active =
  match active.assistant_text with
  | Some watch when watch_is_pending watch -> Some watch
  | _ -> None

let active_direct_apps active =
  match active.direct_apps_tool_start with
  | Some watch when watch_is_pending watch -> Some watch
  | _ -> None

let active_deliver active observation = active.observer observation

(* ---------- tool-call-id ---------- *)

type tool_call_id = string

let tool_call_id_of_string id : tool_call_id = id
let tool_call_id_to_string (id : tool_call_id) = id
let tool_call_id_to_json id = J.str id

let tool_call_id_of_json = function J.Str id -> Some id | _ -> None

(* ---------- response debug context execution ---------- *)

type headers = (string * string) list

let header_readable value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <= 126))
    value

let header_first headers name =
  let name = String.lowercase_ascii name in
  let rec go = function
    | [] -> None
    | (key, value) :: rest ->
        if String.lowercase_ascii key = name then
          if header_readable value then Some value else None
        else go rest
  in
  go headers

let header_id headers name =
  match header_first headers name with
  | Some value when value <> "" -> Some value
  | _ -> None

let preferred_request_id headers =
  match header_id headers "x-request-id" with
  | Some _ as found -> found
  | None -> (
      match header_id headers "x-oai-request-id" with
      | Some _ as found -> found
      | None -> (
          match header_id headers "x-openai-request-id" with
          | Some _ as found -> found
          | None -> header_id headers "x-ms-request-id"))

let standard_base64_decode = O.debug_standard_base64_decode

type debug_context = {
  request_id : string option;
  cf_ray : string option;
  auth_error : string option;
  auth_error_code : string option;
}

let debug_default =
  { request_id = None; cf_ray = None; auth_error = None;
    auth_error_code = None }

let debug_from_headers headers =
  let auth_error_code =
    Option.bind (header_first headers "x-error-json") (fun encoded ->
        Option.bind (standard_base64_decode encoded) (fun decoded ->
            match J.of_string decoded with
            | Ok json ->
                Option.bind (J.get "error" json) (fun error ->
                    J.get_string "code" error)
            | Error _ -> None))
  in
  { request_id = preferred_request_id headers;
    cf_ray = header_id headers "cf-ray";
    auth_error = header_first headers "x-openai-authorization-error";
    auth_error_code }

type transport_error =
  | Transport_http of int * headers option
  | Transport_retry_limit
  | Transport_response_too_large
  | Transport_timeout
  | Transport_connection of string
  | Transport_network of string
  | Transport_build of string
  | Transport_policy of string

let debug_from_transport = function
  | Transport_http (_, Some headers) -> debug_from_headers headers
  | _ -> debug_default

type api_error =
  | Api_transport of transport_error
  | Api_status of int
  | Api_stream of string
  | Api_websocket_message_too_large
  | Api_content_filter
  | Api_response_incomplete
  | Api_context_window_exceeded
  | Api_spend_limit_exceeded
  | Api_quota_exceeded
  | Api_usage_not_included
  | Api_session_budget_exceeded
  | Api_retryable
  | Api_rate_limit_exceeded
  | Api_rate_limit
  | Api_model_not_found
  | Api_access_program_not_enabled
  | Api_strong_session_required
  | Api_content_policy_violation
  | Api_invalid_request
  | Api_invalid_audio_input
  | Api_invalid_prompt
  | Api_cyber_policy
  | Api_inference_hook_denied
  | Api_bio_policy
  | Api_misalignment_policy_violation
  | Api_server_overloaded
  | Api_policy_capacity_unavailable
  | Api_flex_unavailable

let debug_from_api_error = function
  | Api_transport transport -> debug_from_transport transport
  | _ -> debug_default

let telemetry_transport_message = function
  | Transport_http (status, _) -> Printf.sprintf "http %d" status
  | Transport_retry_limit -> "retry limit reached"
  | Transport_response_too_large -> "response body too large"
  | Transport_timeout -> "timeout"
  | Transport_connection detail
  | Transport_network detail
  | Transport_build detail
  | Transport_policy detail ->
      detail

let telemetry_api_message = function
  | Api_transport transport -> telemetry_transport_message transport
  | Api_status status -> Printf.sprintf "api error %d" status
  | Api_stream detail -> detail
  | Api_websocket_message_too_large ->
      "websocket request exceeds the peer's message size limit"
  | Api_content_filter ->
      "Incomplete response returned, reason: content_filter"
  | Api_response_incomplete -> "incomplete response"
  | Api_context_window_exceeded -> "context window exceeded"
  | Api_spend_limit_exceeded | Api_quota_exceeded -> "quota exceeded"
  | Api_usage_not_included -> "usage not included"
  | Api_session_budget_exceeded -> "session budget exceeded"
  | Api_retryable -> "retryable error"
  | Api_rate_limit_exceeded -> "rate limit exceeded"
  | Api_rate_limit -> "rate limit"
  | Api_model_not_found -> "model not found"
  | Api_access_program_not_enabled -> "access program not enabled"
  | Api_strong_session_required -> "stronger sign-in required"
  | Api_content_policy_violation -> "content policy violation"
  | Api_invalid_request | Api_invalid_audio_input | Api_invalid_prompt ->
      "invalid request"
  | Api_cyber_policy -> "cyber policy"
  | Api_inference_hook_denied -> "inference hook denied"
  | Api_bio_policy -> "bio policy"
  | Api_misalignment_policy_violation -> "misalignment policy violation"
  | Api_server_overloaded -> "server overloaded"
  | Api_policy_capacity_unavailable ->
      "policy-restricted capacity unavailable"
  | Api_flex_unavailable -> "flex capacity unavailable"

(* ---------- production agreement ---------- *)

let production_agrees () =
  let clipped = path_work (path_work [] 0 10 Work_tools) 5 12 Work_tools in
  clipped
  = [ { seg_start = 0; seg_end = 10; seg_kind = Work_tools; seg_reviews = [] };
      { seg_start = 10; seg_end = 12; seg_kind = Work_tools; seg_reviews = [] } ]
  && path_work clipped 12 12 Work_tools = clipped
  && path_join (path_work [] 0 5 Work_tools) 5 9
       (path_work [] 0 7 Work_sampling)
     = [ { seg_start = 0; seg_end = 7; seg_kind = Work_sampling;
           seg_reviews = [] };
         { seg_start = 7; seg_end = 9; seg_kind = Work_tools;
           seg_reviews = [] } ]
  && (let totals =
        path_durations
          (path_work (path_work [] 2 4 Work_tools) 6 8 Work_user_wait)
          0 10
      in
      totals.A.pd_tools = 2 && totals.A.pd_user_wait = 2
      && totals.A.pd_overhead = 6)
  && A.work_kind_name Work_sampling = "sampling"
  && A.work_kind_name Work_overhead = "overhead"
  && (let review = review_create () in
      review_observe review;
      review_started review 2;
      review_completed review 2 5;
      review_overhead [ review ] 0 10 = Some 7)
  && (let review = review_create () in
      review_overhead [ review ] 0 10 = None)
  && (let execution = sampling_create 0 in
      sampling_complete execution 10 (Some (3, 4));
      sampling_complete execution 10 (Some (9, 9));
      sampling_timing execution 0 10 = Some (3, 4)
      && sampling_timing execution 0 9 = None)
  && (let timings = A.direct_tool_timings_create () in
      let batch = A.tool_batch_create () in
      let guard =
        start_call timings ~call_id:"c" ~batch ~started_at:0
          ~prefix:(Some [])
      in
      let review =
        start_blocking_guard timings guard ~kind:A.Blocking_auto_review
          ~now:1
      in
      let wait =
        start_blocking_guard timings guard ~kind:A.Blocking_user_wait ~now:2
      in
      (match (review, wait) with
       | Some review, Some wait ->
           blocking_drop timings wait ~now:4;
           blocking_drop timings review ~now:5;
           guard_finish timings guard ~now:6 <> None
           && guard_finish timings guard ~now:7 = None
           && A.tool_batch_completed batch <> None
       | _ -> false))
  && (let registration =
        registration_create
          ~assistant_text:(Some (fun candidate -> candidate.text = "hi"))
          ~direct_apps_tool_start:None ~observer:(fun _ -> ())
      in
      match registration_take registration with
      | Some active ->
          registration_take registration = None
          && (match active_assistant_text active with
              | Some watch ->
                  watch_matches watch
                    { text = "hi"; response_id = None; item_id = "i" }
                  && watch_try_claim watch
                  && active_assistant_text active = None
              | None -> false)
      | None -> false)
  && tool_call_id_of_json (tool_call_id_to_json "call-1") = Some "call-1"
  && (let context =
        debug_from_headers
          [ ("x-request-id", "\xff"); ("x-oai-request-id", "req-auth");
            ("cf-ray", "ray-auth");
            ("x-openai-authorization-error", "");
            ( "x-error-json",
              "eyJlcnJvciI6eyJjb2RlIjoidG9rZW5fZXhwaXJlZCJ9fQ==" ) ]
      in
      context.request_id = Some "req-auth"
      && context.cf_ray = Some "ray-auth"
      && context.auth_error = Some ""
      && context.auth_error_code = Some "token_expired")
  && debug_from_headers [ ("x-ms-request-id", "azure-id") ]
     = { debug_default with request_id = Some "azure-id" }
  && debug_from_headers [ ("x-request-id", "caf\xc3\xa9") ] = debug_default
  && O.response_debug_from_headers [ ("x-request-id", "caf\xc3\xa9") ]
     = O.response_debug_default
  && O.debug_auth_error_code
       [ ("x-error-json", "eyJlcnJvciI6eyJjb2RlIjoidG9rZW5fZXhwaXJlZCJ9fQ") ]
     = None
  && S.telemetry_api_error_message `Websocket_message_too_large
     = "websocket request exceeds the peer's message size limit"
  && O.telemetry_api_error_message ~kind:"WebsocketMessageTooLarge"
       ~status:0 ~detail:"ignored"
     = "websocket request exceeds the peer's message size limit"
  && telemetry_api_message Api_websocket_message_too_large
     = "websocket request exceeds the peer's message size limit"
  && telemetry_transport_message (Transport_http (401, None)) = "http 401"
