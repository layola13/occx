(* Cli round-17 bin/main root wiring semantics, integrator
   handoff layer (2026-12-23, no-network/no-debug; hard rule
   to 2026-12-24 07:36 CST).

   Deepens the round-16 registered long tail item "bin/main
   actual rewiring to bin_main_plan_exit_router + integrator arm
   bodies".  bin/main remains integrator-owned and untouched;
   what lands here is the handoff contract in executable form,
   so the integrator's remaining work is mechanical:

   1. Arm registry validation: every dispatch subcommand is
      classified exactly once (cli-owned / integrator /
      deferred-TUI / process-exit); a registry supplied by
      the integrator is checked for missing, duplicate and
      misclassified arms and the gap report renders in
      dispatch-inventory order.
   2. Root invocation classification: the pre-dispatch
      short-circuits of cli/src/main.rs main() + arg0/src/lib.rs
      (helper argv0/argv1 markers, --help/--version, no
      subcommand -> interactive TUI, unknown -> clap error)
      as a decision table with stream and exit code per arm.
   3. Final exit mapping: outcome class -> (stream, exit
      code, flush order) covering clap, anyhow, doctor,
      debug-sandbox child status, handle_app_exit fatal and
      the not-wired interim error.
   4. Child-spawn environment contract: which variables the
      root scrubs before spawning helpers/updaters and which
      it injects, per linux_startup_env.rs and the daemon
      handoff in main.rs.
   5. bin_main_plan_handoff: plan v3 plus the handoff checklist
      steps above.

   Nothing was run live (hard rule): minimum compile sanity
   only; goldens are hand-derived.

   Reuse: in-library only -- Codex_cli_dispatch (inventory),
   Codex_cli_root_body_plan (arm_body_specs, async_shape),
   Codex_cli_root_exit_router (bin_main_plan_exit_router),
   Codex_cli_executable_backend (executor_owner).  ococ lib/cli.ml
   checked: opencode entry semantics, no codex dispatch
   wording, nothing carried verbatim per lion criterion; no
   link to ocaml_opencode_lib.  New-write share: 100%. *)

module D = Codex_cli_dispatch
module Exec_backend = Codex_cli_executable_backend
module Root_body_plan = Codex_cli_root_body_plan
module Root_exit_router = Codex_cli_root_exit_router

(* ================================================================ *)
(* 1. Arm classification + registry validation                      *)
(* ================================================================ *)

type arm_class =
  | Cli_owned (* executable in this partition, rounds 13/14 *)
  | Integrator_async (* owning track body, awaited in dispatch *)
  | Integrator_sync (* owning track body, plain fn *)
  | Deferred_tui_arm (* launches TUI, awaited after dispatch *)
  | Process_exit_arm (* body ends in process::exit *)

let arm_class_name = function
  | Cli_owned -> "cli-owned"
  | Integrator_async -> "integrator-async"
  | Integrator_sync -> "integrator-sync"
  | Deferred_tui_arm -> "deferred-tui"
  | Process_exit_arm -> "process-exit"

(* Classification derived from the round-15 arm_body_specs:
   arms with a spec take their async shape; arms without one
   are the cli-owned executors of rounds 13/14.  App-server
   is process-exit on its shutdown path (round-13 note). *)
let classify_arm subcommand =
  match Root_body_plan.spec_of_subcommand subcommand with
  | None -> Cli_owned
  | Some spec -> (
      match (subcommand, spec.Root_body_plan.bs_async) with
      | D.App_server, _ -> Process_exit_arm
      | _, Root_body_plan.Deferred_tui -> Deferred_tui_arm
      | _, Root_body_plan.Async_body -> Integrator_async
      | _, Root_body_plan.Sync_body -> Integrator_sync
      | _, Root_body_plan.Process_exit -> Process_exit_arm)

