(* par344: transcript/markdown rescan vs opencode v2.6.6
   (native <markdown> conceal, CommonMark/GFM rules as in
   par324/par328/par332/par336/par340; original read as text
   only).

   Gaps fixed:
   - Container dedent: a line explicitly marked for the outer
     container after a nested container block is a new block at
     the outer level, not a lazy continuation of the nested
     paragraph.  "> > nested" / "> outer" put "outer" in the
     outer quote (also after a nested heading/fence, and at
     triple depth), "- > quoted" / an indented "para" puts it
     in the item after the quote, and a nested list's indented
     continuation does not swallow the following base-level
     line.  A truly lazy line (no marker) still joins, a plain
     list in a quote keeps its lazy item continuation, blank
     separation is preserved, and fence content never splits.
   - Link destination decoding: backslash escapes of
     punctuation and entity references decode in the rendered
     destination ([/url\)x], [/url?x=1&amp;y=2], [/&copy;]);
     unknown entities stay literal and source mode keeps the
     raw inside text. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par344: " ^ name)

let md text = Tui_message.markdown_lines ~color:false ~width:80 text

(* --- blockquote dedent --- *)
let () =
  check "nested quote dedent"
    (md "> > nested\n> outer" = [ "│ │ nested"; "│ outer" ]);
  check "nested quote lazy still joins"
    (md "> > nested\nlazy" = [ "│ │ nested lazy" ]);
  check "triple quote dedent"
    (md "> > > deep\n> > mid\n> outer"
     = [ "│ │ │ deep"; "│ │ mid"; "│ outer" ]);
  check "nested heading dedent"
    (md "> > # head\n> para" = [ "│ │ head"; "│ para" ]);
  check "nested fence dedent"
    (md "> > ```\n> > code\n> > ```\n> para"
     = [ "│ │ code"; "│ para" ]);
  check "outer nested outer"
    (md "> outer\n> > nested\n> more"
     = [ "│ outer"; "│ │ nested"; "│ more" ]);
  check "quote blank separation preserved"
    (md "> > nested\n>\n> outer"
     = [ "│ │ nested"; "│ "; "│ outer" ]);
  check "plain list in quote lazy item continuation"
    (md "> - a\n> para" = [ "│ - a para" ]);
  check "list container in quote dedent"
    (md "> - > q\n> para" = [ "│ - │ q"; "│ para" ]);
  check "nested list in quote dedent"
    (md "> - - inner\n> outer" = [ "│ - - inner"; "│ outer" ]);
  check "nested then outer list item"
    (md "> > nested\n> - item\n> para"
     = [ "│ │ nested"; "│ - item para" ])

(* --- list item dedent --- *)
let () =
  check "list quote dedent"
    (md "- > quoted\n  para\n- b"
     = [ "- │ quoted"; "  para"; "- b" ]);
  check "list quote continuation then dedent"
    (md "- > quoted\n  > more\n  para"
     = [ "- │ quoted more"; "  para" ]);
  check "list nested quote dedent"
    (md "- > > deep\n  > mid\n  para"
     = [ "- │ │ deep"; "  │ mid"; "  para" ]);
  check "list nested list dedent"
    (md "- - inner\n  outer" = [ "- - inner"; "  outer" ]);
  check "nested list indented continuation then dedent"
    (md "- a\n  - inner\n    cont\n  outer"
     = [ "- a"; "  - inner cont"; "  outer" ]);
  check "list quote indented continuation then dedent"
    (md "- > quoted\n    cont\n  para"
     = [ "- │ quoted cont"; "  para" ]);
  check "plain item continuation unchanged"
    (md "- a\n  continuation" = [ "- a continuation" ]);
  check "fence content never splits"
    (md "- ```\n  > code\n  para\n  ```"
     = [ "- > code"; "  para" ]);
  check "nested blank separation preserved"
    (md "- - inner\n\n  outer"
     = [ "- - inner"; ""; "  outer" ])

(* --- link destination decoding --- *)
let () =
  check "escaped paren destination"
    (md "[a](/url\\)x)" = [ "a (/url)x)" ]);
  check "angle destination escaped gt"
    (md "[c](</foo\\>bar>)" = [ "c (/foo>bar)" ]);
  check "entity in destination"
    (md "[d](/url?x=1&amp;y=2) [e](/&copy;) [g](/&#35;x)"
     = [ "d (/url?x=1&y=2) e (/©) g (/#x)" ]);
  check "escaped punctuation destination"
    (md "[f](/a\\*b)" = [ "f (/a*b)" ]);
  check "unknown entity destination literal"
    (md "[h](/&unknown;)" = [ "h (/&unknown;)" ]);
  check "source mode keeps raw destination"
    (Tui_message.markdown_lines ~color:false
       ~mode:Tui_message.Source ~width:80 "[a](/url\\)x&amp;y)"
     = [ "[a](/url\\)x&amp;y)" ]);
  check "plain link unchanged"
    (md "[a](/url \"title\") ![alt](/img)"
     = [ "a (/url) alt" ])

let () = print_endline "test_par344 ok"
