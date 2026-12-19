(* par131: permission/question(form) dual-serve vs v2.5.1,
   three probe rounds (fresh HOME): permission list/get/create/
   reply once/always/reject, saved patch/delete, form field
   variants, answer validation, settled/cancel, bad ids,
   methods, query params -- identical except:
   - form field keys outside the variant schema echoed back
     (label/min/max/bogus, external required); the original
     schema decode drops them, nested option/when members too.
   - form reply answer values were not payload-decoded:
     null/object values and non-string array items reached the
     settled check (409); the original answers 400
     Expected Form.Value / Expected string at the value path. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par131: " ^ name)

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
  let dir = Filename.temp_file "par131" "" in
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
  let sid = "ses_par131" in
  let response =
    call "POST" "/api/session"
      ~body:(Printf.sprintf {|{"id":"%s"}|} sid)
      ()
  in
  check "create session" (response.status < 300);
  let form_path = "/api/session/" ^ sid ^ "/form" in
  (* unknown field keys dropped, nested members normalized *)
  let response =
    call "POST" form_path
      ~body:
        {|{"id":"frm_par131","title":"T","fields":[
            {"key":"a","type":"string","label":"L","min":0,"bogus":1,
             "options":[{"value":"v","label":"L","bogus":2}]},
            {"key":"n","type":"number","minimum":0,"max":9},
            {"key":"e","type":"external","url":"https://x","required":true}
          ]}|}
      ()
  in
  check "form create" (response.status = 200);
  check "label dropped" (not (contains response.body {|"label":"L","min"|}));
  check "bogus dropped" (not (contains response.body "bogus"));
  check "max dropped" (not (contains response.body {|"max":9|}));
  check "external required dropped"
    (not (contains response.body {|"required":true|}));
  check "option kept" (contains response.body {|"value":"v","label":"L"|});
  (* answer payload decode *)
  let reply body =
    call "POST" (form_path ^ "/frm_par131/reply") ~body ()
  in
  let response = reply {|{"answer":{"a":null}}|} in
  check "null answer 400" (response.status = 400);
  check "null answer wording"
    (contains response.body "Expected Form.Value");
  let response = reply {|{"answer":{"a":{"x":1}}}|} in
  check "nested answer 400" (response.status = 400);
  let response = reply {|{"answer":{"a":[1]}}|} in
  check "array item 400" (response.status = 400);
  check "array item wording" (contains response.body "Expected string");
  let response = reply {|{"answer":{"a":"v","e":true}}|} in
  check "valid answer" (response.status = 204);
  (* settled form: bad answer still payload 400, good answer 409 *)
  let response = reply {|{"answer":{"a":null}}|} in
  check "settled bad answer 400" (response.status = 400);
  let response = reply {|{"answer":{"a":"v","e":true}}|} in
  check "settled good answer 409" (response.status = 409)
