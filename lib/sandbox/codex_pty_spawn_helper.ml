(* Platform spawn long tail + Bazel registry + scan extension,
   round 20 (sandbox side). Transcription only: nothing here
   spawns, signals, or runs a differential check. 12h hard rule
   to 2026-12-24 07:36 CST.

   Upstream files (codex 52baeae) whose names no earlier sandbox
   module mentions: utils/pty/src/{spawn_helper,spawn_helper_main,
   linux_fds,linux_process_group,unix_io}.rs,
   utils/pty/src/win/procthreadattr.rs (wezterm-derived, MIT,
   attribution preserved below), uds/src/{windows_peer,
   windows_socket_validation}.rs, and the BUILD.bazel of every
   sandbox crate (sandboxing, linux-sandbox, execpolicy,
   windows-sandbox-rs + tests/support, windows-sandbox-service,
   mxc-sandbox, shell-command, arg0, bwrap). Live execution
   bodies stay with their owners (pty child/process, daemon);
   every constant, argv order, report byte, fallback decision
   and refusal wording is pinned here.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): spawn/pty vocabulary re-expressed from
   ococ lib/pty.ml + lib/pty_protocol.ml (opencode pty semantics,
   CONTRACT section 6); registry shape carried from
   Codex_test_function_registry. ococ checked: no spawn-helper, pidfd
   group, or ConPTY attribute-list equivalent. *)

(* ---- 1. utils/pty spawn_helper.rs ---- *)

type spawn_setup = Setup_pipe | Setup_pty

let spawn_setup_name = function Setup_pipe -> "pipe" | Setup_pty -> "pty"

let helper_arg = "--codex-run-as-process-setup"
let max_env_bytes = 8 * 1024 * 1024
let report_prefix = 0
let helper_exe = "/proc/self/exe"
let proc_self_cmdline = "/proc/self/cmdline"

(* init_spawn_helper: empty args -> read /proc/self/cmdline,
   require trailing NUL, split on NUL (musl constructors run
   before argv init); arg[1] = HELPER_ARG dispatches and never
   returns; otherwise HELPER_READY set iff /proc/self/exe
   metadata succeeds. Unregistered executables keep old spawn
   behavior. is_available reads the relaxed atomic. *)
type init_decision = Init_dispatch | Init_register of bool | Init_noop

let init_decision ~args ~cmdline ~exe_metadata_ok =
  let args =
    match args with
    | [] -> (
        match cmdline with
        | Some raw
          when String.length raw > 0 && raw.[String.length raw - 1] = '\x00' ->
            String.split_on_char '\x00'
              (String.sub raw 0 (String.length raw - 1))
        | _ -> [])
    | _ -> args
  in
  match args with
  | _ :: second :: _ when second = helper_arg -> Init_dispatch
  | [] -> Init_noop
  | _ -> Init_register exe_metadata_ok

(* Environment transfer encoding: only set (non-removal) entries,
   key=value each NUL-terminated (CString, so an embedded NUL in
   key or value is an error); total over MAX_ENV_BYTES is E2BIG
   before any helper resource is prepared. *)
let encode_environment entries =
  let buf = Buffer.create 256 in
  let bad = ref false in
  List.iter
    (fun (key, value) ->
      match value with
      | None -> ()
      | Some value ->
          if String.contains key '\x00' || String.contains value '\x00' then
            bad := true
          else begin
            Buffer.add_string buf key;
            Buffer.add_char buf '=';
            Buffer.add_string buf value;
            Buffer.add_char buf '\x00'
          end)
    entries;
  if !bad then Error `Embedded_nul
  else if Buffer.length buf > max_env_bytes then Error `E2big
  else Ok (Buffer.contents buf)

(* Helper argv, exact order: HELPER_EXE, HELPER_ARG, control fd,
   parent pid, pipe|pty, inherited fds comma-joined (empty string
   when none), cwd ("." default), program, arg0 (program
   default), target args. Empty environment; drop policy
   ReapOnly; stdin mirrors target (piped/null/file clone);
   stdout/stderr files cloned; inherited fds = target's + control
   fd last. validate() runs first and its error propagates;
   unavailable helper, resource-preparation failure, and native
   spawn None/error all fall back to direct spawn (Ok None). *)
let helper_argv ~control_fd ~parent_pid ~setup ~inherited_fds ~cwd ~program
    ~arg0 ~args =
  [ helper_exe; helper_arg; string_of_int control_fd;
    string_of_int parent_pid; spawn_setup_name setup;
    String.concat "," (List.map string_of_int inherited_fds);
    Option.value cwd ~default:"."; program;
    Option.value arg0 ~default:program ]
  @ args

type spawn_fallback =
  | Fallback_not_registered
  | Fallback_resource_preparation
  | Fallback_native_spawn
  | Fallback_empty_report

(* Report protocol: parent writes u32 LE env length + env bytes,
   reads up to 6 report bytes. Empty report = target never ran
   (bootstrap/loader failure): kill+reap helper, fall back.
   Length 1 with prefix = exec acknowledged. Length 5 = prefix +
   i32 LE errno, preferred over env-transfer errors. Anything
   else: surface send/receive errors first, then
   "invalid spawn helper report". *)
