(* par183: project/worktree dual-serve vs original v2.5.1
   (fresh HOME, git + plain + second git project, 127.0.0.1
   probes, 135 + 53 + 12 + events/restart cases):
   - Already matched: project list archived/query variants,
     update name/icon/commands/canonical/archived/sandboxes/vcs
     payload matrix, worktree create name/branch/from/directory
     matrix, start command success/failure/signal/clear, dirty
     remove + force, branch checked out elsewhere, directory
     exists variants, remove trailing/dotdot/symlink forms,
     archived project worktree ops, canonical symlink, external
     git worktree add + refresh, project.updated/worktree.updated
     event shapes, restart persistence.
   - Diff fixed: project.update with a relative canonical on an
     unknown or global id returned ProjectNotFoundError; the
     original's AbsolutePath DB decode dies before the row
     lookup, so it is 500 UnknownError + ref. Payload decode
     errors still win over the canonical check. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par183: " ^ name)

let contains haystack needle = Worktree.contains_sub haystack needle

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
  let dir = Filename.temp_file "par183" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let db =
    match Sqlite_store.open_store (Filename.concat dir "test.db") with
    | Ok db -> db
    | Error error -> failwith (Sqlite_store.error_to_string error)
  in
  (match
     Sqlite_store.exec db
       (Printf.sprintf
          "INSERT INTO project (id, worktree, vcs, sandboxes, \
           time_created, time_updated, time_active) VALUES \
           ('proj_1', %s, 'git', '[]', 100, 100, 100);"
          (Sqlite_store.sql_text dir))
   with
   | Ok _ -> ()
   | Error error -> failwith (Sqlite_store.error_to_string error));
  Server_gap.attach_db Server_gap.default_state db;
  Server_gap.default_state.Server_gap.project_id <- "proj_1";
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
  let patch id body = call "PATCH" ("/api/project/" ^ id) ~body () in
  (* unknown/global id + relative canonical: 500, not 404 *)
  List.iter
    (fun (id, body) ->
      let response = patch id body in
      check ("relative canonical 500 " ^ id ^ " " ^ body)
        (response.status = 500
         && contains response.body "\"_tag\":\"UnknownError\""
         && contains response.body "\"ref\":\"err_"))
    [
      ("nope123", {|{"canonical":"rel/path"}|});
      ("nope123", {|{"canonical":"."}|});
      ("nope123", {|{"canonical":""}|});
      ("nope123", {|{"canonical":"~/x"}|});
      ("global", {|{"canonical":"rel"}|});
      ("proj_1", {|{"canonical":"rel/path"}|});
    ];
  (* unknown id without relative canonical: still 404 *)
  List.iter
    (fun body ->
      let response = patch "nope123" body in
      check ("unknown 404 " ^ body)
        (response.status = 404
         && contains response.body "ProjectNotFoundError"))
    [
      {|{"name":"x"}|};
      {|{"canonical":"/tmp"}|};
      {|{"archived":true}|};
      {|{}|};
    ];
  (* payload decode errors win over the canonical check *)
  let response =
    patch "nope123" {|{"canonical":"rel","name":5}|}
  in
  check "decode wins" (response.status = 400);
  let response = patch "nope123" {|{"canonical":5}|} in
  check "canonical type 400"
    (response.status = 400 && contains response.body "AbsolutePath");
  print_endline "par183 ok"
