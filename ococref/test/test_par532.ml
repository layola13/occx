(* par532: transcript/markdown/tool rescan vs opencode v2.6.6
   (source read as text only, never compiled or run: TS TUI
   routes/session/{index,message-parts,group-view,
   activity-summary,dialog-execute}.tsx/ts, context/thinking.ts,
   util/{tool-display,collapse-tool-output,locale,diff,todo,
   path-format,marquee}.ts, component/{patch-diff,todo-item}.tsx,
   and @opencode/util/{duration,session-turn,execute-output}.ts).

   Gap fixed: fitExecuteCallSummary's parseHttpUrl rejected any
   authority holding a space.  URL.parse only rejects a space in
   the host or port; in the userinfo it percent-encodes it, and
   the summary's whitespace collapse turns a tab there into a
   space before parseHttpUrl runs, so an execute call fetching
   https://user name@example.com/... (or a tabbed userinfo)
   stayed whole and truncated raw instead of shedding its path
   like the same URL with a plain userinfo.  The space check is
   gone; host_ok/port_ok still reject a space in host or port.

   The other edges probed are pinned below: markdown code-span
   and entity forms, autolink validity, heading/setext/hr
   forms, fences, lists, tables, blockquotes, HTML blocks,
   images and empty labels, and tool rows (subagent model
   label hash forms, read loaded rows, glob zero count,
   question filtering shifting answers, todo whitespace
   content, execute error preview, patch applied types,
   execute-output lone surrogates). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par532: " ^ name)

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
    (Tui_message.markdown_lines ~color:false ~width:80 text)

(* --- markdown --- *)

let () =
  check "code span newline and space strip"
    (md "`a\nb` and `` ` `` and `  x  `" = "a b and ` and x");
  check "invalid entities are replacement chars, bare names literal"
    (md "&#0; &#xD800; &#x110000; &amp &copyx; &#; &#x;"
     = "\u{fffd} \u{fffd} \u{fffd} &amp &copyx; &#; &#x;");
  check "backslash escapes punctuation only"
    (md "\\* \\a \\\\ \\` \\[x\\]" = "* \\a \\ ` [x]");
  check "autolink validity"
    (md "<foo@bar> <http://> <a:b> <mailto:x@y.z>"
     = "<foo@bar> http:// <a:b> mailto:x@y.z");
  check "heading closing sequence"
    (md "## head ##\n\n# head#\n\n## head ##  " = "head\n\nhead#\n\nhead");
  check "setext multiline"
    (md "para line\ncontinued\n===\n\nother\n---"
     = "para line continued\n\nother");
  check "hr needs three markers"
    (contains (md "***\n\n--\n\n**") "\n\n--\n\n**");
  check "fence info may not hold a backtick"
    (md "```info`x\ncode\n```" = "```info`x code");
  check "tilde fence closes longer"
    (md "~~~~\ncode ~~~\n~~~~~\n\nafter" = "code ~~~\n\nafter");
  check "indented fence" (md "   ```js\n   code\n   ```" = "code");
  check "list forms"
    (md "- a\n+ b\n* c" = "- a\n+ b\n* c"
     && md "-\n- b\n-\n\npara" = "- \n- b\n- \n\npara"
     && md "- a\n  - b\n    - c\n  - d\n- e"
        = "- a\n  - b\n    - c\n  - d\n- e"
     && md "1. a\n   1. b\n   2. c\n2. d" = "1. a\n   1. b\n   2. c\n2. d"
     && md "-\titem\n-\t[x] task" = "- item\n- [x] task");
  check "list interrupt rules"
    (md "para\n- item\n\npara2\n2. item\n\npara3\n1. item"
     = "para\n- item\n\npara2 2. item\n\npara3\n1. item");
  check "table delimiter count mismatch is a paragraph"
    (md "| a | b |\n|---|\n| 1 | 2 |" = "| a | b | |---| | 1 | 2 |");
  check "blockquote nested and code"
    (md "> outer\n> > inner\n> outer2"
     = "\u{2502} outer\n\u{2502} \u{2502} inner\n\u{2502} outer2"
     && md "> ```\n> code\n> ```" = "\u{2502} code");
  check "html block verbatim"
    (md "<div>\nhello *em*\n</div>\n\nafter"
     = "<div>\nhello *em*\n</div>\n\nafter");
  check "image alt emphasis, empty labels"
    (md "![*em* alt](/x.png) end" = "em alt end"
     && md "[]() [](/url) ![ ](/x.png) ![](x)" = "() (/url)");
  check "link destination escapes and titles"
    (md "[a](/url\\(1\\)) [b](<url with spaces>) [c](/url 'title')"
     = "a (/url(1)) b (url with spaces) c (/url)"
     && md "[a](/url (title))" = "a (/url)");
  check "math stays text without a plugin renderer"
    (md "$x^2$ and $$y$$ and \\(z\\)" = "$x^2$ and $$y$$ and (z)");
  check "crlf and tabs"
    (md "# Head\r\n\r\npara *em*\r\ncontinued" = "Head\n\npara em continued"
     && md "\tcode tab\n\npara\twith\ttabs" = "code tab\n\npara\twith\ttabs")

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

let render part =
  String.concat "\n"
    (Tui_message.tool_part_lines ~color:false ~width:80 part)

let s k v = (k, Message.String v)
let i k v = (k, Message.Int v)

let () =
  check "subagent model label hash forms"
    (contains
       (render
          (tool "task"
             (completed
                [
                  s "agent" "explore";
                  s "description" "do";
                  s "model" "prov/mod#var#extra";
                ])))
       "do \u{b7} prov/mod (var)"
     && contains
          (render
             (tool "task"
                (completed
                   [
                     s "agent" "explore";
                     s "description" "do";
                     s "model" "#var";
                   ])))
          "do \u{b7}  (var)"
     && contains
          (render
             (tool "task"
                (completed
                   [
                     s "agent" "explore";
                     s "description" "do";
                     s "model" "prov/mod#";
                   ])))
          "do \u{b7} prov/mod");
  check "subagent empty sessionID is no continuation"
    (contains
       (render
          (tool "task"
             (completed
                [
                  s "agent" "explore";
                  s "description" "do";
                  s "sessionID" "";
                ])))
       "Explore Subagent \u{2014} do");
  check "read loaded keeps empty strings, drops non-strings"
    (let out =
       render
         (tool "read"
            (completed
               ~metadata:
                 (Some
                    [
                      ( "loaded",
                        Message.Array
                          [
                            Message.String "";
                            Message.Int 3;
                            Message.String "/x.md";
                          ] );
                    ])
               [ s "path" "a.ts" ]))
     in
     contains out "\u{21b3} Loaded\n" && contains out "\u{21b3} Loaded /x.md");
  check "glob zero count is falsy and hidden"
    (render
       (tool "glob"
          (completed ~metadata:(Some [ i "count" 0 ]) [ s "pattern" "*.ts" ]))
     = "   \u{2731} Glob \"*.ts\" ");
  check "question empty question filtered, answers shift"
    (let out =
       render
          (tool "question"
             (completed
                ~metadata:
                  (Some
                     [
                       ( "answers",
                         Message.Array
                           [
                             Message.Array [ Message.String "A" ];
                             Message.Array [];
                           ] );
                     ])
                [
                  ( "questions",
                    Message.Array
                      [
                        Message.Object [ s "question" "" ];
                        Message.Object [ s "question" "Q2?" ];
                      ] );
                ]))
     in
     contains out "Q2?" && contains out "A" && not (contains out "(no answer)"));
  check "todo whitespace content kept, empty dropped, bogus status pending"
    (let out =
       render
          (tool "todowrite"
             (completed
                [
                  ( "todos",
                    Message.Array
                      [
                        Message.Object
                          [ s "content" " "; s "status" "in_progress" ];
                        Message.Object
                          [ s "content" ""; s "status" "pending" ];
                        Message.Object
                          [ s "content" "x"; s "status" "bogus" ];
                      ] );
                ]))
     in
     contains out "[\u{2022}]" && contains out "[ ] x");
  check "execute error preview collapses to four lines"
    (contains
       (render
          (tool "execute"
             (completed
                ~metadata:(Some [ ("error", Message.Bool true) ])
                ~content:[ Message.ToolText { text = "l1\nl2\nl3\nl4\nl5" } ]
                [ s "code" "x" ])))
       "\u{21b3} l1\n     l2\n     l3\n     l4\u{2026}");
  check "patch applied empty type dropped, unknown type patched"
    (let out =
       render
          (tool "apply_patch"
             (completed
                ~metadata:
                  (Some
                     [
                       ( "applied",
                         Message.Array
                           [
                             Message.Object
                               [ s "type" ""; s "resource" "/a" ];
                             Message.Object
                               [ s "type" "move"; s "resource" "/b" ];
                           ] );
                     ])
                []))
     in
     contains out "Patched /b" && not (contains out "/a"));
  check "execute json lone surrogate and big numbers"
    (fst
       (Tui_screens.format_execute_output
          "{\"a\":\"\\ud800x\",\"b\":1e21,\"c\":12345678901234567890}")
     = Some
         "{\n  \"a\": \"\\ud800x\",\n  \"b\": 1e+21,\n  \"c\": \
          12345678901234567000\n}")

(* --- execute call URL fitting: userinfo space --- *)

let () =
  let exec_row url =
    String.concat "\n"
      (Tui_message.tool_part_lines ~color:false ~width:40
         (tool "execute"
            (completed
               ~metadata:
                 (Some
                    [
                      ( "toolCalls",
                        Message.Array
                          [
                            Message.Object
                              [
                                s "tool" "webfetch";
                                s "status" "completed";
                                ( "input",
                                  Message.Object [ s "url" url ] );
                              ];
                          ] );
                    ])
               [])))
  in
  let plain = exec_row "https://user@example.com/alpha/beta/gamma" in
  check "userinfo space shortens like plain userinfo"
    (exec_row "https://user name@example.com/alpha/beta/gamma" = plain
     && contains plain "https://\u{2026}@example.c\u{2026}]");
  check "userinfo tab collapses to space and shortens"
    (exec_row "https://user\tname@example.com/alpha/beta/gamma" = plain);
  check "host space still rejects shortening"
    (contains
       (exec_row "https://exa mple.com/alpha/beta/gamma")
       "[url=https://exa mple.com/");
  print_endline "par532 ok"
