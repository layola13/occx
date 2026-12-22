(* par432: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/message-parts.tsx <markdown conceal>
   over the CommonMark/GFM engine OpenTUI ships, as par372
   established; original read as text only, never compiled or
   run).  Avoids par428's bare-label/changeCounts ground and
   par424's reference-image ground; probes were ~250
   CommonMark/GFM boundary cases (nested link/image/emphasis,
   reference label folding, autolink scheme/email/www forms
   and trailing entities, code-span space rules, entities,
   escapes, list start/delimiter/task forms, blockquote and
   fence indent in containers, HTML block interruption types,
   tables in containers, footnotes, paragraph interruption by
   every block kind, reference definitions in every position)
   plus the tool rows rescanned below.

   Gap fixed:
   - A link reference definition whose label or title itself
     spans lines was not a definition at all: "[a]: /u
     \"title\nmore\"" reflowed as one paragraph line (joined
     with a space, an escaped quote in the title processed),
     a preceding paragraph swallowed it ("para\n[a]: /u
     \"title\nmore\"" joined whole), a following paragraph
     line did too (brackets then concealing), and "[a\nb]:
     /u" joined its label.  CommonMark allows the label and
     the title to span lines (no blank line inside), and the
     definition renders verbatim line by line, as the
     destination/title on the next line already did
     (par54/par428).  The span is only taken when the
     definition completes well-formed: an unclosed title, a
     blank line inside it, junk after the title, or an angle
     destination spanning lines stays paragraph text.

   Rescanned without a further provable gap: nested
   link/image/emphasis/code forms, autolinks (scheme length
   bounds, email labels, www trailing named-entity exclusion
   vs numeric entities staying in the URL), code spans,
   entities and escapes, headings/setext/thematic forms,
   lists (start bounds incl. 10-digit, delimiter/bullet
   change, empty items, task markers, code-first items),
   blockquotes (lazy, nested, fence/table/heading inside),
   fences (indent strip in containers, close indent/info),
   HTML blocks (types 6/7 and comment/script interruption),
   GFM tables (alignment, cell count, containers), footnotes
   (empty/space labels conceal as shortcuts either way),
   hard/soft breaks, and tool rows (diff hunks/headers,
   splitAddedPatch, duration/titlecase/locale number). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par432: " ^ name)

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

let md ?(width = 60) text =
  Tui_message.text_part_lines ~color:false ~width text
  |> List.map strip_ansi |> String.concat "\n"

let mds text =
  Tui_message.text_part_lines ~color:false ~width:60
    ~mode:Tui_message.Source text
  |> List.map strip_ansi |> String.concat "\n"

