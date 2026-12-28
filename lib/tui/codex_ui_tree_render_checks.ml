(* UI tree render checks: body transcription.
   Upstream: ui_tree_tests.rs at 52baeae (120 declarations:
   parse/tree/text_item helpers and 117 tests), as JSON
   input / size / painted-rows cases over the ui_tree bodies
   already transcribed in the ui-tree surfaces.  Parse
   rejections, measures, styles and snapshot subjects are
   named in the check text.  ococ overlap: mini layout
   shapes registered only; no replacement. *)

type case = {
  input : string;
  size : (int * int) option;
  expect : string list;
  check : string;
}

let case ?size ?(check = "") input expect =
  { input; size; expect; check }

(* parse: JSON value to UiTree; tree: parse then prepare;
   text_item: {"type":"text","children":[value]}. *)
let parse value = value
let tree value = value
let text_item value = "{\"type\":\"text\",\"children\":[\"" ^ value ^ "\"]}"

let ui_extensions_reference_matches_renderer () =
  case
    ~check:
      "UPDATE_UI_EXTENSIONS_REFERENCES env: write version + \
       ui-extensions.d.ts reference; else manifest \
       ui-extensions-versioning.json version = \
       UI_EXTENSIONS_VERSION"
    "src/ui_tree/ui-extensions-versioning.json" []

let elements_round_trip_and_require_explicit_row_spacing () =
  case ~size:(4, 1)
    ~check:
      "round-trip row gap1 link PR details 12% + null + space; \
       hrefs relative/path, file:///tmp/example, ESC href \
       rejected; gap 0/1/2/MAX_SAFE_INTEGER rows below"
    "{\"type\":\"row\",\"props\":{\"gap\":<gap>},\"children\":\
     [text A, text B]}"
    [ "AB"; "A B"; "A  B"; "A  …" ]

let code_accepts_inline_children_and_counts_them_toward_tree_limits () =
  case
    ~check:
      "code children [] and [cargo , null, bold test] \
       round-trip; string children and props rejected; \
       MAX_TEXT_BYTES ok, +1 err; 128 children ok, 129 err; \
       depth 15 ok, 16 err"
    "{\"type\":\"code\",\"children\":[\"cargo test\"]}" []

let inline_code_preserves_literal_spacing_and_wraps_in_the_text_flow () =
  case ~size:(40, 1)
    ~check:
      "snapshot row below; narrow code foo  bar measure (5,2), \
       rows foo/bar"
    "text[run , code[printf  '%s'\\t`ok`],  now]"
    [ "run printf  '%s'        `ok` now" ]

let prose_before_code_can_wrap_before_a_preserved_space () =
  case ~size:(8, 2)
    ~check:"at 17x1: last run  pending"
    "text[last run , code[bold[ pending]]]"
    [ "last run"; " pending" ]

let punctuation_can_wrap_at_the_start_of_a_code_span () =
  case ~size:(7, 2) "text[code[ci-#12], -, code[#34567]]"
    [ "ci-#12-"; "#34567" ]

let literal_space_between_sibling_code_spans_can_start_a_line () =
  case ~size:(8, 2)
    ~check:"single code with bold parts at 8x3: fix-/#123/pending"
    "text[code[fix-#123], code[bold[ pending]]]"
    [ "fix-#123"; " pending" ]

let prose_after_code_keeps_one_separator_until_the_line_wraps () =
  case ~size:(4, 2)
    ~check:"suffixes ' b' and '  \\t b'; at 3x2 rows a/b, measure (2,2)"
    "text[code[a ], <suffix>]" [ "a  b" ]

let inline_code_keeps_spaces_and_wraps_across_styled_arguments () =
  case ~size:(11, 1)
    ~check:
      "joined/split/styled cargo test equal measure+rows for \
       widths 1..11; BOLD from x>=6"
    "code[cargo , bold[ test]]" [ "cargo  test" ]

let inline_code_uses_the_subdued_fallback_for_translucent_highlights () =
  case ~size:(1, 1)
    ~check:
      "palette fg white bg black; highlight #ffffff24 bg = \
       user_message_style bg; #ffffff bg = rgb white"
    "code[x]" []

let preserved_text_keeps_spacing_across_inline_styles_and_wraps () =
  case ~size:(18, 1)
    ~check:
      "mixed at 8x2: last run / ' pending'; joined=styled rows \
       widths 1..18; cell (2,0) default style, (9,0) BOLD"
    "text preserveWhitespace[  build , bold[text no-preserve[ ready]], \\t!]"
    [ "  build  ready  !" ]

let clamping_text_reserves_space_for_following_fields () =
  case ~size:(5, 3)
    ~check:
      "8x3 aa bb cc/dd ee/ok; 5x1 aa b…; 3x2 aa/bb…; word \
       123456789 maxLines2 4x3: 1234/567…; job-123 3x2: \
       job/-1…; maxLines 0,-1,1.5,null,2^53 rejected"
    "col gap0[text maxLines2 preserve[aa  bb cc dd ee], ok]"
    [ "aa bb"; "cc d…"; "ok" ]

let viewport_overflow_cannot_reclaim_padding_already_used_by_a_clamp () =
  case
    ~check:"3x1 X……; 3x2 X…B/C; 4x2 X YB/C"
    "col[row[text maxLines1[row gap1 justify end wrap[X,Y]], B], C]"
    []

let clamped_link_keeps_whole_graphemes_and_an_unlinked_marker () =
  case ~size:(3, 3)
    ~check:"measure (2,1); row OSC8(a) + …"
    "link https://example.com/[text maxLines1[a界\\nb]]" []

