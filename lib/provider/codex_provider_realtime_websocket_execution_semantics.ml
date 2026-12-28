(* Completeness deepening round 29 (2026-12-25): realtime
   websocket + call execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer round 12 left as decision
   ladders over supplied state: endpoint/realtime_websocket/
   methods.rs whole (WsStream pump over the real websocket
   dialer with the 32-deep command channel, ping/pong, close and
   terminal policy error; RealtimeWebsocketConnection
   send_session_history/send_audio_frame/send_conversation_*
   /close/next_event/writer/events; RealtimeWebsocketWriter
   with_context_append_channel and every send_* incl. frameless
   500-byte context-append chunking, close/close_transport/
   send_json/send_json_frame/send_payload closed ladder;
   RealtimeWebsocketEvents transcript_state/take_transcript_
   tail/next_event/wait_for_session_started/update_active_
   transcript/take_completed_transcript; ActiveTranscriptState
   with flushed-input hashing; append_transcript_delta/
   apply_transcript_done/append_handoff_input/
   contains_transcript_entry/transcript_entries_bytes;
   RealtimeWebsocketClient new/with_http_client_factory/
   with_auth/with_webrtc_sideband_base_url/connect/
   connect_webrtc_sideband/connect_existing_call_sideband with
   the 100/300/800ms activation delays/connect_sideband retry
   loop/connect_webrtc_sideband_once/webrtc_sideband_url/
   connect_realtime_websocket_url initialize ladder;
   webrtc_sideband_session_ended/map_realtime_websocket_
   connect_error/merge_request_headers/with_session_id_header/
   websocket_config/websocket_url_from_api_url(_for_call)/
   normalize_realtime_path), methods/sideband.rs whole
   (from_sideband over real bounded caller channels, 1MiB
   bound, drain-on-shutdown, close_sideband_input), and
   endpoint/realtime_call.rs whole (RealtimeCallClient new/
   with_telemetry/path/path_for_session/uses_backend_request_
   shape/create/create_with_session/create_with_headers/
   create_local_voice/create_with_session_and_headers,
   configure_realtime_call_request, validate_avas_session_
   config, decode_local_voice_answer/decode_sdp_response/
   decode_call_id_from_location/is_realtime_call_id_segment)
   over the round-29 endpoint session execution.

   Outbound message shaping, session JSON, event parsing and
   call-id segment rules are reused from Codex_realtime; the
   socket is Codex_websocket_client (tungstenite framing, proxy
   CONNECT, TLS via the registered seam); HTTP sends ride the
   endpoint-session transport record.  Async cancellation/spawn
   arms collapse to threads with the same channel bounds and
   ordering; send does not block while next_event waits.
   Copy complete first; literals verbatim.  SDP bodies and
   credential headers are carried in-process only. *)

module J = Codex_json
module RT = Codex_realtime
module B = Codex_provider_api_endpoint_execution_semantics
module W = Codex_websocket_client
module R = Codex_retry
module U = Codex_encoding_utilities

let registry_count = 64
let codex_provider_realtime_websocket_execution_registry_count = registry_count

let openai_realtime_api_base_url = RT.openai_realtime_api_base_url
let sideband_max_message_bytes = 1024 * 1024

(* ---------- bounded channel (mpsc/async_channel shape) ---------- *)

type 'a channel = {
  queue : 'a Queue.t;
  capacity : int option;
  mutex : Mutex.t;
  not_empty : Condition.t;
  not_full : Condition.t;
  mutable channel_closed : bool;
}

let channel_create capacity =
  {
    queue = Queue.create ();
    capacity;
    mutex = Mutex.create ();
    not_empty = Condition.create ();
    not_full = Condition.create ();
    channel_closed = false;
  }

let channel_send channel value =
  Mutex.lock channel.mutex;
  let rec wait () =
    if channel.channel_closed then false
    else
      match channel.capacity with
      | Some cap when Queue.length channel.queue >= cap ->
          Condition.wait channel.not_full channel.mutex;
          wait ()
      | _ -> true
  in
  let ok = wait () in
  if ok then begin
    Queue.add value channel.queue;
    Condition.signal channel.not_empty
  end;
  Mutex.unlock channel.mutex;
  ok

let channel_try_send channel value =
  Mutex.lock channel.mutex;
  let ok =
    (not channel.channel_closed)
    &&
    match channel.capacity with
    | Some cap -> Queue.length channel.queue < cap
    | None -> true
  in
  if ok then begin
    Queue.add value channel.queue;
    Condition.signal channel.not_empty
  end;
  Mutex.unlock channel.mutex;
  ok

let channel_recv channel =
  Mutex.lock channel.mutex;
  while Queue.is_empty channel.queue && not channel.channel_closed do
    Condition.wait channel.not_empty channel.mutex
  done;
  let result =
    if Queue.is_empty channel.queue then None
    else Some (Queue.take channel.queue)
  in
  Condition.signal channel.not_full;
  Mutex.unlock channel.mutex;
  result

let channel_try_recv channel =
  Mutex.lock channel.mutex;
  let result =
    if Queue.is_empty channel.queue then None
    else Some (Queue.take channel.queue)
  in
  Condition.signal channel.not_full;
  Mutex.unlock channel.mutex;
  result

let channel_close channel =
  Mutex.lock channel.mutex;
  channel.channel_closed <- true;
  Condition.broadcast channel.not_empty;
  Condition.broadcast channel.not_full;
  Mutex.unlock channel.mutex

let channel_is_closed channel =
  Mutex.lock channel.mutex;
  let closed = channel.channel_closed in
  Mutex.unlock channel.mutex;
  closed

let channel_length channel =
  Mutex.lock channel.mutex;
  let len = Queue.length channel.queue in
  Mutex.unlock channel.mutex;
  len

(* ---------- WsError / Message ---------- *)

type ws_error =
  | Ws_connection_closed
  | Ws_already_closed
  | Ws_http of int
  | Ws_io of string
  | Ws_policy of string

let ws_error_to_string = function
  | Ws_connection_closed -> "Connection closed normally"
  | Ws_already_closed -> "Trying to work with closed connection"
  | Ws_http status -> Printf.sprintf "HTTP error: %d" status
  | Ws_io msg -> msg
  | Ws_policy msg -> msg

type ws_message =
  | Ws_text of string
  | Ws_binary of string
  | Ws_close of (int * string) option
  | Ws_ping of string
  | Ws_pong of string
  | Ws_frame

type 'a reply_cell = {
  mutable reply_value : 'a option;
  reply_mutex : Mutex.t;
  reply_cond : Condition.t;
}

