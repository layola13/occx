(* Live interpreter body, round 12 (sandbox side): the executable
   interpreter that runs the round-8/9/10/11 effect plans, the
   bin/main section-1 root wiring as an executable dispatch
   (integrator still owns bin/main itself; nothing outside this
   directory is edited), platform spawn execution semantics for
   seatbelt / windows / MXC / WFP as interpreter instances,
   tree-sitter parser.c table extraction as a pure text
   extractor, precomputed-table comparison, crate golden
   (insta inline-snapshot) comparison semantics, and numeric
   precision corners.

   Nothing here forks, execs, spawns, opens a token/ACL/desktop,
   installs a WFP filter, loads a grammar, or calls a platform/
   SDK API: 12h hard rule to 2026-12-24 07:36 CST, transcription
   only, no network/login/dialogue testing, no debugging, P2
   arms never execute on this Linux host. The interpreter body
   is real OCaml over injected host callbacks: the platform
   pass supplies callbacks that perform the named step; this
   module owns order, first-failure short-circuit, RAII reverse
   cleanup, commit points, warn-and-proceed, never-returns
   terminals, platform-gated fall-through, and the trace.

   Upstream (openai/codex 52baeae):
   - codex-rs/arg0/src/lib.rs + linux_startup_env.rs (section-1
     dispatch: token scrub incl. duplicate environ entries,
     init_spawn_helper, inner-exe-fd, argv0/argv1 arms, dotenv
     CODEX_ filter, PATH aliases warn-and-proceed, guard drop
     order, register_self_helper, codex-main thread join /
     resume_unwind)
   - codex-rs/sandboxing/src/spawn.rs (spawn_process arm order,
     finish_spawn terminal-query wrap iff tty)
   - codex-rs/sandboxing/src/{seatbelt,windows,windows_mxc}.rs,
     windows-sandbox-rs/src/{setup,acl,token,desktop,wfp,
     wrapper,spawn_prep}.rs, mxc-sandbox/src/{lib,native,
     transport,policy}.rs (plans reused from round 11)
   - shell-command/src/bash.rs + command_safety/
     powershell_tree_sitter.rs (grammar consumption; parser.c
     is the generated tree-sitter-bash 0.25 / powershell
     =0.26.4 artifact, tree-sitter core 0.25.10)
   - arg0/src/lib.rs tests: the one insta inline snapshot in
     the sandbox-adjacent crates (insta 1.46.3 workspace pin);
     pretty_assertions assert_eq elsewhere.

   Reuse (iron rule): effect_step / run_effect_plan / plans /
   spawn_arm / wiring plan / goldens registry from
   Codex_platform_effect_plans, helper_arm / classify_invocation
   from Codex_platform_spawn_pipeline, arg0 decision + wording from
   Codex_platform_exec, host_platform from Codex_platform_host,
   hash_path (FNV-1a 64) from Codex_synthetic_registry.
   ococ check: ococ has no arg0/seatbelt/windows/MXC/WFP/
   tree-sitter/insta code (pty.ml/tool_bash.ml/spawn_stubs.c
   carry opencode semantics, CONTRACT section 6); no ococ body
   is carried over. *)

module P = Codex_platform_effect_plans
module L = Codex_platform_spawn_pipeline
module E = Codex_platform_exec
module H = Codex_platform_host
module R = Codex_synthetic_registry

type host_platform = H.host_platform =
  | Host_linux
  | Host_macos
  | Host_windows

(* ================================================================= *)
(* 1. Live interpreter body                                          *)
(*    Upstream host code is `?`-chained with RAII drops. Round 11   *)
(*    modelled plans over named outcomes (run_effect_plan); this    *)
(*    is the interpreter that actually drives a plan through host   *)
(*    callbacks, with the four step dispositions upstream uses:     *)
(*    fatal (`?`), warn-and-proceed (eprintln! + continue: PATH     *)
(*    aliases, janitor), terminal never-returns (run_main /         *)
(*    process::exit arms), and cfg-gated fall-through (arm not      *)
(*    compiled on this platform: skipped, not an error). Commit     *)
(*    points model transactions that never roll back (WFP install   *)
(*    commit, MXC prepare report, alias PATH set_var).              *)
(* ================================================================= *)

type step_disposition =
  | Fatal (* `?`: first failure is the whole error *)
  | Warn_and_proceed (* failure logs a warning, plan continues *)
  | Terminal_never_returns (* success ends the process (exit/run_main) *)
  | Gated_fallthrough (* cfg-gated: skipped off-platform *)

type interp_step = {
  is_name : string;
  is_disposition : step_disposition;
  is_platforms : host_platform list; (* [] = all platforms *)
  is_acquires : string option;
  is_cleanup : string option;
  is_commit : bool; (* after success, prior cleanups are dropped *)
  is_wording : string; (* error template on failure *)
  is_warning : string; (* warning template for Warn_and_proceed *)
}

let istep ?acquires ?cleanup ?(commit = false) ?(platforms = [])
    ?(disposition = Fatal) ?(warning = "") ~wording name =
  { is_name = name; is_disposition = disposition;
    is_platforms = platforms; is_acquires = acquires;
    is_cleanup = cleanup; is_commit = commit; is_wording = wording;
    is_warning = warning }

(* Host callbacks: perform one named step; cleanup one acquired
   resource. Both may fail with wording; cleanup failure never
   replaces the primary error (upstream drops ignore errors,
   e.g. TempDir close, janitor first_error only). *)
type host = {
  host_perform : string -> (unit, string) result;
  host_cleanup : string -> (unit, string) result;
  host_warn : string -> unit;
}

type trace_event =
  | Trace_ran of string
  | Trace_skipped_gated of string
  | Trace_warned of string * string (* step, warning *)
  | Trace_failed of string * string (* step, error *)
  | Trace_terminal of string
  | Trace_committed of string
  | Trace_cleanup of string (* cleanup action *)
  | Trace_cleanup_failed of string * string

type interp_outcome =
  | Interp_committed of trace_event list
  | Interp_terminal of string * trace_event list (* step, trace *)
  | Interp_failed of {
      if_step : string;
      if_error : string;
      if_trace : trace_event list;
    }

let trace_event_name = function
  | Trace_ran n -> "ran:" ^ n
  | Trace_skipped_gated n -> "skipped:" ^ n
  | Trace_warned (n, _) -> "warned:" ^ n
  | Trace_failed (n, _) -> "failed:" ^ n
  | Trace_terminal n -> "terminal:" ^ n
  | Trace_committed n -> "committed:" ^ n
  | Trace_cleanup n -> "cleanup:" ^ n
  | Trace_cleanup_failed (n, _) -> "cleanup-failed:" ^ n

(* The interpreter. Invariants, each mirroring upstream:
   - steps run in plan order; a Fatal failure short-circuits:
     later steps never run, acquired resources clean up in
     reverse acquisition order (RAII drop order);
   - the failing step itself acquires nothing (its cleanup is
     not run) -- upstream `?` before the binding exists;
   - a commit step, once it succeeds, drops all pending
     cleanups: a committed transaction is never rolled back
     (WFP transaction commit, alias PATH set_var);
   - Warn_and_proceed failure emits the warning template and
     continues; the step acquires nothing on failure;
   - Terminal_never_returns success ends interpretation with
     NO cleanup (process exits / run_main never returns; drops
     do not run across process::exit);
   - Gated_fallthrough off-platform is skipped silently;
     on-platform it behaves as Fatal;
   - cleanup failures are traced but never mask the primary
     error, and remaining cleanups still run. *)
