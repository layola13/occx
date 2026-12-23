(* Live execution wiring semantics, round 8 (sandbox side):
   the platform spawn full pipeline -- helper-stage dispatch order
   at process start (the table bin/main must follow; bin/main
   itself is integrator-owned), SandboxManager::transform step
   order, WrappedSandboxCommand spawn/into_* decisions,
   spawn_process dispatch, and the seatbelt (OCCX-057) /
   Windows restricted-token + wrapper + unified-exec (OCCX-058) /
   MXC (OCCX-058) live spawn arms as decision semantics.
   Nothing here forks, execs, spawns, or touches a platform API:
   12h hard rule to 2026-12-24 07:36 CST, transcription only,
   no network/login/dialogue testing, no debugging, P2 arms are
   never executed on this Linux host.

   Upstream (openai/codex 52baeae):
   - codex-rs/arg0/src/lib.rs (arg0_dispatch,
     arg0_dispatch_or_else, run_main_with_arg0_guard,
     linux_sandbox_exe_path, load_dotenv/set_filtered,
     prepare_path_env_var_with_aliases)
   - codex-rs/sandboxing/src/manager.rs (get_platform_sandbox,
     select_initial, should_sandbox, transform,
     prepare_native_sandbox, wrap_windows_file_system_helper,
     windows_proxy_restricting_sid, wrapper setup-env allowlist,
     SandboxTransformError Display/source)
   - codex-rs/sandboxing/src/launch.rs (WrappedSandboxCommand::
     native/spawn/into_command_request/into_direct_command,
     shell_snapshot_index gate)
   - codex-rs/sandboxing/src/spawn.rs (spawn_process)
   - codex-rs/sandboxing/src/seatbelt.rs (Seatbelt::prepare,
     MacosSeatbeltProfile by SandboxOperation)
   - codex-rs/sandboxing/src/windows.rs (WindowsToken::prepare
     three branches)
   - codex-rs/sandboxing/src/windows_mxc.rs (Mxc::prepare,
     first_report metrics, record_availability_once)
   - codex-rs/mxc-sandbox/src/lib.rs (create_command_args,
     validate_managed_network, is_available, run_main,
     spawn_exit_code)
   - codex-rs/windows-sandbox-rs/src/wrapper.rs
     (create_windows_sandbox_command_args_for_permission_profile
     argv order, run_windows_sandbox_wrapper_main/args/request,
     parse_windows_sandbox_wrapper_args error order)
   - codex-rs/windows-sandbox-rs/src/unified_exec/mod.rs
     (spawn_windows_sandbox_session_for_level/with_desktop
     elevated-vs-legacy refusal order)
   - codex-rs/windows-sandbox-rs/src/launch_environment.rs
     (needs_environment threshold, ARG)

   Reuse (iron rule): host_platform / spawn_plan / windows
   session request shape from Codex_platform_spawn, sandbox_type
   from Codex_sandbox_manager, P2 registration rows from
   Codex_helper_stage_order, seatbelt/windows policy shapes from
   Codex_seatbelt_windows, linux helper dispatch from
   Codex_linux_sandbox.dispatch_arg0. ococ check: ~/workspace/
   ococ/lib has pty.ml / tool_bash.ml / spawn_stubs.c, but they
   carry opencode session/tool semantics (CONTRACT section 6:
   drop or rewrite); ococ has no arg0 helper dispatch, no
   seatbelt/windows/MXC spawn, and no codex transform pipeline,
   so this module is new transcription over the occx modules
   above rather than an ococ carry-over. *)

module P = Codex_platform_spawn
module M = Codex_sandbox_manager
module H = Codex_helper_stage_order

type host_platform = P.host_platform =
  | Host_linux
  | Host_macos
  | Host_windows

(* ================================================================= *)
(* 1. Helper-stage dispatch order at process start (arg0/src/lib.rs) *)
(*    This is the semantic table for bin/main wiring. bin/main is    *)
(*    integrator-owned; the sandbox side only fixes the order, the  *)
(*    arm spellings, the cfg gates, and which arms never return.    *)
(* ================================================================= *)

(* Arm spellings, verbatim from their defining crates. *)
let terminal_resume_token_env = "OSC7577_TOKEN"
let legacy_resume_token_env = "PROGRAM_RESUME_TOKEN"
let apply_patch_arg0 = "apply_patch"
let misspelled_apply_patch_arg0 = "applypatch"
let codex_linux_sandbox_arg0 = "codex-linux-sandbox"
let codex_windows_mxc_arg1 = "--__codex-windows-mxc"
let codex_arg0_exec_helper_arg1 = "--codex-run-as-arg0-exec-helper"
let codex_fs_helper_arg1 = "--codex-run-as-fs-helper"
let codex_windows_sandbox_arg1 = "--run-as-windows-sandbox"
let codex_core_apply_patch_arg1 = "--codex-run-as-apply-patch"
let arg0_lock_filename = ".lock"
let dotenv_illegal_env_var_prefix = "CODEX_"
let main_thread_name = "codex-main"

type helper_arm =
  | Arm_inner_exe_fd (* /proc/self/fd/<n> + --inner-exe-fd=<n>, Linux *)
  | Arm_linux_sandbox (* argv0 basename codex-linux-sandbox *)
  | Arm_apply_patch_arg0 (* argv0 apply_patch | applypatch *)
  | Arm_windows_mxc (* argv1 --__codex-windows-mxc, all platforms *)
  | Arm_arg0_exec_helper (* argv1, unix only *)
  | Arm_fs_helper (* argv1, all platforms *)
  | Arm_windows_sandbox_wrapper (* argv1, windows only *)
  | Arm_core_apply_patch (* argv1 + PATCH argument, exits *)
  | Arm_regular_cli (* fall through to dotenv/PATH aliases/main *)

let helper_arm_name = function
  | Arm_inner_exe_fd -> "linux-sandbox inner-exe-fd"
  | Arm_linux_sandbox -> "codex-linux-sandbox run_main"
  | Arm_apply_patch_arg0 -> "apply_patch main"
  | Arm_windows_mxc -> "windows MXC run_main"
  | Arm_arg0_exec_helper -> "arg0 exec helper main"
  | Arm_fs_helper -> "fs helper main"
  | Arm_windows_sandbox_wrapper -> "windows sandbox wrapper main"
  | Arm_core_apply_patch -> "core apply-patch arg1"
  | Arm_regular_cli -> "regular CLI"

(* Every helper arm is entered before CLI parsing and never
   returns to it: run_main/main/wrapper are `-> !`, the core
   apply-patch arm process::exit()s with its own code. Only the
   regular arm reaches dotenv, PATH aliases, and main_fn. *)
let helper_arm_never_returns = function
  | Arm_regular_cli -> false
  | Arm_inner_exe_fd | Arm_linux_sandbox | Arm_apply_patch_arg0
  | Arm_windows_mxc | Arm_arg0_exec_helper | Arm_fs_helper
  | Arm_windows_sandbox_wrapper | Arm_core_apply_patch -> true

(* cfg gates on the dispatch checks themselves (arg0_dispatch).
   Note the asymmetry: the MXC and fs-helper argv1 checks are
   compiled on every platform (their run_main prints the
   off-platform refusal and exits 1), while the arg0-exec-helper
   check is unix-only and the windows wrapper check is
   windows-only -- on the wrong platform those argv1 spellings
   fall through to regular CLI parsing. *)
let helper_arm_compiled_in ~platform = function
  | Arm_inner_exe_fd -> platform = Host_linux
  | Arm_linux_sandbox | Arm_apply_patch_arg0 | Arm_windows_mxc
  | Arm_fs_helper | Arm_core_apply_patch | Arm_regular_cli -> true
  | Arm_arg0_exec_helper -> platform <> Host_windows
  | Arm_windows_sandbox_wrapper -> platform = Host_windows

(* Pre-dispatch steps, in order, before any arm check:
   1. scrub OSC7577_TOKEN then PROGRAM_RESUME_TOKEN (value scrub
      on Linux via linux_startup_env, then remove_var) -- the
      interactive CLI already copied the current token; scrubbing
      happens before removing entries or starting any helpers,
      single-threaded startup, before even the Linux spawn helper.
   2. Linux only: init_spawn_helper(args_os) so the pty spawn
      helper can re-exec this binary.
   Only then are argv0/argv1 examined. *)
type pre_dispatch_step =
  | Scrub_terminal_resume_token
  | Scrub_legacy_resume_token
  | Init_linux_spawn_helper

let pre_dispatch_steps ~platform =
  [ Scrub_terminal_resume_token; Scrub_legacy_resume_token ]
  @ (if platform = Host_linux then [ Init_linux_spawn_helper ] else [])

(* Full arg0_dispatch check order. The inner-exe-fd check comes
   first because older system bwrap cannot override argv[0]: the
   marker --inner-exe-fd=<exe_name> may appear after network and
   mount verification options but only before the first "--".
   argv0 arms are checked before argv1 arms, so a helper alias
   name wins over any argv1 spelling. Within argv1: MXC, then
   arg0-exec (unix), then fs, then windows wrapper (windows),
   then core apply-patch. *)
let helper_check_order =
  [ Arm_inner_exe_fd; Arm_linux_sandbox; Arm_apply_patch_arg0;
    Arm_windows_mxc; Arm_arg0_exec_helper; Arm_fs_helper;
    Arm_windows_sandbox_wrapper; Arm_core_apply_patch ]