let reply_create () =
  {
    reply_value = None;
    reply_mutex = Mutex.create ();
    reply_cond = Condition.create ();
  }

let reply_send cell value =
  Mutex.lock cell.reply_mutex;
  cell.reply_value <- Some value;
  Condition.broadcast cell.reply_cond;
  Mutex.unlock cell.reply_mutex

let reply_recv cell =
  Mutex.lock cell.reply_mutex;
  while cell.reply_value = None do
    Condition.wait cell.reply_cond cell.reply_mutex
  done;
  let value = Option.get cell.reply_value in
  Mutex.unlock cell.reply_mutex;
  value

type ws_command =
  | Ws_send of ws_message * (unit, ws_error) result reply_cell
  | Ws_close_command of
      (int * string) option * (unit, ws_error) result reply_cell

(* ---------- WsStream pump ---------- *)

type ws_stream = {
  tx_command : ws_command channel;
  terminal_policy_error : string option ref;
  sideband_input_stop : bool ref option;
}

let ws_stream_policy_error denied = Ws_io denied

let ws_stream_closed_error stream =
  match !(stream.terminal_policy_error) with
  | Some denied -> ws_stream_policy_error denied
  | None -> Ws_connection_closed

let ws_stream_request stream make_command =
  let cell = reply_create () in
  if not (channel_send stream.tx_command (make_command cell)) then
    Error (ws_stream_closed_error stream)
  else reply_recv cell

let ws_stream_send stream message =
  ws_stream_request stream (fun cell -> Ws_send (message, cell))

let ws_stream_close stream frame =
  ws_stream_request stream (fun cell -> Ws_close_command (frame, cell))

(* Socket-backed pump: a writer thread drains the 32-deep
   command channel onto the real socket; a reader thread feeds
   the unbounded message channel.  Ping is answered inside
   Codex_websocket_client.recv_message; pong is skipped there;
   close is forwarded then the message channel ends. *)
let ws_stream_new conn =
  let tx_command = channel_create (Some 32) in
  let tx_message = channel_create None in
  let terminal_policy_error = ref None in
  let stream =
    { tx_command; terminal_policy_error; sideband_input_stop = None }
  in
  let _reader =
    Thread.create
      (fun () ->
        let rec loop () =
          match W.recv_message conn with
          | W.Text text ->
              if channel_send tx_message (Ok (Ws_text text)) then loop ()
          | W.Binary payload ->
              if channel_send tx_message (Ok (Ws_binary payload)) then loop ()
          | W.Closed code ->
              let frame =
                if code = 1005 then None
                else Some (code, conn.W.close_reason)
              in
              ignore (channel_send tx_message (Ok (Ws_close frame)));
              channel_close tx_message
          | W.Too_large ->
              ignore
                (channel_send tx_message
                   (Error (Ws_io "websocket message too large")));
              channel_close tx_message
        in
        loop ())
      ()
  in
  let _writer =
    Thread.create
      (fun () ->
        let rec loop () =
          match channel_recv tx_command with
          | None -> ()
          | Some (Ws_send (message, cell)) ->
              let result =
                try
                  (match message with
                   | Ws_text text -> W.send_text conn text
                   | Ws_binary payload ->
                       W.send_frame conn ~opcode:2 payload
                   | Ws_ping payload -> W.send_frame conn ~opcode:9 payload
                   | Ws_pong payload -> W.send_frame conn ~opcode:10 payload
                   | Ws_close frame ->
                       let code, reason =
                         Option.value frame ~default:(1005, "")
                       in
                       if code = 1005 then
                         W.send_frame conn ~opcode:8 ""
                       else
                         W.send_frame conn ~opcode:8
                           (String.make 1 (Char.chr (code lsr 8))
                           ^ String.make 1 (Char.chr (code land 0xff))
                           ^ reason)
                   | Ws_frame -> ());
                  Ok ()
                with Unix.Unix_error (err, _, _) ->
                  Error (Ws_io (Unix.error_message err))
              in
              reply_send cell result;
              (match result with Ok () -> loop () | Error _ -> ())
          | Some (Ws_close_command (frame, cell)) ->
              let result =
                try
                  (match frame with
                   | Some (code, reason) ->
                       W.send_frame conn ~opcode:8
                         (String.make 1 (Char.chr (code lsr 8))
                         ^ String.make 1 (Char.chr (code land 0xff))
                         ^ reason)
                   | None -> W.send_frame conn ~opcode:8 "");
                  Ok ()
                with Unix.Unix_error (err, _, _) ->
                  Error (Ws_io (Unix.error_message err))
              in
              reply_send cell result
        in
        loop ())
      ()
  in
  (stream, tx_message)

(* ---------- transcript state ---------- *)

type active_transcript_state = {
  mutable entries : RT.transcript_entry list;
  flushed_user_inputs : (int, unit) Hashtbl.t;
  mutable new_input_entry : bool;
  mutable new_output_entry : bool;
}

let active_transcript_create () =
  {
    entries = [];
    flushed_user_inputs = Hashtbl.create 16;
    new_input_entry = false;
    new_output_entry = false;
  }

let active_transcript_take_entries active =
  Hashtbl.clear active.flushed_user_inputs;
  let entries = active.entries in
  active.entries <- [];
  entries

type transcript_state = {
  active : active_transcript_state;
  transcript_mutex : Mutex.t;
}

let transcript_state_create () =
  { active = active_transcript_create (); transcript_mutex = Mutex.create () }

let with_transcript_lock state f =
  Mutex.lock state.transcript_mutex;
  let result = f state.active in
  Mutex.unlock state.transcript_mutex;
  result

let transcript_entries_bytes entries =
  List.fold_left
    (fun total (entry : RT.transcript_entry) ->
      total + String.length entry.role + String.length entry.text + 3)
    0 entries

let find_transcript_entry entries role parser =
  match parser with
  | RT.Frameless_bidi ->
      List.find_opt
        (fun (entry : RT.transcript_entry) -> entry.role = role)
        (List.rev entries)
  | RT.V1 | RT.Realtime_v2 -> (
      match List.rev entries with
      | last :: _ when last.RT.role = role -> Some last
      | _ -> None)

(* Entries are immutable records here; append/apply rebuild the
   matching entry in place by index. *)
