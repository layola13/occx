(* Platform spawn execution semantics, round 7: the exact stage
   order of the Linux bwrap helper, when seccomp is applied in each
   stage, how the managed-network proxy / domain allowlist is wired
   through the stages, and the seatbelt / Windows P2 registration
   table.  Decisions and orderings only; nothing here forks, execs,
   opens a socket, or installs a filter (12h hard rule: transcription
   only, no network/login/dialogue testing, no debugging).

   Upstream (openai/codex 52baeae):
   - codex-rs/linux-sandbox/src/linux_run_main.rs (run_main,
     run_bwrap_with_proc_fallback, start_bwrap_supervisors,
     supervise_child, build_inner_seccomp_command, exec_or_panic,
     exit_with_wait_status, preflight, route marker)
   - codex-rs/linux-sandbox/src/seccomp.rs
     (apply_seccomp_to_current_thread, network_seccomp_mode)
   - codex-rs/linux-sandbox/src/proxy_routing.rs
     (prepare_host_proxy_route_spec, activate_proxy_routes_in_netns,
     plan_proxy_routes, start_host_proxy_bridges, run_host_bridge,
     ConnectionSlots, copy_and_shutdown)
   - codex-rs/network-proxy/src/proxy.rs
     (ManagedNetworkSandboxContext), network_policy.rs
     (evaluate_host_policy_for_dial / evaluate_for_transaction),
     runtime.rs (configured_host_decision), connect_policy.rs
     (DialPolicy, TargetCheckedTcpConnector)
   - codex-rs/sandboxing/src/{seatbelt,windows,windows_mxc,spawn}.rs
     (P2 registration surface only)

   Reuse (iron rule): domain matching and the execpolicy domain
   compilation are reused from Codex_domain_matcher /
   Codex_execpolicy, proxy reason spellings from
   Codex_network_proxy, seatbelt/Windows parameter semantics from
   Codex_seatbelt_windows / Codex_platform_spawn / Codex_spawn_exec.
   ococ has no bwrap helper, seccomp stage machine, or managed
   proxy bridge to reuse (only the C-stub shape in sandbox_stubs.c,
   following ococ lib/spawn_stubs.c). *)

module Dm = Codex_domain_matcher
module Ep = Codex_execpolicy
module Np = Codex_network_proxy
module Ps = Codex_platform_spawn

(* ================================================================= *)
(* 1. run_main preamble: validation order                            *)
(* ================================================================= *)

(* The four ways run_main can finish.  Selection happens only after
   every preamble validation below has passed, in this order:
   inner (apply_seccomp_then_exec) first, then the full-write
   direct path, then the outer bwrap stage, then legacy landlock
   (reachable only with full disk write). *)
type helper_stage =
  | Stage_inner_seccomp (* re-entered inside bwrap; seccomp + fork *)
  | Stage_full_write_direct (* no bwrap; seccomp in-process, exec *)
  | Stage_outer_bwrap (* builds argv, supervisors, execs bwrap *)
  | Stage_legacy_landlock (* full-write only; seccomp, exec *)

let helper_stage_to_string = function
  | Stage_inner_seccomp -> "inner"
  | Stage_full_write_direct -> "full-write-direct"
  | Stage_outer_bwrap -> "outer-bwrap"
  | Stage_legacy_landlock -> "legacy-landlock"

(* How a preamble failure leaves the process.  Panic is Rust
   panic! (exit 101 with the panic payload on stderr); the bwrap
   build error path prints and exits 1; the cwd-identity check
   prints its own line and exits 1.  Clap parse errors (exit 2)
   happen inside LinuxSandboxCommand::parse, before all of these
   except caller_pid capture and tcp_net_setup::dispatch. *)
type failure_exit =
  | Exit_panic_101
  | Exit_bwrap_build_error_1
  | Exit_plain_1
  | Exit_clap_2
  | Exit_sigkill_137 (* 128 + SIGKILL, statm launcher-dead arm *)

let failure_exit_code = function
  | Exit_panic_101 -> 101
  | Exit_bwrap_build_error_1 -> 1
  | Exit_plain_1 -> 1
  | Exit_clap_2 -> 2
  | Exit_sigkill_137 -> 137

type preamble_failure = {
  pf_step : string; (* upstream step, in run_main order *)
  pf_message : string; (* verbatim wording ({} already rendered) *)
  pf_exit : failure_exit;
}

(* Inputs run_main validates, abstracted from the parsed command.
   Field order below is NOT validation order; [first_preamble_failure]
   encodes the upstream order. *)
type preamble_inputs = {
  inner_route_fd : int option;
  bundled_bwrap_fd : int option;
  route_take_ebadf : bool; (* EBADF on route take is tolerated *)
  route_take_other_error : string option;
  bundled_take_error : string option;
  inner_exe_fd : int option;
  inner_exe_close_error : string option;
  expected_cwd_identity : string option;
  cwd_metadata_error : string option;
  cwd_path_error : string option;
  cwd_path_matches : bool;
  cwd_identity_matches : bool;
  transparent_tcp : bool;
  managed_network_present : bool;
  use_legacy_landlock : bool;
  no_proc : bool;
  transparent_tcp_fd_nonempty : bool;
  apply_seccomp_then_exec : bool;
  command_empty : bool;
  verify_fd_mounts_nonempty : bool;
  verify_credential_procfs : bool;
  credential_procfs_error : string option;
  permission_profile_present : bool;
  full_disk_write : bool;
  credential_env_fd_present : bool;
  credential_paths_nonempty : bool;
  credential_env_fd_collides : bool;
  credential_env_claim_error : bool;
  projection_prepare_error : string option;
}

let preamble_inputs_default =
  { inner_route_fd = None;
    bundled_bwrap_fd = None;
    route_take_ebadf = false;
    route_take_other_error = None;
    bundled_take_error = None;
    inner_exe_fd = None;
    inner_exe_close_error = None;
    expected_cwd_identity = None;
    cwd_metadata_error = None;
    cwd_path_error = None;
    cwd_path_matches = true;
    cwd_identity_matches = true;
    transparent_tcp = false;
    managed_network_present = false;
    use_legacy_landlock = false;
    no_proc = false;
    transparent_tcp_fd_nonempty = false;
    apply_seccomp_then_exec = false;
    command_empty = false;
    verify_fd_mounts_nonempty = false;
    verify_credential_procfs = false;
    credential_procfs_error = None;
    permission_profile_present = true;
    full_disk_write = false;
    credential_env_fd_present = false;
    credential_paths_nonempty = false;
    credential_env_fd_collides = false;
    credential_env_claim_error = false;
    projection_prepare_error = None }

let pf step message exit = { pf_step = step; pf_message = message; pf_exit = exit }

(* Steps that always run, in order, before any validation can fail:
   caller_pid is captured first (the inner stage's parent-death
   check compares against it), then tcp_net_setup::dispatch may
   divert into the namespace-setup child, then clap parses. *)
let preamble_always_steps =
  [ "caller_pid = getppid()";
    "tcp_net_setup::dispatch()";
    "LinuxSandboxCommand::parse() (clap; exit 2 on error)" ]

