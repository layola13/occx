(* Bubblewrap argv / argument-injection boundary semantics,
   completeness deepening round 67 (sandbox line).

   Upstream: linux-sandbox/src/bwrap.rs
   (create_bwrap_command_args, BwrapNetworkMode::
   should_unshare_network), mounts.rs (render_argv splice after
   --die-with-parent, relative-destination and fd<=stdio
   refusals), launcher.rs (exec_bwrap --as-pid-1 insertion,
   insert_mount_verification trusted-stage rule) and
   linux_run_main.rs (build_inner_seccomp_command,
   bwrap_command_separator, apply_inner_command_argv0_for_
   launcher) at 52baeae.  Earlier rounds deepened the bwrap
   filesystem-arg helpers (51), launcher constraints, seccomp/
   mount render (62), protected-path spelling (63), environment
   filtering (64), enforcement precedence (65) and unreadable
   globs (66); this round re-embodies the argv assembly algebra
   under upstream names: every value that lands in the bubblewrap
   argv (command words, mount sources/destinations, symlink
   targets, chdir, descriptors, modes) is probed for option /
   separator injection, cross-checking the production bodies
   (Codex_bwrap create_bwrap_command_args/render_mounts/
   insert_as_pid_1, Codex_linux_sandbox build_inner_seccomp_
   command/apply_inner_command_argv0_for_launcher,
   Codex_linux_helper_mounts insert_mount_verification).

   52 bodies: separator/command injection 10 (command --bind
   inert after --, command -- inert, command --cap-add inert,
   empty command still separated, dash program inert, inner
   command after inner --, inner dash cwd value, inner json
   value, unwrapped full-access identity, network-only still
   wrapped), namespace flags 10 (new-session/die order, mounts
   spliced after die-with-parent, unshare-user/ipc always,
   unshare-pid default, inherit-pid drops it, isolated unshares
   net, proxy-only unshares net, prepared-proxy keeps net,
   full-access keeps net, cap-drop ALL before separator),
   mount render values 12 (relative dest refused, relative
   source refused, --bind source refused, -- source refused,
   absolute dash-component source kept, symlink -- refused,
   symlink --bind target kept, fd source stdio refused, data
   fd stdio refused, negative mode refused, perms octal
   spelling, verify marker shape), chdir/order 8 (canonical
   alias chdir, require exact cwd, separator cwd refused,
   danger+plan canonical chdir, danger no-plan no chdir,
   chdir before cap-drop, proc mount last, no-proc drops proc),
   launcher insertions 12 (as-pid-1 inserted, as-pid-1 absent
   without unshare-pid, as-pid-1 ignores command word, argv0
   before separator, argv0 fallback rewrites inner program,
   argv0 inserted exactly once, verify after inner program,
   verify missing separator refused, verify missing inner
   refused, verify untrusted stage refused, verify stops at
   inner separator, verify wording verbatim).

   Production fail-open deviations fixed this round:
   (1) render_mounts checked only the mount destination;
   a relative source spelling ("--bind", "--", "ws") was
   emitted verbatim, so bubblewrap re-parsed it as an option
   or separator scans mistook it for the command separator,
   truncating the mount plan.  Planner sources are absolute
   upstream (AbsolutePathBuf entries); relative sources now
   refuse with "relative sandbox mount source".
   (2) A symlink mount target of exactly "--" (a real symlink
   can point at "--") corrupted every downstream separator
   scan (argv0/verify/as-pid-1 insertion landed inside the
   mount plan); now refused fail-closed.  Other dash targets
   are consumed as the --symlink value and stay legal.
   (3) Data backing descriptors at or below stdio were
   emitted as --ro-bind-data 0/1/2 (bubblewrap would consume
   a stdio descriptor), and the FileMask/EmptyFile /dev/null
   open could land on a closed stdio slot; Data now refuses
   like Fd sources and /dev/null is moved above stdio.
   (4) Negative mount modes rendered as bogus --perms values
   (Rust u32 cannot spell them); now refused.
   (5) full_filesystem ignored a resolved filesystem_plan, so
   danger-full-access plus a masking plan skipped the
   canonical-cwd --chdir even though the plan could hide the
   cwd symlink alias; a plan now means restricted, matching
   upstream's unreadable-glob condition on full_filesystem.
   (6) A required command cwd of exactly "--" became the
   --chdir value and was mistaken for the separator; refused.
   Upstream allowances kept exactly, never tightened: command
   words after -- are inert however they spell, symlink
   targets may be relative/dash spellings other than "--",
   PreparedProxy does not unshare net (transparent TCP
   already isolated it), and full-access with no plan returns
   the command unwrapped.

   platform_verified = false: plan-only 0, but the full
   platform argv stays unverified in this VM, never
   fake-green.  ococ overlap registered only: ococ has no
   bubblewrap argv construction to reuse. *)

