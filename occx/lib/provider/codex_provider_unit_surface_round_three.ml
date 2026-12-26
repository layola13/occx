(* Provider unit-test surface, round three registry.
   Semantic 1:1 pins for the codex-api realtime websocket
   methods cluster (51 upstream cases at 52baeae) beyond the
   257 cases registered in UNIT-TEST-VERDICT.md (denominator
   1,254).  Lion four-class split: pure semantic 43 (v1/v2
   event parsing 26, sideband-ended + handshake mapping 2,
   header merge 1, websocket URL shaping 13, v1-transcription
   session shape 1), mock IO 4 (transcript tail/reconnect via
   in-process message channel 2, v2/transcription session
   update shape via production outbound shaping 2), blocked 4
   (writer policy failure, termination classification, mock
   websocket e2e, send-does-not-block: async socket timing,
   registered in the verdict, not pinned here), implementation
   detail 0.  Every probe drives production entry points
   (parse_realtime_event, events_next_event/take_transcript_
   tail, websocket_url_from_api_url(_for_call),
   client_webrtc_sideband_url, merge_request_headers,
   session_update_message) with synthetic values only.
   Negative rows are permanent: malformed/unknown payloads,
   missing audio shape fields, dot-only call ids, call-id
   path traversal encoding, intent override ignored. *)

module RT = Codex_realtime
module X = Codex_provider_realtime_websocket_execution_semantics
module B = Codex_provider_api_endpoint_execution_semantics
module R = Codex_retry
module J = Codex_json

let registry_count = 47

let parse parser payload = RT.parse_realtime_event parser payload

(* ---------- v1 event parsing (13, pure semantic) ---------- *)

let v1_probes =
  [
    ( "parse_session_updated_event",
      parse RT.V1
        {|{"type":"session.updated","session":{"id":"sess_123","instructions":"backend prompt"}}|}
      = Some
          (RT.Session_updated
             {
               realtime_session_id = "sess_123";
               instructions = Some "backend prompt";
             })
      (* negative: malformed and unknown payloads parse to None *)
      && parse RT.V1 "not json" = None
      && parse RT.V1 {|{"type":"private-fixture"}|} = None
      && parse RT.V1 {|{"type":"session.updated","session":{}}|} = None );
    ( "parse_audio_delta_event",
      parse RT.V1
        {|{"type":"conversation.output_audio.delta","delta":"AAA=","sample_rate":48000,"channels":1,"samples_per_channel":960}|}
      = Some
          (RT.Audio_out
             {
               RT.data = "AAA=";
               sample_rate = 48000;
               num_channels = 1;
               samples_per_channel = Some 960;
               item_id = None;
             })
      (* negative: v1 audio without sample_rate/channels is dropped,
         never defaulted *)
      && parse RT.V1
           {|{"type":"conversation.output_audio.delta","delta":"AAA="}|}
         = None );
    ( "parse_conversation_item_added_event",
      match
        parse RT.V1
          {|{"type":"conversation.item.added","item":{"type":"message","seq":7}}|}
      with
      | Some (RT.Conversation_item_added item) ->
          J.get_string "type" item = Some "message"
      | _ -> false );
    ( "parse_conversation_item_done_event",
      parse RT.V1
        {|{"type":"conversation.item.done","item":{"id":"item_123","type":"message"}}|}
      = Some (RT.Conversation_item_done "item_123") );
    ( "parse_handoff_requested_event",
      parse RT.V1
        {|{"type":"conversation.handoff.requested","handoff_id":"handoff_123","item_id":"item_123","input_transcript":"delegate this"}|}
      = Some
          (RT.Handoff_requested
             {
               RT.handoff_id = "handoff_123";
               handoff_item_id = "item_123";
               input_transcript = "delegate this";
               active_transcript = [];
             }) );
    ( "parse_input_transcript_delta_event",
      parse RT.V1
        {|{"type":"conversation.input_transcript.delta","delta":"hello "}|}
      = Some (RT.Input_transcript_delta "hello ") );
    ( "parse_v1_input_audio_transcription_delta_event",
      parse RT.V1
        {|{"type":"conversation.item.input_audio_transcription.delta","item_id":"item_input_1","content_index":0,"delta":"hello"}|}
      = Some (RT.Input_transcript_delta "hello") );
    ( "parse_v1_input_audio_transcription_completed_event",
      parse RT.V1
        {|{"type":"conversation.item.input_audio_transcription.completed","item_id":"item_input_1","content_index":0,"transcript":"hello world"}|}
      = Some (RT.Input_transcript_done "hello world") );
    ( "parse_v1_input_transcript_turn_marked_event",
      parse RT.V1
        {|{"type":"conversation.input_transcript.turn_marked","transcript":"hello realtime"}|}
      = Some (RT.Input_transcript_done "hello realtime") );
    ( "parse_output_transcript_delta_event",
      parse RT.V1
        {|{"type":"conversation.output_transcript.delta","delta":"hi"}|}
      = Some (RT.Output_transcript_delta "hi") );
    ( "parse_v1_output_audio_transcript_delta_event",
      parse RT.V1
        {|{"type":"response.output_audio_transcript.delta","delta":"hi"}|}
      = Some (RT.Output_transcript_delta "hi") );
    ( "parse_v1_output_audio_transcript_done_event",
      parse RT.V1
        {|{"type":"response.output_audio_transcript.done","transcript":"hi there"}|}
      = Some (RT.Output_transcript_done "hi there") );
    ( "parse_v1_item_done_output_text_event",
      parse RT.V1
        {|{"type":"conversation.item.done","item":{"id":"item_output_1","type":"message","role":"assistant","content":[{"type":"output_text","text":"hello"},{"type":"output_text","text":" world"}]}}|}
      = Some (RT.Conversation_item_done "item_output_1") );
  ]

