(* par148: prompt/command/shell dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, custom command/agent config, 112-case
   decode/lifecycle matrix + 30-case session-segment matrix +
   25-case router matrix, 127.0.0.1 probes only):
   - Already matched: prompt/command/shell methods, trailing
     slash, extra segments, missing session, the full payload
     decode matrix (prompt/id/agent/model/delivery/resume/files/
     agents/skills, command/arguments, shell command/id/agent/
     model, malformed/array/string/null/no body, text/plain,
     no content-type, bad/file/dup location), resume:false
     admissions, shell echo/exit/output in messages. Remaining
     diffs are known: legacy Web bundle fidelity, cold command
     list activation (original [] before activation).
   - Diff fixed: an undecodable path segment (%zz, %c3%28, a%2,
     ses%zz) on session.prompt/command/shell returned 400
     Invalid session ID; the router strict-decodes every segment
     (decodeURIComponent), so it never reaches a handler and is
     a bare 404. The same held for every other session route
     (get/remove/update/message/generate/compact/fork/revert/
     switchAgent/switchModel/inbox/form/permission/diff, nested
     message/inbox/form/permission ids) and pty/shell ids, so
     the check moved from provider/agent-only (par144) to the
     handler entry for all operations. Auth still runs first:
     noauth bad segment is 401 on both sides. Decodable params
     (%252f, %2f, %3f, %20, +, valid UTF-8) still reach params
     decode unchanged. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par148: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path body =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
          application/json\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par148" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path body =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path body)
  in
  let bare_404 name method_ path =
    let response = call method_ path "{}" in
    check name (response.status = 404 && response.body = "")
  in
  bare_404 "prompt %zz" "POST" "/api/session/%zz/prompt";
  bare_404 "command %zz" "POST" "/api/session/%zz/command";
  bare_404 "shell %zz" "POST" "/api/session/%zz/shell";
  bare_404 "prompt %c3%28" "POST" "/api/session/%c3%28/prompt";
  bare_404 "prompt ses%zz" "POST" "/api/session/ses%zz/prompt";
  bare_404 "session get %zz" "GET" "/api/session/%zz";
  bare_404 "session get a%2" "GET" "/api/session/a%2";
  bare_404 "message %zz" "GET" "/api/session/%zz/message";
  bare_404 "nested message %zz" "GET"
    "/api/session/ses_missing148/message/%zz";
  bare_404 "pty %zz" "GET" "/api/pty/%zz";
  bare_404 "shell id %zz" "GET" "/api/shell/%zz";
  (* Decodable params still reach params decode. *)
  let plus = call "POST" "/api/session/a+b/prompt" "{}" in
  check "prompt plus id 400"
    (plus.status = 400 && contains plus.body "Invalid session ID");
  let pct = call "GET" "/api/session/a%2fb" "" in
  check "session %2f 400"
    (pct.status = 400 && contains pct.body "starting with");
  let missing =
    call "POST" "/api/session/ses_missing148/prompt"
      {|{"prompt":{"text":"hi"},"resume":false}|}
  in
  check "prompt missing session"
    (missing.status = 404 && contains missing.body "SessionNotFoundError");
  print_endline "par148 ok"
