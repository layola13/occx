(* Completeness deepening round 39 (2026-12-25): codex-api
   bridge + common execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as
   shaping helpers over supplied state — api_bridge.rs whole
   (retry-after preservation matrix, map_api_error_details
   every arm incl. ModelNotFound subreason / CyberPolicy
   context / Misalignment details, TransportError::Http
   ladder with strict UsageLimitMetadata decode falling
   through to RetryLimit, 503 capacity codes with the raw
   slow_down message, 400/403 misalignment, bio/invalid-
   prompt fallbacks, 429 usage/spend/quota ladder, 403
   workspace/strong-session/access-program/request-
   authorization arms, x-error-json STANDARD base64,
   Cloudflare user message, non-HTTP transport arms),
   common.rs whole (with_tool_results raw splice with the
   15MiB budget and per-result skip, AccessPrograms,
   MemorySummarize input/output strict alias serde,
   ReasoningRemovalReason ALL/order/as_str, ResponseEvent
   variants, SafetyBuffering strict serde, Reasoning with
   custom-effort u64 serialization, ReasoningContext,
   StreamOptions, TextFormat/TextControls/OpenAiVerbosity,
   ResponsesApiTools equality/serialize, PromptCacheOptions,
   ResponsesApiRequest + ResponseCreateWsRequest field order
   and skip rules, response_create_client_metadata,
   ResponsesWsRequest tag, create_text_param_for_request,
   ResponseInterrupt, ResponseStream poll), provider.rs
   (azure name/base-url markers), requests/headers.rs
   (session/realtime/subagent/insert validation),
   responses_headers.rs (model refresh hint precedence,
   json headers to http), engine_timing.rs (tracker
   correlation, parse/completed/pre-visible validation),
   guardian_assessment.rs parse, safety_buffering.rs
   treatment_from_headers.  HTTP/clock are host callbacks
   with the same ordering.  Overlap registered only: bridge
   ladder from Codex_api_error, header shaping from
   Codex_api_endpoints, guardian parse from Codex_sse;
   nothing replaced.  ococ overlap unchanged. *)

module J = Codex_json
module E = Codex_api_error
module AE = Codex_api_endpoints

let registry =
  [
    "bridge retry after matrix";
    "bridge details simple arms";
    "bridge details rejection arms";
    "bridge model not found subreason";
    "bridge cyber context preserved";
    "bridge misalignment details preserved";
    "bridge transport http terminal first";
    "bridge 503 capacity codes";
    "bridge slow down raw message";
    "bridge misalignment 400 403";
    "bridge bio invalid prompt fallbacks";
    "bridge invalid image request";
    "bridge unsupported value subreason";
    "bridge internal server error";
    "bridge usage limit strict metadata";
    "bridge usage metadata fallthrough";
    "bridge gateway spend limit";
    "bridge quota arms";
    "bridge retry limit request id";
    "bridge unexpected status 403 arms";
    "bridge cloudflare user message";
    "bridge x error json standard";
    "bridge non http transport arms";
    "common with tool results splice";
    "common with tool results budget skip";
    "common access programs";
    "common memory summarize serde";
    "common reasoning removal reason";
    "common response event variants";
    "common safety buffering strict";
    "common reasoning effort serialize";
    "common reasoning context summary";
    "common stream options text controls";
    "common responses api tools";
    "common prompt cache options";
    "common responses api request order";
    "common ws request conversion";
    "common client metadata trace";
    "common ws request tag";
    "common create text param";
    "common response interrupt stream";
    "provider azure markers";
    "headers session realtime subagent";
    "headers insert validation";
    "responses headers model hint";
    "responses headers json to http";
    "engine timing tracker";
    "engine timing parse completed";
    "engine timing pre visible";
    "guardian assessment parse";
    "safety buffering treatment headers";
    "common constants metadata keys";
    "bridge constants fallbacks";
    "common response id wrapper";
    "safety buffering treatment default";
    "bridge usage limit window u16";
  ]

let registry_count = List.length registry

(* ---------- strict serde helpers ---------- *)

let fields_of = function J.Obj fields -> Some fields | _ -> None

let dup_known fields known =
  List.exists
    (fun k -> List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
    known

let opt_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str v) -> Ok (Some v)
  | Some _ -> Error ()

let req_string fields name =
  match List.assoc_opt name fields with
  | Some (J.Str v) -> Ok v
  | _ -> Error ()

let string_list = function
  | J.Arr items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.Str v :: rest -> go (v :: acc) rest
        | _ -> Error ()
      in
      go [] items
  | _ -> Error ()

(* ---------- api_bridge.rs ---------- *)

let invalid_prompt_error_code = "invalid_prompt"
let invalid_prompt_fallback_message = "Invalid request."
let bio_policy_error_code = "bio_policy"
let bio_policy_fallback_message =
  "This content was flagged for possible biological risk."

let misalignment_policy_violation_error_code =
  "misalignment_policy_violation"

let misalignment_policy_violation_fallback_message =
  "This request was blocked due to a misalignment policy violation."

let cloudflare_blocked_message = E.cloudflare_blocked_message
let api_error_user_message = E.api_error_user_message
let extract_x_error_json_code = E.extract_x_error_json_code
let usage_limit_metadata_of_json = E.usage_limit_metadata_of_json
let misalignment_details_of_json = E.misalignment_details_of_json

type transport_error =
  | Transport_http of {
      status : int;
      url : string option;
      headers : (string * string) list;
      body : string option;
      retry_after_seconds : float option;
    }
  | Transport_retry_limit
  | Transport_timeout
  | Transport_policy of string
  | Transport_connection of string
  | Transport_network of string
  | Transport_build of string
  | Transport_response_too_large of string

