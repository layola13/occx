(* Provider unit-test surface, round thirty: the codex-api
   realtime_websocket remainder (19 cases at 52baeae:
   methods_auth_tests.rs 2, methods_common_tests.rs 4,
   methods_frameless_bidi_tests.rs 3,
   protocol_frameless_bidi_tests.rs 2, transcript_tests.rs 2,
   methods/sideband_tests.rs 6).  Lion four-class split: pure
   semantic 9 (common 4, frameless bidi 3, protocol frameless
   2), mock IO 10 (auth 2 over a loopback websocket handshake
   server in the accept_hdr_async role, transcript 2 over the
   production events/transcript state, sideband 6 over bounded
   caller channels in the mpsc role driving the production
   from_sideband loops), blocked 0, implementation detail 3
   arms (caller-channel drop pins as channel close, the
   reserved permit pins as one withheld capacity slot, and
   commands.recv() = None pins as outgoing closed and drained).
   Assertions are not weakened; synthetic values only. *)

module RT = Codex_realtime
module X = Codex_provider_realtime_websocket_execution_semantics
module B = Codex_provider_api_endpoint_execution_semantics
module R = Codex_retry
module J = Codex_json
module F = Codex_engine_capability_frames

let registry_count = 19
let blocked_count = 0

let safe probe = try probe () with _ -> false
let is_error = function Ok _ -> false | Error _ -> true

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

(* serde_json::Value equality: object key order is not semantic. *)
let rec json_canon = function
  | J.Obj fields ->
      J.Obj
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, json_canon v)) fields))
  | J.Arr items -> J.Arr (List.map json_canon items)
  | other -> other

let json_eq_text text expected =
  match (J.of_string text, J.of_string expected) with
  | Ok a, Ok b -> json_canon a = json_canon b
  | _ -> false

let json_eq_value value expected =
  match J.of_string expected with
  | Ok b -> json_canon value = json_canon b
  | Error _ -> false

let wait_until ?(seconds = 5.0) predicate =
  let deadline = Unix.gettimeofday () +. seconds in
  let rec go () =
    if predicate () then true
    else if Unix.gettimeofday () >= deadline then false
    else begin
      Unix.sleepf 0.002;
      go ()
    end
  in
  go ()

(* Run [f] on a thread; None if it does not finish in time. *)
let with_timeout ?(seconds = 5.0) f =
  let result = ref None in
  let _thread =
    Thread.create
      (fun () -> result := Some (try f () with _ -> raise Exit))
      ()
  in
  if wait_until ~seconds (fun () -> !result <> None) then !result else None

let session_config parser : RT.session_config =
  {
    instructions = "";
    initial_items = [];
    delegation_ack_filler = None;
    model = None;
    session_id = None;
    event_parser = parser;
    session_mode = RT.Conversational;
    output_modality = RT.Audio_modality;
  }

(* ---------- methods_common_tests.rs (4, pure semantic) ---------- *)

let probe_frameless_session_update_ack_filler () =
  List.for_all
    (fun filler ->
      let config =
        {
          (session_config RT.Frameless_bidi) with
          instructions = "instructions";
          delegation_ack_filler = Some filler;
        }
      in
      json_eq_text
        (RT.session_update_message config)
        (Printf.sprintf
           {|{"type":"session.update","session":{"instructions":"instructions","delegation":{"type":"client","ack_filler":%s}}}|}
           (if filler then "true" else "false")))
    [ false; true ]

let probe_context_append_channel_only_frameless () =
  let legacy =
    RT.conversation_handoff_append_message RT.V1 ~handoff_id:"handoff-123"
      ~output_text:"The result" ~channel:(Some RT.Commentary)
  in
  let frameless =
    RT.conversation_handoff_append_message RT.Frameless_bidi
      ~handoff_id:"handoff-123" ~output_text:"The result"
      ~channel:(Some RT.Commentary)
  in
  json_eq_text legacy
    {|{"type":"conversation.handoff.append","handoff_id":"handoff-123","output_text":"The result"}|}
  && json_eq_text frameless
       {|{"type":"delegation.context.append","delegation_item_id":"handoff-123","channel":"commentary","content":[{"type":"input_text","text":"The result"}]}|}

