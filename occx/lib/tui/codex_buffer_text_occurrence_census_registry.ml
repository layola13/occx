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
   src/markdown_render.rs:1817).
   Embodied 700, residual 704 of 1,404; next
   occurrence src/markdown_render_tests.rs:146
   Text::default.
   No cross-track sums; this ledger counts buffer/
   text branch occurrences only and says nothing
   about correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

module S =
  Codex_buffer_text_occurrence_analytics_mouse_to_markdown_render_surface

(* (kind::head, upstream total, embodied, residual),
   ordered by total descending, then name. *)
let head_ledger =
  [
    ("Buffer::empty", 679, 366, 313);
    ("Size::new", 424, 232, 192);
    ("Text::from", 85, 59, 26);
    ("Position::Reading", 56, 0, 56);
    ("Text::from_iter", 30, 0, 30);
    ("Position::Latest", 25, 0, 25);
    ("Position::new", 23, 14, 9);
    ("Direction::Older", 20, 0, 20);
    ("Direction::Newer", 14, 0, 14);
    ("Margin::new", 7, 7, 0);
    ("Buffer::with_lines", 6, 2, 4);
    ("Size::default", 6, 1, 5);
    ("Direction::Up", 4, 4, 0);
    ("Frame::Card", 4, 0, 4);
    ("Direction::Down", 3, 3, 0);
    ("Borders::BOTTOM", 2, 2, 0);
    ("Frame::Opening", 2, 0, 2);
    ("Frame::Text", 2, 2, 0);
    ("Position::BeforeHost", 2, 2, 0);
    ("Borders::ALL", 1, 0, 1);
    ("Borders::TOP", 1, 1, 0);
    ("Buffer::filled", 1, 1, 0);
    ("Direction::Mixed", 1, 1, 0);
    ("Direction::Rtl", 1, 1, 0);
    ("Position::AfterPath", 1, 1, 0);
    ("Position::BeforePath", 1, 1, 0);
    ("Position::ORIGIN", 1, 0, 1);
    ("Position::default", 1, 0, 1);
    ("Text::default", 1, 0, 1);
  ]

let census_pins_hold =
  List.length head_ledger = 29
  && List.fold_left (fun acc (_, t, _, _) -> acc + t) 0
       head_ledger
     = 1404
  && List.fold_left (fun acc (_, _, e, _) -> acc + e) 0
       head_ledger
     = 700
  && List.fold_left (fun acc (_, _, _, r) -> acc + r) 0
       head_ledger
      = 704
  && List.for_all
       (fun (_, t, e, r) -> e + r = t)
       head_ledger
  && List.length S.embodied_entries = 700
  && S.buffer_text_analytics_mouse_markdown_render_pin
