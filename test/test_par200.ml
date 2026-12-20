(* par200: prompt/command/shell dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, probes only 127.0.0.1; 81-case
   decode/method/suffix/missing-session matrix, custom command
   queue round, shell exit/stderr round, file attachments):
   - Already matched: prompt/command/shell decode (delivery,
     resume, id, model/agent/variant/metadata/files/agents/
     skills, unknown keys), raw bodies, methods, trailing
     slash/extra segment, scalar location, missing/bad session.
   - Diff fixed: session error dropped response.body. The
     original records the raw provider refusal body on the
     idle/assistant error ({type,message,status,response:{body},
     retryAfterMs}); Message.error did not carry it. Added
     response_body, threaded from provider_error body, codec
     round-trips in original field order.
   - Residuals: queue admission drain timing (ours <1s later),
     shell synthetic steer consumption timing after a failed
     turn, retryAfterMs window value, legacy Web bundle. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par200: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  (* error codec: response.body in original field order *)
  let error : Message.error =
    {
      type_ = "provider.free-limit";
      message = "Free usage limit reached.";
      status = Some 429;
      retryAfterMs = Some 1000;
      response_body = Some {|{"type":"error"}|};
    }
  in
  let json = Message_json.error_to_json error in
  let text = Message_json.json_to_string json in
  check "response body serialized"
    (contains text {|"response":{"body":"{\"type\":\"error\"}"}|});
  check "field order status<response<retryAfterMs"
    (let find needle =
       let rec go i =
         if i + String.length needle > String.length text then -1
         else if String.sub text i (String.length needle) = needle then i
         else go (i + 1)
       in
       go 0
     in
     find "\"status\"" < find "\"response\""
     && find "\"response\"" < find "\"retryAfterMs\"");
  (match Message_json.error_of_json json with
   | Ok back ->
       check "roundtrip response_body" (back.response_body = error.response_body);
       check "roundtrip status" (back.status = Some 429)
   | Error message -> failwith ("par200: codec " ^ message));
  (* no body -> no response key *)
  let bare = { error with response_body = None } in
  check "bare has no response"
    (not (contains (Message_json.json_to_string (Message_json.error_to_json bare)) "response"));
  (* provider_error threads body onto the session error *)
  let pe =
    Session_runner.provider_error ~body:"raw-body"
      { error with response_body = None }
  in
  check "provider_error threads body" (pe.error.response_body = Some "raw-body");
  let pe2 = Session_runner.provider_error error in
  check "provider_error keeps existing"
    (pe2.error.response_body = error.response_body);
  (* handler decode surface *)
  let dir = Filename.temp_file "par200" "" in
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
  let created = call ~body:"{}" "POST" "/api/session" in
  check "create session" (created.status = 200);
  let sid =
    match Json.parse created.body with
    | Ok json -> (
        match Json.find "data" json with
        | Some data -> (
            match Json.find "id" data with
            | Some (Json.String id) -> id
            | _ -> failwith "par200: session id")
        | None -> failwith "par200: session data")
    | Error _ -> failwith "par200: session json"
  in
  let subst path =
    let needle = "ses_x" in
    let nl = String.length needle and pl = String.length path in
    let rec go i =
      if i + nl > pl then path
      else if String.sub path i nl = needle then
        String.sub path 0 i ^ sid
        ^ String.sub path (i + nl) (pl - i - nl)
      else go (i + 1)
    in
    go 0
  in
  List.iter
    (fun (path, body) ->
      let path = subst path in
      let resp = call ~body "POST" path in
      check ("decode " ^ path ^ " " ^ body) (resp.status = 400))
    [
      ("/api/session/ses_x/prompt", {|{"text":"hi","delivery":"later"}|});
      ("/api/session/ses_x/prompt", {|{"text":"hi","resume":"yes"}|});
      ("/api/session/ses_x/prompt", {|{"id":123,"text":"hi"}|});
      ("/api/session/ses_x/prompt", {|{"text":"hi","files":[{}]}|});
      ("/api/session/ses_x/command", {|{"command":"init","arguments":1}|});
      ("/api/session/ses_x/command", {|{"command":""}|});
      ("/api/session/ses_x/shell", {|{"command":null}|});
    ];
  List.iter
    (fun (method_, path, status) ->
      let resp = call ~body:"{}" method_ (subst path) in
      check (method_ ^ " " ^ path) (resp.status = status))
    [
      ("GET", "/api/session/ses_x/prompt", 404);
      ("DELETE", "/api/session/ses_x/command", 404);
      ("PUT", "/api/session/ses_x/shell", 404);
      ("POST", "/api/session/ses_nope123/prompt", 404);
      ("POST", "/api/session/bad/prompt", 400);
    ];
  print_endline "test_par200 ok"
