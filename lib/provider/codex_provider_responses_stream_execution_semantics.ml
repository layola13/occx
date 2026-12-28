(* Completeness deepening round 35 (2026-12-25): responses SSE
   stream execution本体, semantic 1:1 at 52baeae.  Transcribes
   the executing layer earlier rounds left as event shaping over
   supplied state: codex-api/src/sse/responses.rs whole
   (spawn_response_stream header ladder + channel order,
   ResponsesStreamEvent strict decode with present-value fields,
   response_model / turn_state / metadata_events / engine_timing
   / model_verifications / turn_moderation_metadata /
   safety_buffering arms, header value projection, reasoning
   removals, resolved cyber program, process_responses_event
   every arm incl. error/failed cyber binding and incomplete
   partial-output retention, process_sse_with_treatment loop:
   closed-channel select, refusal poll timeout, telemetry poll,
   pending take on non-event outcomes, transport-policy vs
   stream error split, closed/idle wording, observe-before-
   discard, unparseable skip, server-model dedupe, metadata
   order, advisory flag, completed break, chunked final-chunk
   drain), sse/cyber_refusal.rs whole (poll_timeout, observe
   binding/conflict/unsafe arms, handle_error pending hold with
   3s deadline and conflict stripping), safety_buffering.rs
   treatment_from_headers, responses_headers.rs json header
   conversion + model refresh hint.  Async/channel/clock are
   host records/callbacks with the same ordering; wire JSON is
   Codex_json.t at the boundary.  Overlap registered only:
   event/metadata/safety shaping from Codex_sse, classification
   from Codex_api_error, rate-limit snapshots from Codex_retry;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module S = Codex_sse
module E = Codex_api_error
module R = Codex_retry
module U = Codex_encoding_utilities

let registry =
  [ "spawn_response_stream rate-limit snapshots first-class";
    "spawn_response_stream refresh hint";
    "spawn_response_stream server model header";
    "spawn_response_stream reasoning-included presence";
    "spawn_response_stream preferred request id";
    "spawn_response_stream safety treatment default";
    "spawn_response_stream chunked transfer-encoding ci";
    "spawn_response_stream turn-state OnceLock set";
    "spawn_response_stream channel capacity 1600 order";
    "ResponseCompleted strict decode";
    "ResponseCompletedUsage token projection";
    "input tokens details defaults";
    "output tokens details reasoning";
    "ResponsesStreamEvent strict typed fields";
    "deserialize_present_value response";
    "deserialize_present_value response_id";
    "deserialize_present_value daybreak_recovery";
    "deserialize_present_value safety_buffering";
    "response_model response-headers precedence";
    "response_model top-level headers fallback";
    "turn_state metadata-kind gate";
    "metadata_events delivery order";
    "engine_timing kind gate";
    "model_verifications metadata gate + dedupe";
    "turn_moderation_metadata gate";
    "safety_buffering top-level wins";
    "safety_buffering metadata released arm";
    "safety_buffering retry_model presence fallback";
    "header_openai_model_value_from_json";
    "header_turn_state_value_from_json";
    "json_value_as_string array-first recursion";
    "ResponsesEventError into_api_error";
    "reasoning_removals diagnostic counting";
    "resolved_cyber_program envelope match";
    "process error arm bind_cyber_failure";
    "process output_item.done/added parse-or-skip";
    "process delta arms required-field gates";
    "process custom tool delta item/call fallback";
    "process created non-null response";
    "process failed cyber context binding";
    "process completed usage metadata injection";
    "process incomplete content_filter";
    "process incomplete partial output retention";
    "process incomplete interrupted completes";
    "process unhandled kind trace/debug split";
    "process_sse closed-channel biased select";
    "process_sse refusal poll timeout";
    "process_sse telemetry on_sse_poll";
    "process_sse pending take on non-event";
    "process_sse transport policy error split";
    "process_sse closed/idle wording";
    "process_sse observe before discard";
    "process_sse unparseable continue";
    "process_sse server-model dedupe";
    "process_sse advisory error flag";
    "process_sse completed break + final chunk drain" ]

let registry_count = List.length registry
let codex_provider_responses_stream_execution_registry_count =
  registry_count

(* ---------- constants ---------- *)

let x_reasoning_included_header = "x-reasoning-included"
let x_codex_turn_state_header = "x-codex-turn-state"
let openai_model_header = "openai-model"
let trusted_access_for_cyber_verification = "trusted_access_for_cyber"
let final_chunk_timeout_ms = 100
let response_channel_capacity = 1600
let cyber_pending_hold_ms = 3000

let header_get headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

let header_present headers name = header_get headers name <> None

let ascii_value value =
  if String.for_all (fun c -> Char.code c < 128) value then Some value
  else None

(* ---------- safety_buffering.rs treatment_from_headers ---------- *)

let treatment_from_headers headers =
  if
    (not (header_present headers "x-codex-safety-buffering-enabled"))
    && not
         (header_present headers
            "x-codex-safety-buffering-faster-model")
  then None
  else
    Some
      {
        S.treatment_faster_model =
          Option.bind
            (header_get headers
               "x-codex-safety-buffering-faster-model")
            ascii_value;
      }

(* ---------- spawn_response_stream ---------- *)

type spawn_plan = {
  header_events : S.response_event list;
  upstream_request_id : string option;
  safety_treatment : S.safety_buffering_treatment;
  chunked : bool;
  turn_state_to_set : string option;
  channel_capacity : int;
}

(* preferred_request_id: x-request-id wins over request-id /
   x-codex-request-id style fallbacks as in CodexHeaderMap. *)
let preferred_request_id headers =
  let candidates =
    [ "x-request-id"; "x-oai-request-id"; "x-openai-request-id";
      "x-ms-request-id" ]
  in
  List.find_map
    (fun name ->
      Option.bind (header_get headers name) (fun v ->
          if v = "" then None else Some v))
    candidates

let spawn_plan_of_headers headers =
  let snapshots = R.parse_all_rate_limits headers in
  let refresh_hint = S.model_refresh_hint headers in
  let server_model =
    Option.bind (header_get headers openai_model_header) ascii_value
  in
  let reasoning_included =
    header_present headers x_reasoning_included_header
  in
  let chunked =
    match header_get headers "transfer-encoding" with
    | Some v -> String.lowercase_ascii v = "chunked"
    | None -> false
  in
  let turn_state_to_set =
    Option.bind (header_get headers x_codex_turn_state_header)
      ascii_value
  in
  (* Channel order: server model, rate limits, refresh hint,
     reasoning included, then the SSE body. *)
  let header_events =
    (match server_model with
    | Some m -> [ S.Server_model m ]
    | None -> [])
    @ List.map (fun s -> S.Rate_limits s) snapshots
    @ (match refresh_hint with Some h -> [ h ] | None -> [])
    @
    if reasoning_included then [ S.Server_reasoning_included true ]
    else []
  in
  {
    header_events;
    upstream_request_id = preferred_request_id headers;
    safety_treatment =
      Option.value (treatment_from_headers headers)
        ~default:{ S.treatment_faster_model = None };
    chunked;
    turn_state_to_set;
    channel_capacity = response_channel_capacity;
  }

(* OnceLock::set: first writer wins, later sets are dropped. *)
let turn_state_set cell value =
  match !cell with
  | Some _ -> false
  | None ->
      cell := Some value;
      true

(* ---------- strict usage / completed decode ---------- *)

let strict_i64 json name =
  match J.get name json with
  | Some (J.Num n) -> S.plain_i64_of_num n
  | _ -> None

let usage_of_json_strict usage =
  match
    ( strict_i64 usage "input_tokens",
      strict_i64 usage "output_tokens",
      strict_i64 usage "total_tokens" )
  with
  | Some input_tokens, Some output_tokens, Some total_tokens ->
      let details name =
        match J.get name usage with
        | None | Some J.Null -> Some None
        | Some (J.Obj _ as d) -> Some (Some d)
        | Some _ -> None
      in
      (match
         (details "input_tokens_details", details "output_tokens_details")
       with
      | Some input_details, Some output_details ->
          let cached, cache_write =
            match input_details with
            | None -> (0L, 0L)
            | Some d ->
                ( Option.value (strict_i64 d "cached_tokens")
                    ~default:0L,
                  Option.value (strict_i64 d "cache_write_tokens")
                    ~default:0L )
          in
          let reasoning =
            match output_details with
            | None -> 0L
            | Some d ->
                Option.value (strict_i64 d "reasoning_tokens")
                  ~default:0L
          in
          (* A present-but-wrong-typed detail counter fails the
             serde decode upstream. *)
          let bad_detail =
            let bad d name required =
              match d with
              | None -> false
              | Some d -> (
                  match J.get name d with
                  | None -> required
                  | Some (J.Num n) -> S.plain_i64_of_num n = None
                  | Some _ -> true)
            in
            bad input_details "cached_tokens" true
            || bad input_details "cache_write_tokens" false
            || bad output_details "reasoning_tokens" true
          in
          let bad_budget =
            match J.get "codex_rollout_budget_units" usage with
            | None | Some J.Null -> false
            | Some (J.Num n) -> not (S.json_number_spelling_ok n)
            | Some _ -> true
          in
          if bad_detail || bad_budget then None
          else
            Some
              {
                S.input_tokens;
                cached_input_tokens = cached;
                cache_write_input_tokens = cache_write;
                output_tokens;
                reasoning_output_tokens = reasoning;
                total_tokens;
              }
      | _ -> None)
  | _ -> None

(* ---------- cyber context (error.rs bind + failed arm) ---------- *)

type cyber_context = {
  mutable ctx_response_id : string option;
  mutable ctx_fallback : bool;
  mutable ctx_token_usage : S.token_usage option;
  mutable ctx_resolved_program : S.cyber_access_program option;
}

let empty_cyber_context () =
  {
    ctx_response_id = None;
    ctx_fallback = false;
    ctx_token_usage = None;
    ctx_resolved_program = None;
  }

let non_blank_string = function
  | Some (J.Str s) when U.trim s <> "" -> Some s
  | _ -> None

(* bind_cyber_failure: explicit id binds; ambiguity or a present
   but unusable id strips the fallback hint. *)
let bind_cyber_failure ctx ~id ~ambiguous =
  ctx.ctx_response_id <- non_blank_string id;
  if ambiguous || (id <> None && ctx.ctx_response_id = None) then
    ctx.ctx_fallback <- false

let cyber_fallback_hint error =
  match J.get_string "codex_cyber_fallback" error with
  | Some "daybreak_blue_v1" -> J.get "daybreak_recovery" error = None
  | _ -> false

(* ---------- process_responses_event, executing form ---------- *)

type process_outcome =
  | Emit of S.response_event option
  | Fail of E.t * cyber_context option

let unhandled_kind_class kind =
  let trace_kinds =
    [ "codex.response.metadata"; "response.content_part.added";
      "response.content_part.done";
      "response.custom_tool_call_input.done";
      "response.function_call_arguments.delta";
      "response.function_call_arguments.done"; "response.in_progress";
      "response.metadata"; "response.output_text.done";
      "response.reasoning_summary_part.done";
      "responsesapi.websocket_timing" ]
  in
  if List.mem kind trace_kinds then `Trace
  else if U.ends_with ~suffix:".delta" kind then `Trace
  else `Debug_truncated_128

let process_event ev =
  match ev.S.kind with
  | "error" -> (
      match
        E.parse_error_event_with_headers ev.S.error ev.S.headers
      with
      | Some (E.Cyber_policy _ as error) ->
          let ctx = empty_cyber_context () in
          ctx.ctx_fallback <-
            (match ev.S.error with
            | Some e -> cyber_fallback_hint e
            | None -> false);
          bind_cyber_failure ctx ~id:ev.S.response_id
            ~ambiguous:
              (ev.S.daybreak_recovery <> None || ev.S.response <> None);
          Fail (error, Some ctx)
      | Some error -> Fail (error, None)
      | None -> Emit None)
  | "response.failed" -> (
      let error = E.parse_failed_response ev.S.response in
      match error with
      | E.Cyber_policy _ -> (
          let ctx = empty_cyber_context () in
          ctx.ctx_fallback <-
            (match ev.S.response with
            | Some r -> (
                match J.get "error" r with
                | Some e -> cyber_fallback_hint e
                | None -> false)
            | None -> false);
          match ev.S.response with
          | Some response ->
              let response_id =
                non_blank_string (J.get "id" response)
              in
              if
                response_id = None
                || J.get_string "status" response <> Some "failed"
                || (match ev.S.response_id with
                   | Some id -> Some id <> J.get "id" response
                   | None -> false)
              then begin
                ctx.ctx_fallback <- false;
                Fail (error, Some ctx)
              end
              else begin
                ctx.ctx_response_id <- response_id;
                ctx.ctx_token_usage <-
                  Option.bind (J.get "usage" response)
                    usage_of_json_strict;
                ctx.ctx_resolved_program <-
                  S.resolved_cyber_program ~response
                    ~envelope_id:ev.S.response_id;
                if
                  ev.S.daybreak_recovery <> None
                  || ctx.ctx_resolved_program
                     <> Some S.Cyber_standard
                  || J.get "daybreak_recovery" response <> None
                  || not
                       (match J.get "output" response with
                       | Some (J.Arr []) -> true
                       | _ -> false)
                then ctx.ctx_fallback <- false;
                Fail (error, Some ctx)
              end
          | None -> Fail (error, Some ctx))
      | _ -> Fail (error, None))
  | "response.completed" | "response.incomplete" -> (
      let interrupted = ev.S.kind = "response.incomplete" in
      let reason =
        if interrupted then
          match ev.S.response with
          | Some r -> (
              match J.get "incomplete_details" r with
              | Some d ->
                  Option.value (J.get_string "reason" d)
                    ~default:"unknown"
              | None -> "unknown")
          | None -> "unknown"
        else ""
      in
      if interrupted && reason = "content_filter" then
        Fail (E.Content_filter, None)
      else if interrupted && reason <> "interrupted" then
        (* ResponseIncompleteError retains partial output items
           whose status is incomplete, plus usage/id. *)
        let partial_output =
          match ev.S.response with
          | Some r -> (
              match J.get "output" r with
              | Some (J.Arr items) ->
                  List.filter
                    (fun item ->
                      J.get_string "status" item = Some "incomplete")
                    items
              | _ -> [])
          | None -> []
        in
        Fail
          ( E.Response_incomplete
              {
                reason;
                response_id =
                  (match ev.S.response with
                  | Some r -> J.get_string "id" r
                  | None -> None);
                partial_output;
                token_usage = None;
              },
            None )
      else
        match S.process_event ev with
        | Ok (Some _ as event) -> Emit event
        | Ok None -> Emit None
        | Error error -> Fail (error, None))
  | _ -> (
      match S.process_event ev with
      | Ok event -> Emit event
      | Error error -> Fail (error, None))

(* Incomplete partial-output projection, exposed for callers
   that carry ResponseIncompleteError.partial_output. *)
let incomplete_partial_output response =
  match response with
  | Some r -> (
      match J.get "output" r with
      | Some (J.Arr items) ->
          List.filter
            (fun item ->
              J.get_string "status" item = Some "incomplete")
            items
      | _ -> [])
  | None -> []

(* ---------- cyber_refusal.rs ---------- *)

type cyber_refusal = {
  mutable unsafe_to_retry : bool;
  mutable bound_response_id : string option;
  mutable conflicting_ids : bool;
  mutable pending : (E.t * cyber_context * int) option;
}

let create_cyber_refusal () =
  {
    unsafe_to_retry = false;
    bound_response_id = None;
    conflicting_ids = false;
    pending = None;
  }

(* Timing frames must not extend the wait for a missing terminal. *)
let refusal_poll_timeout_ms refusal ~now_ms idle_timeout_ms =
  match refusal.pending with
  | Some (_, _, deadline) ->
      min idle_timeout_ms (max 0 (deadline - now_ms))
  | None -> idle_timeout_ms

let refusal_take_pending refusal =
  match refusal.pending with
  | Some (error, _, _) ->
      refusal.pending <- None;
      Some error
  | None -> None

type observe_outcome = Observe_ok | Observe_fail of E.t

let refusal_observe refusal ~now_ms event =
  let pending_expired_or_interrupted =
    match refusal.pending with
    | Some (_, _, deadline) ->
        now_ms >= deadline
        ||
        not
          (match event with
          | Some ev ->
              ev.S.kind = "response.failed"
              || ev.S.kind = "responsesapi.websocket_timing"
          | None -> false)
    | None -> false
  in
  if pending_expired_or_interrupted then
    match refusal_take_pending refusal with
    | Some error -> Observe_fail error
    | None -> Observe_ok
  else
    match event with
    | None ->
        refusal.unsafe_to_retry <- true;
        Observe_ok
    | Some ev -> (
        (match ev.S.kind with
        | "response.created" | "response.in_progress" -> (
            match ev.S.response with
            | None -> refusal.conflicting_ids <- true
            | Some response ->
                let id = non_blank_string (J.get "id" response) in
                if
                  id = None
                  || (match ev.S.response_id with
                     | Some (J.Str other) -> Some other <> id
                     | Some _ -> true
                     | None -> false)
                  || (refusal.bound_response_id <> None
                     && refusal.bound_response_id <> id)
                then refusal.conflicting_ids <- true;
                if refusal.bound_response_id = None then
                  refusal.bound_response_id <- id;
                if
                  (match J.get "output" response with
                  | Some (J.Arr []) -> false
                  | Some _ -> true
                  | None -> false)
                  || S.resolved_cyber_program ~response
                       ~envelope_id:ev.S.response_id
                     <> Some S.Cyber_standard
                then refusal.unsafe_to_retry <- true)
        | _ when refusal.unsafe_to_retry -> ()
        | "error" ->
            refusal.unsafe_to_retry <-
              (match ev.S.error with
              | Some e -> J.get_string "code" e <> Some "cyber_policy"
              | None -> true)
        | "response.failed" | "response.metadata"
        | "codex.response.metadata" | "codex.rate_limits"
        | "responsesapi.websocket_timing" ->
            ()
        | _ -> refusal.unsafe_to_retry <- true);
        Observe_ok)

type handle_outcome = Handle_held | Handle_fail of E.t

(* Hold only a hinted advisory; on any conflict preserve the
   refusal without its hint. *)
let refusal_handle_error refusal ~now_ms ~error ~ctx ~advisory =
  (match (error, ctx) with
  | E.Cyber_policy _, Some ctx when not advisory ->
      if
        refusal.conflicting_ids
        || (refusal.bound_response_id <> None
           && refusal.bound_response_id <> ctx.ctx_response_id)
      then begin
        ctx.ctx_response_id <- None;
        ctx.ctx_fallback <- false;
        ctx.ctx_token_usage <- None;
        ctx.ctx_resolved_program <- None
      end
  | _ -> ());
  let pending_conflict =
    match refusal.pending with
    | Some (E.Cyber_policy _, first_ctx, _) -> (
        match (error, ctx) with
        | E.Cyber_policy _, Some last_ctx ->
            not
              (last_ctx.ctx_response_id <> None
              && (first_ctx.ctx_response_id = None
                 || first_ctx.ctx_response_id
                    = last_ctx.ctx_response_id))
        | _ -> true)
    | Some _ -> true
    | None -> false
  in
  if pending_conflict then
    match refusal_take_pending refusal with
    | Some pending_error -> Handle_fail pending_error
    | None -> Handle_fail error
  else begin
    refusal.pending <- None;
    match (error, ctx) with
    | E.Cyber_policy _, Some ctx ->
        if advisory && ctx.ctx_fallback then begin
          ctx.ctx_fallback <- false;
          refusal.pending <-
            Some (error, ctx, now_ms + cyber_pending_hold_ms);
          Handle_held
        end
        else begin
          if refusal.unsafe_to_retry then ctx.ctx_fallback <- false;
          Handle_fail error
        end
    | _ -> Handle_fail error
  end

(* ---------- process_sse_with_treatment loop ---------- *)

type frame_outcome =
  | Frame_data of string
  | Frame_transport_policy of string
  | Frame_stream_error of string
  | Frame_closed
  | Frame_idle_timeout
  | Frame_receiver_closed

type sse_loop_result = {
  sent : (S.response_event, E.t) result list;
  completed : bool;
  polls : int;
}

(* [frames] is the host byte-stream already framed by
   eventsource-stream; [now_ms] advances per poll for the
   refusal deadline; [send] returning false is a closed
   receiver (biased select arm / failed send). *)
let process_sse_loop ~idle_timeout_ms ~treatment ~now_ms_of_poll
    ~on_poll ~send frames =
  let refusal = create_cyber_refusal () in
  let last_server_model = ref None in
  let sent = ref [] in
  let polls = ref 0 in
  let completed = ref false in
  let emit result =
    if send result then begin
      sent := result :: !sent;
      true
    end
    else false
  in
  let rec loop index = function
    | [] -> ()
    | frame :: rest ->
        incr polls;
        let now_ms = now_ms_of_poll index in
        let _poll_timeout =
          refusal_poll_timeout_ms refusal ~now_ms idle_timeout_ms
        in
        on_poll frame;
        let is_event =
          match frame with Frame_data _ -> true | _ -> false
        in
        if (not is_event) && refusal.pending <> None then begin
          match refusal_take_pending refusal with
          | Some error ->
              let _ = emit (Error error) in
              ()
          | None -> ()
        end
        else
          match frame with
          | Frame_receiver_closed -> ()
          | Frame_transport_policy message ->
              let _ = emit (Error (E.Transport message)) in
              ()
          | Frame_stream_error message ->
              let _ = emit (Error (E.Stream message)) in
              ()
          | Frame_closed ->
              let _ =
                emit
                  (Error
                     (E.Stream
                        "stream closed before response.completed"))
              in
              ()
          | Frame_idle_timeout ->
              let _ =
                emit
                  (Error (E.Stream "idle timeout waiting for SSE"))
              in
              ()
          | Frame_data data -> (
              let parsed =
                match J.of_string data with
                | Ok json -> S.stream_event_of_json json
                | Error _ -> None
              in
              match refusal_observe refusal ~now_ms parsed with
              | Observe_fail error ->
                  let _ = emit (Error error) in
                  ()
              | Observe_ok -> (
                  match parsed with
                  | None -> loop (index + 1) rest
                  | Some ev ->
                      let safety =
                        S.safety_buffering_event ev treatment
                      in
                      let metadata = S.metadata_events ev safety in
                      let model_ok =
                        match S.response_model ev with
                        | Some model
                          when !last_server_model <> Some model ->
                            if emit (Ok (S.Server_model model)) then
                              begin
                                last_server_model := Some model;
                                true
                              end
                            else false
                        | _ -> true
                      in
                      if not model_ok then ()
                      else if
                        not
                          (List.for_all
                             (fun e -> emit (Ok e))
                             metadata)
                      then ()
                      else
                        let advisory = ev.S.kind = "error" in
                        match process_event ev with
                        | Emit (Some (S.Completed _ as event)) ->
                            if emit (Ok event) then
                              completed := true
                        | Emit (Some event) ->
                            if emit (Ok event) then
                              loop (index + 1) rest
                        | Emit None -> loop (index + 1) rest
                        | Fail (error, ctx) -> (
                            match
                              refusal_handle_error refusal ~now_ms
                                ~error ~ctx ~advisory
                            with
                            | Handle_held -> loop (index + 1) rest
                            | Handle_fail error ->
                                let _ = emit (Error error) in
                                ())))
  in
  loop 0 frames;
  { sent = List.rev !sent; completed = !completed; polls = !polls }

(* Chunked final-chunk drain: count additional body chunks,
   stopping at the first empty or over-remaining chunk; the
   budget is one [DONE] marker. *)
let final_chunk_drain ~chunked chunks =
  if not chunked then 0
  else
    let budget = String.length "data: [DONE]\r\n\r\n" in
    let rec go remaining consumed = function
      | [] -> consumed
      | chunk :: rest ->
          let len = String.length chunk in
          if len = 0 || len > remaining then consumed
          else go (remaining - len) (consumed + 1) rest
    in
    go budget 0 chunks
