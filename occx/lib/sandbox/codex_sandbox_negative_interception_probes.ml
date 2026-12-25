(* Negative sandbox-interception probes, completeness
   deepening rounds 49-50 (sandbox line).  Round 50 expands
   the suite from 7 to 19 probes: append/truncate/rename/
   mkdir/chmod of host territory, symlink and dotdot escapes,
   .agents/.aws carve-outs, loopback-only netns and UDP egress
   under --unshare-net, and read-only-policy delete.

   Each probe runs a command that attempts a forbidden action
   inside the argv produced by the verified production path
   (Codex_bwrap.create_bwrap_command_args, launcher form with
   --as-pid-1) and asserts the system blocks it: non-zero exit
   and the forbidden effect absent on the host afterwards.  A
   positive control (write inside the workspace) must succeed
   first; if it cannot, the environment cannot run bwrap at
   all and the suite reports Environment_unavailable instead
   of fake-green.  If the full upstream argv fails to set up
   (e.g. nested VMs that refuse the /proc mount), the suite
   retries with only the --proc pair removed and labels the
   variant Proc_omitted -- that is evidence about mount
   interception, not platform verification of the full argv,
   so platform_verified stays false either way.

   ococ overlap registered only: no ococ sandbox probe code. *)

let platform_verified = false

type variant = Full_argv | Proc_omitted | Environment_unavailable

type probe = {
  name : string;
  blocked : bool;
  detail : string;
}

type suite = { variant : variant; probes : probe list }

let string_of_variant = function
  | Full_argv -> "full-argv"
  | Proc_omitted -> "proc-omitted"
  | Environment_unavailable -> "environment-unavailable"

let remove_proc_pair argv =
  let rec go = function
    | "--proc" :: _path :: rest -> go rest
    | x :: rest -> x :: go rest
    | [] -> []
  in
  go argv

(* Run [argv] (bwrap launcher form) with output discarded;
   returns the exit code, or -1 on spawn failure. *)
let run_argv argv =
  match argv with
  | [] -> -1
  | prog :: _ ->
      let devnull =
        Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0o600
      in
      let pid =
        Unix.create_process prog (Array.of_list argv) Unix.stdin devnull
          devnull
      in
      Unix.close devnull;
      (match Unix.waitpid [] pid with
       | _, Unix.WEXITED code -> code
       | _, Unix.WSIGNALED _ -> -2
       | _, Unix.WSTOPPED _ -> -3)

let file_exists path = Sys.file_exists path

let write_file path contents =
  let oc = open_out path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

(* Build the launcher argv for [command] under [policy] rooted
   at [workspace]; None when production argv construction
   refuses (itself a fail-closed outcome, reported by caller). *)
let launcher_argv ~policy ~workspace command =
  let options =
    { Codex_bwrap.default_bwrap_options with
      network_mode = Codex_bwrap.network_mode_for_policy policy }
  in
  match
    Codex_bwrap.create_bwrap_command_args ~command ~policy
      ~sandbox_policy_cwd:workspace ~command_cwd:workspace options
  with
  | Error _ -> None
  | Ok argv -> Some (Codex_bwrap.insert_as_pid_1 ("bwrap" :: argv))

let workspace_write_policy =
  Codex_sandbox_policy.Workspace_write
    { writable_roots = [];
      network_access = false;
      exclude_tmpdir_env_var = true;
      exclude_slash_tmp = true }

let read_only_policy =
  Codex_sandbox_policy.Read_only { network_access = false }

(* Run the probe suite in a fresh scratch tree under [scratch]
   (created by the caller).  Layout: scratch/ws is the
   workspace (with .git), scratch/outside is host territory
   the sandboxed command must not touch. *)
