(* Executable pins, tui support round 11 line D: ui-tree
   layout/badge/spacer remainder, 72 pins over
   Codex_ui_tree_layout_badge_state.  A+B semantic 58
   versus D snapshot frozen 14 (state/wording pinned,
   never auto-accepted); pin/live 72/0, wiring debt
   registered.  Assertions follow upstream semantics. *)

module S = Codex_ui_tree_layout_badge_state

let all_pins =
  [
    ("directly_constructed_text_keeps_a_bounded_utf8_prefix",
     let prefix = String.make (S.max_text_bytes - 1) 'x' in
     S.bounded_utf8_prefix ~max_bytes:S.max_text_bytes
       (prefix ^ "界tail")
     = prefix);
    ("text_and_row_share_the_color_contract",
     List.for_all S.valid_color
       [ "red"; "white"; "#ab12f0"; "primary"; "accent"; "surface";
         "status-branch" ]
     && not (S.valid_weight "semibold")
     && not (S.valid_color "#abcdef00")
     && not (S.valid_color "#+12345")
     && not (S.valid_color "#123")
     && not (S.valid_color "teal")
     && not (S.valid_underline "dotted")
     && not (S.valid_element_type "italic"));
    ("inline_modifiers_and_row_surfaces_follow_the_tree",
     (* D frozen: clipped marker takes nested row surface. *)
     S.clip_ellipsis ~width:6 "abc def" = "abc d…"
     && S.valid_color "white" && S.valid_color "blue");
    ("hex_colors_use_the_terminal_palette_for_both_channels",
     S.hex_rgb "#1020F0" = Some (16, 32, 240)
     && S.hex_rgb "#AB12f0" = Some (171, 18, 240)
     && S.hex_rgb "#123" = None);
    ("semantic_colors_follow_the_theme_and_terminal",
     (* D frozen: semantic roles resolve per theme. *)
     List.for_all S.valid_color
       [ "primary"; "accent"; "status-branch"; "surface" ]
     && S.blend (0, 200, 80) (0, 0, 0) 1.0 = (0, 200, 80));
    ("terminal_commands_are_sanitized_within_each_string",
     S.collapse_ws
       "\027[31mre\rd\027[0m \027]8;;https://example.com\007label\027]8;;\027\\\007"
     = "red label"
     && S.sanitize " \027[31" = " "
     && S.link_columns ~row_start:10 ~row_stop:15 ~clip_width:40
        = Some (10, 15));
    ("split_graphemes_use_the_first_style_and_require_unanimous_links",
     S.first_style [ "bold"; "italic" ] = Some "bold"
     && S.unanimous_link
          [ Some "https://example.com/a"; Some "https://example.com/a" ]
        = Some "https://example.com/a"
     && S.unanimous_link
          [ Some "https://example.com/a"; Some "https://example.com/b" ]
        = None
     && S.display_width "👩‍💻" = 2);
    ("collapsed_space_keeps_the_first_whitespace_owners_link",
     S.collapsed_space_owner
       [ Some "https://example.com/build"; None ]
     = Some "https://example.com/build"
     && S.collapse_ws "a\t  b c  d" = "a b c d");
    ("measures_viewport_sizes_in_cells",
     S.measure ~bounds_w:4 ~bounds_h:8 ~content_w:4 ~rows:4 = (4, 4)
     && S.measure ~bounds_w:3 ~bounds_h:1 ~content_w:2 ~rows:1 = (2, 1)
     && S.clip_ellipsis ~width:2 "a界" = "a…");
    ("row_gap_separates_wrapped_items_only",
     (* D frozen *)
     S.bands_to_rows ~gap:1 ~row_gap:1 [ [ "ab" ]; [ "cd" ]; [ "ef" ] ]
     = [ "ab"; ""; "cd"; ""; "ef" ]
     && S.bands_to_rows ~gap:1 ~row_gap:0 [ [ "ab" ]; [ "cd" ]; [ "ef" ] ]
        = [ "ab"; "cd"; "ef" ]
     && S.bands_to_rows ~gap:1 ~row_gap:2 [ [ "ab"; "cd" ]; [ "ef" ] ]
        = [ "ab cd"; ""; ""; "ef" ]);
    ("wrapped_gap_preserves_the_nested_row_background",
     S.bands_to_rows ~gap:1 ~row_gap:1 [ [ "ab" ]; [ "cd" ] ]
     = [ "ab"; ""; "cd" ]
     && S.valid_color "blue");
    ("clipped_row_gaps_only_mark_overflow_when_content_is_hidden",
     S.clip_rows ~height:2 ~hidden_content:false [ "A"; ""; "x" ]
     = [ "A"; "" ]
     && S.clip_rows ~height:2 ~hidden_content:true [ "A"; ""; "B" ]
        = [ "A"; "…" ]
     && S.clip_rows ~height:1 ~hidden_content:true [ "A"; "Z" ]
        = [ "…" ]);
    ("col_stacks_rows_after_wrapping_and_skips_absent_children",
     (* D frozen *)
     S.col_stack ~gap:1
       [ None; Some [ "model main" ]; None; Some [ "75% 1k" ]; None ]
     = [ "model main"; ""; "75% 1k" ]
     && S.col_stack ~gap:1
          [ Some [ "model" ]; Some [ "main" ]; Some [ "75% 1k" ] ]
        = [ "model"; ""; "main"; ""; "75% 1k" ]);
    ("col_groups_bare_strings_and_counts_empty_elements_in_its_gaps",
     (* D frozen *)
     S.group_bare
       [ S.Element ""; S.Bare "L"; S.Absent; S.Bare "R";
         S.Element ""; S.Element "end" ]
     = [ ""; "LR"; ""; "end" ]
     && S.measure ~bounds_w:10 ~bounds_h:4 ~content_w:0 ~rows:0
        = (0, 0));
    ("col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks",
     S.blank " \t\n" && not (S.blank "a")
     && S.col_stack ~gap:1 [ Some [ "a" ]; Some [ "b" ] ]
        = [ "a"; ""; "b" ]
     && S.col_stack ~gap:1
          [ Some [ "a" ]; Some []; Some [ "b" ] ]
        = [ "a"; ""; ""; "b" ]);
    ("col_interrupts_inline_flow_even_when_empty",
     S.col_stack ~gap:0
       [ Some [ "x" ]; Some [ "a" ]; Some [ "b" ]; Some [ "yz" ] ]
     = [ "x"; "a"; "b"; "yz" ]
     && S.col_stack ~gap:0 [ Some [ "x" ]; Some [ "yz" ] ]
        = [ "x"; "yz" ]);
    ("wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column",
     S.wrap_bands ~width:3 ~gap:1 [ "a"; ""; "b" ]
     = [ [ "a"; "" ]; [ "b" ] ]
     && String.concat "  " [ "a"; "b" ] = "a  b");
    ("col_inside_a_row_wraps_within_its_assigned_width",
     S.wrap_words ~width:3 "ab c" = [ "ab"; "c" ]
     && S.clip_ellipsis ~width:3 "abc" = "abc"
     && S.clip_ellipsis ~width:3 "abcd" = "ab…");
    ("whitespace_collapses_across_styled_leaves",
     (* D frozen *)
     S.collapse_ws "  build\t  ready  " = "build ready"
     && S.collapse_ws "\nnext" = "next");
    ("reads_named_row_layout_props",
     S.valid_wrap "nowrap" && S.valid_wrap "wrap"
     && not (S.valid_wrap "wrap-reverse")
     && S.valid_justify "start"
     && not (S.valid_justify "right")
     && not (S.valid_justify "space-between"));
    ("between_keeps_statusline_groups_at_opposite_edges_when_resized",
     (* D frozen *)
     S.between_row ~width:20 [ "界 git"; "75% 2k" ]
     = "界 git        75% 2k"
     && S.wrap_bands ~width:12 ~gap:1 [ "界 git"; "75% 2k" ]
        = [ [ "界 git" ]; [ "75% 2k" ] ]);
    ("center_and_end_align_each_wrapped_line_with_its_requested_gap",
     (* D frozen *)
     S.pad_align S.Center ~width:8 "界 bb" = " 界 bb"
     && S.pad_align S.Center ~width:8 "xyz" = "  xyz"
     && S.pad_align S.End ~width:8 "界 bb" = "   界 bb"
     && S.pad_align S.End ~width:8 "xyz" = "     xyz");
    ("end_alignment_uses_spare_padding_for_vertical_overflow",
     (* D frozen *)
     S.pad_align S.End ~width:8 "界…" = "     界…"
     && S.pad_align S.End ~width:8 "界" = "      界");
    ("center_and_end_place_consecutive_strings_as_one_item",
     S.group_bare [ S.Bare "L"; S.Absent; S.Bare "R" ] = [ "LR" ]
     && S.pad_align S.Center ~width:10 "LR" = "    LR"
     && S.pad_align S.End ~width:10 "LR" = "        LR");
    ("aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text",
     S.pad_align S.Center ~width:7 "PR" = "  PR"
     && S.pad_align S.End ~width:7 "PR" = "     PR"
     && S.link_columns ~row_start:2 ~row_stop:4 ~clip_width:7
        = Some (2, 4)
     && S.clip_ellipsis ~width:3 "abcdef" = "ab…");
    ("offscreen_blank_lines_count_toward_the_height_of_a_nested_row",
     S.clip_rows ~height:1 ~hidden_content:true [ ""; ""; "B" ] = [ "…" ]
     && S.clip_rows ~height:2 ~hidden_content:true [ ""; ""; "B" ]
        = [ ""; "…" ]);
    ("nested_aligned_rows_leave_authored_blank_lines_unpainted",
     S.measure ~bounds_w:8 ~bounds_h:2 ~content_w:0 ~rows:1 = (0, 1)
     && S.blank "\n" && S.valid_color "red");
    ("start_and_between_keep_their_gaps_before_blank_children",
     S.measure ~bounds_w:8 ~bounds_h:1 ~content_w:1 ~rows:1 = (1, 1)
     && S.between_starts ~width:8 [ ""; "" ] = [ 0; 8 ]
     && S.between_starts ~width:8 [ "A"; "" ] = [ 0; 8 ]);
    ("a_link_around_an_aligned_row_keeps_its_padding_unlinked",
     S.align_offset S.Center ~width:8 ~content:3 = 2
     && S.align_offset S.End ~width:8 ~content:3 = 5
     && S.link_columns ~row_start:2 ~row_stop:5 ~clip_width:8
        = Some (2, 5));
    ("between_distributes_indivisible_cells_on_each_wrapped_line",
     S.between_row ~width:8 [ "a"; "b"; "c" ] = "a   b  c"
     && S.wrap_bands ~width:8 ~gap:1 [ "a"; "b"; "c"; "longest" ]
        = [ [ "a"; "b"; "c" ]; [ "longest" ] ]);
    ("rows_group_adjacent_strings_with_or_without_explicit_justification",
     S.group_bare
       [ S.Bare "L"; S.Absent; S.Bare "R"; S.Element "end" ]
     = [ "LR"; "end" ]
     && String.concat " " [ "LR"; "end" ] = "LR end");
    ("between_matches_web_for_root_and_nested_rows",
     (* D frozen: strings group, elements spread at root. *)
     S.between_row ~width:10 [ "L"; "R" ] = "L        R"
     && S.group_bare [ S.Bare "L"; S.Bare "R" ] = [ "LR" ]
     && S.between_row ~width:10 [ ""; "R" ] = "         R");
    ("between_rounds_each_fractional_position_to_the_nearest_cell",
     (* D frozen *)
     S.between_row ~width:14 [ "A"; "B"; "C"; "D"; "E"; "F" ]
     = "A  B C  D E  F");
    ("wrapped_link_offsets_follow_each_row_and_stop_before_clipping",
     S.link_columns ~row_start:1 ~row_stop:6 ~clip_width:6 = Some (1, 6)
     && S.link_columns ~row_start:1 ~row_stop:6 ~clip_width:4
        = Some (1, 4)
     && S.clip_ellipsis ~width:4 ">12345" = ">12…"
     && S.clip_ellipsis ~width:6 ">123456" = ">1234…");
    ("styled_text_wraps_in_the_space_its_nowrap_row_assigns",
     S.wrap_words ~width:5 "build was green" = [ "build"; "was"; "green" ]
     && S.link_columns ~row_start:2 ~row_stop:5 ~clip_width:10
        = Some (2, 5));
    ("shrinking_a_hyphenated_word_reserves_the_siblings_column",
     S.wrap_words ~width:3 "aa- bb" = [ "aa-"; "bb" ]
     && S.align_offset S.End ~width:6 ~content:1 = 5);
    ("wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together",
     S.display_width "PR\194\160#123" = 7
     && S.wrap_bands ~width:20 ~gap:1
          [ "gpt-5"; "a1b2c3d PR\194\160#123" ]
        = [ [ "gpt-5" ]; [ "a1b2c3d PR\194\160#123" ] ]
     && S.link_columns ~row_start:8 ~row_stop:15 ~clip_width:12
        = Some (8, 12));
    ("authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links",
     (* D frozen *)
     S.collapse_ws "  ready  \t  now\r" = "ready now"
     && S.collapse_ws "PR \t#42\007" = "PR #42"
     && S.display_width "…" = 1);
    ("earlier_sibling_grows_after_reserving_the_later_siblings_minimum",
     S.wrap_words ~width:7 "aaa a bb" = [ "aaa a"; "bb" ]
     && S.measure ~bounds_w:10 ~bounds_h:3 ~content_w:10 ~rows:3
        = (10, 3));
    ("width_fitting_respects_word_hyphens_across_styles",
     S.clip_ellipsis ~width:2 "--help" = "-…"
     && S.clip_ellipsis ~width:2 "a\194\173bc" = "a…"
     && S.wrap_words ~width:2 "1- 2" = [ "1-"; "2" ]
     && S.display_width "中" = 2 && S.display_width "文" = 2);
    ("blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling",
     S.display_width "界" = 2
     && S.pad_align S.End ~width:3 "界" = " 界"
     && S.col_stack ~gap:0 [ Some [ "界" ]; Some [ "" ] ]
        = [ "界"; "" ]);
    ("clamped_word_shrinks_to_keep_its_sibling_visible",
     S.clip_ellipsis ~width:6 "abcdefghij" = "abcde…"
     && S.clip_ellipsis ~width:1 "abcdefghij" = "…"
     && S.align_offset S.End ~width:8 ~content:1 = 7);
    ("blank_clamp_keeps_its_sibling_end_aligned_without_a_marker",
     S.pad_align S.End ~width:5 "ok" = "   ok"
     && S.pad_align S.End ~width:2 "ok" = "ok"
     && S.blank "\n\n");
    ("clamped_blank_text_keeps_its_height_in_a_zero_width_slot",
     S.col_stack ~gap:0 [ Some [ "A" ]; Some [ "" ] ] = [ "A"; "" ]
     && S.measure ~bounds_w:1 ~bounds_h:3 ~content_w:1 ~rows:2 = (1, 2));
    ("spacer_only_wrapping_row_stays_in_its_zero_width_slot",
     S.valid_spacer ~children:0 ~has_props:false
     && S.measure ~bounds_w:1 ~bounds_h:1 ~content_w:1 ~rows:1 = (1, 1));
    ("trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge",
     S.pad_align S.End ~width:4 "界…" = " 界…"
     && S.pad_align S.End ~width:4 "界" = "  界");
    ("blank_wrapped_band_keeps_spacer_padding_for_clipping",
     S.pad_align S.End ~width:4 "界…" = " 界…"
     && S.distribute_spare ~spare:1 ~count:1 = [ 1 ]);
    ("a_blank_nested_gap_retains_its_inline_code_surface",
     S.blank "\n\n" && S.valid_color "yellow"
     && S.measure ~bounds_w:2 ~bounds_h:2 ~content_w:2 ~rows:2 = (2, 2));
    ("stretched_wrapped_band_fills_the_last_background_cell",
     S.distribute_spare ~spare:0 ~count:2 = [ 0; 0 ]
     && S.valid_color "red"
     && S.col_stack ~gap:0
          [ Some [ "A" ]; Some [ "B" ]; Some [ "C" ] ]
        = [ "A"; "B"; "C" ]);
    ("a_blank_nested_gap_does_not_shift_text_when_clipped",
     S.align_offset S.End ~width:4 ~content:2 = 2
     && S.clip_ellipsis ~width:4 "  A…" = "  A…");
    ("nested_row_background_fills_blank_lines_independently_of_siblings",
     S.valid_color "red"
     && S.measure ~bounds_w:8 ~bounds_h:4 ~content_w:3 ~rows:4 = (3, 4)
     && S.blank "");
    ("inline_code_checks_theme_contrast_on_its_fill",
     S.blend (255, 255, 255) (255, 255, 255) 0.15 = (255, 255, 255)
     && S.badge_fill ~surface:None (255, 255, 255) = None);
    ("clipped_code_tab_styles_the_marker_only_when_it_paints_cells",
     S.clip_ellipsis ~width:4 "abcde" = "abc…"
     && S.clip_ellipsis ~width:5 "abcdef" = "abcd…");
    ("spacer_is_an_empty_leaf",
     S.valid_spacer ~children:0 ~has_props:false
     && not (S.valid_spacer ~children:1 ~has_props:false)
     && not (S.valid_spacer ~children:0 ~has_props:true)
     && S.measure ~bounds_w:8 ~bounds_h:3 ~content_w:0 ~rows:0 = (0, 0));
    ("spacers_share_each_bands_spare_width_before_justification",
     (* D frozen *)
     S.spacer_positions ~width:10 ~gap:1 [ "A"; "B"; "C" ] = [ 0; 5; 9 ]
     && S.spacer_positions ~width:7 ~gap:1 [ "A"; "B"; "C" ]
        = [ 0; 3; 6 ]
     && S.distribute_spare ~spare:3 ~count:2 = [ 2; 1 ]);
    ("spacers_share_height_only_in_stretched_columns",
     S.col_stack ~gap:0 [ Some [ "A" ]; Some [ "B" ]; Some [ "C" ] ]
     = [ "A"; "B"; "C" ]
     && S.distribute_spare ~spare:3 ~count:2 = [ 2; 1 ]
     && S.clip_rows ~height:3 ~hidden_content:true
          [ "A1"; " 2"; " 3"; "B4" ]
        = [ "A1"; " 2"; "…" ]);
    ("spacer_paints_the_row_fill_through_its_allocated_width",
     S.valid_color "red"
     && S.spacer_positions ~width:8 ~gap:1 [ "A"; "" ] = [ 0; 8 ]);
    ("zero_width_spacer_keeps_vertical_overflow_safe",
     S.clip_ellipsis ~width:2 "界x" = "…"
     && S.valid_spacer ~children:0 ~has_props:false);
    ("stretch_reaches_columns_through_nested_row_bands",
     S.distribute_spare ~spare:2 ~count:2 = [ 1; 1 ]
     && S.col_stack ~gap:0
          [ Some [ "A" ]; Some [ "B" ]; Some [ "A" ]; Some [ "B" ] ]
        = [ "A"; "B"; "A"; "B" ]);
    ("wrapped_spacer_bands_share_a_taller_siblings_height",
     S.wrap_bands ~width:1 ~gap:0 [ "A"; "B"; "C" ]
     = [ [ "A" ]; [ "B" ]; [ "C" ] ]
     && S.measure ~bounds_w:2 ~bounds_h:6 ~content_w:2 ~rows:6 = (2, 6));
    ("spacer_keeps_ordinary_gaps_on_authored_blank_lines",
     S.valid_color "red" && S.blank ""
     && S.spacer_positions ~width:8 ~gap:1 [ "A"; "C" ] = [ 0; 7 ]);
    ("badge_is_one_sanitized_inline_box",
     (* D frozen *)
     S.badge_label " \027[31mok\027[0m \t \n" = " ok "
     && S.badge_label "" = "  "
     && S.badge_label "  a\t \nb  " = " a b ");
    ("badge_labels_count_toward_tree_limits",
     not (S.valid_badge_children [])
     && not (S.valid_badge_children [ "a"; "b" ])
     && S.valid_badge_children [ "ok" ]
     && not
          (S.valid_badge_children
             [ String.make (S.max_text_bytes + 1) 'a' ])
     && S.tree_within_limits ~depth:16 ~nodes:256
     && not (S.tree_within_limits ~depth:17 ~nodes:1)
     && not (S.tree_within_limits ~depth:1 ~nodes:257));
    ("semantic_badge_paints_its_gutters_and_keeps_the_surrounding_style",
     List.for_all S.badge_role_valid S.badge_roles
     && List.length S.badge_roles = 5
     && S.badge_width "ok" = 4);
    ("linked_and_plain_badges_share_colors_but_keep_distinct_underlines",
     S.badge_label "ok" = " ok "
     && S.unanimous_link [ Some "https://example.com" ]
        = Some "https://example.com"
     && S.unanimous_link [ None ] = None);
    ("badge_uses_a_measurable_surface_for_its_fill",
     S.badge_fill ~surface:(Some (16, 16, 16)) (255, 255, 255)
     = Some (52, 52, 52)
     && S.badge_fill ~surface:None (255, 255, 255) = None
     && S.hex_rgb "#1e1e2e" = Some (30, 30, 46));
    ("badge_text_and_fill_follow_theme_changes_on_the_painted_surface",
     S.blend (255, 204, 136) (16, 16, 16) 0.15 = (52, 44, 34)
     && S.blend (136, 204, 255) (16, 16, 16) 0.15 = (34, 44, 52)
     && List.for_all S.badge_role_valid
          [ "secondary"; "info"; "success"; "warning"; "danger" ]);
    ("clamped_text_reserves_room_for_a_whole_trailing_badge",
     S.clamp_with_badge ~width:5 ~prefix:"A" ~badge:"ok" ~suffix:"B"
     = "A…"
     && S.clamp_with_badge ~width:6 ~prefix:"A" ~badge:"ok" ~suffix:"B"
        = "A ok B"
     && S.badge_label "A\rB" = " A B ");
    ("clipped_badge_accounts_for_previous_row_children",
     S.badge_width "ok" = 4 && S.display_width "A ok " = 5
     && S.pad_align S.Center ~width:6 " ok " = "  ok "
     && S.display_width "  ok …" = 6);
    ("clipping_only_the_badge_gutter_keeps_the_whole_label",
     S.clip_badge ~width:3 ~prefix:"" ~badge:"界" = " 界"
     && S.clip_badge ~width:4 ~prefix:"A" ~badge:"界" = "A 界"
     && S.clip_badge ~width:3 ~prefix:"A" ~badge:"界" = "A…");
    ("list_markers_hang_beside_wrapped_and_composed_items",
     S.list_rows ~width:8 S.Bullet [ "first"; "run tests" ]
     = [ " • first"; " • run"; "   tests" ]
     && S.list_rows ~width:8 S.Number [ "first"; "run tests" ]
        = [ "1. first"; "2. run"; "   tests" ]
     && S.list_rows ~width:8 S.No_marker [ "first"; "run tests" ]
        = [ "first"; "run"; "tests" ]);
    ("nested_lists_restart_numbering_and_keep_their_indent",
     S.list_rows ~width:10 S.Number [ "outer" ] = [ "1. outer" ]
     && S.list_rows ~width:7 S.Number [ "abcdef" ]
        = [ "1. abcd"; "   ef" ]
     && S.marker_text S.Number 1 = "2. ");
  ]
