(* OCCX-014 SSE event parsing state machine.
   Upstream: codex-api/src/sse/responses.rs
   (ResponsesStreamEvent, process_responses_event,
   process_sse_with_treatment), codex-api/src/common.rs
   ResponseEvent. Framing follows eventsource-stream: blank-line
   separated blocks of event:/data: lines, [DONE] terminator.
   Note: response.function_call_arguments.delta/.done are
   explicitly unhandled upstream (trace only) in this baseline;
   tool input arrives via output_item.done. Transcribed as-is. *)

module J = Codex_json
module U = Codex_encoding_utilities

type token_usage = {
  input_tokens : int64;
  cached_input_tokens : int64;
  cache_write_input_tokens : int64;
  output_tokens : int64;
  reasoning_output_tokens : int64;
  total_tokens : int64;
}

(* CyberAccessProgram (protocol turn_input.rs): standard /
   daybreak_blue / daybreak_red on the wire. *)
type cyber_access_program = Cyber_standard | Daybreak_blue | Daybreak_red

let cyber_access_program_of_string = function
  | "standard" -> Some Cyber_standard
  | "daybreak_blue" -> Some Daybreak_blue
  | "daybreak_red" -> Some Daybreak_red
  | _ -> None

let cyber_access_program_to_string = function
  | Cyber_standard -> "standard"
  | Daybreak_blue -> "daybreak_blue"
  | Daybreak_red -> "daybreak_red"

(* SafetyBuffering (codex-api common.rs); show_buffering_ui is
   transport-set (serde skip), faster_model is wire retry_model. *)
type safety_buffering = {
  use_cases : string list;
  reasons : string list;
  show_buffering_ui : bool;
  faster_model : string option;
}

type safety_buffering_treatment = { treatment_faster_model : string option }

(* ModelVerification: only trusted_access_for_cyber is known. *)
type model_verification = Trusted_access_for_cyber

let trusted_access_for_cyber_verification = "trusted_access_for_cyber"

(* GuardianAssessment (guardian_assessment.rs). *)
type guardian_assessment = {
  ga_response_id : string;
  ga_item_id : string;
  requires_review : bool;
}

(* ReasoningRemovalReason counts from input_transformations. *)
type reasoning_removal_reason =
  | Organization_mismatch
  | End_user_mismatch
  | Model_mismatch
  | Prefix_mismatch
  | Turn_boundary
  | Removal_other

let reasoning_removal_reason_to_string = function
  | Organization_mismatch -> "organization_mismatch"
  | End_user_mismatch -> "end_user_mismatch"
  | Model_mismatch -> "model_mismatch"
  | Prefix_mismatch -> "prefix_mismatch"
  | Turn_boundary -> "turn_boundary"
  | Removal_other -> "other"

(* ResponseEngineTiming (engine_timing.rs): durations in ms. *)
type engine_durations = { ttft_ms : float; generation_ms : float }

type response_engine_timing = {
  timing_response_id : string;
  timing_completed : engine_durations option;
  (* pre_visible EngineTiming kept as raw JSON (version 1). *)
  timing_pre_visible : J.t option;
}

type response_event =
  | Created of {
      response_id : string option;
      cyber_access_program : cyber_access_program option;
    }
  | Safety_buffering of safety_buffering
  | Model_verifications of model_verification list
  | Turn_moderation_metadata of J.t
  | Guardian_assessment of guardian_assessment
  | Output_item_added of J.t
  | Output_item_done of J.t
  | Output_text_delta of string
  | Tool_call_input_delta of {
      item_id : string;
      call_id : string option;
      delta : string;
    }
  | Reasoning_summary_delta of { delta : string; summary_index : int64 }
  | Reasoning_summary_done of {
      item_id : string;
      text : string;
      summary_index : int64;
    }
  | Reasoning_content_delta of { delta : string; content_index : int64 }
  | Reasoning_summary_part_added of { summary_index : int64 }
  | Server_model of string
  (* Header-derived events sent before the SSE body upstream
     (spawn_response_stream): rate-limit snapshots, the models
     etag refresh hint (responses_headers.rs x-models-etag /
     x-model-etag) and x-reasoning-included. *)
  | Rate_limits of Codex_retry.rate_limit_snapshot
  | Models_etag of string
  | Model_etag of string
  | Server_reasoning_included of bool
  | Completed of {
      interrupted : bool;
      response_id : string;
      cyber_access_program : cyber_access_program option;
      engine_timing : response_engine_timing option;
      token_usage : token_usage option;
      usage_metadata : J.t option;
      reasoning_removals : (reasoning_removal_reason * int64) list option;
      end_turn : bool option;
    }

let event_name = function
  | Created _ -> "created"
  | Safety_buffering _ -> "safety_buffering"
  | Model_verifications _ -> "model_verifications"
  | Turn_moderation_metadata _ -> "turn_moderation_metadata"
  | Guardian_assessment _ -> "guardian_assessment"
  | Output_item_added _ -> "output_item_added"
  | Output_item_done _ -> "output_item_done"
  | Output_text_delta _ -> "output_text_delta"
  | Tool_call_input_delta _ -> "tool_call_input_delta"
  | Reasoning_summary_delta _ -> "reasoning_summary_delta"
  | Reasoning_summary_done _ -> "reasoning_summary_done"
  | Reasoning_content_delta _ -> "reasoning_content_delta"
  | Reasoning_summary_part_added _ -> "reasoning_summary_part_added"
  | Server_model _ -> "server_model"
  | Rate_limits _ -> "rate_limits"
  | Models_etag _ -> "models_etag"
  | Model_etag _ -> "model_etag"
  | Server_reasoning_included _ -> "server_reasoning_included"
  | Completed _ -> "completed"

(* ResponsesStreamEvent fields *)
type stream_event = {
  kind : string;
  headers : J.t option;
  metadata : J.t option;
  response : J.t option;
  response_id : J.t option;
  error : J.t option;
  item : J.t option;
  item_id : string option;
  call_id : string option;
  delta : string option;
  text : string option;
  summary_index : int64 option;
  content_index : int64 option;
  timing_metrics : J.t option;
  (* present-value fields: Some Null still counts as present *)
  safety_buffering : J.t option;
  daybreak_recovery : J.t option;
}

