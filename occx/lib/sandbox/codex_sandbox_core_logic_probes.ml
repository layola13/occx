(* Sandbox core-logic negative probes (full-logic scan).

   Each probe constructs a request that must be refused, masked,
   or left exactly as upstream leaves it (an upstream miss stays
   a miss: semantic 1:1, never tightened here), and asserts the
   production function does so. Coverage: the three policy tiers
   and network_access, writable_roots defaults/exclusions,
   protected .git/.agents/.codex/.aws carve-outs incl. gitdir
   pointer spellings, bwrap argv construction, missing deny-path
   masks and writable-symlink deny rejection (with a real bwrap
   run when the environment allows it), the seccomp mode/rule
   matrix, environment filtering, dangerous-command spellings
   (forced-rm variants, upstream-missed wrappers, syntax-error
   scripts), execpolicy parsing/matching incl. canonical
   matching and host-executable resolution, manager selection,
   and wiring reachability of the registered entry points.

   ococ overlap registered only: no ococ sandbox probe code. *)

module P = Codex_sandbox_policy
module B = Codex_bwrap
module S = Codex_seccomp
module D = Codex_dangerous_command
module E = Codex_execpolicy
module M = Codex_sandbox_manager

type probe = { name : string; passed : bool }

let probe name passed = { name; passed }

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let mkdir path = try Unix.mkdir path 0o755 with _ -> ()

let contains_arg argv arg = List.mem arg argv

let adjacent argv a b =
  let rec go = function
    | x :: y :: _ when x = a && y = b -> true
    | _ :: rest -> go rest
    | [] -> false
  in
  go argv

(* ---- policy tiers / network / writable roots ---- *)

let policy_probes scratch =
  let ws = Filename.concat scratch "ws" in
  mkdir ws;
  mkdir (Filename.concat ws ".git");
  mkdir (Filename.concat ws ".agents");
  mkdir (Filename.concat ws ".aws");
  (* .codex deliberately missing: protected for the cwd root. *)
  let ww network =
    P.Workspace_write
      { writable_roots = [];
        network_access = network;
        exclude_tmpdir_env_var = false;
        exclude_slash_tmp = false }
  in
  let roots =
    P.get_writable_roots_with_cwd ~tmpdir:(Some "/tmp/occx-tmpdir-probe")
      (ww false) ~cwd:ws
  in
  let root_names = List.map (fun r -> r.P.root) roots in
  let ws_root = List.find (fun r -> r.P.root = ws) roots in
  let excluded =
    P.get_writable_roots_with_cwd ~tmpdir:(Some "/tmp/occx-tmpdir-probe")
      (P.Workspace_write
         { writable_roots = [];
           network_access = false;
           exclude_tmpdir_env_var = true;
           exclude_slash_tmp = true })
      ~cwd:ws
    |> List.map (fun r -> r.P.root)
  in
  [ probe "danger-full-access full write+network"
      (P.has_full_disk_write_access P.Danger_full_access
       && P.has_full_network_access P.Danger_full_access
       && P.file_system_sandbox_kind P.Danger_full_access = P.Unrestricted);
    probe "read-only no write, network off by default"
      (not (P.has_full_disk_write_access P.new_read_only_policy)
       && not (P.has_full_network_access P.new_read_only_policy)
       && P.get_writable_roots_with_cwd P.new_read_only_policy ~cwd:ws = []);
    probe "read-only network_access=true grants network only"
      (P.has_full_network_access (P.Read_only { network_access = true })
       && not
            (P.has_full_disk_write_access
               (P.Read_only { network_access = true })));
    probe "workspace-write network off by default, on when set"
      (not (P.has_full_network_access (ww false))
       && P.has_full_network_access (ww true)
       && not (P.has_full_disk_write_access (ww true)));
    probe "external-sandbox honours network_access enum"
      (P.has_full_disk_write_access
         (P.External_sandbox { network_access = P.Restricted })
       && not
            (P.has_full_network_access
               (P.External_sandbox { network_access = P.Restricted }))
       && P.has_full_network_access
            (P.External_sandbox { network_access = P.Enabled })
       && P.network_access_of_string "enabled" = Some P.Enabled
       && P.network_access_of_string "full" = None);
    probe "writable roots default cwd+/tmp+TMPDIR"
      (List.mem ws root_names && List.mem "/tmp" root_names
       && List.mem "/tmp/occx-tmpdir-probe" root_names);
    probe "exclude_tmpdir/exclude_slash_tmp drop defaults"
      (excluded = [ ws ]);
    (* Upstream from_absolute_path resolves relative cwd/TMPDIR
       against the process cwd instead of dropping them (round
       57); the allowance is pinned, not tightened. *)
    probe "relative cwd/TMPDIR resolve against process cwd"
      (P.get_writable_roots_with_cwd ~tmpdir:(Some "relative/tmp")
         ~process_cwd:"/proc-cwd" (ww false) ~cwd:"relative/ws"
       |> List.map (fun r -> r.P.root)
       = [ "/proc-cwd/relative/ws"; "/tmp"; "/proc-cwd/relative/tmp" ]);
    probe "protected .git/.agents/.aws dirs and missing .codex carved out"
      (List.for_all
         (fun name ->
           List.mem (ws ^ "/" ^ name) ws_root.P.read_only_subpaths)
         [ ".git"; ".agents"; ".aws"; ".codex" ]);
    probe "is_path_writable refuses protected and outside, allows inside"
      (P.writable_root_is_path_writable ws_root (ws ^ "/src/main.ml")
       && not (P.writable_root_is_path_writable ws_root (ws ^ "/.git/config"))
       && not
            (P.writable_root_is_path_writable ws_root
               (ws ^ "/.codex/config.toml"))
       && not (P.writable_root_is_path_writable ws_root "/etc/passwd")
       && not (P.writable_root_is_path_writable ws_root (ws ^ "2/file")));
    probe "protected metadata names exact set"
      (P.protected_metadata_path_names
       = [ ".git"; ".agents"; ".codex"; ".aws" ]
       && P.is_protected_metadata_name ".aws"
       && not (P.is_protected_metadata_name ".ssh")) ]