(* map_api_error: retry_after is read before mapping and
   re-attached; only Retryable/RateLimitExceeded/
   ServerOverloaded/PolicyCapacityUnavailable and HTTP
   transport carry it. *)
let map_api_error = E.map_api_error
let map_api_error_details = E.map_api_error_details

let map_transport_error = function
  | Transport_http { status; url; headers; body; retry_after_seconds } ->
      let err, _subreason =
        E.map_transport_http ?url ~status ~headers
          ~body:(Option.value body ~default:"")
          ()
      in
      (err, retry_after_seconds)
  | Transport_retry_limit ->
      (E.Err_retry_limit { status = 500; request_id = None }, None)
  | Transport_timeout -> (E.Err_request_timeout, None)
  | Transport_policy denied -> (E.Err_fatal denied, None)
  | Transport_connection source -> (E.Err_connection_failed source, None)
  | Transport_network msg | Transport_build msg -> (E.Err_stream msg, None)
  | Transport_response_too_large msg -> (E.Err_invalid_request msg, None)

(* ---------- common.rs constants ---------- *)

let cyber_fallback_client_metadata_key = AE.cyber_fallback_client_metadata_key

let ws_request_header_traceparent_client_metadata_key =
  AE.ws_request_header_traceparent_client_metadata_key

let ws_request_header_tracestate_client_metadata_key =
  AE.ws_request_header_tracestate_client_metadata_key

let max_response_message_bytes = AE.max_response_message_bytes

(* ---------- common.rs with_tool_results ---------- *)

type tool_result_body = {
  compact_bytes : int;
  as_json : string;
  nested_call_id_json : string option;
}

(* Raw JSON span scanner: serde RawValue rows keep their exact
   source bytes; offsets are byte positions in [json]. *)
let scan_string_end s i =
  let n = String.length s in
  let rec go j =
    if j >= n then None
    else if s.[j] = '\\' then go (j + 2)
    else if s.[j] = '"' then Some (j + 1)
    else go (j + 1)
  in
  if i < n && s.[i] = '"' then go (i + 1) else None

let scan_value_end s i =
  let n = String.length s in
  let skip_ws j =
    let rec go k =
      if k < n && (s.[k] = ' ' || s.[k] = '\t' || s.[k] = '\n' || s.[k] = '\r')
      then go (k + 1)
      else k
    in
    go j
  in
  let i = skip_ws i in
  if i >= n then None
  else
    match s.[i] with
    | '"' -> scan_string_end s i
    | '{' | '[' ->
        let close = if s.[i] = '{' then '}' else ']' in
        let rec go j depth =
          if j >= n then None
          else
            match s.[j] with
            | '"' -> (
                match scan_string_end s j with
                | Some e -> go e depth
                | None -> None)
            | c when c = s.[i] -> go (j + 1) (depth + 1)
            | c when c = close ->
                if depth = 1 then Some (j + 1) else go (j + 1) (depth - 1)
            | _ -> go (j + 1) depth
        in
        go (i + 1) 1
    | _ ->
        let rec go j =
          if
            j < n
            && not
                 (List.mem s.[j] [ ','; '}'; ']'; ' '; '\t'; '\n'; '\r' ])
          then go (j + 1)
          else j
        in
        Some (go i)

let skip_ws s i =
  let n = String.length s in
  let rec go k =
    if k < n && (s.[k] = ' ' || s.[k] = '\t' || s.[k] = '\n' || s.[k] = '\r')
    then go (k + 1)
    else k
  in
  go i

(* Object members as (key, value_start, value_end). *)
let object_members s start =
  let n = String.length s in
  let i = skip_ws s start in
  if i >= n || s.[i] <> '{' then None
  else
    let rec go j acc =
      let j = skip_ws s j in
      if j < n && s.[j] = '}' then Some (List.rev acc)
      else
        match scan_string_end s j with
        | None -> None
        | Some key_end -> (
            let key =
              match J.of_string (String.sub s j (key_end - j)) with
              | Ok (J.Str k) -> Some k
              | _ -> None
            in
            let colon = skip_ws s key_end in
            if colon >= n || s.[colon] <> ':' then None
            else
              let vstart = skip_ws s (colon + 1) in
              match (key, scan_value_end s vstart) with
              | Some key, Some vend ->
                  let after = skip_ws s vend in
                  if after < n && s.[after] = ',' then
                    go (after + 1) ((key, vstart, vend) :: acc)
                  else if after < n && s.[after] = '}' then
                    Some (List.rev ((key, vstart, vend) :: acc))
                  else None
              | _ -> None)
    in
    go (i + 1) []

let array_elements s start =
  let n = String.length s in
  let i = skip_ws s start in
  if i >= n || s.[i] <> '[' then None
  else
    let rec go j acc =
      let j = skip_ws s j in
      if j < n && s.[j] = ']' then Some (List.rev acc)
      else
        match scan_value_end s j with
        | None -> None
        | Some vend ->
            let after = skip_ws s vend in
            if after < n && s.[after] = ',' then
              go (after + 1) ((j, vend) :: acc)
            else if after < n && s.[after] = ']' then
              Some (List.rev ((j, vend) :: acc))
            else None
    in
    go (i + 1) []

(* Locate executed_tool_calls row spans, validating the typed
   Input/Item/Metadata shape (duplicate known fields and
   wrong-typed known fields fail the whole splice). *)
