(* Unit-test surface, tui support round 7 line E pins
   (2026-12-27).  Semantic 1:1 pins for the
   markdown_render core / render highlight / live_wrap
   cluster; assertions not weakened.  Dual caliber:
   A+B semantic pins 83 (A 66 + B 17) and D snapshot
   entries 2 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen, never auto-accepted.
   Fail-open first: code and URL-like tokens never
   split, code/non-web links never annotated,
   oversized/unknown highlight falls back plain,
   invalid custom themes excluded with a warning. *)

module S = Codex_markdown_highlight_live_wrap_state

let rep n s = String.concat "" (List.init n (fun _ -> s))
let count_occurrences lines needle =
  List.fold_left
    (fun a l -> if S.contains l needle then a + 1 else a)
    0 lines

let metrics ~max_width ~header ~body ~kind =
  {
    S.max_width;
    header_token_width = header;
    body_token_width = body;
    kind;
  }

let all_pins =
  [
    (* markdown_render wrap *)
    ( "wraps plain text when width provided",
      S.render_markdown_lines ~width:16
        "This is a simple sentence that should wrap."
      = [ "This is a simple"; "sentence that"; "should wrap." ] );
    ( "wraps list items preserving indent",
      S.render_markdown_lines ~width:14 "- first second third fourth"
      = [ "• first second"; "  third fourth" ] );
    ( "wraps nested lists",
      S.render_markdown_lines ~width:20
        "- outer item with several words to wrap\n\
        \  - inner item that also needs wrapping"
      = [
          "• outer item with";
          "  several words to";
          "  wrap";
          "    • inner item";
          "      that also";
          "      needs wrapping";
        ] );
    ( "wraps ordered lists",
      S.render_markdown_lines ~width:18
        "1. ordered item contains many words for wrapping"
      = [
          "1. ordered item";
          "   contains many";
          "   words for";
          "   wrapping";
        ] );
    ( "wraps blockquotes",
      S.blockquote_spans "block quote with **content** that should wrap nicely"
      = [
          ("block quote with ", false);
          ("content", true);
          (" that should wrap nicely", false);
        ]
      && S.render_markdown_lines ~width:22
           "> block quote with **content** that should wrap nicely"
         = [
             "> block quote with";
             "> content that should";
             "> wrap nicely";
           ] );
    ( "wraps blockquotes inside lists",
      S.render_markdown_lines ~width:24
        "- list item\n  > block quote inside list that wraps"
      = [
          "• list item";
          "  > block quote inside";
          "  > list that wraps";
        ] );
    ( "wraps list items containing blockquotes",
      S.render_markdown_lines ~width:24
        "1. item with quote\n   > quoted text that should wrap"
      = [
          "1. item with quote";
          "   > quoted text that";
          "   > should wrap";
        ] );
    ( "does not wrap code blocks",
      S.render_markdown_lines ~width:10
        "````\nfn main() { println!(\"hi from a long line\"); }\n````"
      = [ "fn main() { println!(\"hi from a long line\"); }" ] );
    ( "does not split long url like token without scheme",
      let url =
        "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890"
      in
      count_occurrences
        (S.render_markdown_lines ~width:24 url)
        url
      = 1 );
    ( "fenced code info string with metadata highlights",
      List.for_all
        (fun info ->
          S.fence_language ("```" ^ info) = "rust"
          && S.find_syntax (S.fence_language ("```" ^ info))
             = Some "rust"
          && S.highlight_spans "fn main() {}" "rust" <> None)
        [ "rust,no_run"; "rust no_run"; "rust title=\"demo\"" ] );
    ( "crlf code block no extra blank lines",
      S.render_markdown_lines ~width:80
        "```rust\r\nfn main() {}\r\n    line2\r\n```\r\n"
      = [ "fn main() {}"; "    line2" ] );
    ( "wrap cell preserves hard break lines",
      S.wrap_cell_segments ~width:40 [ "first line"; "second line" ]
      = [ "first line"; "second line" ] );
    ( "blank table continuations do not repeat the first cell",
      (* D snapshot: state pinned, golden frozen *)
      let lines =
        S.render_table_row_text ~widths:[ 5; 5 ]
          [ [ "short" ]; [ "first"; ""; "last"; "" ] ]
      in
      count_occurrences lines "short" = 1
      && count_occurrences lines "first" = 1
      && count_occurrences lines "last" = 1
      && List.length lines = 4 );
    (* column metrics *)
    ( "column classification narrative by word count",
      let m =
        S.collect_column_metrics ~header:[ "ID"; "Description" ]
          ~rows:
            [
              [ "1"; "a long description of the item" ];
              [ "2"; "another verbose body cell here" ];
            ]
      in
      (List.nth m 0).S.kind = S.Compact
      && (List.nth m 1).S.kind = S.Narrative );
    ( "column classification token heavy by url like tokens",
      let m =
        S.collect_column_metrics ~header:[ "URL" ]
          ~rows:
            [
              [ "https://example.com/very/long/path" ];
              [ "https://another.example.org/deep" ];
            ]
      in
      (List.nth m 0).S.kind = S.Token_heavy );
    ( "column classification token heavy for local path lists",
      let m =
        S.collect_column_metrics ~header:[ "Files" ]
          ~rows:
            [
              [
                "codex-rs/core/src/next_prompt_suggestion.rs:1, \
                 codex-rs/core/src/next_prompt_suggestion_tests.rs:1";
              ];
              [
                "codex-rs/core/src/context/next_prompt_suggestion.rs:1, \
                 codex-rs/core/src/context/contextual_user_message_tests.rs:1";
              ];
            ]
      in
      (List.nth m 0).S.kind = S.Token_heavy );
    ( "column classification compact all short",
      let m =
        S.collect_column_metrics ~header:[ "Status"; "Count" ]
          ~rows:[ [ "ok"; "42" ]; [ "err"; "7" ] ]
      in
      (List.nth m 0).S.kind = S.Compact
      && (List.nth m 1).S.kind = S.Compact );
    ( "preferred floor narrative retains readable width",
      S.preferred_column_floor
        (metrics ~max_width:40 ~header:15 ~body:8 ~kind:S.Narrative)
        ~min_column_width:3
      = 16
      && S.preferred_column_floor
           (metrics ~max_width:12 ~header:6 ~body:8
              ~kind:S.Narrative)
           ~min_column_width:3
         = 12 );
    ( "preferred floor token heavy retains readable width",
      S.preferred_column_floor
        (metrics ~max_width:80 ~header:5 ~body:60
           ~kind:S.Token_heavy)
        ~min_column_width:3
      = 16 );
    ( "preferred floor compact uses body token",
      S.preferred_column_floor
        (metrics ~max_width:30 ~header:5 ~body:12 ~kind:S.Compact)
        ~min_column_width:3
      = 12
      && S.preferred_column_floor
           (metrics ~max_width:30 ~header:5 ~body:20
              ~kind:S.Compact)
           ~min_column_width:3
         = 16 );
    ( "bulk column shrink matches one cell at a time",
      (* exhaustive upstream sweep: 64 cases x every
         amount, bulk result equals the one-at-a-time
         priority/slack reference *)
      let priority = function
        | S.Token_heavy -> 0
        | S.Narrative -> 1
        | S.Compact -> 2
      in
      let shrink_one widths floors kinds amount =
        let widths = Array.of_list widths in
        let floors = Array.of_list floors in
        let kinds = Array.of_list kinds in
        let amount = ref amount in
        while !amount > 0 do
          let best = ref None in
          Array.iteri
            (fun i w ->
              if w > floors.(i) then
                let key =
                  (priority kinds.(i), -(w - floors.(i)))
                in
                match !best with
                | None -> best := Some (i, key)
                | Some (_, k) when key < k -> best := Some (i, key)
                | _ -> ())
            widths;
          match !best with
          | None -> amount := 0
          | Some (i, _) ->
              widths.(i) <- widths.(i) - 1;
              decr amount
        done;
        (* remaining is amount minus what was removed;
           recompute from slack *)
        (Array.to_list widths, !amount)
      in
      let ok = ref true in
      for case = 0 to 63 do
        let kinds =
          List.init 5 (fun idx ->
              match (case + idx) mod 3 with
              | 0 -> S.Token_heavy
              | 1 -> S.Narrative
              | _ -> S.Compact)
        in
        let floors =
          List.init 5 (fun idx ->
              3 + ((case * (idx + 1) + idx) mod 14))
        in
        let initial =
          List.mapi
            (fun idx floor ->
              floor + ((case * (idx + 3) + (idx * 7)) mod 41))
            floors
        in
        let slack =
          List.fold_left2 (fun a w f -> a + (w - f)) 0 initial floors
        in
        for amount = 0 to slack + 1 do
          let expected, _ = shrink_one initial floors kinds amount in
          let expected_remaining = max 0 (amount - slack) in
          let actual, actual_remaining =
            S.shrink_columns ~widths:initial ~floors ~kinds ~amount
          in
          if actual <> expected
             || actual_remaining <> expected_remaining
          then ok := false
        done
      done;
      !ok );
    ( "column widths bulk shrink large token heavy column",
      S.compute_column_widths
        ~metrics:
          [
            metrics ~max_width:1_000_000 ~header:4
              ~body:1_000_000 ~kind:S.Token_heavy;
            metrics ~max_width:8 ~header:5 ~body:8 ~kind:S.Compact;
          ]
        ~available_width:(Some 24)
      = Some [ 16; 8 ] );
    (* spillover *)
    ( "spillover detects single cell row",
      S.is_spillover_row ~cells:[ "some trailing text" ]
        ~has_table_pipe_syntax:false ~next_cells:None );
    ( "spillover keeps single cell row with table pipe syntax",
      not
        (S.is_spillover_row ~cells:[ "some sparse value" ]
           ~has_table_pipe_syntax:true ~next_cells:None) );
    ( "spillover detects html content",
      S.is_spillover_row
        ~cells:[ "<div>content</div>"; ""; "" ]
        ~has_table_pipe_syntax:false ~next_cells:None );
    ( "spillover detects label followed by html",
      S.is_spillover_row ~cells:[ "HTML block:"; ""; "" ]
        ~has_table_pipe_syntax:false
        ~next_cells:(Some [ "<div>x</div>"; ""; "" ]) );
    ( "spillover detects trailing html label",
      S.is_spillover_row ~cells:[ "HTML block:"; ""; "" ]
        ~has_table_pipe_syntax:false ~next_cells:None );
    ( "spillover keeps normal multi cell row",
      not
        (S.is_spillover_row ~cells:[ "one"; "two"; "three" ]
           ~has_table_pipe_syntax:true ~next_cells:None) );
    ( "spillover keeps label when next is not html",
      not
        (S.is_spillover_row ~cells:[ "Status:"; ""; "" ]
           ~has_table_pipe_syntax:true
           ~next_cells:(Some [ "ok"; ""; "" ])) );
    (* link annotation *)
    ( "annotates explicit web link label and visible destination",
      let links =
        S.web_annotations
          "See [docs](https://example.com/reference)."
      in
      List.length links = 2
      && List.for_all
           (fun d -> d = "https://example.com/reference")
           links );
    ( "wrapped table url fragments keep complete web destination",
      let destination =
        "https://example.com/a/very/long/path/to/a/table/artifact"
      in
      let rows =
        S.wrapped_destination_rows ~destination ~width:32
      in
      List.length rows > 1
      && List.for_all (fun d -> d = destination) rows
      && S.web_annotations
           ("| Item | URL |\n| --- | --- |\n| report | "
           ^ destination ^ " |\n")
         = [ destination ] );
    ( "table widths count halfwidth sound marks",
      S.cell_display_width [ "ｶﾞﾊﾟ" ] = 4
      && S.longest_token_width "ｶﾞﾊﾟtail" = 8 );
    ( "key value table keeps web annotations",
      let destination = "https://example.com/a/very/long/path" in
      let destinations =
        S.web_annotations
          ("| c1 | c2 | c3 | c4 | c5 | c6 |\n\
            | --- | --- | --- | --- | --- | --- |\n| "
          ^ destination ^ " | 2 | 3 | 4 | 5 | 6 |\n")
      in
      destinations <> []
      && List.for_all (fun d -> d = destination) destinations );
    ( "does not annotate code or non web markdown links",
      S.web_annotations
        "`https://example.com/inline`\n\n\
         ```text\nhttps://example.com/block\n```\n\n\
         [mail](mailto:test@example.com)\n\n\
         [https://example.com/label](mailto:test@example.com)\n\n\
         | Target |\n| --- |\n\
         | [https://example.com/table-label](mailto:test@example.com) |"
      = [] );
    ( "pipe table fallback keeps web annotations",
      let destination = "https://example.com/a/long/path" in
      let target = "https://target.example/path" in
      let destinations =
        S.web_annotations
          ("| URL | Code | Label |\n| --- | --- | --- |\n| "
          ^ destination
          ^ " | `https://code.example/not-a-link` | \
             [https://shown.example]("
          ^ target ^ ") |")
      in
      List.mem destination destinations
      && List.mem target destinations
      && not (List.mem "https://code.example/not-a-link" destinations)
      && not (List.mem "https://shown.example" destinations) );
    (* highlight *)
    ( "active theme and revision are isolated between test threads",
      let cells =
        [ (1, { S.theme = "dracula"; revision = 3 }) ]
      in
      let cells' =
        S.set_theme_for_thread cells ~thread:2 ~theme:"default"
      in
      List.assoc_opt 1 cells' = List.assoc_opt 1 cells );
    ( "highlight rust has keyword style",
      let code = "fn main() {}" in
      let lines = S.highlight_lines code "rust" in
      S.reconstructed lines = code
      && List.exists
           (fun spans ->
             List.exists
               (fun s -> (s : S.span).text = "fn" && (s : S.span).styled)
               spans)
           lines );
    ( "highlight unknown lang falls back",
      let code = "some random text" in
      let lines = S.highlight_lines code "xyzlang" in
      S.reconstructed lines = code
      && List.for_all
           (List.for_all (fun s -> not (s : S.span).styled))
           lines );
    ( "fallback trailing newline no phantom line",
      let lines = S.highlight_lines "hello world\n" "xyzlang" in
      List.length lines = 1 && S.reconstructed lines = "hello world" );
    ( "highlight empty string",
      let lines = S.highlight_lines "" "rust" in
      List.length lines = 1 && S.reconstructed lines = "" );
    ( "highlight bash preserves content",
      let script =
        "echo \"" ^ rep 24 "hello world "
        ^ "\" && ls -la | grep foo"
      in
      let lines = S.highlight_lines script "bash" in
      S.reconstructed lines = script
      && List.exists
           (List.exists (fun s -> (s : S.span).styled))
           lines );
    ( "highlight bash preserves plain lines for long tokens",
      let token = rep 128 "eHh4" in
      let command =
        "printf '%s' '" ^ token
        ^ "' | base64 -d | git apply --whitespace=nowarn"
      in
      let script = command ^ "\n\necho done\n" in
      S.highlight_lines script "bash"
      = [
          [ { S.text = command; styled = false } ];
          [ { S.text = ""; styled = false } ];
          [ { S.text = "echo done"; styled = false } ];
        ] );
    ( "highlight crlf strips carriage return",
      let code = "fn main() {\r\n    println!(\"hi\");\r\n}\r\n" in
      List.for_all
        (List.for_all (fun s -> not (S.contains (s : S.span).text "\r")))
        (S.highlight_lines code "rust") );
    ( "style conversion correctness",
      let rt =
        S.convert_style ~r:255 ~g:128 ~b:0 ~a:255 ~bold:true
          ~italic:true ~underline:false
      in
      rt.S.fg = Some (S.Rgb (255, 128, 0))
      && rt.S.bg = None && rt.S.bold && not rt.S.italic
      && not rt.S.underlined );
    ( "convert style suppresses underline",
      let rt =
        S.convert_style ~r:100 ~g:200 ~b:150 ~a:255 ~bold:false
          ~italic:false ~underline:true
      in
      not rt.S.underlined );
    ( "style conversion uses ansi named color when alpha is zero low index",
      (S.convert_style ~r:0x02 ~g:0 ~b:0 ~a:0 ~bold:false
         ~italic:false ~underline:false)
        .S.fg
      = Some (S.Named "Green") );
    ( "style conversion uses indexed color when alpha is zero high index",
      (S.convert_style ~r:0x9a ~g:0 ~b:0 ~a:0 ~bold:false
         ~italic:false ~underline:false)
        .S.fg
      = Some (S.Indexed 0x9a) );
    ( "style conversion uses terminal default when alpha is one",
      (S.convert_style ~r:0 ~g:0 ~b:0 ~a:1 ~bold:false
         ~italic:false ~underline:false)
        .S.fg
      = None );
    ( "style conversion unexpected alpha falls back to rgb",
      (S.convert_style ~r:10 ~g:20 ~b:30 ~a:0x80 ~bold:false
         ~italic:false ~underline:false)
        .S.fg
      = Some (S.Rgb (10, 20, 30)) );
    ( "ansi palette color maps ansi white to gray",
      S.ansi_palette_color 0x07 = S.Named "Gray" );
    ( "ansi family themes use terminal palette colors not rgb",
      List.for_all
        (fun theme ->
          let fgs = S.ansi_family_foregrounds theme in
          List.exists (fun c -> c <> S.Rgb (0, 0, 0)) fgs
          && List.for_all
               (function S.Rgb _ -> false | _ -> true)
               fgs)
        [ "ansi"; "base16"; "base16-256" ] );
    ( "ansi family foreground palette snapshot",
      (* D snapshot: palette state pinned, golden frozen *)
      List.for_all
        (fun theme ->
          S.ansi_family_foregrounds theme
          = [ S.Named "Green"; S.Named "Yellow"; S.Indexed 0x9a ])
        [ "ansi"; "base16"; "base16-256" ] );
    ( "highlight multiline python",
      let code = "def hello():\n    print(\"hi\")\n    return 42" in
      let lines = S.highlight_lines code "python" in
      S.reconstructed lines = code && List.length lines = 3 );
    ( "highlight code to styled spans returns none for unknown",
      S.highlight_spans "x" "xyzlang" = None );
    ( "highlight code prefix preserves multiline styles",
      let code = "/* comment\r\nstill a comment */\r\nlet x = 1;" in
      match
        (S.highlight_spans code "rust", S.highlight_prefix code "rust" ~max_lines:2)
      with
      | Some full, Some preview ->
          preview = List.filteri (fun i _ -> i < 2) full
      | _ -> false );
    ( "highlight markdown preserves content",
      let code = "```sh\nprintf 'fenced within fenced\\n'\n```" in
      S.reconstructed (S.highlight_lines code "markdown") = code );
    ( "highlight large input falls back",
      S.highlight_spans
        (rep (S.max_highlight_bytes + 1) "x")
        "rust"
      = None );
    ( "long single line bash skips highlighting and preserves text",
      let token = rep (S.max_highlight_line_bytes / 4 + 1) "eHh4" in
      let code = "printf %s " ^ token ^ " | base64 -d >/dev/null" in
      S.highlight_spans code "bash" = None
      && S.highlight_lines code "bash"
         = [ [ { S.text = code; styled = false } ] ] );
    ( "highlight many lines falls back",
      let many = rep (S.max_highlight_lines + 1) "let x = 1;\n" in
      S.highlight_spans many "rust" = None
      && S.highlight_prefix many "rust" ~max_lines:3 = None );
    ( "highlight many lines no trailing newline falls back",
      let code =
        rep S.max_highlight_lines "let x = 1;\n" ^ "let x = 1;"
      in
      List.length (S.split_lines code) = S.max_highlight_lines + 1
      && S.highlight_spans code "rust" = None );
    ( "find syntax resolves languages and aliases",
      List.for_all
        (fun lang -> S.find_syntax lang <> None)
        [
          "javascript"; "typescript"; "tsx"; "python"; "ruby";
          "rust"; "go"; "c"; "cpp"; "yaml"; "bash"; "kotlin";
          "markdown"; "sql"; "lua"; "zig"; "swift"; "java"; "c#";
          "elixir"; "haskell"; "scala"; "dart"; "r"; "perl";
          "php"; "html"; "css"; "json"; "toml"; "xml";
          "dockerfile"; "rs"; "py"; "js"; "ts"; "rb"; "sh"; "md";
          "yml"; "kt"; "ex"; "hs"; "pl"; "cs"; "csharp"; "c-sharp";
          "cu"; "cuh"; "cppm"; "CPPM"; "cxxm"; "CxXm"; "ixx";
          "IXX"; "golang"; "python3"; "shell";
        ] );
    ( "diff scope backgrounds prefer markup scope then diff fallback",
      S.diff_scope_backgrounds
        ~scopes:
          [
            ("markup.inserted", S.Rgb (10, 20, 30));
            ("diff.deleted", S.Rgb (40, 50, 60));
          ]
      = (Some (S.Rgb (10, 20, 30)), Some (S.Rgb (40, 50, 60))) );
    ( "diff scope backgrounds return none when no background scope matches",
      S.diff_scope_backgrounds
        ~scopes:[ ("constant.numeric", S.Rgb (1, 2, 3)) ]
      = (None, None) );
    ( "foreground style for scopes reads matching theme scope",
      S.foreground_for_scopes
        ~theme_scopes:[ ("keyword", S.Rgb (10, 20, 30)) ]
        ~wanted:[ "keyword" ]
      = Some (S.Rgb (10, 20, 30)) );
    ( "foreground style for scopes uses first scope with foreground",
      S.foreground_for_scopes
        ~theme_scopes:[ ("string", S.Rgb (40, 50, 60)) ]
        ~wanted:[ "keyword"; "string" ]
      = Some (S.Rgb (40, 50, 60)) );
    ( "bundled theme can provide diff scope backgrounds",
      let inserted, deleted = S.bundled_diff_backgrounds "github" in
      inserted <> None && deleted <> None
      && S.parse_theme_name "github" <> None );
    ( "custom tmtheme diff scope backgrounds are resolved",
      S.tmtheme_diff_backgrounds
        "<key>scope</key><string>diff.inserted</string>\
         <key>background</key><string>#102030</string>\
         <key>scope</key><string>markup.deleted</string>\
         <key>background</key><string>#405060</string>"
      = (Some (S.Rgb (16, 32, 48)), Some (S.Rgb (64, 80, 96))) );
    ( "parse theme name covers all variants",
      List.for_all
        (fun name -> S.parse_theme_name name = Some name)
        [
          "ansi"; "base16"; "base16-eighties-dark";
          "base16-mocha-dark"; "base16-ocean-dark";
          "base16-ocean-light"; "base16-256"; "catppuccin-frappe";
          "catppuccin-latte"; "catppuccin-macchiato";
          "catppuccin-mocha"; "coldark-cold"; "coldark-dark";
          "dark-neon"; "dracula"; "github"; "gruvbox-dark";
          "gruvbox-light"; "inspired-github"; "1337";
          "monokai-extended"; "monokai-extended-bright";
          "monokai-extended-light"; "monokai-extended-origin";
          "nord"; "one-half-dark"; "one-half-light";
          "solarized-dark"; "solarized-light"; "sublime-snazzy";
          "two-dark"; "zenburn";
        ] );
    ( "parse theme name returns none for unknown",
      S.parse_theme_name "nonexistent-theme" = None
      && S.parse_theme_name "" = None );
    ( "load custom theme from tmtheme file",
      S.load_custom_theme ~name:"test-custom" ~state:S.Valid
      <> None );
    ( "load custom theme returns none for missing",
      S.load_custom_theme ~name:"nonexistent" ~state:S.Missing
      = None );
    ( "validate theme name none for bundled",
      S.validate_theme_name ~name:(Some "dracula") ~home:None
        ~custom_state:S.Missing
      = None
      && S.validate_theme_name ~name:(Some "nord")
           ~home:(Some "/nonexistent") ~custom_state:S.Missing
         = None );
    ( "validate theme name none when no override",
      S.validate_theme_name ~name:None ~home:None
        ~custom_state:S.Missing
      = None );
    ( "validate theme name warns for missing custom",
      match
        S.validate_theme_name ~name:(Some "my-fancy")
          ~home:(Some "/tmp/home") ~custom_state:S.Missing
      with
      | Some msg -> S.contains msg "my-fancy"
      | None -> false );
    ( "validate theme name none when custom file is valid",
      S.validate_theme_name ~name:(Some "my-fancy")
        ~home:(Some "/tmp/home") ~custom_state:S.Valid
      = None );
    ( "validate theme name warns when custom file is invalid",
      match
        S.validate_theme_name ~name:(Some "my-fancy")
          ~home:(Some "/tmp/home") ~custom_state:S.Invalid
      with
      | Some msg -> S.contains msg "could not be loaded"
      | None -> false );
    ( "list available themes excludes invalid custom files",
      let entries =
        S.list_available_themes
          ~custom:
            [ ("valid-custom", S.Valid); ("broken-custom", S.Invalid) ]
      in
      List.mem ("valid-custom", true) entries
      && not (List.mem ("broken-custom", true) entries) );
    ( "list available themes returns stable sorted order",
      let entries =
        S.list_available_themes
          ~custom:
            [
              ("zzz-custom", S.Valid);
              ("Aaa-custom", S.Valid);
              ("mmm-custom", S.Valid);
            ]
      in
      let sorted =
        List.sort
          (fun (a, _) (b, _) ->
            compare
              (String.lowercase_ascii a, a)
              (String.lowercase_ascii b, b))
          entries
      in
      entries = sorted );
    ( "parse theme name is exhaustive",
      List.length S.builtin_theme_names = 32
      && List.for_all
           (fun name -> S.parse_theme_name name <> None)
           S.builtin_theme_names );
    (* live_wrap *)
    ( "rows do not exceed width ascii",
      let rb =
        S.push_fragment (S.row_builder_new ~width:10)
          "hello whirl this is a test"
      in
      S.completed_rows rb
      = [
          { S.text = "hello whir"; explicit_break = false };
          { S.text = "l this is "; explicit_break = false };
        ] );
    ( "rows do not exceed width emoji cjk",
      let rb =
        S.push_fragment (S.row_builder_new ~width:6) "😀😀 你好"
      in
      S.completed_rows rb
      = [ { S.text = "😀😀 "; explicit_break = false } ] );
    ( "halfwidth sound marks stay with their grapheme when wrapping",
      S.take_prefix_by_width "abｶﾞc" ~max_cols:3 = ("ab", "ｶﾞc", 2)
      && S.take_prefix_by_width "abｶﾞc" ~max_cols:4
         = ("abｶﾞ", "c", 4)
      &&
      let rb =
        S.push_fragment (S.row_builder_new ~width:1) "ｶﾞx"
      in
      (List.nth (S.completed_rows rb) 0 : S.row).text = "ｶﾞ" );
    ( "fragmentation invariance long token",
      let s = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" in
      let all =
        S.completed_rows
          (S.push_fragment (S.row_builder_new ~width:7) s)
      in
      let rec chunks rb i =
        if i >= String.length s then rb
        else
          let len = min 3 (String.length s - i) in
          chunks
            (S.push_fragment rb (String.sub s i len))
            (i + 3)
      in
      all = S.completed_rows (chunks (S.row_builder_new ~width:7) 0) );
    ( "newline splits rows",
      let rb =
        S.push_fragment (S.row_builder_new ~width:10) "hello\nworld"
      in
      let rows = S.display_rows rb in
      List.exists (fun r -> (r : S.row).explicit_break) rows
      && (List.nth rows 0 : S.row).text = "hello"
      && List.exists (fun r -> S.starts_with (r : S.row).text "world") rows );
    ( "rewrap on width change",
      let rb =
        S.push_fragment (S.row_builder_new ~width:10) "abcdefghijK"
      in
      S.completed_rows rb <> []
      && List.for_all
           (fun r -> S.display_width (r : S.row).text <= 5)
           (S.completed_rows (S.set_row_width rb ~width:5)) );
  ]
