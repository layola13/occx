(* par496: transcript/markdown/tool rescan vs opencode v2.6.6
   (original read as text only, never compiled or run:
   packages/tui/src/routes/session/{index,group-view,
   message-parts}.tsx, routes/session/{rows,activity-summary,
   find}.ts, grouping/{session,tree}.ts,
   component/patch-diff.tsx, util/{diff,locale,
   collapse-tool-output,session-turn,tool-display}.ts).

   No provable 1:1 gap found in this lane: activity summary /
   busy label, grouping paths and completed inheritance, rows
   projection, reasoning title/duration folding, exploration /
   instructions / activity group rendering, diff hunks and
   gutter digits, assistant footer width gates, tool rows,
   compaction folding, user chips and turn usage all match the
   original text.  The markdown engine is OpenTUI-native
   (message-parts.tsx only passes <markdown conceal tableOptions
   grid>), so markdown edges are pinned against the
   CommonMark/GFM semantics the earlier lanes established.
   This test pins the edge semantics probed in this lane so a
   later change cannot silently drift them; zero library
   change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par496: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"

let md text =
  join (Tui_message.markdown_lines ~color:false ~width:80 text)

let mdc text =
  join (Tui_message.markdown_lines ~color:true ~width:80 text)

let tool ?(state = Message.Completed { input = []; content = []; metadata = None })
    ?(time_completed = Some 2000L) id name input =
  let state =
    match state with
    | Message.Completed c -> Message.Completed { c with input }
    | Message.Running r -> Message.Running { r with input }
    | Message.Error e -> Message.Error { e with input }
    | Message.Streaming _ as s -> s
  in
  Message.Tool
    {
      id;
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed;
    }

let reasoning ?(tc = Some 2000L) text =
  Message.Reasoning
    { text; native = None; time_created = Some 1000L; time_completed = tc }

let text t = Message.Text { text = t; native = None }

let assistant ?finish ?error content =
  Message.assistant ~id:"msg1" ~agent:"build"
    ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
    ?finish ?error content

let render ?verbosity ?(width = 80) msg =
  join
    (Tui_message.message_lines ~color:false ~width ~frame:1 ?verbosity msg)

let () =
  (* markdown: setext/hr/list interruption edges *)
  check "setext multi-line" (md "Foo\nbar\n===" = "Foo bar");
  check "para then hr" (contains (md "Foo\n---\nbar") "Foo\n");
  check "hr variants are rules"
    (md "***" = md "---" && md "___" = md "---" && md "- - -" = md "---");
  check "empty bullet interrupts para as setext"
    (md "para\n-\nmore" = "para\nmore");
  check "empty ordered does not interrupt"
    (md "para\n1. \nmore" = "para 1. more");
  check "ordered start kept, renumbered by position"
    (md "3. a\n5. b" = "3. a\n5. b");
  check "bullet change keeps markers" (md "- a\n+ b" = "- a\n+ b");
  check "task list normalized"
    (md "- [ ] todo\n- [X] done" = "- [ ] todo\n- [x] done");
  check "non-task bracket is shortcut label" (md "- [y] a" = "- y a");
  check "html type7 does not interrupt para"
    (md "para\n<span>\nmore" = "para <span> more");
  check "html type6 interrupts para"
    (md "para\n<div>\nmore" = "para\n<div>\nmore");
  check "quote lazy continuation" (md "> a\nb" = "\xe2\x94\x82 a b");
  check "quote setext" (md "> Foo\n> ---" = "\xe2\x94\x82 Foo");
  check "atx closing sequence"
    (md "# foo #\n# foo #bar#\n# foo \\#" = "foo\nfoo #bar#\nfoo #");
  check "hash non-heading" (md "#5 bolt #hashtag" = "#5 bolt #hashtag");

  (* markdown: inline edges *)
  check "code span entity literal" (md "`&copy;` &copy;" = "&copy; \xc2\xa9");
  check "backslash escape" (md "\\*foo\\* \\\\ \\a" = "*foo* \\ \\a");
  check "link paren dest"
    (md "[foo](/url_(bar))" = "foo (/url_(bar))");
  check "link title next line" (md "[foo](/url\n\"title\") end" = "foo (/url) end");
  check "image in link" (md "[![alt](/img)](/url) end" = "alt (/url) end");
  check "nested brackets label"
    (md "[foo [bar]](/url) end" = "foo [bar] (/url) end");
  check "reference definition verbatim, label only"
    (md "[foo][bar]\n\n[bar]: /url \"title\""
     = "foo\n\n[bar]: /url \"title\"");
  check "footnote ref and definition verbatim"
    (md "text[^1]\n\n[^1]: note" = "text^1\n\n[^1]: note");
  check "www autolink excludes trailing dot"
    (contains (mdc "see www.example.com. end")
       "www.example.com\027[0m");
  check "https autolink balances parens"
    (contains (mdc "(https://example.com/a)") "https://example.com/a\027[0m");
  check "strikethrough needs flanking"
    (md "~~ foo ~~" = "~~ foo ~~"
     && contains (mdc "a ~~b~~ c") "[9;");
  check "intraword underscore literal"
    (md "foo_bar 5_6_78" = "foo_bar 5_6_78");

  (* markdown: table edges *)
  check "table mismatch is paragraph"
    (md "| a | b |\n|---|\n| 1 | 2 |" = "| a | b | |---| | 1 | 2 |");
  check "table short row padded, long row cut"
    (let rendered =
       md "| a | b | c |\n|---|---|---|\n| 1 |\n| 1 | 2 | 3 | 4 |"
     in
     contains rendered "\xe2\x94\x82 1 " && not (contains rendered "4"));
  check "table escaped and code pipes"
    (contains (md "| a \\| b | c |\n|---|---|\n| `x|y` | 2 |") "a | b");

  (* diff rendering (patch-diff.tsx / util/diff.ts) *)
  let diff ?(view = Tui_message.Unified) ?(width = 40) patch =
    join (Tui_message.diff_lines ~color:false ~view ~width patch)
  in
  check "diff basic rows and numbers"
    (contains
       (diff "--- a/f\n+++ b/f\n@@ -1,2 +1,2 @@\n ctx\n-old\n+new\n")
       "1  ctx");
  check "diff no-newline marker not a row"
    (let rendered =
       diff
         "@@ -1 +1 @@\n-old\n\\ No newline at end of file\n+new\n\
          \\ No newline at end of file\n"
     in
     contains rendered "-old" && not (contains rendered "No newline"));
  check "diff second hunk header shown, first hidden"
    (let rendered =
       diff "@@ -1 +1 @@\n-a\n+b\n@@ -10,2 +10,2 @@ func\n c\n-d\n+e\n"
     in
     contains rendered "@@ -10,2 +10,2 @@ func"
     && not (contains rendered "@@ -1 +1 @@"));
  check "diff gutter from header counts"
    (contains (diff "@@ -999,2 +1000,2 @@\n a\n-b\n+c\n") "1000  a");
  check "diff split pairs removals with additions"
    (contains
       (diff ~view:Tui_message.Split ~width:60
          "@@ -1,4 +1,4 @@\n-a\n+b\n-c\n+d\n ctx\n")
       "-a");
  check "diff binary header renders nothing"
    (diff "diff --git a/f b/f\nBinary files a/f and b/f differ\n" = "");

  (* group folding / activity summary (group-view.tsx,
     activity-summary.ts): grep counts as a tool, not a read *)
  check "activity mixed counts"
    (contains
       (render
          (assistant
             [
               tool "t1" "shell" [ ("command", Message.String "ls") ];
               tool "t2" "edit" [ ("path", Message.String "a.txt") ];
               reasoning "**Plan**\n\nbody";
               tool "t3" "read" [ ("path", Message.String "a.txt") ];
               tool "t4" "grep" [ ("pattern", Message.String "x") ];
               text "done";
             ]))
       "1 command, 1 edit, 1 thought, 1 read, 1 tool");
  check "question breaks activity group"
    (let rendered =
       render
         (assistant
            [
              tool "t1" "shell" [ ("command", Message.String "ls") ];
              tool "t2" "question" [ ("questions", Message.Array []) ];
              tool "t3" "shell" [ ("command", Message.String "pwd") ];
              text "done";
            ])
     in
     contains rendered "Asking questions" && contains rendered "1 command");
  check "running shell busy label"
    (contains
       (render
          (assistant
             [
               tool
                 ~state:
                   (Message.Running
                      { input = []; metadata = []; data = None })
                 ~time_completed:None "t1" "shell"
                 [ ("command", Message.String "ls") ];
             ]))
       "Running command");
  check "streaming shell busy label"
    (contains
       (render
          (assistant
             [
               tool
                 ~state:(Message.Streaming { input = "{\"command\"" })
                 ~time_completed:None "t1" "shell" [];
             ]))
       "Preparing command");
  check "redacted reasoning done leaves no group"
    (render (assistant [ reasoning "[REDACTED]"; text "done" ])
     = "   done");
  check "redacted reasoning running still thinks"
    (contains (render (assistant [ reasoning ~tc:None "[REDACTED]" ]))
       "Thinking");
  check "exploration label plurals"
    (contains
       (render ~verbosity:Tui_message.Medium
          (assistant
             [
               tool "t1" "read" [ ("path", Message.String "a") ];
               tool "t2" "grep" [ ("pattern", Message.String "x") ];
               tool "t3" "glob" [ ("pattern", Message.String "*.ml") ];
               tool "t4" "webfetch"
                 [ ("url", Message.String "https://x") ];
               tool "t5" "websearch" [ ("query", Message.String "q") ];
               text "done";
             ]))
       "Explored: 1 read, 3 searches, 1 fetch");
  check "reasoning group last title, steps, duration"
    (contains
       (render ~verbosity:Tui_message.Medium
          (assistant
             [
               reasoning "**One**\n\na";
               reasoning "**Two**\n\nb";
               text "done";
             ]))
       "Thought: Two \xc2\xb7 2 steps \xc2\xb7 2.0s");

  (* assistant footer width gates (index.tsx AssistantFooter) *)
  check "footer model hidden below 28"
    (not
       (contains
          (render ~verbosity:Tui_message.Medium ~width:27
             (assistant ~finish:"stop" [ text "hi" ]))
          "p1/m1"));
  check "footer model shown at 28"
    (contains
       (render ~verbosity:Tui_message.Medium ~width:28
          (assistant ~finish:"stop" [ text "hi" ]))
       "Build \xc2\xb7 p1/m1");
  check "footer error above agent line"
    (contains
       (render ~verbosity:Tui_message.Medium
          (assistant
             ~error:
               {
                 Message.type_ = "unknown";
                 message = "boom happened";
                 status = None;
                 retryAfterMs = None;
                 response_body = None;
               }
             [ text "hi" ]))
       "Error: boom happened");
  check "footer interrupted suffix"
    (contains
       (render ~verbosity:Tui_message.Medium
          (assistant
             ~error:
               {
                 Message.type_ = "aborted";
                 message = "Step interrupted";
                 status = None;
                 retryAfterMs = None;
                 response_body = None;
               }
             [ text "hi" ]))
       "interrupted");

  (* find (find.ts): pattern identity and non-overlapping ranges *)
  check "find pattern trims and lowercases"
    (Tui_find.pattern "  Foo " = Some "foo");
  check "find pattern empty is none" (Tui_find.pattern "   " = None);
  check "find ranges non-overlapping case-insensitive"
    (Tui_find.ranges "aAaA" (Tui_find.pattern "aa") = [ (0, 2); (2, 4) ]);
  check "find parts skip reasoning and tools"
    (let parts =
       Tui_find.parts_of_messages
         [
           assistant
             [
               reasoning "needle";
               tool "t1" "shell" [ ("command", Message.String "needle") ];
               text " needle ";
             ];
         ]
     in
     List.length parts = 1
     && (List.hd parts).Tui_find.text = "needle"
     && (List.hd parts).Tui_find.part_id = "text:0");

  print_endline "test_par496 ok"