(* Classify one invocation. [argv0_parent] is the parent dir of
   argv0 as spelled ("/proc/self/fd" test is on the spelled
   path, not the resolved exe); [args_before_separator] is
   argv[1..] up to but excluding the first "--". exe_name is the
   argv0 file name, "" when absent/non-UTF8. *)
let classify_invocation ~platform ~argv0_parent ~exe_name ~argv1
    ~args_before_separator =
  let inner_exe_fd =
    platform = Host_linux
    && argv0_parent = Some "/proc/self/fd"
    && List.mem ("--inner-exe-fd=" ^ exe_name) args_before_separator
  in
  if inner_exe_fd then Arm_inner_exe_fd
  else if exe_name = codex_linux_sandbox_arg0 then Arm_linux_sandbox
  else if exe_name = apply_patch_arg0
          || exe_name = misspelled_apply_patch_arg0
  then Arm_apply_patch_arg0
  else if argv1 = Some codex_windows_mxc_arg1 then Arm_windows_mxc
  else if platform <> Host_windows
          && argv1 = Some codex_arg0_exec_helper_arg1
  then Arm_arg0_exec_helper
  else if argv1 = Some codex_fs_helper_arg1 then Arm_fs_helper
  else if platform = Host_windows
          && argv1 = Some codex_windows_sandbox_arg1
  then Arm_windows_sandbox_wrapper
  else if argv1 = Some codex_core_apply_patch_arg1
  then Arm_core_apply_patch
  else Arm_regular_cli

(* Core apply-patch arm exit semantics: missing/non-UTF8 PATCH
   argument prints the requires-a-UTF-8-PATCH line to stderr and
   exits 1; cwd or current-thread runtime build failure exits 1
   silently; apply_patch Ok -> 0, Err -> 1. It runs with
   sandbox=None against LOCAL_FS, stdout/stderr direct. *)
let core_apply_patch_missing_arg_error =
  Printf.sprintf "Error: %s requires a UTF-8 PATCH argument."
    codex_core_apply_patch_arg1

let core_apply_patch_exit_code ~patch_arg ~cwd_ok ~runtime_ok
    ~apply_ok =
  match patch_arg with
  | None -> (1, Some core_apply_patch_missing_arg_error)
  | Some _ ->
      if not cwd_ok then (1, None)
      else if not runtime_ok then (1, None)
      else if apply_ok then (0, None)
      else (1, None)

(* Regular-arm tail of arg0_dispatch, in order (all before any
   thread or the Tokio runtime exists, because it mutates env):
   load_dotenv (~/.codex/.env if a file; CODEX_-prefixed keys
   are filtered out and can neither be created nor modified),
   then prepare PATH aliases; a PATH update, when produced, is
   set_var'd; alias failure warns and proceeds (package PATH
   dir, if any, is still applied). The returned guard keeps the
   alias tempdir + lock alive for the process lifetime; drop
   order closes the lock before removing the directory. *)
type regular_arm_step =
  | Load_dotenv_filtered
  | Prepare_path_aliases
  | Apply_updated_path_env
  | Retain_path_entry_guard

let regular_arm_steps =
  [ Load_dotenv_filtered; Prepare_path_aliases;
    Apply_updated_path_env; Retain_path_entry_guard ]

let dotenv_key_allowed key =
  not
    (String.length key >= String.length dotenv_illegal_env_var_prefix
    && String.sub key 0 (String.length dotenv_illegal_env_var_prefix)
       = dotenv_illegal_env_var_prefix)

let path_alias_failure_warning err =
  Printf.sprintf
    "WARNING: proceeding, even though we could not create PATH \
     aliases: %s"
    err

(* prepare_path_env_var_with_aliases: package PATH dir is
   prepended first and is what aliases are prepared against;
   on alias error the package PATH (not the alias PATH) is the
   fallback update, and there is no guard. *)
type path_alias_outcome =
  | Aliases_ready of { guard : bool; path_update : string option }
  | Aliases_failed of { warning : string; path_update : string option }

let path_alias_outcome ~package_path ~alias_result =
  match alias_result with
  | Ok updated -> Aliases_ready { guard = true; path_update = Some updated }
  | Error err ->
      Aliases_failed
        { warning = path_alias_failure_warning err;
          path_update = package_path }

(* arg0_dispatch_or_else order around main_fn:
   1. arg0_dispatch() (above; helper arms never return).
   2. current_exe() captured (Option, failure tolerated).
   3. Linux only, when current_exe is Some: prepare_bundled_bwrap
      seal closure + alias path, then register_self_helper(exe,
      alias, seal) -- before main_fn so the first sandboxed
      command can re-exec the helper.
   4. Spawn thread "codex-main" with THREAD_STACK_SIZE_BYTES;
      inside it build the multi-thread Tokio runtime
      (enable_all, same worker stack) and block_on main_fn.
   5. Arg0DispatchPaths: codex_self_exe = current_exe;
      codex_linux_sandbox_exe = alias-or-current_exe on Linux,
      None elsewhere; main_execve_wrapper_exe always None
      (retired wrapper path retained for clients).
   6. Guard dropped only after main_fn completes; thread panic
      payload is resume_unwind'd on the caller thread. *)
type dispatch_or_else_step =
  | Run_arg0_dispatch
  | Capture_current_exe
  | Register_linux_self_helper
  | Spawn_main_thread
  | Build_tokio_runtime
  | Run_main_fn_with_paths
  | Drop_path_entry_guard
  | Join_or_resume_unwind

let dispatch_or_else_steps ~platform ~has_current_exe =
  [ Run_arg0_dispatch; Capture_current_exe ]
  @ (if platform = Host_linux && has_current_exe
     then [ Register_linux_self_helper ]
     else [])
  @ [ Spawn_main_thread; Build_tokio_runtime; Run_main_fn_with_paths;
      Drop_path_entry_guard; Join_or_resume_unwind ]

(* linux_sandbox_exe_path: prefer the codex-linux-sandbox alias
   (basename still triggers arg0 dispatch on bwrap builds
   without --argv0), fall back to current_exe. *)
let linux_sandbox_exe_path ~alias ~current_exe =
  match alias with Some _ -> alias | None -> current_exe

type arg0_dispatch_paths = {
  codex_self_exe : string option;
  codex_linux_sandbox_exe : string option;
  main_execve_wrapper_exe : string option; (* always None *)
}

let arg0_dispatch_paths ~platform ~alias ~current_exe =
  { codex_self_exe = current_exe;
    codex_linux_sandbox_exe =
      (if platform = Host_linux
       then linux_sandbox_exe_path ~alias ~current_exe
       else None);
    main_execve_wrapper_exe = None }

(* Integrator table for bin/main (semantic only; bin/main is not
   edited by this track). Current occx bin/main performs exactly
   step 1's Linux helper arm (Sandbox_linux.dispatch_arg0 before
   Cli.parse) and nothing else from this table: token scrub,
   spawn-helper init, the remaining argv0/argv1 arms, dotenv,
   PATH aliases, register_self_helper, and the codex-main
   thread/runtime wrapper are the registered wiring gap, in
   this order. CLI parsing must stay after every helper arm. *)
type bin_main_wiring_row = {
  row_step : string;
  row_upstream : string;
  row_present_in_bin_main : bool;
}

let bin_main_wiring_table =
  [ { row_step = "scrub OSC7577_TOKEN + PROGRAM_RESUME_TOKEN";
      row_upstream = "arg0_dispatch head";
      row_present_in_bin_main = false };
    { row_step = "init Linux spawn helper (args_os)";
      row_upstream = "arg0_dispatch, cfg linux";
      row_present_in_bin_main = false };
    { row_step = "inner-exe-fd arm (/proc/self/fd + marker)";
      row_upstream = "arg0_dispatch, cfg linux";
      row_present_in_bin_main = true };
    { row_step = "argv0 codex-linux-sandbox -> run_main";
      row_upstream = "arg0_dispatch";
      row_present_in_bin_main = true };
    { row_step = "argv0 apply_patch/applypatch -> apply-patch main";
      row_upstream = "arg0_dispatch";
      row_present_in_bin_main = false };
    { row_step = "argv1 --__codex-windows-mxc -> MXC run_main";
      row_upstream = "arg0_dispatch (all platforms)";
      row_present_in_bin_main = false };
    { row_step = "argv1 --codex-run-as-arg0-exec-helper (unix)";
      row_upstream = "arg0_dispatch, cfg unix";
      row_present_in_bin_main = false };
    { row_step = "argv1 --codex-run-as-fs-helper";
      row_upstream = "arg0_dispatch (all platforms)";
      row_present_in_bin_main = false };
    { row_step = "argv1 --run-as-windows-sandbox (windows)";
      row_upstream = "arg0_dispatch, cfg windows";
      row_present_in_bin_main = false };
    { row_step = "argv1 --codex-run-as-apply-patch + PATCH, exit";
      row_upstream = "arg0_dispatch";
      row_present_in_bin_main = false };
    { row_step = "load ~/.codex/.env, CODEX_ keys filtered";
      row_upstream = "load_dotenv";
      row_present_in_bin_main = false };
    { row_step = "PATH aliases + guard retained for lifetime";
      row_upstream = "prepare_path_env_var_with_aliases";
      row_present_in_bin_main = false };
    { row_step = "register_self_helper (seal bwrap + alias), Linux";
      row_upstream = "arg0_dispatch_or_else";
      row_present_in_bin_main = false };
    { row_step = "codex-main thread + Tokio runtime + paths";
      row_upstream = "arg0_dispatch_or_else";
      row_present_in_bin_main = false };
    { row_step = "CLI parse/dispatch (only after all arms above)";
      row_upstream = "main_fn";
      row_present_in_bin_main = true } ]

