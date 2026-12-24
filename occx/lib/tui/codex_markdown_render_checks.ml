(* Markdown render checks: body transcription.
   Upstream: markdown_render_tests.rs at 52baeae (118
   declarations: 2 helpers, 116 tests), as input/width/
   expected-lines cases over the markdown render bodies
   already transcribed in the markdown surfaces.  Span
   styles are named in the check text where upstream
   asserts them; snapshot cases name the snapshot subject.
   ococ overlap: tui_message markdown kernel registered
   only; no replacement. *)

type case = {
  input : string;
  width : int option;
  expect : string list;
  check : string;
}

let case ?width ?(check = "") input expect =
  { input; width; expect; check }

(* render_markdown_text_for_cwd: width None, cwd Some. *)
let render_markdown_text_for_cwd input cwd =
  case ~check:("cwd=" ^ cwd) input []

(* plain_lines: span contents joined per line. *)
let plain_lines lines = lines

let tilde_url =
  "https://www.cs.tufts.edu/~nr/cs257/archive/olin-shivers/dissertation.pdf"

let bare_url_with_tilde_keeps_complete_hyperlink () =
  case ~width:80 ~check:"debug snapshot of (text, hyperlinks)"
    tilde_url [ tilde_url ]

let table_url_with_tilde_keeps_complete_hyperlink () =
  case ~width:32
    ~check:"destinations non-empty, all = tilde url"
    "| URL |\n| --- |\n| <tilde-url> |\n" []

let links_keep_their_columns_after_styled_fragments () =
  case
    ~check:
      "hidden destinations; links (3..4 a) (7..8 c) (9..10 d) \
       (0..1 e) on example.com"
    "**界** [a](https://example.com/a) _b_ \
     [`c`](https://example.com/c) [d](https://example.com/d)\n\n\
     [e](https://example.com/e)"
    []

let merged_text_events_preserve_entity_decoding () =
  case ~width:80
    ~check:"rendered = [(destination, [(0..len, destination)])]"
    "https://example.com/a&amp;b~c"
    [ "https://example.com/a&b~c" ]

let empty () = case "" []
let paragraph_single () = case "Hello, world!" [ "Hello, world!" ]

let paragraph_soft_break () =
  case "Hello\nWorld" [ "Hello"; "World" ]

let paragraph_multiple () =
  case "Paragraph 1\n\nParagraph 2"
    [ "Paragraph 1"; ""; "Paragraph 2" ]

let headings () =
  case
    ~check:
      "default theme; h1 bold+underlined, h2 bold, h3 \
       bold+italic, h4-h6 italic; blank line between"
    "# Heading 1\n## Heading 2\n### Heading 3\n#### Heading 4\n\
     ##### Heading 5\n###### Heading 6\n"
    [ "# Heading 1"; ""; "## Heading 2"; ""; "### Heading 3";
      ""; "#### Heading 4"; ""; "##### Heading 5"; "";
      "###### Heading 6" ]

let blockquote_single () =
  case ~check:"green line spans [> ; Blockquote]" "> Blockquote"
    [ "> Blockquote" ]

let blockquote_soft_break () =
  case "> This is a blockquote\nwith a soft break\n"
    [ "> This is a blockquote"; "> with a soft break" ]

let blockquote_multiple_with_break () =
  case ~check:"green" "> Blockquote 1\n\n> Blockquote 2\n"
    [ "> Blockquote 1"; ""; "> Blockquote 2" ]

let blockquote_three_paragraphs_short_lines () =
  case ~check:"green, separator lines are > alone"
    "> one\n>\n> two\n>\n> three\n"
    [ "> one"; "> "; "> two"; "> "; "> three" ]

let blockquote_nested_two_levels () =
  case ~check:"green" "> Level 1\n>> Level 2\n"
    [ "> Level 1"; "> "; "> > Level 2" ]

let blockquote_with_list_items () =
  case ~check:"green, bullet •" "> - item 1\n> - item 2\n"
    [ "> • item 1"; "> • item 2" ]

let blockquote_with_ordered_list () =
  case ~check:"green line, light-blue markers"
    "> 1. first\n> 2. second\n" [ "> 1. first"; "> 2. second" ]

let blockquote_list_then_nested_blockquote () =
  case ~check:"green" "> - parent\n>   > child\n"
    [ "> • parent"; ">   > child" ]

let list_item_with_inline_blockquote_on_same_line () =
  case "1. > quoted\n" [ "1. > quoted" ]

let blockquote_surrounded_by_blank_lines () =
  case "foo\n\n> bar\n\nbaz\n" [ "foo"; ""; "> bar"; ""; "baz" ]

let blockquote_in_ordered_list_on_next_line () =
  case "1.\n   > quoted\n" [ "1. > quoted" ]

let blockquote_in_unordered_list_on_next_line () =
  case "-\n  > quoted\n" [ "• > quoted" ]

let blockquote_two_paragraphs_inside_ordered_list_has_blank_line () =
  case "1.\n   > para 1\n   >\n   > para 2\n"
    [ "1. > para 1"; "   > "; "   > para 2" ]

let blockquote_inside_nested_list () =
  case "1. A\n    - B\n      > inner\n"
    [ "1. A"; "    • B"; "      > inner" ]

let list_item_text_then_blockquote () =
  case "1. before\n   > quoted\n" [ "1. before"; "   > quoted" ]