(* First failing validation, exactly in run_main order.  Note the
   non-obvious orderings transcribed here:
   - descriptor distinctness/takes and the inner-exe close happen
     before the cwd identity check;
   - transparent-TCP shape checks happen before the empty-command
     check;
   - the empty-command check precedes the inner-stage-only
     verify-fd-mount check, which precedes the inner/legacy
     incompatibility check;
   - credential procfs verification precedes permission-profile
     resolution, which precedes the legacy full-write requirement,
     which precedes every credential-projection check. *)
let first_preamble_failure (i : preamble_inputs) : preamble_failure option =
  let allow_network_for_proxy = i.managed_network_present in
  if i.inner_route_fd <> None && i.inner_route_fd = i.bundled_bwrap_fd then
    Some
      (pf "distinct descriptors"
         "inner route socket and bundled bubblewrap require distinct \
          descriptors"
         Exit_panic_101)
  else if i.route_take_other_error <> None && not i.route_take_ebadf then
    Some
      (pf "take inner route socket"
         (Option.value i.route_take_other_error ~default:"")
         Exit_bwrap_build_error_1)
  else if i.bundled_take_error <> None then
    Some
      (pf "take bundled bwrap"
         (Option.value i.bundled_take_error ~default:"")
         Exit_bwrap_build_error_1)
  else if i.inner_exe_close_error <> None then
    Some
      (pf "close inner exe fd"
         (Printf.sprintf "close inner sandbox executable: %s"
            (Option.value i.inner_exe_close_error ~default:""))
         Exit_panic_101)
  else if i.expected_cwd_identity <> None && i.cwd_metadata_error <> None then
    Some
      (pf "cwd identity metadata"
         (Option.value i.cwd_metadata_error ~default:"")
         Exit_bwrap_build_error_1)
  else if i.expected_cwd_identity <> None && i.cwd_path_error <> None then
    Some
      (pf "cwd identity current_dir"
         (Option.value i.cwd_path_error ~default:"")
         Exit_bwrap_build_error_1)
  else if
    i.expected_cwd_identity <> None
    && not (i.cwd_path_matches && i.cwd_identity_matches)
  then
    Some
      (pf "cwd identity compare"
         "working directory changed after resolving relative TMPDIR"
         Exit_plain_1)
  else if
    i.transparent_tcp
    && ((not allow_network_for_proxy) || i.use_legacy_landlock || i.no_proc)
  then
    Some
      (pf "transparent tcp requirements"
         "transparent TCP requires managed networking, bubblewrap, and procfs"
         Exit_panic_101)
  else if
    i.transparent_tcp_fd_nonempty = (i.transparent_tcp && i.apply_seccomp_then_exec)
  then
    (* Fds are present exactly in the inner transparent stage; both
       other combinations (fds without that stage, that stage
       without fds) are the same panic. *)
    Some
      (pf "transparent tcp handoff shape"
         "invalid transparent TCP namespace handoff" Exit_panic_101)
  else if i.command_empty then
    Some (pf "command present" "No command specified to execute." Exit_panic_101)
  else if (not i.apply_seccomp_then_exec) && i.verify_fd_mounts_nonempty then
    Some
      (pf "verify-fd-mount inner only"
         "--verify-fd-mount is only supported in the inner sandbox stage"
         Exit_panic_101)
  else if i.apply_seccomp_then_exec && i.use_legacy_landlock then
    Some
      (pf "inner/legacy incompatible"
         "--apply-seccomp-then-exec is incompatible with --use-legacy-landlock"
         Exit_panic_101)
  else if i.verify_credential_procfs && i.credential_procfs_error <> None then
    Some
      (pf "credential procfs"
         (Printf.sprintf "unsafe credential procfs: %s"
            (Option.value i.credential_procfs_error ~default:""))
         Exit_panic_101)
  else if not i.permission_profile_present then
    Some
      (pf "resolve permission profile" "missing permission profile configuration"
         Exit_panic_101)
  else if i.use_legacy_landlock && not i.full_disk_write then
    Some
      (pf "legacy requires full write"
         "filesystem-restricted execution requires bubblewrap to isolate \
          app-server sockets"
         Exit_panic_101)
  else if
    i.credential_env_fd_present
    <> (i.credential_paths_nonempty || i.verify_credential_procfs)
  then
    Some
      (pf "credential env equivalence"
         "credential projection requires a sealed command environment"
         Exit_panic_101)
  else if i.credential_env_fd_present && i.credential_env_fd_collides then
    Some
      (pf "credential env fd collision" "invalid credential environment handoff"
         Exit_panic_101)
  else if i.credential_env_fd_present && i.credential_env_claim_error then
    Some
      (pf "credential env claim" "invalid protected command environment"
         Exit_panic_101)
  else if i.credential_paths_nonempty && i.full_disk_write then
    Some
      (pf "credential read-only root" "credential files require a read-only root"
         Exit_panic_101)
  else if i.credential_paths_nonempty && i.projection_prepare_error <> None then
    Some
      (pf "credential projection prepare"
         (Printf.sprintf "cannot prepare credential files: %s"
            (Option.value i.projection_prepare_error ~default:""))
         Exit_panic_101)
  else None

(* Stage selection after a clean preamble.  The full-write direct
   arm is skipped when managed networking is present: a managed
   context must go through bwrap even under a full-access profile,
   so the proxy bridges and netns exist.  Legacy is reached only
   when use_legacy_landlock (which the preamble already restricted
   to full disk write). *)
let select_stage (i : preamble_inputs) : helper_stage =
  if i.apply_seccomp_then_exec then Stage_inner_seccomp
  else if i.full_disk_write && not i.managed_network_present then
    Stage_full_write_direct
  else if not i.use_legacy_landlock then Stage_outer_bwrap
  else Stage_legacy_landlock

(* ================================================================= *)
(* 2. Seccomp mode + timing                                          *)
(* ================================================================= *)

type proxy_routing = Routing_explicit | Routing_transparent_tcp

let proxy_routing_of ~transparent_tcp =
  if transparent_tcp then Routing_transparent_tcp else Routing_explicit

type network_seccomp_mode =
  | Seccomp_restricted
  | Seccomp_proxy_routed of proxy_routing
  | Seccomp_vm_socket_restricted
  | Seccomp_none

(* seccomp.rs::should_install_network_seccomp +
   network_seccomp_mode + the VmSocketRestricted fallback in
   apply_seccomp_to_current_thread.  Managed networking forces a
   filter even when the network policy is enabled (fail-closed
   under DangerFullAccess); the VM-socket arm applies only when no
   network filter was selected AND the filesystem policy is not
   full-write (WSL2 interop socket reachability). *)
let network_seccomp_mode ~network_enabled ~managed_present ~proxy_routing
    ~full_disk_write : network_seccomp_mode =
  let should_install = (not network_enabled) || managed_present in
  if not should_install then
    if full_disk_write then Seccomp_none else Seccomp_vm_socket_restricted
  else
    match proxy_routing with
    | Some routing -> Seccomp_proxy_routed routing
    | None -> Seccomp_restricted

(* Inner stage only: proxy-routed seccomp is requested only when
   the managed context grants something the restricted filter
   would deny (local binding, loopback ports, or all unix
   sockets).  A grant-less managed context (older controller)
   keeps the restricted filter so network stays denied even under
   a full-access profile. *)
type managed_context = {
  mc_transparent_tcp : bool;
  mc_loopback_ports : int list;
  mc_allow_local_binding : bool;
  mc_allow_unix_sockets : string list;
  mc_dangerously_allow_all_unix_sockets : bool;
}

