(* Provider unit-test surface, round thirty-one: the integration
   remainder (27 cases at 52baeae: http-client/tests/ca_env.rs 10,
   codex-api/tests/realtime_websocket_e2e.rs 9,
   realtime_websocket_tls.rs 1, responses_websocket_logging.rs 1,
   responses_websocket_probe.rs 2, websocket-client dialer
   subprocess probes 2, responses-api-proxy shared OIDC custom-CA
   1, http-client WinHTTP proxy-bypass 1).  Lion four-class
   split: pure semantic 1 (WinHTTP bypass matching), mock IO 26
   (loopback websocket/TLS/proxy fixtures and openssl-generated
   certificates whose private halves never enter the tree,
   driving the production realtime client, probe, pool, dialer
   and proxy-auth entries), blocked 2 (Windows platform TLS
   verifier and curl SSPI feature arms, registered in
   UNIT-TEST-VERDICT.md, not fake-green on Linux), implementation
   detail 4 arms (subprocess env isolation pins as in-process
   env scrubbing with restore, the log-facade frame records pin
   as the production encoded-body/tool-result debug and trace
   projections, the custom_ca_probe binary pins as the pool
   build/execute entries, python ssl fixtures stand in for
   rustls servers).  Assertions are not weakened; synthetic
   values only. *)

module H = Codex_http_client
module E = Codex_http_engine
module T = Codex_transport
module J = Codex_json
module RT = Codex_realtime
module X = Codex_provider_realtime_websocket_execution_semantics
module B = Codex_provider_api_endpoint_execution_semantics
module R = Codex_retry
module F = Codex_engine_capability_frames
module W = Codex_websocket_client
module P = Codex_platform_proxy
module RP = Codex_responses_proxy
module L = Codex_local_providers_websocket

let registry_count = 27
let blocked_count = 2

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let contains_ci haystack needle =
  contains (String.lowercase_ascii haystack) (String.lowercase_ascii needle)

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

let with_timeout ?(seconds = 5.0) f =
  let result = ref None in
  let _thread =
    Thread.create (fun () -> result := Some (try Ok (f ()) with exn -> Error exn)) ()
  in
  if wait_until ~seconds (fun () -> !result <> None) then
    match !result with Some (Ok value) -> Some value | _ -> None
  else None

let proxy_env_names =
  [
    "HTTP_PROXY"; "http_proxy"; "HTTPS_PROXY"; "https_proxy"; "ALL_PROXY";
    "all_proxy"; "NO_PROXY"; "no_proxy";
  ]

let with_env vars body =
  let saved = List.map (fun (name, _) -> (name, Sys.getenv_opt name)) vars in
  List.iter (fun (name, value) -> Unix.putenv name value) vars;
  let restore () =
    List.iter
      (fun (name, value) -> Unix.putenv name (Option.value value ~default:""))
      saved
  in
  match (try Ok (body ()) with exn -> Error exn) with
  | Ok value ->
      restore ();
      value
  | Error exn ->
      restore ();
      raise exn

let scrubbed_env extra =
  List.map (fun name -> (name, "")) proxy_env_names @ extra

let fresh_dir () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-integration-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let text = really_input_string ic (in_channel_length ic) in
  close_in ic;
  text

let run_program program args =
  let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
  let pid =
    Unix.create_process program (Array.of_list (program :: args)) devnull
      devnull devnull
  in
  Unix.close devnull;
  match Unix.waitpid [] pid with _, Unix.WEXITED 0 -> true | _ -> false

(* ---------- websocket loopback fixture ---------- *)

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

let read_exact_fd fd n =
  let data = Bytes.create n in
  let rec go off =
    if off < n then
      let read = Unix.read fd data off (n - off) in
      if read = 0 then raise End_of_file else go (off + read)
  in
  go 0;
  Bytes.to_string data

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

