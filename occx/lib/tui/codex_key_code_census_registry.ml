(* Key-code occurrence census registry (opened round
   fifty-eight, extended round fifty-nine).  Definition:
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
   background_exit_tests.rs:822).  Embodied 1,400,
   residual 6,016, to be embodied in path order in later
   rounds (next occurrence:
   src/app/tests/background_task_defaults_tests.rs:1246
   KeyCode::Up).  No cross-track sums; this ledger counts
   key-event branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S = Codex_key_code_activation_to_dots_reader_surface

module S2 =
  Codex_key_code_dots_reader_to_background_exit_surface

(* (variant, upstream total, embodied, residual) *)
let variant_ledger =
  [ ("Char", 2893, 499, 2394); ("Enter", 1357, 226, 1131);
    ("Esc", 837, 221, 616); ("Down", 352, 61, 291);
    ("Tab", 323, 73, 250); ("Up", 323, 30, 293);
    ("F", 287, 54, 233); ("Left", 208, 49, 159);
    ("Right", 203, 43, 160); ("Backspace", 137, 18, 119);
    ("Home", 91, 28, 63); ("End", 90, 27, 63);
    ("PageDown", 86, 20, 66); ("BackTab", 66, 25, 41);
    ("PageUp", 62, 14, 48); ("Delete", 42, 4, 38);
    ("Insert", 23, 5, 18); ("Modifier", 19, 2, 17);
    ("Null", 12, 1, 11); ("CapsLock", 1, 0, 1);
    ("Menu", 1, 0, 1); ("PrintScreen", 1, 0, 1);
    ("ScrollLock", 1, 0, 1); ("Pause", 1, 0, 1) ]

let total_occurrences = 7416
let embodied_occurrences = 1400
let residual_occurrences = 6016
let upstream_files = 399
let embodied_files = 85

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
            = embodied)
       variant_ledger
  && List.length S.embodied_entries
     + List.length S2.embodied_entries
     = embodied_occurrences
  && List.length
       (List.sort_uniq String.compare
          (S.distinct_files @ S2.distinct_files))
     = embodied_files
