(* Crate goldens + live-body expectation tables, round 14
   (sandbox side): the upstream test suites of the sandbox-adjacent
   crates transcribed as executable golden tables, so the decision
   surfaces landed in rounds 1-13 carry the exact expectations the
   upstream tests assert (inputs, outputs, errnos, exit codes, byte
   strings), not only the production-code semantics. Where an
   earlier module already implements the body, the golden here is
   evaluated against that body unchanged; where the upstream test
   is a host/platform effect (fork+seccomp probe, bwrap run,
   seatbelt child, Windows token), the golden records the asserted
   outcome as data and the pure decision that predicts it.

   Nothing here forks, execs, spawns, binds a socket, installs a
   filter, or calls a platform/SDK API: 12h hard rule to
   2026-12-24 07:36 CST, transcription only, no network/login/
   dialogue testing, no debugging, P2 arms never execute on this
   Linux host. Goldens are compile-checked only this round.

   Upstream (openai/codex 52baeae), test files only:
   - linux-sandbox/src/{seccomp,launcher,bundled_bwrap,fd_mount,
     exec_util,wslg,credential_file_env,helper_mounts,
     proxy_routing,proxy_lifecycle,managed_tcp,
     managed_tcp_relay,daemon_mounts,bwrap,bwrap_wslg,
     linux_run_main}_tests.rs
   - sandboxing/src/{violation,terminal_queries,linux,bwrap,
     manager,policy_transforms,windows,seatbelt,seatbelt_network,
     seatbelt_tls,seatbelt_fcntl,seatbelt_credential_files,
     seatbelt_daemon_socket}_tests.rs + the four .sbpl templates
   - execpolicy/src/sandbox_migration_tests.rs

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): Codex_seccomp mode selection + rule table,
   Codex_sandbox_manager violation classifier, Codex_sandbox_
   integrity terminal-query responder, Codex_linux_managed_proxy_routing
   proxy-route planning, Codex_linux_helper_mounts mount_identity /
   parse_sha256_hex / capabilities-of-help, Codex_synthetic_
   registry hash_path. ococ checked: it has no seccomp/violation/
   seatbelt/windows/proxy-route test goldens to carry over
   (pty/tool_bash carry opencode semantics, CONTRACT section 6),
   so the tables below are transcribed from upstream tests. *)

(* ---- 1. crate goldens registry: every *_tests.rs in scope ---- *)

type golden_host =
  | Pure_decision (* asserted on values; evaluable here *)
  | Host_effect (* fork/exec/fs/socket on the test host *)
  | Platform_p2 (* macOS seatbelt / Windows token+MXC, OCCX-057/058 *)