let empty_horizontal_box_keeps_its_flex_slot_and_separates_text_blocks () =
  case ~size:(9, 1)
    ~check:"row gap1 (+justify start) below; text block 9x3: A/B"
    "row[A, empty row box, B]" [ "A  B" ]

let box_defaults_to_a_column_and_uses_row_options_in_row_direction () =
  case ~size:(5, 4)
    ~check:
      "gap1 and col gap1 round-trip, rows ab//c; row wrap end \
       2x3: ab// ' c'; nested text snapshot x/ ab c/y; props \
       {}, vertical, col+justify, rowGap, gap -1 rejected"
    "box[a,b,null,text[c]]" [ "ab"; ""; "c" ]

let wrapped_code_keeps_a_leading_hyphen_with_the_hash () =
  case ~size:(8, 3)
    ~check:"joined/split/bold-split children identical"
    "code[detached-123456789abcdef]"
    [ "detached"; "-1234567"; "89abcdef" ]

let inline_code_wraps_at_spaces_then_graphemes_and_expands_tabs_on_each_line () =
  case
    ~check:
      "table: a\\tb 10->[a       b], 4->[a,,b]; ab cd\\tQ 5->\
       [ab,cd,,Q]; abcdefghij 5->[abcde,fghij], clipped 5x1 \
       abcd…; git --help 5->[git -,-help]; job-123 5->[job-,123]; \
       fix issue-#1234 10->[fix issue-,#1234]; sum = -(value) \
       7->[sum = -,(value)]; tmp-*[0-9] 5->[tmp-*,[0-9]]; \
       foo?bar 5->[foo?,bar]; ls|sha256sum 6->[ls|sha,256sum]; \
       \\\\server\\share 8->[\\\\server,\\share]; foo/bar \
       5->[foo/b,ar]; /usr/lib/bin 6->[/usr/l,ib/bin]; --help \
       4->[--,help]; foo-bar 5->[foo-,bar]; e+acute two spaces \
       x 3->[e+acute,x]"
    "code[<literal>]" []

let inline_code_uses_its_own_foreground_background_and_weight_inside_styled_links () =
  case ~size:(6, 1)
    ~check:
      "row bg blue gap1; linked cols 0..4; theme highlight \
       (3,0,0) scope markup.raw.inline.markdown fg (6,0,0); \
       cells 0..4 Cyan/Yellow UNDERLINED; cell4 bg Blue; \
       cell5 Cyan/Yellow ITALIC; ANSI in code stripped"
    "row[bold[link https://example.com/check[code[ESC[31ma  bESC[0m]]], \
     text red italic[code[X]]]"
    [ "a  b X" ]

let rejects_invalid_gaps_and_elements () =
  case
    ~check:
      "gap/rowGap null,-1,1.5,9007199254740992,\"1\",[1] \
       rejected; inputs [], null true, type object, nested \
       array children, props null, row/col props {}, extra \
       prop, duplicate gap rejected"
    "{\"type\":\"row\",\"props\":{\"gap\":<gap>},\"children\":[]}" []

let deserialization_checks_limits_across_the_whole_tree () =
  case
    ~check:
      "257 null children ok; depth16 cycle text/bold/italic/\
       underline ok, +parent err; 255 empty leaves ok, 256 err; \
       界x5461 + x ok, +xx err; null padded to 64KiB ok = \
       UiTree(None), +1 space err; href 8192 ok, +1 err"
    "text[<children>]" []

let links_only_annotate_their_own_cells () =
  case ~size:(16, 1)
    ~check:
      "cell (0,0) 界; cell (3,0) contains PR URL; buffer snapshot"
    "row gap1[界, link https://example.com/pr/42[text[PR #42]]]"
    []

let exactly_fitting_halfwidth_voiced_katakana_is_visible () =
  case ~size:(2, 1) "\"ｶﾞ\"" [ "ｶﾞ" ]

let ellipsis_counts_toward_width_only_when_there_is_overflow () =
  case
    ~check:"widths 1/4/5 below; a界界 at 4: a界…"
    "row gap1[abcde, null]" [ "…"; "abc…"; "abcde" ]

let zero_width_fragments_do_not_style_the_ellipsis_or_add_row_gaps () =
  case
    ~check:
      "buffer equals expected lines: text x…; row gap1 x yz; \
       A + bold soft-hyphen BB -> A…; bold soft-hyphen + AB -> …"
    "text/row[row x, bold[combining acute], row yz]" []

let single_line_view_marks_vertical_overflow () =
  case ~size:(1, 1)
    ~check:"row gap0 text ESC[2J ok + x1024, ! at 4x1: ok …"
    "bold[soft-hyphen\\na]" [ "…" ]

let directly_constructed_text_keeps_a_bounded_utf8_prefix () =
  case
    ~check:
      "UiTree string x*(MAX_TEXT_BYTES-1) + 界tail prepared; \
       painted at MAX_TEXT_BYTES width = prefix"
    "x*(MAX_TEXT_BYTES-1)界tail" []

let text_and_row_share_the_color_contract () =
  case
    ~check:
      "colors red/white/#ab12f0/primary/accent/surface/\
       status-branch round-trip as row bg + text color bold \
       italic underline false; rejected weight semibold/object, \
       color object/#abcdef00/#+12345/#123/teal, underline \
       dotted; italic props {} rejected"
    "row bg <color>[text color <color>[ok]]" []

