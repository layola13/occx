(* Cli round-12 semantics (2026-12-23, no-network/no-debug).
   Upstream baseline 52baeae.  This module deepens the five
   round-11 registered items on the cli side:

   1. bin/main root wiring execution semantics: the round-11
      [root_plan] step list is compiled to an instruction program
      (pre-dispatch guard order and per-arm step tables transcribed
      from cli/src/main.rs main + dispatch_cli) and executed by a
      small interpreter over integrator effect callbacks, with the
      exact short-circuit / exit-code / deferred-TUI semantics.
      bin/main itself is not modified by this track; the gap
      interpreter below also models what the current occx/bin/main
      wiring does with the same invocation so the integrator can
      diff the two traces mechanically.
   2. Live interpreter body: the same instruction interpreter
      drives the other live decision bodies this partition owns
      (app-server rpc dispatch, TLS fallback cache, DEFLATE token
      stream execution) as programs with explicit state, fuel and
      trace, instead of one-shot decision functions.
   3. Precomputed comparison: golden records (trace / bytes /
      exit code / stream assignment), first-divergence location,
      and the CONTRACT.md three-way diff classification
      (version-skew known diff / version-independent rendering /
      user-visible wording), plus precomputed tables for every
      subcommand root plan, the TLS backend matrix and the miniz
      level parameters, verified against the computed values.
   4. Crate goldens, miniz match search (flate2 1.1.8 default
      rust_backend = miniz_oxide 0.8.9, Cargo.lock): level
      parameter table (probe counts, greedy parsing, static-block
      forcing), hash-chain match search with probe budget and
      lazy evaluation, token-stream goldens and their comparison.
      Byte identity with the crate is still not claimed: block
      flushing and Huffman table construction remain the round-11
      exact-cost choice; what is pinned here is the match-search
      tokenisation the goldens observe.
   5. TLS classification precision corners (http-client
      client_tls.rs / custom_ca.rs / client_builder.rs /
      tls_backend_fallback.rs, utils/rustls-provider): non-UTF8
      env values, env-bundle roots ADD to native roots (they do
      not replace them; only an explicit root replaces built-in
      roots and skips the env bundle), identity forcing rustls +
      https_only, TRUSTED CERTIFICATE normalisation, CRL
      handling, first-DER trimming, error wording + io-kind
      mapping, fallback source-chain precision (the top-level
      reqwest error message is never scanned), destination-route
      key corners and cache eviction/first-client semantics.

   Nothing was run live (12h hard rule to 2026-12-24 07:36 CST):
   no network, login/dialogue or oracle work; minimum compile
   sanity only.  Wording/logic is semantic transcription of the
   upstream named per section.

   Reuse (ococ): lib/cli.ml, lib/platform.ml, lib/http_server.ml
   and sqrequest/ checked -- opencode/Bun shapes, no codex root
   dispatch, TLS backend or miniz wording; per the lion criterion
   nothing is carried verbatim.  In-library reuse:
   Codex_cli_tls_deflate_sandbox (root plan, TLS classification, deflate
   block choice/emission), Codex_cli_codec_hash_primitives (LZ tokens,
   bit writer, crc/adler, URL parse), Codex_cli_dispatch
   (subcommand inventory + guard wording).  New-write share:
   100% of this module. *)

module P = Codex_cli_codec_hash_primitives
module D = Codex_cli_dispatch
module L = Codex_cli_tls_deflate_sandbox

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

let index_of haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then Some 0
  else begin
    let rec go i =
      if i + m > n then None
      else if String.sub haystack i m = needle then Some i
      else go (i + 1)
    in
    go 0
  end

(* ================================================================ *)
(* 1. Root wiring: instruction program + interpreter                 *)
(* ================================================================ *)

