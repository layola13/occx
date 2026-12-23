(* Cli round-13 semantics (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  This module clears the round-12
   registered long tail on the cli side:

   1. bin/main root wiring as executable semantics: the round-12
      instruction program gains a concrete [run_main] driver that
      performs the upstream main() order for real where the cli
      library owns the body (build-info marker, resume-token strip,
      remote-control-disabled env take, arg0 helper dispatch,
      sandbox-launcher arity gate, clap parse with help/version/
      error stream+exit shapes, pre-dispatch guards over the parsed
      matches, completion generation) and routes every other arm
      through an integrator effect record whose default value is the
      classified not-wired outcome.  Helper mains (arg0 exec helper
      exec, apply-patch exit table, fs-helper / MXC / windows
      wrapper / linux-sandbox classification), the app-server
      daemon entry (feature-override extraction, lifecycle command
      construction, JSON print + telemetry order, silent
      check-package-ownership) and the remote-control entry
      (run() decision tree, daemon_eligible order, foreground
      socket + stop/abort state machine, progress printing) are
      executable drivers over effect records.  bin/main itself is
      not modified by this track; [bin_main_replacement] is the
      exact one-expression wiring the integrator drops in.
   2. Live execution backend semantics: the TLS record layer and
      certificate-chain verification the round-11/12 classification
      feeds (record framing + caps + alert decode, handshake
      framing, ClientHello construction with SNI/ALPN/
      supported_versions, ServerHello/Certificate parsing, X.509
      DER parse, validity/hostname/CA/path-length chain rules,
      RSA PKCS#1 v1.5 chain signature check over the round-10
      primitive, HMAC/HKDF + TLS 1.3 HKDF-Expand-Label key
      schedule labels and transcript hash).  Cipher record
      protection itself stays provider-track / sqrequest shape;
      https is never downgraded.
   3. Crate goldens semantics: miniz_oxide block flushing and
      Huffman construction (minimum-redundancy code lengths,
      static-vs-dynamic estimation, LZ buffer flush thresholds,
      sync/full flush empty stored blocks, dictionary reset on
      full flush) plus hand-derived byte goldens for deflate /
      gzip / zlib framing with first-divergence comparison.
      Tokenisation goldens remain hand-derived, not crate-captured
      (hard rule); what is pinned is the flushing/construction
      semantics the goldens observe.
   4. Precision corners: anyhow Debug chain rendering, clap
      error.exit stream assignment, Rust println broken-pipe
      panic shape + exit 101, process::exit forced app-server
      teardown, ssh_stdout redirect semantics, non-UTF8 argv
      classification, daemon feature extraction corners
      (imagegenext alias precedence, table toggle field, BTreeMap
      order), remote-control progress/flush wording.

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   no network, login/dialogue or oracle work; minimum compile
   sanity only.  Wording/logic is semantic transcription of the
   upstream named per section.

   Reuse (ococ): lib/cli.ml, lib/platform.ml, lib/http_server.ml
   and sqrequest/ checked -- opencode/Bun shapes, no codex root
   dispatch, daemon, remote-control, TLS record or miniz wording;
   per the lion criterion nothing is carried verbatim.  In-library
   reuse: Codex_arg0 (decide/run_dispatch/scrub), Codex_clap +
   Codex_cli_spec (parse), Codex_completion (generate),
   Codex_cli_dispatch (guards + subcommand inventory),
   Codex_cli_live_bodies (daemon JSON shapes),
   Codex_cli_live_primitives (SHA-256, RSA verify, bit writer,
   canonical codes), Codex_cli_longtail (deflate emission),
   Codex_cli_round12 (root program, golden compare, miniz
   tokenisation).  New-write share: 100% of this module. *)

module P = Codex_cli_live_primitives
module D = Codex_cli_dispatch
module L = Codex_cli_longtail
module R12 = Codex_cli_round12
module A0 = Codex_arg0
module Clap = Codex_clap
module Spec = Codex_cli_spec
module LB = Codex_cli_live_bodies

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
type anyhow_error = { ae_message : string; ae_causes : string list }

let anyhow msg = { ae_message = msg; ae_causes = [] }
let anyhow_context ctx e = { ae_message = ctx; ae_causes = e.ae_message :: e.ae_causes }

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
let main_error_output e = "Error: " ^ render_anyhow_debug e ^ "\n"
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

type main_sequence = {
  ms_steps : string list;
  ms_exit_code : int;
  ms_error_output : string option;
}

let main_sequence_of ~dispatch ~tui_result =
  match dispatch with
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
let subcommand_of_name name =
  let all =
    [
      D.Agents; D.Tcp_tunnel; D.Exec; D.Review; D.Mcp; D.Plugin;
      D.App_server; D.Remote_control; D.App; D.Resume; D.Archive;
      D.Queue; D.Delete; D.Migrate_rollouts; D.Migrate_nfs_db;
      D.Unarchive; D.Fork; D.Git_credential; D.Login; D.Logout;
      D.Completion; D.Update; D.Doctor; D.Sandbox; D.Debug;
      D.Execpolicy; D.Responses_api_proxy; D.Exec_server; D.Features;
    ]
  in
  List.find_opt (fun s -> D.subcommand_name s = name) all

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
    match
      D.reject_unsupported_worktree ~root_worktree
        ~subcommand_worktree:false ~subcommand ~fork_session_id:false
        ~fork_last:false ~exec_kind:D.Exec_plain
    with
    | Ok () -> Ok ()
    | Error msg -> Error (anyhow msg)
  in
  let* () =
    if subcommand = Some D.App_server then
      effects.re_validate_server_overrides m
    else effects.re_capture_override_usage m
  in
  let* () = effects.re_expand_flags m in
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
        ~app_server_sub:D.As_none ~remote_control_name:"remote-control"
        subcommand
    with
    | Ok () -> Ok ()
    | Error msg -> Error (anyhow msg)
  in
  let has_profile = Clap.get_one m "config_profile_v2" <> None in
  match subcommand with
  | None -> Ok ()
  | Some sub -> (
      match
        D.profile_v2_guard ~has_profile ~debug_prompt_input:false sub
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
              effects.re_print_out (effects.re_version_line ^ "\n");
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
    re_execute = (fun sub _ -> Dispatch_error (not_wired_error sub));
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
  | D.Completion -> Arm_cli_owned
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
    launcher_protocol_version (LB.json_string id)

type launcher_frame_class =
  | Launcher_frame_ok of string
  | Launcher_frame_too_large of int
  | Launcher_frame_bad_id
  | Launcher_frame_error of string (* error frame, not abort *)

let launcher_classify_frame ~expected_id frame =
  if String.length frame > launcher_frame_cap then
    Launcher_frame_too_large (String.length frame)
  else if contains frame "\"error\"" then Launcher_frame_error frame
  else if contains frame ("\"id\":" ^ LB.json_string expected_id) then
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
  de_remote_control : LB.remote_control_mode -> (string, anyhow_error) result;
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
      print_json (effects.de_remote_control LB.Rc_enabled)
  | Daemon_disable_remote_control ->
      print_json (effects.de_remote_control LB.Rc_disabled)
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

(* ================================================================ *)
(* 7. Live backend: TLS record layer + handshake framing            *)
(* ================================================================ *)

(* RFC 8446 record layer as rustls implements it: 5-byte header
   (type, legacy version 0x0303 for TLS 1.3 / 0x0301 for the
   initial ClientHello record, u16 length), plaintext fragment
   cap 2^14, ciphertext cap 2^14+2048, empty application-data
   records tolerated, unknown content types and oversize lengths
   are fatal alerts.  Cipher protection stays provider-track;
   this is the framing/classification the cli backend owns. *)
type tls_content_type =
  | Ct_change_cipher_spec
  | Ct_alert
  | Ct_handshake
  | Ct_application_data
  | Ct_unknown of int

let tls_content_type_of_byte = function
  | 20 -> Ct_change_cipher_spec
  | 21 -> Ct_alert
  | 22 -> Ct_handshake
  | 23 -> Ct_application_data
  | n -> Ct_unknown n

let tls_content_type_byte = function
  | Ct_change_cipher_spec -> 20
  | Ct_alert -> 21
  | Ct_handshake -> 22
  | Ct_application_data -> 23
  | Ct_unknown n -> n

let tls_max_plaintext_fragment = 16384
let tls_max_ciphertext_fragment = 16384 + 2048
let tls_record_header_len = 5

type tls_record = {
  tr_type : tls_content_type;
  tr_legacy_version : int;
  tr_payload : string;
}

type tls_record_error =
  | Rec_truncated_header of int (* bytes available *)
  | Rec_truncated_payload of int * int (* wanted, available *)
  | Rec_oversize of int
  | Rec_unknown_type of int
  | Rec_bad_legacy_version of int

let tls_record_error_alert = function
  | Rec_oversize _ -> Some 22 (* record_overflow *)
  | Rec_unknown_type _ | Rec_bad_legacy_version _ -> Some 10 (* unexpected_message *)
  | Rec_truncated_header _ | Rec_truncated_payload _ -> None

let tls_record_encode ?(legacy_version = 0x0303) record_type payload =
  if String.length payload > tls_max_ciphertext_fragment then
    Error (Rec_oversize (String.length payload))
  else
    let header = Bytes.create tls_record_header_len in
    Bytes.set header 0 (Char.chr (tls_content_type_byte record_type));
    Bytes.set header 1 (Char.chr ((legacy_version lsr 8) land 0xff));
    Bytes.set header 2 (Char.chr (legacy_version land 0xff));
    Bytes.set header 3 (Char.chr ((String.length payload lsr 8) land 0xff));
    Bytes.set header 4 (Char.chr (String.length payload land 0xff));
    Ok (Bytes.to_string header ^ payload)

let tls_record_decode data =
  let n = String.length data in
  if n < tls_record_header_len then Error (Rec_truncated_header n)
  else
    let type_byte = Char.code data.[0] in
    let version = (Char.code data.[1] lsl 8) lor Char.code data.[2] in
    let len = (Char.code data.[3] lsl 8) lor Char.code data.[4] in
    if len > tls_max_ciphertext_fragment then Error (Rec_oversize len)
    else if version <> 0x0303 && version <> 0x0301 then
      Error (Rec_bad_legacy_version version)
    else
      match tls_content_type_of_byte type_byte with
      | Ct_unknown _ -> Error (Rec_unknown_type type_byte)
      | record_type ->
          if n < tls_record_header_len + len then
            Error (Rec_truncated_payload (len, n - tls_record_header_len))
          else
            Ok
              ( {
                  tr_type = record_type;
                  tr_legacy_version = version;
                  tr_payload = String.sub data tls_record_header_len len;
                },
                String.sub data (tls_record_header_len + len)
                  (n - tls_record_header_len - len) )

(* Fragment application data at the 2^14 plaintext cap; an empty
   input still emits one empty record only when the caller asks
   (rustls suppresses empty app-data writes by default). *)
let tls_fragment_plaintext ?(emit_empty = false) data =
  let n = String.length data in
  if n = 0 then if emit_empty then [ "" ] else []
  else
    let rec go off acc =
      if off >= n then List.rev acc
      else
        let take = min tls_max_plaintext_fragment (n - off) in
        go (off + take) (String.sub data off take :: acc)
    in
    go 0 []

(* Alert decode: level (1 warning, 2 fatal) + description; the
   description table is RFC 8446 section 6 plus the TLS 1.2
   leftovers rustls still names. *)
type tls_alert = { ta_level : int; ta_description : int; ta_name : string }

let tls_alert_name = function
  | 0 -> "close_notify"
  | 10 -> "unexpected_message"
  | 20 -> "bad_record_mac"
  | 21 -> "decryption_failed"
  | 22 -> "record_overflow"
  | 30 -> "decompression_failure"
  | 40 -> "handshake_failure"
  | 42 -> "bad_certificate"
  | 43 -> "unsupported_certificate"
  | 44 -> "certificate_revoked"
  | 45 -> "certificate_expired"
  | 46 -> "certificate_unknown"
  | 47 -> "illegal_parameter"
  | 48 -> "unknown_ca"
  | 49 -> "access_denied"
  | 50 -> "decode_error"
  | 51 -> "decrypt_error"
  | 70 -> "protocol_version"
  | 71 -> "insufficient_security"
  | 80 -> "internal_error"
  | 86 -> "inappropriate_fallback"
  | 90 -> "user_canceled"
  | 109 -> "missing_extension"
  | 110 -> "unsupported_extension"
  | 111 -> "certificate_unobtainable"
  | 112 -> "unrecognized_name"
  | 113 -> "bad_certificate_status_response"
  | 114 -> "bad_certificate_hash_value"
  | 115 -> "unknown_psk_identity"
  | 116 -> "certificate_required"
  | 120 -> "no_application_protocol"
  | n -> Printf.sprintf "unknown_alert_%d" n

let tls_alert_decode payload =
  if String.length payload <> 2 then None
  else
    let level = Char.code payload.[0] in
    let description = Char.code payload.[1] in
    Some { ta_level = level; ta_description = description; ta_name = tls_alert_name description }

let tls_alert_is_fatal alert = alert.ta_level = 2 || alert.ta_description <> 0
let tls_close_notify = "\x01\x00"

(* Handshake framing: type byte + u24 length.  Messages may span
   records and several may share one record; the reassembler is
   the state machine rustls' handshake joiner implements. *)
type tls_handshake_type =
  | Hs_client_hello
  | Hs_server_hello
  | Hs_new_session_ticket
  | Hs_end_of_early_data
  | Hs_encrypted_extensions
  | Hs_certificate
  | Hs_certificate_request
  | Hs_certificate_verify
  | Hs_finished
  | Hs_key_update
  | Hs_message_hash
  | Hs_unknown of int

let tls_handshake_type_of_byte = function
  | 1 -> Hs_client_hello
  | 2 -> Hs_server_hello
  | 4 -> Hs_new_session_ticket
  | 5 -> Hs_end_of_early_data
  | 8 -> Hs_encrypted_extensions
  | 11 -> Hs_certificate
  | 13 -> Hs_certificate_request
  | 15 -> Hs_certificate_verify
  | 20 -> Hs_finished
  | 24 -> Hs_key_update
  | 254 -> Hs_message_hash
  | n -> Hs_unknown n

let tls_handshake_type_byte = function
  | Hs_client_hello -> 1
  | Hs_server_hello -> 2
  | Hs_new_session_ticket -> 4
  | Hs_end_of_early_data -> 5
  | Hs_encrypted_extensions -> 8
  | Hs_certificate -> 11
  | Hs_certificate_request -> 13
  | Hs_certificate_verify -> 15
  | Hs_finished -> 20
  | Hs_key_update -> 24
  | Hs_message_hash -> 254
  | Hs_unknown n -> n

let tls_handshake_encode hs_type body =
  let len = String.length body in
  let header = Bytes.create 4 in
  Bytes.set header 0 (Char.chr (tls_handshake_type_byte hs_type));
  Bytes.set header 1 (Char.chr ((len lsr 16) land 0xff));
  Bytes.set header 2 (Char.chr ((len lsr 8) land 0xff));
  Bytes.set header 3 (Char.chr (len land 0xff));
  Bytes.to_string header ^ body

type tls_handshake_message = { th_type : tls_handshake_type; th_body : string; th_wire : string }

type hs_reassembler = { mutable hs_buf : string }

let hs_reassembler_create () = { hs_buf = "" }

let hs_reassembler_feed state chunk =
  state.hs_buf <- state.hs_buf ^ chunk;
  let messages = ref [] in
  let rec drain () =
    let buf = state.hs_buf in
    if String.length buf < 4 then ()
    else
      let len =
        (Char.code buf.[1] lsl 16) lor (Char.code buf.[2] lsl 8)
        lor Char.code buf.[3]
      in
      if String.length buf < 4 + len then ()
      else begin
        let wire = String.sub buf 0 (4 + len) in
        messages :=
          {
            th_type = tls_handshake_type_of_byte (Char.code buf.[0]);
            th_body = String.sub buf 4 len;
            th_wire = wire;
          }
          :: !messages;
        state.hs_buf <-
          String.sub buf (4 + len) (String.length buf - 4 - len);
        drain ()
      end
  in
  drain ();
  List.rev !messages

(* ClientHello construction (rustls client shape): legacy version
   0x0303, 32-byte random, legacy session id (32 random bytes in
   TLS 1.3 middlebox-compat mode, empty otherwise), cipher suites,
   null compression, extensions in rustls order: server_name,
   supported_groups, signature_algorithms, ALPN, supported_versions,
   key_share, psk_key_exchange_modes.  Key material itself is
   provider-supplied bytes. *)
let u16be n =
  String.make 1 (Char.chr ((n lsr 8) land 0xff))
  ^ String.make 1 (Char.chr (n land 0xff))

let vec8 s = String.make 1 (Char.chr (String.length s)) ^ s
let vec16 s = u16be (String.length s) ^ s

let tls_ext_server_name host =
  if host = "" then ""
  else
    let entry = "\x00" ^ vec16 host in
    u16be 0 ^ vec16 (vec16 entry)

let tls_ext_alpn protocols =
  if protocols = [] then ""
  else
    let list = String.concat "" (List.map vec8 protocols) in
    u16be 16 ^ vec16 (vec16 list)

let tls_ext_supported_versions versions =
  let list = String.concat "" (List.map u16be versions) in
  u16be 43 ^ vec16 (vec8 list)

let tls_ext_supported_groups groups =
  let list = String.concat "" (List.map u16be groups) in
  u16be 10 ^ vec16 (vec16 list)

let tls_ext_signature_algorithms schemes =
  let list = String.concat "" (List.map u16be schemes) in
  u16be 13 ^ vec16 (vec16 list)

let tls_ext_key_share shares =
  let list =
    String.concat ""
      (List.map (fun (group, key) -> u16be group ^ vec16 key) shares)
  in
  u16be 51 ^ vec16 (vec16 list)

let tls_ext_psk_modes modes =
  let list = String.concat "" (List.map (fun m -> String.make 1 (Char.chr m)) modes) in
  u16be 45 ^ vec16 (vec8 list)

type client_hello_inputs = {
  ch_random : string;
  ch_session_id : string;
  ch_cipher_suites : int list;
  ch_server_name : string;
  ch_alpn : string list;
  ch_supported_versions : int list;
  ch_groups : int list;
  ch_signature_schemes : int list;
  ch_key_shares : (int * string) list;
}

let tls13_cipher_suites = [ 0x1301; 0x1302; 0x1303 ]
let tls12_cipher_suites_rustls = [ 0xc02b; 0xc02f; 0xcca9; 0xcca8; 0xc02c; 0xc030 ]

let client_hello_body inputs =
  let extensions =
    tls_ext_server_name inputs.ch_server_name
    ^ tls_ext_supported_groups inputs.ch_groups
    ^ tls_ext_signature_algorithms inputs.ch_signature_schemes
    ^ tls_ext_alpn inputs.ch_alpn
    ^ tls_ext_supported_versions inputs.ch_supported_versions
    ^ tls_ext_key_share inputs.ch_key_shares
    ^ tls_ext_psk_modes [ 1 ]
  in
  u16be 0x0303 ^ inputs.ch_random ^ vec8 inputs.ch_session_id
  ^ vec16 (String.concat "" (List.map u16be inputs.ch_cipher_suites))
  ^ vec8 "\x00" ^ vec16 extensions

(* ServerHello parse: legacy version, random (HelloRetryRequest
   magic random recognised), session id echo, cipher suite,
   compression, extensions; supported_versions / key_share /
   ALPN extracted. *)
let hello_retry_request_random =
  "\xcf\x21\xad\x74\xe5\x9a\x61\x11\xbe\x1d\x8c\x02\x1e\x65\xb8\x91\
   \xc2\xa2\x11\x16\x7a\xbb\x8c\x5e\x07\x9e\x09\xe2\xc8\xa8\x33\x9c"

type server_hello = {
  sh_is_retry : bool;
  sh_cipher_suite : int;
  sh_session_id_echo : string;
  sh_supported_version : int option;
  sh_key_share_group : int option;
  sh_alpn : string option;
}

let read_u16 s off =
  if off + 2 > String.length s then None
  else Some ((Char.code s.[off] lsl 8) lor Char.code s.[off + 1])

let parse_extensions data =
  let rec go off acc =
    if off = String.length data then Some (List.rev acc)
    else
      match (read_u16 data off, read_u16 data (off + 2)) with
      | Some ext_type, Some len ->
          if off + 4 + len > String.length data then None
          else
            go (off + 4 + len)
              ((ext_type, String.sub data (off + 4) len) :: acc)
      | _ -> None
  in
  go 0 []

let parse_server_hello body =
  let n = String.length body in
  if n < 2 + 32 + 1 + 2 + 1 then None
  else
    let random = String.sub body 2 32 in
    let sid_len = Char.code body.[34] in
    if 35 + sid_len + 3 > n then None
    else
      let sid = String.sub body 35 sid_len in
      let suite_off = 35 + sid_len in
      match read_u16 body suite_off with
      | None -> None
      | Some suite ->
          let ext_off = suite_off + 3 in
          let extensions =
            if ext_off = n then Some []
            else
              match read_u16 body ext_off with
              | Some len when ext_off + 2 + len = n ->
                  parse_extensions (String.sub body (ext_off + 2) len)
              | _ -> None
          in
          (match extensions with
          | None -> None
          | Some exts ->
              let find t = List.assoc_opt t exts in
              let supported_version =
                match find 43 with Some v -> read_u16 v 0 | None -> None
              in
              let key_share_group =
                match find 51 with Some v -> read_u16 v 0 | None -> None
              in
              let alpn =
                match find 16 with
                | Some v when String.length v >= 3 ->
                    let proto_len = Char.code v.[2] in
                    if 3 + proto_len <= String.length v then
                      Some (String.sub v 3 proto_len)
                    else None
                | _ -> None
              in
              Some
                {
                  sh_is_retry = random = hello_retry_request_random;
                  sh_cipher_suite = suite;
                  sh_session_id_echo = sid;
                  sh_supported_version = supported_version;
                  sh_key_share_group = key_share_group;
                  sh_alpn = alpn;
                })

(* Certificate message (TLS 1.3): context vec8, then entries of
   cert_data vec24 + extensions vec16. *)
let parse_certificate_message body =
  let n = String.length body in
  if n < 1 then None
  else
    let ctx_len = Char.code body.[0] in
    if 1 + ctx_len + 3 > n then None
    else
      let list_off = 1 + ctx_len in
      let list_len =
        (Char.code body.[list_off] lsl 16)
        lor (Char.code body.[list_off + 1] lsl 8)
        lor Char.code body.[list_off + 2]
      in
      if list_off + 3 + list_len <> n then None
      else
        let rec go off acc =
          if off = n then Some (List.rev acc)
          else if off + 3 > n then None
          else
            let cert_len =
              (Char.code body.[off] lsl 16)
              lor (Char.code body.[off + 1] lsl 8)
              lor Char.code body.[off + 2]
            in
            if off + 3 + cert_len + 2 > n then None
            else
              match read_u16 body (off + 3 + cert_len) with
              | Some ext_len ->
                  let next = off + 3 + cert_len + 2 + ext_len in
                  if next > n then None
                  else
                    go next (String.sub body (off + 3) cert_len :: acc)
              | None -> None
        in
        go (list_off + 3) []

(* ================================================================ *)
(* 8. Live backend: X.509 parse + chain verification semantics      *)
(* ================================================================ *)

(* webpki/rustls verification shape: end-entity validity window,
   SAN dNSName (CN ignored), chain built issuer-by-issuer to a
   trust anchor, CA basicConstraints + path-length on
   intermediates, signature check per link.  Signature schemes
   beyond RSA PKCS#1 v1.5 SHA-256 are classified for the provider
   track; the RSA link check runs over the round-10 primitive. *)
type x509_cert = {
  xc_tbs_der : string;
  xc_issuer_der : string;
  xc_subject_der : string;
  xc_subject_cn : string option;
  xc_not_before : string; (* normalised YYYYMMDDHHMMSSZ *)
  xc_not_after : string;
  xc_san_dns : string list;
  xc_is_ca : bool;
  xc_path_len : int option;
  xc_spki_der : string;
  xc_sig_alg_oid : string;
  xc_signature : string;
}

let oid_to_string contents =
  let n = String.length contents in
  if n = 0 then ""
  else
    let first = Char.code contents.[0] in
    let arcs = ref [ first / 40; first mod 40 ] in
    let acc = ref 0 in
    for i = 1 to n - 1 do
      let b = Char.code contents.[i] in
      acc := (!acc lsl 7) lor (b land 0x7f);
      if b land 0x80 = 0 then begin
        arcs := !arcs @ [ !acc ];
        acc := 0
      end
    done;
    String.concat "." (List.map string_of_int !arcs)

let der_children contents =
  let rec go s acc =
    if s = "" then Some (List.rev acc)
    else
      match P.der_read s with
      | Some d -> go d.P.der_rest (d :: acc)
      | None -> None
  in
  go contents []

let der_full d =
  (* reconstruct header+contents length from rest difference is not
     available; callers keep the original slice instead *)
  d.P.der_contents

(* Split a DER SEQUENCE into (full_tlv, parsed) children. *)
let der_split s =
  let rec go rest acc =
    if rest = "" then Some (List.rev acc)
    else
      match P.der_read rest with
      | Some d ->
          let consumed = String.length rest - String.length d.P.der_rest in
          go d.P.der_rest ((String.sub rest 0 consumed, d) :: acc)
      | None -> None
  in
  go s []

let oid_cn = "2.5.4.3"
let oid_san = "2.5.29.17"
let oid_basic_constraints = "2.5.29.19"
let oid_sha256_with_rsa = "1.2.840.113549.1.1.11"
let oid_ecdsa_sha256 = "1.2.840.10045.4.3.2"
let oid_ed25519 = "1.3.101.112"

let dn_cn name_der =
  match P.der_read name_der with
  | Some seq when seq.P.der_tag = 0x30 -> (
      match der_children seq.P.der_contents with
      | Some rdns ->
          List.find_map
            (fun rdn ->
              match der_children rdn.P.der_contents with
              | Some atvs ->
                  List.find_map
                    (fun atv ->
                      match der_children atv.P.der_contents with
                      | Some [ oid; value ]
                        when oid.P.der_tag = 0x06
                             && oid_to_string oid.P.der_contents = oid_cn ->
                          Some value.P.der_contents
                      | _ -> None)
                    atvs
              | None -> None)
            rdns
      | None -> None)
  | _ -> None

(* UTCTime YYMMDDHHMMSSZ (years 50-99 = 19xx, 00-49 = 20xx) and
   GeneralizedTime YYYYMMDDHHMMSSZ, normalised for lexicographic
   comparison.  Offsets other than Z are rejected (webpki). *)
let normalise_time tag contents =
  let digits s =
    let ok = ref true in
    String.iter (fun c -> if c < '0' || c > '9' then ok := false) s;
    !ok
  in
  if tag = 0x17 && String.length contents = 13 && contents.[12] = 'Z' then
    let yy = String.sub contents 0 2 in
    if digits (String.sub contents 0 12) then
      Some ((if yy >= "50" then "19" else "20") ^ contents)
    else None
  else if tag = 0x18 && String.length contents = 15 && contents.[14] = 'Z' then
    if digits (String.sub contents 0 14) then Some contents else None
  else None

let parse_extensions_der contents =
  match der_children contents with
  | None -> ([], false, None)
  | Some exts ->
      let san = ref [] in
      let is_ca = ref false in
      let path_len = ref None in
      List.iter
        (fun ext ->
          match der_children ext.P.der_contents with
          | Some (oid :: rest) when oid.P.der_tag = 0x06 -> (
              let value =
                match List.rev rest with
                | v :: _ when v.P.der_tag = 0x04 -> Some v.P.der_contents
                | _ -> None
              in
              match (oid_to_string oid.P.der_contents, value) with
              | o, Some v when o = oid_san -> (
                  match P.der_read v with
                  | Some seq -> (
                      match der_children seq.P.der_contents with
                      | Some names ->
                          san :=
                            List.filter_map
                              (fun gn ->
                                if gn.P.der_tag = 0x82 then
                                  Some gn.P.der_contents
                                else None)
                              names
                      | None -> ())
                  | None -> ())
              | o, Some v when o = oid_basic_constraints -> (
                  match P.der_read v with
                  | Some seq -> (
                      match der_children seq.P.der_contents with
                      | Some fields ->
                          List.iter
                            (fun f ->
                              if f.P.der_tag = 0x01 then
                                is_ca := f.P.der_contents <> "\x00"
                              else if f.P.der_tag = 0x02 then
                                path_len :=
                                  Some
                                    (String.fold_left
                                       (fun a c -> (a lsl 8) lor Char.code c)
                                       0 f.P.der_contents))
                            fields
                      | None -> ())
                  | None -> ())
              | _ -> ())
          | _ -> ())
        exts;
      (!san, !is_ca, !path_len)

let parse_x509 der =
  let ( let* ) = Option.bind in
  let* outer = P.der_read der in
  if outer.P.der_tag <> 0x30 || outer.P.der_rest <> "" then None
  else
    let* parts = der_split outer.P.der_contents in
    match parts with
    | [ (tbs_full, tbs); (_alg_full, alg); (_sig_full, sig_bits) ] ->
        let* tbs_parts = der_split tbs.P.der_contents in
        (* optional [0] version, then serial, signature, issuer,
           validity, subject, spki, ... *)
        let fields =
          match tbs_parts with
          | (_, v) :: rest when v.P.der_tag = 0xa0 -> rest
          | other -> other
        in
        (match fields with
        | _serial :: _sig :: (issuer_full, _issuer) :: (_val_full, validity)
          :: (subject_full, _subject) :: (spki_full, _spki) :: rest -> (
            let* times = der_children validity.P.der_contents in
            match times with
            | [ nb; na ] -> (
                match
                  ( normalise_time nb.P.der_tag nb.P.der_contents,
                    normalise_time na.P.der_tag na.P.der_contents )
                with
                | Some not_before, Some not_after ->
                    let extensions =
                      List.find_map
                        (fun (_, d) ->
                          if d.P.der_tag = 0xa3 then
                            match P.der_read d.P.der_contents with
                            | Some seq -> Some seq.P.der_contents
                            | None -> None
                          else None)
                        rest
                    in
                    let san, is_ca, path_len =
                      match extensions with
                      | Some contents -> parse_extensions_der contents
                      | None -> ([], false, None)
                    in
                    let sig_alg_oid =
                      match der_children alg.P.der_contents with
                      | Some (oid :: _) -> oid_to_string oid.P.der_contents
                      | _ -> ""
                    in
                    let signature =
                      if
                        sig_bits.P.der_tag = 0x03
                        && String.length sig_bits.P.der_contents > 0
                        && sig_bits.P.der_contents.[0] = '\x00'
                      then
                        String.sub sig_bits.P.der_contents 1
                          (String.length sig_bits.P.der_contents - 1)
                      else ""
                    in
                    Some
                      {
                        xc_tbs_der = tbs_full;
                        xc_issuer_der = issuer_full;
                        xc_subject_der = subject_full;
                        xc_subject_cn = dn_cn subject_full;
                        xc_not_before = not_before;
                        xc_not_after = not_after;
                        xc_san_dns = san;
                        xc_is_ca = is_ca;
                        xc_path_len = path_len;
                        xc_spki_der = spki_full;
                        xc_sig_alg_oid = sig_alg_oid;
                        xc_signature = signature;
                      }
                | _ -> None)
            | _ -> None)
        | _ -> None)
    | _ -> None

(* Hostname verification (webpki): SAN dNSName only, ASCII
   case-insensitive, a single left-most wildcard label matches
   exactly one label, partial wildcards and IP literals in dNSName
   do not match. *)
let dns_name_matches ~pattern ~host =
  let pattern = lowercase pattern and host = lowercase host in
  if starts_with pattern "*." then
    let suffix = String.sub pattern 1 (String.length pattern - 1) in
    let host_len = String.length host and suffix_len = String.length suffix in
    host_len > suffix_len
    && String.sub host (host_len - suffix_len) suffix_len = suffix
    &&
    let left = String.sub host 0 (host_len - suffix_len) in
    left <> "" && not (contains left ".")
  else pattern = host && not (contains pattern "*")

type chain_error =
  | Chain_expired
  | Chain_not_yet_valid
  | Chain_hostname_mismatch
  | Chain_unknown_issuer
  | Chain_not_ca
  | Chain_path_len_exceeded
  | Chain_bad_signature
  | Chain_unsupported_signature of string
  | Chain_empty

let chain_error_alert = function
  | Chain_expired | Chain_not_yet_valid -> 45 (* certificate_expired *)
  | Chain_unknown_issuer -> 48 (* unknown_ca *)
  | Chain_hostname_mismatch -> 42 (* bad_certificate *)
  | Chain_not_ca | Chain_path_len_exceeded | Chain_bad_signature
  | Chain_unsupported_signature _ | Chain_empty ->
      42

let chain_error_message = function
  | Chain_expired -> "certificate expired"
  | Chain_not_yet_valid -> "certificate not yet valid"
  | Chain_hostname_mismatch -> "certificate not valid for name"
  | Chain_unknown_issuer -> "unknown issuer"
  | Chain_not_ca -> "intermediate is not a CA"
  | Chain_path_len_exceeded -> "path length constraint exceeded"
  | Chain_bad_signature -> "bad signature"
  | Chain_unsupported_signature oid -> "unsupported signature algorithm: " ^ oid
  | Chain_empty -> "empty certificate chain"

(* One link: [cert] signed by [issuer].  RSA PKCS#1 v1.5 SHA-256
   verifies here; other schemes classify for the provider track
   (never silently accepted). *)
let verify_link cert issuer =
  if cert.xc_sig_alg_oid = oid_sha256_with_rsa then
    match P.rsa_parse_spki issuer.xc_spki_der with
    | None -> Error Chain_bad_signature
    | Some key ->
        let digest = P.Sha256.digest cert.xc_tbs_der in
        if P.rsa_verify_digest_sha256 key digest cert.xc_signature then Ok ()
        else Error Chain_bad_signature
  else Error (Chain_unsupported_signature cert.xc_sig_alg_oid)

(* Full chain: leaf first, intermediates in presented order, trust
   anchors by subject DER.  Validity is checked for every cert,
   hostname only on the leaf, CA/path-len on issuers below the
   anchor.  [now] is normalised YYYYMMDDHHMMSSZ. *)
let verify_chain ~now ~host ~anchors chain =
  match chain with
  | [] -> Error Chain_empty
  | leaf :: _ ->
      let validity cert =
        if now < cert.xc_not_before then Error Chain_not_yet_valid
        else if now > cert.xc_not_after then Error Chain_expired
        else Ok ()
      in
      let* () = validity leaf in
      let* () =
        if
          List.exists
            (fun pattern -> dns_name_matches ~pattern ~host)
            leaf.xc_san_dns
        then Ok ()
        else Error Chain_hostname_mismatch
      in
      let rec go certs ca_below =
        match certs with
        | [] -> Error Chain_unknown_issuer
        | [ last ] -> (
            (* last presented cert must be issued by an anchor, or
               be the anchor itself *)
            match
              List.find_opt
                (fun anchor -> anchor.xc_subject_der = last.xc_issuer_der)
                anchors
            with
            | Some anchor ->
                let* () = validity anchor in
                verify_link last anchor
            | None ->
                if
                  List.exists
                    (fun anchor -> anchor.xc_subject_der = last.xc_subject_der)
                    anchors
                then Ok ()
                else Error Chain_unknown_issuer)
        | cert :: (issuer :: _ as rest) ->
            let* () = validity issuer in
            let* () = if issuer.xc_is_ca then Ok () else Error Chain_not_ca in
            let* () =
              match issuer.xc_path_len with
              | Some max when ca_below > max -> Error Chain_path_len_exceeded
              | _ -> Ok ()
            in
            let* () = verify_link cert issuer in
            go rest (ca_below + 1)
      in
      go chain 0

(* ================================================================ *)
(* 9. Live backend: HMAC / HKDF / TLS 1.3 key schedule labels       *)
(* ================================================================ *)

let hmac_sha256 ~key message =
  let block = 64 in
  let key =
    if String.length key > block then P.Sha256.digest key else key
  in
  let key = key ^ String.make (block - String.length key) '\x00' in
  let xor_with byte =
    String.map (fun c -> Char.chr (Char.code c lxor byte)) key
  in
  P.Sha256.digest (xor_with 0x5c ^ P.Sha256.digest (xor_with 0x36 ^ message))

let hkdf_extract ~salt ~ikm =
  let salt = if salt = "" then String.make 32 '\x00' else salt in
  hmac_sha256 ~key:salt ikm

let hkdf_expand ~prk ~info ~length =
  let rec go counter prev acc produced =
    if produced >= length then String.sub (String.concat "" (List.rev acc)) 0 length
    else
      let block =
        hmac_sha256 ~key:prk (prev ^ info ^ String.make 1 (Char.chr counter))
      in
      go (counter + 1) block (block :: acc) (produced + String.length block)
  in
  if length = 0 then "" else go 1 "" [] 0

(* HKDF-Expand-Label (RFC 8446 7.1): u16 length, vec8 "tls13 " +
   label, vec8 context. *)
let hkdf_expand_label ~secret ~label ~context ~length =
  let info =
    u16be length ^ vec8 ("tls13 " ^ label) ^ vec8 context
  in
  hkdf_expand ~prk:secret ~info ~length

let derive_secret ~secret ~label ~transcript_hash =
  hkdf_expand_label ~secret ~label ~context:transcript_hash ~length:32

(* Transcript hash: SHA-256 over concatenated handshake wires;
   HelloRetryRequest replaces the ClientHello with a synthetic
   message_hash message. *)
let transcript_hash wires = P.Sha256.digest (String.concat "" wires)

let message_hash_wire client_hello_wire =
  tls_handshake_encode Hs_message_hash (P.Sha256.digest client_hello_wire)

(* Key schedule label table (RFC 8446 7.1) in derivation order. *)
let tls13_key_schedule_labels =
  [
    "derived"; "c e traffic"; "e exp master"; "c hs traffic";
    "s hs traffic"; "c ap traffic"; "s ap traffic"; "exp master";
    "res master"; "finished"; "key"; "iv"; "traffic upd";
  ]

let early_secret ~psk = hkdf_extract ~salt:"" ~ikm:(if psk = "" then String.make 32 '\x00' else psk)

let handshake_secret ~early ~shared =
  let derived =
    derive_secret ~secret:early ~label:"derived"
      ~transcript_hash:(P.Sha256.digest "")
  in
  hkdf_extract ~salt:derived ~ikm:shared

let master_secret ~handshake =
  let derived =
    derive_secret ~secret:handshake ~label:"derived"
      ~transcript_hash:(P.Sha256.digest "")
  in
  hkdf_extract ~salt:derived ~ikm:(String.make 32 '\x00')

(* Finished verify_data: HMAC over the transcript hash with the
   finished key derived from the traffic secret. *)
let finished_verify_data ~traffic_secret ~transcript =
  let finished_key =
    hkdf_expand_label ~secret:traffic_secret ~label:"finished" ~context:""
      ~length:32
  in
  hmac_sha256 ~key:finished_key transcript

let constant_time_equal a b =
  if String.length a <> String.length b then false
  else begin
    let diff = ref 0 in
    for i = 0 to String.length a - 1 do
      diff := !diff lor (Char.code a.[i] lxor Char.code b.[i])
    done;
    !diff = 0
  end

(* ================================================================ *)
(* 10. Crate goldens: miniz flushing + Huffman construction         *)
(* ================================================================ *)

(* miniz_oxide 0.8.9 (flate2 rust_backend) tdefl semantics the
   round-12 tokenisation feeds: the compressor buffers LZ codes
   and flushes a block when the code buffer fills, on an explicit
   flush, or at finish; levels <= 3 force static (fixed) Huffman
   blocks; higher levels choose dynamic vs static by estimated
   block size including the dynamic header, and fall back to a
   stored block when compression would expand the data.  Code
   lengths come from minimum-redundancy (package-merge)
   construction capped at 15 bits (7 for the code-length code),
   not zlib's gen_bitlen redistribution. *)
let miniz_lz_code_buf_entries = 64 * 1024
let miniz_flush_input_threshold = 128 * 1024

type miniz_flush_kind =
  | Flush_none
  | Flush_partial (* Z_PARTIAL_FLUSH *)
  | Flush_sync (* Z_SYNC_FLUSH: empty stored block 00 00 FF FF *)
  | Flush_full (* Z_FULL_FLUSH: sync + dictionary reset *)
  | Flush_finish

let miniz_flush_resets_dictionary = function Flush_full -> true | _ -> false

let miniz_should_flush ~buffered_input ~buffered_tokens flush =
  match flush with
  | Flush_none ->
      buffered_tokens >= miniz_lz_code_buf_entries
      || buffered_input >= miniz_flush_input_threshold
  | Flush_partial | Flush_sync | Flush_full | Flush_finish -> true

(* Sync/full flush marker after bit alignment: an empty stored
   block header (BTYPE=00, BFINAL=0) padded to a byte boundary,
   then LEN=0x0000 NLEN=0xffff -- the 00 00 FF FF tail. *)
let sync_flush_tail = "\x00\x00\xff\xff"

let emit_sync_flush bw =
  P.bw_put bw 0 1;
  P.bw_put bw 0 2;
  (* align: bw_finish-style padding to the byte boundary *)
  let pad = (8 - (bw.P.bw_bits mod 8)) mod 8 in
  if pad > 0 then P.bw_put bw 0 pad;
  Buffer.add_string bw.P.bw_buf sync_flush_tail

(* Minimum-redundancy code lengths via package-merge: optimal
   length-limited Huffman lengths.  Symbols with zero frequency
   get length 0; a single used symbol gets length 1 (miniz emits
   a 1-bit code and pads the distance table separately). *)
let miniz_code_lengths ~max_bits freq =
  let n = Array.length freq in
  let lengths = Array.make n 0 in
  let used =
    Array.to_list (Array.mapi (fun i f -> (i, f)) freq)
    |> List.filter (fun (_, f) -> f > 0)
    |> List.sort (fun (_, a) (_, b) -> compare a b)
  in
  match used with
  | [] -> lengths
  | [ (sym, _) ] ->
      lengths.(sym) <- 1;
      lengths
  | _ ->
      (* package-merge: each level packages adjacent pairs of the
         previous list merged with the leaf list; a symbol's code
         length is its occurrence count across the first
         2*used-2 items of the deepest list. *)
      let leaves = List.map (fun (sym, f) -> (f, [ sym ])) used in
      let merge a b =
        let rec go a b =
          match (a, b) with
          | [], _ -> b
          | _, [] -> a
          | (wa, _) :: _, (wb, _) :: _ ->
              if wa <= wb then List.hd a :: go (List.tl a) b
              else List.hd b :: go a (List.tl b)
        in
        go a b
      in
      let package list =
        let rec go = function
          | (w1, s1) :: (w2, s2) :: rest -> (w1 + w2, s1 @ s2) :: go rest
          | _ -> []
        in
        go list
      in
      let rec levels depth current =
        if depth = max_bits then current
        else levels (depth + 1) (merge leaves (package current))
      in
      let deepest = levels 1 leaves in
      let take = (2 * List.length used) - 2 in
      let rec count i = function
        | [] -> ()
        | (_, syms) :: rest ->
            if i < take then begin
              List.iter (fun sym -> lengths.(sym) <- lengths.(sym) + 1) syms;
              count (i + 1) rest
            end
      in
      count 0 deepest;
      lengths

(* Dynamic header over miniz lengths: HLIT/HDIST trimming and the
   code-length RLE are shared with round 11; only the length
   construction differs. *)
let miniz_dynamic_header tokens =
  let lit_freq, dist_freq = L.deflate_token_frequencies tokens in
  let lit_lengths_full = miniz_code_lengths ~max_bits:15 lit_freq in
  let dist_lengths_full = miniz_code_lengths ~max_bits:15 dist_freq in
  (* miniz always emits at least one distance code *)
  let dist_lengths_full =
    if Array.for_all (fun l -> l = 0) dist_lengths_full then begin
      let a = Array.copy dist_lengths_full in
      a.(0) <- 1;
      a
    end
    else dist_lengths_full
  in
  let lit_lengths = L.deflate_trim_lengths ~minimum:257 lit_lengths_full in
  let dist_lengths = L.deflate_trim_lengths ~minimum:1 dist_lengths_full in
  let sequence = Array.append lit_lengths dist_lengths in
  let cl_tokens = L.deflate_rle_lengths sequence in
  let cl_freq = Array.make 19 0 in
  List.iter
    (function
      | L.Cl_literal sym -> cl_freq.(sym) <- cl_freq.(sym) + 1
      | L.Cl_repeat (sym, _, _) -> cl_freq.(sym) <- cl_freq.(sym) + 1)
    cl_tokens;
  let cl_lengths = miniz_code_lengths ~max_bits:7 cl_freq in
  let hclen = ref 19 in
  while
    !hclen > 4 && cl_lengths.(P.code_length_order.(!hclen - 1)) = 0
  do
    decr hclen
  done;
  (lit_lengths, dist_lengths, cl_tokens, cl_lengths, !hclen)

let miniz_emit_dynamic_block bw ~bfinal tokens =
  let lit_lengths, dist_lengths, cl_tokens, cl_lengths, hclen =
    miniz_dynamic_header tokens
  in
  P.bw_put bw (if bfinal then 1 else 0) 1;
  P.bw_put bw 2 2;
  P.bw_put bw (Array.length lit_lengths - 257) 5;
  P.bw_put bw (Array.length dist_lengths - 1) 5;
  P.bw_put bw (hclen - 4) 4;
  for i = 0 to hclen - 1 do
    P.bw_put bw cl_lengths.(P.code_length_order.(i)) 3
  done;
  let cl_codes = P.canonical_codes cl_lengths in
  List.iter
    (function
      | L.Cl_literal sym -> P.bw_put_code bw cl_codes.(sym) cl_lengths.(sym)
      | L.Cl_repeat (sym, extra_val, extra_bits) ->
          P.bw_put_code bw cl_codes.(sym) cl_lengths.(sym);
          P.bw_put bw extra_val extra_bits)
    cl_tokens;
  let lit_full = Array.make 286 0 in
  Array.blit lit_lengths 0 lit_full 0 (Array.length lit_lengths);
  let dist_full = Array.make 30 0 in
  Array.blit dist_lengths 0 dist_full 0 (Array.length dist_lengths);
  L.deflate_emit_tokens bw tokens lit_full dist_full

(* Block choice, miniz estimation: static forced at level <= 3;
   otherwise dynamic wins only when its estimated size (header
   included) is strictly smaller than static; stored wins when
   both would expand past the input size. *)
type miniz_block_choice = Mz_stored | Mz_static | Mz_dynamic

let miniz_choose_block ~level ~data_len tokens =
  if level = 0 then Mz_stored
  else if level <= 3 then Mz_static
  else
    let lit_lengths, dist_lengths, cl_tokens, cl_lengths, hclen =
      miniz_dynamic_header tokens
    in
    let lit_full = Array.make 286 0 in
    Array.blit lit_lengths 0 lit_full 0 (Array.length lit_lengths);
    let dist_full = Array.make 30 0 in
    Array.blit dist_lengths 0 dist_full 0 (Array.length dist_lengths);
    let header_bits =
      3 + 5 + 5 + 4 + (3 * hclen)
      + List.fold_left
          (fun acc token ->
            acc
            +
            match token with
            | L.Cl_literal sym -> cl_lengths.(sym)
            | L.Cl_repeat (sym, _, extra) -> cl_lengths.(sym) + extra)
          0 cl_tokens
    in
    let dynamic_bits =
      header_bits + L.deflate_body_bits tokens lit_full dist_full
    in
    let static_bits = L.deflate_fixed_bits tokens in
    let stored_bits = L.deflate_stored_bits data_len in
    if stored_bits <= dynamic_bits && stored_bits <= static_bits then
      Mz_stored
    else if dynamic_bits < static_bits then Mz_dynamic
    else Mz_static

(* Whole-stream miniz-schedule encoder: input is flushed in
   miniz_flush_input_threshold chunks (the code-buffer schedule
   modelled at input granularity), each chunk tokenised by the
   round-12 match search with the dictionary carried only within
   the chunk (a full-flush boundary), block type by
   miniz_choose_block.  Byte identity with the crate is still not
   claimed where the crate's exact buffer schedule differs; the
   goldens below pin the framing/flush semantics. *)
let miniz_deflate_flushed ~level data =
  if level = 0 then P.deflate_stored data
  else
    let n = String.length data in
    if n = 0 then P.deflate_fixed data
    else begin
      let bw = P.bw_create () in
      let rec go off =
        let chunk_len = min miniz_flush_input_threshold (n - off) in
        let chunk = String.sub data off chunk_len in
        let tokens = R12.miniz_tokenize ~level chunk in
        let last = off + chunk_len >= n in
        (match miniz_choose_block ~level ~data_len:chunk_len tokens with
        | Mz_dynamic -> miniz_emit_dynamic_block bw ~bfinal:last tokens
        | Mz_static -> L.deflate_emit_fixed_block bw ~bfinal:last tokens
        | Mz_stored ->
            if off = 0 && last then
              Buffer.add_string bw.P.bw_buf (P.deflate_stored chunk)
            else L.deflate_emit_fixed_block bw ~bfinal:last tokens);
        if not last then go (off + chunk_len)
      in
      go 0;
      P.bw_finish bw
    end

(* Streaming flush semantics over chunk lists: sync flush emits
   the current block non-final plus the empty stored tail and
   keeps the dictionary; full flush also resets it (next chunk
   tokenises standalone); finish marks BFINAL. *)
type miniz_stream = {
  mutable mz_level : int;
  mutable mz_pending : string;
  mutable mz_dict_reset_pending : bool;
}

let miniz_stream_create ~level =
  { mz_level = level; mz_pending = ""; mz_dict_reset_pending = false }

let miniz_stream_feed stream chunk flush =
  stream.mz_pending <- stream.mz_pending ^ chunk;
  match flush with
  | Flush_none ->
      if
        miniz_should_flush
          ~buffered_input:(String.length stream.mz_pending)
          ~buffered_tokens:0 Flush_none
      then begin
        let data = stream.mz_pending in
        stream.mz_pending <- "";
        miniz_deflate_flushed ~level:stream.mz_level data
      end
      else ""
  | Flush_sync | Flush_full ->
      let data = stream.mz_pending in
      stream.mz_pending <- "";
      stream.mz_dict_reset_pending <- miniz_flush_resets_dictionary flush;
      let bw = P.bw_create () in
      if data <> "" then begin
        let tokens = R12.miniz_tokenize ~level:stream.mz_level data in
        L.deflate_emit_fixed_block bw ~bfinal:false tokens
      end;
      emit_sync_flush bw;
      P.bw_finish bw
  | Flush_partial ->
      let data = stream.mz_pending in
      stream.mz_pending <- "";
      if data = "" then ""
      else
        let bw = P.bw_create () in
        let tokens = R12.miniz_tokenize ~level:stream.mz_level data in
        L.deflate_emit_fixed_block bw ~bfinal:false tokens;
        P.bw_finish bw
  | Flush_finish ->
      let data = stream.mz_pending in
      stream.mz_pending <- "";
      miniz_deflate_flushed ~level:stream.mz_level data

(* Hand-derived byte goldens (framing/flush/checksum semantics;
   not crate-captured, hard rule).  Compared with the round-12
   golden machinery: stdout channel carries the bytes. *)
type byte_golden = { bg_case : string; bg_expected_hex : string; bg_actual : string }

let hex_of_string s = P.hex_of_bytes s

let byte_goldens () =
  [
    {
      bg_case = "deflate-empty-fixed";
      bg_expected_hex = "0300";
      bg_actual = P.deflate_fixed "";
    };
    {
      bg_case = "deflate-stored-hi";
      bg_expected_hex = "010200fdff6869";
      bg_actual = P.deflate_stored "hi";
    };
    {
      bg_case = "gzip-empty";
      bg_expected_hex = "1f8b08000000000000ff03000000000000000000";
      bg_actual = R12.miniz_gzip ~level:6 "";
    };
    {
      bg_case = "zlib-empty";
      bg_expected_hex = "789c030000000001";
      bg_actual = P.zlib_encode "";
    };
    {
      bg_case = "crc32-123456789";
      bg_expected_hex = "cbf43926";
      bg_actual =
        let crc = P.crc32 "123456789" in
        String.init 4 (fun i ->
            Char.chr
              (Int32.to_int
                 (Int32.logand
                    (Int32.shift_right_logical crc (8 * (3 - i)))
                    0xffl)));
    };
    {
      bg_case = "adler32-wikipedia";
      bg_expected_hex = "11e60398";
      bg_actual =
        let adler = P.adler32 "Wikipedia" in
        String.init 4 (fun i ->
            Char.chr
              (Int32.to_int
                 (Int32.logand
                    (Int32.shift_right_logical adler (8 * (3 - i)))
                    0xffl)));
    };
    {
      bg_case = "sha256-empty";
      bg_expected_hex =
        "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855";
      bg_actual = P.Sha256.digest "";
    };
    {
      bg_case = "blake3-empty";
      bg_expected_hex =
        "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262";
      bg_actual = P.Blake3.hash "";
    };
    {
      bg_case = "sync-flush-tail";
      bg_expected_hex = "0000ffff";
      bg_actual = sync_flush_tail;
    };
  ]

let byte_golden_verdict golden =
  let expected =
    match P.bytes_of_hex golden.bg_expected_hex with
    | Some bytes -> bytes
    | None -> ""
  in
  let record bytes =
    {
      R12.gr_case = golden.bg_case;
      gr_stdout = bytes;
      gr_stderr = "";
      gr_exit_code = 0;
      gr_trace = [];
    }
  in
  R12.golden_compare ~known_skew_surfaces:[] (record expected)
    (record golden.bg_actual)

let byte_goldens_check () = List.map byte_golden_verdict (byte_goldens ())

(* Round-trip sanity shape for the flushed encoder (asserted in
   selftest, not run under the hard rule): inflate of the flushed
   stream reproduces the input at every level. *)
let miniz_flushed_roundtrip ~level data =
  P.inflate (miniz_deflate_flushed ~level data) = Ok data