let executed_tool_call_rows json =
  match J.of_string json with
  | Error _ -> None
  | Ok parsed -> (
      match fields_of parsed with
      | None -> None
      | Some fields ->
          if dup_known fields [ "input" ] then None
          else
            match List.assoc_opt "input" fields with
            | Some (J.Arr items) ->
                let item_ok item =
                  match fields_of item with
                  | None -> false
                  | Some f ->
                      (not
                         (dup_known f
                            [ "internal_chat_message_metadata_passthrough" ]))
                      &&
                      (match
                         List.assoc_opt
                           "internal_chat_message_metadata_passthrough" f
                       with
                      | None | Some J.Null -> true
                      | Some (J.Obj mf) ->
                          (not (dup_known mf [ "executed_tool_calls" ]))
                          &&
                          (match List.assoc_opt "executed_tool_calls" mf with
                          | None | Some J.Null -> true
                          | Some (J.Arr _) -> true
                          | Some _ -> false)
                      | Some _ -> false)
                in
                if not (List.for_all item_ok items) then None
                else
                  (match object_members json 0 with
                  | None -> None
                  | Some members -> (
                      match
                        List.find_opt (fun (k, _, _) -> k = "input") members
                      with
                      | None -> None
                      | Some (_, istart, _) -> (
                          match array_elements json istart with
                          | None -> None
                          | Some elements ->
                              Some
                                (List.map
                                   (fun (estart, _) ->
                                     match object_members json estart with
                                     | None -> None
                                     | Some mf -> (
                                         match
                                           List.find_opt
                                             (fun (k, _, _) ->
                                               k
                                               = "internal_chat_message_metadata_passthrough")
                                             mf
                                         with
                                         | None -> None
                                         | Some (_, mstart, _) -> (
                                             match object_members json mstart with
                                             | None -> None
                                             | Some mm -> (
                                                 match
                                                   List.find_opt
                                                     (fun (k, _, _) ->
                                                       k
                                                       = "executed_tool_calls")
                                                     mm
                                                 with
                                                 | None -> None
                                                 | Some (_, astart, _) ->
                                                     array_elements json
                                                       astart))))
                                   elements))))
            | _ -> None)

let with_tool_results json results =
  let remaining = max_response_message_bytes - String.length json in
  if remaining < 0 || results = [] || remaining = 0 then None
  else
    match executed_tool_call_rows json with
    | None -> None
    | Some rows ->
        let buf = Buffer.create (String.length json + 256) in
        let cursor = ref 0 in
        let remaining = ref remaining in
        let failed = ref false in
        List.iter
          (fun (item, call, body) ->
            if not !failed then
              match List.nth_opt rows item with
              | Some (Some calls) -> (
                  match List.nth_opt calls call with
                  | None -> failed := true
                  | Some (rstart, rend) ->
                      let row = String.sub json rstart (rend - rstart) in
                      let row_len = String.length row in
                      if
                        row_len < 2 || row.[0] <> '{'
                        || row.[row_len - 1] <> '}'
                        || row_len = 2
                      then failed := true
                      else
                        let close = rend - 1 in
                        if close <= !cursor then failed := true
                        else
                          let field = ",\"tool_result\":" in
                          let call_id_field = ",\"tool_result_call_id\":" in
                          let call_id_bytes =
                            match body.nested_call_id_json with
                            | Some _ -> String.length call_id_field
                            | None -> 0
                          in
                          let cost =
                            String.length field + body.compact_bytes
                            + call_id_bytes
                          in
                          if cost > !remaining then
                            (* continue: skip this result only *)
                            ()
                          else begin
                            Buffer.add_substring buf json !cursor
                              (close - !cursor);
                            Buffer.add_string buf field;
                            Buffer.add_string buf body.as_json;
                            (match body.nested_call_id_json with
                            | Some id ->
                                Buffer.add_string buf call_id_field;
                                Buffer.add_string buf id
                            | None -> ());
                            cursor := close;
                            remaining := !remaining - cost
                          end)
              | _ -> failed := true)
          results;
        if !failed || Buffer.length buf = 0 then None
        else begin
          Buffer.add_substring buf json !cursor
            (String.length json - !cursor);
          Some (Buffer.contents buf)
        end

(* ---------- common.rs types ---------- *)

type cyber_access_program = Standard | Daybreak_blue | Daybreak_red

let access_programs_to_json = function
  | Standard -> J.obj [ ("cyber", J.str "standard") ]
  | Daybreak_blue -> J.obj [ ("cyber", J.str "daybreak_blue") ]
  | Daybreak_red -> J.obj [ ("cyber", J.str "daybreak_red") ]

type raw_memory = {
  raw_memory_id : string;
  source_path : string;
  items : J.t list;
}

type reasoning = {
  effort : reasoning_effort option;
  summary : reasoning_summary option;
  context : reasoning_context option;
}

and reasoning_effort =
  | Effort_none
  | Effort_minimal
  | Effort_low
  | Effort_medium
  | Effort_high
  | Effort_xhigh
  | Effort_max
  | Effort_ultra
  | Effort_persistent
  | Effort_custom of string

and reasoning_summary =
  | Summary_auto
  | Summary_concise
  | Summary_detailed
  | Summary_none

and reasoning_context = Context_auto | Current_turn | All_turns

let reasoning_effort_as_str = function
  | Effort_none -> "none"
  | Effort_minimal -> "minimal"
  | Effort_low -> "low"
  | Effort_medium -> "medium"
  | Effort_high -> "high"
  | Effort_xhigh -> "xhigh"
  | Effort_max -> "max"
  | Effort_ultra -> "ultra"
  | Effort_persistent -> "persistent"
  | Effort_custom v -> v

