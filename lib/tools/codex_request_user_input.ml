(* request_user_input channel semantics, transcribed 1:1.
   Upstream: protocol/src/request_user_input.rs (wire types),
   core/src/tools/handlers/request_user_input_spec.rs (spec,
   normalize, async namespace),
   core/src/tools/handlers/request_user_input.rs (blocking
   handler), request_user_input_async.rs and
   send_message_to_user_async.rs (async handlers),
   core/src/session/mod.rs prompt_user/answer_question,
   core/src/session/prompts.rs + prompts/pending.rs (pending
   registry, bind-once reply handles, abandonment),
   core/src/session/retained_context.rs (verified answers).
   Spec construction itself stays in codex_plan_view_image_context_tools.ml
   (create_request_user_input_tool); this module is the
   execution/channel half behind the session injection point:
   the host supplies emit/answer transport, everything else
   (registration order, bind-once, acceptance ordering,
   verified-answer derivation, cancellation) is real logic
   here.
   ococ reuse: checked lib/permission.ml (opencode
   Once/Always/Reject approval requests) and
   lib/form_elicitation.ml (ACP elicitation schema) — both
   carry opencode names/semantics, so per the reuse criterion
   the codex channel is re-transcribed; only the synchronous
   pipe-as-oneshot mechanism is new-written plumbing. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Extra = Codex_plan_view_image_context_tools
module Registry = Codex_registry

(* ---- protocol wire types (protocol/src/request_user_input.rs) ---- *)

type question_option = Extra.request_user_input_option = {
  label : string;
  description : string;
}

type question = Extra.request_user_input_question = {
  id : string;
  header : string;
  question : string;
  options : question_option list option;
  is_other : bool;
  is_secret : bool;
}

(* RequestUserInputArgs: isBlocking required on the wire,
   autoResolutionMs deprecated/optional. *)
type args = {
  questions : question list;
  is_blocking : bool;
  auto_resolution_ms : int option;
}

type answer = { answers : string list }

(* HashMap<String, RequestUserInputAnswer>; insertion order is
   kept here, serde_json object order upstream is hash order. *)
type response = { answers : (string * answer) list }

(* RequestUserInputEvent: reply_id is local correlation only
   (#[serde(skip)] — a serialized event cannot address a
   waiter); turn_id defaults to "" for backwards compat;
   isBlocking defaults to true when absent on deserialize. *)
type event = {
  reply_id : string option;
  call_id : string;
  turn_id : string;
  questions : question list;
  is_blocking : bool;
  auto_resolution_ms : int option;
}

let option_to_json (o : question_option) =
  Json.Object
    [ ("label", Json.String o.label); ("description", Json.String o.description) ]

(* Field order mirrors the serde derive: id, header, question,
   isOther, isSecret, options (skipped when None). *)
let question_to_json (q : question) =
  Json.Object
    ([
       ("id", Json.String q.id);
       ("header", Json.String q.header);
       ("question", Json.String q.question);
       ("isOther", Json.Bool q.is_other);
       ("isSecret", Json.Bool q.is_secret);
     ]
    @
    match q.options with
    | None -> []
    | Some options ->
        [ ("options", Json.Array (List.map option_to_json options)) ])

let questions_to_json questions = Json.Array (List.map question_to_json questions)

let args_to_json (a : args) =
  Json.Object
    ([
       ("questions", questions_to_json a.questions);
       ("isBlocking", Json.Bool a.is_blocking);
     ]
    @
    match a.auto_resolution_ms with
    | None -> []
    | Some ms -> [ ("autoResolutionMs", Json.Int ms) ])

let response_to_json (r : response) =
  Json.Object
    [
      ( "answers",
        Json.Object
          (List.map
             (fun (id, (a : answer)) ->
               ( id,
                 Json.Object
                   [
                     ( "answers",
                       Json.Array (List.map (fun s -> Json.String s) a.answers)
                     );
                   ] ))
             r.answers) );
    ]

(* Serialize: reply_id never reaches the wire. *)
let event_to_json (e : event) =
  Json.Object
    ([
       ("call_id", Json.String e.call_id);
       ("turn_id", Json.String e.turn_id);
       ("questions", questions_to_json e.questions);
       ("isBlocking", Json.Bool e.is_blocking);
     ]
    @
    match e.auto_resolution_ms with
    | None -> []
    | Some ms -> [ ("autoResolutionMs", Json.Int ms) ])

(* ---- serde-shaped decoding ---- *)

let parse_error err = "failed to parse function arguments: " ^ err

let req_string fields name =
  match List.assoc_opt name fields with
  | Some (Json.String s) -> Ok s
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)
  | None -> Error (Printf.sprintf "missing field `%s`" name)

