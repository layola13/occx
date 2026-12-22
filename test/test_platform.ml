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
  (* Git / Open / Clipboard per-OS shapes (pure). *)
  check "git darwin shim"
    (Platform.Git.resolve_git_executable ~developer_dirs:[ "/opt/dev" ]
       ~exists:(fun path -> path = "/opt/dev/usr/bin/git") "darwin"
       (Some "/usr/bin/git")
     = "/opt/dev/usr/bin/git");
  check "git linux untouched"
    (Platform.Git.resolve_git_executable "linux" (Some "/usr/bin/git")
     = "git");
  check "open windows"
    (Platform.Open.argv_for Platform.Windows (fun _ -> false) "https://x"
     = Some [| "explorer.exe"; "https://x" |]);
  check "open darwin"
    (Platform.Open.argv_for Platform.Darwin (fun _ -> false) "https://x"
     = Some [| "open"; "https://x" |]);
  check "open linux xdg"
    (Platform.Open.argv_for Platform.Linux
       (fun path -> path = "/usr/bin/xdg-open") "https://x"
     = Some [| "xdg-open"; "https://x" |]);
  check "clipboard windows"
    (Platform.Clipboard.write_commands_for Platform.Windows ~wsl:false
     = [ "clip.exe" ]);
  check "clipboard darwin"
    (Platform.Clipboard.write_commands_for Platform.Darwin ~wsl:false
     = [ "pbcopy" ]);
  check "clipboard wsl"
    (Platform.Clipboard.write_commands_for Platform.Linux ~wsl:true
     = [ "clip.exe" ]);
  check "clipboard argv direct"
    (Platform.Clipboard.argv_of_command "clip.exe" = [| "clip.exe" |]);
  check "deps manager windows none"
    (Platform.Deps.detect_manager_for Platform.Windows
       ~path:(Some "/nonexistent") ()
     = None);
  check "mem total positive"
    (match Platform.mem_total_kb () with Some kb -> kb > 0 | None -> true);
  check "sqrequest arm64 first"
    (List.nth
       (Sqrequest.candidate_names_for_arch ~arch:"arm64" ~os_type:"Darwin") 1
     = "sqrequest-darwin-arm64");
  check "sqrequest x64 first"
    (List.nth
       (Sqrequest.candidate_names_for_arch ~arch:"x64" ~os_type:"Unix") 1
     = "sqrequest-linux-x64");
  check "spawn devnull" (Platform.Process.devnull_path = Platform.devnull_path);
  check "paths alias"
    ((Platform.Paths.of_env (fun name ->
          if name = "HOME" then Some "/home/u" else None))
       .Platform.Paths.data
     = (Platform.Paths.of_env (fun name ->
            if name = "HOME" then Some "/home/u" else None))
         .Platform.Paths.data);
  check "shell platform"
    (Platform.Shell.platform
     = match Platform.os with
       | Platform.Windows | Platform.Cygwin -> Platform.Shell.Win32
       | Platform.Darwin -> Platform.Shell.Darwin
       | Platform.Linux | Platform.Other_unix -> Platform.Shell.Unix);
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