let managed_context_default =
  { mc_transparent_tcp = false;
    mc_loopback_ports = [];
    mc_allow_local_binding = false;
    mc_allow_unix_sockets = [];
    mc_dangerously_allow_all_unix_sockets = false }

let inner_use_proxy_seccomp (ctx : managed_context) : bool =
  ctx.mc_allow_local_binding
  || ctx.mc_loopback_ports <> []
  || ctx.mc_dangerously_allow_all_unix_sockets

let inner_proxy_routing ~transparent_tcp (ctx : managed_context option) :
    proxy_routing option =
  match ctx with
  | None -> None
  | Some ctx ->
      if inner_use_proxy_seccomp ctx then
        Some (proxy_routing_of ~transparent_tcp)
      else None

(* Where the filter lands relative to the other stage events.
   The load-bearing facts:
   - outer stage: NO seccomp in the outer helper at all; bwrap
     establishes mounts + netns first, the inner re-entry applies
     seccomp after the filesystem view exists;
   - inner stage: proxy route activation (claiming control fds,
     binding loopback listeners, env rewrite) happens BEFORE
     seccomp; transparent-TCP Relay::prepare happens AFTER
     seccomp; the command fork happens after both, so supervisor,
     relay and command all run under the filter;
   - full-write / legacy: seccomp in-process immediately before
     exec, no fork, no supervisor. *)
type seccomp_anchor =
  | Anchor_never_in_this_stage
  | Anchor_after_bwrap_mounts_before_fork
  | Anchor_immediately_before_exec

let seccomp_anchor_of_stage = function
  | Stage_outer_bwrap -> Anchor_never_in_this_stage
  | Stage_inner_seccomp -> Anchor_after_bwrap_mounts_before_fork
  | Stage_full_write_direct | Stage_legacy_landlock ->
      Anchor_immediately_before_exec

(* apply_seccomp_to_current_thread internal order: mode selection,
   then PR_SET_NO_NEW_PRIVS, then filter install.  No filter means
   no_new_privs is not set by this path either.  Error wording is
   stage-specific at the call site. *)
let seccomp_apply_steps ~mode =
  match mode with
  | Seccomp_none -> [ "no network filter selected; no_new_privs untouched" ]
  | _ ->
      [ "select NetworkSeccompMode";
        "prctl(PR_SET_NO_NEW_PRIVS, 1)";
        "build rule map (BTreeMap, x32 mirrors on x86_64)";
        "SeccompFilter::new(default Allow, match Errno(EPERM), arch)";
        "compile BPF program";
        "apply_filter on current thread (children inherit)" ]

let seccomp_failure_message stage err =
  match stage with
  | Stage_legacy_landlock ->
      Printf.sprintf "error applying legacy Linux sandbox restrictions: %s" err
  | Stage_inner_seccomp | Stage_full_write_direct ->
      Printf.sprintf "error applying Linux sandbox restrictions: %s" err
  | Stage_outer_bwrap ->
      (* Unreachable upstream: the outer stage never applies it. *)
      Printf.sprintf "error applying Linux sandbox restrictions: %s" err

(* ================================================================= *)
(* 3. Inner stage step order                                         *)
(* ================================================================= *)

type stage_step = {
  ss_actor : string;
  ss_action : string;
  ss_failure : string option; (* verbatim wording on failure *)
  ss_exit : failure_exit option;
}

let step actor action = { ss_actor = actor; ss_action = action; ss_failure = None; ss_exit = None }

let step_fail actor action failure exit =
  { ss_actor = actor; ss_action = action; ss_failure = Some failure; ss_exit = Some exit }

(* Inner stage, in order.  Conditional steps are included only
   when their gate holds, mirroring run_main. *)
let inner_stage_steps ~launcher_statm_nonempty ~managed_present
    ~transparent_tcp ~inherit_pid_namespace ~inner_exe_present
    ~credential_env_present : stage_step list =
  let steps = ref [] in
  let add s = steps := s :: !steps in
  if launcher_statm_nonempty then
    add
      (step "inner helper (PID 1)"
         "kill_on_parent_death(caller_pid): restore PDEATHSIG an \
          AppArmor exec transition may have cleared, before workers");
  if launcher_statm_nonempty then
    add
      (step_fail "inner helper"
         "read one statm byte per launcher fd: '1'..'9' continue, \
          '0' or ESRCH means launcher dead"
         "exit 128+SIGKILL on '0'/ESRCH; other bytes: failed to read \
          launcher statm: invalid statm size (exit 1)"
         Exit_sigkill_137);
  add
    (step_fail "inner helper" "verify_fd_mounts(--verify-fd-mount list)"
       "failed to verify descriptor-backed bubblewrap mount: {err}"
       Exit_panic_101);
  add
    (step_fail "inner helper"
       "capabilities(None): effective and permitted must both be empty"
       "Linux sandbox retained effective or permitted capabilities"
       Exit_panic_101);
  if credential_env_present then
    add
      (step_fail "inner helper"
         "read sealed command environment (carrier closed before \
          claiming proxy control descriptors)"
         "invalid protected command environment" Exit_panic_101);
  if managed_present then begin
    add
      (step_fail "inner helper"
         "require --proxy-route-spec"
         "managed proxy mode requires --proxy-route-spec" Exit_panic_101);
    add
      (step_fail "inner helper"
         "activate_proxy_routes_in_netns(spec, context): claim \
          control fds, bind loopback listeners, hand to host \
          bridges, rewrite proxy env values"
         "error activating Linux proxy routing bridge: {err}"
         Exit_panic_101)
  end;
  add
    (step_fail "inner helper"
       "apply_seccomp_to_current_thread(fs policy, network policy, \
        managed context, proxy routing iff grants present)"
       "error applying Linux sandbox restrictions: {e:?}" Exit_panic_101);
  if transparent_tcp then
    add
      (step_fail "inner helper"
         "Relay::prepare(transparent_tcp_fd, socks_bridge) AFTER \
          seccomp; TUN/resolver fds stay in the reaper"
         "failed to prepare transparent TCP: {err}" Exit_panic_101);
  if inner_exe_present || (transparent_tcp && inherit_pid_namespace) then
    add
      (step_fail "inner helper"
         "disable_process_dumping (pinned exe / relay fds private \
          through /proc/<pid>)"
         "failed to protect the sandbox supervisor: {err}" Exit_panic_101);
  add
    (step "inner helper"
       "block forwarded signals (HUP/INT/QUIT/TERM mask) before fork");
  add
    (step_fail "inner helper" "fork command child"
       "failed to fork sandboxed command: {err}" Exit_panic_101);
  add
    (step "command child"
       (if transparent_tcp && inherit_pid_namespace then
          "kill_on_parent_death(supervisor); drop relay; block on \
           readiness byte; reset forwarded handlers; restore mask; \
           exec (credential env exec if present)"
        else if transparent_tcp then
          "drop relay; block on readiness byte; reset forwarded \
           handlers; restore mask; exec"
        else
          "reset forwarded handlers to default; restore mask; exec \
           (credential env exec if present)"));
  if transparent_tcp && inherit_pid_namespace then begin
    add
      (step_fail "supervisor"
         "setpgid(command, command): workload gets its own group \
          inside bwrap's session while still waiting on readiness"
         "failed to set transparent TCP workload process group: {err}"
         Exit_panic_101);
    add (step "supervisor" "install signal forwarders to command pid");
    add
      (step_fail "supervisor" "fork relay child"
         "failed to fork transparent TCP relay: {err}" Exit_panic_101);
    add
      (step "relay child"
         "reset handlers; kill_on_parent_death(supervisor); restore \
          mask; relay.serve(); park forever");
    add
      (step "supervisor"
         "drop relay + readiness writer (early relay failure closes \
          the startup pipe); restore mask; waitpid(-1)");
    add
      (step "supervisor"
         "relay exited first: print 'transparent TCP relay exited \
          before the command', SIGKILL command group, reap; else \
          SIGKILL relay, reap; restore forwarders under blocked \
          mask; exit_with_wait_status(command status)")
  end
  else begin
    add (step "supervisor" "install signal forwarders to command pid");
    if transparent_tcp then
      add
        (step_fail "supervisor"
           "drop readiness reader; relay.serve() in supervisor"
           "failed to start transparent TCP relay: {err}" Exit_panic_101);
    add (step "supervisor" "restore signal mask");
    add
      (step "supervisor"
         "waitpid(-1) loop: non-command reap continues; command reap \
          blocks mask, restores forwarders, restores mask, \
          exit_with_wait_status")
  end;
  List.rev !steps

