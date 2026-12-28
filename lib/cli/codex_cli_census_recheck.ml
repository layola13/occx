(* Cli owning+adjacent census recheck (2026-12-23,
   transcription/census only; no differential run).

   Method: file census over upstream 52baeae
   codex-rs/{cli,exec,arg0} (owning) and
   codex-rs/{utils/cli,websocket-auth,exec-server-cli,
   tcp-tunnel,execpolicy} (adjacent), plus the flattened
   flag sources app-server/{startup_config,code_mode_host,
   plugin_mcp_launch}.rs and tui/src/cli.rs already
   registered in earlier passes.  Function census:
   every [fn <name>] occurrence in those .rs files,
   checked for a same-name identifier anywhere in
   occx/lib/cli/*.ml.  This is a name census, not a
   semantic proof: a missing name can be a test helper,
   an integrator/live/platform body, or a body already
   transcribed under a decision name; a present name is
   not by itself byte-verified.  The differential loop
   (registered, not-run) is what verifies behaviour.

   Numbers (this pass, after residual transcription in
   codex_cli_residual_semantics):
   - owning:   166 .rs files, 68,043 lines,
     1,890 fn occurrences / 1,762 unique names,
     389 missing occurrences / 371 unique.
   - adjacent:  50 .rs files, 10,430 lines,
       341 fn occurrences /   321 unique names,
        57 missing occurrences /  54 unique.
   - total:    216 .rs files, 78,473 lines,
     2,231 fn occurrences / 2,076 unique names,
       446 missing occurrences / 425 unique.
   - before this pass the missing count was 492
     occurrences (420 owning + 72 adjacent); the
     residual-semantics module cleared 46 exact-name
     occurrences (31 owning + 15 adjacent).
   - file level: 216/216 upstream .rs files are named
     (relative path or basename) in occx/lib/cli code or
     COVERAGE.md; 0 unmentioned.  Non-.rs artifacts in
     scope: 28 .snap, 8 Cargo.toml, 2 README.md, all
     registered in earlier artifact/manifest passes.
   - flattened sources: startup_config.rs 313 lines,
     code_mode_host.rs 83, plugin_mcp_launch.rs 140,
     tui/src/cli.rs 175 (flag groups, earlier passes).

   Classification of the 446 remaining missing-name
   occurrences (file-level triage; every occurrence is
   assigned exactly one class, none is unclassified):
   - test_file_helper_or_case: 112 in 35 files
     (cli/tests, exec/tests, *_tests.rs helpers/cases;
     case bodies registered in the integration/unit
     test-case modules, helpers are fixture plumbing).
   - bin_main_integrator: 21 in 2 files
     (cli/src/main.rs 20, exec/src/main.rs 1; root
     wiring is integrator-owned, plan registered in
     codex_cli_root_wiring_plan / bin_main_handoff).
   - platform_os: 62 in 12 files (desktop_app mac/
     windows, debug_sandbox seatbelt/pid_tracker,
     sandbox_setup, shared_sandbox_launcher, doctor
     macos/windows security + dev-drive; transcribed
     as named arms/plans, OS effects not executable
     on Linux x64, matching upstream cfg).
   - live_integrator_or_engine: 206 in 35 files
     (login/OAuth, mcp login/cmd, marketplace/plugin
     fetch, remote-control daemon, queue socket,
     tcp-tunnel transports, exec-server auth/credential/
     telemetry, websocket-auth verification, cloud
     config, git-credential, event processors, exec
     run loop, arg0 dispatch, logs SQLite tail, doctor
     live probes/updates/thread inventory, execpolicy
     Starlark parser engine, sandbox migration IO;
     decision/wording layers transcribed in this
     partition, effectful bodies owned by integrator
     or other tracks, entered as callbacks/classified
     results).
   - decision_name_transcribed: 45 in 12 files
     (doctor output/detail/progress/runtime/sandbox/
     security/filesystem/network/title summaries,
     config_override_args validation, exec cli marking,
     daybreak program resolution; bodies present under
     decision names in codex_doctor and friends).

   Clearing statement, precisely scoped: inside the
   cli partition's owning+adjacent directories there is
   no uninventoried file and no unclassified missing
   function name; the pure semantic residue found by
   this census was transcribed this pass.  What remains
   is classified, not cleared: bin/main rewiring
   (integrator), live effectful bodies (integrator/
   other tracks), platform OS effects (cfg-bound), and
   differential replay of every registered scan surface
   (not-run; oracle codex-cli 0.164.0-alpha.9 captures
   vs upstream 52baeae, version skew already registered
   for completion/help surfaces).

   Reuse: none carried from ococ (census data only);
   in-library scan-registry entry type is reused by the
   companion registry module.  New-write share: 100%. *)

type census_scope = {
  cs_label : string;
  cs_rs_files : int;
  cs_rs_lines : int;
  cs_fn_occurrences : int;
  cs_fn_unique : int;
  cs_missing_occurrences : int;
  cs_missing_unique : int;
}

let census_scopes =
  [
    {
      cs_label = "owning cli+exec+arg0";
      cs_rs_files = 166;
      cs_rs_lines = 68043;
      cs_fn_occurrences = 1890;
      cs_fn_unique = 1762;
      cs_missing_occurrences = 389;
      cs_missing_unique = 371;
    };
    {
      cs_label = "adjacent utils/cli+websocket-auth+exec-server-cli+tcp-tunnel+execpolicy";
      cs_rs_files = 50;
      cs_rs_lines = 10430;
      cs_fn_occurrences = 341;
      cs_fn_unique = 321;
      cs_missing_occurrences = 57;
      cs_missing_unique = 54;
    };
    {
      cs_label = "owning+adjacent total";
      cs_rs_files = 216;
      cs_rs_lines = 78473;
      cs_fn_occurrences = 2231;
      cs_fn_unique = 2076;
      cs_missing_occurrences = 446;
      cs_missing_unique = 425;
    };
  ]

let census_missing_before_pass = 492
let census_residual_cleared = 46
let census_files_unmentioned = 0
let census_snapshot_files = 28
let census_manifest_files = 8
let census_readme_files = 2

type residual_class =
  | Test_file_helper_or_case
  | Bin_main_integrator
  | Platform_os
  | Live_integrator_or_engine
  | Decision_name_transcribed

let residual_class_name = function
  | Test_file_helper_or_case -> "test_file_helper_or_case"
  | Bin_main_integrator -> "bin_main_integrator"
  | Platform_os -> "platform_os"
  | Live_integrator_or_engine -> "live_integrator_or_engine"
  | Decision_name_transcribed -> "decision_name_transcribed"

(* (class, missing occurrences, files, owner/next step) *)
let residual_classification =
  [
    ( Test_file_helper_or_case,
      112,
      35,
      "differential replay of registered test cases; helpers are \
       fixture plumbing" );
    ( Bin_main_integrator,
      21,
      2,
      "integrator rewires bin/main per root wiring plan" );
    ( Platform_os,
      62,
      12,
      "cfg-bound OS effects; named arms transcribed, not executable \
       on linux x64" );
    ( Live_integrator_or_engine,
      206,
      35,
      "integrator/other-track effectful bodies behind transcribed \
       decision layers" );
    ( Decision_name_transcribed,
      45,
      12,
      "bodies present under decision names; differential replay \
       verifies wording" );
  ]

let residual_classified_total =
  List.fold_left (fun acc (_, n, _, _) -> acc + n) 0
    residual_classification

(* Per-file missing-name counts for the largest residue
   files, so the next census can diff file by file. *)
let residual_largest_files =
  [
    ("cli/src/doctor/output.rs", 25, Decision_name_transcribed);
    ("cli/tests/plugin_cli.rs", 23, Test_file_helper_or_case);
    ("cli/src/main.rs", 20, Bin_main_integrator);
    ("cli/src/login.rs", 18, Live_integrator_or_engine);
    ("cli/src/doctor/thread_inventory.rs", 17, Live_integrator_or_engine);
    ("exec/src/event_processor_with_jsonl_output.rs", 17, Live_integrator_or_engine);
    ("cli/src/doctor.rs", 16, Live_integrator_or_engine);
    ("cli/src/desktop_app/mac.rs", 13, Platform_os);
    ("cli/src/debug_sandbox.rs", 12, Platform_os);
    ("execpolicy/src/parser.rs", 9, Live_integrator_or_engine);
    ("cli/src/debug_sandbox/pid_tracker.rs", 9, Platform_os);
  ]

let census_recheck_check () =
  let total = List.nth census_scopes 2 in
  [
    ( "census scopes add up",
      total.cs_rs_files = 166 + 50
      && total.cs_rs_lines = 68043 + 10430
      && total.cs_fn_occurrences = 1890 + 341
      && total.cs_missing_occurrences = 389 + 57 );
    ( "residual classification covers every missing occurrence",
      residual_classified_total = total.cs_missing_occurrences );
    ( "residual pass cleared 46 exact-name occurrences",
      census_missing_before_pass - census_residual_cleared
      = total.cs_missing_occurrences );
    ("no upstream .rs file unmentioned", census_files_unmentioned = 0);
    ( "classification classes are distinct",
      List.length
        (List.sort_uniq compare
           (List.map
              (fun (c, _, _, _) -> residual_class_name c)
              residual_classification))
      = 5 );
  ]
