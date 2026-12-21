open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("spawn: " ^ name)

let read_all fd =
  let buf = Buffer.create 256 in
  let chunk = Bytes.create 256 in
  let rec loop () =
    match Unix.read fd chunk 0 (Bytes.length chunk) with
    | 0 -> ()
    | n ->
        Buffer.add_subbytes buf chunk 0 n;
        loop ()
  in
  loop ();
  Buffer.contents buf

let () =
  (* devnull opens on every platform (NUL on Windows). *)
  let devnull = Spawn.open_devnull [ Unix.O_RDWR ] in
  Unix.close devnull;
  check "devnull path"
    (Spawn.devnull_path = if Spawn.is_windows then "NUL" else "/dev/null");
  (* Echo through a pipe + pipe-safe select readiness. *)
  let out_r, out_w = Unix.pipe ~cloexec:true () in
  let prog, argv =
    if Spawn.is_windows then ("cmd.exe", [| "cmd.exe"; "/c"; "echo"; "spawn-ok" |])
    else ("echo", [| "echo"; "spawn-ok" |])
  in
  let pid =
    Spawn.spawn ~prog ~argv ~stdin:Unix.stdin ~stdout:out_w ~stderr:out_w ()
  in
  Unix.close out_w;
  let readable, _, _ = Spawn.select [ out_r ] [] [] 5.0 in
  check "select readable" (readable <> []);
  let output = read_all out_r in
  Unix.close out_r;
  let _, status = Unix.waitpid [] pid in
  check "echo exit" (status = Unix.WEXITED 0);
  check "echo output"
    (let needle = "spawn-ok" in
     let rec go i =
       i + String.length needle <= String.length output
       && (String.sub output i (String.length needle) = needle || go (i + 1))
     in
     go 0);
  (* Select on an idle pipe times out empty instead of raising
     (Windows Unix.select would raise on a pipe). *)
  let idle_r, idle_w = Unix.pipe ~cloexec:true () in
  let readable, _, _ = Spawn.select [ idle_r ] [] [] 0.05 in
  check "select timeout" (readable = []);
  Unix.close idle_r;
  Unix.close idle_w;
  (* Exec failure: Unix child exits 127, Windows raises. *)
  let out_r, out_w = Unix.pipe ~cloexec:true () in
  (match
     Spawn.spawn ~prog:"opencode-no-such-program-xyz"
       ~argv:[| "opencode-no-such-program-xyz" |] ~stdin:Unix.stdin
       ~stdout:out_w ~stderr:out_w ()
   with
   | pid ->
       Unix.close out_w;
       ignore (read_all out_r);
       let _, status = Unix.waitpid [] pid in
       check "exec fail 127" (status = Unix.WEXITED 127)
   | exception Unix.Unix_error _ ->
       check "exec fail raises on windows" Spawn.is_windows;
       Unix.close out_w);
  Unix.close out_r;
  (* PTY session through the registry: forkpty on Unix, ConPTY
     on Windows.  Interactive shell so write/resize/kill are all
     exercised, then a short-lived command for the exit code. *)
  let contains haystack needle =
    let lh = String.length haystack and ln = String.length needle in
    let rec go i =
      i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
    in
    go 0
  in
  let wait_until name condition =
    let deadline = Unix.gettimeofday () +. 10.0 in
    let rec go () =
      if condition () then ()
      else if Unix.gettimeofday () > deadline then
        failwith ("spawn: timeout " ^ name)
      else begin
        Thread.delay 0.02;
        go ()
      end
    in
    go ()
  in
  let registry = Pty.make_registry ~directory:(Sys.getcwd ()) () in
  let shell = if Spawn.is_windows then "cmd.exe" else "/bin/sh" in
  let info =
    match
      Pty.create registry
        {
          Pty.command = Some shell;
          args = [];
          cwd = None;
          title = None;
          env = [];
        }
    with
    | Ok info -> info
    | Error message -> failwith ("spawn: pty create " ^ message)
  in
  check "pty pid" (info.Pty.pid > 0);
  let received = Buffer.create 256 in
  let attachment =
    match
      Pty.attach registry info.Pty.id ~cursor:None
        ~on_data:(Buffer.add_string received)
        ~on_end:(fun _ -> ())
    with
    | Ok attachment -> attachment
    | Error _ -> failwith "spawn: pty attach"
  in
  Buffer.add_string received attachment.Pty.replay;
  attachment.Pty.activate ();
  check "pty resize"
    (Pty.update registry info.Pty.id ~title:None ~size:(Some (100, 30))
     <> None);
  attachment.Pty.write
    (if Spawn.is_windows then "echo conpty-ok\r\n" else "echo conpty-ok\n");
  wait_until "pty echo" (fun () ->
      Pty.poll registry;
      contains (Buffer.contents received) "conpty-ok");
  (* Remove kills the still-running shell (SIGHUP session on
     Unix, job termination on Windows) and closes the pipes. *)
  check "pty remove" (Pty.remove registry info.Pty.id);
  check "pty removed" (Pty.get registry info.Pty.id = None);
  let echo_info =
    match
      Pty.create registry
        {
          Pty.command = Some shell;
          args =
            (if Spawn.is_windows then [ "/c"; "echo"; "conpty-exit" ]
             else [ "-c"; "echo conpty-exit" ]);
          cwd = None;
          title = None;
          env = [];
        }
    with
    | Ok info -> info
    | Error message -> failwith ("spawn: pty echo create " ^ message)
  in
  wait_until "pty exit" (fun () ->
      Pty.poll registry;
      echo_info.Pty.status = "exited");
  check "pty exit code" (echo_info.Pty.exit_code = Some 0);
  ignore (Pty.remove registry echo_info.Pty.id);
  Pty.shutdown registry;
  print_endline "test_spawn ok"
