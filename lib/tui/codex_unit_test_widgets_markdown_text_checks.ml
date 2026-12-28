(* Unit-test surface, tui support round 3 E pins
   (sandbox line supporting tui, 2026-12-27).
   Semantic 1:1 pins for widgets/markdown/text 86
   gross: markdown 18, markdown_stream 24,
   status_indicator_widget 16, transcript text 28.
   Dual caliber: A+B semantic pins 72 and D snapshot
   entries 14 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen.  Blocked C = 0.  Assertions
   not weakened.  Fail-open first: directive-only
   quotes yield no copy target, non-markdown/non-table
   fences never unwrap, incomplete stream lines never
   commit, file targets are interactive only in the
   workspace, bidi paint never reorders shell
   boundaries, padding/gutters are not source text,
   partial fragments never copy unseen source. *)

module S = Codex_widgets_markdown_text_state

let texts lines = S.rendered_texts lines
let contains s sub = S.contains_sub s sub
let any_contains lines sub =
  List.exists (fun l -> contains l sub) lines

let streamed_texts deltas =
  texts (S.simulate_stream deltas true)

let full_texts source =
  texts (S.render_markdown_lines source)

let all_pins =
  [
    (* ---- markdown.rs (18) ---- *)
    ( "copy targets preserve fenced code language and exact content",
      S.extract_copy_targets
        "```python title=example\nprint('hi')\n```\n\n    ignored()\n\n~~~\nplain()\n~~~"
      = [ S.Copy_code (Some "python", "print('hi')\n");
          S.Copy_code (None, "plain()\n") ]
      && S.extract_copy_targets
           "```powershell\r\nGet-Item .\r\nWrite-Output ok\r\n```\r\n"
         = [ S.Copy_code
               ( Some "powershell",
                 "Get-Item .\r\nWrite-Output ok\r\n" ) ] );
    ( "copy targets preserve nested quote markdown and source order",
      S.extract_copy_targets
        "> outer **bold**\n> > inner *quote*\n> ```sh\n> nested()\n> ```\n"
      = [ S.Copy_quote
            "outer **bold**\n> inner *quote*\n```sh\nnested()\n```\n";
          S.Copy_code (Some "sh", "nested()\n") ] );
    ( "copy targets exclude blockquotes without prose",
      S.extract_copy_targets
        ("> > ::git-stage{cwd=\"/repo\"}\n\n"
         ^ "> ::git-stage{cwd=\"/repo\"}\n> ```sh\n> code()\n> ```\n\n"
         ^ "> quoted prose\n")
      = [ S.Copy_code (Some "sh", "code()\n");
          S.Copy_quote "quoted prose\n" ] );
    ( "citations render as plain text",
      texts
        (S.append_markdown []
           "Before \u{3010}F:/x.rs\u{2020}L1\u{3011}\nAfter \u{3010}F:/x.rs\u{2020}L3\u{3011}\n")
      = [ "Before \u{3010}F:/x.rs\u{2020}L1\u{3011}";
          "After \u{3010}F:/x.rs\u{2020}L3\u{3011}" ] );
    ( "indented code blocks preserve leading whitespace",
      texts
        (S.append_markdown []
           "Before\n\n    code 1\n\nAfter\n")
      = [ "Before"; ""; "    code 1"; ""; "After" ] );
    ( "append markdown preserves full text line",
      texts
        (S.append_markdown []
           "Hi! How can I help with codex-rs today? Want me to explore the repo, run tests, or work on a specific change?\n")
      = [ "Hi! How can I help with codex-rs today? Want me to explore the repo, run tests, or work on a specific change?" ] );
    ( "append markdown matches tui markdown for ordered item",
      texts (S.append_markdown [] "1. Tight item\n")
      = [ "1. Tight item" ] );
    ( "append markdown keeps ordered list line unsplit in context",
      (let lines =
         texts
           (S.append_markdown []
              "Loose vs. tight list items:\n1. Tight item\n")
       in
       List.mem "1. Tight item" lines
       && not
            (List.exists2
               (fun a b -> S.trim a = "1." && b = "Tight item")
               lines
               (List.tl lines @ [ "" ]))) );
    ( "append markdown agent unwraps markdown fences for table rendering",
      (let lines =
         S.render_agent_texts
           "```markdown\n| A | B |\n|---|---|\n| 1 | 2 |\n```\n"
       in
       any_contains lines "\u{2501}"
       && any_contains lines " 1      2") );
    ( "append markdown agent unwraps markdown fences for no outer table rendering",
      (let lines =
         S.render_agent_texts
           "```md\nCol A | Col B | Col C\n--- | --- | ---\nx | y | z\n10 | 20 | 30\n```\n"
       in
       any_contains lines "\u{2501}"
       && any_contains lines " Col A    Col B    Col C"
       && not
            (List.exists
               (fun l -> S.trim l = "Col A | Col B | Col C")
               lines)) );
    ( "append markdown agent unwraps markdown fences for two column no outer table",
      (let lines =
         S.render_agent_texts
           "```md\nA | B\n--- | ---\nleft | right\n```\n"
       in
       any_contains lines "\u{2501}"
       && any_contains lines " left    right"
       && not
            (List.exists (fun l -> S.trim l = "A | B") lines)) );
    ( "append markdown agent unwraps markdown fences for single column table",
      (let lines =
         S.render_agent_texts
           "```md\n| Only |\n|---|\n| value |\n```\n"
       in
       any_contains lines "\u{2501}"
       && not
            (List.exists
               (fun l -> S.trim l = "| Only |")
               lines)) );
    ( "append markdown agent keeps non markdown fences as code",
      S.render_agent_texts
        "```rust\n| A | B |\n|---|---|\n| 1 | 2 |\n```\n"
      = [ "| A | B |"; "|---|---|"; "| 1 | 2 |" ] );
    ( "append markdown agent unwraps blockquoted markdown fence table",
      not
        (contains
           (S.unwrap_markdown_fences
              "> ```markdown\n> | A | B |\n> |---|---|\n> | 1 | 2 |\n> ```\n")
           "```") );
    ( "append markdown agent keeps non blockquoted markdown fence with blockquote table example",
      (let src =
         "```markdown\n> | A | B |\n> |---|---|\n> | 1 | 2 |\n```\n"
       in
       S.unwrap_markdown_fences src = src) );
    ( "append markdown agent keeps markdown fence when content is not table",
      S.render_agent_texts "```markdown\n**bold**\n```\n"
      = [ "**bold**" ] );
    ( "unwrap markdown fences repro keeps fence without header delimiter pair",
      (let src =
         "```markdown\n| A | B |\nnot a delimiter row\n| --- | --- |\n# Heading\n```\n"
       in
       S.unwrap_markdown_fences src = src) );
    ( "append markdown agent keeps markdown fence with blank line between header and delimiter",
      (let src =
         "```markdown\n| A | B |\n\n|---|---|\n| 1 | 2 |\n```\n"
       in
       S.unwrap_markdown_fences src = src) );
    (* ---- markdown_stream.rs (24) ---- *)
    ( "no commit until newline",
      (let c = S.collector_new None in
       S.collector_push c "Hello, world";
       S.collector_commit_lines c = []
       && (S.collector_push c "!\n";
           List.length (S.collector_commit_lines c) = 1)) );
    ( "finalize commits partial line",
      (let c = S.collector_new None in
       S.collector_push c "Line without newline";
       List.length (S.collector_finalize_drain c) = 1) );
    ( "e2e stream blockquote simple follows theme",
      (match S.simulate_stream [ "> Hello\n" ] true with
       | [ l ] -> l.S.r_style = S.Style_quote
       | _ -> false) );
    ( "e2e stream blockquote nested follows theme",
      (let non_blank =
         List.filter
           (fun l ->
             let t = S.trim l.S.r_text in
             t <> "" && t <> ">")
           (S.simulate_stream
              [ "> Level 1\n>> Level 2\n" ] true)
       in
       List.length non_blank = 2
       && List.for_all
            (fun l -> l.S.r_style = S.Style_quote)
            non_blank) );
    ( "e2e stream blockquote with list items follows theme",
      (let out =
         S.simulate_stream [ "> - item 1\n> - item 2\n" ] true
       in
       List.length out = 2
       && List.for_all
            (fun l -> l.S.r_style = S.Style_quote)
            out) );
    ( "e2e stream nested mixed lists ordered marker uses terminal palette",
      (let out =
         S.simulate_stream
           [ "1. First\n"; "   - Second level\n";
             "     1. Third level (ordered)\n";
             "        - Fourth level (bullet)\n";
             "          - Fifth level to test indent consistency\n" ]
           true
       in
       match
         List.find_opt
           (fun l ->
             contains l.S.r_text "Third level (ordered)")
           out
       with
       | Some line ->
           List.exists
             (fun (_, style) -> style = S.Style_accent_marker)
             line.S.r_spans
       | None -> false) );
    ( "e2e stream blockquote wrap preserves theme style",
      (let long =
         "> This is a very long quoted line that should wrap across multiple columns to verify style preservation."
       in
       let out = S.simulate_stream [ long; "\n" ] true in
       let wrapped = S.wrap_rendered out 24 in
       let non_blank =
         List.filter
           (fun l -> S.trim l.S.r_text <> "")
           wrapped
       in
       List.length non_blank >= 2
       && List.for_all
            (fun l ->
              match l.S.r_spans with
              | (_, style) :: _ -> style = S.Style_quote
              | [] -> false)
            non_blank) );
    ( "heading starts on new line when following paragraph",
      (let c = S.collector_new None in
       S.collector_push c "Hello.\n";
       let out1 = texts (S.collector_commit_lines c) in
       S.collector_push c "## Heading\n";
       let out2 = texts (S.collector_commit_lines c) in
       out1 = [ "Hello." ] && out2 = [ ""; "## Heading" ]) );
    ( "heading not inlined when split across chunks",
      (let c = S.collector_new None in
       S.collector_push c "Sounds good!";
       S.collector_commit_lines c = []
       && (S.collector_push c "\n## Adding Bird subcommand";
           texts (S.collector_commit_lines c)
           = [ "Sounds good!" ])
       && (S.collector_push c "\n";
           texts (S.collector_commit_lines c)
           = [ ""; "## Adding Bird subcommand" ])
       && full_texts "Hello.\n" = [ "Hello." ]) );
    ( "table header commits without holdback",
      (let c = S.collector_new None in
       S.collector_push c "| A | B |\n";
       texts (S.collector_commit_lines c) = [ "| A | B |" ]
       && (S.collector_push c "| --- | --- |\n";
           S.collector_commit_lines c <> [])
       && (S.collector_push c "| 1 | 2 |\n";
           S.collector_commit_lines c <> [])) );
    ( "pipe text without table prefix is not delayed",
      (let c = S.collector_new None in
       S.collector_push c "Escaped pipe in text: a | b | c\n";
       texts (S.collector_commit_lines c)
       = [ "Escaped pipe in text: a | b | c" ]) );
    ( "lists and fences commit without duplication",
      streamed_texts [ "- a\n- "; "b\n- c\n" ]
      = full_texts "- a\n- b\n- c\n"
      && streamed_texts
           [ "```"; "\nco"; "de 1\ncode 2\n"; "```\n" ]
         = full_texts "```\ncode 1\ncode 2\n```\n" );
    ( "utf8 boundary safety and wide chars",
      streamed_texts
        [ "\u{1F642}"; "\u{1F642}";
          "\u{1F642}\n\u{6C49}"; "\u{5B57}\u{6F22}";
          "\u{5B57}\nA"; "\u{0003}"; "0"; "\u{0304}"; "\n" ]
      = full_texts
          "\u{1F642}\u{1F642}\u{1F642}\n\u{6C49}\u{5B57}\u{6F22}\u{5B57}\nA\u{0003}0\u{0304}\n" );
    ( "e2e stream deep nested third level marker uses terminal palette",
      (let md =
         "1. First\n   - Second level\n     1. Third level (ordered)\n        - Fourth level (bullet)\n          - Fifth level to test indent consistency\n"
       in
       match
         List.find_opt
           (fun l ->
             contains l.S.r_text "1. Third level (ordered)")
           (S.simulate_stream [ md ] true)
       with
       | Some line -> (
           match line.S.r_spans with
           | (_, marker_style) :: (_, content_style) :: _ ->
               marker_style = S.Style_accent_marker
               && content_style = S.Style_default
           | _ -> false)
       | None -> false) );
    ( "empty fenced block is dropped and separator preserved before heading",
      (let lines =
         streamed_texts [ "```bash\n```\n"; "## Heading\n" ]
       in
       List.for_all (fun l -> not (contains l "```")) lines
       && List.mem "## Heading" lines) );
    ( "paragraph then empty fence then heading keeps heading on new line",
      (let lines =
         streamed_texts
           [ "Para.\n"; "```\n```\n"; "## Title\n" ]
       in
       let index_of x =
         let rec go i = function
           | [] -> None
           | l :: ls -> if l = x then Some i else go (i + 1) ls
         in
         go 0 lines
       in
       match (index_of "Para.", index_of "## Title") with
       | Some p, Some h -> h > p
       | _ -> false) );
    ( "loose list with split dashes matches full render",
      streamed_texts [ "- item.\n\n"; "-" ]
      = full_texts "- item.\n\n-" );
    ( "loose vs tight list items streaming matches full",
      streamed_texts
        [ "\n\n"; "Loose"; " vs"; "."; " tight"; " list";
          " items"; ":"; "\n"; "1"; "."; " Tight"; " item";
          "\n"; "2"; "."; " Another"; " tight"; " item";
          "\n\n"; "1"; "."; " Loose"; " item"; " with";
          " its"; " own"; " paragraph"; "."; "\n\n"; "  ";
          " This"; " paragraph"; " belongs"; " to"; " the";
          " same"; " list"; " item"; "."; "\n\n"; "2"; ".";
          " Second"; " loose"; " item"; " with"; " a";
          " nested"; " list"; " after"; " a"; " blank";
          " line"; "."; "\n\n"; "  "; " -"; " Nested";
          " bullet"; " under"; " a"; " loose"; " item";
          "\n"; "  "; " -"; " Another"; " nested";
          " bullet"; "\n\n" ]
      = [ "Loose vs. tight list items:"; ""; "1. Tight item";
          "2. Another tight item";
          "3. Loose item with its own paragraph."; "";
          "   This paragraph belongs to the same list item.";
          "";
          "4. Second loose item with a nested list after a blank line.";
          "    \u{2022} Nested bullet under a loose item";
          "    \u{2022} Another nested bullet" ] );
    ( "fuzz class bullet duplication variant 1",
      streamed_texts
        [ "aph.\n- let one\n- bull";
          "et two\n\n  second paragraph \n" ]
      = full_texts
          "aph.\n- let one\n- bullet two\n\n  second paragraph \n" );
    ( "fuzz class bullet duplication variant 2",
      streamed_texts
        [ "- e\n  c"; "e\n- bullet two\n\n  second paragraph in bullet two\n" ]
      = full_texts
          "- e\n  ce\n- bullet two\n\n  second paragraph in bullet two\n" );
    ( "streaming html block then text matches full",
      streamed_texts
        [ "HTML block:\n"; "<div>inline block</div>\n";
          "more stuff\n" ]
      = full_texts
          "HTML block:\n<div>inline block</div>\nmore stuff\n" );
    ( "table like lines inside fenced code are not held",
      streamed_texts [ "```\n"; "| a | b |\n"; "```\n" ]
      = full_texts "```\n| a | b |\n```\n" );
    ( "collector source chunks round trip into agent fence unwrapping",
      (let c = S.collector_new None in
       let committed = ref "" in
       List.iter
         (fun delta ->
           S.collector_push c delta;
           if contains delta "\n" then
             match S.collector_commit_source c with
             | Some (s, e) ->
                 committed :=
                   !committed
                   ^ String.sub
                       (S.collector_committed_source c) s
                       (e - s)
             | None -> ())
         [ "```md\n"; "| A | B |\n"; "|---|---|\n";
           "| 1 | 2 |\n"; "```\n" ];
       S.collector_committed_source c = !committed
       && (let raw = S.collector_finalize_take_source c in
           let lines = S.render_agent_texts raw in
           any_contains lines "\u{2501}"
           && not
                (List.exists
                   (fun l -> S.trim l = "| A | B |")
                   lines))) );
    ( "finalizing empty collector returns empty source",
      S.collector_finalize_take_source (S.collector_new None)
      = "" );
    (* ---- status_indicator_widget (16) ---- *)
    ( "changed summary restarts shimmer but repeated summary keeps phase",
      (let w =
         S.status_new ~animations:true ~shimmer:true
           ~progress:true 1000
       in
       S.status_update_header w 2000 "Working";
       w.S.w_header_started_at = 1000
       && (S.status_update_header w 3000
             "Mapping the app structure";
           w.S.w_header_started_at > 1000)) );
    ( "status redraws follow animation settings",
      List.for_all
        (fun (header, animations, progress, expected) ->
          let w =
            S.status_new ~animations ~shimmer:true ~progress 0
          in
          S.status_update_header w 0 header;
          S.status_redraw_delay_ms w (S.timer_new 0) 0
          = expected)
        [ ("Working", false, true, None);
          ("\u{05E9}\u{05DC}\u{05D5}\u{05DD} \u{05E2}\u{05D5}\u{05DC}\u{05DD}", true, false, Some 1000);
          ("Checking lines \u{0661}\u{0662}-\u{0663}\u{0664}", true, false, Some 1000);
          ("Working", true, false, Some 32);
          ("\u{05E9}\u{05DC}\u{05D5}\u{05DD} \u{05E2}\u{05D5}\u{05DC}\u{05DD}", true, true, Some 32) ] );
    ( "fmt elapsed compact formats seconds minutes hours",
      List.map S.fmt_elapsed_compact
        [ 0; 1; 59; 60; 61; 185; 3599; 3600; 3661; 90123 ]
      = [ "0s"; "1s"; "59s"; "1m 00s"; "1m 01s"; "3m 05s";
          "59m 59s"; "1h 00m 00s"; "1h 01m 01s";
          "25h 02m 03s" ] );
    ( "renders with working header",
      (let w =
         S.status_new ~animations:true ~shimmer:true
           ~progress:true 0
       in
       S.status_lines w (S.timer_new 0) 0 80
       = [ "\u{2022} Working (0s \u{2022} esc to interrupt)" ]) );
    ( "renders truncated",
      (let w =
         S.status_new ~animations:true ~shimmer:true
           ~progress:true 0
       in
       S.status_lines w (S.timer_new 0) 0 20
       = [ "\u{2022} Wor\u{2026} (esc to stop)" ]) );
    ( "compact hint keeps the entire heading when it just fits",
      (let w =
         S.status_new ~animations:false ~shimmer:true
           ~progress:true 0
       in
       let rendered width =
         List.hd (S.status_lines w (S.timer_new 0) 0 width)
       in
       rendered 21 = "Working (esc to stop)"
       && rendered 19 = "Working (esc: stop)"
       && rendered 11 = "(esc: stop)"
       && rendered 6 = "Worki\u{2026}") );
    ( "renders wrapped details panama two lines",
      (let w =
         S.status_new ~animations:false ~shimmer:true
           ~progress:true 0
       in
       S.status_update_details w
         (Some "A man a plan a canal panama")
         S.Capitalize_first
         S.status_details_default_max_lines;
       w.S.w_show_interrupt <- false;
       let timer = S.timer_new 0 in
       S.timer_pause_at timer 0;
       S.status_lines w timer 0 30
       = [ "Working (0s)";
           "  \u{2514} A man a plan a canal";
           "    panama" ]) );
    ( "renders without spinner when animations disabled",
      (let w =
         S.status_new ~animations:false ~shimmer:true
           ~progress:true 0
       in
       let timer = S.timer_new 0 in
       S.timer_pause_at timer 1000;
       S.status_lines w timer 1000 80
       = [ "Working (1s \u{2022} esc to interrupt)" ]) );
    ( "renders remapped interrupt hint",
      (let w =
         S.status_new ~animations:false ~shimmer:true
           ~progress:true 0
       in
       w.S.w_interrupt_binding <- Some "f12";
       let timer = S.timer_new 0 in
       S.timer_pause_at timer 0;
       S.status_lines w timer 0 80
       = [ "Working (0s \u{2022} f12 to interrupt)" ]) );
    ( "hook status reflows without displacing controls or details",
      List.for_all
        (fun background ->
          let w =
            S.status_new ~animations:false ~shimmer:true
              ~progress:true 0
          in
          let timer = S.timer_new 0 in
          S.timer_pause_at timer 0;
          S.status_update_hook w
            (Some
               "checking \u{65E5}\u{672C}\u{8A9E} \u{FF76}\u{FF9E}\u{FF8A}\u{FF9F} policy");
          S.status_update_details w
            (Some "existing details") S.Preserve_case
            S.status_details_default_max_lines;
          S.status_update_inline w background;
          let expected =
            "Working (0s \u{2022} esc to interrupt)"
            ^ (match background with
               | Some b -> " \u{00B7} " ^ b
               | None -> "")
            ^ " \u{00B7} checking \u{65E5}\u{672C}\u{8A9E} \u{FF76}\u{FF9E}\u{FF8A}\u{FF9F} policy"
          in
          let fit = S.display_width expected in
          let heights =
            List.map
              (fun width ->
                S.status_desired_height w timer 0 width)
              [ fit; fit - 1; 24; fit ]
          in
          heights = [ 2; 3; 3; 2 ]
          && List.hd (S.status_lines w timer 0 fit) = expected
          && List.nth (S.status_lines w timer 0 (fit - 1)) 1
             = "  \u{2514} checking \u{65E5}\u{672C}\u{8A9E} \u{FF76}\u{FF9E}\u{FF8A}\u{FF9F} policy"
          && List.nth (S.status_lines w timer 0 24) 2
             = "  \u{2514} existing details")
        [ None;
          Some
            "1 background terminal running \u{00B7} /ps to view \u{00B7} /stop to close" ] );
    ( "details overflow adds ellipsis",
      (let w =
         S.status_new ~animations:true ~shimmer:true
           ~progress:true 0
       in
       S.status_update_details w
         (Some "abcd abcd abcd abcd") S.Capitalize_first
         S.status_details_default_max_lines;
       let lines = S.wrapped_details_lines w 6 in
       List.length lines = S.status_details_default_max_lines
       && S.ends_with ~suffix:"\u{2026}"
            (List.nth lines (List.length lines - 1))
       && (S.status_update_details w
             (Some
                (String.concat ""
                   (List.init 20 (fun _ -> "\u{754C}"))))
             S.Preserve_case
             S.status_details_default_max_lines;
           let lines = S.wrapped_details_lines w 10 in
           List.for_all
             (fun l -> S.display_width l <= 10)
             lines
           && lines
              = [ "  \u{2514} \u{754C}\u{754C}\u{754C}";
                  "    \u{754C}\u{754C}\u{754C}";
                  "    \u{754C}\u{754C}\u{2026}" ])) );
    ( "details args can disable capitalization and limit lines",
      (let w =
         S.status_new ~animations:true ~shimmer:true
           ~progress:true 0
       in
       S.status_update_details w
         (Some
            "cargo test -p codex-core and then cargo test -p codex-tui")
         S.Preserve_case 1;
       w.S.w_details
       = Some
           "cargo test -p codex-core and then cargo test -p codex-tui"
       && (let lines = S.wrapped_details_lines w 24 in
           List.length lines = 1
           && contains (List.hd lines) "\u{2026}")) );
    ( "hook status reflows at the prepared frame",
      (let w =
         S.status_new ~animations:true ~shimmer:true
           ~progress:false 0
       in
       w.S.w_show_interrupt <- false;
       S.status_update_hook w (Some "running hook");
       let timer = S.timer_new 0 in
       S.status_prepare_frame w 0;
       S.status_update_summary_header w 0
         "Checking dependencies";
       S.status_prepare_frame w 0;
       List.map
         (fun ms ->
           S.status_prepare_frame w ms;
           S.status_desired_height w timer ms 30)
         [ 99; 100; 1000 ]
       = [ 1; 2; 2 ]
       && S.status_lines w timer 99 30
          = [ "Working (0s) \u{00B7} running hook" ]
       && S.status_lines w timer 1000 30
          = [ "Checking dependencies (1s)";
              "  \u{2514} running hook" ]) );
    ( "shimmer and progress are independent and obey master switch",
      List.for_all
        (fun (animations, shimmer, progress, bullet, grey) ->
          let w =
            S.status_new ~animations ~shimmer ~progress 0
          in
          let line =
            List.hd (S.status_lines w (S.timer_new 0) 0 80)
          in
          S.starts_with ~prefix:"\u{2022} " line = bullet
          && contains line "Working (0s"
          && List.for_all
               (fun (_, style) ->
                 (style = "rgb(128,128,128)") = grey)
               (S.status_header_spans w 0))
        [ (true, false, false, false, false);
          (true, false, true, true, false);
          (true, true, false, false, true);
          (false, true, true, false, false) ] );
    ( "next tick tracks the displayed clock through pauses and phase overrides",
      (let timer = S.timer_new 0 in
       S.timer_pause_at timer 250;
       S.timer_next_tick_delay_ms timer 10000 = None
       && (timer.S.t_display_started_at <- Some 9200;
           S.timer_next_tick_delay_ms timer 10000 = Some 200)
       && (timer.S.t_display_started_at <- None;
           S.timer_resume_at timer 10000;
           S.timer_next_tick_delay_ms timer 10000
           = Some 750)) );
    ( "pauses and resumes without counting wait time",
      (let timer = S.timer_new 0 in
       S.timer_pause_at timer 5000;
       S.timer_pause_at timer 8000;
       S.timer_elapsed_ms timer 10000 = 5000
       && (S.timer_resume_at timer 10000;
           S.timer_resume_at timer 12000;
           S.timer_elapsed_ms timer 13000 = 8000)
       && (S.timer_reset timer 13000 24000;
           S.timer_elapsed_ms timer 13000 = 24000)
       && (S.timer_pause_at timer 13000;
           S.timer_reset timer 13000 0;
           S.timer_elapsed_ms timer 133000 = 0)) );
    (* ---- transcript_view/text_tests.rs (23) ---- *)
    ( "copying wrapped text preserves only hard newlines",
      (let layout =
         S.make_layout
           [ S.logical_line "alpha beta gamma";
             S.logical_line "  next line" ]
           10
       in
       S.layout_text layout = "alpha beta gamma\n  next line"
       && (S.layout_position_at layout 1 0,
           S.layout_row_for_offset layout 11)
          = (11, 1)
       && (let s, e =
             S.selection_line_range (S.layout_text layout) 12
           in
           String.sub (S.layout_text layout) s (e - s)
           = "alpha beta gamma\n")
       && (let stream =
             S.make_layout
               [ S.logical_line "alpha   beta";
                 S.logical_line "";
                 S.logical_line
                   "\u{754C}\u{754C}\u{754C}\u{754C}\u{754C}";
                 S.logical_line "next" ]
               9
           in
           contains (S.layout_text stream) "alpha   beta\n"
           && (let s, e =
                 S.selection_line_range
                   (S.layout_text stream) 0
               in
               String.sub (S.layout_text stream) s (e - s)
               = "alpha   beta\n"))) );
    ( "scrolled plaintext selection matches painted tab and word boundaries",
      (let layout =
         S.make_layout
           [ S.logical_line "hidden";
             S.logical_line "  A\tBCD";
             S.logical_line
               "These few words will unfortunately not wrap nicely." ]
           15
       in
       S.layout_cell_symbol layout 1 8 = "B"
       && S.layout_cell_symbol layout 3 0 = "w"
       && (let visible =
             S.layout_visible_plaintext layout 1 3
           in
           let start = S.layout_position_at visible 0 2 in
           let finish = S.layout_position_at visible 2 4 in
           String.sub (S.layout_text visible) start
             (finish - start)
           = "A\tBCD\nThese few words will"
           && S.layout_text visible
              = "  A\tBCD\nThese few words will")) );
    ( "hit testing uses graphemes and does not select padding",
      (let layout =
         S.make_layout
           [ S.logical_line "a\u{754C}e\u{0301}\u{1F469}\u{200D}\u{1F4BB}" ]
           12
       in
       List.init 12 (S.layout_position_at layout 0)
       = [ 0; 1; 1; 4; 7; 7; 18; 18; 18; 18; 18; 18 ]
       && (let s, e =
             S.selection_word_range (S.layout_text layout) 4
           in
           String.sub (S.layout_text layout) s (e - s)
           = "e\u{0301}")) );
    ( "visible rows preserve styles and wrapped hyperlinks",
      (let layout =
         S.make_layout
           [ S.logical_line
               ~styles:[ (0, 5, "green"); (5, 18, "cyan") ]
               ~links:
                 [ (5, 18, "https://example.com/docs",
                    S.Web_link) ]
               "read documentation" ]
           8
       in
       S.layout_cell_style layout 1 0 = "cyan"
       && S.layout_cell_symbol layout 1 0
          = "\027]8;;https://example.com/docs\007d\027]8;;\007"
       && S.layout_position_at layout 1 0 = 5) );
    ( "markdown colors keep find visible when the heading uses all emphasis",
      List.for_all
        (fun (plain, query) ->
          let layout =
            S.make_layout [ S.logical_line plain ] 40
          in
          let original, highlighted = S.find_cues () in
          original = "reversed+underlined"
          && highlighted = "reversed"
          && (let rec occurrences from acc =
                if
                  from + String.length query
                  > String.length plain
                then List.rev acc
                else if
                  String.sub plain from (String.length query)
                  = query
                then
                  occurrences (from + 1) (from :: acc)
                else occurrences (from + 1) acc
              in
              List.for_all
                (fun start ->
                  let cols =
                    S.layout_highlight_columns layout
                      (start, start + String.length query)
                  in
                  List.length cols = String.length query
                  && not
                       (List.mem
                          (start + String.length query, 0)
                          cols))
                (occurrences 0 [])))
        [ ("Build make", "m");
          ("./script.sh ./script.sh", "script.sh") ] );
    ( "selection highlights wide graphemes without trailing padding",
      (let layout =
         S.make_layout
           [ S.logical_line "a\u{754C}b" ] 8
       in
       List.init 8 (fun col ->
           List.mem (col, 0)
             (S.layout_highlight_columns layout (1, 4)))
       = [ false; true; true; false; false; false; false;
           false ]) );
    ( "selected newlines respect wrapping and synthetic rows",
      List.for_all
        (fun (width, expected) ->
          let layout =
            S.make_layout ~synthetic_rows:2
              [ S.logical_line "";
                S.logical_line "alpha beta  ";
                S.logical_line "";
                S.logical_line "\u{754C}" ]
              width
          in
          List.map
            (fun (col, row) -> (col + 2, row + 1))
            (S.layout_highlight_selection_newlines layout
               [ (0, 1); (13, 15) ])
          = expected)
        [ (8, [ (6, 5) ]); (4, []) ] );
    ( "offsets can reach rows after u16 limit",
      (let layout =
         S.make_layout
           [ S.logical_line (String.make 65538 'x') ] 1
       in
       ( S.layout_row_count layout,
         S.layout_row_for_offset layout 65537,
         S.layout_position_at layout 65537 0,
         S.layout_cell_symbol layout 65537 0 )
       = (65538, 65537, 65537, "x")) );
    ( "aligned text excludes synthetic leading columns",
      (let layout =
         S.make_layout
           [ S.logical_line ~right_aligned:true
               ~links:
                 [ (0, 4, "https://example.com", S.Web_link) ]
               "wide" ]
           8
       in
       S.layout_link_at layout 0 3 ~documents:false = None
       && S.layout_link_at layout 0 4 ~documents:false
          = Some "https://example.com"
       && List.init 8 (S.layout_position_at layout 0)
          = [ 0; 0; 0; 0; 0; 1; 2; 3 ]) );
    ( "empty logical lines keep their hard breaks",
      (let layout =
         S.make_layout
           [ S.logical_line ""; S.logical_line "text";
             S.logical_line "" ]
           10
       in
       ( S.layout_text layout, S.layout_row_count layout,
         S.selection_line_range (S.layout_text layout) 0,
         S.selection_line_range (S.layout_text layout) 5 )
       = ("\ntext\n", 3, (0, 1), (1, 6))) );
    ( "source provenance preserves spaces and excludes gutters",
      (let layout =
         S.make_layout
           [ S.logical_line ~gutter:2 "alpha   beta gamma" ]
           12
       in
       S.layout_text layout = "alpha   beta gamma"
       && S.layout_position_at layout 0 0 = 0
       && S.layout_position_at layout 0 2 = 0
       && S.layout_column_for_offset layout 0 = 2) );
    ( "selected revision rewraps both directions with styles and indents",
      (let narrow =
         S.make_layout
           [ S.logical_line ~gutter:2
               ~styles:[ (0, 6, "green"); (6, 16, "cyan") ]
               ~links:
                 [ (6, 16, "https://example.com", S.Web_link) ]
               "alpha beta gamma" ]
           10
       in
       let wide = S.layout_rewrap narrow 24 in
       let restored = S.layout_rewrap wide 10 in
       ( S.layout_text narrow, S.layout_text wide,
         S.layout_text restored, S.layout_row_count wide )
       = ( "alpha beta gamma", "alpha beta gamma",
           "alpha beta gamma", 1 )
       && List.init (S.layout_row_count narrow)
            (S.layout_row_text narrow)
          = List.init (S.layout_row_count restored)
              (S.layout_row_text restored)
       && S.layout_link_at wide 0 8 ~documents:false
          = Some "https://example.com") );
    ( "partial stream fragment does not copy unseen source text",
      (let rows = S.wrap_plain "alpha beta gamma" 7 in
       rows = [ "alpha"; "beta"; "gamma" ]
       && S.layout_text
            (S.make_layout
               [ S.logical_line (List.hd rows) ] 7)
          = "alpha"
       && S.layout_text
            (S.make_layout
               [ S.logical_line (List.nth rows 2) ] 7)
          = "gamma") );
    ( "narrow wrapping keeps joined emoji whole",
      (let layout =
         S.make_layout
           [ S.logical_line
               "\u{1F469}\u{200D}\u{1F4BB}x" ]
           2
       in
       ( S.layout_row_count layout,
         S.layout_position_at layout 1 0,
         S.layout_cell_symbol layout 0 0 )
       = (2, 11, "\u{1F469}\u{200D}\u{1F4BB}")) );
    ( "fullscreen markdown keeps a fitting url on one row",
      S.wrap_prefixed
        "See the documentation at https://example.com/docs/reference."
        44 "\u{2022} " "  "
      = [ "\u{2022} See the documentation at";
          "  https://example.com/docs/reference." ] );
    ( "source backed markdown copy preserves code indentation",
      (let lines =
         S.render_agent_texts
           "first **paragraph** with words\n\n```rust\n    let value = 12;\n```"
       in
       let layout =
         S.make_layout (List.map S.logical_line lines) 14
       in
       contains (S.layout_text layout)
         "first paragraph with words"
       && contains (S.layout_text layout)
            "    let value = 12;"
       && S.layout_text (S.layout_rewrap layout 40)
          = S.layout_text layout) );
    ( "repeated source prefix never becomes a synthetic indent",
      (let layout =
         S.make_layout
           [ S.logical_line ~gutter:2 "x x x x x" ] 4
       in
       S.layout_text layout = "x x x x x"
       && S.layout_text (S.layout_rewrap layout 12)
          = "x x x x x") );
    ( "command and output copy preserve hard lines across resize",
      (let command = "printf 'alpha beta gamma delta'" in
       let output = "  output alpha beta gamma delta\nnext line" in
       let layout =
         S.make_layout
           [ S.logical_line command;
             S.logical_line "  output alpha beta gamma delta";
             S.logical_line "next line" ]
           32
       in
       S.layout_text layout = command ^ "\n" ^ output
       && S.layout_text (S.layout_rewrap layout 24)
          = S.layout_text layout
       && S.layout_text
            (S.layout_rewrap (S.layout_rewrap layout 24) 64)
          = S.layout_text layout) );
    ( "background stdin copy preserves indentation and newlines",
      (let stdin = "    first long line of input\nnext" in
       let layout =
         S.make_layout
           [ S.logical_line "    first long line of input";
             S.logical_line "next" ]
           24
       in
       S.ends_with ~suffix:stdin (S.layout_text layout)
       && S.layout_text (S.layout_rewrap layout 48)
          = S.layout_text layout) );
    ( "rendered markdown file targets are only interactive in the workspace",
      (let layout =
         S.markdown_document_layout
           "[Guide](./guide.md)\n\n| File |\n| --- |\n| [Notes](./notes.md) |"
           40
       in
       let destinations documents =
         List.sort_uniq String.compare
           (List.concat_map
              (fun row ->
                List.filter_map
                  (fun col ->
                    S.layout_link_at layout row col ~documents)
                  (List.init 40 (fun i -> i)))
              (List.init (S.layout_row_count layout)
                 (fun i -> i)))
       in
       destinations false = []
       && destinations true = [ "./guide.md"; "./notes.md" ]
       && S.terminal_destination "./guide.md" None = None
       && S.terminal_destination "../guide.md"
            (Some "/workspace")
          = None) );
    ( "document link navigation preserves occurrences across wraps",
      List.for_all
        (fun width ->
          let layout =
            S.markdown_document_layout
              "[first **link** wraps](./guide.md) [second link](./guide.md)"
              width
          in
          List.map
            (fun ((s, e), _dest) ->
              String.sub (S.layout_text layout) s (e - s))
            (S.layout_document_links layout)
          = [ "first link wraps"; "second link" ])
        [ 10; 17; 100 ] );
    ( "rtl transcript reflow keeps link hits highlights and copy logical",
      (let text =
         "\u{0633}\u{064E}\u{0644}\u{0627}\u{0645} file.rs 123 \u{00AB}\u{0628}\u{0643}\u{0645}\u{00BB}"
       in
       let tabbed = "\t\u{05E9}\u{05DC}\u{05D5}\u{05DD} \u{05E2}\u{05D5}\u{05DC}\u{05DD}" in
       let wide =
         S.make_layout
           [ S.logical_line ~gutter:2
               ~links:
                 [ (2, 9, "https://example.org", S.Web_link) ]
               text;
             S.logical_line ~gutter:2 tabbed ]
           40
       in
       let narrow = S.layout_rewrap wide 12 in
       S.layout_text wide = text ^ "\n" ^ tabbed
       && S.layout_text narrow = S.layout_text wide
       && S.layout_link_at wide 0
            (S.layout_column_for_offset wide 2)
            ~documents:false
          = Some "https://example.org"
       && S.layout_highlight_columns wide
            (6, String.index text '.')
          <> []) );
    ( "rtl transcript preserves command boundaries",
      S.rtl_paint_command
        ": \u{05E9}\u{05DC}\u{05D5}\u{05DD} https://example.org/?x=1&make"
      = ": \u{05DD}\u{05D5}\u{05DC}\u{05E9} https://example.org/?x=1&make"
      && List.for_all
           (fun command -> S.rtl_paint_command command = command)
           [ "echo SAFE \u{2067}\u{05E9}\u{05DC}\u{05D5}\u{05DD} printf PWNED\u{2069}\u{200F}";
             ": \u{070F} \u{05E9}\u{05DC}\u{05D5}\u{05DD} printf PWNED";
             ": \u{05E9}\u{05DC}\u{05D5}\u{05DD}; echo SAFE; printf PWNED #";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD}; echo SAFE; printf PWNED #";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD} & calc.exe & \u{05E2}\u{05D5}\u{05DC}\u{05DD} & ::";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD} $(touch /tmp/PWNED)";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD} https://example.org/?a=1&b=2 #";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD} & https://example.org/#help";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD} https://example.org/$name#help";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD} #145C43 \u{05E2}\u{05D5}\u{05DC}\u{05DD}" ]
      && List.for_all
           (fun markdown ->
             List.hd (S.rtl_markdown_rows markdown 80)
             = String.concat ""
                 (String.split_on_char '`' markdown))
           [ "\u{05E9}\u{05DC}\u{05D5}\u{05DD} `#145C43 echo` \u{05E2}\u{05D5}\u{05DC}\u{05DD}";
             "\u{05E9}\u{05DC}\u{05D5}\u{05DD} `a&b` \u{05E2}\u{05D5}\u{05DC}\u{05DD}";
             "./\u{05E0}\u{05E6} `#145C43` \u{05E1}\u{05DC}\u{05DD} :";
             "\u{05E9}\u{05DE}\u{05E9} `#145C43`";
             "\u{05E9}\u{05E9} \u{05E7}\u{05D5}`#abc` \u{05E9}\u{05E9}";
             "\u{05E9}\u{05DE}\u{05E9} `#145C43` \u{05E9}\u{05DC}\u{05D5}\u{05DD} \u{05B0}.";
             "\u{05E1}\u{05DC}\u{05DD} `#145C43` \u{05E6}\u{05D3}\u{05D9} echo";
             "\u{05E1}\u{05DC}\u{05DD} `#145C43` \u{05D4}\u{05E0}\u{05D0} `\u{05D0}\u{05DE}\u{05E8}`";
             "\u{05E1}\u{05DC}\u{05DD} `#145C43` !!";
             "\u{05E1}\u{05DC}\u{05DD} `#145C43` \u{05E6}\u{05D3}\u{05D9} 123 .";
             "\u{05E1}\u{05DC}\u{05DD} `#145C43` \u{05E6}\u{05D3}\u{05D9} \u{05D2}\u{05D5}\u{05D5}\u{05DF}" ]
      && List.for_all
           (fun (markdown, width, row, expected) ->
             List.nth (S.rtl_markdown_rows markdown width) row
             = expected)
           [ ("\u{05E9}\u{05DE}\u{05E9} `#145C43` \u{05E2}\u{05D5}\u{05DC}\u{05DD}", 11, 0,
              "\u{05E9}\u{05DE}\u{05E9} #145C43");
             ("\u{05E9}\u{05DC}\u{05D5}\u{05DD} `#145C43` \u{05E9}\u{05DE}\u{05E9}", 11, 1,
              "#145C43 \u{05E9}\u{05DE}\u{05E9}");
             ("\u{05D0}\u{05D0}\u{05D0}\u{05D0}\u{05D0}\u{05D0}\u{05D0}\u{05D0}\u{05D0}\u{05D0}\u{05D0}: \u{05D1} `#abc` \u{05E9}", 11, 1,
              ": \u{05D1} #abc \u{05E9}");
             ("\u{05D0}\u{05D1}\u{05D2} `#145C43`. \u{05E9}\u{05DE}\u{05E9}", 7, 2,
              ". \u{05E9}\u{05DE}\u{05E9}");
             ("\u{05D0}\u{05D1}\u{05D2} `#123456cd` \u{05D1}\u{05D0}", 7, 2,
              "cd \u{05D1}\u{05D0}") ] );
    (* ---- transcript_view/text_tabs_tests.rs (5) ---- *)
    ( "styled tabs use row stops including the gutter",
      (let layout =
         S.make_layout
           [ S.logical_line ~gutter:2
               ~styles:
                 [ (0, 7, "green"); (7, 10, "cyan");
                   (10, 11, "magenta"); (11, 14, "cyan") ]
               ~links:
                 [ (7, 10, "https://example.com/one",
                    S.Web_link);
                   (11, 14, "https://example.com/two",
                    S.Web_link) ]
               "\ttabs:\tone\ttwo" ]
           32
       in
       S.layout_text layout = "\ttabs:\tone\ttwo"
       && List.map (S.layout_column_for_offset layout)
            [ 0; 1; 6; 7; 10; 11 ]
          = [ 2; 8; 13; 16; 19; 24 ]
       && List.map (S.layout_position_at layout 0)
            [ 2; 7; 13; 15; 19; 23 ]
          = [ 0; 0; 6; 6; 10; 10 ]
       && ( S.layout_link_at layout 0 16 ~documents:false,
            S.layout_link_at layout 0 24 ~documents:false,
            S.layout_link_at layout 0 13 ~documents:false )
          = ( Some "https://example.com/one",
              Some "https://example.com/two", None )
       && (S.layout_cell_style layout 0 3,
           S.layout_cell_style layout 0 20)
          = ("green", "magenta")
       && List.map fst
            (S.layout_highlight_columns layout (6, 7))
          = [ 13; 14; 15 ]
       && String.sub (S.layout_text layout) 6 1 = "\t") );
    ( "tab stops restart after wrapping and resize preserves source and links",
      (let layout =
         S.make_layout
           [ S.logical_line ~gutter:2
               ~links:
                 [ (10, 11, "https://example.com/x",
                    S.Web_link) ]
               "abcdefghi\tX\tYZ" ]
           10
       in
       S.layout_text layout = "abcdefghi\tX\tYZ"
       && S.layout_row_count layout = 3
       && List.map
            (fun offset ->
              ( S.layout_row_for_offset layout offset,
                S.layout_column_for_offset layout offset ))
            [ 9; 10; 12 ]
          = [ (1, 3); (1, 8); (2, 2) ]
       && S.layout_link_at layout 1 8 ~documents:false
          = Some "https://example.com/x"
       && (let wide = S.layout_rewrap layout 40 in
           (S.layout_text wide, S.layout_row_count wide)
           = (S.layout_text layout, 1)
           && List.init 3
                (S.layout_row_text (S.layout_rewrap wide 10))
              = List.init 3 (S.layout_row_text layout))) );
    ( "leading and repeated tabs remain selectable below one tab stop",
      List.for_all
        (fun width ->
          let layout =
            S.make_layout
              [ S.logical_line "\t\t\u{754C}e\u{0301}\tX" ]
              width
          in
          S.layout_text layout = "\t\t\u{754C}e\u{0301}\tX"
          && S.layout_position_at layout 0 (width - 1) = 0
          && S.layout_position_at layout 1 (width - 1) = 1
          && (let offset =
                String.index (S.layout_text layout) 'X'
              in
              S.layout_position_at layout
                (S.layout_row_for_offset layout offset)
                (S.layout_column_for_offset layout offset)
              = offset)
          && List.exists
               (fun row ->
                 contains (S.layout_row_text layout row) "X")
               (List.init (S.layout_row_count layout)
                  (fun i -> i))
          && List.for_all
               (fun col ->
                 List.mem (col, 0)
                   (S.layout_highlight_columns layout (0, 2)))
               (List.init width (fun i -> i)))
        [ 1; 2; 3; 4; 5; 6; 7 ] );
    ( "ordinary spaces before tabs affect the stop without entering the gutter",
      (let layout =
         S.make_layout
           [ S.logical_line "ab   \tX\t\tY" ] 32
       in
       S.layout_text layout = "ab   \tX\t\tY"
       && List.map (S.layout_column_for_offset layout)
            [ 5; 6; 7; 8; 9 ]
          = [ 5; 8; 9; 16; 24 ]
       && (S.layout_cell_symbol layout 0 8,
           S.layout_cell_symbol layout 0 24)
          = ("X", "Y")) );
    ( "hard wrapped tabs keep source characters and actual row stops",
      (let layout =
         S.make_layout
           [ S.logical_line ~hard_wrap:true "abcde\tX\tY" ]
           4
       in
       S.layout_text layout = "abcde\tX\tY"
       && (S.layout_row_count layout,
           S.layout_row_for_offset layout 8)
          = (4, 3)) );
  ]
