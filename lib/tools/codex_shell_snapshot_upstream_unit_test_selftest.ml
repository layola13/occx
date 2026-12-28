(* Entry point: harness + capture cases (1-14) + brokered
   cases (15-28) of shell_snapshot_tests.rs. *)
let () =
  ignore Codex_shell_snapshot_unit_test_cases_capture.total;
  ignore Codex_shell_snapshot_unit_test_cases_brokered.total;
  Codex_shell_snapshot_unit_test_harness.finish ()