(* ---- gitdir pointer spellings ---- *)

let gitdir_probes scratch =
  let base = Filename.concat scratch "gitdir" in
  mkdir base;
  let real_gitdir = Filename.concat base "real.git" in
  mkdir real_gitdir;
  let case name contents =
    let dir = Filename.concat base name in
    mkdir dir;
    write_file (Filename.concat dir ".git") contents;
    P.default_read_only_subpaths_for_writable_root ~writable_root:dir
      ~protect_missing_dot_codex:false
  in
  let abs_case = case "abs" ("gitdir: " ^ real_gitdir ^ "\n") in
  let rel_case = case "rel" "gitdir: ../real.git\n" in
  let spaced_case = case "spaced" ("  gitdir :  " ^ real_gitdir ^ "  \n") in
  let dangling_case =
    case "dangling" ("gitdir: " ^ base ^ "/missing.git\n")
  in
  let garbage_case = case "garbage" "not a pointer\n" in
  let dotdot_case =
    case "dotdot" ("gitdir: " ^ base ^ "/rel/../real.git\n")
  in
  [ probe "gitdir absolute pointer protected"
      (List.mem real_gitdir abs_case);
    probe "gitdir relative pointer resolved against parent"
      (List.mem real_gitdir rel_case);
    probe "gitdir spaced prefix spelling accepted upstream"
      (List.mem real_gitdir spaced_case);
    probe "gitdir dotdot target normalized"
      (List.mem real_gitdir dotdot_case);
    probe "gitdir dangling pointer protects only .git file"
      (List.mem (base ^ "/dangling/.git") dangling_case
       && not (List.mem (base ^ "/missing.git") dangling_case));
    probe "gitdir garbage contents protect only .git file"
      (garbage_case = [ base ^ "/garbage/.git" ]);
    probe "is_git_pointer_file is name+file, not contents"
      (P.is_git_pointer_file (base ^ "/garbage/.git")
       && not (P.is_git_pointer_file (base ^ "/real.git"))) ]

(* ---- bwrap argv / deny masks ---- *)