(* cli/src/main.rs main(): build-info init, resume-token strip
   (arg0_dispatch strips the credential before any helpers or
   threads start), remote-control env take, arg0 dispatch, the
   linux/macos sandbox-launcher argv1 check, then dispatch_cli
   polled to completion BEFORE the returned TUI future is awaited
   ("Finish polling the large subcommand dispatcher before
   polling interactive TUI events").  A dispatch error therefore
   prevents the TUI await entirely; a TUI error propagates as
   the process error. *)
type root_instr =
  | Ri_build_info_init
  | Ri_strip_resume_token
  | Ri_take_remote_control_env
  | Ri_arg0_dispatch (* helper roles, pre-runtime *)
  | Ri_sandbox_launcher_check
  | Ri_run_sandbox_launcher
  | Ri_parse_argv (* clap: help/version exit 0, error exit 2 *)
  | Ri_guard_cloud_surface
  | Ri_guard_worktree
  | Ri_server_validation_or_override_usage
  | Ri_expand_flags
  | Ri_retain_daemon_cli_executable
  | Ri_guard_session_remote_conflict
  | Ri_agents_inherit
  | Ri_guard_root_strict_config
  | Ri_guard_profile_v2
  | Ri_arm_step of string (* per-subcommand arm body step *)
  | Ri_load_config of string (* which loader the arm uses *)
  | Ri_execute of string (* executor family entry *)
  | Ri_return_tui_future
  | Ri_await_tui
  | Ri_exit of int

let root_instr_name = function
  | Ri_build_info_init -> "build-info-init"
  | Ri_strip_resume_token -> "strip-resume-token"
  | Ri_take_remote_control_env -> "take-remote-control-env"
  | Ri_arg0_dispatch -> "arg0-dispatch"
  | Ri_sandbox_launcher_check -> "sandbox-launcher-check"
  | Ri_run_sandbox_launcher -> "run-sandbox-launcher"
  | Ri_parse_argv -> "parse-argv"
  | Ri_guard_cloud_surface -> "guard:cloud-surface"
  | Ri_guard_worktree -> "guard:worktree"
  | Ri_server_validation_or_override_usage ->
      "server-validation-or-override-usage"
  | Ri_expand_flags -> "expand-flags"
  | Ri_retain_daemon_cli_executable -> "retain-daemon-cli-executable"
  | Ri_guard_session_remote_conflict -> "guard:session-remote-conflict"
  | Ri_agents_inherit -> "agents-inherit"
  | Ri_guard_root_strict_config -> "guard:root-strict-config"
  | Ri_guard_profile_v2 -> "guard:profile-v2"
  | Ri_arm_step step -> "arm:" ^ step
  | Ri_load_config loader -> "load-config:" ^ loader
  | Ri_execute executor -> "execute:" ^ executor
  | Ri_return_tui_future -> "return-tui-future"
  | Ri_await_tui -> "await-tui"
  | Ri_exit code -> Printf.sprintf "exit:%d" code

(* Pre-dispatch guard order in dispatch_cli, verbatim:
   parse (error.exit() inside try_parse_from) -> --cloud surface
   bail -> reject_unsupported_worktree_for_subcommand ->
   app-server server_validation XOR OverrideUsage::capture ->
   expand_flags -> daemon_cli_executable retain (canonicalize,
   failure is None, never fatal) -> agents/resume/fork remote
   conflict bail -> agents inheritance -> root strict-config
   reject -> profile_v2_for_subcommand.  Only then the arm. *)
let root_pre_dispatch_program =
  [
    Ri_guard_cloud_surface;
    Ri_guard_worktree;
    Ri_server_validation_or_override_usage;
    Ri_expand_flags;
    Ri_retain_daemon_cli_executable;
    Ri_guard_session_remote_conflict;
    Ri_agents_inherit;
    Ri_guard_root_strict_config;
    Ri_guard_profile_v2;
  ]

(* Per-arm step tables.  Each entry is the arm body in upstream
   order at the granularity the integrator wires: reject_* calls,
   inheritance/prepend order, config loader choice, executor
   entry, and the arm's error/exit peculiarities.  Effectful
   bodies stay with the owning tracks behind the interpreter's
   effect callback. *)
let root_arm_program (sub : D.subcommand option) : root_instr list =
  let arm steps = List.map (fun s -> Ri_arm_step s) steps in
  match sub with
  | None ->
      arm [ "prepend-config-flags" ]
      @ [ Ri_return_tui_future; Ri_await_tui ]
  | Some D.Agents ->
      arm
        [
          "prepend-config-flags";
          "guard:agents-no-prompt-or-images";
          "guard:agents-remote-local-overrides";
          "set-agents-overview";
        ]
      @ [ Ri_return_tui_future; Ri_await_tui ]
  | Some D.Tcp_tunnel ->
      (* token_file arm skips config/auth entirely and runs the
         ssh proxy from file; the plain arm loads cloud config,
         acquires the network permit, requires ChatGPT OAuth,
         then runs the proxy inside permit.run.  ssh_stdout()
         redirects later stdout to the null device first. *)
      arm
        [
          "branch:token-file";
          "ssh-stdout-redirect";
          "run-ssh-proxy-from-file";
          "load-cloud-config";
          "acquire-network-permit";
          "require-chatgpt-oauth";
          "permit-run-ssh-proxy";
        ]
  | Some D.Exec ->
      (* exec is the one arm whose error does NOT propagate as
         anyhow main Err: it prints "Error: {err:?}" to stderr
         and process::exit(1), because dropping the runtime can
         wait forever for a timed-out filesystem read. *)
      arm
        [
          "cloud-inherit";
          "guard:cloud-server-managed-permissions";
          "guard:exec-remote-conflict";
          "remote-or-root";
          "inherit-exec-root-options";
          "strict-config-or-root";
          "prepend-config-flags";
          "box-pin-run-main";
          "on-error:stderr-error-debug+exit-1";
        ]
      @ [ Ri_execute "exec-turn" ]
  | Some D.Review ->
      arm
        [
          "reject-remote:review";
          "synthetic-exec-cli-parse";
          "inherit-exec-root-options";
          "set-review-command";
          "strict-config-or-root";
          "prepend-config-flags";
          "box-pin-run-main";
        ]
      @ [ Ri_execute "exec-turn" ]
  | Some D.Mcp ->
      arm [ "reject-remote:mcp"; "prepend-config-flags" ]
      @ [ Ri_load_config "layered"; Ri_execute "mcp-command" ]
  | Some D.Plugin ->
      arm
        [
          "reject-remote:plugin";
          "prepend-config-flags";
          "branch:add|list|marketplace|remove";
        ]
      @ [ Ri_load_config "layered"; Ri_execute "plugin-command" ]
  | Some D.App_server ->
      arm
        [
          "reject-remote:app-server-subcommands";
          "branch:serve|daemon|proxy|generate-ts|generate-json-schema|generate-internal-json-schema";
          "daemon:bootstrap|start|restart|update|enable-remote-control|disable-remote-control|stop|version|pid-update-loop";
        ]
      @ [ Ri_load_config "layered"; Ri_execute "app-server" ]
  | Some D.Remote_control ->
      arm [ "prepend-config-flags" ]
      @ [ Ri_load_config "layered"; Ri_execute "remote-control" ]
  | Some D.App ->
      (* cfg(macos|windows) only upstream; on Linux x64 the spec
         has no app subcommand and clap rejects it (exit 2)
         before this program is ever compiled. *)
      arm [ "desktop-app-launch-plan" ] @ [ Ri_execute "desktop-app" ]
  | Some D.Resume ->
      arm
        [
          "prepend-config-flags";
          "finalize-resume-selection";
          "startup-session-lookup";
        ]
      @ [ Ri_return_tui_future; Ri_await_tui ]
  | Some D.Fork ->
      arm
        [
          "prepend-config-flags";
          "finalize-fork-selection";
          "startup-session-lookup";
        ]
      @ [ Ri_return_tui_future; Ri_await_tui ]
  | Some D.Archive ->
      arm [ "reject-remote:archive"; "session-archive-command" ]
      @ [ Ri_execute "archive" ]
  | Some D.Queue ->
      arm [ "reject-remote:queue"; "queue-command" ]
      @ [ Ri_execute "queue" ]
  | Some D.Delete ->
      arm [ "reject-remote:delete"; "session-delete-command" ]
      @ [ Ri_execute "delete" ]
  | Some D.Unarchive ->
      arm [ "reject-remote:unarchive"; "session-unarchive-command" ]
      @ [ Ri_execute "unarchive" ]
  | Some D.Migrate_rollouts ->
      arm [ "reject-remote:migrate-rollouts" ]
      @ [ Ri_load_config "layered"; Ri_execute "migrate-rollouts" ]
  | Some D.Migrate_nfs_db ->
      arm [ "reject-remote:migrate-nfs-db"; "unix-gate" ]
      @ [ Ri_execute "migrate-nfs-db" ]
  | Some D.Git_credential ->
      arm [ "git-credential-helper"; "quit-line" ]
      @ [ Ri_execute "git-credential" ]
  | Some D.Login ->
      arm
        [
          "reject-remote:login";
          "branch:status|browser|device-code|api-key|access-token";
        ]
      @ [ Ri_load_config "layered"; Ri_execute "login" ]
  | Some D.Logout ->
      arm [ "reject-remote:logout" ]
      @ [ Ri_load_config "layered"; Ri_execute "logout" ]
  | Some D.Completion ->
      (* No config load, no remote/strict tolerance: the
         generator runs straight off the spec tree. *)
      arm [ "reject-remote:completion"; "generate-completion-script" ]
      @ [ Ri_execute "completion" ]
  | Some D.Update ->
      arm
        [
          "reject-remote:update";
          "capture-pending-cli-update";
          "run-update-cli-and-daemon";
        ]
      @ [ Ri_execute "update" ]
  | Some D.Doctor ->
      arm [ "reject-remote:doctor"; "build-doctor-report"; "render-then-exit" ]
      @ [ Ri_load_config "layered"; Ri_execute "doctor" ]
  | Some D.Sandbox ->
      arm
        [
          "reject-remote:sandbox";
          "branch:run|uninstall|setup";
          "unsupported-os-guard";
        ]
      @ [ Ri_execute "sandbox" ]
  | Some D.Debug ->
      arm
        [
          "reject-remote:debug";
          "branch:models|app-server|prompt-input|trace-reduce|clear-memories";
        ]
      @ [ Ri_execute "debug" ]
  | Some D.Execpolicy ->
      arm [ "execpolicy-check" ] @ [ Ri_execute "execpolicy" ]
  | Some D.Responses_api_proxy ->
      arm [ "responses-api-proxy-serve" ]
      @ [ Ri_execute "responses-api-proxy" ]
  | Some D.Exec_server ->
      arm [ "exec-server-serve" ] @ [ Ri_execute "exec-server" ]
  | Some D.Features ->
      arm
        [
          "reject-remote:features";
          "branch:list|enable|disable";
          "edit-config-features-table";
        ]
      @ [ Ri_load_config "layered"; Ri_execute "features" ]

(* Compile one invocation to its full instruction program.
   Parse short-circuits and the sandbox-launcher check precede
   every guard; the launcher arm returns directly (no parse). *)
let root_compile ~platform ~argv ~outcome : root_instr list =
  let prefix =
    [
      Ri_build_info_init;
      Ri_strip_resume_token;
      Ri_take_remote_control_env;
      Ri_arg0_dispatch;
      Ri_sandbox_launcher_check;
    ]
  in
  match L.root_launcher_decision ~platform argv with
  | L.Launcher_run -> prefix @ [ Ri_run_sandbox_launcher; Ri_exit 0 ]
  | L.Launcher_error _ -> prefix @ [ Ri_exit 1 ]
  | L.Launcher_not_requested -> (
      match outcome with
      | L.Root_help | L.Root_version -> prefix @ [ Ri_parse_argv; Ri_exit 0 ]
      | L.Root_clap_error -> prefix @ [ Ri_parse_argv; Ri_exit 2 ]
      | L.Root_parsed sub ->
          prefix @ [ Ri_parse_argv ] @ root_pre_dispatch_program
          @ root_arm_program sub @ [ Ri_exit 0 ])

(* Interpreter outcomes for one effectful instruction.  The
   integrator callback classifies each instruction it owns;
   pure instructions (build-info, token strip, env take, parse
   bookkeeping, exit) are interpreted here and never reach the
   callback. *)
type root_effect =
  | Eff_continue
  | Eff_anyhow_error of string (* main Err: "Error: ..." + exit 1 *)
  | Eff_silent_exit of int (* process::exit, no Error line *)
  | Eff_exec_error of string
      (* exec arm only: "Error: {err:?}" on stderr + exit 1 *)
  | Eff_defer_tui (* dispatch returned Some(tui future) *)

type root_run_result = {
  rr_exit_code : int;
  rr_stderr : string list; (* lines, in order *)
  rr_trace : string list; (* instruction names executed *)
  rr_tui_awaited : bool;
  rr_stopped_at : string option; (* instruction that ended the run *)
}

(* Execute a compiled program.  Semantics pinned:
   - first non-continue effect stops the program (anyhow `?`);
   - Ri_await_tui only executes when an earlier instruction
     deferred a TUI future AND dispatch completed without error
     (an error before Ri_return_tui_future, or in the arm, means
     the await is never reached);
   - Ri_exit sets the code; falling off the end is exit 0;
   - fuel bounds the run so a malformed program cannot loop
     (programs are straight-line, fuel is a safety net). *)
let root_interpret ?(fuel = 4096) program effect =
  let rec go fuel trace stderr tui_deferred tui_awaited = function
    | [] ->
        {
          rr_exit_code = 0;
          rr_stderr = List.rev stderr;
          rr_trace = List.rev trace;
          rr_tui_awaited = tui_awaited;
          rr_stopped_at = None;
        }
    | instr :: rest ->
        if fuel <= 0 then
          {
            rr_exit_code = 1;
            rr_stderr = List.rev ("root interpreter: fuel exhausted" :: stderr);
            rr_trace = List.rev trace;
            rr_tui_awaited = tui_awaited;
            rr_stopped_at = Some (root_instr_name instr);
          }
        else begin
          let trace = root_instr_name instr :: trace in
          let finish code stderr =
            {
              rr_exit_code = code;
              rr_stderr = List.rev stderr;
              rr_trace = List.rev trace;
              rr_tui_awaited = tui_awaited;
              rr_stopped_at = Some (root_instr_name instr);
            }
          in
          match instr with
          | Ri_build_info_init | Ri_strip_resume_token
          | Ri_take_remote_control_env | Ri_parse_argv
          | Ri_sandbox_launcher_check ->
              go (fuel - 1) trace stderr tui_deferred tui_awaited rest
          | Ri_exit code -> finish code stderr
          | Ri_return_tui_future ->
              go (fuel - 1) trace stderr true tui_awaited rest
          | Ri_await_tui ->
              if not tui_deferred then
                (* dispatch returned None: main does not await *)
                go (fuel - 1) trace stderr tui_deferred tui_awaited rest
              else begin
                match effect instr with
                | Eff_continue | Eff_defer_tui ->
                    go (fuel - 1) trace stderr tui_deferred true rest
                | Eff_anyhow_error msg ->
                    finish 1 (("Error: " ^ msg) :: stderr)
                | Eff_silent_exit code -> finish code stderr
                | Eff_exec_error msg ->
                    finish 1 (("Error: " ^ msg) :: stderr)
              end
          | _ -> (
              match effect instr with
              | Eff_continue ->
                  go (fuel - 1) trace stderr tui_deferred tui_awaited rest
              | Eff_defer_tui ->
                  go (fuel - 1) trace stderr true tui_awaited rest
              | Eff_anyhow_error msg ->
                  finish 1 (("Error: " ^ msg) :: stderr)
              | Eff_silent_exit code -> finish code stderr
              | Eff_exec_error msg ->
                  (* Only the exec arm converts to this shape; the
                     interpreter accepts it anywhere so the arm
                     table stays data, but records the stop. *)
                  finish 1 (("Error: " ^ msg) :: stderr))
        end
  in
  go fuel [] [] false false program

(* Convenience: compile + interpret one invocation. *)
let root_execute ~platform ~argv ~outcome effect =
  root_interpret (root_compile ~platform ~argv ~outcome) effect

(* Current occx/bin/main.ml wiring, modelled for gap diffing
   (read-only observation of bin/main at 593064db; this track
   does not modify it): sandbox arg0 dispatch first, then parse;
   help/version/clap-error as upstream; completion, app-server,
   exec and exec resume execute (each loading layered config
   first, completion excepted); every other parsed command
   loads config and exits 1 with the vertical-slice message.
   No resume-token strip, no remote-control env take, no
   sandbox-launcher check, no pre-dispatch guards. *)
type bin_main_outcome =
  | Bin_help
  | Bin_version
  | Bin_clap_error
  | Bin_parsed of string list (* command_path *)

let bin_main_trace outcome =
  let prefix = [ "sandbox-arg0-dispatch"; "parse-argv" ] in
  match outcome with
  | Bin_help | Bin_version -> prefix @ [ "exit:0" ]
  | Bin_clap_error -> prefix @ [ "exit:2" ]
  | Bin_parsed path ->
      if L.root_bin_main_is_wired path then
        prefix
        @ (if path = [ "codex"; "completion" ] then []
           else [ "load-config:layered" ])
        @ [ "execute:" ^ String.concat " " (List.tl path); "exit:0" ]
      else
        prefix
        @ [
            "load-config:layered";
            "vertical-slice-message";
            "exit:1";
          ]

let bin_main_exit_code outcome =
  match outcome with
  | Bin_help | Bin_version -> 0
  | Bin_clap_error -> 2
  | Bin_parsed path -> if L.root_bin_main_is_wired path then 0 else 1

(* ================================================================ *)
(* 2. Precomputed comparison (goldens)                               *)
(* ================================================================ *)

(* CONTRACT.md section 7: diffs classify three ways.  (1)
   version-skew known diffs are registered, not defects; (2)
   version-independent rendering/interaction diffs fix
   immediately; (3) user-visible wording/flags align to the
   older binary only when it is the release target.  The
   classifier below is the mechanical part: given a golden
   record and an actual record it locates the first divergence
   per channel and tags the case; the skew registration itself
   (binary version + source baseline + surface) is data the
   integrator supplies. *)
type golden_channel = Ch_stdout | Ch_stderr | Ch_exit_code | Ch_trace

let golden_channel_name = function
  | Ch_stdout -> "stdout"
  | Ch_stderr -> "stderr"
  | Ch_exit_code -> "exit-code"
  | Ch_trace -> "trace"

type golden_record = {
  gr_case : string;
  gr_stdout : string;
  gr_stderr : string;
  gr_exit_code : int;
  gr_trace : string list;
}

type diff_class =
  | Diff_none
  | Diff_version_skew_known of string (* registered surface *)
  | Diff_rendering (* version-independent: fix immediately *)
  | Diff_wording (* user-visible wording/flags *)
  | Diff_exit_code
  | Diff_trace_order

let diff_class_name = function
  | Diff_none -> "none"
  | Diff_version_skew_known surface -> "version-skew-known:" ^ surface
  | Diff_rendering -> "rendering"
  | Diff_wording -> "wording"
  | Diff_exit_code -> "exit-code"
  | Diff_trace_order -> "trace-order"

type golden_divergence = {
  gd_channel : golden_channel;
  gd_offset : int; (* byte offset, or trace index *)
  gd_expected : string; (* context window *)
  gd_actual : string;
}

let context_window s offset =
  let n = String.length s in
  let start = max 0 (offset - 24) in
  let stop = min n (offset + 24) in
  if start >= stop then "<eof>"
  else String.sub s start (stop - start)

let first_byte_divergence expected actual =
  let n = String.length expected and m = String.length actual in
  let rec go i =
    if i >= n && i >= m then None
    else if i >= n || i >= m then Some i
    else if expected.[i] <> actual.[i] then Some i
    else go (i + 1)
  in
  go 0

let first_trace_divergence expected actual =
  let rec go i = function
    | [], [] -> None
    | [], _ | _, [] -> Some i
    | e :: es, a :: ass -> if e <> a then Some i else go (i + 1) (es, ass)
  in
  go 0 (expected, actual)

(* Compare one golden against one actual run.  Channels are
   compared separately (stdout and stderr never merged, per
   CONTRACT.md); the first divergence in channel order
   exit-code, stdout, stderr, trace is reported with all
   channel verdicts retained. *)
type golden_verdict = {
  gv_case : string;
  gv_class : diff_class;
  gv_divergences : golden_divergence list;
}

let golden_compare ~known_skew_surfaces golden actual =
  let divergences = ref [] in
  let add channel offset expected actual_s =
    divergences :=
      {
        gd_channel = channel;
        gd_offset = offset;
        gd_expected = expected;
        gd_actual = actual_s;
      }
      :: !divergences
  in
  (match first_byte_divergence golden.gr_stdout actual.gr_stdout with
  | Some offset ->
      add Ch_stdout offset
        (context_window golden.gr_stdout offset)
        (context_window actual.gr_stdout offset)
  | None -> ());
  (match first_byte_divergence golden.gr_stderr actual.gr_stderr with
  | Some offset ->
      add Ch_stderr offset
        (context_window golden.gr_stderr offset)
        (context_window actual.gr_stderr offset)
  | None -> ());
  if golden.gr_exit_code <> actual.gr_exit_code then
    add Ch_exit_code 0
      (string_of_int golden.gr_exit_code)
      (string_of_int actual.gr_exit_code);
  (match first_trace_divergence golden.gr_trace actual.gr_trace with
  | Some index ->
      let nth l =
        match List.nth_opt l index with Some s -> s | None -> "<eof>"
      in
      add Ch_trace index (nth golden.gr_trace) (nth actual.gr_trace)
  | None -> ());
  let divergences = List.rev !divergences in
  let class_ =
    if divergences = [] then Diff_none
    else if List.mem golden.gr_case known_skew_surfaces then
      Diff_version_skew_known golden.gr_case
    else if
      List.exists (fun d -> d.gd_channel = Ch_exit_code) divergences
    then Diff_exit_code
    else if List.exists (fun d -> d.gd_channel = Ch_trace) divergences
    then Diff_trace_order
    else if
      (* Wording vs rendering: same line structure with different
         text is wording; different line count / whitespace-only
         change is rendering. *)
      let lines s = List.length (String.split_on_char '\n' s) in
      lines golden.gr_stdout = lines actual.gr_stdout
      && lines golden.gr_stderr = lines actual.gr_stderr
    then Diff_wording
    else Diff_rendering
  in
  { gv_case = golden.gr_case; gv_class = class_; gv_divergences = divergences }

let golden_verdict_line verdict =
  Printf.sprintf "%s: %s (%d divergence%s)" verdict.gv_case
    (diff_class_name verdict.gv_class)
    (List.length verdict.gv_divergences)
    (if List.length verdict.gv_divergences = 1 then "" else "s")

(* Precomputed root-plan table: every subcommand (plus the
   interactive root) with executor / config / reject / defer
   flags, written out as data so a change in the computed plan
   is a visible table diff, not a silent behaviour change.
   Columns: name, executor, loads_config, rejects_remote,
   rejects_strict, defers_tui, wired_in_bin_main. *)
let precomputed_root_plans =
  [
    ("interactive", "tui", true, false, false, true, false);
    ("agents", "tui", true, false, false, true, false);
    ("tcp-tunnel", "helper", true, true, true, false, false);
    ("exec", "exec-turn", true, false, false, false, true);
    ("review", "exec-turn", true, false, false, false, false);
    ("mcp", "local", true, true, false, false, false);
    ("plugin", "local", true, true, false, false, false);
    ("app-server", "app-server", true, false, false, false, true);
    ("remote-control", "local", true, true, false, false, false);
    ("app", "local", true, true, false, false, false);
    ("resume", "tui", true, false, false, true, false);
    ("archive", "local", true, true, false, false, false);
    ("queue", "local", true, true, false, false, false);
    ("delete", "local", true, true, false, false, false);
    ("migrate-rollouts", "local", true, true, false, false, false);
    ("migrate-nfs-db", "local", true, true, false, false, false);
    ("unarchive", "local", true, true, false, false, false);
    ("fork", "tui", true, false, false, true, false);
    ("git-credential", "helper", true, true, true, false, false);
    ("login", "local", true, true, false, false, false);
    ("logout", "local", true, true, false, false, false);
    ("completion", "print", false, true, true, false, true);
    ("update", "print", true, true, true, false, false);
    ("doctor", "local", true, true, false, false, false);
    ("sandbox", "helper", true, true, true, false, false);
    ("debug", "local", true, true, false, false, false);
    ("execpolicy", "helper", true, true, true, false, false);
    ("responses-api-proxy", "helper", true, true, true, false, false);
    ("exec-server", "helper", true, true, true, false, false);
    ("features", "print", true, true, true, false, false);
  ]

let executor_name = function
  | L.Exec_tui_interactive -> "tui"
  | L.Exec_exec_turn -> "exec-turn"
  | L.Exec_app_server -> "app-server"
  | L.Exec_daemon_lifecycle -> "daemon"
  | L.Exec_local_command -> "local"
  | L.Exec_helper_process -> "helper"
  | L.Exec_print_and_exit -> "print"

let all_subcommands : D.subcommand option list =
  [
    None;
    Some D.Agents;
    Some D.Tcp_tunnel;
    Some D.Exec;
    Some D.Review;
    Some D.Mcp;
    Some D.Plugin;
    Some D.App_server;
    Some D.Remote_control;
    Some D.App;
    Some D.Resume;
    Some D.Archive;
    Some D.Queue;
    Some D.Delete;
    Some D.Migrate_rollouts;
    Some D.Migrate_nfs_db;
    Some D.Unarchive;
    Some D.Fork;
    Some D.Git_credential;
    Some D.Login;
    Some D.Logout;
    Some D.Completion;
    Some D.Update;
    Some D.Doctor;
    Some D.Sandbox;
    Some D.Debug;
    Some D.Execpolicy;
    Some D.Responses_api_proxy;
    Some D.Exec_server;
    Some D.Features;
  ]

(* Verify computed plans against the precomputed table; returns
   mismatch descriptions (empty = table and computation agree).
   This is the precomputed-vs-computed comparison the
   integrator runs after touching either side. *)
let verify_precomputed_root_plans () =
  let mismatches = ref [] in
  List.iter
    (fun sub ->
      let plan = L.root_plan_of_subcommand sub in
      match
        List.find_opt
          (fun (name, _, _, _, _, _, _) -> name = plan.L.rsp_name)
          precomputed_root_plans
      with
      | None ->
          mismatches :=
            ("missing precomputed row: " ^ plan.L.rsp_name) :: !mismatches
      | Some (_, executor, loads, remote, strict, defers, wired) ->
          let check label expected actual =
            if expected <> actual then
              mismatches :=
                Printf.sprintf "%s.%s: precomputed=%s computed=%s"
                  plan.L.rsp_name label expected actual
                :: !mismatches
          in
          let b = string_of_bool in
          check "executor" executor (executor_name plan.L.rsp_executor);
          check "loads_config" (b loads) (b plan.L.rsp_loads_config);
          check "rejects_remote" (b remote) (b plan.L.rsp_rejects_remote);
          check "rejects_strict" (b strict)
            (b plan.L.rsp_rejects_strict_config);
          check "defers_tui" (b defers) (b plan.L.rsp_defers_tui);
          check "wired" (b wired) (b plan.L.rsp_wired_in_bin_main))
    all_subcommands;
  List.rev !mismatches

(* Trace comparison between the upstream root program (all
   effects continue) and the current bin/main model, for one
   subcommand: the mechanical gap list for the integrator. *)
let root_gap_report sub =
  let upstream =
    root_execute ~platform:L.Platform_linux ~argv:[]
      ~outcome:(L.Root_parsed sub) (fun _ -> Eff_continue)
  in
  let path =
    match sub with
    | None -> [ "codex" ]
    | Some s -> [ "codex"; D.subcommand_name s ]
  in
  let bin_trace = bin_main_trace (Bin_parsed path) in
  let missing =
    List.filter (fun step -> not (List.mem step bin_trace)) upstream.rr_trace
  in
  (upstream.rr_trace, bin_trace, missing)

(* ================================================================ *)
(* 3. Crate goldens: miniz match search                              *)
(* ================================================================ *)

(* flate2 1.1.8 with default features uses the rust_backend
   (miniz_oxide 0.8.9, Cargo.lock); the zlib-rs dependency in
   the lockfile serves the optional zlib-rs backend, which no
   codex crate enables (workspace flate2 = "1.1.8", no feature
   overrides).  Call sites in this partition's surface:
   Compression::default (level 6) for rollout_archive and the
   plugin bundle gzip, Compression::fast (level 1) for the
   feedback envelope gzip, deflated zip entries (level 6) for
   the feedback archive.

   miniz tdefl level parameters (tdefl_create_comp_flags_from_
   zip_parameters): probe budget per position by level, greedy
   parsing at the fast levels, all-static blocks forced at
   level <= 3.  Level 0 is stored (no search). *)
let miniz_num_probes =
  [| 0; 1; 6; 32; 16; 32; 128; 256; 512; 768; 1500 |]
(* index = level 0..10; flate2 levels are 0..9, 10 is miniz
   uber.  Note the non-monotonic 32 -> 16 at levels 3 -> 4:
   level 3 spends probes to compensate for static blocks. *)

type miniz_params = {
  mz_level : int;
  mz_max_probes : int;
  mz_greedy : bool; (* no lazy evaluation *)
  mz_force_static : bool; (* TDEFL_FORCE_ALL_STATIC_BLOCKS *)
  mz_window_bits : int; (* 15 = 32 KiB dictionary *)
}

let miniz_params_of_level level =
  let level = max 0 (min 10 level) in
  {
    mz_level = level;
    mz_max_probes = miniz_num_probes.(level);
    mz_greedy = level <= 3;
    mz_force_static = level <= 3;
    mz_window_bits = 15;
  }

let miniz_flate2_level = function
  | L.Deflate_none -> 0
  | L.Deflate_fast -> 1
  | L.Deflate_default -> 6
  | L.Deflate_best -> 9

let miniz_max_match = 258
let miniz_min_match = 3
let miniz_dict_size = 32768

(* Hash of the 3-byte sequence at [i]: tdefl hashes the first
   three bytes into a 15-bit table; chain links go through the
   next array (newest first).  The exact hash function only
   affects which candidates share a chain, never correctness;
   goldens below pin tokenisation, not hash values. *)
let miniz_hash_bits = 15
let miniz_hash_size = 1 lsl miniz_hash_bits

let miniz_hash data i =
  let v =
    (Char.code data.[i] lsl 16)
    lor (Char.code data.[i + 1] lsl 8)
    lor Char.code data.[i + 2]
  in
  (v * 0x9e3779b1) lsr (32 - miniz_hash_bits) land (miniz_hash_size - 1)

type miniz_search_stats = {
  mutable ms_positions : int;
  mutable ms_probes_used : int;
  mutable ms_matches : int;
  mutable ms_literals : int;
  mutable ms_lazy_deferrals : int;
}

let miniz_stats_create () =
  {
    ms_positions = 0;
    ms_probes_used = 0;
    ms_matches = 0;
    ms_literals = 0;
    ms_lazy_deferrals = 0;
  }

(* Match search at one position over the hash chain, with the
   level's probe budget.  Candidates are newest-first, so on a
   length tie the nearer distance wins (the first found is
   kept).  A candidate is rejected quickly when the byte at
   the current best length cannot extend the match.  Search
   stops at the dictionary edge or when the budget is spent;
   a maximum-length match ends the search early. *)
let miniz_search_at ~params ~stats data table prev i =
  let n = String.length data in
  if i + miniz_min_match > n || params.mz_max_probes = 0 then (0, 0)
  else begin
    let max_len = min miniz_max_match (n - i) in
    let best_len = ref 0 and best_dist = ref 0 in
    let candidate = ref table.(miniz_hash data i) in
    let probes = ref params.mz_max_probes in
    while
      !candidate >= 0 && !probes > 0 && i - !candidate <= miniz_dict_size
      && !best_len < max_len
    do
      decr probes;
      stats.ms_probes_used <- stats.ms_probes_used + 1;
      let j = !candidate in
      (* Quick reject: to beat best_len the candidate must match
         at offset best_len (when best_len >= min match). *)
      let promising =
        !best_len < miniz_min_match
        || data.[j + !best_len] = data.[i + !best_len]
      in
      if promising then begin
        let len = ref 0 in
        while !len < max_len && data.[j + !len] = data.[i + !len] do
          incr len
        done;
        if !len > !best_len then begin
          best_len := !len;
          best_dist := i - j
        end
      end;
      candidate := prev.(j)
    done;
    if !best_len >= miniz_min_match then (!best_len, !best_dist)
    else (0, 0)
  end

(* Tokenise with miniz search semantics:
   - every position the cursor visits (literal or match start,
     and positions inside a match as the cursor advances past
     them in lazy mode bookkeeping) is inserted into its chain;
     positions strictly inside an emitted match are inserted
     too, so later matches can reference them;
   - greedy levels take the match at the cursor immediately;
   - lazy levels compare with the match at cursor+1: if the
     next position matches strictly longer, emit a literal and
     defer (the classic tdefl lazy step); a match of length
     >= 258 is never deferred;
   - level 0 emits all literals (stored at block level). *)
let miniz_tokenize ?stats ~level data =
  let params = miniz_params_of_level level in
  let stats =
    match stats with Some s -> s | None -> miniz_stats_create ()
  in
  let n = String.length data in
  let table = Array.make miniz_hash_size (-1) in
  let prev = Array.make n (-1) in
  let insert i =
    if i + miniz_min_match <= n then begin
      let h = miniz_hash data i in
      prev.(i) <- table.(h);
      table.(h) <- i
    end
  in
  let tokens = ref [] in
  let emit_literal i =
    tokens := P.Literal (Char.code data.[i]) :: !tokens;
    stats.ms_literals <- stats.ms_literals + 1
  in
  let emit_match len dist =
    tokens := P.Match (len, dist) :: !tokens;
    stats.ms_matches <- stats.ms_matches + 1
  in
  let i = ref 0 in
  while !i < n do
    stats.ms_positions <- stats.ms_positions + 1;
    let len, dist =
      if params.mz_level = 0 then (0, 0)
      else miniz_search_at ~params ~stats data table prev !i
    in
    if len < miniz_min_match then begin
      emit_literal !i;
      insert !i;
      incr i
    end
    else if params.mz_greedy || len >= miniz_max_match || !i + 1 >= n
    then begin
      emit_match len dist;
      for j = !i to !i + len - 1 do
        insert j
      done;
      i := !i + len
    end
    else begin
      (* Lazy step: insert the cursor, search cursor+1, defer
         only on a strictly longer match there. *)
      insert !i;
      let next_len, _next_dist =
        miniz_search_at ~params ~stats data table prev (!i + 1)
      in
      if next_len > len then begin
        stats.ms_lazy_deferrals <- stats.ms_lazy_deferrals + 1;
        emit_literal !i;
        incr i
      end
      else begin
        emit_match len dist;
        for j = !i + 1 to !i + len - 1 do
          insert j
        done;
        i := !i + len
      end
    end
  done;
  List.rev !tokens

(* Token-stream execution (the live interpreter for DEFLATE
   tokens): replay literals/matches into bytes, validating
   distance against the bytes produced so far.  This is the
   semantic check every golden token stream must pass. *)
let tokens_execute tokens =
  let out = Buffer.create 8192 in
  let rec go = function
    | [] -> Ok (Buffer.contents out)
    | P.Literal byte :: rest ->
        if byte < 0 || byte > 255 then
          Error (Printf.sprintf "literal out of range: %d" byte)
        else begin
          Buffer.add_char out (Char.chr byte);
          go rest
        end
    | P.Match (len, dist) :: rest ->
        let produced = Buffer.length out in
        if len < miniz_min_match || len > miniz_max_match then
          Error (Printf.sprintf "match length out of range: %d" len)
        else if dist < 1 || dist > miniz_dict_size || dist > produced
        then
          Error
            (Printf.sprintf
               "match distance %d exceeds produced %d" dist produced)
        else begin
          for _ = 1 to len do
            let pos = Buffer.length out - dist in
            Buffer.add_char out (Buffer.nth out pos)
          done;
          go rest
        end
  in
  go tokens

let token_to_string = function
  | P.Literal byte -> Printf.sprintf "L%d" byte
  | P.Match (len, dist) -> Printf.sprintf "M%d@%d" len dist

let tokens_to_string tokens =
  String.concat " " (List.map token_to_string tokens)

(* Crate golden token streams, hand-derived from the search
   semantics above (not captured from a live crate run; the
   hard rule forbids it, and COVERAGE registers byte identity
   as unverified).  Each golden is (level, input, expected
   token string); comparison locates the first token
   divergence. *)
let miniz_goldens =
  [
    (6, "", "");
    (6, "a", "L97");
    (6, "abc", "L97 L98 L99");
    (6, "abcabc", "L97 L98 L99 M3@3");
    (6, "abcabcabc", "L97 L98 L99 M6@3");
    (1, "abcabcabc", "L97 L98 L99 M6@3");
    (6, "aaaaaa", "L97 M5@1");
    (6, "abababab", "L97 L98 M6@2");
    (0, "abcabc", "L97 L98 L99 L97 L98 L99");
  ]

type miniz_golden_verdict = {
  mg_level : int;
  mg_input : string;
  mg_ok : bool;
  mg_first_divergence : int option; (* token index *)
  mg_expected : string;
  mg_actual : string;
}

let miniz_golden_check (level, input, expected) =
  let tokens = miniz_tokenize ~level input in
  let actual = tokens_to_string tokens in
  let expected_tokens =
    if expected = "" then [] else String.split_on_char ' ' expected
  in
  let actual_tokens = List.map token_to_string tokens in
  let divergence = first_trace_divergence expected_tokens actual_tokens in
  let roundtrip_ok =
    match tokens_execute tokens with Ok s -> s = input | Error _ -> false
  in
  {
    mg_level = level;
    mg_input = input;
    mg_ok = divergence = None && roundtrip_ok;
    mg_first_divergence = divergence;
    mg_expected = expected;
    mg_actual = actual;
  }

let miniz_goldens_check () = List.map miniz_golden_check miniz_goldens

(* Whole-stream encoder over miniz tokenisation: level 0
   stored, levels 1..3 forced static (fixed Huffman) blocks,
   levels >= 4 the round-11 exact-cost block choice.  Block
   splitting stays at the round-11 256 KiB boundary; miniz
   flushes on its own buffer schedule, which is exactly the
   byte-identity gap registered in COVERAGE. *)
let miniz_deflate ~level data =
  let params = miniz_params_of_level level in
  if params.mz_level = 0 then P.deflate_stored data
  else begin
    let n = String.length data in
    if n = 0 then P.deflate_fixed data
    else begin
      let bw = P.bw_create () in
      let rec go off =
        let chunk_len = min L.deflate_block_size (n - off) in
        let chunk = String.sub data off chunk_len in
        let tokens = miniz_tokenize ~level chunk in
        let last = off + chunk_len >= n in
        if params.mz_force_static then
          L.deflate_emit_fixed_block bw ~bfinal:last tokens
        else begin
          match
            L.deflate_choose_block
              ~level:(if level >= 9 then L.Deflate_best else L.Deflate_default)
              ~data_len:chunk_len tokens
          with
          | L.Block_dynamic ->
              L.deflate_emit_dynamic_block bw ~bfinal:last tokens
          | L.Block_fixed -> L.deflate_emit_fixed_block bw ~bfinal:last tokens
          | L.Block_stored ->
              if off = 0 && last then
                Buffer.add_string bw.P.bw_buf (P.deflate_stored chunk)
              else L.deflate_emit_fixed_block bw ~bfinal:last tokens
        end;
        if not last then go (off + chunk_len)
      in
      go 0;
      P.bw_finish bw
    end
  end

let miniz_gzip ~level ?(mtime = 0l) data =
  let b = Buffer.create (String.length data + 64) in
  Buffer.add_string b "\x1f\x8b\x08\x00";
  for i = 0 to 3 do
    Buffer.add_char b
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical mtime (8 * i)) 0xffl)))
  done;
  let xfl = if level >= 9 then 2 else if level = 1 then 4 else 0 in
  Buffer.add_char b (Char.chr xfl);
  Buffer.add_char b '\xff';
  Buffer.add_string b (miniz_deflate ~level data);
  let crc = P.crc32 data in
  for i = 0 to 3 do
    Buffer.add_char b
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical crc (8 * i)) 0xffl)))
  done;
  let isize = Int32.of_int (String.length data) in
  for i = 0 to 3 do
    Buffer.add_char b
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical isize (8 * i)) 0xffl)))
  done;
  Buffer.contents b

