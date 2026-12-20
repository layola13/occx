(* par191: permission/form dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, ~230 cases over seven probe rounds,
   127.0.0.1 probes only):
   - Already matched: permission create/reply(decision)/always/
     reject, save patterns and saved patch conflict/nulls,
     glob precedence, source/agent/id variants, form field
     types (string/number/integer/boolean/multiselect/external),
     format/custom/when/hidden/default answer semantics, cancel
     via DELETE, archived/deleted session cascade, location
     filtering, restart persistence of saved rows.
   - Diff fixed: form string minLength/maxLength counted UTF-8
     bytes; the original compares JS string length (UTF-16 code
     units), so one emoji is length 2 and two CJK chars are
     length 2.
   - Diff fixed: session rows persisted project_id
     "global:<directory>" (Store_wiring.default_location) while
     the in-memory session carried the resolved project id, so
     after a restart the session reported global:<dir> and
     saved permissions scoped to the real project no longer
     applied (ask instead of allow). default_location now
     resolves the project id, and pre-par191 global: rows are
     repaired on load. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par191: " ^ name)

let () =
  (* UTF-16 length validation *)
  let state = Session_deep.make_state () in
  let fields =
    match
      Json.parse
        {|[{"key":"u","type":"string","minLength":2,"maxLength":2}]|}
    with
    | Ok (Json.Array fields) -> fields
    | _ -> failwith "fields"
  in
  let reply id answer =
    Session_deep.form_reply state ~id
      ~answer:[ ("u", Json.String answer) ]
  in
  let mk id =
    match
      Session_deep.form_create state ~id:(Some id) ~session_id:"ses_x"
        ~title:"T" ~metadata:None ~fields
    with
    | Ok _ -> ()
    | Error _ -> failwith "form_create"
  in
  mk "frm_emoji";
  check "one emoji is length 2" (reply "frm_emoji" "\240\159\152\128" = Ok ());
  mk "frm_cjk";
  check "two CJK chars are length 2"
    (reply "frm_cjk" "\228\184\173\230\150\135" = Ok ());
  mk "frm_short";
  check "one CJK char is too short"
    (match reply "frm_short" "\228\184\173" with
     | Error (Session_deep.Form_invalid_answer _) -> true
     | _ -> false);
  mk "frm_long";
  check "two emoji are too long"
    (match reply "frm_long" "\240\159\152\128\240\159\152\128" with
     | Error (Session_deep.Form_invalid_answer _) -> true
     | _ -> false);
  (* default_location resolves the project id *)
  let dir = Filename.temp_file "par191" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let loc = Store_wiring.default_location dir in
  check "default_location project_id is resolved"
    (loc.Sqlite_store.project_id = Project_id.resolve dir);
  check "default_location project_id is not global:"
    (String.length loc.Sqlite_store.project_id = 40);
  (* pre-par191 global: row repaired on load *)
  let db_path = Filename.concat dir "test.db" in
  let db =
    match Sqlite_store.open_store db_path with
    | Ok db -> db
    | Error e -> failwith (Sqlite_store.error_to_string e)
  in
  let old_id = "global:" ^ dir in
  ignore
    (Sqlite_store.exec db
       (Printf.sprintf
          "INSERT OR IGNORE INTO project (id, worktree, sandboxes, \
           time_created, time_updated) VALUES (%s, %s, '[]', 1, 1);"
          (Sqlite_store.sql_text old_id) (Sqlite_store.sql_text dir)));
  let session =
    Session.create ~projectID:old_id
      ~location:{ Session.directory = dir; workspaceID = None }
      "ses_par191old"
  in
  (match
     Sqlite_store.save_session db
       ~location:
         {
           Sqlite_store.project_id = old_id;
           directory = dir;
           slug = "x";
           version = "2.5.1";
           workspace_id = None;
           path = None;
         }
       session
   with
   | Ok _ -> ()
   | Error e -> failwith (Sqlite_store.error_to_string e));
  (match Sqlite_store.get_session db "ses_par191old" with
   | Ok (Some loaded) ->
       check "global: row repaired on load"
         (loaded.Session.projectID = Project_id.resolve dir)
   | _ -> failwith "get_session");
  print_endline "test_par191 ok"