let update_transcript_entry entries role parser update =
  let index =
    match parser with
    | RT.Frameless_bidi ->
        let rec go i = function
          | [] -> None
          | (entry : RT.transcript_entry) :: rest ->
              if entry.role = role then Some i
              else
                (match go (i + 1) rest with
                 | Some _ as found -> found
                 | None -> None)
        in
        (* last matching index *)
        let rec last i acc = function
          | [] -> acc
          | (entry : RT.transcript_entry) :: rest ->
              last (i + 1) (if entry.role = role then Some i else acc) rest
        in
        ignore go;
        last 0 None entries
    | RT.V1 | RT.Realtime_v2 ->
        let len = List.length entries in
        if len = 0 then None
        else
          let last = List.nth entries (len - 1) in
          if last.RT.role = role then Some (len - 1) else None
  in
  match index with
  | None -> None
  | Some index ->
      Some
        (List.mapi
           (fun i (entry : RT.transcript_entry) ->
             if i = index then { entry with text = update entry.text }
             else entry)
           entries)

let append_transcript_delta active role delta force_new parser =
  if delta <> "" then
    let updated =
      if force_new then None
      else
        update_transcript_entry active.entries role parser (fun text ->
            text ^ delta)
    in
    match updated with
    | Some entries -> active.entries <- entries
    | None ->
        active.entries <- active.entries @ [ { RT.role; text = delta } ]

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let apply_transcript_done active role text force_new parser =
  if text <> "" then
    let updated =
      if force_new then None
      else
        update_transcript_entry active.entries role parser (fun existing ->
            if parser <> RT.Frameless_bidi || starts_with existing text then
              text
            else existing)
    in
    match updated with
    | Some entries -> active.entries <- entries
    | None -> active.entries <- active.entries @ [ { RT.role; text } ]

let unicode_trim s =
  (* Rust str::trim (Unicode Pattern_White_Space); ASCII arm plus
     the common Unicode spaces. *)
  let is_space_at i =
    let c = s.[i] in
    if c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b' || c = '\x0c'
    then 1
    else if
      i + 2 < String.length s
      && Char.code c = 0xe2
      && Char.code s.[i + 1] = 0x80
      && (let b = Char.code s.[i + 2] in
          (b >= 0x80 && b <= 0x8a) || b = 0xa8 || b = 0xa9 || b = 0xaf)
    then 3
    else if
      i + 1 < String.length s && Char.code c = 0xc2 && Char.code s.[i + 1] = 0xa0
    then 2
    else if
      i + 2 < String.length s
      && Char.code c = 0xe3
      && Char.code s.[i + 1] = 0x80
      && Char.code s.[i + 2] = 0x80
    then 3
    else 0
  in
  let start = ref 0 in
  while !start < String.length s && is_space_at !start > 0 do
    start := !start + is_space_at !start
  done;
  let stop = ref (String.length s) in
  let trailing_len () =
    if !stop >= 3 then
      let i = !stop - 3 in
      if is_space_at i = 3 then 3
      else if !stop >= 2 && is_space_at (!stop - 2) = 2 then 2
      else if is_space_at (!stop - 1) = 1 then 1
      else 0
    else if !stop >= 1 && is_space_at (!stop - 1) = 1 then 1
    else 0
  in
  while !stop > !start && trailing_len () > 0 do
    stop := !stop - trailing_len ()
  done;
  String.sub s !start (!stop - !start)

let hash_trimmed_input text = Hashtbl.hash (unicode_trim text)

let contains_transcript_entry entries role text =
  List.exists
    (fun (entry : RT.transcript_entry) ->
      entry.role = role && unicode_trim entry.text = unicode_trim text)
    entries

let append_handoff_input active input =
  let input = unicode_trim input in
  if
    input = ""
    || contains_transcript_entry active.entries "user" input
    || (Hashtbl.length active.flushed_user_inputs > 0
        && Hashtbl.mem active.flushed_user_inputs (Hashtbl.hash input))
  then ()
  else
    active.entries <-
      active.entries @ [ { RT.role = "user"; text = input } ]

(* ---------- connection / writer / events ---------- *)

type writer = {
  stream : ws_stream;
  is_closed : bool ref;
  event_parser : RT.event_parser;
  context_append_channel : RT.context_append_channel option;
}

type events = {
  rx_message : (ws_message, ws_error) result channel;
  pending_events : RT.realtime_event Queue.t;
  pending_mutex : Mutex.t;
  events_transcript_state : transcript_state;
  events_parser : RT.event_parser;
  events_is_closed : bool ref;
}

type connection = { conn_writer : writer; conn_events : events }

let connection_new stream rx_message event_parser transcript_state =
  let is_closed = ref false in
  {
    conn_writer =
      {
        stream;
        is_closed;
        event_parser;
        context_append_channel = None;
      };
    conn_events =
      {
        rx_message;
        pending_events = Queue.create ();
        pending_mutex = Mutex.create ();
        events_transcript_state = transcript_state;
        events_parser = event_parser;
        events_is_closed = is_closed;
      };
  }

let map_realtime_websocket_connect_error = function
  | Ws_policy denied -> B.Transport (B.Policy_error denied)
  | Ws_http status ->
      B.Api { status; message = "realtime websocket handshake failed" }
  | err ->
      B.Stream
        (Printf.sprintf "failed to connect realtime websocket: %s"
           (ws_error_to_string err))

let writer_with_context_append_channel writer channel =
  { writer with context_append_channel = Some channel }

let writer_send_payload writer payload =
  if !(writer.is_closed) then
    Error
      (map_realtime_websocket_connect_error
         (ws_stream_closed_error writer.stream))
  else
    match ws_stream_send writer.stream (Ws_text payload) with
    | Ok () -> Ok ()
    | Error err -> Error (map_realtime_websocket_connect_error err)

(* send_json: frameless delegation/session context appends are
   chunked at 500 bytes; everything else is one frame. *)
let writer_send_json writer payload =
  let frameless_chunks kind =
    match J.of_string payload with
    | Ok json when J.get_string "type" json = Some kind -> (
        match J.get_list "content" json with
        | Some (first :: _) -> (
            match J.get_string "text" first with
            | Some text -> Some (json, text)
            | None -> None)
        | _ -> None)
    | _ -> None
  in
  let send_chunked kind =
    match frameless_chunks kind with
    | None -> None
    | Some (json, text) ->
        let rec go = function
          | [] -> Ok ()
          | chunk :: rest ->
              let fields =
                match json with
                | J.Obj fields ->
                    List.map
                      (fun (k, v) ->
                        if k = "content" then
                          ( k,
                            J.arr
                              [
                                J.obj
                                  [
                                    ("type", J.str "input_text");
                                    ("text", J.str chunk);
                                  ];
                              ] )
                        else (k, v))
                      fields
                | other -> [ ("value", other) ]
              in
              (match writer_send_payload writer (J.to_string (J.obj fields)) with
               | Ok () -> go rest
               | Error err -> Error err)
        in
        Some (go (RT.context_append_chunks text))
  in
  match send_chunked "delegation.context.append" with
  | Some result -> result
  | None -> (
      match send_chunked "session.context.append" with
      | Some result -> result
      | None -> writer_send_payload writer payload)

