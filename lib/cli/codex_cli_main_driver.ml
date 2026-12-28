(* Cli round-13 semantics, sections 1-6: precision corners,
   main() prologue, executable root driver, helper mains, daemon
   entry and remote-control entry.  Split verbatim from
   codex_cli_executable_backend.ml (2026-12-23, 2000-line file rule); see
   that facade for the full upstream provenance (baseline
   52baeae) and reuse note.  No semantic change. *)

module P = Codex_cli_codec_hash_primitives
module D = Codex_cli_dispatch
module A0 = Codex_arg0
module Clap = Codex_clap
module Spec = Codex_cli_spec
module Daemon_bodies = Codex_cli_daemon_helper_bodies

let starts_with = P.starts_with
let lowercase = String.lowercase_ascii

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else begin
    let rec go i =
      if i + m > n then false
      else if String.sub haystack i m = needle then true
      else go (i + 1)
    in
    go 0
  end

let ( let* ) x f = match x with Ok v -> f v | Error _ as e -> e

(* ================================================================ *)
(* 1. Precision corners: anyhow / clap exit / broken pipe           *)
(* ================================================================ *)

(* anyhow::Error Debug rendering, which is what [fn main() ->
   anyhow::Result<()>] prints after the runtime's "Error: " prefix:
   the top message, then a blank line, "Caused by:" and either one
   indented cause or a numbered list when there are several.
   Multi-line messages/causes are indented continuation-wise. *)
type anyhow_error = {
  ae_message : string;
  ae_causes : string list;
  ae_bare : bool;
      (* eprintln!-and-exit(1) arms: no runtime "Error: " prefix,
         e.g. "Error parsing -c overrides: ..." *)
}

let anyhow msg = { ae_message = msg; ae_causes = []; ae_bare = false }

let bare_error msg = { ae_message = msg; ae_causes = []; ae_bare = true }

let anyhow_context ctx e =
  { ae_message = ctx; ae_causes = e.ae_message :: e.ae_causes; ae_bare = false }

let indent_block prefix s =
  String.split_on_char '\n' s
  |> List.map (fun line -> prefix ^ line)
  |> String.concat "\n"

let render_anyhow_debug e =
  match e.ae_causes with
  | [] -> e.ae_message
  | [ cause ] ->
      e.ae_message ^ "\n\nCaused by:\n" ^ indent_block "    " cause
  | causes ->
      let numbered =
        List.mapi
          (fun i cause ->
            let head = Printf.sprintf "    %d: " i in
            let pad = String.make (String.length head) ' ' in
            match String.split_on_char '\n' cause with
            | [] -> head
            | first :: rest ->
                String.concat "\n"
                  ((head ^ first) :: List.map (fun l -> pad ^ l) rest))
          causes
      in
      e.ae_message ^ "\n\nCaused by:\n" ^ String.concat "\n" numbered

(* The Rust runtime termination for main returning Err: stderr
   "Error: {err:?}\n", exit code 1. *)
let main_error_output e =
  if e.ae_bare then render_anyhow_debug e ^ "\n"
  else "Error: " ^ render_anyhow_debug e ^ "\n"
let main_error_exit_code = 1

(* clap Error::exit (config_override_args::try_parse_from
   .unwrap_or_else(|error| error.exit())): DisplayHelp /
   DisplayVersion / DisplayHelpOnMissingArgumentOrSubcommand print
   to stdout and exit 0; every parse error prints to stderr and
   exits 2.  The rendered text already carries its trailing
   newline upstream. *)
type clap_exit_kind =
  | Clap_help
  | Clap_version
  | Clap_help_on_missing
  | Clap_parse_error

let clap_exit_stream = function
  | Clap_help | Clap_version | Clap_help_on_missing -> `Stdout
  | Clap_parse_error -> `Stderr

let clap_exit_code_of_kind = function
  | Clap_help | Clap_version | Clap_help_on_missing -> 0
  | Clap_parse_error -> 2

let clap_kind_of_outcome = function
  | Clap.Help _ -> Some Clap_help
  | Clap.Version -> Some Clap_version
  | Clap.Error _ -> Some Clap_parse_error
  | Clap.Parsed _ -> None

(* Rust std print macros panic on write failure:
   "thread 'main' panicked at library/std/src/io/stdio.rs:...:
   failed printing to stdout: Broken pipe (os error 32)" and the
   process exits 101.  SIGPIPE is ignored by the Rust runtime, so
   EPIPE surfaces as this panic, never as signal death.  eprintln!
   is the same shape with "stderr". *)
let rust_panic_exit_code = 101

let rust_print_panic_message ~stream ~os_error =
  Printf.sprintf "failed printing to %s: %s"
    (match stream with `Stdout -> "stdout" | `Stderr -> "stderr")
    os_error

let broken_pipe_os_error = "Broken pipe (os error 32)"

type write_outcome =
  | Write_ok
  | Write_broken_pipe_panic of string (* panic message, exit 101 *)
  | Write_error of string (* io::Error propagated with ? *)

(* println! sites panic; writeln!(io::stdout(), ...)? sites (the
   remote-control progress flush, daemon JSON via println! is the
   panic shape) propagate.  [panics] selects the site shape. *)
let classify_write ~panics ~stream result =
  match result with
  | Ok () -> Write_ok
  | Error os_error ->
      if panics then
        Write_broken_pipe_panic
          (rust_print_panic_message ~stream ~os_error)
      else Write_error os_error

(* AppServerExit::Forced: std::process::exit(0) -- destructors and
   atexit handlers do not run, stdio buffers are NOT flushed by the
   exit itself (Rust stdout is line-buffered to a terminal,
   block-buffered to a pipe; upstream relies on prior flushes). *)
type process_exit = { pe_code : int; pe_flushes_stdio : bool; pe_runs_destructors : bool }

let forced_app_server_exit = { pe_code = 0; pe_flushes_stdio = false; pe_runs_destructors = false }
let normal_main_exit = { pe_code = 0; pe_flushes_stdio = true; pe_runs_destructors = true }

(* ssh_stdout (cli/src/main.rs): the proxy relay takes sole
   ownership of the stdout pipe so it can send EOF to OpenSSH
   while still reading stdin; fd 1 is redirected to /dev/null
   (NUL on windows) first, and any later stdout write goes to the
   null device.  Failure to create/redirect propagates as anyhow
   before the relay starts. *)
