(* Provider goldens registry, root adoption trace, precision
   checks and the standing filename-naming scan for the
   message-history-store / git-root-discovery /
   sleep-inhibitor-backends / cargo-binary-resources
   transcription. Register only: no differential execution, no
   network/login/dialogue verification. Differing goldens are
   never auto-accepted. *)

module History = Codex_message_history_store
module Git = Codex_git_root_discovery
module Sleep = Codex_sleep_inhibitor_backends
module Cargo = Codex_cargo_binary_resources
module Naming = Codex_string_utilities_goldens_adoption
module Previous = Codex_stream_output_goldens_adoption

(* Crate goldens registry extension measured at 52baeae:
   (crate, .rs files, lines, .snap files, test files).
   Inline #[cfg(test)] modules ride inside their source
   files; only separate test files count in the last column. *)
let goldens_registry_message_history =
  [
    ("message-history", 4, 1442, 0, 2);
    ("utils/git-discovery", 2, 305, 0, 1);
    ("utils/sleep-inhibitor", 6, 608, 0, 0);
    ("utils/cargo-bin", 2, 320, 0, 0);
  ]

let goldens_totals_message_history =
  List.fold_left
    (fun (files, lines, snaps, tests) (_, f, l, s, t) ->
      (files + f, lines + l, snaps + s, tests + t))
    (0, 0, 0, 0) goldens_registry_message_history

let goldens_registry_message_history_valid =
  goldens_totals_message_history = (14, 2675, 0, 3)

(* bin/main root adoption trace, provider side (bin/main
   itself stays integrator-owned and untouched): the phases
   by which the root adopts these bodies, in order. *)
let root_adoption_message_history_phases =
  [
    "register message history provider modules in dune";
    "bind Codex_message_history_store at history append and lookup sites";
    "bind Codex_git_root_discovery at optional metadata probe sites";
    "bind Codex_sleep_inhibitor_backends at turn running state sites";
    "bind Codex_cargo_binary_resources at test binary location sites";
    "run filename naming scan over provider directory";
    "run differential scan registry entries for message history surfaces";
  ]

let root_adoption_message_history_forbidden =
  [
    "serial-number module names";
    "index-suffixed module names";
    "auto-accepted goldens";
    "network verification before hard instruction expiry";
  ]

let root_trace_message_history_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], _ :: _ -> Error "extra phase"
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_message_history_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_message_history_phases phases

(* Standing filename-naming scan (permanent registry item),
   extended registry: the previous directory listing plus
   this round's modules, judged by the executed
   filename_is_semantic scan. Violations must be empty
   before the round reports. *)
let provider_module_registry_message_history =
  Previous.provider_module_registry_stream_output
  @ [
      "codex_message_history_store";
      "codex_git_root_discovery";
      "codex_sleep_inhibitor_backends";
      "codex_cargo_binary_resources";
      "codex_message_history_goldens_adoption";
    ]

let provider_filename_scan_message_history_violations =
  List.filter
    (fun name -> not (Naming.filename_is_semantic name))
    provider_module_registry_message_history

let provider_filename_scan_message_history_clean =
  provider_filename_scan_message_history_violations = []

(* Differential scan registry additions for this round,
   registered in COVERAGE.md as entries 121-132 with verdict
   not-run: (entry, surface, upstream source, occx module,
   method). *)