let list_item_blockquote_then_text () =
  case "1.\n   > quoted\n   after\n"
    [ "1. > quoted"; "   > after" ]

let list_item_text_blockquote_text () =
  case "1. before\n   > quoted\n   after\n"
    [ "1. before"; "   > quoted"; "   > after" ]

let blockquote_with_heading_and_paragraph () =
  case "> # Heading\n> paragraph text\n"
    [ "> # Heading"; "> "; "> paragraph text" ]

let blockquote_heading_inherits_heading_style () =
  case
    ~check:"green; # and title bold+underlined"
    "> # test header\n> in blockquote\n"
    [ "> # test header"; "> "; "> in blockquote" ]

let blockquote_with_code_block () =
  case "> ```\n> code\n> ```\n" [ "> code" ]

let blockquote_with_multiline_code_block () =
  case "> ```\n> first\n> second\n> ```\n"
    [ "> first"; "> second" ]

let nested_blockquote_with_inline_and_fenced_code () =
  case
    "> Nested quote with code:\n> > Inner quote and `inline code`\n\
     > >\n> > ```\n> > # fenced code inside a quote\n\
     > > echo \"hello from a quote\"\n> > ```\n"
    [ "> Nested quote with code:"; "> ";
      "> > Inner quote and inline code"; "> > ";
      "> > # fenced code inside a quote";
      "> > echo \"hello from a quote\"" ]

let list_unordered_single () =
  case "- List item 1\n" [ "• List item 1" ]

let list_unordered_multiple () =
  case "- List item 1\n- List item 2\n"
    [ "• List item 1"; "• List item 2" ]

let list_ordered () =
  case ~check:"markers light-blue"
    "1. List item 1\n2. List item 2\n"
    [ "1. List item 1"; "2. List item 2" ]

let empty_list_items_keep_their_markers () =
  case ~check:"debug snapshot empty_list_items over 8. / -\\n  - / > -\\n>   -"
    "8." []

let list_nested () =
  case "- List item 1\n  - Nested list item 1\n"
    [ "• List item 1"; "    • Nested list item 1" ]

let ordered_list_markers_use_terminal_palette_snapshot () =
  case ~check:"debug snapshot"
    "1. plain [plain](https://example.com) `code` \
     [`code`](https://example.com)"
    []

let list_ordered_custom_start () =
  case ~check:"markers light-blue" "3. First\n4. Second\n"
    [ "3. First"; "4. Second" ]

let nested_unordered_in_ordered () =
  case "1. Outer\n    - Inner A\n    - Inner B\n2. Next\n"
    [ "1. Outer"; "    • Inner A"; "    • Inner B"; "";
      "2. Next" ]

let nested_ordered_in_unordered () =
  case "- Outer\n    1. One\n    2. Two\n- Last\n"
    [ "• Outer"; "    1. One"; "    2. Two"; ""; "• Last" ]

let loose_list_item_multiple_paragraphs () =
  case
    "1. First paragraph\n\n   Second paragraph of same item\n\n\
     2. Next item\n"
    [ "1. First paragraph"; "";
      "   Second paragraph of same item"; ""; "2. Next item" ]

let tight_item_with_soft_break () =
  case "- item line1\n  item line2\n"
    [ "• item line1"; "  item line2" ]

let deeply_nested_mixed_three_levels () =
  case "1. A\n    - B\n        1. C\n2. D\n"
    [ "1. A"; "    • B"; "        1. C"; ""; "2. D" ]

let loose_items_due_to_blank_line_between_items () =
  case "1. First\n\n2. Second\n" [ "1. First"; "2. Second" ]

let mixed_tight_then_loose_in_one_list () =
  case "1. Tight\n\n2.\n   Loose\n" [ "1. Tight"; "2. Loose" ]

let ordered_item_with_indented_continuation_is_tight () =
  case "1. Foo\n   Bar\n" [ "1. Foo"; "   Bar" ]

let inline_code () =
  case ~check:"Inline code span in MarkdownStyles code style"
    "Example of `Inline code`" [ "Example of Inline code" ]

(* mod reply_colors *)
let reply_colors = "reply_colors"

(* palette: DefaultColors with bg, fg None. *)
let palette bg = (bg, None)

(* span_style: line style patched with first span containing
   text; panic if missing. *)
let span_style lines text =
  List.find_opt (fun (content, _) -> content = text) lines

(* painted: fg of first buffer cell with the symbol. *)
let painted cells symbol =
  List.find_opt (fun (s, _) -> s = symbol) cells

(* set_reply_theme: theme scopes inline-raw/string/type in
   code color, markup.quote in (95,175,95). *)
let set_reply_theme code =
  ( "markup.inline.raw.string.markdown, string, entity.name.type",
    code, "markup.quote.markdown", (95, 175, 95) )

let markdown_colors_avoid_the_quote_foreground () =
  case ~width:36
    ~check:
      "theme code (48,136,48); palettes black/white quote 71 \
       token 35, gray 119 quote/token 16, none 71/71; Ansi256; \
       painted R=quote, m=token; scrollback row fg None; \
       make span fg = painted m; none: Fruit fg = quote"
    "> Run `make` now.\n>\n> | Field | Fruit | Phase and a long \
     label | Color | Level | Label | Final |\n\
     > |---|---|---|---|---|---|---|\n\
     > | Good | Apple | Done | Blue | High | Value | Done |"
    []