let ssh_stdout_null_device ~os = if os = "windows" then "NUL" else "/dev/null"

type ssh_stdout_plan = {
  ssp_null_device : string;
  ssp_redirect_before_relay : bool;
  ssp_later_stdout : string; (* "null device" *)
  ssp_relay_owns_original_pipe : bool;
}

let ssh_stdout_plan ~os =
  {
    ssp_null_device = ssh_stdout_null_device ~os;
    ssp_redirect_before_relay = true;
    ssp_later_stdout = "null device";
    ssp_relay_owns_original_pipe = true;
  }

(* Non-UTF8 argv: args_os comparisons (sandbox launcher marker,
   arg0 helper markers) are OsStr byte comparisons and still match
   ASCII markers; clap value parsing rejects invalid UTF-8 in
   String-typed values with its invalid-utf8 error, exit 2. *)
let utf8_valid s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else
        let need, min_cp =
          if c >= 0xc2 && c <= 0xdf then (1, 0x80)
          else if c >= 0xe0 && c <= 0xef then (2, 0x800)
          else if c >= 0xf0 && c <= 0xf4 then (3, 0x10000)
          else (-1, 0)
        in
        if need < 0 || i + need >= n then false
        else begin
          let cp = ref (c land (0x7f lsr (need + 1))) in
          let ok = ref true in
          for k = 1 to need do
            let cc = Char.code s.[i + k] in
            if cc < 0x80 || cc > 0xbf then ok := false
            else cp := (!cp lsl 6) lor (cc land 0x3f)
          done;
          !ok && !cp >= min_cp && !cp <= 0x10ffff
          && not (!cp >= 0xd800 && !cp <= 0xdfff)
          && go (i + need + 1)
        end
  in
  go 0

type argv_class =
  | Argv_utf8 of string
  | Argv_non_utf8_marker_match of string (* ASCII marker still matches *)
  | Argv_non_utf8_value (* clap invalid-utf8, exit 2 *)

let classify_argv ~markers s =
  if utf8_valid s then Argv_utf8 s
  else if List.mem s markers then Argv_non_utf8_marker_match s
  else Argv_non_utf8_value

(* ================================================================ *)
(* 2. main() prologue semantics                                     *)
(* ================================================================ *)

(* codex_build_info::initialize!() runs first; it records build
   identity for later version/telemetry reads and cannot fail. *)
let build_info_init_step = "codex_build_info::initialize!()"