(* Round 35: serde-strict field types. Option<String>/Option<i64>
   fields reject non-null wrong types (whole event fails to
   parse upstream and is skipped); Option<Value> fields accept
   any present value, with null collapsing to None except the
   present-value fields (response/response_id/daybreak_recovery/
   safety_buffering), where Some Null stays present. *)
(* Plain JSON integer spelling only: serde_json numbers never
   carry OCaml hex/underscore/plus/leading-zero forms, and an
   i64 field rejects fraction/exponent spellings. *)
let plain_i64_of_num n =
  let len = String.length n in
  let start = if len > 0 && n.[0] = '-' then 1 else 0 in
  let digits_ok =
    len > start
    && (n.[start] <> '0' || len = start + 1)
    &&
    let rec go i =
      i >= len || (n.[i] >= '0' && n.[i] <= '9' && go (i + 1))
    in
    go start
  in
  if digits_ok then Int64.of_string_opt n else None

let json_number_spelling_ok n =
  (* JSON number grammar: int part, optional fraction/exponent *)
  let len = String.length n in
  let digit i = i < len && n.[i] >= '0' && n.[i] <= '9' in
  let rec digits i = if digit i then digits (i + 1) else i in
  let i = if len > 0 && n.[0] = '-' then 1 else 0 in
  let i =
    if i < len && n.[i] = '0' then i + 1
    else if digit i then digits i
    else -1
  in
  let i =
    if i >= 0 && i < len && n.[i] = '.' then
      let j = digits (i + 1) in
      if j > i + 1 then j else -1
    else i
  in
  let i =
    if i >= 0 && i < len && (n.[i] = 'e' || n.[i] = 'E') then
      let j = if i + 1 < len && (n.[i + 1] = '+' || n.[i + 1] = '-') then i + 2 else i + 1 in
      let k = digits j in
      if k > j then k else -1
    else i
  in
  i = len && len > 0

let stream_event_of_json j =
  (* from_str derive: a duplicate known field fails the whole
     event; unknown fields (even duplicated) are ignored. *)
  let known =
    [ "type"; "headers"; "metadata"; "timing_metrics"; "response";
      "response_id"; "daybreak_recovery"; "error"; "item"; "item_id";
      "call_id"; "delta"; "text"; "summary_index"; "content_index";
      "safety_buffering" ]
  in
  let duplicate_known =
    match j with
    | J.Obj fields ->
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          known
    | _ -> false
  in
  if duplicate_known then None
  else
  let opt_string name =
    match J.get name j with
    | None | Some J.Null -> Some None
    | Some (J.Str text) -> Some (Some text)
    | Some _ -> None
  in
  let opt_i64 name =
    match J.get name j with
    | None | Some J.Null -> Some None
    | Some (J.Num n) -> (
        match plain_i64_of_num n with
        | Some v -> Some (Some v)
        | None -> None)
    | Some _ -> None
  in
  let opt_value name =
    match J.get name j with Some J.Null -> None | other -> other
  in
  match
    ( J.get_string "type" j,
      opt_string "item_id",
      opt_string "call_id",
      opt_string "delta",
      opt_string "text",
      opt_i64 "summary_index",
      opt_i64 "content_index" )
  with
  | ( Some kind,
      Some item_id,
      Some call_id,
      Some delta,
      Some text,
      Some summary_index,
      Some content_index ) ->
      Some
        {
          kind;
          headers = opt_value "headers";
          metadata = opt_value "metadata";
          response = J.get "response" j;
          response_id = J.get "response_id" j;
          error = opt_value "error";
          item = opt_value "item";
          item_id;
          call_id;
          delta;
          text;
          summary_index;
          content_index;
          timing_metrics = opt_value "timing_metrics";
          safety_buffering = J.get "safety_buffering" j;
          daybreak_recovery = J.get "daybreak_recovery" j;
        }
  | _ -> None

let json_value_as_string = function
  | J.Str s -> Some s
  | J.Arr (first :: _) ->
      let rec go = function
        | J.Str s -> Some s
        | J.Arr (f :: _) -> go f
        | _ -> None
      in
      go first
  | _ -> None

let header_value_from_json names = function
  | J.Obj fields ->
      List.find_map
        (fun (name, value) ->
          if List.mem (String.lowercase_ascii name) names then
            json_value_as_string value
          else None)
        fields
  | _ -> None

(* response_model: response.headers wins over top-level headers;
   openai-model or x-openai-model, case-insensitive. *)
let response_model ev =
  let from_response =
    match ev.response with
    | Some r -> (
        match J.get "headers" r with
        | Some h ->
            header_value_from_json [ "openai-model"; "x-openai-model" ] h
        | None -> None)
    | None -> None
  in
  match from_response with
  | Some _ as m -> m
  | None -> (
      match ev.headers with
      | Some h ->
          header_value_from_json [ "openai-model"; "x-openai-model" ] h
      | None -> None)

(* turn_state: response.metadata only, x-codex-turn-state header. *)
let turn_state ev =
  if ev.kind <> "response.metadata" then None
  else
    match ev.headers with
    | Some h -> header_value_from_json [ "x-codex-turn-state" ] h
    | None -> None

let parse_guardian_assessment ~response_id ~metadata =
  match (response_id, metadata) with
  | Some rid, Some md when rid <> "" -> (
      match J.get "guardian" md with
      | Some g -> (
          match (J.get_string "item_id" g, J.get_bool "requires_review" g) with
          | Some item_id, Some requires_review when item_id <> "" ->
              Some
                {
                  ga_response_id = rid;
                  ga_item_id = item_id;
                  requires_review;
                }
          | _ -> None)
      | None -> None)
  | _ -> None

