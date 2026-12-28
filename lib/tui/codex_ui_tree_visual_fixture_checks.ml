(* codex ui tree visual fixture checks: body transcription.
   Upstream: ui_tree generated 1, render allocate 1, constraints 3, output 5, prepare 1, text 2, visual_fixture 33
   at 52baeae (46 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/ui_tree/generated_tests.rs ---- *)

(* src/ui_tree/generated_tests.rs:86 *)
let generated_layouts_preserve_cells () =
  scenario
    [ Setup "let mut rng = StdRng::seed_from_u64(0x51_7e);";
      Act "for _ in 0..96 { let input = generate(&mut rng, /*depth*/ 3); for \
      width in [1, 2, 5, 9] { for height in [1, 3, 7] { let area = \
      Rect::new(0, 0, width, height); if let Some(reason) = \
      violation(&input, area) { let mut example = input.clone(); while \
      let Some(ne..." ]

(* ---- src/ui_tree/render/allocate_tests.rs ---- *)

(* src/ui_tree/render/allocate_tests.rs:8 *)
let rounds_cumulative_edges_and_freezes_minima () =
  scenario
    [ Setup "let fields = [ Item { basis: 0, minimum: 0, grow: 1, inset: 0, \
      proportional: true, }, Item { basis: 0, minimum: 0, grow: 1, \
      inset: 0, proportional: true, }, ];";
      Check "assert_eq!(allocate(&fields, /*room*/ 5, /*containing*/ 5), [3, \
      2]);";
      Setup "let framed = [ Item { basis: 0, minimum: 5, grow: 1, inset: 2, \
      proportional: true, }, Item { basis: 0, minimum: 0, grow: 3, \
      inset: 0, proportional: true, }, ];";
      Check "assert_eq!(allocate(&framed, /*room*/ 9, /*containing*/ 9), [5, \
      4]);";
      Setup "let shrink = [ Item { basis: 40, minimum: 2, grow: 0, inset: 0, \
      proportional: true, }, Item { basis: 10, minimum: 3, grow: 0, \
      inset: 0, proportional: true, }, ];";
      Check "assert_eq!(allocate(&shrink, /*room*/ 10, /*containing*/ 10), [7, \
      3]);" ]

(* ---- src/ui_tree/render/constraints_tests.rs ---- *)

(* src/ui_tree/render/constraints_tests.rs:11 *)
let visits_static =
  "static VISITS: std::cell::Cell<usize> = const { \
      std::cell::Cell::new(0) }"

(* src/ui_tree/render/constraints_tests.rs:14 *)
let record_visit () =
  scenario
    [ Act "VISITS.set(VISITS.get() + 1);" ]

(* src/ui_tree/render/constraints_tests.rs:27 *)
let probes_match_fresh () =
  scenario
    [ Setup "let Some(root) = self.root.as_deref() else { return true; };";
      Setup "let shared = LayoutPass::default();";
      Setup "let measure = |pass: &LayoutPass, limit| { let constraints = \
      Constraints { pass, cells: usize::from(bounds.width), visible: \
      usize::from(bounds.width), in_aligned_row: false, fill_background: \
      false, height: Height::Measure, }; layout_node(root, \
      constraints,...";
      Setup "let cap = usize::from(bounds.height);";
      Act "[cap, cap + 4, 1, cap, usize::MAX] .into_iter() .all(|limit| \
      measure(&shared, limit) == measure(&LayoutPass::default(), limit))" ]

(* ---- src/ui_tree/render/output_tests.rs ---- *)

(* src/ui_tree/render/output_tests.rs:14 *)
let retained_text_scales_with_visible_styled_spans () =
  scenario
    [ Setup "let line = \"x\".repeat(120);";
      Setup "let tree = \
      serde_json::to_string(&format!(\"{line}\\n{line}\\n{line}\\n{line}\")) \
      .unwrap() .parse::<UiTree>() .unwrap() .prepare();";
      Setup "let layout = tree.layout(Size::new(120, 4));";
      Check "assert_eq!(layout.lines.len(), 4);";
      Check "for line in layout.lines { assert_eq!(line.runs.len(), 1); \
      assert!(matches!(&line.runs[0].content, Content::Text(s) if s == \
      &\"x\".repeat(120))); }";
      Setup "let tree = r#\"{\"type\":\"text\",\"children\":[\"one two \
      \",{\"type\":\"bold\",\"children\":[\"three\"]}]}\"# \
      .parse::<UiTree>() .unwrap() .prepare();";
      Setup "let layout = tree.layout(Size::new(30, 1));";
      Check "assert_eq!(layout.lines[0].runs.len(), 2);";
      Check "assert!(matches!(&layout.lines[0].runs[0].content, \
      Content::Text(s) if s == \"one two \"));" ]

(* src/ui_tree/render/output_tests.rs:40 *)
let check_geometry () =
  scenario
    [ Check "assert!(self.size.width <= bounds.width && self.size.height <= \
      bounds.height);";
      Check "assert!(self.lines.len() <= usize::from(self.size.height));";
      Check "for (y, line) in self.lines.iter().enumerate() { let mut end = 0; \
      for run in &line.runs { assert!(run.x >= end, \"overlapping \
      retained runs at row {y}\"); end = \
      run.x.checked_add(run.cells).expect(\"run end overflow\"); \
      assert!(end <= self.size.width, \"run outs..." ]

(* src/ui_tree/render/output_tests.rs:61 *)
let repeated_short_paint_preserves_the_taller_measurement () =
  scenario
    [ Setup "let tree = \
      r#\"\"one\\ntwo\\nthree\"\"#.parse::<UiTree>().unwrap().prepare();";
      Setup "let bounds = Size::new(10, 3);";
      Setup "let area = Rect::new(0, 0, 10, 2);";
      Setup "let theme = Theme::default();";
      Setup "let frame = || { let size = tree.measure(bounds); let mut cells = \
      Buffer::empty(area); tree.render(area, &theme, &mut cells, \
      /*plain_style*/ None); (size, cells) };";
      Setup "let (first, cold) = counted_layout(frame);";
      Check "assert!(cold > 0);";
      Check "assert_eq!(first.0.height, 3);";
      Setup "let mut fresh = Buffer::empty(area);";
      Act "tree.layout(area.as_size()) .paint(area, &theme, &mut fresh, \
      /*plain_style*/ None);";
      Check "assert_eq!(first.1, fresh);";
      Setup "let (second, visits) = counted_layout(frame);";
      Check "assert_eq!(second, first);";
      Check "assert_eq!(visits, 0, \"identical frame repeated layout\");" ]

(* src/ui_tree/render/output_tests.rs:85 *)
let plain_repaint_clears_links_and_paints_fills_at_a_new_origin () =
  scenario
    [ Setup "let tree = \
      r#\"{\"type\":\"row\",\"props\":{\"gap\":2,\"background\":\"surface\"},\"children\":[ \
      {\"type\":\"link\",\"props\":{\"href\":\"https://example.com\"},\"children\":[\"A\"]}, \
      {\"type\":\"text\",\"children\":[\"B\"]} ]}\"# .parse::<UiTree>() \
      .unwrap() .prepare();";
      Setup "let theme = Theme::default();";
      Setup "let original = Rect::new(0, 0, 4, 1);";
      Setup "let mut linked = Buffer::empty(original);";
      Act "tree.render(original, &theme, &mut linked, /*plain_style*/ None);";
      Check "assert!(crate::custom_terminal::osc8_hyperlink_parts(linked[(0, \
      0)].symbol()).is_some());";
      Setup "let area = Rect::new(2, 1, 4, 1);";
      Setup "let mut actual = Buffer::empty(Rect::new(0, 0, 8, 3));";
      Act "for cell in &mut actual.content { \
      cell.set_symbol(\"#\").set_style(Style::default().bold()); }";
      Setup "let mut expected = actual.clone();";
      Setup "let plain = Style::reset().dim();";
      Act "expected.set_string(area.x, area.y, \"A B\", plain);";
      Setup "let (_, visits) = counted_layout(|| tree.render(area, &theme, &mut \
      actual, Some(plain)));";
      Check "assert_eq!(visits, 0);";
      Check "assert_eq!(actual, expected);";
      Setup "let mut restored = Buffer::empty(original);";
      Setup "let (_, visits) = counted_layout(|| { tree.render(original, \
      &theme, &mut restored, /*plain_style*/ None); });";
      Check "assert_eq!(visits, 0);";
      Check "assert_eq!(restored, linked);" ]

(* src/ui_tree/render/output_tests.rs:121 *)
let rejects_an_oversized_run_even_when_paint_hides_it () =
  scenario
    [ Setup "let tree = r#\"\"abcd\"\"#.parse::<UiTree>().unwrap().prepare();";
      Setup "let area = Rect::new(0, 0, 4, 1);";
      Setup "let theme = Theme::default();";
      Setup "let mut retained = tree.layout(area.as_size());";
      Setup "let mut before = Buffer::empty(area);";
      Setup "let mut after = Buffer::empty(area);";
      Act "retained.paint(area, &theme, &mut before, /*plain_style*/ None);";
      Act "retained.lines[0].runs[0].cells += 1;";
      Act "retained.paint(area, &theme, &mut after, /*plain_style*/ None);";
      Check "assert_eq!(before, after);";
      Act "retained.check_geometry(area.as_size());" ]

(* ---- src/ui_tree/render/prepare_tests.rs ---- *)

(* src/ui_tree/render/prepare_tests.rs:10 *)
let a_row_measures_whole_children_and_intervening_gaps () =
  scenario
    [ Setup "let node: UiNode = serde_json::from_value(json!({ \"type\": \
      \"row\", \"props\": { \"gap\": 2 }, \"children\": [ \
      {\"type\":\"text\",\"children\":[{\"type\":\"bold\",\"children\":[\"bu\"]},\"ild \
      ready\"]}, // codespell:ignore bu null, \"\", \"\\u{301}\\n\", \
      {\"type\":\"row\",\"props\":{\"gap\":1},\"...";
      Setup "let node = PreparedNode::from_node(node, \
      Paint::default()).unwrap();";
      Check "assert_eq!((node.widths.minimum, node.widths.preferred), (16, \
      22));" ]

(* ---- src/ui_tree/render/text_tests.rs ---- *)

(* src/ui_tree/render/text_tests.rs:7 *)
let styled_runs_have_the_same_breaks_as_contiguous_text () =
  scenario
    [ Setup "let long = \"中日\".repeat(200);";
      Setup "let runs = [\"bu\", \"ild (\", \" ready)\", \"— \", \"—\"] // \
      codespell:ignore bu .into_iter() .chain(std::iter::repeat_n(\"🇨\", \
      79)) .chain([long.as_str(), \" done\"]);";
      Setup "let text: String = runs.clone().collect();";
      Setup "let expected: Vec<_> = linebreaks(&text).map(|(i, _)| \
      i).collect();";
      Check "assert_eq!(super::break_offsets(runs), expected[..expected.len() - \
      1]);" ]

(* src/ui_tree/render/text_tests.rs:19 *)
let chunks_of_a_clean_leaf_share_its_original_buffer () =
  scenario
    [ Setup "let leaf = String::from(\"build ready\");";
      Setup "let start = leaf.as_ptr();";
      Setup "let mut inline = super::InlineText::default();";
      Act "inline.push_leaf(leaf, super::Paint::default());";
      Setup "let prepared = inline.finish();";
      Setup "let runs: Vec<_> = prepared.lines[0] .iter() .map(|chunk| \
      &*chunk.runs[0].text) .collect();";
      Check "assert_eq!(runs, [\"build\", \"ready\"]);";
      Check "assert_eq!( [runs[0].as_ptr(), runs[1].as_ptr()], [start, \
      start.wrapping_add(6)] );" ]

(* ---- src/ui_tree/visual_fixture_tests.rs ---- *)

(* src/ui_tree/visual_fixture_tests.rs:34 *)
let fixture_dir_const =
  "const FIXTURE_DIR: &str = \"tests/fixtures/ui_tree\""

(* src/ui_tree/visual_fixture_tests.rs:36 *)
let fixture_decl =
  "struct Fixture { input, variants }"

(* src/ui_tree/visual_fixture_tests.rs:77 *)
let cellStyle_decl =
  "struct CellStyle { at, text, fg, bg, modifiers, href }"

(* src/ui_tree/visual_fixture_tests.rs:97 *)
let fixtureUpdate_decl =
  "struct FixtureUpdate { path, source, variants }"

(* src/ui_tree/visual_fixture_tests.rs:103 *)
let parse_fixture () =
  scenario
    [ Setup "let mut lines = source.lines().enumerate();";
      Setup "let mut input = None;";
      Setup "let mut variants: BTreeMap<String, Variant> = BTreeMap::new();";
      Setup "let mut current = None;";
      Act "while let Some((heading_line, heading)) = lines.find(|(_, line)| \
      !line.trim().is_empty()) { let (opening, fence) = lines .find(|(_, \
      line)| !line.trim().is_empty()) .and_then(|(opening, line)| { let \
      fence = line .strip_suffix(\"json\") .or_else(|| line.strip_s...";
      Act "Ok(Fixture { input: input.ok_or(\"missing # Input\")?, variants, \
      })" ]

(* src/ui_tree/visual_fixture_tests.rs:214 *)
let fixture_names () =
  scenario
    [ Setup "let mut names: Vec<_> = if \
      codex_utils_cargo_bin::runfiles_available() && let Some(manifest) \
      = std::env::var_os(\"RUNFILES_MANIFEST_FILE\") { // Manifest-only \
      runs can lack a fixture directory. Bazel workers with // only a \
      runfiles tree use the same directory...";
      Act "names.sort_unstable();";
      Check "assert!(!names.is_empty(), \"no UI Tree fixtures found\");";
      Act "names" ]

(* src/ui_tree/visual_fixture_tests.rs:247 *)
let explicit_blank_padding_matches_omitted_padding () =
  scenario
    [ Setup "let source = format!( \"# Input\\n```\\n{{}}\\n```\\n\\n# \
      Render(4,4) @ {}\\n```\\n a \\n \\n b\\n \\n```\\n\", \
      \"0\".repeat(64) );";
      Setup "let fixture = parse_fixture(&source).unwrap();";
      Check "assert_eq!(fixture.variants[\"default\"].expected.rows, [\" a\", \
      \"\", \" b\"]);" ]

(* src/ui_tree/visual_fixture_tests.rs:258 *)
let rejects_unclosed_hyperlink () =
  scenario
    [ Setup "let mut buffer = Buffer::empty(Rect::new(0, 0, 1, 1));";
      Act "buffer[(0, 0)] .set_symbol(\"\\x1b]8;;https://example.com\\x07x\") \
      .set_diff_option(CellDiffOption::ForcedWidth(NonZeroU16::MIN));";
      Act "snapshot(&buffer);" ]

(* src/ui_tree/visual_fixture_tests.rs:268 *)
let rejects_linked_glyph_that_claims_the_next_blank_cell () =
  scenario
    [ Setup "let mut buffer = Buffer::empty(Rect::new(0, 0, 2, 1));";
      Act "buffer[(0, 0)] \
      .set_symbol(&osc8_hyperlink(\"https://example.com\", \"R\")) \
      .set_diff_option(CellDiffOption::ForcedWidth(NonZeroU16::new(2).unwrap()));";
      Act "snapshot(&buffer);" ]

(* src/ui_tree/visual_fixture_tests.rs:278 *)
let rejects_cell_that_spills_into_the_next_row () =
  scenario
    [ Setup "let mut buffer = Buffer::empty(Rect::new(0, 0, 1, 2));";
      Act "buffer[(0, 0)] .set_symbol(\"b\") \
      .set_diff_option(CellDiffOption::ForcedWidth(NonZeroU16::new(2).unwrap()));";
      Act "snapshot(&buffer);" ]

(* src/ui_tree/visual_fixture_tests.rs:286 *)
let regeneration_requested () =
  scenario
    [ Act "match value { None => false, Some(value) if value == \"0\" => \
      false, Some(value) if value == \"1\" => true, Some(_) => \
      panic!(\"UI_TREE_REGENERATE must be 0 or 1\"), }" ]

(* src/ui_tree/visual_fixture_tests.rs:296 *)
let regeneration_requires_explicit_opt_in () =
  scenario
    [ Check "assert!(!regeneration_requested(/*value*/ None));";
      Check "assert!(!regeneration_requested(Some(OsStr::new(\"0\"))));";
      Check "assert!(regeneration_requested(Some(OsStr::new(\"1\"))));" ]

(* src/ui_tree/visual_fixture_tests.rs:304 *)
let rejects_invalid_regeneration_setting () =
  scenario
    [ Act "regeneration_requested(Some(OsStr::new(\"false\")));" ]

(* src/ui_tree/visual_fixture_tests.rs:311 *)
let export_react_inputs () =
  scenario
    [ Setup "let path = std::env::var_os(\"UI_TREE_REACT_INPUTS\").expect(\"set \
      UI_TREE_REACT_INPUTS\");";
      Setup "let mut samples = BTreeMap::new();";
      Check "for name in fixture_names(FIXTURE_DIR) { let resource = \
      format!(\"{FIXTURE_DIR}/{name}\"); let file = \
      codex_utils_cargo_bin::find_resource!(resource).unwrap(); let \
      fixture = \
      parse_fixture(&std::fs::read_to_string(file).unwrap()).unwrap(); \
      let stem = name.stri...";
      Act "std::fs::write(path, \
      serde_json::to_vec(&samples).unwrap()).unwrap();" ]

(* src/ui_tree/visual_fixture_tests.rs:335 *)
let render_fixtures () =
  scenario
    [ Setup "let update = \
      regeneration_requested(std::env::var_os(\"UI_TREE_REGENERATE\").as_deref());";
      Setup "let temporary = update.then(|| { assert!( \
      !codex_utils_cargo_bin::runfiles_available(), \"regenerate \
      fixtures with `just test` from a Cargo checkout\" ); \
      tempfile::tempdir().unwrap() });";
      Setup "let output = temporary .as_ref() .map(|dir| \
      dir.path().join(\"captures\")) .or_else(|| \
      std::env::var_os(\"UI_TREE_REVIEW_OUTPUT\").map(PathBuf::from)) \
      .or_else(|| { std::env::var_os(\"TEST_UNDECLARED_OUTPUTS_DIR\") \
      .map(|dir| PathBuf::from(dir).join(\"ui-tree-revi...";
      Setup "let mode = if update { Mode::Update } else if output.is_some() && \
      std::env::var_os(\"UI_TREE_BASELINE_PREVIEWS\").is_some() { \
      Mode::Baseline } else { Mode::Compare };";
      Act "// Bazel hands these same captures to the read-only CI verifier. \
      let local = mode == Mode::Compare && \
      !codex_utils_cargo_bin::runfiles_available();";
      Setup "let scratch = (local && output.is_none()).then(|| \
      tempfile::tempdir().unwrap());";
      Setup "let output = output.or_else(|| scratch.as_ref().map(|dir| \
      dir.path().to_owned()));";
      Act "if let Some(dir) = &output { \
      std::fs::create_dir_all(dir).unwrap(); // An interrupted run must \
      never leave a previous inventory looking complete. let inventory = \
      dir.join(\"expected.json\"); if inventory.exists() { \
      std::fs::remove_file(inventory).unwrap(); } }";
      Setup "let mut discovered = Vec::new();";
      Setup "let mut failures = Vec::new();";
      Setup "let mut updates = Vec::new();";
      Setup "let directory = if mode == Mode::Baseline { \
      \"tests/fixtures/ui_tree_before\" } else { FIXTURE_DIR };";
      Check "for name in fixture_names(directory) { let resource = \
      format!(\"{directory}/{name}\"); let path = \
      codex_utils_cargo_bin::find_resource!(resource).unwrap(); let \
      source = std::fs::read_to_string(&path).unwrap(); let fixture = \
      parse_fixture(&source).unwrap_or_el...";
      Act "// Include failed variants so a partial report can name every \
      missing capture. if let Some(dir) = &output { std::fs::write( \
      dir.join(\"expected.json\"), \
      serde_json::to_vec(&discovered).unwrap(), ) .unwrap(); } \
      assert!(failures.is_empty(), \"failed UI Tree fixt...";
      Check "if local { let script = \
      codex_utils_cargo_bin::find_resource!(\"tools/ui_tree/fixture_layout.py\").unwrap(); \
      let result = Command::new(if cfg!(windows) { \"python\" } else { \
      \"python3\" }) .arg(script) .arg(\"--captures\") \
      .arg(output.unwrap()) .output() .expect(\"r...";
      Act "if let Some(temporary) = temporary { let digests = \
      preview_digests(temporary.path()); for fixture in updates { \
      update_fixture(fixture, &digests); } }" ]

(* src/ui_tree/visual_fixture_tests.rs:557 *)
let cell_text_and_href () =
  scenario
    [ Setup "let (text, href) = match osc8_hyperlink_parts(symbol) { \
      Some((href, text)) => (text, Some(href)), None => (symbol, None), \
      };";
      Check "assert!( !text.contains(['\\x1b', '\\x07']) && \
      href.is_none_or(|href| !href.contains('\\x1b')), \"malformed OSC 8 \
      annotation in {symbol:?}\" );";
      Act "(text, href)" ]

(* src/ui_tree/visual_fixture_tests.rs:569 *)
let expected_buffer () =
  scenario
    [ Setup "let mut buffer = Buffer::empty(area);";
      Check "assert!( variant.expected.rows.len() <= usize::from(area.height), \
      \"{id}: too many expected rows\" );";
      Check "for (row, text) in variant.expected.rows.iter().enumerate() { \
      assert!( text.cell_width() <= area.width, \"{id}: expected text \
      exceeds the viewport\" ); buffer.set_string(0, row as u16, text, \
      Style::default()); }";
      Check "for span in &variant.expected.styles { let (x, y) = span.at; let \
      width = span.text.cell_width(); let end = \
      x.checked_add(width).unwrap(); assert!( width > 0 && end <= \
      area.width && y < area.height, \"{id}: style exceeds the \
      viewport\" ); let mut column = 0; w...";
      Act "buffer" ]

(* src/ui_tree/visual_fixture_tests.rs:677 *)
let verify_render () =
  scenario
    [ Check "if mode == Mode::Compare { assert_eq!(rendered, expected, \
      \"{id}\"); }";
      Act "// Translation and containment must hold even when accepting new \
      expectations. let (guard, translated) = translated_buffers(actual, \
      paint);";
      Check "assert_eq!( guard, translated, \"{id}: viewport origin or \
      surrounding cells\" );" ]

(* src/ui_tree/visual_fixture_tests.rs:697 *)
let translated_buffers () =
  scenario
    [ Setup "let viewport = Rect::new(2, 1, actual.area.width, \
      actual.area.height);";
      Setup "let surround = Rect::new(0, 0, viewport.right() + 2, \
      viewport.bottom() + 1);";
      Setup "let mut guard = Buffer::empty(surround);";
      Setup "let mut translated = guard.clone();";
      Act "for y in 0..surround.height { for x in 0..surround.width { if \
      viewport.contains(Position::new(x, y)) { translated[(x, y)] = \
      actual[(x - viewport.x, y - viewport.y)].clone(); } else { \
      guard[(x, y)].set_symbol(\"#\").set_fg(Color::Magenta); \
      translated[(x, y)] =...";
      Act "paint(viewport, &mut guard);";
      Act "(guard, translated)" ]

(* src/ui_tree/visual_fixture_tests.rs:717 *)
let clearing_a_surrounding_cell_is_observable () =
  scenario
    [ Setup "let blank = Buffer::empty(Rect::new(0, 0, 1, 1));";
      Setup "let (painted, expected) = translated_buffers(&blank, |_, buffer| { \
      buffer[(0, 0)].reset(); });";
      Check "assert_ne!(painted, expected);" ]

(* src/ui_tree/visual_fixture_tests.rs:727 *)
let regeneration_rejects_paint_outside_the_viewport () =
  scenario
    [ Setup "let mut actual = Buffer::empty(Rect::new(0, 0, 1, 1));";
      Act "actual[(0, 0)].set_symbol(\"A\");";
      Setup "let rendered = snapshot(&actual);";
      Act "verify_render( \"origin\", Mode::Update, &rendered, &rendered, \
      &actual, |_, buffer| { // Simulate a renderer that ignores the \
      viewport origin. buffer[(0, 0)].set_symbol(\"A\"); }, );" ]

(* src/ui_tree/visual_fixture_tests.rs:744 *)
let write_capture () =
  scenario
    [ Setup "let (width, height) = variant.viewport;";
      Setup "let difference = expected .content .iter() .zip(&actual.content) \
      .position(|(want, got)| want != got);";
      Setup "let capture = json!({ \"slots\": slots, \"id\": id, \"digest\": \
      variant.blake3, \"input\": input, \"width\": width, \"height\": \
      height, \"expected\": review_cells(expected), \"actual\": \
      review_cells(actual), \"difference\": difference, });";
      Act "std::fs::write( directory.join(format!(\"{id}.json\")), \
      serde_json::to_vec(&capture).unwrap(), ) .unwrap();" ]

(* src/ui_tree/visual_fixture_tests.rs:771 *)
let preview_digests () =
  scenario
    [ Act "#[derive(Deserialize)] struct Preview { digest: String, } \
      #[derive(Deserialize)] struct Previews { cases: BTreeMap<String, \
      Preview>, } let script = \
      codex_utils_cargo_bin::find_resource!(\"tools/ui_tree/ui_tree_previews.py\") \
      .expect(\"UI Tree preview rasterize...";
      Setup "let previews = directory.join(\"previews\");";
      Setup "let status = Command::new(\"uv\") .args([ \"run\", \
      \"--no-project\", \"--with\", \"blake3==1.0.8\", \"--with\", \
      \"Pillow==12.1.1\", \"python\", ]) .arg(script) \
      .arg(\"--captures\") .arg(directory.join(\"captures\")) \
      .args([\"--revision\", \"local\"]) .arg(&previews) .status() \
      .exp...";
      Check "assert!( status.success(), \"UI Tree preview rasterizer failed: \
      {status}\" );";
      Setup "let rendered: Previews = \
      serde_json::from_slice(&std::fs::read(previews.join(\"captures.json\")).unwrap()).unwrap();";
      Act "rendered .cases .into_iter() .map(|(id, preview)| (id, \
      preview.digest)) .collect()" ]

(* src/ui_tree/visual_fixture_tests.rs:813 *)
let update_fixture () =
  scenario
    [ Setup "let mut lines: Vec<_> = fixture .source .split_inclusive('\\n') \
      .map(str::to_owned) .collect();";
      Setup "let mut edits: Vec<(Range<usize>, Vec<String>)> = Vec::new();";
      Act "for (id, variant, actual) in fixture.variants { let Section { \
      heading, opening, closing, } = variant.render_section; let newline \
      = if lines[heading].ends_with(\"\\r\\n\") { \"\\r\\n\" } else { \
      \"\\n\" }; let digest = &digests[&id]; if variant.blake3 != \
      *digest { let p...";
      Act "// Apply later sections first so the line positions from parsing \
      remain valid. edits.sort_unstable_by_key(|(range, _)| \
      std::cmp::Reverse(range.start));";
      Act "for (range, replacement) in edits { lines.splice(range, \
      replacement); }";
      Setup "let updated = lines.concat();";
      Act "if updated != fixture.source { std::fs::write(fixture.path, \
      updated).unwrap(); }" ]

(* src/ui_tree/visual_fixture_tests.rs:895 *)
let review_cells () =
  scenario
    [ Act "buffer .content .iter() .map(|cell| { let (text, href) = \
      cell_text_and_href(cell.symbol()); json!({ \"text\": text, \
      \"href\": href, \"width\": cell.cell_width(), \"fg\": \
      cell.fg.to_string(), \"bg\": cell.bg.to_string(), \"modifiers\": \
      format!(\"{:?}\", cell.modifier), \"c..." ]

(* src/ui_tree/visual_fixture_tests.rs:914 *)
let complete_non_stretching_text_is_height_independent () =
  scenario
    [ Check "for label in [\"X\", \"界X\", \"A B\", \"A\\nB\"] { for max_lines \
      in [1, 2, 3] { let input = \
      json!({\"type\":\"text\",\"props\":{\"maxLines\":max_lines},\"children\":[ \
      {\"type\":\"bold\",\"children\":[label]} ]}); \
      assert_complete_height_independent(&input, 1..=6, \
      /*reference_height*..." ]

(* src/ui_tree/visual_fixture_tests.rs:926 *)
let complete_nested_columns_are_height_independent () =
  scenario
    [ Setup "let input = \
      json!({\"type\":\"col\",\"props\":{\"gap\":1},\"children\":[ \
      {\"type\":\"col\",\"props\":{\"gap\":0},\"children\":[ \
      {\"type\":\"text\",\"children\":[\"A\\n\\nB\"]} ]}, \
      {\"type\":\"text\",\"props\":{\"color\":\"red\",\"weight\":\"bold\"},\"children\":[\"ok\"]} \
      ]});";
      Check "assert_complete_height_independent(&input, [2, 4, 8], \
      /*reference_height*/ 8);" ]

(* src/ui_tree/visual_fixture_tests.rs:936 *)
let assert_complete_height_independent () =
  scenario
    [ Setup "let theme = Theme::default();";
      Setup "let tree = input.to_string().parse::<UiTree>().unwrap().prepare();";
      Setup "let render_at = |area| { let mut buffer = Buffer::empty(area); \
      tree.render(area, &theme, &mut buffer, /*plain_style*/ None); \
      buffer };";
      Check "for width in widths { let area = Rect::new(0, 0, width, \
      reference_height); let tall = render_at(area); let full_size = \
      tree.measure(area.as_size()); // A spare row in the reference \
      establishes that its height is not viewport-clipped. \
      assert!(full_size.heigh..." ]

(* src/ui_tree/visual_fixture_tests.rs:972 *)
let nested_clamps_repaint_after_a_resize_and_theme_change () =
  scenario
    [ Act "with_test_palette(/*colors*/ None, || { let mut first_theme = \
      Theme::default(); first_theme.settings.background = \
      Some(\"#182840\".parse().unwrap()); let mut second_theme = \
      Theme::default(); second_theme.settings.background = \
      Some(\"#482818\".parse().unwrap());..." ]

(* src/ui_tree/visual_fixture_tests.rs:1028 *)
let single_line_clamp_preserves_its_sibling_across_viewports () =
  scenario
    [ Setup "let text = \"abcdefghij\";";
      Setup "let input = \
      json!({\"type\":\"row\",\"props\":{\"gap\":1},\"children\":[ \
      {\"type\":\"text\",\"props\":{\"maxLines\":1},\"children\":[text]}, \
      \"!\" ]});";
      Check "for width in 3..=10 { let retained = usize::from(width - 3); let \
      row = format!(\"{}… !\", &text[..retained]); for height in 1..=3 { \
      let area = Rect::new(0, 0, width, height); let mut expected = \
      Buffer::empty(area); expected.set_string(0, 0, &row, \
      Style::defau..." ]

(* src/ui_tree/visual_fixture_tests.rs:1047 *)
let styled_clamp_preserves_whole_graphemes_and_marker_style () =
  scenario
    [ Check "for (label, widths) in [(\"界\", [1, 3, 4]), (\"e\\u{301}\", [1, 2, \
      3])] { let input = \
      json!({\"type\":\"text\",\"props\":{\"color\":\"red\",\"weight\":\"bold\",\"maxLines\":1}, \
      \"children\":[format!(\"a{label}{label}\\nnext\")]}); let style = \
      Style::default().fg(Color::Red).add_modi..." ]

(* src/ui_tree/visual_fixture_tests.rs:1067 *)
let assert_render_paths () =
  scenario
    [ Setup "let tree = input.to_string().parse::<UiTree>().unwrap();";
      Setup "let theme = Theme::default();";
      Setup "let mut fresh = Buffer::empty(expected.area);";
      Act "tree.clone() .prepare() .render(expected.area, &theme, &mut fresh, \
      /*plain_style*/ None);";
      Setup "let case = input.to_string();";
      Check "assert_eq!( &fresh, expected, \"{case}, {:?}: fresh render\", \
      expected.area );";
      Check "assert_render_reuse(&tree, &fresh, &theme, &case);" ]

(* src/ui_tree/visual_fixture_tests.rs:1083 *)
let assert_render_reuse () =
  scenario
    [ Setup "let render = |tree: &super::PreparedUiTree, area| { let mut buffer \
      = Buffer::empty(area); tree.render(area, theme, &mut buffer, \
      /*plain_style*/ None); buffer };";
      Setup "let area = fresh.area;";
      Setup "let alternate = Rect::new(0, 0, area.width + 2, area.height + 1);";
      Check "for measure_area in [ area, Rect::new(0, 0, area.width, \
      alternate.height), alternate, ] { let measured = \
      tree.clone().prepare(); let size = \
      measured.measure(measure_area.as_size()); assert_eq!( \
      &render(&measured, area), fresh, \"{case}, measure at \
      {measure_a...";
      Check "if fresh .content .iter() .any(|cell| \
      osc8_hyperlink_parts(cell.symbol()).is_some()) { let reused = \
      tree.clone().prepare(); let mut plain = render(&reused, area); let \
      (_, visits) = super::counted_layout(|| { reused.render(area, \
      theme, &mut plain, Some(Style...";
      Setup "let resized = tree.clone().prepare();";
      Check "assert_eq!( &render(&resized, area), fresh, \"{case}, {area:?}: \
      before resize\" );";
      Check "assert_eq!( render(&resized, alternate), \
      render(&tree.clone().prepare(), alternate), \"{case}, \
      {alternate:?}: intermediate resize\" );";
      Check "assert_eq!( &render(&resized, area), fresh, \"{case}, {area:?}: \
      resize away and back\" );" ]

let all_scenarios =
  [ generated_layouts_preserve_cells ();
    rounds_cumulative_edges_and_freezes_minima ();
    record_visit ();
    probes_match_fresh ();
    retained_text_scales_with_visible_styled_spans ();
    check_geometry ();
    repeated_short_paint_preserves_the_taller_measurement ();
    plain_repaint_clears_links_and_paints_fills_at_a_new_origin ();
    rejects_an_oversized_run_even_when_paint_hides_it ();
    a_row_measures_whole_children_and_intervening_gaps ();
    styled_runs_have_the_same_breaks_as_contiguous_text ();
    chunks_of_a_clean_leaf_share_its_original_buffer ();
    parse_fixture ();
    fixture_names ();
    explicit_blank_padding_matches_omitted_padding ();
    rejects_unclosed_hyperlink ();
    rejects_linked_glyph_that_claims_the_next_blank_cell ();
    rejects_cell_that_spills_into_the_next_row ();
    regeneration_requested ();
    regeneration_requires_explicit_opt_in ();
    rejects_invalid_regeneration_setting ();
    export_react_inputs ();
    render_fixtures ();
    cell_text_and_href ();
    expected_buffer ();
    verify_render ();
    translated_buffers ();
    clearing_a_surrounding_cell_is_observable ();
    regeneration_rejects_paint_outside_the_viewport ();
    write_capture ();
    preview_digests ();
    update_fixture ();
    review_cells ();
    complete_non_stretching_text_is_height_independent ();
    complete_nested_columns_are_height_independent ();
    assert_complete_height_independent ();
    nested_clamps_repaint_after_a_resize_and_theme_change ();
    single_line_clamp_preserves_its_sibling_across_viewports ();
    styled_clamp_preserves_whole_graphemes_and_marker_style ();
    assert_render_paths ();
    assert_render_reuse () ]

(* ---- executable semantic pins ---- *)
(* ui_tree/render/allocate.rs transcribed: freeze items
   at their floor, round cumulative edges so a final odd
   cell cannot disappear, shrink proportionally above
   minima.  Items are (basis, minimum, grow, inset,
   proportional). *)
let allocate_items items room containing =
  let cap = containing + 1 in
  let bounded n = min n cap in
  let initial =
    List.fold_left
      (fun sum (basis, minimum, _, _, _) ->
        sum + bounded (max basis minimum))
      0 items
  in
  let shrinking = initial > room in
  if shrinking
     && not (List.exists (fun (_, _, _, _, p) -> p) items)
  then
    let reserved =
      List.fold_left
        (fun sum (_, minimum, _, _, _) -> sum + bounded minimum)
        0 items
    in
    let spare = ref (max 0 (room - reserved)) in
    List.map
      (fun (basis, minimum, _, _, _) ->
        let floor = bounded minimum in
        let extra =
          min !spare (max 0 (bounded basis - floor))
        in
        spare := !spare - extra;
        floor + extra)
      items
  else
    let sizes = Array.make (List.length items) 0 in
    let pool = ref room in
    let pending = ref [] in
    List.iteri
      (fun i (basis, minimum, grow, inset, _) ->
        let floor = bounded minimum in
        let base = bounded (max basis minimum) in
        let inset = min (bounded inset) floor in
        let weight =
          if shrinking then
            if base > floor then max 0 (basis - inset) else 0
          else grow
        in
        if weight = 0 then begin
          sizes.(i) <- base;
          pool := max 0 (!pool - base)
        end
        else begin
          pool := max 0 (!pool - inset);
          sizes.(i) <- inset;
          pending := !pending @ [ (i, weight, floor - inset) ]
        end)
      items;
    while !pending <> [] do
      let weight =
        List.fold_left (fun sum (_, w, _) -> sum + w) 0 !pending
      in
      let before = List.length !pending in
      let available = !pool in
      pending :=
        List.filter
          (fun (index, w, floor) ->
            if floor * weight > available * w then begin
              sizes.(index) <- sizes.(index) + floor;
              pool := max 0 (!pool - floor);
              false
            end
            else true)
          !pending;
      if List.length !pending = before then begin
        let consumed = ref 0 and previous = ref 0 in
        List.iter
          (fun (index, w, _) ->
            consumed := !consumed + w;
            let position =
              (!consumed * !pool + weight / 2) / weight
            in
            sizes.(index) <-
              sizes.(index) + (position - !previous);
            previous := position)
          !pending;
        pending := []
      end
    done;
    Array.to_list sizes

let ui_tree_visual_fixture_pin =
  allocate_items [ (0, 0, 1, 0, true); (0, 0, 1, 0, true) ] 5 5
  = [ 3; 2 ]
  && allocate_items [ (0, 5, 1, 2, true); (0, 0, 3, 0, true) ] 9 9
     = [ 5; 4 ]
  && allocate_items
       [ (40, 2, 0, 0, true); (10, 3, 0, 0, true) ] 10 10
     = [ 7; 3 ]
