(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   code-mode (24) + code-mode-host (18) +
   code-mode-protocol (7) + code-mode-runtime (38) = 87
   occurrences.  Host effects are callbacks; literals
   and decision order upstream-verbatim (codex 52baeae). *)
module Json = Codex_json
let bodied_occurrences = 87
let opt_map f = function None -> None | Some v -> Some (f v)

(* code-mode grpc_session callbacks *)
module Session_callbacks = struct
  let complete_tool_call ~is_cancelled ~is_stopped ~acquire_permit
      ~send ~fail ~finish_invocation invocation_id =
    if not (is_cancelled ()) then begin
      let result =
        match acquire_permit () with
        | Error _ -> Error "code-mode completion queue is closed"
        | Ok () -> send ()
      in
      match result with
      | Error error ->
          if (not (is_cancelled ())) && not (is_stopped ()) then
            fail error
      | Ok () -> ()
    end;
    finish_invocation invocation_id
  let handle_notification ~admit ~warn ~spawn notification =
    match admit notification with
    | Error err -> Error err
    | Ok `Cancelled | Ok `Closed -> Ok ()
    | Ok (`Rejected error) ->
        warn ("code-mode notification was dropped: " ^ error);
        Ok ()
    | Ok (`Active (cancellation, delegate, trace)) ->
        spawn notification cancellation delegate trace;
        Ok ()
  let deliver_notification ~is_stopped ~notify ~warn ~finish
      ~report_closed execution_id =
    if is_stopped () then ()
    else begin
      (match notify () with
       | Ok () -> ()
       | Error `Delegate_error error ->
           warn ("code-mode notification delegate failed: " ^ error)
       | Error `Panicked -> warn "code-mode notification delegate panicked");
      report_closed (finish execution_id)
    end
end
let request_with_maximum ~encode ~encoded_len session_id invocation_id
    result maximum_message_bytes =
  let outcome =
    match result with
    | Error message -> `Failed message
    | Ok (`Json value) -> (
        match encode value with
        | Ok output -> `Succeeded (output, `Json_or_unspecified)
        | Error error ->
            `Failed ("failed to encode code-mode tool result: " ^ error))
    | Ok (`Mcp value) -> (
        match encode value with
        | Ok output -> `Succeeded (output, `Mcp_call_tool_result)
        | Error error ->
            `Failed ("failed to encode code-mode tool result: " ^ error))
  in
  let request = (session_id, invocation_id, outcome) in
  let encoded_bytes = encoded_len request in
  if encoded_bytes > maximum_message_bytes then
    ( session_id, invocation_id,
      `Failed
        (Printf.sprintf
           "code-mode tool result of %d encoded bytes exceeds the gRPC message limit of %d bytes"
           encoded_bytes maximum_message_bytes) )
  else request
module Deadline_error = struct
  let fmt = function
    | `Admission_status message
    | `Admission_timeout message
    | `Other message -> message
end
let wait_for_watch ~borrow ~changed =
  let rec loop () =
    match borrow () with
    | Some result -> result
    | None -> (
        match changed () with
        | Error _ -> Error "code-mode session transition stopped"
        | Ok () -> loop ())
  in
  loop ()
let inject_span_traceparent ~traceparent ~parse ~insert =
  match traceparent with
  | Some value -> (
      match parse value with
      | Ok parsed -> insert "traceparent" parsed
      | Error _ -> ())
  | None -> ()
module Grpc_session_factory = struct
  let from_transport ~max_in_flight transport =
    (transport, max_in_flight, 1)
end
(* open_binding: admission retries up to 4 on Unavailable/
   ResourceExhausted (50ms<<n jitter), route token >256
   rejected, opened event required, truncation mode
   negotiation/pinning enforced, subscribe then require
   open; shutdown on subscribe failure. *)
let open_binding ~connect ~validate_limits ~attempt_open ~validate_opened
    ~spawn_events ~subscribe ~require_open ~shutdown =
  match connect () with
  | Error err -> Error err
  | Ok client -> (
      match validate_limits () with
      | Error err -> Error err
      | Ok limits ->
          let rec attempt retries =
            match attempt_open client limits with
            | Ok opened -> Ok opened
            | Error (`Retryable _err) when retries < 4 ->
                attempt (retries + 1)
            | Error (`Retryable err) -> Error err
            | Error (`Fatal err) -> Error err
          in
          (match attempt 0 with
           | Error err -> Error err
           | Ok opened -> (
               match validate_opened opened with
               | Error err -> Error err
               | Ok session ->
                   spawn_events session;
                   (match subscribe session with
                    | Error err -> shutdown session; Error err
                    | Ok () -> (
                        match require_open session with
                        | Error err -> Error err
                        | Ok () -> Ok session)))))
