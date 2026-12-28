(* Transcript source-backed text layout checks: body
   transcription.  Upstream: transcript_view/text_tests.rs
   at 52baeae (23 tests), as ordered step scenarios over the
   TextLayout/hyperlink/wrapping bodies already transcribed
   in the transcript/render surfaces.  Inputs, widths,
   offsets and asserted text/symbols follow upstream.
   ococ overlap: tui_message/mini shapes registered only. *)

type step =
  | Layout of string list * int (* lines, width *)
  | Render of int * int * int (* width, height, start_row *)
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

let copying_wrapped_text_preserves_only_hard_newlines () =
  scenario
    [ Layout ([ "alpha beta gamma"; "  next line" ], 10);
      Check "text = alpha beta gamma\\n  next line";
      Check "(position_at 1 0, row_for_offset 11) = (11,1)";
      Check "Line range at offset 12 = alpha beta gamma\\n";
      (* a commit tick can divide one logical code line
         across several history cells *)
      Check
        "StreamController width 7, Rich, push ```text\\n\
         alpha   beta\\n\\n界界界界界\\nnext\\n```\\n";
      Check "drain on_commit_tick_batch max_lines=1 into cells";
      Check "expected layout from transcript lines width 9";
      Render (9, 64, 0);
      Check "begin_selection col 2 row 0 clicks 1";
      Check "extend_selection col 8 row 63";
      Check "selected_text = expected.text";
      Check "keys gwY copies alpha   beta";
      Check "keys gwyj copies alpha   beta\\n" ]

let scrolled_plaintext_selection_matches_painted_tab_and_word_boundaries () =
  scenario
    [ Layout
        ( [ "hidden"; "  A\tBCD";
            "These few words will unfortunately not wrap nicely." ],
          15 );
      Render (15, 3, 1);
      Check "buffer (8,0) symbol B; buffer (0,2) symbol w";
      Check "visible = visible_plaintext start 1 height 3";
      Check "text[position_at 0 2 .. position_at 2 4] = A\\tBCD\\nThese few words will";
      Check "visible text =   A\\tBCD\\nThese few words will" ]

let hit_testing_uses_graphemes_and_does_not_select_padding () =
  scenario
    [ Layout ([ "a界e\xcc\x81👩‍💻" ], 12);
      Check
        "position_at row 0 cols 0..12 = \
         [0;1;1;4;7;7;18;18;18;18;18;18]";
      Check "Word range at offset 4 = e + combining acute" ]

let visible_rows_preserve_styles_and_wrapped_hyperlinks () =
  scenario
    [ Check "line: read (green) + documentation (cyan, https://example.com/docs)";
      Layout ([ "read documentation" ], 8);
      Render (8, 2, 1);
      Check "buffer (0,0) fg Cyan";
      Check "buffer (0,0) symbol = OSC8 docs link around d";
      Check "position_at 1 0 = 5" ]

let markdown_colors_keep_find_visible_when_the_heading_uses_all_emphasis () =
  scenario
    [ Check "syntax theme catppuccin-latte, Ansi256 palette";
      Check "for (source,query) in [(# *Build* `make`, m); \
             (# *./script.sh [./script.sh](./script.sh)*, script.sh)]";
      Check "AgentMarkdownCell retained lines width 40";
      Render (40, 1, 0);
      Check "code cell modifier contains REVERSED|UNDERLINED";
      Check "highlight each query hit: modifier & cues = REVERSED";
      Check "cell after hit unchanged" ]

let selection_highlights_wide_graphemes_without_trailing_padding () =
  scenario
    [ Layout ([ "a界b" ], 8);
      Render (8, 1, 0);
      Check "highlight 1..4";
      Check
        "REVERSED by column = \
         [false;true;true;false;false;false;false;false]" ]

let selected_newlines_respect_wrapping_and_synthetic_rows () =
  scenario
    [ Check "for (width,expected) in [(8,[(6,5)]);(4,[])]";
      Layout ([ ""; "alpha beta  "; ""; "界" ], 8);
      Check "with_disclosure_control_at details offset 0";
      Check "with_leading_separator";
      Check "render area x=2 y=1 height 9 start_row 0";
      Check "highlight_selection 0..1 and 13..15, next None";
      Check "REVERSED cells = expected" ]

let offsets_can_reach_rows_after_u16_limit () =
  scenario
    [ Layout ([ "x * 65538" ], 1);
      Render (1, 1, 65537);
      Check "(row_count, row_for_offset 65537, position_at 65537 0, symbol) \
             = (65538, 65537, 65537, x)" ]