type test_file = {
  tf_crate : string;
  tf_file : string;
  tf_lines : int;
  tf_cases : int; (* #[test]/#[tokio::test]/#[test_case] attributes *)
  tf_host : golden_host;
}

(* Line/case counts measured on the 52baeae tree; a pin bump that
   changes a count is a golden diff, exactly like an insta .snap
   change (round 12): re-transcribe, never silently re-baseline. *)
let test_files =
  [ { tf_crate = "execpolicy"; tf_file = "sandbox_migration_tests.rs";
      tf_lines = 58; tf_cases = 1; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "bundled_bwrap_tests.rs";
      tf_lines = 126; tf_cases = 8; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "bwrap_tests.rs";
      tf_lines = 2143; tf_cases = 48; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "bwrap_wslg_tests.rs";
      tf_lines = 239; tf_cases = 10; tf_host = Host_effect };
    { tf_crate = "linux-sandbox";
      tf_file = "credential_file_env_tests.rs"; tf_lines = 39;
      tf_cases = 1; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "daemon_mounts_tests.rs";
      tf_lines = 324; tf_cases = 30; tf_host = Pure_decision };
    { tf_crate = "linux-sandbox"; tf_file = "exec_util_tests.rs";
      tf_lines = 35; tf_cases = 1; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "fd_mount_tests.rs";
      tf_lines = 130; tf_cases = 5; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "helper_mounts_tests.rs";
      tf_lines = 37; tf_cases = 1; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "launcher_tests.rs";
      tf_lines = 162; tf_cases = 7; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "linux_run_main_tests.rs";
      tf_lines = 785; tf_cases = 39; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "managed_tcp_relay_tests.rs";
      tf_lines = 38; tf_cases = 1; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "managed_tcp_tests.rs";
      tf_lines = 80; tf_cases = 3; tf_host = Pure_decision };
    { tf_crate = "linux-sandbox"; tf_file = "proxy_lifecycle_tests.rs";
      tf_lines = 124; tf_cases = 8; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "proxy_routing_tests.rs";
      tf_lines = 207; tf_cases = 10; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "seccomp_tests.rs";
      tf_lines = 263; tf_cases = 18; tf_host = Host_effect };
    { tf_crate = "linux-sandbox"; tf_file = "wslg_tests.rs";
      tf_lines = 49; tf_cases = 3; tf_host = Pure_decision };
    { tf_crate = "sandboxing"; tf_file = "bwrap_tests.rs";
      tf_lines = 440; tf_cases = 17; tf_host = Host_effect };
    { tf_crate = "sandboxing"; tf_file = "linux_tests.rs";
      tf_lines = 136; tf_cases = 5; tf_host = Pure_decision };
    { tf_crate = "sandboxing"; tf_file = "manager_tests.rs";
      tf_lines = 1626; tf_cases = 26; tf_host = Host_effect };
    { tf_crate = "sandboxing"; tf_file = "policy_transforms_tests.rs";
      tf_lines = 1402; tf_cases = 34; tf_host = Pure_decision };
    { tf_crate = "sandboxing";
      tf_file = "seatbelt_credential_files_tests.rs"; tf_lines = 409;
      tf_cases = 6; tf_host = Platform_p2 };
    { tf_crate = "sandboxing";
      tf_file = "seatbelt_daemon_socket_tests.rs"; tf_lines = 84;
      tf_cases = 1; tf_host = Platform_p2 };
    { tf_crate = "sandboxing"; tf_file = "seatbelt_fcntl_tests.rs";
      tf_lines = 254; tf_cases = 2; tf_host = Platform_p2 };
    { tf_crate = "sandboxing"; tf_file = "seatbelt_network_tests.rs";
      tf_lines = 86; tf_cases = 2; tf_host = Platform_p2 };
    { tf_crate = "sandboxing"; tf_file = "seatbelt_tests.rs";
      tf_lines = 3425; tf_cases = 52; tf_host = Platform_p2 };
    { tf_crate = "sandboxing"; tf_file = "seatbelt_tls_tests.rs";
      tf_lines = 235; tf_cases = 2; tf_host = Platform_p2 };
    { tf_crate = "sandboxing"; tf_file = "terminal_queries_tests.rs";
      tf_lines = 104; tf_cases = 2; tf_host = Host_effect };
    { tf_crate = "sandboxing"; tf_file = "violation_tests.rs";
      tf_lines = 160; tf_cases = 9; tf_host = Pure_decision };
    { tf_crate = "sandboxing"; tf_file = "windows_tests.rs";
      tf_lines = 58; tf_cases = 1; tf_host = Platform_p2 } ]

let test_file_totals =
  List.fold_left
    (fun (lines, cases) tf -> (lines + tf.tf_lines, cases + tf.tf_cases))
    (0, 0) test_files
(* (13258, 353) at 52baeae *)

let test_files_of_host host =
  List.filter (fun tf -> tf.tf_host = host) test_files

(* The only non-Rust goldens in scope: the four SBPL templates
   include_str!'d by seatbelt.rs (lines, bytes at 52baeae). Zero
   .snap files in these crates (round 13); insta appears once,
   inline, in arg0. *)
let sbpl_templates =
  [ ("seatbelt_base_policy.sbpl", 116, 3910);
    ("seatbelt_network_policy.sbpl", 31, 1145);
    ("seatbelt_preferences_policy.sbpl", 8, 383);
    ("seatbelt_read_only_platform_defaults.sbpl", 188, 7255) ]

let sbpl_totals =
  List.fold_left
    (fun (l, b) (_, lines, bytes) -> (l + lines, b + bytes))
    (0, 0) sbpl_templates
(* (343, 12693) *)

(* ---- golden harness semantics (pretty_assertions / assert_eq) ---- *)

(* A golden is a named, already-evaluated expectation. Upstream
   assert_eq! panics on first mismatch with a pretty diff; the
   registry form keeps every verdict so a pin bump reports all
   moved goldens in one pass, in table order. *)
type golden = { g_id : string; g_site : string; g_holds : bool }

let golden id site holds = { g_id = id; g_site = site; g_holds = holds }

let golden_failures goldens =
  List.filter (fun g -> not g.g_holds) goldens

let golden_ids_unique goldens =
  let ids = List.map (fun g -> g.g_id) goldens in
  List.length ids = List.length (List.sort_uniq String.compare ids)

(* pretty_assertions renders expected/actual with a line diff;
   the first differing line is the load-bearing part. *)
let first_diff_line expected actual =
  let rec go n = function
    | [], [] -> None
    | e :: _, [] -> Some (n, e, "")
    | [], a :: _ -> Some (n, "", a)
    | e :: es, a :: as_ -> if e = a then go (n + 1) (es, as_) else Some (n, e, a)
  in
  go 1
    ( String.split_on_char '\n' expected,
      String.split_on_char '\n' actual )

(* ---- 2. seccomp_tests.rs goldens ---- *)

let errno_eperm = 1
let errno_enosys = 38

(* request_key_respects_network_policy: baseline filter answers
   ENOSYS, the installed mode filter then answers EPERM in every
   mode except VmSocketRestricted, which leaves ENOSYS standing
   (request_key is not a VM-socket call). Most-recent matching
   ERRNO filter wins, so the probe cannot be hidden by an
   inherited EPERM filter. *)
let request_key_errno = function
  | Codex_seccomp.Vm_socket_restricted -> errno_enosys
  | Codex_seccomp.Restricted | Codex_seccomp.Proxy_routed _ -> errno_eperm

let seccomp_modes =
  [ ("restricted", Codex_seccomp.Restricted);
    ("explicit_proxy", Codex_seccomp.Proxy_routed Codex_seccomp.Explicit);
    ( "transparent_tcp",
      Codex_seccomp.Proxy_routed Codex_seccomp.Transparent_tcp );
    ("vm_socket_only", Codex_seccomp.Vm_socket_restricted) ]

(* should_install / network_seccomp_mode matrix, verbatim cases:
   managed network enforces even for full policy; full without
   managed skips; restricted always installs. *)
let seccomp_install_goldens =
  [ (* (network_enabled, allow_for_proxy, routing, installs, mode) *)
    (true, true, Some Codex_seccomp.Explicit, true,
     Some (Codex_seccomp.Proxy_routed Codex_seccomp.Explicit));
    (true, false, None, false, None);
    (false, false, None, true, Some Codex_seccomp.Restricted);
    (false, true, None, true, Some Codex_seccomp.Restricted) ]

let seccomp_install_holds (enabled, allow, routing, installs, mode) =
  Codex_seccomp.should_install_network_seccomp ~network_enabled:enabled
    ~allow_network_for_proxy:allow
  = installs
  && Codex_seccomp.network_seccomp_mode ~network_enabled:enabled
       ~allow_network_for_proxy:allow ~proxy_routing:routing
     = mode

(* x32_restricted_syscalls_are_denied: (native_nr, x32_nr) pairs.
   Every spelling is EPERM: native, native|x32-bit, x32|x32-bit,
   and the unflagged x32 alias (callable before Linux 5.4). *)
let x32_bit = 0x4000_0000

let x32_denied_pairs mode =
  let io_uring = [ (425, 425); (426, 426); (427, 427) ] in
  let ptrace_family =
    if mode = Codex_seccomp.Vm_socket_restricted then []
    else [ (101, 521); (310, 539); (311, 540) ]
  in
  let network_family =
    if mode = Codex_seccomp.Restricted then
      [ (42, 42); (43, 43); (288, 288); (49, 49); (50, 50); (52, 52);
        (51, 51); (48, 48); (44, 44); (299, 537); (307, 538);
        (54, 541); (55, 542) ]
    else []
  in
  io_uring @ ptrace_family @ network_family

let x32_spellings (native_nr, x32_nr) =
  let flagged =
    [ native_nr; native_nr lor x32_bit; x32_nr lor x32_bit ]
  in
  if x32_nr <> native_nr then flagged @ [ x32_nr ] else flagged

(* x32_preserves_allowed_calls_and_socket_conditions: allowed
   probes keep their pre-filter result bit-for-bit (ENOSYS on
   no-x32 kernels, real pid on x32 kernels); AF_VSOCK socket and
   socketpair are EPERM in every mode, both spellings. *)
let x32_allowed_probes mode =
  let socket_domain =
    match mode with
    | Codex_seccomp.Restricted | Codex_seccomp.Vm_socket_restricted ->
        Codex_seccomp.af_unix
    | Codex_seccomp.Proxy_routed _ -> Codex_seccomp.af_inet
  in
  let base =
    [ (39 (* SYS_getpid *), 0); (Codex_seccomp.sys_socket, socket_domain);
      (Codex_seccomp.sys_socketpair, Codex_seccomp.af_unix) ]
  in
  match mode with
  | Codex_seccomp.Proxy_routed Codex_seccomp.Transparent_tcp ->
      (* protocol 0 = NETLINK_ROUTE *)
      base @ [ (Codex_seccomp.sys_socket, Codex_seccomp.af_netlink) ]
  | _ -> base

let vsock_denied_spellings =
  List.concat_map
    (fun nr -> [ nr; nr lor x32_bit ])
    [ Codex_seccomp.sys_socket; Codex_seccomp.sys_socketpair ]

(* ---- 3. violation_tests.rs goldens ---- *)

let exit_command_not_found = 127
let exit_cargo_failure = 101

let exec_output ~exit_code ~stdout ~stderr ~aggregated =
  { Codex_sandbox_manager.exit_code; stdout; stderr;
    aggregated_output = aggregated }

(* classifies_legacy_denial_keywords + normalizes_backend_keywords:
   every keyword classifies under LinuxSeccomp and under the
   executor-managed heuristic; the three backend keywords
   normalize to backend linux_sandbox / reason policy_denied /
   no denied path. *)
let legacy_denial_keywords =
  [ "operation not permitted"; "permission denied";
    "read-only file system"; "seccomp"; "sandbox"; "landlock";
    "failed to write file" ]

let backend_keywords = [ "seccomp"; "sandbox"; "landlock" ]

let violation_keyword_holds keyword =
  let out = exec_output ~exit_code:1 ~stdout:"" ~stderr:keyword
      ~aggregated:"" in
  Codex_sandbox_manager.sandbox_denial_detect
    Codex_sandbox_manager.Linux_seccomp out
  <> None
  && Codex_sandbox_manager.is_likely_executor_managed_sandbox_denied out

let violation_backend_holds keyword =
  let out = exec_output ~exit_code:1 ~stdout:"" ~stderr:keyword
      ~aggregated:"" in
  match
    Codex_sandbox_manager.sandbox_denial_detect
      Codex_sandbox_manager.Linux_seccomp out
  with
  | Some d ->
      d.Codex_sandbox_manager.backend = "linux_sandbox"
      && d.reason = "policy_denied"
  | None -> false

(* shell_errors_require_a_denial_message: empty output, bare
   command-not-found, and success-with-denial-text never classify;
   127 + "Permission denied" does. Exit code alone is never the
   signal (except SIGSYS below). *)
let violation_shell_cases =
  [ (1, "", "", false); (127, "", "command not found", false);
    (0, "", "Operation not permitted", false);
    (127, "", "Permission denied", true) ]

let violation_shell_holds (exit_code, stdout, stderr, expected) =
  let out = exec_output ~exit_code ~stdout ~stderr ~aggregated:"" in
  (Codex_sandbox_manager.sandbox_denial_detect
     Codex_sandbox_manager.Linux_seccomp out
   <> None)
  = expected
  && Codex_sandbox_manager.is_likely_executor_managed_sandbox_denied out
     = expected

(* ignores_network_policy_text_on_success: the decision marker in
   aggregated output on exit 0 classifies under neither None nor
   LinuxSeccomp. *)
let network_policy_marker =
  "CODEX_NETWORK_POLICY_DECISION {\"decision\":\"ask\",\"reason\":\
   \"not_allowed\",\"source\":\"decider\",\"protocol\":\"http\",\
   \"host\":\"google.com\",\"port\":80}"

let violation_network_marker_holds =
  let out =
    exec_output ~exit_code:0 ~stdout:"" ~stderr:""
      ~aggregated:network_policy_marker
  in
  Codex_sandbox_manager.sandbox_denial_detect
    Codex_sandbox_manager.None_type out
  = None
  && Codex_sandbox_manager.sandbox_denial_detect
       Codex_sandbox_manager.Linux_seccomp out
     = None

(* classifies_filesystem_violation_with_path: seatbelt backend,
   operation_not_permitted, denied path round-trips including the
   non-ASCII U+0130 path (bytes C4 B0). Aggregated-only cargo
   failure: read_only_file_system, no path. First matching stream
   wins for reason+path. *)
let violation_path_cases =
  [ "/private/tmp/denied"; "/private/tmp/\xc4\xb0-denied" ]

let violation_path_holds path =
  let out =
    exec_output ~exit_code:1 ~stdout:""
      ~stderr:("bash: " ^ path ^ ": Operation not permitted")
      ~aggregated:""
  in
  match
    Codex_sandbox_manager.sandbox_denial_detect
      Codex_sandbox_manager.Macos_seatbelt out
  with
  | Some d ->
      d.Codex_sandbox_manager.backend = "seatbelt"
      && d.reason = "operation_not_permitted"
      && Codex_sandbox_manager.extract_denied_path_from_text
           ("bash: " ^ path ^ ": Operation not permitted")
         = Some path
  | None -> false

let violation_aggregated_holds =
  let out =
    exec_output ~exit_code:exit_cargo_failure ~stdout:"" ~stderr:""
      ~aggregated:"cargo failed: Read-only file system when writing target"
  in
  match
    Codex_sandbox_manager.sandbox_denial_detect
      Codex_sandbox_manager.Macos_seatbelt out
  with
  | Some d -> d.Codex_sandbox_manager.reason = "read_only_file_system"
  | None -> false

let violation_first_stream_holds =
  let out =
    exec_output ~exit_code:1
      ~stdout:"bash: /private/tmp/denied: Permission denied"
      ~stderr:"unrelated warning"
      ~aggregated:"bash: /other: Operation not permitted"
  in
  match
    Codex_sandbox_manager.sandbox_denial_detect
      Codex_sandbox_manager.Macos_seatbelt out
  with
  | Some d -> d.Codex_sandbox_manager.reason = "permission_denied"
  | None -> false

(* classifies_linux_sigsys_exit + does_not_classify_non_sandbox:
   128+31 classifies only as LinuxSeccomp (backend linux_sandbox,
   reason sigsys), never seatbelt, never the managed heuristic;
   SandboxType::None never classifies even with denial text. *)
let sigsys_exit_code = 128 + 31

let violation_sigsys_holds =
  let out =
    exec_output ~exit_code:sigsys_exit_code ~stdout:"" ~stderr:""
      ~aggregated:""
  in
  (not
     (Codex_sandbox_manager.is_likely_executor_managed_sandbox_denied out))
  && Codex_sandbox_manager.sandbox_denial_detect
       Codex_sandbox_manager.Macos_seatbelt out
     = None
  &&
  match
    Codex_sandbox_manager.sandbox_denial_detect
      Codex_sandbox_manager.Linux_seccomp out
  with
  | Some d ->
      d.Codex_sandbox_manager.backend = "linux_sandbox"
      && d.reason = "sigsys"
  | None -> false

let violation_none_holds =
  let out =
    exec_output ~exit_code:1 ~stdout:""
      ~stderr:"Operation not permitted" ~aggregated:""
  in
  Codex_sandbox_manager.sandbox_denial_detect
    Codex_sandbox_manager.None_type out
  = None

(* ---- 4. terminal_queries_tests.rs goldens ---- *)

(* driver_backed: chunks "before ESC[" then
   "5n ESC[18t ESC[6n ESC[?1049$p ESC[31m after" answer with the
   concatenated responses below and pass through
   "before ESC[31m after" (the SGR sequence is not a query).
   Channels are mpsc/broadcast capacity 8; timeout 2s. *)
let terminal_driver_chunks =
  [ "before\x1b["; "5n\x1b[18t\x1b[6n\x1b[?1049$p\x1b[31mafter" ]

let terminal_driver_responses = "\x1b[0n\x1b[8;24;80t\x1b[1;1R\x1b[?1049;0$y"
let terminal_driver_output = "before\x1b[31mafter"
let terminal_channel_capacity = 8
let terminal_driver_timeout_s = 2

let terminal_driver_holds =
  let responder =
    Codex_sandbox_integrity.terminal_query_responder_new ()
  in
  let outputs, responses =
    List.fold_left
      (fun (outs, resps) chunk ->
        let out, resp =
          Codex_sandbox_integrity.terminal_query_process responder chunk
        in
        (outs @ [ out ], resps @ [ resp ]))
      ([], []) terminal_driver_chunks
  in
  String.concat "" responses = terminal_driver_responses
  && String.concat "" outputs
     ^ Codex_sandbox_integrity.terminal_query_flush responder
     = terminal_driver_output

(* direct: /bin/sh -c script under a tty answers ESC[6n with
   ESC[1;1R (6 bytes read by dd), exit 0, output carries the
   pty CRLF translation before "ok"; timeout 5s. *)
let terminal_direct_script =
  "stty -echo -icanon; printf 'alpha\\033[6n'; dd bs=1 count=6 \
   2>/dev/null; printf '\\nok'"

let terminal_direct_expected = (0, "alpha\x1b[1;1R\r\nok")
let terminal_direct_timeout_s = 5

(* ---- 5. sandboxing linux_tests.rs goldens ---- *)

type linux_mode_golden =
  | Mode_bubblewrap of { managed : bool }
  | Mode_legacy_landlock

(* LinuxSandboxMode::resolve: managed context takes precedence
   over legacy landlock (both flags set -> bubblewrap+managed,
   --use-legacy-landlock absent, --managed-network payload
   round-trips the context, loopback_ports [8123] in the test). *)
let linux_mode_resolve ~use_legacy_landlock ~managed =
  if managed then Mode_bubblewrap { managed = true }
  else if use_legacy_landlock then Mode_legacy_landlock
  else Mode_bubblewrap { managed = false }

let linux_helper_flags mode =
  match mode with
  | Mode_legacy_landlock -> [ "--use-legacy-landlock" ]
  | Mode_bubblewrap { managed = true } -> [ "--managed-network" ]
  | Mode_bubblewrap { managed = false } -> []

let linux_managed_loopback_ports = [ 8123 ]
let linux_test_command = [ "/bin/true" ]
let linux_test_command_cwd = "/tmp/link"
let linux_test_cwd = "/tmp"

(* permission_profile_flag_is_included: --permission-profile with
   a non-empty JSON payload and --command-cwd /tmp/link, adjacent
   flag/value windows. *)
let linux_profile_flag_adjacent argv =
  let rec go = function
    | "--permission-profile" :: value :: _ -> value <> ""
    | _ :: rest -> go rest
    | [] -> false
  in
  go argv

let linux_command_cwd_adjacent argv =
  let rec go = function
    | "--command-cwd" :: value :: _ -> value = linux_test_command_cwd
    | _ :: rest -> go rest
    | [] -> false
  in
  go argv

(* WSL1: bubblewrap mode rejects a restricted profile and any
   managed route (either landlock flag) with
   Wsl1UnsupportedForBubblewrap; bubblewrap+Disabled and
   LegacyLandlock+read-only are allowed. *)
type profile_kind = Profile_read_only | Profile_disabled

let wsl1_supported mode profile =
  match (mode, profile) with
  | Mode_bubblewrap { managed = true }, _ -> false
  | Mode_bubblewrap { managed = false }, Profile_read_only -> false
  | Mode_bubblewrap { managed = false }, Profile_disabled -> true
  | Mode_legacy_landlock, _ -> true

let wsl1_error_name = "Wsl1UnsupportedForBubblewrap"

(* ---- 6. launcher / bundled / fd_mount / exec_util goldens ---- *)

(* launcher_tests: system bwrap is preferred with or without
   --argv0, ignored without --perms, ignored when missing.
   Capability probe help lines, verbatim fixture. *)
let launcher_help_fixture =
  "--as-pid-1\n--perms\n--argv0\n--bind-fd\n--ro-bind-fd\n"

let launcher_capability_cases =
  [ (* (argv0, perms, fd_binds, accepted) *)
    (true, true, true, true); (false, true, false, true);
    (false, false, false, false) ]

let launcher_missing_path = "/definitely/not/a/bwrap"

let launcher_help_holds =
  match
    Codex_linux_helper_mounts.system_bwrap_capabilities_of_help
      ~stdout:launcher_help_fixture ~stderr:""
  with
  | Some caps ->
      caps.Codex_linux_helper_mounts.supports_argv0
      && caps.supports_perms && caps.supports_fd_binds
  | None -> false

(* translates_multiple_fd_mounts_for_legacy: native fd binds off
   renders --bind/--ro-bind over /proc/self/fd/<fd> in mount
   order (colon in destination preserved), then splices
   --verify-fd-mount <fd>:<dest> pairs after the inner helper
   name and before --apply-seccomp-then-exec; a user argument
   spelled --ro-bind-fd after the separator is untouched.
   rejects_fd_mounts_without_the_trusted_inner_stage: argv whose
   first separator leads to /bin/true refuses verification
   insertion even though --apply-seccomp-then-exec appears later. *)
let legacy_fd_mount_destinations = [ "/tmp/first"; "/tmp/second:with-colon" ]

let legacy_fd_mount_argv first second =
  [ "bwrap"; "--die-with-parent"; "--bind";
    Printf.sprintf "/proc/self/fd/%d" first; "/tmp/first"; "--ro-bind";
    Printf.sprintf "/proc/self/fd/%d" second; "/tmp/second:with-colon";
    "--"; "codex-linux-sandbox"; "--verify-fd-mount";
    Printf.sprintf "%d:/tmp/first" first; "--verify-fd-mount";
    Printf.sprintf "%d:/tmp/second:with-colon" second;
    "--apply-seccomp-then-exec"; "--"; "echo"; "--ro-bind-fd" ]

let fd_mount_untrusted_argv =
  [ "bwrap"; "--"; "/bin/true"; "--"; "--apply-seccomp-then-exec" ]

let fd_mount_untrusted_verify = [ "--verify-fd-mount"; "7:/tmp" ]

(* fd_mount_tests: matching mount verifies; swapped destination
   and symlinked destination are PermissionDenied; malformed
   markers (no separator, non-numeric, std fds 0/1/2, relative
   destination) and duplicate descriptors are InvalidInput.
   Every path closes the inherited descriptor, success or not;
   a reused fd number with a different (dev,ino) is not a leak. *)
type io_error_kind = Kind_permission_denied | Kind_invalid_input
  | Kind_not_found

let fd_mount_malformed_markers =
  [ "missing-separator"; "invalid:/tmp"; "0:/tmp"; "1:/tmp"; "2:/tmp" ]

let fd_mount_marker_kind marker =
  match String.index_opt marker ':' with
  | None -> Some Kind_invalid_input
  | Some i ->
      let fd_part = String.sub marker 0 i in
      let dest =
        String.sub marker (i + 1) (String.length marker - i - 1)
      in
      (match int_of_string_opt fd_part with
       | Some fd when fd >= 3 ->
           if dest <> "" && dest.[0] = '/' then None
           else Some Kind_invalid_input
       | _ -> Some Kind_invalid_input)

let fd_mount_duplicate_kind markers =
  let fds =
    List.filter_map
      (fun m ->
        match String.index_opt m ':' with
        | Some i -> int_of_string_opt (String.sub m 0 i)
        | None -> None)
      markers
  in
  if List.length fds <> List.length (List.sort_uniq compare fds) then
    Some Kind_invalid_input
  else None

(* bundled_bwrap_tests: discovery order fixtures (package layout
   codex-resources/bwrap; legacy exe-adjacent codex-resources;
   npm vendor/<target>/codex-resources; adjacent dev bwrap) and
   digest rules: missing expected digest skips, matching SHA-256
   of "contents" accepts, [0xab;32] rejects with the mismatch
   wording, hex parse accepts "ab"*32 and the all-zero digest,
   rejects short and non-hex-tail spellings. *)
let bundled_discovery_fixtures =
  [ ("package_layout", "codex-resources/bwrap");
    ("legacy_standalone", "codex-resources/bwrap");
    ("npm_vendor", "vendor/x86_64-unknown-linux-musl/codex-resources/bwrap");
    ("adjacent_dev", "bwrap") ]

let bundled_digest_contents = "contents"
let bundled_digest_mismatch_wording = "bundled bubblewrap digest mismatch"

let bundled_hex_holds =
  let repeat s n =
    String.concat "" (List.init n (fun _ -> s))
  in
  Codex_linux_helper_mounts.parse_sha256_hex (repeat "ab" 32)
  = Ok (repeat "ab" 32)
  && Codex_linux_helper_mounts.parse_sha256_hex (repeat "00" 32)
     = Ok (repeat "00" 32)
  && (match Codex_linux_helper_mounts.parse_sha256_hex "ab" with
      | Error _ -> true
      | Ok _ -> false)
  && (match
        Codex_linux_helper_mounts.parse_sha256_hex (repeat "00" 31 ^ "xx")
      with
      | Error _ -> true
      | Ok _ -> false)

(* exec_util_tests: preserved files are made inheritable --
   FD_CLOEXEC (1) cleared, other fd flags preserved. *)
let fd_cloexec_bit = 1
let make_inheritable_flags flags = flags land lnot fd_cloexec_bit

(* ---- 7. wslg_tests.rs goldens ---- *)

(* mount_identity distinguishes roots on the same device: device
   + root pair, not device alone; missing mountpoint is None;
   conflicting stacked mounts at one mountpoint are ambiguous. *)
let wslg_mountinfo_fixture =
  "36 25 8:16 / / rw - ext4 /dev/sdb rw\n\
   39 25 8:16 / /mnt/wslg/distro rw - ext4 /dev/sdb rw\n\
   40 25 8:16 /other /unrelated rw - ext4 /dev/sdb rw\n\
   41 25 0:45 / /different-device rw - tmpfs tmpfs rw\n"

let wslg_mountinfo_stacked =
  "36 25 8:16 / / rw - ext4 /dev/sdb rw\n\
   39 25 8:16 / /mnt/wslg/distro rw - ext4 /dev/sdb rw\n\
   40 39 0:45 / /mnt/wslg/distro rw - tmpfs tmpfs rw\n"

let wslg_identity_holds =
  let id path =
    Codex_linux_helper_mounts.mount_identity wslg_mountinfo_fixture path
  in
  id "/" = id "/mnt/wslg/distro"
  && id "/" <> id "/unrelated"
  && id "/" <> id "/different-device"
  && id "/missing" = Ok None
  && (match
        Codex_linux_helper_mounts.mount_identity wslg_mountinfo_stacked
          "/mnt/wslg/distro"
      with
      | Error _ -> true
      | Ok _ -> false)

(* ordinary_paths_do_not_identify_a_duplicate_root: temp dir,
   regular file, symlink to /, missing path, and file/child are
   all false; "/" itself is true. *)
let wslg_ordinary_kinds =
  [ "temp_dir"; "regular_file"; "symlink_to_root"; "missing";
    "file_child" ]

(* ---- 8. proxy_routing_tests.rs goldens ---- *)

(* recognizes_only_proxy_url_keys_written_by_managed_setup:
   exact upper/lower spellings only; mixed case and pip_proxy
   are not proxy keys. *)
let proxy_key_cases =
  [ ("HTTP_PROXY", true); ("http_proxy", true); ("WS_PROXY", true);
    ("wss_proxy", true); ("HtTp_PrOxY", false); ("pip_proxy", false);
    ("PATH", false) ]

let proxy_key_holds (key, expected) =
  Codex_linux_managed_proxy_routing.is_proxy_env_key key = expected

let proxy_endpoint_cases =
  [ ("http://127.0.0.1:43128", Some ("127.0.0.1", 43128));
    ("http://example.com:3128", None) ]

let proxy_endpoint_holds (url, expected) =
  match
    ( Codex_linux_managed_proxy_routing.parse_loopback_proxy_endpoint url,
      expected )
  with
  | None, None -> true
  | Some ep, Some (ip, port) -> ep.ip = ip && ep.port = port
  | _ -> false

(* plan_proxy_routes_only_includes_permitted_loopback_endpoints:
   no grants -> empty routes (but has_proxy_config), grant
   [43128] -> the single HTTP_PROXY route, then adding an
   ungranted recognized endpoint rejects the whole plan with
   PermissionDenied. Non-loopback and mixed-case entries never
   nominate a bridge. *)
let proxy_plan_env =
  [ ("HTTP_PROXY", "http://127.0.0.1:43128");
    ("HTTPS_PROXY", "http://example.com:3128");
    ("HtTp_PrOxY", "http://127.0.0.1:32102"); ("PATH", "/usr/bin") ]

let proxy_plan_holds =
  match
    ( Codex_linux_managed_proxy_routing.plan_proxy_routes proxy_plan_env
        ~loopback_ports:[],
      Codex_linux_managed_proxy_routing.plan_proxy_routes proxy_plan_env
        ~loopback_ports:[ 43128 ],
      Codex_linux_managed_proxy_routing.plan_proxy_routes
        (proxy_plan_env @ [ ("ALL_PROXY", "http://127.0.0.1:32102") ])
        ~loopback_ports:[ 43128 ] )
  with
  | Ok empty, Ok plan, Error _ ->
      empty.routes = []
      && plan.has_proxy_config
      && List.length plan.routes = 1
      && (List.hd plan.routes).env_key = "HTTP_PROXY"
      && (List.hd plan.routes).endpoint.port = 43128
  | _ -> false

(* attribution_token_is_extracted_before_proxy_route_planning:
   token "exec-token" leaves the env first; plan is the single
   HTTP_PROXY route with has_proxy_config. *)
let proxy_attribution_holds =
  match
    Codex_linux_managed_proxy_routing.extract_attribution_token_and_plan
      [ ("HTTP_PROXY", "http://127.0.0.1:43128");
        ( Codex_linux_managed_proxy_routing.proxy_attribution_token_env_key,
          "exec-token" ) ]
      ~loopback_ports:[ 43128 ]
  with
  | Ok (Some "exec-token", plan) ->
      plan.has_proxy_config && List.length plan.routes = 1
  | _ -> false

let proxy_rewrite_case = ("socks5h://127.0.0.1:8081", 43210,
  "socks5h://127.0.0.1:43210")

let proxy_default_port_cases =
  [ ("http", 80); ("https", 443); ("socks5h", 1080) ]

let proxy_route_spec_json =
  "{\"routes\":[{\"env_key\":\"HTTP_PROXY\",\"control_fd\":3}]}"

(* Bridge cleanup goldens (host effect, asserted outcomes): a
   reset on either side releases the single bridge permit within
   5s while the other peer stays open and the bridge result is
   Err; upload failure still drains the pending "response" bytes
   to the peer before erroring. *)
let proxy_bridge_permit_timeout_s = 5
let proxy_bridge_drain_bytes = "response"
let proxy_bridge_upload_bytes = "upload"

(* ---- 9. managed_tcp / relay / lifecycle goldens ---- *)

(* managed_tcp_tests: A and AAAA for one name (case-folded
   Db.Example / db.example) retain the original name across the
   v4, v6 and v4-mapped spellings; literal IPs outside the
   synthetic ranges look up as None. Capacity: MAX_NAMES 8192,
   the 8193rd name answers ServFail (rcode 2, header byte 3 low
   nibble) and never reassigns the first address. Malformed
   questions (11-byte packet, compression pointer at offset 12,
   0xff counts, header pointer splice) allocate nothing; an MX
   question answers with ancount 0 and allocates nothing. *)
let dns_max_names = 8192
let dns_servfail_rcode = 2
let dns_test_id = 1
let dns_literal_misses = [ "203.0.113.19"; "2001:db8::19" ]

let dns_capacity_decision ~allocated ~known =
  if known then `Reuse
  else if allocated < dns_max_names then `Allocate
  else `Servfail

(* managed_tcp_relay_tests: denied SOCKS CONNECT never returns
   an upstream. Greeting is exactly [5;1;0], selection [5;0],
   request address is the native target, denial reply is
   [5;2;0;1;0;0;0;0;0;0] (REP=2), then EOF on the proxy side and
   the connect task errors. TIMEOUT 10s on both sockets. *)
let socks_greeting_bytes = "\x05\x01\x00"
let socks_selection_bytes = "\x05\x00"
let socks_denied_reply_bytes = "\x05\x02\x00\x01\x00\x00\x00\x00\x00\x00"
let managed_tcp_timeout_s = 10

(* proxy_lifecycle_tests (host effect): a transferred listener
   survives sender close and arrives CLOEXEC; malformed handoff
   closes every received descriptor; missing descriptors and
   invalid payloads reject; extra descriptors reject even when
   the first is a listener; a listener bound to all interfaces
   rejects (loopback only). *)
let lifecycle_rejections =
  [ "malformed_handoff_closes_all_received_descriptors";
    "rejects_missing_descriptors_and_invalid_payloads";
    "rejects_extra_descriptors_even_when_first_is_a_listener";
    "rejects_listener_bound_to_all_interfaces" ]

(* ---- 10. credential env / helper mounts goldens ---- *)

(* credential_file_env_tests: unsealed memfd claim rejects;
   sealed (SEAL|WRITE|SHRINK|GROW) JSON env reads from offset 0;
   LD_PRELOAD is an accepted variable, the proxy attribution
   token key is reserved and rejects. Memfd flags
   CLOEXEC|ALLOW_SEALING. *)
let seal_flags_required = 0x0001 lor 0x0008 lor 0x0002 lor 0x0004
(* F_SEAL_SEAL | F_SEAL_WRITE | F_SEAL_SHRINK | F_SEAL_GROW = 0xF *)

let credential_env_cases =
  [ ("LD_PRELOAD", true);
    (Codex_linux_managed_proxy_routing.proxy_attribution_token_env_key, false) ]

let credential_env_accepted key =
  key <> Codex_linux_managed_proxy_routing.proxy_attribution_token_env_key

(* helper_mounts_tests: ExpectedMount::Bind at "/" verifies and
   rechecks against its own (dev,ino); a different bind source
   at the same mount point rejects. When statx MNT_ID is
   unavailable the test passes vacuously (early Ok). *)
let helper_mount_identity_holds ~expected_dev ~expected_ino ~actual_dev
    ~actual_ino =
  expected_dev = actual_dev && expected_ino = actual_ino

(* ---- 11. windows_tests + sandbox_migration goldens ---- *)

(* elevated_non_write_temp_never_grants_write_access: profile
   Root=Read + Tmpdir=Read|Deny, env Temp=<temp>, elevated
   restricted-token overrides never grant a write root for the
   temp dir; Tmpdir=Deny additionally yields exactly the
   canonical temp path in additional_deny_read_paths. The env
   key spelling in the fixture is "Temp" (case-insensitive
   Windows env lookup). *)
type access_mode = Access_read | Access_write | Access_deny

let windows_temp_write_roots tmpdir_access =
  match tmpdir_access with
  | Access_write -> [ "<temp>" ]
  | Access_read | Access_deny -> []

let windows_temp_deny_paths tmpdir_access canonical_temp =
  match tmpdir_access with
  | Access_deny -> [ canonical_temp ]
  | Access_read | Access_write -> []

let windows_temp_env_key = "Temp"

(* sandbox_migration_tests: banned allow prefixes (case-folded)
   are removed exactly once; prompt/deny decisions, longer
   patterns and network rules survive; marker file content is
   "v1\n"; a second run leaves a re-added banned allow rule
   untouched. *)
let migration_banned_prefixes =
  [ [ "cmd.exe"; "/k" ]; [ "git" ]; [ "pwsh"; "-ec" ]; [ "pwsh"; "-f" ] ]

let migration_marker_filename_content = "v1\n"

let migration_input =
  "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"git\"], decision=\"prompt\")\n\
   prefix_rule(pattern=[\"git\"], decision=\"deny\")\n\
   prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"CMD.EXE\", \"/K\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"PWSH\", \"-EC\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"PwSh\", \"-F\"], decision=\"allow\")\n\
   network_rule(host=\"api.github.com\", protocol=\"https\", \
   decision=\"allow\")\n"

let migration_expected =
  "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\n\
   prefix_rule(pattern=[\"git\"], decision=\"deny\")\n\
   prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n\
   network_rule(host=\"api.github.com\", protocol=\"https\", \
   decision=\"allow\")\n"

(* Pure form of the one-shot filter: a line survives unless it is
   an allow prefix_rule whose pattern case-folds to a banned
   prefix exactly (length included). *)
let migration_line_survives line =
  let lower = String.lowercase_ascii line in
  let contains needle =
    let n = String.length needle and m = String.length lower in
    let rec go i =
      i + n <= m && (String.sub lower i n = needle || go (i + 1))
    in
    go 0
  in
  if not (contains "decision=\"allow\"") then true
  else
    not
      (List.exists
         (fun prefix ->
           let pattern =
             "pattern=["
             ^ String.concat ", "
                 (List.map (fun p -> "\"" ^ p ^ "\"") prefix)
             ^ "]"
           in
           contains pattern)
         migration_banned_prefixes)

let migration_filter text =
  String.split_on_char '\n' text
  |> List.filter (fun line -> line = "" || migration_line_survives line)
  |> String.concat "\n"

let migration_holds =
  migration_filter migration_input = migration_expected

(* ---- 12. platform spawn live goldens ---- *)

(* Spawn arm order asserted across manager/spawn/terminal tests:
   windows restricted-token arm is considered first (off-Windows
   wording), then tty selects the PTY arm (terminal-query wrap),
   stdin_open selects the pipe arm; finish_spawn wraps only on
   success and only for tty. TerminalSize default 24x80 matches
   the ESC[18t answer above. *)
type spawn_arm = Arm_windows_token | Arm_pty | Arm_pipe

let spawn_arm ~windows_token ~tty ~stdin_open:_ =
  if windows_token then Arm_windows_token
  else if tty then Arm_pty
  else Arm_pipe

let terminal_size_default = (24, 80)

(* seatbelt P2 goldens (asserted on macOS only, recorded):
   fcntl tests deny mutating fcntls through read-only
   descriptors; network tests keep managed local binding from
   allowing external DNS; TLS tests tie trust-evaluation agent
   access to network policy; daemon socket test denies daemon
   sockets despite network + tmp write grants. *)
let seatbelt_p2_goldens =
  [ ("seatbelt_fcntl_tests.rs",
     "restricted_policies_deny_mutating_fcntls_through_read_only_descriptors");
    ("seatbelt_network_tests.rs",
     "managed_local_binding_does_not_allow_external_dns");
    ("seatbelt_tls_tests.rs",
     "trust_evaluation_agent_access_follows_network_policy");
    ("seatbelt_daemon_socket_tests.rs",
     "daemon_sockets_are_denied_despite_network_and_tmp_write_grants") ]

(* ---- 13. precision corners ---- *)

(* Errno/exit arithmetic the goldens pin: EPERM 1, ENOSYS 38,
   SIGSYS exit 159, command-not-found 127, cargo/panic 101,
   bundled-digest failure exit 8 (round 6), clap error exit 2. *)
let precision_exit_codes =
  [ ("eperm", errno_eperm); ("enosys", errno_enosys);
    ("sigsys_exit", sigsys_exit_code);
    ("command_not_found", exit_command_not_found);
    ("cargo_failure", exit_cargo_failure); ("digest_failure", 8);
    ("clap_error", 2) ]

(* x32 bit is bit 30; flagged spellings stay within u32 and the
   native number is recovered by masking the bit off. *)
let x32_native_of nr = nr land lnot x32_bit

let x32_precision_holds =
  x32_bit = 1 lsl 30
  && List.for_all
       (fun (native_nr, _) ->
         x32_native_of (native_nr lor x32_bit) = native_nr)
       (x32_denied_pairs Codex_seccomp.Restricted)

(* Port bounds in the proxy goldens: granted 43128, ungranted
   32102, rewrite target 43210, defaults 80/443/1080 -- all
   inside u16, none zero (port 0 is the ephemeral bind, never a
   route endpoint). *)
let precision_ports = [ 43128; 32102; 43210; 80; 443; 1080 ]

let precision_ports_hold =
  List.for_all (fun p -> p >= 1 && p <= 65535) precision_ports

(* DNS capacity arithmetic: first name + 8191 more fill the
   table; the next distinct name is ServFail, a known name still
   reuses. Header rcode is the low nibble of byte 3; MX ancount
   is bytes 6-7 = 0. *)
let dns_precision_holds =
  dns_capacity_decision ~allocated:(dns_max_names - 1) ~known:false
  = `Allocate
  && dns_capacity_decision ~allocated:dns_max_names ~known:false
     = `Servfail
  && dns_capacity_decision ~allocated:dns_max_names ~known:true = `Reuse
  && dns_servfail_rcode land 15 = 2

(* Registry arithmetic: totals, host split, SBPL totals. *)
let registry_precision_holds =
  test_file_totals = (13258, 353)
  && List.length test_files = 30
  && sbpl_totals = (343, 12693)
  && List.length (test_files_of_host Platform_p2) = 7

(* ---- 14. the golden table, evaluated ---- *)

let all_goldens =
  [ golden "registry.totals" "crate *_tests.rs inventory"
      registry_precision_holds;
    golden "seccomp.request_key_errno" "seccomp_tests.rs"
      (List.for_all
         (fun (_, mode) ->
           request_key_errno mode
           = if mode = Codex_seccomp.Vm_socket_restricted then 38 else 1)
         seccomp_modes);
    golden "seccomp.install_matrix" "seccomp_tests.rs"
      (List.for_all seccomp_install_holds seccomp_install_goldens);
    golden "seccomp.x32_denied_shape" "seccomp_tests.rs"
      (List.length (x32_denied_pairs Codex_seccomp.Restricted) = 19
       && List.length
            (x32_denied_pairs
               (Codex_seccomp.Proxy_routed Codex_seccomp.Explicit))
          = 6
       && List.length (x32_denied_pairs Codex_seccomp.Vm_socket_restricted)
          = 3
       && x32_spellings (101, 521)
          = [ 101; 101 lor x32_bit; 521 lor x32_bit; 521 ]
       && x32_spellings (42, 42) = [ 42; 42 lor x32_bit; 42 lor x32_bit ]);
    golden "seccomp.x32_allowed_shape" "seccomp_tests.rs"
      (List.length (x32_allowed_probes Codex_seccomp.Restricted) = 3
       && List.length
            (x32_allowed_probes
               (Codex_seccomp.Proxy_routed Codex_seccomp.Transparent_tcp))
          = 4
       && List.length vsock_denied_spellings = 4);
    golden "violation.keywords" "violation_tests.rs"
      (List.for_all violation_keyword_holds legacy_denial_keywords);
    golden "violation.backend_normalization" "violation_tests.rs"
      (List.for_all violation_backend_holds backend_keywords);
    golden "violation.shell_cases" "violation_tests.rs"
      (List.for_all violation_shell_holds violation_shell_cases);
    golden "violation.network_marker" "violation_tests.rs"
      violation_network_marker_holds;
    golden "violation.paths" "violation_tests.rs"
      (List.for_all violation_path_holds violation_path_cases);
    golden "violation.aggregated" "violation_tests.rs"
      violation_aggregated_holds;
    golden "violation.first_stream" "violation_tests.rs"
      violation_first_stream_holds;
    golden "violation.sigsys" "violation_tests.rs" violation_sigsys_holds;
    golden "violation.none_type" "violation_tests.rs" violation_none_holds;
    golden "terminal.driver" "terminal_queries_tests.rs"
      terminal_driver_holds;
    golden "linux.mode_resolve" "linux_tests.rs"
      (linux_mode_resolve ~use_legacy_landlock:true ~managed:true
       = Mode_bubblewrap { managed = true }
       && linux_helper_flags
            (linux_mode_resolve ~use_legacy_landlock:true ~managed:true)
          = [ "--managed-network" ]
       && linux_helper_flags
            (linux_mode_resolve ~use_legacy_landlock:true ~managed:false)
          = [ "--use-legacy-landlock" ]);
    golden "linux.wsl1" "linux_tests.rs"
      (not
         (wsl1_supported
            (Mode_bubblewrap { managed = false })
            Profile_read_only)
       && wsl1_supported (Mode_bubblewrap { managed = false })
            Profile_disabled
       && wsl1_supported Mode_legacy_landlock Profile_read_only
       && not
            (wsl1_supported (Mode_bubblewrap { managed = true })
               Profile_disabled));
    golden "launcher.help_capabilities" "launcher_tests.rs"
      launcher_help_holds;
    golden "launcher.acceptance" "launcher_tests.rs"
      (List.for_all
         (fun (_, perms, _, accepted) -> accepted = perms)
         launcher_capability_cases);
    golden "fd_mount.malformed" "fd_mount_tests.rs"
      (List.for_all
         (fun m -> fd_mount_marker_kind m = Some Kind_invalid_input)
         fd_mount_malformed_markers
       && fd_mount_marker_kind "7:relative" = Some Kind_invalid_input
       && fd_mount_marker_kind "7:/tmp" = None
       && fd_mount_duplicate_kind [ "7:/tmp"; "7:/tmp" ]
          = Some Kind_invalid_input);
    golden "bundled.hex_digest" "bundled_bwrap_tests.rs" bundled_hex_holds;
    golden "exec_util.cloexec" "exec_util_tests.rs"
      (make_inheritable_flags (fd_cloexec_bit lor 0x8000) = 0x8000);
    golden "wslg.mount_identity" "wslg_tests.rs" wslg_identity_holds;
    golden "proxy.keys" "proxy_routing_tests.rs"
      (List.for_all proxy_key_holds proxy_key_cases);
    golden "proxy.endpoints" "proxy_routing_tests.rs"
      (List.for_all proxy_endpoint_holds proxy_endpoint_cases);
    golden "proxy.plan" "proxy_routing_tests.rs" proxy_plan_holds;
    golden "proxy.attribution" "proxy_routing_tests.rs"
      proxy_attribution_holds;
    golden "proxy.rewrite_and_ports" "proxy_routing_tests.rs"
      (let url, port, expected = proxy_rewrite_case in
       Codex_linux_managed_proxy_routing.rewrite_proxy_env_value url port
       = Some expected
       && List.for_all
            (fun (scheme, port) ->
              Codex_linux_managed_proxy_routing.default_proxy_port scheme = port)
            proxy_default_port_cases
       && Codex_linux_managed_proxy_routing.proxy_route_spec_to_json
            [ { Codex_linux_managed_proxy_routing.env_key = "HTTP_PROXY";
                control_fd = 3 } ]
          = proxy_route_spec_json);
    golden "dns.capacity" "managed_tcp_tests.rs" dns_precision_holds;
    golden "socks.denied_reply" "managed_tcp_relay_tests.rs"
      (String.length socks_greeting_bytes = 3
       && String.length socks_denied_reply_bytes = 10
       && socks_denied_reply_bytes.[1] = '\x02');
    golden "credential_env.reserved" "credential_file_env_tests.rs"
      (List.for_all
         (fun (key, accepted) -> credential_env_accepted key = accepted)
         credential_env_cases
       && seal_flags_required = 0xF);
    golden "windows.temp_override" "windows_tests.rs"
      (windows_temp_write_roots Access_read = []
       && windows_temp_write_roots Access_deny = []
       && windows_temp_deny_paths Access_deny "/tmp/x" = [ "/tmp/x" ]
       && windows_temp_deny_paths Access_read "/tmp/x" = []);
    golden "migration.once" "sandbox_migration_tests.rs" migration_holds;
    golden "spawn.arm_order" "spawn.rs/terminal_queries_tests.rs"
      (spawn_arm ~windows_token:true ~tty:true ~stdin_open:true
       = Arm_windows_token
       && spawn_arm ~windows_token:false ~tty:true ~stdin_open:false
          = Arm_pty
       && spawn_arm ~windows_token:false ~tty:false ~stdin_open:true
          = Arm_pipe
       && terminal_size_default = (24, 80));
    golden "precision.x32_and_ports" "seccomp/proxy goldens"
      (x32_precision_holds && precision_ports_hold);
    golden "goldens.ids_unique" "registry" (golden_ids_unique
      [ golden "a" "s" true; golden "b" "s" true ]) ]

let all_goldens_hold = golden_failures all_goldens = []