let model_verifications ev =
  if ev.kind <> "response.metadata" then None
  else
    match ev.metadata with
    | None -> None
    | Some md -> (
        match J.get "openai_verification_recommendation" md with
        | Some (J.Arr items) ->
            let found =
              List.fold_left
                (fun acc item ->
                  match item with
                  | J.Str s
                    when s = trusted_access_for_cyber_verification
                         && not (List.mem Trusted_access_for_cyber acc) ->
                      acc @ [ Trusted_access_for_cyber ]
                  | _ -> acc)
                [] items
            in
            if found = [] then None else Some found
        | _ -> None)

let turn_moderation_metadata ev =
  if ev.kind <> "response.metadata" then None
  else
    match ev.metadata with
    | Some md -> J.get "openai_chatgpt_moderation_metadata" md
    | None -> None

let safety_buffering_of_json value =
  match
    ( J.get_list "use_cases" value,
      J.get_list "reasons" value )
  with
  | Some use_cases, Some reasons ->
      let strings xs =
        List.fold_right
          (fun x acc ->
            match (x, acc) with
            | J.Str s, Some rest -> Some (s :: rest)
            | _ -> None)
          xs (Some [])
      in
      (match (strings use_cases, strings reasons) with
      | Some use_cases, Some reasons ->
          (* retry_model: Option<String>, absent or null both None;
             a non-string non-null value fails serde *)
          (match J.get "retry_model" value with
          | None | Some J.Null ->
              Some
                {
                  use_cases;
                  reasons;
                  show_buffering_ui = false;
                  faster_model = None;
                }
          | Some (J.Str model) ->
              Some
                {
                  use_cases;
                  reasons;
                  show_buffering_ui = false;
                  faster_model = Some model;
                }
          | Some _ -> None)
      | _ -> None)
  | _ -> None

(* safety_buffering(treatment): top-level field wins; else
   response.metadata type safety_buffering / _released. *)
let safety_buffering_event ev treatment =
  let released =
    {
      use_cases = [];
      reasons = [];
      show_buffering_ui = false;
      faster_model = None;
    }
  in
  let value =
    match ev.safety_buffering with
    | Some v -> Some v
    | None ->
        if ev.kind <> "response.metadata" then None
        else
          match ev.metadata with
          | None -> None
          | Some md -> (
              match J.get_string "type" md with
              | Some "safety_buffering" -> Some md
              | Some "safety_buffering_released" -> Some J.Null
              | _ -> None)
  in
  match value with
  | None -> None
  (* Round 35: a present top-level safety_buffering: null is
     not an object upstream, so it yields None; only the
     metadata safety_buffering_released arm (encoded here as
     the Null sentinel from that arm alone) releases. *)
  | Some J.Null ->
      if ev.safety_buffering <> None then None else Some released
  | Some (J.Obj fields as v) ->
      let retry_model_present = List.mem_assoc "retry_model" fields in
      (match safety_buffering_of_json v with
      | None -> None
      | Some buffering ->
          Some
            {
              buffering with
              show_buffering_ui = true;
              faster_model =
                (if retry_model_present then buffering.faster_model
                 else treatment.treatment_faster_model);
            })
  | Some _ -> None

(* metadata_events delivery order: verifications, moderation,
   safety buffering, guardian. *)
let metadata_events ev safety =
  let guardian =
    if ev.kind = "response.metadata" then
      parse_guardian_assessment
        ~response_id:
          (match ev.response_id with
          | Some (J.Str s) -> Some s
          | _ -> None)
        ~metadata:ev.metadata
    else None
  in
  List.filter_map
    (fun x -> x)
    [
      Option.map (fun v -> Model_verifications v) (model_verifications ev);
      Option.map
        (fun m -> Turn_moderation_metadata m)
        (turn_moderation_metadata ev);
      Option.map (fun s -> Safety_buffering s) safety;
      Option.map (fun g -> Guardian_assessment g) guardian;
    ]

let json_float = function
  | J.Num n when json_number_spelling_ok n -> float_of_string_opt n
  | _ -> None

let parse_engine_completed path =
  match
    ( J.get_string "scope" path,
      (match J.get "num_engine_calls" path with
       | Some (J.Num n) -> plain_i64_of_num n
       | _ -> None),
      Option.bind (J.get "engine_iapi_total_ms" path) json_float,
      Option.bind (J.get "sampling_and_stream_total_ms" path) json_float )
  with
  | Some "response", Some 1L, Some total_ms, Some generation_ms
    when Float.is_finite total_ms
         && generation_ms >= 0.0 && generation_ms <= total_ms
         (* Duration::try_from_secs_f64 bounds both conversions *)
         && total_ms /. 1000.0 < 1.8446744073709552e19 ->
      Some
        {
          ttft_ms = total_ms -. generation_ms;
          generation_ms;
        }
  | _ -> None

(* EngineTiming serde is strict: camelCase names with
   snake_case aliases, duplicate known fields fail, version
   and num_engine_calls are u32, complete is a required bool,
   boundary is the snake_case enum, measurements are
   Option<f64>.  Version must be 1; a complete timing needs a
   nonzero call count and finite non-negative measurements. *)
let parse_engine_pre_visible value =
  match value with
  | J.Obj fields ->
      let field_once names =
        let found =
          List.concat_map
            (fun name ->
              List.filter_map
                (fun (key, v) -> if key = name then Some v else None)
                fields)
            names
        in
        match found with
        | [] -> `Absent
        | [ v ] -> `Value v
        | _ -> `Duplicate
      in
      let u32 = function
        | `Value (J.Num n) -> (
            match plain_i64_of_num n with
            | Some v when v >= 0L && v <= 4294967295L -> Some v
            | _ -> None)
        | _ -> None
      in
      let opt_ms = function
        | `Absent | `Value J.Null -> Some None
        | `Value v -> Option.map Option.some (json_float v)
        | `Duplicate -> None
      in
      (match
         ( u32 (field_once [ "version" ]),
           field_once [ "complete" ],
           field_once [ "boundary" ],
           u32 (field_once [ "numEngineCalls"; "num_engine_calls" ]),
           opt_ms
             (field_once
                [ "engineServiceTtftMs"; "engine_service_ttft_ms" ]),
           opt_ms
             (field_once
                [ "engineServiceSamplingMs"; "engine_service_sampling_ms" ])
         )
       with
      | Some 1L, `Value (J.Bool complete), `Value (J.Str boundary),
        Some calls, Some ttft_ms, Some sampling_ms
        when boundary = "first_output_text_or_refusal"
             || boundary = "response_end" ->
          let measurement_ok = function
            | Some ms -> Float.is_finite ms && ms >= 0.0
            | None -> false
          in
          if
            complete
            && (calls = 0L
               || not (measurement_ok ttft_ms)
               || not (measurement_ok sampling_ms))
          then None
          else Some value
      | _ -> None)
  | _ -> None

