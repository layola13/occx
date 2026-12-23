(* Realtime websocket protocol + WebRTC call creation.
   Upstream: codex-api/src/endpoint/realtime_call.rs,
   endpoint/realtime_websocket/{protocol,protocol_common,
   protocol_v1,protocol_v2,protocol_frameless_bidi,methods,
   methods_common,methods_v1,methods_v2,methods_frameless_bidi,
   methods/sideband}.rs; protocol RealtimeEvent/Voice types.
   Reuse: Codex_ws sqrequest --ws transport for socket sessions,
   Codex_transport for call creation. Audio capture/playback and
   the WebRTC peer connection itself are consumer-side (core/TUI),
   as upstream; SDP offer/answer exchange is here. *)

module J = Codex_json
module U = Codex_util
module T = Codex_transport

let realtime_audio_sample_rate = 24000
let default_audio_channels = 1
let sideband_max_message_bytes = 1024 * 1024
let context_append_max_bytes = 500
let agent_final_message_prefix = "\"Agent Final Message\":\n\n"
let openai_realtime_api_base_url = "https://api.openai.com/v1"

type event_parser = V1 | Frameless_bidi | Realtime_v2
type session_mode = Conversational | Transcription
type output_modality = Text_modality | Audio_modality
type context_append_channel = Speakable | Commentary
type text_role = User_role | Developer_role | Assistant_role

let text_role_to_string = function
  | User_role -> "user"
  | Developer_role -> "developer"
  | Assistant_role -> "assistant"

let channel_to_string = function
  | Speakable -> "speakable"
  | Commentary -> "commentary"

let voices_v1 =
  [ "juniper"; "maple"; "spruce"; "ember"; "vale"; "breeze"; "arbor"; "sol";
    "cove" ]

let voices_v2 =
  [ "alloy"; "ash"; "ballad"; "coral"; "echo"; "sage"; "shimmer"; "verse";
    "marin"; "cedar" ]

let voices_v3 =
  voices_v1
  @ [ "marin"; "aube"; "bubbie"; "haetsal"; "hanul"; "himari"; "leher";
      "miko"; "neer"; "porto"; "rindo"; "rio"; "rivage"; "selva"; "sonna";
      "tinta"; "viola" ]

let default_voice_v1 = "cove"
let default_voice_v2 = "marin"

type audio_frame = {
  data : string;
  sample_rate : int;
  num_channels : int;
  samples_per_channel : int option;
  item_id : string option;
}

type transcript_entry = { role : string; text : string }

type handoff_requested = {
  handoff_id : string;
  handoff_item_id : string;
  input_transcript : string;
  active_transcript : transcript_entry list;
}

type realtime_event =
  | Session_updated of { realtime_session_id : string; instructions : string option }
  | Input_audio_speech_started of string option
  | Input_transcript_delta of string
  | Input_transcript_done of string
  | Output_transcript_delta of string
  | Output_transcript_done of string
  | Audio_out of audio_frame
  | Response_created of string option
  | Response_cancelled of string option
  | Response_done of string option
  | Conversation_item_added of J.t
  | Conversation_item_done of string
  | Handoff_requested of handoff_requested
  | Noop_requested of { call_id : string; item_id : string }
  | Error_event of string

(* protocol_common.rs *)
let parse_payload payload =
  match J.of_string payload with
  | Error _ -> None
  | Ok parsed -> (
      match J.get_string "type" parsed with
      | Some message_type -> Some (parsed, message_type)
      | None -> None)

let parse_session_updated parsed =
  match J.get "session" parsed with
  | Some session -> (
      match J.get_string "id" session with
      | Some id ->
          Some
            (Session_updated
               {
                 realtime_session_id = id;
                 instructions = J.get_string "instructions" session;
               })
      | None -> None)
  | None -> None

let parse_error_event parsed =
  let message =
    match J.get_string "message" parsed with
    | Some m -> Some m
    | None -> (
        match J.get "error" parsed with
        | Some error -> (
            match J.get_string "message" error with
            | Some m -> Some m
            | None -> Some (J.to_string error))
        | None -> None)
  in
  Option.map (fun m -> Error_event m) message