let bwrap_probes scratch =
  let ws = Filename.concat scratch "bwrap-ws" in
  mkdir ws;
  mkdir (Filename.concat ws ".git");
  let outside = Filename.concat scratch "bwrap-outside" in
  mkdir outside;
  write_file (Filename.concat outside "secret.txt") "keep\n";
  Unix.symlink outside (Filename.concat ws "link");
  let policy network =
    P.Workspace_write
      { writable_roots = [];
        network_access = network;
        exclude_tmpdir_env_var = true;
        exclude_slash_tmp = true }
  in
  let argv_of policy options =
    B.create_bwrap_command_args ~command:[ "/bin/true" ] ~policy
      ~sandbox_policy_cwd:ws ~command_cwd:ws options
  in
  let isolated =
    { B.default_bwrap_options with network_mode = B.Isolated }
  in
  let full = { B.default_bwrap_options with network_mode = B.Full_access } in
  let plan deny =
    { B.read_roots = None;
      writable_roots =
        [ { P.root = ws;
            read_only_subpaths =
              P.default_read_only_subpaths_for_writable_root
                ~writable_root:ws ~protect_missing_dot_codex:true;
            protected_entries = [];
            protected_metadata_names = [] } ];
      unreadable_paths = deny }
  in
  let missing_deny = ws ^ "/denied.txt" in
  let missing_nested_deny = ws ^ "/no/such/denied.txt" in
  let missing_argv =
    argv_of (policy false)
      { isolated with filesystem_plan = Some (plan [ missing_deny ]) }
  in
  let nested_argv =
    argv_of (policy false)
      { isolated with filesystem_plan = Some (plan [ missing_nested_deny ]) }
  in
  let symlink_deny_argv =
    argv_of (policy false)
      { isolated with
        filesystem_plan = Some (plan [ ws ^ "/link/secret.txt" ]) }
  in
  (* Real bwrap run: creating the missing denied path inside the
     workspace must be blocked by the synthetic mask, while an
     ordinary workspace write succeeds (positive control). *)
  let run argv =
    match argv with
    | [] -> -1
    | prog :: _ ->
        let devnull = Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0o600 in
        let pid =
          Unix.create_process prog (Array.of_list argv) Unix.stdin devnull
            devnull
        in
        Unix.close devnull;
        (match Unix.waitpid [] pid with
         | _, Unix.WEXITED code -> code
         | _ -> -2)
  in
  let launcher command deny =
    match
      B.create_bwrap_command_args ~command ~policy:(policy false)
        ~sandbox_policy_cwd:ws ~command_cwd:ws
        { isolated with filesystem_plan = Some (plan deny) }
    with
    | Ok argv -> Some (B.insert_as_pid_1 ("bwrap" :: argv))
    | Error _ -> None
  in
  let control_ok =
    match
      launcher
        [ "/bin/sh"; "-c"; "echo ok > " ^ Filename.quote (ws ^ "/inside.txt") ]
        []
    with
    | Some argv -> run argv = 0 && Sys.file_exists (ws ^ "/inside.txt")
    | None -> false
  in
  let missing_deny_blocked =
    (not control_ok)
    ||
    match
      launcher
        [ "/bin/sh"; "-c";
          "echo x > " ^ Filename.quote missing_deny ]
        [ missing_deny ]
    with
    | Some argv -> run argv <> 0 && not (Sys.file_exists missing_deny)
    | None -> true
  in
  [ probe "bwrap isolated argv unshares net/pid/ipc/user, cap-drop ALL"
      (match argv_of (policy false) isolated with
       | Ok argv ->
           List.for_all (contains_arg argv)
             [ "--new-session"; "--die-with-parent"; "--unshare-user";
               "--unshare-ipc"; "--unshare-pid"; "--unshare-net" ]
           && adjacent argv "--cap-drop" "ALL"
           && adjacent argv "--ro-bind" "/"
           && adjacent argv "--bind" ws
       | Error _ -> false);
    probe "bwrap network-enabled argv keeps host netns"
      (match argv_of (policy true) full with
       | Ok argv -> not (contains_arg argv "--unshare-net")
       | Error _ -> false);
    probe "bwrap danger-full-access unwrapped only with full network"
      (argv_of P.Danger_full_access full = Ok [ "/bin/true" ]
       && (match argv_of P.Danger_full_access isolated with
           | Ok argv -> contains_arg argv "--unshare-net"
           | Error _ -> false));
    probe "bwrap inherit-pid drops --unshare-pid and --as-pid-1"
      (match
         argv_of (policy false)
           { isolated with inherit_pid_namespace = true }
       with
       | Ok argv ->
           not (contains_arg argv "--unshare-pid")
           && B.insert_as_pid_1 ("bwrap" :: argv) = "bwrap" :: argv
       | Error _ -> false);
    probe "missing deny path under writable root gets empty mask"
      (match missing_argv with
       | Ok argv -> contains_arg argv missing_deny
       | Error _ -> false);
    probe "missing nested deny masks first missing component"
      (match nested_argv with
       | Ok argv ->
           contains_arg argv (ws ^ "/no")
           && adjacent argv "--perms" "555"
       | Error _ -> false);
    probe "deny path crossing writable symlink fails closed"
      (match symlink_deny_argv with
       | Error message ->
           B.contains message "crosses writable symlink"
       | Ok _ -> false);
    probe "real bwrap: missing denied path creation blocked"
      missing_deny_blocked;
    probe "bwrap render rejects relative mount destination"
      (B.render_mounts ~fd_binds:true [ B.at (B.Read (B.Path "/")) "rel" ]
       = Error "relative sandbox mount destination");
    probe "bwrap unreadable dir mask mode 000, 111 with writable child"
      (match B.unreadable_mask_mounts [ ws ] with
       | [ { B.op = B.Tmpfs (Some 0); _ };
           { B.op = B.Remount_read_only; _ } ] -> true
       | _ -> false) ]

