(* Differential-loop scan registry + remaining live-backend /
   seatbelt / windows (OCCX-057/058) bodies + crate goldens,
   round 17 (sandbox side). The scan registry below is
   registration only: nothing here runs a differential check,
   forks, execs, spawns, binds a pipe/socket, impersonates a
   token, edits an ACL, or calls a platform/SDK API. 12h hard
   rule to 2026-12-24 07:36 CST: transcription only, no
   network/login/dialogue testing, no debugging; macOS seatbelt
   / Windows+MXC arms are parameter semantics only and never
   execute on this Linux host.

   Upstream (openai/codex 52baeae):
   - windows-sandbox-rs/src/{setup_acl_error.rs (43),
     setup_provisioning.rs (1632),
     setup_provisioning/{read_acl_mutex.rs (61),
     setup_runtime_bin.rs (229)},
     provisioning_client/refresh_retry.rs (105),
     uninstall_windows/retained_logons.rs (81),
     bin/command_runner/win/cwd_junction.rs (140),
     elevated_impl.rs (332)} -- the non-test files in the crate
     not named by any earlier sandbox module.
   - linux-sandbox/tests/suite/{bwrap_path.rs (264),
     credential_file_tests.rs (78), denied_files_tests.rs (751),
     managed_proxy_bridge_lifecycle_tests.rs (366),
     managed_proxy_unix_sockets_tests.rs (243),
     nested_metadata_tests.rs (204), root_metadata_tests.rs
     (396)}, sandboxing/src/sandbox_integrity/contents_tests.rs
     (143), arg0/src/janitor_tests.rs (98) -- host goldens.
   - the 38 windows-sandbox-rs *_tests.rs / tests files not
     named by earlier rounds (5,252 lines) -- P2 goldens.
   - differential surfaces: every sandbox-adjacent upstream
     crate already transcribed in rounds 1-16 (linux-sandbox,
     sandboxing, execpolicy{,-rules}, network-proxy domain /
     attribution surface, shell-command dangerous surface,
     guardian review, arg0, sandbox-summary, windows-sandbox-
     {rs,service}, mxc-sandbox, bwrap crate).

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): Codex_platform_host.host_platform /
   first_failure shape for ordered decisions,
   Codex_windows_sandbox_service_lifecycle refresh/ipc vocabulary,
   Codex_sandbox_golden_expectations classification shape. ococ checked:
   no seatbelt/windows/MXC/ACL/token/junction code exists to
   carry over (pty.ml/tool_bash.ml carry opencode semantics,
   CONTRACT section 6), noted here. Embedded constants copied
   1:1 per user rule; no credential values appear upstream in
   these files. *)

(* ---- 0. shared shapes ---- *)

type host_platform = Codex_platform_host.host_platform

let first_failure = Codex_platform_host.first_failure

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let join_path a b =
  if a = "" then b
  else if a.[String.length a - 1] = '/' || a.[String.length a - 1] = '\\'
  then a ^ b
  else a ^ "\\" ^ b

(* ---- 1. differential-loop scan registry (registration only) ----
   One row per difference surface for the post-hard-rule
   differential loop: surface name, upstream source file(s),
   occx counterpart module, comparison method, and the known
   version/host deviation that must be normalised (or recorded
   as expected) before a diff counts as a defect. Methods:
   - Bwrap_behavior: run both helpers under bubblewrap on the
     same fixture tree; compare exit status, stdout/stderr
     bytes, and the resulting filesystem state.
   - Seccomp_behavior: fork a probe child under each filter;
     compare per-syscall errno / kill outcome.
   - Policy_bytes: feed identical inputs to both policy
     builders; compare emitted bytes (argv, SBPL, JSON, env)
     exactly, order included.
   - State_compare: drive the same operation sequence against
     both implementations; compare observable state (registry
     contents, marker files, error wording, exit codes).
   - Golden_bytes: replay the upstream test expectation table
     against the occx pure function; byte-exact.
   - Platform_state: same as State_compare but only runnable
     on the platform (macOS seatbelt / Windows); registered
     for OCCX-057/058, never run on this Linux host. *)

type diff_method =
  | Bwrap_behavior
  | Seccomp_behavior
  | Policy_bytes
  | State_compare
  | Golden_bytes
  | Platform_state

let diff_method_spelling = function
  | Bwrap_behavior -> "bwrap-behavior"
  | Seccomp_behavior -> "seccomp-behavior"
  | Policy_bytes -> "policy-bytes"
  | State_compare -> "state-compare"
  | Golden_bytes -> "golden-bytes"
  | Platform_state -> "platform-state"

type diff_surface = {
  ds_name : string;
  ds_upstream : string;
  ds_occx : string;
  ds_method : diff_method;
  ds_deviation : string;
}

let dev_none = "none known at 52baeae"
let dev_oracle =
  "oracle binary is codex-cli 0.164.0-alpha.9, upstream tree is \
   52baeae HEAD; surface drift between them is expected, diff \
   against the tree first"
let dev_bwrap =
  "host bwrap 0.9.0; fresh --proc mount denied in this VM, \
   proc-fallback retry (mount_proc=false) is the comparable path"
let dev_p2 = "P2 platform arm (OCCX-057/058); not runnable on Linux"
let dev_kernel =
  "kernel-dependent: x32 alias spellings pre-5.4, AF_VSOCK and \
   landlock availability vary by host kernel"

let ds name upstream occx meth deviation =
  { ds_name = name; ds_upstream = upstream; ds_occx = occx;
    ds_method = meth; ds_deviation = deviation }