(* ================================================================= *)
(* 4. Outer stage step order + supervisor chain                      *)
(* ================================================================= *)

type bwrap_network_mode = Bwrap_proxy_only | Bwrap_full_access | Bwrap_isolated
  | Bwrap_prepared_proxy

(* bwrap_network_mode + the transparent override in run_main. *)
let outer_network_mode ~transparent_tcp ~network_enabled ~managed_present :
    bwrap_network_mode =
  if transparent_tcp then Bwrap_prepared_proxy
  else if managed_present then Bwrap_proxy_only
  else if network_enabled then Bwrap_full_access
  else Bwrap_isolated

(* Outer stage, in order (run_main tail + run_bwrap_with_proc_fallback). *)
let outer_stage_steps ~managed_present ~transparent_tcp ~projection_present
    ~mount_proc ~inherit_pid_namespace : stage_step list =
  let steps = ref [] in
  let add s = steps := s :: !steps in
  if managed_present then
    add
      (step_fail "outer helper"
         "prepare_host_proxy_route_spec(context, routing) BEFORE \
          building bwrap argv: plan routes from env, socketpair per \
          endpoint, serialize route spec for the inner stage"
         "failed to prepare host proxy routing bridge: {err}"
         Exit_panic_101);
  add
    (step "outer helper"
       (Printf.sprintf
          "BwrapOptions: register_targets=true, mount_proc = !no_proc \
           && !inherit_pid_namespace (inherit=%b), network mode, WSL \
           interop/WSLg masks, implicit tmpdir root, expected helper \
           mounts"
          inherit_pid_namespace));
  add
    (step_fail "outer helper"
       "build_inner_seccomp_command(program, cwd, profile JSON, \
        managed context + route spec, command)"
       "failed to serialize permission profile: {err} / managed \
        proxy mode requires a proxy route spec"
       Exit_panic_101);
  add
    (step "outer helper"
       "insert --expected-cwd-identity at argv index 1, then \
        --inherit-pid-namespace at index 1 (so inherit precedes \
        expected-cwd in the final inner argv)");
  if transparent_tcp then
    add
      (step_fail "outer helper"
         "tcp_net_setup::resolver_mount overlay prepared first"
         "failed to prepare transparent TCP namespace: {err}"
         Exit_panic_101);
  add
    (step_fail "outer helper"
       "signal(SIGCHLD, SIG_DFL): an inherited SIG_IGN would \
        auto-reap bwrap (and the preflight child) before wait"
       "failed to reset SIGCHLD: {err}" Exit_panic_101);
  add
    (step "outer helper"
       "initialize_bwrap_launcher BEFORE proc preflight (preflight \
        policy omits writable roots): system vs bundled selection, \
        FdMountSupport RequireNative iff credential projection");
  if (not transparent_tcp) && (not projection_present) && mount_proc then
    add
      (step "outer helper"
         "preflight proc mount (restricted :minimal policy, true \
          command, same WSL masks); on proc-mount failure silently \
          set mount_proc=false and continue (no stderr leak)");
  add
    (step_fail "outer helper"
       "build_bwrap_argv(inner command, fs policy, cwds, options \
        + file overlay)"
       "error building bubblewrap command: {err} (exit 1; EMFILE \
        adds the RLIMIT_NOFILE hint line first)"
       Exit_bwrap_build_error_1);
  if projection_present then
    add
      (step_fail "outer helper" "credential Projection::apply(bwrap args)"
         "cannot mount credential files: {err}" Exit_panic_101);
  add (step "outer helper" "block forwarded-signal mask");
  add
    (step_fail "outer helper"
       "register synthetic mounts under registry lock (or refuse: \
        synthetic targets without a registry)"
       "cannot coordinate sandbox mount points" Exit_bwrap_build_error_1);
  add
    (step "outer helper"
       "drop registry lock before forking, including before any \
        bridge starts");
  add
    (step "outer helper"
       "ProxyOnly/PreparedProxy with no registrations: \
        kill_on_parent_death(caller_pid) in the launcher itself");
  add
    (step "outer helper"
       "start_bwrap_supervisors: proxy supervisor -> mount-cleanup \
        supervisor -> process that execs bwrap");
  add
    (step "bwrap-exec process"
       "track_launcher (statm fd) unless inherit_pid_namespace; \
        extend mounts with file overlay; pin inner helper if \
        visible else apply inner argv0; write route marker bytes; \
        exec_bwrap");
  List.rev !steps

(* Supervisor chain shape.  Each present supervisor forks once;
   the parent supervises, the child continues toward bwrap.
   track_launcher runs before EACH supervisor fork and once more
   in the final bwrap-exec process, so the inner argv accumulates
   one --launcher-statm-fd per layer (inserted at the same index,
   command_index+1, so later insertions precede earlier ones).
   With inherit_pid_namespace track_launcher is a no-op. *)
type supervisor_layer =
  | Layer_proxy_supervisor
  | Layer_mount_cleanup_supervisor
  | Layer_bwrap_exec

let supervisor_chain ~bridges_nonempty ~registrations_nonempty :
    supervisor_layer list =
  (if bridges_nonempty then [ Layer_proxy_supervisor ] else [])
  @ (if registrations_nonempty then [ Layer_mount_cleanup_supervisor ] else [])
  @ [ Layer_bwrap_exec ]

let statm_fd_count ~bridges_nonempty ~registrations_nonempty
    ~inherit_pid_namespace : int =
  if inherit_pid_namespace then 0
  else
    (if bridges_nonempty then 1 else 0)
    + (if registrations_nonempty then 1 else 0)
    + 1