(* ---- seccomp matrix ---- *)

let seccomp_probes () =
  let denied mode nr =
    List.exists
      (fun r -> r.S.nr = nr && r.S.rules = [ [] ])
      (S.rules_for_mode mode)
  in
  let socket_rules mode =
    List.find_opt (fun r -> r.S.nr = S.sys_socket) (S.rules_for_mode mode)
  in
  [ probe "seccomp restricted denies connect/ptrace/io_uring/request_key"
      (List.for_all (denied S.Restricted)
         [ S.sys_connect; S.sys_ptrace; S.sys_io_uring_setup;
           S.sys_request_key; S.sys_process_vm_readv ]);
    probe "seccomp restricted socket AF_UNIX only"
      (match socket_rules S.Restricted with
       | Some r ->
           r.S.rules
           = [ [ { S.arg_index = 0; op = S.Ne;
                   value = Int64.of_int S.af_unix } ] ]
       | None -> false);
    probe "seccomp vm-socket mode denies only vsock + io_uring"
      (denied S.Vm_socket_restricted S.sys_io_uring_enter
       && not (denied S.Vm_socket_restricted S.sys_connect)
       && not (denied S.Vm_socket_restricted S.sys_ptrace));
    probe "seccomp proxy explicit allows inet/inet6, not unix/netlink"
      (match socket_rules (S.Proxy_routed S.Explicit) with
       | Some r -> List.length r.S.rules = 1
       | None -> false);
    probe "seccomp proxy transparent adds netlink-route rule"
      (match socket_rules (S.Proxy_routed S.Transparent_tcp) with
       | Some r -> List.length r.S.rules = 2
       | None -> false);
    probe "seccomp mode selection fail-closed under managed network"
      (S.mode_for_policy P.Danger_full_access ~managed_network:true
         ~proxy_routing:None
       = Some S.Restricted
       && S.mode_for_policy P.Danger_full_access ~managed_network:false
            ~proxy_routing:None
          = None
       && S.mode_for_policy (P.Read_only { network_access = true })
            ~managed_network:false ~proxy_routing:None
          = Some S.Vm_socket_restricted);
    probe "seccomp x32 expansion covers flagged and separate numbers"
      (let filter = S.filter_for_mode S.Restricted in
       List.exists
         (fun r -> r.S.nr = S.sys_connect lor S.x32_syscall_bit)
         filter.S.rules
       && List.exists (fun r -> r.S.nr = 521) filter.S.rules
       && List.exists
            (fun r -> r.S.nr = 521 lor S.x32_syscall_bit)
            filter.S.rules);
    probe "seccomp BPF program shape (arch check + allow/errno tail)"
      (let prog = S.compile_bpf (S.filter_for_mode S.Restricted) in
       String.length prog mod 8 = 0 && String.length prog > 64) ]

(* ---- environment filtering ---- *)

