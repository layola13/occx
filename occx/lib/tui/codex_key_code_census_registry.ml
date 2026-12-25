(* Key-code occurrence census registry (opened round
   fifty-eight, extended rounds fifty-nine to sixty-seven).
   Definition:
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
   app/tests.rs:4419); round sixty-one embodies the next
   700 in codex_key_code_app_tests_to_slash_input_surface
   (app/tests.rs:4425 ..
   bottom_pane/chat_composer/slash_input.rs:843); round
   sixty-two embodies the next 700 in
   codex_key_code_slash_input_to_mcp_elicitation_surface
   (bottom_pane/chat_composer/slash_input.rs:855 ..
   bottom_pane/mcp_server_elicitation.rs:2307); round
   sixty-three embodies the next 700 in
   codex_key_code_mcp_elicitation_to_app_server_tests_surface
   (bottom_pane/mcp_server_elicitation.rs:2311 ..
   chatwidget/tests/app_server.rs:1533), exhausting the
   Modifier, CapsLock, Menu, PrintScreen, ScrollLock and
   Pause heads; round sixty-four embodies the next 700 in
   codex_key_code_app_server_to_review_mode_tests_surface
   (chatwidget/tests/app_server.rs:1540 ..
   chatwidget/tests/review_mode.rs:304); round sixty-five
   embodies the next 700 in
   codex_key_code_review_mode_to_keymap_chords_surface
   (chatwidget/tests/review_mode.rs:505 ..
   keymap/chords_tests.rs:514), exhausting the Null head;
   round sixty-six embodies the next 700 in
   codex_key_code_keymap_chords_to_oss_selection_surface
   (keymap/chords_tests.rs:541 .. oss_selection.rs:86);
   round sixty-seven embodies the next 700 in
   codex_key_code_oss_selection_to_transcript_select_
   mode_surface (oss_selection.rs:87 ..
   transcript_view/select_mode_tests.rs:479), exhausting
   the Backspace, Delete and Insert heads.
   Embodied 7,000, residual 416, to be embodied in
   path order in later rounds (next occurrence:
   src/transcript_view/select_mode_tests.rs:482
   KeyCode::Char('y')).  No cross-track sums; this ledger counts
   key-event branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S = Codex_key_code_activation_to_dots_reader_surface

module S2 =
  Codex_key_code_dots_reader_to_background_exit_surface

module S3 = Codex_key_code_background_task_app_tests_surface

module S4 = Codex_key_code_app_tests_to_slash_input_surface

module S5 =
  Codex_key_code_slash_input_to_mcp_elicitation_surface

module S6 =
  Codex_key_code_mcp_elicitation_to_app_server_tests_surface

module S7 =
  Codex_key_code_app_server_to_review_mode_tests_surface

module S8 =
  Codex_key_code_review_mode_to_keymap_chords_surface

module S9 =
  Codex_key_code_keymap_chords_to_oss_selection_surface

module S10 =
  Codex_key_code_oss_selection_to_transcript_select_mode_surface

(* (variant, upstream total, embodied, residual) *)
let variant_ledger =
  [ ("Char", 2893, 2718, 175); ("Enter", 1357, 1299, 58);
    ("Esc", 837, 804, 33); ("Down", 352, 322, 30);
    ("Tab", 323, 304, 19); ("Up", 323, 301, 22);
    ("F", 287, 276, 11); ("Left", 208, 191, 17);
    ("Right", 203, 177, 26); ("Backspace", 137, 137, 0);
    ("Home", 91, 88, 3); ("End", 90, 86, 4);
    ("PageDown", 86, 82, 4); ("BackTab", 66, 55, 11);
    ("PageUp", 62, 59, 3); ("Delete", 42, 42, 0);
    ("Insert", 23, 23, 0); ("Modifier", 19, 19, 0);
    ("Null", 12, 12, 0); ("CapsLock", 1, 1, 0);
    ("Menu", 1, 1, 0); ("PrintScreen", 1, 1, 0);
    ("ScrollLock", 1, 1, 0); ("Pause", 1, 1, 0) ]

let total_occurrences = 7416
let embodied_occurrences = 7000
let residual_occurrences = 416
let upstream_files = 399
let embodied_files = 381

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
            + S4.count_variant variant
            + S5.count_variant variant
            + S6.count_variant variant
            + S7.count_variant variant
            + S8.count_variant variant
            + S9.count_variant variant
            + S10.count_variant variant
            = embodied)
       variant_ledger
  && List.length S.embodied_entries
     + List.length S2.embodied_entries
     + List.length S3.embodied_entries
     + List.length S4.embodied_entries
     + List.length S5.embodied_entries
     + List.length S6.embodied_entries
     + List.length S7.embodied_entries
     + List.length S8.embodied_entries
     + List.length S9.embodied_entries
     + List.length S10.embodied_entries
     = embodied_occurrences
  && List.length
       (List.sort_uniq String.compare
          (S.distinct_files @ S2.distinct_files
           @ S3.distinct_files @ S4.distinct_files
           @ S5.distinct_files @ S6.distinct_files
           @ S7.distinct_files @ S8.distinct_files
           @ S9.distinct_files @ S10.distinct_files))
     = embodied_files
