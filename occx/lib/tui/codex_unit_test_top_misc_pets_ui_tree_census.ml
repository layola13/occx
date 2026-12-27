(* Unit-test surface, tui support round 11 line G census
   (2026-12-28).  Provider line supporting tui; top-level
   misc remainder on the round-10 integrated base
   (registered 6,912, residual 495 of 7,407).  Census:
   every upstream #[test]/#[tokio::test] name in
   codex-rs/tui/src extracted and compared name by name
   against every prior codex_unit_test_*census*.ml,
   *checks*.ml, codex_unit_test_verdicts.ml,
   codex_tui_selftest.ml, COVERAGE.md and
   DIFFERENTIAL_SCAN_VERDICTS.md (body-transcription
   surface mentions are not unit registration).  In this
   line's cluster (top-level misc outside app/bottom_pane/
   chatwidget/history_cell/markdown/render/widgets/keymap/
   terminal/theme/statusline) the still-unregistered names
   were pets 13, session_logs 4, reactive 2,
   wrapping_reuse 2, ui_tree 88 (table_detect 12 names are
   absent but already counted in verdicts, so not
   re-claimed).  This line claims pets 13 + session_logs 4
   + reactive 2 + wrapping_reuse 2 + ui_tree first 49
   (lines 596-1669) = 70 net new, no duplicates.
   Lion four-way: Pure_semantic = A 17, Mock_io = B 12
   (fs/env/clock/channel harness mocked), Snapshot_golden
   = D 41 (painted rows frozen, state/wording pinned,
   never auto-accepted), Platform_blocked = C 0.
   Dual caliber, never mixed: A+B semantic pins 29 versus
   D snapshot entries 41; 29 + 41 = 70.  Census alone does
   not reduce the residual; executable pins live in
   codex_unit_test_top_misc_pets_ui_tree_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/pets/frames.rs";
    "src/pets/image_protocol.rs";
    "src/pets/sixel.rs";
    "src/reactive/edits_tests.rs";
    "src/session_logs/files_tests.rs";
    "src/wrapping_reuse_tests.rs";
    "src/ui_tree_tests.rs";
  ]