let opt_bool_default fields name =
  match List.assoc_opt name fields with
  | None -> Ok false
  | Some (Json.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let option_of_json = function
  | Json.Object fields -> (
      match (req_string fields "label", req_string fields "description") with
      | Ok label, Ok description -> Ok { label; description }
      | Error e, _ | _, Error e -> Error e)
  | _ -> Error "invalid type for question option"

let question_of_json = function
  | Json.Object fields -> (
      let options =
        match List.assoc_opt "options" fields with
        | None | Some Json.Null -> Ok None
        | Some (Json.Array items) ->
            let rec go acc = function
              | [] -> Ok (Some (List.rev acc))
              | item :: rest -> (
                  match option_of_json item with
                  | Ok o -> go (o :: acc) rest
                  | Error e -> Error e)
            in
            go [] items
        | Some _ -> Error "invalid type for field `options`"
      in
      match
        ( req_string fields "id",
          req_string fields "header",
          req_string fields "question",
          opt_bool_default fields "isOther",
          opt_bool_default fields "isSecret",
          options )
      with
      | Ok id, Ok header, Ok question, Ok is_other, Ok is_secret, Ok options ->
          Ok { id; header; question; options; is_other; is_secret }
      | Error e, _, _, _, _, _
      | _, Error e, _, _, _, _
      | _, _, Error e, _, _, _
      | _, _, _, Error e, _, _
      | _, _, _, _, Error e, _
      | _, _, _, _, _, Error e ->
          Error e)
  | _ -> Error "invalid type for question"

let questions_of_json = function
  | Json.Array items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match question_of_json item with
            | Ok q -> go (q :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | _ -> Error "invalid type for field `questions`"

(* RequestUserInputToolArgs (handler argument shape: questions
   only; unknown fields ignored, no deny_unknown_fields). *)
let parse_tool_args arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_error err)
  | Ok (Json.Object fields) -> (
      match List.assoc_opt "questions" fields with
      | None -> Error (parse_error "missing field `questions`")
      | Some value -> (
          match questions_of_json value with
          | Ok questions -> Ok { Extra.questions; is_blocking = false }
          | Error e -> Error (parse_error e)))
  | Ok _ -> Error (parse_error "invalid type for request_user_input arguments")

(* Wire RequestUserInputArgs deserialize. *)
let args_of_json = function
  | Json.Object fields -> (
      let is_blocking =
        match List.assoc_opt "isBlocking" fields with
        | Some (Json.Bool b) -> Ok b
        | Some _ -> Error "invalid type for field `isBlocking`"
        | None -> Error "missing field `isBlocking`"
      in
      let auto_resolution_ms =
        match List.assoc_opt "autoResolutionMs" fields with
        | None | Some Json.Null -> Ok None
        | Some v -> (
            match Json.to_int_opt v with
            | Some ms when ms >= 0 -> Ok (Some ms)
            | _ -> Error "invalid type for field `autoResolutionMs`")
      in
      match (List.assoc_opt "questions" fields, is_blocking, auto_resolution_ms)
      with
      | None, _, _ -> Error "missing field `questions`"
      | Some value, Ok is_blocking, Ok auto_resolution_ms -> (
          match questions_of_json value with
          | Ok questions -> Ok { questions; is_blocking; auto_resolution_ms }
          | Error e -> Error e)
      | _, Error e, _ | _, _, Error e -> Error e)
  | _ -> Error "invalid type for RequestUserInputArgs"

(* Wire event deserialize: reply_id is always None, turn_id
   defaults "", isBlocking defaults true. *)
let event_of_json = function
  | Json.Object fields -> (
      let turn_id =
        match List.assoc_opt "turn_id" fields with
        | None -> Ok ""
        | Some (Json.String s) -> Ok s
        | Some _ -> Error "invalid type for field `turn_id`"
      in
      let is_blocking =
        match List.assoc_opt "isBlocking" fields with
        | None | Some Json.Null -> Ok true
        | Some (Json.Bool b) -> Ok b
        | Some _ -> Error "invalid type for field `isBlocking`"
      in
      let auto_resolution_ms =
        match List.assoc_opt "autoResolutionMs" fields with
        | None | Some Json.Null -> Ok None
        | Some v -> (
            match Json.to_int_opt v with
            | Some ms when ms >= 0 -> Ok (Some ms)
            | _ -> Error "invalid type for field `autoResolutionMs`")
      in
      match
        ( req_string fields "call_id",
          turn_id,
          List.assoc_opt "questions" fields,
          is_blocking,
          auto_resolution_ms )
      with
      | Ok call_id, Ok turn_id, Some value, Ok is_blocking, Ok auto_resolution_ms
        -> (
          match questions_of_json value with
          | Ok questions ->
              Ok
                {
                  reply_id = None;
                  call_id;
                  turn_id;
                  questions;
                  is_blocking;
                  auto_resolution_ms;
                }
          | Error e -> Error e)
      | Error e, _, _, _, _
      | _, Error e, _, _, _
      | _, _, _, Error e, _
      | _, _, _, _, Error e ->
          Error e
      | _, _, None, _, _ -> Error "missing field `questions`")
  | _ -> Error "invalid type for RequestUserInputEvent"

let response_of_json = function
  | Json.Object fields -> (
      match List.assoc_opt "answers" fields with
      | Some (Json.Object entries) ->
          let rec go acc = function
            | [] -> Ok { answers = List.rev acc }
            | (id, Json.Object answer_fields) :: rest -> (
                match List.assoc_opt "answers" answer_fields with
                | Some (Json.Array items) ->
                    let rec strs acc = function
                      | [] -> Ok (List.rev acc)
                      | Json.String s :: rest -> strs (s :: acc) rest
                      | _ -> Error "invalid type for answer"
                    in
                    (match strs [] items with
                     | Ok answers -> go ((id, { answers }) :: acc) rest
                     | Error e -> Error e)
                | _ -> Error "missing field `answers`")
            | _ :: _ -> Error "invalid type for answer"
          in
          go [] entries
      | Some _ -> Error "invalid type for field `answers`"
      | None -> Error "missing field `answers`")
  | _ -> Error "invalid type for RequestUserInputResponse"

(* ---- verified answers (retained_context.rs) ---- *)

type verified_question_answer = { question : string; answer : string }

type verified_answer = {
  turn_id : string;
  call_id : string;
  questions : verified_question_answer list;
  acceptance_order : int option;
}

(* AcceptedUserInputResponse::verified_answer: keep only
   questions with a non-blank answer; fold the descriptions of
   selected options into the question text. *)
let verified_answer_of ~acceptance_order (prompt : event) (resp : response) =
  let questions =
    List.filter_map
      (fun (q : question) ->
        match List.assoc_opt q.id resp.answers with
        | None -> None
        | Some entry ->
            let answers =
              List.filter (fun a -> String.trim a <> "") entry.answers
            in
            if answers = [] then None
            else
              let question_text =
                List.fold_left
                  (fun text (o : question_option) ->
                    if List.mem o.label entry.answers then
                      text ^ "\n" ^ o.label ^ ": " ^ o.description
                    else text)
                  q.question
                  (match q.options with Some os -> os | None -> [])
              in
              Some
                { question = question_text; answer = String.concat "\n" answers })
      prompt.questions
  in
  if questions = [] then None
  else
    Some
      {
        turn_id = prompt.turn_id;
        call_id = prompt.call_id;
        questions;
        acceptance_order = Some acceptance_order;
      }

(* ---- pending registry (prompts/pending.rs) ----
   One registration per live prompt. Withdrawal and acceptance
   race to remove the same entry; only the winner can use the
   payload. Binding takes the sole host callback: a second
   bind fails. Dropping the reply handle (abandon) or clearing
   the registry releases the waiter with None, exactly like
   the oneshot sender being dropped upstream. The synchronous
   waiter blocks on a pipe, the OCaml stand-in for the
   oneshot receiver. *)

type accepted = {
  response : response;
  acceptance_order : int;
  (* recording handle: run to completion before resuming when
     the answer was published on accept (preserve_review_writes) *)
  recording : (unit -> unit) option;
}

type pending_entry = {
  mutable callback_bound : bool;
  mutable verify_on_accept : event option;
  wake_write : Unix.file_descr;
  mutable settled : accepted option option; (* None=pending *)
}

type channel = {
  entries : (string, pending_entry) Hashtbl.t;
  mutable next_acceptance_order : int;
  (* host transport injection points *)
  emit : event -> unit;
  mark_user_input_requested : unit -> unit;
  (* retained-context recording (guardian review evidence) *)
  preserve_review_writes : bool;
  start_retained_context : verified_answer -> (unit -> unit) option;
  record_retained_context : verified_answer -> unit;
  (* elicitation + user-wait timing guards: begin returns the
     drop guard *)
  begin_elicitation : unit -> (unit -> unit);
  begin_user_wait : string option -> (unit -> unit);
  mutable active_turn : bool;
}

let create_channel ~emit ?(mark_user_input_requested = fun () -> ())
    ?(preserve_review_writes = false)
    ?(start_retained_context = fun _ -> None)
    ?(record_retained_context = fun _ -> ())
    ?(begin_elicitation = fun () -> fun () -> ())
    ?(begin_user_wait = fun _ -> fun () -> ()) () =
  {
    entries = Hashtbl.create 8;
    next_acceptance_order = 0;
    emit;
    mark_user_input_requested;
    preserve_review_writes;
    start_retained_context;
    record_retained_context;
    begin_elicitation;
    begin_user_wait;
    active_turn = true;
  }

let set_active_turn channel active = channel.active_turn <- active
let pending_count channel = Hashtbl.length channel.entries

let new_reply_id () =
  (* Uuid::new_v4 upstream *)
  let state = Random.State.make_self_init () in
  let hex n =
    String.init n (fun _ -> "0123456789abcdef".[Random.State.int state 16])
  in
  Printf.sprintf "%s-%s-4%s-%s%s-%s" (hex 8) (hex 4) (hex 3)
    (String.make 1 "89ab".[Random.State.int state 4])
    (hex 3) (hex 12)

(* reserve_user_input_order: monotonic acceptance sequence *)
let reserve_acceptance_order channel =
  channel.next_acceptance_order <- channel.next_acceptance_order + 1;
  channel.next_acceptance_order

let wake entry =
  try ignore (Unix.write entry.wake_write (Bytes.of_string "x") 0 1)
  with _ -> ()

(* take: removal is the race winner-takes-all step *)
let take_entry channel id =
  match Hashtbl.find_opt channel.entries id with
  | None -> None
  | Some entry ->
      Hashtbl.remove channel.entries id;
      Some entry

(* bind: Some () once, while still pending; None afterwards *)
let bind channel id =
  match Hashtbl.find_opt channel.entries id with
  | Some entry when not entry.callback_bound ->
      entry.callback_bound <- true;
      Some ()
  | _ -> None

(* ReplyTo handle: send queues the answer (core re-checks
   liveness at dispatch); abandon drops it, releasing the
   waiter. Keeping a handle does not keep the turn alive. *)
type reply_handle = { channel : channel; id : string; mutable used : bool }

let question_reply channel (request : event) =
  match request.reply_id with
  | None -> None
  | Some id ->
      if not channel.active_turn then None
      else
        match bind channel id with
        | None -> None
        | Some () -> Some { channel; id; used = false }

(* answer_question: unknown/stale id is a no-op. Acceptance
   order is reserved before the answer is published; when
   review writes are preserved the verified answer is recorded
   before the waiter wakes, otherwise on return. *)
let answer_question channel id resp =
  match take_entry channel id with
  | None -> ()
  | Some entry ->
      let acceptance_order = reserve_acceptance_order channel in
      let accepted =
        { response = resp; acceptance_order; recording = None }
      in
      let accepted =
        match entry.verify_on_accept with
        | Some prompt -> (
            match verified_answer_of ~acceptance_order prompt resp with
            | Some verified ->
                {
                  accepted with
                  recording = channel.start_retained_context verified;
                }
            | None -> accepted)
        | None -> accepted
      in
      entry.settled <- Some (Some accepted);
      wake entry

let abandon_entry channel id =
  match take_entry channel id with
  | None -> ()
  | Some entry ->
      entry.settled <- Some None;
      wake entry

let reply_send handle resp =
  if not handle.used then begin
    handle.used <- true;
    answer_question handle.channel handle.id resp
  end

let reply_abandon handle =
  if not handle.used then begin
    handle.used <- true;
    abandon_entry handle.channel handle.id
  end

(* Prompts::clear: dropping every entry releases all waiters *)
let clear channel =
  let entries =
    Hashtbl.fold (fun _ entry acc -> entry :: acc) channel.entries []
  in
  Hashtbl.clear channel.entries;
  List.iter
    (fun entry ->
      if entry.settled = None then entry.settled <- Some None;
      wake entry)
    entries

(* prompt_user (session/mod.rs): register before emitting so a
   fast host reply can bind; no active turn -> None without
   emitting. verify splits into verify_on_accept (preserved
   review writes) vs verify_on_return. *)
let prompt_user channel ~turn_id ~call_id (a : args) ~verify =
  let elicitation_guard = channel.begin_elicitation () in
  let prompt =
    {
      reply_id = None;
      call_id;
      turn_id;
      questions = a.questions;
      is_blocking = a.is_blocking;
      auto_resolution_ms = a.auto_resolution_ms;
    }
  in
  let verify_on_return = if verify then Some prompt else None in
  let verify_on_accept, verify_on_return =
    if channel.preserve_review_writes then (verify_on_return, None)
    else (None, verify_on_return)
  in
  if not channel.active_turn then begin
    elicitation_guard ();
    None
  end
  else begin
    let wake_read, wake_write = Unix.pipe () in
    Unix.set_close_on_exec wake_read;
    Unix.set_close_on_exec wake_write;
    let entry =
      {
        callback_bound = false;
        verify_on_accept;
        wake_write;
        settled = None;
      }
    in
    let id = new_reply_id () in
    Hashtbl.replace channel.entries id entry;
    channel.mark_user_input_requested ();
    let user_wait_guard = channel.begin_user_wait (Some call_id) in
    channel.emit { prompt with reply_id = Some id };
    (* recv: an accepted answer already owns the sender; if the
       host lost its callback the entry is taken and dropped,
       releasing us with None. *)
    let rec wait () =
      match entry.settled with
      | Some settled -> settled
      | None ->
          let buf = Bytes.create 1 in
          (match Unix.read wake_read buf 0 1 with
           | _ -> ()
           | exception Unix.Unix_error (Unix.EINTR, _, _) -> ());
          wait ()
    in
    let accepted = wait () in
    user_wait_guard ();
    elicitation_guard ();
    (try Unix.close wake_read with _ -> ());
    (try Unix.close wake_write with _ -> ());
    match accepted with
    | None -> None
    | Some accepted ->
        (match accepted.recording with
         | Some recording -> recording ()
         | None -> (
             match verify_on_return with
             | Some prompt -> (
                 match
                   verified_answer_of
                     ~acceptance_order:accepted.acceptance_order prompt
                     accepted.response
                 with
                 | Some verified -> channel.record_retained_context verified
                 | None -> ())
             | None -> ()));
        Some accepted.response
  end

(* request_user_input (session convenience): verify=false *)
let request_user_input channel ~turn_id ~call_id a =
  prompt_user channel ~turn_id ~call_id a ~verify:false

(* ---- blocking handler (handlers/request_user_input.rs) ---- *)

type handler = { available_modes : Extra.mode_kind list; channel : channel }

let handler_tool_name =
  Spec.namespaced Extra.message_user_namespace
    Extra.request_user_input_tool_name

let handler_spec handler =
  Extra.create_request_user_input_tool
    (Extra.request_user_input_tool_description handler.available_modes)

let is_builtin_control_tool = true

(* Order upstream: payload kind, root-thread restriction,
   mode availability, parse, normalize, is_blocking = Plan
   mode, prompt (guardian verify), cancelled, serialize. *)
let handle_call handler ~turn_id ~call_id ~mode ~root_capabilities_restricted
    ~guardian_approval_enabled payload =
  match payload with
  | Registry.Function_payload { arguments } ->
      if root_capabilities_restricted then
        Error
          (Registry.Respond_to_model
             "request_user_input can only be used by the root thread")
      else
        (match
           Extra.request_user_input_unavailable_message mode
             handler.available_modes
         with
         | Some message -> Error (Registry.Respond_to_model message)
         | None -> (
             match parse_tool_args arguments with
             | Error message -> Error (Registry.Respond_to_model message)
             | Ok tool_args -> (
                 match Extra.normalize_request_user_input_args tool_args with
                 | Error message -> Error (Registry.Respond_to_model message)
                 | Ok normalized ->
                     let a =
                       {
                         questions = normalized.Extra.questions;
                         is_blocking = (mode = Extra.Plan_mode);
                         auto_resolution_ms = None;
                       }
                     in
                     (match
                        prompt_user handler.channel ~turn_id ~call_id a
                          ~verify:guardian_approval_enabled
                      with
                      | None ->
                          Error
                            (Registry.Respond_to_model
                               (Extra.request_user_input_tool_name
                               ^ " was cancelled before receiving a response"))
                      | Some resp ->
                          Ok
                            {
                              Registry.text =
                                Json.to_string (response_to_json resp);
                              success = Some true;
                              content_items = None;
                            }))))
  | _ ->
      Error
        (Registry.Respond_to_model
           (Extra.request_user_input_tool_name
           ^ " handler received unsupported payload"))

(* Registry handler over a fixed turn context; the session
   line rebuilds it per turn (mode/root/guardian vary). *)
let registry_handler handler ~turn_id ~call_id ~mode
    ~root_capabilities_restricted ~guardian_approval_enabled :
    Registry.handler =
  {
    Registry.tool_name = handler_tool_name;
    spec = handler_spec handler;
    supports_parallel_tool_calls = false;
    handle =
      (fun payload ->
        match
          handle_call handler ~turn_id ~call_id ~mode
            ~root_capabilities_restricted ~guardian_approval_enabled payload
        with
        | Ok output -> Ok output
        | Error err -> Error (Registry.function_call_error_to_string err));
  }

(* ---- async variants ----
   AsyncUserToolNamespace: the same tool is exposed either as
   a plain function or inside the message_user namespace. *)

type async_namespace = Functions | Message_user

let async_tool_name namespace name =
  match namespace with
  | Functions -> Spec.plain name
  | Message_user -> Spec.namespaced Extra.message_user_namespace name

let async_spec namespace (tool : Spec.responses_api_tool) =
  match namespace with
  | Functions -> Spec.Function tool
  | Message_user ->
      Spec.Namespace
        {
          Spec.name = Extra.message_user_namespace;
          description = "Ask the user questions.";
          tools = [ Spec.Namespace_function tool ];
        }

(* AgentMessageItem as emitted by both async handlers:
   phase FinalAnswer, delivery Async, questions only for
   request_user_input_async. *)
type agent_message_item = {
  id : string;
  text : string;
  questions : (string * string list option) list option;
}

let agent_message_item_to_json item =
  Json.Object
    ([
       ("id", Json.String item.id);
       ( "content",
         Json.Array
           [
             Json.Object
               [ ("type", Json.String "text"); ("text", Json.String item.text) ];
           ] );
       ("phase", Json.String "final_answer");
       ("delivery", Json.String "async");
     ]
    @
    match item.questions with
    | None -> []
    | Some questions ->
        [
          ( "questions",
            Json.Array
              (List.map
                 (fun (title, options) ->
                   Json.Object
                     ([ ("title", Json.String title) ]
                     @
                     match options with
                     | None -> []
                     | Some options ->
                         [
                           ( "options",
                             Json.Array
                               (List.map (fun o -> Json.String o) options) );
                         ]))
                 questions) );
        ])

let accepted_output =
  { Registry.text = "{\"accepted\":true}"; success = Some true; content_items = None }

(* emit_turn_item_started then emit_turn_item_completed *)
let emit_agent_message ~emit_started ~emit_completed item =
  emit_started item;
  emit_completed item

(* ---- request_user_input_async ---- *)

type async_handler = {
  namespace : async_namespace;
  description : string;
  parameters : string option;
}

let async_handler_tool_name handler =
  async_tool_name handler.namespace Extra.request_user_input_async_tool_name

let async_handler_spec ?(warn = fun _reason -> ()) handler =
  let options_schema =
    {
      (Spec.schema_array (Spec.schema_string None)
         (Some
            "Suggested answers, in display order. Put the recommended answer \
             first; the first option is preselected by default. The user can \
             select one option or enter a free-text answer. Do not include an \
             Other option or a free-text placeholder; the UI provides \
             free-text input automatically. Omit options for a free-text-only \
             question."))
      with
      Spec.min_items = Some 1;
    }
  in
  let question_schema =
    Spec.schema_object
      [
        ( "title",
          Spec.schema_string
            (Some
               "The complete question shown to the user, including any \
                context needed to answer it.") );
        ("options", options_schema);
      ]
      (Some [ "title" ]) (Some (Spec.Additional_bool false))
  in
  let questions_schema =
    {
      (Spec.schema_array question_schema
         (Some
            "One or more self-contained questions to present together, in \
             display order."))
      with
      Spec.min_items = Some 1;
    }
  in
  let parameters =
    Spec.schema_object
      [ ("questions", questions_schema) ]
      (Some [ "questions" ]) (Some (Spec.Additional_bool false))
  in
  let parameters =
    match handler.parameters with
    | None -> parameters
    | Some override -> (
        match Codex_json_schema.parse_catalog_tool_parameters override with
        | Ok schema -> schema
        | Error reason ->
            (* tracing::warn upstream; bundled parameters win *)
            warn reason;
            parameters)
  in
  async_spec handler.namespace
    {
      Spec.name = Extra.request_user_input_async_tool_name;
      description = handler.description;
      strict = false;
      defer_loading = None;
      parameters;
      output_schema = None;
    }

(* deny_unknown_fields on both async arg shapes *)
let check_unknown_fields fields allowed =
  match
    List.find_opt (fun (name, _) -> not (List.mem name allowed)) fields
  with
  | Some (name, _) -> Error (Printf.sprintf "unknown field `%s`" name)
  | None -> Ok ()

let parse_async_args arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_error err)
  | Ok (Json.Object fields) -> (
      match check_unknown_fields fields [ "questions" ] with
      | Error e -> Error (parse_error e)
      | Ok () -> (
          match List.assoc_opt "questions" fields with
          | Some (Json.Array items) ->
              let rec go acc = function
                | [] -> Ok (List.rev acc)
                | Json.Object qfields :: rest -> (
                    match check_unknown_fields qfields [ "title"; "options" ]
                    with
                    | Error e -> Error (parse_error e)
                    | Ok () -> (
                        let options =
                          match List.assoc_opt "options" qfields with
                          | None | Some Json.Null -> Ok None
                          | Some (Json.Array opts) ->
                              let rec strs acc = function
                                | [] -> Ok (Some (List.rev acc))
                                | Json.String s :: rest -> strs (s :: acc) rest
                                | _ ->
                                    Error
                                      (parse_error
                                         "invalid type for field `options`")
                              in
                              strs [] opts
                          | Some _ ->
                              Error
                                (parse_error "invalid type for field `options`")
                        in
                        match (req_string qfields "title", options) with
                        | Ok title, Ok options -> go ((title, options) :: acc) rest
                        | Error e, _ -> Error (parse_error e)
                        | _, Error e -> Error e))
                | _ :: _ ->
                    Error (parse_error "invalid type for async question")
              in
              go [] items
          | Some _ -> Error (parse_error "invalid type for field `questions`")
          | None -> Error (parse_error "missing field `questions`")))
  | Ok _ -> Error (parse_error "invalid type for request_user_input_async args")

