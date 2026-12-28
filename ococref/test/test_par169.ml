(* par169: permission/form dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 107+156+45+40 decode/lifecycle/
   location cases, 127.0.0.1 probes only):
   - Already matched: permission create/reply decode matrices,
     form field variants and typed answer validation, saved
     patch/delete shapes, cross-session 404s, global list
     per-location filtering. The first permission create after
     a cold start sometimes answers deny in the original (async
     location activation race, known residual).
   - Diff fixed: session.permission.create/list/get/reply and
     permission.saved.update/remove activated the named
     location, so a missing/file/NUL location[directory]
     answered LocationNotFoundError/UnknownError and an existing
     other directory was recorded as opened. The original runs
     session permission under the session-location middleware
     (activates the session directory, ignores the named
     location entirely) and saved update/remove activate
     nothing; only the global permission/form lists activate
     the named location. session.form.create/get/reply/cancel
     likewise activate the session directory (form.list
     activates nothing).
   - Diff fixed: the form store is an LRU map in the original:
     any lookup (get/reply/cancel/duplicate create, even a
     cross-session 404 or an invalid answer) moves the form to
     the end of the pending list. Unknown-session and payload
     decode failures do not touch.
   - Diff fixed: permission.saved.update bumped time_updated
     in the DB but returned and cached the stale row; every
     patch, even a no-op, now returns the bumped time.updated. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par169: " ^ name)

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
  let dir = Filename.temp_file "par169" "" in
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
  let sid = "ses_par169" in
  let response =
    call "POST" "/api/session"
      ~body:
        (Printf.sprintf
           {|{"id":"%s","permissions":[{"action":"shell","resource":"*","effect":"ask"}]}|}
           sid)
      ()
  in
  check "create session" (response.status < 300);
  let perm = "/api/session/" ^ sid ^ "/permission" in
  let form = "/api/session/" ^ sid ^ "/form" in
  (* bad named location is ignored on session permission routes *)
  List.iter
    (fun loc ->
      let q = "?location[directory]=" ^ loc in
      let response = call "GET" (perm ^ q) () in
      check "perm list bad loc" (response.status = 200);
      let response = call "GET" (perm ^ "/per_nope" ^ q) () in
      check "perm get bad loc status" (response.status = 404);
      check "perm get bad loc tag"
        (contains response.body "PermissionNotFoundError");
      let response =
        call "POST" (perm ^ q)
          ~body:{|{"action":"shell","resources":["loccmd"]}|} ()
      in
      check "perm create bad loc" (response.status = 200);
      let response =
        call "POST" (perm ^ "/per_nope/reply" ^ q)
          ~body:{|{"decision":"once"}|} ()
      in
      check "perm reply bad loc tag"
        (contains response.body "PermissionNotFoundError");
      let response =
        call "PATCH" ("/api/permission/saved/per_nope" ^ q)
          ~body:{|{"action":"edit"}|} ()
      in
      check "saved patch bad loc tag"
        (contains response.body "PermissionSavedNotFoundError");
      let response =
        call "DELETE" ("/api/permission/saved/per_nope" ^ q) ()
      in
      check "saved delete bad loc" (response.status = 204))
    [ "/nonexistent-par169"; "/etc/hosts"; "%00" ];
  (* global lists still activate (and reject) the named location *)
  let response =
    call "GET" "/api/permission/request?location[directory]=/nonexistent-par169"
      ()
  in
  check "request list bad loc status" (response.status = 404);
  check "request list bad loc tag"
    (contains response.body "LocationNotFoundError");
  (* form LRU touch: lookup moves the form to the list end *)
  List.iter
    (fun id ->
      let response =
        call "POST" form
          ~body:
            (Printf.sprintf
               {|{"id":"%s","title":"T","fields":[{"key":"k","type":"string"}]}|}
               id)
          ()
      in
      check "form create" (response.status = 200))
    [ "frm_par169_1"; "frm_par169_2"; "frm_par169_3" ];
  let form_ids () =
    let response = call "GET" form () in
    match Json.parse response.body with
    | Ok json -> (
        match Json.find "data" json with
        | Some (Json.Array items) ->
            List.filter_map
              (fun item ->
                match Json.find "id" item with
                | Some (Json.String id) -> Some id
                | _ -> None)
              items
        | _ -> [])
    | Error _ -> []
  in
  check "form order initial"
    (form_ids () = [ "frm_par169_1"; "frm_par169_2"; "frm_par169_3" ]);
  let response = call "GET" (form ^ "/frm_par169_1") () in
  check "form get" (response.status = 200);
  check "form order after get"
    (form_ids () = [ "frm_par169_2"; "frm_par169_3"; "frm_par169_1" ]);
  let response =
    call "GET" "/api/session/ses_par169b/form/frm_par169_2" ()
  in
  check "form get unknown session" (response.status = 404);
  check "form order after unknown session"
    (form_ids () = [ "frm_par169_2"; "frm_par169_3"; "frm_par169_1" ]);
  ignore
    (call "POST" "/api/session" ~body:{|{"id":"ses_par169b"}|} ());
  let response =
    call "GET" "/api/session/ses_par169b/form/frm_par169_2" ()
  in
  check "form get cross session" (response.status = 404);
  check "form order after cross get"
    (form_ids () = [ "frm_par169_3"; "frm_par169_1"; "frm_par169_2" ]);
  let response =
    call "POST" form
      ~body:
        {|{"id":"frm_par169_3","title":"T","fields":[{"key":"k","type":"string"}]}|}
      ()
  in
  check "form dup create" (response.status = 409);
  check "form order after dup create"
    (form_ids () = [ "frm_par169_1"; "frm_par169_2"; "frm_par169_3" ]);
  (* saved update bumps time.updated, even a no-op patch *)
  let response =
    call "POST" perm
      ~body:
        {|{"id":"per_par169_saved","action":"shell","resources":["cmd169"],"save":["cmd169"]}|}
      ()
  in
  check "ask saved" (contains response.body {|"effect":"ask"|});
  let response =
    call "POST" (perm ^ "/per_par169_saved/reply")
      ~body:{|{"decision":"always"}|} ()
  in
  check "reply always" (response.status = 204);
  let response = call "GET" "/api/permission/saved" () in
  let saved_id =
    match Json.parse response.body with
    | Ok json -> (
        match Json.find "data" json with
        | Some (Json.Array (item :: _)) -> (
            match Json.find "id" item with
            | Some (Json.String id) -> id
            | _ -> failwith "par169: saved id")
        | _ -> failwith "par169: saved list empty")
    | Error _ -> failwith "par169: saved list parse"
  in
  Unix.sleepf 0.02;
  let response =
    call "PATCH" ("/api/permission/saved/" ^ saved_id) ~body:"{}" ()
  in
  check "saved patch" (response.status = 200);
  (match Json.parse response.body with
   | Ok json -> (
       match Json.find "data" json with
       | Some data -> (
           match Json.find "time" data with
           | Some time -> (
               match (Json.find "created" time, Json.find "updated" time) with
               | Some (Json.Number created), Some (Json.Number updated) ->
                   check "saved updated bumped"
                     (float_of_string updated > float_of_string created)
               | _ -> failwith "par169: saved time shape")
           | None -> failwith "par169: saved time missing")
       | None -> failwith "par169: saved patch data missing")
   | Error _ -> failwith "par169: saved patch parse");
  print_endline "par169 ok"
