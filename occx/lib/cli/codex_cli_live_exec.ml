(* Live execution wiring semantics, cli side (round 8).
   Upstream baseline 52baeae.  This module is the executable step
   order behind the presentation tables of codex_cli_bundle_update
   and codex_cli_feedback_bundle: every pipeline below is a real
   driver over an injected effect record, so the integrator binds
   HTTP/process/socket/store bodies (owning tracks) without
   re-deciding order, guards, retry, cancellation or error
   precedence.  No network/process is touched by this module
   itself except the tar unpacker, which writes to a caller-owned
   staging directory exactly as upstream does.  Nothing here was
   run against a live backend (12h hard rule to 2026-12-24
   07:36 CST); order/wording is 1:1 transcription.

   Upstream sources, per section:
   1. Helper (arg0 role) dispatch: arg0/src/lib.rs
      (arg0_dispatch / arg0_dispatch_or_else / build_runtime /
      run_main_with_arg0_guard), arg0/src/linux_startup_env.rs,
      cli/src/main.rs main() + the --codex-run-as-sandbox-launcher
      arm inside arg0_dispatch_or_else's closure,
      cli/src/shared_sandbox_launcher.rs (entry contract only).
   2. Installer fetch + run: app-server-daemon/src/update_loop.rs
      (fetch_installer_script, InstallerHttp, run_installer_script,
      cancel_installer), backend/windows.rs installer_job contract.
   3. Update pipeline: update_loop.rs (CliUpdate::pending/allowed/
      run/run_with_http, request_manual_update,
      request_background_update_check, run/run_with_http scheduled
      loop, update_once, release_selection_unstable,
      selected_release, adopt_managed_updater/reexec),
      manual_update.rs (request/handle_request/run/unsupported),
      migration.rs, cli/src/main.rs run_update_command /
      update_cli_and_daemon / run_update_action / handle_app_exit,
      cli/src/daemon_install.rs confirm_install.
   4. Prepare/install pipeline: app-server-daemon/src/
      prepare_install.rs (prepare/update_from_cli/
      prepare_from_package/package_tree/validate_package/
      platform_target/stable_version), install_lock.rs
      (acquire_install_lock), release_pruning.rs (record/prune
      call sites), managed_install.rs (probe contracts).
   5. Bundle pipeline: plugin-materialization/src/remote_bundle.rs
      (validate/download/verify/stage/install/checkout),
      plugin_bundle_archive.rs (pack/unpack/npm),
      error_subtype.rs, store.rs replace/cleanup contracts,
      cli/src/plugin_cmd.rs add routing (order only).
   6. Tar unpack to filesystem: plugin_bundle_archive.rs
      unpack_plugin_bundle_tar_gz / unpack_plugin_bundle_tar /
      checked_tar_output_path / enforce_total_extracted_size,
      over the tar crate's ustar/GNU-longname/pax entry stream
      and flate2 GzDecoder (gzip bytes enter decompressed or via
      the injected inflater; the DEFLATE codec is the protocol
      track's, round 7).

   Reuse (ococ): checked lib/cli.ml, lib/json.ml, lib/blob_store.ml
   (mkdir_p/publish staging), lib/fs_util.ml, lib/platform.ml,
   sqrequest/ (Bun-shaped gateway transport) and lib/catalog_fetch.ml
   -- all carry opencode/Bun names or semantics, none has codex
   installer/arg0/bundle order or wording; per the lion criterion
   nothing is carried verbatim and the drivers below are fresh
   transcription.  In-library reuse: Codex_arg0.decide /
   scrub_keys / alias layout, Codex_cli_bundle_update installer
   env/messages/status tables, Codex_cli_feedback_bundle bundle
   limits + verification taxonomy. *)

module Arg0 = Codex_arg0
module Bundle_update = Codex_cli_bundle_update
module Feedback_bundle = Codex_cli_feedback_bundle

(* ================================================================= *)
(* 1. Helper dispatch (arg0 role) execution order                    *)
(* ================================================================= *)

(* cli/src/main.rs main(): build-info initialisation, then the
   resume token is copied out of the environment and the
   remote-control-disabled flag taken, BEFORE arg0_dispatch_or_else
   scrubs anything.  The token copy is the only retention; helpers
   never see either variable (arg0_dispatch scrubs both, in place
   on Linux, then removes them, before even the Linux spawn
   helper starts). *)
let sandbox_launcher_arg1 = "--codex-run-as-sandbox-launcher"
let sandbox_launcher_extra_args_error =
  "--codex-run-as-sandbox-launcher does not accept additional arguments"

let main_thread_name = "codex-main"
let main_thread_stack_size_bytes = Arg0.thread_stack_size_bytes

type helper_role =
  | Role_linux_sandbox (* arg0 codex-linux-sandbox / inner-exe-fd *)
  | Role_apply_patch_arg0 (* arg0 apply_patch | applypatch *)
  | Role_windows_mxc (* argv1 --__codex-windows-mxc *)
  | Role_arg0_exec_helper (* argv1, unix cfg only *)
  | Role_fs_helper (* argv1 --codex-run-as-fs-helper *)
  | Role_windows_sandbox (* argv1, windows cfg only *)
  | Role_apply_patch_arg1 of string option
  | Role_sandbox_launcher (* argv1, linux/macos, inside main_fn *)
  | Role_main

(* Role resolution in upstream order.  Two distinct layers:
   arg0_dispatch (pre-runtime, pre-thread) decides every role
   except the sandbox launcher, which cli/src/main.rs checks
   inside the arg0_dispatch_or_else closure -- i.e. AFTER dotenv,
   PATH aliases, current_exe capture, bwrap sealing and runtime
   construction, and only on linux/macos.  A sandbox-launcher
   argv1 therefore still pays the full main startup, and an
   arg0/argv1 helper role wins over it when both could match
   (exe_name checks precede argv1 checks; the launcher check is
   last).  cfg-removed arms fall through exactly as upstream:
   arg0-exec-helper on windows and windows-sandbox off windows
   are not roles at all, the marker becomes an ordinary argv1
   for the CLI parser. *)
let resolve_helper_role ~os ~argv0 ~args =
  match Arg0.decide ~argv0 ~args with
  | Arg0.Linux_sandbox -> Role_linux_sandbox
  | Arg0.Apply_patch_main -> Role_apply_patch_arg0
  | Arg0.Windows_mxc -> Role_windows_mxc
  | Arg0.Arg0_exec_helper ->
      if os = "windows" then Role_main else Role_arg0_exec_helper
  | Arg0.Fs_helper -> Role_fs_helper
  | Arg0.Windows_sandbox_wrapper ->
      if os = "windows" then Role_windows_sandbox else Role_main
  | Arg0.Apply_patch_arg1 patch -> Role_apply_patch_arg1 patch
  | Arg0.Main -> (
      match args with
      | argv1 :: _
        when argv1 = sandbox_launcher_arg1
             && (os = "linux" || os = "macos") ->
          Role_sandbox_launcher
      | _ -> Role_main)

(* Whether the role is entered before any thread/runtime exists
   (arg0_dispatch) or inside the runtime closure (launcher/main).
   Helper mains upstream never return (process exit inside);
   the driver below models them as returning an exit code. *)
let role_is_pre_runtime = function
  | Role_sandbox_launcher | Role_main -> false
  | Role_linux_sandbox | Role_apply_patch_arg0 | Role_windows_mxc
  | Role_arg0_exec_helper | Role_fs_helper | Role_windows_sandbox
  | Role_apply_patch_arg1 _ ->
      true

type startup_effects = {
  (* cli/src/main.rs prologue, in order *)
  initialize_build_info : unit -> unit;
  take_resume_token : unit -> string option;
  take_remote_control_disabled : unit -> bool;
  (* arg0_dispatch prologue *)
  scrub_and_remove : string -> unit;
      (* per key: linux in-place scrub, then remove_var *)
  init_spawn_helper : unit -> unit;
      (* linux only: codex_utils_pty::init_spawn_helper(args_os) *)
  run_helper : helper_role -> int;
      (* the helper main for a pre-runtime role; never returns
         upstream, exit code here *)
  apply_patch_arg : string -> (unit, string) result;
      (* --codex-run-as-apply-patch body, see apply_patch_arg1_steps *)
  load_dotenv : unit -> unit;
  prepare_path_aliases : unit -> (Arg0.dispatch_paths * string) option;
      (* prepare_path_env_var_with_aliases: package PATH dir first,
         aliases prepared against it; on failure warn + proceed
         with the package PATH (None = no guard, PATH may still
         be updated by the package dir -- modelled by the caller
         returning the guard paths only on success) *)
  set_path_env : string -> unit;
  current_exe : unit -> string option;
  seal_bundled_bwrap : string -> bool;
      (* linux: prepare_bundled_bwrap(current_exe) *)
  register_self_helper : string -> string option -> bool -> unit;
      (* linux: register_self_helper(exe, alias, seal_bwrap) *)
  spawn_main_thread : (unit -> (unit, string) result) -> (unit, string) result;
      (* thread "codex-main", THREAD_STACK_SIZE_BYTES stack;
         join: Ok result forwarded, panic payload resume_unwind *)
  build_runtime : unit -> (unit, string) result;
      (* multi-thread Tokio runtime, enable_all, worker stack =
         THREAD_STACK_SIZE_BYTES; built INSIDE the spawned thread *)
  run_sandbox_launcher : string option -> (unit, string) result;
      (* shared_sandbox_launcher::run(codex_linux_sandbox_exe) *)
  dispatch_cli : Arg0.dispatch_paths -> bool -> string option -> (unit, string) result;
      (* dispatch_cli(arg0_paths, remote_control_disabled, token);
         a returned TUI future is awaited after dispatch returns *)
  drop_path_guard : unit -> unit;
      (* Arg0PathEntryGuard drop after main_fn completes: lock
         file closed before temp dir removal (field order) *)
}

type startup_outcome =
  | Startup_helper_exited of int
  | Startup_main_done of (unit, string) result
  | Startup_launcher_done of (unit, string) result
  | Startup_error of string (* anyhow Err from main: exit 1 *)

(* --codex-run-as-apply-patch PATCH sub-order (arg0/src/lib.rs):
   PATCH must be present and UTF-8 (else the Error line on stderr,
   exit 1); cwd resolution failure exits 1 silently; current-thread
   runtime build failure exits 1 silently; apply_patch Ok -> 0,
   Err -> 1 (the patch body itself prints diagnostics).  Extra
   argv after PATCH is ignored upstream (only args.next() read). *)
type apply_patch_arg1_step =
  | Patch_arg_present
  | Patch_cwd_resolved
  | Patch_runtime_built
  | Patch_applied

let apply_patch_arg1_exit ~patch ~cwd_ok ~runtime_ok ~apply =
  match patch with
  | None -> (1, Some Arg0.apply_patch_arg1_missing_error, [])
  | Some patch ->
      if not cwd_ok then (1, None, [ Patch_arg_present ])
      else if not runtime_ok then
        (1, None, [ Patch_arg_present; Patch_cwd_resolved ])
      else
        let steps =
          [ Patch_arg_present; Patch_cwd_resolved; Patch_runtime_built ]
        in
        (match apply patch with
        | Ok () -> (0, None, steps @ [ Patch_applied ])
        | Error _ -> (1, None, steps @ [ Patch_applied ]))

(* The full startup driver.  Returns the outcome plus the ordered
   step trace (step names are the upstream function/phase names;
   the integrator's differential harness compares traces, the
   binary itself prints nothing extra). *)
let run_startup ~os ~argv0 ~args effects =
  let trace = ref [] in
  let step name = trace := name :: !trace in
  let finish outcome = (outcome, List.rev !trace) in
  step "initialize_build_info";
  effects.initialize_build_info ();
  step "take_resume_token";
  let resume_token = effects.take_resume_token () in
  step "take_remote_control_disabled";
  let remote_control_disabled = effects.take_remote_control_disabled () in
  (* arg0_dispatch: scrub both keys, in declaration order, each
     scrubbed in place (linux) before removal, all before the
     spawn helper or any helper main. *)
  List.iter
    (fun key ->
      step ("scrub_and_remove:" ^ key);
      effects.scrub_and_remove key)
    Arg0.scrub_keys;
  if os = "linux" then (
    step "init_spawn_helper";
    effects.init_spawn_helper ());
  let role = resolve_helper_role ~os ~argv0 ~args in
  if role_is_pre_runtime role then (
    step "run_helper";
    match role with
    | Role_apply_patch_arg1 patch ->
        let code, _err_line, _steps =
          apply_patch_arg1_exit ~patch ~cwd_ok:true ~runtime_ok:true
            ~apply:effects.apply_patch_arg
        in
        finish (Startup_helper_exited code)
    | _ -> finish (Startup_helper_exited (effects.run_helper role)))
  else (
    (* Main/launcher path: dotenv first (env mutation is not
       thread-safe), then PATH aliases, then set PATH if updated. *)
    step "load_dotenv";
    effects.load_dotenv ();
    step "prepare_path_aliases";
    let guard_paths, updated_path =
      match effects.prepare_path_aliases () with
      | Some (paths, path) -> (Some paths, Some path)
      | None -> (None, None)
    in
    (match updated_path with
    | Some path ->
        step "set_path_env";
        effects.set_path_env path
    | None -> ());
    step "current_exe";
    let current_exe = effects.current_exe () in
    (if os = "linux" then
       match current_exe with
      | Some exe ->
          step "seal_bundled_bwrap";
          let seal = effects.seal_bundled_bwrap exe in
          step "register_self_helper";
          let alias =
            Arg0.linux_sandbox_exe_path
              (Option.value guard_paths ~default:Arg0.empty_dispatch_paths)
              ~current_exe:None
          in
          effects.register_self_helper exe alias seal
       | None -> ());
    (* Spawn codex-main; runtime built inside it; guard kept alive
       across main_fn and dropped after, inside the runtime. *)
    step "spawn_main_thread";
    let paths =
      {
        Arg0.codex_self_exe = current_exe;
        codex_linux_sandbox_exe =
          (if os = "linux" then
             Arg0.linux_sandbox_exe_path
               (Option.value guard_paths
                  ~default:Arg0.empty_dispatch_paths)
               ~current_exe
           else None);
        main_execve_wrapper_exe = None;
      }
    in
    let in_thread () =
      step "build_runtime";
      match effects.build_runtime () with
      | Error err -> Error err
      | Ok () ->
          let result =
            match role with
            | Role_sandbox_launcher ->
                if List.length args <> 1 then
                  Error sandbox_launcher_extra_args_error
                else (
                  step "run_sandbox_launcher";
                  effects.run_sandbox_launcher
                    paths.Arg0.codex_linux_sandbox_exe)
            | _ ->
                step "dispatch_cli";
                effects.dispatch_cli paths remote_control_disabled
                  resume_token
          in
          step "drop_path_guard";
          effects.drop_path_guard ();
          result
    in
    match effects.spawn_main_thread in_thread with
    | Error err -> finish (Startup_error err)
    | Ok () ->
        (* spawn_main_thread ran the body; its result was threaded
           through the effect in this model, so a body error is
           reported by the effect raising/returning Error above.
           Reaching here means Ok. *)
        finish
          (match role with
          | Role_sandbox_launcher -> Startup_launcher_done (Ok ())
          | _ -> Startup_main_done (Ok ())))

(* Arg0DispatchPaths construction (run_main_with_arg0_guard):
   self exe is current_exe (may be None), linux sandbox exe is
   the alias when the guard exists else current_exe, and only on
   linux; the retired wrapper path is always None. *)
let dispatch_paths_of ~os ~guard_paths ~current_exe =
  {
    Arg0.codex_self_exe = current_exe;
    codex_linux_sandbox_exe =
      (if os = "linux" then
         Arg0.linux_sandbox_exe_path
           (Option.value guard_paths ~default:Arg0.empty_dispatch_paths)
           ~current_exe
       else None);
    main_execve_wrapper_exe = None;
  }

(* prepare_path_env_var_with_aliases decision: package PATH dir is
   computed from the install context first; aliases are prepared
   against package_path.or(existing); success installs the alias
   PATH; failure warns (aliases_warning) and falls back to the
   package PATH alone (which may still update PATH). *)
type path_alias_outcome =
  | Aliases_ready of Arg0.dispatch_paths * string
  | Aliases_failed of string option (* fallback PATH to install *)

let prepare_path_decision ~package_path ~existing_path ~prepare =
  let path_for_aliases =
    match package_path with Some _ -> package_path | None -> existing_path
  in
  match prepare path_for_aliases with
  | Ok (paths, updated) -> Aliases_ready (paths, updated)
  | Error err ->
      prerr_endline (Arg0.aliases_warning err);
      Aliases_failed package_path

(* ================================================================= *)
(* 2. Installer fetch + run execution order                          *)
(* ================================================================= *)

(* InstallerHttp boundary (update_loop.rs): GET the install URL,
   exact bytes on a success status, status only (body NOT
   buffered) otherwise.  Transport failure contexts "failed to
   fetch standalone Codex updater"; body-read failure "failed to
   read standalone Codex updater"; non-success bails
   installer_fetch_status_message.  The client pool is built
   without request logging, route class Other. *)
type installer_http_response =
  | Http_success of string (* exact body bytes *)
  | Http_unsuccessful of int (* status; body never read *)

type installer_http_effects = {
  http_get : string -> (installer_http_response, string) result;
      (* Error carries the already-contextualised transport or
         body-read message, in upstream precedence: send error
         first, status check second, body read last *)
}

let installer_url ~os =
  if os = "windows" then Bundle_update.installer_url_windows
  else Bundle_update.installer_url_unix

let fetch_installer_script ~os effects =
  match effects.http_get (installer_url ~os) with
  | Error err -> Error err
  | Ok (Http_success body) -> Ok body
  | Ok (Http_unsuccessful status) ->
      Error (Bundle_update.installer_fetch_status_message status)

let installer_fetch_contexts =
  [
    "failed to fetch standalone Codex updater";
    "failed to read standalone Codex updater";
  ]

(* Guard-substring checks on the fetched script, byte-window
   search (not line-based): the mode guard must appear, and for a
   daemon-owned package root (ends in app-server-daemon) the
   daemon-only guard must appear too.  Order: mode guard first. *)
let script_contains script needle =
  let n = String.length needle and h = String.length script in
  let rec go i = i + n <= h && (String.sub script i n = needle || go (i + 1)) in
  n = 0 || go 0

let check_installer_guards ~script ~guard ~daemon_owned_root =
  if not (script_contains script guard) then
    Error (Bundle_update.installer_guard_missing_message guard)
  else if
    daemon_owned_root
    && not (script_contains script Bundle_update.installer_daemon_only_guard)
  then Error Bundle_update.installer_daemon_only_missing_message
  else Ok ()

(* Stderr tail ring (run_installer_script): capacity exactly
   INSTALLER_STDERR_TAIL_BYTES, fed in 4096-byte reads; a read at
   least capacity-sized replaces the whole tail with its last
   capacity bytes, a smaller read drains just enough from the
   front.  Modelled as a real buffer so chunking semantics are
   testable without a child process. *)
type stderr_tail = { mutable tail : string }

let stderr_tail_create () = { tail = "" }

let stderr_tail_push tail chunk =
  let cap = Bundle_update.installer_stderr_tail_bytes in
  let read = String.length chunk in
  if read >= cap then
    tail.tail <- String.sub chunk (read - cap) cap
  else
    let retained = cap - read in
    let current =
      if String.length tail.tail > retained then
        String.sub tail.tail
          (String.length tail.tail - retained)
          retained
      else tail.tail
    in
    tail.tail <- current ^ chunk

let stderr_tail_contents tail = tail.tail

(* Child-process plan for run_installer_script.  Unix: /bin/sh -s,
   own process group (process_group(0) => pgid = pid, the cancel
   path signals -pid).  Windows: PowerShell from
   %SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe
   (SystemRoot unset/relative bails before spawn), CREATE_NO_WINDOW,
   -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass,
   stdin read to end and Invoke-Expression, UTF-8 output encoding.
   Both: kill_on_drop, stdin piped, stdout null, stderr piped.
   The Cli trigger isolates cwd: fresh tempdir, Unix cwd "/" with
   TMPDIR = absolute tempdir (relative PATH entries resolve from
   /), other triggers inherit cwd. *)
type installer_child_plan = {
  program : string;
  argv : string list;
  process_group : bool;
  kill_on_drop : bool;
  stdin_piped : bool;
  stdout_null : bool;
  stderr_piped : bool;
  cwd : string option;
  env : (string * string) list;
}

let installer_child_plan ~os ~mode ~previous_release ~daemon_owned_root
    ~codex_home ~trigger_is_cli ~installer_tempdir ~system_root =
  let env =
    Bundle_update.installer_env ~mode ~previous_release
      ~daemon_owned_root ~codex_home
  in
  if os = "windows" then
    match system_root with
    | None -> Error "SystemRoot is not set"
    | Some root when not (String.length root > 0 && root.[0] = '\\'
                          || String.length root > 2 && root.[1] = ':') ->
        Error "SystemRoot must be absolute"
    | Some root ->
        Ok
          {
            program =
              root
              ^ "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe";
            argv =
              [
                "-NoLogo";
                "-NoProfile";
                "-NonInteractive";
                "-ExecutionPolicy";
                "Bypass";
                "-Command";
                "[Console]::OutputEncoding = \
                 [System.Text.UTF8Encoding]::new($false); try { \
                 Invoke-Expression ([Console]::In.ReadToEnd()) } \
                 catch { Write-Error $_; exit 1 }";
              ];
            process_group = false;
            kill_on_drop = true;
            stdin_piped = true;
            stdout_null = true;
            stderr_piped = true;
            cwd = (if trigger_is_cli then installer_tempdir else None);
            env;
          }
  else
    Ok
      {
        program = "/bin/sh";
        argv = [ "-s" ];
        process_group = true;
        kill_on_drop = true;
        stdin_piped = true;
        stdout_null = true;
        stderr_piped = true;
        cwd = (if trigger_is_cli then Some "/" else None);
        env =
          env
          @
          if trigger_is_cli then
            match installer_tempdir with
            | Some dir -> [ ("TMPDIR", dir) ]
            | None -> []
          else [];
      }

type installer_child_effects = {
  spawn : installer_child_plan -> (int, string) result;
      (* Ok pid; Error context "failed to invoke standalone
         Codex updater" already applied by the binder *)
  take_stderr : unit -> (unit, string) result;
      (* stderr handle must exist: "standalone Codex updater
         stderr was unavailable" *)
  start_stderr_drain : stderr_tail -> unit;
      (* spawn the 4096-byte read loop feeding the tail *)
  abort_stderr_drain : unit -> unit;
  drain_stderr_timeout : int -> unit;
      (* wait up to N secs for the drain task (failure path) *)
  installer_job : int -> (unit, string) result;
      (* windows only, after spawn + drain start, before stdin
         write: contain descendants in the updater job *)
  take_stdin : unit -> (unit, string) result;
      (* "standalone Codex updater stdin was unavailable" *)
  write_stdin : string -> [ `Written of (unit, string) result | `Cancelled ];
      (* unix: raced against terminate; windows: plain write.
         stdin is dropped (closed) immediately after, either way *)
  wait_child : unit -> [ `Exited of (string * bool, string) result | `Cancelled ];
      (* (status display, success); unix raced against terminate.
         Error context "failed to wait for standalone Codex
         updater" *)
  cancel_child : int -> unit;
      (* cancel_installer, see cancel_installer_steps *)
}

type installer_run_outcome =
  | Installer_continue (* exit success; stderr tail discarded *)
  | Installer_stopped (* cancellation; UpdateLoopControl::Stop *)
  | Installer_failed of string

(* run_installer_script order: build command+env, spawn, take
   stderr, start drain, (windows) installer job, take stdin,
   write script (raced with terminate on unix), close stdin,
   wait (raced on unix).  Write-cancel and wait-cancel both run
   cancel_installer and report Stop; write error aborts the
   drain and contexts "failed to pass standalone Codex updater
   to shell"; wait error aborts the drain.  Success aborts the
   drain WITHOUT waiting (tail dropped).  Failure waits up to
   1s for the drain, aborts, then bails with the trimmed tail. *)
let run_installer_script ~plan ~script ~os effects =
  match effects.spawn plan with
  | Error err -> Installer_failed err
  | Ok pid -> (
      match effects.take_stderr () with
      | Error err -> Installer_failed err
      | Ok () ->
          let tail = stderr_tail_create () in
          effects.start_stderr_drain tail;
          let job_result =
            if os = "windows" then effects.installer_job pid else Ok ()
          in
          match job_result with
          | Error err -> Installer_failed err
          | Ok () -> (
              match effects.take_stdin () with
              | Error err -> Installer_failed err
              | Ok () -> (
                  match effects.write_stdin script with
                  | `Cancelled ->
                      effects.cancel_child pid;
                      effects.abort_stderr_drain ();
                      Installer_stopped
                  | `Written (Error err) ->
                      effects.abort_stderr_drain ();
                      Installer_failed
                        ("failed to pass standalone Codex updater to \
                          shell: " ^ err)
                  | `Written (Ok ()) -> (
                      match effects.wait_child () with
                      | `Cancelled ->
                          effects.cancel_child pid;
                          Installer_stopped
                      | `Exited (Error err) ->
                          effects.abort_stderr_drain ();
                          Installer_failed
                            ("failed to wait for standalone Codex \
                              updater: " ^ err)
                      | `Exited (Ok (_status, true)) ->
                          effects.abort_stderr_drain ();
                          Installer_continue
                      | `Exited (Ok (status, false)) ->
                          effects.drain_stderr_timeout
                            Bundle_update.installer_stderr_drain_timeout_secs;
                          effects.abort_stderr_drain ();
                          Installer_failed
                            (Bundle_update.installer_exit_message ~status
                               ~stderr_tail:(stderr_tail_contents tail))))))

(* cancel_installer (unix): no pid (or pid not a pid_t) is a
   no-op.  SIGTERM the process GROUP first so the shell's
   EXIT/TERM trap releases the installer lock; sleep 2s; SIGKILL
   the group while the shell is still unreaped (pid cannot be
   reused under live descendants); remove install.lock.d only
   when its recorded owner pid is exactly this shell; reap. *)
type cancel_step =
  | Cancel_sigterm_group of int
  | Cancel_sleep_secs of int
  | Cancel_sigkill_group of int
  | Cancel_maybe_remove_lock_dir of string
  | Cancel_reap

let cancel_installer_steps ~pid ~package_root ~lock_owner_pid =
  match pid with
  | None -> []
  | Some pid ->
      [
        Cancel_sigterm_group (-pid);
        Cancel_sleep_secs Bundle_update.installer_cancel_grace_secs;
        Cancel_sigkill_group (-pid);
      ]
      @ (if lock_owner_pid = Some (string_of_int pid) then
           [ Cancel_maybe_remove_lock_dir (package_root ^ "/install.lock.d") ]
         else [])
      @ [ Cancel_reap ]

(* ================================================================= *)
(* 3. Update pipeline execution order                                *)
(* ================================================================= *)

type update_trigger =
  | Trigger_scheduled
  | Trigger_cli
  | Trigger_manual
  | Trigger_restore_production of string (* expected previous release *)

let trigger_is_scheduled = function Trigger_scheduled -> true | _ -> false

type restart_outcome =
  | Restart_restarted
  | Restart_already_current
  | Restart_not_running
  | Restart_busy
  | Restart_not_ready

type restart_mode = Restart_if_binary_or_version | Restart_if_version_only

type update_control = Control_continue | Control_stop

(* Daemon probes the pipeline drives, in call order.  Every probe
   is a classified result from the daemon track; this module owns
   sequencing, rechecks and error precedence only. *)
type daemon_effects = {
  ensure_allowed : update_trigger -> (unit, string) result;
      (* Cli: CliUpdate::allowed else CliUpdateSkipped ("daemon
         update skipped"); others: update_policy::ensure_allowed *)
  auto_update_enabled : unit -> (bool, string) result;
      (* UpdaterSettings::load; load error propagates in
         update_once, defaults true at loop startup *)
  release_selection_unstable : update_trigger -> (bool, string) result;
  selected_release : unit -> (string * string * string, string) result;
      (* (package_root, canonical release dir, release name) *)
  package_root_of_home : string -> string;
  fetch_script : unit -> [ `Fetched of (string, string) result | `Cancelled ];
      (* fetch raced against cancellation; diagnostics
         "installer_fetch" recorded either way *)
  run_script :
    script:string ->
    mode:Bundle_update.installer_mode ->
    previous_release:string ->
    package_root:string ->
    [ `Ran of (update_control, string) result | `Cancelled ];
      (* diagnostics "installer_run"; unix cancellation is
         inside run_installer_script (Stop), windows races here *)
  is_stable_standalone : unit -> (bool, string) result;
  resolved_managed_bin : unit -> (string, string) result;
  record_package_selected : string option -> string -> unit;
      (* diagnostics event: release name (best-effort) + trigger
         label scheduled|manual *)
  managed_identity_changed : string -> (bool, string) result;
      (* executable_identity(managed) != running updater identity *)
  try_restart :
    restart_mode -> string -> string -> (restart_outcome, string) result;
  cancelled : unit -> bool;
  sleep_ms : int -> [ `Slept | `Cancelled ];
}

let restart_retry_interval_ms = 50

(* release_selection_unstable: stable standalone, or a restore
   whose daemon supports manual update, is stable.  Otherwise a
   non-scheduled trigger bails "standalone install selection
   changed during the update"; scheduled reports unstable so the
   caller retries after the interval instead of exiting. *)
let release_selection_unstable_decision ~stable ~restore_supported ~trigger =
  if stable || (match trigger with Trigger_restore_production _ -> restore_supported | _ -> false)
  then Ok false
  else if trigger_is_scheduled trigger then Ok true
  else Error "standalone install selection changed during the update"

(* selected_release: home is settings_file's grandparent ("daemon
   settings path has no Codex home"), root is
   managed_install::package_root(home), release is canonicalize
   (root/current) (io error propagates bare), name is its file
   name ("managed release has no name"), lossy UTF-8. *)
let selected_release_steps =
  [
    "home = settings_file.parent.parent";
    "root = managed_install::package_root(home)";
    "release = canonicalize(root/current)";
    "name = release.file_name (lossy)";
  ]

let parent_of path =
  match String.rindex_opt path '/' with
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)
  | None -> None

let grandparent_of path =
  match parent_of path with Some p -> parent_of p | None -> None

let basename_of path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

let ends_with path suffix =
  let n = String.length suffix and h = String.length path in
  h >= n && String.sub path (h - n) n = suffix

(* update_once: the single-install pipeline.  Guard order is
   load-bearing and transcribed exactly:
   ensure_allowed -> scheduled settings gate (Stop) -> unstable
   gate (Continue, retry later) -> selected_release -> codex_home
   from package root grandparent -> restore expected-release
   check -> fetch (cancel => Stop) -> mode guard substring ->
   daemon-only guard substring -> ensure_allowed AGAIN ->
   scheduled settings gate AGAIN -> unstable gate AGAIN ->
   package root unchanged -> run installer (Stop propagates) ->
   non-scheduled must now be stable standalone -> unstable gate
   -> resolved managed bin -> package_selected diagnostic ->
   restart mode -> restart loop (cancel check, Busy sleeps 50ms
   raced with cancel, outcome table below). *)
let update_once ~trigger effects =
  let ( let* ) = Result.bind in
  let scheduled_gate () =
    if trigger_is_scheduled trigger then
      let* enabled = effects.auto_update_enabled () in
      Ok (if enabled then None else Some (Control_stop, None))
    else Ok None
  in
  let unstable_gate () =
    let* unstable = effects.release_selection_unstable trigger in
    Ok (if unstable then Some (Control_continue, None) else None)
  in
  let* () = effects.ensure_allowed trigger in
  match scheduled_gate () with
  | Error err -> Error err
  | Ok (Some outcome) -> Ok outcome
  | Ok None -> (
      match unstable_gate () with
      | Error err -> Error err
      | Ok (Some outcome) -> Ok outcome
      | Ok None ->
          let* package_root, _release_dir, previous_release =
            effects.selected_release ()
          in
          let* codex_home =
            match grandparent_of package_root with
            | Some home -> Ok home
            | None -> Error "daemon package root has no Codex home"
          in
          let* mode, guard =
            match trigger with
            | Trigger_restore_production expected ->
                if previous_release <> expected then
                  Error "daemon selection changed; retry the update"
                else
                  Ok
                    ( Bundle_update.Installer_restore,
                      "CODEX_INSTALL_IF_CURRENT" )
            | Trigger_scheduled | Trigger_cli | Trigger_manual ->
                Ok
                  ( Bundle_update.Installer_update,
                    "CODEX_INSTALL_IF_LATEST" )
          in
          match effects.fetch_script () with
          | `Cancelled -> Ok (Control_stop, None)
          | `Fetched (Error err) -> Error err
          | `Fetched (Ok script) ->
              let daemon_owned_root = ends_with package_root "app-server-daemon" in
              let* () =
                check_installer_guards ~script ~guard ~daemon_owned_root
              in
              let* () = effects.ensure_allowed trigger in
              match scheduled_gate () with
              | Error err -> Error err
              | Ok (Some outcome) -> Ok outcome
              | Ok None -> (
                  match unstable_gate () with
                  | Error err -> Error err
                  | Ok (Some outcome) -> Ok outcome
                  | Ok None ->
                      if effects.package_root_of_home codex_home <> package_root
                      then
                        Error
                          "daemon package root changed during the \
                           update; retry the command"
                      else
                        match
                          effects.run_script ~script ~mode
                            ~previous_release ~package_root
                        with
                        | `Cancelled -> Ok (Control_stop, None)
                        | `Ran (Error err) -> Error err
                        | `Ran (Ok Control_stop) -> Ok (Control_stop, None)
                        | `Ran (Ok Control_continue) ->
                            let* stable = effects.is_stable_standalone () in
                            if
                              (not (trigger_is_scheduled trigger))
                              && not stable
                            then
                              Error
                                "installer did not select a stable \
                                 latest release; retry the update"
                            else
                              match unstable_gate () with
                              | Error err -> Error err
                              | Ok (Some outcome) -> Ok outcome
                              | Ok None ->
                                  let* managed_bin =
                                    effects.resolved_managed_bin ()
                                  in
                                  let release_name =
                                    match effects.selected_release () with
                                    | Ok (_, _, name) -> Some name
                                    | Error _ -> None
                                  in
                                  effects.record_package_selected
                                    release_name
                                    (if trigger_is_scheduled trigger
                                     then "scheduled"
                                     else "manual");
                                  let* restart_mode =
                                    match trigger with
                                    | Trigger_cli | Trigger_manual
                                    | Trigger_restore_production _ ->
                                        Ok Restart_if_binary_or_version
                                    | Trigger_scheduled ->
                                        let* changed =
                                          effects.managed_identity_changed
                                            managed_bin
                                        in
                                        Ok
                                          (if changed then
                                             Restart_if_binary_or_version
                                           else Restart_if_version_only)
                                  in
                                  let rec restart_loop () =
                                    if effects.cancelled () then
                                      Ok (Control_stop, None)
                                    else
                                      let* outcome =
                                        effects.try_restart restart_mode
                                          managed_bin package_root
                                      in
                                      match outcome with
                                      | Restart_busy -> (
                                          match
                                            effects.sleep_ms
                                              restart_retry_interval_ms
                                          with
                                          | `Cancelled ->
                                              Ok (Control_stop, None)
                                          | `Slept -> restart_loop ())
                                      | Restart_restarted ->
                                          Ok
                                            ( Control_continue,
                                              Some Restart_restarted )
                                      | Restart_not_running ->
                                          Ok
                                            ( Control_continue,
                                              Some Restart_not_running )
                                      | Restart_already_current
                                        when restart_mode
                                             = Restart_if_binary_or_version
                                        ->
                                          let* stable =
                                            effects.is_stable_standalone ()
                                          in
                                          let* current_bin =
                                            effects.resolved_managed_bin ()
                                          in
                                          if
                                            stable
                                            && current_bin = managed_bin
                                          then
                                            Ok
                                              ( Control_continue,
                                                Some Restart_already_current )
                                          else
                                            Error
                                              "managed daemon changed \
                                               during the update; retry"
                                      | Restart_not_ready
                                        when trigger_is_scheduled trigger
                                             && restart_mode
                                                = Restart_if_binary_or_version
                                        ->
                                          Ok
                                            ( Control_continue,
                                              Some Restart_not_ready )
                                      | Restart_not_ready
                                      | Restart_already_current ->
                                          if
                                            not
                                              (trigger_is_scheduled trigger)
                                          then
                                            Error
                                              "managed daemon could not \
                                               restart; retry when it is \
                                               ready"
                                          else
                                            let* stable =
                                              effects.is_stable_standalone ()
                                            in
                                            Ok
                                              ( (if stable then
                                                   Control_continue
                                                 else Control_stop),
                                                None )
                                  in
                                  restart_loop ()))

(* CliUpdate::pending: daemon from environment; a NotFound io
   error means no daemon install at all (Ok None, silent); other
   errors propagate; allowed() gate; supported-platform check;
   windows elevated prints the skip line and returns None.
   allowed(): not stable standalone AND not a managed release is
   a silent false (no diagnostic); pinned/outside-stable,
   auto-update disabled and policy-disabled each emit the
   "Skipping the background server update because {reason}."
   diagnostic and return false. *)
type cli_update_pending_effects = {
  daemon_from_environment : unit -> (unit, [ `Not_found | `Other of string ]) result;
  is_stable_standalone : unit -> (bool, string) result;
  is_managed_release : unit -> (bool, string) result;
  auto_update_enabled : unit -> (bool, string) result;
  policy_allowed : unit -> (bool, string) result;
  diagnostic : string -> unit;
  ensure_supported_platform : unit -> (unit, string) result;
  is_elevated : unit -> (bool, string) result;
}

let cli_update_allowed effects =
  let ( let* ) = Result.bind in
  let* stable = effects.is_stable_standalone () in
  if not stable then
    let* managed = effects.is_managed_release () in
    if not managed then Ok false
    else (
      effects.diagnostic
        "Skipping the background server update because the installed \
         version is pinned or outside the stable channel.";
      Ok false)
  else
    let* enabled = effects.auto_update_enabled () in
    if not enabled then (
      effects.diagnostic
        "Skipping the background server update because automatic \
         updates are disabled.";
      Ok false)
    else
      let* allowed = effects.policy_allowed () in
      if not allowed then (
        effects.diagnostic
          "Skipping the background server update because managed \
           policy disables updates.";
        Ok false)
      else Ok true

let cli_update_pending ~os effects =
  let ( let* ) = Result.bind in
  match effects.daemon_from_environment () with
  | Error `Not_found -> Ok None
  | Error (`Other err) -> Error err
  | Ok () ->
      let* allowed = cli_update_allowed effects in
      if not allowed then Ok None
      else
        let* () = effects.ensure_supported_platform () in
        if os = "windows" then
          let* elevated = effects.is_elevated () in
          if elevated then (
            prerr_endline
              "Skipping the background server update. Run it from a \
               non-elevated terminal.";
            Ok None)
          else Ok (Some ())
        else Ok (Some ())

(* CliUpdate::run_with_http: legacy pid file routes to migration;
   otherwise, under the operation lock, the current installation
   must still be this daemon ("daemon installation changed during
   the update") and ensure_allowed(Cli) rechecked, lock dropped,
   then manual_update::run with foreground cancellation.  A
   CliUpdateSkipped error anywhere in run() is swallowed to
   Ok None; every other error propagates. *)
let cli_update_skipped_message = "daemon update skipped"

let cli_update_run_result = function
  | Error err when err = cli_update_skipped_message -> Ok None
  | Error err -> Error err
  | Ok output -> Ok (Some output)

(* update_cli_and_daemon (cli/src/main.rs): pending is captured
   BEFORE the CLI update runs (a standalone update can replace a
   legacy pin marker), but its error is only surfaced after; the
   three skip gates print their line and capture Ok None in
   priority workload-identity > access-token > exec-server-url.
   run_update_action runs next and its failure masks the pending
   error entirely.  Only then: pending error, "Updating the
   background server..." (stderr), config built without project
   context from root overrides, http factory, update.run, message
   to stdout.  The whole daemon half is wrapped in the retry
   context. *)
type daemon_skip_gate =
  | Skip_workload_identity
  | Skip_access_token
  | Skip_exec_server_url
  | Skip_none

let daemon_skip_gate ~workload_identity ~access_token_present
    ~exec_server_url_present =
  if workload_identity then Skip_workload_identity
  else if access_token_present then Skip_access_token
  else if exec_server_url_present then Skip_exec_server_url
  else Skip_none

let daemon_skip_line = function
  | Skip_workload_identity ->
      Some
        "Skipping the background server update because this shell \
         uses workload identity."
  | Skip_access_token ->
      Some
        "Skipping the background server update because \
         CODEX_ACCESS_TOKEN is set."
  | Skip_exec_server_url ->
      Some
        "Skipping the background server update because \
         CODEX_EXEC_SERVER_URL is set."
  | Skip_none -> None

let daemon_update_retry_context =
  "CLI update succeeded, but the background server update failed. \
   Run `codex app-server daemon update` or use `/daemon` in Codex \
   to retry. If the server failed to restart, run `codex \
   app-server daemon start`."

type update_command_effects = {
  capture_pending : unit -> (bool, string) result;
      (* Ok true = a CliUpdate is pending *)
  run_cli_update_action : unit -> (unit, string) result;
  build_config_and_factory : unit -> (unit, string) result;
  run_pending : unit -> (string option, string) result;
      (* Ok (Some message) prints message to stdout *)
  print_stdout : string -> unit;
  print_stderr : string -> unit;
}

let update_cli_and_daemon ~gate effects =
  (match daemon_skip_line gate with
  | Some line -> effects.print_stderr line
  | None -> ());
  let pending =
    match gate with
    | Skip_none -> effects.capture_pending ()
    | Skip_workload_identity | Skip_access_token | Skip_exec_server_url ->
        Ok false
  in
  match effects.run_cli_update_action () with
  | Error err -> Error err (* pending error masked *)
  | Ok () -> (
      let daemon_half =
        match pending with
        | Error err -> Error err
        | Ok false -> Ok ()
        | Ok true -> (
            effects.print_stderr "Updating the background server...";
            match effects.build_config_and_factory () with
            | Error err -> Error err
            | Ok () -> (
                match effects.run_pending () with
                | Error err -> Error err
                | Ok None -> Ok ()
                | Ok (Some message) ->
                    effects.print_stdout message;
                    Ok ()))
      in
      match daemon_half with
      | Ok () -> Ok ()
      | Error err -> Error (daemon_update_retry_context ^ ": " ^ err))

(* run_update_command: debug builds bail before anything;
   undetectable install method bails with the manual URL. *)
let update_command_gate ~debug_build ~action_detected =
  if debug_build then
    Error
      "`codex update` is not available in debug builds. Install a \
       release build of Codex to use this command."
  else if not action_detected then
    Error
      "Could not detect the Codex installation method. Please \
       update manually: https://developers.openai.com/codex/cli/"
  else Ok ()

(* run_update_action spawn order: Daemon(source) requires the
   launching CLI path ("Cannot locate the launching Codex CLI"),
   prints "Updating the local background server...", spawns it
   with the source args + telemetry handoff env =1 inheriting
   stdio/cwd, non-success bails "Daemon update failed with
   status {status}", then "Relaunch Codex to reconnect.".
   Package-manager actions print a blank line then
   "Updating Codex via `{cmd}`...", spawn from cwd "/" (unix,
   WSL-normalised cmd+args) or a fresh tempdir with an
   absolute-PATH-resolved command (windows; StandaloneWindows
   forces powershell.exe), non-success bails
   "`{cmd}` failed with status {status}", success prints the
   restart line.  Spawn io errors propagate bare. *)
type update_action_kind =
  | Action_daemon of string list (* source command_args *)
  | Action_package_manager of string * string list (* cmd, args *)

type update_action_effects = {
  spawn_status :
    program:string ->
    args:string list ->
    cwd:string option ->
    env:(string * string) list ->
    (string * bool, string) result;
  print_stdout : string -> unit;
  resolve_windows_command : string -> (string, string) result;
  make_tempdir : unit -> (string, string) result;
  normalize_wsl : string -> string;
}

let telemetry_handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"

let run_update_action ~os ~cli_executable ~action ~cmd_str effects =
  match action with
  | Action_daemon args -> (
      match cli_executable with
      | None -> Error "Cannot locate the launching Codex CLI"
      | Some executable ->
          effects.print_stdout "Updating the local background server...";
          match
            effects.spawn_status ~program:executable ~args ~cwd:None
              ~env:[ (telemetry_handoff_env, "1") ]
          with
          | Error err -> Error err
          | Ok (status, false) ->
              Error ("Daemon update failed with status " ^ status)
          | Ok (_, true) ->
              effects.print_stdout "Relaunch Codex to reconnect.";
              Ok ())
  | Action_package_manager (cmd, args) ->
      effects.print_stdout "";
      effects.print_stdout
        (Printf.sprintf "Updating Codex via `%s`..." cmd_str);
      let spawn =
        if os = "windows" then
          let cmd =
            if cmd_str = "powershell" then "powershell.exe" else cmd
          in
          match effects.resolve_windows_command cmd with
          | Error err -> Error err
          | Ok program -> (
              match effects.make_tempdir () with
              | Error err -> Error err
              | Ok dir ->
                  effects.spawn_status ~program ~args ~cwd:(Some dir)
                    ~env:[])
        else
          effects.spawn_status
            ~program:(effects.normalize_wsl cmd)
            ~args:(List.map effects.normalize_wsl args)
            ~cwd:(Some "/") ~env:[]
      in
      (match spawn with
      | Error err -> Error err
      | Ok (status, false) ->
          Error (Printf.sprintf "`%s` failed with status %s" cmd_str status)
      | Ok (_, true) ->
          effects.print_stdout
            "\n\xf0\x9f\x8e\x89 Update ran successfully! Please restart Codex.";
          Ok ())

(* handle_app_exit: fatal prints "ERROR: {message}" (stderr)
   first; daemon update action prints archive warnings instead
   of the exit messages; fatal flushes stdout and exits 1
   WITHOUT running the update action; otherwise the update
   action runs last and its error propagates. *)
type app_exit_decision = {
  fatal_line : string option;
  print_archive_warnings : bool;
  print_exit_messages : bool;
  exit_code : int option; (* Some 1 = process::exit(1) *)
  run_update : bool;
}

let handle_app_exit_decision ~fatal_message ~has_daemon_action
    ~has_update_action =
  let is_fatal = fatal_message <> None in
  {
    fatal_line =
      (match fatal_message with
      | Some message -> Some ("ERROR: " ^ message)
      | None -> None);
    print_archive_warnings = has_daemon_action;
    print_exit_messages = not has_daemon_action;
    exit_code = (if is_fatal then Some 1 else None);
    run_update = (not is_fatal) && has_update_action;
  }

(* manual_update::request socket protocol: 7-byte frames
   "update\n" / "check?\n" (same length so older workers discard
   unknown requests), response capped at 16 KiB read-to-end,
   JSON Result<UpdateOutput, String>.  Connect failure path:
   operation lock, reconnect attempt, unsupported gate (not
   supported, or unmanaged backend answering probe), stop the
   old updater, start a one-shot worker from current_exe with
   restore_release = selected release when not stable (None when
   stable), poll connect 50ms up to 30s ("timed out waiting for
   the daemon updater to accept a manual request").  Empty
   response (worker exited before answering): PermissionDenied
   transport error propagates immediately; otherwise a 30s
   replacement deadline is armed once, 50ms sleeps, reconnect;
   near the deadline (within 29s) a dead PID namespace resets to
   the normal startup path; past it bails "daemon updater
   disconnected before responding" / "timed out waiting for the
   replacement daemon updater".  An Unsupported answer while
   supported() means an older/scheduled updater answered: under
   the operation lock, if not stable, stop it and re-request
   (the replacement can authorise restoring the pin); if stable,
   the Unsupported output is returned as-is. *)
let manual_update_frame = "update\n"
let manual_check_frame = "check?\n"
let manual_max_response_bytes = 16 * 1024
let manual_poll_ms = 50
let manual_connect_timeout_secs = 30
let manual_replacement_timeout_secs = 30
let manual_handle_read_timeout_secs = 5

type manual_request_step =
  | Manual_connect
  | Manual_acquire_operation_lock
  | Manual_reconnect_under_lock
  | Manual_unsupported_gate
  | Manual_stop_old_updater
  | Manual_start_oneshot_worker
  | Manual_poll_connect
  | Manual_write_frame
  | Manual_read_response_capped
  | Manual_parse_response_json
  | Manual_replace_unsupported_updater
  | Manual_return_output

let manual_request_steps ~connect_ok ~supported ~stable =
  if connect_ok then
    [ Manual_connect; Manual_write_frame; Manual_read_response_capped;
      Manual_parse_response_json ]
    @ (if supported && not stable then
         [ Manual_replace_unsupported_updater; Manual_connect;
           Manual_write_frame; Manual_read_response_capped;
           Manual_parse_response_json; Manual_return_output ]
       else [ Manual_return_output ])
  else
    [ Manual_connect; Manual_acquire_operation_lock;
      Manual_reconnect_under_lock; Manual_unsupported_gate;
      Manual_stop_old_updater; Manual_start_oneshot_worker;
      Manual_poll_connect; Manual_write_frame;
      Manual_read_response_capped; Manual_parse_response_json;
      Manual_return_output ]

(* handle_request (updater side): windows non-elevated peer check
   first (failure = Unchanged, silent); read exactly 7 bytes
   within 5s (timeout/short = Unchanged); check frame => Check
   (advances initial delay only); anything but update frame =>
   Unchanged; restore_release is TAKEN (single-use authority)
   before running, trigger RestoreProduction vs Manual; result
   serialised as JSON Result (error = alternate-format chain);
   interrupted io error => Stop disposition AFTER attempting the
   write, and the write error is then ignored; otherwise write
   error propagates; Unsupported output => Unchanged (loop keeps
   its schedule), else Continue. *)
type request_disposition =
  | Disposition_check
  | Disposition_continue
  | Disposition_unchanged
  | Disposition_stop

let handle_request_decision ~frame ~read_ok ~peer_ok ~os =
  if os = "windows" && not peer_ok then Disposition_unchanged
  else if not read_ok then Disposition_unchanged
  else if frame = manual_check_frame then Disposition_check
  else if frame <> manual_update_frame then Disposition_unchanged
  else Disposition_continue (* run, then map outcome below *)

let handle_request_outcome_disposition ~interrupted ~unsupported =
  if interrupted then Disposition_stop
  else if unsupported then Disposition_unchanged
  else Disposition_continue

(* manual_update::run: settings, managed-running probe;
   unsupported when (not stable and not restore-with-support) or
   (unmanaged backend answers probe); snapshot previous release
   dir + executable identity BEFORE update_once; Stop control is
   an Interrupted io error; installed version probed from the
   new managed bin (error propagates); updated = release dir
   changed OR identity contents differ; running version is a
   best-effort probe (None on failure); message by restart
   outcome, any other outcome is unreachable upstream. *)
let manual_run_unsupported ~stable ~is_restore ~supported ~managed_running
    ~probe_ok =
  (not (stable || (is_restore && supported)))
  || ((not managed_running) && probe_ok)

let manual_updated ~previous_release_dir ~current_release_dir
    ~identity_same_contents =
  previous_release_dir <> current_release_dir || not identity_same_contents

let manual_restart_message = function
  | Restart_restarted ->
      Some
        "The managed installation is ready and the running daemon \
         was restarted. Active or queued work may have been \
         interrupted."
  | Restart_already_current ->
      Some
        "The managed installation and running daemon are already \
         current; the daemon was left running."
  | Restart_not_running ->
      Some
        "The managed installation is ready; no daemon was running \
         when the updater checked."
  | Restart_busy | Restart_not_ready -> None

let manual_unsupported_message =
  "This command requires a daemon package selected from its managed \
   releases directory."

(* request_manual_update routing: legacy pid file + supported
   routes to migration (Manual trigger); everything else goes
   through the socket request. *)
let manual_update_route ~legacy_pid_file ~supported =
  if legacy_pid_file && supported then `Migration else `Socket_request

(* migration::run order: operation lock held throughout;
   ensure_allowed; previous selection must be the standalone root
   and supported ("daemon selection changed; retry the update");
   dedicated root packages/app-server-daemon; running backend
   snapshot, unmanaged-probe => unsupported output; fetch
   (cancel => Interrupted); DEFER_SELECTION guard substring
   (legacy left unchanged); ensure_allowed again; "Preparing the
   daemon update in {root}..." stderr; run installer Migration
   mode against the dedicated root (Stop => Interrupted);
   install lock; .migration-current must canonicalise
   ("installer did not prepare a daemon package"), sit directly
   under root/releases and match auto-update-version
   ("installer did not prepare a latest-channel daemon package");
   binary version must prefix the release name ("prepared daemon
   version does not match its release"); binary must support
   pid-update-loop --check-package-ownership (else legacy left
   running); windows detached-launch check; ensure_allowed again;
   selection still previous; cancel check; cutover: stop legacy
   updater, recheck selection, discard pending recovery, stop
   running backend with grace, rename .migration-current ->
   current ("failed to select the new daemon package; retry the
   update"); cutover failure attempts legacy updater restore
   (warning only) and re-raises; start backend if it was running
   (migrated-but-could-not-start / not-ready contexts), ensure
   updater (warning only); Updated output, legacy package left
   unchanged. *)
type migration_step =
  | Mig_operation_lock
  | Mig_ensure_allowed
  | Mig_snapshot_previous
  | Mig_probe_unmanaged
  | Mig_fetch_installer
  | Mig_defer_guard
  | Mig_ensure_allowed_again
  | Mig_print_preparing
  | Mig_run_installer
  | Mig_install_lock
  | Mig_validate_prepared
  | Mig_validate_version_prefix
  | Mig_validate_daemon_command
  | Mig_ensure_allowed_final
  | Mig_recheck_selection
  | Mig_cancel_check
  | Mig_stop_legacy_updater
  | Mig_discard_pending_recovery
  | Mig_stop_backend_grace
  | Mig_rename_current
  | Mig_start_backend
  | Mig_wait_ready
  | Mig_ensure_updater

let migration_steps ~was_running =
  [
    Mig_operation_lock; Mig_ensure_allowed; Mig_snapshot_previous;
    Mig_probe_unmanaged; Mig_fetch_installer; Mig_defer_guard;
    Mig_ensure_allowed_again; Mig_print_preparing; Mig_run_installer;
    Mig_install_lock; Mig_validate_prepared; Mig_validate_version_prefix;
    Mig_validate_daemon_command; Mig_ensure_allowed_final;
    Mig_recheck_selection; Mig_cancel_check; Mig_stop_legacy_updater;
    Mig_discard_pending_recovery;
  ]
  @ (if was_running then [ Mig_stop_backend_grace ] else [])
  @ [ Mig_rename_current ]
  @ (if was_running then [ Mig_start_backend; Mig_wait_ready ] else [])
  @ [ Mig_ensure_updater ]

let migration_defer_guard = "CODEX_INSTALL_DEFER_SELECTION"

let migration_error_messages =
  [
    "daemon selection changed; retry the update";
    "package root has no Codex home";
    "the published installer does not support daemon migration yet; \
     the legacy installation was left unchanged";
    "installer did not prepare a daemon package";
    "prepared release has no name";
    "installer did not prepare a latest-channel daemon package";
    "prepared daemon version does not match its release";
    "the latest production release does not support daemon \
     migration yet; the legacy daemon was left running";
    "failed to select the new daemon package; retry the update";
    "daemon migrated but could not start; retry with `codex \
     app-server daemon start`";
    "daemon migrated but is not ready; retry with `codex app-server \
     daemon start`";
  ]

let migration_success_message =
  "The daemon was updated and moved to its dedicated package. The \
   legacy CLI package was left unchanged."

(* request_background_update_check loop: 30s deadline, operation
   lock per iteration (shutdown/deadline cancel silently, Ok);
   gates auto-update + stable + running backend (else Ok);
   launch updater at most once and only if not starting/running,
   never cancelling a launch mid-publication, deadline reset to
   30s after launch; send check frame (windows peer check);
   NotFound/ConnectionRefused drops the lock, sleeps with
   doubling backoff from START_POLL_INTERVAL capped at 1s, and
   retries; any other result returns (error propagates). *)
let background_check_deadline_secs = 30
let background_check_backoff_cap_ms = 1000

let background_check_next_delay_ms delay =
  min (delay * 2) background_check_backoff_cap_ms

let background_check_gate ~auto_update_enabled ~stable ~backend_running =
  auto_update_enabled && stable && backend_running

(* Scheduled updater loop (run_with_http) startup order: SIGTERM
   handler (unix, context "failed to install updater shutdown
   handler"); legacy identity promotion for both backends
   (linux/macos, failures ignored); windows ownership wait +
   updater job; private socket directory + bind (windows removes
   a stale socket file first); windows mark-ready; managed
   handoff need = resolved managed bin identity differs or any
   probe fails; auto-update setting defaults true on load error;
   initial delay 5min iff no restore pending, no handoff needed
   and auto-update on, else 15s.  Loop arms: terminate => Ok;
   accept => handle_request disposition table (Check advances
   initial delay only; Stop exits; error => Continue; then
   auto-update now off drains 100ms and exits next tick;
   Unchanged keeps schedule; else handoff pending + check now);
   timer => restore pending exits, policy gate (forbid exits,
   unavailable warns + 60s), settings gate (off exits, error
   60s), windows ownership, handoff adoption, update_once
   Scheduled (Continue+restart => handoff now; error is
   diagnostics only), next delay from settings interval with
   60s floor argument / load error 60s / disabled exits. *)
let scheduled_initial_delay ~restore_pending ~needs_handoff
    ~auto_update_enabled =
  if (not restore_pending) && (not needs_handoff) && auto_update_enabled
  then Bundle_update.scheduled_initial_delay_secs
  else Bundle_update.scheduled_handoff_delay_secs

type scheduled_timer_decision =
  | Timer_exit
  | Timer_retry_after_secs of int
  | Timer_adopt_handoff
  | Timer_update_once

let scheduled_timer_decision ~restore_pending ~policy ~settings
    ~manual_handoff_pending ~stable ~has_latest_marker =
  if restore_pending then Timer_exit
  else
    match policy with
    | `Forbidden -> Timer_exit
    | `Unavailable -> Timer_retry_after_secs 60
    | `Allowed -> (
        match settings with
        | `Disabled -> Timer_exit
        | `Load_error -> Timer_retry_after_secs 60
        | `Enabled ->
            if manual_handoff_pending then
              if not stable then
                if has_latest_marker then Timer_retry_after_secs 30
                else Timer_exit
              else Timer_adopt_handoff
            else Timer_update_once)

(* adopt_managed_updater: resolve managed bin; identity match =>
   Continue; managed binary without update-loop support => Stop;
   unix re-exec in place (app-server daemon pid-update-loop, cwd
   = update pid dir, exec failure contexts "failed to replace
   updater with managed Codex binary {path}"); windows drops the
   listener, replaces, and on failure waits for ownership,
   rebinds the socket and re-raises (never reopen while a
   successor may own the PID). *)
let adopt_decision ~identity_matches ~supports_update_loop =
  if identity_matches then `Continue
  else if not supports_update_loop then `Stop
  else `Replace

let reexec_updater_args = [ "app-server"; "daemon"; "pid-update-loop" ]

(* ================================================================= *)
(* 4. Prepare/install pipeline + install lock                        *)
(* ================================================================= *)

(* install_lock::acquire_install_lock: 30s deadline, 50ms poll.
   Unix tool probe via /bin/sh -c: macos prefers lockf, then
   flock; linux flock only; neither => mkdir-style directory
   lock install.lock.d published atomically as a symlink to a
   temp owner dir already containing pid + started_at (older
   installers delete empty lock dirs as stale), stale steal only
   when owner pid is dead (ESRCH) AND lock age >= 600s, timeout
   "timed out waiting for daemon installer lock {dir}", other
   errors context "failed to acquire daemon installer directory
   lock"; probe failure "failed to detect daemon installer lock
   tools".  File lock: install.lock create+write, no truncate,
   windows share_mode(0); lockf F_TLOCK / flock LOCK_EX|LOCK_NB;
   WouldBlock (windows also raw 32 / PermissionDenied) retries,
   other errors context "failed to acquire daemon installer
   lock", deadline "timed out waiting for daemon installer lock
   {file}".  Drop removes the directory symlink; the file lock
   releases by close. *)
type install_lock_kind =
  | Lock_lockf
  | Lock_flock
  | Lock_directory
  | Lock_windows_file

let install_lock_deadline_secs = 30
let install_lock_poll_ms = 50
let install_lock_stale_age_secs = 600

let install_lock_probe_command ~os =
  if os = "macos" then
    "if command -v lockf >/dev/null 2>&1; then exit 0; elif command \
     -v flock >/dev/null 2>&1; then exit 1; else exit 2; fi"
  else
    "if command -v flock >/dev/null 2>&1; then exit 1; else exit 2; fi"

let install_lock_kind_of_probe ~os code =
  if os = "windows" then Ok Lock_windows_file
  else
    match code with
    | Some 0 -> Ok Lock_lockf
    | Some 1 -> Ok Lock_flock
    | Some 2 -> Ok Lock_directory
    | _ -> Error "failed to detect daemon installer lock tools"

let install_lock_stale_steal ~owner_dead ~age_secs =
  owner_dead && age_secs >= install_lock_stale_age_secs

let install_lock_retryable ~os ~would_block ~raw_os_error ~permission_denied =
  would_block
  || (os = "windows" && (raw_os_error = Some 32 || permission_denied))

(* prepare_from_package guard order (Missing vs Replace):
   home/root derivation; managed bin must sit under previous
   root; Missing early-outs (foreign root, running backend,
   answering probe, existing current selection) all Ok(true)
   with NO changes; create root; root-unchanged recheck; backend
   snapshot + unmanaged-probe bail; selection snapshot
   (canonical, link target, installed flag); not-installed
   guards (backend must be stopped, dangling selection must be
   moved aside manually); Missing requires no link + not
   installed; source package required; CODEX_HOME outside source;
   manifest read+parse; platform target; entrypoint/target match
   (WinGet layout-1 root exe accepted on windows); validate
   source package; running identity snapshot; Replace confirms
   (cancel => Ok(false), nothing changed) / Missing diagnostics
   line; operation lock (Replace only; Missing caller holds it);
   policy+settings reload (Replace); install lock; root recheck;
   Missing already-installed race => Ok(true); selection and
   backend-running rechecks; stage .staging. tempdir in
   releases; package_tree copy+digest; source re-hash + manifest
   bytes + staged exe digest == running identity; WinGet
   canonicalisation; validate staged; binary version vs manifest
   (stable only); release name (stable+Missing
   {version}-{target}, else local-{digest}-{target}, alternate
   local-{blake3(name)}-{target} while a Replace release dir
   lacks its entrypoint); repair guards when not installed
   (policy, both PID namespaces stopped + no symlink pid files,
   selection+probe recheck); existing release must be non-symlink
   with identical tree digest (refuse overwrite) else rename
   stage into place (unix adds codex -> bin/codex alias symlink
   first); follows-latest computation; root/socket recheck;
   windows detached-launch; Replace+installed stop sequence
   (policy, stop updater, selection recheck, discard recovery
   warning-only, stop backend grace; failure restores updater
   warning-only); auto-update-version marker write/remove;
   current selection swing via temp symlink + rename (only when
   changed) + record_selection warning-only; start+wait backend
   if it was running; prune best-effort debug-only; Ok(true). *)
type install_mode = Install_missing | Install_replace

type prepare_step =
  | Prep_derive_roots
  | Prep_missing_early_out
  | Prep_create_root
  | Prep_backend_snapshot
  | Prep_selection_snapshot
  | Prep_source_required
  | Prep_manifest_parse
  | Prep_validate_source
  | Prep_running_identity
  | Prep_confirm_or_diagnostic
  | Prep_operation_lock
  | Prep_install_lock
  | Prep_recheck_selection
  | Prep_stage_tree
  | Prep_verify_staged_digest
  | Prep_validate_staged
  | Prep_release_name
  | Prep_repair_guards
  | Prep_publish_release
  | Prep_stop_running
  | Prep_marker
  | Prep_swing_current
  | Prep_record_selection
  | Prep_restart_backend
  | Prep_prune

let prepare_steps ~mode ~installed ~backend_running =
  [
    Prep_derive_roots; Prep_missing_early_out; Prep_create_root;
    Prep_backend_snapshot; Prep_selection_snapshot; Prep_source_required;
    Prep_manifest_parse; Prep_validate_source; Prep_running_identity;
    Prep_confirm_or_diagnostic;
  ]
  @ (match mode with Install_replace -> [ Prep_operation_lock ] | Install_missing -> [])
  @ [
      Prep_install_lock; Prep_recheck_selection; Prep_stage_tree;
      Prep_verify_staged_digest; Prep_validate_staged; Prep_release_name;
    ]
  @ (if installed then [] else [ Prep_repair_guards ])
  @ [ Prep_publish_release ]
  @ (match mode, installed with
     | Install_replace, true -> [ Prep_stop_running ]
     | _ -> [])
  @ [ Prep_marker; Prep_swing_current; Prep_record_selection ]
  @ (if backend_running then [ Prep_restart_backend ] else [])
  @ [ Prep_prune ]

let prepare_error_messages =
  [
    "daemon settings path has no Codex home";
    "daemon package location changed; retry the command";
    "app server is running but is not managed by codex app-server daemon";
    "stop the daemon with `codex app-server daemon stop` before \
     repairing its package";
    "daemon selection changed; retry the command";
    "this CLI has no complete local package; install a packaged \
     Codex CLI or use the standalone installer";
    "CODEX_HOME must be outside the source CLI package";
    "the CLI package does not match this platform or executable";
    "daemon selection changed while awaiting confirmation; retry \
     the command";
    "daemon running state changed while awaiting confirmation; \
     retry the command";
    "the CLI package changed while preparing the daemon or differs \
     from the running executable";
    "the CLI package version does not match its executable";
    "cannot verify daemon PID file";
    "the daemon or updater is starting or running; both must be \
     stopped before repairing the package";
    "daemon selection or socket ownership changed while preparing \
     its package; retry the command";
    "an existing daemon release has different contents; refusing \
     to overwrite it";
    "daemon package location or socket ownership changed while \
     preparing its package; retry the command";
    "daemon selection changed while preparing its package; retry \
     the command";
    "daemon package selected but could not start; retry with \
     `codex app-server daemon start`";
  ]

(* platform_target table; linux gnu/musl split by target_env. *)
let platform_target ~os ~arch ~gnu =
  match (os, arch) with
  | "macos", "aarch64" -> Ok "aarch64-apple-darwin"
  | "macos", "x86_64" -> Ok "x86_64-apple-darwin"
  | "linux", "aarch64" ->
      Ok (if gnu then "aarch64-unknown-linux-gnu" else "aarch64-unknown-linux-musl")
  | "linux", "x86_64" ->
      Ok (if gnu then "x86_64-unknown-linux-gnu" else "x86_64-unknown-linux-musl")
  | "windows", "aarch64" -> Ok "aarch64-pc-windows-msvc"
  | "windows", "x86_64" -> Ok "x86_64-pc-windows-msvc"
  | _ ->
      Error
        (Printf.sprintf "unsupported packaged daemon platform %s/%s" os arch)

(* stable_version: semver parse, no prerelease, no build metadata,
   not 0.0.0. *)
let stable_version_ok ~major ~minor ~patch ~prerelease ~build =
  prerelease = "" && build = ""
  && not (major = 0 && minor = 0 && patch = 0)

(* validate_package file list in check order; unix executable-bit
   check on every file except the manifest. *)
let validate_package_names ~os ~entrypoint =
  let dir = match parent_of entrypoint with Some d -> d ^ "/" | None -> "" in
  let exe suffix = if os = "windows" then suffix ^ ".exe" else suffix in
  [ "codex-package.json"; entrypoint; dir ^ exe "codex-code-mode-host";
    "codex-path/" ^ exe "rg" ]
  @ (if os = "windows" then
       [ "codex-resources/codex-command-runner.exe";
         "codex-resources/codex-windows-sandbox-setup.exe" ]
     else if os = "linux" then [ "codex-resources/bwrap" ]
     else [])

let validate_package_missing name =
  Printf.sprintf
    "local Codex package is missing %s; reinstall the CLI or use the \
     standalone installer"
    name

let validate_package_not_executable name =
  Printf.sprintf
    "local Codex package file %s is not executable; reinstall the \
     CLI or use the standalone installer"
    name

(* package_tree hash/copy order: stack DFS (pop from end, entries
   sorted ascending then pushed, so visited in reverse-sorted
   order per directory); unix codex -> bin/codex alias skipped;
   canonical path must stay under canonical root ("package link
   escapes its root"); directory links rejected ("package
   contains a directory link"); non-file non-dir rejected
   ("package contains an unsupported file"); hash input per node:
   relative path bytes, NUL, "directory" | "file" + blake3 digest
   + unix mode&0o777 as u32 LE; copy writes bytes then copies
   permissions; digest cache reused only when not copying. *)
type package_tree_node = Tree_dir | Tree_file | Tree_other

let package_tree_node_error ~is_symlink_dir = function
  | Tree_dir ->
      if is_symlink_dir then Some "package contains a directory link"
      else None
  | Tree_file -> None
  | Tree_other -> Some "package contains an unsupported file"

let package_tree_visit_order entries = List.rev (List.sort String.compare entries)

(* confirm_install (cli/src/daemon_install.rs): description
   always to stderr, even with --yes; --yes short-circuits;
   stdin AND stderr must be terminals else bail; prompt
   "Copy this package? [y/N]: "; decline prints the cancelled
   line (stderr) and returns false. *)
let confirm_install_decision ~yes ~stdin_terminal ~stderr_terminal ~answer =
  if yes then Ok true
  else if not (stdin_terminal && stderr_terminal) then
    Error
      "daemon installation requires confirmation; rerun with --yes \
       to copy this CLI package"
  else Ok answer

let daemon_install_cancelled_line = "Daemon installation cancelled."
let daemon_install_prompt = "Copy this package? [y/N]: "

(* ================================================================= *)
(* 5. Tar unpack to filesystem                                       *)
(* ================================================================= *)

(* plugin_bundle_archive.rs unpack semantics, executed for real
   against a caller-owned private staging directory.  The gzip
   layer (flate2 GzDecoder) is injected: callers pass decompressed
   tar bytes, or gzip bytes plus the protocol track's inflater.
   Entry stream is the tar crate's: 512-byte ustar headers, GNU
   longname (L) / longlink (K), pax extended header (x, path
   record wins) and global header (g, skipped); iteration stops
   at the zero-block end marker or EOF.  Header checksum/typeflag
   corruption surfaces as the entries/entry io contexts below. *)

type unpack_error =
  | Unpack_too_large of int64 * int64 (* bytes, max_bytes *)
  | Unpack_io of string * string (* context, source *)
  | Unpack_invalid of string

let unpack_error_message = function
  | Unpack_too_large (bytes, max_bytes) ->
      Printf.sprintf
        "plugin bundle extracted size would be %Ld bytes, exceeding \
         maximum total size of %Ld bytes"
        bytes max_bytes
  | Unpack_io (context, source) -> context ^ ": " ^ source
  | Unpack_invalid message -> message

let remote_unpack_error_message = function
  | Unpack_too_large (bytes, max_bytes) ->
      Printf.sprintf
        "remote plugin bundle extracted size would be %Ld bytes, \
         exceeding the maximum total size of %Ld bytes"
        bytes max_bytes
  | other -> unpack_error_message other

type tar_entry_type =
  | Tar_file
  | Tar_dir
  | Tar_hard_link
  | Tar_symlink
  | Tar_other of char

let tar_entry_type_of_char = function
  | '0' | '\x00' | '7' -> Tar_file
  | '5' -> Tar_dir
  | '1' -> Tar_hard_link
  | '2' -> Tar_symlink
  | c -> Tar_other c

(* tar::EntryType Debug spellings used in the unsupported-type
   message. *)
let tar_entry_type_debug = function
  | Tar_file -> "Regular"
  | Tar_dir -> "Directory"
  | Tar_hard_link -> "Link"
  | Tar_symlink -> "Symlink"
  | Tar_other '3' -> "Char"
  | Tar_other '4' -> "Block"
  | Tar_other '6' -> "Fifo"
  | Tar_other 'x' -> "XHeader"
  | Tar_other 'g' -> "XGlobalHeader"
  | Tar_other 'L' -> "GNULongName"
  | Tar_other 'K' -> "GNULongLink"
  | Tar_other c -> Printf.sprintf "Other(%d)" (Char.code c)

(* checked_tar_output_path: components walked in order; CurDir
   skipped; Normal pushed (windows: a component containing ':'
   is rejected, since push would reparse a drive prefix);
   ParentDir/RootDir/Prefix rejected as escaping; no Normal
   component at all is the empty-path error.  Repeated separators
   and a trailing slash produce no components, as Path does. *)
let checked_tar_output_path ~os ~destination entry_name =
  let absolute = String.length entry_name > 0 && entry_name.[0] = '/' in
  let components =
    String.split_on_char '/' entry_name
    |> List.filter (fun c -> c <> "")
  in
  let rec walk output has_component = function
    | [] ->
        if has_component then Ok output
        else
          Error
            (Unpack_invalid "plugin bundle tar entry has an empty path")
    | "." :: rest -> walk output has_component rest
    | ".." :: _ ->
        Error
          (Unpack_invalid
             (Printf.sprintf
                "plugin bundle tar entry `%s` escapes extraction root"
                entry_name))
    | component :: rest ->
        if os = "windows" && String.contains component ':' then
          Error
            (Unpack_invalid
               (Printf.sprintf
                  "plugin bundle tar entry `%s` escapes extraction root"
                  entry_name))
        else walk (output ^ "/" ^ component) true rest
  in
  if absolute then
    Error
      (Unpack_invalid
         (Printf.sprintf
            "plugin bundle tar entry `%s` escapes extraction root"
            entry_name))
  else walk destination false components

(* enforce_total_extracted_size: checked_add first (overflow
   reports u64::MAX), then the cap; the running total only
   advances on success, and only file entries are charged --
   directories and rejected entries never count. *)
let enforce_extracted_size ~entry_size ~extracted ~max_bytes =
  if entry_size > Int64.sub Int64.max_int extracted then
    Error (Unpack_too_large (Int64.max_int, max_bytes))
  else
    let next = Int64.add extracted entry_size in
    if next > max_bytes then Error (Unpack_too_large (next, max_bytes))
    else Ok next

let mkdir_all_fs dir =
  let rec go path =
    if path = "" || path = "/" then Ok ()
    else
      match Unix.stat path with
      | { Unix.st_kind = Unix.S_DIR; _ } -> Ok ()
      | _ -> Error (path ^ ": not a directory")
      | exception Unix.Unix_error (Unix.ENOENT, _, _) -> (
          match parent_of path with
          | Some parent when parent <> path -> (
              match go parent with
              | Error err -> Error err
              | Ok () -> (
                  try
                    Unix.mkdir path 0o777;
                    Ok ()
                  with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
                  | Unix.Unix_error (err, _, _) ->
                      Error (Unix.error_message err)))
          | _ -> Error (path ^ ": no parent"))
      | exception Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err)
  in
  go dir

let write_file_fs path bytes =
  try
    let oc = open_out_bin path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr oc)
      (fun () -> output_string oc bytes);
    Ok ()
  with Sys_error msg -> Error msg

(* ustar field readers.  Numeric fields are octal, space/NUL
   padded; a set high bit in the first byte is GNU base-256. *)
let tar_field bytes offset length =
  let raw = String.sub bytes offset length in
  match String.index_opt raw '\x00' with
  | Some i -> String.sub raw 0 i
  | None -> raw

let tar_octal bytes offset length =
  if Char.code bytes.[offset] land 0x80 <> 0 then
    let acc = ref (Int64.of_int (Char.code bytes.[offset] land 0x7f)) in
    for i = offset + 1 to offset + length - 1 do
      acc :=
        Int64.add (Int64.shift_left !acc 8)
          (Int64.of_int (Char.code bytes.[i]))
    done;
    !acc
  else
    let text = String.trim (tar_field bytes offset length) in
    if text = "" then 0L
    else
      try Int64.of_string ("0o" ^ text) with Failure _ -> 0L

type tar_header = {
  header_name : string;
  header_mode : int;
  header_size : int64;
  header_mtime : int64;
  header_type : tar_entry_type;
  header_type_char : char;
}

let parse_tar_header block =
  let name = tar_field block 0 100 in
  let prefix = tar_field block 345 155 in
  let name = if prefix = "" then name else prefix ^ "/" ^ name in
  {
    header_name = name;
    header_mode = Int64.to_int (tar_octal block 100 8);
    header_size = tar_octal block 124 12;
    header_mtime = tar_octal block 136 12;
    header_type_char = block.[156];
    header_type = tar_entry_type_of_char block.[156];
  }

let tar_block_is_zero block =
  let rec go i = i >= 512 || (block.[i] = '\x00' && go (i + 1)) in
  go 0

(* pax extended-header records: "%d %s=%s\n" length-prefixed;
   only the path record affects unpacking here. *)
let pax_path_of data =
  let n = String.length data in
  let rec go pos =
    if pos >= n then None
    else
      match String.index_from_opt data pos ' ' with
      | None -> None
      | Some space -> (
          let length_text = String.sub data pos (space - pos) in
          match int_of_string_opt length_text with
          | None -> None
          | Some length when length <= 0 || pos + length > n -> None
          | Some length ->
              let record =
                String.sub data (space + 1) (length - (space - pos) - 1)
              in
              let record =
                if
                  String.length record > 0
                  && record.[String.length record - 1] = '\n'
                then String.sub record 0 (String.length record - 1)
                else record
              in
              if
                String.length record > 5
                && String.sub record 0 5 = "path="
              then Some (String.sub record 5 (String.length record - 5))
              else go (pos + length))
  in
  go 0

(* unpack_plugin_bundle_tar: destination created (create_dir_all)
   before the archive is even opened; entries processed strictly
   in archive order; a failure leaves earlier entries in place
   (no rollback -- the staging tempdir is the caller's cleanup).
   Per entry: path checked BEFORE the type dispatch, so an
   escaping link reports escape, not link.  Directory: create
   and continue (size uncharged, data blocks skipped by the
   stream).  File: size charged before parent creation, parent
   created, then entry.unpack writes/truncates the file and
   applies header mode (permission bits) and mtime.  Hard/sym
   links and every other type are InvalidBundle.  A repeated
   file path overwrites; a repeated directory is fine. *)
let unpack_tar_to_fs ~os ~destination ~max_total_bytes tar_bytes =
  match mkdir_all_fs destination with
  | Error source ->
      Error
        (Unpack_io
           ("failed to create plugin bundle extraction directory", source))
  | Ok () ->
      let total = String.length tar_bytes in
      let extracted = ref 0L in
      let pending_name = ref None in
      let rec loop pos =
        if pos + 512 > total then Ok ()
        else
          let block = String.sub tar_bytes pos 512 in
          if tar_block_is_zero block then Ok ()
          else
            let header = parse_tar_header block in
            let data_start = pos + 512 in
            let size = Int64.to_int header.header_size in
            let padded = ((size + 511) / 512) * 512 in
            if data_start + size > total then
              Error
                (Unpack_io
                   ( "failed to read plugin bundle tar entry",
                     "unexpected end of file" ))
            else
              let data = String.sub tar_bytes data_start size in
              let next = data_start + padded in
              match header.header_type_char with
              | 'L' ->
                  pending_name :=
                    Some
                      (match String.index_opt data '\x00' with
                      | Some i -> String.sub data 0 i
                      | None -> data);
                  loop next
              | 'K' | 'g' -> loop next
              | 'x' ->
                  (match pax_path_of data with
                  | Some path -> pending_name := Some path
                  | None -> ());
                  loop next
              | _ -> (
                  let entry_path =
                    match !pending_name with
                    | Some name ->
                        pending_name := None;
                        name
                    | None -> header.header_name
                  in
                  match
                    checked_tar_output_path ~os ~destination entry_path
                  with
                  | Error err -> Error err
                  | Ok output_path -> (
                      match header.header_type with
                      | Tar_dir -> (
                          match mkdir_all_fs output_path with
                          | Error source ->
                              Error
                                (Unpack_io
                                   ( "failed to create plugin bundle \
                                      directory",
                                     source ))
                          | Ok () -> loop next)
                      | Tar_file -> (
                          match
                            enforce_extracted_size
                              ~entry_size:header.header_size
                              ~extracted:!extracted
                              ~max_bytes:max_total_bytes
                          with
                          | Error err -> Error err
                          | Ok next_total -> (
                              extracted := next_total;
                              match parent_of output_path with
                              | None ->
                                  Error
                                    (Unpack_invalid
                                       (Printf.sprintf
                                          "plugin bundle output path \
                                           has no parent: %s"
                                          output_path))
                              | Some parent -> (
                                  match mkdir_all_fs parent with
                                  | Error source ->
                                      Error
                                        (Unpack_io
                                           ( "failed to create plugin \
                                              bundle directory",
                                             source ))
                                  | Ok () -> (
                                      match write_file_fs output_path data with
                                      | Error source ->
                                          Error
                                            (Unpack_io
                                               ( "failed to unpack \
                                                  plugin bundle entry",
                                                 source ))
                                      | Ok () ->
                                          (try
                                             Unix.chmod output_path
                                               (header.header_mode land 0o777)
                                           with Unix.Unix_error _ -> ());
                                          (try
                                             Unix.utimes output_path
                                               (Int64.to_float
                                                  header.header_mtime)
                                               (Int64.to_float
                                                  header.header_mtime)
                                           with Unix.Unix_error _ -> ());
                                          loop next))))
                      | Tar_hard_link | Tar_symlink ->
                          Error
                            (Unpack_invalid
                               (Printf.sprintf
                                  "plugin bundle tar entry `%s` is a link"
                                  entry_path))
                      | Tar_other _ ->
                          Error
                            (Unpack_invalid
                               (Printf.sprintf
                                  "plugin bundle tar entry `%s` has \
                                   unsupported type %s"
                                  entry_path
                                  (tar_entry_type_debug header.header_type)))))
      in
      loop 0

(* unpack_plugin_bundle_tar_gz: gzip decode is lazy upstream --
   a corrupt stream surfaces through the entries/entry contexts,
   after the destination directory already exists.  The injected
   inflater therefore runs after mkdir, and its error takes the
   entries context. *)
let unpack_tar_gz_to_fs ~os ~destination ~max_total_bytes ~inflate
    gzip_bytes =
  match mkdir_all_fs destination with
  | Error source ->
      Error
        (Unpack_io
           ("failed to create plugin bundle extraction directory", source))
  | Ok () -> (
      match inflate gzip_bytes with
      | Error source ->
          Error (Unpack_io ("failed to read plugin bundle tar", source))
      | Ok tar_bytes ->
          unpack_tar_to_fs ~os ~destination ~max_total_bytes tar_bytes)

(* unpack_npm_plugin_package: fresh "extracted" dir inside the
   caller's staging tempdir (create_dir, NOT create_dir_all --
   an existing extracted dir is an error, never merged into),
   250 MiB cap, error contexts prefixed, then the package/
   subdirectory must exist. *)
let unpack_npm_package ~os ~staging ~inflate gzip_bytes =
  let destination = staging ^ "/extracted" in
  match
    (try
       Unix.mkdir destination 0o777;
       Ok ()
     with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err))
  with
  | Error err ->
      Error ("failed to create npm extraction directory: " ^ err)
  | Ok () -> (
      match
        unpack_tar_gz_to_fs ~os ~destination
          ~max_total_bytes:
            (Int64.of_int Feedback_bundle.npm_bundle_max_extracted_bytes)
          ~inflate gzip_bytes
      with
      | Error err ->
          Error
            ("failed to extract npm plugin package: "
            ^ unpack_error_message err)
      | Ok () ->
          let plugin_root = destination ^ "/package" in
          if Sys.file_exists plugin_root && Sys.is_directory plugin_root
          then Ok plugin_root
          else
            Error
              (Printf.sprintf
                 "npm pack completed without creating plugin package \
                  directory %s"
                 plugin_root))

(* pack_plugin_bundle_tar_gz order (for the share/upload side):
   plugin dir check, manifest presence check, sorted DFS append
   (dirs appended before their children, entries sorted by file
   name, symlinks/other types bail "unsupported plugin archive
   entry type: {path}"), size-limited buffer enforced DURING
   compression (ArchiveTooLarge with the would-be byte count),
   gzip finish last. *)
let pack_guards ~is_dir ~has_manifest ~path =
  if not is_dir then
    Error
      (Printf.sprintf "invalid plugin path `%s`: expected a plugin directory"
         path)
  else if not has_manifest then
    Error
      (Printf.sprintf
         "invalid plugin path `%s`: missing .codex-plugin/plugin.json \
          or valid Agent Plugin manifest"
         path)
  else Ok ()

let pack_too_large_message ~bytes ~max_bytes =
  Printf.sprintf
    "plugin archive would be %d bytes, exceeding maximum size of %d bytes"
    bytes max_bytes

(* ================================================================= *)
(* 6. Bundle download / verify / stage / install pipeline            *)
(* ================================================================= *)

(* remote_bundle.rs execution order.  Validation is pure and
   happens before any network: remote id byte limit, PluginId,
   release version present + segment-valid, download URL present
   + parseable + https (debug loopback-http hatch only).
   Download: GET with 60s timeout; request error keeps host only
   (unknown-host fallback) and strips the URL; final URL scheme
   checked BEFORE status; non-success reads at most 8 KiB of
   error body with truncation/read-error suffixes; success body
   content-length pre-checked, then chunked with the limit
   enforced before each extend (100 MiB, caller limit clamped
   down to it).  Verify binds bytes to metadata (digest before
   signing-key fetch, feedback-bundle taxonomy).  Install runs
   on a blocking thread via the cache writer; a join failure is
   InvalidBundle.  Stage/install/checkout orders below. *)
let bundle_download_timeout_secs = 60

let bundle_effective_limit limit =
  let cap = Feedback_bundle.remote_bundle_max_download_bytes in
  match limit with None -> cap | Some limit -> min limit cap

let bundle_url_allowed ~scheme ~loopback ~allow_loopback_http =
  scheme = "https" || (scheme = "http" && allow_loopback_http && loopback)

type bundle_download_effects = {
  send_get :
    string -> (string * int * int option, string) result;
      (* Ok (final_url, status, content_length); Error is the
         host-only DownloadRequest message *)
  next_chunk : unit -> (string option, string) result;
      (* body chunks; Error is the stripped read error *)
}

type bundle_download_outcome =
  | Bundle_downloaded of string
  | Bundle_download_failed of string

let host_of_url url =
  let strip_scheme =
    match String.index_opt url '/' with
    | _ -> (
        let rec find i =
          if i + 2 < String.length url && String.sub url i 3 = "://"
          then Some (i + 3)
          else if i < String.length url then find (i + 1)
          else None
        in
        match find 0 with
        | Some start -> String.sub url start (String.length url - start)
        | None -> url)
  in
  let host =
    match String.index_opt strip_scheme '/' with
    | Some i -> String.sub strip_scheme 0 i
    | None -> strip_scheme
  in
  if host = "" then "unknown-host" else host

let scheme_of_url url =
  match String.index_opt url ':' with
  | Some i -> String.sub url 0 i
  | None -> ""

let download_bundle ~url ~limit ~allow_loopback_http ~is_loopback effects =
  let max_bytes = bundle_effective_limit limit in
  match effects.send_get url with
  | Error err -> Bundle_download_failed err
  | Ok (final_url, status, content_length) ->
      let host = host_of_url final_url in
      let final_scheme = scheme_of_url final_url in
      if
        not
          (bundle_url_allowed ~scheme:final_scheme
             ~loopback:(is_loopback final_url) ~allow_loopback_http)
      then
        Bundle_download_failed
          (Printf.sprintf
             "remote plugin bundle download from %s resolved to \
              unsupported URL scheme %s"
             host final_scheme)
      else if status < 200 || status >= 300 then
        (* Error body: at most 8 KiB kept; the chunk that crosses
           the cap is truncated and reading stops; a read error
           appends its suffix instead of replacing the status
           error. *)
        let cap = Feedback_bundle.remote_bundle_error_body_max_bytes in
        let body = Buffer.create cap in
        let truncated = ref false in
        let read_error = ref None in
        let rec read_loop () =
          match effects.next_chunk () with
          | Error err -> read_error := Some err
          | Ok None -> ()
          | Ok (Some chunk) ->
              let remaining = cap - Buffer.length body in
              if String.length chunk > remaining then (
                Buffer.add_substring body chunk 0 remaining;
                truncated := true)
              else (
                Buffer.add_string body chunk;
                read_loop ())
        in
        read_loop ();
        let text = Buffer.contents body in
        let text =
          if !truncated then
            text
            ^ Printf.sprintf
                "\n[response body truncated after %d bytes]" cap
          else text
        in
        let text =
          match !read_error with
          | Some err ->
              text
              ^ Printf.sprintf "\n[failed to read response body: %s]" err
          | None -> text
        in
        Bundle_download_failed
          (Printf.sprintf
             "remote plugin bundle download from %s failed with status \
              %d: %s"
             host status text)
      else
        let too_large () =
          Bundle_download_failed
            (Printf.sprintf
               "remote plugin bundle download from %s exceeded maximum \
                size of %d bytes"
               host max_bytes)
        in
        match content_length with
        | Some length when length > max_bytes -> too_large ()
        | _ ->
            let body = Buffer.create 8192 in
            let rec read_loop () =
              match effects.next_chunk () with
              | Error err ->
                  Bundle_download_failed
                    (Printf.sprintf
                       "failed to read remote plugin bundle download \
                        response from %s: %s"
                       host err)
              | Ok None -> Bundle_downloaded (Buffer.contents body)
              | Ok (Some chunk) ->
                  if Buffer.length body + String.length chunk > max_bytes
                  then too_large ()
                  else (
                    Buffer.add_string body chunk;
                    read_loop ())
            in
            read_loop ()

(* Stage order (stage_remote_plugin_bundle): staging tempdir
   .plugin-install-* inside the store staging dir for the live
   root ("failed to stage plugin entry"), entry/<version>
   extraction at 512 MiB, standard-root requirement, global-only
   manifest version + app manifest overwrites (Agent Plugin
   manifest untouched), validated install manifest, command
   migration, workspace-hooks detection (workspace marketplace +
   manifest hooks path or legacy hooks/hooks.json), remote id
   metadata write, hook root absolutised.  Any failure drops the
   tempdir; the live root is untouched until replace. *)
type bundle_stage_step =
  | Stage_tempdir
  | Stage_extract
  | Stage_standard_root
  | Stage_prepare_global
  | Stage_validated_manifest
  | Stage_migrate_commands
  | Stage_workspace_hooks
  | Stage_write_metadata
  | Stage_hook_root

let bundle_stage_steps =
  [
    Stage_tempdir; Stage_extract; Stage_standard_root;
    Stage_prepare_global; Stage_validated_manifest;
    Stage_migrate_commands; Stage_workspace_hooks; Stage_write_metadata;
    Stage_hook_root;
  ]

(* Install order: store from codex_home, before-state snapshot of
   the live root, stage, replace_remote_plugin_root, backup
   cleanup ONLY on Applied(Some backup) (Applied(None) and
   SameReleaseInstalled clean nothing), result path
   plugin_root(id, version).  Checkout-to-path: destination must
   not exist, parent created, remote-plugin-checkout-* tempdir in
   the parent, extract, standard root, manifest load + name
   match, keep tempdir, rename into place (activation context);
   failures before rename publish nothing. *)
type bundle_install_step =
  | Install_store
  | Install_before_state
  | Install_stage
  | Install_replace
  | Install_cleanup_backup
  | Install_result

let bundle_install_steps ~replacement =
  [ Install_store; Install_before_state; Install_stage; Install_replace ]
  @ (match replacement with
     | `Applied_backup -> [ Install_cleanup_backup ]
     | `Applied_none | `Same_release -> [])
  @ [ Install_result ]

let bundle_checkout_steps =
  [
    "destination must not exist";
    "create parent directories";
    "tempdir remote-plugin-checkout-* in parent";
    "extract bundle (512 MiB cap)";
    "standard plugin root required";
    "manifest name must match remote plugin name";
    "keep tempdir, rename to destination";
  ]

(* Full add pipeline as the CLI drives it (plugin_cmd.rs +
   remote_bundle.rs): catalog resolve (fresh cache, force-refetch
   on miss), validate, download, verify, install on the blocking
   writer, telemetry wrap; verification failure publishes no
   partial output and no install is attempted. *)
type bundle_pipeline_step =
  | Pipe_resolve_catalog
  | Pipe_validate_bundle
  | Pipe_download
  | Pipe_verify
  | Pipe_install_blocking
  | Pipe_telemetry

let bundle_pipeline_steps =
  [
    Pipe_resolve_catalog; Pipe_validate_bundle; Pipe_download;
    Pipe_verify; Pipe_install_blocking; Pipe_telemetry;
  ]

let bundle_join_error ~kind err =
  Printf.sprintf "failed to join remote plugin bundle %s task: %s" kind err
