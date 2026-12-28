(* Cli differential scan registry expansion: census
   recheck + residual semantics (2026-12-23,
   transcription/census only).

   The probe-bodies registry registered 340 surfaces.
   This expansion adds 16: census-recheck 4,
   residual-semantics 6, residual-classification 4,
   filename-norm 2 (standing).  Registration only --
   no comparison executed (verdict not-run; the
   differential loop runs them later).  Oracle:
   codex-cli 0.164.0-alpha.9 captures; upstream source
   baseline 52baeae.

   Reuse: in-library Codex_cli_scan_registry entry type,
   Codex_cli_scan_registry_probe_bodies cumulative list;
   ococ has no oracle registry, nothing carried verbatim
   per lion criterion; no link to ocaml_opencode_lib.
   New-write share: 100%. *)

module S = Codex_cli_scan_registry
module Scan_probe = Codex_cli_scan_registry_probe_bodies

let scan_entries_census =
  [
    (* census-recheck (4) *)
    S.entry "census-owning-files" "census-recheck"
      "codex-rs/{cli,exec,arg0} file census"
      "codex_cli_census_recheck" S.Golden_bytes
      "166 .rs files, 68043 lines, 0 unmentioned"
      "name census only, not semantic proof";
    S.entry "census-adjacent-files" "census-recheck"
      "codex-rs/{utils/cli,websocket-auth,exec-server-cli,tcp-tunnel,execpolicy} file census"
      "codex_cli_census_recheck" S.Golden_bytes
      "50 .rs files, 10430 lines, 0 unmentioned"
      "name census only, not semantic proof";
    S.entry "census-function-names" "census-recheck"
      "owning+adjacent fn-name census vs occx/lib/cli identifiers"
      "codex_cli_census_recheck" S.Golden_bytes
      "2231 occurrences, 446 missing-name occurrences classified"
      "present name is not byte-verified";
    S.entry "census-artifacts" "census-recheck"
      "owning+adjacent .snap/Cargo.toml/README census"
      "codex_cli_census_recheck" S.Golden_bytes
      "28 snap, 8 manifests, 2 readmes registered earlier"
      "none known";
    (* residual-semantics (6) *)
    S.entry "residual-logs-filter" "residual-semantics"
      "cli/src/bin/logs_client.rs levels_upper/build_filter/to_log_query/heuristic_formatting"
      "codex_cli_residual_semantics" S.Golden_bytes
      "level sets, empty-filter drop, query shape, patch line styles"
      "sqlite tail loop integrator wiring";
    S.entry "residual-doctor-title-color" "residual-semantics"
      "cli/src/doctor/title.rs + doctor.rs color_output_summary/average_bytes"
      "codex_cli_residual_semantics" S.Golden_bytes
      "title aliases/activity/project candidate, colour disabled reasons"
      "none known";
    S.entry "residual-state-db-migrate" "residual-semantics"
      "cli/src/state_db_recovery.rs + migrate_rollouts.rs format_elapsed/print_outcome"
      "codex_cli_residual_semantics" S.Exit_and_streams
      "stderr guidance lines, elapsed shape, tab outcome line"
      "integrator prints the lines";
    S.entry "residual-exec-warnings-filter" "residual-semantics"
      "exec/src/approval_warning.rs + mcp_log_filter.rs"
      "codex_cli_residual_semantics" S.Exit_and_streams
      "human-approval warning arms, redundant worker failure drop"
      "none known";
    S.entry "residual-conversation-launch" "residual-semantics"
      "exec/src/conversation_options.rs + launch_flags.rs apply decisions"
      "codex_cli_residual_semantics" S.Golden_bytes
      "memory preference, local-value guards, prompt/launch flag errors verbatim"
      "none known";
    S.entry "residual-adjacent-pure" "residual-semantics"
      "utils/cli sanitize_borrowed/localize_config_arg/server_startup, websocket-auth audience/hex/secret, execpolicy example parsing"
      "codex_cli_residual_semantics" S.Golden_bytes
      "sanitize, scope localisation, audience/hex/secret errors, example tokens"
      "starlark engine integrator/other-track";
    (* residual-classification (4) *)
    S.entry "classify-bin-main-integrator" "residual-classification"
      "cli/src/main.rs + exec/src/main.rs missing names"
      "codex_cli_census_recheck" S.Golden_bytes
      "21 occurrences, integrator rewires bin/main"
      "bin/main untouched in this partition";
    S.entry "classify-live-integrator" "residual-classification"
      "login/oauth/marketplace/plugin/daemon/tunnel/exec-server/doctor-probe bodies"
      "codex_cli_census_recheck" S.Exit_and_streams
      "206 occurrences behind transcribed decision layers"
      "live bodies integrator/other-track, not run";
    S.entry "classify-platform-os" "residual-classification"
      "desktop/seatbelt/windows/macos/pid-tracker/sandbox arms"
      "codex_cli_census_recheck" S.Exit_and_streams
      "62 occurrences as named cfg arms"
      "not executable on linux x64";
    S.entry "classify-test-and-decision" "residual-classification"
      "test helpers/cases + decision-name doctor summaries"
      "codex_cli_census_recheck" S.Golden_bytes
      "112 test-file + 45 decision-name occurrences"
      "replay verifies wording";
    (* filename-norm (2, standing) *)
    S.entry "filename-norm-census-modules" "filename-norm"
      "occx/lib/cli new filenames this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "residual_semantics/census_recheck/scan_registry_census all semantic"
      "standing item: re-check every round";
    S.entry "filename-norm-inventory-census" "filename-norm"
      "occx/lib/cli .ml inventory after this pass"
      "codex_cli_module_rename_registry" S.Golden_bytes
      "91 .ml files, zero serial/index residue"
      "standing item: re-check every round";
  ]

let scan_entry_count_census = List.length scan_entries_census

let scan_entries_all =
  Scan_probe.scan_entries_all @ scan_entries_census

let scan_entry_count_all = List.length scan_entries_all

let scan_categories_census =
  List.sort_uniq compare
    (List.map (fun e -> e.S.se_category) scan_entries_census)

let scan_count_in_category_census category =
  List.length
    (List.filter (fun e -> e.S.se_category = category)
       scan_entries_census)

let scan_names_unique_all_census () =
  let names = List.map (fun e -> e.S.se_name) scan_entries_all in
  List.length (List.sort_uniq compare names) = List.length names

let render_scan_table_census () =
  let header =
    "| surface | upstream | occx module | method | \
     exit/streams | known deviation |\n\
     |---|---|---|---|---|---|\n"
  in
  let rows =
    List.map
      (fun e ->
        Printf.sprintf "| %s | %s | %s | %s | %s | %s |\n" e.S.se_name
          e.S.se_upstream e.S.se_occx
          (S.scan_method_name e.S.se_method)
          e.S.se_exit e.S.se_deviation)
      scan_entries_census
  in
  header ^ String.concat "" rows

let scan_census_check () =
  [
    ("16 new scan entries", scan_entry_count_census = 16);
    ("356 scan entries total", scan_entry_count_all = 340 + 16);
    ("scan names unique overall", scan_names_unique_all_census ());
    ("4 new categories", List.length scan_categories_census = 4);
    ( "filename-norm standing item re-registered",
      scan_count_in_category_census "filename-norm" = 2 );
    ( "every new entry concrete",
      List.for_all
        (fun e -> e.S.se_upstream <> "" && e.S.se_exit <> "")
        scan_entries_census );
  ]