let probe_standalone_handoff_session_context () =
  let legacy =
    RT.standalone_handoff_message RT.V1 ~handoff_id:"codex"
      ~output_text:"Speak this" ~channel:(Some RT.Speakable)
  in
  let frameless =
    RT.standalone_handoff_message RT.Frameless_bidi ~handoff_id:"codex"
      ~output_text:"Speak this" ~channel:(Some RT.Speakable)
  in
  json_eq_text legacy
    {|{"type":"conversation.handoff.append","handoff_id":"codex","output_text":"Speak this"}|}
  && json_eq_text frameless
       {|{"type":"session.context.append","channel":"speakable","content":[{"type":"input_text","text":"Speak this"}]}|}

let probe_completed_handoff_prefixes_v1_only () =
  List.for_all
    (fun parser ->
      let encoded =
        RT.conversation_function_call_output_message parser
          ~call_id:"handoff-123" ~output_text:"Done"
          ~channel:(Some RT.Speakable)
      in
      match J.of_string encoded with
      | Error _ -> false
      | Ok json -> (
          match parser with
          | RT.V1 ->
              J.get_string "output_text" json
              = Some "\"Agent Final Message\":\n\nDone"
              && J.get "channel" json = None
          | RT.Frameless_bidi ->
              (match J.get_list "content" json with
               | Some (first :: _) -> J.get_string "text" first = Some "Done"
               | _ -> false)
              && J.get_string "channel" json = Some "speakable"
          | RT.Realtime_v2 -> false))
    [ RT.V1; RT.Frameless_bidi ]

(* ---------- methods_frameless_bidi_tests.rs (3, pure) ---------- *)

let probe_context_append_chunks () =
  List.for_all
    (fun text ->
      let chunks = RT.context_append_chunks text in
      String.concat "" chunks = text
      && List.for_all
           (fun chunk -> String.length chunk <= RT.context_append_max_bytes)
           chunks)
    [
      String.make 1201 'a';
      String.concat "" (List.init 200 (fun _ -> "\240\159\153\130"));
    ]

let probe_session_json_omits_initial_items () =
  json_eq_value
    (RT.frameless_session_json ~model:(Some "gpt-live")
       ~instructions:"instructions" ~initial_items:[]
       ~delegation_ack_filler:None)
    {|{"model":"gpt-live","instructions":"instructions","delegation":{"type":"client"}}|}

let probe_session_json_role_bearing_items () =
  let session =
    RT.frameless_session_json ~model:(Some "gpt-live")
      ~instructions:"instructions"
      ~initial_items:
        [
          ("Remember this.", RT.Developer_role);
          ("What do you remember?", RT.User_role);
          ("I remember.", RT.Assistant_role);
        ]
      ~delegation_ack_filler:None
  in
  match J.get "initial_items" session with
  | Some items ->
      json_eq_value items
        {|[{"type":"message","role":"developer","content":[{"type":"input_text","text":"Remember this."}]},{"type":"message","role":"user","content":[{"type":"input_text","text":"What do you remember?"}]},{"type":"message","role":"assistant","content":[{"type":"output_text","text":"I remember."}]}]|}
  | None -> false

(* ---------- protocol_frameless_bidi_tests.rs (2, pure) ---------- *)

let probe_legacy_frameless_delegations_same_handoff () =
  let expected =
    Some
      (RT.Handoff_requested
         {
           RT.handoff_id = "handoff-123";
           handoff_item_id = "handoff-123";
           input_transcript = "check the weather";
           active_transcript = [];
         })
  in
  let legacy =
    {|{"type":"conversation.handoff.requested","handoff_id":"handoff-123","item_id":"handoff-123","input_transcript":"check the weather"}|}
  in
  let frameless =
    {|{"type":"delegation.created","offset_ms":1000,"item":{"id":"handoff-123","type":"delegation","target":"client","content":[{"type":"input_text","text":"check the weather"}]}}|}
  in
  RT.parse_realtime_event RT.V1 legacy = expected
  && RT.parse_realtime_event RT.Frameless_bidi frameless = expected
  (* negative: a delegation to another target never becomes a handoff *)
  && RT.parse_realtime_event RT.Frameless_bidi
       {|{"type":"delegation.created","item":{"id":"handoff-123","type":"delegation","target":"server","content":[{"type":"input_text","text":"check the weather"}]}}|}
     = None