let int_field names parsed =
  List.find_map
    (fun name ->
      match J.get_int64 name parsed with
      | Some v -> Some (Int64.to_int v)
      | None -> None)
    names

let parse_item_done_id parsed =
  match J.get "item" parsed with
  | Some item -> Option.map (fun id -> Conversation_item_done id) (J.get_string "id" item)
  | None -> None

(* protocol_v1.rs *)
let parse_event_v1 payload =
  match parse_payload payload with
  | None -> None
  | Some (parsed, message_type) -> (
      match message_type with
      | "session.updated" -> parse_session_updated parsed
      | "conversation.output_audio.delta" -> (
          match
            ( (match J.get_string "delta" parsed with
               | Some d -> Some d
               | None -> J.get_string "data" parsed),
              int_field [ "sample_rate" ] parsed,
              int_field [ "channels"; "num_channels" ] parsed )
          with
          | Some data, Some sample_rate, Some num_channels ->
              Some
                (Audio_out
                   {
                     data;
                     sample_rate;
                     num_channels;
                     samples_per_channel = int_field [ "samples_per_channel" ] parsed;
                     item_id = None;
                   })
          | _ -> None)
      | "conversation.input_transcript.delta"
      | "conversation.item.input_audio_transcription.delta" ->
          Option.map
            (fun d -> Input_transcript_delta d)
            (J.get_string "delta" parsed)
      | "conversation.input_transcript.turn_marked"
      | "conversation.item.input_audio_transcription.completed" ->
          Option.map
            (fun t -> Input_transcript_done t)
            (J.get_string "transcript" parsed)
      | "conversation.output_transcript.delta" | "response.output_text.delta"
      | "response.output_audio_transcript.delta" ->
          Option.map
            (fun d -> Output_transcript_delta d)
            (J.get_string "delta" parsed)
      | "response.output_audio_transcript.done" ->
          Option.map
            (fun t -> Output_transcript_done t)
            (J.get_string "transcript" parsed)
      | "conversation.item.added" ->
          Option.map (fun item -> Conversation_item_added item) (J.get "item" parsed)
      | "conversation.item.done" -> parse_item_done_id parsed
      | "conversation.handoff.requested" -> (
          match
            ( J.get_string "handoff_id" parsed, J.get_string "item_id" parsed,
              J.get_string "input_transcript" parsed )
          with
          | Some handoff_id, Some item_id, Some input_transcript ->
              Some
                (Handoff_requested
                   {
                     handoff_id;
                     handoff_item_id = item_id;
                     input_transcript;
                     active_transcript = [];
                   })
          | _ -> None)
      | "error" -> parse_error_event parsed
      | _ -> None)

(* protocol_v2.rs *)
let background_agent_tool_name = "background_agent"
let silence_tool_name = "remain_silent"
let tool_argument_keys = [ "input_transcript"; "input"; "text"; "prompt"; "query" ]

let extract_input_transcript arguments =
  if arguments = "" then ""
  else
    match J.of_string arguments with
    | Ok (J.Obj _ as obj) -> (
        let found =
          List.find_map
            (fun key ->
              match J.get_string key obj with
              | Some value ->
                  let trimmed = String.trim value in
                  if trimmed <> "" then Some trimmed else None
              | None -> None)
            tool_argument_keys
        in
        match found with Some v -> v | None -> arguments)
    | _ -> arguments

let parse_v2_item_done parsed =
  match J.get "item" parsed with
  | None -> None
  | Some item ->
      let item_type = J.get_string "type" item in
      let item_name = J.get_string "name" item in
      let call_id =
        match J.get_string "call_id" item with
        | Some id -> Some id
        | None -> J.get_string "id" item
      in
      if item_type = Some "function_call" && item_name = Some background_agent_tool_name
      then
        match call_id with
        | None -> None
        | Some call_id ->
            let item_id =
              Option.value (J.get_string "id" item) ~default:call_id
            in
            let arguments =
              Option.value (J.get_string "arguments" item) ~default:""
            in
            Some
              (Handoff_requested
                 {
                   handoff_id = call_id;
                   handoff_item_id = item_id;
                   input_transcript = extract_input_transcript arguments;
                   active_transcript = [];
                 })
      else if item_type = Some "function_call" && item_name = Some silence_tool_name
      then
        match call_id with
        | None -> None
        | Some call_id ->
            Some
              (Noop_requested
                 {
                   call_id;
                   item_id = Option.value (J.get_string "id" item) ~default:call_id;
                 })
      else parse_item_done_id parsed