(* ---------- v2 event parsing (13, pure semantic) ---------- *)

let v2_probes =
  [
    ( "parse_realtime_v2_handoff_tool_call_event",
      parse RT.Realtime_v2
        {|{"type":"conversation.item.done","item":{"id":"item_123","type":"function_call","name":"background_agent","call_id":"call_123","arguments":"{\"prompt\":\"delegate this\"}"}}|}
      = Some
          (RT.Handoff_requested
             {
               RT.handoff_id = "call_123";
               handoff_item_id = "item_123";
               input_transcript = "delegate this";
               active_transcript = [];
             }) );
    ( "parse_realtime_v2_noop_tool_call_event",
      parse RT.Realtime_v2
        {|{"type":"conversation.item.done","item":{"id":"item_silent","type":"function_call","name":"remain_silent","call_id":"call_silent","arguments":"{}"}}|}
      = Some
          (RT.Noop_requested
             { call_id = "call_silent"; item_id = "item_silent" }) );
    ( "parse_realtime_v2_input_audio_transcription_delta_event",
      parse RT.Realtime_v2
        {|{"type":"conversation.item.input_audio_transcription.delta","item_id":"item_input_1","content_index":0,"delta":"hello"}|}
      = Some (RT.Input_transcript_delta "hello") );
    ( "parse_realtime_v2_output_audio_transcript_done_event",
      parse RT.Realtime_v2
        {|{"type":"response.output_audio_transcript.done","transcript":"hello there"}|}
      = Some (RT.Output_transcript_done "hello there") );
    ( "parse_realtime_v2_output_text_done_event",
      parse RT.Realtime_v2
        {|{"type":"response.output_text.done","text":"hello there"}|}
      = Some (RT.Output_transcript_done "hello there") );
    ( "parse_realtime_v2_conversation_item_created_event",
      match
        parse RT.Realtime_v2
          {|{"type":"conversation.item.created","item":{"type":"message","role":"user"}}|}
      with
      | Some (RT.Conversation_item_added item) ->
          J.get_string "role" item = Some "user"
      | _ -> false );
    ( "parse_realtime_v2_item_done_output_text_event",
      parse RT.Realtime_v2
        {|{"type":"conversation.item.done","item":{"id":"item_output_1","type":"message","role":"assistant","content":[{"type":"output_text","text":"hello"},{"type":"output_text","text":" world"}]}}|}
      = Some (RT.Conversation_item_done "item_output_1") );
    ( "parse_realtime_v2_output_audio_delta_defaults_audio_shape",
      parse RT.Realtime_v2
        {|{"type":"response.output_audio.delta","delta":"AQID"}|}
      = Some
          (RT.Audio_out
             {
               RT.data = "AQID";
               sample_rate = 24000;
               num_channels = 1;
               samples_per_channel = None;
               item_id = None;
             }) );
    ( "parse_realtime_v2_response_audio_delta_with_item_id",
      parse RT.Realtime_v2
        {|{"type":"response.audio.delta","delta":"AQID","item_id":"item_audio_1"}|}
      = Some
          (RT.Audio_out
             {
               RT.data = "AQID";
               sample_rate = 24000;
               num_channels = 1;
               samples_per_channel = None;
               item_id = Some "item_audio_1";
             }) );
    ( "parse_realtime_v2_speech_started_event",
      parse RT.Realtime_v2
        {|{"type":"input_audio_buffer.speech_started","item_id":"item_input_1"}|}
      = Some (RT.Input_audio_speech_started (Some "item_input_1")) );
    ( "parse_realtime_v2_response_cancelled_event",
      parse RT.Realtime_v2
        {|{"type":"response.cancelled","response":{"id":"resp_cancelled_1"}}|}
      = Some (RT.Response_cancelled (Some "resp_cancelled_1")) );
    ( "parse_realtime_v2_response_done_event",
      (* a background_agent call inside response.done output does
         not become a handoff; response id absent stays None *)
      parse RT.Realtime_v2
        {|{"type":"response.done","response":{"output":[{"id":"item_123","type":"function_call","name":"background_agent","call_id":"call_123","arguments":"{\"prompt\":\"delegate from done\"}"}]}}|}
      = Some (RT.Response_done None) );
    ( "parse_realtime_v2_response_created_event",
      parse RT.Realtime_v2
        {|{"type":"response.created","response":{"id":"resp_created_1"}}|}
      = Some (RT.Response_created (Some "resp_created_1")) );
  ]

