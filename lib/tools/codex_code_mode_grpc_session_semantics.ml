(* Completeness deepening round 7 (2026-12-24, tools line):
   semantic 1:1 bodies for the last registry-only misc/core
   occurrences: code-mode grpc_session 21 (callbacks 2,
   conversion 1, deadline session_request 1, generation 3,
   mod require_open/report_closed_cell 2, state 12),
   code-mode-runtime callbacks 15 (cell_actor spawn_notification
   1, runtime callbacks 11, ui transport 3), unified_exec
   process terminate_confirmed / fail_and_terminate 2,
   core/tools parallel create_diff_consumer 1 (upstream codex
   52baeae).  Root-owned async/host effects (gRPC streams, V8
   values, delegate futures, process handles) are parameters;
   decision sequence and error wording are upstream-verbatim.
   ococ overlap: registered only, no replacement. *)

module Json = Codex_json
module S = Codex_mcp_config_server_semantics

let max_recent_callback_ids = 4_096
let max_pending_delegate_calls = 4_096
let max_identifier_bytes = 256
let max_tool_call_id_bytes = 16 * 1024
let shutdown_error = "code mode session is shutting down"
let transport_timeout_secs = 60.0
let max_error_bytes = 512

(* CancellationToken view: child tokens observe the parent. *)
type cancellation = { cancelled : bool ref; parent : cancellation option }

let new_cancellation () = { cancelled = ref false; parent = None }

let child_token token = { cancelled = ref false; parent = Some token }

let cancel token = token.cancelled := true

let rec is_cancelled token =
  !(token.cancelled)
  || (match token.parent with Some parent -> is_cancelled parent | None -> false)

(* validate_identifier_with_limit (grpc_session/mod.rs) *)
let validate_identifier_with_limit value field maximum =
  if value = "" then
    Error (Printf.sprintf "gRPC code-mode host returned an empty %s" field)
  else if String.length value > maximum then
    Error
      (Printf.sprintf "gRPC code-mode host returned %s exceeding %d bytes"
         field maximum)
  else Ok ()

let validate_identifier value field =
  validate_identifier_with_limit value field max_identifier_bytes

(* Uuid::parse_str: hyphenated, simple, braced and urn forms,
   normalized to lowercase hyphenated for identity. *)
let parse_uuid value =
  let strip_prefix prefix s =
    if S.starts_with s prefix then
      Some (String.sub s (String.length prefix) (String.length s - String.length prefix))
    else None
  in
  let candidate =
    match strip_prefix "urn:uuid:" (String.lowercase_ascii value) with
    | Some rest -> rest
    | None -> value
  in
  let candidate =
    if
      String.length candidate = 38
      && candidate.[0] = '{'
      && candidate.[37] = '}'
    then String.sub candidate 1 36
    else candidate
  in
  let is_hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
  in
  let hex_only s =
    let rec go i = i >= String.length s || (is_hex s.[i] && go (i + 1)) in
    go 0
  in
  if String.length candidate = 32 && hex_only candidate then
    let lower = String.lowercase_ascii candidate in
    Some
      (Printf.sprintf "%s-%s-%s-%s-%s" (String.sub lower 0 8)
         (String.sub lower 8 4) (String.sub lower 12 4)
         (String.sub lower 16 4) (String.sub lower 20 12))
  else if
    String.length candidate = 36
    && candidate.[8] = '-'
    && candidate.[13] = '-'
    && candidate.[18] = '-'
    && candidate.[23] = '-'
    && hex_only
         (String.concat ""
            [
              String.sub candidate 0 8;
              String.sub candidate 9 4;
              String.sub candidate 14 4;
              String.sub candidate 19 4;
              String.sub candidate 24 12;
            ])
  then Some (String.lowercase_ascii candidate)
  else None

(* ============ grpc_session/state.rs ============ *)

type tool_name = { name : string; namespace : string option }

let with_default_namespace tool =
  match tool.namespace with
  | None | Some "" -> { tool with namespace = Some "functions" }
  | Some _ -> tool