let response_id_of parsed =
  match J.get "response" parsed with
  | Some response -> (
      match J.get_string "id" response with
      | Some id -> Some id
      | None -> J.get_string "response_id" parsed)
  | None -> J.get_string "response_id" parsed

let parse_event_v2 payload =
  match parse_payload payload with
  | None -> None
  | Some (parsed, message_type) -> (
      match message_type with
      | "session.updated" -> parse_session_updated parsed
      | "response.output_audio.delta" | "response.audio.delta" -> (
          match J.get_string "delta" parsed with
          | None -> None
          | Some data ->
              Some
                (Audio_out
                   {
                     data;
                     sample_rate =
                       Option.value (int_field [ "sample_rate" ] parsed)
                         ~default:realtime_audio_sample_rate;
                     num_channels =
                       Option.value
                         (int_field [ "channels"; "num_channels" ] parsed)
                         ~default:default_audio_channels;
                     samples_per_channel = int_field [ "samples_per_channel" ] parsed;
                     item_id = J.get_string "item_id" parsed;
                   }))
      | "conversation.item.input_audio_transcription.delta" ->
          Option.map (fun d -> Input_transcript_delta d) (J.get_string "delta" parsed)
      | "conversation.item.input_audio_transcription.completed" ->
          Option.map
            (fun t -> Input_transcript_done t)
            (J.get_string "transcript" parsed)
      | "response.output_text.delta" | "response.output_audio_transcript.delta" ->
          Option.map (fun d -> Output_transcript_delta d) (J.get_string "delta" parsed)
      | "response.output_text.done" ->
          Option.map (fun t -> Output_transcript_done t) (J.get_string "text" parsed)
      | "response.output_audio_transcript.done" ->
          Option.map
            (fun t -> Output_transcript_done t)
            (J.get_string "transcript" parsed)
      | "input_audio_buffer.speech_started" ->
          Some (Input_audio_speech_started (J.get_string "item_id" parsed))
      | "conversation.item.added" | "conversation.item.created" ->
          Option.map (fun item -> Conversation_item_added item) (J.get "item" parsed)
      | "conversation.item.done" -> parse_v2_item_done parsed
      | "response.created" -> Some (Response_created (response_id_of parsed))
      | "response.cancelled" -> Some (Response_cancelled (response_id_of parsed))
      | "response.done" -> Some (Response_done (response_id_of parsed))
      | "error" -> parse_error_event parsed
      | _ -> None)

(* protocol_frameless_bidi.rs *)
let parse_frameless_event payload =
  match parse_payload payload with
  | None -> None
  | Some (parsed, message_type) -> (
      match message_type with
      | "session.started" | "session.updated" -> parse_session_updated parsed
      | "output_audio.delta" ->
          Option.map
            (fun data ->
              Audio_out
                {
                  data;
                  sample_rate = realtime_audio_sample_rate;
                  num_channels = default_audio_channels;
                  samples_per_channel = None;
                  item_id = None;
                })
            (J.get_string "audio" parsed)
      | "input_transcript.added" | "output_transcript.added" -> (
          let text =
            match J.get "item" parsed with
            | Some item -> J.get_string "text" item
            | None -> None
          in
          match text with
          | None -> None
          | Some delta ->
              Some
                (if message_type = "input_transcript.added" then
                   Input_transcript_delta delta
                 else Output_transcript_delta delta))
      | "turn.done" -> (
          match J.get "turn" parsed with
          | Some turn -> (
              match (J.get_string "role" turn, J.get_string "transcript" turn) with
              | Some "user", Some text -> Some (Input_transcript_done text)
              | Some "assistant", Some text -> Some (Output_transcript_done text)
              | _ -> None)
          | None -> None)
      | "delegation.created" -> (
          match J.get "item" parsed with
          | Some item
            when J.get_string "type" item = Some "delegation"
                 && J.get_string "target" item = Some "client" -> (
              match (J.get_string "id" item, J.get_list "content" item) with
              | Some item_id, Some content ->
                  let input_transcript =
                    content
                    |> List.filter (fun c ->
                           J.get_string "type" c = Some "input_text")
                    |> List.filter_map (fun c -> J.get_string "text" c)
                    |> String.concat ""
                  in
                  Some
                    (Handoff_requested
                       {
                         handoff_id = item_id;
                         handoff_item_id = item_id;
                         input_transcript;
                         active_transcript = [];
                       })
              | _ -> None)
          | _ -> None)
      | "error" -> parse_error_event parsed
      | _ -> None)

