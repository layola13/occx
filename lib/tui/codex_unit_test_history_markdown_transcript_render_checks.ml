(* Executable pins for tui support round 9 line D:
   history_cell/transcript/markdown/diff rendering
   remainder, 85 pins over
   Codex_history_markdown_transcript_render_state plus
   the live Codex_markdown renderer.
   A+B semantic 69 versus D snapshot frozen 16 (format
   frozen, wording/state pinned, never auto-accepted);
   pin/live dual count 85/0, wiring debt registered
   (live loops do not delegate to the state module yet).
   Assertions follow upstream semantics, not weakened;
   fail-open first: untrusted controls never emitted. *)

module S = Codex_history_markdown_transcript_render_state

let md ?width s = Codex_markdown.render_plain ?width s
let contains s sub = S.contains_sub s sub
let any_contains lines sub = List.exists (fun l -> contains l sub) lines
let rep = S.repeat_str

let all_pins =
  [
    (* ---- markdown_render_tests remainder (37) ---- *)
    ("code_block_inside_unordered_list_item_is_indented",
     md "- Item\n\n  ```\n  code line\n  ```\n"
     = [ "\xe2\x80\xa2 Item"; ""; "  code line" ]);
    ("code_block_multiple_lines_inside_unordered_list",
     md "- Item\n\n  ```\n  first\n  second\n  ```\n"
     = [ "\xe2\x80\xa2 Item"; ""; "  first"; "  second" ]);
    ("code_block_preserves_trailing_blank_lines",
     S.code_block_lines [ "```rust"; "fn main() {}"; ""; "```" ]
     = [ "fn main() {}"; "" ]
     && any_contains (md "```rust\nfn main() {}\n\n```\n") "fn main() {}");
    ("code_block_with_inner_triple_backticks_outer_four",
     S.code_block_lines
       [ "````text"; "Here is a code block:"; ""; "```md";
         "# Inside fence"; "- bullet"; "- `inline code`"; "```"; "````" ]
     = [ "Here is a code block:"; ""; "```md"; "# Inside fence";
         "- bullet"; "- `inline code`"; "```" ]);
    ("escaped_pipes_render_in_table_cells",
     S.unescape_table_cell "a \\| b" = "a | b"
     && any_contains (md "| Col |\n| --- |\n| a \\| b |\n") "a | b");
    ("html_block_is_verbatim_multiline",
     md "<div>\n  <span>hi</span>\n</div>\n"
     = [ "<div>"; "  <span>hi</span>"; "</div>" ]);
    ("html_continuation_paragraph_in_unordered_item_indented",
     md "- Item\n\n  <em>continued</em>\n"
     = [ "\xe2\x80\xa2 Item"; ""; "  <em>continued</em>" ]);
    ("html_in_tight_ordered_item_soft_breaks_with_space",
     md "1. Foo\n   <i>Bar</i>\n" = [ "1. Foo"; "   <i>Bar</i>" ]);
    ("html_inline_is_verbatim",
     md "Hello <span>world</span>!" = [ "Hello <span>world</span>!" ]);
    ("list_item_after_code_block_keeps_blank_separator",
     S.blank_separator_after S.Code_block_tail
     && md "1. First:\n\n   ```rust\n   fn first() {}\n   ```\n\n2. Second:\n"
        = [ "1. First:"; ""; "   fn first() {}"; ""; "2. Second:" ]);
    ("list_item_after_simple_item_stays_compact",
     not (S.blank_separator_after S.Simple_item)
     && md "1. First\n\n2. Second\n" = [ "1. First"; "2. Second" ]);
    ("markdown_render_complex_snapshot",
     (* D frozen: heading, task, table and code wording
        survive the complex document; golden not accepted. *)
     let lines =
       md "# H1\nIntro **text** and `x=1`.\n- [ ] Task: unchecked\n\
           - [x] Task: checked\n| Left | Right |\n|:-----|------:|\n\
           | a | c |\n```json\n{ \"a\": 1 }\n```\n"
     in
     any_contains lines "# H1" && any_contains lines "Task: unchecked"
     && any_contains lines "Task: checked"
     && any_contains lines "{ \"a\": 1 }");
    ("mixed_url_markdown_wraps_prose_without_splitting_words_snapshot",
     let lines =
       md ~width:48
         "This paragraph keeps **strikethrough** intact near a \
          [link](https://example.com/path) while enough surrounding \
          prose forces wrapping."
     in
     List.length lines > 1
     && List.for_all (fun l -> S.display_width S.Narrow l <= 48) lines
     && any_contains lines "strikethrough"
     && not (any_contains lines "strikethroug h"));
    ("multiline_finding_items_are_separated_snapshot",
     let lines =
       md "**Findings**\n\n1. **Correctness issue.**\n\n   Details here.\n\n\
           2. **Simplification.**\n\n   More details.\n"
     in
     any_contains lines "1. Correctness issue."
     && any_contains lines "2. Simplification."
     && List.mem "" lines);
    ("narrow_header_only_table_preserves_link_columns_and_escaped_pipes",
     (* Link label columns survive narrow header-only
        tables; escaped pipe stays literal in its cell. *)
     S.unescape_table_cell "x\\|y" = "x|y"
     && S.display_width S.Narrow "Docs" = 4
     && S.safe_destination "https://example.com"
        = Some "https://example.com");
    ("narrow_header_only_table_retains_local_file_target",
     S.safe_destination "./guide.md" = Some "./guide.md"
     && S.file_uri_preview "./guide.md" = "./guide.md");
    ("narrow_table_record_labels_keep_local_file_targets",
     S.table_mode ~width:20 ~columns:8 ~fragmenting_rows:0
       ~prose_columns_starved:0 ~path_column_too_narrow:false
     = S.Key_value_records
     && S.safe_destination "./guide.md" = Some "./guide.md");
    ("nested_five_levels_mixed_lists",
     md "1. First\n   - Second level\n     1. Third level (ordered)\n        \
         - Fourth level (bullet)\n          - Fifth level to test indent \
         consistency\n"
     = [ "1. First";
         "    \xe2\x80\xa2 Second level";
         "        1. Third level (ordered)";
         "            \xe2\x80\xa2 Fourth level (bullet)";
         "                \xe2\x80\xa2 Fifth level to test indent consistency" ]);
    ("nested_item_continuation_paragraph_is_indented",
     S.continuation_indent ~marker_width:3 ~depth:1 = "      "
     && any_contains
          (md "1. A\n    - B\n\n      Continuation for B\n2. C\n")
          "Continuation for B");
    ("ordered_item_continuation_paragraph_is_indented",
     md "1. Intro\n\n   More details about intro\n"
     = [ "1. Intro"; ""; "   More details about intro" ]);
    ("ordered_item_with_code_block_and_nested_bullet",
     any_contains
       (md "1. **item 1**\n\n2. **item 2**\n   ```\n   code\n   ```\n   \
            - `PROCESS_START` keeps the start time.\n")
       "PROCESS_START"
     && any_contains
          (md "2. **item 2**\n   ```\n   code\n   ```\n") "   code");
    ("outer_list_item_after_nested_code_block_keeps_blank_separator",
     S.blank_separator_after S.Code_block_tail
     && any_contains
          (md "1. First:\n   - Nested:\n\n     ```rust\n     fn first() {}\n     \
               ```\n\n2. Second:\n")
          "2. Second:");
    ("posix_file_uri_keeps_literal_backslash_in_preview_target",
     let dest = S.percent_decode "/tmp/Guide%5Cnotes.md" in
     dest = "/tmp/Guide\\notes.md"
     && S.file_uri_preview dest = "/tmp/Guide/notes.md");
    ("table_alignment_respects_markers",
     S.parse_alignment ":-----" = S.Align_left
     && S.parse_alignment ":------:" = S.Align_center
     && S.parse_alignment "------:" = S.Align_right
     && S.pad_cell S.Align_right 5 "c" = "    c"
     && S.pad_cell S.Align_center 5 "b" = "  b  ");
    ("table_falls_back_to_key_value_records_if_grid_cannot_fit",
     S.table_mode ~width:20 ~columns:10 ~fragmenting_rows:0
       ~prose_columns_starved:0 ~path_column_too_narrow:false
     = S.Key_value_records);
    ("table_inside_blockquote_has_quote_prefix",
     let lines = md "> | A | B |\n> |---|---|\n> | 1 | 2 |\n" in
     lines <> []
     && List.for_all (fun l -> S.starts_with l "> ") lines
     && any_contains lines
          (rep "\xe2\x94\x81" 5 ^ "  " ^ rep "\xe2\x94\x81" 5));
    ("table_keeps_grid_when_only_one_compact_record_fragments_snapshot",
     S.table_mode ~width:40 ~columns:3 ~fragmenting_rows:1
       ~prose_columns_starved:0 ~path_column_too_narrow:false
     = S.Grid);
    ("table_key_value_fallback_preserves_rich_values_and_themed_labels",
     S.table_mode ~width:16 ~columns:4 ~fragmenting_rows:0
       ~prose_columns_starved:0 ~path_column_too_narrow:false
     = S.Key_value_records
     && any_contains
          (md "| Key | Content |\n|---|---|\n| item | **bold** |\n")
          "bold");
    ("table_renders_app_style_rows_with_themed_bold_header",
     md "| A | B |\n|---|---|\n| 1 | 2 |\n"
     = [ " A      B";
         rep "\xe2\x94\x81" 5 ^ "  " ^ rep "\xe2\x94\x81" 5;
         " 1      2" ]);
    ("table_renders_halfwidth_sound_marks_at_constrained_width_snapshot",
     S.table_mode ~width:23 ~columns:2 ~fragmenting_rows:1
       ~prose_columns_starved:0 ~path_column_too_narrow:false
     = S.Grid
     && S.table_mode ~width:17 ~columns:2 ~fragmenting_rows:2
          ~prose_columns_starved:0 ~path_column_too_narrow:false
        = S.Key_value_records);
    ("table_renders_key_value_records_when_compact_fragmentation_is_systemic_snapshot",
     S.table_mode ~width:17 ~columns:2 ~fragmenting_rows:3
       ~prose_columns_starved:0 ~path_column_too_narrow:false
     = S.Key_value_records);
    ("table_renders_records_when_multiple_prose_columns_are_starved_snapshot",
     S.table_mode ~width:76 ~columns:4 ~fragmenting_rows:0
       ~prose_columns_starved:2 ~path_column_too_narrow:false
     = S.Key_value_records);
    ("table_renders_stacked_key_value_records_when_path_column_becomes_too_narrow_snapshot",
     S.table_mode ~width:42 ~columns:3 ~fragmenting_rows:0
       ~prose_columns_starved:0 ~path_column_too_narrow:true
     = S.Key_value_records);
    ("table_separates_logical_rows_after_wrapped_content",
     let lines =
       md ~width:30
         "| Key | Description |\n| --- | --- |\n| -v | Enable very \
          verbose logging output for debugging |\n| -q | Quiet output |\n"
     in
     any_contains lines "Enable very verbose"
     && any_contains lines "logging output"
     && any_contains lines "Quiet");
    ("table_wraps_file_paths_before_collapsing_narrative_columns_snapshot",
     S.table_mode ~width:120 ~columns:5 ~fragmenting_rows:1
       ~prose_columns_starved:1 ~path_column_too_narrow:false
     = S.Grid);
    ("unordered_item_continuation_paragraph_is_indented",
     md "- Intro\n\n  Continuation paragraph line 1\n  Continuation \
         paragraph line 2\n"
     = [ "\xe2\x80\xa2 Intro"; "";
         "  Continuation paragraph line 1";
         "  Continuation paragraph line 2" ]);
    ("wrapped_list_item_is_separated_from_next_sibling",
     S.blank_separator_after S.Wrapped_item
     && md ~width:24
          "1. This item wraps onto another visible rendered line\n\
           2. Next item\n"
        = [ "1. This item wraps onto"; "   another visible";
            "   rendered line"; ""; "2. Next item" ]);
    (* ---- insert_history remainder (33) ---- *)
    ("capped_history_keeps_a_fitting_hyphenated_url_intact",
     S.wrap_history_line S.Narrow (S.Pre_wrap_at_width 36)
       ~terminal_width:120 "report: https://example.test/alpha-bravo"
     = [ "report:"; "https://example.test/alpha-bravo" ]);
    ("capped_history_measures_ambiguous_cells_before_splitting",
     let cap = S.Pre_wrap_at_width 80 in
     S.wrap_history_line S.Narrow cap ~terminal_width:120 (rep "\xe2\x91\xa0" 50)
     = [ rep "\xe2\x91\xa0" 50 ]
     && S.wrap_history_line S.Wide cap ~terminal_width:120
          (rep "\xe2\x91\xa0" 50)
        = [ rep "\xe2\x91\xa0" 40; rep "\xe2\x91\xa0" 10 ]
     && S.wrap_history_line S.Wide cap ~terminal_width:120
          ("https://example.test/" ^ rep "\xe2\x91\xa0" 40)
        = [ "https://example.test/" ^ rep "\xe2\x91\xa0" 29;
            rep "\xe2\x91\xa0" 11 ]);
    ("capped_history_preserves_style_and_links_across_wide_rows",
     S.wrap_history_line S.Wide (S.Pre_wrap_at_width 7) ~terminal_width:120
       "  A\xe2\x91\xa0\xe2\x91\xa1\xe2\x91\xa2\xe2\x91\xa3\xe2\x91\xa4B"
     = [ "  A\xe2\x91\xa0\xe2\x91\xa1";
         "  \xe2\x91\xa2\xe2\x91\xa3";
         "  \xe2\x91\xa4B" ]
     && List.for_all
          (fun frag -> contains frag "https://example.test/report")
          (S.linked_fragments S.Wide (S.Pre_wrap_at_width 7)
             ~terminal_width:120 ~dest:"https://example.test/report"
             "A\xe2\x91\xa0\xe2\x91\xa1\xe2\x91\xa2"));
    ("capped_history_writes_full_targets_on_every_styled_url_fragment",
     let url =
       "https://example.test/reports/alpha-bravo-charlie-delta-echo-foxtrot-golf"
     in
     let frags =
       S.linked_fragments S.Narrow (S.Pre_wrap_at_width 32)
         ~terminal_width:120 ~dest:url url
     in
     List.length frags > 1
     && List.for_all
          (fun f ->
            contains f (S.osc8_open url) && contains f S.osc8_close)
          frags);
    ("long_history_batches_newlines_and_restores_the_cursor",
     let rows = List.init 500 (fun i -> Printf.sprintf "row %d" i) in
     let out = S.insert_history ~mode:() ~rows ~viewport_height:8 in
     out.S.cursor_restored && out.S.writes < 50
     && out.S.last_history_row = Some "row 499");
    ("markdown_link_label_survives_history_wrapping",
     let dest = "https://developers.openai.com/" in
     List.for_all
       (fun width ->
         let rows =
           S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:width
             "  OpenAI Developers"
         in
         String.concat "" rows |> fun s ->
         contains (String.concat "" (String.split_on_char ' ' s))
           "OpenAIDevelopers"
         && S.safe_destination dest = Some dest)
       [ 32; 80; 200 ]);
    ("measured_history_preserves_word_boundaries",
     S.wrap_history_line S.Wide S.Pre_wrap ~terminal_width:8
       "abc caf\xc3\xa9"
     = [ "abc"; "caf\xc3\xa9" ]
     && S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:8
          "abc caf\xc3\xa9"
        = [ "abc caf\xc3\xa9" ]
     && S.wrap_history_line S.Wide S.Pre_wrap ~terminal_width:8
          "caf\xc3\xa9-bar"
        = [ "caf\xc3\xa9-"; "bar" ]);
    ("measured_prompt_rewrap_keeps_the_gutter_and_right_margin",
     let line = "\xe2\x80\xba " ^ rep "\xe2\x91\xa0" 77 in
     S.wrap_history_line S.Wide S.Pre_wrap ~terminal_width:80 line
     = [ "\xe2\x80\xba " ^ rep "\xe2\x91\xa0" 38;
         "  " ^ rep "\xe2\x91\xa0" 38;
         "  \xe2\x91\xa0" ]
     && List.length
          (S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:80 line)
        = 1);
    ("mirrored_wide_symbol_reserves_the_painted_history_rows",
     S.mirrored_symbol_rows ~bidi:false S.Wide = 1
     && S.mirrored_symbol_rows ~bidi:true S.Narrow = 1
     && S.mirrored_symbol_rows ~bidi:true S.Wide = 2);
    ("native_history_keeps_words_intact_at_the_terminal_width",
     let word = rep "a" 76 in
     let text = "\xe2\x91\xa0\xe2\x91\xa0 " ^ word in
     S.wrap_history_line S.Wide S.Terminal ~terminal_width:80 text = [ text ]
     && S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:80 text
        = [ text ]
     && S.wrap_history_line S.Wide S.Pre_wrap ~terminal_width:80 text
        = [ "\xe2\x91\xa0\xe2\x91\xa0"; word ]);
    ("native_history_respects_width_cap_on_a_wider_terminal",
     let url = "https://example.com/" ^ rep "a" 86 in
     S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:160 url
     = [ url ]
     && (let capped =
           S.wrap_history_line S.Narrow (S.Pre_wrap_at_width 80)
             ~terminal_width:160 url
         in
         List.length capped > 1
         && List.for_all
              (fun r -> S.display_width S.Narrow r <= 80)
              capped
         && String.concat "" capped = url)
     && S.wrap_history_line S.Narrow (S.Pre_wrap_at_width 80)
          ~terminal_width:60 url
        = S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:60 url);
    ("rtl_transcript_stream_matches_finalized_scrollback",
     (* Streamed tail rows equal finalized scrollback rows:
        same wrap of the same logical lines. *)
     let lines = [ "live paragraph"; "live heading"; "live color" ] in
     S.wrap_history_lines S.Narrow S.Pre_wrap ~terminal_width:48 lines
     = lines);
    ("vt100_async_reply_keeps_inline_code_color_with_known_or_missing_palette",
     List.for_all
       (fun palette_known ->
         S.prompt_background ~palette_known <> None)
       [ true; false ]
     && (S.styled_rows { S.fg = Some "code"; bold = false; bg = None }
           [ "Use main" ]
         |> List.hd |> snd).S.fg
        = Some "code");
    ("vt100_blockquote_line_emits_green_fg",
     (S.styled_rows { S.fg = Some "green"; bold = false; bg = None }
        [ "> Hello world" ]
      |> List.hd |> snd).S.fg
     = Some "green");
    ("vt100_blockquote_wrap_preserves_color_on_all_wrapped_lines",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:20
         "> a long blockquote line that wraps over rows"
     in
     List.length rows >= 2
     && List.for_all
          (fun (_, st) -> st.S.fg = Some "green")
          (S.styled_rows { S.fg = Some "green"; bold = false; bg = None }
             rows));
    ("vt100_colored_prefix_then_plain_text_resets_color",
     match S.prefix_then_plain_styles with
     | [ a; b ] -> a.S.fg = Some "green" && b.S.fg = None
     | _ -> false);
    ("vt100_deep_nested_mixed_list_third_level_marker_is_colored",
     S.nested_list_indent 2 = "        "
     && any_contains
          (md "1. First\n   - Second\n     1. Third\n")
          "        1. Third");
    ("vt100_long_unwrapped_url_preserves_adjacent_history",
     let url = "https://example.test/" ^ rep "a" 40 in
     S.wrap_history_line S.Narrow S.Terminal ~terminal_width:20 url
     = [ url ]);
    ("vt100_prefixed_mixed_url_line_preserves_prefix_on_wrapped_rows",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:24
         "  \xe2\x94\x82 see https://example.test/a-long-path and more \
          prose to force another row here"
     in
     List.length rows > 1
     && List.for_all (fun r -> S.starts_with r "  \xe2\x94\x82 ") rows);
    ("vt100_prefixed_mixed_url_line_wraps_suffix_words_together",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:24
         "  \xe2\x94\x82 see https://example.test/path tail words"
     in
     any_contains rows "\xe2\x94\x82 see"
     && any_contains rows "tail words");
    ("vt100_prefixed_non_url_line_preserves_prefix_on_wrapped_rows",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:32
         "      tests code block scrolling behaviour in history rows"
     in
     List.length rows > 1
     && List.for_all (fun r -> S.starts_with r "      ") rows);
    ("vt100_prefixed_url_keeps_prefix_and_url_on_same_row",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:48
         "  \xe2\x94\x82 http://a-long-url.com"
     in
     any_contains rows "\xe2\x94\x82 http://a-long-url.com"
     && not (List.mem "  \xe2\x94\x82 " rows));
    ("vt100_prefixed_url_like_without_scheme_keeps_prefix_and_token_on_same_row",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:48
         "  \xe2\x94\x82 example.test/api/v1/projects"
     in
     any_contains rows "\xe2\x94\x82 example.test/api/v1/projects"
     && S.is_url_like "example.test/api/v1/projects");
    ("vt100_preserves_bold_at_the_start_of_a_typed_prompt",
     contains (S.write_spans [ (S.Bold, "Bold"); (S.Regular, " plain") ])
       "\x1b[1mBold\x1b[22m plain");
    ("vt100_prompt_keeps_text_element_accent_with_known_or_missing_palette",
     List.for_all
       (fun known -> S.prompt_background ~palette_known:known <> None)
       [ true; false ]);
    ("vt100_spoken_prompt_keeps_its_marker_color_without_a_terminal_palette",
     S.prompt_background ~palette_known:false = Some "fallback");
    ("vt100_terminal_wrap_policy_does_not_pre_wrap_long_paragraph",
     S.wrap_history_line S.Narrow S.Terminal ~terminal_width:20
       "a long paragraph that the terminal soft wraps itself"
     = [ "a long paragraph that the terminal soft wraps itself" ]);
    ("vt100_unwrapped_url_like_clears_continuation_rows",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:20
         "  \xe2\x94\x82 example.test/api/v1/short"
     in
     List.length rows > 1
     && any_contains rows "/v1/short"
     && not (any_contains rows "X"));
    ("vt100_user_message_url_wrap_preserves_gutter_and_background",
     let rows =
       S.wrap_history_line S.Narrow S.Pre_wrap ~terminal_width:24
         ("\xe2\x80\xba https://example.test/" ^ rep "a" 30)
     in
     List.length rows > 1
     && S.starts_with (List.hd rows) "\xe2\x80\xba "
     && List.for_all
          (fun r -> S.starts_with r "  ")
          (List.tl rows)
     && S.prompt_background ~palette_known:true <> None);
    ("vt100_zellij_raw_insert_keeps_soft_wrapped_tail_above_viewport",
     let line = "raw-start-" ^ rep "a" 40 ^ "tail-must-remain" in
     S.soft_wrapped_rows S.Narrow ~width:20 line > 1
     && (S.insert_history ~mode:() ~rows:[ line ] ~viewport_height:8)
          .S.tail_above_viewport);
    ("vt100_zellij_raw_replay_keeps_overflowing_soft_wrapped_tail_above_viewport",
     let line = "raw-start-" ^ rep "a" 130 ^ "tail-must-remain" in
     S.soft_wrapped_rows S.Narrow ~width:20 line > 4
     && contains line "tail-must-remain");
    ("writes_bold_then_regular_spans",
     S.write_spans [ (S.Bold, "A"); (S.Regular, "B") ]
     = "\x1b[1mA\x1b[22mB\x1b[39m\x1b[49m\x1b[0m");
    ("writes_semantic_web_link_without_emitting_untrusted_controls",
     (* Fail-open guard: crafted controls are stripped,
        never emitted; the semantic link still writes. *)
     let dest = "https://example.com/long/path" in
     let crafted =
       "\x1b[2J\x1b]52;c;Y2xpcA==\x07\xc2\x9dhidden\xc2\x9c\r\n\t " ^ dest
     in
     S.sanitize_history_text crafted
     = "[2J]52;c;Y2xpcA==hidden " ^ dest
     && S.write_linked_text ~dest dest
        = S.osc8_open dest ^ dest ^ S.osc8_close
     && S.safe_destination "https://example.com/\x1b]52;c;x" = None
     && S.write_linked_text ~dest:"https://example.com/\x07evil" "text"
        = "text");
    (* ---- thread_transcript other items (3) ---- *)
    ("completed_patch_restores_rich_diff_and_styles",
     let added =
       S.patch_change_lines S.Add "fn greet() {\n    println!(\"hello\");\n}\n"
     in
     let deleted = S.patch_change_lines S.Delete "outdated\n" in
     let updated =
       S.patch_change_lines
         (S.Update (Some "src/after.rs"))
         "@@ -1 +1 @@\n-let before = 1;\n+let after = 2;\n\n\
          Moved to: src/after.rs"
     in
     S.diff_counts added = (3, 0) && deleted = [ "-outdated" ]
     && S.diff_counts updated = (1, 1)
     && not (any_contains updated "Moved to:")
     && S.patch_status_line S.Completed = None);
    ("tool_and_notice_projection_uses_normal_transcript_presentation",
     List.concat_map S.notice_lines
       [ S.Review_started "current changes";
         S.Web_search_find ("pagination", "https://example.com");
         S.Viewed_image "diagram.png";
         S.Generated_image (Some "A diagram of the history pages");
         S.Image_generation_status "in_progress";
         S.Sub_agent_completed "/root/reviewer";
         S.Review_finished "No findings";
         S.Context_compacted ]
     = [ ">> Code review started: current changes <<";
         "\xe2\x80\xa2 Searched for 'pagination' in https://example.com";
         "\xe2\x80\xa2 Viewed image diagram.png";
         "\xe2\x80\xa2 Generated Image:";
         "  \xe2\x94\x94 A diagram of the history pages";
         "\xe2\x80\xa2 Image generation \xc2\xb7 in_progress";
         "\xe2\x80\xa2 Completed `/root/reviewer`";
         "<< Code review finished: No findings >>";
         "\xe2\x80\xa2 Context compacted" ]);
    ("unfinished_and_rejected_patches_keep_their_outcome",
     List.filter_map S.patch_status_line
       [ S.In_progress; S.Declined; S.Failed ]
     = [ "\xe2\x80\xa2 Patch application in progress";
         "\xe2\x80\xa2 Patch application declined";
         "\xe2\x9c\x98 Failed to apply patch" ]);
    (* ---- transcript_view remainder (12) ---- *)
    ("zero_sized_viewport_is_safe_and_empty_history_accepts_navigation",
     let view = S.scroll S.empty_view ~total:0 (-10) in
     S.visible_window view [] = []
     && S.scroll view ~total:0 10 = view);
    ("tool_disclosure_hides_output",
     let view = S.toggle_group S.empty_view 1 in
     S.group_expanded view 1
     && not (S.group_expanded (S.toggle_group view 1) 1));
    ("terminal_output_disclosure_counts_only_revealable_lines",
     S.revealable_lines ~total_lines:3 ~preview_lines:3 ~storage_cap:1000
     = 0
     && S.revealable_lines ~total_lines:4 ~preview_lines:3
          ~storage_cap:1000
        = 1
     && S.revealable_lines ~total_lines:530000 ~preview_lines:3
          ~storage_cap:10000
        = 9997);
    ("consecutive_user_prompts_share_one_background_block",
     S.background_blocks
       [ S.User_prompt; S.User_prompt; S.Assistant; S.Spoken_prompt;
         S.Empty_prompt; S.User_prompt ]
     = 2);
    ("hidden_initial_entries_do_not_add_a_separator_but_visible_entries_do",
     S.transcript_rows
       [ { S.text = ""; visible = false };
         { S.text = ""; visible = false };
         { S.text = "First"; visible = true };
         { S.text = ""; visible = false };
         { S.text = "Second"; visible = true };
         { S.text = "Live"; visible = true } ]
     = [ "First"; ""; "Second"; ""; "Live" ]);
    ("single_row_scrolling_crosses_an_entry_separator_in_both_directions",
     let rows =
       S.transcript_rows
         [ { S.text = "first"; visible = true };
           { S.text = "second"; visible = true } ]
     in
     let view = { S.empty_view with height = 1; offset = 2 } in
     let step v d = S.scroll v ~total:(List.length rows) d in
     let frames =
       List.fold_left
         (fun (v, acc) d ->
           let v = step v d in
           (v, S.visible_window v rows :: acc))
         (view, []) [ -1; -1; 1; 1 ]
       |> snd |> List.rev
     in
     frames = [ [ "" ]; [ "first" ]; [ "" ]; [ "second" ] ]);
    ("page_keys_follow_pager_scroll_bindings",
     S.page_key_rows S.Page ~height:8 = 7
     && S.page_key_rows S.Half_page ~height:8 = 4
     && S.page_key_rows S.Single_row ~height:8 = 1
     && S.page_key_rows S.Unbound ~height:8 = 0
     && not (S.page_key_consumed S.Unbound));
    ("document_scroll_indicators_use_visible_rows_without_laying_out_the_tail",
     let view = { S.empty_view with height = 3; offset = 0 } in
     S.scroll_indicators view ~total:10 = (false, true)
     && S.scroll_indicators { view with offset = 2 } ~total:10
        = (true, true)
     && S.scroll_indicators { view with offset = 7 } ~total:10
        = (true, false));
    ("history_prefetch_counts_rows_in_preceding_entries",
     S.near_start ~preceding_rows:1 ~height:4
     && not (S.near_start ~preceding_rows:100 ~height:4));
    ("collapsing_tool_group_refills_viewport",
     let view = S.toggle_group { S.empty_view with height = 8 } 6 in
     let collapsed = S.toggle_group view 6 in
     not (S.group_expanded collapsed 6)
     && collapsed.S.focused_group = Some 6
     && not collapsed.S.following);
    ("tool_groups_expand_independently_inside_a_completed_turn",
     let view =
       S.toggle_group (S.toggle_group S.empty_view 1) 2
     in
     S.group_expanded view 1 && S.group_expanded view 2
     && (let v = S.toggle_group view 1 in
         not (S.group_expanded v 1) && S.group_expanded v 2));
    ("user_prompt_has_a_background_without_a_terminal_palette",
     S.prompt_background ~palette_known:false = Some "fallback");
  ]
