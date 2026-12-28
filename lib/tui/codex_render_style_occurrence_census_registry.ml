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
   src/history_cell/spoken_artifacts.rs:103); round
   seventy-five embodied the final occurrences
   701..1,348 in
   codex_render_style_occurrence_spoken_artifacts_to_
   wrapping_surface
   (src/history_cell/spoken_artifacts.rs:108 ..
   src/wrapping.rs:1674).
   Embodied 1,348, residual 0 of 1,348; every one of
   the 45 kind::head pairs exhausted; the render-style
   occurrence census sequence is closed.  Any later
   census opens as a new caliber with its own sequence,
   not as residual of this one.
   No cross-track sums; this ledger counts render/style
   branch occurrences only and says nothing about
   correctness, which the differential re-scan verifies.
   ococ overlap registered only; no replacement. *)

module S =
  Codex_render_style_occurrence_analytics_palette_to_spoken_artifacts_surface

module T =
  Codex_render_style_occurrence_spoken_artifacts_to_wrapping_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Style::default", 298, 298, 0);
    ("Color::Reset", 148, 148, 0);
    ("Span::from", 138, 138, 0);
    ("Span::styled", 107, 107, 0);
    ("Modifier::REVERSED", 78, 78, 0);
    ("Modifier::BOLD", 69, 69, 0);
    ("Modifier::DIM", 68, 68, 0);
    ("Color::Red", 54, 54, 0);
    ("Color::Rgb", 52, 52, 0);
    ("Modifier::UNDERLINED", 39, 39, 0);
    ("Color::Green", 32, 32, 0);
    ("Color::Cyan", 30, 30, 0);
    ("Color::Magenta", 29, 29, 0);
    ("Span::raw", 27, 27, 0);
    ("Style::new", 21, 21, 0);
    ("Color::Yellow", 19, 19, 0);
    ("Color::Indexed", 18, 18, 0);
    ("Color::Blue", 17, 17, 0);
    ("Modifier::ITALIC", 14, 14, 0);
    ("Color::DarkGray", 12, 12, 0);
    ("Modifier::empty", 11, 11, 0);
    ("Color::Default", 9, 9, 0);
    ("Color::Black", 8, 8, 0);
    ("Style::reset", 7, 7, 0);
    ("Color::default", 5, 5, 0);
    ("Color::Gray", 4, 4, 0);
    ("Color::LightBlue", 4, 4, 0);
    ("Color::White", 4, 4, 0);
    ("Color::LightRed", 3, 3, 0);
    ("Modifier::CROSSED_OUT", 3, 3, 0);
    ("Modifier::RAPID_BLINK", 3, 3, 0);
    ("Modifier::SLOW_BLINK", 3, 3, 0);
    ("Color::Primary", 2, 2, 0);
    ("Color::Accent", 1, 1, 0);
    ("Color::BLACK", 1, 1, 0);
    ("Color::Idx", 1, 1, 0);
    ("Color::LightCyan", 1, 1, 0);
    ("Color::LightGreen", 1, 1, 0);
    ("Color::LightMagenta", 1, 1, 0);
    ("Color::LightYellow", 1, 1, 0);
    ("Color::Surface", 1, 1, 0);
    ("Color::from_osc_rgb", 1, 1, 0);
    ("Modifier::from_name", 1, 1, 0);
    ("Span::default", 1, 1, 0);
    ("Span::width", 1, 1, 0);
  ]

let census_pins_hold =
  List.length head_ledger = 45
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 1348
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 1348
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
     = 0
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && List.length T.embodied_entries = 648
  && S.render_style_analytics_spoken_artifacts_pin
  && T.render_style_spoken_artifacts_wrapping_pin