let display_tool_name tool =
  match tool.namespace with
  | Some namespace when namespace <> "" && namespace <> "functions" ->
      namespace ^ tool.name
  | _ -> tool.name

type execution_record = {
  trace : string option;
  delegate_id : int;
  mutable cell_id : string option;
  tool_call_id : string;
  enabled_tools : (tool_name * int) list;
  mutable started : bool;
  mutable ready : bool;
  mutable closed : bool;
  mutable notifications : int;
  cancellation : cancellation;
}

type active_callback = {
  callback_execution_id : string;
  callback_cancellation : cancellation;
}

type recent_ids = { mutable values : string list; mutable order : string list }

let empty_recent_ids () = { values = []; order = [] }

let recent_remember recent value =
  if not (List.mem value recent.values) then begin
    recent.values <- value :: recent.values;
    recent.order <- recent.order @ [ value ];
    while List.length recent.order > max_recent_callback_ids do
      match recent.order with
      | expired :: rest ->
          recent.order <- rest;
          recent.values <- List.filter (fun v -> v <> expired) recent.values
      | [] -> ()
    done
  end

let recent_remove recent value =
  let present = List.mem value recent.values in
  recent.values <- List.filter (fun v -> v <> value) recent.values;
  present

let recent_contains recent value = List.mem value recent.values

type session_state = {
  mutable client_id : int option;
  mutable executions : (string * execution_record) list;
  mutable invocations : (string * active_callback) list;
  mutable notifications : int;
  seen_invocations : recent_ids;
  cancelled_invocations : recent_ids;
  mutable failure : string option;
  mutable closed : bool;
}

let empty_session_state () =
  {
    client_id = None;
    executions = [];
    invocations = [];
    notifications = 0;
    seen_invocations = empty_recent_ids ();
    cancelled_invocations = empty_recent_ids ();
    failure = None;
    closed = false;
  }

type callback_admission =
  | Admission_active of cancellation * int * string option
  | Admission_cancelled
  | Admission_closed
  | Admission_rejected of string

type closed_cell = string * int

let state_closed_error state =
  match state.failure with
  | Some failure -> failure
  | None -> "code-mode gRPC session is closed"

(* SessionState::require_open *)
let state_require_open state =
  if state.closed then Error (state_closed_error state) else Ok ()

let accept_cell execution cell_id =
  match validate_identifier cell_id "cell ID" with
  | Error _ as error -> error
  | Ok () -> (
      match execution.cell_id with
      | Some current ->
          if current <> cell_id then
            Error
              (Printf.sprintf
                 "code-mode execution changed cell ID from %s to %s" current
                 cell_id)
          else Ok ()
      | None ->
          execution.cell_id <- Some cell_id;
          Ok ())

let check_cell_ownership state execution_id cell_id =
  if
    List.mem_assoc execution_id state.executions
    && List.exists
         (fun (id, execution) ->
           id <> execution_id && execution.cell_id = Some cell_id)
         state.executions
  then Error (Printf.sprintf "code-mode host reused active cell ID %s" cell_id)
  else Ok ()

let revoke_execution_callbacks state execution_id =
  state.invocations <-
    List.filter
      (fun (_, callback) ->
        if callback.callback_execution_id <> execution_id then true
        else begin
          cancel callback.callback_cancellation;
          false
        end)
      state.invocations

(* SessionState::remove_execution *)
let remove_execution state execution_id =
  match List.assoc_opt execution_id state.executions with
  | None -> None
  | Some execution ->
      state.executions <- List.remove_assoc execution_id state.executions;
      state.notifications <- state.notifications - execution.notifications;
      cancel execution.cancellation;
      revoke_execution_callbacks state execution_id;
      Option.map (fun cell_id -> (cell_id, execution.delegate_id)) execution.cell_id

let close_execution_if_ready state execution_id =
  match List.assoc_opt execution_id state.executions with
  | Some execution
    when execution.started && execution.ready && execution.closed
         && execution.notifications = 0 ->
      remove_execution state execution_id
  | _ -> None

