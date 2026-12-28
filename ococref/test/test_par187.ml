(* par187: location/info dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, 127.0.0.1 probes; info/location/reload/
   debug matrix incl. git worktree/submodule/bare, symlink
   shapes, methods, auth, CORS/OPTIONS, header/query forms).
   - Originally identical: info shape/query/methods/auth,
     location.get directory matrix, reload/debug sequencing,
     dangling symlink and fifo handling.
   - Diffs fixed:
     * A linked git worktree location reports
       project.directory=<worktree> but
       project.canonical=<main checkout> (parent of the common
       .git via commondir); ours reported the worktree for
       both. The project row canonical and project.updated
       payload follow, opening a worktree of the serve project
       makes its row visible in project.list, and origin/
       cached-id lookup reads the common git dir.
     * A symlink loop (ELOOP) as named location is 500
       UnknownError like the original's throwing realpath, on
       location.get and location-scoped groups (config/model);
       ours reported 404 LocationNotFoundError. A dangling
       symlink stays 404. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par187: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let sh command =
  if Sys.command command <> 0 then failwith ("par187: sh " ^ command)

let () =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par187-%d" (Unix.getpid ()))
  in
  let proj = Filename.concat base "proj" in
  let wt = Filename.concat base "wt" in
  sh (Printf.sprintf "mkdir -p %s" (Filename.quote proj));
  sh
    (Printf.sprintf
       "git init -q %s && git -C %s config user.email a@b.c && \
        git -C %s config user.name a && echo x > %s/f.txt && \
        git -C %s add . && git -C %s commit -qm init && \
        git -C %s worktree add -q %s"
       (Filename.quote proj) (Filename.quote proj) (Filename.quote proj)
       (Filename.quote proj) (Filename.quote proj) (Filename.quote proj)
       (Filename.quote proj) (Filename.quote wt));
  let proj = Unix.realpath proj in
  let wt = Unix.realpath wt in
  check "worktree root" (Project_id.root wt = wt);
  check "worktree canonical is main checkout"
    (Project_id.canonical wt = proj);
  check "main canonical" (Project_id.canonical proj = proj);
  check "worktree id matches main"
    (Project_id.resolve wt = Project_id.resolve proj);
  (* symlink loop vs dangling *)
  Unix.symlink (Filename.concat base "loop2") (Filename.concat base "loop1");
  Unix.symlink (Filename.concat base "loop1") (Filename.concat base "loop2");
  Unix.symlink (Filename.concat base "nope") (Filename.concat base "dangling");
  let state = Server_gap.make_state ~directory:proj () in
  let call path directory =
    let route, params =
      match Protocol.match_route ~method_:"GET" ~path with
      | Some found -> found
      | None -> failwith ("par187: route " ^ path)
    in
    let request : Http_server.request =
      { method_ = "GET";
        path;
        query = [ ("location[directory]", directory) ];
        headers = [];
        body = "" }
    in
    Server_gap.handler state request route params
  in
  let status_body response =
    match response with
    | Some response -> (response.Http_server.status, response.body)
    | None -> (-1, "")
  in
  let status, body = status_body (call "/api/location" wt) in
  check "location wt 200" (status = 200);
  check "location wt canonical"
    (contains body (Printf.sprintf {|"canonical":%S|} proj));
  check "location wt directory"
    (contains body (Printf.sprintf {|"directory":%S|} wt));
  let status, body =
    status_body (call "/api/location" (Filename.concat base "loop1"))
  in
  check "location loop 500" (status = 500);
  check "location loop unknown" (contains body "UnknownError");
  let status, body =
    status_body (call "/api/location" (Filename.concat base "dangling"))
  in
  check "location dangling 404" (status = 404);
  check "location dangling notfound" (contains body "LocationNotFoundError");
  sh (Printf.sprintf "rm -rf %s" (Filename.quote base));
  print_endline "par187 ok"