let handshake_reply head status extra_headers =
  if status = 101 then
    let accept =
      F.websocket_accept_key
        (Option.value (header_of_head head "sec-websocket-key") ~default:"")
    in
    "HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: \
     Upgrade\r\nsec-websocket-accept: "
    ^ accept ^ "\r\n"
    ^ String.concat ""
        (List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") extra_headers)
    ^ "\r\n"
  else
    Printf.sprintf "HTTP/1.1 %d Error\r\n" status
    ^ String.concat ""
        (List.map (fun (k, v) -> k ^ ": " ^ v ^ "\r\n") extra_headers)
    ^ "\r\n"

(* One client frame: (opcode, payload), unmasked. *)
let read_frame_fd fd =
  let head = read_exact_fd fd 2 in
  let opcode = Char.code head.[0] land 0x0f in
  let len = Char.code head.[1] land 0x7f in
  let len =
    if len = 126 then
      let ext = read_exact_fd fd 2 in
      (Char.code ext.[0] lsl 8) lor Char.code ext.[1]
    else if len = 127 then
      let ext = read_exact_fd fd 8 in
      let rec acc i total =
        if i = 8 then total
        else acc (i + 1) ((total lsl 8) lor Char.code ext.[i])
      in
      acc 0 0
    else len
  in
  let masked = Char.code head.[1] land 0x80 <> 0 in
  let mask = if masked then read_exact_fd fd 4 else "" in
  let payload = read_exact_fd fd len in
  let payload =
    if masked then
      String.mapi
        (fun i c -> Char.chr (Char.code c lxor Char.code mask.[i mod 4]))
        payload
    else payload
  in
  (opcode, payload)

let write_frame_fd fd opcode payload =
  let len = String.length payload in
  let head =
    if len < 126 then
      String.make 1 (Char.chr (0x80 lor opcode))
      ^ String.make 1 (Char.chr len)
    else
      String.make 1 (Char.chr (0x80 lor opcode))
      ^ String.make 1 (Char.chr 126)
      ^ String.make 1 (Char.chr (len lsr 8))
      ^ String.make 1 (Char.chr (len land 0xff))
  in
  write_all_fd fd (head ^ payload)

let write_text_fd fd text = write_frame_fd fd 1 text

(* Accept one websocket, hand the fd to [handler]; returns port
   and a done flag.  Handler exceptions land in [failed]. *)
let spawn_ws_server handler =
  let listener, port = listen_loopback () in
  let done_flag = ref false in
  let failed = ref false in
  let _thread =
    Thread.create
      (fun () ->
        (try
           let fd, _ = Unix.accept listener in
           let head = read_head_fd fd in
           write_all_fd fd (handshake_reply head 101 []);
           handler fd head;
           (try Unix.close fd with _ -> ())
         with _ -> failed := true);
        done_flag := true;
        try Unix.close listener with _ -> ())
      ()
  in
  (port, done_flag, failed)

let provider base_url max_attempts base_delay_ms : R.api_provider =
  {
    name = "test";
    base_url;
    query_params = Some [];
    headers = [];
    retry =
      {
        cfg_max_attempts = max_attempts;
        cfg_base_delay_ms = base_delay_ms;
        cfg_retry_429 = false;
        cfg_retry_5xx = false;
        cfg_retry_transport = false;
      };
    stream_idle_timeout_ms = 5000L;
  }

let session_config parser : RT.session_config =
  {
    instructions = "backend prompt";
    initial_items = [];
    delegation_ack_filler = None;
    model = Some "realtime-test-model";
    session_id = Some "conv_123";
    event_parser = parser;
    session_mode = RT.Conversational;
    output_modality = RT.Audio_modality;
  }

let next_event connection =
  with_timeout (fun () -> X.connection_next_event connection)

let json_field text path =
  match J.of_string text with
  | Error _ -> None
  | Ok json ->
      List.fold_left
        (fun acc name -> Option.bind acc (J.get name))
        (Some json) path

let json_string_field text path =
  match json_field text path with Some (J.Str value) -> Some value | _ -> None

(* ---------- realtime_websocket_e2e.rs (9) ---------- *)

let probe_e2e_session_create () =
  with_env (scrubbed_env []) (fun () ->
      let server_ok = ref false in
      let port, done_flag, failed =
        spawn_ws_server (fun fd _head ->
            let opcode, first = read_frame_fd fd in
            let first_ok =
              opcode = 1
              && json_string_field first [ "type" ] = Some "session.update"
              && json_string_field first [ "session"; "type" ]
                 = Some "quicksilver"
              && json_string_field first [ "session"; "instructions" ]
                 = Some "backend prompt"
              && json_string_field
                   first
                   [ "session"; "audio"; "input"; "format"; "type" ]
                 = Some "audio/pcm"
              && json_field first [ "session"; "audio"; "input"; "format"; "rate" ]
                 = Some (J.int 24000)
            in
            write_text_fd fd
              {|{"type":"session.updated","session":{"id":"sess_mock","instructions":"backend prompt"}}|};
            let opcode2, second = read_frame_fd fd in
            server_ok :=
              first_ok && opcode2 = 1
              && json_string_field second [ "type" ]
                 = Some "input_audio_buffer.append";
            write_text_fd fd
              {|{"type":"conversation.output_audio.delta","delta":"AQID","sample_rate":48000,"channels":1}|};
            ignore (try read_frame_fd fd with _ -> (8, "")))
      in
      let client =
        X.realtime_client_new
          (provider (Printf.sprintf "http://127.0.0.1:%d" port) 1L 1L)
      in
      match
        with_timeout (fun () ->
            X.realtime_client_connect client (session_config RT.V1) [] [])
      with
      | Some (Ok connection) ->
          let created = next_event connection in
          let sent =
            X.connection_send_audio_frame connection
              {
                RT.data = "AQID";
                sample_rate = 48000;
                num_channels = 1;
                samples_per_channel = Some 960;
                item_id = None;
              }
          in
          let audio = next_event connection in
          let closed = X.connection_close connection in
          created
          = Some
              (Ok
                 (Some
                    (RT.Session_updated
                       {
                         realtime_session_id = "sess_mock";
                         instructions = Some "backend prompt";
                       })))
          && sent = Ok ()
          && audio
             = Some
                 (Ok
                    (Some
                       (RT.Audio_out
                          {
                            RT.data = "AQID";
                            sample_rate = 48000;
                            num_channels = 1;
                            samples_per_channel = None;
                            item_id = None;
                          })))
          && closed = Ok ()
          && wait_until (fun () -> !done_flag)
          && !server_ok && not !failed
      | _ -> false)

let probe_e2e_sideband_retries_join () =
  with_env (scrubbed_env []) (fun () ->
      (* reserve then release a port; the server binds late *)
      let listener, port = listen_loopback () in
      Unix.close listener;
      let server_ok = ref false in
      let done_flag = ref false in
      let _server =
        Thread.create
          (fun () ->
            (try
               Unix.sleepf 0.02;
               let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
               Unix.setsockopt fd Unix.SO_REUSEADDR true;
               Unix.bind fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
               Unix.listen fd 4;
               let conn, _ = Unix.accept fd in
               let head = read_head_fd conn in
               write_all_fd conn (handshake_reply head 101 []);
               let _opcode, first = read_frame_fd conn in
               server_ok :=
                 json_string_field first [ "type" ] = Some "session.update"
                 && json_string_field first [ "session"; "instructions" ]
                    = Some "backend prompt";
               write_text_fd conn
                 {|{"type":"session.updated","session":{"id":"sess_joined","instructions":"backend prompt"}}|};
               ignore (read_frame_fd conn);
               Unix.close conn;
               Unix.close fd
             with _ -> ());
            done_flag := true)
          ()
      in
      let base_url = Printf.sprintf "http://127.0.0.1:%d" port in
      let client =
        X.realtime_client_with_webrtc_sideband_base_url
          (X.realtime_client_new (provider base_url 1L 100L))
          base_url
      in
      match
        with_timeout (fun () ->
            X.realtime_client_connect_webrtc_sideband client
              (session_config RT.Realtime_v2)
              "rtc_test" [] [] (X.transcript_state_create ()))
      with
      | Some (Ok connection) ->
          let event = next_event connection in
          let closed = X.connection_close connection in
          event
          = Some
              (Ok
                 (Some
                    (RT.Session_updated
                       {
                         realtime_session_id = "sess_joined";
                         instructions = Some "backend prompt";
                       })))
          && closed = Ok ()
          && wait_until (fun () -> !done_flag)
          && !server_ok
      | _ -> false)

let probe_e2e_existing_call_activation_budget () =
  with_env (scrubbed_env []) (fun () ->
      List.for_all
        (fun (status, failures, activates) ->
          let listener, port = listen_loopback () in
          let queries_ok = ref true in
          let close_seen = ref false in
          let done_flag = ref false in
          let _server =
            Thread.create
              (fun () ->
                (try
                   for _ = 1 to failures do
                     let fd, _ = Unix.accept listener in
                     let head = read_head_fd fd in
                     if not (contains head "call_id=rtc_prepared") then
                       queries_ok := false;
                     write_all_fd fd
                       (handshake_reply head status
                          [ ("content-length", "0") ]);
                     Unix.close fd
                   done;
                   if activates then begin
                     let fd, _ = Unix.accept listener in
                     let head = read_head_fd fd in
                     write_all_fd fd (handshake_reply head 101 []);
                     (* existing-call attach must not overwrite the
                        prepared session: first frame is the close *)
                     let opcode, _payload = read_frame_fd fd in
                     close_seen := opcode = 8;
                     Unix.close fd
                   end
                 with _ -> queries_ok := false);
                done_flag := true;
                try Unix.close listener with _ -> ())
              ()
          in
          let base_url = Printf.sprintf "http://127.0.0.1:%d" port in
          let client =
            X.realtime_client_with_webrtc_sideband_base_url
              (X.realtime_client_new (provider base_url 0L 1L))
              base_url
          in
          let config =
            {
              (session_config RT.Realtime_v2) with
              instructions = "unused existing-call prompt";
              model = None;
              session_id = None;
            }
          in
          let result =
            with_timeout (fun () ->
                X.realtime_client_connect_existing_call_sideband client config
                  "rtc_prepared" [] [] (X.transcript_state_create ()))
          in
          let outcome_ok =
            match (activates, result) with
            | true, Some (Ok connection) ->
                X.connection_close connection = Ok ()
            | false, Some (Error (B.Api { status = actual; _ })) ->
                actual = status
            | _ -> false
          in
          outcome_ok
          && wait_until (fun () -> !done_flag)
          && !queries_ok
          && ((not activates) || !close_seen))
        [ (404, 3, true); (404, 4, false); (410, 1, false) ])

let probe_e2e_transport_close_preserves () =
  with_env (scrubbed_env []) (fun () ->
      List.for_all
        (fun parser ->
          let close_frame = ref None in
          let port, done_flag, failed =
            spawn_ws_server (fun fd _head ->
                close_frame := Some (read_frame_fd fd))
          in
          let base_url = Printf.sprintf "http://127.0.0.1:%d" port in
          let client =
            X.realtime_client_with_webrtc_sideband_base_url
              (X.realtime_client_new (provider base_url 1L 1L))
              base_url
          in
          let config =
            {
              (session_config parser) with
              instructions = "";
              model = None;
              session_id = None;
            }
          in
          match
            with_timeout (fun () ->
                X.realtime_client_connect_existing_call_sideband client config
                  "rtc_frontend_owned" [] [] (X.transcript_state_create ()))
          with
          | Some (Ok connection) ->
              let detached =
                X.writer_close_transport (X.connection_writer connection)
              in
              let closed = X.connection_close connection in
              detached = Ok () && closed = Ok ()
              && wait_until (fun () -> !done_flag)
              && not !failed
              (* Close(Normal, "") and no application session.close *)
              && !close_frame = Some (8, "\x03\xe8")
          | _ -> false)
        [ RT.Realtime_v2; RT.Frameless_bidi ])

let probe_e2e_frameless_session_close () =
  with_env (scrubbed_env []) (fun () ->
      let frames = ref [] in
      let port, done_flag, failed =
        spawn_ws_server (fun fd _head ->
            let first = read_frame_fd fd in
            let second = read_frame_fd fd in
            frames := [ first; second ])
      in
      let base_url = Printf.sprintf "http://127.0.0.1:%d" port in
      let client =
        X.realtime_client_with_webrtc_sideband_base_url
          (X.realtime_client_new (provider base_url 1L 1L))
          base_url
      in
      let config =
        {
          (session_config RT.Frameless_bidi) with
          instructions = "";
          model = None;
          session_id = None;
        }
      in
      match
        with_timeout (fun () ->
            X.realtime_client_connect_existing_call_sideband client config
              "rtc_session_owner" [] [] (X.transcript_state_create ()))
      with
      | Some (Ok connection) ->
          X.connection_close connection = Ok ()
          && wait_until (fun () -> !done_flag)
          && not !failed
          && !frames = [ (1, {|{"type":"session.close"}|}); (8, "") ]
      | _ -> false)

let probe_e2e_send_while_next_event_waits () =
  with_env (scrubbed_env []) (fun () ->
      let port, done_flag, failed =
        spawn_ws_server (fun fd _head ->
            let _op, first = read_frame_fd fd in
            let _op2, second = read_frame_fd fd in
            if
              json_string_field first [ "type" ] = Some "session.update"
              && json_string_field second [ "type" ]
                 = Some "input_audio_buffer.append"
            then
              write_text_fd fd
                {|{"type":"session.updated","session":{"id":"sess_after_send","instructions":"backend prompt"}}|};
            ignore (try read_frame_fd fd with _ -> (8, "")))
      in
      let client =
        X.realtime_client_new
          (provider (Printf.sprintf "http://127.0.0.1:%d" port) 1L 1L)
      in
      match
        with_timeout (fun () ->
            X.realtime_client_connect client (session_config RT.V1) [] [])
      with
      | Some (Ok connection) ->
          let next_result = ref None in
          let _waiter =
            Thread.create
              (fun () -> next_result := Some (X.connection_next_event connection))
              ()
          in
          Unix.sleepf 0.05;
          let sent =
            with_timeout ~seconds:0.2 (fun () ->
                X.connection_send_audio_frame connection
                  {
                    RT.data = "AQID";
                    sample_rate = 48000;
                    num_channels = 1;
                    samples_per_channel = Some 960;
                    item_id = None;
                  })
          in
          let event_ok =
            wait_until ~seconds:2.0 (fun () -> !next_result <> None)
            &&
            match !next_result with
            | Some
                (Ok
                   (Some
                      (RT.Session_updated
                         {
                           realtime_session_id = "sess_after_send";
                           instructions = Some "backend prompt";
                         }))) ->
                true
            | _ -> false
          in
          sent = Some (Ok ()) && event_ok
          && X.connection_close connection = Ok ()
          && wait_until (fun () -> !done_flag)
          && not !failed
      | _ -> false)

let probe_e2e_disconnected_once () =
  with_env (scrubbed_env []) (fun () ->
      let port, done_flag, failed =
        spawn_ws_server (fun fd _head ->
            let _op, first = read_frame_fd fd in
            if json_string_field first [ "type" ] = Some "session.update" then
              write_frame_fd fd 8 "")
      in
      let client =
        X.realtime_client_new
          (provider (Printf.sprintf "http://127.0.0.1:%d" port) 1L 1L)
      in
      match
        with_timeout (fun () ->
            X.realtime_client_connect client (session_config RT.V1) [] [])
      with
      | Some (Ok connection) ->
          next_event connection = Some (Ok None)
          && next_event connection = Some (Ok None)
          && wait_until (fun () -> !done_flag)
          && not !failed
      | _ -> false)

let probe_e2e_ignores_unknown () =
  with_env (scrubbed_env []) (fun () ->
      let port, done_flag, failed =
        spawn_ws_server (fun fd _head ->
            let _op, _first = read_frame_fd fd in
            write_text_fd fd
              {|{"type":"response.created","response":{"id":"resp_unknown"}}|};
            write_text_fd fd
              {|{"type":"session.updated","session":{"id":"sess_after_unknown","instructions":"backend prompt"}}|};
            ignore (try read_frame_fd fd with _ -> (8, "")))
      in
      let client =
        X.realtime_client_new
          (provider (Printf.sprintf "http://127.0.0.1:%d" port) 1L 1L)
      in
      match
        with_timeout (fun () ->
            X.realtime_client_connect client (session_config RT.V1) [] [])
      with
      | Some (Ok connection) ->
          let event = next_event connection in
          event
          = Some
              (Ok
                 (Some
                    (RT.Session_updated
                       {
                         realtime_session_id = "sess_after_unknown";
                         instructions = Some "backend prompt";
                       })))
          && X.connection_close connection = Ok ()
          && wait_until (fun () -> !done_flag)
          && not !failed
      | _ -> false)

let probe_e2e_v2_handoff () =
  with_env (scrubbed_env []) (fun () ->
      let port, done_flag, failed =
        spawn_ws_server (fun fd _head ->
            let _op, _first = read_frame_fd fd in
            List.iter (write_text_fd fd)
              [
                {|{"type":"conversation.item.input_audio_transcription.completed","transcript":"delegate now"}|};
                {|{"type":"response.output_audio_transcript.delta","delta":"secret context"}|};
                {|{"type":"conversation.item.created","item":{"type":"message","role":"user","content":[{"type":"input_text","text":"<realtime_collaboration_update><voice_policy>silent_delegate</voice_policy></realtime_collaboration_update>"}]}}|};
                {|{"type":"conversation.item.done","item":{"id":"item_123","type":"function_call","name":"background_agent","call_id":"call_123","arguments":"{\"prompt\":\"delegate now\"}"}}|};
              ];
            ignore (try read_frame_fd fd with _ -> (8, "")))
      in
      let client =
        X.realtime_client_new
          (provider (Printf.sprintf "http://127.0.0.1:%d" port) 1L 1L)
      in
      match
        with_timeout (fun () ->
            X.realtime_client_connect client (session_config RT.Realtime_v2)
              [] [])
      with
      | Some (Ok connection) ->
          let e1 = next_event connection in
          let e2 = next_event connection in
          let e3 = next_event connection in
          let e4 = next_event connection in
          e1 = Some (Ok (Some (RT.Input_transcript_done "delegate now")))
          && e2 = Some (Ok (Some (RT.Output_transcript_delta "secret context")))
          && (match e3 with
              | Some (Ok (Some (RT.Conversation_item_added _))) -> true
              | _ -> false)
          && e4
             = Some
                 (Ok
                    (Some
                       (RT.Handoff_requested
                          {
                            RT.handoff_id = "call_123";
                            handoff_item_id = "item_123";
                            input_transcript = "delegate now";
                            active_transcript =
                              [
                                { RT.role = "user"; text = "delegate now" };
                                { RT.role = "assistant"; text = "secret context" };
                              ];
                          })))
          && X.connection_close connection = Ok ()
          && wait_until (fun () -> !done_flag)
          && not !failed
      | _ -> false)

(* ---------- certificate material (openssl, temp only) ---------- *)

type tls_material = {
  dir : string;
  ca_pem : string;
  second_pem : string;
  trusted_pem : string;
  leaf_cert : string;
  leaf_key : string;
}

let tls_material =
  lazy
    (let dir = fresh_dir () in
     let path name = Filename.concat dir name in
     let ca_ext = path "ca.cnf" in
     write_file ca_ext
       "[ca]\nbasicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign\n";
     let leaf_ext = path "leaf.cnf" in
     write_file leaf_ext
       "subjectAltName=DNS:localhost,IP:127.0.0.1\n";
     let self_signed name cn extensions =
       run_program "openssl"
         ([
            "req"; "-x509"; "-newkey"; "ec"; "-pkeyopt";
            "ec_paramgen_curve:P-256"; "-nodes"; "-keyout";
            path (name ^ ".key"); "-out"; path (name ^ ".pem"); "-days"; "1";
            "-subj"; "/CN=" ^ cn;
          ]
         @ extensions)
     in
     let made =
       self_signed "ca" "occx-integration-ca"
         [ "-extensions"; "ca"; "-config"; ca_ext ]
       && self_signed "second" "occx-integration-second"
            [ "-extensions"; "ca"; "-config"; ca_ext ]
       && run_program "openssl"
            [
              "req"; "-newkey"; "ec"; "-pkeyopt"; "ec_paramgen_curve:P-256";
              "-nodes"; "-keyout"; path "leaf.key"; "-out"; path "leaf.csr";
              "-subj"; "/CN=localhost";
            ]
       && run_program "openssl"
            [
              "x509"; "-req"; "-in"; path "leaf.csr"; "-CA"; path "ca.pem";
              "-CAkey"; path "ca.key"; "-CAcreateserial"; "-out";
              path "leaf.pem"; "-days"; "1"; "-extfile"; leaf_ext;
            ]
       && run_program "openssl"
            [
              "x509"; "-in"; path "ca.pem"; "-trustout"; "-out";
              path "trusted.pem";
            ]
     in
     if not made then failwith "openssl material";
     {
       dir;
       ca_pem = read_file (path "ca.pem");
       second_pem = read_file (path "second.pem");
       trusted_pem = read_file (path "trusted.pem");
       leaf_cert = path "leaf.pem";
       leaf_key = path "leaf.key";
     })

let ca_probe envs =
  let getenv name = List.assoc_opt name envs in
  H.maybe_build_rustls_client_config ~getenv ()

let ca_ok envs expected_count =
  match ca_probe envs with
  | Ok (Some config) ->
      config.H.rustls_enable_sni
      && config.H.rustls_ca_certificates = expected_count
  | _ -> false

let write_temp name contents =
  let dir = fresh_dir () in
  let path = Filename.concat dir name in
  write_file path contents;
  path

(* ---------- http-client/tests/ca_env.rs (10) ---------- *)

let probe_ca_uses_codex_env () =
  let material = Lazy.force tls_material in
  let path = write_temp "ca.pem" material.ca_pem in
  ca_ok [ ("CODEX_CA_CERTIFICATE", path) ] 1

let probe_ca_falls_back_ssl () =
  let material = Lazy.force tls_material in
  let path = write_temp "ssl.pem" material.ca_pem in
  ca_ok [ ("SSL_CERT_FILE", path) ] 1

let probe_ca_prefers_codex () =
  let material = Lazy.force tls_material in
  let path = write_temp "ca.pem" material.ca_pem in
  let bad = write_temp "bad.pem" "" in
  ca_ok [ ("CODEX_CA_CERTIFICATE", path); ("SSL_CERT_FILE", bad) ] 1

let probe_ca_multi_bundle () =
  let material = Lazy.force tls_material in
  let path =
    write_temp "bundle.pem" (material.ca_pem ^ "\n" ^ material.second_pem)
  in
  ca_ok [ ("CODEX_CA_CERTIFICATE", path) ] 2

let probe_ca_rejects_empty () =
  let path = write_temp "empty.pem" "" in
  match ca_probe [ ("CODEX_CA_CERTIFICATE", path) ] with
  | Error error ->
      let text = H.build_custom_ca_error_to_string error in
      contains text "no certificates found in PEM file"
      && contains text "CODEX_CA_CERTIFICATE"
      && contains text "SSL_CERT_FILE"
  | Ok _ -> false

let probe_ca_rejects_malformed () =
  let path =
    write_temp "malformed.pem" "-----BEGIN CERTIFICATE-----\nMIIBroken"
  in
  match ca_probe [ ("CODEX_CA_CERTIFICATE", path) ] with
  | Error error ->
      let text = H.build_custom_ca_error_to_string error in
      contains text "failed to parse PEM file"
      && contains text "CODEX_CA_CERTIFICATE"
      && contains text "SSL_CERT_FILE"
  | Ok _ -> false

let probe_ca_trusted () =
  let material = Lazy.force tls_material in
  let path = write_temp "trusted.pem" material.trusted_pem in
  ca_ok [ ("CODEX_CA_CERTIFICATE", path) ] 1

let probe_ca_bundle_crl () =
  let material = Lazy.force tls_material in
  let crl = "-----BEGIN X509 CRL-----\nMIIC\n-----END X509 CRL-----" in
  let path = write_temp "bundle_crl.pem" (material.ca_pem ^ "\n" ^ crl) in
  ca_ok [ ("CODEX_CA_CERTIFICATE", path) ] 1

(* python ssl fixture: TLS server / intercepting proxy capturing
   the decrypted request to a file. *)
let python_fixture_script =
  {|
import socket, ssl, sys, threading
mode, cert, key, capture, ready = sys.argv[1:6]
origin_port = int(sys.argv[6]) if len(sys.argv) > 6 else 0
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.minimum_version = ssl.TLSVersion.TLSv1_3
ctx.load_cert_chain(cert, key)
listener = socket.socket()
listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
listener.bind(("127.0.0.1", 0))
listener.listen(4)
with open(ready, "w") as f:
    f.write(str(listener.getsockname()[1]))
conn, _ = listener.accept()
conn.settimeout(10)
if mode == "proxy":
    head = b""
    while b"\r\n\r\n" not in head:
        chunk = conn.recv(4096)
        if not chunk:
            break
        head += chunk
    with open(capture + ".connect", "wb") as f:
        f.write(head)
    conn.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
tls = ctx.wrap_socket(conn, server_side=True)
tls.settimeout(10)
data = b""
while b"\r\n\r\n" not in data or len(data.split(b"\r\n\r\n",1)[1]) < 39:
    chunk = tls.recv(4096)
    if not chunk:
        break
    data += chunk
with open(capture, "wb") as f:
    f.write(data)
if mode == "proxy":
    origin = socket.create_connection(("127.0.0.1", origin_port), timeout=10)
    origin.sendall(data)
    response = b""
    while True:
        chunk = origin.recv(4096)
        if not chunk:
            break
        response += chunk
    tls.sendall(response)
else:
    tls.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok")
tls.close()
|}

let spawn_python_tls mode material capture origin_port =
  let dir = fresh_dir () in
  let script = Filename.concat dir "fixture.py" in
  let ready = Filename.concat dir "ready" in
  write_file script python_fixture_script;
  let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
  let pid =
    Unix.create_process "python3"
      [|
        "python3"; script; mode; material.leaf_cert; material.leaf_key;
        capture; ready; string_of_int origin_port;
      |]
      devnull devnull devnull
  in
  Unix.close devnull;
  let ready_ok =
    wait_until ~seconds:5.0 (fun () -> Sys.file_exists ready)
  in
  if not ready_ok then (pid, None)
  else (pid, int_of_string_opt (String.trim (read_file ready)))

let pool_post env_pairs url =
  with_env (scrubbed_env env_pairs) (fun () ->
      let getenv name =
        match List.assoc_opt name env_pairs with
        | Some _ as value -> value
        | None -> Sys.getenv_opt name
      in
      let pool =
        E.route_aware_pool_create
          ~factory:(H.http_client_factory H.Respect_system_proxy)
          ~route_class:H.Api ~getenv ~request_logging:false
          ~route_resolver:(fun url ->
            Ok (H.resolve_proxy_route ~getenv H.Respect_system_proxy url))
          ()
      in
      E.route_aware_pool_execute pool ~timeout_ms:8000
        {
          T.meth = "POST";
          url;
          headers = [ ("content-type", "application/x-www-form-urlencoded") ];
          body = Some "grant_type=authorization_code&code=test";
        })

let token_request_ok capture =
  Sys.file_exists capture
  &&
  let request = read_file capture in
  contains request "POST /oauth/token HTTP/1.1"
  && contains request "grant_type=authorization_code&code=test"

let probe_ca_posts_tls13 () =
  let material = Lazy.force tls_material in
  let dir = fresh_dir () in
  let capture = Filename.concat dir "capture" in
  let ca_path = Filename.concat dir "tls-ca.pem" in
  write_file ca_path material.ca_pem;
  let pid, port = spawn_python_tls "server" material capture 0 in
  let result =
    match port with
    | None -> false
    | Some port -> (
        match
          pool_post
            [ ("CODEX_CA_CERTIFICATE", ca_path) ]
            (Printf.sprintf "https://127.0.0.1:%d/oauth/token" port)
        with
        | Ok response ->
            response.T.status = 200
            && wait_until (fun () -> token_request_ok capture)
        | Error _ -> false)
  in
  (try Unix.kill pid Sys.sigterm with _ -> ());
  ignore (Unix.waitpid [] pid);
  result

let probe_ca_posts_intercepting_proxy () =
  let material = Lazy.force tls_material in
  let dir = fresh_dir () in
  let capture = Filename.concat dir "proxy-capture" in
  let ca_path = Filename.concat dir "proxy-ca.pem" in
  write_file ca_path material.ca_pem;
  (* plain HTTP origin *)
  let origin_listener, origin_port = listen_loopback () in
  let origin_capture = ref "" in
  let origin_done = ref false in
  let _origin =
    Thread.create
      (fun () ->
        (try
           let fd, _ = Unix.accept origin_listener in
           let buf = Buffer.create 1024 in
           let chunk = Bytes.create 4096 in
           let rec go () =
             let text = Buffer.contents buf in
             if
               contains text "\r\n\r\n"
               && contains text "grant_type=authorization_code&code=test"
             then text
             else
               let n = Unix.read fd chunk 0 (Bytes.length chunk) in
               if n = 0 then text
               else begin
                 Buffer.add_subbytes buf chunk 0 n;
                 go ()
               end
           in
           origin_capture := go ();
           write_all_fd fd
             "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok";
           Unix.close fd
         with _ -> ());
        origin_done := true;
        try Unix.close origin_listener with _ -> ())
      ()
  in
  let pid, proxy_port = spawn_python_tls "proxy" material capture origin_port in
  let result =
    match proxy_port with
    | None -> false
    | Some proxy_port -> (
        let proxy_url = Printf.sprintf "http://127.0.0.1:%d" proxy_port in
        match
          pool_post
            [
              ("CODEX_CA_CERTIFICATE", ca_path);
              ("HTTPS_PROXY", proxy_url);
              ("https_proxy", proxy_url);
            ]
            (Printf.sprintf "https://127.0.0.1:%d/oauth/token" origin_port)
        with
        | Error _ -> false
        | Ok response ->
            response.T.status = 200
            && wait_until (fun () -> token_request_ok capture && !origin_done)
            && contains !origin_capture "POST /oauth/token HTTP/1.1"
            && contains !origin_capture
                 "grant_type=authorization_code&code=test")
  in
  (try Unix.kill pid Sys.sigterm with _ -> ());
  ignore (Unix.waitpid [] pid);
  result

(* ---------- realtime_websocket_tls.rs (1) ---------- *)

let probe_realtime_tls_trust () =
  let material = Lazy.force tls_material in
  let dir = fresh_dir () in
  let ca_path = Filename.concat dir "ca.pem" in
  write_file ca_path material.ca_pem;
  List.for_all
    (fun trust ->
      let capture = Filename.concat dir ("capture-" ^ trust) in
      (* websocket-over-TLS fixture: python ssl then frame read *)
      let script = Filename.concat dir "ws_tls.py" in
      write_file script
        {|
import socket, ssl, sys, hashlib, base64
cert, key, capture, ready = sys.argv[1:5]
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain(cert, key)
listener = socket.socket()
listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
listener.bind(("127.0.0.1", 0))
listener.listen(4)
with open(ready, "w") as f:
    f.write(str(listener.getsockname()[1]))
conn, _ = listener.accept()
conn.settimeout(10)
try:
    tls = ctx.wrap_socket(conn, server_side=True)
except Exception:
    with open(capture, "w") as f:
        f.write("tls-rejected")
    sys.exit(0)
tls.settimeout(10)
head = b""
while b"\r\n\r\n" not in head:
    chunk = tls.recv(4096)
    if not chunk:
        break
    head += chunk
key = ""
for line in head.decode("latin1").split("\r\n"):
    if line.lower().startswith("sec-websocket-key:"):
        key = line.split(":", 1)[1].strip()
accept = base64.b64encode(hashlib.sha1((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()).decode()
tls.sendall(("HTTP/1.1 101 Switching Protocols\r\nupgrade: websocket\r\nconnection: Upgrade\r\nsec-websocket-accept: " + accept + "\r\n\r\n").encode())
frame = tls.recv(65536)
payload = b""
if len(frame) >= 2:
    length = frame[1] & 0x7f
    offset = 2
    if length == 126:
        length = int.from_bytes(frame[2:4], "big")
        offset = 4
    mask = frame[offset:offset+4]
    offset += 4
    payload = bytes(b ^ mask[i % 4] for i, b in enumerate(frame[offset:offset+length]))
with open(capture, "wb") as f:
    f.write(payload)
|};
      let ready = Filename.concat dir ("ready-" ^ trust) in
      let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
      let pid =
        Unix.create_process "python3"
          [| "python3"; script; material.leaf_cert; material.leaf_key; capture; ready |]
          devnull devnull devnull
      in
      Unix.close devnull;
      let port =
        if wait_until ~seconds:5.0 (fun () -> Sys.file_exists ready) then
          int_of_string_opt (String.trim (read_file ready))
        else None
      in
      let env_pairs =
        if trust = "custom" then
          [
            ("CODEX_CA_CERTIFICATE", ca_path);
            ( "SSL_CERT_FILE",
              Filename.concat dir "missing-lower-priority-ca.pem" );
          ]
        else [ ("CODEX_CA_CERTIFICATE", ""); ("SSL_CERT_FILE", "") ]
      in
      let outcome =
        match port with
        | None -> false
        | Some port ->
            with_env (scrubbed_env env_pairs) (fun () ->
                let client =
                  X.realtime_client_new
                    (provider
                       (Printf.sprintf "https://localhost:%d" port)
                       1L 1L)
                in
                let config =
                  {
                    (session_config RT.V1) with
                    instructions = "TLS test";
                    session_id = None;
                  }
                in
                match
                  with_timeout ~seconds:10.0 (fun () ->
                      X.realtime_client_connect client config [] [])
                with
                | Some (Ok connection) ->
                    trust = "custom"
                    && X.connection_close connection = Ok ()
                    && wait_until (fun () ->
                           Sys.file_exists capture
                           && contains (read_file capture) "session.update")
                | Some (Error error) ->
                    trust = "system"
                    && contains_ci (B.api_error_to_string error) "certificate"
                | None -> false)
      in
      (try Unix.kill pid Sys.sigterm with _ -> ());
      ignore (Unix.waitpid [] pid);
      outcome)
    [ "system"; "custom" ]

(* ---------- responses_websocket_logging.rs (1) ---------- *)

let probe_connector_results_no_payload_logs () =
  with_env (scrubbed_env []) (fun () ->
      let result_marker = "PRIVATE_CONNECTOR_FRAME_RESULT" in
      let call_id = "exec-abcd1234-bcde-4123-9abc-123456789abc" in
      let canonical =
        J.obj
          [
            ("type", J.str "response.create");
            ("model", J.str "gpt-test");
            ("stream", J.bool true);
            ( "input",
              J.arr
                [
                  J.obj
                    [
                      ("type", J.str "function_call_output");
                      ("call_id", J.str "outer");
                      ("output", J.str "one match");
                      ( "internal_chat_message_metadata_passthrough",
                        J.obj
                          [
                            ( "executed_tool_calls",
                              J.arr
                                [
                                  J.obj
                                    [
                                      ( "name",
                                        J.str "mcp__codex_apps__search" );
                                      ("arguments", J.obj []);
                                    ];
                                ] );
                          ] );
                    ];
                ] );
          ]
      in
      let body =
        B.tool_result_body_of_mcp_result
          (J.obj
             [
               ( "content",
                 J.arr
                   [
                     J.obj
                       [
                         ("type", J.str "text");
                         ("text", J.str result_marker);
                       ];
                   ] );
             ])
      in
      match body with
      | None -> false
      | Some body ->
          let body = B.tool_result_body_with_nested_call_id body call_id in
          let encoded = B.encoded_json_encode canonical in
          let observed = B.encoded_json_shared_bytes encoded in
          (match B.with_tool_results observed [ (0, 0, body) ] with
           | None -> false
           | Some wire ->
               let private_body =
                 B.encoded_json_with_private_json encoded wire
               in
               (* diagnostics projections never carry the payload,
                  plaintext or hex *)
               let hex text =
                 String.concat ""
                   (List.init (String.length text) (fun i ->
                        Printf.sprintf "%02x" (Char.code text.[i])))
               in
               let diagnostics =
                 B.tool_result_body_debug body
                 ^ H.encoded_json_debug
                     {
                       H.encoded_bytes = observed;
                       encoded_trace_bytes = None;
                       encoded_prepared = false;
                       encoded_private = true;
                       encoded_omit_from_logs = false;
                     }
               in
               let wire_ok =
                 contains wire result_marker && contains wire call_id
                 && not (contains observed result_marker)
                 && not (contains diagnostics result_marker)
                 && not (contains diagnostics call_id)
                 && not (contains diagnostics (hex result_marker))
                 && not (contains diagnostics (hex call_id))
                 && B.encoded_json_as_bytes private_body = wire
               in
               (* the private bytes reach the wire and completion
                  is received *)
               let received = ref "" in
               let port, done_flag, failed =
                 spawn_ws_server (fun fd _head ->
                     let _op, payload = read_frame_fd fd in
                     received := payload;
                     write_text_fd fd
                       {|{"type":"response.completed","response":{"id":"resp_test"}}|};
                     ignore (try read_frame_fd fd with _ -> (8, "")))
               in
               let wire_result =
                 match
                   W.connect_detailed
                     ~url:(Printf.sprintf "ws://127.0.0.1:%d/v1/responses" port)
                     ~headers:[]
                 with
                 | Some (Ok (conn, _headers)) ->
                     W.send_text conn wire;
                     let reply =
                       with_timeout (fun () -> W.recv_message conn)
                     in
                     W.close conn;
                     reply
                     = Some
                         (W.Text
                            {|{"type":"response.completed","response":{"id":"resp_test"}}|})
                 | _ -> false
               in
               wire_ok && wire_result
               && wait_until (fun () -> !done_flag)
               && not !failed
               && !received = wire))

(* ---------- responses_websocket_probe.rs (2) ---------- *)

let probe_client base_url =
  B.responses_websocket_client_new (provider base_url 1L 1L) B.dummy_auth

let probe_probe_tls_vs_io () =
  let material = Lazy.force tls_material in
  List.for_all
    (fun (serve_tls, expected_stage) ->
      let listener, port = listen_loopback () in
      let done_flag = ref false in
      let _server =
        Thread.create
          (fun () ->
            (try
               let fd, _ = Unix.accept listener in
               if serve_tls then begin
                 (* plain socket speaking first: the TLS client
                    handshake fails on certificate/protocol *)
                 let dir = fresh_dir () in
                 let script = Filename.concat dir "tls_once.py" in
                 write_file script
                   "import socket,ssl,sys\nctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)\nctx.load_cert_chain(sys.argv[1],sys.argv[2])\ns=socket.socket()\ns.bind(('127.0.0.1',0))\ns.listen(1)\nprint(s.getsockname()[1],flush=True)\nc,_=s.accept()\nc.settimeout(5)\ntry:\n ctx.wrap_socket(c,server_side=True)\nexcept Exception:\n pass\n";
                 Unix.close fd
               end
               else Unix.close fd
             with _ -> ());
            done_flag := true;
            try Unix.close listener with _ -> ())
          ()
      in
      (* serve_tls needs a real TLS endpoint: spawn python *)
      let port, pid =
        if serve_tls then begin
          let dir = fresh_dir () in
          let script = Filename.concat dir "tls_once.py" in
          let ready = Filename.concat dir "ready" in
          write_file script
            (Printf.sprintf
               "import socket,ssl\nctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)\nctx.load_cert_chain(%S,%S)\ns=socket.socket()\ns.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)\ns.bind(('127.0.0.1',0))\ns.listen(1)\nopen(%S,'w').write(str(s.getsockname()[1]))\nc,_=s.accept()\nc.settimeout(5)\ntry:\n ctx.wrap_socket(c,server_side=True)\nexcept Exception:\n pass\n"
               material.leaf_cert material.leaf_key ready);
          let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
          let pid =
            Unix.create_process "python3"
              [| "python3"; script |] devnull devnull devnull
          in
          Unix.close devnull;
          let tls_port =
            if wait_until ~seconds:5.0 (fun () -> Sys.file_exists ready) then
              int_of_string_opt (String.trim (read_file ready))
            else None
          in
          (Option.value tls_port ~default:port, Some pid)
        end
        else (port, None)
      in
      let result =
        with_env
          (scrubbed_env [ ("CODEX_CA_CERTIFICATE", ""); ("SSL_CERT_FILE", "") ])
          (fun () ->
            with_timeout (fun () ->
                B.probe_handshake
                  (probe_client
                     (Printf.sprintf "https://localhost:%d" port))
                  [] [] ~immediate_close_timeout_ms:25L))
      in
      (match pid with
       | Some pid ->
           (try Unix.kill pid Sys.sigterm with _ -> ());
           ignore (Unix.waitpid [] pid)
       | None -> ());
      ignore done_flag;
      match result with
      | Some
          (Error
             {
               B.probe_stage;
               probe_status_before = None;
               probe_headers_before = None;
               _;
             }) ->
          probe_stage = expected_stage
      | _ -> false)
    [ (true, B.Probe_tls); (false, B.Probe_unknown) ]

let probe_probe_evidence_redaction () =
  with_env (scrubbed_env []) (fun () ->
      let tracking_headers =
        [
          ("x-request-id", "fixture-request");
          ("x-oai-request-id", "fixture-oai-request");
          ("x-openai-request-id", "fixture-openai-request");
          ("cf-ray", "fixture-ray");
          ("x-ms-request-id", "fixture-ms-one");
          ("x-ms-request-id", "fixture-ms-two");
        ]
      in
      let all_headers =
        tracking_headers
        @ [
            ("x-reasoning-included", "true");
            ("openai-model", "fixture-model");
            ("set-cookie", "private-cookie");
          ]
      in
      List.for_all
        (fun (reply, expected_status, expected_close) ->
          let listener, port = listen_loopback () in
          let done_flag = ref false in
          let _server =
            Thread.create
              (fun () ->
                (try
                   let fd, _ = Unix.accept listener in
                   let head = read_head_fd fd in
                   if reply = "rejected" then
                     write_all_fd fd
                       (handshake_reply head 403
                          (all_headers @ [ ("content-length", "12") ])
                       ^ "private-body")
                   else begin
                     write_all_fd fd (handshake_reply head 101 all_headers);
                     (match reply with
                      | "empty-close" -> write_frame_fd fd 8 ""
                      | "close-reason" ->
                          write_frame_fd fd 8 "\x03\xf0private-close-reason"
                      | "hold-open" -> Unix.sleepf 0.05
                      | "malformed" -> write_all_fd fd "\x83\x00"
                      | _ -> ());
                     Unix.sleepf 0.02
                   end;
                   Unix.close fd
                 with _ -> ());
                done_flag := true;
                try Unix.close listener with _ -> ())
              ()
          in
          let timeout_ms = if reply = "hold-open" then 25L else 1000L in
          let result =
            with_timeout (fun () ->
                B.probe_handshake
                  (probe_client (Printf.sprintf "http://127.0.0.1:%d" port))
                  [] [] ~immediate_close_timeout_ms:timeout_ms)
          in
          let secrets =
            [
              "fixture-request"; "fixture-oai-request"; "fixture-ray";
              "fixture-ms"; "private-cookie"; "private-close-reason";
            ]
          in
          let outcome =
            match result with
            | Some (Ok probe) ->
                List.mem reply [ "empty-close"; "close-reason"; "hold-open" ]
                && probe.B.reasoning_included
                && probe.B.server_model_present
                && List.for_all
                     (fun secret -> not (contains (B.probe_debug probe) secret))
                     secrets
                && probe.B.probe_status = expected_status
                && List.sort compare probe.B.probe_headers
                   = List.sort compare tracking_headers
                && Option.map
                     (fun close ->
                       (close.B.close_code, close.B.close_reason))
                     probe.B.immediate_close
                   = expected_close
            | Some (Error error) ->
                B.probe_error_to_string error
                = "Responses WebSocket probe failed"
                && not (contains (B.probe_error_debug error) "private-")
                && error.B.probe_stage = B.Probe_unknown
                &&
                (match error.B.probe_error with
                 | B.Transport
                     (B.Http_error
                        { status; headers = Some headers; body; _ }) ->
                     reply = "rejected" && body = Some "private-body"
                     && status = expected_status
                     && headers
                        = all_headers @ [ ("content-length", "12") ]
                     && expected_close = None
                 | _ ->
                     reply = "malformed"
                     && error.B.probe_status_before = Some expected_status
                     && Option.map (List.sort compare) error.B.probe_headers_before
                        = Some (List.sort compare tracking_headers)
                     && expected_close = None)
            | None -> false
          in
          outcome && wait_until (fun () -> !done_flag))
        [
          ("empty-close", 101, Some ("1005", ""));
          ("close-reason", 101, Some ("1008", "private-close-reason"));
          ("hold-open", 101, None);
          ("rejected", 403, None);
          ("malformed", 101, None);
        ])

(* ---------- websocket-client dialer subprocess probes (2) ---------- *)

let probe_dialer_default_tls_ignores_ca () =
  let received = ref "" in
  let port, done_flag, failed =
    spawn_ws_server (fun fd _head ->
        let _op, payload = read_frame_fd fd in
        received := payload;
        write_text_fd fd payload;
        ignore (try read_frame_fd fd with _ -> (8, "")))
  in
  with_env
    (scrubbed_env
       [
         ( "CODEX_CA_CERTIFICATE",
           "/codex-websocket-client-nonexistent-custom-ca.pem" );
         ("SSL_CERT_FILE", "");
       ])
    (fun () ->
      (* explicit Codex TLS rejects the invalid custom CA *)
      let explicit_rejected =
        match
          H.maybe_build_rustls_client_config
            ~getenv:(fun name -> Sys.getenv_opt name)
            ()
        with
        | Error _ -> true
        | Ok _ -> false
      in
      let connector =
        L.ws_connector_new_with_tls_mode L.Ws_tls_tungstenite_default
          (Error "invalid custom CA")
      in
      let connector_ok =
        match connector with Ok _ -> true | Error _ -> false
      in
      let echo_ok =
        match
          W.connect_detailed
            ~url:(Printf.sprintf "ws://127.0.0.1:%d/v1/responses" port)
            ~headers:[]
        with
        | Some (Ok (conn, _headers)) ->
            W.send_text conn "Tungstenite default TLS";
            let reply = with_timeout (fun () -> W.recv_message conn) in
            W.close conn;
            reply = Some (W.Text "Tungstenite default TLS")
        | _ -> false
      in
      explicit_rejected && connector_ok && echo_ok
      && wait_until (fun () -> !done_flag)
      && not !failed
      && !received = "Tungstenite default TLS")

let probe_dialer_no_proxy_env () =
  List.for_all
    (fun (no_proxy, expect_proxy, proxy_tls) ->
      let material = Lazy.force tls_material in
      (* echo target; TLS target when proxy_tls via python ws fixture
         is replaced by plain target behind CONNECT for the http
         arms and a TLS-terminating python proxy for the https arm *)
      let received = ref "" in
      let target_port, target_done, target_failed =
        spawn_ws_server (fun fd _head ->
            let _op, payload = read_frame_fd fd in
            received := payload;
            write_text_fd fd payload;
            ignore (try read_frame_fd fd with _ -> (8, "")))
      in
      let proxy_listener, proxy_port = listen_loopback () in
      let connect_line = ref "" in
      let proxy_done = ref false in
      let _proxy =
        if expect_proxy && not proxy_tls then
          Thread.create
            (fun () ->
              (try
                 let fd, _ = Unix.accept proxy_listener in
                 let head = read_head_fd fd in
                 connect_line :=
                   (match String.split_on_char '\n' head with
                    | first :: _ -> String.trim first
                    | [] -> "");
                 let target =
                   Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0
                 in
                 Unix.connect target
                   (Unix.ADDR_INET (Unix.inet_addr_loopback, target_port));
                 write_all_fd fd
                   "HTTP/1.1 200 Connection Established\r\n\r\n";
                 let pump from_fd to_fd =
                   Thread.create
                     (fun () ->
                       try
                         let chunk = Bytes.create 16384 in
                         let rec go () =
                           let n =
                             Unix.read from_fd chunk 0 (Bytes.length chunk)
                           in
                           if n > 0 then begin
                             ignore (Unix.write to_fd chunk 0 n);
                             go ()
                           end
                         in
                         go ()
                       with _ -> ())
                     ()
                 in
                 ignore (pump fd target);
                 ignore (pump target fd);
                 Unix.sleepf 2.0
               with _ -> ());
              proxy_done := true)
            ()
        else Thread.create (fun () -> proxy_done := true) ()
      in
      let target_host = if proxy_tls then "localhost" else "127.0.0.1" in
      let target_scheme = if proxy_tls then "wss" else "ws" in
      let proxy_scheme = if proxy_tls then "https" else "http" in
      (* https-proxy arm: python TLS CONNECT proxy to plain target,
         client wss terminated by the same fixture cert is out of
         scope here; instead the proxy TLS layer is exercised by
         CONNECT over TLS to the plain ws target (ws scheme with
         https proxy), which is the dialer route under test. *)
      let target_scheme = if proxy_tls then "ws" else target_scheme in
      let target_host = if proxy_tls then "127.0.0.1" else target_host in
      let proxy_url =
        Printf.sprintf "%s://localhost:%d" proxy_scheme proxy_port
      in
      let https_proxy_pid = ref None in
      let https_proxy_port = ref proxy_port in
      if expect_proxy && proxy_tls then begin
        let dir = fresh_dir () in
        let script = Filename.concat dir "https_proxy.py" in
        let ready = Filename.concat dir "ready" in
        let capture = Filename.concat dir "connect" in
        write_file script
          (Printf.sprintf
             {|
import socket, ssl, threading
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain(%S, %S)
listener = socket.socket()
listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
listener.bind(("127.0.0.1", 0))
listener.listen(4)
open(%S, "w").write(str(listener.getsockname()[1]))
conn, _ = listener.accept()
conn.settimeout(10)
tls = ctx.wrap_socket(conn, server_side=True)
head = b""
while b"\r\n\r\n" not in head:
    chunk = tls.recv(4096)
    if not chunk:
        break
    head += chunk
open(%S, "wb").write(head)
target = socket.create_connection(("127.0.0.1", %d), timeout=10)
tls.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
def pump(a, b):
    try:
        while True:
            data = a.recv(16384)
            if not data:
                break
            b.sendall(data)
    except Exception:
        pass
threading.Thread(target=pump, args=(tls, target), daemon=True).start()
pump(target, tls)
|}
             material.leaf_cert material.leaf_key ready capture target_port);
        let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o600 in
        let pid =
          Unix.create_process "python3"
            [| "python3"; script |] devnull devnull devnull
        in
        Unix.close devnull;
        https_proxy_pid := Some pid;
        if wait_until ~seconds:5.0 (fun () -> Sys.file_exists ready) then
          https_proxy_port :=
            Option.value
              (int_of_string_opt (String.trim (read_file ready)))
              ~default:proxy_port;
        (* capture path is read back through connect_line below *)
        connect_line := capture
      end;
      let proxy_url =
        if proxy_tls then
          Printf.sprintf "https://localhost:%d" !https_proxy_port
        else proxy_url
      in
      let ca_path =
        let dir = fresh_dir () in
        let path = Filename.concat dir "ca.pem" in
        write_file path material.ca_pem;
        path
      in
      let env_pairs =
        [
          ( (if proxy_tls then "HTTPS_PROXY" else "HTTP_PROXY"),
            proxy_url );
          ("HTTP_PROXY", proxy_url);
          ("NO_PROXY", no_proxy);
          ("CODEX_CA_CERTIFICATE", if proxy_tls then ca_path else "");
          ("SSL_CERT_FILE", "");
        ]
      in
      let echo_ok =
        with_env (scrubbed_env env_pairs) (fun () ->
            match
              with_timeout ~seconds:8.0 (fun () ->
                  W.connect_detailed
                    ~url:
                      (Printf.sprintf "%s://%s:%d/v1/responses" target_scheme
                         target_host target_port)
                    ~headers:[])
            with
            | Some (Some (Ok (conn, _headers))) ->
                W.send_text conn "probe";
                let reply = with_timeout (fun () -> W.recv_message conn) in
                W.close conn;
                reply = Some (W.Text "probe")
            | _ -> false)
      in
      (match !https_proxy_pid with
       | Some pid ->
           (try Unix.kill pid Sys.sigterm with _ -> ());
           ignore (Unix.waitpid [] pid)
       | None -> ());
      let proxy_evidence =
        if not expect_proxy then
          (* no task services the proxy listener: success proves
             the NO_PROXY match selected the target directly *)
          match Unix.select [ proxy_listener ] [] [] 0.05 with
          | [], _, _ -> true
          | _ -> false
        else if proxy_tls then
          Sys.file_exists !connect_line
          && contains (read_file !connect_line)
               (Printf.sprintf "CONNECT 127.0.0.1:%d HTTP/1.1" target_port)
        else
          wait_until ~seconds:2.0 (fun () -> !connect_line <> "")
          && !connect_line
             = Printf.sprintf "CONNECT 127.0.0.1:%d HTTP/1.1" target_port
      in
      (try Unix.close proxy_listener with _ -> ());
      ignore proxy_done;
      echo_ok && proxy_evidence
      && wait_until (fun () -> !target_done)
      && not !target_failed
      && !received = "probe")
    [
      ("127.0.0.1", false, false);
      ("unrelated.example", true, false);
      ("unrelated.example", true, true);
    ]

(* ---------- responses-api-proxy shared OIDC custom CA (1) ---------- *)

let probe_shared_oidc_custom_ca () =
  let listener, port = listen_loopback () in
  let auth =
    RP.Federated
      (RP.federated_state_create ~provider:"ip-test"
         ~service_account:"sa-test")
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api
      ~getenv:(fun name ->
        if name = "CODEX_CA_CERTIFICATE" then
          Some "/invalid-oidc-test-ca/credential.pem"
        else None)
      ~request_logging:false
      ~route_resolver:(fun _ -> Ok H.Direct) ()
  in
  (* production pool as the exchange send, destination replaced
     with the loopback token endpoint *)
  let send (request : T.http_request) =
    match
      E.route_aware_pool_execute pool ~timeout_ms:5000
        {
          request with
          T.url = Printf.sprintf "http://127.0.0.1:%d/oauth/token" port;
        }
    with
    | Ok response -> Ok response
    | Error error ->
        Error (E.route_aware_error_to_string error)
  in
  let result =
    with_env (scrubbed_env []) (fun () ->
        RP.auth_header ~send
          ~subject_token:(fun () -> Ok "subject-token")
          auth)
  in
  let nothing_received =
    match Unix.select [ listener ] [] [] 0.1 with
    | [], _, _ -> true
    | _ -> false
  in
  Unix.close listener;
  result = Error "OpenAI workload identity token exchange failed"
  && nothing_received

(* ---------- WinHTTP proxy bypass (1, pure semantic) ---------- *)

let probe_winhttp_bypass_whitespace () =
  let origin host : P.request_origin =
    { scheme = "https"; host; port = 443 }
  in
  P.proxy_bypass_matches_origin "<local> *.corp" (origin "intranet")
  && P.proxy_bypass_matches_origin "<local> *.corp" (origin "service.corp")
  && not
       (P.proxy_bypass_matches_origin "<local> *.corp"
          (origin "service.example.com"))

(* ---------- extra permanent negative probes ---------- *)

(* A malformed CRL beside a valid certificate still fails the
   load, and a garbage-base64 certificate never counts. *)
let probe_extra_malformed_sections_fail () =
  let material = Lazy.force tls_material in
  let bad_crl =
    write_temp "bad-crl.pem"
      (material.ca_pem
      ^ "\n-----BEGIN X509 CRL-----\n!!!\n-----END X509 CRL-----")
  in
  let garbage =
    write_temp "garbage.pem"
      "-----BEGIN CERTIFICATE-----\nAAAA\n-----END CERTIFICATE-----"
  in
  (match ca_probe [ ("CODEX_CA_CERTIFICATE", bad_crl) ] with
   | Error _ -> true
   | Ok _ -> false)
  &&
  match ca_probe [ ("CODEX_CA_CERTIFICATE", garbage) ] with
  | Error _ -> true
  | Ok _ -> false

let probes =
  [
    ("uses_codex_ca_cert_env", safe probe_ca_uses_codex_env);
    ("falls_back_to_ssl_cert_file", safe probe_ca_falls_back_ssl);
    ( "prefers_codex_ca_cert_over_ssl_cert_file",
      safe probe_ca_prefers_codex );
    ("handles_multi_certificate_bundle", safe probe_ca_multi_bundle);
    ( "posts_to_tls13_server_using_custom_ca_bundle",
      safe probe_ca_posts_tls13 );
    ( "posts_to_token_origin_through_tls_intercepting_proxy_with_custom_ca_bundle",
      safe probe_ca_posts_intercepting_proxy );
    ("rejects_empty_pem_file_with_hint", safe probe_ca_rejects_empty);
    ("rejects_malformed_pem_with_hint", safe probe_ca_rejects_malformed);
    ("accepts_openssl_trusted_certificate", safe probe_ca_trusted);
    ("accepts_bundle_with_crl", safe probe_ca_bundle_crl);
    ( "realtime_ws_e2e_session_create_and_event_flow",
      safe probe_e2e_session_create );
    ( "realtime_ws_connect_webrtc_sideband_retries_join_until_server_is_available",
      safe probe_e2e_sideband_retries_join );
    ( "realtime_ws_existing_call_retries_activation_404_with_a_bounded_budget",
      safe probe_e2e_existing_call_activation_budget );
    ( "realtime_ws_existing_call_transport_close_preserves_session",
      safe probe_e2e_transport_close_preserves );
    ( "realtime_ws_frameless_session_close_still_ends_session",
      safe probe_e2e_frameless_session_close );
    ( "realtime_ws_e2e_send_while_next_event_waits",
      safe probe_e2e_send_while_next_event_waits );
    ( "realtime_ws_e2e_disconnected_emitted_once",
      safe probe_e2e_disconnected_once );
    ( "realtime_ws_e2e_ignores_unknown_text_events",
      safe probe_e2e_ignores_unknown );
    ( "realtime_ws_e2e_realtime_v2_parser_emits_handoff_requested",
      safe probe_e2e_v2_handoff );
    ("realtime_tls_selects_system_and_custom_trust", safe probe_realtime_tls_trust);
    ( "connector_results_reach_websocket_without_payload_logs",
      safe probe_connector_results_no_payload_logs );
    ( "probe_distinguishes_untrusted_certificates_from_io_failures",
      safe probe_probe_tls_vs_io );
    ( "probe_preserves_evidence_and_redacts_wire_secrets",
      safe probe_probe_evidence_redaction );
    ( "tungstenite_default_tls_mode_ignores_invalid_custom_ca_in_a_subprocess",
      safe probe_dialer_default_tls_ignores_ca );
    ( "environment_proxy_route_honors_no_proxy_in_a_subprocess",
      safe probe_dialer_no_proxy_env );
    ( "shared_oidc_transport_honors_custom_ca_in_cli_blocking_context",
      safe probe_shared_oidc_custom_ca );
    ( "proxy_bypass_matches_whitespace_separated_winhttp_entries",
      safe probe_winhttp_bypass_whitespace );
  ]

let extra_probes =
  [ ("extra_malformed_pem_sections_fail_closed", safe probe_extra_malformed_sections_fail) ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