let writer_send_audio_frame writer (frame : RT.audio_frame) =
  let payload =
    match writer.event_parser with
    | RT.V1 | RT.Realtime_v2 -> RT.input_audio_buffer_append_message frame.data
    | RT.Frameless_bidi -> RT.input_audio_append_message frame.data
  in
  writer_send_json writer payload

let writer_send_conversation_item_create writer text role =
  writer_send_json writer
    (RT.conversation_item_create_message writer.event_parser ~text ~role
       ~channel:writer.context_append_channel)

let writer_send_conversation_handoff_append writer handoff_id output_text =
  writer_send_json writer
    (RT.conversation_handoff_append_message writer.event_parser ~handoff_id
       ~output_text ~channel:writer.context_append_channel)

let writer_send_standalone_handoff writer handoff_id output_text =
  writer_send_json writer
    (RT.standalone_handoff_message writer.event_parser ~handoff_id
       ~output_text ~channel:writer.context_append_channel)

let writer_send_conversation_function_call_output writer call_id output_text =
  writer_send_json writer
    (RT.conversation_function_call_output_message writer.event_parser ~call_id
       ~output_text ~channel:writer.context_append_channel)

let writer_send_response_create writer =
  writer_send_json writer RT.response_create_message

let writer_send_session_update writer instructions initial_items session_mode
    output_modality delegation_ack_filler =
  let config : RT.session_config =
    {
      instructions;
      initial_items;
      delegation_ack_filler;
      model = None;
      session_id = None;
      event_parser = writer.event_parser;
      session_mode = RT.normalized_session_mode writer.event_parser session_mode;
      output_modality;
    }
  in
  writer_send_json writer (RT.session_update_message config)

let writer_close writer =
  if !(writer.is_closed) then Ok ()
  else begin
    writer.is_closed := true;
    let frameless_result =
      if writer.event_parser = RT.Frameless_bidi then
        match ws_stream_send writer.stream (Ws_text RT.session_close_message) with
        | Ok () -> Ok ()
        | Error (Ws_connection_closed | Ws_already_closed) -> Ok ()
        | Error err ->
            Error
              (B.Stream
                 (Printf.sprintf
                    "failed to close frameless realtime session: %s"
                    (ws_error_to_string err)))
      else Ok ()
    in
    match frameless_result with
    | Error err -> Error err
    | Ok () -> (
        match ws_stream_close writer.stream None with
        | Ok () -> Ok ()
        | Error (Ws_connection_closed | Ws_already_closed) -> Ok ()
        | Error err ->
            Error
              (B.Stream
                 (Printf.sprintf "failed to close websocket: %s"
                    (ws_error_to_string err))))
  end

let writer_close_transport writer =
  if !(writer.is_closed) then Ok ()
  else begin
    writer.is_closed := true;
    match ws_stream_close writer.stream (Some (1000, "")) with
    | Ok () -> Ok ()
    | Error err ->
        Error
          (B.Stream
             (Printf.sprintf "failed to close websocket transport: %s"
                (ws_error_to_string err)))
  end

let writer_close_sideband_input writer =
  match writer.stream.sideband_input_stop with
  | Some stop -> stop := true
  | None -> ()

(* ---------- events ---------- *)

let events_transcript_state events = events.events_transcript_state

let transcript_state_take_transcript_tail state =
  with_transcript_lock state active_transcript_take_entries

let events_take_transcript_tail events =
  transcript_state_take_transcript_tail events.events_transcript_state

let events_update_active_transcript events event =
  with_transcript_lock events.events_transcript_state (fun active ->
      match event with
      | RT.Input_audio_speech_started _ -> active.new_input_entry <- true
      | RT.Input_transcript_delta delta ->
          let force_new = active.new_input_entry in
          append_transcript_delta active "user" delta force_new
            events.events_parser;
          if delta <> "" || events.events_parser <> RT.Frameless_bidi then
            active.new_input_entry <- false
      | RT.Output_transcript_delta delta ->
          let force_new = active.new_output_entry in
          append_transcript_delta active "assistant" delta force_new
            events.events_parser;
          if delta <> "" || events.events_parser <> RT.Frameless_bidi then
            active.new_output_entry <- false
      | RT.Input_transcript_done text ->
          let force_new = active.new_input_entry in
          apply_transcript_done active "user" text force_new
            events.events_parser;
          active.new_input_entry <-
            events.events_parser = RT.Frameless_bidi
      | RT.Output_transcript_done text ->
          let force_new = active.new_output_entry in
          apply_transcript_done active "assistant" text force_new
            events.events_parser;
          active.new_output_entry <-
            events.events_parser = RT.Frameless_bidi
      | RT.Handoff_requested handoff ->
          append_handoff_input active handoff.RT.input_transcript;
          (* handoff.active_transcript is filled by next_event's
             caller-visible copy below *)
          ignore (active_transcript_take_entries active);
          active.new_input_entry <- true;
          active.new_output_entry <- true
      | RT.Response_created _ -> active.new_output_entry <- true
      | RT.Session_updated _ | RT.Audio_out _ | RT.Response_cancelled _
      | RT.Response_done _ | RT.Conversation_item_done _
      | RT.Noop_requested _ | RT.Conversation_item_added _
      | RT.Error_event _ ->
          ())

