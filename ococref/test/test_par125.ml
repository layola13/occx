(* par125: session message/part dual-serve vs original v2.5.1
   (fresh HOME, shell + synthetic messages): list shape, cursor
   walk, order/type filters, bad session/message ids, legacy
   paths (Web fallback) and non-GET methods mostly matched.
   Diffs fixed in session.messages query decoding:
   - limit<=0 wording is "greater than or equal to 1".
   - limit parses with JS Number semantics (" 2", "2.0", "0x10",
     "1e2" ok; "1.5"/"NaN"/"Infinity" integer error; "" is 0).
   - repeated limit/cursor/order/type keys fail scalar decode
     (Expected string / enum wording), not first-wins.
   - empty cursor counts as absent (also with order). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par125: " ^ name)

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
  let dir = Filename.temp_file "par125" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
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
  let sid = "ses_par125" in
  let response =
    call "POST" "/api/session"
      ~body:(Printf.sprintf {|{"id":"%s"}|} sid) ()
  in
  check "create session" (response.status < 300);
  let get query = call "GET" ("/api/session/" ^ sid ^ "/message" ^ query) () in
  (* limit wording *)
  let response = get "?limit=0" in
  check "limit 0 status" (response.status = 400);
  check "limit 0 wording"
    (contains response.body "greater than or equal to 1");
  let response = get "?limit=" in
  check "limit empty wording"
    (contains response.body "greater than or equal to 1");
  (* JS Number parsing *)
  List.iter
    (fun query ->
      let response = get query in
      check ("limit parses " ^ query) (response.status = 200))
    [ "?limit=%202"; "?limit=2%20"; "?limit=2.0"; "?limit=0x10";
      "?limit=1e2"; "?limit=020" ];
  List.iter
    (fun query ->
      let response = get query in
      check ("limit integer " ^ query)
        (response.status = 400
        && contains response.body "Expected an integer"))
    [ "?limit=1.5"; "?limit=NaN"; "?limit=Infinity"; "?limit=.5";
      "?limit=abc" ];
  (* repeated keys *)
  let response = get "?limit=2&limit=3" in
  check "dup limit"
    (response.status = 400 && contains response.body "Expected string");
  let response = get "?cursor=a&cursor=b" in
  check "dup cursor"
    (response.status = 400 && contains response.body "Expected string");
  let response = get "?order=asc&order=desc" in
  check "dup order"
    (response.status = 400 && contains response.body {|\"asc\" | \"desc\"|});
  let response = get "?type=user&type=shell" in
  check "dup type"
    (response.status = 400 && contains response.body {|\"idle\"|});
  (* empty cursor is absent *)
  let response = get "?cursor=" in
  check "empty cursor" (response.status = 200);
  let response = get "?cursor=&order=asc" in
  check "empty cursor with order" (response.status = 200);
  print_endline "par125 ok"
