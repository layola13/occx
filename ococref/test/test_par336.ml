(* par336: transcript/markdown/tool rescan vs opencode v2.6.6
   (native <markdown> conceal, CommonMark/GFM rules as in
   par324/par328/par332; original read as text only).

   Gaps fixed:
   - Media in a link label: [![alt](/img)](/url) conceals to
     "alt (/url)" (inline, full-reference and shortcut image
     forms, also under emphasis in the label); a plain link in
     a label stays literal as before.
   - Inline raw HTML terminators/validation: a '>' inside a
     processing instruction or CDATA does not end it (markdown
     before '?>' / ']]>' stays verbatim), abrupt comment
     closers <!--> and <!---> end the comment, and forms that
     are not raw HTML at all (lowercase declaration, closing
     tag with attributes, malformed attribute, comment text
     holding '--') are literal text whose markdown parses.
   - Link reference definitions are validated and verbatim:
     a title on the next line (or the destination on the next
     line after a bare [label]:) is part of the definition,
     markdown inside a same-line or next-line title is not
     parsed, a footnote definition line is verbatim whole,
     and a lookalike with junk after the destination/title
     is paragraph text again. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par336: " ^ name)

let md text = Tui_message.markdown_lines ~color:false ~width:80 text
let join = String.concat "\n"

(* --- image inside a link label --- *)
let () =
  check "nested image link"
    (md "[![alt](/img.png)](/url)" = [ "alt (/url)" ]);
  check "image with text in label"
    (md "[see ![alt](/i.png) here](/url)"
     = [ "see alt here (/url)" ]);
  (* image reference keeps its [label] suffix, as par54 *)
  check "reference image in label"
    (join (md "[![alt][i]](/url)\n\n[i]: /img.png")
     = "alt[i] (/url)\n\n[i]: /img.png");
  check "shortcut image in label"
    (md "[![alt]](/url)" = [ "alt (/url)" ]);
  check "image under emphasis in label"
    (md "[*![alt](/i.png)*](/url)" = [ "alt (/url)" ]);
  check "plain image unchanged"
    (md "![alt](/i.png) end" = [ "alt end" ])

(* --- inline raw HTML --- *)
let () =
  check "pi gt verbatim"
    (md "a <?php if (a>b) **x** ?> **bold**"
     = [ "a <?php if (a>b) **x** ?> bold" ]);
  check "cdata gt verbatim"
    (md "a <![CDATA[x>y **z**]]> **bold**"
     = [ "a <![CDATA[x>y **z**]]> bold" ]);
  check "comment abrupt close"
    (md "a <!--> **x** --> **y**" = [ "a <!--> x --> y" ]);
  check "comment abrupt close 2"
    (md "a <!---> **x**" = [ "a <!---> x" ]);
  check "comment with double hyphen parses"
    (md "a <!-- x -- **y** --> b" = [ "a <!-- x -- y --> b" ]);
  check "lowercase declaration parses"
    (md "a <!doctype **x**> b" = [ "a <!doctype x> b" ]);
  check "uppercase declaration verbatim"
    (md "a <!DOCTYPE **x**> **y**" = [ "a <!DOCTYPE **x**> y" ]);
  check "closing tag with attrs parses"
    (md "a </span class=\"**x**\"> b"
     = [ "a </span class=\"x\"> b" ]);
  check "malformed attribute parses"
    (md "a <span class=>**x**</span> b"
     = [ "a <span class=>x</span> b" ]);
  check "valid tag attr verbatim"
    (md "a <span title=\"**x**\">b</span> **y**"
     = [ "a <span title=\"**x**\">b</span> y" ]);
  check "unquoted attr and self closing"
    (md "a <img src=/x.png> b <br/> c"
     = [ "a <img src=/x.png> b <br/> c" ]);
  check "custom element tag"
    (md "a <my-el data-x='1'>b</my-el> c"
     = [ "a <my-el data-x='1'>b</my-el> c" ])

(* --- link reference / footnote definitions --- *)
let () =
  check "title next line verbatim"
    (join (md "[foo]: /url\n  \"**title**\"\n\n[foo]")
     = "[foo]: /url\n  \"**title**\"\n\nfoo");
  check "destination next line verbatim"
    (join (md "[foo]:\n  /url \"**title**\"\n\n[foo]")
     = "[foo]:\n  /url \"**title**\"\n\nfoo");
  check "same line title verbatim"
    (md "[foo]: /url \"**title**\"" = [ "[foo]: /url \"**title**\"" ]);
  check "angle destination title verbatim"
    (md "[foo]: </url with space> '**t**'"
     = [ "[foo]: </url with space> '**t**'" ]);
  check "footnote definition verbatim"
    (join (md "text[^1]\n\n[^1]: note **bold** text")
     = "text^1\n\n[^1]: note **bold** text");
  check "junk after destination is paragraph"
    (md "[foo]: /url junk **bold**" = [ "foo: /url junk bold" ]);
  check "junk after title is paragraph"
    (md "[foo]: /url \"title\" junk **bold**"
     = [ "foo: /url \"title\" junk bold" ]);
  check "definition interrupts paragraph"
    (join (md "para text\n[foo]: /url\nmore **bold**")
     = "para text\n[foo]: /url\nmore bold");
  check "title line not swallowed when not a title"
    (join (md "[foo]: /url\n**bold** line")
     = "[foo]: /url\nbold line");
  check "reference forms unchanged"
    (join
       (md "See [the plan][p] and [p][] and [p].\n\n[p]: https://e.x/plan \"T\"")
     = "See the plan and p and p.\n\n[p]: https://e.x/plan \"T\"")

let () = print_endline "test_par336 ok"