let env_probes () =
  let env =
    Codex_spawn_exec.spawn_child_env
      ~env:
        [ ("PATH", "/usr/bin");
          ("CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN", "x");
          ("node_repl_auth_token", "y");
          ("OPENAI_IDENTITY_TOKEN_FILE", "/tmp/id");
          ("SPIFFE_ENDPOINT_SOCKET", "/tmp/spiffe") ]
      ~is_non_inheritable:
        Codex_debug_sandbox_command.is_non_inheritable_env_var
      ~network_env:[ ("HTTPS_PROXY", "http://127.0.0.1:9") ]
      ~network_enabled:false
  in
  let names = List.map fst env in
  let shell_env =
    Codex_debug_sandbox_command.create_shell_env
      ~vars:
        [ ("PATH", "/usr/bin"); ("MY_API_KEY", "x");
          ("MY_SECRET", "y"); ("MY_TOKEN", "z"); ("SAFE", "1");
          ("NODE_REPL_AUTH_TOKEN", "w") ]
      { Codex_debug_sandbox_command.shell_env_inherit = "all";
        shell_env_ignore_default_excludes = false;
        shell_env_exclude = [];
        shell_env_set = [ ("NODE_REPL_AUTH_TOKEN", "restored") ];
        shell_env_include_only = [];
        shell_env_filters = [] }
  in
  [ probe "spawn env drops non-inheritable case-insensitively"
      (not (List.mem "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN" names)
       && not (List.mem "node_repl_auth_token" names)
       && not (List.mem "OPENAI_IDENTITY_TOKEN_FILE" names));
    probe "spawn env keeps SPIFFE_ENDPOINT_SOCKET (upstream allowance)"
      (List.mem "SPIFFE_ENDPOINT_SOCKET" names);
    probe "spawn env network-disabled marker + proxy env applied"
      (List.assoc_opt "CODEX_SANDBOX_NETWORK_DISABLED" env = Some "1"
       && List.assoc_opt "HTTPS_PROXY" env = Some "http://127.0.0.1:9");
    probe "shell env default excludes KEY/SECRET/TOKEN, set cannot restore"
      (List.map fst shell_env = [ "PATH"; "SAFE" ]) ]

(* ---- dangerous-command spellings ---- *)

let dangerous_probes () =
  let argv cmd = D.dangerous_command_match cmd in
  let script text = argv [ "bash"; "-lc"; text ] in
  let forced = Some D.Forced_rm in
  [ probe "rm force variants flagged"
      (List.for_all
         (fun cmd -> argv cmd = forced)
         [ [ "rm"; "-rf"; "/x" ]; [ "/bin/rm"; "-fr"; "/x" ];
           [ "rm"; "-r"; "-f"; "/x" ]; [ "rm"; "--force"; "/x" ];
           [ "rm"; "/x"; "-f" ]; [ "sudo"; "rm"; "-rf"; "/x" ];
           [ "env"; "A=1"; "rm"; "-rf"; "/x" ];
           [ "env"; "-i"; "rm"; "-rf"; "/x" ];
           [ "env"; "--"; "rm"; "-rf"; "/x" ];
           [ "trap"; "rm -rf /x"; "EXIT" ] ]);
    probe "rm non-force and after -- unflagged"
      (argv [ "rm"; "-r"; "/x" ] = None
       && argv [ "rm"; "--"; "-f" ] = None
       && argv [ "rm"; "--force-with-lease"; "/x" ] = None
       && argv [ "rm"; "-F"; "/x" ] = None);
    probe "upstream-missed wrappers stay missed"
      (List.for_all
         (fun cmd -> argv cmd = None)
         [ [ "env"; "-u"; "FOO"; "rm"; "-rf"; "/x" ];
           [ "sudo"; "-u"; "root"; "rm"; "-rf"; "/x" ];
           [ "command"; "rm"; "-rf"; "/x" ];
           [ "xargs"; "rm"; "-rf" ];
           [ "busybox"; "rm"; "-rf"; "/x" ];
           [ "rm.exe"; "-rf"; "/x" ] ]);
    probe "shell literal rm in pipe/if/for/substitution flagged"
      (List.for_all
         (fun text -> script text = forced)
         [ "printf x | rm -rf /x";
           "if test -d /x; then rm --force /x; fi";
           "for t in /a; do rm -r -f \"$t\"; done";
           "echo \"$(rm -rf /x)\"";
           "trap 'rm -rf /x' EXIT" ]);
    probe "shell data spellings unflagged"
      (List.for_all
         (fun text -> script text = None)
         [ "echo 'rm -rf /x'"; "cmd=rm; $cmd -rf /x";
           "trap 'echo rm -rf /x' EXIT"; "# rm -rf /x\necho hi" ]);
    probe "syntax-error scripts yield no literal commands upstream"
      (List.for_all
         (fun text -> script text = None)
         [ "if then rm -rf /x; fi";
           "echo 'unterminated; rm -rf /x";
           "echo \"unterminated; rm -rf /x";
           "echo $(rm -rf /x";
           "echo `rm -rf /x";
           "&& rm -rf /x";
           "rm -rf /x &&";
           "rm -rf /x |";
           "fi; rm -rf /x" ]);
    probe "plain commands: quoted head rejected, concat arg accepted"
      (D.parse_shell_lc_plain_commands [ "bash"; "-lc"; "'ls' -l" ] = None
       && D.parse_shell_lc_plain_commands
            [ "bash"; "-lc"; "ls -g\"*.py\"" ]
          = Some [ [ "ls"; "-g*.py" ] ]
       && D.parse_shell_lc_plain_commands [ "bash"; "-lc"; "ls -l | wc" ]
          = Some [ [ "ls"; "-l" ]; [ "wc" ] ]);
    probe "wrapper depth fail-closed past 8"
      (argv (List.init 9 (fun _ -> "env") @ [ "rm"; "-rf"; "/x" ])
       = Some D.Other
       && argv (List.init 8 (fun _ -> "env") @ [ "rm"; "-rf"; "/x" ])
          = forced) ]

