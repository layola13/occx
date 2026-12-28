(* par128: pty/shell dual-serve vs original v2.5.1.
   Diffs fixed:
   - PTY/shell registries were global; the original scopes them
     per location directory (list empty elsewhere, get/update/
     remove 404 cross-location, shell remove cross-location is a
     204 no-op, create lands in the requested location with its
     envelope and cwd).
   - shell.create with a missing/file cwd answered 200 running;
     the original fails the spawn synchronously: 503
     ServiceUnavailableError "Command failed: <cmd>: failed to
     spawn <shell>: No such file or directory (os error 2)" /
     "Not a directory (os error 20)".
   - pty.create with an invalid cwd exited 127; the original
     starts the process in the location directory (exit 0) and
     keeps the requested cwd in info.
   - shell.create timeout of the wrong type said "Expected an
     integer"; the original says "Expected number".
   - shell.output accepted repeated cursor/limit and fractional
     values; the original 400s "Expected string" (dup) and
     "Expected an integer" (fractional), kind Query. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("par128: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let call state ~method_ ~path ?(query = []) ?(body = "") () =
  let route, params =
    match Protocol.match_route ~method_ ~path with
    | Some found -> found
    | None -> failwith ("par128: route " ^ path)
  in
  let request : Http_server.request =
    { Http_server.method_; path; query; headers = []; body }
  in
  match Server_gap.handler state request route params with
  | Some response -> response
  | None -> failwith ("par128: no handler " ^ path)

let data_id body =
  match Json.parse body with
  | Ok json -> (
      match Json.find "data" json with
      | Some data -> (
          match Json.find "id" data with
          | Some (Json.String id) -> id
          | _ -> failwith "par128: id")
      | None -> failwith "par128: data")
  | Error _ -> failwith "par128: json"

let () =
  let state = Server_gap.make_state ~directory:"/tmp" () in
  let other = [ ("location[directory]", "/") ] in
  (* shell.create cwd spawn failures *)
  let response =
    call state ~method_:"POST" ~path:"/api/shell"
      ~body:{|{"command":"true","cwd":"/nonexistent-xyz"}|} ()
  in
  check "shell cwd missing 503" (response.Http_server.status = 503);
  check "shell cwd missing message"
    (contains response.Http_server.body
       "Command failed: true: failed to spawn"
    && contains response.Http_server.body
         "No such file or directory (os error 2)"
    && contains response.Http_server.body {|"service":"shell"|});
  let response =
    call state ~method_:"POST" ~path:"/api/shell"
      ~body:{|{"command":"true","cwd":"/etc/hosts"}|} ()
  in
  check "shell cwd file 503" (response.Http_server.status = 503);
  check "shell cwd file message"
    (contains response.Http_server.body "Not a directory (os error 20)");
  (* timeout wrong type wording *)
  let response =
    call state ~method_:"POST" ~path:"/api/shell"
      ~body:{|{"command":"true","timeout":"5"}|} ()
  in
  check "timeout type 400" (response.Http_server.status = 400);
  check "timeout type message"
    (contains response.Http_server.body "Expected number");
  (* per-location shell registry *)
  let response =
    call state ~method_:"POST" ~path:"/api/shell"
      ~body:{|{"command":"sleep 5"}|} ()
  in
  check "shell create 200" (response.Http_server.status = 200);
  let shell_id = data_id response.Http_server.body in
  let response =
    call state ~method_:"GET" ~path:"/api/shell" ~query:other ()
  in
  check "shell list other empty"
    (contains response.Http_server.body {|"directory":"/"|}
    && contains response.Http_server.body {|"data":[]|});
  let response =
    call state ~method_:"GET" ~path:("/api/shell/" ^ shell_id)
      ~query:other ()
  in
  check "shell get other 404" (response.Http_server.status = 404);
  let response =
    call state ~method_:"DELETE" ~path:("/api/shell/" ^ shell_id)
      ~query:other ()
  in
  check "shell remove other 204" (response.Http_server.status = 204);
  let response =
    call state ~method_:"GET" ~path:("/api/shell/" ^ shell_id) ()
  in
  check "shell survives cross remove" (response.Http_server.status = 200);
  (* shell.output query decode *)
  let response =
    call state ~method_:"GET"
      ~path:("/api/shell/" ^ shell_id ^ "/output")
      ~query:[ ("cursor", "0"); ("cursor", "1") ] ()
  in
  check "output dup cursor 400" (response.Http_server.status = 400);
  check "output dup cursor message"
    (contains response.Http_server.body "Expected string");
  let response =
    call state ~method_:"GET"
      ~path:("/api/shell/" ^ shell_id ^ "/output")
      ~query:[ ("cursor", "1.5") ] ()
  in
  check "output fractional cursor 400" (response.Http_server.status = 400);
  check "output fractional cursor message"
    (contains response.Http_server.body "Expected an integer");
  let response =
    call state ~method_:"DELETE" ~path:("/api/shell/" ^ shell_id) ()
  in
  check "shell remove 204" (response.Http_server.status = 204);
  (* per-location pty registry + invalid cwd fallback *)
  let response =
    call state ~method_:"POST" ~path:"/api/pty"
      ~body:{|{"command":"/bin/true","cwd":"/etc/hosts"}|} ()
  in
  check "pty create 200" (response.Http_server.status = 200);
  check "pty info keeps cwd"
    (contains response.Http_server.body {|"cwd":"/etc/hosts"|});
  let pty_id = data_id response.Http_server.body in
  Unix.sleepf 0.5;
  let response =
    call state ~method_:"GET" ~path:("/api/pty/" ^ pty_id) ()
  in
  check "pty invalid cwd exit 0"
    (contains response.Http_server.body {|"exitCode":0|});
  let response =
    call state ~method_:"GET" ~path:"/api/pty" ~query:other ()
  in
  check "pty list other empty"
    (contains response.Http_server.body {|"data":[]|});
  let response =
    call state ~method_:"GET" ~path:("/api/pty/" ^ pty_id) ~query:other
      ()
  in
  check "pty get other 404" (response.Http_server.status = 404);
  let response =
    call state ~method_:"DELETE" ~path:("/api/pty/" ^ pty_id)
      ~query:other ()
  in
  check "pty remove other 404" (response.Http_server.status = 404);
  let response =
    call state ~method_:"POST" ~path:"/api/pty" ~query:other
      ~body:{|{"command":"/bin/true"}|} ()
  in
  check "pty create other envelope"
    (contains response.Http_server.body {|"directory":"/"|}
    && contains response.Http_server.body {|"cwd":"/"|});
  print_endline "par128 ok"