let parse_engine_timing value =
  match J.get_string "response_id" value with
  | Some response_id when response_id <> "" ->
      let completed =
        Option.bind (J.get "critical_path" value) parse_engine_completed
      in
      let pre_visible =
        Option.bind (J.get "pre_visible_inference" value)
          parse_engine_pre_visible
      in
      if completed = None && pre_visible = None then None
      else
        Some
          {
            timing_response_id = response_id;
            timing_completed = completed;
            timing_pre_visible = pre_visible;
          }
  | _ -> None

let engine_timing ev =
  if ev.kind <> "responsesapi.websocket_timing" then None
  else Option.bind ev.timing_metrics parse_engine_timing

(* ResponseEngineTimingTracker: each scope correlates
   independently; completed needs exactly one response and one
   completed timing, pre-visible exactly one pre-visible. *)
type engine_timing_tracker = {
  mutable response_count : int;
  mutable completed_count : int;
  mutable tracked_completed : (string * engine_durations) option;
  mutable pre_visible_count : int;
  mutable tracked_pre_visible : (string * J.t) option;
}

let create_engine_timing_tracker () =
  {
    response_count = 0;
    completed_count = 0;
    tracked_completed = None;
    pre_visible_count = 0;
    tracked_pre_visible = None;
  }

let tracker_record_response t = t.response_count <- t.response_count + 1

let tracker_record_timing t timing =
  (match timing.timing_completed with
  | Some completed ->
      t.completed_count <- t.completed_count + 1;
      t.tracked_completed <- Some (timing.timing_response_id, completed)
  | None -> ());
  match timing.timing_pre_visible with
  | Some pre_visible ->
      t.pre_visible_count <- t.pre_visible_count + 1;
      t.tracked_pre_visible <- Some (timing.timing_response_id, pre_visible)
  | None -> ()

let tracker_take_for_response t response_id =
  let completed =
    let held = t.tracked_completed in
    t.tracked_completed <- None;
    match held with
    | Some (id, timing)
      when t.response_count = 1 && t.completed_count = 1 && id = response_id
      ->
        Some timing
    | _ -> None
  in
  let pre_visible =
    let held = t.tracked_pre_visible in
    t.tracked_pre_visible <- None;
    match held with
    | Some (id, timing) when t.pre_visible_count = 1 && id = response_id ->
        Some timing
    | _ -> None
  in
  if completed = None && pre_visible = None then None
  else
    Some
      {
        timing_response_id = response_id;
        timing_completed = completed;
        timing_pre_visible = pre_visible;
      }

(* reasoning_removals: diagnostic only, never fails the response. *)
let reasoning_removals response =
  match J.get_list "input_transformations" response with
  | None -> None
  | Some transformations ->
      let counts =
        List.fold_left
          (fun acc tr ->
            if
              J.get_string "type" tr = Some "reasoning"
              && J.get_string "action" tr = Some "removed"
            then
              let reason =
                match J.get_string "reason" tr with
                | Some "organization_mismatch" -> Organization_mismatch
                | Some "end_user_mismatch" -> End_user_mismatch
                | Some "model_mismatch" -> Model_mismatch
                | Some "prefix_mismatch" -> Prefix_mismatch
                | Some "turn_boundary" -> Turn_boundary
                | _ -> Removal_other
              in
              let prev =
                Option.value (List.assoc_opt reason acc) ~default:0L
              in
              (reason, Int64.add prev 1L)
              :: List.remove_assoc reason acc
            else acc)
          [] transformations
      in
      (* BTreeMap order = enum declaration order *)
      let order =
        [
          Organization_mismatch;
          End_user_mismatch;
          Model_mismatch;
          Prefix_mismatch;
          Turn_boundary;
          Removal_other;
        ]
      in
      Some
        (List.filter_map
           (fun r ->
             Option.map (fun n -> (r, n)) (List.assoc_opt r counts))
           order)

(* resolved_cyber_program: envelope id must match response id;
   access_programs null = Standard, else cyber spelling. *)
let resolved_cyber_program ~response ~envelope_id =
  let mismatch =
    match envelope_id with
    | Some id -> Some id <> J.get "id" response
    | None -> false
  in
  if mismatch then None
  else
    match J.get "access_programs" response with
    | None -> None
    | Some J.Null -> Some Cyber_standard
    | Some programs -> (
        match J.get_string "cyber" programs with
        | Some s -> cyber_access_program_of_string s
        | None -> None)

(* ResponseCompletedUsage derive, decoded from_value upstream:
   duplicate keys have already collapsed last-wins in the Value
   map, so J.get last-wins matches; but a present details object
   requires its counter (cached_tokens/reasoning_tokens), a
   present cache_write_tokens must be an i64 (null fails, only
   absence defaults), codex_rollout_budget_units must be a JSON
   number when present non-null, and every counter is a plain
   JSON i64 spelling.  Any violation fails the whole usage
   decode instead of masking counters to 0. *)