(* Resume token: captured from the environment before arg0
   dispatch strips the credential (arg0_dispatch scrubs both
   OSC7577_TOKEN and the legacy PROGRAM_RESUME_TOKEN before any
   helper or thread starts).  The captured value is threaded to
   launch_tui's configure_terminal_resume only. *)
type resume_token_capture = {
  rtc_token : string option;
  rtc_source_env : string option;
  rtc_scrubbed_keys : string list;
}

let capture_resume_token env =
  let lookup k = List.assoc_opt k env in
  let token, source =
    match lookup A0.terminal_resume_token_env with
    | Some _ as t -> (t, Some A0.terminal_resume_token_env)
    | None -> (
        match lookup A0.legacy_resume_token_env with
        | Some _ as t -> (t, Some A0.legacy_resume_token_env)
        | None -> (None, None))
  in
  { rtc_token = token; rtc_source_env = source; rtc_scrubbed_keys = A0.scrub_keys }

(* take_remote_control_disabled_env
   (app-server-transport remote_control/mod.rs): true iff the env
   var is exactly "1" (OsStr comparison, so "01"/"true"/"" are
   false), and the var is removed unconditionally, synchronously
   at startup before threads spawn. *)
let remote_control_disabled_env_var =
  "CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED"

let take_remote_control_disabled_env_pure env =
  let disabled =
    match List.assoc_opt remote_control_disabled_env_var env with
    | Some value -> value = "1"
    | None -> false
  in
  let env' =
    List.filter (fun (k, _) -> k <> remote_control_disabled_env_var) env
  in
  (disabled, env')

let take_remote_control_disabled_env () =
  let disabled =
    match Sys.getenv_opt remote_control_disabled_env_var with
    | Some value -> value = "1"
    | None -> false
  in
  A0.scrub_and_unset remote_control_disabled_env_var;
  disabled

(* Sandbox-launcher arg0 arm, inside the arg0_dispatch closure and
   cfg'd to linux/macos: argv[1] byte-equal to the marker, exactly
   two argv entries total, then shared_sandbox_launcher::run with
   the linux-sandbox exe path.  On windows the marker is an
   ordinary (unknown) argument to clap. *)
let sandbox_launcher_arg1 = "--codex-run-as-sandbox-launcher"

type launcher_decision =
  | Launcher_not_requested
  | Launcher_run of string option (* codex_linux_sandbox_exe *)
  | Launcher_arity_error of string

let sandbox_launcher_decide ~os ~args ~linux_sandbox_exe =
  if os <> "linux" && os <> "macos" then Launcher_not_requested
  else
    match args with
    | first :: _ when first = sandbox_launcher_arg1 ->
        if List.length args = 1 then Launcher_run linux_sandbox_exe
        else
          Launcher_arity_error
            "--codex-run-as-sandbox-launcher does not accept additional arguments"
    | _ -> Launcher_not_requested

(* Deferred TUI: dispatch_cli returns Option<Future>; main boxes
   and polls the dispatcher to completion first ("Finish polling
   the large subcommand dispatcher before polling interactive TUI
   events"), then awaits the TUI future if present.  A dispatch
   error short-circuits: the TUI future is never awaited. *)
type dispatch_result =
  | Dispatch_done
  | Dispatch_tui_deferred
  | Dispatch_error of anyhow_error
  | Dispatch_exit of int
      (* arm already printed its stdout/stderr (subcommand
         driver outcomes: login status, features, ...) *)

type main_sequence = {
  ms_steps : string list;
  ms_exit_code : int;
  ms_error_output : string option;
}

let main_sequence_of ~dispatch ~tui_result =
  match dispatch with
  | Dispatch_exit code ->
      { ms_steps = [ "dispatch" ]; ms_exit_code = code; ms_error_output = None }
  | Dispatch_error e ->
      {
        ms_steps = [ "dispatch" ];
        ms_exit_code = main_error_exit_code;
        ms_error_output = Some (main_error_output e);
      }
  | Dispatch_done ->
      { ms_steps = [ "dispatch" ]; ms_exit_code = 0; ms_error_output = None }
  | Dispatch_tui_deferred -> (
      match tui_result with
      | Ok () ->
          {
            ms_steps = [ "dispatch"; "await-tui" ];
            ms_exit_code = 0;
            ms_error_output = None;
          }
      | Error e ->
          {
            ms_steps = [ "dispatch"; "await-tui" ];
            ms_exit_code = main_error_exit_code;
            ms_error_output = Some (main_error_output e);
          })

(* ================================================================ *)
(* 3. Executable root driver (dispatch plan -> running semantics)   *)
(* ================================================================ *)

(* Reverse of Dispatch.subcommand_name over a clap command_path:
   ["codex"] is interactive (None), ["codex"; name; ...] resolves
   the top-level subcommand; nested names stay in the matches. *)
let subcommand_of_name = D.subcommand_of_name

let subcommand_of_path = function
  | [ "codex"; name ] | "codex" :: name :: _ -> subcommand_of_name name
  | _ -> None

(* Integrator effect record: one entry per executor family the
   round-12 arm table names.  Each returns the dispatch result so
   the deferred-TUI contract is preserved; errors are anyhow
   values rendered by the driver exactly as main's Err path. *)
type root_effects = {
  re_print_out : string -> unit;
  re_print_err : string -> unit;
  re_flush_out : unit -> (unit, string) result;
  re_build_info_init : unit -> unit;
  re_arg0_paths : A0.dispatch_paths;
  re_helpers : A0.helper_handlers;
  re_run_sandbox_launcher : string option -> (unit, anyhow_error) result;
  re_expand_flags : Clap.matches -> (unit, anyhow_error) result;
  re_validate_server_overrides :
    Clap.matches -> (unit, anyhow_error) result;
  re_capture_override_usage : Clap.matches -> (unit, anyhow_error) result;
  re_launch_tui :
    Clap.matches -> resume_token:string option -> dispatch_result;
  re_await_tui : unit -> (unit, anyhow_error) result;
  re_execute : D.subcommand -> Clap.matches -> dispatch_result;
  re_os : string;
  re_version_line : string;
}

type root_run = {
  rr_exit_code : int;
  rr_steps : string list;
  rr_subcommand : D.subcommand option;
  rr_remote_control_disabled : bool;
}

(* Pre-dispatch guards over parsed matches, upstream order:
   cloud surface, worktree, server-validation XOR override-usage,
   expand-flags, daemon-exe retain (modelled in the step trace),
   session remote conflict, agents inherit, root strict,
   profile-v2.  Guard wording is Dispatch's; this driver only
   extracts the match fields and sequences them. *)
let root_guards effects (m : Clap.matches) subcommand =
  let cloud_enabled = Clap.get_flag m "cloud" in
  let cloud_env = Clap.get_one m "cloud_env" <> None in
  let* () =
    match D.cloud_guard ~cloud_enabled ~cloud_environment:cloud_env subcommand with
    | Ok () -> Ok ()
    | Error msg -> Error (anyhow msg)
  in
  let* () =
    let root_worktree = Clap.get_flag m "worktree" in
    let exec_kind =
      match m.Clap.command_path with
      | [ "codex"; "exec"; "resume" ] -> D.Exec_resume
      | [ "codex"; "exec"; "review" ] -> D.Exec_review
      | [ "codex"; "exec"; "fork" ] -> D.Exec_fork
      | _ -> D.Exec_plain
    in
    match
      D.reject_unsupported_worktree ~root_worktree
        ~subcommand_worktree:false ~subcommand
        ~fork_session_id:(Clap.get_positional m "session_id" <> None)
        ~fork_last:(Clap.get_flag m "last") ~exec_kind
    with
    | Ok () -> Ok ()
    | Error msg -> Error (anyhow msg)
  in
  let* () =
    if subcommand = Some D.App_server then
      effects.re_validate_server_overrides m
    else effects.re_capture_override_usage m
  in
  let* () =
    (* -c syntax surfaces per arm (Dispatch table); arms that
       never load config ignore it here. *)
    match
      Codex_cli_utils_options.parse_overrides
        (Clap.get_all m "raw_overrides")
    with
    | Ok _ -> effects.re_expand_flags m
    | Error err -> (
        match
          D.overrides_error_line
            (D.overrides_error_style_of_path m.Clap.command_path)
            err
        with
        | None -> effects.re_expand_flags m
        | Some line -> Error (bare_error line))
  in
  let* () =
    match D.session_remote_command subcommand with
    | None -> Ok ()
    | Some command ->
        let root_endpoint = Clap.get_one m "remote" in
        let command_endpoint = Clap.get_one m "remote" in
        (match
           D.conflicting_remote_guard ~command ~root_endpoint
             ~command_endpoint
         with
        | Ok () -> Ok ()
        | Error msg -> Error (anyhow msg))
  in
  let root_strict = Clap.get_flag m "strict_config" in
  let* () =
    match
      D.reject_root_strict_config ~strict_config:root_strict
        ~app_server_sub:
          (Codex_cli_subcommand_driver.app_server_sub_of_path
             m.Clap.command_path)
        ~remote_control_name:
          (Codex_cli_subcommand_driver.remote_control_name_of_path
             m.Clap.command_path)
        subcommand
    with
    | Ok () -> Ok ()
    | Error msg -> Error (anyhow msg)
  in
  let has_profile = Clap.get_one m "config_profile_v2" <> None in
  let* () =
    match subcommand with
    | None -> Ok ()
    | Some sub -> (
        match
          D.profile_v2_guard ~has_profile
            ~debug_prompt_input:
              (m.Clap.command_path = [ "codex"; "debug"; "prompt-input" ])
            sub
        with
        | Ok () -> Ok ()
        | Error msg -> Error (anyhow msg))
  in
  (* Per-arm remote rejection (reject_remote_mode_for_subcommand
     call sites): interactive surfaces accept root --remote,
     every other arm bails with its display name. *)
  match
    Codex_cli_subcommand_driver.remote_reject_name m.Clap.command_path
      subcommand
  with
  | None -> Ok ()
  | Some name -> (
      match
        D.reject_remote_mode ~remote:(Clap.get_one m "remote")
          ~remote_auth_token_env:
            (Clap.get_one m "remote_auth_token_env" <> None)
          ~subcommand:name
      with
      | Ok () -> Ok ()
      | Error msg -> Error (anyhow msg))

(* Completion is cli-owned end to end: shell positional defaults
   to bash upstream, generation is Codex_completion over the spec
   root, output is println-shaped (script already newline-ended;
   a write failure panics per section 1). *)
let run_completion_arm effects (m : Clap.matches) =
  let shell_name =
    Option.value (Clap.get_positional m "shell") ~default:"bash"
  in
  match Codex_completion.shell_of_string shell_name with
  | None ->
      Dispatch_error (anyhow ("unknown shell '" ^ shell_name ^ "'"))
  | Some shell -> (
      match Codex_completion.generate shell Spec.root with
      | Some script ->
          effects.re_print_out script;
          Dispatch_done
      | None ->
          Dispatch_error
            (anyhow ("completion for " ^ shell_name ^ " not generated")))

(* The concrete main(): prologue, arg0 dispatch, launcher gate,
   parse, guards, arm execution, deferred TUI await.  Returns the
   exit code instead of calling exit so the integrator (and the
   selftest) owns process termination; [run_main_process] below is
   the exiting form bin/main drops in. *)
let run_main effects ~argv0 ~args =
  let steps = ref [] in
  let step s = steps := s :: !steps in
  let finish code subcommand disabled =
    {
      rr_exit_code = code;
      rr_steps = List.rev !steps;
      rr_subcommand = subcommand;
      rr_remote_control_disabled = disabled;
    }
  in
  step "build-info-init";
  effects.re_build_info_init ();
  step "strip-resume-token";
  let env_snapshot =
    List.filter_map
      (fun k ->
        match Sys.getenv_opt k with Some v -> Some (k, v) | None -> None)
      A0.scrub_keys
  in
  let resume = capture_resume_token env_snapshot in
  step "take-remote-control-env";
  let remote_control_disabled = take_remote_control_disabled_env () in
  step "arg0-dispatch";
  match A0.run_dispatch ~os:effects.re_os ~argv0 ~args effects.re_helpers with
  | A0.Helper_exited code -> finish code None remote_control_disabled
  | A0.Main_continue -> (
      step "sandbox-launcher-check";
      match
        sandbox_launcher_decide ~os:effects.re_os ~args
          ~linux_sandbox_exe:effects.re_arg0_paths.A0.codex_linux_sandbox_exe
      with
      | Launcher_arity_error msg ->
          effects.re_print_err (main_error_output (anyhow msg));
          finish main_error_exit_code None remote_control_disabled
      | Launcher_run exe -> (
          step "run-sandbox-launcher";
          match effects.re_run_sandbox_launcher exe with
          | Ok () -> finish 0 None remote_control_disabled
          | Error e ->
              effects.re_print_err (main_error_output e);
              finish main_error_exit_code None remote_control_disabled)
      | Launcher_not_requested -> (
          step "parse-argv";
          match Clap.parse Spec.root args with
          | Clap.Help text ->
              effects.re_print_out text;
              finish 0 None remote_control_disabled
          | Clap.Version ->
              let line =
                match String.index_opt effects.re_version_line ' ' with
                | Some i ->
                    !Clap.last_version_name
                    ^ String.sub effects.re_version_line i
                        (String.length effects.re_version_line - i)
                | None -> effects.re_version_line
              in
              effects.re_print_out (line ^ "\n");
              finish 0 None remote_control_disabled
          | Clap.Error msg ->
              effects.re_print_err msg;
              finish 2 None remote_control_disabled
          | Clap.Parsed m -> (
              let subcommand = subcommand_of_path m.Clap.command_path in
              step "guards";
              match root_guards effects m subcommand with
              | Error e ->
                  effects.re_print_err (main_error_output e);
                  finish main_error_exit_code subcommand
                    remote_control_disabled
              | Ok () -> (
                  step "execute";
                  let dispatch =
                    match subcommand with
                    | None | Some D.Agents ->
                        effects.re_launch_tui m
                          ~resume_token:resume.rtc_token
                    | Some D.Completion -> run_completion_arm effects m
                    | Some sub -> effects.re_execute sub m
                  in
                  match dispatch with
                  | Dispatch_exit code ->
                      finish code subcommand remote_control_disabled
                  | Dispatch_error e ->
                      effects.re_print_err (main_error_output e);
                      finish main_error_exit_code subcommand
                        remote_control_disabled
                  | Dispatch_done ->
                      finish 0 subcommand remote_control_disabled
                  | Dispatch_tui_deferred -> (
                      step "await-tui";
                      match effects.re_await_tui () with
                      | Ok () -> finish 0 subcommand remote_control_disabled
                      | Error e ->
                          effects.re_print_err (main_error_output e);
                          finish main_error_exit_code subcommand
                            remote_control_disabled)))))

(* Default effects: cli-owned arms run for real; every other
   executor family is the classified not-wired outcome naming the
   owning track, so an integrator who drops this in unchanged
   gets honest failures instead of silent success.  The wording
   is occx integrator wording, not upstream. *)
let executor_owner = function
  | D.Exec | D.Review -> "provider+tools"
  | D.App_server | D.Remote_control -> "appserver"
  | D.Sandbox | D.Debug -> "sandbox"
  | D.Login | D.Logout -> "provider"
  | D.Mcp | D.Plugin | D.Features | D.Execpolicy -> "tools"
  | D.Resume | D.Fork | D.Archive | D.Queue | D.Delete
  | D.Unarchive | D.Migrate_rollouts | D.Migrate_nfs_db -> "protocol"
  | D.Doctor -> "cli (doctor body)"
  | D.Update -> "cli (bundle update body)"
  | D.App -> "cli (desktop app body)"
  | D.Tcp_tunnel | D.Git_credential | D.Responses_api_proxy
  | D.Exec_server -> "provider"
  | D.Agents | D.Completion -> "cli"

let not_wired_error sub =
  anyhow
    (Printf.sprintf
       "occx: `codex %s` executor not wired yet (owner: %s)"
       (D.subcommand_name sub) (executor_owner sub))

let default_helpers : A0.helper_handlers =
  let unwired name () =
    prerr_endline ("occx: helper main not wired yet: " ^ name);
    1
  in
  {
    A0.linux_sandbox_main = unwired "codex-linux-sandbox";
    apply_patch_main = unwired "apply_patch";
    windows_mxc_main = unwired "windows-mxc";
    arg0_exec_helper_main = unwired "arg0-exec-helper";
    fs_helper_main = unwired "fs-helper";
    windows_sandbox_wrapper_main = unwired "windows-sandbox-wrapper";
    apply_patch_arg = (fun _ -> Error "apply_patch not wired");
  }

let default_effects ~os ~version_line : root_effects =
  {
    re_print_out = print_string;
    re_print_err = prerr_string;
    re_flush_out =
      (fun () ->
        try
          flush stdout;
          Ok ()
        with Sys_error msg -> Error msg);
    re_build_info_init = (fun () -> ());
    re_arg0_paths = A0.empty_dispatch_paths;
    re_helpers = default_helpers;
    re_run_sandbox_launcher =
      (fun _ -> Error (anyhow "occx: sandbox launcher not wired yet (owner: sandbox)"));
    re_expand_flags = (fun _ -> Ok ());
    re_validate_server_overrides = (fun _ -> Ok ());
    re_capture_override_usage = (fun _ -> Ok ());
    re_launch_tui =
      (fun _ ~resume_token:_ ->
        Dispatch_error (anyhow "occx: interactive TUI not wired yet (owner: tui)"));
    re_await_tui = (fun () -> Ok ());
    re_execute =
      (fun sub m ->
        match
          Codex_cli_subcommand_driver.run
            Codex_cli_subcommand_driver.default_effects ~os m
        with
        | Codex_cli_subcommand_driver.Ran outcome ->
            print_string outcome.stdout;
            prerr_string outcome.stderr;
            Dispatch_exit outcome.exit_code
        | Codex_cli_subcommand_driver.Not_cli_owned ->
            Dispatch_error (not_wired_error sub));
    re_os = os;
    re_version_line = version_line;
  }

(* The exact bin/main replacement the integrator drops in (this
   track does not edit bin/main): flush order is stdout then
   stderr, then exit with the driver's code. *)
let bin_main_replacement ~os ~version_line () =
  let argv = Array.to_list Sys.argv in
  let argv0 = match argv with a :: _ -> a | [] -> "codex" in
  let args = match argv with _ :: rest -> rest | [] -> [] in
  let run = run_main (default_effects ~os ~version_line) ~argv0 ~args in
  flush stdout;
  flush stderr;
  exit run.rr_exit_code

(* Gap model refresh: which arms the executable driver now runs
   cli-side vs which still need an integrator effect, diffed
   against the round-12 bin/main model (completion/app-server/
   exec/exec-resume wired there, rest vertical-slice exit 1). *)
type arm_wiring = Arm_cli_owned | Arm_integrator_effect of string

let arm_wiring = function
  | D.Completion | D.Login | D.Logout | D.Features | D.Execpolicy
  | D.Update | D.Mcp | D.Plugin | D.Archive | D.Unarchive | D.Delete
  | D.Queue | D.Remote_control | D.App_server | D.Debug | D.Doctor
  | D.Responses_api_proxy | D.Agents | D.Resume | D.Fork | D.App ->
      (* sequencing/wording/streams cli-owned via
         Codex_cli_subcommand_driver (round 2: mcp/plugin/session/
         remote-control/app-server guards/debug/doctor arms);
         state via its effects, Not_cli_owned falls through to
         the integrator executor *)
      Arm_cli_owned
  | sub -> Arm_integrator_effect (executor_owner sub)

let arm_wiring_table =
  List.filter_map
    (fun name ->
      match subcommand_of_name name with
      | Some sub -> Some (name, arm_wiring sub)
      | None -> None)
    (List.map D.subcommand_name
       [
         D.Agents; D.Tcp_tunnel; D.Exec; D.Review; D.Mcp; D.Plugin;
         D.App_server; D.Remote_control; D.App; D.Resume; D.Archive;
         D.Queue; D.Delete; D.Migrate_rollouts; D.Migrate_nfs_db;
         D.Unarchive; D.Fork; D.Git_credential; D.Login; D.Logout;
         D.Completion; D.Update; D.Doctor; D.Sandbox; D.Debug;
         D.Execpolicy; D.Responses_api_proxy; D.Exec_server; D.Features;
       ])

(* ================================================================ *)
(* 4. Helper mains executable semantics                             *)
(* ================================================================ *)

(* arg0-exec-helper (unix): argv after the marker is the command
   to execve in place; a missing command and an exec failure are
   the classified errors, success never returns. *)
type exec_helper_outcome =
  | Exec_helper_missing_command
  | Exec_helper_exec of string * string list (* program, argv *)
  | Exec_helper_failed of string

let arg0_exec_helper_missing_error =
  "--codex-run-as-arg0-exec-helper requires a command to execute"

let arg0_exec_helper_plan args =
  match args with
  | [] -> Exec_helper_missing_command
  | program :: _ -> Exec_helper_exec (program, args)

let arg0_exec_helper_run args =
  match arg0_exec_helper_plan args with
  | Exec_helper_missing_command ->
      prerr_endline ("Error: " ^ arg0_exec_helper_missing_error);
      1
  | Exec_helper_exec (program, argv) -> (
      try
        let () = Unix.execv program (Array.of_list argv) in
        1 (* unreachable *)
      with Unix.Unix_error (err, _, _) ->
        prerr_endline
          ("Error: failed to execute " ^ program ^ ": "
          ^ Unix.error_message err);
        1)
  | Exec_helper_failed _ -> 1

(* apply_patch standalone exit table: 0 applied, 1 patch/IO error
   (message on stderr), 2 usage error (no patch source).  The
   argv1 form collapses to 0/1 with the missing-PATCH wording in
   Codex_arg0. *)
type apply_patch_exit = Ap_applied | Ap_error of string | Ap_usage of string

let apply_patch_exit_code = function Ap_applied -> 0 | Ap_error _ -> 1 | Ap_usage _ -> 2

let apply_patch_standalone ~patch_source apply =
  match patch_source with
  | None -> Ap_usage "apply_patch requires a patch argument or stdin"
  | Some patch -> (
      match apply patch with
      | Ok () -> Ap_applied
      | Error msg -> Ap_error msg)

(* fs-helper serve loop classification (round-9 body): mount
   handshake first, fd transfer before the response frame, the
   reusable rule decides whether the helper survives the request,
   windows holds the handle open across the response. *)
type fs_helper_step =
  | Fs_mount_handshake
  | Fs_read_request
  | Fs_transfer_fd
  | Fs_write_response
  | Fs_hold_handle_windows
  | Fs_reuse_or_exit of bool

let fs_helper_steps ~os ~reusable =
  [ Fs_mount_handshake; Fs_read_request; Fs_transfer_fd ]
  @ (if os = "windows" then [ Fs_hold_handle_windows ] else [])
  @ [ Fs_write_response; Fs_reuse_or_exit reusable ]

(* Windows MXC helper exit codes 1000001-1000005 (round-9 table)
   and the windows sandbox wrapper / linux-sandbox panic shapes. *)
let mxc_exit_codes =
  [
    (1000001, "invalid arguments");
    (1000002, "sandbox setup failed");
    (1000003, "command launch failed");
    (1000004, "command timed out");
    (1000005, "internal error");
  ]

let mxc_exit_name code = List.assoc_opt code mxc_exit_codes

let linux_sandbox_panic_message =
  "codex-linux-sandbox: sandbox setup failed"

let bwrap_digest_mismatch_exit_code = 8

(* Shared sandbox launcher protocol v4 (round-9): ready frame,
   16 MiB cap, id validation, error-frame vs abort split.  The
   executable frame codec lives here so the launcher arm and the
   helper agree byte-for-byte. *)
let launcher_protocol_version = 4
let launcher_frame_cap = 16 * 1024 * 1024

let launcher_ready_frame ~id =
  Printf.sprintf "{\"version\":%d,\"ready\":true,\"id\":%s}"
    launcher_protocol_version (Daemon_bodies.json_string id)

type launcher_frame_class =
  | Launcher_frame_ok of string
  | Launcher_frame_too_large of int
  | Launcher_frame_bad_id
  | Launcher_frame_error of string (* error frame, not abort *)

let launcher_classify_frame ~expected_id frame =
  if String.length frame > launcher_frame_cap then
    Launcher_frame_too_large (String.length frame)
  else if contains frame "\"error\"" then Launcher_frame_error frame
  else if contains frame ("\"id\":" ^ Daemon_bodies.json_string expected_id) then
    Launcher_frame_ok frame
  else Launcher_frame_bad_id

(* ================================================================ *)
(* 5. Daemon entry executable semantics (app-server daemon arm)     *)
(* ================================================================ *)

(* cli/src/main.rs AppServer arm order before the daemon match:
   server-startup flags require a direct launch when a subcommand
   is present, legacy startup options apply to root overrides,
   strict-config and remote-mode rejection for the subcommand,
   startup-config modes cannot run a subcommand and return early,
   server validation error surfaces only after those gates. *)
type app_server_entry_inputs = {
  ase_has_subcommand : bool;
  ase_startup_is_default : bool;
  ase_strict_config : bool; (* app-server flag OR root flag *)
  ase_root_remote : string option;
  ase_root_remote_auth_token_env : bool;
  ase_print_startup_config : bool;
  ase_startup_oauth : bool;
  ase_server_validation : (unit, string) result;
  ase_subcommand : D.app_server_subcommand;
}

type app_server_entry_decision =
  | Ase_run_direct (* no subcommand: transport launch *)
  | Ase_print_startup_config
  | Ase_run_subcommand of D.app_server_subcommand
  | Ase_error of anyhow_error

let app_server_entry_decide inputs =
  let guard result =
    match result with Ok () -> None | Error msg -> Some (Ase_error (anyhow msg))
  in
  match
    guard
      (D.app_server_startup_flags_guard
         ~has_subcommand:inputs.ase_has_subcommand
         ~startup_is_default:inputs.ase_startup_is_default)
  with
  | Some _ as d -> d
  | None -> (
      match
        guard
          (D.reject_strict_config_for_app_server_subcommand
             ~strict_config:inputs.ase_strict_config inputs.ase_subcommand)
      with
      | Some _ as d -> d
      | None -> (
          match
            guard
              (D.reject_remote_mode_for_app_server_subcommand
                 ~remote:inputs.ase_root_remote
                 ~remote_auth_token_env:inputs.ase_root_remote_auth_token_env
                 inputs.ase_subcommand)
          with
          | Some _ as d -> d
          | None ->
              if inputs.ase_print_startup_config || inputs.ase_startup_oauth
              then
                match
                  guard
                    (D.app_server_startup_config_guard
                       ~print_startup_config:inputs.ase_print_startup_config
                       ~startup_oauth:inputs.ase_startup_oauth
                       ~has_subcommand:inputs.ase_has_subcommand)
                with
                | Some _ as d -> d
                | None -> Some Ase_print_startup_config
              else
                match inputs.ase_server_validation with
                | Error msg -> Some (Ase_error (anyhow msg))
                | Ok () ->
                    Some
                      (if inputs.ase_has_subcommand then
                         Ase_run_subcommand inputs.ase_subcommand
                       else Ase_run_direct)))

(* RemoteControlStartupMode from (remote_control flag,
   remote_control_disabled env): flag wins, then the disabled
   env, else resolve persisted state. *)
type remote_control_startup_mode =
  | Rc_startup_enabled_ephemeral
  | Rc_startup_disabled_ephemeral
  | Rc_startup_resolve_persisted

let remote_control_startup_mode ~flag ~disabled_env =
  match (flag, disabled_env) with
  | true, _ -> Rc_startup_enabled_ephemeral
  | false, true -> Rc_startup_disabled_ephemeral
  | false, false -> Rc_startup_resolve_persisted

(* Transport choice: --stdio beats --listen; managed daemon over a
   unix socket maintains the stderr log first (best effort). *)
type app_server_transport = Transport_stdio | Transport_listen of string | Transport_unix_socket of string

let app_server_transport ~stdio ~listen =
  if stdio then Transport_stdio else Transport_listen listen

let maintain_stderr_log_first ~managed_daemon transport =
  managed_daemon
  && match transport with Transport_unix_socket _ -> true | _ -> false

(* Daemon feature-override extraction (start/restart arms): the
   parsed -c overrides layer's [features] table, iterated in
   BTreeMap (sorted) order; the imagegenext alias is skipped when
   image_generation is also present (Features::apply_map alias
   precedence); a table value contributes its feature toggle
   field, and a table without that field is skipped silently; an
   unknown feature key or a non-boolean enablement is the exact
   anyhow wording, with the action word start/restart. *)
type toml_value =
  | Tv_bool of bool
  | Tv_table of (string * toml_value) list
  | Tv_other of string

let feature_toggle_field _name = "enabled"

let daemon_feature_overrides ~action ~known_feature features =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) features
  in
  let has_image_generation = List.mem_assoc "image_generation" sorted in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (name, value) :: rest ->
        if name = "imagegenext" && has_image_generation then go acc rest
        else
          let value_opt =
            match value with
            | Tv_table fields ->
                List.assoc_opt (feature_toggle_field name) fields
            | v -> Some v
          in
          match value_opt with
          | None -> go acc rest (* table without toggle field: skip *)
          | Some value -> (
              match known_feature name with
              | None ->
                  Error
                    (anyhow
                       (Printf.sprintf
                          "daemon %s requires a boolean feature toggle: %s"
                          action name))
              | Some canonical_key -> (
                  match value with
                  | Tv_bool enabled ->
                      go ((canonical_key, enabled) :: acc) rest
                  | _ ->
                      Error
                        (anyhow
                           (Printf.sprintf
                              "daemon %s requires a boolean enablement for \
                               features.%s"
                              action name))))
  in
  go [] sorted

type daemon_command =
  | Daemon_bootstrap of { remote_control_enabled : bool }
  | Daemon_start of (string * bool) list
  | Daemon_restart of (string * bool) list
  | Daemon_update_from_cli of { yes : bool }
  | Daemon_enable_remote_control
  | Daemon_disable_remote_control
  | Daemon_stop
  | Daemon_version
  | Daemon_pid_update_loop of {
      check_package_ownership : bool;
      restore_release : bool;
    }
  | Daemon_update_public

type daemon_effects = {
  de_bootstrap : bool -> (string, anyhow_error) result; (* JSON line *)
  de_lifecycle : daemon_command -> (string, anyhow_error) result;
  de_update_from_cli :
    yes:bool -> (string option, anyhow_error) result;
  de_update_public : unit -> (string option, anyhow_error) result;
  de_run_pid_update_loop : restore_release:bool -> (unit, anyhow_error) result;
  de_remote_control : Daemon_bodies.remote_control_mode -> (string, anyhow_error) result;
  de_record_telemetry : string -> (unit, anyhow_error) result -> unit;
  de_print_line : string -> unit;
  de_build_updater_factory : unit -> (unit, anyhow_error) result;
}

(* Daemon arm execution order: bootstrap prints its JSON; start/
   restart extract features then print lifecycle JSON; update
   --from-cli records telemetry ("this_cli") BEFORE propagating
   the result, and prints only on Some; enable/disable print the
   remote-control JSON; stop/version print lifecycle JSON;
   pid-update-loop --check-package-ownership returns silently
   with no output and no factory build; public update and the
   real pid-update-loop build config + http factory first, update
   records telemetry ("public_stable") before propagating. *)
let run_daemon_command effects command =
  let print_json result =
    match result with
    | Ok json ->
        effects.de_print_line json;
        Ok ()
    | Error _ as e -> e
  in
  match command with
  | Daemon_bootstrap { remote_control_enabled } ->
      print_json (effects.de_bootstrap remote_control_enabled)
  | Daemon_start _ | Daemon_restart _ | Daemon_stop | Daemon_version ->
      print_json (effects.de_lifecycle command)
  | Daemon_enable_remote_control ->
      print_json (effects.de_remote_control Daemon_bodies.Rc_enabled)
  | Daemon_disable_remote_control ->
      print_json (effects.de_remote_control Daemon_bodies.Rc_disabled)
  | Daemon_update_from_cli { yes } ->
      let result = effects.de_update_from_cli ~yes in
      effects.de_record_telemetry "this_cli"
        (match result with Ok _ -> Ok () | Error e -> Error e);
      (match result with
      | Ok (Some json) ->
          effects.de_print_line json;
          Ok ()
      | Ok None -> Ok ()
      | Error _ as e -> e)
  | Daemon_pid_update_loop { check_package_ownership = true; _ } -> Ok ()
  | Daemon_update_public -> (
      match effects.de_build_updater_factory () with
      | Error _ as e -> e
      | Ok () ->
          let result = effects.de_update_public () in
          effects.de_record_telemetry "public_stable"
            (match result with Ok _ -> Ok () | Error e -> Error e);
          (match result with
          | Ok (Some json) ->
              effects.de_print_line json;
              Ok ()
          | Ok None -> Ok ()
          | Error _ as e -> e))
  | Daemon_pid_update_loop { check_package_ownership = false; restore_release } -> (
      match effects.de_build_updater_factory () with
      | Error _ as e -> e
      | Ok () -> effects.de_run_pid_update_loop ~restore_release)

(* ================================================================ *)
(* 6. Remote-control entry executable semantics                     *)
(* ================================================================ *)

(* remote_control_cmd.rs constants. *)
let rc_foreground_socket_connect_timeout_secs = 10
let rc_foreground_socket_connect_retry_delay_ms = 50
let rc_foreground_app_server_abort_timeout_secs = 1

type rc_subcommand = Rc_none | Rc_start | Rc_stop | Rc_pair

let rc_subcommand_name = function
  | Rc_none -> "remote-control"
  | Rc_start -> "remote-control start"
  | Rc_stop -> "remote-control stop"
  | Rc_pair -> "remote-control pair"

(* daemon_eligible order: any root -c override, workload identity
   selected, or CODEX_EXEC_SERVER_URL set makes it ineligible
   without touching config; windows elevation next; a config
   build failure is ineligible (not an error); finally the
   DaemonAutoStart feature and not-WSL-drvfs home. *)
let rc_exec_server_url_env_var = "CODEX_EXEC_SERVER_URL"

type rc_eligibility_inputs = {
  rce_has_root_overrides : bool;
  rce_workload_identity : bool;
  rce_exec_server_url_set : bool;
  rce_os : string;
  rce_windows_elevated : (bool, anyhow_error) result;
  rce_config_builds : bool;
  rce_daemon_auto_start : bool;
  rce_home_is_wsl_drvfs : bool;
}

let rc_daemon_eligible inputs =
  if
    inputs.rce_has_root_overrides || inputs.rce_workload_identity
    || inputs.rce_exec_server_url_set
  then Ok false
  else if inputs.rce_os = "windows" then
    match inputs.rce_windows_elevated with
    | Error _ as e -> e
    | Ok true -> Ok false
    | Ok false ->
        Ok
          (inputs.rce_config_builds && inputs.rce_daemon_auto_start
          && not inputs.rce_home_is_wsl_drvfs)
  else
    Ok
      (inputs.rce_config_builds && inputs.rce_daemon_auto_start
      && not inputs.rce_home_is_wsl_drvfs)

(* Progress printing: suppressed entirely in JSON mode; otherwise
   println + explicit flush, flush failure is the context error. *)
let rc_progress ~json message flush =
  if json then Ok ()
  else
    match flush message with
    | Ok () -> Ok ()
    | Error _ ->
        Error
          (anyhow_context "failed to flush remote-control progress message"
             (anyhow "flush failed"))

type rc_effects = {
  rcf_progress : string -> (unit, anyhow_error) result;
  rcf_daemon_eligible : unit -> (bool, anyhow_error) result;
  rcf_run_foreground : json:bool -> (unit, anyhow_error) result;
  rcf_start_daemon :
    unit -> (string option, anyhow_error) result;
    (* Ok (Some socket) started; Ok None backend absent -> foreground *)
  rcf_start_daemon_detached_restricted : bool;
  rcf_enable_on_socket : string -> (string, anyhow_error) result;
  rcf_ensure_ready : unit -> (string, anyhow_error) result;
  rcf_stop_daemon : unit -> (string, anyhow_error) result;
  rcf_start_pairing : unit -> (string, anyhow_error) result;
  rcf_print : string -> unit;
  rcf_os : string;
}

(* run() decision tree verbatim: --no-daemon with a subcommand
   bails before anything; bare form goes foreground when
   no_daemon, json, or not daemon-eligible, else starts the
   daemon (windows detached-launch-restricted and backend-absent
   both fall back to foreground), enables remote control on the
   socket with the 10s/50ms connect budget, prints the ready
   output; start/stop/pair print progress (pair does not) then
   their output.  no_daemon inherits the interactive flag at the
   dispatch site (remote_control_cli.no_daemon |= interactive). *)
let run_remote_control effects ~json ~no_daemon ~subcommand =
  if no_daemon && subcommand <> Rc_none then
    Error
      (anyhow "`--no-daemon` cannot be used with a remote-control subcommand")
  else
    match subcommand with
    | Rc_none ->
        let* eligible =
          if no_daemon || json then Ok false
          else effects.rcf_daemon_eligible ()
        in
        if no_daemon || json || not eligible then
          effects.rcf_run_foreground ~json
        else
          let* () =
            effects.rcf_progress
              "Starting app-server daemon with remote control enabled..."
          in
          (match effects.rcf_start_daemon () with
          | Error e ->
              if
                effects.rcf_os = "windows"
                && effects.rcf_start_daemon_detached_restricted
              then effects.rcf_run_foreground ~json
              else Error e
          | Ok None -> effects.rcf_run_foreground ~json
          | Ok (Some socket_path) ->
              let* output = effects.rcf_enable_on_socket socket_path in
              effects.rcf_print output;
              Ok ())
    | Rc_start ->
        let* () =
          effects.rcf_progress
            "Starting app-server daemon with remote control enabled..."
        in
        let* output = effects.rcf_ensure_ready () in
        effects.rcf_print output;
        Ok ()
    | Rc_stop ->
        let* () = effects.rcf_progress "Stopping remote control..." in
        let* output = effects.rcf_stop_daemon () in
        effects.rcf_print output;
        Ok ()
    | Rc_pair ->
        let* output = effects.rcf_start_pairing () in
        effects.rcf_print output;
        Ok ()

(* Foreground socket path: non-windows a private tempdir
   codex-rc-* under /tmp (falling back to the default tempdir)
   holding rc.sock; windows %TEMP%/codex-remote-control/
   rc-<pid>.sock with the transport creating the parent under a
   protected DACL.  Creation failure is the context error. *)
let rc_foreground_socket_path ~os ~pid ~tmpdir_ok =
  if os = "windows" then
    Printf.sprintf "%%TEMP%%/codex-remote-control/rc-%d.sock" pid
  else if tmpdir_ok then "/tmp/codex-rc-XXXXXX/rc.sock"
  else "codex-rc-XXXXXX/rc.sock"

let rc_socket_dir_error = "failed to create private app-server socket directory"
let rc_foreground_progress = "Starting app-server with remote control enabled..."

(* Foreground wait state machine: ready, stop-signal before ready
   (abort the app-server task, 1s abort timeout), app-server exit
   before ready (error), stop after ready (graceful). *)
type rc_foreground_event =
  | Rc_ev_ready
  | Rc_ev_stop_signal
  | Rc_ev_app_server_exited of string
  | Rc_ev_abort_timeout

type rc_foreground_state =
  | Rc_waiting_ready
  | Rc_running
  | Rc_aborting
  | Rc_done
  | Rc_failed of string

let rc_foreground_step state event =
  match (state, event) with
  | Rc_waiting_ready, Rc_ev_ready -> Rc_running
  | Rc_waiting_ready, Rc_ev_stop_signal -> Rc_aborting
  | Rc_waiting_ready, Rc_ev_app_server_exited msg ->
      Rc_failed ("app-server exited before remote control was ready: " ^ msg)
  | Rc_running, Rc_ev_stop_signal -> Rc_done
  | Rc_running, Rc_ev_app_server_exited _ -> Rc_done
  | Rc_aborting, Rc_ev_abort_timeout -> Rc_done
  | Rc_aborting, _ -> Rc_done
  | (Rc_done | Rc_failed _), _ -> state
  | Rc_waiting_ready, Rc_ev_abort_timeout -> Rc_waiting_ready
  | Rc_running, Rc_ev_ready -> Rc_running
  | Rc_running, Rc_ev_abort_timeout -> Rc_running