let parse_realtime_event parser payload =
  match parser with
  | V1 -> parse_event_v1 payload
  | Frameless_bidi -> parse_frameless_event payload
  | Realtime_v2 -> parse_event_v2 payload

(* ---------- outbound messages (protocol.rs) ---------- *)

type session_config = {
  instructions : string;
  initial_items : (string * text_role) list;
  delegation_ack_filler : bool option;
  model : string option;
  session_id : string option;
  event_parser : event_parser;
  session_mode : session_mode;
  output_modality : output_modality;
}

let audio_format_json =
  J.obj [ ("type", J.str "audio/pcm"); ("rate", J.int realtime_audio_sample_rate) ]

let v1_session_json instructions =
  J.obj
    [ ("type", J.str "quicksilver");
      ("instructions", J.str instructions);
      ( "audio",
        J.obj
          [ ("input", J.obj [ ("format", audio_format_json) ]);
            ("output", J.obj [ ("voice", J.str default_voice_v1) ]) ] ) ]

let v2_background_agent_description =
  "Send a user request to the background agent. Use this as the default action. \
   Do not rephrase the user's ask or rewrite it in your own words; pass along \
   the user's own words. If the background agent is idle, this starts a new \
   task and returns the final result to the user. If the background agent is \
   already working on a task, this sends the request as guidance to steer that \
   previous task. If the user asks to do something next, later, after this, or \
   once current work finishes, call this tool so the work is actually queued \
   instead of merely promising to do it later."

let v2_silence_description =
  "Call this when the best response is to say nothing. Use it instead of \
   speaking after hidden system/control messages, after background agent \
   updates in silent modes, or whenever acknowledging aloud would be \
   distracting. This tool has no user-visible effect."

let v2_session_json instructions session_mode output_modality =
  match session_mode with
  | Conversational ->
      J.obj
        [ ("type", J.str "realtime");
          ("instructions", J.str instructions);
          ( "output_modalities",
            J.arr
              [ J.str
                  (match output_modality with
                   | Audio_modality -> "audio"
                   | Text_modality -> "text") ] );
          ( "audio",
            J.obj
              [ ( "input",
                  J.obj
                    [ ("format", audio_format_json);
                      ( "noise_reduction",
                        J.obj [ ("type", J.str "near_field") ] );
                      ( "transcription",
                        J.obj [ ("model", J.str "gpt-4o-mini-transcribe") ] );
                      ( "turn_detection",
                        J.obj
                          [ ("type", J.str "server_vad");
                            ("interrupt_response", J.bool true);
                            ("create_response", J.bool true);
                            ("silence_duration_ms", J.int 500) ] ) ] );
                ( "output",
                  J.obj
                    [ ("format", audio_format_json);
                      ("voice", J.str default_voice_v2) ] ) ] );
          ( "tools",
            J.arr
              [ J.obj
                  [ ("type", J.str "function");
                    ("name", J.str background_agent_tool_name);
                    ("description", J.str v2_background_agent_description);
                    ( "parameters",
                      J.obj
                        [ ("type", J.str "object");
                          ( "properties",
                            J.obj
                              [ ( "prompt",
                                  J.obj
                                    [ ("type", J.str "string");
                                      ( "description",
                                        J.str
                                          "The user request to delegate to the background agent." )
                                    ] ) ] );
                          ("required", J.arr [ J.str "prompt" ]);
                          ("additionalProperties", J.bool false) ] ) ];
                J.obj
                  [ ("type", J.str "function");
                    ("name", J.str silence_tool_name);
                    ("description", J.str v2_silence_description);
                    ( "parameters",
                      J.obj
                        [ ("type", J.str "object");
                          ("properties", J.obj []);
                          ("additionalProperties", J.bool false) ] ) ] ] );
          ("tool_choice", J.str "auto") ]
  | Transcription ->
      J.obj
        [ ("type", J.str "transcription");
          ( "audio",
            J.obj
              [ ( "input",
                  J.obj
                    [ ("format", audio_format_json);
                      ( "transcription",
                        J.obj [ ("model", J.str "gpt-4o-mini-transcribe") ] ) ] )
              ] ) ]

