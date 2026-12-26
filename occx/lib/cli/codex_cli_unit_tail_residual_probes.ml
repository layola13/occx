(* Cli unit-test surface, fourteenth executable-pinning round
   (2026-12-27; upstream 52baeae).  Cluster: the residual 2
   after round 13.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 445; remaining was 2.
   - Both remaining cases have a semantic core that runs for
     real on this host, so this round pins +2 executably.
     Cumulative pinned: 447 of 447; remaining 0.
   - doctor blocked_probe_fixture (B mock-IO / real process):
     upstream is a #[ignore] test fn sleeping 30s, invoked by
     returns_when_a_probe_process_does_not_exit as
     current_exe --ignored --exact
     doctor::filesystem_paths::tests::blocked_probe_fixture
     and probed with a 150ms budget.  The fixture entry below
     mirrors that invocation contract exactly: only the exact
     --ignored --exact <name> argv runs the 30s sleep, every
     other argv is not the fixture.  The probe spawns this
     very selftest executable (current_exe) with that argv
     through the production fs_probe_command and pins
     TimedOut with elapsed in [100ms, 5s): it really blocked
     past the budget and the probe really returned (and
     killed the child) instead of awaiting the 30s sleep.
   - main interactive_tui_future_stays_bounded (A pure /
     D-class layout residual stated): upstream constructs
     run_interactive_tui(TuiCli::parse_from(["codex"]), None,
     None, Arg0DispatchPaths::default()) and pins
     size_of_val(future) < 64 * 1024, guarding the dispatcher
     stack frame against a bloated captured launch state.
     Rust future layout itself has no OCaml counterpart; the
     semantic core pinned here is the captured launch state
     (default TuiCli, remote None, remote_auth_token_env
     None, default dispatch paths) staying under the same
     64 * 1024 bound, measured as reachable heap bytes of
     the production interactive_tui_launch_state.  A bloated
     neighbour (prompt over the bound) exceeds it, so the
     measurement is parameter-sensitive, not a constant.
   - Skip count: 0.  No silent skips, no fake-green: the
     fixture sleep is really entered (elapsed floor) and
     really cut short by the probe kill (elapsed ceiling);
     the size bound really trips on the bloated neighbour.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened. *)

open Codex_cli_parse

module D = Doctor
module Disp = Dispatch
module Tui = Tui_options

(* ---- doctor blocked_probe_fixture ---- *)

let blocked_probe_fixture_name =
  "doctor::filesystem_paths::tests::blocked_probe_fixture"

let blocked_probe_fixture_sleep_seconds = 30.0

let blocked_probe_fixture_args =
  [ "--ignored"; "--exact"; blocked_probe_fixture_name ]

(* Only the exact upstream harness argv selects the fixture;
   a missing --ignored, a missing --exact, a different test
   name, or extra args are not the fixture (fail-closed: the
   30s sleep can never be entered by a near-miss argv). *)
let is_blocked_probe_fixture_invocation args =
  args = blocked_probe_fixture_args

let run_blocked_probe_fixture_if_invoked argv =
  let args =
    match Array.to_list argv with _ :: rest -> rest | [] -> []
  in
  if is_blocked_probe_fixture_invocation args then (
    Unix.sleepf blocked_probe_fixture_sleep_seconds;
    true)
  else false

