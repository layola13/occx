(* par137: session prompt/command/shell dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, git project, mock provider on
   127.0.0.1; 108 decode/admission cases + 53 controlled
   execution scenarios). Decode/not-found/id-reuse shapes already
   matched. Diffs fixed:
   - prompt with resume not false (and command template prompts)
     appended the user message straight to history, so queue
     delivery and prompts sent while busy were delivered in the
     current turn, ahead of the assistant reply. The original
     always admits into the inbox: steer promotes before the
     next model call, queue promotes one at a time after the
     current work finishes, each with its own assistant message
     and a single idle marker at the end of the drain.
   - the goal idle hook promoted waiting inbox input and recursed
     inside the same turn, merging queued input into it; only a
     goal continuation admitted by the hook recurses there now.
   - the settled assistant message lacked snapshot/rawFinish/cost
     (they only rode the step.ended event); the publisher now
     records the terminal fields for the message fold. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par137: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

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
  let dir = Filename.temp_file "par137" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  Server_gap.default_state.Server_gap.directory <- dir;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?(body = "") () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ~body ())
  in
  let sid = "ses_par137" in
  let created =
    call "POST" "/api/session"
      ~body:(Printf.sprintf "{\"id\":%S}" sid) ()
  in
  check "create" (created.Http_server.status < 300);
  let session =
    match Session_store.get store sid with
    | Some session -> session
    | None -> failwith "par137: session missing"
  in
  let prompt body =
    call "POST" ("/api/session/" ^ sid ^ "/prompt") ~body ()
  in
  let inbox () = call "GET" ("/api/session/" ^ sid ^ "/inbox") () in
  let messages () =
    call "GET" ("/api/session/" ^ sid ^ "/message?order=asc") ()
  in
  (* queue held, then steer: both admit to the inbox, neither is
     in history before execution promotes them *)
  let r =
    prompt
      "{\"text\":\"queued-one\",\"delivery\":\"queue\",\"resume\":false}"
  in
  check "queue admit" (r.Http_server.status = 200);
  let r = prompt "{\"text\":\"steer-one\",\"delivery\":\"steer\"}" in
  check "steer admit" (r.Http_server.status = 200);
  check "steer response delivery"
    (contains r.Http_server.body "\"delivery\":\"steer\"");
  let r = inbox () in
  check "inbox holds both"
    (contains r.Http_server.body "queued-one"
    && contains r.Http_server.body "steer-one");
  let r = messages () in
  check "history empty before promote"
    (not (contains r.Http_server.body "steer-one"));
  check "pending input"
    (Session_deep.has_pending_input ctx.Server_handlers.deep sid);
  (* idle boundary: steers promote, queue stays parked *)
  let promoted =
    Session_deep.promote_inbox ~reach:`Input ctx.Server_handlers.deep
      session
  in
  check "promote steers only" (promoted = 1);
  let r = messages () in
  check "steer delivered" (contains r.Http_server.body "steer-one");
  check "queue still parked"
    (not (contains r.Http_server.body "queued-one"));
  let r = inbox () in
  check "queue in inbox" (contains r.Http_server.body "queued-one");
  (* step boundary does not reach into the queue *)
  let promoted =
    Session_deep.promote_inbox ctx.Server_handlers.deep session
  in
  check "step boundary keeps queue" (promoted = 0);
  (* next idle boundary promotes the one queued item *)
  let promoted =
    Session_deep.promote_inbox ~reach:`Input ctx.Server_handlers.deep
      session
  in
  check "promote queue" (promoted = 1);
  check "no pending input"
    (not (Session_deep.has_pending_input ctx.Server_handlers.deep sid));
  (* prompt id reuse after delivery returns the original item *)
  let r =
    prompt
      "{\"id\":\"msg_dddddddddddddddddddddddddd\",\"text\":\"orig\",\"resume\":false}"
  in
  check "id admit" (r.Http_server.status = 200);
  ignore
    (Session_deep.promote_inbox ~reach:`Input ctx.Server_handlers.deep
       session);
  let r =
    prompt
      "{\"id\":\"msg_dddddddddddddddddddddddddd\",\"text\":\"diff\",\"resume\":false}"
  in
  check "id reuse original"
    (r.Http_server.status = 200
    && contains r.Http_server.body "\"text\":\"orig\"");
  (* shell: synthetic notification admits to the inbox, shell
     message settles in history *)
  let r =
    call "POST" ("/api/session/" ^ sid ^ "/shell")
      ~body:"{\"command\":\"echo shell137\"}" ()
  in
  check "shell status" (r.Http_server.status = 204);
  let r = inbox () in
  check "shell synthetic in inbox"
    (contains r.Http_server.body "background-result");
  let r = messages () in
  check "shell message in history"
    (contains r.Http_server.body "\"command\":\"echo shell137\"");
  (* command unknown still 404 shape *)
  let r =
    call "POST" ("/api/session/" ^ sid ^ "/command")
      ~body:"{\"name\":\"nosuchcmd137\",\"text\":\"\"}" ()
  in
  check "command not found"
    (r.Http_server.status = 404
    && contains r.Http_server.body "CommandNotFoundError");
  print_endline "par137 ok"