(* ================================================================ *)
(* 4. TLS classification precision corners                           *)
(* ================================================================ *)

(* Env values as the process environment actually presents
   them.  custom_ca ProcessEnv::var is env::var().ok(): a
   non-UTF8 value collapses to None for bundle selection.
   has_custom_trust instead uses env::var_os for SSL_CERT_FILE
   and SSL_CERT_DIR, so a non-UTF8 (or empty) value there still
   counts as present, while CODEX_CA_CERTIFICATE goes through
   non_empty_path and a non-UTF8 value does not count.  Values
   are never trimmed: " /path " is a path with spaces. *)
type tls_env_value = Env_absent | Env_utf8 of string | Env_non_utf8

type tls_env = (string * tls_env_value) list

let tls_env_lookup env name =
  match List.assoc_opt name env with Some v -> v | None -> Env_absent

let tls_env_var env name =
  match tls_env_lookup env name with
  | Env_utf8 value -> Some value
  | Env_absent | Env_non_utf8 -> None

let tls_env_var_os_present env name =
  tls_env_lookup env name <> Env_absent

let tls_env_non_empty_path env name =
  match tls_env_var env name with
  | Some value when value <> "" -> Some value
  | _ -> None

type tls_ca_bundle = { cb_source_env : string; cb_path : string }