type report_decision =
  | Report_fallback_empty
  | Report_exec_acknowledged
  | Report_errno of int
  | Report_invalid

let report_decision report =
  let n = String.length report in
  if n = 0 then Report_fallback_empty
  else if (n <> 1 && n <> 5) || Char.code report.[0] <> report_prefix then
    Report_invalid
  else if n = 5 then
    let byte i = Char.code report.[i] in
    Report_errno
      (byte 1 lor (byte 2 lsl 8) lor (byte 3 lsl 16) lor (byte 4 lsl 24))
  else Report_exec_acknowledged

let invalid_report_message = "invalid spawn helper report"
let report_read_limit = 6

(* StartingChild drop (cancellation): SIGKILL to -pid then pid,
   covering both sides of setsid and the post-exec pre-ack
   window; the shared child still owns reaping. *)
let starting_child_kill_order pid = [ -pid; pid ]

(* ---- 2. utils/pty spawn_helper_main.rs ---- *)

(* dispatch argument validation, exact order: control fd parses
   as i32, > 2, fcntl F_GETFD succeeds, else exit 127 silently;
   parent pid parses > 0; setup is pipe|pty; preserved fds are
   comma-split, empties skipped, each parses as i32; then cwd,
   program, arg0, remaining args. Any later failure: EINVAL
   (or the failing syscall's errno) reported as prefix+errno,
   exit 127, no diagnostics (args/env may hold secrets). *)
let dispatch_exit_code = 127

let parse_control_fd text ~fcntl_ok =
  match int_of_string_opt text with
  | Some fd when fd > 2 && fcntl_ok -> Some fd
  | _ -> None

let parse_parent_pid text =
  match int_of_string_opt text with Some pid when pid > 0 -> Some pid | _ -> None

let parse_preserved_fds text =
  let parts =
    String.split_on_char ',' text |> List.filter (fun s -> s <> "")
  in
  let rec go acc = function
    | [] -> Some (List.rev acc)
    | p :: rest -> (
        match int_of_string_opt p with
        | Some fd -> go (fd :: acc) rest
        | None -> None)
  in
  go [] parts

(* Setup order inside the fresh image: build command (cwd, arg0,
   args, env_clear); set FD_CLOEXEC on control fd (report socket
   stays open until target exec); Pipe -> detach_from_tty then
   set_parent_death_signal(parent_pid); Pty ->
   configure_child_terminal; close_inherited_fds_except(preserved);
   read u32 LE env size (over MAX_ENV_BYTES -> E2BIG), read env,
   split on NUL skipping empties, each entry needs '=' (first
   one splits; missing -> EINVAL); write REPORT_PREFIX; exec.
   Exec failure errno is reported without a second prefix. *)
type dispatch_step =
  | Ds_build_command_env_clear
  | Ds_control_cloexec
  | Ds_detach_from_tty
  | Ds_parent_death_signal
  | Ds_configure_child_terminal
  | Ds_close_inherited_fds
  | Ds_read_env_size
  | Ds_read_env
  | Ds_apply_env
  | Ds_write_report_prefix
  | Ds_exec_target

let dispatch_steps setup =
  [ Ds_build_command_env_clear; Ds_control_cloexec ]
  @ (match setup with
     | Setup_pipe -> [ Ds_detach_from_tty; Ds_parent_death_signal ]
     | Setup_pty -> [ Ds_configure_child_terminal ])
  @ [ Ds_close_inherited_fds; Ds_read_env_size; Ds_read_env; Ds_apply_env;
      Ds_write_report_prefix; Ds_exec_target ]

let decode_environment bytes =
  let entries =
    String.split_on_char '\x00' bytes |> List.filter (fun s -> s <> "")
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | entry :: rest -> (
        match String.index_opt entry '=' with
        | None -> Error `Einval
        | Some i ->
            go
              ( ( String.sub entry 0 i,
                  String.sub entry (i + 1) (String.length entry - i - 1) )
              :: acc )
              rest)
  in
  go [] entries

(* Failure report bytes: prefix (only if not already reported) +
   errno i32 LE; errno defaults to EIO when the error carries no
   raw OS error. *)
let failure_report ~already_reported ~errno =
  let prefix = if already_reported then "" else String.make 1 (Char.chr report_prefix) in
  prefix
  ^ String.init 4 (fun i -> Char.chr ((errno lsr (8 * i)) land 0xff))

(* ---- 3. utils/pty linux_fds.rs ---- *)

(* close_inherited_fds_except: mark CLOEXEC, never close (std
   spawn-error pipe must survive until exec). Walk gaps in the
   unsorted keep-list from fd 3: close_range(first, next_kept-1,
   CLOSE_RANGE_CLOEXEC) per gap, u32::MAX tail; first failure
   breaks to the /proc/self/fd fallback. Kept fds' flags are
   never touched. Best-effort: failures never block launch. *)
let close_range_gaps preserved =
  let kept =
    preserved |> List.filter (fun fd -> fd >= 3) |> List.sort_uniq compare
  in
  let rec go first = function
    | [] -> [ (first, max_int) ]
    | fd :: rest ->
        let last = fd - 1 in
        (if first <= last then [ (first, last) ] else []) @ go (fd + 1) rest
  in
  go 3 kept

let close_range_flags = "CLOSE_RANGE_CLOEXEC"
let proc_self_fd = "/proc/self/fd"
let getdents_buffer_bytes = 4096

(* Fallback: open /proc/self/fd after fork (O_RDONLY|O_DIRECTORY|
   O_CLOEXEC), getdents64 into a 4096 stack buffer, EINTR retries,
   0 ends, other errors return silently. Record layout: two u64,
   u16 length at offset 16, type byte 18, NUL name at 19; length
   < 20 or past buffer end aborts the whole scan. Names parsing
   as RawFd get mark_cloexec; one failure never stops the rest. *)
type getdents_record = { gd_length : int; gd_name : string }

let parse_getdents buffer =
  let n = String.length buffer in
  let rec go offset acc =
    if offset >= n then Ok (List.rev acc)
    else if n - offset < 20 then Error `Short_record
    else
      let length =
        Char.code buffer.[offset + 16]
        lor (Char.code buffer.[offset + 17] lsl 8)
      in
      if length < 20 || length > n - offset then Error `Bad_length
      else
        let name_field =
          String.sub buffer (offset + 19) (length - 19)
        in
        let name =
          match String.index_opt name_field '\x00' with
          | Some i -> String.sub name_field 0 i
          | None -> name_field
        in
        go (offset + length) ({ gd_length = length; gd_name = name } :: acc)
  in
  go 0 []

(* mark_cloexec: skip stdio (<= STDERR_FILENO) and preserved;
   F_GETFD failure skips; add FD_CLOEXEC only when absent. *)
let mark_cloexec_decision ~fd ~preserved ~flags =
  if fd <= 2 || List.mem fd preserved then `Skip
  else
    match flags with
    | None -> `Skip
    | Some flags -> if flags land 1 <> 0 then `Already_cloexec else `Set_cloexec

(* ---- 4. utils/pty linux_process_group.rs ---- *)

(* try_terminate_process_group_via_pidfd (Linux 6.9+): missing
   leader id -> error "missing process group leader". Probe =
   pidfd_open(pid,0), signal 0, SIGTERM, all with
   PIDFD_SIGNAL_PROCESS_GROUP; any probe failure -> Ok(false),
   the only outcome permitting numeric-pgid fallback, leader
   still unreaped. Wait grace polling try_wait + signal 0;
   only ESRCH confirms no survivors. Timeout -> SIGKILL, wait
   1s more; ESRCH on SIGKILL is success, other errors propagate.
   Blocks during grace. *)
let missing_leader_message = "missing process group leader"
let pidfd_kill_wait_seconds = 1

type pidfd_outcome =
  | Pidfd_fallback_numeric
  | Pidfd_terminated
  | Pidfd_error of string

let pidfd_outcome ~has_leader ~probe_ok ~exited_in_grace ~kill_errno =
  if not has_leader then Pidfd_error missing_leader_message
  else if not probe_ok then Pidfd_fallback_numeric
  else if exited_in_grace then Pidfd_terminated
  else
    match kill_errno with
    | None -> Pidfd_terminated
    | Some errno when errno = "ESRCH" -> Pidfd_terminated
    | Some errno -> Pidfd_error errno

let pidfd_signal_order = [ 0; 15 (* SIGTERM *) ]
let pidfd_flags = "PIDFD_SIGNAL_PROCESS_GROUP"

(* ---- 5. utils/pty unix_io.rs ---- *)

type stdin_close_behavior = Send_eof | No_eof

let pty_read_buffer_bytes = 8192
let pty_io_runtime_message = "PTY I/O requires a Tokio runtime with I/O enabled"

(* PtyIo::new: dup master fd, F_GETFL then F_SETFL|O_NONBLOCK
   (dup shares the flag, so reads and writes both use readiness);
   AsyncFd construction panic (no I/O driver) maps to the message
   above. Reader: 8192-byte reads, Interrupted retries, 0 or any
   other error (EIO when slave closes) ends, send failure to a
   closed output channel ignored. Writer: write_all per chunk,
   error ends task; on channel close SendEof writes '\n' + the
   terminal's current VEOF (tcgetattr; skipped when VEOF = 0 or
   tcgetattr fails), NoEof writes nothing. write_all: 0 ->
   WriteZero, Interrupted retries. *)
let pty_eof_bytes ~tcgetattr_ok ~veof =
  if tcgetattr_ok && veof <> 0 then Some [ '\n'; Char.chr veof ] else None

type pty_read_outcome = Pty_read_data of int | Pty_read_retry | Pty_read_end

let pty_read_outcome = function
  | Ok 0 -> Pty_read_end
  | Ok n -> Pty_read_data n
  | Error `Interrupted -> Pty_read_retry
  | Error _ -> Pty_read_end

(* ---- 6. utils/pty win/procthreadattr.rs ----
   Copied upstream from wezterm (MIT, (c) 2018-Present Wez
   Furlong); attribution and license stay with the file. *)

let proc_thread_attribute_job_list = 0x0002000D
let proc_thread_attribute_pseudoconsole = 0x00020016

(* with_capacity: size probe with null list, allocate exactly
   bytes_required, initialize; failure wording below. set_pty
   updates PSEUDOCONSOLE with the HPCON value/size. set_job
   stores job_list=[job] first (kept alive for the attribute
   list) and updates JOB_LIST over the slice; atomic attachment
   is required - failure fails the spawn rather than running
   uncontained. update flags 0, no previous-value out-params.
   Drop deletes the attribute list. *)
let init_attr_list_failure = "InitializeProcThreadAttributeList failed: "
let update_attr_failure = "UpdateProcThreadAttribute failed: "

type attr_update = { au_attribute : int; au_size_kind : string }

let set_pty_update = { au_attribute = proc_thread_attribute_pseudoconsole; au_size_kind = "size_of::<HPCON>()" }
let set_job_update = { au_attribute = proc_thread_attribute_job_list; au_size_kind = "size_of_val(job_list slice)" }

(* ---- 7. uds windows_peer.rs + windows_socket_validation.rs ---- *)

(* ensure_non_elevated_peer: WSAIoctl SIO_AF_UNIX_GETPEERPID;
   ioctl error -> WSAGetLastError; pid 0 (older Windows may
   report 0 bytes with a valid pid, but a zero pid is refused)
   -> PermissionDenied "socket peer PID unavailable". OpenProcess
   PROCESS_QUERY_LIMITED_INFORMATION, no inherit; tokens for peer
   and self with TOKEN_QUERY; tokens_have_same_user; then for
   [current; peer] in that order, TokenElevation must be 0 and
   same_user true, else PermissionDenied with the wording below.
   Kernel-reported PID, never a PID file, identifies the token. *)
let peer_pid_unavailable_message = "socket peer PID unavailable"

let peer_elevation_message =
  "implicit daemon connection requires non-elevated current-user tokens"

type peer_decision = Peer_ok | Peer_denied of string | Peer_os_error

let peer_decision ~ioctl_ok ~pid ~same_user ~current_elevated ~peer_elevated =
  if not ioctl_ok then Peer_os_error
  else if pid = 0 then Peer_denied peer_pid_unavailable_message
  else if (not same_user) || current_elevated || peer_elevated then
    Peer_denied peer_elevation_message
  else Peer_ok

(* validate_private_socket_path: absolutize, parent + file name
   required (InvalidInput otherwise), open_private_directory
   pins the validated directory (ancestor junctions resolved,
   socket dir itself must not be a reparse point, never repaired
   or created); return joined path + guard handle to retain
   through connection setup. *)
type socket_path_decision =
  | Socket_path_invalid_input
  | Socket_path_validated of string (* joined path *)

let socket_path_decision ~absolute ~directory_validated =
  match String.rindex_opt absolute '/' with
  | None -> Socket_path_invalid_input
  | Some 0 -> Socket_path_invalid_input
  | Some i ->
      let dir = String.sub absolute 0 i in
      let name =
        String.sub absolute (i + 1) (String.length absolute - i - 1)
      in
      if name = "" then Socket_path_invalid_input
      else
        Socket_path_validated
          (Option.value directory_validated ~default:dir ^ "/" ^ name)

(* ---- 8. BUILD.bazel registry (all sandbox crates) ----
   codex_rust_crate from //:defs.bzl unless noted. Fields copied
   1:1; comments that carry contract are summarised in notes. *)

type bazel_target = {
  bt_file : string;
  bt_rule : string;
  bt_name : string;
  bt_crate_name : string option;
  bt_compile_data : string list;
  bt_test_tags : string list;
  bt_notes : string list;
}

let bazel_targets =
  [ { bt_file = "sandboxing/BUILD.bazel"; bt_rule = "codex_rust_crate";
      bt_name = "sandboxing"; bt_crate_name = Some "codex_sandboxing";
      bt_compile_data =
        [ "src/seatbelt_read_only_platform_defaults.sbpl";
          "src/seatbelt_base_policy.sbpl"; "src/seatbelt_network_policy.sbpl";
          "src/seatbelt_preferences_policy.sbpl" ];
      bt_test_tags = [ "no-sandbox" ]; bt_notes = [] };
    { bt_file = "linux-sandbox/BUILD.bazel"; bt_rule = "codex_rust_crate";
      bt_name = "linux-sandbox"; bt_crate_name = Some "codex_linux_sandbox";
      bt_compile_data = [ "tests/suite/credential_file_probe.py" ];
      bt_test_tags = [];
      bt_notes =
        [ "extra_binaries=[//codex-rs/bwrap:bwrap]";
          "integration_compile_data_extra=[credential_file_probe.py]";
          "rustc_env_files: linux -> //codex-rs/bwrap:bwrap-sha256-env, \
           default []";
          "test_data_extra=[:managed-tcp-test-data]";
          "config_setting linux-x86_64 = cpu:x86_64 + os:linux";
          "filegroup managed-tcp-test-data testonly, srcs select \
           linux-x86_64 -> @managed_tcp_test_bubblewrap_noble_amd64//:\
           usr/bin/bwrap, default []" ] };
    { bt_file = "execpolicy/BUILD.bazel"; bt_rule = "codex_rust_crate";
      bt_name = "execpolicy"; bt_crate_name = Some "codex_execpolicy";
      bt_compile_data = []; bt_test_tags = []; bt_notes = [] };
    { bt_file = "windows-sandbox-rs/BUILD.bazel";
      bt_rule = "codex_rust_crate"; bt_name = "windows-sandbox-rs";
      bt_crate_name = Some "codex_windows_sandbox"; bt_compile_data = [];
      bt_test_tags = [];
      bt_notes =
        [ "load release_binary from //bazel/rules:runtime_package.bzl";
          "WINDOWS_SETUP_MANIFEST_RUSTC_FLAGS select: gnullvm -> -C \
           link-arg=$(location :codex-windows-sandbox-setup-manifest-\
           resource); msvc -> -C link-arg=/MANIFEST:EMBED + -C \
           link-arg=/MANIFESTINPUT:$(location \
           :codex-windows-sandbox-setup.manifest); default []";
          "genrule codex-windows-sandbox-setup-manifest-resource: printf \
           '1 24 \"%s\"' rc (RT_MANIFEST numeric type, -no-preprocess), \
           llvm-rc; one-line cmd for CRLF checkouts on Linux RBE";
          "binary_compile_data_extra codex-windows-sandbox-setup select \
           gnullvm resource / msvc manifest / default []";
          "binary_rustc_flags_extra codex-windows-sandbox-setup = \
           WINDOWS_SETUP_MANIFEST_RUSTC_FLAGS";
          "binary_test_target_compatible_with=[@platforms//os:windows]";
          "build_script_enabled=False (rules_rust drops \
           rustc-link-arg-bin; target-local equivalents instead)";
          "test_data_extra=[:codex-command-runner, \
           :codex-windows-sandbox-setup]";
          "release_binary command-runner-release + sandbox-setup-release, \
           windows only" ] };
    { bt_file = "windows-sandbox-rs/tests/support/BUILD.bazel";
      bt_rule = "codex_rust_crate"; bt_name = "support";
      bt_crate_name = Some "codex_windows_sandbox_test_support";
      bt_compile_data = []; bt_test_tags = [ "manual" ];
      bt_notes = [ "support library has no tests of its own" ] };
    { bt_file = "windows-sandbox-service/BUILD.bazel";
      bt_rule = "codex_rust_crate"; bt_name = "windows-sandbox-service";
      bt_crate_name = Some "codex_windows_sandbox_service";
      bt_compile_data = [ "src/registered_runtime/removal.ps1" ];
      bt_test_tags = [];
      bt_notes =
        [ "binary_test_target_compatible_with=[@platforms//os:windows]";
          "release_binary (unnamed) binary=:codex-windows-sandbox-service, \
           windows only" ] };
    { bt_file = "mxc-sandbox/BUILD.bazel"; bt_rule = "codex_rust_crate";
      bt_name = "mxc-sandbox"; bt_crate_name = Some "codex_mxc_sandbox";
      bt_compile_data = []; bt_test_tags = []; bt_notes = [] };
    { bt_file = "shell-command/BUILD.bazel"; bt_rule = "codex_rust_crate";
      bt_name = "shell-command"; bt_crate_name = Some "codex_shell_command";
      bt_compile_data =
        [ "src/command_safety/fixtures/powershell_lowering.json";
          "src/command_safety/powershell_parser.ps1" ];
      bt_test_tags = []; bt_notes = [] };
    { bt_file = "arg0/BUILD.bazel"; bt_rule = "codex_rust_crate";
      bt_name = "arg0"; bt_crate_name = Some "codex_arg0";
      bt_compile_data = []; bt_test_tags = []; bt_notes = [] };
    { bt_file = "bwrap/BUILD.bazel"; bt_rule = "codex_rust_crate";
      bt_name = "bwrap"; bt_crate_name = Some "codex_bwrap";
      bt_compile_data = []; bt_test_tags = [];
      bt_notes =
        [ "build_script_enabled=False (Bazel wires vendored bubblewrap + \
           libcap via :bwrap-ffi, sets bwrap_available explicitly)";
          "deps_extra select linux -> [:bwrap-ffi], default []";
          "rustc_flags_extra select linux -> [--cfg=bwrap_available, \
           -Cstrip=symbols], default []";
          "release_binary binary=:bwrap, linux only";
          "genrule bwrap-sha256-env: sha256sum of :bwrap -> \
           CODEX_BWRAP_SHA256=%s in bwrap.sha256.env, coreutils \
           toolchain, visibility //codex-rs/linux-sandbox:__pkg__";
          "config_setting optimized = compilation_mode opt";
          "cc_library bwrap-ffi: srcs //codex-rs/vendor:\
           bubblewrap_c_sources, hdrs config.h + vendor headers, copts \
           -D_GNU_SOURCE -Dmain=bwrap_main + optimized [-O3,-g,-UNDEBUG], \
           includes [.], linux only, visibility private, deps [@libcap]" ] } ]

let bazel_target_count = List.length bazel_targets

(* ---- 9. Differential scan extension, entries 160-199 ----
   Registration only; extends round-17 (1-79), round-18 (80-119)
   and round-19 (120-159) registries. Each entry pins a concrete
   command, input and expected surface for the post-hard-rule
   loop; methods/deviation rules as in COVERAGE.md round 17. *)

type scan_entry = {
  se_id : int;
  se_surface : string;
  se_upstream : string;
  se_module : string;
  se_method : string;
  se_command : string;
  se_input : string;
  se_expected : string;
}

let se id surface upstream module_ method_ command input expected =
  { se_id = id; se_surface = surface; se_upstream = upstream;
    se_module = module_; se_method = method_; se_command = command;
    se_input = input; se_expected = expected }

let differential_surfaces_round20 =
  [ se 160 "guardian root message role labeling"
      "guardian-context/src/authorization.rs" "codex_guardian_context_preparation"
      "golden-bytes" "render_root_message(User \"a\\n\\nb\")"
      "user text with blank line" "\"user: a\\n\\nuser: b\\n\"";
    se 161 "guardian host notice fixed texts"
      "guardian-context/src/authorization.rs" "codex_guardian_context_preparation"
      "golden-bytes" "render each Incomplete*/Scope variant" "9 variants"
      "byte-exact notice strings, scope outermost";
    se 162 "planned action sync/async/network framing"
      "guardian-context/src/action.rs" "codex_guardian_context_preparation"
      "golden-bytes" "render_planned_action per kind x presentation"
      "command/network-trigger/network-bare/terminal + retry reason"
      "protected framing order, reason required, END marker";
    se 163 "mcp action admission ladder + preview search"
      "guardian-context/src/action.rs" "codex_guardian_context_preparation"
      "golden-bytes" "for_mcp with shrinking max_entry_tokens"
      "oversized arguments, missing arguments field"
      "pretty->compact->preview retained bytes monotonic, else \
       EvidenceLimitExceeded planned_action";
    se 164 "trusted skills path budget skip-continue"
      "guardian-context/src/trusted_skills.rs" "codex_guardian_context_preparation"
      "golden-bytes" "render_paths with one oversized middle path"
      "paths around 768-token byte budget"
      "oversized skipped, later short path admitted, count exact";
    se 165 "trusted tool attestation JSON + truncation"
      "guardian-context/src/trusted_tool.rs" "codex_guardian_context_preparation"
      "golden-bytes" "attestation both sources, connector null/set"
      "user-config path vs plugin orchestrator"
      "prefix+scope+compact JSON, body capped 512 tokens";
    se 166 "verified answers completeness + order labels"
      "guardian-context/src/verified_answers.rs"
      "codex_guardian_context_preparation" "golden-bytes"
      "render_verified_answers with one >3600-byte answer"
      "complete and incomplete contexts"
      "incomplete notice first, complete=false, labels outside budget";
    se 167 "retained instructions legacy vs modern labels"
      "guardian-context/src/retained_instructions.rs"
      "codex_guardian_context_preparation" "golden-bytes"
      "scoped_order_labels legacy duplicate orders, board scope"
      "inherited/local/assistant mix"
      "legacy enumeration indices, inherited prefix, board keeps local \
       assistant only";
    se 168 "retained omission prune + availability notice"
      "guardian-context/src/retained_instructions.rs"
      "codex_guardian_context_preparation" "state-compare"
      "prune_omission_notices across omission-state transitions"
      "previous vs current notice pairs, empty section"
      "drop only all-notice/framing, AVAILABILITY_CHANGED at index 1";
    se 169 "delivered instruction removal fixed vs elastic"
      "guardian-context/src/retained_instructions.rs"
      "codex_guardian_context_preparation" "state-compare"
      "remove_delivered_instructions same id/revision, capped copy"
      "complete delivered source, incomplete candidate"
      "elastic removes, fixed keeps; truncation credit refunded";
    se 170 "native call framing + evidence output"
      "guardian-context/src/native_tool_call.rs"
      "codex_guardian_context_preparation" "golden-bytes"
      "frame_native_agent_action send_message vs other"
      "planned_action FunctionCall section"
      "header text, inserted END section, evidence output fields";
    se 171 "encrypted subagent reply conversion"
      "guardian-context/src/subagent_reply.rs" "codex_guardian_context_preparation"
      "golden-bytes" "subagent_reply_output child/non-child authors"
      "amsg_ id, text+encrypted parts"
      "fco_ id, guardian/subagent_reply, first-part prefix, boundaries kept";
    se 172 "allocation section id table"
      "guardian-context/src/allocation.rs" "codex_guardian_context_preparation"
      "golden-bytes" "allocation_section every id x retention"
      "transcript priorities + unknown id"
      "exact ElasticSection mapping, UnsupportedDelivery on unknown";
    se 173 "elastic quota growth + packing-gap refill"
      "guardian-context/src/allocation.rs" "codex_guardian_context_preparation"
      "state-compare" "enforce_budget two sections, tight allowance"
      "minimums above/below remaining, pinned transcript proof"
      "headroom scaling, least-used refill, minimums_fit gate";
    se 174 "reserved elastic item ids"
      "guardian-context/src/allocation.rs" "codex_guardian_context_preparation"
      "state-compare" "reserve+assign mixed delivery sections"
      "user/developer/message sequence, id-less items"
      "msg flush order, final msg, response_item_ids on exhaustion";
    se 175 "root handoff window selection"
      "guardian-context/src/preparation/root.rs"
      "codex_guardian_context_preparation" "golden-bytes"
      "select_root_handoff_indices two boundaries"
      "ordered user/assistant/user-input mix"
      "newest 3 per boundary + latest 3 + all user/unordered";
    se 176 "root candidate preparation fixed vs elastic"
      "guardian-context/src/preparation/root.rs"
      "codex_guardian_context_preparation" "golden-bytes"
      "prepare_root_candidates + select_root_context"
      "oversized user/answer, legacy duplicates, >16 messages"
      "900-token truncations, notice insertion order, legacy block first";
    se 177 "node repl suffix selection + markers"
      "guardian-context/src/preparation/repl.rs"
      "codex_guardian_context_preparation" "golden-bytes"
      "render_inputs text and multimodal, duplicate image URLs"
      "responses over 32000 bytes, empty response"
      "newest suffix, omission marker variants, image dedup";
    se 178 "transcript image collect eviction"
      "guardian-context/src/images.rs" "codex_guardian_context_preparation"
      "golden-bytes" "collect 6 images incl. one >8MiB, tool outputs off/on"
      "message/tool/repl sources" "oldest evicted, omitted_bytes exact, cap 4";
    se 179 "audio transcript collection gates"
      "guardian-context/src/audio_transcripts.rs"
      "codex_guardian_context_preparation" "golden-bytes"
      "collect_audio_transcript all four variants"
      "missing tool text, whitespace text, tool outputs disabled"
      "kind labels with quoted ids, omission sentence, silence dropped";
    se 180 "async entry caps trusted tool/skills/reviews"
      "guardian-context/src/preparation/async_entries.rs"
      "codex_guardian_context_preparation" "state-compare"
      "apply with caps below attestation/path/review sizes"
      "one oversized entry each" "omission records component/bytes, empty \
       skills section dropped";
    se 181 "elastic entry caps + verified answer replacement"
      "guardian-context/src/preparation/elastic.rs"
      "codex_guardian_context_preparation" "state-compare"
      "prepare_elastic_entries sender/permissions/oversized answer"
      "protected, image, verified-answer items"
      "sender framing added, answer replaced by notice, source incomplete";
    se 182 "spawn helper init dispatch + registration"
      "utils/pty/src/spawn_helper.rs" "codex_pty_spawn_helper"
      "state-compare" "init_spawn_helper arg vectors, empty argv + cmdline"
      "--codex-run-as-process-setup as arg1, missing trailing NUL"
      "dispatch vs register vs noop, HELPER_READY gate";
    se 183 "spawn helper env encoding + argv order"
      "utils/pty/src/spawn_helper.rs" "codex_pty_spawn_helper"
      "policy-bytes" "spawn pipe/pty target with inherited fds"
      "env removals, embedded NUL, >8MiB env"
      "key=value NUL stream, argv order, E2BIG before resources";
    se 184 "spawn helper report protocol"
      "utils/pty/src/spawn_helper.rs" "codex_pty_spawn_helper"
      "state-compare" "helper exits empty/1-byte/5-byte/garbage report"
      "loader failure, setup errno, exec ack"
      "empty falls back after kill+reap, errno preferred, invalid wording";
    se 185 "spawn helper main validation + exit 127"
      "utils/pty/src/spawn_helper_main.rs" "codex_pty_spawn_helper"
      "state-compare" "dispatch with bad fd/pid/setup/fd-list/env entry"
      "fd<=2, pid 0, unknown setup, env without ="
      "silent 127, prefix+errno report, no diagnostics";
    se 186 "spawn helper setup order pipe vs pty"
      "utils/pty/src/spawn_helper_main.rs" "codex_pty_spawn_helper"
      "state-compare" "dispatch pipe and pty targets"
      "control fd cloexec, preserved fds"
      "detach+pdeath vs terminal configure, env applied before prefix";
    se 187 "linux fd close_range gap walk"
      "utils/pty/src/linux_fds.rs" "codex_pty_spawn_helper"
      "seccomp-behavior" "close_inherited_fds_except unsorted keep-list"
      "preserved [9,4,4], stdio only"
      "gap ranges exact, kept flags untouched, CLOEXEC not close";
    se 188 "linux fd proc fallback getdents parse"
      "utils/pty/src/linux_fds.rs" "codex_pty_spawn_helper"
      "state-compare" "close_range rejected by seccomp, /proc/self/fd scan"
      "EINTR, short record, non-numeric names"
      "mark_cloexec per fd, abort on bad length, launch proceeds";
    se 189 "pidfd process-group termination"
      "utils/pty/src/linux_process_group.rs" "codex_pty_spawn_helper"
      "state-compare" "try_terminate_process_group_via_pidfd grace expiry"
      "old kernel probe failure, ESRCH races, missing leader"
      "Ok(false) only fallback, SIGTERM->grace->SIGKILL->1s";
    se 190 "pty unix io reader/writer + VEOF close"
      "utils/pty/src/unix_io.rs" "codex_pty_spawn_helper"
      "state-compare" "PtyIo spawn, close stdin both behaviors"
      "slave close EIO, VEOF 0 and ^D, no IO driver"
      "reader ends, newline+VEOF written, runtime wording";
    se 191 "conpty attribute list job/pseudoconsole"
      "utils/pty/src/win/procthreadattr.rs" "codex_pty_spawn_helper"
      "platform-state" "with_capacity + set_pty + set_job on Windows"
      "job nesting forbidden by parent job"
      "attribute values 0x2000D/0x20016, spawn fails uncontained never runs";
    se 192 "windows daemon peer authentication"
      "uds/src/windows_peer.rs" "codex_pty_spawn_helper"
      "platform-state" "ensure_non_elevated_peer elevated/other-user peer"
      "pid 0, ioctl failure" "PermissionDenied wordings, same-user+elevation \
       both required";
    se 193 "windows private socket path validation"
      "uds/src/windows_socket_validation.rs" "codex_pty_spawn_helper"
      "platform-state" "validate_private_socket_path reparse-point dir"
      "relative path, missing parent/name"
      "InvalidInput, guard handle retained, ACL never repaired";
    se 194 "bazel sandboxing/linux compile data"
      "sandboxing/BUILD.bazel + linux-sandbox/BUILD.bazel"
      "codex_pty_spawn_helper" "policy-bytes"
      "bazel build sandboxing linux-sandbox targets"
      "sbpl compile_data, bwrap sha256 env select"
      "no-sandbox test tag, managed-tcp test data linux-x86_64 only";
    se 195 "bazel windows manifest link contract"
      "windows-sandbox-rs/BUILD.bazel" "codex_pty_spawn_helper"
      "policy-bytes" "bazel build setup helper gnullvm and msvc"
      "manifest resource genrule" "asInvoker only on setup helper, \
       build.rs disabled, release binaries windows-only";
    se 196 "bazel bwrap ffi + sha256 env"
      "bwrap/BUILD.bazel" "codex_pty_spawn_helper" "policy-bytes"
      "bazel build bwrap optimized and default"
      "vendored sources, libcap" "-Dmain=bwrap_main, strip symbols, \
       CODEX_BWRAP_SHA256 visibility linux-sandbox only";
    se 197 "bazel remaining crate targets"
      "execpolicy/mxc-sandbox/shell-command/arg0/windows-sandbox-service \
       BUILD.bazel" "codex_pty_spawn_helper" "policy-bytes"
      "bazel query crate names + compile_data"
      "powershell assets, removal.ps1, support manual tag"
      "crate_name table exact, windows-only binary tests";
    se 198 "guardian tail constants registry"
      "guardian-context/src (round-20 files)" "codex_guardian_context_preparation"
      "golden-bytes" "round20_guardian_tail_hold"
      "768/512/900/16/3/4/8MiB/32000 caps" "all caps byte-exact";
    se 199 "scan registry 160-199 uniqueness"
      "occx/lib/sandbox/codex_pty_spawn_helper.ml"
      "codex_pty_spawn_helper" "golden-bytes"
      "differential_round20_ids_unique" "40 entries"
      "ids 160..199 contiguous, command/input/expected nonempty" ]

let differential_round20_count = List.length differential_surfaces_round20

let differential_round20_ids_unique =
  let ids = List.map (fun e -> e.se_id) differential_surfaces_round20 in
  List.sort compare ids = List.init 40 (fun i -> 160 + i)

let differential_round20_nonempty =
  List.for_all
    (fun e ->
      e.se_surface <> "" && e.se_command <> "" && e.se_input <> ""
      && e.se_expected <> "")
    differential_surfaces_round20

(* ---- 10. Round-20 hold (pure, compile-checked) ---- *)

let round20_spawn_tail_hold =
  helper_arg = "--codex-run-as-process-setup"
  && max_env_bytes = 8 * 1024 * 1024
  && report_decision "" = Report_fallback_empty
  && report_decision "\x00" = Report_exec_acknowledged
  && report_decision "\x00\x02\x00\x00\x00" = Report_errno 2
  && report_decision "\x01" = Report_invalid
  && close_range_gaps [ 9; 4 ] = [ (3, 3); (5, 8); (10, max_int) ]
  && proc_thread_attribute_job_list = 0x0002000D
  && proc_thread_attribute_pseudoconsole = 0x00020016
  && bazel_target_count = 10
  && differential_round20_count = 40
  && differential_round20_ids_unique
  && differential_round20_nonempty