let async_handle_call ~emit_started ~emit_completed ~call_id payload =
  match payload with
  | Registry.Function_payload { arguments } -> (
      match parse_async_args arguments with
      | Error message -> Error (Registry.Respond_to_model message)
      | Ok [] ->
          Error (Registry.Respond_to_model "questions must not be empty")
      | Ok questions ->
          let rec render acc = function
            | [] -> Ok (List.rev acc)
            | (title, options) :: rest ->
                if String.trim title = "" then
                  Error
                    (Registry.Respond_to_model
                       "question titles must not be empty")
                else
                  let lines = ref [ title ] in
                  (match options with
                   | None -> Ok ()
                   | Some options ->
                       if
                         options = []
                         || List.exists (fun o -> String.trim o = "") options
                       then
                         Error
                           (Registry.Respond_to_model
                              "options must contain at least one non-empty \
                               answer")
                       else begin
                         lines :=
                           !lines @ List.map (fun o -> "- " ^ o) options;
                         Ok ()
                       end)
                  |> (function
                       | Ok () -> render (String.concat "\n" !lines :: acc) rest
                       | Error e -> Error e)
          in
          (match render [] questions with
           | Error e -> Error e
           | Ok messages ->
               emit_agent_message ~emit_started ~emit_completed
                 {
                   id = call_id;
                   text = String.concat "\n\n" messages;
                   questions = Some questions;
                 };
               Ok accepted_output))
  | _ ->
      Error
        (Registry.Respond_to_model
           (Extra.request_user_input_async_tool_name
           ^ " handler received unsupported payload"))

