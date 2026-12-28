(* par194: project/worktree endpoints dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, probes only 127.0.0.1;
   238-case matrix: project list/update decode + lifecycle,
   worktree list/create/remove/refresh decode, name/branch/
   directory/from variants, external worktree, dirty/locked/
   prunable remove; 138-case matrix: plain/empty/other/nested/
   subdir activation, traversal names, branch refs, archived
   toggle, icon/commands, start command, content-type/BOM/
   dup-key, HEAD/OPTIONS, uppercase id; 38-case config
   worktree.directory + restart persistence).
   Already matched: all of the above (random worktree slugs,
   project-id hash segment, err refs, and the cold
   service_starting 503 timing aside).
   Diff fixed: activating a linked worktree or a second main
   checkout (clone) of an already-activated project did not
   register it in the worktree inventory, so worktree.list
   missed it and create from it failed source-not-found. The
   original registers every activated git checkout: linked
   worktrees with strategy "git", main checkouts unowned. *)
open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par194: " ^ name)

let sh command =
  let pid =
    Unix.create_process_env "bash" [| "bash"; "-lc"; command |]
      (Unix.environment ()) Unix.stdin Unix.stdout Unix.stderr
  in
  match Unix.waitpid [] pid with
  | _, Unix.WEXITED 0 -> ()
  | _ -> failwith ("command failed: " ^ command)

let () =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par194-%d" (Unix.getpid ()))
  in
  sh (Printf.sprintf "rm -rf %s && mkdir -p %s/home %s/plain"
        (Filename.quote base) (Filename.quote base)
        (Filename.quote base));
  let a = Filename.concat base "a" in
  let b = Filename.concat base "b" in
  let linked = Filename.concat base "linked" in
  let plain = Filename.concat base "plain" in
  sh
    (Printf.sprintf
       "export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t \
        GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t; \
        git init -q -b main %s && echo same > %s/a.txt && \
        git -C %s add . && git -C %s commit -qm init && \
        git clone -q %s %s && \
        git -C %s worktree add -q %s -b linked-br"
       (Filename.quote a) (Filename.quote a) (Filename.quote a)
       (Filename.quote a) (Filename.quote a) (Filename.quote b)
       (Filename.quote a) (Filename.quote linked));
  let db =
    match
      Sqlite_store.open_store (Filename.concat base "home/opencode.db")
    with
    | Ok db -> db
    | Error e -> failwith (Sqlite_store.error_to_string e)
  in
  let state = Server_gap.make_state ~directory:a () in
  Server_gap.attach_db state db;
  let project_id = Project_id.resolve a in
  let rows () =
    match Sqlite_store.worktree_list db ~project_id with
    | Ok entries ->
        List.map
          (fun (e : Sqlite_store.worktree_entry) ->
            (e.directory, e.strategy))
          entries
    | Error e -> failwith (Sqlite_store.error_to_string e)
  in
  Server_gap.record_location state a;
  check "main checkout unowned" (rows () = [ (a, None) ]);
  Server_gap.record_location state linked;
  check "linked worktree git strategy"
    (rows () = [ (linked, Some "git"); (a, None) ]);
  Server_gap.record_location state b;
  check "second checkout unowned"
    (rows () = [ (b, None); (linked, Some "git"); (a, None) ]);
  (* plain directory registers nothing for this project *)
  Server_gap.record_location state plain;
  check "plain registers nothing"
    (rows () = [ (b, None); (linked, Some "git"); (a, None) ]);
  (* re-activation does not duplicate or reorder *)
  Server_gap.record_location state linked;
  Server_gap.record_location state b;
  check "re-activation stable"
    (rows () = [ (b, None); (linked, Some "git"); (a, None) ]);
  Sqlite_store.close db;
  sh (Printf.sprintf "rm -rf %s" (Filename.quote base))