let inline_modifiers_and_row_surfaces_follow_the_tree () =
  case ~size:(12, 1)
    ~check:
      "buffer snapshot; clipped width 6 cell (5,0) … bg Blue"
    "row gap1 bg white[bold[italic[underline[a], text normal \
     no-italic cyan[b], c]], row gap1 bg blue[d,e], link f]"
    []

let hex_colors_use_the_terminal_palette_for_both_channels () =
  case ~size:(3, 1)
    ~check:
      "palette white/black; cells (fg #AB12f0,bg #1020F0), \
       (Reset,surface), (Reset,surface)"
    "row gap1 bg #1020F0[text #AB12f0[a], b]" []

let semantic_colors_follow_the_theme_and_terminal () =
  case
    ~check:
      "CHILD env CODEX_STATUSLINE_SEMANTIC_PALETTE_TEST \
       FORCE_COLOR=1 exact test snapshot semantic_statusline_\
       ansi16; parent white/black snapshot semantic_statusline_\
       truecolor; child success"
    "paint_semantic_samples" []

(* paint_semantic_samples: row bg surface, primary p, accent
   a, status-branch b + nested row bg status-branch i/d;
   dark/light/default themes over Yellow/Blue buffer 5x1. *)
let paint_semantic_samples () =
  case ~size:(5, 1)
    ~check:
      "dark bg black fg 220,221,222 accent 0,200,80 scope \
       entity.name.function 230; light bg white fg 1,2,3 \
       codex.accent alpha1 black, function 80,0,120"
    "row bg surface[primary p, accent a, status-branch b[row \
     bg status-branch[i, status-branch d]]]"
    []

let terminal_commands_are_sanitized_within_each_string () =
  case ~size:(40, 1)
    ~check:"linked cols 10..15 https://example.com/ready"
    "text[ESC[31mre CR d ESC[0m OSC8 label, ' ESC[31', link Ready]"
    [ "red label Ready" ]

let split_graphemes_use_the_first_style_and_require_unanimous_links () =
  case ~size:(20, 1)
    ~check:
      "cells: 0 R BOLD; 1 e+acute BOLD; 2 OSC8 👩‍💻 UNDERLINED; \
       4 👩‍💻 UNDERLINED unlinked (a/b mismatch); 6 U+0600+space \
       BOLD; 8 x plain; 9 OSC8 त UNDERLINED; 10 क्क+acute \
       UNDERLINED"
    "text[bold[row[R],e], italic[], acute, link a[👩], \
     link a[ZWJ💻], link a[👩], link b[ZWJ💻], bold[U+0600], \
     ' x', link a[तक्क], acute]"
    []

let collapsed_space_keeps_the_first_whitespace_owners_link () =
  case ~size:(10, 1)
    ~check:"linked cols 1..2 https://example.com/build"
    "text[a, link[tab], ESC[31m, '  b', link[space], row[' c '], ' d']"
    [ "a bcd" ]

(* painted_rows: render at bounds, rows to measure height,
   cell symbols by cell width, trailing spaces trimmed. *)
let painted_rows input = case input []

(* linked_columns: OSC8-wrap chars whose column is in range. *)
let linked_columns text lo hi href =
  (text, lo, hi, href)

let measures_viewport_sizes_in_cells () =
  case ~size:(4, 8)
    ~check:"measure (4,4); a界/next measure 3x1=(2,1) rows a…"
    "row gap1 wrap[text ab\\ncd, text 界界]" []

let row_gap_separates_wrapped_items_only () =
  case ~size:(3, 5)
    ~check:
      "gap1 wrap measure (2,4) snapshot ab/cd/blank/ef; \
       rowGap0 ab/cd/ef, 8x1 ab cd ef; box row gap0 rowGap2 \
       ab/cd/blank/blank/ef"
    "row[text ab cd, text ef]" []

let wrapped_gap_preserves_the_nested_row_background () =
  case ~size:(3, 3)
    ~check:"row1 bgs Blue,Blue,Reset"
    "row gap0[row gap1 wrap bg blue[ab,cd], text A\\nB\\nC]"
    [ "abA"; "  B"; "cdC" ]

let clipped_row_gaps_only_mark_overflow_when_content_is_hidden () =
  case ~size:(1, 2)
    ~check:
      "rowGap MAX_SAFE_INTEGER wrap; trailing spacer A/blank; \
       nested 1x1 A; col with Z A/…; last text B A/…"
    "row gap1 wrap[A, <last>]" []

let col_stacks_rows_after_wrapping_and_skips_absent_children () =
  case ~size:(20, 4)
    ~check:
      "measure (10,3) snapshot model main/blank/75% 1k; 7x5 \
       model/blank/main/blank/75% 1k; col gap MAX_SAFE_INTEGER \
       [a,b] 5x3 a/blank/…"
    "col gap1[null, row wrap[model,main], ' ', row[75%,1k], null]"
    []

let col_groups_bare_strings_and_counts_empty_elements_in_its_gaps () =
  case ~size:(10, 5)
    ~check:
      "framed snapshot || |LR| || || |end|; col[null,' ',null] \
       measure default"
    "col gap1[text[], L, null, R, col gap0[], text[end]]" []

let col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks () =
  case ~size:(8, 6)
    ~check:
      "middle ' \\t\\n': a/blank/b; text[]: a/blank/blank/b; \
       text[\\n]: a/blank/blank/blank/b; gap0 stacks: \
       [a,\\n,null,b]=a/b, [a,\\nb]=a/blank/b, bare a same"
    "col gap1[text a, <middle>, text b]" []

let col_interrupts_inline_flow_even_when_empty () =
  case ~size:(8, 4)
    ~check:
      "measure (2,4); BOLD at (0,1..4), plain (1,3); empty \
       col[null,''] rows x/yz"
    "text[x , bold[col gap0[text a, text b], y], z]"
    [ "x"; "a"; "b"; "yz" ]

let wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column () =
  case
    ~check:
      "empty col children [], [null], [text[]]; 3x3 a/blank/b; \
       8x2 a  b"
    "row gap1 wrap[a, col gap0[<empty>], b]" []

let col_inside_a_row_wraps_within_its_assigned_width () =
  case ~size:(7, 3)
    ~check:"clipped abc + col gap1[a,b] at 3x3: ab…/blank/  …"
    "row gap1[>, col gap0[text ab c, text xyz], !]"
    [ "> ab  !"; "  c"; "  xyz" ]

let whitespace_collapses_across_styled_leaves () =
  case ~size:(20, 2) ~check:"snapshot"
    "text['  build\\t', bold['  ready  '], '\\nnext']"
    [ "build ready"; "next" ]

let reads_named_row_layout_props () =
  case
    ~check:
      "wrap nowrap = absent; wrap wrap-reverse/null/object \
       rejected; explicit gap1 rowGap0 bg red wrap justify \
       start round-trips; justify right/space-between/null \
       rejected"
    "row[ok]" []

let between_keeps_statusline_groups_at_opposite_edges_when_resized () =
  case ~size:(20, 2)
    ~check:
      "measure (20,1); 13x2 界 git 75% 2k; 12x3 界 git/blank/75% 2k"
    "row gap1 between wrap[row[界,git], row[75%,2k]]"
    [ "界 git        75% 2k" ]

let center_and_end_align_each_wrapped_line_with_its_requested_gap () =
  case ~size:(8, 3)
    ~check:"center | 界 bb| || |  xyz|; end |   界 bb| || |     xyz|"
    "row gap1 wrap justify <j>[界,bb,xyz]" []

let end_alignment_uses_spare_padding_for_vertical_overflow () =
  case ~size:(8, 1)
    ~check:"measure = bounds; snapshot |     界…|; 8x3 rows below"
    "row gap1 end wrap[界, text 12345678]"
    [ "      界"; ""; "12345678" ]

let center_and_end_place_consecutive_strings_as_one_item () =
  case ~size:(10, 1)
    ~check:"center root '    LR' nested LR; end root 8sp+LR nested LR"
    "row gap1 justify <j>[L,null,R]" []

let aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text () =
  case
    ~check:
      "center/end; bare \\n measure default, text[\\n] (0,1); \
       abcdef 3x1 ab…; link PR 7x1 padded '  PR'/'     PR' \
       linked on PR"
    "row gap0 justify <j>[<child>]" []

let offscreen_blank_lines_count_toward_the_height_of_a_nested_row () =
  case
    ~check:"center/end; 5x1 …; 5x2 blank/…"
    "row gap0 wrap[row gap6 justify <j>[text[], text[\\n\\nB]], ok]"
    []

let nested_aligned_rows_leave_authored_blank_lines_unpainted () =
  case ~size:(8, 2)
    ~check:
      "center/end bg red; two text[\\n] measure (0,1); \
       A\\n\\n/B\\n\\n cell (0,0) bg Red, row1 all default"
    "row gap0 justify <j> bg red[row gap1[<children>]]" []

let start_and_between_keep_their_gaps_before_blank_children () =
  case ~size:(8, 1)
    ~check:
      "start blank width1 visible2; between 8/8; measure \
       (expected,1), red bg across expected cells"
    "row gap1 justify <j> bg red[text[first], text[\\n]]" []

let a_link_around_an_aligned_row_keeps_its_padding_unlinked () =
  case ~size:(8, 1)
    ~check:
      "center leading2, end leading5; padding space red \
       unmodified; row padding + linked P R cols 0..3"
    "link https://example.com/pr[row gap1 justify <j> bg red[P, text R]]"
    []

let between_distributes_indivisible_cells_on_each_wrapped_line () =
  case ~size:(8, 3)
    "row gap1 between wrap[a,b,c,longest]"
    [ "a   b  c"; ""; "longest" ]

let rows_group_adjacent_strings_with_or_without_explicit_justification () =
  case ~size:(12, 1)
    ~check:"gap1 and gap1+start identical"
    "row[L,null,R,text[end]]" [ "LR end" ]

let between_matches_web_for_root_and_nested_rows () =
  case ~size:(10, 1)
    ~check:
      "snapshot table: strings LR/LR; elements L        R/LR; \
       mixed LM       R/LMR; empty 9sp+R/R"
    "row gap0 between[<children>] and nested in row gap0" []

let between_rounds_each_fractional_position_to_the_nearest_cell () =
  case ~size:(14, 1) ~check:"snapshot"
    "row gap0 between[A,B,C,D,E,F]" [ "A  B C  D E  F" ]

let wrapped_link_offsets_follow_each_row_and_stop_before_clipping () =
  case
    ~check:
      "6x2 >12345 cols1..6 / ' 67' 1..3; 4x2 >12… 1..3 / \
       ' 67'; 6x1 >1234… 1..5"
    "row gap0[>, link https://example.com[row gap0 wrap[12345,67]]]"
    []

let styled_text_wraps_in_the_space_its_nowrap_row_assigns () =
  case ~size:(10, 4)
    ~check:"was linked 2..5, green linked 2..7"
    "row gap1[>, text[bui, bold[ld ], link was green], !]"
    [ "> build  !"; "  was"; "  green" ]

let shrinking_a_hyphenated_word_reserves_the_siblings_column () =
  case ~size:(6, 2) ~check:"gap1 and gap1+between"
    "row[aa-bb, text !]" [ "aa-  !"; "bb" ]

let wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together () =
  case
    ~check:
      "width21 one row linked 14..21; width20 gpt-5/blank/\
       a1b2c3d PR NBSP #123 linked 8..15; width12 clipped \
       … linked 8..11"
    "row gap1 wrap[gpt-5, row gap1[a1b2c3d, link PR\\u{a0}#123]]"
    []

let authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links () =
  case ~size:(8, 4)
    ~check:
      "row3 PR #42 each OSC8 linked; buffer snapshot OSC8 \
       stripped; cell (6,3) …"
    "text['  ready  \\t', bold['  now'], CR, \\n\\n, \
     link[PR \\t, #42 BEL], \\nmore]"
    []

let earlier_sibling_grows_after_reserving_the_later_siblings_minimum () =
  case ~size:(10, 3)
    "row gap0[text aaa a bb, text aaa a bb]"
    [ "aaa a  aaa"; "bb     a"; "       bb" ]

let width_fitting_respects_word_hyphens_across_styles () =
  case ~size:(2, 3)
    ~check:
      "(1-,2)->1-/2; (--,help)->-…; (a soft-hyphen,bc)->a…; \
       (中,文)->中/文"
    "text[bold[<prefix>], <suffix>]" []

let blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling () =
  case
    ~check:
      "(\\n,gap0,w2)->界; (\\n\\n,0,2)->界/blank; (\\n\\n,1,3)->' 界'/blank"
    "row end[row end[text <blank>], 界]" []

let clamped_word_shrinks_to_keep_its_sibling_visible () =
  case
    ~check:"8x1 abcde… !; 3x1 … !; 1x1 …"
    "row gap1[text maxLines1[abcdefghij], !]" []

let blank_clamp_keeps_its_sibling_end_aligned_without_a_marker () =
  case ~check:"5x1 '   ok'; 2x1 ok"
    "row gap0 end[text maxLines1[\\n\\n], ok]" []

let clamped_blank_text_keeps_its_height_in_a_zero_width_slot () =
  case ~size:(1, 3) "row gap0[text maxLines2[\\n\\n\\n], A]"
    [ "A"; "" ]

let spacer_only_wrapping_row_stays_in_its_zero_width_slot () =
  case ~size:(1, 1) ~check:"one or two spacers"
    "row gap0[row gap1 wrap[<spacers>], A]" [ "A" ]

let trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge () =
  case ~check:"4x1 ' 界…'; 4x2 '  界'/1234"
    "row gap1[row gap0 wrap end[界, text 1234], text[\\n]]" []

let blank_wrapped_band_keeps_spacer_padding_for_clipping () =
  case ~size:(4, 1)
    "row gap0 end[row gap1 wrap[spacer, text[\\n\\n], xx], 界]"
    [ " 界…" ]

let a_blank_nested_gap_retains_its_inline_code_surface () =
  case ~size:(2, 2)
    ~check:"theme highlight (3,0,0); col0 bg Yellow, col1 Reset both rows"
    "row gap0 end[code[row gap1[text[\\n\\n], text[\\n\\n]]], A]"
    []

let stretched_wrapped_band_fills_the_last_background_cell () =
  case ~size:(2, 6)
    ~check:"col0 bg Red, col1 Reset, all rows"
    "row gap0[row gap0 wrap bg red[A,spacer,B,spacer,C], 1..6 lines]"
    []

let a_blank_nested_gap_does_not_shift_text_when_clipped () =
  case ~check:"4x2 '  A'/blank; 4x1 '  A…'"
    "row gap0 end[A, row gap1[text[\\n\\n], text[\\n\\n]]]" []

let nested_row_background_fills_blank_lines_independently_of_siblings () =
  case ~size:(8, 4)
    ~check:
      "siblings S\\nT\\n\\nU and S\\n\\n\\nU; inner plain/end; \
       bg Red iff x in 3..6 else Reset; cell (7,1) T or space"
    "row gap1 end[row gap1 bg red[a\\n\\n\\nc, b\\n\\n\\nd], text sibling]"
    []

let inline_code_checks_theme_contrast_on_its_fill () =
  case ~size:(1, 1)
    ~check:
      "palette white/black; #ffffff -> (readable on white, \
       white); #03000000 -> (Reset,Reset)"
    "code[X]" []

let clipped_code_tab_styles_the_marker_only_when_it_paints_cells () =
  case
    ~check:"widths 4/5; last cell … with previous cell style"
    "row gap0[bold[abc], code[tab]]" []

let spacer_is_an_empty_leaf () =
  case ~size:(8, 3)
    ~check:
      "spacer and spacer children[] serialize {type:spacer}, \
       measure default; children [null]/[text], props minSize \
       rejected"
    "{\"type\":\"spacer\"}" []

let spacers_share_each_bands_spare_width_before_justification () =
  case ~size:(10, 3)
    ~check:
      "snapshot A    B   C; 7x3 A  B  C; 4x3 A  B/blank/'   C'; \
       row a b spacer 界/x 8x1 ab   界…"
    "box row gap1 wrap end[A,spacer,B,spacer,C]" []

let spacers_share_height_only_in_stretched_columns () =
  case
    ~check:
      "col alone 8x8 A/B/C; with 1..6 sibling 8x6 A1/' 2'/' 3'/\
       B4/' 5'/C6, 8x3 A1/' 2'/' 3…'; huge gap col A1/blank/…"
    "col gap0[A,spacer,B,spacer,C]" []