let events_next_event events =
  if !(events.events_is_closed) then Ok None
  else
    let pending =
      Mutex.lock events.pending_mutex;
      let result =
        if Queue.is_empty events.pending_events then None
        else Some (Queue.take events.pending_events)
      in
      Mutex.unlock events.pending_mutex;
      result
    in
    match pending with
    | Some event -> Ok (Some event)
    | None ->
        let rec loop () =
          match channel_recv events.rx_message with
          | None ->
              events.events_is_closed := true;
              if events.events_parser = RT.Frameless_bidi then
                Error
                  (B.Stream
                     "realtime websocket event stream ended unexpectedly")
              else Ok None
          | Some (Error err) ->
              events.events_is_closed := true;
              Error (map_realtime_websocket_connect_error err)
          | Some (Ok (Ws_text text)) -> (
              match RT.parse_realtime_event events.events_parser text with
              | Some event ->
                  let event =
                    match event with
                    | RT.Handoff_requested handoff ->
                        let active_transcript =
                          with_transcript_lock events.events_transcript_state
                            (fun active ->
                              append_handoff_input active
                                handoff.RT.input_transcript;
                              let taken =
                                active_transcript_take_entries active
                              in
                              active.new_input_entry <- true;
                              active.new_output_entry <- true;
                              taken)
                        in
                        RT.Handoff_requested
                          { handoff with RT.active_transcript }
                    | other ->
                        events_update_active_transcript events other;
                        other
                  in
                  Ok (Some event)
              | None -> loop ())
          | Some (Ok (Ws_close frame)) ->
              events.events_is_closed := true;
              if events.events_parser <> RT.Frameless_bidi then Ok None
              else
                (match frame with
                 | Some (1000, _) -> Ok None
                 | Some (code, _) ->
                     Error
                       (B.Stream
                          (Printf.sprintf
                             "realtime websocket closed unexpectedly: \
                              code=%d"
                             code))
                 | None ->
                     Error
                       (B.Stream
                          "realtime websocket closed unexpectedly without \
                           a status code"))
          | Some (Ok (Ws_binary _)) ->
              Ok
                (Some
                   (RT.Error_event
                      "unexpected binary realtime websocket event"))
          | Some (Ok (Ws_frame | Ws_ping _ | Ws_pong _)) -> loop ()
        in
        loop ()

let events_wait_for_session_started events =
  match events_next_event events with
  | Error err -> Error err
  | Ok None ->
      Error
        (B.Stream
           "frameless realtime session ended before session.started")
  | Ok (Some (RT.Session_updated _ as event)) ->
      Mutex.lock events.pending_mutex;
      Queue.add event events.pending_events;
      Mutex.unlock events.pending_mutex;
      Ok ()
  | Ok (Some (RT.Error_event message)) -> Error (B.Stream message)
  | Ok (Some _) ->
      Error
        (B.Stream
           "frameless realtime session received an event before \
            session.started")

let events_take_completed_transcript events event threshold =
  let is_done =
    match event with
    | RT.Input_transcript_done _ | RT.Output_transcript_done _ -> true
    | _ -> false
  in
  if events.events_parser <> RT.Frameless_bidi || not is_done then []
  else
    with_transcript_lock events.events_transcript_state (fun active ->
        let open_role =
          match event with
          | RT.Input_transcript_done _ when not active.new_output_entry ->
              Some "assistant"
          | RT.Output_transcript_done _ when not active.new_input_entry ->
              Some "user"
          | _ -> None
        in
        let end_index =
          match open_role with
          | None -> List.length active.entries
          | Some role ->
              let rec last i acc = function
                | [] -> acc
                | (entry : RT.transcript_entry) :: rest ->
                    last (i + 1) (if entry.role = role then i else acc) rest
              in
              last 0 (List.length active.entries) active.entries
        in
        if
          end_index = 0
          || transcript_entries_bytes active.entries <= threshold
        then []
        else
          let completed, kept =
            let rec split i acc = function
              | [] -> (List.rev acc, [])
              | entry :: rest ->
                  if i < end_index then split (i + 1) (entry :: acc) rest
                  else (List.rev acc, entry :: rest)
            in
            split 0 [] active.entries
          in
          active.entries <- kept;
          List.iter
            (fun (entry : RT.transcript_entry) ->
              if entry.role = "user" then
                Hashtbl.replace active.flushed_user_inputs
                  (hash_trimmed_input entry.text) ())
            completed;
          completed)

(* ---------- connection delegates ---------- *)

let connection_send_session_history connection items =
  let items_json =
    J.arr
      (List.map
         (fun (text, role) ->
           J.obj
             [
               ("role", J.str (RT.text_role_to_string role));
               ("text", J.str text);
             ])
         items)
  in
  let frame =
    J.to_string
      (J.obj [ ("type", J.str "session.history"); ("items", items_json) ])
  in
  match ws_stream_send connection.conn_writer.stream (Ws_text frame) with
  | Ok () -> Ok ()
  | Error err -> Error (map_realtime_websocket_connect_error err)

let connection_send_audio_frame connection frame =
  writer_send_audio_frame connection.conn_writer frame

let connection_send_conversation_item_create connection text role =
  writer_send_conversation_item_create connection.conn_writer text role

let connection_send_conversation_function_call_output connection call_id
    output_text =
  writer_send_conversation_function_call_output connection.conn_writer call_id
    output_text

let connection_close connection = writer_close connection.conn_writer

let connection_next_event connection = events_next_event connection.conn_events

let connection_writer connection = connection.conn_writer

let connection_events connection = connection.conn_events

(* ---------- URL shaping ---------- *)

type url_parts = {
  scheme : string;
  authority : string;
  mutable path : string;
  mutable query : string option;
}

let parse_url url =
  match String.index_opt url ':' with
  | None -> None
  | Some i ->
      let scheme = String.sub url 0 i in
      let rest = String.sub url (i + 1) (String.length url - i - 1) in
      if String.length rest < 2 || String.sub rest 0 2 <> "//" then None
      else
        let rest = String.sub rest 2 (String.length rest - 2) in
        let authority_end =
          let rec go j =
            if j >= String.length rest then j
            else if rest.[j] = '/' || rest.[j] = '?' || rest.[j] = '#' then j
            else go (j + 1)
          in
          go 0
        in
        let authority = String.sub rest 0 authority_end in
        let tail =
          String.sub rest authority_end (String.length rest - authority_end)
        in
        let tail =
          match String.index_opt tail '#' with
          | Some h -> String.sub tail 0 h
          | None -> tail
        in
        let path, query =
          match String.index_opt tail '?' with
          | Some q ->
              ( String.sub tail 0 q,
                Some (String.sub tail (q + 1) (String.length tail - q - 1)) )
          | None -> (tail, None)
        in
        Some { scheme; authority; path; query }

let url_to_string url =
  url.scheme ^ "://" ^ url.authority ^ url.path
  ^
  match url.query with Some q when q <> "" -> "?" ^ q | _ -> ""

let trim_end_matches_char c s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let normalize_realtime_path url parser =
  if parser = RT.Frameless_bidi then begin
    let path = url.path in
    if path = "" || path = "/" || path = "/v1" || path = "/v1/" then
      url.path <- "/v1/live"
    else
      let trimmed = trim_end_matches_char '/' path in
      if ends_with "/realtime" trimmed then
        url.path <-
          String.sub trimmed 0 (String.length trimmed - 9) ^ "/live"
      else if ends_with "/live/" path then
        url.path <- trim_end_matches_char '/' path
  end
  else begin
    let path = url.path in
    if path = "" || path = "/" then url.path <- "/v1/realtime"
    else if ends_with "/realtime" path then ()
    else if ends_with "/realtime/" path then
      url.path <- trim_end_matches_char '/' path
    else if ends_with "/v1" path then url.path <- path ^ "/realtime"
    else if ends_with "/v1/" path then url.path <- path ^ "realtime"
  end