let differential_scan_message_history =
  [
    ( 121,
      "History append lock and trim",
      "message-history/src/lib.rs",
      "codex_message_history_store",
      "state compare (temp home, file bytes+mode)" );
    ( 122,
      "History metadata identity and count",
      "message-history/src/lib.rs",
      "codex_message_history_store",
      "state compare (temp home)" );
    ( 123,
      "History single lookup offset",
      "message-history/src/lib.rs",
      "codex_message_history_store",
      "state compare (seeded jsonl)" );
    ( 124,
      "History batch forward suffix caps",
      "message-history/src/batch.rs",
      "codex_message_history_store",
      "state compare (seeded jsonl)" );
    ( 125,
      "History batch backward continuation",
      "message-history/src/batch.rs",
      "codex_message_history_store",
      "state compare (seeded jsonl, revision change)" );
    ( 126,
      "Git root ancestor discovery",
      "utils/git-discovery/src/lib.rs, git-utils/src/info.rs",
      "codex_git_root_discovery",
      "state compare (temp repo trees)" );
    ( 127,
      "Git root probe sharing and capacity",
      "utils/git-discovery/src/lib.rs",
      "codex_git_root_discovery",
      "state compare (scripted finders)" );
    ( 128,
      "Sleep inhibitor turn toggling",
      "utils/sleep-inhibitor/src/lib.rs",
      "codex_sleep_inhibitor_backends",
      "state compare (scripted backends)" );
    ( 129,
      "Linux sleep inhibitor backend fallback",
      "utils/sleep-inhibitor/src/linux_inhibitor.rs",
      "codex_sleep_inhibitor_backends",
      "state compare (fake backend programs)" );
    ( 130,
      "Cargo bin env resolution",
      "utils/cargo-bin/src/lib.rs",
      "codex_cargo_binary_resources",
      "state compare (scripted env)" );
    ( 131,
      "Runfile resource and repo root",
      "utils/cargo-bin/src/lib.rs",
      "codex_cargo_binary_resources",
      "state compare (scripted runfiles)" );
    ( 132,
      "Executable fixture write and copy",
      "utils/cargo-bin/src/executable.rs",
      "codex_cargo_binary_resources",
      "state compare (temp files, mode)" );
  ]

let differential_scan_message_history_verdict = "not-run"

(* Precision checks over the new bodies and the naming scan;
   registered, not executed this round. *)
let precision_message_history_checks =
  [
    ("message history checks", History.message_history_checks_pass);
    ("git root discovery checks", Git.git_root_discovery_checks_pass);
    ("sleep inhibitor checks", Sleep.sleep_inhibitor_checks_pass);
    ( "cargo binary resources checks",
      Cargo.cargo_binary_resources_checks_pass );
    ("goldens registry valid", goldens_registry_message_history_valid);
    ("filename scan clean", provider_filename_scan_message_history_clean);
    ( "adoption trace identity",
      root_trace_message_history_validate
        root_adoption_message_history_phases
      = Ok () );
    ( "serial name rejected",
      not (Naming.filename_is_semantic "codex_history_r99") );
    ( "index name rejected",
      not (Naming.filename_is_semantic "codex_history_2") );
    ( "semantic names accepted",
      Naming.filename_is_semantic "codex_message_history_store"
      && Naming.filename_is_semantic "codex_git_root_discovery"
      && Naming.filename_is_semantic "codex_sleep_inhibitor_backends"
      && Naming.filename_is_semantic "codex_cargo_binary_resources"
      && Naming.filename_is_semantic
           "codex_message_history_goldens_adoption" );
    ( "scan registry entries contiguous",
      List.map (fun (entry, _, _, _, _) -> entry)
        differential_scan_message_history
      = [ 121; 122; 123; 124; 125; 126; 127; 128; 129; 130; 131; 132 ]
      && differential_scan_message_history_verdict = "not-run" );
    ( "history batch caps constants",
      History.max_batch_rows = 128
      && History.max_batch_bytes = 64 * 1024
      && History.max_retries = 10
      && History.retry_sleep_ms = 100 );
    ( "git probe capacity constant",
      Git.max_concurrent_root_probes = 8 );
    ( "sleep blocker seconds constant",
      Sleep.blocker_sleep_seconds = "2147483647" );
    ( "cargo env key spellings",
      Cargo.cargo_bin_env_keys "a-b"
      = [ "CARGO_BIN_EXE_a-b"; "CARGO_BIN_EXE_a_b" ] );
  ]

let precision_message_history_count =
  List.length precision_message_history_checks

let precision_message_history_failures =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_message_history_checks

let message_history_stack () =
  ( goldens_totals_message_history,
    provider_filename_scan_message_history_clean,
    precision_message_history_count )