let frameless_session_json ~model ~instructions ~initial_items
    ~delegation_ack_filler =
  let delegation_fields =
    [ ("type", J.str "client") ]
    @ (match delegation_ack_filler with
       | Some filler -> [ ("ack_filler", J.bool filler) ]
       | None -> [])
  in
  let fields =
    [ ("instructions", J.str instructions);
      ("delegation", J.obj delegation_fields) ]
  in
  let fields =
    match model with Some m -> fields @ [ ("model", J.str m) ] | None -> fields
  in
  let fields =
    if initial_items = [] then fields
    else
      fields
      @ [ ( "initial_items",
            J.arr
              (List.map
                 (fun (text, role) ->
                   let content_type =
                     match role with
                     | User_role | Developer_role -> "input_text"
                     | Assistant_role -> "output_text"
                   in
                   J.obj
                     [ ("type", J.str "message");
                       ("role", J.str (text_role_to_string role));
                       ( "content",
                         J.arr
                           [ J.obj
                               [ ("type", J.str content_type);
                                 ("text", J.str text) ] ] ) ])
                 initial_items) ) ]
  in
  J.obj fields

let session_update_session_json config =
  match config.event_parser with
  | V1 | Realtime_v2 ->
      let session =
        match config.event_parser with
        | V1 -> v1_session_json config.instructions
        | _ ->
            v2_session_json config.instructions config.session_mode
              config.output_modality
      in
      let fields = match session with J.Obj f -> f | _ -> [] in
      let fields =
        match config.session_id with
        | Some id -> ("id", J.str id) :: fields
        | None -> fields
      in
      let fields =
        match config.model with
        | Some model -> fields @ [ ("model", J.str model) ]
        | None -> fields
      in
      J.obj fields
  | Frameless_bidi ->
      frameless_session_json ~model:config.model
        ~instructions:config.instructions ~initial_items:config.initial_items
        ~delegation_ack_filler:config.delegation_ack_filler

let normalized_session_mode parser mode =
  match parser with V1 | Frameless_bidi -> Conversational | Realtime_v2 -> mode

let websocket_intent = function
  | V1 -> Some "quicksilver"
  | Frameless_bidi -> None
  | Realtime_v2 -> None

let outbound_json fields = J.to_string (J.obj fields)

let input_audio_buffer_append_message audio =
  outbound_json
    [ ("type", J.str "input_audio_buffer.append"); ("audio", J.str audio) ]

let input_audio_append_message audio =
  outbound_json [ ("type", J.str "input_audio.append"); ("audio", J.str audio) ]

let session_close_message = outbound_json [ ("type", J.str "session.close") ]
let response_create_message = outbound_json [ ("type", J.str "response.create") ]

