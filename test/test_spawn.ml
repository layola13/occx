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
  print_endline "test_spawn ok"
