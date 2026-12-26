(* Buffer-text occurrence census registry (opened
   round eighty-one, new caliber with its own
   sequence; not residual of the closed inline-test,
   attribute, key-code, AppEvent, render-style or
   widget-layout occurrence sequences, and not
   spliced onto their curves).  Definition: every
   textual occurrence matching regex
   (?<![A-Za-z0-9_])(Text|Buffer|Frame|Borders|
   Direction|Margin|Position|Size)::([A-Za-z_]+)
   in .rs files under upstream codex-rs/tui
   (src + tests) at 52baeae, ordered by path
   components, then line, then column.
   Denominator 1,404 occurrences in 258 files across
   29 kind::head pairs.  Exclusions: Style/Span/
   Modifier/Color, Line/Paragraph/Layout/Constraint/
   Rect/Block/Alignment, KeyCode and AppEvent heads
   (closed sequences), method-chain construction
   without a named head, and values built without a
   named head; comment/string matches, qualified
   paths and same-named local types count (textual
   caliber).
   Round eighty-one embodied occurrences 1..700 in
   codex_buffer_text_occurrence_analytics_mouse_to_
   markdown_render_surface
   (src/analytics/mouse.rs:23 ..
   src/markdown_render.rs:1817); round eighty-two
   embodied occurrences 701..1,404 in
   codex_buffer_text_occurrence_markdown_render_to_
   ui_tree_surface
   (src/markdown_render_tests.rs:146 ..
   src/ui_tree_tests.rs:2422).
   Embodied 1,404, residual 0 of 1,404; sequence
   closed.
   No cross-track sums; this ledger counts buffer/
   text branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_buffer_text_occurrence_analytics_mouse_to_markdown_render_surface

module T =
  Codex_buffer_text_occurrence_markdown_render_to_ui_tree_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Buffer::empty", 679, 679, 0);
    ("Size::new", 424, 424, 0);
    ("Text::from", 85, 85, 0);
    ("Position::Reading", 56, 56, 0);
    ("Text::from_iter", 30, 30, 0);
    ("Position::Latest", 25, 25, 0);
    ("Position::new", 23, 23, 0);
    ("Direction::Older", 20, 20, 0);
    ("Direction::Newer", 14, 14, 0);
    ("Margin::new", 7, 7, 0);
    ("Buffer::with_lines", 6, 6, 0);
    ("Size::default", 6, 6, 0);
    ("Direction::Up", 4, 4, 0);
    ("Frame::Card", 4, 4, 0);
    ("Direction::Down", 3, 3, 0);
    ("Borders::BOTTOM", 2, 2, 0);
    ("Frame::Opening", 2, 2, 0);
    ("Frame::Text", 2, 2, 0);
    ("Position::BeforeHost", 2, 2, 0);
    ("Borders::ALL", 1, 1, 0);
    ("Borders::TOP", 1, 1, 0);
    ("Buffer::filled", 1, 1, 0);
    ("Direction::Mixed", 1, 1, 0);
    ("Direction::Rtl", 1, 1, 0);
    ("Position::AfterPath", 1, 1, 0);
    ("Position::BeforePath", 1, 1, 0);
    ("Position::ORIGIN", 1, 1, 0);
    ("Position::default", 1, 1, 0);
    ("Text::default", 1, 1, 0);
  ]

let census_pins_hold =
  List.length head_ledger = 29
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 1404
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 1404
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
      = 0
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && List.length T.embodied_entries = 704
  && S.buffer_text_analytics_mouse_markdown_render_pin
  && T.buffer_text_markdown_render_ui_tree_pin
