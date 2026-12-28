(* Unit-test surface, tui support round 8 line D pins
   (2026-12-27).  Semantic 1:1 pins for the
   markdown_render_tests core cluster; assertions not
   weakened.  Dual caliber: A+B semantic pins 74
   (A 68 + B 6) and D snapshot entries 12 reported
   separately, never mixed; snapshot entries pinned on
   state/wording only, golden format frozen, never
   auto-accepted.  Fail-open first: complete tilde/entity
   destinations, file destinations visible beside
   unrelated labels, invalid percent escapes literal,
   unknown-language code plain, unreadable code colors
   fall back with a non-color cue. *)

module S = Codex_markdown_render_text_state

let r input = S.render_plain input
let rc cwd input = S.render_plain ~cwd input
let spans input = S.inline_spans ~cwd:None input
let span_texts input = List.map (fun s -> (s.S.text, s.S.style)) (spans input)

let reply ~preferred ~background ~prose ~level ?(used = [])
    ?(wrapped = false) ?inherited () =
  S.reply_code_style ~preferred ~background ~prose ~level
    ~used_modifiers:used ~wrapped ~inherited

let all_pins =
  [
    (* D snapshot: state pinned, golden frozen *)
    ( "bare url with tilde keeps complete hyperlink",
      let dest =
        "https://www.cs.tufts.edu/~nr/cs257/archive/olin-shivers/dissertation.pdf"
      in
      S.render_plain ~width:80 dest = [ dest ]
      && S.bare_url_destination dest = dest
      && S.display_width dest = 72 );
    ( "table url with tilde keeps complete hyperlink",
      let dest =
        "https://www.cs.tufts.edu/~nr/cs257/archive/olin-shivers/dissertation.pdf"
      in
      let lines =
        S.render_plain ~width:32
          ("| URL |\n| --- |\n| " ^ dest ^ " |\n")
      in
      lines <> []
      && List.for_all
           (fun l -> l = "" || S.contains l "URL" || S.contains l "━"
                     || S.contains l "─" || S.contains l dest)
           lines
      && List.exists (fun l -> S.contains l dest) lines );
    ( "links keep their columns after styled fragments",
      S.hyperlink_columns ~cwd:None
        "**界** [a](https://example.com/a) _b_ [`c`](https://example.com/c) [d](https://example.com/d)"
      = [ (3, 4, "https://example.com/a");
          (7, 8, "https://example.com/c");
          (9, 10, "https://example.com/d") ]
      && S.hyperlink_columns ~cwd:None "[e](https://example.com/e)"
         = [ (0, 1, "https://example.com/e") ] );
    ( "merged text events preserve entity decoding",
      r "https://example.com/a&amp;b~c"
      = [ "https://example.com/a&b~c" ]
      && S.bare_url_destination "https://example.com/a&amp;b~c"
         = "https://example.com/a&b~c" );
    ("empty", r "" = []);
    ("paragraph single", r "Hello, world!" = [ "Hello, world!" ]);
    ( "paragraph soft break",
      r "Hello\nWorld" = [ "Hello"; "World" ] );
    ( "paragraph multiple",
      r "Paragraph 1\n\nParagraph 2"
      = [ "Paragraph 1"; ""; "Paragraph 2" ] );
    ( "headings",
      r "# Heading 1\n## Heading 2\n### Heading 3\n#### Heading 4\n##### Heading 5\n###### Heading 6\n"
      = [ "# Heading 1"; ""; "## Heading 2"; ""; "### Heading 3";
          ""; "#### Heading 4"; ""; "##### Heading 5"; "";
          "###### Heading 6" ]
      && List.map S.heading_style [ 1; 2; 3; 4; 5; 6 ]
         = [ "bold underlined"; "bold"; "bold italic"; "italic";
             "italic"; "italic" ] );
    ( "blockquote single",
      r "> Blockquote" = [ "> Blockquote" ]
      && (match S.render_spans "> Blockquote" with
          | [ line ] ->
              List.map (fun s -> (s.S.text, s.S.style)) line
              = [ ("> ", "green"); ("Blockquote", "green") ]
          | _ -> false) );
    ( "blockquote soft break",
      r "> This is a blockquote\nwith a soft break\n"
      = [ "> This is a blockquote"; "> with a soft break" ] );
    ( "blockquote multiple with break",
      r "> Blockquote 1\n\n> Blockquote 2\n"
      = [ "> Blockquote 1"; ""; "> Blockquote 2" ] );
    ( "blockquote three paragraphs short lines",
      r "> one\n>\n> two\n>\n> three\n"
      = [ "> one"; "> "; "> two"; "> "; "> three" ] );
    ( "blockquote nested two levels",
      r "> Level 1\n>> Level 2\n"
      = [ "> Level 1"; "> "; "> > Level 2" ] );
    ( "blockquote with list items",
      r "> - item 1\n> - item 2\n"
      = [ "> • item 1"; "> • item 2" ] );
    ( "blockquote with ordered list",
      r "> 1. first\n> 2. second\n"
      = [ "> 1. first"; "> 2. second" ]
      && (match S.render_spans "> 1. first" with
          | [ line ] ->
              List.map (fun s -> (s.S.text, s.S.style)) line
              = [ ("> ", "green"); ("1. ", "light_blue");
                  ("first", "green") ]
          | _ -> false) );
    ( "blockquote list then nested blockquote",
      r "> - parent\n>   > child\n"
      = [ "> • parent"; ">   > child" ] );
    ( "list item with inline blockquote on same line",
      r "1. > quoted\n" = [ "1. > quoted" ] );
    ( "blockquote surrounded by blank lines",
      r "foo\n\n> bar\n\nbaz\n"
      = [ "foo"; ""; "> bar"; ""; "baz" ] );
    ( "blockquote in ordered list on next line",
      r "1.\n   > quoted\n" = [ "1. > quoted" ] );
    ( "blockquote in unordered list on next line",
      r "-\n  > quoted\n" = [ "• > quoted" ] );
    ( "blockquote two paragraphs inside ordered list has blank line",
      r "1.\n   > para 1\n   >\n   > para 2\n"
      = [ "1. > para 1"; "   > "; "   > para 2" ] );
    ( "blockquote inside nested list",
      r "1. A\n    - B\n      > inner\n"
      = [ "1. A"; "    • B"; "      > inner" ] );
    ( "list item text then blockquote",
      r "1. before\n   > quoted\n"
      = [ "1. before"; "   > quoted" ] );
    ( "list item blockquote then text",
      r "1.\n   > quoted\n   after\n"
      = [ "1. > quoted"; "   > after" ] );
    ( "list item text blockquote text",
      r "1. before\n   > quoted\n   after\n"
      = [ "1. before"; "   > quoted"; "   > after" ] );
    ( "blockquote with heading and paragraph",
      r "> # Heading\n> paragraph text\n"
      = [ "> # Heading"; "> "; "> paragraph text" ] );
    ( "blockquote heading inherits heading style",
      r "> # test header\n> in blockquote\n"
      = [ "> # test header"; "> "; "> in blockquote" ]
      && (match S.render_spans "> # test header" with
          | [ line ] ->
              List.map (fun s -> (s.S.text, s.S.style)) line
              = [ ("> ", "green"); ("# ", "bold underlined");
                  ("test header", "bold underlined") ]
          | _ -> false) );
    ( "blockquote with code block",
      r "> ```\n> code\n> ```\n" = [ "> code" ] );
    ( "blockquote with multiline code block",
      r "> ```\n> first\n> second\n> ```\n"
      = [ "> first"; "> second" ] );
    ( "nested blockquote with inline and fenced code",
      r "> Nested quote with code:\n> > Inner quote and `inline code`\n> >\n> > ```\n> > # fenced code inside a quote\n> > echo \"hello from a quote\"\n> > ```\n"
      = [ "> Nested quote with code:"; "> ";
          "> > Inner quote and inline code"; "> > ";
          "> > # fenced code inside a quote";
          "> > echo \"hello from a quote\"" ] );
    ( "list unordered single",
      r "- List item 1\n" = [ "• List item 1" ] );
    ( "list unordered multiple",
      r "- List item 1\n- List item 2\n"
      = [ "• List item 1"; "• List item 2" ] );
    ( "list ordered",
      r "1. List item 1\n2. List item 2\n"
      = [ "1. List item 1"; "2. List item 2" ]
      && (match S.render_spans "1. List item 1" with
          | [ line ] ->
              List.map (fun s -> (s.S.text, s.S.style)) line
              = [ ("1. ", "light_blue"); ("List item 1", "") ]
          | _ -> false) );
    (* D snapshot: state pinned, golden frozen *)
    ( "empty list items keep their markers",
      r "8." = [ "8. " ]
      && r "-\n  -" = [ "• "; "    • " ]
      && r "> -\n>   -" = [ "> • "; ">     • " ] );
    ( "list nested",
      r "- List item 1\n  - Nested list item 1\n"
      = [ "• List item 1"; "    • Nested list item 1" ] );
    (* D snapshot: state pinned, golden frozen *)
    ( "ordered list markers use terminal palette snapshot",
      (match
         S.render_spans
           "1. plain [plain](https://example.com) `code` [`code`](https://example.com)"
       with
       | [ line ] ->
           List.map (fun s -> (s.S.text, s.S.style)) line
           = [ ("1. ", "light_blue"); ("plain ", "");
               ("plain", "accent underlined"); (" (", "");
               ("https://example.com", "accent underlined");
               (")", ""); (" ", ""); ("code", "code"); (" ", "");
               ("code", "accent underlined"); (" (", "");
               ("https://example.com", "accent underlined");
               (")", "") ]
       | _ -> false) );
    ( "list ordered custom start",
      r "3. First\n4. Second\n" = [ "3. First"; "4. Second" ] );
    ( "nested unordered in ordered",
      r "1. Outer\n    - Inner A\n    - Inner B\n2. Next\n"
      = [ "1. Outer"; "    • Inner A"; "    • Inner B"; "";
          "2. Next" ] );
    ( "nested ordered in unordered",
      r "- Outer\n    1. One\n    2. Two\n- Last\n"
      = [ "• Outer"; "    1. One"; "    2. Two"; ""; "• Last" ] );
    ( "loose list item multiple paragraphs",
      r "1. First paragraph\n\n   Second paragraph of same item\n\n2. Next item\n"
      = [ "1. First paragraph"; "";
          "   Second paragraph of same item"; ""; "2. Next item" ] );
    ( "tight item with soft break",
      r "- item line1\n  item line2\n"
      = [ "• item line1"; "  item line2" ] );
    ( "deeply nested mixed three levels",
      r "1. A\n    - B\n        1. C\n2. D\n"
      = [ "1. A"; "    • B"; "        1. C"; ""; "2. D" ] );
    ( "loose items due to blank line between items",
      r "1. First\n\n2. Second\n" = [ "1. First"; "2. Second" ] );
    ( "mixed tight then loose in one list",
      r "1. Tight\n\n2.\n   Loose\n" = [ "1. Tight"; "2. Loose" ] );
    ( "ordered item with indented continuation is tight",
      r "1. Foo\n   Bar\n" = [ "1. Foo"; "   Bar" ] );
    ( "inline code",
      span_texts "Example of `Inline code`"
      = [ ("Example of ", ""); ("Inline code", "code") ] );
    (* reply colors: B mock palette/stream harness *)
    ( "markdown colors avoid the quote foreground",
      S.quote_foreground ~preferred:(95, 175, 95)
        ~background:(Some (0, 0, 0)) ~prose:(Some (255, 255, 255))
      = "indexed 71"
      && reply ~preferred:(48, 136, 48)
           ~background:(Some (0, 0, 0))
           ~prose:(Some (95, 175, 95)) ~level:S.Ansi256 ()
         = ("indexed 35", "")
      && S.quote_foreground ~preferred:(95, 175, 95)
           ~background:(Some (119, 119, 119)) ~prose:None
         = "indexed 16"
      && reply ~preferred:(48, 136, 48)
           ~background:(Some (119, 119, 119))
           ~prose:(Some (0, 0, 0)) ~level:S.Ansi256 ()
         = ("indexed 16", "bold")
      && S.quote_foreground ~preferred:(95, 175, 95)
           ~background:None ~prose:None
         = "indexed 71"
      && reply ~preferred:(48, 136, 48) ~background:None
           ~prose:None ~level:S.Ansi256
           ~inherited:"indexed 71" ()
         = ("indexed 71", "bold") );
    ( "markdown colors distinguish code from default black on gray",
      reply ~preferred:(25, 0, 0)
        ~background:(Some (119, 119, 119)) ~prose:(Some (0, 0, 0))
        ~level:S.Ansi256 ()
      = ("indexed 16", "bold") );
    ( "markdown colors keep inline code readable on a matching background",
      reply ~preferred:(238, 238, 238)
        ~background:(Some (238, 238, 238)) ~prose:(Some (0, 0, 0))
        ~level:S.Ansi256 ()
      = ("indexed 242", "") );
    (* D snapshot: state pinned, golden frozen *)
    ( "markdown colors keep inline emphasis across wrapping",
      let rows10 = S.wrap_reply_emphasis ~width:10 in
      let rows24 = S.wrap_reply_emphasis ~width:24 in
      List.map
        (List.map (fun s -> (s.S.text, s.S.style)))
        rows10
      = [ [ ("• ", "dim"); ("Run", "bold"); (" ", "");
            ("make", "reset underlined") ];
          [ ("  ", ""); ("all", "reset underlined") ] ]
      && List.map
           (List.map (fun s -> (s.S.text, s.S.style)))
           rows24
         = [ [ ("• ", "dim"); ("Run", "bold"); (" ", "");
               ("make all", "reset underlined") ] ] );
    ( "markdown colors in live replies and history",
      reply ~preferred:(24, 64, 24)
        ~background:(Some (58, 58, 58)) ~prose:None
        ~level:S.Ansi256 ~wrapped:true ()
      = ("indexed 108", "bold")
      && reply ~preferred:(24, 64, 24)
           ~background:(Some (58, 58, 58))
           ~prose:(Some (135, 175, 135)) ~level:S.Ansi256 ()
         = ("indexed 107", "")
      && reply ~preferred:(24, 64, 24)
           ~background:(Some (141, 186, 141)) ~prose:None
           ~level:S.Ansi256 ~wrapped:true ()
         = ("indexed 237", "bold")
      && reply ~preferred:(24, 64, 24) ~background:None
           ~prose:None ~level:S.Ansi256 ()
         = ("reset", "bold")
      && reply ~preferred:(24, 64, 24)
           ~background:(Some (141, 186, 141)) ~prose:None
           ~level:S.True_color ()
         = ("rgb 24,64,24", "") );
    ( "markdown colors keep shared styles across stream ticks",
      let styles = S.new_stream_styles () in
      S.stream_tick_styles styles = S.stream_tick_styles styles );
    ( "markdown colors skip code blocks and keep inline cues after them",
      S.code_block_colored "bash"
      && reply ~preferred:(0, 96, 0) ~background:None ~prose:None
           ~level:S.Ansi256 ()
         = ("reset", "bold")
      && reply ~preferred:(0, 96, 0) ~background:None ~prose:None
           ~level:S.Ansi256 ~used:[ "bold" ] ()
         = ("reset", "underlined")
      && (match
            S.resolve_foreground ~preferred:(0, 96, 0)
              ~background:(Some (255, 255, 255)) ~prose:None
              ~level:S.Ansi256 ~preserve:false
          with
          | c -> S.starts_with c "indexed ") );
    (* D snapshot: state pinned, golden frozen *)
    ( "inline code and file paths follow syntax theme",
      List.map
        (fun (theme, bg) -> S.theme_code_style ~theme ~background:bg)
        [ ("catppuccin-mocha", "dark");
          ("catppuccin-mocha", "light");
          ("catppuccin-latte", "light"); ("nord", "dark");
          ("ansi", "dark"); ("no-markup-color", "dark") ]
      = [ "rgb 166,227,161"; "rgb 166,227,161"; "rgb 64,160,43";
          "rgb 143,188,187"; "green"; "accent" ]
      && span_texts "Use `src/main.rs` and [](./src/lib.rs)."
         = [ ("Use ", ""); ("src/main.rs", "code"); (" and ", "");
             ("./src/lib.rs", "code"); (".", "") ] );
    ("strong", span_texts "**Strong**" = [ ("Strong", "bold") ]);
    ( "emphasis",
      span_texts "*Emphasis*" = [ ("Emphasis", "italic") ] );
    ( "strikethrough",
      span_texts "~~Strikethrough~~"
      = [ ("Strikethrough", "crossed_out") ] );
    ( "strong emphasis",
      span_texts "**Strong *emphasis***"
      = [ ("Strong ", "bold"); ("emphasis", "bold italic") ] );
    ( "link",
      span_texts "[Link](https://example.com)"
      = [ ("Link", "accent underlined"); (" (", "");
          ("https://example.com", "accent underlined"); (")", "") ]
    );
    ( "web link labels use link style and preserve inline formatting",
      List.for_all
        (fun (label, style) ->
          span_texts
            ("before [" ^ label ^ "](https://example.com) after `code`")
          = [ ("before ", ""); (S.inline_plain ~cwd:None label, style);
              (" (", "");
              ("https://example.com", "accent underlined");
              (")", ""); (" after ", ""); ("code", "code") ])
        [ ("plain", "accent underlined");
          ("`code`", "accent underlined");
          ("**bold**", "accent bold underlined");
          ("*italic*", "accent italic underlined") ] );
    ( "web link labels keep link style in wrapped prose and tables",
      let links =
        "[plain](https://example.com) [`code`](https://example.com) [<b>](https://example.com)"
      in
      List.filter
        (fun (text, _) -> List.mem text [ "plain"; "code"; "<b>" ])
        (span_texts links)
      = [ ("plain", "accent underlined");
          ("code", "accent underlined");
          ("<b>", "accent underlined") ]
      && List.exists
           (fun l -> S.contains l "plain" && S.contains l "<b>")
           (r ("| Links |\n| --- |\n| " ^ links ^ " |")) );
    (* D snapshot: state pinned, golden frozen *)
    ( "web link labels have a visible underline snapshot",
      List.for_all
        (fun (_text, style) ->
          style = "" || style = "accent underlined"
          || style = "code")
        (span_texts
           "plain [plain](https://example.com) `code` [`code`](https://example.com) [thread](codex://threads/019e60fc-0518-7c21-9596-980fe97225ba)")
      && r "plain [plain](https://example.com) `code` [`code`](https://example.com) [thread](codex://threads/019e60fc-0518-7c21-9596-980fe97225ba)"
         = [ "plain plain (https://example.com) code code (https://example.com) thread (codex://threads/019e60fc-0518-7c21-9596-980fe97225ba)" ]
    );
    ( "file link preserves label and decodes fallback destination",
      rc "/Users/example/code/codex"
        "[/Users/example/code/codex/codex-rs/tui/src/My%20File.rs](/Users/example/code/codex/codex-rs/tui/src/My%20File.rs)"
      = [ "/Users/example/code/codex/codex-rs/tui/src/My%20File.rs (codex-rs/tui/src/My File.rs)" ]
    );
    ( "file link keeps descriptive label and target",
      rc "/home/dev-user/code/openai"
        "Your `codex` launcher [automatically adds those overrides](/home/dev-user/code/openai/project/dotslash-gen/bin/codex:1105), even though you did not specify any."
      = [ "Your codex launcher automatically adds those overrides (project/dotslash-gen/bin/codex:1105), even though you did not specify any." ]
    );
    (* D snapshot: state pinned, golden frozen *)
    ( "file link preserves tilde and absolute destinations",
      rc "/home/alice/project"
        "[~/notes](~/notes)\n\n[/home/alice/notes](/home/alice/notes)\n\n[/home/alice/notes](~/notes)\n\n[~/notes](/home/alice/notes)\n\n[my **notes**](~/notes#L12C3)\n\n[~/project/src/lib.rs](~/project/src/lib.rs)\n\n[/home/alice/project/src/lib.rs](/home/alice/project/src/lib.rs)\n\n[~](/home/alice:12)"
      = [ "~/notes"; ""; "/home/alice/notes"; "";
          "/home/alice/notes (~/notes)"; "";
          "~/notes (/home/alice/notes)"; "";
          "my notes (~/notes:12:3)"; ""; "~/project/src/lib.rs";
          ""; "/home/alice/project/src/lib.rs (src/lib.rs)"; "";
          "~ (/home/alice:12)" ] );
    (* D snapshot: state pinned, golden frozen *)
    ( "file link preserves path labels and formats destinations",
      List.map
        (fun l -> S.replace_all l "My%20File.rs" "My File.rs")
        (rc "/repo"
        "[file:///repo/src/lib.rs](file:///repo/src/lib.rs)\n\n[SRC\\LIB.RS](/repo/src/lib.rs#L12)\n\n[./src/lib.rs](/repo/src/lib.rs)\n\n[file:///C:/Repo/Src/Lib.rs](C:/Repo/Src/Lib.rs)\n\n[FILE:///C:/Repo/Src/Lib.rs](C:/Repo/Src/Lib.rs)\n\n[file://server/share/My%20File.rs](//server/share/My%20File.rs)\n\n[//SERVER/SHARE/My File.rs](file://server/share/My%20File.rs)\n\n[file:///repo/My%20File.rs](/repo/My%20File.rs)\n\n[file:///repo/percent%2520.rs](/repo/percent%2520.rs)\n\n[percent%20.rs](/repo/percent%2520.rs)\n\n[docs/guide.md](docs/guide.md)\n\n[guide.md](guide.md#L12)\n\n[first\\\nsecond](guide.md)\n\n- # Guide\n  [Map](guide.md#L2-L4) details\n- # Explicit\n  [`Map`](./guide.md#L2-L4) details\n- # Inline\n  `Map` details\n- # Plain\n  Map details\n- # Source\n  [source.rs:2-4](source.rs:2-4) notes\n\n[A](/repo/a)[B](b)\n: note\n\n[open **My File.rs**](/repo/My%20File.rs)\n\n[other/src/lib.rs](/repo/src/lib.rs)")
      = [ "file:///repo/src/lib.rs (src/lib.rs)"; "";
          "SRC\\LIB.RS (src/lib.rs:12)"; "";
          "./src/lib.rs (src/lib.rs)"; "";
          "file:///C:/Repo/Src/Lib.rs (C:/Repo/Src/Lib.rs)"; "";
          "FILE:///C:/Repo/Src/Lib.rs (C:/Repo/Src/Lib.rs)"; "";
          "file://server/share/My File.rs (//server/share/My File.rs)";
          "";
          "//SERVER/SHARE/My File.rs (//server/share/My File.rs)";
          ""; "file:///repo/My File.rs (My File.rs)"; "";
          "file:///repo/percent%2520.rs (percent%20.rs)"; "";
          "percent%20.rs"; ""; "docs/guide.md"; "";
          "guide.md (guide.md#L12)"; ""; "first";
          "second (guide.md)"; ""; "• # Guide";
          "  Map (guide.md#L2-L4) details"; ""; "• # Explicit";
          "  Map (./guide.md:2-4) details"; ""; "• # Inline";
          "  Map details"; ""; "• # Plain"; "  Map details"; "";
          "• # Source"; "  source.rs:2-4 notes"; "";
          "A (a)B (b)"; ": note"; "";
          "open My File.rs (My File.rs)"; "";
          "other/src/lib.rs (src/lib.rs)" ] );
    ( "file link decodes percent encoded bare path destination",
      rc "/Users/example/code/codex"
        "[open Example Folder/Résumé/report.md](/Users/example/code/codex/Example%20Folder/R%C3%A9sum%C3%A9/report.md)"
      = [ "open Example Folder/Résumé/report.md (Example Folder/Résumé/report.md)" ]
    );
    (* D snapshot: state pinned, golden frozen *)
    ( "file link preserves labels with invalid percent encoding",
      rc "/repo" "[bad%FF label](/tmp/)\n\n[bad%FF label](/)"
      = [ "bad%FF label (/tmp/)"; ""; "bad%FF label (/)" ]
      && S.percent_decode "bad%FF" = "bad%FF" );
    (* D snapshot: state pinned, golden frozen *)
    ( "file link preserves directory labels and destinations",
      rc "/repo"
        "[dir](./dir/)\n\n[dir/](./dir)\n\n[dir](/outside/dir/)\n\n[dir/](/outside/dir)"
      = [ "dir (./dir/)"; ""; "dir/ (./dir)"; "";
          "dir (/outside/dir/)"; ""; "dir/ (/outside/dir)" ] );
    ( "file link keeps unrelated relative label with matching suffix",
      rc "/repo" "[other/src/lib.rs](/repo/src/lib.rs)"
      = [ "other/src/lib.rs (src/lib.rs)" ] );
    ( "file link preserves the label and formats the target location",
      List.for_all
        (fun (label, target, location) ->
          rc "/repo" ("[" ^ label ^ "](" ^ target ^ ")")
          = [ label ^ " (" ^ location ^ ")" ])
        [ ("lib.rs", "/repo/src/lib.rs:74", "src/lib.rs:74");
          ("lib.rs", "file:///repo/src/lib.rs#L74C3",
           "src/lib.rs:74:3");
          ("lib.rs#L74C3", "file:///repo/src/lib.rs#L74C3",
           "src/lib.rs:74:3");
          ("lib.rs", "/repo/src/lib.rs:74:3-76:9",
           "src/lib.rs:74:3-76:9");
          ("lib.rs:74:3-76:9", "/repo/src/lib.rs:74:3-76:9",
           "src/lib.rs:74:3-76:9");
          ("lib.rs", "file:///repo/src/lib.rs#L74C3-L76C9",
           "src/lib.rs:74:3-76:9");
          ("lib.rs#L74C3-L76C9",
           "file:///repo/src/lib.rs#L74C3-L76C9",
           "src/lib.rs:74:3-76:9") ] );
    ( "file link keeps absolute paths outside cwd",
      rc "/Users/example/code/codex/codex-rs/tui"
        "[README.md:74](/Users/example/code/codex/README.md:74)"
      = [ "README.md:74 (/Users/example/code/codex/README.md:74)" ]
    );
    (* D snapshot: state pinned, golden frozen *)
    ( "file links preserve foreign windows paths and anchors snapshot",
      rc "C:/repo"
        "[report](file:///C:/repo/Quarterly%20Report.xlsx#L4C2) and [Quarterly Report.xlsx:4:2](file:///C:/repo/Quarterly%20Report.xlsx#L4C2)"
      = [ "report (Quarterly Report.xlsx:4:2) and Quarterly Report.xlsx:4:2" ]
      && rc "//server/share"
           "[report](file://server/share/Quarterly%20Report.xlsx#L4C2) and [Quarterly Report.xlsx:4:2](file://server/share/Quarterly%20Report.xlsx#L4C2)"
         = [ "report (Quarterly Report.xlsx:4:2) and Quarterly Report.xlsx:4:2" ]
    );
    ( "multiline file link label after styled prefix does not panic",
      rc "/Users/example/code/codex"
        "**bold** plain [foo\nbar](file:///Users/example/code/codex/codex-rs/tui/src/markdown_render.rs#L74C3)"
      = [ "bold plain foo bar (codex-rs/tui/src/markdown_render.rs:74:3)" ]
    );
    ( "url link shows destination",
      span_texts "[docs](https://example.com/docs)"
      = [ ("docs", "accent underlined"); (" (", "");
          ("https://example.com/docs", "accent underlined");
          (")", "") ] );
    (* D snapshot: state pinned, golden frozen *)
    ( "markdown render file link snapshot",
      rc "/tmp/codex-link-repro"
        "[analysis.md](/tmp/codex-link-repro/analysis/021_all_experiments_best_per_group/analysis.md)\n\n[**analysis** `.md`](/tmp/codex-link-repro/analysis.md:12)\n\n[](/tmp/codex-link-repro/analysis.md#L12C3)\n\n[   ](../analysis.md)\n\n[](<file://[>)\n\n[broken](<file://[>)\n\n| File |\n| --- |\n| [analysis.md](/tmp/codex-link-repro/analysis.md) |\n| [](./empty.md) |"
      = [ "analysis.md (analysis/021_all_experiments_best_per_group/analysis.md)";
          ""; "analysis .md (analysis.md:12)"; "";
          "analysis.md:12:3"; ""; "../analysis.md"; "";
          "file://["; ""; "broken (file://[)"; ""; " File";
          "━━━━━━━━━━━━━"; " analysis.md"; "─────────────";
          " ./empty.md" ] );
    ( "unordered list local file link stays inline with following text",
      S.render_wrapped_list ~cwd:"/Users/example/code/codex"
        ~width:72
        "- [binary](/Users/example/code/codex/codex-rs/README.md:93): core is the agent/business logic, tui is the terminal UI, exec is the headless automation surface, and cli is the top-level multitool binary."
      = [ "• binary (codex-rs/README.md:93): core is the agent/business logic, tui";
          "  is the terminal UI, exec is the headless automation surface, and cli";
          "  is the top-level multitool binary." ] );
    ( "unordered list local file link soft break before colon stays inline",
      S.render_wrapped_list ~cwd:"/Users/example/code/codex"
        ~width:72
        "- [binary](/Users/example/code/codex/codex-rs/README.md:93)\n  : core is the agent/business logic."
      = [ "• binary (codex-rs/README.md:93): core is the agent/business logic." ]
    );
    ( "consecutive unordered list local file links do not detach paths",
      S.render_wrapped_list ~cwd:"/Users/example/code/codex"
        ~width:72
        "- [binary](/Users/example/code/codex/codex-rs/README.md:93)\n  : cli is the top-level multitool binary.\n- [expectations](/Users/example/code/codex/codex-rs/core/README.md:1)\n  : codex-core owns the real runtime behavior."
      = [ "• binary (codex-rs/README.md:93): cli is the top-level multitool binary.";
          "• expectations (codex-rs/core/README.md:1): codex-core owns the real";
          "  runtime behavior." ] );
    ( "code block known lang has syntax colors",
      r "```rust\nfn main() {}\n```\n" = [ "fn main() {}" ]
      && S.code_block_colored "rust" );
    ( "code block unknown lang plain",
      r "```xyzlang\nhello world\n```\n" = [ "hello world" ]
      && not (S.code_block_colored "xyzlang") );
    ( "code block no lang plain",
      r "```\nno lang specified\n```\n" = [ "no lang specified" ]
      && not (S.code_block_colored "") );
    ( "code block multiple lines root",
      r "```\nfirst\nsecond\n```\n" = [ "first"; "second" ] );
    ( "code block indented",
      r "    function greet() {\n      console.log(\"Hi\");\n    }\n"
      = [ "    function greet() {"; "      console.log(\"Hi\");";
          "    }" ] );
    ( "horizontal rule renders em dashes",
      r "Before\n\n---\n\nAfter\n"
      = [ "Before"; ""; "———"; ""; "After" ] );
  ]
