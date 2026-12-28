(* par176: location/info dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, 127.0.0.1 probes; 113-case info/location/
   reload/scratch/debug matrix + flag/scratch rounds + state
   sequences + config-change rounds).
   - Originally identical: info shape/query/methods, location.get
     directory matrix (git/subdir/plain/symlink/file/missing/
     relative/dot/backslash/encoded/workspace params, header vs
     query precedence), reload/scratch/debug methods and payload
     tolerance, scratch bare 404 even with OPENCODE_FLAGS=
     no_project/all (route absent in v2.5.1), debug list/evict
     sequencing, noauth.
   - Diff fixed: serve config was never re-read after startup.
     A config file created/changed after serve start appears in
     config.get in the original within the watcher window, and
     location.reload re-reads it synchronously (even naming a
     missing or unopened directory: reload rebuilds every
     loaded location), including with the file watcher disabled.
     Ours rebuilt ctx entries in the watcher but config.get kept
     the startup snapshot, and the reload endpoint never
     re-read config at all. The watcher/reload rebuild now syncs
     the server context snapshot + flags, and location.reload
     invokes the config reload. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par176: " ^ name)

let () =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par176-%d" (Unix.getpid ()))
  in
  Unix.mkdir base 0o755;
  let state = Server_gap.make_state ~directory:base () in
  let reloads = ref 0 in
  Server_gap.set_config_reload state (fun () -> incr reloads);
  let call method_ path query =
    let route, params =
      match Protocol.match_route ~method_ ~path with
      | Some found -> found
      | None -> failwith ("par176: route " ^ path)
    in
    let request : Http_server.request =
      { method_; path; query; headers = []; body = "{}" }
    in
    Server_gap.handler state request route params
  in
  let status response =
    match response with
    | Some response -> response.Http_server.status
    | None -> -1
  in
  check "reload noarg 204"
    (status (call "POST" "/api/location/reload" []) = 204);
  check "reload noarg re-reads config" (!reloads = 1);
  check "reload missing dir 204"
    (status
       (call "POST" "/api/location/reload"
          [ ("location[directory]", "/nonexistent-par176") ])
     = 204);
  check "reload missing dir still re-reads config" (!reloads = 2);
  check "reload does not activate"
    (Server_gap.opened_locations state = []);
  ignore (call "GET" "/api/location" []);
  check "location.get activates"
    (List.exists
       (fun (dir, _, _) -> dir = base)
       (Server_gap.opened_locations state));
  check "reload opened 204"
    (status (call "POST" "/api/location/reload" []) = 204);
  check "reload opened re-reads config" (!reloads = 3);
  Unix.rmdir base;
  print_endline "par176 ok"