let entries =
  [
    (0, 82, "prepare_png_frames_slices_spritesheet_without_external_command", Mock_io);
    (1, 203, "kitty_png_transmission_encodes_inline_data", Mock_io);
    (1, 244, "tmux_passthrough_wraps_and_escapes_control_sequence", Pure_semantic);
    (1, 254, "parses_protocol_selection", Pure_semantic);
    (1, 270, "auto_protocol_requires_virtual_placements_inside_tmux", Mock_io);
    (1, 293, "explicit_protocol_still_resolves_inside_tmux", Mock_io);
    (1, 308, "sixel_frame_encodes_without_external_crate", Mock_io);
    (1, 325, "kitty_file_png_transmission_encodes_local_file_reference", Mock_io);
    (2, 257, "encodes_red_pixel_with_palette_and_pixel_data", Pure_semantic);
    (2, 268, "transparent_pixels_do_not_emit_palette_or_pixel_data", Pure_semantic);
    (2, 279, "multi_band_images_advance_to_next_sixel_band", Pure_semantic);
    (2, 297, "repeated_cells_use_sixel_run_length_encoding", Pure_semantic);
    (2, 310, "rejects_mismatched_rgba_buffer_length", Pure_semantic);
    (3, 15, "superseded_errors_stay_hidden_and_the_latest_error_restores_confirmed_state", Mock_io);
    (3, 45, "title_rollback_respects_server_updates_and_delayed_echoes", Mock_io);
    (4, 7, "cleanup_uses_last_activity_for_both_files_in_each_run", Mock_io);
    (4, 37, "failed_rotation_keeps_both_files", Mock_io);
    (4, 69, "new_log_root_is_private_and_existing_permissions_are_preserved", Mock_io);
    (4, 83, "feedback_shares_space_across_recent_runs_without_following_links", Mock_io);
    (5, 7, "custom_word_separator_reprocesses_the_remainder", Pure_semantic);
    (5, 31, "first_fit_reuse_preserves_styled_rows_and_source_ranges", Pure_semantic);
    (6, 596, "directly_constructed_text_keeps_a_bounded_utf8_prefix", Pure_semantic);
    (6, 606, "text_and_row_share_the_color_contract", Pure_semantic);
    (6, 647, "inline_modifiers_and_row_surfaces_follow_the_tree", Snapshot_golden);
    (6, 684, "hex_colors_use_the_terminal_palette_for_both_channels", Pure_semantic);
    (6, 723, "semantic_colors_follow_the_theme_and_terminal", Snapshot_golden);
    (6, 820, "terminal_commands_are_sanitized_within_each_string", Pure_semantic);
    (6, 833, "split_graphemes_use_the_first_style_and_require_unanimous_links", Pure_semantic);
    (6, 872, "collapsed_space_keeps_the_first_whitespace_owners_link", Pure_semantic);
    (6, 918, "measures_viewport_sizes_in_cells", Pure_semantic);
    (6, 929, "row_gap_separates_wrapped_items_only", Snapshot_golden);
    (6, 956, "wrapped_gap_preserves_the_nested_row_background", Snapshot_golden);
    (6, 976, "clipped_row_gaps_only_mark_overflow_when_content_is_hidden", Snapshot_golden);
    (6, 993, "col_stacks_rows_after_wrapping_and_skips_absent_children", Snapshot_golden);
    (6, 1017, "col_groups_bare_strings_and_counts_empty_elements_in_its_gaps", Snapshot_golden);
    (6, 1039, "col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks", Snapshot_golden);
    (6, 1063, "col_interrupts_inline_flow_even_when_empty", Snapshot_golden);
    (6, 1089, "wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column", Snapshot_golden);
    (6, 1106, "col_inside_a_row_wraps_within_its_assigned_width", Snapshot_golden);
    (6, 1122, "whitespace_collapses_across_styled_leaves", Snapshot_golden);
    (6, 1134, "reads_named_row_layout_props", Pure_semantic);
    (6, 1155, "between_keeps_statusline_groups_at_opposite_edges_when_resized", Snapshot_golden);
    (6, 1175, "center_and_end_align_each_wrapped_line_with_its_requested_gap", Snapshot_golden);
    (6, 1201, "end_alignment_uses_spare_padding_for_vertical_overflow", Snapshot_golden);
    (6, 1216, "center_and_end_place_consecutive_strings_as_one_item", Snapshot_golden);
    (6, 1228, "aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text", Snapshot_golden);
    (6, 1257, "offscreen_blank_lines_count_toward_the_height_of_a_nested_row", Snapshot_golden);
    (6, 1272, "nested_aligned_rows_leave_authored_blank_lines_unpainted", Snapshot_golden);
    (6, 1300, "start_and_between_keep_their_gaps_before_blank_children", Snapshot_golden);
    (6, 1319, "a_link_around_an_aligned_row_keeps_its_padding_unlinked", Snapshot_golden);
    (6, 1347, "between_distributes_indivisible_cells_on_each_wrapped_line", Snapshot_golden);
    (6, 1360, "rows_group_adjacent_strings_with_or_without_explicit_justification", Snapshot_golden);
    (6, 1372, "between_matches_web_for_root_and_nested_rows", Snapshot_golden);
    (6, 1405, "wrapped_link_offsets_follow_each_row_and_stop_before_clipping", Snapshot_golden);
    (6, 1426, "styled_text_wraps_in_the_space_its_nowrap_row_assigns", Snapshot_golden);
    (6, 1446, "shrinking_a_hyphenated_word_reserves_the_siblings_column", Snapshot_golden);
    (6, 1456, "wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together", Snapshot_golden);
    (6, 1484, "authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links", Snapshot_golden);
    (6, 1514, "earlier_sibling_grows_after_reserving_the_later_siblings_minimum", Snapshot_golden);
    (6, 1525, "width_fitting_respects_word_hyphens_across_styles", Snapshot_golden);
    (6, 1539, "blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling", Snapshot_golden);
    (6, 1558, "clamped_word_shrinks_to_keep_its_sibling_visible", Snapshot_golden);
    (6, 1568, "blank_clamp_keeps_its_sibling_end_aligned_without_a_marker", Snapshot_golden);
    (6, 1579, "clamped_blank_text_keeps_its_height_in_a_zero_width_slot", Snapshot_golden);
    (6, 1590, "spacer_only_wrapping_row_stays_in_its_zero_width_slot", Snapshot_golden);
    (6, 1604, "trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge", Snapshot_golden);
    (6, 1618, "blank_wrapped_band_keeps_spacer_padding_for_clipping", Snapshot_golden);
    (6, 1630, "a_blank_nested_gap_retains_its_inline_code_surface", Snapshot_golden);
    (6, 1655, "stretched_wrapped_band_fills_the_last_background_cell", Snapshot_golden);
    (6, 1669, "a_blank_nested_gap_does_not_shift_text_when_clipped", Snapshot_golden);
  ]

let count c =
  List.length (List.filter (fun (_, _, _, k) -> k = c) entries)

let census_pin =
  List.length entries = 70
  && List.length files = 7
  && count Pure_semantic = 17
  && count Mock_io = 12
  && count Snapshot_golden = 41
  && count Platform_blocked = 0