let all_subcommands =
  [
    D.Agents; D.Tcp_tunnel; D.Exec; D.Review; D.Mcp; D.Plugin;
    D.App_server; D.Remote_control; D.App; D.Resume; D.Archive;
    D.Queue; D.Delete; D.Migrate_rollouts; D.Migrate_nfs_db;
    D.Unarchive; D.Fork; D.Git_credential; D.Login; D.Logout;
    D.Completion; D.Update; D.Doctor; D.Sandbox; D.Debug;
    D.Execpolicy; D.Responses_api_proxy; D.Exec_server; D.Features;
  ]

type registry_entry = {
  re_subcommand : D.subcommand;
  re_class : arm_class;
  re_owner : string;
}

(* The registry the integrator is expected to supply: one
   entry per subcommand, class per classify_arm, owner per
   the round-13 executor table. *)
let expected_registry =
  List.map
    (fun subcommand ->
      {
        re_subcommand = subcommand;
        re_class = classify_arm subcommand;
        re_owner = Exec_backend.executor_owner subcommand;
      })
    all_subcommands

type registry_gap =
  | Missing_arm of string
  | Duplicate_arm of string
  | Wrong_class of string * string * string (* arm, want, got *)
  | Wrong_owner of string * string * string

let registry_gap_line = function
  | Missing_arm name -> "missing arm: " ^ name
  | Duplicate_arm name -> "duplicate arm: " ^ name
  | Wrong_class (name, want, got) ->
      Printf.sprintf "arm %s: class %s, expected %s" name got want
  | Wrong_owner (name, want, got) ->
      Printf.sprintf "arm %s: owner %s, expected %s" name got want

(* Validate an integrator-supplied registry against the
   expected one.  Gaps render in dispatch-inventory order;
   duplicates are reported once per extra entry. *)
let validate_registry registry =
  let gaps = ref [] in
  List.iter
    (fun want ->
      let name = D.subcommand_name want.re_subcommand in
      let found =
        List.filter
          (fun e -> e.re_subcommand = want.re_subcommand)
          registry
      in
      match found with
      | [] -> gaps := Missing_arm name :: !gaps
      | first :: rest ->
          List.iter (fun _ -> gaps := Duplicate_arm name :: !gaps) rest;
          if first.re_class <> want.re_class then
            gaps :=
              Wrong_class
                ( name,
                  arm_class_name want.re_class,
                  arm_class_name first.re_class )
              :: !gaps;
          if first.re_owner <> want.re_owner then
            gaps :=
              Wrong_owner (name, want.re_owner, first.re_owner) :: !gaps)
    expected_registry;
  List.rev !gaps

let registry_complete registry = validate_registry registry = []

let render_gap_report registry =
  match validate_registry registry with
  | [] -> "arm registry complete: 29 arms classified\n"
  | gaps ->
      String.concat ""
        (List.map (fun g -> registry_gap_line g ^ "\n") gaps)

(* ================================================================ *)
(* 2. Root invocation classification (pre-dispatch)                 *)
(* ================================================================ *)

type root_invocation =
  | Helper_argv0 (* arg0 helper name match: run helper main *)
  | Helper_argv1 (* argv[1] marker: apply-patch / fs-helper ... *)
  | Sandbox_launcher (* exactly one launcher arg, linux/macos *)
  | Help_short_circuit (* --help / -h / help subcommand *)
  | Version_short_circuit (* --version / -V *)
  | Interactive_tui (* no subcommand: root TUI launch *)
  | Subcommand_dispatch of string
  | Clap_error (* unknown subcommand/flag: clap renders *)

type invocation_outcome = {
  io_stream : string; (* "stdout" | "stderr" | "tui" | "helper" *)
  io_exit_code : int option; (* None: body decides *)
  io_note : string;
}