let probe_frameless_transcript_audio_events () =
  let input =
    {|{"type":"input_transcript.added","item":{"id":"input-1","type":"input_transcript","text":"hello"}}|}
  in
  let done_payload =
    {|{"type":"turn.done","turn":{"id":"turn-1","role":"user","transcript":"hello"}}|}
  in
  let audio =
    {|{"type":"output_audio.delta","audio":"AAE=","start_ms":0,"end_ms":100}|}
  in
  (match RT.parse_realtime_event RT.Frameless_bidi input with
   | Some (RT.Input_transcript_delta _) -> true
   | _ -> false)
  && (match RT.parse_realtime_event RT.Frameless_bidi done_payload with
      | Some (RT.Input_transcript_done _) -> true
      | _ -> false)
  && match RT.parse_realtime_event RT.Frameless_bidi audio with
     | Some (RT.Audio_out _) -> true
     | _ -> false

(* ---------- transcript_tests.rs (2, mock IO) ---------- *)

let make_events state : X.events =
  {
    X.rx_message = X.channel_create None;
    pending_events = Queue.create ();
    pending_mutex = Mutex.create ();
    events_transcript_state = state;
    events_parser = RT.Frameless_bidi;
    events_is_closed = ref false;
  }

let entry role text : RT.transcript_entry = { role; text }

(* Live transcript events pass through unchanged: the production
   update takes the event by value and never rewrites it. *)
let observe events event =
  let original = event in
  X.events_update_active_transcript events event;
  event = original

let probe_interleaved_transcripts_reconnect () =
  List.for_all
    (fun assistant_finishes_first ->
      let state = X.transcript_state_create () in
      let first = make_events state in
      let deltas_ok =
        List.for_all (observe first)
          [
            RT.Input_transcript_delta "What can ";
            RT.Output_transcript_delta "A bunch ";
            RT.Input_transcript_delta "you do?";
            RT.Output_transcript_delta "of stuff";
          ]
      in
      let reconnected = make_events state in
      let user = RT.Input_transcript_done "What can you do?" in
      let assistant =
        RT.Output_transcript_done "A bunch of stuff, including coding."
      in
      let finals =
        if assistant_finishes_first then [ assistant; user ] else [ user; assistant ]
      in
      deltas_ok
      && List.for_all (observe reconnected) finals
      && X.events_take_transcript_tail reconnected
         = [
             entry "user" "What can you do?";
             entry "assistant" "A bunch of stuff, including coding.";
           ]
      && X.events_take_transcript_tail reconnected = [])
    [ false; true ]

let probe_completed_utterances_distinct () =
  let events = make_events (X.transcript_state_create ()) in
  List.for_all
    (fun role ->
      let delta_event text =
        if role = "user" then RT.Input_transcript_delta text
        else RT.Output_transcript_delta text
      in
      let done_event text =
        if role = "user" then RT.Input_transcript_done text
        else RT.Output_transcript_done text
      in
      let rounds_ok =
        List.for_all
          (fun with_delta ->
            (not with_delta || observe events (delta_event "Again"))
            && observe events (done_event "Again.")
            (* an empty delta must not reopen the completed utterance *)
            && observe events (delta_event ""))
          [ true; true; false ]
      in
      rounds_ok
      && X.events_take_transcript_tail events
         = [ entry role "Again."; entry role "Again."; entry role "Again." ])
    [ "user"; "assistant" ]

(* ---------- methods/sideband_tests.rs (6, mock IO) ---------- *)

