open Occx_lib

let failures = ref 0

let check name cond =
  if cond then Printf.printf "ok - %s\n" name
  else begin
    Printf.printf "FAIL - %s\n" name;
    incr failures
  end

let () =
  (* Command surface: 28 enum entries on Linux (24 visible incl.
     no [app], 4 hidden), exec alias e. *)
  check "command count" (List.length Codex_cli.commands = 28);
  check "visible count"
    (List.length (List.filter (fun c -> not c.Codex_cli.hidden)
                    Codex_cli.commands)
     = 24);
  check "hidden count"
    (List.length (List.filter (fun c -> c.Codex_cli.hidden)
                    Codex_cli.commands)
     = 4);
  check "exec alias"
    (match Codex_cli.find_command "e" with
     | Some c -> c.Codex_cli.name = "exec"
     | None -> false);
  check "no apply/cloud top-level"
    (Codex_cli.find_command "apply" = None
     && Codex_cli.find_command "cloud" = None);
  check "help hides hidden commands"
    (let h = Codex_cli.help_text in
     let contains sub =
       let n = String.length h and m = String.length sub in
       let rec go i = i + m <= n && (String.sub h i m = sub || go (i + 1)) in
       go 0
     in
     contains "exec" && not (contains "tcp-tunnel")
     && contains "codex [OPTIONS] [PROMPT]");
  check "parse version" (Codex_cli.parse [ "--version" ] = Codex_cli.Version);
  check "parse unknown"
    (Codex_cli.parse [ "frobnicate" ] = Codex_cli.Unknown_command "frobnicate");
  (* CODEX_HOME resolution, upstream wording. *)
  let probe_missing =
    {
      Codex_home.metadata = (fun _ -> `Missing);
      canonicalize = (fun p -> Ok p);
    }
  in
  check "codex_home missing is fatal"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "/nope")
     = Error "CODEX_HOME points to \"/nope\", but that path does not exist");
  let probe_file =
    { Codex_home.metadata = (fun _ -> `File); canonicalize = (fun p -> Ok p) }
  in
  check "codex_home file is fatal"
    (Codex_home.resolve ~probe:probe_file ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "/etc/hosts")
     = Error
         "CODEX_HOME points to \"/etc/hosts\", but that path is not a \
          directory");
  let probe_dir =
    {
      Codex_home.metadata = (fun _ -> `Dir);
      canonicalize = (fun _ -> Ok "/canonical/.codex");
    }
  in
  check "codex_home dir canonicalized"
    (Codex_home.resolve ~probe:probe_dir ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "rel/.codex")
     = Ok "/canonical/.codex");
  check "codex_home default"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:(Some "/home/u")
       ~codex_home_env:None
     = Ok "/home/u/.codex");
  check "codex_home empty env is default"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:(Some "/home/u")
       ~codex_home_env:(Some "")
     = Ok "/home/u/.codex");
  check "no home directory"
    (Codex_home.resolve ~probe:probe_missing ~home_dir:None
       ~codex_home_env:None
     = Error "Could not find home directory");
  if !failures > 0 then exit 1