let blocked_probe_fixture_case () =
  let classifier_ok =
    is_blocked_probe_fixture_invocation blocked_probe_fixture_args
    && blocked_probe_fixture_sleep_seconds = 30.0
    && not
         (is_blocked_probe_fixture_invocation
            [ "--exact"; blocked_probe_fixture_name ])
    && not
         (is_blocked_probe_fixture_invocation
            [ "--ignored"; blocked_probe_fixture_name ])
    && not
         (is_blocked_probe_fixture_invocation
            [
              "--ignored";
              "--exact";
              "doctor::filesystem_paths::tests::other";
            ])
    && not
         (is_blocked_probe_fixture_invocation
            (blocked_probe_fixture_args @ [ "extra" ]))
    && not (is_blocked_probe_fixture_invocation [])
  in
  (* Real current_exe re-invocation under the production
     bounded probe, upstream budget 150ms, ceiling 5s. *)
  let started = Unix.gettimeofday () in
  let outcome =
    D.fs_probe_command
      (Sys.executable_name :: blocked_probe_fixture_args)
      ~budget_ms:150
  in
  let elapsed = Unix.gettimeofday () -. started in
  (* Negative neighbour: a non-fixture invocation of the same
     executable exits promptly and resolves, it does not
     block for the fixture sleep. *)
  let neighbour_started = Unix.gettimeofday () in
  let neighbour =
    D.fs_probe_command [ Sys.executable_name; "--dump-help" ]
      ~budget_ms:5000
  in
  let neighbour_elapsed = Unix.gettimeofday () -. neighbour_started in
  classifier_ok && outcome = D.Fs_timed_out && elapsed >= 0.1
  && elapsed < 5.0 && neighbour = D.Fs_resolved
  && neighbour_elapsed < 5.0

(* ---- main interactive_tui_future_stays_bounded ---- *)

let interactive_tui_future_bounded_case () =
  let state =
    Disp.make_interactive_tui_launch_state
      ~interactive:Tui.tui_cli_default ~remote:None
      ~remote_auth_token_env:None ~arg0_paths:Arg0.empty_dispatch_paths
  in
  let fields_ok =
    state.Disp.interactive = Tui.tui_cli_default
    && state.Disp.remote = None
    && state.Disp.remote_auth_token_env = None
    && state.Disp.arg0_paths = Arg0.empty_dispatch_paths
    && Tui.tui_entry_mode state.Disp.interactive = Tui.Tui_plain
  in
  let bound_ok =
    Disp.interactive_tui_launch_state_bound_bytes = 64 * 1024
    && Disp.interactive_tui_launch_state_stays_bounded state
    && Disp.interactive_tui_launch_state_size_bytes state > 0
  in
  (* Ordinary populated neighbours stay bounded. *)
  let populated =
    Disp.make_interactive_tui_launch_state
      ~interactive:
        {
          Tui.tui_cli_default with
          Tui.tui_prompt = Some "hello";
          Tui.tui_config_overrides = [ "model=\"gpt-5\"" ];
        }
      ~remote:(Some "ws://127.0.0.1:4500")
      ~remote_auth_token_env:(Some "CODEX_REMOTE_TOKEN")
      ~arg0_paths:
        {
          Arg0.codex_self_exe = Some "/usr/local/bin/codex";
          Arg0.codex_linux_sandbox_exe =
            Some "/usr/local/bin/codex-linux-sandbox";
          Arg0.main_execve_wrapper_exe = None;
        }
  in
  let populated_ok =
    Disp.interactive_tui_launch_state_stays_bounded populated
  in
  (* Bloated neighbour: a prompt larger than the whole bound
     must trip it -- the guard is not vacuous. *)
  let bloated =
    Disp.make_interactive_tui_launch_state
      ~interactive:
        {
          Tui.tui_cli_default with
          Tui.tui_prompt =
            Some
              (String.make
                 (Disp.interactive_tui_launch_state_bound_bytes + 1)
                 'x');
        }
      ~remote:None ~remote_auth_token_env:None
      ~arg0_paths:Arg0.empty_dispatch_paths
  in
  let bloated_ok =
    not (Disp.interactive_tui_launch_state_stays_bounded bloated)
    && Disp.interactive_tui_launch_state_size_bytes bloated
       >= Disp.interactive_tui_launch_state_bound_bytes
  in
  fields_ok && bound_ok && populated_ok && bloated_ok

let probes () =
  [
    ("doctor blocked_probe_fixture", blocked_probe_fixture_case ());
    ( "main interactive_tui_future_stays_bounded",
      interactive_tui_future_bounded_case () );
  ]
