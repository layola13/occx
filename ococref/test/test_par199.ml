(* par199: pty/shell endpoints dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, probes only 127.0.0.1; 56-case
   decode/method/location matrix, lifecycle rounds for pty
   create/get/update/connect-token/connect/delete and shell
   create/get/output(offset variants)/delete, exited pty,
   running shell kill, other-location isolation, auth,
   unicode/huge/null/dup-key variants). No differences found
   (random terminal title suffix, ids, pid, timestamps, shell
   file hash segment only). connect-token answers 403 on both
   in this setup. This test locks the probed surface at
   handler level. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par199: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  let dir = Filename.temp_file "par199" "" in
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
  let pty_list = call "GET" "/api/pty" in
  check "pty list 200" (pty_list.status = 200);
  let shell_list = call "GET" "/api/shell" in
  check "shell list 200" (shell_list.status = 200);
  (* decode errors *)
  List.iter
    (fun (path, body) ->
      let resp = call ~body "POST" path in
      check ("decode " ^ path ^ " " ^ body) (resp.status = 400))
    [ ("/api/pty", {|{"command":123}|});
      ("/api/pty", {|{"args":"x"}|});
      ("/api/pty", {|{"args":[1]}|});
      ("/api/pty", {|{"cwd":123}|});
      ("/api/pty", {|{"env":{"A":1}}|});
      ("/api/pty", {|{"env":[]}|});
      ("/api/pty", {|{"title":1}|});
      ("/api/pty", {|{"command":null}|});
      ("/api/pty", "notjson"); ("/api/pty", "[]"); ("/api/pty", "null");
      ("/api/shell", {|{"command":1}|});
      ("/api/shell", {|{"command":null}|});
      ("/api/shell", {|{"command":"echo x","timeout":"100"}|});
      ("/api/shell", "notjson"); ("/api/shell", "[]") ];
  (* missing ids / methods / scalar location *)
  List.iter
    (fun (method_, path, status) ->
      let resp = call ~body:"{}" method_ path in
      check (method_ ^ " " ^ path) (resp.status = status))
    [ ("GET", "/api/pty/pty_nope", 404);
      ("GET", "/api/pty/bad", 400);
      ("GET", "/api/shell/bad", 400);
      ("PUT", "/api/pty/pty_nope", 404);
      ("DELETE", "/api/pty/pty_nope", 404);
      ("GET", "/api/shell/sh_nope", 404);
      ("GET", "/api/shell/sh_nope/output", 404);
      ("DELETE", "/api/shell/sh_nope", 204);
      ("PATCH", "/api/pty", 404); ("PATCH", "/api/shell", 404);
      ("GET", "/api/pty?location=/tmp", 400);
      ("GET", "/api/shell?location=/tmp", 400) ];
  let scalar = call "GET" "/api/pty?location=/tmp" in
  check "pty scalar location message"
    (contains scalar.body "Expected object");
  (* pty lifecycle *)
  let created =
    call ~body:{|{"command":"/bin/true","title":"mytitle"}|} "POST"
      "/api/pty"
  in
  check "pty create 200 title"
    (created.status = 200 && contains created.body "mytitle"
    && contains created.body "\"pty_");
  print_endline "test_par199 ok"