let conversation_item_create_message parser ~text ~role ~channel =
  match parser with
  | Frameless_bidi ->
      let fields = [ ("type", J.str "session.context.append") ] in
      let fields =
        match channel with
        | Some c -> fields @ [ ("channel", J.str (channel_to_string c)) ]
        | None -> fields
      in
      outbound_json
        (fields
        @ [ ( "content",
              J.arr
                [ J.obj [ ("type", J.str "input_text"); ("text", J.str text) ] ]
            ) ])
  | V1 | Realtime_v2 ->
      let content_type =
        match role with Assistant_role -> "output_text" | _ -> "input_text"
      in
      outbound_json
        [ ("type", J.str "conversation.item.create");
          ( "item",
            J.obj
              [ ("type", J.str "message");
                ("role", J.str (text_role_to_string role));
                ( "content",
                  J.arr
                    [ J.obj
                        [ ("type", J.str content_type); ("text", J.str text) ] ]
                ) ] ) ]

let conversation_handoff_append_message parser ~handoff_id ~output_text ~channel =
  match parser with
  | V1 ->
      outbound_json
        [ ("type", J.str "conversation.handoff.append");
          ("handoff_id", J.str handoff_id);
          ("output_text", J.str output_text) ]
  | Frameless_bidi ->
      let fields =
        [ ("type", J.str "delegation.context.append");
          ("delegation_item_id", J.str handoff_id) ]
      in
      let fields =
        match channel with
        | Some c -> fields @ [ ("channel", J.str (channel_to_string c)) ]
        | None -> fields
      in
      outbound_json
        (fields
        @ [ ( "content",
              J.arr
                [ J.obj
                    [ ("type", J.str "input_text"); ("text", J.str output_text) ]
                ] ) ])
  | Realtime_v2 ->
      invalid_arg "realtime v2 does not send conversation handoff output"

let standalone_handoff_message parser ~handoff_id ~output_text ~channel =
  match parser with
  | Frameless_bidi ->
      conversation_item_create_message parser ~text:output_text ~role:User_role
        ~channel
  | _ ->
      conversation_handoff_append_message parser ~handoff_id ~output_text ~channel

let conversation_function_call_output_message parser ~call_id ~output_text
    ~channel =
  match parser with
  | V1 ->
      conversation_handoff_append_message parser ~handoff_id:call_id
        ~output_text:(agent_final_message_prefix ^ output_text) ~channel
  | Frameless_bidi ->
      conversation_handoff_append_message parser ~handoff_id:call_id ~output_text
        ~channel
  | Realtime_v2 ->
      outbound_json
        [ ("type", J.str "conversation.item.create");
          ( "item",
            J.obj
              [ ("type", J.str "function_call_output");
                ("call_id", J.str call_id);
                ("output", J.str output_text) ] ) ]

let session_update_message config =
  let config =
    {
      config with
      session_mode = normalized_session_mode config.event_parser config.session_mode;
    }
  in
  outbound_json
    [ ("type", J.str "session.update");
      ("session", session_update_session_json config) ]

(* context_append_chunks: 500-byte UTF-8-boundary chunks *)
let context_append_chunks text =
  if String.length text <= context_append_max_bytes then [ text ]
  else
    let is_boundary i =
      i >= String.length text
      || (Char.code text.[i] land 0xc0) <> 0x80
    in
    let rec go start acc =
      if start >= String.length text then List.rev acc
      else
        let end_ = ref (min (start + context_append_max_bytes) (String.length text)) in
        while !end_ > start && not (is_boundary !end_) do
          decr end_
        done;
        go !end_ (String.sub text start (!end_ - start) :: acc)
    in
    go 0 []

(* sideband bounds *)
let sideband_validate_outgoing text =
  if String.length text > sideband_max_message_bytes then
    Error "sideband message too large"
  else Ok text

let sideband_accept_incoming text =
  String.length text <= sideband_max_message_bytes

(* ---------- transcript state (methods.rs) ---------- *)

type transcript_state = {
  mutable entries : transcript_entry list;
  mutable current_role : string option;
  mutable current_text : string;
}

let transcript_state_create () =
  { entries = []; current_role = None; current_text = "" }

let transcript_flush state =
  match state.current_role with
  | Some role when state.current_text <> "" ->
      state.entries <-
        state.entries @ [ { role; text = state.current_text } ];
      state.current_role <- None;
      state.current_text <- ""
  | _ ->
      state.current_role <- None;
      state.current_text <- ""