let platform_verified = false

let deepened_count = 52

module B = Codex_bwrap
module P = Codex_sandbox_policy
module L = Codex_linux_sandbox
module H = Codex_linux_helper_mounts

(* ---- upstream names over the production bodies ---- *)

let create_bwrap_command_args = B.create_bwrap_command_args
let render_mounts = B.render_mounts
let insert_as_pid_1 = B.insert_as_pid_1
let should_unshare_network = B.should_unshare_network
let build_inner_seccomp_command = L.build_inner_seccomp_command
let apply_inner_command_argv0_for_launcher =
  L.apply_inner_command_argv0_for_launcher

let insert_mount_verification = H.insert_mount_verification

(* ---- fixtures ---- *)

let read_only = P.Read_only { network_access = false }
let danger = P.Danger_full_access

let workspace_write =
  P.Workspace_write
    { writable_roots = [];
      network_access = false;
      exclude_tmpdir_env_var = false;
      exclude_slash_tmp = true }

let opts = B.default_bwrap_options
let isolated = { opts with network_mode = B.Isolated }

let argv_of ?(options = isolated) ?(policy = read_only)
    ?(command_cwd = "/tmp") command =
  create_bwrap_command_args ~command ~policy
    ~sandbox_policy_cwd:"/tmp" ~command_cwd options

let ok_argv = function Ok argv -> argv | Error _ -> []
let is_error = function Error _ -> true | Ok _ -> false

let index_of needle argv =
  let rec go i = function
    | [] -> None
    | x :: _ when x = needle -> Some i
    | _ :: rest -> go (i + 1) rest
  in
  go 0 argv

let contains needle argv = index_of needle argv <> None

let before a b argv =
  match (index_of a argv, index_of b argv) with
  | Some i, Some j -> i < j
  | _ -> false

let after_separator argv =
  let rec go = function
    | [] -> []
    | "--" :: rest -> rest
    | _ :: rest -> go rest
  in
  go argv

let window2 a b argv =
  let rec go = function
    | x :: y :: _ when x = a && y = b -> true
    | _ :: rest -> go rest
    | [] -> false
  in
  go argv

(* canonical-cwd fixture: a real directory plus a symlink alias *)
let fixture_root =
  Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "occx-argv67-%d" (Unix.getpid ()))

let canonical_cwd, alias_cwd =
  let cleanup () =
    ignore
      (Sys.command
         (Printf.sprintf "rm -rf %s" (Filename.quote fixture_root)))
  in
  cleanup ();
  Unix.mkdir fixture_root 0o755;
  Unix.mkdir (fixture_root ^ "/real") 0o755;
  Unix.symlink (fixture_root ^ "/real") (fixture_root ^ "/alias");
  let canonical = Unix.realpath (fixture_root ^ "/real") in
  (canonical, fixture_root ^ "/alias")

let plan =
  { B.read_roots = Some [ "/usr" ];
    writable_roots =
      [ { P.root = "/tmp"; read_only_subpaths = [];
          protected_entries = []; protected_metadata_names = [] } ];
    unreadable_paths = [ "/etc/hostname" ] }