(* fork_supervised_child / supervise_child ordering. *)
let supervised_fork_steps =
  [ step_fail "supervisor parent" "fork"
      "failed to fork for bubblewrap: {err}" Exit_panic_101;
    step "supervised child"
      "reset forwarded handlers to default; setpgid(0,0) own \
       process group; kill_on_parent_death(parent)";
    step "supervisor parent"
      "install signal forwarders to child pid (replays any pending \
       forwarded signal); restore setup mask";
    step "supervisor parent" "waitpid(child) (EINTR retries)";
    step "supervisor parent"
      "block forwarded mask; clear child-pid slot; run cleanup \
       (mount cleanup supervisor only; proxy supervisor cleanup is \
       a no-op closure); restore forwarders; restore mask; \
       exit_with_wait_status" ]

let forwarded_signals = [ "SIGHUP"; "SIGINT"; "SIGQUIT"; "SIGTERM" ]

(* send_signal_to_bwrap_child: group first, then the pid itself;
   both best-effort. *)
let forwarded_signal_targets pid = [ -pid; pid ]

(* exit_with_wait_status: exited -> exit(code); signaled -> reset
   that signal to SIG_DFL and re-raise on self, falling back to
   exit(128+signal); anything else -> exit(1). *)
type wait_status = Wait_exited of int | Wait_signaled of int | Wait_other

type exit_action =
  | Exit_with_code of int
  | Reraise_signal_then_code of int (* signal; fallback 128+signal *)

let exit_action_of_status = function
  | Wait_exited code -> Exit_with_code code
  | Wait_signaled signal -> Reraise_signal_then_code signal
  | Wait_other -> Exit_with_code 1

let exit_fallback_code = function
  | Exit_with_code code -> code
  | Reraise_signal_then_code signal -> 128 + signal

(* build_inner_seccomp_command argv, exact order.  The managed
   arm panics if the route spec is missing; that check happens
   while building, after the profile JSON is serialized. *)
let build_inner_argv ~program ~sandbox_policy_cwd ~command_cwd
    ~permission_profile_json ~managed_network_json ~proxy_route_spec ~command :
    (string list, string) result =
  let head =
    [ program; "--sandbox-policy-cwd"; sandbox_policy_cwd ]
    @ (match command_cwd with
       | Some cwd -> [ "--command-cwd"; cwd ]
       | None -> [])
    @ [ "--permission-profile"; permission_profile_json;
        "--apply-seccomp-then-exec" ]
  in
  match managed_network_json with
  | None -> Ok (head @ ("--" :: command))
  | Some json -> (
      match proxy_route_spec with
      | None -> Error "managed proxy mode requires a proxy route spec"
      | Some spec ->
          Ok
            (head
             @ [ "--managed-network"; json; "--proxy-route-spec"; spec; "--" ]
             @ command))

(* Index-1 insertions after build: expected-cwd first, then
   inherit-pid, so inherit ends up first. *)
let insert_inner_head_flags argv ~expected_cwd_identity
    ~transparent_tcp ~inherit_pid_namespace =
  let insert_at_1 flag = function
    | prog :: rest -> prog :: flag :: rest
    | [] -> [ flag ]
  in
  let argv =
    match expected_cwd_identity with
    | Some identity ->
        insert_at_1
          (Printf.sprintf "--expected-cwd-identity=%s" identity)
          argv
    | None -> argv
  in
  if transparent_tcp && inherit_pid_namespace then
    insert_at_1 "--inherit-pid-namespace" argv
  else argv

(* apply_inner_command_argv0_for_launcher: with --argv0 support,
   splice [--argv0; codex-linux-sandbox] immediately before the
   bwrap "--" separator; without it, overwrite the inner command
   word (separator+1) with the current process argv0.  A missing
   separator or missing inner command panics verbatim. *)
let linux_sandbox_arg0 = "codex-linux-sandbox"

let apply_inner_argv0 ~supports_argv0 ~argv0_fallback argv :
    (string list, string) result =
  let rec find_sep idx = function
    | [] -> None
    | "--" :: _ -> Some idx
    | _ :: rest -> find_sep (idx + 1) rest
  in
  match find_sep 0 argv with
  | None -> Error "bubblewrap argv is missing command separator '--'"
  | Some sep ->
      if supports_argv0 then
        let rec splice idx = function
          | [] -> []
          | x :: rest ->
              if idx = sep then "--argv0" :: linux_sandbox_arg0 :: x :: rest
              else x :: splice (idx + 1) rest
        in
        Ok (splice 0 argv)
      else if sep + 1 >= List.length argv then
        Error "bubblewrap argv is missing inner command after '--'"
      else
        Ok
          (List.mapi
             (fun idx arg -> if idx = sep + 1 then argv0_fallback else arg)
             argv)

(* track_launcher insertion: statm fd flag goes at
   command_index+1 (right after the inner program word), and the
   fd joins preserved_files.  Failure to open /proc/self/statm
   prints and exits 1 (not a panic). *)
let track_launcher_insert argv ~statm_fd =
  let rec find_sep idx = function
    | [] -> None
    | "--" :: _ -> Some idx
    | _ :: rest -> find_sep (idx + 1) rest
  in
  match find_sep 0 argv with
  | None -> Error "bubblewrap argv is missing command separator '--'"
  | Some sep ->
      let flag = Printf.sprintf "--launcher-statm-fd=%d" statm_fd in
      let at = sep + 2 in
      let rec go idx = function
        | [] -> if idx = at then [ flag ] else []
        | x :: rest -> if idx = at then flag :: x :: rest else x :: go (idx + 1) rest
      in
      Ok (go 0 argv)

let track_launcher_failure err =
  Printf.sprintf "failed to open launcher statm: %s" err

(* Inner route marker: 'P' path launch, 'F' fd-pinned launch,
   'R' fd-pinned but install path identity changed (or vanished)
   under a system bwrap.  A second byte reports host-modifiable
   state of the system candidate: W writable, S sealed/static,
   U unknown; bundled launches write only the route byte.  Writes
   are best-effort (errors ignored). *)
type route_marker = Route_path | Route_fd | Route_fd_replaced

let route_marker_byte = function
  | Route_path -> 'P'
  | Route_fd -> 'F'
  | Route_fd_replaced -> 'R'

let inner_route_marker ~fd_pinned ~system_bwrap ~identity_changed
    ~install_path_missing : route_marker =
  if not fd_pinned then Route_path
  else if system_bwrap && (identity_changed || install_path_missing) then
    Route_fd_replaced
  else Route_fd

type host_access_byte = Host_writable | Host_static | Host_unknown

let host_access_byte = function
  | Host_writable -> 'W'
  | Host_static -> 'S'
  | Host_unknown -> 'U'

let route_report_bytes ~marker ~system_candidate =
  match system_candidate with
  | None -> [ route_marker_byte marker ]
  | Some access -> [ route_marker_byte marker; host_access_byte access ]

(* Proc preflight failure matcher: a line "Can't mount proc on
   <dest>: <errno wording>" with dest /newroot/proc (bwrap 0.12)
   or /proc and one of three errno spellings.  Anything else is
   not a proc failure and the real run keeps mount_proc=true.
   Preflight stderr capture is bounded at 64KiB; a signaled
   preflight child re-raises via exit_with_wait_status. *)
let max_preflight_stderr_bytes = 64 * 1024