(* ---------- transcript state (2, mock IO channel) ---------- *)

let make_events parser transcript_state =
  let rx_message = X.channel_create (Some 16) in
  let events : X.events =
    {
      X.rx_message;
      pending_events = Queue.create ();
      pending_mutex = Mutex.create ();
      events_transcript_state = transcript_state;
      events_parser = parser;
      events_is_closed = ref false;
    }
  in
  (rx_message, events)

let feed rx payload = ignore (X.channel_send rx (Ok (X.Ws_text payload)))

let entries pairs =
  List.map (fun (role, text) -> { RT.role; text }) pairs

let transcript_probes =
  [
    ( "takes_only_transcript_after_last_handoff_once",
      let rx, events = make_events RT.V1 (X.transcript_state_create ()) in
      let empty_first = X.events_take_transcript_tail events = [] in
      feed rx
        {|{"type":"conversation.input_transcript.delta","delta":"already handed off"}|};
      let _ = X.events_next_event events in
      feed rx
        {|{"type":"conversation.handoff.requested","handoff_id":"handoff_1","item_id":"item_1","input_transcript":"already handed off"}|};
      let handoff_ok =
        match X.events_next_event events with
        | Ok (Some (RT.Handoff_requested handoff)) ->
            handoff.RT.active_transcript
            = entries [ ("user", "already handed off") ]
        | _ -> false
      in
      feed rx
        {|{"type":"conversation.output_transcript.delta","delta":"tail"}|};
      let _ = X.events_next_event events in
      empty_first && handoff_ok
      && X.events_take_transcript_tail events
         = entries [ ("assistant", "tail") ]
      && X.events_take_transcript_tail events = [] );
    ( "transcript_state_survives_reconnect_and_reconciles_done",
      let state = X.transcript_state_create () in
      let rx1, first = make_events RT.Frameless_bidi state in
      feed rx1
        {|{"type":"input_transcript.added","item":{"text":"hello wor"}}|};
      let _ = X.events_next_event first in
      let rx2, second = make_events RT.Frameless_bidi state in
      feed rx2
        {|{"type":"turn.done","turn":{"role":"user","transcript":"hello world"}}|};
      let _ = X.events_next_event second in
      X.events_take_transcript_tail second
      = entries [ ("user", "hello world") ]
      && X.events_take_transcript_tail second = [] );
  ]

(* ---------- sideband / handshake / headers (3, pure) ---------- *)

let misc_probes =
  [
    ( "terminal_sideband_handshake_statuses_are_not_retryable",
      X.webrtc_sideband_session_ended
        (B.Api { status = 404; message = "session ended" })
      && X.webrtc_sideband_session_ended
           (B.Api { status = 410; message = "session ended" })
      && not
           (X.webrtc_sideband_session_ended
              (B.Api { status = 500; message = "retry" })) );
    ( "websocket_handshake_error_preserves_http_status",
      match X.map_realtime_websocket_connect_error (X.Ws_http 410) with
      | B.Api { status = 410; _ } -> true
      | _ -> false );
    ( "merge_request_headers_matches_http_precedence",
      let merged =
        X.merge_request_headers
          [ ("originator", "provider-originator"); ("x-priority", "provider") ]
          [ ("x-priority", "extra") ]
          [
            ("originator", "default-originator");
            ("x-priority", "default");
            ("x-default-only", "default-only");
          ]
      in
      List.assoc_opt "originator" merged = Some "provider-originator"
      && List.assoc_opt "x-priority" merged = Some "extra"
      && List.assoc_opt "x-default-only" merged = Some "default-only" );
  ]