let markdown_colors_distinguish_code_from_default_black_on_gray () =
  case ~width:80
    ~check:"theme (25,0,0), bg/fg gray119/black; make = indexed 16 bold"
    "Run `make` now." []

let markdown_colors_keep_inline_code_readable_on_a_matching_background () =
  case ~width:80
    ~check:
      "theme/bg gray 238, fg black; make = indexed 242, \
       now = default style"
    "Run `make` now." []

let markdown_colors_keep_inline_emphasis_across_wrapping () =
  case
    ~check:
      "theme (24,64,24), no palette Ansi256; display widths \
       12 and 26 (gutter +2); debug snapshot"
    "**Run** `make all`" []

let markdown_colors_in_live_replies_and_history () =
  case ~width:80
    ~check:
      "theme (24,64,24); stream width 78 pushed light \
       (141,186,141), committed dark (58,58,58); expected \
       MANUSCRIPT_DIR styles: dark indexed108 bold, green \
       prose fg (135,175,135) indexed107, light indexed237 \
       bold, none Reset bold, light TrueColor rgb (24,64,24); \
       painted M fg matches; normal default in written/live/\
       transcript lines"
    "Before `MANUSCRIPT_DIR` and normal text after it.\n" []

let markdown_colors_keep_shared_styles_across_stream_ticks () =
  case
    ~check:
      "theme (24,64,24), no palette; stream width 10, two \
       commit ticks max_lines 1 share styles Arc (ptr_eq)"
    "`first` and `second` and `third` and `fourth`\n" []

let markdown_colors_skip_code_blocks_and_keep_inline_cues_after_them () =
  case ~width:80
    ~check:
      "theme (0,96,0); bash hello raw fg Rgb, done/hello same; \
       white palette: Resource header Indexed; no palette: \
       make/build Reset bold, deep Reset underlined, local = \
       deep, id = code underlined; strong = ** x MAX_COPY_DEPTH"
    "```bash\necho 'hello'\n```\n\n| Resource `id` | State |\n\
     | --- | --- |\n| Run `make` | Done |\nUse `build` for \
     HTML:\n\n<strong>Run `deep` and [use `local` here]\
     (./script.sh)<strong>"
    []

let inline_code_and_file_paths_follow_syntax_theme () =
  case ~width:24
    ~check:
      "themes catppuccin-mocha dark/light, catppuccin-latte \
       light, nord dark, ansi dark, no-markup-color dark; \
       light fg30 bg255, dark fg220 bg20; src/main.rs and \
       src/lib.rs spans in code style; no-markup code = \
       accent fg; debug snapshot of themed renders"
    "# Heading\n\n**Bold** *Italic* [Link](https://example.com)\n\n\
     > Quote\n\n1. Ordered\n\n- Unordered\n\nUse `src/main.rs` \
     and [](./src/lib.rs)."
    []

let strong () =
  case ~check:"Strong bold" "**Strong**" [ "Strong" ]

let emphasis () =
  case ~check:"Emphasis italic" "*Emphasis*" [ "Emphasis" ]

let strikethrough () =
  case ~check:"crossed out" "~~Strikethrough~~" [ "Strikethrough" ]

let strong_emphasis () =
  case ~check:"Strong bold, emphasis bold+italic"
    "**Strong *emphasis***" [ "Strong emphasis" ]

let link () =
  case ~check:"Link and URL accent underlined, parens plain"
    "[Link](https://example.com)"
    [ "Link (https://example.com)" ]

let web_link_labels_use_link_style_and_preserve_inline_formatting () =
  case
    ~check:
      "labels plain/code/bold/italic keep accent underlined \
       (+bold/italic), URL shown, trailing code in code style"
    "before [<label>](https://example.com) after `code`" []

let web_link_labels_keep_link_style_in_wrapped_prose_and_tables () =
  case
    ~check:
      "prose and table forms, widths 32/80; plain/code/<b> \
       accent underlined"
    "[plain](https://example.com) [`code`](https://example.com) \
     [<b>](https://example.com)"
    []

let web_link_labels_have_a_visible_underline_snapshot () =
  case ~check:"debug snapshot"
    "plain [plain](https://example.com) `code` \
     [`code`](https://example.com) \
     [thread](codex://threads/019e60fc-0518-7c21-9596-980fe97225ba)"
    []

let file_link_preserves_label_and_decodes_fallback_destination () =
  case
    ~check:
      "cwd /Users/example/code/codex; destination shown \
       codex-rs/tui/src/My File.rs in code style"
    "[/Users/example/code/codex/codex-rs/tui/src/My%20File.rs]\
     (/Users/example/code/codex/codex-rs/tui/src/My%20File.rs)"
    [ "/Users/example/code/codex/codex-rs/tui/src/My%20File.rs \
       (codex-rs/tui/src/My File.rs)" ]

let file_link_keeps_descriptive_label_and_target () =
  case
    ~check:
      "cwd /home/dev-user/code/openai; codex code style, \
       target project/dotslash-gen/bin/codex:1105 code style; \
       snapshot"
    "Your `codex` launcher [automatically adds those \
     overrides](/home/dev-user/code/openai/project/dotslash-gen/\
     bin/codex:1105), even though you did not specify any."
    []