let is_proc_mount_failure stderr =
  (* Upstream split_once: the diagnostic may follow a "bwrap: "
     prefix anywhere in the line; destination and errno wording
     must match exactly after the ": " separator. *)
  let find_sub s sub =
    let ls = String.length s and lsub = String.length sub in
    let rec go i =
      if i + lsub > ls then None
      else if String.sub s i lsub = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  List.exists
    (fun line ->
      let prefix = "Can't mount proc on " in
      match find_sub line prefix with
      | None -> false
      | Some at ->
          let rest =
            String.sub line (at + String.length prefix)
              (String.length line - at - String.length prefix)
          in
          (match find_sub rest ": " with
           | None -> false
           | Some colon ->
               let dest = String.sub rest 0 colon in
               let diag =
                 String.sub rest (colon + 2)
                   (String.length rest - colon - 2)
               in
               (dest = "/newroot/proc" || dest = "/proc")
               && List.mem diag
                    [ "Invalid argument"; "Operation not permitted";
                      "Permission denied" ]))
    (List.map
       (fun line ->
         let n = String.length line in
         if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
         else line)
       (String.split_on_char '\n' stderr))

let preflight_gate ~transparent_tcp ~projection_present ~mount_proc : bool =
  (not transparent_tcp) && (not projection_present) && mount_proc

let resolve_true_command ~usr_bin_true_exists ~bin_true_exists =
  if usr_bin_true_exists then "/usr/bin/true"
  else if bin_true_exists then "/bin/true"
  else "true"

(* exit_with_bwrap_build_error: EMFILE gets the descriptor hint
   line before the generic line; always exit 1. *)
let bwrap_build_error_lines ~is_emfile err =
  (if is_emfile then
     [ "Bubblewrap needs an open descriptor for each pinned bind. \
        Increase RLIMIT_NOFILE or reduce the number of grants." ]
   else [])
  @ [ Printf.sprintf "error building bubblewrap command: %s" err ]

(* exec_or_panic: CString conversion panics first (program, then
   each arg), execvp (PATH search), failure panics with the
   program word. *)
let exec_failure_message program err =
  Printf.sprintf "Failed to execvp %s: %s" program err

(* ================================================================= *)
(* 5. Managed proxy wiring: outer prepare -> bridge -> inner activate *)
(* ================================================================= *)

(* prepare_host_proxy_route_spec decision order:
   1. disable_process_dumping (outer supervisor holds credential);
   2. extract attribution token + plan routes from env (token env
      key removed from the process env before bridges/bwrap start,
      whether or not planning then fails);
   3. transparent TCP with no loopback ports is PermissionDenied;
   4. routes empty while ports granted is InvalidInput, wording
      split on whether any proxy config was present;
   5. one socketpair bridge per distinct endpoint (BTreeMap by
      endpoint), both ends moved above stdio; route entries keep
      plan order (sorted by env key), aliases share a bridge;
   6. serialize {routes:[{env_key, control_fd}]} as the spec. *)
type prepare_outcome =
  | Prepare_ok of { bridge_endpoints : string list; route_env_keys : string list }
  | Prepare_error of { kind : string; message : string }

let prepare_decision ~transparent_tcp ~loopback_ports ~has_proxy_config
    ~(routes : (string * string) list) (* (env_key, endpoint) plan order *) :
    prepare_outcome =
  if transparent_tcp && loopback_ports = [] then
    Prepare_error
      { kind = "PermissionDenied";
        message =
          "transparent TCP proxy endpoint is outside the managed sandbox \
           context" }
  else if routes = [] && loopback_ports <> [] then
    Prepare_error
      { kind = "InvalidInput";
        message =
          (if has_proxy_config then
             "managed proxy mode requires a proxy endpoint on an allowed \
              loopback port"
           else "managed proxy mode requires proxy environment variables") }
  else
    let endpoints =
      List.fold_left
        (fun acc (_, endpoint) ->
          if List.mem endpoint acc then acc else acc @ [ endpoint ])
        [] routes
    in
    Prepare_ok
      { bridge_endpoints = List.sort String.compare endpoints;
        route_env_keys = List.map fst routes }

(* plan_proxy_routes per env entry: non-proxy keys skipped (exact
   PROXY_ENV_KEYS spelling that is also a URL key, case-insensitive
   against the URL table only); blank values skipped without
   setting has_proxy_config; non-loopback endpoints set
   has_proxy_config but produce no route; loopback endpoint with
   no granted ports is silently dropped (fail closed); loopback
   endpoint on an ungranted port is PermissionDenied.  Routes are
   sorted by env key at the end (env iteration order is a HashMap,
   so the sort is what makes the spec deterministic). *)
type route_plan_entry =
  | Plan_skip_not_proxy_key
  | Plan_skip_blank
  | Plan_config_only (* has_proxy_config, no route *)
  | Plan_route of string (* endpoint *)
  | Plan_denied_ungranted_port

let plan_entry ~is_proxy_key ~value_blank ~loopback_endpoint ~loopback_ports :
    route_plan_entry =
  if not is_proxy_key then Plan_skip_not_proxy_key
  else if value_blank then Plan_skip_blank
  else
    match loopback_endpoint with
    | None -> Plan_config_only
    | Some (endpoint, port) ->
        if loopback_ports = [] then Plan_config_only
        else if not (List.mem port loopback_ports) then
          Plan_denied_ungranted_port
        else Plan_route endpoint

let plan_denied_message = "proxy endpoint is outside the managed sandbox context"

(* Loopback endpoint parsing: scheme optional (http assumed),
   host must be localhost / 127.0.0.1 / ::1 (case-insensitive
   localhost), port defaults by scheme, port 0 rejected. *)
let default_proxy_port scheme =
  match String.lowercase_ascii scheme with
  | "https" -> 443
  | "socks5" | "socks5h" | "socks4" | "socks4a" -> 1080
  | _ -> 80

let is_loopback_host host =
  String.lowercase_ascii host = "localhost" || host = "127.0.0.1" || host = "::1"

(* activate_proxy_routes_in_netns decision order (inner stage,
   before seccomp):
   1. parse spec JSON;
   2. routes-empty must equal ports-empty, else InvalidInput;
   3. per distinct control fd, in route order: fd <= stderr is
      InvalidInput; F_GETFD must succeed; claim once (aliases
      share), set FD_CLOEXEC, 30s read timeout, bind ephemeral
      127.0.0.1 listener (lo-up retry on EADDRNOTAVAIL/ENETUNREACH),
      send listener over the control channel, read ready byte
      (must be 1); loop scope closes control + listener copies so
      neither reaches the reaper or the command;
   4. per route: env value must exist, rewrite host/port to the
      local listener, ALL_PROXY socks5/socks5h records the SOCKS
      bridge address for transparent TCP, set env var. *)
let handoff_timeout_secs = 30
let host_bridge_ready_byte = 1

type activate_failure = { af_kind : string; af_message : string }

let activate_shape_check ~routes_empty ~loopback_ports : activate_failure option =
  if routes_empty <> (loopback_ports = []) then
    Some
      { af_kind = "InvalidInput";
        af_message = "proxy routes do not match the managed loopback port policy" }
  else None

let activate_fd_check fd : activate_failure option =
  if fd <= 2 then
    Some
      { af_kind = "InvalidInput";
        af_message = "proxy bootstrap channel must not use standard descriptors" }
  else None

let activate_ready_check byte : activate_failure option =
  if byte <> host_bridge_ready_byte then
    Some { af_kind = "Other"; af_message = "host bridge did not accept its listener" }
  else None

let activate_missing_env_message key =
  Printf.sprintf "missing proxy env key %s" key