(* ---- send_message_to_user_async ---- *)

let send_message_description =
  "Send a concise message that needs the user's attention during ongoing \
   work. The tool returns immediately without ending the turn or waiting for \
   a reply; any reply arrives asynchronously as a new user message. Use this \
   tool to report a critical blocker or a finding that may change the task's \
   direction, or to answer a user question or status request received while \
   work is still in progress. Use this tool when a message needs the user's \
   immediate attention; use commentary for routine progress and intermediate \
   context. Use clear formatting, such as bolding questions, to make requests \
   easy to notice and answer."

let send_message_spec namespace messages =
  let tool : Spec.responses_api_tool =
    {
      Spec.name = Extra.send_message_to_user_async_tool_name;
      description = send_message_description;
      strict = false;
      defer_loading = None;
      parameters =
        Spec.schema_object
          [
            ( "message",
              Spec.schema_string
                (Some "The concise question or update to send to the user.") );
          ]
          (Some [ "message" ]) (Some (Spec.Additional_bool false));
      output_schema = None;
    }
  in
  async_spec namespace (Extra.with_catalog_tool_message tool messages)

(* parse_message: trim, reject empty *)
let parse_send_message payload =
  match payload with
  | Registry.Function_payload { arguments } -> (
      match Json.of_string arguments with
      | Error err -> Error (Registry.Respond_to_model (parse_error err))
      | Ok (Json.Object fields) -> (
          match check_unknown_fields fields [ "message" ] with
          | Error e -> Error (Registry.Respond_to_model (parse_error e))
          | Ok () -> (
              match req_string fields "message" with
              | Error e -> Error (Registry.Respond_to_model (parse_error e))
              | Ok message ->
                  let message = String.trim message in
                  if message = "" then
                    Error
                      (Registry.Respond_to_model "message must not be empty")
                  else Ok message))
      | Ok _ ->
          Error
            (Registry.Respond_to_model
               (parse_error "invalid type for send_message_to_user_async args")))
  | _ ->
      Error
        (Registry.Respond_to_model
           (Extra.send_message_to_user_async_tool_name
           ^ " handler received unsupported payload"))