(* --- title spanning lines is a verbatim definition --- *)
let () =
  check "title spans two lines"
    (md "[a]: /u \"title\nmore\"\n\n[x][a]"
     = "   [a]: /u \"title\n   more\"\n   \n   x");
  check "title spans three lines"
    (md "[a]: /u \"title\nmore\nend\"\n\n[x][a]"
     = "   [a]: /u \"title\n   more\n   end\"\n   \n   x");
  check "single-quote title spans"
    (md "[a]: /u 'title\nmore'\n\n[x][a]"
     = "   [a]: /u 'title\n   more'\n   \n   x");
  check "paren title spans"
    (md "[a]: /u (title\nmore)\n\n[x][a]"
     = "   [a]: /u (title\n   more)\n   \n   x");
  check "escaped quote in spanning title stays verbatim"
    (md "[a]: /u \"title \\\"q\nmore\"\n\n[x][a]"
     = "   [a]: /u \"title \\\"q\n   more\"\n   \n   x");
  check "title on next line spanning"
    (md "[a]: /u\n\"title\nmore\"\n\n[x][a]"
     = "   [a]: /u\n   \"title\n   more\"\n   \n   x");
  check "destination next line, title spanning"
    (md "[a]:\n/u \"title\nmore\"\n\n[x][a]"
     = "   [a]:\n   /u \"title\n   more\"\n   \n   x");
  check "angle destination, title spanning"
    (md "[a]: </u v> \"title\nmore\"\n\n[x][a]"
     = "   [a]: </u v> \"title\n   more\"\n   \n   x");
  check "spanning title indented continuation verbatim"
    (md "[a]: /u \"title\n  more\"\n\n[x][a]"
     = "   [a]: /u \"title\n     more\"\n   \n   x");
  check "paragraph before spanning definition"
    (md "para\n[a]: /u \"title\nmore\"\n\n[x][a]"
     = "   para\n   [a]: /u \"title\n   more\"\n   \n   x");
  check "paragraph after spanning definition"
    (md "[a]: /u \"title\nmore\"\npara\n\n[x][a]"
     = "   [a]: /u \"title\n   more\"\n   para\n   \n   x");
  check "setext after spanning definition"
    (md "para\n[a]: /u \"title\nmore\"\n==="
     = "   para\n   [a]: /u \"title\n   more\"");
  check "spanning definition in quote"
    (md "> [a]: /u \"title\n> more\"\n>\n> [x][a]"
     = "   \226\148\130 [a]: /u \"title\n   \226\148\130 more\"\n   \
        \226\148\130 \n   \226\148\130 x");
  check "spanning definition lazy title line in quote"
    (md "> [a]: /u \"title\nmore\"\n\n[x][a]"
     = "   \226\148\130 [a]: /u \"title\n   \226\148\130 more\"\n   \
        \n   x");
  check "lazy line after completed spanning definition in quote"
    (md "> [a]: /u \"title\n> more\"\nlazy"
     = "   \226\148\130 [a]: /u \"title\n   \226\148\130 more\"\n   \
        lazy");
  check "spanning definition in list item"
    (md "- [a]: /u \"title\n  more\"\n\n[x][a]"
     = "   - [a]: /u \"title\n     more\"\n   \n   x");
  check "spanning definition source mode verbatim"
    (mds "[a]: /u \"title\nmore\"\n\n[x][a]"
     = "   [a]: /u \"title\n   more\"\n   \n   [x][a]")

(* --- label spanning lines is a verbatim definition --- *)
let () =
  check "label spans lines"
    (md "[a\nb]: /u\n\n[x][a b]" = "   [a\n   b]: /u\n   \n   x");
  check "label and title span lines"
    (md "[a\nb]: /u \"title\nmore\"\n\n[x][a b]"
     = "   [a\n   b]: /u \"title\n   more\"\n   \n   x");
  check "label spans, title on next line"
    (md "[a\nb]: /u\n\"t\"\n\n[x][a b]"
     = "   [a\n   b]: /u\n   \"t\"\n   \n   x");
  check "paragraph before spanning label definition"
    (md "para\n[a\nb]: /u\n\n[x][a b]"
     = "   para\n   [a\n   b]: /u\n   \n   x")

(* --- incomplete spanning definitions stay paragraph text --- *)
let () =
  check "blank line inside title"
    (md "[a]: /u \"title\n\nmore\"\n\n[x][a]"
     = "   a: /u \"title\n   \n   more\"\n   \n   x");
  check "unclosed title at eof"
    (md "[a]: /u \"title\nmore" = "   a: /u \"title more");
  check "junk after spanning title"
    (md "[a]: /u \"title\nmore\" junk\n\n[x][a]"
     = "   a: /u \"title more\" junk\n   \n   x");
  check "angle destination spanning lines"
    (md "[a]: </u\nv>\n\n[x][a]" = "   a: </u v>\n   \n   x");
  check "blank line inside label"
    (md "[a\n\nb]: /u" = "   [a\n   \n   b]: /u");
  check "paren title with nested open spanning"
    (md "[a]: /u (title (x)\nmore)\n\n[x][a]"
     = "   a: /u (title (x) more)\n   \n   x");
  (* the forms that already worked keep their rendering *)
  check "single-line definition unchanged"
    (md "[a]: /u \"t\"\n\n[x][a]" = "   [a]: /u \"t\"\n   \n   x");
  check "title next line unchanged"
    (md "[a]: /u\n\"t\"\n\n[x][a]" = "   [a]: /u\n   \"t\"\n   \n   x");
  check "destination and title next lines unchanged"
    (md "[a]:\n/u\n\"t\"\n\n[x][a]"
     = "   [a]:\n   /u\n   \"t\"\n   \n   x");
  check "footnote definition unchanged"
    (md "[^a]: note\n\nx[^a]" = "   [^a]: note\n   \n   x^a")