(* ================================================================= *)
(* 2. Platform selection (manager.rs get_platform_sandbox /          *)
(*    select_initial / should_sandbox)                               *)
(* ================================================================= *)

type sandboxable_preference = Pref_auto | Pref_require | Pref_forbid

(* get_platform_sandbox: macOS -> seatbelt, Linux -> seccomp,
   Windows -> restricted-token only when windows sandbox is
   enabled, anything else -> None. *)
let platform_sandbox ~platform ~windows_sandbox_enabled =
  match platform with
  | Host_macos -> Some M.Macos_seatbelt
  | Host_linux -> Some M.Linux_seccomp
  | Host_windows ->
      if windows_sandbox_enabled then Some M.Windows_restricted_token
      else None

(* should_sandbox: Forbid -> false, Require -> true, Auto ->
   policy-driven (should_require_platform_sandbox_for_convention
   over runtime permissions + managed-network requirement +
   executor path convention, transcribed in the policy modules). *)
let should_sandbox ~preference ~auto_requires =
  match preference with
  | Pref_forbid -> false
  | Pref_require -> true
  | Pref_auto -> auto_requires

(* select_initial order: on Windows the MXC availability probe
   is recorded (once) before the should_sandbox test, so even a
   no-sandbox launch reports availability; then no-sandbox ->
   None; then an explicit WindowsMxc selection on Windows wins
   over the platform default; otherwise platform default with
   windows-enabled = (windows_sandbox_type <> None), falling
   back to None. *)
type select_initial_outcome = {
  record_mxc_availability_first : bool;
  selected : M.sandbox_type;
}

let select_initial ~platform ~preference ~auto_requires
    ~windows_sandbox_type ~has_managed_network_requirements =
  let record_mxc_availability_first = platform = Host_windows in
  ignore has_managed_network_requirements;
  let selected =
    if not (should_sandbox ~preference ~auto_requires) then M.None_type
    else if platform = Host_windows
            && windows_sandbox_type = M.Windows_mxc
    then M.Windows_mxc
    else
      match
        platform_sandbox ~platform
          ~windows_sandbox_enabled:(windows_sandbox_type <> M.None_type)
      with
      | Some backend -> backend
      | None -> M.None_type
  in
  { record_mxc_availability_first; selected }

(* SandboxManager construction variants: new (Command operation),
   for_file_system_helpers (FileSystemHelper operation with a
   64-entry helper-policy LRU), for_inherited_terminal (macOS
   InheritedTerminal with allowed unix sockets; sockets ignored
   off macOS), plus builder flags windows_token_session
   (windows only), linux pid-namespace mode, linux transparent
   TCP, allowed symlinked codex home (macOS only). *)
type sandbox_operation =
  | Op_command
  | Op_inherited_terminal of string list (* allow_unix_sockets *)
  | Op_file_system_helper

let helper_policy_cache_capacity = 64

let operation_for_inherited_terminal ~platform ~allow_unix_sockets =
  match platform with
  | Host_macos -> Op_inherited_terminal allow_unix_sockets
  | Host_linux | Host_windows -> Op_command

(* ================================================================= *)
(* 3. SandboxManager::transform full step order (manager.rs)         *)
(*    First-failure decision: steps run in this exact order and     *)
(*    each error below pre-empts every later step.                   *)
(* ================================================================= *)

type transform_error =
  | Invalid_policy of string
  | Invalid_command_cwd of { cwd : string; source : string }
  | Invalid_sandbox_policy_cwd of { cwd : string; source : string }
  | Missing_linux_sandbox_executable
  | Sandbox_unavailable
  | Windows_mxc_preparation of string
  | Environment_network_proxy of string
  | Seatbelt_preparation of string (* macOS only *)
  | Wsl1_unsupported_for_bubblewrap (* Linux only *)
  | Seatbelt_unavailable (* not macOS *)
  | Windows_sandbox_preparation of string (* Windows only *)

(* Display wording verbatim. Note: this is the full Display;
   Codex_platform_spawn.sandbox_transform_error_to_string
   returns the inner string for the MXC/Windows arms, so the
   prefixed forms here are the ones a caller observes. *)
let transform_error_to_string ~wsl1_warning = function
  | Invalid_policy err -> err
  | Invalid_command_cwd { cwd; source } ->
      Printf.sprintf "command cwd URI `%s` is not valid on this host: %s"
        cwd source
  | Invalid_sandbox_policy_cwd { cwd; source } ->
      Printf.sprintf
        "sandbox policy cwd URI `%s` is not valid on this host: %s" cwd
        source
  | Sandbox_unavailable ->
      "sandbox intent cannot be enforced on this executor"
  | Missing_linux_sandbox_executable ->
      "missing codex-linux-sandbox executable path"
  | Windows_mxc_preparation err ->
      Printf.sprintf "failed to prepare MXC sandbox: %s" err
  | Environment_network_proxy err ->
      Printf.sprintf "failed to prepare environment network proxy: %s"
        err
  | Seatbelt_preparation err ->
      Printf.sprintf "failed to prepare Seatbelt sandbox: %s" err
  | Wsl1_unsupported_for_bubblewrap -> wsl1_warning
  | Seatbelt_unavailable -> "seatbelt sandbox is only available on macOS"
  | Windows_sandbox_preparation err ->
      Printf.sprintf "failed to prepare Windows sandbox: %s" err

(* Error::source(): only InvalidPolicy and the two cwd errors
   carry a source; every preparation/unavailable arm is None. *)
let transform_error_has_source = function
  | Invalid_policy _ | Invalid_command_cwd _ | Invalid_sandbox_policy_cwd _
    -> true
  | Missing_linux_sandbox_executable | Sandbox_unavailable
  | Windows_mxc_preparation _ | Environment_network_proxy _
  | Seatbelt_preparation _ | Wsl1_unsupported_for_bubblewrap
  | Seatbelt_unavailable | Windows_sandbox_preparation _ -> false

(* cfg existence of the error variants themselves. *)
let transform_error_variant_compiled_in ~platform = function
  | Seatbelt_preparation _ -> platform = Host_macos
  | Wsl1_unsupported_for_bubblewrap -> platform = Host_linux
  | Seatbelt_unavailable -> platform <> Host_macos
  | Windows_sandbox_preparation _ -> platform = Host_windows
  | Invalid_policy _ | Invalid_command_cwd _
  | Invalid_sandbox_policy_cwd _ | Missing_linux_sandbox_executable
  | Sandbox_unavailable | Windows_mxc_preparation _
  | Environment_network_proxy _ -> true

type transform_step =
  | Collect_runtime_readable_paths
  | Reject_fs_helper_managed_network
  | Bind_managed_network_route
  | Effective_permission_profile
  | Resolve_prepared_launch_policy
  | Linux_binding_for_policy
  | Auto_upgrade_to_require_for_linux_encoding
  | Select_backend
  | Reject_inherited_metadata
  | Reject_fs_helper_without_backend
  | Reject_windows_managed_network_not_elevated
  | Resolve_sandbox_exe_and_native_program
  | Build_exec_request
  | Native_backend_early_return
  | Split_managed_network_inputs
  | Dispatch_platform_backend
  | Prepare_native_sandbox_cwds
  | Backend_prepare
  | Wrap_result

let transform_step_order =
  [ Collect_runtime_readable_paths; Reject_fs_helper_managed_network;
    Bind_managed_network_route; Effective_permission_profile;
    Resolve_prepared_launch_policy; Linux_binding_for_policy;
    Auto_upgrade_to_require_for_linux_encoding; Select_backend;
    Reject_inherited_metadata; Reject_fs_helper_without_backend;
    Reject_windows_managed_network_not_elevated;
    Resolve_sandbox_exe_and_native_program; Build_exec_request;
    Native_backend_early_return; Split_managed_network_inputs;
    Dispatch_platform_backend; Prepare_native_sandbox_cwds;
    Backend_prepare; Wrap_result ]

(* Runtime readable paths (Executor executables only; Launcher
   contributes none): filesystem-helper operation grants codex
   plus the linux-sandbox helper when distinct, unless legacy
   landlock; command operation grants codex on Linux, or on
   unix when an arg0 helper is present, plus linux-sandbox on
   Linux. Only executor-provisioned helpers get runtime reads. *)
let runtime_readable_paths ~platform ~operation ~use_legacy_landlock
    ~codex ~linux_sandbox ~arg0_present =
  match operation with
  | Op_file_system_helper ->
      if use_legacy_landlock then []
      else
        codex
        :: (match linux_sandbox with
            | Some path when path <> codex -> [ path ]
            | Some _ | None -> [])
  | Op_command | Op_inherited_terminal _ ->
      let codex_grant =
        if platform = Host_linux
           || (platform <> Host_windows && arg0_present)
        then [ codex ]
        else []
      in
      let linux_grant =
        if platform = Host_linux then
          match linux_sandbox with Some path -> [ path ] | None -> []
        else []
      in
      codex_grant @ linux_grant

