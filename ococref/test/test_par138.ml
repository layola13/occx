(* par138: event/subscribe dual-serve vs v2.5.1 (fresh HOME,
   git project, 127.0.0.1 probes). Originally identical:
   server.connected + immediate/15s heartbeat comment frames,
   types filter live (session.created only), odd types values
   (wildcard/session.*/empty/space/case/rpc/rpc./heartbeat
   statuses), Last-Event-ID ignored, accept json still SSE,
   location-scoped subscribe does not filter other locations,
   session created/renamed/archived/deleted frame shapes and
   durable seq/version, file/branch changes emit nothing in
   the window.
   Diff fixed: location activation events were missing.
   - worktree.resolved (durable v1, aggregate = projectID,
     seq 0, data {projectID, directory = checkout root,
     previous = sha1("directory:" ^ root)}) is published once
     per git project ever, on first location activation or
     first session creation (before session.created); plain
     directories never resolve; restart does not re-emit.
   - project.updated (envelope location = activated
     directory, data = project info) is published once per
     project per process on first location-scoped activation
     (subdir covers root; session create alone does not emit
     it, a later location request does; restart re-emits).
   Residual: the async catalog cascade after activation
   (integration/provider/model/agent/command/skill/artifact/
   websearch/reference/plugin/vcs.branch .updated,
   models-dev.refreshed) is not emitted; legacy /event and
   /global/event return the Web bundle on both sides (bundle
   fidelity gap). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par138: " ^ name)

let sh command =
  if Sys.command command <> 0 then failwith ("par138 sh: " ^ command)

let field name json =
  match Json.find name json with
  | Some (Json.String value) -> Some value
  | _ -> None

let () =
  let base = Filename.temp_file "par138" "" in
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
  let state = Server_gap.make_state ~directory:proj () in
  (* par157: activation also emits the registry cascade;
     this test asserts only resolved/project.updated. *)
  let drain () =
    List.filter
      (fun (type_, _, _, _) ->
        type_ = "worktree.resolved" || type_ = "project.updated")
      (Server_gap.drain_events_with_id state)
  in
  (* plain directory: project.updated only, no resolved *)
  Server_gap.record_location state plain;
  let events = drain () in
  check "plain one event" (List.length events = 1);
  (match events with
   | [ (type_, data, _, location) ] ->
       check "plain project.updated" (type_ = "project.updated");
       check "plain location" (location = Some plain);
       check "plain canonical" (field "canonical" data = Some plain);
       check "plain no vcs" (Json.find "vcs" data = None)
   | _ -> failwith "par138: plain shape");
  (* subdir activation: resolved (root) then project.updated (sub) *)
  Server_gap.record_location state sub;
  let events = drain () in
  check "sub two events" (List.length events = 2);
  (match events with
   | [ (t1, d1, _, l1); (t2, d2, _, l2) ] ->
       check "resolved first" (t1 = "worktree.resolved" && l1 = None);
       check "resolved directory root" (field "directory" d1 = Some proj);
       check "resolved previous"
         (field "previous" d1
          = Some (Project_id.sha1_hex ("directory:" ^ proj)));
       check "resolved projectID"
         (field "projectID" d1 = Some (Project_id.resolve proj));
       check "project.updated second" (t2 = "project.updated");
       check "project.updated location sub" (l2 = Some sub);
       check "project.updated canonical root"
         (field "canonical" d2 = Some proj);
       check "project.updated vcs" (field "vcs" d2 = Some "git")
   | _ -> failwith "par138: sub shape");
  (* root after subdir: nothing (per-project gates) *)
  Server_gap.record_location state proj;
  check "root after sub quiet" (drain () = []);
  (* repeat activation: nothing *)
  Server_gap.record_location state sub;
  check "repeat quiet" (drain () = []);
  (* take_resolved_event once-only, plain never *)
  let state2 = Server_gap.make_state ~directory:proj () in
  check "plain never resolves"
    (Server_gap.take_resolved_event state2 plain = None);
  check "resolved once"
    (Server_gap.take_resolved_event state2 proj <> None);
  check "resolved not twice"
    (Server_gap.take_resolved_event state2 proj = None);
  (* durable aggregate for resolved is the project *)
  check "resolved durable type"
    (Protocol.is_durable_event_type "worktree.resolved");
  check "resolved durable version"
    (Protocol.durable_version "worktree.resolved" = 1)
