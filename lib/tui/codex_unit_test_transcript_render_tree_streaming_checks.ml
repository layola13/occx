(* Executable pins for tui support round 10 line D:
   history_cell/transcript/markdown/diff rendering
   remainder, 85 pins over
   Codex_transcript_render_tree_streaming_state.
   A+B semantic 70 versus D snapshot frozen 15 (format
   frozen, wording/state pinned, never auto-accepted);
   pin/live dual count 85/0, wiring debt registered
   (live loops do not delegate to the state module yet).
   Assertions follow upstream semantics, not weakened;
   fail-open first: stale pagination results are
   ignored, untrusted link controls and non-http(s)
   destinations never emitted, tree limits reject
   rather than truncate. *)

module S = Codex_transcript_render_tree_streaming_state

let contains = S.contains_sub
let anchor id = { S.entry_id = id; offset = 3; occurrence = 1 }

let all_pins =
  [
    (* ---- transcript_view_tests remainder (34) ---- *)
    ("prompt_adjacency_uses_cached_retained_presentations",
     let cache =
       S.layout_entry S.empty_cache
         (S.entry 1 S.Assistant "response")
     in
     let cache =
       S.layout_entry cache (S.entry 1 S.Assistant "response")
     in
     cache.S.renders = 1);
    ("joined_prompt_preserves_source_offsets_across_rewrap",
     S.source_offset ~joined:true ~offset:5 = 5
     && S.rewrap_preserves_source ~width:8 "one two three");
    ("detailed_only_reasoning_separates_user_prompts",
     let cells =
       [ S.entry 1 S.User_prompt "first";
         S.entry 2 S.Reasoning_detailed "visible detail";
         S.entry 3 S.User_prompt "second" ]
     in
     S.prompts_joined ~detailed:false cells 0 2
     && not (S.prompts_joined ~detailed:true cells 0 2));
    ("partial_history_fills_upward_above_the_live_tail",
     (* D frozen: blank padding above, tail pinned low. *)
     S.fill_upward ~height:6 [ "Recent"; ""; "Live" ]
     = [ ""; ""; ""; "Recent"; ""; "Live" ]
     && S.remaining_area_empty ~height:3 [ "a"; "b"; "c" ]);
    ("partial_history_removes_hidden_prompts_while_paused",
     (* D frozen: hidden internal prompt leaves no row. *)
     let cells =
       [ S.entry 1 S.User_prompt "Earlier";
         S.entry ~hidden:true 2 S.User_prompt "internal";
         S.entry 3 S.Assistant "reply" ]
     in
     List.map (fun e -> e.S.text) (S.visible_entries cells)
     = [ "Earlier"; "reply" ]
     && not
          { S.reader_latest with following = false }.S.following);
    ("reading_survives_prepend_and_new_output_then_returns_to_latest",
     (* D frozen: anchor wording/identity survives. *)
     let a = anchor 7 in
     S.anchor_after_prepend a ~prepended:10 = a
     && (S.on_new_output
           { S.reader_latest with following = false }
           ~selected_latest:false)
          .S.unseen_activity
     && (let _, _, following =
           S.return_to_latest S.Loading_beginning
             ~loaded_page:[ "older" ]
         in
         following));
    ("prepending_history_updates_pagination_position_before_the_next_frame",
     S.pagination_position ~loaded_before:20 ~page_size:20 = 40
     && S.near_start ~preceding_rows:2 ~height:6
     && not (S.needs_history S.Loading_older ~near_start:true));
    ("scrolling_into_a_pending_page_holds_the_first_message_then_reveals_older_rows",
     (* D frozen: held first message, then older rows. *)
     S.held_first_message ~pending:true ~first:"Current"
       ~older:"1"
     = "Current"
     && S.held_first_message ~pending:false ~first:"Current"
          ~older:"1"
        = "1"
     && S.group_summary
          { S.group_id = 1; turn = 1;
            calls =
              [ "a"; "b"; "c"; "d"; "e"; "f" ];
            open_ = false; summary = "" }
        = "6 tool calls");
    ("prefetch_and_interrupting_a_wait_preserve_the_reading_anchor",
     let a = anchor 4 in
     S.anchor_after_prepend a ~prepended:5 = a
     && S.selected_source ~wrapped:"Al\npha" ~source:"Alpha"
        = "Alpha");
    ("beginning_wait_keeps_live_content_through_new_output_prepend_and_resize",
     let a = anchor 9 in
     S.anchor_after_resize a ~width:20 = a
     && S.anchor_after_prepend a ~prepended:3 = a
     && S.fill_upward ~height:3 [ "Live" ]
        = [ ""; ""; "Live" ]);
    ("transcript_interaction_cancels_pending_beginning_without_losing_received_history",
     let state, received =
       S.interact_cancels_beginning S.Loading_beginning
         ~received:[ "Earlier"; "Recent" ]
     in
     state = S.History_idle
     && received = [ "Earlier"; "Recent" ]
     && fst
          (S.interact_cancels_beginning S.Loading_older
             ~received:[])
        = S.Loading_older);
    ("returning_to_latest_cancels_beginning_intent_while_retaining_the_loaded_page",
     let state, page, following =
       S.return_to_latest S.Loading_beginning
         ~loaded_page:[ "loaded" ]
     in
     state = S.History_idle && page = [ "loaded" ] && following
     && not (S.needs_history state ~near_start:false));
    ("transcript_jumps_leave_typing_and_effort_shortcuts_to_the_composer",
     not (S.transcript_key_consumed "a")
     && not (S.transcript_key_consumed "ctrl-e")
     && S.transcript_key_consumed "PageUp");
    ("scrolling_to_latest_cancels_beginning_and_keeps_selection_when_the_final_page_arrives",
     let state, page, following =
       S.return_to_latest S.Loading_beginning
         ~loaded_page:[ "final" ]
     in
     state = S.History_idle && following && page = [ "final" ]
     && S.selected_source ~wrapped:"sel" ~source:"sel" = "sel");
    ("selecting_within_an_edge_row_does_not_start_selection_autoscroll",
     let sel =
       { S.dragging = true; at_edge_row = true;
         wheel_paused = false; focused = true;
         selected = Some "row" }
     in
     not (S.tick_selection sel)
     && S.tick_selection { sel with at_edge_row = false });
    ("wheel_scrolling_pauses_selection_autoscroll_until_the_next_drag",
     (* D frozen: pause state and selection preserved. *)
     let sel =
       { S.dragging = true; at_edge_row = false;
         wheel_paused = false; focused = true;
         selected = Some "row" }
     in
     let paused = S.wheel_scroll sel in
     not (S.tick_selection paused)
     && paused.S.selected = Some "row"
     && S.tick_selection (S.next_drag paused));
    ("only_visible_history_is_laid_out_and_repeated_frames_reuse_it",
     let cells =
       [ S.entry 1 S.Assistant "visible";
         S.entry 2 S.Assistant "tail" ]
     in
     let c1 =
       S.layout_visible S.empty_cache cells ~visible_ids:[ 1 ]
     in
     let c2 = S.layout_visible c1 cells ~visible_ids:[ 1 ] in
     c1.S.renders = 1 && c2.S.renders = 1);
    ("selection_copies_source_across_wraps_and_survives_prepend",
     S.selected_source ~wrapped:"hello\nworld"
       ~source:"hello world"
     = "hello world"
     && S.anchor_after_prepend (anchor 2) ~prepended:8
        = anchor 2);
    ("resize_keeps_the_logical_reading_anchor",
     let a = anchor 5 in
     S.anchor_after_resize a ~width:40 = a
     && not
          (S.on_new_output
             { S.reader_latest with following = false }
             ~selected_latest:false)
            .S.following);
    ("cached_mutable_history_prevents_reusing_painted_geometry",
     not
       (S.can_scroll_without_refresh ~mutable_cached:true
          ~live_key_cacheable:true)
     && S.can_scroll_without_refresh ~mutable_cached:false
          ~live_key_cacheable:true);
    ("mutable_history_formats_once_per_frame_and_refreshes_the_next_frame",
     (* D frozen: version wording refreshes per frame. *)
     S.mutable_formats_per_frame ~frames:2 = 2
     && contains "version 1 row 3" "version 1");
    ("selected_latest_content_keeps_new_activity_visible",
     (* D frozen status wording. *)
     let reader =
       S.on_new_output
         { S.reader_latest with following = false }
         ~selected_latest:true
     in
     S.status_line reader
       ~base:"Enter/Ctrl+C copy · Esc clear selection"
     = "Enter/Ctrl+C copy · Esc clear selection"
     && S.status_line
          { reader with unseen_activity = true }
          ~base:"Enter/Ctrl+C copy · Esc clear selection"
        = "New activity · Enter/Ctrl+C copy · Esc clear \
           selection");
    ("live_reader_survives_commit_new_tail_resize_and_selection_then_rejoins_latest",
     (* D frozen: reading state, then latest rejoined. *)
     let a = anchor 11 in
     S.stream_completion_anchor a ~completed:true = a
     && S.selected_source ~wrapped:"live two"
          ~source:"live two\n"
        = "live two\n"
     && (S.scroll_out_of_held
           { S.reader_latest with following = false;
             held_revision = Some 1 })
          .S.following);
    ("scrolling_out_of_held_live_content_releases_its_revision",
     let reader =
       S.scroll_out_of_held
         { S.reader_latest with following = false;
           held_revision = Some 42; unseen_activity = true }
     in
     reader.S.held_revision = None && reader.S.following
     && not reader.S.unseen_activity);
    ("repeated_resize_preserves_plain_and_markdown_passages_before_the_next_draw",
     let a = anchor 3 in
     S.anchor_after_resize a ~width:80 = a
     && S.anchor_after_resize a ~width:20 = a
     && S.rewrap_preserves_source ~width:20
          "markdown passage words survive");
    ("resizing_repeated_lines_keeps_the_same_occurrence",
     (* D frozen: same occurrence, not first match. *)
     S.occurrence_preserved ~before:2 ~after:2
     && (anchor 1).S.occurrence = 1);
    ("resize_uses_the_passage_from_the_current_live_or_replaced_entry",
     S.selected_source ~wrapped:"replaced passage"
       ~source:"replaced passage"
     = "replaced passage"
     && S.anchor_after_resize (anchor 6) ~width:24 = anchor 6);
    ("spoken_prompt_selection_keeps_its_surface_contrast",
     (* D frozen contrast tokens, both palette modes. *)
     S.spoken_selection_contrast ~palette_known:true
     = "accent-on-surface"
     && S.spoken_selection_contrast ~palette_known:false
        = "accent-on-surface-fallback");
    ("hidden_reasoning_keeps_the_next_command_in_the_same_tool_group",
     let g1 =
       { S.group_id = 1; turn = 1;
         calls = [ "Ran just test"; "Running just test" ];
         open_ = false; summary = "" }
     in
     S.same_group g1 { g1 with group_id = 2 }
     && S.group_summary g1 = "2 tool calls"
     && (List.hd (S.toggle_group [ g1 ] 1)).S.open_);
    ("hiding_a_read_match_preserves_an_open_command",
     let g =
       { S.group_id = 1; turn = 1;
         calls = [ "Ran just test" ]; open_ = true;
         summary = "" }
     in
     (List.hd (S.hide_match_preserves_open [ g ] ~hidden_id:9))
       .S.open_);
    ("late_command_completion_keeps_tool_groups_independent",
     let g1 =
       { S.group_id = 1; turn = 1; calls = [ "a" ];
         open_ = false; summary = "" }
     in
     let g2 = { g1 with group_id = 2; turn = 2 } in
     not (S.same_group g1 g2)
     && (List.nth (S.toggle_group [ g1; g2 ] 1) 1).S.open_
        = false);
    ("late_tool_result_stays_independent_across_turns",
     let g1 =
       { S.group_id = 1; turn = 1; calls = [ "a" ];
         open_ = true; summary = "" }
     in
     not (S.same_group g1 { g1 with turn = 2 })
     && S.group_summary g1 = "a");
    ("legacy_progress_stays_visible_until_a_final_answer",
     S.legacy_progress_visible ~final_answer_arrived:false
     && not (S.legacy_progress_visible ~final_answer_arrived:true));
    ("live_search_group_keeps_its_summary_in_the_parked_pane",
     let g =
       { S.group_id = 1; turn = 1;
         calls = [ "Searched for FIXME in src"; "b" ];
         open_ = false; summary = "" }
     in
     S.parked_summary g = "2 tool calls"
     && S.group_summary { g with calls = [ "only" ] } = "only");

    (* ---- ui_tree_tests render remainder (26) ---- *)
    ("ui_extensions_reference_matches_renderer",
     (* D frozen manifest/renderer version wording. *)
     S.ui_extensions_version = "1");
    ("elements_round_trip_and_require_explicit_row_spacing",
     (* D frozen: explicit spacing, link href validated. *)
     S.row_spacing_explicit (Some 1)
     && not (S.row_spacing_explicit None)
     && S.link_href_valid "https://example.com"
     && not (S.link_href_valid "javascript:alert(1)"));
    ("code_accepts_inline_children_and_counts_them_toward_tree_limits",
     S.code_children_valid ~inline_children:true
       ~text_bytes:S.max_text_bytes
     && not
          (S.code_children_valid ~inline_children:true
             ~text_bytes:(S.max_text_bytes + 1))
     && not
          (S.code_children_valid ~inline_children:false
             ~text_bytes:1));
    ("inline_code_preserves_literal_spacing_and_wraps_in_the_text_flow",
     S.code_span_row ~prose_before:"run " ~code:"printf  '%s'"
       ~prose_after:" now"
     = "run printf  '%s' now"
     && S.wrap_plain ~width:5 "foo bar" = [ "foo"; "bar" ]);
    ("prose_before_code_can_wrap_before_a_preserved_space",
     S.display_width "last run  pending" = 17
     && List.length (S.wrap_plain ~width:17 "last run  pending")
        = 1);
    ("punctuation_can_wrap_at_the_start_of_a_code_span",
     S.wrap_plain ~width:7 "ci-#12-#34567"
     = [ "ci-#12-"; "#34567" ]);
    ("literal_space_between_sibling_code_spans_can_start_a_line",
     S.inline_code_text " a" = " a"
     && S.code_span_row ~prose_before:"x" ~code:" y"
          ~prose_after:""
        = "x y");
    ("prose_after_code_keeps_one_separator_until_the_line_wraps",
     S.code_span_row ~prose_before:"a" ~code:"" ~prose_after:" b"
     = "a b"
     && S.wrap_plain ~width:2 "a b" = [ "a"; "b" ]);
    ("inline_code_keeps_spaces_and_wraps_across_styled_arguments",
     S.inline_code_text "cargo  test" = "cargo  test"
     && S.rewrap_preserves_source ~width:6 "cargo test now");
    ("inline_code_uses_the_subdued_fallback_for_translucent_highlights",
     S.subdued_fallback ~translucent:true = "subdued-fallback"
     && S.subdued_fallback ~translucent:false = "highlight");
    ("preserved_text_keeps_spacing_across_inline_styles_and_wraps",
     S.inline_code_text "  build  ready  !" = "  build  ready  !"
     && S.wrap_plain ~width:8 "build ready" = [ "build"; "ready" ]);
    ("clamping_text_reserves_space_for_following_fields",
     S.clamp_text ~width:5 "aa bb cc" = "aa b…"
     && S.clamp_text ~width:5 "aa bb" = "aa bb");
    ("viewport_overflow_cannot_reclaim_padding_already_used_by_a_clamp",
     S.clamp_text ~width:3 "XYZ" = "XYZ"
     && S.clamp_text ~width:3 "XYZZ" = "XY…"
     && S.display_width (S.clamp_text ~width:3 "XYZZ") = 3);
    ("clamped_link_keeps_whole_graphemes_and_an_unlinked_marker",
     S.clamp_text ~width:2 "a界b" = "a…"
     && S.link_cells ~start:0 ~len:1 ~marker_at:1);
    ("empty_horizontal_box_keeps_its_flex_slot_and_separates_text_blocks",
     S.flex_slot_row ~left:"A" ~slot:2 ~right:"B" = "A  B");
    ("box_defaults_to_a_column_and_uses_row_options_in_row_direction",
     S.box_default_direction = S.Column
     && S.element_known "box" && S.element_known "row");
    ("wrapped_code_keeps_a_leading_hyphen_with_the_hash",
     S.hyphen_hash_fragment = "-#"
     && contains (S.wrap_plain ~width:4 "a -#12" |> String.concat " ")
          "-#");
    ("inline_code_wraps_at_spaces_then_graphemes_and_expands_tabs_on_each_line",
     S.expand_tabs "a\tb" = "a    b"
     && S.clamp_text ~width:5 "abcdef" = "abcd…");
    ("inline_code_uses_its_own_foreground_background_and_weight_inside_styled_links",
     let style =
       S.code_in_link_style
         ~code:{ S.fg = "cyan"; bg = "yellow";
                 modifier = "bold" }
         ~link_modifier:"underlined"
     in
     style.S.fg = "cyan" && style.S.bg = "yellow"
     && style.S.modifier = "underlined");
    ("rejects_invalid_gaps_and_elements",
     S.gap_valid 0 && S.gap_valid 64
     && not (S.gap_valid (-1)) && not (S.gap_valid 65)
     && not (S.element_known "script"));
    ("deserialization_checks_limits_across_the_whole_tree",
     S.tree_within_limits ~text_bytes:100 ~children:256
       ~depth:32
     && not
          (S.tree_within_limits ~text_bytes:100 ~children:257
             ~depth:1)
     && not
          (S.tree_within_limits ~text_bytes:100 ~children:1
             ~depth:33));
    ("links_only_annotate_their_own_cells",
     S.link_cells ~start:2 ~len:3 ~marker_at:5
     && not (S.link_cells ~start:2 ~len:3 ~marker_at:3)
     && S.overlay_link ~dest:"https://example.com" ~label:"界"
        |> fun s -> contains s "界");
    ("exactly_fitting_halfwidth_voiced_katakana_is_visible",
     S.halfwidth_voiced_width = 2
     && S.clamp_text ~width:2 "ｶﾞ" = "ｶﾞ");
    ("ellipsis_counts_toward_width_only_when_there_is_overflow",
     S.clamp_text ~width:1 "abcde" = "…"
     && S.clamp_text ~width:4 "abcde" = "abc…"
     && S.clamp_text ~width:5 "abcde" = "abcde"
     && S.clamp_text ~width:4 "a界bc" = "a界…"
     && not (S.ellipsis_needed ~width:5 "abcde"));
    ("zero_width_fragments_do_not_style_the_ellipsis_or_add_row_gaps",
     S.zero_width_gap ~fragment_width:0
     && not (S.zero_width_gap ~fragment_width:1)
     && S.clamp_text ~width:4 "abcde" = "abc…");
    ("single_line_view_marks_vertical_overflow",
     (* D frozen overflow marker state. *)
     S.single_line_overflow ~rows:2
     && not (S.single_line_overflow ~rows:1)
     && S.clamp_text ~width:4 "overflow" = "ove…");
    (* ---- wrapping (10) ---- *)
    ("trivial_unstyled_no_indents_wide_width",
     S.wrap_plain ~width:10 "hello" = [ "hello" ]);
    ("simple_unstyled_wrap_narrow_width",
     S.wrap_plain ~width:5 "hello world" = [ "hello"; "world" ]);
    ("with_initial_and_subsequent_indents",
     S.wrap_text ~width:8 ~initial_indent:"- "
       ~subsequent_indent:"  " ~break_words:true
       ~hyphen_split:false "hello world foo"
     = [ "- hello"; "  world"; "  foo" ]);
    ("empty_input_yields_single_empty_line",
     S.wrap_plain ~width:10 "" = [ "" ]);
    ("leading_spaces_preserved_on_first_line",
     S.wrap_plain ~width:8 "   hello" = [ "   hello" ]);
    ("multiple_spaces_between_words_dont_start_next_line_with_spaces",
     S.wrap_plain ~width:8 "hello   world"
     = [ "hello"; "world" ]);
    ("break_words_false_allows_overflow_for_long_word",
     S.wrap_text ~width:5 ~initial_indent:""
       ~subsequent_indent:"" ~break_words:false
       ~hyphen_split:false "supercalifragilistic"
     = [ "supercalifragilistic" ]);
    ("hyphen_splitter_breaks_at_hyphen",
     S.wrap_text ~width:7 ~initial_indent:""
       ~subsequent_indent:"" ~break_words:true
       ~hyphen_split:true "hello-world"
     = [ "hello-"; "world" ]);
    ("indent_consumes_width_leaving_one_char_space",
     S.wrap_text ~width:4 ~initial_indent:">>>>"
       ~subsequent_indent:"--" ~break_words:true
       ~hyphen_split:false "hello"
     = [ ">>>>h"; "--el"; "--lo" ]);
    ("wide_unicode_wraps_by_display_width",
     S.wrap_plain ~width:4 "😀😀😀" = [ "😀😀"; "😀" ]);

    (* ---- vt100_history suite (7) ---- *)
    ("basic_insertion_no_wrap",
     S.insert_history_rows ~width:80 [ "first"; "second" ]
     = [ "first"; "second" ]);
    ("long_token_wraps",
     S.history_rows ~width:5 "abcdefghij" = [ "abcde"; "fghij" ]);
    ("emoji_and_cjk",
     S.history_rows ~width:4 "你好世界" = [ "你好"; "世界" ]
     && S.display_width "😀" = 2);
    ("mixed_ansi_spans",
     S.strip_ansi "\x1b[31mred\x1b[0m+plain" = "red+plain"
     && S.strip_ansi "a\x1b]8;;https://evil\x07b" = "ab");
    ("cursor_restoration",
     S.cursor_after_insert ~before:(0, 0) ~rows_written:5
     = (0, 0));
    ("word_wrap_no_mid_word_split",
     S.history_rows ~width:11 "hello brave world"
     = [ "hello brave"; "world" ]);
    ("em_dash_and_space_word_wrap",
     let rows = S.history_rows ~width:8 "word — next word" in
     List.for_all (fun r -> S.display_width r <= 8) rows
     && List.exists (fun r -> contains r "—") rows);

    (* ---- streaming code_fence_render (5) ---- *)
    ("growing_code_fences_preserve_styles_unicode_links_and_blank_lines",
     (* D frozen: prefix lines incl. blank survive. *)
     let st =
       S.fence_append S.fence_closed
         [ "```rust"; "let s = \"héllo\";"; "";
           "let u = \"https://example.com\";" ]
     in
     st.S.open_fence <> None
     && st.S.rendered_prefix
        = [ "let s = \"héllo\";"; "";
            "let u = \"https://example.com\";" ]
     && (S.fence_append st [ "```" ]).S.open_fence = None);
    ("long_open_fence_retains_its_rendered_prefix",
     let st =
       S.fence_append S.fence_closed
         [ "```"; "fn first() {}"; "fn second() {}" ]
     in
     List.hd st.S.rendered_prefix = "fn first() {}"
     && st.S.open_fence <> None
     && (S.fence_append st [ "}"; "```" ]).S.open_fence = None);
    ("ambiguous_and_normalized_fences_use_canonical_semantics",
     S.canonical_fence "  ```rust  " = Some "```rust"
     && S.canonical_fence "not a fence" = None);
    ("crossing_a_highlight_limit_removes_previously_highlighted_colors",
     (S.fence_highlight S.fence_closed ~bytes:200 ~limit:100)
       .S.highlighted
     = false
     && (S.fence_highlight S.fence_closed ~bytes:50 ~limit:100)
          .S.highlighted);
    ("recomputing_after_resize_or_mode_change_drops_fence_state",
     let st =
       S.fence_append S.fence_closed [ "```rust"; "fn first() {}" ]
     in
     st.S.open_fence <> None
     && (S.fence_recompute st).S.open_fence = None
     && (S.fence_append (S.fence_recompute st)
           [ "```rust"; "fn again() {}" ])
          .S.open_fence
        <> None);

    (* ---- streaming mermaid (3) ---- *)
    ("mermaid_stream_closes_resizes_and_preserves_raw_source",
     (* D frozen: raw source preserved across resize. *)
     let src = "```mermaid\ngraph TD\n  A --> B\n```" in
     let st = S.mermaid_open ~prefix_len:0 src in
     S.mermaid_mutable st
     && S.mermaid_original_source (S.mermaid_close st) = src
     && not (S.mermaid_mutable (S.mermaid_close st)));
    ("mermaid_holdback_tracks_nested_blocks_after_normalized_markdown",
     let st = S.mermaid_open ~prefix_len:10 "diagram" in
     let nested = S.mermaid_nest st in
     nested.S.mutable_fence_start = Some 10
     && S.mermaid_mutable (S.mermaid_close nested)
     && not (S.mermaid_mutable (S.mermaid_close (S.mermaid_close nested))));
    ("mermaid_controller_keeps_diagram_mutable_and_returns_original_source",
     let src = "graph TD\n  A --> B" in
     let st = S.mermaid_open ~prefix_len:0 src in
     let committed, held =
       S.commit_tail ~mutable_:(S.mermaid_mutable st)
         [ "graph TD"; "  A --> B" ]
     in
     committed = [] && held = [ "graph TD"; "  A --> B" ]
     && S.mermaid_original_source st = src
     && fst
          (S.commit_tail ~mutable_:false [ "graph TD" ])
        = [ "graph TD" ]);
  ]