let send_message_handle_call ~emit_started ~emit_completed ~call_id payload =
  match parse_send_message payload with
  | Error e -> Error e
  | Ok message ->
      emit_agent_message ~emit_started ~emit_completed
        { id = call_id; text = message; questions = None };
      Ok accepted_output

(* Registry runtimes: all three are builtin control tools with
   Function-only payload kind (CoreToolRuntime defaults plus
   is_builtin_control_tool). *)
let matches_function_payload = function
  | Registry.Function_payload _ -> true
  | _ -> false

let runtime handler ~turn_id ~call_id ~mode ~root_capabilities_restricted
    ~guardian_approval_enabled =
  Registry.make_runtime ~matches_kind:matches_function_payload
    ~is_builtin_control_tool:true
    (registry_handler handler ~turn_id ~call_id ~mode
       ~root_capabilities_restricted ~guardian_approval_enabled)

let async_runtime handler ~emit_started ~emit_completed ~call_id =
  Registry.make_runtime ~matches_kind:matches_function_payload
    ~is_builtin_control_tool:true
    {
      Registry.tool_name = async_handler_tool_name handler;
      spec = async_handler_spec handler;
      supports_parallel_tool_calls = false;
      handle =
        (fun payload ->
          match
            async_handle_call ~emit_started ~emit_completed ~call_id payload
          with
          | Ok output -> Ok output
          | Error err -> Error (Registry.function_call_error_to_string err));
    }