let fs_helper_managed_network_error =
  "filesystem helpers cannot use managed networking"

let inherited_metadata_error =
  "sandbox cannot enforce inherited metadata boundaries"

let windows_managed_network_elevated_error =
  "managed networking requires the elevated Windows sandbox backend"

(* Managed-network route binding: a caller-prepared route wins
   as-is (it already carries shell credential handling); only
   when there is no prepared route does the proxy prepare one
   from the command env, and that failure is
   EnvironmentNetworkProxy. Binding happens before HOME/TMPDIR
   are resolved from the child environment. *)
type route_binding =
  | Route_caller_prepared
  | Route_proxy_prepared
  | Route_none

let route_binding ~has_prepared_route ~has_proxy =
  if has_prepared_route then Route_caller_prepared
  else if has_proxy then Route_proxy_prepared
  else Route_none

(* After the native early return, the route is split into
   portable context + MITM CA bundle, then filtered: kept only
   when managed network is enforced OR the backend is seatbelt
   (seatbelt always receives the route so its profile can deny
   direct egress); every other backend drops an unenforced
   route before prepare. *)
let managed_network_kept_for_backend ~enforce_managed_network ~backend =
  enforce_managed_network || backend = M.Macos_seatbelt

(* sandbox_exe resolution: Launcher(path) as supplied; Executor
   on Windows is the codex exe itself; Executor elsewhere is
   the linux-sandbox helper path (may be None). *)
type executables =
  | Launcher of string option
  | Executor of {
      codex : string;
      linux_sandbox : string option;
      arg0 : string option;
    }

let sandbox_exe_of ~platform = function
  | Launcher path -> path
  | Executor { codex; _ } when platform = Host_windows -> Some codex
  | Executor { linux_sandbox; _ } -> linux_sandbox

(* native_program: the exact host executable kept only when it
   cannot be represented in command[0] as UTF-8. Candidate by
   backend: None -> the program itself; LinuxSeccomp/WindowsMxc
   -> sandbox_exe; WindowsRestrictedToken filesystem-helper
   (windows) -> sandbox_exe; seatbelt and plain restricted-token
   -> none. *)
let native_program_candidate ~platform ~operation ~backend ~program
    ~sandbox_exe =
  match backend with
  | M.None_type -> Some program
  | M.Linux_seccomp | M.Windows_mxc -> sandbox_exe
  | M.Windows_restricted_token
    when platform = Host_windows && operation = Op_file_system_helper ->
      sandbox_exe
  | M.Macos_seatbelt | M.Windows_restricted_token -> None

let native_program_kept ~candidate_is_utf8 =
  not candidate_is_utf8

(* prepare_native_sandbox order: command cwd to native path
   first (InvalidCommandCwd), then policy cwd
   (InvalidSandboxPolicyCwd), then MITM CA readable root is
   folded into the permission profile. It runs after backend
   dispatch construction and immediately before prepare --
   except the off-Windows restricted-token arm, which runs it
   inside dispatch (see below). *)
type native_prepare_step =
  | Native_command_cwd
  | Native_policy_cwd
  | Native_mitm_ca_root

let native_prepare_order =
  [ Native_command_cwd; Native_policy_cwd; Native_mitm_ca_root ]

(* Backend dispatch inside transform, per backend, in match
   order. None is unreachable here (early return above).
   Seatbelt off macOS errors SeatbeltUnavailable before
   prepare_native_sandbox. MXC checks native availability
   first, then enforced-without-route, also before
   prepare_native_sandbox. Restricted-token off Windows is not
   an error for commands: it runs prepare_native_sandbox and
   returns the unwrapped exec request with no session (the
   executor is expected to enforce elsewhere); only a
   filesystem helper gets SandboxUnavailable there. *)
type backend_dispatch =
  | Dispatch_linux of { route_enforced : bool }
  | Dispatch_seatbelt
  | Dispatch_seatbelt_unavailable
  | Dispatch_mxc
  | Dispatch_mxc_unavailable
  | Dispatch_mxc_missing_route
  | Dispatch_windows_token_session
  | Dispatch_windows_token_passthrough
  | Dispatch_windows_token_fs_helper_unavailable
  | Dispatch_native_unreachable

let mxc_unavailable_error = "native MXC is unavailable on this executor"

let mxc_missing_route_error =
  "managed networking requires an executor-local proxy"

let backend_dispatch ~platform ~operation ~backend ~mxc_available
    ~enforce_managed_network ~has_managed_network =
  match backend with
  | M.None_type -> Dispatch_native_unreachable
  | M.Linux_seccomp ->
      Dispatch_linux { route_enforced = enforce_managed_network }
  | M.Macos_seatbelt ->
      if platform = Host_macos then Dispatch_seatbelt
      else Dispatch_seatbelt_unavailable
  | M.Windows_mxc ->
      if not mxc_available then Dispatch_mxc_unavailable
      else if enforce_managed_network && not has_managed_network
      then Dispatch_mxc_missing_route
      else Dispatch_mxc
  | M.Windows_restricted_token ->
      if platform = Host_windows then Dispatch_windows_token_session
      else if operation = Op_file_system_helper
      then Dispatch_windows_token_fs_helper_unavailable
      else Dispatch_windows_token_passthrough

(* First-failure transform decision over the gate inputs. The
   full data flow (policy resolution, argv build) is in
   Codex_sandbox_launch / Codex_sandbox_manager; this fixes
   which gate fires first when several would fail. *)
type transform_gates = {
  platform : host_platform;
  operation : sandbox_operation;
  has_proxy : bool;
  enforce_managed_network : bool;
  has_prepared_route : bool;
  proxy_prepare_error : string option;
  policy_resolve_error : string option;
  selection_is_explicit : bool;
  explicit_backend : M.sandbox_type;
  preference : sandboxable_preference;
  auto_requires : bool;
  windows_sandbox_type : M.sandbox_type;
  has_inherited_metadata : bool;
  use_legacy_landlock : bool;
  windows_level_is_elevated : bool;
  mxc_available : bool;
}

type transform_decision =
  | Transform_native of M.sandbox_type (* backend None early return *)
  | Transform_prepare of M.sandbox_type
  | Transform_passthrough_windows_token
  | Transform_error of transform_error

let transform_decision g =
  let is_fs_helper = g.operation = Op_file_system_helper in
  if
    is_fs_helper
    && (g.has_proxy || g.enforce_managed_network || g.has_prepared_route)
  then
    Transform_error (Invalid_policy fs_helper_managed_network_error)
  else
    match
      ( route_binding ~has_prepared_route:g.has_prepared_route
          ~has_proxy:g.has_proxy,
        g.proxy_prepare_error )
    with
    | Route_proxy_prepared, Some err ->
        Transform_error (Environment_network_proxy err)
    | _ -> (
        match g.policy_resolve_error with
        | Some err -> Transform_error (Invalid_policy err)
        | None ->
            let backend =
              if g.selection_is_explicit then g.explicit_backend
              else
                (select_initial ~platform:g.platform
                   ~preference:g.preference
                   ~auto_requires:g.auto_requires
                   ~windows_sandbox_type:g.windows_sandbox_type
                   ~has_managed_network_requirements:
                     g.enforce_managed_network)
                  .selected
            in
            if
              (not g.selection_is_explicit)
              && g.preference = Pref_require && backend = M.None_type
            then Transform_error Sandbox_unavailable
            else if
              g.has_inherited_metadata
              && ((backend <> M.Linux_seccomp
                   && backend <> M.Macos_seatbelt)
                  || (backend = M.Linux_seccomp && g.use_legacy_landlock))
            then
              Transform_error (Invalid_policy inherited_metadata_error)
            else if is_fs_helper && backend = M.None_type then
              Transform_error Sandbox_unavailable
            else if
              g.platform = Host_windows
              && backend = M.Windows_restricted_token
              && g.enforce_managed_network
              && not g.windows_level_is_elevated
            then
              Transform_error
                (Windows_sandbox_preparation
                   windows_managed_network_elevated_error)
            else if backend = M.None_type then
              Transform_native backend
            else
              let has_managed_network =
                (g.has_prepared_route || g.has_proxy)
                && managed_network_kept_for_backend
                     ~enforce_managed_network:g.enforce_managed_network
                     ~backend
              in
              match
                backend_dispatch ~platform:g.platform
                  ~operation:g.operation ~backend
                  ~mxc_available:g.mxc_available
                  ~enforce_managed_network:g.enforce_managed_network
                  ~has_managed_network
              with
              | Dispatch_seatbelt_unavailable ->
                  Transform_error Seatbelt_unavailable
              | Dispatch_mxc_unavailable ->
                  Transform_error
                    (Windows_mxc_preparation mxc_unavailable_error)
              | Dispatch_mxc_missing_route ->
                  Transform_error
                    (Windows_mxc_preparation mxc_missing_route_error)
              | Dispatch_windows_token_fs_helper_unavailable ->
                  Transform_error Sandbox_unavailable
              | Dispatch_windows_token_passthrough ->
                  Transform_passthrough_windows_token
              | Dispatch_linux _ | Dispatch_seatbelt | Dispatch_mxc
              | Dispatch_windows_token_session
              | Dispatch_native_unreachable ->
                  Transform_prepare backend)