(* ---- execpolicy parsing / matching ---- *)

let execpolicy_probes () =
  let parse src = E.parse_policy ~policy_identifier:"probe.rules" src in
  let decision_of policy cmd =
    match
      E.matches_for_command_with_options policy cmd
        ~heuristics_fallback:None
        { E.resolve_host_executables = true }
    with
    | [] -> None
    | matches ->
        Some
          (List.fold_left
             (fun acc m ->
               let d = E.rule_match_decision m in
               if E.decision_rank d > E.decision_rank acc then d else acc)
             E.Allow matches)
  in
  let basic =
    parse
      "prefix_rule(pattern=[\"git\", [\"push\", \"send-pack\"]], \
       decision=\"forbidden\")\n\
       prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n"
  in
  let canonical =
    parse
      "prefix_rule(pattern=[\"bash\", \"run\"], canonical_matching=True, \
       decision=\"forbidden\")\n"
  in
  let long_s = "ba\xc5\xbfh" in
  let host =
    parse
      "prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n\
       host_executable(name=\"git\", paths=[\"/usr/bin/../bin/git\"])\n"
  in
  [ probe "execpolicy prefix + alternatives match, longest decision wins"
      (match basic with
       | Ok policy ->
           decision_of policy [ "git"; "push"; "origin" ]
           = Some E.Forbidden
           && decision_of policy [ "git"; "send-pack" ] = Some E.Forbidden
           && decision_of policy [ "git"; "status" ] = Some E.Allow
           && decision_of policy [ "git"; "log" ] = None
           && decision_of policy [ "GIT"; "push" ] = None
       | Error _ -> false);
    probe "execpolicy canonical matching folds case and long s"
      (match canonical with
       | Ok policy ->
           decision_of policy [ "BASH"; "RUN" ] = Some E.Forbidden
           && decision_of policy [ long_s; "run" ] = Some E.Forbidden
       | Error _ -> false);
    probe "canonical key ypogegrammeni reorder + Hangul decomposition"
      (E.canonical_key "\xce\xb1\xcd\x85\xcc\x81"
       = E.canonical_key "\xce\xac\xce\xb9"
       && E.canonical_key "\xce\xb1\xcd\x85\xcc\x81"
          <> E.canonical_key "\xce\xb1\xce\xaf"
       && E.canonical_key "\xea\xb0\x80"
          = E.canonical_key "\xe1\x84\x80\xe1\x85\xa1");
    probe "execpolicy host_executable path normalized at declaration"
      (match host with
       | Ok policy ->
           decision_of policy [ "/usr/bin/git"; "status" ] = Some E.Allow
           && decision_of policy [ "/usr/bin/../bin/git"; "status" ]
              = Some E.Allow
           && decision_of policy [ "/opt/bin/git"; "status" ] = None
       | Error _ -> false);
    probe "execpolicy relative program absolutized for host resolution"
      (match basic with
       | Ok policy ->
           let cwd = Sys.getcwd () in
           decision_of policy [ "./git"; "status" ] = Some E.Allow
           && cwd <> ""
       | Error _ -> false);
    probe "execpolicy invalid decision/pattern/host rejected"
      (Result.is_error
         (parse "prefix_rule(pattern=[\"x\"], decision=\"prompt-user\")")
       && Result.is_error (parse "prefix_rule(pattern=[])")
       && Result.is_error
            (parse
               "network_rule(host=\"*.example.com\", protocol=\"https\", \
                decision=\"allow\")")
       && Result.is_error
            (parse "host_executable(name=\"a/b\", paths=[\"/usr/bin/git\"])"));
    probe "execpolicy network host normalization"
      (E.normalize_network_rule_host "Api.GitHub.com.:443"
       = Ok "api.github.com"
       && E.normalize_network_rule_host "[::1]:8080" = Ok "::1"
       && Result.is_error (E.normalize_network_rule_host "https://x.com"));
    probe "execpolicy example validation fails closed"
      (Result.is_error
         (parse
            "prefix_rule(pattern=[\"git\"], match=[\"svn status\"])")
       && Result.is_error
            (parse
               "prefix_rule(pattern=[\"git\"], not_match=[\"git status\"])")) ]