(* ---------- websocket URL shaping (13, pure semantic) ---------- *)

let url base query model parser mode =
  X.websocket_url_from_api_url base query model parser mode

let url_call base parser mode call_id =
  X.websocket_url_from_api_url_for_call base None parser mode call_id

let url_probes =
  [
    ( "websocket_url_from_http_base_defaults_to_ws_path",
      url "http://127.0.0.1:8011" None None RT.V1 RT.Conversational
      = Ok "ws://127.0.0.1:8011/v1/realtime?intent=quicksilver" );
    ( "websocket_url_from_ws_base_defaults_to_ws_path",
      url "wss://example.com" None (Some "realtime-test-model") RT.V1
        RT.Conversational
      = Ok
          "wss://example.com/v1/realtime?intent=quicksilver&model=realtime-test-model" );
    ( "websocket_url_from_v1_base_appends_realtime_path",
      url "https://api.openai.com/v1" None (Some "snapshot") RT.V1
        RT.Conversational
      = Ok
          "wss://api.openai.com/v1/realtime?intent=quicksilver&model=snapshot" );
    ( "websocket_url_from_nested_v1_base_appends_realtime_path",
      url "https://example.com/openai/v1" None (Some "snapshot") RT.V1
        RT.Conversational
      = Ok
          "wss://example.com/openai/v1/realtime?intent=quicksilver&model=snapshot" );
    ( "websocket_url_preserves_existing_realtime_path_and_extra_query_params",
      url "https://example.com/v1/realtime?foo=bar"
        (Some [ ("trace", "1"); ("intent", "ignored") ])
        (Some "snapshot") RT.V1 RT.Conversational
      = Ok
          "wss://example.com/v1/realtime?foo=bar&intent=quicksilver&model=snapshot&trace=1" );
    ( "frameless_websocket_url_rewrites_existing_realtime_path",
      url "wss://example.com/v1/realtime?foo=bar" None (Some "snapshot")
        RT.Frameless_bidi RT.Conversational
      = Ok "wss://example.com/v1/live?foo=bar&model=snapshot" );
    ( "websocket_url_v1_ignores_transcription_mode",
      url "https://example.com" None None RT.V1 RT.Transcription
      = Ok "wss://example.com/v1/realtime?intent=quicksilver" );
    ( "websocket_url_omits_intent_for_realtime_v2_conversational_mode",
      url "https://example.com/v1/realtime?foo=bar"
        (Some [ ("trace", "1"); ("intent", "ignored") ])
        (Some "snapshot") RT.Realtime_v2 RT.Conversational
      = Ok "wss://example.com/v1/realtime?foo=bar&model=snapshot&trace=1" );
    ( "websocket_url_omits_intent_for_realtime_v2_transcription_mode",
      url "https://example.com" None None RT.Realtime_v2 RT.Transcription
      = Ok "wss://example.com/v1/realtime" );
    ( "websocket_url_for_call_id_joins_existing_realtime_session",
      url_call "https://api.openai.com/v1" RT.Realtime_v2 RT.Conversational
        "rtc_test"
      = Ok "wss://api.openai.com/v1/realtime?call_id=rtc_test" );
    ( "frameless_websocket_url_encodes_call_id_as_one_path_segment",
      (* negative: traversal call id stays one encoded segment *)
      url_call "https://example.com/proxy/v1/live?trace=1" RT.Frameless_bidi
        RT.Conversational "../../admin"
      = Ok "wss://example.com/proxy/v1/live/..%2F..%2Fadmin?trace=1" );
    ( "frameless_websocket_url_rejects_dot_only_call_ids",
      List.for_all
        (fun call_id ->
          match
            url_call "https://example.com/v1/live" RT.Frameless_bidi
              RT.Conversational call_id
          with
          | Error (B.Invalid_request { message }) ->
              message = "invalid realtime call id: " ^ call_id
          | _ -> false)
        [ "."; ".." ]
      (* negative: unsupported scheme is an error, never rewritten *)
      && (match url "ftp://example.com" None None RT.V1 RT.Conversational with
          | Error (B.Stream _) -> true
          | _ -> false) );
    ( "webrtc_frameless_sideband_ignores_provider_base_url",
      let provider : R.api_provider =
        {
          R.name = "chatgpt";
          base_url = "https://chatgpt.com/backend-api/codex";
          query_params = None;
          headers = [];
          retry =
            {
              R.cfg_max_attempts = 0L;
              cfg_base_delay_ms = 0L;
              cfg_retry_429 = false;
              cfg_retry_5xx = false;
              cfg_retry_transport = false;
            };
          stream_idle_timeout_ms = 5000L;
        }
      in
      let client = X.realtime_client_new provider in
      X.client_webrtc_sideband_url client RT.Frameless_bidi RT.Conversational
        "rtc_test"
      = Ok "wss://api.openai.com/v1/live/rtc_test" );
  ]