(* serialize_reasoning_effort: a Custom value that parses as
   u64 serializes as a JSON number.  Round 75: the full u64
   range serializes as a number (was capped at i64 max by
   Int64.of_string_opt), with leading plus/zeros normalized
   away exactly as the parsed value renders. *)
let reasoning_effort_to_json = function
  | Effort_custom v -> (
      let digits =
        if v <> "" && v.[0] = '+' then String.sub v 1 (String.length v - 1)
        else v
      in
      if
        digits <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') digits
      then
        let i = ref 0 in
        while !i + 1 < String.length digits && digits.[!i] = '0' do
          incr i
        done;
        let normalized = String.sub digits !i (String.length digits - !i) in
        if
          String.length normalized > 20
          || (String.length normalized = 20
             && normalized > "18446744073709551615")
        then J.str v
        else J.Num normalized
      else J.str v)
  | effort -> J.str (reasoning_effort_as_str effort)

let reasoning_summary_to_string = function
  | Summary_auto -> "auto"
  | Summary_concise -> "concise"
  | Summary_detailed -> "detailed"
  | Summary_none -> "none"

let reasoning_context_to_string = function
  | Context_auto -> "auto"
  | Current_turn -> "current_turn"
  | All_turns -> "all_turns"

let reasoning_to_json r =
  let fields = [] in
  let fields =
    match r.effort with
    | Some e -> fields @ [ ("effort", reasoning_effort_to_json e) ]
    | None -> fields
  in
  let fields =
    match r.summary with
    | Some s -> fields @ [ ("summary", J.str (reasoning_summary_to_string s)) ]
    | None -> fields
  in
  let fields =
    match r.context with
    | Some c -> fields @ [ ("context", J.str (reasoning_context_to_string c)) ]
    | None -> fields
  in
  J.obj fields

type memory_summarize_input = {
  ms_model : string;
  raw_memories : raw_memory list;
  ms_reasoning : reasoning option;
}

let memory_summarize_input_to_json input =
  let fields =
    [
      ("model", J.str input.ms_model);
      ( "traces",
        J.arr
          (List.map
             (fun m ->
               J.obj
                 [
                   ("id", J.str m.raw_memory_id);
                   ("metadata", J.obj [ ("source_path", J.str m.source_path) ]);
                   ("items", J.arr m.items);
                 ])
             input.raw_memories) );
    ]
  in
  let fields =
    match input.ms_reasoning with
    | Some r -> fields @ [ ("reasoning", reasoning_to_json r) ]
    | None -> fields
  in
  J.obj fields

type memory_summarize_output = {
  output_raw_memory : string;
  memory_summary : string;
}

(* trace_summary with alias raw_memory: both present is a
   duplicate-field error; memory_summary required String. *)
let memory_summarize_output_of_json j =
  match fields_of j with
  | None -> Error ()
  | Some fields ->
      let traces =
        List.filter
          (fun (k, _) -> k = "trace_summary" || k = "raw_memory")
          fields
      in
      if
        List.length traces <> 1
        || dup_known fields [ "memory_summary" ]
      then Error ()
      else
        (match (snd (List.hd traces), req_string fields "memory_summary") with
        | J.Str output_raw_memory, Ok memory_summary ->
            Ok { output_raw_memory; memory_summary }
        | _ -> Error ())

type response_id = Response_id of string

type reasoning_removal_reason =
  | Organization_mismatch
  | End_user_mismatch
  | Model_mismatch
  | Prefix_mismatch
  | Turn_boundary
  | Removal_other

let reasoning_removal_reason_all =
  [
    Organization_mismatch;
    End_user_mismatch;
    Model_mismatch;
    Prefix_mismatch;
    Turn_boundary;
    Removal_other;
  ]

let reasoning_removal_reason_as_str = function
  | Organization_mismatch -> "organization_mismatch"
  | End_user_mismatch -> "end_user_mismatch"
  | Model_mismatch -> "model_mismatch"
  | Prefix_mismatch -> "prefix_mismatch"
  | Turn_boundary -> "turn_boundary"
  | Removal_other -> "other"

let reasoning_removal_reason_compare a b =
  let rank r =
    let rec go i = function
      | [] -> 6
      | x :: _ when x = r -> i
      | _ :: rest -> go (i + 1) rest
    in
    go 0 reasoning_removal_reason_all
  in
  compare (rank a) (rank b)

type safety_buffering = {
  use_cases : string list;
  reasons : string list;
  show_buffering_ui : bool;
  faster_model : string option;
}

(* SafetyBuffering strict serde: use_cases/reasons required
   Vec<String>, retry_model Option<String>, show_buffering_ui
   skipped (always false on decode).  Round 75: upstream
   decodes via serde_json::from_value on an already-parsed
   Value, whose Map has already collapsed duplicate keys
   last-wins, so duplicates are last-wins here too (the sse
   copy already read them that way), not duplicate-field
   errors as a from_slice decode would give. *)
let safety_buffering_of_json j =
  match fields_of j with
  | None -> Error ()
  | Some fields ->
      let last name =
        List.fold_left
          (fun acc (k, v) -> if k = name then Some v else acc)
          None fields
      in
      let opt_string_last name =
        match last name with
        | None | Some J.Null -> Ok None
        | Some (J.Str v) -> Ok (Some v)
        | Some _ -> Error ()
      in
      (match
         ( Option.map string_list (last "use_cases"),
           Option.map string_list (last "reasons"),
           opt_string_last "retry_model" )
       with
      | Some (Ok use_cases), Some (Ok reasons), Ok faster_model ->
          Ok { use_cases; reasons; show_buffering_ui = false; faster_model }
      | _ -> Error ())