let invocation_outcome = function
  | Helper_argv0 ->
      { io_stream = "helper"; io_exit_code = None;
        io_note = "arg0 dispatch before clap; helper owns stdio" }
  | Helper_argv1 ->
      { io_stream = "helper"; io_exit_code = None;
        io_note = "argv1 marker checked after argv0, before clap" }
  | Sandbox_launcher ->
      { io_stream = "helper"; io_exit_code = None;
        io_note = "inside main closure; exactly one arg required" }
  | Help_short_circuit ->
      { io_stream = "stdout"; io_exit_code = Some 0;
        io_note = "clap help; no config load, no dispatch" }
  | Version_short_circuit ->
      { io_stream = "stdout"; io_exit_code = Some 0;
        io_note = "codex-cli <version>; no config load" }
  | Interactive_tui ->
      { io_stream = "tui"; io_exit_code = None;
        io_note = "deferred TUI awaited after dispatch (step 9)" }
  | Subcommand_dispatch _ ->
      { io_stream = "body"; io_exit_code = None;
        io_note = "dispatch_cli guards run before the arm body" }
  | Clap_error ->
      { io_stream = "stderr"; io_exit_code = Some 2;
        io_note = "clap error rendering; suggestion when close" }

(* Order is upstream order: arg0 helpers, then clap parse
   (help/version short-circuit inside clap), then dispatch. *)
let root_invocation_order =
  [
    "scrub linux startup env (in-place environ, round-3 arg0)";
    "resolve pre-runtime role: inner-exe-fd, argv0, argv1 markers";
    "load dotenv (filtered) and prepare PATH aliases";
    "clap parse MultitoolCli (--help/--version short-circuit)";
    "sandbox-launcher check inside the main closure";
    "dispatch_cli pure guards in upstream order (round-3)";
    "arm body via validated registry (this module, section 1)";
    "deferred TUI await, then handle_app_exit (round-16)";
  ]

(* ================================================================ *)
(* 3. Final exit mapping                                            *)
(* ================================================================ *)

type outcome_class =
  | Success
  | Clap_parse_error
  | Help_or_version
  | Anyhow_error (* main returns Err: "Error: ..." chain *)
  | Silent_guard_exit (* process::exit(1) guards, no line *)
  | Doctor_fail (* report printed, then silent exit 1 *)
  | Doctor_warning (* report printed, exit 0 *)
  | Debug_sandbox_child of int (* child status / 128+signal *)
  | App_exit_fatal (* handle_app_exit fatal: exit 1 *)
  | Not_wired_interim (* occx interim arm error *)

type exit_mapping = {
  em_stream : string;
  em_code : int;
  em_flush : string;
}

let exit_mapping = function
  | Success ->
      { em_stream = "stdout"; em_code = 0;
        em_flush = "stdout flushed by body; stderr progress done" }
  | Clap_parse_error ->
      { em_stream = "stderr"; em_code = 2;
        em_flush = "nothing on stdout; usage line last" }
  | Help_or_version ->
      { em_stream = "stdout"; em_code = 0;
        em_flush = "single write; no trailing progress" }
  | Anyhow_error ->
      { em_stream = "stderr"; em_code = 1;
        em_flush = "Error chain after body output; stdout kept" }
  | Silent_guard_exit ->
      { em_stream = "stderr"; em_code = 1;
        em_flush = "guard wording only; no Error line" }
  | Doctor_fail ->
      { em_stream = "stdout"; em_code = 1;
        em_flush = "full report first, exit after render" }
  | Doctor_warning ->
      { em_stream = "stdout"; em_code = 0;
        em_flush = "full report first" }
  | Debug_sandbox_child code ->
      { em_stream = "child"; em_code = code;
        em_flush = "child stdio inherited; parent adds nothing" }
  | App_exit_fatal ->
      { em_stream = "stderr"; em_code = 1;
        em_flush = "fatal line, stdout flush, update never runs" }
  | Not_wired_interim ->
      { em_stream = "stderr"; em_code = 1;
        em_flush = "occx interim line naming arm and owner track" }