let differential_surfaces =
  [ ds "seccomp rule table + BPF install (all modes)"
      "linux-sandbox/src/seccomp.rs" "codex_seccomp"
      Seccomp_behavior dev_kernel;
    ds "seccomp x32 denied pairs + arch table"
      "linux-sandbox/src/seccomp.rs" "codex_seccomp_domain_policy"
      Seccomp_behavior dev_kernel;
    ds "bwrap full-read planner argv"
      "linux-sandbox/src/bwrap.rs" "codex_bwrap" Policy_bytes
      dev_bwrap;
    ds "bwrap restricted-read planner argv"
      "linux-sandbox/src/bwrap.rs" "codex_mount_planner"
      Policy_bytes dev_bwrap;
    ds "bwrap workspace-write behaviour (write/deny/.git mask)"
      "linux-sandbox/src/bwrap.rs" "codex_bwrap" Bwrap_behavior
      dev_bwrap;
    ds "bwrap read-only + danger-full-access behaviour"
      "sandboxing/src/manager.rs" "codex_sandbox_manager"
      Bwrap_behavior dev_bwrap;
    ds "mount plan ordering (denials, carveouts, seals)"
      "linux-sandbox/src/bwrap.rs" "codex_mount_planner"
      Policy_bytes dev_bwrap;
    ds "unreadable glob expand + mask"
      "linux-sandbox/src/bwrap.rs" "codex_bwrap" Bwrap_behavior
      dev_bwrap;
    ds "denied files suite (sibling/alias/bind redirect)"
      "linux-sandbox/tests/suite/denied_files_tests.rs"
      "codex_differential_goldens" Bwrap_behavior dev_bwrap;
    ds "nested + root metadata protection"
      "linux-sandbox/tests/suite/{nested,root}_metadata_tests.rs"
      "codex_differential_goldens" Bwrap_behavior dev_bwrap;
    ds "synthetic-mount registry lifecycle + peer cleanup"
      "linux-sandbox/src/bwrap.rs" "codex_synthetic_registry"
      State_compare dev_bwrap;
    ds "fd-pinned verify_pin TOCTOU + restriction case-fold"
      "linux-sandbox/src/fd_mount.rs" "codex_mount_projection_policy"
      State_compare dev_none;
    ds "launcher selection + capability probe"
      "linux-sandbox/src/launcher.rs" "codex_linux_helper_mounts"
      Policy_bytes dev_bwrap;
    ds "bundled bwrap candidates + digest refusal (exit 8)"
      "linux-sandbox/src/bundled_bwrap.rs"
      "codex_linux_helper_mounts" State_compare dev_none;
    ds "bwrap crate wrapper main + build script"
      "bwrap/src/main.rs + bwrap/build.rs"
      "codex_windows_sandbox_service_lifecycle" Golden_bytes dev_bwrap;
    ds "bwrap PATH probe must not launch writable candidate"
      "linux-sandbox/tests/suite/bwrap_path.rs"
      "codex_differential_goldens" State_compare dev_bwrap;
    ds "helper run_main stage order + clap/panic wording"
      "linux-sandbox/src/linux_run_main.rs" "codex_linux_sandbox"
      State_compare dev_oracle;
    ds "helper arg0 dispatch (alias + inner-exe-fd)"
      "arg0/src/lib.rs" "codex_sandbox_effect_interpreter" State_compare
      dev_oracle;
    ds "arg0 PATH aliases + janitor stale-entry rules"
      "arg0/src/lib.rs + arg0/src/janitor_tests.rs"
      "codex_platform_host" State_compare dev_none;
    ds "credential file projection + rotation masking"
      "linux-sandbox/src/credential_file.rs"
      "codex_linux_helper_mounts" Bwrap_behavior dev_bwrap;
    ds "credential env claim/seal + exec-env merge"
      "linux-sandbox/src/credential_file_env.rs"
      "codex_linux_helper_mounts" Policy_bytes dev_none;
    ds "daemon socket masks + mount-table identity"
      "linux-sandbox/src/daemon_mounts.rs"
      "codex_linux_helper_mounts" State_compare dev_bwrap;
    ds "helper mounts snapshot digest + verify/recheck"
      "linux-sandbox/src/helper_mounts.rs"
      "codex_linux_helper_mounts" Policy_bytes dev_none;
    ds "wslg distro-root rejection + mountinfo identity"
      "linux-sandbox/src/wslg.rs" "codex_linux_helper_mounts"
      Golden_bytes dev_none;
    ds "proxy routing env keys + rewrite + route-spec JSON"
      "linux-sandbox/src/proxy_routing.rs"
      "codex_linux_managed_proxy_routing" Policy_bytes dev_none;
    ds "proxy lifecycle listener handoff (SCM_RIGHTS)"
      "linux-sandbox/src/proxy_lifecycle.rs"
      "codex_linux_managed_proxy_routing" State_compare dev_none;
    ds "managed proxy bridge lifecycle + fd pressure"
      "linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs"
      "codex_differential_goldens" State_compare dev_bwrap;
    ds "managed proxy unix sockets allow-all isolation"
      "linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs"
      "codex_differential_goldens" Bwrap_behavior dev_bwrap;
    ds "transparent TCP TUN stack + synthetic DNS answers"
      "linux-sandbox/src/managed_tcp*.rs"
      "codex_managed_tcp_stack" State_compare dev_kernel;
    ds "SOCKS5 greeting/CONNECT + reply validation"
      "linux-sandbox/src/managed_tcp.rs"
      "codex_linux_managed_proxy_routing" Golden_bytes dev_none;
    ds "domain matcher + connect decision (deny wins)"
      "network-proxy/src/domain_matcher.rs" "codex_domain_matcher"
      Golden_bytes dev_none;
    ds "network proxy env tables + CONNECT/MITM decisions"
      "network-proxy/src/lib.rs" "codex_network_proxy"
      Policy_bytes dev_none;
    ds "proxy attribution frame codec + registry"
      "network-proxy/src/attribution.rs" "codex_proxy_attribution"
      Golden_bytes dev_none;
    ds "sandbox manager selection + transform order"
      "sandboxing/src/manager.rs" "codex_platform_spawn_pipeline"
      Policy_bytes dev_oracle;
    ds "policy transforms merge/intersect/effective"
      "sandboxing/src/policy_transforms.rs" "codex_sandbox_launch"
      Golden_bytes dev_none;
    ds "permission profile typed form + PathUri algebra"
      "protocol/src/permissions.rs" "codex_permission_profile"
      Golden_bytes dev_none;
    ds "violation denial detection + SIGSYS + path extract"
      "sandboxing/src/violation.rs" "codex_sandbox_manager"
      Golden_bytes dev_none;
    ds "terminal queries byte machine"
      "sandboxing/src/terminal_queries.rs"
      "codex_sandbox_integrity" Golden_bytes dev_none;
    ds "sandbox integrity contents checks"
      "sandboxing/src/sandbox_integrity/contents.rs"
      "codex_sandbox_integrity" Golden_bytes dev_none;
    ds "spawn dispatch arm order + stdio/tty policy"
      "sandboxing/src/spawn.rs" "codex_spawn_exec" State_compare
      dev_oracle;
    ds "execpolicy evaluation + network domains"
      "execpolicy/src/policy.rs" "codex_execpolicy" Golden_bytes
      dev_none;
    ds "execpolicy Starlark parser (def/load/comprehensions)"
      "execpolicy/src/parser.rs" "codex_execpolicy" Golden_bytes
      dev_none;
    ds "execpolicy amend + advisory lock + idempotence"
      "execpolicy/src/amend.rs" "codex_execpolicy" State_compare
      dev_none;
    ds "execpolicy sandbox migration one-shot marker"
      "execpolicy/src/sandbox_migration.rs"
      "codex_sandbox_golden_expectations" State_compare dev_none;
    ds "dangerous command classification (bash/PowerShell)"
      "shell-command/src/command_safety.rs"
      "codex_dangerous_command" Golden_bytes dev_none;
    ds "shell literal lowering + tree-sitter fail-closed"
      "shell-command/src/parse_command.rs" "codex_shell_lowering"
      Golden_bytes "grammar tables not yet extracted; opaque \
                    classification is the upstream fallback";
    ds "guardian review assessment + routing matrix"
      "core/src/guardian.rs" "codex_guardian_review" Golden_bytes
      dev_oracle;
    ds "guardian transcript truncation + composition bytes"
      "guardian-context/src/transcript.rs"
      "codex_guardian_transcript" Golden_bytes dev_none;
    ds "approval requirement decision + /approve retry"
      "core/src/exec_policy.rs" "codex_approval" State_compare
      dev_oracle;
    ds "sandbox summary labels + writable-roots order"
      "utils/sandbox-summary/src/lib.rs"
      "codex_sandbox_summary_debug_service" Golden_bytes dev_none;
    ds "debug-sandbox CLI arms + denial report format"
      "cli/src/debug_sandbox.rs" "codex_sandbox_summary_debug_service"
      State_compare dev_oracle;
    ds "exec-server local_process start/read/write/exit"
      "exec-server/src/local_process.rs" "codex_local_process"
      State_compare dev_oracle;
    ds "exec-server remote prepare gate order"
      "exec-server/src/process_sandbox.rs"
      "codex_daemon_remote_spawn" Policy_bytes dev_oracle;
    ds "seatbelt SBPL profile bytes (base/network/defaults)"
      "sandboxing/src/seatbelt.rs" "codex_seatbelt_windows"
      Policy_bytes dev_p2;
    ds "seatbelt unix-socket + access policy builders"
      "sandboxing/src/seatbelt.rs" "codex_platform_exec"
      Policy_bytes dev_p2;
    ds "seatbelt daemon protection + scratch roots"
      "sandboxing/src/seatbelt_daemon.rs" "codex_daemon_remote_spawn"
      Policy_bytes dev_p2;
    ds "seatbelt credential files (16-cap, hardlink rule)"
      "sandboxing/src/seatbelt_credential_files.rs"
      "codex_platform_exec" Platform_state dev_p2;
    ds "seatbelt spawn via /usr/bin/sandbox-exec"
      "sandboxing/src/spawn.rs" "codex_platform_effect_plans"
      Platform_state dev_p2;
    ds "seatbelt denial logger parse + dedup"
      "sandboxing/src/seatbelt.rs" "codex_sandbox_summary_debug_service"
      Golden_bytes dev_p2;
    ds "windows overrides resolve (token vs elevated refusals)"
      "sandboxing/src/windows.rs" "codex_seatbelt_windows"
      Golden_bytes dev_p2;
    ds "windows setup helper payload + mode dispatch"
      "windows-sandbox-rs/src/setup_provisioning.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "windows ACL edit order + ACE scopes + wording"
      "windows-sandbox-rs/src/acl.rs" "codex_platform_host"
      Platform_state dev_p2;
    ds "windows write-ACL failure summary/log split"
      "windows-sandbox-rs/src/setup_acl_error.rs"
      "codex_differential_goldens" Golden_bytes dev_p2;
    ds "windows read-ACL mutex existence/acquire"
      "windows-sandbox-rs/src/setup_provisioning/read_acl_mutex.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "windows runtime-bin read/execute repair walk"
      "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "windows restricted token flags + capability SID refusal"
      "windows-sandbox-rs/src/token.rs" "codex_platform_host"
      Platform_state dev_p2;
    ds "windows desktop policy sharing + create steps"
      "windows-sandbox-rs/src/desktop.rs" "codex_platform_host"
      Platform_state dev_p2;
    ds "windows WFP provider/sublayer + 12-filter table"
      "windows-sandbox-rs/src/firewall.rs" "codex_platform_exec"
      Platform_state dev_p2;
    ds "windows elevated capture (runner IPC + cancel writer)"
      "windows-sandbox-rs/src/elevated_impl.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "windows provisioning refresh restart retry"
      "windows-sandbox-rs/src/provisioning_client/refresh_retry.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "windows retained logons capture (<=2, distinct SID)"
      "windows-sandbox-rs/src/uninstall_windows/retained_logons.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "windows cwd junction create/reuse via mklink /J"
      "windows-sandbox-rs/src/bin/command_runner/win/cwd_junction.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "windows service IPC validate + machine policy"
      "windows-sandbox-service/src/ipc.rs"
      "codex_sandbox_summary_debug_service" Golden_bytes dev_p2;
    ds "windows service package lifecycle + removal fence"
      "windows-sandbox-service/src/package_lifecycle.rs"
      "codex_windows_sandbox_service_lifecycle" Platform_state dev_p2;
    ds "MXC prepare order + first-report bits + exit taxonomy"
      "mxc-sandbox/src/lib.rs" "codex_platform_effect_plans"
      Platform_state dev_p2;
    ds "MXC managed-network validation + create-args order"
      "mxc-sandbox/src/lib.rs" "codex_platform_exec" Policy_bytes
      dev_p2;
    ds "crate goldens: linux/sandboxing/execpolicy suites"
      "linux-sandbox/tests + sandboxing/src/*_tests.rs"
      "codex_sandbox_golden_expectations" Golden_bytes dev_bwrap;
    ds "crate goldens: windows test suites (38 files)"
      "windows-sandbox-rs/src/**/*_tests.rs"
      "codex_differential_goldens" Platform_state dev_p2;
    ds "host error wording goldens registry"
      "sandboxing + linux-sandbox error sites"
      "codex_platform_effect_plans" Golden_bytes dev_oracle ]

