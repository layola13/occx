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
   src/bottom_pane/feedback_view.rs:254).
   Embodied 700, residual 2,298 of 2,998; next
   occurrence src/bottom_pane/feedback_view.rs:255
   Line::from.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_widget_layout_occurrence_analytics_to_feedback_view_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Line::from", 1209, 268, 941);
    ("Rect::new", 1054, 270, 784);
    ("Paragraph::new", 216, 39, 177);
    ("Line::default", 173, 56, 117);
    ("Line::from_iter", 97, 2, 95);
    ("Constraint::Length", 51, 16, 35);
    ("Layout::text", 27, 0, 27);
    ("Layout::vertical", 25, 7, 18);
    ("Rect::default", 24, 16, 8);
    ("Constraint::Fill", 14, 4, 10);
    ("Block::default", 11, 4, 7);
    ("Constraint::Min", 11, 6, 5);
    ("Rect::from", 10, 4, 6);
    ("Alignment::Left", 8, 0, 8);
    ("Line::to_string", 7, 1, 6);
    ("Alignment::None", 6, 0, 6);
    ("Alignment::Right", 6, 0, 6);
    ("Line::Context", 6, 0, 6);
    ("Alignment::Center", 5, 0, 5);
    ("Line::Delete", 5, 0, 5);
    ("Line::Insert", 5, 0, 5);
    ("Line::width", 4, 0, 4);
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
     = 700
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
     = 2298
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && S.widget_layout_analytics_feedback_view_pin
