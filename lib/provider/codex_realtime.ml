(* Realtime websocket protocol + WebRTC call creation.
   Upstream: codex-api/src/endpoint/realtime_call.rs,
   endpoint/realtime_websocket/{protocol,protocol_common,
   protocol_v1,protocol_v2,protocol_frameless_bidi,methods,
   methods_common,methods_v1,methods_v2,methods_frameless_bidi,
   methods/sideband}.rs; protocol RealtimeEvent/Voice types.
   Reuse: Codex_responses_websocket sqrequest --ws transport for socket sessions,
   Codex_transport for call creation. Audio capture/playback and
   the WebRTC peer connection itself are consumer-side (core/TUI),
   as upstream; SDP offer/answer exchange is here. *)

module J = Codex_json
module U = Codex_encoding_utilities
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
            | None -> Some (J.value_display error))
        | None -> None)
  in
  Option.map (fun m -> Error_event m) message

(* protocol_v1/v2 audio fields: Value::as_u64 then u32/u16
   try_from — negatives, fractions, exponents and values above
   the width are absent, never wrapped or masked. *)
let u32_field name parsed =
  match J.get name parsed with
  | Some v -> (
      match J.as_u64 v with
      | Some n when Int64.unsigned_compare n 4294967295L <= 0 ->
          Some (Int64.to_int n)
      | _ -> None)
  | None -> None

(* channels present-but-invalid does not fall back to
   num_channels: upstream .get("channels").or_else(...) picks
   the present value, then as_u64/u16 conversion decides. *)