(* ================================================================= *)
(* 4. WrappedSandboxCommand live exits (launch.rs)                   *)
(* ================================================================= *)

let native_empty_argv_error = "argv must not be empty"
let spawn_invalid_cwd_error = "invalid process cwd"
let spawn_missing_program_error = "missing program for process spawn"

let native_session_required_error =
  "a native Windows sandbox requires its session launcher"

let direct_empty_command_error = "sandbox command is empty"

(* WrappedSandboxCommand::native: empty argv is InvalidInput;
   otherwise sandbox None, level Disabled, profile Disabled,
   policy cwd = cwd, no network/session, inner_arg_count =
   argv length. *)
let native_wrapped_ok ~argv = argv <> []

(* ::spawn order: build the Windows session request from the
   stored session snapshot first (profile/level from the exec
   request; roots/proxy/SID/mode/overrides from the session;
   restricting SID is None off Windows), then resolve cwd
   ("invalid process cwd"), then program_and_args ("missing
   program for process spawn"), then merge attached fds after
   the caller's inherited fds, then spawn_process. Note the
   cwd/program checks run even for a Windows session spawn,
   whose program is re-derived inside spawn_process. *)
type wrapped_spawn_step =
  | Build_windows_session_request
  | Resolve_spawn_cwd
  | Split_program_and_args
  | Merge_attached_fds
  | Call_spawn_process

let wrapped_spawn_order =
  [ Build_windows_session_request; Resolve_spawn_cwd;
    Split_program_and_args; Merge_attached_fds; Call_spawn_process ]

let wrapped_spawn_first_error ~cwd_ok ~has_program =
  if not cwd_ok then Some spawn_invalid_cwd_error
  else if not has_program then Some spawn_missing_program_error
  else None

(* ::into_command_request refuses whenever a Windows session is
   attached (Unsupported), regardless of backend spelling;
   ::into_direct_command refuses on backend ==
   WindowsRestrictedToken even without a session, then empty
   command is InvalidInput, then cwd resolution may fail.
   Direct command shape: attach fds (unix), arg0 (unix), args,
   current_dir, env_clear + envs -- argv carries all
   enforcement (seatbelt/linux/MXC/native). *)
let into_command_request_error ~has_windows_session =
  if has_windows_session then Some native_session_required_error
  else None

let into_direct_command_error ~backend ~has_program =
  if backend = M.Windows_restricted_token then
    Some native_session_required_error
  else if not has_program then Some direct_empty_command_error
  else None

(* Shell snapshot capture gate: only None/seatbelt/linux
   backends (Windows encodes its workload in env or needs a
   native session); expected argv at least 3 and no longer than
   inner_arg_count; the match must be a suffix of the prepared
   command and the script index is prefix_len + 2, so an argv0
   helper prefix can never be captured as the shell. *)
let shell_snapshot_backend_allowed = function
  | M.None_type | M.Macos_seatbelt | M.Linux_seccomp -> true
  | M.Windows_restricted_token | M.Windows_mxc -> false

let shell_script_index ~backend ~command ~expected ~inner_arg_count
    ~cwd_ok =
  if not (shell_snapshot_backend_allowed backend) then None
  else if List.length expected < 3 || List.length expected > inner_arg_count
  then None
  else if not cwd_ok then None
  else
    let clen = List.length command and elen = List.length expected in
    if elen > clen then None
    else
      let suffix =
        List.filteri (fun i _ -> i >= clen - elen) command
      in
      if suffix = expected then Some (clen - elen + 2) else None

(* ================================================================= *)
(* 5. spawn_process dispatch (spawn.rs), live arm order              *)
(*    Plan shape itself is Codex_platform_spawn.spawn_plan_of_      *)
(*    request; this fixes the check order around it.                 *)
(* ================================================================= *)

(* Order: tty is captured first and finish_spawn (terminal
   query responder) wraps every successful arm including the
   Windows session. Restricted-token arm, Windows build:
   missing session request -> "missing Windows sandbox spawn
   request"; then codex_home resolution; then program UTF-8;
   command = program :: args, timeout None, overrides default
   (read/write None, platform-defaults false, deny lists empty
   when no overrides). Off Windows the same backend bails
   before any of those checks. All other backends (native,
   seatbelt-wrapped, linux-wrapped, MXC-wrapped) spawn plain:
   tty -> PTY with default terminal size, stdin_open -> pipe,
   else pipe-no-stdin; arg0 and inherited fds pass through. *)
type spawn_arm =
  | Spawn_windows_session
  | Spawn_pty
  | Spawn_pipe_stdin_open
  | Spawn_pipe_no_stdin
  | Spawn_error of string

let spawn_arm ~platform ~backend ~has_windows_request ~codex_home_ok
    ~program_is_utf8 ~tty ~stdin_open =
  if backend = M.Windows_restricted_token then
    match platform with
    | Host_linux | Host_macos ->
        Spawn_error P.windows_spawn_unavailable_error
    | Host_windows ->
        if not has_windows_request then
          Spawn_error P.missing_windows_spawn_request_error
        else if not codex_home_ok then
          Spawn_error P.windows_codex_home_error
        else if not program_is_utf8 then
          Spawn_error P.windows_program_not_utf8_error
        else Spawn_windows_session
  else if tty then Spawn_pty
  else if stdin_open then Spawn_pipe_stdin_open
  else Spawn_pipe_no_stdin

let spawn_finish_wraps_terminal_queries ~tty = tty
let spawn_tracing_name = P.spawn_tracing_name

(* ================================================================= *)
(* 6. Seatbelt live spawn (OCCX-057): prepare -> argv -> plain spawn *)
(* ================================================================= *)

type seatbelt_profile_kind =
  | Seatbelt_process
  | Seatbelt_process_with_inherited_terminal
  | Seatbelt_file_system_helper

(* Seatbelt::prepare: profile kind is chosen by operation
   (Command -> Process with no extra sockets, InheritedTerminal
   -> ProcessWithInheritedTerminal with its sockets,
   FileSystemHelper -> FileSystemHelper); runtime permissions
   are split from the profile; create_seatbelt_command_args_
   with_profile builds args (profile text in
   Codex_seatbelt_windows); a FileSystem preparation error maps
   to SeatbeltPreparation; exec.command becomes
   /usr/bin/sandbox-exec :: args. The cwd argument is unused
   (policy cwd only). Enforcement is then entirely in argv:
   spawn goes through the plain PTY/pipe arm, arg0/fds/env/cwd
   unchanged, and sandbox-exec applies the profile before
   exec'ing the inner command -- there is no seatbelt session
   object and into_direct_command is allowed. *)
let seatbelt_profile_of_operation = function
  | Op_command -> (Seatbelt_process, false)
  | Op_inherited_terminal _ ->
      (Seatbelt_process_with_inherited_terminal, true)
  | Op_file_system_helper -> (Seatbelt_file_system_helper, false)

let seatbelt_executable = P.seatbelt_executable

type seatbelt_live_step =
  | Seatbelt_split_runtime_permissions
  | Seatbelt_pick_profile_kind
  | Seatbelt_build_profile_args
  | Seatbelt_prepend_sandbox_exec
  | Seatbelt_plain_spawn

let seatbelt_live_order =
  [ Seatbelt_split_runtime_permissions; Seatbelt_pick_profile_kind;
    Seatbelt_build_profile_args; Seatbelt_prepend_sandbox_exec;
    Seatbelt_plain_spawn ]

(* Off macOS the backend never reaches prepare:
   SeatbeltUnavailable from transform dispatch. On macOS a
   profile-build failure is SeatbeltPreparation with the inner
   message; success yields the wrapped argv. *)
let seatbelt_live_decision ~platform ~profile_error =
  match platform with
  | Host_linux | Host_windows -> Error Seatbelt_unavailable
  | Host_macos -> (
      match profile_error with
      | Some err -> Error (Seatbelt_preparation err)
      | None -> Ok Seatbelt_plain_spawn)

(* ================================================================= *)
(* 7. Windows token prepare branches (windows.rs WindowsToken)       *)
(* ================================================================= *)

(* Three branches, in order:
   1. file_system_helper: resolve codex_home (failure ->
      WindowsSandboxPreparation of the io message), then
      wrap_windows_file_system_helper rewrites the command into
      a wrapper invocation (section 8); no session is stored.
   2. else when a proxy-settings mode was supplied via
      with_windows_token_session: resolve filesystem overrides
      (failure -> InvalidPolicy, not WindowsSandboxPreparation),
      then store the session snapshot (workspace roots moved,
      proxy_enforced = enforce flag, restricting SID resolved
      from the proxy -- missing SID is
      WindowsSandboxPreparation, checked after overrides).
      Command argv is left untouched; enforcement happens at
      spawn through the native session.
   3. else (no token session configured): prepare is a no-op --
      the caller supplies its own token launcher and the exec
      request passes through with sandbox still
      WindowsRestrictedToken and no session, so ::spawn builds
      no Windows request and spawn_process errors "missing
      Windows sandbox spawn request" on Windows. *)
type windows_prepare_branch =
  | Windows_prepare_fs_helper_wrap
  | Windows_prepare_store_session
  | Windows_prepare_noop_caller_launcher

let windows_prepare_branch ~file_system_helper ~has_proxy_settings_mode =
  if file_system_helper then Windows_prepare_fs_helper_wrap
  else if has_proxy_settings_mode then Windows_prepare_store_session
  else Windows_prepare_noop_caller_launcher

let windows_missing_restricting_sid_error =
  "managed Windows proxy route is missing its restricting SID"

(* windows_proxy_restricting_sid: no proxy -> None; proxy with
   a SID for the environment -> Some; proxy without -> the
   preparation error above. *)
let windows_restricting_sid ~has_proxy ~sid =
  if not has_proxy then Ok None
  else
    match sid with
    | Some _ -> Ok sid
    | None -> Error windows_missing_restricting_sid_error

(* ================================================================= *)
(* 8. wrap_windows_file_system_helper order (manager.rs, Windows)    *)
(* ================================================================= *)

(* Order: sandbox_exe required ("missing Codex executable
   path") -> native cwd (InvalidCommandCwd) -> native policy
   cwd (InvalidSandboxPolicyCwd) -> non-empty command
   ("sandbox command was empty") -> if program == sandbox_exe,
   materialize the helper exe for launch (only a Codex helper
   is materialized, arbitrary workloads are not) -> take inner
   command; proxy_enforced = network present; restricting SID
   (error above) -> filesystem overrides resolve
   (WindowsSandboxPreparation) -> wrapper args build with
   proxy-settings mode Preserve (section 9; its errors also
   WindowsSandboxPreparation) -> command = sandbox_exe ::
   wrapper_args (outer process is always the supplied Codex
   exe) -> sandbox reset to None and arg0 cleared, so the
   wrapped command spawns plain -> wrapper setup env added. *)
type fs_helper_wrap_step =
  | Wrap_require_sandbox_exe
  | Wrap_native_cwd
  | Wrap_native_policy_cwd
  | Wrap_require_nonempty_command
  | Wrap_materialize_helper_program
  | Wrap_take_inner_command
  | Wrap_restricting_sid
  | Wrap_resolve_overrides
  | Wrap_build_wrapper_args
  | Wrap_prepend_codex_exe
  | Wrap_reset_sandbox_and_arg0
  | Wrap_add_setup_env

let fs_helper_wrap_order =
  [ Wrap_require_sandbox_exe; Wrap_native_cwd; Wrap_native_policy_cwd;
    Wrap_require_nonempty_command; Wrap_materialize_helper_program;
    Wrap_take_inner_command; Wrap_restricting_sid;
    Wrap_resolve_overrides; Wrap_build_wrapper_args;
    Wrap_prepend_codex_exe; Wrap_reset_sandbox_and_arg0;
    Wrap_add_setup_env ]

let wrap_missing_exe_error = "missing Codex executable path"
let wrap_empty_command_error = "sandbox command was empty"

(* Wrapper setup env: CODEX_WINDOWS_REGISTERED_CORE is removed
   case-insensitively from the workload env and re-inserted as
   "1" only when the parent requests the registered core; then
   USERNAME / USERPROFILE / SYSTEMROOT are copied from the
   parent env (case-insensitive match, existing workload keys
   of any case removed first, parent spelling wins) so
   ShellExecuteExW can elevate the setup helper. The outer
   helper must use the parent's runtime selection, never
   shell-policy overrides. *)
let wrapper_setup_env_allowlist =
  [ "USERNAME"; "USERPROFILE"; "SYSTEMROOT" ]

let registered_core_env_key = "CODEX_WINDOWS_REGISTERED_CORE"

let wrapper_setup_env ~workload_env ~parent_env ~registered_core =
  let ci_eq a b =
    String.lowercase_ascii a = String.lowercase_ascii b
  in
  let env =
    List.filter
      (fun (key, _) -> not (ci_eq key registered_core_env_key))
      workload_env
  in
  let env =
    if registered_core then env @ [ (registered_core_env_key, "1") ]
    else env
  in
  List.fold_left
    (fun env (key, value) ->
      if
        List.exists
          (fun allowed -> ci_eq key allowed)
          wrapper_setup_env_allowlist
      then
        List.filter (fun (existing, _) -> not (ci_eq existing key)) env
        @ [ (key, value) ]
      else env)
    env parent_env

(* ================================================================= *)
(* 9. Windows wrapper argv build / parse / main (wrapper.rs)         *)
(*    OCCX-058. The wrapper is the argv-shaped launcher:            *)
(*    codex.exe --run-as-windows-sandbox <flags> -- <command>,      *)
(*    analogous to seatbelt argv and the Linux helper argv.         *)
(* ================================================================= *)

let wrapper_flag_command_cwd = "--command-cwd"
let wrapper_flag_codex_home = "--codex-home"
let wrapper_flag_deny_read_paths_json = "--deny-read-paths-json"
let wrapper_flag_deny_write_paths_json = "--deny-write-paths-json"
let wrapper_flag_env_json = "--env-json"
let wrapper_flag_network_proxy_restricting_sid =
  "--network-proxy-restricting-sid"

let wrapper_flag_permission_profile = "--permission-profile"
let wrapper_flag_private_desktop_name =
  "--windows-sandbox-private-desktop-name"

let wrapper_flag_preserve_proxy_settings = "--preserve-proxy-settings"
let wrapper_flag_proxy_enforced = "--proxy-enforced"
let wrapper_flag_read_roots_include_platform_defaults =
  "--read-roots-include-platform-defaults"

let wrapper_flag_read_roots_json = "--read-roots-json"
let wrapper_flag_sandbox_level = "--windows-sandbox-level"
let wrapper_flag_write_roots_json = "--write-roots-json"
let wrapper_flag_workspace_root = "--workspace-root"
let launch_payload_env_arg = "--launch-payload-env"
let launch_payload_env_utf16_threshold = 24_000

(* needs_environment: payload strictly over 24,000 UTF-16 code
   units moves to the bounded environment transport; small
   launches keep the argv protocol. *)
let needs_launch_environment ~payload_utf16_units =
  payload_utf16_units > launch_payload_env_utf16_threshold

(* create_windows_sandbox_command_args order:
   1. strip launcher-only transport keys from the workload env
      before serializing it;
   2. serialize permission profile JSON, then env JSON
      (serialization failure panics, it is not an error return);
   3. fixed head: arg1, --codex-home, --command-cwd,
      --permission-profile, --env-json, --windows-sandbox-level;
   4. one --workspace-root per root, defaulting to command cwd
      when the root list is empty;
   5. private desktop name selection (the expensive step, on a
      cloned desktop env so the cache outlives the wrapper):
      elevated -> common spawn context (inherit PATH, git safe
      directory) -> require sandbox account -> load/create cap
      SIDs -> write-capability root SIDs or the readonly cap
      SID -> empty cap SIDs bail -> elevated desktop policy ->
      shared private desktop for the sandbox user;
      legacy -> legacy spawn context (no PATH inheritance, no
      git safe directory) -> capability roots -> legacy session
      security -> shared legacy desktop name -> close token
      handle before propagating the name result;
   6. --windows-sandbox-private-desktop-name, then conditional
      flags in fixed order: --proxy-enforced,
      --network-proxy-restricting-sid, --preserve-proxy-settings
      (only Preserve; Reconcile is the parse default and is
      never spelled), --read-roots-json,
      --read-roots-include-platform-defaults, --write-roots-json,
      --deny-read-paths-json (only non-empty),
      --deny-write-paths-json (only non-empty);
   7. "--" then the inner command verbatim;
   8. if the JSON of args[1..] needs the environment transport,
      encode it into the env and return just
      [arg1; --launch-payload-env]. *)
type wrapper_build_step =
  | Wrapper_strip_transport_env_keys
  | Wrapper_serialize_profile_and_env
  | Wrapper_fixed_head
  | Wrapper_workspace_roots
  | Wrapper_select_private_desktop
  | Wrapper_conditional_flags
  | Wrapper_separator_and_command
  | Wrapper_maybe_env_transport

let wrapper_build_order =
  [ Wrapper_strip_transport_env_keys; Wrapper_serialize_profile_and_env;
    Wrapper_fixed_head; Wrapper_workspace_roots;
    Wrapper_select_private_desktop; Wrapper_conditional_flags;
    Wrapper_separator_and_command; Wrapper_maybe_env_transport ]

let wrapper_no_capability_sids_error =
  "workspace-write sandbox has no writable root capability SIDs"

let wrapper_serialize_panic ~what ~err =
  Printf.sprintf "failed to serialize %s: %s" what err

type wrapper_args_input = {
  codex_home : string;
  command_cwd : string;
  permission_profile_json : string;
  env_json : string;
  sandbox_level : string;
  workspace_roots : string list;
  private_desktop_name : string;
  proxy_enforced : bool;
  network_proxy_restricting_sid : string option;
  preserve_proxy_settings : bool;
  read_roots_json : string option;
  read_roots_include_platform_defaults : bool;
  write_roots_json : string option;
  deny_read_paths_json : string option; (* Some only when non-empty *)
  deny_write_paths_json : string option;
  command : string list;
}

let wrapper_command_args input =
  let roots =
    if input.workspace_roots = [] then [ input.command_cwd ]
    else input.workspace_roots
  in
  let head =
    [ codex_windows_sandbox_arg1; wrapper_flag_codex_home;
      input.codex_home; wrapper_flag_command_cwd; input.command_cwd;
      wrapper_flag_permission_profile; input.permission_profile_json;
      wrapper_flag_env_json; input.env_json; wrapper_flag_sandbox_level;
      input.sandbox_level ]
  in
  let root_args =
    List.concat_map
      (fun root -> [ wrapper_flag_workspace_root; root ])
      roots
  in
  let flag_value flag = function
    | Some value -> [ flag; value ]
    | None -> []
  in
  let conditional =
    (if input.proxy_enforced then [ wrapper_flag_proxy_enforced ] else [])
    @ flag_value wrapper_flag_network_proxy_restricting_sid
        input.network_proxy_restricting_sid
    @ (if input.preserve_proxy_settings
       then [ wrapper_flag_preserve_proxy_settings ]
       else [])
    @ flag_value wrapper_flag_read_roots_json input.read_roots_json
    @ (if input.read_roots_include_platform_defaults
       then [ wrapper_flag_read_roots_include_platform_defaults ]
       else [])
    @ flag_value wrapper_flag_write_roots_json input.write_roots_json
    @ flag_value wrapper_flag_deny_read_paths_json
        input.deny_read_paths_json
    @ flag_value wrapper_flag_deny_write_paths_json
        input.deny_write_paths_json
  in
  head @ root_args
  @ [ wrapper_flag_private_desktop_name; input.private_desktop_name ]
  @ conditional @ ("--" :: input.command)

(* NOTE on flag order: upstream pushes the private-desktop flag
   immediately after desktop selection, before the conditional
   flags; wrapper_command_args above follows that order. *)

(* Env-transport form replaces everything after arg1. *)
let wrapper_env_transport_args =
  [ codex_windows_sandbox_arg1; launch_payload_env_arg ]

(* parse_windows_sandbox_wrapper_args: single pass, flags in any
   order, repeated scalar flags last-wins, workspace roots
   accumulate, "--" takes the rest as command and stops flag
   parsing. Errors fire in encounter order during the pass
   (missing flag value, non-absolute cwd/root, bad JSON, bad
   level, unexpected argument), then required-field checks in
   fixed order: codex-home present, codex-home absolute,
   command-cwd present, private-desktop-name present, then
   env / permission-profile / sandbox-level / command-separator
   as the request record is built. Empty workspace roots
   default to command cwd. Level spellings: disabled /
   restricted-token / elevated. *)
let wrapper_missing_value_error flag =
  Printf.sprintf "missing value for %s" flag

let wrapper_unexpected_arg_error arg =
  Printf.sprintf "unexpected windows sandbox wrapper argument: %s" arg

let wrapper_must_be_absolute_error ~flag ~path =
  Printf.sprintf "%s must be absolute: %s" flag path

let wrapper_missing_required_error flag =
  Printf.sprintf "missing required %s" flag

let wrapper_missing_separator_error =
  "missing sandboxed command separator --"

let wrapper_invalid_level_error value =
  Printf.sprintf "invalid windows sandbox level: %s" value

let wrapper_level_of_string = function
  | "disabled" -> Ok "disabled"
  | "restricted-token" -> Ok "restricted-token"
  | "elevated" -> Ok "elevated"
  | other -> Error (wrapper_invalid_level_error other)

let wrapper_json_context flag =
  Printf.sprintf "failed to parse %s" flag

let wrapper_required_check_order =
  [ wrapper_flag_codex_home; wrapper_flag_command_cwd;
    wrapper_flag_private_desktop_name; wrapper_flag_env_json;
    wrapper_flag_permission_profile; wrapper_flag_sandbox_level ]

(* run_windows_sandbox_wrapper_main: args are argv[2..] (arg1
   already consumed by arg0 dispatch); a current-thread Tokio
   runtime is built (failure: "windows sandbox failed to build
   runtime: {err}" on stderr, exit 1); the request runs on it
   (failure: "windows sandbox failed: {err:#}", exit 1);
   success exits with the forwarded session exit code.
   run args: exactly [--launch-payload-env] decodes the launch
   arguments JSON from the environment transport first
   ("failed to parse Windows sandbox launch arguments"), any
   other shape is parsed as argv. Request: empty command bails
   "missing sandboxed command in windows sandbox wrapper
   request" before spawning; session spawn is tty=false,
   stdin_open=true, timeout None, with the parsed private
   desktop; stdio is forwarded and its exit code returned. *)
let wrapper_runtime_error err =
  Printf.sprintf "windows sandbox failed to build runtime: %s" err

let wrapper_failed_error err =
  Printf.sprintf "windows sandbox failed: %s" err

let wrapper_missing_command_error =
  "missing sandboxed command in windows sandbox wrapper request"

let wrapper_args_from_env_transport args =
  args = [ launch_payload_env_arg ]

(* ================================================================= *)
(* 10. Unified-exec session dispatch (unified_exec/mod.rs)           *)
(* ================================================================= *)

(* spawn_windows_sandbox_session_for_level is with_desktop with
   no private desktop. Elevated level goes straight to the
   elevated backend with every request field. Any other level
   (disabled/restricted-token) checks, in order: proxy_enforced
   bails managed-networking-requires-elevated, then a
   restricting SID bails SID-requires-elevated, then the legacy
   backend receives the reduced field set (no proxy fields, no
   read/write root overrides, no platform-defaults flag).
   The direct legacy entry point skips both bails; the direct
   elevated entry point forces proxy-settings mode Reconcile. *)
type unified_exec_arm =
  | Unified_elevated
  | Unified_legacy
  | Unified_bail of string

let unified_exec_arm ~level_is_elevated ~proxy_enforced
    ~has_restricting_sid =
  if level_is_elevated then Unified_elevated
  else if proxy_enforced then
    Unified_bail windows_managed_network_elevated_error
  else if has_restricting_sid then
    Unified_bail P.restricting_sid_requires_elevated
  else Unified_legacy

let unified_legacy_dropped_fields =
  [ "proxy_enforced"; "network_proxy_restricting_sid";
    "proxy_settings_mode"; "read_roots_override";
    "read_roots_include_platform_defaults"; "write_roots_override" ]

(* ================================================================= *)
(* 11. MXC live spawn (OCCX-058): prepare -> helper re-exec ->       *)
(*     native launch. Enforcement is in the helper process, so      *)
(*     the prepared command spawns plain like seatbelt.             *)
(* ================================================================= *)

(* Mxc::prepare order: sandbox_exe required first
   (WindowsMxcPreparation "missing Codex executable path"),
   then create_command_args (its error wrapped as
   WindowsMxcPreparation), then -- Windows only -- metrics:
   helper_metadata counter with outcome same/changed/unknown
   from the install stamp, parents counter on first Used
   report, parents_changed on first Changed report when the
   stamp differs; then command = exe :: args. Metrics never
   fail prepare. first_report bits: Availability=1, Used=2,
   Changed=4, each reported once per process (fetch_or). *)
let mxc_missing_exe_error = P.mxc_missing_executable_error

type mxc_prepare_step =
  | Mxc_require_sandbox_exe
  | Mxc_create_command_args
  | Mxc_record_helper_metrics
  | Mxc_prepend_exe

let mxc_prepare_order =
  [ Mxc_require_sandbox_exe; Mxc_create_command_args;
    Mxc_record_helper_metrics; Mxc_prepend_exe ]

let mxc_report_bit_availability = 1
let mxc_report_bit_used = 2
let mxc_report_bit_changed = 4

let mxc_first_report ~recorded ~bit =
  (recorded lor bit, recorded land bit = 0)

let mxc_helper_metadata_outcome = function
  | Some true -> "same"
  | Some false -> "changed"
  | None -> "unknown"

let mxc_metric_helper_metadata = P.mxc_helper_metadata_metric
let mxc_metric_parents = P.mxc_parents_metric
let mxc_metric_parents_changed = P.mxc_parents_changed_metric
let mxc_metric_available = "codex.windows_mxc.available"

(* record_availability_once (called from select_initial on
   Windows): probes real PSEC create/close support -- symbol
   presence alone also succeeds on transitional builds where
   MXC is not enabled -- and counters available=true/false on
   first report only. is_available is false off Windows. *)
let mxc_is_available ~platform ~psec_probe_ok =
  platform = Host_windows && psec_probe_ok

(* create_command_args order: policy cwd must be Unicode first;
   managed network validated next (dedicated ports non-empty,
   then nonzero, then allow_local_binding -- wording in
   Codex_platform_spawn); then the MxcCommand payload
   (permissions, policy cwd, managed network, command,
   default_child_env = every env key is a transport key) is
   encoded into bounded launcher env vars the helper removes
   before starting the workload; then CODEX_HOME for the
   helper is resolved from the host env (canonicalized
   non-empty CODEX_HOME that is a directory, else ~/.codex;
   None off Windows) because the workload env may omit or
   override it; result argv is [arg1] plus the codex-home path
   when it is Unicode. *)
type mxc_create_step =
  | Mxc_unicode_policy_cwd
  | Mxc_validate_managed_network
  | Mxc_encode_transport_env
  | Mxc_resolve_host_codex_home
  | Mxc_build_argv

let mxc_create_order =
  [ Mxc_unicode_policy_cwd; Mxc_validate_managed_network;
    Mxc_encode_transport_env; Mxc_resolve_host_codex_home;
    Mxc_build_argv ]

let mxc_command_args ~codex_home =
  codex_windows_mxc_arg1
  :: (match codex_home with Some home -> [ home ] | None -> [])

let mxc_default_child_env ~env_keys ~is_transport_key =
  List.for_all is_transport_key env_keys

(* run_main (helper entry, dispatched by arg1 before CLI
   parsing): off Windows prints "MXC sandbox execution requires
   Windows" and exits 1. On Windows: prepare failure exits
   1000001 with "MXC launcher: {err:#}" on stderr (also logged);
   native launch/wait failure after start exits 1 the same way
   -- waiting can fail after the child started, kept separate
   from launch failures; success exits with the child code.
   Spawn-failure diagnostic codes (spawn_exit_code): PSEC
   creation HRESULT_FROM_WIN32 keeps the Win32 number as
   1100000+n, other PSEC creation failure 1000006, backend
   unavailable 1000002, policy validation 1000003, malformed
   request 1000004, anything else 1000005. A child can return
   any i32, so these are diagnostic only. *)
let mxc_requires_windows_message = P.mxc_requires_windows_message
let mxc_prepare_exit_code = 1_000_001
let mxc_launch_wait_exit_code = 1

let mxc_launcher_error_line err =
  Printf.sprintf "MXC launcher: %s" err

type mxc_spawn_error_kind =
  | Mxc_err_psec_create_win32 of int
  | Mxc_err_psec_create_other
  | Mxc_err_backend_unavailable
  | Mxc_err_policy_validation
  | Mxc_err_malformed_request
  | Mxc_err_other

let mxc_spawn_exit_code = function
  | Mxc_err_psec_create_win32 n -> 1_100_000 + n
  | Mxc_err_psec_create_other -> 1_000_006
  | Mxc_err_backend_unavailable -> 1_000_002
  | Mxc_err_policy_validation -> 1_000_003
  | Mxc_err_malformed_request -> 1_000_004
  | Mxc_err_other -> 1_000_005

(* PSEC native_code shape: "0x8007" + exactly 4 hex digits. *)
let mxc_psec_win32_of_native_code code =
  let prefix = "0x8007" in
  if
    String.length code = String.length prefix + 4
    && String.sub code 0 (String.length prefix) = prefix
  then
    let hex = String.sub code (String.length prefix) 4 in
    match int_of_string_opt ("0x" ^ hex) with
    | Some n when n <= 0xffff -> Some n
    | _ -> None
  else None

(* ================================================================= *)
(* 12. Platform spawn full pipeline, per backend                     *)
(*    transform (section 3) -> WrappedSandboxCommand exit           *)
(*    (section 4) -> spawn_process arm (section 5) -> enforcement   *)
(*    point. This is the end-to-end live wiring table.              *)
(* ================================================================= *)

type enforcement_point =
  | Enforce_none (* native launch *)
  | Enforce_in_argv (* seatbelt / linux helper / MXC helper / wrapper *)
  | Enforce_native_session (* windows restricted-token session *)
  | Enforce_elsewhere (* off-Windows token passthrough *)

type pipeline_row = {
  pipeline_backend : M.sandbox_type;
  pipeline_prepare : string;
  pipeline_spawn_arm : string;
  pipeline_enforcement : enforcement_point;
  pipeline_direct_command_allowed : bool;
  pipeline_snapshot_allowed : bool;
}

let platform_spawn_pipeline =
  [ { pipeline_backend = M.None_type;
      pipeline_prepare = "early return, argv untouched";
      pipeline_spawn_arm = "pty / pipe / pipe-no-stdin";
      pipeline_enforcement = Enforce_none;
      pipeline_direct_command_allowed = true;
      pipeline_snapshot_allowed = true };
    { pipeline_backend = M.Macos_seatbelt;
      pipeline_prepare =
        "Seatbelt::prepare rewrites argv to /usr/bin/sandbox-exec";
      pipeline_spawn_arm = "pty / pipe / pipe-no-stdin (plain)";
      pipeline_enforcement = Enforce_in_argv;
      pipeline_direct_command_allowed = true;
      pipeline_snapshot_allowed = true };
    { pipeline_backend = M.Linux_seccomp;
      pipeline_prepare =
        "Linux::prepare rewrites argv to codex-linux-sandbox helper";
      pipeline_spawn_arm = "pty / pipe / pipe-no-stdin (plain)";
      pipeline_enforcement = Enforce_in_argv;
      pipeline_direct_command_allowed = true;
      pipeline_snapshot_allowed = true };
    { pipeline_backend = M.Windows_mxc;
      pipeline_prepare =
        "Mxc::prepare rewrites argv to codex exe + MXC arg1, \
         payload in launcher env";
      pipeline_spawn_arm = "pty / pipe / pipe-no-stdin (plain)";
      pipeline_enforcement = Enforce_in_argv;
      pipeline_direct_command_allowed = true;
      pipeline_snapshot_allowed = false };
    { pipeline_backend = M.Windows_restricted_token;
      pipeline_prepare =
        "WindowsToken::prepare stores session (or wraps fs \
         helper into wrapper argv, sandbox reset to None)";
      pipeline_spawn_arm =
        "native session via spawn_windows_sandbox_session_for_level";
      pipeline_enforcement = Enforce_native_session;
      pipeline_direct_command_allowed = false;
      pipeline_snapshot_allowed = false } ]

(* Where each backend's helper stage re-enters this same binary:
   linux helper by argv0 alias (or inner-exe-fd), MXC and the
   windows wrapper by argv1, seatbelt never (sandbox-exec is
   the system binary), native session never (in-process). *)
let helper_reentry_arm = function
  | M.None_type -> None
  | M.Macos_seatbelt -> None
  | M.Linux_seccomp -> Some Arm_linux_sandbox
  | M.Windows_mxc -> Some Arm_windows_mxc
  | M.Windows_restricted_token -> Some Arm_windows_sandbox_wrapper

(* P2 registration cross-check: the round-7 table in
   Codex_helper_stage_order carries seatbelt/windows/MXC stage
   rows; this module adds their live spawn arms above. *)
let p2_registration_count = List.length H.p2_registrations

(* ================================================================= *)
(* 13. Per-upstream-module tick list for this round                  *)
(* ================================================================= *)

type module_tick = {
  tick_upstream : string;
  tick_status : string; (* transcribed | semantics-only | registered *)
  tick_where : string;
}

let round8_ticks =
  [ { tick_upstream = "arg0/src/lib.rs";
      tick_status = "semantics-only";
      tick_where =
        "section 1: dispatch order table for bin/main (integrator \
         wires), classify_invocation, exit semantics" };
    { tick_upstream = "sandboxing/src/manager.rs";
      tick_status = "semantics-only";
      tick_where =
        "sections 2-3, 8: selection, transform first-failure \
         order, error Display/source/cfg, fs-helper wrap order, \
         setup-env allowlist" };
    { tick_upstream = "sandboxing/src/launch.rs";
      tick_status = "semantics-only";
      tick_where =
        "section 4: spawn/into_* refusal order, snapshot gate" };
    { tick_upstream = "sandboxing/src/spawn.rs";
      tick_status = "semantics-only";
      tick_where =
        "section 5 over Codex_platform_spawn.spawn_plan_of_request" };
    { tick_upstream = "sandboxing/src/seatbelt.rs (prepare)";
      tick_status = "semantics-only (OCCX-057)";
      tick_where =
        "section 6; profile assembly in Codex_seatbelt_windows" };
    { tick_upstream = "sandboxing/src/windows.rs (prepare)";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 7 three-branch decision" };
    { tick_upstream = "sandboxing/src/windows_mxc.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 11 prepare/metrics/first-report" };
    { tick_upstream = "mxc-sandbox/src/lib.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where =
        "section 11 create/run_main/exit-code semantics; native \
         PSEC launch registered, never run here" };
    { tick_upstream = "windows-sandbox-rs/src/wrapper.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where =
        "section 9 argv build order, parse error order, main \
         runtime/exit semantics" };
    { tick_upstream = "windows-sandbox-rs/src/unified_exec/mod.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where =
        "section 10 elevated/legacy refusal order; backend \
         mechanics in Codex_platform_spawn/Codex_spawn_exec" };
    { tick_upstream =
        "windows-sandbox-rs/src/launch_environment.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 9 threshold + ARG spelling" };
    { tick_upstream = "bin/main helper dispatch";
      tick_status = "registered (integrator)";
      tick_where =
        "section 1 bin_main_wiring_table: only linux helper arm \
         present today, remaining arms in listed order" } ]

(* Remaining long tail after this round (registered, not
   transcribed as live execution): host execution of every arm
   above on its platform (seatbelt spawn on macOS OCCX-057,
   restricted-token/elevated/MXC session spawn on Windows
   OCCX-058), bin/main wiring of the section-1 table,
   windows-sandbox setup/ACL/token/desktop mechanics behind
   the unified-exec backends, MXC native/policy/transport
   internals behind create_command_args/run_main, and arg0
   PATH-alias filesystem mechanics (tempdir/lock/janitor)
   behind prepare_path_env_var_with_aliases. *)
let round8_longtail =
  [ "macOS seatbelt live spawn (OCCX-057)";
    "Windows restricted-token/elevated/MXC live spawn (OCCX-058)";
    "bin/main section-1 wiring (integrator)";
    "windows-sandbox setup/ACL/token/desktop host mechanics";
    "mxc-sandbox native/policy/transport internals";
    "arg0 PATH-alias filesystem mechanics" ]
