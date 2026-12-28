(* codex markdown copy render table checks: body transcription.
   Upstream: markdown copy, render wrapping and table classification/spillover tests
   at 52baeae (44 declarations), as ordered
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

(* ---- src/markdown_copy_tests.rs ---- *)

(* src/markdown_copy_tests.rs:9 *)
let escaping_tracks_block_prefixes_without_rescanning_them () =
  scenario
    [ Act "for (text, expected) in [ (\" - item\", \" \\\\- item\"), (\"  \
       123.)\", \" 123\\\\.)\"), (\"12\\u{2003}.\", \"12\\u{2003}\\\\ \
       .\"), (\"12 ...";
      Check "assert_eq!(escape(text), expected);";
      Setup "let digits = \"1\".repeat( 20_000);";
      Setup "let punctuation = \".\".repeat( 20_000);";
      Check "assert_eq!( escape(&format!(\"{digits}{punctuation}\")), forma \
       t!(\"{digits}\\\\{punctuation}\") );" ]

(* src/markdown_copy_tests.rs:31 *)
let deeply_nested_lazy_continuations_keep_bounded_relative_copy_prefixes () =
  scenario
    [ Setup "let depth = 256;";
      Setup "let continuation_count = 256;";
      Setup "let markdown = format!( \"{}text\\n{}\", \"- \".repeat(depth), \
        \"a\\n\".repeat(continuation_count) );";
      Check "assert_eq!(copies.len(), continuation_count + 1);";
      Check "assert!( copies .iter() .all(|copy| copy.continuation == conti \
       nuation && copy.item_prefix == item_prefix) );";
      Check "assert_eq!(copies[0].prefix, item_prefix);";
      Check "assert!(copies[1..].iter().all(|copy| copy.prefix == continuat \
       ion));" ]

(* src/markdown_copy_tests.rs:59 *)
let code_display_padding_does_not_displace_a_retained_container () =
  scenario
    [ Setup "let depth = MAX_COPY_DEPTH + 1;";
      Setup "let indent = \" \".repeat(depth);";
      Setup "let markdown = format!( \"{}before\\n\\n{indent}```\\n{indent} \
       code()\\n{indent}```\\n\", \"- \".repeat(depth) );";
      Setup "let lines = render_markdown_lines_with_width_and_cwd(&markdown \
       , None, None);";
      Setup "let prefixes = lines .iter() .filter_map(|line| line.source.as \
       _ref()) .filter_map(|source| source.copy.as_ref()) .f...";
      Check "assert_eq!(prefixes, vec![\" \".repeat(MAX_COPY_DEPTH)]);" ]

(* src/markdown_copy_tests.rs:79 *)
let link_runs_share_destinations_and_bound_nested_formatting () =
  scenario
    [ Act "for destination in [\"https://example.com/\", \"/repo/\"]";
      Setup "let destination = format!(\"{destination}{}\", \"a\".repeat( 4 \
       096));";
      Check "assert!(runs.len() > 1);";
      Check "assert!(runs.iter().all(|inline| inline.len() <= 5));";
      Check "assert!(links.is_empty());";
      Check "assert!(links.len() > 1);";
      Check "assert!(links.iter().all(|link| Arc::ptr_eq(links[0], link)));" ]

(* ---- src/markdown_render.rs ---- *)

(* src/markdown_render.rs:125 *)
let question_math_ranges () =
  scenario
    [ Setup "let mut ranges = Vec::new();";
      Act "if input.contains(\"$$\") || input.contains(\"\\\\[\")";
      Act "math::MathMarkdown::scan( input, options, None, false, |range| \
        ranges.push(range), );";
      Act "ranges" ]

(* src/markdown_render.rs:3067 *)
let lines_to_strings () =
  scenario
    [ Act "text.lines .iter() .map(|l| { l.spans .iter() .map(|s| s.conte \
       nt.clone()) .collect::<String>() }) .collect()" ]

(* src/markdown_render.rs:3080 *)
let wraps_plain_text_when_width_provided () =
  scenario
    [ Setup "let markdown = \"This is a simple sentence that should wrap.\" \
       ;";
      Setup "let rendered = render_markdown_text_with_width(markdown, Some( \
       16));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![ \"This is a simple\".to_string(), \"s \
       entence that\".to_string(), \"should wrap.\".to_string(), ] );" ]

(* src/markdown_render.rs:3095 *)
let wraps_list_items_preserving_indent () =
  scenario
    [ Setup "let markdown = \"- first second third fourth\";";
      Setup "let rendered = render_markdown_text_with_width(markdown, Some( \
       14));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![\"• first second\".to_string(), \" thi \
       rd fourth\".to_string(),] );" ]

(* src/markdown_render.rs:3106 *)
let wraps_nested_lists () =
  scenario
    [ Setup "let markdown = \"- outer item with several words to wrap\\n -  \
       inner item that also needs wrapping\";";
      Setup "let rendered = render_markdown_text_with_width(markdown, Some( \
       20));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![ \"• outer item with\".to_string(), \" \
        several words to\".to_string(), \" wrap\".to_string(), \" •.. \
       ." ]

(* src/markdown_render.rs:3125 *)
let wraps_ordered_lists () =
  scenario
    [ Setup "let markdown = \"1. ordered item contains many words for wrapp \
       ing\";";
      Setup "let rendered = render_markdown_text_with_width(markdown, Some( \
       18));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![ \"1. ordered item\".to_string(), \" c \
       ontains many\".to_string(), \" words for\".to_string(), \" w.. \
       ." ]

(* src/markdown_render.rs:3141 *)
let wraps_blockquotes () =
  scenario
    [ Setup "let markdown = \"> block quote with **content** that should wr \
       ap nicely\";";
      Setup "let rendered = render_markdown_lines_with_width_and_cwd(markdo \
       wn, Some(22), None);";
      Setup "let source = rendered[0].source.as_ref().expect(\"blockquote s \
       ource\");";
      Setup "let styles = MarkdownStyles::default();";
      Check "assert_eq!( source.styled_range(0..source.text.len()), Line::f \
       rom(vec![ Span::styled(\"block quote with \", styles.bl...";
      Setup "let lines: Vec<_> = rendered.iter().map(|line| line.line.to_st \
       ring()).collect();";
      Check "assert_eq!( lines, vec![ \"> block quote with\".to_string(),  \
       \"> content that should\".to_string(), \"> wrap nicely\".to_.. \
       ." ]

(* src/markdown_render.rs:3167 *)
let wraps_blockquotes_inside_lists () =
  scenario
    [ Setup "let markdown = \"- list item\\n > block quote inside list that \
        wraps\";";
      Setup "let rendered = render_markdown_text_with_width(markdown, Some( \
       24));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![ \"• list item\".to_string(), \" > blo \
       ck quote inside\".to_string(), \" > list that wraps\".to_st..." ]

(* src/markdown_render.rs:3182 *)
let wraps_list_items_containing_blockquotes () =
  scenario
    [ Setup "let markdown = \"1. item with quote\\n > quoted text that shou \
       ld wrap\";";
      Setup "let rendered = render_markdown_text_with_width(markdown, Some( \
       24));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![ \"1. item with quote\".to_string(),  \
       \" > quoted text that\".to_string(), \" > should wrap\".to_s.. \
       ." ]

(* src/markdown_render.rs:3197 *)
let does_not_wrap_code_blocks () =
  scenario
    [ Setup "let markdown = \"````\\nfn main() { println!(\\\"hi from a lon \
       g line\\\"); }\\n````\";";
      Setup "let rendered = render_markdown_text_with_width(markdown, Some( \
       10));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![\"fn main() { println!(\\\"hi from a l \
       ong line\\\"); }\".to_string(),] );" ]

(* src/markdown_render.rs:3208 *)
let does_not_split_long_url_like_token_without_scheme () =
  scenario
    [ Setup "let url_like = \"example.test/api/v1/projects/alpha-team/relea \
       ses/2026-02-17/builds/1234567890\";";
      Setup "let rendered = render_markdown_text_with_width(url_like, Some( \
       24));";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines.iter().filter(|line| line.contains(url_like) \
       ).count(), 1, \"expected full URL-like token in one re..." ]

(* src/markdown_render.rs:3222 *)
let fenced_code_info_string_with_metadata_highlights () =
  scenario
    [ Act "for info in &[\"rust,no_run\", \"rust no_run\", \"rust title= \
       \\\"demo\\\"\"]";
      Setup "let markdown = format!(\"```{info}\\nfn main() {{}}\\n```\\n\" \
       );";
      Setup "let rendered = crate::terminal_palette::with_test_default_colo \
       rs( crate::terminal_probe::DefaultColors { fg: (220, ...";
      Setup "let has_rgb = rendered.lines.iter().any(|line| { line.spans .i \
       ter() .any(|s| matches!(s.style.fg, Some(ratatui::sty...";
      Check "assert!( has_rgb, \"info string \\\"{info}\\\" should still pr \
       oduce syntax highlighting\" );" ]

(* src/markdown_render.rs:3248 *)
let crlf_code_block_no_extra_blank_lines () =
  scenario
    [ Setup "let markdown = \"```rust\\r\\nfn main() {}\\r\\n line2\\r\\n`` \
       `\\r\\n\";";
      Setup "let rendered = render_markdown_text(markdown);";
      Setup "let lines = lines_to_strings(&rendered);";
      Check "assert_eq!( lines, vec![\"fn main() {}\".to_string(), \" line2 \
       \".to_string()], \"CRLF code block should not produce extr..." ]

(* src/markdown_render.rs:3263 *)
let wrap_cell_preserves_hard_break_lines () =
  scenario
    [ Setup "let mut cell = TableCell::default();";
      Act "cell.push_annotated(Line::from(\"first line\").into(), &[]);";
      Act "cell.hard_break();";
      Act "cell.push_annotated(Line::from(\"second line\").into(), &[]);";
      Setup "let writer = W::new( \"\", Some(80), None, &never_hide_link_de \
       stination, );";
      Setup "let wrapped = writer.wrap_cell(&cell, 40);";
      Check "assert_eq!( rendered, vec![\"first line\".to_string(), \"secon \
       d line\".to_string()] );" ]

(* src/markdown_render.rs:3294 *)
let blank_table_continuations_do_not_repeat_the_first_cell () =
  scenario
    [ Setup "let mut cell = make_cell(\"first\");";
      Act "cell.hard_break();";
      Act "cell.hard_break();";
      Act "cell.push_annotated(Line::from(\"last\").into(), &[]);";
      Act "cell.hard_break();";
      Setup "let writer = W::new( \"\", Some(80), None, &never_hide_link_de \
       stination, );";
      Setup "let lines = writer.render_table_row( &[make_cell(\"short\"), c \
       ell], &[5, 5], &[Alignment::None, Alignment::None], Sty..." ]

(* src/markdown_render.rs:3322 *)
let make_cell () =
  scenario
    [ Setup "let mut cell = TableCell::default();";
      Act "cell.push_annotated(Line::from(text.to_string()).into(), &[]);";
      Act "cell" ]

(* src/markdown_render.rs:3328 *)
let make_body_row () =
  scenario
    [ Act "TableBodyRow";
      Act "cells, has_table_pipe_syntax," ]

(* src/markdown_render.rs:3338 *)
let column_classification_narrative_by_word_count () =
  scenario
    [ Setup "let header = vec![make_cell(\"ID\"), make_cell(\"Description\" \
       )];";
      Setup "let rows = vec![ vec![make_cell(\"1\"), make_cell(\"a long des \
       cription of the item\")], vec![make_cell(\"2\"), make_cell(...";
      Setup "let metrics = W::collect_table_column_metrics(&header, &rows,  \
       2);";
      Check "assert_eq!(metrics[0].kind, TableColumnKind::Compact);";
      Check "assert_eq!(metrics[1].kind, TableColumnKind::Narrative);" ]

(* src/markdown_render.rs:3352 *)
let column_classification_token_heavy_by_url_like_tokens () =
  scenario
    [ Setup "let header = vec![make_cell(\"URL\")];";
      Setup "let rows = vec![ vec![make_cell(\"https://example.com/very/lon \
       g/path\")], vec![make_cell(\"https://another.example.org...";
      Setup "let metrics = W::collect_table_column_metrics(&header, &rows,  \
       1);";
      Check "assert_eq!(metrics[0].kind, TableColumnKind::TokenHeavy);" ]

(* src/markdown_render.rs:3363 *)
let column_classification_token_heavy_for_local_path_lists () =
  scenario
    [ Setup "let header = vec![make_cell(\"Files\")];";
      Setup "let rows = vec![ vec![make_cell( \"codex-rs/core/src/next_prom \
       pt_suggestion.rs:1, codex-rs/core/src/next_prompt_sugg...";
      Setup "let metrics = W::collect_table_column_metrics(&header, &rows,  \
       1);";
      Check "assert_eq!(metrics[0].kind, TableColumnKind::TokenHeavy);" ]

(* src/markdown_render.rs:3378 *)
let column_classification_compact_all_short () =
  scenario
    [ Setup "let header = vec![make_cell(\"Status\"), make_cell(\"Count\")] \
       ;";
      Setup "let rows = vec![ vec![make_cell(\"ok\"), make_cell(\"42\")], v \
       ec![make_cell(\"err\"), make_cell(\"7\")], ];";
      Setup "let metrics = W::collect_table_column_metrics(&header, &rows,  \
       2);";
      Check "assert_eq!(metrics[0].kind, TableColumnKind::Compact);";
      Check "assert_eq!(metrics[1].kind, TableColumnKind::Compact);" ]

(* src/markdown_render.rs:3391 *)
let preferred_floor_narrative_retains_readable_width () =
  scenario
    [ Setup "let m = TableColumnMetrics";
      Act "max_width: 40, header_token_width: 15, body_token_width: 8, ki \
       nd: TableColumnKind::Narrative,";
      Check "assert_eq!(W::preferred_column_floor(&m, 3), 16);";
      Setup "let m2 = TableColumnMetrics";
      Act "max_width: 12, header_token_width: 6, body_token_width: 8, kin \
       d: TableColumnKind::Narrative,";
      Check "assert_eq!(W::preferred_column_floor(&m2, 3), 12);" ]

(* src/markdown_render.rs:3410 *)
let preferred_floor_token_heavy_retains_readable_width () =
  scenario
    [ Setup "let m = TableColumnMetrics";
      Act "max_width: 80, header_token_width: 5, body_token_width: 60, ki \
       nd: TableColumnKind::TokenHeavy,";
      Check "assert_eq!(W::preferred_column_floor(&m, 3), 16);" ]

(* src/markdown_render.rs:3421 *)
let preferred_floor_compact_uses_body_token () =
  scenario
    [ Setup "let m = TableColumnMetrics";
      Act "max_width: 30, header_token_width: 5, body_token_width: 12, ki \
       nd: TableColumnKind::Compact,";
      Check "assert_eq!(W::preferred_column_floor(&m, 3), 12);";
      Setup "let m2 = TableColumnMetrics";
      Act "max_width: 30, header_token_width: 5, body_token_width: 20, ki \
       nd: TableColumnKind::Compact,";
      Check "assert_eq!(W::preferred_column_floor(&m2, 3), 16);" ]

(* src/markdown_render.rs:3444 *)
let bulk_column_shrink_matches_one_cell_at_a_time () =
  scenario
    [ Act "fn priority(kind: TableColumnKind) -> usize";
      Act "match kind";
      Act "TableColumnKind::TokenHeavy => 0, TableColumnKind::Narrative = \
       > 1, TableColumnKind::Compact => 2,";
      Act "fn shrink_one_at_a_time( widths: &mut [usize], floors: &[usize \
       ], metrics: &[TableColumnMetrics], mut amount: usize,...";
      Act "while amount > 0";
      Setup "let Some(idx) = widths .iter() .enumerate() .filter(|(idx, wid \
       th)| **width > floors[*idx]) .min_by_key(|(idx, width...";
      Check "assert_eq!((actual, actual_remaining), (expected, expected_rem \
       aining));" ]

(* src/markdown_render.rs:3453 *)
let shrink_one_at_a_time () =
  scenario
    [ Act "while amount > 0";
      Setup "let Some(idx) = widths .iter() .enumerate() .filter(|(idx, wid \
       th)| **width > floors[*idx]) .min_by_key(|(idx, width...";
      Act "break;";
      Act "widths[idx] -= 1;";
      Act "amount -= 1;";
      Act "amount" ]

(* src/markdown_render.rs:3519 *)
let column_widths_bulk_shrink_large_token_heavy_column () =
  scenario
    [ Setup "let metrics = [ TableColumnMetrics { max_width: 1_000_000, hea \
       der_token_width: 4, body_token_width: 1_000_000, kind...";
      Check "assert_eq!( W::compute_column_widths(&metrics, Some(24)), Some \
       (vec![16, 8]) );" ]

(* src/markdown_render.rs:3544 *)
let spillover_detects_single_cell_row () =
  scenario
    [ Setup "let row = make_body_row( vec![make_cell(\"some trailing text\" \
       )], false, );";
      Check "assert!(W::is_spillover_row(&row, None));" ]

(* src/markdown_render.rs:3553 *)
let spillover_keeps_single_cell_row_with_table_pipe_syntax () =
  scenario
    [ Setup "let row = make_body_row( vec![make_cell(\"some sparse value\") \
       ], true, );";
      Check "assert!(!W::is_spillover_row(&row, None));" ]

(* src/markdown_render.rs:3562 *)
let spillover_detects_html_content () =
  scenario
    [ Setup "let row = make_body_row( vec![ make_cell(\"<div>content</div> \
       \"), make_cell(\"\"), make_cell(\"\"), ], false, );";
      Check "assert!(W::is_spillover_row(&row, None));" ]

(* src/markdown_render.rs:3576 *)
let spillover_detects_label_followed_by_html () =
  scenario
    [ Setup "let row = make_body_row( vec![make_cell(\"HTML block:\"), make \
       _cell(\"\"), make_cell(\"\")], false, );";
      Setup "let next = make_body_row( vec![make_cell(\"<div>x</div>\"), ma \
       ke_cell(\"\"), make_cell(\"\")], false, );";
      Check "assert!(W::is_spillover_row(&row, Some(&next)));" ]

(* src/markdown_render.rs:3590 *)
let spillover_detects_trailing_html_label () =
  scenario
    [ Setup "let row = make_body_row( vec![make_cell(\"HTML block:\"), make \
       _cell(\"\"), make_cell(\"\")], false, );";
      Check "assert!(W::is_spillover_row(&row, None));" ]

(* src/markdown_render.rs:3600 *)
let spillover_keeps_normal_multi_cell_row () =
  scenario
    [ Setup "let row = make_body_row( vec![make_cell(\"one\"), make_cell(\" \
       two\"), make_cell(\"three\")], true, );";
      Check "assert!(!W::is_spillover_row(&row, None));" ]

(* src/markdown_render.rs:3610 *)
let spillover_keeps_label_when_next_is_not_html () =
  scenario
    [ Setup "let row = make_body_row( vec![make_cell(\"Status:\"), make_cel \
       l(\"\"), make_cell(\"\")], true, );";
      Setup "let next = make_body_row( vec![make_cell(\"ok\"), make_cell(\" \
       \"), make_cell(\"\")], true, );";
      Check "assert!(!W::is_spillover_row(&row, Some(&next)));" ]

(* src/markdown_render.rs:3624 *)
let annotates_explicit_web_link_label_and_visible_destination () =
  scenario
    [ Setup "let lines = render_markdown_lines_with_width_and_cwd( \"See [d \
       ocs](https://example.com/reference).\", Some(80), None, );";
      Setup "let links = lines .iter() .flat_map(|line| line.hyperlinks.ite \
       r()) .collect::<Vec<_>>();";
      Check "assert_eq!(links.len(), 2);";
      Check "assert!( links .iter() .all(|link| link.destination == \"https \
       ://example.com/reference\") );" ]

(* src/markdown_render.rs:3644 *)
let wrapped_table_url_fragments_keep_complete_web_destination () =
  scenario
    [ Setup "let destination = \"https://example.com/a/very/long/path/to/a/ \
       table/artifact\";";
      Setup "let markdown = format!(\"| Item | URL |\\n| --- | --- |\\n| re \
       port | {destination} |\\n\");";
      Setup "let lines = render_markdown_lines_with_width_and_cwd( &markdow \
       n, Some(32), None, );";
      Setup "let linked_rows = lines .iter() .filter(|line| !line.hyperlink \
       s.is_empty()) .collect::<Vec<_>>();";
      Check "assert!( linked_rows.len() > 1, \"expected a URL wrapped acros \
       s table rows\" );";
      Check "assert!(linked_rows.iter().all(|line| { line.hyperlinks .iter( \
       ) .all(|link| link.destination == destination) }));" ]

(* src/markdown_render.rs:3669 *)
let table_widths_count_halfwidth_sound_marks () =
  scenario
    [ Setup "let cell = make_cell(\"ｶﾞﾊﾟ\");";
      Check "assert_eq!(W::cell_display_width(&cell), 4);";
      Check "assert_eq!(W::longest_token_width(\"ｶﾞﾊﾟtail\"), 8);" ]

(* src/markdown_render.rs:3676 *)
let key_value_table_keeps_web_annotations () =
  scenario
    [ Setup "let destination = \"https://example.com/a/very/long/path\";";
      Setup "let markdown = format!( \"| c1 | c2 | c3 | c4 | c5 | c6 |\\n|  \
       --- | --- | --- | --- | --- | --- |\\n| {destination} | ...";
      Setup "let lines = render_markdown_lines_with_width_and_cwd( &markdow \
       n, Some(20), None, );";
      Setup "let destinations = lines .iter() .flat_map(|line| line.hyperli \
       nks.iter().map(|link| link.destination.as_str())) .co...";
      Check "assert!(!destinations.is_empty());";
      Check "assert!(destinations.iter().all(|link| *link == destination));" ]

(* src/markdown_render.rs:3696 *)
let does_not_annotate_code_or_non_web_markdown_links () =
  scenario
    [ Setup "let markdown = \"`https://example.com/inline`\\n\\n```text\\nh \
       ttps://example.com/block\\n```\\n\\n[mail](mailto:test@examp.. \
       .";
      Setup "let lines = render_markdown_lines_with_width_and_cwd( markdown \
       , Some(80), None, );";
      Check "assert!(lines.iter().all(|line| line.hyperlinks.is_empty()));" ]

(* src/markdown_render.rs:3708 *)
let pipe_table_fallback_keeps_web_annotations () =
  scenario
    [ Setup "let destination = \"https://example.com/a/long/path\";";
      Setup "let target = \"https://target.example/path\";";
      Setup "let code_url = \"https://code.example/not-a-link\";";
      Check "assert!(destinations.contains(&destination));";
      Check "assert!(destinations.contains(&target));";
      Check "assert!(!destinations.contains(&code_url));";
      Check "assert!(!destinations.contains(&\"https://shown.example\"));" ]

let all_scenarios =
  [ escaping_tracks_block_prefixes_without_rescanning_them ();
    deeply_nested_lazy_continuations_keep_bounded_relative_copy_prefixes ();
    code_display_padding_does_not_displace_a_retained_container ();
    link_runs_share_destinations_and_bound_nested_formatting ();
    question_math_ranges ();
    lines_to_strings ();
    wraps_plain_text_when_width_provided ();
    wraps_list_items_preserving_indent ();
    wraps_nested_lists ();
    wraps_ordered_lists ();
    wraps_blockquotes ();
    wraps_blockquotes_inside_lists ();
    wraps_list_items_containing_blockquotes ();
    does_not_wrap_code_blocks ();
    does_not_split_long_url_like_token_without_scheme ();
    fenced_code_info_string_with_metadata_highlights ();
    crlf_code_block_no_extra_blank_lines ();
    wrap_cell_preserves_hard_break_lines ();
    blank_table_continuations_do_not_repeat_the_first_cell ();
    make_cell ();
    make_body_row ();
    column_classification_narrative_by_word_count ();
    column_classification_token_heavy_by_url_like_tokens ();
    column_classification_token_heavy_for_local_path_lists ();
    column_classification_compact_all_short ();
    preferred_floor_narrative_retains_readable_width ();
    preferred_floor_token_heavy_retains_readable_width ();
    preferred_floor_compact_uses_body_token ();
    bulk_column_shrink_matches_one_cell_at_a_time ();
    shrink_one_at_a_time ();
    column_widths_bulk_shrink_large_token_heavy_column ();
    spillover_detects_single_cell_row ();
    spillover_keeps_single_cell_row_with_table_pipe_syntax ();
    spillover_detects_html_content ();
    spillover_detects_label_followed_by_html ();
    spillover_detects_trailing_html_label ();
    spillover_keeps_normal_multi_cell_row ();
    spillover_keeps_label_when_next_is_not_html ();
    annotates_explicit_web_link_label_and_visible_destination ();
    wrapped_table_url_fragments_keep_complete_web_destination ();
    table_widths_count_halfwidth_sound_marks ();
    key_value_table_keeps_web_annotations ();
    does_not_annotate_code_or_non_web_markdown_links ();
    pipe_table_fallback_keeps_web_annotations () ]

(* ---- executable semantic pins ---- *)
(* Table column metrics: narrative by word count,
   token-heavy by long URL/path tokens, compact when
   short; preferred floors retain 16 for narrative and
   token-heavy and cap compact body tokens at 16;
   split_whitespace follows Rust (tabs/newlines/NBSP are
   separators), and HTML label lines strip every
   trailing colon. *)
let markdown_copy_render_table_pin =
  let module T = Codex_markdown_table_render in
  let cell text =
    { T.cell_lines =
        [ T.hyperlink_line_new
            (T.line_of_spans [ T.span text "" ]) ];
      T.copies = [ text ];
      T.columns = T.span_columns_default () }
  in
  let kinds header rows =
    List.map
      (fun m -> m.T.kind)
      (T.collect_table_column_metrics header rows
         (List.length header))
  in
  kinds [ cell "ID"; cell "Description" ]
    [ [ cell "1"; cell "a long description of the item" ];
      [ cell "2"; cell "another verbose body cell here" ] ]
  = [ T.Compact; T.Narrative ]
  && kinds [ cell "URL" ]
       [ [ cell "https://example.com/very/long/path" ];
         [ cell "https://another.example.org/deep" ] ]
     = [ T.Token_heavy ]
  && kinds [ cell "Status"; cell "Count" ]
       [ [ cell "ok"; cell "42" ]; [ cell "err"; cell "7" ] ]
     = [ T.Compact; T.Compact ]
  && T.split_whitespace "a\tb\nc\xc2\xa0d  e" = [ "a"; "b"; "c"; "d"; "e" ]
  && T.longest_token_width "short\taveryverylongtoken" = 18
  && T.preferred_column_floor
       { T.max_width = 40; T.header_token_width = 15;
         T.body_token_width = 8; T.kind = T.Narrative }
       3
     = 16
  && T.preferred_column_floor
       { T.max_width = 12; T.header_token_width = 6;
         T.body_token_width = 8; T.kind = T.Narrative }
       3
     = 12
  && T.preferred_column_floor
       { T.max_width = 80; T.header_token_width = 5;
         T.body_token_width = 60; T.kind = T.Token_heavy }
       3
     = 16
  && T.preferred_column_floor
       { T.max_width = 30; T.header_token_width = 5;
         T.body_token_width = 20; T.kind = T.Compact }
       3
     = 16
  && T.looks_like_html_label_line "HTML::"
  && T.looks_like_html_label_line "the\thtml:"
  && not (T.looks_like_html_label_line "the html")
  && T.is_spillover_row
       { T.row_cells = [ cell "trailing prose" ];
         T.has_table_pipe_syntax = false }
       None
  && not
       (T.is_spillover_row
          { T.row_cells = [ cell "trailing prose" ];
            T.has_table_pipe_syntax = true }
          None)