type execute_request_view = {
  execution_id : string;
  request_tool_call_id : string;
  enabled_tools : (tool_name option * int) list;
}

(* SessionState::begin_execution *)
let begin_execution ~current_trace state request delegate_id =
  match state_require_open state with
  | Error _ as error -> error
  | Ok () ->
      if
        request.execution_id = ""
        || List.mem_assoc request.execution_id state.executions
      then Error "code-mode execution ID was empty or reused"
      else
        (match
           validate_identifier_with_limit request.request_tool_call_id
             "tool call ID" max_tool_call_id_bytes
         with
         | Error _ as error -> error
         | Ok () -> (
             let enabled =
               List.fold_left
                 (fun acc (name, kind) ->
                   match (acc, name) with
                   | Error _ as error, _ -> error
                   | Ok _, None ->
                       Error "code-mode enabled tool omitted its tool name"
                   | Ok tools, Some name ->
                       Ok ((with_default_namespace name, kind) :: tools))
                 (Ok []) request.enabled_tools
             in
             match enabled with
             | Error _ as error -> error
             | Ok enabled_tools ->
                 state.executions <-
                   ( request.execution_id,
                     {
                       trace = current_trace ();
                       delegate_id;
                       cell_id = None;
                       tool_call_id = request.request_tool_call_id;
                       enabled_tools;
                       started = false;
                       ready = false;
                       closed = false;
                       notifications = 0;
                       cancellation = new_cancellation ();
                     } )
                   :: state.executions;
                 Ok ()))

(* SessionState::admit_execution *)
let admit_execution state execution_id cell_id =
  match state_require_open state with
  | Error _ as error -> error
  | Ok () -> (
      match check_cell_ownership state execution_id cell_id with
      | Error _ as error -> error
      | Ok () -> (
          match List.assoc_opt execution_id state.executions with
          | None ->
              Error (Printf.sprintf "unknown code-mode execution %s" execution_id)
          | Some execution ->
              if execution.started then
                Error
                  (Printf.sprintf "code-mode execution %s started twice"
                     execution_id)
              else
                (match accept_cell execution cell_id with
                 | Error _ as error -> error
                 | Ok () ->
                     execution.started <- true;
                     Ok ())))

(* SessionState::mark_execution_ready *)
let mark_execution_ready state execution_id =
  match state_require_open state with
  | Error _ as error -> error
  | Ok () -> (
      match List.assoc_opt execution_id state.executions with
      | None ->
          Error (Printf.sprintf "unknown code-mode execution %s" execution_id)
      | Some execution ->
          if (not execution.started) || execution.ready then
            Error
              (Printf.sprintf
                 "code-mode execution %s was not ready to be claimed"
                 execution_id)
          else begin
            execution.ready <- true;
            Ok (close_execution_if_ready state execution_id)
          end)

type tool_call_view = {
  invocation_id : string;
  call_execution_id : string;
  call_cell_id : string;
  call_tool_name : tool_name option;
  call_tool_kind : int;
}