let send_message_runtime namespace messages ~emit_started ~emit_completed
    ~call_id =
  Registry.make_runtime ~matches_kind:matches_function_payload
    ~is_builtin_control_tool:true
    {
      Registry.tool_name =
        async_tool_name namespace Extra.send_message_to_user_async_tool_name;
      spec = send_message_spec namespace messages;
      supports_parallel_tool_calls = false;
      handle =
        (fun payload ->
          match
            send_message_handle_call ~emit_started ~emit_completed ~call_id
              payload
          with
          | Ok output -> Ok output
          | Error err -> Error (Registry.function_call_error_to_string err));
    }

(* ---- exposure gating (spec_plan.rs + tools/tool_config.rs) ----
   request_user_input_available_modes: TUI-visible modes that
   allow the tool, plus Default when the
   default_mode_request_user_input feature is on (default
   off). The async tools are model-only unless deferrable /
   code-mode async messaging applies. *)

let available_modes ~default_mode_request_user_input_feature =
  (* TUI_VISIBLE_COLLABORATION_MODES order: Default before
     Plan (tool_config_tests). *)
  if default_mode_request_user_input_feature then
    [ Extra.Default_mode; Extra.Plan_mode ]
  else [ Extra.Plan_mode ]

type exposure_plan = {
  blocking_exposure : Registry.tool_exposure option;
  async_exposure : Registry.tool_exposure option;
  send_message_exposure : Registry.tool_exposure option;
  namespace : async_namespace;
}