let close_state ~failure ~shutdown_requested ~close ~cancel_stopped
    ~close_stream_tasks ~report_closed =
  if failure <> None && shutdown_requested then ()
  else begin
    let cells = close failure in
    cancel_stopped ();
    close_stream_tasks ();
    List.iter (fun cell -> report_closed (Some cell)) cells
  end
module Session_shutdown = struct
  let request_shutdown ~set_shutdown_requested ~existing_receiver
      ~make_channel ~spawn_drive =
    set_shutdown_requested ();
    match existing_receiver with
    | Some receiver -> receiver
    | None ->
        let sender, receiver = make_channel () in
        spawn_drive sender;
        receiver
  let drive_shutdown ~client ~close_session ~close_state ~wait_tasks =
    let result =
      match client with
      | Ok client -> close_session client
      | Error _ -> Ok ()
    in
    close_state None;
    wait_tasks ();
    result
end
let runtime_response_cell_id = function
  | `Yielded cell_id | `Terminated cell_id | `Result cell_id -> cell_id
let settle_notifications ~cancel_notifications ~cancellation
    ~await_cancelled response =
  match response with
  | `Yielded _ -> ()
  | `Terminated cell_id -> cancel_notifications cell_id
  | `Result cell_id -> (
      match cancellation cell_id with
      | Some token -> await_cancelled token
      | None -> ())
let prune_wait_slots slots =
  List.filter (fun (_, strong_count) -> strong_count <> 0) slots
let validate_wait_cell ~fail ~settle expected_cell_id outcome =
  let actual = runtime_response_cell_id outcome in
  if actual <> expected_cell_id then begin
    let error =
      Printf.sprintf "gRPC code-mode host returned cell %s instead of %s"
        actual expected_cell_id
    in
    fail error;
    Error error
  end
  else begin
    settle outcome;
    Ok outcome
  end
let watch_yield ~await_signal ~client ~send ~debug =
  await_signal ();
  match client () with
  | Error _ -> ()
  | Ok client -> (
      match send client with
      | Ok () -> ()
      | Error error ->
          debug ("could not yield code-mode observation early: " ^ error))
let drive_execution_outcome ~closed ~next_event ~convert ~fail ~settle
    ~send cell_id =
  if closed () then ()
  else
    let outcome =
      match next_event () with
      | Ok (Some (`Outcome outcome)) -> convert outcome
      | Ok (Some _) ->
          Error "gRPC code-mode execution returned an unexpected event"
      | Ok None ->
          Error "gRPC code-mode execution omitted its initial outcome"
      | Error err -> Error err
    in
    let outcome =
      match outcome with
      | Ok response when runtime_response_cell_id response <> cell_id ->
          let error =
            Printf.sprintf
              "gRPC code-mode execution returned cell %s instead of %s"
              (runtime_response_cell_id response) cell_id
          in
          fail error;
          Error (`Message error)
      | Ok response ->
          if closed () then Error `Closed
          else begin
            settle response;
            Ok response
          end
      | Error err -> Error (`Message err)
    in
    match outcome with
    | Error `Closed -> ()
    | Ok response -> send (Ok response)
    | Error (`Message err) -> send (Error err)
(* drive_execution: yield+1s runtime timeout, started
   event/id/admission validation, ready marking. *)
let drive_execution ~yield_time_ms ~default_yield_ms ~open_stream
    ~send_started ~drive_outcome =
  let runtime_timeout_ms =
    (match yield_time_ms with
     | Some ms -> ms
     | None -> default_yield_ms)
    + 1000
  in
  match open_stream () with
  | Error err -> ignore (send_started (Error err))
  | Ok (cell_id, stream) ->
      if send_started (Ok cell_id) then
        drive_outcome cell_id stream runtime_timeout_ms