let activate_rewrite_failure_message key =
  Printf.sprintf "could not rewrite proxy URL for env key %s" key

(* Distinct control fds in first-seen route order (claim-once). *)
let distinct_control_fds routes =
  List.fold_left
    (fun acc fd -> if List.mem fd acc then acc else acc @ [ fd ])
    [] routes

(* SOCKS bridge detection: only ALL_PROXY (exact spelling) with a
   socks5/socks5h scheme after rewrite. *)
let is_socks_bridge_route ~env_key ~rewritten_scheme =
  env_key = "ALL_PROXY"
  && (rewritten_scheme = "socks5h" || rewritten_scheme = "socks5")

(* start_host_proxy_bridges order: per bridge, drop sandbox end;
   first bridge clones stderr then detaches stdio before any
   worker; spawn "codex-proxy" thread that privatizes its fd
   table, signals ready, then run_host_bridge; if the ready
   signal never arrives, join and respawn without privatization.
   Startup failure is reported on the cloned stderr, not fatal to
   the supervisor. *)
let bridge_thread_name = "codex-proxy"

let bridge_start_failure_line err =
  Printf.sprintf "failed to start host proxy bridges: %s" err

(* run_host_bridge: receive listener, write ready byte, drop
   control; accept loop keeps the listener on EMFILE/ENFILE after
   a 100ms sleep, other accept errors return; per connection,
   connect upstream first, write attribution frame before any
   application byte (failure drops the connection), then
   bidirectional copy. *)
let bridge_accept_retry_ms = 100
let connection_slots_max = 128

(* ConnectionSlots::spawn: explicit routing try-acquires (drop
   the connection at capacity), transparent TCP blocks in the
   accept loop before allocating a thread or upstream socket. *)
type slot_acquire = Slot_try_drop_at_capacity | Slot_blocking

let slot_acquire_of_routing = function
  | Routing_explicit -> Slot_try_drop_at_capacity
  | Routing_transparent_tcp -> Slot_blocking

(* copy_and_shutdown: copy to EOF, shutdown destination write,
   signal done; on copy error, wait up to 1s for the peer
   direction to flush, then shutdown both directions. *)
let copy_peer_flush_timeout_secs = 1

(* ================================================================= *)
(* 6. Domain allowlist wiring (execpolicy -> proxy -> dial)          *)
(* ================================================================= *)

(* Source of domain entries, in wiring order: execpolicy
   network_rule entries compile last-wins per host into
   allowed/denied lists (Prompt decisions contribute nothing);
   config domains carry allow/deny/review entries; the runtime
   builds deny/review/allow pattern sets from them. *)
let execpolicy_domain_lists policy = Ep.compiled_network_domains policy

type host_block_reason =
  | Block_denied (* explicit deny entry *)
  | Block_not_allowed (* no allow entry, or review entry present *)
  | Block_not_allowed_local

let host_block_reason_to_string = function
  | Block_denied -> Np.reason_denied
  | Block_not_allowed -> Np.reason_not_allowed
  | Block_not_allowed_local -> Np.reason_not_allowed_local

type configured_decision =
  | Configured_allowed
  | Configured_blocked of host_block_reason

(* runtime.rs::configured_host_decision: explicit deny wins over
   review and allow, including equivalent numeric hosts (deny set
   restricts the numeric IP); a review match demotes an allow to
   NotAllowed (the decider may still approve); otherwise allow
   must match (host or unscoped-IP form). *)
let configured_host_decision ~deny_match ~deny_restricts_numeric ~review_match
    ~review_restricts_numeric ~allow_match : configured_decision =
  if deny_match || deny_restricts_numeric then
    Configured_blocked Block_denied
  else if (not review_match) && (not review_restricts_numeric) && allow_match
  then Configured_allowed
  else Configured_blocked Block_not_allowed

(* Same decision over compiled pattern sets, reusing the domain
   matcher.  [numeric_ip] is the canonical numeric form of the
   host when it has one. *)
let configured_decision_of_sets ~deny ~review ~allow ~host ~numeric_ip :
    configured_decision =
  let restricts set =
    match numeric_ip with
    | Some ip -> Dm.restricts_ip set ip
    | None -> false
  in
  configured_host_decision ~deny_match:(Dm.is_match deny host)
    ~deny_restricts_numeric:(restricts deny)
    ~review_match:(Dm.is_match review host)
    ~review_restricts_numeric:(restricts review)
    ~allow_match:(Dm.is_match allow host)

type decider_outcome =
  | Decider_allow
  | Decider_deny of string (* reason *)

type evaluate_outcome = {
  ev_allow : bool;
  ev_policy_override : bool;
  ev_source : string; (* "baseline_policy" | "decider" *)
  ev_reason : string;
  ev_dial_authorization : string option;
      (* "approved" | "require_allowlist"; present only on allow
         when a dial target was supplied *)
}

(* network_policy.rs::evaluate_for_transaction order:
   - configured Allowed: allow, no decider call, baseline source;
   - Blocked(NotAllowed) with a decider: attribute the request
     (environment/execution ids), ask (transaction review only
     when the decider reviews AND a transaction is held; mismatch
     denies request_not_reviewable); a decider Allow is rechecked
     against explicit-deny/private policy under Approved
     authorization and can be demoted to a baseline deny;
     surviving Allow is a policy override;
   - Blocked(other reason): baseline deny, decider never asked;
   - Blocked(NotAllowed) without decider: baseline deny;
   - audit event always emitted (domain scope) before returning;
   - DialPolicy inserted into extensions only on Allow, with
     Approved authorization iff override. *)
let evaluate_host_policy ~configured ~has_decider ~decider_reviews
    ~has_transaction ~decider_decision ~recheck_blocked_reason ~has_dial_target
    : evaluate_outcome =
  let finish ~allow ~override ~source ~reason =
    { ev_allow = allow;
      ev_policy_override = override;
      ev_source = source;
      ev_reason = reason;
      ev_dial_authorization =
        (if allow && has_dial_target then
           Some (if override then "approved" else "require_allowlist")
         else None) }
  in
  match configured with
  | Configured_allowed ->
      finish ~allow:true ~override:false ~source:"baseline_policy"
        ~reason:"allow"
  | Configured_blocked Block_not_allowed when has_decider -> (
      let decision =
        match (decider_reviews, has_transaction) with
        | true, true | false, false -> decider_decision
        | true, false | false, true -> Decider_deny "request_not_reviewable"
      in
      match decision with
      | Decider_allow -> (
          match recheck_blocked_reason with
          | Some reason ->
              finish ~allow:false ~override:false ~source:"baseline_policy"
                ~reason:(host_block_reason_to_string reason)
          | None ->
              finish ~allow:true ~override:true ~source:"decider"
                ~reason:Np.reason_not_allowed)
      | Decider_deny reason ->
          finish ~allow:false ~override:false ~source:"decider" ~reason)
  | Configured_blocked reason ->
      finish ~allow:false ~override:false ~source:"baseline_policy"
        ~reason:(host_block_reason_to_string reason)

(* connect_policy.rs dial-time recheck: an upstream-proxy target
   bypasses the checked connector entirely; otherwise each
   resolved address is checked (resolved-target policy, then
   non-public gate) before dialing.  Attempts bitmask: BLOCKED=1,
   DIALED=2; the blocked audit + ResolvedTargetsDenied error fire
   only when the overall result failed, attempts is exactly
   BLOCKED (no address was ever dialed), and a DialPolicy was
   present. *)