let plan_exposure ~experimental_request_user_input_enabled
    ~root_capabilities_restricted ~deferred_message_user_tools
    ~defer_async_user_messaging_feature ~can_defer_tools
    ~experimental_supported_tools ~send_message_to_user_async_feature
    ~subagent_async_messages_enabled ~has_parent_thread
    ~async_messages_in_code_mode ~discoverable_exposure =
  let namespace =
    if deferred_message_user_tools then Message_user else Functions
  in
  let can_defer_user_messages =
    deferred_message_user_tools && defer_async_user_messaging_feature
    && can_defer_tools
  in
  let model_only_message_exposure =
    if can_defer_user_messages then Registry.Deferred_model_only
    else Registry.Direct_model_only
  in
  let blocking_exposure =
    if experimental_request_user_input_enabled then
      Some discoverable_exposure
    else None
  in
  let async_exposure =
    if
      experimental_request_user_input_enabled
      && not root_capabilities_restricted
      && List.exists
           (fun tool ->
             tool = "request_user_input_async"
             || tool = "send_user_message_async")
           experimental_supported_tools
    then Some model_only_message_exposure
    else None
  in
  let root_messages =
    (not root_capabilities_restricted)
    && (send_message_to_user_async_feature
        || List.mem "send_message_to_user_async" experimental_supported_tools)
  in
  let subagent_messages =
    subagent_async_messages_enabled && has_parent_thread
  in
  let send_message_exposure =
    if root_messages || subagent_messages then
      Some
        (match (can_defer_user_messages, async_messages_in_code_mode) with
         | true, true -> Registry.Deferred
         | false, true -> Registry.Direct
         | _, false -> model_only_message_exposure)
    else None
  in
  { blocking_exposure; async_exposure; send_message_exposure; namespace }