let transcript_apply_delta state role delta =
  (match state.current_role with
   | Some current when current <> role -> transcript_flush state
   | _ -> ());
  state.current_role <- Some role;
  state.current_text <- state.current_text ^ delta

let transcript_apply_done state role text =
  (match state.current_role with
   | Some current when current <> role -> transcript_flush state
   | _ -> ());
  state.current_role <- Some role;
  state.current_text <- text;
  transcript_flush state

let transcript_update state event =
  match event with
  | Input_transcript_delta delta -> transcript_apply_delta state "user" delta
  | Output_transcript_delta delta ->
      transcript_apply_delta state "assistant" delta
  | Input_transcript_done text -> transcript_apply_done state "user" text
  | Output_transcript_done text -> transcript_apply_done state "assistant" text
  | _ -> ()

let transcript_take_entries state =
  transcript_flush state;
  let entries = state.entries in
  state.entries <- [];
  entries

(* ---------- realtime_call.rs ---------- *)

let multipart_boundary = "codex-realtime-call-boundary"
let multipart_content_type =
  "multipart/form-data; boundary=codex-realtime-call-boundary"
let local_voice_timeout_seconds = 20

type call_response = { sdp : string; call_id : string }

let uses_backend_request_shape base_url =
  let rec contains i =
    i + 12 <= String.length base_url
    && (String.sub base_url i 12 = "/backend-api" || contains (i + 1))
  in
  contains 0

let call_path_for_session ~base_url parser =
  if uses_backend_request_shape base_url then "realtime/calls"
  else
    match parser with Frameless_bidi -> "live" | V1 | Realtime_v2 -> "realtime/calls"

let append_query_pair url key value =
  url ^ (if String.contains url '?' then "&" else "?") ^ key ^ "=" ^ value

let configure_call_url url parser backend_shape =
  if parser = V1 || (backend_shape && parser = Frameless_bidi) then
    append_query_pair (append_query_pair url "intent" "quicksilver") "architecture"
      "avas"
  else url

let validate_avas_session_config config =
  if config.event_parser = Realtime_v2 then
    Error "AVAS realtime calls require realtime v1 or v3"
  else Ok ()

let is_call_id_segment segment =
  if U.starts_with ~prefix:"rtc_" segment && String.length segment > 4 then true
  else if String.length segment <> 36 then false
  else
    let ok = ref true in
    String.iteri
      (fun i c ->
        if List.mem i [ 8; 13; 18; 23 ] then (if c <> '-' then ok := false)
        else if
          not
            ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
             || (c >= 'A' && c <= 'F'))
        then ok := false)
      segment;
    !ok

let call_id_from_location headers =
  match
    List.find_map
      (fun (k, v) ->
        if String.lowercase_ascii k = "location" then Some v else None)
      headers
  with
  | None -> Error "realtime call response missing Location"
  | Some location ->
      let path =
        match String.index_opt location '?' with
        | Some i -> String.sub location 0 i
        | None -> location
      in
      let segments = String.split_on_char '/' path in
      (match
         List.find_opt is_call_id_segment (List.rev segments)
       with
       | Some id -> Ok id
       | None -> Error "realtime call Location does not contain a call id")

let join_url base path =
  U.trim_end_matches '/' base ^ "/" ^ path

let create_call ~send ~base_url ~auth_headers ~extra_headers ~sdp =
  let url = join_url base_url "realtime/calls" in
  match
    send
      {
        T.meth = "POST";
        url;
        headers =
          auth_headers @ extra_headers
          @ [ ("content-type", "application/sdp") ];
        body = Some sdp;
      }
  with
  | Error e -> Error e
  | Ok resp -> (
      match call_id_from_location resp.T.headers with
      | Ok call_id -> Ok { sdp = resp.T.body; call_id }
      | Error e -> Error e)