let usage_of_json usage =
  let req_i64 name json =
    match J.get name json with
    | Some (J.Num n) -> plain_i64_of_num n
    | _ -> None
  in
  let details name =
    match J.get name usage with
    | None | Some J.Null -> Some None
    | Some (J.Obj _ as d) -> Some (Some d)
    | Some _ -> None
  in
  let budget_ok =
    match J.get "codex_rollout_budget_units" usage with
    | None | Some J.Null -> true
    | Some (J.Num n) -> json_number_spelling_ok n
    | Some _ -> false
  in
  match
    ( usage,
      req_i64 "input_tokens" usage,
      req_i64 "output_tokens" usage,
      req_i64 "total_tokens" usage,
      details "input_tokens_details",
      details "output_tokens_details" )
  with
  | J.Obj _, Some input_tokens, Some output_tokens, Some total_tokens,
    Some input_details, Some output_details
    when budget_ok ->
      let cached_cache_write =
        match input_details with
        | None -> Some (0L, 0L)
        | Some d -> (
            let cache_write =
              match J.get "cache_write_tokens" d with
              | None -> Some 0L
              | Some (J.Num n) -> plain_i64_of_num n
              | Some _ -> None
            in
            match (req_i64 "cached_tokens" d, cache_write) with
            | Some cached, Some write -> Some (cached, write)
            | _ -> None)
      in
      let reasoning =
        match output_details with
        | None -> Some 0L
        | Some d -> req_i64 "reasoning_tokens" d
      in
      (match (cached_cache_write, reasoning) with
       | Some (cached_input_tokens, cache_write_input_tokens),
         Some reasoning_output_tokens ->
           Some
             {
               input_tokens;
               cached_input_tokens;
               cache_write_input_tokens;
               output_tokens;
               reasoning_output_tokens;
               total_tokens;
             }
       | _ -> None)
  | _ -> None

(* process_responses_event: Ok (Some event) / Ok None (ignored) /
   Error api_error. *)
(* Validated usage object (ResponseCompletedUsage decode);
   malformed usage contributes no token_usage, never zeroes. *)
let validated_usage response =
  match J.get "usage" response with
  | Some usage when usage_of_json usage <> None -> Some usage
  | _ -> None

