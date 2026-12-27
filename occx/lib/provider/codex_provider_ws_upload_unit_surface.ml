(* Provider unit-test surface, round twenty-nine:
   codex-api responses_websocket_upload_tests.rs (18 cases).
   Lion four-class split: pure semantic 1 (request framing),
   mock IO 17 (scripted poll transport in the
   Stream+Sink/wiremock role driving the production upload
   pump, response-stream core and connection slot; real
   threads for the waiter/retirement case), blocked 0,
   implementation detail 3 arms (cooperative-budget starvation
   pins through the receive-batch limit, the read-ahead byte
   budget pins through queued-message count, and the
   scripted socket replaces the duplex/tokio-test IO while
   every outcome/error/precedence assertion is upstream's).
   Assertions are not weakened; synthetic values only. *)

module W = Codex_responses_websocket
module E = Codex_api_error
module S = Codex_sse
module J = Codex_json

let registry_count = 18
let blocked_count = 0

let safe probe = try probe () with _ -> false

let rate_limit =
  {|{"type":"error","status":429,"error":{"code":"rate_limit_exceeded"}}|}

let created = {|{"type":"response.created","response":{"id":"resp_test"}}|}

let completed_with_usage =
  {|{"type":"response.completed","response":{"id":"resp_test","usage":{"input_tokens":1,"output_tokens":2,"total_tokens":3}}}|}

let broken_pipe = "IO error: Broken pipe (os error 32)"

let large_text () =
  let buf = Buffer.create (1200000 + 64) in
  Buffer.add_string buf {|{"type":"response.create","input":"|};
  for _ = 1 to 300000 do
    Buffer.add_string buf "\240\159\140\177"
  done;
  Buffer.add_string buf {|"}|};
  Buffer.contents buf

(* Scripted transport: inbound items are consumed in order;
   [gate] holds inbound back until the first frame starts
   (the peer reacts to the first bytes, as upstream). *)
type script = {
  inbound :
    (W.ws_inbound, W.ws_transport_error) result option list ref;
  sent : W.request_frame list ref;
  pongs : string list ref;
  order : string list ref;
  started : bool ref;
}

let make_script inbound =
  {
    inbound = ref inbound;
    sent = ref [];
    pongs = ref [];
    order = ref [];
    started = ref false;
  }

let scripted_pump ?(gate = false) ?(ready = fun _ -> W.Ws_ready (Ok ()))
    ?(start = fun _ _ -> Ok ()) ?(flush = fun _ -> W.Ws_ready (Ok ()))
    script =
  let ready_polls = ref 0 in
  let flush_polls = ref 0 in
  W.make_pump
    {
      W.poll_message =
        (fun () ->
          if gate && not !(script.started) then W.Ws_pending
          else
            match !(script.inbound) with
            | [] -> W.Ws_pending
            | item :: rest ->
                script.inbound := rest;
                W.Ws_ready item);
      poll_ready =
        (fun () ->
          incr ready_polls;
          ready !ready_polls);
      start_send =
        (fun frame ->
          script.started := true;
          script.sent := !(script.sent) @ [ frame ];
          script.order := !(script.order) @ [ "frame" ];
          start script frame);
      poll_flush =
        (fun () ->
          incr flush_polls;
          flush !flush_polls);
      queue_pong =
        (fun payload ->
          script.pongs := !(script.pongs) @ [ payload ];
          script.order := !(script.order) @ [ "pong" ]);
      wait_wake = (fun () -> Thread.delay 0.002);
      receiver_alive = (fun () -> true);
    }

let ok_msg m = Some (Ok m)

let run_upload ?(reused = false) ?(idle_timeout = 3.0)
    ?(interrupt = fun () -> None) ?(on_event_hook = fun _ -> ()) pump
    text =
  let events = ref [] in
  let completion = ref None in
  let send_error = ref None in
  let result =
    W.run_upload_response_stream pump ~text ~idle_timeout ~reused
      ~interrupt
      ~abandoned:(fun () -> false)
      ~on_event:(fun ev ->
        events := !(events) @ [ ev ];
        on_event_hook ev)
      ~on_send_error:(fun e -> send_error := e)
      ~completion ()
  in
  (result, !events, !completion, !send_error)

let is_rate_limit = function
  | Error (E.Transport_http { status = 429; body = Some body; _ }) ->
      body = rate_limit
  | _ -> false

let is_completed_id id = function
  | S.Completed { response_id; _ } -> response_id = id
  | _ -> false

(* 1. large_turn_is_one_text_message_in_bounded_frames *)
let probe_frames () =
  let at_limit = String.make W.fragment_size 'a' in
  (match W.request_frames at_limit with
  | [ frame ] ->
      frame.W.frame_is_text_message && frame.W.frame_fin
      && frame.W.frame_payload = at_limit
  | _ -> false)
  &&
  let text =
    String.make (W.fragment_size - 1) 'a'
    ^ "\240\159\140\177"
    ^ String.make W.fragment_size 'b'
  in
  let frames = W.request_frames text in
  List.length frames = 3
  && List.for_all
       (fun (index, frame) ->
         let expected =
           String.sub text (index * W.fragment_size)
             (min W.fragment_size
                (String.length text - (index * W.fragment_size)))
         in
         frame.W.frame_opcode = (if index = 0 then 1 else 0)
         && frame.W.frame_fin
            = ((index + 1) * W.fragment_size >= String.length text)
         && frame.W.frame_payload = expected
         && not frame.W.frame_is_text_message)
       (List.mapi (fun i f -> (i, f)) frames)

(* 2. ready_messages_do_not_starve_a_pending_write *)
let probe_no_starve () =
  List.for_all
    (fun message ->
      let script =
        make_script (List.init 128 (fun _ -> ok_msg message))
      in
      let pump =
        scripted_pump
          ~ready:(fun polls ->
            if polls <= 2 then W.Ws_pending else W.Ws_ready (Ok ()))
          script
      in
      match
        W.pump_send_frames pump "request"
          ~deadline:(Unix.gettimeofday () +. 3.0)
      with
      | W.Send_flushed -> !(script.inbound) <> []
      | _ -> false)
    [ W.Ws_text ""; W.Ws_ping "" ]

(* 3. backpressured_upload_bounds_read_ahead_across_frames *)
let probe_read_ahead () =
  let payload = String.make (16 * 1024) 'x' in
  let limit = W.upload_read_ahead_bytes / String.length payload in
  let script =
    make_script (List.init (2 * limit) (fun _ -> ok_msg (W.Ws_text payload)))
  in
  let pump =
    scripted_pump
      ~ready:(fun polls ->
        if polls <= 10 then W.Ws_pending else W.Ws_ready (Ok ()))
      script
  in
  match
    W.pump_send_frames pump (large_text ())
      ~deadline:(Unix.gettimeofday () +. 3.0)
  with
  | W.Send_flushed ->
      let queued = W.queued_message_count pump in
      queued <= limit
      && queued + List.length !(script.inbound) = 2 * limit
  | _ -> false

(* 4. large_request_answers_ping_before_upload_completes *)
let probe_ping_before_upload () =
  let ping = "upload heartbeat" in
  let completed =
    {|{"type":"response.completed","response":{"id":"resp_test"}}|}
  in
  let script =
    make_script [ ok_msg (W.Ws_ping ping); ok_msg (W.Ws_text completed) ]
  in
  let pong_flushed = ref false in
  let pump =
    scripted_pump
      ~ready:(fun _ ->
        if !pong_flushed then W.Ws_ready (Ok ()) else W.Ws_pending)
      ~flush:(fun _ ->
        if !(script.pongs) <> [] then pong_flushed := true;
        W.Ws_ready (Ok ()))
      script
  in
  let result, _events, completion, _ = run_upload pump (large_text ()) in
  result = Ok ()
  && !(script.pongs) = [ ping ]
  && (match !(script.order) with "pong" :: _ -> true | _ -> false)
  && String.concat ""
       (List.map (fun f -> f.W.frame_payload) !(script.sent))
     = large_text ()
  &&
  match completion with
  | Some ev -> is_completed_id "resp_test" ev
  | None -> false

(* 5. websocket_waiters_observe_reuse_or_retirement_after_the_active_request *)
let probe_waiters () =
  let script = make_script [] in
  let pump = scripted_pump script in
  let conn = W.make_upload_connection pump in
  let request_text = {|{"type":"response.create"}|} in
  let first =
    W.connection_stream_request conn ~text:request_text ~idle_timeout:6.0
      ~reused:false
  in
  let wait_sent n =
    let deadline = Unix.gettimeofday () +. 3.0 in
    while
      List.length !(script.sent) < n && Unix.gettimeofday () < deadline
    do
      Thread.delay 0.002
    done;
    List.length !(script.sent) >= n
  in
  wait_sent 1
  &&
  let closed_result = ref None in
  ignore
    (Thread.create
       (fun () -> closed_result := Some (W.connection_is_closed conn))
       ());
  Thread.delay 0.05;
  !closed_result = None
  &&
  let queued =
    W.connection_stream_request conn ~text:request_text ~idle_timeout:6.0
      ~reused:true
  in
  W.handle_cancel queued (Unix.gettimeofday () +. 0.01);
  (match W.handle_next queued ~timeout:3.0 with
  | Some
      (Error
         (E.Stream "timed out draining interrupted response")) ->
      true
  | _ -> false)
  && List.length !(script.sent) = 1
  &&
  (script.inbound := [ ok_msg (W.Ws_text completed_with_usage) ];
   match W.handle_next first ~timeout:3.0 with
   | Some (Ok ev) -> is_completed_id "resp_test" ev
   | _ -> false)
  &&
  (let deadline = Unix.gettimeofday () +. 3.0 in
   while !closed_result = None && Unix.gettimeofday () < deadline do
     Thread.delay 0.002
   done;
   !closed_result = Some false)
  &&
  let next =
    W.connection_stream_request conn ~text:request_text ~idle_timeout:6.0
      ~reused:true
  in
  wait_sent 2
  &&
  let deadline = Unix.gettimeofday () +. 3.0 in
  W.handle_cancel next deadline;
  W.handle_abandon next;
  W.connection_is_closed conn && Unix.gettimeofday () < deadline

(* 6. cyber_fallback_requires_the_matching_failure_on_fresh_and_reused_sockets *)
let probe_cyber () =
  List.for_all
    (fun (reused, wrapped, advisory_id, terminal_id, eligible) ->
      let error_json =
        {|{"code":"cyber_policy","codex_cyber_fallback":"daybreak_blue_v1"}|}
      in
      let advisory =
        Printf.sprintf {|{"type":"error","response_id":"%s",%s"error":%s}|}
          advisory_id
          (if wrapped then {|"status":400,|} else "")
          error_json
      in
      let script =
        make_script
          [
            ok_msg
              (W.Ws_text
                 {|{"type":"response.created","response":{"id":"a","access_programs":null}}|});
            ok_msg (W.Ws_text advisory);
            ok_msg
              (W.Ws_text
                 {|{"type":"responsesapi.websocket_timing","timing_metrics":{"response_id":"a"}}|});
            ok_msg
              (W.Ws_text
                 (Printf.sprintf
                    {|{"type":"response.failed","response":{"id":"%s","status":"failed","access_programs":null,"output":[],"error":%s,"usage":{"input_tokens":18,"output_tokens":0,"total_tokens":18}}}|}
                    terminal_id error_json));
          ]
      in
      let pump = scripted_pump script in
      let result, events, _completion, _ =
        run_upload ~reused pump {|{"type":"response.create"}|}
      in
      (match events with
      | [ S.Created { response_id = Some "a"; _ } ] -> true
      | _ -> false)
      &&
      match result with
      | Error (E.Cyber_policy { context; _ }) ->
          (context.E.fallback <> None) = eligible
          &&
          (match context.E.token_usage with
          | Some usage -> eligible && J.get_int "total_tokens" usage = Some 18
          | None -> not eligible)
      | _ -> false)
    [
      (true, false, "a", "a", true);
      (true, true, "a", "a", true);
      (true, true, "a", "b", false);
      (false, false, "a", "a", true);
      (false, false, "b", "b", false);
      (false, true, "b", "b", false);
    ]

(* 7. websocket_completion_only_carries_one_matching_measurement *)
let probe_timing () =
  List.for_all
    (fun (timing_ids, expected) ->
      let timing_message id =
        Printf.sprintf
          {|{"type":"responsesapi.websocket_timing","timing_metrics":{"response_id":"%s","critical_path":{"scope":"response","num_engine_calls":1,"engine_iapi_total_ms":80,"sampling_and_stream_total_ms":60}}}|}
          id
      in
      let script =
        make_script
          (ok_msg (W.Ws_text created)
           :: List.map
                (fun id -> ok_msg (W.Ws_text (timing_message id)))
                timing_ids
           @ [ ok_msg (W.Ws_text completed_with_usage) ])
      in
      let pump = scripted_pump script in
      let result, events, completion, _ =
        run_upload pump {|{"type":"response.create"}|}
      in
      result = Ok ()
      && (match events with [ S.Created _ ] -> true | _ -> false)
      &&
      match completion with
      | Some (S.Completed { engine_timing; _ }) -> (
          match (engine_timing, expected) with
          | None, false -> true
          | Some timing, true -> (
              match timing.S.timing_completed with
              | Some durations ->
                  durations.S.ttft_ms = 20.0
                  && durations.S.generation_ms = 60.0
              | None -> false)
          | _ -> false)
      | _ -> false)
    [
      ([ "resp_test" ], true);
      ([ "resp_other" ], false);
      ([ "resp_test"; "resp_test" ], false);
    ]

(* 8. idle_size_close_is_not_an_upload_rejection *)
let probe_idle_size_close () =
  let script = make_script [ ok_msg (W.Ws_close (Some 1009)) ] in
  let pump = scripted_pump script in
  let result, _events, _completion, _ = run_upload pump (large_text ()) in
  (match result with
  | Error (E.Stream "Connection closed normally") -> true
  | _ -> false)
  && !(script.sent) = []

(* 9. size_close_before_first_frame_is_not_an_upload_rejection *)
let probe_size_close_before_first () =
  let script = make_script [ ok_msg (W.Ws_close (Some 1009)) ] in
  let pump = scripted_pump script in
  match
    W.pump_send_frames pump "request"
      ~deadline:(Unix.gettimeofday () +. 3.0)
  with
  | W.Send_not_started _ -> true
  | _ -> false

(* 10. size_close_after_partial_first_frame_write_error_rejects_upload *)
let probe_size_close_partial () =
  let inbound =
    List.init 64 (fun _ -> ok_msg (W.Ws_ping ""))
    @ [ ok_msg (W.Ws_close (Some 1009)) ]
  in
  let script = make_script inbound in
  let pump =
    scripted_pump ~gate:true
      ~start:(fun _ _ -> Error (W.Ws_io_error broken_pipe))
      ~flush:(fun _ -> W.Ws_pending)
      script
  in
  let result, _events, _completion, _ = run_upload pump (large_text ()) in
  result = Error E.Websocket_message_too_large

(* 11. upload_reports_size_close_without_waiting_for_remaining_bytes *)
let probe_size_close_upload () =
  let script = make_script [ ok_msg (W.Ws_close (Some 1009)) ] in
  let pump =
    scripted_pump ~gate:true ~flush:(fun _ -> W.Ws_pending) script
  in
  let result, _events, _completion, _ = run_upload pump (large_text ()) in
  result = Error E.Websocket_message_too_large

(* 12. upload_preserves_peer_error_before_size_close *)
let probe_peer_before_size () =
  let script =
    make_script
      [ ok_msg (W.Ws_text rate_limit); ok_msg (W.Ws_close (Some 1009)) ]
  in
  let pump =
    scripted_pump ~gate:true ~flush:(fun _ -> W.Ws_pending) script
  in
  let result, _events, _completion, _ = run_upload pump (large_text ()) in
  is_rate_limit result

(* 13. upload_reports_policy_revocation_before_buffered_peer_error *)
let probe_policy_revocation () =
  let revoked = W.Ws_policy_denied E.Denied_revoked in
  let is_policy = function
    | Error (E.Transport_policy E.Denied_revoked) -> true
    | _ -> false
  in
  (* write error is the revocation, peer error already buffered *)
  let script1 = make_script [ ok_msg (W.Ws_text rate_limit) ] in
  let pump1 =
    scripted_pump ~start:(fun _ _ -> Error revoked) script1
  in
  let result1, events1, _, _ = run_upload pump1 (large_text ()) in
  is_policy result1 && events1 = []
  &&
  (* write fails, revocation surfaces on the recovery read *)
  let script2 =
    make_script [ ok_msg (W.Ws_text rate_limit); Some (Error revoked) ]
  in
  let pump2 =
    scripted_pump
      ~start:(fun _ _ -> Error (W.Ws_io_error broken_pipe))
      script2
  in
  let result2, _, _, _ = run_upload pump2 (large_text ()) in
  is_policy result2
  &&
  (* ping during the final read, pong flush is revoked *)
  let script3 =
    make_script [ ok_msg (W.Ws_text rate_limit); ok_msg (W.Ws_ping "") ]
  in
  let pump3 =
    scripted_pump
      ~start:(fun _ _ -> Error (W.Ws_io_error broken_pipe))
      ~flush:(fun _ -> W.Ws_ready (Error revoked))
      script3
  in
  let result3, _, _, _ = run_upload pump3 (large_text ()) in
  is_policy result3

(* 14. upload_preserves_peer_error_when_send_times_out *)
let probe_send_timeout () =
  let script = make_script [ ok_msg (W.Ws_text rate_limit) ] in
  let pump = scripted_pump ~flush:(fun _ -> W.Ws_pending) script in
  let result, _events, _completion, send_error =
    run_upload ~idle_timeout:0.05 pump (large_text ())
  in
  is_rate_limit result
  && send_error
     = Some (E.Stream "idle timeout sending websocket request")

(* 15. upload_delivers_buffered_peer_error_before_local_write_error *)
let probe_buffered_peer () =
  let script = make_script [ ok_msg (W.Ws_text rate_limit) ] in
  let pump =
    scripted_pump
      ~start:(fun _ _ -> Error (W.Ws_io_error broken_pipe))
      script
  in
  let result, _events, _completion, send_error =
    run_upload pump (large_text ())
  in
  is_rate_limit result && send_error = Some (E.Stream broken_pipe)

(* 16. upload_reports_write_error_after_incomplete_response *)
let probe_write_error_incomplete () =
  let script = make_script [ ok_msg (W.Ws_text created) ] in
  let pump =
    scripted_pump
      ~start:(fun _ _ -> Error (W.Ws_io_error broken_pipe))
      script
  in
  let result, events, _completion, send_error =
    run_upload pump (large_text ())
  in
  result = Error (E.Stream broken_pipe)
  && send_error = Some (E.Stream broken_pipe)
  && (match events with [ S.Created _ ] -> true | _ -> false)

(* 17. close_before_sending_interrupt_preserves_completion_usage *)
let probe_close_before_interrupt () =
  let script =
    make_script
      [
        ok_msg (W.Ws_text created);
        ok_msg (W.Ws_text completed_with_usage);
        ok_msg (W.Ws_close None);
      ]
  in
  let pump = scripted_pump ~gate:true script in
  let interrupt = ref None in
  let _result, _events, completion, _ =
    run_upload
      ~interrupt:(fun () -> !interrupt)
      ~on_event_hook:(function
        | S.Created _ ->
            interrupt :=
              Some (W.Interrupt_cancel (Unix.gettimeofday () +. 3.0))
        | _ -> ())
      pump (large_text ())
  in
  match completion with
  | Some (S.Completed { token_usage = Some usage; _ }) ->
      usage.S.total_tokens = 3L
  | _ -> false

(* 18. idle_ping_finishes_pong_after_write_backpressure *)
let probe_idle_ping () =
  let payload = "idle heartbeat under write pressure" in
  let script = make_script [ ok_msg (W.Ws_ping payload) ] in
  let pong_flushed = ref false in
  let pump =
    scripted_pump
      ~flush:(fun polls ->
        if polls <= 2 then W.Ws_pending
        else begin
          pong_flushed := true;
          W.Ws_ready (Ok ())
        end)
      script
  in
  match
    W.pump_run_idle pump
      ~command_available:(fun () -> !pong_flushed)
      ~deadline:(Unix.gettimeofday () +. 3.0)
  with
  | Ok `Command -> !(script.pongs) = [ payload ] && !pong_flushed
  | _ -> false

(* extra: policy denial bridges to Fatal with upstream wording,
   never a generic stream error *)
let probe_extra_policy_bridge () =
  match E.map_api_error (E.Transport_policy E.Denied_revoked) with
  | E.Err_fatal "application network permission was revoked", None ->
      true
  | _ -> false

(* extra: an idle transport error before the first frame is
   not an upload rejection and nothing is sent *)
let probe_extra_idle_io () =
  let script =
    make_script [ Some (Error (W.Ws_io_error "idle boom")) ]
  in
  let pump = scripted_pump script in
  let result, _events, _completion, _ = run_upload pump (large_text ()) in
  result = Error (E.Stream "idle boom") && !(script.sent) = []

let probes =
  [
    ("large_turn_is_one_text_message_in_bounded_frames", safe probe_frames);
    ("ready_messages_do_not_starve_a_pending_write", safe probe_no_starve);
    ( "backpressured_upload_bounds_read_ahead_across_frames",
      safe probe_read_ahead );
    ( "large_request_answers_ping_before_upload_completes",
      safe probe_ping_before_upload );
    ( "websocket_waiters_observe_reuse_or_retirement_after_the_active_request",
      safe probe_waiters );
    ( "cyber_fallback_requires_the_matching_failure_on_fresh_and_reused_sockets",
      safe probe_cyber );
    ( "websocket_completion_only_carries_one_matching_measurement",
      safe probe_timing );
    ("idle_size_close_is_not_an_upload_rejection", safe probe_idle_size_close);
    ( "size_close_before_first_frame_is_not_an_upload_rejection",
      safe probe_size_close_before_first );
    ( "size_close_after_partial_first_frame_write_error_rejects_upload",
      safe probe_size_close_partial );
    ( "upload_reports_size_close_without_waiting_for_remaining_bytes",
      safe probe_size_close_upload );
    ( "upload_preserves_peer_error_before_size_close",
      safe probe_peer_before_size );
    ( "upload_reports_policy_revocation_before_buffered_peer_error",
      safe probe_policy_revocation );
    ( "upload_preserves_peer_error_when_send_times_out",
      safe probe_send_timeout );
    ( "upload_delivers_buffered_peer_error_before_local_write_error",
      safe probe_buffered_peer );
    ( "upload_reports_write_error_after_incomplete_response",
      safe probe_write_error_incomplete );
    ( "close_before_sending_interrupt_preserves_completion_usage",
      safe probe_close_before_interrupt );
    ( "idle_ping_finishes_pong_after_write_backpressure",
      safe probe_idle_ping );
  ]

let extra_probes =
  [
    ("extra_policy_denial_bridges_to_fatal", safe probe_extra_policy_bridge);
    ("extra_idle_io_error_sends_nothing", safe probe_extra_idle_io);
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
