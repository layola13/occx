(* par142: project/worktree dual-serve vs original v2.5.1
   (fresh HOME, git + non-git, 127.0.0.1 probes, 95+43 cases):
   - Already matched: project list/patch decode matrix (name/icon/
     commands/canonical/unknown fields), worktree
     list/create/remove/refresh shapes, location variants,
     second-project activation, non-git.
   - Diffs fixed: project.update and worktree.create/remove/
     refresh were missing from payload_operations, so a non-JSON
     content-type was accepted instead of plain-text 415;
     worktree create/remove non-object/empty bodies said
     "Expected object" instead of Expected
     Worktree.CreateInput/RemoveInput; PATCH with an undecodable
     % segment in the project id returned ProjectNotFoundError
     JSON instead of the router's bare 404; re-opening an
     already-activated location bumped project time_active
     again, flipping project list order (original touches once
     per process activation). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par142: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path ?(body = "") ?(ctype = "application/json") () =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: %s\r\n\
          content-length: %d\r\n\r\n%s"
         method_ path ctype (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par142" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let db =
    match Sqlite_store.open_store (Filename.concat dir "test.db") with
    | Ok db -> db
    | Error error -> failwith (Sqlite_store.error_to_string error)
  in
  let exec sql =
    match Sqlite_store.exec db sql with
    | Ok _ -> ()
    | Error error -> failwith (Sqlite_store.error_to_string error)
  in
  let now = int_of_float (Unix.gettimeofday () *. 1000.) in
  exec
    (Printf.sprintf
       "INSERT INTO project (id, worktree, vcs, sandboxes, \
        time_created, time_updated, time_active) VALUES \
        ('proj142', %s, 'git', '[]', %d, %d, %d);"
       (Sqlite_store.sql_text dir) now now now);
  Server_gap.attach_db Server_gap.default_state db;
  Server_gap.default_state.Server_gap.project_id <- "proj142";
  Server_gap.default_state.Server_gap.directory <- dir;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj142"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?body ?ctype () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ?body ?ctype ())
  in
  (* activation *)
  let response =
    call "GET" ("/api/location?location[directory]=" ^ dir) ()
  in
  check "location status" (response.status = 200);
  (* non-JSON content-type: plain-text 415 on payload routes *)
  let response =
    call "PATCH" "/api/project/proj142" ~body:{|{"name":"x"}|}
      ~ctype:"text/plain" ()
  in
  check "patch ctype 415" (response.status = 415);
  check "patch ctype body"
    (response.body = "Unsupported content-type: text/plain");
  let response =
    call "POST" "/api/worktree" ~body:{|{"name":"x"}|}
      ~ctype:"text/plain" ()
  in
  check "wt create ctype 415" (response.status = 415);
  let response =
    call "DELETE" "/api/worktree" ~body:{|{"directory":"/tmp/x"}|}
      ~ctype:"text/plain" ()
  in
  check "wt remove ctype 415" (response.status = 415);
  let response =
    call "POST" "/api/worktree/refresh" ~body:"{}" ~ctype:"text/plain"
      ()
  in
  check "wt refresh ctype 415" (response.status = 415);
  (* named payload schema on non-object / empty bodies *)
  let response = call "POST" "/api/worktree" ~body:"[]" () in
  check "wt create array status" (response.status = 400);
  check "wt create array message"
    (contains response.body "Expected Worktree.CreateInput");
  let response = call "POST" "/api/worktree" ~body:"" () in
  check "wt create empty message"
    (contains response.body "Expected Worktree.CreateInput");
  let response = call "DELETE" "/api/worktree" ~body:"42" () in
  check "wt remove number message"
    (contains response.body "Expected Worktree.RemoveInput");
  let response = call "DELETE" "/api/worktree" ~body:"" () in
  check "wt remove empty message"
    (contains response.body "Expected Worktree.RemoveInput");
  (* undecodable % segment in project id: bare 404 *)
  let response =
    call "PATCH" "/api/project/%zz" ~body:{|{"name":"x"}|} ()
  in
  check "patch bad pct status" (response.status = 404);
  check "patch bad pct bare" (response.body = "");
  let response =
    call "PATCH" "/api/project/%c3%28" ~body:{|{"name":"x"}|} ()
  in
  check "patch bad utf8 bare" (response.status = 404 && response.body = "");
  (* re-activation does not bump time_active again *)
  exec "UPDATE project SET time_active = 424242 WHERE id = 'proj142';";
  let response =
    call "GET" ("/api/location?location[directory]=" ^ dir) ()
  in
  check "relocation status" (response.status = 200);
  (match
     Sqlite_store.query db [ "time_active" ]
       "FROM project WHERE id = 'proj142'"
   with
   | Ok [ [ Some active ] ] ->
       check "active not rebumped" (active = "424242")
   | _ -> failwith "par142: active query");
  print_endline "par142 ok"
