(* par146: location/info dual-serve vs original v2.5.1 (51 cases
   + fresh-activation matrix). Diffs fixed:
   - /api/info, /api/debug/location, /api/project, /api/session
     and location.reload naming a directory activated it (debug
     list gained it); original only location-scoped groups
     activate, reload never does.
   - Non-git project id hashed the literal directory; original
     hashes the canonical directory (symlink linkplain = plain,
     ".." = parent). *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("par146: " ^ name)

let () =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par146-%d" (Unix.getpid ()))
  in
  let plain = Filename.concat base "plain" in
  let link = Filename.concat base "linkplain" in
  Unix.mkdir base 0o755;
  Unix.mkdir plain 0o755;
  Unix.symlink plain link;
  check "symlink id = canonical id"
    (Project_id.resolve link = Project_id.resolve plain);
  check "id is directory sha1 of canonical"
    (Project_id.resolve link
     = Project_id.sha1_hex ("directory:" ^ Unix.realpath plain));
  let cwd = Sys.getcwd () in
  Sys.chdir plain;
  let dotdot = Project_id.resolve ".." in
  Sys.chdir cwd;
  check "dotdot id = parent id"
    (dotdot
     = Project_id.sha1_hex ("directory:" ^ Unix.realpath base));
  (* Activation gate: handler-level, via Server_gap state. *)
  let state = Server_gap.make_state ~directory:plain () in
  let call method_ path query =
    let route, params =
      match Protocol.match_route ~method_ ~path with
      | Some found -> found
      | None -> failwith ("par146: route " ^ path)
    in
    let request : Http_server.request =
      { method_; path; query; headers = []; body = "" }
    in
    Server_gap.handler state request route params
  in
  let named = [ ("location[directory]", plain) ] in
  ignore (call "POST" "/api/location/reload" named);
  check "reload does not activate"
    (Server_gap.opened_locations state = []);
  ignore (call "GET" "/api/debug/location" named);
  check "debug does not activate"
    (Server_gap.opened_locations state = []);
  ignore (call "GET" "/api/location" named);
  check "location.get activates"
    (List.exists
       (fun (dir, _, _) -> dir = plain)
       (Server_gap.opened_locations state));
  Unix.unlink link;
  Unix.rmdir plain;
  Unix.rmdir base;
  print_endline "par146 ok"
