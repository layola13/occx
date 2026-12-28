(* par190: event/subscribe dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, 127.0.0.1 probes; 42-case subscribe matrix +
   26-case types/session.log matrix + live rounds with
   all/types/rpc/location subscribers across create/rename/
   synthetic/model-list/config/archive/delete):
   - Already matched: server.connected + immediate heartbeat,
     types valid/multi/rpc./invalid/empty/server.connected/comma/
     case/encoded/plus/space, unknown query, location query
     (ignored, global feed), HEAD, auth, Origin (incl. empty),
     Accept, gzip stream, Connection: close, HTTP/1.0, slash/case
     paths, Last-Event-ID, Expect; live types filter (created
     only, rpc none), envelope key order, durable seq.
   - Diffs fixed:
     * session.status/session.idle are defined in the event
       manifest (types query accepts them) but never published by
       the original: a types=session.status subscription receives
       only server.connected across a full execution. Ours
       published busy/idle twins at execution start/settle.
       Execution paths no longer publish them.
     * session.log: the original's default serve does not persist
       durable events (Bus persist=false), so the log answers only
       the log.synced watermark marker -- no replay frames at any
       after value, follow=true tails nothing live -- chunked,
       no cache-control. Ours replayed durable rows with
       cache-control + content-length, and follow=true bypassed
       after validation (after=-1 streamed instead of 400).
   - Residuals: Node chunked bare-404/OPTIONS framing, gzip
     byte-level, legacy Web bundle, models-dev.refreshed cascade
     rounds, header case/order + Keep-Alive. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par190: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let drain_types sub =
  let rec go acc =
    match Server_sse.poll sub with
    | Some (Ok frame) ->
        let body = String.sub frame 6 (String.length frame - 8) in
        let type_ =
          match Json.parse body with
          | Ok json -> (
              match Json.find "type" json with
              | Some (Json.String t) -> t
              | _ -> "?")
          | Error _ -> "?"
        in
        go (type_ :: acc)
    | _ -> List.rev acc
  in
  go []

let () =
  (* execution paths publish no session.status/session.idle *)
  let bus = Server_sse.create_bus () in
  let producer =
    Server_events.create ~directory:"/work" ~project_id:"proj_1"
      ~version:"2.5.1" bus
  in
  let sub = Server_sse.subscribe bus () in
  let item : Session_runner.inbox_item =
    {
      id = "msg_190";
      session_id = "ses_190";
      text = "do it";
      delivery = Session_runner.Steer;
      seq = 1;
      time_created = 42L;
    }
  in
  Server_events.publish_runner_event producer
    (Session_runner.Prompt_admitted item);
  Server_events.publish_runner_event producer
    (Session_runner.Prompt_promoted item);
  Server_events.publish_runner_event producer
    (Session_runner.Idle
       { session_id = "ses_190"; outcome = "succeeded"; error = None });
  check "no status/idle published"
    (drain_types sub
    = [
        "session.inbox.enqueued";
        "session.inbox.delivered";
        "session.execution.started";
        "session.execution.succeeded";
      ]);
  Server_sse.close bus sub;
  (* types query still accepts the defined-but-unpublished types *)
  check "status type valid" (Protocol.is_event_type "session.status");
  check "idle type valid" (Protocol.is_event_type "session.idle");
  check "connected invalid in types"
    (Server_sse.invalid_types [ "server.connected" ] <> []);
  (* session.log synced-only + chunked render *)
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:"/work" ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let request_of method_ path =
    {
      Http_server.method_;
      path;
      query = [];
      headers = [];
      body = "";
    }
  in
  ignore
    (Http_server.handle ~handler:(Server_handlers.handler ctx)
       {
         (request_of "POST" "/api/session") with
         body = "{\"id\":\"ses_par190\"}";
       });
  let response =
    Http_server.handle ~handler:(Server_handlers.handler ctx)
      (request_of "GET" "/api/experimental/session/ses_par190/log")
  in
  check "log 200" (response.status = 200);
  check "log synced only"
    (contains response.body "log.synced"
    && not (contains response.body "session.created"));
  check "log no cache-control"
    (not (List.mem_assoc "cache-control" response.headers));
  let rendered = Http_server.render_response ~keep_alive:true response in
  check "log chunked framing"
    (contains rendered "Transfer-Encoding: chunked\r\n"
    && not (contains rendered "content-length:")
    && contains rendered "0\r\n\r\n");
  print_endline "test_par190 ok"