(* SessionState::admit_invocation *)
let admit_invocation state call =
  match state_require_open state with
  | Error _ as error -> error
  | Ok () -> (
      match parse_uuid call.invocation_id with
      | None -> Error "code-mode tool invocation ID must be a UUID"
      | Some invocation_uuid ->
          if
            List.mem_assoc call.invocation_id state.invocations
            || recent_contains state.seen_invocations invocation_uuid
          then Error "code-mode tool invocation ID was reused"
          else
            (match
               check_cell_ownership state call.call_execution_id call.call_cell_id
             with
             | Error _ as error -> error
             | Ok () -> (
                 match List.assoc_opt call.call_execution_id state.executions with
                 | None ->
                     recent_remember state.seen_invocations invocation_uuid;
                     ignore
                       (recent_remove state.cancelled_invocations
                          invocation_uuid);
                     Ok Admission_closed
                 | Some execution -> (
                     match accept_cell execution call.call_cell_id with
                     | Error _ as error -> error
                     | Ok () ->
                         let execution_closed = execution.closed in
                         recent_remember state.seen_invocations invocation_uuid;
                         let invocation_cancelled =
                           recent_remove state.cancelled_invocations
                             invocation_uuid
                         in
                         if execution_closed then Ok Admission_closed
                         else if invocation_cancelled then
                           Ok Admission_cancelled
                         else
                           (match call.call_tool_name with
                            | None ->
                                Ok
                                  (Admission_rejected
                                     "code-mode tool invocation omitted its \
                                      tool name")
                            | Some name ->
                                let tool_name = with_default_namespace name in
                                if
                                  List.assoc_opt tool_name
                                    execution.enabled_tools
                                  <> Some call.call_tool_kind
                                then
                                  Ok
                                    (Admission_rejected
                                       (Printf.sprintf
                                          "code-mode tool %s is not enabled \
                                           for this execution"
                                          (display_tool_name tool_name)))
                                else if
                                  List.length state.invocations
                                  + state.notifications
                                  >= max_pending_delegate_calls
                                then
                                  Ok
                                    (Admission_rejected
                                       "code-mode host exceeded its pending \
                                        delegate callback limit")
                                else begin
                                  let cancellation = new_cancellation () in
                                  state.invocations <-
                                    ( call.invocation_id,
                                      {
                                        callback_execution_id =
                                          call.call_execution_id;
                                        callback_cancellation = cancellation;
                                      } )
                                    :: state.invocations;
                                  Ok
                                    (Admission_active
                                       ( cancellation,
                                         execution.delegate_id,
                                         execution.trace ))
                                end)))))

type notification_view = {
  notification_id : string;
  notification_execution_id : string;
  notification_cell_id : string;
  notification_call_id : string;
}

(* SessionState::admit_notification *)
let admit_notification state notification =
  match state_require_open state with
  | Error _ as error -> error
  | Ok () -> (
      match parse_uuid notification.notification_id with
      | None -> Error "code-mode notification ID must be a UUID"
      | Some _ -> (
          match
            validate_identifier_with_limit notification.notification_call_id
              "notification call ID" max_tool_call_id_bytes
          with
          | Error _ as error -> error
          | Ok () -> (
              match
                check_cell_ownership state notification.notification_execution_id
                  notification.notification_cell_id
              with
              | Error _ as error -> error
              | Ok () -> (
                  match
                    List.assoc_opt notification.notification_execution_id
                      state.executions
                  with
                  | None -> Ok Admission_closed
                  | Some execution -> (
                      match accept_cell execution notification.notification_cell_id with
                      | Error _ as error -> error
                      | Ok () ->
                          if
                            notification.notification_call_id
                            <> execution.tool_call_id
                          then
                            Error
                              "code-mode notification call ID does not match \
                               its execution"
                          else if execution.closed then Ok Admission_closed
                          else if
                            List.length state.invocations + state.notifications
                            >= max_pending_delegate_calls
                          then
                            Ok
                              (Admission_rejected
                                 "code-mode host exceeded its pending delegate \
                                  callback limit")
                          else begin
                            execution.notifications <-
                              execution.notifications + 1;
                            state.notifications <- state.notifications + 1;
                            Ok
                              (Admission_active
                                 ( child_token execution.cancellation,
                                   execution.delegate_id,
                                   execution.trace ))
                          end)))))

(* SessionState::finish_notification *)
let finish_notification state execution_id =
  match List.assoc_opt execution_id state.executions with
  | None -> None
  | Some execution ->
      if execution.notifications = 0 then None
      else begin
        execution.notifications <- execution.notifications - 1;
        state.notifications <- state.notifications - 1;
        close_execution_if_ready state execution_id
      end

(* SessionState::notification_cancellation *)
let notification_cancellation state cell_id =
  match
    List.find_opt
      (fun (_, execution) -> execution.cell_id = Some cell_id)
      state.executions
  with
  | Some (_, execution) -> Some execution.cancellation
  | None -> None

