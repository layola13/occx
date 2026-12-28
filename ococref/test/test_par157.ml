(* par157: location activation events dual-serve vs v2.5.1
   (fresh HOME, git + plain dirs, 127.0.0.1 probes).
   Originally identical: worktree.resolved + project.updated
   gates (par138), session create emits resolved +
   session.created only, reload/evict of a never-opened
   location is a silent 204, restart re-emits project.updated
   but not worktree.resolved.
   Diffs fixed:
   - Activation cascade was missing: building a location
     publishes integration/provider/model.updated, then
     vcs.branch.updated {branch} for git locations with a
     branch checked out (detached HEAD: none), then
     agent/command/skill/artifact/websearch/reference/
     plugin.updated; data {}, envelope location = activated
     directory. Per directory, not per project (subdir after
     root cascades, root after subdir cascades); repeat
     activation is quiet.
   - location.reload of an opened location publishes
     location.shutdown (data {}, envelope location) then the
     cascade again (no project.updated/worktree.resolved);
     config after reload is quiet. Reload of a never-opened
     location publishes nothing and does not open it.
   - debug location evict of an opened location publishes
     location.shutdown and drops it; the next activation
     cascades again without project.updated. Evict of a
     never-opened location publishes nothing.
   Residual: the original emits the cascade asynchronously as
   registries load (ours synchronously, same set/order); a
   models.dev refresh landing after activation additionally
   publishes models-dev.refreshed plus extra
   integration/provider/model rounds in the original (ours
   defers the first refresh 60s and does not publish it);
   legacy Web bundle fidelity. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par157: " ^ name)

let sh command =
  if Sys.command command <> 0 then failwith ("par157 sh: " ^ command)

let types events = List.map (fun (type_, _, _, _) -> type_) events

let cascade_git =
  [
    "integration.updated";
    "provider.updated";
    "model.updated";
    "vcs.branch.updated";
    "agent.updated";
    "command.updated";
    "skill.updated";
    "artifact.updated";
    "websearch.updated";
    "reference.updated";
    "plugin.updated";
  ]

let cascade_plain =
  List.filter (fun t -> t <> "vcs.branch.updated") cascade_git

let () =
  let base = Filename.temp_file "par157" "" in
  Sys.remove base;
  Unix.mkdir base 0o755;
  let proj = Filename.concat base "proj" in
  let plain = Filename.concat base "plain" in
  Unix.mkdir proj 0o755;
  Unix.mkdir plain 0o755;
  sh (Printf.sprintf "git init -q %s" (Filename.quote proj));
  sh
    (Printf.sprintf
       "git -C %s config user.email a@b.c && git -C %s config user.name a"
       (Filename.quote proj) (Filename.quote proj));
  let oc = open_out (Filename.concat proj "f.txt") in
  output_string oc "hi";
  close_out oc;
  sh
    (Printf.sprintf "git -C %s add . && git -C %s commit -qm init"
       (Filename.quote proj) (Filename.quote proj));
  let sub = Filename.concat proj "sub" in
  Unix.mkdir sub 0o755;
  let branch =
    match Server_gap.activation_branch proj with
    | Some branch -> branch
    | None -> failwith "par157: branch"
  in
  check "plain no branch" (Server_gap.activation_branch plain = None);
  let state = Server_gap.make_state ~directory:proj () in
  (* plain activation: project.updated + plain cascade *)
  Server_gap.record_location state plain;
  let events = Server_gap.drain_events_with_id state in
  check "plain cascade types"
    (types events = "project.updated" :: cascade_plain);
  check "plain cascade location/data"
    (List.for_all
       (fun (_, data, _, location) ->
         location = Some plain
         && (data = Json.Object [] || Json.find "id" data <> None))
       events);
  (* repeat quiet *)
  Server_gap.record_location state plain;
  check "repeat quiet" (Server_gap.drain_events_with_id state = []);
  (* reload opened plain: shutdown + cascade, no project.updated *)
  Server_gap.reload_location state plain;
  let events = Server_gap.drain_events_with_id state in
  check "reload types" (types events = "location.shutdown" :: cascade_plain);
  (match events with
   | (_, data, _, location) :: _ ->
       check "shutdown shape" (data = Json.Object [] && location = Some plain)
   | [] -> failwith "par157: reload empty");
  Server_gap.record_location state plain;
  check "config after reload quiet"
    (Server_gap.drain_events_with_id state = []);
  (* evict opened plain: shutdown only; next activation cascades *)
  Server_gap.evict_location state plain;
  check "evict types"
    (types (Server_gap.drain_events_with_id state) = [ "location.shutdown" ]);
  check "evict drops opened"
    (not
       (List.exists
          (fun (dir, _, _) -> dir = plain)
          (Server_gap.opened_locations state)));
  Server_gap.record_location state plain;
  check "activate after evict cascade only"
    (types (Server_gap.drain_events_with_id state) = cascade_plain);
  (* git root activation: resolved + project.updated + git cascade *)
  Server_gap.record_location state proj;
  let events = Server_gap.drain_events_with_id state in
  check "git cascade types"
    (types events
     = "worktree.resolved" :: "project.updated" :: cascade_git);
  (match
     List.find_opt (fun (t, _, _, _) -> t = "vcs.branch.updated") events
   with
   | Some (_, data, _, location) ->
       check "branch data"
         (Json.find "branch" data = Some (Json.String branch)
          && location = Some proj)
   | None -> failwith "par157: vcs.branch.updated missing");
  (* subdir after root: cascade only, location = sub *)
  Server_gap.record_location state sub;
  let events = Server_gap.drain_events_with_id state in
  check "sub cascade types" (types events = cascade_git);
  check "sub cascade location"
    (List.for_all (fun (_, _, _, location) -> location = Some sub) events);
  (* reload/evict never-opened: silent, does not open *)
  let other = Filename.concat base "other" in
  Unix.mkdir other 0o755;
  Server_gap.reload_location state other;
  Server_gap.evict_location state other;
  check "never-opened silent" (Server_gap.drain_events_with_id state = []);
  check "never-opened not opened"
    (not
       (List.exists
          (fun (dir, _, _) -> dir = other)
          (Server_gap.opened_locations state)))
