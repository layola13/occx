(* par156: prompt/command inbox dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, mock provider on 127.0.0.1; 63-case
   decode/lifecycle matrix + controlled wake/event scenarios).
   Decode/method/location/not-found shapes already matched.
   Diffs fixed:
   - PATCH inbox queue -> steer did not wake execution, so a held
     item stayed parked; the original wakes (steer -> queue does
     not), delivering before the next model call.
   - session.inbox.delivery.changed / session.inbox.cancelled
     were never published; the original publishes them (no
     envelope location) only when an own pending item actually
     changes/is removed, not for unknown/delivered cancels. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par156: " ^ name)

let request_of method_ path ?(body = "") () =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par156" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  Server_gap.default_state.Server_gap.directory <- dir;
  let store = Session_store.create_store () in
  let wakes = ref [] in
  let cancelled = ref [] in
  let changed = ref [] in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1"
      ~prompt_wake_inbox:(fun ~session_id ~inbox_id ->
        wakes := (session_id, inbox_id) :: !wakes)
      ~on_inbox_cancelled:(fun ~session_id ~inbox_id ->
        cancelled := (session_id, inbox_id) :: !cancelled)
      ~on_inbox_delivery_changed:(fun ~session_id ~inbox_id ~delivery ->
        changed := (session_id, inbox_id, delivery) :: !changed)
      store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?(body = "") () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ~body ())
  in
  let sid = "ses_par156" in
  let created =
    call "POST" "/api/session" ~body:(Printf.sprintf "{\"id\":%S}" sid) ()
  in
  check "create" (created.Http_server.status < 300);
  let prompt id text delivery =
    call "POST"
      ("/api/session/" ^ sid ^ "/prompt")
      ~body:
        (Printf.sprintf
           "{\"id\":%S,\"text\":%S,\"delivery\":%S,\"resume\":false}" id
           text delivery)
      ()
  in
  let update id delivery =
    call "PATCH"
      ("/api/session/" ^ sid ^ "/inbox/" ^ id)
      ~body:(Printf.sprintf "{\"delivery\":%S}" delivery)
      ()
  in
  let cancel id =
    call "DELETE" ("/api/session/" ^ sid ^ "/inbox/" ^ id) ()
  in
  check "queue admit" ((prompt "msg_q1" "first" "queue").status = 200);
  check "steer admit" ((prompt "msg_s1" "second" "steer").status = 200);
  check "no wake on held admit" (!wakes = []);
  (* steer -> queue: event, no wake *)
  check "steer to queue" ((update "msg_s1" "queue").status = 204);
  check "changed event"
    (!changed = [ (sid, "msg_s1", "queue") ]);
  check "no wake on queue" (!wakes = []);
  (* cancel pending: cancelled event; unknown cancel silent *)
  check "cancel pending" ((cancel "msg_s1").status = 204);
  check "cancelled event" (!cancelled = [ (sid, "msg_s1") ]);
  check "cancel unknown" ((cancel "msg_nope").status = 204);
  check "no event for unknown cancel"
    (!cancelled = [ (sid, "msg_s1") ]);
  check "cancel again" ((cancel "msg_s1").status = 204);
  check "no event for repeat cancel"
    (!cancelled = [ (sid, "msg_s1") ]);
  (* update unknown: conflict, no event, no wake *)
  check "update unknown" ((update "msg_nope" "steer").status = 409);
  check "no changed event for unknown"
    (!changed = [ (sid, "msg_s1", "queue") ]);
  check "still no wake" (!wakes = []);
  (* queue -> steer: event + wake naming the item *)
  check "queue to steer" ((update "msg_q1" "steer").status = 204);
  check "changed events"
    (!changed
    = [ (sid, "msg_q1", "steer"); (sid, "msg_s1", "queue") ]);
  check "wake on steer" (!wakes = [ (sid, "msg_q1") ]);
  (* same-mode update conflicts and does not re-wake *)
  check "same mode conflict" ((update "msg_q1" "steer").status = 409);
  check "no second wake" (!wakes = [ (sid, "msg_q1") ])