let render op dest = render_mounts ~fd_binds:true [ B.at op dest ]

let inner =
  build_inner_seccomp_command ~program:"/opt/codex"
    ~sandbox_policy_cwd:"/tmp" ~command_cwd:(Some "--bind")
    ~permission_profile_json:"--unshare-net"
    ~managed_network_json:None ~proxy_route_spec:None
    [ "--bind"; "/"; "/"; "--cap-add"; "ALL" ]

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let negative_probes =
  let base = ok_argv (argv_of [ "/bin/sh"; "-c"; "true" ]) in
  [ (* separator / command injection *)
    probe "command bind word inert after separator"
      (after_separator
         (ok_argv (argv_of [ "--bind"; "/"; "/"; "sh" ]))
       = [ "--bind"; "/"; "/"; "sh" ]
       && before "--cap-drop" "--"
            (ok_argv (argv_of [ "--bind"; "/"; "/"; "sh" ])));
    probe "command separator word inert"
      (after_separator (ok_argv (argv_of [ "--"; "sh" ]))
       = [ "--"; "sh" ]);
    probe "command cap-add inert"
      (after_separator
         (ok_argv (argv_of [ "sh"; "--cap-add"; "ALL" ]))
       = [ "sh"; "--cap-add"; "ALL" ]
       && window2 "--cap-drop" "ALL" base);
    probe "empty command still separated"
      (match argv_of [] with
       | Ok argv -> after_separator argv = [] && contains "--" argv
       | Error _ -> false);
    probe "dash program inert"
      (after_separator (ok_argv (argv_of [ "--unshare-net" ]))
       = [ "--unshare-net" ]);
    probe "inner command after inner separator"
      (after_separator inner
       = [ "--bind"; "/"; "/"; "--cap-add"; "ALL" ]);
    probe "inner dash cwd is a value"
      (window2 "--command-cwd" "--bind" inner);
    probe "inner json is a value"
      (window2 "--permission-profile" "--unshare-net" inner
       && before "--apply-seccomp-then-exec" "--" inner);
    probe "unwrapped full access identity"
      (argv_of ~options:opts ~policy:danger [ "sh"; "--bind" ]
       = Ok [ "sh"; "--bind" ]);
    probe "network isolation alone still wrapped"
      (contains "--unshare-net"
         (ok_argv
            (argv_of ~options:isolated ~policy:danger [ "sh" ]))
       && contains "--bind"
            (ok_argv
               (argv_of ~options:isolated ~policy:danger [ "sh" ])));
    (* namespace flags *)
    probe "new session die order"
      (match base with
       | "--new-session" :: "--die-with-parent" :: _ -> true
       | _ -> false);
    probe "mounts spliced after die with parent"
      (before "--die-with-parent" "--ro-bind" base
       && before "--ro-bind" "--unshare-user" base);
    probe "unshare user ipc always"
      (contains "--unshare-user" base
       && contains "--unshare-ipc" base
       && contains "--unshare-user"
            (ok_argv
               (argv_of
                  ~options:{ isolated with
                             inherit_pid_namespace = true }
                  [ "sh" ])));
    probe "unshare pid default" (contains "--unshare-pid" base);
    probe "inherit pid drops unshare pid"
      (not
         (contains "--unshare-pid"
            (ok_argv
               (argv_of
                  ~options:{ isolated with
                             inherit_pid_namespace = true }
                  [ "sh" ]))));
    probe "isolated unshares net"
      (should_unshare_network B.Isolated
       && contains "--unshare-net" base);
    probe "proxy only unshares net"
      (should_unshare_network B.Proxy_only
       && contains "--unshare-net"
            (ok_argv
               (argv_of
                  ~options:{ opts with network_mode = B.Proxy_only }
                  [ "sh" ])));
    probe "prepared proxy keeps net"
      (not (should_unshare_network B.Prepared_proxy)
       && not
            (contains "--unshare-net"
               (ok_argv
                  (argv_of
                     ~options:
                       { opts with network_mode = B.Prepared_proxy }
                     [ "sh" ]))));
    probe "full access keeps net"
      (not (should_unshare_network B.Full_access)
       && not
            (contains "--unshare-net"
               (ok_argv (argv_of ~options:opts [ "sh" ]))));
    probe "cap drop all before separator"
      (window2 "--cap-drop" "ALL" base
       && before "--cap-drop" "--" base
       && before "--unshare-net" "--cap-drop" base);
    (* mount render values *)
    probe "relative dest refused"
      (render (B.Read (B.Path "/etc")) "etc" = Error
         "relative sandbox mount destination");
    probe "relative source refused"
      (is_error (render (B.Read (B.Path "etc")) "/etc"));
    probe "bind spelling source refused"
      (is_error (render (B.Write (B.Path "--bind")) "/ws"));
    probe "separator source refused"
      (is_error (render (B.Read (B.Path "--")) "/etc"));
    probe "absolute dash component source kept"
      (match render (B.Read (B.Path "/--bind")) "/etc" with
       | Ok ([ "--ro-bind"; "/--bind"; "/etc" ], _) -> true
       | _ -> false);
    probe "symlink separator target refused"
      (is_error (render (B.Symlink "--") "/link"));
    probe "symlink dash target kept"
      (match render (B.Symlink "--bind") "/link" with
       | Ok ([ "--symlink"; "--bind"; "/link" ], _) -> true
       | _ -> false);
    probe "fd source stdio refused"
      (is_error
         (render
            (B.Read (B.Fd (Obj.magic 1 : Unix.file_descr)))
            "/etc"));
    probe "data fd stdio refused"
      (is_error
         (render
            (B.Data ((Obj.magic 2 : Unix.file_descr), 0o444))
            "/etc"));
    probe "negative mode refused"
      (is_error (render (B.Tmpfs (Some (-1))) "/x"));
    probe "perms octal spelling"
      (match render (B.Tmpfs (Some 0o555)) "/x" with
       | Ok ([ "--perms"; "555"; "--tmpfs"; "/x" ], _) -> true
       | _ -> false);
    probe "verify marker shape"
      (match
         render_mounts ~fd_binds:false
           [ B.at
               (B.Read
                  (B.Fd
                     (Unix.openfile "/etc/hostname"
                        [ Unix.O_RDONLY ] 0)))
               "/etc/hostname" ]
       with
       | Ok (args, [ "--verify-fd-mount"; marker ]) ->
           contains "--ro-bind" args
           && String.length marker > 14
           && String.sub marker (String.length marker - 14) 14
              = ":/etc/hostname"
       | _ -> false);
    (* chdir / order *)
    probe "canonical alias chdir"
      (window2 "--chdir" canonical_cwd
         (ok_argv (argv_of ~command_cwd:alias_cwd [ "sh" ])));
    probe "require exact cwd"
      (window2 "--chdir" alias_cwd
         (ok_argv
            (argv_of
               ~options:{ isolated with require_command_cwd = true }
               ~command_cwd:alias_cwd [ "sh" ])));
    probe "separator cwd refused"
      (is_error
         (argv_of
            ~options:{ isolated with require_command_cwd = true }
            ~command_cwd:"--" [ "sh" ]));
    probe "danger plus plan canonical chdir"
      (window2 "--chdir" canonical_cwd
         (ok_argv
            (argv_of
               ~options:{ isolated with filesystem_plan = Some plan }
               ~policy:danger ~command_cwd:alias_cwd [ "sh" ])));
    probe "danger no plan no chdir"
      (not
         (contains "--chdir"
            (ok_argv
               (argv_of ~options:isolated ~policy:danger
                  ~command_cwd:alias_cwd [ "sh" ]))));
    probe "chdir before cap drop"
      (before "--chdir" "--cap-drop"
         (ok_argv (argv_of ~command_cwd:alias_cwd [ "sh" ])));
    probe "proc mount after writable bind"
      (before "--bind" "--proc"
         (ok_argv
            (argv_of ~policy:workspace_write
               ~command_cwd:"/tmp" [ "sh" ])));
    probe "no proc drops proc"
      (not
         (contains "--proc"
            (ok_argv
               (argv_of
                  ~options:{ isolated with mount_proc = false }
                  [ "sh" ]))));
    (* launcher insertions *)
    probe "as pid 1 inserted"
      (insert_as_pid_1 ("bwrap" :: base)
       = "bwrap" :: "--as-pid-1" :: base);
    probe "as pid 1 absent without unshare pid"
      (let argv =
         ok_argv
           (argv_of
              ~options:{ isolated with inherit_pid_namespace = true }
              [ "sh" ])
       in
       insert_as_pid_1 ("bwrap" :: argv) = "bwrap" :: argv);
    probe "as pid 1 ignores command word"
      (let argv =
         ok_argv
           (argv_of
              ~options:{ isolated with inherit_pid_namespace = true }
              [ "--unshare-pid" ])
       in
       insert_as_pid_1 ("bwrap" :: argv) = "bwrap" :: argv);
    probe "argv0 before separator"
      (window2 "--argv0" "codex-linux-sandbox"
         (apply_inner_command_argv0_for_launcher base
            ~supports_argv0:true
            ~argv0_fallback_command:"/alias")
       && before "--argv0" "--"
            (apply_inner_command_argv0_for_launcher base
               ~supports_argv0:true
               ~argv0_fallback_command:"/alias"));
    probe "argv0 fallback rewrites inner program"
      (after_separator
         (apply_inner_command_argv0_for_launcher
            (ok_argv (argv_of [ "/opt/codex"; "--apply-seccomp-then-exec" ]))
            ~supports_argv0:false
            ~argv0_fallback_command:"/alias/codex-linux-sandbox")
       = [ "/alias/codex-linux-sandbox";
           "--apply-seccomp-then-exec" ]);
    probe "argv0 inserted exactly once"
      (List.length
         (List.filter
            (fun arg -> arg = "--argv0")
            (apply_inner_command_argv0_for_launcher base
               ~supports_argv0:true
               ~argv0_fallback_command:"/alias"))
       = 1
       && after_separator
            (apply_inner_command_argv0_for_launcher base
               ~supports_argv0:true
               ~argv0_fallback_command:"/alias")
          = [ "/bin/sh"; "-c"; "true" ]);
    probe "verify after inner program"
      (match
         insert_mount_verification
           [ "--ro-bind"; "/"; "/"; "--"; "/opt/codex";
             "--apply-seccomp-then-exec"; "--"; "sh" ]
           [ "--verify-fd-mount"; "9:/etc" ]
       with
       | Ok argv ->
           window2 "/opt/codex" "--verify-fd-mount" argv
           && window2 "9:/etc" "--apply-seccomp-then-exec" argv
       | Error _ -> false);
    probe "verify missing separator refused"
      (is_error
         (insert_mount_verification [ "bwrap" ]
            [ "--verify-fd-mount"; "9:/etc" ]));
    probe "verify missing inner refused"
      (is_error
         (insert_mount_verification [ "--" ]
            [ "--verify-fd-mount"; "9:/etc" ]));
    probe "verify untrusted stage refused"
      (is_error
         (insert_mount_verification [ "--"; "sh"; "-c"; "true" ]
            [ "--verify-fd-mount"; "9:/etc" ]));
    probe "verify stops at inner separator"
      (is_error
         (insert_mount_verification
            [ "--"; "/opt/codex"; "--";
              "--apply-seccomp-then-exec" ]
            [ "--verify-fd-mount"; "9:/etc" ]));
    probe "verify wording verbatim"
      (insert_mount_verification [ "bwrap" ] []
       = Error "bubblewrap argv is missing the command separator '--'"
       && insert_mount_verification [ "--"; "sh" ] []
          = Error
              "descriptor-backed mounts require the trusted inner \
               sandbox stage") ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
  && not platform_verified
