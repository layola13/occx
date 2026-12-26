(* Render-style occurrence census registry (opened round
   seventy-four, new caliber with its own sequence; not
   residual of the closed inline-test, attribute,
   key-code or AppEvent occurrence sequences, and not
   spliced onto their curves).  Definition: every textual
   occurrence matching regex
   (?<![A-Za-z0-9_])(Style|Span|Modifier|Color)::([A-Za-z_]+)
   in .rs files under upstream codex-rs/tui (src + tests)
   at 52baeae, ordered by path components, then line,
   then column.  Denominator 1,348 occurrences in 218
   files across 45 kind::head pairs.  Exclusions:
   method-chain styling (.fg/.bg/.add_modifier/
   .remove_modifier), Line/Paragraph/Layout/Constraint/
   Rect/Block/Alignment construction, and style values
   built without a named head; comment/string matches and
   same-named local enums count (textual caliber).
   Round seventy-four embodied occurrences 1..700 in
   codex_render_style_occurrence_analytics_palette_to_
   spoken_artifacts_surface
   (src/analytics/activity_chart/palette.rs:79 ..
   src/history_cell/spoken_artifacts.rs:103).
   Embodied 700, residual 648 of 1,348; next occurrence
   src/history_cell/spoken_artifacts.rs:108 Span::styled.
   No cross-track sums; this ledger counts render/style
   branch occurrences only and says nothing about
   correctness, which the differential re-scan verifies.
   ococ overlap registered only; no replacement. *)

module S =
  Codex_render_style_occurrence_analytics_palette_to_spoken_artifacts_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Style::default", 298, 180, 118);
    ("Color::Reset", 148, 62, 86);
    ("Span::from", 138, 55, 83);
    ("Span::styled", 107, 36, 71);
    ("Modifier::REVERSED", 78, 41, 37);
    ("Modifier::BOLD", 69, 38, 31);
    ("Modifier::DIM", 68, 48, 20);
    ("Color::Red", 54, 33, 21);
    ("Color::Rgb", 52, 24, 28);
    ("Modifier::UNDERLINED", 39, 10, 29);
    ("Color::Green", 32, 20, 12);
    ("Color::Cyan", 30, 20, 10);
    ("Color::Magenta", 29, 26, 3);
    ("Span::raw", 27, 8, 19);
    ("Style::new", 21, 5, 16);
    ("Color::Yellow", 19, 10, 9);
    ("Color::Indexed", 18, 5, 13);
    ("Color::Blue", 17, 11, 6);
    ("Modifier::ITALIC", 14, 9, 5);
    ("Color::DarkGray", 12, 11, 1);
    ("Modifier::empty", 11, 4, 7);
    ("Color::Default", 9, 1, 8);
    ("Color::Black", 8, 8, 0);
    ("Style::reset", 7, 5, 2);
    ("Color::default", 5, 3, 2);
    ("Color::Gray", 4, 4, 0);
    ("Color::LightBlue", 4, 1, 3);
    ("Color::White", 4, 4, 0);
    ("Color::LightRed", 3, 3, 0);
    ("Modifier::CROSSED_OUT", 3, 3, 0);
    ("Modifier::RAPID_BLINK", 3, 3, 0);
    ("Modifier::SLOW_BLINK", 3, 3, 0);
    ("Color::Primary", 2, 0, 2);
    ("Color::Accent", 1, 0, 1);
    ("Color::BLACK", 1, 0, 1);
    ("Color::Idx", 1, 1, 0);
    ("Color::LightCyan", 1, 1, 0);
    ("Color::LightGreen", 1, 1, 0);
    ("Color::LightMagenta", 1, 1, 0);
    ("Color::LightYellow", 1, 1, 0);
    ("Color::Surface", 1, 0, 1);
    ("Color::from_osc_rgb", 1, 0, 1);
    ("Modifier::from_name", 1, 0, 1);
    ("Span::default", 1, 0, 1);
    ("Span::width", 1, 1, 0);
  ]

let census_pins_hold =
  List.length head_ledger = 45
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 1348
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 700
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
     = 648
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && S.render_style_analytics_spoken_artifacts_pin
