(* Cli round-18 bin/main root wiring semantics, final
   handoff form (2026-12-23, no-network/no-debug; hard
   rule to 2026-12-24 07:36 CST).

   Rounds 11-17 built the root plan, interpreter,
   executable driver, cli-owned arms, arm specs, router,
   registry validation and bin_main_plan_handoff.  bin/main
   itself stays integrator-owned and untouched by this
   track (partition rule).  This module closes the cli
   side of that long tail by pinning the exact artefacts
   the integrator drops in, as data the differential loop
   can check mechanically:

   1. [bin_main_source]: the complete replacement text for
      occx/bin/main.ml's entry expression, referencing
      only the cli library's public driver
      (Codex_cli_executable_backend.bin_main_replacement over
      default_effects, registry pre-validated by round 17).
      Integrator effect bodies replace default_effects
      field-by-field; no other root code is needed.
   2. [arm_effect_signatures]: one row per dispatch arm
      (29) -- class and owner from the round-17 expected
      registry, plus the effect-record field that carries
      the body (re_execute for dispatch arms, re_launch_tui
      + re_await_tui for deferred TUI, process exit for
      app-server shutdown).
   3. [root_argv_examples]: canonical argv shapes per
      root invocation class (helper argv0/argv1, sandbox
      launcher, help/version, interactive, dispatch,
      clap error) with expected stream/exit, for the
      differential loop's first smoke set.
   4. [integrator_verification_steps]: ordered checklist
      the integrator runs after rewiring (registry gap
      report empty, help/version byte compare, unknown
      subcommand exit 2, completion stdout, not-wired
      arms error naming their owner) -- registered here,
      not executed this round (hard rule).
   5. bin_main_plan_bin_main_source = v4 + this round's steps.

   Reuse: in-library only -- Codex_cli_dispatch
   (inventory/names), Codex_cli_integrator_handoff (registry,
   classes, plan v4), Codex_cli_executable_backend (driver/effects).
   ococ lib/cli.ml checked: opencode entry semantics, no
   codex dispatch wording, nothing carried verbatim per
   lion criterion; no link to ocaml_opencode_lib.
   New-write share: 100%. *)

module D = Codex_cli_dispatch
module Integrator_handoff = Codex_cli_integrator_handoff

(* ================================================================ *)
(* 1. Exact bin/main replacement source (integrator drops in)       *)
(* ================================================================ *)

let bin_main_source =
  "(* occx bin/main: entry is the cli track's executable root\n\
   driver (cli/src/main.rs main + dispatch_cli semantics).\n\
   Integrator effect bodies replace default_effects\n\
   field-by-field; arm registry is validated before\n\
   dispatch (round-17 contract). *)\n\
   let () =\n\
  \  let registry = Codex_cli_parse.Handoff_goldens_scan.expected_registry in\n\
  \  (match Codex_cli_parse.Handoff_goldens_scan.validate_registry registry with\n\
  \   | [] -> ()\n\
  \   | gaps ->\n\
  \       prerr_string\n\
  \         (Codex_cli_parse.Handoff_goldens_scan.render_gap_report registry);\n\
  \       ignore gaps;\n\
  \       exit 1);\n\
  \  Codex_cli_parse.Executable_backend.bin_main_replacement ~os:\"linux\"\n\
  \    ~version_line:Codex_version.version_line ()\n"

(* ================================================================ *)
(* 2. Per-arm effect signatures                                     *)
(* ================================================================ *)

type arm_effect_signature = {
  aes_arm : string;
  aes_class : string;
  aes_owner : string;
  aes_effect_field : string;
}

let effect_field_of_class = function
  | Integrator_handoff.Cli_owned -> "cli-owned body (no integrator effect)"
  | Integrator_handoff.Integrator_async -> "root_effects.re_execute (awaited)"
  | Integrator_handoff.Integrator_sync -> "root_effects.re_execute"
  | Integrator_handoff.Deferred_tui_arm ->
      "root_effects.re_launch_tui + re_await_tui"
  | Integrator_handoff.Process_exit_arm ->
      "root_effects.re_execute; body may process::exit"

let arm_effect_signatures =
  List.map
    (fun e ->
      {
        aes_arm = D.subcommand_name e.Integrator_handoff.re_subcommand;
        aes_class = Integrator_handoff.arm_class_name e.Integrator_handoff.re_class;
        aes_owner = e.Integrator_handoff.re_owner;
        aes_effect_field = effect_field_of_class e.Integrator_handoff.re_class;
      })
    Integrator_handoff.expected_registry

let signature_of_arm name =
  List.find_opt (fun s -> s.aes_arm = name) arm_effect_signatures

(* ================================================================ *)
(* 3. Canonical root argv shapes for the smoke set                  *)
(* ================================================================ *)

type root_argv_example = {
  rae_argv : string list; (* argv[0] first *)
  rae_invocation : string;
  rae_stream : string;
  rae_exit : string;
}

