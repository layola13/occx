(* par416: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts}.tsx <markdown
   conceal> over the CommonMark/GFM engine OpenTUI ships, as
   par372 established; original read as text only, never
   compiled or run).  Avoids par412's email-autolink domain dot
   and earlier batches; probes were CommonMark/GFM boundaries
   (code span/entity/emphasis/link/reference/autolink forms,
   list/quote/fence/table/html-block interruption and nesting,
   task items, hard/soft breaks) plus tool summary entries.

   Gaps fixed:
   - A whitespace-only full-reference label is not a reference:
     "[a][ ]" rendered just "a", swallowing the second bracket.
     A link label must hold a non-whitespace character, so it
     is a shortcut plus a literal "[ ]" (the image form already
     showed "a[ ]"); the collapsed "[a][]" stays a reference.
   - A bare URL autolink swallowed a following code span:
     "www.example.com/`code`end" link-styled the whole run
     verbatim.  Code spans are atoms with precedence over the
     autolink extension, so the link stops at the backtick and
     the span renders as code; an unmatched backtick stays in
     the URL.
   - An angle-bracket link destination may not contain a line
     ending, but paragraph/list soft-break joining turned it
     into a typed space first: "[a](</url\nwith>)" linked to
     "/url with".  Soft breaks now join with a sentinel the
     inline parser treats as whitespace everywhere except
     inside an angle destination (and the inline definition
     lookalike), and renderers turn it back into a space, so
     the same text on one line still links.

   Rescanned without a further provable gap: emphasis
   flanking/rule-of-three, entities (numeric replacement,
   unknown names), backslash escapes, link destination/title
   forms, reference/footnote definitions verbatim, bare
   autolink domain/trailing-punctuation rules, strikethrough,
   raw HTML inline/blocks (types 1/2/6/7 interruption), ATX/
   setext, thematic-break vs list precedence ("- ---" is a
   rule, "- ***" a list item holding one), list interruption
   (empty item, ordered start), loose/tight and nested lists,
   task markers, blockquote lazy continuation, fence
   indent/close/info rules, indented code, GFM tables
   (alignment, escaped/code pipes, cell count mismatch),
   hard/soft breaks, and generic/execute primitive summaries
   (Object.entries order via Json.js_entries). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par416: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let strip_ansi s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '\027' then (
        let rec stop j =
          if j >= n then n
          else if s.[j] >= '@' && s.[j] <= '~' then j + 1
          else stop (j + 1)
        in
        go (stop (i + 2)))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let md ?(width = 80) text =
  Tui_message.text_part_lines ~color:false ~width text
  |> List.map strip_ansi |> String.concat "\n"

let md_color text =
  Tui_message.text_part_lines ~color:true ~width:80 text
  |> String.concat "\n"

(* --- whitespace-only full-reference label --- *)
let () =
  check "space label literal" (md "[a][ ]" = "   a[ ]");
  check "spaces label literal" (contains (md "[a][  ] x") "a[ ] x");
  check "tab label literal" (md "[a][\t]" = "   a[\t]");
  check "image space label unchanged" (md "![a][ ]" = "   a[ ]");
  check "collapsed reference unchanged" (md "[a][]" = "   a");
  check "full reference unchanged" (md "[a][b]" = "   a");
  (* par424: empty link text with a full-reference label is a
     reference, concealing like "[a][b]" above *)
  check "empty label full reference" (md "[][b]" = "   ")

(* --- bare autolink stops at a matched code span --- *)
let () =
  let colored = md_color "www.example.com/`code`end" in
  check "link stops at backtick"
    (contains colored "mwww.example.com/\027[0m");
  check "code span renders as code"
    (contains colored "38;2;127;216;143mcode\027[0m");
  check "visible text kept"
    (md "www.example.com/`code`end" = "   www.example.com/codeend");
  let colored = md_color "see https://example.com/`x` end" in
  check "scheme link stops at backtick"
    (contains colored "mhttps://example.com/\027[0m");
  check "unmatched backtick stays in url"
    (contains (md_color "www.example.com/`code end")
       "mwww.example.com/`code\027[0m");
  check "plain bare url unchanged"
    (contains (md_color "www.example.com/path")
       "mwww.example.com/path\027[0m")

(* --- angle destination may not span a soft break --- *)
let () =
  check "angle dest soft break not a link"
    (md "[a](</url\nwith>)" = "   a(</url with>)");
  check "angle dest typed space still links"
    (md "[a](</url with>)" = "   a (/url with)");
  check "angle dest in list soft break not a link"
    (md "- [a](</url\n  with>)" = "   - a(</url with>)");
  check "angle dest in quote soft break not a link"
    (md "> [a](</url\n> with>)" = "   \226\148\130 a(</url with>)");
  check "bare dest title soft break still links"
    (md "[a](/url\n\"title\")" = "   a (/url)");
  check "dest after soft break still links"
    (md "[a](\n/url)" = "   a (/url)");
  check "label soft break still links"
    (md "[a\nb](/url)" = "   a b (/url)");
  check "code span soft break still space"
    (md "x`a\nb`y" = "   xa by");
  check "code span soft break strip"
    (md "x`\na\n`y" = "   xay");
  check "emphasis soft break unchanged"
    (md "*a\nb*" = "   a b");
  check "paragraph soft break unchanged"
    (md "hello\nworld" = "   hello world");
  check "list soft break unchanged"
    (md "- hello\n  world" = "   - hello world");
  check "task soft break unchanged"
    (md "- [ ]\n  done" = "   - [ ] done");
  check "setext soft break unchanged"
    (md "Foo\nbar\n===" = "   Foo bar");
  check "no sentinel leaks"
    (not (contains (md "a\nb [c](</u\nv>) `d\ne`") "\001"))