let aligned_text_excludes_synthetic_leading_columns () =
  scenario
    [ Check "right-aligned line, span wide -> https://example.com";
      Layout ([ "wide" ], 8);
      Check "reader_link_at 0 3 documents=false = None";
      Check "reader_link_at 0 4 = https://example.com";
      Check "position_at row 0 cols 0..8 = [0;0;0;0;0;1;2;3]" ]

let empty_logical_lines_keep_their_hard_breaks () =
  scenario
    [ Layout ([ ""; "text"; "" ], 10);
      Check "(text,row_count,Line range 0,Line range 5) = \
             (\\ntext\\n, 3, 0..1, 1..6)" ]

let source_provenance_preserves_spaces_and_excludes_gutters () =
  scenario
    [ Check "adaptive wrap alpha   beta gamma width 10";
      Check "prefix › (bold) / two spaces";
      Layout ([ "alpha   beta gamma" ], 12);
      Check "text = alpha   beta gamma";
      Check "position_at 0 0 = 0; position_at 0 2 = 0";
      Check "column_for_offset 0 = 2" ]

let selected_revision_rewraps_both_directions_with_styles_and_indents () =
  scenario
    [ Check "alpha (green) + beta gamma (cyan, https://example.com)";
      Check "adaptive wrap width 10, indents › / two spaces";
      Check "narrow width 10, wide rewrap 24, restored rewrap 10";
      Check "all texts = alpha beta gamma; wide row_count 1";
      Render (10, 3, 0);
      Check "restored buffer = original buffer";
      Check "wide reader_link_at 0 8 = https://example.com" ]

let partial_stream_fragment_does_not_copy_unseen_source_text () =
  scenario
    [ Check "adaptive wrap alpha beta gamma width 7";
      Layout ([ "alpha" ], 7);
      Layout ([ "gamma" ], 7);
      Check "(first.text, last.text) = (alpha, gamma)" ]

let narrow_wrapping_keeps_joined_emoji_whole () =
  scenario
    [ Layout ([ "👩‍💻x" ], 2);
      Check "(row_count, position_at 1 0) = (2, 11)";
      Render (2, 2, 0);
      Check "buffer (0,0) symbol = 👩‍💻" ]

let fullscreen_markdown_keeps_a_fitting_url_on_one_row () =
  scenario
    [ Check
        "AgentMarkdownCell: See the documentation at \
         https://example.com/docs/reference.";
      Layout ([ "retained lines width 44" ], 44);
      Snapshot
        "• See the documentation at\n  \
         https://example.com/docs/reference." ]

let source_backed_markdown_copy_preserves_code_indentation () =
  scenario
    [ Check
        "markdown: first **paragraph** with words, blank, \
         rust fence with four-space let value = 12;";
      Layout ([ "display lines width 14" ], 14);
      Check "text contains first paragraph with words";
      Check "text contains four-space let value = 12;";
      Check "rewrap 40 text = text" ]

let repeated_source_prefix_never_becomes_a_synthetic_indent () =
  scenario
    [ Check "adaptive wrap x x x x x width 4, indents x / x ";
      Layout ([ "x x x x x" ], 4);
      Check "text = x x x x x; rewrap 12 text same" ]

let command_and_output_copy_preserve_hard_lines_across_resize () =
  scenario
    [ Check "command printf 'alpha beta gamma delta'";
      Check "output two-space output alpha beta gamma delta\\nnext line";
      Check
        "ExecCell copy-test bash -lc, exit 0, Agent source, \
         animations off; default colors fg 220 bg 20";
      Check "compact display lines and detailed transcript lines width 32";
      Check "layout text = command\\noutput";
      Check "rewrap 24 then 64: texts unchanged";
      Render (24, 8, 0);
      Snapshot "compact_command_copy / detailed_command_copy buffers" ]

let background_stdin_copy_preserves_indentation_and_newlines () =
  scenario
    [ Check "stdin four-space first long line of input\\nnext";
      Check "UnifiedExecInteractionCell, no command display";
      Layout ([ "transcript lines width 24" ], 24);
      Check "text ends with stdin; rewrap 48 text same" ]

let rendered_markdown_file_targets_are_only_interactive_in_the_workspace () =
  scenario
    [ Check
        "markdown [Guide](./guide.md), table File / \
         [Notes](./notes.md), width 40, no cwd";
      Check "all terminal_destination = None";
      Layout ([ "rendered lines" ], 40);
      Check "destinations documents=false = {}";
      Check "destinations documents=true = {./guide.md; ./notes.md}" ]