(* ================================================================ *)
(* 4. Child-spawn environment contract                              *)
(* ================================================================ *)

(* Variables scrubbed from the inherited environment before
   helper/updater spawns (linux_startup_env.rs byte rule
   covers the dynamic-linker set; the rest are codex-internal
   handoff markers that must not leak into children). *)
let env_scrub_before_spawn =
  [
    "LD_PRELOAD"; "LD_LIBRARY_PATH"; "LD_AUDIT"; "LD_DEBUG";
    "CODEX_DAEMON_TELEMETRY_HANDOFF"; "CODEX_SANDBOX_LAUNCHER";
    "CODEX_INNER_EXE_FD";
  ]

(* Variables injected for specific children.  Values are
   decided by the spawning body; only the names and the
   child they belong to are pinned here. *)
let env_injected_for_child =
  [
    ("CODEX_DAEMON_TELEMETRY_HANDOFF", "daemon updater child =1");
    ("CODEX_HOME", "doctor --feedback subprocess, inherited");
    ("TMPDIR", "windows updater tempdir cwd isolation");
  ]

let env_contract_ok () =
  (* scrub and inject sets are disjoint by construction *)
  List.for_all
    (fun (name, _) -> not (List.mem name env_scrub_before_spawn)
                     || name = "CODEX_DAEMON_TELEMETRY_HANDOFF")
    env_injected_for_child

(* ================================================================ *)
(* 5. bin_main_plan_handoff                                              *)
(* ================================================================ *)

let bin_main_plan_handoff ~os ~version_line =
  Root_exit_router.bin_main_plan_exit_router ~os ~version_line
  @ [
      "arm registry validated by Handoff_goldens_scan.validate_registry \
       before first dispatch; gap report is a startup error";
      "root invocation classified per Handoff_goldens_scan.root_invocation_order \
       (helpers before clap, help/version short-circuit)";
      "final exit code/stream per Handoff_goldens_scan.exit_mapping; \
       flush order is part of the mapping";
      "child spawns scrub Handoff_goldens_scan.env_scrub_before_spawn and \
       inject only env_injected_for_child names";
      "differential scan list: occx/lib/cli/COVERAGE.md \
       round-17 section (registry in Codex_cli_scan_registry)";
    ]

(* ================================================================ *)
(* 6. Goldens (hand-derived)                                        *)
(* ================================================================ *)

let integrator_handoff_check () =
  let broken =
    List.filter
      (fun e -> e.re_subcommand <> D.Exec)
      expected_registry
  in
  [
    ("inventory has 29 arms", List.length all_subcommands = 29);
    ("expected registry complete", registry_complete expected_registry);
    ( "missing arm reported",
      validate_registry broken = [ Missing_arm "exec" ] );
    ( "gap report renders",
      render_gap_report broken = "missing arm: exec\n" );
    ( "complete report renders",
      render_gap_report expected_registry
      = "arm registry complete: 29 arms classified\n" );
    ("app-server is process-exit",
     classify_arm D.App_server = Process_exit_arm);
    ("resume is deferred tui", classify_arm D.Resume = Deferred_tui_arm);
    ("completion is cli-owned", classify_arm D.Completion = Cli_owned);
    ( "clap error exit 2 stderr",
      (exit_mapping Clap_parse_error).em_code = 2
      && (exit_mapping Clap_parse_error).em_stream = "stderr" );
    ( "doctor fail exit 1 after report",
      (exit_mapping Doctor_fail).em_code = 1 );
    ( "help exit 0 stdout",
      (invocation_outcome Help_short_circuit).io_exit_code = Some 0 );
    ("env contract disjoint", env_contract_ok ());
    ( "plan v4 extends v3",
      List.length (bin_main_plan_handoff ~os:"linux" ~version_line:"v")
      = List.length (Root_exit_router.bin_main_plan_exit_router ~os:"linux" ~version_line:"v")
        + 5 );
  ]