let sideband_connection () =
  let transport : X.sideband_transport =
    {
      incoming = X.channel_create (Some 1);
      outgoing = X.channel_create (Some 1);
    }
  in
  ( X.connection_from_sideband transport RT.Frameless_bidi,
    transport.incoming,
    transport.outgoing )

let next_event_timeout connection =
  with_timeout ~seconds:1.0 (fun () -> X.connection_next_event connection)

(* commands.recv() = None: outgoing closed and drained. *)
let outgoing_ended outgoing =
  wait_until ~seconds:1.0 (fun () ->
      X.channel_is_closed outgoing && X.channel_length outgoing = 0)

let probe_stalled_output_does_not_block_input () =
  let connection, events, commands = sideband_connection () in
  let writer = X.connection_writer connection in
  let first = X.writer_send_payload writer "first" in
  let blocked_result = ref None in
  let _blocked =
    Thread.create
      (fun () ->
        blocked_result := Some (X.writer_send_payload writer "second"))
      ()
  in
  (* let the second send reach the full outgoing queue *)
  Unix.sleepf 0.05;
  let fed =
    X.channel_send events
      {|{"type":"session.started","session":{"id":"call"}}|}
  in
  let received =
    match next_event_timeout connection with
    | Some (Ok (Some _)) -> true
    | _ -> false
  in
  let still_blocked = !blocked_result = None in
  X.channel_close commands;
  let blocked_failed =
    wait_until ~seconds:1.0 (fun () ->
        match !blocked_result with Some (Error _) -> true | _ -> false)
  in
  let next_failed =
    match next_event_timeout connection with
    | Some (Error _) -> true
    | _ -> false
  in
  first = Ok () && fed && received && still_blocked && blocked_failed
  && next_failed

let probe_input_half_close_ends_attachment () =
  let connection, events, commands = sideband_connection () in
  X.channel_close events;
  let next_failed =
    match next_event_timeout connection with
    | Some (Error _) -> true
    | _ -> false
  in
  next_failed && outgoing_ended commands
  && is_error
       (match
          with_timeout ~seconds:1.0 (fun () ->
              X.writer_send_payload (X.connection_writer connection) "late")
        with
        | Some result -> result
        | None -> Ok ())

let probe_response_half_close_ends_idle () =
  let _connection, events, commands = sideband_connection () in
  X.channel_close commands;
  wait_until ~seconds:1.0 (fun () -> X.channel_is_closed events)

let probe_oversized_payloads_close_both () =
  let oversized = String.make (X.sideband_max_message_bytes + 1) 'x' in
  let input_connection, events, commands = sideband_connection () in
  let fed = X.channel_send events oversized in
  let input_failed =
    match next_event_timeout input_connection with
    | Some (Error _) -> true
    | _ -> false
  in
  let input_ended = outgoing_ended commands in
  let output_connection, _events, commands = sideband_connection () in
  let output_failed =
    match
      with_timeout ~seconds:1.0 (fun () ->
          X.writer_send_payload (X.connection_writer output_connection)
            oversized)
    with
    | Some (Error _) -> true
    | _ -> false
  in
  fed && input_failed && input_ended && output_failed
  && outgoing_ended commands

let probe_queued_transcript_survives_hangup () =
  let rec rounds n =
    if n = 0 then true
    else
      let connection, events, commands = sideband_connection () in
      let fed =
        X.channel_try_send events
          {|{"type":"input_transcript.added","item":{"text":"last words"}}|}
      in
      X.channel_close events;
      X.channel_close commands;
      let received =
        match next_event_timeout connection with
        | Some (Ok (Some (RT.Input_transcript_delta "last words"))) -> true
        | _ -> false
      in
      fed && received
      && X.events_take_transcript_tail (X.connection_events connection)
         = [ entry "user" "last words" ]
      && rounds (n - 1)
  in
  rounds 64