let spacer_paints_the_row_fill_through_its_allocated_width () =
  case ~size:(8, 1) ~check:"all cells bg Red"
    "row gap1 bg red[A, spacer]" []

let zero_width_spacer_keeps_vertical_overflow_safe () =
  case ~check:"2x1 …; 3x1 界…"
    "row gap0[spacer, 界\\nx, spacer]" []

let stretch_reaches_columns_through_nested_row_bands () =
  case ~size:(2, 6)
    "row gap0[row wrap[col A/spacer/B, same], 1..6]"
    [ "A1"; " 2"; "B3"; "A4"; " 5"; "B6" ]

let wrapped_spacer_bands_share_a_taller_siblings_height () =
  case ~size:(2, 6)
    "row gap0[row wrap[A,spacer,B,spacer,C], 1..6]"
    [ "A1"; " 2"; "B3"; " 4"; "C5"; " 6" ]

let spacer_keeps_ordinary_gaps_on_authored_blank_lines () =
  case ~size:(8, 3) ~check:"cell (4,1) bg Red"
    "row gap1 bg red[A\\n\\nB, spacer, C\\n\\nD]" []

let badge_is_one_sanitized_inline_box () =
  case ~size:(6, 3)
    ~check:
      "snapshot A ok B; 4x3 A/' ok'/B; code badge 7x1 a a b c; \
       empty badge row 3x1 '  X'"
    "text[A, badge[' ESC[31mokESC[0m \\t \\n'], B]" []

let badge_labels_count_toward_tree_limits () =
  case
    ~check:
      "badge children [], [a,b], [null], [a*(MAX_TEXT_BYTES+1)] \
       rejected; badge ok under 15 bold ok, 16 err; 128 badges \
       in text err"
    "badge[<children>]" []

let semantic_badge_paints_its_gutters_and_keeps_the_surrounding_style () =
  case ~size:(6, 1)
    ~check:
      "palette white/black; colors secondary/info/success/\
       warning/danger distinct styles, cells 1..5 badge style, \
       A/B style equal, fg<>bg"
    "bold[A, badge color <c>[ok], B]" []

let linked_and_plain_badges_share_colors_but_keep_distinct_underlines () =
  case ~size:(8, 1)
    ~check:
      "both orders; linked/plain fg+bg equal, linked \
       UNDERLINED, plain not"
    "text[link[badge ok], badge ok]" []

let badge_uses_a_measurable_surface_for_its_fill () =
  case ~size:(3, 1)
    ~check:
      "theme fg #cdd6f4 bg #1e1e2e; palette surface #101010 / \
       none #1e1e2e; secondary white=surface=none, white<>#c0c0c0; \
       success on #008000 = (Green,Reset); no theme bg + no \
       palette secondary white = (Reset,Reset)"
    "badge color <role>[X] in row bg <bg>" []

let badge_text_and_fill_follow_theme_changes_on_the_painted_surface () =
  case ~size:(3, 1)
    ~check:
      "palette black/white, row bg #101010; roles secondary \
       (fg), info codex.accent, success markup.inserted.diff, \
       warning markup.changed.diff, danger markup.deleted; \
       conventional #ffcc88 then codex.<role> #88ccff override; \
       cell fg rgb, bg blend(color,(16,16,16),0.15)"
    "row bg #101010[badge color <role>[X]]" []

let clamped_text_reserves_room_for_a_whole_trailing_badge () =
  case
    ~check:"5x1 A…; 6x1 A ok B; badge A CR B 8x1 ' A B'"
    "text maxLines1[A, badge[ok], B]" []

let clipped_badge_accounts_for_previous_row_children () =
  case
    ~check:
      "row A+badge width5 A…; centered badge width6 '  ok …'; \
       footer col and clamped text agree"
    "col[<line>, B]" []

let clipping_only_the_badge_gutter_keeps_the_whole_label () =
  case
    ~check:"badge 界 3x1 ' 界'; row A+badge 4x1 A 界, 3x1 A…"
    "badge[界]" []

let list_markers_hang_beside_wrapped_and_composed_items () =
  case ~size:(8, 3)
    ~check:
      "default ' • first'/' • run'/'   tests'; number 1./2.; \
       none first/run/tests"
    "list[first, list-item[run , bold[tests]]]" []

let nested_lists_restart_numbering_and_keep_their_indent () =
  case ~size:(10, 4)
    "list number[list-item[outer, list number[abcdef]], next]"
    [ "1. outer"; "   1. abcd"; "      ef"; "2. next" ]

let list_rejects_unknown_markers_and_counts_nested_items () =
  case
    ~check:"marker check rejected; 128 list-items rejected"
    "list marker check[]" []

let list_item_fills_the_remaining_width_with_one_indent_per_line () =
  case ~size:(9, 2) ~check:"snapshot"
    "list[row between[text a\\nb, text c\\nd]]"
    [ " • a    c"; "   b    d" ]

let lists_reserve_space_for_indivisible_labels_beside_wrapping_siblings () =
  case
    ~check:
      "bullet width10 abc •  ok/d; none width7 abc ok/d; \
       abc + list[abcd] 8x2 abc • ab / '      cd'"
    "row gap0[abc d, list marker <m>[badge ok]]" []

let descendant_items_use_the_nearest_lists_marker_lane_and_counter () =
  case ~size:(10, 5)
    "list number[list-item[A, bold[list-item[B]], list none[list-item[C]], list-item[D]], E]"
    [ "1. A"; "2. B"; "   C"; "3. D"; "4. E" ]