let file_link_preserves_tilde_and_absolute_destinations () =
  case
    ~check:"cwd /home/alice/project; snapshot of plain lines"
    "[~/notes](~/notes)\n\n[/home/alice/notes](/home/alice/notes)\n\n\
     [/home/alice/notes](~/notes)\n\n[~/notes](/home/alice/notes)\n\n\
     [my **notes**](~/notes#L12C3)\n\n\
     [~/project/src/lib.rs](~/project/src/lib.rs)\n\n\
     [/home/alice/project/src/lib.rs](/home/alice/project/src/lib.rs)\n\n\
     [~](/home/alice:12)"
    []

let file_link_preserves_path_labels_and_formats_destinations () =
  case
    ~check:
      "cwd /repo; snapshot, My%20File.rs normalized to \
       My File.rs (UNC display platform-dependent)"
    "[file:///repo/src/lib.rs](file:///repo/src/lib.rs); \
     [SRC\\LIB.RS](/repo/src/lib.rs#L12); \
     [./src/lib.rs](/repo/src/lib.rs); \
     [file:///C:/Repo/Src/Lib.rs](C:/Repo/Src/Lib.rs); \
     [FILE:///C:/Repo/Src/Lib.rs](C:/Repo/Src/Lib.rs); \
     [file://server/share/My%20File.rs](//server/share/My%20File.rs); \
     [//SERVER/SHARE/My File.rs](file://server/share/My%20File.rs); \
     [file:///repo/My%20File.rs](/repo/My%20File.rs); \
     [file:///repo/percent%2520.rs](/repo/percent%2520.rs); \
     [percent%20.rs](/repo/percent%2520.rs); \
     [docs/guide.md](docs/guide.md); [guide.md](guide.md#L12); \
     [first\\ second](guide.md); list Guide/Map/Explicit/\
     Inline/Plain/Source headings with guide.md#L2-L4 and \
     source.rs:2-4; [A](/repo/a)[B](b) note; \
     [open **My File.rs**](/repo/My%20File.rs); \
     [other/src/lib.rs](/repo/src/lib.rs)"
    []

let file_link_decodes_percent_encoded_bare_path_destination () =
  case
    ~check:"cwd /Users/example/code/codex; decoded target code style"
    "[open Example Folder/Résumé/report.md]\
     (/Users/example/code/codex/Example%20Folder/R%C3%A9sum%C3%A9/report.md)"
    [ "open Example Folder/Résumé/report.md \
       (Example Folder/Résumé/report.md)" ]

let file_link_preserves_labels_with_invalid_percent_encoding () =
  case ~check:"cwd /repo; snapshot"
    "[bad%FF label](/tmp/)\n\n[bad%FF label](/)" []

let file_link_preserves_directory_labels_and_destinations () =
  case ~check:"cwd /repo; snapshot"
    "[dir](./dir/)\n\n[dir/](./dir)\n\n[dir](/outside/dir/)\n\n\
     [dir/](/outside/dir)"
    []

let file_link_keeps_unrelated_relative_label_with_matching_suffix () =
  case ~check:"cwd /repo; src/lib.rs code style; snapshot"
    "[other/src/lib.rs](/repo/src/lib.rs)"
    [ "other/src/lib.rs (src/lib.rs)" ]

let file_link_preserves_the_label_and_formats_the_target_location () =
  case
    ~check:
      "cwd /repo; (label,target)->location code style: \
       lib.rs:/repo/src/lib.rs:74->src/lib.rs:74; point \
       file:///repo/src/lib.rs#L74C3->src/lib.rs:74:3 (also \
       label lib.rs#L74C3); range :74:3-76:9 and hash range \
       #L74C3-L76C9 -> src/lib.rs:74:3-76:9"
    "[<label>](<target>)" []

let file_link_keeps_absolute_paths_outside_cwd () =
  case
    ~check:"cwd .../codex-rs/tui; absolute target code style"
    "[README.md:74](/Users/example/code/codex/README.md:74)"
    [ "README.md:74 (/Users/example/code/codex/README.md:74)" ]

let file_links_preserve_foreign_windows_paths_and_anchors_snapshot () =
  case
    ~check:
      "destinations file:///C:/repo/Quarterly%20Report.xlsx \
       (cwd C:/repo) and file://server/share/... (cwd \
       //server/share), anchor #L4C2"
    "[report](<dest>#L4C2) and [Quarterly Report.xlsx:4:2](<dest>#L4C2)"
    [ "report (Quarterly Report.xlsx:4:2) and Quarterly Report.xlsx:4:2";
      "report (Quarterly Report.xlsx:4:2) and Quarterly Report.xlsx:4:2" ]

let multiline_file_link_label_after_styled_prefix_does_not_panic () =
  case
    ~check:
      "bold bold; label foo bar split by space; target \
       codex-rs/tui/src/markdown_render.rs:74:3 code style"
    "**bold** plain [foo\nbar](file:///Users/example/code/codex/\
     codex-rs/tui/src/markdown_render.rs#L74C3)"
    [ "bold plain foo bar \
       (codex-rs/tui/src/markdown_render.rs:74:3)" ]

let url_link_shows_destination () =
  case ~check:"docs and URL accent underlined"
    "[docs](https://example.com/docs)"
    [ "docs (https://example.com/docs)" ]

let markdown_render_file_link_snapshot () =
  case
    ~check:"cwd /tmp/codex-link-repro; snapshot"
    "[analysis.md](/tmp/codex-link-repro/analysis/\
     021_all_experiments_best_per_group/analysis.md)\n\n\
     [**analysis** `.md`](/tmp/codex-link-repro/analysis.md:12)\n\n\
     [](/tmp/codex-link-repro/analysis.md#L12C3)\n\n\
     [   ](../analysis.md)\n\n[](<file://[>)\n\n[broken](<file://[>)\n\n\
     | File |\n| --- |\n| [analysis.md](/tmp/codex-link-repro/analysis.md) |\n\
     | [](./empty.md) |"
    []

