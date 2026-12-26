(* Path occurrence census registry (opened and
   closed round eighty-six, new caliber with its own
   sequence; not residual of the closed inline-test,
   attribute, key-code, AppEvent, render-style,
   widget-layout, buffer-text or time occurrence
   sequences, and not spliced onto their curves).
   Definition: every textual occurrence matching
   regex (?<![A-Za-z0-9_])(Path|PathBuf)::([A-Za-z_]+)
   in .rs files under upstream codex-rs/tui (src +
   tests) at 52baeae, ordered by path components,
   then line, then column.  Denominator 662
   occurrences in 157 files across 11 kind::head
   pairs (PathBuf 398, Path 264).  Exclusions: all
   heads of the closed sequences, method-chain path
   manipulation without a named head, PathBuf values
   built by collect / From / Into without a named
   head, and other path types under their own names;
   comment/string matches, qualified paths and
   same-named local types count (textual caliber).
   Round eighty-six embodied occurrences 1..662 in
   codex_path_occurrence_additional_dirs_to_job_
   control_surface (src/additional_dirs.rs:63 ..
   tests/suite/job_control_tests.rs:85).
   Embodied 662, residual 0 of 662; sequence closed.
   No cross-track sums; this ledger counts path
   branch occurrences only and says nothing about
   correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_path_occurrence_additional_dirs_to_job_control_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("PathBuf::from", 373, 373, 0);
    ("Path::new", 237, 237, 0);
    ("PathBuf::new", 24, 24, 0);
    ("Path::to_path_buf", 16, 16, 0);
    ("Path::Recall", 3, 3, 0);
    ("Path::Complete", 2, 2, 0);
    ("Path::Send", 2, 2, 0);
    ("Path::to_owned", 2, 2, 0);
    ("Path::file_name", 1, 1, 0);
    ("Path::parent", 1, 1, 0);
    ("PathBuf::from_iter", 1, 1, 0);
  ]

let census_pins_hold =
  List.length head_ledger = 11
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 662
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 662
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
      = 0
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 662
  && S.path_additional_dirs_job_control_pin
