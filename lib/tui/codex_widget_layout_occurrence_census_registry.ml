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
   src/config_panel/config_panel_tests.rs:49); round
   seventy-eight embodied 1,401..2,100 in
   codex_widget_layout_occurrence_config_panel_to_
   markdown_render_surface
   (src/config_panel/config_panel_tests.rs:257 ..
   src/markdown_render_tests.rs:765); round
   seventy-nine embodied 2,101..2,800 in
   codex_widget_layout_occurrence_markdown_render_to_
   transcript_view_surface
   (src/markdown_render_tests.rs:773 ..
   src/transcript_view/text_tests.rs:153); round
   eighty embodied 2,801..2,998 in
   codex_widget_layout_occurrence_transcript_view_to_
   vt100_surface
   (src/transcript_view/text_tests.rs:179 ..
   tests/suite/vt100_live_commit.rs:10).
   Embodied 2,998, residual 0 of 2,998; sequence
   closed.
   No cross-track sums; this ledger counts widget/
   layout branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_widget_layout_occurrence_analytics_to_feedback_view_surface

module T =
  Codex_widget_layout_occurrence_feedback_view_to_config_panel_surface

module U =
  Codex_widget_layout_occurrence_config_panel_to_markdown_render_surface

module V =
  Codex_widget_layout_occurrence_markdown_render_to_transcript_view_surface

module W =
  Codex_widget_layout_occurrence_transcript_view_to_vt100_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Line::from", 1209, 1209, 0);
    ("Rect::new", 1054, 1054, 0);
    ("Paragraph::new", 216, 216, 0);
    ("Line::default", 173, 173, 0);
    ("Line::from_iter", 97, 97, 0);
    ("Constraint::Length", 51, 51, 0);
    ("Layout::text", 27, 27, 0);
    ("Layout::vertical", 25, 25, 0);
    ("Rect::default", 24, 24, 0);
    ("Constraint::Fill", 14, 14, 0);
    ("Block::default", 11, 11, 0);
    ("Constraint::Min", 11, 11, 0);
    ("Rect::from", 10, 10, 0);
    ("Alignment::Left", 8, 8, 0);
    ("Line::to_string", 7, 7, 0);
    ("Alignment::None", 6, 6, 0);
    ("Alignment::Right", 6, 6, 0);
    ("Line::Context", 6, 6, 0);
    ("Alignment::Center", 5, 5, 0);
    ("Line::Delete", 5, 5, 0);
    ("Line::Insert", 5, 5, 0);
    ("Line::width", 4, 4, 0);
    ("Rect::positions", 4, 4, 0);
    ("Constraint::Max", 3, 3, 0);
    ("Layout::horizontal", 3, 3, 0);
    ("Paragraph::line_count", 3, 3, 0);
    ("Paragraph::wrap", 2, 2, 0);
    ("Rect::ZERO", 2, 2, 0);
    ("Block::bordered", 1, 1, 0);
    ("Layout::new", 1, 1, 0);
    ("Layout::width", 1, 1, 0);
    ("Line::italic", 1, 1, 0);
    ("Line::raw", 1, 1, 0);
    ("Line::red", 1, 1, 0);
    ("Line::styled", 1, 1, 0);
  ]

let census_pins_hold =
  List.length head_ledger = 35
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 2998
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 2998
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
      = 0
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && List.length T.embodied_entries = 700
  && List.length U.embodied_entries = 700
  && List.length V.embodied_entries = 700
  && List.length W.embodied_entries = 198
  && S.widget_layout_analytics_feedback_view_pin
  && T.widget_layout_feedback_view_config_panel_pin
  && U.widget_layout_config_panel_markdown_render_pin
  && V.widget_layout_markdown_render_transcript_view_pin
  && W.widget_layout_transcript_view_vt100_pin