let append_query_pair_url url key value =
  let pair = B.form_urlencode key ^ "=" ^ B.form_urlencode value in
  url.query <-
    Some
      (match url.query with
       | Some q when q <> "" -> q ^ "&" ^ pair
       | _ -> pair)

let websocket_url_from_api_url api_url query_params model parser _session_mode =
  match parse_url api_url with
  | None ->
      Error
        (B.Stream
           (Printf.sprintf "failed to parse realtime api_url: %s" api_url))
  | Some url ->
      normalize_realtime_path url parser;
      let scheme_result =
        match url.scheme with
        | "ws" | "wss" -> Ok url.scheme
        | "http" -> Ok "ws"
        | "https" -> Ok "wss"
        | scheme ->
            Error
              (B.Stream
                 (Printf.sprintf "unsupported realtime api_url scheme: %s"
                    scheme))
      in
      (match scheme_result with
       | Error err -> Error err
       | Ok scheme ->
           let url = { url with scheme } in
           let intent = RT.websocket_intent parser in
           let has_extra =
             match query_params with
             | Some params ->
                 List.exists
                   (fun (key, _) ->
                     key <> "intent" && not (key = "model" && model <> None))
                   params
             | None -> false
           in
           if intent <> None || model <> None || has_extra then begin
             (match intent with
              | Some intent -> append_query_pair_url url "intent" intent
              | None -> ());
             (match model with
              | Some model -> append_query_pair_url url "model" model
              | None -> ());
             (match query_params with
              | Some params ->
                  List.iter
                    (fun (key, value) ->
                      if key = "intent" || (key = "model" && model <> None)
                      then ()
                      else append_query_pair_url url key value)
                    params
              | None -> ())
           end;
           Ok (url_to_string url))

let percent_encode_path_segment segment =
  let buf = Buffer.create (String.length segment) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '-' || c = '_' || c = '.' || c = '~'
      then Buffer.add_char buf c
      else Printf.bprintf buf "%%%02X" (Char.code c))
    segment;
  Buffer.contents buf

let websocket_url_from_api_url_for_call api_url query_params parser session_mode
    call_id =
  match
    websocket_url_from_api_url api_url query_params None parser session_mode
  with
  | Error err -> Error err
  | Ok url_string -> (
      match parse_url url_string with
      | None -> Error (B.Stream "realtime sideband URL cannot contain path segments")
      | Some url -> (
          match parser with
          | RT.Frameless_bidi ->
              if call_id = "." || call_id = ".." then
                Error
                  (B.Invalid_request
                     {
                       message =
                         Printf.sprintf "invalid realtime call id: %s" call_id;
                     })
              else begin
                let path = trim_end_matches_char '/' url.path in
                url.path <- path ^ "/" ^ percent_encode_path_segment call_id;
                Ok (url_to_string url)
              end
          | RT.V1 | RT.Realtime_v2 ->
              append_query_pair_url url "call_id" call_id;
              Ok (url_to_string url)))

let merge_request_headers = B.merge_request_headers

let with_session_id_header headers session_id =
  match session_id with
  | None -> Ok headers
  | Some session_id ->
      if B.valid_header_value session_id then
        Ok (B.headers_insert headers "x-session-id" session_id)
      else
        Error
          (B.Stream "invalid realtime session id header: invalid header value")

let websocket_config = ()

(* ---------- RealtimeWebsocketClient ---------- *)

type session_initialization =
  | New_session
  | Legacy_webrtc_sideband
  | Existing_call

type dial_result =
  (W.conn * (string * string) list, ws_error) result

type realtime_client = {
  client_provider : R.api_provider;
  mutable client_auth : B.auth_provider option;
  mutable webrtc_sideband_base_url : string;
  dial : url:string -> headers:B.headers -> dial_result option;
  sleep_ms : int64 -> unit;
}

let default_dial ~url ~headers =
  match W.connect_detailed ~url ~headers with
  | None -> None
  | Some (Ok (conn, response_headers)) -> Some (Ok (conn, response_headers))
  | Some (Error err) ->
      Some
        (Error
           (match err.W.handshake_status with
            | Some status -> Ws_http status
            | None -> Ws_io err.W.handshake_message))

let realtime_client_new ?(dial = default_dial)
    ?(sleep_ms = B.default_sleep_ms) provider =
  {
    client_provider = provider;
    client_auth = None;
    webrtc_sideband_base_url = openai_realtime_api_base_url;
    dial;
    sleep_ms;
  }

let realtime_client_with_http_client_factory client _factory = client

let realtime_client_with_auth client auth =
  client.client_auth <- Some auth;
  client

let realtime_client_with_webrtc_sideband_base_url client base_url =
  client.webrtc_sideband_base_url <- base_url;
  client

let client_connect_realtime_websocket_url client ws_url
    (config : RT.session_config) extra_headers default_headers initialization
    transcript_state =
  match with_session_id_header extra_headers config.RT.session_id with
  | Error err -> Error err
  | Ok extra_headers ->
      let headers =
        merge_request_headers client.client_provider.R.headers extra_headers
          default_headers
      in
      let headers_result =
        match client.client_auth with
        | Some auth -> (
            match B.apply_auth_headers auth headers with
            | Ok headers -> Ok headers
            | Error err -> Error (B.Transport (B.transport_of_auth_error err)))
        | None -> Ok headers
      in
      (match headers_result with
       | Error err -> Error err
       | Ok headers -> (
           match client.dial ~url:ws_url ~headers with
           | None ->
               Error
                 (B.Stream
                    (Printf.sprintf "failed to build websocket request: %s"
                       ws_url))
           | Some (Error err) ->
               Error (map_realtime_websocket_connect_error err)
           | Some (Ok (conn, _response_headers)) ->
               let stream, rx_message = ws_stream_new conn in
               let connection =
                 connection_new stream rx_message config.RT.event_parser
                   transcript_state
               in
               let initialize_session =
                 match initialization with
                 | New_session -> true
                 | Legacy_webrtc_sideband ->
                     config.RT.event_parser <> RT.Frameless_bidi
                 | Existing_call -> false
               in
               let init_result =
                 if initialize_session then
                   writer_send_session_update connection.conn_writer
                     config.RT.instructions config.RT.initial_items
                     config.RT.session_mode config.RT.output_modality
                     config.RT.delegation_ack_filler
                 else Ok ()
               in
               (match init_result with
                | Error err -> Error err
                | Ok () ->
                    if
                      initialization = New_session
                      && config.RT.event_parser = RT.Frameless_bidi
                    then
                      match
                        events_wait_for_session_started connection.conn_events
                      with
                      | Error err -> Error err
                      | Ok () -> Ok connection
                    else Ok connection)))