let run_interpreter ~platform host plan =
  let trace = ref [] in
  let emit e = trace := e :: !trace in
  let run_cleanups cleanups =
    List.iter
      (fun action ->
        match host.host_cleanup action with
        | Ok () -> emit (Trace_cleanup action)
        | Error err -> emit (Trace_cleanup_failed (action, err)))
      cleanups
  in
  let rec go cleanups = function
    | [] -> Interp_committed (List.rev !trace)
    | step :: rest ->
        let gated_out =
          step.is_platforms <> []
          && not (List.mem platform step.is_platforms)
        in
        if gated_out then begin
          emit (Trace_skipped_gated step.is_name);
          go cleanups rest
        end
        else
          match host.host_perform step.is_name with
          | Ok () -> (
              match step.is_disposition with
              | Terminal_never_returns ->
                  emit (Trace_terminal step.is_name);
                  Interp_terminal (step.is_name, List.rev !trace)
              | Fatal | Warn_and_proceed | Gated_fallthrough ->
                  emit (Trace_ran step.is_name);
                  let cleanups =
                    if step.is_commit then begin
                      emit (Trace_committed step.is_name);
                      []
                    end
                    else cleanups
                  in
                  let cleanups =
                    match step.is_cleanup with
                    | Some c -> c :: cleanups
                    | None -> cleanups
                  in
                  go cleanups rest)
          | Error err -> (
              match step.is_disposition with
              | Warn_and_proceed ->
                  let warning =
                    if step.is_warning = "" then err
                    else step.is_warning
                  in
                  host.host_warn warning;
                  emit (Trace_warned (step.is_name, warning));
                  go cleanups rest
              | Fatal | Terminal_never_returns | Gated_fallthrough ->
                  emit (Trace_failed (step.is_name, err));
                  run_cleanups cleanups;
                  Interp_failed
                    { if_step = step.is_name; if_error = err;
                      if_trace = List.rev !trace })
  in
  go [] plan

(* Lift a round-11 effect plan into interpreter steps unchanged
   (iron rule: same names, wording, acquires, cleanups). *)
let interp_of_effect_plan plan =
  List.map
    (fun (s : P.effect_step) ->
      istep ?acquires:s.P.fx_acquires ?cleanup:s.P.fx_cleanup
        ~wording:s.P.fx_wording s.P.fx_name)
    plan

(* Equivalence obligation between the two interpreters: on
   all-Fatal plans with no commits, run_interpreter over a host
   that fails exactly the named steps must agree with
   run_effect_plan on committed/failed step and cleanup order.
   Expressed as data so the selftest checks it without running
   any platform arm. *)
let interp_agrees_with_effect_plan plan failing =
  let host =
    { host_perform =
        (fun name ->
          if List.mem name failing then Error ("failed: " ^ name)
          else Ok ());
      host_cleanup = (fun _ -> Ok ());
      host_warn = (fun _ -> ()) }
  in
  let outcomes =
    List.map (fun n -> (n, Error ("failed: " ^ n))) failing
  in
  match
    ( run_interpreter ~platform:Host_linux host
        (interp_of_effect_plan plan),
      P.run_effect_plan plan outcomes )
  with
  | Interp_committed _, P.Effect_committed _ -> true
  | ( Interp_failed { if_step; if_trace; _ },
      P.Effect_failed { failed_step; cleanup; _ } ) ->
      if_step = failed_step
      && List.filter_map
           (function Trace_cleanup c -> Some c | _ -> None)
           if_trace
         = cleanup
  | _ -> false

(* Deterministic host for plan rehearsal: fails steps whose
   name is in [failing], records warnings. This is the host
   the integrator wires first (dry-run), before real syscalls. *)
let rehearsal_host ~failing warnings =
  { host_perform =
      (fun name ->
        if List.mem name failing then Error ("rehearsal: " ^ name)
        else Ok ());
    host_cleanup = (fun _ -> Ok ());
    host_warn = (fun w -> warnings := w :: !warnings) }

(* ================================================================= *)
(* 2. bin/main section-1 root wiring, executable                     *)
(*    Deepens the round-11 wiring plan (P.bin_main_wiring_plan,     *)
(*    13 rows) into the dispatch the integrator drops at the very   *)
(*    start of bin/main: arg0_dispatch_or_else order from           *)
(*    arg0/src/lib.rs, as an interpreter plan plus the pure         *)
(*    decisions each step makes. bin/main is NOT edited here.       *)
(* ================================================================= *)

let thread_stack_size_bytes = 16 * 1024 * 1024 (* async-utils *)
let main_thread_name = L.main_thread_name (* "codex-main" *)
let resume_token_env = E.arg0_resume_token_env (* OSC7577_TOKEN *)
let legacy_resume_token_env = E.arg0_legacy_resume_token_env
let lock_filename = E.arg0_lock_filename (* ".lock" *)

(* linux_startup_env::scrub_value: walk libc environ directly so
   DUPLICATE entries are scrubbed too; matching is exact
   "KEY=" prefix; the value bytes are overwritten in place with
   '*' (volatile stores, procfs-visible) BEFORE remove_var.
   Pure model over the raw environ entry list: returns the
   entries after scrub+remove for both keys, in order. Note the
   scrub happens per key in [OSC7577_TOKEN; PROGRAM_RESUME_TOKEN]
   order, each scrub immediately followed by its remove_var. *)
let scrub_environ_entry key entry =
  let prefix = key ^ "=" in
  let plen = String.length prefix in
  if String.length entry >= plen && String.sub entry 0 plen = prefix
  then prefix ^ String.make (String.length entry - plen) '*'
  else entry

let scrub_and_remove entries =
  let step entries key =
    let scrubbed = List.map (scrub_environ_entry key) entries in
    let prefix = key ^ "=" in
    let plen = String.length prefix in
    List.filter
      (fun e ->
        not
          (String.length e >= plen && String.sub e 0 plen = prefix))
      scrubbed
  in
  step (step entries resume_token_env) legacy_resume_token_env

(* exe_name: Path::file_name then to_str, "" when absent or
   non-UTF8. Modelled on the spelled argv0: basename after the
   last '/', "" for empty/trailing-slash argv0. The spelled
   parent matters for the inner-exe-fd arm: parent must be
   exactly "/proc/self/fd" as spelled, not resolved. *)
let argv0_basename argv0 =
  match String.rindex_opt argv0 '/' with
  | None -> argv0
  | Some i -> String.sub argv0 (i + 1) (String.length argv0 - i - 1)

let argv0_parent argv0 =
  match String.rindex_opt argv0 '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub argv0 0 i)

(* args_before_separator: argv[1..] up to but excluding the
   first "--" (take_while). The inner-exe-fd marker may follow
   network/mount verification options but never crosses "--". *)
let args_before_separator args =
  let rec go acc = function
    | [] -> List.rev acc
    | "--" :: _ -> List.rev acc
    | a :: rest -> go (a :: acc) rest
  in
  go [] args

(* Full section-1 classification, reusing L.classify_invocation
   (single source for arm precedence; bin/main must not
   re-encode it). *)
let classify_section1 ~platform argv =
  match argv with
  | [] ->
      L.classify_invocation ~platform ~argv0_parent:None
        ~exe_name:"" ~argv1:None ~args_before_separator:[]
  | argv0 :: rest ->
      L.classify_invocation ~platform
        ~argv0_parent:(argv0_parent argv0)
        ~exe_name:(argv0_basename argv0)
        ~argv1:(match rest with a :: _ -> Some a | [] -> None)
        ~args_before_separator:(args_before_separator rest)