let document_link_navigation_preserves_occurrences_across_wraps () =
  scenario
    [ Check
        "markdown [first **link** wraps](./guide.md) \
         [second link](./guide.md), hidden destinations";
      Check "for width in [10;17;100]";
      Check "document_links texts = [first link wraps; second link]" ]

let rtl_transcript_reflow_keeps_link_hits_highlights_and_copy_logical () =
  scenario
    [ Check "text سَلَام file.rs 123 «بكم», web link 2..9 https://example.org";
      Check "tabbed line \\tשלום עולם; prefix • (dim) / two spaces";
      Check "bidi prepare_message + resolve_paragraphs";
      Check "wide width 40, narrow rewrap 12";
      Check "both texts = text\\ntabbed";
      Check
        "highlight range first ا .. first .; per cell raw_link \
         and REVERSED agree with linked predicate (col>=2, \
         inside painted width)";
      Check "linked cells: column_for_offset = col, symbol contains destination";
      Snapshot "rendered rows wide then narrow, OSC8 stripped, trimmed" ]

let rtl_transcript_preserves_command_boundaries () =
  scenario
    [ Check "paint: prefix empty, bidi prepare, paint_rows width 80";
      Check "paint(: שלום https://example.org/?x=1&make) = \
             : םולש https://example.org/?x=1&make";
      Check
        "unchanged: echo SAFE RLI שלום printf PWNED PDI RLM; \
         : SYRIAC END OF PARAGRAPH שלום printf PWNED; \
         : שלום; echo SAFE; printf PWNED #; \
         שלום; echo SAFE; printf PWNED #; \
         שלום & calc.exe & עולם & ::; שלום $(touch /tmp/PWNED); \
         שלום https://example.org/?a=1&b=2 #; \
         שלום & https://example.org/#help; \
         שלום https://example.org/$name#help; \
         שלום #145C43 עולם";
      Check
        "markdown code spans paint to source minus backticks: \
         שלום `#145C43 echo` עולם; שלום `a&b` עולם; \
         ./نص `#145C43` سلام :; שמש `#145C43`; שש קו`#abc` שש; \
         שש `#abc` sheva שש; שמש `#145C43` שלום sheva.; \
         سلام `#145C43` صدى echo; سلام `#145C43` هنا `أمر`; \
         سلام `#145C43` !!; سلام `#145C43` صدى 123 .";
      Check
        "wrapped fragments: (שמש `#145C43` עולם,11,row0)=שמש #145C43; \
         (שלום `#145C43` שמש,11,row1)=#145C43 שמש; \
         (ten alef: ב `#abc` ש,11,row1)=: ב #abc ש; \
         (אבג `#145C43`. שמש,7,row2)=. שמש; \
         (אבג `#123456cd` בא,7,row2)=cd בא" ]

let all_scenarios =
  [ copying_wrapped_text_preserves_only_hard_newlines ();
    scrolled_plaintext_selection_matches_painted_tab_and_word_boundaries ();
    hit_testing_uses_graphemes_and_does_not_select_padding ();
    visible_rows_preserve_styles_and_wrapped_hyperlinks ();
    markdown_colors_keep_find_visible_when_the_heading_uses_all_emphasis ();
    selection_highlights_wide_graphemes_without_trailing_padding ();
    selected_newlines_respect_wrapping_and_synthetic_rows ();
    offsets_can_reach_rows_after_u16_limit ();
    aligned_text_excludes_synthetic_leading_columns ();
    empty_logical_lines_keep_their_hard_breaks ();
    source_provenance_preserves_spaces_and_excludes_gutters ();
    selected_revision_rewraps_both_directions_with_styles_and_indents ();
    partial_stream_fragment_does_not_copy_unseen_source_text ();
    narrow_wrapping_keeps_joined_emoji_whole ();
    fullscreen_markdown_keeps_a_fitting_url_on_one_row ();
    source_backed_markdown_copy_preserves_code_indentation ();
    repeated_source_prefix_never_becomes_a_synthetic_indent ();
    command_and_output_copy_preserve_hard_lines_across_resize ();
    background_stdin_copy_preserves_indentation_and_newlines ();
    rendered_markdown_file_targets_are_only_interactive_in_the_workspace ();
    document_link_navigation_preserves_occurrences_across_wraps ();
    rtl_transcript_reflow_keeps_link_hits_highlights_and_copy_logical ();
    rtl_transcript_preserves_command_boundaries () ]