type safety_buffering_treatment = { treatment_faster_model : string option }

let default_safety_buffering_treatment = { treatment_faster_model = None }

type response_event =
  | Created of {
      created_response_id : string option;
      created_cyber_access_program : cyber_access_program option;
    }
  | Safety_buffering_event of safety_buffering
  | Output_item_done of J.t
  | Output_item_added of J.t
  | Server_model of string
  | Model_verifications of J.t list
  | Turn_moderation_metadata of J.t
  | Guardian_assessment_event of AE.guardian_assessment
  | Server_reasoning_included of bool
  | Completed of {
      interrupted : bool;
      completed_response_id : string;
      completed_cyber_access_program : cyber_access_program option;
      engine_timing : J.t option;
      token_usage : J.t option;
      usage_metadata : J.t option;
      reasoning_removals : (reasoning_removal_reason * int64) list option;
      end_turn : bool option;
    }
  | Output_text_delta of string
  | Tool_call_input_delta of {
      delta_item_id : string;
      delta_call_id : string option;
      delta_text : string;
    }
  | Reasoning_summary_delta of { summary_delta : string; summary_index : int64 }
  | Reasoning_summary_done of {
      done_item_id : string;
      done_text : string;
      done_summary_index : int64;
    }
  | Reasoning_content_delta of {
      content_delta : string;
      content_index : int64;
    }
  | Reasoning_summary_part_added of { part_summary_index : int64 }
  | Rate_limits of J.t
  | Models_etag of string
  | Model_etag of string

type reasoning_summary_delivery = Sequential_cutoff

let stream_options_to_json = function
  | Sequential_cutoff ->
      J.obj [ ("reasoning_summary_delivery", J.str "sequential_cutoff") ]

type text_format_type = Json_schema

type text_format = {
  format_type : text_format_type;
  strict : bool;
  schema : J.t;
  format_name : string;
}

let default_text_format =
  { format_type = Json_schema; strict = false; schema = J.null; format_name = "" }

let text_format_to_json f =
  J.obj
    [
      ("type", J.str "json_schema");
      ("strict", J.bool f.strict);
      ("schema", f.schema);
      ("name", J.str f.format_name);
    ]

type openai_verbosity = Verbosity_low | Verbosity_medium | Verbosity_high

let default_openai_verbosity = Verbosity_medium

let openai_verbosity_to_string = function
  | Verbosity_low -> "low"
  | Verbosity_medium -> "medium"
  | Verbosity_high -> "high"

type text_controls = {
  verbosity : openai_verbosity option;
  format : text_format option;
}

let default_text_controls = { verbosity = None; format = None }

let text_controls_to_json c =
  let fields = [] in
  let fields =
    match c.verbosity with
    | Some v -> fields @ [ ("verbosity", J.str (openai_verbosity_to_string v)) ]
    | None -> fields
  in
  let fields =
    match c.format with
    | Some f -> fields @ [ ("format", text_format_to_json f) ]
    | None -> fields
  in
  J.obj fields

(* ResponsesApiTools: raw JSON, equality by raw text. *)
type responses_api_tools = { tools_raw : string }

let responses_api_tools_of_raw raw = { tools_raw = raw }
let responses_api_tools_equal a b = a.tools_raw = b.tools_raw

let responses_api_tools_to_json t =
  match J.of_string t.tools_raw with Ok j -> j | Error _ -> J.null

type prompt_cache_ttl = Thirty_minutes | Twelve_hours

let prompt_cache_options_to_json = function
  | Thirty_minutes -> J.obj [ ("ttl", J.str "30m") ]
  | Twelve_hours -> J.obj [ ("ttl", J.str "12h") ]

type request_country = Country_omitted | Country_unknown | Country_known of string

let request_country_is_omitted = function Country_omitted -> true | _ -> false

let request_country_to_json = function
  | Country_known code -> J.str code
  | Country_unknown | Country_omitted -> J.null

type responses_api_request = {
  model : string;
  stream : bool;
  service_tier : string option;
  input : J.t list;
  tools : responses_api_tools option;
  tool_choice : string;
  parallel_tool_calls : bool;
  request_reasoning : reasoning option;
  store : bool;
  stream_options : reasoning_summary_delivery option;
  include_fields : string list;
  prompt_cache_key : string option;
  prompt_cache_options : prompt_cache_ttl option;
  text : text_controls option;
  client_metadata : (string * string) list option;
  access_programs : cyber_access_program option;
  request_country : request_country;
}

let opt_field fields name value =
  match value with Some v -> fields @ [ (name, v) ] | None -> fields

let client_metadata_to_json entries =
  J.obj (List.map (fun (k, v) -> (k, J.str v)) entries)

(* Field order is declaration order; reasoning serializes
   even when None (no skip), optional fields skip on None. *)
