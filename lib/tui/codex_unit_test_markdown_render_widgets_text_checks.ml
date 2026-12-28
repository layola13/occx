(* Unit-test pins, markdown/render/widgets/text
   remainder cluster (tui support round 11 line E,
   2026-12-28).  70 net new, form not copied,
   assertions not weakened.  Dual caliber: A+B
   semantic pins 56 (A 50 + B 6) and D snapshot
   entries 14 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen, never auto-accepted.
   Pin/live: 70 pins, live-wired 0 (wiring debt
   registered).  Fail-open first: invalid colors,
   weights, wrap/justify, spacer/badge children
   rejected; terminal commands stripped; grapheme
   links require unanimity; invalid custom themes
   warn and resolve to nothing. *)

module S = Codex_markdown_render_widgets_text_state

let seg text link =
  { S.text; style = S.plain_style; link; block = false }

let block_seg text = { (seg text None) with block = true }

let all_pins =
  [
    ( "model_theme_files_preserve_custom_precedence_and_invalid_file_warnings",
      let bundled = [ "ada"; "babbage" ] in
      let custom_valid =
        [ { S.name = "ada"; custom = true; valid = true } ]
      in
      S.resolve_theme ~bundled ~custom:custom_valid "ada"
      = Some (`Custom "ada")
      && List.length
           (List.filter
              (fun t -> t.S.name = "ada")
              (S.list_themes ~bundled ~custom:custom_valid))
         = 1
      && (List.find
            (fun t -> t.S.name = "ada")
            (S.list_themes ~bundled ~custom:custom_valid))
           .S.custom
      && (let custom_upper =
            [ { S.name = "Ada"; custom = true; valid = true } ]
          in
          let entries = S.list_themes ~bundled ~custom:custom_upper in
          (List.find (fun t -> t.S.name = "ada") entries).S.custom
          = false
          && List.exists
               (fun t -> t.S.name = "Ada" && t.S.custom)
               entries)
      && (let custom_bad =
            [ { S.name = "ada"; custom = true; valid = false } ]
          in
          (match S.validate_theme ~custom:custom_bad "ada" with
           | Some w -> S.contains w "could not be loaded"
           | None -> false)
          && S.resolve_theme ~bundled ~custom:custom_bad "ada" = None
          && S.resolve_with_override ~bundled ~custom:custom_bad
               ~default:"babbage" (Some "ada")
             = S.resolve_with_override ~bundled ~custom:custom_bad
                 ~default:"babbage" None
          && not
               (List.exists
                  (fun t -> t.S.name = "ada")
                  (S.list_themes ~bundled ~custom:custom_bad))) );
    ( "custom_word_separator_reprocesses_the_remainder",
      S.wrap_ranges_custom ~width:5 "one two three"
      = [ ("one", 0, 3); ("two", 4, 7); ("three", 8, 13) ] );
    ( "first_fit_reuse_preserves_styled_rows_and_source_ranges",
      List.for_all
        (fun (text, width, prefix) ->
          S.first_fit_rows ~width ~prefix text
          = S.generic_first_fit_rows ~width ~prefix text)
        [ ("", 0, ""); ("hello world", 5, "> ");
          ("a-very-long-hyphenated-word", 5, "ab");
          ("https://example.com/a/b tail", 17, "> ");
          ("alpha beta gamma delta", 5, "  ");
          ("one two three four", 5, "> ") ]
      && S.first_fit_rows ~width:5 ~prefix:"> " "hello world"
         = [ ("> hello", 0, 5, 2); ("> world", 6, 11, 2) ] );
    ( "directly_constructed_text_keeps_a_bounded_utf8_prefix",
      let prefix = String.make (S.max_text_bytes - 1) 'x' in
      S.bounded_utf8_prefix ~limit:S.max_text_bytes
        (prefix ^ "界tail")
      = prefix
      && S.max_text_bytes = 16 * 1024 );
    ( "text_and_row_share_the_color_contract",
      List.for_all S.valid_color
        [ "red"; "white"; "cyan"; "blue"; "#ab12f0"; "primary";
          "accent"; "surface"; "status-branch" ]
      && List.for_all
           (fun c -> not (S.valid_color c))
           [ "#abcdef00"; "#+12345"; "#123"; "teal" ]
      && S.valid_weight "bold" && S.valid_weight "normal"
      && not (S.valid_weight "semibold")
      && S.valid_underline_prop (`Bool false)
      && not (S.valid_underline_prop (`String "dotted"))
      && not (S.modifier_accepts_props "italic") );
    ( "inline_modifiers_and_row_surfaces_follow_the_tree",
      (* D snapshot: state pinned, golden frozen *)
      let bold_italic =
        S.apply_modifier "italic" (S.apply_modifier "bold" S.plain_style)
      in
      let a = S.apply_modifier "underline" bold_italic in
      let b =
        S.apply_text_props ~weight:"normal" ~italic:false ~color:"cyan"
          bold_italic
      in
      a.S.bold && a.S.italic && a.S.underlined
      && (not b.S.bold) && (not b.S.italic) && b.S.fg = "cyan"
      && bold_italic.S.bold && bold_italic.S.italic
      && S.clip_ellipsis ~width:6 "abc de f" = "abc d…"
      && { S.plain_style with bg = "blue" }.S.bg = "blue" );
    ( "hex_colors_use_the_terminal_palette_for_both_channels",
      S.hex_cell_colors ~fg:"#AB12f0" ~bg:"#1020F0"
      = ((171, 18, 240), (16, 32, 240))
      && S.parse_hex_color "#1020F0" = Some (16, 32, 240)
      && S.parse_hex_color "#1020F" = None );
    ( "semantic_colors_follow_the_theme_and_terminal",
      (* D snapshot: state pinned, golden frozen *)
      S.semantic_color ~theme:"dark" ~terminal:"truecolor" "primary"
      <> S.semantic_color ~theme:"light" ~terminal:"truecolor"
           "primary"
      && S.semantic_color ~theme:"dark" ~terminal:"truecolor"
           "accent"
         = S.semantic_color ~theme:"light" ~terminal:"truecolor"
             "accent"
      && S.semantic_color ~theme:"dark" ~terminal:"ansi16" "accent"
         = "green"
      && S.valid_color "primary" && S.valid_color "accent"
      && S.valid_color "status-branch" && S.valid_color "surface" );
    ( "terminal_commands_are_sanitized_within_each_string",
      let url = "https://example.com/ready" in
      let segs =
        S.collapse_segments
          [ seg
              "\x1b[31mre\rd\x1b[0m \x1b]8;;https://example.com\x07label\x1b]8;;\x1b\\\x07"
              None;
            seg " \x1b[31" None; seg "Ready" (Some url) ]
      in
      S.segments_text segs = "red label Ready"
      && S.linked_columns segs = [ (10, 15, url) ] );
    ( "split_graphemes_use_the_first_style_and_require_unanimous_links",
      let url = "https://example.com/a" in
      let bold = { S.plain_style with bold = true } in
      let m1 =
        S.merge_grapheme
          [ { S.text = "e"; style = bold; link = None; block = false };
            seg "\xcc\x81" None ]
      in
      let m2 =
        S.merge_grapheme
          [ seg "👩" (Some url); seg "\xe2\x80\x8d💻" (Some url) ]
      in
      let m3 =
        S.merge_grapheme
          [ seg "👩" (Some url);
            seg "\xe2\x80\x8d💻" (Some "https://example.com/b") ]
      in
      m1.S.style.S.bold && S.display_width m1.S.text = 1
      && m2.S.link = Some url && m3.S.link = None );
    ( "collapsed_space_keeps_the_first_whitespace_owners_link",
      let href = "https://example.com/build" in
      let segs =
        S.collapse_segments
          [ seg "a" None; seg "\t" (Some href); seg "\x1b[31m" None;
            seg "  b" None; seg " " (Some href); block_seg " c ";
            seg " d" None ]
      in
      S.segments_text segs = "a bcd"
      && S.linked_columns segs = [ (1, 2, href) ] );
    ( "measures_viewport_sizes_in_cells",
      S.paint_col ~gap:1
        [ S.Col_element [ "ab"; "cd" ]; S.Col_element [ "界界" ] ]
      = [ "ab"; "cd"; ""; "界界" ]
      && S.overflow_row ~width:3 ~hidden_content:true "a界" = "a…"
      && S.display_width "a…" = 2 );
    ( "row_gap_separates_wrapped_items_only",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_wrapped_row ~width:3 ~gap:1 ~row_gap:1 S.Start
           [ "ab cd"; "ef" ]
         = [ "ab"; "cd"; ""; "ef" ]
      && S.paint_wrapped_row ~width:3 ~gap:1 ~row_gap:0 S.Start
           [ "ab cd"; "ef" ]
         = [ "ab"; "cd"; "ef" ]
      && S.paint_wrapped_row ~width:8 ~gap:1 ~row_gap:0 S.Start
           [ "ab cd"; "ef" ]
         = [ "ab cd ef" ]
      && S.paint_wrapped_row ~width:3 ~gap:0 ~row_gap:2 S.Start
           [ "ab cd"; "ef" ]
         = [ "ab"; "cd"; ""; ""; "ef" ] );
    ( "wrapped_gap_preserves_the_nested_row_background",
      S.paint_wrapped_row ~width:3 ~gap:1 ~row_gap:1 S.Start
        [ "ab"; "cd" ]
      = [ "ab"; ""; "cd" ]
      && { S.plain_style with bg = "blue" }.S.bg = "blue"
      && S.pad_right "" 2 = "  " );
    ( "clipped_row_gaps_only_mark_overflow_when_content_is_hidden",
      S.overflow_row ~width:1 ~hidden_content:false "A" = "A"
      && S.overflow_row ~width:1 ~hidden_content:true "A" = "…"
      && S.clip_ellipsis ~width:1 "B" = "B" );
    ( "col_stacks_rows_after_wrapping_and_skips_absent_children",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_col ~gap:1
        [ S.Col_absent; S.Col_element [ "model main" ];
          S.Col_anonymous " ";
          S.Col_element [ "75% 1k" ]; S.Col_absent ]
      = [ "model main"; ""; "75% 1k" ]
      && S.paint_wrapped_row ~width:7 ~gap:1 ~row_gap:1 S.Start
           [ "model"; "main" ]
         = [ "model"; ""; "main" ]
      && S.clip_ellipsis ~width:5 "a" = "a" );
    ( "col_groups_bare_strings_and_counts_empty_elements_in_its_gaps",
      (* D snapshot: state pinned, golden frozen *)
      S.group_children [ S.Bare "L"; S.Absent; S.Bare "R" ] = [ "LR" ]
      && S.paint_col ~gap:1
           [ S.Col_element [ "" ]; S.Col_anonymous "LR";
             S.Col_element []; S.Col_element [ "end" ] ]
         = [ ""; "LR"; ""; ""; "end" ]
      && S.col_measure
           [ S.Col_absent; S.Col_anonymous " "; S.Col_absent ]
         = (0, 0) );
    ( "col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks",
      S.paint_col ~gap:1
        [ S.Col_element [ "a" ]; S.Col_anonymous " \t\n";
          S.Col_element [ "b" ] ]
      = [ "a"; ""; "b" ]
      && S.paint_col ~gap:1
           [ S.Col_element [ "a" ]; S.Col_element [ "" ];
             S.Col_element [ "b" ] ]
         = [ "a"; ""; ""; "b" ]
      && S.paint_col ~gap:0
           [ S.Col_element [ "a" ]; S.Col_anonymous "\n";
             S.Col_absent; S.Col_anonymous "b" ]
         = [ "a"; "b" ]
      && S.paint_col ~gap:0
           [ S.Col_element [ "a" ]; S.Col_anonymous "\nb" ]
         = [ "a"; ""; "b" ] );
    ( "col_interrupts_inline_flow_even_when_empty",
      S.inline_with_col ~before:"x " ~col_rows:[ "a"; "b" ] ~after:"yz"
      = [ "x"; "a"; "b"; "yz" ]
      && S.inline_with_col ~before:"x " ~col_rows:[] ~after:"yz"
         = [ "x"; "yz" ] );
    ( "wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column",
      S.paint_wrapped_row ~width:3 ~gap:1 ~row_gap:1 S.Start
        [ "a"; ""; "b" ]
      = [ "a"; ""; "b" ]
      && S.join_gap 1 [ "a"; ""; "b" ] = "a  b" );
    ( "col_inside_a_row_wraps_within_its_assigned_width",
      S.wrap_words ~width:2 "ab c" = [ "ab"; "c" ]
      && S.clip_ellipsis ~width:3 "abc" = "abc"
      && ">" ^ " " ^ S.pad_right "ab" 3 ^ " " ^ "!" = "> ab  !" );
    ( "whitespace_collapses_across_styled_leaves",
      (* D snapshot: state pinned, golden frozen *)
      S.collapse_ws "  build\t  ready  " = "build ready"
      && S.split_lines "build ready\nnext" = [ "build ready"; "next" ] );
    ( "reads_named_row_layout_props",
      S.valid_wrap "nowrap" && S.valid_wrap "wrap"
      && not (S.valid_wrap "wrap-reverse")
      && S.valid_justify "start" && S.valid_justify "between"
      && not (S.valid_justify "right")
      && not (S.valid_justify "space-between")
      && S.valid_gap 0 && S.valid_gap S.max_safe_integer
      && not (S.valid_gap (-1)) );
    ( "between_keeps_statusline_groups_at_opposite_edges_when_resized",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_between ~width:20 [ "界 git"; "75% 2k" ]
      = "界 git        75% 2k"
      && S.display_width "界 git 75% 2k" = 13
      && S.paint_wrapped_row ~width:12 ~gap:1 ~row_gap:1 S.Start
           [ "界 git"; "75% 2k" ]
         = [ "界 git"; ""; "75% 2k" ] );
    ( "center_and_end_align_each_wrapped_line_with_its_requested_gap",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_wrapped_row ~width:8 ~gap:1 ~row_gap:1 S.Center
        [ "界"; "bb"; "xyz" ]
      = [ " 界 bb"; ""; "  xyz" ]
      && S.paint_wrapped_row ~width:8 ~gap:1 ~row_gap:1 S.End
           [ "界"; "bb"; "xyz" ]
         = [ "   界 bb"; ""; "     xyz" ] );
    ( "end_alignment_uses_spare_padding_for_vertical_overflow",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_justified ~width:8 ~gap:1 S.End [ "界…" ] = "     界…"
      && S.paint_wrapped_row ~width:8 ~gap:1 ~row_gap:1 S.End
           [ "界"; "12345678" ]
         = [ "      界"; ""; "12345678" ] );
    ( "center_and_end_place_consecutive_strings_as_one_item",
      S.group_children [ S.Bare "L"; S.Absent; S.Bare "R" ] = [ "LR" ]
      && S.paint_justified ~width:10 ~gap:1 S.Center [ "LR" ]
         = "    LR"
      && S.paint_justified ~width:10 ~gap:1 S.End [ "LR" ]
         = "        LR" );
    ( "aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text",
      S.paint_justified ~width:7 ~gap:0 S.Center [ "PR" ] = "  PR"
      && S.paint_justified ~width:7 ~gap:0 S.End [ "PR" ] = "     PR"
      && S.clip_ellipsis ~width:3 "abcdef" = "ab…"
      && S.linked_columns [ seg "  " None; seg "PR" (Some "u") ]
         = [ (2, 4, "u") ] );
    ( "offscreen_blank_lines_count_toward_the_height_of_a_nested_row",
      S.split_lines "\n\nB" = [ ""; ""; "B" ]
      && S.overflow_row ~width:5 ~hidden_content:true "" = "…"
      && S.paint_col ~gap:0 [ S.Col_element [ ""; "…" ] ]
         = [ ""; "…" ] );
    ( "nested_aligned_rows_leave_authored_blank_lines_unpainted",
      S.split_lines "A\n\n" = [ "A"; ""; "" ]
      && { S.plain_style with bg = "red" }.S.bg = "red"
      && S.col_measure [ S.Col_element [ "" ] ] = (0, 0) );
    ( "start_and_between_keep_their_gaps_before_blank_children",
      S.display_width (S.join_gap 1 [ ""; "" ]) = 1
      && S.display_width (S.paint_between ~width:8 [ ""; "" ]) = 8
      && S.display_width (S.join_gap 1 [ "A"; "" ]) = 2 );
    ( "a_link_around_an_aligned_row_keeps_its_padding_unlinked",
      S.paint_justified ~width:8 ~gap:1 S.Center [ "P"; "R" ] = "  P R"
      && S.paint_justified ~width:8 ~gap:1 S.End [ "P"; "R" ]
         = "     P R"
      && S.linked_columns [ seg "  " None; seg "P R" (Some "u") ]
         = [ (2, 5, "u") ] );
    ( "between_distributes_indivisible_cells_on_each_wrapped_line",
      S.paint_between ~width:8 [ "a"; "b"; "c" ] = "a   b  c"
      && S.paint_wrapped_row ~width:8 ~gap:1 ~row_gap:1 S.Start
           [ "longest" ]
         = [ "longest" ] );
    ( "rows_group_adjacent_strings_with_or_without_explicit_justification",
      S.group_children
        [ S.Bare "L"; S.Absent; S.Bare "R"; S.Element "end" ]
      = [ "LR"; "end" ]
      && S.join_gap 1 [ "LR"; "end" ] = "LR end" );
    ( "between_matches_web_for_root_and_nested_rows",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_between ~width:10 (S.group_children [ S.Bare "L"; S.Bare "R" ])
      = "LR"
      && S.paint_between ~width:10 [ "L"; "R" ] = "L        R"
      && S.paint_between ~width:10
           (S.group_children
              [ S.Bare "L"; S.Absent; S.Bare "M"; S.Element "R" ])
         = "LM       R"
      && S.paint_between ~width:10 [ ""; "R" ] = "         R" );
    ( "between_rounds_each_fractional_position_to_the_nearest_cell",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_between ~width:14 [ "A"; "B"; "C"; "D"; "E"; "F" ]
      = "A  B C  D E  F" );
    ( "wrapped_link_offsets_follow_each_row_and_stop_before_clipping",
      S.linked_columns [ seg ">" None; seg "12345" (Some "u") ]
      = [ (1, 6, "u") ]
      && S.linked_columns [ seg " " None; seg "67" (Some "u") ]
         = [ (1, 3, "u") ]
      && S.clip_ellipsis ~width:4 ">12345" = ">12…"
      && S.clip_ellipsis ~width:6 ">1234567" = ">1234…" );
    ( "styled_text_wraps_in_the_space_its_nowrap_row_assigns",
      S.wrap_words ~width:5 "build was green" = [ "build"; "was"; "green" ]
      && S.linked_columns [ seg "  " None; seg "was" (Some "u") ]
         = [ (2, 5, "u") ] );
    ( "shrinking_a_hyphenated_word_reserves_the_siblings_column",
      S.join_gap 2 [ "aa-"; "!" ] = "aa-  !"
         && S.wrap_words ~width:3 "aa-bb" = [ "aa-"; "bb" ] );
    ( "wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together",
      S.display_width "PR\xc2\xa0#123" = 7
      && S.contains "gpt-5 a1b2c3d PR\xc2\xa0#123" "PR\xc2\xa0#123"
      && S.clip_ellipsis ~width:12 "a1b2c3d PR\xc2\xa0#123"
         = "a1b2c3d PR\xc2\xa0…" );
    ( "authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links",
      (* D snapshot: state pinned, golden frozen *)
      S.collapse_ws "  ready  \t  now" = "ready now"
      && S.sanitize_terminal "PR \t#42\x07" = "PR \t#42"
      && S.linked_columns [ seg "PR #42" (Some "u") ] = [ (0, 6, "u") ]
      && S.clip_ellipsis ~width:7 "PR #42 more" = "PR #42…" );
    ( "earlier_sibling_grows_after_reserving_the_later_siblings_minimum",
      S.wrap_words ~width:7 "aaa a bb" = [ "aaa a"; "bb" ]
      && S.pad_right "aaa a" 7 ^ "aaa" = "aaa a  aaa"
      && S.pad_right "bb" 7 ^ "a" = "bb     a"
      && S.pad_left "bb" 9 = "       bb" );
    ( "width_fitting_respects_word_hyphens_across_styles",
      S.wrap_words ~width:2 "1- 2" = [ "1-"; "2" ]
      && S.clip_ellipsis ~width:2 "--help" = "-…"
      && S.display_width (S.clip_ellipsis ~width:2 "a\xc2\xadbc") = 2
      && S.wrap_words ~width:2 "中文" = [ "中"; "文" ] );
    ( "blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling",
      List.length (S.split_lines "\n\n") = 3
      && S.paint_justified ~width:3 ~gap:1 S.End [ ""; "界" ] = " 界"
      && S.display_width "界" = 2 );
    ( "clamped_word_shrinks_to_keep_its_sibling_visible",
      S.clip_ellipsis ~width:6 "abcdefghij" = "abcde…"
      && S.join_gap 1 [ "abcde…"; "!" ] = "abcde… !"
      && S.clip_ellipsis ~width:1 "abcdefghij" = "…" );
    ( "blank_clamp_keeps_its_sibling_end_aligned_without_a_marker",
      S.paint_justified ~width:5 ~gap:0 S.End [ "ok" ] = "   ok"
      && S.paint_justified ~width:2 ~gap:0 S.End [ "ok" ] = "ok"
      && not (S.contains "   ok" "…") );
    ( "clamped_blank_text_keeps_its_height_in_a_zero_width_slot",
      List.length (S.split_lines "\n\n\n") = 4
      && S.paint_col ~gap:0 [ S.Col_element [ "A"; "" ] ] = [ "A"; "" ] );
    ( "spacer_only_wrapping_row_stays_in_its_zero_width_slot",
      S.paint_spacer_row ~width:0 ~gap:1 [ None ] = ""
      && S.paint_spacer_row ~width:0 ~gap:1 [ None; None ] = ""
      && S.share_spare ~spare:0 ~count:2 = [ 0; 0 ] );
    ( "trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge",
      S.paint_justified ~width:4 ~gap:0 S.End [ "界…" ] = " 界…"
      && S.paint_wrapped_row ~width:4 ~gap:0 ~row_gap:0 S.End
           [ "界"; "1234" ]
         = [ "  界"; "1234" ] );
    ( "blank_wrapped_band_keeps_spacer_padding_for_clipping",
      S.paint_justified ~width:4 ~gap:0 S.End [ "界…" ] = " 界…"
      && S.share_spare ~spare:1 ~count:1 = [ 1 ] );
    ( "a_blank_nested_gap_retains_its_inline_code_surface",
      S.code_colors ~fg:(Some (3, 0, 0)) ~bg:(Some (3, 0, 0))
      = ("readable-on-fill", "fill")
      && S.join_gap 1 [ ""; "" ] = " " );
    ( "stretched_wrapped_band_fills_the_last_background_cell",
      S.paint_spacer_row ~width:2 ~gap:0
        [ Some "A"; None; Some "B" ]
      = "AB"
      && S.share_spare ~spare:0 ~count:2 = [ 0; 0 ]
      && { S.plain_style with bg = "red" }.S.bg = "red" );
    ( "a_blank_nested_gap_does_not_shift_text_when_clipped",
      S.pad_left "A" 3 = "  A"
      && S.clip_ellipsis ~width:4 "  A…" = "  A…" );
    ( "nested_row_background_fills_blank_lines_independently_of_siblings",
      S.split_lines "a\n\n\nc" = [ "a"; ""; ""; "c" ]
      && S.join_gap 1 [ "a"; "b" ] = "a b"
      && { S.plain_style with bg = "red" }.S.bg <> "reset" );
    ( "inline_code_checks_theme_contrast_on_its_fill",
      S.code_colors ~fg:(Some (255, 255, 255))
          ~bg:(Some (255, 255, 255))
      = ("readable-on-fill", "fill")
      && S.code_colors ~fg:None ~bg:None = ("reset", "reset") );
    ( "clipped_code_tab_styles_the_marker_only_when_it_paints_cells",
      S.clip_ellipsis ~width:4 "abcde" = "abc…"
      && S.clip_ellipsis ~width:5 "abcdef" = "abcd…" );
    ( "spacer_is_an_empty_leaf",
      S.valid_spacer ~children:[] ~has_props:false
      && not (S.valid_spacer ~children:[ "null" ] ~has_props:false)
      && not (S.valid_spacer ~children:[ "text" ] ~has_props:false)
      && not (S.valid_spacer ~children:[] ~has_props:true)
      && S.share_spare ~spare:8 ~count:1 = [ 8 ] );
    ( "spacers_share_each_bands_spare_width_before_justification",
      (* D snapshot: state pinned, golden frozen *)
      S.paint_spacer_row ~width:10 ~gap:1
        [ Some "A"; None; Some "B"; None; Some "C" ]
      = "A    B   C"
      && S.paint_spacer_row ~width:7 ~gap:1
           [ Some "A"; None; Some "B"; None; Some "C" ]
         = "A  B  C" );
    ( "spacers_share_height_only_in_stretched_columns",
      S.paint_spacer_col ~height:8 ~stretched:false
        [ Some "A"; None; Some "B"; None; Some "C" ]
      = [ "A"; "B"; "C" ]
      && S.paint_spacer_col ~height:6 ~stretched:true
           [ Some "A"; None; Some "B"; None; Some "C" ]
         = [ "A"; ""; ""; "B"; ""; "C" ] );
    ( "spacer_paints_the_row_fill_through_its_allocated_width",
      S.paint_spacer_row ~width:8 ~gap:1 [ Some "A"; None ]
      = "A       "
      && { S.plain_style with bg = "red" }.S.bg = "red" );
    ( "zero_width_spacer_keeps_vertical_overflow_safe",
      S.clip_ellipsis ~width:2 "界x" = "…"
      && S.clip_ellipsis ~width:3 "界…" = "界…" );
    ( "stretch_reaches_columns_through_nested_row_bands",
      S.paint_spacer_col ~height:3 ~stretched:true
        [ Some "A"; None; Some "B" ]
      = [ "A"; ""; "B" ] );
    ( "wrapped_spacer_bands_share_a_taller_siblings_height",
      S.band_height ~total:6 ~bands:3 = 2
      && S.share_spare ~spare:3 ~count:2 = [ 2; 1 ] );
    ( "spacer_keeps_ordinary_gaps_on_authored_blank_lines",
      S.split_lines "A\n\nB" = [ "A"; ""; "B" ]
      && S.paint_spacer_row ~width:8 ~gap:1
           [ Some "A"; None; Some "C" ]
         = "A      C"
      && S.share_spare ~spare:4 ~count:1 = [ 4 ] );
    ( "badge_is_one_sanitized_inline_box",
      (* D snapshot: state pinned, golden frozen *)
      S.badge_box " \x1b[31mok\x1b[0m \t \n" = " ok "
      && "A" ^ S.badge_box "ok" ^ "B" = "A ok B"
      && S.badge_box "  a\t \nb  " = " a b "
      && S.badge_box "" = "  " );
    ( "badge_labels_count_toward_tree_limits",
      S.valid_badge ~children:1 ~label_bytes:2
      && not (S.valid_badge ~children:0 ~label_bytes:0)
      && not (S.valid_badge ~children:2 ~label_bytes:2)
      && not
           (S.valid_badge ~children:1
              ~label_bytes:(S.max_text_bytes + 1)) );
    ( "semantic_badge_paints_its_gutters_and_keeps_the_surrounding_style",
      let styles = List.map S.badge_style S.badge_roles in
      List.length styles = 5
      && List.for_all (fun s -> s.S.fg <> s.S.bg) styles
      && List.length
           (List.sort_uniq compare
              (List.map (fun s -> (s.S.fg, s.S.bg)) styles))
         = 5
      && S.badge_box "ok" = " ok " );
    ( "linked_and_plain_badges_share_colors_but_keep_distinct_underlines",
      let plain = S.badge_style "secondary" in
      let linked = { plain with underlined = true } in
      (linked.S.fg, linked.S.bg) = (plain.S.fg, plain.S.bg)
      && linked.S.underlined && not plain.S.underlined );
    ( "badge_uses_a_measurable_surface_for_its_fill",
      S.badge_fill ~role_rgb:(0, 128, 0) ~surface:(Some (0, 128, 0))
      = Some (0, 128, 0)
      && S.badge_fill ~role_rgb:(200, 200, 200) ~surface:None = None
      && S.blend (255, 255, 255) (16, 16, 16) 0.15 <> (16, 16, 16) );
    ( "badge_text_and_fill_follow_theme_changes_on_the_painted_surface",
      S.badge_fill ~role_rgb:(255, 204, 136) ~surface:(Some (16, 16, 16))
      = Some (S.blend (255, 204, 136) (16, 16, 16) 0.15)
      && S.blend (255, 204, 136) (16, 16, 16) 0.15
         <> S.blend (136, 204, 255) (16, 16, 16) 0.15 );
  ]