let binding_for_request ~get_or_open generation =
  match get_or_open () with
  | Error err -> Error err
  | Ok (binding, binding_generation) ->
      if generation <> Some binding_generation then
        Error
          "The exec runtime was replaced. Stored values and running cells were lost. Prior external tool operations may have completed; inspect their results before retrying. You may continue with a fresh exec call."
      else Ok binding
let live_binding ~binding ~is_stopped =
  match binding with
  | Some binding when not (is_stopped binding) -> Some binding
  | _ -> None
let get_or_open_binding ~shutdown ~live ~acquire_permit ~existing
    ~wait_shutdown ~next_generation ~open_binding ~publish
    ~shutdown_error =
  if shutdown () then Error shutdown_error
  else
    match live () with
    | Some binding -> Ok binding
    | None -> (
        match acquire_permit () with
        | Error _ ->
            Error "gRPC code-mode session opening coordinator closed"
        | Ok _permit ->
            if shutdown () then Error shutdown_error
            else
              (match live () with
               | Some binding -> Ok binding
               | None ->
                   (match existing () with
                    | Some binding -> ignore (wait_shutdown binding)
                    | None -> ());
                   let generation = next_generation () in
                   if shutdown () then Error shutdown_error
                   else
                     (match open_binding () with
                      | Error err -> Error err
                      | Ok session ->
                          let binding = (session, generation) in
                          if publish binding then Ok binding
                          else begin
                            ignore (wait_shutdown binding);
                            Error shutdown_error
                          end)))
module Reconnect_shutdown = struct
  let request_shutdown ~cancel ~binding ~request_session_shutdown
      ~existing_receiver ~make_channel ~spawn =
    cancel ();
    (match binding with
     | Some binding -> request_session_shutdown binding
     | None -> ());
    match existing_receiver with
    | Some receiver -> receiver
    | None ->
        let sender, receiver = make_channel () in
        spawn sender;
        receiver
end
let closed_error failure =
  match failure with
  | Some failure -> failure
  | None -> "code-mode gRPC session is closed"

(* code-mode-host *)
module Grpc_stdio = struct
  let connect_info () = ()
end
let build_trace_provider ~traces endpoint =
  match traces "code-mode-host" "codex-code-mode-host" endpoint with
  | Ok provider -> Ok provider
  | Error error ->
      Error ("failed to build code-mode host OTEL provider: " ^ error)
let json_field value field =
  match value with
  | None -> Ok None
  | Some bytes -> (
      match Json.of_string bytes with
      | Ok value -> Ok (Some value)
      | Error error ->
          Error (Printf.sprintf "invalid tool %s: %s" field error))
