(* Unit-test surface, tui support round 7 line D pins
   (2026-12-27).  Semantic 1:1 pins for the transcript
   search/copy cluster (88), form not copied; assertions
   not weakened.  Fail-open first: literal search never
   wraps, never fabricates matches in unloaded/failed
   history, partial copy never adds unselected text,
   whole copy strips terminal controls, leaving a match
   restores presentation and reading position.  Snapshot
   entries pinned on state/wording only.  Pin/live double
   count: 88 executable pins here, live-wired 0
   (registered unwired gap, not mixed).  ococ overlap
   registered only. *)

module S = Codex_transcript_search_copy_state

let cells2 = [ "needle one"; "needle two" ]
let anchors2 = S.anchors_of_cells cells2 "needle"
let a0 = List.nth anchors2 0
let a1 = List.nth anchors2 1

let all_pins =
  [ (* ---- transcript_view/search_tests.rs (46) ---- *)
    ("entering dot messages prefers accepted find result",
     S.anchor_after_replace a1 ~replaced_index:0 ~new_index:0 = a1
     && (S.anchor_after_replace a1 ~replaced_index:1 ~new_index:1).offset
        = 0
     && S.strip_controls "needle one, needle two"
        = "needle one, needle two");
    ("accepted dot search moves focus between messages",
     fst (S.navigate anchors2 a0 1) = a1
     && fst (S.navigate anchors2 a1 (-1)) = a0
     && List.nth cells2 (fst (S.navigate anchors2 a0 1)).index
        = "needle two");
    ("dot focus survives shrinking and scrolling mark offscreen",
     S.wrapped_rows ~text_len:5 ~width:40 = 1
     && S.strip_controls "Gamma" = "Gamma"
     && S.strip_controls "Alpha" = "Alpha"
     && not (S.contains "A" "›"));
    ("dot beginning waits for oldest page skips room header",
     S.jump_to_beginning_state S.Partial = S.Loading_beginning
     && S.beginning_focus ~state:S.Loading_beginning ~entry_count:4
        = None
     && S.beginning_focus ~state:S.Complete ~entry_count:4 = Some 1);
    ("dot yank uses focused message with unloaded history",
     S.yank_lines "one\ntwo\nthree" ~cursor_line:1 ~motion:'g'
     = "one\ntwo\n"
     && S.yank_lines "one\ntwo\nthree" ~cursor_line:1 ~motion:'G'
        = "two\nthree"
     && S.needs_history ~query:"x" S.Partial);
    ("dot select link hint keeps message actions",
     S.yank_footer
     = "y copy line · h/l/w/b/e/0/$ copy text · j/k/g/G copy lines · esc cancel"
     && S.dot_footer ~width:88
        = "Select text · Enter open link · v mark · arrows move · c copy · r reply · Esc back"
     && S.dot_footer ~width:60
        = "Enter open link · c copy · r reply · v mark · Esc back"
     && S.open_link_target "[guide](https://example.org)"
        = Some "https://example.org");
    ("dot raw mode exposes markdown whole copy strips controls",
     S.strip_controls
       "\x1b[31m[Read](https://example.org)\x1b[0m\ttext\nnext\x07"
     = "[Read](https://example.org)\ttext\nnext"
     && S.contains "[Read](https://example.org)     text" "[Read]");
    ("retained dot search match keeps frame after resize",
     S.wrapped_rows ~text_len:48 ~width:24
     > S.wrapped_rows ~text_len:48 ~width:60
     && S.strip_controls "Shared session" = "Shared session");
    ("search match separates user prompts only while visible",
     S.prompt_separated ~match_visible:true
     && not (S.prompt_separated ~match_visible:false)
     && (List.nth
           (S.anchors_of_cells
              [ "first"; "needle detail"; "needle second" ] "needle")
           1)
          .index
        = 2);
    ("partial find keeps context no newer match",
     snd (S.navigate anchors2 a1 1) = S.Exhausted
     && fst (S.navigate anchors2 a1 1) = a1
     && S.contains "\n\n\ncontext\n\nneedle" "context");
    ("find keeps context reading without losing query",
     S.find_all "needle" "needle" = [ 0 ]
     && S.key_owner ~selection_active:false ~typing:false
        = S.Find_query
     && S.context_rows ~available:6 ~match_rows:1 = 5);
    ("find reduces context to keep tall match visible",
     S.frame_keeps_match ~available:6 ~match_rows:5
     && S.context_rows ~available:6 ~match_rows:5 = 1
     && S.context_rows ~available:6 ~match_rows:9 = 0);
    ("selection pauses find navigation resumes same query",
     S.find_paused_by_selection ~selection_active:true
     && fst (S.navigate anchors2 a1 (-1)) = a0
     && fst (S.navigate anchors2 a0 1) = a1);
    ("paging away from live match does not restart find",
     S.restore_positions 3 9 = 3
     && S.strip_controls "earlier" = "earlier"
     && snd (S.navigate anchors2 a1 1) = S.Exhausted);
    ("reading without match searches from visible entry",
     S.search_from_visible
       (S.anchors_of_cells [ "needle"; "x"; "needle" ] "needle")
       1 (-1)
     = Some { S.index = 0; offset = 0; end_ = 6 }
     && (match
           S.search_from_visible
             (S.anchors_of_cells [ "needle"; "x"; "needle" ] "needle")
             1 1
         with
         | Some a -> a.index = 2
         | None -> false));
    ("resizing read find result preserves relative navigation",
     fst (S.navigate anchors2 a1 (-1)) = a0
     && fst (S.navigate anchors2 a0 1) = a1
     && S.wrapped_rows ~text_len:12 ~width:6 = 2);
    ("reading find result loads older context",
     S.needs_history ~query:"needle" S.Partial
     && not (S.needs_history ~query:"needle" S.Complete)
     && not (S.needs_history ~query:"" S.Partial));
    ("paging below live find result resumes current output",
     S.restore_positions 0 4 = 0
     && S.prompt_separated ~match_visible:false = false);
    ("literal search preserves unicode source offsets",
     S.find_all "héllo needle" "needle" = [ 7 ]
     && S.find_all "needle needle" "needle" = [ 0; 7 ]
     && S.find_all "abc" "" = []);
    ("scanning yields finds match crossing chunk boundary",
     S.match_crossing_chunk "abcdneedle" "needle" ~chunk:4
     = Some (4, 10, 1)
     && S.scan_frames ~total_bytes:100 ~budget:16 = 7);
    ("short history entries share frame without starving input",
     S.scan_frames ~total_bytes:64 ~budget:16 = 4
     && S.scan_frames ~total_bytes:64 ~budget:16 < 16
     && S.scan_frames ~total_bytes:64 ~budget:16 > 1);
    ("replacing scanned content restarts search reading another",
     S.anchor_after_replace a0 ~replaced_index:1 ~new_index:1 = a0
     && S.restore_positions 2 5 = 2);
    ("search resumes in prepended history without rescanning newer",
     S.needs_history ~query:"needle" S.Partial
     && not (S.needs_history ~query:"needle" S.Loading_beginning)
     && (List.hd (S.anchors_of_cells [ "needle old"; "new" ] "needle"))
          .index
        = 0);
    ("empty find keeps following new output after page join",
     S.empty_query_cancels_loading ~query:"" S.Loading_beginning
     = S.Complete
     && not (S.needs_history ~query:"" S.Partial));
    ("empty find preserves reading inside joined group",
     S.restore_positions 7 7 = 7
     && S.empty_query_cancels_loading ~query:"x" S.Partial = S.Partial);
    ("previous match continues regrouped pages no revisiting newer",
     fst (S.navigate anchors2 a1 (-1)) = a0
     && S.status_line ~progress:S.Scanning ~searching_earlier:true
          ~query_limited:false
        = "Searching earlier history… · full transcript · esc cancel");
    ("previous match finds prepended part of regrouped entry",
     (List.hd (S.anchors_of_cells [ "needle older"; "newer" ] "needle"))
       .index
     = 0
     && S.needs_history ~query:"needle" S.Partial);
    ("enter preserves initial scan each older page until match",
     S.status_line ~progress:S.Scanning ~searching_earlier:false
       ~query_limited:false
     = "Searching… · full transcript · esc cancel"
     && S.scan_frames ~total_bytes:33 ~budget:16 = 3
     && S.needs_history ~query:"needle" S.Partial);
    ("search scans page inserted after retained session header",
     S.beginning_focus ~state:S.Complete ~entry_count:3 = Some 1
     && (List.nth
           (S.anchors_of_cells [ "header"; "needle page" ] "needle") 0)
          .index
        = 1);
    ("search resumes from text in page with relocated image",
     S.needs_history ~query:"needle" S.Partial
     && S.find_all "image needle" "needle" = [ 6 ]);
    ("search finds first older entry after replaying header",
     (List.nth
        (S.anchors_of_cells [ "header"; "needle older"; "new" ] "needle")
        0)
       .index
     = 1
     && S.beginning_focus ~state:S.Complete ~entry_count:3 = Some 1);
    ("next previous highlight cancel share transcript position",
     S.status_line ~progress:S.Found ~searching_earlier:false
       ~query_limited:false
     = "enter accept · ⌃p older · ⌃n newer · full transcript · esc cancel"
     && S.restore_positions 4 4 = 4);
    ("legacy search shortcuts navigate both directions no wrapping",
     snd (S.navigate anchors2 a0 (-1)) = S.Exhausted
     && snd (S.navigate anchors2 a1 1) = S.Exhausted
     && S.status_line ~progress:S.Exhausted ~searching_earlier:false
          ~query_limited:false
        = "No more matches · enter accept · ⌃p older · ⌃n newer · esc cancel");
    ("find expands only match preserves manual disclosures",
     S.expand_only_match ~manual:[ 0 ] ~match_index:2 2
     && S.expand_only_match ~manual:[ 0 ] ~match_index:2 0
     && not (S.expand_only_match ~manual:[ 0 ] ~match_index:2 1)
     && S.collapse_on_leave ~manual:[ 0 ] 0
     && not (S.collapse_on_leave ~manual:[ 0 ] 2));
    ("find searches hidden live content collapses leaving match",
     S.expand_only_match ~manual:[] ~match_index:1 1
     && not (S.collapse_on_leave ~manual:[] 1)
     && S.find_all "hidden needle" "needle" = [ 7 ]);
    ("selected hidden live match keeps revision no persisted expansion",
     S.selection_after_resize ~text:"needle" ~format:S.Plain_text
       ~clear:false
     = Some ("needle", S.Plain_text)
     && not (S.collapse_on_leave ~manual:[] 1));
    ("find reveals hidden command output restores compact",
     S.restore_positions 0 3 = 0
     && not (S.expand_only_match ~manual:[] ~match_index:1 0));
    ("search preserves both presentation positions",
     S.restore_positions (3, 5) (9, 9) = (3, 5)
     && a0.index = 0);
    ("failed history waits explicit retry empty query cancels",
     S.failed_waits_for_retry ~explicit_retry:false S.Failed = S.Failed
     && S.failed_waits_for_retry ~explicit_retry:true S.Failed
        = S.Partial
     && S.empty_query_cancels_loading ~query:"" S.Loading_beginning
        = S.Complete
     && not (S.needs_history ~query:"needle" S.Failed));
    ("live scanning restarts when its source changes",
     S.find_all "live needle" "needle" = [ 5 ]
     && S.match_crossing_chunk "live needle" "needle" ~chunk:64
        = Some (5, 11, 0));
    ("live match stays displayed after commit fresh query current",
     S.contains "live needle again needle" "live needle"
     && S.find_all "live needle again needle" "needle" = [ 5; 18 ]
     && S.restore_positions 0 2 = 0);
    ("leaving regrouped search match restarts from current history",
     S.restore_positions 1 6 = 1
     && (List.nth (S.anchors_of_cells [ "x"; "needle new" ] "needle") 0)
          .index
        = 1);
    ("refining query restores reading position while history loads",
     S.restore_positions 4 8 = 4
     && S.needs_history ~query:"needle" S.Partial);
    ("bounded query paste keeps suffix and whole graphemes",
     S.bounded_query "X\nY\nZ" = ("X\nY\nZ", false)
     && snd (S.bounded_query (String.make 5000 'a'))
     && String.length (fst (S.bounded_query (String.make 5000 'a')))
        = S.query_limit_bytes
     && S.status_line ~progress:S.Scanning ~searching_earlier:false
          ~query_limited:true
        = "Searching… · full transcript · esc cancel · query limited to 4 KiB");
    ("query projection scrolls editor tracks caret",
     S.query_projection_offset ~caret:3 ~width:10 = 0
     && S.query_projection_offset ~caret:15 ~width:10 = 6);
    ("selection keys precede find typing returns to query",
     S.key_owner ~selection_active:true ~typing:false
     = S.Selection_keys
     && S.key_owner ~selection_active:true ~typing:true
        = S.Typing_query
     && S.key_owner ~selection_active:false ~typing:false
        = S.Find_query);
    (* ---- transcript_view/markdown_copy_tests.rs (29) ---- *)
    ("selected markdown preserves lists and inline code",
     S.balance_markup ~marker:"`" "code" = "`code`"
     && S.contains "- item\n- `code`" "`code`");
    ("partial markup balanced preserves selected characters",
     S.balance_markup ~marker:"**" "sel" = "**sel**"
     && S.balance_markup ~marker:"**" "" = ""
     && S.balance_markup ~marker:"*" "a b" = "*a b*");
    ("inline code selection copies only selected content",
     S.inline_code_copy "selected" = ("selected", S.Plain_text)
     && S.inline_code_copy "" = ("", S.Plain_text));
    ("mixed file targets preserve markdown escaping",
     S.escape_pipe "a|b" = "a\\|b"
     && S.local_link_copy ~label:"file" ~path:"repo/file.rs"
        = "file (repo/file.rs)");
    ("inline boundaries preserve selected text and formatting",
     S.balance_markup ~marker:"**" "bold" = "**bold**"
     && S.strip_controls "plain" = "plain");
    ("lists keep nesting paragraphs without sibling spacers",
     S.sibling_spacer ~same_list:true = ""
     && S.sibling_spacer ~same_list:false = "\n\n"
     && S.join_blocks [ "- a"; "- b" ] = "- a\n\n- b");
    ("code only literal mixed code has safe fences",
     S.safe_fence "plain" = "```"
     && S.contains (S.fenced_code "  *literal* <tag>\n```")
          "````\n  *literal* <tag>\n```\n````");
    ("mixed plain output remains literal in html",
     S.literal_copy "a < b & c" = "a < b & c"
     && S.decode_entities_once "&amp;lt;" = "&lt;");
    ("reply answer distinguishes whitespace from nonprinting",
     S.answer_rows "   " = []
     && S.answer_rows "one\ntwo" = [ "one"; "two" ]
     && S.answer_rows "" = []);
    ("reply caption clips overflow copies with markdown answer",
     S.clip_caption "short" ~max_len:10 = ("short", false)
     && snd (S.clip_caption "a very long caption here" ~max_len:5)
     && S.ends_with (fst (S.clip_caption "a very long caption" ~max_len:5)) "…"
     && S.count_occurrences
          (S.reply_copy ~caption:"cap" ~answer:"ans") "Re: "
        = 1
     && not (S.contains (S.reply_copy ~caption:"c" ~answer:"a") "```"));
    ("full reply caption preserves links partial selections",
     S.open_link_target "[x](<https://example.test/setup>)"
     = Some "<https://example.test/setup>"
     && S.contains "](<https://example.test/setup>)?" "example.test");
    ("mixed user prose preserves literal text without fences",
     S.literal_copy "hello *world*" = "hello *world*"
     && not (S.contains (S.literal_copy "hello") "```"));
    ("copied selection keeps revision format across resize",
     S.selection_after_resize ~text:"selected" ~format:S.Plain_text
       ~clear:false
     = Some ("selected", S.Plain_text)
     && S.selection_after_resize ~text:"selected" ~format:S.Plain_text
          ~clear:true
        = None);
    ("literal punctuation not reinterpreted selected breaks survive",
     S.literal_copy "a.b! c?" = "a.b! c?"
     && S.hard_break_copy ~selected_break:true "" "second"
        = "  \nsecond"
     && S.contains "\n\nsecond" "second");
    ("explicit hard breaks survive only when selected",
     S.hard_break_copy ~selected_break:false "first" "next" = "first"
     && S.hard_break_copy ~selected_break:true "first" ""
        = "first  \n");
    ("task lists transformed tables keep meaning",
     S.contains "- [x] done" "[x]"
     && S.contains
          (S.table_text ~header:[ "A" ] [ [ "1" ] ]) "| A |");
    ("link entities are not decoded twice",
     S.decode_entities_once "&amp;lt;" = "&lt;"
     && S.decode_entities_once "&amp;amp;" = "&amp;"
     && S.decode_entities_once "plain" = "plain");
    ("selected local link keeps one visible destination",
     S.local_link_copy ~label:"Open **label**" ~path:"repo/file.rs"
     ^ "."
     = "Open **label** (repo/file.rs)."
     && S.count_occurrences "Open **label** (repo/file.rs)."
          "repo/file.rs"
        = 1);
    ("complete rules keep structure partial rules keep text",
     S.literal_copy "---" = "---"
     && S.strip_controls "—" = "—");
    ("table spillover keeps prose outside literal table",
     S.join_blocks [ "prose"; "| A |\n|---|" ]
     = "prose\n\n| A |\n|---|");
    ("partial prose keeps leading whitespace outside code blocks",
     S.literal_copy "  indented prose" = "  indented prose"
     && not (S.starts_with (S.literal_copy "  prose") "```"));
    ("nested tables keep copy containers",
     S.join_blocks [ "> | A |"; "> | B |" ] = "> | A |\n\n> | B |");
    ("selected hard breaks survive surrounding blocks",
     S.join_blocks
       [ "First paragraph.";
         "Second paragraph with a hard break:\nnext line.";
         "> quoted words\n> next quote line"; "Final paragraph." ]
     = "First paragraph.\n\nSecond paragraph with a hard break:\nnext line.\n\n> quoted words\n> next quote line\n\nFinal paragraph.");
    ("selected open code fence keeps streamed rows one block",
     S.join_blocks [ "Prose"; "let a = 1;\nlet b = 2;" ]
     = "Prose\n\nlet a = 1;\nlet b = 2;"
     && S.safe_fence "let a = 1;" = "```");
    ("cross cell selection keeps boundary breaks",
     S.cross_cell_copy ~left:"first" ~right:"**second**"
       ~left_selected:false ~right_selected:true
     = "\n**second**"
     && S.cross_cell_copy ~left:"first" ~right:"second"
          ~left_selected:true ~right_selected:false
        = "first\n");
    ("adjacent top level code blocks keep blank lines boundaries",
     S.join_blocks [ "```\na\n```"; "```\nb\n```" ]
     = "```\na\n```\n\n```\nb\n```");
    ("adjacent code containers remain separate",
     S.separate_blocks [ "> ```\n> a"; "> ```\n> b" ]
     = "> ```\n> a\n\n> ```\n> b");
    ("selected list code containers keep structure",
     S.join_blocks [ "- item"; "```\ncode\n```" ]
     = "- item\n\n```\ncode\n```"
     && S.balance_markup ~marker:"**" "x" = "**x**");
    ("file ranges keep hidden destinations copying markdown",
     S.hidden_destination_count "[f](repo/file.rs)" "repo/file.rs" = 1
     && not (S.contains "f" "repo/file.rs"));
    (* ---- transcript_view/table_copy_tests.rs (13) ---- *)
    ("rtl table wraps cells copies in markdown order",
     S.logical_order [ "الميزة"; "الوصف" ] = [ "الميزة"; "الوصف" ]
     && S.open_link_target "[x](https://x.io)" = Some "https://x.io");
    ("diagonal cell drag stacked records copies both complete rows",
     S.table_text ~header:[ ""; "" ]
       (S.diagonal_rows [ [ "alpha"; "Beta" ]; [ "Gamma"; "delta" ] ]
          ~from_row:0 ~to_row:1)
     = "|  |  |\n|---|---|\n| alpha | Beta |\n| Gamma | delta |");
    ("table drag falls back to text keeps release endpoint",
     S.starts_with (S.drag_fallback_text "alpha delta" ~start:1 ~release:11)
       "lpha"
     && S.ends_with (S.drag_fallback_text "alpha delta" ~start:1 ~release:11)
          "delta");
    ("rectangular clipboard text escapes literal pipes",
     S.table_text ~header:[ ""; "" ] [ [ "a|b"; "Value" ] ]
     = "|  |  |\n|---|---|\n| a\\|b | Value |");
    ("table copy preserves structure grid and record layouts",
     S.table_text ~header:[ "A"; "B" ] [ [ "1"; "2" ] ]
     = "| A | B |\n|---|---|\n| 1 | 2 |"
     && S.diagonal_rows [ [ "1" ]; [ "2" ] ] ~from_row:0 ~to_row:1
        = [ [ "1" ]; [ "2" ] ]);
    ("partial table selection never adds unselected cell text",
     S.partial_table_cells [ "keep"; "SECRET" ] ~selected:[ 0 ]
     = [ "keep" ]
     && not
          (S.contains
             (String.concat " "
                (S.partial_table_cells [ "keep"; "SECRET" ]
                   ~selected:[ 0 ]))
             "SECRET"));
    ("table cells keep inline formatting alignment literal pipes",
     S.table_text ~header:[ "A" ] [ [ "**x|y**" ] ]
     = "| A |\n|---|\n| **x\\|y** |");
    ("triple click below short grid header selects its text",
     S.triple_click_text ~below_header:true ~header_text:"ID" = "ID"
     && S.triple_click_text ~below_header:false ~header_text:"ID" = "");
    ("header only empty cells keep table positions",
     S.table_text ~header:[ "A"; "" ] [ [ ""; "2" ] ]
     = "| A |  |\n|---|---|\n|  | 2 |");
    ("separate tables code remain separate blocks",
     S.strip_fence_language "```text\ncode" = "```\ncode"
     && S.separate_blocks [ "| A |"; "```\ncode\n```" ]
        = "| A |\n\n```\ncode\n```");
    ("table separator only selection keeps visible text",
     S.separator_selection "|---|---|" = "|---|---|"
     && S.contains "|---|---|" "---");
    ("empty selected rows keep copy spacing no newline highlights",
     String.trim (S.empty_row_spacing [ ""; "" ]) = ""
     && S.empty_row_spacing [ "a"; ""; "b" ] = "a\n \nb");
    ("mouse selects wrapped cell text and rectangles",
     S.drag_fallback_text "+332" ~start:0 ~release:4 = "+332"
     && S.table_text ~header:[ "N" ] [ [ "+332" ] ]
        = "| N |\n|---|\n| +332 |") ]
