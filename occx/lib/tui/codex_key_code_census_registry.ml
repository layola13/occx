(* Key-code occurrence census registry (completeness
   deepening round fifty-eight).  Definition: every
   named-variant occurrence of crossterm KeyCode (regex
   (?<![A-Za-z0-9_])KeyCode::([A-Za-z]+); ModifierKeyCode::
   and glob imports KeyCode::* excluded) in .rs files
   under upstream codex-rs/tui (src + tests) at 52baeae,
   ordered by path, then line, then column.  Denominator
   7,416 occurrences in 399 files across 24 variants.
   Round fifty-eight embodies the first 700 in
   codex_key_code_activation_to_dots_reader_surface
   (activation_key_guard_tests.rs:8 .. app/dots/
   reader_tests.rs:2031); residual 6,716, to be embodied
   in path order in later rounds (next occurrence:
   src/app/dots/reader_tests.rs:2034 KeyCode::Char(ch)).
   No cross-track sums; this ledger counts key-event
   branch occurrences only and says nothing about
   correctness, which the differential re-scan verifies.
   ococ overlap registered only; no replacement. *)

module S = Codex_key_code_activation_to_dots_reader_surface

(* (variant, upstream total, embodied, residual) *)
let variant_ledger =
  [ ("Char", 2893, 268, 2625); ("Enter", 1357, 103, 1254);
    ("Esc", 837, 93, 744); ("Down", 352, 42, 310);
    ("Tab", 323, 42, 281); ("Up", 323, 12, 311);
    ("F", 287, 23, 264); ("Left", 208, 18, 190);
    ("Right", 203, 23, 180); ("Backspace", 137, 10, 127);
    ("Home", 91, 15, 76); ("End", 90, 12, 78);
    ("PageDown", 86, 12, 74); ("BackTab", 66, 20, 46);
    ("PageUp", 62, 5, 57); ("Delete", 42, 1, 41);
    ("Insert", 23, 0, 23); ("Modifier", 19, 1, 18);
    ("Null", 12, 0, 12); ("CapsLock", 1, 0, 1);
    ("Menu", 1, 0, 1); ("PrintScreen", 1, 0, 1);
    ("ScrollLock", 1, 0, 1); ("Pause", 1, 0, 1) ]

let total_occurrences = 7416
let embodied_occurrences = 700
let residual_occurrences = 6716
let upstream_files = 399
let embodied_files = 39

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
         && S.count_variant variant = embodied)
       variant_ledger
  && List.length S.embodied_entries = embodied_occurrences
  && List.length S.distinct_files = embodied_files
