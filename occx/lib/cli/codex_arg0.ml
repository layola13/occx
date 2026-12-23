(* arg0 dispatch: one binary, several helper identities.

   Upstream: codex-rs/arg0/src/lib.rs (arg0_dispatch /
   arg0_dispatch_or_else / prepare_aliases_in_home / janitor_cleanup /
   load_dotenv set_filtered), arg0/src/linux_startup_env.rs
   (scrub_value), arg0/src/janitor_tests.rs.

   Constants copied from their defining crates:
   - CODEX_LINUX_SANDBOX_ARG0 .... sandboxing/src/linux.rs
   - CODEX_CORE_APPLY_PATCH_ARG1 . apply-patch/src/lib.rs
   - CODEX_ARG0_EXEC_HELPER_ARG1 . exec-server/src/arg0_exec_helper.rs
   - CODEX_FS_HELPER_ARG1 ........ exec-server/src/fs_helper.rs
   - CODEX_WINDOWS_MXC_ARG1 ...... mxc-sandbox/src/lib.rs
   - CODEX_WINDOWS_SANDBOX_ARG1 .. windows-sandbox-rs/src/wrapper.rs

   Reuse note (ococ): ococ has no arg0-multicall dispatch (its helpers
   are separate binaries: sqrequest, mini); nothing to reuse, and the
   names/semantics here are codex's, so this is a fresh transcription
   of the pure decision logic.  Process-spawning side effects (running
   the linux sandbox / apply_patch / fs helper mains, symlink creation,
   flock) belong to the integrator/bin wiring; this module returns the
   dispatch decision and the path/env computations verbatim.

   STUB: actually executing the dispatched helper mains and the
   in-place environ scrub (linux_startup_env.rs, needs C environ
   access); decision + scrub byte rule transcribed below. *)

let terminal_resume_token_env = "OSC7577_TOKEN"
let legacy_resume_token_env = "PROGRAM_RESUME_TOKEN"
let apply_patch_arg0 = "apply_patch"
let misspelled_apply_patch_arg0 = "applypatch"
let lock_filename = ".lock"
let codex_linux_sandbox_arg0 = "codex-linux-sandbox"
let codex_core_apply_patch_arg1 = "--codex-run-as-apply-patch"
let codex_arg0_exec_helper_arg1 = "--codex-run-as-arg0-exec-helper"
let codex_fs_helper_arg1 = "--codex-run-as-fs-helper"
let codex_windows_mxc_arg1 = "--__codex-windows-mxc"
let codex_windows_sandbox_arg1 = "--run-as-windows-sandbox"
let illegal_env_var_prefix = "CODEX_"

(* Arg0DispatchPaths (arg0/src/lib.rs).  main_execve_wrapper_exe is
   always absent upstream, retained for retired-wrapper clients. *)
type dispatch_paths = {
  codex_self_exe : string option;
  codex_linux_sandbox_exe : string option;
  main_execve_wrapper_exe : string option;
}

let empty_dispatch_paths =
  {
    codex_self_exe = None;
    codex_linux_sandbox_exe = None;
    main_execve_wrapper_exe = None;
  }

type dispatch =
  | Linux_sandbox (* exe_name = codex-linux-sandbox, or inner-exe-fd *)
  | Apply_patch_main (* exe_name = apply_patch | applypatch *)
  | Windows_mxc (* argv1 = --__codex-windows-mxc *)
  | Arg0_exec_helper (* argv1, unix only upstream *)
  | Fs_helper (* argv1 = --codex-run-as-fs-helper *)
  | Windows_sandbox_wrapper (* argv1, windows only upstream *)
  | Apply_patch_arg1 of string option (* argv1 + optional PATCH arg *)
  | Main (* fall through to the real CLI *)

let exe_name_of argv0 =
  match String.rindex_opt argv0 '/' with
  | Some i -> String.sub argv0 (i + 1) (String.length argv0 - i - 1)
  | None -> argv0

let dirname_of path =
  match String.rindex_opt path '/' with
  | Some 0 -> "/"
  | Some i -> String.sub path 0 i
  | None -> ""

(* arg0_dispatch decision order, verbatim: inner-exe-fd marker (Linux,
   older bwrap cannot override argv[0]) before exe_name checks, then
   argv1 helper markers in upstream order. *)
