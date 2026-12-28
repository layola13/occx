(* Cli upstream unit-test assertion registry: aggregate
   + completeness check against the round-19 inventory
   (codex_cli_src_unit_tests, 447 cases / 49 files).
   2026-12-24 completeness round. *)

open Codex_cli_unit_assertion_surface

let all_assertion_cases =
  Codex_cli_unit_assertions_main.main_assertion_cases
  @ Codex_cli_unit_assertions_doctor.doctor_assertion_cases
  @ Codex_cli_unit_assertions_exec.exec_assertion_cases
  @ Codex_cli_unit_assertions_subcommands.subcommands_assertion_cases

let assertion_case_count = List.length all_assertion_cases

let assertion_macro_count =
  List.fold_left (fun acc c -> acc + c.ua_assertions) 0 all_assertion_cases

let assertion_file_count =
  List.length
    (List.sort_uniq String.compare
       (List.map (fun c -> c.ua_file) all_assertion_cases))

let key file name = file ^ "\x00" ^ name

let assertion_keys =
  List.sort String.compare
    (List.map (fun c -> key c.ua_file c.ua_name) all_assertion_cases)

let inventory_keys =
  List.sort String.compare
    (List.map
       (fun c ->
         key c.Codex_cli_src_unit_tests.utc_file
           c.Codex_cli_src_unit_tests.utc_name)
       Codex_cli_src_unit_tests.unit_test_cases)

let kind_count kind =
  List.length (List.filter (fun c -> c.ua_kind = kind) all_assertion_cases)

let cases_in_file path =
  List.filter (fun c -> c.ua_file = path) all_assertion_cases

let unit_assertion_goldens_check () =
  [
    ("447 assertion cases transcribed", assertion_case_count = 447);
    ("49 assertion files", assertion_file_count = 49);
    ( "assertion set equals round-19 inventory exactly",
      assertion_keys = inventory_keys );
    ("977 assert macros transcribed", assertion_macro_count = 977);
    ("359 sync assertion cases", kind_count "sync" = 359);
    ("87 async assertion cases", kind_count "async" = 87);
    ("1 paused assertion case", kind_count "paused" = 1);
    ( "every case carries semantics",
      List.for_all (fun c -> String.length c.ua_semantics > 0)
        all_assertion_cases );
    ( "per-file assertion counts match inventory",
      List.for_all
        (fun f ->
          List.length
            (cases_in_file f.Codex_cli_src_unit_tests.utf_path)
          = f.Codex_cli_src_unit_tests.utf_tests)
        Codex_cli_src_unit_tests.unit_test_files );
    ( "area counts sum to total",
      Codex_cli_unit_assertions_main.main_assertion_case_count
      + Codex_cli_unit_assertions_doctor.doctor_assertion_case_count
      + Codex_cli_unit_assertions_exec.exec_assertion_case_count
      + Codex_cli_unit_assertions_subcommands
        .subcommands_assertion_case_count
      = assertion_case_count );
  ]