let responses_api_request_to_json r =
  let fields = [ ("model", J.str r.model); ("stream", J.bool r.stream) ] in
  let fields =
    opt_field fields "service_tier" (Option.map J.str r.service_tier)
  in
  let fields = fields @ [ ("input", J.arr r.input) ] in
  let fields =
    opt_field fields "tools" (Option.map responses_api_tools_to_json r.tools)
  in
  let fields =
    fields
    @ [
        ("tool_choice", J.str r.tool_choice);
        ("parallel_tool_calls", J.bool r.parallel_tool_calls);
        ( "reasoning",
          match r.request_reasoning with
          | Some reasoning -> reasoning_to_json reasoning
          | None -> J.null );
        ("store", J.bool r.store);
      ]
  in
  let fields =
    opt_field fields "stream_options"
      (Option.map stream_options_to_json r.stream_options)
  in
  let fields =
    fields @ [ ("include", J.arr (List.map J.str r.include_fields)) ]
  in
  let fields =
    opt_field fields "prompt_cache_key" (Option.map J.str r.prompt_cache_key)
  in
  let fields =
    opt_field fields "prompt_cache_options"
      (Option.map prompt_cache_options_to_json r.prompt_cache_options)
  in
  let fields = opt_field fields "text" (Option.map text_controls_to_json r.text) in
  let fields =
    opt_field fields "client_metadata"
      (Option.map client_metadata_to_json r.client_metadata)
  in
  let fields =
    opt_field fields "access_programs"
      (Option.map access_programs_to_json r.access_programs)
  in
  let fields =
    if request_country_is_omitted r.request_country then fields
    else fields @ [ ("request_country", request_country_to_json r.request_country) ]
  in
  J.obj fields

type response_create_ws_request = {
  ws_model : string;
  ws_stream : bool;
  ws_service_tier : string option;
  previous_response_id : string option;
  ws_input : J.t list;
  ws_tool_results : (int * int * tool_result_body) list;
  ws_tools_raw : string option;
  ws_tool_choice : string;
  ws_parallel_tool_calls : bool;
  ws_reasoning : reasoning option;
  ws_store : bool;
  ws_stream_options : reasoning_summary_delivery option;
  ws_include : string list;
  ws_prompt_cache_key : string option;
  ws_prompt_cache_options : prompt_cache_ttl option;
  ws_text : text_controls option;
  generate : bool option;
  ws_client_metadata : (string * string) list option;
  ws_access_programs : cyber_access_program option;
  ws_request_country : request_country;
}

(* From<&ResponsesApiRequest>: previous_response_id/generate
   None, tool_results empty (skipped on the wire). *)
let response_create_ws_request_of_request (r : responses_api_request) =
  {
    ws_model = r.model;
    ws_stream = r.stream;
    ws_service_tier = r.service_tier;
    previous_response_id = None;
    ws_input = r.input;
    ws_tool_results = [];
    ws_tools_raw = Option.map (fun t -> t.tools_raw) r.tools;
    ws_tool_choice = r.tool_choice;
    ws_parallel_tool_calls = r.parallel_tool_calls;
    ws_reasoning = r.request_reasoning;
    ws_store = r.store;
    ws_stream_options = r.stream_options;
    ws_include = r.include_fields;
    ws_prompt_cache_key = r.prompt_cache_key;
    ws_prompt_cache_options = r.prompt_cache_options;
    ws_text = r.text;
    generate = None;
    ws_client_metadata = r.client_metadata;
    ws_access_programs = r.access_programs;
    ws_request_country = r.request_country;
  }

let response_create_ws_request_to_json r =
  let fields = [ ("model", J.str r.ws_model); ("stream", J.bool r.ws_stream) ] in
  let fields =
    opt_field fields "service_tier" (Option.map J.str r.ws_service_tier)
  in
  let fields =
    opt_field fields "previous_response_id"
      (Option.map J.str r.previous_response_id)
  in
  let fields = fields @ [ ("input", J.arr r.ws_input) ] in
  let fields =
    opt_field fields "tools"
      (Option.map
         (fun raw -> match J.of_string raw with Ok j -> j | Error _ -> J.null)
         r.ws_tools_raw)
  in
  let fields =
    fields
    @ [
        ("tool_choice", J.str r.ws_tool_choice);
        ("parallel_tool_calls", J.bool r.ws_parallel_tool_calls);
        ( "reasoning",
          match r.ws_reasoning with
          | Some reasoning -> reasoning_to_json reasoning
          | None -> J.null );
        ("store", J.bool r.ws_store);
      ]
  in
  let fields =
    opt_field fields "stream_options"
      (Option.map stream_options_to_json r.ws_stream_options)
  in
  let fields =
    fields @ [ ("include", J.arr (List.map J.str r.ws_include)) ]
  in
  let fields =
    opt_field fields "prompt_cache_key"
      (Option.map J.str r.ws_prompt_cache_key)
  in
  let fields =
    opt_field fields "prompt_cache_options"
      (Option.map prompt_cache_options_to_json r.ws_prompt_cache_options)
  in
  let fields =
    opt_field fields "text" (Option.map text_controls_to_json r.ws_text)
  in
  let fields = opt_field fields "generate" (Option.map J.bool r.generate) in
  let fields =
    opt_field fields "client_metadata"
      (Option.map client_metadata_to_json r.ws_client_metadata)
  in
  let fields =
    opt_field fields "access_programs"
      (Option.map access_programs_to_json r.ws_access_programs)
  in
  let fields =
    if request_country_is_omitted r.ws_request_country then fields
    else
      fields
      @ [ ("request_country", request_country_to_json r.ws_request_country) ]
  in
  J.obj fields

type w3c_trace_context = {
  traceparent : string option;
  tracestate : string option;
}

(* response_create_client_metadata: trace keys overwrite,
   empty map collapses to None. *)
