(* par528: transcript/markdown/tool rescan vs opencode v2.6.6
   (source read as text only, never compiled or run: TS TUI
   routes/session/{index,message-parts,group-view,
   activity-summary,dialog-execute,dialog-message,find}.tsx/ts,
   grouping/session.ts, ui/{file-path,session-link,inline-math,
   spinner}.tsx/ts, component/retry-provider.tsx,
   util/{tool-display,collapse-tool-output,locale,todo,diff}.ts,
   prompt/attachment.ts deduplicateVisibleImages, and
   @opencode/util/{duration,session-turn,execute-output}.ts).

   No provable gap found this lane; the edges probed are pinned
   below: markdown inline/block forms (images, reference and
   footnote definitions verbatim, task lists, setext vs hr,
   delimiter flanking across a punctuation-followed closer,
   tables with ragged rows, source mode), tool rows (read range
   falsy edges, glob/grep signed and fractional counts, empty
   subagent/skill/question/todo fields, generic summary types,
   denied and empty errors staying pending, case-sensitive tool
   display), activity/exploration/reasoning grouping at low,
   medium and high verbosity, footer width gates, notice
   completions, execute-output JSON formatting, file-path
   truncation, titlecase word boundaries, find case folding,
   and user-message chips with visible-image deduplication. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par528: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let md text =
  String.concat "\n"
    (Tui_message.markdown_lines ~color:false ~width:60 text)

(* --- markdown --- *)

let () =
  check "image alt only" (md "![alt text](/y.png \"title\") end" = "alt text end");
  check "image in link" (md "[![alt](img.png)](http://x)" = "alt (http://x)");
  check "autolinks"
    (md "<https://example.com/a?b=1> and <me@example.com>"
     = "https://example.com/a?b=1 and me@example.com");
  check "single tilde strikes" (md "~~gone~~ and ~one~" = "gone and one");
  check "task list forms"
    (md "- [x] done\n- [ ] todo\n- [X] Done2\n- [] nope"
     = "- [x] done\n- [ ] todo\n- [x] Done2\n- [] nope");
  check "ordered start and paren"
    (md "3. three\n4. four" = "3. three\n4. four"
     && md "1) one\n2) two" = "1) one\n2) two");
  check "reference definitions verbatim"
    (md "[foo][bar] and [foo]\n\n[bar]: http://x \"T\"\n[foo]: http://y"
     = "foo and foo\n\n[bar]: http://x \"T\"\n[foo]: http://y");
  check "footnote definition verbatim"
    (md "text[^1] more\n\n[^1]: the note" = "text^1 more\n\n[^1]: the note");
  check "hard breaks" (md "line one  \nline two\\\nline three"
                        = "line one\nline two\nline three");
  check "entities"
    (md "&amp; &copy; &#65; &#x41; &unknown;"
     = "& \u{00a9} A A &unknown;");
  check "intraword underscore literal, star emphasis"
    (md "a_b_c and a*b*c and __bold__x" = "a_b_c and abc and __bold__x");
  check "link titles concealed, target shown"
    (md "[a](http://x \"the title\") [b](<http://y z>)"
     = "a (http://x) b (http://y z)");
  check "empty link target still shown"
    (md "[](http://x) [a]() [b](<>)" = "(http://x) a () b ()");
  check "html inline verbatim"
    (md "a <b>bold</b> c <!-- hi --> d" = "a <b>bold</b> c <!-- hi --> d");
  check "setext vs hr"
    (contains (md "para\n---\n\npara2\n***") "para\n\npara2\n");
  check "quote lazy continuation"
    (md "> quoted\nlazy line\n> more" = "\u{2502} quoted lazy line more");
  check "loose list"
    (md "- a\n\n- b\n\npara" = "- a\n\n- b\n\npara");
  check "indented code only after blank"
    (md "para\n    not code\n\n    code block" = "para not code\n\ncode block");
  check "table ragged rows pad and drop"
    (contains
       (md "| a | b |\n|---|---|\n| 1 |\n| 1 | 2 | 3 |")
       "\u{2502} 1");
  check "table code and escaped pipes"
    (contains (md "| a |\n|---|\n| `x|y` |") "x|y"
     && contains (md "| a |\n|---|\n| x\\|y |") "x|y");
  (* a closer followed by punctuation can open: "** ," pairs
     with the intraword x** as strong ", x" (CommonMark
     delimiter stack), leaving y**z literal *)
  check "punctuation-followed delimiter opens"
    (md "** b **, x**y**z" = "** b , xy**z"
     && md "** b ** **y**" = "** b ** y");
  check "source mode keeps markup"
    (String.concat "\n"
       (Tui_message.markdown_lines ~color:false
          ~mode:Tui_message.Source ~width:60
          "# Head *em*\n\npara **bold** [link](/url)")
     = "# Head *em*\n\npara **bold** [link](/url)")

(* --- tool rows --- *)

let tool name state =
  Message.Tool
    {
      id = "tool-1";
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let completed ?(metadata = None) ?(content = []) input =
  Message.Completed { input; content; metadata }

let running ?(metadata = []) input =
  Message.Running { input; metadata; data = None }

let err input message =
  Message.Error
    {
      input;
      error =
        {
          Message.type_ = "unknown";
          message;
          status = None;
          response_body = None;
          retryAfterMs = None;
        };
      content = None;
      metadata = None;
    }

let render part =
  String.concat "\n"
    (Tui_message.tool_part_lines ~color:false ~width:80 part)

let s k v = (k, Message.String v)
let i k v = (k, Message.Int v)
let f k v = (k, Message.Float v)
let b k v = (k, Message.Bool v)

let () =
  check "read negative offset"
    (contains
       (render
          (tool "read"
             (completed [ s "path" "a.ts"; i "offset" (-5); i "limit" 10 ])))
       "Read a.ts:-5-4");
  check "read fractional range"
    (contains
       (render
          (tool "read"
             (completed [ s "path" "a.ts"; f "offset" 1.5; f "limit" 2.5 ])))
       "Read a.ts:1.5-3");
  check "read string offset falls back, range still shows"
    (contains
       (render
          (tool "read" (completed [ s "path" "a.ts"; s "offset" "5" ])))
       "Read a.ts:1-");
  check "read boolean limit is truthy, finiteNumber 0"
    (contains
       (render
          (tool "read" (completed [ s "path" "a.ts"; b "limit" true ])))
       "Read a.ts:1-0");
  check "read empty path stays pending"
    (contains (render (tool "read" (completed [ s "path" "" ])))
       "Reading file\u{2026}");
  check "glob negative and fractional counts show"
    (contains
       (render
          (tool "glob"
             (completed ~metadata:(Some [ i "count" (-3) ])
                [ s "pattern" "*.ts" ])))
       "(-3 matches)"
     && contains
          (render
             (tool "glob"
                (completed ~metadata:(Some [ f "count" 1.5 ])
                   [ s "pattern" "*.ts" ])))
          "(1.5 matches)");
  check "grep string matches hidden"
    (not
       (contains
          (render
             (tool "grep"
                (completed ~metadata:(Some [ s "matches" "3" ])
                   [ s "pattern" "x" ])))
          "matches"));
  check "subagent empty agent, empty description pending"
    (contains
       (render
          (tool "task" (completed [ s "agent" ""; s "description" "do it" ])))
       "Subagent \u{2014} do it"
     && contains
          (render
             (tool "task"
                (completed [ s "agent" "explore"; s "description" "" ])))
          "Delegating\u{2026}");
  check "skill empty metadata name wins over id, stays pending"
    (contains
       (render
          (tool "skill"
             (completed ~metadata:(Some [ s "name" "" ]) [ s "id" "real" ])))
       "Loading skill\u{2026}");
  check "question answers empty array still blocks"
    (contains
       (render
          (tool "question"
             (completed
                ~metadata:(Some [ ("answers", Message.Array []) ])
                [
                  ( "questions",
                    Message.Array
                      [ Message.Object [ s "question" "Q1?" ] ] );
                ])))
       "(no answer)");
  check "todo completed empty clears, running updates"
    (contains
       (render (tool "todowrite" (completed [ ("todos", Message.Array []) ])))
       "Cleared todos"
     && contains
          (render
             (tool "todowrite"
                (running
                   [
                     ( "todos",
                       Message.Array
                         [
                           Message.Object
                             [ s "content" "x"; s "status" "pending" ];
                         ] );
                   ])))
          "Updating todos\u{2026}");
  check "generic summary primitive types only"
    (contains
       (render
          (tool "custom"
             (completed
                [
                  s "a" "x y";
                  i "n" 3;
                  f "pi" 3.14;
                  b "ok" true;
                  ("nil", Message.Null);
                  ("arr", Message.Array [ Message.Int 1 ]);
                ])))
       "custom [a=x y, n=3, pi=3.14, ok=true]");
  check "generic denied and empty errors stay pending"
    (contains (render (tool "custom" (err [] "user rejected permission")))
       "custom"
     && not
          (contains
             (render (tool "custom" (err [] "user rejected permission")))
             "\u{2713}"));
  check "tool display is case-sensitive"
    (contains (render (tool "Read" (completed [ s "path" "a.ts" ])))
       "Read [path=a.ts]");
  check "shell workdir dot has no cd prefix"
    (contains
       (render (tool "bash" (completed [ s "command" "ls"; s "workdir" "." ])))
       "$ ls");
  check "shell no command hides output"
    (contains
       (render
          (tool "bash"
             (completed
                ~content:[ Message.ToolText { text = "hello" } ]
                [])))
       "Writing command\u{2026}")

(* --- grouping, footer, notices --- *)

let model_ref = { Message.id = "m1"; providerID = "p"; variant = None }

let asst ?time_completed content =
  Message.assistant ~agent:"build" ~model:model_ref ?time_completed
    ~time_created:0L content

let reasoning ?time_completed text =
  Message.Reasoning
    { text; native = None; time_created = Some 0L; time_completed }

let text_part text = Message.Text { text; native = None }

let render_msgs ?(verbosity = Tui_message.Low) messages =
  String.concat "\n"
    (Tui_message.render_messages ~color:false ~width:80 ~verbosity
       ~animations:false messages)

let () =
  let mix =
    [
      asst ~time_completed:1000L
        [
          reasoning ~time_completed:500L "**Plan**\n\nbody";
          tool "read" (completed [ s "path" "a.ts" ]);
          tool "grep" (completed [ s "pattern" "x" ]);
          tool "bash" (completed [ s "command" "ls" ]);
          tool "edit" (completed [ s "path" "a.ts" ]);
          text_part "Done **now**.";
        ];
    ]
  in
  check "low activity counts in fixed order, grep is a tool"
    (contains (render_msgs mix)
       "+ 1 command, 1 edit, 1 thought, 1 read, 1 tool");
  check "medium reasoning and exploration groups"
    (let out = render_msgs ~verbosity:Tui_message.Medium mix in
     contains out "+ Thought: Plan \u{00b7} 500ms"
     && contains out "Explored: 1 read, 1 search");
  check "low redacted reasoning is not a thought"
    (contains
       (render_msgs
          [
            asst ~time_completed:1000L
              [
                reasoning ~time_completed:500L "[REDACTED]";
                tool "read" (completed [ s "path" "a.ts" ]);
                text_part "hi";
              ];
          ])
       "+ 1 read");
  check "low question stands alone between activity runs"
    (let out =
       render_msgs
         [
           asst ~time_completed:1000L
             [
               tool "read" (completed [ s "path" "a.ts" ]);
               tool "question" (completed [ ("questions", Message.Array []) ]);
               tool "read" (completed [ s "path" "b.ts" ]);
               text_part "hi";
             ];
         ]
     in
     contains out "Asking questions\u{2026}");
  check "low execute counts finished nested calls"
    (contains
       (render_msgs
          [
            asst ~time_completed:1000L
              [
                tool "execute"
                  (completed
                     ~metadata:
                       (Some
                          [
                            ( "toolCalls",
                              Message.Array
                                [
                                  Message.Object
                                    [ s "tool" "read"; s "status" "completed" ];
                                  Message.Object
                                    [ s "tool" "bash"; s "status" "completed" ];
                                  Message.Object
                                    [ s "tool" "read"; s "status" "running" ];
                                ] );
                          ])
                     []);
                text_part "hi";
              ];
          ])
       "+ 1 read, 1 tool");
  check "footer width gates"
    (let footer width =
       String.concat "\n"
         (Tui_message.assistant_footer_lines ~color:false ~width
            ~duration:61000
            (asst ~time_completed:61000L [ text_part "hi" ]))
     in
     footer 27 = "   Build \u{00b7} 1m 1s"
     && footer 28 = "   Build \u{00b7} p/m1"
     && footer 36 = "   Build \u{00b7} p/m1 \u{00b7} 1m 1s");
  check "instructions count distinct files"
    (contains
       (render_msgs
          [
            Message.synthetic
              ~metadata:
                [
                  ( "instruction",
                    Message.Object
                      [
                        ( "paths",
                          Message.Array
                            [
                              Message.String "/a/AGENTS.md";
                              Message.String "/b/AGENTS.md";
                              Message.String "/a/AGENTS.md";
                            ] );
                      ] );
                ]
              ~description:"Loaded instructions" "x";
            asst ~time_completed:1000L [ text_part "hi" ];
          ])
       "+ 2 instructions");
  check "notice completions"
    (let out =
       render_msgs
         [
           Message.synthetic
             ~metadata:[ s "source" "shell"; s "state" "completed" ]
             ~description:"ls  -la\n  /tmp" "x";
           Message.synthetic
             ~metadata:[ s "source" "codemode"; s "state" "error" ]
             ~description:"ignored" "x";
           Message.synthetic
             ~metadata:[ s "source" "subagent"; s "agent" "explore" ]
             ~description:"find things" "x";
         ]
     in
     contains out "\u{21b3} Shell finished \u{00b7} ls -la /tmp"
     && contains out "! Script failed"
     && contains out "! Explore finished \u{00b7} find things")

(* --- execute output, paths, titlecase, find, user chips --- *)

let () =
  let fmt text = Tui_screens.format_execute_output text in
  check "execute json duplicate keys last wins"
    (fst (fmt "{\"a\":1,\"a\":2}") = Some "{\n  \"a\": 2\n}");
  check "execute json integer keys first"
    (fst (fmt "{\"b\":1,\"2\":2,\"1\":1,\"a\":3}")
     = Some "{\n  \"1\": 1,\n  \"2\": 2,\n  \"b\": 1,\n  \"a\": 3\n}");
  check "execute json non-finite null, -0 zero"
    (fst (fmt "[1e400,-0,1.50]") = Some "[\n  null,\n  0,\n  1.5\n]");
  check "execute warnings section splits, plain stays"
    (snd (fmt "{\"a\":1}\n\nLogs:\nlog\n\nWarnings:\nwarn")
     = Some "Logs:\nlog\n\nWarnings:\nwarn"
     && fmt "plain\n\nWarnings:\nw" = (None, Some "Warnings:\nw"));
  check "path truncation roots and extensions"
    (Tui_util.truncate_file_path "//host/share/dir/verylongfilename.ts" 20
     = "//host/share/\u{2026}/v\u{2026}.ts"
     && Tui_util.truncate_file_path ".verylonggitignorefile" 10
        = ".verylong\u{2026}"
     && Tui_util.truncate_file_path "dir/file.verylongextension" 12
        = "\u{2026}/\u{2026}extension"
     && Tui_util.truncate_file_path "//h/s/f" 4 = "//h/");
  check "titlecase ascii word boundaries"
    (Tui_message.titlecase "l'homme" = "L'Homme"
     && Tui_message.titlecase "\u{00e9}clair" = "\u{00e9}Clair"
     && Tui_message.titlecase "a_b-c.d" = "A_b-C.D"
     && Tui_message.titlecase "2fast" = "2fast");
  check "find case folding"
    (Tui_find.count_in "\u{1e9e} \u{00df} ss" (Tui_find.pattern "\u{00df}")
     = 2
     && Tui_find.count_in "\u{03a3} \u{03c2} \u{03c3}"
          (Tui_find.pattern "\u{03c2}")
        = 3
     && Tui_find.count_in "\u{fb00}" (Tui_find.pattern "ff") = 0
     && Tui_find.count_in "aaa" (Tui_find.pattern "aa") = 1);
  check "user chips and visible image dedup"
    (let file fields = Message.Object fields in
     let image =
       file
         [
           s "mime" "image/png";
           s "name" "a.png";
           ("source", Message.Object [ s "type" "inline" ]);
           ("mention", Message.Object [ s "text" "@a.png" ]);
           s "data" "AAA";
         ]
     in
     let out =
       String.concat "\n"
         (Tui_message.user_lines ~color:false ~width:60
            (Message.user ~files:[ image; image ] "look"))
     in
     contains out "file  a.png"
     && not (contains (String.sub out 0 (String.length out)) "a.png  a.png"));
  print_endline "par528 ok"