let root_argv_examples =
  [
    {
      rae_argv = [ "codex"; "--help" ];
      rae_invocation = "help short-circuit";
      rae_stream = "stdout";
      rae_exit = "0";
    };
    {
      rae_argv = [ "codex"; "--version" ];
      rae_invocation = "version short-circuit";
      rae_stream = "stdout";
      rae_exit = "0";
    };
    {
      rae_argv = [ "codex"; "help"; "exec" ];
      rae_invocation = "synthetic help subcommand";
      rae_stream = "stdout";
      rae_exit = "0";
    };
    {
      rae_argv = [ "codex" ];
      rae_invocation = "interactive TUI (deferred)";
      rae_stream = "tty";
      rae_exit = "handle_app_exit mapping";
    };
    {
      rae_argv = [ "codex"; "exec"; "--help" ];
      rae_invocation = "dispatch arm help";
      rae_stream = "stdout";
      rae_exit = "0";
    };
    {
      rae_argv = [ "codex"; "no-such-subcommand" ];
      rae_invocation = "clap error";
      rae_stream = "stderr";
      rae_exit = "2";
    };
    {
      rae_argv = [ "codex"; "--codex-run-as-apply-patch" ];
      rae_invocation = "helper argv1 marker";
      rae_stream = "stdout/stderr per helper";
      rae_exit = "0/1/2 apply-patch table";
    };
    {
      rae_argv = [ "codex-linux-sandbox"; "--help" ];
      rae_invocation = "helper argv0 name";
      rae_stream = "stdout";
      rae_exit = "helper code";
    };
    {
      rae_argv = [ "codex"; "completion"; "bash" ];
      rae_invocation = "cli-owned dispatch arm";
      rae_stream = "stdout";
      rae_exit = "0";
    };
    {
      rae_argv = [ "codex"; "app" ];
      rae_invocation = "cfg-absent arm on linux";
      rae_stream = "stderr";
      rae_exit = "2 unknown subcommand";
    };
  ]

(* ================================================================ *)
(* 4. Integrator verification checklist (registered, not run)       *)
(* ================================================================ *)

let integrator_verification_steps =
  [
    "registry gap report empty before first dispatch \
     (Handoff_goldens_scan.validate_registry = [])";
    "root --help / --version byte-compare vs oracle \
     (scan: root-help, version)";
    "every subcommand --help byte-compare (scan: \
     help-<arm>, round-18)";
    "unknown subcommand and unknown flag exit 2 on stderr \
     (scan: unknown-subcommand, unknown-flag)";
    "completion for 5 shells on stdout, exit 0 \
     (scan: completion-5-shells)";
    "not-wired integrator arms fail naming their owning \
     track, exit 1, stderr only";
    "helper argv0/argv1 dispatch before clap parse \
     (scan: arg0-helper-dispatch)";
    "doctor fail exits 1 after the report, warning exits 0 \
     (scan: doctor-fail-silent-exit)";
    "child spawns scrub the round-17 env list and inject \
     only the contracted names";
    "integration-test inventory replayed per file \
     (round-18 live module; scan: integration-*)";
  ]

let bin_main_plan_bin_main_source ~os ~version_line =
  Integrator_handoff.bin_main_plan_handoff ~os ~version_line
  @ [
      "bin/main entry text is Snapshot_tests_handoff.bin_main_source verbatim; \
       integrator bodies replace default_effects fields only";
      "per-arm effect field per Snapshot_tests_handoff.arm_effect_signatures \
       (29 arms, round-17 registry classes/owners)";
      "root smoke set is Snapshot_tests_handoff.root_argv_examples; \
       verification order is integrator_verification_steps";
      "snapshot goldens: 27 insta .snap files verbatim in \
       Snapshot_tests_handoff goldens; assert sites in Snapshot_tests_handoff precision";
      "integration tests: 43 files / 288 tests registered in \
       Snapshot_tests_handoff live; replay is differential-round work";
    ]

let bin_main_handoff_check () =
  [
    ( "29 arm signatures",
      List.length arm_effect_signatures = 29 );
    ( "completion cli-owned signature",
      match signature_of_arm "completion" with
      | Some s -> s.aes_class = "cli-owned"
      | None -> false );
    ( "app-server process-exit signature",
      match signature_of_arm "app-server" with
      | Some s -> s.aes_class = "process-exit"
      | None -> false );
    ( "bin_main_source names the driver",
      let needle = "bin_main_replacement" in
      let n = String.length needle in
      let rec go i =
        i + n <= String.length bin_main_source
        && (String.sub bin_main_source i n = needle || go (i + 1))
      in
      go 0 );
    ("10 argv examples", List.length root_argv_examples = 10);
    ( "10 verification steps",
      List.length integrator_verification_steps = 10 );
    ( "plan v5 extends v4 by 5",
      List.length (bin_main_plan_bin_main_source ~os:"linux" ~version_line:"v")
      = List.length (Integrator_handoff.bin_main_plan_handoff ~os:"linux" ~version_line:"v")
        + 5 );
  ]