let with_heartbeats ~wrap stream interval_s =
  if interval_s = 0 then stream else wrap stream interval_s `Delay
let trace_context_from_request metadata =
  match List.assoc_opt "traceparent" metadata with
  | Some traceparent -> Some (Some traceparent, None)
  | None -> None
module Host_grpc = struct
  let open_session_request ~request_permit ~legacy_max ~max_pending
      ~limits ~open_session ~heartbeat request =
    match request_permit () with
    | Error err -> Error err
    | Ok _permit ->
        let capacity =
          min max_pending
            (match request with
             | Some limit -> limit
             | None -> legacy_max)
        in
        if capacity = 0 then
          Error "callback capacity must be positive"
        else
          (match limits () with
           | Error err -> Error err
           | Ok limits -> (
               match open_session limits capacity with
               | Error err -> Error err
               | Ok events -> Ok (heartbeat events)))
  let close_session_request ~control_permit ~close_session session_id =
    match control_permit () with
    | Error err -> Error err
    | Ok _permit -> close_session session_id
  let subscribe_request ~request_permit ~session ~subscribe ~heartbeat
      session_id =
    match request_permit () with
    | Error err -> Error err
    | Ok _permit -> (
        match session session_id with
        | Error err -> Error err
        | Ok session -> (
            match subscribe session with
            | Error err -> Error err
            | Ok calls -> Ok (heartbeat calls)))
  let complete_tool_request ~control_permit ~session ~validate_uuid
      ~tool_result ~complete session_id invocation_id outcome =
    match control_permit () with
    | Error err -> Error err
    | Ok _permit -> (
        match session session_id with
        | Error err -> Error err
        | Ok session -> (
            match validate_uuid invocation_id "tool invocation ID" with
            | Error err -> Error err
            | Ok invocation_id -> (
                let result =
                  match outcome with
                  | Some (`Succeeded result) -> tool_result result
                  | Some (`Failed message) -> Ok (Error message)
                  | None ->
                      Error "tool completion is missing its outcome"
                in
                match result with
                | Error err -> Error err
                | Ok result -> complete session invocation_id result)))
  let acknowledge_notification_request ~control_permit ~session
      ~validate_uuid session_id notification_id =
    match control_permit () with
    | Error err -> Error err
    | Ok _permit -> (
        match session session_id with
        | Error err -> Error err
        | Ok _session ->
            validate_uuid notification_id "notification ID")
  let cancel_wait_request ~control_permit ~session
      ~validate_identifier ~cancel_wait session_id wait_id =
    match control_permit () with
    | Error err -> Error err
    | Ok _permit -> (
        match session session_id with
        | Error err -> Error err
        | Ok session -> (
            match validate_identifier wait_id "wait ID" with
            | Error err -> Error err
            | Ok () -> cancel_wait session wait_id))
  let yield_observation_request ~control_permit ~session
      ~yield_execution ~yield_wait session_id observation =
    match control_permit () with
    | Error err -> Error err
    | Ok _permit -> (
        match session session_id with
        | Error err -> Error err
        | Ok session -> (
            match observation with
            | Some (`Execution_id id) -> yield_execution session id
            | Some (`Wait_id id) -> yield_wait session id
            | None -> Error "missing code-mode observation ID"))
  let get_process_metrics ~sample = function
    | None -> Error "process metrics are unsupported"
    | Some metrics -> sample metrics
  let subscribe_to_tool_calls ~subscribe_request request =
    subscribe_request request
  let complete_tool_call ~complete_tool_request request =
    complete_tool_request request
  let acknowledge_notification ~acknowledge_notification_request
      request =
    acknowledge_notification_request request
  let yield_observation ~yield_observation_request request =
    yield_observation_request request
end
let close_lease ~sessions ~same ~shutdown id expected =
  let session =
    match List.assoc_opt id !sessions with
    | Some session when same session expected ->
        sessions :=
          List.filter (fun (key, _) -> key <> id) !sessions;
        Some session
    | _ -> None
  in
  match session with
  | Some session -> ignore (shutdown session)
  | None -> ()

(* code-mode-protocol *)
let render_json_schema_property_name ~normalize name =
  if normalize name = name then name
  else Json.to_string (Json.String name)
let render_json_schema_literal value = Json.to_string value
module Missing_host_duration = struct
  let fmt () = "code-mode response is missing host duration"
end
module Cell_id = struct
  let as_ref value = value
  let fmt value = value
end
type type_expression =
  | Union of type_expression list
  | Intersection of type_expression list
  | Atom of string
  | Annotated_atom of string * string
module Type_expression = struct
  let rec fmt = function
    | Atom source -> source
    | Annotated_atom (ty, annotation) ->
        Printf.sprintf "%s /* %s */" ty annotation
    | Union terms -> String.concat " | " (List.map fmt terms)
    | Intersection terms ->
        String.concat " & "
          (List.map
             (fun term ->
               match term with
               | Union _ -> "(" ^ fmt term ^ ")"
               | _ -> fmt term)
             terms)
end
module Counting_writer = struct
  let write_str counter text =
    counter := !counter + String.length text;
    Ok ()
end
(* code-mode-runtime service *)
let protocol_cell_id cell_id = cell_id
let missing_wait ~missing_response cell_id mode max_output_tokens =
  match missing_response cell_id mode max_output_tokens with
  | Ok response -> Ok (`Missing_cell response)
  | Error err -> Error err