let unordered_list_local_file_link_stays_inline_with_following_text () =
  case ~width:72 ~check:"cwd /Users/example/code/codex"
    "- [binary](/Users/example/code/codex/codex-rs/README.md:93): \
     core is the agent/business logic, tui is the terminal UI, \
     exec is the headless automation surface, and cli is the \
     top-level multitool binary."
    [ "• binary (codex-rs/README.md:93): core is the agent/business logic, tui";
      "  is the terminal UI, exec is the headless automation surface, and cli";
      "  is the top-level multitool binary." ]

let unordered_list_local_file_link_soft_break_before_colon_stays_inline () =
  case ~width:72 ~check:"cwd /Users/example/code/codex"
    "- [binary](/Users/example/code/codex/codex-rs/README.md:93)\n  \
     : core is the agent/business logic."
    [ "• binary (codex-rs/README.md:93): core is the agent/business logic." ]

let consecutive_unordered_list_local_file_links_do_not_detach_paths () =
  case ~width:72 ~check:"cwd /Users/example/code/codex"
    "- [binary](/Users/example/code/codex/codex-rs/README.md:93)\n  \
     : cli is the top-level multitool binary.\n\
     - [expectations](/Users/example/code/codex/codex-rs/core/README.md:1)\n  \
     : codex-core owns the real runtime behavior."
    [ "• binary (codex-rs/README.md:93): cli is the top-level multitool binary.";
      "• expectations (codex-rs/core/README.md:1): codex-core owns the real";
      "  runtime behavior." ]

let code_block_known_lang_has_syntax_colors () =
  case ~check:"non-empty content preserved; some span fg set"
    "```rust\nfn main() {}\n```\n" [ "fn main() {}" ]

let code_block_unknown_lang_plain () =
  case ~check:"no span fg set" "```xyzlang\nhello world\n```\n"
    [ "hello world" ]

let code_block_no_lang_plain () =
  case "```\nno lang specified\n```\n" [ "no lang specified" ]

let code_block_multiple_lines_root () =
  case ~check:"spans ['', line]" "```\nfirst\nsecond\n```\n"
    [ "first"; "second" ]

let code_block_indented () =
  case ~check:"four-space span prefix, inner indent kept"
    "    function greet() {\n      console.log(\"Hi\");\n    }\n"
    [ "    function greet() {"; "      console.log(\"Hi\");";
      "    }" ]

let horizontal_rule_renders_em_dashes () =
  case "Before\n\n---\n\nAfter\n"
    [ "Before"; ""; "———"; ""; "After" ]

let code_block_with_inner_triple_backticks_outer_four () =
  case ~check:"trailing blanks trimmed"
    "````text\nHere is a code block that shows another fenced block:\n\n\
     ```md\n# Inside fence\n- bullet\n- `inline code`\n```\n````\n"
    [ "Here is a code block that shows another fenced block:";
      ""; "```md"; "# Inside fence"; "- bullet";
      "- `inline code`"; "```" ]

let code_block_inside_unordered_list_item_is_indented () =
  case "- Item\n\n  ```\n  code line\n  ```\n"
    [ "• Item"; ""; "  code line" ]

let code_block_multiple_lines_inside_unordered_list () =
  case "- Item\n\n  ```\n  first\n  second\n  ```\n"
    [ "• Item"; ""; "  first"; "  second" ]

let list_item_after_code_block_keeps_blank_separator () =
  case
    ~check:"snapshot list_item_after_code_block_keeps_blank_separator"
    "1. First:\n\n   ```rust\n   fn first() {}\n   ```\n\n2. Second:\n"
    [ "1. First:"; ""; "   fn first() {}"; ""; "2. Second:" ]

let outer_list_item_after_nested_code_block_keeps_blank_separator () =
  case
    "1. First:\n   - Nested:\n\n     ```rust\n     fn first() {}\n     ```\n\n2. Second:\n"
    [ "1. First:"; "    • Nested:"; ""; "      fn first() {}";
      ""; "2. Second:" ]

let list_item_after_simple_item_stays_compact () =
  case "1. First\n\n2. Second\n" [ "1. First"; "2. Second" ]

let multiline_finding_items_are_separated_snapshot () =
  case ~check:"snapshot"
    "**Findings**\n\n1. **Correctness issue: server tool-search \
     completions are always rejected.**\n\n   In \
     `next_prompt_suggestion.rs`, the output is ignored, \
     suppressing suggestions after completed searches.\n\n   \
     Minimal correction: count matching outputs and suppress \
     only missing ones.\n\n2. **High-confidence simplification: \
     remove the unused error channel.**\n\n   The implementation \
     resolves failures to `None`, so its contract can be \
     narrower.\n\n3. **High-confidence churn reduction: \
     consolidate table-driven filter tests.**\n"
    []

let wrapped_list_item_is_separated_from_next_sibling () =
  case ~width:24
    "1. This item wraps onto another visible rendered line\n2. Next item\n"
    [ "1. This item wraps onto"; "   another visible";
      "   rendered line"; ""; "2. Next item" ]