let probe_input_stop_drains_backpressure () =
  let transport : X.sideband_transport =
    {
      incoming = X.channel_create (Some 64);
      outgoing = X.channel_create (Some 1);
    }
  in
  let connection = X.connection_from_sideband transport RT.Frameless_bidi in
  let events = transport.incoming in
  (* one reserved but unsent permit: 63 of 64 slots are queued *)
  let fed =
    List.for_all
      (fun _ ->
        X.channel_try_send events
          {|{"type":"input_transcript.added","item":{"text":"tail"}}|})
      (List.init 63 (fun _ -> ()))
  in
  (* parser queue (32) fills; incoming capacity recovers past 33 *)
  let drained_some =
    wait_until ~seconds:1.0 (fun () -> 64 - X.channel_length events >= 33)
  in
  X.writer_close_sideband_input (X.connection_writer connection);
  let received =
    List.for_all
      (fun _ ->
        match next_event_timeout connection with
        | Some (Ok (Some (RT.Input_transcript_delta "tail"))) -> true
        | _ -> false)
      (List.init 63 (fun _ -> ()))
  in
  let next_failed =
    match next_event_timeout connection with
    | Some (Error _) -> true
    | _ -> false
  in
  fed && drained_some && received && next_failed
  && X.channel_is_closed events

(* ---------- methods_auth_tests.rs (2, mock IO) ---------- *)

let listen_loopback () =
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt fd Unix.SO_REUSEADDR true;
  Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen fd 16;
  let port =
    match Unix.getsockname fd with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listen"
  in
  (fd, port)

let write_all_fd fd text =
  let rec go off =
    if off < String.length text then
      go (off + Unix.write_substring fd text off (String.length text - off))
  in
  go 0

let read_head_fd fd =
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    let text = Buffer.contents buf in
    if contains text "\r\n\r\n" then text
    else
      let n = Unix.read fd chunk 0 (Bytes.length chunk) in
      if n = 0 then text
      else begin
        Buffer.add_subbytes buf chunk 0 n;
        go ()
      end
  in
  go ()

let header_of_head head name =
  String.split_on_char '\n' head
  |> List.find_map (fun line ->
         let line = String.trim line in
         match String.index_opt line ':' with
         | Some i
           when String.lowercase_ascii (String.trim (String.sub line 0 i))
                = name ->
             Some
               (String.trim
                  (String.sub line (i + 1) (String.length line - i - 1)))
         | _ -> None)

let handshake_reply head status =
  if status = 101 then
    let accept =
      F.websocket_accept_key
        (Option.value (header_of_head head "sec-websocket-key") ~default:"")
    in
    "HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: \
     Upgrade\r\nsec-websocket-accept: "
    ^ accept ^ "\r\n\r\n"
  else
    Printf.sprintf
      "HTTP/1.1 %d Service Unavailable\r\ncontent-length: 0\r\n\r\n" status

let read_exact_fd fd n =
  let data = Bytes.create n in
  let rec go off =
    if off < n then
      let read = Unix.read fd data off (n - off) in
      if read = 0 then raise End_of_file else go (off + read)
  in
  go 0;
  Bytes.to_string data

let clear_proxy_env body =
  let names =
    [
      "HTTP_PROXY"; "http_proxy"; "HTTPS_PROXY"; "https_proxy"; "ALL_PROXY";
      "all_proxy"; "NO_PROXY"; "no_proxy";
    ]
  in
  let saved = List.map (fun name -> (name, Sys.getenv_opt name)) names in
  List.iter (fun name -> Unix.putenv name "") names;
  let result =
    try body ()
    with exn ->
      List.iter
        (fun (name, value) -> Unix.putenv name (Option.value value ~default:""))
        saved;
      raise exn
  in
  List.iter
    (fun (name, value) -> Unix.putenv name (Option.value value ~default:""))
    saved;
  result

let auth_client base_url =
  let provider : R.api_provider =
    {
      name = "test";
      base_url;
      query_params = None;
      headers = [];
      retry =
        {
          cfg_max_attempts = 1L;
          cfg_base_delay_ms = 1L;
          cfg_retry_429 = false;
          cfg_retry_5xx = true;
          cfg_retry_transport = true;
        };
      stream_idle_timeout_ms = 5000L;
    }
  in
  X.realtime_client_with_webrtc_sideband_base_url
    (X.realtime_client_new provider) base_url

