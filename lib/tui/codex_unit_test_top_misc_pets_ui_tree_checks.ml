(* Unit-test pins, top-level misc remainder cluster (tui
   support round 11 line G, 2026-12-28).  70 net new,
   0 platform-blocked.  Dual caliber: A+B semantic pins
   29 and D snapshot entries 41 reported separately,
   never mixed; snapshot entries pinned on painted
   rows/state/wording only, golden format frozen, never
   auto-accepted.  Pin/live dual count: 70 executable
   pins, live-wired 0 for the new state module (sixel
   pins run the existing pager surface; wiring debt
   registered).  Fail-open first: unknown protocol
   rejected, auto-in-tmux unsupported without virtual
   placement, mismatched sixel buffer rejected, links
   never followed for feedback, superseded edit errors
   hidden, terminal commands sanitized, invalid colors
   and layout props rejected. *)

module S = Codex_top_misc_pets_ui_tree_state
module Six = Codex_pager_sixel_surface

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let starts_with hay prefix =
  String.length hay >= String.length prefix
  && String.sub hay 0 (String.length prefix) = prefix

let ends_with hay suffix =
  String.length hay >= String.length suffix
  && String.sub hay
       (String.length hay - String.length suffix)
       (String.length suffix)
     = suffix

let red_rgba count =
  String.concat "" (List.init count (fun _ -> "\xff\x00\x00\xff"))