let tls_configured_ca_bundle env =
  match tls_env_non_empty_path env L.tls_ca_env_codex with
  | Some path -> Some { cb_source_env = L.tls_ca_env_codex; cb_path = path }
  | None -> (
      match tls_env_non_empty_path env L.tls_ca_env_ssl_file with
      | Some path ->
          Some { cb_source_env = L.tls_ca_env_ssl_file; cb_path = path }
      | None -> None)

let tls_has_custom_trust_precise env =
  tls_env_non_empty_path env L.tls_ca_env_codex <> None
  || tls_env_var_os_present env L.tls_ca_env_ssl_file
  || tls_env_var_os_present env L.tls_ca_env_ssl_dir

(* Root composition, corrected precision over round 11:
   - env bundle: certificates are ADDED to the native/system
     roots (rustls root store starts from native roots clone;
     reqwest add_root_certificate per cert) and the backend is
     forced to rustls;
   - explicit root (HttpClientTlsConfig): built-in roots are
     disabled (tls_built_in_root_certs(false)) and only the
     explicit certificate is added; in build_for_resolved_route
     the explicit-roots arm skips the custom-CA env path
     entirely, so the env bundle is not even read;
   - client identity: forces rustls even under TransportDefault
     and sets https_only(true) on the builder, so an http URL
     fails at request build, never silently downgrades;
   - macOS platform verifier: ALPN h2 + http/1.1 set explicitly,
     no fallback retry (it would replace the verifier), but a
     configured CA bundle still takes precedence when the
     shared client resolves the route;
   - http2_prior_knowledge forces rustls (native TLS may lack
     ALPN support);
   - build_with_tls always goes through the route-aware pool
     WITH tls backend fallback enabled, even when explicit
     material is present (fallback then only matters if the
     resolved backend is native, which identity/explicit-root
     construction prevents). *)
