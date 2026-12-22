(* par348: transcript/markdown rescan vs opencode v2.6.6
   (native <markdown> conceal, CommonMark/GFM rules as in
   par324/par328/par332/par336/par340/par344; original read as
   text only).

   Gaps fixed:
   - CR line endings: a lone \r is a line ending like \n and
     \r\n, in paragraphs, headings, lists, quotes and fences,
     instead of embedded content in one line.
   - Lazy continuation: an unmarked line joins a blockquote or
     list item only while a paragraph is open inside it.  After
     a heading, fence, rule, indented code, HTML block, table,
     reference/footnote definition, setext heading or empty
     item it is outside the container; an unindented line is
     likewise not fence content of a list item.
   - Nested ordered list: an item not starting at 1 after an
     item paragraph is paragraph text, and the following
     base-level line continues that paragraph instead of
     dedenting out of a nested list that never opened.
   - A trailing backslash at the end of the text is literal;
     only one before a newline is the hard-break marker.
   - A lone "-" under a paragraph is its setext underline, not
     an empty bullet item (empty items cannot interrupt a
     paragraph), also inside a quote. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par348: " ^ name)

let md text = Tui_message.markdown_lines ~color:false ~width:80 text

(* --- CR line endings --- *)
let () =
  check "cr paragraph" (md "a\rb" = [ "a b" ]);
  check "cr blank" (md "a\r\rb" = [ "a"; ""; "b" ]);
  check "cr heading" (md "# h\rb" = [ "h"; "b" ]);
  check "cr list" (md "- a\r- b" = [ "- a"; "- b" ]);
  check "cr quote" (md "> a\r> b" = [ "│ a b" ]);
  check "cr fence" (md "```\rx\r```" = [ "x" ]);
  check "cr hard break" (md "foo\\\rbar" = [ "foo"; "bar" ]);
  check "crlf unchanged" (md "a\r\nb" = [ "a b" ])

(* --- lazy continuation only into an open paragraph --- *)
let () =
  check "quote para lazy joins" (md "> para\nlazy" = [ "│ para lazy" ]);
  check "quote list para lazy joins"
    (md "> - a\nlazy" = [ "│ - a lazy" ]);
  check "quote nested para lazy joins"
    (md "> > nested\nlazy" = [ "│ │ nested lazy" ]);
  check "quote heading lazy outside"
    (md "> # h\nlazy" = [ "│ h"; "lazy" ]);
  check "quote nested heading lazy outside"
    (md "> > # h\nlazy" = [ "│ │ h"; "lazy" ]);
  check "quote nested heading outer para"
    (md "> > # h\n> lazy" = [ "│ │ h"; "│ lazy" ]);
  check "quote fence lazy outside"
    (md "> ```\n> x\n> ```\nlazy" = [ "│ x"; "lazy" ]);
  check "quote unclosed fence lazy outside"
    (md "> ```\n> x\nlazy" = [ "│ x"; "lazy" ]);
  check "quote setext lazy outside"
    (md "> Foo\n> ---\nlazy" = [ "│ Foo"; "lazy" ]);
  check "quote code lazy outside"
    (md ">     code\nlazy" = [ "│ code"; "lazy" ]);
  check "quote html lazy outside"
    (md "> <div>\nlazy" = [ "│ <div>"; "lazy" ]);
  check "quote refdef lazy outside"
    (md "> [foo]: /url\nlazy" = [ "│ [foo]: /url"; "lazy" ]);
  check "quote footnote lazy outside"
    (md "> [^x]: note\nlazy" = [ "│ [^x]: note"; "lazy" ]);
  check "quote empty item lazy outside"
    (md "> -\nlazy" = [ "│ - "; "lazy" ]);
  check "list quote para lazy joins"
    (md "- > q\nlazy" = [ "- │ q lazy" ]);
  check "list quote heading lazy outside"
    (md "- > # h\nlazy" = [ "- │ h"; "lazy" ]);
  check "list fence unindented outside"
    (md "- ```\n  x\nlazy" = [ "- x"; "lazy" ])

(* --- nested ordered list that never opened --- *)
let () =
  check "nested ol3 is item paragraph"
    (md "- a\n  3. b\n  4. c" = [ "- a 3. b 4. c" ]);
  check "nested ol3 outer continues paragraph"
    (md "- a\n  3. b\n  outer" = [ "- a 3. b outer" ]);
  check "nested ol1 still dedents"
    (md "- a\n  1. b\n  outer" = [ "- a"; "  1. b"; "  outer" ]);
  check "nested bullet still dedents"
    (md "- a\n  - b\n  outer" = [ "- a"; "  - b"; "  outer" ]);
  check "nested ol3 after blank is a list"
    (md "- a\n\n  3. b\n  4. c"
     = [ "- a"; ""; "  3. b"; "  4. c" ])

(* --- trailing backslash --- *)
let () =
  check "backslash at eof literal" (md "foo\\" = [ "foo\\" ]);
  check "backslash at eof multi-line"
    (md "foo\nbar\\" = [ "foo bar\\" ]);
  check "backslash before blank concealed"
    (md "foo\\\n\nbar" = [ "foo"; ""; "bar" ]);
  check "hard break unchanged" (md "foo\\\nbar" = [ "foo"; "bar" ]);
  check "backslash quote at eof" (md "> foo\\" = [ "│ foo\\" ]);
  check "backslash quote before blank"
    (md "> foo\\\n\nbar" = [ "│ foo"; ""; "bar" ]);
  check "backslash list block at eof"
    (md "- a\n\n  para\\" = [ "- a"; ""; "  para\\" ])

(* --- lone dash setext --- *)
let () =
  check "lone dash setext then para"
    (md "Foo\n-\nbar" = [ "Foo"; "bar" ]);
  check "lone dash setext in quote"
    (md "> Foo\n> -\n> bar" = [ "│ Foo"; "│ bar" ]);
  check "empty star still paragraph text"
    (md "foo\n*\nbar" = [ "foo * bar" ]);
  check "empty bullet after blank still item"
    (md "Foo\n\n-\nbar" = [ "Foo"; ""; "- bar" ])

let () = print_endline "test_par348 ok"