let process_event ev =
  match ev.kind with
  | "error" -> (
      match Codex_api_error.parse_error_event_with_headers ev.error ev.headers with
      | Some e ->
          (* bind_cyber_failure: envelope id binds; a
             daybreak_recovery/response beside the error is
             ambiguous and clears the fallback hint. *)
          Error
            (Codex_api_error.bind_cyber_failure e ~id:ev.response_id
               ~ambiguous:
                 (ev.daybreak_recovery <> None || ev.response <> None))
      | None -> Ok None)
  | "response.output_item.done" -> (
      match ev.item with
      | Some item -> Ok (Some (Output_item_done item))
      | None -> Ok None)
  | "response.output_text.delta" -> (
      match ev.delta with
      | Some delta -> Ok (Some (Output_text_delta delta))
      | None -> Ok None)
  | "response.custom_tool_call_input.delta" -> (
      let item_id =
        match ev.item_id with Some _ as i -> i | None -> ev.call_id
      in
      match (ev.delta, item_id) with
      | Some delta, Some item_id ->
          Ok
            (Some
               (Tool_call_input_delta
                  { item_id; call_id = ev.call_id; delta }))
      | _ -> Ok None)
  | "response.reasoning_summary_text.delta" -> (
      match (ev.delta, ev.summary_index) with
      | Some delta, Some summary_index ->
          Ok (Some (Reasoning_summary_delta { delta; summary_index }))
      | _ -> Ok None)
  | "response.reasoning_summary_text.done" -> (
      match (ev.item_id, ev.text, ev.summary_index) with
      | Some item_id, Some text, Some summary_index ->
          Ok
            (Some
               (Reasoning_summary_done { item_id; text; summary_index }))
      | _ -> Ok None)
  | "response.reasoning_text.delta" -> (
      match (ev.delta, ev.content_index) with
      | Some delta, Some content_index ->
          Ok (Some (Reasoning_content_delta { delta; content_index }))
      | _ -> Ok None)
  | "response.created" -> (
      match ev.response with
      | Some response when response <> J.Null ->
          Ok
            (Some
               (Created
                  {
                    response_id = J.get_string "id" response;
                    cyber_access_program =
                      resolved_cyber_program ~response
                        ~envelope_id:ev.response_id;
                  }))
      | _ -> Ok None)
  | "response.failed" ->
      let error = Codex_api_error.parse_failed_response ev.response in
      Error
        (match (error, ev.response) with
        | Codex_api_error.Cyber_policy ({ context; _ } as cyber), Some response
          ->
            (* Only the matching failed terminal can authorize
               cyber fallback or contribute usage/program: a
               missing/blank id, a non-failed status, or an
               envelope id mismatch clears the hint and binds
               nothing; otherwise id/usage/program bind and the
               hint survives only for a standard program, no
               daybreak_recovery anywhere, and an explicitly
               empty output (round four, fail-open). *)
            let response_id =
              match J.get_string "id" response with
              | Some id when Codex_api_error.unicode_trim id <> "" -> Some id
              | _ -> None
            in
            if
              response_id = None
              || J.get_string "status" response <> Some "failed"
              || (match ev.response_id with
                 | Some id -> Some id <> J.get "id" response
                 | None -> false)
            then
              Codex_api_error.Cyber_policy
                { cyber with context = { context with fallback = None } }
            else
              let resolved =
                resolved_cyber_program ~response ~envelope_id:ev.response_id
              in
              let fallback =
                if
                  ev.daybreak_recovery <> None
                  || resolved <> Some Cyber_standard
                  || J.get "daybreak_recovery" response <> None
                  || J.get_list "output" response <> Some []
                then None
                else context.fallback
              in
              Codex_api_error.Cyber_policy
                {
                  cyber with
                  context =
                    {
                      Codex_api_error.fallback;
                      response_id;
                      resolved_program =
                        Option.map cyber_access_program_to_string resolved;
                      token_usage = validated_usage response;
                    };
                }
        | _ -> error)
  | "response.completed" | "response.incomplete" -> (
      let interrupted = ev.kind = "response.incomplete" in
      let reason =
        if interrupted then
          match ev.response with
          | Some r -> (
              match J.get "incomplete_details" r with
              | Some d ->
                  Option.value (J.get_string "reason" d) ~default:"unknown"
              | None -> "unknown")
          | None -> "unknown"
        else ""
      in
      if interrupted && reason = "content_filter" then
        Error Codex_api_error.Content_filter
      else if interrupted && reason <> "interrupted" then
        Error
          (Codex_api_error.Response_incomplete
             {
               reason;
               response_id =
                 (match ev.response with
                 | Some r -> J.get_string "id" r
                 | None -> None);
               partial_output =
                 (match ev.response with
                 | Some r -> (
                     match J.get_list "output" r with
                     | Some items ->
                         List.filter
                           (fun item ->
                             J.get_string "status" item = Some "incomplete")
                           items
                     | None -> [])
                 | None -> []);
               token_usage =
                 (match ev.response with
                 | Some r -> validated_usage r
                 | None -> None);
             })
      else
        (* ResponseCompleted derive from_value: a present
           non-null response that is not a valid object (bad id,
           usage, usage_metadata.amount, or end_turn shape)
           fails the whole decode as a Stream error; only a
           missing/null response is ignored. *)
        match ev.response with
        | None | Some J.Null -> Ok None
        | Some (J.Obj _ as response) -> (
            let usage_field = J.get "usage" response in
            let token_usage =
              match usage_field with
              | None | Some J.Null -> Some None
              | Some usage -> Option.map Option.some (usage_of_json usage)
            in
            let metadata_field = J.get "usage_metadata" response in
            let usage_metadata_shape =
              match metadata_field with
              | None | Some J.Null -> Some None
              | Some (J.Obj _ as m) -> (
                  match J.get "amount" m with
                  | None | Some J.Null | Some (J.Str _) ->
                      Some
                        (Some
                           (J.obj
                              (List.filter_map
                                 (fun name ->
                                   Option.map
                                     (fun v -> (name, v))
                                     (J.get name m))
                                 [ "amount"; "metadata" ])))
                  | Some _ -> None)
              | Some _ -> None
            in
            let end_turn_shape =
              match J.get "end_turn" response with
              | None | Some J.Null -> Some None
              | Some (J.Bool b) -> Some (Some b)
              | Some _ -> None
            in
            match
              ( J.get_string "id" response,
                token_usage,
                usage_metadata_shape,
                end_turn_shape )
            with
            | Some response_id, Some token_usage, Some usage_metadata,
              Some end_turn ->
                let usage_metadata =
                  match usage_field with
                  | Some usage when usage <> J.Null ->
                      let base =
                        match usage_metadata with
                        | Some (J.Obj fields) ->
                            List.remove_assoc "metadata" fields
                        | _ -> []
                      in
                      Some (J.obj (base @ [ ("metadata", usage) ]))
                  | _ -> usage_metadata
                in
                Ok
                  (Some
                     (Completed
                        {
                          interrupted;
                          response_id;
                          cyber_access_program =
                            resolved_cyber_program ~response
                              ~envelope_id:ev.response_id;
                          engine_timing = None;
                          token_usage;
                          usage_metadata;
                          reasoning_removals =
                            reasoning_removals response;
                          end_turn =
                            (if interrupted then Some false else end_turn);
                        }))
            | _ ->
                Error
                  (Codex_api_error.Stream
                     "failed to parse ResponseCompleted: missing id"))
        | Some _ ->
            Error
              (Codex_api_error.Stream
                 "failed to parse ResponseCompleted: missing id"))
  | "response.output_item.added" -> (
      match ev.item with
      | Some item -> Ok (Some (Output_item_added item))
      | None -> Ok None)
  | "response.reasoning_summary_part.added" -> (
      match ev.summary_index with
      | Some summary_index ->
          Ok (Some (Reasoning_summary_part_added { summary_index }))
      | None -> Ok None)
  | "codex.response.metadata" | "response.content_part.added"
  | "response.content_part.done" | "response.custom_tool_call_input.done"
  | "response.function_call_arguments.delta"
  | "response.function_call_arguments.done" | "response.in_progress"
  | "response.metadata" | "response.output_text.done"
  | "response.reasoning_summary_part.done"
  | "responsesapi.websocket_timing" ->
      (* trace!("unhandled responses event") upstream *)
      Ok None
  | kind when U.ends_with ~suffix:".delta" kind -> Ok None
  | _ -> Ok None

(* ---------- SSE framing ----------
   Incremental: feed arbitrary chunks, get completed data payloads.
   Mirrors eventsource-stream semantics used by
   process_sse_with_treatment, including skipping unparseable
   events and stopping after Completed. *)

(* ---------- cyber_refusal.rs ----------
   A streaming cyber error is advisory. Only the matching
   failed response can authorize recovery or contribute usage,
   even when the socket is reused.  A hinted advisory is held
   (hint cleared) for up to 3s awaiting the terminal; any
   other intervening frame, EOF, or the deadline flushes it
   without the hint.  Output before the advisory, a foreign or
   conflicting response id, or a non-standard program makes
   the refusal ineligible (round four wiring: this state
   machine existed only in the semantics model, production
   emitted the advisory immediately with its hint). *)
type cyber_refusal = {
  mutable unsafe_to_retry : bool;
  mutable bound_response_id : string option;
  mutable conflicting_ids : bool;
  mutable pending : (Codex_api_error.t * float) option;
}

let create_cyber_refusal () =
  {
    unsafe_to_retry = false;
    bound_response_id = None;
    conflicting_ids = false;
    pending = None;
  }

let refusal_take_pending refusal =
  match refusal.pending with
  | Some (error, _) ->
      refusal.pending <- None;
      Some error
  | None -> None

let refusal_pending_deadline refusal =
  Option.map snd refusal.pending

(* Observe frames before either transport discards unknown or
   malformed output.  [Some error] flushes a held advisory and
   ends the stream. *)
