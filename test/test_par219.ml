open Ocaml_opencode_lib

let assert_true name cond =
  if not cond then failwith ("assert failed: " ^ name)

let drain sub =
  let rec go acc =
    match Server_sse.poll sub with
    | Some (Ok frame) -> go (frame :: acc)
    | _ -> List.rev acc
  in
  go []

let types_of frames =
  List.filter_map
    (fun frame ->
      match
        Json.parse (String.trim (String.sub frame 5 (String.length frame - 5)))
      with
      | Ok json -> (
          match Json.find "type" json with
          | Some (Json.String type_) -> Some type_
          | _ -> None)
      | Error _ -> None)
    frames

let () =
  (* par190 dual-serve: session.status/idle are in the event manifest
     but never published by the original; a full turn must not emit
     them (test_server13/14 expectations predated that finding). *)
  let bus = Server_sse.create_bus () in
  let producer = Server_events.create bus in
  let sub = Server_sse.subscribe bus () in
  let model : Message.model_ref =
    { id = "m1"; providerID = "p1"; variant = None }
  in
  let publisher =
    Server_events.turn_publisher producer ~session_id:"ses_1" ~agent:"build"
      ~model ~assistant_message_id:"msg_1" ()
  in
  Server_events.turn_begin publisher ~inbox_ids:[ "in_1" ] ();
  Server_events.turn_publish_event publisher
    (Turn.Text_start { id = "t1"; native = None });
  Server_events.turn_publish_event publisher
    (Turn.Text_delta { id = "t1"; text = "hi"; native = None });
  Server_events.turn_publish_event publisher
    (Turn.Text_end { id = "t1"; text = None; native = None });
  Server_events.turn_finish publisher ~outcome:(Ok ());
  let types = types_of (drain sub) in
  assert_true "no session.status published"
    (not (List.mem "session.status" types));
  assert_true "no session.idle published"
    (not (List.mem "session.idle" types));
  assert_true "inbox delivered before step"
    (match types with
     | "session.execution.started" :: "session.inbox.delivered" :: _ -> true
     | _ -> false);
  print_endline "test_par219 ok"