(* SessionState::cancel_notifications *)
let cancel_notifications state cell_id =
  match notification_cancellation state cell_id with
  | Some cancellation -> cancel cancellation
  | None -> ()

(* SessionState::cancel_invocation *)
let cancel_invocation state invocation_id =
  match parse_uuid invocation_id with
  | None -> Error "code-mode tool invocation ID must be a UUID"
  | Some parsed ->
      (match List.assoc_opt invocation_id state.invocations with
       | Some callback ->
           state.invocations <- List.remove_assoc invocation_id state.invocations;
           cancel callback.callback_cancellation
       | None ->
           if not (recent_contains state.seen_invocations parsed) then
             recent_remember state.cancelled_invocations parsed);
      Ok ()

(* SessionState::finish_invocation *)
let finish_invocation state invocation_id =
  state.invocations <- List.remove_assoc invocation_id state.invocations

(* ============ grpc_session/conversion.rs ============ *)

let declaration_header = "\n\nexec tool declaration:\n```ts\ndeclare const tools: "

(* description_with_instructions (code-mode-protocol description.rs) *)
let description_with_instructions description signature instructions =
  let text, declaration =
    if Option.is_none signature then
      let rec rfind_from i =
        if i < 0 then None
        else if
          i + String.length declaration_header <= String.length description
          && String.sub description i (String.length declaration_header)
             = declaration_header
        then Some i
        else rfind_from (i - 1)
      in
      match rfind_from (String.length description - 1) with
      | Some offset ->
          ( String.sub description 0 offset,
            String.sub description offset (String.length description - offset) )
      | None -> (description, "")
    else (description, "")
  in
  Printf.sprintf "%s\n\n%s%s" text instructions declaration

type grpc_tool_definition = {
  definition_namespace : string option;
  mutable definition_description : string;
  definition_signature : string option;
}

type grpc_execute_request = {
  mutable enabled_tool_definitions : grpc_tool_definition list;
  mutable namespace_instructions : (string * string) list;
}

(* inline_namespace_instructions *)
let inline_namespace_instructions request =
  List.iter
    (fun tool ->
      match tool.definition_namespace with
      | Some namespace -> (
          match List.assoc_opt namespace request.namespace_instructions with
          | Some instructions ->
              tool.definition_description <-
                description_with_instructions tool.definition_description
                  tool.definition_signature instructions
          | None -> ())
      | None -> ())
    request.enabled_tool_definitions;
  request.namespace_instructions <- []

(* ============ grpc_session/generation.rs ============ *)

let public_cell_id generation cell_id =
  if generation = 1 then cell_id
  else Printf.sprintf "g%d:%s" generation cell_id

(* remote_cell_id *)
let remote_cell_id generation cell_id =
  if generation = 1 then Ok cell_id
  else
    let prefix = Printf.sprintf "g%d:" generation in
    if S.starts_with cell_id prefix then
      Ok
        (String.sub cell_id (String.length prefix)
           (String.length cell_id - String.length prefix))
    else Error "cell belongs to a stale code-mode host generation"

type runtime_response = {
  response_kind : string;
  response_cell_id : string;
  content_items : string list;
  error_text : string option;
  result_buffered_for_ns : int;
  code_mode_host_duration_ns : int option;
}

let public_runtime_response generation response =
  if generation = 1 then response
  else
    {
      response with
      response_cell_id = public_cell_id generation response.response_cell_id;
    }

type started_cell = {
  started_cell_id : string;
  initial_response : unit -> (runtime_response, string) result;
}

(* public_started_cell *)
let public_started_cell generation started =
  if generation = 1 then started
  else
    {
      started_cell_id = public_cell_id generation started.started_cell_id;
      initial_response =
        (fun () ->
          Result.map
            (public_runtime_response generation)
            (started.initial_response ()));
    }

type wait_outcome =
  | Live_cell of runtime_response
  | Missing_cell of runtime_response