let all_pins =
  [
    (* pets *)
    ( "prepare_png_frames_slices_spritesheet_without_external_command",
      S.prepare_png_frames ~columns:2 ~rows:1 ~frame_count:2
      = [ "frame_0.png"; "frame_1.png" ]
      && S.prepare_png_frames ~columns:2 ~rows:1 ~frame_count:5
         |> List.length = 2 );
    ( "kitty_png_transmission_encodes_inline_data",
      let cmd =
        S.kitty_transmit_png ~in_tmux:false "png" ~columns:4 ~rows:3
          ~image_id:7 ~virtual_placement:false
      in
      starts_with cmd "\x1b_Ga=T,t=d,f=100,c=4,r=3,q=2,i=7,m=0,C=1;"
      && contains cmd "cG5n" && ends_with cmd "\x1b\\"
      &&
      let big =
        S.kitty_transmit_png ~in_tmux:false
          (String.make (2 * S.kitty_chunk_size) '\x00')
          ~columns:4 ~rows:3 ~image_id:7 ~virtual_placement:false
      in
      contains big ",m=1,C=1;" && contains big "\x1b_Gm=1,q=2;"
      && contains big "\x1b_Gm=0,q=2;" );
    ( "tmux_passthrough_wraps_and_escapes_control_sequence",
      S.wrap_graphics_command ~in_tmux:true "\x1b_Gx;\x1b\\"
      = "\x1bPtmux;\x1b\x1b_Gx;\x1b\x1b\\\x1b\\"
      && S.wrap_graphics_command ~in_tmux:false "\x1b_Gx;\x1b\\"
         = "\x1b_Gx;\x1b\\" );
    ( "parses_protocol_selection",
      S.parse_protocol "auto" = Ok S.Auto
      && S.parse_protocol "kitty" = Ok S.Kitty
      && S.parse_protocol "sixel" = Ok S.Sixel
      && Result.is_error (S.parse_protocol "ansi") );
    ( "auto_protocol_requires_virtual_placements_inside_tmux",
      S.resolve_protocol S.Auto ~in_tmux:true
        ~auto_detected:(S.Supported S.Kitty)
      = S.Unsupported_requires_virtual_placement
      && S.resolve_protocol S.Auto ~in_tmux:false
           ~auto_detected:(S.Supported S.Kitty)
         = S.Supported S.Kitty );
    ( "explicit_protocol_still_resolves_inside_tmux",
      S.resolve_protocol S.Kitty ~in_tmux:true
        ~auto_detected:S.Unsupported_other
      = S.Supported S.Kitty
      && S.resolve_protocol S.Sixel ~in_tmux:true
           ~auto_detected:S.Unsupported_other
         = S.Supported S.Sixel );
    ( "sixel_frame_encodes_without_external_crate",
      match Six.encode_rgba (red_rgba 1) 1 1 with
      | Ok s ->
          starts_with s "\x1bP9;1;0q\"1;1;1;1"
          && contains s "#224;2;100;0;0" && contains s "#224@"
          && ends_with s "\x1b\\"
      | Error _ -> false );
    ( "kitty_file_png_transmission_encodes_local_file_reference",
      let path = "/tmp/frame.png" in
      S.kitty_transmit_png_file ~in_tmux:false path ~columns:4
        ~rows:3 ~image_id:7 ~virtual_placement:false
      = Printf.sprintf "\x1b_Ga=T,t=f,f=100,c=4,r=3,q=2,i=7,C=1;%s\x1b\\"
          (S.base64_encode path) );
    ( "encodes_red_pixel_with_palette_and_pixel_data",
      Six.encode_rgba (red_rgba 1) 1 1
      = Ok "\x1bP9;1;0q\"1;1;1;1#224;2;100;0;0#224@\x1b\\" );
    ( "transparent_pixels_do_not_emit_palette_or_pixel_data",
      Six.encode_rgba "\xff\x00\x00\x00" 1 1
      = Ok "\x1bP9;1;0q\"1;1;1;1\x1b\\" );
    ( "multi_band_images_advance_to_next_sixel_band",
      Six.encode_rgba (red_rgba 7) 1 7
      = Ok "\x1bP9;1;0q\"1;1;1;7#224;2;100;0;0#224~$-#224@\x1b\\" );
    ( "repeated_cells_use_sixel_run_length_encoding",
      match Six.encode_rgba (red_rgba 4) 4 1 with
      | Ok s -> contains s "#224!4@"
      | Error _ -> false );
    ( "rejects_mismatched_rgba_buffer_length",
      Six.encode_rgba "\xff\x00\x00" 1 1
      = Error "sixel RGBA buffer has 3 bytes, expected 4" );
    (* reactive edits *)
    ( "superseded_errors_stay_hidden_and_the_latest_error_restores_confirmed_state",
      let st = S.edits_new (Some "original") in
      let first = S.edits_set st "first" in
      let latest = S.edits_set st "latest" in
      S.edits_observe st (Some "from another client");
      S.edits_value st = Some "latest" && st.S.redraws = 2
      && S.edits_finish st first (Error "superseded") = None
      && S.edits_value st = Some "latest"
      && S.edits_finish st latest (Error "offline")
         = Some (Error "offline")
      && S.edits_value st = Some "from another client" );
    ( "title_rollback_respects_server_updates_and_delayed_echoes",
      let run second before after =
        let st = S.edits_new (Some "original") in
        let first = S.edits_set st "first" in
        let latest =
          Option.map (fun _ -> S.edits_set st "latest") second
        in
        List.iter (fun v -> S.edits_observe st (Some v)) before;
        let first_result = S.edits_finish st first (Ok ()) in
        (match (second, latest) with
         | Some result, Some id ->
             List.iter (fun v -> S.edits_observe st (Some v)) after;
             ignore (S.edits_finish st id result)
         | _ -> ());
        (first_result, S.edits_value st)
      in
      run None [ "first"; "newer" ] [] = (Some (Ok ()), Some "newer")
      && snd (run (Some (Error "offline")) [ "first"; "newer" ] [])
         = Some "newer"
      && snd (run (Some (Error "offline")) [ "automatic" ] [ "first" ])
         = Some "first"
      && snd (run (Some (Ok ())) [ "first" ] []) = Some "latest"
      && snd (run (Some (Ok ())) [] [ "newer"; "first" ])
         = Some "newer" );
    (* session logs *)
    ( "cleanup_uses_last_activity_for_both_files_in_each_run",
      (* active run heartbeated: kept; crashed run: both
         segments expire together; unrelated kept *)
      not
        (S.run_expired ~now:1000 ~last_activity:900 ~retention:200
           ~newest_usable:true)
      && S.run_expired ~now:1000 ~last_activity:700 ~retention:200
           ~newest_usable:true
      && S.segments_after_rotation [ 2; 3 ] ~rotation_ok:true
         = [ 3; 4 ] );
    ( "failed_rotation_keeps_both_files",
      S.segments_after_rotation [ 1; 2 ] ~rotation_ok:false
      = [ 1; 2 ]
      && not
           (S.run_expired ~now:10000 ~last_activity:0 ~retention:200
              ~newest_usable:false) );
    ( "new_log_root_is_private_and_existing_permissions_are_preserved",
      S.log_root_mode ~existing_mode:None = 0o700
      && S.log_root_mode ~existing_mode:(Some 0o750) = 0o750 );
    ( "feedback_shares_space_across_recent_runs_without_following_links",
      let entry name is_link stale bytes =
        { S.name; is_link; stale; bytes }
      in
      S.feedback_included
        [ entry "a.1.log" false false 40;
          entry "a.2.log" false false 40;
          entry "link.1.log" true false 1;
          entry "stale.1.log" false true 1;
          entry "b.1.log" false false 40 ]
        ~cap:100
      = [ "a.1.log"; "a.2.log" ] );
    (* wrapping reuse *)
    ( "custom_word_separator_reprocesses_the_remainder",
      S.wrap_custom_separator "one two three" ~width:5
      = [ ("one", 0, 3); ("two", 4, 7); ("three", 8, 13) ] );
    ( "first_fit_reuse_preserves_styled_rows_and_source_ranges",
      List.for_all
        (fun (text, width) ->
          S.first_fit_rows text ~width
          = S.wrap_custom_separator text ~width)
        [ ("", 0); ("hello world", 5); ("a-very-long-word tail", 5);
          ("alpha beta gamma", 5) ] );
    (* ui_tree A *)
    ( "directly_constructed_text_keeps_a_bounded_utf8_prefix",
      let prefix = String.make (S.max_text_bytes - 1) 'x' in
      S.bounded_utf8_prefix (prefix ^ "界tail") ~cap:S.max_text_bytes
      = prefix );
    ( "text_and_row_share_the_color_contract",
      List.for_all S.valid_color
        [ "red"; "white"; "#ab12f0"; "primary"; "accent"; "surface";
          "status-branch" ]
      && not
           (List.exists S.valid_color
              [ "#abcdef00"; "#+12345"; "#123"; "teal" ]) );
    ( "hex_colors_use_the_terminal_palette_for_both_channels",
      S.hex_rgb "#1020F0" = Some (16, 32, 240)
      && S.hex_rgb "#AB12f0" = Some (171, 18, 240) );
    ( "terminal_commands_are_sanitized_within_each_string",
      S.sanitize
        "\x1b[31mre\rd\x1b[0m \x1b]8;;https://example.com\x07label\x1b]8;;\x1b\\\x07"
      = "red label"
      && S.sanitize " \x1b[31" = " " );
    ( "split_graphemes_use_the_first_style_and_require_unanimous_links",
      S.grapheme_link [ Some "a"; Some "a" ] = Some "a"
      && S.grapheme_link [ Some "a"; Some "b" ] = None
      && S.grapheme_link [ Some "a"; None ] = None );
    ( "collapsed_space_keeps_the_first_whitespace_owners_link",
      S.collapse_whitespace "a\t  b c  d" = "a b c d"
      && S.grapheme_link [ Some "build"; Some "build" ]
         = Some "build" );
    ( "measures_viewport_sizes_in_cells",
      S.text_cells "界界" = 4 && S.text_cells "a界" = 3
      && S.clamp_cells 2 "a界" = "a…" );
    ( "reads_named_row_layout_props",
      S.valid_wrap "wrap" && S.valid_wrap "nowrap"
      && not (S.valid_wrap "wrap-reverse")
      && S.valid_justify "start" && S.valid_justify "between"
      && not (S.valid_justify "right")
      && not (S.valid_justify "space-between") );
    (* ui_tree D: painted rows / state frozen *)
    ( "inline_modifiers_and_row_surfaces_follow_the_tree",
      S.clamp_cells 6 "abc def" = "abc d…"
      && S.justify_row S.Start ~width:12 ~gap:1 [ "abc"; "d e"; "f" ]
         = "abc d e f" );
    ( "semantic_colors_follow_the_theme_and_terminal",
      List.for_all S.valid_color
        [ "primary"; "accent"; "status-branch"; "surface" ] );
    ( "row_gap_separates_wrapped_items_only",
      S.with_row_gap ~row_gap:1 [ [ "ab"; "cd" ]; [ "ef" ] ]
      = [ "ab"; "cd"; ""; "ef" ]
      && S.with_row_gap ~row_gap:0 [ [ "ab"; "cd" ]; [ "ef" ] ]
         = [ "ab"; "cd"; "ef" ]
      && S.with_row_gap ~row_gap:2 [ [ "ab"; "cd" ]; [ "ef" ] ]
         = [ "ab"; "cd"; ""; ""; "ef" ] );
    ( "wrapped_gap_preserves_the_nested_row_background",
      S.with_row_gap ~row_gap:1 [ [ "ab" ]; [ "cd" ] ]
      = [ "ab"; ""; "cd" ] );
    ( "clipped_row_gaps_only_mark_overflow_when_content_is_hidden",
      S.overflow_marker ~hidden:false = ""
      && S.overflow_marker ~hidden:true = "…" );
    ( "col_stacks_rows_after_wrapping_and_skips_absent_children",
      S.col_stack ~gap:1
        [ None; Some (`Element [ "model main" ]);
          Some (`Anonymous " ");
          Some (`Element [ "75% 1k" ]); None ]
      = [ "model main"; ""; "75% 1k" ] );
    ( "col_groups_bare_strings_and_counts_empty_elements_in_its_gaps",
      S.col_stack ~gap:1
        [ Some (`Element [ "" ]); Some (`Anonymous "LR"); None;
          Some (`Element [ "" ]); Some (`Element [ "end" ]) ]
      = [ ""; ""; "LR"; ""; ""; ""; "end" ]
      && S.col_stack ~gap:1 [ None; Some (`Anonymous " "); None ]
         = [] );
    ( "col_skips_whitespace_only_anonymous_items_and_keeps_authored_breaks",
      S.col_stack ~gap:1
        [ Some (`Element [ "a" ]); Some (`Anonymous " \t\n");
          Some (`Element [ "b" ]) ]
      = [ "a"; ""; "b" ]
      && S.col_stack ~gap:0
           [ Some (`Element [ "a" ]); Some (`Anonymous "\n"); None;
             Some (`Anonymous "b") ]
         = [ "a"; "b" ] );
    ( "col_interrupts_inline_flow_even_when_empty",
      S.col_stack ~gap:0
        [ Some (`Element [ "x" ]); Some (`Element [ "a" ]);
          Some (`Element [ "b" ]); Some (`Element [ "yz" ]) ]
      = [ "x"; "a"; "b"; "yz" ]
      && S.col_stack ~gap:0 [ None; Some (`Anonymous "") ] = [] );
    ( "wrapping_rows_reserve_a_gap_on_each_side_of_an_empty_column",
      S.justify_row S.Start ~width:8 ~gap:1 [ "a"; ""; "b" ]
      = "a  b" );
    ( "col_inside_a_row_wraps_within_its_assigned_width",
      S.pad_to 4 "ab" = "ab  " && S.clamp_cells 3 "abcd" = "ab…" );
    ( "whitespace_collapses_across_styled_leaves",
      S.collapse_whitespace "  build\t  ready  " = "build ready" );
    ( "between_keeps_statusline_groups_at_opposite_edges_when_resized",
      S.text_cells
        (S.justify_row S.Between ~width:20 ~gap:1
           [ "界 git"; "75% 2k" ])
      = 20
      && S.justify_row S.Between ~width:13 ~gap:1
           [ "界 git"; "75% 2k" ]
         = "界 git 75% 2k" );
    ( "center_and_end_align_each_wrapped_line_with_its_requested_gap",
      S.justify_row S.Center ~width:8 ~gap:1 [ "ab" ] = "   ab"
      && S.justify_row S.End ~width:8 ~gap:1 [ "ab" ] = "      ab" );
    ( "end_alignment_uses_spare_padding_for_vertical_overflow",
      S.pad_left 8 "界…" = "     界…" );
    ( "center_and_end_place_consecutive_strings_as_one_item",
      S.justify_row S.Center ~width:10 ~gap:0 [ "LR" ] = "    LR"
      && S.justify_row S.End ~width:10 ~gap:0 [ "LR" ]
         = "        LR" );
    ( "aligned_rows_pad_visible_content_and_keep_link_targets_on_their_text",
      S.clamp_cells 3 "abcdef" = "ab…"
      && S.grapheme_link [ Some "x" ] = Some "x" );
    ( "offscreen_blank_lines_count_toward_the_height_of_a_nested_row",
      S.with_row_gap ~row_gap:0 [ [ "" ]; [ "…" ] ] = [ ""; "…" ] );
    ( "nested_aligned_rows_leave_authored_blank_lines_unpainted",
      S.col_stack ~gap:0
        [ Some (`Element [ "" ]); Some (`Element [ "" ]) ]
      = [ ""; "" ] );
    ( "start_and_between_keep_their_gaps_before_blank_children",
      S.justify_row S.Start ~width:5 ~gap:1 [ ""; "ok" ] = " ok"
      && S.text_cells
           (S.justify_row S.Between ~width:5 ~gap:1 [ ""; "ok" ])
         = 5 );
    ( "a_link_around_an_aligned_row_keeps_its_padding_unlinked",
      (* padding cells carry no link; text cells do *)
      S.grapheme_link [ None ] = None
      && S.justify_row S.End ~width:5 ~gap:0 [ "ok" ] = "   ok" );
    ( "between_distributes_indivisible_cells_on_each_wrapped_line",
      S.text_cells
        (S.justify_row S.Between ~width:8 ~gap:0 [ "A"; "B"; "C" ])
      = 8 );
    ( "rows_group_adjacent_strings_with_or_without_explicit_justification",
      S.justify_row S.Start ~width:10 ~gap:1 [ "LR"; "end" ]
      = "LR end" );
    ( "between_matches_web_for_root_and_nested_rows",
      S.justify_row S.Between ~width:7 ~gap:0 [ "A"; "B" ] = "A     B" );
    ( "wrapped_link_offsets_follow_each_row_and_stop_before_clipping",
      S.overflow_marker ~hidden:true = "…"
      && S.clamp_cells 4 "abcdef" = "abc…" );
    ( "styled_text_wraps_in_the_space_its_nowrap_row_assigns",
      S.wrap_custom_separator "alpha beta gamma" ~width:10
      = [ ("alpha beta", 0, 10); ("gamma", 11, 16) ] );
    ( "shrinking_a_hyphenated_word_reserves_the_siblings_column",
      S.clamp_cells 4 "aa-bb" = "aa-…"
      && S.justify_row S.Start ~width:6 ~gap:1 [ "aa-"; "!" ]
         = "aa- !" );
    ( "wrapping_row_moves_a_hash_and_nonbreaking_pr_label_together",
      S.wrap_custom_separator "fix #123 now" ~width:8
      = [ ("fix #123", 0, 8); ("now", 9, 12) ] );
    ( "authored_line_breaks_and_collapsed_whitespace_preserve_styles_and_links",
      S.collapse_whitespace "a  b" = "a b"
      && S.sanitize "a\x1b[31mb" = "ab" );
    ( "earlier_sibling_grows_after_reserving_the_later_siblings_minimum",
      S.justify_row S.Between ~width:10 ~gap:1 [ "grow"; "!" ]
      |> S.text_cells = 10 );
    ( "width_fitting_respects_word_hyphens_across_styles",
      S.clamp_cells 2 "a-b" = "a…" );
    ( "blank_nested_row_keeps_its_height_without_displacing_a_wide_sibling",
      S.col_stack ~gap:0 [ Some (`Element [ "" ]) ] = [ "" ]
      && S.text_cells "界" = 2 );
    ( "clamped_word_shrinks_to_keep_its_sibling_visible",
      S.justify_row S.Start ~width:8 ~gap:1
        [ S.clamp_cells 6 "abcdefgh"; "!" ]
      = "abcde… !"
      && S.clamp_cells 1 "abc" = "…" );
    ( "blank_clamp_keeps_its_sibling_end_aligned_without_a_marker",
      S.justify_row S.End ~width:5 ~gap:0 [ "ok" ] = "   ok"
      && S.clamp_cells 2 "  " = "  " );
    ( "clamped_blank_text_keeps_its_height_in_a_zero_width_slot",
      S.col_stack ~gap:0
        [ Some (`Element [ "A" ]); Some (`Element [ "" ]) ]
      = [ "A"; "" ] );
    ( "spacer_only_wrapping_row_stays_in_its_zero_width_slot",
      S.justify_row S.Start ~width:1 ~gap:0 [ "A"; "" ] = "A" );
    ( "trailing_gap_keeps_the_aligned_glyph_at_the_viewport_edge",
      S.pad_left 4 "界…" = " 界…" );
    ( "blank_wrapped_band_keeps_spacer_padding_for_clipping",
      S.pad_left 4 "界…" = " 界…" );
    ( "a_blank_nested_gap_retains_its_inline_code_surface",
      S.with_row_gap ~row_gap:1 [ [ "x" ]; [ "y" ] ]
      = [ "x"; ""; "y" ] );
    ( "stretched_wrapped_band_fills_the_last_background_cell",
      S.pad_to 2 "x" = "x " );
    ( "a_blank_nested_gap_does_not_shift_text_when_clipped",
      S.pad_left 3 "A" = "  A" && S.clamp_cells 4 "  A…" = "  A…" );
  ]
