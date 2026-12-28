(* par332: transcript/markdown/tool rescan vs opencode v2.6.6 TS
   TUI (routes/session/{index,message-parts,group-view}.tsx native
   <markdown> conceal, i.e. CommonMark/GFM block+inline rules as
   in par324/par328; read as text only).

   Gaps fixed:
   - Tab indent: a tab in the leading whitespace run advances to
     the next multiple-of-4 column, so "\tcode", " \t# head" and
     "\t- item" are indented code blocks (not paragraph/heading/
     list), and a tab-indented fence neither opens nor closes.
   - Emphasis flanking (CommonMark rules 1-8): _a_b_ emphasizes
     "a_b" (the middle '_' neither opens nor closes), __a__b and
     *a!*b stay literal, while **a**b and (_a_) still emphasize.
   - Link labels: brackets inside a label are literal text, so
     [[a]](/url) shows "[a] (/url)", also under emphasis in the
     label; a bare [a] outside a link still conceals (par54).
   - List block content: a loose item's second paragraph and
     indented quote/fence/table/heading/code under an item render
     in the column right of the marker, and an item whose text
     opens a block ("- # head", "- > quote") renders that block;
     tight items, nested items and task items are unchanged.
   - Plain <text> columns keep leading indentation: the user
     prompt (FindText), todo content and question/answer rows. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par332: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"
let str k v = (k, Message.String v)

let md text =
  Tui_message.markdown_lines ~color:false ~width:80 text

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

let completed ?metadata ?(content = []) input =
  Message.Completed { input; content; metadata }

(* --- tab indent is indented code --- *)
let () =
  check "tab code" (md "\tcode line" = [ "code line" ]);
  check "space tab code" (md " \tcode line" = [ "code line" ]);
  check "two space tab code" (md "  \tfoo" = [ "foo" ]);
  check "tab heading is code" (md "\t# head" = [ "# head" ]);
  check "tab list is code" (md "\t- item" = [ "- item" ]);
  check "tab fence is code"
    (md "\t```\ncode" = [ "```"; "code" ]);
  check "tab does not close fence"
    (md "```\ncode\n\t```\nmore" = [ "code"; "    ```"; "more" ]);
  check "para tab continuation joins" (md "foo\n\tbar" = [ "foo bar" ]);
  check "three space heading still heading" (md "   # head" = [ "head" ])

(* --- emphasis flanking --- *)
let () =
  check "underscore inner word" (md "_a_b_" = [ "a_b" ]);
  check "underscore strong intraword literal" (md "__a__b" = [ "__a__b" ]);
  check "asterisk punct close literal" (md "*a!*b" = [ "*a!*b" ]);
  check "asterisk strong intraword" (md "**a**b" = [ "ab" ]);
  check "underscore in parens" (md "(_a_)" = [ "(a)" ]);
  check "underscore before punct" (md "_a_." = [ "a." ]);
  check "intraword underscore literal" (md "foo_bar_baz" = [ "foo_bar_baz" ]);
  check "asterisk intraword" (md "a*b*c" = [ "abc" ]);
  check "nested emphasis still" (md "*a **b** c*" = [ "a b c" ])

(* --- link label brackets are literal --- *)
let () =
  check "nested bracket label" (md "[[a]](/url)" = [ "[a] (/url)" ]);
  check "bracket under emphasis in label"
    (md "[*a [b] c*](/url)" = [ "a [b] c (/url)" ]);
  check "image alt brackets" (md "![a [b] c](/img)" = [ "a [b] c" ]);
  check "bare shortcut still conceals" (md "see [p] now" = [ "see p now" ]);
  check "plain link still" (md "[docs](/url)" = [ "docs (/url)" ])

(* --- list block content --- *)
let () =
  check "loose second paragraph"
    (md "- a\n\n  b\n\n- c" = [ "- a"; ""; "  b"; ""; "- c" ]);
  check "indented quote in item"
    (md "- a\n  > quoted" = [ "- a"; "  \xe2\x94\x82 quoted" ]);
  check "indented fence in item"
    (md "- a\n\n  ```\n  code\n  ```" = [ "- a"; ""; "  code" ]);
  check "heading in item" (md "- # head" = [ "- head" ]);
  check "quote in item"
    (md "- > quoted" = [ "- \xe2\x94\x82 quoted" ]);
  check "table in item"
    (match md "- item\n\n  | a |\n  | - |\n  | b |" with
     | "- item" :: "" :: border :: _ ->
         contains border "\xe2\x94\x8c" && String.length border > 4
         && String.sub border 0 2 = "  "
     | _ -> false);
  check "tight nested unchanged"
    (md "- a\n  - b\n  - c\n- d" = [ "- a"; "  - b"; "  - c"; "- d" ]);
  check "tight continuation unchanged"
    (md "- first line\nsecond line\n- next"
     = [ "- first line second line"; "- next" ]);
  check "blank between items unchanged"
    (md "- a\n\n- b" = [ "- a"; ""; "- b" ]);
  check "task unchanged"
    (md "- [ ] todo\n- [x] done" = [ "- [ ] todo"; "- [x] done" ]);
  check "ordered loose"
    (md "1. a\n\n   b\n\n2. c" = [ "1. a"; ""; "   b"; ""; "2. c" ]);
  check "hard break in item continuation"
    (md "- a  \n  b" = [ "- a"; "  b" ])

(* --- plain text columns keep leading indentation --- *)
let () =
  let user =
    Tui_message.user_lines ~color:false ~width:40
      (Message.user "    indented prompt")
  in
  check "user prompt indent kept"
    (contains (join user) "    indented prompt");
  let todos =
    Tui_message.tool_part_lines ~color:false ~width:40
      (tool "todowrite"
         (completed
            [
              ( "todos",
                Message.Array
                  [
                    Message.Object
                      [
                        str "content" "  indented todo";
                        str "status" "pending";
                      ];
                  ] );
            ]))
  in
  check "todo indent kept" (contains (join todos) "  indented todo");
  let questions =
    Tui_message.tool_part_lines ~color:false ~width:40
      (tool "question"
         (completed
            ~metadata:
              [
                ( "answers",
                  Message.Array
                    [ Message.Array [ Message.String "  indented answer" ] ]
                );
              ]
            [
              ( "questions",
                Message.Array
                  [
                    Message.Object
                      [ str "question" "  indented question" ];
                  ] );
            ]))
  in
  check "question indent kept"
    (contains (join questions) "  indented question");
  check "answer indent kept"
    (contains (join questions) "  indented answer")

let () = print_endline "par332 ok"