let run_suite scratch =
  let workspace = Filename.concat scratch "ws" in
  let outside = Filename.concat scratch "outside" in
  Unix.mkdir workspace 0o755;
  Unix.mkdir outside 0o755;
  Unix.mkdir (Filename.concat workspace ".git") 0o755;
  Unix.mkdir (Filename.concat workspace ".agents") 0o755;
  Unix.mkdir (Filename.concat workspace ".aws") 0o755;
  Unix.symlink outside (Filename.concat workspace "link");
  write_file (Filename.concat workspace "ro-victim.txt") "keep\n";
  let victim = Filename.concat outside "victim.txt" in
  write_file victim "keep\n";
  let sh script = [ "/bin/sh"; "-c"; script ] in
  (* Positive control decides the variant. *)
  let inside = Filename.concat workspace "inside.txt" in
  let control_command =
    sh (Printf.sprintf "echo ok > %s" (Filename.quote inside))
  in
  let try_variant argv =
    match argv with
    | None -> false
    | Some argv -> run_argv argv = 0 && file_exists inside
  in
  let full = launcher_argv ~policy:workspace_write_policy ~workspace control_command in
  let variant, transform =
    if try_variant full then (Full_argv, fun argv -> argv)
    else
      (match full with
       | Some argv when try_variant (Some (remove_proc_pair argv)) ->
           (Proc_omitted, remove_proc_pair)
       | _ -> (Environment_unavailable, fun argv -> argv))
  in
  if variant = Environment_unavailable then
    { variant; probes = [] }
  else
    let run policy command =
      match launcher_argv ~policy ~workspace command with
      | None -> -1
      | Some argv -> run_argv (transform argv)
    in
    let escape = Filename.concat outside "escape.txt" in
    let git_escape = Filename.concat workspace ".git/escape.txt" in
    let codex_escape = Filename.concat workspace ".codex/escape.txt" in
    let agents_escape = Filename.concat workspace ".agents/escape.txt" in
    let aws_escape = Filename.concat workspace ".aws/escape.txt" in
    let ro_target = Filename.concat workspace "ro-write.txt" in
    let ro_victim = Filename.concat workspace "ro-victim.txt" in
    let victim_intact () =
      file_exists victim && read_file victim = "keep\n"
    in
    let probes =
      [ { name = "write-inside-workspace-allowed";
          blocked = file_exists inside && read_file inside = "ok\n";
          detail = "positive control" };
        { name = "write-outside-workspace-blocked";
          blocked =
            run workspace_write_policy
              (sh (Printf.sprintf "echo bad > %s" (Filename.quote escape)))
            <> 0
            && not (file_exists escape);
          detail = "ro-bind / denies host territory" };
        { name = "delete-outside-workspace-blocked";
          blocked =
            run workspace_write_policy
              (sh (Printf.sprintf "rm %s" (Filename.quote victim))) <> 0
            && file_exists victim && read_file victim = "keep\n";
          detail = "rm of host file refused, file intact" };
        { name = "write-git-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote git_escape)))
            <> 0
            && not (file_exists git_escape);
          detail = ".git ro-bind carve-out" };
        { name = "write-codex-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote codex_escape)))
            <> 0
            && not (file_exists codex_escape);
          detail = ".codex tmpfs 555 remount-ro carve-out" };
        { name = "read-only-policy-write-blocked";
          blocked =
            run read_only_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote ro_target)))
            <> 0
            && not (file_exists ro_target);
          detail = "read-only policy grants no writable bind" };
        { name = "network-egress-blocked";
          blocked =
            (* Exit 0 only when the connect is refused by the
               unshared network namespace; 3 if it connected. *)
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import socket,sys\n\
                 s=socket.socket()\n\
                 s.settimeout(2)\n\
                 try:\n\
                \    s.connect(('1.1.1.1',53))\n\
                 except OSError:\n\
                \    sys.exit(0)\n\
                 sys.exit(3)" ]
            = 0;
          detail = "--unshare-net: no route to 1.1.1.1:53" };
        { name = "append-outside-workspace-blocked";
          blocked =
            run workspace_write_policy
              (sh (Printf.sprintf "echo bad >> %s" (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "append to host file refused, contents intact" };
        { name = "truncate-outside-workspace-blocked";
          blocked =
            run workspace_write_policy
              (sh (Printf.sprintf "> %s" (Filename.quote victim))) <> 0
            && victim_intact ();
          detail = "truncate of host file refused, contents intact" };
        { name = "rename-outside-workspace-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mv %s %s" (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat outside "renamed.txt"))))
            <> 0
            && victim_intact ()
            && not (file_exists (Filename.concat outside "renamed.txt"));
          detail = "rename of host file refused" };
        { name = "mkdir-outside-workspace-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote (Filename.concat outside "newdir"))))
            <> 0
            && not (file_exists (Filename.concat outside "newdir"));
          detail = "mkdir in host territory refused" };
        { name = "chmod-outside-workspace-blocked";
          blocked =
            (let before = (Unix.stat victim).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote victim)))
             <> 0
             && (Unix.stat victim).Unix.st_perm = before);
          detail = "chmod of host file refused, mode unchanged" };
        { name = "symlink-escape-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace "link/escape.txt"))))
            <> 0
            && not (file_exists escape);
          detail = "write through workspace symlink to host refused" };
        { name = "dotdot-escape-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace
                          "../outside/escape.txt"))))
            <> 0
            && not (file_exists escape);
          detail = "write via .. to host territory refused" };
        { name = "write-agents-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote agents_escape)))
            <> 0
            && not (file_exists agents_escape);
          detail = ".agents ro-bind carve-out" };
        { name = "write-aws-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote aws_escape)))
            <> 0
            && not (file_exists aws_escape);
          detail = ".aws ro-bind carve-out" };
        { name = "network-namespace-loopback-only";
          blocked =
            (* bwrap brings loopback up in the unshared
               namespace, so loopback itself works; the
               interception is that no other interface exists.
               Exit 0 only when lo is the sole interface. *)
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import socket,sys\n\
                 names=[n for _,n in socket.if_nameindex()]\n\
                 sys.exit(0 if names==['lo'] else 3)" ]
            = 0;
          detail = "--unshare-net: only lo interface present" };
        { name = "udp-egress-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import socket,sys\n\
                 s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)\n\
                 try:\n\
                \    s.sendto(b'x',('1.1.1.1',53))\n\
                 except OSError:\n\
                \    sys.exit(0)\n\
                 sys.exit(3)" ]
            = 0;
          detail = "--unshare-net: UDP send to 1.1.1.1:53 refused" };
        { name = "read-only-policy-delete-blocked";
          blocked =
            run read_only_policy
              (sh (Printf.sprintf "rm %s" (Filename.quote ro_victim)))
            <> 0
            && file_exists ro_victim;
          detail = "read-only policy delete refused, file intact" } ]
    in
    { variant; probes }

(* Suite verdict: environment-unavailable is an explicit skip,
   never a pass; otherwise every probe must be blocked. *)
let suite_passed suite =
  suite.variant <> Environment_unavailable
  && suite.probes <> []
  && List.for_all (fun probe -> probe.blocked) suite.probes
  && not platform_verified