let differential_surface_count = List.length differential_surfaces

let differential_by_method m =
  List.filter (fun s -> s.ds_method = m) differential_surfaces

let differential_registry_ok =
  let names = List.map (fun s -> s.ds_name) differential_surfaces in
  let sorted = List.sort String.compare names in
  let rec no_dup = function
    | a :: (b :: _ as rest) -> a <> b && no_dup rest
    | _ -> true
  in
  no_dup sorted
  && List.for_all
       (fun s ->
         s.ds_name <> "" && s.ds_upstream <> "" && s.ds_occx <> ""
         && starts_with ~prefix:"codex_" s.ds_occx
         && s.ds_deviation <> "")
       differential_surfaces

(* ---- 2. windows setup_acl_error.rs (OCCX-058) ----
   Recording a diagnostic never changes whether a failed ACL
   operation is fatal: the summary is pushed to the refresh
   error list BEFORE the log write, so a log failure cannot
   lose the ACL failure; the log result is the return value. *)

type write_acl_operation = Wao_check | Wao_grant | Wao_deny

let record_acl_failure ~errors ~operation ~path ~error ~write_log =
  let detail = Printf.sprintf "%s: %s" path error in
  let summary, log =
    match operation with
    | Wao_check ->
        ( Printf.sprintf "write ACE check failed on %s" detail,
          Printf.sprintf "write ACE check failed on %s; continuing"
            detail )
    | Wao_grant ->
        ( Printf.sprintf "write ACE failed on %s" detail,
          Printf.sprintf "write ACE grant failed on %s" detail )
    | Wao_deny ->
        ( Printf.sprintf "deny ACE failed on %s" detail,
          Printf.sprintf "deny ACE failed on %s" detail )
  in
  errors := !errors @ [ summary ];
  write_log log

(* ---- 3. windows read_acl_mutex.rs (OCCX-058) ----
   Local\CodexSandboxReadAcl: existence probe opens with
   MUTEX_ALL_ACCESS and no inherit; only ERROR_FILE_NOT_FOUND
   (2) means absent, every other failure is an error. Acquire
   creates initially-owned; ERROR_ALREADY_EXISTS (183) closes
   the handle and yields None (another helper is running).
   Guard drop: ReleaseMutex then CloseHandle, results ignored. *)

let read_acl_mutex_name = "Local\\CodexSandboxReadAcl"
let mutex_all_access = 0x1F0001
let error_file_not_found = 2
let error_already_exists = 183

type mutex_probe =
  | Mp_exists
  | Mp_absent
  | Mp_error of string

let read_acl_mutex_exists_decision ~open_succeeded ~last_error =
  if open_succeeded then Mp_exists
  else if last_error = error_file_not_found then Mp_absent
  else Mp_error (Printf.sprintf "OpenMutexW failed: %d" last_error)

type mutex_acquire =
  | Ma_acquired (* guard held; drop releases then closes *)
  | Ma_already_running (* handle closed, None returned *)
  | Ma_error of string

let acquire_read_acl_mutex_decision ~create_succeeded ~last_error =
  if not create_succeeded then
    Ma_error (Printf.sprintf "CreateMutexW failed: %d" last_error)
  else if last_error = error_already_exists then Ma_already_running
  else Ma_acquired

let read_acl_mutex_guard_drop_steps = [ "ReleaseMutex"; "CloseHandle" ]

(* ---- 4. windows provisioning_client/refresh_retry.rs ----
   Resume gated registration refresh only after an authenticated
   service restart: only response-side pipe disconnections
   qualify, never failed authentication, failed request writes,
   explicit replies, or protocol errors. At most 2 restarts
   (one per managed account), both inside the original
   deadline; reconnect polls every 25ms and refuses a same-PID
   reuse or a SERVICE_START_PENDING listener. *)

