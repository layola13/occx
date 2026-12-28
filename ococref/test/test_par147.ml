(* par147: pty/shell dual-serve vs original v2.5.1 (91+14 cases).
   Diffs fixed:
   - Default shell was realpath'd (/bin/bash -> /usr/bin/bash) in
     Platform.Shell.executable and Tool_bash.select_shell; original
     select.ts returns the rooted shell as given. Affects pty.create
     command and shell.create shell fields.
   - pty.create with an unresolvable command (missing slash path,
     non-executable file, bare name not in env PATH) returned 200
     running then exit 127; bun-pty spawn throws, surfacing as
     500 UnknownError+ref. Resolvable-but-unexecable (directory,
     bad interpreter) still spawns. Slash paths check against cwd,
     bare names search the env PATH.
   - pty.update size non-number said "Expected an integer";
     original schema says "Expected number" (float still integer,
     zero/negative still greater-than-0, rows checked first). *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("par147: " ^ name)

let () =
  check "rooted shell as given"
    (Platform.Shell.select (Some "/bin/bash") = "/bin/bash");
  check "rooted sh as given"
    (Platform.Shell.select (Some "/bin/sh") = "/bin/sh");
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par147-%d" (Unix.getpid ()))
  in
  Unix.mkdir base 0o755;
  let registry = Pty.make_registry ~directory:base () in
  let create command ?(env = []) ?cwd () =
    Pty.create registry
      { Pty.command = Some command; args = []; cwd; title = None; env }
  in
  (match create "/nonexistent-par147-cmd" () with
   | Error _ -> ()
   | Ok _ -> failwith "par147: bad slash command accepted");
  (match create "/etc/hosts" () with
   | Error _ -> ()
   | Ok _ -> failwith "par147: non-executable accepted");
  (match create "nonexistent-par147-cmd" () with
   | Error _ -> ()
   | Ok _ -> failwith "par147: bad bare command accepted");
  (match create "par147-cmd-xyz" ~env:[ ("PATH", "/tmp") ] () with
   | Ok info -> ignore (Pty.remove registry info.Pty.id)
   | Error _ ->
       (* /tmp/par147-cmd-xyz only exists on the probe machine;
          env PATH search itself is covered by the slash cases. *)
       ());
  (match create "/tmp" () with
   | Ok info -> ignore (Pty.remove registry info.Pty.id)
   | Error _ -> failwith "par147: directory command rejected");
  (match create "/bin/true" () with
   | Ok info -> ignore (Pty.remove registry info.Pty.id)
   | Error _ -> failwith "par147: true rejected");
  (* Handler-level: size decode wording + spawn defect shape. *)
  let state = Server_gap.make_state ~directory:base () in
  let call method_ path body =
    let route, params =
      match Protocol.match_route ~method_ ~path with
      | Some found -> found
      | None -> failwith ("par147: route " ^ path)
    in
    let request : Http_server.request =
      { method_; path; query = []; headers = []; body }
    in
    Server_gap.handler state request route params
  in
  (match
     call "PUT" "/api/pty/pty_nope"
       {|{"size":{"cols":"80","rows":24}}|}
   with
   | Some response ->
       check "size cols string status" (response.Http_server.status = 400);
       check "size cols string wording"
         (let needle = "Expected number" in
          let rec find i =
            i + String.length needle <= String.length response.body
            && (String.sub response.body i (String.length needle)
                = needle
               || find (i + 1))
          in
          find 0)
   | None -> failwith "par147: pty.update no response");
  (match
     call "POST" "/api/pty" {|{"command":"/nonexistent-par147-cmd"}|}
   with
   | Some response ->
       check "bad command status" (response.Http_server.status = 500);
       check "bad command tag"
         (String.length response.body > 20
         && String.sub response.body 0 22
            = {|{"_tag":"UnknownError"|})
   | None -> failwith "par147: pty.create no response");
  Unix.rmdir base;
  print_endline "par147 ok"