(* The section-1 interpreter plan: one step per wiring-plan
   row, dispositions from upstream. Helper arms are Terminal
   (never return to CLI); PATH aliases and janitor are
   Warn_and_proceed; dotenv never fails the process (missing
   home/file/parse all fall through silently); set_var PATH
   and register_self_helper are commit points. *)
let section1_plan =
  [ istep ~wording:"(infallible: scrub + remove_var)"
      "1 scrub OSC7577_TOKEN then PROGRAM_RESUME_TOKEN";
    istep ~platforms:[ Host_linux ]
      ~disposition:Gated_fallthrough
      ~wording:"(infallible: init_spawn_helper)"
      "2 linux init_spawn_helper(args_os)";
    istep ~platforms:[ Host_linux ]
      ~disposition:Terminal_never_returns
      ~wording:"linux-sandbox run_main never returns"
      "3 inner-exe-fd arm";
    istep ~disposition:Terminal_never_returns
      ~wording:"linux-sandbox run_main never returns"
      "4 argv0 codex-linux-sandbox arm";
    istep ~disposition:Terminal_never_returns
      ~wording:"apply_patch main never returns"
      "5 argv0 apply_patch|applypatch arm";
    istep ~disposition:Terminal_never_returns
      ~wording:"MXC run_main exits (1000001/1/child; off-windows 1)"
      "6 argv1 --__codex-windows-mxc arm";
    istep ~platforms:[ Host_linux; Host_macos ]
      ~disposition:Terminal_never_returns
      ~wording:"arg0 exec helper main never returns"
      "7 argv1 --codex-run-as-arg0-exec-helper arm (unix)";
    istep ~disposition:Terminal_never_returns
      ~wording:"fs helper main never returns"
      "8 argv1 --codex-run-as-fs-helper arm";
    istep ~platforms:[ Host_windows ]
      ~disposition:Terminal_never_returns
      ~wording:"windows sandbox wrapper main never returns"
      "9 argv1 --run-as-windows-sandbox arm (windows)";
    istep ~disposition:Terminal_never_returns
      ~wording:E.arg0_core_apply_patch_missing_error
      "10 argv1 --codex-run-as-apply-patch arm (+PATCH, exit)";
    istep ~wording:"(infallible: dotenv failures fall through)"
      "11 load_dotenv CODEX_-filtered";
    istep ~disposition:Warn_and_proceed ~commit:true
      ~warning:"WARNING: proceeding, even though we could not \
                create PATH aliases: {err}"
      ~wording:"{io error from alias preparation}"
      "12 PATH package dir + aliases + guard (warn-and-proceed)";
    istep ~platforms:[ Host_linux ] ~commit:true
      ~disposition:Gated_fallthrough
      ~wording:"(infallible: register_self_helper)"
      "13 linux prepare_bundled_bwrap + register_self_helper";
    istep ~acquires:"codex-main thread + tokio runtime"
      ~cleanup:"join codex-main; resume_unwind on panic payload"
      ~wording:"{io error spawning codex-main thread}"
      "14 spawn codex-main thread (16MiB stack) + runtime";
    istep ~wording:"{main_fn error, forwarded unchanged}"
      "15 regular CLI main_fn(paths); guard drops after" ]

let section1_plan_count = List.length section1_plan

