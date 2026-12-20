(* par180: permission/form dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, ~360 cases over five probe rounds,
   127.0.0.1 probes only):
   - Already matched: permission create/reply/save/glob matching,
     session rule precedence, default actions, form field types
     and answer validation, cancel lifecycle, archived/deleted
     sessions, saved patch conflict, permission/form events.
   - Diff fixed: Schema.Number is finite. A JSON number that
     overflowed to Infinity (1e400) in metadata (Record<string,
     JSON>, reported as "JSON value" at the top-level key however
     deep), form answers, form number default/minimum/maximum,
     form when values, mentions and session view idle now 400s
     like the original instead of being stored and echoed back
     as invalid JSON. The encoded-number strings "Infinity",
     "-Infinity" and "NaN" are accepted for form number fields;
     a wrong string reports only that set, other types report
     number | "Infinity" | "-Infinity" | "NaN".
   - Diff fixed: permission.saved.list order and empty
     projectID. A filtered list scans the (project_id, action,
     resource) unique index (action/resource order), not
     time_created; projectID= is falsy in the original and
     lists every project instead of none. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par180: " ^ name)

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
  let dir = Filename.temp_file "par180" "" in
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
  let sid = "ses_par180" in
  let response =
    call "POST" "/api/session"
      ~body:
        (Printf.sprintf
           {|{"id":"%s","permissions":[{"action":"shell","resource":"*","effect":"ask"},{"action":"edit","resource":"*","effect":"ask"}]}|}
           sid)
      ()
  in
  check "create session" (response.status < 300);
  let perm = "/api/session/" ^ sid ^ "/permission" in
  let form = "/api/session/" ^ sid ^ "/form" in
  (* metadata JSON value: non-finite anywhere under a top key *)
  List.iter
    (fun body ->
      let response = call "POST" perm ~body () in
      check "perm meta inf status" (response.status = 400);
      check "perm meta inf wording"
        (contains response.body "Expected JSON value"))
    [ {|{"id":"per_i1","action":"shell","resources":["ls"],"metadata":{"n":1e400}}|};
      {|{"id":"per_i2","action":"shell","resources":["ls"],"metadata":{"a":{"b":1e400}}}|};
      {|{"id":"per_i3","action":"shell","resources":["ls"],"metadata":{"a":[1,{"b":-1e400}]}}|} ];
  let response =
    call "POST" perm
      ~body:
        {|{"id":"per_ok","action":"shell","resources":["ls"],"metadata":{"n":1.5,"a":[1,"x",null,true]}}|}
      ()
  in
  check "perm meta finite ok" (response.status = 200);
  (* form metadata + number field encoded numbers *)
  let response =
    call "POST" form
      ~body:
        {|{"id":"frm_i1","title":"T","metadata":{"n":1e400},"fields":[{"key":"k","type":"string"}]}|}
      ()
  in
  check "form meta inf" (response.status = 400);
  List.iter
    (fun (id, value) ->
      let response =
        call "POST" form
          ~body:
            (Printf.sprintf
               {|{"id":"%s","title":"T","fields":[{"key":"k","type":"number","default":%s}]}|}
               id value)
          ()
      in
      check ("num default " ^ value) (response.status = 200))
    [ ("frm_n1", {|"Infinity"|}); ("frm_n2", {|"-Infinity"|});
      ("frm_n3", {|"NaN"|}); ("frm_n4", "1.5") ];
  let response =
    call "POST" form
      ~body:
        {|{"id":"frm_n5","title":"T","fields":[{"key":"k","type":"number","default":1e400}]}|}
      ()
  in
  check "num default inf status" (response.status = 400);
  check "num default inf wording"
    (contains response.body "Expected a finite number");
  let response =
    call "POST" form
      ~body:
        {|{"id":"frm_n6","title":"T","fields":[{"key":"k","type":"number","default":"5"}]}|}
      ()
  in
  check "num default wrong string"
    (contains response.body
       {|Expected \"Infinity\" | \"-Infinity\" | \"NaN\"|});
  let response =
    call "POST" form
      ~body:
        {|{"id":"frm_n7","title":"T","fields":[{"key":"k","type":"number","default":true}]}|}
      ()
  in
  check "num default bool"
    (contains response.body
       {|Expected number | \"Infinity\" | \"-Infinity\" | \"NaN\"|});
  (* when value non-finite *)
  let response =
    call "POST" form
      ~body:
        {|{"id":"frm_w1","title":"T","fields":[{"key":"o","type":"string"},{"key":"k","type":"string","when":[{"key":"o","op":"eq","value":1e400}]}]}|}
      ()
  in
  check "when inf" (contains response.body "Expected a finite number");
  (* answer non-finite, even for extra keys *)
  ignore
    (call "POST" form
       ~body:
         {|{"id":"frm_a1","title":"T","fields":[{"key":"k","type":"number"}]}|}
       ());
  let response =
    call "POST" (form ^ "/frm_a1/reply") ~body:{|{"answer":{"k":1e400}}|} ()
  in
  check "answer inf" (contains response.body "Expected a finite number");
  let response =
    call "POST" (form ^ "/frm_a1/reply")
      ~body:{|{"answer":{"k":1,"z":1e400}}|} ()
  in
  check "answer extra inf"
    (contains response.body "Expected a finite number");
  (* saved list order (action, resource) + empty projectID *)
  List.iteri
    (fun index (action, resource) ->
      let id = Printf.sprintf "per_o%d" index in
      ignore
        (call "POST" perm
           ~body:
             (Printf.sprintf
                {|{"id":"%s","action":"%s","resources":["seed%d"],"save":["%s"]}|}
                id action index resource)
           ());
      ignore
        (call "POST" (perm ^ "/" ^ id ^ "/reply")
           ~body:{|{"decision":"always"}|} ()))
    [ ("shell", "zzz"); ("edit", "mmm"); ("shell", "aaa");
      ("edit", "bbb") ];
  let saved_resources path =
    let response = call "GET" path () in
    match Json.parse response.body with
    | Ok json -> (
        match Json.find "data" json with
        | Some (Json.Array items) ->
            List.filter_map
              (fun item ->
                match
                  (Json.find "action" item, Json.find "resource" item)
                with
                | Some (Json.String a), Some (Json.String r) ->
                    Some (a ^ "/" ^ r)
                | _ -> None)
              items
        | _ -> [])
    | Error _ -> []
  in
  check "saved order"
    (saved_resources "/api/permission/saved"
     = [ "edit/bbb"; "edit/mmm"; "shell/aaa"; "shell/zzz" ]);
  check "saved empty projectID lists all"
    (List.length (saved_resources "/api/permission/saved?projectID=")
     = 4);
  print_endline "par180 ok"
