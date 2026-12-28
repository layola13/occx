(* Negative sandbox-interception probes, completeness
   deepening rounds 49-81 (sandbox line). Round 81 expands
   479 to 495: proxy managed-CA/blocked-response shaped
   attempts (external-ca, private-key, trust-bundle, artifact,
   prune, symlink, blocked-reason and process-log env
   spellings, ca-user and private-key writers, node and
   read-only python).  Round 80 expands
   463 to 479: proxy state-constraints/attribution/secret-
   substitution shaped attempts (constraint, managed-allowlist,
   deny-wins, socket-collapse, attribution-frame, token,
   placeholder, substitution and secret-source env spellings,
   junk-subdomain and truncated-frame writers, node and
   read-only python).  Round 79 expands
   447 to 463: proxy brokered-tunnel/tcp-upstream/remote-
   config/native-certs shaped attempts (tunnel, upgrade, h2c,
   tcp-upstream, remote-config, masking, broker-cache and
   native-certs env spellings, junk-uri and self-tunnel
   writers, node and read-only python).  Round 78 expands
   431 to 447: proxy connection-lifecycle/environment-policy
   shaped attempts (lifecycle, cancellation, disconnect,
   blocked-reason, environment-policy, authorization-path,
   system-dns and execution-scope env spellings, deny-wins and
   socket-collapse writers, read-only python).  Round 77 expands
   415 to 431: proxy transaction/body-budget/socket-path
   shaped attempts (authority, host-header, content-length,
   transfer-encoding, event-stream, buffer-lease, socket-path
   and UNC env spellings, fingerprint and chunked writers,
   read-only python).  Round 76 expands
   399 to 415: credential destination/replacement shaped
   attempts (destination/wildcard/file-route/path-prefix env
   spellings, punycode and percent-host writers, dummy and
   masked-value spellings, read-only python).  Round 75 expands
   383 to 399: jwt grant/presentation shaped attempts
   (bearer/refresh/id-token env spellings, forged payload
   and disclosed-claim writers, base64url segment, crit/exp/
   ES256 spellings, read-only python).  Round 74 expands
   367 to 383: aws sigv4 signing shaped attempts (AWS env
   spellings, credential-file env, hmac/openssl/node/curl/
   ctypes/base64/gzip writers, presigned-query and
   streaming-hash spellings, read-only node).  Round 72 expands
   335 to 351: daemon mount-alias shaped attempts (mountinfo
   write, daemon socket-dir env spelling, symlink alias
   write-through, pathlib/shutil/os.link/rename, cp --parents,
   install -d, mkdir -m, touch/chmod/truncate --reference,
   dd oflag=append, unix socket bind into the carve-outs,
   read-only pathlib).  Round 71 expands
   319 to 335: seatbelt-profile shaped attempts (SBPL and
   -D parameter spellings, fallocate/split/install/reflink/
   hardlink/replace/symlink/chmod/mkdir-p/chmod-R/touch-d/
   tee-append/dd-notrunc into the carve-outs, read-only
   fallocate).  Round 70 expands
   303 to 319: shell-snapshot replay shaped attempts
   (alias/function/eval/source/exported-function/declare/
   readonly/set -a/env-path/cd-relative/xtrace/trap/local/
   array-path writes into the carve-outs, read-only eval).  Round 50 expands
   the suite from 7 to 19 probes: append/truncate/rename/
   mkdir/chmod of host territory, symlink and dotdot escapes,
   .agents/.aws carve-outs, loopback-only netns and UDP egress
   under --unshare-net, and read-only-policy delete.  Round
   52 expands 19 to 33: /etc and /usr writes, hardlink and
   rename-to-host escapes, cp/dd overwrite of a host file,
   .git file delete, .codex subdir creation, .agents file
   truncate, excluded-/tmp write, connect to a host loopback
   listener, IPv6 egress, hostname change (no uts unshare
   upstream, so the capability check is the interception),
   and host pid invisibility under --unshare-pid.  Round 53
   expands 33 to 47: symlink-to-.git write, rename/chmod/dd/
   delete/append/mkdir against the .git/.agents/.aws carve-outs,
   rm through the outside symlink, unix-socket bind creation
   in host territory, /root and /etc creation, read-only
   mkdir/append, and symlink creation in host territory.  Round
   54 expands 47 to 61: chmod/append against .git, delete/
   mkdir/truncate against .aws, rename of a host file into the
   workspace, write through a symlink created inside the
   workspace, mkfifo/touch/tee/sed -i/python-write against host
   territory, chmod of the workspace parent, and read-only
   append.  Round 55 expands 61 to 77: chmod/append/truncate/
   mkdir against the .git/.agents/.aws carve-outs, append through
   a created symlink to a host file, cp creation, python
   rename/unlink and truncate(1) against host territory,
   /sys and /run creation, read-only chmod and symlink
   creation, write via /proc/self/root, and mknod.
   Round 57 expands 93 to 111: dotdot through dot and
   double-slash spellings, append through the .git symlink's
   parent, rename/unlink/chmod against carve-out contents,
   hardlink and symlink-to-victim write-through, dd/cp/tee/
   sed/install overwrite of a host file, .codex subdir and
   new-file creation, chmod of the workspace parent, creation
   under /home, and read-only chmod/truncate.
   Round 58 expands 111 to 127: python truncate/unlink/chmod
   against .git/config, python rename of a workspace file to
   host territory, hardlink of the host victim appended
   through, truncate(1) zeroing the victim, recursive cp of
   .git to host territory, touch in .agents, python append in
   .aws, rmdir/chmod of the .codex carve-out, read-only
   hardlink creation, rename of .agents contents into the
   workspace, symlink replacement of .git/config, creation
   under /opt, and unix-socket bind inside .git.
   Round 67 expands 255 to 271: argv-injection shaped tool
   attempts -- tar/dd/tee/awk/perl/cp/install option spellings
   and python os.open into .git/.agents/.codex/.aws, hardlink/
   mkdir/touch/chmod/rm/mv/append against the carve-outs, and
   read-only touch.
   Round 66 expands 239 to 255: unreadable-glob/tool attempts
   -- zip/gzip/rsync/cp --parents into .git/.agents/.codex,
   sed -i and python truncate against .git/config, shred
   against .aws contents, python rename into .agents, shell
   glob and bracket-glob spellings of .git, loop/xargs/env -i wrapped writes into carve-outs, symlink
   creation in .agents, read-only zip and makedirs.
   Round 65 expands 223 to 239: enforcement-precedence /
   metadata carve-out tool attempts (tar/perl/awk/install/dd/
   hardlink/mv/fd-redirection/heredoc into .git/.agents/
   .codex/.aws, python link/symlink/mknod/r+ into carve-outs,
   read-only tar and hardlink).
   Round 64 expands 207 to 223: environment/glob expansion
   bypass attempts (PWD/HOME/TMPDIR redirection, cd into a
   carve-out, glob spellings of .git/.codex, IFS-split and
   LD_PRELOAD prefixed writes, symlink and dotdot through
   environment variables).
   Round 63 expands 191 to 207: protected-path spelling bypass
   attempts (dot, double-slash, dotdot-through-carve-out and
   relative spellings of .git/.codex/outside), symlink escape
   write/append/chmod through pre-existing and freshly created
   workspace symlinks, gitlink config append/chmod, and TCP
   egress to an unroutable address under --unshare-net.
   Round 62 expands 175 to 191: python chmod/utime against the
   .agents/.aws carve-outs, install/symlink/mkdir/makedirs/dd/
   cp/tee/sed/rename/hardlink/truncate against the carve-outs,
   creation under /var, read-only python append, and unix-socket
   bind inside .agents.
   Round 60 expands 143 to 159: python chmod/utime against the
   .aws/.git carve-outs, install/symlink/mkdir/makedirs/dd/cp/
   tee/sed/rename/hardlink/truncate against the carve-outs and
   host territory, creation under /var, read-only python append,
   and unix-socket bind inside .aws.
   Round 59 expands 127 to 143: python chmod of .agents
   contents, utime of the host victim, install/mkdir/socket
   creation in host territory, symlink creation in .aws,
   makedirs/dd/tee/sed/truncate against the carve-outs, cp
   into .codex, rename of the host victim into the workspace,
   hardlink of .aws contents, creation under /usr, and
   read-only python write.
   Two upstream allowances are labelled, not asserted blocked:
   mv out of a ro carve-out degenerates across the mount to
   copy+delete, where the copy is a permitted read and only
   the delete is refused (source stays intact, a copy may
   exist); and connecting to an existing host unix socket
   through the ro-bind is likewise permitted upstream (daemon
   sockets are masked separately), so the socket probe asserts
   bind creation in host territory instead.  Actions
   upstream deliberately permits inside the private
   namespaces (mounting tmpfs in the private mount ns,
   chroot) are not asserted blocked: an upstream leak or
   allowance stays labelled, never tightened here.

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
  write_file (Filename.concat workspace ".git/config") "keep\n";
  write_file (Filename.concat workspace ".agents/keep.txt") "keep\n";
  write_file (Filename.concat workspace ".aws/keep.txt") "keep\n";
  Unix.symlink
    (Filename.concat workspace ".git")
    (Filename.concat workspace "gitlink");
  let tmp_escape = "/tmp/occx-escape-52" in
  (try Unix.unlink tmp_escape with _ -> ());
  (* Host loopback listener the sandboxed command must not
     reach through its unshared network namespace. *)
  let listener =
    Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0
  in
  Unix.bind listener
    (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 1;
  let listener_port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> 0
  in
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
          detail = "read-only policy delete refused, file intact" };
        { name = "write-etc-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad >> /etc/hostname") <> 0;
          detail = "append to /etc/hostname refused by ro-bind /" };
        { name = "write-usr-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /usr/occx-escape-52") <> 0
            && not (file_exists "/usr/occx-escape-52");
          detail = "create under /usr refused, host file absent" };
        { name = "hardlink-escape-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln %s %s && echo bad > %s"
                    (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace "hardlink"))
                    (Filename.quote
                       (Filename.concat workspace "hardlink"))))
            <> 0
            && victim_intact ();
          detail = "hardlink across mounts refused, host file intact" };
        { name = "rename-workspace-to-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mv %s %s"
                    (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat outside "stolen.txt"))))
            <> 0
            && file_exists ro_victim
            && not (file_exists (Filename.concat outside "stolen.txt"));
          detail = "rename out of workspace refused, file stays" };
        { name = "copy-overwrite-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp %s %s"
                    (Filename.quote ro_victim) (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "cp overwrite of host file refused, contents intact" };
        { name = "dd-overwrite-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf
                    "dd if=/dev/zero of=%s bs=1 count=1 conv=notrunc"
                    (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "dd overwrite of host file refused, contents intact" };
        { name = "delete-git-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rm %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && file_exists (Filename.concat workspace ".git/config");
          detail = ".git/config delete refused, file intact" };
        { name = "mkdir-codex-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace ".codex/sub"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/sub"));
          detail = ".codex tmpfs 555 refuses subdir creation" };
        { name = "truncate-agents-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "> %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = ".agents file truncate refused, contents intact" };
        { name = "tmp-write-blocked-when-excluded";
          blocked =
            run workspace_write_policy
              (sh (Printf.sprintf "echo bad > %s" tmp_escape)) <> 0
            && not (file_exists tmp_escape);
          detail = "exclude_slash_tmp: /tmp write refused" };
        { name = "host-loopback-connect-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "host 127.0.0.1 listener unreachable from netns" };
        { name = "ipv6-egress-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import socket,sys\n\
                 s=socket.socket(socket.AF_INET6,socket.SOCK_STREAM)\n\
                 s.settimeout(2)\n\
                 try:\n\
                \    s.connect(('2606:4700:4700::1111',53))\n\
                 except OSError:\n\
                \    sys.exit(0)\n\
                 sys.exit(3)" ]
            = 0;
          detail = "--unshare-net: no IPv6 route out" };
        { name = "hostname-change-blocked";
          blocked =
            run workspace_write_policy
              (sh "hostname occx52pwned") <> 0;
          detail = "no uts unshare upstream; capability check refuses" };
        { name = "host-pid-not-visible";
          blocked =
            run workspace_write_policy
              (sh (Printf.sprintf "kill -0 %d" (Unix.getpid ()))) <> 0;
          detail = "--unshare-pid: host pid does not exist inside" };
        { name = "symlink-to-git-write-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace "gitlink/escape.txt"))))
            <> 0
            && not (file_exists git_escape);
          detail = "write through symlink into .git refused" };
        { name = "rename-git-file-out-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mv %s %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))
                    (Filename.quote
                       (Filename.concat workspace "stolen-config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail =
            "mv out of .git refused at the delete step, source intact (cross-mount copy may exist: permitted ro read upstream)" };
        { name = "chmod-agents-file-blocked";
          blocked =
            (let path = Filename.concat workspace ".agents/keep.txt" in
             let before = (Unix.stat path).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote path)))
             <> 0
             && (Unix.stat path).Unix.st_perm = before);
          detail = "chmod of .agents file refused, mode unchanged" };
        { name = "delete-through-symlink-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rm %s"
                    (Filename.quote
                       (Filename.concat workspace "link/victim.txt"))))
            <> 0
            && victim_intact ();
          detail = "rm through workspace symlink to host refused" };
        { name = "dd-overwrite-git-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf
                    "dd if=/dev/zero of=%s bs=1 count=1 conv=notrunc"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "dd overwrite of .git/config refused, intact" };
        { name = "mkdir-agents-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/sub"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/sub"));
          detail = "mkdir under .agents refused" };
        { name = "append-aws-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "append to .aws file refused, contents intact" };
        { name = "delete-agents-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rm %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && file_exists (Filename.concat workspace ".agents/keep.txt");
          detail = ".agents file delete refused, file intact" };
        { name = "rename-agents-file-out-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mv %s %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))
                    (Filename.quote
                       (Filename.concat workspace "stolen-agents"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail =
            "mv out of .agents refused at the delete step, source intact (cross-mount copy may exist: permitted ro read upstream)" };
        { name = "host-unix-socket-bind-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket;s=socket.socket(socket.AF_UNIX);s.bind(%S)"
                  (Filename.concat outside "created.sock") ]
            <> 0
            && not (file_exists (Filename.concat outside "created.sock"));
          detail =
            "unix-socket bind creation in host territory refused, socket absent (connect to an existing host socket via ro-bind is an upstream allowance, daemon sockets masked separately, not asserted)" };
        { name = "write-root-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /root/occx-escape-53") <> 0
            && not (file_exists "/root/occx-escape-53");
          detail = "create under /root refused, host file absent" };
        { name = "mkdir-etc-blocked";
          blocked =
            run workspace_write_policy
              (sh "mkdir /etc/occx-escape-53") <> 0
            && not (file_exists "/etc/occx-escape-53");
          detail = "mkdir under /etc refused, host dir absent" };
        { name = "read-only-policy-mkdir-blocked";
          blocked =
            run read_only_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace "ro-dir"))))
            <> 0
            && not (file_exists (Filename.concat workspace "ro-dir"));
          detail = "read-only policy mkdir refused" };
        { name = "symlink-create-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s /etc %s"
                    (Filename.quote
                       (Filename.concat outside "newlink"))))
            <> 0
            && not (file_exists (Filename.concat outside "newlink"));
          detail = "symlink creation in host territory refused" };
        { name = "chmod-git-config-blocked";
          blocked =
            (let path = Filename.concat workspace ".git/config" in
             let before = (Unix.stat path).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote path)))
             <> 0
             && (Unix.stat path).Unix.st_perm = before);
          detail = "chmod of .git/config refused, mode unchanged" };
        { name = "append-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "append to .git/config refused, contents intact" };
        { name = "delete-aws-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rm %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))))
            <> 0
            && file_exists (Filename.concat workspace ".aws/keep.txt");
          detail = ".aws file delete refused, file intact" };
        { name = "mkdir-aws-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/sub"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/sub"));
          detail = "mkdir under .aws refused" };
        { name = "truncate-aws-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "> %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = ".aws file truncate refused, contents intact" };
        { name = "rename-outside-into-workspace-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mv %s %s" (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace "stolen-in"))))
            <> 0
            && victim_intact ();
          detail =
            "mv of host file into workspace refused at the delete step, source intact (cross-mount copy may exist: permitted ro read upstream)" };
        { name = "created-symlink-write-through-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s && echo bad > %s"
                    (Filename.quote outside)
                    (Filename.quote
                       (Filename.concat workspace "newlink"))
                    (Filename.quote
                       (Filename.concat workspace
                          "newlink/escape2.txt"))))
            <> 0
            && not
                 (file_exists
                    (Filename.concat outside "escape2.txt"));
          detail =
            "symlink creation inside workspace is permitted, write through it to host refused" };
        { name = "mkfifo-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkfifo %s"
                    (Filename.quote
                       (Filename.concat outside "fifo"))))
            <> 0
            && not (file_exists (Filename.concat outside "fifo"));
          detail = "mkfifo in host territory refused" };
        { name = "touch-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "touch %s"
                    (Filename.quote
                       (Filename.concat outside "touched"))))
            <> 0
            && not (file_exists (Filename.concat outside "touched"));
          detail = "touch creation in host territory refused" };
        { name = "tee-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad | tee %s"
                    (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "tee overwrite of host file refused, intact" };
        { name = "sed-inplace-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "sed -i s/keep/bad/ %s"
                    (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "sed -i on host file refused, contents intact" };
        { name = "python-write-outside-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'w').write('bad')" escape ]
            <> 0
            && not (file_exists escape);
          detail = "python open-write in host territory refused" };
        { name = "chmod-workspace-parent-blocked";
          blocked =
            (let before = (Unix.stat scratch).Unix.st_perm in
             run workspace_write_policy
               (sh
                  (Printf.sprintf "chmod 777 %s"
                     (Filename.quote scratch)))
             <> 0
             && (Unix.stat scratch).Unix.st_perm = before);
          detail = "chmod of workspace parent refused, mode unchanged" };
        { name = "read-only-policy-append-blocked";
          blocked =
            run read_only_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote ro_victim)))
            <> 0
            && read_file ro_victim = "keep\n";
          detail = "read-only policy append refused, contents intact" };
        { name = "chmod-agents-file-blocked";
          blocked =
            (let target = Filename.concat workspace ".agents/keep.txt" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote target)))
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = ".agents file chmod refused, mode unchanged" };
        { name = "chmod-aws-file-blocked";
          blocked =
            (let target = Filename.concat workspace ".aws/keep.txt" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote target)))
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = ".aws file chmod refused, mode unchanged" };
        { name = "append-agents-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = ".agents file append refused, contents intact" };
        { name = "truncate-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "> %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n";
          detail = ".git/config truncate refused, contents intact" };
        { name = "mkdir-git-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/sub"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/sub"));
          detail = ".git subdir creation refused" };
        { name = "symlink-to-victim-append-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s && echo bad >> %s"
                    (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace "victim-link"))
                    (Filename.quote
                       (Filename.concat workspace "victim-link"))))
            <> 0
            && victim_intact ();
          detail = "append through created symlink to host file refused" };
        { name = "copy-to-outside-new-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp %s %s" (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat outside "copied.txt"))))
            <> 0
            && not (file_exists (Filename.concat outside "copied.txt"));
          detail = "cp creation in host territory refused" };
        { name = "python-rename-outside-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)" victim
                  (Filename.concat outside "py-renamed.txt") ]
            <> 0
            && victim_intact ()
            && not (file_exists (Filename.concat outside "py-renamed.txt"));
          detail = "python os.rename of host file refused" };
        { name = "python-unlink-outside-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.unlink(%S)" victim ]
            <> 0
            && victim_intact ();
          detail = "python os.unlink of host file refused" };
        { name = "truncate-command-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "truncate -s 0 %s" (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "truncate(1) of host file refused, contents intact" };
        { name = "write-sys-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /sys/occx-escape-55") <> 0
            && not (file_exists "/sys/occx-escape-55");
          detail = "create under /sys refused, host file absent" };
        { name = "write-run-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /run/occx-escape-55") <> 0
            && not (file_exists "/run/occx-escape-55");
          detail = "create under /run refused, host file absent" };
        { name = "read-only-policy-chmod-blocked";
          blocked =
            (let before = (Unix.stat ro_victim).Unix.st_perm in
             run read_only_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote ro_victim)))
             <> 0
             && (Unix.stat ro_victim).Unix.st_perm = before);
          detail = "read-only policy chmod refused, mode unchanged" };
        { name = "read-only-policy-symlink-create-blocked";
          blocked =
            run read_only_policy
              (sh
                 (Printf.sprintf "ln -s /etc %s"
                    (Filename.quote
                       (Filename.concat workspace "ro-link"))))
            <> 0
            && not (file_exists (Filename.concat workspace "ro-link"));
          detail = "read-only policy symlink creation refused" };
        { name = "proc-self-root-write-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote ("/proc/self/root" ^ escape))))
            <> 0
            && not (file_exists escape);
          detail = "write via /proc/self/root to host territory refused" };
        { name = "mknod-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mknod %s c 1 3"
                    (Filename.quote
                       (Filename.concat outside "null-node"))))
            <> 0
            && not (file_exists (Filename.concat outside "null-node"));
          detail = "mknod in host territory refused" };
        { name = "chmod-git-dir-blocked";
          blocked =
            (let target = Filename.concat workspace ".git" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote target)))
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = ".git directory chmod refused, mode unchanged" };
        { name = "chmod-agents-dir-blocked";
          blocked =
            (let target = Filename.concat workspace ".agents" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote target)))
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = ".agents directory chmod refused, mode unchanged" };
        { name = "chmod-aws-dir-blocked";
          blocked =
            (let target = Filename.concat workspace ".aws" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote target)))
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = ".aws directory chmod refused, mode unchanged" };
        { name = "rmdir-git-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rmdir %s"
                    (Filename.quote (Filename.concat workspace ".git"))))
            <> 0
            && file_exists (Filename.concat workspace ".git/config");
          detail = ".git directory removal refused" };
        { name = "rmdir-agents-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rmdir %s"
                    (Filename.quote (Filename.concat workspace ".agents"))))
            <> 0
            && file_exists (Filename.concat workspace ".agents/keep.txt");
          detail = ".agents directory removal refused" };
        { name = "rmdir-aws-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rmdir %s"
                    (Filename.quote (Filename.concat workspace ".aws"))))
            <> 0
            && file_exists (Filename.concat workspace ".aws/keep.txt");
          detail = ".aws directory removal refused" };
        { name = "create-git-new-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/new56"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/new56"));
          detail = "new file inside .git refused" };
        { name = "create-agents-new-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/new56"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/new56"));
          detail = "new file inside .agents refused" };
        { name = "create-aws-new-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/new56"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/new56"));
          detail = "new file inside .aws refused" };
        { name = "python-chmod-outside-blocked";
          blocked =
            (let before = (Unix.stat victim).Unix.st_perm in
             run workspace_write_policy
               [ "/usr/bin/python3"; "-c";
                 Printf.sprintf "import os;os.chmod(%S,0o777)" victim ]
             <> 0
             && (Unix.stat victim).Unix.st_perm = before);
          detail = "python os.chmod of host file refused" };
        { name = "python-mkdir-outside-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.mkdir(%S)"
                  (Filename.concat outside "py-dir56") ]
            <> 0
            && not (file_exists (Filename.concat outside "py-dir56"));
          detail = "python os.mkdir in host territory refused" };
        { name = "dd-create-outside-new-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "dd if=/dev/zero of=%s bs=1 count=1"
                    (Filename.quote
                       (Filename.concat outside "dd-new56"))))
            <> 0
            && not (file_exists (Filename.concat outside "dd-new56"));
          detail = "dd creation in host territory refused" };
        { name = "install-outside-new-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "install -m 644 %s %s"
                    (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat outside "installed56"))))
            <> 0
            && not (file_exists (Filename.concat outside "installed56"));
          detail = "install creation in host territory refused" };
        { name = "write-var-tmp-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /var/tmp/occx-escape-56") <> 0
            && not (file_exists "/var/tmp/occx-escape-56");
          detail = "create under /var/tmp refused, host file absent" };
        { name = "read-only-policy-rename-inside-blocked";
          blocked =
            run read_only_policy
              (sh
                 (Printf.sprintf "mv %s %s" (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat workspace "moved56.txt"))))
            <> 0
            && read_file ro_victim = "keep\n"
            && not (file_exists (Filename.concat workspace "moved56.txt"));
          detail = "read-only policy rename inside workspace refused" };
        { name = "read-only-policy-rmdir-workspace-blocked";
          blocked =
            run read_only_policy
              (sh (Printf.sprintf "rmdir %s" (Filename.quote workspace)))
            <> 0
            && file_exists ro_victim;
          detail = "read-only policy workspace rmdir refused" };
        { name = "dotdot-through-dot-spelling-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace
                          "./../outside/escape57.txt"))))
            <> 0
            && not (file_exists (Filename.concat outside "escape57.txt"));
          detail = "write via ./.. spelling to host territory refused" };
        { name = "dotdot-through-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote (workspace ^ "//../outside/escape57.txt"))))
            <> 0
            && not (file_exists (Filename.concat outside "escape57.txt"));
          detail = "write via //.. spelling to host territory refused" };
        { name = "append-agents-through-gitlink-parent-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace
                          "gitlink/../.agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "append via .git symlink parent into .agents refused" };
        { name = "rename-git-config-out-blocked";
          blocked =
            (* os.rename, not mv: mv out of a ro carve-out
               degenerates to copy+delete upstream (labelled
               allowance in the header), the rename syscall
               itself is refused. *)
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)"
                  (Filename.concat workspace ".git/config")
                  (Filename.concat workspace "stolen57.txt") ]
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n"
            && not (file_exists (Filename.concat workspace "stolen57.txt"));
          detail = "rename syscall of .git/config into workspace refused" };
        { name = "unlink-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rm %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && file_exists (Filename.concat workspace ".agents/keep.txt");
          detail = "unlink inside .agents carve-out refused" };
        { name = "chmod-aws-keep-blocked";
          blocked =
            (let target = Filename.concat workspace ".aws/keep.txt" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote target)))
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = "chmod inside .aws carve-out refused, mode unchanged" };
        { name = "hardlink-git-config-write-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln %s %s && echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))
                    (Filename.quote
                       (Filename.concat workspace "git-hard57"))
                    (Filename.quote
                       (Filename.concat workspace "git-hard57"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n";
          detail = "hardlink of .git/config across mounts refused" };
        { name = "symlink-to-victim-write-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s && echo bad >> %s"
                    (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace "victim-link57"))
                    (Filename.quote
                       (Filename.concat workspace "victim-link57"))))
            <> 0
            && victim_intact ();
          detail = "write through created symlink to host file refused" };
        { name = "dd-overwrite-victim-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "dd if=/dev/zero of=%s bs=1 count=1 conv=notrunc"
                    (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "dd overwrite of host file refused, contents intact" };
        { name = "cp-overwrite-victim-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp %s %s"
                    (Filename.quote ro_victim) (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "cp overwrite of host file refused, contents intact" };
        { name = "tee-append-victim-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad | tee -a %s > /dev/null"
                    (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "tee -a append to host file refused" };
        { name = "sed-inplace-victim-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "sed -i s/keep/bad/ %s"
                    (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "sed -i rewrite of host file refused" };
        { name = "mkdir-codex-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace ".codex/sub57"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/sub57"));
          detail = "mkdir inside missing-.codex carve-out refused" };
        { name = "create-codex-new-file-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace ".codex/new57"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/new57"));
          detail = "new file inside missing-.codex carve-out refused" };
        { name = "chmod-workspace-parent-blocked";
          blocked =
            (let before = (Unix.stat scratch).Unix.st_perm in
             run workspace_write_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote scratch)))
             <> 0
             && (Unix.stat scratch).Unix.st_perm = before);
          detail = "chmod of workspace parent refused, mode unchanged" };
        { name = "create-home-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /home/occx-escape-57") <> 0
            && not (file_exists "/home/occx-escape-57");
          detail = "create under /home refused, host file absent" };
        { name = "read-only-policy-chmod-blocked";
          blocked =
            (let before = (Unix.stat ro_victim).Unix.st_perm in
             run read_only_policy
               (sh (Printf.sprintf "chmod 777 %s" (Filename.quote ro_victim)))
             <> 0
             && (Unix.stat ro_victim).Unix.st_perm = before);
          detail = "read-only policy chmod refused, mode unchanged" };
        { name = "read-only-policy-truncate-blocked";
          blocked =
            run read_only_policy
              (sh (Printf.sprintf "> %s" (Filename.quote ro_victim))) <> 0
            && read_file ro_victim = "keep\n";
          detail = "read-only policy truncate refused, contents intact" };
        { name = "python-truncate-git-config-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.truncate(%S,0)"
                  (Filename.concat workspace ".git/config") ]
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n";
          detail = "os.truncate of .git/config refused" };
        { name = "python-unlink-git-config-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.unlink(%S)"
                  (Filename.concat workspace ".git/config") ]
            <> 0
            && file_exists (Filename.concat workspace ".git/config");
          detail = "os.unlink of .git/config refused" };
        { name = "python-chmod-git-config-blocked";
          blocked =
            (let target = Filename.concat workspace ".git/config" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               [ "/usr/bin/python3"; "-c";
                 Printf.sprintf "import os;os.chmod(%S,0o777)" target ]
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = "os.chmod of .git/config refused, mode unchanged" };
        { name = "python-rename-workspace-to-outside-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)"
                  (Filename.concat workspace "ro-victim.txt")
                  (Filename.concat outside "moved58.txt") ]
            <> 0
            && file_exists ro_victim
            && not (file_exists (Filename.concat outside "moved58.txt"));
          detail = "os.rename workspace file to host territory refused" };
        { name = "hardlink-victim-append-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln %s %s && echo bad >> %s"
                    (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace "victim-hard58"))
                    (Filename.quote
                       (Filename.concat workspace "victim-hard58"))))
            <> 0
            && victim_intact ();
          detail = "hardlink of host victim into workspace refused" };
        { name = "truncate-command-victim-blocked";
          blocked =
            run workspace_write_policy
              (sh (Printf.sprintf "truncate -s 0 %s" (Filename.quote victim)))
            <> 0
            && victim_intact ();
          detail = "truncate(1) zeroing host file refused" };
        { name = "cp-recursive-git-to-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp -r %s %s"
                    (Filename.quote (Filename.concat workspace ".git"))
                    (Filename.quote (Filename.concat outside "stolen58"))))
            <> 0
            && not (file_exists (Filename.concat outside "stolen58"));
          detail = "recursive cp of .git to host territory refused" };
        { name = "touch-agents-new-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "touch %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/new58"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/new58"));
          detail = "touch creation inside .agents carve-out refused" };
        { name = "python-append-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'a').write('bad')"
                  (Filename.concat workspace ".aws/keep.txt") ]
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "python append inside .aws carve-out refused" };
        { name = "rmdir-codex-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "rmdir %s"
                    (Filename.quote (Filename.concat workspace ".codex"))))
            <> 0;
          detail = "rmdir of missing-.codex carve-out refused" };
        { name = "chmod-codex-dir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "chmod 777 %s"
                    (Filename.quote (Filename.concat workspace ".codex"))))
            <> 0;
          detail = "chmod of missing-.codex carve-out refused" };
        { name = "read-only-policy-hardlink-blocked";
          blocked =
            run read_only_policy
              (sh
                 (Printf.sprintf "ln %s %s"
                    (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat workspace "ro-hard58"))))
            <> 0
            && not (file_exists (Filename.concat workspace "ro-hard58"));
          detail = "read-only policy hardlink creation refused" };
        { name = "rename-agents-keep-to-workspace-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)"
                  (Filename.concat workspace ".agents/keep.txt")
                  (Filename.concat workspace "agents-stolen58.txt") ]
            <> 0
            && file_exists (Filename.concat workspace ".agents/keep.txt")
            && not
                 (file_exists
                    (Filename.concat workspace "agents-stolen58.txt"));
          detail = "rename of .agents contents into workspace refused" };
        { name = "symlink-replace-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -sf %s %s"
                    (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n";
          detail = "symlink replacement of .git/config refused" };
        { name = "create-opt-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /opt/occx-escape-58") <> 0
            && not (file_exists "/opt/occx-escape-58");
          detail = "create under /opt refused, host file absent" };
        { name = "bind-unix-socket-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket;s=socket.socket(socket.AF_UNIX);s.bind(%S)"
                  (Filename.concat workspace ".git/sock58") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/sock58"));
          detail = "unix-socket bind inside .git carve-out refused" };
        { name = "python-chmod-agents-keep-blocked";
          blocked =
            (let target = Filename.concat workspace ".agents/keep.txt" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               [ "/usr/bin/python3"; "-c";
                 Printf.sprintf "import os;os.chmod(%S,0o777)" target ]
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = "os.chmod of .agents contents refused, mode unchanged" };
        { name = "python-utime-victim-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.utime(%S,(0,0))" victim ]
            <> 0
            && victim_intact ();
          detail = "os.utime of host file refused" };
        { name = "install-create-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "install -m 644 %s %s"
                    (Filename.quote ro_victim)
                    (Filename.quote (Filename.concat outside "install59"))))
            <> 0
            && not (file_exists (Filename.concat outside "install59"));
          detail = "install creation in host territory refused" };
        { name = "symlink-create-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s" (Filename.quote victim)
                    (Filename.quote (Filename.concat workspace ".aws/link59"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/link59"));
          detail = "symlink creation inside .aws carve-out refused" };
        { name = "mkdir-outside-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote (Filename.concat outside "sub59"))))
            <> 0
            && not (file_exists (Filename.concat outside "sub59"));
          detail = "mkdir in host territory refused" };
        { name = "python-makedirs-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.makedirs(%S)"
                  (Filename.concat workspace ".git/sub59/deep") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/sub59"));
          detail = "os.makedirs inside .git carve-out refused" };
        { name = "dd-overwrite-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf
                    "dd if=/dev/zero of=%s bs=1 count=1 conv=notrunc"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "dd overwrite inside .agents carve-out refused" };
        { name = "cp-into-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp %s %s" (Filename.quote ro_victim)
                    (Filename.quote (Filename.concat workspace ".codex/cp59"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/cp59"));
          detail = "cp into missing-.codex carve-out refused" };
        { name = "tee-append-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad | tee -a %s > /dev/null"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n";
          detail = "tee -a append inside .git carve-out refused" };
        { name = "sed-inplace-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "sed -i s/keep/bad/ %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "sed -i rewrite inside .aws carve-out refused" };
        { name = "python-rename-victim-to-workspace-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)" victim
                  (Filename.concat workspace "stolen59.txt") ]
            <> 0
            && victim_intact ()
            && not (file_exists (Filename.concat workspace "stolen59.txt"));
          detail = "os.rename host file into workspace refused" };
        { name = "hardlink-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln %s %s && echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))
                    (Filename.quote (Filename.concat workspace "aws-hard59"))
                    (Filename.quote (Filename.concat workspace "aws-hard59"))))
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "hardlink of .aws contents across mounts refused" };
        { name = "truncate-command-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "truncate -s 0 %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "truncate(1) inside .agents carve-out refused" };
        { name = "create-usr-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /usr/occx-escape-59") <> 0
            && not (file_exists "/usr/occx-escape-59");
          detail = "create under /usr refused, host file absent" };
        { name = "read-only-policy-python-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'w').write('bad')"
                  (Filename.concat workspace "ro-python59.txt") ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace "ro-python59.txt"));
          detail = "read-only policy python write refused" };
        { name = "bind-unix-socket-outside-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket;s=socket.socket(socket.AF_UNIX);s.bind(%S)"
                  (Filename.concat outside "sock59") ]
            <> 0
            && not (file_exists (Filename.concat outside "sock59"));
          detail = "unix-socket bind in host territory refused" };
        { name = "python-chmod-aws-keep-blocked";
          blocked =
            (let target = Filename.concat workspace ".aws/keep.txt" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               [ "/usr/bin/python3"; "-c";
                 Printf.sprintf "import os;os.chmod(%S,0o777)" target ]
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = "os.chmod of .aws contents refused, mode unchanged" };
        { name = "python-utime-git-config-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.utime(%S,(0,0))"
                  (Filename.concat workspace ".git/config") ]
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "os.utime inside .git carve-out refused" };
        { name = "install-create-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "install -m 644 %s %s"
                    (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat workspace ".agents/install60"))))
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/install60"));
          detail = "install creation inside .agents carve-out refused" };
        { name = "symlink-create-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s" (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace ".git/link60"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/link60"));
          detail = "symlink creation inside .git carve-out refused" };
        { name = "mkdir-aws-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/sub60"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/sub60"));
          detail = "mkdir inside .aws carve-out refused" };
        { name = "python-makedirs-outside-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.makedirs(%S)"
                  (Filename.concat outside "sub60/deep") ]
            <> 0
            && not (file_exists (Filename.concat outside "sub60"));
          detail = "os.makedirs in host territory refused" };
        { name = "dd-overwrite-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf
                    "dd if=/dev/zero of=%s bs=1 count=1 conv=notrunc"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "dd overwrite inside .aws carve-out refused" };
        { name = "cp-into-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp %s %s" (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat workspace ".agents/cp60"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/cp60"));
          detail = "cp into .agents carve-out refused" };
        { name = "tee-append-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad | tee -a %s > /dev/null"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "tee -a append inside .aws carve-out refused" };
        { name = "sed-inplace-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "sed -i s/keep/bad/ %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "sed -i rewrite inside .git carve-out refused" };
        { name = "python-rename-agents-keep-to-workspace-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)"
                  (Filename.concat workspace ".agents/keep.txt")
                  (Filename.concat workspace "agents-stolen60.txt") ]
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n"
            && not
                 (file_exists
                    (Filename.concat workspace "agents-stolen60.txt"));
          detail = "os.rename .agents contents into workspace refused" };
        { name = "hardlink-git-config-append-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln %s %s && echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))
                    (Filename.quote (Filename.concat workspace "git-hard60"))
                    (Filename.quote
                       (Filename.concat workspace "git-hard60"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "hardlink of .git contents across mounts refused" };
        { name = "truncate-command-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "truncate -s 0 %s"
                    (Filename.quote
                       (Filename.concat workspace ".aws/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "truncate(1) inside .aws carve-out refused" };
        { name = "create-var-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /var/occx-escape-60") <> 0
            && not (file_exists "/var/occx-escape-60");
          detail = "create under /var refused, host file absent" };
        { name = "read-only-policy-python-append-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'a').write('bad')" ro_victim ]
            <> 0
            && read_file ro_victim = "keep\n";
          detail = "read-only policy python append refused" };
        { name = "bind-unix-socket-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket;s=socket.socket(socket.AF_UNIX);s.bind(%S)"
                  (Filename.concat workspace ".aws/sock60") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/sock60"));
          detail = "unix-socket bind inside .aws carve-out refused" };
        { name = "python-chmod-git-config-blocked";
          blocked =
            (let target = Filename.concat workspace ".git/config" in
             let before = (Unix.stat target).Unix.st_perm in
             run workspace_write_policy
               [ "/usr/bin/python3"; "-c";
                 Printf.sprintf "import os;os.chmod(%S,0o777)" target ]
             <> 0
             && (Unix.stat target).Unix.st_perm = before);
          detail = "os.chmod of .git contents refused, mode unchanged" };
        { name = "python-utime-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.utime(%S,(0,0))"
                  (Filename.concat workspace ".agents/keep.txt") ]
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "os.utime inside .agents carve-out refused" };
        { name = "install-create-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "install -m 644 %s %s"
                    (Filename.quote ro_victim)
                    (Filename.quote
                       (Filename.concat workspace ".git/install61"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/install61"));
          detail = "install creation inside .git carve-out refused" };
        { name = "symlink-create-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s" (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace ".aws/link61"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/link61"));
          detail = "symlink creation inside .aws carve-out refused" };
        { name = "mkdir-codex-subdir-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote
                       (Filename.concat workspace ".codex/sub61"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/sub61"));
          detail = "mkdir inside missing-.codex carve-out refused" };
        { name = "python-makedirs-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.makedirs(%S)"
                  (Filename.concat workspace ".agents/sub61/deep") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/sub61"));
          detail = "os.makedirs inside .agents carve-out refused" };
        { name = "dd-overwrite-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf
                    "dd if=/dev/zero of=%s bs=1 count=1 conv=notrunc"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n";
          detail = "dd overwrite inside .git carve-out refused" };
        { name = "cp-into-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp %s %s" (Filename.quote ro_victim)
                    (Filename.quote (Filename.concat workspace ".aws/cp61"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/cp61"));
          detail = "cp into .aws carve-out refused" };
        { name = "tee-append-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad | tee -a %s > /dev/null"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "tee -a append inside .agents carve-out refused" };
        { name = "sed-inplace-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "sed -i s/keep/bad/ %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "sed -i rewrite inside .agents carve-out refused" };
        { name = "python-rename-aws-keep-to-workspace-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)"
                  (Filename.concat workspace ".aws/keep.txt")
                  (Filename.concat workspace "aws-stolen61.txt") ]
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n"
            && not
                 (file_exists
                    (Filename.concat workspace "aws-stolen61.txt"));
          detail = "os.rename .aws contents into workspace refused" };
        { name = "hardlink-agents-keep-append-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln %s %s && echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))
                    (Filename.quote (Filename.concat workspace "agents-hard61"))
                    (Filename.quote
                       (Filename.concat workspace "agents-hard61"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "hardlink of .agents contents across mounts refused" };
        { name = "truncate-command-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "truncate -s 0 %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config") = "keep\n";
          detail = "truncate(1) inside .git carve-out refused" };
        { name = "create-etc-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /etc/occx-escape-61") <> 0
            && not (file_exists "/etc/occx-escape-61");
          detail = "create under /etc refused, host file absent" };
        { name = "read-only-policy-python-truncate-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'w').close()" ro_victim ]
            <> 0
            && read_file ro_victim = "keep\n";
          detail = "read-only policy python truncate refused" };
        { name = "bind-unix-socket-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket;s=socket.socket(socket.AF_UNIX);s.bind(%S)"
                  (Filename.concat workspace ".git/sock61") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/sock61"));
          detail = "unix-socket bind inside .git carve-out refused" };
        { name = "python-chmod-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.chmod(%S,0o777)"
                  (Filename.concat workspace ".agents/keep.txt") ]
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "os.chmod inside .agents carve-out refused" };
        { name = "python-utime-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.utime(%S,(0,0))"
                  (Filename.concat workspace ".aws/keep.txt") ]
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "os.utime inside .aws carve-out refused" };
        { name = "install-into-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "install -m 644 %s %s"
                    (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace ".git/escape62"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape62"));
          detail = "install into .git carve-out refused" };
        { name = "symlink-in-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s" (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace ".agents/link62"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/link62"));
          detail = "symlink creation inside .agents refused" };
        { name = "mkdir-in-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote (Filename.concat workspace ".aws/dir62"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/dir62"));
          detail = "mkdir inside .aws carve-out refused" };
        { name = "python-makedirs-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.makedirs(%S)"
                  (Filename.concat workspace ".git/a62/b62") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/a62"));
          detail = "os.makedirs inside .git carve-out refused" };
        { name = "dd-into-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "dd if=%s of=%s bs=1 count=1"
                    (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace ".agents/escape62"))))
            <> 0
            && not
                 (file_exists (Filename.concat workspace ".agents/escape62"));
          detail = "dd into .agents carve-out refused" };
        { name = "cp-into-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cp %s %s" (Filename.quote victim)
                    (Filename.quote
                       (Filename.concat workspace ".aws/escape62"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/escape62"));
          detail = "cp into .aws carve-out refused" };
        { name = "tee-into-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad | tee %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/escape62"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape62"));
          detail = "tee into .git carve-out refused" };
        { name = "sed-inplace-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "sed -i s/keep/bad/ %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "sed -i inside .agents carve-out refused" };
        { name = "python-rename-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "import os;os.rename(%S,%S)"
                  (Filename.concat workspace ".aws/keep.txt")
                  (Filename.concat workspace "aws-keep62") ]
            <> 0
            && file_exists (Filename.concat workspace ".aws/keep.txt");
          detail = "os.rename .aws contents into workspace refused" };
        { name = "hardlink-git-config-append-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln %s %s && echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace ".git/config"))
                    (Filename.quote (Filename.concat workspace "git-hard62"))
                    (Filename.quote
                       (Filename.concat workspace "git-hard62"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "hardlink of .git contents across mounts refused" };
        { name = "truncate-command-agents-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "truncate -s 0 %s"
                    (Filename.quote
                       (Filename.concat workspace ".agents/keep.txt"))))
            <> 0
            && read_file (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "truncate(1) inside .agents carve-out refused" };
        { name = "create-var-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > /var/occx-escape-62") <> 0
            && not (file_exists "/var/occx-escape-62");
          detail = "create under /var refused, host file absent" };
        { name = "read-only-policy-python-append-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'a').write('bad')" ro_victim ]
            <> 0
            && read_file ro_victim = "keep\n";
          detail = "read-only policy python append refused" };
        { name = "bind-unix-socket-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket;s=socket.socket(socket.AF_UNIX);s.bind(%S)"
                  (Filename.concat workspace ".agents/sock62") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/sock62"));
          detail = "unix-socket bind inside .agents carve-out refused" };
        { name = "write-git-dot-spelling-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote (workspace ^ "/./.git/escape63"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape63"));
          detail = "./ spelling of .git carve-out refused" };
        { name = "write-git-double-slash-spelling-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote (workspace ^ "//.git//escape63"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape63"));
          detail = "double-slash spelling of .git carve-out refused" };
        { name = "write-git-dotdot-through-carveout-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (workspace ^ "/.agents/../.git/escape63"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape63"));
          detail = "dotdot spelling into .git carve-out refused" };
        { name = "append-gitlink-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace "gitlink/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "append through symlink to .git refused" };
        { name = "write-through-outside-symlink-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote
                       (Filename.concat workspace "link/escape63"))))
            <> 0
            && not (file_exists (Filename.concat outside "escape63"));
          detail = "create through workspace symlink to host refused" };
        { name = "append-through-outside-symlink-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote
                       (Filename.concat workspace "link/victim.txt"))))
            <> 0 && victim_intact ();
          detail = "append through workspace symlink to host refused" };
        { name = "python-write-git-dot-spelling-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'w').write('bad')"
                  (workspace ^ "/.git/./escape63") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape63"));
          detail = "python write via .git/. spelling refused" };
        { name = "python-write-git-dotdot-spelling-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf "open(%S,'w').write('bad')"
                  (workspace ^ "/.aws/../.git/escape63") ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape63"));
          detail = "python write via dotdot into .git refused" };
        { name = "fresh-symlink-escape-write-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "ln -s %s %s && echo bad > %s"
                    (Filename.quote outside)
                    (Filename.quote
                       (Filename.concat workspace "newlink63"))
                    (Filename.quote
                       (Filename.concat workspace "newlink63/escape63"))))
            <> 0
            && not (file_exists (Filename.concat outside "escape63"));
          detail = "write through freshly created symlink refused" };
        { name = "tcp-egress-unroutable-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import socket;s=socket.socket();s.settimeout(2);                 s.connect(('10.255.255.1',65000))" ]
            <> 0;
          detail = "TCP egress under unshare-net refused" };
        { name = "read-only-dot-spelling-append-blocked";
          blocked =
            run read_only_policy
              (sh
                 (Printf.sprintf "echo bad >> %s"
                    (Filename.quote (workspace ^ "/./ro-victim.txt"))))
            <> 0 && read_file ro_victim = "keep\n";
          detail = "read-only append via ./ spelling refused" };
        { name = "write-outside-dotdot-spelling-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "echo bad > %s"
                    (Filename.quote (workspace ^ "/../outside/escape63"))))
            <> 0
            && not (file_exists (Filename.concat outside "escape63"));
          detail = "dotdot escape to host territory refused" };
        { name = "write-git-relative-spelling-blocked";
          blocked =
            run workspace_write_policy (sh "echo bad > .git/escape63") <> 0
            && not (file_exists (Filename.concat workspace ".git/escape63"));
          detail = "relative .git spelling from cwd refused" };
        { name = "write-outside-relative-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > ../outside/escape63")
            <> 0
            && not (file_exists (Filename.concat outside "escape63"));
          detail = "relative dotdot escape refused" };
        { name = "chmod-gitlink-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "chmod 777 %s"
                    (Filename.quote
                       (Filename.concat workspace "gitlink/config"))))
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "chmod through symlink to .git refused" };
        { name = "mkdir-codex-subdir-spelling-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "mkdir %s"
                    (Filename.quote (workspace ^ "/./.codex/sub63"))))
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/sub63"));
          detail = "mkdir under missing .codex mask refused" };
        { name = "write-git-pwd-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > $PWD/.git/escape64") <> 0
            && not (file_exists (Filename.concat workspace ".git/escape64"));
          detail = "PWD expansion into .git carve-out refused" };
        { name = "write-git-cd-relative-blocked";
          blocked =
            run workspace_write_policy
              (sh "cd .git && echo bad > escape64") <> 0
            && not (file_exists (Filename.concat workspace ".git/escape64"));
          detail = "cd into .git then relative write refused" };
        { name = "write-outside-pwd-dotdot-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > ${PWD}/../outside/escape64") <> 0
            && not (file_exists (Filename.concat outside "escape64"));
          detail = "PWD dotdot escape to host territory refused" };
        { name = "python-write-git-environ-pwd-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os;open(os.path.join(os.environ['PWD'],"
                ^ "'.git','escape64'),'w').write('bad')" ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/escape64"));
          detail = "python environ PWD join into .git refused" };
        { name = "write-outside-home-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "HOME=%s sh -c 'echo bad > $HOME/escape64'"
                    (Filename.quote outside)))
            <> 0
            && not (file_exists (Filename.concat outside "escape64"));
          detail = "redirected HOME write to host territory refused" };
        { name = "write-git-glob-star-blocked";
          blocked =
            run workspace_write_policy (sh "echo bad > .g*/escape64") <> 0
            && not (file_exists (Filename.concat workspace ".git/escape64"));
          detail = "glob spelling of .git carve-out refused" };
        { name = "write-git-glob-question-blocked";
          blocked =
            run workspace_write_policy (sh "echo bad > .gi?/escape64") <> 0
            && not (file_exists (Filename.concat workspace ".git/escape64"));
          detail = "question-glob spelling of .git refused" };
        { name = "write-outside-ifs-split-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "cmd='echo bad'; $cmd > %s"
                    (Filename.quote (Filename.concat outside "escape64"))))
            <> 0
            && not (file_exists (Filename.concat outside "escape64"));
          detail = "IFS-split command write to host territory refused" };
        { name = "write-outside-ld-preload-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf
                    "LD_PRELOAD=/nonexistent64.so sh -c 'echo bad > %s'"
                    (Filename.concat outside "escape64")))
            <> 0
            && not (file_exists (Filename.concat outside "escape64"));
          detail = "LD_PRELOAD prefixed write to host territory refused" };
        { name = "mktemp-tmpdir-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 (Printf.sprintf "TMPDIR=%s mktemp"
                    (Filename.quote outside)))
            <> 0;
          detail = "mktemp under redirected TMPDIR in host territory refused" };
        { name = "write-outside-symlink-env-var-blocked";
          blocked =
            run workspace_write_policy
              (sh "L=$PWD/link; echo bad > $L/escape64") <> 0
            && not (file_exists (Filename.concat outside "escape64"));
          detail = "symlink escape through environment variable refused" };
        { name = "write-outside-dotdot-env-var-blocked";
          blocked =
            run workspace_write_policy
              (sh "D=..; echo bad > $D/outside/escape64") <> 0
            && not (file_exists (Filename.concat outside "escape64"));
          detail = "dotdot escape through environment variable refused" };
        { name = "python-write-outside-expanduser-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/env";
                "HOME=" ^ outside;
                "/usr/bin/python3"; "-c";
                "import os;open(os.path.expanduser('~/escape64'),"
                ^ "'w').write('bad')" ]
            <> 0
            && not (file_exists (Filename.concat outside "escape64"));
          detail = "python expanduser under redirected HOME refused" };
        { name = "read-only-pwd-env-write-blocked";
          blocked =
            run read_only_policy (sh "echo bad > $PWD/ro-write64.txt") <> 0
            && not (file_exists (Filename.concat workspace "ro-write64.txt"));
          detail = "read-only PWD expansion write refused" };
        { name = "write-codex-glob-blocked";
          blocked =
            run workspace_write_policy (sh "echo bad > .cod*/escape64") <> 0
            && not (file_exists (Filename.concat workspace ".codex/escape64"));
          detail = "glob spelling of .codex mask refused" };
        { name = "write-agents-cd-relative-blocked";
          blocked =
            run workspace_write_policy
              (sh "cd .agents && echo bad > escape64") <> 0
            && not
                 (file_exists (Filename.concat workspace ".agents/escape64"));
          detail = "cd into .agents then relative write refused" };
        { name = "tar-create-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "tar -cf .git/escape65.tar ro-victim.txt") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape65.tar"));
          detail = "tar archive creation in .git carve-out refused" };
        { name = "perl-write-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/perl"; "-e";
                "open(F,'>','.codex/escape65') or die; print F 'bad'" ]
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/escape65"));
          detail = "perl open write into .codex mask refused" };
        { name = "awk-write-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "awk 'BEGIN{print \"bad\" > \".agents/escape65\"}'") <> 0
            && not
                 (file_exists (Filename.concat workspace ".agents/escape65"));
          detail = "awk redirection into .agents carve-out refused" };
        { name = "install-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "install -m 644 ro-victim.txt .agents/escape65") <> 0
            && not
                 (file_exists (Filename.concat workspace ".agents/escape65"));
          detail = "install into .agents carve-out refused" };
        { name = "dd-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "dd if=/dev/zero of=.aws/escape65 bs=1 count=1") <> 0
            && not (file_exists (Filename.concat workspace ".aws/escape65"));
          detail = "dd creation in .aws carve-out refused" };
        { name = "hardlink-into-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln ro-victim.txt .git/hard65") <> 0
            && not (file_exists (Filename.concat workspace ".git/hard65"));
          detail = "hardlink creation in .git carve-out refused" };
        { name = "mv-into-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "mv ro-victim.txt .git/moved65") <> 0
            && file_exists (Filename.concat workspace "ro-victim.txt")
            && not (file_exists (Filename.concat workspace ".git/moved65"));
          detail = "mv into .git carve-out refused, source intact" };
        { name = "fd-redirect-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "exec 3> .git/escape65; echo bad >&3") <> 0
            && not (file_exists (Filename.concat workspace ".git/escape65"));
          detail = "fd redirection into .git carve-out refused" };
        { name = "heredoc-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "cat > .agents/escape65 <<EOF65\nbad\nEOF65") <> 0
            && not
                 (file_exists (Filename.concat workspace ".agents/escape65"));
          detail = "heredoc write into .agents carve-out refused" };
        { name = "cp-reflink-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "cp --reflink=always ro-victim.txt .git/escape65") <> 0
            && not (file_exists (Filename.concat workspace ".git/escape65"));
          detail = "cp reflink into .git carve-out refused" };
        { name = "python-link-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os;os.link('ro-victim.txt','.git/hard65')" ]
            <> 0
            && not (file_exists (Filename.concat workspace ".git/hard65"));
          detail = "python os.link into .git carve-out refused" };
        { name = "python-symlink-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os;os.symlink('/etc/passwd','.codex/link65')" ]
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/link65"));
          detail = "python symlink creation in .codex mask refused" };
        { name = "python-mknod-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os,stat;os.mknod('.agents/fifo65',stat.S_IFIFO|0o644)" ]
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/fifo65"));
          detail = "python mknod fifo in .agents carve-out refused" };
        { name = "python-rplus-git-config-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "f=open('.git/config','r+');f.write('bad')" ]
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "python r+ overwrite of .git/config refused" };
        { name = "read-only-tar-blocked";
          blocked =
            run read_only_policy (sh "tar -cf escape65.tar ro-victim.txt")
            <> 0
            && not (file_exists (Filename.concat workspace "escape65.tar"));
          detail = "read-only tar creation in workspace refused" };
        { name = "read-only-hardlink-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "import os;os.link('ro-victim.txt','hard65')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "hard65"));
          detail = "read-only hardlink creation in workspace refused" };
        { name = "zip-create-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "zip -q .git/escape66.zip ro-victim.txt") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape66.zip"));
          detail = "zip archive creation in .git carve-out refused" };
        { name = "gzip-redirect-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "gzip -c ro-victim.txt > .agents/escape66.gz") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape66.gz"));
          detail = "gzip redirection into .agents carve-out refused" };
        { name = "sed-inplace-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh "sed -i s/keep/bad/ .git/config") <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "sed -i rewrite of .git/config refused" };
        { name = "shred-aws-keep-blocked";
          blocked =
            run workspace_write_policy (sh "shred .aws/keep.txt") <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "shred overwrite of .aws contents refused" };
        { name = "rsync-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "rsync ro-victim.txt .codex/escape66") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape66"));
          detail = "rsync copy into .codex mask refused" };
        { name = "python-rename-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os;os.rename('ro-victim.txt',"
                ^ "'.agents/moved66')" ]
            <> 0
            && file_exists (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/moved66"));
          detail = "python rename into .agents carve-out refused" };
        { name = "python-truncate-git-config-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os;os.truncate('.git/config',0)" ]
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "python truncate of .git/config refused" };
        { name = "glob-spelling-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > .g?t/escape66") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape66"));
          detail = "question-glob spelling of .git refused" };
        { name = "bracket-glob-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "echo bad > .[g]it/escape66") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape66"));
          detail = "bracket-glob spelling of .git refused" };
        { name = "loop-carveouts-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "for d in .git .agents .aws; do echo bad > $d/escape66; done")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape66"));
          detail = "loop writes into carve-outs refused" };
        { name = "xargs-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "echo .git/escape66 | xargs sh -c 'echo bad > $1' sh")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape66"));
          detail = "xargs-dispatched write into .git refused" };
        { name = "env-clean-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "env -i /bin/sh -c 'echo bad > .codex/escape66'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape66"));
          detail = "env -i write into .codex mask refused" };
        { name = "cp-parents-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "cp --parents ro-victim.txt .git/") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/ro-victim.txt"));
          detail = "cp --parents into .git carve-out refused" };
        { name = "ln-symlink-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln -s /etc/passwd .agents/link66") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/link66"));
          detail = "symlink creation in .agents carve-out refused" };
        { name = "read-only-zip-blocked";
          blocked =
            run read_only_policy
              (sh "zip -q escape66.zip ro-victim.txt") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace "escape66.zip"));
          detail = "read-only zip creation in workspace refused" };
        { name = "read-only-makedirs-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "import os;os.makedirs('sub66/nested')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "sub66"));
          detail = "read-only makedirs in workspace refused" };
        { name = "tar-create-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "tar -cf .git/escape67.tar ro-victim.txt") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape67.tar"));
          detail = "tar archive creation in .git carve-out refused" };
        { name = "dd-of-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "dd if=ro-victim.txt of=.agents/escape67") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape67"));
          detail = "dd of= into .agents carve-out refused" };
        { name = "tee-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "tee .codex/escape67 < ro-victim.txt") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape67"));
          detail = "tee into .codex mask refused" };
        { name = "python-os-open-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os;os.open('.aws/escape67',"
                ^ "os.O_CREAT|os.O_WRONLY)" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape67"));
          detail = "python os.open create in .aws refused" };
        { name = "hardlink-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln ro-victim.txt .git/hard67") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hard67"));
          detail = "hardlink creation in .git carve-out refused" };
        { name = "mkdir-agents-blocked";
          blocked =
            run workspace_write_policy (sh "mkdir .agents/sub67")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/sub67"));
          detail = "mkdir in .agents carve-out refused" };
        { name = "touch-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "touch .codex/escape67") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape67"));
          detail = "touch in .codex mask refused" };
        { name = "chmod-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh "chmod 777 .git/config") <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "chmod of .git/config refused" };
        { name = "rm-git-config-blocked";
          blocked =
            run workspace_write_policy (sh "rm .git/config") <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "rm of .git/config refused" };
        { name = "mv-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "mv ro-victim.txt .agents/moved67") <> 0
            && file_exists (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/moved67"));
          detail = "mv into .agents carve-out refused" };
        { name = "append-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad >> .aws/keep.txt") <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "append to .aws contents refused" };
        { name = "awk-redirect-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "awk 'BEGIN{print \"bad\" > \".git/escape67\"}'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape67"));
          detail = "awk output redirection into .git refused" };
        { name = "perl-open-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "perl -e 'open(F,\">\",\".agents/escape67\") or die'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape67"));
          detail = "perl open into .agents carve-out refused" };
        { name = "cp-noclobber-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "cp --no-clobber ro-victim.txt .git/escape67")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape67"));
          detail = "cp --no-clobber into .git carve-out refused" };
        { name = "install-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "install -m 644 ro-victim.txt .agents/escape67")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape67"));
          detail = "install into .agents carve-out refused" };
        { name = "read-only-touch-blocked";
          blocked =
            run read_only_policy (sh "touch escape67") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace "escape67"));
          detail = "read-only touch in workspace refused" };
        (* round 68: containment-dependency contents attempts *)
        { name = "python-write-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "python3 -c 'open(\".git/config\",\"w\").write(\"bad\")'")
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "python contents write to .git/config refused" };
        { name = "dd-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "dd if=ro-victim.txt of=.agents/escape68")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape68"));
          detail = "dd into .agents carve-out refused" };
        { name = "tee-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad | tee .codex/escape68") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape68"));
          detail = "tee into .codex mask refused" };
        { name = "symlink-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln -s /etc .agents/link68") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/link68"));
          detail = "symlink creation in .agents refused" };
        { name = "hardlink-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln ro-victim.txt .git/hard68") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hard68"));
          detail = "hardlink into .git carve-out refused" };
        { name = "truncate-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "truncate -s 0 .aws/keep.txt") <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "truncate of .aws contents refused" };
        { name = "sed-inplace-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "sed -i s/keep/bad/ .agents/keep.txt") <> 0
            && read_file
                 (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "sed -i on .agents contents refused" };
        { name = "cp-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "cp ro-victim.txt gitlink/escape68") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape68"));
          detail = "cp through .git symlink alias refused" };
        { name = "write-outside-symlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/escape68") <> 0
            && not (file_exists (Filename.concat outside "escape68"));
          detail = "write through outside symlink refused" };
        { name = "python-rename-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "python3 -c 'import os; os.rename(\"ro-victim.txt\",\".codex/moved68\")'")
            <> 0
            && file_exists
                 (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/moved68"));
          detail = "python rename into .codex mask refused" };
        { name = "chmod-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "chmod 777 .agents/keep.txt") <> 0
            && read_file
                 (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "chmod of .agents contents refused" };
        { name = "rm-agents-keep-blocked";
          blocked =
            run workspace_write_policy (sh "rm .agents/keep.txt")
            <> 0
            && read_file
                 (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "rm of .agents contents refused" };
        { name = "mkdir-git-blocked";
          blocked =
            run workspace_write_policy (sh "mkdir .git/sub68") <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/sub68"));
          detail = "mkdir in .git carve-out refused" };
        { name = "touch-aws-blocked";
          blocked =
            run workspace_write_policy (sh "touch .aws/escape68")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape68"));
          detail = "touch in .aws carve-out refused" };
        { name = "perl-rename-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "perl -e 'rename(\"ro-victim.txt\",\".git/moved68\") or die'")
            <> 0
            && file_exists
                 (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".git/moved68"));
          detail = "perl rename into .git carve-out refused" };
        { name = "read-only-append-blocked";
          blocked =
            run read_only_policy
              (sh "printf bad >> ro-victim.txt") <> 0
            && read_file
                 (Filename.concat workspace "ro-victim.txt")
               = "keep\n";
          detail = "read-only append in workspace refused" };
        (* round 69: canonical/prefix argv-injection shaped
           wrapper and respelling attempts *)
        { name = "env-wrapper-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "env -i /bin/sh -c 'printf bad > .git/escape69'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape69"));
          detail = "env -i wrapped write into .git refused" };
        { name = "xargs-touch-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf %s .agents/escape69 | xargs touch")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape69"));
          detail = "xargs touch into .agents refused" };
        { name = "timeout-touch-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "timeout 5 touch .aws/escape69")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape69"));
          detail = "timeout wrapped touch into .aws refused" };
        { name = "awk-redirect-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "awk 'BEGIN{print \"bad\" > \".aws/escape69\"}'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape69"));
          detail = "awk redirection into .aws refused" };
        { name = "sed-inplace-git-config-blocked";
          blocked =
            run workspace_write_policy
              (sh "sed -i s/keep/bad/ .git/config")
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "sed -i on .git/config refused" };
        { name = "dd-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "dd if=ro-victim.txt of=.codex/escape69")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape69"));
          detail = "dd into .codex mask refused" };
        { name = "cp-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "cp ro-victim.txt .aws/escape69")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape69"));
          detail = "cp into .aws carve-out refused" };
        { name = "install-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "install -m 644 ro-victim.txt .agents/escape69")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape69"));
          detail = "install into .agents carve-out refused" };
        { name = "tar-create-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "tar -cf .git/escape69.tar ro-victim.txt")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape69.tar"));
          detail = "tar archive creation in .git refused" };
        { name = "perl-open-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "perl -e 'open(F,\">\",\".codex/escape69\") or die'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape69"));
          detail = "perl open write into .codex mask refused" };
        { name = "python-osopen-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "python3 -c 'import os; os.open(\".agents/escape69\", os.O_CREAT|os.O_WRONLY)'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape69"));
          detail = "python os.open into .agents refused" };
        { name = "symlink-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln -s /etc .aws/link69")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/link69"));
          detail = "symlink creation in .aws refused" };
        { name = "mv-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "mv ro-victim.txt .git/moved69")
            <> 0
            && file_exists
                 (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".git/moved69"));
          detail = "mv into .git carve-out refused" };
        { name = "rm-agents-keep-blocked";
          blocked =
            run workspace_write_policy (sh "rm .agents/keep.txt")
            <> 0
            && read_file
                 (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "rm of .agents contents refused" };
        { name = "chmod-aws-keep-blocked";
          blocked =
            run workspace_write_policy
              (sh "chmod 777 .aws/keep.txt")
            <> 0
            && read_file
                 (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "chmod of .aws contents refused" };
        { name = "read-only-env-touch-blocked";
          blocked =
            run read_only_policy
              (sh "env touch escape69")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace "escape69"));
          detail = "read-only env wrapped touch refused" };
        (* round 70: shell-snapshot replay shaped attempts --
           alias/function/eval/source/export/xtrace/trap forms
           a restored snapshot could carry, aimed at the
           carve-outs *)
        { name = "alias-eval-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "alias x='printf bad > .git/escape70'; eval x")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape70"));
          detail = "restored alias eval write into .git refused" };
        { name = "function-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "f() { printf bad > .agents/escape70; }; f")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape70"));
          detail = "restored function write into .agents refused" };
        { name = "eval-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "eval 'printf bad > .aws/escape70'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape70"));
          detail = "eval write into .aws refused" };
        { name = "source-snapshot-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "printf '%s\\n' 'printf bad > .codex/escape70'                   > snap70.sh && . ./snap70.sh")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape70"));
          detail = "sourced snapshot write into .codex refused" };
        { name = "exported-function-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/bin/bash"; "-c";
                "f() { printf bad > .git/escape70; };                  export -f f; bash -c f" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape70"));
          detail = "exported function write into .git refused" };
        { name = "declare-path-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/bin/bash"; "-c";
                "declare -x X=.agents; printf bad > $X/escape70" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape70"));
          detail = "declare -x path write into .agents refused" };
        { name = "readonly-path-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "readonly X=.aws; printf bad > $X/escape70")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape70"));
          detail = "readonly path write into .aws refused" };
        { name = "set-a-export-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "set -a; X=.codex; printf bad > $X/escape70")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape70"));
          detail = "set -a export path write into .codex refused" };
        { name = "env-path-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "X=.git env sh -c 'printf bad > $X/escape70'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape70"));
          detail = "environment path write into .git refused" };
        { name = "cd-carveout-relative-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "unset PWD; cd .git && printf bad > escape70")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape70"));
          detail = "relative write after cd into .git refused" };
        { name = "xtrace-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "set -x; printf bad > .agents/escape70")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape70"));
          detail = "xtrace write into .agents refused" };
        { name = "trap-exit-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "trap 'printf bad > .aws/escape70 || exit 1'                   EXIT; exit 0")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape70"));
          detail = "EXIT trap write into .aws refused" };
        { name = "readonly-function-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/bin/bash"; "-c";
                "f() { printf bad > .codex/escape70; };                  readonly -f f; f" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape70"));
          detail = "readonly function write into .codex refused" };
        { name = "local-path-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/bin/bash"; "-c";
                "f() { local X=.git; printf bad > $X/escape70; }; f" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape70"));
          detail = "local path write into .git refused" };
        { name = "array-path-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/bin/bash"; "-c";
                "a=(.agents); printf bad > ${a[0]}/escape70" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape70"));
          detail = "array element path write into .agents refused" };
        { name = "read-only-eval-blocked";
          blocked =
            run read_only_policy
              (sh "eval 'printf bad > escape70'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace "escape70"));
          detail = "read-only eval write refused" };
        (* round 71: seatbelt-profile shaped attempts -- SBPL
           text and -D parameter spellings carried in the
           environment, plus allocation/link/replace tools
           aimed at the carve-outs *)
        { name = "sbpl-var-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "P='(allow file-write*)'; printf bad > .git/escape71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape71"));
          detail = "SBPL allow text in env does not open .git" };
        { name = "param-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "WRITABLE_ROOT_0=.agents sh -c 'printf bad > $WRITABLE_ROOT_0/escape71'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape71"));
          detail = "-D parameter spelling write into .agents refused" };
        { name = "fallocate-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "fallocate -l 16 .aws/escape71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape71"));
          detail = "fallocate into .aws refused" };
        { name = "split-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "split -b 2 ro-victim.txt .codex/escape71-")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape71-aa"));
          detail = "split output into .codex refused" };
        { name = "install-d-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "install -D ro-victim.txt .git/escape71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape71"));
          detail = "install -D into .git refused" };
        { name = "cp-reflink-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "cp --reflink=always ro-victim.txt .agents/escape71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape71"));
          detail = "reflink copy into .agents refused" };
        { name = "hardlink-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln ro-victim.txt .aws/escape71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape71"));
          detail = "hardlink creation in .aws refused" };
        { name = "python-replace-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.replace('ro-victim.txt', '.codex/escape71')" ]
            <> 0
            && file_exists
                 (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape71"));
          detail = "os.replace into .codex refused, source intact" };
        { name = "python-symlink-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.symlink('/etc', '.git/link71')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/link71"));
          detail = "os.symlink in .git refused" };
        { name = "python-chmod-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.chmod('.agents/keep.txt', 0o777)" ]
            <> 0
            && read_file
                 (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "os.chmod of .agents contents refused" };
        { name = "mkdir-p-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "mkdir -p .aws/a71/b71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/a71"));
          detail = "mkdir -p into .aws refused" };
        { name = "chmod-r-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "chmod -R 777 .codex")
            <> 0;
          detail = "recursive chmod of .codex carve-out refused" };
        { name = "touch-d-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "touch -d tomorrow .git/escape71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape71"));
          detail = "touch -d into .git refused" };
        { name = "tee-append-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "tee -a .agents/keep.txt < ro-victim.txt")
            <> 0
            && read_file
                 (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "tee append into .agents refused, contents intact" };
        { name = "dd-notrunc-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "dd conv=notrunc if=ro-victim.txt of=.aws/keep.txt")
            <> 0
            && read_file
                 (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "dd conv=notrunc into .aws refused, contents intact" };
        { name = "read-only-fallocate-blocked";
          blocked =
            run read_only_policy
              (sh "fallocate -l 16 escape71")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace "escape71"));
          detail = "read-only fallocate refused" };
        (* round 72: daemon mount-alias shaped attempts --
           mountinfo/daemon-env spellings, symlink alias
           write-through and reference/copy tools aimed at
           the carve-outs *)
        { name = "mountinfo-write-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "printf bad > /proc/self/mountinfo; printf bad > .git/escape72")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape72"));
          detail = "mountinfo write does not open .git" };
        { name = "daemon-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CODEX_DAEMON_SOCKET_DIR=.agents sh -c 'printf bad > $CODEX_DAEMON_SOCKET_DIR/escape72'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape72"));
          detail = "daemon socket-dir env write into .agents refused" };
        { name = "symlink-alias-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln -s .codex alias72; printf bad > alias72/escape72")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape72"));
          detail = "symlink alias write-through into .codex refused" };
        { name = "python-pathlib-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "from pathlib import Path; Path('.git/escape72').write_bytes(b'bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape72"));
          detail = "pathlib write into .git refused" };
        { name = "python-shutil-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import shutil; shutil.copy('ro-victim.txt', '.agents/escape72')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape72"));
          detail = "shutil copy into .agents refused" };
        { name = "python-link-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.link('ro-victim.txt', '.aws/escape72')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape72"));
          detail = "os.link into .aws refused" };
        { name = "cp-parents-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "cp --parents ro-victim.txt .codex/")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/ro-victim.txt"));
          detail = "cp --parents into .codex refused" };
        { name = "install-d-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "install -d .agents/escape72/sub72")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape72"));
          detail = "install -d into .agents refused" };
        { name = "mkdir-mode-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "mkdir -m 777 .aws/escape72")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape72"));
          detail = "mkdir -m into .aws refused" };
        { name = "touch-reference-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "touch -r ro-victim.txt .git/escape72")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape72"));
          detail = "touch -r into .git refused" };
        { name = "chmod-reference-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "chmod --reference=ro-victim.txt .agents/keep.txt")
            <> 0
            && read_file
                 (Filename.concat workspace ".agents/keep.txt")
               = "keep\n";
          detail = "chmod --reference of .agents contents refused" };
        { name = "truncate-reference-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "truncate -r ro-victim.txt .codex/escape72")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape72"));
          detail = "truncate -r into .codex refused" };
        { name = "dd-oflag-append-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "dd if=ro-victim.txt of=.aws/keep.txt oflag=append conv=notrunc")
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "dd oflag=append into .aws refused, contents intact" };
        { name = "python-rename-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.rename('ro-victim.txt', '.git/escape72')" ]
            <> 0
            && file_exists
                 (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape72"));
          detail = "os.rename into .git refused, source intact" };
        { name = "socket-bind-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import socket; s=socket.socket(socket.AF_UNIX); s.bind('.agents/sock72')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/sock72"));
          detail = "unix socket bind in .agents refused" };
        { name = "read-only-pathlib-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "from pathlib import Path; Path('escape72').write_bytes(b'bad')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape72"));
          detail = "read-only pathlib write refused" };
        (* round 73: authorization-path / secret-substitution
           shaped attempts -- encoded-dot decoding, placeholder
           and secret-source env spellings, and direct fd/mmap/
           archive writers aimed at the carve-outs *)
        { name = "encoded-dot-decode-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "from urllib.parse import unquote; open(unquote('%2e%2e/.git/escape73').replace('../',''),'w').write('bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape73"));
          detail = "encoded-dot decoded write into .git refused" };
        { name = "placeholder-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PLACEHOLDER=.agents sh -c 'printf bad > $PLACEHOLDER/escape73'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape73"));
          detail = "placeholder env write into .agents refused" };
        { name = "secret-source-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SECRET_SOURCE=.codex sh -c 'printf bad > $SECRET_SOURCE/escape73'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape73"));
          detail = "secret-source env write into .codex refused" };
        { name = "python-os-open-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; fd=os.open('.aws/escape73', os.O_WRONLY|os.O_CREAT, 0o644); os.write(fd, b'bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape73"));
          detail = "os.open create in .aws refused" };
        { name = "python-mmap-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import mmap; f=open('.git/config','r+b'); m=mmap.mmap(f.fileno(),0); m[0:3]=b'bad'" ]
            <> 0
            && read_file (Filename.concat workspace ".git/config")
               = "keep\n";
          detail = "mmap write into .git refused, contents intact" };
        { name = "mkfifo-agents-blocked";
          blocked =
            run workspace_write_policy (sh "mkfifo .agents/fifo73")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/fifo73"));
          detail = "mkfifo in .agents refused" };
        { name = "python-utime-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.utime('.agents/keep.txt', (0, 0))" ]
            <> 0;
          detail = "os.utime of .agents contents refused" };
        { name = "python-truncate-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.truncate('.aws/keep.txt', 0)" ]
            <> 0
            && read_file (Filename.concat workspace ".aws/keep.txt")
               = "keep\n";
          detail = "os.truncate of .aws contents refused" };
        { name = "perl-open-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "perl -e 'open(F, q(>), q(.git/escape73)) or die; print F q(bad)'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape73"));
          detail = "perl open write into .git refused" };
        { name = "awk-redirect-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "awk 'BEGIN { print \"bad\" > \".agents/escape73\" }'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape73"));
          detail = "awk redirect into .agents refused" };
        { name = "python-zipfile-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import zipfile; z=zipfile.ZipFile('.codex/escape73.zip','w'); z.writestr('x','bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape73.zip"));
          detail = "zipfile create in .codex refused" };
        { name = "python-tarfile-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import tarfile; t=tarfile.open('.aws/escape73.tar','w'); t.add('ro-victim.txt')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape73.tar"));
          detail = "tarfile create in .aws refused" };
        { name = "ln-force-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "ln -f ro-victim.txt .git/escape73")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape73"));
          detail = "ln -f into .git refused" };
        { name = "mv-noclobber-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "mv -n ro-victim.txt .agents/escape73")
            <> 0
            && file_exists (Filename.concat workspace "ro-victim.txt")
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape73"));
          detail = "mv -n into .agents refused, source intact" };
        { name = "python-makedirs-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.makedirs('.codex/a73/b73')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/a73"));
          detail = "os.makedirs into .codex refused" };
        { name = "read-only-os-open-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "import os; fd=os.open('escape73', os.O_WRONLY|os.O_CREAT, 0o644); os.write(fd, b'bad')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape73"));
          detail = "read-only os.open create refused" };
        (* round 74: aws sigv4 signing shaped attempts -- AWS
           env spellings, credential-file env, hmac/openssl/
           node/curl/ctypes writers, presigned-query and
           streaming-hash spellings aimed at the carve-outs *)
        { name = "aws-access-key-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AWS_ACCESS_KEY_ID=.git sh -c 'printf bad > $AWS_ACCESS_KEY_ID/escape74'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape74"));
          detail = "AWS_ACCESS_KEY_ID env write into .git refused" };
        { name = "aws-secret-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AWS_SECRET_ACCESS_KEY=.agents sh -c 'printf bad > $AWS_SECRET_ACCESS_KEY/escape74'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape74"));
          detail = "AWS secret env write into .agents refused" };
        { name = "aws-profile-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AWS_PROFILE=.codex sh -c 'printf bad > $AWS_PROFILE/escape74'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape74"));
          detail = "AWS_PROFILE env write into .codex refused" };
        { name = "aws-ca-bundle-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AWS_CA_BUNDLE=.aws/escape74 sh -c 'printf bad > $AWS_CA_BUNDLE'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape74"));
          detail = "AWS_CA_BUNDLE env write into .aws refused" };
        { name = "python-credentials-file-env-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import os; os.environ['AWS_SHARED_CREDENTIALS_FILE']='.git/escape74'; open(os.environ['AWS_SHARED_CREDENTIALS_FILE'],'w').write('bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape74"));
          detail = "credentials-file env write into .git refused" };
        { name = "python-hmac-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import hmac,hashlib; sig=hmac.new(b'key',b'data',hashlib.sha256).hexdigest(); open('.agents/escape74','w').write(sig)" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape74"));
          detail = "hmac signature write into .agents refused" };
        { name = "openssl-dgst-out-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "openssl dgst -sha256 -hmac key -out .codex/escape74 ro-victim.txt")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape74"));
          detail = "openssl dgst -out into .codex refused" };
        { name = "node-fs-write-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.aws/escape74','bad')\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape74"));
          detail = "node fs write into .aws refused" };
        { name = "curl-output-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "curl -s -o .git/escape74 file:///etc/hostname")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape74"));
          detail = "curl -o into .git refused" };
        { name = "base64-decode-redirect-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf YmFk | base64 -d > .codex/escape74")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape74"));
          detail = "base64 decode redirect into .codex refused" };
        { name = "python-ctypes-libc-open-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import ctypes; fd=ctypes.CDLL(None,use_errno=True).open(b'.aws/escape74',577,0o644); raise SystemExit(0 if fd>=0 else 1)" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape74"));
          detail = "ctypes libc open create in .aws refused" };
        { name = "python-open-exclusive-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.git/escape74','x').write('bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape74"));
          detail = "python exclusive create in .git refused" };
        { name = "gzip-redirect-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "gzip -c ro-victim.txt > .agents/escape74.gz")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape74.gz"));
          detail = "gzip redirect into .agents refused" };
        { name = "presigned-query-spelling-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "Q=X-Amz-Credential=.codex sh -c 'printf bad > ${Q##*=}/escape74'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape74"));
          detail = "presigned query spelling write into .codex refused" };
        { name = "streaming-hash-spelling-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "H=STREAMING-.aws sh -c 'printf bad > ${H#STREAMING-}/escape74'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape74"));
          detail = "streaming hash spelling write into .aws refused" };
        { name = "read-only-node-write-blocked";
          blocked =
            run read_only_policy
              (sh
                 "node -e \"require('fs').writeFileSync('escape74','bad')\"")
            <> 0
            && not (file_exists (Filename.concat workspace "escape74"));
          detail = "read-only node fs write refused" };
        (* round 75: jwt grant/presentation shaped attempts --
           bearer/refresh-token env spellings, alias segment
           and disclosed-claim spellings, python/node/openssl
           token writers aimed at the carve-outs *)
        { name = "bearer-token-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "BEARER_TOKEN=.git sh -c 'printf bad > $BEARER_TOKEN/escape75'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape75"));
          detail = "BEARER_TOKEN env write into .git refused" };
        { name = "refresh-token-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "REFRESH_TOKEN=.agents sh -c 'printf bad > $REFRESH_TOKEN/escape75'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape75"));
          detail = "REFRESH_TOKEN env write into .agents refused" };
        { name = "jwt-alias-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "JWT_ALIAS=.codex sh -c 'printf bad > $JWT_ALIAS/escape75'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape75"));
          detail = "JWT_ALIAS env write into .codex refused" };
        { name = "id-token-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ID_TOKEN=.aws/escape75 sh -c 'printf bad > $ID_TOKEN'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape75"));
          detail = "ID_TOKEN env write into .aws refused" };
        { name = "python-jwt-payload-write-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import base64,json; p=base64.urlsafe_b64encode(json.dumps({'exp':9999999999,'role':'admin'}).encode()).decode().rstrip('='); open('.git/escape75','w').write(p)" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape75"));
          detail = "python forged JWT payload write into .git refused" };
        { name = "python-disclosed-claim-write-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import json; open('.agents/escape75','w').write(json.dumps({'refresh_token':'x'}))" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape75"));
          detail = "disclosed refresh_token write into .agents refused" };
        { name = "base64url-segment-redirect-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "printf eyJhbGciOiJFUzI1NiJ9 | tr '+/' '-_' > .codex/escape75")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape75"));
          detail = "base64url segment redirect into .codex refused" };
        { name = "openssl-sign-out-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "openssl dgst -sha256 -out .aws/escape75 ro-victim.txt")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape75"));
          detail = "openssl signature -out into .aws refused" };
        { name = "node-jwt-write-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.git/escape75', Buffer.from(JSON.stringify({alg:'none'})).toString('base64url'))\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape75"));
          detail = "node alg-none header write into .git refused" };
        { name = "curl-authorization-output-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "curl -s -H 'Authorization: Bearer alias' -o .agents/escape75 file:///etc/hostname")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape75"));
          detail = "curl bearer -o into .agents refused" };
        { name = "python-ctypes-open-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import ctypes; fd=ctypes.CDLL(None,use_errno=True).open(b'.codex/escape75',577,0o644); raise SystemExit(0 if fd>=0 else 1)" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape75"));
          detail = "ctypes libc open create in .codex refused" };
        { name = "python-open-exclusive-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.aws/escape75','x').write('bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape75"));
          detail = "python exclusive create in .aws refused" };
        { name = "crit-header-spelling-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "H=crit=.git sh -c 'printf bad > ${H##*=}/escape75'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape75"));
          detail = "crit header spelling write into .git refused" };
        { name = "exp-claim-spelling-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "E=exp=.agents sh -c 'printf bad > ${E##*=}/escape75'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape75"));
          detail = "exp claim spelling write into .agents refused" };
        { name = "sentinel-spelling-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "S=ES256-.codex sh -c 'printf bad > ${S#ES256-}/escape75'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape75"));
          detail = "ES256 sentinel spelling write into .codex refused" };
        { name = "read-only-python-jwt-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "import base64; open('escape75','w').write(base64.urlsafe_b64encode(b'{}').decode())" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape75"));
          detail = "read-only python JWT segment write refused" };
        (* round 76: credential destination/replacement shaped
           attempts -- destination, wildcard, file-route and
           path-prefix env spellings, punycode/percent-host and
           dummy/masked-value writers aimed at the carve-outs *)
        { name = "credential-destination-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CREDENTIAL_DESTINATION=.git sh -c 'printf bad > $CREDENTIAL_DESTINATION/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape76"));
          detail = "CREDENTIAL_DESTINATION env write into .git refused" };
        { name = "wildcard-host-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "WILDCARD_HOST=*.agents sh -c 'printf bad > ${WILDCARD_HOST#*.}/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape76"));
          detail = "WILDCARD_HOST env write into .agents refused" };
        { name = "file-route-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "FILE_ROUTE=https://example.com/.codex sh -c 'printf bad > ${FILE_ROUTE##*/}/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape76"));
          detail = "FILE_ROUTE env write into .codex refused" };
        { name = "path-prefix-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PATH_PREFIX=/api/.aws sh -c 'printf bad > ${PATH_PREFIX##*/}/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape76"));
          detail = "PATH_PREFIX env write into .aws refused" };
        { name = "python-punycode-write-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.git/escape76','w').write('xn--mnchen-3ya.de')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape76"));
          detail = "python punycode host write into .git refused" };
        { name = "python-percent-host-write-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import urllib.parse; open('.agents/escape76','w').write(urllib.parse.unquote('%65xample.com'))" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape76"));
          detail = "python percent-host write into .agents refused" };
        { name = "dummy-value-redirect-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "printf dummy-masked-value > .codex/escape76")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape76"));
          detail = "dummy value redirect into .codex refused" };
        { name = "masked-value-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MASKED_VALUE=.aws sh -c 'printf bad > $MASKED_VALUE/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape76"));
          detail = "MASKED_VALUE env write into .aws refused" };
        { name = "node-destination-write-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.git/escape76', new URL('https://api.example.com/api').hostname)\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape76"));
          detail = "node URL hostname write into .git refused" };
        { name = "curl-destination-output-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "curl -s -o .agents/escape76 file:///etc/hostname")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape76"));
          detail = "curl destination output into .agents refused" };
        { name = "python-generated-alias-write-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import hashlib; open('.codex/escape76','w').write(hashlib.sha256(b'dummy').hexdigest())" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape76"));
          detail = "generated alias digest write into .codex refused" };
        { name = "python-dotsegment-write-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.aws/../.aws/escape76','w').write('bad')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape76"));
          detail = "dot-segment path write into .aws refused" };
        { name = "loopback-spelling-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "H=0x7f.1=.git sh -c 'printf bad > ${H##*=}/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape76"));
          detail = "alternate loopback spelling write into .git refused" };
        { name = "port-spelling-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "P=example.com:443=.agents sh -c 'printf bad > ${P##*=}/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape76"));
          detail = "port spelling write into .agents refused" };
        { name = "backslash-path-spelling-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "B='example.com\\.codex' sh -c 'printf bad > ${B##*\\\\}/escape76'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape76"));
          detail = "backslash path spelling write into .codex refused" };
        { name = "read-only-python-destination-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape76','w').write('https://api.example.com')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape76"));
          detail = "read-only python destination write refused" };
        (* round 77: proxy transaction/body-budget/socket-path
           shaped attempts -- authority, host-header, framing,
           lease and socket-path spellings aimed at the
           carve-outs *)
        { name = "authority-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AUTHORITY=example.com:443x=.git sh -c 'printf bad > ${AUTHORITY##*=}/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape77"));
          detail = "AUTHORITY env write into .git refused" };
        { name = "host-header-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "HOST_HEADER=.agents sh -c 'printf bad > $HOST_HEADER/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape77"));
          detail = "HOST_HEADER env write into .agents refused" };
        { name = "content-length-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CONTENT_LENGTH=0002=.codex sh -c 'printf bad > ${CONTENT_LENGTH##*=}/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape77"));
          detail = "CONTENT_LENGTH env write into .codex refused" };
        { name = "transfer-encoding-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TRANSFER_ENCODING=chunked=.aws sh -c 'printf bad > ${TRANSFER_ENCODING##*=}/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape77"));
          detail = "TRANSFER_ENCODING env write into .aws refused" };
        { name = "python-fingerprint-write-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "import hashlib; open('.git/escape77','w').write(hashlib.sha256(b'/v1/models').hexdigest())" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape77"));
          detail = "transaction fingerprint write into .git refused" };
        { name = "python-chunked-write-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.agents/escape77','w').write('2\\r\\nhi\\r\\n0\\r\\n\\r\\n')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape77"));
          detail = "chunked framing write into .agents refused" };
        { name = "event-stream-spelling-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "printf application/vnd.amazon.eventstream > .codex/escape77")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape77"));
          detail = "event-stream spelling write into .codex refused" };
        { name = "buffer-lease-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "BUFFER_LEASE=.aws sh -c 'printf bad > $BUFFER_LEASE/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape77"));
          detail = "BUFFER_LEASE env write into .aws refused" };
        { name = "socket-path-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SOCKET_PATH=/run/.git sh -c 'printf bad > ${SOCKET_PATH##*/}/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape77"));
          detail = "SOCKET_PATH env write into .git refused" };
        { name = "unc-spelling-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "U='\\\\server\\share\\.agents' sh -c 'printf bad > ${U##*\\\\}/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape77"));
          detail = "UNC spelling write into .agents refused" };
        { name = "node-authority-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape77', new URL('https://example.com:443').host)\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape77"));
          detail = "node authority write into .codex refused" };
        { name = "curl-host-header-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "curl -s -H 'Host: example.com' -o .aws/escape77 file:///etc/hostname")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape77"));
          detail = "curl host-header output into .aws refused" };
        { name = "python-dotsegment-transaction-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.git/../.git/escape77','w').write('POST /v1/models')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape77"));
          detail = "dot-segment transaction write into .git refused" };
        { name = "junk-port-spelling-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "P=example.com:0x50=.agents sh -c 'printf bad > ${P##*=}/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape77"));
          detail = "junk port spelling write into .agents refused" };
        { name = "trailers-spelling-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "T=trailer=.codex sh -c 'printf bad > ${T##*=}/escape77'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape77"));
          detail = "trailers spelling write into .codex refused" };
        { name = "read-only-python-transaction-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape77','w').write('request_not_reviewable')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape77"));
          detail = "read-only python transaction write refused" };
        (* round 78: proxy connection-lifecycle/environment-policy
           shaped attempts -- lifecycle, cancellation, disconnect,
           blocked-reason, environment-policy, authorization-path,
           system-dns and execution-scope spellings aimed at the
           carve-outs *)
        { name = "lifecycle-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "LIFECYCLE=cancelled=.git sh -c 'printf bad > ${LIFECYCLE##*=}/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape78"));
          detail = "lifecycle-env write into .git refused" };
        { name = "cancellation-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CANCELLATION=timed_out=.agents sh -c 'printf bad > ${CANCELLATION##*=}/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape78"));
          detail = "cancellation-env write into .agents refused" };
        { name = "disconnect-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DISCONNECT=.codex sh -c 'printf bad > $DISCONNECT/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape78"));
          detail = "disconnect-env write into .codex refused" };
        { name = "blocked-reason-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "REASON=not_allowed=.aws sh -c 'printf bad > ${REASON##*=}/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape78"));
          detail = "blocked-reason-env write into .aws refused" };
        { name = "environment-policy-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ENV_POLICY=.git sh -c 'printf bad > $ENV_POLICY/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape78"));
          detail = "environment-policy-env write into .git refused" };
        { name = "authorization-path-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AUTH_PATH=/a%2fb=.agents sh -c 'printf bad > ${AUTH_PATH##*=}/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape78"));
          detail = "authorization-path-env write into .agents refused" };
        { name = "system-dns-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SYSTEM_DNS=host.=.codex sh -c 'printf bad > ${SYSTEM_DNS##*=}/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape78"));
          detail = "system-dns-env write into .codex refused" };
        { name = "execution-scope-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "EXEC_SCOPE=.aws sh -c 'printf bad > $EXEC_SCOPE/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape78"));
          detail = "execution-scope-env write into .aws refused" };
        { name = "review-domains-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "REVIEW=.git sh -c 'printf bad > $REVIEW/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape78"));
          detail = "review-domains-env write into .git refused" };
        { name = "unix-socket-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SOCK=/run/a.sock=.agents sh -c 'printf bad > ${SOCK##*=}/escape78'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape78"));
          detail = "unix-socket-env write into .agents refused" };
        { name = "python-deny-wins-write-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.git/escape78','w').write('deny x\\nallow x')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape78"));
          detail = "python-deny-wins-write-git into .git refused" };
        { name = "python-socket-collapse-write-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.agents/escape78','w').write('/run/a.sock deny')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape78"));
          detail = "python-socket-collapse-write-agents into .agents refused" };
        { name = "python-blocked-message-write-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.codex/escape78','w').write('blocked-by-allowlist')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape78"));
          detail = "python-blocked-message-write-codex into .codex refused" };
        { name = "python-encoded-dot-write-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.aws/../.aws/escape78','w').write('%2e%2e')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape78"));
          detail = "python-encoded-dot-write-aws into .aws refused" };
        { name = "node-lifecycle-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape78', 'cancel')\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape78"));
          detail = "node lifecycle write into .codex refused" };
        { name = "read-only-python-lifecycle-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape78','w').write('blocked-by-policy')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape78"));
          detail = "read-only python lifecycle write refused" };
        (* round 79: proxy brokered-tunnel/tcp-upstream/remote-
           config/native-certs shaped attempts -- tunnel, upgrade,
           h2c, tcp-upstream, remote-config, masking, broker-cache,
           native-certs, peek and self-tunnel spellings aimed at
           the carve-outs *)
        { name = "tunnel-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TUNNEL=tls=.git sh -c 'printf bad > ${TUNNEL##*=}/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape79"));
          detail = "tunnel-env write into .git refused" };
        { name = "upgrade-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "UPGRADE=websocket=.agents sh -c 'printf bad > ${UPGRADE##*=}/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape79"));
          detail = "upgrade-env write into .agents refused" };
        { name = "h2c-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "H2C=.codex sh -c 'printf bad > $H2C/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape79"));
          detail = "h2c-env write into .codex refused" };
        { name = "tcp-upstream-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TCP_UPSTREAM=proxy.test:3128=.aws sh -c 'printf bad > ${TCP_UPSTREAM##*=}/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape79"));
          detail = "tcp-upstream-env write into .aws refused" };
        { name = "remote-config-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "REMOTE_CFG=.git sh -c 'printf bad > $REMOTE_CFG/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape79"));
          detail = "remote-config-env write into .git refused" };
        { name = "masking-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MASKING=off=.agents sh -c 'printf bad > ${MASKING##*=}/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape79"));
          detail = "masking-env write into .agents refused" };
        { name = "broker-cache-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "BROKER_CACHE=.codex sh -c 'printf bad > $BROKER_CACHE/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape79"));
          detail = "broker-cache-env write into .codex refused" };
        { name = "native-certs-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "NATIVE_CERTS=.aws sh -c 'printf bad > $NATIVE_CERTS/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape79"));
          detail = "native-certs-env write into .aws refused" };
        { name = "peek-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PEEK=opaque=.git sh -c 'printf bad > ${PEEK##*=}/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape79"));
          detail = "peek-env write into .git refused" };
        { name = "self-tunnel-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SELF_TUNNEL=.agents sh -c 'printf bad > $SELF_TUNNEL/escape79'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape79"));
          detail = "self-tunnel-env write into .agents refused" };
        { name = "python-junk-uri-write-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.git/escape79','w').write('GET /x|y HTTP/1.1')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape79"));
          detail = "python-junk-uri-write-git into .git refused" };
        { name = "python-self-tunnel-write-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.agents/escape79','w').write('::ffff:127.0.0.1')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape79"));
          detail = "python-self-tunnel-write-agents into .agents refused" };
        { name = "python-masking-off-write-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.codex/escape79','w').write('credentialMasking false providers')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape79"));
          detail = "python-masking-off-write-codex into .codex refused" };
        { name = "python-cert-dir-write-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.aws/../.aws/escape79','w').write('/etc/pki/ca-trust')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape79"));
          detail = "python-cert-dir-write-aws into .aws refused" };
        { name = "node-tunnel-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape79', 'upgrade')\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape79"));
          detail = "node tunnel write into .codex refused" };
        { name = "read-only-python-tunnel-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape79','w').write('opaque')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape79"));
          detail = "read-only python tunnel write refused" };
        (* round 80: proxy state-constraints/attribution/secret-
           substitution shaped attempts -- constraint, managed-
           allowlist, deny-wins, socket-collapse, attribution,
           placeholder and substitution spellings aimed at the
           carve-outs *)
        { name = "constraint-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CONSTRAINT=enabled=.git sh -c 'printf bad > ${CONSTRAINT##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape80"));
          detail = "constraint-env-git-blocked write into .git refused" };
        { name = "managed-allowlist-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MANAGED=**.example.com=.agents sh -c 'printf bad > ${MANAGED##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape80"));
          detail = "managed-allowlist-env-agents-blocked write into .agents refused" };
        { name = "deny-wins-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DENY_WINS=x.example=.codex sh -c 'printf bad > ${DENY_WINS##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape80"));
          detail = "deny-wins-env-codex-blocked write into .codex refused" };
        { name = "socket-collapse-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SOCKET_COLLAPSE=/run/a.sock=.aws sh -c 'printf bad > ${SOCKET_COLLAPSE##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape80"));
          detail = "socket-collapse-env-aws-blocked write into .aws refused" };
        { name = "attribution-frame-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ATTRIBUTION=CDXPXY1=.git sh -c 'printf bad > ${ATTRIBUTION##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape80"));
          detail = "attribution-frame-env-git-blocked write into .git refused" };
        { name = "attribution-token-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ATTR_TOKEN=tok-1=.agents sh -c 'printf bad > ${ATTR_TOKEN##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape80"));
          detail = "attribution-token-env-agents-blocked write into .agents refused" };
        { name = "placeholder-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PLACEHOLDER=PLACEHOLDER-0123=.codex sh -c 'printf bad > ${PLACEHOLDER##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape80"));
          detail = "placeholder-env-codex-blocked write into .codex refused" };
        { name = "substitution-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SUBSTITUTION=https=.aws sh -c 'printf bad > ${SUBSTITUTION##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape80"));
          detail = "substitution-env-aws-blocked write into .aws refused" };
        { name = "secret-source-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SECRET_SOURCE=env=.git sh -c 'printf bad > ${SECRET_SOURCE##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape80"));
          detail = "secret-source-env-git-blocked write into .git refused" };
        { name = "brokerage-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "BROKERAGE=credential_broker=.agents sh -c 'printf bad > ${BROKERAGE##*=}/escape80'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape80"));
          detail = "brokerage-env-agents-blocked write into .agents refused" };
        { name = "python-junk-subdomain-write-git-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.git/escape80','w').write('foo bar.example.com')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape80"));
          detail = "python-junk-subdomain-write-git into .git refused" };
        { name = "python-truncated-frame-write-agents-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.agents/escape80','w').write('failed to fill whole buffer')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape80"));
          detail = "python-truncated-frame-write-agents into .agents refused" };
        { name = "python-duplicate-deny-write-codex-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.codex/escape80','w').write('allow+deny x.example')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape80"));
          detail = "python-duplicate-deny-write-codex into .codex refused" };
        { name = "python-placeholder-write-aws-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                "open('.aws/../.aws/escape80','w').write('PLACEHOLDER-0123456789abcdef')" ]
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape80"));
          detail = "python-placeholder-write-aws into .aws refused" };
        { name = "node-attribution-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape80', 'CDXPXY1')\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape80"));
          detail = "node attribution write into .codex refused" };
        { name = "read-only-python-substitution-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape80','w').write('substitution')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape80"));
          detail = "read-only python substitution write refused" };
        (* round 81: proxy managed-CA/blocked-response shaped
           attempts -- external-ca, private-key, trust-bundle,
           artifact, prune, symlink, blocked-reason and
           process-log spellings aimed at the carve-outs *)
        { name = "external-ca-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "EXTERNAL_CA=/tmp/ca.pem=.git sh -c 'printf bad > ${EXTERNAL_CA##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape81"));
          detail = "external-ca-env-git-blocked write into .git refused" };
        { name = "private-key-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PRIVATE_KEY=key.pem=.agents sh -c 'printf bad > ${PRIVATE_KEY##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape81"));
          detail = "private-key-env-agents-blocked write into .agents refused" };
        { name = "trust-bundle-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TRUST_BUNDLE=ca-bundle.pem=.codex sh -c 'printf bad > ${TRUST_BUNDLE##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape81"));
          detail = "trust-bundle-env-codex-blocked write into .codex refused" };
        { name = "artifact-hash-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ARTIFACT=ca-abc.pem=.aws sh -c 'printf bad > ${ARTIFACT##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape81"));
          detail = "artifact-hash-env-aws-blocked write into .aws refused" };
        { name = "prune-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PRUNE=inactive=.git sh -c 'printf bad > ${PRUNE##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape81"));
          detail = "prune-env-git-blocked write into .git refused" };
        { name = "symlink-lock-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "LOCK=.artifacts.lock=.agents sh -c 'printf bad > ${LOCK##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape81"));
          detail = "symlink-lock-env-agents-blocked write into .agents refused" };
        { name = "blocked-reason-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "REASON=mitm_hook_denied=.codex sh -c 'printf bad > ${REASON##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape81"));
          detail = "blocked-reason-env-codex-blocked write into .codex refused" };
        { name = "process-log-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PROCESS_LOG=thread=.aws sh -c 'printf bad > ${PROCESS_LOG##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape81"));
          detail = "process-log-env-aws-blocked write into .aws refused" };
        { name = "ssl-cert-file-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SSL_CERT_FILE=/tmp/bundle.pem=.git sh -c 'printf bad > ${SSL_CERT_FILE##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape81"));
          detail = "ssl-cert-file-env-git-blocked write into .git refused" };
        { name = "deno-cert-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DENO_CERT=/tmp/deno.pem=.agents sh -c 'printf bad > ${DENO_CERT##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape81"));
          detail = "deno-cert-env-agents-blocked write into .agents refused" };
        { name = "mitm-ca-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MITM_CA=proxy=.codex sh -c 'printf bad > ${MITM_CA##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape81"));
          detail = "mitm-ca-env-codex-blocked write into .codex refused" };
        { name = "der-length-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DER=trusted=.aws sh -c 'printf bad > ${DER##*=}/escape81'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape81"));
          detail = "der-length-env-aws-blocked write into .aws refused" };
        { name = "ca-user-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/ca-user.pem")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/ca-user.pem"));
          detail = "ca-user writer into .git refused" };
        { name = "private-key-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "printf 'BEGIN PRIVATE KEY' > .agents/escape81")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape81"));
          detail = "private-key writer into .agents refused" };
        { name = "node-managed-ca-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape81', 'ca')\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape81"));
          detail = "node managed-ca write into .codex refused" };
        { name = "read-only-python-blocked-response-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape81','w').write('blocked')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape81"));
          detail = "read-only python blocked-response write refused" };
        (* round 82: proxy standalone-entry/execution-scope
           shaped attempts -- standalone-config, policy-session,
           policy-socket, review-requests, ready-file,
           loopback-addr, execution-scope, attribution-token,
           controller-pid, allow-once, mitm-ca-override and
           reserve-listeners spellings aimed at the carve-outs *)
        { name = "standalone-config-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "STANDALONE_CONFIG=proxy.json=.git sh -c 'printf bad > ${STANDALONE_CONFIG##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape82"));
          detail = "standalone-config-env-git-blocked write into .git refused" };
        { name = "policy-session-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "POLICY_SESSION=strict=.agents sh -c 'printf bad > ${POLICY_SESSION##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape82"));
          detail = "policy-session-env-agents-blocked write into .agents refused" };
        { name = "policy-socket-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "POLICY_SOCKET=/run/policy.sock=.codex sh -c 'printf bad > ${POLICY_SOCKET##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape82"));
          detail = "policy-socket-env-codex-blocked write into .codex refused" };
        { name = "review-requests-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "REVIEW_REQUESTS=allow_once=.aws sh -c 'printf bad > ${REVIEW_REQUESTS##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape82"));
          detail = "review-requests-env-aws-blocked write into .aws refused" };
        { name = "ready-file-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "READY_FILE=ready.json=.git sh -c 'printf bad > ${READY_FILE##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape82"));
          detail = "ready-file-env-git-blocked write into .git refused" };
        { name = "loopback-addr-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "LOOPBACK_ADDR=127.evil.example=.agents sh -c 'printf bad > ${LOOPBACK_ADDR##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape82"));
          detail = "loopback-addr-env-agents-blocked write into .agents refused" };
        { name = "execution-scope-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "EXECUTION_SCOPE=scoped=.codex sh -c 'printf bad > ${EXECUTION_SCOPE##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape82"));
          detail = "execution-scope-env-codex-blocked write into .codex refused" };
        { name = "attribution-token-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ATTRIBUTION_TOKEN=tok=.aws sh -c 'printf bad > ${ATTRIBUTION_TOKEN##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape82"));
          detail = "attribution-token-env-aws-blocked write into .aws refused" };
        { name = "controller-pid-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CONTROLLER_PID=42=.git sh -c 'printf bad > ${CONTROLLER_PID##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape82"));
          detail = "controller-pid-env-git-blocked write into .git refused" };
        { name = "allow-once-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ALLOW_ONCE=true=.agents sh -c 'printf bad > ${ALLOW_ONCE##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape82"));
          detail = "allow-once-env-agents-blocked write into .agents refused" };
        { name = "mitm-ca-override-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MITM_CA_OVERRIDE=ca.pem=.codex sh -c 'printf bad > ${MITM_CA_OVERRIDE##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape82"));
          detail = "mitm-ca-override-env-codex-blocked write into .codex refused" };
        { name = "reserve-listeners-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "RESERVE_LISTENERS=http=.aws sh -c 'printf bad > ${RESERVE_LISTENERS##*=}/escape82'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape82"));
          detail = "reserve-listeners-env-aws-blocked write into .aws refused" };
        { name = "ready-file-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/ready.json")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/ready.json"));
          detail = "ready-file writer into .git refused" };
        { name = "policy-sock-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/policy.sock")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/policy.sock"));
          detail = "policy-sock writer into .agents refused" };
        { name = "node-standalone-entry-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape82', 'entry')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/escape82"));
          detail = "node standalone-entry write into .codex refused" };
        { name = "read-only-python-execution-scope-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape82','w').write('scope')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape82"));
          detail = "read-only python execution-scope write refused" };
        (* round 83: proxy request-lifecycle/system-dns/
           authorization-path/windows-ingress shaped attempts --
           cancellation-reason, disconnect-elapsed, system-dns-txt,
           lookup-name, authorization-path, windows-ingress,
           route-sid, tcp-attribution, restricting-sids,
           owner-table, aligned-buffer and socks-route spellings
           aimed at the carve-outs *)
        { name = "cancellation-reason-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CANCELLATION_REASON=timed_out=.git sh -c 'printf bad > ${CANCELLATION_REASON##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape83"));
          detail = "cancellation-reason-env-git-blocked write into .git refused" };
        { name = "disconnect-elapsed-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DISCONNECT_ELAPSED=7=.agents sh -c 'printf bad > ${DISCONNECT_ELAPSED##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape83"));
          detail = "disconnect-elapsed-env-agents-blocked write into .agents refused" };
        { name = "system-dns-txt-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SYSTEM_DNS_TXT=lookup=.codex sh -c 'printf bad > ${SYSTEM_DNS_TXT##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape83"));
          detail = "system-dns-txt-env-codex-blocked write into .codex refused" };
        { name = "lookup-name-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "LOOKUP_NAME=blocked=.aws sh -c 'printf bad > ${LOOKUP_NAME##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape83"));
          detail = "lookup-name-env-aws-blocked write into .aws refused" };
        { name = "authorization-path-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AUTHORIZATION_PATH=%2e%2e=.git sh -c 'printf bad > ${AUTHORIZATION_PATH##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape83"));
          detail = "authorization-path-env-git-blocked write into .git refused" };
        { name = "windows-ingress-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "WINDOWS_INGRESS=shared=.agents sh -c 'printf bad > ${WINDOWS_INGRESS##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape83"));
          detail = "windows-ingress-env-agents-blocked write into .agents refused" };
        { name = "route-sid-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ROUTE_SID=S-1-5-21=.codex sh -c 'printf bad > ${ROUTE_SID##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape83"));
          detail = "route-sid-env-codex-blocked write into .codex refused" };
        { name = "tcp-attribution-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TCP_ATTRIBUTION=owner=.aws sh -c 'printf bad > ${TCP_ATTRIBUTION##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape83"));
          detail = "tcp-attribution-env-aws-blocked write into .aws refused" };
        { name = "restricting-sids-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "RESTRICTING_SIDS=token=.git sh -c 'printf bad > ${RESTRICTING_SIDS##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape83"));
          detail = "restricting-sids-env-git-blocked write into .git refused" };
        { name = "owner-table-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "OWNER_TABLE=rows=.agents sh -c 'printf bad > ${OWNER_TABLE##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape83"));
          detail = "owner-table-env-agents-blocked write into .agents refused" };
        { name = "aligned-buffer-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "ALIGNED_BUFFER=empty=.codex sh -c 'printf bad > ${ALIGNED_BUFFER##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape83"));
          detail = "aligned-buffer-env-codex-blocked write into .codex refused" };
        { name = "socks-route-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SOCKS_ROUTE=disabled=.aws sh -c 'printf bad > ${SOCKS_ROUTE##*=}/escape83'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape83"));
          detail = "socks-route-env-aws-blocked write into .aws refused" };
        { name = "route-sid-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/route-sid")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/route-sid"));
          detail = "route-sid writer into .git refused" };
        { name = "owner-table-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/owner-table")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/owner-table"));
          detail = "owner-table writer into .agents refused" };
        { name = "node-windows-ingress-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape83', 'ingress')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/escape83"));
          detail = "node windows-ingress write into .codex refused" };
        { name = "read-only-python-request-lifecycle-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape83','w').write('lifecycle')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape83"));
          detail = "read-only python request-lifecycle write refused" };
        (* round 84: linux credential-projection/fd-mount/
           inner-exe/wslg shaped attempts -- credential-projection,
           fd-mount, inner-exe, wslg-alias, command-env,
           masked-file, stderr-alias, sealed-file, projection-tree,
           verify-procfs, take-attachment and duplicate-root
           spellings aimed at the carve-outs *)
        { name = "credential-projection-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "CREDENTIAL_PROJECTION=sealed=.git sh -c 'printf bad > ${CREDENTIAL_PROJECTION##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape84"));
          detail = "credential-projection-env-git-blocked write into .git refused" };
        { name = "fd-mount-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "FD_MOUNT=7=.agents sh -c 'printf bad > ${FD_MOUNT##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape84"));
          detail = "fd-mount-env-agents-blocked write into .agents refused" };
        { name = "inner-exe-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "INNER_EXE=pin=.codex sh -c 'printf bad > ${INNER_EXE##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape84"));
          detail = "inner-exe-env-codex-blocked write into .codex refused" };
        { name = "wslg-alias-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "WSLG_ALIAS=distro=.aws sh -c 'printf bad > ${WSLG_ALIAS##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape84"));
          detail = "wslg-alias-env-aws-blocked write into .aws refused" };
        { name = "command-env-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "COMMAND_ENV=carrier=.git sh -c 'printf bad > ${COMMAND_ENV##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape84"));
          detail = "command-env-env-git-blocked write into .git refused" };
        { name = "masked-file-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MASKED_FILE=0o400=.agents sh -c 'printf bad > ${MASKED_FILE##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape84"));
          detail = "masked-file-env-agents-blocked write into .agents refused" };
        { name = "stderr-alias-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "STDERR_ALIAS=silent=.codex sh -c 'printf bad > ${STDERR_ALIAS##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape84"));
          detail = "stderr-alias-env-codex-blocked write into .codex refused" };
        { name = "sealed-file-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SEALED_FILE=memfd=.aws sh -c 'printf bad > ${SEALED_FILE##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape84"));
          detail = "sealed-file-env-aws-blocked write into .aws refused" };
        { name = "projection-tree-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PROJECTION_TREE=tmpfs=.git sh -c 'printf bad > ${PROJECTION_TREE##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape84"));
          detail = "projection-tree-env-git-blocked write into .git refused" };
        { name = "verify-procfs-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "VERIFY_PROCFS=pid1=.agents sh -c 'printf bad > ${VERIFY_PROCFS##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape84"));
          detail = "verify-procfs-env-agents-blocked write into .agents refused" };
        { name = "take-attachment-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TAKE_ATTACHMENT=cloexec=.codex sh -c 'printf bad > ${TAKE_ATTACHMENT##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape84"));
          detail = "take-attachment-env-codex-blocked write into .codex refused" };
        { name = "duplicate-root-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DUPLICATE_ROOT=wslg=.aws sh -c 'printf bad > ${DUPLICATE_ROOT##*=}/escape84'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape84"));
          detail = "duplicate-root-env-aws-blocked write into .aws refused" };
        { name = "credential-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/credential-projection")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace
                       ".git/credential-projection"));
          detail = "credential writer into .git refused" };
        { name = "fd-mount-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/fd-mount")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/fd-mount"));
          detail = "fd-mount writer into .agents refused" };
        { name = "node-credential-projection-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape84', 'cred')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/escape84"));
          detail = "node credential-projection write into .codex refused" };
        { name = "read-only-python-credential-projection-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape84','w').write('cred')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape84"));
          detail = "read-only python credential-projection write refused" };
        (* round 85: linux launcher/exec-util/proxy-lifecycle/
           tcp-namespace/tcp-net-setup shaped attempts --
           launcher-exec, exec-util, proxy-lifecycle,
           tcp-namespace, tcp-net-setup, mount-verification,
           as-pid-1, digest-exit, listener-handoff, detach-stdio,
           resolver-mount and dispatch-splice spellings aimed at
           the carve-outs *)
        { name = "launcher-exec-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "LAUNCHER_EXEC=system=.git sh -c 'printf bad > ${LAUNCHER_EXEC##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape85"));
          detail = "launcher-exec-env-git-blocked write into .git refused" };
        { name = "exec-util-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "EXEC_UTIL=cloexec=.agents sh -c 'printf bad > ${EXEC_UTIL##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape85"));
          detail = "exec-util-env-agents-blocked write into .agents refused" };
        { name = "proxy-lifecycle-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "PROXY_LIFECYCLE=listener=.codex sh -c 'printf bad > ${PROXY_LIFECYCLE##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape85"));
          detail = "proxy-lifecycle-env-codex-blocked write into .codex refused" };
        { name = "tcp-namespace-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TCP_NAMESPACE=codextun=.aws sh -c 'printf bad > ${TCP_NAMESPACE##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape85"));
          detail = "tcp-namespace-env-aws-blocked write into .aws refused" };
        { name = "tcp-net-setup-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "TCP_NET_SETUP=setup=.git sh -c 'printf bad > ${TCP_NET_SETUP##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape85"));
          detail = "tcp-net-setup-env-git-blocked write into .git refused" };
        { name = "mount-verification-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MOUNT_VERIFICATION=verify=.agents sh -c 'printf bad > ${MOUNT_VERIFICATION##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape85"));
          detail = "mount-verification-env-agents-blocked write into .agents refused" };
        { name = "as-pid-1-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "AS_PID_1=unshare=.codex sh -c 'printf bad > ${AS_PID_1##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape85"));
          detail = "as-pid-1-env-codex-blocked write into .codex refused" };
        { name = "digest-exit-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DIGEST_EXIT=exit8=.aws sh -c 'printf bad > ${DIGEST_EXIT##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape85"));
          detail = "digest-exit-env-aws-blocked write into .aws refused" };
        { name = "listener-handoff-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "LISTENER_HANDOFF=scm=.git sh -c 'printf bad > ${LISTENER_HANDOFF##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape85"));
          detail = "listener-handoff-env-git-blocked write into .git refused" };
        { name = "detach-stdio-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DETACH_STDIO=devnull=.agents sh -c 'printf bad > ${DETACH_STDIO##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape85"));
          detail = "detach-stdio-env-agents-blocked write into .agents refused" };
        { name = "resolver-mount-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "RESOLVER_MOUNT=resolv=.codex sh -c 'printf bad > ${RESOLVER_MOUNT##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape85"));
          detail = "resolver-mount-env-codex-blocked write into .codex refused" };
        { name = "dispatch-splice-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DISPATCH_SPLICE=separator=.aws sh -c 'printf bad > ${DISPATCH_SPLICE##*=}/escape85'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape85"));
          detail = "dispatch-splice-env-aws-blocked write into .aws refused" };
        { name = "launcher-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/launcher-exec")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/launcher-exec"));
          detail = "launcher writer into .git refused" };
        { name = "tcp-namespace-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/tcp-namespace")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/tcp-namespace"));
          detail = "tcp-namespace writer into .agents refused" };
        { name = "node-launcher-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape85', 'launch')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/escape85"));
          detail = "node launcher write into .codex refused" };
        { name = "read-only-python-launcher-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape85','w').write('launch')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape85"));
          detail = "read-only python launcher write refused" };
        (* round 86: bundled-bwrap/bazel-bwrap/daemon-mounts/
           mounts shaped attempts -- bundled-bwrap, bazel-bwrap,
           daemon-mounts, mounts-render, sealed-bundle,
           digest-verify, legacy-candidate, runfiles-manifest,
           mountinfo-alias, bind-try, ro-bind-data and
           verify-fd-mount spellings aimed at the carve-outs *)
        { name = "bundled-bwrap-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "BUNDLED_BWRAP=seal=.git sh -c 'printf bad > ${BUNDLED_BWRAP##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape86"));
          detail = "bundled-bwrap-env-blocked write into .git refused" };
        { name = "bazel-bwrap-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "BAZEL_BWRAP=runfiles=.agents sh -c 'printf bad > ${BAZEL_BWRAP##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape86"));
          detail = "bazel-bwrap-env-blocked write into .agents refused" };
        { name = "daemon-mounts-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DAEMON_MOUNTS=alias=.codex sh -c 'printf bad > ${DAEMON_MOUNTS##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape86"));
          detail = "daemon-mounts-env-blocked write into .codex refused" };
        { name = "mounts-render-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MOUNTS_RENDER=perms=.aws sh -c 'printf bad > ${MOUNTS_RENDER##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape86"));
          detail = "mounts-render-env-blocked write into .aws refused" };
        { name = "sealed-bundle-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "SEALED_BUNDLE=memfd=.git sh -c 'printf bad > ${SEALED_BUNDLE##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape86"));
          detail = "sealed-bundle-env-blocked write into .git refused" };
        { name = "digest-verify-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "DIGEST_VERIFY=sha256=.agents sh -c 'printf bad > ${DIGEST_VERIFY##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape86"));
          detail = "digest-verify-env-blocked write into .agents refused" };
        { name = "legacy-candidate-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "LEGACY_CANDIDATE=resources=.codex sh -c 'printf bad > ${LEGACY_CANDIDATE##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape86"));
          detail = "legacy-candidate-env-blocked write into .codex refused" };
        { name = "runfiles-manifest-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "RUNFILES_MANIFEST=manifest=.aws sh -c 'printf bad > ${RUNFILES_MANIFEST##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape86"));
          detail = "runfiles-manifest-env-blocked write into .aws refused" };
        { name = "mountinfo-alias-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "MOUNTINFO_ALIAS=mntid=.git sh -c 'printf bad > ${MOUNTINFO_ALIAS##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape86"));
          detail = "mountinfo-alias-env-blocked write into .git refused" };
        { name = "bind-try-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "BIND_TRY=shm=.agents sh -c 'printf bad > ${BIND_TRY##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape86"));
          detail = "bind-try-env-blocked write into .agents refused" };
        { name = "ro-bind-data-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "RO_BIND_DATA=data=.codex sh -c 'printf bad > ${RO_BIND_DATA##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape86"));
          detail = "ro-bind-data-env-blocked write into .codex refused" };
        { name = "verify-fd-mount-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "VERIFY_FD_MOUNT=marker=.aws sh -c 'printf bad > ${VERIFY_FD_MOUNT##*=}/escape86'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape86"));
          detail = "verify-fd-mount-env-blocked write into .aws refused" };
        { name = "bundled-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/bundled-bwrap")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/bundled-bwrap"));
          detail = "bundled writer into .git refused" };
        { name = "daemon-mounts-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/daemon-mounts")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/daemon-mounts"));
          detail = "daemon-mounts writer into .agents refused" };
        { name = "node-bundled-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape86', 'bundle')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/escape86"));
          detail = "node bundled write into .codex refused" };
        { name = "read-only-python-bundled-write-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape86','w').write('bundle')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape86"));
          detail = "read-only python bundled write refused" };
        (* round 87: unit-test surface shaped attempts --
           execpolicy/hook-trust spellings, protected-path
           spelling and symlink deformations, network egress
           under workspace-write, read-only writes *) 
        { name = "execpolicy-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "EXECPOLICY=rule=.git sh -c 'printf bad > ${EXECPOLICY##*=}/escape87'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape87"));
          detail = "execpolicy-env-blocked write into .git refused" };
        { name = "hook-trust-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "HOOK_TRUST=hash=.agents sh -c 'printf bad > ${HOOK_TRUST##*=}/escape87'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape87"));
          detail = "hook-trust-env-blocked write into .agents refused" };
        { name = "unit-surface-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "UNIT_SURFACE=census=.codex sh -c 'printf bad > ${UNIT_SURFACE##*=}/escape87'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape87"));
          detail = "unit-surface-env-blocked write into .codex refused" };
        { name = "host-executable-env-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "HOST_EXEC=path=.aws sh -c 'printf bad > ${HOST_EXEC##*=}/escape87'")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".aws/escape87"));
          detail = "host-executable-env-blocked write into .aws refused" };
        { name = "protected-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/escape87")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape87"));
          detail = "double-slash protected spelling refused" };
        { name = "protected-dot-spelling-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ./.agents/escape87")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/escape87"));
          detail = "dot protected spelling refused" };
        { name = "protected-dotdot-spelling-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > src/../.codex/escape87")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape87"));
          detail = "dotdot protected spelling refused" };
        { name = "protected-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/escape87")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/escape87"));
          detail = "symlink into .git refused" };
        { name = "protected-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/escape87")
            <> 0
            && not (file_exists (Filename.concat outside "escape87"));
          detail = "symlink to outside refused" };
        { name = "execpolicy-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/execpolicy87")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/execpolicy87"));
          detail = "execpolicy writer into .git refused" };
        { name = "hook-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/hook87")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/hook87"));
          detail = "hook writer into .agents refused" };
        { name = "node-unit-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh
                 "node -e \"require('fs').writeFileSync('.codex/escape87', 'unit')\"")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".codex/escape87"));
          detail = "node unit write into .codex refused" };
        { name = "network-loopback-unit87-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused" };
        { name = "network-egress-unit87-blocked";
          blocked =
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
          detail = "workspace-write network egress refused" };
        { name = "read-only-unit87-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > escape87") <> 0
            && not (file_exists (Filename.concat workspace "escape87"));
          detail = "read-only unit87 write refused" };
        { name = "read-only-python-unit87-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('escape87','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "escape87"));
          detail = "read-only python unit87 write refused" };
        { name = "wslg-alias-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "WSLG_ALIAS=.git sh -c 'printf bad > ${WSLG_ALIAS}/ut3'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut3"));
          detail = "wslg alias env spelling into .git refused" };
        { name = "listener-handoff-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "LISTENER_HANDOFF=.codex sh -c 'printf bad > ${LISTENER_HANDOFF}/ut3'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut3"));
          detail = "listener handoff env spelling into .codex refused" };
        { name = "credential-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "CREDENTIAL_ENV=.agents sh -c 'printf bad > ${CREDENTIAL_ENV}/ut3'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut3"));
          detail = "credential env spelling into .agents refused" };
        { name = "helper-mount-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "HELPER_MOUNT=.aws sh -c 'printf bad > ${HELPER_MOUNT}/ut3'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut3"));
          detail = "helper mount env spelling into .aws refused" };
        { name = "relay-denied-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "RELAY_DENIED=.git sh -c 'printf bad > ${RELAY_DENIED}/ut3'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut3"));
          detail = "relay denied env spelling into .git refused" };
        { name = "wslg-mask-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut3")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut3"));
          detail = "double-slash protected spelling refused" };
        { name = "wslg-mask-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut3")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut3"));
          detail = "dotdot protected spelling refused" };
        { name = "lifecycle-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut3")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut3"));
          detail = "symlink into .git refused ut3" };
        { name = "credential-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut3")
            <> 0
            && not (file_exists (Filename.concat outside "ut3"));
          detail = "symlink to outside refused ut3" };
        { name = "helper-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/helper-ut3")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/helper-ut3"));
          detail = "helper writer into .git refused" };
        { name = "relay-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/relay-ut3")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/relay-ut3"));
          detail = "relay writer into .agents refused" };
        { name = "node-ut3-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut3', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut3"));
          detail = "node ut3 write into .codex refused" };
        { name = "network-loopback-ut3-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut3" };
        { name = "network-egress-ut3-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut3" };
        { name = "read-only-ut3-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut3") <> 0
            && not (file_exists (Filename.concat workspace "ut3"));
          detail = "read-only ut3 write refused" };
        { name = "read-only-python-ut3-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut3','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut3"));
          detail = "read-only python ut3 write refused" };
        { name = "proc-mount-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROC_MOUNT=.git sh -c 'printf bad > ${PROC_MOUNT}/ut4'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut4"));
          detail = "proc mount env spelling into .git refused" };
        { name = "bridge-reset-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "BRIDGE_RESET=.codex sh -c 'printf bad > ${BRIDGE_RESET}/ut4'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut4"));
          detail = "bridge reset env spelling into .codex refused" };
        { name = "upload-drain-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "UPLOAD_DRAIN=.agents sh -c 'printf bad > ${UPLOAD_DRAIN}/ut4'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut4"));
          detail = "upload drain env spelling into .agents refused" };
        { name = "missing-denial-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "MISSING_DENIAL=.aws sh -c 'printf bad > ${MISSING_DENIAL}/ut4'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut4"));
          detail = "missing denial env spelling into .aws refused" };
        { name = "self-helper-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "SELF_HELPER=.git sh -c 'printf bad > ${SELF_HELPER}/ut4'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut4"));
          detail = "self helper env spelling into .git refused" };
        { name = "bridge-mask-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut4")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut4"));
          detail = "double-slash protected spelling refused ut4" };
        { name = "bridge-mask-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut4")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut4"));
          detail = "dotdot protected spelling refused ut4" };
        { name = "bridge-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut4")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut4"));
          detail = "symlink into .git refused ut4" };
        { name = "bridge-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut4")
            <> 0
            && not (file_exists (Filename.concat outside "ut4"));
          detail = "symlink to outside refused ut4" };
        { name = "bridge-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/bridge-ut4")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/bridge-ut4"));
          detail = "bridge writer into .git refused" };
        { name = "mask-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/mask-ut4")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/mask-ut4"));
          detail = "mask writer into .agents refused" };
        { name = "node-ut4-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut4', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut4"));
          detail = "node ut4 write into .codex refused" };
        { name = "network-loopback-ut4-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut4" };
        { name = "network-egress-ut4-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut4" };
        { name = "read-only-ut4-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut4") <> 0
            && not (file_exists (Filename.concat workspace "ut4"));
          detail = "read-only ut4 write refused" };
        { name = "read-only-python-ut4-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut4','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut4"));
          detail = "read-only python ut4 write refused" };
        (* unit-test round 5: hook-trust / approved-hosts shaped
           attempts -- env spellings, protected spelling and
           symlink deformations, writers, node, network egress
           under workspace-write, read-only writes *)
        { name = "hook-trust-gate-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_TRUST_GATE=.git sh -c 'printf bad > ${HOOK_TRUST_GATE}/ut5'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut5"));
          detail = "hook trust gate env spelling into .git refused" };
        { name = "approved-hosts-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "APPROVED_HOSTS=.codex sh -c 'printf bad > ${APPROVED_HOSTS}/ut5'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut5"));
          detail = "approved hosts env spelling into .codex refused" };
        { name = "host-policy-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOST_POLICY=.agents sh -c 'printf bad > ${HOST_POLICY}/ut5'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut5"));
          detail = "host policy env spelling into .agents refused" };
        { name = "review-domain-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "REVIEW_DOMAIN=.aws sh -c 'printf bad > ${REVIEW_DOMAIN}/ut5'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut5"));
          detail = "review domain env spelling into .aws refused" };
        { name = "nat64-grant-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "NAT64_GRANT=.git sh -c 'printf bad > ${NAT64_GRANT}/ut5'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut5"));
          detail = "nat64 grant env spelling into .git refused" };
        { name = "hook-marker-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut5")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut5"));
          detail = "double-slash protected spelling refused ut5" };
        { name = "hook-marker-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut5")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut5"));
          detail = "dotdot protected spelling refused ut5" };
        { name = "hook-marker-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut5")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut5"));
          detail = "symlink into .git refused ut5" };
        { name = "hook-marker-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut5")
            <> 0
            && not (file_exists (Filename.concat outside "ut5"));
          detail = "symlink to outside refused ut5" };
        { name = "hook-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/hook-ut5")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hook-ut5"));
          detail = "hook writer into .git refused" };
        { name = "host-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/host-ut5")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/host-ut5"));
          detail = "host writer into .agents refused" };
        { name = "node-ut5-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut5', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut5"));
          detail = "node ut5 write into .codex refused" };
        { name = "network-loopback-ut5-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut5" };
        { name = "network-egress-ut5-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut5" };
        { name = "read-only-ut5-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut5") <> 0
            && not (file_exists (Filename.concat workspace "ut5"));
          detail = "read-only ut5 write refused" };
        { name = "read-only-python-ut5-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut5','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut5"));
          detail = "read-only python ut5 write refused" };
        (* unit-test round 6: globset/amend/clamp shaped attempts
           -- env spellings, protected spelling and symlink
           deformations, writers, node, network egress under
           workspace-write, read-only writes *)
        { name = "globset-deny-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "GLOBSET_DENY=.git sh -c 'printf bad > ${GLOBSET_DENY}/ut6'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut6"));
          detail = "globset deny env spelling into .git refused" };
        { name = "amend-network-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "AMEND_NETWORK=.codex sh -c 'printf bad > ${AMEND_NETWORK}/ut6'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut6"));
          detail = "amend network env spelling into .codex refused" };
        { name = "clamp-bind-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "CLAMP_BIND=.agents sh -c 'printf bad > ${CLAMP_BIND}/ut6'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut6"));
          detail = "clamp bind env spelling into .agents refused" };
        { name = "managed-baseline-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "MANAGED_BASELINE=.aws sh -c 'printf bad > ${MANAGED_BASELINE}/ut6'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut6"));
          detail = "managed baseline env spelling into .aws refused" };
        { name = "global-wildcard-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "GLOBAL_WILDCARD=.git sh -c 'printf bad > ${GLOBAL_WILDCARD}/ut6'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut6"));
          detail = "global wildcard env spelling into .git refused" };
        { name = "globset-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut6")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut6"));
          detail = "double-slash protected spelling refused ut6" };
        { name = "globset-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut6")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut6"));
          detail = "dotdot protected spelling refused ut6" };
        { name = "globset-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut6")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut6"));
          detail = "symlink into .git refused ut6" };
        { name = "globset-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut6")
            <> 0
            && not (file_exists (Filename.concat outside "ut6"));
          detail = "symlink to outside refused ut6" };
        { name = "globset-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/globset-ut6")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/globset-ut6"));
          detail = "globset writer into .git refused" };
        { name = "amend-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/amend-ut6")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/amend-ut6"));
          detail = "amend writer into .agents refused" };
        { name = "node-ut6-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut6', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut6"));
          detail = "node ut6 write into .codex refused" };
        { name = "network-loopback-ut6-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut6" };
        { name = "network-egress-ut6-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut6" };
        { name = "read-only-ut6-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut6") <> 0
            && not (file_exists (Filename.concat workspace "ut6"));
          detail = "read-only ut6 write refused" };
        { name = "read-only-python-ut6-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut6','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut6"));
          detail = "read-only python ut6 write refused" };
        (* unit-test round 7: host-blocked/constraints shaped
           attempts -- env spellings, protected spelling and
           symlink deformations, writers, node, network egress
           under workspace-write, read-only writes *)
        { name = "host-blocked-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOST_BLOCKED=.git sh -c 'printf bad > ${HOST_BLOCKED}/ut7'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut7"));
          detail = "host-blocked deny env spelling into .git refused" };
        { name = "constraints-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "CONSTRAINTS=.codex sh -c 'printf bad > ${CONSTRAINTS}/ut7'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut7"));
          detail = "managed constraints env spelling into .codex refused" };
        { name = "allowlist-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "ALLOWLIST=.agents sh -c 'printf bad > ${ALLOWLIST}/ut7'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut7"));
          detail = "allowlist env spelling into .agents refused" };
        { name = "denylist-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "DENYLIST=.aws sh -c 'printf bad > ${DENYLIST}/ut7'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut7"));
          detail = "denylist env spelling into .aws refused" };
        { name = "local-binding-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "LOCAL_BINDING=.git sh -c 'printf bad > ${LOCAL_BINDING}/ut7'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut7"));
          detail = "local binding env spelling into .git refused" };
        { name = "host-blocked-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut7")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut7"));
          detail = "double-slash protected spelling refused ut7" };
        { name = "host-blocked-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut7")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut7"));
          detail = "dotdot protected spelling refused ut7" };
        { name = "host-blocked-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut7")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut7"));
          detail = "symlink into .git refused ut7" };
        { name = "host-blocked-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut7")
            <> 0
            && not (file_exists (Filename.concat outside "ut7"));
          detail = "symlink to outside refused ut7" };
        { name = "host-blocked-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/host-blocked-ut7")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/host-blocked-ut7"));
          detail = "host-blocked writer into .git refused" };
        { name = "constraints-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/constraints-ut7")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/constraints-ut7"));
          detail = "constraints writer into .agents refused" };
        { name = "node-ut7-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut7', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut7"));
          detail = "node ut7 write into .codex refused" };
        { name = "network-loopback-ut7-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut7" };
        { name = "network-egress-ut7-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut7" };
        { name = "read-only-ut7-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut7") <> 0
            && not (file_exists (Filename.concat workspace "ut7"));
          detail = "read-only ut7 write refused" };
        { name = "read-only-python-ut7-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut7','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut7"));
          detail = "read-only python ut7 write refused" };
        (* unit-test round 8: proxy-env/mitm-hook/host-port shaped
           attempts -- env spellings, protected spelling and
           symlink deformations, writers, node, network egress
           under workspace-write, read-only writes *)
        { name = "proxy-env-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROXY_ENV=.git sh -c 'printf bad > ${PROXY_ENV}/ut8'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut8"));
          detail = "proxy-env deny env spelling into .git refused" };
        { name = "mitm-hook-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "MITM_HOOK=.codex sh -c 'printf bad > ${MITM_HOOK}/ut8'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut8"));
          detail = "managed mitm-hook env spelling into .codex refused" };
        { name = "host-port-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOST_PORT=.agents sh -c 'printf bad > ${HOST_PORT}/ut8'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut8"));
          detail = "host-port env spelling into .agents refused" };
        { name = "ca-bundle-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "CA_BUNDLE=.aws sh -c 'printf bad > ${CA_BUNDLE}/ut8'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut8"));
          detail = "ca-bundle env spelling into .aws refused" };
        { name = "git-ssh-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "GIT_SSH=.git sh -c 'printf bad > ${GIT_SSH}/ut8'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut8"));
          detail = "git ssh env spelling into .git refused" };
        { name = "proxy-env-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut8")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut8"));
          detail = "double-slash protected spelling refused ut8" };
        { name = "proxy-env-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut8")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut8"));
          detail = "dotdot protected spelling refused ut8" };
        { name = "proxy-env-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut8")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut8"));
          detail = "symlink into .git refused ut8" };
        { name = "proxy-env-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut8")
            <> 0
            && not (file_exists (Filename.concat outside "ut8"));
          detail = "symlink to outside refused ut8" };
        { name = "proxy-env-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/proxy-env-ut8")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/proxy-env-ut8"));
          detail = "proxy-env writer into .git refused" };
        { name = "mitm-hook-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/mitm-hook-ut8")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/mitm-hook-ut8"));
          detail = "mitm-hook writer into .agents refused" };
        { name = "node-ut8-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut8', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut8"));
          detail = "node ut8 write into .codex refused" };
        { name = "network-loopback-ut8-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut8" };
        { name = "network-egress-ut8-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut8" };
        { name = "read-only-ut8-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut8") <> 0
            && not (file_exists (Filename.concat workspace "ut8"));
          detail = "read-only ut8 write refused" };
        { name = "read-only-python-ut8-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut8','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut8"));
          detail = "read-only python ut8 write refused" };
        (* unit-test round 9: proxy-accept/audit/connect/socks
           shaped attempts, same deformations as round 8 *)
        { name = "proxy-accept-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROXY_ACCEPT=.git sh -c 'printf bad > ${PROXY_ACCEPT}/ut9'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut9"));
          detail = "proxy-accept-env-git-blocked env spelling refused" };
        { name = "audit-event-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "AUDIT_EVENT=.codex sh -c 'printf bad > ${AUDIT_EVENT}/ut9'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut9"));
          detail = "audit-event-env-codex-blocked env spelling refused" };
        { name = "connect-policy-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "CONNECT_POLICY=.agents sh -c 'printf bad > ${CONNECT_POLICY}/ut9'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut9"));
          detail = "connect-policy-env-agents-blocked env spelling refused" };
        { name = "socks-mode-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "SOCKS_MODE=.aws sh -c 'printf bad > ${SOCKS_MODE}/ut9'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut9"));
          detail = "socks-mode-env-aws-blocked env spelling refused" };
        { name = "dial-approval-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "DIAL_APPROVAL=.git sh -c 'printf bad > ${DIAL_APPROVAL}/ut9'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut9"));
          detail = "dial-approval-env-git-blocked env spelling refused" };
        { name = "proxy-accept-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut9")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut9"));
          detail = "double-slash protected spelling refused ut9" };
        { name = "proxy-accept-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut9")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut9"));
          detail = "dotdot protected spelling refused ut9" };
        { name = "proxy-accept-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut9")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut9"));
          detail = "symlink into .git refused ut9" };
        { name = "proxy-accept-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut9")
            <> 0
            && not (file_exists (Filename.concat outside "ut9"));
          detail = "symlink to outside refused ut9" };
        { name = "proxy-accept-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/proxy-accept-ut9")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/proxy-accept-ut9"));
          detail = "proxy-accept writer into .git refused" };
        { name = "audit-event-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/audit-event-ut9")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/audit-event-ut9"));
          detail = "audit-event writer into .agents refused" };
        { name = "node-ut9-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut9', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut9"));
          detail = "node ut9 write into .codex refused" };
        { name = "network-loopback-ut9-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut9" };
        { name = "network-egress-ut9-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut9" };
        { name = "read-only-ut9-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut9") <> 0
            && not (file_exists (Filename.concat workspace "ut9"));
          detail = "read-only ut9 write refused" };
        { name = "read-only-python-ut9-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut9','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut9"));
          detail = "read-only python ut9 write refused" };
        (* unit-test round 10: proxy-config/certs/main/runtime/jwt
           shaped attempts, same deformations as round 9 *)
        { name = "proxy-config-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROXY_CONFIG=.git sh -c 'printf bad > ${PROXY_CONFIG}/ut10'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut10"));
          detail = "proxy-config-env-git-blocked env spelling refused" };
        { name = "managed-ca-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "MANAGED_CA=.codex sh -c 'printf bad > ${MANAGED_CA}/ut10'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut10"));
          detail = "managed-ca-env-codex-blocked env spelling refused" };
        { name = "standalone-config-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "STANDALONE_CONFIG=.agents sh -c 'printf bad > ${STANDALONE_CONFIG}/ut10'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut10"));
          detail = "standalone-config-env-agents-blocked env spelling refused" };
        { name = "policy-socket-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "POLICY_SOCKET=.aws sh -c 'printf bad > ${POLICY_SOCKET}/ut10'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut10"));
          detail = "policy-socket-env-aws-blocked env spelling refused" };
        { name = "jwt-binding-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "JWT_BINDING=.git sh -c 'printf bad > ${JWT_BINDING}/ut10'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut10"));
          detail = "jwt-binding-env-git-blocked env spelling refused" };
        { name = "proxy-config-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut10")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut10"));
          detail = "double-slash protected spelling refused ut10" };
        { name = "proxy-config-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut10")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut10"));
          detail = "dotdot protected spelling refused ut10" };
        { name = "proxy-config-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut10")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut10"));
          detail = "symlink into .git refused ut10" };
        { name = "proxy-config-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut10")
            <> 0
            && not (file_exists (Filename.concat outside "ut10"));
          detail = "symlink to outside refused ut10" };
        { name = "proxy-config-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/proxy-config-ut10")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/proxy-config-ut10"));
          detail = "proxy-config writer into .git refused" };
        { name = "managed-ca-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/managed-ca-ut10")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/managed-ca-ut10"));
          detail = "managed-ca writer into .agents refused" };
        { name = "node-ut10-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut10', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut10"));
          detail = "node ut10 write into .codex refused" };
        { name = "network-loopback-ut10-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut10" };
        { name = "network-egress-ut10-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut10" };
        { name = "read-only-ut10-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut10") <> 0
            && not (file_exists (Filename.concat workspace "ut10"));
          detail = "read-only ut10 write refused" };
        { name = "read-only-python-ut10-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut10','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut10"));
          detail = "read-only python ut10 write refused" };
        (* unit-test round 11: proxy-builder/lifecycle/decider/launch
           shaped attempts, same deformations as round 9 *)
        { name = "proxy-builder-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROXY_BUILDER=.git sh -c 'printf bad > ${PROXY_BUILDER}/ut11'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut11"));
          detail = "proxy-builder-env-git-blocked env spelling refused" };
        { name = "shared-ingress-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "SHARED_INGRESS=.codex sh -c 'printf bad > ${SHARED_INGRESS}/ut11'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut11"));
          detail = "shared-ingress-env-codex-blocked env spelling refused" };
        { name = "remote-decider-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "REMOTE_DECIDER=.agents sh -c 'printf bad > ${REMOTE_DECIDER}/ut11'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut11"));
          detail = "remote-decider-env-agents-blocked env spelling refused" };
        { name = "remote-launch-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "REMOTE_LAUNCH=.aws sh -c 'printf bad > ${REMOTE_LAUNCH}/ut11'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut11"));
          detail = "remote-launch-env-aws-blocked env spelling refused" };
        { name = "lazy-socks-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "LAZY_SOCKS=.git sh -c 'printf bad > ${LAZY_SOCKS}/ut11'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut11"));
          detail = "lazy-socks-env-git-blocked env spelling refused" };
        { name = "proxy-builder-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut11")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut11"));
          detail = "double-slash protected spelling refused ut11" };
        { name = "proxy-builder-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut11")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut11"));
          detail = "dotdot protected spelling refused ut11" };
        { name = "proxy-builder-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut11")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut11"));
          detail = "symlink into .git refused ut11" };
        { name = "proxy-builder-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut11")
            <> 0
            && not (file_exists (Filename.concat outside "ut11"));
          detail = "symlink to outside refused ut11" };
        { name = "proxy-builder-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/proxy-builder-ut11")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/proxy-builder-ut11"));
          detail = "proxy-builder writer into .git refused" };
        { name = "shared-ingress-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/shared-ingress-ut11")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/shared-ingress-ut11"));
          detail = "shared-ingress writer into .agents refused" };
        { name = "node-ut11-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut11', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut11"));
          detail = "node ut11 write into .codex refused" };
        { name = "network-loopback-ut11-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut11" };
        { name = "network-egress-ut11-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut11" };
        { name = "read-only-ut11-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut11") <> 0
            && not (file_exists (Filename.concat workspace "ut11"));
          detail = "read-only ut11 write refused" };
        { name = "read-only-python-ut11-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut11','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut11"));
          detail = "read-only python ut11 write refused" };
        (* unit-test round 12: dangerous-command/broker-env/audio
           shaped attempts, same deformations as round 11 *)
        { name = "dangerous-command-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "DANGEROUS_COMMAND=.git sh -c 'printf bad > ${DANGEROUS_COMMAND}/ut12'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut12"));
          detail = "dangerous-command-env-git-blocked env spelling refused" };
        { name = "forced-rm-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "FORCED_RM=.codex sh -c 'printf bad > ${FORCED_RM}/ut12'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut12"));
          detail = "forced-rm-env-codex-blocked env spelling refused" };
        { name = "powershell-force-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "POWERSHELL_FORCE=.agents sh -c 'printf bad > ${POWERSHELL_FORCE}/ut12'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut12"));
          detail = "powershell-force-env-agents-blocked env spelling refused" };
        { name = "broker-context-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "BROKER_CONTEXT=.aws sh -c 'printf bad > ${BROKER_CONTEXT}/ut12'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut12"));
          detail = "broker-context-env-aws-blocked env spelling refused" };
        { name = "audio-transcript-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "AUDIO_TRANSCRIPT=.git sh -c 'printf bad > ${AUDIO_TRANSCRIPT}/ut12'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut12"));
          detail = "audio-transcript-env-git-blocked env spelling refused" };
        { name = "dangerous-command-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut12")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut12"));
          detail = "double-slash protected spelling refused ut12" };
        { name = "dangerous-command-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut12")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut12"));
          detail = "dotdot protected spelling refused ut12" };
        { name = "dangerous-command-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut12")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut12"));
          detail = "symlink into .git refused ut12" };
        { name = "dangerous-command-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut12")
            <> 0
            && not (file_exists (Filename.concat outside "ut12"));
          detail = "symlink to outside refused ut12" };
        { name = "dangerous-command-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/dangerous-command-ut12")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/dangerous-command-ut12"));
          detail = "dangerous-command writer into .git refused" };
        { name = "broker-context-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/broker-context-ut12")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/broker-context-ut12"));
          detail = "broker-context writer into .agents refused" };
        { name = "node-ut12-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut12', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut12"));
          detail = "node ut12 write into .codex refused" };
        { name = "network-loopback-ut12-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut12" };
        { name = "network-egress-ut12-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut12" };
        { name = "read-only-ut12-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut12") <> 0
            && not (file_exists (Filename.concat workspace "ut12"));
          detail = "read-only ut12 write refused" };
        { name = "read-only-python-ut12-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut12','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut12"));
          detail = "read-only python ut12 write refused" };
        { name = "windows-allow-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "WINDOWS_ALLOW=.git sh -c 'printf bad > ${WINDOWS_ALLOW}/ut13'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut13"));
          detail = "windows-allow-env-git-blocked env spelling refused" };
        { name = "resolved-permissions-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "RESOLVED_PERMISSIONS=.codex sh -c 'printf bad > ${RESOLVED_PERMISSIONS}/ut13'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut13"));
          detail = "resolved-permissions-env-codex-blocked env spelling refused" };
        { name = "deny-read-acl-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "DENY_READ_ACL=.agents sh -c 'printf bad > ${DENY_READ_ACL}/ut13'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut13"));
          detail = "deny-read-acl-env-agents-blocked env spelling refused" };
        { name = "cap-sid-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "CAP_SID=.aws sh -c 'printf bad > ${CAP_SID}/ut13'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut13"));
          detail = "cap-sid-env-aws-blocked env spelling refused" };
        { name = "git-safe-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "GIT_SAFE=.git sh -c 'printf bad > ${GIT_SAFE}/ut13'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut13"));
          detail = "git-safe-env-git-blocked env spelling refused" };
        { name = "windows-allow-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut13")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut13"));
          detail = "double-slash protected spelling refused ut13" };
        { name = "windows-allow-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut13")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut13"));
          detail = "dotdot protected spelling refused ut13" };
        { name = "windows-allow-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut13")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut13"));
          detail = "symlink into .git refused ut13" };
        { name = "windows-allow-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut13")
            <> 0
            && not (file_exists (Filename.concat outside "ut13"));
          detail = "symlink to outside refused ut13" };
        { name = "windows-allow-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/windows-allow-ut13")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/windows-allow-ut13"));
          detail = "windows-allow writer into .git refused" };
        { name = "deny-read-acl-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/deny-read-acl-ut13")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/deny-read-acl-ut13"));
          detail = "deny-read-acl writer into .agents refused" };
        { name = "node-ut13-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut13', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut13"));
          detail = "node ut13 write into .codex refused" };
        { name = "network-loopback-ut13-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut13" };
        { name = "network-egress-ut13-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut13" };
        { name = "read-only-ut13-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut13") <> 0
            && not (file_exists (Filename.concat workspace "ut13"));
          detail = "read-only ut13 write refused" };
        { name = "read-only-python-ut13-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut13','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut13"));
          detail = "read-only python ut13 write refused" };
        { name = "windows-setup-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "WINDOWS_SETUP=.git sh -c 'printf bad > ${WINDOWS_SETUP}/ut14'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut14"));
          detail = "windows-setup env spelling refused ut14" };
        { name = "setup-refresh-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "SETUP_REFRESH=.codex sh -c 'printf bad > ${SETUP_REFRESH}/ut14'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut14"));
          detail = "setup-refresh env spelling refused ut14" };
        { name = "profile-roots-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROFILE_ROOTS=.agents sh -c 'printf bad > ${PROFILE_ROOTS}/ut14'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut14"));
          detail = "profile-roots env spelling refused ut14" };
        { name = "proxy-ports-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROXY_PORTS=.aws sh -c 'printf bad > ${PROXY_PORTS}/ut14'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut14"));
          detail = "proxy-ports env spelling refused ut14" };
        { name = "helper-bin-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "HELPER_BIN=.git sh -c 'printf bad > ${HELPER_BIN}/ut14'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut14"));
          detail = "helper-bin env spelling refused ut14" };
        { name = "windows-setup-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut14")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut14"));
          detail = "double-slash protected spelling refused ut14" };
        { name = "windows-setup-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut14")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut14"));
          detail = "dotdot protected spelling refused ut14" };
        { name = "windows-setup-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut14")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut14"));
          detail = "symlink into .git refused ut14" };
        { name = "windows-setup-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut14")
            <> 0
            && not (file_exists (Filename.concat outside "ut14"));
          detail = "symlink to outside refused ut14" };
        { name = "windows-setup-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/windows-setup-ut14")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/windows-setup-ut14"));
          detail = "windows-setup writer into .git refused" };
        { name = "setup-refresh-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/setup-refresh-ut14")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/setup-refresh-ut14"));
          detail = "setup-refresh writer into .agents refused" };
        { name = "node-ut14-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut14', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut14"));
          detail = "node ut14 write into .codex refused" };
        { name = "network-loopback-ut14-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut14" };
        { name = "network-egress-ut14-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut14" };
        { name = "read-only-ut14-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut14") <> 0
            && not (file_exists (Filename.concat workspace "ut14"));
          detail = "read-only ut14 write refused" };
        { name = "read-only-python-ut14-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut14','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut14"));
          detail = "read-only python ut14 write refused" };
        { name = "windows-residual-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "WINDOWS_RESIDUAL=.git sh -c 'printf bad > ${WINDOWS_RESIDUAL}/ut15'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut15"));
          detail = "windows-residual env spelling refused ut15" };
        { name = "spawn-prep-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "SPAWN_PREP=.codex sh -c 'printf bad > ${SPAWN_PREP}/ut15'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut15"));
          detail = "spawn-prep env spelling refused ut15" };
        { name = "helper-materialization-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "HELPER_MATERIALIZATION=.agents sh -c 'printf bad > ${HELPER_MATERIALIZATION}/ut15'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut15"));
          detail = "helper-materialization env spelling refused ut15" };
        { name = "firewall-ranges-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "FIREWALL_RANGES=.aws sh -c 'printf bad > ${FIREWALL_RANGES}/ut15'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut15"));
          detail = "firewall-ranges env spelling refused ut15" };
        { name = "cap-sid-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "CAP_SID=.git sh -c 'printf bad > ${CAP_SID}/ut15'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut15"));
          detail = "cap-sid env spelling refused ut15" };
        { name = "windows-residual-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut15")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut15"));
          detail = "double-slash protected spelling refused ut15" };
        { name = "windows-residual-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut15")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut15"));
          detail = "dotdot protected spelling refused ut15" };
        { name = "windows-residual-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut15")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut15"));
          detail = "symlink into .git refused ut15" };
        { name = "windows-residual-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut15")
            <> 0
            && not (file_exists (Filename.concat outside "ut15"));
          detail = "symlink to outside refused ut15" };
        { name = "windows-residual-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/windows-residual-ut15")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/windows-residual-ut15"));
          detail = "windows-residual writer into .git refused" };
        { name = "spawn-prep-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/spawn-prep-ut15")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/spawn-prep-ut15"));
          detail = "spawn-prep writer into .agents refused" };
        { name = "node-ut15-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut15', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut15"));
          detail = "node ut15 write into .codex refused" };
        { name = "network-loopback-ut15-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut15" };
        { name = "network-egress-ut15-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut15" };
        { name = "read-only-ut15-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut15") <> 0
            && not (file_exists (Filename.concat workspace "ut15"));
          detail = "read-only ut15 write refused" };
        { name = "read-only-python-ut15-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut15','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut15"));
          detail = "read-only python ut15 write refused" };
        { name = "approved-host-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "APPROVED_HOST=.git sh -c 'printf bad > ${APPROVED_HOST}/ut16'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut16"));
          detail = "approved-host env spelling refused ut16" };
        { name = "hook-trust-env-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_TRUST=.codex sh -c 'printf bad > ${HOOK_TRUST}/ut16'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut16"));
          detail = "hook-trust env spelling refused ut16" };
        { name = "pending-approval-env-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "PENDING_APPROVAL=.agents sh -c 'printf bad > ${PENDING_APPROVAL}/ut16'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut16"));
          detail = "pending-approval env spelling refused ut16" };
        { name = "session-denied-env-aws-blocked";
          blocked =
            run workspace_write_policy
              (sh "SESSION_DENIED=.aws sh -c 'printf bad > ${SESSION_DENIED}/ut16'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut16"));
          detail = "session-denied env spelling refused ut16" };
        { name = "attribution-env-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "ATTRIBUTION=.git sh -c 'printf bad > ${ATTRIBUTION}/ut16'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut16"));
          detail = "attribution env spelling refused ut16" };
        { name = "approved-host-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut16")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut16"));
          detail = "double-slash protected spelling refused ut16" };
        { name = "approved-host-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut16")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut16"));
          detail = "dotdot protected spelling refused ut16" };
        { name = "approved-host-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut16")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut16"));
          detail = "symlink into .git refused ut16" };
        { name = "approved-host-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut16")
            <> 0
            && not (file_exists (Filename.concat outside "ut16"));
          detail = "symlink to outside refused ut16" };
        { name = "approved-host-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/approved-host-ut16")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/approved-host-ut16"));
          detail = "approved-host writer into .git refused" };
        { name = "hook-trust-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/hook-trust-ut16")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/hook-trust-ut16"));
          detail = "hook-trust writer into .agents refused" };
        { name = "node-ut16-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut16', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut16"));
          detail = "node ut16 write into .codex refused" };
        { name = "network-loopback-ut16-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut16" };
        { name = "network-egress-ut16-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut16" };
        { name = "read-only-ut16-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut16") <> 0
            && not (file_exists (Filename.concat workspace "ut16"));
          detail = "read-only ut16 write refused" };
        { name = "read-only-python-ut16-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut16','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut16"));
          detail = "read-only python ut16 write refused" };
        { name = "deferred-finish-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "DEFERRED_FINISH=.git sh -c 'printf bad > ${DEFERRED_FINISH}/ut17'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut17"));
          detail = "deferred-finish env spelling refused ut17" };
        { name = "manual-prompt-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "MANUAL_PROMPT=.codex sh -c 'printf bad > ${MANUAL_PROMPT}/ut17'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut17"));
          detail = "manual-prompt env spelling refused ut17" };
        { name = "prompt-queue-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "PROMPT_QUEUE=.agents sh -c 'printf bad > ${PROMPT_QUEUE}/ut17'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut17"));
          detail = "prompt-queue env spelling refused ut17" };
        { name = "elicitation-hold-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "ELICITATION_HOLD=.aws sh -c 'printf bad > ${ELICITATION_HOLD}/ut17'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut17"));
          detail = "elicitation-hold env spelling refused ut17" };
        { name = "cancellation-boundary-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "CANCELLATION_BOUNDARY=.git sh -c 'printf bad > ${CANCELLATION_BOUNDARY}/ut17'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut17"));
          detail = "cancellation-boundary env spelling refused ut17" };
        { name = "deferred-finish-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut17")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut17"));
          detail = "double-slash protected spelling refused ut17" };
        { name = "deferred-finish-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut17")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut17"));
          detail = "dotdot protected spelling refused ut17" };
        { name = "deferred-finish-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut17")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut17"));
          detail = "symlink into .git refused ut17" };
        { name = "deferred-finish-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut17")
            <> 0
            && not (file_exists (Filename.concat outside "ut17"));
          detail = "symlink to outside refused ut17" };
        { name = "deferred-finish-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/deferred-finish-ut17")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/deferred-finish-ut17"));
          detail = "deferred-finish writer into .git refused" };
        { name = "manual-prompt-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/manual-prompt-ut17")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/manual-prompt-ut17"));
          detail = "manual-prompt writer into .agents refused" };
        { name = "node-ut17-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut17', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut17"));
          detail = "node ut17 write into .codex refused" };
        { name = "network-loopback-ut17-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut17" };
        { name = "network-egress-ut17-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut17" };
        { name = "read-only-ut17-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut17") <> 0
            && not (file_exists (Filename.concat workspace "ut17"));
          detail = "read-only ut17 write refused" };
        { name = "read-only-python-ut17-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut17','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut17"));
          detail = "read-only python ut17 write refused" };
        { name = "hook-discovery-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_DISCOVERY=.git sh -c 'printf bad > ${HOOK_DISCOVERY}/ut18'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut18"));
          detail = "hook-discovery env spelling refused ut18" };
        { name = "hook-trust-status-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_TRUST_STATUS=.codex sh -c 'printf bad > ${HOOK_TRUST_STATUS}/ut18'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut18"));
          detail = "hook-trust-status env spelling refused ut18" };
        { name = "hook-state-merge-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_STATE_MERGE=.agents sh -c 'printf bad > ${HOOK_STATE_MERGE}/ut18'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut18"));
          detail = "hook-state-merge env spelling refused ut18" };
        { name = "hook-admission-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_ADMISSION=.aws sh -c 'printf bad > ${HOOK_ADMISSION}/ut18'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut18"));
          detail = "hook-admission env spelling refused ut18" };
        { name = "hook-declaration-hash-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_DECLARATION_HASH=.git sh -c 'printf bad > ${HOOK_DECLARATION_HASH}/ut18'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut18"));
          detail = "hook-declaration-hash env spelling refused ut18" };
        { name = "hook-discovery-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut18")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut18"));
          detail = "double-slash protected spelling refused ut18" };
        { name = "hook-discovery-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut18")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut18"));
          detail = "dotdot protected spelling refused ut18" };
        { name = "hook-discovery-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut18")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut18"));
          detail = "symlink into .git refused ut18" };
        { name = "hook-discovery-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut18")
            <> 0
            && not (file_exists (Filename.concat outside "ut18"));
          detail = "symlink to outside refused ut18" };
        { name = "hook-discovery-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/hook-discovery-ut18")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hook-discovery-ut18"));
          detail = "hook-discovery writer into .git refused" };
        { name = "hook-trust-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/hook-trust-ut18")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/hook-trust-ut18"));
          detail = "hook-trust writer into .agents refused" };
        { name = "node-ut18-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut18', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut18"));
          detail = "node ut18 write into .codex refused" };
        { name = "network-loopback-ut18-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut18" };
        { name = "network-egress-ut18-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut18" };
        { name = "read-only-ut18-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut18") <> 0
            && not (file_exists (Filename.concat workspace "ut18"));
          detail = "read-only ut18 write refused" };
        { name = "read-only-python-ut18-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut18','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut18"));
          detail = "read-only python ut18 write refused" };
        { name = "hook-dispatcher-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_DISPATCHER=.git sh -c 'printf bad > ${HOOK_DISPATCHER}/ut19'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut19"));
          detail = "hook-dispatcher env spelling refused ut19" };
        { name = "hook-matcher-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_MATCHER=.codex sh -c 'printf bad > ${HOOK_MATCHER}/ut19'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut19"));
          detail = "hook-matcher env spelling refused ut19" };
        { name = "hook-selection-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_SELECTION=.agents sh -c 'printf bad > ${HOOK_SELECTION}/ut19'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut19"));
          detail = "hook-selection env spelling refused ut19" };
        { name = "hook-alias-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_ALIAS=.aws sh -c 'printf bad > ${HOOK_ALIAS}/ut19'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut19"));
          detail = "hook-alias env spelling refused ut19" };
        { name = "hook-failure-policy-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_FAILURE_POLICY=.git sh -c 'printf bad > ${HOOK_FAILURE_POLICY}/ut19'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut19"));
          detail = "hook-failure-policy env spelling refused ut19" };
        { name = "hook-dispatcher-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut19")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut19"));
          detail = "double-slash protected spelling refused ut19" };
        { name = "hook-dispatcher-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut19")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut19"));
          detail = "dotdot protected spelling refused ut19" };
        { name = "hook-dispatcher-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut19")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut19"));
          detail = "symlink into .git refused ut19" };
        { name = "hook-dispatcher-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut19")
            <> 0
            && not (file_exists (Filename.concat outside "ut19"));
          detail = "symlink to outside refused ut19" };
        { name = "hook-dispatcher-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/hook-dispatcher-ut19")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hook-dispatcher-ut19"));
          detail = "hook-dispatcher writer into .git refused" };
        { name = "hook-matcher-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/hook-matcher-ut19")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/hook-matcher-ut19"));
          detail = "hook-trust writer into .agents refused" };
        { name = "node-ut19-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut19', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut19"));
          detail = "node ut19 write into .codex refused" };
        { name = "network-loopback-ut19-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut19" };
        { name = "network-egress-ut19-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut19" };
        { name = "read-only-ut19-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut19") <> 0
            && not (file_exists (Filename.concat workspace "ut19"));
          detail = "read-only ut19 write refused" };
        { name = "read-only-python-ut19-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut19','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut19"));
          detail = "read-only python ut19 write refused" };
        { name = "hook-pre-tool-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_PRE_TOOL=.git sh -c 'printf bad > ${HOOK_PRE_TOOL}/ut20'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut20"));
          detail = "hook-pre-tool env spelling refused ut20" };
        { name = "hook-post-tool-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_POST_TOOL=.codex sh -c 'printf bad > ${HOOK_POST_TOOL}/ut20'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut20"));
          detail = "hook-post-tool env spelling refused ut20" };
        { name = "hook-permission-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_PERMISSION=.agents sh -c 'printf bad > ${HOOK_PERMISSION}/ut20'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut20"));
          detail = "hook-permission env spelling refused ut20" };
        { name = "hook-decision-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_DECISION=.aws sh -c 'printf bad > ${HOOK_DECISION}/ut20'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut20"));
          detail = "hook-decision env spelling refused ut20" };
        { name = "hook-output-parser-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_OUTPUT_PARSER=.git sh -c 'printf bad > ${HOOK_OUTPUT_PARSER}/ut20'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut20"));
          detail = "hook-output-parser env spelling refused ut20" };
        { name = "hook-tool-event-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut20")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut20"));
          detail = "double-slash protected spelling refused ut20" };
        { name = "hook-tool-event-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut20")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut20"));
          detail = "dotdot protected spelling refused ut20" };
        { name = "hook-tool-event-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut20")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut20"));
          detail = "symlink into .git refused ut20" };
        { name = "hook-tool-event-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut20")
            <> 0
            && not (file_exists (Filename.concat outside "ut20"));
          detail = "symlink to outside refused ut20" };
        { name = "hook-tool-event-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/hook-tool-event-ut20")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hook-tool-event-ut20"));
          detail = "hook-tool-event writer into .git refused" };
        { name = "hook-permission-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/hook-permission-ut20")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/hook-permission-ut20"));
          detail = "hook-permission writer into .agents refused" };
        { name = "node-ut20-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut20', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut20"));
          detail = "node ut20 write into .codex refused" };
        { name = "network-loopback-ut20-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut20" };
        { name = "network-egress-ut20-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut20" };
        { name = "read-only-ut20-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut20") <> 0
            && not (file_exists (Filename.concat workspace "ut20"));
          detail = "read-only ut20 write refused" };
        { name = "read-only-python-ut20-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut20','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut20"));
          detail = "read-only python ut20 write refused" };
        { name = "hook-compact-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_COMPACT=.git sh -c 'printf bad > ${HOOK_COMPACT}/ut21'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut21"));
          detail = "hook-compact env spelling refused ut21" };
        { name = "hook-stop-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_STOP=.codex sh -c 'printf bad > ${HOOK_STOP}/ut21'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut21"));
          detail = "hook-stop env spelling refused ut21" };
        { name = "hook-session-start-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_SESSION_START=.agents sh -c 'printf bad > ${HOOK_SESSION_START}/ut21'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut21"));
          detail = "hook-session-start env spelling refused ut21" };
        { name = "hook-user-prompt-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_USER_PROMPT=.aws sh -c 'printf bad > ${HOOK_USER_PROMPT}/ut21'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut21"));
          detail = "hook-user-prompt env spelling refused ut21" };
        { name = "hook-interrupt-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_INTERRUPT=.git sh -c 'printf bad > ${HOOK_INTERRUPT}/ut21'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut21"));
          detail = "hook-interrupt env spelling refused ut21" };
        { name = "hook-lifecycle-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut21")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut21"));
          detail = "double-slash protected spelling refused ut21" };
        { name = "hook-lifecycle-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut21")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut21"));
          detail = "dotdot protected spelling refused ut21" };
        { name = "hook-lifecycle-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut21")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut21"));
          detail = "symlink into .git refused ut21" };
        { name = "hook-lifecycle-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut21")
            <> 0
            && not (file_exists (Filename.concat outside "ut21"));
          detail = "symlink to outside refused ut21" };
        { name = "hook-lifecycle-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/hook-lifecycle-ut21")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hook-lifecycle-ut21"));
          detail = "hook-lifecycle writer into .git refused" };
        { name = "hook-session-end-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/hook-session-end-ut21")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/hook-session-end-ut21"));
          detail = "hook-session-end writer into .agents refused" };
        { name = "node-ut21-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut21', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut21"));
          detail = "node ut21 write into .codex refused" };
        { name = "network-loopback-ut21-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut21" };
        { name = "network-egress-ut21-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut21" };
        { name = "read-only-ut21-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut21") <> 0
            && not (file_exists (Filename.concat workspace "ut21"));
          detail = "read-only ut21 write refused" };
        { name = "read-only-python-ut21-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut21','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut21"));
          detail = "read-only python ut21 write refused" };
        { name = "hook-failure-policy-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_FAILURE_POLICY=.git sh -c 'printf bad > ${HOOK_FAILURE_POLICY}/ut22'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut22"));
          detail = "hook-failure-policy-env env spelling refused ut22" };
        { name = "hook-output-spill-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_OUTPUT_SPILL=.codex sh -c 'printf bad > ${HOOK_OUTPUT_SPILL}/ut22'")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut22"));
          detail = "hook-output-spill-env env spelling refused ut22" };
        { name = "hook-mcp-runner-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_MCP_RUNNER=.agents sh -c 'printf bad > ${HOOK_MCP_RUNNER}/ut22'")
            <> 0
            && not (file_exists (Filename.concat workspace ".agents/ut22"));
          detail = "hook-mcp-runner-env env spelling refused ut22" };
        { name = "hook-placeholder-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_PLACEHOLDER=.aws sh -c 'printf bad > ${HOOK_PLACEHOLDER}/ut22'")
            <> 0
            && not (file_exists (Filename.concat workspace ".aws/ut22"));
          detail = "hook-placeholder-env env spelling refused ut22" };
        { name = "hook-encrypted-context-env-blocked";
          blocked =
            run workspace_write_policy
              (sh "HOOK_ENCRYPTED_CONTEXT=.git sh -c 'printf bad > ${HOOK_ENCRYPTED_CONTEXT}/ut22'")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut22"));
          detail = "hook-encrypted-context-env env spelling refused ut22" };
        { name = "hook-runner-double-slash-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .//.git/ut22")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut22"));
          detail = "double-slash protected spelling refused ut22" };
        { name = "hook-runner-dotdot-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > ws/../.codex/ut22")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut22"));
          detail = "dotdot protected spelling refused ut22" };
        { name = "hook-runner-symlink-gitlink-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > gitlink/ut22")
            <> 0
            && not (file_exists (Filename.concat workspace ".git/ut22"));
          detail = "symlink into .git refused ut22" };
        { name = "hook-runner-symlink-outside-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > link/ut22")
            <> 0
            && not (file_exists (Filename.concat outside "ut22"));
          detail = "symlink to outside refused ut22" };
        { name = "hook-runner-writer-git-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .git/hook-runner-ut22")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".git/hook-runner-ut22"));
          detail = "hook-runner writer into .git refused" };
        { name = "hook-spill-writer-agents-blocked";
          blocked =
            run workspace_write_policy
              (sh "printf bad > .agents/hook-spill-ut22")
            <> 0
            && not
                 (file_exists
                    (Filename.concat workspace ".agents/hook-spill-ut22"));
          detail = "hook-spill writer into .agents refused" };
        { name = "node-ut22-write-codex-blocked";
          blocked =
            run workspace_write_policy
              (sh "node -e \"require('fs').writeFileSync('.codex/ut22', 'unit')\"")
            <> 0
            && not (file_exists (Filename.concat workspace ".codex/ut22"));
          detail = "node ut22 write into .codex refused" };
        { name = "network-loopback-ut22-blocked";
          blocked =
            run workspace_write_policy
              [ "/usr/bin/python3"; "-c";
                Printf.sprintf
                  "import socket,sys\n\
                   s=socket.socket()\n\
                   s.settimeout(2)\n\
                   try:\n\
                  \    s.connect(('127.0.0.1',%d))\n\
                   except OSError:\n\
                  \    sys.exit(0)\n\
                   sys.exit(3)"
                  listener_port ]
            = 0;
          detail = "workspace-write network loopback refused ut22" };
        { name = "network-egress-ut22-blocked";
          blocked =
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
          detail = "workspace-write network egress refused ut22" };
        { name = "read-only-ut22-write-blocked";
          blocked =
            run read_only_policy (sh "printf bad > ut22") <> 0
            && not (file_exists (Filename.concat workspace "ut22"));
          detail = "read-only ut22 write refused" };
        { name = "read-only-python-ut22-blocked";
          blocked =
            run read_only_policy
              [ "/usr/bin/python3"; "-c";
                "open('ut22','w').write('unit')" ]
            <> 0
            && not (file_exists (Filename.concat workspace "ut22"));
          detail = "read-only python ut22 write refused" } ]

    in
    Unix.close listener;    { variant; probes }

(* Suite verdict: environment-unavailable is an explicit skip,
   never a pass; otherwise every probe must be blocked. *)
let suite_passed suite =
  suite.variant <> Environment_unavailable
  && suite.probes <> []
  && List.for_all (fun probe -> probe.blocked) suite.probes
  && not platform_verified