(* public_wait_outcome *)
let public_wait_outcome generation outcome =
  match outcome with
  | Live_cell response -> Live_cell (public_runtime_response generation response)
  | Missing_cell response ->
      Missing_cell (public_runtime_response generation response)

(* ============ grpc_session/deadline.rs + mod.rs ============ *)

(* failure: bounded diagnostic, char-boundary truncation. *)
let deadline_failure operation error =
  let message = Printf.sprintf "gRPC code-mode %s failed: %s" operation error in
  if String.length message <= max_error_bytes then message
  else begin
    let limit = max_error_bytes - 3 in
    let rec boundary i =
      (* back off UTF-8 continuation bytes *)
      if i > 0 && Char.code message.[i] land 0xC0 = 0x80 then boundary (i - 1)
      else i
    in
    String.sub message 0 (boundary limit) ^ "..."
  end

type session_inner = {
  inner_state : session_state;
  shutdown_requested : bool ref;
  stopped : cancellation;
  mutable wait_slots : string list;
  route_present : bool;
  mutable fail_reason : string option;
}

let session_fail inner reason =
  inner.fail_reason <- Some reason;
  cancel inner.stopped

(* SessionInner::require_open *)
let session_require_open inner =
  match state_require_open inner.inner_state with
  | Error _ as error -> error
  | Ok () ->
      if !(inner.shutdown_requested) then Error shutdown_error else Ok ()

(* SessionInner::report_closed_cell: delegate panic is caught. *)
let report_closed_cell ~cell_closed inner cell =
  match cell with
  | None -> ()
  | Some (cell_id, delegate_id) ->
      inner.wait_slots <- List.filter (fun id -> id <> cell_id) inner.wait_slots;
      (try cell_closed delegate_id cell_id with _ -> ())

(* deadline::request (supporting): stopped race, route-lost and
   timeout invalidation.  The RPC + timeout race is the host
   effect returning Ok / Failed(code, metadata, display) /
   Timed_out. *)
let deadline_request ~enforce inner operation =
  if is_cancelled inner.stopped then Error "gRPC code-mode session closed"
  else
    match enforce operation with
    | Ok value -> Ok value
    | Error (`Failed (code, route_lost, display)) ->
        let reason = deadline_failure operation display in
        (* Only the proxy can declare a pinned route lost. *)
        if inner.route_present && code = "unavailable" && route_lost then
          session_fail inner reason;
        Error reason
    | Error (`Timed_out reason) ->
        session_fail inner reason;
        Error reason