let max_service_restarts = 2
let reconnect_poll_interval_ms = 25
let error_broken_pipe = 109
let error_no_data = 232
let error_pipe_not_connected = 233
let service_start_pending = 2

type refresh_response =
  | Rr_ok
  | Rr_io_error of string * int option (* kind spelling, raw os error *)
  | Rr_other_error

(* take_restart: decrements only on a qualifying disconnect
   with budget left and deadline not yet reached. *)
let take_restart ~response ~restarts_remaining ~now_ms ~deadline_ms =
  match response with
  | Rr_ok | Rr_other_error -> (false, restarts_remaining)
  | Rr_io_error (kind, raw) ->
      let qualifies =
        kind = "UnexpectedEof" || kind = "BrokenPipe"
        || (match raw with
            | Some code ->
                code = error_broken_pipe || code = error_no_data
                || code = error_pipe_not_connected
            | None -> false)
      in
      if restarts_remaining = 0 || now_ms >= deadline_ms
         || not qualifies
      then (false, restarts_remaining)
      else (true, restarts_remaining - 1)

let refresh_remaining_time ~now_ms ~deadline_ms =
  let remaining = max 0 (deadline_ms - now_ms) in
  if remaining = 0 then
    Error
      ( "TimedOut",
        "timed out waiting for restarted sandbox provisioning \
         service" )
  else Ok remaining

(* connect_after_restart accept rule: a pipe exists, its server
   PID differs from the previous one, and the service is no
   longer SERVICE_START_PENDING (listener precedes RUNNING). *)
let reconnect_accept ~pipe_present ~server_pid ~previous_pid
    ~service_state =
  pipe_present && server_pid <> previous_pid
  && service_state <> service_start_pending

let reconnect_sleep_ms ~now_ms ~deadline_ms =
  match refresh_remaining_time ~now_ms ~deadline_ms with
  | Error _ -> None
  | Ok remaining -> Some (min remaining reconnect_poll_interval_ms)