let handshake_auth attempts : B.auth_provider =
  {
    add_auth_headers =
      (fun _ ->
        Error (B.Auth_build "authentication requires async header resolution"));
    apply_auth_headers =
      Some
        (fun headers ->
          incr attempts;
          let headers =
            List.filter
              (fun (name, _) ->
                String.lowercase_ascii name <> "x-openai-agent-assertion")
              headers
          in
          Ok
            (B.headers_insert headers "authorization"
               (Printf.sprintf "AgentAssertion proof-%d" !attempts)));
    apply_auth = None;
    refresh_after_unauthorized = (fun _ -> false);
  }

let probe_sideband_retry_reconnect_fresh_auth () =
  clear_proxy_env (fun () ->
      let listener, port = listen_loopback () in
      let base_url = Printf.sprintf "http://127.0.0.1:%d/v1" port in
      let requests = ref [] in
      let close_frames = ref 0 in
      let server =
        Thread.create
          (fun () ->
            try
              for attempt = 0 to 2 do
                let fd, _ = Unix.accept listener in
                let head = read_head_fd fd in
                requests := head :: !requests;
                if attempt = 0 then begin
                  write_all_fd fd (handshake_reply head 503);
                  Unix.close fd
                end
                else begin
                  write_all_fd fd (handshake_reply head 101);
                  (* the client closes with a websocket close frame *)
                  let frame_head = read_exact_fd fd 2 in
                  if Char.code frame_head.[0] land 0x0f = 8 then
                    incr close_frames;
                  Unix.close fd
                end
              done
            with _ -> ())
          ()
      in
      let attempts = ref 0 in
      let client =
        X.realtime_client_with_auth (auth_client base_url)
          (handshake_auth attempts)
      in
      let headers =
        [
          ("authorization", "Bearer stale-token");
          ("x-openai-agent-assertion", "stale-proof");
          ("x-request-context", "keep");
        ]
      in
      let connects_ok =
        List.for_all
          (fun _ ->
            match
              with_timeout ~seconds:5.0 (fun () ->
                  X.realtime_client_connect_existing_call_sideband client
                    (session_config RT.V1) "rtc_test" headers []
                    (X.transcript_state_create ()))
            with
            | Some (Ok connection) -> X.connection_close connection = Ok ()
            | _ -> false)
          [ (); () ]
      in
      let server_done =
        wait_until ~seconds:5.0 (fun () -> List.length !requests = 3)
      in
      ignore server;
      Unix.close listener;
      let heads = List.rev !requests in
      connects_ok && server_done && !close_frames = 2
      && List.length heads = 3
      && List.for_all
           (fun (index, head) ->
             header_of_head head "authorization"
             = Some (Printf.sprintf "AgentAssertion proof-%d" (index + 1))
             && header_of_head head "x-openai-agent-assertion" = None
             && header_of_head head "x-request-context" = Some "keep"
             (* negative: the stale credential never reaches the wire *)
             && not (contains head "stale-token")
             && not (contains head "stale-proof"))
           (List.mapi (fun index head -> (index, head)) heads))

let probe_rejected_auth_prevents_request () =
  clear_proxy_env (fun () ->
      let listener, port = listen_loopback () in
      let base_url = Printf.sprintf "http://127.0.0.1:%d/v1" port in
      let rejected : B.auth_provider =
        {
          add_auth_headers =
            (fun _ ->
              Error
                (B.Auth_build
                   "authentication requires async header resolution"));
          apply_auth_headers =
            Some (fun _ -> Error (B.Auth_build "runtime revoked"));
          apply_auth = None;
          refresh_after_unauthorized = (fun _ -> false);
        }
      in
      let client =
        X.realtime_client_with_auth (auth_client base_url) rejected
      in
      let result =
        with_timeout ~seconds:5.0 (fun () ->
            X.realtime_client_connect client (session_config RT.V1) [] [])
      in
      let no_request =
        match Unix.select [ listener ] [] [] 0.05 with
        | [], _, _ -> true
        | _ -> false
      in
      Unix.close listener;
      (match result with Some (Error _) -> true | _ -> false) && no_request)