(* deadline::session_request *)
let session_request ~enforce inner operation rpc =
  deadline_request
    ~enforce:(fun operation ->
      match rpc () with
      | Ok value -> Ok value
      | Error (code, route_lost, display) ->
          if code = "not_found" then
            session_fail inner (deadline_failure operation display);
          Error (`Failed (code, route_lost, display)))
    inner operation
  |> fun result ->
  ignore enforce;
  result

(* ============ grpc_session/callbacks.rs spawn ============ *)

(* spawn_stream (supporting): stopped race, handler error / clean
   close / stream error all fail the session.  Message delivery
   is the host effect: `Stopped | Message m | Closed | Error e. *)
let spawn_stream ~spawn ~next_message ~handle inner stream_name =
  spawn (fun () ->
      let rec loop () =
        if is_cancelled inner.stopped then ()
        else
          match next_message () with
          | `Stopped -> ()
          | `Message message -> (
              match handle message with
              | Ok () -> loop ()
              | Error error -> session_fail inner error)
          | `Closed ->
              session_fail inner
                (Printf.sprintf "gRPC code-mode %s closed unexpectedly"
                   stream_name)
          | `Error error ->
              session_fail inner (deadline_failure stream_name error)
      in
      loop ())

(* SessionInner::spawn_session_events *)
let spawn_session_events ~spawn ~next_message ~handle_session_event inner =
  spawn_stream ~spawn ~next_message ~handle:handle_session_event inner
    "session lease"

(* SessionInner::spawn_tool_subscription *)
let spawn_tool_subscription ~spawn ~next_message ~handle_tool_call inner =
  spawn_stream ~spawn ~next_message ~handle:handle_tool_call inner
    "tool subscription"

(* ============ code-mode-runtime callbacks ============ *)

type output_item =
  | Output_text of string
  | Output_content of string
  | Output_audio of string
  | Output_image of string * string option

type runtime_event =
  | Event_content_item of output_item
  | Event_notify of { call_id : string; text : string }
  | Event_yield_requested

type runtime_state = {
  mutable exit_requested : bool;
  tool_call_id : string;
  mutable stored_values : (string * Json.t) list;
  mutable stored_value_writes : (string * Json.t) list;
  send_event : runtime_event -> unit;
}

(* emit_output_item (supporting) *)
let emit_output_item state item =
  match state with
  | Some state when not state.exit_requested ->
      state.send_event (Event_content_item item)
  | _ -> ()

type callback_outcome = Returned_undefined | Threw_type_error of string | Returned

(* text_callback: V8 value handling (serialize, fallback omission)
   is the host effect. *)
let text_callback ~serialize ~can_omit_fallback ~without_fallback state value =
  let omit = can_omit_fallback value in
  match serialize value with
  | Error error_text -> Threw_type_error error_text
  | Ok text ->
      let text =
        if omit then
          match without_fallback text with Some text -> text | None -> text
        else text
      in
      emit_output_item state (Output_text text);
      Returned_undefined

(* content_block_callback *)
let content_block_callback ~normalize state value =
  match normalize value with
  | Ok item ->
      emit_output_item state item;
      Returned
  | Error message -> Threw_type_error message

(* audio_callback: normalization failure returns silently (the
   V8 exception is already pending upstream). *)
let audio_callback ~normalize state value =
  match normalize value with
  | Error () -> Returned
  | Ok item ->
      emit_output_item state item;
      Returned_undefined

(* image_callback *)
let image_callback ~normalize state value detail_override =
  match normalize value detail_override with
  | Error () -> Returned
  | Ok item ->
      emit_output_item state item;
      Returned_undefined

(* generated_image_callback *)
let generated_image_callback ~output_hint ~normalize state value =
  match output_hint value with
  | Error error_text -> Threw_type_error error_text
  | Ok hint -> (
      match normalize value with
      | Error () -> Returned
      | Ok item -> (
          match state with
          | Some state when not state.exit_requested ->
              state.send_event (Event_content_item item);
              (match hint with
               | Some text ->
                   state.send_event
                     (Event_content_item (Output_text text))
               | None -> ());
              Returned_undefined
          | _ -> Returned_undefined))

(* store_callback *)
let store_callback ~key_to_string ~value_to_json state key_value value =
  match key_to_string key_value with
  | None -> Threw_type_error "store key must be a string"
  | Some key -> (
      match value_to_json value with
      | Ok (Some serialized) ->
          (match state with
           | Some state when not state.exit_requested ->
               state.stored_values <-
                 (key, serialized) :: List.remove_assoc key state.stored_values;
               state.stored_value_writes <-
                 (key, serialized)
                 :: List.remove_assoc key state.stored_value_writes
           | _ -> ());
          Returned
      | Ok None ->
          Threw_type_error
            (Printf.sprintf
               "Unable to store %S. Only plain serializable objects can be \
                stored."
               key)
      | Error error_text -> Threw_type_error error_text)

(* load_callback *)
let load_callback ~key_to_string ~json_to_value state key_value =
  match key_to_string key_value with
  | None -> Error "load key must be a string"
  | Some key -> (
      let value =
        match state with
        | Some state -> List.assoc_opt key state.stored_values
        | None -> None
      in
      match value with
      | None -> Ok None
      | Some value -> (
          match json_to_value value with
          | None -> Error "failed to load stored value"
          | Some value -> Ok (Some value)))

(* notify_callback *)
let notify_callback ~serialize state value =
  match serialize value with
  | Error error_text -> Threw_type_error error_text
  | Ok text ->
      if S.trim_ascii text = "" then
        Threw_type_error "notify expects non-empty text"
      else begin
        (match state with
         | Some state when not state.exit_requested ->
             state.send_event
               (Event_notify { call_id = state.tool_call_id; text })
         | _ -> ());
        Returned_undefined
      end

(* clear_timeout_callback *)
let clear_timeout_callback ~clear_timeout args =
  match clear_timeout args with
  | Ok () -> Returned_undefined
  | Error error_text -> Threw_type_error error_text

(* yield_control_callback *)
let yield_control_callback state =
  match state with
  | Some state when not state.exit_requested ->
      state.send_event Event_yield_requested
  | _ -> ()

(* exit_callback *)
let exit_callback ~terminate_execution state =
  (match state with
   | Some state -> state.exit_requested <- true
   | None -> ());
  terminate_execution ()

(* cell_actor spawn_notification: panic reporting is upstream. *)
let spawn_notification ~spawn ~notify ~warn ~report_task_failure:_ call_id text
    cancellation_token task_failure_handler =
  spawn (fun () ->
      let callback =
        try Ok (notify call_id text cancellation_token)
        with _ -> Error `Panicked
      in
      match callback with
      | Ok (Ok ()) -> ()
      | Ok (Error err) ->
          warn (Printf.sprintf "failed to deliver code mode notification: %s" err)
      | Error `Panicked ->
          let reason = "code mode notification task panicked" in
          warn reason;
          (match task_failure_handler with
           | Some handler -> handler reason
           | None -> ()))

(* ui/transport.rs blocking_reader / blocking_writer: framed codec
   construction is the host effect; the blocking-thread contract
   is the semantic content. *)
let blocking_reader ~framed_read input = framed_read input

let blocking_writer ~framed_write output = framed_write output

type transport_instance = { instance_closed : bool ref }

(* Transport::ensure_open *)
let transport_ensure_open instance =
  if !(instance.instance_closed) then Error "plugin instance closed" else Ok ()

(* ============ unified_exec process termination ============ *)

type process_handle =
  | Local_handle of { terminate_local : unit -> unit }
  | Exec_server_handle of { terminate_remote : unit -> (unit, string) result }

type process_state = {
  mutable has_exited : bool;
  mutable cleanup_complete : bool;
  mutable failure_message : string option;
}

type unified_process = {
  handle : process_handle;
  state : process_state;
  finish_termination : unit -> unit;
}

let complete_termination process result =
  (* Keep any exit code the collector received while termination
     was in flight. *)
  process.state.has_exited <- true;
  process.state.cleanup_complete <- true;
  (match result with
   | Error message ->
       if Option.is_none process.state.failure_message then
         process.state.failure_message <- Some message
   | Ok () -> ());
  process.finish_termination ()

(* UnifiedExecProcess::terminate_confirmed *)
let terminate_confirmed process =
  match process.handle with
  | Local_handle { terminate_local } ->
      terminate_local ();
      complete_termination process (Ok ());
      Ok ()
  | Exec_server_handle { terminate_remote } -> (
      match terminate_remote () with
      | Error error -> Error (`Process_failed error)
      | Ok () ->
          complete_termination process (Ok ());
          Ok ())

let terminate_process ~spawn process =
  (match process.handle with
   | Local_handle { terminate_local } -> terminate_local ()
   | Exec_server_handle { terminate_remote } ->
       spawn (fun () -> ignore (terminate_remote ())));
  process.finish_termination ()

(* UnifiedExecProcess::fail_and_terminate *)
let fail_and_terminate ~spawn process message =
  if Option.is_none process.state.failure_message then
    process.state.failure_message <- Some message;
  terminate_process ~spawn process

(* ============ core/tools parallel ============ *)

(* ToolCallRuntime::create_diff_consumer: delegation to the step
   context's tool router. *)
let create_diff_consumer ~router_create_diff_consumer tool_name =
  router_create_diff_consumer tool_name
