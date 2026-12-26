(* Widget-layout occurrence census registry (opened
   round seventy-six, new caliber with its own
   sequence; not residual of the closed inline-test,
   attribute, key-code, AppEvent or render-style
   occurrence sequences, and not spliced onto their
   curves).  Definition: every textual occurrence
   matching regex (?<![A-Za-z0-9_])(Line|Paragraph|
   Layout|Constraint|Rect|Block|Alignment)::([A-Za-z_]+)
   in .rs files under upstream codex-rs/tui (src +
   tests) at 52baeae, ordered by path components, then
   line, then column.  Denominator 2,998 occurrences
   in 443 files across 35 kind::head pairs.
   Exclusions: Style/Span/Modifier/Color heads (closed
   render-style sequence), method-chain widget
   styling/layout without a named head, and widget
   values built without a named head; comment/string
   matches and same-named local types count (textual
   caliber).
   Round seventy-six embodied occurrences 1..700 in
   codex_widget_layout_occurrence_analytics_to_
   feedback_view_surface
   (src/analytics/activity_chart.rs:96 ..
   src/bottom_pane/feedback_view.rs:254); round
   seventy-seven embodied 701..1,400 in
   codex_widget_layout_occurrence_feedback_view_to_
   config_panel_surface
   (src/bottom_pane/feedback_view.rs:255 ..
   src/config_panel/config_panel_tests.rs:49).
   Embodied 1,400, residual 1,598 of 2,998; next
   occurrence src/config_panel/config_panel_tests.rs:257
   Rect::new.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_widget_layout_occurrence_analytics_to_feedback_view_surface

module T =
  Codex_widget_layout_occurrence_feedback_view_to_config_panel_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Line::from", 1209, 530, 679);
    ("Rect::new", 1054, 564, 490);
    ("Paragraph::new", 216, 102, 114);
    ("Line::default", 173, 84, 89);
    ("Line::from_iter", 97, 2, 95);
    ("Constraint::Length", 51, 34, 17);
    ("Layout::text", 27, 0, 27);
    ("Layout::vertical", 25, 21, 4);
    ("Rect::default", 24, 17, 7);
    ("Constraint::Fill", 14, 13, 1);
    ("Block::default", 11, 10, 1);
    ("Constraint::Min", 11, 8, 3);
    ("Rect::from", 10, 4, 6);
    ("Alignment::Left", 8, 0, 8);
    ("Line::to_string", 7, 1, 6);
    ("Alignment::None", 6, 0, 6);
    ("Alignment::Right", 6, 0, 6);
    ("Line::Context", 6, 0, 6);
    ("Alignment::Center", 5, 0, 5);
    ("Line::Delete", 5, 0, 5);
    ("Line::Insert", 5, 0, 5);
    ("Line::width", 4, 3, 1);
    ("Rect::positions", 4, 0, 4);
    ("Constraint::Max", 3, 3, 0);
    ("Layout::horizontal", 3, 3, 0);
    ("Paragraph::line_count", 3, 0, 3);
    ("Paragraph::wrap", 2, 0, 2);
    ("Rect::ZERO", 2, 0, 2);
    ("Block::bordered", 1, 0, 1);
    ("Layout::new", 1, 1, 0);
    ("Layout::width", 1, 0, 1);
    ("Line::italic", 1, 0, 1);
    ("Line::raw", 1, 0, 1);
    ("Line::red", 1, 0, 1);
    ("Line::styled", 1, 0, 1);
  ]

let census_pins_hold =
  List.length head_ledger = 35
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 2998
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 1400
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
     = 1598
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && List.length T.embodied_entries = 700
  && S.widget_layout_analytics_feedback_view_pin
  && T.widget_layout_feedback_view_config_panel_pin
