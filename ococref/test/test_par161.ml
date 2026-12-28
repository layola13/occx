(* par161: project/worktree payload dual-serve vs original v2.5.1
   (fresh HOME, git project, 127.0.0.1 probes, ~200 cases):
   - Already matched, no code change: project.update payload
     matrix (name/icon/commands/canonical types, null, empty,
     unicode, extra fields, sandboxes/vcs/worktree/id extras,
     dup JSON keys, 1e400, deep nesting, malformed/array/
     string/null/empty bodies, content-type variants, methods,
     trailing slash, location/archived query variants);
     worktree create/remove/refresh/list payload and query
     matrix (projectID required in payload for create/remove/
     refresh and in query for list, name/directory/branch/
     strategy/from/force decode, valid creates incl. slash/
     space/unicode names, branch/from errors, dirty remove,
     dup create). Remaining diffs were only random worktree
     names and HOME paths. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par161: " ^ name)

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
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
          application/json\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par161" "" in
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
        ('proj161', %s, 'git', '[]', %d, %d, %d);"
       (Sqlite_store.sql_text dir) now now now);
  Server_gap.attach_db Server_gap.default_state db;
  Server_gap.default_state.Server_gap.project_id <- "proj161";
  Server_gap.default_state.Server_gap.directory <- dir;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj161"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?body () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ?body ())
  in
  let expect label method_ path body status needle =
    let response = call method_ path ~body () in
    if response.status <> status then failwith (label ^ " status " ^ string_of_int response.status ^ " " ^ response.body);
    check (label ^ " body") (contains response.body needle)
  in
  let response =
    call "GET" ("/api/location?location[directory]=" ^ dir) ()
  in
  check "location status" (response.status = 200);
  (* project.update payload decode wording *)
  expect "name num" "PATCH" "/api/project/proj161" {|{"name":1}|} 400
    {|Expected string\n  at [\"name\"]|};
  expect "icon str" "PATCH" "/api/project/proj161" {|{"icon":"x"}|} 400
    {|Expected Project.Icon\n  at [\"icon\"]|};
  expect "commands str" "PATCH" "/api/project/proj161"
    {|{"commands":"x"}|} 400
    {|Expected Project.Commands\n  at [\"commands\"]|};
  expect "canonical num" "PATCH" "/api/project/proj161"
    {|{"canonical":1}|} 400
    {|Expected AbsolutePath\n  at [\"canonical\"]|};
  expect "extra ok" "PATCH" "/api/project/proj161" {|{"zz":1}|} 200
    {|"id":"proj161"|};
  expect "dup key last wins" "PATCH" "/api/project/proj161"
    {|{"name":"first","name":"second"}|} 200 {|"name":"second"|};
  (* worktree payload requires projectID *)
  expect "wt create no pid" "POST" "/api/worktree" {|{"name":"x"}|} 400
    {|Missing key\n  at [\"projectID\"]|};
  expect "wt remove no pid" "DELETE" "/api/worktree"
    {|{"directory":"/nope","force":true}|} 400
    {|Missing key\n  at [\"projectID\"]|};
  expect "wt refresh no pid" "POST" "/api/worktree/refresh" {|{}|} 400
    {|Missing key\n  at [\"projectID\"]|};
  let response = call "GET" "/api/worktree" () in
  check "wt list no pid status" (response.status = 400);
  check "wt list no pid query kind"
    (contains response.body {|"kind":"Query"|});
  print_endline "par161 ok"