(* ---------- extra permanent negative probes ---------- *)

(* The Codex_realtime transcript copy must reconcile interleaved
   speakers exactly like the events state, never flush partial
   utterances on a speaker switch. *)
let probe_extra_realtime_transcript_copy_agrees () =
  let state = RT.transcript_state_create () in
  List.iter (RT.transcript_update state)
    [
      RT.Input_transcript_delta "What can ";
      RT.Output_transcript_delta "A bunch ";
      RT.Input_transcript_delta "you do?";
      RT.Output_transcript_delta "of stuff";
      RT.Input_transcript_done "What can you do?";
      RT.Output_transcript_done "A bunch of stuff, including coding.";
    ];
  RT.transcript_take_entries state
  = [
      entry "user" "What can you do?";
      entry "assistant" "A bunch of stuff, including coding.";
    ]
  && RT.transcript_take_entries state = []

(* A non-text sideband command fails closed and ends both
   directions instead of reaching the caller's queue. *)
let probe_extra_sideband_non_text_fails_closed () =
  let connection, _events, commands = sideband_connection () in
  let writer = X.connection_writer connection in
  let sent =
    match
      with_timeout ~seconds:1.0 (fun () ->
          X.ws_stream_send writer.X.stream (X.Ws_binary "raw"))
    with
    | Some (Error _) -> true
    | _ -> false
  in
  sent && outgoing_ended commands

let probes =
  [
    ( "sideband_retry_and_reconnect_replace_cached_auth_headers",
      safe probe_sideband_retry_reconnect_fresh_auth );
    ( "rejected_auth_prevents_the_websocket_request",
      safe probe_rejected_auth_prevents_request );
    ( "frameless_session_update_encodes_explicit_delegation_ack_filler",
      safe probe_frameless_session_update_ack_filler );
    ( "context_append_channel_only_encodes_for_frameless_handoff_output",
      safe probe_context_append_channel_only_frameless );
    ( "standalone_handoff_uses_session_context_for_frameless",
      safe probe_standalone_handoff_session_context );
    ( "completed_handoff_only_prefixes_v1_payload_text",
      safe probe_completed_handoff_prefixes_v1_only );
    ( "context_append_chunks_preserve_text_within_wire_limit",
      safe probe_context_append_chunks );
    ( "session_json_omits_initial_items_when_empty",
      safe probe_session_json_omits_initial_items );
    ( "session_json_encodes_role_bearing_initial_items",
      safe probe_session_json_role_bearing_items );
    ( "legacy_and_frameless_delegations_decode_to_the_same_handoff",
      safe probe_legacy_frameless_delegations_same_handoff );
    ( "frameless_transcript_and_audio_events_reuse_existing_internal_events",
      safe probe_frameless_transcript_audio_events );
    ( "interleaved_transcripts_reconcile_across_reconnect_in_either_completion_order",
      safe probe_interleaved_transcripts_reconnect );
    ( "completed_utterances_keep_repeated_speech_and_final_only_turns_distinct",
      safe probe_completed_utterances_distinct );
    ("stalled_output_does_not_block_input", safe probe_stalled_output_does_not_block_input);
    ("input_half_close_ends_attachment", safe probe_input_half_close_ends_attachment);
    ( "response_half_close_ends_idle_attachment",
      safe probe_response_half_close_ends_idle );
    ( "oversized_payloads_close_both_directions",
      safe probe_oversized_payloads_close_both );
    ( "queued_transcript_survives_peer_hangup",
      safe probe_queued_transcript_survives_hangup );
    ( "input_stop_drains_backpressure_without_waiting_for_reserved_permit",
      safe probe_input_stop_drains_backpressure );
  ]

let extra_probes =
  [
    ( "extra_realtime_transcript_copy_agrees",
      safe probe_extra_realtime_transcript_copy_agrees );
    ( "extra_sideband_non_text_fails_closed",
      safe probe_extra_sideband_non_text_fails_closed );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