let refusal_observe refusal ev =
  let flush =
    match refusal.pending with
    | Some (_, deadline) ->
        Unix.gettimeofday () >= deadline
        || not
             (match ev with
             | Some ev ->
                 ev.kind = "response.failed"
                 || ev.kind = "responsesapi.websocket_timing"
             | None -> false)
    | None -> false
  in
  if flush then refusal_take_pending refusal
  else begin
    (match ev with
    | None -> refusal.unsafe_to_retry <- true
    | Some ev -> (
        match ev.kind with
        | "response.created" | "response.in_progress" -> (
            match ev.response with
            | None -> refusal.conflicting_ids <- true
            | Some response ->
                let id =
                  match J.get_string "id" response with
                  | Some id when Codex_api_error.unicode_trim id <> "" ->
                      Some id
                  | _ -> None
                in
                if
                  id = None
                  || (match ev.response_id with
                     | Some other ->
                         Some other <> J.get "id" response
                         || J.as_string other <> id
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
                  || resolved_cyber_program ~response
                       ~envelope_id:ev.response_id
                     <> Some Cyber_standard
                then refusal.unsafe_to_retry <- true)
        | _ when refusal.unsafe_to_retry -> ()
        | "error" ->
            refusal.unsafe_to_retry <-
              (match ev.error with
              | Some e -> J.get_string "code" e <> Some "cyber_policy"
              | None -> true)
        | "response.failed" | "response.metadata"
        | "codex.response.metadata" | "codex.rate_limits"
        | "responsesapi.websocket_timing" ->
            ()
        | _ -> refusal.unsafe_to_retry <- true));
    None
  end

(* Hold only a hinted advisory.  On any conflict preserve the
   refusal without its hint.  [None] means held; [Some error]
   is emitted and ends the stream. *)
let refusal_handle_error refusal ~advisory error =
  let error =
    match error with
    | Codex_api_error.Cyber_policy ({ context; _ } as cyber)
      when not advisory
           && (refusal.conflicting_ids
              || (refusal.bound_response_id <> None
                 && refusal.bound_response_id <> context.response_id)) ->
        Codex_api_error.Cyber_policy
          { cyber with context = Codex_api_error.empty_cyber_policy_context }
    | _ -> error
  in
  let pending_conflict =
    match refusal.pending with
    | Some (Codex_api_error.Cyber_policy { context = first; _ }, _) -> (
        match error with
        | Codex_api_error.Cyber_policy { context = last; _ } ->
            not
              (last.response_id <> None
              && (first.response_id = None
                 || first.response_id = last.response_id))
        | _ -> true)
    | Some _ -> true
    | None -> false
  in
  if pending_conflict then
    match refusal_take_pending refusal with
    | Some pending -> Some pending
    | None -> Some error
  else begin
    refusal.pending <- None;
    match error with
    | Codex_api_error.Cyber_policy ({ context; _ } as cyber) ->
        if advisory && context.fallback <> None then begin
          refusal.pending <-
            Some
              ( Codex_api_error.Cyber_policy
                  { cyber with context = { context with fallback = None } },
                Unix.gettimeofday () +. 3.0 );
          None
        end
        else if refusal.unsafe_to_retry then
          Some
            (Codex_api_error.Cyber_policy
               { cyber with context = { context with fallback = None } })
        else Some error
    | _ -> Some error
  end

type decoder = {
  mutable buffer : string;
  mutable datas : string list;
  mutable at_start : bool;
  mutable finished : bool;
  mutable last_server_model : string option;
  mutable treatment : safety_buffering_treatment;
  refusal : cyber_refusal;
}

let create_decoder () =
  {
    buffer = "";
    datas = [];
    at_start = true;
    finished = false;
    last_server_model = None;
    treatment = { treatment_faster_model = None };
    refusal = create_cyber_refusal ();
  }

(* EOF / deadline flush of a held advisory (hint already
   cleared at hold time). *)
let take_pending_error decoder =
  match refusal_take_pending decoder.refusal with
  | Some error ->
      decoder.finished <- true;
      Some error
  | None -> None

let pending_deadline decoder = refusal_pending_deadline decoder.refusal

let set_safety_buffering_treatment decoder faster_model =
  decoder.treatment <- { treatment_faster_model = faster_model }

(* eventsource-stream line framing: lines end at CRLF, LF or
   a bare CR.  A CR that is the last buffered byte is held,
   since the next chunk may supply the LF of a CRLF pair.
   One leading UTF-8 BOM is stripped, even when split across
   chunks; a partial BOM prefix is held until decided. *)
let rec extract_lines decoder =
  if decoder.at_start then begin
    let bom = "\xEF\xBB\xBF" in
    let n = String.length decoder.buffer in
    if n < 3 && String.sub bom 0 n = decoder.buffer then []
    else begin
      decoder.at_start <- false;
      if n >= 3 && String.sub decoder.buffer 0 3 = bom then
        decoder.buffer <- String.sub decoder.buffer 3 (n - 3);
      extract_lines decoder
    end
  end
  else begin
    let buf = decoder.buffer in
    let n = String.length buf in
    let rec scan i start acc =
      if i >= n then (List.rev acc, String.sub buf start (n - start))
      else if buf.[i] = '\n' then
        scan (i + 1) (i + 1) (String.sub buf start (i - start) :: acc)
      else if buf.[i] = '\r' then
        if i + 1 >= n then
          (List.rev acc, String.sub buf start (n - start))
        else if buf.[i + 1] = '\n' then
          scan (i + 2) (i + 2) (String.sub buf start (i - start) :: acc)
        else
          scan (i + 1) (i + 1) (String.sub buf start (i - start) :: acc)
      else scan (i + 1) start acc
    in
    let lines, rest = scan 0 0 [] in
    decoder.buffer <- rest;
    lines
  end

(* One field line: a colon splits field and value (one leading
   space stripped from the value); a line without a colon is a
   field name with an empty value, so a bare [data] line adds
   an empty data line.  Comment lines and every field other
   than data are ignored by this consumer, as upstream reads
   only [sse.data]. *)
let apply_field_line decoder line =
  if line <> "" && line.[0] = ':' then ()
  else
    let field, value =
      match String.index_opt line ':' with
      | Some i ->
          let value =
            String.sub line (i + 1) (String.length line - i - 1)
          in
          let value =
            if value <> "" && value.[0] = ' ' then
              String.sub value 1 (String.length value - 1)
            else value
          in
          (String.sub line 0 i, value)
      | None -> (line, "")
    in
    if field = "data" then decoder.datas <- value :: decoder.datas

(* Feed one chunk; returns the events/errors completed by it and
   the number of events dispatched.  The dispatch count drives
   the stream idle timeout: upstream polls the eventsource
   stream with timeout(idle_timeout) per event, so the deadline
   resets on every dispatched event (including unparseable and
   [DONE] payloads), never on partial bytes and never on a
   comment/event/id/retry-only block, which dispatches nothing.
   After a Completed event the decoder is finished and further
   input is ignored (upstream breaks the loop). *)
let feed_counted decoder chunk =
  if decoder.finished then ([], 0)
  else begin
    decoder.buffer <- decoder.buffer ^ chunk;
    let lines = extract_lines decoder in
    let results = ref [] in
    let consumed = ref 0 in
    let emit_error e =
      results := Error e :: !results;
      decoder.finished <- true
    in
    let observe ev =
      match refusal_observe decoder.refusal ev with
      | Some pending ->
          emit_error pending;
          false
      | None -> true
    in
    let dispatch data =
      incr consumed;
      if data = "[DONE]" then ignore (observe None)
      else
        match J.of_string data with
        | Error _ -> ignore (observe None)
        | Ok json -> (
            match stream_event_of_json json with
            | None -> ignore (observe None)
            | Some ev when not (observe (Some ev)) -> ()
            | Some ev ->
                (* upstream order: deduped ServerModel,
                   metadata events, then the main event *)
                (match response_model ev with
                | Some model
                  when decoder.last_server_model <> Some model ->
                    results := Ok (Server_model model) :: !results;
                    decoder.last_server_model <- Some model
                | _ -> ());
                let safety =
                  safety_buffering_event ev decoder.treatment
                in
                List.iter
                  (fun e -> results := Ok e :: !results)
                  (metadata_events ev safety);
                (match process_event ev with
                | Ok (Some (Completed _ as e)) ->
                    results := Ok e :: !results;
                    decoder.finished <- true
                | Ok (Some e) -> results := Ok e :: !results
                | Ok None -> ()
                | Error e -> (
                    (* A hinted advisory cyber error is held for
                       its matching terminal; every other error
                       sends and returns, later blocks in the
                       same chunk are not processed. *)
                    match
                      refusal_handle_error decoder.refusal
                        ~advisory:(ev.kind = "error") e
                    with
                    | Some e -> emit_error e
                    | None -> ())))
    in
    List.iter
      (fun line ->
        if not decoder.finished then
          if line = "" then begin
            match decoder.datas with
            | [] -> ()
            | datas ->
                decoder.datas <- [];
                dispatch (String.concat "\n" (List.rev datas))
          end
          else apply_field_line decoder line)
      lines;
    (List.rev !results, !consumed)
  end

let feed decoder chunk = fst (feed_counted decoder chunk)

(* Stream termination wording (process_sse_with_treatment) *)
let stream_closed_error =
  Codex_api_error.Stream "stream closed before response.completed"

let idle_timeout_error =
  Codex_api_error.Stream "idle timeout waiting for SSE"

(* Whole-buffer convenience for tests/replay. *)
let parse_sse_text text =
  let decoder = create_decoder () in
  let events = feed decoder text in
  (* whole-buffer EOF flushes a held advisory, as the stream
     loop does on close *)
  match take_pending_error decoder with
  | Some error -> events @ [ Error error ]
  | None -> events

(* ---------- responses_headers.rs ---------- *)

(* HeaderName validity: token chars only; HeaderValue: visible
   ASCII / obs-text, no CR/LF/NUL. Invalid entries are ignored;
   later duplicates replace earlier (HeaderMap::insert). *)
let valid_header_name name =
  name <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))
    value