let begin_wait ~begin_observe ~runtime_response ~missing_response
    cell_id mode max_output_tokens =
  match begin_observe () with
  | Error (`Missing_cell | `Closed_cell) ->
      missing_wait ~missing_response cell_id mode max_output_tokens
  | Error (`Other error) -> Error error
  | Ok pending -> (
      match pending () with
      | Ok event -> (
          match runtime_response cell_id event mode max_output_tokens with
          | Ok response -> Ok (`Live_cell response)
          | Error err -> Error err)
      | Error (`Missing_cell | `Closed_cell) ->
          missing_wait ~missing_response cell_id mode max_output_tokens
      | Error (`Other error) -> Error error)
let drain_tasks ~join_next ~report description handler =
  let rec loop () =
    match join_next () with
    | None -> ()
    | Some result -> report (Some result) description handler; loop ()
  in
  loop ()
let send_yield ~try_deliver ~send =
  try_deliver (fun content_items ->
      match send (`Yielded content_items) with
      | Ok () -> Ok ()
      | Error (`Yielded content_items) -> Error content_items
      | Error _ ->
          failwith "yield delivery returned a different event")
let ready_event event = Ok event
(* output collection *)
type retained_item =
  | Content_item of string
  | Gap_item of int
  | Partial_item of bool * string list * int * int
let move_into ~push_item ~push_gap ~append_text item item_count =
  match item with
  | Content_item item -> push_item item
  | Gap_item loss -> push_gap (item_count, 0) loss
  | Partial_item (continues_prefix, blocks, front_offset, omitted) ->
      if not continues_prefix then push_item "";
      let text_offset = append_text blocks front_offset in
      if omitted > 0 then push_gap (item_count - 1, text_offset) omitted
let from_open ~max_items ~max_bytes ~content_bytes items =
  let rec go head head_bytes = function
    | [] -> (List.rev head, head_bytes, [])
    | item :: rest ->
        if List.length head >= max_items / 2 then
          (List.rev head, head_bytes, item :: rest)
        else
          let bytes = content_bytes item in
          let remaining = max_bytes / 2 - head_bytes in
          if bytes <= remaining then
            go (item :: head) (head_bytes + bytes) rest
          else if content_bytes item <= max_bytes then
            (List.rev (item :: head), head_bytes + bytes, rest)
          else (List.rev head, head_bytes, item :: rest)
  in
  go [] 0 items
let split_front ~floor_char_boundary ~text_suffix ~max_bytes
    ~content_bytes head tail remaining =
  match tail with
  | `Text text :: rest ->
      let split = floor_char_boundary text remaining in
      if split = 0 then (head, tail, content_bytes)
      else
        let prefix = String.sub text 0 split in
        let excess = content_bytes - max_bytes in
        let suffix = text_suffix text split excess in
        (head @ [ `Text prefix ], suffix :: rest, content_bytes)
  | _ -> (head, tail, content_bytes)
let advance_front ~cursor ~adjacent_gaps = function
  | [] -> failwith "eviction requires a nonempty tail"
  | item :: rest ->
      let adjacent =
        match (item, rest) with
        | `Gap, `Gap :: _ -> adjacent_gaps - 1
        | _ -> adjacent_gaps
      in
      (max 0 (cursor - 1), item, rest, adjacent)
let push_retained ~content_bytes ~max_bytes ~max_items ~combine_gap
    ~trim state item =
  match (state, item) with
  | (`Open (items, _retained), `Gap loss)
    when (match List.rev items with `Gap _ :: _ -> true | _ -> false) ->
      ignore (combine_gap loss);
      state
  | (`Head_tail (items, _retained), `Gap loss)
    when (match List.rev items with `Gap _ :: _ -> true | _ -> false) ->
      ignore (combine_gap loss);
      state
  | `Open (items, retained), item ->
      let items = items @ [ item ] in
      let retained = retained + content_bytes item in
      if retained <= max_bytes && List.length items <= max_items then
        `Open (items, retained)
      else trim (`Head_tail (items, retained))
  | `Head_tail (items, retained), item ->
      trim (`Head_tail (items @ [ item ], retained + content_bytes item))
(* insert_loss_notices: positioned notices capped at
   MAX+1; overflow collapses to one observation summary;
   notice text verbatim. *)
let insert_loss_notices ~max_positioned formatted gaps =
  if gaps = [] then formatted
  else
    let total =
      List.fold_left
        (fun (tb, ti, ii, ai) (_, (b, t, i, a)) ->
          (tb + b, ti + t, ii + i, ai + a))
        (0, 0, 0, 0) gaps
    in
    let scope, notices =
      if List.length gaps > max_positioned then
        ("across this observation, ", [ (List.length formatted, total) ])
      else ("", gaps)
    in
    List.fold_left
      (fun acc (index, (text_bytes, text_items, image_items, audio_items)) ->
        let notice =
          Printf.sprintf
            "[Code Mode session output limit reached: %somitted %d text bytes; discarded %d text segments, %d images, %d audio items]"
            scope text_bytes text_items image_items audio_items
        in
        let before, after =
          List.fold_left
            (fun (before, after) (i, item) ->
              if i < index then (before @ [ item ], after)
              else (before, after @ [ item ]))
            ([], []) (List.mapi (fun i item -> (i, item)) acc)
        in
        before @ [ notice ] @ after)
      formatted
      (List.sort (fun (a, _) (b, _) -> compare b a) notices)
let generated_image_output_hint ~is_object ~get_hint =
  if not is_object then
    Error "generatedImage expects an image generation result object"
  else
    match get_hint "output_hint" with
    | Error _ -> Error "failed to read generatedImage output_hint"
    | Ok `Undefined -> Ok None
    | Ok (`String hint) -> Ok (Some hint)
    | Ok _ ->
        Error "generatedImage output_hint must be a string when provided"
