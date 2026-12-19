(* par153: project/worktree dual-serve vs original v2.5.1
   (fresh HOME, git + plain, 127.0.0.1 probes, 102 + 18 + 40
   cases):
   - Already matched: project list/patch matrix (name/icon/
     commands/canonical/unknown), worktree list/create/remove/
     refresh decode and lifecycle, from/directory/branch/
     strategy fields, force required boolean.
   - Diffs fixed: worktree.create ignored a commands.start set
     by project.update after serve startup (the wiring resolved
     a stale project snapshot; the original reads the row each
     create), and the start-command failure message was ours
     instead of "Command failed (exit N): bash -lc <command>"
     plus trimmed stderr (signal death: "Command failed: bash
     -lc <command>: Unknown: ChildProcess.exitCode (bash -lc
     <command>)"); remove with directory "" was unavailable
     instead of resolving to the server cwd; create with an
     empty or through-a-file directory succeeded/400 instead of
     the original mkdir defect 500; branch "" decode said
     "Expected a non-empty string" instead of "Expected a value
     with a length of at least 1". *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par153: " ^ name)

let sh command =
  match Sys.command command with
  | 0 -> ()
  | code -> failwith ("par153: shell " ^ string_of_int code ^ ": " ^ command)

let () =
  let base = Filename.temp_file "par153" "" in
  Sys.remove base;
  Unix.mkdir base 0o755;
  let repo = Filename.concat base "repo" in
  Unix.mkdir repo 0o755;
  sh
    (Printf.sprintf
       "cd %s && git init -q -b main && git config user.email t@t && \
        git config user.name t && echo hi > f.txt && git add . && \
        git commit -qm init"
       repo);
  let repo = Unix.realpath repo in
  let store = Worktree.store_create () in
  ignore (Worktree.store_create_row store ~project_id:"p1" ~directory:repo ());
  let service : Worktree.service =
    {
      store;
      local = true;
      load_settings =
        (fun _ ->
          Ok (Worktree.default_settings ~data_dir:base ~project_id:"p1"));
      on_updated = (fun _ -> ());
    }
  in
  let project start_command : Worktree.project =
    { id = "p1"; worktree = repo; start_command }
  in
  let create start_command name =
    Worktree.create service (project start_command)
      {
        project_id = "p1";
        from = None;
        branch = None;
        directory = Some (Filename.concat base "wts");
        name = Some name;
      }
  in
  (* failing start command: message, stderr, rollback *)
  (match create (Some "echo out; echo err-line >&2; exit 3") "s1" with
   | Error error ->
       check "start fail message"
         (Worktree.error_message error
          = "Command failed (exit 3): bash -lc echo out; echo \
             err-line >&2; exit 3: err-line")
   | Ok _ -> failwith "par153: start fail accepted");
  check "start fail dir rolled back"
    (not (Sys.file_exists (Filename.concat base "wts/s1")));
  check "start fail row rolled back"
    (List.length (Worktree.list service (project None)) = 1);
  (* no stderr: no suffix *)
  (match create (Some "echo only-out; exit 1") "s2" with
   | Error error ->
       check "start fail no stderr"
         (Worktree.error_message error
          = "Command failed (exit 1): bash -lc echo only-out; exit 1")
   | Ok _ -> failwith "par153: start fail 2 accepted");
  (* signal death *)
  (match create (Some "kill -SEGV $$") "s3" with
   | Error error ->
       check "start signal message"
         (Worktree.error_message error
          = "Command failed: bash -lc kill -SEGV $$: Unknown: \
             ChildProcess.exitCode (bash -lc kill -SEGV $$)")
   | Ok _ -> failwith "par153: start signal accepted");
  (* success: cwd and OPENCODE_WORKTREE_BASE/PATH *)
  (match
     create
       (Some
          "pwd > started.txt; echo $OPENCODE_WORKTREE_BASE >> \
           started.txt; echo $OPENCODE_WORKTREE_PATH >> started.txt")
       "s4"
   with
   | Ok info ->
       let ic = open_in (Filename.concat info.directory "started.txt") in
       let lines =
         let rec go acc =
           match input_line ic with
           | line -> go (line :: acc)
           | exception End_of_file -> List.rev acc
         in
         go []
       in
       close_in ic;
       check "start env"
         (lines = [ info.directory; repo; info.directory ])
   | Error error -> failwith (Worktree.error_message error));
  (* whitespace-only start command is skipped *)
  (match create (Some "   ") "s5" with
   | Ok _ -> ()
   | Error error -> failwith (Worktree.error_message error));
  (* canonical "" resolves to cwd *)
  (match Worktree.canonical "" with
   | Ok dir -> check "canonical empty cwd" (dir = Unix.realpath ".")
   | Error _ -> failwith "par153: canonical empty");
  (* create directory "" / through a file: defect, not WorktreeError *)
  let create_in directory name =
    Worktree.create service (project None)
      {
        project_id = "p1";
        from = None;
        branch = None;
        directory = Some directory;
        name = Some name;
      }
  in
  (match create_in "" "d1" with
   | exception Unix.Unix_error _ -> ()
   | _ -> failwith "par153: empty directory accepted");
  (match create_in (Filename.concat repo "f.txt") "d2" with
   | exception Unix.Unix_error _ -> ()
   | _ -> failwith "par153: file directory accepted");
  print_endline "par153 ok"
