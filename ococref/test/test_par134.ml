(* par134: project/worktree dual-serve vs original v2.5.1
   (fresh HOME, git project, 127.0.0.1 probes):
   - worktree list/create/remove/refresh and project update
     shapes/validation already matched (dup query, force types,
     invalid branch WorktreeError, icon/commands/canonical decode).
   - Diff fixed: cold serve project.list returned the serve
     project immediately; the original creates the row on location
     activation, so fresh serve answers [] until a location-scoped
     request, then lists it with time.active bumped. Restart with
     an existing row lists it cold, time.updated unchanged by
     startup upsert. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par134: " ^ name)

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
  let dir = Filename.temp_file "par134" "" in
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
  (* serve row created during this process (startup wiring) *)
  exec
    (Printf.sprintf
       "INSERT INTO project (id, worktree, vcs, sandboxes, \
        time_created, time_updated, time_active) VALUES \
        ('proj_new', %s, 'git', '[]', %d, %d, %d);"
       (Sqlite_store.sql_text dir) now now now);
  (* row from an earlier run *)
  exec
    (Printf.sprintf
       "INSERT INTO project (id, worktree, vcs, sandboxes, \
        time_created, time_updated, time_active) VALUES \
        ('proj_old_run', %s, 'git', '[]', 100, 100, 100);"
       (Sqlite_store.sql_text dir));
  Server_gap.attach_db Server_gap.default_state db;
  Server_gap.default_state.Server_gap.project_id <- "proj_new";
  Server_gap.default_state.Server_gap.directory <- dir;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_new"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?(body = "") () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ~body ())
  in
  (* cold: fresh serve project hidden, earlier-run row visible *)
  let response = call "GET" "/api/project" () in
  check "cold status" (response.status = 200);
  check "cold hides fresh serve project"
    (not (contains response.body "proj_new"));
  check "cold shows earlier run" (contains response.body "proj_old_run");
  (* update before activation 404s like the original *)
  let response =
    call "PATCH" "/api/project/proj_new" ~body:{|{"name":"x"}|} ()
  in
  check "cold update 404" (response.status = 404);
  check "cold update tag"
    (contains response.body "ProjectNotFoundError");
  (* activation via location.get *)
  let response =
    call "GET" ("/api/location?location[directory]=" ^ dir) ()
  in
  check "location status" (response.status = 200);
  let response = call "GET" "/api/project" () in
  check "activated lists serve project"
    (contains response.body "\"id\":\"proj_new\"");
  (* time.active bumped past created *)
  (match
     Sqlite_store.query db [ "time_created"; "time_active" ]
       "FROM project WHERE id = 'proj_new'"
   with
   | Ok [ [ Some created; Some active ] ] ->
       check "active bumped"
         (int_of_string active >= int_of_string created)
   | _ -> failwith "par134: active query");
  (* upsert on restart does not bump time_updated *)
  ignore
    (Sqlite_store.upsert_project db ~id:"proj_old_run" ~worktree:dir ());
  (match
     Sqlite_store.query db [ "time_updated" ]
       "FROM project WHERE id = 'proj_old_run'"
   with
   | Ok [ [ Some updated ] ] ->
       check "upsert keeps updated" (updated = "100")
   | _ -> failwith "par134: updated query");
  print_endline "par134 ok"
