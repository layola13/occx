(* par352: transcript/markdown/tool rescan vs opencode v2.6.6
   (native <markdown> conceal, CommonMark/GFM rules as in
   par324/par328/par332/par336/par340/par344/par348; original
   read as text only).  Tool rendering rescanned (cli-rs
   routes/session/tools + tui util/tool-display): no further
   gap found there.

   Gaps fixed:
   - Inline spans crossing a hard break: emphasis, code,
     link/image labels and strikethrough parse as one span
     across a backslash or two-space break (paragraph and
     list-item continuation), instead of each segment
     rendering literal markers.  A backslash inside a code
     span stays code content.
   - Newline entities (&NewLine; &#10; &#x0A; &#13;, and
     whitespace entities in a shown link destination)
     decode to a space, not a literal newline inside a
     rendered line (&Tab; stays a tab, par290).
   - List content indent: "-  foo" continues at indent 3
     and "-\tfoo" at 4, so a blank-separated line indented
     less is outside the item; five or more spaces after
     the marker make the first block indented code
     (verbatim), not a paragraph/heading/quote/list/task.
   - Setext underline after link reference definitions in
     the same paragraph chunk: "Foo" / "[bar]: /url" / "==="
     (or "---") is a heading plus the definition, not a
     literal "===" or a thematic break.
   - A link inside image alt text conceals like a link
     anywhere else ("![a [b](/u) c](/img)" -> "a b (/u) c"). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par352: " ^ name)

let md text = Tui_message.markdown_lines ~color:false ~width:80 text
let join = String.concat "\n"

(* --- inline spans crossing a hard break --- *)
let () =
  check "hardbreak emph backslash"
    (md "*foo\\\nbar* end" = [ "foo"; "bar end" ]);
  check "hardbreak emph spaces"
    (md "*foo  \nbar* end" = [ "foo"; "bar end" ]);
  check "hardbreak strong"
    (md "**foo\\\nbar** end" = [ "foo"; "bar end" ]);
  check "hardbreak link label"
    (md "[foo\\\nbar](/url) end" = [ "foo"; "bar (/url) end" ]);
  check "hardbreak link label spaces"
    (md "[foo  \nbar](/url) end" = [ "foo"; "bar (/url) end" ]);
  check "hardbreak image alt"
    (md "![foo\\\nbar](/img) end" = [ "foo"; "bar end" ]);
  check "hardbreak strike"
    (md "~~foo\\\nbar~~ end" = [ "foo"; "bar end" ]);
  check "hardbreak code span backslash kept"
    (md "`foo\\\nbar` end" = [ "foo\\ bar end" ]);
  check "hardbreak code span spaces"
    (md "`foo  \nbar` end" = [ "foo bar end" ]);
  check "hardbreak plain unchanged"
    (md "foo\\\nbar" = [ "foo"; "bar" ]);
  check "soft break emph unchanged"
    (md "*foo\nbar* end" = [ "foo bar end" ]);
  check "hardbreak in quote"
    (md "> *foo\\\n> bar* end" = [ "│ foo"; "│ bar end" ]);
  check "hardbreak in list item"
    (md "- *foo\\\n  bar* end" = [ "- foo"; "  bar end" ]);
  check "hardbreak link in list item"
    (md "- [foo\\\n  bar](/url)" = [ "- foo"; "  bar (/url)" ]);
  check "hardbreak code in list item"
    (md "- `foo\\\n  bar` end" = [ "- foo\\ bar end" ]);
  (* color mode: no SGR sequence spans the break *)
  let colored =
    Tui_message.markdown_lines ~color:true ~width:80 "*foo\\\nbar*"
  in
  check "hardbreak color lines" (List.length colored = 2);
  check "hardbreak color no raw newline"
    (List.for_all
       (fun l -> not (String.contains l '\n'))
       colored)

(* --- whitespace entities --- *)
let () =
  check "entity newline named, tab literal"
    (md "a&Tab;b&NewLine;c" = [ "a\tb c" ]);
  check "entity newline numeric, tab literal"
    (md "a&#10;b&#9;c&#x0A;d" = [ "a b\tc d" ]);
  check "entity cr numeric" (md "a&#13;b" = [ "a b" ]);
  check "entity copy unchanged" (md "a &copy; b" = [ "a © b" ]);
  check "entity nbsp unchanged"
    (md "a&nbsp;b" = [ "a\xc2\xa0b" ]);
  check "entity newline in dest"
    (md "[a](/url&#10;x)" = [ "a (/url x)" ]);
  check "entity tab in dest named"
    (md "[a](/url&Tab;x)" = [ "a (/url x)" ])

(* --- list content indent / code first block --- *)
let () =
  check "list 5sp code" (md "-     **foo**" = [ "- **foo**" ]);
  check "list 6sp code keeps extra indent"
    (md "-      **foo**" = [ "-  **foo**" ]);
  check "list 4sp para" (md "-    **foo**" = [ "- foo" ]);
  check "ordered 5sp code"
    (md "1.     **foo**" = [ "1. **foo**" ]);
  check "ordered wide 5sp code"
    (md "10.     **foo**" = [ "10. **foo**" ]);
  check "list 5sp heading is code"
    (md "-     # **head**" = [ "- # **head**" ]);
  check "list 5sp quote is code"
    (md "-     > **quoted**" = [ "- > **quoted**" ]);
  check "list 5sp nested list is code"
    (md "-     - **nested**" = [ "- - **nested**" ]);
  check "list 5sp task is code"
    (md "-     [ ] todo" = [ "- [ ] todo" ]);
  check "list 5sp code second line"
    (md "-     **foo**\n      **bar**"
     = [ "- **foo**"; "  **bar**" ]);
  check "list 5sp code blank separated"
    (join (md "-     **foo**\n\n      **bar**\n\npara")
     = "- **foo**\n\n  **bar**\n\npara");
  check "list 5sp code lazy outside"
    (md "-     **foo**\nlazy" = [ "- **foo**"; "lazy" ]);
  check "list 2sp blank cont inside"
    (join (md "-  foo\n\n   bar") = "- foo\n\n  bar");
  check "list 2sp blank cont outside"
    (join (md "-  foo\n\n  bar") = "- foo\n\nbar");
  check "list 4sp blank cont inside"
    (join (md "-    foo\n\n     bar") = "- foo\n\n  bar");
  check "list 4sp blank cont outside"
    (join (md "-    foo\n\n  bar") = "- foo\n\nbar");
  check "list tab blank cont inside"
    (join (md "-\tfoo\n\n    bar") = "- foo\n\n  bar");
  check "list tab blank cont outside"
    (join (md "-\tfoo\n\n  bar") = "- foo\n\nbar");
  check "ordered 4sp blank cont outside"
    (join (md "1.    foo\n\n   bar") = "1. foo\n\nbar");
  check "standard list unchanged"
    (join (md "- a\n\n  para2\n- b") = "- a\n\n  para2\n- b");
  check "standard nested unchanged"
    (md "- a\n  - b\n- c" = [ "- a"; "  - b"; "- c" ]);
  check "task unchanged"
    (md "- [ ] todo\n- [x] done" = [ "- [ ] todo"; "- [x] done" ])

(* --- setext after reference definitions --- *)
let () =
  check "setext ref equals"
    (join (md "Foo\n[bar]: /url\n===") = "Foo\n[bar]: /url");
  check "setext ref dashes not hr"
    (join (md "Foo\n[bar]: /url\n---") = "Foo\n[bar]: /url");
  check "setext two refs order"
    (join (md "Foo\n[a]: /1\n[b]: /2\n===")
     = "Foo\n[a]: /1\n[b]: /2");
  check "setext ref title continuation"
    (join (md "Foo\n[bar]: /url\n  \"title\"\n===")
     = "Foo\n[bar]: /url\n  \"title\"");
  check "setext ref in quote"
    (join (md "> Foo\n> [bar]: /url\n> ===")
     = "│ Foo\n│ [bar]: /url");
  check "ref only then equals literal"
    (join (md "[bar]: /url\n===") = "[bar]: /url\n===");
  check "para ref blank equals literal"
    (join (md "Foo\n[bar]: /url\n\n===")
     = "Foo\n[bar]: /url\n\n===");
  check "para ref more unchanged"
    (join (md "Foo\n[bar]: /url\nmore")
     = "Foo\n[bar]: /url\nmore");
  check "setext plain unchanged" (md "Foo\n===" = [ "Foo" ]);
  check "footnote then equals literal"
    (join (md "Foo\n[^1]: note\n===")
     = "Foo\n[^1]: note\n===")

(* --- link inside image alt --- *)
let () =
  check "image alt link"
    (md "![a [b](/u) c](/img) end" = [ "a b (/u) c end" ]);
  check "image alt reference link"
    (join (md "![a [b][r] c](/img)\n\n[r]: /u")
     = "a b c\n\n[r]: /u");
  check "image alt bare bracket literal"
    (md "![a [b] c](/img)" = [ "a [b] c" ]);
  check "image alt collapsed reference"
    (join (md "![a [b][] c](/img)\n\n[b]: /u")
     = "a b c\n\n[b]: /u");
  check "image alt emph code unchanged"
    (md "![*a* `b` **c**](/img)" = [ "a b c" ]);
  check "image in link label unchanged"
    (md "[![alt](/i.png)](/url)" = [ "alt (/url)" ])

let () = print_endline "test_par352 ok"
