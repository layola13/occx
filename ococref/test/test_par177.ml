(* par177: pty/shell dual-serve vs original v2.5.1 (fresh HOME,
   Basic auth, 127.0.0.1 probes; 141-case decode/lifecycle round +
   162-case cwd/env/timeout/list round + 89-case spawn/cwd round +
   40-case tilde/noexec round).
   - Already matched: pty/shell create decode variants, update
     title/size on exited, connect-token/connect errors, output
     cursor/limit slicing, signal/timeout exits, list ordering,
     content-type variants, gzip headers, methods.
   - Diffs fixed:
     * shell.create cwd was joined literally ("$PROJ/./sub",
       "$PROJ/sub/..", "//"); the original path.resolves it
       against the location directory and expands a leading "~"
       or "~/..." (not "~user"), so the reported cwd is
       normalized and "~" spawns in $HOME instead of 503.
     * pty.create rejected a non-executable relative slash path
       ("./noexec.sh", "sub/noexec.sh") and a non-executable
       bare name found in the env PATH with 500; bun-pty only
       requires existence for those (an absolute non-executable
       file still throws), so they spawn and exit in the child.
     * A resolvable-but-unexecable pty command (directory, bad
       interpreter, non-executable relative/bare path) exited
       127; bun-pty's child exits 1. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par177: " ^ name)

let () =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par177-%d" (Unix.getpid ()))
  in
  Unix.mkdir base 0o755;
  Unix.mkdir (Filename.concat base "sub") 0o755;
  let noexec = Filename.concat base "noexec.sh" in
  let oc = open_out noexec in
  output_string oc "#!/bin/sh\necho hi\n";
  close_out oc;
  Unix.chmod noexec 0o644;
  (* pty spawn validation + child exit code *)
  let registry = Pty.make_registry ~directory:base () in
  let create command ?(env = []) () =
    Pty.create registry
      { Pty.command = Some command; args = []; cwd = None; title = None; env }
  in
  let wait_exit id =
    let rec go tries =
      match Pty.get registry id with
      | Some info when info.Pty.status = "exited" -> info
      | Some _ when tries > 0 ->
          Unix.sleepf 0.1;
          go (tries - 1)
      | _ -> failwith "par177: pty did not exit"
    in
    go 50
  in
  (match create noexec () with
   | Error _ -> ()
   | Ok _ -> failwith "par177: absolute non-executable accepted");
  List.iter
    (fun (label, command, env) ->
      match create command ~env () with
      | Ok info ->
          let exited = wait_exit info.Pty.id in
          check (label ^ " exit 1") (exited.Pty.exit_code = Some 1);
          ignore (Pty.remove registry info.Pty.id)
      | Error _ -> failwith ("par177: " ^ label ^ " rejected"))
    [
      ("relative noexec", "./noexec.sh", []);
      ("bare noexec", "noexec.sh", [ ("PATH", base) ]);
      ("directory", "./sub", []);
    ];
  (* shell cwd resolution *)
  let shell_registry =
    Shell_registry.make
      ~output_dir:(Filename.concat base "shell-out")
      ~directory:base ()
  in
  let shell_cwd ?cwd () =
    match
      Shell_registry.create shell_registry
        {
          Shell_registry.command = "true";
          cwd;
          timeout_ms = None;
          metadata = Json.Object [];
        }
    with
    | Ok info ->
        ignore (Shell_registry.remove shell_registry info.Shell_registry.id);
        info.Shell_registry.cwd
    | Error message -> failwith ("par177: shell create: " ^ message)
  in
  check "cwd dot" (shell_cwd ~cwd:"." () = base);
  check "cwd ./sub" (shell_cwd ~cwd:"./sub" () = Filename.concat base "sub");
  check "cwd sub/" (shell_cwd ~cwd:"sub/" () = Filename.concat base "sub");
  check "cwd sub/.." (shell_cwd ~cwd:"sub/.." () = base);
  check "cwd //" (shell_cwd ~cwd:"//" () = "/");
  check "cwd abs dot"
    (shell_cwd ~cwd:(base ^ "/sub/..") () = base);
  let old_home = Sys.getenv_opt "HOME" in
  Unix.putenv "HOME" base;
  check "cwd tilde" (shell_cwd ~cwd:"~" () = base);
  check "cwd tilde slash" (shell_cwd ~cwd:"~/" () = base);
  check "cwd tilde sub"
    (shell_cwd ~cwd:"~/sub" () = Filename.concat base "sub");
  (match old_home with
   | Some home -> Unix.putenv "HOME" home
   | None -> Unix.putenv "HOME" "");
  print_endline "par177 ok"