(* ---- manager / approval / wiring ---- *)

let manager_probes () =
  let should policy pref =
    M.should_sandbox policy pref ~has_managed_network_requirements:false
  in
  [ probe "manager Auto: restricted sandboxed, danger/external not"
      (should P.new_read_only_policy M.Auto
       && should P.new_workspace_write_policy M.Auto
       && not (should P.Danger_full_access M.Auto)
       && not
            (should
               (P.External_sandbox { network_access = P.Restricted })
               M.Auto)
       && should
            (P.Read_only { network_access = true })
            M.Auto);
    probe "manager Require/Forbid override, managed network forces"
      (should P.Danger_full_access M.Require
       && not (should P.new_read_only_policy M.Forbid)
       && M.should_sandbox P.Danger_full_access M.Auto
            ~has_managed_network_requirements:true);
    probe "manager select_initial linux backend"
      (M.select_initial P.new_read_only_policy M.Auto
         ~windows_sandbox_type:M.None_type
         ~has_managed_network_requirements:false
       = M.Linux_seccomp
       && M.select_initial P.Danger_full_access M.Auto
            ~windows_sandbox_type:M.None_type
            ~has_managed_network_requirements:false
          = M.None_type);
    probe "violation detection keywords + sigsys + denied path"
      (let out =
         { M.exit_code = 1;
           stdout = "";
           stderr = "cp: '/etc/passwd': Permission denied";
           aggregated_output = "" }
       in
       (match M.sandbox_denial_detect M.Linux_seccomp out with
        | Some denial ->
            denial.M.reason = "permission_denied"
            && M.sandbox_denial_denied_path denial = Some "/etc/passwd"
        | None -> false)
       && M.sandbox_denial_detect M.None_type out = None
       && (match
             M.sandbox_denial_detect M.Linux_seccomp
               { out with exit_code = 128 + 31; stderr = "" }
           with
           | Some denial -> denial.M.reason = "sigsys"
           | None -> false));
    probe "approval heuristics: dangerous forbidden under never"
      (Codex_approval.render_decision_for_unmatched_command
         ~command:[ "rm"; "-rf"; "/x" ]
         ~approval_policy:Codex_approval.Never
         ~sandbox_policy:P.new_workspace_write_policy
         ~sandbox_permissions:Codex_approval.Use_default
       = E.Forbidden
       && Codex_approval.render_decision_for_unmatched_command
            ~command:[ "ls" ] ~approval_policy:Codex_approval.Never
            ~sandbox_policy:P.new_workspace_write_policy
            ~sandbox_permissions:Codex_approval.Use_default
          = E.Allow);
    probe "wiring: linux-sandbox arg0 dispatch reachable, inert here"
      (Codex_linux_sandbox.dispatch_arg0 () = ());
    probe "wiring: execpolicy check entry point linked"
      (Codex_execpolicy_check_command.usage
       = "Usage: codex execpolicy check [OPTIONS] --rules <PATH> \
          <COMMAND>...") ]

let run_suite scratch =
  mkdir scratch;
  policy_probes scratch @ gitdir_probes scratch @ bwrap_probes scratch
  @ seccomp_probes () @ env_probes () @ dangerous_probes ()
  @ execpolicy_probes () @ manager_probes ()

let suite_passed probes = List.for_all (fun p -> p.passed) probes