let mixed_url_markdown_wraps_prose_without_splitting_words_snapshot () =
  case ~width:48 ~check:"snapshot"
    "This paragraph keeps **strikethrough** intact near a \
     [link](https://example.com/path) while enough surrounding \
     prose forces wrapping."
    []

let markdown_render_complex_snapshot () =
  case
    ~check:
      "snapshot; H1, bold/italic/code, bold-italic, escaped \
       asterisks, autolink, reference link, titled link, \
       mailto, image, nested blockquote, nested bullets, \
       strikethrough, ordered + alt-numbered sublist, tasks, \
       rule, aligned table, inline/block HTML, escapes, emoji \
       shortcodes, hard break, footnotes, asterisk rule, JSON \
       fence, tilde fence, indented code, definition list, \
       entities, escaped pipes, paren URL, reference def"
    "# H1: Markdown Streaming Test\nIntro paragraph with bold \
     **text**, italic *text*, and inline code `x=1`.\n... \
     (full complex fixture)\n[r1]: https://example.com/ref \
     \"Reference link title\"\n"
    []

let ordered_item_with_code_block_and_nested_bullet () =
  case
    "1. **item 1**\n\n2. **item 2**\n   ```\n   code\n   ```\n   \
     - `PROCESS_START` (a `OnceLock<Instant>`) keeps the start \
     time for the entire process.\n"
    [ "1. item 1"; "2. item 2"; ""; "   code";
      "    • PROCESS_START (a OnceLock<Instant>) keeps the start \
       time for the entire process." ]

let nested_five_levels_mixed_lists () =
  case ~check:"ordered markers light-blue"
    "1. First\n   - Second level\n     1. Third level (ordered)\n\
     \        - Fourth level (bullet)\n          - Fifth level \
     to test indent consistency\n"
    [ "1. First"; "    • Second level";
      "        1. Third level (ordered)";
      "            • Fourth level (bullet)";
      "                • Fifth level to test indent consistency" ]

let html_inline_is_verbatim () =
  case ~check:"spans Hello / <span> / world / </span> / !"
    "Hello <span>world</span>!" [ "Hello <span>world</span>!" ]

let html_block_is_verbatim_multiline () =
  case "<div>\n  <span>hi</span>\n</div>\n"
    [ "<div>"; "  <span>hi</span>"; "</div>" ]

let html_in_tight_ordered_item_soft_breaks_with_space () =
  case "1. Foo\n   <i>Bar</i>\n" [ "1. Foo"; "   <i>Bar</i>" ]

let html_continuation_paragraph_in_unordered_item_indented () =
  case "- Item\n\n  <em>continued</em>\n"
    [ "• Item"; ""; "  <em>continued</em>" ]

let unordered_item_continuation_paragraph_is_indented () =
  case
    "- Intro\n\n  Continuation paragraph line 1\n  Continuation \
     paragraph line 2\n"
    [ "• Intro"; ""; "  Continuation paragraph line 1";
      "  Continuation paragraph line 2" ]

let ordered_item_continuation_paragraph_is_indented () =
  case "1. Intro\n\n   More details about intro\n"
    [ "1. Intro"; ""; "   More details about intro" ]

let nested_item_continuation_paragraph_is_indented () =
  case "1. A\n    - B\n\n      Continuation for B\n2. C\n"
    [ "1. A"; "    • B"; ""; "      Continuation for B"; "";
      "2. C" ]

let code_block_preserves_trailing_blank_lines () =
  case ~check:"line after fn main() {} is blank"
    "```rust\nfn main() {}\n\n```\n" [ "fn main() {}"; "" ]

let table_renders_app_style_rows_with_themed_bold_header () =
  case
    ~check:
      "header bold with theme fg; separator DIM; body not bold"
    "| A | B |\n|---|---|\n| 1 | 2 |\n"
    [ " A      B"; "━━━━━  ━━━━━"; " 1      2" ]

let table_alignment_respects_markers () =
  case
    "| Left | Center | Right |\n|:-----|:------:|------:|\n| a | b | c |\n"
    [ " Left    Center    Right"; " a         b           c" ]

let table_separates_logical_rows_after_wrapped_content () =
  case ~width:30
    ~check:
      "wrapped Enable very verbose / logging output; exactly 2 \
       separator rows, second after wrapped row; last line not \
       separator"
    "| Key | Description |\n| --- | --- |\n| -v | Enable very \
     verbose logging output for debugging |\n| -q | Quiet output |\n"
    []

let table_wraps_file_paths_before_collapsing_narrative_columns_snapshot () =
  case ~width:120
    ~check:"cwd /Users/example/code/codex; snapshot"
    "| Unit | Files | Adds | Removes | What It Adds | rows: \
     Suggestion engine (next_prompt_suggestion.rs + tests, 704, \
     0, sampling workflow...); Model instruction fragment \
     (context/next_prompt_suggestion.rs + \
     contextual_user_message_tests.rs, 54, 0, synthetic prompt...)"
    []

let table_renders_stacked_key_value_records_when_path_column_becomes_too_narrow_snapshot () =
  case ~width:42 ~check:"snapshot"
    "| Session | Why useful | Detected table blocks | rows: \
     2026-05-25 current gallery (7); 2026-05-14 renderer \
     testing (16); 2026-05-14 five-table test (10), session \
     jsonl links under /Users/felipe.coury/.codex/sessions"
    []