(* Which plan steps actually run for a classified arm: helper
   arms run steps 1-2 then their terminal step and nothing
   else; regular CLI runs 1-2, skips 3-10, runs 11-15. This is
   the executable form of the wiring-plan invariant "no arm
   may run after Cli.parse; section-1 is pre-CLI". *)
let section1_steps_for_arm = function
  | L.Arm_inner_exe_fd -> [ 1; 2; 3 ]
  | L.Arm_linux_sandbox -> [ 1; 2; 4 ]
  | L.Arm_apply_patch_arg0 -> [ 1; 2; 5 ]
  | L.Arm_windows_mxc -> [ 1; 2; 6 ]
  | L.Arm_arg0_exec_helper -> [ 1; 2; 7 ]
  | L.Arm_fs_helper -> [ 1; 2; 8 ]
  | L.Arm_windows_sandbox_wrapper -> [ 1; 2; 9 ]
  | L.Arm_core_apply_patch -> [ 1; 2; 10 ]
  | L.Arm_regular_cli -> [ 1; 2; 11; 12; 13; 14; 15 ]

(* load_dotenv / set_filtered, exact: only when find_codex_home
   succeeds, ~/.codex/.env is a file, and dotenvy opens it.
   Per entry: Io error with kind != InvalidData BREAKS the
   loop (other read errors may repeat); InvalidData (invalid
   UTF-8 line, consumed) and other parse errors CONTINUE.
   A key is set iff its ASCII-uppercase form does not start
   with "CODEX_" and it is not case-insensitively either
   resume-token name. Later duplicates overwrite earlier
   (set_var in iteration order). *)
type dotenv_entry =
  | Dotenv_kv of string * string
  | Dotenv_invalid_data (* consumed, continue *)
  | Dotenv_io_error (* kind != InvalidData, break *)
  | Dotenv_parse_error (* continue *)

let dotenv_key_allowed key =
  let upper = String.uppercase_ascii key in
  let has_codex_prefix =
    String.length upper >= 6 && String.sub upper 0 6 = "CODEX_"
  in
  (not has_codex_prefix)
  && String.lowercase_ascii key
     <> String.lowercase_ascii resume_token_env
  && String.lowercase_ascii key
     <> String.lowercase_ascii legacy_resume_token_env

let dotenv_set_filtered entries =
  let rec go acc = function
    | [] -> List.rev acc
    | Dotenv_io_error :: _ -> List.rev acc
    | (Dotenv_invalid_data | Dotenv_parse_error) :: rest ->
        go acc rest
    | Dotenv_kv (k, v) :: rest ->
        if dotenv_key_allowed k then go ((k, v) :: acc) rest
        else go acc rest
  in
  go [] entries

(* PATH construction, exact: path_env_with_entry prepends with
   ':' (unix) / ';' (windows); capacity is entry + 1 + existing
   when existing is Some (even empty string: separator still
   pushed). prepare_path_env_var_with_aliases: package path
   dir is prepended to existing PATH first and passed to alias
   preparation; on alias failure the warning prints, guard is
   None, and the PACKAGE path (not the original) survives. *)
let path_separator = function Host_windows -> ";" | _ -> ":"

let path_env_with_entry ~platform entry existing =
  match existing with
  | None -> entry
  | Some rest -> entry ^ path_separator platform ^ rest

type alias_outcome =
  | Aliases_ok of string (* updated PATH, guard held *)
  | Aliases_failed of string option
      (* warning printed; surviving PATH = package path *)

let prepare_path_env_var_with_aliases ~platform ~package_dir
    ~existing ~alias_result =
  let package_path =
    Option.map
      (fun dir -> path_env_with_entry ~platform dir existing)
      package_dir
  in
  match alias_result with
  | Ok updated -> Aliases_ok updated
  | Error err ->
      ignore err;
      Aliases_failed package_path

let alias_failure_warning = E.arg0_alias_failure_warning

(* validate_codex_home_for_aliases (release builds): CODEX_HOME
   under the system temp dir is InvalidInput with the insta-
   snapshotted wording; debug builds skip the check entirely
   (cfg(not(debug_assertions))). starts_with is component-wise:
   "/tmpfoo" is not under "/tmp". *)
let path_starts_with ~prefix path =
  prefix = path
  || (String.length path > String.length prefix
      && String.sub path 0 (String.length prefix) = prefix
      && (prefix = "/"
          || path.[String.length prefix] = '/'))

let validate_codex_home_for_aliases ~debug ~codex_home ~temp_root =
  if debug then Ok ()
  else if path_starts_with ~prefix:temp_root codex_home then
    Error
      (Printf.sprintf
         "Cannot create Codex helper binaries because CODEX_HOME \
          resolves to %S under the system temporary directory %S. \
          Set CODEX_HOME to an existing writable directory outside \
          the system temporary directory."
         codex_home temp_root)
  else Ok ()

(* prepare_aliases_in_home order: create_dir_all(home);
   tmp/arg0-<OS> (per-OS root, legacy tmp/arg0 untouched);
   unix chmod 0o700; janitor best-effort (warning only);
   tempdir prefix "codex-arg0"; open .lock read+write+create
   truncate=false; try_lock (fatal on contention here --
   unlike janitor); per alias name current_exe + symlink
   (unix) / .bat script (windows); PATH prepend; paths record.
   Alias names: apply_patch, applypatch, plus
   codex-linux-sandbox on Linux only. *)
let alias_names ~platform =
  [ "apply_patch"; "applypatch" ]
  @ (if platform = Host_linux then [ "codex-linux-sandbox" ]
     else [])

let arg0_temp_root ~platform codex_home =
  let os =
    match platform with
    | Host_linux -> "linux"
    | Host_macos -> "macos"
    | Host_windows -> "windows"
  in
  codex_home ^ "/tmp/arg0-" ^ os

let windows_batch_script exe =
  "@echo off\n\"" ^ exe ^ "\" --codex-run-as-apply-patch %*\n"

(* Arg0DispatchPaths + guard lifetime: main_execve_wrapper_exe
   is always None (retired); codex_linux_sandbox_exe is the
   alias path on Linux, None elsewhere; linux_sandbox_exe_path
   prefers the alias, falls back to current_exe. Guard fields
   drop lock BEFORE temp dir (NFS .nfs* avoidance) and the
   guard is held across the whole async main. *)
type arg0_dispatch_paths = {
  paths_self_exe : string option;
  paths_linux_sandbox_exe : string option;
  paths_main_execve_wrapper_exe : string option;
}

let linux_sandbox_exe_path ~guard_alias ~current_exe =
  match guard_alias with Some _ -> guard_alias | None -> current_exe

let dispatch_paths ~platform ~guard_alias ~current_exe =
  { paths_self_exe = current_exe;
    paths_linux_sandbox_exe =
      (if platform = Host_linux then
         linux_sandbox_exe_path ~guard_alias ~current_exe
       else None);
    paths_main_execve_wrapper_exe = None }

let guard_drop_order = [ "close .lock file"; "remove temp dir" ]

(* janitor_cleanup decision per entry: non-dir skip; no .lock
   file skip; lock held (WouldBlock) skip; windows sharing
   violation 32 on open skip; NotFound anywhere skip; other
   errors recorded as first_error only, cleanup continues.
   Removal: unix rename-while-locked into a fresh TempDir,
   drop lock, close; windows drop handle then remove_dir_all.
   read_dir NotFound on the root is Ok. *)
type janitor_entry =
  | Janitor_not_dir
  | Janitor_no_lock
  | Janitor_lock_held
  | Janitor_sharing_violation (* windows raw os error 32 *)
  | Janitor_vanished (* NotFound after listing *)
  | Janitor_stale (* unlocked lock: remove *)
  | Janitor_error of string

type janitor_action =
  | Janitor_skip
  | Janitor_remove_unix
  | Janitor_remove_windows
  | Janitor_record_first_error of string

let janitor_decide ~platform = function
  | Janitor_not_dir | Janitor_no_lock | Janitor_lock_held
  | Janitor_sharing_violation | Janitor_vanished ->
      Janitor_skip
  | Janitor_stale ->
      if platform = Host_windows then Janitor_remove_windows
      else Janitor_remove_unix
  | Janitor_error e -> Janitor_record_first_error e

let janitor_first_error entries =
  let rec go = function
    | [] -> None
    | Janitor_error e :: _ -> Some e
    | _ :: rest -> go rest
  in
  go entries

(* arg0_dispatch_or_else tail: register_self_helper only on
   Linux and only when current_exe resolves (seal_bwrap result
   and alias-or-None passed through); codex-main thread spawn
   failure is `?` (io error); join Ok forwards main_fn result
   unchanged; join Err resume_unwinds the panic payload --
   the panic is never converted to an error value. *)
type main_join =
  | Main_returned of (unit, string) result
  | Main_panicked of string (* payload, resume_unwind *)

let main_join_outcome = function
  | Main_returned r -> r
  | Main_panicked payload ->
      Error ("resume_unwind: " ^ payload)

let register_self_helper_applies ~platform ~current_exe =
  platform = Host_linux && current_exe <> None

(* ================================================================= *)
(* 3. Platform spawn execution semantics (seatbelt/windows/MXC/WFP)  *)
(*    spawn.rs spawn_process as an interpreter instance, plus the   *)
(*    round-11 backend plans driven through the section-1           *)
(*    interpreter with their commit/warn/terminal dispositions.     *)
(* ================================================================= *)

(* spawn_process exact: finish_spawn wraps with
   respond_to_terminal_queries iff tty -- on BOTH arms,
   including the windows session arm (.map(finish_spawn)).
   WindowsRestrictedToken is checked first and never falls
   through; off-windows it bails with the unavailable wording
   even when tty. timeout_ms is hard-coded None; overrides
   default to empty slices / false. *)
type spawn_request_shape = {
  sr_sandbox_is_windows_restricted_token : bool;
  sr_tty : bool;
  sr_stdin_open : bool;
  sr_has_windows_request : bool;
  sr_program_utf8 : bool;
  sr_codex_home_ok : bool;
}

type spawn_execution =
  | Spawn_exec_windows_session of { tty_wrap : bool }
  | Spawn_exec_pty of { tty_wrap : bool }
  | Spawn_exec_pipe_stdin_open
  | Spawn_exec_pipe_no_stdin
  | Spawn_exec_error of string

let spawn_process_execution ~platform req =
  if req.sr_sandbox_is_windows_restricted_token then
    if platform <> Host_windows then
      Spawn_exec_error P.spawn_off_windows_error
    else if not req.sr_has_windows_request then
      Spawn_exec_error "missing Windows sandbox spawn request"
    else if not req.sr_codex_home_ok then
      Spawn_exec_error
        "windows sandbox: failed to resolve codex_home"
    else if not req.sr_program_utf8 then
      Spawn_exec_error "Windows sandbox program path is not UTF-8"
    else Spawn_exec_windows_session { tty_wrap = req.sr_tty }
  else if req.sr_tty then Spawn_exec_pty { tty_wrap = true }
  else if req.sr_stdin_open then Spawn_exec_pipe_stdin_open
  else Spawn_exec_pipe_no_stdin

(* Backend plans as interpreter instances. Seatbelt: no session
   object, no commit -- failure anywhere before spawn leaves
   nothing to clean; after spawn the session drop reaps.
   Windows setup: singleflight shared error (concurrent
   callers observe the same failure), mutex + UAC 1223 cancel
   is fatal, verify-after-exit. WFP: install is a transaction
   (abort-on-drop until commit; commit is the commit point).
   MXC: prepare report bits commit before launch; run_main
   exits are terminal. *)
let seatbelt_spawn_plan =
  interp_of_effect_plan P.seatbelt_live_effect_plan

let windows_setup_plan =
  interp_of_effect_plan P.windows_setup_effect_plan

let acl_edit_plan = interp_of_effect_plan P.acl_edit_effect_plan
let token_plan = interp_of_effect_plan P.token_effect_plan
let desktop_plan = interp_of_effect_plan P.desktop_effect_plan

let wfp_install_plan =
  (* Mark the transaction commit step: after it, abort-on-drop
     cleanup must not run. Identified by name from round 11. *)
  List.map
    (fun s ->
      if
        String.length s.is_name >= 6
        && String.sub s.is_name 0 6 = "commit"
      then { s with is_commit = true }
      else s)
    (interp_of_effect_plan P.wfp_install_effect_plan)

let mxc_launch_plan =
  List.map
    (fun s ->
      if
        String.length s.is_name >= 24
        && String.sub s.is_name 0 24
           = "v1::spawn_with_extended_"
      then { s with is_commit = true }
      else s)
    (interp_of_effect_plan P.mxc_launch_effect_plan)

(* Failure-injection rehearsal over every backend plan: the
   trace a platform pass must reproduce when step k fails.
   Pure data; no platform arm executes. *)
let backend_plans =
  [ ("seatbelt", seatbelt_spawn_plan);
    ("windows-setup", windows_setup_plan);
    ("acl", acl_edit_plan); ("token", token_plan);
    ("desktop", desktop_plan); ("wfp-install", wfp_install_plan);
    ("mxc-launch", mxc_launch_plan) ]

let rehearse_backend ~platform name failing =
  match List.assoc_opt name backend_plans with
  | None -> None
  | Some plan ->
      let warnings = ref [] in
      Some
        (run_interpreter ~platform
           (rehearsal_host ~failing warnings)
           plan)

(* Spawn exit-code taxonomy (windows/MXC), exact ranges:
   1_000_001 prepare failure, 1_000_002..1_000_006 staged
   failures, 1_100_000 + win32 error for spawn failures.
   Off-windows MXC run_main prints refusal and exits 1;
   wait failure exits 1; otherwise the child code passes
   through unchanged. *)
let mxc_prepare_exit = 1_000_001
let mxc_spawn_exit_base = 1_100_000

let mxc_spawn_exit_code win32_error =
  mxc_spawn_exit_base + win32_error

let mxc_run_main_exit ~platform ~prepare_ok ~wait_ok ~child_code =
  if platform <> Host_windows then 1
  else if not prepare_ok then mxc_prepare_exit
  else if not wait_ok then 1
  else child_code

(* WFP transaction outcome: filters added before commit are
   removed by abort-on-drop in reverse add order; after
   commit, remove is the explicit wfp_remove path (1000ms
   wait, count rule from round 11). *)
type wfp_txn_outcome =
  | Wfp_committed of int (* filter count *)
  | Wfp_aborted of int (* filters rolled back *)

let wfp_txn_outcome ~added ~commit_ok =
  if commit_ok then Wfp_committed added else Wfp_aborted added

(* ================================================================= *)
(* 4. tree-sitter parser.c table extraction semantics                *)
(*    parser.c is generated (tree-sitter CLI from grammar.js) and   *)
(*    never hand-edited; regeneration is the only mutation path.    *)
(*    Round 11 registered the extraction contract (compile as C TU, *)
(*    read via ts_language_* accessors); this is the pure text      *)
(*    extractor over the generated shape, so table identity can be  *)
(*    audited and compared (section 5) without loading a grammar:   *)
(*    #define counts, symbol enum, ts_symbol_names designated       *)
(*    initializers, ts_symbol_metadata flags, ts_field_names,      *)
(*    lex-mode / parse-table presence, entry + scanner symbols.     *)
(* ================================================================= *)

let ts_core_version = "0.25.10"
let ts_bash_version = "0.25"
let ts_powershell_version = "=0.26.4"
(* tree-sitter core 0.25 ABI: LANGUAGE_VERSION 15, minimum
   compatible 13; set_language rejects outside [13, 15]. *)
let ts_abi_current = 15
let ts_abi_min_compatible = 13

let ts_abi_accepted version =
  version >= ts_abi_min_compatible && version <= ts_abi_current

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r')
  do
    incr i
  done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else if m > n then false
  else begin
    let found = ref false in
    for i = 0 to n - m do
      if (not !found) && String.sub s i m = sub then found := true
    done;
    !found
  end

let split_lines s = String.split_on_char '\n' s

(* #define NAME value -- integer defines only; a non-integer or
   absent define is None, never guessed. *)
let extract_defines text =
  List.filter_map
    (fun line ->
      let line = trim line in
      if
        String.length line > 8
        && String.sub line 0 8 = "#define "
      then
        match
          String.split_on_char ' '
            (trim (String.sub line 8 (String.length line - 8)))
          |> List.filter (fun p -> p <> "")
        with
        | name :: value :: _ -> (
            match int_of_string_opt value with
            | Some v -> Some (name, v)
            | None -> None)
        | _ -> None
      else None)
    (split_lines text)

type ts_counts = {
  tc_language_version : int option;
  tc_state_count : int option;
  tc_large_state_count : int option;
  tc_symbol_count : int option;
  tc_alias_count : int option;
  tc_token_count : int option;
  tc_external_token_count : int option;
  tc_field_count : int option;
  tc_max_alias_sequence_length : int option;
  tc_production_id_count : int option;
}

let counts_of_defines defines =
  let get n = List.assoc_opt n defines in
  { tc_language_version = get "LANGUAGE_VERSION";
    tc_state_count = get "STATE_COUNT";
    tc_large_state_count = get "LARGE_STATE_COUNT";
    tc_symbol_count = get "SYMBOL_COUNT";
    tc_alias_count = get "ALIAS_COUNT";
    tc_token_count = get "TOKEN_COUNT";
    tc_external_token_count = get "EXTERNAL_TOKEN_COUNT";
    tc_field_count = get "FIELD_COUNT";
    tc_max_alias_sequence_length =
      get "MAX_ALIAS_SEQUENCE_LENGTH";
    tc_production_id_count = get "PRODUCTION_ID_COUNT" }

(* Symbol enum: enum ts_symbol_identifiers { sym_x, aux_sym_y,
   anon_sym_z, ... }; entries may carry explicit = n. Order is
   symbol id order; aux_ = hidden auxiliary, anon_ = anonymous
   token, sym_ = named (metadata decides visibility). *)
type ts_symbol_kind = Ts_sym_named | Ts_sym_aux | Ts_sym_anon

type ts_symbol = {
  tsym_ident : string;
  tsym_kind : ts_symbol_kind;
  tsym_name : string option; (* from ts_symbol_names *)
  tsym_visible : bool option; (* from ts_symbol_metadata *)
  tsym_named_flag : bool option;
  tsym_supertype : bool option;
}

let symbol_kind_of_ident ident =
  if
    String.length ident >= 9
    && String.sub ident 0 9 = "anon_sym_"
  then Ts_sym_anon
  else if
    String.length ident >= 8
    && String.sub ident 0 8 = "aux_sym_"
  then Ts_sym_aux
  else Ts_sym_named

(* Extract the brace block following a marker, by brace depth.
   Generated parser.c tables are flat; nested braces (metadata
   entries) are kept for the caller to split. *)
let brace_block_after text marker =
  let n = String.length text and m = String.length marker in
  let start = ref None in
  for i = 0 to n - m do
    if !start = None && String.sub text i m = marker then
      start := Some (i + m)
  done;
  match !start with
  | None -> None
  | Some from -> (
      let open_at = ref None in
      for i = from to n - 1 do
        if !open_at = None && text.[i] = '{' then open_at := Some i
      done;
      match !open_at with
      | None -> None
      | Some o ->
          let depth = ref 0 and close_at = ref None in
          for i = o to n - 1 do
            if !close_at = None then begin
              if text.[i] = '{' then incr depth
              else if text.[i] = '}' then begin
                decr depth;
                if !depth = 0 then close_at := Some i
              end
            end
          done;
          (match !close_at with
           | None -> None
           | Some c -> Some (String.sub text (o + 1) (c - o - 1))))

let split_top_commas block =
  let parts = ref [] and cur = Buffer.create 64 in
  let depth = ref 0 and in_string = ref false in
  String.iter
    (fun ch ->
      if ch = '"' then in_string := not !in_string;
      if not !in_string then begin
        if ch = '{' || ch = '[' then incr depth
        else if ch = '}' || ch = ']' then decr depth
      end;
      if ch = ',' && !depth = 0 && not !in_string then begin
        parts := Buffer.contents cur :: !parts;
        Buffer.clear cur
      end
      else Buffer.add_char cur ch)
    block;
  let last = trim (Buffer.contents cur) in
  if last <> "" then parts := last :: !parts;
  List.rev_map trim !parts |> List.filter (fun p -> p <> "")

let extract_symbol_idents text =
  match brace_block_after text "enum ts_symbol_identifiers" with
  | None -> []
  | Some block ->
      split_top_commas block
      |> List.map (fun entry ->
             (* strip explicit = n and trailing comments *)
             let entry =
               match String.index_opt entry '=' with
               | Some i -> trim (String.sub entry 0 i)
               | None -> trim entry
             in
             entry)
      |> List.filter (fun e -> e <> "")

(* Designated string table: [ident] = name entries
   (ts_symbol_names / ts_field_names). C escapes in names are
   kept verbatim except quote/backslash escapes, unescaped,
   since anonymous token names are punctuation spellings. *)
let unescape_c_string s =
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  while !i < String.length s do
    if s.[!i] = '\\' && !i + 1 < String.length s then begin
      Buffer.add_char buf s.[!i + 1];
      i := !i + 2
    end
    else begin
      Buffer.add_char buf s.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let extract_designated_strings text table =
  match brace_block_after text table with
  | None -> []
  | Some block ->
      split_top_commas block
      |> List.filter_map (fun entry ->
             match
               ( String.index_opt entry '[',
                 String.index_opt entry ']',
                 String.index_opt entry '"' )
             with
             | Some lb, Some rb, Some q1 when rb > lb && q1 > rb ->
                 let ident =
                   trim (String.sub entry (lb + 1) (rb - lb - 1))
                 in
                 let rest =
                   String.sub entry (q1 + 1)
                     (String.length entry - q1 - 1)
                 in
                 (match String.rindex_opt rest '"' with
                  | Some q2 ->
                      Some
                        ( ident,
                          unescape_c_string
                            (String.sub rest 0 q2) )
                  | None -> None)
             | _ -> None)

(* ts_symbol_metadata: positional entries
   { .visible = true, .named = true, .supertype = false } in
   symbol id order. *)
let extract_metadata text =
  match brace_block_after text "ts_symbol_metadata" with
  | None -> []
  | Some block ->
      split_top_commas block
      |> List.map (fun entry ->
             let flag name =
               if contains_sub entry ("." ^ name ^ " = true") then
                 Some true
               else if contains_sub entry ("." ^ name ^ " = false")
               then Some false
               else None
             in
             (flag "visible", flag "named", flag "supertype"))

type ts_extraction = {
  tx_counts : ts_counts;
  tx_symbols : ts_symbol list;
  tx_field_names : (string * string) list;
  tx_has_parse_table : bool;
  tx_has_small_parse_table : bool;
  tx_has_lex_modes : bool;
  tx_has_primary_state_ids : bool;
  tx_entry_symbol : string option; (* tree_sitter_<lang> *)
  tx_scanner_symbols : string list;
}

let extract_parser_c ~language text =
  let defines = extract_defines text in
  let idents = extract_symbol_idents text in
  let names = extract_designated_strings text "ts_symbol_names" in
  let metadata = extract_metadata text in
  let symbols =
    List.mapi
      (fun i ident ->
        let visible, named_flag, supertype =
          match List.nth_opt metadata i with
          | Some m -> m
          | None -> (None, None, None)
        in
        { tsym_ident = ident;
          tsym_kind = symbol_kind_of_ident ident;
          tsym_name = List.assoc_opt ident names;
          tsym_visible = visible; tsym_named_flag = named_flag;
          tsym_supertype = supertype })
      idents
  in
  let entry = "tree_sitter_" ^ language in
  let scanner_prefix = "tree_sitter_" ^ language ^ "_external_scanner_" in
  { tx_counts = counts_of_defines defines;
    tx_symbols = symbols;
    tx_field_names =
      extract_designated_strings text "ts_field_names";
    tx_has_parse_table = contains_sub text "ts_parse_table";
    tx_has_small_parse_table =
      contains_sub text "ts_small_parse_table";
    tx_has_lex_modes = contains_sub text "ts_lex_modes";
    tx_has_primary_state_ids =
      contains_sub text "ts_primary_state_ids";
    tx_entry_symbol =
      (if contains_sub text entry then Some entry else None);
    tx_scanner_symbols =
      List.filter
        (fun suffix -> contains_sub text (scanner_prefix ^ suffix))
        [ "create"; "destroy"; "scan"; "serialize"; "deserialize" ]
      |> List.map (fun suffix -> scanner_prefix ^ suffix) }

(* Extraction validation, fail-closed in pipeline order
   (round-11 stages 4-6,10): ABI gate, counts present and
   consistent (symbol enum length = SYMBOL_COUNT, field table
   length = FIELD_COUNT when present, TOKEN_COUNT <=
   SYMBOL_COUNT, LARGE_STATE_COUNT <= STATE_COUNT), entry
   symbol present, every allowlisted kind resolves to a named
   visible symbol and every allowlisted punct to an anonymous
   symbol name. First failure is the whole verdict. *)
type ts_validation =
  | Ts_valid
  | Ts_invalid of string

let validate_extraction ~allowed_named ~allowed_punct tx =
  let c = tx.tx_counts in
  let named_names =
    List.filter_map
      (fun s ->
        match (s.tsym_kind, s.tsym_name) with
        | Ts_sym_named, Some n -> Some n
        | _ -> None)
      tx.tx_symbols
  in
  let anon_names =
    List.filter_map
      (fun s ->
        match (s.tsym_kind, s.tsym_name) with
        | Ts_sym_anon, Some n -> Some n
        | _ -> None)
      tx.tx_symbols
  in
  match c.tc_language_version with
  | None -> Ts_invalid "missing LANGUAGE_VERSION"
  | Some v when not (ts_abi_accepted v) ->
      Ts_invalid
        (Printf.sprintf "ABI version %d outside [%d, %d]" v
           ts_abi_min_compatible ts_abi_current)
  | Some _ -> (
      match c.tc_symbol_count with
      | None -> Ts_invalid "missing SYMBOL_COUNT"
      | Some n when n <> List.length tx.tx_symbols ->
          Ts_invalid
            (Printf.sprintf
               "SYMBOL_COUNT %d != symbol enum length %d" n
               (List.length tx.tx_symbols))
      | Some _ -> (
          match (c.tc_token_count, c.tc_symbol_count) with
          | Some t, Some s when t > s ->
              Ts_invalid "TOKEN_COUNT > SYMBOL_COUNT"
          | _ -> (
              match
                (c.tc_large_state_count, c.tc_state_count)
              with
              | Some l, Some s when l > s ->
                  Ts_invalid "LARGE_STATE_COUNT > STATE_COUNT"
              | _ -> (
                  match tx.tx_entry_symbol with
                  | None -> Ts_invalid "missing entry symbol"
                  | Some _ ->
                      if
                        List.exists
                          (fun k -> not (List.mem k named_names))
                          allowed_named
                      then
                        Ts_invalid
                          "allowlisted kind not a named symbol"
                      else if
                        List.exists
                          (fun k -> not (List.mem k anon_names))
                          allowed_punct
                      then
                        Ts_invalid
                          "allowlisted punct not an anonymous symbol"
                      else Ts_valid))))

(* ================================================================= *)
(* 5. Precomputed table comparison                                   *)
(*    A precomputed table is the checked-in expectation for a       *)
(*    generated artifact (parser.c extraction, seatbelt template,   *)
(*    seccomp rule table): ordered (key, value) entries plus a      *)
(*    content hash. Comparison is exact and ordered -- a reorder    *)
(*    is a diff even when the set is identical, because symbol ids   *)
(*    / rule order are semantics. Verdict is fail-closed: any diff   *)
(*    rejects, first diff reported with its class.                  *)
(* ================================================================= *)

type precomputed = {
  pc_name : string;
  pc_entries : (string * string) list;
  pc_hash : string; (* FNV-1a 64 hex, R.hash_path shape *)
}

let precomputed_hash entries =
  Printf.sprintf "%016Lx"
    (R.hash_path
       (String.concat "\n"
          (List.map (fun (k, v) -> k ^ "=" ^ v) entries)))

let make_precomputed name entries =
  { pc_name = name; pc_entries = entries;
    pc_hash = precomputed_hash entries }

type pc_diff =
  | Pc_count_mismatch of int * int (* expected, actual *)
  | Pc_missing of string (* key only in expected *)
  | Pc_extra of string (* key only in actual *)
  | Pc_value_changed of string * string * string
      (* key, expected, actual *)
  | Pc_reordered of string * int * int
      (* key, expected index, actual index *)
  | Pc_hash_mismatch of string * string

let pc_diff_name = function
  | Pc_count_mismatch (e, a) ->
      Printf.sprintf "count: expected %d, actual %d" e a
  | Pc_missing k -> "missing: " ^ k
  | Pc_extra k -> "extra: " ^ k
  | Pc_value_changed (k, e, a) ->
      Printf.sprintf "changed: %s: %S -> %S" k e a
  | Pc_reordered (k, e, a) ->
      Printf.sprintf "reordered: %s: index %d -> %d" k e a
  | Pc_hash_mismatch (e, a) ->
      Printf.sprintf "hash: expected %s, actual %s" e a

(* Ordered comparison: walk both lists in lockstep; on key
   mismatch classify missing/extra/reordered by membership;
   value mismatch at the same key is a change. All diffs are
   collected in walk order; count mismatch is reported first
   when lengths differ. Hash is checked last and only when
   entries agree (a hash diff with equal entries means the
   precomputed record itself is stale/corrupt). *)
let compare_precomputed expected actual_entries =
  let exp = expected.pc_entries in
  let diffs = ref [] in
  if List.length exp <> List.length actual_entries then
    diffs :=
      Pc_count_mismatch
        (List.length exp, List.length actual_entries)
      :: !diffs;
  let index_of key entries =
    let rec go i = function
      | [] -> None
      | (k, _) :: _ when k = key -> Some i
      | _ :: rest -> go (i + 1) rest
    in
    go 0 entries
  in
  List.iteri
    (fun i (k, v) ->
      match List.assoc_opt k actual_entries with
      | None -> diffs := Pc_missing k :: !diffs
      | Some av ->
          if av <> v then
            diffs := Pc_value_changed (k, v, av) :: !diffs
          else
            match index_of k actual_entries with
            | Some j when j <> i ->
                diffs := Pc_reordered (k, i, j) :: !diffs
            | _ -> ())
    exp;
  List.iter
    (fun (k, _) ->
      if not (List.mem_assoc k exp) then
        diffs := Pc_extra k :: !diffs)
    actual_entries;
  let diffs = List.rev !diffs in
  if diffs = [] then begin
    let actual_hash = precomputed_hash actual_entries in
    if actual_hash <> expected.pc_hash then
      [ Pc_hash_mismatch (expected.pc_hash, actual_hash) ]
    else []
  end
  else diffs

let precomputed_matches expected actual_entries =
  compare_precomputed expected actual_entries = []

(* Extraction -> precomputed entries: counts first (fixed
   order), then symbols in id order, then fields. This is the
   table a grammar pin bump must diff against. *)
let extraction_entries tx =
  let c = tx.tx_counts in
  let count name = function
    | Some v -> [ (name, string_of_int v) ]
    | None -> []
  in
  count "LANGUAGE_VERSION" c.tc_language_version
  @ count "STATE_COUNT" c.tc_state_count
  @ count "LARGE_STATE_COUNT" c.tc_large_state_count
  @ count "SYMBOL_COUNT" c.tc_symbol_count
  @ count "TOKEN_COUNT" c.tc_token_count
  @ count "EXTERNAL_TOKEN_COUNT" c.tc_external_token_count
  @ count "FIELD_COUNT" c.tc_field_count
  @ List.mapi
      (fun i s ->
        ( Printf.sprintf "symbol[%d]" i,
          s.tsym_ident ^ "="
          ^ Option.value s.tsym_name ~default:"<unnamed>" ))
      tx.tx_symbols
  @ List.map
      (fun (ident, name) -> ("field:" ^ ident, name))
      tx.tx_field_names

(* ================================================================= *)
(* 6. Crate goldens semantics (insta inline snapshots)               *)
(*    Workspace pin insta 1.46.3. The sandbox-adjacent crates       *)
(*    carry exactly one inline snapshot (arg0 temporary-home        *)
(*    wording) and pretty_assertions assert_eq elsewhere; both      *)
(*    compare byte-exact with NO normalization: CRLF, trailing       *)
(*    newline, and quoting are all significant. Update modes        *)
(*    decide whether a mismatch rewrites, writes .snap.new, or      *)
(*    fails; CI forces no-update.                                   *)
(* ================================================================= *)

let insta_version = "1.46.3"

type golden_update_mode =
  | Golden_auto (* default: write .snap.new, fail *)
  | Golden_always (* rewrite snapshot, pass *)
  | Golden_no (* never write, fail on mismatch *)
  | Golden_new (* accept new snapshots only *)
  | Golden_unseen (* accept unseen, fail on changed *)

(* INSTA_UPDATE parsing; CI=true forces no unless INSTA_UPDATE
   is set explicitly. Unknown values fall back to auto. *)
let golden_update_mode ~insta_update ~ci =
  match insta_update with
  | Some "always" -> Golden_always
  | Some "no" -> Golden_no
  | Some "new" -> Golden_new
  | Some "unseen" -> Golden_unseen
  | Some "auto" -> Golden_auto
  | Some _ -> Golden_auto
  | None -> if ci then Golden_no else Golden_auto

type golden_verdict =
  | Golden_match
  | Golden_mismatch_fail of string (* first-diff description *)
  | Golden_mismatch_rewrite (* always mode *)
  | Golden_mismatch_snap_new (* auto mode: .snap.new written *)
  | Golden_new_accepted

(* First differing byte: offset, line, column (1-based), and
   the expected/actual bytes (None at end-of-input). *)
let first_diff expected actual =
  let n = String.length expected and m = String.length actual in
  let rec go i =
    if i >= n && i >= m then None
    else if i >= n then Some (i, None, Some actual.[i])
    else if i >= m then Some (i, Some expected.[i], None)
    else if expected.[i] <> actual.[i] then
      Some (i, Some expected.[i], Some actual.[i])
    else go (i + 1)
  in
  match go 0 with
  | None -> None
  | Some (offset, e, a) ->
      let line = ref 1 and col = ref 1 in
      for i = 0 to offset - 1 do
        if expected.[i] = '\n' then begin
          incr line;
          col := 1
        end
        else incr col
      done;
      Some (offset, !line, !col, e, a)

let golden_compare ~mode ~snapshot_exists ~expected ~actual =
  if expected = actual then Golden_match
  else if not snapshot_exists then
    match mode with
    | Golden_always | Golden_new | Golden_unseen ->
        Golden_new_accepted
    | Golden_auto -> Golden_mismatch_snap_new
    | Golden_no -> Golden_mismatch_fail "snapshot missing"
  else
    match mode with
    | Golden_always -> Golden_mismatch_rewrite
    | Golden_auto -> Golden_mismatch_snap_new
    | Golden_no | Golden_new | Golden_unseen -> (
        match first_diff expected actual with
        | Some (offset, line, col, _, _) ->
            Golden_mismatch_fail
              (Printf.sprintf
                 "first diff at byte %d (line %d, col %d)" offset
                 line col)
        | None -> Golden_match)

(* Inline snapshot naming/shape: assert_snapshot!(value, @"...")
   lives in the test source; file snapshots are
   snapshots/<module>__<name>.snap with a YAML header
   (source/expression). The arg0 golden, verbatim: *)
let arg0_temp_home_golden =
  "Cannot create Codex helper binaries because CODEX_HOME \
   resolves to \"/system-temp/codex\" under the system temporary \
   directory \"/system-temp\". Set CODEX_HOME to an existing \
   writable directory outside the system temporary directory."

let golden_snapshot_filename ~module_path ~name =
  "snapshots/" ^ module_path ^ "__" ^ name ^ ".snap"

(* ================================================================= *)
(* 7. Precision corners                                              *)
(*    Numeric edges where 1:1 transcription silently diverges if    *)
(*    modelled with the wrong width or rounding.                    *)
(* ================================================================= *)

(* Unix exit status carries only the low 8 bits: MXC staged
   codes (1_000_001, 1_100_000+win32) truncate through a
   shell/wait status; the full code is only observable via
   the helper's own reporting. *)
let exit_status_truncate code = code land 0xff

(* Signal exit convention: 128 + signal (SIGSYS denial = 159,
   launcher-death SIGKILL = 137); signal 0 is not an exit. *)
let signal_exit_code signo = 128 + signo

(* spawn_exit_code addition is u32: win32 errors are u32, the
   sum wraps modulo 2^32 in release Rust arithmetic only if
   unchecked -- upstream uses plain +, so overflow panics in
   debug and wraps in release; modelled saturating at the
   u32 ceiling for the diagnostic table. *)
let u32_max = 4_294_967_295

let spawn_exit_code_u32 win32_error =
  let sum = mxc_spawn_exit_base + win32_error in
  if sum > u32_max then u32_max else sum

(* UTF-16 code-unit length for the 24_000 launch-payload
   threshold: astral characters count 2 (surrogate pair),
   BMP count 1; byte length is NOT the measure. Input is
   UTF-8; invalid sequences count 1 per byte (lossy). *)
let utf16_unit_count s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) (acc + 1)
      else if b < 0xe0 then go (i + 2) (acc + 1)
      else if b < 0xf0 then go (i + 3) (acc + 1)
      else if b < 0xf8 then go (i + 4) (acc + 2)
      else go (i + 1) (acc + 1)
  in
  go 0 0

let launch_payload_env_threshold_utf16 = 24_000

let launch_payload_uses_env total_utf16_units =
  total_utf16_units > launch_payload_env_threshold_utf16

(* Saturating timeout arithmetic: backoff 200ms * 2^n capped
   by deadline; multiplication saturates instead of wrapping
   (guardian retry, round 3). *)
let saturating_mul_cap ~cap a b =
  if a <= 0 || b <= 0 then 0
  else if a > cap / b then cap
  else min cap (a * b)

let backoff_ms ~attempt ~deadline_ms =
  let rec pow2 n acc =
    if n <= 0 then acc else pow2 (n - 1) (acc * 2)
  in
  saturating_mul_cap ~cap:deadline_ms 200 (pow2 attempt 1)

(* Port / fd / symbol widths: ports u16 (0 = ephemeral),
   TSSymbol u16 (SYMBOL_COUNT ceiling 65535), state ids u16
   in small parse table. *)
let port_valid p = p >= 0 && p <= 65_535
let symbol_count_fits_u16 n = n >= 0 && n <= 65_535

(* Approx token accounting (guardian transcript): 4 bytes per
   token, ceiling division, saturating. *)
let approx_tokens bytes = (bytes + 3) / 4

(* Round-12 tick list + remaining long tail. *)
type module_tick = {
  tick_upstream : string;
  tick_status : string;
  tick_where : string;
}

let round12_ticks =
  [ { tick_upstream = "arg0/src/lib.rs arg0_dispatch_or_else";
      tick_status = "executable dispatch (integrator wires bin/main)";
      tick_where = "section 2 plan + decisions" };
    { tick_upstream = "arg0/src/linux_startup_env.rs scrub_value";
      tick_status = "transcribed (duplicate-entry scrub)";
      tick_where = "section 2 scrub_environ_entry" };
    { tick_upstream = "sandboxing/src/spawn.rs spawn_process";
      tick_status = "executable arm order";
      tick_where = "section 3 spawn_process_execution" };
    { tick_upstream =
        "seatbelt/windows/MXC/WFP effect plans (round 11)";
      tick_status = "interpreter instances (P2 OCCX-057/058)";
      tick_where = "section 1 interpreter + section 3 plans" };
    { tick_upstream = "tree-sitter parser.c generated tables";
      tick_status = "pure text extractor + validation";
      tick_where = "section 4 extract_parser_c" };
    { tick_upstream = "precomputed table identity";
      tick_status = "ordered exact comparison + hash";
      tick_where = "section 5 compare_precomputed" };
    { tick_upstream = "insta inline snapshot (arg0 golden)";
      tick_status = "comparison + update-mode semantics";
      tick_where = "section 6 golden_compare" } ]

let round12_longtail =
  [ "bin/main section-1 wiring execution (integrator; plan + \
     executable dispatch in sections 1-2)";
    "real platform execution: macOS seatbelt spawn (OCCX-057), \
     Windows setup/ACL/token/desktop/WFP/MXC SDK (OCCX-058)";
    "tree-sitter C grammar compile + parser.c extraction from \
     the real generated files (extractor ready, section 4)";
    "precomputed tables for the pinned grammar versions \
     (compare ready, section 5; tables land with grammar)";
    "host error wording goldens byte-verify on platform \
     post-hard-rule" ]