let response_create_client_metadata client_metadata trace =
  let entries = Option.value client_metadata ~default:[] in
  let set entries key value =
    List.filter (fun (k, _) -> k <> key) entries @ [ (key, value) ]
  in
  let entries =
    match Option.bind trace (fun t -> t.traceparent) with
    | Some v ->
        set entries ws_request_header_traceparent_client_metadata_key v
    | None -> entries
  in
  let entries =
    match Option.bind trace (fun t -> t.tracestate) with
    | Some v -> set entries ws_request_header_tracestate_client_metadata_key v
    | None -> entries
  in
  if entries = [] then None else Some entries

type responses_ws_request = Response_create of response_create_ws_request

let responses_ws_request_to_json = function
  | Response_create r -> (
      match response_create_ws_request_to_json r with
      | J.Obj fields -> J.obj (("type", J.str "response.create") :: fields)
      | other -> other)

let create_text_param_for_request verbosity output_schema output_schema_strict =
  match (verbosity, output_schema) with
  | None, None -> None
  | _ ->
      Some
        {
          verbosity;
          format =
            Option.map
              (fun schema ->
                {
                  format_type = Json_schema;
                  strict = output_schema_strict;
                  schema;
                  format_name = "codex_output_schema";
                })
              output_schema;
        }

type response_interrupt = Drain | Cancel of float

type response_stream = {
  routing_affinity : string option;
  rx_event : (response_event, E.t) result list ref;
  upstream_request_id : string option;
  interrupt : (response_interrupt -> unit) option;
}

let response_stream_poll_next stream =
  match !(stream.rx_event) with
  | [] -> None
  | event :: rest ->
      stream.rx_event := rest;
      Some event

(* ---------- provider.rs ---------- *)

let is_azure_provider_name name = String.lowercase_ascii name = "azure"

let matches_azure_responses_base_url base_url =
  let lower = String.lowercase_ascii base_url in
  let contains marker =
    let n = String.length lower and m = String.length marker in
    let rec go i =
      i + m <= n && (String.sub lower i m = marker || go (i + 1))
    in
    go 0
  in
  List.exists contains
    [
      "openai.azure.";
      "cognitiveservices.azure.";
      "aoai.azure.";
      "azure-api.";
      "azurefd.";
      "windows.net/openai";
    ]

let is_azure_responses_provider name base_url =
  is_azure_provider_name name
  ||
  match base_url with
  | Some url -> matches_azure_responses_base_url url
  | None -> false

(* ---------- requests/headers.rs ---------- *)

let x_codex_turn_metadata_header = AE.x_codex_turn_metadata_header
let insert_header = AE.insert_header
let build_session_headers = AE.build_session_headers

let build_realtime_thread_headers = AE.build_realtime_thread_headers_with_source

type session_source =
  | Source_other
  | Source_subagent of subagent_source

and subagent_source =
  | Sub_review
  | Sub_compact
  | Sub_memory_consolidation
  | Sub_thread_spawn
  | Sub_other of string

let subagent_header_of_source = function
  | Some (Source_subagent sub) -> (
      match sub with
      | Sub_review -> Some "review"
      | Sub_compact -> Some "compact"
      | Sub_memory_consolidation -> Some "memory_consolidation"
      | Sub_thread_spawn -> Some "collab_spawn"
      | Sub_other label -> Some label)
  | _ -> None

(* ---------- responses_headers.rs ---------- *)

let header_text_first headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then
        if String.for_all (fun c -> Char.code c < 128) v then Some v else None
      else None)
    headers

(* Prefer the full catalog hint when both scopes arrive;
   empty values are absent. *)
let model_refresh_hint headers =
  let read name =
    match header_text_first headers name with
    | Some v when v <> "" -> Some v
    | _ -> None
  in
  match read "x-models-etag" with
  | Some etag -> Some (Models_etag etag)
  | None -> Option.map (fun etag -> Model_etag etag) (read "x-model-etag")

let json_header_value = function
  | J.Str v -> Some v
  | J.Num n -> Some n
  | J.Bool b -> Some (if b then "true" else "false")
  | _ -> None

(* Invalid names and unsupported/invalid values are ignored;
   insert replaces duplicates (case-insensitive). *)
let json_headers_to_http_headers fields =
  List.fold_left
    (fun acc (name, value) ->
      match json_header_value value with
      | Some v -> insert_header acc name v
      | None -> acc)
    [] fields

(* ---------- engine_timing.rs ---------- *)

type response_engine_durations = { ttft_ms : float; generation_ms : float }

type engine_timing = {
  timing_version : int64;
  timing_complete : bool;
  timing_boundary : string;
  timing_num_engine_calls : int64;
  engine_service_ttft_ms : float option;
  engine_service_sampling_ms : float option;
}

type response_engine_timing = {
  timing_response_id : string;
  completed : response_engine_durations option;
  pre_visible : engine_timing option;
}

type response_engine_timing_tracker = {
  mutable response_count : int;
  mutable completed_count : int;
  mutable tracker_completed : (string * response_engine_durations) option;
  mutable pre_visible_count : int;
  mutable tracker_pre_visible : (string * engine_timing) option;
}

let create_engine_timing_tracker () =
  {
    response_count = 0;
    completed_count = 0;
    tracker_completed = None;
    pre_visible_count = 0;
    tracker_pre_visible = None;
  }

let tracker_record_response tracker =
  tracker.response_count <- tracker.response_count + 1

let tracker_record_timing tracker timing =
  (match timing.completed with
  | Some completed ->
      tracker.completed_count <- tracker.completed_count + 1;
      tracker.tracker_completed <- Some (timing.timing_response_id, completed)
  | None -> ());
  match timing.pre_visible with
  | Some pre_visible ->
      tracker.pre_visible_count <- tracker.pre_visible_count + 1;
      tracker.tracker_pre_visible <-
        Some (timing.timing_response_id, pre_visible)
  | None -> ()