let table_renders_records_when_multiple_prose_columns_are_starved_snapshot () =
  case ~width:76 ~check:"snapshot"
    "| Issue | Activity | Complexity | Why start | rows \
     #24485 PyCharm newline Low; #23926 Vim e Low; #23651 \
     Zellij SSH Medium; #23740 raw ANSI Medium; #24527 typing \
     lag Medium"
    []

let table_keeps_grid_when_only_one_compact_record_fragments_snapshot () =
  case ~width:40 ~check:"snapshot"
    "| Key | Date | State |\n| --- | --- | --- |\n| short | \
     2025-01-01 | Ready |\n| verylongidentifier | 2025-02-02 | \
     Ready |\n| final | 2025-03-03 | Done |\n"
    []

let table_renders_key_value_records_when_compact_fragmentation_is_systemic_snapshot () =
  case ~width:17 ~check:"snapshot"
    "| Key | Notes |\n| --- | --- |\n| firstlongid | A readable \
     explanatory sentence for this row. |\n| secondlongid | \
     Another readable explanatory sentence for this row. |\n\
     | short | A final readable explanatory sentence for this row. |\n"
    []

let table_renders_halfwidth_sound_marks_at_constrained_width_snapshot () =
  case
    ~check:"grid width 23, records width 17; snapshot both"
    "| Key | Notes |\n| --- | --- |\n| ｶﾞﾊﾟtail | First ｶﾞ row \
     with an escaped \\| pipe. |\n| ﾊﾟｶﾞtail | Second ﾊﾟ row \
     with an escaped \\| pipe. |\n| short | Final ｶﾞﾊﾟ row. |\n"
    []

let table_inside_blockquote_has_quote_prefix () =
  case
    ~check:"every line starts > ; some line contains ━━━━━  ━━━━━"
    "> | A | B |\n> |---|---|\n> | 1 | 2 |\n" []

let escaped_pipes_render_in_table_cells () =
  case ~check:"some line contains a | b"
    "| Col |\n| --- |\n| a \\| b |\n" []

let table_falls_back_to_key_value_records_if_grid_cannot_fit () =
  case ~width:20
    ~check:
      "first line contains c1; some line c10 with 10; no line \
       starts | or contains ━/─"
    "| c1 | c2 | c3 | c4 | c5 | c6 | c7 | c8 | c9 | c10 |\n\
     |---|---|---|---|---|---|---|---|---|---|\n\
     | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |\n"
    []

let table_key_value_fallback_preserves_rich_values_and_themed_labels () =
  case ~width:16
    ~check:
      "lines contain Key/item/link/bold/code; Key span bold \
       with fg; some span underlined"
    "| Key | Content | Extra | More |\n|---|---|---|---|\n\
     | item | [link](https://example.com) | **bold** | `code` |\n"
    []

let narrow_header_only_table_retains_local_file_target () =
  case ~width:32
    ~check:
      "first line starts | 👩‍💻; links = [(col..col+10, \
       ./guide.md, terminal None)] at display width of prefix"
    "| 👩‍💻 [Guide](./guide.md) | A | B | C | D | E |\n\
     | --- | --- | --- | --- | --- | --- |"
    []

let narrow_header_only_table_preserves_link_columns_and_escaped_pipes () =
  case ~width:32
    ~check:
      "hidden destinations; first line contains x\\|y with \
       combining acute; links = [(5..9, https://example.com)]"
    "| 👩**‍💻** [Docs](https://example.com) | x\\|y | B | C | D | E |\n\
     | --- | --- | --- | --- | --- | --- |"
    []

let narrow_table_record_labels_keep_local_file_targets () =
  case
    ~check:
      "labels Guide -> ' Guide', ./**guide**.md -> \
       ' ./guide.md'; widths 20/50; link columns at \
       ./guide.md display offset, destination ./guide.md"
    "| [<label>](./guide.md) | A | B | C | D | E | F | G |\n\
     | --- | --- | --- | --- | --- | --- | --- | --- |\n\
     | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |"
    []

let posix_file_uri_keeps_literal_backslash_in_preview_target () =
  case
    ~check:
      "line contains /tmp/Guide/notes.md; hyperlink \
       destination /tmp/Guide\\notes.md"
    "[Guide](file:///tmp/Guide%5Cnotes.md)" []

