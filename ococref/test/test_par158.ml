(* par158: permission/form per-location dual-serve vs original
   v2.5.1 (fresh HOME, git projA/projB + sub + plain, 56+46+25
   cases, 127.0.0.1 probes only):
   - Already matched: form.list / permission.request.list /
     permission.saved.list per location (default/A/B/sub/plain/
     missing/file/symlink/trailing-slash/dot/relative/header/
     encoded/dup first-wins/workspaceID), session form/permission
     list/get/create/reply/cancel across mismatched location
     query, saved explicit projectID, saved update/remove
     cross-location, unknown session.
   - Diff fixed: session.permission.create evaluated saved
     approvals under the serve project scope, so an always-save
     in the serve project settled asks for sessions located in
     another project (original: ask stays pending, listed under
     its own location). Scope is now the session's project. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par158: " ^ name)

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
  let dir = Filename.temp_file "par158" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let other = Filename.temp_file "par158-other" "" in
  Sys.remove other;
  Unix.mkdir other 0o755;
  let db =
    match Sqlite_store.open_store (Filename.concat dir "test.db") with
    | Ok db -> db
    | Error error -> failwith (Sqlite_store.error_to_string error)
  in
  ignore
    (Sqlite_store.exec db
       (Printf.sprintf
          "INSERT OR IGNORE INTO project (id, worktree, sandboxes, \
           time_created, time_updated) VALUES ('proj_1', %s, '[]', 1, 1);"
          (Sqlite_store.sql_text dir)));
  Server_gap.attach_db Server_gap.default_state db;
  Server_gap.default_state.Server_gap.project_id <- "proj_1";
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
  let ask = {|"permissions":[{"action":"bash","resource":"*","effect":"ask"}]|} in
  let response =
    call "POST" "/api/session"
      ~body:(Printf.sprintf {|{"id":"ses_par158a",%s}|} ask)
      ()
  in
  check "create session A" (response.status < 300);
  let response =
    call "POST" "/api/session"
      ~body:
        (Printf.sprintf
           {|{"id":"ses_par158b","location":{"directory":%s},%s}|}
           (Json.to_string (Json.String other)) ask)
      ()
  in
  check "create session B" (response.status < 300);
  check "session B other project"
    (not (contains response.body {|"projectID":"proj_1"|}));
  (* always-save in serve project *)
  let response =
    call "POST" "/api/session/ses_par158a/permission"
      ~body:
        {|{"id":"per_par158a","action":"bash","resources":["ls"],"save":["ls *"]}|}
      ()
  in
  check "A ask" (contains response.body {|"effect":"ask"|});
  let response =
    call "POST" "/api/session/ses_par158a/permission/per_par158a/reply"
      ~body:{|{"decision":"always"}|} ()
  in
  check "A always" (response.status = 204);
  (* same ask in other project stays pending *)
  let response =
    call "POST" "/api/session/ses_par158b/permission"
      ~body:
        {|{"id":"per_par158b","action":"bash","resources":["ls"],"save":["ls *"]}|}
      ()
  in
  check "B still asks" (contains response.body {|"effect":"ask"|});
  let response =
    call "GET"
      ("/api/permission/request?location[directory]=" ^ other)
      ()
  in
  check "B request listed under B"
    (contains response.body "per_par158b");
  let response = call "GET" "/api/permission/request" () in
  check "B request not under A"
    (not (contains response.body "per_par158b"));
  let response =
    call "GET" ("/api/permission/saved?location[directory]=" ^ other) ()
  in
  check "saved empty under B" (contains response.body {|"data":[]|});
  (* A re-ask is settled by its own saved approval *)
  let response =
    call "POST" "/api/session/ses_par158a/permission"
      ~body:
        {|{"id":"per_par158a2","action":"bash","resources":["ls"],"save":["ls *"]}|}
      ()
  in
  check "A saved allows" (contains response.body {|"effect":"allow"|});
  print_endline "par158 ok"