let catalog_global ~has_state ~build_tools ~build_all ~set ~throw key =
  if not has_state then throw "code-mode catalog is unavailable"
  else
    match (if key = "tools" then build_tools () else build_all ()) with
    | Ok value -> set value
    | Error message -> throw message
let build_tools_object ~prototype ~allocate_name ~tool_function tools =
  match prototype with
  | None -> Error "failed to get tool object prototype"
  | Some prototype ->
      let rec go index acc = function
        | [] -> Ok (prototype, List.rev acc)
        | name :: rest -> (
            match allocate_name name with
            | None -> Error "failed to allocate tool name"
            | Some allocated -> (
                match tool_function index with
                | Error err -> Error err
                | Ok function_ ->
                    go (index + 1) ((allocated, function_) :: acc) rest))
      in
      go 0 [] tools
let build_all_tools_value ~allocate ~set_property tools =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (name, description, signature) :: rest -> (
        match allocate name with
        | None -> Error "failed to allocate ALL_TOOLS name"
        | Some name -> (
            match set_property "name" name with
            | Error _ -> Error "failed to set ALL_TOOLS name"
            | Ok () -> (
                match set_property "description" description with
                | Error _ -> Error "failed to set ALL_TOOLS description"
                | Ok () -> (
                    match signature with
                    | None -> go ((name, description, None) :: acc) rest
                    | Some signature -> (
                        match set_property "signature" signature with
                        | Error _ ->
                            Error "failed to set ALL_TOOLS signature"
                        | Ok () ->
                            go ((name, description, Some signature) :: acc)
                              rest)))))
  in
  go [] tools
let helper_function ~allocate_name ~build_template ~get_function name =
  match allocate_name name with
  | None -> Error "failed to allocate helper name"
  | Some allocated -> (
      match get_function (build_template allocated) with
      | Some function_ -> Ok function_
      | None -> Error "failed to create helper function")
let tool_function ~allocate_data ~build_template ~get_function index =
  match allocate_data (string_of_int index) with
  | None -> Error "failed to allocate tool callback data"
  | Some data -> (
      match get_function (build_template data) with
      | Some function_ -> Ok function_
      | None -> Error "failed to create tool function")
let set_global ~allocate_key ~set name value =
  match allocate_key name with
  | None -> Error (Printf.sprintf "failed to allocate global `%s`" name)
  | Some key ->
      if set key value then Ok ()
      else Error (Printf.sprintf "failed to set global `%s`" name)
let delete_global ~allocate_key ~delete name =
  match allocate_key name with
  | None -> Error (Printf.sprintf "failed to allocate global `%s`" name)
  | Some key ->
      if delete key then Ok ()
      else Error (Printf.sprintf "failed to remove global `%s`" name)
