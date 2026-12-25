(* Key-code occurrence census registry (opened round
   fifty-eight, extended rounds fifty-nine and sixty).  Definition:
   every named-variant occurrence of crossterm KeyCode
   (regex (?<![A-Za-z0-9_])KeyCode::([A-Za-z]+);
   ModifierKeyCode:: and glob imports KeyCode::* excluded)
   in .rs files under upstream codex-rs/tui (src + tests)
   at 52baeae, ordered by path components, then line, then
   column.  Denominator 7,416 occurrences in 399 files
   across 24 variants.  Round fifty-eight embodied the
   first 700 in
   codex_key_code_activation_to_dots_reader_surface
   (activation_key_guard_tests.rs:8 .. app/dots/
   reader_tests.rs:2031); round fifty-nine embodies the
   next 700 in
   codex_key_code_dots_reader_to_background_exit_surface
   (app/dots/reader_tests.rs:2034 .. app/tests/
   background_exit_tests.rs:822); round sixty embodies
   the next 700 in
   codex_key_code_background_task_app_tests_surface
   (app/tests/background_task_defaults_tests.rs:1246 ..
   app/tests.rs:4419).  Embodied 2,100, residual 5,316,
   to be embodied in path order in later rounds (next
   occurrence: src/app/tests.rs:4425 KeyCode::Char('-')).  No cross-track sums; this ledger counts
   key-event branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S = Codex_key_code_activation_to_dots_reader_surface

module S2 =
  Codex_key_code_dots_reader_to_background_exit_surface

module S3 = Codex_key_code_background_task_app_tests_surface

(* (variant, upstream total, embodied, residual) *)
let variant_ledger =
  [ ("Char", 2893, 742, 2151); ("Enter", 1357, 408, 949);
    ("Esc", 837, 338, 499); ("Down", 352, 76, 276);
    ("Tab", 323, 98, 225); ("Up", 323, 49, 274);
    ("F", 287, 79, 208); ("Left", 208, 66, 142);
    ("Right", 203, 57, 146); ("Backspace", 137, 28, 109);
    ("Home", 91, 38, 53); ("End", 90, 34, 56);
    ("PageDown", 86, 24, 62); ("BackTab", 66, 27, 39);
    ("PageUp", 62, 20, 42); ("Delete", 42, 6, 36);
    ("Insert", 23, 5, 18); ("Modifier", 19, 4, 15);
    ("Null", 12, 1, 11); ("CapsLock", 1, 0, 1);
    ("Menu", 1, 0, 1); ("PrintScreen", 1, 0, 1);
    ("ScrollLock", 1, 0, 1); ("Pause", 1, 0, 1) ]

let total_occurrences = 7416
let embodied_occurrences = 2100
let residual_occurrences = 5316
let upstream_files = 399
let embodied_files = 133

let census_pins_hold =
  List.length variant_ledger = 24
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       variant_ledger
     = total_occurrences
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       variant_ledger
     = embodied_occurrences
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       variant_ledger
     = residual_occurrences
  && embodied_occurrences + residual_occurrences
     = total_occurrences
  && List.for_all
       (fun (variant, total, embodied, residual) ->
         embodied + residual = total
         && S.count_variant variant
            + S2.count_variant variant
            + S3.count_variant variant
            = embodied)
       variant_ledger
  && List.length S.embodied_entries
     + List.length S2.embodied_entries
     + List.length S3.embodied_entries
     = embodied_occurrences
  && List.length
       (List.sort_uniq String.compare
          (S.distinct_files @ S2.distinct_files
           @ S3.distinct_files))
     = embodied_files