(* Completed requires exactly one response and one completed
   timing; pre-visible only one pre-visible timing; both
   scopes are taken (consumed) either way. *)
let tracker_take_for_response tracker response_id =
  let completed =
    let taken = tracker.tracker_completed in
    tracker.tracker_completed <- None;
    match taken with
    | Some (id, durations)
      when tracker.response_count = 1 && tracker.completed_count = 1
           && id = response_id ->
        Some durations
    | _ -> None
  in
  let pre_visible =
    let taken = tracker.tracker_pre_visible in
    tracker.tracker_pre_visible <- None;
    match taken with
    | Some (id, timing)
      when tracker.pre_visible_count = 1 && id = response_id ->
        Some timing
    | _ -> None
  in
  if completed = None && pre_visible = None then None
  else
    Some
      { timing_response_id = response_id; completed; pre_visible }

let json_f64 = function
  | J.Num n -> float_of_string_opt n
  | _ -> None

let json_u64 = function
  | J.Num n -> (
      match Int64.of_string_opt n with
      | Some v when v >= 0L -> Some v
      | _ -> None)
  | _ -> None

let parse_engine_completed path =
  match fields_of path with
  | None -> None
  | Some fields -> (
      match
        ( List.assoc_opt "scope" fields,
          Option.bind (List.assoc_opt "num_engine_calls" fields) json_u64,
          Option.bind (List.assoc_opt "engine_iapi_total_ms" fields) json_f64,
          Option.bind
            (List.assoc_opt "sampling_and_stream_total_ms" fields)
            json_f64 )
      with
      | Some (J.Str "response"), Some 1L, Some total_ms, Some generation_ms
        when Float.is_finite total_ms && generation_ms >= 0.0
             && generation_ms <= total_ms ->
          (* Duration::try_from_secs_f64 bounds. *)
          if total_ms /. 1000.0 > 1.8446744073709552e19 then None
          else
            Some
              {
                ttft_ms = total_ms -. generation_ms;
                generation_ms;
              }
      | _ -> None)

(* EngineTiming strict serde with field aliases; version must
   be 1; a complete timing needs calls and finite
   non-negative measurements. *)
let parse_engine_pre_visible value =
  match fields_of value with
  | None -> None
  | Some fields ->
      let aliased name =
        match List.assoc_opt name fields with
        | Some _ as hit -> hit
        | None -> None
      in
      let version = Option.bind (aliased "version") json_u64 in
      let complete =
        match aliased "complete" with
        | Some (J.Bool b) -> Some b
        | _ -> None
      in
      let boundary =
        match aliased "boundary" with
        | Some (J.Str ("first_output_text_or_refusal" | "response_end" as b)) ->
            Some b
        | _ -> None
      in
      let calls = Option.bind (aliased "num_engine_calls") json_u64 in
      let opt_f64 name =
        match aliased name with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match json_f64 v with
            | Some f -> Ok (Some f)
            | None -> Error ())
      in
      (match
         ( version,
           complete,
           boundary,
           calls,
           opt_f64 "engine_service_ttft_ms",
           opt_f64 "engine_service_sampling_ms" )
       with
      | Some 1L, Some timing_complete, Some timing_boundary,
        Some timing_num_engine_calls, Ok engine_service_ttft_ms,
        Ok engine_service_sampling_ms ->
          let timing =
            {
              timing_version = 1L;
              timing_complete;
              timing_boundary;
              timing_num_engine_calls;
              engine_service_ttft_ms;
              engine_service_sampling_ms;
            }
          in
          let valid_measurement = function
            | Some ms -> Float.is_finite ms && ms >= 0.0
            | None -> false
          in
          if
            timing_complete
            && (timing_num_engine_calls = 0L
               || not (valid_measurement engine_service_ttft_ms)
               || not (valid_measurement engine_service_sampling_ms))
          then None
          else Some timing
      | _ -> None)

let parse_engine_timing value =
  match fields_of value with
  | None -> None
  | Some fields -> (
      match List.assoc_opt "response_id" fields with
      | Some (J.Str response_id) when response_id <> "" ->
          let completed =
            Option.bind (List.assoc_opt "critical_path" fields)
              parse_engine_completed
          in
          let pre_visible =
            Option.bind (List.assoc_opt "pre_visible_inference" fields)
              parse_engine_pre_visible
          in
          if completed = None && pre_visible = None then None
          else
            Some
              { timing_response_id = response_id; completed; pre_visible }
      | _ -> None)

(* ---------- guardian_assessment.rs / safety_buffering.rs ---------- *)

let parse_guardian_assessment = AE.parse_guardian_assessment

let x_codex_safety_buffering_enabled_header =
  AE.x_codex_safety_buffering_enabled_header

let x_codex_safety_buffering_faster_model_header =
  AE.x_codex_safety_buffering_faster_model_header

(* treatment_from_headers: either header present yields a
   treatment; the enabled value never gates the faster
   model; a non-UTF8 faster model is None. *)
let treatment_from_headers headers =
  let has name =
    List.exists (fun (k, _) -> String.lowercase_ascii k = name) headers
  in
  if
    (not (has x_codex_safety_buffering_enabled_header))
    && not (has x_codex_safety_buffering_faster_model_header)
  then None
  else
    Some
      {
        treatment_faster_model =
          header_text_first headers
            x_codex_safety_buffering_faster_model_header;
      }