let channels_field parsed =
  let raw =
    match J.get "channels" parsed with
    | Some _ as v -> v
    | None -> J.get "num_channels" parsed
  in
  match raw with
  | Some v -> (
      match J.as_u64 v with
      | Some n when Int64.unsigned_compare n 65535L <= 0 ->
          Some (Int64.to_int n)
      | _ -> None)
  | None -> None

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
              u32_field "sample_rate" parsed,
              channels_field parsed )
          with
          | Some data, Some sample_rate, Some num_channels ->
              Some
                (Audio_out
                   {
                     data;
                     sample_rate;
                     num_channels;
                     samples_per_channel = u32_field "samples_per_channel" parsed;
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
                  let trimmed = Codex_api_error.unicode_trim value in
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
                       Option.value (u32_field "sample_rate" parsed)
                         ~default:realtime_audio_sample_rate;
                     num_channels =
                       Option.value
                         (channels_field parsed)
                         ~default:default_audio_channels;
                     samples_per_channel = u32_field "samples_per_channel" parsed;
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

(* ActiveTranscriptState, frameless (V3) reconciliation: the two
   speakers interleave, so a delta or final updates that role's
   most recent entry in place instead of flushing the other
   speaker's partial utterance on every switch.  A completed
   utterance is sealed by its new-entry flag; an empty delta
   never reopens it. *)
type transcript_state = {
  mutable entries : transcript_entry list;
  mutable new_input_entry : bool;
  mutable new_output_entry : bool;
}

let transcript_state_create () =
  { entries = []; new_input_entry = false; new_output_entry = false }

let transcript_flush _state = ()

let transcript_update_entry state role update =
  let rec go = function
    | [] -> None
    | entry :: rest -> (
        match go rest with
        | Some entries -> Some (entry :: entries)
        | None ->
            if entry.role = role then
              Some ({ entry with text = update entry.text } :: rest)
            else None)
  in
  match go state.entries with
  | Some entries ->
      state.entries <- entries;
      true
  | None -> false

let transcript_apply_delta state role delta =
  if delta <> "" then begin
    let force_new =
      if role = "user" then state.new_input_entry else state.new_output_entry
    in
    let appended =
      (not force_new)
      && transcript_update_entry state role (fun text -> text ^ delta)
    in
    if not appended then
      state.entries <- state.entries @ [ { role; text = delta } ];
    if role = "user" then state.new_input_entry <- false
    else state.new_output_entry <- false
  end

let transcript_apply_done state role text =
  if text <> "" then begin
    let force_new =
      if role = "user" then state.new_input_entry else state.new_output_entry
    in
    let applied =
      (not force_new)
      && transcript_update_entry state role (fun existing ->
             (* a delayed final preserves accumulated speech unless
                the final extends it *)
             if
               String.length text >= String.length existing
               && String.sub text 0 (String.length existing) = existing
             then text
             else existing)
    in
    if not applied then
      state.entries <- state.entries @ [ { role; text } ]
  end;
  if role = "user" then state.new_input_entry <- true
  else state.new_output_entry <- true

let transcript_update state event =
  match event with
  | Input_audio_speech_started _ -> state.new_input_entry <- true
  | Input_transcript_delta delta -> transcript_apply_delta state "user" delta
  | Output_transcript_delta delta ->
      transcript_apply_delta state "assistant" delta
  | Input_transcript_done text -> transcript_apply_done state "user" text
  | Output_transcript_done text -> transcript_apply_done state "assistant" text
  | Handoff_requested handoff ->
      let input = String.trim handoff.input_transcript in
      if
        input <> ""
        && not
             (List.exists
                (fun entry ->
                  entry.role = "user" && String.trim entry.text = input)
                state.entries)
      then state.entries <- state.entries @ [ { role = "user"; text = input } ];
      state.new_input_entry <- true;
      state.new_output_entry <- true
  | Response_created _ -> state.new_output_entry <- true
  | _ -> ()

let transcript_take_entries state =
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

(* webrtc sideband URL (methods.rs websocket_url_from_api_url_
   for_call, legacy parser arm): normalize to the realtime path
   and join by call_id query pair, not a calls/<id> path. *)
let webrtc_sideband_url ~base_url ~call_id =
  let base =
    let swap from_prefix to_prefix =
      let n = String.length from_prefix in
      if String.length base_url >= n && String.sub base_url 0 n = from_prefix
      then to_prefix ^ String.sub base_url n (String.length base_url - n)
      else base_url
    in
    swap "http://" "ws://" |> fun u ->
    if u = base_url then swap "https://" "wss://" else u
  in
  let base = U.trim_end_matches '/' base in
  let base =
    if U.ends_with ~suffix:"/realtime" base then base
    else if U.ends_with ~suffix:"/v1" base then base ^ "/realtime"
    else base ^ "/v1/realtime"
  in
  append_query_pair base "call_id" call_id

(* ---------- realtime session semantics ----------
   Upstream: protocol/src/realtime.rs (RealtimeItem),
   core/src/realtime_conversation.rs (constants, lifecycle
   errors, response-create queue, build_realtime_session_
   config validation, prefix/backend-output shaping),
   core/src/realtime_context.rs (token budget truncation).
   Reuse: Codex_turn_assembly approx_token_count (4 bytes per
   token); socket/media stay consumer-side as upstream. *)

let audio_in_queue_capacity = 256
let text_in_queue_capacity = 64
let handoff_out_queue_capacity = 64
let output_events_queue_capacity = 256
let realtime_startup_context_token_budget = 5_300
let realtime_assistant_output_token_budget = 1_000
let realtime_reasoning_status_max_bytes = 256
let realtime_initial_items_max_count = 128
let realtime_initial_items_max_tokens = 8_192
let realtime_mode_instructions_max_tokens = 8_192
let handoff_stream_flush_interval_ms = 200
let realtime_hangup_timeout_seconds = 30
let handoff_stream_truncation_marker = "\n\xe2\x80\xa6output truncated\xe2\x80\xa6\n"
let standalone_handoff_id = "codex"
let default_realtime_model = "gpt-realtime-1.5"
let default_frameless_realtime_model = "gpt-live-1.1-codex"
let realtime_user_text_prefix = "[USER] "
let realtime_backend_text_prefix = "[BACKEND] "

let realtime_v2_handoff_complete_acknowledgement =
  "Background agent finished. Use the preceding [BACKEND] messages as the result."

let realtime_v2_steer_acknowledgement =
  "This was sent to steer the previous background agent task."

let realtime_active_response_error_prefix =
  "Conversation already has an active response in progress:"

let realtime_session_ended_handoff_instruction =
  "The user just ended their realtime session. Here is the remaining \
   handoff/transcript tail. You probably do not have to do anything; \
   acknowledge the handoff unless the transcript itself asks for something."

let history_recovery_required = "history_recovery_required"

let history_recovery_message =
  "realtime history recovery required; reload the thread before continuing"

let realtime_busy_message =
  "realtime session is temporarily unavailable; retry the operation"

type recovery_action = Recovery_retry | Recovery_reload | Recovery_reject

type realtime_lifecycle_error =
  | Lifecycle_store_retryable of string
  | Lifecycle_store of string
  | Lifecycle_invalid of string
  | Lifecycle_uncertain of string

(* RealtimeLifecycleError::into_reply *)
let realtime_lifecycle_reply = function
  | Lifecycle_store_retryable message -> (Recovery_retry, message)
  | Lifecycle_store message ->
      (Recovery_reload, history_recovery_message ^ ": " ^ message)
  | Lifecycle_invalid message -> (Recovery_reject, message)
  | Lifecycle_uncertain cause ->
      (Recovery_reload, history_recovery_message ^ ": " ^ cause)

type realtime_conversation_end =
  | End_requested
  | End_transport_closed
  | End_error

type realtime_session_kind = Session_v1 | Session_v2

(* ---------- RealtimeItem (protocol/src/realtime.rs) ---------- *)

type realtime_transcript_role = Transcript_user | Transcript_assistant

let realtime_transcript_role_to_string = function
  | Transcript_user -> "user"
  | Transcript_assistant -> "assistant"

type bem_item_presentation =
  | Bem_whole_item
  | Bem_inline_markdown
  | Bem_inline_visualization of int

let bem_item_presentation_to_json = function
  | Bem_whole_item -> J.obj [ ("type", J.str "whole_item") ]
  | Bem_inline_markdown -> J.obj [ ("type", J.str "inline_markdown") ]
  | Bem_inline_visualization index ->
      J.obj [ ("type", J.str "inline_visualization"); ("index", J.int index) ]

type realtime_item_content =
  | Realtime_session_started
  | Realtime_frame of { frame_role : realtime_transcript_role; frame_text : string }
  | Realtime_transcript_segment of {
      segment_role : realtime_transcript_role;
      segment_text : string;
    }
  | Bem_item_promoted of {
      promoted_turn_id : string;
      promoted_item_id : string;
      promoted_presentation : bem_item_presentation;
    }
  | Realtime_session_closed of {
      closed_outcome : string;
      closed_final_frame_sequence : int64 option;
    }
  | Turn_input_accepted of {
      accepted_handoff_id : string;
      accepted_turn_id : string;
      accepted_mode : string;
      accepted_source_event_ids : string list;
      accepted_input_item_id : string;
      accepted_input : string;
    }
  | Session_input_saved of {
      saved_reason : string;
      saved_source_event_ids : string list;
      saved_input_item_id : string;
      saved_input : string;
    }

type realtime_item = {
  realtime_item_id : string;
  realtime_session_id : string;
  realtime_observed_at_ms : int64 option;
  realtime_content : realtime_item_content;
}

let realtime_item_content_fields = function
  | Realtime_session_started -> [ ("type", J.str "realtime_session_started") ]
  | Realtime_frame { frame_role; frame_text } ->
      [
        ("type", J.str "frame");
        ( "channels",
          J.obj
            [
              ( "voice_transcript",
                J.obj
                  [
                    ( "role",
                      J.str (realtime_transcript_role_to_string frame_role) );
                    ("text", J.str frame_text);
                  ] );
            ] );
      ]
  | Realtime_transcript_segment { segment_role; segment_text } ->
      [
        ("type", J.str "transcript_segment");
        ("role", J.str (realtime_transcript_role_to_string segment_role));
        ("text", J.str segment_text);
      ]
  | Bem_item_promoted { promoted_turn_id; promoted_item_id; promoted_presentation } ->
      [
        ("type", J.str "bem_item_promoted");
        ("turn_id", J.str promoted_turn_id);
        ("item_id", J.str promoted_item_id);
        ("presentation", bem_item_presentation_to_json promoted_presentation);
      ]
  | Realtime_session_closed { closed_outcome; closed_final_frame_sequence } ->
      [ ("type", J.str "realtime_session_closed"); ("outcome", J.str closed_outcome) ]
      @ (match closed_final_frame_sequence with
         | Some sequence -> [ ("final_frame_sequence", J.int64 sequence) ]
         | None -> [])
  | Turn_input_accepted
      {
        accepted_handoff_id;
        accepted_turn_id;
        accepted_mode;
        accepted_source_event_ids;
        accepted_input_item_id;
        accepted_input;
      } ->
      [
        ("type", J.str "turn_input_accepted");
        ("handoff_id", J.str accepted_handoff_id);
        ("turn_id", J.str accepted_turn_id);
        ("mode", J.str accepted_mode);
        ( "source_event_ids",
          J.arr (List.map J.str accepted_source_event_ids) );
        ("input_item_id", J.str accepted_input_item_id);
        ("input", J.str accepted_input);
      ]
  | Session_input_saved
      { saved_reason; saved_source_event_ids; saved_input_item_id; saved_input } ->
      [
        ("type", J.str "session_input_saved");
        ("reason", J.str saved_reason);
        ("source_event_ids", J.arr (List.map J.str saved_source_event_ids));
        ("input_item_id", J.str saved_input_item_id);
        ("input", J.str saved_input);
      ]

let realtime_item_to_json item =
  let fields =
    [
      ("id", J.str item.realtime_item_id);
      ("realtime_session_id", J.str item.realtime_session_id);
    ]
  in
  let fields =
    match item.realtime_observed_at_ms with
    | Some ms -> fields @ [ ("observed_at_ms", J.int64 ms) ]
    | None -> fields
  in
  J.obj (fields @ realtime_item_content_fields item.realtime_content)

let realtime_session_closed items =
  List.exists
    (fun item ->
      match item.realtime_content with
      | Realtime_session_closed _ -> true
      | _ -> false)
    items

(* ---------- response-create queue ---------- *)

type response_create_queue = {
  mutable queue_active_default_response : bool;
  mutable queue_pending_create : bool;
}

let response_create_queue_create () =
  { queue_active_default_response = false; queue_pending_create = false }

type response_create_action = Send_create_now | Defer_create | No_create

(* request_create: active response defers *)
let response_create_request queue =
  if queue.queue_active_default_response then begin
    queue.queue_pending_create <- true;
    Defer_create
  end
  else Send_create_now

let response_create_mark_started queue =
  queue.queue_active_default_response <- true

(* mark_finished: flush a pending create *)
let response_create_mark_finished queue =
  queue.queue_active_default_response <- false;
  if not queue.queue_pending_create then No_create
  else begin
    queue.queue_pending_create <- false;
    Send_create_now
  end

(* send_create_now outcome: an active-response race defers
   instead of failing; success marks active. *)
let response_create_send_outcome queue result =
  match result with
  | Ok () ->
      queue.queue_active_default_response <- true;
      Ok ()
  | Error message
    when U.starts_with ~prefix:realtime_active_response_error_prefix message ->
      queue.queue_active_default_response <- true;
      queue.queue_pending_create <- true;
      Ok ()
  | Error message -> Error message

(* ---------- text shaping ---------- *)

let approx_token_count text = (String.length text + 3) / 4

(* truncate_text Tokens policy shape: keep head+tail around
   the truncation marker within the byte budget. *)
let truncate_text_to_tokens text budget_tokens =
  let budget_bytes = budget_tokens * 4 in
  if String.length text <= budget_bytes then text
  else if budget_tokens = 0 then ""
  else begin
    let marker = handoff_stream_truncation_marker in
    if budget_bytes <= String.length marker then
      U.utf8_take_chars budget_tokens text
    else begin
      let keep = budget_bytes - String.length marker in
      let head_bytes = keep / 2 and tail_bytes = keep - (keep / 2) in
      let head = String.sub text 0 head_bytes in
      let tail =
        String.sub text (String.length text - tail_bytes) tail_bytes
      in
      U.utf8_lossy head ^ marker ^ U.utf8_lossy tail
    end
  end

(* truncate_realtime_text_to_token_budget: tighten until the
   rendered candidate itself fits. *)
let truncate_realtime_text_to_token_budget text budget_tokens =
  let rec go budget =
    let candidate = truncate_text_to_tokens text budget in
    if approx_token_count candidate <= budget_tokens then candidate
    else
      let excess = approx_token_count candidate - budget_tokens in
      let next = budget - max excess 1 in
      if next <= 0 then truncate_text_to_tokens text 0 else go next
  in
  go budget_tokens

let prefix_realtime_text text prefix session_kind =
  if session_kind <> Session_v2 || text = "" || U.starts_with ~prefix text then
    text
  else prefix ^ text

let realtime_backend_output output_text session_kind =
  truncate_realtime_text_to_token_budget
    (prefix_realtime_text output_text realtime_backend_text_prefix session_kind)
    realtime_assistant_output_token_budget

let realtime_backend_item text prefix =
  let text =
    match prefix with
    | Some prefix when prefix <> "" -> prefix ^ "\n\n" ^ text
    | _ -> text
  in
  truncate_realtime_text_to_token_budget text
    realtime_assistant_output_token_budget

let take_last_bytes_at_char_boundary text max_bytes =
  if String.length text <= max_bytes then text
  else begin
    let start = String.length text - max_bytes in
    let rec advance i =
      if i < String.length text && Char.code text.[i] >= 0x80
         && Char.code text.[i] <= 0xbf
      then advance (i + 1)
      else i
    in
    let start = advance start in
    String.sub text start (String.length text - start)
  end

(* ---------- build_realtime_session_config validation ---------- *)

type realtime_ws_version = Ws_v1 | Ws_v2 | Ws_v3

let realtime_event_parser_of_version = function
  | Ws_v1 -> V1
  | Ws_v2 -> Realtime_v2
  | Ws_v3 -> Frameless_bidi

let realtime_default_model_of_version = function
  | Ws_v1 | Ws_v2 -> default_realtime_model
  | Ws_v3 -> default_frameless_realtime_model

let validate_avas_webrtc_start ~version ~session_mode =
  if version = Ws_v2 then
    Error "AVAS realtime calls require realtime v1 or v3"
  else if session_mode <> Conversational then
    Error "AVAS realtime calls require conversational realtime"
  else Ok ()

(* Validation + shaping decisions of build_realtime_session_
   config, with session/config values injected. *)
let build_realtime_session_config_decision ~version ~output_modality
    ~start_instructions ~end_instructions ~prompt ~backend_prompt
    ~include_startup_context ~startup_context ~initial_item_texts ~model
    ~config_model ~session_mode =
  let instruction_error =
    List.find_map
      (fun (name, instructions) ->
        match instructions with
        | Some text
          when approx_token_count text
               > realtime_mode_instructions_max_tokens ->
            Some
              (Printf.sprintf "%s must not exceed %d estimated tokens" name
                 realtime_mode_instructions_max_tokens)
        | _ -> None)
      [
        ("realtime start instructions", start_instructions);
        ("realtime end instructions", end_instructions);
      ]
  in
  match instruction_error with
  | Some error -> Error error
  | None ->
      let prompt =
        match (prompt, backend_prompt) with
        | Some prompt, _ -> prompt
        | None, Some backend -> backend
        | None, None -> ""
      in
      let startup_context =
        if include_startup_context then
          Option.value startup_context ~default:""
        else ""
      in
      let instructions =
        match (prompt = "", startup_context = "") with
        | true, true -> ""
        | true, false -> startup_context
        | false, true -> prompt
        | false, false -> prompt ^ "\n\n" ^ startup_context
      in
      if version <> Ws_v3 && initial_item_texts <> [] then
        Error "initial realtime items require realtime v3"
      else if List.length initial_item_texts > realtime_initial_items_max_count
      then
        Error
          (Printf.sprintf
             "initial realtime items must contain no more than %d items"
             realtime_initial_items_max_count)
      else if
        List.exists
          (fun text ->
            approx_token_count text > realtime_initial_items_max_tokens)
          initial_item_texts
      then
        Error
          (Printf.sprintf
             "each initial realtime item must not exceed %d estimated tokens"
             realtime_initial_items_max_tokens)
      else if
        List.fold_left
          (fun total text -> total + approx_token_count text)
          0 initial_item_texts
        > realtime_initial_items_max_tokens
      then
        Error
          (Printf.sprintf
             "initial realtime items must not exceed %d estimated tokens in total"
             realtime_initial_items_max_tokens)
      else if version <> Ws_v2 && output_modality = Text_modality then
        Error "text realtime output modality requires realtime v2"
      else
        let model =
          match model with
          | Some _ as m -> m
          | None -> (
              match config_model with
              | Some _ as m -> m
              | None -> Some (realtime_default_model_of_version version))
        in
        Ok
          {
            instructions;
            initial_items = [];
            delegation_ack_filler = None;
            model;
            session_id = None;
            event_parser = realtime_event_parser_of_version version;
            session_mode;
            output_modality;
          }
