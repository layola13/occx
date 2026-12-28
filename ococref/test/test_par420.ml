(* par420: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts}.tsx <markdown
   conceal> over the CommonMark/GFM engine OpenTUI ships, as
   par372 established; original read as text only, never
   compiled or run).  Avoids par416's reference-label/autolink/
   angle-destination ground; probes were block boundaries
   (indented code after every closed block kind, list blank-line
   termination, fence/HTML blank ownership) plus the inline and
   tool rows rescanned below.

   Gaps fixed:
   - An indented code block right after a closed block, with no
     blank line between, was read as a paragraph: "# head" then
     two 4-indented lines joined into one reflowed line with
     emphasis/links parsed, and the same after a thematic
     break, a closed fence, a setext heading, a reference
     definition, a comment/script HTML block, or a blockquote
     whose inner block is not an open paragraph.  Indented code
     cannot interrupt a paragraph, but a closed block needs no
     blank separator, so the guard is now "previous line blank
     or no open paragraph" instead of blank only.
   - Two blank lines end all containing lists, but the list
     collector peeked past any number of blanks for an indented
     line and kept it in the item: "- a", two blanks, then an
     indented paragraph/code rendered at the item indent as a
     loose continuation.  It now stops before the blanks (the
     line renders at the top level, indented code included),
     unless a fence or a terminator HTML block (script/pre/
     comment) inside the item owns the blank lines.

   Rescanned without a further provable gap: ATX/setext,
   thematic breaks, blockquote nesting/lazy lines, list
   markers/numbering/task items, fences (info/indent/close
   lengths), tables (alignment, escaped/code pipes, row
   padding, paragraph interruption), HTML blocks, reference/
   footnote definitions verbatim, hard/soft breaks, emphasis/
   strikethrough/code-span/entity/autolink forms, and tool
   rows (question answers incl. empty, todo markers/statuses,
   skill empty name, generic primitive summary order, patch
   targets/applied, execute error preview, read range, glob
   fractional count). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par420: " ^ name)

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

let md ?(width = 40) text =
  Tui_message.text_part_lines ~color:false ~width text
  |> List.map strip_ansi |> String.concat "\n"

(* --- indented code after a closed block, no blank line --- *)
let () =
  check "after heading"
    (md "# head\n    code1\n    code2" = "   head\n   code1\n   code2");
  check "after heading verbatim"
    (md "# head\n    code *emph* [link](/u)\n    code2"
     = "   head\n   code *emph* [link](/u)\n   code2");
  check "after thematic break"
    (md "***\n    code *emph*\n    code2"
     = "   "
       ^ String.concat "" (List.init 37 (fun _ -> "\226\148\128"))
       ^ "\n   code *emph*\n   code2");
  check "after fence"
    (md "```\nx\n```\n    code *emph*\n    code2"
     = "   x\n   code *emph*\n   code2");
  check "after setext"
    (md "para\n===\n    code1\n    code2"
     = "   para\n   code1\n   code2");
  check "after definition"
    (md "[ref]: /url\n    code1\n    code2"
     = "   [ref]: /url\n   code1\n   code2");
  check "after comment"
    (md "<!-- comment -->\n    code1\n    code2"
     = "   <!-- comment -->\n   code1\n   code2");
  check "after script"
    (md "<script>\nx\n</script>\n    code1\n    code2"
     = "   <script>\n   x\n   </script>\n   code1\n   code2");
  check "after quote heading"
    (md "> # head\n    code1\n    code2"
     = "   \226\148\130 head\n   code1\n   code2");
  check "extra indent kept"
    (md "# head\n     code5\n      code6\n    code4"
     = "   head\n    code5\n     code6\n   code4");
  check "tab indent after heading"
    (md "# head\n\tcode1\n\tcode2" = "   head\n   code1\n   code2")

(* --- indented lines that stay paragraph continuation --- *)
let () =
  check "paragraph continuation"
    (md "para\n    cont1\n    cont2" = "   para cont1 cont2");
  check "definition in paragraph continuation"
    (md "para\n[ref]: /url\n    cont1\n    cont2"
     = "   para\n   [ref]: /url\n   cont1 cont2");
  check "quote lazy continuation"
    (md "> quote\n    lazy1\n    lazy2"
     = "   \226\148\130 quote lazy1 lazy2");
  check "list continuation"
    (md "- a\n    cont1\n    cont2" = "   - a cont1 cont2");
  check "html block continuation"
    (md "<div>\nhtml\n</div>\n    code1\n    code2"
     = "   <div>\n   html\n   </div>\n       code1\n       code2");
  check "after blank unchanged"
    (md "para\n\n    code1\n    code2\n\npara2"
     = "   para\n   \n   code1\n   code2\n   \n   para2");
  check "table row unchanged"
    (md "| A |\n|---|\n| 1 |\n    code row?"
     |> fun out ->
     let rec contains i =
       i + 9 <= String.length out
       && (String.sub out i 9 = "code row?" || contains (i + 1))
     in
     contains 0)

(* --- two blank lines end the list --- *)
let () =
  check "indented para after two blanks outside"
    (md "- a\n\n\n  para outside?\n  line2"
     = "   - a\n   \n   \n   para outside? line2");
  check "indented code after two blanks outside"
    (md "- a\n\n\n    code1\n    code2"
     = "   - a\n   \n   \n   code1\n   code2");
  check "ordered para after two blanks outside"
    (md "1. a\n\n\n   para\n   line2"
     = "   1. a\n   \n   \n   para line2");
  check "second item para after two blanks outside"
    (md "- a\n\n- b\n\n\n  para" = "   - a\n   \n   - b\n   \n   \n   para");
  check "quote item para after two blanks outside"
    (md "- > quote\n\n\n  para"
     = "   - \226\148\130 quote\n   \n   \n   para");
  check "spaces-only blanks end list"
    (md "- a\n  \n  \n  para" = "   - a\n   \n   \n   para");
  check "one blank loose item unchanged"
    (md "- a\n\n  para in item\n  line2"
     = "   - a\n   \n     para in item line2");
  check "one blank indented code in item unchanged"
    (md "- item\n\n        code\n\n        code2"
     = "   - item\n   \n       code\n   \n       code2");
  check "next item after two blanks unchanged"
    (md "- a\n\n\n- b" = "   - a\n   \n   \n   - b");
  check "fence blanks stay in item"
    (md "- ```\n  code\n\n\n  code2\n  ```\n- b"
     = "   - code\n   \n   \n     code2\n   - b");
  check "script blanks stay in item"
    (md "- <script>\n  x\n\n\n  y\n  </script>\n- b"
     = "   - <script>\n     x\n   \n   \n     y\n     </script>\n   - b")
