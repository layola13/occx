(* par172: project/worktree payload dual-serve vs original v2.5.1
   (fresh HOME, git + plain + second git project, 127.0.0.1
   probes, ~140 + 25 + SSE/restart cases):
   - Already matched: project.list archived/location variants,
     project.update name/icon/commands/canonical/archived/
     sandboxes/vcs/worktree/id/time payloads (empty/null/extra/
     unicode/long), unknown/global update, worktree create
     name/branch/from/strategy/directory matrix, remove and
     refresh lifecycle, archived/deleted-directory projects,
     start command on a non-serve project, restart persistence.
   - Diffs fixed: worktree list/create/refresh resolved only the
     serve project, so another activated project (git or plain)
     returned ProjectNotFoundError; the original resolves any
     stored project row. A git project's root row is seeded on
     first inventory access (list shows it, create sources from
     it); a plain project gets no root (list [], create 400
     source-not-found, refresh 204). After project.update moves
     canonical elsewhere no new root is seeded (list keeps the
     old root, create fails on the new canonical).
     worktree.updated {projectID} was never published on
     create/remove/refresh inventory change, and the envelope
     location was stamped with the serve directory; the
     original publishes it with no location (vcs.init keeps its
     request location). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par172: " ^ name)

let contains haystack needle = Worktree.contains_sub haystack needle

let sh command =
  match Sys.command command with
  | 0 -> ()
  | code -> failwith ("par172: shell " ^ string_of_int code)

let request ?(query = []) ?(body = "") method_ path : Http_server.request =
  { method_; path; query; headers = []; body }

let route operation =
  match
    List.find_opt
      (fun (r : Protocol.route) -> r.operation = operation)
      Protocol.routes
  with
  | Some route -> route
  | None -> failwith ("par172: no route " ^ operation)

let () =
  let base = Filename.temp_file "par172" "" in
  Sys.remove base;
  Unix.mkdir base 0o755;
  let mk_repo name =
    let repo = Filename.concat base name in
    Unix.mkdir repo 0o755;
    sh
      (Printf.sprintf
         "cd %s && git init -q -b main && git config user.email t@t && \
          git config user.name t && echo hi > f.txt && git add . && \
          git commit -qm init"
         repo);
    Unix.realpath repo
  in
  let repo = mk_repo "repo" in
  let other = mk_repo "other" in
  let plain = Filename.concat base "plain" in
  Unix.mkdir plain 0o755;
  let plain = Unix.realpath plain in
  let projects =
    [
      ("serve", { Worktree.id = "serve"; worktree = repo; start_command = None });
      ("other", { Worktree.id = "other"; worktree = other; start_command = None });
      ("plain", { Worktree.id = "plain"; worktree = plain; start_command = None });
    ]
  in
  let wiring =
    Worktree_wire.make ~data_dir:base
      ~resolve_project:(fun id -> List.assoc_opt id projects)
      ()
  in
  let call operation ?query ?body method_ path =
    Option.get
      (Worktree_wire.handle wiring (request ?query ?body method_ path)
         (route operation))
  in
  let list id =
    call "worktree.list" ~query:[ ("projectID", id) ] "GET" "/api/worktree"
  in
  let post operation body = call operation ~body "POST" "/api/worktree" in
  (* plain project: list [], create source-not-found, refresh 204 *)
  let response = list "plain" in
  check "plain list" (response.status = 200 && response.body = "[]");
  let response =
    post "worktree.create" {|{"projectID":"plain","name":"w1"}|}
  in
  check "plain create status" (response.status = 400);
  check "plain create message"
    (contains response.body
       ("Cannot create a worktree from " ^ plain
        ^ ": it is not a checkout of this project that supports \
           worktrees, such as a git repository"));
  let response =
    call "worktree.refresh" ~body:{|{"projectID":"plain"}|} "POST"
      "/api/worktree/refresh"
  in
  check "plain refresh" (response.status = 204);
  (* other git project: root seeded on first access, create works *)
  let response = list "other" in
  check "other list root"
    (response.status = 200 && contains response.body other);
  ignore (Server_gap.drain_events_with_id Server_gap.default_state);
  let response =
    post "worktree.create" {|{"projectID":"other","name":"wother"}|}
  in
  check "other create" (response.status = 200);
  check "other create dir" (contains response.body "wother");
  (* worktree.updated published with projectID, no location *)
  let events =
    Server_gap.drain_events_with_id Server_gap.default_state
  in
  check "worktree.updated event"
    (List.exists
       (fun (type_, data, _, location) ->
         type_ = "worktree.updated" && location = None
         && Json.find "projectID" data = Some (Json.String "other"))
       events);
  let response = list "other" in
  check "other list after create"
    (contains response.body "wother" && contains response.body other);
  (* canonical moved elsewhere: inventory keeps old root, no new
     root seeded, create sources from the new canonical and fails *)
  let moved =
    Worktree_wire.make ~data_dir:base
      ~resolve_project:(fun id ->
        if id = "serve" then
          Some { Worktree.id = "serve"; worktree = other; start_command = None }
        else List.assoc_opt id projects)
      ~store:wiring.Worktree_wire.service.Worktree.store ()
  in
  ignore (list "serve");
  let response =
    Option.get
      (Worktree_wire.handle moved
         (request ~query:[ ("projectID", "serve") ] "GET" "/api/worktree")
         (route "worktree.list"))
  in
  check "moved list keeps old root"
    (contains response.body repo && not (contains response.body other));
  let response =
    Option.get
      (Worktree_wire.handle moved
         (request ~body:{|{"projectID":"serve","name":"wmoved"}|} "POST"
            "/api/worktree")
         (route "worktree.create"))
  in
  check "moved create fails" (response.status = 400);
  check "moved create message"
    (contains response.body ("Cannot create a worktree from " ^ other));
  (* unknown project still 404 *)
  let response = list "nope" in
  check "unknown list" (response.status = 404);
  check "unknown message" (contains response.body "Project not found: nope")