let realtime_client_connect client (config : RT.session_config) extra_headers
    default_headers =
  match
    websocket_url_from_api_url client.client_provider.R.base_url
      client.client_provider.R.query_params config.RT.model
      config.RT.event_parser config.RT.session_mode
  with
  | Error err -> Error err
  | Ok ws_url ->
      client_connect_realtime_websocket_url client ws_url config extra_headers
        default_headers New_session (transcript_state_create ())

let webrtc_sideband_session_ended = function
  | B.Api { status = 404 | 410; _ } -> true
  | B.Transport (B.Http_error { status = 404 | 410; _ }) -> true
  | _ -> false

let client_webrtc_sideband_url client parser session_mode call_id =
  websocket_url_from_api_url_for_call client.webrtc_sideband_base_url None
    parser session_mode call_id

let client_connect_webrtc_sideband_once client (config : RT.session_config)
    call_id extra_headers default_headers initialization transcript_state =
  match
    client_webrtc_sideband_url client config.RT.event_parser
      config.RT.session_mode call_id
  with
  | Error err -> Error err
  | Ok ws_url ->
      client_connect_realtime_websocket_url client ws_url config extra_headers
        default_headers initialization transcript_state

let client_connect_sideband client config call_id extra_headers default_headers
    initialization transcript_state =
  let max_attempts =
    Int64.to_int client.client_provider.R.retry.R.cfg_max_attempts
  in
  let rec loop attempt =
    match
      client_connect_webrtc_sideband_once client config call_id extra_headers
        default_headers initialization transcript_state
    with
    | Ok connection -> Ok connection
    | Error (B.Transport (B.Policy_error _) as err) -> Error err
    | Error err when webrtc_sideband_session_ended err -> Error err
    | Error _ when attempt < max_attempts ->
        let delay =
          R.backoff
            ~base_delay_ms:client.client_provider.R.retry.R.cfg_base_delay_ms
            ~attempt:(Int64.of_int (attempt + 1))
        in
        client.sleep_ms delay;
        loop (attempt + 1)
    | Error err -> Error err
  in
  if max_attempts < 0 then
    Error (B.Stream "realtime sideband websocket retry loop exhausted")
  else loop 0

let realtime_client_connect_webrtc_sideband client config call_id extra_headers
    default_headers transcript_state =
  client_connect_sideband client config call_id extra_headers default_headers
    Legacy_webrtc_sideband transcript_state

let realtime_client_connect_existing_call_sideband client config call_id
    extra_headers default_headers transcript_state =
  let delays = ref [ 100L; 300L; 800L ] in
  let rec loop () =
    let result =
      client_connect_sideband client config call_id extra_headers
        default_headers Existing_call transcript_state
    in
    match result with
    | Error (B.Api { status = 404; _ }) -> (
        match !delays with
        | delay :: rest ->
            delays := rest;
            client.sleep_ms delay;
            loop ()
        | [] -> result)
    | _ -> result
  in
  loop ()

(* ---------- sideband.rs ---------- *)

type sideband_transport = {
  incoming : string channel;
  outgoing : string channel;
}

let sideband_transport_create () =
  {
    incoming = channel_create (Some 32);
    outgoing = channel_create (Some 32);
  }

let connection_from_sideband transport parser =
  let tx_command = channel_create (Some 32) in
  let tx_message = channel_create (Some 32) in
  let input_stop = ref false in
  let stream =
    {
      tx_command;
      terminal_policy_error = ref None;
      sideband_input_stop = Some input_stop;
    }
  in
  (* Upstream the transport task owns both caller channels: when
     the read loop ends the task ends, dropping the outgoing
     sender and the command receiver, so commands.recv() is None
     and later writer sends fail instead of queueing. *)
  let finish_transport () =
    channel_close tx_message;
    channel_close tx_command;
    channel_close transport.outgoing;
    channel_close transport.incoming
  in
  let _read_thread =
    Thread.create
      (fun () ->
        let draining = ref false in
        let rec loop () =
          let text =
            if !draining then channel_try_recv transport.incoming
            else if !input_stop || channel_is_closed transport.outgoing then begin
              channel_close transport.incoming;
              draining := true;
              channel_try_recv transport.incoming
            end
            else
              (* poll so shutdown/outgoing-close are observed *)
              let rec poll () =
                match channel_try_recv transport.incoming with
                | Some _ as value -> value
                | None ->
                    if !input_stop || channel_is_closed transport.outgoing
                    then begin
                      channel_close transport.incoming;
                      draining := true;
                      channel_try_recv transport.incoming
                    end
                    else if channel_is_closed transport.incoming then None
                    else begin
                      Unix.sleepf 0.002;
                      poll ()
                    end
              in
              poll ()
          in
          match text with
          | None -> finish_transport ()
          | Some text ->
              if String.length text > sideband_max_message_bytes then
                finish_transport ()
              else if channel_send tx_message (Ok (Ws_text text)) then loop ()
              else finish_transport ()
        in
        loop ())
      ()
  in
  let _write_thread =
    Thread.create
      (fun () ->
        let rec loop () =
          match channel_recv tx_command with
          | None -> ()
          | Some (Ws_send (Ws_text text, cell)) ->
              let result =
                if String.length text > sideband_max_message_bytes then
                  Error (Ws_io "sideband message too large")
                else if channel_send transport.outgoing text then Ok ()
                else Error Ws_connection_closed
              in
              let failed = Result.is_error result in
              reply_send cell result;
              if failed then () else loop ()
          | Some (Ws_close_command (_, cell)) -> reply_send cell (Ok ())
          | Some (Ws_send (_, cell)) ->
              reply_send cell (Error (Ws_io "sideband requires JSON text"))
        in
        loop ();
        (* write loop ended: seal input, the read loop drains
           accepted messages and then finishes the transport *)
        input_stop := true)
      ()
  in
  connection_new stream tx_message parser (transcript_state_create ())

(* ---------- realtime_call.rs ---------- *)

type realtime_call_client = { call_session : B.endpoint_session }

