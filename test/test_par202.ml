(* par202: permission/form dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, probes only 127.0.0.1; 168-case
   decode/method/location/auth matrix over permission.request/
   saved, session permission create/list/get/reply, form.list,
   session form create/list/get/reply/cancel, BOM/dup-key/
   content-type variants; 48-case id-ordering matrix; 41-case
   lifecycle: ask -> always -> saved patch/delete, reject with
   message, form answer validation edges, cancel).
   Already matched: everything above except one ordering diff.
   Diff fixed: session permission/form get/reply/cancel with a
   missing session and a bad-prefix requestID/formID answered
   Params 400; the original resolves the session in the
   session-location middleware first and answers
   SessionNotFoundError 404 (a bad-prefix sessionID still 400s
   first, and a real session with a bad-prefix id still 400s). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par202: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  let dir = Filename.temp_file "par202" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  Unix.putenv "HOME" dir;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" ~urls:[ "http://127.0.0.1:4096" ]
      ~tmp:"/tmp/opencode" ~hostname:"host" ~models:[] ~providers:[]
      ~agents:[] ~config_entries:[] store
  in
  let call ?(body = "") method_ path =
    let request =
      match
        Http_server.parse_request
          (Printf.sprintf
             "%s %s HTTP/1.1\r\nhost: localhost\r\n\
              content-type: application/json\r\n\
              content-length: %d\r\n\r\n%s"
             method_ path (String.length body) body)
      with
      | Ok request -> request
      | Error message -> failwith message
    in
    Http_server.handle ~handler:(Server_handlers.handler ctx) request
  in
  (* missing session beats bad-prefix requestID/formID *)
  List.iter
    (fun (method_, path, body) ->
      let resp = call ~body method_ path in
      check
        (method_ ^ " " ^ path ^ " session 404")
        (resp.status = 404 && contains resp.body "SessionNotFoundError"))
    [ ("GET", "/api/session/ses_missing000/permission/xyz", "");
      ( "POST",
        "/api/session/ses_missing000/permission/xyz/reply",
        {|{"decision":"once"}|} );
      ( "POST",
        "/api/session/ses_missing000/permission/xyz/reply",
        {|{"decision":"maybe"}|} );
      ("GET", "/api/session/ses_missing000/form/xyz", "");
      ("GET", "/api/session/ses_missing000/form/frm", "");
      ( "POST",
        "/api/session/ses_missing000/form/xyz/reply",
        {|{"answer":{}}|} );
      ("DELETE", "/api/session/ses_missing000/form/xyz", "");
      ("GET", "/api/session/ses_/permission/xyz", "");
      ("DELETE", "/api/session/ses_/form/xyz", "") ];
  (* bad-prefix sessionID still 400s first *)
  List.iter
    (fun (method_, path, body) ->
      let resp = call ~body method_ path in
      check (method_ ^ " " ^ path ^ " 400") (resp.status = 400))
    [ ("GET", "/api/session/xyz/permission/xyz", "");
      ("GET", "/api/session/xyz/form/xyz", "");
      ("DELETE", "/api/session/xyz/form/xyz", "") ];
  (* real session: bad-prefix id still Params 400 *)
  let created = call ~body:"{}" "POST" "/api/session" in
  check "session create" (created.status = 200);
  let session_id =
    match Json.parse created.body with
    | Ok json -> (
        match Json.find "data" json with
        | Some data -> (
            match Json.find "id" data with
            | Some (Json.String id) -> id
            | _ -> failwith "session id")
        | None -> failwith "session data")
    | Error _ -> failwith "session body"
  in
  List.iter
    (fun (method_, path, body) ->
      let resp = call ~body method_ path in
      check
        (method_ ^ " " ^ path ^ " params 400")
        (resp.status = 400 && contains resp.body "\"Params\""))
    [ ("GET", "/api/session/" ^ session_id ^ "/permission/xyz", "");
      ( "POST",
        "/api/session/" ^ session_id ^ "/permission/xyz/reply",
        {|{"decision":"once"}|} );
      ("GET", "/api/session/" ^ session_id ^ "/form/xyz", "");
      ("DELETE", "/api/session/" ^ session_id ^ "/form/xyz", "") ];
  (* probed surface locks *)
  List.iter
    (fun (method_, path, body, status) ->
      let resp = call ~body method_ path in
      check (method_ ^ " " ^ path) (resp.status = status))
    [ ("GET", "/api/permission/request", "", 200);
      ("GET", "/api/permission/request?location=/tmp", "", 400);
      ("GET", "/api/permission/saved", "", 200);
      ("GET", "/api/permission/saved?location=/tmp", "", 200);
      ("GET", "/api/form", "", 200);
      ("GET", "/api/form?location=/tmp", "", 400);
      ("PATCH", "/api/permission/saved/per_nope", {|{"patterns":["x"]}|}, 404);
      ("DELETE", "/api/permission/saved/per_nope", "", 204);
      ( "POST",
        "/api/session/" ^ session_id ^ "/permission",
        {|{"action":1,"resources":[]}|},
        400 );
      ( "POST",
        "/api/session/" ^ session_id ^ "/permission",
        {|{"action":"bash","resources":"ls"}|},
        400 );
      ( "POST",
        "/api/session/" ^ session_id ^ "/form",
        {|{"title":"T","fields":[]}|},
        400 );
      ( "POST",
        "/api/session/" ^ session_id ^ "/form",
        {|{"title":"T","fields":[{"key":"a","type":"nope"}]}|},
        400 ) ];
  print_endline "test_par202 ok"
