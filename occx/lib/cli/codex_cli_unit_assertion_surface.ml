(* Cli upstream unit-test assertion surface: shared row
   type (2026-12-24, completeness round; upstream
   52baeae).

   Round 19 (codex_cli_src_unit_tests) registered the
   447 #[test] / #[tokio::test] names in cli/src,
   exec/src and arg0/src; fix round 16 pinned 34 of
   them executably in codex_cli_selftest.  This round
   transcribes the assertion semantics of all 447 --
   input literals, subject calls, every assert-macro
   arm (eq/ne/holds/matches/snapshot, 977 in total),
   outcome idioms (expect_err/is_err/unwrap-ok/...),
   effect class and cfg/ignore gates -- as data rows
   split by area:
   - codex_cli_unit_assertions_main (cli/src/main.rs)
   - codex_cli_unit_assertions_doctor (doctor tree)
   - codex_cli_unit_assertions_exec (exec/src)
   - codex_cli_unit_assertions_subcommands (remaining
     cli/src + arg0/src)
   codex_cli_unit_assertion_registry aggregates them
   and checks the set against the round-19 inventory
   exactly (no name dropped, duplicated or invented).
   Correctness replay stays with the differential
   loop; this is the completeness transcription.
   Adjacent-crate bodies (websocket-auth, tcp-tunnel,
   utils/cli, execpolicy, exec-server-cli) and the
   cli/tests + exec/tests integration bodies were
   transcribed in earlier rounds and are not repeated.

   Reuse: ococ has no codex unit-test surface; nothing
   carried verbatim per lion criterion, no link to
   ocaml_opencode_lib.  Credential note: upstream
   fixtures are synthetic; secret-shaped literals are
   redacted to <fixture-secret> in the rows.
   New-write share: 100% (assertion data is upstream
   semantics copied 1:1). *)

type assertion_case = {
  ua_file : string;
  ua_name : string;
  ua_kind : string; (* sync | async | paused *)
  ua_gates : string; (* cfg/ignore/should_panic attrs, "-" if none *)
  ua_effects : string; (* pure/fs/env/process/network-mock/... *)
  ua_subjects : string; (* principal calls under test *)
  ua_assertions : int; (* assert-macro count in body *)
  ua_semantics : string;
      (* assert arms in body order, then outcome idioms,
         then input/fixture literals *)
}

let ua file name kind gates effects subjects assertions semantics =
  {
    ua_file = file;
    ua_name = name;
    ua_kind = kind;
    ua_gates = gates;
    ua_effects = effects;
    ua_subjects = subjects;
    ua_assertions = assertions;
    ua_semantics = semantics;
  }