(* ---------- session update shape (3, mock IO shaping) ---------- *)

let session_config parser mode : RT.session_config =
  {
    RT.instructions = "backend prompt";
    initial_items = [];
    delegation_ack_filler = None;
    model = Some "realtime-test-model";
    session_id = Some "conv_1";
    event_parser = parser;
    session_mode = mode;
    output_modality = RT.Audio_modality;
  }

let session_json parser mode =
  match J.of_string (RT.session_update_message (session_config parser mode)) with
  | Ok json -> (J.get_string "type" json, J.get "session" json)
  | Error _ -> (None, None)

let dig path json =
  List.fold_left
    (fun acc key -> Option.bind acc (J.get key))
    (Some json) path

let dig_string path json =
  Option.bind (dig path json) (function J.Str s -> Some s | _ -> None)

let session_probes =
  [
    ( "realtime_v2_session_update_includes_background_agent_tool_and_handoff_output_item",
      match session_json RT.Realtime_v2 RT.Conversational with
      | Some "session.update", Some session ->
          dig_string [ "type" ] session = Some "realtime"
          && dig_string [ "audio"; "input"; "format"; "type" ] session
             = Some "audio/pcm"
          && dig_string [ "audio"; "input"; "noise_reduction"; "type" ] session
             = Some "near_field"
          && dig_string [ "audio"; "input"; "transcription"; "model" ] session
             = Some "gpt-4o-mini-transcribe"
          && dig_string [ "audio"; "input"; "turn_detection"; "type" ] session
             = Some "server_vad"
          && dig_string [ "audio"; "output"; "voice" ] session = Some "marin"
          && dig_string [ "tool_choice" ] session = Some "auto"
          &&
          (match J.get_list "tools" session with
           | Some [ first; second ] ->
               J.get_string "name" first = Some "background_agent"
               && J.get_string "name" second = Some "remain_silent"
               && (match dig [ "parameters"; "required" ] first with
                   | Some (J.Arr [ J.Str "prompt" ]) -> true
                   | _ -> false)
           | _ -> false)
          (* handoff output item shaping from the same case *)
          && (match
                J.of_string
                  (RT.conversation_function_call_output_message RT.Realtime_v2
                     ~call_id:"call_1" ~output_text:"delegated result"
                     ~channel:None)
              with
              | Ok json ->
                  J.get_string "type" json = Some "conversation.item.create"
                  && dig_string [ "item"; "type" ] json
                     = Some "function_call_output"
                  && dig_string [ "item"; "call_id" ] json = Some "call_1"
                  && dig_string [ "item"; "output" ] json
                     = Some "delegated result"
              | Error _ -> false)
      | _ -> false );
    ( "transcription_mode_session_update_omits_output_audio_and_instructions",
      match session_json RT.Realtime_v2 RT.Transcription with
      | Some "session.update", Some session ->
          dig_string [ "type" ] session = Some "transcription"
          && J.get "instructions" session = None
          && dig_string [ "audio"; "input"; "transcription"; "model" ] session
             = Some "gpt-4o-mini-transcribe"
          && dig [ "audio"; "output" ] session = None
          && J.get "tools" session = None
      | _ -> false );
    ( "v1_transcription_mode_is_treated_as_conversational",
      match session_json RT.V1 RT.Transcription with
      | Some "session.update", Some session ->
          dig_string [ "type" ] session = Some "quicksilver"
          && dig_string [ "instructions" ] session = Some "backend prompt"
          && dig_string [ "audio"; "output"; "voice" ] session = Some "cove"
          && J.get "tools" session = None
      | _ -> false );
  ]

let probes =
  v1_probes @ v2_probes @ transcript_probes @ misc_probes @ url_probes
  @ session_probes

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