let all_cases =
  [ bare_url_with_tilde_keeps_complete_hyperlink ();
    table_url_with_tilde_keeps_complete_hyperlink ();
    links_keep_their_columns_after_styled_fragments ();
    merged_text_events_preserve_entity_decoding ();
    empty ();
    paragraph_single ();
    paragraph_soft_break ();
    paragraph_multiple ();
    headings ();
    blockquote_single ();
    blockquote_soft_break ();
    blockquote_multiple_with_break ();
    blockquote_three_paragraphs_short_lines ();
    blockquote_nested_two_levels ();
    blockquote_with_list_items ();
    blockquote_with_ordered_list ();
    blockquote_list_then_nested_blockquote ();
    list_item_with_inline_blockquote_on_same_line ();
    blockquote_surrounded_by_blank_lines ();
    blockquote_in_ordered_list_on_next_line ();
    blockquote_in_unordered_list_on_next_line ();
    blockquote_two_paragraphs_inside_ordered_list_has_blank_line ();
    blockquote_inside_nested_list ();
    list_item_text_then_blockquote ();
    list_item_blockquote_then_text ();
    list_item_text_blockquote_text ();
    blockquote_with_heading_and_paragraph ();
    blockquote_heading_inherits_heading_style ();
    blockquote_with_code_block ();
    blockquote_with_multiline_code_block ();
    nested_blockquote_with_inline_and_fenced_code ();
    list_unordered_single ();
    list_unordered_multiple ();
    list_ordered ();
    empty_list_items_keep_their_markers ();
    list_nested ();
    ordered_list_markers_use_terminal_palette_snapshot ();
    list_ordered_custom_start ();
    nested_unordered_in_ordered ();
    nested_ordered_in_unordered ();
    loose_list_item_multiple_paragraphs ();
    tight_item_with_soft_break ();
    deeply_nested_mixed_three_levels ();
    loose_items_due_to_blank_line_between_items ();
    mixed_tight_then_loose_in_one_list ();
    ordered_item_with_indented_continuation_is_tight ();
    inline_code ();
    markdown_colors_avoid_the_quote_foreground ();
    markdown_colors_distinguish_code_from_default_black_on_gray ();
    markdown_colors_keep_inline_code_readable_on_a_matching_background ();
    markdown_colors_keep_inline_emphasis_across_wrapping ();
    markdown_colors_in_live_replies_and_history ();
    markdown_colors_keep_shared_styles_across_stream_ticks ();
    markdown_colors_skip_code_blocks_and_keep_inline_cues_after_them ();
    inline_code_and_file_paths_follow_syntax_theme ();
    strong ();
    emphasis ();
    strikethrough ();
    strong_emphasis ();
    link ();
    web_link_labels_use_link_style_and_preserve_inline_formatting ();
    web_link_labels_keep_link_style_in_wrapped_prose_and_tables ();
    web_link_labels_have_a_visible_underline_snapshot ();
    file_link_preserves_label_and_decodes_fallback_destination ();
    file_link_keeps_descriptive_label_and_target ();
    file_link_preserves_tilde_and_absolute_destinations ();
    file_link_preserves_path_labels_and_formats_destinations ();
    file_link_decodes_percent_encoded_bare_path_destination ();
    file_link_preserves_labels_with_invalid_percent_encoding ();
    file_link_preserves_directory_labels_and_destinations ();
    file_link_keeps_unrelated_relative_label_with_matching_suffix ();
    file_link_preserves_the_label_and_formats_the_target_location ();
    file_link_keeps_absolute_paths_outside_cwd ();
    file_links_preserve_foreign_windows_paths_and_anchors_snapshot ();
    multiline_file_link_label_after_styled_prefix_does_not_panic ();
    url_link_shows_destination ();
    markdown_render_file_link_snapshot ();
    unordered_list_local_file_link_stays_inline_with_following_text ();
    unordered_list_local_file_link_soft_break_before_colon_stays_inline ();
    consecutive_unordered_list_local_file_links_do_not_detach_paths ();
    code_block_known_lang_has_syntax_colors ();
    code_block_unknown_lang_plain ();
    code_block_no_lang_plain ();
    code_block_multiple_lines_root ();
    code_block_indented ();
    horizontal_rule_renders_em_dashes ();
    code_block_with_inner_triple_backticks_outer_four ();
    code_block_inside_unordered_list_item_is_indented ();
    code_block_multiple_lines_inside_unordered_list ();
    list_item_after_code_block_keeps_blank_separator ();
    outer_list_item_after_nested_code_block_keeps_blank_separator ();
    list_item_after_simple_item_stays_compact ();
    multiline_finding_items_are_separated_snapshot ();
    wrapped_list_item_is_separated_from_next_sibling ();
    mixed_url_markdown_wraps_prose_without_splitting_words_snapshot ();
    markdown_render_complex_snapshot ();
    ordered_item_with_code_block_and_nested_bullet ();
    nested_five_levels_mixed_lists ();
    html_inline_is_verbatim ();
    html_block_is_verbatim_multiline ();
    html_in_tight_ordered_item_soft_breaks_with_space ();
    html_continuation_paragraph_in_unordered_item_indented ();
    unordered_item_continuation_paragraph_is_indented ();
    ordered_item_continuation_paragraph_is_indented ();
    nested_item_continuation_paragraph_is_indented ();
    code_block_preserves_trailing_blank_lines ();
    table_renders_app_style_rows_with_themed_bold_header ();
    table_alignment_respects_markers ();
    table_separates_logical_rows_after_wrapped_content ();
    table_wraps_file_paths_before_collapsing_narrative_columns_snapshot ();
    table_renders_stacked_key_value_records_when_path_column_becomes_too_narrow_snapshot ();
    table_renders_records_when_multiple_prose_columns_are_starved_snapshot ();
    table_keeps_grid_when_only_one_compact_record_fragments_snapshot ();
    table_renders_key_value_records_when_compact_fragmentation_is_systemic_snapshot ();
    table_renders_halfwidth_sound_marks_at_constrained_width_snapshot ();
    table_inside_blockquote_has_quote_prefix ();
    escaped_pipes_render_in_table_cells ();
    table_falls_back_to_key_value_records_if_grid_cannot_fit ();
    table_key_value_fallback_preserves_rich_values_and_themed_labels ();
    narrow_header_only_table_retains_local_file_target ();
    narrow_header_only_table_preserves_link_columns_and_escaped_pipes ();
    narrow_table_record_labels_keep_local_file_targets ();
    posix_file_uri_keeps_literal_backslash_in_preview_target () ]
