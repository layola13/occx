(* par150: permission/form dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 84+56 decode/lifecycle cases +
   29-case form/permission lifecycle, 127.0.0.1 probes only):
   - Already matched: global/session permission+form list/get/
     create/reply/cancel/saved update/remove matrices (methods,
     trailing slash, noauth, bad/file/dup location, payload
     decode, missing session/form/permission, settled replies,
     always/reject, form field variants, list order).
   - Diff fixed: permission.saved.list with a duplicated
     projectID query answered 200; the original decodes the
     query and answers 400 Expected Project.ID (kind Query),
     like worktree.list.
   - Diff fixed: session.form.create / session.form.reply with
     a non-object or empty body reported generic "Expected
     object"; the original names the schema: Expected
     Form.CreatePayload / Expected Form.Reply. Permission
     create/reply and saved update keep "Expected object".
   - Diff fixed: session.form.cancel with a duplicated message
     query reached the handler (404); the original answers
     400 Expected string at ["message"] (kind Query). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par150: " ^ name)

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
  let dir = Filename.temp_file "par150" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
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
  let sid = "ses_par150" in
  let response =
    call "POST" "/api/session"
      ~body:(Printf.sprintf {|{"id":"%s"}|} sid)
      ()
  in
  check "create session" (response.status < 300);
  (* duplicated projectID on saved list *)
  let response =
    call "GET" "/api/permission/saved?projectID=a&projectID=b" ()
  in
  check "saved dup projectID status" (response.status = 400);
  check "saved dup projectID wording"
    (contains response.body "Expected Project.ID");
  check "saved dup projectID kind"
    (contains response.body {|"kind":"Query"|});
  let response = call "GET" "/api/permission/saved?projectID=a" () in
  check "saved single projectID ok" (response.status = 200);
  (* named form payload schemas *)
  let form_path = "/api/session/" ^ sid ^ "/form" in
  List.iter
    (fun body ->
      let response = call "POST" form_path ~body () in
      check "form create non-object status" (response.status = 400);
      check "form create named schema"
        (contains response.body "Expected Form.CreatePayload"))
    [ "null"; "[]"; {|"x"|}; "" ];
  let response =
    call "POST" (form_path ^ "/frm_nope/reply") ~body:"null" ()
  in
  check "form reply non-object status" (response.status = 400);
  check "form reply named schema"
    (contains response.body "Expected Form.Reply");
  (* permission payloads keep the generic wording *)
  let response =
    call "POST" ("/api/session/" ^ sid ^ "/permission") ~body:"null" ()
  in
  check "permission create generic"
    (contains response.body "Expected object");
  (* duplicated message query on form cancel *)
  let response =
    call "DELETE" (form_path ^ "/frm_nope?message=a&message=b") ()
  in
  check "form cancel dup message status" (response.status = 400);
  check "form cancel dup message wording"
    (contains response.body {|Expected string\n  at [\"message\"]|});
  check "form cancel dup message kind"
    (contains response.body {|"kind":"Query"|});
  let response =
    call "DELETE" (form_path ^ "/frm_nope?message=bye") ()
  in
  check "form cancel single message reaches handler"
    (response.status = 404)