let decide ~argv0 ~args =
  let exe_name = exe_name_of argv0 in
  let inner_exe_fd =
    dirname_of argv0 = "/proc/self/fd"
    &&
    let marker = "--inner-exe-fd=" ^ exe_name in
    let rec scan = function
      | [] -> false
      | "--" :: _ -> false
      | a :: rest -> a = marker || scan rest
    in
    scan args
  in
  if inner_exe_fd then Linux_sandbox
  else if exe_name = codex_linux_sandbox_arg0 then Linux_sandbox
  else if exe_name = apply_patch_arg0 || exe_name = misspelled_apply_patch_arg0
  then Apply_patch_main
  else
    match args with
    | argv1 :: rest ->
        if argv1 = codex_windows_mxc_arg1 then Windows_mxc
        else if argv1 = codex_arg0_exec_helper_arg1 then Arg0_exec_helper
        else if argv1 = codex_fs_helper_arg1 then Fs_helper
        else if argv1 = codex_windows_sandbox_arg1 then Windows_sandbox_wrapper
        else if argv1 = codex_core_apply_patch_arg1 then
          Apply_patch_arg1 (match rest with p :: _ -> Some p | [] -> None)
        else Main
    | [] -> Main

(* Error wording when --codex-run-as-apply-patch lacks its PATCH. *)
let apply_patch_arg1_missing_error =
  "Error: " ^ codex_core_apply_patch_arg1
  ^ " requires a UTF-8 PATCH argument."

(* load_dotenv / set_filtered: ~/.codex/.env may not create or modify
   CODEX_* variables (case-insensitive) nor the resume-token vars. *)
let dotenv_key_allowed key =
  let upper = String.uppercase_ascii key in
  let starts prefix =
    String.length upper >= String.length prefix
    && String.sub upper 0 (String.length prefix) = prefix
  in
  (not (starts illegal_env_var_prefix))
  && upper <> terminal_resume_token_env
  && upper <> legacy_resume_token_env

(* linux_startup_env::scrub_value byte rule: overwrite the value bytes
   of every "KEY=..." environ entry with '*', preserving delimiters.
   Pure form over entry strings; the in-place C version is the STUB
   noted in the header. *)
let scrub_entry ~key entry =
  let prefix = key ^ "=" in
  if
    String.length entry >= String.length prefix
    && String.sub entry 0 (String.length prefix) = prefix
  then
    prefix
    ^ String.make (String.length entry - String.length prefix) '*'
  else entry

let scrub_keys = [ terminal_resume_token_env; legacy_resume_token_env ]

(* prepare_aliases_in_home layout: $CODEX_HOME/tmp/arg0-<os>/codex-arg0*
   (0700 on unix), .lock inside, alias symlinks apply_patch /
   applypatch (+ codex-linux-sandbox on Linux). *)
let alias_temp_root ~codex_home ~os = codex_home ^ "/tmp/arg0-" ^ os

let alias_names ~os =
  [ apply_patch_arg0; misspelled_apply_patch_arg0 ]
  @ if os = "linux" then [ codex_linux_sandbox_arg0 ] else []

(* validate_codex_home_for_aliases (release builds). *)
let validate_codex_home_for_aliases ~codex_home ~temp_root =
  let under =
    codex_home = temp_root
    || (String.length codex_home > String.length temp_root
       && String.sub codex_home 0 (String.length temp_root + 1)
          = temp_root ^ "/")
  in
  if under then
    Error
      (Printf.sprintf
         "Cannot create Codex helper binaries because CODEX_HOME resolves \
          to %S under the system temporary directory %S. Set CODEX_HOME to \
          an existing writable directory outside the system temporary \
          directory."
         codex_home temp_root)
  else Ok ()

(* path_env_with_entry: prepend, ':' separator on unix. *)
let path_env_with_entry ~entry existing =
  match existing with None -> entry | Some p -> entry ^ ":" ^ p

(* prepare_path_env_var_with_aliases warning wording. *)
let aliases_warning err =
  "WARNING: proceeding, even though we could not create PATH aliases: " ^ err

let janitor_warning err =
  "WARNING: failed to clean up stale arg0 temp dirs: " ^ err

(* janitor_cleanup decision (janitor_tests.rs): a per-session dir is
   stale iff its .lock can be exclusively locked (owner exited);
   locked dirs and non-dirs are kept.  [try_lock] is injected so the
   integrator supplies flock; returns dirs to remove. *)
let janitor_stale_dirs ~try_lock entries =
  List.filter_map
    (fun (name, is_dir) ->
      if is_dir && try_lock (name ^ "/" ^ lock_filename) then Some name
      else None)
    entries

(* linux_sandbox_exe_path fallback: alias path, else current exe. *)
let linux_sandbox_exe_path paths ~current_exe =
  match paths.codex_linux_sandbox_exe with
  | Some p -> Some p
  | None -> current_exe