let attempts_blocked_bit = 1
let attempts_dialed_bit = 2

let dial_address_blocked ~resolved_target_blocked ~is_non_public
    ~allows_non_public : bool =
  resolved_target_blocked || (is_non_public && not allows_non_public)

(* allows_non_public_target: allow_local_binding short-circuits;
   otherwise the target host must literally match the non-public
   address (IP equality, or localhost + loopback) AND the host
   policy must allow it under the dial authorization. *)
let allows_non_public_target ~allow_local_binding ~target_matches_addr
    ~host_policy_allowed : bool =
  allow_local_binding || (target_matches_addr && host_policy_allowed)

let resolved_targets_denied_message =
  "all resolved addresses were blocked by network policy"

let dial_blocked_audit_fires ~result_is_error ~attempts ~has_dial_policy : bool =
  result_is_error && attempts = attempts_blocked_bit && has_dial_policy

(* DialPolicy::for_target matching: same port, and host equal
   after trimming root dots / case; SOCKS5 name-that-is-an-IPv4-
   literal matches the rebuilt IP authority; never a DNS answer. *)
let dial_policy_host_matches ~policy_host ~target_host ~policy_is_socks5_tcp
    ~target_is_ipv4_literal : bool =
  let trim_dots s =
    let n = ref (String.length s) in
    while !n > 0 && s.[!n - 1] = '.' do
      decr n
    done;
    String.sub s 0 !n
  in
  let norm s = String.lowercase_ascii (trim_dots s) in
  norm policy_host = norm target_host
  || (policy_is_socks5_tcp && target_is_ipv4_literal
      && norm policy_host = norm target_host)

(* ================================================================= *)
(* 7. Seatbelt / Windows P2 registration                             *)
(* ================================================================= *)

(* P2 platforms are registered, not executed: parameter semantics
   live in Codex_seatbelt_windows / Codex_platform_spawn /
   Codex_spawn_exec; this table records the stage order each
   backend would run, where its enforcement is applied (the
   seccomp-timing analogue), and the off-platform refusal. *)
type p2_backend = {
  p2_name : string;
  p2_upstream : string list;
  p2_plan : string; (* OCCX task *)
  p2_stage_order : string list;
  p2_enforcement_timing : string;
  p2_off_platform : string;
  p2_transcribed_in : string;
}

let seatbelt_registration =
  { p2_name = "macos-seatbelt";
    p2_upstream =
      [ "sandboxing/src/seatbelt.rs";
        "sandboxing/src/seatbelt_credential_files.rs";
        "sandboxing/src/seatbelt_daemon.rs";
        "sandboxing/src/seatbelt_scratch.rs";
        "sandboxing/src/spawn.rs (macOS arm)" ];
    p2_plan = "OCCX-057";
    p2_stage_order =
      [ "prepare: select profile (base/network/preferences/\
         platform-defaults/TLS-trust sections in order)";
        "build SBPL rules + -D path parameters (protected \
         ancestors/entries, unix-socket policy, proxy inputs, \
         credential-file parameters with 16-file cap)";
        "validate writable-root symlinks and credential hardlink/\
         symlink-ancestor rules";
        "argv: /usr/bin/sandbox-exec -p <profile> [-D name=path]* \
         -- <command>";
        "spawn via pipe/PTY backend (tty wins over stdin_open)" ];
    p2_enforcement_timing =
      "kernel applies the SBPL profile at sandbox-exec exec, \
       before the command image runs; no helper re-entry and no \
       seccomp analogue — proxy reachability is a profile network \
       rule, not a bridge";
    p2_off_platform =
      "seatbelt session spawn is macOS-only; off-platform prepare \
       returns the registered refusal wording";
    p2_transcribed_in =
      "Codex_seatbelt_windows (profile/argv), Codex_platform_spawn \
       (session argv), Codex_spawn_exec (pipe/PTY parameters)" }

let windows_registration =
  { p2_name = "windows-restricted-token";
    p2_upstream =
      [ "sandboxing/src/windows.rs"; "sandboxing/src/spawn.rs (Windows arm)";
        "windows-sandbox-rs/src/{spawn_prep,process,env,stdio_bridge}.rs" ];
    p2_plan = "OCCX-058";
    p2_stage_order =
      [ "resolve filesystem overrides (restricted-token vs elevated \
         selection; managed networking / restricting SID / \
         restricted read-only / deny-read force elevated or refuse)";
        "prepare session request (codex_home, UTF-8 cwd/env checks)";
        "create restricted token / capability SIDs, job object \
         (suspended spawn, assign, resume)";
        "ConPTY or pipe stdio bridge; CreateProcessAsUser with \
         quoted command line and env block";
        "wait; exit-code taxonomy 1_000_001..1_100_000+win32 for \
         sandbox-internal failures" ];
    p2_enforcement_timing =
      "token + job limits are attached before the child resumes \
       from suspended state; filesystem ACLs are prepared before \
       spawn, so the command never runs unenforced";
    p2_off_platform =
      "windows session spawn is Windows-only; off-platform arms \
       return the registered wording verbatim";
    p2_transcribed_in =
      "Codex_seatbelt_windows (overrides), Codex_platform_spawn \
       (selection/refusals), Codex_spawn_exec (ConPTY/job/quote)" }

let windows_mxc_registration =
  { p2_name = "windows-mxc";
    p2_upstream =
      [ "sandboxing/src/windows_mxc.rs";
        "mxc-sandbox/src/{lib,transport,availability,native,windows,policy}.rs" ];
    p2_plan = "OCCX-058";
    p2_stage_order =
      [ "availability probe (base container API present)";
        "validate managed networking: dedicated nonzero proxy \
         ports, allow_local_binding must not be false";
        "argv: <codex exe> --__codex-windows-mxc <payload>; env \
         transport with Unicode name/value checks";
        "launcher applies container policy, spawns command, \
         reports first-report bits + helper-metadata metric";
        "wait with timeout wording; prepare exit 1_000_001, \
         off-Windows exit 1" ];
    p2_enforcement_timing =
      "container policy is applied by the MXC launcher before the \
       command starts; managed-network ports are dedicated \
       listeners, no in-sandbox bridge stage";
    p2_off_platform = Ps.mxc_requires_windows_message;
    p2_transcribed_in =
      "Codex_platform_spawn (MXC argv/validation/metrics), \
       Codex_seatbelt_windows (report bits)" }

let p2_registrations =
  [ seatbelt_registration; windows_registration; windows_mxc_registration ]

(* Cross-platform stage-order summary: Linux is the only backend
   with a helper re-entry and a seccomp application point; the P2
   backends enforce at exec/spawn-resume in one stage. *)
let enforcement_timing_summary =
  [ ("linux-bwrap", "seccomp in inner helper after mounts, before fork");
    ("linux-full-write", "seccomp in-process immediately before exec");
    ("linux-legacy", "seccomp in-process immediately before exec");
    ("macos-seatbelt", seatbelt_registration.p2_enforcement_timing);
    ("windows-restricted-token", windows_registration.p2_enforcement_timing);
    ("windows-mxc", windows_mxc_registration.p2_enforcement_timing) ]
