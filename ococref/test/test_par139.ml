(* par139: permission/form dual-serve vs v2.5.1, three probe
   rounds (fresh HOME, 86+48+34 cases): permission create/get/
   list/reply once/always/reject, saved patch/delete, form field
   variants, answer validation, settled/cancel, cross-session,
   methods, malformed, content-type -- identical except:
   - form.list, permission.request.list and permission.saved.list
     ignored the requested location: another location's listing
     returned this location's pending forms/asks/saved approvals
     (and the request-list envelope named the serve directory).
     The original services are per-location, so each list now
     filters by the requested location (saved by its project,
     unless projectID names one explicitly). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par139: " ^ name)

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
  let dir = Filename.temp_file "par139" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let other = Filename.temp_file "par139-other" "" in
  Sys.remove other;
  Unix.mkdir other 0o755;
  (* form.list location filtering *)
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
  let sid = "ses_par139" in
  let response =
    call "POST" "/api/session"
      ~body:(Printf.sprintf {|{"id":"%s"}|} sid)
      ()
  in
  check "create session" (response.status < 300);
  let response =
    call "POST"
      ("/api/session/" ^ sid ^ "/form")
      ~body:
        {|{"id":"frm_par139","title":"T","fields":[{"key":"a","type":"string"}]}|}
      ()
  in
  check "form create" (response.status = 200);
  let response = call "GET" "/api/form" () in
  check "form list own location" (contains response.body "frm_par139");
  let response =
    call "GET" ("/api/form?location[directory]=" ^ other) ()
  in
  check "form list other location empty"
    (response.status = 200
    && contains response.body {|"data":[]|}
    && contains response.body other);
  (* permission.request.list / saved.list location filtering *)
  let state =
    Server_gap.make_state ~directory:dir ~project_id:"proj_1" ()
  in
  let gap method_ path =
    Http_server.handle ~handler:(Server_gap.handler state)
      (request_of method_ path ())
  in
  let pending =
    Permission.make_request ~id:"per_par139" ~scope:"proj_1"
      ~session_id:sid ~action:"bash" ~resources:[ "ls" ] ()
  in
  ignore (Permission.register_pending pending);
  Server_gap.seed state "permission_saved"
    [
      Json.Object
        [
          ("id", Json.String "psv_par139");
          ("projectID", Json.String "proj_1");
          ("action", Json.String "bash");
          ("resource", Json.String "ls *");
          ( "time",
            Json.Object
              [ ("created", Json.Number "1"); ("updated", Json.Number "1") ]
          );
        ];
    ];
  let response = gap "GET" "/api/permission/request" in
  check "request list own location" (contains response.body "per_par139");
  let response =
    gap "GET" ("/api/permission/request?location[directory]=" ^ other)
  in
  check "request list other location empty"
    (response.status = 200
    && contains response.body {|"data":[]|}
    && contains response.body other);
  let response = gap "GET" "/api/permission/saved" in
  check "saved list own location" (contains response.body "psv_par139");
  let response =
    gap "GET" ("/api/permission/saved?location[directory]=" ^ other)
  in
  check "saved list other location empty"
    (response.status = 200 && contains response.body {|"data":[]|});
  let response =
    gap "GET"
      ("/api/permission/saved?location[directory]=" ^ other
     ^ "&projectID=proj_1")
  in
  check "saved list explicit projectID wins"
    (contains response.body "psv_par139");
  ignore (Permission.resolve_pending ~request_id:"per_par139"
            ~reply:Permission.Once ())