type tls_root_composition =
  | Roots_native_only
  | Roots_native_plus_env_bundle of tls_ca_bundle
  | Roots_explicit_only (* built-in disabled, env skipped *)
  | Roots_platform_verifier_only
  | Roots_platform_verifier_ca_precedence of tls_ca_bundle

type tls_builder_inputs = {
  tb_platform : L.tls_platform;
  tb_explicit_rustls : bool;
  tb_http2_prior_knowledge : bool;
  tb_macos_platform_verifier : bool;
  tb_explicit_root : bool;
  tb_client_identity : bool;
  tb_env : tls_env;
}

type tls_builder_decision = {
  td_backend : L.tls_backend;
  td_roots : tls_root_composition;
  td_https_only : bool;
  td_fallback_enabled : bool;
  td_alpn : string list;
  td_ensure_provider_before_load : bool;
}

let tls_builder_decide inputs =
  let bundle = tls_configured_ca_bundle inputs.tb_env in
  let rustls_forced =
    inputs.tb_explicit_rustls || inputs.tb_http2_prior_knowledge
    || inputs.tb_client_identity || inputs.tb_explicit_root
    || bundle <> None
  in
  if inputs.tb_macos_platform_verifier
     && inputs.tb_platform = L.Platform_macos
  then
    {
      td_backend = L.Tls_macos_rustls_platform_verifier;
      td_roots =
        (match bundle with
        | Some b -> Roots_platform_verifier_ca_precedence b
        | None -> Roots_platform_verifier_only);
      td_https_only = inputs.tb_client_identity;
      td_fallback_enabled = false;
      td_alpn = [ "h2"; "http/1.1" ];
      td_ensure_provider_before_load = true;
    }
  else
    {
      td_backend = (if rustls_forced then L.Tls_rustls else L.Tls_native);
      td_roots =
        (if inputs.tb_explicit_root then Roots_explicit_only
         else
           match bundle with
           | Some b -> Roots_native_plus_env_bundle b
           | None -> Roots_native_only);
      td_https_only = inputs.tb_client_identity;
      td_fallback_enabled = true;
      td_alpn = [ "h2"; "http/1.1" ];
      (* build_reqwest_client_with_env ensures the provider and
         switches to rustls BEFORE load_certificates reads the
         file; build_rustls_client_config ensures before the
         root store is built. *)
      td_ensure_provider_before_load = bundle <> None || rustls_forced;
    }