let create_call_with_session ~send ~base_url ~auth_headers ~extra_headers ~sdp
    ~session_config =
  match validate_avas_session_config session_config with
  | Error e -> Error e
  | Ok () ->
      let parser = session_config.event_parser in
      let backend_shape = uses_backend_request_shape base_url in
      let path = call_path_for_session ~base_url parser in
      let session = session_update_session_json session_config in
      let session =
        match session with
        | J.Obj fields -> J.obj (List.remove_assoc "id" fields)
        | other -> other
      in
      let url =
        configure_call_url (join_url base_url path) parser backend_shape
      in
      if backend_shape then
        let body =
          J.to_string (J.obj [ ("sdp", J.str sdp); ("session", session) ])
        in
        match
          send
            {
              T.meth = "POST";
              url;
              headers =
                auth_headers @ extra_headers
                @ [ ("content-type", "application/json") ];
              body = Some body;
            }
        with
        | Error e -> Error e
        | Ok resp -> (
            match call_id_from_location resp.T.headers with
            | Ok call_id -> Ok { sdp = resp.T.body; call_id }
            | Error e -> Error e)
      else
        let body =
          Printf.sprintf
            "--%s\r\nContent-Disposition: form-data; name=\"sdp\"\r\n\
             Content-Type: application/sdp\r\n\r\n%s\r\n--%s\r\n\
             Content-Disposition: form-data; name=\"session\"\r\n\
             Content-Type: application/json\r\n\r\n%s\r\n--%s--\r\n"
            multipart_boundary sdp multipart_boundary (J.to_string session)
            multipart_boundary
        in
        match
          send
            {
              T.meth = "POST";
              url;
              headers =
                auth_headers @ extra_headers
                @ [ ("content-type", multipart_content_type) ];
              body = Some body;
            }
        with
        | Error e -> Error e
        | Ok resp -> (
            match call_id_from_location resp.T.headers with
            | Ok call_id -> Ok { sdp = resp.T.body; call_id }
            | Error e -> Error e)

let decode_local_voice_answer body =
  let invalid = Error "Invalid voice call answer" in
  match J.of_string body with
  | Error _ -> invalid
  | Ok answer -> (
      let transport = J.get "transport" answer in
      let transport_type =
        Option.bind transport (fun t -> J.get_string "type" t)
      in
      if transport_type <> Some "webrtc" then invalid
      else
        match (J.get_string "call_id" answer, transport) with
        | Some call_id, Some transport ->
            let suffix_ok =
              U.starts_with ~prefix:"live_" call_id
              && String.length call_id > 5
              && String.length call_id <= 256
              && String.for_all
                   (fun c ->
                     (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                     || (c >= '0' && c <= '9') || c = '_' || c = '-')
                   call_id
            in
            (match J.get_string "sdp" transport with
             | Some sdp
               when suffix_ok && String.trim sdp <> ""
                    && String.length sdp <= 64 * 1024 ->
                 Ok { sdp; call_id }
             | _ -> invalid)
        | _ -> invalid)

let create_local_voice ~send ~base_url ~auth_headers ~extra_headers ~sdp
    ~thread_id ~model =
  let body =
    J.to_string
      (J.obj
         [ ( "app",
             J.obj
               [ ("product", J.str "codex");
                 ("execution_variant", J.str "local");
                 ("thread_id", J.str thread_id);
                 ("model", J.str model) ] );
           ( "transport",
             J.obj [ ("type", J.str "webrtc"); ("sdp", J.str sdp) ] ) ])
  in
  match
    send
      {
        T.meth = "POST";
        url = join_url base_url "voice/connections";
        headers =
          auth_headers @ extra_headers
          @ [ ("content-type", "application/json") ];
        body = Some body;
      }
  with
  | Error msg ->
      if
        let lower = String.lowercase_ascii msg in
        String.length lower >= 7
        && (let rec go i =
              i + 7 <= String.length lower
              && (String.sub lower i 7 = "timeout" || go (i + 1))
            in
            go 0)
      then Error "Voice call activation timed out"
      else Error "Voice call activation failed"
  | Ok resp -> decode_local_voice_answer resp.T.body

(* webrtc sideband URL (methods.rs connect_existing_call_sideband) *)
let webrtc_sideband_url ~base_url ~call_id =
  join_url base_url ("realtime/calls/" ^ call_id)