let realtime_call_client_new ?sleep_ms transport provider auth =
  {
    call_session =
      B.endpoint_session_new ?sleep_ms
        (B.transport_without_request_logging transport)
        provider auth;
  }

let realtime_call_client_with_telemetry client request_telemetry =
  {
    call_session =
      B.endpoint_session_with_request_telemetry client.call_session
        request_telemetry;
  }

let realtime_call_path = "realtime/calls"

let realtime_call_uses_backend_request_shape client =
  let base_url = client.call_session.B.session_provider.R.base_url in
  RT.uses_backend_request_shape base_url

let realtime_call_path_for_session client parser =
  if realtime_call_uses_backend_request_shape client then realtime_call_path
  else
    match parser with
    | RT.Frameless_bidi -> "live"
    | RT.V1 | RT.Realtime_v2 -> realtime_call_path

let validate_avas_session_config (config : RT.session_config) =
  if config.RT.event_parser = RT.Realtime_v2 then
    Error
      (B.Invalid_request
         { message = "AVAS realtime calls require realtime v1 or v3" })
  else Ok ()

let append_query_pair_string url key value =
  url ^ (if String.contains url '?' then "&" else "?") ^ key ^ "=" ^ value

let configure_realtime_call_request req parser uses_backend =
  if parser = RT.V1 || (uses_backend && parser = RT.Frameless_bidi) then begin
    req.B.url <- append_query_pair_string req.B.url "intent" "quicksilver";
    req.B.url <- append_query_pair_string req.B.url "architecture" "avas"
  end

let decode_sdp_response body =
  if U.utf8_is_valid body then Ok body
  else
    Error
      (B.Stream
         "failed to decode realtime call SDP response: invalid utf-8 \
          sequence")

let decode_call_id_from_location headers =
  match B.headers_get headers "location" with
  | None -> Error (B.Stream "realtime call response missing Location")
  | Some location ->
      if not (U.utf8_is_valid location) then
        Error (B.Stream "invalid realtime call Location: invalid utf-8")
      else
        let path =
          match String.index_opt location '?' with
          | Some i -> String.sub location 0 i
          | None -> location
        in
        let segments = String.split_on_char '/' path in
        (match List.find_opt RT.is_call_id_segment (List.rev segments) with
         | Some id -> Ok id
         | None ->
             Error
               (B.Stream
                  "realtime call Location does not contain a call id"))

let is_realtime_call_id_segment = RT.is_call_id_segment

let decode_local_voice_answer body =
  match RT.decode_local_voice_answer body with
  | Ok answer -> Ok answer
  | Error _ -> Error (B.Stream "Invalid voice call answer")

let realtime_call_create_with_headers client sdp extra_headers =
  match
    B.endpoint_session_execute_with client.call_session "POST"
      realtime_call_path extra_headers None (fun req ->
        req.B.headers <-
          B.headers_insert req.B.headers "content-type" "application/sdp";
        req.B.body <- Some (B.Raw_body sdp))
  with
  | Error err -> Error err
  | Ok resp -> (
      match decode_sdp_response resp.B.body with
      | Error err -> Error err
      | Ok sdp -> (
          match decode_call_id_from_location resp.B.headers with
          | Error err -> Error err
          | Ok call_id -> Ok { RT.sdp; call_id }))

let realtime_call_create client sdp =
  realtime_call_create_with_headers client sdp []

let realtime_call_create_local_voice client sdp thread_id model headers =
  let body =
    B.encoded_json_encode
      (J.obj
         [
           ( "app",
             J.obj
               [
                 ("product", J.str "codex");
                 ("execution_variant", J.str "local");
                 ("thread_id", J.str thread_id);
                 ("model", J.str model);
               ] );
           ( "transport",
             J.obj [ ("type", J.str "webrtc"); ("sdp", J.str sdp) ] );
         ])
  in
  B.encoded_json_omit_from_logs body;
  match
    B.endpoint_session_execute_with client.call_session "POST"
      "voice/connections" headers None (fun req ->
        req.B.body <- Some (B.Encoded_json_body body);
        req.B.timeout_ms <- Some 20_000L)
  with
  | Error (B.Transport B.Timeout) ->
      Error (B.Stream "Voice call activation timed out")
  | Error _ -> Error (B.Stream "Voice call activation failed")
  | Ok resp -> decode_local_voice_answer resp.B.body

let realtime_call_create_with_session_and_headers client sdp
    (config : RT.session_config) extra_headers =
  match validate_avas_session_config config with
  | Error err -> Error err
  | Ok () ->
      let parser = config.RT.event_parser in
      let path = realtime_call_path_for_session client parser in
      let session = RT.session_update_session_json config in
      let session =
        match session with
        | J.Obj fields -> J.obj (List.remove_assoc "id" fields)
        | other -> other
      in
      if realtime_call_uses_backend_request_shape client then
        let body =
          J.obj [ ("sdp", J.str sdp); ("session", session) ]
        in
        (match
           B.endpoint_session_execute_with client.call_session "POST" path
             extra_headers (Some body) (fun req ->
               configure_realtime_call_request req parser true)
         with
         | Error err -> Error err
         | Ok resp -> (
             match decode_sdp_response resp.B.body with
             | Error err -> Error err
             | Ok sdp -> (
                 match decode_call_id_from_location resp.B.headers with
                 | Error err -> Error err
                 | Ok call_id -> Ok { RT.sdp; call_id })))
      else
        let session_text = J.to_string session in
        let boundary = RT.multipart_boundary in
        let body =
          Printf.sprintf
            "--%s\r\nContent-Disposition: form-data; name=\"sdp\"\r\n\
             Content-Type: application/sdp\r\n\r\n%s\r\n--%s\r\n\
             Content-Disposition: form-data; name=\"session\"\r\n\
             Content-Type: application/json\r\n\r\n%s\r\n--%s--\r\n"
            boundary sdp boundary session_text boundary
        in
        (match
           B.endpoint_session_execute_with client.call_session "POST" path
             extra_headers None (fun req ->
               configure_realtime_call_request req parser false;
               req.B.headers <-
                 B.headers_insert req.B.headers "content-type"
                   RT.multipart_content_type;
               req.B.body <- Some (B.Raw_body body))
         with
         | Error err -> Error err
         | Ok resp -> (
             match decode_sdp_response resp.B.body with
             | Error err -> Error err
             | Ok sdp -> (
                 match decode_call_id_from_location resp.B.headers with
                 | Error err -> Error err
                 | Ok call_id -> Ok { RT.sdp; call_id })))

let realtime_call_create_with_session client sdp config =
  realtime_call_create_with_session_and_headers client sdp config []
