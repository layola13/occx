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
module U = Codex_util

type token_usage = {
  input_tokens : int64;
  cached_input_tokens : int64;
  cache_write_input_tokens : int64;
  output_tokens : int64;
  reasoning_output_tokens : int64;
  total_tokens : int64;
}

type response_event =
  | Created of { response_id : string option }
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
      token_usage : token_usage option;
      end_turn : bool option;
    }

let event_name = function
  | Created _ -> "created"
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
}

let stream_event_of_json j =
  match J.get_string "type" j with
  | None -> None
  | Some kind ->
      Some
        {
          kind;
          headers = J.get "headers" j;
          metadata = J.get "metadata" j;
          response = J.get "response" j;
          response_id = J.get "response_id" j;
          error = J.get "error" j;
          item = J.get "item" j;
          item_id = J.get_string "item_id" j;
          call_id = J.get_string "call_id" j;
          delta = J.get_string "delta" j;
          text = J.get_string "text" j;
          summary_index = J.get_int64 "summary_index" j;
          content_index = J.get_int64 "content_index" j;
        }

let usage_of_json usage =
  match
    ( J.get_int64 "input_tokens" usage,
      J.get_int64 "output_tokens" usage,
      J.get_int64 "total_tokens" usage )
  with
  | Some input_tokens, Some output_tokens, Some total_tokens ->
      let details = J.get "input_tokens_details" usage in
      let cached_input_tokens =
        match details with
        | Some d -> Option.value (J.get_int64 "cached_tokens" d) ~default:0L
        | None -> 0L
      in
      let cache_write_input_tokens =
        match details with
        | Some d ->
            Option.value (J.get_int64 "cache_write_tokens" d) ~default:0L
        | None -> 0L
      in
      let reasoning_output_tokens =
        match J.get "output_tokens_details" usage with
        | Some d -> Option.value (J.get_int64 "reasoning_tokens" d) ~default:0L
        | None -> 0L
      in
      Some
        {
          input_tokens;
          cached_input_tokens;
          cache_write_input_tokens;
          output_tokens;
          reasoning_output_tokens;
          total_tokens;
        }
  | _ -> None

(* process_responses_event: Ok (Some event) / Ok None (ignored) /
   Error api_error. *)
let process_event ev =
  match ev.kind with
  | "error" -> (
      match Codex_api_error.parse_error_event ev.error with
      | Some e -> Error e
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
      | Some (J.Obj _ as response) ->
          Ok
            (Some
               (Created { response_id = J.get_string "id" response }))
      | _ -> Ok None)
  | "response.failed" -> Error (Codex_api_error.parse_failed_response ev.response)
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
             })
      else
        match ev.response with
        | Some (J.Obj _ as response) -> (
            match J.get_string "id" response with
            | Some response_id ->
                Ok
                  (Some
                     (Completed
                        {
                          interrupted;
                          response_id;
                          token_usage =
                            (match J.get "usage" response with
                            | Some usage -> usage_of_json usage
                            | None -> None);
                          end_turn =
                            (if interrupted then Some false
                             else J.get_bool "end_turn" response);
                        }))
            | None ->
                Error
                  (Codex_api_error.Stream
                     "failed to parse ResponseCompleted: missing id"))
        | _ -> Ok None)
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

type decoder = { mutable buffer : string; mutable finished : bool }

let create_decoder () = { buffer = ""; finished = false }

let split_blocks buffer =
  (* returns (complete blocks, remainder) split on blank lines,
     accepting \n\n and \r\n\r\n *)
  let n = String.length buffer in
  let rec find_sep i =
    if i + 1 < n && buffer.[i] = '\n' && buffer.[i + 1] = '\n' then
      Some (i, 2)
    else if
      i + 3 < n
      && buffer.[i] = '\r'
      && buffer.[i + 1] = '\n'
      && buffer.[i + 2] = '\r'
      && buffer.[i + 3] = '\n'
    then Some (i, 4)
    else if i + 2 < n && buffer.[i] = '\n' && buffer.[i + 1] = '\r' && buffer.[i + 2] = '\n'
    then Some (i, 3)
    else if i >= n then None
    else find_sep (i + 1)
  in
  let rec go start acc =
    match find_sep start with
    | None ->
        ( List.rev acc,
          String.sub buffer start (String.length buffer - start) )
    | Some (idx, sep_len) ->
        go (idx + sep_len)
          (String.sub buffer start (idx - start) :: acc)
  in
  go 0 []

let data_of_block block =
  let lines = String.split_on_char '\n' block in
  let datas =
    List.filter_map
      (fun line ->
        let line = U.trim_end_matches '\r' line in
        if U.starts_with ~prefix:"data:" line then
          let rest = String.sub line 5 (String.length line - 5) in
          let rest =
            if U.starts_with ~prefix:" " rest then
              String.sub rest 1 (String.length rest - 1)
            else rest
          in
          Some rest
        else None)
      lines
  in
  match datas with [] -> None | _ -> Some (String.concat "\n" datas)

(* Feed one chunk; returns the events/errors completed by it and
   the number of complete SSE blocks consumed. The block count
   drives the stream idle timeout: upstream polls the
   eventsource stream with timeout(idle_timeout) per event, so
   the deadline resets on every complete event (including
   unparseable and [DONE] blocks), never on partial bytes.
   After a Completed event the decoder is finished and further
   input is ignored (upstream breaks the loop). *)
let feed_counted decoder chunk =
  if decoder.finished then ([], 0)
  else begin
    decoder.buffer <- decoder.buffer ^ chunk;
    let blocks, rest = split_blocks decoder.buffer in
    decoder.buffer <- rest;
    let results = ref [] in
    let consumed = ref 0 in
    List.iter
      (fun block ->
        if not decoder.finished then begin
          incr consumed;
          match data_of_block block with
          | None -> ()
          | Some "[DONE]" -> ()
          | Some data -> (
              match J.of_string data with
              | Error _ -> () (* upstream: debug + continue *)
              | Ok json -> (
                  match stream_event_of_json json with
                  | None -> ()
                  | Some ev -> (
                      match process_event ev with
                      | Ok (Some (Completed _ as e)) ->
                          results := Ok e :: !results;
                          decoder.finished <- true
                      | Ok (Some e) -> results := Ok e :: !results
                      | Ok None -> ()
                      | Error e -> results := Error e :: !results)))
        end)
      blocks;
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
  feed decoder text