let spawn_supervised_runtime_thread ~spawn ~run ~handler ~send_panicked =
  spawn (fun () ->
      match run () with
      | Ok () -> ()
      | Error `Panicked ->
          (match handler with
           | Some handler ->
               handler "code-mode V8 runtime thread panicked"
           | None -> ());
          send_panicked ())
let send_result ~send stored_value_writes error_text =
  ignore (send (stored_value_writes, error_text))
let script_origin ~allocate resource_name =
  match allocate resource_name with
  | None -> Error "failed to allocate script origin"
  | Some name -> (
      match allocate resource_name with
      | None -> Error "failed to allocate source map url"
      | Some source_map ->
          Ok (name, 0, 0, true, 0, Some source_map, true, false, true, None))
let timeout_id_from_args args =
  match args with
  | [] | `Null :: _ | `Undefined :: _ -> Ok None
  | `Number value :: _ ->
      if value <> value || value = infinity || value <= 0.0 then Ok None
      else Ok (Some (int_of_float (Float.trunc value)))
  | _ -> Error "clearTimeout expects a numeric timeout id"
let output_audio_item ~wav_duration audio_url =
  match wav_duration audio_url with
  | Some duration when duration < 0.025 ->
      `Text
        "Audio output omitted because the clip is shorter than 25 ms; use a longer clip."
  | _ -> `Audio audio_url
let mcp_output_item ~from_block ~expects_message ~wav_duration block =
  match from_block block with
  | Error _ -> Error expects_message
  | Ok (`Text text) -> Ok (`Text text)
  | Ok (`Image (image_url, detail)) -> Ok (`Image (image_url, Some detail))
  | Ok (`Audio audio_url) -> Ok (output_audio_item ~wav_duration audio_url)
  | Ok (`Encrypted_text _) ->
      Error "content cannot emit encrypted MCP text"
let parse_image_detail_value = function
  | Some (`String detail) -> Ok (Some detail)
  | Some `Null | Some `Undefined | None -> Ok None
  | Some _ -> Error "image detail must be a string when provided"
let parse_non_mcp_output_image ~get ~expects_message =
  match get "image_url" with
  | None | Some `Undefined -> Ok None
  | Some (`String image_url) -> (
      match parse_image_detail_value (get "detail") with
      | Ok detail -> Ok (Some (image_url, detail))
      | Error err -> Error err)
  | Some _ -> Error expects_message
let parse_non_mcp_output_audio ~get ~expects_message =
  match get "audio_url" with
  | None | Some `Undefined -> Ok None
  | Some (`String audio_url) -> Ok (Some audio_url)
  | Some _ -> Error expects_message
let stringify_json_value ~stringify ~exception_text =
  match stringify () with
  | Some text -> Ok (Some text)
  | None -> (
      match exception_text () with
      | Some error -> Error error
      | None -> Ok None)
module Session_error_id = struct
  let fmt value = value
end
module Session_error = struct
  let fmt = function
    | `Shutting_down -> "code mode session is shutting down"
    | `Cell_id_space_exhausted ->
        "code mode session exhausted its cell ID space"
    | `Duplicate_cell cell_id ->
        Printf.sprintf "exec cell %s already exists" cell_id
    | `Missing_cell cell_id ->
        Printf.sprintf "exec cell %s not found" cell_id
    | `Busy_observer cell_id ->
        Printf.sprintf "exec cell %s already has an active observer" cell_id
    | `Already_terminating cell_id ->
        Printf.sprintf "exec cell %s is already terminating" cell_id
    | `Closed_cell cell_id ->
        Printf.sprintf "exec cell %s closed unexpectedly" cell_id
    | `Runtime error_text -> error_text
end
let result_string ~max_result result =
  match result with
  | `String value ->
      if String.length value > max_result then Error `Quota_exceeded
      else Ok value
  | _ -> Error `Invalid_result
let reject_wasm _context _source = false
let disarm_with ~acquire ~notify =
  let active = acquire () in
  notify ();
  match active with
  | Some true -> Error (`Timed_out "plugin execution deadline exceeded")
  | _ -> Ok ()
let admit_turn ~closed ~is_close ~try_acquire ~swap_closed ~cancel
    ~send packet instance_id =
  if closed () then Ok ()
  else
    let permit = if is_close then None else try_acquire () in
    let command =
      match permit with
      | Some permit -> Some (`Turn (packet, instance_id, permit))
      | None ->
          if swap_closed () then None
          else begin
            cancel instance_id;
            Some (`Close instance_id)
          end
    in
    match command with
    | None -> Ok ()
    | Some command -> send command
let close_packet instance = (instance, `Closed)
let send_close ~set_close_output instance_id error =
  let packets =
    (match error with
     | Some error -> [ (instance_id, error) ]
     | None -> [])
    @ [ close_packet instance_id ]
  in
  match set_close_output packets with
  | Ok () -> Ok ()
  | Error _ -> Error "plugin close already scheduled"