(* Legacy custom-CA fallback (deprecated terminal methods):
   construction error logs, sets the reuse-key fallback flag,
   and retries with system roots; if that also fails it logs
   again and falls back to reqwest::Client::new().  New product
   traffic must propagate the error instead. *)
type tls_legacy_fallback_step =
  | Legacy_try_custom_ca
  | Legacy_log_and_set_fallback_flag
  | Legacy_try_system_roots
  | Legacy_log_and_client_new

let tls_legacy_fallback_program ~custom_ca_ok ~system_roots_ok =
  if custom_ca_ok then [ Legacy_try_custom_ca ]
  else if system_roots_ok then
    [
      Legacy_try_custom_ca;
      Legacy_log_and_set_fallback_flag;
      Legacy_try_system_roots;
    ]
  else
    [
      Legacy_try_custom_ca;
      Legacy_log_and_set_fallback_flag;
      Legacy_try_system_roots;
      Legacy_log_and_client_new;
    ]

(* PEM bundle parsing precision (custom_ca parse_certificates):
   - file bytes are decoded lossily (from_utf8_lossy);
   - the substring "TRUSTED CERTIFICATE" ANYWHERE (even in a
     comment) switches the whole bundle to trusted mode and
     rewrites BEGIN/END TRUSTED CERTIFICATE labels;
   - sections iterate in file order; Certificate sections are
     collected, X509 CRL sections ignored (logged once), every
     other section kind ignored silently;
   - a malformed section (including a malformed CRL, which
     fails before it can be classified ignorable) aborts the
     whole load with the parse error;
   - trusted-mode certificate DER is trimmed to its first DER
     item (dropping X509_AUX); an untrimmable item is the
     invalid-DER-length error; standard mode never trims;
   - zero certificates is NoItemsFound, detail "no
     certificates found in PEM file". *)
type pem_section_kind =
  | Pem_certificate
  | Pem_crl
  | Pem_private_key
  | Pem_other of string

type pem_section = {
  ps_kind : pem_section_kind;
  ps_der : string; (* decoded bytes *)
  ps_malformed : string option; (* parser error detail *)
}

let pem_is_trusted_bundle pem_text = contains pem_text "TRUSTED CERTIFICATE"

let pem_normalize_labels pem_text =
  if not (pem_is_trusted_bundle pem_text) then pem_text
  else begin
    let replace_all s from into =
      let buf = Buffer.create (String.length s) in
      let n = String.length s and m = String.length from in
      let i = ref 0 in
      while !i < n do
        if !i + m <= n && String.sub s !i m = from then begin
          Buffer.add_string buf into;
          i := !i + m
        end
        else begin
          Buffer.add_char buf s.[!i];
          incr i
        end
      done;
      Buffer.contents buf
    in
    replace_all
      (replace_all pem_text "BEGIN TRUSTED CERTIFICATE" "BEGIN CERTIFICATE")
      "END TRUSTED CERTIFICATE" "END CERTIFICATE"
  end

(* first_der_item / der_item_length, verbatim semantics: only
   the outer tag+length is read; short form, long form with
   checked arithmetic, indefinite length (0x80) rejected, any
   declared length past the input rejected. *)
let der_item_length der =
  let n = String.length der in
  if n < 2 then None
  else begin
    let length_octet = Char.code der.[1] in
    if length_octet land 0x80 = 0 then begin
      let total = 2 + length_octet in
      if total <= n then Some total else None
    end
    else begin
      let length_octets = length_octet land 0x7f in
      if length_octets = 0 then None
      else if 2 + length_octets > n then None
      else begin
        let content_length = ref 0 in
        let overflow = ref false in
        for i = 0 to length_octets - 1 do
          let byte = Char.code der.[2 + i] in
          if !content_length > (max_int - byte) / 256 then overflow := true
          else content_length := (!content_length * 256) + byte
        done;
        if !overflow then None
        else begin
          let total = 2 + length_octets + !content_length in
          if total <= n && total >= 0 then Some total else None
        end
      end
    end
  end

let first_der_item der =
  match der_item_length der with
  | Some length -> Some (String.sub der 0 length)
  | None -> None

type tls_ca_error =
  | Ca_read_file of { source_env : string; path : string; source : string }
  | Ca_invalid_file of { source_env : string; path : string; detail : string }
  | Ca_register_certificate of {
      source_env : string;
      path : string;
      certificate_index : int; (* 1-based *)
      source : string;
    }
  | Ca_register_rustls_certificate of {
      source_env : string;
      path : string;
      certificate_index : int;
      source : string;
    }
  | Ca_build_client_with_custom_ca of {
      source_env : string;
      path : string;
      source : string;
    }
  | Ca_build_client_with_system_roots of string

let tls_ca_error_message = function
  | Ca_read_file { source_env; path; source } ->
      Printf.sprintf "Failed to read CA certificate file %s selected by %s: %s. %s"
        path source_env source L.tls_ca_cert_hint
  | Ca_invalid_file { source_env; path; detail } ->
      Printf.sprintf "Failed to load CA certificates from %s selected by %s: %s. %s"
        path source_env detail L.tls_ca_cert_hint
  | Ca_register_certificate { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to parse certificate #%d from %s selected by %s: %s. %s"
        certificate_index path source_env source L.tls_ca_cert_hint
  | Ca_register_rustls_certificate
      { source_env; path; certificate_index; source } ->
      Printf.sprintf
        "Failed to register certificate #%d from %s selected by %s in rustls root store: %s. %s"
        certificate_index path source_env source L.tls_ca_cert_hint
  | Ca_build_client_with_custom_ca { source_env; path; source } ->
      Printf.sprintf "Failed to build HTTP client while using CA bundle from %s (%s): %s"
        source_env path source
  | Ca_build_client_with_system_roots source ->
      "Failed to build HTTP client while using system root certificates: "
      ^ source

(* io::Error conversion kinds: read errors keep the source
   kind; invalid/register are InvalidData; build failures are
   Other. *)
let tls_ca_error_io_kind = function
  | Ca_read_file _ -> "source-kind"
  | Ca_invalid_file _ | Ca_register_certificate _
  | Ca_register_rustls_certificate _ ->
      "InvalidData"
  | Ca_build_client_with_custom_ca _ | Ca_build_client_with_system_roots _ ->
      "Other"

(* Collect certificates from parsed sections, in order, with
   the exact failure precedence: section parse error first
   (even for CRL), then trusted-trim failure, empty last. *)
let tls_collect_certificates ~bundle ~trusted sections =
  let certs = ref [] in
  let crl_logged = ref false in
  let rec go = function
    | [] ->
        if !certs = [] then
          Error
            (Ca_invalid_file
               {
                 source_env = bundle.cb_source_env;
                 path = bundle.cb_path;
                 detail = "no certificates found in PEM file";
               })
        else Ok (List.rev !certs, !crl_logged)
    | section :: rest -> (
        match section.ps_malformed with
        | Some detail ->
            Error
              (Ca_invalid_file
                 {
                   source_env = bundle.cb_source_env;
                   path = bundle.cb_path;
                   detail = "failed to parse PEM file: " ^ detail;
                 })
        | None -> (
            match section.ps_kind with
            | Pem_certificate -> (
                let der =
                  if trusted then first_der_item section.ps_der
                  else Some section.ps_der
                in
                match der with
                | None ->
                    Error
                      (Ca_invalid_file
                         {
                           source_env = bundle.cb_source_env;
                           path = bundle.cb_path;
                           detail =
                             "failed to extract certificate data from TRUSTED CERTIFICATE: invalid DER length";
                         })
                | Some der ->
                    certs := der :: !certs;
                    go rest)
            | Pem_crl ->
                crl_logged := true;
                go rest
            | Pem_private_key | Pem_other _ -> go rest))
  in
  go sections

(* Registration order: certificates register one by one,
   1-based index in the error, first failure aborts (later
   certificates are never attempted, earlier ones stay
   registered in the discarded builder). *)
let tls_register_certificates ~bundle ~rustls_store certificates register =
  let rec go index = function
    | [] -> Ok ()
    | cert :: rest -> (
        match register cert with
        | Ok () -> go (index + 1) rest
        | Error source ->
            Error
              (if rustls_store then
                 Ca_register_rustls_certificate
                   {
                     source_env = bundle.cb_source_env;
                     path = bundle.cb_path;
                     certificate_index = index;
                     source;
                   }
               else
                 Ca_register_certificate
                   {
                     source_env = bundle.cb_source_env;
                     path = bundle.cb_path;
                     certificate_index = index;
                     source;
                   }))
  in
  go 1 certificates

(* Windows proxy material (client_tls windows_proxy_tls),
   order precision: no material -> Default (no provider
   ensure); explicit root -> empty store + each PEM cert added
   (zero certs yields an empty store, not an error); identity
   only -> env/native root store; provider ensured AFTER roots
   are built; identity certs collected before the key search;
   the LAST private key wins; no key is InvalidData
   "missing private key"; empty cert chain reaches
   with_client_auth_cert and errors there. *)
type windows_proxy_tls_decision =
  | Wpt_default
  | Wpt_custom of {
      roots : [ `Explicit_pem | `Env_or_native ];
      identity_certs : int;
      identity_key : [ `None | `Last_of of int | `Missing ];
    }

let windows_proxy_tls_decide ~explicit_root_certs ~identity =
  match (explicit_root_certs, identity) with
  | None, None -> Wpt_default
  | root, identity ->
      let certs, keys =
        match identity with None -> (0, 0) | Some (c, k) -> (c, k)
      in
      Wpt_custom
        {
          roots = (if root <> None then `Explicit_pem else `Env_or_native);
          identity_certs = certs;
          identity_key =
            (if identity = None then `None
             else if keys = 0 then `Missing
             else `Last_of keys);
        }

let windows_proxy_missing_key_message = "missing private key"

(* Fallback source-chain precision (tls_backend_fallback):
   should_retry_with_rustls requires is_connect, not timeout,
   and error.source() present; the TOP-LEVEL reqwest message
   is never scanned, only the source chain.  Per chain entry:
   veto markers are checked before recognised markers in the
   same entry and veto the whole retry immediately; a
   recognised marker sets the flag but scanning continues, so
   a later veto still kills it.  Lowercasing is ASCII-only.
   The Schannel code matches only a downcast io::Error raw OS
   error, or the two message spellings. *)
type tls_chain_entry = {
  ce_message : string;
  ce_raw_os_error : int option;
  ce_is_io_error : bool;
}

let tls_entry_vetoed entry =
  let message = lowercase entry.ce_message in
  List.exists (contains message) L.tls_certificate_veto_markers

let tls_entry_recognised entry =
  let message = lowercase entry.ce_message in
  contains message "bad protocol version"
  || contains message "tlsv1 alert protocol version"
  || (entry.ce_is_io_error
     && entry.ce_raw_os_error = Some L.tls_schannel_protocol_version_error)
  || contains message "(os error -2146893054)"
  || contains message "0x80090302"

let tls_chain_retryable_precise chain =
  let recognised = ref false in
  let rec go = function
    | [] -> !recognised
    | entry :: rest ->
        if tls_entry_vetoed entry then false
        else begin
          if tls_entry_recognised entry then recognised := true;
          go rest
        end
  in
  go chain

let tls_should_retry_precise ~is_connect ~is_timeout ~top_message:_ ~source_chain
    =
  is_connect && (not is_timeout) && source_chain <> []
  && tls_chain_retryable_precise source_chain

(* DestinationRoute key corners: https only; host_str must be
   present; host ASCII-lowercased (IDNA/punycode already
   applied by the URL parser, trailing dot preserved and
   distinct); port is explicit-or-known-default, so explicit
   443 and implicit 443 are the same key; userinfo, path,
   query and fragment never enter the key; the outbound route
   is part of the key by structural equality. *)
type tls_destination_key = {
  dk_host : string;
  dk_port : int;
  dk_route : string;
}

let tls_destination_key ~route ~scheme ~host ~port =
  if scheme <> "https" then None
  else
    match host with
    | None | Some "" -> None
    | Some host ->
        Some
          {
            dk_host = lowercase host;
            dk_port = Option.value port ~default:443;
            dk_route = route;
          }

(* RustlsClientCache precision: capacity 16 destinations;
   remember() of an already-cached destination returns early
   (no eviction, and the route client is NOT inserted even if
   absent); eviction removes an ARBITRARY destination
   (HashSet iteration order upstream -- any resident may go,
   modelled here as the set of possible evictions), dropping
   its route client only when no remaining destination uses
   that route; the route client is or_insert (first client
   for a route wins, later remembers keep it); lock poisoning
   is recovered via into_inner, never propagated. *)
type tls_cache_state = {
  cs_destinations : tls_destination_key list;
  cs_route_clients : (string * string) list; (* route -> client id *)
}

let tls_cache_empty_state = { cs_destinations = []; cs_route_clients = [] }

let tls_cache_requires state key = List.mem key state.cs_destinations

let tls_cache_possible_evictions state key =
  if List.mem key state.cs_destinations then []
  else if List.length state.cs_destinations < L.tls_max_cached_rustls_destinations
  then []
  else state.cs_destinations

let tls_cache_remember_precise state ~key ~client_id ~evict =
  if List.mem key state.cs_destinations then state
  else begin
    let destinations, route_clients =
      if
        List.length state.cs_destinations
        >= L.tls_max_cached_rustls_destinations
      then begin
        let evicted =
          match evict with
          | Some e when List.mem e state.cs_destinations -> e
          | _ -> List.hd state.cs_destinations
        in
        let rest =
          List.filter (fun d -> d <> evicted) state.cs_destinations
        in
        let clients =
          if List.exists (fun d -> d.dk_route = evicted.dk_route) rest then
            state.cs_route_clients
          else
            List.filter
              (fun (route, _) -> route <> evicted.dk_route)
              state.cs_route_clients
        in
        (rest, clients)
      end
      else (state.cs_destinations, state.cs_route_clients)
    in
    let route_clients =
      if List.mem_assoc key.dk_route route_clients then route_clients
      else route_clients @ [ (key.dk_route, client_id) ]
    in
    {
      cs_destinations = destinations @ [ key ];
      cs_route_clients = route_clients;
    }
  end

(* Provider installation precision (rustls-provider): the Once
   body runs at most once; install_default error (host already
   installed) returns silently WITHOUT the P-521 assertion;
   only a codex-installed provider is asserted, and a missing
   default after a successful install panics.  Later calls are
   no-ops regardless of provider state. *)
type tls_provider_install =
  | Install_noop_once_done
  | Install_host_preserved_no_assert
  | Install_codex_assert_p521
  | Install_panic_missing_default
  | Install_panic_unsupported_scheme

let tls_provider_install_decide ~once_done ~host_already_installed
    ~default_present_after_install ~supports_p521 =
  if once_done then Install_noop_once_done
  else if host_already_installed then Install_host_preserved_no_assert
  else if not default_present_after_install then Install_panic_missing_default
  else if not supports_p521 then Install_panic_unsupported_scheme
  else Install_codex_assert_p521

(* Precomputed TLS backend matrix, verified against
   tls_builder_decide: (platform, explicit_rustls, identity,
   env_bundle, expected backend name, expected roots tag). *)
let tls_backend_name = function
  | L.Tls_native -> "native"
  | L.Tls_rustls -> "rustls"
  | L.Tls_macos_rustls_platform_verifier -> "macos-platform-verifier"
  | L.Tls_windows_proxy_rustls_custom -> "windows-proxy-custom"
  | L.Tls_windows_proxy_default -> "windows-proxy-default"

let tls_roots_tag = function
  | Roots_native_only -> "native"
  | Roots_native_plus_env_bundle _ -> "native+env"
  | Roots_explicit_only -> "explicit-only"
  | Roots_platform_verifier_only -> "platform-verifier"
  | Roots_platform_verifier_ca_precedence _ -> "platform-verifier+ca"

let precomputed_tls_matrix =
  [
    ("linux", false, false, false, "native", "native");
    ("linux", false, false, true, "rustls", "native+env");
    ("linux", false, true, false, "rustls", "native");
    ("linux", true, false, false, "rustls", "native");
    ("macos", false, false, false, "native", "native");
    ("windows", false, false, true, "rustls", "native+env");
  ]

let verify_precomputed_tls_matrix () =
  let platform_of = function
    | "macos" -> L.Platform_macos
    | "windows" -> L.Platform_windows
    | _ -> L.Platform_linux
  in
  List.filter_map
    (fun (platform, explicit, identity, bundle, backend, roots) ->
      let decision =
        tls_builder_decide
          {
            tb_platform = platform_of platform;
            tb_explicit_rustls = explicit;
            tb_http2_prior_knowledge = false;
            tb_macos_platform_verifier = false;
            tb_explicit_root = false;
            tb_client_identity = identity;
            tb_env =
              (if bundle then
                 [ (L.tls_ca_env_codex, Env_utf8 "/tmp/ca.pem") ]
               else []);
          }
      in
      if
        tls_backend_name decision.td_backend = backend
        && tls_roots_tag decision.td_roots = roots
      then None
      else
        Some
          (Printf.sprintf
             "tls matrix %s explicit=%b identity=%b bundle=%b: expected %s/%s got %s/%s"
             platform explicit identity bundle backend roots
             (tls_backend_name decision.td_backend)
             (tls_roots_tag decision.td_roots)))
    precomputed_tls_matrix

(* ================================================================ *)
(* 5. Live interpreter body: program execution for live decisions    *)
(* ================================================================ *)

(* The live bodies this partition owns are executed as small
   programs over explicit state, so ordering, recheck and
   drop semantics are observable in the trace instead of being
   folded into one-shot predicates.  Three interpreters:

   - rpc program: initialize gate, experimental gate, admission
     + recheck, serialization scope, gate drop, handler, error
     send (round-11 rpc_dispatch steps, executed here as an
     instruction stream the appserver track can step);
   - tls fallback program: native attempt, classification,
     cache remember, rustls retry, per destination+route;
   - token program: DEFLATE token execution with window state
     (tokens_execute above) plus per-token trace. *)

type rpc_instr =
  | Rpc_check_initialized
  | Rpc_check_experimental
  | Rpc_track_request
  | Rpc_admit
  | Rpc_enqueue_serialized of string (* scope key *)
  | Rpc_spawn_unscoped
  | Rpc_gate_check
  | Rpc_recheck_admission
  | Rpc_handle
  | Rpc_send_error
  | Rpc_send_response

let rpc_instr_name = function
  | Rpc_check_initialized -> "check-initialized"
  | Rpc_check_experimental -> "check-experimental"
  | Rpc_track_request -> "track-initialized-request"
  | Rpc_admit -> "turn-admission-admit"
  | Rpc_enqueue_serialized scope -> "enqueue-serialized:" ^ scope
  | Rpc_spawn_unscoped -> "spawn-unscoped"
  | Rpc_gate_check -> "gate-check"
  | Rpc_recheck_admission -> "turn-admission-recheck"
  | Rpc_handle -> "handle"
  | Rpc_send_error -> "send-error"
  | Rpc_send_response -> "send-response"

let rpc_compile _session ~request =
  let admission = L.rpc_admission_class request.L.rq_method in
  let scope =
    L.rpc_default_scope ~method_:request.L.rq_method
      ~thread_id:request.L.rq_thread_id
  in
  [ Rpc_check_initialized; Rpc_check_experimental; Rpc_track_request ]
  @ (match admission with
    | L.Admission_none -> []
    | L.Admission_runtime | L.Admission_turn -> [ Rpc_admit ])
  @ [
      (match scope with
      | L.Scope_none -> Rpc_spawn_unscoped
      | scope ->
          Rpc_enqueue_serialized
            (Option.value (L.rpc_scope_key ~connection_id:0 scope)
               ~default:"unscoped"));
      Rpc_gate_check;
    ]
  @ (if L.rpc_admission_recheck admission then [ Rpc_recheck_admission ]
     else [])
  @ [ Rpc_handle ]

type rpc_run_result = {
  rpc_outcome : L.rpc_outcome;
  rpc_trace : string list;
}

(* Execute the rpc program against live session/draining state.
   Draining is sampled at admit and again at recheck (the two
   samples may differ; the caller supplies both), the gate is
   sampled once, and the handler runs only if every gate
   passes -- matching message_processor ordering. *)
let rpc_interpret session ~draining_at_admit ~draining_at_recheck ~request
    ~handle =
  let program = rpc_compile session ~request in
  let trace = ref [] in
  let step instr = trace := rpc_instr_name instr :: !trace in
  let finish outcome =
    { rpc_outcome = outcome; rpc_trace = List.rev !trace }
  in
  let rec go = function
    | [] -> finish (L.Rpc_error_sent L.rpc_not_initialized_error)
    | instr :: rest -> (
        step instr;
        match instr with
        | Rpc_check_initialized ->
            if request.L.rq_method = "initialize" then begin
              (* initialize itself is handled by the session gate
                 in round 11; here it short-circuits to handle *)
              match handle request with
              | Ok payload -> finish (L.Rpc_responded payload)
              | Error err ->
                  step Rpc_send_error;
                  finish (L.Rpc_error_sent err)
            end
            else if not session.L.rs_initialized then begin
              step Rpc_send_error;
              finish (L.Rpc_error_sent L.rpc_not_initialized_error)
            end
            else go rest
        | Rpc_check_experimental -> (
            match request.L.rq_experimental_reason with
            | Some reason when not session.L.rs_experimental_api ->
                step Rpc_send_error;
                finish
                  (L.Rpc_error_sent
                     (L.rpc_invalid_request
                        (L.rpc_experimental_required_message reason)))
            | _ -> go rest)
        | Rpc_track_request | Rpc_enqueue_serialized _ | Rpc_spawn_unscoped
          ->
            go rest
        | Rpc_admit ->
            if draining_at_admit then begin
              step Rpc_send_error;
              finish (L.Rpc_error_sent L.rpc_server_draining_error)
            end
            else go rest
        | Rpc_gate_check ->
            if not (L.rpc_gate_run_admitted session) then
              finish L.Rpc_dropped_by_gate
            else go rest
        | Rpc_recheck_admission ->
            if draining_at_recheck then begin
              step Rpc_send_error;
              finish (L.Rpc_error_sent L.rpc_server_draining_error)
            end
            else go rest
        | Rpc_handle -> (
            match handle request with
            | Ok payload ->
                step Rpc_send_response;
                finish (L.Rpc_responded payload)
            | Error err ->
                step Rpc_send_error;
                finish (L.Rpc_error_sent err))
        | Rpc_send_error | Rpc_send_response -> go rest)
  in
  go program

(* TLS fallback program execution: one destination+route,
   native first unless the cache already requires rustls; a
   recognised negotiation failure remembers the destination
   and retries once over rustls; any other failure, or a
   rustls failure, is final.  The retry never re-runs native
   and never downgrades to plaintext. *)
type tls_attempt_outcome =
  | Attempt_ok
  | Attempt_connect_error of {
      is_timeout : bool;
      source_chain : tls_chain_entry list;
    }
  | Attempt_other_error of string

type tls_fallback_result = {
  tf_backend_used : L.tls_backend;
  tf_retried : bool;
  tf_cache : tls_cache_state;
  tf_trace : string list;
  tf_error : string option;
}

let tls_fallback_interpret ~cache ~key ~client_id ~attempt =
  let trace = ref [] in
  let step s = trace := s :: !trace in
  let finish backend retried cache error =
    {
      tf_backend_used = backend;
      tf_retried = retried;
      tf_cache = cache;
      tf_trace = List.rev !trace;
      tf_error = error;
    }
  in
  if tls_cache_requires cache key then begin
    step "cache-requires-rustls";
    step "attempt:rustls";
    match attempt L.Tls_rustls with
    | Attempt_ok -> finish L.Tls_rustls false cache None
    | Attempt_connect_error _ ->
        finish L.Tls_rustls false cache (Some "connect error (rustls)")
    | Attempt_other_error msg -> finish L.Tls_rustls false cache (Some msg)
  end
  else begin
    step "attempt:native";
    match attempt L.Tls_native with
    | Attempt_ok -> finish L.Tls_native false cache None
    | Attempt_other_error msg -> finish L.Tls_native false cache (Some msg)
    | Attempt_connect_error { is_timeout; source_chain } ->
        step "classify-connect-error";
        if
          tls_should_retry_precise ~is_connect:true ~is_timeout
            ~top_message:"" ~source_chain
        then begin
          step "remember-destination";
          let cache =
            tls_cache_remember_precise cache ~key ~client_id ~evict:None
          in
          step "attempt:rustls";
          match attempt L.Tls_rustls with
          | Attempt_ok -> finish L.Tls_rustls true cache None
          | Attempt_connect_error _ ->
              finish L.Tls_rustls true cache (Some "connect error (rustls)")
          | Attempt_other_error msg ->
              finish L.Tls_rustls true cache (Some msg)
        end
        else finish L.Tls_native false cache (Some "connect error (native)")
  end

(* Token program trace: execute with a per-token trace and the
   window size after each token, for golden comparison. *)
let tokens_interpret tokens =
  let out = Buffer.create 8192 in
  let trace = ref [] in
  let rec go index = function
    | [] -> Ok (Buffer.contents out, List.rev !trace)
    | token :: rest -> (
        match tokens_execute [ token ] with
        | Error _ when Buffer.length out = 0 -> (
            (* A leading match is invalid; report it directly. *)
            match token with
            | P.Match (_, dist) ->
                Error
                  (Printf.sprintf
                     "token %d: match distance %d exceeds produced 0" index
                     dist)
            | P.Literal byte ->
                Error (Printf.sprintf "token %d: literal %d" index byte))
        | _ -> (
            (* Replay against the accumulated window. *)
            let produced = Buffer.length out in
            match token with
            | P.Literal byte ->
                if byte < 0 || byte > 255 then
                  Error
                    (Printf.sprintf "token %d: literal out of range %d" index
                       byte)
                else begin
                  Buffer.add_char out (Char.chr byte);
                  trace :=
                    Printf.sprintf "%d:%s->%d" index (token_to_string token)
                      (Buffer.length out)
                    :: !trace;
                  go (index + 1) rest
                end
            | P.Match (len, dist) ->
                if dist < 1 || dist > produced then
                  Error
                    (Printf.sprintf
                       "token %d: match distance %d exceeds produced %d"
                       index dist produced)
                else begin
                  for _ = 1 to len do
                    let pos = Buffer.length out - dist in
                    Buffer.add_char out (Buffer.nth out pos)
                  done;
                  trace :=
                    Printf.sprintf "%d:%s->%d" index (token_to_string token)
                      (Buffer.length out)
                    :: !trace;
                  go (index + 1) rest
                end))
  in
  go 0 tokens