let list_color_resets_to_prose_and_accepts_local_overrides () =
  case ~size:(4, 3)
    ~check:"fg at (0,0)(0,1)(3,1)(0,2)(3,2) = Red,Reset,Reset,Reset,Red"
    "text red[A, list number[B, text red[C]]]" []

let nested_list_markers_use_the_free_space_before_each_label () =
  case ~size:(8, 3)
    ~check:
      "number gap3: 1. A/2. B3. C/4. D; bullet gap2: \
       ' • A'/' • B• C'/' • D'; number gap0 L/spacer/R: \
       1. A/'   L2. R'/3. D"
    "list[list-item[A, col[row gap<g>[<items>]]], D]" []

let list_in_code_uses_prose_on_the_surrounding_surface () =
  case ~size:(4, 2)
    ~check:"styles (0,1)=(3,1)=(0,0)"
    "code[text primary[X], list number[Y]]" []

let clipped_list_keeps_a_lone_badge_after_its_marker () =
  case ~size:(7, 1) "list number[badge[ok], next]" [ "1.  ok…" ]

let list_markers_preserve_the_surface_under_each_cell () =
  case ~size:(8, 2)
    ~check:
      "row and flex-wrapped row; rows below; row1 bg Reset \
       x<3 else Red"
    "list number[list-item[A, col[row gap3 bg red[item B, item C]]]]"
    [ "1. A"; "2. B3. C" ]

let icon_and_badge_compositions_wrap_as_units () =
  case
    ~check:
      "icons circle/empty-circle/circle-dashed/arrows 7x1 \
       ●○◌↑↓←→; AB+code icon 4x2 AB/</>; AB+arrow-right 3x1 \
       AB→; badge icon ' →', icon+ok ' → ok', ok+icon ' ok →'"
    "text[<icons>]" []

let icons_require_a_supported_name_and_empty_children () =
  case
    ~check:
      "rejected: props array, terminal/spinner/x-circle, \
       check with children, name object; also inside badge; \
       badge check+ok x85 ok, x86 err"
    "icon[<props>]" []

let ellipsis_never_splits_a_multi_cell_icon () =
  case
    ~check:
      "maxLines1 and plain: A+code+B 4x1 A…, 5x1 A</>B; \
       clamp code+B 3x1 …; badge A+code 5x1 ' A …', 6x1 ' A </>'"
    "text[A, icon code inline, B]" []

let element_props_reject_positional_arrays () =
  case
    ~check:
      "text [], link [url], row [1,red,wrap,start], col [1], \
       box [1]/[row,1]/[col,1], list [number], badge [success] \
       all rejected"
    "{\"type\":<kind>,\"props\":<array>,\"children\":[ok]}" []

let elements_reject_positional_arrays_at_every_depth () =
  case
    ~check:
      "[bold,[ready]], nested [italic,[ready]], badge with \
       [icon,{name:check},[]], bare icon array rejected"
    "<positional element>" []

let object_decoding_preserves_duplicate_field_errors () =
  case
    ~check:"duplicate gap and duplicate children rejected"
    "{\"type\":\"row\",\"props\":{\"gap\":0,\"gap\":1},\"children\":[]}"
    []

let nested_spacer_rows_share_intrinsic_height_measurements () =
  case ~size:(20, 3)
    ~check:
      "depth 1..16; height 2; counted_layout visits <= 6*depth+4"
    "row gap0[<nested>, spacer] around first\\nsecond" []

let cold_layout_of_nested_clamps_has_bounded_work_at_every_supported_depth () =
  case ~size:(4, 3)
    ~check:"depth 1..16; height 1; visits <= depth*4+2"
    "text maxLines1 nested around xx yy zz" []

