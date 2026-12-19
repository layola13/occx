(* par155: session fork/import/export dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, git project; 127.0.0.1 only,
   69+35+30+16 probe cases: fork/export/import method, trailing
   slash, extra segment, noauth, unknown/bad id, payload decode
   matrix, sanitize variants, dup query, bad/file location,
   fork before boundary content, archived fork/export, rich
   import roundtrip + sanitize + fork title numbering).
   Diff fixed:
   - import info.projectID and info.fork.boundary.messageID
     non-string decode said "Expected string"; original branded
     schemas say "Expected Project.ID" / "Expected
     Session.Message.ID".
   Residual: forked message id suffix is the parent row's
   durable event seq in the original (shell rows 1,4,7...);
   ours is stored index+1 (1,2,3) because session_message seq
   is the history index, not the durable event seq. Legacy
   /session/... routes are the Web shell (bundle fidelity). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par155: " ^ name)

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
  let dir = Filename.temp_file "par155" "" in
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
  let import info =
    call "POST" "/api/experimental/session/import"
      (Printf.sprintf {|{"info":%s,"messages":[]}|} info)
  in
  let base ?(project = {|"global"|}) ?(extra = "") id =
    Printf.sprintf
      {|{"id":%S,"projectID":%s,"cost":0,"tokens":{"input":0,"output":0,"reasoning":0,"cache":{"read":0,"write":0}},"time":{"created":1,"updated":2},"location":{"directory":%S}%s}|}
      id project dir extra
  in
  (* projectID branded decode *)
  let response = import (base ~project:"3" "ses_par155badproj00000000001") in
  check "projectID num status" (response.Http_server.status = 400);
  check "projectID num wording"
    (contains response.body {|Expected Project.ID\n  at [\"info\"][\"projectID\"]|});
  let response = import (base ~project:"null" "ses_par155badproj00000000002") in
  check "projectID null status" (response.Http_server.status = 400);
  check "projectID null wording"
    (contains response.body {|Expected Project.ID\n  at [\"info\"][\"projectID\"]|});
  (* fork boundary messageID branded decode *)
  let response =
    import
      (base
         ~extra:
           {|,"fork":{"sessionID":"ses_par155rich00000000000001","boundary":{"type":"through","messageID":3}}|}
         "ses_par155badbound0000000001")
  in
  check "boundary messageID num status" (response.Http_server.status = 400);
  check "boundary messageID num wording"
    (contains response.body
       {|Expected Session.Message.ID\n  at [\"info\"][\"fork\"][\"boundary\"][\"messageID\"]|});
  (* valid import still accepted *)
  let response = import (base "ses_par155ok00000000000000001") in
  check "import ok" (response.Http_server.status = 200);
  print_endline "par155 ok"
