open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("platform: " ^ name)

let () =
  (* Identity: pure decision incl. Cygwin split. *)
  check "win32" (Platform.os_of ~os_type:"Win32" ~uname_sysname:"" = Platform.Windows);
  check "cygwin" (Platform.os_of ~os_type:"Cygwin" ~uname_sysname:"CYGWIN_NT" = Platform.Cygwin);
  check "darwin" (Platform.os_of ~os_type:"Unix" ~uname_sysname:"Darwin" = Platform.Darwin);
  check "linux" (Platform.os_of ~os_type:"Unix" ~uname_sysname:"Linux" = Platform.Linux);
  check "other" (Platform.os_of ~os_type:"Unix" ~uname_sysname:"FreeBSD" = Platform.Other_unix);
  check "arch x64" (Platform.arch_of_machine "x86_64" = "x64");
  check "arch amd64" (Platform.arch_of_machine "AMD64" = "x64");
  check "arch arm64" (Platform.arch_of_machine "aarch64" = "arm64");
  check "arch arm64 native" (Platform.arch_of_machine "arm64" = "arm64");
  (* Current host coherence. *)
  check "is_windows" (Platform.is_windows = (Platform.os = Platform.Windows));
  check "posix" (Platform.is_posix = not Platform.is_windows);
  check "devnull" (Platform.devnull_path = if Platform.is_windows then "NUL" else "/dev/null");
  check "delimiter" (Platform.path_delimiter = if Platform.is_windows then ';' else ':');
  check "node platform"
    (Platform.node_platform
     = match Platform.os with
       | Platform.Windows -> "win32"
       | Platform.Cygwin -> "cygwin"
       | Platform.Darwin -> "darwin"
       | Platform.Linux -> "linux"
       | Platform.Other_unix -> "unix");
  (* CA policy contract. *)
  check "ca windows store"
    (Platform.Ca.source_for Platform.Windows (fun _ -> None)
     = Platform.Ca.System_store);
  check "ca env wins"
    (Platform.Ca.source_for Platform.Windows (fun var ->
         if var = "SQREQUEST_CA_FILE" then Some "/tmp/ca.pem" else None)
     = Platform.Ca.Env_file "/tmp/ca.pem");
  check "ca darwin bundle"
    (Platform.Ca.bundle_candidates_for Platform.Darwin
     = [ "/etc/ssl/cert.pem" ]);
  (* Aliases are the same implementations. *)
  check "spawn alias" (Spawn.is_windows = Platform.Process.is_windows);
  check "spawn devnull" (Spawn.devnull_path = Platform.devnull_path);
  check "paths alias"
    ((Global_paths.of_env (fun name ->
          if name = "HOME" then Some "/home/u" else None))
       .Global_paths.data
     = (Platform.Paths.of_env (fun name ->
            if name = "HOME" then Some "/home/u" else None))
         .Platform.Paths.data);
  check "shell platform"
    (Shell_select.platform
     = match Platform.os with
       | Platform.Windows | Platform.Cygwin -> Shell_select.Win32
       | Platform.Darwin -> Shell_select.Darwin
       | Platform.Linux | Platform.Other_unix -> Shell_select.Unix);
  (* Select: pipe readiness + timeout shape on this host. *)
  let r, w = Unix.pipe () in
  let readable, _, _ = Platform.Process.select [ r ] [] [] 0.05 in
  check "select timeout" (readable = []);
  ignore (Unix.write w (Bytes.of_string "x") 0 1);
  let readable, _, _ = Platform.Process.select [ r ] [] [] 1.0 in
  check "select ready" (readable = [ r ]);
  Unix.close r;
  Unix.close w;
  (* Random bytes length. *)
  check "random" (Bytes.length (Platform.Process.random_bytes 32) = 32);
  print_endline "test_platform: ok"
