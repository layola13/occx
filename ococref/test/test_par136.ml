(* par136: session fork/import/export dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, git project; 127.0.0.1 only,
   78+64+45 probe cases). Diffs fixed:
   - import payload decode only checked info.id/projectID and
     message id/type; the rest fell through to a generic
     "Failed to import session: Bad Request" or was accepted
     (title/agent/model/metadata/permissions type errors).
     Now Session.Info and Session.Message.Info decode in schema
     order with original Expected/Missing wording.
   - fork info tokens aggregated copied history; original fork
     starts at zero (stored column authoritative for imports).
   - forked message ids suffixed with 0-based seq; original seq
     is 1-based (_1, _2).
   - export ?sanitize duplicated was accepted; original 400.
   - import location pointing at a file gained subpath; empty
     metadata {} was dropped.
   Residual: float token counts truncate (int column). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par136: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path body =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
          application/json\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par136" "" in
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
  let call method_ path body =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path body)
  in
  let info ?(extra = "") id =
    Printf.sprintf
      {|{"id":%S,"projectID":"global","title":"T","cost":0.75,"tokens":{"input":30,"output":12,"reasoning":1,"cache":{"read":2,"write":3}},"time":{"created":111,"updated":222},"metadata":{},"location":{"directory":%S}%s}|}
      id dir extra
  in
  let messages =
    {|[{"id":"msg_aaaaaaaaaaaaaaaaaaaaaaaaaa","type":"user","time":{"created":1000},"text":"hello","files":[],"agents":[],"skills":[]},{"id":"msg_bbbbbbbbbbbbbbbbbbbbbbbbbb","type":"assistant","time":{"created":2000,"completed":3000},"agent":"build","model":{"id":"m1","providerID":"p1"},"cost":0.5,"tokens":{"input":10,"output":5,"reasoning":1,"cache":{"read":2,"write":3}},"finish":"stop","content":[{"type":"text","text":"answer"}]}]|}
  in
  let import id extra msgs =
    call "POST" "/api/experimental/session/import"
      (Printf.sprintf {|{"info":%s,"messages":%s}|} (info ~extra id) msgs)
  in
  (* import preserves stored tokens + empty metadata *)
  let response = import "ses_par136import000000000001" "" messages in
  check "import status" (response.Http_server.status = 200);
  check "import stored tokens"
    (contains response.body {|"tokens":{"input":30|});
  check "import empty metadata" (contains response.body {|"metadata":{}|});
  (* fork: zero tokens, 1-based copied ids *)
  let response =
    call "POST" "/api/session/ses_par136import000000000001/fork" "{}"
  in
  check "fork status" (response.Http_server.status = 200);
  check "fork zero tokens"
    (contains response.body {|"tokens":{"input":0,"output":0|});
  let fork_id =
    match Json.parse response.body with
    | Ok json -> (
        match Json.find "data" json with
        | Some data -> (
            match Json.find "id" data with
            | Some (Json.String id) -> id
            | _ -> failwith "fork id")
        | None -> failwith "fork data")
    | Error _ -> failwith "fork json"
  in
  let response =
    call "GET"
      ("/api/experimental/session/" ^ fork_id ^ "/export")
      ""
  in
  check "export fork ids 1-based"
    (contains response.body "_1\"" && contains response.body "_2\""
    && not (contains response.body "_0\""));
  (* export sanitize duplicate query *)
  let response =
    call "GET"
      "/api/experimental/session/ses_par136import000000000001/export?sanitize=true&sanitize=false"
      ""
  in
  check "export dup sanitize 400" (response.Http_server.status = 400);
  check "export dup sanitize wording"
    (contains response.body "Expected \\\"true\\\" | \\\"false\\\"");
  (* import info decode wording *)
  let import_raw body = call "POST" "/api/experimental/session/import" body in
  let expect name body needle =
    let response = import_raw body in
    check (name ^ " status") (response.Http_server.status = 400);
    check (name ^ " wording") (contains response.body needle)
  in
  let with_info info_json =
    Printf.sprintf {|{"info":%s,"messages":[]}|} info_json
  in
  let base id =
    Printf.sprintf
      {|{"id":%S,"projectID":"global","cost":0,"tokens":{"input":0,"output":0,"reasoning":0,"cache":{"read":0,"write":0}},"time":{"created":1,"updated":2},"location":{"directory":%S}}|}
      id dir
  in
  expect "title num"
    (with_info
       (Printf.sprintf
          {|{"id":"ses_par136badtitle0000000001","projectID":"global","title":5,"cost":0,"tokens":{"input":0,"output":0,"reasoning":0,"cache":{"read":0,"write":0}},"time":{"created":1,"updated":2},"location":{"directory":%S}}|}
          dir))
    "Expected string\\n  at [\\\"info\\\"][\\\"title\\\"]";
  expect "cost str"
    (with_info
       (Printf.sprintf
          {|{"id":"ses_par136badcost00000000001","projectID":"global","cost":"x","tokens":{"input":0,"output":0,"reasoning":0,"cache":{"read":0,"write":0}},"time":{"created":1,"updated":2},"location":{"directory":%S}}|}
          dir))
    "Expected Money.USD\\n  at [\\\"info\\\"][\\\"cost\\\"]";
  expect "missing location"
    (with_info
       {|{"id":"ses_par136noloc0000000000001","projectID":"global","cost":0,"tokens":{"input":0,"output":0,"reasoning":0,"cache":{"read":0,"write":0}},"time":{"created":1,"updated":2}}|})
    "Missing key\\n  at [\\\"info\\\"][\\\"location\\\"]";
  expect "parent bad"
    (with_info
       (Printf.sprintf
          {|{"id":"ses_par136badparent000000001","parentID":"xyz","projectID":"global","cost":0,"tokens":{"input":0,"output":0,"reasoning":0,"cache":{"read":0,"write":0}},"time":{"created":1,"updated":2},"location":{"directory":%S}}|}
          dir))
    "at [\\\"info\\\"][\\\"parentID\\\"]";
  expect "perms bad"
    (with_info
       (Printf.sprintf
          {|{"id":"ses_par136badperms0000000001","projectID":"global","cost":0,"tokens":{"input":0,"output":0,"reasoning":0,"cache":{"read":0,"write":0}},"time":{"created":1,"updated":2},"permissions":[{"action":1,"resource":"*","effect":"allow"}],"location":{"directory":%S}}|}
          dir))
    "at [\\\"info\\\"][\\\"permissions\\\"][0][\\\"action\\\"]";
  (* message decode wording *)
  expect "msg no text"
    (Printf.sprintf {|{"info":%s,"messages":[{"id":"msg_cccccccccccccccccccccccccc","type":"user","time":{"created":1}}]}|}
       (base "ses_par136msgnotext000000001"))
    "Missing key\\n  at [\\\"messages\\\"][0][\\\"text\\\"]";
  expect "msg bad type"
    (Printf.sprintf {|{"info":%s,"messages":[{"id":"msg_cccccccccccccccccccccccccc","type":"bogus","time":{"created":1}}]}|}
       (base "ses_par136msgbadtype00000001"))
    "Expected Session.Message.Info\\n  at [\\\"messages\\\"][0]";
  expect "msg shell no id"
    (Printf.sprintf {|{"info":%s,"messages":[{"id":"msg_cccccccccccccccccccccccccc","type":"shell","time":{"created":1},"command":"ls","status":"exited"}]}|}
       (base "ses_par136msgshell0000000001"))
    "Missing key\\n  at [\\\"messages\\\"][0][\\\"shellID\\\"]";
  expect "msg compaction no status"
    (Printf.sprintf {|{"info":%s,"messages":[{"id":"msg_cccccccccccccccccccccccccc","type":"compaction","time":{"created":1},"reason":"manual"}]}|}
       (base "ses_par136msgcompact00000001"))
    "Missing key\\n  at [\\\"messages\\\"][0][\\\"status\\\"]";
  print_endline "par136 ok"