(* send() step order per attempt: remaining_time, verify_server
   (context "authenticate provisioning pipe server"),
   write_provisioning_frame (context "send sandbox provisioning
   request"), read_response, maybe drop + reconnect. Auth and
   write failures propagate immediately, never retried. *)
let refresh_send_steps =
  [ "remaining_time(deadline)";
    "verify_server (authenticate provisioning pipe server)";
    "write_provisioning_frame (send sandbox provisioning request)";
    "read_response(deadline)";
    "take_restart? drop pipe + connect_after_restart : return" ]

(* ---- 5. windows uninstall retained_logons.rs ----
   Pins only cleanup-owned login sessions: at most 2 tokens,
   each cloned to owned (keeps AuthenticationId from being
   recycled), SID must identify a distinct managed sandbox
   account, TokenStatistics returned length must match exactly. *)

let retained_logons_max_tokens = 2

type retained_token = {
  rt_sid : string; (* raw SID bytes as string *)
  rt_auth_id_low : int32;
  rt_auth_id_high : int32;
  rt_stats_returned_len : int;
}

let token_statistics_size = 56 (* sizeof TOKEN_STATISTICS, x64 *)

let retained_logons_capture ~managed_sids ~tokens =
  if List.length tokens > retained_logons_max_tokens then
    Error "too many retained cleanup tokens"
  else
    let rec go seen = function
      | [] -> Ok (List.rev seen)
      | t :: rest ->
          if
            not
              (List.mem t.rt_sid managed_sids
              && not
                   (List.exists
                      (fun s -> s.rt_sid = t.rt_sid)
                      seen))
          then
            Error
              "cleanup token does not identify a distinct managed \
               sandbox account"
          else if t.rt_stats_returned_len <> token_statistics_size
          then Error "unexpected cleanup token statistics length"
          else go (t :: seen) rest
    in
    go [] tokens

let retained_logons_contains retained ~low ~high =
  List.exists
    (fun t -> t.rt_auth_id_low = low && t.rt_auth_id_high = high)
    retained

let retained_logons_contains_sid retained sid =
  List.exists (fun t -> t.rt_sid = sid) retained

(* GetTokenInformation failure context, verbatim. *)
let retained_logons_identify_context = "identify retained cleanup login"

(* ---- 6. windows command_runner cwd_junction.rs ----
   Junction name is the lowercase hex of Rust DefaultHasher
   (SipHash-1-3, keys 0/0) over the lossy path string's Hash
   (bytes + 0xff terminator for str). Root:
   %USERPROFILE%\.codex\.sandbox\cwd. Existing reparse point
   is reused; a non-reparse occupant is removed and recreated;
   creation shells to cmd /c mklink /J with raw quoted args. *)

let file_attribute_reparse_point = 0x400

let junction_root_for_userprofile userprofile =
  join_path (join_path (join_path userprofile ".codex") ".sandbox")
    "cwd"

(* SipHash-1-3 as in Rust core hash SipHasher13 with zero keys,
   which is what DefaultHasher::new() constructs. *)
let siphash13_zero_key (data : string) : int64 =
  let open Int64 in
  let rotl x b = logor (shift_left x b) (shift_right_logical x (64 - b)) in
  let v0 = ref 0x736f6d6570736575L in
  let v1 = ref 0x646f72616e646f6dL in
  let v2 = ref 0x6c7967656e657261L in
  let v3 = ref 0x7465646279746573L in
  let sipround () =
    v0 := add !v0 !v1; v1 := rotl !v1 13; v1 := logxor !v1 !v0;
    v0 := rotl !v0 32; v2 := add !v2 !v3; v3 := rotl !v3 16;
    v3 := logxor !v3 !v2; v0 := add !v0 !v3; v3 := rotl !v3 21;
    v3 := logxor !v3 !v0; v2 := add !v2 !v1; v1 := rotl !v1 17;
    v1 := logxor !v1 !v2; v2 := rotl !v2 32
  in
  let len = String.length data in
  let rec blocks i =
    if i + 8 <= len then begin
      let m = ref 0L in
      for j = 7 downto 0 do
        m :=
          logor (shift_left !m 8)
            (of_int (Char.code data.[i + j]))
      done;
      v3 := logxor !v3 !m;
      sipround ();
      v0 := logxor !v0 !m;
      blocks (i + 8)
    end
    else i
  in
  let rem_start = blocks 0 in
  let last = ref (shift_left (of_int len) 56) in
  for j = len - 1 downto rem_start do
    last :=
      logor !last
        (shift_left (of_int (Char.code data.[j]))
           (8 * (j - rem_start)))
  done;
  v3 := logxor !v3 !last;
  sipround ();
  v0 := logxor !v0 !last;
  v2 := logxor !v2 0xffL;
  sipround (); sipround (); sipround ();
  logxor (logxor !v0 !v1) (logxor !v2 !v3)

(* Hash for str writes the bytes then a single 0xff byte. *)
let junction_name_for_path path =
  Printf.sprintf "%Lx" (siphash13_zero_key (path ^ "\xff"))

type junction_existing =
  | Je_absent
  | Je_reparse_point
  | Je_other_occupant
  | Je_stat_error of string

type junction_decision =
  | Jd_reuse of string (* log line, Some junction_path *)
  | Jd_recreate of string (* log line, remove then mklink *)
  | Jd_create
  | Jd_fail of string (* log line, None *)

let junction_decide ~junction_path = function
  | Je_absent -> Jd_create
  | Je_reparse_point ->
      Jd_reuse
        (Printf.sprintf "junction: reusing existing %s" junction_path)
  | Je_other_occupant ->
      Jd_recreate
        (Printf.sprintf
           "junction: existing path is not a reparse point, \
            recreating %s"
           junction_path)
  | Je_stat_error err ->
      Jd_fail
        (Printf.sprintf "junction: failed to stat existing %s: %s"
           junction_path err)

let junction_create_log ~link ~target =
  Printf.sprintf "junction: creating via cmd /c mklink /J \"%s\" \"%s\""
    link target

let junction_mklink_raw_args ~link ~target =
  [ "/c"; "mklink"; "/J";
    Printf.sprintf "\"%s\"" link; Printf.sprintf "\"%s\"" target ]

(* Success requires both a zero status and the junction now
   existing; failure logs status/stdout/stderr trimmed. Missing
   USERPROFILE or a root-create failure yields None silently
   apart from the log_note. *)
let junction_outcome ~status_success ~exists_after =
  status_success && exists_after

(* ---- 7. windows elevated_impl.rs capture body ----
   run_windows_sandbox_capture_for_permission_profile: resolve
   permissions, normalise env (null device, pager, PATH, git
   safe.directory), ensure <codex_home>\.sandbox, log_start,
   require logon creds (Reconcile proxy mode), cap SIDs
   (workspace-write: one per effective write root, empty is
   fatal; else readonly), allow_null_device on the first cap,
   desktop policy, SpawnRequest (tty/stdin_open false, no
   private desktop), retry_runner_spawn_once with cred refresh,
   cancel writer (50ms park, Terminate frame version 1), frame
   loop (SpawnReady ignored, Output decoded per stream, Exit
   ends, Error/other fatal), metrics, success/failure log.
   Off-Windows stub bails verbatim. *)

let elevated_off_windows_wording =
  "Windows sandbox is only available on Windows"
let elevated_no_write_cap_wording =
  "workspace-write sandbox has no writable root capability SIDs"
let elevated_cancel_park_ms = 50
let elevated_terminate_frame_version = 1

let elevated_capture_steps =
  [ "ResolvedWindowsSandboxPermissions::try_from_permission_profile";
    "normalize_null_device_env"; "ensure_non_interactive_pager";
    "inherit_path_env"; "inject_git_safe_directory(cwd)";
    "ensure_codex_home_exists(<codex_home>/.sandbox)"; "log_start";
    "require_logon_sandbox_creds (Reconcile)";
    "load_or_create_cap_sids"; "allow_null_device(first cap SID)";
    "DesktopPolicy::elevated"; "retry_runner_spawn_once";
    "spawn_cancel_writer (50ms park)";
    "frame loop SpawnReady/Output/Exit/Error";
    "record_command metrics"; "log_success | log_failure" ]

let elevated_cap_sid_selection ~uses_write_capabilities
    ~write_root_cap_sids ~readonly_cap_sid =
  if uses_write_capabilities then
    if write_root_cap_sids = [] then
      Error elevated_no_write_cap_wording
    else Ok write_root_cap_sids
  else Ok [ readonly_cap_sid ]

type runner_frame =
  | Rf_spawn_ready
  | Rf_output of [ `Stdout | `Stderr ] * (string, string) result
  | Rf_exit of int * bool (* exit_code, timed_out *)
  | Rf_error of string
  | Rf_other of string
  | Rf_closed

type capture_state = {
  cs_stdout : string;
  cs_stderr : string;
}

type capture_step =
  | Cs_continue of capture_state
  | Cs_done of int * bool * capture_state
  | Cs_fail of string

let elevated_capture_frame state = function
  | Rf_spawn_ready -> Cs_continue state
  | Rf_output (`Stdout, Ok bytes) ->
      Cs_continue { state with cs_stdout = state.cs_stdout ^ bytes }
  | Rf_output (`Stderr, Ok bytes) ->
      Cs_continue { state with cs_stderr = state.cs_stderr ^ bytes }
  | Rf_output (_, Error err) -> Cs_fail err
  | Rf_exit (code, timed_out) -> Cs_done (code, timed_out, state)
  | Rf_error message ->
      Cs_fail (Printf.sprintf "runner error: %s" message)
  | Rf_other debug ->
      Cs_fail
        (Printf.sprintf "unexpected runner message during capture: %s"
           debug)
  | Rf_closed -> Cs_fail "runner pipe closed before exit"

let elevated_capture_log ~exit_code =
  if exit_code = 0 then `Success
  else `Failure (Printf.sprintf "exit code %d" exit_code)

(* SpawnRequest field facts fixed by this body. *)
let elevated_spawn_request_facts =
  [ ("tty", "false"); ("stdin_open", "false");
    ("private_desktop_name", "None");
    ("codex_home", "<codex_home>/.sandbox");
    ("real_codex_home", "<codex_home>") ]

(* ---- 8. windows setup_provisioning.rs body ----
   Payload (serde; deny/allow lists, otel, user_profile,
   allow_profile_listing, mode, runtime, refresh_only all
   defaulted; runtime skipped when legacy), SetupMode kebab
   spellings, provisions_accounts matrix, real_main order,
   run_setup dispatch, read-ACL helper spawn, apply_read_acls
   skip/grant order, lock_sandbox_dir policy matrix +
   metadata_policy_matches prefix rule, workspace cap SID
   fallback, profile_access. *)

type setup_mode =
  | Sm_full
  | Sm_interactive_provision
  | Sm_provision_only
  | Sm_read_acls_only

let setup_mode_spelling = function
  | Sm_full -> "full"
  | Sm_interactive_provision -> "interactive-provision"
  | Sm_provision_only -> "provision-only"
  | Sm_read_acls_only -> "read-acls-only"

let setup_mode_of_spelling = function
  | "full" -> Some Sm_full
  | "interactive-provision" -> Some Sm_interactive_provision
  | "provision-only" -> Some Sm_provision_only
  | "read-acls-only" -> Some Sm_read_acls_only
  | _ -> None

let setup_provisions_accounts mode ~refresh_only =
  match mode with
  | Sm_provision_only | Sm_interactive_provision -> true
  | Sm_full -> not refresh_only
  | Sm_read_acls_only -> false

let setup_writes_marker mode ~refresh_only =
  (not refresh_only) && mode <> Sm_read_acls_only

(* Payload field order on the wire. *)
let setup_payload_fields =
  [ "version"; "offline_username"; "online_username"; "codex_home";
    "command_cwd"; "read_roots"; "write_roots"; "deny_read_paths";
    "deny_write_paths"; "proxy_ports"; "allow_local_binding"; "otel";
    "real_user"; "user_profile"; "allow_profile_listing"; "mode";
    "runtime"; "refresh_only" ]

let setup_payload_defaulted_fields =
  [ "deny_read_paths"; "deny_write_paths"; "allow_local_binding";
    "otel"; "user_profile"; "allow_profile_listing"; "mode";
    "runtime"; "refresh_only" ]

(* real_main: read payload env, base64 decode, JSON parse (each
   failure is a SetupFailure with verbatim wording), record
   mode for the error log, version gate, setup guard iff
   provisions_accounts, then run_payload. main() on error
   reopens the setup log under the recorded mode (default
   ProvisionOnly) and writes the error report. *)
let setup_real_main_steps =
  [ "read payload environment (failed to read payload environment)";
    "base64 decode (failed to decode payload b64)";
    "parse payload json (failed to parse payload json)";
    "record setup_mode"; "payload version gate";
    "setup guard iff provisions_accounts"; "run_payload" ]

let setup_log_kind = function
  | Sm_provision_only -> "setup_log_writer"
  | Sm_full | Sm_interactive_provision | Sm_read_acls_only ->
      "daily sandbox log"

let setup_run_dispatch = function
  | Sm_read_acls_only -> "run_read_acl_only"
  | Sm_interactive_provision | Sm_provision_only ->
      "provision_sandbox + run_provision_only"
  | Sm_full -> "run_setup_full"

(* spawn_read_acl_helper: clone payload, force ReadAclsOnly +
   refresh_only, base64 JSON via launch_environment, null
   stdio, CREATE_NO_WINDOW, fire-and-forget spawn. *)
let create_no_window = 0x08000000

let read_acl_helper_payload mode refresh_only =
  ignore (mode, refresh_only);
  (Sm_read_acls_only, true)

let read_acl_helper_contexts =
  [ "locate setup helper"; "spawn read ACL helper" ]

(* run_read_acl_only: if the read-ACL mutex already exists the
   helper is running and this run skips; grant_read_acls
   errors are summarised then bail "read ACL run had errors". *)
let read_acl_only_decision ~mutex_exists =
  if mutex_exists then
    `Skip "read ACL helper already running; skipping"
  else `Run

let grant_read_acls_outcome refresh_errors =
  match refresh_errors with
  | [] -> Ok "read ACL run completed"
  | errs ->
      Error
        ( Printf.sprintf "read ACL run completed with errors: [%s]"
            (String.concat "; " errs),
          "read ACL run had errors" )

(* apply_read_acls per root: missing root logs + skips; builtin
   rx subjects already allowed skips; sandbox group already
   allowed skips; otherwise grant with inheritance, failure
   recorded in refresh_errors and logged, never fatal.
   read_mask_allows_or_log: check error records + logs
   "; continuing" and reports false (so a grant is attempted). *)
type read_acl_root_decision =
  | Rar_skip_missing of string
  | Rar_skip_builtin_has
  | Rar_skip_sandbox_has
  | Rar_grant of string

let apply_read_acls_decision ~access_label ~root ~exists ~builtin_has
    ~sandbox_has =
  if not exists then
    Rar_skip_missing
      (Printf.sprintf "%s root %s missing; skipping" access_label root)
  else if builtin_has then Rar_skip_builtin_has
  else if sandbox_has then Rar_skip_sandbox_has
  else
    Rar_grant
      (Printf.sprintf "granting %s ACE to %s for sandbox users"
         access_label root)

let read_mask_check_failure ~access_label ~root ~label ~error =
  let suffix =
    match label with None -> "" | Some l -> " for " ^ l
  in
  let summary =
    Printf.sprintf "%s mask check failed on %s%s: %s" access_label
      root suffix error
  in
  (summary, summary ^ "; continuing", false)

(* workspace_write_cap_sids_for_path: SIDs of overlapping write
   roots in order; if none overlap, fall back to the cwd root
   when there are no write roots, else to every write root. *)
let workspace_cap_sid_roots ~write_roots ~overlapping ~command_cwd =
  if overlapping <> [] then overlapping
  else if write_roots = [] then [ command_cwd ]
  else write_roots

(* lock_sandbox_dir: ProvisionOnly binds ACL mutation to a
   no-reparse handle (VerifyInherited opens existing READ_CONTROL;
   other policies open-or-create READ_CONTROL|WRITE_DAC); other
   modes create_dir_all and use the named API. Entries order:
   sandbox group (caller mask/mode), SYSTEM, Administrators,
   real user; all OBJECT|CONTAINER inherit. ApplyProtected adds
   PROTECTED_DACL and SYSTEM gains WRITE_DAC. VerifyInherited
   compares instead of applying and never writes. *)
type directory_acl =
  | Da_verify_inherited
  | Da_apply_inherited
  | Da_apply_protected

let deny_access_mode = 3
let grant_access_mode = 1

let lock_sandbox_dir_plan mode policy =
  let handle =
    match mode with
    | Sm_provision_only -> (
        match policy with
        | Da_verify_inherited ->
            "open_directory_no_reparse OpenExisting READ_CONTROL"
        | Da_apply_inherited | Da_apply_protected ->
            "open_directory_no_reparse OpenOrCreate \
             READ_CONTROL|WRITE_DAC")
    | Sm_full | Sm_interactive_provision | Sm_read_acls_only ->
        "create_dir_all, no handle"
  in
  let security_information =
    match policy with
    | Da_verify_inherited | Da_apply_inherited ->
        "DACL_SECURITY_INFORMATION"
    | Da_apply_protected ->
        "DACL_SECURITY_INFORMATION|PROTECTED_DACL_SECURITY_INFORMATION"
  in
  let system_mask =
    match policy with
    | Da_apply_protected -> "modify|WRITE_DAC"
    | Da_verify_inherited | Da_apply_inherited -> "modify"
  in
  let apply_api =
    match (mode, policy) with
    | _, Da_verify_inherited -> "verify only (metadata_policy_matches)"
    | Sm_provision_only, _ -> "SetSecurityInfo"
    | _, _ -> "SetNamedSecurityInfoW"
  in
  (handle, security_information, system_mask, apply_api)

let lock_sandbox_dir_entries =
  [ "sandbox_group (caller mask/mode)"; "SYSTEM (grant)";
    "Administrators (modify, grant)"; "real_user (grant)" ]

let lock_sandbox_dir_errors =
  [ "ConvertStringSidToSidW failed: %d";
    "SetEntriesInAclW sandbox dir failed: %d";
    "verification requires a service directory handle";
    "metadata directory permissions differ";
    "%s sandbox dir failed: %d" ]

(* metadata_policy_matches: no current DACL is false; current
   ACE byte strings must start with the expected explicit ACEs
   and every remaining ACE must carry INHERITED_ACE (0x10 in
   AceFlags, byte 1). Extra explicit permissions fail. *)
let inherited_ace_flag = 0x10

let metadata_policy_matches ~current ~expected =
  match current with
  | None -> false
  | Some current ->
      let rec prefix c e =
        match (c, e) with
        | _, [] -> Some c
        | a :: c', b :: e' -> if a = b then prefix c' e' else None
        | [], _ :: _ -> None
      in
      (match prefix current expected with
       | None -> false
       | Some rest ->
           List.for_all
             (fun ace ->
               String.length ace > 1
               && Char.code ace.[1] land inherited_ace_flag <> 0)
             rest)

(* profile_access: ASCII-lowercased command_cwd must start with
   the ASCII-lowercased profile (component-wise Path::starts_with
   after lowercasing the whole OsStr), else RevokeListing; under
   the profile, Lookup only when allow_profile_listing and no
   deny_read_paths (listing would disclose denied children),
   else AttributesOnly. *)
type profile_access =
  | Pa_revoke_listing
  | Pa_attributes_only
  | Pa_lookup

let ascii_lowercase s =
  String.map
    (fun c ->
      if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    s

let profile_access_decision ~command_cwd ~profile
    ~allow_profile_listing ~deny_read_paths_empty =
  let cwd = ascii_lowercase command_cwd in
  let profile = ascii_lowercase profile in
  let under =
    cwd = profile
    || starts_with ~prefix:(profile ^ "\\") cwd
    || starts_with ~prefix:(profile ^ "/") cwd
  in
  if not under then Pa_revoke_listing
  else if allow_profile_listing && deny_read_paths_empty then Pa_lookup
  else Pa_attributes_only

(* ---- 9. windows setup_runtime_bin.rs ----
   ensure_codex_app_runtime_paths_readable: for each runtime
   path that is a real (non-reparse) directory, check
   FILE_GENERIC_READ|EXECUTE for the sandbox group
   (require_all_bits); check failure records + logs
   "; continuing" and falls through to grant; grant uses
   OBJECT|CONTAINER inherit; failures recorded, never fatal.
   Then the LocalAppData runtimes tree walk: ancestors must all
   be non-reparse dirs (missing ancestor = (0,0) no-op), DFS
   stack, reparse skipped, NotFound skipped at every step,
   grant-then-verify per path, repaired counted only when the
   grant changed something, slow walks (>=500ms) log
   runtime_acl elapsed/checked/repaired. *)

let file_generic_read = 0x00120089
let file_generic_execute = 0x001200A0
let object_inherit_ace = 0x1
let container_inherit_ace = 0x2
let runtime_acl_slow_log_ms = 500

let runtime_read_execute_mask =
  file_generic_read lor file_generic_execute

let runtime_paths ~local_app_data ~user_profile =
  let from_local =
    match local_app_data with
    | None -> []
    | Some root -> [ join_path (join_path root "OpenAI") "Codex" ]
  in
  let from_profile =
    match user_profile with
    | None -> []
    | Some profile ->
        [ join_path (join_path profile ".cache") "codex-runtimes" ]
  in
  from_local @ from_profile

let local_app_data_root ~local_app_data_env ~user_profile =
  match local_app_data_env with
  | Some _ as v -> v
  | None ->
      Option.map
        (fun p -> join_path (join_path p "AppData") "Local")
        user_profile

let runtime_tree_root local_app_data =
  join_path
    (join_path (join_path local_app_data "OpenAI") "Codex")
    "runtimes"

type runtime_path_decision =
  | Rp_skip_not_real_dir
  | Rp_skip_has_access
  | Rp_grant of string list (* log lines, in order *)

let runtime_path_decision ~path ~is_dir ~is_reparse ~check
    =
  if (not is_dir) || is_reparse then Rp_skip_not_real_dir
  else
    match check with
    | Ok true -> Rp_skip_has_access
    | Ok false ->
        Rp_grant
          [ Printf.sprintf
              "granting read/execute ACE to %s for sandbox users"
              path ]
    | Error err ->
        let summary =
          Printf.sprintf
            "runtime read/execute mask check failed on %s for \
             sandbox_group: %s"
            path err
        in
        Rp_grant
          [ summary ^ "; continuing";
            Printf.sprintf
              "granting read/execute ACE to %s for sandbox users"
              path ]

let runtime_grant_failure ~path ~error =
  let summary =
    Printf.sprintf "grant read/execute ACE failed on %s for \
                    sandbox_group: %s"
      path error
  in
  (summary, summary)

let runtime_tree_inheritance ~is_dir =
  if is_dir then object_inherit_ace lor container_inherit_ace else 0

let runtime_acl_log ~elapsed_ms ~checked ~repaired =
  if elapsed_ms >= runtime_acl_slow_log_ms then
    Some
      (Printf.sprintf "runtime_acl elapsed_ms=%d checked=%d \
                       repaired=%d"
         elapsed_ms checked repaired)
  else None

let runtime_tree_error_contexts =
  [ "inspect runtime ancestor %s"; "inspect runtime path %s";
    "runtime read/execute access still missing";
    "validate runtime read/execute access on %s";
    "enumerate runtime directory %s";
    "runtime read/execute validation failed: %s" ]

(* Ancestor gate: any missing ancestor, non-dir, or reparse
   ancestor makes the whole walk a (0,0) no-op. *)
let runtime_tree_ancestor_gate ancestors =
  List.for_all
    (fun (exists, is_dir, is_reparse) ->
      exists && is_dir && not is_reparse)
    ancestors


(* ---- 10. crate goldens: linux suite + contents + janitor ----
   Host goldens (bwrap/seccomp real-run) registered, never run
   this round. Classification follows codex_sandbox_golden_expectations:
   Host_bwrap needs a bubblewrap child, Host_fs needs a real
   fixture tree, Pure is decidable from tables alone. *)

type golden_class = Gc_pure | Gc_host_fs | Gc_host_bwrap | Gc_platform

type golden_file = {
  gf_path : string;
  gf_lines : int;
  gf_tests : string list;
  gf_class : golden_class;
}

let gf path lines tests cls =
  { gf_path = path; gf_lines = lines; gf_tests = tests;
    gf_class = cls }

let linux_suite_goldens =
  [ gf "linux-sandbox/tests/suite/bwrap_path.rs" 264
      [ "child_workdir_does_not_probe_or_launch_writable_parent_bwrap";
        "managed_network_does_not_probe_writable_bwrap" ]
      Gc_host_fs;
    gf "linux-sandbox/tests/suite/credential_file_tests.rs" 78
      [ "workspace_credentials_stay_masked_across_host_rotation" ]
      Gc_host_bwrap;
    gf "linux-sandbox/tests/suite/denied_files_tests.rs" 751
      [ "missing_denials_preserve_sibling_access";
        "overlapping_masks_survive_peer_cleanup";
        "sandbox_starts_with_multiple_denied_files";
        "fresh_procfs_cannot_reopen_a_denied_file";
        "alias_grant_cannot_reopen_a_denied_child";
        "later_bind_cannot_redirect_an_earlier_views_mask" ]
      Gc_host_bwrap;
    gf
      "linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs"
      366
      [ "inner_stage_checks_supervisors_and_stops_with_bubblewrap";
        "reaps_bridges_after_exit_and_cancellation";
        "proxy_fd_pressure_preserves_socks_and_mount_cleanup" ]
      Gc_host_bwrap;
    gf
      "linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs"
      243
      [ "managed_proxy_allow_all_unix_sockets_preserves_network_isolation" ]
      Gc_host_bwrap;
    gf "linux-sandbox/tests/suite/nested_metadata_tests.rs" 204
      [ "sandbox_starts_with_nested_writable_metadata";
        "workspace_write_protects_resolved_gitdir_in_another_writable_root" ]
      Gc_host_bwrap;
    gf "linux-sandbox/tests/suite/root_metadata_tests.rs" 396
      [ "root_metadata_symlinks_cannot_reopen_approved_denials";
        "shared_tmpdir_metadata_cannot_restrict_the_workspace" ]
      Gc_host_bwrap;
    gf "sandboxing/src/sandbox_integrity/contents_tests.rs" 143
      [ "contents_respect_write_grants_and_carveouts";
        "deny_read_globs_protect_matching_contents_without_disabling_other_checks";
        "contents_follow_links_and_resolved_write_grants";
        "protected_metadata_contents_remain_read_only";
        "missing_target_has_no_contents_to_mutate" ]
      Gc_pure;
    gf "arg0/src/janitor_tests.rs" 98
      [ "janitor_keeps_cleaning_after_a_lock_error";
        "janitor_keeps_cleaning_after_a_removal_error";
        "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" ]
      Gc_host_fs ]

(* ---- 11. crate goldens: windows test suites (P2) ----
   The 38 *_tests.rs / tests files under windows-sandbox-rs not
   named by earlier rounds: 5,252 lines. All platform-state
   goldens (OCCX-058); fn counts include helpers. *)

let windows_test_goldens =
  [ gf "windows-sandbox-rs/src/acl_tests.rs" 241 [] Gc_platform;
    gf "windows-sandbox-rs/src/app_package_tests.rs" 176 [] Gc_platform;
    gf "windows-sandbox-rs/src/bin/command_runner/win/input_loop_tests.rs"
      86 [] Gc_platform;
    gf "windows-sandbox-rs/src/cmd_script_tests.rs" 19 [] Gc_platform;
    gf "windows-sandbox-rs/src/deny_read_resolver_access_tests.rs" 229
      [] Gc_platform;
    gf "windows-sandbox-rs/src/deny_read_state_tests.rs" 351 []
      Gc_platform;
    gf "windows-sandbox-rs/src/desktop/ssh_tests.rs" 48 [] Gc_platform;
    gf "windows-sandbox-rs/src/desktop_tests.rs" 295 [] Gc_platform;
    gf "windows-sandbox-rs/src/elevated/runner_metrics_tests.rs" 27 []
      Gc_platform;
    gf "windows-sandbox-rs/src/environment_transport_tests.rs" 146 []
      Gc_platform;
    gf "windows-sandbox-rs/src/file_write_tests.rs" 70 [] Gc_platform;
    gf "windows-sandbox-rs/src/helper_materialization/copy_tests.rs" 58
      [] Gc_platform;
    gf "windows-sandbox-rs/src/identity_integration_tests.rs" 274 []
      Gc_platform;
    gf "windows-sandbox-rs/src/launch_environment_tests.rs" 16 []
      Gc_platform;
    gf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" 194 []
      Gc_platform;
    gf
      "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs"
      121 [] Gc_platform;
    gf "windows-sandbox-rs/src/provisioning_client_tests.rs" 105 []
      Gc_platform;
    gf "windows-sandbox-rs/src/runtime_ownership_tests.rs" 280 []
      Gc_platform;
    gf "windows-sandbox-rs/src/service_identity_tests.rs" 26 []
      Gc_platform;
    gf "windows-sandbox-rs/src/setup_acl_error_tests.rs" 74 []
      Gc_platform;
    gf "windows-sandbox-rs/src/setup_launch_tests.rs" 136 []
      Gc_platform;
    gf "windows-sandbox-rs/src/setup_provisioning/acl_tests.rs" 236 []
      Gc_platform;
    gf
      "windows-sandbox-rs/src/setup_provisioning/firewall_apartment_tests.rs"
      40 [] Gc_platform;
    gf
      "windows-sandbox-rs/src/setup_provisioning/sandbox_users_tests.rs"
      104 [] Gc_platform;
    gf
      "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs"
      255 [] Gc_platform;
    gf
      "windows-sandbox-rs/src/setup_provisioning/setup_runtime_long_paths_tests.rs"
      80 [] Gc_platform;
    gf "windows-sandbox-rs/src/setup_refresh_tests.rs" 64 []
      Gc_platform;
    gf "windows-sandbox-rs/src/stdio_bridge_tests.rs" 63 []
      Gc_platform;
    gf "windows-sandbox-rs/src/token_groups_tests.rs" 118 []
      Gc_platform;
    gf "windows-sandbox-rs/src/token_tests.rs" 231 [] Gc_platform;
    gf "windows-sandbox-rs/src/token_user_tests.rs" 78 [] Gc_platform;
    gf "windows-sandbox-rs/src/unified_exec/backends/elevated_tests.rs"
      260 [] Gc_platform;
    gf
      "windows-sandbox-rs/src/unified_exec/backends/windows_common_tests.rs"
      34 [] Gc_platform;
    gf "windows-sandbox-rs/src/uninstall_windows/principals_tests.rs"
      245 [] Gc_platform;
    gf "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs"
      109 [] Gc_platform;
    gf "windows-sandbox-rs/src/wrapper_tests.rs" 195 [] Gc_platform;
    gf "windows-sandbox-rs/tests/helper_manifest.rs" 116 []
      Gc_platform;
    gf "windows-sandbox-rs/tests/support/src/staging.rs" 52 []
      Gc_platform ]

let golden_totals files =
  ( List.length files,
    List.fold_left (fun acc f -> acc + f.gf_lines) 0 files,
    List.fold_left
      (fun acc f -> acc + List.length f.gf_tests)
      0 files )

(* ---- 12. precision corners ---- *)

(* Junction hash: empty str hashes bytes [0xff] only; the name
   is lowercase hex with no padding (format "{:x}"). *)
let junction_name_is_lowercase_hex name =
  String.length name > 0
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
       name

(* Refresh budget: two restarts maximum, third disconnect is
   returned to the caller even inside the deadline. *)
let refresh_budget_exhaustion =
  let step (resp, budget) =
    take_restart ~response:resp ~restarts_remaining:budget ~now_ms:0
      ~deadline_ms:10_000
  in
  let r1, b1 = step (Rr_io_error ("BrokenPipe", None), 2) in
  let r2, b2 = step (Rr_io_error ("UnexpectedEof", None), b1) in
  let r3, b3 = step (Rr_io_error ("Other", Some 109), b2) in
  (r1, r2, r3, b3)

(* ACL summary is retained even when the log write fails. *)
let acl_failure_retained_on_log_error =
  let errors = ref [] in
  let result =
    record_acl_failure ~errors ~operation:Wao_grant ~path:"C:\\x"
      ~error:"denied" ~write_log:(fun _ -> Error "log full")
  in
  (!errors, result)

let round17_goldens_hold =
  differential_registry_ok
  && differential_surface_count >= 70
  && List.length (differential_by_method Platform_state) >= 15
  && List.length (differential_by_method Bwrap_behavior) >= 7
  && List.length (differential_by_method Policy_bytes) >= 10
  && golden_totals linux_suite_goldens = (9, 2543, 25)
  && golden_totals windows_test_goldens = (38, 5252, 0)
  && setup_mode_of_spelling "read-acls-only" = Some Sm_read_acls_only
  && setup_provisions_accounts Sm_full ~refresh_only:true = false
  && setup_provisions_accounts Sm_provision_only ~refresh_only:true
  && not (setup_provisions_accounts Sm_read_acls_only ~refresh_only:false)
  && read_acl_mutex_exists_decision ~open_succeeded:false ~last_error:2
     = Mp_absent
  && acquire_read_acl_mutex_decision ~create_succeeded:true
       ~last_error:183
     = Ma_already_running
  && refresh_budget_exhaustion = (true, true, false, 0)
  && acl_failure_retained_on_log_error
     = ([ "write ACE failed on C:\\x: denied" ], Error "log full")
  && junction_root_for_userprofile "C:\\Users\\a"
     = "C:\\Users\\a\\.codex\\.sandbox\\cwd"
  && junction_name_is_lowercase_hex
       (junction_name_for_path "C:\\Users\\a\\project")
  && junction_name_for_path "C:\\a" = junction_name_for_path "C:\\a"
  && junction_name_for_path "C:\\a" <> junction_name_for_path "C:\\b"
  && profile_access_decision ~command_cwd:"C:\\Users\\alice\\project"
       ~profile:"C:\\Users\\Alice" ~allow_profile_listing:true
       ~deny_read_paths_empty:true
     = Pa_lookup
  && profile_access_decision ~command_cwd:"C:\\Users\\Alice2"
       ~profile:"C:\\Users\\Alice" ~allow_profile_listing:true
       ~deny_read_paths_empty:true
     = Pa_revoke_listing
  && runtime_paths ~local_app_data:(Some "C:\\L")
       ~user_profile:(Some "C:\\U")
     = [ "C:\\L\\OpenAI\\Codex"; "C:\\U\\.cache\\codex-runtimes" ]
  && metadata_policy_matches
       ~current:(Some [ "ace1"; "\x00\x10rest" ]) ~expected:[ "ace1" ]
  && not
       (metadata_policy_matches
          ~current:(Some [ "ace1"; "\x00\x00extra" ]) ~expected:[ "ace1" ])
  && elevated_cap_sid_selection ~uses_write_capabilities:true
       ~write_root_cap_sids:[] ~readonly_cap_sid:"S-1"
     = Error elevated_no_write_cap_wording