(* The source is a serde_json Map (BTreeMap, no preserve_order):
   exact duplicate keys collapse last-wins at parse time and
   iteration is in sorted key order, so case-variant duplicates
   ("Retry-After" vs "retry-after") resolve by sorted order,
   not wire order (round 78). Number values print through
   serde Number Display (1e2 -> "100.0"). *)
let json_headers_to_http_headers = function
  | J.Obj fields ->
      let collapsed =
        List.fold_left
          (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
          [] fields
        |> List.sort (fun (a, _) (b, _) -> String.compare a b)
      in
      List.fold_left
        (fun acc (name, value) ->
          if not (valid_header_name name) then acc
          else
            let text =
              match value with
              | J.Str s -> Some s
              | J.Num _ as n -> Some (J.value_display n)
              | J.Bool b -> Some (if b then "true" else "false")
              | _ -> None
            in
            match text with
            | Some text when valid_header_value text ->
                let name = String.lowercase_ascii name in
                (name, text) :: List.remove_assoc name acc
            | _ -> acc)
        [] collapsed
      |> List.rev
  | _ -> []

(* Prefer the full catalog hint when both scopes are sent.
   headers.get reads the first value only, and to_str rejects
   non-visible bytes; an empty/unreadable first value falls
   through to the other scope, not to later occurrences. *)
let model_refresh_hint headers =
  let read name =
    match
      List.find_opt (fun (k, _) -> String.lowercase_ascii k = name) headers
    with
    | Some (_, v)
      when v <> ""
           && String.for_all
                (fun c ->
                  let code = Char.code c in
                  code = 9 || (code >= 32 && code <= 126))
                v ->
        Some v
    | _ -> None
  in
  match read "x-models-etag" with
  | Some etag -> Some (Models_etag etag)
  | None -> Option.map (fun etag -> Model_etag etag) (read "x-model-etag")
