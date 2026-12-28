(* par340: transcript/markdown rescan vs opencode v2.6.6
   (native <markdown> conceal, CommonMark/GFM rules as in
   par324/par328/par332/par336; original read as text only).

   Gaps fixed:
   - Footnote multi-paragraph continuation: indented (>= 4)
     lines after a [^label]: definition, including further
     paragraphs after blank lines, belong to the footnote and
     stay verbatim with it, instead of the first being reflowed
     as a paragraph (markdown parsed, indent dropped) and a
     later one stripped as indented code.  An unindented line
     still ends the footnote.
   - Link-in-link precedence: a link label holding an inline
     or full/collapsed-reference link, a link whose label is an
     image, or an autolink is not itself a link -- the inner
     link wins and the outer brackets are literal.  An image in
     a label and a bare [bracket] in a label still link.
   - Emphasis is the CommonMark delimiter-stack algorithm:
     ***a** b*, **a *b***, ***a* b**, *a **b***, ****a**** and
     *a *b* c* nest instead of leaving stray markers, and a
     delimiter inside a code span, raw HTML attribute or link
     label never closes emphasis outside it (a '*' before a
     link whose label ends in '*' stays literal).
   - Inline raw HTML in a link label: brackets inside a tag
     attribute are literal, so [foo <bar attr="](baz)">](/uri)
     labels the whole tag.  A ')' inside a quoted link title or
     an angle destination does not end the link, and a title
     must be whitespace-separated from an angle destination. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par340: " ^ name)

let md text = Tui_message.markdown_lines ~color:false ~width:80 text
let join = String.concat "\n"

(* --- footnote continuation --- *)
let () =
  check "footnote continuation no blank verbatim"
    (join
       (md
          "text[^1]\n\n[^1]: first **bold**\n    continuation **bold**\n\nnext para")
     = "text^1\n\n[^1]: first **bold**\n    continuation **bold**\n\nnext para");
  check "footnote multi-paragraph verbatim"
    (join
       (md
          "text[^1]\n\n[^1]: first\n\n    second **bold** para\n\n    third para\n\nafter")
     = "text^1\n\n[^1]: first\n\n    second **bold** para\n\n    third para\n\nafter");
  check "footnote list continuation verbatim"
    (join (md "[^1]: first\n\n    - item **bold**\n    - two\n\nafter")
     = "[^1]: first\n\n    - item **bold**\n    - two\n\nafter");
  check "unindented line ends footnote"
    (join (md "[^1]: first\n\n    second\n\nunindented **bold**")
     = "[^1]: first\n\n    second\n\nunindented bold");
  check "trailing blank not swallowed"
    (join (md "[^1]: first\n\n    second\n\n\n\nafter **bold**")
     = "[^1]: first\n\n    second\n\n\n\nafter bold")

(* --- link-in-link precedence --- *)
let () =
  check "inner inline link wins"
    (md "[a [b](/inner) c](/outer)" = [ "[a b (/inner) c](/outer)" ]);
  check "inner link whole label"
    (md "[[a](/inner)](/outer)" = [ "[a (/inner)](/outer)" ]);
  check "inner reference link wins"
    (join (md "[a [b][r] c](/outer)\n\n[r]: /ref")
     = "[a b c](/outer)\n\n[r]: /ref");
  check "inner collapsed reference wins"
    (md "[a [b][] c](/outer)" = [ "[a b c](/outer)" ]);
  check "image-link in label wins"
    (md "[a [![alt](/i)](/inner) c](/outer)"
     = [ "[a alt (/inner) c](/outer)" ]);
  check "link under emphasis in label wins"
    (md "[a *[b](/inner)* c](/outer)" = [ "[a b (/inner) c](/outer)" ]);
  check "autolink in label wins"
    (md "[a <https://e.x> b](/url)" = [ "[a https://e.x b](/url)" ]);
  check "image in label still links"
    (md "[![alt](/img)](/url)" = [ "alt (/url)" ]);
  check "bare bracket in label still links"
    (md "[a [b] c](/outer) [[a]](/url)"
     = [ "a [b] c (/outer) [a] (/url)" ]);
  check "link in code span in label still links"
    (md "[a `[b](/inner)` c](/outer)"
     = [ "a [b](/inner) c (/outer)" ]);
  check "link in html attr in label still links"
    (md "[a <span title=\"[b](/inner)\">x</span> c](/outer)"
     = [ "a <span title=\"[b](/inner)\">x</span> c (/outer)" ])

(* --- emphasis delimiter stack --- *)
let () =
  check "triple opener strong then em close"
    (md "***a** b*" = [ "a b" ]);
  check "strong around em triple close" (md "**a *b***" = [ "a b" ]);
  check "triple opener em then strong close"
    (md "***a* b**" = [ "a b" ]);
  check "em around strong triple close" (md "*a **b***" = [ "a b" ]);
  check "quadruple strong" (md "****a**** ____a____" = [ "a a" ]);
  check "nested em" (md "*a *b* c*" = [ "a b c" ]);
  check "nested strong" (md "**a **b** c**" = [ "a b c" ]);
  check "triple both" (md "***a*** ___a___" = [ "a a" ]);
  check "underscore runs" (md "___a__ b_ __a _b___" = [ "a b a b" ]);
  check "rule of three literal markers kept"
    (md "*a**b* **a*b**" = [ "a**b a*b" ]);
  check "flanking unchanged"
    (md "_a_b_ __a__b *a!*b **a**b (_a_) a_b_c"
     = [ "a_b __a__b *a!*b ab (a) a_b_c" ]);
  check "delimiter in code span does not close"
    (md "*a `*` b* **a `**` b**" = [ "a * b a ** b" ]);
  check "delimiter in html attr does not close"
    (md "*a <span title=\"*\"> b*" = [ "a <span title=\"*\"> b" ]);
  check "emphasis across link"
    (md "*a [b](/url) c* **[a](/url)**" = [ "a b (/url) c a (/url)" ]);
  check "link beats emphasis into label"
    (md "*[a*](/url) **[a**](/url)" = [ "*a* (/url) **a** (/url)" ]);
  check "emphasis markers in label literal"
    (md "[*a](/url)* [**a](/url)**"
     = [ "*a (/url)* **a (/url)**" ]);
  check "strike closer in code span does not close"
    (md "~~a `~~` b~~" = [ "a ~~ b" ])

(* --- raw HTML / destination edges --- *)
let () =
  check "html attr bracket in label"
    (md "[foo <bar attr=\"](baz)\">](/uri) end"
     = [ "foo <bar attr=\"](baz)\"> (/uri) end" ]);
  check "paren in quoted title"
    (md "[a](/url \"title )\")" = [ "a (/url)" ]);
  check "paren in angle destination"
    (md "[b](</url)foo>)" = [ "b (/url)foo)" ]);
  check "balanced paren destination"
    (md "[c](/url_(foo))" = [ "c (/url_(foo))" ]);
  (* not a link (title must be whitespace-separated from an
     angle destination); the bracket conceals as a shortcut,
     as elsewhere in this model *)
  check "title needs whitespace after angle destination"
    (md "[a](</url>\"t\")" = [ "a(</url>\"t\")" ]);
  check "raw html verbatim unchanged"
    (md "a <span title=\"x>y **z**\">b</span> **c**"
     = [ "a <span title=\"x>y **z**\">b</span> c" ]);
  check "source mode keeps markers"
    (Tui_message.markdown_lines ~color:false
       ~mode:Tui_message.Source ~width:80 "***a** b* [x](/url)"
     = [ "***a** b* [x](/url)" ])

let () = print_endline "test_par340 ok"
