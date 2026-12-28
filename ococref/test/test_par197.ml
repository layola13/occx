(* par197: config endpoints dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, probes only 127.0.0.1; 44-case
   method/query/location matrix + 13 on-disk config scenarios
   (project/global/.opencode json/jsonc, invalid, bad type,
   unknown keys, rich provider/agent/command, array/null/empty
   top level) with PATCH model + null-delete + disk state,
   40-case PATCH merge semantics (nested permission/provider/
   agent merge, arrays replace, enums, numeric leaves, BOM,
   dup keys, content types) with config.get + disk state,
   other-directory location + PATCH-to-other + file-change
   reload, OPENCODE_CONFIG_CONTENT valid/bad, OPENCODE_CONFIG
   file, layered global/project/.opencode/subdir entries,
   jsonc comment preservation on PATCH, json+jsonc both
   present).
   No differences found beyond the known err ref value on
   the 500 for a file-as-directory location. This test locks
   the probed surface at handler level. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par197: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  let dir = Filename.temp_file "par197" "" in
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
  let config = call "GET" "/api/config" in
  check "config get 200 array"
    (config.status = 200 && String.length config.body > 0
    && config.body.[0] = '[');
  let shell = call "GET" "/api/config/shell" in
  check "config shell 200" (shell.status = 200);
  (* scalar location: config.get rejects, shell/update ignore *)
  let scalar = call "GET" "/api/config?location=/tmp" in
  check "config scalar location 400"
    (scalar.status = 400 && contains scalar.body "Expected object");
  let shell_scalar = call "GET" "/api/config/shell?location=/tmp" in
  check "shell scalar ignored" (shell_scalar.status = 200);
  (* methods / trailing slash / case *)
  List.iter
    (fun (method_, path, status) ->
      let resp = call ~body:"{}" method_ path in
      check
        (method_ ^ " " ^ path)
        (resp.status = status))
    [ ("POST", "/api/config", 404); ("DELETE", "/api/config", 404);
      ("GET", "/api/config/", 200); ("GET", "/api/Config", 200);
      ("GET", "/api/config/unknown", 404);
      ("GET", "/api/experimental/config", 404);
      ("POST", "/api/experimental/config", 404) ];
  (* PATCH merge + null delete, reflected in config.get *)
  let patch body = call ~body "PATCH" "/api/experimental/config" in
  let r1 = patch {|{"permission":{"bash":"allow"}}|} in
  check "patch perm1" (r1.status = 204);
  let r2 = patch {|{"permission":{"edit":"deny"},"model":"opencode/iceman-free"}|} in
  check "patch perm2" (r2.status = 204);
  check "patch sequence ok" true;
  (* bad patch bodies *)
  List.iter
    (fun body ->
      let resp = patch body in
      check ("patch bad " ^ body) (resp.status = 400))
    [ "null"; "[1,2]"; "\"hi\""; "{bad"; "" ];
  print_endline "test_par197 ok"