let all_cases =
  [ ui_extensions_reference_matches_renderer ();
    elements_round_trip_and_require_explicit_row_spacing ();
    code_accepts_inline_children_and_counts_them_toward_tree_limits ();
    inline_code_preserves_literal_spacing_and_wraps_in_the_text_flow ();
    prose_before_code_can_wrap_before_a_preserved_space ();
    punctuation_can_wrap_at_the_start_of_a_code_span ();
    literal_space_between_sibling_code_spans_can_start_a_line ();
    prose_after_code_keeps_one_separator_until_the_line_wraps ();
    inline_code_keeps_spaces_and_wraps_across_styled_arguments ();
    inline_code_uses_the_subdued_fallback_for_translucent_highlights ();
    preserved_text_keeps_spacing_across_inline_styles_and_wraps ();
    clamping_text_reserves_space_for_following_fields ();
    viewport_overflow_cannot_reclaim_padding_already_used_by_a_clamp ();
    clamped_link_keeps_whole_graphemes_and_an_unlinked_marker ();
    empty_horizontal_box_keeps_its_flex_slot_and_separates_text_blocks ();
    box_defaults_to_a_column_and_uses_row_options_in_row_direction ();
    wrapped_code_keeps_a_leading_hyphen_with_the_hash ();
    inline_code_wraps_at_spaces_then_graphemes_and_expands_tabs_on_each_line ();
    inline_code_uses_its_own_foreground_background_and_weight_inside_styled_links ();
    rejects_invalid_gaps_and_elements ();
    deserialization_checks_limits_across_the_whole_tree ();
    links_only_annotate_their_own_cells ();
    exactly_fitting_halfwidth_voiced_katakana_is_visible ();
    ellipsis_counts_toward_width_only_when_there_is_overflow ();
    zero_width_fragments_do_not_style_the_ellipsis_or_add_row_gaps ();
    single_line_view_marks_vertical_overflow ();
    directly_constructed_text_keeps_a_bounded_utf8_prefix ();
    text_and_row_share_the_color_contract ();
    inline_modifiers_and_row_surfaces_follow_the_tree ();
    hex_colors_use_the_terminal_palette_for_both_channels ();
    semantic_colors_follow_the_theme_and_terminal ();
    paint_semantic_samples ();
    terminal_commands_are_sanitized_within_each_string ();
    split_graphemes_use_the_first_style_and_require_unanimous_links ();
    collapsed_space_keeps_the_first_whitespace_owners_link ();
    measures_viewport_sizes_in_cells ();
    row_gap_separates_wrapped_items_only ();
    wrapped_gap_preserves_the_nested_row_background ();
    clipped_row_gaps_only_mark_overflow_when_content_is_hidden ();
    col_stacks_rows_after_wrapping_and_skips_absent_children ();
    col_groups_bare_strings_and_counts_empty_elements_in_its_gaps ();
    col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks ();
    col_interrupts_inline_flow_even_when_empty ();
    wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column ();
    col_inside_a_row_wraps_within_its_assigned_width ();
    whitespace_collapses_across_styled_leaves ();
    reads_named_row_layout_props ();
    between_keeps_statusline_groups_at_opposite_edges_when_resized ();
    center_and_end_align_each_wrapped_line_with_its_requested_gap ();
    end_alignment_uses_spare_padding_for_vertical_overflow ();
    center_and_end_place_consecutive_strings_as_one_item ();
    aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text ();
    offscreen_blank_lines_count_toward_the_height_of_a_nested_row ();
    nested_aligned_rows_leave_authored_blank_lines_unpainted ();
    start_and_between_keep_their_gaps_before_blank_children ();
    a_link_around_an_aligned_row_keeps_its_padding_unlinked ();
    between_distributes_indivisible_cells_on_each_wrapped_line ();
    rows_group_adjacent_strings_with_or_without_explicit_justification ();
    between_matches_web_for_root_and_nested_rows ();
    between_rounds_each_fractional_position_to_the_nearest_cell ();
    wrapped_link_offsets_follow_each_row_and_stop_before_clipping ();
    styled_text_wraps_in_the_space_its_nowrap_row_assigns ();
    shrinking_a_hyphenated_word_reserves_the_siblings_column ();
    wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together ();
    authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links ();
    earlier_sibling_grows_after_reserving_the_later_siblings_minimum ();
    width_fitting_respects_word_hyphens_across_styles ();
    blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling ();
    clamped_word_shrinks_to_keep_its_sibling_visible ();
    blank_clamp_keeps_its_sibling_end_aligned_without_a_marker ();
    clamped_blank_text_keeps_its_height_in_a_zero_width_slot ();
    spacer_only_wrapping_row_stays_in_its_zero_width_slot ();
    trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge ();
    blank_wrapped_band_keeps_spacer_padding_for_clipping ();
    a_blank_nested_gap_retains_its_inline_code_surface ();
    stretched_wrapped_band_fills_the_last_background_cell ();
    a_blank_nested_gap_does_not_shift_text_when_clipped ();
    nested_row_background_fills_blank_lines_independently_of_siblings ();
    inline_code_checks_theme_contrast_on_its_fill ();
    clipped_code_tab_styles_the_marker_only_when_it_paints_cells ();
    spacer_is_an_empty_leaf ();
    spacers_share_each_bands_spare_width_before_justification ();
    spacers_share_height_only_in_stretched_columns ();
    spacer_paints_the_row_fill_through_its_allocated_width ();
    zero_width_spacer_keeps_vertical_overflow_safe ();
    stretch_reaches_columns_through_nested_row_bands ();
    wrapped_spacer_bands_share_a_taller_siblings_height ();
    spacer_keeps_ordinary_gaps_on_authored_blank_lines ();
    badge_is_one_sanitized_inline_box ();
    badge_labels_count_toward_tree_limits ();
    semantic_badge_paints_its_gutters_and_keeps_the_surrounding_style ();
    linked_and_plain_badges_share_colors_but_keep_distinct_underlines ();
    badge_uses_a_measurable_surface_for_its_fill ();
    badge_text_and_fill_follow_theme_changes_on_the_painted_surface ();
    clamped_text_reserves_room_for_a_whole_trailing_badge ();
    clipped_badge_accounts_for_previous_row_children ();
    clipping_only_the_badge_gutter_keeps_the_whole_label ();
    list_markers_hang_beside_wrapped_and_composed_items ();
    nested_lists_restart_numbering_and_keep_their_indent ();
    list_rejects_unknown_markers_and_counts_nested_items ();
    list_item_fills_the_remaining_width_with_one_indent_per_line ();
    lists_reserve_space_for_indivisible_labels_beside_wrapping_siblings ();
    descendant_items_use_the_nearest_lists_marker_lane_and_counter ();
    list_color_resets_to_prose_and_accepts_local_overrides ();
    nested_list_markers_use_the_free_space_before_each_label ();
    list_in_code_uses_prose_on_the_surrounding_surface ();
    clipped_list_keeps_a_lone_badge_after_its_marker ();
    list_markers_preserve_the_surface_under_each_cell ();
    icon_and_badge_compositions_wrap_as_units ();
    icons_require_a_supported_name_and_empty_children ();
    ellipsis_never_splits_a_multi_cell_icon ();
    element_props_reject_positional_arrays ();
    elements_reject_positional_arrays_at_every_depth ();
    object_decoding_preserves_duplicate_field_errors ();
    nested_spacer_rows_share_intrinsic_height_measurements ();
    cold_layout_of_nested_clamps_has_bounded_work_at_every_supported_depth () ]
